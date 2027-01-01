extends SceneTree
## Walks every room of the road from its left edge to its right one, and out to its secrets, with
## real key presses. So every gap, spring, wall shaft, lantern and column of rising air on the way is
## known to work with the body the player has. The foes are away and nothing hurts him here: this is
## about the road, not about the fights (the traps themselves are checked in traps_test).
##
## He knows only what he can know by then: on the road itself, what the stones and guardians before
## this room have taught him (and its own stones, as he passes them); for its secrets, the side rooms
## and the trials also what the rest of the room teaches. A way that asks for more says so, with the
## technique he has to come back with.
##
## The ways are in tests/walks.gd. A step is [how, take-off x, x, y]: he walks to the take-off, does
## it, and must then stand at (x, y). Techniques:
##   walk     just there                       jump     a plain jump
##   double   and a second jump on top of it   dash     a jump with an air dash
##   far      double jump and air dash         drop     down through the ledge under him
##   fall     off the edge                     glide    double jump, then the open umbrella
##   rise     the umbrella in rising air: [.., x, y, the column's x] (and how high to ride it, when
##            the way goes on from there)
##   wall     up between two walls: [.., x, y, a point between them]
##   spring   onto a spring: [.., x, y, its x] (springdouble: and a second jump at the top)
##   lights   Falling Cuts from lantern to lantern: [.., x, y, [their x, ...]] (lightsrise: and a
##            Rising Cut after the last one; thorns: over beds of spikes, with a Vector2 for each cut)
##   flythrow onto a spring, a kunai from the top of the flight, and down under the umbrella: like spring
##   sprint   there with every dash he has
##   lift     over with a floating lantern: [.., x, y, its number]
##   ring     cut what is here: [.., 1 or -1 which way he looks]     throw   a kunai the same way
##   break    a cracked wall, with three cuts: [.., 1 or -1]
##   at       the object of this name is in reach: [.., name]
const TRIES: int=3
const ACTIONS: Array[String]=["move_left","move_right","jump","attack","heavy","parry","dash","skill","interact","ui_up","ui_down"]
var game
var progress
var p
var room
var checks: int=0
var errors: int=0
var talkative: bool=OS.get_environment("BOT_DEBUG")=="1"

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("WALK PASS: ",message)
	else:
		errors+=1
		push_error("WALK FAIL: "+message)

func on(action: String) -> void: Input.action_press(action)
func off(action: String) -> void: Input.action_release(action)
func release_all() -> void:
	for action in ACTIONS: Input.action_release(action)
func frames(n: int) -> void:
	for i in n: await physics_frame

## How near the rising fire has come to his feet.
var closest_fire: float=INF
func watch_fire() -> void:
	if room==null or not is_instance_valid(room) or p==null or not is_instance_valid(p): return
	for trap in room.traps:
		if trap.kind=="rising_fire" and trap.awake: closest_fire=minf(closest_fire,trap.top-p.position.y)

## BOT_DEBUG=2 follows him through the air; BOT_WAY=1 walks only that way of a room.
func trace() -> void:
	if p!=null and is_instance_valid(p) and Engine.get_physics_frames()%4==0: print("      ",p.position.round(),"  v ",p.velocity.round(),"  ",p.fsm.state_name," j",p.air_jumps," d",p.air_dashes," floor ",p.is_on_floor())

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	progress.skills.assign(progress.SKILL_IDS)
	for boss: String in ["kagemaru","tetsu_oni","chochin","yukiko","kurogane","jorogumo","karasu_tengu","kappa","kamaitachi","wanyudo"]+RoninArts.PARADE: progress.set_flag(boss+"_defeated")
	for champion: String in RoninQuests.CHAMPIONS: progress.set_flag("bounty_"+champion)
	var ways: Dictionary=load("res://tests/walks.gd").WAYS
	var wanted: Array=Array(OS.get_environment("BOT_ONLY").split(",",false))
	physics_frame.connect(watch_fire)
	if OS.get_environment("BOT_DEBUG")=="2": physics_frame.connect(trace)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(300,600))
	for id: String in RoninWorld.ROOM_IDS:
		if not wanted.is_empty() and not wanted.has(id): continue
		if not ways.has(id):
			if wanted.has(id): check(false,"There is a way through "+id)
			continue
		await walk_through(id,ways[id])
	release_all()
	print("WALK: ",checks," checks, ",errors," failures")
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	quit(0 if errors==0 else 1)

