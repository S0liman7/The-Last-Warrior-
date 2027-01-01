extends Node
## Explicit opt-in packed-resource QA (`-- --qa-smoke`). The real save and settings are never
## replaced: Progress runs in test mode and scratch files live under user://qa-*.
var game
var errors: int=0
var checks: int=0
func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	run.call_deferred()
func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("BUILD PASS: ",message)
	else: errors+=1;push_error("BUILD FAIL: "+message)
func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame
func tap(action: String) -> void:
	Input.action_press(action);await frames(2);Input.action_release(action)
func find_object(kind: String,id: String=""):
	for item in game.room.objects:
		if item.kind==kind and (id.is_empty() or item.id==id): return item
	return null
func quiet() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"): enemy.queue_free()
	game.player.health.immune_left=1000
func run() -> void:
	game=get_parent()
	Progress.test_mode=true
	Progress.new_adventure()
	check(game.ui.mode=="title","Packed main scene and title load")
	var music_ok:=true
	for info in RoninWorld.REGIONS:
		if not ResourceLoader.exists("res://audio/music_"+str(info.music)+".wav"): music_ok=false
	check(music_ok and ResourceLoader.exists("res://audio/katana_1.wav") and ResourceLoader.exists("res://audio/parry.wav"),"Packed region music and combat sounds exist")
	check(ResourceLoader.exists("res://art/ronin/ronin_frames.tres"),"Packed Old Ronin sprite sheets exist")
	check(Omamori.ORDER.all(func(id: String) -> bool: return Omamori.find(id)!=null),"All twelve omamori are packed")
	check(["blade_ring","clash","arrow_cut","wound","seal_crack","body_fall","boss_rest"].all(func(cue: String) -> bool: return Sound.has(cue)),"The sounds of the new combat are packed")
	await game.begin_session(RoninWorld.START_ROOM,Vector2(400,600))
	quiet()
	await frames(14)
	var start: float=game.player.position.x
	Input.action_press("move_right");await frames(22);Input.action_release("move_right")
	check(game.player.position.x>start+55 and game.player.is_on_floor(),"Exported Old Ronin runs on packed terrain")
	await frames(20)
	start=game.player.position.x
	await tap("dash")
	await frames(10)
	check(game.player.position.x>start+70 and game.player.dash_cooldown_left>0,"Exported dash key performs a real dash with a cooldown")
	await frames(40)
	await tap("attack")
	check(game.player.fsm.state_name=="Cut1","Exported attack key starts the katana combo")
	await frames(30)
	check(game.player.visual is AnimatedSprite2D and game.player.visual.sprite_frames.get_animation_names().size()>=17,"Packed sprite sheets load with every animation")
	# Every region's first room loads with its own enemies.
	for room_id in ["forest_edge","temple_steps","drowned_fields","snow_trail","castle_gate"]:
		await game.load_room(room_id,RoninWorld.entry_point(RoninWorld.all_rooms()[room_id],true))
		await frames(4)
		var kinds: Array=[]
		for enemy in get_tree().get_nodes_in_group("enemies"): kinds.append(enemy.kind)
		check(not kinds.is_empty() and game.background.region==RoninWorld.all_rooms()[room_id].region,"Packed "+room_id+" builds its region and enemies "+str(kinds))
		var victim=get_tree().get_nodes_in_group("enemies")[0]
		victim.health.immune_left=0
		victim.health.damage(victim.health.maximum)
		check(not victim.strike.enabled and victim.get_node("Hurtbox").collision_layer==0,"Packed "+str(victim.kind)+" defeat disables its contact")
		quiet()
		await frames(3)
	game._on_command("pause");await frames(4)
	check(get_tree().paused and game.ui.mode=="pause","Packed pause freezes play")
	game._on_command("settings_pause")
	check(game.ui.mode=="settings" and get_tree().paused,"Packed Settings keeps play paused")
	game._on_command("controls_pause")
	check(game.ui.mode=="controls" and get_tree().paused,"Packed Controls keeps play paused")
	game.resume()
	var pad_ready: bool=InputMap.has_action("toggle_fullscreen")
	for action in ["move_left","move_right","jump","attack","heavy","parry","dash","skill","dash_slash","whirlwind","art","interact","map","pause_game","ui_accept","ui_cancel"]:
		if not InputMap.action_get_events(action).any(func(event: InputEvent) -> bool: return event is InputEventJoypadButton or event is InputEventJoypadMotion): pad_ready=false
	check(pad_ready,"Packed input map carries controller bindings for play and menus")
	# Version 2.2: the identities, the ronin's looks, the character shader and the PS4 layout.
	var identities_ok: bool=true
	for id in ["ronin","ronin_young","ronin_shadow","kagemaru","tetsu_oni","chochin","yukiko","kurogane","jorogumo","karasu_tengu","kappa","kamaitachi","wanyudo"]:
		if CharacterIdentity.find(id)==null: identities_ok=false
	check(identities_ok,"Packed character identities exist for all thirteen looks")
	var looks_ok: bool=true
	for id in ["ronin","ronin_young","ronin_shadow"]:
		var look: CharacterIdentity=CharacterIdentity.find(id)
		var sheets=load(look.frames_path) if look!=null and ResourceLoader.exists(look.frames_path) else null
		if sheets==null or sheets.get_animation_names().size()<54: looks_ok=false
	check(looks_ok,"Packed sprite sheets of the Old, Young and Shadow Ronin load with every animation")
	# Version 2.3: the scarf, and the shaders of the grass and the afterimages.
	check(game.player.has_node("Scarf") and game.player.get_node("Scarf").tails.size()==2 and game.room.grass.shader!=null and ResourceLoader.exists("res://art/silhouette.gdshader"),"Packed scarf, grass and afterimage shaders load")
	check(game.player.visual.material is ShaderMaterial and game.player.visual.material.shader.resource_path=="res://art/character.gdshader","Packed character shader lights the ronin")
	var ps4: bool=InputMap.action_get_events("jump").any(func(e) -> bool: return e is InputEventJoypadButton and e.button_index==JOY_BUTTON_A)
	ps4=ps4 and InputMap.action_get_events("parry").any(func(e) -> bool: return e is InputEventJoypadButton and e.button_index==JOY_BUTTON_RIGHT_SHOULDER)
	ps4=ps4 and InputMap.action_get_events("map").any(func(e) -> bool: return e is InputEventJoypadButton and e.button_index==JOY_BUTTON_TOUCHPAD)
	Controls.gamepad=true
	check(ps4 and Controls.label("jump")=="✕" and Controls.label("parry")=="R1","Packed PS4 layout with PlayStation prompts")
	Controls.gamepad=false
	# The respawn fix: after a fall and a retry, the shrine room's enemies can be cut again.
	Progress.activate_checkpoint("forest_edge",Vector2(170,600))
	await game.load_room("forest_edge",Vector2(400,600))
	await frames(6)
	game.player.health.immune_left=0
	game.player.invulnerable_left=0
	game.player.health.damage(game.player.health.maximum)
	for tick in 150:
		if game.ui.mode=="death": break
		await get_tree().physics_frame
	game._on_command("retry")
	for tick in 120:
		if not game.busy and not get_tree().paused: break
		await get_tree().physics_frame
	await frames(6)
	var open_enemies: Array=get_tree().get_nodes_in_group("enemies").filter(func(e) -> bool: return not e.aborted and e.get_node("Hurtbox").collision_layer==16)
	check(not open_enemies.is_empty() and not game.player.health.dead,"Packed retry from a shrine leaves the enemies open to the katana")
	quiet()
	# A shrine keeps your place as you walk past it.
	await game.load_room("snow_trail",Vector2(330,600))
	quiet()
	Input.action_press("move_left")
	for tick in 90:
		await get_tree().physics_frame
		if game.player.position.x<215: break
	Input.action_release("move_left");await frames(4)
	check(Progress.checkpoint_room=="snow_trail","Packed shrine keeps the road when the ronin walks past")
	Progress.set_setting("assist",true)
	check(game.player.health.maximum==8,"Packed relaxed route adds three health seals")
	Progress.set_setting("assist",false)
	# The skills: a stone teaches one as he walks past, and the new moves work in the packed game.
	Progress.skills.clear()
	await game.load_room("forest_edge",Vector2(640,600))
	quiet()
	Input.action_press("move_right")
	for i in 60:
		await get_tree().physics_frame
		if Progress.has_skill("double_jump"): break
	Input.action_release("move_right");await frames(4)
	check(Progress.has_skill("double_jump") and game.ui.skill_card.visible and not get_tree().paused,"Packed stone teaches the Double Jump as he walks past")
	for id in Progress.SKILL_IDS: Progress.unlock_skill(id)
	await game.load_room("snow_trail",Vector2(600,600))
	quiet()
	for move in [["ui_up","attack","RisingCut"],["ui_up","skill","Throw"],["ui_down","skill","Heal"]]:
		game.player.reset_at(Vector2(330,600));game.player.add_ki(100);await frames(12)
		Input.action_press(move[0]);await tap(move[1]);Input.action_release(move[0])
		check(game.player.fsm.state_name==move[2] and game.player.visual.sprite_frames.has_animation(game.player.visual.animation),"Packed technique works: "+move[2])
		await frames(50)
	for move in [["ui_down","attack","FallingCut"],["ui_down","heavy","GroundSlam"]]:
		game.player.reset_at(Vector2(330,600));game.player.add_ki(100);await frames(12)
		game.player.position.y-=150
		await frames(3)
		Input.action_press(move[0]);await tap(move[1]);Input.action_release(move[0])
		check(game.player.fsm.state_name==move[2],"Packed technique works: "+move[2])
		await frames(60)
	game._on_command("pause");game._on_command("skills")
	check(game.ui.mode=="skills" and get_tree().paused,"Packed Skills page opens")
	game.resume()
	Progress.skills.assign(["double_jump"])
	game.player.reset_at(Vector2(600,600));await frames(12)
	Input.action_press("jump");await frames(10);Input.action_release("jump");await frames(3)
	Input.action_press("jump");await frames(3)
	check(game.player.air_jumps==0 and game.player.velocity.y< -400,"Packed double jump works in the air")
	Input.action_release("jump")
	Progress.unlock_skill("spirit_slash")
	await frames(60)
	game.player.add_ki(game.player.max_ki)
	await tap("skill")
	# The crescent leaves the blade 0.05 s into the swing.
	await frames(4)
	check(not get_tree().get_nodes_in_group("player_projectiles").is_empty(),"Packed skill key throws a Wind Blade")
	await frames(30)
	# The other two skills: through a foe and behind it, and six cuts all around.
	Progress.unlock_skill("dash_slash")
	Progress.unlock_skill("whirlwind")
	quiet()
	game.player.reset_at(Vector2(600,600));await frames(12)
	game.player.add_ki(game.player.max_ki)
	await tap("dash_slash")
	await frames(20)
	check(game.player.position.x>680 and is_equal_approx(game.player.ki,game.player.max_ki-game.player.ki_costs().dash_slash),"Packed Dash Slash carries him forward for its Spirit")
	await frames(40)
	game.player.add_ki(game.player.max_ki)
	await tap("whirlwind")
	await frames(20)
	check(game.player.fsm.state_name=="Whirlwind" and not game.player.effects.ribbons.is_empty(),"Packed Whirlwind turns with its ring")
	await frames(70)
	# The five guardians: intro, a marked attack, defeat.
	for pair in [["kagemaru_arena","kagemaru"],["tetsu_arena","tetsu_oni"],["chochin_arena","chochin"],["yukiko_arena","yukiko"],["kurogane_arena","kurogane"]]:
		Progress.flags.erase(pair[1]+"_defeated")
		await game.load_room(pair[0],Vector2(530,600))
		game.player.health.immune_left=1000
		await frames(4)
		if get_tree().paused: game.resume()
		await frames(190)
		var boss=game.room.boss
		check(is_instance_valid(boss) and boss.active and not game.player.locked and game.ui.boss_bar.visible,"Packed "+pair[1]+" introduction returns control")
		game.room.spawn_boss_hazard({"kind":"spikes","at":Vector2(900,640),"warning":1.1,"duration":.35,"size":Vector2(112,58),"source":boss})
		await frames(3)
		var marked:=false
		for effect in get_tree().get_nodes_in_group("boss_dangers"):
			if effect.kind=="spikes" and not effect.is_dangerous(): marked=true
		check(marked,"Packed "+pair[1]+" telegraph works")
		boss.health.immune_left=0;boss.health.damage(boss.health.maximum)
		await frames(3)
		check(Progress.flags.has(pair[1]+"_defeated") and game.room.arena_gates.is_empty(),"Packed "+pair[1]+" victory saves and opens the gates")
		if pair[1]=="kurogane":
			await frames(230)
			check(get_tree().paused and game.ui.mode=="cutscene","Packed ending cutscene plays after the last guardian")
			game._on_command("cutscene_done")
	# A side area: the hidden fence, the passage, the cracked wall and its charm, a mini-boss.
	await game.load_room("bamboo_grove",Vector2(2300,600))
	quiet()
	var fence=null
	for wall in get_tree().get_nodes_in_group("breakable_walls"):
		if wall.id=="hollow_fence": fence=wall
	check(fence!=null and find_object("door","spider_hollow")==null,"Packed side-area entrance is hidden behind a fence")
	if fence!=null:
		var cut:=HitData.make(1,Vector2(1,0),game.player,true)
		cut.guard_break=true
		fence.get_node("Hurtbox").take_hit(cut)
	await frames(3)
	var passage=find_object("door","spider_hollow")
	check(passage!=null,"Packed Iaido Strike breaks the fence and reveals the passage")
	if passage!=null: game.interact(passage)
	await frames(40)
	check(game.room_id=="spider_hollow","Packed passage leads into Spider's Hollow")
	Progress.flags.erase("jorogumo_defeated")
	var seals: int=Progress.max_health()
	await game.load_room("spider_nest",Vector2(530,600))
	game.player.health.immune_left=1000
	await frames(170)
	var mini=game.room.boss
	check(is_instance_valid(mini) and mini.profile.id=="jorogumo" and mini.active,"Packed mini-boss Jorogumo awakens in her nest")
	mini.health.immune_left=0;mini.health.damage(mini.health.maximum)
	await frames(3)
	check(Progress.flags.has("jorogumo_defeated") and Progress.max_health()==seals+1 and game.player.health.maximum==seals+1,"Packed mini-boss victory leaves an extra health seal")
	# Version 2.7: the first night gate, the ten yokai in their arenas, and a secret art by its button.
	await game.load_room("bamboo_grove",Vector2(3312,600))
	quiet()
	var gate=find_object("door","night_bunbuku")
	check(gate!=null and ResourceLoader.exists("res://audio/music_parade.wav"),"Packed night gate stands in the Whispering Grove")
	if gate!=null: game.interact(gate)
	await frames(40)
	check(game.room_id=="kettle_hollow","Packed night gate leads to the kettle's hollow")
	for id: String in RoninArts.PARADE:
		await game.load_room(RoninArts.YOKAI[id].room,Vector2(530,600))
		game.player.health.immune_left=1000
		for tick in 600:
			if get_tree().paused: game.resume()
			if is_instance_valid(game.room.boss) and game.room.boss.state in ["idle","telegraph"]: break
			await get_tree().physics_frame
		var yokai=game.room.boss
		check(is_instance_valid(yokai) and yokai.profile.id==id and yokai.active and game.ui.boss_bar.visible and CharacterIdentity.find(id)!=null,"Packed "+id+" walks in the night parade")
		yokai.health.immune_left=0;yokai.health.damage(yokai.health.maximum)
		await frames(3)
		check(RoninArts.known(Progress).has(RoninArts.of_boss(id)),"Packed "+id+" teaches "+RoninArts.title(RoninArts.of_boss(id)))
	await game.load_room("bamboo_grove",Vector2(1835,600))
	if get_tree().paused: game.resume()
	quiet()
	var arts: Array[String]=["great_wave","",""]
	Progress.arts=arts
	game.player.add_ki(game.player.max_ki)
	await frames(30)
	await tap("art")
	await frames(24)
	check(not get_tree().get_nodes_in_group("secret_arts").is_empty() and game.player.ki<game.player.max_ki,"Packed secret art answers to its button")
	await frames(60)
	# Version 2.8: the painted road is in the pack, and the scroll knows whom he has beaten.
	var growth=game.room.get_node_or_null("Undergrowth")
	check(growth!=null and growth.plants.size()>=10 and SceneryArt.ART.size()>100 and BlowArt.PICTURES.size()==BlowArt.CELLS.size() and GroundArt.BODY.size()==5,"Packed pictures of the road and its plants load")
	game._on_command("pause")
	game._on_command("faces")
	await frames(4)
	var scroll: Array=game.ui.overlay.find_children("*","Control",true,false).filter(func(node) -> bool: return node.get("cells") is Dictionary)
	check(game.ui.mode=="faces" and scroll.size()==1 and scroll[0].cells.size()==RoninFaces.order().size() and RoninFaces.beaten(Progress,"bunbuku") and Progress.records.has("bunbuku"),"Packed scroll shows all twenty-six faces and whom he has beaten")
	game.resume()
	# A lore scroll.
	await game.load_room("bamboo_grove",Vector2(1835,420))
	quiet()
	game.interact(find_object("collectible","scroll_forest"))
	check(Progress.keepsakes.has("scroll_forest") and game.ui.mode=="dialog","Packed scroll is collected with its lore")
	game.resume()
	# A courier-era save migrates onto the road.
	var legacy: Dictionary={"version":3,"checkpoint_room":"t1","checkpoint_position":[170,600],"dash":true,"tether":true,"letters":["letter"],"deliveries":[],"flags":["keeper_defeated","matriarch_defeated"],"visited":["h0","t1"],"checkpoints":["h0","t1"],"deaths":2,"play_time":30.0,"completed":false}
	Progress._atomic_write("user://qa-build-legacy.json",legacy)
	check(Progress.load_game("user://qa-build-legacy.json") and Progress.checkpoint_room=="drowned_fields" and Progress.has_skill("wall_jump"),"Packed runtime migrates a courier-era save to the matching region")
	DirAccess.remove_absolute("user://qa-build-legacy.json")
	# The end of the road.
	await game.load_room("dawn",Vector2(900,600))
	check(not Progress.completed,"Packed letter still waits for the player")
	game.interact(find_object("memorial"));await frames(330)
	check(Progress.completed and game.ui.mode=="ending","Exported game reaches the ending")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://windows-ronin-ending.png")
	game._on_command("return_title")
	check(game.ui.mode=="title" and not get_tree().paused,"Exported Return to Title works")
	game._on_command("new_confirm");await frames(42)
	check(game.ui.mode=="intro" and not Progress.completed and Progress.skills.is_empty(),"Exported New Game resets progress and plays the introduction")
	game._on_command("intro_done")
	check(game.playing and not get_tree().paused and game.ui.mode=="none","Exported introduction returns to the playable road")
	game.show_title()
	Sound.release_audio()
	await frames(5)
	print("WINDOWS RONIN SMOKE: ",checks," checks, ",errors," failures")
	get_tree().quit(0 if errors==0 else 1)
