class_name Hitbox
extends Area2D
## A shared attack area used by the player's katana, the Spirit Slash and, over time, enemies
## and bosses. It is harmless until activate() and checks its current shape every physics
## frame, striking each hurtbox at most once per activation.
signal landed(hurtbox: Area2D,hit: HitData,result: int)
## Physics layer bits of the hurtboxes it may strike: 16 = enemies and bosses, 8 = the player.
@export_flags_2d_physics var target_mask: int=16
var active: bool=false
var hit: HitData
var shape:=RectangleShape2D.new()
var collider:=CollisionShape2D.new()
var struck: Array[int]=[]

func _ready() -> void:
	collision_layer=0
	collision_mask=0
	monitoring=false
	monitorable=false
	collider.shape=shape
	collider.disabled=true
	add_child(collider)

func activate(center: Vector2,size: Vector2,data: HitData) -> void:
	# A new activation (a new swing) may strike the same targets again.
	if not active: struck.clear()
	active=true
	hit=data
	position=center
	shape.size=size
	collider.set_deferred("disabled",false)

func deactivate() -> void:
	active=false
	struck.clear()
	# Deferred, because an arrow can end his swing from inside a physics callback. The strikes come
	# from the query below; the collider only shows the area in the editor's debug view.
	if is_instance_valid(collider): collider.set_deferred("disabled",true)

func _physics_process(_delta: float) -> void:
	if not active or hit==null: return
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=shape
	query.transform=global_transform
	query.collision_mask=target_mask
	query.collide_with_areas=true
	query.collide_with_bodies=false
	for result in get_world_2d().direct_space_state.intersect_shape(query,16):
		var area=result.collider
		if not area is DeliveryHurtbox or struck.has(area.get_instance_id()): continue
		struck.append(area.get_instance_id())
		var outcome: int=area.take_hit(hit)
		landed.emit(area,hit,outcome)
