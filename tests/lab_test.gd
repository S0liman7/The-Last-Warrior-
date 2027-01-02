extends "res://tests/combat_case.gd"
## The combat test room: a dummy that never dies, the boxes of the hit detection, his state and his
## Spirit on the screen, four keys, and a journey that is exactly as it was when he leaves.
## It writes one file of its own (user://lab-check.json) to prove that the test room writes nothing.
const FILE: String="user://lab-check.json"
var lab
## The box view with its colours. (Loaded when the test runs: a test is compiled before the autoloads.)
var view: Script

func _run() -> void:
	label="COMBAT LAB"
	progress=root.get_node("Progress")
	progress.test_mode=true
	view=load("res://scripts/lab/box_view.gd")
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(3)
	await _the_way_in()
	await _the_dummy()
	await _the_whole_way()
	await _the_boxes()
	await _the_parts()
	await _the_spirit_and_the_keys()
	await _a_fall()
	await _the_way_out()
	await _started_with_f6()
	print(label,": ",count," checks, ",errors," failures")
	release_all()
	progress.in_adventure=false
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	quit(0 if errors==0 else 1)

func key(code: Key) -> void:
	for down: bool in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=code
		event.keycode=code
		event.pressed=down
		Input.parse_input_event(event)
		await frames(2)

func ready_in_the_lab() -> bool:
	return await until(func() -> bool: return game.has_node("CombatLab") and game.get_node("CombatLab").open_now and not game.busy and is_instance_valid(game.get_node("CombatLab").foe),240)

## The ronin in front of the dummy, rested, and nothing going on.
func before_the_dummy(distance: float=44.0) -> void:
	release_all()
	p=game.player
	v=p.visual
	lab.place_foe()
	p.reset_at(Vector2(lab.foe_at.x-distance,639))
	p.facing=1
	await frames(12)

# --- The way in -----------------------------------------------------------------------------------
func _the_way_in() -> void:
	var offered: Array=game.ui.overlay.get_children().filter(func(n) -> bool: return n is Button and n.text=="Combat Test Room")
	check(offered.size()==1,"The title offers the test room while the game runs from its project")
	# A journey with a few marks of its own, kept in a file of its own.
	progress.save_path=FILE
	progress.test_mode=false
	progress.new_adventure()
	for id in ["bow","rising_cut"]: if progress.SKILL_IDS.has(id): progress.skills.append(id)
	progress.flags.append("jorogumo_defeated")
	progress.visited.assign(["forest_edge","bamboo_grove"])
	progress.deaths=7
	progress.save_game()
	# (Read once, it knows every skill that a journey this far must know.)
	progress.load_game()
	progress.save_game()
	set_meta("before",JSON.stringify(progress.payload()))
	set_meta("bytes",FileAccess.get_file_as_bytes(FILE))
	if not offered.is_empty(): offered[0].pressed.emit()
	check(await ready_in_the_lab(),"One press leads into it")
	lab=game.get_node("CombatLab")
	p=game.player
	v=p.visual
	await frames(20)
	check(game.room_id=="combat_lab" and p.fsm.state_name=="Idle" and p.is_on_floor(),"He stands in the test room")
	check(progress.skills.size()==progress.SKILL_IDS.size() and progress.worn.is_empty(),"He knows every skill and wears nothing")
	check(not RoninWorld.ROOM_IDS.has("combat_lab") and not RoninWorld.all_rooms().has("combat_lab"),"The room is on no road and on no map")
	check(get_nodes_in_group("enemies").size()==1 and lab.foe.position.distance_to(lab.foe_at)<2.0,"One dummy stands in it, at its place")
	await key(KEY_TAB)
	check(game.ui.mode=="map","The map opens here as well")
	await key(KEY_TAB)
	check(game.ui.mode=="none","and closes again")

