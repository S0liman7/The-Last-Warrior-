extends Node2D
## The arrows over somebody who reels: he can be launched now, and only now. Guardians carry it while
## their stagger bar is full, the named thieves of the road after a parry or an Iaido Strike that opened them.
## How far over its head, how far the arrows climb (px), and how often they do in a second.
@export var high: float=46.0
@export var climb: float=20.0
@export var pace: float=1.5
## One arrow, the tip at the top.
const ARROW: Array[Vector2]=[Vector2(0,-5),Vector2(10,5),Vector2(10,10),Vector2(0,0),Vector2(-10,10),Vector2(-10,5)]
var foe
var age: float=0.0

func _ready() -> void:
	foe=get_parent()
	z_index=6
	position=Vector2(0,foe.profile.body_center.y-foe.profile.body_size.y*.5-high)

func _process(delta: float) -> void:
	var now: bool=foe.can_be_launched()
	age=age+delta if now else 0.0
	if now or visible:
		visible=now
		queue_redraw()

func _draw() -> void:
	if not foe.can_be_launched(): return
	for k in 2:
		var part: float=fposmod(age*pace+k*.5,1.0)
		var at:=Vector2(0,(.5-part)*climb)
		var shown: float=sin(part*PI)
		for dark: bool in [true,false]:
			var points:=PackedVector2Array()
			for corner: Vector2 in ARROW: points.append(at+corner*(1.0 if not dark else 1.18)+(Vector2(0,-.5) if dark else Vector2.ZERO))
			draw_colored_polygon(points,Color(Color("1a1014") if dark else Color("fff1c2"),shown))
