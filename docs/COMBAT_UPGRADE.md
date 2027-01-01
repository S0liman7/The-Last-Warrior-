# The combat upgrade

The goal is **one combo that goes from the ground into the air and back down**: hit the enemy on the ground, launch it and rise with it, keep hitting in the air, use a skill, then slam down.

It is built in six stages on the Git branch `combat-upgrade`. Each stage is played by hand before the next one begins. The branch `main` stays as it is until the whole upgrade is accepted.

| Stage | What | State |
| --- | --- | --- |
| 1 | A test room: a dummy that never dies, visible hitboxes, the ronin's state and Spirit on the screen | done |
| 2 | State machine, attack data and the ground combo | done |
| 3 | Launcher, air combo and slam, tried on the dummy | done |
| 4 | The Spirit bar and the three skills | built, to be tried by hand |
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
3. Press 3: the Spirit bar is full. Press U (L1): the Wind Blade, whose box flies.
4. W + J (up + Square): the launcher. Hold J, and he rises with the dummy; press J again in the air. Then jump with Space (Cross) and press S + J (down + Square): the slam.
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

(The launcher, the air combo and the slam: stage 3.) What all cuts share is in `states/cut_state.gd`: start-up, active part, recovery. The blade is switched on in one place, and `exit()` switches it off whatever ends the cut: a wound, a conversation, a fall, another room.

**How presses are remembered** (`scripts/player/press_memory.gd`)

1. Every press of attack, heavy, skill, art, parry and dash goes into a list, in the order in which it came, with the direction he aimed at.
2. The state he is in answers the oldest press it can answer. Dash and parry go before all others.
3. A press is forgotten after 0.15 s (dash 0.10 s and jump 0.12 s, as before). While a move runs that cannot be broken off, the time stands still: so a press is never too early.
4. Three quick presses are three cuts: as many of them may wait as the combo still has cuts. Hammering never asks for more than that.
5. Nothing overtakes what he pressed before it. Attack and then up + attack, both pressed too early, come out in that order. A press also remembers how long the button was down, so a launcher that had to wait still knows that he wants to rise. (Since stage 3.)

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

The Iaido Strike, the launcher, the air combo and the slam have their files there too. In the scene `player.tscn`: *Arm Length* and *Longest Step* are on the node `CombatFeel`, the times of the memory on `Player`, group *Forgiveness*, and the 0.4 s in which a combo may go on in the group *Blade*. The step is painted into his feet: with another step forward, paint the strips again (`tools/generate_ronin.gd`), or his feet slide.

Half points of damage are kept: a foe with four points left that takes 1.5 has three left, and the half waits for the next blow (`scripts/components/health.gd`).

**To try by hand** (about ten minutes)

1. F5, *Combat Test Room*. Walk to the dummy with D and press J (Square) three times, slowly, then fast. The panel says: *3 hits, 350%*.
2. Press 2: the dummy is back. Hold D and press J three times as you reach it. He runs on under the first two cuts and stops at arm's length.
3. J, J, J, and right after it W + J (up + Square): the launcher follows the third cut. Then the same after one cut, and after two.
4. J and at once Shift (Circle): the dash comes as soon as the blade has passed. Then W + J and Shift; K (Triangle) held, let go, and Shift; U (L1) and Shift.
5. Hammer J as fast as you can, then stop. He finishes the combo he is in, and no more. *Lost presses* says *none*.
6. Jump, and press K in the air. There is no Iaido Strike in the air, so the panel counts one lost press. Key 2 sets it back to none.
7. Press 4 and cut in slow motion: does each cut begin when you expect it?
8. Esc, *Leave the test room*, *Continue*. Cut a bandit, a wolf and an archer. Then only run, jump and dash for a minute: is everything as you know it?

**The files**

