<#
.SYNOPSIS
    Safe local wrapper for invoking @playwright/cli@0.1.27 `requests` or `console` diagnostics.

.DESCRIPTION
    Restricts execution strictly to allowlisted diagnostic commands (`requests`, `console`).
    Captures stdout and stderr separately to external files outside the repository without
    printing raw output to the terminal or agent context, enforces physical path / reparse-point
    checks (fail-closed against Windows junctions and symbolic links), runs the local redactor,
    strictly validates redactor exit code and exact allowlist JSON schema recursively, and emits
    only wrapper-normalized safe JSON.
    Never modifies global/user environment variables, never enables recording, and never uses
    Invoke-Expression. Compatible with Windows 11 and Windows PowerShell 5.1.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$CliPath,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$')]
    [string]$SessionName,

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$OutputDir,

    [Parameter(Mandatory = $true)]
    [ValidateSet('requests', 'console')]
    [string]$Command,

    [Parameter(Mandatory = $false)]
    [string]$RedactorPath = '',

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$RepositoryRoot = '',

    [Parameter(Mandatory = $false)]
    [ValidateSet('error', 'warning', 'info', 'debug')]
    [string]$MinLevel = 'info',

    [Parameter(Mandatory = $false)]
    [switch]$IncludeStatic,

    [Parameter(Mandatory = $false)]
    [switch]$All,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 300)]
    [int]$LauncherTimeoutSeconds = 30,

    [Parameter(Mandatory = $false)]
    [ValidateRange(100, 15000)]
    [int]$StreamDrainMilliseconds = 1500
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Reviewed exact allowlist matching Redact-PlaywrightDiagnostics.ps1 static route segments and placeholders.
$AllowedStaticSegments = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
@(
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
    'up', 'health', 'storage',
    '{uuid}', '{ulid}', '{id}', '{email}', '{token}', '{redacted}'
) | ForEach-Object { [void]$AllowedStaticSegments.Add($_) }

$AllowedMethods = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
@('GET', 'HEAD', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS') | ForEach-Object { [void]$AllowedMethods.Add($_) }

$AllowedLevels = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
@('error', 'warning', 'info', 'debug') | ForEach-Object { [void]$AllowedLevels.Add($_) }

# Compile handle-based Win32 final path resolver for canonical physical path verification (PS 5.1 safe).
if (-not ('AivisVqaNativePath' -as [type])) {
    $nativeCode = @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;
using Microsoft.Win32.SafeHandles;

public static class AivisVqaNativePath
{
    private const uint FILE_SHARE_READ = 0x00000001;
    private const uint FILE_SHARE_WRITE = 0x00000002;
    private const uint FILE_SHARE_DELETE = 0x00000004;
    private const uint OPEN_EXISTING = 3;
    private const uint FILE_FLAG_BACKUP_SEMANTICS = 0x02000000;
    private const uint VOLUME_NAME_DOS = 0x0;

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern SafeFileHandle CreateFileW(
        string lpFileName,
        uint dwDesiredAccess,
        uint dwShareMode,
        IntPtr lpSecurityAttributes,
        uint dwCreationDisposition,
        uint dwFlagsAndAttributes,
        IntPtr hTemplateFile);

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern uint GetFinalPathNameByHandleW(
        SafeFileHandle hFile,
        StringBuilder lpszFilePath,
        uint cchFilePath,
        uint dwFlags);

    public static string GetFinalPath(string existingPath)
    {
        using (SafeFileHandle handle = CreateFileW(
            existingPath,
            0,
            FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
            IntPtr.Zero,
            OPEN_EXISTING,
            FILE_FLAG_BACKUP_SEMANTICS,
            IntPtr.Zero))
        {
            if (handle.IsInvalid)
            {
                throw new Win32Exception(Marshal.GetLastWin32Error());
            }

            uint required = GetFinalPathNameByHandleW(handle, null, 0, VOLUME_NAME_DOS);
            if (required == 0)
            {
                throw new Win32Exception(Marshal.GetLastWin32Error());
            }

            StringBuilder sb = new StringBuilder((int)required + 1);
            uint copied = GetFinalPathNameByHandleW(handle, sb, (uint)sb.Capacity, VOLUME_NAME_DOS);
            if (copied == 0 || copied >= sb.Capacity)
            {
                throw new Win32Exception(Marshal.GetLastWin32Error());
            }

            string result = sb.ToString();
            if (result.StartsWith(@"\\?\UNC\", StringComparison.OrdinalIgnoreCase))
            {
                result = @"\\" + result.Substring(8);
            }
            else if (result.StartsWith(@"\\?\", StringComparison.OrdinalIgnoreCase))
            {
                result = result.Substring(4);
            }
            return result;
        }
    }
}
'@
    Add-Type -TypeDefinition $nativeCode -Language CSharp -ErrorAction Stop
}

function Write-Utf8NoBom {
    param(
        [string]$Path,
        [string]$Content
    )
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $enc)
}

function Get-NormalizedLexicalPath {
    param([string]$InputPath)
    if ([string]::IsNullOrWhiteSpace($InputPath)) {
        return $null
    }
    if ($InputPath.StartsWith('\\?\') -or $InputPath.StartsWith('\\.\')) {
        return $null
    }
    if (-not [System.IO.Path]::IsPathRooted($InputPath)) {
        return $null
    }
    return [System.IO.Path]::GetFullPath($InputPath)
}

function Test-AnyExistingAncestorIsReparsePoint {
    param([string]$FullPath)
    $current = $FullPath
    while (-not [string]::IsNullOrEmpty($current)) {
        if (Test-Path -LiteralPath $current) {
            try {
                $attrs = [System.IO.File]::GetAttributes($current)
            } catch {
                return [pscustomobject]@{ IsReparse = $false; Unverifiable = $true }
            }
            if (($attrs -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                return [pscustomobject]@{ IsReparse = $true; Unverifiable = $false }
            }
        }
        $parent = [System.IO.Path]::GetDirectoryName($current)
        if ([string]::IsNullOrEmpty($parent) -or $parent.Equals($current, [System.StringComparison]::OrdinalIgnoreCase)) {
            break
        }
        $current = $parent
    }
    return [pscustomobject]@{ IsReparse = $false; Unverifiable = $false }
}

function Resolve-PhysicalPathWithTail {
    param([string]$FullPath)
    $tailParts = New-Object System.Collections.Generic.List[string]
    $current = $FullPath
    while (-not [string]::IsNullOrEmpty($current)) {
        if (Test-Path -LiteralPath $current) {
            $resolvedBase = [AivisVqaNativePath]::GetFinalPath($current)
            $combined = $resolvedBase
            for ($i = $tailParts.Count - 1; $i -ge 0; $i--) {
                $combined = [System.IO.Path]::Combine($combined, $tailParts[$i])
            }
            return [System.IO.Path]::GetFullPath($combined)
        }
        $leaf = [System.IO.Path]::GetFileName($current)
        $parent = [System.IO.Path]::GetDirectoryName($current)
        if ([string]::IsNullOrEmpty($parent) -or $parent.Equals($current, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw 'NO_EXISTING_ANCESTOR'
        }
        if (-not [string]::IsNullOrEmpty($leaf)) {
            $tailParts.Add($leaf)
        }
        $current = $parent
    }
    throw 'PHYSICAL_RESOLUTION_FAILED'
}

function Test-PhysicalPathInsideDirectory {
    param(
        [string]$PhysicalCandidate,
        [string]$PhysicalDirectory
    )
    $sep = [System.IO.Path]::DirectorySeparatorChar.ToString()
    $dirTrimmed = $PhysicalDirectory.TrimEnd([System.IO.Path]::DirectorySeparatorChar)
    $candTrimmed = $PhysicalCandidate.TrimEnd([System.IO.Path]::DirectorySeparatorChar)
    if ($candTrimmed.Equals($dirTrimmed, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $true
    }
    $dirPrefix = $dirTrimmed + $sep
    return $candTrimmed.StartsWith($dirPrefix, [System.StringComparison]::OrdinalIgnoreCase)
}

function Test-ExternalOutputDirectorySafe {
    param(
        [string]$CandidateOutputDir,
        [string]$RepoRootPath
    )
    $outLex = Get-NormalizedLexicalPath -InputPath $CandidateOutputDir
    if ([string]::IsNullOrEmpty($outLex)) {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'INVALID_OUTPUT_PATH'; PhysicalPath = $null }
    }
    $repoLex = Get-NormalizedLexicalPath -InputPath $RepoRootPath
    if ([string]::IsNullOrEmpty($repoLex)) {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'OUTPUT_PATH_UNVERIFIABLE'; PhysicalPath = $null }
    }

    # Check existing ancestors for reparse points (junctions, symlinks, mount points) — fail closed.
    $outReparse = Test-AnyExistingAncestorIsReparsePoint -FullPath $outLex
    if ($outReparse.Unverifiable) {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'OUTPUT_PATH_UNVERIFIABLE'; PhysicalPath = $null }
    }
    if ($outReparse.IsReparse) {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'OUTPUT_PATH_REPARSE_POINT'; PhysicalPath = $null }
    }

    $repoReparse = Test-AnyExistingAncestorIsReparsePoint -FullPath $repoLex
    if ($repoReparse.Unverifiable) {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'OUTPUT_PATH_UNVERIFIABLE'; PhysicalPath = $null }
    }
    if ($repoReparse.IsReparse) {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'OUTPUT_PATH_REPARSE_POINT'; PhysicalPath = $null }
    }

    # Canonical handle-based resolution as defense in depth.
    try {
        $outPhysical = Resolve-PhysicalPathWithTail -FullPath $outLex
        $repoPhysical = Resolve-PhysicalPathWithTail -FullPath $repoLex
    } catch {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'OUTPUT_PATH_UNVERIFIABLE'; PhysicalPath = $null }
    }

    if (Test-PhysicalPathInsideDirectory -PhysicalCandidate $outPhysical -PhysicalDirectory $repoPhysical) {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'OUTPUT_INSIDE_REPOSITORY'; PhysicalPath = $null }
    }

    return [pscustomobject]@{ Safe = $true; ErrorCode = $null; PhysicalPath = $outPhysical }
}

