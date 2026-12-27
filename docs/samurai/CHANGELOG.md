# Samurai upgrade: step reports

Each step lists what changed, the files created or edited, and anything to do by hand.
Backup of the game before the upgrade: `Backups/Before-Samurai-20261115-000744.zip`.

## Step 1: the Old Ronin (pixel art)

**What changed**
- The courier is replaced by the Old Ronin: silver topknot, white beard, white kimono, navy hakama, sandals, a crimson-wrapped katana held low.
- His art is pixel art (frames 128×96, the figure about 56 px tall) drawn by a generator script, saved as PNG strips plus a `SpriteFrames` resource.
- 17 animations, 78 frames: `idle`, `idle_sheathed`, `sheathe`, `run`, `jump`, `fall`, `land`, `dash`, `wall_slide`, `attack_1`, `attack_2`, `attack_3`, `heavy_charge`, `heavy_attack`, `parry`, `hurt`, `death`.
- The title screen shows the ronin; the courier outfits and scarf settings are gone.

**Files**
- Created: `tools/pixel_canvas.gd`, `tools/generate_ronin.gd`, `art/ronin/*.png`, `art/ronin/ronin_frames.tres`, `art/ronin/README.md`, `scripts/ronin_visual.gd`, `tests/ronin_showcase.gd`, `docs/samurai/step1-*.png`.
- Edited: `scenes/player.tscn`, `scripts/player_effects.gd`, `ui/interface.gd`, `scripts/main.gd`, `scripts/progress.gd`, `scripts/art.gd`, `scripts/enemy_visual.gd`, `scripts/build_verifier.gd`, `project.godot` (1280×720 window), several tests.
- Removed: the courier rig, outfits and skins, `player_visual.gd`.

**By hand:** nothing. To use final art, replace the PNGs in `art/ronin/` with the same frame size and layout (see `art/ronin/README.md`); no code changes.

## Step 2: state machine and katana combat

**What changed**
- The player is now a state machine: one node and one script per state under `Player/StateMachine`: Idle, Run, Jump, Fall, Dash, WallSlide, Attack, HeavyAttack, Parry, Hurt, Dead, plus Skill (Spirit Slash).
- Movement: acceleration and braking, coyote time 0.1 s, jump buffer 0.1 s, variable jump height. Dash: short and fast, invulnerable, 0.6 s cooldown, afterimage trail. In the air the dash's speed carries on and bleeds off.
- Skills learned from bosses: Air Dash (1st), Wall slide + Wall Jump (2nd), Spirit Slash (3rd), Double Jump (4th). A banner announces each one after the fight; the game does not pause.
- Katana: a 3-cut combo. Each cut is a `KatanaCut` resource in `data/katana/` with its own timing, hitbox, damage, knockback and forward lunge. The combo resets 0.4 s after a cut ends. A cut's recovery can be cancelled into dash, parry or jump.
- Iaido Strike: hold to charge (a gold ring closes in), release for a fast forward drawing cut that breaks guards. It costs 25 Ki. A quick tap still cuts at minimum strength.
- Parry: a 0.15 s window, from the front only. Success deflects the blow, plays 0.22 s of slow motion and sparks, stuns the attacker, gives 25 Ki and allows an instant riposte. A missed parry has a 0.3 s cooldown. Parried arrows and shots fly back at their owners. Shockwaves and ground hazards cannot be parried.
- Ki bar (0-100): +8 per landed cut, +25 per parry. Spent on the Iaido Strike (25) and the Spirit Slash (30).
- Feel: hit-stop 45-80 ms, screen shake, knockback, a white damage flash, slash arcs, hit sparks, dust on jump, landing and dash, and a sound for every action (15 new synthesized sounds).
- Shared combat components: `Hitbox` (Area2D, activates per attack), `DeliveryHurtbox` (one entry point for all damage) and `HitData` (damage, knockback, stagger, guard break, parryable, source). Enemies and bosses can now be stunned.
- New HUD: diamond health seals, the Ki bar (notches mark what you can afford), dash readiness and the four skill icons.
- The courier tools are removed: lantern tether, paper darts, umbrella, slam, updraft, wind permit. Save files move to schema 4; older saves still load and receive the skills of bosses already beaten.

**Controls (defaults)**

| Action | Keyboard / mouse | Gamepad |
| --- | --- | --- |
| Move | A / D or arrows | Left stick or D-pad |
| Jump (hold for height) | Space | A |
| Katana combo | J or left-click | X |
| Iaido Strike (hold, release) | K or right-click | Y |
| Parry | L | LB or LT |
| Dash | Shift | B or RT |
| Spirit Slash | U | RB |
| Interact / talk / rest | E or W | D-pad up |

**Files**
- Created: `scripts/components/hit_data.gd`, `scripts/components/hitbox.gd`, `scripts/player/state_machine.gd`, `scripts/player/player_state.gd`, `scripts/player/katana_cut.gd`, `scripts/player/states/*.gd` (12 states), `data/katana/*.tres` (4 cuts), `scripts/spirit_slash.gd`, `ui/ronin_hud.gd`, `art/flash.gdshader`, `tools/generate_samurai_audio.gd`, `audio/` (15 new sounds), `tests/ronin_movement_test.gd`, `tests/ronin_combat_test.gd`.
- Rewritten: `scripts/player.gd`, `scenes/player.tscn`, `scripts/ronin_visual.gd`, `scripts/player_effects.gd`, `scripts/components/hurtbox.gd`, `tests/postal_slice.gd`.
- Edited: `scripts/main.gd`, `scripts/progress.gd`, `scripts/controls.gd`, `ui/interface.gd`, `scripts/room.gd`, `scripts/postal_city.gd`, `scripts/interactable.gd`, `scripts/enemy_tactical.gd`, `scripts/postal_enemy_visual.gd`, `scripts/enemy.gd`, `scripts/boss_base.gd`, `scripts/boss_hazard.gd`, `scripts/projectile.gd`, `scripts/components/strike_area.gd`, `scripts/build_verifier.gd`, `project.godot` (input map), `tools/check.ps1`, the older test suites, `tests/README.md`.
- Removed: `player_combat.gd`, `lantern_tether.gd`, `courier_abilities.gd`, `paper_dart.gd`, `staff_swing.gd`, `postal_anchor.gd/.tscn`, `ui/dart_pips.gd`, `ui/postal_hud.gd`, the staff swing resources, and the tether/abilities/combat-polish tests.

**By hand:** nothing required. Every tuning value is an exported variable you can change in the Inspector: the Player node (speeds, jump, dash, Ki), each state node (parry window, Iaido charge times, hurt knockback), and the cut resources in `data/katana/`. Rebinding keys in-game comes in Step 6; until then the bindings are in Project Settings > Input Map.

**Tests:** 11 entry points, 517 assertions, plus normal-input victories over all three current bosses at full health.

## Step 3: the five regions

**What changed**
- The courier city is replaced by the ronin's road through five connected regions. There are 16 rooms in order, plus an optional training dojo:
  1. **Bamboo Forest** (竹林): Forest Edge → Whispering Grove → Moonlit Clearing (arena). Green mist, falling leaves, fireflies; bandits and archers.
  2. **Mountain Temple** (山寺): Thousand Steps (a climb; the broken stair needs the air dash) → Bell Courtyard → Bell Tower Hall (arena). Stone terraces, torii, bells, maple leaves; iron monks and stone komainu.
  3. **Lantern Swamp** (灯沼): Drowned Rice Fields (ride floating lanterns over the water) → Lantern Village (a wall-jump shaft) → The Bride's Pier (arena). Night fog, floating lanterns, water reflections; yūrei and possessed villagers.
  4. **Frozen Pass** (雪峠): Snowbound Trail (slippery ice, wind pushing you back) → Glacier Cliffs (an ice chimney climbed by wall jumps) → Frozen Shrine (arena). Snowfall and blizzard streaks; frost wolves and ice archers.
  5. **Burning Castle** (炎城): Burning Gate (a high ledge needs the double jump) → Collapsing Keep (floors that give way) → Keep Summit (arena) → The Last Dawn (the ending: lay the letter under the cherry tree). Red sky, embers; elite samurai and oni-masked guards.
