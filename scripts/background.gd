extends Node2D
## Parallax backdrop for the five regions, drawn in flat pixel-art shapes: a banded sky, a sun
## or moon, then far, middle and near silhouette layers that scroll at different speeds, with
## mist and distant ambient life between them. `scroll` is the camera centre in room space.
var scroll:=Vector2.ZERO
var region: int=0
var time: float=0
## Ending glow, 0..1.
var lit: float=0
## Darkness laid over the sky (the Bride's darkened pier), 0..1.
var dim: float=0
var seed_value: int=0
var view_kind: String="open"
## Every shape of a frame, drawn as one batch (see DrawBatch).
var batch:=DrawBatch.new(self)

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	time+=delta
	queue_redraw()

func _px(x: float,factor: float,period: float,margin: float=0.0) -> float:
	# Screen x of a repeating element: base x, scrolled by `factor`, wrapped every `period`.
	return fposmod(x-scroll.x*factor,period)-margin

func _py(factor: float) -> float:
	# Vertical parallax relative to the usual floor height, so tall rooms shift the layers.
	return -(scroll.y-450.0)*factor

func _hash(i: int) -> float:
	return fposmod(sin(float(i*37+seed_value)*12.9898)*43758.5453,1.0)

func _draw() -> void:
	_paint()
	batch.draw(get_canvas_item())

## Everything the layer shows, collected into one batch.
func _paint() -> void:
	var p: Dictionary=RoninWorld.region(region)
	if view_kind=="dawn":
		_dawn(p)
		return
	_sky(p.sky_top,p.sky_bottom)
	if view_kind=="interior":
		_interior(p)
		return
	match region:
		0: _bamboo(p)
		1: _temple(p)
		2: _swamp(p)
		3: _snow(p)
		_: _castle(p)
	if dim>0: batch.rect(Rect2(0,0,1280,720),Color(.02,.02,.05,dim))

func _sky(top: Color,bottom: Color) -> void:
	# Twelve flat bands instead of a smooth gradient: a pixel-art sky.
	for band in 12:
		var t: float=band/11.0
		batch.rect(Rect2(0,band*60,1280,61),top.lerp(bottom,t))

func _ridge(base_y: float,height: float,factor: float,colour: Color,frequency: float,seed_offset: int) -> void:
	# A mountain ridge from the left edge to the right edge of the screen, filled down to the bottom.
	var line:=PackedVector2Array()
	var shift: float=scroll.x*factor
	for x in range(0,1300,20):
		var wx: float=x+shift
		var y: float=base_y+_py(factor*.5)-height*(.55+.3*sin(wx*frequency+seed_offset)+.15*sin(wx*frequency*2.7+seed_offset*1.3))
		line.append(Vector2(x,round(y/2)*2))
	batch.under(line,720,colour)

## The ground a far row of houses or trees stands on, filled down to the bottom of the screen, so
## that they never hang in the air where a pit or a tall cliff opens the view below them.
func _bank(base_y: float,factor: float,colour: Color) -> void:
	var line:=PackedVector2Array()
	for x in range(0,1300,20): line.append(Vector2(x,round((base_y+4.0*sin((x+scroll.x*factor)*.013+seed_value))/2)*2))
	batch.under(line,720,colour)

func _bamboo_stalk(x: float,top: float,width: float,colour: Color,node: Color) -> void:
	batch.rect(Rect2(x,top,width,720-top),colour)
	batch.rect(Rect2(x,top,max(1.0,width*.25),720-top),colour.lightened(.12))
	var y: float=top+20
	while y<720:
		batch.rect(Rect2(x-1,y,width+2,2),node)
		y+=46+fposmod(x*.37,24)

func _leaves(at: Vector2,colour: Color,count: int,size_value: float) -> void:
	for k in count:
		var angle: float=-2.4+k*.55+sin(time*.8+at.x*.01)*.08
		var tip: Vector2=at+Vector2.from_angle(angle)*size_value
		batch.poly(PackedVector2Array([at,tip+Vector2(0,-2),tip+Vector2(2,2)]),colour)

