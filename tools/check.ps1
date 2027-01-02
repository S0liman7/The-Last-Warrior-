param([string]$Godot = 'godot')
$ErrorActionPreference = 'Stop'
$projectFolder = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
Push-Location -LiteralPath $projectFolder
try {
    $importLog = @(& $Godot --headless --path . --editor --import 2>&1)
    $importLog | Write-Output
    if ($LASTEXITCODE -ne 0 -or ($importLog -match 'SCRIPT ERROR:|^ERROR:')) { throw 'Project import failed' }
    $tests = @('load_all', 'vertical_slice', 'traversal_test', 'walk_test', 'ronin_movement_test', 'ronin_combat_test', 'ronin_slice', 'samurai_enemy_test', 'difficulty_test', 'traps_test', 'ronin_adventure_test', 'adventure_test', 'boss_lifecycle_test', 'boss_input_test', 'one_trick_test', 'polish_update_test', 'menus_test', 'expansion_test', 'respawn_test', 'identity_test', 'controls_test', 'feel_test', 'tactics_test', 'motion_test', 'skills_test', 'scenery_test',
        'run_cut_test', 'recoil_test', 'clash_test', 'slash_test', 'hurt_test', 'fall_test', 'omamori_test', 'rhythm_test', 'night_parade_test', 'detail_test', 'lab_test', 'ground_combo_test', 'same_moves_test', 'air_combo_test', 'skill_combo_test', 'launch_test', 'lab_foes_test', 'hit_freeze_test')
    foreach ($test in $tests) {
        $testLog = @(& $Godot --headless --path . --fixed-fps 60 --script "res://tests/$test.gd" 2>&1)
        $testLog | Write-Output
        if ($LASTEXITCODE -ne 0 -or ($testLog -match 'SCRIPT ERROR:|^ERROR:')) { throw "Test failed: $test" }
    }
    Write-Output ("All {0} source checks passed: the Old Ronin's movement and katana combat, the five regions and their side areas walked from end to end, the three paths, traps, thieves, letters and trials, normal-input enemy, guardian and mini-boss victories, secrets, saves, menus, key rebinding and the boss rush." -f $tests.Count)
} finally { Pop-Location }
