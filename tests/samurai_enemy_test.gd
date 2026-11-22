extends SceneTree
## The ten enemies of the ronin's road: one behaviour fixture each (telegraph before every
## strike, guards, the stone sleeper, the fading ghost, super armour, the shockwave, arrows that
## fly back when parried), then a normal-input duel against each at ordinary health.
var game
var progress
var p
var hit_data
var errors: int=0
var checks: int=0
func _initialize() -> void: run.call_deferred()
func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("SAMURAI ENEMY PASS: ",message)
	else: errors+=1; push_error("SAMURAI ENEMY FAIL: "+message)
func frames(n: int) -> void:
	for i in n: await physics_frame
func release() -> void:
	for key in ["move_left","move_right","jump","attack","heavy","parry","dash","skill"]: Input.action_release(key)
func clear() -> void:
	game.room.clear_boss_dangers()
	for actor in get_nodes_in_group("enemies"): actor.queue_free()
	await frames(3)
func fixture(kind: String,x: float=1500,y: float=640) -> Node:
	release()
	await clear()
	p.reset_at(Vector2(1250,600))
	p.health.immune_left=1000
	p.facing=1
	await frames(4)
	var actor=game.room.spawn_enemy(kind,Vector2(x,y))
	return actor
func until(condition: Callable,limit: int=420) -> bool:
	for i in limit:
		if condition.call(): return true
		await physics_frame
	return condition.call()
