extends SceneTree
## Nothing on the road may float: every sign, lantern, tree and shrine stands on ground, everything
## that hangs has something to hang from, and built things keep clear of each other and of the
## gates. Also checks the small animals (they never stand on air), the frames of the ronin's sword
## (never below the ground) and that a Windows shortcut such as Win+Shift+S is not a dash.
## QA save path only; the player's save is untouched.
const QA_SAVE="user://qa-scenery.json"
var game
var progress
var checks: int=0
var failures: int=0

func _initialize() -> void: run.call_deferred()

func check(ok: bool,text: String) -> void:
	checks+=1
	if not ok: failures+=1
	print(("PASS: " if ok else "FAIL: ")+text)

func frames(n: int) -> void:
	for i in n: await physics_frame

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	var rooms: Dictionary=RoninWorld.all_rooms()
	for id: String in RoninWorld.ROOM_IDS: _room(id,rooms[id])
	_animals(rooms)
	_blade()
	await _shortcut()
	print("SCENERY: ",checks," checks, ",failures," failures")
	DirAccess.remove_absolute(QA_SAVE)
	progress.save_path=progress.SAVE_FILE
	progress.in_adventure=false
	if game!=null: game.queue_free()
	root.get_node("Sound").release_audio()
	await create_timer(.2).timeout
	quit(1 if failures else 0)

# --- The rooms ------------------------------------------------------------------------------------
func _room(id: String,data: Dictionary) -> void:
	var floating: Array[String]=[]
	var loose: Array[String]=[]
	var crowded: Array[String]=[]
	var standing: Array=[]
	for item in data.get("decor",[]):
		var kind: String=item[0]
		var at: Vector2=item[1]
		if Scenery.FEET.has(kind):
			if not Scenery.stands(data,kind,at): floating.append("%s at %d" % [kind,at.x])
			if kind not in Scenery.PLANTS: standing.append([kind,at,false])
		else:
			var problem: String=_hangs(data,kind,at)
			if not problem.is_empty(): loose.append("%s at %d %s" % [kind,at.x,problem])
	for spec in data.get("objects",[]):
		# Scrolls and charms hover on purpose.
		if spec[0] in ["collectible","charm"]: continue
		if not Scenery.FEET.has(spec[0]): floating.append("%s has no known feet" % spec[0])
		elif not Scenery.stands(data,spec[0],spec[1]): floating.append("%s %s at %d" % [spec[0],spec[2],spec[1].x])
		standing.append([spec[0],spec[1],true])
	for side in 2:
		var gate: Rect2=Scenery.exit_gate(data,side)
		if not gate.has_area() or Scenery.torii_in(data,gate): continue
		for thing in standing:
			if absf(thing[1].y-gate.end.y)<2.0 and _overlap(thing,gate.position.x+10.0,gate.end.x-10.0): crowded.append("%s at %d in the gate" % [thing[0],thing[1].x])
	for i in standing.size():
		for k in range(i+1,standing.size()):
			var a: Array=standing[i]
			var b: Array=standing[k]
			# Two things to use, or one of them in front of something built.
			if not (a[2] or b[2]) or absf(a[1].y-b[1].y)>2.0 or _backdrop(a[0]) or _backdrop(b[0]): continue
			var feet: Vector2=Scenery.FEET[b[0]]
			if _overlap(a,b[1].x+feet.x,b[1].x+feet.y): crowded.append("%s at %d on %s at %d" % [a[0],a[1].x,b[0],b[1].x])
	for trap: Array in data.get("traps",[]):
		var problem: String=_trap(data,trap[0],trap[1],trap[2] if trap.size()>2 else {})
		if not problem.is_empty(): loose.append("%s at %d %s" % [trap[0],trap[1].x,problem])
	check(floating.is_empty(),id+": everything stands on the ground"+_list(floating))
	check(loose.is_empty(),id+": everything that hangs has something to hang from"+_list(loose))
	check(crowded.is_empty(),id+": signs, shrines and gates keep clear of each other"+_list(crowded))

## Large scenery that people and signs may stand in front of.
func _backdrop(kind: String) -> bool:
	return kind in ["shrine_hall","stilt_house","castle_wall","burning_house","moon_shrine","cherry_tree",
		"minka","pagoda","great_buddha","water_wheel","camp","ice_arch","siege_tower","watchtower","stall"]

