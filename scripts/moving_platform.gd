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
			draw_circle(centre,62-ring*12,Color(1,.7,.3,.035+ring*.02+pulse*.01))
		# The great paper lantern, and the planks the ronin stands on, tied to its top.
		var lamp: Vector2=GroundArt.LANTERN.get_size()*GroundArt.DOT
		draw_texture_rect(GroundArt.LANTERN,Rect2(Vector2(dimensions.x/2-lamp.x/2,dimensions.y-4),lamp),false,Color(1,1,1).darkened(.08*(1-pulse)))
		GroundArt.planks(self,dimensions)
		return
	GroundArt.planks(self,dimensions)
