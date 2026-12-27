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
- **`scenes/room.tscn` + `scripts/room.gd`** build one room from data in `scripts/world/ronin_world.gd`: terrain, hazards, platforms, enemies, interactables, the arena gates and the guardian. The room also answers questions about itself: ice grip, wind, a safe floor, collapsing floor, darkness. There are two answers about the wind: `wind_at()` is the push that moves the ronin, and `air_at()` adds a light breeze for everything that is only drawn (banners, flags, reeds, grass, bamboo, lanterns, dust).
- **`scenes/player.tscn`** is the Old Ronin:
  - `Player` (`scripts/player.gd`): the body, movement helpers, Ki and skills.
  - `StateMachine` with one node and one script per state in `scripts/player/states/`: Idle, Run, Jump, Fall, Dash, WallSlide, Attack, HeavyAttack, Parry, Hurt, Dead and Skill (the Spirit Slash), and since version 2.4 RisingCut, FallingCut, Throw (the kunai), Heal, GroundSlam and Glide. `player_state.gd` decides which of them a button starts: `_cut_for()`, `_skill_move()` and `_heavy_move()` look at whether he aims up or down, whether he is in the air and which skills he knows. The aim belongs to the press (`Player.aim_of()`): it still counts if the press had to wait, and up or down may come a moment after the button (`Aim Grace`).
  - Shared components (below): `Health`, `Hurtbox`, and a `Katana` hitbox.
  - `Visual` (an `AnimatedSprite2D` with `ronin_visual.gd`) and `Effects`. The states say what he does; `ronin_visual.gd` chooses the frame: strides from the ground covered (so his feet never slide), the air poses from the speed of the rise or fall.
  - `Scarf` (`scripts/player/scarf.gd`): two tails of simulated cloth. It reads the ronin's movement and the wind and never changes them. Its colour shows whether the dash is ready.

  The order inside one physics frame: timers and early presses (`player.gd`) → the current state sets the velocity and the animation → wind → corners and ledges that were clipped by a few pixels → `move_and_slide()`.
- **`scenes/enemy_samurai.tscn`** is an enemy. `scripts/samurai_enemy.gd` holds its behaviour and `scripts/samurai_enemy_visual.gd` draws it. Each enemy type is a profile in `enemies/*.tres`.
- **`scenes/bosses/samurai_boss.tscn`** is the base guardian. The five guardian scenes inherit it and set their own script, profile (`bosses/*.tres`) and visual.

## Skills (`scripts/skills.gd`)

`RoninSkills` is one table with every skill: its name, its buttons, its text, its icon and the guardian who teaches it. The stones, the rewards, the card, the Skills page and the HUD all read it. **To add a skill:** add a line to `TABLE` and `ORDER`, an icon to `ICONS`, a stone to a room in `ronin_world.gd` (or a guardian to `FROM_BOSS`), and the move itself as a state.

## Combat components (`scripts/components/`)

- **`HitData`** describes one blow: damage, direction, knockback, stagger, guard break, whether it can be parried, whether it pierces dash invulnerability, how high it throws an ordinary enemy (`launch`) or holds one up that is already in the air (`hold_up`), how long it freezes one (`chill`), whether it merely passes by without provoking a guard (`passing`), and its source.
- **`Hitbox`** (an Area2D) is an attack shape that can be switched on. It strikes each hurtbox once per activation.
- **`DeliveryHurtbox`** is the only way damage enters an actor. It asks the actor, in order: parry? guard? accepting hits? invulnerable? armour? Only then does it pass damage to `CourierHealth`.
- **`DeliveryStrike`** is an enemy or guardian strike box. A parried strike tells its owner through `on_parried()`.

## Guardians (`scripts/bosses/`)

`samurai_boss.gd` (`SamuraiBoss`) runs the shared lifecycle:
- dormant → intro → idle → telegraph (0.4–0.8 s) → attack → recover, with phase changes at health thresholds;
- a stagger meter that opens a free-hit window when full;
- a death animation.

Each boss script only supplies its attack list, timings, warnings and signature moves.
- Guardians: `kagemaru.gd`, `tetsu_oni.gd`, `chochin.gd`, `yukiko.gd`, `kurogane.gd`.
- Side-area mini-bosses (version 2.1): `jorogumo.gd`, `karasu_tengu.gd`, `kappa.gd`, `kamaitachi.gd`, `wanyudo.gd`.

A guardian leaves a skill (`RoninSkills.FROM_BOSS`). A mini-boss leaves a gift instead (`Progress.REWARD_FROM_BOSS`: an extra health seal or 25 more Ki).

Attacks that leave the guardian's body are `boss_attack.gd` nodes: kunai, shockwave, falling objects, spikes, wisps, blasts, breath, smoke and fire. Each shows a mark on the exact spot it will hit before it can hurt. Helpers: `shadow_clone.gd`, `bride_lantern.gd`, `ice_pillar.gd`.

## World pieces (`scripts/world/`)

- `ronin_world.gd`: every room, region, door, shrine, stone and line of text, as plain data.
- The **master's stones** are objects of the kind `stone` in that data; the third entry is the skill. `main.gd` teaches it as he passes (`_learn_from_stone()`), and once more when he leaves the room or loads an older save (`Progress.learn_stones()`), so none can be missed.
- `breakable_wall.gd`: cracked walls (solid, closing a charm's alcove) and covers (hiding a passage). Three cuts break one, or one Iaido Strike. A broken wall is saved as a `wall_<id>` flag.
- `crumble_platform.gd`: floors that give way under the ronin, or when a guardian brings them down.
- `ambient_life.gd`: birds, fireflies, butterflies, frogs, foxfire, hares and embers, seeded per room. Decoration only.

## Interface (`ui/`)

- `interface.gd` holds the menus (title, pause, settings, key bindings, map, dialogue, death screen, boss rush results, completion) and the HUD.
- Drawn parts: `ronin_hud.gd` (health seals, Ki, the moves that cost Ki and their buttons), `skill_card.gd` (the card of a new skill), `skills_page.gd` (the Skills page), `key_line.gd` (a line of text with key caps in it), `boss_card.gd`, `kanji_flash.gd`, `cutscene.gd`, `region_card.gd`, `map_view.gd`, `prompt_bar.gd`, `screen_tint.gd`, `title_stage.gd`, `title_ronin.gd` (the ronin and his scarf on the title screen) and `motion_panel.gd` (F3: state, speed, timers, dash and wind).

## Collision layers

1 terrain · 2 player body · 4 enemy body · 8 player hurtbox · 16 enemy hurtbox · 32 player attack · 64 enemy attack · 128 hazards · 256 interactables · 512 moving platforms (and ice pillars) · 1024 the floor only guardians stand on.
