extends SceneTree
## Stills of the Step 6 screens (title, settings, key rebinding, death screen, boss rush) saved
## to docs/samurai/. Not a test. Run with graphics:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/menu_gallery.gd
## QA save path and default settings; the player's own files are untouched.
const QA_SAVE="user://qa-menu-gallery.json"
var game
var progress

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png("res://docs/samurai/"+name+".png")
	print("SHOT ",name)

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(40)
	await shot("step6-title-locked")
	game._on_command("settings_title")
	await frames(6)
	await shot("step6-settings")
	game._on_command("controls_title")
	await frames(4)
	for b in game.ui.overlay.find_children("*","Button",true,false):
		if b.text=="Space":
			b.pressed.emit()
			break
	await frames(4)
	await shot("step6-rebind")
	game.ui._capture_rebind(_key(KEY_ESCAPE))
	game._on_command("back_title")
	await game.begin_session("bamboo_grove",Vector2(600,600))
	await frames(60)
	for e in get_nodes_in_group("enemies"): e.queue_free()
	game.player.health.immune_left=0
	game.player.health.damage(game.player.health.maximum)
	await frames(110)
	await shot("step6-death-screen")
	game._on_command("return_title")
	progress.completed=true
	progress.settings.rush_best=312.4
	game.show_title()
	await frames(20)
	await shot("step6-title-rush")
	await game._on_command("boss_rush")
	await frames(240)
	await shot("step6-rush-hud")
	game.player.health.immune_left=100000
	for index in 5:
		var b=game.room.boss
		for i in 400:
			if is_instance_valid(b) and b.active: break
			await physics_frame
		b.health.immune_left=0
		b.health.damage(b.health.current)
		await frames(240)
	await frames(20)
	await shot("step6-rush-results")
	game._on_command("rush_quit")
	DirAccess.remove_absolute(QA_SAVE)
	progress.save_path=progress.SAVE_FILE
	game.queue_free()
	root.get_node("Sound").release_audio()
	await create_timer(.3).timeout
	quit()

func _key(code: Key) -> InputEventKey:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	return event