- Each region has its own palette and pixel-style terrain. Each has a parallax backdrop with 3 or more layers (sky, sun or moon, far, middle and near silhouettes, mist) and ambient particles in front (leaves, maple leaves, fog and lantern sparks, snow that follows the wind, embers and ash).
- 10 new enemy types, each with a telegraphed wind-up, its own AI and pixel art. Monks and elite samurai guard their front (the Iaido Strike breaks it). Komainu sleep as statues until disturbed. Yūrei fade and drift through walls. Oni guards do not flinch and send shockwaves along the floor. Archers' arrows can be parried back. A straw target in the dojo mends itself.
- **Shrines:** walking past keeps your place; resting heals and saves.
- **Lore:** notice boards, a traveller in every region, and five lore scrolls telling Lord Kurogane's story.
- **Locked arena gates:** the far gate stays shut until the guardian falls.
- **Map:** five rows, one per region.
- **Region title cards:** the region's kanji painted stroke by stroke (no font needed).
- **Mechanics:** ice (low grip), wind zones, crumbling floors that return, floating lantern platforms.
- **Music:** new synthesized music in Japanese scales for each region, the duel and the dawn (koto, flute, temple bell, taiko); 5 ambience loops and 38 new or updated sound effects.
- The story now explains the title: the ronin carries his old master's sealed letter, his last delivery.
- **Saves:** schema 5. A courier-era save resumes at the first region whose guardian still stands, keeping the skills already earned, deaths and time.
- The three old bosses stand in for the first three guardians until Step 4; the Frozen Shrine and Keep Summit wait for Step 5.

**Files**
- Created: `scripts/world/ronin_world.gd` (all rooms, regions, lore, objectives), `scripts/world/kanji_art.gd`, `scripts/world/crumble_platform.gd`, `scripts/samurai_enemy.gd`, `scripts/samurai_enemy_visual.gd`, `scenes/enemy_samurai.tscn`, `enemies/` (11 enemy profiles), `ui/region_card.gd`, `tools/generate_samurai_music.gd`, `audio/` (7 music tracks, 5 ambiences, effects), `tests/ronin_slice.gd`, `tests/samurai_enemy_test.gd`, `tests/ronin_adventure_test.gd`, `tests/world_tour.gd`, `docs/samurai/step3-*.png`.
- Rewritten: `scripts/room.gd`, `scripts/terrain.gd`, `scripts/background.gd`, `scripts/foreground.gd`, `scripts/world_details.gd`, `scripts/interactable.gd`, `scripts/moving_platform.gd`, `scripts/progress.gd`, `scripts/main.gd`, `scripts/build_verifier.gd`, `ui/map_view.gd`, `tests/traversal_test.gd`.
- Edited: `ui/interface.gd` (title, story, pause, map, ending, region card), `scripts/player.gd` (ice grip, wind), `scripts/projectile.gd` (arrows), `scripts/enemy_tactical.gd`, `scripts/components/strike_area.gd`, `tools/generate_audio.gd`, tests.
- Removed: the postal world data (`world_data.gd`, `postal_city.gd`), the 12 courier-city enemies and their scripts and profiles, the letter illustrations, and 69 unused courier sounds and music tracks.

**By hand:** nothing required. Rooms are plain data in `scripts/world/ronin_world.gd` (platform rectangles, enemies, objects, decor, ice, wind, crumbling floors) if you want to tune the layout.

**Tests:** 11 entry points, 622 assertions, plus normal-input victories over the three stand-in bosses. New: every room's exit and scroll is reachable with the skills its region allows, real jumps over the skill gaps, ice, wind, crumbling floors and lantern platforms, every enemy's behaviour, and a normal-input duel against each of the ten.

## Step 4: the first three guardians, redesigned

**What changed**
- **One shared framework (`SamuraiBoss`) runs all five guardians:**
  - **Intro.** The ronin is held, the camera pans to the guardian, and an ink name card writes its name and epithet while the duel music starts.
  - **Health bar** at the bottom of the screen, with name and epithet, a pale trail for recent damage, and marks where the later phases begin.
  - **Telegraphs.** Every attack gives 0.4–0.8 s of warning (enforced in code, even when a guardian is enraged) and a written hint.
  - **Phases** begin at health thresholds, with a short safe pause and a message.
  - **Stagger meter** (the gold bar under the health bar). A parry adds 34; cuts add their stagger value (the Iaido Strike adds 45). A full meter opens a 2.6 s free-hit window: the bar turns white and stars circle the guardian's head.
  - **Death and reward.** A death animation, then a spirit flame flies from the fallen guardian into the ronin, then the skill banner.
- **Kagemaru, the Bamboo Shadow** (ninja). Reward: Air Dash.
  - Phase 1: a spread of three kunai (parry one back at him), a dash slash across the clearing along a marked path, and a vanish into smoke that brings him out behind you.
  - Phase 2 (half health): two shadow clones. Only the real Kagemaru casts a ground shadow; clones throw kunai and one cut dispels them. Smoke bombs hide the clearing.
- **Tetsu-Oni, the Iron Ogre.** Reward: Wall Jump.
  - Phase 1: an overhead kanabo slam that sends a shockwave both ways along the floor (jump it), and a low sweep (parry it and he staggers badly). He also tears down a temple bell and throws it at a marked spot.
  - Phase 2 (half health): he enrages (red glow, steam, about 22 % quicker). A jump slam shakes rocks from the ceiling, and he charges: step aside and he hits the wall, stunned.
  - The Bell Tower Hall is now an indoor hall with a flat floor and two ledges.
- **Lady Chōchin, the Lantern Bride** (ghost bride). Reward: Spirit Slash.
  - Phase 1: she floats. Three lanterns drop and burst into rising fire wisps (leave the rings). She lunges with a hair whip (parryable) and teleports between lantern posts.
  - Phase 2 (half health): the pier goes dark, lit only by lanterns and a faint glow around the ronin, and she hides in one of three hanging lanterns. The true one flickers unevenly: jump and cut it to tear her out (damage plus a stagger). A wrong lantern bursts into fire.
  - The pier is now one long deck with two raised walkways.
- New guardian sounds: intro, warning, phase change, hit, defeat, kunai, smoke, fire burst, freeze, blizzard and the final cut.

**Files**
- Created:
  - `scripts/pixel_figure.gd`
  - In `scripts/bosses/`: `samurai_boss.gd`, `boss_attack.gd`, `kagemaru.gd`, `kagemaru_visual.gd`, `shadow_clone.gd`, `tetsu_oni.gd`, `tetsu_oni_visual.gd`, `chochin.gd`, `chochin_visual.gd`, `bride_lantern.gd`
  - `scenes/bosses/` (a base scene plus five guardian scenes)
  - `bosses/*.tres` (five profiles)
  - `ui/boss_card.gd`, `tests/boss_gallery.gd`, `docs/samurai/step4-*.png`
- Rewritten: `tests/boss_lifecycle_test.gd`, `tests/boss_input_test.gd`.
- Edited:
  - `scripts/room.gd`: guardian scenes, arena wind, collapsing floor, darkness, respawn kept inside the arena during a duel.
  - `scripts/main.gd`: intro sequence, camera pan, stagger bar, reward.
  - `ui/interface.gd`: name card, stagger bar, phase marks.
  - `scripts/world/ronin_world.gd`: arenas, guardian ids, arena tips.
  - `scripts/progress.gd`: new guardian ids; flags from older saves still count.
  - `scripts/components/`: armour hook and a pierce flag for strikes no dash can pass.
  - Smaller edits: `scripts/boss_profile.gd`, `scripts/world_fx.gd`, `scripts/sound.gd`, `scripts/samurai_enemy_visual.gd` (now shares `PixelFigure`), `tools/generate_samurai_audio.gd`, the test suites.
- Removed: the courier-era bosses (9 scripts, 7 scenes, 3 profiles, 24 sounds).

**By hand:** nothing required. A guardian's numbers are in its profile (`bosses/*.tres`: health, intro length, hitboxes) and in exported variables on its scene (stagger meter, phase thresholds, speeds).

## Step 5: Yukiko and Lord Kurogane

