extends RoadTrap
## A log on two ropes that swings across the road. Watch it once, then walk behind it; or dash
## through. In the castle it is a burning roof beam.
##   rope 200, arc .95 (radians each way), beat 2.6 (seconds there and back), size Vector2(112,26)
var angle: float=0.0
var speed: float=0.0
var bob:=Vector2.ZERO

func build() -> void:
	bob=_place(0.0)

func _place(at_clock: float) -> Vector2:
	var swing: float=float(opt("arc",.95))*sin(TAU*(at_clock/float(opt("beat",2.6))+float(opt("phase",0.0))))
	return Vector2(sin(swing),cos(swing))*float(opt("rope",200.0))

func tick(delta: float) -> void:
	var before: Vector2=bob
	bob=_place(clock)
	speed=(bob.x-before.x)/maxf(delta,.001)
	if signf(before.x)!=signf(bob.x): sound("heavy_swing",-20,.8,460.0)
	# At the end of its swing it hangs still for a moment, and hurts nobody.
	if absf(speed)<70.0: return
	var size: Vector2=opt("size",Vector2(112,26))
	if strike(Rect2(position+bob-size*.5,size).grow(-3),Vector2(signf(speed),0))>0: sound("impact",-8,.7)

func paint() -> void:
	var size: Vector2=opt("size",Vector2(112,26))
	var reach: float=sin(float(opt("arc",.95)))*float(opt("rope",200.0))+size.x*.5+22.0
	if room.data.get("view","open")=="interior":
		# Indoors the ropes come down from the rafters.
		for side: float in [-1.0,1.0]: Landmarks.rope(self,Vector2(side*size.x*.36,cord_top(side*size.x*.36)),Vector2(side*size.x*.36,0),2.0)
	else:
		for side: float in [-1.0,1.0]: post(side*reach,-14)
	beam(Vector2(-reach-14,-13),reach*2+28)
	for side: float in [-1.0,1.0]: Landmarks.rope(self,Vector2(side*size.x*.36,-3),bob+Vector2(side*size.x*.36,-size.y*.5),3.0)
	# The log, bound with iron; a pale trail behind it when it is fast.
	var foot: Vector2=bob+Vector2(0,17)
	if absf(speed)>260:
		for k in 2: SceneryArt.piece(self,"log",foot-Vector2(speed*.03*(k+1),0),land,Color(1,1,1,.22-.08*k))
	SceneryArt.piece(self,"log",foot,land)
	if region==4: SceneryArt.fire(self,bob-Vector2(0,size.y*.5-4),size.x-20,.42,4,clock)
