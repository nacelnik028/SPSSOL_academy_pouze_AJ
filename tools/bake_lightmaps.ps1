# Zapeče světlo všech učeben do světelných map (Godot LightmapGI, assets/lightmaps/).
#   tools/bake_lightmaps.ps1 -GodotPath '<console exe>'
# 1. Bezhlavě postaví svět hry (vlastní uložení a nastavení) a zapíše scénu k zapékání
#    tools/lightmaps/bake/bake.scn se všemi statickými díly, světly a uzly LightmapGI (PC a PICO).
# 2. Otevře ji v editoru na skryté ploše Windows (tools/Invoke-HiddenDesktop.ps1); skript scény
#    (tools/lightmaps/LightmapBaker.gd) spustí akci editoru „Bake Lightmaps“ pro každou mapu,
#    zapíše assets/lightmaps/lightmaps.json a editor zavře. Do sond map přidá okolní světlo scény.
# 2b. Blender (OpenImageIO) přidá okolní světlo scény i do map (tools/lightmaps/add_ambient.py):
#    Godot ho na zapečených plochách vynechává a místnosti by bez něj ztmavly.
# 3. Naimportuje nové mapy a spustí tests/baked_lighting.gd (pokrytí, žádné zastaralé díly).
# Zapékání potřebuje GPU (Vulkan). Scéna k zapékání ani logy do Gitu nepatří.
param(
    [string]$GodotPath = '',
    [string]$BlenderPath = '',
    [double]$TimeoutMinutes = 60,
    [switch]$SkipCheck
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
Set-Location -LiteralPath $root
if ($GodotPath -eq '') { $GodotPath = $env:GODOT_PATH }
if ($GodotPath -eq '') { $GodotPath = 'C:\Users\vit\Documents\škola\2026-2027\WVA\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' }
if (-not (Test-Path -LiteralPath $GodotPath)) { throw "Godot nenalezen: $GodotPath" }
if ($BlenderPath -eq '') { $BlenderPath = $env:BLENDER_PATH }
if ($BlenderPath -eq '') { $BlenderPath = 'C:\Program Files\Blender Foundation\Blender 5.1\blender.exe' }
if (-not (Test-Path -LiteralPath $BlenderPath)) { throw "Blender nenalezen: $BlenderPath (okolní světlo do map přidává tools/lightmaps/add_ambient.py)" }
$logs = Join-Path $root 'test-output/lightmaps'
New-Item -ItemType Directory -Force -Path $logs | Out-Null

function Invoke-Godot([string[]]$Arguments, [string]$Log) {
    try {
        $ErrorActionPreference = 'Continue'
        $lines = & $GodotPath @Arguments 2>&1
        $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = 'Stop' }
    $lines | Set-Content -LiteralPath $Log -Encoding utf8
    return @{ code = $code; text = ($lines -join "`n") }
}

$clock = [Diagnostics.Stopwatch]::StartNew()
Write-Output 'ZAPÉKÁNÍ 1/3: scéna se statickými díly'
$export = Invoke-Godot @('--headless','--path',$root,'--audio-driver','Dummy','--script','res://tools/lightmaps/export_bake_scene.gd') (Join-Path $logs 'export.log')
if ($export.code -ne 0 -or $export.text -notmatch 'LIGHTMAP_EXPORT_SAVED True') { throw "Export scény selhal (test-output/lightmaps/export.log)." }
$export.text -split "`n" | Where-Object { $_ -match '^LIGHTMAP_EXPORT ' } | ForEach-Object { Write-Output "  $_" }

Write-Output 'ZAPÉKÁNÍ 2/3: editor na skryté ploše'
$result = Join-Path $root 'tools/lightmaps/bake/result.json'
if (Test-Path -LiteralPath $result) { Remove-Item -LiteralPath $result -Force }
& (Join-Path $PSScriptRoot 'Invoke-HiddenDesktop.ps1') -Command "& '$GodotPath' -e --path '$root' --audio-driver Dummy res://tools/lightmaps/bake/bake.scn" -TimeoutMinutes $TimeoutMinutes -LogPath (Join-Path $logs 'bake-editor.log') -Quiet
if (-not (Test-Path -LiteralPath $result)) { throw 'Editor nezapsal výsledek (test-output/lightmaps/bake-editor.log).' }
$baked = Get-Content -LiteralPath $result -Raw -Encoding UTF8 | ConvertFrom-Json
foreach ($entry in $baked.bakes) { Write-Output ("  {0}/{1}: {2} dílů, {3} s" -f $entry.area, $entry.lightmap, $entry.users, [math]::Round($entry.seconds,1)) }
if (-not $baked.ok) { throw 'Zapékání nedopadlo (tools/lightmaps/bake/result.json).' }

Write-Output 'ZAPÉKÁNÍ 2b/3: okolní světlo do map'
try {
    $ErrorActionPreference = 'Continue'
    $ambient = & $BlenderPath -b --factory-startup --python (Join-Path $root 'tools/lightmaps/add_ambient.py') 2>&1
    $ambientCode = $LASTEXITCODE
} finally { $ErrorActionPreference = 'Stop' }
$ambient | Set-Content -LiteralPath (Join-Path $logs 'ambient.log') -Encoding utf8
$ambient | Where-Object { "$_" -match '^AMBIENT ' } | ForEach-Object { Write-Output "  $_" }
if ($ambientCode -ne 0 -or -not (($ambient -join "`n") -match 'AMBIENT DONE')) { throw 'Okolní světlo se do map nepřidalo (test-output/lightmaps/ambient.log).' }

Write-Output 'ZAPÉKÁNÍ 3/3: import a kontrola'
$import = Invoke-Godot @('--headless','--path',$root,'--import') (Join-Path $logs 'import.log')
if ($import.code -ne 0) { throw 'Import map selhal (test-output/lightmaps/import.log).' }
if (-not $SkipCheck) {
    $check = Invoke-Godot @('--headless','--path',$root,'--audio-driver','Dummy','--script','res://tests/baked_lighting.gd') (Join-Path $logs 'baked_lighting.log')
    $check.text -split "`n" | Where-Object { $_ -match '^BAKED_LIGHTING' } | ForEach-Object { Write-Output "  $_" }
    if ($check.code -ne 0 -or $check.text -match '(?m)^(SCRIPT ERROR:|ERROR:|WARNING:)') { throw 'Kontrola tests/baked_lighting.gd selhala (test-output/lightmaps/baked_lighting.log).' }
}
# The editor must not have touched anything but the maps (and the unwrap caches of imported models).
$changed = @()
if (Test-Path -LiteralPath (Join-Path $root '.git')) {
    $changed = @(git status --porcelain=v1 | Where-Object { $_ -match '^.. (.+)$' } | ForEach-Object { $Matches[1] } | Where-Object { $_ -notmatch '^(assets/lightmaps/|tools/lightmaps/)' })
}
Write-Output "ZAPÉKÁNÍ HOTOVO za $([math]::Round($clock.Elapsed.TotalMinutes,1)) min. Změněné soubory mimo mapy: $($changed.Count)"
$changed | ForEach-Object { Write-Output "  $_" }