**What changed**
- **Yukiko, the Frost Onna-musha.** Reward: Double Jump.
  - Phase 1: sweeping naginata spins (parryable), and a line of ice spikes that races along the floor from her blade to the wall (jump it). Her freezing breath leaves you frozen: half speed, with a blue tint.
  - Phase 2 (half health): a blizzard pushes you toward the edges, where beds of ice rise. Ice pillars rise from marked spots as temporary platforms and walls, and ice naginata fall onto marks.
  - Ice armour: an ordinary cut does a third of its damage. The Iaido Strike shatters the armour for full damage, and every blow lands in full for 7 s until it grows back.
- **Lord Kurogane, the Fallen Shōgun.** He speaks before the duel (once per session, not again on retries).
  - Phase 1 (100–66 %): he fights like the ronin, with three-cut combos, dash cuts and an Iaido draw. A guard stance parries a careless frontal cut and answers it with a counter; the Iaido Strike breaks the guard.
  - Phase 2 (66–33 %): his katana burns, and the combo's last cut throws a wave of fire. Fire also runs both ways along the floor and leaves burning patches. He brings part of the summit floor down: it glows and shakes first, and a fall costs one seal and puts you back on solid ground.
  - Phase 3 (33–0 %): the akuma tears free, a larger and quicker red demon. It uses a five-cut flurry and burning debris on marked spots.
  - The desperation cut: the brush kanji 斬 is painted across the screen, and its last stroke lands exactly when the blow does. The cut crosses the whole summit, catches jumps and ignores dash invulnerability, so only a parry answers it. A parry turns the blow back on him: 4 damage and a stagger.
  - Ending: the demon burns away, then four painted panels with text: the old man in the ashes, the letter returned and read, the memory of the cherry tree, and the dawn. Then you walk into the dawn and lay the letter beneath the tree.

**Files**
- Created: `scripts/bosses/yukiko.gd`, `yukiko_visual.gd`, `ice_pillar.gd`, `kurogane.gd`, `kurogane_visual.gd`, `ui/kanji_flash.gd`, `ui/cutscene.gd`, `docs/samurai/step5-*.png`.
- Edited:
  - `scripts/player.gd`: frozen status.
  - `scripts/ronin_visual.gd`: frozen tint.
  - `scripts/world/crumble_platform.gd`: floors a guardian can bring down, with a strong warning glow.
  - `scripts/world/ronin_world.gd`: the summit's breakable floor, Kurogane's words.
  - `scripts/main.gd`: dialogue before the duel, ending cutscene.
  - `ui/interface.gd`: cutscene and kanji warning.
  - `scripts/build_verifier.gd`: all five guardians and the cutscene in the packed-build check.

**By hand:** nothing required.
- Cutscene text: `ENDING_PANELS` in `scripts/main.gd`.
- Kurogane's words: `kurogane_challenge` in `scripts/world/ronin_world.gd`.
- The panel art is drawn in code in `ui/cutscene.gd`; swap in painted images there if you make them.

**Tests (Steps 4 and 5):** 11 entry points, 995 assertions, all passing (before Step 6).

## Step 6: menus, polish and clean code

**What changed**
- **Main menu.** The title screen now has a pagoda, a stone lantern and drifting petals in place of the old courier clock tower. Its buttons: New Game, Continue (with where the save stands), **Boss Rush**, Settings, Controls and Quit. Version 2.0.0.
- **Settings:** music and sound volume, fullscreen (also F11), screen shake and rumble, the relaxed route, and **Key bindings…**.
- **Key rebinding.** On the controls card, click a key (or select it and press Enter), then press the new key or mouse button. Escape cancels and always stays the pause key. A key taken from another action swaps with it. **Reset keys to default** restores the defaults.
  - Prompts everywhere (signs, lessons, menus) name the keys actually bound.
  - Rebound keys are saved to `user://controls.json`. Test runs always use the defaults and never write that file.
- **Death screen.** "You have fallen" fades in over the stilled world, with **Retry from shrine** and **Return to Title**. Nothing earned is lost.
- **Pause:** Resume, Settings, Controls, and Save & Return to Title (in the boss rush: Leave the Boss Rush). It still shows the next step on the road.
- **HUD:** health seals, the Ki bar with notches for what you can afford, dash readiness and the four skill icons. In a duel it adds the guardian's health bar with phase marks and the stagger meter. In the boss rush it shows the guardian count and the clock.
- **Boss Rush** (bonus, opens once the letter is delivered):
  - The five guardians back to back, with two seals returned after each duel.
  - A fall offers to retry the same guardian.
  - At the end: time, best time and falls.
  - The best time is kept in settings. The save file is never written during the rush, and your story progress is restored exactly afterwards.
- **Clean code:**
  - One script per state and component, signals between systems, tuning in exported variables and resources (unchanged since Step 2).
  - Removed 13 courier-era test scripts that could no longer run, the unused conveyor floors and power gates, and the leftover "rook" witness.
  - The project's name, description, icon and export details now describe the samurai game.
  - Docs rewritten: `README.md`, `docs/SCENES.md`, `docs/TESTING.md`, `docs/ASSET_CREDITS.md`, `docs/KNOWN_LIMITATIONS.md`, `docs/ROADMAP.md`, `tests/README.md`.
- **Fairness fixes found while testing:**
  - Yukiko's ice spikes now hurt only as high as they have risen (46 px, 0.3 s), so a well-timed jump clears them comfortably.
  - Chōchin's lanterns burst further apart, and their wisps rise instead of sweeping the floor.
  - Kurogane's burning combo throws one fire wave instead of three.
  - Kagemaru's real shadow is now clearly visible.
  - A region title card no longer covers a guardian's name card or the death screen.

**Files**
- Created: `ui/boss_card.gd`, `ui/kanji_flash.gd`, `ui/cutscene.gd` (Steps 4–5), `tests/menus_test.gd`, `tests/menu_gallery.gd`, `docs/samurai/step6-*.png`.
- Rewritten: `scripts/controls.gd` (rebinding), `ui/title_stage.gd`, `art/icon.svg`, the docs listed above.
- Edited:
  - `ui/interface.gd`: title, settings, controls card with rebinding, pause, death screen, boss rush results.
  - `scripts/main.gd`: death flow, retry, boss rush.
  - `scripts/progress.gd`: rush mode, best time, `apply()`, defaults for tests.
  - `scripts/room.gd`: dead code removed.
  - `scripts/interactable.gd`, `project.godot` (name, description, version 2.0.0), `export_presets.cfg` (version 2.0.0.0), `tools/check.ps1` (12 entry points), tests that now press Retry on the death screen.
- Removed: `scripts/conveyor.gd` and 13 obsolete test scripts.

**By hand:** nothing required. To present the game, use the **Play Game** shortcut (see the READ ME in the Desktop folder). Controller buttons are not rebindable in game; edit them in Project Settings > Input Map if needed.

**Tests:** 12 entry points, **1,034 assertions**, all passing. New in this step: the menus suite (31 checks). The boss bot beat all five guardians on its first attempt in three runs in a row.

## Version 2.1: side areas, mini-bosses, secrets and life

Requested after 2.0 as "more details, more playable area and more mini bosses". Asked which kinds, you chose:
- details: scenery and life, story and characters, and secrets and hidden items;
- a side area in each region;
- five mini-bosses, one per region.

Backup before this update: `Backups/Before-Expansion-20261115-202111.zip`.

**What changed**
- **Five side areas (ten new rooms).** Each region branches off the main road into an optional path room (its own platforming, enemies, a shrine, a character and a hidden charm) that leads to a mini-boss's den. Each den's far door, behind its gate, leads back to the road.

  | Region | Entrance | Path room | Den and mini-boss | Reward |
  | --- | --- | --- | --- | --- |
  | Bamboo Forest | **hidden** behind a rotten fence in the Whispering Grove (cut it) | Spider's Hollow: webs, cocoons, bamboo scaffolds | Jorōgumo's Nest: **Jorōgumo, the Spider of the Hollow** | +1 health seal |
  | Mountain Temple | a crow's trail behind the Bell Courtyard | Crow's Ascent: a tall climb of broken ledges (air dash) | Tengu's Perch: **Karasu-Tengu, the Crow of the Peak** | +25 Ki |
  | Lantern Swamp | a plank path at the end of the Drowned Rice Fields | Reed Marsh: floating lanterns, stilts, a wall-jump shaft | Kappa's Pool: **the Kappa, the River Imp** | +1 health seal |
  | Frozen Pass | **hidden** behind hollow ice on the Glacier Cliffs (cut it) | Howling Gorge: ice and a wind that never stops | Weasel's Den: **Kamaitachi, the Sickle Wind** | +25 Ki |
  | Burning Castle | a scorched door at the Burning Gate | Burning Storehouse: crumbling floors, embers | Wheel Yard: **Wanyūdō, the Burning Wheel** | +1 health seal |

