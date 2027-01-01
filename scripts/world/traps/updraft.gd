extends RoadTrap
## A column of rising air: warm air over the fires, wind up a cliff. It lifts him only under the open
## umbrella (Lantern Drift).
##   size Vector2(130,460) from its upper left corner, lift 250 (px/s upward)
var streaks: Array[Vector3]=[]

func build() -> void:
	z_index=2
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(position.x)*31+int(position.y)
	var size: Vector2=opt("size",Vector2(130,460))
	for k in int(size.x*size.y/4200.0): streaks.append(Vector3(rng.randf()*size.x,rng.randf()*size.y,rng.randf_range(.7,1.3)))
	room.updrafts.append([Rect2(position,size),float(opt("lift",250.0))])

func on_screen(_margin: float=0.0) -> bool:
	var size: Vector2=opt("size",Vector2(130,460))
	return get_viewport_rect().grow(60).intersects(Rect2(get_global_transform_with_canvas().origin,size))

func paint() -> void:
	var size: Vector2=opt("size",Vector2(130,460))
	var tint: Color=Color("ffb27a") if region==4 else Color("eaf6ff")
	for k in 4:
		var inset: float=k*size.x*.1
		draw_rect(Rect2(inset,0,size.x-inset*2,size.y),Color(tint,.022))
	for streak in streaks:
		var y: float=fposmod(streak.y-clock*300.0*streak.z,size.y)
		var fade: float=minf(1.0,minf(y,size.y-y)/90.0)
		var x: float=streak.x+sin(y*.018+streak.x)*7.0
		draw_line(Vector2(x,y),Vector2(x+sin(y*.018+streak.x+.3)*3.0,y+26.0*streak.z),Color(tint,.42*fade),1.5)
	# Arrows of light at the foot say which way it goes.
	for k in 3:
		var rise: float=fposmod(clock*.8+k/3.0,1.0)
		var at:=Vector2(size.x*.5,size.y-30-rise*110)
		draw_polyline(PackedVector2Array([at+Vector2(-12,8),at,at+Vector2(12,8)]),Color(tint,.5*(1.0-rise)),2.5)
