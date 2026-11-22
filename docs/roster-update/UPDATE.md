# Enemy roster and boss redesign

Date: 2026-10-18. Godot **4.7.2 stable**, GDScript, Compatibility renderer.

This update modifies the existing Desktop working copy. Movement, courier animation, connected rooms, dash progression, checkpoints, shortcuts, keepsakes and the delivery ending remain integrated. No external raster artwork is required: the new creatures use the project's original shaded vector art and procedural animation.

## Four new reusable enemies

| Enemy | Readable sequence | Counterplay |
| --- | --- | --- |
| Hollow Guard | Raised cracked shield → lowered-shield spear draw → short thrust → long open recovery | Front staff blows are blocked only while guarding; flank, space the spear, or strike the lowered shield. |
| Ceiling Weaver | Bright eyes / tightened ceiling thread → fixed landing warning → descent → ground recovery → climb | Dodge the locked target, then strike near the ground. Activation requires camera visibility and line of sight. |
| Spore Drifter | Bounded hover → bright bell charge → marked spore landing → brief patch → low recovery | Move off the mark. The Drifter descends to standing staff height after releasing its spore. |
| Burrowing Shardling | Visible digging → moving dust/crack → stopped emergence mark → one claw strike → exposed recovery | Keep moving, then punish recovery. The target locks before emergence. Burrowing checks continuous floor, walls, spikes and checkpoint exclusion. |

Each has idle, movement, preparation, attack, hurt and death poses. Damage cancels regular attacks. Death disables all damage immediately and cancels emitter-owned spores. Distinct shield feedback is separate from pale-gold damaging impacts. Eight new synthesized sounds accompany warnings, attacks and shield blocks.

### Integrated placement

| Room | New encounter |
| --- | --- |
| Hanging Roots (h1) | Solo Guard introduction at x1110 on wide stone |
| First Wind (h2) | Solo Weaver introduction, ceiling anchor at x470 |
| Overgrown Intake (f0) | Solo Drifter introduction near x2550 |
| Fungal Works (f1) | Solo Shardling introduction near x3020 |
| Lantern Lift (f2) | Guard + Drifter on broad first floor; Weaver protects the optional elevated reward route |
| Broken Procession (t0) | Guard + Weaver platform encounter; separate Shardling / moth pressure |
| Optional Archive | Guard near the reward approach |
| Optional Observatory | Guard, Drifter and existing moth across the optional route |

Short signs precede the solo introductions. Existing enemies elsewhere are retained. New enemies start away from arrival points and checkpoint exits. The three-role automated fixture places a Weaver with the existing f2 Guard/Drifter pair to stress their combined behavior; it is a separate test fixture.

## Three distinct boss anatomies

**Rootbound Keeper:** a giant puppet with a cracked pale-ceramic face, uneven near-black wooden torso, amber roots and asymmetrical woven arms. Thick ceiling vines pull the body; the heavy arm drags, rises and slams while the thin arm leads lunges. The face breaks at half health. Suspension vines never deal damage. The actual heavy-hand pose supplies the slam hitbox; the active strike starts after the hand reaches ground level. The encounter remains before dash.

**Veilwing Matriarch:** a small luminous body and circular crest surrounded by layered ivory/violet silk wings. Folded fabric signals the dive, a fan pose signals projectiles, and drooping wings expose the central body during recovery. Thin silk is translucent and cyan markings/frayed inner layers brighten in phase two. Long ribbons shorten with floor clearance so they remain readable during melee recovery. Every sequence ends within staff range.

**Beacon Warden:** a tall black-ceramic and aged-gold knight with a narrow waist, one oversized shoulder, a heavy split cloak, small head/high collar and lantern-headed polearm. The torso anticipates the staff; feet plant for heavy strikes. The chest opening powers the beam and exposes the core during recovery. Phase two fractures the ceramic and brightens its cracks. Defeat drops the weapon, dims the chest and slowly kneels over 3.4 seconds. Damage is disabled as soon as health reaches zero.