func _bamboo(p: Dictionary) -> void:
	# A pale sun behind mist.
	var sun:=Vector2(980-scroll.x*.02,150+_py(.02))
	for ring in 4: batch.circle(sun,70-ring*14,Color(p.accent,.06+ring*.05))
	batch.circle(sun,26,Color("fff6cf"))
	_ridge(470,170,.04,p.far.lerp(p.fog,.35),.004,seed_value)
	_ridge(520,120,.08,p.far,.007,seed_value+3)
	# Middle grove.
	for i in 26:
		var x: float=_px(i*61+_hash(i)*40,.18,1586,40)
		var top: float=120+_hash(i+9)*160+_py(.12)
		_bamboo_stalk(x,top,7,p.mid,p.mid.darkened(.25))
		if i%2==0: _leaves(Vector2(x+3,top+30+_hash(i)*60),p.mid.lightened(.1),5,18)
	# Mist band drifting between the layers.
	for k in 3:
		var y: float=430+k*38+_py(.1)
		var drift: float=fposmod(time*(8+k*3)-scroll.x*.1,1280)
		batch.rect(Rect2(drift-1280,y,1280,22),Color(p.fog,.10))
		batch.rect(Rect2(drift,y,1280,22),Color(p.fog,.10))
	# Fireflies.
	for i in 22:
		var x: float=_px(i*97,.25,1400,60)+sin(time*.7+i)*14
		var y: float=380+_hash(i+3)*240+cos(time*.9+i*1.7)*10+_py(.2)
		var glow: float=.5+.5*sin(time*3+i*2.1)
		batch.rect(Rect2(x,y,2,2),Color(p.accent,.35+.6*glow))
		if glow>.85: batch.rect(Rect2(x-1,y-1,4,4),Color(p.accent,.18))
	# Near stalks.
	for i in 9:
		var x: float=_px(i*173+_hash(i+40)*60,.38,1557,60)
		var top: float=-20+_hash(i+11)*90
		_bamboo_stalk(x,top,14,p.near,p.near.darkened(.3))
		_leaves(Vector2(x+7,top+60+_hash(i)*100),p.near.lightened(.08),6,26)

func _torii(at: Vector2,scale_value: float,colour: Color) -> void:
	var s: float=scale_value
	batch.rect(Rect2(at+Vector2(-30,-62)*s,Vector2(6,62)*s),colour)
	batch.rect(Rect2(at+Vector2(24,-62)*s,Vector2(6,62)*s),colour)
	batch.rect(Rect2(at+Vector2(-38,-66)*s,Vector2(76,6)*s),colour)
	batch.rect(Rect2(at+Vector2(-32,-54)*s,Vector2(64,4)*s),colour)
	batch.poly(PackedVector2Array([at+Vector2(-44,-66)*s,at+Vector2(44,-66)*s,at+Vector2(38,-72)*s,at+Vector2(-38,-72)*s]),colour)

func _roof(at: Vector2,width: float,colour: Color) -> void:
	# A temple roof: curved eaves as a stepped polygon.
	var w: float=width
	batch.poly(PackedVector2Array([at+Vector2(-w*.5,0),at+Vector2(-w*.42,-6),at+Vector2(-w*.25,-20),at+Vector2(w*.25,-20),at+Vector2(w*.42,-6),at+Vector2(w*.5,0),at+Vector2(w*.5,4),at+Vector2(-w*.5,4)]),colour)

func _pagoda(at: Vector2,scale_value: float,colour: Color,light: Color) -> void:
	for tier in 4:
		var w: float=(90-tier*14)*scale_value
		var y: float=at.y-tier*34*scale_value
		batch.rect(Rect2(at.x-w*.3,y-24*scale_value,w*.6,24*scale_value),colour)
		_roof(Vector2(at.x,y-24*scale_value),w,colour)
		batch.rect(Rect2(at.x-3,y-16*scale_value,6,6),Color(light,.5))
	batch.rect(Rect2(at.x-2,at.y-4*34*scale_value-40*scale_value,4,40*scale_value),colour)