# --- The dummy ------------------------------------------------------------------------------------
func _the_dummy() -> void:
	await before_the_dummy()
	var area: Area2D=lab.foe.get_node("Hurtbox")
	var landed: int=0
	for i in 400:
		lab.foe.health.immune_left=0
		if area.take_hit(HitData.make(50,Vector2.RIGHT,p,false))==HitData.Result.HIT: landed+=1
	await frames(5)
	release_all()
	check(landed==400 and is_instance_valid(lab.foe) and not lab.foe.health.dead and lab.foe.health.current==lab.foe.health.maximum,"20,000 points of damage later it still stands, whole")
	check(lab.combo==400 and is_equal_approx(lab.last_share,50.0),"Every blow is counted, with its damage against his first cut")
	await frames(90)
	await before_the_dummy()
	await tap("attack")
	await frames(16)
	await tap("attack")
	await frames(16)
	await tap("attack")
	await frames(30)
	check(lab.combo==3 and lab.last_blow=="Cut 3","Three cuts are a combo of three (%d, the last one: %s)" % [lab.combo,lab.last_blow])
	check(lab.moves.slice(-3)==["Cut 1","Cut 2","Cut 3"],"and stand in the list of his last moves: %s" % str(lab.moves))
	var chain: Array[String]=WHOLE_WAY
	check(lab.moves_listed>=chain.size() and lab.panel.places_of(chain)[-1].y<lab.panel.MOVE_LINES*lab.panel.MOVE_LINE,"The list has room for the whole way up and back down")
	check(is_equal_approx(lab.combo_share,3.5),"They are worth 100, 100 and 150 per cent together (%d%%)" % roundi(lab.combo_share*100.0))
	var gap: float=lab.foe.position.x-p.position.x
	check(lab.foe.position.x>lab.foe_at.x+20.0 and gap>26.0 and gap<84.0,"They throw the dummy back (%.0f px), and he stays close enough to strike it again (%.0f px)" % [lab.foe.position.x-lab.foe_at.x,gap])
	# However long he cuts it along the room, it stays inside.
	for i in 12:
		lab.foe.on_hit(p.make_cut_hit(p.fsm.get_state("Cut3").cut))
		await frames(12)
	check(lab.foe.position.x<=game.room.room_size.x-40.0 and lab.foe.is_on_floor(),"It never leaves the room (%.0f of %.0f)" % [lab.foe.position.x,game.room.room_size.x])
	await _the_lost_press()
	await frames(90)
	check(lab.combo_left<=0.0,"After a pause the next blow begins a new combo")

## The panel counts the presses of which nothing came. In the air there is no Iaido Strike.
func _the_lost_press() -> void:
	await key(KEY_2)
	await before_the_dummy(200.0)
	check(lab.lost==0,"No press was lost so far")
	await tap("jump",12)
	await tap("heavy")
	await frames(14)
	check(lab.lost==1 and lab.last_lost=="heavy","A press that nothing can answer is counted after 0.15 seconds (%d, %s)" % [lab.lost,lab.last_lost])
	await until(func() -> bool: return p.is_on_floor(),90)
	await key(KEY_2)
	check(lab.lost==0,"Key 2 begins the count again")

# --- The boxes ------------------------------------------------------------------------------------
func colours(of: Color) -> Array: return lab.boxes.shown.filter(func(e: Dictionary) -> bool: return e.colour==of)

