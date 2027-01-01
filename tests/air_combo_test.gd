extends "res://tests/combat_case.gd"
## The launcher, the air combo and the slam (combat upgrade, stage 3), and the whole way from the ground to
## the air and back down: on every kind of foe, with real keys and with the buttons of a controller, in
## corners and under ceilings, without a lost press, and never in the air for ever.
## (Parts of it can run on their own: BOT_ONLY=launcher,air,slam,chain,rough.)
const GROUND: Array[String]=["Cut1","Cut2","Cut3"]
const AIR: Array[String]=["AirCut1","AirCut2","AirCut3"]
## Everybody a launcher throws up. (The armoured oni guard keeps his feet, and a ghost has none.)
const LIGHT: Array[String]=["bandit","villager","archer","wolf","elite","komainu","monk"]
## The floor of the dojo, as the feet of everybody stand on it.
const FLOOR: float=640.0
## How high he jumps with the button held (px).
var jump_height: float=0.0

func checks() -> void:
	label="AIR COMBO"
	know_all()
	count_lost_presses()
	jump_height=await height_of([[0,"jump",null,30]])
	if wanted("launcher"):
		await the_height()
		await tap_or_hold()
		await after_any_cut()
		await on_a_guard()
		await once_in_the_air()
	if wanted("air"):
		await three_cuts()
		await only_the_ground()
		await they_hang()
		await a_miss()
		await the_numbers()
	if wanted("slam"):
		await the_drop()
		await down_together()
		await the_shockwave()
		await the_landing()
	if wanted("chain"):
		await every_rhythm()
		await every_foe()
		await both_devices()
	if wanted("rough"):
		await broken_off()
		await tight_places()
		await never_for_ever()

# --- Helpers --------------------------------------------------------------------------------------
## Like play(), but a direction may be left out: [frame, button, direction or null, frames held].
func keys(list: Array,limit: int,each_frame: Callable=Callable()) -> Array[String]:
	var clean: Array=[]
	for key: Array in list: clean.append(key if key.size()<3 or key[2]!=null else [key[0],key[1],key[1],key[3]])
	return await play(clean,limit,each_frame)

## The highest point of his feet over the floor while these keys are played (px).
func height_of(list: Array,limit: int=70) -> float:
	await stand(300)
	var top: Array[float]=[FLOOR]
	await keys(list,limit,func(_tick: int) -> void: top[0]=minf(top[0],p.position.y))
	await until(func() -> bool: return p.is_on_floor(),120)
	return FLOOR-top[0]

## He hangs in the air over x, so many px over the floor, and begins to fall.
func up_to(high: float,x: float=300.0) -> void:
	await stand(x)
	p.position=Vector2(x,FLOOR-high)
	# (One frame, and he knows that he has left the ground.)
	p.velocity=Vector2.ZERO
	await frames(1)
	p.velocity=Vector2.ZERO

## He and a foe side by side in the air, both falling a little.
func in_the_air(kind: String,height: float=150.0,apart: float=42.0) -> Node:
	await stand(300)
	var foe=await target(kind,300.0+apart)
	foe.position=Vector2(300.0+apart,FLOOR-height)
	foe.velocity=Vector2(0,60)
	foe.change("hurt")
	foe.hurt_left=.2
	p.position=Vector2(300,FLOOR-height)
	p.velocity=Vector2(0,60)
	p.air_cuts_made=0
	await frames(2)
	return foe

## Somebody who lives through everything. (No row of dots can show so much health.)
func immortal(kind: String,x: float) -> Node:
	var foe=await target(kind,x)
	foe.health.configure(9999)
	foe.pips.visible=false
	return foe

## Whether a body stands in something solid.
func stuck(body: Node) -> bool:
	return body.test_move(body.global_transform.translated(Vector2(0,-2)),Vector2(0,-.1)) and body.test_move(body.global_transform.translated(Vector2(0,-2)),Vector2(4,0)) and body.test_move(body.global_transform.translated(Vector2(0,-2)),Vector2(-4,0))

func frozen() -> bool: return Engine.time_scale<1.0

