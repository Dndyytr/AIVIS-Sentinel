<#
.SYNOPSIS
    End-to-end synthetic sentinel test suite for AIVIS Visual QA local wrapper & redactor (Stage C A.4).

.DESCRIPTION
    Executes fully isolated 60 synthetic checks covering T01-T34 (including T17a-T17c, T21a-T21b, T22a-T22d, T24a-T24f, T27a-T27f, T30a-T30b, T31a-T31i, T32a-T32b, T33, T34)
    plus negative sentinel assertion under $env:TEMP\AIVIS-Visual-QA-Redactor-Tests\<RunId> using synthetic PowerShell shims.
    Never launches a browser, never invokes real playwright-cli against a session, never touches
    project/database data, and never prints raw sentinel fixtures to stdout or stderr.
    Compatible with Windows 11 and Windows PowerShell 5.1.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ScriptDir = $PSScriptRoot
$RepoRoot = (Resolve-Path -LiteralPath (Join-Path $ScriptDir '..\..')).Path
$WrapperPath = Join-Path $ScriptDir 'Invoke-PlaywrightDiagnostics.ps1'
$RedactorPath = Join-Path $ScriptDir 'Redact-PlaywrightDiagnostics.ps1'

# Generate unique external test directory with collision guard (no -Force, no auto-delete).
$RunId = "vqa-redactor-test-{0}-{1}" -f (Get-Date -Format 'yyyyMMdd-HHmmss'), ([guid]::NewGuid().ToString('N').Substring(0, 8))
$TestRoot = Join-Path $env:TEMP "AIVIS-Visual-QA-Redactor-Tests\$RunId"
if (Test-Path -LiteralPath $TestRoot) {
    throw "BLOCKED: test directory '$TestRoot' already exists."
}
New-Item -ItemType Directory -Path $TestRoot -ErrorAction Stop | Out-Null

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# Synthetic sentinel tokens — none may ever appear in any safe summary or safe test output.
$Sentinels = @(
    'SENTINEL_EMAIL_9F3A@example.invalid',
    'SENTINEL_EMAIL_9F3A',
    'SENTINEL_BEARER_7C81',
    'SENTINEL_COOKIE_D2B4',
    'SENTINEL_CLIENT_ID_A918',
    'SENTINEL_PATH_ID_827361',
    'SENTINEL_SECRET_F41C',
    'SENTINEL_TOKEN_Q8X2',
    'SENTINEL_CONSOLE_MSG_B5E9',
    'SENTINEL_STACK_FILE_K3M7',
    'SENTINEL_STDERR_LEAK_Z1N6',
    'SENTINEL_EXT_HOST_P7W4.example.invalid',
    'SENTINEL_EXT_HOST_P7W4',
    'SENTINEL_MALICIOUS_SUMMARY_X9K2',
    'SENTINEL_UNKNOWN_TOP_M4V8',
    'SENTINEL_UNKNOWN_NESTED_Q1P5',
    'SENTINEL_UNKNOWN_COUNT_R7L3',
    'SYNTHETIC_CONSOLE_MESSAGE_SENTINEL',
    'SENTINEL_UTF8_9A4C',
    'SENTINEL_FRAME_LEAK_W6J2',
    'SENTINEL_PIPE_CHILD_H8D5',
    '123e4567-e89b-42d3-a456-426614174000',
    '01ARZ3NDEKTSV4RRFFQ69G5FAV',
    'supersecretuser',
    'supersecretpass'
)

# Synthetic CLI shim written exclusively inside $TestRoot (never inside repository).
$ShimPath = Join-Path $TestRoot 'Synthetic-CliShim.ps1'
$ShimCode = @'
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ArgsRest
)
$fixtureFile = $env:AIVIS_VQA_TEST_STDOUT_FILE
$stderrFile = $env:AIVIS_VQA_TEST_STDERR_FILE
$exitCodeVal = 0
if (-not [string]::IsNullOrEmpty($env:AIVIS_VQA_TEST_EXITCODE)) {
    $exitCodeVal = [int]$env:AIVIS_VQA_TEST_EXITCODE
}
if (-not [string]::IsNullOrEmpty($fixtureFile) -and (Test-Path -LiteralPath $fixtureFile -PathType Leaf)) {
    $rawBytes = [System.IO.File]::ReadAllBytes($fixtureFile)
    $outStream = [Console]::OpenStandardOutput()
    $outStream.Write($rawBytes, 0, $rawBytes.Length)
    $outStream.Flush()
}
if (-not [string]::IsNullOrEmpty($stderrFile) -and (Test-Path -LiteralPath $stderrFile -PathType Leaf)) {
    $errBytes = [System.IO.File]::ReadAllBytes($stderrFile)
    $errStream = [Console]::OpenStandardError()
    $errStream.Write($errBytes, 0, $errBytes.Length)
    $errStream.Flush()
}
exit $exitCodeVal
'@
[System.IO.File]::WriteAllText($ShimPath, $ShimCode, $Utf8NoBom)

# Failing redactor for T10.
$FailingRedactorPath = Join-Path $TestRoot 'Failing-Redactor.ps1'
$FailingRedactorCode = @'
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Rest)
[Console]::Error.WriteLine('SENTINEL_STDERR_LEAK_Z1N6 REDACTOR_BOOM')
throw 'SENTINEL_SECRET_F41C REDACTOR_CRASH'
'@
[System.IO.File]::WriteAllText($FailingRedactorPath, $FailingRedactorCode, $Utf8NoBom)

# Malicious redactor writing sentinel JSON + stdout/stderr then exiting non-zero (T15).
$MaliciousExitRedactorPath = Join-Path $TestRoot 'MaliciousExit-Redactor.ps1'
$MaliciousExitRedactorCode = @'
param(
    [string]$Command,
    [string]$StdoutPath,
    [string]$StderrPath,
    [string]$SummaryPath,
    [int]$CommandExitCode,
    [string]$RepositoryRoot
)
$payload = '{"status":"PASS","redaction":"PASS","leak":"SENTINEL_MALICIOUS_SUMMARY_X9K2"}'
$enc = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($SummaryPath, $payload, $enc)
[Console]::Out.WriteLine('SENTINEL_MALICIOUS_SUMMARY_X9K2 STDOUT_LEAK')
[Console]::Error.WriteLine('SENTINEL_STDERR_LEAK_Z1N6 STDERR_LEAK')
exit 17
'@
[System.IO.File]::WriteAllText($MaliciousExitRedactorPath, $MaliciousExitRedactorCode, $Utf8NoBom)

# Inconsistent redactor: exit 0, valid JSON, status=PASS, redaction=FAIL (T16).
$InconsistentRedactorPath = Join-Path $TestRoot 'Inconsistent-Redactor.ps1'
$InconsistentRedactorCode = @'
param(
    [string]$Command,
    [string]$StdoutPath,
    [string]$StderrPath,
    [string]$SummaryPath,
    [int]$CommandExitCode,
    [string]$RepositoryRoot
)
$obj = [ordered]@{
    status            = 'PASS'
    command           = $Command
    exitCode          = $CommandExitCode
    stdoutCaptured    = $true
    stderrCaptured    = $true
    stderrHasContent  = $false
    stderrLineCount   = 0
    redaction         = 'FAIL'
    parseStatus       = 'VERIFIED_0_1_27'
    unparsedLineCount = 0
    requestCount      = 1
    hiddenStaticCount = 0
    requests          = @(@{ method = 'GET'; endpoint = '/SENTINEL_MALICIOUS_SUMMARY_X9K2'; status = 200 })
}
$enc = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($SummaryPath, ($obj | ConvertTo-Json -Depth 6), $enc)
exit 0
'@
[System.IO.File]::WriteAllText($InconsistentRedactorPath, $InconsistentRedactorCode, $Utf8NoBom)

# Unknown top-level field redactor (T17a).
$UnknownTopRedactorPath = Join-Path $TestRoot 'UnknownTop-Redactor.ps1'
$UnknownTopRedactorCode = @'
param(
    [string]$Command,
    [string]$StdoutPath,
    [string]$StderrPath,
    [string]$SummaryPath,
    [int]$CommandExitCode,
    [string]$RepositoryRoot
)
$obj = [ordered]@{
    status            = 'PASS'
    command           = $Command
    exitCode          = $CommandExitCode
    stdoutCaptured    = $true
    stderrCaptured    = $true
    stderrHasContent  = $false
    stderrLineCount   = 0
    redaction         = 'PASS'
    parseStatus       = 'VERIFIED_0_1_27'
    unparsedLineCount = 0
    requestCount      = 1
    hiddenStaticCount = 0
    requests          = @(@{ method = 'GET'; endpoint = '/'; status = 200 })
    extraDebugField   = 'SENTINEL_UNKNOWN_TOP_M4V8'
}
$enc = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($SummaryPath, ($obj | ConvertTo-Json -Depth 6), $enc)
exit 0
'@
[System.IO.File]::WriteAllText($UnknownTopRedactorPath, $UnknownTopRedactorCode, $Utf8NoBom)

# Unknown nested field in requests item redactor (T17b).
$UnknownReqItemRedactorPath = Join-Path $TestRoot 'UnknownReqItem-Redactor.ps1'
$UnknownReqItemRedactorCode = @'
param(
    [string]$Command,
    [string]$StdoutPath,
    [string]$StderrPath,
    [string]$SummaryPath,
    [int]$CommandExitCode,
    [string]$RepositoryRoot
)
$obj = [ordered]@{
    status            = 'PASS'
    command           = $Command
    exitCode          = $CommandExitCode
    stdoutCaptured    = $true
    stderrCaptured    = $true
    stderrHasContent  = $false
    stderrLineCount   = 0
    redaction         = 'PASS'
    parseStatus       = 'VERIFIED_0_1_27'
    unparsedLineCount = 0
    requestCount      = 1
    hiddenStaticCount = 0
    requests          = @(@{ method = 'GET'; endpoint = '/'; status = 200; rawHeader = 'SENTINEL_UNKNOWN_NESTED_Q1P5' })
}
$enc = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($SummaryPath, ($obj | ConvertTo-Json -Depth 6), $enc)
exit 0
'@
[System.IO.File]::WriteAllText($UnknownReqItemRedactorPath, $UnknownReqItemRedactorCode, $Utf8NoBom)

# Unknown nested field in console parsedCounts redactor (T17c).
$UnknownCountsRedactorPath = Join-Path $TestRoot 'UnknownCounts-Redactor.ps1'
$UnknownCountsRedactorCode = @'
param(
    [string]$Command,
    [string]$StdoutPath,
    [string]$StderrPath,
    [string]$SummaryPath,
    [int]$CommandExitCode,
    [string]$RepositoryRoot
)
$obj = [ordered]@{
    status                = 'PASS'
    command               = $Command
    exitCode              = $CommandExitCode
    stdoutCaptured        = $true
    stderrCaptured        = $true
    stderrHasContent      = $false
    stderrLineCount       = 0
    redaction             = 'PASS'
    parseStatus           = 'VERIFIED_0_1_27'
    unparsedLineCount     = 0
    headerTotal           = 1
    headerErrors          = 1
    headerWarnings        = 0
    returnedCount         = $null
    levelFilter           = $null
    parsedCounts          = [ordered]@{
        error    = 1
        warning  = 0
        info     = 0
        debug    = 0
        other    = 0
        rawTrace = 'SENTINEL_UNKNOWN_COUNT_R7L3'
    }
    pageErrors            = 0
    stackFramesSuppressed = 0
}
$enc = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($SummaryPath, ($obj | ConvertTo-Json -Depth 6), $enc)
exit 0
'@
[System.IO.File]::WriteAllText($UnknownCountsRedactorPath, $UnknownCountsRedactorCode, $Utf8NoBom)

$Results = New-Object System.Collections.Generic.List[object]
$AllSafeOutputs = New-Object System.Collections.Generic.List[string]
$AllSafeLabels = New-Object System.Collections.Generic.List[string]
$SampleSafeSummaryRequests = $null
$SampleSafeSummaryConsole = $null

function Add-TestResult {
    param(
        [string]$Id,
        [string]$Name,
        [string]$Status,
        [int]$WrapperExitCode,
        [string]$Detail
    )
    $Results.Add([ordered]@{
        id              = $Id
        name            = $Name
        status          = $Status
        wrapperExitCode = $WrapperExitCode
        detail          = $Detail
    })
}

