extends RoadTrap
## Ice (or, in the castle, a burning rafter; in the temple, a loose roof stone) that hangs over the
## road. It trembles when somebody walks under it, then falls, and has grown back a while later.
##   long 46, wide 24, wait .5 (seconds it trembles), again 3.6
var state: String="hang"
var since: float=0.0
var drop: float=0.0
var speed: float=0.0
var ground: float=640.0

func build() -> void:
	ground=minf(Scenery.ground_below(room.data,position+Vector2(0,float(opt("long",46.0))+2.0)),room.room_size.y+60.0)-position.y

func tick(delta: float) -> void:
	since+=delta
	var long: float=float(opt("long",46.0))
	match state:
		"hang":
			var p=ronin()
			if p!=null and absf(p.position.x-position.x)<float(opt("wide",24.0))*.5+34.0 and p.position.y>position.y+long and p.position.y<position.y+520.0:
				_to("shake")
				sound("stone_crack",-14,1.5)
		"shake":
			if since>=float(opt("wait",.5)): _to("fall")
		"fall":
			speed=minf(900.0,speed+1900.0*delta)
			drop+=speed*delta
			var hit: int=strike(Rect2(position.x-float(opt("wide",24.0))*.4,position.y+drop,float(opt("wide",24.0))*.8,long),Vector2(1,0) if fposmod(position.x,2.0)<1.0 else Vector2(-1,0))
			if hit>0 or drop+long>=ground: _break()
		"gone":
			if since>=float(opt("again",3.6)): _to("grow")
		"grow":
			if since>=.8: _to("hang")

func _to(next: String) -> void:
	state=next
	since=0.0
	if next in ["fall","hang"]: drop=0.0; speed=0.0

func _break() -> void:
	sound("stone_crack",-9,1.7 if region==3 else .8)
	if fx()!=null:
		fx().burst(position+Vector2(0,minf(drop+float(opt("long",46.0)),ground)-6),_colour(),14,190)
		fx().dust(position+Vector2(0,ground),0,4,.9)
	_to("gone")

func _colour() -> Color:
	return Color("cfe9fb") if region==3 else Color("ff8b3e") if region==4 else Color("8a8690")

func paint() -> void:
	if state=="gone": return
	var long: float=float(opt("long",46.0))*(clampf(since/.8,0.0,1.0) if state=="grow" else 1.0)
	var wide: float=float(opt("wide",24.0))
	var at:=Vector2(sin(since*70.0)*2.0 if state=="shake" else 0.0,drop)
	var art: Texture2D=SceneryArt.ART["drop_ice" if region==3 else "drop_beam" if region==4 else "drop_stone"]
	if region==4: SceneryArt.glow(self,at+Vector2(0,long),38,Color(1,.5,.16,.4+.08*sin(clock*9.0)))
	draw_texture_rect(art,Rect2(at.round()-Vector2(wide*.62,2),Vector2(wide*1.24,long+2)),false,SceneryArt.TINT[land])
	if state=="shake":
		# Where it will come down, and dust that is already falling.
		draw_colored_polygon(PackedVector2Array([Vector2(-3,ground-2),Vector2(3,ground-2),Vector2(wide*.5,ground),Vector2(-wide*.5,ground)]),Color(1,.4,.3,.6))
		for k in 5:
			var fall: float=fposmod(since*2.4+k*.23,1.0)
			draw_rect(Rect2(Vector2(sin(k*2.4)*wide*.5,fall*70.0).snapped(Vector2(2,2)),Vector2(2,2)),Color(_colour(),1.0-fall))