# --- The launcher ---------------------------------------------------------------------------------
func the_height() -> void:
	var wrong: Array[String]=[]
	var seen: Array[String]=[]
	for kind in LIGHT:
		await stand(300)
		var foe=await target(kind,346)
		var top: Array[float]=[FLOOR]
		await keys([[0,"attack","ui_up"]],50,func(_tick: int) -> void: top[0]=minf(top[0],foe.position.y))
		var high: float=FLOOR-top[0]
		seen.append("%s %.0f" % [kind,high])
		if absf(high-jump_height)>12.0 or not p.is_on_floor(): wrong.append(seen[-1])
		await clear_enemies()
	check(wrong.is_empty(),"The launcher throws everybody about as high as he jumps (%.0f px): %s" % [jump_height,", ".join(seen)])
	await stand(300)
	var guard=await target("oni_guard",346)
	await keys([[0,"attack","ui_up"]],30)
	check(taken(guard)>1.0 and guard.is_on_floor(),"An armoured oni is cut and stays on his feet")
	await clear_enemies()
	await stand(300)
	var straw=spawn("dummy",346,true)
	await frames(4)
	var lifted: Array[float]=[FLOOR]
	await keys([[0,"attack","ui_up"]],60,func(_tick: int) -> void: lifted[0]=minf(lifted[0],straw.position.y))
	check(FLOOR-lifted[0]>95.0 and straw.is_on_floor() and absf(straw.position.x-346.0)<.5,"The straw of the dojo goes up too, and comes down where it stood")
	await clear_enemies()

func tap_or_hold() -> void:
	# He is asked once, when the freeze of the hit is over: then he goes up with the foe.
	var rose: Array[int]=[]
	var apart: Array[float]=[0.0]
	var side: Array[float]=[INF,0.0]
	var late: Array[String]=[]
	for hold in range(2,25,2):
		await stand(300)
		var foe=await target("bandit",346)
		var left: Array[int]=[-1,-1]
		await keys([[0,"attack","ui_up",hold]],34,func(tick: int) -> void:
			if left[0]<0 and not p.is_on_floor(): left[0]=tick
			if left[1]<0 and not foe.is_on_floor() and not frozen(): left[1]=tick
			if left[0]>=0:
				apart[0]=maxf(apart[0],absf(p.position.y-foe.position.y))
				side[0]=minf(side[0],foe.position.x-p.position.x)
				side[1]=maxf(side[1],foe.position.x-p.position.x))
		if left[0]>=0: rose.append(hold)
		if left[0]>=0 and absi(left[0]-left[1])>1: late.append("%d frames: he in %d, the foe in %d" % [hold,left[0],left[1]])
		await clear_enemies()
	check(not rose.has(4) and not rose.has(6) and rose.has(14) and rose.has(24),"A tap leaves him on the ground, a held button takes him along (held for %s frames)" % str(rose))
	check(late.is_empty() and apart[0]<24.0 and side[0]>30.0 and side[1]<62.0,"They leave the ground together and stay side by side (at most %.0f px apart in height, %.0f to %.0f px beside each other)%s" % [apart[0],side[0],side[1],"" if late.is_empty() else ": "+"; ".join(late)])
	var high: float=await height_of([[0,"attack","ui_up",24]])
	check(absf(high-jump_height)<8.0,"The leap is as high as a jump, also without a foe (%.0f px)" % high)
	# After a tap he can jump after the foe himself, and strikes it in the air.
	await stand(300)
	var foe=await target("bandit",346)
	var states: Array=only_moves(await keys([[0,"attack","ui_up"],[16,"jump",null,20],[30,"attack"]],60))
	check(states==["RisingCut","Jump","AirCut1"] and is_equal_approx(taken(foe),2.0),"A tap, a jump after the foe, a cut in the air: %s, %.1f points" % [", ".join(states),taken(foe)])
	await clear_enemies()

