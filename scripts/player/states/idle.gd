extends PlayerState
## Standing on the ground, sword held low. After a quiet moment the ronin sheathes it.
func enter(_previous: String,data: Dictionary) -> void:
	if data.get("landed",0.0)>player.visual.landing_speed: player.visual.play_anim(&"land",true)
	else: player.visual.play_anim(&"idle")

func physics_update(delta: float) -> void:
	var p=player
	p.run(delta)
	p.fall(delta)
	p.visual.update_idle(delta)
	if ground_checks(): return
	if p.input_x()!=0: machine.change("Run")
