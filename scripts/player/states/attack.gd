extends PlayerState
## The three-cut katana combo. Each cut is a KatanaCut resource with its own timing, hitbox,
## damage and forward lunge. A press during a cut queues the next one; after a cut ends, a
## press within combo_window continues the chain, otherwise the chain starts again.
@export var cuts: Array[KatanaCut]=[preload("res://data/katana/cut_1.tres"),preload("res://data/katana/cut_2.tres"),preload("res://data/katana/cut_3.tres")]
## The cut used in the air: no lunge, steering kept. It can be repeated for as long as he is up.
@export var air_cut: KatanaCut=preload("res://data/katana/air_cut.tres")
## Seconds after a cut ends in which another press continues the combo.
@export var combo_window: float=0.4
var index: int=0
var cut: KatanaCut
var queued: bool=false
var airborne: bool=false

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	airborne=not p.is_on_floor()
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
	p.take("attack")
	p.cut_landed=false
	if p.input_x()!=0: p.facing=int(p.input_x())
	p.katana.deactivate()
	p.visual.play_anim(cut.animation,true)
	Sound.play(cut.sound,-8)

func physics_update(delta: float) -> void:
	var p=player
	if p.pressed("attack"):
		queued=true
		p.take("attack")
	if elapsed<=p.aim_grace and not p.cut_landed and _cut_for(airborne)!="Attack":
		# Up or down came a moment after the button: this was meant to be another cut.
		machine.change(_cut_for(airborne))
		return
	var active_from: float=cut.anticipation
	var active_to: float=cut.anticipation+cut.active
	if airborne:
		p.run(delta,.8,false)
	elif elapsed>=cut.anticipation and elapsed<cut.anticipation+cut.lunge_time:
		# The lunge travels with the swing itself, not the wind-up.
		p.velocity.x=p.facing*cut.lunge_speed
	else:
		p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*delta)
	p.fall(delta)
	if elapsed>=active_from and elapsed<active_to:
		if not p.katana.active:
			p.katana.activate(Vector2(cut.hitbox_offset.x*p.facing,cut.hitbox_offset.y),cut.hitbox_size,p.make_cut_hit(cut))
			p.effects.slash(p.global_position,p.facing,cut)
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