func walk_through(id: String,ways: Array) -> void:
	var data: Dictionary=RoninWorld.room(id)
	# Ambushes are fought in another test.
	for trap: Array in data.get("traps",[]):
		if trap[0]=="ambush": progress.set_flag("ambush_"+str(trap[2].id))
	for way: Array in ways:
		if not OS.get_environment("BOT_WAY").is_empty() and ways.find(way)!=int(OS.get_environment("BOT_WAY")): continue
		var begin: Vector2=way[0]
		var stumbles: int=0
		closest_fire=INF
		progress.skills.assign(known_at(id,ways.find(way)>0))
		while way[1] is String:
			progress.skills.append(way[1])
			way=[begin]+way.slice(2)
		await game.load_room(id,begin)
		p=game.player
		room=game.room
		for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
		await frames(8)
		var number: int=0
		for step: Array in way.slice(1):
			number+=1
			var from: Vector2=p.position
			var done: bool=false
			var tries: int=0
			while not done and tries<TRIES:
				tries+=1
				if tries>1:
					release_all()
					p.reset_at(from)
					p.position=from
					room=game.room
					await frames(20+tries*37)
				p.health.current=p.health.maximum
				p.health.immune_left=1000
				p.add_ki(300)
				p.breaths=p.breath_limit
				done=await take(step,tries)
				release_all()
			stumbles+=tries-1
			check(done,"%s, step %d: %s from %d to %s%s" % [id,number,step[0],int(step[1]),str(step.slice(2)),"" if done else "  (he is at %s)" % str(p.position.round())])
			if talkative: print("    at ",p.position.round()," after ",tries," tries")
			if not done: break
		if closest_fire<INF and stumbles==0: check(closest_fire>0.0,"%s: he outran the fire (it came within %d px)" % [id,int(closest_fire)])
		elif closest_fire<INF: print("    (he stumbled %d times, so the fire is not judged; it came within %d px)" % [stumbles,int(closest_fire)])

## What he can have learned when he comes into a room (and by its end, with its own stones).
func known_at(id: String,own_stones: bool) -> Array[String]:
	var skills=load("res://scripts/skills.gd")
	var place: String=id
	if not RoninWorld.ROUTE.has(id):
		own_stones=true
		for room_id: String in RoninWorld.ROUTE:
			for object: Array in RoninWorld.room(room_id).objects:
				if object[0]=="door" and RoninWorld.DOORS[object[2]][0]==id: place=room_id
	var known: Array[String]=[]
	for room_id: String in RoninWorld.ROUTE:
		if room_id==place and not own_stones: break
		known.append_array(skills.stones_in(room_id))
		if room_id==place: break
		var boss: String=str(RoninWorld.room(room_id).get("boss_id",""))
		if skills.FROM_BOSS.has(boss): known.append(skills.FROM_BOSS[boss])
	return known

# --- Steering --------------------------------------------------------------------------------
## Holds the direction that brings him to x, looking a little ahead.
func steer(x: float,close: float=7.0) -> void:
	var away: float=x-(p.position.x+p.velocity.x*(.05 if p.is_on_floor() else .1))
	off("move_left" if away>close else "move_right")
	if absf(away)<=close:
		off("move_left")
		off("move_right")
	else: on("move_right" if away>0 else "move_left")

## Stands at (x, y): on its floor, near enough.
func stands(x: float,y: float,near: float=46.0) -> bool:
	return p.is_on_floor() and absf(p.position.y-y)<7.0 and absf(p.position.x-x)<near

## Stands somewhere on the floor that (x, y) belongs to.
func arrived(x: float,y: float) -> bool:
	if not p.is_on_floor() or absf(p.position.y-y)>=7.0: return false
	for rect: Rect2 in room.data.platforms+room.data.get("ledges",[])+room.data.get("crumble",[]):
		if absf(rect.position.y-y)<7 and x>=rect.position.x-14 and x<=rect.end.x+14: return p.position.x>=rect.position.x-14 and p.position.x<=rect.end.x+14
	return absf(p.position.x-x)<46.0