func _temple(p: Dictionary) -> void:
	var sun:=Vector2(760-scroll.x*.02,420+_py(.03))
	for ring in 5: batch.circle(sun,150-ring*24,Color(p.accent,.05+ring*.04))
	batch.circle(sun,62,Color("ffc27a"))
	_ridge(430,240,.03,p.far.lerp(p.sky_bottom,.25),.003,seed_value)
	_pagoda(Vector2(_px(1150,.03,2200,200),300+_py(.03)),.7,p.far.darkened(.2),p.accent)
	_ridge(520,140,.07,p.far,.006,seed_value+7)
	# Birds crossing the dusk.
	for i in 5:
		var x: float=fposmod(i*260+time*30,1500)-110
		var y: float=150+i*24+sin(time*2+i)*6
		var flap: float=2.2+1.6*sin(time*8+i)
		batch.poly(PackedVector2Array([Vector2(x,y),Vector2(x+6,y-flap),Vector2(x+8,y),Vector2(x+12,y-flap),Vector2(x+16,y),Vector2(x+8,y+2)]),Color(p.near,.7))
	# Middle: temple halls and a torii.
	for i in 6:
		var x: float=_px(i*320+_hash(i)*80,.16,1920,160)
		var base: float=560+_py(.12)
		batch.rect(Rect2(x-70,base-60,140,160),p.mid)
		_roof(Vector2(x,base-60),190,p.mid.darkened(.15))
		for k in 3: batch.rect(Rect2(x-50+k*36,base-40,18,24),Color(p.accent,.35))
		if i%3==1: _torii(Vector2(x+170,base+30),1.3,p.trim.darkened(.35))
	_bank(586+_py(.12),.16,p.mid.darkened(.14))
	# Near pines.
	for i in 6:
		var x: float=_px(i*290+_hash(i+5)*90,.34,1740,120)
		var base: float=620+_py(.25)
		batch.rect(Rect2(x-5,base-174,10,894-base),p.near)
		for tier in 4:
			var w: float=90-tier*16
			var y: float=base-60-tier*34
			batch.poly(PackedVector2Array([Vector2(x-w*.5,y),Vector2(x+w*.5,y),Vector2(x+w*.3,y-18),Vector2(x-w*.3,y-18)]),p.near.lightened(.04))

func _swamp(p: Dictionary) -> void:
	for i in 70:
		var x: float=fposmod(_hash(i)*1280-scroll.x*.01,1280)
		var y: float=_hash(i+70)*360
		var twinkle: float=.4+.6*absf(sin(time*1.5+i))
		batch.rect(Rect2(x,y,1 if i%4 else 2,1 if i%4 else 2),Color(1,1,1,.25+.5*twinkle))
	var moon:=Vector2(260-scroll.x*.015,140+_py(.02))
	for ring in 4: batch.circle(moon,80-ring*14,Color("cfd8ff",.04+ring*.03))
	batch.circle(moon,40,Color("e8ecff"))
	batch.circle(moon+Vector2(-12,-8),7,Color("cdd3ee"))
	batch.circle(moon+Vector2(14,10),5,Color("cdd3ee"))
	_ridge(520,90,.04,p.far,.005,seed_value)
	# Far village: houses with warm windows.
	for i in 12:
		var x: float=_px(i*140+_hash(i)*30,.07,1680,80)
		var base: float=560+_py(.06)
		batch.rect(Rect2(x,base-40,70,80),p.far.darkened(.2))
		_roof(Vector2(x+35,base-40),96,p.far.darkened(.3))
		if _hash(i+3)>.3: batch.rect(Rect2(x+16,base-28,10,10),Color(p.accent,.55+.2*sin(time*2+i)))
	# Distant lanterns rising into the night.
	for i in 14:
		var x: float=_px(i*113,.1,1580,80)+sin(time*.5+i)*12
		var y: float=fposmod(600-time*(10+_hash(i)*8)-i*67,620)
		batch.rect(Rect2(x,y,4,5),Color(p.accent,.8))
		batch.circle(Vector2(x+2,y+2),7,Color(p.accent,.12))
	# Stilt houses in the middle distance.
	for i in 5:
		var x: float=_px(i*360+_hash(i+8)*100,.2,1800,160)
		var base: float=600+_py(.16)
		for leg in 4: batch.rect(Rect2(x-50+leg*32,base-10,4,90),p.mid)
		batch.rect(Rect2(x-60,base-70,120,62),p.mid)
		_roof(Vector2(x,base-70),160,p.mid.darkened(.2))
		batch.rect(Rect2(x-12,base-50,22,18),Color(p.accent,.45))
	for k in 4:
		var y: float=470+k*45+_py(.12)
		var drift: float=fposmod(time*(6+k*2)-scroll.x*.12,1280)
		batch.rect(Rect2(drift-1280,y,1280,26),Color(p.fog,.09))
		batch.rect(Rect2(drift,y,1280,26),Color(p.fog,.09))
	# Near reeds.
	for i in 40:
		var x: float=_px(i*37+_hash(i)*20,.36,1480,60)
		var h: float=40+_hash(i+2)*70
		var sway: float=sin(time*1.4+i)*3
		batch.poly(PackedVector2Array([Vector2(x,720),Vector2(x+3,720),Vector2(x+2+sway,720-h)]),p.near)

