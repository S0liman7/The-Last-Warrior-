extends PlayerState
## Spirit Slash: a crescent of Ki thrown forward. It leaves the blade a moment into the swing; until
## then up or down still turns the press into a kunai or a breath, and nothing has been spent.
const SLASH:=preload("res://scripts/spirit_slash.gd")
@export var speed: float=760.0
@export var lifetime: float=0.55
@export var damage: int=2
@export var recovery: float=0.3
var thrown: bool=false

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	thrown=false
	p.velocity.x*=.2
	p.katana.deactivate()
	p.visual.play_anim(&"attack_1" if p.is_on_floor() else &"attack_air",true)

func _throw() -> void:
	var p=player
	thrown=true
	p.pay("spirit_slash")
	var slash=SLASH.new()
	slash.direction=p.facing
	slash.speed=speed
	slash.lifetime=lifetime
	slash.damage=p.power(damage)
	slash.source=p
	slash.position=p.position+Vector2(p.facing*26,-30)
	p.get_parent().add_child(slash)
	Sound.play("spirit_slash",-6)

func physics_update(delta: float) -> void:
	var p=player
	p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*delta)
	p.fall(delta)
	if not thrown:
		var meant: String=_skill_move(p.aim_of("skill"),not p.is_on_floor())
		if meant!="Skill":
			if not _ki_move(p.presses.answered.get("skill"),meant): settle()
		elif elapsed>=p.aim_grace: _throw()
		return
	if p.wants_dash(): machine.change("Dash")
	elif elapsed>=recovery: settle()

func part() -> String: return "recovery" if thrown else "startup"