- Created: `scripts/player/press_memory.gd`, `scripts/player/states/cut_state.gd`, `ground_cut.gd` and `air_cut.gd`, `data/katana/iaido_strike.tres`, `enemies/lab_dummy.tres`, `tests/ground_combo_test.gd`, `tests/same_moves_test.gd` with `tests/data/moves_2_8.json`.
- Removed: `scripts/player/states/attack.gd`.
- Edited: `scripts/player.gd`, `player_state.gd`, `katana_cut.gd`, `combat_feel.gd`, the other states, `data/katana/`, `scripts/components/` (damage may have a half), and everything that deals damage.

## Stage 3: launcher, air combo and slam

**What is different when you play**

- **The launcher** (up + attack on the ground) is one cut straight up, worth 120%. It throws an ordinary foe as high as he can jump. **Tap** the button, and he stays on the ground. **Hold** it, and he rises with the foe. It follows any cut of the ground combo, and it can also begin a fight.
- **The air combo** (attack in the air) has three cuts: 80%, 80% and 120%. A cut that lands keeps both of them from falling for 0.2 s. A cut that misses only slows his fall a little. He has one air combo each time he leaves the ground, and only the ground gives it back: no wall, no second jump, no dash.
- **The slam** (down + attack in the air) stops him for 0.1 s, then he drops with the blade before him: 200%. A foe in the air goes down with him. Where he lands, a small shockwave strikes everybody near by whom the blade has not struck: 100%.
- **The slam does not bounce off a foe any more.** Spikes, lanterns and bells still throw him up, exactly as high as before, because parts of the road are built on that. A dash breaks off the landing at once, a jump after 0.2 s.
- **A foe that has been launched** cannot attack, and nothing throws it up a second time until it stands again.
- The straw targets of the dojo fly up too, and come down where they stood.
- Running, jumping and dashing are exactly as they were.

In the story these are still the skills *Rising Cut* and *Falling Cut*: he learns them from the same two stones. Before that, the keys are plain cuts.

![From the launcher to the slam: the red box is the hitbox](combat-upgrade/3-air-combo.png)

**The states**

| State | Script | Its numbers | What may follow |
| --- | --- | --- | --- |
| `RisingCut` | `states/rising_cut.gd` | `data/katana/rising_cut.tres` | on the ground a new ground combo or a jump, in the air `AirCut1` |
| `AirCut1`, `AirCut2`, `AirCut3` | `states/air_cut.gd` | `data/katana/air_1.tres`, `air_2.tres`, `air_3.tres` | the next of the three, the slam, a second jump, a dash |
| `FallingCut` | `states/falling_cut.gd` | `data/katana/falling_cut.tres` | a dash, a jump |

**The numbers**

| | Launcher | Air cuts 1 and 2 | Air cut 3 | Slam |
| --- | ---: | ---: | ---: | ---: |
| Damage | 1.2 | 0.8 | 1.2 | 2, its shockwave 1 |
| Start-up, active, recovery (s) | 0.05, 0.14, 0.20 | 0.04, 0.10, 0.14 | 0.06, 0.10, 0.20 | 0.10, the fall, 0.28 |
| Freeze (s) | 0.10 | 0.05 | 0.10 | 0.10, as he lands |
| Its own number | `Launch` 595 px/s | `Hang Time` 0.2 s | `Hang Time` 0.2 s | `Drive` 820 px/s, `Wave Reach` 76 px |

More numbers stand on the states in the scene `player.tscn`, under `StateMachine`: how high he leaps with the foe (*Ground Lift* on `RisingCut`; keep it in step with *Launch*, or the two drift apart), how much a miss slows the fall (*Slow Fall* on the air cuts), how fast the slam drops and how hard spikes throw him back (*Drop Speed* and *Bounce* on `FallingCut`).

**How a foe flies** (`scripts/enemy_tactical.gd`): `launched` is true from the launcher until it stands again, `held_up` counts the seconds in which it does not fall, `driven` is the speed of a slam. All three begin in `_lift()`.

**Why he cannot stay in the air for ever.** One flight has three cuts, one second jump, one air dash and one Rising Cut, and only the ground gives the cuts back. A bot that wants nothing but to stay up, over a foe that never dies, is down again after 3.3 seconds.

