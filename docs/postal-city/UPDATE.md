# Postal city redesign — implementation guide

Updated 31 October 2026 using the existing Desktop project as the implementation starting point. Engine: Godot 4.7.2 stable official ed1daf0bf, Standard/GDScript, Compatibility. The [baseline record](BASELINE.md) describes the actual pre-change inspection/run. No normal-play blocker was reproduced in that baseline. The source backup is `../Backups/Before-Postal-City-20261031-215004.zip` relative to the Project folder.

## Representative room first

The Copper Kettle Post Office (h0) now contains the saffron courier, normal movement/combat, a postal terminal, Mara, wind permit, tether reel, safe anchor gap and a Brass Skitter. The 23-check integrated slice verifies real Q motion, charge separation, obstructions, interruptions, a normal-input fight and transition cleanup before the same components are used elsewhere.

Movement remains owned by CharacterBody2D. Dash presentation stays separate from speed/duration/collision. The expressive courier uses a large coat, visible warm face, deep teal scarf, boots, leather satchel and brass lantern. Secondary scarf/coat/satchel movement follows body poses. The folded hook shares its contact path with animation resources. Two ground attacks alternate; the air sweep retains steering. Priorities and cancellation prevent invisible leftover strikes.

Dash visuals have brief lean, stretched burst and recovery, with four world-fixed snapshots, 32-pixel spacing and a compact teal ribbon. Ground attack timings default to 0.06/0.09/0.12 seconds; air uses 0.055/0.085/0.11. The 0.10-second input buffer does not overlap swings. Existing contact flash, directional knockback and finite hit-stop remain shared.

## Lantern Tether

Q holds a visible lantern thread to a fixed PostalAnchor. W/S/up/down and horizontal input prefer an anchor; the default scores distance and facing, with stable route-ID tie breaking. Valid targets are on camera, within 300 pixels and unobstructed by terrain/moving terrain. Highlight and HUD use the same ability state.

Pull speed 535, arrival radius 28, maximum duration 0.78 seconds and cooldown 0.28 are exported. Release momentum is capped (170 speed, 120 upward). Player applies `move_and_slide()`; walls/ceilings stop the pull. There is one airborne tether, refreshed only on actual landing. Tether cannot refresh dash, traverse closed gates or chain indefinitely upward. Jump, attack, dash, hurt, death, room reset and detached anchors cleanly end the action/effect.

The Rainworks high LIFT RELAY is also a machinery interaction: arrival permanently opens the express lift between f2 and the district entrance. This demonstrates a route reward from the signature tool.

## Room purposes

| Stable ID | Current name | Purpose |
| --- | --- | --- |
| h0 | Copper Kettle Post Office | Safe movement/tool lessons, Mara, terminal, first Skitter |
| h1 | The Lantern Rooftops | Upper/lower paths; first Umbrella and Mimic; optional attic |
| keeper | Collector's Crossing | Pre-trigger terminal and Rook |
| h2 | The Drifting-Letter Roof | Cable warning, low Paper Ray recovery, Pip and quiet skyline |
| f0 | Rainworks Landing | Terminal, first Ink Spitter, canal shelter, Ivo, express-lift destination |
| f1 | The Pumping House | First Bell and Ram, upper valve, visible drainage, gate/lift power, return gate |
| f2 | Parcel Lift Exchange | Recallable lift, mixed Umbrella/Bell, Ren's letter and high tether shortcut relay |
| matriarch | The Bellfin Canal | Pre-trigger terminal, three broad floor islands, side ledges, Bellfin |
| t0 | Aerial Sorting Galleries | Combined abilities, varied enemy roles, optional map room |
| t1 | The Tower Window | Suspended ascent, Ada, quiet window, return gate and final terminal |
| warden | The Last Postmaster | Retry terminal, three anchors, actual conveyor floors, sorting-machine fight |
| beacon | The Final Address | Player-controlled parcel placement, network restart, completion |
| secret_letters | Nell's Empty Attic | Observational/platforming letter reward |
| secret_stars | Pip's Map Room | Optional route/anchor letter challenge |

The city has midnight blue, turquoise, coral, saffron and ivory materials with highlighted platform edges. Foreground cables, playable structures, distant buildings/tower, mist/clouds, traffic machinery and rain provide depth. Postal labels, chutes, envelope motifs, copper pipes, lifts and sorting signs recur throughout. The established collision geometry is retained where practical; Bellfin's floor islands and Postmaster's real conveyor sections are new.

## Enemy roster and encounter rules