function Format-WindowsArgument {
    param([string]$Arg)
    if ($null -eq $Arg) { return '""' }
    if ($Arg.Length -eq 0) { return '""' }
    if ($Arg -notmatch '[\s"&^|<>()]') {
        return $Arg
    }
    $escaped = $Arg -replace '(\\*)"', '$1$1\"'
    $escaped = $escaped -replace '(\\+)$', '$1$1'
    return '"' + $escaped + '"'
}

function Write-SafeBlockedJson {
    param(
        [string]$Cmd,
        [string]$ErrorCode,
        [int]$ExitCode,
        [bool]$StdoutCaptured,
        [bool]$StderrCaptured,
        [string]$RedactionState,
        [string]$SummaryFilePath,
        [bool]$DeleteSummaryOnWriteFailure = $false
    )
    $obj = [ordered]@{
        status         = 'BLOCKED'
        command        = $Cmd
        exitCode       = $ExitCode
        stdoutCaptured = $StdoutCaptured
        stderrCaptured = $StderrCaptured
        redaction      = $RedactionState
        errorCode      = $ErrorCode
    }
    if (-not [string]::IsNullOrEmpty($SummaryFilePath)) {
        $obj['summaryPath'] = $SummaryFilePath
    }
    $json = $obj | ConvertTo-Json -Depth 6
    if (-not [string]::IsNullOrEmpty($SummaryFilePath)) {
        $replaced = $false
        try {
            $parent = Split-Path -Parent $SummaryFilePath
            if (Test-Path -LiteralPath $parent -PathType Container) {
                Write-Utf8NoBom -Path $SummaryFilePath -Content $json
                $replaced = $true
            }
        } catch {
            $replaced = $false
        }
        # Fail-closed: if replacing an untrusted summary written by this run fails, delete only that unique summary file.
        if (-not $replaced -and $DeleteSummaryOnWriteFailure) {
            try {
                if (Test-Path -LiteralPath $SummaryFilePath -PathType Leaf) {
                    Remove-Item -LiteralPath $SummaryFilePath -Force -ErrorAction Stop
                }
            } catch {
                # Suppress secondary filesystem error; emit safe BLOCKED JSON only.
            }
        }
    }
    Write-Output $json
}