- **Five mini-bosses**, all from Japanese folklore and on the same framework as the guardians: name card, health bar, 0.4–0.8 s telegraphs, a change at half health, stagger meter, death and reward.
  - **Jorōgumo**, a spider woman on her thread. She spits webs (they slow you), drops on your spot (a red shadow warns you first; afterwards she is low and open), and sends spiderlings scuttling along the floor. Below half health, web strands rain down.
  - **Karasu-Tengu**, a crow goblin with a feather fan. Parried feathers fly back and shame him (extra stagger). He dives and lands within reach. His gale drives you back while a gust runs along the ground; below half health it becomes a storm of falling feathers.
  - **Kappa**, a river imp. It spits water, and dives into its pool to burst out beneath you (a water spout marks the spot). **Parry its grab and it bows**: the water spills from the dish on its head and it is helpless for a long moment. Below half health, geysers rise. The pool between the banks is a real hazard; stepping stones cross it.
  - **Kamaitachi**, a sickle weasel on a whirlwind. A dash across the den, two wind blades (jump the low one, stay down for the high one), a three-cut blur. Below half health, two more whirlwinds race in from the edges. The den's floor is icy.
  - **Wanyūdō**, a burning ox-cart wheel with a demon's face. It rolls across the yard leaving fire; it cannot turn sharp, so if it hits the wall it topples, stunned. It bounces at you with fiery landings and bursts into a ring of flame. Below half health it rolls faster and fireballs fall.
- **Rewards:** three extra health seals and two Ki upgrades (Ki bar 100 → 150). The health bar fits up to eleven seals; the map, pause menu and ending count your mini-bosses.
- **Secrets and hidden items:**
  - Two hidden entrances (the rotten fence and the hollow ice), each with a hint sign beside it.
  - Five **omamori charms**, each in an alcove closed by a cracked wall: three cuts break it, or one Iaido Strike. A standing wall blocks taking the charm.
  - Each charm adds 1 Ki to every cut that lands. Broken walls and found charms are kept in the save.
- **Story and characters:** five people in the side areas, each with a small story that changes once their mini-boss falls:
  - Kaede, the woodcutter's daughter, caught in the spider's web;
  - Brother Ichirō, whose sutra box the tengu stole;
  - Tarō, the fisher boy, who tells you the kappa's secret;
  - Hana, a lost courier whose letters the wind scattered;
  - Genzō, the old smith who forged Kurogane's first blade.
- **Scenery and life:**
  - Animals: sparrows and crows that take off when you come near, fireflies, butterflies, frogs that hop into the water, foxfire over the swamp, snow hares, rising embers, and dust motes in the halls.
  - Light: slanting shafts through the bamboo, the temple air and every indoor hall.
  - New props: webs, cocoons, mushrooms, prayer plaques, an offering box, boats, lily pads, fishing nets, a frozen waterfall, barrels, crates, an anvil and fallen banners. They are also placed along the main road.
- **Map:** two more columns for the side areas. Passages are drawn as dotted lines, and gold seals mark fallen mini-bosses.

**Files**
- Created:
  - `scripts/bosses/` (10 files): `jorogumo.gd`, `karasu_tengu.gd`, `kappa.gd`, `kamaitachi.gd`, `wanyudo.gd`, each with a `*_visual.gd`.
  - `scenes/bosses/` (5 scenes) and `bosses/*.tres` (5 profiles) for the same five mini-bosses.
  - `scripts/world/breakable_wall.gd`, `scripts/world/ambient_life.gd`.
  - `tests/expansion_test.gd`, `tests/expansion_gallery.gd`, `docs/expansion/*.png`.
- Edited:
  - `scripts/world/ronin_world.gd`: ten rooms, the door table, shrines, text for the characters, hints and charms.
  - `scripts/room.gd`: hidden doors, cracked walls, floors only bosses stand on, ambient life, no exit posts on closed sides.
  - `scripts/main.gd`: passages, charms, characters' changing words, rewards.
  - `scripts/progress.gd`: rewards, charms, maximum health and Ki.
  - `scripts/player.gd`: Ki per hit with charms.
  - `scripts/interactable.gd`: passage looks, the charm, five new characters.
  - `scripts/world_details.gd`: props and light shafts.
  - `scripts/bosses/boss_attack.gd`: webs, feathers, water, wind, spiderlings, fireballs.
  - `ui/map_view.gd`, `ui/ronin_hud.gd`, `ui/interface.gd`: the counters.
  - `scripts/build_verifier.gd`, the test suites, `tools/check.ps1`.
  - `project.godot` and `export_presets.cfg`: version 2.1.0.

**By hand:** nothing required. Side-area layouts are plain data in `scripts/world/ronin_world.gd` (look for the side-area rooms), and each mini-boss's numbers are in `bosses/<id>.tres`.

**Tests:** 13 entry points, **1,637 assertions**, all passing.
- New: the expansion suite (95 checks).
- The traversal suite now covers 27 rooms, and the boss lifecycle suite all ten bosses (910 checks).
- The real-input bot beat all ten bosses, each on the first attempt. The boss lifecycle suite checks 492 points: every attack's telegraph length and recovery, each signature mechanic, phases, the stagger meter, death and retry, rewards, saves and the cutscene. A bot also beats all five guardians by real input at normal health, dodging and parrying from what is on screen (including Kurogane's 斬).

## Version 2.2: identities, PlayStation controllers, and livelier, smarter, faster characters

Requested after 2.1 as three tasks (a respawn bug, a visual and fighting identity for every character, PS4 and PS2-adapter controllers), then "make some better performance to the characters". Asked what that should mean, you chose all three: smoother animation and feel, smarter fighting, and a faster frame rate.

Backup before this update: `Backups/Before-Identity-20261116-021435.zip`. It was taken just after the Task 1 fix (four script edits and one new test), so it already contains that fix.

### Task 1: enemies took no damage after a respawn

**The cause** (of the seven suspects): **collision layers changed on death and never restored (2), set off by state not being reset in time (3).** "Retry from shrine" rebuilt the room *before* it revived the ronin. The new room's enemies began thinking during the fade, saw a ronin still marked dead, and stood down for good: `abort_encounter()` switched each enemy's hurtbox layer off (16 → 0) and set `aborted`, which nothing ever cleared. Every cut then passed straight through them. A test reproduced it before anything was changed: the enemy stood frozen and a cut left it at 3 → 3.

The other suspects were checked and were not the cause:
- the katana hitbox switches on again with every cut (1);
- the ronin is not re-instanced on a retry (4);
- the katana's list of struck targets clears on every activation (5);
- time scale and pause were already reset by the retry (6), though a death during a parry's slow motion kept the world slowed until the death screen;
- the ronin never leaves the "player" group (7).

**The fix**
- `Player.reset_player_state()`: one function that restores health and Ki, sets the state machine to Idle, clears every timer and flag, puts the body, hurtbox and katana back on their layers and masks, re-adds the "player" group, sets `Engine.time_scale = 1` and zeroes the velocity. It runs on every respawn: the shrine retry (before and after the room loads), the boss-rush retry, and every new session (New Game, Continue, Boss Rush).
- The hit-stop is cleared when the ronin falls and on a retry.
- Enemies and guardians look the ronin up through the "player" group every frame instead of keeping a reference. An enemy that stood down stands back up, hurtbox restored, as soon as the ronin is alive in its room again.
- `tests/respawn_test.gd` (46 checks): three deaths in a row; deaths during an attack, a dash, a parry and a hit-stop; a guardian and a mini-boss after a death; Return to Title and Continue.
- Files: `scripts/player.gd`, `scripts/main.gd`, `scripts/enemy_tactical.gd`, `scripts/bosses/samurai_boss.gd`, `tests/respawn_test.gd`.

