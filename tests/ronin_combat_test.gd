extends SceneTree
## Step 2 combat fixtures: the three-cut combo (separate hitboxes, lunge, 0.4 s reset), the
## freeze of a hit and Spirit, the Iaido Strike (hold/release, Spirit cost, guard break), the 0.15 s parry (deflect,
## both stand still, sparks, stun), hurt and death, dash i-frames and the Wind Blade.
const HIT:=0
const BLOCKED:=1
const PARRIED:=2
const IGNORED:=3
var game
var progress
var p
var hit_data
var errors: int=0
var count: int=0
var ki_short: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	count+=1
	if value: print("RONIN COMBAT PASS: ",message)
	else: errors+=1; push_error("RONIN COMBAT FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String,hold: int=2) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)

func release_all() -> void:
	for action in ["move_left","move_right","jump","attack","heavy","parry","dash","skill","interact"]: Input.action_release(action)

func until(condition: Callable,limit: int=180) -> bool:
	for i in limit:
		if condition.call(): return true
		await physics_frame
	return condition.call()

func settle_at(x: float) -> void:
	release_all()
	p.reset_at(Vector2(x,600))
	p.facing=1
	await frames(12)
	p.dash_cooldown_left=0
	p.parry_cooldown_left=0

func spawn(kind: String,x: float,thinking: bool=false) -> Node:
	var actor=game.room.spawn_enemy(kind,Vector2(x,640))
	actor.facing=-1 if x>p.position.x else 1
	if not thinking: actor.set_physics_process(false)
	return actor

func attacker() -> Node2D:
	# A stand-in for an enemy weapon, so parry results can be read exactly.
	var script:=GDScript.new()
	script.source_code="extends Node2D\nvar parried: int=0\nfunc on_parried(_by: Node) -> void:\n\tparried+=1\n"
	script.reload()
	var node:=Node2D.new()
	node.set_script(script)
	game.room.add_child(node)
	node.position=p.position+Vector2(60,0)
	return node

func strike(from: Node,direction: Vector2) -> int:
	return p.hurtbox.take_hit(hit_data.make(1,direction,from,true))

func clear_enemies() -> void:
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	await frames(2)

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	hit_data=load("res://scripts/components/hit_data.gd")
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(300,600))
	await clear_enemies()
	p=game.player
	p.ki_short.connect(func() -> void: ki_short+=1)
	await settle_at(300)
	check(p.katana.has_method("activate") and p.katana.target_mask==16 and p.hurtbox.has_method("take_hit"),"The ronin uses the shared Hitbox and Hurtbox components")

	# One cut: its hitbox is live only in the active window.
	p.health.immune_left=1000
	Input.action_press("attack")
	var active_frames: Array[int]=[]
	var first_anim: StringName=&""
	for i in 24:
		await physics_frame
		if i==2: Input.action_release("attack")
		if p.cutting() and first_anim==&"": first_anim=p.visual.logical
		if p.katana.active: active_frames.append(i)
	check(first_anim==&"attack_1","A press starts the first cut with its own animation")
	check(not active_frames.is_empty() and active_frames[0]>=3 and active_frames.size()<=7,"The hitbox opens after the wind-up and only for the active window (frames %s)" % str(active_frames))
	check(not p.katana.active and not p.cutting(),"The cut ends and the hitbox closes")

	# Three-cut combo: separate hitboxes, a lunge each, chained by pressing again.
	await settle_at(300)
	p.health.immune_left=1000
	var start_x: float=p.position.x
	var anims: Array[StringName]=[]
	var sizes: Dictionary={}
	for i in 80:
		if i in [0,8,18]: Input.action_press("attack")
		if i in [2,10,20]: Input.action_release("attack")
		await physics_frame
		if p.cutting():
			if anims.is_empty() or anims[-1]!=p.visual.logical: anims.append(p.visual.logical)
			if p.katana.active: sizes[p.visual.logical]=p.katana.shape.size
	check(anims==[&"attack_1",&"attack_2",&"attack_3"],"Pressing again during a cut chains the 3-hit combo %s" % str(anims))
	check(sizes.size()==3 and sizes[&"attack_1"]!=sizes[&"attack_2"] and sizes[&"attack_2"]!=sizes[&"attack_3"],"Each cut has its own hitbox %s" % str(sizes))
	check(p.position.x-start_x>30,"Each cut lunges slightly forward (%.0f px over the combo)" % (p.position.x-start_x))

	# The combo resets 0.4 s after a cut ends.
	await settle_at(300)
	await tap("attack")
	await until(func() -> bool: return not p.cutting(),40)
	await frames(8)
	await tap("attack")
	check(p.visual.logical==&"attack_2","A press within 0.4 s of a cut continues the combo")
	await until(func() -> bool: return not p.cutting(),40)
	await frames(30)
	await tap("attack")
	check(p.visual.logical==&"attack_1","After 0.4 s the combo starts again from the first cut")
	await frames(30)

	# A landed cut: damage, knockback, Spirit, a short freeze and sparks.
	await settle_at(300)
	var dummy=spawn("bandit",352)
	var hp: int=dummy.health.current
	Input.action_press("attack")
	var stopped:=false
	for i in 14:
		await physics_frame
		if i==2: Input.action_release("attack")
		if p.hit_freeze.holding and dummy.get_node("HitFreeze").holding and Engine.time_scale==1.0: stopped=true
	check(dummy.health.current==hp-1,"The first cut damages an enemy through its hurtbox")
	check(is_equal_approx(p.ki,p.ki_per_hit),"A landed cut fills Spirit (%.0f)" % p.ki)
	check(stopped,"A landed cut holds both for a moment, and only them")
	check(dummy.velocity.x>50,"The cut knocks the enemy back")
	await frames(8)
	check(not p.hit_freeze.holding and not dummy.get_node("HitFreeze").holding,"Then both move again")
	dummy.queue_free()
	await frames(20)

	# Iaido Strike: needs Spirit, charges while held, releases a fast forward cut.
	await settle_at(300)
	p.ki=0
	await tap("heavy")
	await frames(2)
	check(p.fsm.state_name!="HeavyAttack" and ki_short>0,"Without Spirit the Iaido Strike does not start and the Spirit bar flashes")
	p.add_ki(100)
	Input.action_press("heavy")
	await frames(10)
	var heavy=p.fsm.get_state("HeavyAttack")
	check(p.fsm.state_name=="HeavyAttack" and heavy.phase=="charge" and p.visual.animation==&"heavy_charge" and absf(p.velocity.x)<5,"Holding the heavy button charges in a still stance")
	await frames(40)
	check(p.effects.charge_ratio>=1.0,"A long hold reaches full charge")
	start_x=p.position.x
	Input.action_release("heavy")
	await frames(3)
	check(heavy.phase=="release" and is_equal_approx(p.ki,100-p.heavy_ki_cost),"Releasing spends Spirit and draws the blade")
	await frames(8)
	check(p.position.x-start_x>60,"The Iaido Strike carries the ronin forward (%.0f px)" % (p.position.x-start_x))
	await until(func() -> bool: return p.fsm.state_name!="HeavyAttack",60)

	# Guard break: a raised umbrella blocks the katana but not the Iaido Strike.
	await settle_at(300)
	var guard=spawn("monk",352)
	await frames(2)
	# Extra health keeps the guard standing so the stun after the break can be read.
	guard.health.configure(10)
	hp=guard.health.current
	check(guard.guarding(),"The iron monk holds his staff as a guard")
	await tap("attack")
	await frames(12)
	check(guard.health.current==hp,"A normal cut is blocked by the raised guard")
	await until(func() -> bool: return p.fsm.state_name=="Idle",40)
	p.add_ki(100)
	Input.action_press("heavy")
	await frames(16)
	Input.action_release("heavy")
	await frames(14)
	check(guard.health.current<=hp-p.fsm.get_state("HeavyAttack").cut.damage,"The Iaido Strike breaks the guard and deals heavy damage")
	check(guard.state=="stunned","A broken guard leaves the enemy stunned")
	guard.queue_free()
	await until(func() -> bool: return p.fsm.state_name!="HeavyAttack",60)
	await frames(10)

	# Parry: a short window, from the front only.
	await settle_at(300)
	var foe=attacker()
	p.ki=0
	hp=p.health.current
	await tap("parry")
	check(p.fsm.state_name=="Parry" and p.visual.animation==&"parry","The parry button raises the blade")
	var result: int=strike(foe,Vector2(-1,0))
	check(result==PARRIED and p.health.current==hp,"A blow inside the parry window is deflected without damage")
	check(foe.parried==1,"The attacker is told it was parried (and stuns)")
	check(is_equal_approx(p.ki,p.ki_per_parry),"A parry fills Spirit")
	check(p.hit_freeze.holding and p.hit_freeze.left>.15,"A parry holds him still for a long moment")
	check(not p.effects.sparks.is_empty(),"A parry throws sparks")
	strike(foe,Vector2(-1,0))
	check(is_equal_approx(p.ki,p.ki_per_parry),"The same attacker is only rewarded once per parry")
	await until(func() -> bool: return p.fsm.state_name!="Parry",60)
	await frames(20)
	await settle_at(300)
	hp=p.health.current
	await tap("parry")
	result=strike(foe,Vector2(1,0))
	check(result==HIT and p.health.current==hp-1,"A blow from behind is not parried")
	await settle_at(300)
	hp=p.health.current
	await tap("parry")
	await frames(10)
	result=strike(foe,Vector2(-1,0))
	check(result==HIT and p.health.current==hp-1,"A parry raised too early (outside the 0.15 s window) fails")
	await settle_at(300)
	await tap("parry")
	await until(func() -> bool: return p.fsm.state_name!="Parry",60)
	await tap("parry")
	check(p.fsm.state_name!="Parry" and p.parry_cooldown_left>0,"A missed parry has a short cooldown")
	await until(func() -> bool: return p.parry_cooldown_left<=0,40)
	await tap("parry")
	check(p.fsm.state_name=="Parry","The parry is ready again after the cooldown")
	foe.queue_free()
	await frames(30)

	# A real enemy attack, parried with real input, stuns the enemy.
	await settle_at(300)
	p.ki=0
	var skitter=spawn("bandit",440,true)
	hp=p.health.current
	# Raise the parry in the last instant of the bandit's wind-up, as a player would.
	var timed: bool=await until(func() -> bool: return skitter.state=="windup" and skitter.clock>skitter.profile.warning_seconds-.08,300)
	Input.action_press("parry")
	var stunned: bool=await until(func() -> bool: return skitter.state=="stunned",16)
	Input.action_release("parry")
	check(timed and stunned and p.health.current==hp,"Parrying a real bandit's lunge stuns him and the ronin takes no damage")
	check(is_equal_approx(p.ki,p.ki_per_parry),"The real parry fills Spirit")
	await frames(4)
	await tap("attack")
	var countered: bool=await until(func() -> bool: return skitter.health.current<skitter.health.maximum,40)
	check(countered,"The stunned enemy is open to a riposte cut")
	skitter.queue_free()
	await frames(30)

	# Dash invulnerability.
	await settle_at(300)
	foe=attacker()
	hp=p.health.current
	await tap("dash")
	result=strike(foe,Vector2(-1,0))
	check(result==IGNORED and p.health.current==hp,"Blows pass through the ronin during a dash")
	foe.queue_free()
	await frames(30)

	# Hurt and its invulnerability flicker.
	await settle_at(300)
	p.health.damage(1,Vector2(-1,0))
	await frames(1)
	check(p.fsm.state_name=="Hurt" and p.velocity.x<0 and p.visual.animation==&"hurt","A hit knocks the ronin back in the Hurt state")
	var flickered:=false
	for i in 60:
		await process_frame
		if p.visual.modulate.a<1: flickered=true
	check(flickered and p.health.immune_left>0,"Invulnerability after a hit is shown by a flicker")
	await until(func() -> bool: return p.fsm.state_name!="Hurt",40)
	check(p.fsm.state_name in ["Idle","Run","Fall"],"The ronin recovers from Hurt")

	# Wind Blade: learned from the third guardian, costs Spirit, flies forward and breaks on walls.
	await settle_at(300)
	p.add_ki(100)
	await tap("skill")
	await frames(1)
	check(p.fsm.state_name!="WindBlade" and get_nodes_in_group("player_projectiles").is_empty(),"Without the skill nothing is thrown")
	progress.unlock_skill("spirit_slash")
	var target=spawn("bandit",560)
	hp=target.health.current
	await tap("skill")
	# The crescent leaves the blade 0.05 s into the swing.
	await frames(4)
	check(p.fsm.state_name=="WindBlade" and get_nodes_in_group("player_projectiles").size()==1 and is_equal_approx(p.ki,100.0-p.ki_costs().spirit_slash),"The Wind Blade spends Spirit and sends off a wave")
	await frames(24)
	check(target.health.current<hp,"The crescent strikes an enemy at range")
	target.queue_free()
	await frames(30)
	var wall=game.room._wall(Rect2(420,400,24,240))
	await settle_at(300)
	p.add_ki(100)
	await tap("skill")
	await frames(3)
	var shots: Array=get_nodes_in_group("player_projectiles")
	# A freed node compares equal to null, so whether a shot existed is noted before it breaks.
	var launched: bool=not shots.is_empty()
	var shot=shots[-1] if launched else null
	var broke_at: float=-1.0
	for i in 20:
		if launched and is_instance_valid(shot) and shot.fading>=0 and broke_at<0: broke_at=shot.position.x
		await physics_frame
	check(launched and not is_instance_valid(shot) and broke_at>380 and broke_at<420,"The crescent breaks on a wall (at x=%.0f)" % broke_at)
	wall.queue_free()
	await frames(10)

	# Death.
	await settle_at(300)
	p.health.damage(p.health.current,Vector2(-1,0))
	await frames(2)
	check(p.fsm.state_name=="Dead" and p.visual.animation==&"death" and p.locked,"Losing the last health plays the death animation in the Dead state")

	print("RONIN COMBAT: ",count," checks, ",errors," failures")
	progress.in_adventure=false
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	quit(0 if errors==0 else 1)
