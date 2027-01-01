extends PlayerState
## Healing Breath (hold down + skill on the ground): he kneels behind his blade, and one long breath
## gives back a health seal. Letting go costs nothing; the Ki is spent only when the seal returns. A
## blow breaks the breath (the Hurt state takes over). While he holds on and has Ki, he goes on. He
## has only so many breaths between two shrines, and every foe nearby comes for a man on his knees.
@export var breath_time: float=1.1
## The same once the Trial of the Drowned Lights has perfected it.
@export var mastered_time: float=.65
var breath: float=0.0
var needed: float=1.1

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	breath=0.0
	needed=mastered_time if Progress.mastered("healing_breath") else breath_time
	p.katana.deactivate()
	p.visual.play_anim(&"heal",true)
	Sound.play("breath",-9)

func physics_update(delta: float) -> void:
	var p=player
	p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*delta)
	p.fall(delta)
	if not p.is_on_floor():
		machine.change("Fall")
		return
	# He can be up and away at once.
	if p.wants_dash():
		machine.change("Dash")
		return
	if p.can_ground_jump():
		machine.change("Jump")
		return
	if not Input.is_action_pressed("skill"):
		settle()
		return
	breath+=delta*p.omamori.breath_speed
	p.effects.breathe(breath/needed)
	if breath>=needed: _breathe_out()

func _breathe_out() -> void:
	var p=player
	breath=0.0
	# With every seal whole there is nothing to heal, and nothing to pay.
	if p.health.heal(1):
		p.pay("healing_breath")
		p.breaths=maxi(0,p.breaths-1)
		p.effects.restored(p.global_position)
		p.visual.flash(.2,Color("d9ffe4"))
		p.healed.emit(p.global_position)
		Sound.play("heal",-5)
	if p.health.current>=p.health.maximum or p.breaths<=0 or p.ki<p.ki_costs().healing_breath: settle()
	else: Sound.play("breath",-9)

func exit() -> void:
	player.effects.breathe(-1)
