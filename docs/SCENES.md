# How the game is put together

Godot 4.7.2, GDScript, Compatibility renderer, 1280×720. One script per job, connected by signals; tuning lives in exported variables and resources.

## Autoloads

| Autoload | Job |
| --- | --- |
| `Progress` (`scripts/progress.gd`) | The only owner of saved data: save schema 6, settings, skills, flags, migration of older saves, and the no-save boss-rush mode. |
| `Sound` (`scripts/sound.gd`) | Plays effects, cross-fades music, loops ambience. A missing file is skipped quietly. |
| `Controls` (`scripts/controls.gd`) | The input map and its defaults (PS4 layout), prompts for whichever device was used last (PlayStation symbols on a pad), keyboard and controller rebinding, the stick dead zone, vibration, controller hot-plugging and "Map your controller"; all saved in `user://controls.cfg`. |

## Scenes

- **`scenes/main.tscn` + `scripts/main.gd`** run the session: title, rooms, death screen, guardian intros (dialogue, name card, camera pan), rewards, the ending cutscene, and the boss rush.
- **`scenes/room.tscn` + `scripts/room.gd`** build one room from data in `scripts/world/ronin_rooms.gd` (with the words and regions of `scripts/world/ronin_world.gd`): terrain, hazards, platforms, enemies, interactables, the arena gates and the guardian. The room also answers questions about itself: ice grip, wind, a safe floor, collapsing floor, darkness. There are two answers about the wind: `wind_at()` is the push that moves the ronin, and `air_at()` adds a light breeze for everything that is only drawn (banners, flags, reeds, grass, bamboo, lanterns, dust).
- **`scenes/player.tscn`** is the Old Ronin:
  - `Player` (`scripts/player.gd`): the body, movement helpers, Spirit (in the code still `ki`) and skills.
  - `StateMachine` with one node and one script per state in `scripts/player/states/`: Idle, Run, Jump, Fall, Dash, WallSlide, HeavyAttack, Parry, Hurt and Dead, since version 2.4 RisingCut, FallingCut, Throw (the kunai), Heal, GroundSlam and Glide, since version 2.7 Art (the ten secret arts), and since the combat upgrade Cut1, Cut2 and Cut3 (the ground combo) AirCut1, AirCut2 and AirCut3 (the air combo) and WindBlade, DashSlash and Whirlwind (the three skills, on the shared `skill_state.gd`). `player_state.gd` decides which of them a button starts: `aimed_cut()`, `next_cut()`, `_skill_move()` and `_heavy_move()` look at whether he aims up or down, whether he is in the air and which skills he knows. The aim belongs to the press (`Player.aim_of()`): it still counts if the press had to wait, and up or down may come a moment after the button (`Aim Grace`).
  - Shared components (below): `Health`, `Hurtbox`, and a `Katana` hitbox.
  - `CombatFeel` (`scripts/player/combat_feel.gd`, version 2.5): what a blow feels like in his hands and on his body. The recoil, the ring on a guard or a wall, crossed blades and wounds, with all their numbers in one place.
  - `Visual` (an `AnimatedSprite2D` with `ronin_visual.gd`) and `Effects`. The states say what he does; `ronin_visual.gd` chooses the frame: strides from the ground covered (so his feet never slide), the air poses from the speed of the rise or fall. In a cut on the run it chooses twice: the row of the sheet from the time of the cut, the column from the ground covered.
  - `Effects` (`scripts/player_effects.gd`) draws the slash, its mark, sparks and wounds. The shapes come from `scripts/player/blade_art.gd`, which knows only geometry: the crescent is stretched until it fills the katana's hitbox, so what is seen is what cuts.
  - `Scarf` (`scripts/player/scarf.gd`): two tails of simulated cloth. It reads the ronin's movement and the wind and never changes them. Its colour shows whether the dash is ready.

  The order inside one physics frame: timers and early presses (`player.gd`) → the current state sets the velocity and the animation → wind → corners and ledges that were clipped by a few pixels → `move_and_slide()`.
- **`scenes/enemy_samurai.tscn`** is an enemy. `scripts/samurai_enemy.gd` holds its behaviour and `scripts/samurai_enemy_visual.gd` draws it. Each enemy type is a profile in `enemies/*.tres`.
- **`scenes/bosses/samurai_boss.tscn`** is the base guardian. The five guardian scenes inherit it and set their own script, profile (`bosses/*.tres`) and visual.

