extends Area2D
## Enemy shot. A parry knocks it back the way it came, where it can strike its own side.
var motion: Vector2 = Vector2(180,0)
var wave: bool = false
## "orb", "wave", "arrow" or "ice_arrow".
var style: String = "orb"
var life: float = 0
var deflected: bool = false

func _ready() -> void:
	add_to_group("projectiles")
	if wave: style = "wave"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var collider := CollisionShape2D.new()
	if style=="wave":
		var shape := RectangleShape2D.new()
		shape.size = Vector2(38,22)
		collider.shape = shape
	elif style in ["arrow","ice_arrow"]:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(22,6)
		collider.shape = shape
		collider.rotation = motion.angle()
	else:
		var shape := CircleShape2D.new()
		shape.radius = 7
		collider.shape = shape
	add_child(collider)
	area_entered.connect(_on_area)
	body_entered.connect(func(_body: Node) -> void: queue_free())

func _physics_process(delta: float) -> void:
	life += delta
	position += motion*delta
	queue_redraw()
	if life > 7:
		queue_free()

func on_parried(_by: Node) -> void:
	deflected = true
	motion = -motion*1.35
	life = 5.5
	for child in get_children():
		if child is CollisionShape2D: child.set_deferred("rotation",motion.angle())
	# From now on it looks for enemy hurtboxes (layer 16) and terrain instead of the player.
	set_deferred("collision_mask",17)

func _on_area(area: Area2D) -> void:
	if not area is DeliveryHurtbox: return
	if deflected:
		if area.collision_layer & 16:
			var hit:=HitData.make(1,Vector2(signf(motion.x),0),null,false)
			hit.kind="deflect"
			area.take_hit(hit)
			queue_free()
		return
	var outcome: int = area.take_hit(HitData.make(1,Vector2(signf(motion.x),0),self,true))
	if outcome != HitData.Result.PARRIED:
		queue_free()

func _draw() -> void:
	if style in ["arrow","ice_arrow"]:
		# A shaft, a head and fletching, pointing along the flight.
		var ice: bool = style=="ice_arrow"
		draw_set_transform(Vector2.ZERO,motion.angle())
		if ice: draw_rect(Rect2(-26,-2,22,4),Color(.75,.92,1,.25))
		draw_rect(Rect2(-12,-1,22,2),Color("cfe9fb") if ice else Color("8a6a3c"))
		draw_colored_polygon(PackedVector2Array([Vector2(10,-3),Vector2(16,0),Vector2(10,3)]),Color("ffffff") if ice else Color("c9ccd3"))
		draw_colored_polygon(PackedVector2Array([Vector2(-12,-1),Vector2(-16,-4),Vector2(-9,-1)]),Color("e9e1cf"))
		draw_colored_polygon(PackedVector2Array([Vector2(-12,1),Vector2(-16,4),Vector2(-9,1)]),Color("e9e1cf"))
		if deflected: draw_rect(Rect2(-14,-3,30,6),Color(1,.95,.7,.35))
		draw_set_transform(Vector2.ZERO)
		return
	var color := Color("efbd83") if wave else Color("a3d8b2")
	if deflected: color = Color("fff1c2")
	DeliveryArt.glow(self,Vector2.ZERO,color,35,.16)
	if wave:
		DeliveryArt.line_polygon(self,PackedVector2Array([Vector2(-22,10),Vector2(-12,-1),Vector2(-5,-15),Vector2(2,-8),Vector2(10,-20),Vector2(20,10)]),Color("c68b65"),color)
	else:
		draw_circle(Vector2.ZERO,7,color)
		draw_circle(Vector2(-2,-2),3,Color("f1f0cf"))
		draw_line(Vector2.ZERO,-motion.normalized()*22,Color(color,.35),4,true)