func walk(x: float,close: float=9.0,limit: int=900) -> bool:
	var still: int=0
	for i in limit:
		steer(x,close*.6)
		await physics_frame
		# In the wind nobody stands still.
		if p.wind!=0.0 and p.is_on_floor() and absf(p.position.x-x)<22.0: return true
		still=still+1 if absf(p.position.x-x)<close and p.is_on_floor() else 0
		if still>5:
			steer(p.position.x)
			return true
	return false

## The floor he stands on now, from its left to its right end.
func floor_here() -> Vector2:
	for rect: Rect2 in room.data.platforms+room.data.get("crumble",[]):
		if absf(rect.position.y-p.position.y)<7 and p.position.x>=rect.position.x-14 and p.position.x<=rect.end.x+14: return Vector2(rect.position.x,rect.end.x)
	return Vector2(p.position.x-60,p.position.x+60)

## Goes to the take-off with a run-up, as long as this floor allows, and is still running there.
func run_up(x: float,toward: float) -> bool:
	var way: float=signf(toward-x)
	if way==0 or absf(toward-x)<30: return await walk(x)
	var floor_x: Vector2=floor_here()
	var back: float=clampf(x-way*90.0,floor_x.x+13.0,floor_x.y-13.0)
	# A floor that gives way leaves no time to step back first.
	var loose: bool=room.data.get("crumble",[]).any(func(rect: Rect2) -> bool: return absf(rect.position.y-p.position.y)<7 and p.position.x>=rect.position.x-14 and p.position.x<=rect.end.x+14)
	if not loose and (x-back)*way>12.0 and not await walk(back): return false
	for i in 200:
		on("move_right" if way>0 else "move_left")
		off("move_left" if way>0 else "move_right")
		if (p.position.x-x)*way>=-4.0: return true
		await physics_frame
	return false

# --- The techniques --------------------------------------------------------------------------
func take(step: Array,attempt: int) -> bool:
	var how: String=step[0]
	var from: float=float(step[1])
	match how:
		"walk": return await walk(from)
		"sprint":
			for i in 900:
				var ahead: float=from-p.position.x
				steer(from)
				if absf(ahead)>150 and p.dash_available():
					on("dash")
					await frames(2)
					off("dash")
				await physics_frame
				if absf(from-p.position.x)<24 and p.is_on_floor(): return true
			return false
		"at":
			await frames(3)
			for spec in room.data.objects:
				if str(spec[2])!=str(step[2]): continue
				if absf(spec[1].y-p.position.y)<60.0: await walk(spec[1].x)
				if p.position.distance_to(spec[1])<64.0: return true
			return false
		"ring","throw","break":
			if not await walk(from): return false
			p.facing=int(step[2])
			await frames(3)
			# Three cuts for a cracked wall.
			for blow in (3 if how=="break" else 1):
				if how=="throw": on("ui_up")
				await frames(2)
				on("skill" if how=="throw" else "attack")
				await frames(4)
				off("skill" if how=="throw" else "attack")
				off("ui_up")
				await frames(26 if how!="throw" else 6)
			return true
	var x: float=float(step[2])
	var y: float=float(step[3])
	match how:
		"jump","double","dash","far","glide": return await leap(how,from,x,y,attempt)
		"rise": return await rise(from,x,y,float(step[4]),float(step[5]) if step.size()>5 else y-34.0)
		"wall": return await climb(from,x,y,float(step[4]),attempt)
		"spring","springdouble","flythrow": return await throw_up(from,x,y,float(step[4]),how=="springdouble",how=="flythrow")
		"lights","lightsrise","thorns": return await over_lights(from,x,y,step[4],how=="lightsrise")
		"lift": return await ferry(from,x,y,int(step[4]))
		"fall":
			for i in 400:
				steer(x)
				await physics_frame
				if stands(x,y): return true
			return false
		"drop":
			if not await walk(from): return false
			await frames(12)
			on("ui_down")
			await frames(2)
			on("jump")
			await frames(3)
			off("jump")
			off("ui_down")
			for i in 160:
				steer(x)
				await physics_frame
				if i>10 and stands(x,y): return true
			return false
	push_error("No such step: "+how)
	return false