# Compile bounded process runner separating launcher exit from pipe EOF drain (PS 5.1 safe).
# Tracks independent thread-safe stream states; Thread.Join() alone never implies drained.
if (-not ('AivisVqaProcessRunner' -as [type])) {
    $runnerCode = @'
using System;
using System.Diagnostics;
using System.IO;
using System.Threading;

public enum AivisVqaStreamState
{
    INCOMPLETE = 0,
    EOF_REACHED = 1,
    READ_FAILED = 2,
    WRITE_FAILED = 3,
    FLUSH_FAILED = 4,
    STOPPED_BY_TIMEOUT = 5
}

public sealed class AivisVqaStreamCaptureResult
{
    public AivisVqaStreamState State { get; set; }
    public long BytesWritten { get; set; }
    public bool Drained { get; set; }
}

public sealed class AivisVqaRunResult
{
    public int ExitCode { get; set; }
    public bool FilePreparationFailed { get; set; }
    public bool StartFailed { get; set; }
    public bool LauncherStarted { get; set; }
    public bool LauncherNormalExitConfirmed { get; set; }
    public int LauncherPid { get; set; }
    public bool RunnerLifecycleFailed { get; set; }
    public bool LauncherTerminationAttempted { get; set; }
    public bool LauncherTerminationVerified { get; set; }
    public bool TimedOut { get; set; }
    public bool StdoutDrained { get; set; }
    public bool StderrDrained { get; set; }
    public bool StdoutReaderStillAlive { get; set; }
    public bool StderrReaderStillAlive { get; set; }
    public bool CaptureCleanupIncomplete { get; set; }
    public AivisVqaStreamState StdoutState { get; set; }
    public AivisVqaStreamState StderrState { get; set; }
    public long StdoutBytes { get; set; }
    public long StderrBytes { get; set; }
}

public sealed class AivisVqaCaptureGateDecision
{
    public bool Ready { get; set; }
    public string ErrorCode { get; set; }
    public string RedactionState { get; set; }
    public bool UseNegativeExitCode { get; set; }
}

public static class AivisVqaCaptureGate
{
    public static AivisVqaCaptureGateDecision Evaluate(
        AivisVqaRunResult run,
        bool stdoutFileExists,
        bool stderrFileExists)
    {
        if (run == null)
        {
            return Block("CLI_RUNNER_FAILED", true);
        }
        if (run.FilePreparationFailed)
        {
            return Block("CAPTURE_FILE_PREPARATION_FAILED", true);
        }
        if (run.StartFailed)
        {
            return Block("CLI_START_FAILED", true);
        }
        if (run.LauncherStarted && !run.LauncherNormalExitConfirmed &&
            run.LauncherTerminationAttempted && !run.LauncherTerminationVerified)
        {
            return Block("CLI_TERMINATION_FAILED", true);
        }
        if (run.TimedOut)
        {
            return Block("CLI_TIMEOUT", true);
        }
        if (run.RunnerLifecycleFailed)
        {
            return Block("CLI_RUNNER_FAILED", true);
        }
        if (run.LauncherStarted && !run.LauncherNormalExitConfirmed &&
            !run.LauncherTerminationVerified)
        {
            return Block("CLI_TERMINATION_FAILED", true);
        }
        if (!stdoutFileExists || !stderrFileExists)
        {
            return Block("RAW_CAPTURE_FAILED", false);
        }
        if (IsIoFailure(run.StdoutState) || IsIoFailure(run.StderrState))
        {
            return Block("CAPTURE_IO_FAILED", false);
        }
        if (run.StdoutReaderStillAlive || run.StderrReaderStillAlive || run.CaptureCleanupIncomplete)
        {
            return Block("CAPTURE_INCOMPLETE_INHERITED_PIPE", false);
        }
        if (!run.StdoutDrained || !run.StderrDrained ||
            run.StdoutState != AivisVqaStreamState.EOF_REACHED ||
            run.StderrState != AivisVqaStreamState.EOF_REACHED)
        {
            return Block("CAPTURE_INCOMPLETE_INHERITED_PIPE", false);
        }
        return new AivisVqaCaptureGateDecision
        {
            Ready = true,
            ErrorCode = null,
            RedactionState = null,
            UseNegativeExitCode = false
        };
    }

    private static bool IsIoFailure(AivisVqaStreamState state)
    {
        return state == AivisVqaStreamState.READ_FAILED
            || state == AivisVqaStreamState.WRITE_FAILED
            || state == AivisVqaStreamState.FLUSH_FAILED;
    }

    private static AivisVqaCaptureGateDecision Block(string errorCode, bool useNegativeExitCode)
    {
        return new AivisVqaCaptureGateDecision
        {
            Ready = false,
            ErrorCode = errorCode,
            RedactionState = "NOT_RUN",
            UseNegativeExitCode = useNegativeExitCode
        };
    }
}

public sealed class AivisVqaStreamPump
{
    private readonly object _sync = new object();
    private bool _stopRequested;
    private AivisVqaStreamState _state = AivisVqaStreamState.INCOMPLETE;
    private long _bytesWritten;

    public void RequestStop()
    {
        lock (_sync)
        {
            _stopRequested = true;
        }
    }

    public bool IsStopRequested()
    {
        lock (_sync)
        {
            return _stopRequested;
        }
    }

    private void RecordFailureStateIfUnset(AivisVqaStreamState failureState)
    {
        lock (_sync)
        {
            if (_state == AivisVqaStreamState.INCOMPLETE || _state == AivisVqaStreamState.EOF_REACHED)
            {
                _state = failureState;
            }
        }
    }

    public void MarkTimedOutIfIncomplete()
    {
        lock (_sync)
        {
            if (_state == AivisVqaStreamState.INCOMPLETE)
            {
                _state = AivisVqaStreamState.STOPPED_BY_TIMEOUT;
            }
        }
    }

    public void MarkFlushFailed()
    {
        RecordFailureStateIfUnset(AivisVqaStreamState.FLUSH_FAILED);
    }

    public AivisVqaStreamCaptureResult GetSnapshot()
    {
        lock (_sync)
        {
            return new AivisVqaStreamCaptureResult
            {
                State = _state,
                BytesWritten = _bytesWritten,
                Drained = (_state == AivisVqaStreamState.EOF_REACHED)
            };
        }
    }

    public AivisVqaStreamCaptureResult Pump(Stream source, Stream destination)
    {
        return Pump(source, destination, new object());
    }

    public AivisVqaStreamCaptureResult Pump(Stream source, Stream destination, object destinationLock)
    {
        object writeSync = destinationLock ?? new object();
        var buf = new byte[8192];
        while (true)
        {
            if (IsStopRequested())
            {
                RecordFailureStateIfUnset(AivisVqaStreamState.STOPPED_BY_TIMEOUT);
                return GetSnapshot();
            }

            int n;
            try
            {
                n = source.Read(buf, 0, buf.Length);
            }
            catch
            {
                if (IsStopRequested())
                {
                    RecordFailureStateIfUnset(AivisVqaStreamState.STOPPED_BY_TIMEOUT);
                }
                else
                {
                    RecordFailureStateIfUnset(AivisVqaStreamState.READ_FAILED);
                }
                return GetSnapshot();
            }

            if (n == 0)
            {
                // Normal EOF reached: flush destination under shared lock before declaring EOF_REACHED / drained.
                try
                {
                    lock (writeSync)
                    {
                        destination.Flush();
                    }
                }
                catch
                {
                    RecordFailureStateIfUnset(AivisVqaStreamState.FLUSH_FAILED);
                    return GetSnapshot();
                }

                lock (_sync)
                {
                    if (_state == AivisVqaStreamState.INCOMPLETE)
                    {
                        _state = AivisVqaStreamState.EOF_REACHED;
                    }
                }
                return GetSnapshot();
            }

            if (n < 0)
            {
                RecordFailureStateIfUnset(AivisVqaStreamState.READ_FAILED);
                return GetSnapshot();
            }

            try
            {
                lock (writeSync)
                {
                    destination.Write(buf, 0, n);
                }
            }
            catch
            {
                RecordFailureStateIfUnset(AivisVqaStreamState.WRITE_FAILED);
                return GetSnapshot();
            }

            // Count bytes ONLY after Write succeeds.
            lock (_sync)
            {
                _bytesWritten += n;
            }

            try
            {
                lock (writeSync)
                {
                    destination.Flush();
                }
            }
            catch
            {
                RecordFailureStateIfUnset(AivisVqaStreamState.FLUSH_FAILED);
                return GetSnapshot();
            }
        }
    }
}

public static class AivisVqaProcessRunner
{
    public static AivisVqaRunResult Run(
        string fileName,
        string arguments,
        string stdoutPath,
        string stderrPath,
        int launcherTimeoutMs,
        int streamDrainMs)
    {
        return RunInternal(fileName, arguments, stdoutPath, stderrPath, launcherTimeoutMs, streamDrainMs, null, null);
    }

    private static void TerminateLauncherSinglePid(
        Process proc,
        AivisVqaRunResult result,
        int waitMs,
        Func<Process, int, bool> terminateTestHook)
    {
        if (proc == null || !result.LauncherStarted || result.LauncherNormalExitConfirmed)
        {
            return;
        }

        // Check whether the launcher is still running before issuing termination.
        try
        {
            if (proc.HasExited)
            {
                result.LauncherTerminationVerified = true;
                return;
            }
        }
        catch
        {
            // Exit status unverifiable; proceed to bounded termination attempt.
        }

        result.LauncherTerminationAttempted = true;
        bool killSucceeded = false;
        try
        {
            if (terminateTestHook != null)
            {
                killSucceeded = terminateTestHook(proc, waitMs);
            }
            else
            {
                // Single-PID kill only (never taskkill /T, never process-tree, never browser daemon).
                proc.Kill();
                killSucceeded = true;
            }
        }
        catch
        {
            killSucceeded = false;
        }

        bool exitedConfirmed = false;
        try
        {
            if (proc.WaitForExit(waitMs))
            {
                try
                {
                    exitedConfirmed = proc.HasExited;
                }
                catch
                {
                    exitedConfirmed = false;
                }
            }
        }
        catch
        {
            exitedConfirmed = false;
        }

        // Never report verified termination unless process exit was positively confirmed.
        result.LauncherTerminationVerified = exitedConfirmed;
        if (!killSucceeded && !exitedConfirmed)
        {
            result.LauncherTerminationVerified = false;
        }
    }

    private static void CleanupCaptureStream(
        Stream pipeStream,
        Thread readerThread,
        AivisVqaStreamPump pump,
        Stream destinationStream,
        object destinationLock,
        int joinMs,
        out bool readerStillAlive,
        out bool cleanupIncomplete)
    {
        readerStillAlive = false;
        cleanupIncomplete = false;
        pump.RequestStop();

        if (pipeStream != null)
        {
            try { pipeStream.Dispose(); } catch { }
        }

        if (readerThread != null && readerThread.IsAlive)
        {
            try { readerThread.Join(joinMs); } catch { }
        }

        readerStillAlive = (readerThread != null && readerThread.IsAlive);
        if (readerStillAlive)
        {
            // Do NOT flush or dispose destination while reader thread may still be writing.
            pump.MarkTimedOutIfIncomplete();
            cleanupIncomplete = true;
            return;
        }

        if (destinationStream != null)
        {
            lock (destinationLock)
            {
                try
                {
                    destinationStream.Flush();
                }
                catch
                {
                    pump.MarkFlushFailed();
                    cleanupIncomplete = true;
                }
                try
                {
                    destinationStream.Dispose();
                }
                catch
                {
                    pump.MarkFlushFailed();
                    cleanupIncomplete = true;
                }
            }
        }
    }

    private static AivisVqaRunResult RunInternal(
        string fileName,
        string arguments,
        string stdoutPath,
        string stderrPath,
        int launcherTimeoutMs,
        int streamDrainMs,
        Action afterStartTestHook,
        Func<Process, int, bool> terminateTestHook)
    {
        var result = new AivisVqaRunResult
        {
            ExitCode = -1,
            FilePreparationFailed = false,
            StartFailed = false,
            LauncherStarted = false,
            LauncherNormalExitConfirmed = false,
            LauncherPid = 0,
            RunnerLifecycleFailed = false,
            LauncherTerminationAttempted = false,
            LauncherTerminationVerified = false,
            TimedOut = false,
            StdoutDrained = false,
            StderrDrained = false,
            StdoutReaderStillAlive = false,
            StderrReaderStillAlive = false,
            CaptureCleanupIncomplete = false,
            StdoutState = AivisVqaStreamState.INCOMPLETE,
            StderrState = AivisVqaStreamState.INCOMPLETE,
            StdoutBytes = 0,
            StderrBytes = 0
        };

        // Fix B: Prepare BOTH capture files BEFORE starting the launcher process.
        FileStream outFile = null;
        FileStream errFile = null;
        try
        {
            outFile = new FileStream(stdoutPath, FileMode.CreateNew, FileAccess.Write, FileShare.Read);
            errFile = new FileStream(stderrPath, FileMode.CreateNew, FileAccess.Write, FileShare.Read);
        }
        catch
        {
            if (outFile != null) { try { outFile.Dispose(); } catch { } }
            if (errFile != null) { try { errFile.Dispose(); } catch { } }
            result.FilePreparationFailed = true;
            return result;
        }

        var outPump = new AivisVqaStreamPump();
        var errPump = new AivisVqaStreamPump();
        object outFileLock = new object();
        object errFileLock = new object();

        var psi = new ProcessStartInfo
        {
            FileName = fileName,
            Arguments = arguments,
            UseShellExecute = false,
            RedirectStandardInput = true,
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            CreateNoWindow = true
        };

        Process proc = null;
        Thread outThread = null;
        Thread errThread = null;
        Stream outStream = null;
        Stream errStream = null;
        bool outReaderAlive = false;
        bool errReaderAlive = false;
        bool outCleanupIncomplete = false;
        bool errCleanupIncomplete = false;

        try
        {
            proc = new Process { StartInfo = psi };
            bool started;
            try
            {
                started = proc.Start();
            }
            catch
            {
                result.StartFailed = true;
                return result;
            }

            if (!started)
            {
                result.StartFailed = true;
                return result;
            }

            result.LauncherStarted = true;
            try { result.LauncherPid = proc.Id; } catch { }

            // Close stdin immediately so shims checking ExpectingInput never block.
            try { proc.StandardInput.Close(); } catch { }

            outStream = proc.StandardOutput.BaseStream;
            errStream = proc.StandardError.BaseStream;

            outThread = new Thread(() =>
            {
                try
                {
                    outPump.Pump(outStream, outFile, outFileLock);
                }
                catch
                {
                    outPump.MarkFlushFailed();
                }
            }) { IsBackground = true };

            errThread = new Thread(() =>
            {
                try
                {
                    errPump.Pump(errStream, errFile, errFileLock);
                }
                catch
                {
                    errPump.MarkFlushFailed();
                }
            }) { IsBackground = true };

            outThread.Start();
            errThread.Start();

            if (afterStartTestHook != null)
            {
                afterStartTestHook();
            }

            // Step 1: Monitor ONLY launcher process lifecycle.
            bool exited = proc.WaitForExit(launcherTimeoutMs);
            if (!exited)
            {
                result.TimedOut = true;
                outPump.RequestStop();
                errPump.RequestStop();
                TerminateLauncherSinglePid(proc, result, 1000, terminateTestHook);
            }
            else
            {
                result.LauncherNormalExitConfirmed = true;
                result.ExitCode = proc.ExitCode;

                // Step 2: Bounded shared drain window after launcher exit.
                var sw = Stopwatch.StartNew();
                int remaining = streamDrainMs;
                bool outDone = outThread.Join(Math.Max(0, remaining));
                remaining = streamDrainMs - (int)sw.ElapsedMilliseconds;
                bool errDone = errThread.Join(Math.Max(0, remaining));

                if (!outDone)
                {
                    outPump.RequestStop();
                }
                if (!errDone)
                {
                    errPump.RequestStop();
                }
            }
        }
        catch
        {
            // Post-start exception (stream acquisition, thread creation/start, WaitForExit, etc.).
            // Raw exception text/stack trace is never exposed.
            result.RunnerLifecycleFailed = true;
            outPump.RequestStop();
            errPump.RequestStop();
        }
        finally
        {
            // Fix A: Ensure bounded single-PID cleanup on EVERY post-start exit path without normal exit confirmation.
            if (result.LauncherStarted && !result.LauncherNormalExitConfirmed && !result.LauncherTerminationAttempted)
            {
                TerminateLauncherSinglePid(proc, result, 1000, terminateTestHook);
            }

            // Fix B: Serialize capture cleanup; never flush/dispose while reader thread is still alive.
            CleanupCaptureStream(outStream, outThread, outPump, outFile, outFileLock, 200, out outReaderAlive, out outCleanupIncomplete);
            CleanupCaptureStream(errStream, errThread, errPump, errFile, errFileLock, 200, out errReaderAlive, out errCleanupIncomplete);

            if (proc != null) { try { proc.Dispose(); } catch { } }
        }

        // Drained ONLY when state == EOF_REACHED AND reader stopped AND cleanup completed cleanly.
        var outSnap = outPump.GetSnapshot();
        var errSnap = errPump.GetSnapshot();
        result.StdoutState = outSnap.State;
        result.StderrState = errSnap.State;
        result.StdoutBytes = outSnap.BytesWritten;
        result.StderrBytes = errSnap.BytesWritten;
        result.StdoutReaderStillAlive = outReaderAlive;
        result.StderrReaderStillAlive = errReaderAlive;
        result.CaptureCleanupIncomplete = (outCleanupIncomplete || errCleanupIncomplete);
        result.StdoutDrained = (outSnap.Drained && !outReaderAlive && !outCleanupIncomplete);
        result.StderrDrained = (errSnap.Drained && !errReaderAlive && !errCleanupIncomplete);
        return result;
    }
}
'@
    Add-Type -TypeDefinition $runnerCode -Language CSharp -ErrorAction Stop
}