func _the_boxes() -> void:
	await before_the_dummy()
	check(colours(view.BLUE).size()==2 and colours(view.WHITE).size()==2 and colours(view.RED).is_empty(),"At rest: two bodies, both can be struck, no blade is out")
	var cut: KatanaCut=p.fsm.get_state("Cut1").cut
	# In the empty air first: no freeze stretches the cut.
	await before_the_dummy(300.0)
	var wrong: int=0
	var red: int=0
	press("attack")
	for i in 24:
		await physics_frame
		# (The signal comes before the frame, so both belong to the one before.)
		var shown: Array=colours(view.RED)
		if shown.size()!=(1 if p.katana.active else 0): wrong+=1
		if shown.size()==1:
			red+=1
			if shown[0].box!=p.katana.box() or shown[0].box.size!=cut.hitbox_size: wrong+=1
	release("attack")
	check(wrong==0 and absi(red-int(round(cut.active*60.0)))<=1,"The red box is the hitbox itself, there only while the cut is active (%d frames)" % red)
	await before_the_dummy()
	var grey: int=0
	press("attack")
	for i in 24:
		await physics_frame
		if not colours(view.GREY).is_empty(): grey+=1
	release("attack")
	check(grey>=4,"A body that has just been struck is grey until the next blow can land (%d frames)" % grey)
	check(lab.boxes.traces.size()>0,"Its trace stays a moment longer")
	await frames(30)
	check(lab.boxes.traces.is_empty() and colours(view.RED).is_empty(),"and is gone after that")
	p.ki=100
	await tap("skill")
	await until(func() -> bool: return not colours(view.RED).is_empty(),30)
	check(colours(view.RED).size()==1 and colours(view.RED)[0].box.size==Vector2(40,58),"The Wind Blade shows its box as well")
	await frames(60)
	# The shockwave of the Earth Breaker has no area of its own.
	p.ki=100
	await tap("jump",14)
	await aimed("ui_down","heavy")
	await until(func() -> bool: return p.fsm.state_name=="GroundSlam" and p.fsm.current.phase=="land",90)
	await frames(6)
	check(colours(view.RED).any(func(e: Dictionary) -> bool: return e.box.size.x>90.0),"and so does the shockwave of the Earth Breaker")
	await frames(40)
	p.health.immune_left=1.0
	await frames(2)
	check(not colours(view.GREY).is_empty(),"The ronin is grey while nothing can strike him")
	p.health.immune_left=0.0

# --- The whole way --------------------------------------------------------------------------------
## What the panel writes after the chain with a skill in its middle.
const WHOLE_WAY: Array[String]=["Cut 1","Cut 2","Cut 3","Launcher","Air cut 1","Air cut 2","Air cut 3","Whirlwind","Air cut 1","Air cut 2","Air cut 3","Slam"]

func _the_whole_way() -> void:
	await key(KEY_2)
	await before_the_dummy()
	p.ki=0
	var spare: Array[bool]=[false]
	await keys([[0,"attack"],[12,"attack"],[24,"attack"],[36,"attack","ui_up",20],[60,"attack"],[72,"attack"],[84,"attack"],[96,"whirlwind"],[108,"attack"],[120,"attack"],[132,"attack"],[144,"attack","ui_down"]],150,
		func(_tick: int) -> void: if p.spare_combo and p.air_cuts_left()==3: spare[0]=true,260)
	check(lab.combo==17 and is_equal_approx(lab.combo_share,15.3) and lab.last_blow=="Slam","From an empty bar to the slam: %d hits, %d%%" % [lab.combo,roundi(lab.combo_share*100.0)])
	check(lab.moves.slice(-12)==WHOLE_WAY and lab.lost==0,"The list shows the whole way, and no press was lost: %s" % " › ".join(lab.moves.slice(-12)))
	check(spare[0] and p.ki==38.0,"The Whirlwind gave three more cuts, and %d Spirit are left" % p.ki)
	var stop: String=lab.panel.stop_words(p.hit_freeze)
	progress.settings.freeze=false
	var off: String=lab.panel.stop_words(p.hit_freeze)
	progress.settings.freeze=true
	check(stop=="freeze 0.10 s" and off=="freeze off","Beside State the panel says how long the slam held them (%s), or that it is turned off (%s)" % [stop,off])
	await frames(90)
	# The other two are named and measured as well.
	for skill: Array in [["skill","Wind Blade",1.5],["dash_slash","Dash Slash",2.0]]:
		await key(KEY_2)
		await before_the_dummy(80.0)
		p.ki=100
		await keys([[0,skill[0]]],70)
		check(lab.last_blow==skill[1] and is_equal_approx(lab.last_share,skill[2]),"%s: %d%%" % [lab.last_blow,roundi(lab.last_share*100.0)])
		await frames(60)