## The three paths (`scripts/world/ronin_path.gd`)

`RoninPath` is one table: for each path the seals and breaths he starts with, and by how much foes and guardians are stronger, quicker and more patient. `Progress.path()` says which one is chosen. Whoever needs a number asks the table (`RoninPath.info(Progress.path())`); nobody keeps a copy. A foe gets a copy of its profile with the numbers of the path (`RoninPath.foe()`), so the file in `enemies/` is never changed. **To make the whole game harder or easier, change this table.**

## Skills (`scripts/skills.gd`)

`RoninSkills` is one table with every skill: its name, its buttons, its text, its icon and the guardian who teaches it. The stones, the rewards, the card, the Skills page and the HUD all read it. **To add a skill:** add a line to `TABLE` and `ORDER`, an icon to `ICONS`, a stone to a room in `ronin_rooms.gd` (or a guardian to `FROM_BOSS`), and the move itself as a state. A skill that is paid with Spirit extends `SkillState` and keeps its numbers in a `SkillCut` file in `data/katana/`.

## Secret arts (`scripts/arts.gd`)

`RoninArts` is one table with the ten arts and the ten yokai who teach them: names, texts, icons, the room of each yokai and the night gate that leads there. Nothing of its own is saved for what he knows: a yokai that has fallen taught him (`known()`). Only the three he wears are kept (`Progress.arts`).
- One button, three places: `Player.aim_of()` tells whether up or down was held, `RoninArts.slot()` which place that is.
- The state `Art` (`scripts/player/states/art.gd`) has three parts: the wind-up, the moment it happens (only now it costs Spirit), and a recovery that a dash or a jump cuts short. All numbers of all ten are there, for the Inspector.
- What an art leaves in the world extends `ArtEffect` (`scripts/arts/art_effect.gd`): it moves, cuts and draws itself, and goes on without him.
- `ui/arts_page.gd` is the page, `arts_panel` in `interface.gd` the small panel with the three he wears.
- **To add one:** a line in `TABLE`, `ORDER` and `ICONS`, a script in `scripts/arts/`, its numbers in `art.gd`, and somebody who teaches it.

## Omamori (`scripts/omamori.gd`)

An omamori is a small resource file in `data/omamori/`: its name, how many cords it costs, its text and the numbers it changes. Every number does nothing at its default, so a file only sets what its omamori is for.
- `Progress.worn` lists those he wears. `Omamori.together()` adds them up into one, and the ronin's states read only that one (`player.omamori.reach`, for example). No state knows which charms exist.
- `Player.cords()` is how many cords he has: `First Cords`, and `Cords Per Guardian` for each guardian beaten.
- `ui/omamori_page.gd` is the page. Main opens it at a shrine, where he can change them, or from the pause menu, where he can only look.
- **To add one:** a file in `data/omamori/`, its id in `ORDER`, a sign in `SIGNS`, a `"charm"` line in a room of `ronin_rooms.gd` and its text in `ronin_world.gd`. If it changes something new, add a number to `Omamori` and read it where it matters.

## Combat components (`scripts/components/`)

- **`HitData`** describes one blow: damage, direction, knockback, stagger, guard break, whether it can be parried, whether it pierces dash invulnerability, how fast it sends a foe up (`launch`), how long it keeps one from falling that is already in the air (`hang`), how fast it drives one down (`drive`), whether he ran right through the foe with it (`through`), how long it freezes one (`chill`), whether it pushes everybody away from him and not only forwards (`outward`), whether it waits for a foe that is still safe after the blow before (`patient`), whether it strikes only living foes and no lantern or bell (`foes_only`), whether it merely passes by without provoking a guard (`passing`), and its source.
- **`Hitbox`** (an Area2D) is an attack shape that can be switched on. It strikes each hurtbox once per activation. The katana's hitbox also looks for other blades (the group `blades`): a sword in the middle of its swing, an arrow in the air.
- **`DeliveryHurtbox`** is the only way damage enters an actor. It asks the actor, in order: parry? crossed blades? guard? accepting hits? invulnerable? armour? Only then does it pass damage to `CourierHealth`. It answers what became of the blow (landed, blocked, parried, clashed...), and the player decides from that answer what he feels: a push, a ring, or crossed blades.
- **`Tumble`** is the flight of somebody who is launched: up, held by the blows of the air combo, driven down by a slam, lying, getting up. Enemies and guardians have the same node; whether somebody may be launched at all is his own business (`can_be_launched()`). `take()` hands it a blow, `step()` moves it on, and its owner asks `tumbling()` and `grounded()`. Every number is in the Inspector.
- **`HitFreeze`** holds its owner still for a moment when a blow lands: the ronin, every enemy and every guardian has one. `Player.freeze(seconds, [who])` says for how long and whom; the numbers come from the blow. It switches its owner off at the end of that frame and on again afterwards, for both of them in the same frame, so the clocks of the two never drift apart. The ronin's buttons are read all the same. The world itself goes on. (Only a dash still holds the whole world for its first two frames: `_hold_world()` in `main.gd`.)
- **`DeliveryStrike`** is an enemy or guardian strike box. A parried strike tells its owner through `on_parried()`, a crossed one through `on_clash()`.

