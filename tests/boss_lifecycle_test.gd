extends SceneTree
## Lifecycle of the guardians, the mini-bosses, the ronin's own shadow and the ten of the night parade on
## the shared SamuraiBoss framework (BOT_ONLY=kage,kappa checks only those): intro (name card and
## camera pan), every attack's 0.4-0.8 s telegraph and recovery, each signature mechanic, the
## stagger meter, phase changes, death and retry, victory, reward and save. Damage here is
## injected; victories by real input are checked by boss_input_test.gd.
const GUARDIANS: Array=[["kagemaru_arena","kagemaru"],["tetsu_arena","tetsu_oni"],["chochin_arena","chochin"],["yukiko_arena","yukiko"],["kurogane_arena","kurogane"],
	["spider_nest","jorogumo"],["tengu_perch","karasu_tengu"],["kappa_pool","kappa"],["weasel_den","kamaitachi"],["wheel_yard","wanyudo"],
	["mirror_hall","kage"],
	["kettle_hollow","bunbuku"],["fox_shrine","okon"],["thunder_terrace","raitaro"],["centipede_pit","omukade"],["black_shallows","umibozu"],
	["quiet_inn","oroku"],["ape_quarry","iwao"],["moon_field","mochizuki"],["unburied_field","gashadokuro"],["last_lantern","nurarihyon"]]
