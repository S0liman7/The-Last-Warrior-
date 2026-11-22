extends SceneTree
## Stills of the controller screens, saved to docs/controls/: the Controls card on a pad (with
## PlayStation button names), "Map your controller", the new-controller offer, "Controller
## disconnected", a conversation and the pause menu showing pad shortcuts. Not a test. Run with
## graphics:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/controls_gallery.gd
## Test mode: no setting, save or controls file is written.
const OUT:="res://docs/controls/"
var game
var progress
var controls

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT+name+".png")
	print("SHOT ",name)

func pad_press() -> void:
	var event:=InputEventJoypadButton.new()
	event.device=0
	event.button_index=JOY_BUTTON_A
	event.pressed=true
	controls._input(event)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	progress=root.get_node("Progress")
	controls=root.get_node("Controls")
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(20)
	controls.pads[0]={"name":"Wireless Controller","guid":"","known":true,"mapped":""}
	pad_press()
	game._on_command("controls_title")
	await frames(10)
	await shot("controls_card_ps4")
	controls.pads[0]={"name":"Twin USB Joystick","guid":"030000001008000001e5000000000000","known":false,"mapped":"fallback"}
	game._on_command("controls_title")
	await frames(10)
	await shot("controls_card_ps2")
	game.ui.pad_map_offer(0,"title")
	await frames(10)
	await shot("new_controller_offer")
	game.ui.pad_map_menu(0,"title")
	await frames(40)
	var event:=InputEventJoypadButton.new()
	event.device=0
	event.button_index=2
	event.pressed=true
	game.ui._input(event)
	await frames(30)
	await shot("map_your_controller")
	var escape:=InputEventKey.new()
	escape.physical_keycode=KEY_ESCAPE
	escape.pressed=true
	game.ui._input(escape)
	await frames(4)
	controls.pads[0]={"name":"Wireless Controller","guid":"","known":true,"mapped":""}
	await game.begin_session("forest_edge",Vector2(330,600))
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	pad_press()
	await frames(20)
	await shot("prompt_on_pad")
	var lines: Array[String]=["ROUTE NOTICE","Push {move} to walk. {jump} jumps, {attack} cuts, hold {heavy} for the Iaido Strike, {dash} dashes, {parry} parries."]
	game.speak(lines)
	await frames(70)
	await shot("dialog_on_pad")
	game.resume()
	await frames(4)
	game._on_command("pause")
	await frames(6)
	await shot("pause_on_pad")
	game.resume()
	await frames(4)
	pad_press()
	Input.joy_connection_changed.emit(0,false)
	await frames(6)
	await shot("controller_disconnected")
	game._on_command("pad_resume")
	await frames(2)
	controls.pads.clear()
	controls.gamepad=false
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("CONTROLS GALLERY DONE")
	quit()
