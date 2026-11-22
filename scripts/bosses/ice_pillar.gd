extends AnimatableBody2D
## An ice pillar raised by Yukiko: a marked spot glows, then a pillar rises out of the floor (a
## platform to stand on, or a wall in the way), stands for a few seconds, and sinks again.
@export var height: float=150.0
@export var width: float=44.0
@export var warning: float=.6
@export var stand: float=4.2
var age: float=0.0
var base_y: float=0.0
var sinking: bool=false

func _ready() -> void:
	add_to_group("ice_pillars")
	base_y=position.y
	collision_layer=512
	collision_mask=0
	sync_to_physics=true
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var collider:=CollisionShape2D.new()
	var box:=RectangleShape2D.new()
	box.size=Vector2(width,height)
	collider.shape=box
	collider.position=Vector2(0,height/2)
	add_child(collider)
	# Starts sunk inside the floor.
	position.y=base_y+2

func sink() -> void:
	sinking=true

func risen() -> float:
	return clampf((base_y+2-position.y)/height,0,1)

func _physics_process(delta: float) -> void:
	age+=delta
	var target: float=base_y+2
	if age>=warning and age<warning+stand and not sinking: target=base_y-height
	position.y=move_toward(position.y,target,(900 if target<position.y else 300)*delta)
	if (age>=warning+stand or sinking) and position.y>=base_y+1: queue_free()
	queue_redraw()

func _draw() -> void:
	if age<warning:
		var pulse: float=age/warning
		draw_rect(Rect2(-width/2,-2-(base_y-position.y),width,3),Color(.75,.92,1,.4+.5*pulse))
		return
	var shown: float=base_y+2-position.y
	draw_rect(Rect2(-width/2,0,width,shown),Color("9fd0ea"))
	draw_rect(Rect2(-width/2,0,width,4),Color("ffffff"))
	draw_rect(Rect2(-width/2+4,6,4,maxf(0,shown-10)),Color(1,1,1,.45))
	draw_rect(Rect2(width/2-6,6,3,maxf(0,shown-10)),Color("6fa6c8"))
