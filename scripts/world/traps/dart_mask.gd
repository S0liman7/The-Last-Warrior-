extends RoadTrap
## A carved mask that spits a dart in a steady rhythm. Its eyes burn before every shot. The dart is
## an arrow like any other: jump it, dash through it, or parry it back.
##   dir Vector2(-1,0), beat 2.4, speed 430, warn .5
var shots: int=0
var last: float=0.0

func build() -> void:
	last=rhythm(float(opt("beat",2.4)))

func tick(_delta: float) -> void:
	var now: float=rhythm(float(opt("beat",2.4)))
	if now<last and _awake(): _shoot()
	last=now

## It sleeps while nobody is near enough to see where the darts come from.
func _awake() -> bool:
	var p=ronin()
	return p!=null and absf(p.position.x-position.x)<860.0 and absf(p.position.y-position.y)<420.0

func _shoot() -> void:
	var dir: Vector2=Vector2(opt("dir",Vector2.LEFT)).normalized()
	shots+=1
	room.spawn_shot({"at":position+dir*20.0,"motion":dir*float(opt("speed",430.0)),"style":"ice_arrow" if region==3 else "arrow"})
	sound("bow_release",-15,1.15)
	if fx()!=null: fx().dust(position+dir*18.0,-dir.x,2,.6)

func heat() -> float:
	var beat: float=float(opt("beat",2.4))
	return clampf(1.0-(1.0-rhythm(beat))*beat/float(opt("warn",.5)),0.0,1.0) if _awake() else 0.0

## The painted faces look to the left; each is one column. Where its eyes and its mouth are (px).
const FACE:=Vector2(22,34)
const EYES: Array[Vector2]=[Vector2(-14,-6),Vector2(4,-6)]

func paint() -> void:
	var dir: Vector2=Vector2(opt("dir",Vector2.LEFT)).normalized()
	if not bool(opt("wall",false)): post(0,14)
	var hot: float=heat()
	draw_set_transform(Vector2.ZERO,0.0 if absf(dir.x)>.5 else PI*.5*signf(dir.y),Vector2(-1.0 if dir.x>.5 else 1.0,1))
	SceneryArt.part(self,"masks",Vector2(-22,-38),Rect2(clampi(region,0,SceneryArt.CASTLE)*FACE.x,0,FACE.x,FACE.y),land)
	for eye in EYES:
		draw_rect(Rect2(eye+Vector2(2,2),Vector2(6,2)),Color("ff5a2e").lerp(Color("ffe08a"),hot) if hot>0 else Color("6a2a22"))
		if hot>0: SceneryArt.glow(self,eye+Vector2(5,3),14+8*hot,Color(1,.5,.2,.5*hot))
	draw_set_transform(Vector2.ZERO)
	if hot>0:
		SceneryArt.glow(self,dir*18.0+Vector2(0,14)*absf(dir.x),20+16*hot,Color(1,.65,.3,.3+.6*hot))