# --- The parts of every move ----------------------------------------------------------------------
## Runs a move and returns its parts in the order they came.
func parts_of(state: String,go: Callable) -> Array[String]:
	await before_the_dummy(300.0)
	p.ki=100
	await go.call()
	var seen: Array[String]=[]
	for i in 150:
		if p.fsm.state_name==state:
			var now: String=p.fsm.current.part()
			if seen.is_empty() or seen[-1]!=now: seen.append(now)
		elif not seen.is_empty(): break
		await physics_frame
	return seen

func _the_parts() -> void:
	var up: Callable=func() -> void: await tap("jump",14)
	var all: Array[String]=["startup","active","recovery"]
	var moves: Array=[
		["Cut1","a cut",func() -> void: await tap("attack",1),all],
		["RisingCut","the Rising Cut",func() -> void: await aimed("ui_up","attack"),all],
		["FallingCut","the Falling Cut",func() -> void:
			await up.call()
			await aimed("ui_down","attack"),all],
		["GroundSlam","the Earth Breaker",func() -> void:
			await up.call()
			await aimed("ui_down","heavy"),all],
		["HeavyAttack","the Iaido Strike",func() -> void: await tap("heavy",20),all],
		["Parry","the parry",func() -> void: await tap("parry",1),["active","recovery"]],
		["WindBlade","the Wind Blade",func() -> void: await tap("skill",1),["startup","recovery"]],
		["DashSlash","the Dash Slash",func() -> void: await tap("dash_slash",1),all],
		["Whirlwind","the Whirlwind",func() -> void: await tap("whirlwind",1),all],
		["Throw","the kunai",func() -> void: await aimed("ui_up","skill"),["startup","recovery"]],
		["Dash","the dash",func() -> void: await tap("dash",1),["active"]]]
	for move: Array in moves:
		var seen: Array[String]=await parts_of(move[0],move[2])
		check(seen==Array(move[3],TYPE_STRING,"",null),"The parts of %s come in order: %s" % [move[1],", ".join(seen)])
	await before_the_dummy()
	check(p.fsm.current.part()=="" and lab.move_name(p)=="Idle","Standing is no move")

# --- The Spirit and the keys ----------------------------------------------------------------------
func _the_spirit_and_the_keys() -> void:
	await before_the_dummy()
	p.ki=0
	await tap("attack")
	await frames(20)
	check(p.ki==8.0,"A cut that lands fills 8 Spirit (%d)" % p.ki)
	await key(KEY_3)
	check(p.ki==p.max_ki,"Key 3 fills the bar")
	await key(KEY_3)
	check(p.ki==0.0,"and empties it")
	await key(KEY_1)
	check(not lab.boxes.visible,"Key 1 hides the boxes")
	await key(KEY_1)
	check(lab.boxes.visible,"and shows them again")
	lab.foe.position.x+=200.0
	await key(KEY_2)
	await frames(3)
	check(get_nodes_in_group("enemies").size()==1 and absf(lab.foe.position.x-lab.foe_at.x)<1.0,"Key 2 puts the dummy back, and there is still only one")
	await key(KEY_4)
	await frames(2)
	check(is_equal_approx(Engine.time_scale,lab.slow_speed),"Key 4 slows time down")
	game._hold_world(.05)
	await until(func() -> bool: return game.stop_left<=0.0,120)
	await process_frame
	await process_frame
	check(is_equal_approx(Engine.time_scale,lab.slow_speed),"A dash in between does not end the slow motion")
	await key(KEY_ESCAPE)
	await process_frame
	await process_frame
	check(game.ui.mode=="pause" and is_equal_approx(Engine.time_scale,1.0),"The menus run at full speed all the same")
	await key(KEY_ESCAPE)
	await process_frame
	await process_frame
	check(is_equal_approx(Engine.time_scale,lab.slow_speed),"and the slow motion goes on after them")
	await key(KEY_4)
	await frames(2)
	check(is_equal_approx(Engine.time_scale,1.0),"and key 4 ends it")
	await key(KEY_ESCAPE)
	var words: Array=texts(game.ui.overlay)
	check(game.ui.mode=="pause" and words.has("Leave the test room") and not words.has("Save & Return to Title"),"The pause menu offers the way out, and nothing to save")
	await key(KEY_3)
	check(p.ki==0.0,"The four keys sleep while the game is paused")
	await key(KEY_ESCAPE)

