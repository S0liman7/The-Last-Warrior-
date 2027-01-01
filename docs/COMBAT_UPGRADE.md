# The combat upgrade

The goal is **one combo that goes from the ground into the air and back down**: hit the enemy on the ground, launch it and rise with it, keep hitting in the air, use a skill, then slam down.

It is built in six stages on the Git branch `combat-upgrade`. Each stage is played by hand before the next one begins. The branch `main` stays as it is until the whole upgrade is accepted.

| Stage | What | State |
| --- | --- | --- |
| 1 | A test room: a dummy that never dies, visible hitboxes, the ronin's state and Spirit on the screen | done |
| 2 | State machine, attack data and the ground combo | built, to be tried by hand |
| 3 | Launcher, air combo and slam, tried on the dummy | |
| 4 | The Spirit bar and the three skills | |
| 5 | Normal enemies, then bosses | |
| 6 | Hit feel, sounds and controllers | |

## Stage 1: the test room

**The way in.** Press F5 and choose *Combat Test Room* on the title (on a controller: left from the menu). Or open `scenes/combat_lab.tscn` in Godot and press F6. **The way out:** Esc, then *Leave the test room*.

The room runs inside the real game, so a blow that works here works on the road. Nothing is saved: the journey is put aside when the room opens and comes back when it closes. The released game does not offer the room.

| Key | What it does |
| --- | --- |
| 1 | the boxes on and off |
| 2 | the dummy back to its place |
| 3 | the Spirit bar full, or empty |
| 4 | slow motion (a quarter of the speed) on and off |
| Esc | pause, and leave |

**The boxes**

| Colour | Meaning |
| --- | --- |
| red | his blade is out: whoever this box touches is struck |
| orange | an enemy's blade |
| blue | a body that can be struck |
| grey | the same body while nothing can strike it (just after a blow, or during a dash) |
| white | the body that stands on the ground and stops at walls |

A blade is out for a few hundredths of a second, so its box leaves a thin outline for a moment.

**The panel** shows the name of his state in the code, the move, which of its three parts is running (start-up, active, recovery) and how long each lasts, his Spirit, his speed and height, the last blow on the dummy with its damage (his first cut is 100%), the combo, and his last moves. The same name stands over his head: yellow is start-up, red is active, blue is recovery.

**To try by hand** (about five minutes; the PS4 button stands behind the key)

1. F5, then *Combat Test Room* on the title.
2. Walk to the dummy with D and press J (Square) three times. Three red boxes, three numbers, and Spirit rises by 8 each time.
3. Press 3: the Spirit bar is full. Press U (L1): the Spirit Slash, whose box flies.
4. W + J (up + Square): the Rising Cut. Press J again in the air. Then jump with Space (Cross) and press S + J (down + Square): the Falling Cut.
5. Hold K (Triangle) and let go: the Iaido Strike. L (R1): the parry. Shift (Circle): during the dash he is grey, because nothing can strike him.
6. Press 4 and cut again: in slow motion the name over his head is yellow, then red, then blue.
7. Press 1 to hide the boxes, 2 to put the dummy back.
8. Esc, *Leave the test room*. *Continue* still leads to the saved journey.

![The third cut in the test room](combat-upgrade/1-test-room.png)

**The files**

- `scripts/lab/combat_lab.gd`: opens and closes the room, its keys, the combo and the list of moves.
- `scripts/lab/box_view.gd`: draws the boxes. It asks the room every physics frame and changes nothing.
- `scripts/lab/lab_panel.gd`: draws the panel.
- `scripts/lab/lab_dummy.gd`, `scenes/lab_dummy.tscn`: the dummy, whole again after every blow.
- `scripts/world/ronin_rooms.gd`, `_lab()`: the room itself. It is on no road and on no map.
- `scripts/player/player_state.gd`: `part()` and `times()`. Every move now says which of its parts is running.
- `tests/lab_test.gd`: the automatic check.

## Stage 2: one state for every cut, and the ground combo

**What is different when you play**