function Invoke-ProcessCaptured {
    param(
        [string]$FileName,
        [string[]]$ArgumentList,
        [string]$StdoutFile,
        [string]$StderrFile,
        [int]$LauncherTimeoutMs = 30000,
        [int]$StreamDrainMs = 1500
    )
    $argString = (($ArgumentList | ForEach-Object { Format-WindowsArgument -Arg $_ }) -join ' ')
    return [AivisVqaProcessRunner]::Run($FileName, $argString, $StdoutFile, $StderrFile, $LauncherTimeoutMs, $StreamDrainMs)
}

function Test-StrictBoolean {
    param([object]$Value)
    return ($Value -is [bool])
}

function Test-StrictInteger {
    param(
        [object]$Value,
        [long]$MinValue = [long]::MinValue,
        [long]$MaxValue = [long]::MaxValue
    )
    if ($null -eq $Value) { return $false }
    if ($Value -is [bool] -or $Value -is [string] -or $Value -is [double] -or $Value -is [float] -or $Value -is [decimal]) {
        return $false
    }
    if (-not ($Value -is [int] -or $Value -is [long] -or $Value -is [int32] -or $Value -is [int64])) {
        return $false
    }
    $lv = [long]$Value
    return ($lv -ge $MinValue -and $lv -le $MaxValue)
}