func texts(node: Node) -> Array:
	var found: Array=[]
	for child in node.get_children():
		if child is Button or child is Label: found.append(child.text)
		found.append_array(texts(child))
	return found

# --- A fall ---------------------------------------------------------------------------------------
func _a_fall() -> void:
	p.health.immune_left=0
	p.health.damage(99,Vector2.LEFT)
	check(await until(func() -> bool: return game.ui.mode=="death",400),"If he falls here, the death screen comes as everywhere")
	game._on_command("retry")
	await until(func() -> bool: return not game.busy and game.ui.mode=="none",240)
	await frames(6)
	check(game.room_id=="combat_lab" and is_instance_valid(lab.foe) and lab.foe.get_parent()==game.room and not p.health.dead,"and he comes back to the test room, with a dummy in it")

# --- The way out ----------------------------------------------------------------------------------
func _the_way_out() -> void:
	lab.run_slowly(true)
	await frames(2)
	await key(KEY_ESCAPE)
	game._on_command("rush_quit")
	for i in 6: await process_frame
	check(game.ui.mode=="title" and not game.has_node("CombatLab") and not InputMap.has_action("lab_boxes"),"Leaving closes the test room and takes its keys away")
	check(is_equal_approx(Engine.time_scale,1.0),"Time runs as always")
	check(not progress.rush and JSON.stringify(progress.payload())==str(get_meta("before")),"His journey is exactly as it was before")
	check(FileAccess.get_file_as_bytes(FILE)==get_meta("bytes"),"and the file of the journey was never written")
	await _a_journey_that_was_not_read()
	progress.test_mode=true
	progress.save_path=progress.SAVE_FILE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	game.queue_free()
	await frames(3)

## The usual way: the game has just started, a journey lies in the file, and nobody has read it yet.
## (It is an old one that lacks a few skills: reading it would complete it and save.)
func _a_journey_that_was_not_read() -> void:
	progress.new_adventure()
	progress.flags.append("chochin_defeated")
	progress.visited.assign(["forest_edge","bamboo_grove","temple_steps"])
	progress.save_game()
	var bytes: PackedByteArray=FileAccess.get_file_as_bytes(FILE)
	progress.test_mode=true
	progress.new_adventure()
	progress.test_mode=false
	for round_now in 2:
		# The second time with the old journey in memory.
		if round_now==1:
			progress.rush=true
			progress.load_game()
			progress.skills.clear()
			progress.rush=false
		game._on_command("combat_lab")
		await ready_in_the_lab()
		progress.save_game()
		game._on_command("rush_quit")
		for i in 6: await process_frame
	check(FileAccess.get_file_as_bytes(FILE)==bytes and progress.has_save(),"A journey that was not read yet lies untouched in its file")

# --- F6 -------------------------------------------------------------------------------------------
func _started_with_f6() -> void:
	progress.new_adventure()
	game=load("res://scenes/combat_lab.tscn").instantiate()
	root.add_child(game)
	check(await ready_in_the_lab(),"scenes/combat_lab.tscn (F6) leads straight into the test room")
	lab=game.get_node("CombatLab")
	check(game.room_id=="combat_lab" and is_instance_valid(lab.foe),"with the same dummy")
	game.show_title()
	await frames(4)
	check(game.ui.mode=="title" and not game.has_node("CombatLab"),"and the title behind it is the usual one")