func _overlap(thing: Array,from: float,to: float) -> bool:
	var feet: Vector2=Scenery.FEET[thing[0]]
	if thing[0]=="torii" or thing[0]=="beams":
		# Only the two posts are in the way.
		for post in [Vector2(feet.x,feet.x+15.0),Vector2(feet.y-15.0,feet.y)]:
			if thing[1].x+post.x<to and thing[1].x+post.y>from: return true
		return false
	return thing[1].x+feet.x<to and thing[1].x+feet.y>from

## What is wrong with a piece that hangs or floats on water (empty when nothing is).
func _hangs(data: Dictionary,kind: String,at: Vector2) -> String:
	match kind:
		"bell":
			for rect: Rect2 in Scenery.surfaces(data):
				if rect.intersects(Rect2(at.x-34,at.y-46,68,80)): return "is cut by a platform"
			if data.view=="interior": return ""
			for side: float in [-1.0,1.0]:
				if Scenery.ground_below(data,at+Vector2(side*Scenery.POSTS.bell,0))>at.y+260.0: return "has no posts"
		"prayer_flags","lantern_string":
			for side: float in [-1.0,1.0]:
				if Scenery.ground_below(data,at+Vector2(side*Scenery.POSTS[kind],0),true)>at.y+320.0: return "has no pole"
		"icicles":
			if Scenery.ledge_above(data,at).end.y<at.y-14.0: return "hang from nothing"
		"frozen_falls","waterfall":
			if not Scenery.cliff_beside(data,at).has_area(): return "has no cliff"
		"broken_bridge":
			for side: float in [-1.0,1.0]:
				var bank: bool=data.platforms.any(func(rect: Rect2) -> bool: return rect.size.y>=Scenery.GROUND_DEPTH and absf((rect.end.x if side<0 else rect.position.x)-at.x)<200.0 and rect.has_point(Vector2(at.x+side*200.0,rect.position.y+1.0)))
				if not bank: return "has no bank on one side"
		"sunken_torii":
			if absf(at.y-float(data.get("water_y",-1.0)))>1.0: return "is not in the water"
			for x in [-50.0,50.0]:
				if Scenery.ground_below(data,Vector2(at.x+x,-1000.0),true)<at.y: return "is in the bank"
		"boat","lily_pads":
			if absf(at.y-float(data.get("water_y",-1.0)))>1.0: return "is not on the water"
			for x in [-60.0,0.0,60.0]:
				if Scenery.ground_below(data,Vector2(at.x+x,-1000.0),true)<at.y: return "is in the bank"
		"web","cocoon": pass
		_: return "is not known to Scenery"
	return ""

## The moving parts of the road stand, hang or swing from something as well.
func _trap(data: Dictionary,kind: String,at: Vector2,options: Dictionary) -> String:
	match kind:
		"spring","gate":
			for x in ([-20.0,20.0] if kind!="gate" else [0.0]):
				if absf(Scenery.ground_below(data,at+Vector2(x,-2.0))-at.y)>1.0: return "does not stand on the ground"
		"dart":
			# Its post goes down from the mouth of the mask.
			if not bool(options.get("wall",false)) and Scenery.ground_below(data,at)>at.y+60.0: return "has no ground under its post"
		"jet":
			var dir: Vector2=options.get("dir",Vector2.UP)
			var held: bool=data.platforms.any(func(rect: Rect2) -> bool: return rect.grow(3.0).has_point(at) or rect.grow(3.0).has_point(at-dir*4.0))
			if not held: return "comes out of nothing"
		"icicle":
			if Scenery.ledge_above(data,at).end.y<at.y-14.0: return "hangs from nothing"
		"log":
			var reach: float=sin(float(options.get("arc",.95)))*float(options.get("rope",200.0))+78.0
			for side: float in [-1.0,1.0]:
				var foot: float=Scenery.ground_below(data,at+Vector2(side*reach,0),true)
				if foot==INF: return "has a post over a pit"
	return ""

func _list(names: Array[String]) -> String:
	return "" if names.is_empty() else " ("+", ".join(names)+")"

