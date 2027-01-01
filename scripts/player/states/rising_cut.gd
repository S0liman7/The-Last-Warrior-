extends PlayerState
## Rising Cut (up + attack): he leaps behind his blade and throws an ordinary enemy into the air
## with him. From the ground it is a jump of its own; in the air it lifts him once in each jump.
@export var cut: KatanaCut=preload("res://data/katana/rising_cut.tres")
## Upward speed of the leap, from the ground and in the air (px/s).
@export var ground_lift: float=570.0
@export var air_lift: float=430.0
var lift: float=0.0
var risen: bool=false

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	p.take("attack")
	p.cut_landed=false
	if p.input_x()!=0: p.facing=int(p.input_x())
	p.katana.deactivate()
	lift=ground_lift if p.is_on_floor() else air_lift
	risen=false
	p.visual.play_anim(cut.animation,true)
	Sound.play(cut.sound,-7,1.08)

func physics_update(delta: float) -> void:
	var p=player
	if not risen:
		# He coils for a moment before he goes.
		p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*.5*delta)
		p.velocity.y=minf(p.velocity.y,60.0) if not p.is_on_floor() else p.velocity.y
		p.fall(delta)
		if elapsed>=cut.anticipation: _rise()
		return
	# The first step goes forward with the blade; after that he steers as in any jump.
	if elapsed<cut.anticipation+cut.lunge_time and p.input_x()!=-p.facing: p.velocity.x=p.facing*maxf(cut.lunge_speed,absf(p.velocity.x))
	else: p.run(delta,.85,false)
	p.fall(delta)
	if elapsed<cut.anticipation+cut.active: return
	p.katana.deactivate()
	if air_checks(): return
	if p.is_on_floor(): settle()
	elif p.velocity.y>=0 and elapsed>=cut.duration(): machine.change("Fall")

func _rise() -> void:
	var p=player
	risen=true
	p.velocity.y=-lift
	p.consume_jump()
	p.air_rises=0
	p.katana.activate(Vector2(cut.hitbox_offset.x*p.facing,cut.hitbox_offset.y),cut.hitbox_size,p.make_cut_hit(cut))
	p.effects.swing(p.facing,cut)
	p.jumped.emit()

func exit() -> void:
	player.katana.deactivate()

## The three parts of the cut, for the test room.
func part() -> String:
	if elapsed<cut.anticipation: return "startup"
	return "active" if elapsed<cut.anticipation+cut.active else "recovery"
func times() -> Array[float]: return [cut.anticipation,cut.active,cut.recovery]
