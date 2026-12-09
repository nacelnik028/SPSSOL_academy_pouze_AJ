# Spustí příkaz PowerShellu na dočasné skryté ploše Windows, aby okna hry nezasahovala do práce
# uživatele (neukradnou fokus, nejsou vidět, nejsou ve Win+Tab). Po skončení plochu smaže.
# Výstup se průběžně vypisuje sem a celý zůstává v logu (výchozí test-output/hidden-desktop/).
#   tools/Invoke-HiddenDesktop.ps1 -Command "& tools/Test-All.ps1 -GodotPath '<console exe>' -Quick"
#   tools/Invoke-HiddenDesktop.ps1 -TimeoutMinutes 30 -Command "& tools/run_quality_rooms_0102.ps1 -GodotPath '<console exe>' -Stage after"
# Relativní cesty platí od kořene projektu. Všechny spuštěné procesy jsou v jednom Job Objectu:
# dostanou nižší prioritu (-Priority), po vypršení -TimeoutMinutes nebo přerušení (Ctrl+C) se ukončí
# celý strom a po skončení příkazu se ukončí i procesy, které po něm zůstaly (nic neviditelného nezůstane).
# Návratový kód je kód příkazu (1 při výjimce, 124 při vypršení času).
# Zvuk běží dál: Godot s oknem spouštěný přímo dostane --audio-driver Dummy, pokud nemá být slyšet.
param(
    [Parameter(Mandatory=$true)][string]$Command,
    [double]$TimeoutMinutes = 180,
    [string]$LogPath = '',
    [string]$WorkingDirectory = '',
    [ValidateSet('Normal','BelowNormal','Idle')][string]$Priority = 'BelowNormal',
    [switch]$Quiet
)
$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if ($WorkingDirectory -eq '') { $WorkingDirectory = $projectRoot }
$WorkingDirectory = (Resolve-Path -LiteralPath $WorkingDirectory).Path
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
if ($LogPath -eq '') { $LogPath = Join-Path $projectRoot "test-output/hidden-desktop/$stamp.log" }
elseif (-not [IO.Path]::IsPathRooted($LogPath)) { $LogPath = Join-Path $WorkingDirectory $LogPath }
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $LogPath) | Out-Null
if (Test-Path -LiteralPath $LogPath) { Remove-Item -LiteralPath $LogPath -Force }