**One cut, from the key to the push:** the press goes into the `PressMemory`, and the state he is in answers it with the next cut (`Cut1` to `Cut3`, in the air `AirCut1` to `AirCut3`) → that state reads its `KatanaCut` file and switches the hitbox on → the hitbox finds a hurtbox or another blade, or the state finds a wall → the hurtbox answers → `player.gd` lets the two of them stand still for a moment (`HitFreeze`) and gives Spirit, `CombatFeel` plays the sound that the cut's file names, `CombatFeel` throws him back if a guard or a wall turned the blade (`recoil()`), and the enemy is thrown by the cut's knockback divided by its own weight → `Effects` leaves the mark, the room the ink.

## Guardians (`scripts/bosses/`)

`samurai_boss.gd` (`SamuraiBoss`) runs the shared lifecycle:
- dormant → intro → idle → telegraph (0.4–0.8 s) → attack → recover, with phase changes at health thresholds;
- **the rhythm** (version 2.5): two or three attacks in a string with only a short pause between them (`_recover()`), then the opening (`_open()`): it stands there out of breath, and whatever it left behind is put out. A parry opens it at once (`break_string()`). The numbers are in each profile, group *Rhythm*. `step_rest()` moves it during the opening, `on_rest()` clears what its script left behind, and its figure draws the pose;
- **the path** (version 2.6): `string_length()` adds the attacks of the player's path to every string, `quickness()` multiplies the phase, the path and the last stand, `heavy()` names the blows that cost two seals (`heavy_mark.gd` paints the red mark), `turns_aside()` knocks a kunai away;
- the stagger bar (`add_stagger()`): full, the guardian reels (`staggered`), and it may be launched once (`can_be_launched()`, then the node `Tumble`). `_steady()` puts it back on its feet, with an empty bar. `launch_mark.gd` draws the arrows over its head;
- the answers to a trick that is tried again and again: `_provokes()` weighs every blow, `_look_up()` adds the last five seconds and begins the shout; `eyes_share` says how long its eyes follow the ronin during a warning (attacks with the tag `eyes`);
- a death animation.

Each boss script only supplies its attack list, timings, warnings and signature moves.
- Guardians: `kagemaru.gd`, `tetsu_oni.gd`, `chochin.gd`, `yukiko.gd`, `kurogane.gd`.
- Side-area mini-bosses (version 2.1): `jorogumo.gd`, `karasu_tengu.gd`, `kappa.gd`, `kamaitachi.gd`, `wanyudo.gd`.
- Behind the black mirror (version 2.6): `kage.gd`. He reads the ronin's state machine (`ECHOES`): the technique used last is the likeliest answer. `kage_visual.gd` plays the ronin's own sprite sheets.

- The night parade (version 2.7): ten yokai that share a layer of their own. `night_yokai.gd` keeps their moves in two small tables (`timing`: warning, blow, recovery; `moves()`: words, sound, tags, whether it can be parried and whether it is heavy) and has the helpers they all need. `night_attack.gd` adds ten kinds of danger to `boss_attack.gd` (thrown in an arc, a disc that returns, needles, foxfire, bolts, waves, hands, gusts, whatever runs along the floor, currents). `night_figure.gd` adds what their figures share. Then each has one script and one `_visual.gd`. `tools/generate_night_parade.gd` writes their profiles, looks and scenes from one table.