All bosses retain their prior IDs, patterns, checkpoints, phase timing framework, health-bar presentation and progression gates. Save schema 2 and the flags `keeper_defeated`, `matriarch_defeated`, `warden_defeated` are unchanged. No new required permanent fields are introduced. Existing save migration remains in place.

## Editing and tuning

- `enemies/*.tres`: health, awareness, warning/recovery durations, patrol speed, collider size/centre, accent.
- `scripts/enemy_guard.gd`, `enemy_weaver.gd`, `enemy_drifter.gd`, `enemy_shardling.gd`: exposed attack/movement tuning.
- `scripts/enemy_tactical.gd`: shared lifecycle, safe terrain queries and visibility checks.
- `scripts/components/strike_area.gd`: active-only player-targeted strike, unique target IDs.
- `scripts/enemy_visual.gd`: anatomy, posing and material rendering for all four.
- `bosses/*.tres`: HP, body/hurt dimensions, intro/recovery/phase/defeat settings.
- `scripts/boss_visual.gd`: three redesigned boss rigs; `boss_pose.gd` shares Keeper hand positions with damage geometry.
- `scripts/world_data.gd`: placements and introductory signs.
- `scripts/enemy_spore.gd`: emitter-owned marked hazard, reusing the existing hazard lifetime.
- `room.gd` / `main.gd`: transient hazard cleanup and death/retry integration.

Enemies use the existing authoritative Health/Hurtbox pipeline. Guard block filtering is directional. Room-local spore caps are three total and one per emitter. No checkpoint or boss victory state is owned by enemy scripts.

## Verification actually performed

| Check | Result |
| --- | --- |
| Resource import / configured main scene | Passed |
| Six assertion suites | **279 checks passed** |
| Four isolated new enemies, normal input | Four victories, ordinary five HP / staff damage |
| Placed f2 pair + separate three-role fixture, normal input | Two victories, five HP remaining |
| All three bosses, normal input | Three first-attempt victories; Keeper with dash locked |
| Windows x64 release export | Succeeded |
| Packed release, headless and graphics enabled | **26 checks passed in each mode** |
| Fresh source ZIP, without original import cache | Import, resource load and all **45 roster checks** passed |
| Actual installed Desktop executable, graphics enabled | **26 checks passed**, exit 0; EXE/PCK hashes match tested export |
| Rendered inspection / staged recording | All four enemies, three boss warnings/recoveries, phase changes and Warden kneel inspected |

Input victories use actual movement, jump, dash where unlocked, and staff input; no HP/immunity or direct-damage override during fights. State/lifecycle tests intentionally inject damage to isolate interruption and cleanup rules. The showcase also stages attacks and injects phase/defeat damage for visual coverage.

Tests cover frontal block versus rear hit, open recovery, camera-gated ambushes, fixed targets, visible warning delay, low flying recovery, burrow gap/wall/checkpoint rejection, hazard caps, pause, hurt cancellation, death/retry, room transitions, stable saved boss flags, route/shortcut support and the final ending. See [test output](test-results.txt) and [full testing record](../TESTING.md).

Human continuous completion, first-time pacing, manual combat/audio balance and a second computer remain untested. Automated success demonstrates a practical strategy rather than proving every attack combination is fair in every situation.

## Preview

`builds/captures/roster-update.ogv`: **2,422 frames, 40.37 seconds, 60 FPS, 1152 × 648**, with generated audio. Requires an Ogg Theora-capable player. Desktop also includes `Roster Preview.ogv`.

- [Guard shield](01-guard-block.png)
- [Weaver warning](weaver-warning.png)
- [Drifter spore mark](drifter-spore-mark.png)
- [Shardling stopped crack](shardling-crack.png)
- [Keeper warning](keeper-warning.png) / [broken face](keeper-phase-two.png)
- [Matriarch silk](matriarch-warning.png) / [inner layers](matriarch-phase-two.png)
- [Warden open chest](warden-recovery.png) / [kneeling defeat](warden-kneeling.png)

Recreate recording with `tools/record-combat.ps1 -Godot "C:\path\Godot_console.exe" -Showcase roster`.

