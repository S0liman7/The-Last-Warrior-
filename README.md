# The Last Warrior: An Old Ronin's Promise

An original 2D action-adventure made in **Godot 4.7.2** with GDScript and the Compatibility renderer.

Years ago, Lord Kurogane gave his student a sealed letter: *bring this back to me, if I ever forget who I am.* Now a demon has taken the old shōgun, and his castle burns. The student is an old ronin himself. He carries the letter across five lands of feudal Japan and its folklore, to deliver it one last time.

![The title screen](docs/details/0-title.png)

**The name.** Until version 2.2 the game was called *The Last Delivery*, its working title from the courier versions. Version 2.2.1 (9 December 2026) gives it the name used in the project proposal, *The Last Warrior*. Only the name changed: the story still calls the journey the ronin's last delivery, some class names from the courier versions (`CourierHealth`, `DeliveryArt`, `DeliveryHurtbox`, ...) are kept, and the save folder keeps the old name, so saves from every version still load.

**Version 2.9, from the ground into the air and back down (2 January 2027, Git branch `combat-upgrade`):** the combat was built anew in six stages, for one combo: hit the enemy on the ground, launch it and rise with it, keep hitting in the air, use a skill, slam down.
- **one state for every move,** with its numbers in a file of its own (`data/katana/`), and no press that is lost;
- **the ground combo** of three cuts carries him a step forward with each hit;
- **the launcher** (up + attack) throws an enemy as high as he can jump; hold the button, and he rises with it. Three cuts in the air follow, and **the slam** (down + attack) with its shockwave;
- **three skills,** on the ground and in the air: Wind Blade, Dash Slash and Whirlwind. They are paid with **Spirit**, which was called Ki until now (the notes of older versions below still say so);
- **everybody can be launched:** every enemy of the road, and every guardian once its stagger bar is full;
- **a hit stops only the two who fight;** the launcher and the slam have sounds of their own and shake the camera a little, which can be turned off;
- **a test room** with visible hitboxes: press F5 and choose *Combat Test Room* on the title.

Keys, numbers and what to try by hand: [docs/COMBAT_UPGRADE.md](docs/COMBAT_UPGRADE.md).

![From the launcher to the slam: the red box is the hitbox](docs/combat-upgrade/3-air-combo.png)

![A cut, the launcher and the slam, from the moment of the blow on](docs/combat-upgrade/6-hits.png)

**Version 2.8, every stone and every leaf (1 January 2027):** nothing was added to what the ronin can do, and nothing is easier or harder. What changed is everything one sees.
- **425 painted pictures** have taken the place of plain shapes: the ground of every land and what lies buried in it, the mountains, forests and villages behind the road, houses, gates and trees (many of them once more under snow, or charred), the travellers, all that is thrown, called down or let rise in a fight, and the story itself: the title, the letter before the journey and the endings;
- **the road answers him:** small plants bend when he walks through them and fall under his blade, footprints stay in the snow, his breath shows in the cold, and deer, monkeys, cats, a heron and many others take fright in their own way;
- **fights leave marks:** every guardian, yokai, thief and foe is drawn in detail and loses pieces of itself as its health falls, and the ronin's own coat shows how many seals he has lost;
- **Faces of the road,** a painted scroll in the pause menu: a black shape for whom he has not met, a drawing in ink for whom he has, colours and a red seal for whom he has beaten. Each of the twenty-six has a short tale, and the record of how it went;
- **it costs no speed:** one picture takes the place of hundreds of shapes, and a whole figure is drawn in two steps instead of eight. In most places the painted road runs faster than the plain one of version 2.7.

![The same places in version 2.7 (left) and 2.8 (right)](docs/details/before-after.png)

![Faces of the road](docs/details/4-faces-of-the-road.png)

![The title, the letter before the journey, and the four pictures of the ending](docs/details/6-the-story.png)

