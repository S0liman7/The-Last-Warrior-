extends Control
## Soft edge vignette: a brief flush when the courier is hurt and a slow pulse on the
## last health seal. Purely presentational; it never blocks input or changes state.
var hit: float=0
var low: bool=false
var time: float=0
var drawn: float=0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,720)

func flash() -> void:
	hit=1

func strength() -> float:
	return maxf(hit*.8,(.36+.12*sin(time*4.2)) if low else 0.0)

func _process(delta: float) -> void:
	if get_tree().paused: return
	time+=delta
	hit=maxf(0,hit-delta*2.6)
	var value: float=strength()
	if value>0 or drawn>0: queue_redraw()
	drawn=value

func _draw() -> void:
	var value: float=strength()
	if value<=0: return
	var color:=Color("c9584f")
	for index in 14:
		var inset: float=index*7.0+3.5
		var weight: float=1-float(index)/14
		draw_rect(Rect2(inset,inset,1280-inset*2,720-inset*2),Color(color,value*weight*weight*.5),false,7)
