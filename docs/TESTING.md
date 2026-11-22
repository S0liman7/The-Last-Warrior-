# Testing report (version 2.2, 21 November 2026)

## Automated checks: all passing

Command: `tools/check.ps1 -Godot <Godot_v4.7.2-stable_win64_console.exe>`. It imports the project, then runs each suite headless at a fixed 60 FPS.

| Entry point | Result |
| --- | --- |
| Import | clean, no script or engine errors |
| `load_all` | every script loads; the title opens |
| `vertical_slice` | 14 / 14 |
| `traversal_test` | 121 / 121 (all 27 rooms, including the ten side-area rooms) |
| `ronin_movement_test` | 38 / 38 (including the sheathed stance and the draw cut) |
| `ronin_combat_test` | 46 / 46 |
| `ronin_slice` | 30 / 30 (bandit duel won by input at full health) |
| `samurai_enemy_test` | 47 / 47 (each of the ten enemy types beaten by input, with the new enemy tactics) |
| `ronin_adventure_test` | 220 / 220 |
| `boss_lifecycle_test` | 910 / 910 (five guardians and five mini-bosses) |
| `boss_input_test` | all ten bosses beaten by input at normal health, each on the first attempt |
| `polish_update_test` | 90 / 90 (controller checks on the PlayStation layout) |
| `menus_test` | 31 / 31 |
| `expansion_test` | 95 / 95 |
| `respawn_test` | 46 / 46 (new: the respawn fix) |
| `identity_test` | 222 / 222 (new: every character's identity) |
| `controls_test` | 87 / 87 (new: PS4 and PS2-adapter controllers) |
| `feel_test` | 17 / 17 (new: squash, stretch and the camera) |
| `tactics_test` | 29 / 29 (new: how guardians and enemies read the ronin) |
| **Total** | **2,043 assertions, 0 failures** |

**Boss bot results (version 2.2 run).** The guardians now choose their attacks by reading the ronin, and the bot still beat every boss on the first attempt. Seals left at the end:

| Boss | Seals left |
| --- | --- |
| Kagemaru | 1 of 5 |
| Tetsu-Oni | 2 of 5 |
| Chōchin | 2 of 5 |
| Yukiko | 2 of 5 |
| Kurogane | 4 of 5 |
| Jorōgumo | 5 of 6 |
| Karasu-Tengu | 4 of 6 |
| Kappa | 2 of 7 |
| Kamaitachi | 4 of 7 |
| Wanyūdō | 4 of 8 |

The margins are tighter than in 2.1 (where most guardians ended with 3 of 5): the fights are harder but still won. A seal or so varies between runs, because a few hazards land at random spots.

**Frame rate.** `tests/perf_benchmark.gd` (run with graphics) measures five busy scenes with the old and the new drawing back to back. On a GeForce GTX 1650 with vsync off the new drawing is 1.39 to 2.08 times faster (87 fps instead of 42 with fourteen enemies on screen). The full table is in the changelog; the raw results are in `docs/performance/`.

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
- **Feel and tactics:** squash, stretch and the camera kick; guardians' choices (distance, habits, rhythm, chains, gaps, seeding), and enemy turn-taking, whiff punishes, leading archers, evading wolves, feints and ripostes.
- **Side areas:** passages in and out, both hidden entrances, cracked walls (a standing wall blocks the charm), charms adding Ki per hit, characters before and after their mini-boss, the living scenery and the map.
- **Menus:** the death screen, key rebinding (swaps, cancelling and reset), and the boss rush from start to results, with the story progress restored afterwards.

## Still to be checked by a person

- A first-time playthrough of the whole journey, side areas included. Its length and each boss's difficulty are not measured yet, and the adaptive guardians have been judged by the bot only.
- The real PS4 controller and the PS2 pad on its USB adapter (connecting, vibration, unplugging, Map your controller).
- Whether players find the two hidden entrances and the cracked walls without help.
- Fullscreen on the presentation monitor, and other PCs and graphics cards.
- Rebinding keys and buttons on real hardware (the logic is tested; the feel is not).
- Listening to the music and sound mix with headphones.