**Version 2.7, the night parade (30 December 2026):** ten new bosses and ten new skills, two of each in every land, for whoever has walked the road and wants more of it.
- **ten yokai** out of Japanese folk tales, each behind a **night gate** with a paper lantern: a kettle with legs, a nine-tailed fox, the child of thunder, a centipede as long as a hall, the monk of the black sea, an innkeeper with a very long neck, a white ape, the hare of the moon, a skeleton as high as a gate, and the lord of the parade himself;
- **ten secret arts:** whoever beats a yokai learns its art. He wears three at a time, and one new button uses them: alone, with up, or with down;
- each yokai has an arena of its own at night, five to seven moves, an entrance, a voice, a name card and a frame around its health bar, and keeps to the rules of the guardians: a warning, a string of attacks, a clear opening;
- **the game is not easier for it:** an art costs Ki like every other technique, and the new bosses leave neither health nor Ki behind.

![The ten yokai of the night parade](docs/night/the-ten.png)

**Version 2.6, the harder road (29 December 2026):** the players' wish was simple: *it looks good, but with the new skills it is easy to finish.* So the road was made harder and longer, on top of the combat of version 2.5.
- **three paths** instead of one difficulty: Traveller, Ronin and Master. You choose before the first step, and may change your mind in Settings at any time; whoever has finished the road is offered the next harder one;
- **foes that answer:** whoever is cut again and again sets his feet and strikes back; a **red mark** warns of a heavy blow that costs two health seals; blades you throw are knocked aside by a foe who sees them coming;
- **guardians that press harder:** one more attack in every string before they are out of breath, more health, and a last stand when they are nearly beaten. Whoever only dances on their heads is shouted off, with the sign 喝 painted over them as a warning;
- **a view that holds still in a duel,** so that the guardian is never hidden behind its own health bar;
- **three Healing Breaths** from one shrine to the next, instead of as many as the Ki allows;
- **every room of the road rebuilt,** with twelve kinds of traps and moving things (swinging logs, bells that open gates, springs, dart masks, fire, icicles, rising air, ambushes...) and a landmark in each place that is easy to remember;
- **adventure beside the road:** five named thieves with five stolen letters, and five people who still wait for them; five hidden trials that master a technique; fifteen little Jizō statues; and, for whoever finds it, a duel behind a black mirror;
- **travel between shrines,** a **journal** and marks on the map, so that nothing you have found is forgotten.

![Floating lanterns over the swamp; behind them, on its tower, a Jizō](docs/road/3-lanterns-over-the-swamp.png)

**Version 2.5, steel on steel (27 December 2026):** the combat was rebuilt so that every blow is sharp and heavy. The ideas come from studying *Hollow Knight*; none of its characters, art, sounds, names or levels are used.
- **he cuts on the run:** the first two cuts no longer stop him, and he may turn away while he cuts; the third plants his feet;
- **recoil:** a cut that lands throws the enemy by its weight (until version 2.8 it pushed him back a little, too; now it carries him forward); a guard or a wall rings and bounces him back;
- **crossed blades:** when his cut meets an enemy's blade, both bounce off unhurt; and he cuts arrows out of the air;
- **a slash you can read:** a full white crescent exactly as big as the hitbox, and a slash mark with ink where it lands;
- **a hit that hurts:** he stands still for a moment (until version 2.8 the whole world did), ink bursts out, the screen's edges darken, the sound goes dull and a health seal cracks;
- **enemies that fall:** the last cut throws the body the way it was cut;
- **twelve omamori** (charms), each with its own power, tied on at a shrine with a limited number of cords;
- **guardians with a rhythm:** two or three attacks in a string, then a clear opening to cut or to heal.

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

Choose **New Game**, then your path:

| Path | Health seals | Healing Breaths | Foes and guardians |
| --- | ---: | ---: | --- |
| **Traveller**, for the story and the road | 8 | 5 | weaker and slower; no red marks, no last stand; shrines heal as you pass |
| **Ronin**, the road as it was meant to be walked | 5 | 3 | they answer a careless blade; a red mark costs two seals; two may strike at once |
| **Master**, for those who already know every stone | 4 | 2 | stronger and quicker; three may strike at once |