var game
var progress
var checks: int=0
var errors: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("BOSS PASS: ",message)
	else:
		errors+=1
		push_error("BOSS FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func state_until(b,targets: Array,limit: int=600) -> bool:
	for i in limit:
		if not is_instance_valid(b): return false
		if b.state in targets: return true
		await physics_frame
	return false

func dangers() -> Array:
	return get_nodes_in_group("boss_dangers").filter(func(d) -> bool: return not d.cancelled)

func neutral(b) -> void:
	# Ends whatever the guardian was doing so a chosen attack can be exercised from a clean
	# state, and holds it idle (a negative clock) so it does not start one of its own meanwhile.
	if b.state=="attack": b.end_attack(b.action)
	b.strike.disable()
	if b.vanished:
		b.vanished=false
		b._set_hurt(true)
	if b.state in ["idle","telegraph","attack","recover","staggered"]:
		b.state="idle"
		b.clock=-10.0
	for clone in get_nodes_in_group("shadow_clones"): clone.vanish()
	game.room.clear_boss_dangers()

func force(b,action: String) -> void:
	neutral(b)
	await frames(2)
	neutral(b)
	# A few attacks are measured from a known distance.
	match action:
		"dash_slash","charge","ice_spikes","roll","whirl_dash","iai": b.position.x=1300.0
		"step","falling": b.position.x=game.player.position.x+280.0
		"frost_breath": b.position.x=clampf(game.player.position.x+150.0,b.arena_left,b.arena_right)
		# (A row of marks ends at the gate: it is counted in the middle of the field.)
		"rain","rockfall","roar","hands","venom","mochi","moonbeam": if in_corner==0.0: game.player.position.x=1000.0
	b.action=action
	# (A move that only prepares another never ends a string: something of its own always follows.)
	b.string_left=1 if b.attack_tags(action).has("opener") else 0
	b.state="telegraph"
	b.clock=0
	b.extra_recovery=0
	b.velocity=Vector2.ZERO
	b._face_player()
	b.begin_telegraph(action)

func hit(target,damage: int,direction: Vector2,guard_break: bool=false) -> int:
	var data:=HitData.make(damage,direction,game.player,true)
	data.guard_break=guard_break
	data.kind="cut"
	return target.get_node("Hurtbox").take_hit(data)

func exercise(b,identity: String,action: String) -> void:
	var label: String=identity+" / "+action
	await force(b,action)
	await frames(3)
	var harmless: bool=not b.strike.enabled
	for effect in dangers():
		if effect.is_dangerous(): harmless=false
	check(harmless and b.warning(action).length()>15,label+" begins with a harmless, readable telegraph")
	var warn: float=b.current_telegraph()
	check(warn>=.4 and warn<=.8,label+" telegraph lasts %.2f s (0.4-0.8)" % warn)
	var clock: float=b.clock
	paused=true
	await frames(10)
	paused=false
	check(is_equal_approx(clock,b.clock),label+" telegraph freezes while paused")
	check(await state_until(b,["attack"],80),label+" releases its strike on time")
	if b.has_method("landing"): await parade(b,identity,action)
	else: await signature(b,identity,action)
	if b.state=="attack":
		check(await state_until(b,["recover","staggered","idle"],620),label+" ends in a recovery window")
	if b.state=="recover": check(not b.strike.enabled and b.strike.collision_layer==0,label+" strike is off during recovery")

func signature(b,identity: String,action: String) -> void:
	# The attack-specific promises of the brief.
	match identity+"/"+action:
		"kagemaru/kunai":
			await frames(2)
			var fan: int=5 if b.phase>0 else 3
			check(dangers().filter(func(d) -> bool: return d.kind=="kunai").size()==fan,"Kagemaru throws a spread of %d kunai" % fan)
			var kunai=dangers().filter(func(d) -> bool: return d.kind=="kunai")[0]
			kunai.on_parried(game.player)
			check(kunai.deflected and kunai.motion.dot(kunai.spec.velocity)<0,"A parried kunai flies back at its thrower")
		"kagemaru/dash_slash":
			var start: float=b.position.x
			await frames(20)
			check(absf(b.position.x-start)>200,"Kagemaru's dash slash crosses the arena")
		"kagemaru/vanish":
			await frames(4)
			check(b.vanished and b.get_node("Hurtbox").collision_layer==0,"Kagemaru vanishes into smoke and cannot be cut")
			await frames(30)
			var behind: bool=signf(b.position.x-game.player.position.x)==-game.player.facing or absf(b.position.x-game.player.position.x)<100
			check(not b.vanished and behind,"Kagemaru reappears behind the ronin")
		"kagemaru/clones":
			await frames(3)
			var clones: Array=get_nodes_in_group("shadow_clones")
			check(clones.size()==2,"Phase 2: two shadow clones appear")
			check(b.get_node("Visual").shadow and clones.all(func(c) -> bool: return not c.get_node("Visual").shadow),"Only the real Kagemaru casts a ground shadow")
			if clones.size()>0:
				hit(clones[0],1,Vector2(1,0))
				await frames(2)
				check(get_nodes_in_group("shadow_clones").size()==1,"A single cut dispels a clone")
		"kagemaru/smoke":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="smoke").size()==3 and dangers().all(func(d) -> bool: return not d.is_dangerous()),"Smoke bombs hide the clearing but never hurt")
		"tetsu_oni/overhead":
			await frames(12)
			var waves: Array=dangers().filter(func(d) -> bool: return d.kind=="shockwave")
			check(waves.size()==2 and waves.all(func(d) -> bool: return d.motion.x!=0 and d.dimensions.y<=46),"The overhead slam sends a low, jumpable shockwave both ways")
		"tetsu_oni/sweep":
			await frames(8)
			var before: float=b.stagger
			b.on_parried(game.player)
			check(b.state=="staggered" or b.stagger>=before+69,"Parrying the club sweep staggers Tetsu-Oni heavily")
		"tetsu_oni/bell_throw":
			await frames(2)
			check(dangers().any(func(d) -> bool: return d.kind=="falling" and d.style=="bell"),"He tears down a bell and throws it at a marked spot")
		"tetsu_oni/jump_slam":
			for i in 120:
				if b.landed: break
				await physics_frame
			await frames(1)
			check(b.landed and dangers().filter(func(d) -> bool: return d.kind=="falling" and d.style=="rock").size()==4,"The jump slam brings rocks down from the ceiling")
		"tetsu_oni/charge":
			check(await state_until(b,["staggered"],200),"The charge into the arena wall stuns Tetsu-Oni")
		"chochin/lantern_burst":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="blast").size()==3 and dangers().filter(func(d) -> bool: return d.kind=="wisp").size()==9,"Her lanterns burst into fire wisps")
		"chochin/hair_whip":
			check(b.velocity.length()>200,"The hair whip lunges at the ronin")
		"chochin/teleport":
			await frames(20)
			check(b.lantern_posts.any(func(x: float) -> bool: return absf(b.position.x-x)<2),"She teleports to a lantern post")
		"chochin/possess":
			await frames(2)
			var lanterns: Array=get_nodes_in_group("bride_lanterns")
			var possessed: Array=lanterns.filter(func(l) -> bool: return l.possessed)
			check(game.room.darkness!=null and lanterns.size()==3 and possessed.size()==1 and b.vanished,"Phase 2: the pier is dark and she hides in one of three lanterns")
			if possessed.size()==1:
				var wrong=lanterns.filter(func(l) -> bool: return not l.possessed)[0]
				var flicker_true: Array[float]=[]
				var flicker_wrong: Array[float]=[]
				for i in 40:
					await physics_frame
					flicker_true.append(possessed[0].flicker)
					flicker_wrong.append(wrong.flicker)
				var jumps_true: int=0
				var jumps_wrong: int=0
				for i in range(1,40):
					if absf(flicker_true[i]-flicker_true[i-1])>.2: jumps_true+=1
					if absf(flicker_wrong[i]-flicker_wrong[i-1])>.2: jumps_wrong+=1
				check(jumps_true>jumps_wrong,"The possessed lantern flickers unevenly; the others glow smoothly")
				hit(wrong,1,Vector2(1,0))
				await frames(1)
				check(wrong.dark_left>0 and dangers().any(func(d) -> bool: return d.kind=="blast"),"Striking the wrong lantern makes it burst into fire")
				var hp: int=b.health.current
				hit(possessed[0],1,Vector2(1,0))
				await frames(1)
				check(b.health.current==hp-3 and b.state=="staggered" and not b.vanished,"Striking the true lantern tears her out, hurt and staggered")
		"yukiko/spin":
			await frames(2)
			check(b.strike.enabled and b.strike.shape.size.x>=250,"Her naginata spin sweeps a wide circle")
		"yukiko/ice_spikes":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="spikes").size()>=4,"A line of ice spikes races along the floor")
		"yukiko/frost_breath":
			game.player.chill_left=0
			for i in 50:
				if game.player.chill_left>0: break
				await physics_frame
			check(game.player.chill_left>0,"The freezing breath slows the ronin")
		"yukiko/blizzard":
			await frames(2)
			check(game.room.wind_at(game.player.position+Vector2(0,-20))!=0 and dangers().filter(func(d) -> bool: return d.kind=="spikes").size()==2,"The blizzard pushes toward the edge, where ice beds rise")
		"yukiko/pillars":
			await frames(70)
			var pillars: Array=get_nodes_in_group("ice_pillars")
			check(pillars.size()==3 and pillars.all(func(p) -> bool: return p.risen()>.5),"Ice pillars rise as temporary platforms and walls")
		"yukiko/naginata_rain":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="falling" and d.style=="naginata").size()==6,"Ice naginata fall onto marked spots")
		"kurogane/guard":
			await frames(2)
			var result: int=hit(b,1,Vector2(-b.facing,0))
			check(result==HitData.Result.BLOCKED and b.guard_countered,"Phase 1: Kurogane's guard parries a careless frontal cut")
			var countered: bool=false
			for i in 20:
				await physics_frame
				if b.strike.enabled: countered=true
			check(countered,"He answers the parried cut with a counter")
		"kurogane/desperation":
			check(game.ui.kanji.active and game.ui.kanji.character=="斬","Phase 3: the painted kanji 斬 announces the desperation cut")
			check(b.strike.pierce and b.strike.shape.size.y>=400 and b.strike.shape.size.x>=b.arena_right-b.arena_left,"The desperation cut covers the summit, high enough to catch a jump, and pierces a dash")
			var hp: int=b.health.current
			b.on_parried(game.player)
			check(b.health.current==hp-4 and b.state=="staggered","A perfect parry turns the demon's cut back on him")
		"kurogane/collapse":
			await frames(2)
			check(game.room.collapsible.any(func(f) -> bool: return f.state=="shaking"),"Phase 2: he brings part of the floor down, with a warning shake")
			await frames(50)
			check(game.room.collapsible.any(func(f) -> bool: return f.state=="fallen"),"The burnt floor gives way")
		"kurogane/fire_wave":
			await frames(10)
			check(dangers().filter(func(d) -> bool: return d.kind=="shockwave" and d.style=="fire").size()==2,"The flaming katana sends fire waves along the floor")
		"kurogane/debris":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="falling" and d.style=="debris").size()==6,"Phase 3: burning debris falls on marked spots")
		# --- Mini-bosses -----------------------------------------------------------------
		"jorogumo/web_spit":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="kunai" and d.style=="web").size()==2,"Jorōgumo spits web balls")
		"jorogumo/drop":
			for i in 90:
				if b.landed: break
				await physics_frame
			check(b.landed and b.position.y>=b.floor_y-8,"Jorōgumo drops on her thread and lands within reach")
		"jorogumo/spiderlings":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="shockwave" and d.style=="spider").size()==3,"Her spiderlings scuttle along the floor")
		"jorogumo/web_rain":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="falling" and d.style=="web").size()==5,"Phase 2: web strands fall on marked spots")
		"karasu_tengu/feathers":
			await frames(2)
			var feathers: Array=dangers().filter(func(d) -> bool: return d.kind=="kunai" and d.style=="feather")
			check(feathers.size()==3,"The tengu throws a fan of three feathers")
			if feathers.size()>0:
				feathers[0].on_parried(game.player)
				check(feathers[0].deflected,"A parried feather flies back at the tengu")
		"karasu_tengu/dive":
			for i in 90:
				if b.grounded: break
				await physics_frame
			check(b.grounded and b.position.y>=b.floor_y-8,"The tengu dives and lands within reach")
		"karasu_tengu/gust":
			await frames(2)
			check(game.room.wind_at(game.player.position+Vector2(0,-20))!=0 and dangers().any(func(d) -> bool: return d.kind=="shockwave" and d.style=="wind"),"His fan raises a gale and a gust along the ground")
		"karasu_tengu/storm":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="falling" and d.style=="feather").size()==6,"Phase 2: a storm of feathers falls on marked spots")
		"kappa/spit":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="kunai" and d.style=="water").size()==1,"The kappa spits water")
		"kappa/submerge":
			check(await state_until(b,["recover","idle"],120) and b.vanished and b.get_node("Hurtbox").collision_layer==0,"The kappa dives into its pool and vanishes")
		"kappa/emerge":
			await frames(2)
			check(not b.vanished and absf(b.position.x-b.emerge_x)<2,"It bursts out of the water where the spout marked")
		"kappa/grab":
			await frames(4)
			b.on_parried(game.player)
			check(b.state=="staggered" and b.spilled,"A parried grab makes the kappa bow and spill its water")
		"kappa/geyser":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="spikes" and d.style=="water").size()==4,"Phase 2: geysers rise from marked spots")
		"kamaitachi/whirl_dash":
			var start: float=b.position.x
			await frames(16)
			check(absf(b.position.x-start)>200,"The whirlwind dash crosses the den")
		"kamaitachi/wind_blades":
			await frames(32)
			var blades: Array=dangers().filter(func(d) -> bool: return d.kind=="kunai" and d.style=="wind")
			check(blades.size()==2 and blades.any(func(d) -> bool: return d.position.y>b.floor_y-30) and blades.any(func(d) -> bool: return d.position.y<b.floor_y-50),"Two wind blades: one low, one high")
		"kamaitachi/triple_cut":
			var cuts: bool=false
			for i in 30:
				if b.strike.enabled: cuts=true
				await physics_frame
			check(cuts and b.cut_index>=2,"Its sickles cut in a blur")
		"kamaitachi/trio":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="shockwave" and d.style=="wind").size()==2,"Phase 2: two whirlwinds race in from the edges")
		"wanyudo/roll":
			check(await state_until(b,["staggered"],220),"The wheel smashes into the wall and topples")
			check(dangers().any(func(d) -> bool: return d.kind=="fire"),"It leaves fire behind as it rolls")
		"wanyudo/bounce":
			var flames: bool=false
			for i in 120:
				if dangers().any(func(d) -> bool: return d.kind=="shockwave" and d.style=="fire"): flames=true
				if flames: break
				await physics_frame
			check(flames,"Each bounce lands with fire running both ways")
		"wanyudo/flame_ring":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="wisp").size()==8,"It bursts into a ring of flame")
		# --- The ronin's own shadow ------------------------------------------------------
		"kage/combo":
			var cuts: int=0
			var swinging: bool=false
			for i in 66:
				if b.strike.enabled and not swinging: cuts+=1
				swinging=b.strike.enabled
				await physics_frame
			check(cuts==3,"Kage cuts three times, as the ronin was taught (%d)" % cuts)
		"kage/iai":
			var start: float=b.position.x
			await frames(16)
			check(absf(b.position.x-start)>180 and b.heavy("iai"),"His Iaido Strike crosses the water, and breaks a guard that is not perfect")
		"kage/kunai":
			await frames(2)
			var kunai: Array=dangers().filter(func(d) -> bool: return d.kind=="kunai")
			check(kunai.size()==(3 if b.phase==0 else 4),"He throws a fan of kunai (%d)" % kunai.size())
			if kunai.size()>0:
				kunai[0].on_parried(game.player)
				check(kunai[0].deflected,"A parried kunai flies back at him")
		"kage/spirit":
			await frames(10)
			var waves: Array=dangers().filter(func(d) -> bool: return d.kind=="shockwave" and d.style=="crescent")
			check(waves.size()==1 and waves[0].dimensions.y<=70,"His crescent runs along the water, low enough to jump")
			if b.phase>0:
				await frames(18)
				check(b.stage==2 and dangers().filter(func(d) -> bool: return d.kind=="shockwave" and d.style=="crescent").size()>=1,"Phase 2: a second crescent follows the first")
		"kage/falling":
			for i in 90:
				if b.stage==2: break
				await physics_frame
			check(b.stage==2 and b.is_on_floor() and absf(b.position.x-game.player.position.x)<70,"He comes down, blade first, where the ronin stood (%.0f px beside him)" % absf(b.position.x-game.player.position.x))
			await frames(1)
			check(dangers().any(func(d) -> bool: return d.style=="crescent")==(b.phase>0),"The water leaps from under him only in phase 2")
		"kage/rising":
			await frames(4)
			check(b.velocity.y<-200 and b.strike.enabled and b.strike.shape.size.y>=100,"His Rising Cut reaches whoever jumps over him")
		"kage/stance":
			await frames(3)
			check(b.guarding(),"He waits with a still blade")
			var hp: int=b.health.current
			b.health.immune_left=0
			var result: int=hit(b,1,Vector2(-b.facing,0))
			check(result==HitData.Result.BLOCKED and b.health.current==hp and b.action=="riposte" and b.state=="telegraph","A careless cut into the stance is turned, and answered")
			check(await state_until(b,["attack"],60) and b.action=="riposte","The answer comes after a fair warning")
			await frames(2)
			check(b.strike.enabled,"...and it cuts")
		"kage/step":
			var side: float=signf(b.position.x-game.player.position.x)
			await frames(2)
			check(not b.accepts_hit(),"Nothing touches him on his way through")
			for i in 40:
				if b.stage>=1: break
				await physics_frame
			check(signf(b.position.x-game.player.position.x)==-side and b.facing==signf(game.player.position.x-b.position.x),"He comes out behind the ronin")
			for i in 30:
				if b.strike.enabled: break
				await physics_frame
			check(b.strike.enabled,"...and cuts from there")
		"kage/breath":
			var hp: int=b.health.current
			b.breaths=1
			b.health.immune_left=0
			await frames(20)
			hit(b,1,Vector2(b.facing,0))
			check(b.health.current==hp-1 and b.state=="recover" and b.breaths==0,"Phase 2: any blow breaks his Healing Breath")
			check(b.attack_weight("breath",400.0)==0.0,"...and he has no other")
			# Undisturbed it would have worked.
			b.breaths=1
			neutral(b)
			b.action="breath"
			b.end_attack("breath")
			check(b.health.current>hp and b.breaths==0,"Left alone, he would have been stronger")
			b.health.current=hp
		"wanyudo/inferno":
			await frames(2)
			check(dangers().filter(func(d) -> bool: return d.kind=="falling" and d.style=="fireball").size()==6,"Phase 2: fireballs fall on marked spots")