func _snow(p: Dictionary) -> void:
	var sun:=Vector2(900-scroll.x*.02,130+_py(.02))
	batch.circle(sun,46,Color(1,1,1,.25))
	batch.circle(sun,30,Color(1,1,1,.35))
	# Snow-capped peaks, lit from the left, with their feet behind the first ridge.
	for i in 8:
		var x: float=_px(i*230+_hash(i)*60,.03,1840,240)
		var y: float=170+_hash(i+5)*90+_py(.015)
		var foot: float=250.0
		batch.poly(PackedVector2Array([Vector2(x,y),Vector2(x,y+foot),Vector2(x-foot,y+foot)]),p.far.darkened(.05))
		batch.poly(PackedVector2Array([Vector2(x,y),Vector2(x+foot,y+foot),Vector2(x,y+foot)]),p.far.darkened(.14))
		batch.poly(PackedVector2Array([Vector2(x,y),Vector2(x,y+46),Vector2(x-14,y+32),Vector2(x-26,y+44),Vector2(x-42,y+42)]),Color("ffffff"))
		batch.poly(PackedVector2Array([Vector2(x,y),Vector2(x+42,y+42),Vector2(x+28,y+36),Vector2(x+14,y+50),Vector2(x,y+46)]),Color("e3ebf3"))
	_ridge(440,230,.03,p.far,.0035,seed_value)
	_ridge(520,130,.07,p.mid,.006,seed_value+5)
	# Snowy pine forest.
	for i in 22:
		var x: float=_px(i*84+_hash(i)*30,.17,1848,60)
		var base: float=600+_py(.13)
		var h: float=90+_hash(i+3)*60
		batch.poly(PackedVector2Array([Vector2(x-26,base),Vector2(x+26,base),Vector2(x,base-h)]),p.near.lightened(.1))
		batch.poly(PackedVector2Array([Vector2(x-12,base-h*.55),Vector2(x+12,base-h*.55),Vector2(x,base-h)]),Color("f3f7fb"))
		batch.rect(Rect2(x-2,base,4,30),p.near)
	_bank(614+_py(.13),.17,p.mid.lerp(p.fog,.42))
	# Distant snowfall.
	for i in 60:
		var x: float=fposmod(i*53-time*20-scroll.x*.2,1300)-10
		var y: float=fposmod(i*91+time*(30+_hash(i)*20),740)-10
		batch.rect(Rect2(x,y,2,2),Color(1,1,1,.45))
	for k in 3:
		var y: float=480+k*50+_py(.1)
		batch.rect(Rect2(0,y,1280,30),Color(p.fog,.12))

