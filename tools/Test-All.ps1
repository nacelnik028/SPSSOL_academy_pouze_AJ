# Celá sada: -GodotPath <console exe>. Rychlá kontrola během práce: -Quick (asi 3 minuty).
# Vybrané sady: -Only a,b (pořadí podle úplného seznamu). -StartAt pokračuje od dané sady.
# Před vydáním vždy celá sada v jednom čerstvém běhu.
param([Parameter(Mandatory=$true)][string]$GodotPath, [string]$LogDirectory = 'test-output/menu-final-all', [string]$StartAt = '', [string[]]$Only = @(), [switch]$Quick)
$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$logs = Join-Path $projectRoot $LogDirectory
New-Item -ItemType Directory -Force -Path $logs | Out-Null
# SPŠSOL Academy – Angličtina: jen učebna 04 / Konverzace v angličtině, menu, pauza, VR a ukládání.
$allTests = @('parse_all','package_content','atmosphere','service_audio','feedback_audio','footsteps','pause_repair','room_surfaces_04','conversation_content','conversation_model','conversation_open','conversation_world','conversation_source','conversation_runtime_voice','ai_conversation_client','ai_content_sync','ai_conversation_save','ai_speech','xr_modes','pico_vr','vr_keyboard','vr_menu_overlay','vr_teleport','vr_scroll','vr_comfort','pico_controllers','save_safety','save_background','display_settings','character_models')
# Rychlé sady (každá do ~35 s).
$quickTests = @('parse_all','package_content','service_audio','pause_repair','conversation_content','conversation_model','conversation_open','conversation_world','conversation_source','ai_conversation_client','ai_content_sync','ai_conversation_save','xr_modes','pico_vr','vr_teleport','save_safety')
# Textury povrchů a předmětů (CC0, tools/build_pbr_textures.py): soubory, švy, materiály PC/PICO, export.
$allTests += @('pbr_textures')
$quickTests += @('pbr_textures')
# Zapečené světlo (tools/bake_lightmaps.ps1) a vzhled místností.
$allTests += @('baked_lighting','room_polish')
$quickTests += @('baked_lighting','room_polish')
$requested = @($Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
if ($requested.Count -gt 0) {
    $unknown = @($requested | Where-Object { $allTests -notcontains $_ })
    if ($unknown.Count -gt 0) { throw "Neznámé sady: $($unknown -join ', '). Platné názvy jsou v tools/Test-All.ps1." }
    $selected = @($allTests | Where-Object { $requested -contains $_ })
} elseif ($Quick) {
    $selected = @($allTests | Where-Object { $quickTests -contains $_ })
} else { $selected = $allTests }
if ($StartAt -ne '' -and $selected -notcontains $StartAt) { throw "Sada $StartAt není ve vybraném seznamu." }
$started = $StartAt -eq ''
$passed = 0
foreach ($test in $selected) {
    if (-not $started) { if ($test -eq $StartAt) { $started = $true } else { continue } }
    $testArguments = @('--headless','--path',$projectRoot,'--script',"tests/$test.gd")
    # Capture native stderr too; print the complete failing suite before throwing.
    try {
        $ErrorActionPreference = 'Continue'
        $lines = & $GodotPath @testArguments 2>&1
        $exitCode = $LASTEXITCODE
    } finally { $ErrorActionPreference = 'Stop' }
    $lines | ForEach-Object { Write-Output $_ }
    $lines | Set-Content -LiteralPath (Join-Path $logs "$test-headless.log") -Encoding utf8
    if ($exitCode -ne 0 -or (($lines -join "`n") -match '(?m)^(SCRIPT ERROR:|ERROR:|WARNING:)')) { throw "Test $test selhal." }
    $passed++
}
Write-Output "TEST-ALL PASS: $passed sad (vybráno $($selected.Count) z $($allTests.Count))."