## How many attacks of one kind (and style) are in the arena.
func count(kind: String,style: String="") -> int:
	return dangers().filter(func(d) -> bool: return d.kind==kind and (style.is_empty() or d.style==style)).size()

## Waits until something is true, while the move goes on.
func meanwhile(b,condition: Callable,limit: int=150) -> bool:
	for i in limit:
		if condition.call(): return true
		if b.state!="attack": return condition.call()
		await physics_frame
	return condition.call()

## How often the strike of its body begins during the move.
func blows(b) -> int:
	var number: int=0
	var before: bool=false
	while b.state=="attack":
		if b.strike.enabled and not before: number+=1
		before=b.strike.enabled
		await physics_frame
	return number

## In a corner. A row of marks ends at the gate; pushed back into the arena, its marks would close the very
## gap in which he stands. And what is aimed at him has to reach him there, or a corner would be a safe place.
const ROWS: Dictionary={"okon":["rain",110.0],"omukade":["rockfall",84.0],"iwao":["roar",90.0],"mochizuki":["mochi",110.0],"gashadokuro":["hands",80.0]}
var in_corner: float=0.0
func corners(b,identity: String) -> void:
	if not ROWS.has(identity): return
	for corner in [376.0,1688.0]:
		in_corner=corner
		game.room.set_arena_wind(0.0,0.0)
		game.player.reset_player_state(Vector2(corner,b.floor_y-1))
		game.player.health.immune_left=1000
		await force(b,ROWS[identity][0])
		await state_until(b,["attack"])
		await frames(2)
		var row: Array=dangers().filter(func(d) -> bool: return d.kind!="gust").map(func(d) -> float: return d.spec.to.x if d.spec.has("to") else d.position.x)
		row.sort()
		var apart: bool=true
		for k in range(1,row.size()): if row[k]-row[k-1]<ROWS[identity][1]: apart=false
		var nearest: float=9999.0
		for x: float in row: nearest=minf(nearest,absf(x-corner))
		check(row.size()>=2 and apart and nearest<70.0,"%s / %s: at the %s gate the row ends, its gaps stay open, and the corner is no hiding place" % [identity,ROWS[identity][0],"left" if corner<1000.0 else "right"])
	in_corner=0.0
	neutral(b)
	game.player.reset_player_state(Vector2(1000,b.floor_y-1))
	game.player.health.immune_left=1000

