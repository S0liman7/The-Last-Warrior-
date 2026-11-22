extends Node2D
## A painted kanji that burns across the screen as a guardian's warning (Kurogane's 斬, "cut").
## The brush strokes are written over the warning time, so the last stroke lands exactly when
## the blow does: that is the moment to parry.
var character: String=""
var write_seconds: float=.8
var age: float=0.0
var active: bool=false

func flash(value: String,seconds: float) -> void:
	character=value
	write_seconds=maxf(.2,seconds)
	age=0.0
	active=true
	visible=true

func stop() -> void:
	active=false
	visible=false

func _process(delta: float) -> void:
	if not active: return
	age+=delta
	if age>write_seconds+.55:
		stop()
		return
	queue_redraw()

func _draw() -> void:
	if not active: return
	var reveal: float=clampf(age/write_seconds,0,1)
	var fade: float=1.0 if age<write_seconds+.2 else clampf(1.0-(age-write_seconds-.2)/.35,0,1)
	draw_rect(Rect2(0,0,1280,720),Color(.08,0,0,.32*fade))
	var size_value: float=300.0
	var at:=Vector2(640-size_value/2,330-size_value/2)
	if KanjiArt.has(character):
		KanjiArt.draw_char(self,character,at+Vector2(6,6),size_value,Color(0,0,0,.6*fade),22.0,reveal)
		KanjiArt.draw_char(self,character,at,size_value,Color(.86,.12,.1,fade),22.0,reveal)
	if reveal>=1.0:
		# The instant to parry: a white flash ring.
		var ring: float=clampf((age-write_seconds)/.2,0,1)
		draw_arc(Vector2(640,330),60+ring*220,0,TAU,48,Color(1,.95,.85,(1-ring)*fade),6)
