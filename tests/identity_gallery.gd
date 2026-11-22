extends SceneTree
## Stills of the character identities, saved to docs/identity/: the Old Ronin's three looks, his
## draw cut and crimson arc, a perfect parry's petals, the death dissolve, and each guardian's
## intro pose, name card, health-bar frame and taunt (Lord Kurogane in all three phases), plus the
## mini-bosses' frames. Not a test. Run with graphics:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/identity_gallery.gd
## Test mode: no setting or save is written.
const OUT:="res://docs/identity/"
var game
var progress
var hit_data

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT+name+".png")
	print("SHOT ",name)

func zoom(value: float,offset:=Vector2.ZERO) -> void:
	# Close-ups centre a little above the feet instead of the usual view far above them (Main
	# drives the camera's offset for screen shake, so its position is moved instead).
	game.player.camera.zoom=Vector2(value,value)
	game.player.camera.position=game.CAMERA_HOME+offset if value<=1.0 else Vector2(offset.x,-44.0)
	game.player.camera.reset_smoothing()

func display_sprite(look_id: String,at: Vector2) -> AnimatedSprite2D:
	# A stand-in figure in another look, drawn exactly like the ronin's own sprite.
	var look=load("res://identity/%s.tres" % look_id)
	var sprite:=AnimatedSprite2D.new()
	sprite.sprite_frames=load(look.frames_path)
	sprite.offset=Vector2(0,-43)
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var lit:=ShaderMaterial.new()
	lit.shader=load("res://art/character.gdshader")
	lit.set_shader_parameter("rim_light",true)
	sprite.material=lit
	sprite.position=at
	sprite.play("idle_sheathed")
	game.room.add_child(sprite)
	return sprite

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	hit_data=load("res://scripts/components/hit_data.gd")
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(300,600))
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	var p=game.player
	# No invulnerability flicker in the stills: nothing here can hit him.
	p.health.immune_left=0
	p.get_node("Hurtbox").collision_layer=0
	await frames(20)
	# The three looks side by side.
	var young=display_sprite("ronin_young",p.position+Vector2(60,0))
	var shadow=display_sprite("ronin_shadow",p.position+Vector2(120,0))
	zoom(3.0,Vector2(60,0))
	await frames(30)
	await shot("ronin_looks")
	young.queue_free()
	shadow.queue_free()
	zoom(3.0)
	# The draw cut and its thin crimson arc.
	await frames(4)
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	for i in 30:
		await physics_frame
		if not p.effects.slashes.is_empty() and p.effects.slashes[0].life<p.effects.slashes[0].max*.55: break
	await shot("ronin_draw_cut")
	await frames(40)
	# A perfect parry: white flash, sparks, cherry petals.
	var foe:=Node2D.new()
	game.room.add_child(foe)
	foe.position=p.position+Vector2(60,0)
	p.parry_cooldown_left=0
	Input.action_press("parry")
	await frames(2)
	Input.action_release("parry")
	p.hurtbox.take_hit(hit_data.make(1,Vector2(-1,0),foe,true))
	await frames(4)
	await shot("ronin_parry_flash")
	await frames(40)
	await shot("ronin_parry_petals")
	foe.queue_free()
	await frames(60)
	# The death dissolve, caught halfway.
	p.health.immune_left=0
	p.invulnerable_left=0
	p.get_node("Hurtbox").collision_layer=8
	p.health.damage(p.health.maximum)
	await frames(44)
	await shot("ronin_dissolve")
	for i in 120:
		if game.ui.mode=="death": break
		await physics_frame
	game._on_command("retry")
	await frames(60)
	zoom(1.0)
	# The guardians.
	for pair in [["kagemaru_arena","kagemaru"],["tetsu_arena","tetsu_oni"],["chochin_arena","chochin"],["yukiko_arena","yukiko"],["kurogane_arena","kurogane"]]:
		await guardian(pair[0],pair[1])
	for pair in [["spider_nest","jorogumo"],["tengu_perch","karasu_tengu"],["kappa_pool","kappa"],["weasel_den","kamaitachi"],["wheel_yard","wanyudo"]]:
		await mini_boss(pair[0],pair[1])
	progress.in_adventure=false
	game.show_title()
	await frames(30)
	await shot("title_look")
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("IDENTITY GALLERY DONE")
	quit()

func neutral(b) -> void:
	if b.state=="attack": b.end_attack(b.action)
	b.strike.disable()
	if b.vanished:
		b.vanished=false
		b._set_hurt(true)
	b.state="idle"
	b.clock=-10.0
	for clone in get_nodes_in_group("shadow_clones"): clone.vanish()
	game.room.clear_boss_dangers()

func guardian(room_id: String,id: String) -> void:
	progress.flags.erase(id+"_defeated")
	progress.activate_checkpoint(room_id,Vector2(170,600))
	await game.load_room(room_id,Vector2(530,600))
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=0
	game.player.get_node("Hurtbox").collision_layer=0
	await frames(3)
	var b=game.room.boss
	if not b.pre_dialogue.is_empty():
		game.resume()
		await frames(2)
	# The name card, the intro pose and the framed bar.
	await frames(int(b.profile.intro_seconds*60*.55))
	await shot(id+"_intro")
	for i in 400:
		if b.state!="intro": break
		await physics_frame
	await frames(70)
	# Close on the guardian for its taunt.
	neutral(b)
	b.position.x=820.0
	game.player.reset_at(Vector2(700,600))
	game.player.facing=1
	zoom(2.0)
	await frames(8)
	b.taunt()
	await frames(18)
	await shot(id+"_taunt")
	match id:
		"yukiko":
			# Her frost trail and a wide spin.
			neutral(b)
			b.position.x=1500.0
			game.player.reset_at(Vector2(700,600))
			await frames(70)
			neutral(b)
			b.position.x=900.0
			b.action="spin"
			b.state="attack"
			b.clock=0
			b.begin_attack("spin")
			await frames(14)
			await shot("yukiko_spin_frost")
		"kurogane":
			for index in [1,2]:
				neutral(b)
				b.action="combo"
				b.state="recover"
				b.clock=0
				b.health.immune_left=0
				b.health.damage(b.health.current-int(b.health.maximum*(.6 if index==1 else .25)))
				for i in 400:
					if b.phase>=index and b.state!="phase_shift": break
					await physics_frame
				neutral(b)
				b.position.x=820.0
				await frames(20)
				await shot("kurogane_phase%d" % (index+1))
	zoom(1.0)
	neutral(b)
	b.health.immune_left=0
	b.health.damage(b.health.current)
	await frames(int(b.defeat_seconds()*60*.55))
	zoom(2.0)
	await frames(2)
	await shot(id+"_dissolve")
	zoom(1.0)
	await frames(int(b.defeat_seconds()*60*.6)+60)
	if game.ui.mode=="cutscene": game._on_command("cutscene_done")
	if paused: game.resume()
	await frames(2)

func mini_boss(room_id: String,id: String) -> void:
	progress.flags.erase(id+"_defeated")
	progress.activate_checkpoint(room_id,Vector2(170,600))
	await game.load_room(room_id,Vector2(530,600))
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=0
	game.player.get_node("Hurtbox").collision_layer=0
	await frames(3)
	var b=game.room.boss
	await frames(int(b.profile.intro_seconds*60*.6))
	await shot(id+"_intro")
	for i in 400:
		if b.state!="intro": break
		await physics_frame
	neutral(b)
	b.health.immune_left=0
	b.health.damage(b.health.current)
	await frames(int(b.defeat_seconds()*60)+60)