Shrines keep your place as you walk past them. Press **E** at one to rest: your seals and your breaths come back. Press it again to change your omamori or to **travel** to another shrine. If you fall, the death screen lets you retry from the last shrine. **Settings** has music and sound volume, fullscreen, camera shake, screen flashes, freeze on blows, your path and **Key bindings**.

## The journey

| Region | Rooms | Enemies | Guardian | Skill it leaves |
| --- | --- | --- | --- | --- |
| Bamboo Forest 竹林 | Forest Edge, Whispering Grove, Moonlit Clearing (plus a training dojo) | bandits, archers | **Kagemaru, the Bamboo Shadow**: kunai, dash slash, vanishing ambush; shadow clones and smoke | Shadow Step |
| Mountain Temple 山寺 | Thousand Steps, Bell Courtyard, Bell Tower Hall | iron monks, komainu | **Tetsu-Oni, the Iron Ogre**: slam shockwaves, sweep, thrown bells; enraged jump slam and wall-stunning charge | Earth Breaker |
| Lantern Swamp 灯沼 | Drowned Rice Fields, Lantern Village, The Bride's Pier | yūrei, possessed villagers | **Lady Chōchin, the Lantern Bride**: bursting lanterns, hair whip, teleports; darkness and the possessed lantern | Lantern Drift |
| Frozen Pass 雪峠 | Snowbound Trail, Glacier Cliffs, Frozen Shrine | frost wolves, ice archers | **Yukiko, the Frost Onna-musha**: spins, ice spike lines, freezing breath; blizzard, ice pillars, falling naginata; ice armour broken by the Iaido Strike | Frozen Cut |
| Burning Castle 炎城 | Burning Gate, Collapsing Keep, Keep Summit, The Last Dawn | elite samurai, oni guards | **Lord Kurogane, the Fallen Shōgun**: three phases, from mirror swordsman to burning blade to akuma; the 斬 desperation cut must be parried | (the ending) |

### The fourteen skills

| Skill | Keyboard | What it does | Spirit | Learned from |
| --- | --- | --- | ---: | --- |
| Double Jump | Space in the air | A second jump; it returns on the ground or a wall | | stone, Forest Edge |
| Air Dash | Shift in the air | One dash in the air, through any blow | | stone, Forest Edge |
| Falling Cut | S + J in the air | Drops blade first and drives a foe into the ground; the earth shakes where he lands. Spikes, lanterns and bells throw him back up with his air moves ready again | | stone, Forest Edge |
| Healing Breath | hold S + U | Kneels and breathes until a health seal returns; a blow breaks it. Three from one shrine to the next | 60 | stone, Forest Edge |
| Rising Cut | W + J | Throws a foe into the air. With J held he rises with it, and three cuts up there keep both from falling. In the air it lifts him once in each jump | | stone, Forest Edge |
| Kunai | W + U | A quick blade at the nearest foe ahead | 8 | stone, Whispering Grove |
| Wind Blade | U | A wave of wind flies straight ahead, through every foe in its way. The first skill used in the air gives one more air combo | 25 | stone, Whispering Grove |
| Wall Jump | toward a wall, Space | Slides down a wall and kicks away; climbs between two walls | | stone, Whispering Grove |
| Dash Slash | I | Dashes through a foe and stops behind it; a moment later the cut opens, and no guard holds against it | 30 | stone, Whispering Grove |
| Whirlwind | O | Six cuts all around him; light foes are drawn in, and nobody in the air falls | 50 | stone, Whispering Grove |
| Shadow Step | Shift through a foe | The dash cuts everything it passes | | Kagemaru |
| Earth Breaker | S + K in the air | Crashes down; the shockwave breaks guards on both sides | 25 | Tetsu-Oni |
| Lantern Drift | hold Space after the second jump | The bride's paper umbrella: he floats down | | Lady Chōchin |
| Frozen Cut | K | The Iaido Strike freezes foes, and staggers guardians sooner | | Yukiko |

Up and down also work with the arrow keys, the stick and the D-pad. No stone can be missed: leaving an area teaches whatever its stones still held.

### The twelve omamori

