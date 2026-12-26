extends PlayerState
## Standing on the ground, sword held low. After a quiet moment the ronin sheathes it. Landings and
## hard stops play out here, but any press breaks out of them at once.
func enter(_previous: String,data: Dictionary) -> void:
	player.visual.stand(data.get("landed",0.0))

func physics_update(delta: float) -> void:
	var p=player
	p.run(delta)
	p.fall(delta)
	p.visual.update_idle(delta)
	if ground_checks(): return
	if p.input_x()!=0: machine.change("Run")
