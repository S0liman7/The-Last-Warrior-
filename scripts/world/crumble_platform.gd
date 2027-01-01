extends StaticBody2D
## A floor that gives way: rotten bamboo, a loose temple stone, wet planks, thin ice or burnt wood,
## by region. It shakes for `warning` seconds after the ronin lands on it, drops away, and is whole
## again `respawn` seconds later.
## What it is made of: [body, upper edge, lower edge, the light in its cracks].
const MADE_OF: Array=[[Color("5c6b35"),Color("9cbf5e"),Color("2e3a1a"),Color("e9f2b0")],[Color("66626e"),Color("a09ca8"),Color("34313b"),Color("f4c88b")],
	[Color("4e3c28"),Color("8a6a3c"),Color("20180f"),Color("a8f0e0")],[Color("8dbfdc"),Color("ffffff"),Color("4f86a8"),Color("ffffff")],
	[Color("2c1d18"),Color("5a3a2c"),Color("120a08"),Color("ff6b1b")]]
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
	GroundArt.prepare(self)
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
	var stuff: Array=MADE_OF[clampi(region,0,MADE_OF.size()-1)]
	if state=="fallen":
		# Falling pieces, then a faint outline where the floor will return.
		if drop<500:
			for k in 4:
				var piece:=Rect2(k*dimensions.x/4+2,drop*(1+k*.15),dimensions.x/4-4,dimensions.y-6)
				draw_set_transform(piece.get_center(),drop*.002*(1 if k%2 else -1))
				GroundArt.broken(self,region,Rect2(Vector2(piece.position.x,0),piece.size),-piece.size*.5,Color(1,1,1,clampf(1-drop/500,0,1)))
			draw_set_transform(Vector2.ZERO)
		if clock>respawn-.8: draw_rect(Rect2(Vector2.ZERO,dimensions),Color(stuff[3],.25),false,1.0)
		return
	var shake:=Vector2.ZERO
	if state=="shaking": shake=Vector2(sin(clock*90)*2,0).round()
	GroundArt.broken(self,region,Rect2(Vector2.ZERO,dimensions),shake)
	# Cracks glow brighter as the floor is about to go.
	var heat: float=clampf(clock/warning,0,1) if state=="shaking" else .25
	GroundArt.cracks(self,dimensions,shake,Color(stuff[3],.45+heat*.55))
	if state=="shaking":
		# A floor about to go glows from below and spits embers: unmistakable, not subtle.
		var pulse: float=.5+.5*sin(clock*30)
		draw_rect(Rect2(shake,dimensions),Color(1,.42,.12,(.18+.25*heat)*pulse) if region==4 else Color(1,1,.9,(.14+.2*heat)*pulse))
		draw_rect(Rect2(shake+Vector2(0,-3),Vector2(dimensions.x,3)),Color(1,.75,.35,.6+.4*pulse))
		for k in 6:
			var rise: float=fposmod(clock*2.2+k*.17,1.0)
			draw_rect(Rect2(shake+Vector2(10+k*dimensions.x/6,-6-rise*26 if region==4 else dimensions.y+rise*26),Vector2(3,3)),Color(stuff[1] if region!=4 else Color(1,.6,.2),1-rise))
