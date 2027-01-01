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
	add_to_group("blades")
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

## His blade can cut an arrow or a ghost light out of the air; a wave along the ground it cannot.
func crossable() -> bool:
	return style!="wave" and not deflected and not is_queued_for_deletion()

func box() -> Rect2:
	return Rect2(global_position-Vector2(9,9),Vector2(18,18))

## The box in which it strikes.
func danger_box() -> Rect2:
	for child in get_children(): if child is CollisionShape2D: return child.global_transform*child.shape.get_rect()
	return Rect2()

func cut_down() -> void:
	var fx=get_parent().get("fx")
	if fx!=null:
		if style=="orb": fx.burst(position,Color("a3d8b2"),9,130)
		else: fx.halves(position,motion.normalized(),Color("d8f1ff") if style=="ice_arrow" else Color("e0bd84"),16.0)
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
	if not area is DeliveryHurtbox or is_queued_for_deletion(): return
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

## Painted by tools/generate_missile_art.gd: one cell for every direction, golden after a parry.
func _draw() -> void:
	if style in ["arrow","ice_arrow"]:
		var back: Vector2=-motion.normalized()
		draw_line(back*18,back*34,Color(.75,.92,1,.4) if style=="ice_arrow" else Color(1,1,1,.22),2)
		BlowArt.aimed(self,style,motion,Vector2.ZERO,1 if deflected else 0)
	elif style=="wave": BlowArt.draw(self,"stone_low",int(life*13.0),Vector2(0,11),signf(motion.x))
	else: BlowArt.draw(self,"foxfire",int(life*13.0),Vector2.ZERO,1.0,Color(1.4,1.2,.9) if deflected else Color.WHITE)
