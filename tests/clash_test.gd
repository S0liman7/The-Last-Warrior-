extends "res://tests/combat_case.gd"
## Crossed blades: his cut and an enemy's swing meet at the same moment, and both bounce off unhurt.
## And arrows: his blade cuts them out of the air.
var clashes: int=0

func checks() -> void:
	label="CLASH"
	p.clashed.connect(func(_at: Vector2) -> void: clashes+=1)
	await crossed()
	await parry_is_better()
	await not_everything()
	await the_club()
	await arrows()
	await thrown_blades()
	await guardian()

## Stands him at 300, open to any blow, and counts from nothing.
func ready_to_fight(x: float=300.0) -> void:
	await stand(x)
	p.health.immune_left=0
	p.ki=0
	clashes=0

## An enemy whose blow comes `ticks` frames from now.
func striker(kind: String,x: float,ticks: int) -> Node:
	var foe=spawn(kind,x,true)
	foe.health.configure(20)
	await frames(6)
	foe.facing=-1 if x>p.position.x else 1
	foe.change("windup")
	foe.clock=foe.profile.warning_seconds-ticks/60.0
	return foe

func crossed() -> void:
	await ready_to_fight()
	var foe=await striker("bandit",400,5)
	press("attack")
	await until(func() -> bool: return clashes>0,16)
	release("attack")
	var his: float=p.position.x
	var its: float=foe.position.x
	var spark: bool=not p.effects.sparks.is_empty()
	var held: int=0
	while Engine.time_scale<1.0 and held<30:
		held+=1
		await process_frame
	check(clashes==1 and p.health.current==p.health.maximum and foe.health.current==20,"Two blades at the same moment: they meet once and nobody is hurt")
	check(spark and held>=5 and held<=7,"...with sparks, and the world stops for a tenth of a second (%d frames)" % held)
	check(is_equal_approx(p.ki,p.feel.ki_per_clash),"...he gains a little Spirit (%d)" % int(p.ki))
	check(p.invulnerable_left>.2 and p.hurtbox.receive_hit(1,Vector2.LEFT)==false,"...and has a moment of safety (%.2f s)" % p.invulnerable_left)
	await frames(12)
	check(p.position.x<his-12 and foe.position.x>its+12,"Both are thrown back (he %.0f px, the bandit %.0f)" % [his-p.position.x,foe.position.x-its])
	check(await until(func() -> bool: return foe.state in ["approach","windup"],30),"Then the bandit comes straight on again")
	check((p.cutting() or p.fsm.state_name in ["Idle","Run"]) and p.katana.active==false,"...and he is free to act")
	await clear_enemies()

func parry_is_better() -> void:
	await ready_to_fight()
	var foe=await striker("bandit",372,6)
	await tap("parry")
	await until(func() -> bool: return foe.state=="stunned",20)
	check(foe.state=="stunned" and p.ki>=p.feel.ki_per_clash*3.0 and foe.stun_left>foe.clash_time*3.0,"A perfect parry stays the better reward: %d Spirit against %d, and the enemy reels for %.1f s against %.1f" % [int(p.ki),int(p.feel.ki_per_clash),foe.stun_left,foe.clash_time])
	await clear_enemies()

func not_everything() -> void:
	# From behind there is no blade in the way.
	await ready_to_fight()
	var foe=await striker("bandit",240,5)
	press("attack")
	await until(func() -> bool: return p.health.current<p.health.maximum,20)
	release("attack")
	check(clashes==0 and p.health.current==p.health.maximum-1,"A blow from behind still lands while he cuts forward")
	await clear_enemies()
	# A bite is not a blade.
	await ready_to_fight()
	var wolf=await striker("wolf",410,4)
	check(not wolf.swings_blade(),"A wolf's bite cannot be crossed")
	await clear_enemies()
	# The one blow that must be parried.
	await ready_to_fight()
	foe=await striker("bandit",400,5)
	foe.strike.pierce=true
	await tap("attack")
	await frames(14)
	check(clashes==0,"Nor can a blow that has to be parried")
	await clear_enemies()