func strike(target: Node,direction: Vector2,heavy: bool=false) -> int:
	var hit=hit_data.make(1,direction,p,false)
	hit.guard_break=heavy
	hit.knockback=120.0
	target.health.immune_left=0
	return target.get_node("Hurtbox").take_hit(hit)

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	hit_data=load("res://scripts/components/hit_data.gd")
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(1250,600))
	p=game.player

	# Every enemy shares the lifecycle: wind-up before the strike, strike only while attacking.
	var e=await fixture("bandit")
	check(await until(func() -> bool: return e.state=="approach"),"A bandit notices the ronin and closes in")
	check(await until(func() -> bool: return e.state=="windup") and not e.strike.enabled,"The bandit raises his blade before the lunge, harmless while he does")
	var lunged: bool=await until(func() -> bool: return e.state=="attack")
	await frames(1)
	check(lunged and e.strike.enabled,"Then the lunge carries a live strike")
	check(await until(func() -> bool: return e.state=="recover") and not e.strike.enabled,"After the lunge he recovers, open to a counter")

	e=await fixture("archer",1650)
	check(await until(func() -> bool: return e.state=="windup"),"An archer draws before loosing")
	var aim: Vector2=e.aim
	check(await until(func() -> bool: return not get_nodes_in_group("projectiles").is_empty()),"Then an arrow flies")
	var arrow=get_nodes_in_group("projectiles")[0] if not get_nodes_in_group("projectiles").is_empty() else null
	check(arrow!=null and arrow.style=="arrow" and signf(arrow.motion.x)==signf(aim.x-e.position.x),"The arrow flies toward where the archer aimed")
	if arrow!=null:
		var hp: int=e.health.current
		arrow.on_parried(p)
		check(arrow.deflected and signf(arrow.motion.x)==signf(e.position.x-arrow.position.x),"A parried arrow turns back toward its archer")
		check(await until(func() -> bool: return e.health.current<hp,120),"The returned arrow wounds the archer")
	e=await fixture("archer",1320)
	check(await until(func() -> bool: return e.state=="retreat",60),"An archer hops away from a blade at close range")

	e=await fixture("ice_archer",1650)
	await until(func() -> bool: return e.state=="attack",400)
	await frames(20)
	var ice: Array=get_nodes_in_group("projectiles").filter(func(s: Node) -> bool: return s.style=="ice_arrow")
	check(ice.size()==2,"An ice archer looses a volley of two ice arrows")

	e=await fixture("monk",1340)
	await frames(2)
	e.facing=-1
	check(e.guarding() and strike(e,Vector2(1,0))==1 and e.health.current==e.health.maximum,"A monk's staff blocks a cut from the front")
	check(strike(e,Vector2(-1,0))==0,"A cut from behind lands")
	await frames(12)
	e.change("rest")
	e.facing=-1
	check(strike(e,Vector2(1,0),true)==0 and e.state=="stunned","An Iaido Strike breaks the monk's guard and staggers him")

	e=await fixture("komainu",1600)
	await frames(2)
	check(e.state=="dormant" and strike(e,Vector2(1,0))!=0 and e.health.current==e.health.maximum,"A dormant komainu is stone: cuts do nothing")
	check(e.state=="waking","Striking it wakes it")
	check(await until(func() -> bool: return e.state=="windup",160),"An awake komainu crouches before it pounces")
	check(await until(func() -> bool: return e.state=="attack" and not e.is_on_floor(),60),"Then it leaps")

	e=await fixture("yurei",1560,560)
	check(e.collision_mask==0,"A yurei drifts through walls and floors")
	# Start the ghost at the edge of its faded phase so the check is quick and repeatable.
	e.fade_clock=2.42
	var faded: bool=await until(func() -> bool: return e.fade<.5,90)
	check(faded and strike(e,Vector2(1,0))==3,"While faded, a yurei cannot be cut")
	var wailed: bool=await until(func() -> bool: return e.state=="windup",500)
	if not wailed: print("DEBUG yurei state=",e.state," fade=",e.fade," clock=",e.clock," pos=",e.position," seen=",e.sees_player()," cam=",e.visible_in_camera())
	check(wailed,"A visible yurei wails before its dive")

	e=await fixture("villager",1330)
	check(await until(func() -> bool: return e.state=="windup",300),"A possessed villager raises his arms before lunging")

	e=await fixture("wolf",1650)
	check(await until(func() -> bool: return e.state=="approach",120),"A frost wolf runs at the ronin")
	check(await until(func() -> bool: return e.state=="windup",200),"It crouches before the bite")
	check(await until(func() -> bool: return e.state=="attack" and not e.is_on_floor(),40),"Then leaps")

	e=await fixture("elite",1330)
	await frames(2)
	e.facing=-1
	check(e.guarding() and strike(e,Vector2(1,0))==1,"An elite samurai blocks a careless cut")
	var slashes: int=0
	var last: String=""
	for i in 260:
		if e.state=="attack" and last!="attack": slashes+=1
		last=e.state
		if slashes>=2 and e.state=="recover": break
		await physics_frame
	check(slashes>=2,"An elite samurai strikes in a two-cut combination")
	e=await fixture("elite",1520)
	check(await until(func() -> bool: return e.state=="thrust_windup",300),"From range he readies a thrust")
	var thrust: bool=await until(func() -> bool: return e.state=="thrust",60)
	await frames(1)
	check(thrust and e.strike.enabled,"Then dashes in with it")

	e=await fixture("oni_guard",1360)
	await frames(2)
	var hp_before: int=e.health.current
	check(strike(e,Vector2(1,0))==0 and e.health.current==hp_before-1 and e.state!="hurt","An oni guard takes a cut without flinching")
	check(strike(e,Vector2(1,0),true)==0 and e.state=="stunned","Only the Iaido Strike staggers him")
	e=await fixture("oni_guard",1560)
	check(await until(func() -> bool: return e.state=="slam_windup",400),"From range the oni guard raises his club for a slam")
	check(await until(func() -> bool: return not get_nodes_in_group("enemy_dangers").is_empty(),90),"The slam sends a shockwave along the floor")
	var wave=get_nodes_in_group("enemy_dangers")[0] if not get_nodes_in_group("enemy_dangers").is_empty() else null
	if wave!=null:
		var x0: float=wave.position.x
		await frames(30)
		check(not is_instance_valid(wave) or wave.position.x<x0-20,"The shockwave runs toward the ronin")
		check(wave==null or not is_instance_valid(wave) or not wave.spec.get("parryable",false),"A shockwave cannot be parried, only jumped")

	e=await fixture("dummy",1400)
	strike(e,Vector2(1,0))
	var hurt: int=e.health.current
	await frames(10)
	check(hurt<e.health.maximum and e.state=="rest" and not e.strike.enabled,"A straw target takes cuts and never strikes back")
	await frames(170)
	check(e.health.current==e.health.maximum,"And mends itself after a short rest")

	# Normal-input duels: ordinary health, no overrides once the duel starts.
	for kind in ["bandit","archer","monk","komainu","yurei","villager","wolf","ice_archer","elite","oni_guard"]:
		check(await duel(kind),"Normal-input victory against the "+kind)
	release()
	progress.in_adventure=false
	game.show_title();game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("SAMURAI ENEMIES: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)

func duel(kind: String) -> bool:
	release()
	await clear()
	p.reset_at(Vector2(1250,600))
	p.ki=0
	await frames(6)
	var e=game.room.spawn_enemy(kind,Vector2(1600,560 if kind=="yurei" else 640))
	p.health.immune_left=0
	var heavy_hold: int=0
	var jump_hold: int=0
	for tick in 2600:
		if not is_instance_valid(e) or e.health.dead:
			release()
			print("SAMURAI DUEL VICTORY: ",kind," HP ",p.health.current," frames ",tick)
			return not p.health.dead
		if p.health.dead: break
		var dx: float=e.position.x-p.position.x
		var adx: float=absf(dx)
		Input.action_release("move_left");Input.action_release("move_right")
		var toward: String="move_right" if dx>0 else "move_left"
		var away: String="move_left" if dx>0 else "move_right"
		var open: bool=e.state in ["recover","stunned","hurt","combo_pause"] or (e.state in ["rest","approach","guard"] and kind not in ["yurei"])
		if adx>62: Input.action_press(toward)
		elif adx<26: Input.action_press(away)
		elif dx!=0: p.facing=1 if dx>0 else -1
		# Parry what can be parried, at the end of its wind-up.
		var warn: float=e.profile.warning_seconds if e.state=="windup" else (.6 if e.state=="thrust_windup" else 99.0)
		var parry_now: bool=e.clock>warn-.08 and e.state in ["windup","thrust_windup"] and kind not in ["archer","ice_archer"]
		for shot in get_nodes_in_group("projectiles"):
			if not shot.deflected and absf(shot.position.x-p.position.x)<70 and signf(shot.motion.x)==signf(p.position.x-shot.position.x): parry_now=true
		if parry_now: Input.action_press("parry")
		else: Input.action_release("parry")
		# Jump a shockwave running along the floor.
		for wave in get_nodes_in_group("enemy_dangers"):
			if wave.is_dangerous() and absf(wave.position.x-p.position.x)<90 and p.is_on_floor(): jump_hold=24
		if jump_hold>0:
			jump_hold-=1
			Input.action_press("jump")
		else: Input.action_release("jump")
		# The Iaido Strike for guards and armour, ordinary cuts otherwise.
		var guarded: bool=e.has_method("guarding") and e.guarding()
		if heavy_hold>0:
			heavy_hold-=1
			if heavy_hold==0: Input.action_release("heavy")
		elif (guarded or kind=="oni_guard") and p.ki>=p.heavy_ki_cost and adx<120 and p.is_on_floor() and not parry_now:
			Input.action_press("heavy")
			heavy_hold=16
		elif open and adx<84 and tick%12==0: Input.action_press("attack")
		elif tick%12==2: Input.action_release("attack")
		await physics_frame
	release()
	print("SAMURAI DUEL FAILURE: ",kind," enemy HP ",e.health.current if is_instance_valid(e) else 0," player HP ",p.health.current)
	return false
