extends PlayerState
## Spirit Slash (learned from the third boss): a crescent of Ki thrown forward. Costs Ki.
const SLASH:=preload("res://scripts/spirit_slash.gd")
@export var speed: float=760.0
@export var lifetime: float=0.55
@export var damage: int=2
@export var recovery: float=0.3

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	p.spend_ki(p.skill_ki_cost)
	p.velocity.x*=.2
	p.katana.deactivate()
	p.visual.play_anim(&"attack_1",true)
	var slash=SLASH.new()
	slash.direction=p.facing
	slash.speed=speed
	slash.lifetime=lifetime
	slash.damage=damage
	slash.source=p
	slash.position=p.position+Vector2(p.facing*26,-30)
	p.get_parent().add_child(slash)
	Sound.play("spirit_slash",-6)

func physics_update(delta: float) -> void:
	var p=player
	p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*delta)
	p.fall(delta)
	if elapsed>=recovery: settle()
