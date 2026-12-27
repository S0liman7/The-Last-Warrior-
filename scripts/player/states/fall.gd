extends PlayerState
## Falling. A jump inside the coyote time still counts as a ground jump; a jump pressed just
## before landing is buffered by the player and fires on touchdown.
## Lantern Drift: seconds of falling with the second jump still held before the umbrella opens.
@export var umbrella_after: float=0.18
var fastest: float=0.0

func enter(_previous: String,_data: Dictionary) -> void:
	fastest=0.0
	player.visual.play_anim(&"fall")

func physics_update(delta: float) -> void:
	var p=player
	p.run(delta)
	p.fall(delta)
	p.visual.update_air(delta)
	fastest=maxf(fastest,p.velocity.y)
	if p.can_ground_jump():
		machine.change("Jump")
		return
	if air_checks(): return
	if elapsed>=umbrella_after and p.air_jumps<=0 and p.has_skill("lantern_drift") and Input.is_action_pressed("jump") and not p.is_on_floor():
		machine.change("Glide")
		return
	if p.is_on_floor():
		if p.can_ground_jump(): machine.change("Jump")
		elif p.input_x()!=0: machine.change("Run",{"landed":fastest})
		else: machine.change("Idle",{"landed":fastest})
