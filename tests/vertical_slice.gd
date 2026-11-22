extends SceneTree
## First milestone: actual physics, a staff swing, shrine, damage and death loop.
var errors: int = 0
var progress
var game
func _initialize() -> void:
	_run.call_deferred()
func check(value: bool, message: String) -> void:
	if value: print("PASS: ",message)
	else: errors+=1; push_error("FAIL: "+message)
func frames(count: int) -> void:
	for frame in count: await physics_frame
func _run() -> void:
	progress=root.get_node('Progress')
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(340,600))
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	await frames(20)
	check(game.player.is_on_floor(),"The ronin lands on solid ground in the training dojo")
	var start_x: float=game.player.position.x
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("move_right")
	await frames(8)
	check(game.player.position.x>start_x+55,"Controlled acceleration moves the ronin")
	game.player.reset_at(Vector2(340,640))
	await frames(3)
	Input.action_press("jump")
	await frames(4)
	Input.action_release("jump")
	var short_y: float=game.player.position.y
	for index in 40:
		await physics_frame
		short_y=minf(short_y,game.player.position.y)
	game.player.reset_at(Vector2(340,640))
	await frames(3)
	Input.action_press("jump")
	var high_y: float=640
	for index in 42:
		await physics_frame
		high_y=minf(high_y,game.player.position.y)
	Input.action_release("jump")
	await frames(20)
	check(high_y<short_y-20,"Holding jump produces a higher jump than tapping")
	check(game.player.dash_available(),"The ronin's ground dash is available from the start")
	var hp: int=game.player.health.current
	game.player.health.immune_left=0
	game.player.health.damage(1,Vector2(-1,0))
	game.player.health.damage(1,Vector2(-1,0))
	check(game.player.health.current==hp-1,"Overlapping damage removes one HP during invulnerability")
	await game.load_room("forest_edge",Vector2(340,600))
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	game.interact(game.room.objects[0])
	check(game.player.health.current==5 and progress.checkpoints.has("forest_edge"),"Resting at a shrine restores health and records a checkpoint")
	game.resume()
	# Spawn an isolated stationary straw target so katana timing can be measured.
	await game.load_room("dojo",Vector2(400,600))
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	await frames(2)
	game.player.reset_at(Vector2(400,640))
	game.player.facing=1
	var enemy=game.room.spawn_enemy("dummy",Vector2(450,640))
	enemy.set_physics_process(false)
	await frames(3)
	var before: int=enemy.health.current
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(8)
	check(enemy.health.current==before-1,"The katana's active window damages the forward hurtbox")
	await frames(20)
	check(enemy.health.current==before-1,"One cut cannot damage the same enemy twice")
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(20)
	check(enemy.health.current==before-2,"A later cut can hit the target again")
	progress.unlock_skill("air_dash")
	progress.collect("scroll_forest")
	game.player.health.immune_left=0
	game.player.health.damage(5)
	await frames(70)
	check(paused and game.ui.mode=="death","Death shows the 'You have fallen' screen")
	game._on_command("retry")
	await frames(60)
	check(game.player.health.current==5 and not game.player.health.dead,"Retry from shrine respawns with full health")
	check(progress.deaths==1 and progress.has_skill("air_dash") and progress.keepsakes.has("scroll_forest"),"Death preserves skills and scrolls while recording the death")
	check(game.room_id=="forest_edge" and game.player.position.distance_to(Vector2(170,640))<60,"Respawn uses the active shrine")
	game.player.safe_position=Vector2(340,640)
	game.player.health.immune_left=0
	game.player.position=Vector2(1090,920)
	game.player.hazard_return()
	check(game.player.position==Vector2(340,640) and game.player.health.current==4,"A dangerous drop damages once and returns to temporary safe ground")
	game.show_title()
	game.queue_free()
	await process_frame
	print("VERTICAL SLICE: ",errors," failures")
	quit(0 if errors==0 else 1)
