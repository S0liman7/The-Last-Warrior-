class_name NightFrame
extends RefCounted
## The frames around the health bars of the night parade, one for each yokai. HealthFrame
## (ui/health_frame.gd) hands over every style that it does not know itself. As there, all of it is
## plain primitives behind the bar, in the colours of the yokai's identity, and most of it stays at the
## two ends, so that nothing covers the bar or the name above it.
static func paint(f: Node2D,style: String,box: Rect2) -> void:
	match style:
		"kettle": _kettle(f,box)
		"fox": _fox(f,box)
		"thunder": _thunder(f,box)
		"centipede": _centipede(f,box)
		"tide": _tide(f,box)
		"inn": _inn(f,box)
		"stone": _stone(f,box)
		"moon": _moon(f,box)
		"bones": _bones(f,box)
		"parade": _parade(f,box)

## The middle of the left (0) or right (1) end, and which way is out there.
static func _end(box: Rect2,index: int) -> Vector2: return Vector2(box.position.x if index==0 else box.end.x,box.get_center().y)
static func _out(index: int) -> float: return -1.0 if index==0 else 1.0
static func _ink(f: Node2D,name: String) -> Color: return f.identity.colour(name,f.signature)
static func _shape(f: Node2D,points: Array,colour: Color) -> void: f.draw_colored_polygon(PackedVector2Array(points),colour)

# Bunbuku: the iron rim of his kettle, a ring handle at each end, and steam. In his second phase it boils.
static func _kettle(f: Node2D,box: Rect2) -> void:
	var iron: Color=_ink(f,"iron")
	f.draw_rect(box.grow(2),iron,false,4.0)
	f.draw_line(box.position+Vector2(0,-3),Vector2(box.end.x,box.position.y-3),_ink(f,"iron_light"),1.0)
	for index in 2:
		var ring: Vector2=_end(box,index)+Vector2(_out(index)*11,3)
		f.draw_arc(ring,9,0,TAU,20,iron.darkened(.35),5.0)
		f.draw_arc(ring,9,0,TAU,20,_ink(f,"iron_light"),2.5)
		f.draw_arc(ring,9,PI*1.1,PI*1.55,6,Color(1,1,1,.7),1.5)
		f.draw_rect(Rect2(_end(box,index)+Vector2(_out(index)*4-4,-10),Vector2(8,7)),iron.lightened(.1))
	for k in 6+f.phase*6:
		var rise: float=fposmod(f.time*(.45+.35*f.phase)+k*.37,1.0)
		var x: float=box.position.x+16+fposmod(k*173.0,box.size.x-32)+sin(f.time*2.0+k)*3.0
		f.draw_circle(Vector2(x,box.position.y-4-rise*11),1.5+rise*2.6,Color(f.vfx,.5*(1.0-rise)))
	for k in 4: f.draw_rect(Rect2(box.position.x+box.size.x*(.2+.2*k)-2,box.end.y+1,4,2),f.signature)

# Okon: five tails fanned out at each end, their tips on fire, and small foxfires that run along the rim.
static func _fox(f: Node2D,box: Rect2) -> void:
	f.draw_rect(box.grow(-2),Color(_ink(f,"skirt"),.8),false,1.0)
	for index in 2:
		var end: Vector2=_end(box,index)
		for k in 5:
			var angle: float=(k-2)*.42+sin(f.time*2.2+k*.9)*.07
			var way:=Vector2(_out(index),0).rotated(angle)
			var side: Vector2=way.orthogonal()*4.0
			var length: float=25.0-absf(k-2)*3.0
			_shape(f,[end,end+way*length*.55+side,end+way*length,end+way*length*.55-side],_ink(f,"fur") if k%2==0 else _ink(f,"fur_shade"))
			_shape(f,[end+way*length*.7+side*.6,end+way*(length+3.0+sin(f.time*9.0+k)*1.5),end+way*length*.7-side*.6],_ink(f,"fire") if f.phase>0 else _ink(f,"mask"))
	for k in 3+f.phase*2:
		var x: float=box.position.x+14+fposmod(f.time*34.0+k*(box.size.x-28)/(3+f.phase*2),box.size.x-28)
		var y: float=box.position.y-4+sin(f.time*5.0+k*2.0)*2.0
		f.draw_circle(Vector2(x,y),5,Color(f.signature,.22))
		_shape(f,[Vector2(x-2.5,y+2),Vector2(x+2.5,y+2),Vector2(x+sin(f.time*8.0+k),y-6)],f.signature)

