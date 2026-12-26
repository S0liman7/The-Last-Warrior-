extends PlayerState
## Falling. A jump inside the coyote time still counts as a ground jump; a jump pressed just
## before landing is buffered by the player and fires on touchdown.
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
	if p.is_on_floor():
		if p.can_ground_jump(): machine.change("Jump")
		elif p.input_x()!=0: machine.change("Run",{"landed":fastest})
		else: machine.change("Idle",{"landed":fastest})
