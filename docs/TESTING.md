# Testing report (version 2.9, 2 January 2027)

## Automated checks: all passing

Command: `tools/check.ps1 -Godot <Godot_v4.7.2-stable_win64_console.exe>`. It imports the project, then runs each suite headless at a fixed 60 FPS.

| Entry point | Result |
| --- | --- |
| Import | clean, no script or engine errors |
| `load_all` | every script loads; the title opens |
| `vertical_slice` | 14 / 14 |
| `traversal_test` | 154 / 154 (every room and passage, side areas and trials included) |
| `walk_test` | 258 / 258 (every room walked by real key presses from edge to edge, and out to each of its secrets) |
| `ronin_movement_test` | 39 / 39 (including the sheathed stance and the draw cut) |
| `ronin_combat_test` | 46 / 46 |
| `ronin_slice` | 30 / 30 (bandit duel won by input at full health) |
| `samurai_enemy_test` | 47 / 47 (each of the ten enemy types beaten by input, with the new enemy tactics) |
| `difficulty_test` | 92 / 92 (the three paths, foes who answer, heavy blows, the limited breath, the last stand, the shout, the view in duels) |
| `traps_test` | 64 / 64 (the twelve moving things of the road) |
| `ronin_adventure_test` | 291 / 291 |
| `adventure_test` | 396 / 396 (thieves, letters, trials, Jizō, travel, journal, map and the black mirror) |
| `boss_lifecycle_test` | 2,267 / 2,267 (five guardians, five mini-bosses, Kage and the ten yokai of the night parade) |
| `boss_input_test` | all twenty-one bosses and the five named thieves beaten by input on the Ronin's path, without healing or techniques (nineteen of them at the first try; five need two, Kage three and Wanyūdō four) |
| `one_trick_test` | two bots that know one trick each: with the Falling Cut alone all ten fights against five guardians are lost; with three cuts and a dash through them 5 of 14 are won, against the seven who used to fall to it |
| `polish_update_test` | 92 / 92 (controller checks on the PlayStation layout) |
| `menus_test` | 31 / 31 |
| `expansion_test` | 95 / 95 |
| `respawn_test` | 46 / 46 |
| `identity_test` | 554 / 554 |
| `controls_test` | 111 / 111 (the PS4 layout, the buttons of the three skills, older key files, and a mapping that lacks a button or is mixed up) |
| `feel_test` | 17 / 17 |
| `tactics_test` | 29 / 29 |
| `motion_test` | 58 / 58 (how moving feels, the scarf, the wind, the comfort settings) |
| `skills_test` | 156 / 156 (the fourteen skills, by real input) |
| `scenery_test` | 139 / 139 (nothing floats in any room, small animals, the sword's tip, Windows shortcuts) |
| `run_cut_test` | 22 / 22 (cutting on the run, feet that never slide) |
| `recoil_test` | 25 / 25 (the step with a cut that lands, arm's length, weight, the ring on guards and walls) |
| `clash_test` | 24 / 24 (crossed blades, arrows cut out of the air) |
| `slash_test` | 26 / 26 (the crescent is exactly the hitbox, in every frame) |
| `hurt_test` | 31 / 31 (what a wound does, and the settings that soften it) |
| `fall_test` | 23 / 23 (how enemies fall) |
| `omamori_test` | 97 / 97 (the twelve omamori, their cords and their page) |
| `rhythm_test` | 267 / 267 (strings, openings and parries of all twenty-one guardians) |
| `night_parade_test` | 132 / 132 (the night gates, the ten secret arts by real input, their button, their page and what is saved) |
| `detail_test` | 149 / 149 (the painted pictures, the plants, prints and animals, the marks of a fight, the painted blows, the scroll with its records, and the painted title and endings) |
| `lab_test` | 69 / 69 (the combat test room, its dummy, its boxes and its panel, and that it never touches the saved journey) |
| `ground_combo_test` | 64 / 64 (the three cuts, their numbers and their reach, no lost press in any rhythm on both devices, a dash out of every attack, a clean way out of every state) |
| `air_combo_test` | 48 / 48 (the launcher, the air combo and the slam, the whole way up and back down in every rhythm on both devices, corners and ceilings, and that nobody stays in the air for ever) |
| `skill_combo_test` | 68 / 68 (the Spirit bar and its prices, the three skills on the ground and in the air, one more air combo and never a second, the whole way with each skill in every rhythm on both devices, crowds, corners and drops, and that nobody stays in the air for ever) |
| `launch_test` | 48 / 48 (who can be launched, when, and how he comes down: every enemy, the thieves and all twenty-one guardians; what keeps one trick from winning; nobody is caught for ever) |
| `hit_freeze_test` | 53 / 53 (a blow stops only the two who fight, and for how long; no press is lost in that time; the sounds, the sparks and the camera; menus by the actions of the Input Map) |
| `lab_foes_test` | 22 / 22 (every enemy, guardian and thief in the test room, still and fighting) |
| `same_moves_test` | 22 / 22 (running, jumping and dashing as in version 2.8, frame by frame, 21 ways) |
| **Total** | **6,216 assertions, 0 failures** |

## The ten yokai: how hard are they?

The same bot as below fought each of them 24 times on the Ronin's path, each fight with its own dice. It uses the plain moves only (cuts, Iaido Strike, dash, parry): no secret arts, no techniques, no omamori and, except in the last column, no healing.

| Land | Yokai | Its gate | Wins of 24 | Seals left | Seconds of a won fight | Healing in the openings: wins of 8 |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| Bamboo Forest | Bunbuku | open | 16 | 1.4 | 35 | 5 |
|  | Okon | after Kagemaru | 12 | 1.3 | 37 | 6 |
| Mountain Temple | Raitarō | open | 15 | 1.5 | 59 | 5 |
|  | Ōmukade | after Tetsu-Oni | 14 | 1.2 | 46 | 6 |
| Lantern Swamp | Umibōzu | open | 13 | 1.1 | 55 | 7 |
|  | Oroku | after Lady Chōchin | 16 | 1.3 | 53 | 7 |
| Frozen Pass | Iwao | open | 15 | 1.1 | 51 | 5 |
|  | Mochizuki | after Yukiko | 12 | 1.2 | 49 | 5 |
| Burning Castle | Gashadokuro | open | 13 | 1.1 | 57 | 6 |
|  | **Nurarihyon** | after the other nine | 8 | 0.6 | 53 | 3 |
| | **All ten** | | **134 of 240** | **1.2** | | **55 of 80** |

- **By design:** the five whose gates burn from the beginning are for whoever comes by (the bot won 72 of 120 fights, 60 %); the four behind the guardians are a little harder (54 of 96, 56 %); the lord of the parade is the hardest of the ten (8 of 24, 33 %).
- **The other two paths:** on the Traveller's path the bot wins 40 of 40 fights, on the Master's 5 of 40.
- **The rest of the game is as hard as before.** The sixteen opponents of version 2.6 were fought again: 94 of 128 won (73 %; in version 2.6 it was 261 of 384, 68 %). A difference like that is chance in so few fights.
- How the numbers were found: health and speeds were changed until the bot won as often as planned; then these 240 fights were fought with the final numbers.
- The bot had to learn how the new attacks are answered: to jump early what stands higher, to run from falling skulls, to leave a ring of lanterns, to dash through two closing palms, and not to dash into a row that is still running. Whatever it could never escape was changed: the hare's whirling mallet left no moment for a dash.

**Does a secret art win by itself?** Ten more bots fight like the plain one, but spend all their Spirit on one art, at its best moment, against Lady Chōchin, Captain Jūbei, Lord Kurogane (8 fights each). The plain bot wins 63 % of its fights against these 3, which would be 15 of 24.

| The only art | Wins of 24 | How often he used it in a fight |
| --- | ---: | ---: |
| Iron Kettle | 13 | 3.9 |
| Fox Fire | 3 | 5.5 |
| Thunder Cut | 8 | 5.7 |
| Chain Hook | 8 | 7.8 |
| Great Wave | 8 | 6.5 |
| Returning Blade | 11 | 7.1 |
| Kiai | 5 | 8.3 |
| Full Moon Cut | 9 | 4.8 |
| Bone Hand | 5 | 7.0 |
| Night Parade | 9 | 0.4 |

- **No.** The best of them wins 13 of 24, the plain bot 15: it spends the same Spirit on the Iaido Strike, and that stays the better bargain. A bot that uses no Spirit at all wins 11.
- One art was too strong at first: with the Iron Kettle alone the bot won 17 of 24. It costs 45 Spirit now instead of 35, and its ring cuts for two instead of three.
- The bot is clumsy with them: it stands still in front of a swordsman to call an art. A player who uses one at the right moment gets more out of it, but pays the same.

## How hard is it now?

A bot fought everybody 24 times on the Ronin's path, each fight with its own dice. It uses the plain moves only (cuts, Iaido Strike, dash, parry): no techniques, no omamori and, except in the last column, no healing. There it also draws a Healing Breath at the start of an opening while it has one left, as a careful player would.

| Land | Opponent | 2.5: wins of 24 | seals left | **2.6: wins of 24** | seals left | seconds of a won fight | healing in the openings: wins of 12 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Bamboo Forest | Gonta of the Red Fang | new |  | 22 | 3.1 | 15 | 11 |
|  | Jorōgumo | 24 | 3.2 | 22 | 2.5 | 39 | 10 |
|  | **Kagemaru** | 24 | 3.2 | 21 | 3.0 | 25 | 12 |
| Mountain Temple | Gankei the Unbowed | new |  | 18 | 2.2 | 23 | 9 |
|  | Karasu-Tengu | 24 | 3.2 | 18 | 2.7 | 43 | 12 |
|  | **Tetsu-Oni** | 24 | 3.1 | 19 | 1.6 | 29 | 11 |
| Lantern Swamp | The Drowned Groom | new |  | 18 | 1.8 | 18 | 7 |
|  | Kappa | 20 | 1.9 | 15 | 2.5 | 18 | 9 |
|  | **Chōchin** | 24 | 2.8 | 16 | 2.3 | 45 | 5 |
| Frozen Pass | Shirogane | new |  | 14 | 2.0 | 17 | 8 |
|  | Kamaitachi | 23 | 2.4 | 18 | 2.0 | 22 | 8 |
|  | **Yukiko** | 21 | 3.1 | 18 | 2.6 | 40 | 10 |
| Burning Castle | Captain Jūbei | new |  | 11 | 1.4 | 30 | 6 |
|  | Wanyūdō | 23 | 2.9 | 11 | 1.9 | 20 | 9 |
|  | **Lord Kurogane** | 16 | 1.3 | 11 | 1.7 | 66 | 7 |
| Beyond the mirror | Kage | new |  | 9 | 1.2 | 47 | 1 |
| | **The ten of version 2.5** | **223 of 240** | **2.7** | **169 of 240** | **2.3** | | |
| | **All sixteen** | | | **261 of 384** | **2.2** | | **135 of 192** |

- **The road gets steeper from land to land:** the bot wins 90 % of its fights in the bamboo, 76 % at the temple, 68 % in the swamp, 69 % in the snow, 46 % in the castle, and 38 % behind the mirror.
- **The other two paths:** against five of them, six fights each, it wins 30 of 30 on the Traveller's path and 6 of 30 on the Master's.
- The numbers were set with the first twelve fights (137 of 192 won). The other twelve were fought afterwards, to test them: 124 of 192.
- **No single technique wins by itself.** Another bot knows only the Falling Cut: it jumps onto the guardian and stays above it. Before the guardians learned to shout it won 35 of 40 fights, against nine of the ten it was tried on. Now it wins 2 of 44 against all eleven (`one_trick_test` keeps watch over that; since the combat upgrade the Falling Cut throws him up from a foe no more, and the bot wins 0 of 10). A bot that knows only the Rising Cut beats Kagemaru, but wins only 1 of 12 fights against Tetsu-Oni, Yukiko and Lord Kurogane. One that does nothing but dash through them with the Shadow Step wins 0 of 36.
- **Three cuts and a dash through the guardian** was the strongest trick left: a bot that did only that, again and again, won 68 of 126 fights against the twenty-one guardians in stage 4 of the combat upgrade. Since stage 5 they shout whoever runs through them again and again off, follow him with their eyes for two thirds of a warning, and plain cuts fill their stagger bar more slowly: it won 34 of 126. In version 2.9, where they notice every dash that goes right through them, it wins 19 (`one_trick_test` keeps watch over that, too). It still has its best chances against three of the smaller ones: Kamaitachi (5 of 6), Wanyūdō (4) and Umibōzu (3).
- **Nor do the other ways of the combat upgrade.** Bots that play one way again and again and never look at what the guardian does, against Kagemaru, Tetsu-Oni, Yukiko, Jorōgumo and Lord Kurogane, 20 fights for each way. What they won in stage 4, with the guardians of stage 5, and in version 2.9:

  | The only way | Stage 4 | Stage 5 | Version 2.9 |
  | --- | ---: | ---: | ---: |
  | Three cuts | 5 | 0 | 2 |
  | Three cuts, launcher, air combo, slam | 8 | 5 | 3 |
  | Launcher, air combo, slam | 3 | 1 | 0 |
  | Three cuts; the whole way up and down whenever the guardian reels | | 0 | 1 |
  | Three cuts and the Wind Blade | 9 | 6 | 9 |
  | Three cuts and the Dash Slash | 9 | 8 | 4 |
  | Three cuts and the Whirlwind | 3 | 2 | 3 |

  (With the moves of version 2.8: three cuts 6, three cuts and the Spirit Slash 7.) The one who still falls to a single trick is Kagemaru, the first and easiest of them: the Wind Blade beat him four times out of four, the Whirlwind three times and the Dash Slash twice. Twenty fights are few, so the strongest of these ways, the Wind Blade, was measured again with 60: 26 won in stage 5, 26 in version 2.9.
- **Whoever fights fairly has it as before.** The bot of the table above, which parries and dodges, fought all twenty-one guardians and the five thieves, 8 fights each with the same dice: 136 of 208 won in stage 4, 140 in stage 5, 141 in version 2.9. It goes for the launcher whenever a guardian reels: in version 2.9 190 times in these fights, and 152 times the guardian flew. Lord Kurogane had become harder since stage 2, because three cuts are worth 3.5 points instead of 4: with the same dice the bot won 8 of 12 fights in version 2.8 and 3 of 12 in stage 4. With 78 points of health instead of 90 it won 6 of 12 other fights, where stage 4 had won 5.
- The White Wolf fights on a cliff. When the bot falls off it, he lets it go, and the fight counts as lost.
- The bot reacts faster than a person, but a person has twelve techniques, omamori and three breaths. How hard an opponent is for a person, only a person can say. If one is too hard or too easy: `Health Points`, `Strings` and `Opening Seconds` in `bosses/*.tres`; for all of them at once, the table in `scripts/world/ronin_path.gd`.

### Version 2.5 and version 2.4

The same measurement for the two versions before. For a bot, the bosses of 2.5 were as hard as those of 2.4. It fought every boss 24 times in each version, each fight with its own dice. It uses the plain moves only (cuts, Iaido Strike, dash, parry), wears no omamori, and heals only in the last two columns: there it also draws a Healing Breath at the start of an opening, as a careful player would.

| Boss | Wins of 24: 2.4 | 2.5 | Seals left: 2.4 | 2.5 | Seconds of a won fight: 2.4 | 2.5 | 2.5, healing: wins of 12 | seals left |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Kagemaru | 24 | 24 | 3.2 | 3.2 | 16 | 15 | 12 | 3.8 |
| Tetsu-Oni | 24 | 24 | 3.1 | 3.1 | 19 | 24 | 12 | 2.9 |
| Chōchin | 19 | 24 | 1.8 | 2.8 | 41 | 38 | 12 | 4.4 |
| Yukiko | 24 | 21 | 2.9 | 3.1 | 24 | 29 | 12 | 4.0 |
| Kurogane | 16 | 16 | 1.4 | 1.3 | 33 | 50 | 10 | 2.2 |
| Jorōgumo | 21 | 24 | 2.9 | 3.2 | 26 | 26 | 12 | 4.3 |
| Karasu-Tengu | 24 | 24 | 4.0 | 3.2 | 28 | 27 | 12 | 4.5 |
| Kappa | 21 | 20 | 2.6 | 1.9 | 16 | 20 | 11 | 2.5 |
| Kamaitachi | 22 | 23 | 3.0 | 2.4 | 10 | 15 | 11 | 2.2 |
| Wanyūdō | 24 | 23 | 3.3 | 2.9 | 14 | 16 | 12 | 3.2 |
| **All** | **219 of 240** | **223 of 240** | **2.8** | **2.7** | **22** | **26** | **116 of 120** | **3.4** |

- The openings alone made the bosses easier (116 wins of 120, 3.4 seals left), so most of them have more health now, and cuts in an opening count only a quarter toward the stagger meter. The changed values are in the changelog.
- The numbers were set with the first twelve fights. The other twelve were fought afterwards, to test them: 109 wins in version 2.4, 108 in version 2.5.
- Whoever heals in the openings has it easier: the bot then keeps 3.4 seals instead of 2.7. If that is too much, lower `Opening Seconds` in `bosses/*.tres`.
- Twelve fights are few: Lord Kurogane fell 10 times in the first twelve and 6 times in the next.
- The bot shows whether the balance has moved. How hard a boss is for a person, only a person can say.

### Earlier versions

Measured in the same way for versions 2.2 to 2.4, on another machine. (In that sample every fight began from the same dice, so its numbers for 2.4 differ a little from those above.)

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

## Frame rate

`tests/perf_benchmark.gd` (run with graphics, vsync off) measures six busy scenes, with `--rooms` every room, and with `--yokai` the ten of the night parade while they fight. On a GeForce GTX 1650, versions 2.7 and 2.8 were measured twice each, in turn (frames per second):

| Scene | 2.7 | 2.8 |
| --- | ---: | ---: |
| The first forest road | 177, 178 | 243, 246 |
| Fourteen enemies at once | 85, 87 | 98, 99 |
| Kagemaru's clones | 164, 159 | 203, 207 |
| Yukiko's spin | 190, 192 | 192, 191 |
| Lord Kurogane as the demon | 180, 180 | 190, 187 |
| Cutting without a pause in a crowd of ten | 81, 75 | 70, 75 |

- The painted road is faster than the plain one: one picture takes the place of hundreds of shapes, and a whole figure needs two draw calls instead of eight. Yukiko's fight and the last scene are no faster: the figures in them have many more parts than before.
- **Every room** (43, five places in each): the slowest place runs at 107 fps (Forest Edge), 114 (Burning Gate), 122 (Snowbound Trail) and up to 354. The slowest single frame took 20.0 ms.
- **The ten yokai,** eight seconds of fighting each, in their second phase: from 142 fps (Nurarihyon) and 180 (Gashadokuro) up to 242 (Oroku). Against Nurarihyon the ronin calls his own Night Parade again and again. One frame in a hundred takes 7 to 13 ms.
- In the two scenes with a crowd, one frame in a hundred takes 15 to 24 ms, in both versions: such a frame is late at 60 fps.
- **Starting the game** takes 1.4 s longer (6.3 s until the title, from the project folder), because all pictures are loaded at the beginning. Entering a room takes as long as before, 0.3 s.
- **The combo of the combat upgrade** (stage 3), the whole way from the ground into the air and back down, seven times in the test room, the hitboxes drawn: 6.8 ms for a picture on average, 14.8 ms for the slowest one. None of them was late at 60 fps (16.7 ms), not even in the first chain.
- **The same way with the Whirlwind in its middle** (stage 4, 17 hits): 5.8 ms on average. Of 11,900 pictures in 18 chains five came late, the slowest after 18.5 ms. They had nothing to do with the blows: they came while he stood still as well. Among six foes, all of them struck six times, a picture takes 10 ms.
- **With a guardian instead of the dummy** (stage 5), the same way twice each against Kagemaru, Tetsu-Oni, Gashadokuro and Nurarihyon: 7.5 to 8.5 ms on average; of 4,448 pictures six came late, the slowest after 19.5 ms. Six foes and the dummy launched together and all held in the air: 11 ms on average, and 5 of 317 pictures late (the slowest 27 ms).
- **Version 2.9,** the same two ways: against the four guardians 7.7 to 8.6 ms on average; of 4,381 pictures 35 came late, the slowest after 21.7 ms. Stage 5, measured again on the same day with the same other programs open, took 8.2 to 9.0 ms, and 31 of 4,151 came late. Six foes and the dummy launched together (six times in each version): 10.8 ms on average and 5.8 % of the pictures late, where stage 5 took 11.5 ms and 7.6 % came late. Whoever stands still computes nothing. Only the picture of the blow itself takes longer than before when all seven are struck in the same moment (15.8 ms instead of 13.9).
- The raw results are in `docs/performance/` (`benchmark-2.8-gtx1650.json`, `-rooms-` and `-yokai-`). Slower PCs have not been measured.

**Packed build:** the exported game of version 2.9 (a pack of 8.8 MB) passes its own 95 checks (`--main-pack ... -- --qa-smoke`, run by the signed Godot program). It is the first one since version 2.4, so it brings versions 2.5 to 2.9 together.

## What the checks cover

- **The road:** every room's exits, links, scrolls and charms can be reached with the skills its region allows, including real jumps over the skill gaps.
- **Movement and combat:** the timings, the combo, Iaido, parry, Spirit and the Wind Blade. Every enemy type's telegraph and behaviour.
- **Respawns:** cuts still hurt enemies, guardians and mini-bosses after any death (three in a row; during an attack, a dash, a parry or the stop of a blow; after Return to Title and Continue).
- **Every boss attack:** its 0.4–0.8 s telegraph, recovery and signature mechanic:
  - Kagemaru's clones and shadows; the ogre's wall stun; the possessed lantern; Yukiko's ice armour; Kurogane's 斬 parry and floor collapse;
  - Jorōgumo's drop, the tengu's returned feathers, the kappa's bow, the weasel's low and high blades, and the wheel toppling at the wall.
- **Boss systems:** phases, the stagger meter, death and retry, rewards (skills, seals, Spirit), the ending cutscene, saves and reloads.
- **Identities:** palettes, outlines, signature colours on slashes, sparks and bars, the white flash, the dissolve, the top-left light, afterimages, intro poses, taunts, each boss's bar frame and name card, the ronin's sheathed stance and parry petals, and his two looks from the pause menu.
- **Controllers:** the PS4 layout, PlayStation prompts, rebinding, the dead zone, vibration, controls.cfg, "Map your controller" and the mapping it saves, hot-plugging, and menus driven by pad events. All sent as engine-level joypad events and simulated connect signals.
- **Moving (version 2.3):** the jump's height and reach against the ones the levels were built for; every kindness to near misses, each with a check that it does not go too far; feet that match the ground; every new pose, and that none holds up a press; the scarf; the wind; the shake and flash settings; the F3 panel.
- **The twelve skills (version 2.4):** walking through the first two areas teaches eight, none can be missed, and older saves receive theirs; what every move does, costs, reaches and can be broken by; presses that come a little early or a little uneven; every new state ends cleanly on a cancel, a blow and a respawn; up opens no door in a fight; no gate can be climbed; the card, the Skills page and the status panel, on keyboard and controller.
- **The combat (version 2.5):** the first two cuts keep his speed, the third plants his feet; the crescent is the hitbox in every frame; what a cut does to him and to an enemy by its weight; guards, walls and crossed blades; every part of a wound, and the settings that turn it off; bodies that never lie on air; what each omamori changes, measured in play, and that no more can be worn than the cords allow; in real fights, that every guardian strings two or three attacks together and that nothing can hurt him in the opening after them.
- **The harder road (version 2.6):** the three paths and everything that differs between them; foes who set their feet and answer, heavy blows with their red mark, blades knocked aside; the limited Healing Breath; a guardian's last stand; the guardians' shout and the heavy foes' cut straight up, for whoever will not come down from their heads, and a bot that proves the Falling Cut no longer wins by itself; the view that holds still in a duel, so that every guardian stays in sight; every trap (it warns, it hurts only when it should, it costs one seal, a dash passes through); every room walked by real key presses from one edge to the other and out to each of its secrets, with only the techniques he can have by then.
- **Beside the road (version 2.6):** the five named thieves (every move with its warning, their strings, their second half, letting go, their end), the letters and their readers, the five trials and what each one masters, the fifteen Jizō and their gifts, travel between shrines, the journal, the marks on the map, the black mirror and the duel behind it.
- **The night parade (version 2.7):** every move of the ten yokai with its warning, what it does and how it is escaped; their strings, openings, last stand and shout; their looks, bars, name cards and voices; the night gates, which of them burn and whom the others wait for; the ten secret arts by real input on both devices, what each costs, does and leaves undone when a blow breaks it, and that none cuts deeper for its Spirit than the older techniques; their page; older saves and older key bindings.
- **Every stone and every leaf (version 2.8):** every strip of pictures holds as many steps as the game counts and none of them is empty; what repeats fits its own other side; every piece in every room has a picture; plants stand on the ground, hide neither spikes nor anything one can use, stand in nobody's way, bend, fall and grow again, and give nothing; footprints fade; every kind of animal lives somewhere; all twenty-one guardians and the five thieves lose pieces of themselves as their health falls, and none of their wounds closes; Kagemaru's shadows look like him; every blow that the scripts of the bosses, thieves and foes send has a picture that is not smaller than the space that hurts, and still warns, strikes and ends when it did; the scroll in every state, by keys, wheel and button, with real meetings, falls and victories; the title, the letter and the four pictures of the ending, each in its turn and beside its words; older and damaged saves.
- **The combat upgrade (version 2.9):** the test room and everything its panel says, with every enemy, guardian and thief in it; who can be launched, when and how often, how high he flies, what finds him in the air, how he lies and gets up, and that nothing can strike him in that time; a phase, the last blow, a death and a retry in the middle of a flight; the stagger bar, the shout and the eyes of the guardians; one state for every move, with a hitbox that is on only in its active part and strikes once; the ground combo, the launcher, the air combo, the slam and the three skills with their numbers, on every kind of foe; no press that is lost, in any rhythm, with the keyboard and with a controller; what a dash breaks off; what fills the Spirit bar and what empties it, and that a skill gives none back; one air combo for each flight and one more from a skill; every move broken off by a wound, a talk, another room or death; walls, ceilings, corners and drops; that nobody can stay in the air for ever; running, jumping and dashing as in version 2.8, frame by frame; a blow that stops exactly the two who fight, for as long as its number says, both of them free again in the same frame, whatever happens in between; the sound, the sparks and the shake of every cut; and no script that asks a controller for a number.
- **Random buttons (version 2.9).** A bot that presses anything at random played all 43 rooms twice, 62,000 frames, and then stayed close to each of the twenty-one guardians for most of a minute, 60,000 frames more. It watches whether anybody gets stuck in a wall, in the floor, in a move, in the air or in the freeze of a blow, and whether the engine reports an error. Nothing of that happened. (This bot is not part of the project.)
- **Feel and tactics:** squash, stretch and the camera (still under a cut, shaken by the launcher and the slam); guardians' choices (distance, habits, rhythm, chains, gaps, seeding), and enemy turn-taking, whiff punishes, leading archers, evading wolves, feints and ripostes.
- **Scenery (version 2.3.1):** every sign, shrine, door, traveller, lantern, tree and wall stands on ground over its whole width; everything that hangs has posts, a ledge, a cliff or a hall to hang from; no platform cuts through a bell; signs and gates keep clear of each other; hares and frogs never land on air; no standing pose draws the sword below the ground; a key pressed with the Windows key is not a move.
- **Side areas:** passages in and out, both hidden entrances, cracked walls (a standing wall blocks the charm), charms adding Spirit per hit, characters before and after their mini-boss, the living scenery and the map.
- **Menus:** the death screen, key rebinding (swaps, cancelling and reset), and the boss rush from start to results, with the story progress restored afterwards.

## Still to be checked by a person

**The combat upgrade:** after each stage, what to press is listed in [COMBAT_UPGRADE.md](COMBAT_UPGRADE.md), "To try by hand".

**The painted road of version 2.8: what to look at yourself** (about fifteen minutes; everything else plays as before)

1. **The title.** Let it stand for a minute. (The picture with the letter comes with New Game, which replaces your saved journey: look at it the day you begin anew. The four pictures of the ending come after Lord Kurogane.)
2. **Forest Edge.** Walk slowly, then run. Do the plants at his feet please you, or are they too many? Cut through some of them. (`EMPTY` and `APART` in `scripts/world/undergrowth.gd`)
3. **Stand still for a while** in the forest, then walk up to the deer. And the cat in the temple: stand still beside it.
4. **Is everything that can hurt still easy to see?** That is the most important question of this version: a bandit before the trees, an arrow before the temple, a red mark in the burning castle, a spike pit in the swamp. If anything gets lost, tell me the place.
5. **Snowbound Trail.** Look back at your footprints.
6. **Any guardian you know well.** Watch the guardian instead of its bar. Can you see that it is nearly beaten? Then look at your own coat.
7. **Pause > Faces of the road,** after that victory. Wait until the colours have run in. Roll the scroll to the end and back.
8. **A black mirror,** if you have found it: the road under his feet is the whole road, upside down.
9. **The big screen** you will present on, in fullscreen: are the small things still clear from the last row?

**The night parade of version 2.7: what to try yourself** (about half an hour; keyboard first, then the controller)

1. **The first night gate.** In the Whispering Grove, past the second shrine, stands a black door under a burning lantern. Read the sign and go in (E). Is it clear that something waits there?
2. **Bunbuku.** Jump his rolling kettle or parry it. When he shuts himself in, keep your blade still. How many tries? (`Health Points`, `Strings` and `Opening Seconds` in `bosses/bunbuku.tres`; the speed of his moves on `scenes/bosses/bunbuku.tscn`)
3. **Your first secret art.** Press P (R3) just before a bandit strikes: the blow rings off you. Is it clear when it helps? (All numbers: Player > StateMachine > Art)
4. **Pause > Secret arts.** Put an art on another button, then use it with W and P (up and R3).
5. **Two more that are open:** Raitarō on the Thousand Steps, Umibōzu in the Drowned Rice Fields. Can you see where the lightning will fall? Did you find out that Umibōzu's hand can be cut while it lies there?
6. **The hare Mochizuki** (behind Yukiko). Jump over his whirling mallet, then try to dash through it. Watch his shadow when he has jumped out of the picture.
7. **The map.** Small lanterns mark the gates: burning, dark, or out. Does a dark gate make clear whom it waits for?
8. **The lord of the parade,** once the other nine are beaten: three phases, and he borrows the arts of the others. Too hard, too easy?
9. **Three arts together.** Which three do you wear? If one is always the best, tell me which.
10. **An old save.** Continue your own journey: everything must still be there, and the gates of guardians you have beaten burn already.

**The harder road of version 2.6: what to try yourself** (about half an hour; keyboard first, then the controller)

1. **New Game.** Three paths are offered. Is it clear what they mean? Take the Ronin's.
2. **The first bandits.** Cut one three times in a row: he sets his feet, a gold ring flashes, and he strikes back. Is it clear what to do instead (step away, parry, Iaido Strike)? (`Patience` in `enemies/*.tres`)
3. **The red mark.** Let an iron monk or the wounded Gonta strike you once: two seals. Did you see the mark in time?
4. **Three Healing Breaths** (the small flames under the Spirit bar). Too few, too many? (`breaths` in `scripts/world/ronin_path.gd`)
5. **Gonta of the Red Fang** in the Whispering Grove. Run from him until he lets go, then beat him, and take the letter to the old woodcutter in Forest Edge.
6. **Kagemaru.** How many tries? He strings three or four attacks together before he pants, and makes a last stand near the end. Too hard or too easy: `Health Points`, `Strings` and `Opening Seconds` in `bosses/kagemaru.tres`; for everybody at once, the table in `scripts/world/ronin_path.gd`.
7. **Dance on its head.** Jump over Kagemaru and use the Falling Cut (S and J in the air), again and again. At the third strike he draws breath, a sign is painted over him, and he shouts. Can you get away in time, or dash through it? Does it feel fair? (`Shout` on the guardian's scene; `head` in `scripts/world/ronin_path.gd`)
8. **The moving things.** Swinging logs in the grove, bells and gates at the temple, lanterns over the swamp, icicles and rising air in the pass, fire in the castle. Does each one look dangerous before it is?
9. **A trial.** Look for the black gate in the Whispering Grove, and try the Falling Cut before and after it.
10. **A shrine.** Rest, press E (D-pad up) again, and travel to another shrine with the second button. Then open the journal and the map from the pause menu.
11. **Settings, in the middle of a fight that is too hard.** Change the path to Traveller: he has eight seals at once, and the next time you enter the room the guardian is weaker.
12. **An old save.** Continue your own journey: skills, seals and charms must all still be there, and the thieves are waiting.

**The combat of version 2.5** (about fifteen minutes)

1. **Training dojo or Forest Edge.** Run and press cut twice: he must not slow down, and his feet must not slide. Turn away in the middle of the second cut. Press a third time: he stamps and stands. Does the third cut feel heavy, or does it feel stuck? (`Lunge Speed`, `Recovery` in `data/katana/cut_3.tres`)
2. **A bandit, a wolf, an iron monk.** Is the push on him too much or too little? Do the light ones fly and the heavy ones stand? Cut a monk's raised guard and a wall. (`Recoil Share` on Player > CombatFeel; `Weight` in `enemies/*.tres`)
3. **Crossed blades.** Cut at the moment a bandit swings. Can you do it on purpose after a few tries? Then parry the same swing: does the parry still feel like the better answer? Cut an archer's arrow out of the air.
4. **Take a blow on purpose.** Is a stop of 0.2 s strong or annoying? Turn **Freeze on blows** off in the settings and compare. (`Hurt Stop` on Player > CombatFeel)
5. **The last cut** on a bandit from both sides, near a wall and near a ledge. Watch the body until it is gone.
6. **Omamori.** Take the Deep Well and the Long Reed in Forest Edge, rest at the shrine, press E (D-pad up) again and tie them on. Fight with the Long Reed and without it: can you feel the difference? In the Whispering Grove climb the shaft for Still Water.
7. **Kagemaru, then any later guardian.** Count his attacks: three or four, then he pants. Use one opening to cut and the next one to heal (hold S and U). Is there time? Is there too much time? (`Opening Seconds`, `Strings`, `Link Share` in `bosses/*.tres`)
8. **An old save.** Continue your own journey: skills, seals and charms must all still be there.

**Everything else**

- How the new movement and the new skills feel in the hands, on a keyboard and on a controller. The numbers are measured; the feel is a person's to judge.
- Whether eight skills in the first two areas are a joy or too much at once for a new player, and how much easier the guardians are for a good one.
- A first-time playthrough of the whole journey, side areas included, on each of the three paths. (The main road has been finished twice by hand, on the Traveller's path: in version 2.6 in 10:43 minutes, and with the combat upgrade up to stage 4 in 13:32.) The length of the other two paths and each boss's difficulty are not measured yet: they have been judged by the bot only.
- The real PS4 controller and the PS2 pad on its USB adapter (connecting, vibration, unplugging, Map your controller).
- Whether players find the thieves' readers, the trials, the Jizō, the hidden caves, the two hidden entrances and the cracked walls without help.
- Fullscreen on the presentation monitor, and other PCs and graphics cards.
- Rebinding keys and buttons on real hardware (the logic is tested; the feel is not).
- Listening to the music and sound mix with headphones.