Prayers sewn into small cloth pouches. The ronin ties them to his belt with cords: he has three, and every guardian he beats gives him one more. He can change them only at a shrine. **Omamori** in the pause menu shows what he has found and where the others wait.

| Omamori | Cords | What it does | Where |
| --- | ---: | --- | --- |
| Deep Well | 1 | 4 more Spirit for every cut that lands | Forest Edge |
| Long Reed | 2 | The blade reaches a quarter further | Forest Edge |
| Swallow's Wing | 2 | Cuts are a quarter faster | Whispering Grove |
| Still Water | 1 | The Healing Breath takes a third less time | Whispering Grove (up the shaft) |
| Rooted Bamboo | 1 | No guard and no wall his blade rings on pushes him back | Spider's Hollow |
| Chestnut Burr | 1 | Whoever strikes him up close is cut in return | Bell Courtyard |
| Temple Bell | 1 | The moment of a parry lasts a third longer | Crow's Ascent |
| Daruma | 2 | One more health seal | Drowned Rice Fields |
| Dry Lantern | 1 | Half a second longer safe after a blow | Reed Marsh |
| Fox Fire | 2 | Every move that costs Spirit costs a quarter less | Snowbound Trail |
| White Crane | 1 | The dash is ready again almost twice as soon | Howling Gorge |
| Last Ember | 2 | Double damage while only one health seal is left | Burning Storehouse |

