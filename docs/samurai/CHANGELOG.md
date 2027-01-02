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


## Version 2.5: steel on steel (27 December 2026)

The combat was rebuilt in eight steps, so that every blow is sharp and heavy. The ideas come from studying *Hollow Knight*: a cut that pushes back, blades that cross, a wound that stops the world, charms that change how one fights, bosses that leave an opening. None of its characters, pictures, sounds, names or levels are used.

**Unchanged:** the story, the rooms, the twelve skills, the parry and the Ki, every key and button, the PS4 controller, and old saves (the save schema is still 6).

Every number below is an exported variable; each step says where it is in the Inspector.

### 1. He cuts on the run

- The first two cuts no longer stop him: he keeps his running speed (245 of 245 px/s) and may turn away while he cuts. The third cut leaps, stamps and plants his feet.
- **New strips with running legs**, for all three looks: `attack_1_run`, `attack_2_run` and `draw_cut_run`. Each is a sheet of 16 steps by 10 moments of the cut. The blade follows the time of the cut, the legs follow the ground, so his feet never slide (measured: 0.0 % off).
- The cuts from a stand were drawn again: a foot that stays on the ground stays where it is (at most 3.5 px).
- *Inspector:* `data/katana/cut_1.tres` to `cut_3.tres`, group **Footwork** (`Run Share`: 1 runs on, 0 plants his feet).

### 2. Recoil

| A cut meets | He | The enemy |
| --- | --- | --- |
| a body | is pushed back 8 px | is thrown further: with the third cut a wolf 153 px, a bandit 83, an armoured samurai 13, an iron monk 9, an oni guard not at all |
| a raised guard | bounces back 20 px; it rings and sparks | stands firm |
| a wall | bounces back 16 px; it rings and sparks | |

- The push never throws him off a ledge, and after 0.07 s he has the full speed of his run again.
- *Inspector:* Player > CombatFeel, group **Recoil** (`Recoil Share` 0 takes it all away); `Weight` in `enemies/*.tres` and `bosses/*.tres`.

### 3. Crossed blades

- If his cut meets an enemy's blade at the same moment, both bounce off: sparks, a freeze of 0.1 s, no wound, 0.3 s of safety and 8 Ki. The enemy comes straight on again.
- A perfect parry stays the better reward: 25 Ki, and the enemy reels for 1.2 s instead of 0.2.
- Only a blow that a parry can turn can be crossed, and only from in front. A wolf's bite is no blade.
- **He cuts arrows out of the air**, and a guardian's kunai and feathers. This gives no Ki; a parry still sends them back.
- *Inspector:* Player > CombatFeel, group **Crossed blades**; `Blade` in `enemies/*.tres`.

### 4. A slash you can read

- A full white crescent with an edge in the colour of his look (crimson for the Old Ronin). It is exactly as big as the hitbox, for exactly as long as the blade can cut: checked in every frame of all six cuts, both ways.
- Where a cut lands it leaves a slash mark at the slant of that cut, and ink that falls and dries on the floor.
- *Inspector:* Player > Effects, groups **Slash** and **Slash mark**; Player > CombatFeel, group **Ink**; the shape of each crescent is in `data/katana/`.

### 5. A hit that hurts

- When he is struck the world stops for 0.2 s, ink bursts out of him, the edges of the screen go dark, the sound is dull for half a second, and the health seal he lost cracks. Then he is safe for 1.3 s (it was 1.05).
- **Freeze on blows**, a new switch in the settings beside screen shake and flashes, turns off every freeze and the slow motion of the parry.
- *Inspector:* Player > CombatFeel, group **Wounds**; how long he is safe is `Invulnerability` on Player > Health.

### 6. Enemies that fall

- The last cut throws the body the way it was cut: a rising cut high, a side cut along the ground, the third cut furthest. It turns over, strikes the ground, bounces off walls, lies still for 0.9 s and fades.
- Weight counts here too: a wolf flies 340 px, a bandit 188, a monk 52, and an oni guard topples like a tree. A ghost has no body: it is blown away.
- *Inspector:* the enemy scene `scenes/enemy_samurai.tscn`, group **When it falls**.

### 7. Omamori

Twelve charms instead of five, and each one now does something of its own. The ronin ties them to his belt with cords: he has three, and each of the five guardians he beats gives him one more. He changes them only at a shrine.

| Omamori | Cords | What it does | Where |
| --- | ---: | --- | --- |
| Deep Well | 1 | +4 Ki for every cut that lands | Forest Edge |
| Long Reed | 2 | the blade reaches a quarter further | Forest Edge |
| Swallow's Wing | 2 | cuts are a quarter faster | Whispering Grove |
| Still Water | 1 | the Healing Breath takes a third less time | Whispering Grove, at the top of the wall-jump shaft |
| Rooted Bamboo | 1 | nothing he cuts pushes him back | Spider's Hollow |
| Chestnut Burr | 1 | whoever strikes him up close is cut in return | Bell Courtyard |
| Temple Bell | 1 | the moment of a parry lasts a third longer | Crow's Ascent |
| Daruma | 2 | one more health seal | Drowned Rice Fields |
| Dry Lantern | 1 | safe for half a second longer after a blow | Reed Marsh |
| Fox Fire | 2 | every Ki move costs a quarter less | Snowbound Trail |
| White Crane | 1 | the dash is ready again almost twice as soon | Howling Gorge |
| Last Ember | 2 | double damage while only one health seal is left | Burning Storehouse |

- All twelve together would take 17 cords; he can have at most 8.
- **Omamori**, a new page in the pause menu, shows what he has, what it costs and where the missing ones wait. At a shrine (a second press of E or D-pad up, once he has rested) the same page lets him change them. It works with keys and with the controller.
- Old saves: the five charms of version 2.1 keep their places and their +1 Ki for every cut, worn or not.
- *Inspector:* `data/omamori/*.tres`, one small file for each charm; the cords are on the Player, group **Omamori**.

### 8. Guardians with a rhythm

- Each guardian now strings **two or three attacks** together, with only a short pause between them, and is then out of breath: it lowers its weapon and pants for about two seconds. Nothing on the ground or in the air can hurt him in that time. It is long enough for a whole combination of cuts, or for one Healing Breath, seldom for both.
- The ten guardians each have their own picture of it: Kurogane leans on his sword, Lady Chōchin's lantern grows dim, the kappa's tongue hangs out, the burning wheel is almost put out. The flying ones sink within reach of a cut.
- **A parry breaks the string**: the opening comes at once and lasts half a second longer.
- A string always ends with a real blow, never with a move that only prepares one (smoke, wind, clones).
- While a guardian is out of breath, cuts count only a quarter toward its stagger meter (`Rest Stagger`). Otherwise one opening would hand out the next free moment as well.
- The openings are free time for the ronin, so most guardians have **more health**: Tetsu-Oni 42 → 52, Lady Chōchin 36 → 70, Yukiko 40 → 45, Lord Kurogane 60 → 84, Jorōgumo 20 → 46, Karasu-Tengu 22 → 44. Kamaitachi has a little less (24 → 22). Kagemaru (30), the Kappa (24) and Wanyūdō (28) are unchanged.
- *Inspector:* `bosses/*.tres`, group **Rhythm** (`Strings`, `Link Share`, `Opening Seconds`, `Rest Height`), and the same group on each guardian's scene.

### Are the guardians as hard as before?

For a bot that fought each of them 24 times in both versions, yes. The openings alone had made them easier, so their health was raised until the numbers matched again:

| | Version 2.4 | Version 2.5 | 2.5, healing in the openings |
| --- | ---: | ---: | ---: |
| Fights won | 219 of 240 (91 %) | 223 of 240 (93 %) | 116 of 120 (97 %) |
| Health seals left (of 5) | 2.8 | 2.7 | 3.4 |
| Seconds of a won fight | 22 | 26 | 31 |

The table for each guardian is in `docs/TESTING.md`. How hard they are for a person, only a person can say.

### Files

