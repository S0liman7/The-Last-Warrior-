extends PlayerState
## Kunai (up + skill): a quick blade thrown at the nearest enemy ahead, on the ground or in the air.
const KUNAI:=preload("res://scripts/kunai.gd")
@export var release_at: float=.07
@export var recovery: float=.25
@export var speed: float=860.0
@export var damage: int=1
## He aims at an enemy up to this far away, and this far above or below the way he faces (radians).
@export var reach: float=520.0
@export var cone: float=.75
var thrown: bool=false

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	thrown=false
	p.pay("kunai")
	if p.input_x()!=0: p.facing=int(p.input_x())
	p.katana.deactivate()
	p.visual.play_anim(&"throw" if p.is_on_floor() else &"throw_air",true)

func physics_update(delta: float) -> void:
	var p=player
	if p.is_on_floor(): p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*delta)
	else: p.run(delta,.85,false)
	p.fall(delta)
	if not thrown:
		if elapsed>=release_at: _throw()
		return
	# Once the blade has left his hand, any other move may follow.
	if try_escapes(): return
	if p.can_ground_jump():
		machine.change("Jump")
		return
	if elapsed>=release_at+.08 and try_actions(not p.is_on_floor()): return
	if elapsed>=recovery: settle()

func _throw() -> void:
	var p=player
	thrown=true
	var from: Vector2=p.position+Vector2(p.facing*20,-38)
	var blade=KUNAI.new()
	blade.motion=aim_from(from)*speed
	blade.damage=p.power(damage*2 if Progress.mastered("kunai") else damage)
	blade.source=p
	blade.position=from
	p.get_parent().add_child(blade)
	Sound.play("kunai",-6,1.15)

## Straight ahead, or toward the nearest enemy or guardian he can see in front of him.
func aim_from(from: Vector2) -> Vector2:
	var p=player
	var best:=Vector2(p.facing,0)
	var nearest: float=reach
	var targets: Array=p.get_tree().get_nodes_in_group("enemies")
	var boss=p.get_parent().get("boss")
	if is_instance_valid(boss): targets.append(boss)
	for target in targets:
		if target.get("health")==null or target.health.dead or target.get_parent()!=p.get_parent(): continue
		if target.has_method("accepts_hit") and target.get("state")!="dormant" and not target.accepts_hit(): continue
		var way: Vector2=target.position+target.profile.body_center-from
		if way.x*p.facing<=0 or way.length()>=nearest or absf(way.angle_to(Vector2(p.facing,0)))>cone: continue
		var wall:=PhysicsRayQueryParameters2D.create(from,from+way,1)
		if not p.get_world_2d().direct_space_state.intersect_ray(wall).is_empty(): continue
		nearest=way.length()
		best=way.normalized()
	if nearest<reach: return best
	# Nobody there: a bell will do.
	for target in p.get_tree().get_nodes_in_group("aim_targets"):
		if target.get_parent()!=p.get_parent(): continue
		var way: Vector2=target.aim_point()-from
		if way.x*p.facing<=0 or way.length()>=nearest or absf(way.angle_to(Vector2(p.facing,0)))>cone: continue
		var wall:=PhysicsRayQueryParameters2D.create(from,from+way,1)
		if not p.get_world_2d().direct_space_state.intersect_ray(wall).is_empty(): continue
		nearest=way.length()
		best=way.normalized()
	return best

func part() -> String: return "recovery" if thrown else "startup"