**To try by hand** (about ten minutes)

1. F5, *Combat Test Room*. Stand close to the dummy and tap W + J (up + Square): the dummy flies, he stays. Then **hold** J a little longer: he rises with it.
2. Hold W + J, then J, J, J in the air. The panel says *4 hits, 400%*, and both of them hang there. A fourth J does nothing: *Lost presses* counts it.
3. Jump with Space (Cross) close to the dummy, then S + J (down + Square): *Slam 200%*. Do it again two steps further away: only the shockwave reaches the dummy, *100%*.
4. **The whole way:** J, J, J, then W + J held, then J, J, J, then S + J. The panel says *8 hits, 950%*. Slowly first, then as fast as you can. Key 2 puts the dummy back.
5. Hold W + J, press J once and then Shift (Circle): the dash breaks off the air combo. Then jump, S + J, and Shift as he lands.
6. Hold W + J and then hammer J. He makes his three cuts, falls, and goes on with the ground combo.
7. Key 4, and the whole way again in slow motion: do they stay together?
8. Esc, *Leave the test room*, *Continue*. Launch a bandit, a wolf and an archer, and slam one of them. Then use the slam on spikes or on a lantern over the water: they still throw you up.

**Not yet:** the armoured oni guards, ghosts and guardians cannot be launched (stage 5, where a foe will also lie down and get up), and the freeze still stops the whole game (stage 6).

**The files**

- Created: `data/katana/air_1.tres`, `air_2.tres`, `air_3.tres`, `tests/air_combo_test.gd`.
- Removed: `data/katana/air_cut.tres`.
- Edited: `scripts/player/states/` (`rising_cut.gd` and `falling_cut.gd` are new inside, `air_cut.gd`, `cut_state.gd`, `ground_cut.gd`), `scripts/player/press_memory.gd`, `player_state.gd`, `katana_cut.gd`, `scripts/player.gd`, `scripts/enemy_tactical.gd`, `scripts/samurai_enemy.gd`, `scripts/earth_wave.gd`, `scripts/components/`, `scripts/lab/`, `scenes/player.tscn`, `data/katana/`, `scripts/skills.gd` and two lines of the story.

## Stage 4: Spirit and the three skills

**What is different when you play**

- **Ki is called Spirit now,** on every page. It is the same gold bar, from 0 to 100, and every cut that lands still gives 8. A skill spends Spirit and gives none back.
- **Three skills,** each on the ground and in the air:

| Skill | Key | PS4 | Spirit | Damage | What it does |
| --- | --- | --- | ---: | ---: | --- |
| Wind Blade | U | L1 | 25 | 150% | A wave of wind flies straight ahead, through everybody in its way. It replaces the Spirit Slash (200% for 30). |
| Dash Slash | I | L2 | 30 | 200% | He dashes through a foe, stops behind it and turns to face it. A moment later (0.18 s) the cut opens. Nothing can strike him during the dash, and no raised guard holds against the cut. |
| Whirlwind | O | R2 | 50 | 6 × 50% | Six turns with the blade held out. Light foes near by are drawn in, and nobody who is in the air falls. |

- **One more air combo.** The first skill he uses in the air gives him three more air cuts. A second skill does not, until he has landed.
- **The secret arts have moved** to P, and to R3 on the controller (press the right stick). Whoever had put them on another key keeps it.
- **Two new stones** stand in the Whispering Grove: the Dash Slash at the shrine behind the pit, the Whirlwind at the watchtower. A journey that has already passed them knows both at once. In the test room he knows everything.
- A blow that stops him before the skill strikes costs no Spirit. If there is too little Spirit, the bar flashes and nothing happens.
- Running, jumping and dashing are exactly as they were.

![The three skills, and the Whirlwind in the air: the red box is the hitbox](combat-upgrade/4-skills.png)

**The states**