# Raitarō: his drums at both ends with their threefold comma, and lightning that jumps along the rim.
static func _thunder(f: Node2D,box: Rect2) -> void:
	for index in 2:
		var drum: Vector2=_end(box,index)+Vector2(_out(index)*8,0)
		f.draw_circle(drum,15,_ink(f,"drum"))
		f.draw_circle(drum,12,_ink(f,"horn"))
		f.draw_arc(drum,13.5,0,TAU,20,_ink(f,"tiger"),1.5)
		for k in 3:
			var angle: float=f.time*(1.2+f.phase)*_out(index)+k*TAU/3.0
			var at: Vector2=drum+Vector2.from_angle(angle)*5.0
			f.draw_circle(at,2.8,_ink(f,"skin_dark"))
			f.draw_arc(drum,6.5,angle,angle+1.2,5,_ink(f,"skin_dark"),1.8)
	# A new bolt twice a second, four times a second in the storm.
	var beat: float=f.time*(2.0+2.0*f.phase)
	if fposmod(beat,1.0)<.45:
		var seed_of: int=int(beat)
		var from: float=box.position.x+24+float(seed_of*137%360)
		var points:=PackedVector2Array()
		for k in 8: points.append(Vector2(minf(from+k*16.0,box.end.x-18.0),box.position.y-3+(float((seed_of*31+k*47)%9)-4.0)))
		f.draw_polyline(points,Color(f.signature,.9),2.0)
		f.draw_polyline(points,Color(1,1,1,.8),1.0)

# Ōmukade: the bar lies in its coils: plates and running legs above and below, its head at the right end.
static func _centipede(f: Node2D,box: Rect2) -> void:
	var count: int=20
	var step: float=box.size.x/count
	for k in count:
		var x: float=box.position.x+k*step
		for row in 2:
			var y: float=box.position.y-3 if row==0 else box.end.y+3
			var way: float=-1.0 if row==0 else 1.0
			var swing: float=sin(f.time*(5.0+4.0*f.phase)-k*.9+row*1.5)*3.0
			f.draw_line(Vector2(x+step*.5,y),Vector2(x+step*.5+swing,y+way*7),_ink(f,"leg"),1.6)
			f.draw_rect(Rect2(x+1,y-2.5,step-2,5),_ink(f,"shell") if k%2==0 else _ink(f,"shell_dark").lightened(.12))
	var head: Vector2=_end(box,1)+Vector2(10,0)
	_shape(f,[head+Vector2(-14,-12),head+Vector2(2,-13),head+Vector2(12,-5),head+Vector2(12,5),head+Vector2(2,13),head+Vector2(-14,12)],_ink(f,"shell"))
	var bite: float=.5+.5*sin(f.time*4.0)
	for way in [-1.0,1.0]:
		f.draw_rect(Rect2(head+Vector2(3,way*6-1.5),Vector2(3,3)),_ink(f,"eye"))
		f.draw_polyline(PackedVector2Array([head+Vector2(10,way*6),head+Vector2(19,way*(8+bite*2)),head+Vector2(23,way*(2+bite*3))]),_ink(f,"jaw"),2.5)
		f.draw_line(head+Vector2(6,way*9),head+Vector2(18,way*(17+sin(f.time*3.0+way)*2)),_ink(f,"leg"),1.2)
	var tail: Vector2=_end(box,0)
	for way in [-1.0,1.0]: f.draw_line(tail+Vector2(0,way*4),tail+Vector2(-18,way*(9+sin(f.time*2.6)*2)),_ink(f,"leg"),2.0)