function Test-ExactObjectKeys {
    param(
        [object]$Obj,
        [string[]]$RequiredKeys,
        [string[]]$OptionalKeys = @()
    )
    if ($null -eq $Obj -or -not ($Obj -is [System.Management.Automation.PSCustomObject])) {
        return $false
    }
    $actual = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($prop in $Obj.PSObject.Properties) {
        if (-not $actual.Add([string]$prop.Name)) {
            return $false
        }
    }
    $allowed = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($k in $RequiredKeys) {
        if (-not $actual.Contains($k)) {
            return $false
        }
        [void]$allowed.Add($k)
    }
    foreach ($k in $OptionalKeys) {
        [void]$allowed.Add($k)
    }
    foreach ($k in $actual) {
        if (-not $allowed.Contains($k)) {
            return $false
        }
    }
    return $true
}

function Test-SafeEndpointGrammar {
    param([object]$Endpoint)
    if ($null -eq $Endpoint -or -not ($Endpoint -is [string])) {
        return $false
    }
    if ([string]::IsNullOrEmpty($Endpoint)) {
        return $false
    }
    if ($Endpoint -match '[\x00-\x1F\x7F\s?#@\\]') {
        return $false
    }
    if ($Endpoint.Contains('://')) {
        return $false
    }
    if ($Endpoint -ceq '[non-http-scheme]') {
        return $true
    }
    if ($Endpoint -ceq '/') {
        return $true
    }

    $pathPart = $Endpoint
    if ($Endpoint.StartsWith('[external]/', [System.StringComparison]::Ordinal)) {
        $pathPart = $Endpoint.Substring(10)
        if ($pathPart -ceq '/') {
            return $true
        }
    } elseif (-not $Endpoint.StartsWith('/', [System.StringComparison]::Ordinal)) {
        return $false
    }

    # Path must not contain double slashes, trailing slash (beyond root), percent-encoding, or dot traversal.
    if ($pathPart.Contains('//') -or $pathPart.EndsWith('/', [System.StringComparison]::Ordinal) -or $pathPart.Contains('%')) {
        return $false
    }

    $segments = $pathPart.Substring(1).Split('/')
    if ($segments.Count -eq 0) {
        return $false
    }
    foreach ($seg in $segments) {
        if ([string]::IsNullOrEmpty($seg) -or $seg -ceq '.' -or $seg -ceq '..') {
            return $false
        }
        if (-not $AllowedStaticSegments.Contains($seg)) {
            return $false
        }
    }
    return $true
}