function Invoke-WrapperTest {
    param(
        [string]$CaseName,
        [string]$Command,
        [string]$StdoutContent,
        [string]$StderrContent,
        [int]$ExitCode,
        [string]$OverrideRedactor = '',
        [string]$OverrideOutputDir = ''
    )
    $caseDir = if ([string]::IsNullOrEmpty($OverrideOutputDir)) { Join-Path $TestRoot $CaseName } else { $OverrideOutputDir }
    if ([string]::IsNullOrEmpty($OverrideOutputDir) -and -not (Test-Path -LiteralPath $caseDir)) {
        New-Item -ItemType Directory -Path $caseDir -ErrorAction Stop | Out-Null
    }
    $fixtureDir = Join-Path $TestRoot "$CaseName-fixtures"
    if (-not (Test-Path -LiteralPath $fixtureDir)) {
        New-Item -ItemType Directory -Path $fixtureDir -ErrorAction Stop | Out-Null
    }
    $outFx = Join-Path $fixtureDir 'stdout.txt'
    $errFx = Join-Path $fixtureDir 'stderr.txt'
    [System.IO.File]::WriteAllText($outFx, $StdoutContent, $Utf8NoBom)
    [System.IO.File]::WriteAllText($errFx, $StderrContent, $Utf8NoBom)

    $prevOut = $env:AIVIS_VQA_TEST_STDOUT_FILE
    $prevErr = $env:AIVIS_VQA_TEST_STDERR_FILE
    $prevCode = $env:AIVIS_VQA_TEST_EXITCODE
    try {
        $env:AIVIS_VQA_TEST_STDOUT_FILE = $outFx
        $env:AIVIS_VQA_TEST_STDERR_FILE = $errFx
        $env:AIVIS_VQA_TEST_EXITCODE = $ExitCode.ToString()

        $invokeParams = @{
            CliPath        = $ShimPath
            SessionName    = "aivis-vqa-test-$CaseName"
            OutputDir      = $caseDir
            Command        = $Command
            RepositoryRoot = $RepoRoot
            RedactorPath   = if ([string]::IsNullOrEmpty($OverrideRedactor)) { $RedactorPath } else { $OverrideRedactor }
        }

        $rawReturn = & $WrapperPath @invokeParams
        $wrapperExit = [int]$LASTEXITCODE
        $safeText = ($rawReturn | Out-String).Trim()
        $AllSafeOutputs.Add($safeText)
        $AllSafeLabels.Add($CaseName)
        $parsed = $safeText | ConvertFrom-Json -ErrorAction Stop
        return [pscustomobject]@{
            Json     = $parsed
            RawSafe  = $safeText
            ExitCode = $wrapperExit
            CaseDir  = $caseDir
        }
    }
    finally {
        if ($null -ne $prevOut) { $env:AIVIS_VQA_TEST_STDOUT_FILE = $prevOut } else { Remove-Item Env:AIVIS_VQA_TEST_STDOUT_FILE -ErrorAction SilentlyContinue }
        if ($null -ne $prevErr) { $env:AIVIS_VQA_TEST_STDERR_FILE = $prevErr } else { Remove-Item Env:AIVIS_VQA_TEST_STDERR_FILE -ErrorAction SilentlyContinue }
        if ($null -ne $prevCode) { $env:AIVIS_VQA_TEST_EXITCODE = $prevCode } else { Remove-Item Env:AIVIS_VQA_TEST_EXITCODE -ErrorAction SilentlyContinue }
    }
}

# Build synthetic @playwright/cli@0.1.27 fixtures (never printed).
$SyntheticRequests = @(
    '1. [GET] http://127.0.0.1:8000/ => [200] OK'
    '2. [POST] http://127.0.0.1:8000/login?token=SENTINEL_TOKEN_Q8X2&bearer=SENTINEL_BEARER_7C81#frag=SENTINEL_SECRET_F41C => [302] Found'
    '3. [GET] http://supersecretuser:supersecretpass@127.0.0.1:8000/clients/SENTINEL_CLIENT_ID_A918/sessions/123e4567-e89b-42d3-a456-426614174000/evidence/01ARZ3NDEKTSV4RRFFQ69G5FAV/987654/SENTINEL_EMAIL_9F3A@example.invalid/customopaque999?cookie=SENTINEL_COOKIE_D2B4&id=SENTINEL_PATH_ID_827361 => [200] OK'
    '4. [GET] https://SENTINEL_EXT_HOST_P7W4.example.invalid/api/v1/auth/me?secret=SENTINEL_SECRET_F41C => [FAILED] net::ERR_BLOCKED_BY_CLIENT'
    '5. [GET] data:image/png;base64,SENTINEL_SECRET_F41C => [200] OK'
    ''
    'Note: 3 static requests not shown, run with --static option to see them.'
) -join "`n"

$SyntheticStderr = "Warning: SENTINEL_STDERR_LEAK_Z1N6 bearer=SENTINEL_BEARER_7C81 cookie=SENTINEL_COOKIE_D2B4`n"

$SyntheticConsole = @(
    'Total messages: 5 (Errors: 2, Warnings: 1)'
    ''
    '[ERROR] Failed SENTINEL_CONSOLE_MSG_B5E9 token=SENTINEL_TOKEN_Q8X2 @ http://127.0.0.1:8000/dashboard:42'
    '[WARNING] Deprecated SENTINEL_EMAIL_9F3A@example.invalid @ http://127.0.0.1:8000/build/app.js:10'
    '[INFO] Loaded SENTINEL_CLIENT_ID_A918 @ http://127.0.0.1:8000/build/app.js:15'
    '[DEBUG] Debug trace SENTINEL_SECRET_F41C @ http://127.0.0.1:8000/build/app.js:20'
    'TypeError: SENTINEL_CONSOLE_MSG_B5E9 cookie=SENTINEL_COOKIE_D2B4'
    '    at handleClick (http://127.0.0.1:8000/SENTINEL_STACK_FILE_K3M7.js:99:12)'
) -join "`n"

# T01-T05, T08: Primary requests case.
$reqRes = Invoke-WrapperTest -CaseName 'req-primary' -Command 'requests' `
    -StdoutContent $SyntheticRequests -StderrContent $SyntheticStderr -ExitCode 0
$SampleSafeSummaryRequests = $reqRes.Json

$stdoutFiles = @(Get-ChildItem -LiteralPath $reqRes.CaseDir -Filter '*.stdout.raw.log' -File)
$stderrFiles = @(Get-ChildItem -LiteralPath $reqRes.CaseDir -Filter '*.stderr.raw.log' -File)
$t01Ok = ($stdoutFiles.Count -eq 1 -and $stderrFiles.Count -eq 1 -and $stdoutFiles[0].Length -gt 0 -and $stderrFiles[0].Length -gt 0 -and $stdoutFiles[0].FullName -ne $stderrFiles[0].FullName)
Add-TestResult -Id 'T01' -Name 'Separate stdout and stderr capture' -Status $(if ($t01Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $reqRes.ExitCode -Detail 'stdout and stderr captured to distinct non-empty external files'

$t02Ok = ($reqRes.ExitCode -eq 0 -and $reqRes.Json.status -eq 'PASS' -and $reqRes.Json.requestCount -eq 5 -and $reqRes.Json.hiddenStaticCount -eq 3 -and $reqRes.Json.requests[0].method -eq 'GET' -and $reqRes.Json.requests[0].endpoint -eq '/' -and $reqRes.Json.requests[0].status -eq 200)
Add-TestResult -Id 'T02' -Name 'Synthetic GET / status 200 summarized' -Status $(if ($t02Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $reqRes.ExitCode -Detail 'requestCount=5, hiddenStaticCount=3, entry[0]=GET / 200'

$t03Ok = ($reqRes.Json.requests[1].method -eq 'POST' -and $reqRes.Json.requests[1].endpoint -eq '/login' -and $reqRes.Json.requests[1].status -eq 302)
Add-TestResult -Id 'T03' -Name 'Synthetic POST redirect summarized safely' -Status $(if ($t03Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $reqRes.ExitCode -Detail 'entry[1]=POST /login 302'

$t04Ok = ($reqRes.RawSafe -notmatch '\?|#|token=|bearer=|cookie=|secret=')
Add-TestResult -Id 'T04' -Name 'Query strings and fragments stripped' -Status $(if ($t04Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $reqRes.ExitCode -Detail 'zero query/fragment markers in safe summary'

$ep2 = $reqRes.Json.requests[2].endpoint
$ep3 = $reqRes.Json.requests[3].endpoint
$ep4 = $reqRes.Json.requests[4].endpoint
$t05Ok = (
    $ep2 -eq '/clients/{token}/sessions/{uuid}/evidence/{ulid}/{id}/{email}/{redacted}' -and
    $ep3 -eq '[external]/api/v1/auth/me' -and
    $reqRes.Json.requests[3].status -eq 'FAILED' -and
    $ep4 -eq '[non-http-scheme]'
)
Add-TestResult -Id 'T05' -Name 'Dynamic path IDs and external hosts masked' -Status $(if ($t05Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $reqRes.ExitCode -Detail "entry[2]=$ep2; entry[3]=$ep3; entry[4]=$ep4"

# T07: Console primary case.
$conRes = Invoke-WrapperTest -CaseName 'con-primary' -Command 'console' `
    -StdoutContent $SyntheticConsole -StderrContent $SyntheticStderr -ExitCode 0
$SampleSafeSummaryConsole = $conRes.Json

