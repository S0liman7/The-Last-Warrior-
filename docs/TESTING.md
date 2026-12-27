# Testing report (version 2.3.1, 27 December 2026)

## Automated checks: all passing

Command: `tools/check.ps1 -Godot <Godot_v4.7.2-stable_win64_console.exe>`. It imports the project, then runs each suite headless at a fixed 60 FPS.

| Entry point | Result |
| --- | --- |
| Import | clean, no script or engine errors |
| `load_all` | every script loads; the title opens |
| `vertical_slice` | 14 / 14 |
| `traversal_test` | 122 / 122 (all 27 rooms, including the ten side-area rooms) |
| `ronin_movement_test` | 39 / 39 (including the sheathed stance and the draw cut) |
| `ronin_combat_test` | 46 / 46 |
| `ronin_slice` | 30 / 30 (bandit duel won by input at full health) |
| `samurai_enemy_test` | 47 / 47 (each of the ten enemy types beaten by input, with the new enemy tactics) |
| `ronin_adventure_test` | 220 / 220 |
| `boss_lifecycle_test` | 910 / 910 (five guardians and five mini-bosses) |
| `boss_input_test` | all ten bosses beaten by input at normal health: eight or nine on the first attempt, Chōchin on the third (the bosses use chance, so one run in a few also needs a second attempt at another boss) |
| `polish_update_test` | 90 / 90 (controller checks on the PlayStation layout) |
| `menus_test` | 31 / 31 |
| `expansion_test` | 95 / 95 |
| `respawn_test` | 46 / 46 |
| `identity_test` | 228 / 228 |
| `controls_test` | 87 / 87 |
| `feel_test` | 17 / 17 |
| `tactics_test` | 29 / 29 |
| `motion_test` | 58 / 58 (how moving feels, the scarf, the wind, the comfort settings) |
| `scenery_test` | 89 / 89 (new: nothing floats in any of the 27 rooms, small animals, the sword's tip, Windows shortcuts) |
| **Total** | **2,198 assertions, 0 failures** |

**Are the bosses as hard as before?** The game is deterministic, so one won fight says little. For version 2.3 the same bot fought every boss twelve times with slightly different timing, in version 2.2 and in version 2.3:

| Boss | Wins of 12, version 2.2 | Wins of 12, version 2.3 | Seals left on average, 2.2 | Seals left on average, 2.3 |
| --- | ---: | ---: | ---: | ---: |
| Kagemaru | 9 | 7 | 1.6 | 1.4 |
| Tetsu-Oni | 12 | 12 | 1.8 | 2.2 |
| Chōchin | 4 | 4 | 0.6 | 0.8 |
| Yukiko | 10 | 12 | 1.5 | 2.0 |
| Kurogane | 5 | 5 | 1.1 | 1.0 |
| Jorōgumo | 12 | 12 | 3.6 | 3.8 |
| Karasu-Tengu | 12 | 12 | 3.5 | 4.6 |
| Kappa | 9 | 10 | 1.6 | 1.8 |
| Kamaitachi | 12 | 11 | 2.8 | 2.9 |
| Wanyūdō | 12 | 12 | 2.8 | 3.2 |
| **All** | **97 of 120** | **97 of 120** | **2.1** | **2.4** |

The bosses are as hard as they were; the small differences from boss to boss are within chance.

**Frame rate.** `tests/perf_benchmark.gd` (run with graphics) measures five busy scenes. On a GeForce GTX 1650 version 2.2 ran at 87 to 172 fps with vsync off (the table is in the changelog, the raw results in `docs/performance/`). Version 2.3 was compared with 2.2 side by side on another machine, one without a graphics card: the median frame took between 1 % and 9 % longer over three runs each, with up to a third fewer draw calls (276 → 185 on the forest road, 384 → 294 with fourteen enemies). On the GTX 1650, version 2.3 ran the five scenes at 82 to 172 fps (one run, 26 December 2026; runs differ by about 10 %).

**Packed build:** see the release notes in the Desktop folder's READ ME. The exported pack is checked with `--main-pack ... -- --qa-smoke`, run by the signed Godot program.

## What the checks cover

- **The road:** every room's exits, links, scrolls and charms can be reached with the skills its region allows, including real jumps over the skill gaps.
- **Movement and combat:** the timings, the combo, Iaido, parry, Ki and the Spirit Slash. Every enemy type's telegraph and behaviour.
- **Respawns:** cuts still hurt enemies, guardians and mini-bosses after any death (three in a row; during an attack, a dash, a parry or a hit-stop; after Return to Title and Continue).
- **Every boss attack:** its 0.4–0.8 s telegraph, recovery and signature mechanic:
  - Kagemaru's clones and shadows; the ogre's wall stun; the possessed lantern; Yukiko's ice armour; Kurogane's 斬 parry and floor collapse;
  - Jorōgumo's drop, the tengu's returned feathers, the kappa's bow, the weasel's low and high blades, and the wheel toppling at the wall.
- **Boss systems:** phases, the stagger meter, death and retry, rewards (skills, seals, Ki), the ending cutscene, saves and reloads.
- **Identities:** palettes, outlines, signature colours on slashes, sparks and bars, the white flash, the dissolve, the top-left light, afterimages, intro poses, taunts, each boss's bar frame and name card, the ronin's sheathed stance and parry petals, and his two looks from the pause menu.
- **Controllers:** the PS4 layout, PlayStation prompts, rebinding, the dead zone, vibration, controls.cfg, "Map your controller" and the mapping it saves, hot-plugging, and menus driven by pad events. All sent as engine-level joypad events and simulated connect signals.
- **Moving (version 2.3):** the jump's height and reach against the ones the levels were built for; every kindness to near misses, each with a check that it does not go too far; feet that match the ground; every new pose, and that none holds up a press; the scarf; the wind; the shake and flash settings; the F3 panel.
- **Feel and tactics:** squash, stretch and the camera kick; guardians' choices (distance, habits, rhythm, chains, gaps, seeding), and enemy turn-taking, whiff punishes, leading archers, evading wolves, feints and ripostes.
- **Scenery (version 2.3.1):** every sign, shrine, door, traveller, lantern, tree and wall stands on ground over its whole width; everything that hangs has posts, a ledge, a cliff or a hall to hang from; no platform cuts through a bell; signs and gates keep clear of each other; hares and frogs never land on air; no standing pose draws the sword below the ground; a key pressed with the Windows key is not a move.
- **Side areas:** passages in and out, both hidden entrances, cracked walls (a standing wall blocks the charm), charms adding Ki per hit, characters before and after their mini-boss, the living scenery and the map.
- **Menus:** the death screen, key rebinding (swaps, cancelling and reset), and the boss rush from start to results, with the story progress restored afterwards.

## Still to be checked by a person

- How the new movement feels in the hands, on a keyboard and on a controller. The numbers are measured; the feel is a person's to judge.
- A first-time playthrough of the whole journey, side areas included. Its length and each boss's difficulty are not measured yet, and the adaptive guardians have been judged by the bot only.
- The real PS4 controller and the PS2 pad on its USB adapter (connecting, vibration, unplugging, Map your controller).
- Whether players find the two hidden entrances and the cracked walls without help.
- Fullscreen on the presentation monitor, and other PCs and graphics cards.
- Rebinding keys and buttons on real hardware (the logic is tested; the feel is not).
- Listening to the music and sound mix with headphones.
