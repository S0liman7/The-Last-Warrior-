extends StaticBody2D
## A burnt floor that gives way: it shakes for `warning` seconds after the ronin lands on it,
## drops away, and is whole again `respawn` seconds later.
@export var dimensions:=Vector2(130,24)
@export var region: int=4
@export var warning: float=0.5
@export var respawn: float=3.5
## Manual floors ignore the ronin's feet and fall only when collapse() is called (a guardian).
@export var manual: bool=false
var collider: CollisionShape2D
var sensor: Area2D
## "solid", "shaking", "fallen".
var state: String="solid"
var clock: float=0.0
var drop: float=0.0

func _ready() -> void:
	add_to_group("crumble_floors")
	collision_layer=1
	collision_mask=0
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	collider=CollisionShape2D.new()
	var shape:=RectangleShape2D.new()
	shape.size=dimensions
	collider.position=dimensions/2
	collider.shape=shape
	add_child(collider)
	# A thin sensor just above the top notices the ronin's feet.
	sensor=Area2D.new()
	sensor.collision_layer=0
	sensor.collision_mask=2
	var feet:=CollisionShape2D.new()
	var strip:=RectangleShape2D.new()
	strip.size=Vector2(dimensions.x-4,6)
	feet.position=Vector2(dimensions.x/2,-3)
	feet.shape=strip
	sensor.add_child(feet)
	add_child(sensor)

func _physics_process(delta: float) -> void:
	clock+=delta
	match state:
		"solid":
			for body in ([] if manual else sensor.get_overlapping_bodies()):
				if body.is_in_group("player") and body.is_on_floor():
					state="shaking"
					clock=0.0
					Sound.play("crumble",-12)
					break
		"shaking":
			if clock>=warning:
				state="fallen"
				clock=0.0
				collider.set_deferred("disabled",true)
				var room=get_parent()
				if room.get("fx")!=null: room.fx.dust(global_position+Vector2(dimensions.x/2,dimensions.y),0,8,1.2)
		"fallen":
			drop+=delta*420
			if clock>=respawn:
				state="solid"
				clock=0.0
				drop=0.0
				collider.set_deferred("disabled",false)
	queue_redraw()

func is_solid() -> bool:
	return state!="fallen"

## Starts the warning shake now; the floor stays down for `seconds`.
func collapse(seconds: float) -> void:
	if state!="solid": return
	state="shaking"
	clock=0.0
	warning=.7
	respawn=seconds
	Sound.play("crumble",-8)

## Whole again at once (the guardian has fallen).
func restore() -> void:
	state="solid"
	clock=0.0
	drop=0.0
	collider.set_deferred("disabled",false)

func _draw() -> void:
	var p: Dictionary=RoninWorld.region(region)
	if state=="fallen":
		# Falling pieces, then a faint outline where the floor will return.
		if drop<500:
			for k in 4:
				var piece:=Rect2(k*dimensions.x/4+2,drop*(1+k*.15),dimensions.x/4-4,dimensions.y-6)
				draw_rect(piece,Color("2c1d18",clampf(1-drop/500,0,1)))
		if clock>respawn-.8: draw_rect(Rect2(Vector2.ZERO,dimensions),Color(p.accent,.25),false,1.0)
		return
	var shake:=Vector2.ZERO
	if state=="shaking": shake=Vector2(sin(clock*90)*2,0).round()
	draw_rect(Rect2(shake,dimensions),Color("2c1d18"))
	draw_rect(Rect2(shake,Vector2(dimensions.x,3)),Color("5a3a2c"))
	# Cracks glow brighter as the floor is about to go.
	var heat: float=clampf(clock/warning,0,1) if state=="shaking" else .25
	for x in range(12,int(dimensions.x)-8,26):
		draw_rect(Rect2(shake+Vector2(x,5),Vector2(2,dimensions.y-9)),Color(p.accent,.4+heat*.6))
		draw_rect(Rect2(shake+Vector2(x-6,10),Vector2(8,1)),Color(p.edge,.3+heat*.7))
	draw_rect(Rect2(shake+Vector2(0,dimensions.y-3),Vector2(dimensions.x,3)),Color("120a08"))
	if state=="shaking":
		# A floor about to go glows from below and spits embers: unmistakable, not subtle.
		var pulse: float=.5+.5*sin(clock*30)
		draw_rect(Rect2(shake,dimensions),Color(1,.42,.12,(.18+.25*heat)*pulse))
		draw_rect(Rect2(shake+Vector2(0,-3),Vector2(dimensions.x,3)),Color(1,.75,.35,.6+.4*pulse))
		for k in 6:
			var rise: float=fposmod(clock*2.2+k*.17,1.0)
			draw_rect(Rect2(shake+Vector2(10+k*dimensions.x/6,-6-rise*26),Vector2(3,3)),Color(1,.6,.2,1-rise))
