# The Last Warrior: An Old Ronin's Promise

An original 2D action-adventure made in **Godot 4.7.2** with GDScript and the Compatibility renderer.

Years ago, Lord Kurogane gave his student a sealed letter: *bring this back to me, if I ever forget who I am.* Now a demon has taken the old shōgun, and his castle burns. The student is an old ronin himself. He carries the letter across five lands of feudal Japan and its folklore, to deliver it one last time.

![The title screen](docs/identity/title_look.png)

**The name.** Until version 2.2 the game was called *The Last Delivery*, its working title from the courier versions. Version 2.2.1 (9 December 2026) gives it the name used in the project proposal, *The Last Warrior*. Only the name changed: the story still calls the journey the ronin's last delivery, some class names from the courier versions (`CourierHealth`, `DeliveryArt`, `DeliveryHurtbox`, ...) are kept, and the save folder keeps the old name, so saves from every version still load.

**Version 2.4, the master's stones (27 December 2026):**
- **twelve skills instead of four.** Eight of them come back to the ronin in the first two areas, before the first guardian: five in the very first room. Lord Kurogane set standing stones along this road when his student was a boy, one for each technique; walking past one is enough;
- eight new skills, each with its own animation, effects and sound: Rising Cut, Falling Cut, Kunai, Healing Breath, Shadow Step, Earth Breaker, Lantern Drift and Frozen Cut;
- the four guardians teach four new skills, so beating one is still a reward;
- a **Skills** page in the pause menu, a card for every new skill, and the buttons of every Ki move on the status panel;
- older saves receive the skills of every stone they have already passed.

**Version 2.3.1, nothing floats (27 December 2026):**
- signs, lanterns, statues and trees that hung over a pit now stand on the ground, in all 27 rooms, and a new test keeps them there;
- bells, flags, lantern strings, icicles and webs hang from something, and the far mountains, houses and trees stand on their own ground;
- the sword rests on the ground instead of going through it;
- taking a screenshot with Win+Shift+S no longer makes the ronin dash (Shift is the dash key).

**Version 2.3, weight and cloth (26 December 2026):**
- the Old Ronin moves like a body with weight: 41 animations instead of 24 (more than three times the frames), feet that never slide, a push-off, a skidding turn, a hard stop, a roll out of a long fall, balancing on a ledge, breathing and an old habit;
- controls that forgive near misses, with ideas from Celeste: late and early jumps, clipped corners and ledges, late wall jumps, presses made a moment too soon, a pause at the top of a held jump;
- a scarf that flows with him and the wind, bright while the dash is ready and faded once it is spent;
- one wind for everything: scarf, banners, prayer flags, reeds, grass, bamboo, lanterns, leaves and snow;
- guardians and enemies step with the ground and move between their poses instead of jumping;
- the jump still reaches as high and as far as the levels need, and the guardians are as hard as before (see the changelog).

**Version 2.2.1, the new name (9 December 2026):** the title screen, the end screen, the window title and the exported files are now called *The Last Warrior*.

**Version 2.2, identities, controllers and livelier characters (21 November 2026):**
- enemies take damage again after a respawn (the cause and the fix are in the changelog);
- every character has its own look and way of fighting: palettes, signature colours, a white hit flash, a dissolve on death, afterimages, intro poses and taunts, and each boss's own health-bar frame and name card;
- the Old Ronin keeps his blade sheathed until he draws it, and has two unlockable looks (Young Ronin, Shadow Ronin) chosen from the pause menu;
- PlayStation 4 controllers and PS2 pads on a USB adapter, with PlayStation button prompts, controller rebinding, a stick dead zone, vibration, and "Map your controller" for pads Godot does not know;
- smoother, smarter and faster characters: squash and stretch, guardians and enemies that read how you fight, and up to twice the frame rate in busy scenes.

**Version 2.1, side areas and mini-bosses:** a side area off each region with five folklore mini-bosses, hidden passages, omamori charms, five new characters and living scenery.

**Version 2.0, the samurai update:** a new hero, new combat, five regions, five guardians, an ending, a boss rush, key rebinding and a death screen.

Every step is described in [docs/samurai/CHANGELOG.md](docs/samurai/CHANGELOG.md).