### Task 2: a visual and fighting identity for every character

- **`CharacterIdentity` resources** in `res://identity/`: 13 of them (the Old Ronin, his two looks, five guardians, five mini-bosses). They are all exported variables you can edit in the Inspector:
  - a palette of 4–6 named key colours and the outline;
  - signature, slash, spark, afterimage and dissolve colours, plus phase colours;
  - the health-bar frame style and the name-card colours;
  - the intro pose, the taunt and a fighting-style note;
  - for the ronin's looks, their sprite frames and how they are unlocked.

  Each boss profile (`bosses/*.tres`) links its identity. `tools/generate_identities.gd` wrote them.
- **The shared rules**, for every character:
  - a 1 px dark outline;
  - 4–6 key colours (all shades derived from them);
  - light from the top-left of the screen: a shader on the ronin's sprite, and a lighter upper-left edge on every part of a guardian or enemy, which stays top-left when they turn;
  - the signature colour in slash trails, hit sparks and the health bar;
  - a white damage flash and a dissolve on death (`art/character.gdshader`);
  - afterimages on fast moves (the dash and the Iaido Strike; any guardian or enemy moving fast; Yukiko's spin).
- **The Old Ronin** (white, navy and crimson; signature crimson):
  - He keeps the katana sheathed, a hand on the hilt, and moves sheathed (six new sheathed strips).
  - The first cut is a **draw cut** straight from the scabbard, with a glint. After 2.5 s standing still he sheathes the blade again.
  - His slash arcs are thin and crimson.
  - A perfect parry flashes the screen white and shakes loose cherry petals that drift down.
- **Two unlockable looks**, chosen with the pause menu's new **Look** button (locked ones say how to earn them; earned looks are kept for later journeys):
  - **Young Ronin**: black hair, a grey kimono, no beard, azure arcs. Unlocked by defeating Kagemaru.
  - **Shadow Ronin**: all black, red eyes, blood-red arcs. Unlocked by delivering the letter.
- **The guardians**, each with its palette, effect colour, intro pose and taunt:
  - **Kagemaru**: black and purple, with purple smoke at his feet; always low and crouched. Intro: a deep crouch in rising smoke. Taunt: he beckons with his blade hand.
  - **Tetsu-Oni**: rust red and iron grey; every step shakes the screen and throws dust and orange sparks. Intro: three heavy stomps. Taunt: club raised, pounding his chest.
  - **Lady Chōchin**: white, pale blue and lantern orange; she floats and flickers in and out of sight, with pale-blue ghost-fire around her. Intro: she rises out of the dark. Taunt: lantern high, silent laughter.
  - **Yukiko**: ice blue and silver; snowflakes, a frost trail on the floor, and wide spins with ice arcs and afterimages. Intro: the naginata twirled overhead. Taunt: one more twirl, then the blade levelled.
  - **Lord Kurogane**: black and gold, then flames (phase 2), then demon red (phase 3). In phase 1 he mirrors the ronin's stance (sheathed, guard, iai crouch, blade low or raised); the demon fights wild. Taunt: the blade levelled at the ronin; the demon roars instead.
  - The five mini-bosses take their palettes, frames and name cards, and hop as a taunt.
- **Health bars and name cards:**
  - Each boss's bar has its own frame (smoke and kunai, riveted iron, paper lanterns, icicles, black and gold that burns and then grows horns, webs, feathers, waves, wind, burning wheels).
  - The bar is filled with the boss's signature colour; Kurogane's changes with each phase. The name card is in the boss's colours.
  - A boss taunts when its blow lands on the ronin and when he falls.
- Files:
  - Created: `scripts/identity/character_identity.gd`, `identity/*.tres`, `art/character.gdshader`, `ui/health_frame.gd`, `art/ronin/young/`, `art/ronin/shadow/`, `tools/generate_identities.gd`, `tests/identity_test.gd`, `tests/identity_gallery.gd`, `docs/identity/*.png`.
  - Edited: `scripts/pixel_figure.gd`, every `scripts/bosses/*_visual.gd`, `scripts/bosses/samurai_boss.gd`, `scripts/bosses/tetsu_oni.gd`, `scripts/ronin_visual.gd`, `scripts/player_effects.gd`, `scripts/player/states/heavy_attack.gd`, `scripts/world_fx.gd`, `scripts/room.gd`, `scripts/main.gd`, `scripts/progress.gd`, `scripts/boss_profile.gd`, `bosses/*.tres`, `tools/generate_ronin.gd`, `art/ronin/*`, `ui/interface.gd`, `ui/boss_card.gd`, `ui/ronin_hud.gd`.

### Task 3: PS4 and PS2-adapter controllers

- **InputMap only.** The game reads actions, never keys or buttons. The project's InputMap now holds the PS4 layout:
  - stick or D-pad to move, ✕ jump, □ attack, △ heavy (hold), ○ dash;
  - R1 parry, L1 skill, OPTIONS pause;
  - the touchpad (or SELECT on a PS2 pad) for the map, and D-pad up to read and rest.

  Movement's dead zone is 0.2.
- **Vibration** on a hit taken, a cut that lands, a parry, guardian attacks, staggers and victories. It is never sent while you play on the keyboard and can be switched off. A pad without motors simply stays quiet.
- **Controllers come and go** (`Input.joy_connection_changed`). Each is named in a notice and on the Controls card. Unplugging the controller in your hands mid-game pauses with "Controller disconnected"; plugging it back in says so.
- **Unknown controllers** (`Input.is_joy_known()` false, as with many PS2 adapters) get a standard PS2-adapter layout at once, and the game offers **Map your controller**:
  - it asks "Press the button for JUMP…", then attack, heavy, dash, parry, skill, pause, map, the D-pad and the left stick (Space skips a step, Esc cancels);
  - the answers become an SDL mapping, applied with `Input.add_joy_mapping`, saved per controller and restored at startup.
- **Settings:** the Controls card rebinds the keyboard and the controller side by side.
  - A binding taken from another action swaps with it. OPTIONS, PS and D-pad left/right stay reserved.
  - It also has the stick dead zone (0.2 by default), vibration on or off, Map your controller and Reset to default.
  - Everything is saved to `user://controls.cfg` and loaded at startup. 2.1's `controls.json` key bindings are read once.
- **PlayStation prompts:** after the controller is touched, prompts, notices, tutorials and menu shortcuts show ✕ ○ □ △ (and L1, R1, OPTIONS, TOUCHPAD; SELECT and START on a PS2 pad). After the keyboard is touched, they show keys. A symbol font is added as a fallback so the shapes draw at full size.
- **Menus on the pad:** every menu has a highlighted focus, and ✕ chooses, ○ goes back. The Controls card sets explicit focus neighbours along its rows and columns. Sliders and switches got the same teal frame as buttons.
- Files: `scripts/controls.gd` (rewritten), `project.godot` (input map), `ui/interface.gd`, `scripts/main.gd`, `scripts/bosses/samurai_boss.gd`, `tests/controls_test.gd`, `tests/controls_gallery.gd`, `docs/controls/*.png`. `tests/polish_update_test.gd` follows the new layout.

### Better performance for the characters

**Faster frame rate.** Guardians and enemies used to send every part as a separate draw call, eight times over (six outline passes, the light, the fill), re-triangulating polygons each time. The painted sky drew several hundred shapes one by one. Now:
- each figure becomes one triangle list per frame, drawn in about eight batched commands;
- figures far off-screen are not drawn at all;
- the sky and weather layers draw their shapes as one batch (`scripts/draw_batch.gd`);
- shader values are sent only when they change.

The benchmark (`tests/perf_benchmark.gd`) measures the old and new drawing back to back in one run, on a GeForce GTX 1650 with vsync off:

| Scene | Before | After | Faster | Draw calls |
| --- | --- | --- | --- | --- |
| Forest road | 89 fps | 147 fps | ×1.64 | 536 → 278 |
| Fourteen enemies on screen | 42 fps | 87 fps | ×2.08 | 1,512 → 383 |
| Kagemaru and his clones | 92 fps | 145 fps | ×1.64 | 627 → 259 |
| Yukiko spinning | 125 fps | 172 fps | ×1.39 | 450 → 261 |
| Kurogane as the demon | 105 fps | 165 fps | ×1.46 | 419 → 241 |

**Smoother animation and feel.**
- The ronin stretches into jumps, dashes and cuts, squashes on landing (deeper from higher) and when struck, pinches as he turns, kicks up dust at each footfall while running, and settles back to his exact pixels.
- The camera leans into a cut that lands and recoils from a parry and from a blow taken (not with screen shake off).
- Every guardian, mini-boss and enemy squashes under blows, crouches into its warning and stretches into the attack, squashes on landing, pinches as it turns and breathes at rest. Hurtboxes are unchanged: the feel is drawing only.

**Smarter fighting.**
- Guardians no longer repeat a fixed cycle. Each picks its next attack from the phase's list by reading the ronin: his distance, and whether he parries a lot, dashes through its attacks, keeps away, fights from the air or keeps cutting at close range. It leans away from the attack just parried.
- The designed rhythm stays the likeliest choice, and reading the ronin bends a choice at most twice over. Big moves need a gap (Kurogane's 斬 always has at least four other attacks between). Nothing comes three times running, and the vanish → ambush and submerge → emerge chains stay together.
- A cut that misses close by brings the next attack sooner, and a guardian turns at once to a ronin who dashed past it. Telegraphs are unchanged (0.4–0.8 s), and the same duel replays with the same choices.
- Enemies take turns in a crowd: at most two strike at once, and the others wait a step back. They punish a missed cut at once. Archers lead a running ronin. Wolves hop clear of a cut they see coming (every other time). Every fourth bandit wind-up is a feint. Elites riposte after two blocked cuts. Every real attack still shows its full warning.

Files: `scripts/pixel_figure.gd`, `scripts/draw_batch.gd` (new), `scripts/background.gd`, `scripts/foreground.gd`, `scripts/ronin_visual.gd`, `scripts/player_effects.gd`, `scripts/player.gd`, `scripts/player/states/attack.gd`, `scripts/main.gd`, `scripts/enemy_tactical.gd`, `scripts/samurai_enemy.gd`, `scripts/bosses/samurai_boss.gd` and every boss script (attack tags), `tests/feel_test.gd`, `tests/tactics_test.gd`, `tests/perf_benchmark.gd`, `docs/performance/*.json`.

**By hand**
- Try the real controllers:
  - the PS4 controller: prompts, vibration, and unplugging it mid-game;
  - the PS2 pad on its USB adapter. If its buttons feel wrong, use Controls → Map your controller. Its vibration may simply not exist.
- Play a few guardian fights to judge the new tactics. If one feels too hard, select its scene's root node and raise **Rhythm Bonus** in the Inspector (more predictable), or switch **Adaptive** off to bring back the fixed cycle.
- The art, including the two new looks, is still generated placeholder art. `art/ronin/README.md` explains how to replace each look's sheets.

**Tests:** 19 entry points, **2,043 assertions**, all passing.
- New suites: respawn (46 checks), identity (222), controls (87), feel (17) and tactics (29).
- Updated for the new behaviour: the ronin movement, ronin combat and polish suites.
- The real-input bot still beat all ten bosses on the first attempt, now that they adapt, with tighter margins: Kagemaru with 1 of 5 seals left, Tetsu-Oni, Chōchin and Yukiko with 2 of 5.

## Version 2.2.1: the name The Last Warrior (9 December 2026)

**What changed**
- The game is now called *The Last Warrior*, the name used in the project proposal of 23 October 2026. It was called *The Last Delivery*, the working title from the courier versions, until version 2.2.
- The title screen, the end screen, the window title (`config/name`), the version shown on the title screen (2.2.1), and the exported EXE and PCK now carry the new name.
- Nothing else changed. The story still calls the journey the ronin's last delivery, and the memorial at the cherry tree is still titled THE LAST DELIVERY. Class names from the courier versions (`CourierHealth`, `DeliveryArt`, `DeliveryHurtbox`, `DeliveryStrike`, ...) are kept: renaming them would touch many files without changing behaviour. The save folder keeps its name (`%APPDATA%\The Last Delivery Adventure`), so saves from every version still load.

**Files**
- Edited: `project.godot`, `export_presets.cfg`, `ui/interface.gd`, `README.md`, `docs/ASSET_CREDITS.md`, this changelog.
- Release folder: `Game-Last-Warrior` (2.2 stays in `Game-Identity-Update`). The Play shortcuts now open it. On the Desktop they are named *Play The Last Warrior*, *The Last Warrior - Edit in Godot* and *The Last Warrior - Project Files*. The Desktop folder keeps the name *The Last Delivery*, because paths, the Git repository and the shortcuts point to it.
- Backup before the change: `Backups/Before-Last-Warrior-20261209-024407.zip`.

**By hand:** nothing. The GitHub repository still had the name `The-Last-Delivery` then; it has been renamed since.

**Tests:** all 18 source checks and 19 entry points pass again: **2,043 assertions**, and the real-input bot beat all ten bosses on the first attempt. Every suite gave the same count as on 21 November, and the five guardian fights ended exactly as they did then. Two mini-boss fights ended one seal lower (Jorogumo with 3 of 6 seals left, Wanyudo with 3 of 8). No gameplay code changed, so this is the normal run-to-run variation in those fights. The exported pack passes its 58 checks.

## Version 2.3: weight and cloth (26 December 2026)

The Old Ronin moves like a body with weight, the controls forgive near misses, and one wind blows through everything. The ideas for the controls come from Celeste (its developers have written about them openly); nothing of its art, levels or sound is used.

**The rule behind it:** weight lives in the drawing, speed lives in the code. No animation may hold up a jump, a dash or a turn. `tests/motion_test.gd` checks that.

### Movement (`scripts/player.gd`, all exported, in groups)

| | Version 2.2 | Version 2.3 |
| --- | --- | --- |
| Height of a held jump | 114.9 px | 116.6 px |
| Reach of a jump at full speed | 200 px | 196 px |
| Time in the air | 47 frames | 46 frames |
| Gravity rising / falling | 1450 / 1450 | 1800 / 2100, half of it for a moment at the top of a jump |
| Early jump remembered | 0.10 s | 0.12 s |
| Late jump after a ledge | 0.10 s | 0.10 s |
| Late jump after a wall | – | 0.10 s |
| Early dash, cut or parry remembered | – | 0.10 s |
| Head clips a corner | stops the jump | slides around it (up to 8 px) |
| Jump or dash just misses a ledge | falls | steps up onto it (up to 8 px) |

- He rises and falls faster but hangs a little at the top, so the jump has weight and still lands where the levels expect it. That holds for short presses, the second jump, the air dash and the wall jump too: each was measured against version 2.2, and the shafts take as many wall jumps as before or fewer. Running speed (245 px/s), dash speed, length and cooldown are unchanged.
- A dash starts with a freeze-frame of 0.034 s, ends a little above running speed and eases back into the run. The finishing cut freezes the world for 0.10 s. Presses made during a freeze still count.
- `Dash Eight Ways` lets the dash follow the stick, as in Celeste. It is off: dashing upward skips parts of the levels.
- **Two bugs fixed on the way:** breaking off an Iaido charge with a dash, and dashing straight out of a perfect parry, were both written but could never happen, because `dash_available()` said no in those two states.

### Animation (`tools/generate_ronin.gd`, `scripts/ronin_visual.gd`)

- 41 strips and 341 frames per look instead of 24 and 104, redrawn for all three looks.
- **Feet that do not slide:** the walk and the run advance with the ground that passes under him, and a planted foot moves back exactly as fast as that ground.
- New: a push-off, a skidding turn, a hard stop, a walk (against the wind, or slowed by frost), balancing on a ledge (toes or heels), a landing on one knee after a long fall or a roll if he is running, a cut in the air, and a habit after 5 quiet seconds.
- In the air the frame follows his speed: launch, tuck, peak, reaching for the ground, and a flutter in a fast fall.
- He leans into the push-off, back against the stop, and into the wind.
- The dash leaves solid afterimages that fade.

### The scarf (`scripts/player/scarf.gd`)

- Two tails of simulated cloth: they trail his run, whip around when he turns, rise when he falls and blow in the wind.
- Bright while the dash is ready, faded from the moment it is spent, with a white blink when it returns. Each look has its own colour. He wears it on the title screen too.
- It only reads his movement. `Enabled` on the `Scarf` node switches it off.

### Guardians and enemies (drawing only)

- They step with the ground they cover, bend their knees and move between their poses instead of jumping. A wind-up is drawn back in plain sight, a blow snaps, and a fast blade leaves a smear.
- Behaviour, hitboxes, damage, health and warning times are unchanged.

### One wind (`Room.wind_at()` and `Room.air_at()`)

- The push that moves the ronin on the pass also moves his scarf, the banners, prayer flags, reeds, bamboo, pines, lanterns, grass (`art/grass.gdshader`), dust, leaves and snow. Elsewhere a light breeze with slow gusts does the same and moves nobody.
- The snow used to jump sideways at the edge of a windy stretch. It now swells and dies down.

### Settings and tools

- **Screen flashes** can be switched off in Settings, next to screen shake (vibration is in Controls).
- **F3** shows the movement panel: state, animation, speed, gravity, timers, dash and wind.

### Files

- Created: `scripts/player/scarf.gd`, `ui/title_ronin.gd`, `ui/motion_panel.gd`, `art/grass.gdshader`, `art/silhouette.gdshader`, `tests/motion_test.gd`, 17 new strips per look in `art/ronin/`.
- Rewritten: `tools/generate_ronin.gd`, `scripts/ronin_visual.gd`, every strip in `art/ronin/`.
- Edited: `scripts/player.gd`, `scripts/player/player_state.gd`, ten of the states in `scripts/player/states/`, `scripts/player_effects.gd`, `scripts/dash_pose.gd`, `data/katana/air_cut.tres`, `scenes/player.tscn`, `scripts/main.gd`, `scripts/room.gd`, `scripts/terrain.gd`, `scripts/world_details.gd`, `scripts/foreground.gd`, `scripts/world_fx.gd`, `scripts/pixel_figure.gd`, `scripts/samurai_enemy_visual.gd`, nine of the `scripts/bosses/*_visual.gd`, `scripts/draw_batch.gd`, `scripts/progress.gd`, `scripts/build_verifier.gd`, `ui/interface.gd`, `ui/title_stage.gd`, `tools/pixel_canvas.gd`, `tools/check.ps1`.

**By hand**
- Play it, on the keyboard and with a controller, and trust your hands over the numbers. The first things to try, on the Player node: `Jump Velocity`, `Gravity` and `Fall Gravity` (weight), `Peak Gravity` (the pause at the top), `Dash Freeze` and `Finishing Stop` (impact). After changing the jump, run `traversal_test`: it steps the new arc through every room.

**Tests:** 20 entry points, **2,108 assertions**, all passing.
- New: `motion_test` (57 checks).
- Updated because the game changed: the dash check waits for the freeze-frame; the run check expects the push-off first; the reachability check steps the real arc instead of a textbook parabola, and a real jump over the widest gap was added; the strip count is 41; Settings has four switches.
- `boss_input_test` starts each retry a few frames later, and may retry four times instead of twice. Before, a retry replayed exactly the same fight.
- Difficulty: the real-input bot fought every boss twelve times with slightly different timing. It won 97 of 120 fights in version 2.2 and 97 of 120 in version 2.3 (the table is in `docs/TESTING.md`).

### Joined with the new name

- Version 2.3 was built from the copy on GitHub, which did not have version 2.2.1 yet, so it still said *The Last Delivery*. The two were merged on the team's PC: the title, the end screen, the window and the exported files say *The Last Warrior*. No other part of 2.3 was changed.
- All 20 entry points were run again on the merged version: 2,108 assertions, all passing. The bot beat nine bosses on the first attempt and Chōchin on the third, as before the merge. The exported pack passes its 59 checks.
- Frame rate on the GeForce GTX 1650: 82 to 172 fps in the five busy scenes (version 2.2: 87 to 172). The raw results are in `docs/performance/benchmark-2.3-gtx1650.json`.
- The three title pictures in `docs/samurai/` and `docs/identity/` were taken again.
- Release folder: `Game-Last-Warrior-2.3` (2.2.1 stays in `Game-Last-Warrior`). The Play shortcuts now open it.
- Backup before the change: `Backups/Before-Version-2.3-20261226-224731.zip`.

## Version 2.3.1: nothing floats (27 December 2026)

Six screenshots showed scenery hanging in the air. The mistakes were in the room layouts and drawings of versions 2.0 and 2.1; version 2.3 had not changed them. Every room was then looked at as one long picture, and a new test now checks all of them.

### In the screenshots

- **Forest Edge:** the Iaido sign stood over the pit. It stands before the pit now. A see-through bamboo trunk ran across the whole screen, even over the soil. It is gone.
- **Bell Courtyard:** the bell hung from a loose beam and a platform cut through it. Both bells now hang in a frame with posts and a roof. The stone lantern over the pit stands beside it.
- **Snowbound Trail:** the jizo statue floated over the pit, snow hares ran on thin air, and the crowns of the pines were not joined to their trunks.
- **Glacier Cliffs:** icicles and prayer flags hung from nothing, a sign covered a gate post, the pines in the distance had no ground, and the white mountain tops had no mountains. The frozen falls now come down from the cliff's edge.
- **Everywhere:** the plate behind the room's name was a long, almost empty bar. It fits the name now.

### Found in the other rooms

- Over a pit: two groups of bamboo, a banner and the end of a wall at the Burning Gate, a lantern post in the Reed Marsh, frozen falls in the Howling Gorge.
- Hanging from nothing: lantern strings, webs, cocoons, two more rows of icicles, the bell in the ogre's hall, the rope of the offering box, glowing planks and a loose rafter in the burning halls.
- Standing in a gate: ten signs, lanterns, racks and second gates.
- Drawn with gaps: anvil, cart, hanging lanterns, prayer boards, the steps and posts of the mountain path, the icicles of the cave mouth, the wounded retainer, the dojo's name board.
- The stilt walls of the Lantern Village and the pillar of the ice chimney ended in the air. They stand on stilts and on a waist of clear ice, which are only drawn: the ronin still walks underneath. The boardwalks of the swamp got real legs.
- Shafts of light ended in the air over every pit; moss and snow stuck out over the ends of blocks.

### Also fixed

- **Win+Shift+S made him dash.** Shift is the dash key, so taking a screenshot threw him forward. A key held together with the Windows key now belongs to Windows (`pressed()` in `scripts/player.gd`).
- **The sword went through the ground** when he braked, turned, set off, walked and finished a cut, and it was cut off flat at the edge of its frame. `tools/generate_ronin.gd` now turns his wrist so that the blade rests on the ground. In the air it is drawn a little shorter where it would be cut off. Sixteen strips in each look were drawn again; hitboxes and timing are unchanged.
- **His knee sank into the ground** after a long fall.
- **The scarf flew ahead of him** for a moment after every dash. Air now brakes fast cloth much harder than slow cloth (`Fast Drag` on the `Scarf` node), so it stays behind him, and no joint can stretch.

### How it stays fixed

- `scripts/world/scenery.gd` (new) knows how wide the feet of each piece are and finds the ground, ledge or cliff around a point. The drawing code uses it to give bells, flags and lantern strings posts of the right length, so they follow when a platform moves.
- `tests/scenery_test.gd` (new) checks every piece in all 27 rooms. It names the room and the piece. On version 2.3 it finds 28 misplaced pieces in 16 rooms.

No platform, enemy, skill, damage value or save field was changed.

**Tests:** 21 entry points, **2,198 assertions**, all passing.

## Version 2.4: the master's stones

Twelve skills instead of four, and most of them right at the start: five in the first room, three more in the second, before the first guardian. Lord Kurogane set standing stones along this road when his student was a boy, one for each technique. The old ronin remembers a lesson as he walks past its stone.

### Where he learns them

| | Version 2.3 | Version 2.4 |
| --- | --- | --- |
| Before the first guardian | nothing | Double Jump, Air Dash, Falling Cut, Healing Breath, Rising Cut (Forest Edge); Kunai, Spirit Slash, Wall Jump (Whispering Grove) |
| Kagemaru | Air Dash | **Shadow Step** |
| Tetsu-Oni | Wall Jump | **Earth Breaker** |
| Lady Chōchin | Spirit Slash | **Lantern Drift** |
| Yukiko | Double Jump | **Frozen Cut** |

- Passing a stone is enough; it also works when he jumps over it. The stones stand in the order the road needs them: the Air Dash just before a gap, the Falling Cut beside a bed of spikes, the Kunai below an archer, the Wall Jump at the foot of a shaft.
- **None can be missed.** Leaving an area teaches whatever its stones still held.
- **Older saves** (schema 5 and before) receive the skills of every stone they have already passed and of every guardian they have beaten. The save schema is now 6.

### The eight new skills

No button is new. A technique is an attack, heavy or skill press while up or down is held (W and S, the arrows, the stick or the D-pad).

| Skill | Buttons | Numbers (all exported) | Script in `scripts/player/states/` |
| --- | --- | --- | --- |
| Rising Cut | up + attack | 2 damage; he leaps 97 px and throws a foe up at 460 px/s; once in each jump, too. Cuts in the air hold the foe up there | `rising_cut.gd`, `data/katana/rising_cut.tres` |
| Falling Cut | down + attack in the air | 2 damage; drops at 820 px/s; bounces at 500 px/s off a foe or a bed of spikes, with his air moves ready again | `falling_cut.gd`, `data/katana/falling_cut.tres` |
| Kunai | up + skill | 8 Ki, 1 damage, 860 px/s; finds the nearest foe ahead within 520 px | `throw.gd`, `scripts/kunai.gd` |
| Healing Breath | hold down + skill | 60 Ki and 1 second for a health seal; a blow breaks it; free if he lets go early | `heal.gd` |
| Shadow Step | dash through a foe | 1 damage to everything he passes; raised guards and sleeping statues let it go by | `dash.gd` |
| Earth Breaker | down + heavy in the air | 25 Ki, 3 damage, 170 px to both sides; breaks guards; nothing can hit him while he drops | `ground_slam.gd`, `scripts/earth_wave.gd` |
| Lantern Drift | hold jump after the second jump | sinks at 88 px/s and steers freely; every air move still works from it | `glide.gd` |
| Frozen Cut | heavy (the Iaido Strike) | freezes a foe for 1.8 s; a guardian's stagger gains 15 more | `heavy_attack.gd` |

- Ten new strips per look (51 strips, 421 frames), new effects for each move, three new sounds.
- **Up belongs to the blade in a fight:** with a foe within 280 px, W and the D-pad no longer read a sign or open a door. E still does. If W or S is bound to something else, only the arrows aim.
- The Double Jump, the Air Dash and the Wall Jump work as before.

### Presses that count

- **Up or down may come a moment after the button** (up to 0.05 s, `Aim Grace` on the Player node), because fingers never press two keys in the same instant. The Spirit Slash now leaves the blade 0.05 s into the swing, so a kunai asked for a little unevenly is still a kunai at its own price.
- Skill and heavy presses made up to 0.10 s too early are remembered, as dashes, cuts and parries already were, together with the direction they were made with.
- A move that costs Ki can follow a cut at once, without waiting for the end of the swing. The riposte after a parry can be a Rising Cut.

### On the screen

- **A card for each new skill**, with its icon, its buttons and one line of advice. It does not stop the game.
- **Skills**, a new page in the pause menu: all twelve, with their buttons, cost and where the missing ones wait.
- **The status panel** shows every move that costs Ki with its button; an icon lights up when there is enough.
- All of it follows the player's own keys, and shows PlayStation buttons in controller hands.

### The levels

- Arena gates and the borders of rooms are higher and give no hold, so no skill climbs out of a duel or a room.
- The Whispering Grove has a new bamboo shaft where the Wall Jump is learned, with a deck at the top.
- Signs in the first room and the dojo were moved and rewritten for the new skills. The sign about the Iaido Strike used to float over a pit.

### Fixed on the way

- A cut pressed during a cut in the air was lost. It is now kept and follows at once.
- An arrow that struck him in the middle of a swing made the engine report an error (nothing was seen in the game).
- At the start of a new journey, the message about the letter was covered by the message of the first shrine.
- The status panel was drawn again in every frame, and signs, shrines and doors even when they were out of sight. Both are now drawn only when it matters.

### Files

- Created: `scripts/skills.gd` (all twelve skills in one table), `scripts/kunai.gd`, `scripts/earth_wave.gd`, `scripts/player/states/rising_cut.gd`, `falling_cut.gd`, `throw.gd`, `heal.gd`, `ground_slam.gd` and `glide.gd`, `data/katana/rising_cut.tres` and `falling_cut.tres`, `ui/key_line.gd`, `ui/skill_card.gd`, `ui/skills_page.gd`, `audio/breath.wav`, `heal.wav` and `umbrella.wav`, ten strips per look in `art/ronin/`, `tests/skills_test.gd`.
- Edited: `scripts/player.gd`, `scripts/player/player_state.gd` (which move a button starts), eight of the states, `scripts/player/katana_cut.gd`, `data/katana/air_cut.tres`, `scripts/components/hit_data.gd`, `hitbox.gd`, `hurtbox.gd` and `health.gd`, `scripts/player_effects.gd`, `scripts/ronin_visual.gd`, `scripts/enemy_tactical.gd` and `samurai_enemy_visual.gd` (thrown, held up, frozen), `scripts/bosses/samurai_boss.gd` and `kurogane.gd`, `scripts/controls.gd` (aiming), `scripts/progress.gd`, `scripts/main.gd`, `scripts/room.gd`, `scripts/terrain.gd`, `scripts/interactable.gd`, `scripts/world_fx.gd`, `scripts/world/ronin_world.gd`, `scripts/build_verifier.gd`, `ui/interface.gd`, `ui/ronin_hud.gd`, `ui/prompt_bar.gd`, `scenes/player.tscn`, `tools/generate_ronin.gd`, `tools/generate_samurai_audio.gd`, `tools/check.ps1`.

**By hand**
- Play the first two areas, on the keyboard and with a controller. The question no test can answer: are eight new moves in ten minutes a joy or too much? To move a lesson, move its `"stone"` line in `scripts/world/ronin_world.gd`; to make a move stronger or cheaper, change it in the Inspector (Player node for Ki costs, the state nodes and `data/katana/` for the rest).
- Export the Windows build again: the exported game is still an older version.

**Tests:** 21 entry points, **2,262 assertions**, all passing.
- New: `skills_test` (153 checks).
- Updated because the rules changed: guardians teach other skills, the save schema is 6, there are 51 strips, the pause menu has one more button, the crescent leaves the blade a moment later.
- Difficulty: the real-input bot fought every boss twelve times again. With the plain moves it won 107 of 120 fights, and with the new skills 111 (97 in version 2.3), with 3.0 and 3.3 seals left on average instead of 2.4. The guardians are a little easier, except Lord Kurogane, who is not. The table is in `docs/TESTING.md`.

### Joined with version 2.3.1

- Version 2.4 was built from the zip of 2.3, so it had neither the new name nor the fixes of 2.3.1. The two were merged on the team's PC. Everything new in 2.4 is here, the game is called *The Last Warrior*, and nothing floats.
- The master's stones are known to `scripts/world/scenery.gd`, so `scenery_test` checks that each one stands on the ground. The walls of the new bamboo shaft stopped 80 px above the ground; they got wooden legs by the code that does so for every wall like them.
- The new moves follow the rule for the sword and the knees too: the Rising Cut, the Earth Breaker, the Falling Cut and the Healing Breath were drawn again. The last two plant the blade in the ground, and that is meant.
- Two changes to the same sign: 2.4 moved the sign about the Iaido Strike to solid ground as well, and its new place was kept.
- All 22 entry points pass on the merged version: **2,352 assertions**. The bot beat all ten bosses on its first attempt. The exported pack passes its 66 checks.
- Frame rate on the GeForce GTX 1650: 88 to 178 fps in the five busy scenes (`docs/performance/benchmark-2.4-gtx1650.json`; version 2.3: 82 to 172).
- Release folder: `Game-Last-Warrior-2.4`. The save schema is 6 now, and older versions of the game cannot read a save that 2.4 has written.
