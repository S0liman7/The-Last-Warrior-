extends Node2D
## A kunai the ronin threw: it flies straight, cuts the first enemy it meets, or stays stuck in a
## wall for a moment. Uses the shared Hitbox, so guards block it like any light cut.
var motion:=Vector2(860,0)
var damage: int=1
var source: Node
var lifetime: float=.62
var age: float=0.0
## Seconds left in a wall, or -1 while it flies.
var stuck_left: float=-1.0
var hitbox: Hitbox

func _ready() -> void:
	add_to_group("player_projectiles")
	z_index=4
	rotation=motion.angle()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	hitbox=Hitbox.new()
	hitbox.target_mask=16
	add_child(hitbox)
	var hit:=HitData.make(damage,Vector2(signf(motion.x),0),source,false)
	hit.kind="skill"
	hit.knockback=70.0
	hit.stagger=4.0
	hitbox.activate(Vector2.ZERO,Vector2(28,12),hit)
	hitbox.landed.connect(_on_landed)

func _on_landed(area: Area2D,_hit: HitData,result: int) -> void:
	# An enemy that cannot be struck right now lets it pass.
	if result==HitData.Result.IGNORED: return
	if result==HitData.Result.HIT:
		if is_instance_valid(source) and source.has_method("on_skill_hit"): source.on_skill_hit(area)
	else: Sound.play("guard_block",-12,1.2)
	_sparks()
	hitbox.deactivate()
	queue_free()

func _physics_process(delta: float) -> void:
	age+=delta
	if stuck_left>=0:
		stuck_left-=delta
		if stuck_left<0: queue_free()
		queue_redraw()
		return
	var step: Vector2=motion*delta
	var ray:=PhysicsRayQueryParameters2D.create(global_position,global_position+step+motion.normalized()*10.0,1)
	var wall: Dictionary=get_world_2d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty():
		global_position=wall.position-motion.normalized()*7.0
		stuck_left=.8
		hitbox.deactivate()
		_sparks()
		Sound.play("guard_block",-18,1.5)
		return
	position+=step
	if age>=lifetime: queue_free()
	queue_redraw()

func _sparks() -> void:
	var room=get_parent()
	if room.get("fx")!=null: room.fx.burst(position,Color("fff1c2"),4,110)

func _draw() -> void:
	var fade: float=1.0 if stuck_left<0 else clampf(stuck_left/.3,0.0,1.0)
	if stuck_left<0:
		draw_line(Vector2(-46,0),Vector2(-10,0),Color(1,1,1,.22),1.0)
		draw_line(Vector2(-30,0),Vector2(-10,0),Color(1,1,1,.35),2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-2,-4),Vector2(11,0),Vector2(-2,4),Vector2(-4,0)]),Color(.08,.08,.11,fade))
	draw_colored_polygon(PackedVector2Array([Vector2(-1,-2.6),Vector2(9,0),Vector2(-1,0)]),Color(.92,.95,1.0,fade))
	draw_colored_polygon(PackedVector2Array([Vector2(-1,0),Vector2(9,0),Vector2(-1,2.6)]),Color(.62,.66,.74,fade))
	draw_line(Vector2(-9,0),Vector2(-3,0),Color(.42,.13,.13,fade),2.0)
	draw_arc(Vector2(-11,0),2.2,0,TAU,10,Color(.75,.78,.85,fade),1.2)