![Lord Kurogane's final cut](docs/samurai/step5-kurogane-akuma-kanji.png)

## Play

- On this PC, open **Play Game** in the Desktop *The Last Delivery* folder (the project folder keeps its old name), or **Play The Last Warrior** on the Desktop.
- In Godot, import `project.godot` into Godot 4.7.2 and press **F5**.

Choose **New Game**. Shrines keep your place as you walk past them; press **E** at one to rest and heal. If you fall, the death screen lets you retry from the last shrine. **Settings** has music and sound volume, fullscreen, screen shake, screen flashes, a relaxed route (eight health seals instead of five) and **Key bindings**.

## The journey

| Region | Rooms | Enemies | Guardian | Skill it leaves |
| --- | --- | --- | --- | --- |
| Bamboo Forest 竹林 | Forest Edge, Whispering Grove, Moonlit Clearing (plus a training dojo) | bandits, archers | **Kagemaru, the Bamboo Shadow**: kunai, dash slash, vanishing ambush; shadow clones and smoke | Shadow Step |
| Mountain Temple 山寺 | Thousand Steps, Bell Courtyard, Bell Tower Hall | iron monks, komainu | **Tetsu-Oni, the Iron Ogre**: slam shockwaves, sweep, thrown bells; enraged jump slam and wall-stunning charge | Earth Breaker |
| Lantern Swamp 灯沼 | Drowned Rice Fields, Lantern Village, The Bride's Pier | yūrei, possessed villagers | **Lady Chōchin, the Lantern Bride**: bursting lanterns, hair whip, teleports; darkness and the possessed lantern | Lantern Drift |
| Frozen Pass 雪峠 | Snowbound Trail, Glacier Cliffs, Frozen Shrine | frost wolves, ice archers | **Yukiko, the Frost Onna-musha**: spins, ice spike lines, freezing breath; blizzard, ice pillars, falling naginata; ice armour broken by the Iaido Strike | Frozen Cut |
| Burning Castle 炎城 | Burning Gate, Collapsing Keep, Keep Summit, The Last Dawn | elite samurai, oni guards | **Lord Kurogane, the Fallen Shōgun**: three phases, from mirror swordsman to burning blade to akuma; the 斬 desperation cut must be parried | (the ending) |

### The twelve skills

| Skill | Keyboard | What it does | Ki | Learned from |
| --- | --- | --- | ---: | --- |
| Double Jump | Space in the air | A second jump; it returns on the ground or a wall | | stone, Forest Edge |
| Air Dash | Shift in the air | One dash in the air, through any blow | | stone, Forest Edge |
| Falling Cut | S + J in the air | Drops blade first; striking a foe, or even spikes, throws him back up with his air moves ready again | | stone, Forest Edge |
| Healing Breath | hold S + U | Kneels and breathes until a health seal returns; a blow breaks it | 60 | stone, Forest Edge |
| Rising Cut | W + J | Leaps behind the blade and throws a foe into the air, where his cuts hold it up; once in each jump, too | | stone, Forest Edge |
| Kunai | W + U | A quick blade at the nearest foe ahead | 8 | stone, Whispering Grove |
| Spirit Slash | U | A crescent of Ki that passes through every foe | 30 | stone, Whispering Grove |
| Wall Jump | toward a wall, Space | Slides down a wall and kicks away; climbs between two walls | | stone, Whispering Grove |
| Shadow Step | Shift through a foe | The dash cuts everything it passes | | Kagemaru |
| Earth Breaker | S + K in the air | Crashes down; the shockwave breaks guards on both sides | 25 | Tetsu-Oni |
| Lantern Drift | hold Space after the second jump | The bride's paper umbrella: he floats down | | Lady Chōchin |
| Frozen Cut | K | The Iaido Strike freezes foes, and staggers guardians sooner | | Yukiko |

Up and down also work with the arrow keys, the stick and the D-pad. No stone can be missed: leaving an area teaches whatever its stones still held.

Every guardian has:
- a name card and camera pan when it appears;
- a health bar at the bottom of the screen with phase marks;
- a stagger meter that opens a free-hit window when full;
- telegraphs of 0.4–0.8 s before each attack;
- a death animation and a reward.

**Side areas.** Each region branches off into an optional path room and a mini-boss's den. Two of the entrances are hidden: a rotten fence in the Whispering Grove and hollow ice on the Glacier Cliffs (cut them open).

| Side area | Mini-boss | Gift |
| --- | --- | --- |
| Spider's Hollow → Jorōgumo's Nest | **Jorōgumo, the Spider of the Hollow**: webs that slow, drops from her thread, spiderlings | +1 health seal |
| Crow's Ascent → Tengu's Perch | **Karasu-Tengu, the Crow of the Peak**: feathers (parry them back), dives, a gale | +25 Ki |
| Reed Marsh → Kappa's Pool | **Kappa, the River Imp**: dives and bursts out beneath you; parry its grab and it bows | +1 health seal |
| Howling Gorge → Weasel's Den | **Kamaitachi, the Sickle Wind**: whirlwind dash, low and high wind blades | +25 Ki |
| Burning Storehouse → Wheel Yard | **Wanyūdō, the Burning Wheel**: rolls, bounces, burns; let it hit the wall | +1 health seal |

Each side area has a character whose story changes once the mini-boss falls. It also hides an **omamori charm** behind a cracked wall: three cuts break the wall, or one Iaido Strike. Every charm adds 1 Ki to each cut that lands.

Five lore scrolls tell Kurogane's story. After the summit, four painted panels show what passes between master and student. Then the ronin lays the letter beneath the cherry tree.

**Boss Rush** (a bonus on the title screen) opens once the letter is delivered. You face the five guardians back to back, with two seals restored between duels. The best time is kept, and the rush never touches your save.

## Controls

| Action | Keyboard and mouse (default) | PS4 controller | PS2 pad (USB adapter) |
| --- | --- | --- | --- |
| Move | A / D or arrows | Left stick or D-pad | Left stick or D-pad |
| Jump (hold for height) | Space | ✕ | ✕ |
| Katana: press again to chain 3 cuts | J or left-click | □ | □ |
| Iaido Strike: hold, release (costs Ki, breaks guards) | K or right-click | △ (hold) | △ (hold) |
| Parry: just before a blow lands | L | R1 | R1 |
| Dash: passes through attacks | Shift | ○ | ○ |
| Spirit Slash, kunai, Healing Breath (skills, cost Ki) | U | L1 | L1 |
| Aim a technique: hold with its button | W / S or arrows up / down | Left stick or D-pad | Left stick or D-pad |
| Read, talk, rest at a shrine | E or W | D-pad up | D-pad up |
| Map | Tab | Touchpad | SELECT |
| Pause | Escape | OPTIONS | START |
| Fullscreen | F11 | Settings menu | Settings menu |

In menus, ✕ chooses and ○ goes back. **Controls** (from the title or the pause menu) rebinds both the keyboard and the controller: choose a binding, then press the new key or button (Esc or OPTIONS cancels; a binding taken from another action swaps with it). It also has the stick **dead zone** (0.2 by default), **vibration** on or off, **Map your controller**, and **Reset to default**. Prompts show PlayStation buttons (✕ ○ □ △) after you touch the controller and keyboard keys after you touch the keyboard.

Controllers can be plugged in at any time; the game names each one. Unplugging the controller in your hands pauses the game with "Controller disconnected". A controller Godot does not recognise (many PS2 adapters) starts with a standard PS2-adapter layout, and the game offers **Map your controller**: it asks for each button in turn ("Press the button for JUMP…") and remembers the answer.

With a foe close by, up belongs to the blade and does not read signs or open doors (E still does). The two keys of a technique need not go down together: up or down still counts a moment after the button. If you bind W or S to something else, use the arrows to aim.

Ki (the gold bar) fills with every cut that lands and every parry. The scarf's colour shows the dash: bright means ready.

**F3** shows the movement panel: the current state and animation, speed, gravity, the coyote and jump-buffer timers, the dash and the wind. It is there for tuning and for explaining the code.

## Source

- `scenes/`: main, player, room, enemies, `bosses/`.
- `scripts/player.gd` and `scripts/player/states/`: the ronin and his state machine, one script per state. `data/katana/`: the cuts.
- `scripts/skills.gd`: all twelve skills in one table (name, buttons, text, icon, where each is learned). `scripts/kunai.gd`, `scripts/earth_wave.gd` and `scripts/spirit_slash.gd`: what he throws.
- `scripts/ronin_visual.gd`: which frame he shows, chosen from the ground he covers and the speed of his fall. `scripts/player/scarf.gd`: the cloth.
- `scripts/components/`: shared `Hitbox`, `DeliveryHurtbox`, `HitData`, `CourierHealth`, `DeliveryStrike`.
- `scripts/bosses/`: the shared boss framework, the five guardians, the five mini-bosses and their attacks. `bosses/*.tres` holds their numbers.
- `scripts/world/breakable_wall.gd`: cracked walls and hidden covers. `scripts/world/ambient_life.gd`: the animals and embers.
- `scripts/samurai_enemy.gd`, `enemies/*.tres`: the ten enemy types.
- `scripts/world/ronin_world.gd`: every room, region, lore line and objective, as plain data. `scripts/room.gd` builds a room from that data.
- `scripts/progress.gd`: saves, settings and the ronin's looks. `scripts/controls.gd`: prompts, keyboard and controller rebinding, controllers, vibration. `scripts/sound.gd`: audio.
- `identity/*.tres` (`scripts/identity/character_identity.gd`): each character's palette, signature colour, health-bar frame, name card, intro pose and taunt. `art/character.gdshader`: the white flash, the dissolve and the top-left light. `scripts/pixel_figure.gd`: how guardians and enemies are drawn (outline, light, afterimages, squash and stretch, batched in a few draw calls).
- `ui/`: menus, HUD, name card, kanji warning, cutscene.
- `tools/`: the art and audio generators. `tests/`: the automated checks.

[docs/SCENES.md](docs/SCENES.md) explains how the pieces fit together. Tuning values are exported variables you can change in the Inspector. The ronin's speeds, jump, dash, forgiveness and Ki are on the Player node, in groups; parry and Iaido timings are on the state nodes; the cuts, the Rising and Falling Cut included, are in `data/katana/`; guardians and enemies are tuned in their `.tres` profiles. Two switches to try: **Dash Eight Ways** on the Player (off, because an upward dash skips parts of the levels) and **Enabled** on its `Scarf` node.

## Saving

Saves live in `%APPDATA%\The Last Delivery Adventure\` (the folder keeps the game's old name, so saves from every version still load):
- `adventure-save.json` (save schema 6)
- `settings.json` (volumes, shake, flashes, fullscreen, relaxed route, best boss-rush time, the ronin's chosen look and the looks earned)
- `controls.cfg` (keyboard and controller bindings, dead zone, vibration, and the mappings made for unknown controllers). Key bindings from 2.1's `controls.json` are read once if there is no `controls.cfg` yet.

Saves are written to a temporary file first, then swapped in. Saves of versions 2.0 to 2.3 (schema 5) load as they are and receive the new skills they have earned. Courier-era saves (schemas 1–4) migrate to the matching region and keep beaten guardians, skills, deaths and play time. New Game asks before replacing a save.

## Checks

```powershell
./tools/check.ps1 -Godot 'C:\path\to\Godot_v4.7.2-stable_win64_console.exe'
```

This runs **22 entry points with 2,352 assertions**, all passing. It includes a bot that beats all ten bosses (five guardians and five mini-bosses) by real input at normal health. See [tests/README.md](tests/README.md) and [docs/TESTING.md](docs/TESTING.md).

Stills are made by the gallery scripts in `tests/`:
- every room, guardian and menu: `docs/samurai/`;
- the side areas and mini-bosses: `docs/expansion/`;
- the characters' identities: `docs/identity/`;
- the controller screens: `docs/controls/`.

`tests/perf_benchmark.gd` measures the frame rate of five busy scenes (results in `docs/performance/`).

## Windows export

```powershell
& 'C:\path\to\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --export-release 'Windows Desktop' 'builds/windows/The Last Warrior.exe'
```

Keep the EXE and PCK together. The preset excludes `tests/`, `tools/` and `docs/` from the pack. Run the packed check with `--main-pack "The Last Warrior.pck" --headless --audio-driver Dummy --fixed-fps 60 -- --qa-smoke`.

**Smart App Control.** The exported EXE is not code-signed. On a PC with Windows Smart App Control switched on, Windows refuses to start a newly exported EXE. The same game runs with the official, signed Godot program: `Godot_v4.7.2-stable_win64.exe --main-pack "The Last Warrior.pck"`. The Play shortcuts on this PC do exactly that.

## Limits

No person has yet played the full journey, the new movement of version 2.3, the new skills of version 2.4, the adaptive guardians, key and button rebinding, the physical PS4 controller or PS2 adapter, or fullscreen on a real monitor; all of these are covered only by automated checks. Art and audio are generated by code. See [docs/KNOWN_LIMITATIONS.md](docs/KNOWN_LIMITATIONS.md), [docs/ROADMAP.md](docs/ROADMAP.md) and [docs/ASSET_CREDITS.md](docs/ASSET_CREDITS.md).