# Umibōzu: black water stands over the rim, higher in his second phase; at each end a hand holds on to it.
static func _tide(f: Node2D,box: Rect2) -> void:
	var level: float=box.end.y+3-f.phase*3
	var water:=PackedVector2Array()
	var crest:=PackedVector2Array()
	for k in 41:
		var at:=Vector2(box.position.x-16+k*(box.size.x+32)/40.0,level+sin(f.time*1.8+k*.7)*2.2+sin(f.time*3.1+k*1.9)*1.0)
		water.append(at)
		crest.append(at)
	water.append(Vector2(box.end.x+16,box.end.y+11))
	water.append(Vector2(box.position.x-16,box.end.y+11))
	f.draw_colored_polygon(water,Color(_ink(f,"deep"),.95))
	f.draw_polyline(crest,Color(_ink(f,"foam"),.8),1.5)
	for index in 2:
		var hand: Vector2=_end(box,index)+Vector2(_out(index)*3,-6)
		_shape(f,[hand+Vector2(_out(index)*16,20),hand+Vector2(_out(index)*13,-2),hand+Vector2(_out(index)*4,-9),hand+Vector2(0,-3),hand+Vector2(_out(index)*3,20)],_ink(f,"deep_light"))
		for k in 3: f.draw_line(hand+Vector2(_out(index)*(3+k*4),-6+k),hand+Vector2(-_out(index)*(8-k*2),-3+k*5+sin(f.time*1.5)*.6),_ink(f,"deep_light"),3.4)
	# Now and then two pale eyes open in the water at the left end.
	if fposmod(f.time,5.0)<3.6: for x in [18.0,30.0]: f.draw_circle(Vector2(box.position.x+x,box.end.y+6),2.2,_ink(f,"eye"))

# Oroku: a house front with paper windows, and her neck lies along the roof with the head at its end.
static func _inn(f: Node2D,box: Rect2) -> void:
	for index in 2:
		var end: Vector2=_end(box,index)
		var window:=Rect2(end+Vector2(4 if index==1 else -22,-13),Vector2(18,26))
		f.draw_circle(window.get_center(),20,Color(_ink(f,"pin"),.10+.03*sin(f.time*7.0+index)))
		f.draw_rect(window,_ink(f,"pin").lightened(.25))
		f.draw_rect(window,Color("3a2018"),false,2.0)
		f.draw_line(window.position+Vector2(9,0),window.position+Vector2(9,26),Color("3a2018"),1.0)
		for k in 2: f.draw_line(window.position+Vector2(0,9+k*9),window.position+Vector2(18,9+k*9),Color("3a2018"),1.0)
	var long: float=box.size.x*(.62 if f.phase==0 else .86)
	var neck:=PackedVector2Array()
	for k in 25: neck.append(Vector2(box.position.x+k/24.0*long,box.position.y-3+sin(f.time*1.6-k*.55)*2.6))
	f.draw_polyline(neck,_ink(f,"skin").darkened(.35),5.0)
	f.draw_polyline(neck,_ink(f,"skin"),3.2)
	var head: Vector2=neck[24]+Vector2(5,-1)
	f.draw_circle(head+Vector2(-1,-2),7,_ink(f,"hair"))
	f.draw_circle(head+Vector2(2,1),5,_ink(f,"skin"))
	f.draw_line(head+Vector2(-5,-9),head+Vector2(3,-6),_ink(f,"pin"),1.5)
	f.draw_rect(Rect2(head+Vector2(3,0),Vector2(2.5,1.2)),_ink(f,"hair"))
	f.draw_rect(Rect2(head+Vector2(3,3),Vector2(2.5,1.5)),_ink(f,"lips"))