| State | Script | Its numbers | What may follow |
| --- | --- | --- | --- |
| `WindBlade` | `states/wind_blade.gd`; the wave is `scripts/wind_wave.gd` | `data/katana/wind_blade.tres` | the combo from its first cut, the launcher, the slam, a jump, a dash |
| `DashSlash` | `states/dash_slash.gd` | `data/katana/dash_slash.tres` | the same |
| `Whirlwind` | `states/whirlwind.gd` | `data/katana/whirlwind.tres` | the same |

What the three share is in `states/skill_state.gd`: when he pays, how he hangs in the air, and what may follow. Their files are of the kind `SkillCut` (`scripts/player/skill_cut.gd`): everything a cut has, and the few numbers that only a skill has.

**The numbers**

| | Wind Blade | Dash Slash | Whirlwind |
| --- | ---: | ---: | ---: |
| `Cost` | 25 | 30 | 50 |
| `Damage` | 1.5 | 2 | 0.5 for each turn |
| Start-up, active, recovery (s) | 0.05, the wave flies, 0.25 | 0.10, the dash and 0.23, 0.22 | 0.08, 0.72, 0.20 |
| Freeze (s) | 0.05 | 0.05 | 0.05, the last turn 0.10 |
| Its own numbers | `Speed` 760 px/s, `Distance` 420 px | `Speed` 1100 px/s, `Distance` 240 px, `Delay` 0.18 s | `Blows` 6, `Pull Reach` 150 px, `Pull` 260 px/s |

More numbers stand on the states in the scene `player.tscn`, under `StateMachine`: how far he dashes with nobody before him (*Alone* on `DashSlash`), how fast he can walk while he spins (*Steering* and *Air Steering* on `Whirlwind`). How much a cut gives is *Ki Per Hit* on `Player`. (In the code Spirit is still `ki`, so that old saves and charms keep working.)

**Presses behind a skill.** Whatever he presses while a skill runs waits until it is over: a whole combo of three cuts may wait, and comes out in order.

**Why he still cannot stay in the air for ever.** One flight has two air combos at the most, and every skill has its price. The longest chain there is, with the best charms and the largest bar, brings him down after 10 seconds. A bot that presses everything at random over a foe that never dies is down after 3.5.

**Does a skill win a fight by itself?** A bot that knows only its three cuts and one skill, and never looks at what the guardian does, fought five guardians, 20 fights for each way. With the Wind Blade it won 9, with the Dash Slash 9, with the Whirlwind 3, with cuts alone 5; the Spirit Slash of version 2.8 won 7. Against Lord Kurogane the Dash Slash won 5 of 10. So did the plain dash through him after every combo (5 of 10; in version 2.8 it was 4 of 10): what is strong is the way behind his back. Stage 5 works on the guardians and gives them an answer to that.

**To try by hand** (about ten minutes)

1. F5, *Combat Test Room*. Press 3 until the Spirit bar is empty, then J, J, J (Square). *Spirit* says 24. One more J, and U lights up in the panel at the top left.
2. Press 3: the bar is full. Go a few steps away from the dummy and press U (L1): the wave flies to it, *150%*. Then jump and press U: he hangs there for a moment.
3. Stand near the dummy and press I (L2). He is behind it, looks at it, and only then the cut opens: *200%*.
4. Two steps away, press O (R2): the dummy is drawn in, *6 hits, 300%*. You can walk slowly with A and D while he spins.
5. **The whole way, with an empty bar** (key 3): J, J, J, then W + J held, then J, J, J, then O, then J, J, J, then S + J. On the controller: Square three times, up + Square held, Square three times, R2, Square three times, down + Square. The panel says *17 hits, 1530%* and *Lost presses: none*, and 38 Spirit are left. Slowly first, then as fast as you can.
6. The same with U, and with I, in place of O. And after the second air combo one more skill: it gives no third combo.
7. With less than 50 Spirit press O: the bar flashes, and nothing is spent.
8. Key 4, and the whole way again in slow motion.
9. Esc, *Leave the test room*, *Continue*. Use each skill on a few bandits at once. In the Whispering Grove look for the two new stones.
10. **Your controller.** L2 and R2 are new buttons, and the secret arts need R3. If the game offers to map your controller again, accept: it asks only for the buttons it does not know yet, or for all of them if the old answers were mixed up. On a PS2 pad the light *Analog* must be on for R3.