func after_any_cut() -> void:
	# It can follow any cut of the ground combo, from a stand and on the run, whatever the distance.
	var missed: Array[String]=[]
	var tried: int=0
	for number in 4:
		for start: float in [44.0,66.0,84.0]:
			for running: bool in [false,true]:
				await stand(300)
				var foe=await target("bandit",300.0+start+(140.0 if running else 0.0))
				if running:
					press("move_right")
					await until(func() -> bool: return foe.position.x-p.position.x<=start,60)
				var list: Array=[]
				for i in number: list.append([i*11,"attack"])
				list.append([number*11,"attack","ui_up",20])
				var top: Array[float]=[FLOOR]
				var states: Array=only_moves(await keys(list,number*11+44,func(_tick: int) -> void: top[0]=minf(top[0],foe.position.y)))
				release("move_right")
				tried+=1
				if states.slice(0,number+1)!=GROUND.slice(0,number)+["RisingCut"] or FLOOR-top[0]<80.0: missed.append("after %d cuts from %.0f px%s: %s, %.0f px high" % [number,start,", running" if running else "",", ".join(states),FLOOR-top[0]])
				await clear_enemies()
	check(missed.is_empty(),"The launcher comes after no, one, two or three cuts and lifts the foe (%d tried)%s" % [tried,"" if missed.is_empty() else ": "+"; ".join(missed)])
	# Up a moment too late: the cut that had begun gives way to the launcher, and still reaches the foe.
	await stand(300)
	var foe=await target("bandit",350)
	var states: Array[String]=[]
	for tick in 60:
		if tick in [0,12]: press("attack")
		if tick==2: release("attack")
		if tick==14: press("ui_up")
		if tick==32: release_all()
		await physics_frame
		if states.is_empty() or states[-1]!=p.fsm.state_name: states.append(p.fsm.state_name)
	check(states.has("RisingCut") and taken(foe)>2.0,"Up two frames after the button still makes a launcher of the second cut (%s, %.1f points)" % [", ".join(only_moves(states)),taken(foe)])
	await clear_enemies()

func on_a_guard() -> void:
	# A raised guard turns the blade: then there is nobody to rise with.
	await stand(300)
	var monk=await target("monk",346)
	monk.change("rest")
	monk.facing=-1
	var high: Array[float]=[FLOOR]
	await keys([[0,"attack","ui_up",24]],40,func(_tick: int) -> void: high[0]=minf(high[0],p.position.y))
	check(taken(monk)==0.0 and high[0]>FLOOR-4.0 and monk.is_on_floor(),"On a raised guard the launcher rings, and both stay on the ground")
	await clear_enemies()

func once_in_the_air() -> void:
	# What is in the air already is not thrown up again until it has stood on the ground.
	await stand(300)
	var foe=await target("bandit",346)
	var blow: HitData=p.make_cut_hit(p.fsm.get_state("RisingCut").cut)
	foe.get_node("Hurtbox").take_hit(blow)
	await until(func() -> bool: return foe.velocity.y>100.0,60)
	foe.health.immune_left=0
	foe.get_node("Hurtbox").take_hit(blow)
	await frames(2)
	var second: float=foe.velocity.y
	await until(func() -> bool: return foe.is_on_floor() and not foe.launched,120)
	foe.health.immune_left=0
	foe.get_node("Hurtbox").take_hit(blow)
	await frames(2)
	check(second>=0.0 and foe.velocity.y<-450.0,"Nobody is launched twice in one flight; on his feet again, he can be (%.0f and %.0f px/s)" % [second,foe.velocity.y])
	await clear_enemies()

