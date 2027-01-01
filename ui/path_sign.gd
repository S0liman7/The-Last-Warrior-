extends Node2D
## The painted sign of a path on the "Choose your path" page: its kanji in a brushed circle.
var character: String="浪"
var colour:=Color("e9bd80")
var reveal: float=0.0

func _process(delta: float) -> void:
	if reveal>=1.0: return
	reveal=minf(1.0,reveal+delta*1.6)
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO,58,Color(.03,.04,.06,.9))
	draw_arc(Vector2.ZERO,56,-PI*.42,-PI*.42+TAU*.94*reveal,64,Color(colour,.85),4.0)
	KanjiArt.draw_char(self,character,Vector2(-33,-34),66,colour,7.0,reveal)
