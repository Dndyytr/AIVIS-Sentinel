<#
.SYNOPSIS
    Local fail-closed redactor for @playwright/cli@0.1.27 `requests` and `console` diagnostic outputs.

.DESCRIPTION
    Processes already-captured raw stdout and stderr files located outside the repository.
    Applies strict allowlist parsing and fail-closed error handling.
    Never emits raw request lines, URLs with queries/fragments/credentials, external hostnames,
    headers, cookies, tokens, console messages, stack traces, or stderr text.
    Compatible with Windows PowerShell 5.1.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('requests', 'console')]
    [string]$Command,

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$StdoutPath,

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$StderrPath,

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$SummaryPath,

    [Parameter(Mandatory = $false)]
    [int]$CommandExitCode = 0,

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$RepositoryRoot = '',

    [Parameter(Mandatory = $false)]
    [string[]]$AllowedStaticSegments = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Reviewed static route-segment allowlist for AIVIS Web & Laravel starter routes.
# Any path segment not present here (and not matching a specific masked identifier type)
# is redacted to "{redacted}".
$DefaultStaticSegments = @(
    'api', 'v1', 'v2',
    'login', 'logout', 'register', 'dashboard', 'home', 'welcome',
    'settings', 'profile', 'password', 'reset-password', 'forgot-password', 'confirm-password',
    'email', 'verification-notification', 'verify-email',
    'two-factor-challenge', 'two-factor-authentication', 'two-factor-recovery-codes',
    'two-factor-qr-code', 'two-factor-secret-key',
    'appearance', 'security', 'user', 'auth', 'me',
    'sanctum', 'csrf-cookie',
    'sync', 'sessions', 'status', 'evidence', 'requests', 'quotations',
    'work-orders', 'inspections', 'findings', 'reports', 'invoices', 'payments',
    'clients', 'projects', 'assets', 'plans', 'notifications', 'audit',
    'build', 'img', 'css', 'js', 'fonts',
    'favicon.ico', 'favicon.svg', 'apple-touch-icon.png',
    'up', 'health', 'storage'
)

$AllowedMethods = @('GET', 'HEAD', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS')
$LocalHosts = @('localhost', '127.0.0.1', '::1', '[::1]')

function Get-NormalizedFullPath {
    param([string]$InputPath)
    if ([string]::IsNullOrWhiteSpace($InputPath)) {
        return $null
    }
    return [System.IO.Path]::GetFullPath($InputPath)
}

function Test-PathInsideDirectory {
    param(
        [string]$CandidatePath,
        [string]$DirectoryPath
    )
    $fullCandidate = Get-NormalizedFullPath -InputPath $CandidatePath
    $fullDir = Get-NormalizedFullPath -InputPath $DirectoryPath
    if ([string]::IsNullOrEmpty($fullCandidate) -or [string]::IsNullOrEmpty($fullDir)) {
        return $true
    }
    $sep = [System.IO.Path]::DirectorySeparatorChar.ToString()
    if (-not $fullDir.EndsWith($sep)) {
        $fullDir = $fullDir + $sep
    }
    if ($fullCandidate.Equals($fullDir.TrimEnd([System.IO.Path]::DirectorySeparatorChar), [System.StringComparison]::OrdinalIgnoreCase)) {
        return $true
    }
    return $fullCandidate.StartsWith($fullDir, [System.StringComparison]::OrdinalIgnoreCase)
}

function Write-Utf8NoBom {
    param(
        [string]$Path,
        [string]$Content
    )
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $enc)
}