**Not yet:** guardians cannot be launched, and foes do not lie down and get up yet (stage 5). The freeze still stops the whole game, and skills borrow the sounds they have (stage 6).

**The files**

- Created: `scripts/player/skill_cut.gd`, `scripts/player/states/skill_state.gd`, `dash_slash.gd` and `whirlwind.gd`, `data/katana/wind_blade.tres`, `dash_slash.tres` and `whirlwind.tres`, `tests/skill_combo_test.gd`.
- Renamed: `scripts/player/states/skill.gd` is `wind_blade.gd` now, and `scripts/spirit_slash.gd` is `wind_wave.gd`.
- Edited: `project.godot` (the two new actions), `scripts/controls.gd` and `ui/interface.gd` (buttons, older key files, mapping a controller), `scripts/skills.gd`, `scripts/world/ronin_rooms.gd` (the stones), `scripts/player.gd`, `scripts/player/` (`press_memory.gd`, `player_state.gd`, `combat_feel.gd`, `blade_art.gd`), `scripts/player_effects.gd`, `scripts/enemy_tactical.gd`, `scripts/components/`, `scripts/lab/`, `scenes/player.tscn`, the pages in `ui/`, and every text that said Ki.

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
| 3 | the same, and `scripts/enemy_tactical.gd`, `scripts/samurai_enemy.gd`, `scripts/earth_wave.gd`, `scripts/lab/` |
| 4 | `scripts/player/states/`, `scripts/wind_wave.gd`, `scripts/skills.gd`, `scripts/controls.gd`, `project.godot`, the pages and the HUD in `ui/`, two stones in `scripts/world/ronin_rooms.gd` |
| 5 | `scripts/enemy_tactical.gd`, `scripts/samurai_enemy.gd`, `scripts/champion.gd`, `scripts/bosses/samurai_boss.gd` and bosses with rules of their own |
| 6 | `scripts/main.gd` (freeze and shake), `scripts/player_effects.gd`, `scripts/player/blade_art.gd`, `scripts/sound.gd`, `ui/` (settings) |

Running, jumping and dashing stay as they are. `tests/same_moves_test.gd` measures them against version 2.8 after each stage.

## Animations that are missing

Until they are drawn, each move borrows the strip in the last column. All strips are 128 × 96 pixels per frame, with the feet at (64, 91) and the ronin looking to the right.

| Name | Frames | What the poses look like | Borrowed until then |
| --- | ---: | --- | --- |
| `launcher` | 10 | crouched with the blade low behind him; one cut from the ground straight up over his head, both feet on the floor, at the end on his toes | `attack_2` |
| `attack_air_2` | 9 | the blade comes back up from behind his hip, knees drawn in, hakama flaring | `rising_cut` |
| `attack_air_3` | 10 | both hands over his head, back arched, then one straight cut down past his feet | `attack_air` |
| `wind_blade` | 8 | blade drawn back to the hip, one wide level swing, the arm stays stretched while the wave flies | `attack_1` |
| `wind_blade_air` | 8 | the same with the legs hanging | `attack_air` |
| `dash_slash` | 12 | crouched with a hand on the hilt; stretched flat behind the blade; standing behind the enemy with the blade held out; turned round to face it; the blade goes home | `heavy_charge`, `dash`, `heavy_attack` |
| `whirlwind` | 8, in a loop | he turns on one foot (front, side, back, side) with the blade level at arm's length, hakama and scarf flying outwards | one frame of `heavy_attack`, turned to and fro |

Enemies are drawn by code, not from strips. They need three new poses: **launched** (bent backwards, arms and legs hanging), **lying** (flat on the back) and **getting up** (on one knee, a hand on the ground). Bosses need **launched** only.