## A jump with everything that may follow it in the air.
func leap(how: String,from: float,x: float,y: float,attempt: int) -> bool:
	if not await run_up(from,x): return false
	on("jump")
	var again: bool=how in ["double","far","glide"]
	var dash: bool=how in ["dash","far"]
	var way: float=signf(x-from)
	var since: int=0
	for i in 420:
		steer(x)
		await physics_frame
		since+=1
		if i>6 and p.is_on_floor():
			if arrived(x,y): return true
			if p.velocity.y>=0 and i>14: return false
		if again and p.velocity.y>-60.0+attempt*20.0 and i>8:
			again=false
			off("jump")
			await physics_frame
			on("jump")
			since=0
		elif dash and not again and p.velocity.y>-90.0+attempt*30.0 and since>8 and (x-p.position.x)*way>30:
			dash=false
			p.facing=int(way)
			on("dash")
			await frames(2)
			off("dash")
		# He folds the umbrella when he is over the place.
		if how=="glide" and not again and since>16 and absf(p.position.x-x)<26 and p.position.y<y+4: off("jump")
	return false

## Up a column of rising air under the umbrella, then over to the place beside it.
func rise(from: float,x: float,y: float,column: float,high: float) -> bool:
	if not await run_up(from,column): return false
	on("jump")
	var phase: int=0
	for i in 900:
		var up: bool=p.position.y<high and (phase==3 or absf(p.position.x-column)<70.0)
		steer(x if up or phase==3 else column)
		if up: phase=3
		await physics_frame
		if i>14 and p.is_on_floor(): return stands(x,y)
		if phase==0 and p.velocity.y>-60 and i>8:
			off("jump")
			await physics_frame
			on("jump")
			phase=1
		elif phase==1 and p.velocity.y>-40:
			# The third press opens it at once.
			off("jump")
			await physics_frame
			on("jump")
			phase=2
		if phase==3 and absf(p.position.x-x)<24: off("jump")
	return false

## Kicks from wall to wall until he is above the place.
func climb(from: float,x: float,y: float,middle: float,attempt: int) -> bool:
	if not await run_up(from,middle): return false
	on("jump")
	await frames(3)
	var side: float=1.0 if x>=middle else -1.0
	var in_shaft: bool=false
	var held: int=0
	var spare: bool=true
	var over: bool=false
	for i in 1500:
		# Nearly up: the second jump carries him over the edge.
		if in_shaft and spare and p.position.y<y+60.0 and p.velocity.y>-60 and p.fsm.state_name in ["Jump","Fall"] and (attempt%2==1 or p.velocity.x*(x-middle)>0):
			spare=false
			off("jump")
			await physics_frame
			on("jump")
		if absf(p.position.x-middle)<26: in_shaft=true
		if p.position.y<y-14.0: over=true
		elif p.position.y>y+60.0: over=false
		if not in_shaft: steer(middle,4)
		elif over: steer(x)
		else:
			off("move_left" if side>0 else "move_right")
			on("move_right" if side>0 else "move_left")
		await physics_frame
		if i>14 and p.is_on_floor():
			if stands(x,y): return true
			# On top of the lower wall: one jump over to the other.
			if in_shaft: return p.position.y<y+150.0 and await leap("double",p.position.x,x,y,1)
		if p.fsm.state_name=="WallSlide":
			held+=1
			if held>=2:
				held=0
				off("jump")
				await physics_frame
				side=-p.wall_side
				on("jump")
				await frames(2)
	return false

func throw_up(from: float,x: float,y: float,spring: float,again: bool,kunai: bool=false) -> bool:
	if not await run_up(from,spring): return false
	on("jump")
	await frames(5)
	off("jump")
	var thrown: bool=false
	for i in 420:
		steer(x if thrown else spring,4)
		await physics_frame
		if not thrown and p.velocity.y< -700.0: thrown=true
		if thrown and again and p.velocity.y>-70:
			again=false
			on("jump")
		if thrown and kunai and p.velocity.y>-120:
			kunai=false
			p.facing=int(signf(x-from))
			on("ui_up")
			await physics_frame
			on("skill")
			await frames(3)
			off("skill")
			off("ui_up")
			await frames(12)
			# The second jump, and the umbrella after it, or the dash while he has none.
			on("jump")
			await frames(16)
			off("jump")
			await physics_frame
			on("jump")
			if not progress.has_skill("lantern_drift"):
				on("dash")
				await frames(3)
				off("dash")
		if thrown and p.velocity.y>=0 and p.is_on_floor(): return stands(x,y)
		if not thrown and i>10 and p.is_on_floor(): return false
	return false

