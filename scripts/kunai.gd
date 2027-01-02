extends Node2D
## A kunai the ronin threw: it flies straight, cuts the first enemy it meets, or stays stuck in a
## wall for a moment. Uses the shared Hitbox, so guards block it like any light cut.
var motion:=Vector2(860,0)
var damage: float=1.0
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
	hit.thrown=true
	# Mastered in the Trial of the Silent Bell, no guard stops it.
	hit.sure=Progress.mastered("kunai")
	hit.knockback=70.0
	hit.stagger=4.0
	hitbox.activate(Vector2.ZERO,Vector2(28,12),hit)
	hitbox.landed.connect(_on_landed)

func _on_landed(area: Area2D,hit: HitData,result: int) -> void:
	# An enemy that cannot be struck right now lets it pass.
	if result==HitData.Result.IGNORED: return
	if result==HitData.Result.HIT:
		if is_instance_valid(source) and source.has_method("on_skill_hit"): source.on_skill_hit(area,hit)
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
		draw_line(Vector2(-50,0),Vector2(-16,0),Color(1,1,1,.22),1.0)
		draw_line(Vector2(-34,0),Vector2(-16,0),Color(1,1,1,.35),2.0)
	# The picture has its own cell for every direction; the node itself is turned.
	draw_set_transform(Vector2.ZERO,-rotation)
	BlowArt.aimed(self,"kunai",motion,Vector2.ZERO,0,Color(1,1,1,fade))
	draw_set_transform(Vector2.ZERO)