function ConvertTo-ValidatedNormalizedSummary {
    param(
        [object]$Parsed,
        [string]$ExpectedCommand,
        [int]$ExpectedExitCode
    )
    if ($null -eq $Parsed -or -not ($Parsed -is [System.Management.Automation.PSCustomObject])) {
        return $null
    }

    $commonRequired = @(
        'status', 'command', 'exitCode', 'stdoutCaptured', 'stderrCaptured',
        'stderrHasContent', 'stderrLineCount', 'redaction', 'parseStatus', 'unparsedLineCount'
    )
    $commonOptional = @('stderrNote')

    if ($ExpectedCommand -eq 'requests') {
        $reqKeys = $commonRequired + @('requestCount', 'hiddenStaticCount', 'requests')
        if (-not (Test-ExactObjectKeys -Obj $Parsed -RequiredKeys $reqKeys -OptionalKeys $commonOptional)) {
            return $null
        }
    } else {
        $conKeys = $commonRequired + @(
            'headerTotal', 'headerErrors', 'headerWarnings', 'returnedCount',
            'levelFilter', 'parsedCounts', 'pageErrors', 'stackFramesSuppressed'
        )
        if (-not (Test-ExactObjectKeys -Obj $Parsed -RequiredKeys $conKeys -OptionalKeys $commonOptional)) {
            return $null
        }
    }

    # Validate strict common field types and exact values.
    if (-not ($Parsed.status -is [string]) -or $Parsed.status -cne 'PASS') { return $null }
    if (-not ($Parsed.redaction -is [string]) -or $Parsed.redaction -cne 'PASS') { return $null }
    if (-not ($Parsed.command -is [string]) -or $Parsed.command -cne $ExpectedCommand) { return $null }
    if (-not (Test-StrictInteger -Value $Parsed.exitCode) -or ([int]$Parsed.exitCode -ne $ExpectedExitCode)) { return $null }
    if (-not (Test-StrictBoolean -Value $Parsed.stdoutCaptured) -or $Parsed.stdoutCaptured -ne $true) { return $null }
    if (-not (Test-StrictBoolean -Value $Parsed.stderrCaptured) -or $Parsed.stderrCaptured -ne $true) { return $null }
    if (-not ($Parsed.parseStatus -is [string]) -or $Parsed.parseStatus -cne 'VERIFIED_0_1_27') { return $null }
    if (-not (Test-StrictInteger -Value $Parsed.unparsedLineCount -MinValue 0 -MaxValue 0)) { return $null }
    if (-not (Test-StrictBoolean -Value $Parsed.stderrHasContent)) { return $null }
    if (-not (Test-StrictInteger -Value $Parsed.stderrLineCount -MinValue 0)) { return $null }

    $stderrHas = [bool]$Parsed.stderrHasContent
    $stderrLines = [int]$Parsed.stderrLineCount
    if ($stderrHas -and $stderrLines -lt 1) { return $null }
    if (-not $stderrHas -and $stderrLines -ne 0) { return $null }

    $hasStderrNote = ($null -ne $Parsed.PSObject.Properties['stderrNote'])
    if ($hasStderrNote) {
        if (-not $stderrHas) { return $null }
        if (-not ($Parsed.stderrNote -is [string]) -or $Parsed.stderrNote -cne 'STDERR_PRESENT_SUPPRESSED') { return $null }
    }

    $normalized = [ordered]@{
        status            = 'PASS'
        command           = $ExpectedCommand
        exitCode          = $ExpectedExitCode
        stdoutCaptured    = $true
        stderrCaptured    = $true
        stderrHasContent  = $stderrHas
        stderrLineCount   = $stderrLines
        redaction         = 'PASS'
        parseStatus       = 'VERIFIED_0_1_27'
        unparsedLineCount = 0
    }

    if ($ExpectedCommand -eq 'requests') {
        if (-not (Test-StrictInteger -Value $Parsed.requestCount -MinValue 0)) { return $null }
        if (-not (Test-StrictInteger -Value $Parsed.hiddenStaticCount -MinValue 0)) { return $null }
        if ($null -eq $Parsed.requests -or -not ($Parsed.requests -is [System.Array])) { return $null }

        $expectedReqCount = [int]$Parsed.requestCount
        if ($Parsed.requests.Count -ne $expectedReqCount) { return $null }

        $normRequests = New-Object System.Collections.Generic.List[object]
        foreach ($item in $Parsed.requests) {
            if (-not (Test-ExactObjectKeys -Obj $item -RequiredKeys @('method', 'endpoint', 'status'))) {
                return $null
            }
            if (-not ($item.method -is [string]) -or -not $AllowedMethods.Contains($item.method)) {
                return $null
            }
            if (-not (Test-SafeEndpointGrammar -Endpoint $item.endpoint)) {
                return $null
            }

            $normStatus = $null
            if ($item.status -is [string]) {
                if ($item.status -ceq 'FAILED' -or $item.status -ceq 'PENDING') {
                    $normStatus = [string]$item.status
                } else {
                    return $null
                }
            } elseif (Test-StrictInteger -Value $item.status -MinValue 100 -MaxValue 599) {
                $normStatus = [int]$item.status
            } else {
                return $null
            }

            $normRequests.Add([ordered]@{
                method   = [string]$item.method
                endpoint = [string]$item.endpoint
                status   = $normStatus
            })
        }

        $normalized['requestCount'] = $expectedReqCount
        $normalized['hiddenStaticCount'] = [int]$Parsed.hiddenStaticCount
        $normalized['requests'] = @($normRequests.ToArray())
    } else {
        if (-not (Test-StrictInteger -Value $Parsed.headerTotal -MinValue 0)) { return $null }
        if (-not (Test-StrictInteger -Value $Parsed.headerErrors -MinValue 0)) { return $null }
        if (-not (Test-StrictInteger -Value $Parsed.headerWarnings -MinValue 0)) { return $null }
        if (-not (Test-StrictInteger -Value $Parsed.pageErrors -MinValue 0)) { return $null }
        if (-not (Test-StrictInteger -Value $Parsed.stackFramesSuppressed -MinValue 0)) { return $null }

        $normReturned = $null
        if ($null -ne $Parsed.returnedCount) {
            if (-not (Test-StrictInteger -Value $Parsed.returnedCount -MinValue 0)) { return $null }
            $normReturned = [int]$Parsed.returnedCount
        }

        $normLevel = $null
        if ($null -ne $Parsed.levelFilter) {
            if (-not ($Parsed.levelFilter -is [string]) -or -not $AllowedLevels.Contains($Parsed.levelFilter)) { return $null }
            $normLevel = [string]$Parsed.levelFilter
        }

        $pc = $Parsed.parsedCounts
        if (-not (Test-ExactObjectKeys -Obj $pc -RequiredKeys @('error', 'warning', 'info', 'debug', 'other'))) {
            return $null
        }
        if (-not (Test-StrictInteger -Value $pc.error -MinValue 0)) { return $null }
        if (-not (Test-StrictInteger -Value $pc.warning -MinValue 0)) { return $null }
        if (-not (Test-StrictInteger -Value $pc.info -MinValue 0)) { return $null }
        if (-not (Test-StrictInteger -Value $pc.debug -MinValue 0)) { return $null }
        if (-not (Test-StrictInteger -Value $pc.other -MinValue 0)) { return $null }

        $normalized['headerTotal'] = [int]$Parsed.headerTotal
        $normalized['headerErrors'] = [int]$Parsed.headerErrors
        $normalized['headerWarnings'] = [int]$Parsed.headerWarnings
        $normalized['returnedCount'] = $normReturned
        $normalized['levelFilter'] = $normLevel
        $normalized['parsedCounts'] = [ordered]@{
            error   = [int]$pc.error
            warning = [int]$pc.warning
            info    = [int]$pc.info
            debug   = [int]$pc.debug
            other   = [int]$pc.other
        }
        $normalized['pageErrors'] = [int]$Parsed.pageErrors
        $normalized['stackFramesSuppressed'] = [int]$Parsed.stackFramesSuppressed
    }

    if ($hasStderrNote) {
        $normalized['stderrNote'] = 'STDERR_PRESENT_SUPPRESSED'
    }

    return $normalized
}