## From lantern to lantern: down and attack above each, and a second jump on to the next.
func over_lights(from: float,x: float,y: float,lights: Array,rising: bool) -> bool:
	if not await run_up(from,lights[0].x if lights[0] is Vector2 else float(lights[0])): return false
	on("jump")
	var at: int=0
	var jumped: bool=false
	var since: int=0
	var above: bool=false
	for i in 1600:
		since+=1
		var goal: float=x
		var light=null
		if at<lights.size() and lights[at] is Vector2:
			light={"position":lights[at]}
			goal=lights[at].x
		elif at<lights.size():
			for trap in room.traps:
				if trap.kind=="lantern" and absf(trap.home.x-float(lights[at]))<30: light=trap
			if light==null: return false
			goal=light.position.x
		steer(goal+(60.0 if above else 0.0),5)
		await physics_frame
		# The last lantern can throw him onto a ledge above the way: then he walks on until it ends.
		above=at>=lights.size() and p.is_on_floor() and p.position.y<y-20.0
		if above: continue
		if i>10 and p.is_on_floor(): return stands(x,y)
		if p.fsm.state_name=="FallingCut": continue
		if rising and light==null and jumped and since>8 and p.velocity.y>-50 and p.fsm.state_name in ["Jump","Fall"]:
			rising=false
			off("jump")
			on("ui_up")
			await physics_frame
			on("attack")
			await frames(3)
			off("attack")
			off("ui_up")
			continue
		if p.velocity.y>-60 and not jumped and i>8:
			var below: float=(light.position.y if light!=null else y)-p.position.y
			# Time enough to get there without it? Then it stays in reserve.
			if absf(goal-p.position.x)>60 or below<40:
				jumped=true
				since=0
				off("jump")
				await physics_frame
				on("jump")
				continue
		if light!=null and absf(p.position.x-goal)<22 and p.velocity.y>0 and light.position.y-p.position.y>18 and light.position.y-p.position.y<190 and (light is Dictionary or light.accepts_hit()):
			off("jump")
			on("ui_down")
			await physics_frame
			on("attack")
			await frames(3)
			off("attack")
			off("ui_down")
			for k in 40:
				steer(goal,5)
				await physics_frame
				if p.velocity.y< -300: break
				if p.is_on_floor(): return false
			at+=1
			jumped=false
	return false

func ferry(from: float,x: float,y: float,number: int) -> bool:
	if not await walk(from): return false
	var boat=room.moving[number]
	var way: float=signf(x-from)
	var on_board: bool=false
	for i in 2400:
		var deck: float=boat.position.x+boat.dimensions.x*.5
		if not on_board:
			steer(from)
			await physics_frame
			# It is as near as it comes.
			if absf(deck-from)<150 or absf(deck-from)<absf(boat.origin.x+boat.dimensions.x*.5-from)+14:
				on("jump")
				for k in 90:
					steer(boat.position.x+boat.dimensions.x*.5)
					await physics_frame
					if k>10 and p.is_on_floor(): break
				off("jump")
				if absf(p.position.x-boat.position.x-boat.dimensions.x*.5)>boat.dimensions.x*.5+12: return false
				on_board=true
		else:
			steer(deck)
			await physics_frame
			if not p.is_on_floor() and absf(p.position.x-deck)>90: return false
			if absf(x-deck)<=absf(x-(boat.origin.x+boat.destination.x-boat.origin.x+boat.dimensions.x*.5))+18:
				on("jump")
				for k in 100:
					steer(x)
					await physics_frame
					if k>10 and p.is_on_floor(): break
				off("jump")
				return stands(x,y,70)
	return false
