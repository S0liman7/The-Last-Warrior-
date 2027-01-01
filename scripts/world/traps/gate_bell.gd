extends RoadTrap
## A small bell beside the road. Any blade that reaches it, a cut or a thrown kunai, makes it ring,
## and every gate of the same name opens for a while.
##   gate "a", seconds 4.0
var ringing: float=0.0
var swing: float=0.0

func build() -> void:
	add_to_group("aim_targets")
	answer_blades(Vector2(48,64),Vector2(0,4))

## Where a kunai aims.
func aim_point() -> Vector2: return position+Vector2(0,6)

func on_hit(hit: HitData) -> void:
	swing=signf(hit.direction.x) if hit.direction.x!=0 else 1.0
	ringing=float(opt("seconds",4.0))
	Sound.play("bell_ring",-9,1.25)
	if fx()!=null: fx().ring(position,Color("ffe1a1"),60,.5)
	room.open_gates(str(opt("gate","a")),ringing)

func tick(delta: float) -> void:
	ringing=maxf(0.0,ringing-delta)

func paint() -> void:
	for side: float in [-1.0,1.0]: post(side*34.0,-44)
	SceneryArt.piece(self,"bell_beam",Vector2(0,-40),land)
	var share: float=ringing/float(opt("seconds",4.0))
	SceneryArt.glow(self,Vector2(0,-6),64,Color(1,.86,.5,.12+.05*sin(clock*2.5)+.3*share))
	draw_set_transform(Vector2(0,-42),swing*sin(clock*13.0)*.32*share)
	SceneryArt.part(self,"chain",Vector2(-5,0),Rect2(0,0,5,5),land)
	SceneryArt.piece(self,"road_bell",Vector2(0,56),SceneryArt.BAMBOO)
	draw_set_transform(Vector2.ZERO)
	if share>0:
		# The ring of light runs out with the time the gate stays open.
		draw_arc(Vector2(0,-4),44,-PI*.5,-PI*.5+TAU*share,32,Color("ffe08a",.85),3)
	else: draw_arc(Vector2(0,-4),40+3*sin(clock*2.5),0,TAU,28,Color("ffe08a",.14),2)