function New-BlockedResult {
    param(
        [string]$Cmd,
        [int]$ExitCode,
        [string]$ErrorCode,
        [string]$ParseStatus,
        [bool]$StdoutCap,
        [bool]$StderrCap,
        [bool]$StderrHasContent,
        [int]$StderrLineCount,
        [int]$UnparsedCount,
        [string]$SummaryOutPath
    )
    $obj = [ordered]@{
        status            = 'BLOCKED'
        command           = $Cmd
        exitCode          = $ExitCode
        stdoutCaptured    = $StdoutCap
        stderrCaptured    = $StderrCap
        stderrHasContent  = $StderrHasContent
        stderrLineCount   = $StderrLineCount
        redaction         = 'BLOCKED'
        parseStatus       = $ParseStatus
        unparsedLineCount = $UnparsedCount
        errorCode         = $ErrorCode
    }
    if (-not [string]::IsNullOrEmpty($SummaryOutPath)) {
        $obj['summaryPath'] = $SummaryOutPath
    }
    return $obj
}

function ConvertTo-SanitizedSegment {
    param(
        [string]$RawSegment,
        [System.Collections.Generic.HashSet[string]]$AllowSet
    )
    if ([string]::IsNullOrEmpty($RawSegment)) {
        return ''
    }

    $decoded = $RawSegment
    try {
        $decoded = [System.Uri]::UnescapeDataString($RawSegment)
    } catch {
        return '{redacted}'
    }

    # Control characters, whitespace, or suspicious embedded delimiters fail closed to redacted marker.
    if ($decoded -match '[\x00-\x1F\x7F\s=;:,?#]') {
        return '{redacted}'
    }

    # Email-like segment (plain or percent-decoded @).
    if ($decoded -match '@' -or $RawSegment -match '(?i)%40') {
        return '{email}'
    }

    # UUID / GUID.
    if ($decoded -match '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$') {
        return '{uuid}'
    }

    # ULID (26 Crockford base32 characters).
    if ($decoded -match '^[0-9A-HJKMNP-TV-Z]{26}$') {
        return '{ulid}'
    }

    # Pure numeric identifier.
    if ($decoded -match '^\d+$') {
        return '{id}'
    }

    # Obvious sentinel/token prefixes or opaque identifiers (hex >= 16, long mixed strings >= 20).
    if ($decoded -match '^(?i)(bearer|tok|token|key|secret|sess|session|client|sentinel)[_-].*') {
        return '{token}'
    }
    if ($decoded -match '^[0-9a-fA-F]{16,}$') {
        return '{id}'
    }
    if ($decoded.Length -ge 20 -and $decoded -match '\d' -and $decoded -match '[A-Za-z]') {
        return '{token}'
    }

    # Allow ONLY reviewed static route segments (exact case-insensitive match).
    if ($AllowSet.Contains($decoded.ToLowerInvariant())) {
        return $decoded.ToLowerInvariant()
    }

    # Anything else cannot be proven static/safe.
    return '{redacted}'
}

function ConvertTo-SanitizedEndpoint {
    param(
        [string]$RawUrl,
        [System.Collections.Generic.HashSet[string]]$AllowSet
    )
    if ([string]::IsNullOrWhiteSpace($RawUrl)) {
        return $null
    }

    $trimmed = $RawUrl.Trim()

    # Non-http(s) schemes (data:, blob:, javascript:, chrome:, about:, etc.) never emit payloads.
    if ($trimmed -match '^(?i)(data|blob|javascript|about|chrome|devtools|file):') {
        return '[non-http-scheme]'
    }

    $uri = $null
    $isAbsolute = [System.Uri]::TryCreate($trimmed, [System.UriKind]::Absolute, [ref]$uri)
    $isExternal = $false
    $rawPath = ''

    if ($isAbsolute) {
        $scheme = $uri.Scheme.ToLowerInvariant()
        if ($scheme -ne 'http' -and $scheme -ne 'https') {
            return '[non-http-scheme]'
        }

        # Never inspect or emit $uri.UserInfo, $uri.Query, or $uri.Fragment.
        $hostLower = $uri.Host.ToLowerInvariant()
        if ($LocalHosts -notcontains $hostLower) {
            $isExternal = $true
        }
        $rawPath = $uri.AbsolutePath
    } elseif ($trimmed.StartsWith('/')) {
        # Strip query string and fragment before inspecting path.
        $qIdx = $trimmed.IndexOf('?')
        $hIdx = $trimmed.IndexOf('#')
        $cut = $trimmed.Length
        if ($qIdx -ge 0 -and $qIdx -lt $cut) { $cut = $qIdx }
        if ($hIdx -ge 0 -and $hIdx -lt $cut) { $cut = $hIdx }
        $rawPath = $trimmed.Substring(0, $cut)
    } else {
        # Unrecognized URL form -> fail closed.
        return $null
    }

    $segments = @($rawPath.Split('/') | Where-Object { $_ -ne '' })
    if ($segments.Count -eq 0) {
        $sanitizedPath = '/'
    } else {
        $safeSegs = New-Object System.Collections.Generic.List[string]
        foreach ($seg in $segments) {
            $safeSegs.Add((ConvertTo-SanitizedSegment -RawSegment $seg -AllowSet $AllowSet))
        }
        $sanitizedPath = '/' + ($safeSegs -join '/')
    }

    if ($isExternal) {
        return '[external]' + $sanitizedPath
    }
    return $sanitizedPath
}