func _castle(p: Dictionary) -> void:
	# The burning keep on its hill, glowing windows, flames and smoke.
	var keep_x: float=_px(1000,.025,2600,400)
	var base: float=520+_py(.03)
	_ridge(560,120,.03,p.far.darkened(.2),.004,seed_value)
	for tier in 5:
		var w: float=260-tier*40
		var y: float=base-tier*52
		batch.rect(Rect2(keep_x-w*.35,y-40,w*.7,44),p.far)
		_roof(Vector2(keep_x,y-40),w,p.far.darkened(.25))
		for k in 3: batch.rect(Rect2(keep_x-w*.22+k*w*.18,y-30,10,12),Color(p.accent,.5+.3*sin(time*4+tier+k)))
	for k in 7:
		var flame_x: float=keep_x-80+k*26
		var h: float=40+20*sin(time*5+k*1.3)
		batch.poly(PackedVector2Array([Vector2(flame_x-12,base-250),Vector2(flame_x,base-250-h),Vector2(flame_x+12,base-250)]),Color(p.accent,.75))
	# Smoke columns drifting up and right.
	for k in 4:
		for puff in 8:
			var t: float=fposmod(time*.12+puff/8.0+k*.21,1.0)
			var at:=Vector2(keep_x-60+k*40+t*160,base-260-t*420)
			batch.circle(at,18+t*30,Color(.12,.06,.05,.22*(1-t)))
	# Burning town between.
	for i in 8:
		var x: float=_px(i*240+_hash(i)*70,.15,1920,140)
		var b: float=600+_py(.12)
		batch.rect(Rect2(x-60,b-60,120,130),p.mid)
		_roof(Vector2(x,b-60),160,p.mid.darkened(.25))
		if _hash(i+2)>.4:
			for k in 3:
				var h: float=24+14*sin(time*6+i+k)
				batch.poly(PackedVector2Array([Vector2(x-40+k*30,b-78),Vector2(x-30+k*30,b-78-h),Vector2(x-20+k*30,b-78)]),Color(p.accent,.85))
	_bank(640+_py(.12),.15,p.mid.darkened(.3))
	# Rising embers far off.
	for i in 40:
		var x: float=fposmod(i*71+sin(time+i)*20-scroll.x*.2,1300)-10
		var y: float=fposmod(720-time*(40+_hash(i)*30)-i*37,740)
		batch.rect(Rect2(x,y,2,2),Color(p.edge,.7))
	# Near: charred fence posts and a war banner.
	for i in 7:
		var x: float=_px(i*230+_hash(i+9)*60,.34,1610,80)
		batch.rect(Rect2(x,520+_py(.25),12,260),p.near)
		batch.rect(Rect2(x-30,560+_py(.25),72,8),p.near)
		if i%3==0:
			batch.rect(Rect2(x+14,420+_py(.25),4,160),p.near)
			batch.poly(PackedVector2Array([Vector2(x+18,424+_py(.25)),Vector2(x+56,428+_py(.25)+sin(time*3+i)*3),Vector2(x+56,500+_py(.25)),Vector2(x+18,496+_py(.25))]),Color("5a1410"))

func _interior(p: Dictionary) -> void:
	# A wooden hall: posts, beams and paper screens; a burning keep glows through the cracks.
	var burning: bool=region==4
	var wall: Color=Color("3b2a1e") if not burning else Color("2a1612")
	batch.rect(Rect2(0,0,1280,720),wall)
	for i in 8:
		var x: float=_px(i*200,.4,1600,100)
		batch.rect(Rect2(x,0,22,720),wall.darkened(.35))
		if not burning:
			for k in 3:
				for j in 4:
					batch.rect(Rect2(x+34+k*52,180+j*70,46,62),Color("e9dfc6"))
					batch.rect(Rect2(x+34+k*52,180+j*70,46,2),Color("8a6a3c"))
		else:
			var glow: float=.5+.5*sin(time*3+i)
			batch.rect(Rect2(x+40,140,120,400),Color(p.accent,.10+.08*glow))
	for k in 3:
		batch.rect(Rect2(0,90+k*180+_py(.3),1280,14),wall.darkened(.45))
	if not burning:
		batch.rect(Rect2(0,0,1280,60),Color("2a1d14"))
	else:
		for i in 30:
			var x: float=fposmod(i*53-scroll.x*.3,1300)
			var y: float=fposmod(720-time*(50+_hash(i)*30)-i*41,740)
			batch.rect(Rect2(x,y,2,2),Color(p.edge,.7))

func _dawn(p: Dictionary) -> void:
	# The fire is out: a rose-gold sunrise over quiet hills.
	_sky(Color("3f3a6b"),Color("ffb38a"))
	var sun:=Vector2(700-scroll.x*.02,470+_py(.02)-lit*40)
	for ring in 6: batch.circle(sun,190-ring*28,Color("ffd9a0",.05+ring*.03))
	batch.circle(sun,64,Color("fff0c8"))
	_ridge(520,140,.04,Color("7a5a7e"),.004,seed_value)
	_ridge(590,90,.09,Color("4f3b58"),.007,seed_value+4)
	for i in 30:
		var x: float=fposmod(i*61+time*25-scroll.x*.2,1320)-20
		var y: float=fposmod(i*47+time*(18+_hash(i)*10),740)-10
		batch.rect(Rect2(x,y,3,2),Color("ffc6d9",.8))
