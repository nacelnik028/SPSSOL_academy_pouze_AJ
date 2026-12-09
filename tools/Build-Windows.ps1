param([string]$GodotPath = '', [string]$PythonPath = '', [string]$TemplatePath = '', [switch]$SignDebug,
      [string]$SignThumbprint = '', [string]$TimestampUrl = '', [string]$SignToolPath = '')
$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if (-not $GodotPath) {
    # Poradi: -GodotPath, $env:GODOT_PATH, Godot o tri urovne vys (puvodni rozlozeni projekty/IT_support),
    # Godot 4.7.2 na tomto PC (projekt je od 16. 11. 2026 v Documents/SPSSOL-Academy, engine zustal ve skole).
    $candidates = @(
        $env:GODOT_PATH,
        (Join-Path $PSScriptRoot '../../../Godot_v4.7.2-stable_win64.exe'),
        (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'škola\2026-2027\WVA\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe')
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) }
    if ($candidates) { $GodotPath = (Resolve-Path -LiteralPath @($candidates)[0]).Path }
    else { throw 'Zadej -GodotPath (nebo $env:GODOT_PATH) s cestou ke spustitelnému Godotu 4.x.' }
}
$enginePath = (Resolve-Path -LiteralPath $GodotPath).Path
$builder = Join-Path $PSScriptRoot 'build_windows.py'
$buildArguments = @($builder, '--godot', $enginePath)
if ($TemplatePath) { $buildArguments += @('--template', (Resolve-Path -LiteralPath $TemplatePath).Path) }
if ($SignDebug) { $buildArguments += '--sign-debug' }
if ($SignThumbprint) { $buildArguments += @('--sign-thumbprint', $SignThumbprint) }
if ($TimestampUrl) { $buildArguments += @('--timestamp-url', $TimestampUrl) }
if ($SignToolPath) { $buildArguments += @('--signtool', $SignToolPath) }
if ($PythonPath) { & $PythonPath @buildArguments }
elseif (Get-Command python -ErrorAction SilentlyContinue) { & python @buildArguments }
elseif (Get-Command py -ErrorAction SilentlyContinue) { & py -3 @buildArguments }
else { throw 'Nainstaluj Python 3.12+ nebo zadej -PythonPath.' }
if ($LASTEXITCODE -ne 0) { throw 'Sestaveni samostatneho EXE selhalo; zkontroluj test-output/windows-build-*.log.' }
Write-Output "Hotovo: $projectRoot/build/SPSSOL-Academy-Anglictina.exe (herni data jsou uvnitr EXE)."
