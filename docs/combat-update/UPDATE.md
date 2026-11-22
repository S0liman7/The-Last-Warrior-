# Combat and boss update

This is an update to the existing Godot adventure. The original player movement constants, enemy types, shrine upgrade, machinery, optional rooms, shortcuts and delivery ending remain integrated.

## Courier

The shared `CourierRig` draws both the leading courier and immutable dash snapshots. Dash has a very brief lean/preparation, a stretched burst with compact teal ribbon/particles and a recovery blend into actual locomotion. Up to four afterimages are spaced every 32 pixels and fade over 0.17 seconds. They remain at their original world positions. Wall contact, interruption, death and transitions stop spawning; death/transitions clear effects.

Three `StaffSwing` resources define two alternating ground arcs and one compact air sweep. Their geometry drives both the drawn staff tip and collision query. Ground timing is 0.06 / 0.09 / 0.12 seconds for anticipation/contact/recovery. Air timing is 0.055 / 0.085 / 0.11. Only active contact enables damage; target IDs enforce one hit per swing. Successful contact produces a pale-gold burst, impact sound and restrained hit-stop. Misses use quieter audio.

The 0.10-second recovery buffer starts a new swing after the old one closes. Dash cancels recovery and discards the buffer. Hurt cancels the active action. Priority: death, hurt, dash, attack, air, run, idle.

## Encounters

| Boss | Silhouette / material | Pattern / retaliation |
| --- | --- | --- |
| Rootbound Keeper | Low heavy root creature, long forelimbs, uneven branch crown, layered bark/stone, amber sap | Raised-arm slam, marked travelling roots, short lunge. Generous recovery; beatable before dash. Bark breaks at half HP. |
| Veilwing Matriarch | Floating narrow body, four asymmetric stained-glass wings, violet/silver/cyan | Fixed diagonal dive, spaced slow fan, marked falling spores. Every sequence ends with a low, reachable recovery. Brighter inner patterns at half HP. |
| Beacon Warden | Broad bronze/iron armour, exposed joints, chained chest core, broken rotating shoulder frame | Staff sweep, two floor waves, marked vertical beam. Chest panels open during recovery; armour otherwise deflects staff. Phase cracks expose the core. Weapon drop, stopped frame, flicker and collapse finish the encounter. |

Boss profiles expose HP (24 / 28 / 44), recovery (2.15 / 3.1 / 2.0 seconds), entrance and defeat timing. Warning/speed exports live on each inherited boss scene. The shared base owns intro, phase, recovery, abort and defeat cleanup. Boss hazards have separate harmless warnings and finite active durations.

Two new rooms place the Keeper between Hanging Roots and First Wind, and the Matriarch between Lantern Lift and Broken Procession. Each has a safe lantern before the trigger. Warden remains before Waiting Light. Boss exits open and victory saves immediately.

## Save compatibility

Schema 2 adds `keeper_defeated` and `matriarch_defeated`. Schema-1 saves migrate according to earned dash, visited regions and checkpoint, allowing already-passed encounters to remain passed. Early saves fight the additions normally. Abilities, keepsakes and previous flags are retained. Completed saves still resume at the final shrine.

## Delivery and evidence

- Current Godot project: open `project.godot`, press F5.
- Source and Windows ZIPs: `builds/`.
- Before-update source backup: `builds/Before-Combat-Update-20261016-195109.zip`.
- Staged 23-second recording: `builds/captures/combat-update.ogv`.
- Rendered PNG evidence: this folder.
- Exact automated results, fixture boundaries and pending human tests: [TESTING.md](../TESTING.md).
- Actual assertion output: [test-results.txt](test-results.txt).

The final verification passed 234 assertions, all three normal-input encounter victories, and 14 Windows packed checks in both headless and graphical runs. Human continuous completion, pacing, audio review and other hardware remain pending.
