class_name PressMemory
extends RefCounted
## The buttons he pressed a moment too early, in the order in which he pressed them. Each press waits
## here, with the way he aimed, until the state he is in can answer it: so the next move always comes out.
##
## While a move cannot be broken off, what waits does not grow old (PlayerState.keeps). Only when he
## could answer it does its time run (`left`), and then it is forgotten.

## A press ran out of time and nothing came of it. The test room counts these.
signal lost(action: String)
## The buttons of the three skills, and how many cuts a combo has.
const SKILLS: Array[String]=["skill","dash_slash","whirlwind"]
const COMBO: int=3

## One press of a button.
class Press:
	var action: String=""
	## Where he aimed with it: up (-1), down (1) or straight ahead (0).
	var aim: int=0
	## Seconds in which up or down can still join it: fingers never press two keys in the same instant. (The
	## finger's own seconds, like `held`: in a freeze they run on.)
	var joins: float=0.0
	## Seconds until it is forgotten.
	var left: float=0.0
	## How long the button has been down (the finger's own seconds: no freeze stops them), and whether it is
	## up again. A launcher that had to wait its turn still knows that it was held.
	var held: float=0.0
	var released: bool=false
	## He pressed jump after it: once he has jumped, it is out of date.
	var before_jump: bool=false

	func undecided() -> bool: return aim==0 and joins>0.0

var waiting: Array[Press]=[]
## The last press of each button that was answered.
var answered: Dictionary[String,Press]={}

func add(action: String,aim: int,seconds: float,joins: float) -> void:
	# (A new press of the button: the one before it is over.)
	for before: Press in waiting+answered.values():
		if before.action==action: before.released=true
	var press:=Press.new()
	press.action=action
	press.aim=aim
	press.left=seconds
	press.joins=joins
	waiting.append(press)

## Called once in every frame, with the way he aims now and the state he is in.
func grow_older(delta: float,aim: int,state: PlayerState) -> void:
	var tick: float=1.0/Engine.physics_ticks_per_second
	for press: Press in waiting+answered.values():
		if not press.released:
			if Input.is_action_pressed(press.action): press.held+=tick
			else: press.released=true
		if press.joins<=0.0: continue
		if press.aim==0: press.aim=aim
		press.joins-=tick
	for press: Press in waiting.duplicate():
		if state.keeps(press.action): continue
		press.left-=delta
		if press.left>0.0: continue
		waiting.erase(press)
		lost.emit(press.action)
	_join_repeats(state.cuts_ahead())

## Hammering a button asks for one move more, not for ten: a press that means the same as one already waiting
## only gives it new time. Plain cuts may wait one behind the other, as many as the combo still has (`cuts`):
## so three quick presses are three cuts. Behind a skill that is waiting itself a whole new combo may wait.
func _join_repeats(cuts: int) -> void:
	for press: Press in waiting.duplicate():
		if press.joins>0.0: continue
		var plain: bool=press.action=="attack" and press.aim==0
		var most: int=cuts if plain else 1
		var same: Array[Press]=[]
		for other: Press in waiting:
			if other==press: break
			if other.action==press.action and other.aim==press.aim: same.append(other)
			elif plain and other.action in SKILLS and other.aim==0:
				same.clear()
				most=COMBO
		if same.size()<most: continue
		same[-1].left=maxf(same[-1].left,press.left)
		waiting.erase(press)

## The oldest press of this button that waits, or null.
func first(action: String) -> Press:
	for press: Press in waiting:
		if press.action==action: return press
	return null

## The state he is in answers this press. Whatever he pressed before it is out of date and goes with it.
func answer(press: Press) -> void:
	var at: int=waiting.find(press)
	if at<0: return
	answered[press.action]=press
	waiting.assign(waiting.slice(at+1))

## The aim that belongs to the last press of a button, even if he has let go of the direction since.
func aim_of(action: String) -> int:
	var press: Press=first(action)
	if press==null: press=answered.get(action)
	return press.aim if press!=null else 0

## The jump has a memory of its own (Player.jump_buffer). When he jumps, what he pressed before the
## jump is out of date.
func jump_pressed() -> void:
	for press: Press in waiting: press.before_jump=true

func jumped() -> void:
	waiting.assign(waiting.filter(func(press: Press) -> bool: return not press.before_jump))

func clear() -> void:
	waiting.clear()
	answered.clear()