- Created: `scripts/omamori.gd` and `data/omamori/*.tres`, `ui/omamori_page.gd`, `scripts/player/combat_feel.gd` (on the new node Player > CombatFeel), `scripts/player/blade_art.gd`, nine sheets in `art/ronin/`, seven sounds (`blade_ring`, `clash`, `arrow_cut`, `wound`, `seal_crack`, `body_fall`, `boss_rest`), `tests/combat_case.gd` and the eight tests below.
- Edited, by step:
  1. `tools/generate_ronin.gd`, `scripts/player/katana_cut.gd`, `scripts/player/states/attack.gd`, `scripts/ronin_visual.gd`, `data/katana/*.tres`
  2. `scripts/player.gd`, `scripts/enemy_tactical.gd`, `scripts/enemy_profile.gd`, `scripts/boss_profile.gd`, `enemies/*.tres`, `bosses/*.tres`
  3. `scripts/components/` (`hitbox.gd`, `hurtbox.gd`, `strike_area.gd`, `hit_data.gd`), `scripts/projectile.gd`, `scripts/bosses/boss_attack.gd`
  4. `scripts/player_effects.gd`, `scripts/world_fx.gd`
  5. `ui/screen_tint.gd`, `ui/ronin_hud.gd`, `scripts/sound.gd`, `scripts/progress.gd`, `ui/interface.gd`
  6. `scripts/samurai_enemy_visual.gd`, `scripts/pixel_figure.gd`
  7. `scripts/world/ronin_world.gd`, `scripts/interactable.gd`, `scripts/main.gd`, `scripts/progress.gd`, the player's states
  8. `scripts/bosses/samurai_boss.gd`, every guardian's script and figure
- Also edited: `scenes/player.tscn`, `scripts/build_verifier.gd`, `tests/boss_input_test.gd` (it can now weigh the balance, see `tests/README.md`), `tests/perf_benchmark.gd`, `tools/check.ps1` and the documents.
- No plugin was added.

**By hand**
- In the open Godot editor choose **Project > Reload Current Project** once, so that it sees the new files.
- What to try yourself is listed in `docs/TESTING.md`, "Still to be checked by a person".
- The Windows build has not been exported again: the exported game is still version 2.4.

**Tests:** 30 entry points (the import and 29 tests) with **2,738 assertions**, all passing. Eight tests are new, one for each step: `run_cut_test`, `recoil_test`, `clash_test`, `slash_test`, `hurt_test`, `fall_test`, `omamori_test`, `rhythm_test`. The bot beats all ten bosses by real input. A pack made from this version passes its 68 checks.

**Frame rate** on the GeForce GTX 1650: as fast as version 2.4 in the five busy scenes (85 to 191 fps). A sixth scene is new, cutting without a pause in a crowd of ten: 77 to 80 fps, with version 2.4 at 84 to 85.

## Version 2.6: the harder road (29 December 2026)

The wish behind this version: *it looks good, but with the new skills it is easy to finish; change the difficulty of the levels, add more adventure, and make the design better.* It was begun on version 2.4, put aside for the combat of version 2.5, and is now joined with it: the new rooms are walked with the new blade.

**Unchanged:** the story, the twelve skills, the combat of version 2.5, every key and button, the PS4 controller, and old saves (the save schema is still 6: everything new is a flag in the save).

**Why version 2.4 was easy.** Foes had 2 to 4 health while one skill does 2 to 5; every cut stopped them, so whoever kept cutting was never answered; a Falling Cut could bounce from foe to foe for full damage; healing had no limit but the Ki; and every blow cost one seal, whoever struck it.

### 1. Three paths

One table, `scripts/world/ronin_path.gd`, holds everything that differs. The path is chosen on a page of its own before a new journey, and can be changed in Settings at any time.

| | Traveller 旅 | Ronin 浪 | Master 鬼 |
| --- | ---: | ---: | ---: |
| Health seals at the start | 8 | 5 | 4 |
| Healing Breaths between two shrines | 5 | 3 | 2 |
| Health of foes | × 0.6 | × 1 | × 1.3 |
| Warnings and rests of foes | × 1.2 | × 1 | × 0.86 |
| Health of guardians | × 0.65 | × 1 | × 1.25 |
| Warnings and pauses of guardians | × 1.12 | × 1 | × 0.9 |
| Attacks added to every string of a guardian | 0 | 1 | 1 |
| Seals a heavy blow costs | 1 | 2 | 2 |
| Foes set their feet; guardians make a last stand | no | yes | yes |
| Foes of a crowd who may strike at once | 2 | 2 | 3 |

- No warning is ever shorter than 0.3 s (foes) or 0.4 s (guardians), on any path.
- The *relaxed route* of the older versions is the Traveller's path now; a settings file that had it switched on still means the same.

### 2. Foes that answer

- **More health:** a bandit 3 → 5, an archer 2 → 3, an iron monk 5 → 8, a komainu 4 → 7, a yūrei 2 → 4, a villager 3 → 6, a wolf 3 → 5, an ice archer 3 → 4, an elite samurai 6 → 9, an oni guard 7 → 13.
- **They set their feet.** After a few cuts in a row (`Patience` in `enemies/*.tres`: 0 to 2) a foe stands his ground for a second: the next cut still wounds him, but no longer stops him, and he strikes back. An Iaido Strike, a Rising Cut, a parry or ice still opens him.
- **The heavy ones look up.** Whoever bounces on the head of an iron monk, an elite samurai or an oni guard with the Falling Cut is answered with a cut straight up (0.42 s of warning, one seal).
- **Heavy blows.** A red mark over a foe's head warns of a blow that costs two seals: the monk's staff, the oni's club.
- **They see a thrown blade coming.** A bandit knocks every second kunai aside, the castle's samurai every one, unless they are striking, reeling or looking away.
- A man who kneels to breathe is the first one they come for.

### 3. The ronin's own limits

- **Three Healing Breaths** from one shrine to the next (little flames under his Ki). Letters and Jizō give more. One breath takes 1.1 s instead of 1.0.
- **The Falling Cut** strikes with its full weight once in a flight; after a bounce it cuts for one, until its trial has been passed.
- **The Earth Breaker** does its full damage near the blade (170 px) and 3 further out.

### 4. Guardians that press harder

