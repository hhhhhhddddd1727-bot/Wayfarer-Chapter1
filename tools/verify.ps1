param([Parameter(Mandatory=$true)][string]$GodotPath)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$logRoot = Join-Path $projectRoot 'test-artifacts'
New-Item -ItemType Directory -Force -Path $logRoot | Out-Null
function Invoke-Check([string]$Name, [string[]]$GodotArgs, [string]$Expected = '') {
    $log = Join-Path $logRoot ($Name + '.log')
    & $GodotPath --headless --path $projectRoot --log-file $log @GodotArgs
    $result = $LASTEXITCODE
    $output = Get-Content -LiteralPath $log -Raw
    if ($result -ne 0 -or $output -match '(?m)^(SCRIPT ERROR:|ERROR:)' -or ($Expected -and $output -notmatch [regex]::Escape($Expected))) {
        throw "Check failed: $Name. See $log"
    }
    Write-Host "Verified: $Name"
}
Invoke-Check 'import' @('--editor','--import','--quit')
Invoke-Check 'controller' @('--fixed-fps','60','--quit-after','15000','--script','res://tests/controller_tests.gd') 'RESULT: 32 checks, 0 failures'
Invoke-Check 'opening' @('--fixed-fps','60','--quit-after','20000','--script','res://tests/opening_tests.gd') 'OPENING_RESULT: 70 checks, 0 failures'
Invoke-Check 'adventure' @('--fixed-fps','60','--quit-after','15000','--script','res://tests/adventure_tests.gd') 'ADVENTURE_RESULT: 83 checks, 0 failures'
Invoke-Check 'collision' @('--fixed-fps','60','--quit-after','15000','--script','res://tests/collision_tests.gd') 'COLLISION_RESULT: 86 checks, 0 failures'
Invoke-Check 'milestone3' @('--fixed-fps','60','--quit-after','15000','--script','res://tests/milestone3_tests.gd') 'MILESTONE3_RESULT: 58 checks, 0 failures'
Invoke-Check 'milestone4' @('--fixed-fps','60','--quit-after','15000','--script','res://tests/milestone4_tests.gd') 'MILESTONE4_RESULT: 127 checks, 0 failures'
Invoke-Check 'milestone5' @('--fixed-fps','60','--quit-after','15000','--script','res://tests/milestone5_tests.gd') 'MILESTONE5_RESULT: 105 checks, 0 failures'
Invoke-Check 'expansion' @('--fixed-fps','60','--quit-after','15000','--script','res://tests/expansion_tests.gd') 'EXPANSION_RESULT: 54 checks, 0 failures'
Invoke-Check 'enemy-rig' @('--fixed-fps','60','--quit-after','10000','--script','res://tests/enemy_rig_tests.gd') 'ENEMY_RIG_RESULT: 46 checks, 0 failures'
Invoke-Check 'combat-effects' @('--fixed-fps','60','--quit-after','10000','--script','res://tests/combat_effect_tests.gd') 'COMBAT_EFFECT_RESULT: 80 checks, 0 failures'
Invoke-Check 'puzzle' @('--fixed-fps','60','--quit-after','10000','--script','res://tests/puzzle_tests.gd') 'PUZZLE_RESULT: 31 checks, 0 failures'
Invoke-Check 'text-presentation' @('--fixed-fps','60','--quit-after','5000','--script','res://tests/text_presentation_tests.gd') 'TEXT_PRESENTATION_RESULT: 8 checks, 0 failures'
Invoke-Check 'localization' @('--fixed-fps','60','--quit-after','10000','--script','res://tests/localization_tests.gd') 'LOCALIZATION_RESULT: 20 checks, 0 failures'
Invoke-Check 'minimap' @('--fixed-fps','60','--quit-after','6000','--script','res://tests/minimap_tests.gd') 'MINIMAP_RESULT: 22 checks, 0 failures'
Invoke-Check 'satchel' @('--fixed-fps','60','--quit-after','10000','--script','res://tests/satchel_tests.gd') 'SATCHEL_RESULT: 26 checks, 0 failures'
Invoke-Check 'forge' @('--fixed-fps','60','--quit-after','10000','--script','res://tests/forge_tests.gd') 'FORGE_RESULT: 20 checks, 0 failures'
Invoke-Check 'world-consistency' @('--fixed-fps','60','--quit-after','5000','--script','res://tests/world_consistency_tests.gd') 'WORLD_RESULT: 11 checks, 0 failures'
Invoke-Check 'revision-movement' @('--fixed-fps','60','--quit-after','15000','--script','res://tests/revision_movement_tests.gd') 'REVISION_MOVEMENT_RESULT: 262 checks, 0 failures'
Invoke-Check 'revision-presentation' @('--fixed-fps','60','--quit-after','15000','--script','res://tests/revision_presentation_tests.gd') 'REVISION_PRESENTATION_RESULT: 131 checks, 0 failures'
Invoke-Check 'chapter-route' @('--fixed-fps','60','--quit-after','30000','--script','res://tests/chapter_playthrough.gd','--','--starting-sword') 'PLAYTHROUGH_RESULT: failures=0'
Invoke-Check 'chapter-all-content' @('--fixed-fps','60','--quit-after','60000','--script','res://tests/chapter_playthrough.gd','--','--all-content') 'PLAYTHROUGH_RESULT: failures=0'
Invoke-Check 'exit' @('--script','res://tests/exit_smoke.gd') 'EXIT_SMOKE:'
Invoke-Check 'main-menu' @('--quit-after','90')
Invoke-Check 'game' @('res://scenes/game.tscn','--quit-after','120')
Write-Host 'All checks passed.'

