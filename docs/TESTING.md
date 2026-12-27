# Testing report (version 2.4, 27 December 2026)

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
| `ronin_adventure_test` | 221 / 221 |
| `boss_lifecycle_test` | 910 / 910 (five guardians and five mini-bosses) |
| `boss_input_test` | all ten bosses beaten by input at normal health, each on the first attempt (the bosses use chance, so now and then one of them needs a second) |
| `polish_update_test` | 90 / 90 (controller checks on the PlayStation layout) |
| `menus_test` | 31 / 31 |
| `expansion_test` | 95 / 95 |
| `respawn_test` | 46 / 46 |
| `identity_test` | 228 / 228 |
| `controls_test` | 87 / 87 |
| `feel_test` | 17 / 17 |
| `tactics_test` | 29 / 29 |
| `motion_test` | 58 / 58 (how moving feels, the scarf, the wind, the comfort settings) |
| `skills_test` | 153 / 153 (new: the twelve skills, by real input) |
| `scenery_test` | 89 / 89 (nothing floats in any of the 27 rooms, small animals, the sword's tip, Windows shortcuts) |
| **Total** | **2,352 assertions, 0 failures** |

**Are the bosses as hard as before?** A little easier, as they should be for a hero who can do more. The game is deterministic, so one won fight says little: a bot fought every boss twelve times with slightly different timing, in each version. For version 2.4 it did so twice, once with the plain moves only and once with the new skills (it heals when it is hurt and has room, throws kunai from afar, and uses the Rising and the Falling Cut).

| Boss | Wins of 12: 2.2 | 2.3 | 2.4, plain moves | 2.4, new skills | Seals left: 2.2 | 2.3 | 2.4, plain moves | 2.4, new skills |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Kagemaru | 9 | 7 | 11 | 12 | 1.6 | 1.4 | 2.7 | 3.7 |
| Tetsu-Oni | 12 | 12 | 12 | 12 | 1.8 | 2.2 | 2.9 | 3.3 |
| Chōchin | 4 | 4 | 8 | 11 | 0.6 | 0.8 | 1.7 | 3.0 |
| Yukiko | 10 | 12 | 12 | 12 | 1.5 | 2.0 | 3.8 | 3.7 |
| Kurogane | 5 | 5 | 4 | 5 | 1.1 | 1.0 | 0.8 | 1.0 |
| Jorōgumo | 12 | 12 | 12 | 12 | 3.6 | 3.8 | 4.0 | 3.8 |
| Karasu-Tengu | 12 | 12 | 12 | 12 | 3.5 | 4.6 | 4.3 | 4.2 |
| Kappa | 9 | 10 | 12 | 12 | 1.6 | 1.8 | 2.6 | 3.0 |
| Kamaitachi | 12 | 11 | 12 | 11 | 2.8 | 2.9 | 3.5 | 2.6 |
| Wanyūdō | 12 | 12 | 12 | 12 | 2.8 | 3.2 | 3.8 | 4.7 |
| **All** | **97 of 120** | **97 of 120** | **107 of 120** | **111 of 120** | **2.1** | **2.4** | **3.0** | **3.3** |

- Lord Kurogane is as hard as ever; the first four guardians are where the new skills show.
- Even the plain bot does better than before, because presses that used to be lost now count: an Iaido Strike asked for in the middle of a swing follows it instead of vanishing.
- Twelve fights are few, and a difference of two or three wins is within chance. Yukiko was fought a hundred times in version 2.3 and in an earlier build of 2.4 to be sure of that: 83 and 82 wins.

**Frame rate.** `tests/perf_benchmark.gd` (run with graphics) measures five busy scenes. On a GeForce GTX 1650 version 2.2 ran at 87 to 172 fps with vsync off (the table is in the changelog, the raw results in `docs/performance/`). Version 2.3 was compared with 2.2 side by side on another machine, one without a graphics card: the median frame took between 1 % and 9 % longer over three runs each, with up to a third fewer draw calls (276 → 185 on the forest road, 384 → 294 with fourteen enemies). Version 2.4 was compared with 2.3 on that machine in the same way: the duels run as fast as before, and the first forest, where the master's stones glow, takes about a tenth longer (20 more draw calls). Neither version has been measured on the GTX 1650 yet. On the GTX 1650, version 2.3 ran the five scenes at 82 to 172 fps, and version 2.4 with the fixes of 2.3.1 at 88 to 178 fps (runs differ by about 10 %).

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
- **The twelve skills (version 2.4):** walking through the first two areas teaches eight, none can be missed, and older saves receive theirs; what every move does, costs, reaches and can be broken by; presses that come a little early or a little uneven; every new state ends cleanly on a cancel, a blow and a respawn; up opens no door in a fight; no gate can be climbed; the card, the Skills page and the status panel, on keyboard and controller.
- **Feel and tactics:** squash, stretch and the camera kick; guardians' choices (distance, habits, rhythm, chains, gaps, seeding), and enemy turn-taking, whiff punishes, leading archers, evading wolves, feints and ripostes.
- **Scenery (version 2.3.1):** every sign, shrine, door, traveller, lantern, tree and wall stands on ground over its whole width; everything that hangs has posts, a ledge, a cliff or a hall to hang from; no platform cuts through a bell; signs and gates keep clear of each other; hares and frogs never land on air; no standing pose draws the sword below the ground; a key pressed with the Windows key is not a move.
- **Side areas:** passages in and out, both hidden entrances, cracked walls (a standing wall blocks the charm), charms adding Ki per hit, characters before and after their mini-boss, the living scenery and the map.
- **Menus:** the death screen, key rebinding (swaps, cancelling and reset), and the boss rush from start to results, with the story progress restored afterwards.

## Still to be checked by a person

- How the new movement and the new skills feel in the hands, on a keyboard and on a controller. The numbers are measured; the feel is a person's to judge.
- Whether eight skills in the first two areas are a joy or too much at once for a new player, and how much easier the guardians are for a good one.
- A first-time playthrough of the whole journey, side areas included. Its length and each boss's difficulty are not measured yet, and the adaptive guardians have been judged by the bot only.
- The real PS4 controller and the PS2 pad on its USB adapter (connecting, vibration, unplugging, Map your controller).
- Whether players find the two hidden entrances and the cracked walls without help.
- Fullscreen on the presentation monitor, and other PCs and graphics cards.
- Rebinding keys and buttons on real hardware (the logic is tested; the feel is not).
- Listening to the music and sound mix with headphones.