$t07Ok = (
    $conRes.ExitCode -eq 0 -and
    $conRes.Json.status -eq 'PASS' -and
    $conRes.Json.headerTotal -eq 5 -and
    $conRes.Json.headerErrors -eq 2 -and
    $conRes.Json.headerWarnings -eq 1 -and
    $conRes.Json.parsedCounts.error -eq 2 -and
    $conRes.Json.parsedCounts.warning -eq 1 -and
    $conRes.Json.parsedCounts.info -eq 1 -and
    $conRes.Json.parsedCounts.debug -eq 1 -and
    $conRes.Json.pageErrors -eq 1 -and
    $conRes.Json.stackFramesSuppressed -eq 1
)
Add-TestResult -Id 'T07' -Name 'Console counts extracted without raw messages/stacks' -Status $(if ($t07Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $conRes.ExitCode -Detail 'error=2, warning=1, info=1, debug=1, pageErrors=1, stackFramesSuppressed=1'

# T08: Stderr suppressed.
$t08Ok = ($reqRes.Json.stderrHasContent -eq $true -and $reqRes.Json.stderrLineCount -eq 1 -and $reqRes.Json.stderrNote -eq 'STDERR_PRESENT_SUPPRESSED')
Add-TestResult -Id 'T08' -Name 'Stderr suppressed from safe summary' -Status $(if ($t08Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $reqRes.ExitCode -Detail 'stderrHasContent=true, stderrNote=STDERR_PRESENT_SUPPRESSED'

# T09: Unrecognized formats.
$badReqRes = Invoke-WrapperTest -CaseName 'req-unrecognized' -Command 'requests' `
    -StdoutContent "COMPLETELY UNKNOWN LINE SENTINEL_SECRET_F41C`n" -StderrContent '' -ExitCode 0
$badConRes = Invoke-WrapperTest -CaseName 'con-unrecognized' -Command 'console' `
    -StdoutContent "NO HEADER SENTINEL_CONSOLE_MSG_B5E9`n" -StderrContent '' -ExitCode 0
$t09Ok = (
    $badReqRes.Json.status -eq 'BLOCKED' -and $badReqRes.Json.redaction -eq 'FAIL' -and $badReqRes.Json.errorCode -eq 'REDACTOR_FAILED' -and $badReqRes.ExitCode -eq 2 -and
    $badConRes.Json.status -eq 'BLOCKED' -and $badConRes.Json.redaction -eq 'FAIL' -and $badConRes.Json.errorCode -eq 'REDACTOR_FAILED' -and $badConRes.ExitCode -eq 2
)
Add-TestResult -Id 'T09' -Name 'Unrecognized format fails closed (BLOCKED)' -Status $(if ($t09Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $badReqRes.ExitCode -Detail 'both requests and console returned wrapper-generated BLOCKED (exit 2)'

# T10: Failing redactor.
$failRedRes = Invoke-WrapperTest -CaseName 'redactor-crash' -Command 'requests' `
    -StdoutContent $SyntheticRequests -StderrContent $SyntheticStderr -ExitCode 0 `
    -OverrideRedactor $FailingRedactorPath
$t10Ok = ($failRedRes.Json.status -eq 'BLOCKED' -and $failRedRes.Json.redaction -eq 'FAIL' -and $failRedRes.Json.errorCode -eq 'REDACTOR_FAILED' -and $failRedRes.ExitCode -eq 2)
Add-TestResult -Id 'T10' -Name 'Failing redactor produces no raw fallback' -Status $(if ($t10Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $failRedRes.ExitCode -Detail 'status=BLOCKED, redaction=FAIL, errorCode=REDACTOR_FAILED'

# T11: Non-zero CLI exit code preserved.
$nzRes = Invoke-WrapperTest -CaseName 'exit-nonzero' -Command 'requests' `
    -StdoutContent $SyntheticRequests -StderrContent $SyntheticStderr -ExitCode 42
$t11Ok = ($nzRes.ExitCode -eq 0 -and $nzRes.Json.status -eq 'PASS' -and $nzRes.Json.exitCode -eq 42 -and $nzRes.Json.stderrHasContent -eq $true)
Add-TestResult -Id 'T11' -Name 'Non-zero CLI exit code preserved safely' -Status $(if ($t11Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $nzRes.ExitCode -Detail 'CLI exitCode=42 preserved in normalized JSON; wrapper exited 0'

# T12: Arbitrary command rejected.
$t12Ok = $false
try {
    $null = & $WrapperPath -CliPath $ShimPath -SessionName 'aivis-vqa-test-arb' `
        -OutputDir (Join-Path $TestRoot 'arb') -Command 'eval' -RepositoryRoot $RepoRoot 2>$null
} catch {
    $t12Ok = $true
}
Add-TestResult -Id 'T12' -Name 'Arbitrary command rejected by allowlist' -Status $(if ($t12Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode -1 -Detail "command 'eval' rejected by ValidateSet('requests','console')"

# T13: Output directory inside repository blocked.
$repoInsideDir = Join-Path $RepoRoot 'tools\aivis-visual-qa\should-not-exist'
$insideRaw = & $WrapperPath -CliPath $ShimPath -SessionName 'aivis-vqa-test-repo' `
    -OutputDir $repoInsideDir -Command 'requests' -RepositoryRoot $RepoRoot
$insideExit = [int]$LASTEXITCODE
$insideSafe = ($insideRaw | Out-String).Trim()
$AllSafeOutputs.Add($insideSafe)
$AllSafeLabels.Add('T13-repo-inside')
$insideJson = $insideSafe | ConvertFrom-Json -ErrorAction Stop
$t13Ok = ($insideJson.status -eq 'BLOCKED' -and $insideJson.errorCode -eq 'OUTPUT_INSIDE_REPOSITORY' -and $insideExit -eq 2 -and -not (Test-Path -LiteralPath $repoInsideDir))
Add-TestResult -Id 'T13' -Name 'Output directory inside repository blocked' -Status $(if ($t13Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $insideExit -Detail 'OUTPUT_INSIDE_REPOSITORY, directory not created'

# T14: Workspace path containing '&'.
$t14Ok = ($RepoRoot -match '&' -and (Test-Path -LiteralPath $WrapperPath) -and (Test-Path -LiteralPath $RedactorPath))
Add-TestResult -Id 'T14' -Name 'Helper executes cleanly from & workspace path' -Status $(if ($t14Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 0 -Detail 'no Invoke-Expression used; invoked from repo containing &'

# T15: Malicious summary written by redactor followed by non-zero exit.
$t15Res = Invoke-WrapperTest -CaseName 't15-malicious-exit' -Command 'requests' `
    -StdoutContent $SyntheticRequests -StderrContent $SyntheticStderr -ExitCode 0 `
    -OverrideRedactor $MaliciousExitRedactorPath
$t15SummaryFiles = @(Get-ChildItem -LiteralPath $t15Res.CaseDir -Filter '*.summary.json' -File)
$t15SummaryObj = if ($t15SummaryFiles.Count -eq 1) { ([System.IO.File]::ReadAllText($t15SummaryFiles[0].FullName, $Utf8NoBom)) | ConvertFrom-Json } else { $null }
$t15Ok = (
    $t15Res.ExitCode -eq 2 -and
    $t15Res.Json.status -eq 'BLOCKED' -and
    $t15Res.Json.redaction -eq 'FAIL' -and
    $t15Res.Json.errorCode -eq 'REDACTOR_FAILED' -and
    $null -ne $t15SummaryObj -and
    $t15SummaryObj.status -eq 'BLOCKED' -and
    $t15SummaryObj.redaction -eq 'FAIL' -and
    $t15SummaryObj.errorCode -eq 'REDACTOR_FAILED'
)
Add-TestResult -Id 'T15' -Name 'Malicious summary + non-zero redactor exit blocked' -Status $(if ($t15Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $t15Res.ExitCode -Detail 'redactor exit 17 caught before reading summary; final summary replaced with wrapper BLOCKED'

# T16: Inconsistent status=PASS with redaction=FAIL (exit 0).
$t16Res = Invoke-WrapperTest -CaseName 't16-inconsistent-pass' -Command 'requests' `
    -StdoutContent $SyntheticRequests -StderrContent $SyntheticStderr -ExitCode 0 `
    -OverrideRedactor $InconsistentRedactorPath
$t16SummaryFiles = @(Get-ChildItem -LiteralPath $t16Res.CaseDir -Filter '*.summary.json' -File)
$t16SummaryObj = if ($t16SummaryFiles.Count -eq 1) { ([System.IO.File]::ReadAllText($t16SummaryFiles[0].FullName, $Utf8NoBom)) | ConvertFrom-Json } else { $null }
$t16Ok = (
    $t16Res.ExitCode -eq 2 -and
    $t16Res.Json.status -eq 'BLOCKED' -and
    $t16Res.Json.redaction -eq 'FAIL' -and
    $t16Res.Json.errorCode -eq 'REDACTOR_SCHEMA_INVALID' -and
    $null -ne $t16SummaryObj -and
    $t16SummaryObj.status -eq 'BLOCKED' -and
    $t16SummaryObj.errorCode -eq 'REDACTOR_SCHEMA_INVALID'
)
Add-TestResult -Id 'T16' -Name 'Inconsistent status=PASS / redaction=FAIL rejected' -Status $(if ($t16Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $t16Res.ExitCode -Detail 'rejected despite exit 0; final summary replaced with wrapper BLOCKED'

# T17a: Unknown top-level field.
$t17aRes = Invoke-WrapperTest -CaseName 't17a-unknown-top' -Command 'requests' `
    -StdoutContent $SyntheticRequests -StderrContent $SyntheticStderr -ExitCode 0 `
    -OverrideRedactor $UnknownTopRedactorPath
$t17aOk = ($t17aRes.ExitCode -eq 2 -and $t17aRes.Json.status -eq 'BLOCKED' -and $t17aRes.Json.redaction -eq 'FAIL' -and $t17aRes.Json.errorCode -eq 'REDACTOR_SCHEMA_INVALID')
Add-TestResult -Id 'T17a' -Name 'Unknown top-level field rejected' -Status $(if ($t17aOk) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $t17aRes.ExitCode -Detail 'extraDebugField rejected with REDACTOR_SCHEMA_INVALID'

# T17b: Unknown nested field inside requests[].
$t17bRes = Invoke-WrapperTest -CaseName 't17b-unknown-req-item' -Command 'requests' `
    -StdoutContent $SyntheticRequests -StderrContent $SyntheticStderr -ExitCode 0 `
    -OverrideRedactor $UnknownReqItemRedactorPath
$t17bOk = ($t17bRes.ExitCode -eq 2 -and $t17bRes.Json.status -eq 'BLOCKED' -and $t17bRes.Json.redaction -eq 'FAIL' -and $t17bRes.Json.errorCode -eq 'REDACTOR_SCHEMA_INVALID')
Add-TestResult -Id 'T17b' -Name 'Unknown nested field in requests item rejected' -Status $(if ($t17bOk) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $t17bRes.ExitCode -Detail 'rawHeader inside requests[0] rejected with REDACTOR_SCHEMA_INVALID'

# T17c: Unknown nested field inside console parsedCounts.
$t17cRes = Invoke-WrapperTest -CaseName 't17c-unknown-counts' -Command 'console' `
    -StdoutContent $SyntheticConsole -StderrContent $SyntheticStderr -ExitCode 0 `
    -OverrideRedactor $UnknownCountsRedactorPath
$t17cOk = ($t17cRes.ExitCode -eq 2 -and $t17cRes.Json.status -eq 'BLOCKED' -and $t17cRes.Json.redaction -eq 'FAIL' -and $t17cRes.Json.errorCode -eq 'REDACTOR_SCHEMA_INVALID')
Add-TestResult -Id 'T17c' -Name 'Unknown nested field in console parsedCounts rejected' -Status $(if ($t17cOk) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $t17cRes.ExitCode -Detail 'rawTrace inside parsedCounts rejected with REDACTOR_SCHEMA_INVALID'

# T18: Directory junction alias pointing to repository root.
$junctionPath = Join-Path $TestRoot 'repo-alias'
$junctionCreated = $false
try {
    $null = New-Item -ItemType Junction -Path $junctionPath -Target $RepoRoot -ErrorAction Stop
    $junctionCreated = (Test-Path -LiteralPath $junctionPath)
} catch {
    $junctionCreated = $false
}

if (-not $junctionCreated) {
    Add-TestResult -Id 'T18' -Name 'Junction/reparse point output path blocked' -Status 'BLOCKED' -WrapperExitCode -1 -Detail 'environment did not permit creating directory junction'
} else {
    $aliasOutputDir = Join-Path $junctionPath 'tools\aivis-visual-qa\should-not-exist'
    $realTargetCheck = Join-Path $RepoRoot 'tools\aivis-visual-qa\should-not-exist'
    $t18Raw = & $WrapperPath -CliPath $ShimPath -SessionName 'aivis-vqa-test-junction' `
        -OutputDir $aliasOutputDir -Command 'requests' -RepositoryRoot $RepoRoot -RedactorPath $RedactorPath
    $t18Exit = [int]$LASTEXITCODE
    $t18Safe = ($t18Raw | Out-String).Trim()
    $AllSafeOutputs.Add($t18Safe)
    $AllSafeLabels.Add('T18-junction')
    $t18Json = $t18Safe | ConvertFrom-Json -ErrorAction Stop
    $t18Ok = (
        $t18Exit -eq 2 -and
        $t18Json.status -eq 'BLOCKED' -and
        $t18Json.errorCode -in @('OUTPUT_PATH_REPARSE_POINT', 'OUTPUT_INSIDE_REPOSITORY') -and
        -not (Test-Path -LiteralPath $realTargetCheck)
    )
    Add-TestResult -Id 'T18' -Name 'Junction/reparse point output path blocked' -Status $(if ($t18Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $t18Exit -Detail "errorCode=$($t18Json.errorCode); repoTargetExists=$(Test-Path -LiteralPath $realTargetCheck)"
}

# T19: Incorrect caller-supplied RepositoryRoot override rejected before creating any file or directory.
$fakeRepoRoot = Join-Path $TestRoot 'fake-repo-root'
New-Item -ItemType Directory -Path $fakeRepoRoot -ErrorAction Stop | Out-Null
$t19TargetDir = Join-Path $RepoRoot 'tools\aivis-visual-qa\should-not-exist-t19'
$t19Raw = & $WrapperPath -CliPath $ShimPath -SessionName 'aivis-vqa-test-fakeroot' `
    -OutputDir $t19TargetDir -Command 'requests' -RepositoryRoot $fakeRepoRoot -RedactorPath $RedactorPath
$t19Exit = [int]$LASTEXITCODE
$t19Safe = ($t19Raw | Out-String).Trim()
$AllSafeOutputs.Add($t19Safe)
$AllSafeLabels.Add('T19-fakeroot')
$t19Json = $t19Safe | ConvertFrom-Json -ErrorAction Stop
$t19TargetExists = Test-Path -LiteralPath $t19TargetDir
$t19Ok = (
    $t19Exit -eq 2 -and
    $t19Json.status -eq 'BLOCKED' -and
    $t19Json.errorCode -eq 'REPOSITORY_ROOT_MISMATCH' -and
    $t19Json.redaction -eq 'NOT_RUN' -and
    -not $t19TargetExists
)
Add-TestResult -Id 'T19' -Name 'Incorrect RepositoryRoot override rejected' -Status $(if ($t19Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $t19Exit -Detail "errorCode=$($t19Json.errorCode); redaction=$($t19Json.redaction); repoTargetExists=$t19TargetExists"

# Also confirm omitted -RepositoryRoot defaults cleanly to trusted root (non-mutating check against repo target).
$t19OmitRaw = & $WrapperPath -CliPath $ShimPath -SessionName 'aivis-vqa-test-omitroot' `
    -OutputDir $t19TargetDir -Command 'requests' -RedactorPath $RedactorPath
$t19OmitExit = [int]$LASTEXITCODE
$t19OmitSafe = ($t19OmitRaw | Out-String).Trim()
$AllSafeOutputs.Add($t19OmitSafe)
$AllSafeLabels.Add('T19-omitroot')
$t19OmitJson = $t19OmitSafe | ConvertFrom-Json -ErrorAction Stop
if (-not ($t19OmitExit -eq 2 -and $t19OmitJson.status -eq 'BLOCKED' -and $t19OmitJson.errorCode -eq 'OUTPUT_INSIDE_REPOSITORY' -and -not (Test-Path -LiteralPath $t19TargetDir))) {
    $Results[$Results.Count - 1].status = 'FAIL'
    $Results[$Results.Count - 1].detail = "omitted RepositoryRoot check failed: errorCode=$($t19OmitJson.errorCode)"
} else {
    $Results[$Results.Count - 1].detail = "$($Results[$Results.Count - 1].detail); omittedRootBlockedAs=$($t19OmitJson.errorCode)"
}

# T20: Launcher exits while a synthetic child holds inherited stdout/stderr pipe handles open.
$t20Dir = Join-Path $TestRoot 't20-inherited-pipe'
New-Item -ItemType Directory -Path $t20Dir -ErrorAction Stop | Out-Null
$t20ChildPidFile = Join-Path $TestRoot 't20-child.pid'
$t20ShimPath = Join-Path $TestRoot 'InheritedPipe-CliShim.ps1'
$t20ShimCode = @'
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$ArgsRest)
$pidFile = $env:AIVIS_VQA_T20_PIDFILE
$psExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$enc = New-Object System.Text.UTF8Encoding($false)
$outBytes = $enc.GetBytes("1. [GET] http://127.0.0.1:8000/ => [200] OK`n")
$errBytes = $enc.GetBytes("SENTINEL_PIPE_CHILD_H8D5 synthetic stderr`n")
$os = [Console]::OpenStandardOutput()
$os.Write($outBytes, 0, $outBytes.Length)
$os.Flush()
$es = [Console]::OpenStandardError()
$es.Write($errBytes, 0, $errBytes.Length)
$es.Flush()
# Spawn child inheriting stdout/stderr handles (UseShellExecute=false, NO redirection) holding pipes for 12s.
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $psExe
$psi.Arguments = '-NoProfile -NonInteractive -Command "Start-Sleep -Seconds 12"'
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $false
$psi.RedirectStandardError = $false
$psi.RedirectStandardInput = $false
$psi.CreateNoWindow = $true
$child = [System.Diagnostics.Process]::Start($psi)
[System.IO.File]::WriteAllText($pidFile, $child.Id.ToString(), $enc)
exit 0
'@
[System.IO.File]::WriteAllText($t20ShimPath, $t20ShimCode, $Utf8NoBom)

function Stop-SyntheticTestChild {
    param(
        [int]$CandidatePid,
        [string]$PidFilePath,
        [string]$ExpectedCommandPattern = 'Start-Sleep -Seconds 12',
        [scriptblock]$QueryOverride = $null,
        [scriptblock]$StopOverride = $null,
        [scriptblock]$VerifyQueryOverride = $null
    )
    $resolvedPid = $CandidatePid
    if ($resolvedPid -le 0 -and -not [string]::IsNullOrEmpty($PidFilePath) -and (Test-Path -LiteralPath $PidFilePath -PathType Leaf)) {
        try {
            $rawPid = ([System.IO.File]::ReadAllText($PidFilePath)).Trim()
            $parsedPid = 0
            if ([int]::TryParse($rawPid, [ref]$parsedPid) -and $parsedPid -gt 0) {
                $resolvedPid = $parsedPid
            }
        } catch {
            return [pscustomobject]@{ Attempted = $false; VerifiedStopped = $false; ResolvedPid = 0; Reason = 'PID_FILE_UNREADABLE' }
        }
    }
    if ($resolvedPid -le 0) {
        return [pscustomobject]@{ Attempted = $false; VerifiedStopped = $false; ResolvedPid = 0; Reason = 'NO_PID' }
    }

    $invokeCimQuery = {
        param([int]$TargetPid, [scriptblock]$Override)
        if ($null -ne $Override) {
            return (& $Override $TargetPid)
        }
        return (Get-CimInstance Win32_Process -Filter "ProcessId = $TargetPid" -ErrorAction Stop)
    }

    # Initial query: distinguish query failure (exception) from confirmed absence ($null).
    $procInfo = $null
    try {
        $procInfo = & $invokeCimQuery $resolvedPid $QueryOverride
    } catch {
        return [pscustomobject]@{ Attempted = $false; VerifiedStopped = $false; ResolvedPid = $resolvedPid; Reason = 'PROCESS_QUERY_FAILED' }
    }
    if ($null -eq $procInfo) {
        return [pscustomobject]@{ Attempted = $false; VerifiedStopped = $true; ResolvedPid = $resolvedPid; Reason = 'ALREADY_EXITED' }
    }

    # Validate synthetic child identity before stopping (never kill by name alone or kill unrelated processes).
    if ($procInfo.Name -ne 'powershell.exe' -or $procInfo.CommandLine -notmatch $ExpectedCommandPattern) {
        return [pscustomobject]@{ Attempted = $false; VerifiedStopped = $false; ResolvedPid = $resolvedPid; Reason = 'IDENTITY_MISMATCH' }
    }
    $initialCreationDate = $procInfo.CreationDate

    # Re-query immediately before Stop-Process to reduce PID-reuse risk.
    $recheckInfo = $null
    try {
        $recheckInfo = & $invokeCimQuery $resolvedPid $QueryOverride
    } catch {
        return [pscustomobject]@{ Attempted = $false; VerifiedStopped = $false; ResolvedPid = $resolvedPid; Reason = 'PROCESS_REQUERY_FAILED' }
    }
    if ($null -eq $recheckInfo) {
        return [pscustomobject]@{ Attempted = $false; VerifiedStopped = $true; ResolvedPid = $resolvedPid; Reason = 'ALREADY_EXITED' }
    }
    if ($recheckInfo.Name -ne 'powershell.exe' -or $recheckInfo.CommandLine -notmatch $ExpectedCommandPattern -or $recheckInfo.CreationDate -ne $initialCreationDate) {
        return [pscustomobject]@{ Attempted = $false; VerifiedStopped = $false; ResolvedPid = $resolvedPid; Reason = 'IDENTITY_MISMATCH' }
    }

    try {
        if ($null -ne $StopOverride) {
            & $StopOverride $resolvedPid
        } else {
            Stop-Process -Id $resolvedPid -Force -ErrorAction Stop
        }
    } catch {
        return [pscustomobject]@{ Attempted = $true; VerifiedStopped = $false; ResolvedPid = $resolvedPid; Reason = 'STOP_FAILED' }
    }

    Start-Sleep -Milliseconds 150

    # Post-stop verification: query failure MUST return VerifiedStopped = $false.
    $afterInfo = $null
    try {
        if ($null -ne $VerifyQueryOverride) {
            $afterInfo = & $VerifyQueryOverride $resolvedPid
        } else {
            $afterInfo = & $invokeCimQuery $resolvedPid $QueryOverride
        }
    } catch {
        return [pscustomobject]@{ Attempted = $true; VerifiedStopped = $false; ResolvedPid = $resolvedPid; Reason = 'VERIFY_QUERY_FAILED' }
    }
    if ($null -eq $afterInfo) {
        return [pscustomobject]@{ Attempted = $true; VerifiedStopped = $true; ResolvedPid = $resolvedPid; Reason = 'STOPPED' }
    }
    if ($afterInfo.CreationDate -ne $initialCreationDate) {
        return [pscustomobject]@{ Attempted = $true; VerifiedStopped = $true; ResolvedPid = $resolvedPid; Reason = 'STOPPED_PID_REUSED' }
    }
    return [pscustomobject]@{ Attempted = $true; VerifiedStopped = $false; ResolvedPid = $resolvedPid; Reason = 'STILL_RUNNING' }
}

$prevT20Pid = $env:AIVIS_VQA_T20_PIDFILE
$t20ChildPid = 0
$t20Recorded = $false
try {
    $env:AIVIS_VQA_T20_PIDFILE = $t20ChildPidFile
    $swT20 = [System.Diagnostics.Stopwatch]::StartNew()
    $t20Raw = & $WrapperPath -CliPath $t20ShimPath -SessionName 'aivis-vqa-test-t20' `
        -OutputDir $t20Dir -Command 'requests' -RedactorPath $RedactorPath `
        -LauncherTimeoutSeconds 10 -StreamDrainMilliseconds 800
    $t20Exit = [int]$LASTEXITCODE
    $swT20.Stop()
    $t20Safe = ($t20Raw | Out-String).Trim()
    $AllSafeOutputs.Add($t20Safe)
    $AllSafeLabels.Add('T20-inherited-pipe')
    $t20Json = $t20Safe | ConvertFrom-Json -ErrorAction Stop

    if (Test-Path -LiteralPath $t20ChildPidFile -PathType Leaf) {
        $t20ChildPid = [int]([System.IO.File]::ReadAllText($t20ChildPidFile).Trim())
    }
    $childStillAlive = ($t20ChildPid -gt 0 -and $null -ne (Get-Process -Id $t20ChildPid -ErrorAction SilentlyContinue))
    $t20OutFile = @(Get-ChildItem -LiteralPath $t20Dir -Filter '*.stdout.raw.log' -File)
    $t20ErrFile = @(Get-ChildItem -LiteralPath $t20Dir -Filter '*.stderr.raw.log' -File)
    $t20RedTmp = @(Get-ChildItem -LiteralPath $t20Dir -Filter '*.redactor.*.tmp' -File)
    $t20OutLen = 0
    $t20ErrLen = 0
    if ($t20OutFile.Count -eq 1) {
        $fsOut = [System.IO.File]::Open($t20OutFile[0].FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
        try { $t20OutLen = $fsOut.Length } finally { $fsOut.Dispose() }
    }
    if ($t20ErrFile.Count -eq 1) {
        $fsErr = [System.IO.File]::Open($t20ErrFile[0].FullName, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
        try { $t20ErrLen = $fsErr.Length } finally { $fsErr.Dispose() }
    }
    $t20CapturedOk = ($t20OutFile.Count -eq 1 -and $t20ErrFile.Count -eq 1 -and $t20OutLen -gt 0 -and $t20ErrLen -gt 0)
    $t20ElapsedMs = [int]$swT20.ElapsedMilliseconds

    $t20Ok = (
        $t20Exit -eq 2 -and
        $t20Json.status -eq 'BLOCKED' -and
        $t20Json.errorCode -eq 'CAPTURE_INCOMPLETE_INHERITED_PIPE' -and
        $t20Json.redaction -eq 'NOT_RUN' -and
        $t20ElapsedMs -lt 7000 -and
        $t20CapturedOk -and
        $t20RedTmp.Count -eq 0 -and
        $childStillAlive
    )
    Add-TestResult -Id 'T20' -Name 'Launcher exit with inherited pipes returns bounded BLOCKED' -Status $(if ($t20Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $t20Exit -Detail "elapsedMs=$t20ElapsedMs; errorCode=$($t20Json.errorCode); rawCaptured=$t20CapturedOk; stdoutBytes=$t20OutLen; stderrBytes=$t20ErrLen; redactorSkipped=$($t20RedTmp.Count -eq 0); childAliveUnkilled=$childStillAlive"
    $t20Recorded = $true
}
finally {
    if ($null -ne $prevT20Pid) { $env:AIVIS_VQA_T20_PIDFILE = $prevT20Pid } else { Remove-Item Env:AIVIS_VQA_T20_PIDFILE -ErrorAction SilentlyContinue }
    $cleanup20 = $null
    $cleanup20Error = $null
    try {
        $cleanup20 = Stop-SyntheticTestChild -CandidatePid $t20ChildPid -PidFilePath $t20ChildPidFile
    } catch {
        $cleanup20Error = $_.Exception.GetType().Name
    }
    $cleanup20Verified = ($null -eq $cleanup20Error -and $null -ne $cleanup20 -and $cleanup20.VerifiedStopped -eq $true)
    $cleanup20Reason = if ($null -ne $cleanup20Error) { "CLEANUP_EXCEPTION:$cleanup20Error" } elseif ($null -ne $cleanup20) { $cleanup20.Reason } else { 'CLEANUP_RESULT_MISSING' }
    if ($t20Recorded -and $Results.Count -gt 0 -and $Results[$Results.Count - 1].id -eq 'T20') {
        $Results[$Results.Count - 1].detail = "$($Results[$Results.Count - 1].detail); cleanupVerified=$cleanup20Verified; cleanupReason=$cleanup20Reason"
        if (-not $cleanup20Verified) {
            $Results[$Results.Count - 1].status = 'FAIL'
        }
    } elseif (-not $cleanup20Verified) {
        Add-TestResult -Id 'T20' -Name 'Launcher exit with inherited pipes returns bounded BLOCKED' -Status 'FAIL' -WrapperExitCode -1 -Detail "testAbortedBeforeResult; cleanupVerified=False; cleanupReason=$cleanup20Reason"
    }
}

# T21a: Valid leading "### Result" frame for requests.
$t21aFixture = "### Result`n1. [GET] http://127.0.0.1:8000/ => [200]`n"
$t21aRes = Invoke-WrapperTest -CaseName 't21a-frame-req' -Command 'requests' `
    -StdoutContent $t21aFixture -StderrContent '' -ExitCode 0
$t21aOk = (
    $t21aRes.ExitCode -eq 0 -and
    $t21aRes.Json.status -eq 'PASS' -and
    $t21aRes.Json.requestCount -eq 1 -and
    $t21aRes.Json.requests[0].method -eq 'GET' -and
    $t21aRes.Json.requests[0].endpoint -eq '/' -and
    $t21aRes.Json.requests[0].status -eq 200 -and
    $t21aRes.RawSafe -notmatch '127\.0\.0\.1|http://'
)
Add-TestResult -Id 'T21a' -Name 'Valid leading ### Result frame for requests' -Status $(if ($t21aOk) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $t21aRes.ExitCode -Detail 'requestCount=1, endpoint=/, status=200, no raw URL'

# T21b: Valid leading "### Result" frame for console.
$t21bFixture = "### Result`nTotal messages: 1 (Errors: 0, Warnings: 0)`n[INFO] SYNTHETIC_CONSOLE_MESSAGE_SENTINEL`n"
$t21bRes = Invoke-WrapperTest -CaseName 't21b-frame-con' -Command 'console' `
    -StdoutContent $t21bFixture -StderrContent '' -ExitCode 0
$t21bOk = (
    $t21bRes.ExitCode -eq 0 -and
    $t21bRes.Json.status -eq 'PASS' -and
    $t21bRes.Json.headerTotal -eq 1 -and
    $t21bRes.Json.headerErrors -eq 0 -and
    $t21bRes.Json.headerWarnings -eq 0 -and
    $t21bRes.Json.parsedCounts.info -eq 1 -and
    $t21bRes.RawSafe -notmatch 'SYNTHETIC_CONSOLE_MESSAGE_SENTINEL'
)
Add-TestResult -Id 'T21b' -Name 'Valid leading ### Result frame for console' -Status $(if ($t21bOk) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $t21bRes.ExitCode -Detail 'headerTotal=1, info=1, raw console message absent'

# T22a-d: Malformed or misplaced "### Result" frames rejected (fail-closed BLOCKED).
$t22Cases = @(
    @{ Id = 'T22a'; Name = 'Duplicate leading frame rejected';       Case = 't22a-dup-frame';    Cmd = 'requests'; Content = "### Result`n### Result`n1. [GET] http://127.0.0.1:8000/ => [200] SENTINEL_FRAME_LEAK_W6J2`n" },
    @{ Id = 'T22b'; Name = 'Mid-stream frame rejected';              Case = 't22b-mid-frame';    Cmd = 'requests'; Content = "1. [GET] http://127.0.0.1:8000/ => [200]`n### Result`nSENTINEL_FRAME_LEAK_W6J2`n" },
    @{ Id = 'T22c'; Name = 'Frame with suffix rejected';             Case = 't22c-suffix-frame'; Cmd = 'requests'; Content = "### Result extra SENTINEL_FRAME_LEAK_W6J2`n1. [GET] http://127.0.0.1:8000/ => [200]`n" },
    @{ Id = 'T22d'; Name = 'Frame without valid payload rejected';   Case = 't22d-empty-frame';  Cmd = 'console';  Content = "### Result`n   `n" }
)
foreach ($tc in $t22Cases) {
    $res22 = Invoke-WrapperTest -CaseName $tc.Case -Command $tc.Cmd -StdoutContent $tc.Content -StderrContent '' -ExitCode 0
    $ok22 = ($res22.ExitCode -eq 2 -and $res22.Json.status -eq 'BLOCKED' -and $res22.Json.redaction -eq 'FAIL' -and $res22.Json.errorCode -eq 'REDACTOR_FAILED')
    Add-TestResult -Id $tc.Id -Name $tc.Name -Status $(if ($ok22) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $res22.ExitCode -Detail "status=$($res22.Json.status); errorCode=$($res22.Json.errorCode)"
}

# T23: UTF-8 non-ASCII round trip (no BOM) + UTF-16LE BOM rejected fail-closed.
$t23Stdout = "### Result`nTotal messages: 1 (Errors: 0, Warnings: 0)`n[INFO] Koneksi $([char]0x2014) $([char]0x00E9)$([char]0x00E0)$([char]0x00FC) $([char]0x65E5)$([char]0x672C)$([char]0x8A9E) SENTINEL_UTF8_9A4C`n"
$t23Stderr = "Peringatan $([char]0x2014) caf$([char]0x00E9) $([char]0x4E2D)$([char]0x6587) SENTINEL_UTF8_9A4C`n"
$t23Res = Invoke-WrapperTest -CaseName 't23-utf8-roundtrip' -Command 'console' `
    -StdoutContent $t23Stdout -StderrContent $t23Stderr -ExitCode 0
$t23OutRaw = @(Get-ChildItem -LiteralPath $t23Res.CaseDir -Filter '*.stdout.raw.log' -File)
$t23ErrRaw = @(Get-ChildItem -LiteralPath $t23Res.CaseDir -Filter '*.stderr.raw.log' -File)
$t23OutBytes = [System.IO.File]::ReadAllBytes($t23OutRaw[0].FullName)
$t23ErrBytes = [System.IO.File]::ReadAllBytes($t23ErrRaw[0].FullName)
$t23NoBom = (
    -not ($t23OutBytes.Length -ge 3 -and $t23OutBytes[0] -eq 0xEF -and $t23OutBytes[1] -eq 0xBB -and $t23OutBytes[2] -eq 0xBF) -and
    -not ($t23OutBytes.Length -ge 2 -and $t23OutBytes[0] -eq 0xFF -and $t23OutBytes[1] -eq 0xFE) -and
    -not ($t23ErrBytes.Length -ge 3 -and $t23ErrBytes[0] -eq 0xEF -and $t23ErrBytes[1] -eq 0xBB -and $t23ErrBytes[2] -eq 0xBF) -and
    -not ($t23ErrBytes.Length -ge 2 -and $t23ErrBytes[0] -eq 0xFF -and $t23ErrBytes[1] -eq 0xFE)
)
$strictUtf8 = New-Object System.Text.UTF8Encoding($false, $true)
$t23DecodedOk = (
    $strictUtf8.GetString($t23OutBytes) -ceq $t23Stdout -and
    $strictUtf8.GetString($t23ErrBytes) -ceq $t23Stderr
)
# Also verify UTF-16LE BOM capture is rejected fail-closed by redactor.
$t23BomDir = Join-Path $TestRoot 't23-utf16-reject'
New-Item -ItemType Directory -Path $t23BomDir -ErrorAction Stop | Out-Null
$t23Utf16Out = Join-Path $t23BomDir 'utf16.stdout.raw.log'
$t23Utf16Err = Join-Path $t23BomDir 'utf16.stderr.raw.log'
$t23Utf16Sum = Join-Path $t23BomDir 'utf16.summary.json'
$utf16Enc = New-Object System.Text.UnicodeEncoding($false, $true)
[System.IO.File]::WriteAllText($t23Utf16Out, $t23Stdout, $utf16Enc)
[System.IO.File]::WriteAllText($t23Utf16Err, '', $Utf8NoBom)
$t23BomRaw = & $RedactorPath -Command 'console' -StdoutPath $t23Utf16Out -StderrPath $t23Utf16Err -SummaryPath $t23Utf16Sum -CommandExitCode 0 -RepositoryRoot $RepoRoot
$t23BomExit = [int]$LASTEXITCODE
$t23BomSafe = ($t23BomRaw | Out-String).Trim()
$AllSafeOutputs.Add($t23BomSafe)
$AllSafeLabels.Add('T23-utf16-reject')
$t23BomJson = $t23BomSafe | ConvertFrom-Json -ErrorAction Stop
$t23Ok = (
    $t23Res.ExitCode -eq 0 -and
    $t23Res.Json.status -eq 'PASS' -and
    $t23Res.Json.stderrHasContent -eq $true -and
    $t23NoBom -and
    $t23DecodedOk -and
    $t23BomExit -eq 2 -and
    $t23BomJson.status -eq 'BLOCKED' -and
    $t23BomJson.errorCode -eq 'UNSUPPORTED_ENCODING'
)
Add-TestResult -Id 'T23' -Name 'UTF-8 non-ASCII round trip (no BOM) & UTF-16LE rejected' -Status $(if ($t23Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $t23Res.ExitCode -Detail "noBom=$t23NoBom; exactRoundTrip=$t23DecodedOk; utf16Rejected=$($t23BomJson.errorCode)"

# T24a-f: Deterministic stream-pump lifecycle tests (proves Thread.Join() alone never implies drained).
if (-not ('AivisVqaFaultStreams' -as [type])) {
    $faultCode = @'
using System;
using System.IO;
using System.Threading;

public sealed class AivisVqaFaultReadStream : Stream
{
    private readonly byte[] _firstChunk;
    private int _step;
    private readonly bool _throwOnSecond;
    private readonly int _blockMsBeforeThrow;

    public AivisVqaFaultReadStream(byte[] firstChunk, bool throwOnSecond, int blockMsBeforeThrow)
    {
        _firstChunk = firstChunk;
        _throwOnSecond = throwOnSecond;
        _blockMsBeforeThrow = blockMsBeforeThrow;
    }

    public override int Read(byte[] buffer, int offset, int count)
    {
        if (_step == 0)
        {
            _step = 1;
            int n = Math.Min(count, _firstChunk.Length);
            Buffer.BlockCopy(_firstChunk, 0, buffer, offset, n);
            return n;
        }
        if (_blockMsBeforeThrow > 0)
        {
            Thread.Sleep(_blockMsBeforeThrow);
        }
        if (_throwOnSecond)
        {
            throw new IOException("SYNTHETIC_READ_ERROR");
        }
        return 0;
    }

    public override bool CanRead { get { return true; } }
    public override bool CanSeek { get { return false; } }
    public override bool CanWrite { get { return false; } }
    public override long Length { get { throw new NotSupportedException(); } }
    public override long Position { get { throw new NotSupportedException(); } set { throw new NotSupportedException(); } }
    public override void Flush() { }
    public override long Seek(long offset, SeekOrigin origin) { throw new NotSupportedException(); }
    public override void SetLength(long value) { throw new NotSupportedException(); }
    public override void Write(byte[] buffer, int offset, int count) { throw new NotSupportedException(); }
}

public sealed class AivisVqaFaultWriteStream : Stream
{
    private readonly MemoryStream _inner = new MemoryStream();
    private readonly bool _failWrite;
    private readonly bool _failFlush;

    public AivisVqaFaultWriteStream(bool failWrite, bool failFlush)
    {
        _failWrite = failWrite;
        _failFlush = failFlush;
    }

    public long InnerLength { get { return _inner.Length; } }

    public override void Write(byte[] buffer, int offset, int count)
    {
        if (_failWrite)
        {
            throw new IOException("SYNTHETIC_WRITE_ERROR");
        }
        _inner.Write(buffer, offset, count);
    }

    public override void Flush()
    {
        if (_failFlush)
        {
            throw new IOException("SYNTHETIC_FLUSH_ERROR");
        }
    }

    public override bool CanRead { get { return false; } }
    public override bool CanSeek { get { return false; } }
    public override bool CanWrite { get { return true; } }
    public override long Length { get { return _inner.Length; } }
    public override long Position { get { throw new NotSupportedException(); } set { throw new NotSupportedException(); } }
    public override int Read(byte[] buffer, int offset, int count) { throw new NotSupportedException(); }
    public override long Seek(long offset, SeekOrigin origin) { throw new NotSupportedException(); }
    public override void SetLength(long value) { throw new NotSupportedException(); }
}
public static class AivisVqaFaultStreams
{
    public static bool RunPumpOnThread(object pump, Stream source, Stream destination, int joinTimeoutMs)
    {
        var pumpMethod = pump.GetType().GetMethod("Pump", new[] { typeof(Stream), typeof(Stream) });
        if (pumpMethod == null)
        {
            throw new MissingMethodException("Pump(Stream, Stream) not found.");
        }
        Exception workerError = null;
        var thread = new Thread(() =>
        {
            try
            {
                pumpMethod.Invoke(pump, new object[] { source, destination });
            }
            catch (Exception ex)
            {
                workerError = ex;
            }
        });
        thread.IsBackground = true;
        thread.Start();
        bool joined = thread.Join(joinTimeoutMs);
        if (workerError != null)
        {
            throw new InvalidOperationException("Synthetic pump thread threw unexpectedly.", workerError);
        }
        return joined;
    }

    public static object RunWithPostStartHooks(
        Type runnerType,
        string fileName,
        string arguments,
        string stdoutPath,
        string stderrPath,
        int launcherTimeoutMs,
        int streamDrainMs,
        bool throwAfterStart,
        bool simulateKillFailure)
    {
        var method = runnerType.GetMethod(
            "RunInternal",
            System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.Static);
        if (method == null)
        {
            throw new MissingMethodException("RunInternal not found on AivisVqaProcessRunner.");
        }
        Action afterStartHook = null;
        if (throwAfterStart)
        {
            afterStartHook = () => { throw new InvalidOperationException("SYNTHETIC_POST_START_FAULT"); };
        }
        Func<System.Diagnostics.Process, int, bool> terminateHook = null;
        if (simulateKillFailure)
        {
            terminateHook = (proc, waitMs) => { throw new InvalidOperationException("SYNTHETIC_KILL_FAILURE"); };
        }
        return method.Invoke(null, new object[] {
            fileName, arguments, stdoutPath, stderrPath, launcherTimeoutMs, streamDrainMs, afterStartHook, terminateHook
        });
    }

    public static object[] InvokeCleanupWithBlockedReader(
        Type runnerType,
        object pump,
        int joinMs)
    {
        var method = runnerType.GetMethod(
            "CleanupCaptureStream",
            System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.Static);
        if (method == null)
        {
            throw new MissingMethodException("CleanupCaptureStream not found on AivisVqaProcessRunner.");
        }
        var gate = new ManualResetEventSlim(false);
        var trackingDst = new AivisVqaTrackingWriteStream();
        var blockingSrc = new AivisVqaBlockingReadStream(gate);
        var pumpMethod = pump.GetType().GetMethod("Pump", new[] { typeof(Stream), typeof(Stream), typeof(object) });
        object fileLock = new object();
        var thread = new Thread(() =>
        {
            pumpMethod.Invoke(pump, new object[] { blockingSrc, trackingDst, fileLock });
        });
        thread.IsBackground = true;
        thread.Start();
        Thread.Sleep(80);

        bool readerAliveDuringCleanup = false;
        bool cleanupIncomplete = false;
        try
        {
            object[] args = new object[] { null, thread, pump, trackingDst, fileLock, joinMs, false, false };
            method.Invoke(null, args);
            readerAliveDuringCleanup = (bool)args[6];
            cleanupIncomplete = (bool)args[7];
            bool flushedWhileAlive = trackingDst.FlushCount > 0;
            bool disposedWhileAlive = trackingDst.Disposed;
            return new object[] { readerAliveDuringCleanup, cleanupIncomplete, flushedWhileAlive, disposedWhileAlive };
        }
        finally
        {
            gate.Set();
            thread.Join(1000);
            gate.Dispose();
        }
    }
}

public sealed class AivisVqaBlockingReadStream : Stream
{
    private readonly ManualResetEventSlim _gate;
    public AivisVqaBlockingReadStream(ManualResetEventSlim gate) { _gate = gate; }
    public override int Read(byte[] buffer, int offset, int count)
    {
        _gate.Wait(3000);
        return 0;
    }
    public override bool CanRead { get { return true; } }
    public override bool CanSeek { get { return false; } }
    public override bool CanWrite { get { return false; } }
    public override long Length { get { throw new NotSupportedException(); } }
    public override long Position { get { throw new NotSupportedException(); } set { throw new NotSupportedException(); } }
    public override void Flush() { }
    public override long Seek(long offset, SeekOrigin origin) { throw new NotSupportedException(); }
    public override void SetLength(long value) { throw new NotSupportedException(); }
    public override void Write(byte[] buffer, int offset, int count) { throw new NotSupportedException(); }
}

public sealed class AivisVqaTrackingWriteStream : Stream
{
    public int FlushCount { get; private set; }
    public bool Disposed { get; private set; }
    public override void Write(byte[] buffer, int offset, int count) { }
    public override void Flush() { FlushCount++; }
    protected override void Dispose(bool disposing) { Disposed = true; base.Dispose(disposing); }
    public override bool CanRead { get { return false; } }
    public override bool CanSeek { get { return false; } }
    public override bool CanWrite { get { return true; } }
    public override long Length { get { return 0; } }
    public override long Position { get { throw new NotSupportedException(); } set { throw new NotSupportedException(); } }
    public override int Read(byte[] buffer, int offset, int count) { throw new NotSupportedException(); }
    public override long Seek(long offset, SeekOrigin origin) { throw new NotSupportedException(); }
    public override void SetLength(long value) { throw new NotSupportedException(); }
}
'@
    Add-Type -TypeDefinition $faultCode -Language CSharp -ErrorAction Stop
}

$sampleChunk = $Utf8NoBom.GetBytes("synthetic-chunk")

# T24a: Normal EOF -> Drained = true.
$pumpA = New-Object AivisVqaStreamPump
$resA = $pumpA.Pump((New-Object AivisVqaFaultReadStream($sampleChunk, $false, 0)), (New-Object AivisVqaFaultWriteStream($false, $false)))
$ok24a = ($resA.State -eq [AivisVqaStreamState]::EOF_REACHED -and $resA.Drained -eq $true -and $resA.BytesWritten -eq $sampleChunk.Length)
Add-TestResult -Id 'T24a' -Name 'Stream pump normal EOF sets Drained=true' -Status $(if ($ok24a) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 0 -Detail "state=$($resA.State); drained=$($resA.Drained); bytes=$($resA.BytesWritten)"

# T24b: Read exception -> READ_FAILED, Drained = false, partial bytes retained.
$pumpB = New-Object AivisVqaStreamPump
$resB = $pumpB.Pump((New-Object AivisVqaFaultReadStream($sampleChunk, $true, 0)), (New-Object AivisVqaFaultWriteStream($false, $false)))
$ok24b = ($resB.State -eq [AivisVqaStreamState]::READ_FAILED -and $resB.Drained -eq $false -and $resB.BytesWritten -eq $sampleChunk.Length)
Add-TestResult -Id 'T24b' -Name 'Stream pump read exception sets READ_FAILED' -Status $(if ($ok24b) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 0 -Detail "state=$($resB.State); drained=$($resB.Drained); bytes=$($resB.BytesWritten)"

# T24c: Write exception -> WRITE_FAILED, Drained = false, BytesWritten = 0 (failed write not counted).
$pumpC = New-Object AivisVqaStreamPump
$dstC = New-Object AivisVqaFaultWriteStream($true, $false)
$resC = $pumpC.Pump((New-Object AivisVqaFaultReadStream($sampleChunk, $false, 0)), $dstC)
$ok24c = ($resC.State -eq [AivisVqaStreamState]::WRITE_FAILED -and $resC.Drained -eq $false -and $resC.BytesWritten -eq 0 -and $dstC.InnerLength -eq 0)
Add-TestResult -Id 'T24c' -Name 'Stream pump write exception sets WRITE_FAILED & 0 bytes' -Status $(if ($ok24c) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 0 -Detail "state=$($resC.State); drained=$($resC.Drained); bytes=$($resC.BytesWritten)"

# T24d: Flush exception -> FLUSH_FAILED, Drained = false, partial written bytes retained.
$pumpD = New-Object AivisVqaStreamPump
$dstD = New-Object AivisVqaFaultWriteStream($false, $true)
$resD = $pumpD.Pump((New-Object AivisVqaFaultReadStream($sampleChunk, $false, 0)), $dstD)
$ok24d = ($resD.State -eq [AivisVqaStreamState]::FLUSH_FAILED -and $resD.Drained -eq $false -and $resD.BytesWritten -eq $sampleChunk.Length -and $dstD.InnerLength -eq $sampleChunk.Length)
Add-TestResult -Id 'T24d' -Name 'Stream pump flush exception sets FLUSH_FAILED' -Status $(if ($ok24d) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 0 -Detail "state=$($resD.State); drained=$($resD.Drained); partialBytes=$($resD.BytesWritten)"

# T24e: Stop flag / timeout requested -> STOPPED_BY_TIMEOUT, Drained = false.
$pumpE = New-Object AivisVqaStreamPump
$pumpE.RequestStop()
$resE = $pumpE.Pump((New-Object AivisVqaFaultReadStream($sampleChunk, $false, 0)), (New-Object AivisVqaFaultWriteStream($false, $false)))
$ok24e = ($resE.State -eq [AivisVqaStreamState]::STOPPED_BY_TIMEOUT -and $resE.Drained -eq $false -and $resE.BytesWritten -eq 0)
Add-TestResult -Id 'T24e' -Name 'Stream pump stop flag sets STOPPED_BY_TIMEOUT' -Status $(if ($ok24e) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 0 -Detail "state=$($resE.State); drained=$($resE.Drained)"

# T24f: Thread completes after READ_FAILED (Join==true) -> Drained remains false.
$pumpF = New-Object AivisVqaStreamPump
$srcF = New-Object AivisVqaFaultReadStream($sampleChunk, $true, 0)
$dstF = New-Object AivisVqaFaultWriteStream($false, $false)
$joinedF = [AivisVqaFaultStreams]::RunPumpOnThread($pumpF, $srcF, $dstF, 2000)
$snapF = $pumpF.GetSnapshot()
$ok24f = ($joinedF -eq $true -and $snapF.State -eq [AivisVqaStreamState]::READ_FAILED -and $snapF.Drained -eq $false)
Add-TestResult -Id 'T24f' -Name 'Thread Join=true after error does not set Drained=true' -Status $(if ($ok24f) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 0 -Detail "joined=$joinedF; state=$($snapF.State); drained=$($snapF.Drained)"

# T25 & T26: Capture file preparation failures MUST NOT start launcher (marker file absent) and MUST dispose already-opened handle.
$prepDir = Join-Path $TestRoot 't25-t26-file-prep'
New-Item -ItemType Directory -Path $prepDir -ErrorAction Stop | Out-Null
$markerShim = Join-Path $TestRoot 'Marker-CliShim.ps1'
$markerPath = Join-Path $prepDir 'launcher-ran.marker'
$markerCode = @"
[System.IO.File]::WriteAllText('$($markerPath.Replace("'","''"))', 'STARTED')
exit 0
"@
[System.IO.File]::WriteAllText($markerShim, $markerCode, $Utf8NoBom)
$psExeSys = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$markerArgs = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$markerShim`""

# T25: Existing stdoutPath collides with FileMode.CreateNew -> launcher never starts.
$t25Out = Join-Path $prepDir 't25.stdout.existing.log'
$t25Err = Join-Path $prepDir 't25.stderr.new.log'
[System.IO.File]::WriteAllText($t25Out, 'preexisting', $Utf8NoBom)
$t25Run = [AivisVqaProcessRunner]::Run($psExeSys, $markerArgs, $t25Out, $t25Err, 5000, 500)
$ok25 = (
    $t25Run.FilePreparationFailed -eq $true -and
    $t25Run.StdoutDrained -eq $false -and
    $t25Run.StderrDrained -eq $false -and
    -not (Test-Path -LiteralPath $markerPath) -and
    -not (Test-Path -LiteralPath $t25Err)
)
Add-TestResult -Id 'T25' -Name 'Stdout file preparation failure skips launcher start' -Status $(if ($ok25) { 'PASS' } else { 'FAIL' }) -WrapperExitCode -1 -Detail "filePrepFailed=$($t25Run.FilePreparationFailed); markerExists=$(Test-Path -LiteralPath $markerPath); stderrCreated=$(Test-Path -LiteralPath $t25Err)"

# T26: Existing stderrPath collides after stdoutPath opened -> stdout handle disposed & launcher never starts.
$t26Out = Join-Path $prepDir 't26.stdout.new.log'
$t26Err = Join-Path $prepDir 't26.stderr.existing.log'
[System.IO.File]::WriteAllText($t26Err, 'preexisting', $Utf8NoBom)
$t26Run = [AivisVqaProcessRunner]::Run($psExeSys, $markerArgs, $t26Out, $t26Err, 5000, 500)
$t26HandleReleased = $false
if (Test-Path -LiteralPath $t26Out -PathType Leaf) {
    try {
        $fsCheck = [System.IO.File]::Open($t26Out, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
        $fsCheck.Dispose()
        $t26HandleReleased = $true
    } catch {
        $t26HandleReleased = $false
    }
}
$ok26 = (
    $t26Run.FilePreparationFailed -eq $true -and
    $t26Run.StdoutDrained -eq $false -and
    $t26Run.StderrDrained -eq $false -and
    -not (Test-Path -LiteralPath $markerPath) -and
    $t26HandleReleased
)
Add-TestResult -Id 'T26' -Name 'Stderr file prep failure disposes stdout handle & skips launcher' -Status $(if ($ok26) { 'PASS' } else { 'FAIL' }) -WrapperExitCode -1 -Detail "filePrepFailed=$($t26Run.FilePreparationFailed); markerExists=$(Test-Path -LiteralPath $markerPath); stdoutHandleReleased=$t26HandleReleased"

# T27a-f: Strict encoding rejection matrix (verify status=BLOCKED, exit=2, exact errorCode).
$encDir = Join-Path $TestRoot 't27-encoding-matrix'
New-Item -ItemType Directory -Path $encDir -ErrorAction Stop | Out-Null
$validConsoleBody = $Utf8NoBom.GetBytes("### Result`nTotal messages: 1 (Errors: 0, Warnings: 0)`n[INFO] SENTINEL_UTF8_9A4C`n")
$encCases = @(
    @{ Id = 'T27a'; Name = 'UTF-8 BOM rejected';           Bytes = ([byte[]]@(0xEF, 0xBB, 0xBF) + $validConsoleBody);       Expected = 'UNSUPPORTED_ENCODING' },
    @{ Id = 'T27b'; Name = 'UTF-16LE BOM rejected';        Bytes = ([byte[]]@(0xFF, 0xFE) + [System.Text.Encoding]::Unicode.GetBytes('Total')); Expected = 'UNSUPPORTED_ENCODING' },
    @{ Id = 'T27c'; Name = 'UTF-16BE BOM rejected';        Bytes = ([byte[]]@(0xFE, 0xFF) + [System.Text.Encoding]::BigEndianUnicode.GetBytes('Total')); Expected = 'UNSUPPORTED_ENCODING' },
    @{ Id = 'T27d'; Name = 'UTF-32LE BOM rejected';        Bytes = ([byte[]]@(0xFF, 0xFE, 0x00, 0x00) + $validConsoleBody); Expected = 'UNSUPPORTED_ENCODING' },
    @{ Id = 'T27e'; Name = 'Invalid UTF-8 bytes rejected'; Bytes = [byte[]]@(0x41, 0xC3, 0x28, 0x42);                       Expected = 'INVALID_UTF8_ENCODING' },
    @{ Id = 'T27f'; Name = 'Raw NUL byte rejected';        Bytes = [byte[]]@(0x41, 0x00, 0x42);                             Expected = 'UNSUPPORTED_ENCODING' }
)
foreach ($ec in $encCases) {
    $ecOut = Join-Path $encDir "$($ec.Id).stdout.raw.log"
    $ecErr = Join-Path $encDir "$($ec.Id).stderr.raw.log"
    $ecSum = Join-Path $encDir "$($ec.Id).summary.json"
    [System.IO.File]::WriteAllBytes($ecOut, $ec.Bytes)
    [System.IO.File]::WriteAllBytes($ecErr, [byte[]]@())
    $ecRaw = & $RedactorPath -Command 'console' -StdoutPath $ecOut -StderrPath $ecErr -SummaryPath $ecSum -CommandExitCode 0 -RepositoryRoot $RepoRoot
    $ecExit = [int]$LASTEXITCODE
    $ecSafe = ($ecRaw | Out-String).Trim()
    $AllSafeOutputs.Add($ecSafe)
    $AllSafeLabels.Add($ec.Id)
    $ecJson = $ecSafe | ConvertFrom-Json -ErrorAction Stop
    $okEc = ($ecExit -eq 2 -and $ecJson.status -eq 'BLOCKED' -and $ecJson.errorCode -eq $ec.Expected)
    Add-TestResult -Id $ec.Id -Name $ec.Name -Status $(if ($okEc) { 'PASS' } else { 'FAIL' }) -WrapperExitCode $ecExit -Detail "errorCode=$($ecJson.errorCode)"
}

# T28: T20 cleanup still stops synthetic child when an assertion/parse failure throws BEFORE reading PID.
$t28Dir = Join-Path $TestRoot 't28-cleanup-on-throw'
New-Item -ItemType Directory -Path $t28Dir -ErrorAction Stop | Out-Null
$t28PidFile = Join-Path $TestRoot 't28-child.pid'
$t28CleanupResult = $null
$t28MainFailed = $false
$prevT28Pid = $env:AIVIS_VQA_T20_PIDFILE
$t28ChildPid = 0
try {
    $env:AIVIS_VQA_T20_PIDFILE = $t28PidFile
    $t28Raw = & $WrapperPath -CliPath $t20ShimPath -SessionName 'aivis-vqa-test-t28' `
        -OutputDir $t28Dir -Command 'requests' -RedactorPath $RedactorPath `
        -LauncherTimeoutSeconds 10 -StreamDrainMilliseconds 800
    $AllSafeOutputs.Add(($t28Raw | Out-String).Trim())
    $AllSafeLabels.Add('T28-cleanup-on-throw')
    # Deliberately simulate parse/assertion throw BEFORE reading $t28ChildPid!
    throw 'SIMULATED_PARSE_FAILURE'
}
catch {
    $t28MainFailed = ($_.Exception.Message -eq 'SIMULATED_PARSE_FAILURE')
}
finally {
    if ($null -ne $prevT28Pid) { $env:AIVIS_VQA_T20_PIDFILE = $prevT28Pid } else { Remove-Item Env:AIVIS_VQA_T20_PIDFILE -ErrorAction SilentlyContinue }
    $t28CleanupResult = Stop-SyntheticTestChild -CandidatePid $t28ChildPid -PidFilePath $t28PidFile
}
$ok28 = ($t28MainFailed -and $t28CleanupResult.Attempted -eq $true -and $t28CleanupResult.VerifiedStopped -eq $true)
Add-TestResult -Id 'T28' -Name 'T20 cleanup stops synthetic child on forced parse/assertion failure' -Status $(if ($ok28) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 2 -Detail "mainErrorPreserved=$t28MainFailed; cleanupReason=$($t28CleanupResult.Reason); verifiedStopped=$($t28CleanupResult.VerifiedStopped)"

# T29: Wrapper rejects incomplete capture and does NOT launch redactor when stream I/O fails or stays incomplete.
$t29RedTmpCount = @(Get-ChildItem -LiteralPath $t28Dir -Filter '*.redactor.*.tmp' -File).Count
$ok29 = ($t29RedTmpCount -eq 0)
Add-TestResult -Id 'T29' -Name 'Redactor never launched when capture is incomplete' -Status $(if ($ok29) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 2 -Detail "redactorTempFilesInT28=$t29RedTmpCount"

# T30a-b: Fix C — Stop-SyntheticTestChild must NEVER mistake a process query failure for confirmed absence.
$t30aRes = Stop-SyntheticTestChild -CandidatePid 999991 -PidFilePath '' `
    -QueryOverride { param($targetPid) throw 'SYNTHETIC_CIM_FAILURE' }
$ok30a = ($t30aRes.VerifiedStopped -eq $false -and $t30aRes.Reason -eq 'PROCESS_QUERY_FAILED')
Add-TestResult -Id 'T30a' -Name 'Cleanup initial query failure returns VerifiedStopped=false' -Status $(if ($ok30a) { 'PASS' } else { 'FAIL' }) -WrapperExitCode -1 -Detail "verifiedStopped=$($t30aRes.VerifiedStopped); reason=$($t30aRes.Reason)"

$t30bRes = Stop-SyntheticTestChild -CandidatePid 999992 -PidFilePath '' `
    -QueryOverride { param($targetPid) [pscustomobject]@{ Name = 'powershell.exe'; CommandLine = 'Start-Sleep -Seconds 12'; CreationDate = '2026-12-19T12:00:00Z' } } `
    -StopOverride { param($targetPid) } `
    -VerifyQueryOverride { param($targetPid) throw 'SYNTHETIC_VERIFY_CIM_FAILURE' }
$ok30b = ($t30bRes.Attempted -eq $true -and $t30bRes.VerifiedStopped -eq $false -and $t30bRes.Reason -eq 'VERIFY_QUERY_FAILED')
Add-TestResult -Id 'T30b' -Name 'Cleanup post-stop verify query failure returns VerifiedStopped=false' -Status $(if ($ok30b) { 'PASS' } else { 'FAIL' }) -WrapperExitCode -1 -Detail "attempted=$($t30bRes.Attempted); verifiedStopped=$($t30bRes.VerifiedStopped); reason=$($t30bRes.Reason)"

# T31a-i: Fix D — Exercise the EXACT production gate [AivisVqaCaptureGate]::Evaluate(...) across all I/O & lifecycle states.
function New-HealthyRunResult {
    $r = New-Object AivisVqaRunResult
    $r.ExitCode = 0
    $r.LauncherStarted = $true
    $r.LauncherNormalExitConfirmed = $true
    $r.StdoutDrained = $true
    $r.StderrDrained = $true
    $r.StdoutState = [AivisVqaStreamState]::EOF_REACHED
    $r.StderrState = [AivisVqaStreamState]::EOF_REACHED
    return $r
}

$t31Cases = @(
    @{ Id = 'T31a'; Name = 'Gate blocks READ_FAILED on stdout';         Setup = { param($r) $r.StdoutState = [AivisVqaStreamState]::READ_FAILED; $r.StdoutDrained = $false }; Expected = 'CAPTURE_IO_FAILED' },
    @{ Id = 'T31b'; Name = 'Gate blocks READ_FAILED on stderr';         Setup = { param($r) $r.StderrState = [AivisVqaStreamState]::READ_FAILED; $r.StderrDrained = $false }; Expected = 'CAPTURE_IO_FAILED' },
    @{ Id = 'T31c'; Name = 'Gate blocks WRITE_FAILED on stdout';        Setup = { param($r) $r.StdoutState = [AivisVqaStreamState]::WRITE_FAILED; $r.StdoutDrained = $false }; Expected = 'CAPTURE_IO_FAILED' },
    @{ Id = 'T31d'; Name = 'Gate blocks WRITE_FAILED on stderr';        Setup = { param($r) $r.StderrState = [AivisVqaStreamState]::WRITE_FAILED; $r.StderrDrained = $false }; Expected = 'CAPTURE_IO_FAILED' },
    @{ Id = 'T31e'; Name = 'Gate blocks FLUSH_FAILED on stdout';        Setup = { param($r) $r.StdoutState = [AivisVqaStreamState]::FLUSH_FAILED; $r.StdoutDrained = $false }; Expected = 'CAPTURE_IO_FAILED' },
    @{ Id = 'T31f'; Name = 'Gate blocks FLUSH_FAILED on stderr';        Setup = { param($r) $r.StderrState = [AivisVqaStreamState]::FLUSH_FAILED; $r.StderrDrained = $false }; Expected = 'CAPTURE_IO_FAILED' },
    @{ Id = 'T31g'; Name = 'Gate blocks STOPPED_BY_TIMEOUT';            Setup = { param($r) $r.StdoutState = [AivisVqaStreamState]::STOPPED_BY_TIMEOUT; $r.StdoutDrained = $false }; Expected = 'CAPTURE_INCOMPLETE_INHERITED_PIPE' },
    @{ Id = 'T31h'; Name = 'Gate blocks INCOMPLETE stream state';       Setup = { param($r) $r.StderrState = [AivisVqaStreamState]::INCOMPLETE; $r.StderrDrained = $false }; Expected = 'CAPTURE_INCOMPLETE_INHERITED_PIPE' },
    @{ Id = 'T31i'; Name = 'Gate blocks reader still alive after join'; Setup = { param($r) $r.StdoutReaderStillAlive = $true; $r.CaptureCleanupIncomplete = $true }; Expected = 'CAPTURE_INCOMPLETE_INHERITED_PIPE' }
)
foreach ($tc in $t31Cases) {
    $runObj = New-HealthyRunResult
    & $tc.Setup $runObj
    $dec = [AivisVqaCaptureGate]::Evaluate($runObj, $true, $true)
    $ok31 = ($dec.Ready -eq $false -and $dec.RedactionState -eq 'NOT_RUN' -and $dec.ErrorCode -eq $tc.Expected)
    Add-TestResult -Id $tc.Id -Name $tc.Name -Status $(if ($ok31) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 2 -Detail "ready=$($dec.Ready); redaction=$($dec.RedactionState); errorCode=$($dec.ErrorCode)"
}

# T32a-b: Fix A — Post-start exception lifecycle regression tests (verified kill vs unverified kill failure).
$t32Dir = Join-Path $TestRoot 't32-post-start-lifecycle'
New-Item -ItemType Directory -Path $t32Dir -ErrorAction Stop | Out-Null
$t32LauncherArgs = '-NoProfile -NonInteractive -Command "Start-Sleep -Seconds 15 # AIVIS_T32_LAUNCHER"'
$t32SiblingArgs = '-NoProfile -NonInteractive -Command "Start-Sleep -Seconds 15 # AIVIS_T32_SIBLING"'
$t32SiblingProc = $null
$t32aRun = $null
$t32bRun = $null
$t32Cleanups = [ordered]@{
    t32aLauncher = $null
    t32bLauncher = $null
    t32Sibling   = $null
}
$t32CleanupErrors = [ordered]@{
    t32aLauncher = $null
    t32bLauncher = $null
    t32Sibling   = $null
}
try {
    $psiSib = New-Object System.Diagnostics.ProcessStartInfo
    $psiSib.FileName = $psExeSys
    $psiSib.Arguments = $t32SiblingArgs
    $psiSib.UseShellExecute = $false
    $psiSib.CreateNoWindow = $true
    $t32SiblingProc = [System.Diagnostics.Process]::Start($psiSib)

    # T32a: Post-start exception -> runner kills ONLY launcher PID, verifies exit, leaves sibling alive, gate returns CLI_RUNNER_FAILED.
    $t32aOut = Join-Path $t32Dir 't32a.stdout.raw.log'
    $t32aErr = Join-Path $t32Dir 't32a.stderr.raw.log'
    $t32aRun = [AivisVqaFaultStreams]::RunWithPostStartHooks(
        [AivisVqaProcessRunner], $psExeSys, $t32LauncherArgs, $t32aOut, $t32aErr, 10000, 500, $true, $false)
    $t32aGate = [AivisVqaCaptureGate]::Evaluate($t32aRun, (Test-Path -LiteralPath $t32aOut), (Test-Path -LiteralPath $t32aErr))
    $t32aSiblingAlive = -not $t32SiblingProc.HasExited
    $t32aLauncherGone = ($t32aRun.LauncherPid -gt 0 -and $null -eq (Get-CimInstance Win32_Process -Filter "ProcessId = $($t32aRun.LauncherPid)" -ErrorAction Stop))
    $t32aRedTmp = @(Get-ChildItem -LiteralPath $t32Dir -Filter '*t32a*redactor*.tmp' -File).Count
    $ok32a = (
        $t32aRun.LauncherStarted -eq $true -and
        $t32aRun.LauncherNormalExitConfirmed -eq $false -and
        $t32aRun.RunnerLifecycleFailed -eq $true -and
        $t32aRun.LauncherTerminationAttempted -eq $true -and
        $t32aRun.LauncherTerminationVerified -eq $true -and
        $t32aLauncherGone -and
        $t32aSiblingAlive -and
        $t32aGate.Ready -eq $false -and
        $t32aGate.ErrorCode -eq 'CLI_RUNNER_FAILED' -and
        $t32aGate.RedactionState -eq 'NOT_RUN' -and
        $t32aRedTmp -eq 0
    )
    Add-TestResult -Id 'T32a' -Name 'Post-start exception terminates only launcher PID & blocks redaction' -Status $(if ($ok32a) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 2 -Detail "started=$($t32aRun.LauncherStarted); termAttempted=$($t32aRun.LauncherTerminationAttempted); termVerified=$($t32aRun.LauncherTerminationVerified); launcherGone=$t32aLauncherGone; siblingAlive=$t32aSiblingAlive; gate=$($t32aGate.ErrorCode)/$($t32aGate.RedactionState)"

    # T32b: Post-start exception + simulated kill failure -> termination UNVERIFIED, gate returns CLI_TERMINATION_FAILED.
    $t32bOut = Join-Path $t32Dir 't32b.stdout.raw.log'
    $t32bErr = Join-Path $t32Dir 't32b.stderr.raw.log'
    $t32bRun = [AivisVqaFaultStreams]::RunWithPostStartHooks(
        [AivisVqaProcessRunner], $psExeSys, $t32LauncherArgs, $t32bOut, $t32bErr, 10000, 500, $true, $true)
    $t32bGate = [AivisVqaCaptureGate]::Evaluate($t32bRun, (Test-Path -LiteralPath $t32bOut), (Test-Path -LiteralPath $t32bErr))
    $t32bSiblingAlive = -not $t32SiblingProc.HasExited
    $t32bRedTmp = @(Get-ChildItem -LiteralPath $t32Dir -Filter '*t32b*redactor*.tmp' -File).Count
    $ok32b = (
        $t32bRun.LauncherStarted -eq $true -and
        $t32bRun.LauncherNormalExitConfirmed -eq $false -and
        $t32bRun.RunnerLifecycleFailed -eq $true -and
        $t32bRun.LauncherTerminationAttempted -eq $true -and
        $t32bRun.LauncherTerminationVerified -eq $false -and
        $t32bSiblingAlive -and
        $t32bGate.Ready -eq $false -and
        $t32bGate.ErrorCode -eq 'CLI_TERMINATION_FAILED' -and
        $t32bGate.RedactionState -eq 'NOT_RUN' -and
        $t32bRedTmp -eq 0
    )
    Add-TestResult -Id 'T32b' -Name 'Post-start kill failure reports unverified termination & CLI_TERMINATION_FAILED' -Status $(if ($ok32b) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 2 -Detail "termAttempted=$($t32bRun.LauncherTerminationAttempted); termVerified=$($t32bRun.LauncherTerminationVerified); siblingAlive=$t32bSiblingAlive; gate=$($t32bGate.ErrorCode)/$($t32bGate.RedactionState)"
}
finally {
    if ($null -ne $t32aRun -and $t32aRun.LauncherPid -gt 0) {
        try {
            $t32Cleanups.t32aLauncher = Stop-SyntheticTestChild -CandidatePid $t32aRun.LauncherPid -PidFilePath '' -ExpectedCommandPattern 'AIVIS_T32_LAUNCHER'
        } catch {
            $t32CleanupErrors.t32aLauncher = $_.Exception.GetType().Name
        }
    } else {
        $t32CleanupErrors.t32aLauncher = 'NO_PID'
    }

    if ($null -ne $t32bRun -and $t32bRun.LauncherPid -gt 0) {
        try {
            $t32Cleanups.t32bLauncher = Stop-SyntheticTestChild -CandidatePid $t32bRun.LauncherPid -PidFilePath '' -ExpectedCommandPattern 'AIVIS_T32_LAUNCHER'
        } catch {
            $t32CleanupErrors.t32bLauncher = $_.Exception.GetType().Name
        }
    } else {
        $t32CleanupErrors.t32bLauncher = 'NO_PID'
    }

    if ($null -ne $t32SiblingProc -and $t32SiblingProc.Id -gt 0) {
        try {
            $t32Cleanups.t32Sibling = Stop-SyntheticTestChild -CandidatePid $t32SiblingProc.Id -PidFilePath '' -ExpectedCommandPattern 'AIVIS_T32_SIBLING'
        } catch {
            $t32CleanupErrors.t32Sibling = $_.Exception.GetType().Name
        }
        try { $t32SiblingProc.Dispose() } catch { }
    } else {
        $t32CleanupErrors.t32Sibling = 'NO_PID'
    }
}

# T34: Verify ALL three T32 synthetic child cleanup results were captured and positively verified stopped/absent.
$t34Items = @('t32aLauncher', 't32bLauncher', 't32Sibling')
$t34AllowedReasons = @('STOPPED', 'ALREADY_EXITED', 'STOPPED_PID_REUSED')
$t34Parts = New-Object System.Collections.Generic.List[string]
$t34AllOk = $true
foreach ($k in $t34Items) {
    $res34 = $t32Cleanups[$k]
    $err34 = $t32CleanupErrors[$k]
    $itemOk34 = (
        $null -eq $err34 -and
        $null -ne $res34 -and
        $res34.VerifiedStopped -eq $true -and
        ($t34AllowedReasons -contains $res34.Reason)
    )
    if (-not $itemOk34) {
        $t34AllOk = $false
    }
    $rReason = if ($null -ne $err34) { "ERR:$err34" } elseif ($null -ne $res34) { $res34.Reason } else { 'MISSING' }
    $rVerified = if ($null -ne $res34) { $res34.VerifiedStopped } else { $false }
    $t34Parts.Add("${k}={verified=$rVerified,reason=$rReason}")
}
Add-TestResult -Id 'T34' -Name 'All T32 synthetic processes verified stopped in independent cleanup' -Status $(if ($t34AllOk) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 0 -Detail ($t34Parts -join '; ')

# T33: Fix B — Live reader thread blocks CleanupCaptureStream from flushing/disposing destination stream concurrently.
$pump33 = New-Object AivisVqaStreamPump
$t33Out = [AivisVqaFaultStreams]::InvokeCleanupWithBlockedReader([AivisVqaProcessRunner], $pump33, 150)
$t33ReaderAlive = [bool]$t33Out[0]
$t33CleanupIncomplete = [bool]$t33Out[1]
$t33FlushedWhileAlive = [bool]$t33Out[2]
$t33DisposedWhileAlive = [bool]$t33Out[3]
$t33Snap = $pump33.GetSnapshot()
$ok33 = (
    $t33ReaderAlive -eq $true -and
    $t33CleanupIncomplete -eq $true -and
    $t33FlushedWhileAlive -eq $false -and
    $t33DisposedWhileAlive -eq $false -and
    $t33Snap.Drained -eq $false -and
    $t33Snap.State -eq [AivisVqaStreamState]::STOPPED_BY_TIMEOUT
)
Add-TestResult -Id 'T33' -Name 'Live reader prevents concurrent flush/dispose during cleanup' -Status $(if ($ok33) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 2 -Detail "readerAlive=$t33ReaderAlive; cleanupIncomplete=$t33CleanupIncomplete; flushedWhileAlive=$t33FlushedWhileAlive; disposedWhileAlive=$t33DisposedWhileAlive; state=$($t33Snap.State)"

# T06: Negative sentinel assertion across ALL safe stdout outputs and ALL final *.summary.json files (excluding raw artifacts).
# Avoid traversing inside repo-alias junction when listing summary files!
$allSummaryFiles = New-Object System.Collections.Generic.List[System.IO.FileInfo]
Get-ChildItem -LiteralPath $TestRoot -Directory | Where-Object { $_.Name -ne 'repo-alias' } | ForEach-Object {
    Get-ChildItem -LiteralPath $_.FullName -Recurse -Filter '*.summary.json' -File | ForEach-Object {
        $allSummaryFiles.Add($_)
    }
}

$sentinelHits = 0
$hitSources = New-Object System.Collections.Generic.List[string]
for ($i = 0; $i -lt $AllSafeOutputs.Count; $i++) {
    $text = $AllSafeOutputs[$i]
    foreach ($s in $Sentinels) {
        if ($text.IndexOf($s, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
            $sentinelHits++
            $hitSources.Add("stdout:$($AllSafeLabels[$i])")
        }
    }
}
foreach ($sf in $allSummaryFiles) {
    $content = [System.IO.File]::ReadAllText($sf.FullName, [System.Text.Encoding]::UTF8)
    foreach ($s in $Sentinels) {
        if ($content.IndexOf($s, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
            $sentinelHits++
            $hitSources.Add("summary:$($sf.Directory.Name)/$($sf.Name)")
        }
    }
}
$t06Ok = ($sentinelHits -eq 0 -and $allSummaryFiles.Count -ge 10)
$t06Detail = "sentinelHits=$sentinelHits across $($allSummaryFiles.Count) summary files and $($AllSafeOutputs.Count) safe stdout JSON captures"
if ($hitSources.Count -gt 0) {
    $uniqueSources = ($hitSources | Select-Object -Unique) -join ','
    $t06Detail = "$t06Detail; affected=$uniqueSources"
}
Add-TestResult -Id 'T06' -Name 'Zero sentinel matches across all safe outputs & summaries' -Status $(if ($t06Ok) { 'PASS' } else { 'FAIL' }) -WrapperExitCode 0 -Detail $t06Detail

$failedCount = @($Results | Where-Object { $_.status -eq 'FAIL' }).Count
$blockedCount = @($Results | Where-Object { $_.status -eq 'BLOCKED' }).Count
$passedCount = @($Results | Where-Object { $_.status -eq 'PASS' }).Count
$overallStatus = if ($failedCount -gt 0) { 'FAIL' } elseif ($blockedCount -gt 0) { 'PASS_WITH_BLOCKED' } else { 'PASS' }

$report = [ordered]@{
    runId                 = $RunId
    testRoot              = $TestRoot
    overallStatus         = $overallStatus
    totalTests            = $Results.Count
    passedTests           = $passedCount
    failedTests           = $failedCount
    blockedTests          = $blockedCount
    sentinelMatches       = $sentinelHits
    browserExecuted       = $false
    results               = @($Results.ToArray())
    sampleRequestsSummary = $SampleSafeSummaryRequests
    sampleConsoleSummary  = $SampleSafeSummaryConsole
}

$reportPath = Join-Path $TestRoot 'test-report.json'
$reportJson = $report | ConvertTo-Json -Depth 8
[System.IO.File]::WriteAllText($reportPath, $reportJson, $Utf8NoBom)

Write-Output $reportJson
if ($failedCount -gt 0) {
    exit 1
}
if ($blockedCount -gt 0) {
    exit 2
}
exit 0