function Resolve-ValidatedPhysicalDirectory {
    param([string]$CandidateDir)
    $lex = Get-NormalizedLexicalPath -InputPath $CandidateDir
    if ([string]::IsNullOrEmpty($lex)) {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'REPOSITORY_ROOT_UNVERIFIABLE'; PhysicalPath = $null }
    }
    if (-not (Test-Path -LiteralPath $lex -PathType Container)) {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'REPOSITORY_ROOT_UNVERIFIABLE'; PhysicalPath = $null }
    }
    $reparse = Test-AnyExistingAncestorIsReparsePoint -FullPath $lex
    if ($reparse.Unverifiable) {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'REPOSITORY_ROOT_UNVERIFIABLE'; PhysicalPath = $null }
    }
    if ($reparse.IsReparse) {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'REPOSITORY_ROOT_REPARSE_POINT'; PhysicalPath = $null }
    }
    try {
        $physical = [AivisVqaNativePath]::GetFinalPath($lex)
        $physical = [System.IO.Path]::GetFullPath($physical).TrimEnd([System.IO.Path]::DirectorySeparatorChar)
    } catch {
        return [pscustomobject]@{ Safe = $false; ErrorCode = 'REPOSITORY_ROOT_UNVERIFIABLE'; PhysicalPath = $null }
    }
    return [pscustomobject]@{ Safe = $true; ErrorCode = $null; PhysicalPath = $physical }
}

$stdoutPath = $null
$stderrPath = $null
$summaryPath = $null
$stdoutCaptured = $false
$stderrCaptured = $false
$commandExitCode = -1