function Get-ConsoleLevelCategory {
    param([string]$UpperType)
    switch ($UpperType) {
        'ASSERT'              { return 'error' }
        'ERROR'               { return 'error' }
        'WARNING'             { return 'warning' }
        'COUNT'               { return 'info' }
        'DIR'                 { return 'info' }
        'DIRXML'              { return 'info' }
        'INFO'                { return 'info' }
        'LOG'                 { return 'info' }
        'TABLE'               { return 'info' }
        'TIME'                { return 'info' }
        'TIMEEND'             { return 'info' }
        'CLEAR'               { return 'debug' }
        'DEBUG'               { return 'debug' }
        'ENDGROUP'            { return 'debug' }
        'PROFILE'             { return 'debug' }
        'PROFILEEND'          { return 'debug' }
        'STARTGROUP'          { return 'debug' }
        'STARTGROUPCOLLAPSED' { return 'debug' }
        'TRACE'               { return 'debug' }
        default               { return 'other' }
    }
}

$summaryOut = $null
$stdoutCap = $false
$stderrCap = $false
$stderrHasContent = $false
$stderrLineCount = 0

try {
    if ([string]::IsNullOrWhiteSpace($RepositoryRoot)) {
        $RepositoryRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
    }

    $stdoutFull = Get-NormalizedFullPath -InputPath $StdoutPath
    $stderrFull = Get-NormalizedFullPath -InputPath $StderrPath
    $summaryFull = Get-NormalizedFullPath -InputPath $SummaryPath
    $summaryOut = $summaryFull

    # Fail-closed boundary check: all capture and summary files must stay outside repository root.
    if ((Test-PathInsideDirectory -CandidatePath $stdoutFull -DirectoryPath $RepositoryRoot) -or
        (Test-PathInsideDirectory -CandidatePath $stderrFull -DirectoryPath $RepositoryRoot) -or
        (Test-PathInsideDirectory -CandidatePath $summaryFull -DirectoryPath $RepositoryRoot)) {
        $blocked = New-BlockedResult -Cmd $Command -ExitCode $CommandExitCode -ErrorCode 'OUTPUT_INSIDE_REPOSITORY' `
            -ParseStatus 'ABORTED' -StdoutCap $false -StderrCap $false -StderrHasContent $false `
            -StderrLineCount 0 -UnparsedCount 0 -SummaryOutPath $null
        $json = $blocked | ConvertTo-Json -Depth 6
        Write-Output $json
        exit 2
    }

    if (-not (Test-Path -LiteralPath $stdoutFull -PathType Leaf) -or
        -not (Test-Path -LiteralPath $stderrFull -PathType Leaf)) {
        $blocked = New-BlockedResult -Cmd $Command -ExitCode $CommandExitCode -ErrorCode 'RAW_CAPTURE_MISSING' `
            -ParseStatus 'ABORTED' -StdoutCap (Test-Path -LiteralPath $stdoutFull -PathType Leaf) `
            -StderrCap (Test-Path -LiteralPath $stderrFull -PathType Leaf) -StderrHasContent $false `
            -StderrLineCount 0 -UnparsedCount 0 -SummaryOutPath $summaryOut
        $json = $blocked | ConvertTo-Json -Depth 6
        $summaryDir = Split-Path -Parent $summaryFull
        if (Test-Path -LiteralPath $summaryDir -PathType Container) {
            Write-Utf8NoBom -Path $summaryFull -Content $json
        }
        Write-Output $json
        exit 2
    }

    $stdoutCap = $true
    $stderrCap = $true

    # Explicit encoding & BOM validation (fail-closed: reject UTF-16/UTF-32/UTF-8 BOM and NUL bytes).
    function Read-StrictUtf8NoBom {
        param([string]$FilePath)
        $bytes = [System.IO.File]::ReadAllBytes($FilePath)
        if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
            return [pscustomobject]@{ Ok = $false; ErrorCode = 'UNSUPPORTED_ENCODING'; Text = $null }
        }
        if ($bytes.Length -ge 4 -and (
            ($bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE -and $bytes[2] -eq 0x00 -and $bytes[3] -eq 0x00) -or
            ($bytes[0] -eq 0x00 -and $bytes[1] -eq 0x00 -and $bytes[2] -eq 0xFE -and $bytes[3] -eq 0xFF)
        )) {
            return [pscustomobject]@{ Ok = $false; ErrorCode = 'UNSUPPORTED_ENCODING'; Text = $null }
        }
        if ($bytes.Length -ge 2 -and (
            ($bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) -or
            ($bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF)
        )) {
            return [pscustomobject]@{ Ok = $false; ErrorCode = 'UNSUPPORTED_ENCODING'; Text = $null }
        }
        foreach ($b in $bytes) {
            if ($b -eq 0x00) {
                return [pscustomobject]@{ Ok = $false; ErrorCode = 'UNSUPPORTED_ENCODING'; Text = $null }
            }
        }
        try {
            $strictUtf8 = New-Object System.Text.UTF8Encoding($false, $true)
            $decoded = $strictUtf8.GetString($bytes)
            return [pscustomobject]@{ Ok = $true; ErrorCode = $null; Text = $decoded }
        } catch {
            return [pscustomobject]@{ Ok = $false; ErrorCode = 'INVALID_UTF8_ENCODING'; Text = $null }
        }
    }

    $stdoutDec = Read-StrictUtf8NoBom -FilePath $stdoutFull
    if (-not $stdoutDec.Ok) {
        $blocked = New-BlockedResult -Cmd $Command -ExitCode $CommandExitCode -ErrorCode $stdoutDec.ErrorCode `
            -ParseStatus 'ABORTED' -StdoutCap $stdoutCap -StderrCap $stderrCap -StderrHasContent $false `
            -StderrLineCount 0 -UnparsedCount 0 -SummaryOutPath $summaryOut
        $json = $blocked | ConvertTo-Json -Depth 6
        Write-Utf8NoBom -Path $summaryFull -Content $json
        Write-Output $json
        exit 2
    }

    $stderrDec = Read-StrictUtf8NoBom -FilePath $stderrFull
    if (-not $stderrDec.Ok) {
        $blocked = New-BlockedResult -Cmd $Command -ExitCode $CommandExitCode -ErrorCode $stderrDec.ErrorCode `
            -ParseStatus 'ABORTED' -StdoutCap $stdoutCap -StderrCap $stderrCap -StderrHasContent $false `
            -StderrLineCount 0 -UnparsedCount 0 -SummaryOutPath $summaryOut
        $json = $blocked | ConvertTo-Json -Depth 6
        Write-Utf8NoBom -Path $summaryFull -Content $json
        Write-Output $json
        exit 2
    }

    $rawStdout = $stdoutDec.Text
    $rawStderr = $stderrDec.Text

    if (-not [string]::IsNullOrEmpty($rawStderr)) {
        $stderrHasContent = $true
        $stderrLines = @($rawStderr -split "`r?`n" | Where-Object { $_ -ne '' })
        $stderrLineCount = $stderrLines.Count
    }

    $stdoutLines = @($rawStdout -split "`r?`n")

    # Exact leading framing line verified from live @playwright/cli@0.1.27 output: "### Result".
    # Accept ONLY once, strictly at index 0, exact case-sensitive match; strip ONLY in memory.
    $framePresent = $false
    if ($stdoutLines.Count -gt 0 -and $stdoutLines[0] -ceq '### Result') {
        $framePresent = $true
        if ($stdoutLines.Count -gt 1) {
            $stdoutLines = @($stdoutLines | Select-Object -Skip 1)
        } else {
            $stdoutLines = @()
        }
        $nonEmptyAfterFrame = @($stdoutLines | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        if ($nonEmptyAfterFrame.Count -eq 0) {
            $blocked = New-BlockedResult -Cmd $Command -ExitCode $CommandExitCode -ErrorCode 'EMPTY_FRAMED_PAYLOAD' `
                -ParseStatus 'UNRECOGNIZED_FORMAT' -StdoutCap $stdoutCap -StderrCap $stderrCap `
                -StderrHasContent $stderrHasContent -StderrLineCount $stderrLineCount `
                -UnparsedCount 0 -SummaryOutPath $summaryOut
            $json = $blocked | ConvertTo-Json -Depth 6
            Write-Utf8NoBom -Path $summaryFull -Content $json
            Write-Output $json
            exit 2
        }
    }

    $allowSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $sourceSegments = if ($AllowedStaticSegments.Count -gt 0) { $AllowedStaticSegments } else { $DefaultStaticSegments }
    foreach ($seg in $sourceSegments) {
        if (-not [string]::IsNullOrWhiteSpace($seg)) {
            [void]$allowSet.Add($seg.Trim().ToLowerInvariant())
        }
    }

    if ($Command -eq 'requests') {
        # Verified @playwright/cli@0.1.27 renderRequestLine format:
        #   <index>. [<METHOD>] <url> => [<status>] <statusText>[ (service worker)]
        #   <index>. [<METHOD>] <url> => [FAILED] <errorText>[ (service worker)]
        #   <index>. [<METHOD>] <url>[ (service worker)]
        # Optional trailing note:
        #   Note: <n> static request(s) not shown, run with --static option to see it/them.
        $parsedRequests = New-Object System.Collections.Generic.List[object]
        $hiddenStaticCount = 0
        $unparsedLines = 0

        $reqRegex = '^\s*(\d+)\.\s+\[([A-Za-z]+)\]\s+(\S+?)(?:\s+=>\s+\[(\d{3}|FAILED)\](?:\s+.*)?)?(?:\s+\(service worker\))?\s*$'
        $noteRegex = '^Note:\s+(\d+)\s+static requests?\s+not shown,\s+run with (?:\-\-static|"static") option to see (?:it|them)\.\s*$'

        foreach ($line in $stdoutLines) {
            if ([string]::IsNullOrWhiteSpace($line)) {
                continue
            }
            if ($line -match $noteRegex) {
                $hiddenStaticCount = [int]$matches[1]
                continue
            }
            if ($line -match $reqRegex) {
                $method = $matches[2].ToUpperInvariant()
                $rawUrl = $matches[3]
                $rawStatus = $matches[4]

                if ($AllowedMethods -notcontains $method) {
                    $unparsedLines++
                    continue
                }

                $safeEndpoint = ConvertTo-SanitizedEndpoint -RawUrl $rawUrl -AllowSet $allowSet
                if ($null -eq $safeEndpoint) {
                    $unparsedLines++
                    continue
                }

                $statusOut = 'PENDING'
                if (-not [string]::IsNullOrEmpty($rawStatus)) {
                    if ($rawStatus -eq 'FAILED') {
                        $statusOut = 'FAILED'
                    } else {
                        $statusInt = 0
                        if ([int]::TryParse($rawStatus, [ref]$statusInt) -and $statusInt -ge 100 -and $statusInt -le 599) {
                            $statusOut = $statusInt
                        } else {
                            $unparsedLines++
                            continue
                        }
                    }
                }

                $parsedRequests.Add([ordered]@{
                    method   = $method
                    endpoint = $safeEndpoint
                    status   = $statusOut
                })
            } else {
                $unparsedLines++
            }
        }

        if ($unparsedLines -gt 0) {
            $blocked = New-BlockedResult -Cmd 'requests' -ExitCode $CommandExitCode -ErrorCode 'UNRECOGNIZED_OUTPUT_FORMAT' `
                -ParseStatus 'UNRECOGNIZED_FORMAT' -StdoutCap $stdoutCap -StderrCap $stderrCap `
                -StderrHasContent $stderrHasContent -StderrLineCount $stderrLineCount `
                -UnparsedCount $unparsedLines -SummaryOutPath $summaryOut
            $json = $blocked | ConvertTo-Json -Depth 6
            Write-Utf8NoBom -Path $summaryFull -Content $json
            Write-Output $json
            exit 2
        }

        $resultObj = [ordered]@{
            status            = 'PASS'
            command           = 'requests'
            exitCode          = $CommandExitCode
            stdoutCaptured    = $stdoutCap
            stderrCaptured    = $stderrCap
            stderrHasContent  = $stderrHasContent
            stderrLineCount   = $stderrLineCount
            redaction         = 'PASS'
            parseStatus       = 'VERIFIED_0_1_27'
            unparsedLineCount = 0
            requestCount      = $parsedRequests.Count
            hiddenStaticCount = $hiddenStaticCount
            requests          = @($parsedRequests.ToArray())
        }
        if ($stderrHasContent) {
            $resultObj['stderrNote'] = 'STDERR_PRESENT_SUPPRESSED'
        }

        $json = $resultObj | ConvertTo-Json -Depth 6
        Write-Utf8NoBom -Path $summaryFull -Content $json
        Write-Output $json
        exit 0
    }
    else {
        # Verified @playwright/cli@0.1.27 console output format:
        #   Total messages: <total> (Errors: <errors>, Warnings: <warnings>)
        #   [optional] Returning <n> messages for level "<level>"
        #   [blank line]
        #   [<TYPE>] <text> @ <url>:<line>
        #   OR pageErrorToConsoleMessage: Error headline + optional "    at ..." stack frames.
        $headerFound = $false
        $headerTotal = 0
        $headerErrors = 0
        $headerWarnings = 0
        $returnedCount = $null
        $levelFilter = $null

        $counts = [ordered]@{
            error   = 0
            warning = 0
            info    = 0
            debug   = 0
            other   = 0
        }
        $pageErrors = 0
        $stackFramesSuppressed = 0
        $unparsedLines = 0
        $allowStackFrames = $false

        $headerRegex = '^Total messages:\s+(\d+)\s+\(Errors:\s+(\d+),\s+Warnings:\s+(\d+)\)\s*$'
        $returningRegex = '^Returning\s+(\d+)\s+messages\s+for\s+level\s+"(error|warning|info|debug)"\s*$'
        $msgRegex = '^\[([A-Z]+)\]\s+.*$'
        $pageErrRegex = '^(?:Error|TypeError|ReferenceError|SyntaxError|RangeError|URIError|EvalError|AggregateError)(?::.*)?$'
        $stackRegex = '^\s+at\s+.*$'

        foreach ($line in $stdoutLines) {
            if ([string]::IsNullOrWhiteSpace($line)) {
                $allowStackFrames = $false
                continue
            }
            if (-not $headerFound -and $line -match $headerRegex) {
                $headerFound = $true
                $headerTotal = [int]$matches[1]
                $headerErrors = [int]$matches[2]
                $headerWarnings = [int]$matches[3]
                $allowStackFrames = $false
                continue
            }
            if ($headerFound -and $line -match $returningRegex) {
                $returnedCount = [int]$matches[1]
                $levelFilter = $matches[2]
                $allowStackFrames = $false
                continue
            }
            if ($line -match $msgRegex) {
                $upperType = $matches[1]
                $cat = Get-ConsoleLevelCategory -UpperType $upperType
                $counts[$cat] = $counts[$cat] + 1
                $allowStackFrames = ($upperType -in @('ERROR', 'ASSERT', 'WARNING', 'TRACE'))
                continue
            }
            if ($allowStackFrames -and $line -match $stackRegex) {
                $stackFramesSuppressed++
                continue
            }
            if ($line -match $pageErrRegex) {
                $pageErrors++
                $counts['error'] = $counts['error'] + 1
                $allowStackFrames = $true
                continue
            }

            $unparsedLines++
            $allowStackFrames = $false
        }

        if (-not $headerFound -or $unparsedLines -gt 0) {
            $errCode = if (-not $headerFound) { 'MISSING_CONSOLE_HEADER' } else { 'UNRECOGNIZED_OUTPUT_FORMAT' }
            $blocked = New-BlockedResult -Cmd 'console' -ExitCode $CommandExitCode -ErrorCode $errCode `
                -ParseStatus 'UNRECOGNIZED_FORMAT' -StdoutCap $stdoutCap -StderrCap $stderrCap `
                -StderrHasContent $stderrHasContent -StderrLineCount $stderrLineCount `
                -UnparsedCount $unparsedLines -SummaryOutPath $summaryOut
            $json = $blocked | ConvertTo-Json -Depth 6
            Write-Utf8NoBom -Path $summaryFull -Content $json
            Write-Output $json
            exit 2
        }

        $resultObj = [ordered]@{
            status                = 'PASS'
            command               = 'console'
            exitCode              = $CommandExitCode
            stdoutCaptured        = $stdoutCap
            stderrCaptured        = $stderrCap
            stderrHasContent      = $stderrHasContent
            stderrLineCount       = $stderrLineCount
            redaction             = 'PASS'
            parseStatus           = 'VERIFIED_0_1_27'
            unparsedLineCount     = 0
            headerTotal           = $headerTotal
            headerErrors          = $headerErrors
            headerWarnings        = $headerWarnings
            returnedCount         = $returnedCount
            levelFilter           = $levelFilter
            parsedCounts          = $counts
            pageErrors            = $pageErrors
            stackFramesSuppressed = $stackFramesSuppressed
        }
        if ($stderrHasContent) {
            $resultObj['stderrNote'] = 'STDERR_PRESENT_SUPPRESSED'
        }

        $json = $resultObj | ConvertTo-Json -Depth 6
        Write-Utf8NoBom -Path $summaryFull -Content $json
        Write-Output $json
        exit 0
    }
}
catch {
    # Fail-closed: never emit raw exception message, stack trace, or arguments.
    $blocked = New-BlockedResult -Cmd $Command -ExitCode $CommandExitCode -ErrorCode 'REDACTION_INTERNAL_ERROR' `
        -ParseStatus 'ABORTED' -StdoutCap $stdoutCap -StderrCap $stderrCap `
        -StderrHasContent $stderrHasContent -StderrLineCount $stderrLineCount `
        -UnparsedCount 0 -SummaryOutPath $summaryOut
    $json = $blocked | ConvertTo-Json -Depth 6
    try {
        if (-not [string]::IsNullOrEmpty($summaryOut)) {
            $summaryDir = Split-Path -Parent $summaryOut
            if (Test-Path -LiteralPath $summaryDir -PathType Container) {
                Write-Utf8NoBom -Path $summaryOut -Content $json
            }
        }
    } catch {
        # Suppress secondary write errors; still emit safe blocked JSON only.
    }
    Write-Output $json
    exit 2
}
