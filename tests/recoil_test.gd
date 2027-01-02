extends "res://tests/combat_case.gd"
## What a cut does to both bodies: one that lands throws the enemy, the light ones off their feet, the heavy
## ones hardly at all, and carries him after it, never closer than arm's length (until version 2.8 it pushed
## him back); a raised guard or a wall rings and bounces him.
var rings: int=0

func checks() -> void:
	label="RECOIL"
	p.rang.connect(func(_at: Vector2) -> void: rings+=1)
	await a_landed_cut()
	await on_the_run()
	await weights()
	await whole_combo()
	await guard()
	await wall()
	await no_recoil()
	await ledge()
	await guardian()

## An enemy on the floor that waits, and lives through many cuts.
func target(kind: String,x: float) -> Node:
	var foe=spawn(kind,x,true)
	foe.profile=foe.profile.duplicate()
	foe.profile.awareness=0.0
	foe.profile.patrol_speed=0.0
	foe.health.configure(50)
	await frames(6)
	return foe

## Lets a throw run out and gives back how far it went (px), and how high.
func thrown(foe: Node) -> Vector2:
	var from: Vector2=foe.position
	var top: float=from.y
	for tick in 90:
		await physics_frame
		top=minf(top,foe.position.y)
		if tick>20 and foe.state!="hurt": break
	return Vector2(absf(foe.position.x-from.x),from.y-top)

func a_landed_cut() -> void:
	await stand(300)
	var foe=await target("bandit",350)
	press("attack")
	await until(func() -> bool: return p.cut_landed,12)
	release("attack")
	var from: float=p.position.x
	var back: float=0.0
	var near: float=INF
	for tick in 12:
		await physics_frame
		back=maxf(back,from-p.position.x)
		near=minf(near,foe.position.x-13.0-p.position.x)
	check(foe.health.current==49 and back<.1 and p.position.x-from>5.0,"A cut that lands carries him a small step forward (%.1f px)" % (p.position.x-from))
	check(foe.position.x-350.0>10.0,"...and throws the bandit (%.1f px)" % (foe.position.x-350.0))
	check(near>=p.feel.arm_length-1.0,"...but he never comes closer than arm's length (%.1f px)" % near)
	check(rings==0,"...without a ring: nothing turned the blade")
	await clear_enemies()

func on_the_run() -> void:
	await stand(80)
	press("move_right")
	await frames(30)
	var full: float=p.velocity.x
	var foe=await target("bandit",p.position.x+170)
	await until(func() -> bool: return foe.position.x-p.position.x<78,60)
	press("attack")
	await until(func() -> bool: return p.cutting() and p.cut_landed,20)
	release("attack")
	# He runs on under the cut until he stands at arm's length, and stays there until it is over.
	var back: float=0.0
	var near: float=INF
	var slid: float=0.0
	var ran: int=0
	var stood: int=0
	while p.fsm.state_name=="Cut1":
		var before: float=p.position.x
		var phase: float=v.phase
		await physics_frame
		var step: float=p.position.x-before
		back=maxf(back,-step)
		near=minf(near,foe.position.x-13.0-p.position.x)
		if String(v.animation).ends_with("_run"):
			ran+=1
			slid=maxf(slid,absf(step-wrapf(v.phase-phase,-.5,.5)*v.sprite_frames.get_meta("strides").run))
		elif step<.01: stood+=1
	check(back<.1 and near>=p.feel.arm_length-1.0 and ran>1,"On the run the cut does not stop him, and he does not run into the one he cuts (%.1f px from it)" % near)
	check(slid<1.5,"...no foot slides over the ground meanwhile (%.1f px in a frame, %d frames on the run, %d at a stand)" % [slid,ran,stood])
	check(await until(func() -> bool: return p.fsm.state_name=="Run" and p.velocity.x>=full*.95,20),"...and when the cut is over he runs on")
	# Held up by a heavy foe, he can still turn away in the middle of the cut.
	await clear_enemies()
	await stand(300)
	foe=await target("oni_guard",372)
	press("move_right")
	await until(func() -> bool: return foe.position.x-p.position.x<50,30)
	press("attack")
	await until(func() -> bool: return p.fsm.state_name=="Cut1" and p.fsm.current.held,20)
	release("attack")
	var at: float=p.position.x
	release("move_right")
	press("move_left")
	check(p.fsm.current.held and await until(func() -> bool: return p.position.x<at-4.0,12),"Held up by a heavy foe, he can still turn away under the cut")
	release_all()
	await clear_enemies()

func weights() -> void:
	var far: Dictionary={}
	for kind in ["yurei","wolf","bandit","elite","monk","komainu","oni_guard"]:
		await stand(200)
		var foe=await target(kind,440)
		if kind=="komainu": foe.change("rest")
		foe.facing=1
		var hit: HitData=p.make_cut_hit(p.fsm.get_state("Cut3").cut)
		foe.get_node("Hurtbox").take_hit(hit)
		far[kind]=await thrown(foe)
		await clear_enemies()
	var line: String=""
	for kind in far: line+="%s %.0f " % [kind,far[kind].x]
	check(far.wolf.x>far.bandit.x and far.bandit.x>far.elite.x and far.elite.x>far.monk.x and far.monk.x>far.komainu.x,"The lighter the enemy, the further the third cut throws it (px: %s)" % line.strip_edges())
	check(far.yurei.x>30.0 and far.wolf.x>45.0 and far.bandit.x>25.0 and far.bandit.y>2.0 and far.wolf.y>far.bandit.y,"Light ones lose their footing and fly (the bandit %.0f px high, the wolf %.0f)" % [far.bandit.y,far.wolf.y])
	check(far.monk.x<20.0 and far.komainu.x<8.0 and far.oni_guard.x<3.0 and far.monk.y<2.0,"Heavy ones hardly move and keep their feet on the ground")