# --- The air combo --------------------------------------------------------------------------------
func three_cuts() -> void:
	lost.clear()
	await up_to(560)
	var seen: Array=only_moves(await keys([[0,"attack"],[10,"attack"],[20,"attack"],[34,"attack"]],46))
	check(seen==AIR,"Three cuts in the air, and a fourth press does nothing: %s" % ", ".join(seen))
	await up_to(340)
	p.air_cuts_made=3
	seen=only_moves(await keys([[0,"attack"]],14))
	check(seen.is_empty() and lost==["attack"],"With none left, a press is forgotten after 0.15 seconds")
	await until(func() -> bool: return p.is_on_floor(),90)
	await frames(2)
	check(p.air_cuts_made==0 and p.next_air_cut()=="AirCut1","The ground gives them back")
	# Empty or not, whatever the rhythm: three presses are three cuts.
	var wrong: Array[String]=[]
	lost.clear()
	for pause in range(5,23):
		await up_to(560)
		seen=only_moves(await keys([[0,"attack"],[pause,"attack"],[pause*2,"attack"]],pause*2+20))
		if seen!=AIR: wrong.append("every %d frames: %s" % [pause,", ".join(seen)])
	check(wrong.is_empty() and lost.is_empty(),"Three presses are three cuts in the air, whatever the rhythm (a press every 5 to 22 frames)%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	# A press that finds no cut left waits for the ground if that is near.
	await up_to(14)
	p.air_cuts_made=3
	await tap("attack")
	check(await until(func() -> bool: return p.fsm.state_name=="Cut1",14),"Pressed just before he lands, it is the first cut on the ground")

func only_the_ground() -> void:
	# Neither a second jump nor a wall, neither a dash nor a Rising Cut gives him new cuts.
	var stone=game.room._wall(Rect2(366,200,30,340))
	var given: Array[String]=[]
	var ways: Dictionary={
		"a second jump":func() -> void: await tap("jump",4),
		"a dash":func() -> void: await tap("dash"),
		"a Rising Cut":func() -> void: await aimed("ui_up","attack"),
		"a wall":func() -> void:
			press("move_right")
			await until(func() -> bool: return p.fsm.state_name=="WallSlide",50)
			await tap("jump",6)
			release("move_right")}
	for way: String in ways:
		await up_to(330,330)
		p.air_cuts_made=3
		await ways[way].call()
		if p.is_on_floor() or p.air_cuts_made!=3: given.append(way)
		release_all()
	stone.queue_free()
	await frames(2)
	check(given.is_empty(),"Only the ground gives him his air combo back%s" % ("" if given.is_empty() else ", but: "+", ".join(given)))

func they_hang() -> void:
	# A cut that lands stops both of them for a fifth of a second of the game's own time.
	for number in 3:
		var foe=await in_the_air("bandit")
		p.air_cuts_made=number
		await tap("attack",1)
		await until(func() -> bool: return taken(foe)>0.0,20)
		var still: Array[int]=[0,0]
		var from:=Vector2(p.position.y,foe.position.y)
		for tick in 40:
			await physics_frame
			if frozen(): continue
			if absf(p.position.y-from.x)<1.5: still[0]+=1
			if absf(foe.position.y-from.y)<1.5: still[1]+=1
		check(absi(still[0]-13)<=2 and absi(still[1]-13)<=2,"Air cut %d holds both for about 0.2 seconds (%.2f s and %.2f s)" % [number+1,still[0]/60.0,still[1]/60.0])
		await clear_enemies()
	# On the way up nobody is stopped: they only stop falling.
	var foe=await in_the_air("bandit")
	p.velocity.y=-400.0
	foe.velocity.y=-400.0
	await tap("attack",1)
	await until(func() -> bool: return taken(foe)>0.0,20)
	await frames(6)
	check(p.velocity.y<-100.0 and foe.velocity.y<-100.0,"On the way up a cut does not stop them (%.0f and %.0f px/s)" % [p.velocity.y,foe.velocity.y])
	await clear_enemies()
	# A lantern or a bell holds nobody.
	await stand(300)
	var bell=Node2D.new()
	bell.add_to_group("road_traps")
	p.hang_left=0.0
	var area=Area2D.new()
	bell.add_child(area)
	game.room.add_child(bell)
	p._on_katana_landed(area,p.make_cut_hit(p.fsm.get_state("AirCut1").cut),HitData.Result.HIT)
	check(p.hang_left==0.0,"Only a foe holds him in the air, not a lantern")
	bell.queue_free()
	await frames(2)

func a_miss() -> void:
	# A cut that meets nobody slows his fall a little, and never makes a jump higher.
	var fallen: Array[float]=[]
	for cutting: bool in [false,true]:
		await up_to(300)
		if cutting: await tap("attack",1)
		else: await frames(1)
		var from: float=p.position.y
		await frames(16)
		fallen.append(p.position.y-from)
	check(fallen[1]<fallen[0]*.95 and fallen[1]>fallen[0]*.6,"A miss slows the fall a little (%.0f px instead of %.0f in the same time)" % [fallen[1],fallen[0]])
	var high: float=await height_of([[0,"jump",null,30],[6,"attack"],[18,"attack"],[30,"attack"]])
	check(high<=jump_height+1.0,"Cutting into the air makes no jump higher (%.0f and %.0f px)" % [high,jump_height])

func the_numbers() -> void:
	var worth: Array[float]=[]
	for number in 3:
		var foe=await in_the_air("bandit")
		p.air_cuts_made=number
		for tick in 20:
			foe.health.immune_left=0
			if tick==0: press("attack")
			if tick==1: release("attack")
			await physics_frame
		worth.append(taken(foe))
		await clear_enemies()
	check(is_equal_approx(worth[0],.8) and is_equal_approx(worth[1],.8) and is_equal_approx(worth[2],1.2),"The air cuts are worth 80, 80 and 120 per cent, and strike once each: %s" % str(worth))
	# What is meant to fall to a single blow falls to the lightest one, too.
	var clone:=Node2D.new()
	clone.set_script(load("res://scripts/bosses/shadow_clone.gd"))
	game.room.add_child(clone)
	clone.get_node("Hurtbox").take_hit(p.make_cut_hit(p.fsm.get_state("AirCut1").cut))
	await frames(2)
	check(not is_instance_valid(clone),"A single cut in the air dispels a shadow clone")
	var freeze: Array[float]=[]
	for state: String in ["RisingCut"]+AIR+["FallingCut"]: freeze.append(p.fsm.get_state(state).cut.freeze_time)
	check(freeze==[.1,.05,.05,.1,.1],"The launcher, the last air cut and the slam freeze for 0.1 seconds, the others for 0.05: %s" % str(freeze))

# --- The slam -------------------------------------------------------------------------------------
func the_drop() -> void:
	# A tenth of a second of stillness, whatever speed he had, and then straight down.
	var wrong: Array[String]=[]
	for speed: float in [-500.0,0.0,600.0]:
		await up_to(340)
		p.velocity.y=speed
		press("ui_down")
		press("attack")
		await until(func() -> bool: return p.fsm.state_name=="FallingCut",4)
		var waited: int=0
		var moved: float=p.position.y
		while p.fsm.current.phase=="hang" and waited<30:
			waited+=1
			await physics_frame
		moved=absf(p.position.y-moved)
		await physics_frame
		release_all()
		if absi(waited-7)>1 or moved>22.0 or p.velocity.y<800.0: wrong.append("at %.0f px/s: %d frames, %.0f px" % [speed,waited,moved])
		await until(func() -> bool: return p.is_on_floor(),60)
	check(wrong.is_empty(),"A pause of 0.1 seconds, then he drops%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	var heights: Array[String]=[]
	for high in range(14,320,18):
		await up_to(high)
		await aimed("ui_down","attack")
		await until(func() -> bool: return p.is_on_floor() and p.fsm.state_name!="FallingCut",90)
		if p.fsm.state_name!="Idle" or absf(p.position.y-FLOOR)>1.5: heights.append("%d px: %s" % [high,p.fsm.state_name])
	check(heights.is_empty(),"From every height he lands and stands again%s" % ("" if heights.is_empty() else ": "+"; ".join(heights)))

func down_together() -> void:
	# The foe in front of him goes down with him, and both are on the ground at the same moment.
	var wrong: Array[String]=[]
	for kind in LIGHT:
		for apart: float in [-10.0,20.0,50.0]:
			var foe=await in_the_air(kind,150.0,apart)
			var land: Array[int]=[-1,-1]
			press("ui_down")
			press("attack")
			for tick in 60:
				await physics_frame
				if tick==2: release_all()
				if land[0]<0 and p.is_on_floor(): land[0]=tick
				if land[1]<0 and foe.is_on_floor(): land[1]=tick
				if land[0]>=0 and land[1]>=0: break
			if land.has(-1) or absi(land[0]-land[1])>5 or not is_equal_approx(taken(foe),2.0): wrong.append("%s at %.0f px: frames %s, %.1f points" % [kind,apart,str(land),taken(foe)])
			await clear_enemies()
	check(wrong.is_empty(),"The slam takes every foe down with him, for 200 per cent%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))

func the_shockwave() -> void:
	# It strikes whoever stands near where he lands, but nobody twice, and nobody far away or up in the air.
	await stand(300)
	var foes: Dictionary={}
	for where: float in [220.0,262.0,338.0,386.0,430.0]: foes[where]=await target("bandit",where)
	var flying=await target("bandit",250.0)
	flying.set_physics_process(false)
	flying.position=Vector2(250,FLOOR-70)
	await up_to(170)
	await aimed("ui_down","attack")
	await until(func() -> bool: return p.is_on_floor(),60)
	await frames(24)
	var worth: Array=foes.values().map(func(foe) -> float: return taken(foe))
	check(worth==[1.0,1.0,2.0,1.0,0.0] and taken(flying)==0.0,"200 per cent under the blade, 100 for those near by, nothing far away or in the air: %s" % str(worth))
	check(foes[262.0].position.x<262.0 and foes[386.0].position.x>386.0,"It throws them away to both sides")
	await clear_enemies()
	# No Ki comes of it, and a raised guard holds it off.
	await stand(300)
	var monk=await target("monk",238)
	monk.change("rest")
	monk.facing=1
	p.ki=40.0
	await up_to(150)
	await aimed("ui_down","attack")
	await until(func() -> bool: return p.is_on_floor(),60)
	await frames(20)
	check(taken(monk)==0.0 and monk.state!="stunned" and p.ki<=40.0,"The shockwave breaks no guard and gives no Ki")
	await clear_enemies()

func the_landing() -> void:
	# A dash breaks off the landing at once, a jump waits for 0.2 seconds: hopping up and down is no way to fight.
	var after: Dictionary={}
	for escape: String in ["dash","jump"]:
		await up_to(150)
		await aimed("ui_down","attack")
		await until(func() -> bool: return p.is_on_floor(),60)
		press(escape)
		var waited: int=0
		for tick in 40:
			await physics_frame
			if p.fsm.state_name!="FallingCut": break
			waited+=1
			if tick==2: release(escape)
		after[escape]=[p.fsm.state_name,waited]
		release_all()
		await until(func() -> bool: return p.is_on_floor() and p.fsm.state_name=="Idle",120)
	check(after.dash[0]=="Dash" and after.dash[1]<=2 and after.jump[0]=="Jump" and absi(after.jump[1]-12)<=2,"Out of the landing: %s" % str(after))

# --- From the ground to the air and back down -----------------------------------------------------
## The keys of the whole chain, a press every `pause` frames.
func chain(pause: int) -> Array:
	return [[0,"attack"],[pause,"attack"],[pause*2,"attack"],[pause*3,"attack","ui_up",pause*2-1],
		[pause*5,"attack"],[pause*6,"attack"],[pause*7,"attack"],[pause*8,"attack","ui_down"]]

func every_rhythm() -> void:
	# (The settings can turn the freeze of a blow off. Then the foe leaves the ground a little before him.)
	for freeze: bool in [true,false]:
		progress.settings.freeze=freeze
		var wrong: Array[String]=[]
		lost.clear()
		for pause in range(8,19):
			await stand(300)
			var foe=await target("bandit",346)
			var seen: Array=only_moves(await keys(chain(pause),pause*8+50))
			if seen!=GROUND+["RisingCut"]+AIR+["FallingCut"] or not is_equal_approx(taken(foe),9.5): wrong.append("every %d frames: %s, %.1f points" % [pause,", ".join(seen),taken(foe)])
			await clear_enemies()
		check(wrong.is_empty() and lost.is_empty(),"Three cuts, launcher, three cuts in the air, slam: 950 per cent, whatever the rhythm (a press every 8 to 18 frames%s)%s%s" % ["" if freeze else ", the freeze turned off","" if wrong.is_empty() else ": "+"; ".join(wrong),"" if lost.is_empty() else "; lost: "+", ".join(lost)])
	progress.settings.freeze=true

func every_foe() -> void:
	var wrong: Array[String]=[]
	lost.clear()
	for kind in LIGHT:
		for start: float in [44.0,80.0]:
			await stand(300)
			var foe=await target(kind,300.0+start)
			var seen: Array=only_moves(await keys(chain(12),150))
			if seen!=GROUND+["RisingCut"]+AIR+["FallingCut"] or not is_equal_approx(taken(foe),9.5) or stuck(foe) or stuck(p): wrong.append("%s from %.0f px: %s, %.1f points" % [kind,start,", ".join(seen),taken(foe)])
			await clear_enemies()
	check(wrong.is_empty() and lost.is_empty(),"The whole chain lands on every foe that can be lifted%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	# On the run, and to the left.
	wrong.clear()
	for way: int in [1,-1]:
		await stand(520)
		var foe=await target("bandit",520.0+way*170.0)
		foe.facing=-way
		var ahead: String="move_right" if way>0 else "move_left"
		press(ahead)
		await until(func() -> bool: return absf(foe.position.x-p.position.x)<84.0,60)
		var seen: Array=only_moves(await keys(chain(12),150,func(tick: int) -> void: if tick==30: release(ahead)))
		if seen!=GROUND+["RisingCut"]+AIR+["FallingCut"] or not is_equal_approx(taken(foe),9.5): wrong.append("%s: %s, %.1f points" % [ahead,", ".join(seen),taken(foe)])
		await clear_enemies()
	check(wrong.is_empty(),"...and out of a run, to both sides%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))

## The same with real keys and with the buttons of a controller, as the system reports them.
func both_devices() -> void:
	for pad: bool in [false,true]:
		lost.clear()
		# (Away from the door: in front of it, up leads out.)
		await stand(560)
		var foe=await target("bandit",606)
		var cut: int=JOY_BUTTON_X if pad else KEY_J
		var up: int=JOY_BUTTON_DPAD_UP if pad else KEY_W
		var down: int=JOY_BUTTON_DPAD_DOWN if pad else KEY_S
		var seen: Array[String]=["Idle"]
		for tick in 150:
			for at: Array in [[0,3],[12,3],[24,3],[36,20],[60,3],[72,3],[84,3],[96,3]]:
				if tick==at[0]: device(cut,true,pad)
				if tick==at[0]+at[1]: device(cut,false,pad)
			if tick in [35,57]: device(up,tick==35,pad)
			if tick in [95,100]: device(down,tick==95,pad)
			await physics_frame
			if p.fsm.state_name!=seen[-1]: seen.append(p.fsm.state_name)
		var moves: Array=only_moves(seen)
		check(moves==GROUND+["RisingCut"]+AIR+["FallingCut"] and lost.is_empty() and is_equal_approx(taken(foe),9.5),"%s: %s, %.1f points, no press lost" % ["□ □ □, ↑ + □ held, □ □ □, ↓ + □ on the controller" if pad else "J J J, W + J held, J J J, S + J on the keyboard",", ".join(moves),taken(foe)])
		await clear_enemies()

# --- Rough handling -------------------------------------------------------------------------------
func broken_off() -> void:
	# Struck, in a conversation, in another room or dead in the middle of a leap or of a hold in the air:
	# nothing of it is left. (Every part of every cut: ground_combo_test.)
	progress.settings.shake=false
	var ways: Dictionary={
		"struck":func() -> void:
			p.health.immune_left=0
			p.invulnerable_left=0
			p.health.damage(1,Vector2.LEFT),
		"in a conversation":func() -> void: p.cancel_actions(),
		"in another room":func() -> void: await game.load_room("dojo",Vector2(300,639)),
		"dead":func() -> void:
			p.health.immune_left=0
			p.health.damage(99,Vector2.LEFT)}
	for way: String in ways:
		var wrong: Array[String]=[]
		for moment: String in ["the leap","the hold"]:
			var foe
			if moment=="the leap":
				await stand(300)
				foe=await target("bandit",346)
				press("ui_up")
				press("attack")
				await until(func() -> bool: return p.fsm.state_name=="RisingCut" and not p.is_on_floor(),30)
			else:
				foe=await in_the_air("bandit")
				await tap("attack",1)
				await until(func() -> bool: return p.hang_left>0.0 and not frozen(),40)
			await ways[way].call()
			release_all()
			await physics_frame
			var rest: Array[String]=left_over()
			if p.hang_left>0.0: rest.append("he still hangs there")
			if way=="dead":
				await until(func() -> bool: return game.ui.mode=="death",400)
				game._on_command("retry")
				await until(func() -> bool: return not game.busy and game.ui.mode=="none",300)
			p=game.player
			p.health.immune_left=1000
			if not await until(func() -> bool: return p.is_on_floor() and p.fsm.state_name=="Idle",150): rest.append("he does not come down")
			if p.air_cuts_made!=0 or p.locked: rest.append("no new air combo")
			if not rest.is_empty(): wrong.append("%s: %s" % [moment,", ".join(rest)])
			if is_instance_valid(foe): foe.queue_free()
			await frames(2)
			if way=="dead": await enter("dojo",Vector2(300,639))
		check(wrong.is_empty(),"%s in the leap or in the hold: nothing is left behind%s" % [way.capitalize(),"" if wrong.is_empty() else ": "+"; ".join(wrong)])

func tight_places() -> void:
	# In a corner, under a low ceiling and at the edge of a platform: nobody gets stuck.
	var wrong: Array[String]=[]
	for place: String in ["a wall behind the foe","a wall behind him","a low ceiling","both"]:
		var stones: Array=[]
		if place in ["a wall behind the foe","both"]: stones.append(game.room._wall(Rect2(366,300,40,340)))
		if place=="a wall behind him": stones.append(game.room._wall(Rect2(246,300,40,340)))
		if place in ["a low ceiling","both"]: stones.append(game.room._wall(Rect2(200,480,300,30)))
		await frames(2)
		for kind: String in ["bandit","elite","wolf"]:
			await stand(300)
			var foe=await target(kind,344)
			await keys(chain(11),170)
			await until(func() -> bool: return p.is_on_floor() and foe.is_on_floor(),60)
			if stuck(p) or stuck(foe) or p.fsm.state_name!="Idle" or absf(p.position.y-FLOOR)>1.5 or absf(foe.position.y-FLOOR)>1.5: wrong.append("%s, %s: he %s in %s, the foe %s" % [place,kind,str(p.position.round()),p.fsm.state_name,str(foe.position.round())])
			# He can still walk away.
			var from: float=p.position.x
			press("move_right" if place=="a wall behind him" else "move_left")
			await frames(16)
			if absf(p.position.x-from)<20.0: wrong.append("%s, %s: he cannot walk away" % [place,kind])
			release_all()
			await clear_enemies()
		for stone in stones: stone.queue_free()
		await frames(2)
	check(wrong.is_empty(),"In corners and under a ceiling nobody gets stuck%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	# The floor of the dojo ends at 1040: a foe thrown over the edge falls, and he comes back.
	await stand(1000)
	var foe=await target("bandit",1030)
	await keys(chain(11),170)
	await until(func() -> bool: return p.is_on_floor(),200)
	check(p.is_on_floor() and p.fsm.state_name in ["Idle","FallingCut"] and not stuck(p),"At the edge of the floor the chain ends well, too")
	await clear_enemies()

func never_for_ever() -> void:
	# A bot that wants nothing but to stay in the air, over a foe that never dies: every cut, the second jump,
	# the Rising Cut, the dash and the umbrella. And then nine that press everything at random.
	var longest: Array[float]=[0.0]
	var clock: Array[float]=[0.0]
	var watch:=func() -> void:
		clock[0]=0.0 if p.is_on_floor() else clock[0]+1.0/60.0
		longest[0]=maxf(longest[0],clock[0])
	physics_frame.connect(watch)
	for round_number in 3:
		await stand(300)
		var foe=await immortal("bandit",346)
		await keys([[0,"attack","ui_up",22]],24)
		for tick in 420:
			if is_instance_valid(foe) and foe.position.y>p.position.y+20.0: foe.position=Vector2(p.position.x+p.facing*40.0,p.position.y)
			if p.is_on_floor(): break
			var beat: int=tick%8
			if beat==0:
				if not p.next_air_cut().is_empty(): press("attack")
				elif p.hang_left>0.0: pass
				elif p.air_rises>0 and p.velocity.y>-40.0:
					press("ui_up")
					press("attack")
				elif p.air_jumps>0 and p.velocity.y>-40.0: press("jump")
				elif p.air_dashes>0: press("dash")
				else: press("jump")
			if beat==4:
				for action: String in ["attack","ui_up","dash"]: release(action)
				if p.fsm.state_name!="Glide": release("jump")
			await physics_frame
		release_all()
		await until(func() -> bool: return p.is_on_floor(),400)
		await clear_enemies()
	var clever: float=longest[0]
	check(clever<7.0,"Whoever does everything to stay up is down again after %.1f seconds" % clever)
	longest[0]=0.0
	var chance:=RandomNumberGenerator.new()
	var bad: Array[String]=[]
	for number in 9:
		chance.seed=100+number
		await stand(430)
		for where: float in [380.0,500.0,560.0]:
			await immortal(["bandit","elite","wolf"][int(where/60.0)%3],where)
		p.ki=100.0
		for tick in 300:
			if tick%3==0:
				var action: String=["attack","attack","attack","attack","jump","ui_up","ui_down","dash","move_left","move_right","heavy","skill","parry"][chance.randi()%13]
				if chance.randf()<.55: press(action)
				else: release(action)
			p.health.immune_left=1000
			await physics_frame
		release_all()
		if not await until(func() -> bool: return p.is_on_floor() and p.fsm.state_name in ["Idle","Run"],400): bad.append("%d: %s" % [number,p.fsm.state_name])
		if stuck(p): bad.append("%d: stuck" % number)
		await clear_enemies()
	physics_frame.disconnect(watch)
	check(bad.is_empty() and longest[0]<7.0,"Nine times everything pressed at random: he always stands again, at the latest after %.1f seconds%s" % [longest[0],"" if bad.is_empty() else ": "+"; ".join(bad)])