Every guardian has:
- a name card and camera pan when it appears;
- a health bar at the bottom of the screen with phase marks;
- a stagger bar that every blow fills, a perfect parry most of all. When it is full the guardian reels for two and a half seconds: cut it freely, or launch it, once (arrows over its head show when);
- telegraphs of 0.4–0.8 s before each attack, and a red mark over its head before a heavy one;
- a rhythm: three or four attacks in a string (one less on the Traveller's path), then it stands out of breath for about two seconds. That is the moment for a combination of cuts, or for one Healing Breath. A parry breaks the string at once;
- a last stand: below a quarter of its health it is quicker, and strings one attack more;
- a death animation and a reward.

**Side areas.** Each region branches off into an optional path room and a mini-boss's den. Two of the entrances are hidden: a rotten fence in the Whispering Grove and hollow ice on the Glacier Cliffs (cut them open).

| Side area | Mini-boss | Gift |
| --- | --- | --- |
| Spider's Hollow → Jorōgumo's Nest | **Jorōgumo, the Spider of the Hollow**: webs that slow, drops from her thread, spiderlings | +1 health seal |
| Crow's Ascent → Tengu's Perch | **Karasu-Tengu, the Crow of the Peak**: feathers (parry them back), dives, a gale | +25 Spirit |
| Reed Marsh → Kappa's Pool | **Kappa, the River Imp**: dives and bursts out beneath you; parry its grab and it bows | +1 health seal |
| Howling Gorge → Weasel's Den | **Kamaitachi, the Sickle Wind**: whirlwind dash, low and high wind blades | +25 Spirit |
| Burning Storehouse → Wheel Yard | **Wanyūdō, the Burning Wheel**: rolls, bounces, burns; let it hit the wall | +1 health seal |

Each side area has a character whose story changes once the mini-boss falls. It also hides one of the **omamori** behind a cracked wall: three cuts break the wall, or one Iaido Strike. Each of these five also adds 1 Spirit to every cut that lands, whether he wears it or not.

### The night parade and the ten secret arts

In every land stand two **night gates**: black doors under a paper lantern. Five of them burn from the beginning; four are lit when a guardian falls; the last one waits for the other nine. Behind each gate sits a yokai of the night parade, and whoever beats it learns its secret art. The map marks the gates with a small lantern, and **Secret arts** in the pause menu tells where the others wait.

| Yokai | Night gate | Secret art | Spirit | What it does |
| --- | --- | --- | ---: | --- |
| **Bunbuku**, the Kettle That Walked Off | Whispering Grove | Iron Kettle | 45 | He turns to iron for a breath; the next blow rings off him, and the ring strikes everybody near |
| **Okon**, the Nine-Tailed Fox | Moonlit Clearing, after Kagemaru | Fox Fire | 40 | Three foxfires circle him, and each leaps at a foe that comes near |
| **Raitarō**, the Child of Thunder | Thousand Steps | Thunder Cut | 45 | Lightning falls on the nearest foe ahead |
| **Ōmukade**, the Mountain's Hundred Legs | Bell Tower Hall, after Tetsu-Oni | Chain Hook | 20 | A claw on a chain drags a light foe to him, and him to a heavy one |
| **Umibōzu**, the Monk of the Black Sea | Drowned Rice Fields | Great Wave | 40 | A wave carries foes away and swallows arrows and fire |
| **Oroku**, the Long-Necked Innkeeper | The Bride's Pier, after Lady Chōchin | Returning Blade | 35 | His short sword flies out and comes back, and cuts deeper on the way back |
| **Iwao**, the White Ape of the Quarry | Glacier Cliffs | Kiai | 35 | A shout that stops small foes, shakes great ones and breaks arrows in the air |
| **Mochizuki**, the Hare of the Moon | Frozen Shrine, after Yukiko | Full Moon Cut | 35 | One whirl, three cuts all around him, on the ground or in the air |
| **Gashadokuro**, the Hunger of the Unburied | Burning Gate | Bone Hand | 35 | A hand of bone waits in the ground and seizes the first foe that steps on it |
| **Nurarihyon**, Lord of the Night Parade | Burning Gate, after the other nine | Night Parade | 100 | The whole parade runs ahead of him, over everything in its way |

He wears three of them: one for the button alone (**I**, or **L2** on a controller), one with up, one with down. He may change them in the pause menu whenever no foe is near.

![The ten secret arts](docs/night/the-arts.png)

![A night gate in the Whispering Grove](docs/night/0-night-gate.png)

### Beside the road

**Five letters that never arrived.** Five named thieves hold the road, each larger than his kind, with moves and a health bar of his own. No gate closes behind you: run far enough and they let you go. Whoever wins finds a stolen letter, and somebody on the road is still waiting for it.

| Thief | Where | The letter belongs to | Gift |
| --- | --- | --- | --- |
| **Gonta of the Red Fang** | Whispering Grove | the old woodcutter, Forest Edge | +1 Healing Breath |
| **Gankei the Unbowed** | Bell Courtyard | the temple elder, Thousand Steps | +25 Spirit |
| **The Drowned Groom** | Lantern Village | the ferrywoman, Drowned Rice Fields | +1 Healing Breath |
| **Shirogane, the White Wolf** | Snowbound Trail | the frozen pilgrim, Snowbound Trail | +25 Spirit |
| **Captain Jūbei** | Burning Gate | the dying retainer, Burning Gate | +1 health seal |

**Five trials.** Behind five black gates the master left his last lessons. Each asks for one technique, and masters it:

| Trial | Gate in | Masters |
| --- | --- | --- |
| Falling Leaf | Whispering Grove | **Falling Cut:** the earth he shakes cuts as deep as the blade |
| Silent Bell | Bell Courtyard | **Kunai:** cuts for two, and no guard stops it |
| Drowned Lights | Lantern Village | **Healing Breath:** little more than half the time |
| Howling Wind | Glacier Cliffs | **Air Dash:** ready again much sooner |
| Embers | Burning Gate | **Iaido Strike:** reaches its full power much faster |

**Fifteen Jizō,** three in each land and never quite on the way. Greeting one restores the ronin. The fifth gives one more Healing Breath, the tenth 25 more Spirit, the fifteenth one more health seal.

**The black mirror** hangs in the training dojo. It has five empty settings in its frame.

The **Journal** (pause menu or map) keeps the letters, the trials, the Jizō and the mirror; the **map** marks what is still open.

**Faces of the road** (pause menu) is a painted scroll with everybody he can cross blades with: the five guardians, the mini-bosses, the thieves, the night parade and the one behind the mirror. Left and right (or the mouse wheel) roll it. Below each face stands its tale and, once they have met, how it went: meetings, falls, the time and the seals of the fight he won, and the path he won it on.

Five lore scrolls tell Kurogane's story. After the summit, four painted panels show what passes between master and student. Then the ronin lays the letter beneath the cherry tree.

**Boss Rush** (a bonus on the title screen) opens once the letter is delivered. You face the five guardians back to back, with two seals restored between duels. The best time is kept, and the rush never touches your save.

## Controls

| Action | Keyboard and mouse (default) | PS4 controller | PS2 pad (USB adapter) |
| --- | --- | --- | --- |
| Move | A / D or arrows | Left stick or D-pad | Left stick or D-pad |
| Jump (hold for height) | Space | ✕ | ✕ |
| Katana: press again to chain 3 cuts | J or left-click | □ | □ |
| Iaido Strike: hold, release (costs Spirit, breaks guards) | K or right-click | △ (hold) | △ (hold) |
| Parry: just before a blow lands | L | R1 | R1 |
| Dash: passes through attacks | Shift | ○ | ○ |
| Wind Blade; with up the kunai, with down the Healing Breath (cost Spirit) | U | L1 | L1 |
| Dash Slash (costs Spirit) | I | L2 | L2 |
| Whirlwind (costs Spirit) | O | R2 | R2 |
| Secret art: alone, with up, or with down (costs Spirit) | P | R3 (press the right stick) | R3 (*Analog* on) |
| Aim a technique: hold with its button | W / S or arrows up / down | Left stick or D-pad | Left stick or D-pad |
| Read, talk, rest at a shrine (again: change omamori, travel) | E or W | D-pad up | D-pad up |
| Map | Tab | Touchpad | SELECT |
| Pause | Escape | OPTIONS | START |
| Fullscreen | F11 | Settings menu | Settings menu |

In menus, ✕ chooses and ○ goes back. **Controls** (from the title or the pause menu) rebinds both the keyboard and the controller: choose a binding, then press the new key or button (Esc or OPTIONS cancels; a binding taken from another action swaps with it). It also has the stick **dead zone** (0.2 by default), **vibration** on or off, **Map your controller**, and **Reset to default**. Prompts show PlayStation buttons (✕ ○ □ △) after you touch the controller and keyboard keys after you touch the keyboard.

Controllers can be plugged in at any time; the game names each one. Unplugging the controller in your hands pauses the game with "Controller disconnected". A controller Godot does not recognise (many PS2 adapters) starts with a standard PS2-adapter layout, and the game offers **Map your controller**: it asks for each button in turn ("Press the button for JUMP…") and remembers the answer. A mapping from an older version that does not know L2, R2 or R3 yet, or whose buttons got mixed up, is offered once more.

With a foe close by, up belongs to the blade and does not read signs or open doors (E still does). The two keys of a technique need not go down together: up or down still counts a moment after the button. If you bind W or S to something else, use the arrows to aim.

Spirit (the gold bar) fills with every cut that lands, a little when two blades cross, and most with a parry. The scarf's colour shows the dash: bright means ready.

**F3** shows the movement panel: the current state and animation, speed, gravity, the coyote and jump-buffer timers, the dash and the wind. It is there for tuning and for explaining the code.

## Source

- `scenes/`: main, player, room, enemies, `bosses/`.
- `scripts/player.gd` and `scripts/player/states/`: the ronin and his state machine, one script per state. `data/katana/`: the cuts.
- `scripts/skills.gd`: all fourteen skills in one table (name, buttons, text, icon, where each is learned). `scripts/kunai.gd`, `scripts/earth_wave.gd` and `scripts/wind_wave.gd`: what he throws.
- `scripts/arts.gd`: the ten secret arts and the ten yokai who teach them, in one table. `scripts/player/states/art.gd`: what his body does, with every number. `scripts/arts/`: what an art leaves in the world, one small script each. `ui/arts_page.gd`: their page.
- `scripts/omamori.gd`, `data/omamori/`: the twelve omamori, one small file each. `ui/omamori_page.gd`: their page.
- `scripts/player/combat_feel.gd`: how blows feel (recoil, crossed blades, wounds). `scripts/player_effects.gd` and `scripts/player/blade_art.gd`: how they look (the crescents, the slash marks, the ink).
- `scripts/ronin_visual.gd`: which frame he shows, chosen from the ground he covers and the speed of his fall. `scripts/player/scarf.gd`: the cloth.
- `scripts/components/`: shared `Hitbox`, `DeliveryHurtbox`, `HitData`, `CourierHealth`, `DeliveryStrike`, and `Tumble` (how somebody flies who is launched, and how he gets up again).
- `scripts/lab/`: the combat test room, with the boxes of the hit detection and his state on the screen ([docs/COMBAT_UPGRADE.md](docs/COMBAT_UPGRADE.md)).
- `scripts/bosses/`: the shared boss framework, the five guardians, the five mini-bosses and their attacks. `bosses/*.tres` holds their numbers. The yokai of the night parade share `night_yokai.gd` (how they move), `night_attack.gd` (what they throw) and `night_figure.gd` (how they are drawn); each has one script and one `_visual.gd` of its own. `scripts/world/night_sky.gd`: their arenas.
- `scripts/world/breakable_wall.gd`: cracked walls and hidden covers. `scripts/world/ambient_life.gd`: the animals and embers.
- `scripts/samurai_enemy.gd`, `enemies/*.tres`: the ten enemy types.
- `scripts/world/ronin_path.gd`: the three paths. Everything that differs between them is in one table.
- `scripts/world/ronin_rooms.gd`: every room, written by hand, as plain data. `scripts/world/ronin_world.gd`: the regions, the words and the objectives. `scripts/room.gd` builds a room from that data.
- `scripts/world/ronin_quests.gd`: the thieves and their letters, the trials, the Jizō and their gifts. `scripts/champion.gd`: how the thieves fight. `scripts/bosses/kage.gd`: who waits behind the mirror.
- `scripts/world/traps/`: the moving things on the road, one small script each, on the shared `scripts/world/road_trap.gd`. `scripts/world/landmarks.gd`: the great pieces of scenery.
- `scripts/progress.gd`: saves, settings and the ronin's looks. `scripts/controls.gd`: prompts, keyboard and controller rebinding, controllers, vibration. `scripts/sound.gd`: audio.
- `identity/*.tres` (`scripts/identity/character_identity.gd`): each character's palette, signature colour, health-bar frame, name card, intro pose and taunt. `art/character.gdshader`: the white flash, the dissolve, the top-left light, the five tones of every part and the marks of a fight. `scripts/pixel_figure.gd`: how guardians and enemies are drawn (outline, light, afterimages, squash and stretch, all parts of a figure in two draw calls).
- `art/`: every picture of the road, painted by the scripts in `tools/` (`generate_*_art.gd`) and only loaded by the game. `scripts/world/ground_art.gd`, `scenery_art.gd` and `life_art.gd` and `scripts/blow_art.gd` know the pictures and how to lay them. Any of them may be painted over by hand.
- `scripts/world/undergrowth.gd`: the small plants. `scripts/world/traces.gd`: footprints, breath and leaves. `scripts/world/ronin_faces.gd` and `ui/faces_page.gd`: the scroll "Faces of the road", its tales and records.
- `ui/`: menus, HUD, journal, map, name card, kanji warning. `ui/title_stage.gd`, `ui/story_picture.gd` and `ui/cutscene.gd`: the painted title, the letter before the journey and the endings.
- `tools/`: the art and audio generators. `tests/`: the automated checks.

[docs/SCENES.md](docs/SCENES.md) explains how the pieces fit together. Tuning values are exported variables you can change in the Inspector. How hard the game is on each path stands in one table, `scripts/world/ronin_path.gd`. The ronin's speeds, jump, dash, forgiveness, Spirit and cords are on the Player node, in groups; recoil, crossed blades, wounds and ink are on its `CombatFeel` node; the parry's timings are on its state node; the cuts, the Rising and Falling Cut, the three skills and the Iaido Strike are in `data/katana/`; guardians (their rhythm too) and enemies are tuned in their `.tres` profiles; how an enemy is thrown and falls is on `scenes/enemy_samurai.tscn`. Two switches to try: **Dash Eight Ways** on the Player (off, because an upward dash skips parts of the levels) and **Enabled** on its `Scarf` node.

## Saving

Saves live in `%APPDATA%\The Last Delivery Adventure\` (the folder keeps the game's old name, so saves from every version still load):
- `adventure-save.json` (save schema 6; since version 2.5 also the omamori he wears, since version 2.6 also the letters, trials and Jizō, since version 2.7 also the secret arts he wears, since version 2.8 also the record of his fights)
- `settings.json` (volumes, shake, flashes, freeze on blows, fullscreen, the chosen path, best boss-rush time, the ronin's chosen look and the looks earned). The relaxed route of older versions is the Traveller's path now.
- `controls.cfg` (keyboard and controller bindings, dead zone, vibration, and the mappings made for unknown controllers). Key bindings from 2.1's `controls.json` are read once if there is no `controls.cfg` yet.

Saves are written to a temporary file first, then swapped in. Saves of versions 2.4 to 2.8 load as they are (and know the two new skills if their stones are already behind them), and those of versions 2.0 to 2.3 (schema 5) also receive the skills they have earned. Courier-era saves (schemas 1–4) migrate to the matching region and keep beaten guardians, skills, deaths and play time. New Game asks before replacing a save.

## Checks

```powershell
./tools/check.ps1 -Godot 'C:\path\to\Godot_v4.7.2-stable_win64_console.exe'
```

This runs **45 entry points with 6,216 assertions**, all passing. It includes a bot that beats all twenty-one bosses (five guardians, five mini-bosses, the one behind the mirror and the ten yokai) and the five named thieves by real input on the Ronin's path, and a walker that crosses every room and reaches every secret with real key presses. See [tests/README.md](tests/README.md) and [docs/TESTING.md](docs/TESTING.md).

Stills are made by the gallery scripts in `tests/`:
- every room, guardian and menu: `docs/samurai/`;
- the side areas and mini-bosses: `docs/expansion/`;
- the characters' identities: `docs/identity/`;
- the controller screens: `docs/controls/`;
- the harder road of version 2.6, its thieves and its new pages: `docs/road/`;
- the night parade of version 2.7, its gates and the secret arts: `docs/night/`;
- the painted road of version 2.8, the marks of a fight and the scroll: `docs/details/`;
- the moves of version 2.9: `docs/combat-upgrade/`.

`tests/perf_benchmark.gd` measures the frame rate of six busy scenes, with `--rooms` of every room of the road, and with `--yokai` of the ten fights of the night parade (results in `docs/performance/`).

## Windows export

```powershell
& 'C:\path\to\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --export-release 'Windows Desktop' 'builds/windows/The Last Warrior.exe'
```

Keep the EXE and PCK together. The preset excludes `tests/`, `tools/` and `docs/` from the pack. Run the packed check with `--main-pack "The Last Warrior.pck" --headless --audio-driver Dummy --fixed-fps 60 -- --qa-smoke`.

**Smart App Control.** The exported EXE is not code-signed. On a PC with Windows Smart App Control switched on, Windows refuses to start a newly exported EXE. The same game runs with the official, signed Godot program: `Godot_v4.7.2-stable_win64.exe --main-pack "The Last Warrior.pck"`. The Play shortcuts on this PC do exactly that.

## Limits

By hand, two journeys have been finished so far, both along the main road and on the Traveller's path, the gentlest of the three: one in version 2.6, in a little under eleven minutes, and one with the combat upgrade up to stage 4, in thirteen and a half. The Ronin's and the Master's paths, most of the side areas, the night parade of version 2.7, the scroll of version 2.8, key and button rebinding, and the physical PS4 controller or PS2 adapter are covered only by automated checks. Art and audio are generated by code. See [docs/KNOWN_LIMITATIONS.md](docs/KNOWN_LIMITATIONS.md), [docs/ROADMAP.md](docs/ROADMAP.md) and [docs/ASSET_CREDITS.md](docs/ASSET_CREDITS.md).
