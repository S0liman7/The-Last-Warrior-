extends SceneTree
## Stills of the harder road (version 2.6): the rebuilt rooms with their moving things, two of the named
## thieves, a trial, Kage, and the new pages, saved to docs/road/. Not a test. Run with graphics:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/road_gallery.gd
## QA save path and default settings; the player's own files are untouched.
const QA_SAVE="user://qa-road-gallery.json"
## [picture, room, where the ronin stands, which way he looks, physics frames to wait]
const PLACES: Array=[
	["1-grove-log","bamboo_grove",Vector2(1430,640),1,62],
	["2-temple-bell","bell_court",Vector2(1290,640),1,40],
	["3-lanterns-over-the-swamp","drowned_fields",Vector2(1440,640),1,40],
	["4-rising-air","snow_trail",Vector2(2960,640),1,40],
	["5-castle-fire","castle_gate",Vector2(1290,640),1,44],
	["6-trial-of-embers","trial_ember",Vector2(700,2200),1,120]]
const SKILLS: Array=["wall_jump","air_dash","heavy","rising_cut","falling_cut","kunai","healing_breath","double_jump","spirit_slash"]
var game
var progress

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	# (Safe from every blow he would flicker.)
	if is_instance_valid(game.player):
		game.player.health.immune_left=0
		await frames(2)
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png("res://docs/road/"+name+".png")
	print("SHOT ",name)

## Puts the ronin into a room, unharmed whatever happens there, and lets the title fade.
func stand(id: String,at: Vector2,facing: int) -> void:
	await game.load_room(id,at)
	var p=game.player
	p.reset_player_state(p.position)
	p.health.immune_left=100000
	p.facing=facing
	await frames(20)
	if paused: game.resume()
	game.ui.dismiss()
	# (The card of a new land hides half the picture.)
	while game.ui.region_card.visible: await physics_frame

func page(command: String,name: String) -> void:
	game._on_command(command)
	await frames(8)
	await shot(name)
	game._on_command("resume")
	await frames(4)

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://docs/road")
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(20)
	game._on_command("new")
	await frames(100)
	await shot("0-three-paths")
	await game.begin_session("forest_edge",Vector2(170,600))
	progress.skills.assign(progress.SKILL_IDS)
	for place in PLACES:
		await stand(place[1],place[2],place[3])
		await frames(place[4])
		await shot(place[0])
	await thief("bamboo_grove","leap","7-gonta-red-mark")
	await thief("castle_gate","chain","8-captain-jubei")
	await kage()
	await stand("bamboo_grove",Vector2(400,640),1)
	progress.flags.assign(["bounty_gonta","delivered_woodcutter","bounty_gankei","trial_leaf","trial_bell","jizo_1","jizo_2","jizo_4","jizo_5","jizo_7"])
	progress.checkpoints.assign(["forest_edge","bamboo_grove","temple_steps","bell_court","drowned_fields"])
	for id in progress.checkpoints: progress.visit(id)
	progress.changed.emit()
	await page("journal","10-journal")
	await page("map","11-map")
	progress.save_path=progress.SAVE_FILE
	game.queue_free()
	root.get_node("Sound").release_audio()
	await create_timer(.2).timeout
	quit()

## One of the named thieves in the middle of a move.
func thief(room_id: String,move: String,name: String) -> void:
	var post: Vector2=load("res://scripts/world/ronin_world.gd").room(room_id).champion[1]
	await stand(room_id,post+Vector2(-210,-2),1)
	var foe=game.room.champion
	for other in get_nodes_in_group("enemies"): if other!=foe: other.free()
	foe.meet()
	foe.greeting=0.0
	await frames(170)
	foe.position=foe.home
	game.player.position=foe.home+Vector2(-190,-1)
	foe.begin(move)
	await frames(20)
	await shot(name)

func kage() -> void:
	await stand("mirror_hall",Vector2(700,600),1)
	var b=game.room.boss
	for i in 900:
		if paused: game.resume()
		if b.state in ["idle","telegraph"]: break
		await physics_frame
	game.player.health.immune_left=100000
	await frames(150)
	b.position.x=1010
	game.player.reset_at(Vector2(820,b.floor_y-1))
	b.string_left=0
	b.action="combo"
	b.state="telegraph"
	b.clock=0.0
	b._face_player()
	b.begin_telegraph("combo")
	while b.state=="telegraph": await physics_frame
	await frames(8)
	await shot("9-kage")