- **One more attack in every string** on the Ronin's and the Master's path: three or four, then the opening. The openings are as long as in version 2.5; only Jorōgumo's is a little shorter (2.2 → 2.0 s).
- **A last stand:** below a quarter of its health a guardian is quicker (× 0.88), sheds sparks, and adds another attack to its strings.
- **Heavy blows** with the red mark cost two seals: the ogre's overhead blow and leap, the bride's hair, Kurogane's Iaido, one blow of each mini-boss (the weasel's only in its second half), and in the second half Kagemaru's dash and Yukiko's spin.
- **Kagemaru** fans five kunai instead of three in his second half.
- Between two attacks it knocks a kunai aside; out of breath it cannot.
- It comes sooner for a man who kneels, and each time its balance has been broken it takes more to break it again (+25).
- **The shout.** A Falling Cut throws the ronin up again and costs no Ki, so a guardian could be beaten from above by somebody who never looked at what it did: a bot that knows nothing else beat nine of the ten it was tried on that way (35 of 40 fights). Now, at the third strike from above within five seconds (the second on the Master's path, never on the Traveller's), the guardian draws breath: a circle shows how far it will carry, the sign 喝 is painted over its head stroke by stroke for 0.55 s, and with the last stroke whoever is still inside loses a seal. Getting away or dashing through it is enough. Out of breath, in its opening, it cannot shout. The same bot now wins 2 of 44 fights against all eleven.
- **Health** (Ronin's path; version 2.5 in brackets): Kagemaru 44 (30), Tetsu-Oni 60 (52), Chōchin 76 (70), Yukiko 58 (45), Lord Kurogane 90 (84), Jorōgumo 52 (46), Karasu-Tengu 58 (44), Kappa 30 (24), Kamaitachi 29 (22), Wanyūdō 32 (28).
- **The view holds still in a duel.** It used to follow the ronin up, and the guardian vanished behind its own health bar whenever he jumped high or stood on a ledge. Now the ground stays where it is on the screen, both fighters are always in sight, and the bar lies in the earth below them. The same holds for the five thieves.

### 5. The road, built anew

Every room of the road and of the side areas was drawn again: climbs, forks and higher roads instead of flat ground, a second shrine in the long rooms, and a landmark in each one that is easy to remember (a farmhouse, a pagoda, a stone Buddha, a water wheel, a sunken gate, an arch of ice, a siege tower...). The rooms are in a file of their own now, `scripts/world/ronin_rooms.gd`, one function for each region.

| New on the road | What it does |
| --- | --- |
| Swinging log | hangs on two ropes across the road; in the castle it is a burning beam |
| Spring | bent bamboo, a drum, a lotus leaf, a snowy bough: whoever lands on it is thrown high |
| Bell and gate | any blade that reaches the bell opens the gates of its name for a few seconds |
| Dart mask | spits a dart in a steady rhythm; its eyes burn first. The dart can be cut down or parried |
| Fire jet | marsh fire, frost or flames out of a crack; it hisses first |
| Drifting lantern | a Falling Cut onto it throws him on: a road over the water |
| Will-o'-wisp | burns on its round; a blade puts it out for a while |
| Icicle | trembles, falls, grows back |
| Rising air | carries him under the open umbrella (Lantern Drift) |
| Rising fire | climbs a tower behind him |
| Ambush | talismans close the road until the last of the foes has fallen |
| Hidden cave | a rock face with a few cracks, and something behind it |

- They keep time with the room, so they swing the same way on every visit. Each one warns before it hurts, costs one seal, and lets a dash through.
- The seven omamori of version 2.5 that hang on the road were given new places in the new rooms.

### 6. Five thieves, five letters

Gonta of the Red Fang, Gankei the Unbowed, the Drowned Groom, Shirogane the White Wolf and Captain Jūbei hold the road, one in each land. Each is larger than his kind, with four or five moves, a name card and a health bar, and fights harder in his second half.

- They have the guardians' rhythm: one, two or three moves together (`STRINGS` in `scripts/champion.gd`), then they stand open.
- In the second half each has more to show: Gonta leaps twice and whistles for his men, the monk's staff turns longer and his palm comes back, the groom strikes twice when he appears, the wolf leaps three times and howls for the pack, the captain draws a second line and comes back along it.
- No gate closes behind the ronin. Whoever runs, or drops off a ledge, is let go, and finds the thief rested when he comes back.
- Each one carries a **letter that never arrived**. The five people it belongs to are on the road (the old woodcutter, the temple elder, the ferrywoman, the frozen pilgrim, the dying retainer), and each gives something in return: a Healing Breath, 25 Ki or a health seal.

### 7. Five trials

Behind a black gate in each land the master left one last lesson. It asks for one technique, and its seal stone masters it: the Falling Cut cuts for two on every strike, the kunai cuts for two and no guard stops it, the Healing Breath takes little more than half the time, the Air Dash is ready again sooner, the Iaido Strike reaches its full power faster.

### 8. Fifteen Jizō

Three in each land, never quite on the way. Greeting one restores the ronin. The fifth gives one more Healing Breath, the tenth 25 Ki, the fifteenth a health seal.

### 9. Behind the black mirror

Once the five trials are passed, the mirror in the training dojo lets the ronin through. **Kage**, his own shadow, fights with what the ronin knows: three cuts (the first two on the run, as in version 2.5), the Iaido Strike, kunai, the Spirit Slash, the Falling and the Rising Cut, a dash that comes out behind him, a parry stance that answers a careless cut, and one Healing Breath, which any blow breaks. The technique used last is the likeliest to come back. Whoever wins may wear the **Dawn Ronin's** look.

### 10. Finding the way

- **Travel:** press again at a shrine to walk to any other shrine that knows him.
- **Journal** (pause menu or map): the letters, the trials, the Jizō, the mirror.
- **Map:** small marks for thieves, letters, trials and Jizō, filled once they are done.

### How hard is it now?

A bot that fights with the plain moves only (cuts, Iaido Strike, dash, parry; no healing, no techniques, no omamori) fought everybody 24 times, each fight with its own dice:

| Land | Opponents | Fights won | Seals left |
| --- | --- | ---: | ---: |
| Bamboo Forest | Gonta of the Red Fang, Jorōgumo, Kagemaru | 65 of 72 (90 %) | 2.8 |
| Mountain Temple | Gankei the Unbowed, Karasu-Tengu, Tetsu-Oni | 55 of 72 (76 %) | 2.2 |
| Lantern Swamp | The Drowned Groom, Kappa, Chōchin | 49 of 72 (68 %) | 2.1 |
| Frozen Pass | Shirogane, Kamaitachi, Yukiko | 50 of 72 (69 %) | 2.2 |
| Burning Castle | Captain Jūbei, Wanyūdō, Lord Kurogane | 33 of 72 (46 %) | 1.7 |
| Beyond the mirror | Kage | 9 of 24 (38 %) | 1.2 |

Against the ten bosses of version 2.5 it won 223 of 240 fights then, and 169 of 240 now. On the Traveller's path it won 30 of 30 fights, on the Master's 6 of 30. The full table is in `docs/TESTING.md`.

A player has the twelve skills, three Healing Breaths and the omamori on top of that. How hard it is for a person, only a person can say; whoever finds it too hard has the Traveller's path.

### Corrected while joining the two versions

- A thief who could not reach the ronin below his ledge went on striking at the air for ever. Now he lets him go, and does not notice him again at once.
- The captain's second Iaido line never came: the code took his first warning for the second one.
- The pause menu listed every hidden look, and the third line slipped under the last button. It names only the next one.
- Kage had no strings, no opening and no running cuts. He has them now, like everybody else.

### Files

- Created: `scripts/world/ronin_path.gd`, `scripts/world/ronin_rooms.gd`, `scripts/world/ronin_quests.gd`, `scripts/world/road_trap.gd` and the twelve scripts in `scripts/world/traps/`, `scripts/world/landmarks.gd`, `scripts/world/hidden_cave.gd`, `scripts/world/mirror_lake.gd`, `scripts/champion.gd` and `scripts/champion_visual.gd` (`scenes/champion.tscn`), `scripts/bosses/kage.gd`, `scripts/bosses/kage_visual.gd`, `scripts/bosses/heavy_mark.gd` (`scenes/bosses/kage.tscn`, `bosses/kage.tres`, `identity/kage.tres`), `identity/ronin_dawn.tres` and the sheets in `art/ronin/dawn/`, `ui/journal_page.gd`, `ui/path_sign.gd`, one piece of music for the mirror, and the tests `difficulty_test`, `traps_test`, `walk_test` (with `walks.gd`), `adventure_test` and `one_trick_test`.
- Edited, the rules: `scripts/main.gd`, `scripts/room.gd`, `scripts/progress.gd`, `scripts/skills.gd`, `scripts/player.gd` and seven of its states, `scripts/kunai.gd`, `scripts/earth_wave.gd`, `scripts/components/hurtbox.gd` and `hit_data.gd`, `scripts/enemy_tactical.gd`, `scripts/enemy_profile.gd`, `scripts/samurai_enemy.gd`, `scripts/bosses/samurai_boss.gd`, `scripts/bosses/boss_attack.gd` and every guardian, `enemies/*.tres`, `bosses/*.tres`.
- Edited, the look: `scripts/samurai_enemy_visual.gd`, `scripts/pixel_figure.gd`, `scripts/background.gd`, `scripts/foreground.gd`, `scripts/terrain.gd`, `scripts/world_details.gd`, `scripts/interactable.gd`, `scripts/world/ronin_world.gd`, `scenery.gd`, `kanji_art.gd`, `ambient_life.gd` and `crumble_platform.gd` beside it, `scripts/identity/character_identity.gd`, `ui/interface.gd`, `ui/map_view.gd`, `ui/ronin_hud.gd`, `ui/boss_card.gd`, `ui/health_frame.gd`.
- Edited, the rest: the generators of the ronin's sheets and of the music in `tools/`, `tools/check.ps1`, the older tests that knew the old rooms, and the documents.
- Stills of the new road: `docs/road/`, made by `tests/road_gallery.gd`.
- No plugin was added.

**By hand**
- In the open Godot editor choose **Project > Reload Current Project** once, so that it sees the new files.
- What to try yourself is listed in `docs/TESTING.md`, "Still to be checked by a person".
- The Windows build has not been exported again: the exported game is still version 2.4.

**Tests:** 35 entry points (the import and 34 tests) with **3,768 assertions**, all passing. The bot beats all eleven guardians and mini-bosses and the five thieves by real input. A pack made from this version (6.2 MB) passes its own 68 checks.

**Frame rate** on the GeForce GTX 1650: as fast as version 2.5, measured twice each in turn: 141 to 190 fps in the duels and on the first road, 68 to 80 with ten to fourteen enemies at once. The slowest place of all 33 rooms runs at 93. The table is in `docs/TESTING.md`.

## Version 2.7: the night parade (30 December 2026)

The wish: *more skills and more bosses, ten will be enough.* So there are **ten new bosses and ten new skills**, two of each in every land, and every boss teaches the skill that belongs to it. The idea comes from an old Japanese picture scroll, the **Night Parade of a Hundred Demons** (百鬼夜行): kettles, foxes and giants out of folk tales who walk through the night together. All of them are drawn, named and written for this game.

Nothing of the old road had to give way. The five guardians, the mini-bosses, the thieves and the trials are where they were, and the game is not easier: a skill of the parade costs Ki like any other, and its bosses leave neither health nor Ki behind.

### 1. The night gates

- In every land stand two **night gates**: a black door under a paper lantern that carries the sign of whoever sits behind it. Five burn from the beginning, beside the road. Four stand in the arena of a guardian and are lit when that guardian falls. The last one, before the burning castle, waits until the other nine are beaten.
- A gate that does not burn says whose fall it waits for. The map shows each one as a small lantern: empty, burning, or out.
- Behind each gate lies an arena of its own, at night: a hollow in the bamboo, a shrine of red gates, a terrace in the storm, a mine, the black sea, an inn, a quarry, a field under a huge moon, a battlefield, and the square where the parade rests. A sign at the entrance tells the tale and gives a hint.

### 2. Ten yokai

They live by the same rules as the guardians: a warning of 0.4 to 0.8 seconds before every blow, a red mark over the heavy ones, two to four attacks in a string and then a clear opening, a second half (the last one has three phases), a last stand, and a shout for whoever dances on their head. Each has five to seven moves of its own, 58 in all, an entrance, a way to pant, to taunt and to fall, its own frame around the health bar, a name card and a voice.

| Land | Yokai | Its gate | What it does |
| --- | --- | --- | --- |
| Bamboo Forest | **Bunbuku, the Kettle That Walked Off** | Whispering Grove | rolls and bounces off the walls, throws his lid like a disc, blows steam, drops with all his weight; shut in his kettle no blade bites, and then he boils over |
| | **Okon, the Nine-Tailed Fox** | Moonlit Clearing, after Kagemaru | leaps, sends blue fires one by one, lets her tails grow out of the ground, goes in at one red gate and comes out of another; at the end it rains fire |
| Mountain Temple | **Raitarō, the Child of Thunder** | Thousand Steps | lets a bolt fall with every beat of his drums, dives on his cloud, sends balls of lightning along the floor, rides over the field |
| | **Ōmukade, the Mountain's Hundred Legs** | Bell Tower Hall, after Tetsu-Oni | digs and breaks out under his feet, races along the floor, spits venom that stays, shakes stones loose, closes two loops of its body |
| Lantern Swamp | **Umibōzu, the Monk of the Black Sea** | Drowned Rice Fields | hands as big as boats fall and sweep, waves run up the beach, two palms clap, an undertow drags; the hand that struck can be cut |
| | **Oroku, the Long-Necked Innkeeper** | The Bride's Pier, after Lady Chōchin | her neck bites, lashes low and high, and ties a noose; in the second half her head flies alone, and the body cannot defend itself |
| Frozen Pass | **Iwao, the White Ape of the Quarry** | Glacier Cliffs | three blows of his fists, boulders, a leap that cracks the ice, a roar that brings down icicles; hangs on the gate and comes down from there |
| | **Mochizuki, the Hare of the Moon** | Frozen Shrine, after Yukiko | strikes and whirls with a rice mallet, throws dough that holds the feet, calls the moonlight down, leaps out of the picture: watch his shadow |
| Burning Castle | **Gashadokuro, the Hunger of the Unburied** | Burning Gate | hands out of the graves, ribs that close like a gate, skulls, its own skull from above; falls to pieces and stands up elsewhere |
| | **Nurarihyon, Lord of the Night Parade** | Burning Gate, after the other nine | a blade in his cane, a stroll that ends behind the ronin, a ring of lanterns, his whole parade in rows, one cut as wide as the square; and he borrows the arts of the others |

### 3. Ten secret arts

One new button uses them: **I** on the keyboard, **L2** on a controller. Three arts are worn at a time: one for the button alone, one with up, one with down. **Secret arts** in the pause menu shows what he knows, who taught it, and where the others wait; there he can change them whenever no foe is near. The first three go to his hand by themselves.

| Secret art | Ki | What it does | Learned from |
| --- | ---: | --- | --- |
| Iron Kettle | 45 | He turns to iron for a breath; the next blow rings off him, and the ring strikes everybody near | Bunbuku |
| Fox Fire | 40 | Three foxfires circle him for a while, and each leaps at a foe that comes near | Okon |
| Thunder Cut | 45 | Lightning falls on the nearest foe ahead | Raitarō |
| Chain Hook | 20 | A claw on a chain drags a light foe to him, and him to a heavy one | Ōmukade |
| Great Wave | 40 | A wave runs ahead, carries foes away and swallows arrows and fire | Umibōzu |
| Returning Blade | 35 | His short sword flies out and comes back, and cuts deeper on the way back | Oroku |
| Kiai | 35 | A shout that stops small foes where they stand, shakes great ones and breaks arrows in the air | Iwao |
| Full Moon Cut | 35 | One whirl, three cuts all around him, on the ground or in the air | Mochizuki |
| Bone Hand | 35 | A hand of bone waits in the ground and seizes the first foe that steps on it | Gashadokuro |
| Night Parade | 100 | The whole parade runs ahead of him, over everything in its way | Nurarihyon |

- **No art makes the game easier.** For its Ki none of them cuts deeper than the Iaido Strike or the Spirit Slash. Each is a different answer, not a stronger one. An art that is broken off by a blow before it happens costs nothing.
- **Kage knows nothing of them,** and the Boss Rush stays with the five guardians. (What he has learned from the ten goes with him into it, like his omamori.)
- All their numbers are in one place, on the `Art` state of the Player: Ki, wind-up, recovery, damage, reach.

### 4. How hard are they?

The same bot as before (plain moves only: no healing, no techniques, no omamori) fought each of them 24 times on the Ronin's path:

| Land | Yokai | Fights won | Seals left |
| --- | --- | ---: | ---: |
| Bamboo Forest | Bunbuku | 16 of 24 (67 %) | 1.4 |
|  | Okon | 12 of 24 (50 %) | 1.3 |
| Mountain Temple | Raitarō | 15 of 24 (63 %) | 1.5 |
|  | Ōmukade | 14 of 24 (58 %) | 1.2 |
| Lantern Swamp | Umibōzu | 13 of 24 (54 %) | 1.1 |
|  | Oroku | 16 of 24 (67 %) | 1.3 |
| Frozen Pass | Iwao | 15 of 24 (63 %) | 1.1 |
|  | Mochizuki | 12 of 24 (50 %) | 1.2 |
| Burning Castle | Gashadokuro | 13 of 24 (54 %) | 1.1 |
|  | Nurarihyon | 8 of 24 (33 %) | 0.6 |

On the Traveller's path it won 40 of 40 fights, on the Master's 5 of 40. The sixteen opponents of version 2.6 are as hard as before (94 of 128 fights won, 73 %; then 68 %, which is no real difference in so few fights). The full tables are in `docs/TESTING.md`.

- The five whose gates burn from the beginning are for whoever comes by (the bot won 72 of 120 fights, 60 %); the four behind the guardians are a little harder (54 of 96, 56 %); the lord of the parade is the hardest of the ten (8 of 24, 33 %).
- **No single art wins by itself.** Ten more bots spent all their Ki on one art each. The best of them won 13 of 24 fights, the plain bot 15. (The Iron Kettle had won 17 at first; it costs more Ki now, and its ring is weaker.)
- Health (Ronin's path): Bunbuku 48, Okon 62, Raitarō 70, Ōmukade 68, Umibōzu 70, Oroku 70, Iwao 74, Mochizuki 74, Gashadokuro 94, Nurarihyon 74.

- **After the last page, a harder path.** Whoever has finished the road and begins a new journey finds the cursor on the next harder path ("The Traveller's path is behind you. The Ronin's is waiting."). The end of the road names the path that was walked, and a finished journey on the Traveller's path is told that two harder ones are in Settings. Nothing changes by itself.

### 5. What the bot found out

The bot is not clever, but it is fair: where it never escaped, something was wrong.

- **Beside a gate** a row of marks was pushed together, and closed the very gap in which the ronin stood. A row ends at the gate now. What is aimed at him reaches him everywhere, so no corner is a hiding place either. A test stands in both corners and checks it.
- **The hare's turning mallet** was wider (142 pixels) than a dash is long (122). It is 114 wide now, so there is a moment for it. The waves of his landing gather for a fifth of a second before they run.
- **The hare's moonbeams** came down in a row so close to the next one that nobody could stand between them. The third row waits now until the middle is dark again.
- **Two closing palms** can only be left with a dash. The words over the fight say so now.
- **Nurarihyon's rows** followed each other too closely to land between them.
- In return, the ones that turned out too easy got more health or one more blow.
- The bot itself learned to read new kinds of danger: what is thrown in an arc, what stands as high as a gate, what closes from two sides, what falls out of the sky while he runs. The last thing it learned was not to dash at a tired lord while his rows are still running.

### Files

- Created, the parade: `scripts/arts.gd` (the ten arts and the ten yokai in one table), `scripts/player/states/art.gd` (what his body does, and every number), `scripts/arts/` (what an art leaves in the world, one small script each), `scripts/bosses/night_yokai.gd`, `night_attack.gd` and `night_figure.gd` (what the ten share), one script and one `_visual.gd` for each yokai, `bosses/*.tres`, `identity/*.tres` and `scenes/bosses/*.tscn` for each, `scripts/world/night_sky.gd` (their arenas), `ui/arts_page.gd`, `ui/night_frame.gd`.
- Created, the rest: `tools/generate_night_parade.gd` (writes the ten profiles, looks and scenes), `tools/generate_night_audio.gd` (18 sounds), 19 sound files, `tests/night_parade_test.gd`, `tests/night_gallery.gd`, `docs/night/`.
- Edited: `scripts/main.gd`, `scripts/build_verifier.gd` (the packed game visits the ten as well), `scripts/player.gd`, `scripts/player/player_state.gd`, `scripts/progress.gd`, `scripts/controls.gd`, `scripts/room.gd`, `scripts/interactable.gd`, `scripts/background.gd`, `scripts/foreground.gd`, `scripts/world_details.gd`, `scripts/ronin_visual.gd`, `scripts/components/hurtbox.gd`, `scripts/bosses/boss_attack.gd`, `scripts/identity/character_identity.gd`, `scripts/world/ronin_path.gd` (the next harder path), `ronin_rooms.gd`, `ronin_world.gd`, `ronin_quests.gd` and `ambient_life.gd`, `ui/interface.gd`, `ui/map_view.gd`, `ui/ronin_hud.gd`, `ui/skill_card.gd`, `ui/health_frame.gd`, `scenes/player.tscn`, `project.godot` (the new button), `tools/generate_samurai_music.gd` (the music of the parade), `tools/check.ps1`, and the older tests that count rooms, bosses or Ki moves.
- No plugin was added.

**Saves:** nothing changes for an old journey. When it is continued, one line says that the Night Parade walks now, and that its lanterns are on the map (until the first of the ten is beaten). The arts he wears are one new entry in the save (`arts`); which ones he knows follows from the yokai he has beaten. Older key bindings get the new button; if that key was already in use, the first free one is taken.

**By hand**
- In the open Godot editor choose **Project > Reload Current Project** once, so that it sees the new files.
- What to try yourself is listed in `docs/TESTING.md`, "Still to be checked by a person".
- The Windows build has not been exported again: the exported game is still version 2.4.

**Tests:** 36 entry points (the import and 35 tests) with **5,611 assertions**, all passing. The bot beats all twenty-one guardians, mini-bosses and yokai and the five thieves by real input. A fresh pack of the project (7.0 MB) passes its own 91 checks: it walks through the first night gate, meets all ten yokai, learns what they teach and uses a secret art.

**Frame rate** on the GeForce GTX 1650: as fast as version 2.6 (measured twice each, in turn). The slowest place of all 43 rooms runs at 102 fps, the busiest fight of the ten at 118. The table is in `docs/TESTING.md`.

## Version 2.8: every stone and every leaf (1 January 2027)

The wish: *add more details.* So this version adds nothing to what the ronin can do, and it makes nothing easier or harder. It changes what one sees. Until now the land, the houses, the animals and every blow were made of plain shapes, drawn by the game while it ran. Now they are **425 painted pictures**, dot by dot, and the guardians, the foes and the Old Ronin himself carry the marks of their fights. There is one new page, a painted scroll with the faces of everybody he has crossed blades with, and the story has pictures of its own, from the title to the last page.

Two rules hold for all of it, so that it stays one picture:
- **One light,** from the upper left, and a dark outline around everything that lives or hurts. What only stands beside the road is softer and has less contrast, so that no foe and no warning is ever lost in it.
- **One size of dot:** two screen pixels for the land, one for whoever lives in it.

![The same places in version 2.7 (left) and 2.8 (right)](../details/before-after.png)

### 1. The five lands

- **The ground** is made of something now: forest earth with roots and pebbles, hewn temple masonry with moss in its joints, mud with sunken planks, frozen rock with veins of blue ice, and the black stones of a castle that still glow inside. Its edge is turf, slabs, mud, snow or scorched coping. Here and there something lies in it: a fox asleep in its den, a small Buddha in a niche, the ribs of a boat, a warrior the glacier has kept, a cellar window where somebody forgot the lamp.
- **Behind the road** every land has its own clouds, mountains, forests and villages, three or four layers deep, and so have the two halls, the dawn and the ten arenas of the night parade. The lake behind the black mirror shows the whole road upside down.
- **Beside the road** every house, gate, shrine, lantern, tree, cart and door is painted, many of them once more under snow or charred. Windows flicker, flags and webs bend with the wind, candles burn in the hidden caves. The moving things (logs, bells, masks, icicles, fire) have pictures of their own for every land.
- **The ten travellers** breathe, blink, and each has one small habit.

### 2. What answers him

- **Small plants** grow at his feet: ferns and bluebells, red spider lilies, irises and pale mushrooms, berries under the snow, and broken arrows where nothing grows any more. They lean in the wind, bend when he walks through them, rustle, and fall when his blade goes through them. When he comes back they have grown again.
- **Footprints** stay in snow, mud and ash for some seconds. In the pass his breath shows. In the forest and at the temple he whirls up leaves.
- **Animals:** deer, a tanuki, cats, monkeys, a heron, carp, a fox, rats, cranes and dragonflies have joined the sparrows, crows, frogs, hares and butterflies. Each has a habit and its own way to take fright; a flock flies up together. Eight new soft sounds belong to them and to the leaves.

All of this is only there to be looked at: nothing of it can be stood on, blocks the way, or gives Ki, health or secrets.

### 3. The marks of a fight

- **All twenty-one guardians and yokai** were drawn again in detail: laced armour, feathers, scales, fur, woven patterns. Every blow leaves a mark, and as its health falls each of them loses pieces of itself, always in the same order: Kagemaru half of his scarf, and later his hood is torn; Tetsu-Oni a plate of his armour, a horn, and at last the spikes of his club; the Lantern Bride her hood, a sleeve, and the paper of her lantern. Whoever looks at the guardian needs no bar to see how the fight stands. Nothing closes again while he lives.
- **The ten kinds of foes and the five thieves** have faces, sleeves, laced armour and better weapons, and their clothes tear as well.
- **Kagemaru's shadows** have lost what he has lost: his wounds do not give him away. (His real self is still the only one that casts a shadow.)
- **The Old Ronin's coat** shows how many seals he has lost. It is whole again when he has healed.

![Four guardians: unhurt, half beaten, nearly beaten](../details/2-marks-of-a-fight.png)

### 4. What flies through a fight

Everything that is thrown, called down or let rise, by a guardian or by the ronin's ten secret arts, has a painted picture: 77 of them, from a pin to a wave. Blades and arrows come in seventeen directions, and once more in gold, for when he has parried them back.

**When, where and how hard a blow strikes has not changed at all.** But every picture was held against the space that hurts, and a picture may be larger than its blow, never smaller. The mark on the ground is still exactly as wide as what will be struck; it has a dark edge now, so that it can be read on snow as well as on black earth.

![Some of the painted blows](../details/3-blows.png)

### 5. Faces of the road

A new page in the pause menu: a painted scroll with all twenty-six opponents, land after land.
- Whom he has not met is a black shape in the mist, and a rumour.
- Whom he has met stands there as a drawing in ink.
- Whom he has beaten has colours. The first time one opens the scroll after a victory, the colours run into the picture and a red seal comes down on it.
- Below stands a short tale about each of them, what became of them, and **how it went:** how often they met, how often he fell, how long the fight took, how many seals it cost, and on which path.

Older journeys keep everything. Whom he had beaten before stands there in colour; only nobody had kept count, and the page says so.

![Faces of the road](../details/4-faces-of-the-road.png)

### 6. The story

- **The title:** the ronin stands on a terrace above the whole road at dusk. In the burning sky over the castle hangs the face of the demon, and the name of the game is underlined with one red stroke of a brush.
- **Before the journey** lies a painted picture beside the words: the lamp, the sealed letter, and the burning castle in the window.
- **The four pictures of the ending** are painted too, and a little moves in each: the demon's face thins out above the man it has left, dust hangs in the light that falls on the letter, petals come down, cranes cross the morning.

![The title, the letter before the journey, and the four pictures of the ending](../details/6-the-story.png)

### How it is made

Every picture is painted once, by a program in `tools/`, and saved as a PNG file in `art/`. The game only loads them. A painter is an ordinary script: a few ramps of colours from dark to light, some brushes (stone, timber, tiles, thatch, fur), and one short function for each picture. **To change a picture,** change its function and run the tool again, or simply open the PNG and paint it better by hand: the game does not mind where it comes from. `docs/SCENES.md` says which tool paints what.

### What the new test found

- Three pictures were smaller than their blow: the falling skull, the falling rock and the low crescent of the moon hare. They were painted again.
- A damaged record in a save (a number where yes or no belongs) caused an error when the save was opened. It is put right now, like every other damaged number.
- On the scroll, down and up pressed quickly while it was still rolling lost the face one had been looking at.
- The hills of the moon field had a seam every two thousand pixels.
- In a room whose guardian speaks at once, the corner of the screen still named the room before it. (That fault was older than this version.)
- What a guardian lifted was not yet what he threw: the bell on Tetsu-Oni's club and the boulder over Iwao's head were still plain shapes. Now they are the same pictures that fall and fly a moment later.

### As fast as before

The painted road is faster to draw than the plain one, but figures with so many more parts had become slower: with ten foes and a blade that never rests, the frame rate had fallen from 78 to 60. So the way figures are drawn was written anew (`scripts/pixel_figure.gd`). A part is cut into triangles the moment it is named, and a whole figure goes to the graphics card in two pieces (its outline, its fill) instead of eight; the light on the edges is made by the shader. 840 pictures of 35 figures were compared before and after, dot by dot: apart from a dot here and there on the edge of something round, they are the same.

### Files

- Created, in the game: `art/ground/`, `land/`, `night/`, `plants/`, `life/`, `people/`, `scenery/`, `faces/`, `blows/`, `story/` and `faces.gdshader`; `scripts/blow_art.gd`, `scripts/world/ground_art.gd`, `scenery_art.gd`, `life_art.gd` (each knows its pictures and how to lay them), `undergrowth.gd` (the plants), `traces.gd` (prints, breath, leaves), `room_gates.gd` (exits, barriers, spikes), `ronin_faces.gd` (the tales and the records), `ui/faces_page.gd`, `ui/story_picture.gd` (one painted picture of the story); eight sounds.
- Created, the painters: `tools/land_painter.gd`, `scenery_tool.gd` and `blow_tool.gd` (the brushes), `tools/generate_ground_art.gd`, `_landscape_`, `_night_`, `_plant_`, `_scenery_`, `_house_`, `_nature_`, `_wayside_`, `_place_`, `_trap_`, `_people_`, `_life_`, `_missile_`, `_force_`, `_scroll_` and `_story_art.gd`, `tools/generate_life_audio.gd`.
- Created, the checks: `tests/detail_test.gd`, `tests/detail_gallery.gd`, `docs/details/`.
- Edited: everything that draws (`art/character.gdshader`, `scripts/terrain.gd`, `background.gd`, `foreground.gd`, `world_details.gd`, `world_fx.gd`, `interactable.gd`, `pixel_figure.gd`, `ronin_visual.gd`, `samurai_enemy_visual.gd`, `champion_visual.gd`, all of `scripts/bosses/*_visual.gd`, `boss_attack.gd`, `night_attack.gd`, `night_figure.gd`, `scripts/arts/`, `scripts/world/traps/`, `landmarks.gd`, `night_sky.gd`, `ambient_life.gd`, `breakable_wall.gd`, `hidden_cave.gd`), for the scroll `scripts/main.gd`, `scripts/progress.gd` and `ui/interface.gd`, for the story `ui/title_stage.gd` and `ui/cutscene.gd`, and for the checks `scripts/build_verifier.gd` and `tests/perf_benchmark.gd`. In `ronin_rooms.gd` a few pieces of scenery moved by some pixels, because their painted feet are wider; in three arenas a gate that stands in the picture behind them now was taken out of the room.
- No plugin was added.

**Saves:** schema 6 as before, with one new entry (`records`). Saves of every version since 2.0 load, and older versions can still read the new ones.

**By hand**
- In the open Godot editor choose **Project > Reload Current Project** once. It imports the new pictures.
- What to try yourself is listed in `docs/TESTING.md`, "Still to be checked by a person".
- The Windows build has not been exported again: the exported game is still version 2.4.

**Tests:** 37 entry points (the import and 36 tests) with **5,760 assertions**, all passing. The bot beats all twenty-one guardians, mini-bosses and yokai and the five thieves by real input, as before. A fresh pack of the project (8.7 MB) passes its own 93 checks. Two of them are new: the painted road is in the pack, and the scroll shows all twenty-six faces.

**Frame rate** on the GeForce GTX 1650 (versions 2.7 and 2.8 measured twice each, in turn): the first road at 243 fps instead of 177, fourteen enemies at 98 instead of 85, ten foes and a blade that never rests at 70 and 75 (2.7: 81 and 75). The slowest place of all 43 rooms runs at 107 fps, the busiest fight of the ten at 142. The title appears 1.4 s later, because all pictures are loaded at the start. The table is in `docs/TESTING.md`.

## The combat upgrade, stage 1: the test room (1 January 2027, branch `combat-upgrade`)

One combo from the ground into the air and back down, built in six stages. The plan, the keys and the state of the work are in [docs/COMBAT_UPGRADE.md](../COMBAT_UPGRADE.md). This stage changes nothing in how the ronin fights or moves.

**What is new**
- **Combat Test Room:** one dummy that never dies, every box of the hit detection drawn where it really is, and a panel with his state, the running part of the move, his Spirit, his last moves and what the dummy has taken. Four keys: boxes, dummy, Spirit, slow motion. From the title, or with F6 from `scenes/combat_lab.tscn`. Nothing is saved there, and the released game does not offer it.
- Every move can say which of its parts is running (`part()` and `times()` in `scripts/player/player_state.gd`).

**What was put right on the way**
- The way back to the title (`end_boss_rush()` in `scripts/main.gd`) puts the journey back before anything may be written again. The Boss Rush always reads the journey first, so it never needed this. The test room can be opened before the journey has been read, and would have written an older one on leaving.
- A straw target showed a row of 999 dots over its head, one for each point of its health.

**Files**
- Created: `scripts/lab/` (`combat_lab.gd`, `box_view.gd`, `lab_panel.gd`, `lab_dummy.gd`), `scenes/combat_lab.tscn`, `scenes/lab_dummy.tscn`, `tests/lab_test.gd`, `docs/COMBAT_UPGRADE.md`.
- Edited: `scripts/main.gd`, `scripts/room.gd`, `scripts/earth_wave.gd`, `scripts/samurai_enemy.gd`, `scripts/world/ronin_rooms.gd`, `scripts/player/player_state.gd` and ten of the states, `ui/interface.gd`, `tests/load_all.gd`, `tools/check.ps1`.

## The combat upgrade, stage 2: one state for every cut, and the ground combo (1 January 2027, branch `combat-upgrade`)

**What is new**
- **The ground combo:** three cuts worth 100%, 100% and 150%. Each carries the ronin a small step forward, he goes after a foe he has thrown back, and he never comes closer than arm's length, also on the run (he used to run through the foe he was cutting). The third cut freezes the blow for 0.1 s and throws a living foe less far, so that the next move still reaches it.
- **One state for every cut:** `Cut1`, `Cut2`, `Cut3` and `AirCut` take the place of the one state `Attack`. What they share is in `cut_state.gd`.
- **No press is lost** (`PressMemory`): presses wait in the order in which they came, each with its own aim, for 0.15 s; while a move cannot be broken off they do not grow old. Before, one press of each button was remembered for 0.1 s, and a press during the third cut was lost.
- **A dash breaks off the recovery of every attack.** The Spirit Slash, the Iaido Strike, the Earth Breaker and the secret arts used to hold him longer.
- **Numbers:** the fields of `KatanaCut` carry the words of the plan (`startup`, `active`, `recovery`, `damage`, `knockback`, `freeze_time`). Damage may have a half, and `CourierHealth` keeps what is left over for the next blow. The Iaido Strike has a file of its own in `data/katana/` now.
- **The test room:** the dummy slides back like a bandit, and the panel shows its distance and the presses of which nothing came.

**What is different from before**
- A cut that lands no longer pushes him back. Version 2.5 had asked for that; the newer plan wants a step forward. Guards, walls and crossed blades still throw him back.
- The third cut was worth 200%. Three cuts are 3.5 points now instead of 4, and the next combo waits for the end of the third one. The fights are not easier for it: against Lord Kurogane the bot wins 8 of 16 fights instead of 10.
- Running, jumping and dashing are the same to a hundredth of a pixel (`same_moves_test`).

**The checks:** each try of `boss_input_test` has its own dice now. All ten used to start with the same ones, so that a guardian was met in nearly the same fight ten times.

**Files**
- Created: `scripts/player/press_memory.gd`, `scripts/player/states/cut_state.gd`, `ground_cut.gd`, `air_cut.gd`, `data/katana/iaido_strike.tres`, `enemies/lab_dummy.tres`, `tests/ground_combo_test.gd`, `tests/same_moves_test.gd`, `tests/data/moves_2_8.json`.
- Removed: `scripts/player/states/attack.gd`.
- Edited: `scripts/player.gd`, `scripts/player/player_state.gd`, `katana_cut.gd`, `combat_feel.gd`, ten of the states, `scenes/player.tscn`, `data/katana/`, `scripts/components/`, `scripts/enemy_tactical.gd`, `scripts/ronin_visual.gd`, what the blows leave in the world (`kunai.gd`, `spirit_slash.gd`, `earth_wave.gd`, `arts/art_effect.gd`), `scripts/bosses/samurai_boss.gd`, `kage.gd` and `yukiko.gd`, `scripts/lab/`, `scripts/build_verifier.gd`, `tools/generate_ronin.gd`, `tools/check.ps1`, and the tests that named the old state.

**By hand:** ten minutes in the test room, listed in [docs/COMBAT_UPGRADE.md](../COMBAT_UPGRADE.md).

## The combat upgrade, stage 3: launcher, air combo and slam (1 January 2027, branch `combat-upgrade`)

**What is new**
- **The launcher** (up + attack on the ground, the skill *Rising Cut*): 120%. It throws an ordinary foe as high as the ronin jumps. With a tap he stays on the ground; while the button is held he rises together with the foe.
- **The air combo:** `AirCut1`, `AirCut2`, `AirCut3` with 80%, 80% and 120%. A cut that lands keeps both from falling for 0.2 s; a miss slows his fall a little. One air combo for each time he leaves the ground.
- **The slam** (down + attack in the air, the skill *Falling Cut*): a pause of 0.1 s, a drop with the blade for 200% that takes a foe down with him, and a shockwave for 100% where he lands.
- **Foes** (`enemy_tactical.gd`) can be launched, held in the air and driven down. Launched, they cannot attack, and they are not launched again until they stand.
- **Presses** keep their order even while the next cut is not ready yet, as many plain cuts may wait as the combo still has, and a press knows how long its button was held.
- **The test room** tells the launcher from the Rising Cut in the air, counts the air cuts he has left, and lists eight moves: the whole way up and back down.

**What is different from before**
- The Falling Cut does not bounce off foes any more. The plan says that nobody may stay in the air for ever, and a slam that throws him up again would. Spikes, lanterns and bells still throw him up, as high as before.
- The Rising Cut was worth 200% and always carried him along. In the air there was one cut without an end; it was worth 100%.
- The Trial of the Falling Leaf masters the shockwave now: it cuts as deep as the blade. Before, it was every further bounce of one flight.
- The straw targets of the dojo can be launched, held and slammed.
- Running, jumping and dashing are the same as before (`same_moves_test`).

**What was put right on the way**
- A press in the very frame in which he landed started a cut of the air combo on the ground.
- Kagemaru's shadow clones have a single point of health, and a cut in the air is worth 0.8: it would have left them standing. Any blow dispels them, however light.
- Three texts of the Skills page were longer than their two lines. One of them, the Healing Breath, had been cut off since version 2.6.

**Files**
- Created: `data/katana/air_1.tres`, `air_2.tres`, `air_3.tres`, `tests/air_combo_test.gd`.
- Removed: `data/katana/air_cut.tres`.
- Edited: `scripts/player.gd`, `scripts/player/player_state.gd`, `press_memory.gd`, `katana_cut.gd`, `combat_feel.gd`, `states/cut_state.gd`, `ground_cut.gd`, `air_cut.gd`, `rising_cut.gd`, `falling_cut.gd`, `scenes/player.tscn`, `data/katana/rising_cut.tres` and `falling_cut.tres`, `scripts/enemy_tactical.gd`, `scripts/samurai_enemy.gd`, `scripts/earth_wave.gd`, `scripts/components/hit_data.gd` and `hurtbox.gd`, `scripts/bosses/samurai_boss.gd` and `kage.gd`, `scripts/lab/`, `scripts/skills.gd`, `scripts/world/ronin_quests.gd` and `ronin_world.gd`, `tools/check.ps1`, and the tests that knew the old cuts. What the tests of this branch share has moved to `tests/combat_case.gd`.

**By hand:** ten minutes in the test room, listed in [docs/COMBAT_UPGRADE.md](../COMBAT_UPGRADE.md).

## The combat upgrade, stage 4: Spirit and the three skills (1 January 2027, branch `combat-upgrade`)

**What is new**
- **Spirit:** the gold bar that was called Ki. From 0 to 100, 8 for every cut that lands. A skill spends it, when it strikes and not before, and gives none back.
- **Wind Blade** (U, L1; 25 Spirit, 150%): a wave that flies straight through everybody. It takes the place of the Spirit Slash (30, 200%).
- **Dash Slash** (I, L2; 30 Spirit, 200%): he dashes through a foe, stands behind it, and a moment later the cut opens. No guard holds against it.
- **Whirlwind** (O, R2; 50 Spirit, 6 × 50%): light foes near by are drawn in, and nobody in the air falls.
- **One more air combo** from the first skill he uses in the air, and never a second before he has landed.
- **The secret arts** have moved to P and R3. Two new stones in the Whispering Grove teach the Dash Slash and the Whirlwind.
- **Mapping a controller** asks only for the buttons it does not know yet, or for all of them if the old answers were mixed up.

**What is different from before**
- Running, jumping and dashing are the same as before (`same_moves_test`).
- Skills have files of their own in `data/katana/` (`SkillCut`), like the cuts.

**Files**
- Created: `scripts/player/skill_cut.gd`, `scripts/player/states/skill_state.gd`, `dash_slash.gd`, `whirlwind.gd`, `data/katana/wind_blade.tres`, `dash_slash.tres`, `whirlwind.tres`, `tests/skill_combo_test.gd`.
- Renamed: `scripts/player/states/skill.gd` is `wind_blade.gd`, `scripts/spirit_slash.gd` is `wind_wave.gd`.
- Edited: `project.godot`, `scripts/controls.gd`, `scripts/skills.gd`, `scripts/world/ronin_rooms.gd`, `scripts/player.gd`, `scripts/player/`, `scripts/player_effects.gd`, `scripts/enemy_tactical.gd`, `scripts/components/`, `scripts/lab/`, `scenes/player.tscn`, `ui/`, and every text that said Ki.

**By hand:** ten minutes in the test room, listed in [docs/COMBAT_UPGRADE.md](../COMBAT_UPGRADE.md).

## The combat upgrade, stage 5: normal enemies, then bosses (1 January 2027, branch `combat-upgrade`)

**What is new**
- **Every ordinary enemy can be launched,** hit in the air and slammed, the armoured oni guards and the ghosts too. Whoever flies cannot attack.
- **They lie down and get up:** 0.4 s from the first touch of the ground, and nothing can strike them in that time. They can be launched again only when they stand.
- **Guardians** (all twenty-one) can be launched while their stagger bar is full: once, and with that the bar is empty. Arrows over the head show the moment. The heavy ones fly lower (`Launch Share` in `bosses/*.tres`).
- **The named thieves** can be launched while they reel from a parry or an Iaido Strike.
- **One script for every flight:** `scripts/components/tumble.gd`, the node `Tumble` in the scene of the enemies and in that of the guardians. Up, down, lying, getting up, with every number in the Inspector.
- **Poses** for all of them: bent over in the air, flat on the ground, and getting up in three steps.
- **The test room** has every enemy, every guardian and every thief on two keys (5 and 6), and a third one lets them fight back (7). Nobody dies there.

**What is different from before**
- **The stagger bar** opens a guardian for as long as before (2.6 s, the Kappa 3.4). On the Ronin's path plain cuts and dashes fill it with only 60% of what they did, on the Master's with half (`shaken` in `scripts/world/ronin_path.gd`); a parry, an Iaido Strike, a skill and a secret art fill it as before. When the time is over, or after the landing, the bar is empty.
- **Running through a guardian again and again** was the strongest way to beat one. Now it is answered like the dance on its head, with the shout, and so is cutting away without a pause. A dash through a blow that is really coming stays a fair dodge.
- **Their eyes:** a guardian whose blow goes forward follows the ronin with his eyes for two thirds of the warning. Before, it chose its side when the warning began, and whoever slipped behind it at once was safe.
- None of the two on the Traveller's path.
- The attacks and phases of the guardians are the same.
- **Lord Kurogane** has 78 points of health instead of 90. Three cuts have been worth 3.5 points instead of 4 since stage 2, and his fight is the longest of all: it takes as many combos as in version 2.8 again.
- The sign in the Moonlit Clearing says what the gold bar is for.
- **A crash on the road is gone.** When a swinging log (or a jet of fire, an icicle or a will-o'-the-wisp) struck him from in front in the middle of a plain cut, the game looked for the blade of the trap, found a function instead and stopped with a script error. This has been so since version 2.5 (`meets()` in `scripts/player/combat_feel.gd`).
- **A harmless error at the start is gone,** too: a file with a controller mapping from before the skills had buttons made the engine complain once (`load_controls()` in `scripts/controls.gd`).
- **The Windows key** only takes the one key with it that is pressed together with it (Win+Shift+S must not make him dash). Before, no button worked as long as the game believed that it was down, not even one of the controller, and Windows sometimes keeps its release to itself.

**How hard are the guardians now?** For whoever fights fairly, as hard as before: the bot that parries and dodges won 136 of 208 fights in stage 4 and wins 140 now. The blind one, which knows only three cuts and a dash through the guardian, won 68 of 126 and wins 34.

**Files**
- Created: `scripts/components/tumble.gd`, `scripts/launch_mark.gd`, `tests/launch_test.gd`, `tests/lab_foes_test.gd`.
- Edited: `scripts/player.gd`, `scripts/controls.gd`, `scripts/enemy_tactical.gd`, `samurai_enemy.gd`, `champion.gd`, `samurai_enemy_visual.gd`, `pixel_figure.gd`, `boss_profile.gd`, `boss_hazard.gd`, `projectile.gd`, `room.gd`, `main.gd`, `scripts/bosses/` (the shared script, those that move by rules of their own, and the figures), `scripts/components/` (`hit_data.gd`, `hurtbox.gd`, `health.gd`), `scripts/player/states/dash.gd`, `dash_slash.gd`, `whirlwind.gd`, `scripts/lab/`, `ui/interface.gd`, `ui/health_frame.gd`, `scenes/enemy_tactical.tscn`, `scenes/bosses/samurai_boss.tscn`, nine files in `bosses/`, and the tests.

**By hand:** fifteen minutes in the test room, listed in [docs/COMBAT_UPGRADE.md](../COMBAT_UPGRADE.md).

## Version 2.9: the combat upgrade, stage 6: hit feel, sounds and controllers (2 January 2027)

With this stage the combat upgrade is complete. Its six stages together are version 2.9. The branch `combat-upgrade` went into `main` on the same day, and version 2.9 is the first exported game since 2.4.

**What is new**
- **A blow stops only the two who fight.** The ronin and the foe he has struck stand still for 0.05 s (0.1 s for the launcher, the slam and the last cut of a combo), and everything around them goes on. Until now the whole game slowed down. The same goes for guards, walls, crossed blades, wounds and perfect parries (the table is in [docs/COMBAT_UPGRADE.md](../COMBAT_UPGRADE.md)). *Freeze on blows* in the settings turns it off.
- **No press is lost in that time,** and both go on in the same frame, with all their clocks.
- **Two new sounds:** the launcher (rising steel and wind) and the slam (a deep drum and breaking stone). Every other cut sounds a little higher or lower than the one before it. Which sound a blow makes, how loud and how high, is in its file in `data/katana/`.
- **The camera shakes a little for the launcher and the slam.** Other cuts, guards, crossed blades and parries leave it still; they used to push it. The setting is called *Camera shake* now.
- **Sparks** burst along the way of the blade, with a crimson edge, and slow down in the air.
- **Menus ask for actions of the Input Map,** never for the number of a button. Whoever puts "back" or "pause" on other buttons finds them there.
- **The test room** shows how long the last stop was.

**What is different from before**
- **A perfect parry** holds both for 0.18 s. Before, the whole game ran in slow motion for 0.22 s.
- **The dash** still holds the whole world for its first two frames. Without that it would feel different, and running, jumping and dashing have to stay as they are (`same_moves_test`).
- **The warnings of a guardian** (marks on the ground, the signs over its head) wait while it is held, so a blow never makes them come sooner. What already flies goes on.
- **A guardian notices every dash that goes right through it,** once for each dash. In stage 5 only a dash whose blade had struck it counted for the shout. For a tenth of a second after every blow a guardian is safe, and a quick dash behind a cut falls into that time.
- **The safety after a blow** lasts exactly as long as its number says. A rounding error made it one frame longer now and then.

**How hard are the guardians now?** For whoever fights fairly, as hard as before: the bot that parries and dodges won 140 of 208 fights in stage 5 and wins 141 now. The blind one, which knows only three cuts and a dash through the guardian, won 34 of 126 and wins 19. Seven other patterns, each played again and again without looking, win 22 of 140 together, as in stage 5.

**Files**
- Created: `scripts/components/hit_freeze.gd`, `audio/launch_hit.wav`, `audio/slam_hit.wav`, `tests/hit_freeze_test.gd`.
- Edited: `scripts/player.gd`, `scripts/main.gd`, `scripts/player/` (`combat_feel.gd`, `katana_cut.gd`, `skill_cut.gd`, `scarf.gd`, `states/dash.gd`, `parry.gd`, `rising_cut.gd`, `falling_cut.gd`), `data/katana/`, `scripts/player_effects.gd`, `scripts/sound.gd`, `scripts/components/` (`hit_data.gd`, `hitbox.gd`, `health.gd`), `scripts/bosses/samurai_boss.gd`, `boss_attack.gd`, `night_attack.gd`, `scripts/boss_hazard.gd`, `enemy_spore.gd`, `earth_wave.gd`, `kunai.gd`, `scripts/arts/`, `scripts/lab/`, `ui/interface.gd`, `ui/screen_tint.gd`, `scenes/player.tscn`, `enemy_tactical.tscn`, `bosses/samurai_boss.tscn`, `tools/generate_samurai_audio.gd`, and the tests that knew the old stop.

**By hand:** ten minutes in the test room, listed in [docs/COMBAT_UPGRADE.md](../COMBAT_UPGRADE.md).
