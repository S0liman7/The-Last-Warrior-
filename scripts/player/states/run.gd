extends PlayerState
## Running with acceleration and braking; footsteps follow the stride.
@export var step_interval: float=0.27
var step_clock: float=0.0

func enter(_previous: String,data: Dictionary) -> void:
	step_clock=0.0
	if data.get("landed",0.0)>player.visual.landing_speed: player.visual.play_anim(&"land",true)
	else: player.visual.play_anim(&"run")

func physics_update(delta: float) -> void:
	var p=player
	p.run(delta)
	p.fall(delta)
	if p.visual.animation!=&"land" or not p.visual.is_playing(): p.visual.play_anim(&"run")
	step_clock+=delta
	if step_clock>=step_interval and absf(p.velocity.x)>60:
		step_clock=0.0
		Sound.play("step",-15)
	if ground_checks(): return
	if p.input_x()==0 and absf(p.velocity.x)<12: machine.change("Idle")