# --- Small animals --------------------------------------------------------------------------------
func _animals(rooms: Dictionary) -> void:
	for id: String in ["snow_trail","wind_gorge","drowned_fields"]:
		var life=Node2D.new()
		life.set_script(load("res://scripts/world/ambient_life.gd"))
		life.data=rooms[id]
		life.seed_value=id.hash()
		root.add_child(life)
		life.set_process(false)
		# Chase every hare and frog across the whole room, both ways, and look at each landing.
		var astray: int=0
		var hops: int=0
		for c in life.critters:
			if c.kind not in ["hare","frog"]: continue
			for away: float in [1.0,-1.0]:
				c.at=c.start
				c.home=c.start
				c.gone=false
				life.hop(c,away)
				hops+=1
				for step in 900:
					var landed: bool=life.move_hopper(c,1.0/60.0)
					if c.gone: break
					if landed:
						hops+=1
						if absf(Scenery.ground_below(rooms[id],c.at)-c.at.y)>1.0: astray+=1
						life.hop(c,c.facing)
		check(hops>6 and astray==0,"%s: %d hops, and no animal ever lands on air (%d did)" % [id,hops,astray])
		life.free()

# --- The sword ------------------------------------------------------------------------------------
func _blade() -> void:
	# With his feet on the ground, nothing he holds may be drawn deep in it (row 91 is the ground).
	for look: String in ["ronin","ronin_young","ronin_shadow"]:
		var folder: String=String(load("res://identity/%s.tres" % look).frames_path).get_base_dir()
		var deep: Array[String]=[]
		for name in ["idle","walk","run","run_start","turn","stop","land","land_hard","attack_1","attack_2","attack_3","draw_cut","heavy_attack","sheathe","parry","rising_cut","slam","throw"]:
			var strip: Image=load(folder+"/ronin_"+name+".png").get_image()
			for frame in strip.get_width()/128:
				var lowest: int=0
				for y in range(91,96):
					for x in 128:
						if strip.get_pixel(frame*128+x,y).a>.9: lowest=y
				if lowest>93: deep.append("%s %d" % [name,frame])
		check(deep.is_empty(),look+": the blade rests on the ground and never goes through it"+_list(deep))

# --- Windows shortcuts ----------------------------------------------------------------------------
## (Windows says with every key whether its own key is down.)
func _key(code: Key,down: bool,with_windows: bool=false) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	event.meta_pressed=with_windows
	Input.parse_input_event(event)

## Presses something and lets go again. Did he dash?
func _dashes(event: InputEvent) -> bool:
	var p=game.player
	var dashed: bool=false
	for down: bool in [true,false]:
		var press: InputEvent=event.duplicate()
		press.pressed=down
		Input.parse_input_event(press)
		for i in 10:
			await physics_frame
			dashed=dashed or p.fsm.is_in("Dash")
	await frames(50)
	return dashed

func _shortcut() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	await game.begin_session("forest_edge",Vector2(500,600))
	await frames(40)
	var p=game.player
	_key(KEY_META,true,true)
	await frames(2)
	_key(KEY_SHIFT,true,true)
	var dashed: bool=false
	for i in 20:
		await physics_frame
		dashed=dashed or p.fsm.is_in("Dash")
	_key(KEY_SHIFT,false)
	_key(KEY_META,false)
	await frames(4)
	check(not dashed,"Win+Shift+S takes a picture and he stays where he is")
	_key(KEY_SHIFT,true)
	for i in 8:
		await physics_frame
		dashed=dashed or p.fsm.is_in("Dash")
	_key(KEY_SHIFT,false)
	check(dashed,"Shift alone still dashes")
	await frames(50)
	# Windows has kept the release of its key to itself: the game believes that it is still down.
	_key(KEY_META,true,true)
	await frames(2)
	var shift:=InputEventKey.new()
	shift.keycode=KEY_SHIFT
	shift.physical_keycode=KEY_SHIFT
	check(Input.is_key_pressed(KEY_META) and await _dashes(shift),"A Windows key whose release got lost does not silence the keys")
	var circle:=InputEventJoypadButton.new()
	circle.button_index=JOY_BUTTON_B
	check(Input.is_key_pressed(KEY_META) and await _dashes(circle),"Nor the controller")
	_key(KEY_META,false)
	await frames(4)
