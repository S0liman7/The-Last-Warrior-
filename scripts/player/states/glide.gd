extends PlayerState
## Lantern Drift (keep holding the second jump, or press jump again after it, and hold): he opens the
## bride's paper umbrella and floats down. Letting go closes it; any other move breaks out at once.
@export var sink_speed: float=88.0
## How fast the umbrella catches a fall (px/s²).
@export var catch_rate: float=3400.0
## How fast rising air takes hold of it.
@export var lift_rate: float=1500.0

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	p.visual.play_anim(&"glide",true)
	p.effects.lantern(true)
	Sound.play("umbrella",-8)

func physics_update(delta: float) -> void:
	var p=player
	p.run(delta)
	# In a column of rising air it carries him up. Otherwise: still rising, he slows down as usual;
	# falling, the umbrella holds him.
	if p.updraft>0: p.velocity.y=move_toward(p.velocity.y,-p.updraft,(catch_rate if p.velocity.y>0 else lift_rate)*delta)
	elif p.velocity.y>sink_speed: p.velocity.y=move_toward(p.velocity.y,sink_speed,catch_rate*delta)
	else: p.velocity.y=minf(sink_speed,p.velocity.y+p.pull()*delta)
	if p.can_ground_jump():
		machine.change("Jump")
		return
	if p.is_on_floor():
		settle()
		return
	if not Input.is_action_pressed("jump"):
		machine.change("Fall")
		return
	air_checks()

func exit() -> void:
	player.effects.lantern(false)
