# Verification entry points

Run `tools/check.ps1 -Godot <Godot-4.7.2-console.exe>` from the project folder. It imports the project, then runs every suite headless. A nonzero exit, a script error or an engine error fails the run.

| Script | What it checks |
| --- | --- |
| `load_all.gd` | Loads every script in `scripts/`, `scripts/bosses/`, `scripts/components/`, `scripts/player/`, `scripts/player/states/`, `scripts/world/`, `ui/` and `tools/`, then opens the title. |
| `vertical_slice.gd` | First room and dojo: movement, damage, shrine, katana hits, retry. |
| `traversal_test.gd` | Every room's exits, links and scrolls are reachable with the skills its region allows, stepping the ronin's own jump arc frame by frame. Includes real jumps over the skill gaps and the widest gap that needs none, plus ice, wind, crumbling floors and lantern platforms. |
| `ronin_movement_test.gd` | The Old Ronin's state machine: acceleration and braking, variable jump, coyote time, jump buffer, dash (invulnerability, cooldown, afterimages), the skill-gated air dash, wall slide and wall jump, double jump, idle sheathe. |
| `ronin_combat_test.gd` | Katana combat: per-cut hitboxes and lunges, the 3-cut combo and its 0.4 s reset, hit-stop, knockback, Ki, the Iaido Strike, the 0.15 s parry, dash invulnerability, the Spirit Slash, death. |
| `ronin_slice.gd` | Forest Edge as a player meets it: signs, shrine, a normal-input bandit duel. |
| `samurai_enemy_test.gd` | The ten enemy types: telegraphs, behaviours, guards, and a normal-input duel against each. |
| `ronin_adventure_test.gd` | Progression across the five regions: title cards, arena gates, shrines, travellers, scrolls, map, save schema 5, courier-era migration, Continue, the ending. |
| `boss_lifecycle_test.gd` | All five guardians and all five mini-bosses: intro (name card, camera pan), every attack's 0.4–0.8 s telegraph and recovery, each signature mechanic, phases, stagger meter, death and retry, reward (skill, health seal or Ki), the ending cutscene, save and reload. |
| `boss_input_test.gd` | Normal-input victories over all ten bosses at normal health. The bot reads only what is on screen; it does not damage the bosses directly. |
| `polish_update_test.gd` | Shrines, relaxed route, transitions, controller events, prompts, effects, the death screen, menus and settings. |
| `menus_test.gd` | Title menu, settings, key rebinding (swap, cancel, reset, never written in QA), the death screen, and the boss rush from start to results, with the story progress restored afterwards. |
| `respawn_test.gd` | After a death and a retry from the shrine, real katana cuts still hurt enemies, a guardian and a mini-boss: three deaths in a row, deaths during an attack, a dash, a parry and a hit-stop (normal time afterwards), an enemy that stood down standing back up, and Return to Title then Continue. Guards the 2.2 fix for enemies that froze after a respawn. |
| `identity_test.gd` | Every character's identity: palettes of 4-6 key colours, dark outlines, signature, slash and spark colours, a unique health-bar frame and name card per boss, intro poses and taunts; the shared shader (white flash, death dissolve, light from the top-left that follows the facing); afterimages; the Old Ronin's sheathed stance, draw cut, crimson arcs and perfect-parry petals with the white flash; his two unlockable looks chosen from the pause menu; Tetsu-Oni's step shake, Chōchin's flicker, Yukiko's frost trail and spin, Kurogane's mirrored stance, phase colours and wild demon. |
| `controls_test.gd` | Controller support: the PS4 layout in the InputMap (✕ jump, □ attack, △ heavy, ○ dash, R1 parry, L1 skill, OPTIONS pause, touchpad or SELECT map), PlayStation button names that follow the last device (SELECT/START on a PS2 pad), controller rebinding with swaps and reserved buttons, the dead zone and vibration, controls.cfg save and load (and old controls.json keys), "Map your controller" for an unknown pad (the steps, raw presses, the SDL mapping saved and loaded), hot-plugging (pause when the pad in hand is unplugged, the offer for an unknown pad), vibration on hits, parries and guardian attacks, and menus driven by pad events with explicit focus neighbours. |
| `feel_test.gd` | Game feel: the ronin stretches into jumps, dashes and cuts, squashes on landing (deeper from higher) and when struck, pinches as he turns, kicks up dust as he runs and settles back to his exact pixels; the camera leans into a landed cut (never with screen shake off); guardians squash under blows, crouch into warnings, stretch into attacks, pinch as they turn and breathe at rest, with hurtboxes unchanged. |
| `tactics_test.gd` | Smarter fighting: what enemies read off the ronin (winding up, whiffing); guardians choose attacks by distance and habits (parries, dashes, keeping away, jumping, pressing in) with the designed rhythm still the likeliest, chains kept, finishers spaced, never three in a row, the same choices for the same duel, sooner answers to a missed cut, turning at once to a ronin who dashed past; enemies take turns in a crowd, punish a missed cut, archers lead a runner, wolves hop clear, bandits feint, elites riposte. |
| `motion_test.gd` | How moving feels (version 2.3): the jump, for short and long presses, against the height and reach the levels were built for; the two wall-jump shafts, climbed in as few wall jumps as before; late and early jumps, clipped corners and ledges, late wall jumps, presses made too soon or during a freeze-frame (each with a counter-check that it does not go too far); the dash's freeze, carry and eight-way switch; feet that cover exactly the ground under them; the push-off, turn, stop, ledge, long landing, roll and habit, none of which holds up a jump; the scarf's cloth and colours; one wind for scarf, grass and snow; the shake and flash settings; the F3 panel; at least 0.35 s of warning from every enemy. |
| `scenery_test.gd` | Nothing on the road floats (version 2.3.1). In all 27 rooms every piece of scenery stands on ground or hangs from something (`scripts/world/scenery.gd` knows how wide each piece's feet are), and signs, shrines and gates keep clear of each other. Small animals never land on air, the sword is never drawn below the ground, and Win+Shift+S is not a dash. |
| `expansion_test.gd` | The five side areas: passages in and out, the two hidden entrances, cracked walls and the omamori charms behind them (not reachable through a standing wall), the characters before and after their mini-boss, the rewards, Ki per hit with charms, the living scenery, the map, and save and reload. |

## How the tests behave

- **Safe for the player's files.** Tests enable `Progress.test_mode`, which resets settings and key bindings to the defaults. A run never inherits the player's choices and never writes them. Persistence checks use `user://qa-*.json` scratch files; the player's save is never replaced.
- **Lifecycle tests vs. input tests.** Lifecycle tests position actors and inject damage to isolate one transition at a time. Input tests use the real controls and normal health.
- **Controller checks** send real `InputEventJoypadButton` and `InputEventJoypadMotion` events through `Input.parse_input_event`; no physical pad is involved.

## Engine notes for writing tests

- Test scripts compile before autoloads exist. Reach singletons with `root.get_node("Progress")`. Any class a test names directly (`HitData`, `RoninWorld`, `KanjiArt`) must not use an autoload by name, so guardians are checked by method (`has_method("stagger_ratio")`) rather than by `SamuraiBoss`.
- `Input.action_press()` from a test registers on the **next** physics frame, so a tap must hold an action for two frames.
- After `reset_at()` in mid-air, `is_on_floor()` still says yes until the next physics frame; wait a few frames before testing a fall.
- `boss_input_test` starts each retry a few frames later than the last. The game is deterministic, so identical retries would replay the same fight.
- A freed node compares equal to `null`, so record whether something existed before it is freed.

## Not tests

- `scripts/build_verifier.gd` is the packed-build check. It runs only with `-- --qa-smoke`, through the exported pack.
- `world_tour.gd`, `boss_gallery.gd` and `menu_gallery.gd` save stills to `docs/samurai/`; `expansion_gallery.gd` saves the side areas and mini-bosses to `docs/expansion/`. Run them with graphics, for example `<engine> --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/boss_gallery.gd`.
- `identity_gallery.gd` saves the character identities to `docs/identity/`, `controls_gallery.gd` the controller screens to `docs/controls/`, and `report_gallery.gd` the ronin's moves used in the final report to `docs/report/`. `perf_benchmark.gd` measures the frame rate of five busy scenes and writes `docs/performance/benchmark-<label>.json`.
- Test and tool scripts are excluded from the Windows export.
