class_name DeliveryStrike
extends Area2D
## Shared active-only strike. Moving actors and posing never own HP.
@export var damage: int=1
## A strike no dash can pass through (see HitData.pierce).
var pierce: bool=false
var enabled: bool=false
## The ronin's cut has turned this blade: the swing goes on, but until the next one it harms nobody.
var turned: bool=false
var shape: RectangleShape2D
var collider: CollisionShape2D
var hit_ids: Array[int]=[]
var direction:=Vector2.RIGHT
func _ready() -> void:
	add_to_group("blades")
	collision_layer=0
	collision_mask=8
	monitoring=false
	monitorable=false
	shape=RectangleShape2D.new()
	collider=CollisionShape2D.new()
	collider.shape=shape
	collider.disabled=true
	add_child(collider)
func enable(center: Vector2,size_value: Vector2,knock_direction: Vector2) -> void:
	if not enabled: hit_ids.clear()
	enabled=true
	position=center
	shape.size=size_value
	direction=knock_direction
	# Deferred like disable(), so the two always apply in the order they were asked for.
	collider.set_deferred("disabled",false)
	collision_layer=64
func disable() -> void:
	enabled=false
	turned=false
	collision_layer=0
	# Deferred: a hit can end a strike from inside a physics callback.
	if is_instance_valid(collider): collider.set_deferred("disabled",true)
	hit_ids.clear()
## Whether his cut can cross it now: a blade in the middle of its swing, not a bite, not a rolling
## wheel, and not the one blow that has to be parried.
func crossable() -> bool:
	return enabled and not turned and not pierce and get_parent().has_method("swings_blade") and get_parent().swings_blade()

func box() -> Rect2:
	return Rect2(global_position-shape.size*.5,shape.size)

func _physics_process(_delta: float) -> void:
	if not enabled or turned: return
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=shape
	query.transform=global_transform
	query.collision_mask=8
	query.collide_with_areas=true
	query.collide_with_bodies=false
	for result in get_world_2d().direct_space_state.intersect_shape(query,8):
		var target=result.collider
		if target is DeliveryHurtbox and not hit_ids.has(target.get_instance_id()):
			# Passing the owner lets a parry stun the enemy that swung.
			var hit:=HitData.make(damage,direction,get_parent(),true)
			hit.pierce=pierce
			var outcome: int=target.take_hit(hit)
			if outcome==HitData.Result.CLASHED: return
			# An invulnerable target may still be struck later in the same swing; anything else counts once.
			if outcome!=HitData.Result.IGNORED: hit_ids.append(target.get_instance_id())
			if outcome==HitData.Result.PARRIED:
				disable()
				return
