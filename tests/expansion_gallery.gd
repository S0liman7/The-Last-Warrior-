extends SceneTree
## Stills of version 2.1's side areas (rooms, hidden entrances, a charm alcove, a character),
## the five mini-bosses mid-attack, and the map, saved to docs/expansion/. Not a test. Run with
## graphics:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/expansion_gallery.gd
## QA save path and default settings; the player's own files are untouched.
const QA_SAVE="user://qa-expansion-gallery.json"
var game
var progress

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png("res://docs/expansion/"+name+".png")
	print("SHOT ",name)

func freeze_shot(name: String) -> void:
	paused=true
	await frames(2)
	await shot(name)
	paused=false

func protect() -> void:
	game.player.health.immune_left=100000
	game.player.get_node("Hurtbox").collision_layer=0

func force(b,action: String,at_x: float=-1.0) -> void:
	if b.state=="attack": b.end_attack(b.action)
	b.strike.disable()
	if b.vanished:
		b.vanished=false
		b._set_hurt(true)
	game.room.clear_boss_dangers()
	await frames(2)
	if at_x>0: b.position.x=at_x
	b.action=action
	b.state="telegraph"
	b.clock=0
	b.extra_recovery=0
	b.velocity=Vector2.ZERO
	b._face_player()
	b.begin_telegraph(action)

func attack_after(b,action: String,extra: int,at_x: float=-1.0) -> void:
	await force(b,action,at_x)
	for i in 80:
		if b.state=="attack": break
		await physics_frame
	await frames(extra)

func room_view(room_id: String,at: Vector2,name: String,wait: int=60) -> void:
	await game.load_room(room_id,at)
	protect()
	await frames(wait)
	await shot(name)

func den(room_id: String,boss_id: String):
	progress.flags.erase(boss_id+"_defeated")
	await game.load_room(room_id,Vector2(530,600))
	game.player.reset_at(Vector2(530,600))
	protect()
	await frames(50)
	await shot("expansion-"+boss_id+"-intro")
	await frames(110)
	return game.room.boss

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/expansion"))
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	progress.settings.shake=false
	for skill in progress.SKILL_IDS: progress.unlock_skill(skill)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(20)
	await game.begin_session("bamboo_grove",Vector2(2300,600))
	protect()
	await frames(240)
	await shot("expansion-hidden-fence")
	for wall in get_nodes_in_group("breakable_walls"):
		if wall.id=="hollow_fence": wall.health.immune_left=0; wall.health.damage(wall.health.current)
	await frames(30)
	await shot("expansion-fence-broken")
	await room_view("spider_hollow",Vector2(240,600),"expansion-spider-hollow")
	await room_view("spider_hollow",Vector2(1050,360),"expansion-charm-alcove",30)
	await room_view("spider_hollow",Vector2(2150,600),"expansion-kaede")
	await room_view("tengu_ascent",Vector2(1450,740),"expansion-crows-ascent")
	await room_view("reed_marsh",Vector2(1400,600),"expansion-reed-marsh")
	await room_view("glacier_cliffs",Vector2(1900,560),"expansion-hollow-ice")
	await room_view("wind_gorge",Vector2(1200,600),"expansion-howling-gorge")
	await room_view("smoldering_store",Vector2(1300,600),"expansion-burning-storehouse")
	await room_view("forest_edge",Vector2(1600,600),"expansion-forest-life")
	await room_view("drowned_fields",Vector2(2300,600),"expansion-swamp-life")
	# The mini-bosses.
	var b=await den("spider_nest","jorogumo")
	await force(b,"drop",900.0)
	await frames(30)
	await freeze_shot("expansion-jorogumo-drop-telegraph")
	await attack_after(b,"spiderlings",30,900.0)
	await freeze_shot("expansion-jorogumo-spiderlings")
	b=await den("tengu_perch","karasu_tengu")
	await attack_after(b,"feathers",10,850.0)
	await freeze_shot("expansion-tengu-feathers")
	await attack_after(b,"dive",24,1000.0)
	await freeze_shot("expansion-tengu-dive")
	b=await den("kappa_pool","kappa")
	await attack_after(b,"grab",4,800.0)
	b.on_parried(game.player)
	await frames(30)
	await freeze_shot("expansion-kappa-bows")
	await force(b,"emerge")
	await frames(28)
	await freeze_shot("expansion-kappa-emerge")
	b=await den("weasel_den","kamaitachi")
	await attack_after(b,"wind_blades",34,900.0)
	await freeze_shot("expansion-kamaitachi-blades")
	await attack_after(b,"whirl_dash",8,1300.0)
	await freeze_shot("expansion-kamaitachi-dash")
	b=await den("wheel_yard","wanyudo")
	await attack_after(b,"roll",40,1300.0)
	await freeze_shot("expansion-wanyudo-roll")
	b.phase=1
	b.on_phase(1)
	await attack_after(b,"inferno",30,1000.0)
	await freeze_shot("expansion-wanyudo-inferno")
	# The map with every side area visited.
	for id in RoninWorld.ROOM_IDS: progress.visit(id)
	game._on_command("map")
	await frames(4)
	await shot("expansion-map")
	game.resume()
	print("EXPANSION GALLERY COMPLETE")
	DirAccess.remove_absolute(QA_SAVE)
	progress.save_path=progress.SAVE_FILE
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await create_timer(.3).timeout
	quit()