- **Three cuts that belong together.** Attack, attack, attack: 100%, 100% and 150% of the first cut (the third was 200%). Each one carries him a small step forward. He goes after a foe he has thrown back, and never comes closer than arm's length, standing or running. So all three cuts reach every kind of ordinary foe.
- **The third cut ends the combo.** It freezes the blow longer (0.1 s instead of 0.05), and the next combo has to wait until he stands again (0.2 s). A rising slash, a skill, a jump, a parry or a dash may follow at once. It throws a living foe less far than before, so that the next move can still reach it. A foe it kills flies as far as ever.
- **A cut that lands no longer pushes him back.** It did since version 2.5. A raised guard, a wall and crossed blades still throw him back.
- **No press is lost.** See below.
- **A dash breaks off the end of every attack,** the secret arts and the Iaido Strike included. Only a parry that met nothing has to be paid for.
- Running, jumping and dashing are exactly as they were: 21 ways through the rooms, recorded in version 2.8, are the same to a hundredth of a pixel.

![The three cuts, every second frame: the red box is the hitbox](combat-upgrade/2-ground-combo.png)

**The states**

| State | Script | Its numbers | The next press of attack |
| --- | --- | --- | --- |
| `Cut1` | `states/ground_cut.gd` | `data/katana/cut_1.tres` | `Cut2` |
| `Cut2` | `states/ground_cut.gd` | `data/katana/cut_2.tres` | `Cut3` |
| `Cut3` | `states/ground_cut.gd` | `data/katana/cut_3.tres` | `Cut1`, a new combo |
| `AirCut` | `states/air_cut.gd` | `data/katana/air_cut.tres` | `AirCut` (until stage 3) |

What all cuts share is in `states/cut_state.gd`: start-up, active part, recovery. The blade is switched on in one place, and `exit()` switches it off whatever ends the cut: a wound, a conversation, a fall, another room.

**How presses are remembered** (`scripts/player/press_memory.gd`)

1. Every press of attack, heavy, skill, art, parry and dash goes into a list, in the order in which it came, with the direction he aimed at.
2. The state he is in answers the oldest press it can answer. Dash and parry go before all others.
3. A press is forgotten after 0.15 s (dash 0.10 s and jump 0.12 s, as before). While a move runs that cannot be broken off, the time stands still: so a press is never too early.
4. Tapping quickly asks for one cut more, not for ten.

The panel of the test room counts the presses of which nothing came (*Lost presses*).

**The numbers of the three cuts.** Open a file of `data/katana/` in Godot and change them in the Inspector. Save it, and the next F5 uses them.

| | Cut 1 | Cut 2 | Cut 3 |
| --- | ---: | ---: | ---: |
| Damage | 1 | 1 | 1.5 |
| Start-up, active, recovery (s) | 0.05, 0.08, 0.15 | 0.05, 0.08, 0.15 | 0.08, 0.10, 0.20 |
| The next cut may begin in the recovery after (s) | 0.02 | 0.02 | 0.20 |
| Knockback (px/s) | 140 | 150 | 210, a dead foe 330 |
| Freeze (s) | 0.05 | 0.05 | 0.10 |
| Step forward (px/s for 0.08 s) | 190 | 210 | 330 |

The Iaido Strike, the Rising Cut and the Falling Cut have their files there too. In the scene `player.tscn`: *Arm Length* and *Longest Step* are on the node `CombatFeel`, the times of the memory on `Player`, group *Forgiveness*, and the 0.4 s in which a combo may go on in the group *Blade*. The step is painted into his feet: with another step forward, paint the strips again (`tools/generate_ronin.gd`), or his feet slide.

Half points of damage are kept: a foe with four points left that takes 1.5 has three left, and the half waits for the next blow (`scripts/components/health.gd`).

**To try by hand** (about ten minutes)

1. F5, *Combat Test Room*. Walk to the dummy with D and press J (Square) three times, slowly, then fast. The panel says: *3 hits, 350%*.
2. Press 2: the dummy is back. Hold D and press J three times as you reach it. He runs on under the first two cuts and stops at arm's length.
3. J, J, J, and right after it W + J (up + Square): the Rising Cut follows the third cut. Then the same after one cut, and after two.
4. J and at once Shift (Circle): the dash comes as soon as the blade has passed. Then W + J and Shift; K (Triangle) held, let go, and Shift; U (L1) and Shift.
5. Hammer J as fast as you can, then stop. At most one more cut follows. *Lost presses* says *none*.
6. Jump, and press K in the air. There is no Iaido Strike in the air, so the panel counts one lost press. Key 2 sets it back to none.
7. Press 4 and cut in slow motion: does each cut begin when you expect it?
8. Esc, *Leave the test room*, *Continue*. Cut a bandit, a wolf and an archer. Then only run, jump and dash for a minute: is everything as you know it?

