# Midnight theme and detail pass

The game now uses deeper navy/charcoal environments, muted violet in the Spire, desaturated green in the Works, teal movement effects and warm amber lamps. Platform edges retain a bright, narrow top line. Enemy artwork, attack warnings and interactable lights stay distinct from the subdued background scenery.

## Added detail

- Recessed windows, roof ribs, arch stones, rock seams, slender light shafts and thin haze bands in the parallax background.
- Uneven shaded masonry, mortar, chipped edges, cracks, engraved maker marks, moss and small luminous stems on terrain.
- Hollow alcoves, broken columns and climbing roots; Works pipe joints, valve wheels, gauges and fungal gills; Spire memorial panels, conduits and bolts.
- Gently moving torn banners. The new WorldDetails node is room-local, decorative and pausable; it creates no physics bodies or hazards.
- A midnight-blue courier coat and hood shadow, bright teal scarf, extra satchel stitching, repair seams, brass delivery badge, staff grip wraps and lantern frame detail.
- Charcoal menu/button surfaces, subtle framed corners and compact dark HUD panels. Keyboard focus remains teal and clear.
- Updated the two old Warden hints to describe its current beam and exposed-chest recovery.

Level geometry, movement, combat timing, HP, save schema and progression remain the same.

## Edit the look

`art/courier_style.tres` owns the courier palette. `background.gd` owns the three parallax palettes. `terrain.gd` owns the surface/edge colours. `world_details.gd` draws region props behind gameplay at z = -2. Interface colours and panel treatment live in `ui/interface.gd`.

## Desktop delivery

The Desktop installation contains Project (all editable source/assets), Game (the Windows export), Backups (source ZIP), a still preview and the 14.52-second Ogg Theora preview. Play Game and Edit Game shortcuts are inside the folder, with matching shortcuts on the Desktop. Existing Documents files remain available. The Desktop Project is the working copy for future editing.

`tools/install-desktop.ps1 -Godot "C:\path\Godot.exe"` builds this layout from the current source/Windows ZIPs. It extracts with path validation, writes Unicode-safe Windows shortcuts and creates a new timestamped folder if an existing installation is present, preserving later edits.

## Validation

The full source regression passed 234 assertions and three normal-input boss victories. Rendered all three regions, Warden, title, pause/settings and lantern lighting. Recorded 871 frames at 60 FPS (14.52 seconds), 1152 × 648. See the screenshots in this folder and `builds/captures/midnight-update.ogv`. The clip uses controlled room placement for visual inspection.

Windows packed verification and Desktop copy verification are recorded in test-results.txt. Human display/brightness and first-time pacing reviews remain pending.
