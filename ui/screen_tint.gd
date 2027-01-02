extends Control
## The edges of the screen. When the ronin is struck they go dark as ink; on his last health seal
## they glow red in a slow pulse. Purely presentational: it never blocks input or changes state.
const INK:=Color("0b0810")
const RED:=Color("c9584f")
## How dark the edges go (0..1), how far they reach into the picture (px), and how long they take to
## clear (seconds). Interface sets these from its Inspector group.
var darkness: float=.9
var reach: float=230.0
var clearing: float=.6
## They stay as dark as they are for this long, while the blow holds him still (s, as CombatFeel.hurt_stop).
var stays: float=.2
## 1 at the moment of the blow, falling to 0.
var hit: float=0
var stays_left: float=0
var low: bool=false
var time: float=0
var drawn: float=0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,720)

func flash() -> void:
	hit=1
	stays_left=stays

func pulse() -> float:
	return .36+.12*sin(time*4.2) if low else 0.0

func strength() -> float:
	return maxf(hit,pulse())

func _process(delta: float) -> void:
	if get_tree().paused: return
	time+=delta
	stays_left-=delta
	if stays_left<=0: hit=maxf(0,hit-delta/maxf(clearing,.01))
	var value: float=strength()
	if value>0 or drawn>0: queue_redraw()
	drawn=value

func _draw() -> void:
	if low: _edges(RED,pulse()*.5,86.0)
	if hit>0:
		# Two bands, so the dark is thick at the rim and thins out softly.
		_edges(INK,hit*darkness*.62,reach)
		_edges(INK,hit*darkness*.7,reach*.45)

## A frame around the screen that fades out inward.
func _edges(colour: Color,alpha: float,width: float) -> void:
	var inner:=Rect2(Vector2.ZERO,size).grow_individual(-width,-width*.72,-width,-width*.72)
	var out: Array[Vector2]=[Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]
	var into: Array[Vector2]=[inner.position,Vector2(inner.end.x,inner.position.y),inner.end,Vector2(inner.position.x,inner.end.y)]
	var dark:=Color(colour,alpha)
	var clear:=Color(colour,0.0)
	for side in 4:
		var next: int=(side+1)%4
		draw_primitive([out[side],out[next],into[next],into[side]],[dark,dark,clear,clear],[])
