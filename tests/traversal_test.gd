extends SceneTree
## Reachability for every room of the ronin's road, with the skills each region allows (his jump is
## stepped with his own gravity: light at the top, heavy on the way down), plus actual CharacterBody2D traversal of the jumps that need a skill, coyote time, the jump
## buffer, ice, wind, crumbling floors and a moving lantern platform.
var game
var progress
var errors: int=0
var checks: int=0
## The most each region may ask of him. He knows eight skills before the first guardian now, but the
## road still asks for them one at a time.
const REGION_SKILLS: Array=[[],["air_dash"],["air_dash","wall_jump"],["air_dash","wall_jump","spirit_slash"],["air_dash","wall_jump","spirit_slash","double_jump"]]
func _initialize() -> void:
	run.call_deferred()
func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("PASS: ",message)
	else: errors+=1; push_error("FAIL: "+message)
func frames(count: int) -> void:
	for index in count: await physics_frame
func quiet_room() -> void:
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	game.player.health.immune_left=1000
## Seconds in the air of a held jump until he is back down at `rise` above his take-off, or -1 if
## he does not clear that height by 8 px. `again` presses a second jump at the top of the first.
func air_time(rise: float,again: bool) -> float:
	var p=game.player
	var speed: float=p.jump_velocity
	var height: float=0.0
	var highest: float=0.0
	for tick in range(1,600):
		if again and speed>=0:
			speed=p.double_jump_velocity
			again=false
		# The frame of the press already moves him at full speed; gravity starts with the next one.
		height-=speed/60.0
		highest=maxf(highest,height)
		if speed>0 and height<=rise and not again: return tick/60.0 if highest>=rise+8 else -1.0
		var pull: float=p.gravity*p.peak_gravity if absf(speed)<p.peak_speed else (p.fall_gravity if speed>0 else p.gravity)
		speed=minf(p.terminal_speed,speed+pull/60.0)
	return -1.0
func can_jump(a: Rect2,b: Rect2,skills: Array) -> bool:
	var p=game.player
	var rise: float=a.position.y-b.position.y
	var travel: float=air_time(rise,false)
	if skills.has("double_jump"):
		# Within reach of the first jump, count on only half of what the second one adds.
		if travel<0: travel=air_time(rise,true)
		else: travel+=.45
	if travel<0: return false
	var reach: float=p.move_speed*travel
	if skills.has("air_dash"): reach+=p.dash_speed*p.dash_duration
	var gap: float=maxf(0,maxf(b.position.x-a.end.x,a.position.x-b.end.x))
	return gap+20<=reach
func surfaces_of(data: Dictionary) -> Array:
	var surfaces: Array=data.platforms.duplicate()
	for rect in data.get("crumble",[]): surfaces.append(rect)
	return surfaces
func reachable(data: Dictionary,skills: Array,start: int) -> Array[int]:
	var surfaces: Array=surfaces_of(data)
	var paired: Array[Vector2i]=[]
	for spec in data.get("moving",[]):
		var index: int=surfaces.size()
		surfaces.append(Rect2(spec[0],spec[2]))
		surfaces.append(Rect2(spec[1],spec[2]))
		paired.append(Vector2i(index,index+1))
	for link in data.get("links",[]): paired.append(Vector2i(link[0],link[1]))
	var found: Array[int]=[start]
	var cursor: int=0
	while cursor<found.size():
		var here: int=found[cursor]
		cursor+=1
		for index in surfaces.size():
			if found.has(index): continue
			var connection: bool=can_jump(surfaces[here],surfaces[index],skills)
			for pair in paired:
				if (pair.x==here and pair.y==index) or (pair.y==here and pair.x==index): connection=true
			if connection: found.append(index)
	return found
func surface_at(data: Dictionary,x: float,y: float) -> int:
	var surfaces: Array=surfaces_of(data)
	for index in surfaces.size():
		var rect: Rect2=surfaces[index]
		if x>=rect.position.x-1 and x<=rect.end.x+1 and absf(rect.position.y-y)<4: return index
	return -1
func physical_jump(id: String,at: Vector2,landing: Rect2,with_dash: bool,name: String,double: bool=false,dash_frame: int=10) -> void:
	await game.load_room(id,at)
	quiet_room()
	await frames(3)
	game.player.facing=1
	Input.action_press("move_right")
	await frames(4)
	Input.action_press("jump")
	var landed: bool=false
	for frame in range(120):
		if with_dash and frame==dash_frame: Input.action_press("dash")
		if frame==dash_frame+2: Input.action_release("dash")
		if double and frame==22: Input.action_release("jump")
		if double and frame==24: Input.action_press("jump")
		if game.player.position.x>landing.get_center().x-25: Input.action_release("move_right")
		await physics_frame
		if frame>14 and game.player.is_on_floor() and game.player.position.x>landing.position.x+8 and game.player.position.x<landing.end.x-8 and absf(game.player.position.y-landing.position.y)<4:
			landed=true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	Input.action_release("dash")
	check(landed,name+" (actual physics)")
