class_name PlayerState
extends Node
## Base for the Old Ronin's states. A state sets the velocity and animation for its action and
## decides the next state; the player moves the body once per frame afterwards.
var player
var machine: StateMachine
## Seconds since this state was entered; the machine advances it before physics_update().
var elapsed: float=0.0
## What the states that cost Ki are called in Player.ki_costs().
const KI_NAMES: Dictionary={"HeavyAttack":"iaido","WindBlade":"spirit_slash","DashSlash":"dash_slash","Whirlwind":"whirlwind","Throw":"kunai","Heal":"healing_breath","GroundSlam":"earth_breaker"}

func enter(_previous: String,_data: Dictionary) -> void: pass
func exit() -> void: pass
func physics_update(_delta: float) -> void: pass

## Which part of a move is running: "startup", "active" (now it can strike) or "recovery". Empty for
## states that are no move. The test room shows it.
func part() -> String: return ""
## How long the three parts last (seconds); empty if that depends on the fall or on the button.
func times() -> Array[float]: return []

## True while a press of this button has to wait: it does not grow old (PressMemory), and comes out as soon
## as it can. A move keeps every press until it is over; only a dash may break off its recovery.
func keeps(action: String) -> bool:
	var now: String=part()
	return not now.is_empty() and not (now=="recovery" and action=="dash")

## How many plain cuts can still follow one another from here: so many presses may wait at once.
func cuts_ahead() -> int: return 1
## Whether he stays where he is, or goes on his way, when his blade rings on a guard.
func stands_firm() -> bool: return false

## Shared action checks. Returns true when it changed state.
func try_actions(airborne: bool) -> bool:
	return try_escapes() or try_attacks(airborne)

## The dash and the parry come before everything else: they are how he gets away.
func try_escapes() -> bool:
	var p=player
	if p.wants_dash():
		machine.change("Dash")
		return true
	if p.wants("parry") and p.parry_ready():
		machine.change("Parry")
		return true
	return false

## The rest comes in the order in which he pressed it. `cut_ready` is false while the next plain cut has
## to wait a little longer.
func try_attacks(airborne: bool,cut_ready: bool=true) -> bool:
	var p=player
	if not p.listens(): return false
	# (In the frame in which he lands, his feet are on the ground already.)
	airborne=airborne and not p.is_on_floor()
	for press: PressMemory.Press in p.presses.waiting.duplicate():
		match press.action:
			"skill":
				if _ki_move(press,_skill_move(press.aim,airborne)): return true
			"dash_slash":
				if player.has_skill("dash_slash") and _ki_move(press,"DashSlash"): return true
			"whirlwind":
				if player.has_skill("whirlwind") and _ki_move(press,"Whirlwind"): return true
			"art":
				if _secret_art(press,airborne): return true
			"heavy":
				if _ki_move(press,_heavy_move(press.aim,airborne)): return true
			"attack":
				if start_cut(press,airborne,cut_ready): return true
				# Its cut comes in a moment: nothing that he pressed after it may overtake it.
				if not cut_ready and not (aimed_cut(press.aim,airborne)+next_cut(airborne)).is_empty(): return false
	return false

## Starts the cut that this press of the attack button means now.
func start_cut(press: PressMemory.Press,airborne: bool,ready: bool=true) -> bool:
	var cut: String=aimed_cut(press.aim,airborne)
	if cut.is_empty() and ready: cut=next_cut(airborne)
	if cut.is_empty(): return false
	player.presses.answer(press)
	machine.change(cut)
	return true

## The state the skill button starts: with up he throws a kunai, with down (on the ground) it is the
## Healing Breath, and on its own the Wind Blade. Empty if he does not know the move.
func _skill_move(aim: int,airborne: bool) -> String:
	var p=player
	if aim<0 and p.has_skill("kunai"): return "Throw"
	if aim>0 and not airborne and p.has_skill("healing_breath"): return "Heal"
	return "WindBlade" if p.has_skill("spirit_slash") else ""

## The heavy button: the Iaido Strike on the ground; in the air, with down, the Earth Breaker.
func _heavy_move(aim: int,airborne: bool) -> String:
	if not airborne: return "HeavyAttack"
	return "GroundSlam" if aim>0 and player.has_skill("earth_breaker") else ""

## Starts a move that costs Ki, or flashes the empty bar. The move itself spends the Ki.
func _ki_move(press: PressMemory.Press,state: String) -> bool:
	var p=player
	if state.is_empty(): return false
	if state=="Heal" and p.breaths<=0:
		p.presses.answer(press)
		p.deny_breath()
		return false
	if p.ki<p.ki_costs()[KI_NAMES[state]]:
		# Up may still make a skill press a cheaper move (the kunai), so that answer waits a moment.
		if press.action=="skill" and press.undecided(): return false
		p.presses.answer(press)
		p.deny_ki()
		return false
	p.presses.answer(press)
	machine.change(state)
	return true

## The art button: the secret art he wears for this direction. The press waits a moment in case up or
## down is still coming, and an art that needs the ground waits for it while he falls.
func _secret_art(press: PressMemory.Press,airborne: bool) -> bool:
	var p=player
	if press.undecided(): return false
	var art: String=Progress.worn_art(RoninArts.slot(press.aim))
	var state: PlayerState=machine.get_state("Art")
	if art.is_empty() or (airborne and state.needs_ground(art)) or not state.ready_for(art): return false
	p.presses.answer(press)
	if p.ki<p.ki_costs()[art]:
		p.deny_ki()
		return false
	machine.change("Art",{"art":art})
	return true

## The attack button: up is the launcher (in the air a Rising Cut, once per jump), down in the air is the slam.
## Empty if he aims at neither, or does not know it.
func aimed_cut(aim: int,airborne: bool) -> String:
	var p=player
	if aim<0 and p.has_skill("rising_cut") and (not airborne or p.air_rises>0): return "RisingCut"
	if aim>0 and airborne and p.has_skill("falling_cut"): return "FallingCut"
	return ""

## The state of the plain cut a press starts now. (A cut of the combo answers with the one after it.) Empty
## if he has made all the cuts of his air combo.
func next_cut(airborne: bool) -> String:
	if airborne: return player.next_air_cut()
	return player.combo_next if player.combo_left>0.0 else "Cut1"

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
	if p.pressed("jump") and p.coyote<=0 and p.has_skill("lantern_drift") and not machine.is_in("Glide"):
		# The second jump is spent: the next press opens the umbrella.
		machine.change("Glide")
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
