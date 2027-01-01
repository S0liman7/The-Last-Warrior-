extends RoadTrap
## A crack that breathes fire: marsh fire in the swamp, frost on the pass, flames in the castle. It
## glows and hisses first.
##   dir Vector2(0,-1), reach 130, width 34, beat 3.0, on 1.1 (seconds it burns), warn .55
var burning: bool=false
var warming: bool=false

func _time() -> float: return rhythm(float(opt("beat",3.0)))*float(opt("beat",3.0))

func tick(_delta: float) -> void:
	var beat: float=float(opt("beat",3.0))
	var now: float=_time()
	var was: bool=burning
	var warned: bool=warming
	burning=now<float(opt("on",1.1))
	warming=not burning and now>beat-float(opt("warn",.55))
	if burning and not was: sound("fire_burst",-17,1.2 if region!=3 else 1.7,520.0)
	if warming and not warned: sound("breath",-22,1.3,420.0)
	if burning and now>.05: strike(area(),_push())

func _dir() -> Vector2: return Vector2(opt("dir",Vector2.UP)).normalized()

func _push() -> Vector2:
	if absf(_dir().x)>.5: return Vector2(_dir().x,0)
	var p=ronin()
	return Vector2(signf(p.position.x-position.x) if p!=null and p.position.x!=position.x else 1.0,0)

## The room's rectangle the fire fills.
func area() -> Rect2:
	var reach: float=float(opt("reach",130.0))-8.0
	var half: float=float(opt("width",34.0))*.5-5.0
	var dir: Vector2=_dir()
	if absf(dir.x)>.5: return Rect2(position.x if dir.x>0 else position.x-reach,position.y-half,reach,half*2)
	return Rect2(position.x-half,position.y if dir.y>0 else position.y-reach,half*2,reach)

## Which row of the painted jets belongs to a land: flames, marsh fire, frost.
const ROW: Array[int]=[0,0,1,2,0]
const LIGHT: Array[Color]=[Color(1,.55,.2),Color(.3,.85,.9),Color(.75,.92,1)]
const CELL:=Vector2(28,64)

func paint() -> void:
	var row: int=ROW[clampi(region,0,SceneryArt.CASTLE)]
	var hot: Color=LIGHT[row]
	var width: float=float(opt("width",34.0))
	draw_set_transform(Vector2.ZERO,_dir().angle()+PI*.5)
	var glow: float=.9 if burning else .3+.6*absf(sin(clock*20)) if warming else .16+.06*sin(clock*2)
	SceneryArt.glow(self,Vector2(0,-4),width*1.5,Color(hot,glow*.6))
	if burning:
		var reach: float=float(opt("reach",130.0))
		var age: float=_time()
		var full: float=minf(1.0,age*9.0)*clampf((float(opt("on",1.1))-age)*8.0,.25,1.0)
		var high: float=reach*full*1.04
		SceneryArt.glow(self,Vector2(0,-high*.5),high*.75,Color(hot,.34))
		draw_texture_rect_region(SceneryArt.ART.jet,Rect2(-width*.82,-high,width*1.64,high),Rect2(Vector2(int(clock*20.0)%4,row)*CELL,CELL))
	SceneryArt.piece(self,"jet_mouth",Vector2(0,4),land)
	draw_rect(Rect2(-width*.5+2,0,width-4,2),Color(hot.lightened(.3),glow))
	if warming:
		for k in 5:
			var rise: float=fposmod(clock*2.6+k*.27,1.0)
			draw_rect(Rect2(Vector2(-width*.4+k*width*.2,-8-rise*38).snapped(Vector2(2,2)),Vector2(4,4) if rise<.4 else Vector2(2,2)),Color(hot.lightened(.4),1.0-rise))
	draw_set_transform(Vector2.ZERO)
