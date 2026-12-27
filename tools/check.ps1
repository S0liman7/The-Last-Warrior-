param([string]$Godot = 'godot')
$ErrorActionPreference = 'Stop'
$projectFolder = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
Push-Location -LiteralPath $projectFolder
try {
    $importLog = @(& $Godot --headless --path . --editor --import 2>&1)
    $importLog | Write-Output
    if ($LASTEXITCODE -ne 0 -or ($importLog -match 'SCRIPT ERROR:|^ERROR:')) { throw 'Project import failed' }
    $tests = @('load_all', 'vertical_slice', 'traversal_test', 'ronin_movement_test', 'ronin_combat_test', 'ronin_slice', 'samurai_enemy_test', 'ronin_adventure_test', 'boss_lifecycle_test', 'boss_input_test', 'polish_update_test', 'menus_test', 'expansion_test', 'respawn_test', 'identity_test', 'controls_test', 'feel_test', 'tactics_test', 'motion_test', 'skills_test', 'scenery_test')
    foreach ($test in $tests) {
        $testLog = @(& $Godot --headless --path . --fixed-fps 60 --script "res://tests/$test.gd" 2>&1)
        $testLog | Write-Output
        if ($LASTEXITCODE -ne 0 -or ($testLog -match 'SCRIPT ERROR:|^ERROR:')) { throw "Test failed: $test" }
    }
    Write-Output ("All {0} source checks passed: the Old Ronin's movement and katana combat, the five regions and their side areas, normal-input enemy, guardian and mini-boss victories, secrets, saves, menus, key rebinding and the boss rush." -f $tests.Count)
} finally { Pop-Location }
