extends PlayerState
## The three-cut katana combo. Each cut is a KatanaCut resource with its own timing, hitbox,
## damage and footwork. A press during a cut queues the next one; after a cut ends, a press within
## combo_window continues the chain, otherwise the chain starts again.
##
## The first two cuts are made on the run: his legs run on under the swing, and he may turn away
## while he cuts. The third plants his feet. One number of each cut decides it (run_share).
@export var cuts: Array[KatanaCut]=[preload("res://data/katana/cut_1.tres"),preload("res://data/katana/cut_2.tres"),preload("res://data/katana/cut_3.tres")]
## The cut used in the air: no lunge, steering kept. It can be repeated for as long as he is up.
@export var air_cut: KatanaCut=preload("res://data/katana/air_cut.tres")
## Seconds after a cut ends in which another press continues the combo.
@export var combo_window: float=0.4
## Slower than this (px/s), and with no direction held, he cuts from a stand, with a step forward.
@export var stand_below: float=60.0
## How hard a planted cut stops him when its leap is over (px/s²).
@export var plant_braking: float=12000.0
var index: int=0
var cut: KatanaCut
var queued: bool=false
var airborne: bool=false
## True while the cut itself moves him: the step of a cut from a stand, the leap of the planted one.
## On the run it is false, and the player steers.
var stepping: bool=false
## Whether the blade has been out in this cut (another blade may have ended it early), and whether
## it has rung on a wall.
var drawn: bool=false
var rang: bool=false

func enter(previous: String,_data: Dictionary) -> void:
	var p=player
	airborne=not p.is_on_floor()
	stepping=false
	if previous!="Run": p.visual.set_off()
	if airborne:
		index=0
		cut=air_cut
	else:
		index=p.combo_next if p.combo_left>0 else 0
		cut=cuts[index]
	_start()

func _start() -> void:
	var p=player
	elapsed=0.0
	queued=false
	drawn=false
	rang=false
	p.take("attack")
	p.cut_landed=false
	if p.input_x()!=0: p.facing=int(p.input_x())
	p.katana.deactivate()
	# From a stand, or following another cut from a stand; the planted cut always moves him itself.
	stepping=not airborne and (cut.run_share<=0.0 or (p.input_x()==0 and (stepping or absf(p.velocity.x)<=stand_below)))
	# Every cut from a stand is a step of its own. The planted one takes his speed along into its leap.
	if stepping and (cut.run_share>0.0 or p.velocity.x*p.facing<0.0): p.velocity.x=0.0
	p.visual.play_anim(cut.animation,true)
	p.visual.update_cut(0.0,0.0,_running())
	Sound.play(cut.sound,-8)

## Whether his legs are running under the cut.
func _running() -> bool:
	return not airborne and not stepping and (player.input_x()!=0 or absf(player.velocity.x)>stand_below)

## Moves him under the cut.
func _move(delta: float) -> void:
	var p=player
	# A direction pressed during a cut from a stand sets him running under it.
	if stepping and cut.run_share>0.0 and p.input_x()!=0: stepping=false
	if airborne: p.run(delta,.8,false)
	elif not stepping: p.run(delta,cut.run_share,false)
	elif elapsed>=cut.anticipation and elapsed<cut.anticipation+cut.lunge_time:
		# The step travels with the swing itself, not the wind-up.
		p.velocity.x=p.facing*cut.lunge_speed
	elif elapsed>=cut.anticipation:
		p.velocity.x=move_toward(p.velocity.x,0,(plant_braking if cut.run_share<=0.0 else p.deceleration)*delta)

## Until the blade is out he can still choose the side it goes to.
func _turn() -> void:
	player.facing=-player.facing
	if stepping: player.velocity.x=0.0

func physics_update(delta: float) -> void:
	var p=player
	# (The Swallow's Wing omamori: the whole cut runs faster, its picture with it.)
	elapsed+=delta*(p.omamori.cut_speed-1.0)
	if p.pressed("attack"):
		queued=true
		p.take("attack")
	if elapsed<=p.aim_grace and not p.cut_landed and _cut_for(airborne)!="Attack":
		# Up or down came a moment after the button: this was meant to be another cut.
		machine.change(_cut_for(airborne))
		return
	var active_from: float=cut.anticipation
	var active_to: float=cut.anticipation+cut.active
	if elapsed<active_from and p.input_x()==-p.facing: _turn()
	_move(delta)
	p.fall(delta)
	p.visual.update_cut(delta,elapsed,_running())
	if p.visual.stepped(): Sound.play("step",-15)
	if elapsed>=active_from and elapsed<active_to:
		if not drawn:
			drawn=true
			p.katana.activate(Vector2(cut.hitbox_offset.x*p.facing,cut.hitbox_offset.y),cut.hitbox_size,p.make_cut_hit(cut))
			p.effects.swing(p.facing,cut)
		elif not rang and not p.cut_landed:
			# Nobody was in the way: a wall within reach turns the blade.
			rang=p.feel.strike_wall(cut.hitbox_offset.x+cut.hitbox_size.x*.5)
	elif p.katana.active:
		p.katana.deactivate()
	if elapsed>=active_to:
		# Recovery can be cancelled into a dash, a parry, a jump (a jump pressed during the swing is
		# held by the jump buffer) or a move that costs Ki.
		if p.wants_dash():
			machine.change("Dash")
			return
		if p.wants("parry") and p.parry_ready():
			machine.change("Parry")
			return
		if not airborne and p.can_ground_jump():
			machine.change("Jump")
			return
		if p.wants("skill") and _ki_move("skill",_skill_move(not p.is_on_floor())): return
		if p.wants("heavy") and _ki_move("heavy",_heavy_move(not p.is_on_floor())): return
		if queued and _cut_for(airborne)!="Attack":
			# A press aimed up or down breaks out of the combo into its own cut.
			machine.change(_cut_for(airborne))
			return
		if queued and not airborne and index<cuts.size()-1 and elapsed>=active_to+cut.chain_after:
			index+=1
			cut=cuts[index]
			_start()
			return
		if airborne and p.is_on_floor():
			_finish()
			return
		if _running() and not queued and p.input_x()==-p.facing:
			# His legs have carried him the other way since the blade came out; now he turns with them.
			_turn()
			_finish()
			return
	if elapsed>=cut.duration():
		# In the air a press made during the cut is kept for the next one.
		if airborne and queued and not p.is_on_floor(): _start()
		else: _finish()

func _finish() -> void:
	var p=player
	p.katana.deactivate()
	if not airborne:
		p.combo_left=combo_window
		p.combo_next=index+1 if index<cuts.size()-1 else 0
	settle()

func exit() -> void:
	player.katana.deactivate()

## The three parts of the cut, for the test room.
func part() -> String:
	if elapsed<cut.anticipation: return "startup"
	return "active" if elapsed<cut.anticipation+cut.active else "recovery"
func times() -> Array[float]: return [cut.anticipation,cut.active,cut.recovery]
