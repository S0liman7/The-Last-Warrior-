# Courier appearance and animation update

The existing courier now has a softer asymmetrical hood with a stitched repair, a small visible face with blinking, a layered blue travelling coat, brown boots, a worn satchel and a hanging amber lantern. The teal scarf, small silhouette and original delivery identity remain recognisable.

## Motion

- Running uses real distance travelled to advance a jointed hip/knee/boot cycle. Body bounce, head counter-motion and arm swing follow that stride; stopping blends the feet back into rest.
- Idle has quiet breathing, weight shift, blinking and moving scarf tails.
- Jumping tucks the knees; falling extends the boots and opens the coat. Takeoff/landing drive a damped compression spring.
- Ground staff attacks rotate the torso and connect both shoulders, elbows and hands to the actual staff grip. The air sweep retains tucked legs and steering.
- Dash keeps its low, directional pose. Afterimages capture the new character, including the complete frozen cloth/gear pose and palette.
- Scarf tails bend with motion; the satchel and lantern lag during acceleration and direction changes.
- Hurt recoils; death eases into a collapse before the normal checkpoint retry. Respawn resets secondary motion.

Movement constants, attack windows, weapon reach, active damage geometry, health, save schema and encounter progression are unchanged. The drawn attacking staff still follows the authoritative combat resource exactly.

## Editing

Open `art/courier_style.tres` in the Inspector to change the palette, stride distance, boot lift, blending, landing spring and scarf lengths. Shape/joint illustration lives in `scripts/courier_rig.gd`; state and secondary motion live in `scripts/player_visual.gd`. The same renderer supports gameplay, dash snapshots and the title preview. The palette resource is a tool script so the courier also previews in the editor.

## Preview and validation

- `courier-poses.png`: six actual gameplay pose snapshots enlarged for review.
- `builds/captures/character-update.ogv`: 808 frames / 13.47 seconds, 1152 × 648, 60 FPS, Ogg Theora. It stages movements, attacks and hurt/death/retry fixtures; it is not a continuous playthrough.
- Recreate with `tools/record-combat.ps1 -Godot "C:\path\Godot_console.exe" -Showcase character`.
- Full source regression: 234 assertions and all three normal-input boss victories passed.
- The Player scene loaded in the headless editor with the tool preview active.
- Windows release passed 14 packed checks headless and with graphics enabled.

Rendered poses and recording completed without script or triangulation errors. Human animation-feel/audio review and second-computer testing remain pending.
