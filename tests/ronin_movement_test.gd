extends SceneTree
## Step 2 movement fixtures for the Old Ronin's state machine, driven through real input actions:
## acceleration, variable jump, coyote time, jump buffer, dash (i-frames, cooldown, afterimages),
## the skill-gated air dash, wall slide/jump and double jump, and the idle sheathe.
var game
var progress
var p
var errors: int=0
var count: int=0
var landings: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	count+=1
	if value: print("RONIN MOVE PASS: ",message)
	else: errors+=1; push_error("RONIN MOVE FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String,hold: int=2) -> void:
	# A press registers on the next physics frame, so a tap is held for two.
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
	p.health.immune_left=1000
	await frames(10)

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(300,600))
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	p=game.player
	p.landed.connect(func(_speed: float) -> void: landings+=1)
	await settle_at(300)

	var names: Array=p.fsm.states.keys()
	var wanted:=["Idle","Run","Jump","Fall","Dash","WallSlide","Cut1","Cut2","Cut3","RisingCut","AirCut1","AirCut2","AirCut3","FallingCut","HeavyAttack","Parry","Hurt","Dead"]
	check(wanted.all(func(n: String) -> bool: return names.has(n)),"The state machine has a separate node for every required state")
	check(p.fsm.state_name=="Idle" and p.is_on_floor() and p.visual.logical==&"idle" and p.visual.animation==&"idle_sheathed","The ronin starts idle on the ground, in the sheathed stance")

	# Acceleration and deceleration.
	Input.action_press("move_right")
	await frames(2)
	var early: float=p.velocity.x
	check(early>0 and early<p.move_speed*.5,"Running accelerates instead of jumping to full speed (%.0f px/s after one frame)" % early)
	await frames(14)
	check(is_equal_approx(p.velocity.x,p.move_speed) and p.fsm.state_name=="Run" and p.visual.logical==&"run","Holding a direction reaches full run speed in the Run state")
	Input.action_release("move_right")
	await frames(2)
	check(p.velocity.x>0 and p.velocity.x<p.move_speed,"Letting go brakes over several frames")
	await frames(12)
	check(is_zero_approx(p.velocity.x) and p.fsm.state_name=="Idle","The ronin stops and returns to Idle")

	# Variable jump height.
	await settle_at(300)
	var ground: float=p.position.y
	var top: float=ground
	var before: int=landings
	Input.action_press("jump")
	await frames(2)
	check(p.fsm.state_name=="Jump" and p.velocity.y< -400 and p.visual.logical==&"jump","Jump enters the Jump state with the jump animation")
	var saw_fall:=false
	for i in 70:
		top=minf(top,p.position.y)
		if p.fsm.state_name=="Fall": saw_fall=true
		await physics_frame
	Input.action_release("jump")
	var full: float=ground-top
	check(saw_fall and p.is_on_floor(),"After the apex the ronin falls and lands")
	check(landings>before,"Landing raises the landed signal (dust)")
	await settle_at(300)
	top=p.position.y
	await tap("jump")
	for i in 50:
		top=minf(top,p.position.y)
		await physics_frame
	var short: float=ground-top
	check(full>95 and short<full*.6,"Releasing jump early gives a lower jump (%.0f px tap vs %.0f px held)" % [short,full])

	# Coyote time: a jump just after leaving the ledge still works; a late one does not.
	await settle_at(990)
	Input.action_press("move_right")
	await until(func() -> bool: return not p.is_on_floor(),60)
	await frames(2)
	Input.action_press("jump")
	await frames(2)
	check(p.position.x>1040 and p.fsm.state_name=="Jump" and p.velocity.y< -400,"Coyote time allows a jump just after running off a ledge")
	release_all()
	await settle_at(990)
	Input.action_press("move_right")
	await until(func() -> bool: return not p.is_on_floor(),60)
	await frames(9)
	Input.action_press("jump")
	await frames(2)
	check(p.fsm.state_name=="Fall" and p.velocity.y>0,"A jump pressed after the 0.1 s coyote window is ignored")
	release_all()

	# Jump buffer: a press just before landing jumps on touchdown; an early press is forgotten.
	await settle_at(300)
	p.position.y=480
	p.velocity=Vector2.ZERO
	await until(func() -> bool: return p.position.y>ground-16,90)
	await tap("jump")
	var buffered: bool=await until(func() -> bool: return p.fsm.state_name=="Jump" and p.velocity.y< -300,8)
	check(buffered,"A jump pressed just before landing is buffered and fires on touchdown")
	await settle_at(300)
	p.position.y=380
	p.velocity=Vector2.ZERO
	await frames(2)
	await tap("jump")
	await until(func() -> bool: return p.is_on_floor(),90)
	await frames(4)
	check(p.fsm.state_name!="Jump" and p.velocity.y>=0,"A jump pressed long before landing is not buffered")

	# Dash: fast, short, invulnerable, with afterimages and a 0.6 s cooldown.
	await settle_at(300)
	var start_x: float=p.position.x
	Input.action_press("dash")
	await frames(3)
	check(p.fsm.state_name=="Dash" and p.is_invulnerable() and is_zero_approx(p.velocity.y) and p.visual.logical==&"dash","Dash state: fast, level and invulnerable")
	Input.action_release("dash")
	# The world freezes for an instant as he sets off, so the whole move takes a little longer.
	await until(func() -> bool: return p.fsm.state_name!="Dash",16)
	check(p.position.x-start_x>95 and p.position.x-start_x<150 and p.fsm.state_name!="Dash","The dash is short and ends by itself (%.0f px)" % (p.position.x-start_x))
	check(not p.effects.afterimages.is_empty(),"The dash leaves an afterimage trail")
	await tap("dash")
	await frames(1)
	check(p.fsm.state_name!="Dash" and p.dash_cooldown_left>0,"The dash cannot be repeated during its cooldown")
	await until(func() -> bool: return p.dash_cooldown_left<=0,60)
	await tap("dash")
	await frames(1)
	check(p.fsm.state_name=="Dash","The dash is available again after the 0.6 s cooldown")
	await frames(16)

	# Air dash is learned from the first guardian.
	await settle_at(300)
	Input.action_press("jump")
	await frames(10)
	await tap("dash")
	await frames(1)
	check(p.fsm.state_name!="Dash","Without the Air Dash skill the ronin cannot dash in the air")
	release_all()
	progress.unlock_skill("air_dash")
	await settle_at(300)
	p.position.y=80
	p.velocity=Vector2.ZERO
	await frames(3)
	await tap("dash")
	await frames(1)
	check(p.fsm.state_name=="Dash" and p.air_dashes==0,"With Air Dash the ronin dashes in the air")
	await frames(40)
	await tap("dash")
	await frames(1)
	check(not p.is_on_floor() and p.fsm.state_name!="Dash","Only one air dash until landing")
	await until(func() -> bool: return p.is_on_floor(),90)
	await frames(2)
	check(p.air_dashes==1,"Landing refreshes the air dash")

	# Wall slide and wall jump are learned from the second guardian.
	var wall=game.room._wall(Rect2(420,250,30,390))
	await settle_at(360)
	Input.action_press("move_right")
	Input.action_press("jump")
	var slid:=false
	for i in 70:
		if p.fsm.state_name=="WallSlide": slid=true
		await physics_frame
	release_all()
	check(not slid,"Without the Wall Jump skill the ronin does not cling to walls")
	progress.unlock_skill("wall_jump")
	await settle_at(360)
	Input.action_press("move_right")
	Input.action_press("jump")
	await frames(8)
	Input.action_release("jump")
	slid=await until(func() -> bool: return p.fsm.state_name=="WallSlide",80)
	check(slid and p.visual.logical==&"wall_slide","Holding toward a wall while falling starts the WallSlide state")
	await frames(10)
	check(p.velocity.y<=p.wall_slide_speed+1 and p.velocity.y>0,"Wall slide caps the fall speed (%.0f px/s)" % p.velocity.y)
	await tap("jump")
	await frames(1)
	check(p.fsm.state_name=="Jump" and p.velocity.x<0 and p.facing==-1 and p.velocity.y< -300,"Jump kicks off the wall, away from it")
	release_all()
	wall.queue_free()
	await frames(30)

	# Double jump is learned from the fourth guardian.
	await settle_at(300)
	Input.action_press("jump")
	await frames(14)
	Input.action_release("jump")
	await frames(2)
	var falling_before: float=p.velocity.y
	await tap("jump")
	await frames(1)
	check(p.velocity.y>falling_before-50,"Without Double Jump a second press in the air does nothing")
	await until(func() -> bool: return p.is_on_floor(),90)
	progress.unlock_skill("double_jump")
	await settle_at(300)
	Input.action_press("jump")
	await frames(14)
	Input.action_release("jump")
	await frames(2)
	await tap("jump")
	await frames(1)
	check(p.fsm.state_name=="Jump" and p.velocity.y< -400 and p.air_jumps==0,"With Double Jump a second press in the air jumps again")
	await frames(6)
	var after_second: float=p.velocity.y
	await tap("jump")
	await frames(1)
	check(p.velocity.y>=after_second,"Only one extra jump until landing")
	await until(func() -> bool: return p.is_on_floor(),120)

	# The sheathed stance: he moves with the blade put away, draws it on the first cut, and returns
	# it to the scabbard after a quiet moment standing still.
	await settle_at(300)
	check(p.visual.sheathed and p.visual.animation==&"idle_sheathed","Until he fights, the katana stays sheathed, a hand on the hilt")
	Input.action_press("move_right")
	await frames(3)
	check(p.visual.animation==&"run_start_sheathed" and p.visual.logical==&"run","He pushes off from standing with the blade in its scabbard")
	await frames(14)
	check(p.visual.animation==&"run_sheathed" and p.visual.logical==&"run","Moving keeps the blade in its scabbard (the sheathed run)")
	release_all()
	await settle_at(300)
	var draws_before: int=p.visual.draws
	await tap("attack")
	await frames(2)
	check(p.visual.animation==&"draw_cut" and not p.visual.sheathed and p.visual.draws==draws_before+1,"The first cut draws the katana from the scabbard (the draw cut)")
	check(not p.effects.glints.is_empty(),"The blade leaving the scabbard glints")
	await until(func() -> bool: return p.fsm.state_name=="Idle",60)
	await frames(4)
	check(p.visual.animation==&"idle","After the cut he stands with the blade drawn")
	await frames(int(p.visual.sheathe_after*60)+6)
	check(p.visual.animation in [&"sheathe",&"idle_sheathed"],"After a quiet moment the ronin sheathes his katana")
	await frames(60)
	check(p.visual.animation==&"idle_sheathed" and p.visual.sheathed,"The sheathed idle follows the sheathe animation")
	Input.action_press("move_right")
	await frames(17)
	check(p.visual.animation==&"run_sheathed","Moving again keeps him sheathed until the next fight")
	release_all()

	print("RONIN MOVEMENT: ",count," checks, ",errors," failures")
	progress.in_adventure=false
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	quit(0 if errors==0 else 1)
