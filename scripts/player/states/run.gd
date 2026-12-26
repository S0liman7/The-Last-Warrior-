extends PlayerState
## Running: the push-off, the stride, the skidding turn and the braking stop. The frames follow the
## ground he covers (scripts/ronin_visual.gd), so his feet never slide, and each footfall sounds.
func enter(previous: String,data: Dictionary) -> void:
	player.visual.start_run(previous,data.get("landed",0.0))

func physics_update(delta: float) -> void:
	var p=player
	# Thrown the other way at speed, he digs in and skids before he runs back.
	var against: bool=p.input_x()!=0 and p.velocity.x*p.input_x()<-90.0
	p.run(delta)
	p.fall(delta)
	p.visual.update_run(delta,against)
	if p.visual.stepped(): Sound.play("step",-15)
	if ground_checks(): return
	if p.input_x()==0 and absf(p.velocity.x)<12: machine.change("Idle")