| Role | Warning and response |
| --- | --- |
| Brass Skitter | Leg compression before a bounded lunge; jump/space then strike |
| Umbrella Guard | Raised umbrella rejects frontal hits with distinct clang/arc; preparation and recovery lower it |
| Ink Spitter | Visible fixed landing mark, one slow glob and finite patch; at most one owned patch, three room-wide |
| Cable Weaver | Camera-visible bright eyes/taut cable, committed descent, ground-range pause |
| Paper Ray | Folded wings, fixed dive, low recovery after every pass |
| Parcel Mimic | Twitch/click, visible opening, gravity-aware leap, vulnerable landing recovery |
| Bell Sentry | Raised clapper and ring; nearby allies get a visible temporary aura, 1.18× movement and shortened recovery |
| Clockwork Ram | Long pressure warning, short charge, wall/edge stop and 2.25-second stun |

All eight share health/hurtbox/finite strike/death infrastructure. Threats do not attack from another room; awareness/line of sight and arena placement bound them. Damage aligns to active windows. Hurt interrupts strikes; death removes owned temporary dangers. Entrances and terminals remain safe. Examples of mixed encounters are the placed Umbrella/Bell pair at f2 and Ram/Cable positioning in the sorting galleries. The three-role automated fixture is a separate stress encounter, not a claim of an extra placed group.

## Bosses

**Rook (24 HP)** is a lean burgundy rival with a large hook and stolen tags. Running slash, leap and returning hook have different preparations and long recovery openings. Half health adds familiar combinations/anchor repositioning. Defeat is surrender, followed by a short conversation and a persistent witness NPC. The gate opens without killing the character. Rook has been defeated with dash and tether disabled in the normal-input scenario.

**Bellfin (30 HP)** uses a flowing translucent sea-green body, broad fins, pearl/coral highlights and loose brass bells. Surge, dive and marked droplets are finite and spaced. Its head/side returns to ground melee range after each sequence. Half health sheds bells and combines familiar patterns. Victory lowers the water and reveals the tower route. Three broad platforms have short visible gaps and raised side ledges; anchors offer repositioning.

**Last Postmaster (40 HP)** is a black-enamel/gold sorting machine with clock face, BOX00 chamber and two stamping arms. Lamp-marked stamps, red-crossed hazardous parcels and a separated letter stream are distinct. Recovery opens the central mechanism to melee; closed armour cannot be damaged. Half health changes rhythm and lights cracks. Actual floor conveyor velocities stop on defeat, arms lower and the final route opens. Q provides a practical alternate escape from stamps, including the central SERVICE anchor.

BossBase owns reveal, control lock, phase transition, gates, immediate defeat safety, cleanup and retry. Each script owns its attack choices. Profiles expose health/recovery/lifecycle timing. Every arena has a terminal before its trigger. All three have normal-input victory evidence; lifecycle fixtures separately test every attack, phase, pause, retry and JSON reload.

## Exploration, interface and completion

Nell→Mara, Ren→Ivo and Pip→Ada form three optional personal deliveries. Each has unique collection and recipient state, short writing and an original illustrated postcard. Scarf choices unlock with deliveries; three deliveries add an ending line. Mandatory progression does not depend on any letter.

Mara, Pip, Ivo, Ada and surrendered Rook have brief dialogue. E/Space advances; Escape skips. The world pauses while conversation/map/pause is open, including nearby attacks, projectiles, lifts, conveyor timers and active-play time. Quiet roofs, canal shelter and tower window separate encounters.

HUD health uses postage seals; WIND and Q THREAD derive from controller readiness. Discovered map hides unknown rooms, shows visited terminals/current location and opened shortcut links. Title has moving city/letters; all menu options remain usable by keyboard. Music/SFX levels, shake and unlocked scarf selection persist.

District music/ambient loops and distinct postal combat warnings are original synthesis. 118 included WAVs comprise 110 effects, five music tracks and three ambient loops. Audio information is also visible.

The Postmaster's defeat exposes a slot but does not auto-deliver. The courier must walk forward and press E. The parcel moves into BOX00, windows brighten, machinery/traffic resumes and letters cross the city. Completion shows active time, deaths and deliveries; Return to Title, confirmed New Adventure and completed-save replay work.

## Migration, fixes and evidence

[Schema-3 migration](MIGRATION.md) preserves old abilities/items/bosses/routes, grants legacy tether and repairs invalid locations. During implementation, tests found and fixed typed dialogue-array return, ceiling-based ground targeting for Cable/Ink, JSON numeric version comparison and malformed tether-field conversion. The final input route uses real tether motion; diagnostic counters distinguish actual casts/pull frames from readiness checks.

See [test record](../TESTING.md) and [raw output](test-results.txt). The 56.67-second movie is a staged showcase with player protection/injected boss phase/defeat damage, not an uninterrupted playthrough. Thirty-six in-engine screenshots are included in this folder. No full human first-time pacing/audio review or second-machine test has been performed. Art/audio remain compact procedural assets, and legacy content-specific tests are retained only as history.