**The files**

- Created: `scripts/player/press_memory.gd`, `scripts/player/states/cut_state.gd`, `ground_cut.gd` and `air_cut.gd`, `data/katana/iaido_strike.tres`, `enemies/lab_dummy.tres`, `tests/ground_combo_test.gd`, `tests/same_moves_test.gd` with `tests/data/moves_2_8.json`.
- Removed: `scripts/player/states/attack.gd`.
- Edited: `scripts/player.gd`, `player_state.gd`, `katana_cut.gd`, `combat_feel.gd`, the other states, `data/katana/`, `scripts/components/` (damage may have a half), and everything that deals damage.

## How combat works before the upgrade (version 2.8)

- **States.** `scripts/player/state_machine.gd` runs one script per state from `scripts/player/states/` (19 of them). The cuts on the ground and in the air share the state `Attack`.
- **Numbers.** Each cut is a `KatanaCut` resource in `data/katana/`: damage, start-up, active and recovery time, knockback, freeze, hitbox.
- **Boxes.** `Hitbox` and `DeliveryHurtbox` in `scripts/components/` are Area2D nodes. A hitbox is on only in the active part and strikes each enemy once per swing.
- **On the ground:** three cuts with 100%, 100% and 200%. A press during the last one is lost.
- **In the air:** one cut that can be repeated without limit. The Rising Cut (up + attack) costs no Ki and throws light enemies up. The Falling Cut (down + attack) bounces off whatever it strikes.
- **Ki** (0 to 100) is what the plan calls Spirit. A cut that lands fills 8.
- **The freeze** on a blow slows the whole game for a moment (`Engine.time_scale`).
- **Enemies** can be thrown up, but have no lying down and getting up. **Bosses** have a stagger bar and can never be thrown up.

## What changes, stage by stage

| Stage | Files |
| --- | --- |
| 2 | `scripts/player/states/` (one state for each cut), `scripts/player/katana_cut.gd`, `data/katana/`, `scripts/player.gd` |
| 3 | the same, and `scripts/samurai_enemy.gd`, `scripts/lab/lab_dummy.gd` |
| 4 | `scripts/player/states/`, `scripts/spirit_slash.gd`, `scripts/skills.gd`, `scripts/controls.gd`, `project.godot`, the HUD in `ui/` |
| 5 | `scripts/enemy_tactical.gd`, `scripts/samurai_enemy.gd`, `scripts/champion.gd`, `scripts/bosses/samurai_boss.gd` and bosses with rules of their own |
| 6 | `scripts/main.gd` (freeze and shake), `scripts/player_effects.gd`, `scripts/player/blade_art.gd`, `scripts/sound.gd`, `ui/` (settings) |

Running, jumping and dashing stay as they are. `tests/same_moves_test.gd` measures them against version 2.8 after each stage.

## Animations that are missing

Until they are drawn, each move borrows the strip in the last column. All strips are 128 × 96 pixels per frame, with the feet at (64, 91) and the ronin looking to the right.

| Name | Frames | What the poses look like | Borrowed until then |
| --- | ---: | --- | --- |
| `attack_air_2` | 9 | the blade comes back up from behind his hip, knees drawn in, hakama flaring | `attack_air` |
| `attack_air_3` | 10 | both hands over his head, back arched, then one straight cut down past his feet | `attack_3` |
| `wind_blade` | 8 | blade drawn back to the hip, one wide level swing, the arm stays stretched while the wave flies | `attack_1` |
| `wind_blade_air` | 8 | the same with the legs hanging | `attack_air` |
| `dash_slash` | 12 | crouched with a hand on the hilt; stretched flat behind the blade; standing behind the enemy with the blade held out; turned round to face it; the blade goes home | `dash`, `heavy_attack` |
| `whirlwind` | 8, in a loop | he turns on one foot (front, side, back, side) with the blade level at arm's length, hakama and scarf flying outwards | `attack_2` |

Enemies are drawn by code, not from strips. They need three new poses: **launched** (bent backwards, arms and legs hanging), **lying** (flat on the back) and **getting up** (on one knee, a hand on the ground). Bosses need **launched** only.
