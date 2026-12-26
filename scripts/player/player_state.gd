class_name PlayerState
extends Node
## Base for the Old Ronin's states. A state sets the velocity and animation for its action and
## decides the next state; the player moves the body once per frame afterwards.
var player
var machine: StateMachine
## Seconds since this state was entered; the machine advances it before physics_update().
var elapsed: float=0.0

func enter(_previous: String,_data: Dictionary) -> void: pass
func exit() -> void: pass
func physics_update(_delta: float) -> void: pass

## Shared action checks, in priority order. Returns true when it changed state.
func try_actions(airborne: bool) -> bool:
	var p=player
	if p.wants_dash():
		machine.change("Dash")
		return true
	if p.wants("parry") and p.parry_ready():
		machine.change("Parry")
		return true
	if p.pressed("skill") and p.has_skill("spirit_slash"):
		if p.skill_ready():
			machine.change("Skill")
			return true
		p.deny_ki()
	if not airborne and p.pressed("heavy"):
		if p.ki>=p.heavy_ki_cost:
			machine.change("HeavyAttack")
			return true
		p.deny_ki()
	if p.wants("attack"):
		machine.change("Attack")
		return true
	return false

## Grounded states share this: fall off a ledge, jump, or act.
func ground_checks() -> bool:
	var p=player
	if not p.is_on_floor():
		machine.change("Fall")
		return true
	if p.can_ground_jump():
		machine.change("Jump")
		return true
	return try_actions(false)

## Airborne states share this: second jump, wall slide, act.
func air_checks() -> bool:
	var p=player
	if p.pressed("jump") and p.wall_coyote>0 and p.has_skill("wall_jump"):
		# He let go of the wall a moment too early: the kick still counts.
		machine.change("Jump",{"wall":true,"wall_dir":p.wall_side})
		return true
	if p.pressed("jump") and p.coyote<=0 and p.has_skill("double_jump") and p.air_jumps>0:
		machine.change("Jump",{"double":true})
		return true
	if p.wall_slide_ready():
		machine.change("WallSlide")
		return true
	return try_actions(true)

## Where to go when an action ends.
func settle() -> void:
	var p=player
	if not p.is_on_floor(): machine.change("Fall")
	elif p.input_x()!=0: machine.change("Run")
	else: machine.change("Idle")
