extends PlayerState
## The ronin falls. Main fades out and restarts him at the last shrine.
func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	p.katana.deactivate()
	p.effects.clear_effects()
	p.visual.play_anim(&"death",true)
	Sound.play("ronin_death",-6)

func physics_update(delta: float) -> void:
	var p=player
	p.velocity.x=move_toward(p.velocity.x,0,900*delta)
	p.fall(delta)