## The moves of the ten yokai, each one with what its words promise.
func parade(b,identity: String,action: String) -> void:
	var p=game.player
	var later: int=mini(b.phase,1)
	match identity+"/"+action:
		"bunbuku/roll":
			var first: int=b.way
			check(await meanwhile(b,func() -> bool: return b.bounced==1) and b.way==-first,"The wall sends the kettle back")
		"bunbuku/lid":
			var lid=dangers().filter(func(d) -> bool: return d.kind=="disc")[0]
			var out: float=signf(lid.motion.x)
			check(await meanwhile(b,func() -> bool: return is_instance_valid(lid) and signf(lid.motion.x)==-out,90) or is_instance_valid(lid) and signf(lid.motion.x)==-out,"His lid flies out and turns back to him")
		"bunbuku/steam": check(count("gust","steam")==1,"Steam blows in front of the spout")
		"bunbuku/drop": check(await meanwhile(b,func() -> bool: return count("shockwave")==2),"He comes down on his kettle, and the ground answers to both sides")
		"bunbuku/hide":
			var hp: int=b.health.current
			b.health.immune_left=0
			hit(b,2,Vector2(1,0))
			await frames(2)
			check(b.health.current==hp and count("blast")==1,"Shut in, he is iron: the cut rings and does nothing, and the ring strikes back")
		"bunbuku/scald": check(count("gust","steam")==2,"...and the steam comes out on both sides")
		"okon/pounce": check(absf(b.velocity.x)>600.0 and b.strike.enabled,"She leaps at the ronin")
		"okon/foxfire":
			check(count("foxfire","fox")==(3 if later==0 else 5),"%d blue fires circle her" % count("foxfire","fox"))
			var fires: Array=dangers()
			check(await meanwhile(b,func() -> bool: return fires.any(func(d) -> bool: return is_instance_valid(d) and d.is_dangerous())),"...and leave her one by one")
		"okon/tails":
			var marks: Array=dangers().map(func(d) -> float: return d.position.x)
			marks.sort()
			var room_between: bool=true
			for k in range(1,marks.size()): if marks[k]-marks[k-1]<60.0 and marks[k]-marks[k-1]>1.0: room_between=false
			var fit: int=range(6+2*later).filter(func(k: int) -> bool:
				var x: float=b.position.x+b.facing*(64+k*b.tail_step)
				return x>=b.arena_left-40.0 and x<=b.arena_right+40.0).size()
			check(count("hand","tail")==fit and fit>=2 and room_between,"%d tails come up in a row, with room for a man between them" % count("hand","tail"))
		"okon/gate": check(not await meanwhile(b,func() -> bool: return b.strike.enabled) and b.vanished,"She steps through the gate and is gone")
		"okon/ambush": check(not b.vanished and absf(b.position.x-b.gate_to)<90.0 and absf(b.gate_to-p.position.x)>120.0,"She leaps out of the other gate, on his far side")
		"okon/rain": check(count("falling","foxfire")==b.rain_marks+b.phase,"Phase 2: the wedding of the foxes rains %d fires" % count("falling","foxfire"))
		"raitaro/drums":
			await frames(2)
			check(count("bolt","thunder")==1 and absf(dangers()[0].position.x-p.position.x)<30.0,"A bolt is marked where the ronin stands")
			check(await meanwhile(b,func() -> bool: return b.beaten==(b.beats if later==0 else b.beats_later),200),"...with every one of his %d beats" % b.beaten)
		"raitaro/dive": check(await meanwhile(b,func() -> bool: return b.grounded) and b.position.y>b.floor_y-30.0,"He comes down with his whole cloud, to where a blade reaches him")
		"raitaro/ground": check(count("current")==1+later and dangers().filter(func(d) -> bool: return d.kind=="current").all(func(d) -> bool: return d.dimensions.x>1000.0 and d.dimensions.y<=40.0),"The whole floor is charged, no higher than a jump")
		"raitaro/ball": check(count("rank","ball")==b.balls+later and dangers().filter(func(d) -> bool: return d.style=="ball").all(func(d) -> bool: return d.dimensions.y<=50.0),"%d balls of lightning run along the floor, each low enough to jump" % count("rank","ball"))
		"raitaro/ride":
			var from: float=b.position.x
			await meanwhile(b,func() -> bool: return absf(b.position.x-from)>330.0)
			var bolts: Array=dangers().filter(func(d) -> bool: return d.kind=="bolt").map(func(d) -> float: return d.position.x)
			bolts.sort()
			check(bolts.size()>=2 and bolts[1]-bolts[0]>b.bolt_width+30.0,"He rides across, and between two of his bolts there is room for one man")
		"omukade/burrow": check(not await meanwhile(b,func() -> bool: return b.strike.enabled) and b.vanished,"It goes into the earth")
		"omukade/burst": check(not b.vanished and b.strike.enabled and b.strike.shape.size.y>=140.0,"It breaks out of the ground, as high as a house")
		"omukade/race":
			var from: float=b.position.x
			await frames(24)
			check(absf(b.position.x-from)>180.0 or b.turned,"It races along the floor")
		"omukade/venom": check(count("lob","venom")==3+b.phase and dangers().all(func(d) -> bool: return d.kind!="lob" or float(d.spec.stays)>1.0),"Its venom stays where it falls")
		"omukade/rockfall": check(count("falling","rock")==b.rocks+2*b.phase,"Stones come loose")
		"omukade/coil":
			var loops: Array=dangers().filter(func(d) -> bool: return d.style=="coil")
			check(loops.size()==2 and loops.all(func(d) -> bool: return signf(d.motion.x)==signf(p.position.x-d.position.x) and d.dimensions.y<=60.0),"Two loops of its body close in on him from both sides")
		"umibozu/slam":
			check(await meanwhile(b,func() -> bool: return b.fallen) and absf(b.position.x+b.facing*b.hand.x-b.goal_x)<6.0,"His hand falls where it hung")
			await frames(12)
			check(absf(b.wrist.global_position.x-b.goal_x)<40.0 or b.blows>1,"...and lies there, for a blade to reach")
		"umibozu/sweep": check(await meanwhile(b,func() -> bool: return b.strike.enabled) and b.hand.x>150.0,"His arm sweeps the floor from far out")
		"umibozu/wave": check(count("wave","sea")==1+b.phase and dangers().all(func(d) -> bool: return d.dimensions.y>=80.0),"The sea stands up, higher than his head")
		"umibozu/sink": check(not await meanwhile(b,func() -> bool: return b.strike.enabled) and b.vanished,"He sinks into the black water")
		"umibozu/clap": check(count("rank","palm")==2 and not b.vanished,"Two palms rise on both sides, and he behind them")
		"umibozu/pull":
			await frames(4)
			check(signf(game.room.wind_at(p.position+Vector2(0,-20)))==signf(b.position.x-p.position.x),"The undertow drags the ronin toward him")
			check(await meanwhile(b,func() -> bool: return count("hand","sea")>=2),"...while hands come up out of it")
		"oroku/bite":
			await frames(9)
			check((b.position+b.head).distance_to(b.position+b.bite_to)<12.0,"Her head bites from across the room")
			b.on_parried(p)
			check(b.extra_recovery>=b.knot_seconds,"...and a parry ties a knot into her neck")
		"oroku/lash":
			check(await meanwhile(b,func() -> bool: return b.strike.enabled and b.head.y>-30.0),"Her neck lashes low")
			check(await meanwhile(b,func() -> bool: return b.strike.enabled and b.head.y<-90.0),"...and then high")
		"oroku/noose": check(count("blast")==1 and absf(dangers()[0].position.x-p.position.x)<4.0,"A noose lies around the ronin")
		"oroku/pins": check(count("needle","pin")==(3 if later==0 else 5) and dangers().all(func(d) -> bool: return d.spec.get("parryable",false)),"%d hairpins fly, and every one can be sent back" % count("needle","pin"))
		"oroku/night_head":
			check(await meanwhile(b,func() -> bool: return b.head.y<-150.0) and absf(b.velocity.x)<5.0,"Phase 2: her head flies alone, and the body stays where it is")
			check(await blows(b)==b.dives,"...and dives %d times" % b.dives)
		"iwao/fists": check(await blows(b)==3,"Three blows of his fists")
		"iwao/boulder": check(count("lob","boulder")==1+later,"He throws what the quarrymen threw at him")
		"iwao/leap": check(await meanwhile(b,func() -> bool: return count("shockwave","ice")==2),"He lands, and the ice cracks to both sides")
		"iwao/roar":
			await frames(4)
			check(signf(game.room.wind_at(p.position+Vector2(0,-20)))==signf(p.position.x-b.position.x) and count("falling","icicle")==b.icicles+2*b.phase,"His roar pushes the ronin away and shakes the icicles down")
		"iwao/wall_leap": check(await meanwhile(b,func() -> bool: return b.climb==2) and b.position.y<b.floor_y-120.0,"He hangs on the bars of the gate, and comes down from there")
		"mochizuki/mallet": check(await blows(b)==1+later,"The mallet falls %s" % ("once" if later==0 else "and comes back"))
		"mochizuki/whirl": check(absf(b.velocity.x)>300.0 or await meanwhile(b,func() -> bool: return absf(b.velocity.x)>300.0),"He whirls across the field")
		"mochizuki/mochi":
			var lumps: Array=dangers().filter(func(d) -> bool: return d.style=="mochi")
			check(lumps.size()==3+b.phase and lumps.all(func(d) -> bool: return float(d.spec.stays)>1.0),"%d lumps of dough fly, and stay where they fall" % lumps.size())
		"mochizuki/moonbeam": check(await meanwhile(b,func() -> bool: return b.beams==3) and count("bolt","moon")>=2,"The moonlight falls in columns, from the middle outward")
		"mochizuki/moon_leap": check(not await meanwhile(b,func() -> bool: return b.strike.enabled) and b.vanished,"He jumps out of the picture")
		"mochizuki/moon_fall": check(not b.vanished and await meanwhile(b,func() -> bool: return b.landed) and count("shockwave","crescent")==2,"He falls out of the moon, and two crescents run away from him")
		"gashadokuro/hands": check(count("hand","bone")==b.hands+2*b.phase,"%d hands come out of the graves" % count("hand","bone"))
		"gashadokuro/bite":
			check(await meanwhile(b,func() -> bool: return b.stuck) and absf(b.position.x+b.facing*b.skull.x-b.goal_x)<6.0,"Its skull drops on its mark and is stuck there")
			await frames(3)
			check(absf(b.jaw.global_position.x-b.goal_x)<12.0,"...where a blade can reach it")
		"gashadokuro/ribs": check(count("rank","ribs")==2 and dangers().filter(func(d) -> bool: return d.style=="ribs").all(func(d) -> bool: return d.dimensions.y>=140.0),"Two rows of ribs close, too high to jump")
		"gashadokuro/skulls": check(await meanwhile(b,func() -> bool: return b.fallen_skulls==b.skulls+2*b.phase),"It shakes %d skulls loose" % b.fallen_skulls)
		"gashadokuro/fall_apart": check(not await meanwhile(b,func() -> bool: return b.strike.enabled) and b.vanished,"It falls to pieces")
		"gashadokuro/gather": check(not b.vanished and await meanwhile(b,func() -> bool: return b.strike.enabled) and absf(b.position.x-p.position.x)<220.0,"The bones come together beside him")
		"nurarihyon/cane": check(absf(b.velocity.x)>600.0 and b.strike.enabled,"There is a blade in his cane")
		"nurarihyon/stroll": check(not await meanwhile(b,func() -> bool: return b.strike.enabled) and b.vanished,"He walks past, and is not there any more")
		"nurarihyon/tap": check(not b.vanished and signf(p.position.x-b.position.x)==p.facing and absf(p.position.x-b.position.x)<110.0,"He stands behind the ronin's back")
		"nurarihyon/parade":
			var rows: Array=dangers().filter(func(d) -> bool: return d.style=="parade")
			check(rows.size()==b.ranks+later and rows.all(func(d) -> bool: return d.dimensions.y<=50.0),"%d rows of the parade run through, each low enough to jump" % rows.size())
			check(rows.map(func(d) -> float: return signf(d.motion.x)).count(signf(rows[0].motion.x))==(rows.size() if later==0 else 2),"...%s" % ("all from one side" if later==0 else "from both sides"))
		"nurarihyon/lanterns": check(count("foxfire","lantern")==b.ring_lanterns*(1+int(b.phase>=2)),"%d lanterns hang around the place where he stood" % count("foxfire","lantern"))
		"nurarihyon/borrow":
			await frames(2)
			check(b.loans.size()==(1 if b.phase<2 else 2) and not dangers().is_empty(),"He borrows from "+" and ".join(b.loans))
		"nurarihyon/long_cut": check(b.strike.enabled and b.strike.shape.size.x>1200.0 and b.strike.shape.size.y<=40.0,"One cut across the whole square, low enough to jump")
		_: check(false,"%s / %s has no check of its own" % [identity,action])

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("forest_edge",Vector2(170,600))
	var only: PackedStringArray=OS.get_environment("BOT_ONLY").split(",",false)
	for pair in GUARDIANS:
		if only.is_empty() or only.has(pair[1]): await guardian(pair[0],pair[1])
	DirAccess.remove_absolute("user://qa-samurai-bosses.json")
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("BOSS LIFECYCLE: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)

func guardian(room_id: String,identity: String) -> void:
	progress.flags.erase(identity+"_defeated")
	progress.activate_checkpoint(room_id,Vector2(170,600))
	await game.load_room(room_id,Vector2(530,600))
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=1000
	await frames(3)
	var b=game.room.boss
	check(b.has_method("stagger_ratio") and b.profile.id==identity and b.state=="intro" and game.player.locked,identity+" intro begins and holds the ronin")
	if not b.pre_dialogue.is_empty():
		check(paused and game.ui.mode=="dialog" and game.ui.pages[0]==("LORD KUROGANE" if identity=="kurogane" else "YOUR OWN SHADOW"),identity+" speaks before the duel")
		game.resume()
		await frames(2)
	check(game.ui.boss_bar.visible and game.ui.boss_card.visible and game.ui.boss_card.display_name==b.profile.display_name and not b.profile.title.is_empty(),identity+" name card and bottom health bar appear")
	check(game.ui.boss_ticks.size()==b.phase_thresholds.size() and game.room.arena_gates.size()==2,identity+" bar marks each phase; both arena gates are shut")
	var clock: float=b.clock
	paused=true
	await frames(12)
	paused=false
	check(is_equal_approx(clock,b.clock),identity+" intro pauses")
	await frames(45)
	check(game.player.camera.position.x*signf(b.position.x-game.player.position.x)>150,identity+" intro pans the camera to the guardian")
	await frames(int(b.profile.intro_seconds*60))
	check(b.active and not game.player.locked and b.state in ["idle","telegraph"],identity+" fight starts once the intro ends")
	await frames(60)
	check(absf(game.player.camera.position.x)<4,identity+" camera returns to the ronin")
	# However high he jumps, the guardian stays in sight, and its health bar lies below the floor.
	for i in 40:
		game.player.position=Vector2(530,b.floor_y-190)
		game.player.velocity=Vector2.ZERO
		await physics_frame
	await process_frame
	var top: float=game.player.camera.get_screen_center_position().y-360.0
	check(b.floor_y-top<game.ui.boss_name.position.y-20 and game.player.position.y-top>120,identity+" stays in sight when the ronin is high above, with the bar below the floor")
	game.player.position=Vector2(530,b.floor_y-1)
	await frames(10)
	# Every attack of every phase.
	for phase_index in b.phase_thresholds.size()+1:
		if phase_index>0:
			neutral(b)
			b.state="recover"
			b.clock=0
			b.health.immune_left=0
			var target: int=int(floor(b.health.maximum*float(b.phase_thresholds[phase_index-1])))
			b.health.damage(maxi(1,b.health.current-target))
			check(await state_until(b,["phase_shift"],400),identity+" enters phase %d at its health threshold" % (phase_index+1))
			check(b.phase==phase_index and b.get_node("Hurtbox").collision_layer==0 and not b.strike.enabled,identity+" phase change is a safe pause")
			clock=b.clock
			paused=true
			await frames(12)
			paused=false
			check(is_equal_approx(clock,b.clock),identity+" phase change pauses cleanly")
			check(await state_until(b,["idle","telegraph"],200),identity+" resumes after the phase change")
			if identity=="tetsu_oni": check(b.enraged and b.tempo<1,"Phase 2: Tetsu-Oni enrages and quickens")
			if identity=="kurogane" and phase_index==1: check(b.flame,"Phase 2: Kurogane's katana catches fire")
			if identity=="kurogane" and phase_index==2: check(b.akuma and b.get_node("Hurtbox/CollisionShape2D").shape.size.y>=90,"Phase 3: the akuma form is larger")
		var unique: Array=[]
		for action in b.attacks():
			if not unique.has(action): unique.append(action)
		check(unique.size()>=3,identity+" phase %d has at least three attacks" % (phase_index+1))
		for action in unique:
			await exercise(b,identity,action)
	await corners(b,identity)
	if identity=="yukiko":
		neutral(b)
		b.state="recover"
		b.clock=0
		b.armored=true
		var hp: int=b.health.current
		for i in 3:
			b.health.immune_left=0
			hit(b,1,Vector2(1,0))
		check(b.health.current>=hp-1 and b.armored,"Her ice armour turns most of an ordinary cut")
		hp=b.health.current
		b.health.immune_left=0
		hit(b,3,Vector2(1,0),true)
		check(not b.armored and b.health.current==hp-3,"The Iaido Strike shatters the ice armour for full damage")
		hp=b.health.current
		b.health.immune_left=0
		hit(b,1,Vector2(1,0))
		check(b.health.current==hp-1,"Without armour every cut lands in full")
	# The stagger meter.
	neutral(b)
	b.state="idle"
	b.clock=0
	b.add_stagger(b.stagger_max*.5)
	await frames(2)
	check(is_equal_approx(game.ui.boss_stagger.value,.5) or game.ui.boss_stagger.value>.45,identity+" stagger meter fills on screen")
	b.add_stagger(b.stagger_max)
	check(b.state=="staggered" and not b.strike.enabled,identity+" a full stagger meter opens a free-hit window")
	await frames(2)
	var full: float=game.ui.boss_stagger.value
	await frames(int(b.stagger_time*30.0))
	check(full>.9 and b.state=="staggered" and absf(game.ui.boss_stagger.value-full*.5)<.06,identity+" stagger bar shows the open window, and runs down with it")
	check(await state_until(b,["idle","telegraph"],int(b.stagger_time*30.0)+30),identity+" recovers from the stagger")
	await frames(2)
	check(game.ui.boss_stagger.value<.02,identity+" stagger bar is empty afterwards")
	# Death of the ronin: the encounter aborts, and a retry rebuilds it.
	game.room.spawn_boss_hazard({"kind":"spikes","at":Vector2(900,640),"warning":0.0,"duration":8.0,"size":Vector2(70,50),"source":b})
	await frames(2)
	game.player.health.immune_left=0
	game.player.health.damage(game.player.health.maximum)
	check(b.state=="aborted" and not b.strike.enabled,identity+" aborts at once when the ronin falls")
	check(get_nodes_in_group("boss_dangers").all(func(d) -> bool: return d.cancelled or d.is_queued_for_deletion()),identity+" death cleanup removes lingering attacks")
	await frames(70)
	check(paused and game.ui.mode=="death",identity+" the death screen waits for the player")
	game._on_command("retry")
	await frames(60)
	b=game.room.boss
	check(is_instance_valid(b) and b.health.current==b.health.maximum and b.phase==0 and b.state=="dormant",identity+" retry rebuilds the guardian from the start")
	check(game.player.health.current==game.player.health.maximum and game.player.position.x<470 and game.room.darkness==null,identity+" retry starts at the shrine with full health")
	check(get_nodes_in_group("shadow_clones").is_empty() and get_nodes_in_group("ice_pillars").is_empty() and get_nodes_in_group("bride_lanterns").is_empty(),identity+" retry leaves no clones, pillars or lanterns behind")
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=1000
	await frames(4)
	check(not paused,identity+" pre-fight words are not repeated on a retry")
	await frames(int(b.profile.intro_seconds*60)+20)
	# Victory.
	game.room.spawn_boss_hazard({"kind":"kunai","at":Vector2(900,600),"warning":0.0,"duration":3.0,"size":Vector2(18,8),"velocity":Vector2(100,0),"source":b})
	b.health.immune_left=0
	b.health.damage(b.health.current)
	check(progress.flags.has(identity+"_defeated"),identity+" victory is saved")
	check(not b.strike.enabled and b.get_node("Hurtbox").collision_layer==0 and game.room.arena_gates.is_empty(),identity+" victory disables damage and opens the gates")
	await frames(4)
	check(get_nodes_in_group("boss_dangers").is_empty(),identity+" victory clears its attacks")
	if identity=="kurogane": check(game.room.collapsible.all(func(f) -> bool: return f.is_solid()),"The summit floor is whole again")
	await frames(int(b.defeat_seconds()*60)+5)
	check(b.state=="defeated",identity+" death animation reaches its end")
	var skill: String=progress.SKILL_FROM_BOSS.get(identity,"")
	var reward: String=progress.REWARD_FROM_BOSS.get(identity,"")
	if not reward.is_empty():
		var banner: String="SEAL OF ENDURANCE" if reward=="seal" else "SPIRIT VESSEL"
		check(game.ui.banner.text.contains(banner) and not paused,identity+" reward: "+banner+", announced without pausing play")
		check(game.player.health.maximum==progress.max_health() and is_equal_approx(game.player.max_ki,progress.max_ki()),identity+" reward raises the ronin's maximum at once")
	elif not skill.is_empty():
		check(progress.has_skill(skill) and game.ui.skill_card.visible and game.ui.skill_card.skill==skill and not paused,identity+" reward: the "+skill+" skill, shown on its card without pausing play")
	elif b.has_method("landing"):
		var art: String=RoninArts.of_boss(identity)
		check(RoninArts.known(progress).has(art) and game.ui.skill_card.visible and game.ui.skill_card.skill==art and not paused,identity+" reward: the secret art "+RoninArts.title(art)+", shown on its card without pausing play")
	elif identity=="kage":
		await frames(40)
		check(paused and game.ui.mode=="dialog" and game.ui.pages[0]=="YOUR OWN SHADOW","The shadow bows, and says one last thing")
		game._on_command("resume")
		await frames(3)
		check(not paused and game.ui.banner.text.begins_with("DAWN RONIN") and progress.skin_unlocked("ronin_dawn") and progress.current_skin()=="ronin","kage reward: a new look, announced and not forced upon him")
	else:
		await frames(40)
		check(paused and game.ui.mode=="cutscene" and game.ui.cutscene_stage.panels.size()==4,"Kurogane's defeat plays the ending cutscene")
		for i in 12:
			if game.ui.mode!="cutscene": break
			game.ui.advance_cutscene()
			await process_frame
		check(not paused and game.ui.mode=="none","The cutscene ends and the road to the dawn opens")
	progress._atomic_write("user://qa-samurai-bosses.json",progress.payload())
	check(progress.load_game("user://qa-samurai-bosses.json"),identity+" victory loads from a real save file")
	await game.load_room(room_id,Vector2(170,600))
	check(not is_instance_valid(game.room.boss) and game.room.arena_gates.is_empty(),identity+" stays defeated after reloading")
