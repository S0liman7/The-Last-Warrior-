# Polish update — implementation guide

Updated 12 November 2026 on the existing Desktop project. Engine: Godot 4.7.2 stable official ed1daf0bf, Standard/GDScript, Compatibility. Game version **1.1.0**. The pre-change source is `../Backups/Before-Polish-Update-20261112-003443.zip` relative to the Project folder. Before any edit, all ten existing checks passed (420 assertions, 13 normal-input victories).

Nothing about the route, rooms, enemy roles, boss patterns, health values or save schema changed. This update is about comfort: fewer lost minutes after a loss, more ways to hold the game, clearer feedback, and one real bug.

![A terminal saving the route as the courier walks past](06-terminal-saves-in-passing.png)

## Why these changes

The save on this PC at the start of the work recorded about seven minutes of play, four losses, three visited rooms and **no activated terminal**. Terminals only became the retry point when the player pressed E at them, so each loss at Rook's crossing returned the courier to the first post office. That is one play session, not a playtest, but it pointed at the retry loop rather than at boss numbers. Boss and enemy tuning were deliberately left alone; `docs/ROADMAP.md` still asks for human balancing.

## What changed

### Terminals save as you pass
Walking within 74 pixels of a postal terminal, on the ground, makes it the retry point and writes the save. A small `ROUTE SAVED` note, a ring and a teal pennant on the terminal show it. Resting (the interact button) still restores health on the standard route, so the terminal remains a deliberate stop. Tower Window has two terminals; whichever was reached last is used. `Main._reach_terminal()` owns this; `Room.checkpoint_near()` finds the terminal; `Progress.activate_checkpoint()` is unchanged.

### Relaxed route
A Settings toggle. Eight health seals instead of five, and terminals restore health as the courier passes. It can be switched while paused; seals are added or trimmed at once, never below one. After three losses in the same room the retry message mentions the option, once per three losses. `Progress.max_health()` is the single source; `Main._sync_health()` applies it.

### Controller support
Every action has pad bindings in **Project Settings → Input Map**, alongside the keyboard and mouse ones:

| Action | Controller |
| --- | --- |
| Move / choose anchor | Left stick or D-pad |
| Jump | A |
| Parcel-hook | X |
| Dash | RB, right trigger or B |
| Lantern Tether (hold) | LB or left trigger |
| Interact | Y |
| Map | Back / View |
| Pause | Start |
| Menus | D-pad or stick, A to choose, B to go back |

A stick behaves like keys: any tilt past the dead zone is a full-speed run, so jump distances match the keyboard. Dead zones are 0.35 for movement/aim and 0.5 for the triggers. `ui_accept` and `ui_cancel` gained A and B because this engine version does not bind them by default.

The new `Controls` autoload (`scripts/controls.gd`) tracks the device used last and supplies its names. The HUD prompt bar draws a key cap or a round pad button; the tether line, dialogue buttons, map button and the route notices themselves switch names. Tutorial copy in `postal_city.gd` now uses `{move}`, `{jump}`, `{attack}`, `{dash}`, `{tether}`, `{aim}` and `{interact}`; `Main.speak()` fills them in. Rumble follows the existing shake setting.

### Fullscreen
F11, or the Settings toggle. Borderless fullscreen, stored in `settings.json`. A maximised or resized window is left alone.

### One bug fixed
`Main.load_room()` locks the courier and fades the screen for 0.16 seconds while the old room keeps running. A hit that landed in that window defeated a courier whose retry was ignored because a transition was in progress; the next room then held a defeated, locked courier with no way out except Return to Title. The courier is now protected for the length of the fade. `polish_update_test.gd` reproduces the hit and checks the transition completes with a living courier.

### Feedback
- `scripts/world_fx.gd` is a decorative layer owned by each room: dust on jump, dash and landing, sparks on every landed hit, paper scraps and a ring when a machine stops, a larger burst when a boss falls, dust under stamps and surges. It has no collision, no children and no effect on movement; it is freed with its room.
- `scripts/health_pips.gd`: regular enemies show their remaining hits for about two seconds after each landed hook.
- `ui/screen_tint.gd`: a soft red edge when the courier is hurt, and a slow pulse (plus an outlined seal) on the last health seal.
- The boss bar keeps a pale strip behind the fill that drains more slowly, so recent damage is visible.
- Music cross-fades over 0.9 seconds between district and boss themes instead of cutting. Ambience no longer restarts at every doorway inside one district.

### Menus
- Pause and map show **the next step of the route** in one sentence, from real progress flags (`PostalCity.objective()`), plus any letter being carried.
- The title describes the Continue slot (room and time) and focuses Continue when a save exists. It also shows the version.
- Conversation text is written out at 95 characters per second. The first press completes the line; the next turns the page.
- Controls lists keyboard and controller side by side.
- Settings keeps the cursor on the control that was just changed.
- The press that closes a menu or conversation no longer also jumps, dashes or swings (`Player.action_block`, 0.1 seconds).
- Escape, or B, now also backs out of the New Game confirmation.

## Things worth knowing when editing

- `PostalCity` and `DeliveryWorld` must not name autoloads (`Progress`, `Sound`, `Controls`). The QA scripts reference those classes before the singletons exist, and a reference fails to compile there. `PostalCity.objective(progress)` takes the node as an argument for that reason.
- `Progress.test_mode = true` now resets settings to defaults, so QA never inherits the player's relaxed-route or fullscreen choice and never writes `settings.json`.
- `player_effects.gd` (dash images, impact flash) is unchanged and still asserted by the combat suite. New effects go in `world_fx.gd`, not there.
- Interaction prompts no longer start with `E   `. `Interactable.prompt()` returns the action only; `ui/prompt_bar.gd` draws the key or button.

## Evidence and limits

`tools/check.ps1` now runs eleven entry points: **510 assertions across nine suites**, the resource-load check and the three boss input victories. The 420 earlier assertions are unchanged and still pass; the 13 input victories finish with the same health and frame counts as before, so the new code did not alter combat timing. The new suite adds 90 assertions. The exported Windows build passed **45 packed checks** headlessly and with graphics, with empty stderr. Raw output is in [test-results.txt](test-results.txt); the record is in [TESTING.md](../TESTING.md).

Eighteen in-engine stills are in this folder, produced by `tests/polish_showcase.gd`. They were inspected for layout and visibility; dust, sparks and the low-health pulse were strengthened after the first capture because they were too faint to see.

Not verified, and not claimed:

- **No physical controller was connected.** Pad input was exercised by sending real joypad button and axis events through the engine's input pipeline. Button layout comfort, trigger feel, rumble strength and non-Xbox pads need a person with a controller.
- **Fullscreen was not observed on a monitor.** The setting, the F11 action and persistence are tested; the window-mode call is skipped in headless runs.
- **Nothing was listened to.** The cross-fade and the landing step were checked as code and for a clean exit only.
- The relaxed route and the passing-save change were not played by a new player. Whether they make the first hour feel right is still a human question.
