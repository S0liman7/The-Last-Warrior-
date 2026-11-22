extends SceneTree
## Staged stills of the five guardians (name cards, telegraphs, attacks, later phases) and the
## ending cutscene, saved to docs/samurai/. Not a test. Run with graphics:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/boss_gallery.gd
## Uses a QA save path and default settings; the player's own save is untouched.
const QA_SAVE="user://qa-boss-gallery.json"
var game
var progress

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png("res://docs/samurai/"+name+".png")
	print("SHOT ",name)

func freeze_shot(name: String) -> void:
	paused=true
	await frames(2)
	await shot(name)
	paused=false

func force(b,action: String,at_x: float=-1.0) -> void:
	if b.state=="attack": b.end_attack(b.action)
	b.strike.disable()
	if b.vanished:
		b.vanished=false
		b._set_hurt(true)
	for clone in get_nodes_in_group("shadow_clones"): clone.vanish()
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

func enter(room_id: String,identity: String):
	progress.flags.erase(identity+"_defeated")
	await game.load_room(room_id,Vector2(530,600))
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=100000
	game.player.get_node("Hurtbox").collision_layer=0
	await frames(4)
	return game.room.boss

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/samurai"))
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	progress.settings.shake=false
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(30)
	await game.begin_session("forest_edge",Vector2(170,600))
	await frames(30)
	# --- Kagemaru ----------------------------------------------------------------------
	var b=await enter("kagemaru_arena","kagemaru")
	await frames(50)
	await shot("step4-kagemaru-intro")
	await frames(140)
	await force(b,"dash_slash",1050.0)
	await frames(26)
	await freeze_shot("step4-kagemaru-dash-telegraph")
	await attack_after(b,"kunai",8,820.0)
	await freeze_shot("step4-kagemaru-kunai")
	b.phase=1
	b.on_phase(1)
	await attack_after(b,"clones",30,900.0)
	await freeze_shot("step4-kagemaru-clones")
	# --- Tetsu-Oni ---------------------------------------------------------------------
	b=await enter("tetsu_arena","tetsu_oni")
	await frames(50)
	await shot("step4-tetsu-intro")
	await frames(140)
	await force(b,"overhead",760.0)
	await frames(30)
	await freeze_shot("step4-tetsu-overhead-telegraph")
	await attack_after(b,"overhead",28,760.0)
	await freeze_shot("step4-tetsu-shockwave")
	b.phase=1
	b.on_phase(1)
	await attack_after(b,"bell_throw",20,900.0)
	await freeze_shot("step4-tetsu-enraged-bell")
	# --- Lady Chochin -------------------------------------------------------------------
	b=await enter("chochin_arena","chochin")
	await frames(50)
	await shot("step4-chochin-intro")
	await frames(140)
	await attack_after(b,"lantern_burst",18,860.0)
	await freeze_shot("step4-chochin-lantern-burst")
	await force(b,"hair_whip",800.0)
	await frames(26)
	await freeze_shot("step4-chochin-hair-whip")
	b.phase=1
	b.on_phase(1)
	await frames(90)
	await attack_after(b,"possess",40)
	await freeze_shot("step4-chochin-dark-lanterns")
	# --- Yukiko -------------------------------------------------------------------------
	b=await enter("yukiko_arena","yukiko")
	await frames(50)
	await shot("step5-yukiko-intro")
	await frames(140)
	await attack_after(b,"spin",12,760.0)
	await freeze_shot("step5-yukiko-spin")
	await attack_after(b,"ice_spikes",28,1100.0)
	await freeze_shot("step5-yukiko-ice-spikes")
	await attack_after(b,"frost_breath",20,690.0)
	await freeze_shot("step5-yukiko-frost-breath")
	b.phase=1
	b.on_phase(1)
	await attack_after(b,"blizzard",30,1000.0)
	await attack_after(b,"pillars",60,1000.0)
	b.armored=false
	await freeze_shot("step5-yukiko-blizzard-pillars")
	game.room.set_arena_wind(0.0,0.0)
	# --- Lord Kurogane ------------------------------------------------------------------
	progress.flags.erase("kurogane_defeated")
	await game.load_room("kurogane_arena",Vector2(530,600))
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=100000
	game.player.get_node("Hurtbox").collision_layer=0
	await frames(30)
	await shot("step5-kurogane-dialogue")
	game.resume()
	b=game.room.boss
	await frames(50)
	await shot("step5-kurogane-intro")
	await frames(140)
	await attack_after(b,"guard",10,700.0)
	await freeze_shot("step5-kurogane-guard")
	b.phase=1
	b.on_phase(1)
	await attack_after(b,"flame_combo",44,760.0)
	await freeze_shot("step5-kurogane-flame-combo")
	await attack_after(b,"collapse",30,1000.0)
	await freeze_shot("step5-kurogane-collapse")
	game.room.restore_floor()
	b.phase=2
	b.on_phase(2)
	await force(b,"desperation",900.0)
	await frames(44)
	await freeze_shot("step5-kurogane-akuma-kanji")
	await attack_after(b,"debris",30,900.0)
	await freeze_shot("step5-kurogane-debris")
	# The fall and the ending panels.
	b.health.immune_left=0
	b.health.damage(b.health.current)
	await frames(90)
	await shot("step5-kurogane-defeat")
	await frames(150)
	for panel in 4:
		await frames(150)
		await shot("step5-ending-panel-"+str(panel+1))
		game.ui.advance_cutscene()
		game.ui.advance_cutscene()
	print("BOSS GALLERY COMPLETE")
	DirAccess.remove_absolute(QA_SAVE)
	progress.save_path=progress.SAVE_FILE
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await create_timer(.3).timeout
	quit()
