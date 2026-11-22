# Abilities update — implementation guide

Updated 14 November 2026 on the Desktop project. Engine: Godot 4.7.2 stable official ed1daf0bf, Standard/GDScript, Compatibility. Game version **1.2.0**. The pre-change source is `../Backups/Before-Abilities-Update-20261114-145724.zip` relative to the Project folder. Before any edit, all eleven existing checks passed (510 assertions, 13 normal-input victories).

This update adds **four learned abilities** and **a new hero look with three alternative outfits**. The route, rooms, enemies, bosses, health values and save schema version are unchanged. Every new ability is optional: the whole game can still be finished with the original moves, and the automated route checks still prove that.

![The Storm Umbrella](14-storm-umbrella.png)

## The four abilities

| Ability | Where it is learned | Keyboard | Controller | What it does |
| --- | --- | --- | --- | --- |
| **Paper Darts** | Talk to Rook after his surrender (Collector's Crossing) | F or L | RT | Throws a folded letter straight ahead. Three in the satchel; each refolds 1.5 s after use. One hit per dart. Stops at walls. Raised umbrellas and closed armour still block. |
| **Storm Umbrella** | The stand past Ivo's shelter, Rainworks Landing | Press Space again in the air and hold | Press A again in the air and hold | Falls at 88 px/s instead of up to 780, at full running speed. Letting go, attacking, throwing, dashing or tethering closes it. |
| **Updraft** | The stand at the start of the Parcel Lift Exchange | Space again in the air | A again in the air | A second, somersaulting jump (−505 px/s). One per airborne period; landing refreshes it. Releasing early shortens it, like the first jump. |
| **Parcel Slam** | The stand at the entrance of the Aerial Sorting Galleries | In the air: S or down + attack | In the air: down + X | A 0.09 s hang, then a 980 px/s drop. Landing hits machines within 92 px for two damage; striking a machine on the way down bounces the courier up. 0.2 s recovery. |

Each district now teaches something: darts after the first boss, the umbrella on arrival in the Rainworks, the second jump before Bellfin, and the slam on arrival in the tower.

### Rules that keep the old game intact

- **Nothing changes until an ability is learned.** The boss input scenarios, which never learn one, finish with exactly the same health and frame counts as before: Rook 5 HP in 1245 frames, Bellfin 3 HP in 1512, Postmaster 5 HP in 3840.
- **The umbrella only opens from a press made in the air**, held for at least 0.14 s. A jump held from the ground never glides. The delay matters: during testing, a jump pressed just before touching down opened the umbrella, floated the courier past the 0.12 s jump buffer and swallowed the jump. The delay is longer than the buffer, so a buffered jump still fires on landing. A test now covers exactly that case.
- **The press that releases the Lantern Tether does not also flip.** A second press does.
- **Only landing refreshes** the second jump, as it already did for dash and tether. Neither the second jump nor the slam bounce restores the dash or the tether.
- The right trigger moved from dash to Paper Darts. Dash stays on RB and B; the polish-update test was changed accordingly.

## The new look

The default outfit is now **Wayfarer**: a wide-brimmed rider's hat with an undelivered letter tucked in the band, a bandana over the face, and a long belted saffron duster that sweeps behind the legs. Settings has an **Outfit** button that cycles four looks, with a large live preview beside the card:

| Outfit | Look |
| --- | --- |
| Wayfarer (default) | Rider's hat, bandana, saffron duster |
| Night Owl | Indigo night cloak, a shadowed hood with only two bright eyes, a glowing cyan scarf |
| Air Mail | Ivory flight jacket with fur collar, leather flying cap, brass goggles, coral scarf |
| Classic Saffron | The original slouched hood and poncho, unchanged |

Earned scarf colours (coral, ivory) still apply on top of any outfit. The choice is stored in `settings.json`; an unknown value is ignored. The title screen shows the chosen outfit.

![Outfit picker](21-outfit-wayfarer.png)

## How it is built

- `scripts/courier_abilities.gd` (**CourierAbilities**, a child node of Player, like Combat and Tether). It owns charges, timers, the glide and slam states and hit bookkeeping. It never moves the body: Player still applies every velocity with `move_and_slide()`, and asks the component "may I?" (`can_air_jump()`, `can_slam()`, `can_throw()`) and "with what velocity?" (`slam_motion()`, the glide fall cap). That is the same contract the Lantern Tether already followed. Player calls its `tick()` and `after_move()` explicitly, so the order of events inside one physics frame never varies.
- `scripts/paper_dart.gd` is a room child: pause freezes it and a room change frees it. It moves by ray-casting against terrain (layers 1 and 10) and strikes through the target's own `DeliveryHurtbox`, so blocking rules live where they always did.
- The slam's two hits use one shape query each against hurtbox layer 5 (bit 16). Each target is struck once per slam.
- `scripts/courier_skins.gd` (**CourierSkins**) holds outfit names, palettes and "kits" (which head, torso and scarf the rig draws). `scripts/courier_rig.gd` gained the hat, the hood with bright eyes, the aviator cap, the duster, the flight jacket, the umbrella, slam and throw poses, and the somersault. A throw replaces only the arms; the legs keep the movement underneath. Classic looks exactly as before.
- `Progress` saves `abilities` as an **optional field of schema 3**. Saves from 1.1 or earlier load with no new abilities; older builds ignore the field. Unknown or repeated names are dropped; a malformed field fails gracefully like any other malformed field.
- Ability stands are a new interactable kind, `ability`, placed by `postal_city.gd`. Lessons are written with `{jump}`, `{attack}`, `{throw}` and `{down}`, so they name keys or pad buttons to match the device in use.
- The HUD gains a third status line with three paper-dart pips once darts are learned. The controls page lists every ability; rows not yet learned are dimmed and say where they are found.

### Things worth knowing when editing

- New lesson keys are named `ability_*`. The obvious name `umbrella_lesson` already belongs to the Umbrella Guard's sign; reusing it was a compile error.
- In this engine version, `Input.action_press()` called from a test registers on the **next** physics frame. A test "tap" must hold an action for two frames, and a landing is seen one frame before the courier's own refresh runs. `tests/abilities_test.gd` has helpers for both.
- `CourierSkins` and `CourierRig` must not name autoloads, because test scripts reference them before the singletons exist (the same rule as `PostalCity`).

## Evidence and limits

`tools/check.ps1` now runs twelve entry points: **603 assertions across ten suites**, the resource-load check and the three boss input victories. The earlier 510 assertions all still pass. The new `abilities_test.gd` adds 93, using ordinary input for every ability: before learning, where each is learned, its rules, its interruptions, saving, and every outfit. The exported Windows build passed its packed checks headlessly and with graphics (see [TESTING.md](../TESTING.md)).

Stills in this folder: four outfit contact sheets (`outfit-*.png`, from `tests/skin_preview.gd`, every pose large and at play size) and in-game shots of each ability, the HUD, the controls page and the outfit picker (`10-*` to `22-*`, from `tests/abilities_showcase.gd`). All were inspected. The first contact sheets showed scarves that were too long and an umbrella panel that failed to triangulate; both were fixed before these final renders.

Not verified, and not claimed:

- Nobody has played the abilities yet. Whether the darts make some fights too easy, or the slam too strong against the Postmaster's open core, is a balancing question for human play. Every number is an exported property on the Abilities node.
- No new sounds were made; the abilities reuse existing cues at different pitches. Nothing was listened to.
- No physical controller was used, as before.