func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(300,600))
	var rooms: Dictionary=RoninWorld.all_rooms()
	for id: String in rooms:
		var data: Dictionary=rooms[id]
		var skills: Array=REGION_SKILLS[data.region]
		var entry_y: float=float(data.get("exit_left_y",640.0))
		var start: int=surface_at(data,10.0,entry_y)
		if id=="dojo": start=0
		check(start>=0,"A floor waits at the left entry of "+id)
		if start<0: continue
		var connected:=reachable(data,skills,start)
		if not data.right.is_empty():
			var finish: int=surface_at(data,data.size.x-10.0,float(data.get("exit_right_y",640.0)))
			check(finish>=0 and connected.has(finish),"Reachability carries the ronin to the right exit of "+id+" with "+str(skills))
		var surfaces: Array=surfaces_of(data)
		for object in data.objects:
			if object[0] in ["collectible","checkpoint","memorial","door","npc"]:
				var supported: bool=false
				for index in connected:
					if index>=surfaces.size(): continue
					var rect: Rect2=surfaces[index]
					if object[1].x>=rect.position.x-4 and object[1].x<=rect.end.x+4 and absf(object[1].y-rect.position.y)<65: supported=true
				check(supported,"Reachable footing below "+id+" / "+str(object[0])+" "+str(object[2]))
	# The first region asks for no skill at all.
	for id in ["forest_edge","bamboo_grove","kagemaru_arena"]:
		var data: Dictionary=rooms[id]
		var finish: int=surface_at(data,data.size.x-10.0,640.0)
		check(reachable(data,[],surface_at(data,10.0,640.0)).has(finish),"The Bamboo Forest's "+id+" needs no skill")
	# Gaps that need a skill, crossed with real input.
	await physical_jump("forest_edge",Vector2(1134,600),Rect2(1300,640,400,22),false,"The first stream is crossed with a plain jump")
	await physical_jump("spider_hollow",Vector2(700,600),Rect2(880,640,520,260),false,"The widest gap without a skill (160 px, Spider's Hollow) is crossed with a plain jump")
	progress.unlock_skill("air_dash")
	# The upper terrace is higher, so the dash comes near the top of the jump.
	await physical_jump("temple_steps",Vector2(2234,740),Rect2(2480,700,440,22),true,"The broken stair is crossed with the air dash",false,20)
	await physical_jump("lantern_village",Vector2(1804,600),Rect2(2100,640,500,22),true,"A flooded gap in the village is crossed with the air dash")
	progress.unlock_skill("double_jump")
	await physical_jump("castle_gate",Vector2(2870,600),Rect2(3000,460,200,24),false,"The high castle ledge is reached with the double jump",true)
	# Actual coyote input after leaving a ledge.
	await game.load_room("dojo",Vector2(1015,600))
	quiet_room()
	Input.action_press("move_right")
	for index in 35:
		await physics_frame
		if not game.player.is_on_floor(): break
	await frames(3)
	Input.action_press("jump")
	await frames(2)
	check(game.player.velocity.y<0,"Coyote time accepts a jump shortly after leaving the floor")
	Input.action_release("jump")
	Input.action_release("move_right")
	# Ice: the same release leaves the ronin sliding much further on ice than on earth.
	await game.load_room("snow_trail",Vector2(250,600))
	quiet_room()
	game.player.reset_at(Vector2(250,600))
	await frames(6)
	Input.action_press("move_right")
	await frames(30)
	Input.action_release("move_right")
	var from_x: float=game.player.position.x
	await frames(40)
	var earth_slide: float=game.player.position.x-from_x
	game.player.reset_at(Vector2(450,600))
	await frames(6)
	Input.action_press("move_right")
	await frames(30)
	Input.action_release("move_right")
	from_x=game.player.position.x
	await frames(40)
	var ice_slide: float=game.player.position.x-from_x
	check(game.player.surface_grip<1.0 or ice_slide>earth_slide*2,"Ice is slippery: the ronin slides %.0f px on ice against %.0f on earth" % [ice_slide,earth_slide])
	check(ice_slide>earth_slide*2,"Stopping on ice takes far longer than on earth")
	# Wind pushes back on the open trail.
	game.player.reset_at(Vector2(1700,600))
	await frames(6)
	from_x=game.player.position.x
	await frames(30)
	check(game.player.wind<0 and game.player.position.x<from_x-40,"The mountain wind pushes the standing ronin back")
	# Crumbling floors give way and return.
	await game.load_room("castle_keep",Vector2(400,1200))
	quiet_room()
	var floors: Array=get_nodes_in_group("crumble_floors")
	check(floors.size()==4,"The keep has four crumbling floors")
	var piece=floors[0]
	game.player.reset_at(Vector2(piece.position.x+65,piece.position.y-1))
	game.player.position=Vector2(piece.position.x+65,piece.position.y-1)
	game.player.velocity=Vector2.ZERO
	await frames(6)
	check(piece.state=="shaking","A burnt floor shakes when the ronin stands on it")
	await frames(40)
	check(piece.state=="fallen","Then it gives way")
	# Out of the way, so the floor can return untouched.
	game.player.reset_at(Vector2(400,1200))
	await frames(240)
	check(piece.state=="solid","And returns a few seconds later")
	# A floating lantern carries the ronin.
	await game.load_room("drowned_fields",Vector2(170,600))
	quiet_room()
	var lantern=game.room.moving[0]
	lantern.clock=0
	lantern.position=lantern.origin
	game.player.position=lantern.origin+Vector2(lantern.dimensions.x/2,-.5)
	game.player.velocity=Vector2.ZERO
	await frames(70)
	var relative: Vector2=game.player.position-lantern.position
	check(absf(relative.x-lantern.dimensions.x/2)<10 and absf(relative.y)<5 and game.player.is_on_floor(),"A floating lantern carries the ronin without sliding off")
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("TRAVERSAL: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)
