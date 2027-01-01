extends "res://scripts/samurai_enemy.gd"
## The dummy of the test room: a straw target that takes every blow, tells CombatLab about it, and never
## dies. The straw targets of the dojo never move; this one is thrown by a blow just as a bandit is, so
## that a combo can be seen to keep its foe in range. How heavy it is: `weight` in enemies/lab_dummy.tres.
signal struck(hit: HitData)
## It stays this far inside the room (px).
const EDGE: float=40.0

func on_hit(hit: HitData) -> void:
	super(hit)
	# Every blow finds it whole again.
	health.restore()
	health.immune_left=health.invulnerability
	var thrown: float=hit.knockback/profile.weight
	velocity.x=hit.direction.x*thrown
	if is_on_floor() and profile.weight<=1.0: velocity.y=-thrown*hop
	struck.emit(hit)

## It slides to a stop and waits there.
func _dummy(delta: float) -> void:
	var slide: float=velocity.x
	super(delta)
	velocity.x=slide
	_brake(delta)
	position.x=clampf(position.x,EDGE,get_parent().room_size.x-EDGE)
