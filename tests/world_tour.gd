extends SceneTree
## Staged stills of every room on the ronin's road, the enemy roster and a region card, saved to
## docs/samurai/. Not a test. Run with graphics:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/world_tour.gd
## QA save path and default settings; the player's own save is untouched.
var game
var progress
const QA_SAVE="user://qa-world-tour.json"
func _initialize() -> void: run.call_deferred()
func frames(n: int) -> void:
	for i in n: await physics_frame
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png("res://docs/samurai/"+name+".png")
	print("SHOT ",name)
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/samurai"))
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	progress.settings.shake=false
	var only: String=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--room="): only=arg.substr(7)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(30)
	await game.begin_session(RoninWorld.START_ROOM,RoninWorld.START_POSITION)
	# Wait until the brush has painted both kanji and the name has slid in.
	await frames(100)
	if only.is_empty(): await shot("step3-region-card")
	var p=game.player
	p.get_node("Hurtbox").collision_layer=0
	# Where to stand for each room's picture: somewhere that shows its character.
	var views: Dictionary={"forest_edge":Vector2(700,600),"dojo":Vector2(900,600),"bamboo_grove":Vector2(1250,600),"kagemaru_arena":Vector2(300,600),
		"temple_steps":Vector2(1500,840),"bell_court":Vector2(900,600),"tetsu_arena":Vector2(300,600),
		"drowned_fields":Vector2(1100,600),"lantern_village":Vector2(1560,600),"chochin_arena":Vector2(300,600),
		"snow_trail":Vector2(1500,600),"glacier_cliffs":Vector2(1250,1200),"yukiko_arena":Vector2(600,600),
		"castle_gate":Vector2(1800,600),"castle_keep":Vector2(1250,1200),"kurogane_arena":Vector2(600,600),"dawn":Vector2(900,600)}
	for room_id: String in views:
		if not only.is_empty() and room_id!=only: continue
		await game.load_room(room_id,views[room_id])
		p.health.immune_left=1000
		await frames(70)
		await shot("step3-"+room_id)
	if only.is_empty():
		# The enemy roster, lined up in the dojo, half of them mid wind-up.
		await game.load_room("dojo",Vector2(150,600))
		for e in get_nodes_in_group("enemies"): e.queue_free()
		await frames(3)
		var kinds: Array[String]=["bandit","archer","monk","komainu","yurei","villager","wolf","ice_archer","elite","oni_guard"]
		var roster: Array=[]
		for i in kinds.size():
			var actor=game.room.spawn_enemy(kinds[i],Vector2(220+i*80,640 if kinds[i]!="yurei" else 600))
			actor.set_physics_process(false)
			actor.facing=-1
			roster.append(actor)
		await frames(4)
		p.position=Vector2(60,600)
		await frames(30)
		await shot("step3-roster-rest")
		for actor in roster:
			if actor.kind=="komainu": actor.state="rest"
			actor.change("windup")
			actor.aim=Vector2(100,610)
		await frames(10)
		await shot("step3-roster-windup")
		for actor in roster: actor.change("attack")
		await frames(4)
		await shot("step3-roster-attack")
	print("WORLD TOUR COMPLETE")
	DirAccess.remove_absolute(QA_SAVE)
	progress.save_path=progress.SAVE_FILE
	progress.in_adventure=false
	game.show_title();game.queue_free()
	root.get_node("Sound").release_audio()
	await create_timer(.3).timeout
	quit()
