# Save schema 3 and explicit compatibility

`scripts/progress.gd` is the authoritative persistent-state owner. User directory and filenames are unchanged: on Windows, `%APPDATA%\The Last Delivery Adventure\adventure-save.json` and `settings.json`.

## Current payload

Schema 3 contains checkpoint room/position, dash, tether, collected `letters`, completed `deliveries`, flags, visited rooms, activated checkpoints, deaths, active play time and completed-game state. Settings are separate: music/SFX volumes, shake toggle and scarf colour. The internal legacy `keepsakes` property aliases collected letters; it is not a second independent inventory.

Known collectible IDs remain `letter,bell,star`. Old keepsakes become collected letters without inventing completed recipient deliveries. Deliveries are filtered to letters actually collected; both arrays deduplicate. Unknown room/item IDs are filtered. New fields default to no completed personal deliveries. Legacy versions 1/2 receive tether so the added tool does not strand existing progress. Mid/late checkpoints ensure both movement permits.

## Milestone aliases

| Old flag | Postal equivalent |
| --- | --- |
| keeper_defeated | rook_defeated |
| matriarch_defeated | bellfin_defeated |
| warden_defeated | postmaster_defeated |
| works_power | pump_power |
| hollow_shortcut | rooftop_return |
| spire_shortcut | tower_return |
| dash_shrine | wind_permit |
| delivered | parcel_delivered |

Aliases are maintained in both directions through `set_flag()` and loading. New `tether_permit` and `rain_shortcut` default absent. Stable room IDs are unchanged, including old boss arena IDs; new fiction does not invalidate locations.

Version 1's earlier boss-insertion migration is applied first: progress beyond those old encounters implies the inserted bosses were cleared. Postal remapping follows. This preserves the previous compatibility rule instead of asking old players to repeat earlier bosses.

## Safe locations and completed saves

Valid permanent checkpoint IDs are h0, keeper, f0, matriarch, t1 and warden. Their ordinary safe retry location is (170,600); t1 also permits its final terminal at (3550,600). A saved position farther than 100 pixels from the corresponding safe terminal is repaired. An unknown checkpoint falls back to h0 and its safe coordinate. Unknown visited/checkpoint IDs are removed.

Completed or Postmaster-defeated saves resume at t1 (3550,600), with dash/tether enabled. A recorded boss victory prevents boss/gate recreation. The player may revisit the final slot and replay the ending.

## Validation and writes

Versions other than 1, 2, 3 fail gracefully; malformed JSON, wrong boolean/string/array fields, nonfinite coordinates or negative/nonfinite counters fail validation. JSON numbers are floats, so version validation uses numeric equality rather than type-sensitive array membership. Missing optional new fields receive defaults. Optional tether fields, when present, must be booleans.

Continue enables only for a valid save. New Game asks for confirmation whenever a save file exists, including an invalid/future-format file. Loading migrates in memory; the next ordinary save writes schema 3. Writes go to a temporary file and replace the target only after serialization. Save failures produce a visible message. This update does not silently replace the user's existing save during QA.

## Verified scenarios

The current adventure suite tests real version 1/version 2 JSON migration, all aliases, invalid coordinates and room IDs, unknown visited rooms, duplicate items, current round-trip, future format, malformed JSON/tether, missing files, valid Continue, invalid-file replacement confirmation, all three boss reloads, final completion/replay and confirmed restart. QA uses test mode plus isolated scratch paths. See `../TESTING.md` for actual execution results.