# Iwao: rough blocks of the quarry around the plate, snow on every one of them, a rope with paper at the ends.
static func _stone(f: Node2D,box: Rect2) -> void:
	var x: float=box.position.x-6
	var k: int=0
	while x<box.end.x+4:
		var wide: float=22.0+float(k*13%17)
		for row in 2:
			var tall: float=5.0+float((k*7+row*3)%4)
			var y: float=box.position.y-tall if row==0 else box.end.y
			f.draw_rect(Rect2(x,y,minf(wide,box.end.x+8-x)-2,tall),Color("5c6b7c").lightened(.05*(k%3)))
			f.draw_rect(Rect2(x,y,minf(wide,box.end.x+8-x)-2,2),_ink(f,"fur"))
		x+=wide
		k+=1
	for index in 2:
		var end: Vector2=_end(box,index)+Vector2(_out(index)*4,0)
		_shape(f,[end+Vector2(0,-18),end+Vector2(_out(index)*17,-12),end+Vector2(_out(index)*20,8),end+Vector2(_out(index)*12,17),end+Vector2(0,16)],Color("4c5a6b"))
		_shape(f,[end+Vector2(0,-18),end+Vector2(_out(index)*17,-12),end+Vector2(_out(index)*18,-6),end+Vector2(_out(index)*8,-10),end+Vector2(0,-11)],_ink(f,"fur"))
		if f.phase>0: f.draw_polyline(PackedVector2Array([end+Vector2(_out(index)*3,-9),end+Vector2(_out(index)*9,-1),end+Vector2(_out(index)*5,5),end+Vector2(_out(index)*11,14)]),f.signature,1.8)
		f.draw_line(end+Vector2(0,2),end+Vector2(_out(index)*19,1),_ink(f,"rope"),3.0)
		for paper in 2:
			var at: Vector2=end+Vector2(_out(index)*(5+paper*8),3)
			var sway: float=sin(f.time*2.0+paper)*1.5
			_shape(f,[at,at+Vector2(4,0),at+Vector2(5+sway,5),at+Vector2(2+sway,5),at+Vector2(4+sway*1.5,10),at+Vector2(sway*1.5,10)],Color("f4f0e4"))

# Mochizuki: the moon grows from the left end to the right one, and the hare looks out of the full one.
static func _moon(f: Node2D,box: Rect2) -> void:
	f.draw_rect(box.grow(-2),Color(f.vfx,.35),false,1.0)
	var pale: Color=f.signature
	var left: Vector2=_end(box,0)+Vector2(-9,0)
	f.draw_circle(left,13,pale.darkened(.15))
	f.draw_circle(left+Vector2(6,-2),11.5,Color(f.band.lightened(.06),1.0))
	var right: Vector2=_end(box,1)+Vector2(10,0)
	f.draw_circle(right,20+sin(f.time*1.5)*1.5,Color(pale,.10+.08*f.phase))
	f.draw_circle(right,15,pale)
	f.draw_circle(right+Vector2(5,-4),3,pale.darkened(.14))
	f.draw_circle(right+Vector2(6,6),2,pale.darkened(.14))
	# The hare in the moon, his mallet going up and down.
	var hare: Color=Color("6a6680")
	f.draw_circle(right+Vector2(-3,5),5,hare)
	f.draw_circle(right+Vector2(-1,-1),3.4,hare)
	for way in [-1.0,1.0]: f.draw_line(right+Vector2(-1,-3),right+Vector2(-3+way*2.2,-11),hare,2.0)
	var lift: float=absf(sin(f.time*(2.0+f.phase*1.6)))*5.0
	f.draw_line(right+Vector2(0,3),right+Vector2(7,1-lift),hare,1.5)
	f.draw_rect(Rect2(right+Vector2(5,-2-lift),Vector2(5,6)),hare)
	for k in 9:
		var twinkle: float=.35+.65*absf(sin(f.time*1.3+k*1.7))
		var at:=Vector2(box.position.x+30+k*56,box.position.y-5+float(k*5%4))
		f.draw_rect(Rect2(at-Vector2(1,1),Vector2(2,2)),Color(f.vfx,twinkle))
		if k%3==0:
			f.draw_line(at-Vector2(4,0),at+Vector2(4,0),Color(f.vfx,.5*twinkle),1.0)
			f.draw_line(at-Vector2(0,4),at+Vector2(0,4),Color(f.vfx,.5*twinkle),1.0)