A guardian leaves a skill (`RoninSkills.FROM_BOSS`). A yokai teaches a secret art (`RoninArts.of_boss()`). A mini-boss leaves a gift instead (`Progress.REWARD_FROM_BOSS`: an extra health seal or 25 more Spirit).

Attacks that leave the guardian's body are `boss_attack.gd` nodes: kunai, shockwave, falling objects, spikes, wisps, blasts, breath, smoke and fire. Each shows a mark on the exact spot it will hit before it can hurt. Helpers: `shadow_clone.gd`, `bride_lantern.gd`, `ice_pillar.gd`.

## Named thieves (`scripts/champion.gd`)

A champion is an ordinary enemy (`samurai_enemy.gd`) with a name, a health bar and a list of moves (`MOVES`). Between two moves he walks (`_stalk()`), picks one that fits the distance (`_choose()`), announces it (`_announce()`) and does it (one function for each move, `_act_…`). `STRINGS` says how many he strings together before he stands open. Who he is, what he wears and whose letter he carries is in `RoninQuests.CHAMPIONS`. `champion_visual.gd` dresses him.

## World pieces (`scripts/world/`)

- `ronin_rooms.gd`: every room, as plain data, one function for each region and one for the trials. The comment at the top explains every key of a room, and how far the ronin can jump.
- `ronin_world.gd`: the regions, their colours, every line of text, the objectives.
- `ronin_quests.gd`: what there is to do beside the road (thieves, letters, trials, Jizō). Each thing done is one flag in the save.
- `night_sky.gd`: the ten arenas of the night parade, drawn as one picture each behind the fight. Their rooms are in `ronin_rooms.gd` like all others (`_arena()`), their gates are doors of the kind `night`.
- `road_trap.gd` and `traps/`: the moving things on the road. A room lists them as `[kind, place, {options}]`; the comment at the top of each script names its options. **To add one:** a script in `traps/` that extends `RoadTrap` (`build()`, `tick()` and `paint()` are its own), its kind in `TRAPS` in `scripts/room.gd`, and a line in a room.
- `landmarks.gd`: the great pieces of scenery, drawn by `world_details.gd`. `scenery.gd` knows how wide each one stands, so nothing floats.
- `hidden_cave.gd`: a rock face that fades when he steps behind it. `mirror_lake.gd`: the water behind the mirror.
- The **master's stones** are objects of the kind `stone` in that data; the third entry is the skill. `main.gd` teaches it as he passes (`_learn_from_stone()`), and once more when he leaves the room or loads an older save (`Progress.learn_stones()`), so none can be missed.
- `breakable_wall.gd`: cracked walls (solid, closing a charm's alcove) and covers (hiding a passage). Three cuts break one, or one Iaido Strike. A broken wall is saved as a `wall_<id>` flag.
- `crumble_platform.gd`: floors that give way under the ronin, or when a guardian brings them down.
- `ambient_life.gd`: the animals, fireflies, foxfire and embers, seeded per room. Each animal has a habit while nothing frightens it (`LifeArt.HABITS`) and its own way to flee. Decoration only.
- `undergrowth.gd`: the small plants at his feet. Each is a small spring: the wind and whoever walks by push it, and it swings back. A cut leaves a stub until the room is entered again. `traces.gd`: footprints, breath, whirled leaves. Both are decoration only: no body, no reward.
- `room_gates.gd`: what the exits, the barriers of a duel and the spikes look like. What stops or hurts him is made by `room.gd`.
- `ronin_faces.gd`: everybody on the scroll "Faces of the road", with their tales. How it went is kept in `Progress.records` (`meet_foe()`, `fall_to()`, `beat_foe()`); `main.gd` calls these when a duel begins and ends.

## Pictures (`art/`)

Since version 2.8 the road is made of painted pictures. They are painted once by the scripts in `tools/`, saved as PNG files, and only loaded by the game.

| Folder | What | Painted by | Laid by |
| --- | --- | --- | --- |
| `art/ground/` | the ground of each land, its edge, its cliffs, ledges, floors, what lies buried | `generate_ground_art.gd` | `scripts/world/ground_art.gd`, `terrain.gd` |
| `art/land/`, `art/night/` | sky, clouds, mountains, forests, villages, halls; the arenas of the night parade | `generate_landscape_art.gd`, `generate_night_art.gd` | `scripts/background.gd`, `night_sky.gd` |
| `art/scenery/` | houses, gates, trees, lanterns, shrines, doors, traps | `generate_scenery_art.gd`, `_house_`, `_nature_`, `_wayside_`, `_place_`, `_trap_art.gd` | `scripts/world/scenery_art.gd`, `world_details.gd`, `landmarks.gd`, `interactable.gd`, `traps/` |
| `art/plants/`, `art/life/`, `art/people/` | small plants, animals, travellers | `generate_plant_art.gd`, `_life_`, `_people_art.gd` | `undergrowth.gd`, `life_art.gd`, `interactable.gd` |
| `art/blows/` | everything that flies, falls or rises in a fight | `generate_missile_art.gd`, `generate_force_art.gd` | `scripts/blow_art.gd` |
| `art/faces/` | the scroll and the portraits on it | `generate_scroll_art.gd` (with graphics: it photographs the figures) | `ui/faces_page.gd` |
| `art/story/` | the title, the letter before the journey, the four pictures of the ending | `generate_story_art.gd` | `ui/title_stage.gd`, `ui/story_picture.gd`, `ui/cutscene.gd` |

- **One dot** of the land is two screen pixels; one dot of a living thing, or of a blow, is one. Light falls from the upper left. The lowest row of a picture is the foot of the piece.
- The brushes are shared: `pixel_canvas.gd` (dots, lines, shapes), `land_painter.gd` (mountains, clouds, houses; what leaves one side comes in at the other), `scenery_tool.gd` (stone, timber, tiles, thatch, and the looks under snow and after the fire), `blow_tool.gd` (solid and glowing bodies, every direction of a flight).
- **To change a picture:** change its function and run its tool, for example `<engine> --headless --path . --script res://tools/generate_house_art.gd -- --only=pagoda`, then import. Or paint the PNG by hand; only its size has to stay.
- **To add a piece of scenery:** a function in one of the painters, its file name in `SceneryArt.ART`, its width in `scripts/world/scenery.gd` (so that it cannot float), a line in `world_details.gd`, and a place for it in `ronin_rooms.gd`.
- **How a figure is drawn:** a `_visual.gd` names its parts one after another: `P` (a flat part), `L` (a limb), `C` (something round), `R` (a rectangle), and `DP`, `DL`, `D`, `DR` for details without an outline. `PixelFigure` cuts each into triangles at once, and `_flush()` hands all of them to the graphics card in two pieces, the outline and the fill. The five tones, the light on the edges and the cuts are made by `art/character.gdshader`.
- **How a figure shows its wounds:** `PixelFigure.wear` grows with the health that is lost. In a `_visual.gd`, `worn(&"horn",.6,at,colour)` answers whether the piece has come off at 60 % of the damage; the moment it does, its splinters fly.

## Interface (`ui/`)

- `interface.gd` holds the menus (title, pause, settings, key bindings, map, dialogue, death screen, boss rush results, completion) and the HUD.
- Drawn parts: `ronin_hud.gd` (health seals and how they crack, Spirit, the moves that cost it and their buttons), `skill_card.gd` (the card of a new skill), `skills_page.gd` (the Skills page), `omamori_page.gd` (the Omamori page), `journal_page.gd` (the Journal), `faces_page.gd` (the scroll "Faces of the road"), `path_sign.gd` (the brush sign of a path), `key_line.gd` (a line of text with key caps in it), `boss_card.gd`, `kanji_flash.gd`, `story_picture.gd` (one painted picture of the story, and the little that moves in it), `cutscene.gd` (the ending), `region_card.gd`, `map_view.gd`, `prompt_bar.gd`, `screen_tint.gd` (the edges of the screen: dark when he is struck, red on his last seal), `title_stage.gd` (the painted title), `title_ronin.gd` (the ronin and his scarf on the title screen) and `motion_panel.gd` (F3: state, speed, timers, dash and wind).

## Collision layers

1 terrain · 2 player body · 4 enemy body · 8 player hurtbox · 16 enemy hurtbox · 32 player attack · 64 enemy attack · 128 hazards · 256 interactables · 512 moving platforms (and ice pillars) · 1024 the floor only guardians stand on.