if (-not ('AcademyHiddenDesktopRun' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public sealed class AcademyHiddenDesktopRun : IDisposable {
    [DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern IntPtr CreateDesktopW(string name, IntPtr device, IntPtr devmode, int flags, uint access, IntPtr sa);
    [DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern IntPtr OpenDesktopW(string name, int flags, bool inherit, uint access);
    [DllImport("user32.dll", SetLastError=true)] static extern bool CloseDesktop(IntPtr h);
    [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
    struct STARTUPINFO { public int cb; public string lpReserved; public string lpDesktop; public string lpTitle;
        public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
        public short wShowWindow, cbReserved2; public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError; }
    [StructLayout(LayoutKind.Sequential)]
    struct PROCESS_INFORMATION { public IntPtr hProcess, hThread; public int dwProcessId, dwThreadId; }
    [StructLayout(LayoutKind.Sequential)]
    struct BASIC_LIMIT { public long PerProcessUserTimeLimit, PerJobUserTimeLimit; public uint LimitFlags;
        public UIntPtr MinimumWorkingSetSize, MaximumWorkingSetSize; public uint ActiveProcessLimit;
        public UIntPtr Affinity; public uint PriorityClass, SchedulingClass; }
    [StructLayout(LayoutKind.Sequential)]
    struct IO_COUNTERS { public ulong a, b, c, d, e, f; }
    [StructLayout(LayoutKind.Sequential)]
    struct EXTENDED_LIMIT { public BASIC_LIMIT Basic; public IO_COUNTERS Io;
        public UIntPtr ProcessMemoryLimit, JobMemoryLimit, PeakProcessMemoryUsed, PeakJobMemoryUsed; }
    [StructLayout(LayoutKind.Sequential)]
    struct ACCOUNTING { public long TotalUserTime, TotalKernelTime, PeriodUserTime, PeriodKernelTime;
        public uint TotalPageFaultCount, TotalProcesses, ActiveProcesses, TotalTerminatedProcesses; }
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern bool CreateProcessW(string app, StringBuilder cmd, IntPtr pa, IntPtr ta, bool inherit, uint flags,
        IntPtr env, string cwd, ref STARTUPINFO si, out PROCESS_INFORMATION pi);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern IntPtr CreateJobObjectW(IntPtr sa, string name);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool SetInformationJobObject(IntPtr job, int infoClass, ref EXTENDED_LIMIT info, int size);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool QueryInformationJobObject(IntPtr job, int infoClass, out ACCOUNTING info, int size, IntPtr ret);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool TerminateJobObject(IntPtr job, uint code);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool TerminateProcess(IntPtr process, uint code);
    [DllImport("kernel32.dll")] static extern uint ResumeThread(IntPtr thread);
    [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr h, uint ms);
    [DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr h, out uint code);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);

    const uint GENERIC_ALL = 0x10000000;
    const uint CREATE_SUSPENDED = 0x4, CREATE_NO_WINDOW = 0x08000000;
    const uint KILL_ON_JOB_CLOSE = 0x2000, LIMIT_PRIORITY_CLASS = 0x20;
    public readonly string DesktopName;
    IntPtr desk, job, process, thread;

    public AcademyHiddenDesktopRun(string desktopName, string commandLine, string workingDirectory, uint priorityClass) {
        DesktopName = desktopName;
        desk = CreateDesktopW(desktopName, IntPtr.Zero, IntPtr.Zero, 0, GENERIC_ALL, IntPtr.Zero);
        if (desk == IntPtr.Zero) throw new Exception("CreateDesktop selhal: " + Marshal.GetLastWin32Error());
        job = CreateJobObjectW(IntPtr.Zero, null);
        if (job == IntPtr.Zero) { Dispose(); throw new Exception("CreateJobObject selhal: " + Marshal.GetLastWin32Error()); }
        EXTENDED_LIMIT limit = new EXTENDED_LIMIT();
        limit.Basic.LimitFlags = KILL_ON_JOB_CLOSE;
        if (priorityClass != 0) { limit.Basic.LimitFlags |= LIMIT_PRIORITY_CLASS; limit.Basic.PriorityClass = priorityClass; }
        if (!SetInformationJobObject(job, 9, ref limit, Marshal.SizeOf(typeof(EXTENDED_LIMIT)))) {
            int error = Marshal.GetLastWin32Error(); Dispose(); throw new Exception("SetInformationJobObject selhal: " + error); }
        STARTUPINFO si = new STARTUPINFO();
        si.cb = Marshal.SizeOf(typeof(STARTUPINFO));
        si.lpDesktop = "WinSta0\\" + desktopName;
        PROCESS_INFORMATION pi;
        if (!CreateProcessW(null, new StringBuilder(commandLine), IntPtr.Zero, IntPtr.Zero, false,
                CREATE_SUSPENDED | CREATE_NO_WINDOW, IntPtr.Zero, workingDirectory, ref si, out pi)) {
            int error = Marshal.GetLastWin32Error(); Dispose(); throw new Exception("CreateProcess selhal: " + error); }
        process = pi.hProcess; thread = pi.hThread;
        if (!AssignProcessToJobObject(job, process)) {
            int error = Marshal.GetLastWin32Error(); TerminateProcess(process, 1); Dispose();
            throw new Exception("AssignProcessToJobObject selhal: " + error); }
        ResumeThread(thread);
    }
    public bool Wait(int milliseconds) { return WaitForSingleObject(process, (uint)milliseconds) == 0; }
    public int ExitCode { get { uint code; GetExitCodeProcess(process, out code); return (int)code; } }
    public int ActiveProcesses { get {
        ACCOUNTING info;
        if (!QueryInformationJobObject(job, 1, out info, Marshal.SizeOf(typeof(ACCOUNTING)), IntPtr.Zero)) return -1;
        return (int)info.ActiveProcesses; } }
    public void KillAll(uint code) { if (job != IntPtr.Zero) TerminateJobObject(job, code); }
    public static bool DesktopExists(string name) {
        IntPtr h = OpenDesktopW(name, 0, false, 0x0001);
        if (h == IntPtr.Zero) return false;
        CloseDesktop(h); return true;
    }
    public void Dispose() {
        if (thread != IntPtr.Zero) { CloseHandle(thread); thread = IntPtr.Zero; }
        if (process != IntPtr.Zero) { CloseHandle(process); process = IntPtr.Zero; }
        // Closing the last job handle ends every process still in it (KILL_ON_JOB_CLOSE).
        if (job != IntPtr.Zero) { CloseHandle(job); job = IntPtr.Zero; }
        if (desk != IntPtr.Zero) { CloseDesktop(desk); desk = IntPtr.Zero; }
    }
}
'@
}

# Inner script: runs the command and writes every output line (flushed) into the log.
$q = { param($text) $text -replace "'", "''" }
$inner = @"
`$ErrorActionPreference = 'Continue'
Set-Location -LiteralPath '$(& $q $WorkingDirectory)'
`$writer = New-Object IO.StreamWriter('$(& $q $LogPath)', `$false, (New-Object Text.UTF8Encoding(`$true)))
`$writer.AutoFlush = `$true
`$global:LASTEXITCODE = 0
`$failed = `$false
try {
    & {
$Command
    } *>&1 | ForEach-Object {
        if (`$_ -is [Management.Automation.ErrorRecord]) { `$writer.WriteLine(`$_.ToString()) }
        else { `$writer.WriteLine((`$_ | Out-String -Width 400).TrimEnd()) }
    }
} catch {
    `$writer.WriteLine('CHYBA: ' + `$_.ToString())
    `$failed = `$true
}
`$code = if (`$failed) { 1 } elseif (`$LASTEXITCODE) { `$LASTEXITCODE } else { 0 }
`$writer.Dispose()
exit `$code
"@
$encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($inner))
$shell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$commandLine = "`"$shell`" -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand $encoded"
$priorityClass = @{ Normal = 0; BelowNormal = 0x4000; Idle = 0x40 }[$Priority]
$name = 'AcademyTest-' + [guid]::NewGuid().ToString('N').Substring(0, 8)

$started = Get-Date
$deadline = $started.AddMinutes($TimeoutMinutes)
$run = New-Object AcademyHiddenDesktopRun($name, $commandLine, $WorkingDirectory, [uint32]$priorityClass)
$reader = $null
$timedOut = $false
$leftovers = 0
$exitCode = 1
function Write-NewLines {
    if ($null -eq $script:reader -and (Test-Path -LiteralPath $LogPath)) {
        $stream = New-Object IO.FileStream($LogPath, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete')
        $script:reader = New-Object IO.StreamReader($stream, [Text.Encoding]::UTF8)
    }
    if ($null -ne $script:reader) {
        while ($null -ne ($line = $script:reader.ReadLine())) { if (-not $Quiet) { Write-Output $line } }
    }
}
try {
    Write-Output "SKRYTÁ PLOCHA: $name, priorita $Priority, limit $TimeoutMinutes min, log $LogPath"
    while ($true) {
        $done = $run.Wait(1000)
        Write-NewLines
        if ($done) { break }
        if ((Get-Date) -gt $deadline) { $timedOut = $true; $run.KillAll(124); [void]$run.Wait(10000); break }
    }
    if (-not $timedOut) {
        $exitCode = $run.ExitCode
        # Processes the command left behind would stay invisible: give them a moment, then end them.
        for ($i = 0; $i -lt 10 -and $run.ActiveProcesses -gt 0; $i++) { Start-Sleep -Milliseconds 500 }
        $leftovers = $run.ActiveProcesses
        if ($leftovers -gt 0) { $run.KillAll(1) }
    } else { $exitCode = 124 }
    for ($i = 0; $i -lt 20 -and $run.ActiveProcesses -gt 0; $i++) { Start-Sleep -Milliseconds 250 }
} finally {
    $run.Dispose()
    Write-NewLines
    if ($null -ne $reader) { $reader.Dispose() }
}
for ($i = 0; $i -lt 12 -and [AcademyHiddenDesktopRun]::DesktopExists($name); $i++) { Start-Sleep -Milliseconds 250 }
$gone = -not [AcademyHiddenDesktopRun]::DesktopExists($name)
$elapsed = (Get-Date) - $started
if ($timedOut) { Write-Output "SKRYTÁ PLOCHA: vypršel limit $TimeoutMinutes min, všechny procesy ukončeny." }
if ($leftovers -gt 0) { Write-Output "SKRYTÁ PLOCHA: ukončené procesy, které po příkazu zůstaly: $leftovers." }
$state = if ($gone) { 'plocha smazána' } else { 'plocha zatím existuje (zmizí po skončení posledního procesu)' }
Write-Output ("SKRYTÁ PLOCHA: konec, kód {0}, trvání {1:hh\:mm\:ss}, {2}." -f $exitCode, $elapsed, $state)
exit $exitCode