try {
    # Derive trusted repository root strictly from helper location ($PSScriptRoot\..\..).
    $trustedCandidate = Join-Path $PSScriptRoot '..\..'
    $trustedCheck = Resolve-ValidatedPhysicalDirectory -CandidateDir $trustedCandidate
    if (-not $trustedCheck.Safe) {
        Write-SafeBlockedJson -Cmd $Command -ErrorCode $trustedCheck.ErrorCode -ExitCode -1 `
            -StdoutCaptured $false -StderrCaptured $false -RedactionState 'NOT_RUN' -SummaryFilePath $null
        exit 2
    }
    $trustedRepoRoot = $trustedCheck.PhysicalPath

    # If caller explicitly supplies -RepositoryRoot, verify it resolves to the EXACT same physical directory.
    if ($PSBoundParameters.ContainsKey('RepositoryRoot')) {
        $suppliedCheck = Resolve-ValidatedPhysicalDirectory -CandidateDir $RepositoryRoot
        if (-not $suppliedCheck.Safe) {
            Write-SafeBlockedJson -Cmd $Command -ErrorCode $suppliedCheck.ErrorCode -ExitCode -1 `
                -StdoutCaptured $false -StderrCaptured $false -RedactionState 'NOT_RUN' -SummaryFilePath $null
            exit 2
        }
        if (-not [System.StringComparer]::OrdinalIgnoreCase.Equals($suppliedCheck.PhysicalPath, $trustedRepoRoot)) {
            Write-SafeBlockedJson -Cmd $Command -ErrorCode 'REPOSITORY_ROOT_MISMATCH' -ExitCode -1 `
                -StdoutCaptured $false -StderrCaptured $false -RedactionState 'NOT_RUN' -SummaryFilePath $null
            exit 2
        }
    }

    if ([string]::IsNullOrWhiteSpace($RedactorPath)) {
        $RedactorPath = Join-Path $PSScriptRoot 'Redact-PlaywrightDiagnostics.ps1'
    }

    # Physical path & reparse-point check #1 against trusted root (before creating any directory or file).
    $pathCheck = Test-ExternalOutputDirectorySafe -CandidateOutputDir $OutputDir -RepoRootPath $trustedRepoRoot
    if (-not $pathCheck.Safe) {
        Write-SafeBlockedJson -Cmd $Command -ErrorCode $pathCheck.ErrorCode -ExitCode -1 `
            -StdoutCaptured $false -StderrCaptured $false -RedactionState 'NOT_RUN' -SummaryFilePath $null
        exit 2
    }

    if (-not (Test-Path -LiteralPath $CliPath -PathType Leaf)) {
        Write-SafeBlockedJson -Cmd $Command -ErrorCode 'CLI_PATH_MISSING' -ExitCode -1 `
            -StdoutCaptured $false -StderrCaptured $false -RedactionState 'NOT_RUN' -SummaryFilePath $null
        exit 2
    }

    if (-not (Test-Path -LiteralPath $RedactorPath -PathType Leaf)) {
        Write-SafeBlockedJson -Cmd $Command -ErrorCode 'REDACTOR_MISSING' -ExitCode -1 `
            -StdoutCaptured $false -StderrCaptured $false -RedactionState 'FAIL' -SummaryFilePath $null
        exit 2
    }

    $cliFull = Get-NormalizedLexicalPath -InputPath $CliPath
    $redactorFull = Get-NormalizedLexicalPath -InputPath $RedactorPath
    if ([string]::IsNullOrEmpty($cliFull) -or [string]::IsNullOrEmpty($redactorFull)) {
        Write-SafeBlockedJson -Cmd $Command -ErrorCode 'INVALID_TOOL_PATH' -ExitCode -1 `
            -StdoutCaptured $false -StderrCaptured $false -RedactionState 'NOT_RUN' -SummaryFilePath $null
        exit 2
    }

    $cliExt = [System.IO.Path]::GetExtension($cliFull).ToLowerInvariant()
    if ($cliExt -ne '.ps1' -and $cliExt -ne '.exe') {
        Write-SafeBlockedJson -Cmd $Command -ErrorCode 'UNSUPPORTED_CLI_EXTENSION' -ExitCode -1 `
            -StdoutCaptured $false -StderrCaptured $false -RedactionState 'NOT_RUN' -SummaryFilePath $null
        exit 2
    }

    # Physical path & reparse-point check #2 against trusted root immediately before creating output directory/files.
    $pathCheck2 = Test-ExternalOutputDirectorySafe -CandidateOutputDir $pathCheck.PhysicalPath -RepoRootPath $trustedRepoRoot
    if (-not $pathCheck2.Safe) {
        Write-SafeBlockedJson -Cmd $Command -ErrorCode $pathCheck2.ErrorCode -ExitCode -1 `
            -StdoutCaptured $false -StderrCaptured $false -RedactionState 'NOT_RUN' -SummaryFilePath $null
        exit 2
    }
    $outputFull = $pathCheck2.PhysicalPath

    if (-not (Test-Path -LiteralPath $outputFull -PathType Container)) {
        New-Item -ItemType Directory -Path $outputFull -ErrorAction Stop | Out-Null
    }

    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $suffix = [guid]::NewGuid().ToString('N').Substring(0, 8)
    $baseName = "{0}-{1}-{2}" -f $Command, $stamp, $suffix

    $stdoutPath = Join-Path $outputFull "$baseName.stdout.raw.log"
    $stderrPath = Join-Path $outputFull "$baseName.stderr.raw.log"
    $summaryPath = Join-Path $outputFull "$baseName.summary.json"
    $redactorStdoutTmp = Join-Path $outputFull "$baseName.redactor.stdout.tmp"
    $redactorStderrTmp = Join-Path $outputFull "$baseName.redactor.stderr.tmp"

    # Build strictly allowlisted CLI arguments.
    $cliArgs = New-Object System.Collections.Generic.List[string]
    $cliArgs.Add("-s=$SessionName")
    $cliArgs.Add($Command)
    if ($Command -eq 'requests') {
        if ($IncludeStatic) { $cliArgs.Add('--static') }
        if ($All) { $cliArgs.Add('--all') }
    } elseif ($Command -eq 'console') {
        if ($PSBoundParameters.ContainsKey('MinLevel')) {
            $cliArgs.Add($MinLevel)
        }
        if ($All) { $cliArgs.Add('--all') }
    }

    $psExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    if ($cliExt -eq '.ps1') {
        $execFile = $psExe
        $execArgs = @(
            '-NoProfile',
            '-NonInteractive',
            '-ExecutionPolicy', 'Bypass',
            '-File', $cliFull
        ) + @($cliArgs.ToArray())
    } else {
        $execFile = $cliFull
        $execArgs = @($cliArgs.ToArray())
    }

    # Step 1: Capture raw UTF-8 stdout/stderr bytes to separate external files with bounded launcher & drain timeouts.
    $cliRun = Invoke-ProcessCaptured -FileName $execFile -ArgumentList $execArgs `
        -StdoutFile $stdoutPath -StderrFile $stderrPath `
        -LauncherTimeoutMs ($LauncherTimeoutSeconds * 1000) `
        -StreamDrainMs $StreamDrainMilliseconds
    $commandExitCode = [int]$cliRun.ExitCode
    $stdoutCaptured = (Test-Path -LiteralPath $stdoutPath -PathType Leaf)
    $stderrCaptured = (Test-Path -LiteralPath $stderrPath -PathType Leaf)

    # Shared production capture-readiness gate (also exercised directly by Test-PlaywrightDiagnostics.ps1).
    $captureGate = [AivisVqaCaptureGate]::Evaluate($cliRun, $stdoutCaptured, $stderrCaptured)
    if (-not $captureGate.Ready) {
        $gateExit = if ($captureGate.UseNegativeExitCode) { -1 } else { $commandExitCode }
        $gateOutCap = if ($captureGate.ErrorCode -eq 'CAPTURE_FILE_PREPARATION_FAILED') { $false } else { $stdoutCaptured }
        $gateErrCap = if ($captureGate.ErrorCode -eq 'CAPTURE_FILE_PREPARATION_FAILED') { $false } else { $stderrCaptured }
        Write-SafeBlockedJson -Cmd $Command -ErrorCode $captureGate.ErrorCode -ExitCode $gateExit `
            -StdoutCaptured $gateOutCap -StderrCaptured $gateErrCap -RedactionState $captureGate.RedactionState `
            -SummaryFilePath $summaryPath -DeleteSummaryOnWriteFailure $true
        exit 2
    }

    # Step 2: Mandatory local redaction stage in isolated child PowerShell process.
    $redactorArgs = @(
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy', 'Bypass',
        '-File', $redactorFull,
        '-Command', $Command,
        '-StdoutPath', $stdoutPath,
        '-StderrPath', $stderrPath,
        '-SummaryPath', $summaryPath,
        '-CommandExitCode', $commandExitCode.ToString(),
        '-RepositoryRoot', $trustedRepoRoot
    )

    $redactorRun = Invoke-ProcessCaptured -FileName $psExe -ArgumentList $redactorArgs `
        -StdoutFile $redactorStdoutTmp -StderrFile $redactorStderrTmp `
        -LauncherTimeoutMs 15000 -StreamDrainMs $StreamDrainMilliseconds
    $redactorExit = [int]$redactorRun.ExitCode

    # Tahap A: Validate redactor lifecycle & exit code FIRST via shared production gate.
    # Never read or emit redactor stdout, stderr, or summary file on any lifecycle, I/O, drain, or exit failure.
    $redactorGate = [AivisVqaCaptureGate]::Evaluate($redactorRun, $true, $true)
    if (-not $redactorGate.Ready -or $redactorExit -ne 0) {
        Write-SafeBlockedJson -Cmd $Command -ErrorCode 'REDACTOR_FAILED' -ExitCode $commandExitCode `
            -StdoutCaptured $stdoutCaptured -StderrCaptured $stderrCaptured -RedactionState 'FAIL' `
            -SummaryFilePath $summaryPath -DeleteSummaryOnWriteFailure $true
        exit 2
    }

    # Tahap B: Parse summary file only after redactor exited 0.
    if (-not (Test-Path -LiteralPath $summaryPath -PathType Leaf)) {
        Write-SafeBlockedJson -Cmd $Command -ErrorCode 'REDACTOR_SUMMARY_MISSING' -ExitCode $commandExitCode `
            -StdoutCaptured $stdoutCaptured -StderrCaptured $stderrCaptured -RedactionState 'FAIL' `
            -SummaryFilePath $summaryPath -DeleteSummaryOnWriteFailure $true
        exit 2
    }

    $parsedSummary = $null
    try {
        $summaryRaw = [System.IO.File]::ReadAllText($summaryPath, [System.Text.Encoding]::UTF8)
        $parsedSummary = $summaryRaw | ConvertFrom-Json -ErrorAction Stop
    } catch {
        $parsedSummary = $null
    }

    if ($null -eq $parsedSummary) {
        Write-SafeBlockedJson -Cmd $Command -ErrorCode 'REDACTOR_INVALID_JSON' -ExitCode $commandExitCode `
            -StdoutCaptured $stdoutCaptured -StderrCaptured $stderrCaptured -RedactionState 'FAIL' `
            -SummaryFilePath $summaryPath -DeleteSummaryOnWriteFailure $true
        exit 2
    }

    # Tahap C: Strict exact allowlist schema + value + endpoint grammar validation.
    $normalizedSummary = ConvertTo-ValidatedNormalizedSummary -Parsed $parsedSummary `
        -ExpectedCommand $Command -ExpectedExitCode $commandExitCode

    if ($null -eq $normalizedSummary) {
        Write-SafeBlockedJson -Cmd $Command -ErrorCode 'REDACTOR_SCHEMA_INVALID' -ExitCode $commandExitCode `
            -StdoutCaptured $stdoutCaptured -StderrCaptured $stderrCaptured -RedactionState 'FAIL' `
            -SummaryFilePath $summaryPath -DeleteSummaryOnWriteFailure $true
        exit 2
    }

    # Tahap D: Re-serialize ONLY the wrapper-constructed normalized object; never emit raw redactor JSON.
    $normalizedJson = $normalizedSummary | ConvertTo-Json -Depth 6
    Write-Utf8NoBom -Path $summaryPath -Content $normalizedJson
    Write-Output $normalizedJson
    exit 0
}
catch {
    # Fail-closed: never emit raw exception message or stack trace.
    Write-SafeBlockedJson -Cmd $Command -ErrorCode 'WRAPPER_INTERNAL_ERROR' -ExitCode $commandExitCode `
        -StdoutCaptured $stdoutCaptured -StderrCaptured $stderrCaptured -RedactionState 'FAIL' `
        -SummaryFilePath $summaryPath -DeleteSummaryOnWriteFailure $true
    exit 2
}
