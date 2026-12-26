extends Node2D
## The title screen's stage in front of the bamboo backdrop: a five-tiered pagoda against the
## moon, a stone lantern beside the old ronin, and cherry petals drifting across.
var time: float=0

func _process(delta: float) -> void:
	time+=delta
	queue_redraw()

func _draw() -> void:
	_pagoda(Vector2(850,700))
	# The path the ronin stands on.
	draw_rect(Rect2(0,610,700,110),Color("2f3b3a"))
	draw_rect(Rect2(0,610,700,5),Color("c9b48a"))
	for x in range(10,700,46): draw_rect(Rect2(x,622+(x/46%2)*14,26,4),Color("3d4b48"))
	_stone_lantern(Vector2(575,610))
	# Cherry petals.
	for i in 22:
		# Blown the same way as the leaves and the old ronin's scarf.
		var x: float=fposmod(i*71.0-time*26,1320)-20
		var y: float=fposmod(60+i*37.0+time*(14+(i%4)*5),640)
		var spin: float=sin(time*2+i)*3
		draw_colored_polygon(PackedVector2Array([Vector2(x,y-3),Vector2(x+3+spin*.3,y),Vector2(x,y+3),Vector2(x-3-spin*.3,y)]),Color("f2b8c6",.55))

func _pagoda(base: Vector2) -> void:
	var wood:=Color("3a1f1c")
	var roof:=Color("1c1a22")
	var trim:=Color("c9a35c")
	var glow:=Color("ffc76a")
	draw_rect(Rect2(base.x-100,base.y-90,200,90),Color("2a2a30"))
	draw_rect(Rect2(base.x-112,base.y-96,224,8),Color("3a3a42"))
	var y: float=base.y-96
	for tier in 5:
		var w: float=150-tier*20
		var h: float=78-tier*6
		# Walls with lit windows.
		draw_rect(Rect2(base.x-w*.5,y-h,w,h),wood)
		for k in 3:
			var lit: float=.45+.35*sin(time*1.3+tier*1.7+k)
			draw_rect(Rect2(base.x-w*.3+k*w*.3-6,y-h*.62,12,h*.36),Color(glow,lit))
		draw_rect(Rect2(base.x-w*.5,y-h,w,4),trim)
		# A wide roof with upturned eaves.
		var ry: float=y-h
		var span: float=w*.5+38
		draw_colored_polygon(PackedVector2Array([Vector2(base.x-span-10,ry-14),Vector2(base.x-span+18,ry-4),Vector2(base.x-w*.35,ry-30),Vector2(base.x+w*.35,ry-30),Vector2(base.x+span-18,ry-4),Vector2(base.x+span+10,ry-14),Vector2(base.x+span-6,ry+4),Vector2(base.x-span+6,ry+4)]),roof)
		draw_line(Vector2(base.x-span+6,ry+4),Vector2(base.x+span-6,ry+4),trim,2)
		y=ry-30
	# The spire with its rings.
	draw_rect(Rect2(base.x-3,y-74,6,74),trim)
	for k in 6: draw_rect(Rect2(base.x-9+k*.6,y-14-k*10,18-k*1.2,3),trim)
	draw_circle(Vector2(base.x,y-80),6,glow)

func _stone_lantern(at: Vector2) -> void:
	# A tōrō: plinth, pillar, a lit firebox and a wide cap.
	var stone:=Color("7a7a80")
	var dark:=Color("55555c")
	var flicker: float=.75+.25*sin(time*7)*sin(time*3.1)
	draw_circle(at+Vector2(0,-62),60,Color(1,.78,.42,.10*flicker))
	draw_rect(Rect2(at.x-26,at.y-12,52,12),dark)
	draw_rect(Rect2(at.x-9,at.y-46,18,34),stone)
	draw_rect(Rect2(at.x-22,at.y-52,44,8),dark)
	draw_rect(Rect2(at.x-17,at.y-80,34,28),stone)
	draw_rect(Rect2(at.x-10,at.y-74,20,16),Color(1,.8,.45,flicker))
	draw_colored_polygon(PackedVector2Array([Vector2(at.x-34,at.y-80),Vector2(at.x+34,at.y-80),Vector2(at.x+14,at.y-98),Vector2(at.x-14,at.y-98)]),dark)
	draw_circle(at+Vector2(0,-102),5,stone)