func the_club() -> void:
	await ready_to_fight()
	var oni=await striker("oni_guard",420,2)
	var from: float=oni.position.x
	press("attack")
	await until(func() -> bool: return clashes>0,16)
	release("attack")
	var state: String=oni.state
	await frames(24)
	check(clashes==1 and p.health.current==p.health.maximum and absf(oni.position.x-from)<1.0 and state=="attack","The oni guard's club is turned aside, the oni does not budge")
	await until(func() -> bool: return oni.state=="recover",40)
	check(not oni.strike.turned,"...and his next swing is a danger again")
	await clear_enemies()

func shoot(style: String,distance: float) -> Node:
	var before: Array=get_nodes_in_group("projectiles")
	game.room.spawn_shot({"at":p.position+Vector2(distance,-30),"motion":Vector2(-430,0),"style":style})
	for shot in get_nodes_in_group("projectiles"):
		if not before.has(shot): return shot
	return null

func arrows() -> void:
	await ready_to_fight()
	shoot("arrow",150)
	await frames(26)
	check(p.health.current==p.health.maximum-1,"An arrow he does not answer hurts")
	for case in [["on his feet",false],["in the air",true]]:
		await ready_to_fight()
		if case[1]:
			await tap("jump")
			await frames(4)
		var arrow=shoot("arrow",150)
		if case[1]: arrow.position.y=p.position.y-40
		await frames(7)
		press("attack")
		await until(func() -> bool: return get_nodes_in_group("projectiles").is_empty(),20)
		var stopped: bool=Engine.time_scale<1.0
		var halves: int=game.room.fx.bits.filter(func(bit: Dictionary) -> bool: return bit.kind=="half").size()
		release("attack")
		await frames(12)
		check(p.health.current==p.health.maximum and stopped and halves==2,"He cuts an arrow out of the air, %s: it falls in two" % case[0])
	check(is_equal_approx(p.ki,0.0) and clashes==0,"...which gives no Spirit")
	# A parry still sends it back.
	await ready_to_fight()
	var back=shoot("arrow",110)
	await frames(8)
	await tap("parry")
	await until(func() -> bool: return back.deflected,14)
	check(back.deflected and back.motion.x>0 and p.ki>=25,"A parry still sends the arrow back, for more Spirit")
	back.queue_free()
	await frames(20)
	# The cut goes on through the arrow into whoever stands behind it.
	await ready_to_fight()
	var foe=spawn("dummy",356)
	await frames(3)
	var close=shoot("arrow",66)
	var health: int=foe.health.current
	close.motion=Vector2(-20,0)
	await tap("attack")
	await frames(16)
	check(not is_instance_valid(close) and foe.health.current==health-1,"The cut goes through an arrow into the man behind it")
	await clear_enemies()

func thrown_blades() -> void:
	for style in ["","feather"]:
		await ready_to_fight()
		game.room.spawn_boss_hazard({"kind":"kunai","style":style,"at":p.position+Vector2(170,-30),"velocity":Vector2(-520,0),"warning":0.0,"duration":2.0,"size":Vector2(24,10)})
		await frames(7)
		await tap("attack")
		await frames(16)
		check(p.health.current==p.health.maximum and get_nodes_in_group("boss_dangers").is_empty(),"He knocks a guardian's %s out of the air" % ("feather" if style=="feather" else "kunai"))

func guardian() -> void:
	await enter(game.RUSH_ARENAS[0],game.RUSH_START)
	var boss=game.room.boss
	boss.player=p
	boss.active=true
	boss._set_hurt(true)
	await ready_to_fight(900)
	boss.position=Vector2(1080,640)
	boss.facing=-1
	boss.action="dash_slash"
	press("attack")
	await until(func() -> bool: return p.katana.active,10)
	release("attack")
	var health: int=boss.health.current
	boss.state="attack"
	boss.clock=0
	boss.begin_attack("dash_slash")
	boss.position.x=p.position.x+130
	boss.dash_target=p.position.x-200
	var turned: bool=false
	for tick in 60:
		await physics_frame
		turned=turned or boss.strike.turned
		if boss.state!="attack": break
	check(clashes==1 and turned and p.health.current==p.health.maximum and boss.health.current==health,"A guardian's dash is turned aside: he rushes past, and neither is hurt")
	check(boss.stagger<1.0,"...and he keeps his balance: only a parry shakes a guardian (%.0f)" % boss.stagger)
	check(not boss.strike.turned,"His next blow is a danger again")
	boss.abort_encounter()