func whole_combo() -> void:
	# A thrown enemy is still within reach of the next cut.
	for running in [false,true]:
		await stand(300)
		var foe=await target("bandit",348)
		if running: press("move_right")
		for i in 3:
			await tap("attack")
			await until(func() -> bool: return not p.cutting() or p.fsm.current.elapsed>.14,20)
		await frames(20)
		check(foe.health.current==47 and is_equal_approx(foe.health.wounds,.5),"All three cuts of a combo land %s (%.1f damage)" % ["on the run" if running else "from a stand",50-foe.health.current+foe.health.wounds])
		release_all()
		await clear_enemies()

func guard() -> void:
	await stand(300)
	var monk=await target("monk",350)
	monk.facing=-1
	rings=0
	press("attack")
	await until(func() -> bool: return rings>0,12)
	release("attack")
	var from: float=p.position.x
	var spark: bool=not p.effects.sparks.is_empty()
	var still: bool=frozen() and frozen(monk)
	var back: float=0.0
	for tick in 10:
		await physics_frame
		back=maxf(back,from-p.position.x)
	check(monk.health.current==50 and rings==1 and spark and still,"A cut on a raised guard rings once, sparks and holds both, and does no harm")
	check(back>15.0 and back<32.0,"...and bounces him back (%.0f px)" % back)
	check(absf(monk.position.x-350.0)<1.0,"...while the guard does not give")
	await clear_enemies()

func wall() -> void:
	var stone=game.room._wall(Rect2(460,440,40,200))
	await stand(400)
	rings=0
	game.shake=0.0
	press("attack")
	await until(func() -> bool: return rings>0,12)
	release("attack")
	var from: float=p.position.x
	var back: float=0.0
	for tick in 24:
		await physics_frame
		back=maxf(back,from-p.position.x)
	check(rings==1 and back>14.0 and back<32.0 and is_equal_approx(p.ki,0.0),"A cut on a wall rings once and bounces him back (%.0f px), with no Spirit for it" % back)
	# Somebody stands in front of the wall: the blade stops in him.
	await stand(380)
	var foe=await target("bandit",432)
	rings=0
	await tap("attack")
	await frames(20)
	check(rings==0 and foe.health.current==49,"With an enemy before the wall the blade meets only the enemy")
	await clear_enemies()
	# Out of reach there is nothing to ring on.
	await stand(330)
	await tap("attack")
	await frames(20)
	check(rings==0,"A wall out of the blade's reach stays silent")
	# In the air as well.
	await stand(410)
	await tap("jump")
	await frames(10)
	await tap("attack")
	await frames(14)
	check(rings==1,"A cut in the air rings on a wall too")
	# The shake obeys the settings.
	progress.settings.shake=false
	await stand(400)
	await tap("attack")
	var still: bool=true
	for tick in 14:
		await process_frame
		still=still and p.camera.offset==Vector2.ZERO
	check(rings==2 and still,"With the camera shake off in the settings, a ring leaves the picture still")
	progress.settings.shake=true
	stone.queue_free()
	await frames(2)
	# The room's own border is outside the picture.
	await stand(20)
	p.facing=-1
	rings=0
	await tap("attack")
	await frames(20)
	check(rings==0,"The invisible border of a room does not ring")

func no_recoil() -> void:
	p.feel.recoil_share=0.0
	await stand(300)
	var foe=await target("monk",350)
	foe.facing=-1
	rings=0
	press("attack")
	await until(func() -> bool: return rings>0,12)
	release("attack")
	var from: float=p.position.x
	await frames(10)
	check(rings==1 and p.position.x>=from,"With a recoil share of 0 not even a guard pushes him back")
	p.feel.recoil_share=1.0
	await clear_enemies()

func ledge() -> void:
	await enter("bamboo_grove",Vector2(840,639))
	await stand(912)
	p.facing=-1
	var foe=await target("monk",864)
	foe.facing=1
	rings=0
	var lowest: float=p.position.y
	for i in 2:
		await tap("attack")
		await frames(14)
		lowest=maxf(lowest,p.position.y)
	check(rings==2 and p.is_on_floor() and lowest<642.0,"With a ledge at his back the push of a guard stops at the edge (%.0f of 920)" % p.position.x)
	await clear_enemies()

func guardian() -> void:
	await enter(game.RUSH_ARENAS[0],game.RUSH_START)
	var boss=game.room.boss
	boss.active=true
	boss.state="idle"
	boss.clock=-1.0
	boss._set_hurt(true)
	await frames(10)
	var moved: float=0.0
	boss.get_node("Hurtbox").take_hit(p.make_cut_hit(p.fsm.get_state("Cut3").cut))
	for tick in 12:
		var from: float=boss.position.x
		await physics_frame
		# What his own feet did does not count.
		moved+=boss.position.x-from-boss.velocity.x/60.0
	check(moved>1.5 and moved<9.0,"A guardian gives way by a few pixels, no more (%.1f px)" % moved)
	boss.abort_encounter()
