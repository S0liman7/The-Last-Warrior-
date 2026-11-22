# Postal city redesign — actual baseline

Inspected 31 October 2026. Existing Desktop Project is the implementation starting point. A full source backup was created in ../Backups/Before-Postal-City-20261031-215004.zip before changes.

Engine on this PC: Godot 4.7.2 stable official ed1daf0bf, GDScript, GL Compatibility.

## Run before changes

All nine existing source checks passed: resource loading; 13 vertical-slice, 71 adventure, 32 traversal, 52 combat, 66 boss-lifecycle and 45 roster assertions (**279 assertions**); four isolated enemy wins, two mixed encounters and three boss wins using normal input (**nine victories**). Logs: delivery-postal-baseline.log in the Windows temporary folder. No reproducible normal-play blocker was found in this run.

## Retained foundation

- CharacterBody2D movement, variable jumps, coyote time, buffering, wall-aware dash and moving-platform carry.
- Two ground swings and an air swing, per-swing target tracking, authoritative Health/Hurtbox, interruption cleanup and finite hit-stop.
- Fourteen connected rooms, optional branches, checkpoints, power/recall puzzle, shortcuts, map, title/pause/settings, death/retry, JSON saving and ending.
- Shared enemy/boss lifecycle, telegraphs, recoveries and original procedural artwork/audio.

## Required replacement or repair

- No tether input, anchor selection or tether collision/momentum rules exist.
- Current fiction, terrain, objects, art and UI describe an underground kingdom, rather than a postal city.
- Courier has a blue coat and straight staff; expressive saffron travelling gear and a folding hook are missing.
- Existing roster has seven roles; Parcel Mimic, Bell Sentry support and wall-stunned Ram need implementation. Legacy contact damage is continuously active; new actors must use visible active strikes.
- Keeper, Matriarch and Warden anatomy/attacks do not represent Rook, Bellfin or the sorting machine.
- Keepsakes have no recipients or completed-delivery state.
- Save schema 2 rejects unknown checkpoint locations instead of repairing them; new abilities, recipient progress and renamed milestones need explicit migration.
- Music has exploration/boss tracks only. Postal district arrangements, environmental cues and tether sounds are missing.
- Human first-time pacing, balance, audio mixing and second-computer compatibility are unverified. The new 30–45 minute target must be measured, not presented as established.

Original pre-redesign diagnostics remain useful as historical evidence; assertions tied to replaced enemies/story/bosses are not proof of the redesigned content. The updated verification record will distinguish regression checks from new tests.

