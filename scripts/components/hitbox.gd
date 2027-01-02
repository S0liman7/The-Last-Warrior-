class_name Hitbox
extends Area2D
## A shared attack area used by the player's katana, the wave of a Wind Blade and, over time, enemies
## and bosses. It is harmless until activate() and checks its current shape every physics
## frame, striking each hurtbox at most once per activation.
signal landed(hurtbox: Area2D,hit: HitData,result: int)
## It met other blades: swords in the middle of a swing, or arrows in the air. Everything of that
## kind is in the "blades" group and answers crossable() and box().
signal crossed(blades: Array)
## Whether it can meet other blades at all: the katana does, a kunai or a Wind Blade does not.
@export var meets_blades: bool=false
## Physics layer bits of the hurtboxes it may strike: 16 = enemies and bosses, 8 = the player.
@export_flags_2d_physics var target_mask: int=16
var active: bool=false
var hit: HitData
var shape:=RectangleShape2D.new()
var collider:=CollisionShape2D.new()
var struck: Array[int]=[]
## A longer blade (the Long Reed omamori): the box grows by this much, out from the middle of his body.
var reach: float=1.0
const HEART:=Vector2(0,-28)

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
	position=HEART+(center-HEART)*reach if reach!=1.0 else center
	shape.size=size*reach
	collider.set_deferred("disabled",false)

func deactivate() -> void:
	active=false
	struck.clear()
	# Deferred, because an arrow can end his swing from inside a physics callback. The strikes come
	# from the query below; the collider only shows the area in the editor's debug view.
	if is_instance_valid(collider): collider.set_deferred("disabled",true)

## Those it has struck in this swing.
func victims() -> Array:
	return struck.filter(is_instance_id_valid).map(func(id: int) -> Node: return instance_from_id(id).get_parent())

## The part of the world it covers now.
func box() -> Rect2:
	return Rect2(global_position-shape.size*.5,shape.size)

## Where it met a hurtbox or another blade: the middle of what the two boxes share.
func contact(area: Area2D) -> Vector2:
	var mine:=box()
	var theirs:=box_of(area)
	return mine.intersection(theirs).get_center() if mine.intersects(theirs) else theirs.get_center()

## The part of the world a hurtbox or a blade covers.
static func box_of(area: Area2D) -> Rect2:
	for child in area.get_children():
		if child is CollisionShape2D and child.shape is RectangleShape2D: return Rect2(child.global_position-child.shape.size*.5,child.shape.size)
	return Rect2(area.global_position,Vector2.ZERO)

func _physics_process(_delta: float) -> void:
	if not active or hit==null: return
	if meets_blades:
		# Blades come before bodies: whoever puts his sword in the way is not cut by this one.
		var met: Array=get_tree().get_nodes_in_group("blades").filter(func(blade) -> bool: return blade.crossable() and box().intersects(blade.box()))
		if not met.is_empty(): crossed.emit(met)
		if not active: return
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=shape
	query.transform=global_transform
	query.collision_mask=target_mask
	query.collide_with_areas=true
	query.collide_with_bodies=false
	for result in get_world_2d().direct_space_state.intersect_shape(query,16):
		if result.collider is DeliveryHurtbox: strike(result.collider)

## One blow on one hurtbox, at most once in each swing. (The Dash Slash calls it for those who have left the
## box since he passed them.)
func strike(area: DeliveryHurtbox) -> void:
	if struck.has(area.get_instance_id()): return
	# (For a moment after every blow a foe is safe. Some blows wait for the end of it.)
	if hit.patient and area.health!=null and area.health.immune_left>0.0: return
	struck.append(area.get_instance_id())
	if hit.outward: hit.direction=Vector2(1.0 if area.global_position.x>=global_position.x else -1.0,0)
	var outcome: int=area.take_hit(hit)
	landed.emit(area,hit,outcome)
