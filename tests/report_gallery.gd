extends SceneTree
## Stills of the Old Ronin's moves on the Bamboo Forest road, saved to docs/report/ for the final
## project report: running, jumping, the dash, the katana combo against a bandit, the Iaido Strike
## charging and released, and the Spirit Slash. Not a test. Run with graphics:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/report_gallery.gd
## Test mode: no setting or save is written.
const OUT:="res://docs/report/"
var game
var p

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT+name+".png")
	print("SHOT ",name)

func zoom(value: float) -> void:
	p.camera.zoom=Vector2(value,value)
	p.camera.position=Vector2(0.0,-60.0)
	p.camera.reset_smoothing()

func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)

func settle() -> void:
	for action in ["move_left","move_right","jump","attack","dash","heavy","parry","skill"]: Input.action_release(action)
	for i in 120:
		await physics_frame
		if p.is_on_floor() and p.fsm.state_name in ["Idle","Run"]: break
	await frames(10)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	progress.unlock_skill("spirit_slash")
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("forest_edge",Vector2(220,600))
	p=game.player
	# Nothing can hurt him in the stills, so no damage flicker spoils a frame.
	p.health.immune_left=0
	p.get_node("Hurtbox").collision_layer=0
	await frames(30)
	zoom(2.0)
	# Let the region's title card and the shrine hint fade first.
	await frames(330)
	# Running along the road.
	Input.action_press("move_right")
	await frames(36)
	await shot("moves_run")
	# A jump at the top of its arc.
	await tap("jump")
	Input.action_press("jump")
	await frames(16)
	await shot("moves_jump")
	await settle()
	# The dash and its afterimages.
	Input.action_press("move_right")
	await frames(10)
	await tap("dash")
	await frames(6)
	await shot("moves_dash")
	await settle()
	# The katana combo against the nearest bandit.
	var enemies:=get_nodes_in_group("enemies")
	enemies.sort_custom(func(a,b): return a.position.distance_to(p.position)<b.position.distance_to(p.position))
	if not enemies.is_empty():
		var foe=enemies[0]
		p.position=foe.position+Vector2(-70,0)
		p.velocity=Vector2.ZERO
		p.camera.reset_smoothing()
		await frames(8)
		Input.action_press("move_right")
		await frames(2)
		Input.action_release("move_right")
		for cut in 3:
			await tap("attack")
			await frames(13 if cut<2 else 7)
		await shot("moves_combo")
		await settle()
	# The Iaido Strike: the charge, then the drawing cut.
	p.ki=100.0
	Input.action_press("heavy")
	await frames(50)
	await shot("moves_iaido_charge")
	Input.action_release("heavy")
	await frames(5)
	await shot("moves_iaido_release")
	await settle()
	# The Spirit Slash, learned from Lady Chochin.
	p.ki=100.0
	await tap("skill")
	await frames(14)
	await shot("moves_spirit_slash")
	await settle()
	quit()