# Gashadokuro: two long bones hold the bar, and a skull at each end watches it; green fire comes later.
static func _bones(f: Node2D,box: Rect2) -> void:
	var bone: Color=_ink(f,"bone")
	for y in [box.position.y-3,box.end.y+3]:
		f.draw_line(Vector2(box.position.x+6,y),Vector2(box.end.x-6,y),_ink(f,"bone_shade"),5.0)
		f.draw_line(Vector2(box.position.x+6,y-1),Vector2(box.end.x-6,y-1),bone,3.0)
		for x in [box.position.x+4,box.end.x-4]:
			f.draw_circle(Vector2(x,y-3),4,bone)
			f.draw_circle(Vector2(x,y+3),4,_ink(f,"bone_shade"))
	for index in 2:
		var skull: Vector2=_end(box,index)+Vector2(_out(index)*10,-1)
		f.draw_circle(skull+Vector2(0,-2),12.5,Color("0a0607"))
		f.draw_circle(skull+Vector2(0,-2),11,bone)
		f.draw_rect(Rect2(skull+Vector2(-6,6),Vector2(12,7)),_ink(f,"bone_shade"))
		for x in [-5.0,2.0]:
			f.draw_rect(Rect2(skull+Vector2(x-1,-5),Vector2(6,6)),_ink(f,"hollow"))
			var open: float=.5+.5*sin(f.time*2.0+index)
			f.draw_rect(Rect2(skull+Vector2(x+.5,-3.5),Vector2(3,3)),Color(_ink(f,"glow"),.55+.45*open))
		for k in 3: f.draw_line(skull+Vector2(-3+k*3,7),skull+Vector2(-3+k*3,12),_ink(f,"hollow"),1.0)
		if f.phase>0: for k in 5:
			var rise: float=fposmod(f.time*1.5+k*.2,1.0)
			f.draw_rect(Rect2(skull+Vector2(-8+k*4,-12-rise*13),Vector2(3,4)),Color(_ink(f,"glow"),.9*(1.0-rise)))

# Nurarihyon: a string of lanterns under the bar. They hang still at first, sway in his second phase, and burn red in his third.
static func _parade(f: Node2D,box: Rect2) -> void:
	f.draw_rect(box.grow(-2),Color(_ink(f,"sash"),.5),false,1.0)
	for index in 2:
		var post: Vector2=_end(box,index)+Vector2(_out(index)*7,0)
		f.draw_rect(Rect2(post+Vector2(-2,-17),Vector2(4,36)),Color("8c2420"))
		f.draw_rect(Rect2(post+Vector2(-12,-20),Vector2(24,4)),Color("1c1420"))
		f.draw_rect(Rect2(post+Vector2(-10,-14),Vector2(20,3)),Color("8c2420"))
	var count: int=9
	var before:=Vector2(box.position.x-7,box.end.y-1)
	for k in count:
		var x: float=box.position.x+(k+.5)*box.size.x/count
		var sway: float=sin(f.time*(1.2+f.phase*1.4)+k*.8)*(1.0+f.phase*1.6)
		var hook:=Vector2(x,box.end.y+4)
		f.draw_line(before,hook,Color("1c1420"),1.0)
		before=hook
		var lamp:=Vector2(x+sway,box.end.y+11)
		var burning: Color=[Color("ffc46a"),Color("ffb050"),f.signature][mini(f.phase,2)]
		f.draw_circle(lamp,9,Color(burning,.14+.05*sin(f.time*6.0+k*2.0)))
		f.draw_line(hook,lamp+Vector2(0,-5),Color("1c1420"),1.0)
		f.draw_rect(Rect2(lamp-Vector2(4,5),Vector2(8,10)),burning if k%3!=1 or f.phase>1 else f.signature)
		f.draw_rect(Rect2(lamp-Vector2(4,6),Vector2(8,2)),Color("1c1420"))
		f.draw_rect(Rect2(lamp+Vector2(-4,4),Vector2(8,2)),Color("1c1420"))
	f.draw_line(before,Vector2(box.end.x+7,box.end.y-1),Color("1c1420"),1.0)
