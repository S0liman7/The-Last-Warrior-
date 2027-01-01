extends SceneTree
## End-to-end fixtures for the ronin's road. Dedicated QA JSON paths, never the real save slot.
var game
var progress
var checks: int=0
var errors: int=0
const QA_SAVE="user://qa-ronin-adventure.json"
const QA_SETTINGS="user://qa-ronin-settings.json"
const REGION_ENEMIES: Array=[["archer","bandit"],["komainu","monk"],["villager","yurei"],["ice_archer","wolf"],["elite","oni_guard"]]
const REGION_NPCS: Array=["woodcutter","monk","ferrywoman","pilgrim","retainer"]
func _initialize() -> void: run.call_deferred()
func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("RONIN ADVENTURE PASS: ",message)
	else: errors+=1;push_error("RONIN ADVENTURE FAIL: "+message)
func frames(n: int) -> void:
	for i in n: await physics_frame
func find_object(kind: String,id: String=""):
	for item in game.room.objects:
		if item.kind==kind and (id.is_empty() or item.id==id): return item
	return null
func quiet() -> void:
	game.player.health.immune_left=1000
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	var original_settings: Dictionary=progress.settings.duplicate(true)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session(RoninWorld.START_ROOM,RoninWorld.START_POSITION)
	var rooms: Dictionary=RoninWorld.all_rooms()
	check(rooms.size()==43 and RoninWorld.REGIONS.size()==5,"Five regions: sixteen road rooms, ten side-area rooms, five trials, ten arenas of the night parade, a training dojo and what lies behind its mirror")
	# Region structure: rooms, an arena, two enemy types, a shrine, a sign, a traveller, a scroll.
	for region in 5:
		var ids: Array=rooms.keys().filter(func(id: String) -> bool: return rooms[id].region==region and id not in ["dojo","dawn","mirror_hall"])
		var arenas: Array=ids.filter(func(id: String) -> bool: return rooms[id].has("boss_id"))
		var kinds: Dictionary={}
		var shrines: int=0
		var signs: int=0
		var npcs: Array=[]
		var scrolls: Array=[]
		for id in ids:
			for spec in rooms[id].enemies: kinds[spec[0]]=true
			for object in rooms[id].objects:
				match object[0]:
					"checkpoint": shrines+=1
					"sign": signs+=1
					"npc": npcs.append(object[2])
					"collectible": scrolls.append(object[2])
		var name: String=RoninWorld.region(region).name
		var bosses: Array=arenas.map(func(id: String) -> String: return str(rooms[id].boss_id))
		check(ids.size()>=5 and arenas.size()==4 and bosses.has(RoninWorld.GUARDIANS[region]) and bosses.has(RoninWorld.MINI_BOSSES[region]),name+" has its rooms, a guardian's arena and a mini-boss's den")
		check(bosses.has(RoninArts.PARADE[region*2]) and bosses.has(RoninArts.PARADE[region*2+1]),name+" has the arenas of two yokai of the night parade")
		var sorted: Array=kinds.keys()
		sorted.sort()
		check(sorted==REGION_ENEMIES[region],name+" has its own two enemy types "+str(sorted))
		check(shrines>=2 and signs>=2,name+" has shrines and lore signs")
		check(npcs.has(REGION_NPCS[region]) and scrolls.size()==1,name+" has its traveller and one scroll")
	for id: String in rooms:
		var data: Dictionary=rooms[id]
		check(not str(data.get("purpose","")).is_empty(),"Room has an explicit purpose: "+id)
		for side in ["left","right"]:
			var destination: String=data[side]
			if destination.is_empty(): continue
			var back: String="right" if side=="left" else "left"
			check(rooms.has(destination) and rooms[destination][back]==id,"Connection from "+id+" to "+destination+" works both ways")
	# Every room: safe arrival at its entry, bounded camera, the right backdrop.
	for id: String in rooms:
		var data: Dictionary=rooms[id]
		await game.load_room(id,RoninWorld.entry_point(data,true))
		quiet()
		await frames(3)
		var entry_y: float=float(data.get("exit_left_y",640.0))
		check(game.player.is_on_floor() and absf(game.player.position.y-entry_y)<3 and game.player.position.x<400,"Safe grounded arrival: "+id)
		check(game.player.camera.limit_right==int(data.size.x) and game.player.camera.limit_bottom==int(data.size.y),"Camera bounded by the room: "+id)
		check(game.background.region==data.region and game.foreground.region==data.region,"Backdrop and weather of region "+str(data.region)+": "+id)
	# Crossing into a new region paints its title card.
	progress.set_flag("kagemaru_defeated")
	await game.load_room("kagemaru_arena",Vector2(1700,600))
	quiet()
	game.player.reset_at(Vector2(1800,600))
	await frames(4)
	Input.action_press("move_right")
	for i in 90:
		await physics_frame
		if game.room_id=="temple_steps": break
	Input.action_release("move_right")
	await frames(30)
	check(game.room_id=="temple_steps" and game.ui.region_card.visible and game.ui.region_card.region==1,"Entering the Mountain Temple shows its title card")
	# An arena's far gate stays locked while its guardian stands.
	progress.flags.erase("tetsu_oni_defeated")
	await game.load_room("tetsu_arena",Vector2(1750,600))
	quiet()
	check(game.room.exit_locked() and not game.room.arena_gates.is_empty(),"The arena's far gate is locked while its guardian stands")
	progress.set_flag("tetsu_oni_defeated")
	await game.load_room("tetsu_arena",Vector2(1750,600))
	check(not game.room.exit_locked() and game.room.arena_gates.is_empty(),"A defeated guardian leaves the gate open")
	check(not RoninWorld.all_rooms().yukiko_arena.is_empty(),"The Frozen Shrine arena exists for its guardian")
	# Shrines.
	await game.load_room("forest_edge",Vector2(170,600))
	quiet()
	game.player.health.current=2
	game.interact(find_object("checkpoint"))
	check(progress.checkpoint_room=="forest_edge" and game.player.health.current==game.player.health.maximum,"Resting at a shrine heals and keeps the ronin's place")
	game.interact(find_object("npc","woodcutter"))
	check(paused and game.ui.mode=="dialog" and game.ui.pages.size()>=2,"Travellers speak in short typed pages and pause the road")
	var before: float=progress.play_time
	await frames(14)
	check(is_equal_approx(before,progress.play_time),"Active play time excludes conversations")
	var skip:=InputEventAction.new();skip.action="pause_game";skip.pressed=true
	game.ui._input(skip)
	check(not paused and game.ui.mode=="none","Escape closes a conversation cleanly")
	# Every traveller has something to say.
	for npc in REGION_NPCS:
		check(RoninWorld.text(npc).size()>=2 and not RoninWorld.text(npc)[0].contains("WEATHERED"),"The "+npc+" has written lines")
	# The five scrolls.
	for scroll in RoninWorld.SCROLLS:
		var where: String=""
		var at:=Vector2.ZERO
		for id: String in rooms:
			for object in rooms[id].objects:
				if object[0]=="collectible" and object[2]==scroll:
					where=id
					at=object[1]
		await game.load_room(where,at)
		quiet()
		var item=find_object("collectible",scroll)
		check(is_instance_valid(item) and game.room.nearest_object(game.player.position)==item,"The "+scroll+" rests on reachable footing")
		game.interact(item)
		check(progress.keepsakes.has(scroll) and paused and game.ui.mode=="dialog","Taking the "+scroll+" reveals its lore")
		check(not progress.collect(scroll),"A scroll cannot be taken twice: "+scroll)
		game.resume()
	check(progress.keepsakes.size()==5 and RoninWorld.scroll_line(progress).contains("5 / 5"),"All five scrolls are tracked")
	game._on_command("map")
	check(paused and game.ui.mode=="map","The map pauses the road")
	game.resume()
	# A real file round trip, then Continue.
	progress.activate_checkpoint("drowned_fields",Vector2(170,600))
	progress.set_flag("chochin_defeated")
	var payload: Dictionary=progress.payload().duplicate(true)
	check(payload.version==6 and progress._atomic_write(QA_SAVE,payload),"Schema-6 progress writes atomically to the QA file")
	progress.new_adventure()
	check(progress.load_game(QA_SAVE) and progress.has_skill("lantern_drift") and progress.keepsakes.size()==5 and progress.checkpoint_room=="drowned_fields","Reload keeps skills, scrolls and the shrine")
	game.show_title()
	game._on_command("continue")
	await frames(42)
	check(game.playing and game.room_id=="drowned_fields" and game.ui.mode=="none","Continue returns to the saved shrine through the real menu")
	game._on_command("pause")
	check(paused and game.ui.mode=="pause" and get_root().gui_get_focus_owner()!=null,"Pause is keyboard accessible")
	game._on_command("settings_pause")
	progress.set_setting("music",.25);progress.set_setting("sfx",.40);progress.set_setting("shake",false)
	progress._atomic_write(QA_SETTINGS,progress.settings)
	progress.settings.music=.1
	progress._load_settings(QA_SETTINGS)
	check(is_equal_approx(progress.settings.music,.25) and is_equal_approx(progress.settings.sfx,.40) and not progress.settings.shake,"Music, effects and shake settings round-trip")
	game.resume()
	# Courier-era saves migrate onto the road.
	var legacy: Dictionary={"version":2,"checkpoint_room":"t1","checkpoint_position":[99999,-500],"dash":true,"keepsakes":["letter","bell"],"flags":["keeper_defeated","matriarch_defeated"],"visited":["h0","f0","t1"],"checkpoints":["h0","f0","t1"],"deaths":4,"play_time":120.0,"completed":false}
	progress._atomic_write(QA_SAVE,legacy)
	check(progress.load_game(QA_SAVE),"A courier-era version-2 save loads through migration")
	check(progress.checkpoint_room=="drowned_fields" and progress.has_skill("shadow_step") and progress.has_skill("earth_breaker") and not progress.has_skill("lantern_drift"),"It resumes at the first region whose guardian still stands, with the skills already earned")
	check(["air_dash","wall_jump","spirit_slash","double_jump","rising_cut","falling_cut","kunai","healing_breath"].all(func(id: String) -> bool: return progress.has_skill(id)),"And with everything the stones behind him teach")
	check(progress.keepsakes.is_empty() and progress.visited.is_empty() and progress.deaths==4,"Old letters and rooms are left behind; deaths and time carry over")
	legacy.version=1;legacy.flags=[];legacy.checkpoint_room="f0";legacy.visited=["h0","h2","f0"]
	progress._atomic_write(QA_SAVE,legacy)
	check(progress.load_game(QA_SAVE) and progress.checkpoint_room=="temple_steps" and progress.has_skill("air_dash") and progress.has_skill("shadow_step"),"Version-1 progress is read from where it stood")
	legacy.version=99
	progress._atomic_write(QA_SAVE,legacy)
	check(not progress.load_game(QA_SAVE),"Unknown future save formats fail gracefully")
	var invalid: Dictionary=payload.duplicate(true);invalid.skills="not-a-list"
	progress._atomic_write(QA_SAVE,invalid)
	check(not progress.load_game(QA_SAVE),"Malformed fields fail gracefully")
	var bad:=FileAccess.open(QA_SAVE,FileAccess.WRITE);bad.store_string("{broken");bad.close()
	check(not progress.has_save() and not progress.load_game(QA_SAVE),"Invalid JSON disables Continue without crashing")
	game.show_title();game._on_command("new")
	check(game.ui.mode=="path","New Game first asks how hard the road should be")
	game._on_command("path_ronin")
	check(game.ui.mode=="confirm" and FileAccess.get_file_as_string(QA_SAVE)=="{broken","New Game asks before replacing even an invalid save")
	game._on_command("back_title")
	# The end of the road.
	progress.new_adventure()
	for boss in RoninWorld.GUARDIANS: progress.set_flag(boss+"_defeated")
	await game.begin_session("dawn",Vector2(800,600))
	check(game.ending_clock<0 and not progress.completed,"The letter waits for the player's own hand")
	game.interact(find_object("memorial"))
	await frames(330)
	check(progress.completed and game.ui.mode=="ending" and paused,"Laying the letter beneath the cherry tree reaches the ending")
	check(progress.flags.has("letter_delivered"),"The delivery is recorded")
	progress._atomic_write(QA_SAVE,progress.payload())
	game._on_command("return_title")
	check(game.ui.mode=="title" and not paused,"Return to Title works after the ending")
	check(progress.load_game(QA_SAVE) and progress.completed,"A completed journey reloads as completed")
	game._on_command("new")
	game._on_command("path_ronin")
	check(game.ui.mode=="confirm","New Game asks before replacing a completed journey")
	game._on_command("new_confirm");await frames(42)
	check(game.ui.mode=="intro" and paused and not progress.completed and progress.keepsakes.is_empty() and progress.skills.is_empty(),"A new journey clears progress and plays the introduction")
	game._on_command("intro_done")
	check(game.ui.mode=="none" and not paused and game.playing and game.room_id=="forest_edge","The introduction hands control back at the Forest Edge")
	progress.settings=original_settings;progress.changed.emit()
	progress.save_path=progress.SAVE_FILE
	for path in [QA_SAVE,QA_SETTINGS]: DirAccess.remove_absolute(path)
	progress.in_adventure=false
	game.show_title();game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("RONIN ADVENTURE: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)
