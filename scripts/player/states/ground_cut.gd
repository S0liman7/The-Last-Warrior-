extends CutState
## A cut of the ground combo: the states Cut1, Cut2 and Cut3. Pressed during a cut, the next one follows as
## soon as the blade has passed; pressed within Player.combo_window after it, the combo still goes on.
##
## Each cut carries him a small step forward, so that the foe stays in range. From a stand it is a step
## (KatanaCut.lunge_speed); on the run his legs run on under the first two cuts, and the third plants his
## feet (run_share). Either way he stops at arm's length of the foe, and if the last cut has thrown the
## foe further away, he goes after it. Those numbers are on Player > CombatFeel.
## The cut a press starts after this one. After the last cut the combo begins again with "Cut1".
@export var follow_up: String="Cut2"
## True while the cut itself moves him: the step of a cut from a stand, the leap of the planted one. On
## the run it is false, and the player steers.
var stepping: bool=false
## On the run he has come up to a foe: his feet stay here until this cut is over, or he turns away.
var held: bool=false
## The cut before this one struck somebody.
var chasing: bool=false
var step_speed: float=0.0

func begin(previous: String) -> void:
	var p=player
	var before: PlayerState=machine.get_state(previous)
	var in_a_row: bool=before is CutState
	if not in_a_row and previous!="Run": p.visual.set_off()
	chasing=p.cut_landed and (in_a_row or p.combo_left>0.0)
	held=false
	step_speed=0.0
	# From a stand, or following another cut from a stand; the planted cut always moves him itself.
	var stood: bool=absf(p.velocity.x)<=p.feel.stand_below or (in_a_row and before.get("stepping")==true)
	stepping=cut.run_share<=0.0 or (p.input_x()==0 and stood)
	# Every cut from a stand is a step of its own. The planted one takes his speed along into its leap.
	if stepping and (cut.run_share>0.0 or p.velocity.x*p.facing<0.0): p.velocity.x=0.0

func running() -> bool:
	return not stepping and not held and (player.input_x()!=0 or absf(player.velocity.x)>player.feel.stand_below)

func turn() -> void:
	super()
	held=false
	if stepping: player.velocity.x=0.0

# --- Footwork -------------------------------------------------------------------------------------
func move(delta: float) -> void:
	var p=player
	# A direction pressed during a cut from a stand sets him running under it.
	if stepping and cut.run_share>0.0 and p.input_x()!=0: stepping=false
	held=held and p.input_x()==p.facing
	if held: p.velocity.x=0.0
	elif not stepping: p.run(delta,cut.run_share,false)
	elif elapsed>=cut.startup and elapsed<cut.startup+cut.lunge_time:
		# The step travels with the swing itself, not the wind-up.
		if step_speed<=0.0: step_speed=_step()/cut.lunge_time
		p.velocity.x=p.facing*step_speed
	elif elapsed>=cut.startup:
		p.velocity.x=clampf(p.velocity.x,-cut.lunge_speed,cut.lunge_speed)
		p.velocity.x=move_toward(p.velocity.x,0,(p.feel.plant_braking if cut.run_share<=0.0 else p.deceleration)*delta)
	_stop_at_the_foe(delta)

## How far this cut carries him (px): as far as its own numbers say, or up to the foe he has just struck.
func _step() -> float:
	var usual: float=cut.lunge_speed*cut.lunge_time
	if not chasing: return usual
	var room: float=player.feel.room_ahead(_reach())
	return usual if is_inf(room) else clampf(room,usual,maxf(usual,player.feel.longest_step))

## As far as the blade can strike at the end of the longest step (px).
func _reach() -> float: return cut.hitbox_offset.x+cut.hitbox_size.x*.5+player.feel.longest_step

## He never runs or steps into the one he is cutting.
func _stop_at_the_foe(delta: float) -> void:
	var p=player
	var pace: float=p.velocity.x*p.facing
	if pace<=0.0: return
	var room: float=p.feel.room_ahead(_reach())
	if pace*delta<=room: return
	p.velocity.x=p.facing*room/delta
	held=not stepping

# --- What comes next ------------------------------------------------------------------------------
func next_cut(airborne: bool) -> String: return "AirCut" if airborne else follow_up

func leave() -> bool:
	var p=player
	if try_escapes(): return true
	if p.can_ground_jump():
		machine.change("Jump")
		return true
	# Inside the combo everything waits for the same moment, and comes in the order in which he pressed it.
	# The last cut holds back nothing but the next combo.
	var ready: bool=elapsed>=cut.startup+cut.active+cut.chain_after
	if (ready or follow_up=="Cut1") and try_attacks(not p.is_on_floor(),ready): return true
	if running() and p.input_x()==-p.facing and not p.wants("attack"):
		# His legs have carried him the other way since the blade came out; now he turns with them.
		turn()
		finish()
		return true
	return false

func finish() -> void:
	player.combo_left=player.combo_window
	player.combo_next=follow_up
	settle()
