extends AnimatableBody2D
## A platform that eases back and forth between two points. "lantern" floats on a great paper
## lantern over the swamp water; "lift" is a plain wooden lift.
@export var destination: Vector2 = Vector2(200,0)
@export var dimensions: Vector2 = Vector2(150,22)
@export var travel_seconds: float = 4.0
@export var needs_power: bool = false
@export_enum("lift","lantern") var style: String = "lift"
var origin: Vector2
var clock: float = 0
var hold: float = 0
var recalling: bool = false

func _ready() -> void:
	origin = position
	collision_layer = 512
	collision_mask = 0
	sync_to_physics = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	var collider := CollisionShape2D.new()
	collider.position = dimensions/2
	collider.shape = shape
	add_child(collider)

func recall() -> void:
	# Smooth recall, not teleportation: passengers remain on a moving solid body.
	clock = 0
	hold = 1.7
	recalling = true
	Sound.play("lever")

func _physics_process(delta: float) -> void:
	if needs_power and not Progress.flags.has("works_power"):
		return
	if recalling:
		position = position.move_toward(origin,180*delta)
		if position.distance_to(origin)<1:
			recalling=false
		return
	if hold > 0:
		hold -= delta
		return
	clock += delta
	var weight := (1-cos(clock*PI/travel_seconds))/2
	position = origin.lerp(destination,weight)
	if style=="lantern": queue_redraw()

func _draw() -> void:
	if style=="lantern":
		var centre:=Vector2(dimensions.x/2,dimensions.y+30)
		var pulse: float=.5+.5*sin(clock*2.4)
		for ring in 4:
			draw_circle(centre,46-ring*9,Color(1,.7,.3,.035+ring*.02+pulse*.01))
		# The lantern: a paper drum with dark ribs and wooden caps.
		draw_rect(Rect2(centre-Vector2(20,26),Vector2(40,52)),Color("d8462f"))
		draw_rect(Rect2(centre-Vector2(16,26),Vector2(32,52)),Color("ef6a3a"))
		draw_rect(Rect2(centre-Vector2(9,22),Vector2(18,44)),Color("ffb15a"))
		for y in [-18,-8,2,12]:
			draw_rect(Rect2(centre+Vector2(-20,y),Vector2(40,2)),Color("8a2418"))
		draw_rect(Rect2(centre-Vector2(14,32),Vector2(28,6)),Color("2b1a12"))
		draw_rect(Rect2(centre+Vector2(-14,26),Vector2(28,6)),Color("2b1a12"))
		draw_rect(Rect2(centre+Vector2(-1,32),Vector2(2,10)),Color("e9c27a"))
		# The plank the ronin stands on, tied to the lantern's top.
		draw_rect(Rect2(Vector2.ZERO,dimensions),Color("6b4f2e"))
		draw_rect(Rect2(0,0,dimensions.x,3),Color("c79a5b"))
		draw_rect(Rect2(0,dimensions.y-3,dimensions.x,3),Color("3a2a18"))
		draw_rect(Rect2(dimensions.x/2-1,dimensions.y,2,4),Color("c9a46a"))
		return
	draw_rect(Rect2(Vector2.ZERO,dimensions),Color("5a4a3a"))
	draw_rect(Rect2(0,0,dimensions.x,4),Color("c9a46a"))
	for x in range(12,int(dimensions.x),24):
		draw_rect(Rect2(x,6,3,dimensions.y-8),Color("3a2e22"))
	draw_rect(Rect2(8,dimensions.y-3,dimensions.x-16,3),Color("231a12"))
