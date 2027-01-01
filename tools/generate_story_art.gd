extends "res://tools/scenery_tool.gd"
## Paints the pictures that tell the story into res://art/story/: what stands on the title screen, the
## night before the journey, and the four pictures of the ending. One dot is two pixels on the screen.
## What moves in them (flames, embers, petals, the glow of a window) is drawn by title_stage.gd,
## story_picture.gd and cutscene.gd.
##   godot --headless --path . --script res://tools/generate_story_art.gd [-- --only=title,dawn]
const INK:=Color("140c12")
const SKIN: Array[Color]=[Color("7a4a34"),Color("a8704e"),Color("d79a70"),Color("f0c298")]
const WHITE_HAIR: Array[Color]=[Color("75748a"),Color("a3a2b4"),Color("cfced9"),Color("f2f2f6")]
const IVORY: Array[Color]=[Color("8a8078"),Color("b4a998"),Color("d9cfba"),Color("f4ecd8")]
const NAVY: Array[Color]=[Color("141a30"),Color("1e2848"),Color("2c3b66"),Color("42558a")]
const SCARF: Array[Color]=[Color("5c1018"),Color("8e1a22"),Color("c42a30"),Color("e85a50")]
const PLATE: Array[Color]=[Color("15131a"),Color("25232e"),Color("3a3744"),Color("5a5666")]
const LACE: Array[Color]=[Color("6b4a18"),Color("a8782a"),Color("dcae48"),Color("f8de8c")]
const CAPE: Array[Color]=[Color("3a0c12"),Color("5e141a"),Color("8a2024"),Color("b03a34")]
const BLOSSOM: Array[Color]=[Color("8c4a66"),Color("b86c86"),Color("e09ab0"),Color("f4c0cc"),Color("fde6ea")]
const BARK: Array[Color]=[Color("20140f"),Color("35231a"),Color("4e3628"),Color("6e503c"),Color("92705a")]
## The size of a picture of the ending.
const PANEL:=Vector2i(380,200)

func _init() -> void:
	folder="res://art/story/"
	pictures={
		"title_pagoda":[150,336,_title_pagoda,[]],"title_lights":[150,336,_title_lights,[]],
		"title_terrace":[352,68,_title_terrace,[]],"title_bough":[190,96,_title_bough,[]],"petals":[6*6,6,_petals,[]],"seal":[15,15,_seal,[]],"title_stroke":[172,11,_title_stroke,[]],
		"ember":[PANEL.x,PANEL.y,_ember,[]],"demon":[110,116,_demon,[]],"letter":[PANEL.x,PANEL.y,_letter,[]],
		"remember":[PANEL.x,PANEL.y,_remember,[]],"dawn":[PANEL.x,PANEL.y,_dawn,[]],
		"night_before":[320,112,_night_before,[]],"home":[320,96,_home,[]]}

# --- Brushes for figures ------------------------------------------------------------------------------

## Something with its own dark outline, laid over the picture. `at` is its foot; `side` -1 turns it round.
## `rim` is the colour of a light behind it, which falls on the edges that look towards `from`.
func _figure(at: Vector2,side: float,paint: Callable,rim: Color=Color(0,0,0,0),from: Vector2=Vector2.RIGHT) -> void:
	var f: LandPainter=Painter.new(c.w,c.h,5)
	f.wrap_x=false
	f.origin=at
	f.stretch=Vector2(side,1)
	paint.call(f)
	if rim.a>0.0:
		var was: Image=f.img.duplicate()
		for y in c.h:
			for x in c.w:
				if was.get_pixel(x,y).a<.5: continue
				var open: Vector2i=Vector2i(x,y)+Vector2i(from.round())
				if open.x<0 or open.y<0 or open.x>=c.w or open.y>=c.h or was.get_pixelv(open).a<.5: f.img.set_pixel(x,y,was.get_pixel(x,y).lerp(rim,rim.a))
	f.outline(INK)
	for y in c.h:
		for x in c.w:
			var dot: Color=f.img.get_pixel(x,y)
			if dot.a>0.0: c.img.set_pixel(x,y,c.img.get_pixel(x,y).blend(dot))

## Cloth, a limb, a plate: a shape in the tones of `ramp`, light from the left of the figure's own sheet
## (`lit` -1 from its right). `folds`: lines [from, to] that lie deep.
func _form(f: LandPainter,points: Array,ramp: Array,lit: float=1.0,folds: Array=[],soft: float=.7) -> Image:
	var mask: LandPainter=Painter.new(f.w,f.h,5)
	mask.wrap_x=false
	mask.origin=f.origin
	mask.stretch=f.stretch
	mask.turn=f.turn
	mask.pivot=f.pivot
	mask.poly(points,Color.WHITE)
	for y in f.h:
		var from: int=-1
		var to: int=-1
		for x in f.w:
			if mask.img.get_pixel(x,y).a>0:
				if from<0: from=x
				to=x
		if from<0: continue
		for x in range(from,to+1):
			if mask.img.get_pixel(x,y).a<=0: continue
			var t: float=(x-from+.5)/(to-from+1.0)
			if lit<0.0: t=1.0-t
			f.put(x,y,f.tone(ramp,.88-t*.80+(f.chance(x/2,y/5,3)-.5)*.10,x,y,soft))
	for fold: Array in folds:
		var a: Vector2=f.place(fold[0])
		var b: Vector2=f.place(fold[1])
		var steps: int=int(maxf(absf(b.x-a.x),absf(b.y-a.y)))+1
		for k in steps+1:
			var at: Vector2i=Vector2i(a.lerp(b,k/float(steps)).floor())
			if at.x<1 or at.y<0 or at.x>=f.w-1 or at.y>=f.h or mask.img.get_pixelv(at).a<=0: continue
			f.put(at.x,at.y,ramp[0])
			if mask.img.get_pixel(at.x-int(signf(lit)),at.y).a>0: f.put(at.x-int(signf(lit)),at.y,ramp[mini(ramp.size()-1,2)])
	return mask.img

## Rows of small black plates, laced with gold, inside a shape. `torn`: how much of the lace is gone.
func _plates(f: LandPainter,points: Array,lit: float=1.0,row: int=5,torn: float=.18) -> void:
	var mask: Image=_form(f,points,PLATE,lit,[],.5)
	var top: int=f.h
	for y in f.h:
		for x in f.w:
			if mask.get_pixel(x,y).a>0:
				top=mini(top,y)
				break
		if top<f.h: break
	for y in range(top,f.h):
		var line: int=(y-top)%row
		for x in f.w:
			if mask.get_pixel(x,y).a<=0: continue
			var base: Color=f.img.get_pixel(x,y)
			if line==0: f.put(x,y,base.lerp(PLATE[3],.55))
			elif line==row-1: f.put(x,y,INK)
			elif posmod(x+((y-top)/row)%2*2,4)==0 and f.chance(x/3,(y-top)/row,9)>torn:
				var bright: float=clampf(base.get_luminance()*3.4,.1,.95)
				f.put(x,y,f.tone(LACE,bright-(.25 if line==row-2 else 0.0),x,y,.4))

## A limb that gets thinner: round, light on the side that looks to the light.
func _limb(f: LandPainter,a: Vector2,b: Vector2,ra: float,rb: float,ramp: Array,lit: float=1.0) -> void:
	f.stroke(a,b,ra,rb,ramp[1])
	f.stroke(a+Vector2(-ra*.22*lit,-ra*.25),b+Vector2(-rb*.22*lit,-rb*.25),ra*.68,rb*.68,ramp[2])
	f.stroke(a+Vector2(-ra*.42*lit,-ra*.42),b+Vector2(-rb*.42*lit,-rb*.42),ra*.28,rb*.28,ramp[3])

## A soft light in the picture, dot by dot.
func _shine(at: Vector2,r: float,colour: Color,power: float=1.0) -> void:
	for y in range(maxi(0,int(at.y-r)),mini(c.h,int(at.y+r)+1)):
		for x in range(maxi(0,int(at.x-r)),mini(c.w,int(at.x+r)+1)):
			var far: float=Vector2(x+.5-at.x,y+.5-at.y).length()/r
			if far>=1.0: continue
			var steps: float=(1.0-far)*(1.0-far)*power*7.0
			var level: float=(int(steps)+(1.0 if steps-int(steps)>c.dither(x,y) else 0.0))/7.0
			if level>0.0: c.img.set_pixel(x,y,c.img.get_pixel(x,y).lerp(colour,minf(.9,level*colour.a)))

## The sky of a picture, from top to bottom through a list of colours.
func _sky(colours: Array,to: int,soft: float=1.0) -> void:
	for y in to:
		for x in c.w: c.img.set_pixel(x,y,c.tone(colours,float(y)/to,x,y,soft))

# --- The title screen ---------------------------------------------------------------------------------------

const STOREYS: int=5
## Foot of the first storey, how high each is, and half its width.
func _storey(k: int) -> Dictionary:
	var y: int=c.h-12
	for q in k: y-=(40-q*3)+20
	return {"foot":y,"high":40-k*3,"half":37-k*5}

func _title_pagoda() -> void:
	var middle: int=75
	# The stone foot: two courses, steps in the middle, moss.
	for row in 2:
		for q in 11: _block(middle-58+q*11-(row%2)*4,c.h-12+row*6,11,6,STONE,.44+.12*c.chance(q,row,3))
	for q in 4: _block(middle-12-q*2,c.h-12+q*3,24+q*4,3,STONE,.66)
	for k in STOREYS:
		var s: Dictionary=_storey(k)
		var half: int=s.half
		var high: int=s.high
		var foot: int=s.foot
		# Plaster between red posts, a beam under the brackets.
		for yy in high:
			for xx in range(-half,half):
				var bright: float=.60-.26*(xx+half)/(half*2.0)-(.34 if yy<7 else 0.0)+(c.noise(xx+middle,yy+k*50,18,40,31)-.5)*.30
				c.put(middle+xx,foot-high+yy,c.tone([Color("3c2c28"),Color("5e4a40"),Color("85705e"),Color("ab9880"),Color("cdbb9c")],bright,xx,yy,.5))
		c.timber(middle-half,foot-int(high*.34),half*2,2,RED)
		for bay in 3:
			var x: int=middle-half+int((bay+.5)*half*2/3.0)
			var wide: int=int(half*.44)
			if bay==1:
				c.box(x-wide/2-1,foot-high+9,wide+2,high-9,WOOD[0])
				_paper(x-wide/2,foot-high+10,wide,high-11,0.0)
			else:
				c.box(x-wide/2-1,foot-high+10,wide+2,13,WOOD[0])
				_paper(x-wide/2,foot-high+11,wide,11,0.0)
		for q in 4: _pillar(middle-half+2+q*(half*2-4)/3.0,foot,high,5,5,RED,0,.12)
		# The railing of the upper storeys, and the brackets that carry the roof.
		if k>0:
			c.timber(middle-half-5,foot-8,half*2+10,2,RED)
			c.timber(middle-half-5,foot-4,half*2+10,1,RED)
			for q in range(-half-4,half+5,5): c.box(middle+q,foot-9,1,9,RED[3] if q<0 else RED[2])
		for q in range(-half-4,half+4,6):
			_block(middle+q,foot-high-2,4,3,RED,.5)
			_block(middle+q-1,foot-high-4,6,2,RED,.62)
		# The roof: tiles, a gilded edge, a bell at each corner.
		_tiles(Vector2(middle,foot-high-5),half*2+56,half*1.25,16,TILE,8.0)
		c.box(middle-half-26,foot-high-3,half*2+52,1,GOLD[1])
		for side in [-1,1]:
			var x: int=middle+side*(half+26)
			c.box(x,foot-high-4,1,4,GOLD[1])
			c.box(x-1,foot-high,3,3,GOLD[3])
			c.box(x-1,foot-high+3,3,1,GOLD[1])
	# The spire with its nine rings and the jewel.
	var head: Dictionary=_storey(STOREYS-1)
	var top: int=head.foot-head.high-21
	_block(middle-7,top-3,14,4,TILE,.8)
	c.timber(middle-1,top-44,3,42,GOLD)
	for q in 9: c.box(middle-(6-q/2),top-9-q*3,12-(q/2)*2+1,2,GOLD[3] if q%2 else GOLD[2])
	for q in 9: c.box(middle-(6-q/2),top-8-q*3,12-(q/2)*2+1,1,GOLD[1])
	c.round_thing(Vector2(middle+.5,top-43),3,4,GOLD)
	c.box(middle,top-50,1,4,GOLD[4])
	_mossy(.14)

## Only the light in the windows: title_stage.gd lays it over the tower and lets it breathe.
func _title_lights() -> void:
	var middle: int=75
	for k in STOREYS:
		var s: Dictionary=_storey(k)
		for bay in 3:
			var x: int=middle-s.half+int((bay+.5)*s.half*2/3.0)
			var wide: int=int(s.half*.44)
			if bay==1: _paper(x-wide/2,s.foot-s.high+10,wide,s.high-11,1.0)
			else: _paper(x-wide/2,s.foot-s.high+11,wide,11,1.0)
		# In the lowest hall somebody is still awake.
		if k==0:
			for row: Array in [[-3,13,5],[-4,8,7],[-4,3,8]]: c.box(middle+row[0]+1,s.foot-row[1],row[2],mini(5,row[1]),Color("7a4420"))
			c.disc(Vector2(middle+1,s.foot-17),3.4,Color("7a4420"))

## The terrace on which he waits for the morning: old slabs, moss between them, ferns along the edge.
func _title_terrace() -> void:
	var edge: int=11
	for row in 5:
		var high: int=[7,12,11,12,15][row]
		var y: int=edge+[0,7,19,30,42][row]
		var x: int=-int(c.chance(row,1,5)*20)
		while x<c.w-4:
			var wide: int=int(22+c.chance(x,row,7)*22) if row>0 else int(34+c.chance(x,row,7)*16)
			if x+wide>c.w-14: wide=c.w-4-x
			_block(x,y,wide,high,[Color("1c2422"),Color("2c3834"),Color("42524a"),Color("5d6f62"),Color("80927e"),Color("a9b694")] if row>0 else [Color("2f3b36"),Color("4a5a50"),Color("6a7c6c"),Color("8ea088"),Color("b4c2a0"),Color("dce2bc")],(.44 if row>0 else .62)-.04*row+.14*(c.chance(x,row,8)-.5))
			c.box(x+wide-1,y,1,high,Color("121a18"))
			# A crack here and there.
			if c.chance(x,row,9)>.66 and row>0:
				var at:=Vector2(x+wide*.5,y+1)
				for q in high-2:
					c.dot(at,Color("141c1a"))
					at+=Vector2(c.rng.randi_range(-1,1),1)
			x+=wide
		c.box(0,y+high-1,c.w-4,1,Color("101816"))
	_mossy(.34)
	# Grass and small ferns on the edge; they thin out where his feet and the lantern are.
	for k in 90:
		var x: float=c.rng.randf()*(c.w-8)
		if absf(x-215)<26 or c.noise(x,0,14,1,77)<.42: continue
		for q in 3:
			var high: float=c.rng.randf_range(2,8)
			c.line(Vector2(x+q,edge),Vector2(x+q+c.rng.randf_range(-3,3),edge-high),LEAF[1+c.rng.randi()%4])
	for x: int in [24,98,142,262,322]:
		for side in [-1,1]:
			for q in 9:
				var at:=Vector2(x+side*q*1.2,edge-7*sin(minf(1.0,q/8.0)*PI*.72))
				if q==8: c.line(Vector2(x,edge),at,LEAF[1])
				c.box(int(at.x),int(at.y),1,3,LEAF[2+(q%2)])
				c.dot(at,LEAF[4])
	# Petals that came down during the night.
	for k in 46:
		var x: int=c.rng.randi()%(c.w-8)
		c.box(x,edge-1+(c.rng.randi()%2),2,1,BLOSSOM[2+c.rng.randi()%3])

## A bough of the cherry tree that reaches into the picture from the upper right.
func _title_bough() -> void:
	var from:=Vector2(c.w+4,6)
	var tips: Array[Vector2]=[]
	for bough: Array in [[Vector2(150,20),Vector2(96,26),Vector2(34,52),6.0],[Vector2(160,30),Vector2(128,58),Vector2(92,80),4.0],[Vector2(150,10),Vector2(104,8),Vector2(58,14),3.6],[Vector2(176,40),Vector2(164,64),Vector2(150,86),3.0]]:
		var path: Array[Vector2]=[from,bough[0],bough[1],bough[2]]
		for k in 3:
			c.stroke(path[k],path[k+1],bough[3]*(1.0-k*.3),bough[3]*(.7-k*.24),BARK[2])
			c.line(path[k]+Vector2(0,-bough[3]*(.6-k*.2)),path[k+1]+Vector2(0,-bough[3]*(.4-k*.14)),BARK[4])
			c.line(path[k]+Vector2(0,bough[3]*(.7-k*.24)),path[k+1]+Vector2(0,bough[3]*(.5-k*.18)),BARK[1])
			for q in 4:
				var twig: Vector2=path[k].lerp(path[k+1],c.rng.randf())
				var end: Vector2=twig+Vector2(c.rng.randf_range(-20,4),c.rng.randf_range(-12,16))
				c.stroke(twig,end,1.2,.6,BARK[2])
				tips.append(end)
			tips.append(path[k+1])
	for layer in 3:
		for tip in tips:
			if tip.x>c.w+6: continue
			for q in 2:
				var at: Vector2=tip+Vector2(c.rng.randf_range(-9,9),c.rng.randf_range(-6,6)-layer*2)
				c.tuft(at,c.rng.randf_range(6,11)-layer*2,c.rng.randf_range(4,7)-layer,BLOSSOM.slice(0,3) if layer==0 else BLOSSOM.slice(0,4) if layer==1 else BLOSSOM.slice(1))
	# Single blossoms with five petals, and buds.
	for tip in tips:
		if c.rng.randf()<.35: continue
		var at: Vector2=(tip+Vector2(c.rng.randf_range(-8,8),c.rng.randf_range(-6,6))).round()
		for q in 5: c.dot(at+Vector2.from_angle(q*TAU/5.0-PI/2)*1.9,BLOSSOM[4])
		c.dot(at,Color("d85a78"))

## One stroke of a broad brush under the name of the game: full at first, dry where it ends.
func _title_stroke() -> void:
	for x in c.w:
		var t: float=float(x)/c.w
		var middle: float=5.4-sin(t*PI)*1.3+t*.8
		var half: float=(4.3 if t>.02 else 2.6)*(1.0-t*.42)
		for y in c.h:
			var u: float=(y+.5-middle)/half
			if absf(u)>1.0: continue
			# The hairs of the brush run dry one after another.
			var hair: float=c.chance(y,3,11)*.55+c.chance(x/7,y,13)*.45
			if hair<(t-.42)*1.5: continue
			c.put(x,y,c.tone([SCARF[0],SCARF[1],SCARF[2],SCARF[3]],.66-u*.34+(c.chance(x/9,y,17)-.5)*.3,x,y,.5))

## The red seal in the corner of every picture: "heart".
func _seal() -> void:
	for y in c.h:
		for x in c.w:
			var rim: bool=x in [0,c.w-1] or y in [0,c.h-1]
			if rim and c.chance(x,y,5)<.34 or x in [0,c.w-1] and y in [0,c.h-1]: continue
			c.put(x,y,c.tone([SCARF[0],SCARF[1],SCARF[2]],.74-y/50.0+(c.chance(x,y,7)-.5)*.3,x,y,.5))
	for stroke: Array in [[Vector2(3,7),Vector2(2,10)],[Vector2(5,5),Vector2(5,10)],[Vector2(5,11),Vector2(10,11)],[Vector2(10,10),Vector2(10,9)],[Vector2(7,4),Vector2(8,6)],[Vector2(11,5),Vector2(12,8)]]: c.line(stroke[0],stroke[1],PAPER[2])

## A petal in six steps of its fall.
func _petals() -> void:
	for k in 6:
		var turn: float=k*PI/6.0
		var flat: float=absf(cos(turn))*.7+.3
		for y in 6:
			for x in 6:
				var d: Vector2=(Vector2(x,y)-Vector2(2.5,2.5)).rotated(-turn*.8)
				d.y/=flat
				if (d/Vector2(2.9,1.9)).length()<1.0: c.put(k*6+x,y,BLOSSOM[4] if d.y<-.4 else BLOSSOM[3] if d.x<1.0 else BLOSSOM[2])

# --- The people of the story --------------------------------------------------------------------------------
# All of them look to the right; `side` of _figure() turns them round. Lengths are in dots at zoom 1.

var zoom: float=1.0

func _person(at: Vector2,side: float,size: float,paint: Callable,rim: Color=Color(0,0,0,0),from: Vector2=Vector2.RIGHT) -> void:
	zoom=size
	_figure(at,side,func(f: LandPainter) -> void:
		f.stretch=Vector2(side,1)*size
		paint.call(f),rim,from)
	zoom=1.0

func _ball(f: LandPainter,at: Vector2,r: float,colour: Color) -> void: f.disc(at,r*zoom,colour)
func _bar(f: LandPainter,a: Vector2,b: Vector2,ra: float,rb: float,colour: Color) -> void: f.stroke(a,b,ra*zoom,rb*zoom,colour)

## Paints something turned around a point (a bowed head).
func _turned(f: LandPainter,pivot: Vector2,angle: float,paint: Callable) -> void:
	f.pivot=pivot*f.stretch
	f.turn=angle*signf(f.stretch.x)
	paint.call()
	f.turn=0.0

## A face in profile, no longer young. `closed`: the eyes are shut.
func _face(f: LandPainter,h: Vector2,skin: Array,lit: float,closed: bool,old: bool=true) -> void:
	_form(f,[h+Vector2(-7,-6),h+Vector2(0,-9),h+Vector2(6,-7.5),h+Vector2(7.6,-3),h+Vector2(7.4,-1.4),h+Vector2(10.4,2.2),h+Vector2(8.4,3.2),h+Vector2(8.8,5),h+Vector2(7.6,8),h+Vector2(2,9.5),h+Vector2(-6,6)],skin,lit,[],.5)
	_ball(f,h+Vector2(-2.6,1.4),1.7,skin[1])
	f.dot(h+Vector2(-2.6,1.4),skin[0])
	f.line(h+Vector2(4,-.6),h+Vector2(7,-.6),INK if not closed else skin[0])
	if not closed: f.dot(h+Vector2(6,.2),INK)
	else: f.line(h+Vector2(4,.4),h+Vector2(6.4,.6),skin[0])
	f.line(h+Vector2(6.4,5.4),h+Vector2(8.4,5.2),skin[0])
	if old:
		f.line(h+Vector2(2.4,1.6),h+Vector2(3.2,4.4),skin[1])
		f.line(h+Vector2(1,-5.6),h+Vector2(5.4,-5.4),skin[1])

## The Old Ronin on his knees. `arm`: "rest" on his thighs, "offer" the letter with both hands.
func _old_ronin(f: LandPainter,lit: float,arm: String,closed: bool=false) -> void:
	# The end of his scarf lies behind him.
	_form(f,[Vector2(-4,-60),Vector2(-12,-56),Vector2(-20,-44),Vector2(-30,-30),Vector2(-42,-24),Vector2(-40,-18),Vector2(-27,-22),Vector2(-15,-34),Vector2(-8,-48)],SCARF,lit,[[Vector2(-10,-52),Vector2(-34,-24)]])
	# The far arm, when he holds something out.
	if arm=="offer": _limb(f,Vector2(4,-50),Vector2(17,-37),5,4.6,IVORY.slice(0,3)+[IVORY[2]],lit)
	_form(f,[Vector2(-17,-22),Vector2(8,-25),Vector2(27,-17),Vector2(35,-8),Vector2(36,0),Vector2(-30,0),Vector2(-31,-7)],NAVY,lit,[[Vector2(-10,-20),Vector2(-20,-1)],[Vector2(0,-21),Vector2(-4,-1)],[Vector2(9,-20),Vector2(12,-1)],[Vector2(18,-16),Vector2(24,-1)]])
	_form(f,[Vector2(-16,-20),Vector2(-17,-38),Vector2(-11,-56),Vector2(5,-58),Vector2(12,-46),Vector2(12,-21)],IVORY,lit,[[Vector2(-9,-52),Vector2(-11,-22)],[Vector2(3,-40),Vector2(1,-22)]])
	# The collar, and the cord of his trousers.
	f.line(Vector2(5,-57),Vector2(10,-42),IVORY[0])
	_bar(f,Vector2(-15,-22),Vector2(11,-23),1.6,1.6,NAVY[1])
	f.line(Vector2(-14,-23),Vector2(10,-24),NAVY[3])
	var h:=Vector2(5,-69)
	_turned(f,Vector2(0,-58),.16 if arm=="offer" else .05,func() -> void:
		_face(f,h,SKIN,lit,closed)
		# White hair, tied high with a red cord, and a long beard.
		_form(f,[h+Vector2(-5,-9),h+Vector2(-9,-14),h+Vector2(-8,-19),h+Vector2(-3,-21),h+Vector2(1,-17),h+Vector2(1,-10)],WHITE_HAIR,lit,[],.5)
		_form(f,[h+Vector2(-9.6,9),h+Vector2(-11,-2),h+Vector2(-8,-9),h+Vector2(-1,-11.4),h+Vector2(5.6,-8.4),h+Vector2(5,-6),h+Vector2(0,-5),h+Vector2(-2,-1),h+Vector2(-4,1),h+Vector2(-4,8)],WHITE_HAIR,lit,[[h+Vector2(-7,-6),h+Vector2(-8,7)],[h+Vector2(-2,-9),h+Vector2(-5,-1)]],.5)
		_bar(f,h+Vector2(-6,-11.4),h+Vector2(0,-12.4),1.2,1.2,SCARF[2])
		_form(f,[h+Vector2(0,5.4),h+Vector2(6,3.8),h+Vector2(8.4,4.4),h+Vector2(9.4,8),h+Vector2(8,15),h+Vector2(4.4,20),h+Vector2(1,13)],WHITE_HAIR,lit,[[h+Vector2(4,7),h+Vector2(4.6,17)]],.5)
		f.line(h+Vector2(4,-3.4),h+Vector2(7.6,-3),WHITE_HAIR[3]))
	# The scarf around his neck.
	_form(f,[Vector2(-12,-61),Vector2(-4,-64),Vector2(6,-60),Vector2(7,-55),Vector2(-3,-52),Vector2(-12,-55)],SCARF,lit,[[Vector2(-9,-60),Vector2(3,-56)]])
	if arm=="offer":
		_limb(f,Vector2(-3,-50),Vector2(10,-35),6.4,5.8,IVORY,lit)
		_limb(f,Vector2(10,-35),Vector2(24,-37),5.6,4.8,IVORY,lit)
		f.line(Vector2(1,-36),Vector2(11,-29),IVORY[0])
		_limb(f,Vector2(26,-38),Vector2(33,-40),2.6,2.3,SKIN,lit)
		f.line(Vector2(33,-41),Vector2(36,-41),SKIN[2])
	else:
		_limb(f,Vector2(-4,-50),Vector2(1,-34),6.2,5.6,IVORY,lit)
		_limb(f,Vector2(1,-34),Vector2(13,-26),5.4,4.6,IVORY,lit)
		f.line(Vector2(-5,-44),Vector2(-3,-32),IVORY[0])
		_limb(f,Vector2(15,-25),Vector2(20,-23),2.5,2.2,SKIN,lit)

## Lord Kurogane on his knees, in what is left of his armour. `arm`: "ground" holds him up, "take" reaches.
func _lord(f: LandPainter,lit: float,arm: String,bow: float,closed: bool=true) -> void:
	# The torn cape lies around him.
	_form(f,[Vector2(-4,-60),Vector2(-14,-58),Vector2(-24,-40),Vector2(-34,-20),Vector2(-52,-6),Vector2(-64,-3),Vector2(-58,0),Vector2(-46,-1),Vector2(-42,0),Vector2(-20,0),Vector2(-10,-20)],CAPE,lit,[[Vector2(-14,-52),Vector2(-40,-4)],[Vector2(-10,-44),Vector2(-26,-2)]])
	if arm=="take": _limb(f,Vector2(5,-50),Vector2(18,-38),5,4.4,PLATE.slice(0,3)+[PLATE[2]],lit)
	# Greaves under the plates of the skirt.
	_form(f,[Vector2(-24,-8),Vector2(28,-9),Vector2(35,-5),Vector2(35,0),Vector2(-28,0)],PLATE,lit)
	_plates(f,[Vector2(-20,-22),Vector2(-2,-25),Vector2(-3,-4),Vector2(-25,-3)],lit)
	_plates(f,[Vector2(-3,-25),Vector2(12,-24),Vector2(16,-5),Vector2(-2,-4)],lit)
	_plates(f,[Vector2(12,-24),Vector2(24,-18),Vector2(33,-7),Vector2(17,-5)],lit,5,.42)
	# The breast, split by the last cut: under it an old grey shirt.
	_plates(f,[Vector2(-17,-22),Vector2(-18,-42),Vector2(-11,-58),Vector2(5,-60),Vector2(14,-47),Vector2(13,-24)],lit)
	_form(f,[Vector2(3,-57),Vector2(8,-54),Vector2(4,-46),Vector2(9,-41),Vector2(3,-33),Vector2(7,-27),Vector2(1,-26),Vector2(-1,-35),Vector2(3,-42),Vector2(-1,-49)],[Color("4a4044"),Color("746668"),Color("9a8a86")],lit)
	_form(f,[Vector2(-17,-26),Vector2(13,-28),Vector2(13,-22),Vector2(-18,-20)],CAPE,lit,[[Vector2(-14,-22),Vector2(10,-25)]])
	_form(f,[Vector2(6,-27),Vector2(12,-27),Vector2(15,-12),Vector2(10,-10)],CAPE,lit)
	var h:=Vector2(8,-70)
	_turned(f,Vector2(0,-58),bow,func() -> void:
		# The hair behind, the face, and the strands that fall over it.
		_form(f,[h+Vector2(-9,-4),h+Vector2(-3,-8),h+Vector2(-2,10),h+Vector2(-3,24),h+Vector2(-8,33),h+Vector2(-13,27),h+Vector2(-12,8)],WHITE_HAIR.slice(0,3),lit,[[h+Vector2(-7,0),h+Vector2(-9,28)]],.5)
		_face(f,h,SKIN,lit,closed)
		_form(f,[h+Vector2(-9.4,8),h+Vector2(-10.6,-3),h+Vector2(-7,-10),h+Vector2(0,-11.6),h+Vector2(6.4,-8.6),h+Vector2(6,-6),h+Vector2(0,-4),h+Vector2(-2,1),h+Vector2(-3,10)],WHITE_HAIR,lit,[[h+Vector2(-6,-7),h+Vector2(-7,7)]],.5)
		_form(f,[h+Vector2(1,6),h+Vector2(7,4.6),h+Vector2(8.6,6),h+Vector2(7.6,11),h+Vector2(4,13.6),h+Vector2(1,10)],WHITE_HAIR.slice(0,3),lit,[],.5)
		for strand: Array in [[Vector2(5,-8),Vector2(10,2),Vector2(9,13)],[Vector2(2,-9),Vector2(5,0),Vector2(4,16)]]:
			f.line(h+strand[0],h+strand[1],WHITE_HAIR[2])
			f.line(h+strand[1],h+strand[2],WHITE_HAIR[1]))
	# The shoulder: its plate hangs by one cord.
	if arm=="take":
		_limb(f,Vector2(-4,-50),Vector2(9,-36),5.6,5.0,PLATE,lit)
		_limb(f,Vector2(9,-36),Vector2(23,-38),4.8,4.0,PLATE,lit)
		for k in 4: f.line(Vector2(11+k*3.4,-41.6),Vector2(12+k*3.4,-34),LACE[2] if k%2 else LACE[1])
		_limb(f,Vector2(25,-38),Vector2(32,-39),2.5,2.2,SKIN,lit)
		f.line(Vector2(31,-41),Vector2(34,-41),SKIN[2])
	else:
		_limb(f,Vector2(-2,-50),Vector2(6,-31),5.6,5.0,PLATE,lit)
		_limb(f,Vector2(6,-31),Vector2(25,-12),4.8,3.8,PLATE,lit)
		for k in 4: f.line(Vector2(9+k*3.6,-31+k*3.6),Vector2(5+k*3.6,-24+k*3.6),LACE[2] if k%2 else LACE[1])
		_limb(f,Vector2(26,-11),Vector2(32,-4),2.6,2.4,SKIN,lit)
		for q in 3: f.line(Vector2(30+q*2,-4),Vector2(33+q*2,-1),SKIN[2 if q<2 else 1])
	_plates(f,[Vector2(-16,-58),Vector2(-1,-61),Vector2(4,-46),Vector2(1,-37),Vector2(-5,-41),Vector2(-9,-34),Vector2(-16,-37)],lit,5,.3)

## His helmet: the bowl, the rows of the neck guard, the golden crescent.
func _helmet(f: LandPainter,lit: float) -> void:
	_plates(f,[Vector2(-20,-7),Vector2(12,-9),Vector2(18,0),Vector2(-24,0)],lit,4)
	_form(f,[Vector2(-15,-7),Vector2(-14,-16),Vector2(-7,-23),Vector2(3,-23),Vector2(10,-16),Vector2(11,-7)],PLATE,lit)
	for k in 4: f.line(Vector2(-10+k*5,-8),Vector2(-5+k*2.4,-22),PLATE[0] if k%2 else LACE[1])
	_form(f,[Vector2(9,-9),Vector2(18,-7),Vector2(20,-4),Vector2(10,-5)],PLATE,lit)
	for way: float in [-1.0,1.0]:
		_form(f,[Vector2(9,-10),Vector2(14,-11),Vector2(25,-20),Vector2(34,-37),Vector2(20,-26),Vector2(10,-17)] if way>0 else [Vector2(7,-11),Vector2(10,-15),Vector2(6,-27),Vector2(-2,-38),Vector2(1,-26),Vector2(4,-15)],LACE,lit,[],.5)
	_ball(f,Vector2(10,-12),2.6,LACE[2])
	_ball(f,Vector2(9.4,-12.6),1.3,LACE[3])

## Two old men seen from behind, side by side: the ronin upright, his lord leaning on him.
func _ronin_back(f: LandPainter,lit: float) -> void:
	_form(f,[Vector2(-15,-22),Vector2(15,-22),Vector2(27,-9),Vector2(29,0),Vector2(-29,0),Vector2(-27,-9)],NAVY,lit,[[Vector2(-7,-20),Vector2(-14,-1)],[Vector2(0,-20),Vector2(0,-1)],[Vector2(7,-20),Vector2(14,-1)]])
	_form(f,[Vector2(-14,-20),Vector2(-19,-30),Vector2(-18,-47),Vector2(-9,-57),Vector2(9,-57),Vector2(18,-47),Vector2(19,-30),Vector2(14,-20)],IVORY,lit,[[Vector2(0,-52),Vector2(0,-22)],[Vector2(-13,-46),Vector2(-12,-23)],[Vector2(13,-46),Vector2(12,-23)]])
	_bar(f,Vector2(-14,-22),Vector2(14,-22),2.2,2.2,NAVY[1])
	f.line(Vector2(-13,-23),Vector2(12,-23),NAVY[3])
	var h:=Vector2(1,-68)
	_form(f,[h+Vector2(-4,4),h+Vector2(4,4),h+Vector2(5,14),h+Vector2(-5,14)],SKIN,lit,[],.5)
	for way: float in [-1.0,1.0]: _ball(f,h+Vector2(way*9,1),2.2,SKIN[2 if way>0 else 1])
	_form(f,[h+Vector2(-7.6,7),h+Vector2(-9,-1),h+Vector2(-7,-7.6),h+Vector2(-2,-11),h+Vector2(2,-11),h+Vector2(7,-7.6),h+Vector2(9,-1),h+Vector2(7.6,7),h+Vector2(3,9),h+Vector2(0,8),h+Vector2(-3,9)],WHITE_HAIR,lit,[[h+Vector2(-1,-10),h+Vector2(-5,7)],[h+Vector2(1,-10),h+Vector2(4,7)],[h+Vector2(0,-10),h+Vector2(0,7)]],.5)
	_form(f,[h+Vector2(-2,-10),h+Vector2(-2.4,-14),h+Vector2(-4.4,-19),h+Vector2(-1,-21.4),h+Vector2(3.6,-18),h+Vector2(2.6,-14),h+Vector2(2,-10)],WHITE_HAIR,lit,[[h+Vector2(0,-13),h+Vector2(-1,-20)]],.5)
	_bar(f,h+Vector2(-2.4,-12),h+Vector2(2.4,-12),1.3,1.3,SCARF[2])
	# The scarf, and its two ends in the wind of the morning.
	_form(f,[Vector2(-10,-59),Vector2(9,-60),Vector2(11,-54),Vector2(0,-51),Vector2(-11,-53)],SCARF,lit,[[Vector2(-8,-56),Vector2(8,-56)]])
	_form(f,[Vector2(-8,-56),Vector2(-19,-58),Vector2(-31,-52),Vector2(-43,-56),Vector2(-55,-50),Vector2(-52,-46),Vector2(-42,-50),Vector2(-31,-46),Vector2(-19,-51),Vector2(-8,-51)],SCARF,lit,[[Vector2(-12,-54),Vector2(-30,-49)]])
	_form(f,[Vector2(-8,-53),Vector2(-17,-48),Vector2(-27,-44),Vector2(-37,-46),Vector2(-38,-42),Vector2(-27,-39),Vector2(-16,-43),Vector2(-7,-49)],SCARF.slice(0,3),lit)

func _lord_back(f: LandPainter,lit: float) -> void:
	_form(f,[Vector2(-16,-24),Vector2(16,-22),Vector2(28,-8),Vector2(30,0),Vector2(-28,0),Vector2(-26,-9)],PLATE,lit)
	_plates(f,[Vector2(-22,-20),Vector2(22,-18),Vector2(28,-4),Vector2(-26,-4)],lit)
	_turned(f,Vector2(0,-20),-.20,func() -> void:
		_plates(f,[Vector2(-15,-20),Vector2(-20,-32),Vector2(-18,-48),Vector2(-9,-57),Vector2(9,-57),Vector2(18,-48),Vector2(20,-32),Vector2(15,-20)],lit)
		_plates(f,[Vector2(12,-56),Vector2(24,-50),Vector2(27,-33),Vector2(16,-34)],lit,5,.3)
		# What is left of the cape.
		_form(f,[Vector2(-13,-56),Vector2(12,-57),Vector2(17,-38),Vector2(22,-18),Vector2(27,-2),Vector2(17,-6),Vector2(12,2),Vector2(4,-5),Vector2(-4,3),Vector2(-10,-5),Vector2(-18,0),Vector2(-18,-20),Vector2(-16,-40)],CAPE,lit,[[Vector2(-6,-52),Vector2(-9,-8)],[Vector2(3,-53),Vector2(5,-9)],[Vector2(9,-50),Vector2(16,-10)]])
		_bar(f,Vector2(-12,-55),Vector2(11,-56),2.0,2.0,LACE[1])
		f.line(Vector2(-12,-56.6),Vector2(10,-57.6),LACE[3]))
	# His head has sunk on the shoulder beside him; his hair hangs loose.
	_turned(f,Vector2(0,-20),-.34,func() -> void:
		var h:=Vector2(-2,-69)
		_form(f,[h+Vector2(-9,8),h+Vector2(-10,-2),h+Vector2(-7,-9),h+Vector2(0,-11),h+Vector2(7,-9),h+Vector2(10,-1),h+Vector2(10,12),h+Vector2(8,27),h+Vector2(3,22),h+Vector2(0,31),h+Vector2(-4,23),h+Vector2(-8,26)],WHITE_HAIR,lit,[[h+Vector2(-4,-8),h+Vector2(-5,21)],[h+Vector2(1,-9),h+Vector2(1,26)],[h+Vector2(6,-6),h+Vector2(6,20)]],.5))

## The young lord, one knee on the grass, with a wooden sword on his open hands.
func _young_lord(f: LandPainter,lit: float) -> void:
	var coat: Array=[Color("241f2c"),Color("3a3244"),Color("54495e"),Color("776a80")]
	var black: Array=[Color("120e14"),Color("221a22"),Color("3a2e34"),Color("5c4c50")]
	_limb(f,Vector2(5,-52),Vector2(19,-40),5,4.6,coat.slice(0,3)+[coat[2]],lit)
	# The leg behind, the knee in front.
	_form(f,[Vector2(-15,-24),Vector2(6,-26),Vector2(25,-26),Vector2(31,-20),Vector2(29,0),Vector2(19,0),Vector2(17,-13),Vector2(2,-8),Vector2(-6,0),Vector2(-32,0),Vector2(-30,-7)],NAVY,lit,[[Vector2(-6,-22),Vector2(-18,-2)],[Vector2(4,-22),Vector2(-2,-6)],[Vector2(22,-22),Vector2(23,-2)]])
	_form(f,[Vector2(18,-3),Vector2(30,-3),Vector2(35,0),Vector2(18,0)],[BARK[0],BARK[1],BARK[3],BARK[4]],lit)
	_form(f,[Vector2(-17,-16),Vector2(-18,-40),Vector2(-11,-58),Vector2(6,-60),Vector2(13,-48),Vector2(13,-22),Vector2(7,-16)],coat,lit,[[Vector2(-9,-54),Vector2(-11,-20)],[Vector2(4,-42),Vector2(2,-20)]])
	f.line(Vector2(5,-59),Vector2(10,-40),IVORY[3])
	f.line(Vector2(6,-59),Vector2(11,-40),IVORY[1])
	# His crest on the back of the coat.
	_ball(f,Vector2(-11,-45),3.2,IVORY[2])
	_ball(f,Vector2(-11,-45),1.5,coat[1])
	var h:=Vector2(6,-71)
	_turned(f,Vector2(0,-60),.12,func() -> void:
		_form(f,[h+Vector2(-6,4),h+Vector2(4,6),h+Vector2(3,15),h+Vector2(-7,15)],SKIN.slice(0,3),lit,[],.5)
		_face(f,h,SKIN,lit,false,false)
		_form(f,[h+Vector2(-9,7),h+Vector2(-10.4,-2),h+Vector2(-7,-9),h+Vector2(0,-11.6),h+Vector2(6,-8.8),h+Vector2(6,-6.4),h+Vector2(0,-4.6),h+Vector2(-2,0),h+Vector2(-4,7)],black,lit,[],.5)
		_form(f,[h+Vector2(-8,-9),h+Vector2(-8,-13.6),h+Vector2(-5,-15.4),h+Vector2(4,-15),h+Vector2(6,-13),h+Vector2(-4,-12.4),h+Vector2(-4,-10)],black,lit,[],.5)
		f.line(h+Vector2(-4,-12),h+Vector2(5,-12.4),INK)
		f.line(h+Vector2(-8,-11),h+Vector2(-5,-11),IVORY[3])
		f.line(h+Vector2(4,-3.4),h+Vector2(8,-3),black[0])
		f.line(h+Vector2(6,4.4),h+Vector2(9,4.6),black[1]))
	_limb(f,Vector2(-3,-51),Vector2(11,-37),6.4,5.8,coat,lit)
	_limb(f,Vector2(11,-37),Vector2(25,-40),5.6,4.8,coat,lit)
	_limb(f,Vector2(27,-41),Vector2(34,-43),2.6,2.3,SKIN,lit)
	f.line(Vector2(34,-44),Vector2(37,-44),SKIN[2])

## The boy: a white jacket, trousers that are too wide for him, and a long red scarf.
func _boy(f: LandPainter,lit: float) -> void:
	var black: Array=[Color("120e14"),Color("221a22"),Color("3a2e34"),Color("5c4c50")]
	for x: float in [-5.0,4.0]:
		_limb(f,Vector2(x,-8),Vector2(x,-2),2.2,2.0,SKIN,lit)
		_form(f,[Vector2(x-3,-2),Vector2(x+4,-2),Vector2(x+6,0),Vector2(x-3,0)],[BARK[1],BARK[3],BARK[4]],lit)
	_form(f,[Vector2(-8,-27),Vector2(8,-27),Vector2(13,-6),Vector2(1,-5),Vector2(-1,-6),Vector2(-12,-5)],NAVY,lit,[[Vector2(-3,-25),Vector2(-6,-6)],[Vector2(3,-25),Vector2(5,-6)]])
	_form(f,[Vector2(-9,-25),Vector2(-10,-36),Vector2(-6,-43),Vector2(6,-43),Vector2(10,-36),Vector2(9,-25)],IVORY,lit,[[Vector2(-4,-40),Vector2(-5,-26)]])
	f.line(Vector2(4,-42),Vector2(7,-34),IVORY[0])
	for k in 2: _limb(f,Vector2(1+k*3,-38),Vector2(11+k*2,-35-k*2),3.6,3.2,IVORY,lit)
	for k in 2: _limb(f,Vector2(14+k*2,-35-k*2),Vector2(19+k*2,-37-k*2),1.7,1.6,SKIN,lit)
	var h:=Vector2(1,-52)
	_turned(f,Vector2(0,-44),-.14,func() -> void:
		_form(f,[h+Vector2(-6,-4),h+Vector2(0,-7.4),h+Vector2(5.6,-5),h+Vector2(6.2,-1),h+Vector2(7.8,1.4),h+Vector2(6.4,2.2),h+Vector2(6,5.4),h+Vector2(1,7.4),h+Vector2(-5,5)],SKIN,lit,[],.5)
		_form(f,[h+Vector2(-7,5),h+Vector2(-8,-2),h+Vector2(-5,-8),h+Vector2(1,-9),h+Vector2(6,-6),h+Vector2(4,-3.4),h+Vector2(-1,-3),h+Vector2(-2,1),h+Vector2(-4,5)],black,lit,[],.5)
		_form(f,[h+Vector2(-5,-8),h+Vector2(-8,-12),h+Vector2(-12,-13),h+Vector2(-11,-9),h+Vector2(-7,-5)],black,lit,[],.5)
		f.line(h+Vector2(-7.4,-9),h+Vector2(-6,-6.6),IVORY[3])
		f.line(h+Vector2(3,-.4),h+Vector2(5,-.4),INK)
		f.dot(h+Vector2(4.4,.4),INK)
		f.line(h+Vector2(3.6,4),h+Vector2(5.6,3.4),SKIN[0]))

# --- The ending ------------------------------------------------------------------------------------------------

## Ground seen from the side and a little from above: lighter and darker patches that lie flat.
func _floor(top: int,ramp: Array,bright: float,rough: float,seed_value: int) -> void:
	for y in range(top,c.h):
		var near: float=float(y-top)/(c.h-top)
		for x in c.w:
			var patch: float=c.clouds_of(x,y*3.2,10,26,seed_value)-.5
			c.put(x,y,c.tone(ramp,bright-near*.16+patch*rough+(c.chance(x,y,seed_value+4)-.5)*.10,x,y,.8))

## A thread of smoke that widens, bends and comes apart on its way from `from` to `to`.
func _smoke(from: Vector2,to: Vector2,thin: float,wide: float,colours: Array,power: float) -> void:
	for y in range(int(to.y),int(from.y)):
		var t: float=(from.y-y)/(from.y-to.y)
		var middle: float=lerpf(from.x,to.x,t*t)+sin(t*9.0)*wide*.34*t
		var half: float=lerpf(thin,wide,t)
		for x in range(int(middle-half),int(middle+half)+1):
			var u: float=(x-middle)/half
			var share: float=(1.0-u*u)*power*(1.0-t*.75)*(.45+1.1*c.clouds_of(x,y*.8,40,20,63))
			if share>c.dither(x,y): c.put(x,y,c.tone(colours,.62-u*.4,x,y,.6))

func _beam(a: Vector2,b: Vector2,r: float,hot: float=0.0) -> void:
	c.stroke(a,b,r,r*.9,BARK[0])
	c.stroke(a+Vector2(0,-r*.3),b+Vector2(0,-r*.3),r*.6,r*.5,BARK[1])
	c.line(a+Vector2(0,-r),b+Vector2(0,-r*.9),BARK[3])
	if hot>0.0:
		for q in int(a.distance_to(b)*hot): c.dot(a.lerp(b,c.rng.randf())+Vector2(0,c.rng.randf_range(-r,r)),FIRE[2 if c.rng.randf()<.6 else 3])

## The face of the demon, in the smoke that leaves him: horns, brows, eyes without light, fangs. The game
## lets it rise and fade (story_picture.gd).
func _demon() -> void:
	var at:=Vector2(55,62)
	var g: LandPainter=Painter.new(c.w,c.h,9)
	g.wrap_x=false
	g.origin=at
	var deep: Array[Color]=[Color("2a0a10"),Color("561216"),Color("8a221a"),Color("c84a22"),Color("ff9a48")]
	for side: float in [-1.0,1.0]:
		for q in 26:
			var t: float=q/25.0
			g.disc(Vector2(side*(15+t*26-t*t*6),-22-t*30-sin(t*PI)*-6),5.4*(1.0-t*.86),deep[2 if t<.5 else 3])
	g.poly([Vector2(-26,-20),Vector2(-14,-31),Vector2(0,-34),Vector2(14,-31),Vector2(26,-20),Vector2(30,0),Vector2(22,18),Vector2(12,30),Vector2(0,35),Vector2(-12,30),Vector2(-22,18),Vector2(-30,0)],deep[2])
	g.poly([Vector2(-22,2),Vector2(-10,8),Vector2(0,4),Vector2(10,8),Vector2(22,2),Vector2(18,17),Vector2(0,24),Vector2(-18,17)],deep[1])
	for side: float in [-1.0,1.0]:
		g.poly([Vector2(side*3,-9),Vector2(side*12,-15),Vector2(side*25,-20),Vector2(side*23,-14),Vector2(side*12,-8)],deep[3])
		g.poly([Vector2(side*5,-5),Vector2(side*13,-9),Vector2(side*21,-10),Vector2(side*17,-3),Vector2(side*9,-1)],deep[0])
		g.poly([Vector2(side*9,-4),Vector2(side*15,-7),Vector2(side*18,-7),Vector2(side*14,-3)],deep[4])
		g.poly([Vector2(side*11,12),Vector2(side*16,11),Vector2(side*14,25)],deep[4])
		g.poly([Vector2(side*4,15),Vector2(side*8,14),Vector2(side*6,20)],deep[3])
	g.poly([Vector2(-3,-4),Vector2(3,-4),Vector2(7,4),Vector2(0,7),Vector2(-7,4)],deep[3])
	for y in c.h:
		for x in c.w:
			var dot: Color=g.img.get_pixel(x,y)
			if dot.a<=0.0: continue
			var gone: float=c.clouds_of(x,y,11,8,57)
			var share: float=clampf(1.42-gone*1.5-absf(x-at.x)*.004-maxf(0.0,y-at.y)*.012,0.0,1.0)
			if share>c.dither(x,y)*.95: c.img.set_pixel(x,y,Color(dot,.82))

## 1. The demon's fire gutters out. In the ashes kneels an old man in broken armour.
func _ember() -> void:
	_sky([Color("160a12"),Color("260c14"),Color("3e1218"),Color("641c1a"),Color("96301c"),Color("cc5a26"),Color("f08c3c")],156)
	for k in 9: c.cloud(Vector2(c.rng.randf_range(-20,400),c.rng.randf_range(24,92)),c.rng.randf_range(90,180),c.rng.randf_range(14,26),[Color("150a10"),Color("240e14"),Color("3c161a"),Color("5e241e")],11,.5)
	# Roofs of the burning town, then the keep, black against its own fire.
	_shine(Vector2(300,112),120,Color("ff9440",.9),1.15)
	for house: Array in [[16,30],[58,24],[96,28],[134,20],[212,26],[372,30]]: c.house(Vector2(house[0],156),house[1],house[1]*.6,[Color("1a0c0e"),Color("2a1214"),Color("3a1a18")],[Color("12080b"),Color("1e0d10"),Color("321614"),Color("5a2a1c")],Color("ffae52"))
	c.keep(Vector2(300,158),4,112,[Color("1a0e10"),Color("301a1a"),Color("4a2a24"),Color("6a4030"),Color("93603e")],[Color("10090c"),Color("1c1014"),Color("30191a"),Color("5a2c20")],[Color("140b0d"),Color("281618"),Color("402624"),Color("5c3a30")],Color("ffc470"))
	_floor(154,[Color("170d10"),Color("281619"),Color("3e2624"),Color("5a3a32"),Color("7c5544")],.52,.9,71)
	# Cracks in which it still glows.
	for k in 15:
		var at:=Vector2(c.rng.randf_range(0,380),c.rng.randf_range(160,198))
		var way: float=c.rng.randf_range(-.5,.5)
		for q in c.rng.randi_range(8,26):
			c.dot(at,FIRE[1+int(c.rng.randf()*2.4)])
			if q%5==0: c.dot(at+Vector2(0,1),FIRE[0])
			at+=Vector2(1,sin(way+q*.5)*.5)
	for beam: Array in [[Vector2(-4,170),Vector2(46,160),4.0],[Vector2(20,176),Vector2(34,140),3.4],[Vector2(236,168),Vector2(282,160),3.6],[Vector2(330,182),Vector2(384,166),4.4],[Vector2(352,178),Vector2(366,144),3.2]]: _beam(beam[0],beam[1],beam[2],.9)
	# What the fight has left: his sword, broken; tiles; a banner.
	c.stroke(Vector2(64,192),Vector2(92,184),1.4,1.0,IRON[4])
	c.line(Vector2(64,191),Vector2(92,183),Color("e8f0f6"))
	for q in 20: c.box(c.rng.randi()%370,164+c.rng.randi()%34,c.rng.randi_range(3,6),2,TILE[1+c.rng.randi()%3])
	_shine(Vector2(150,186),56,Color("e8682c",.55),.8)
	_person(Vector2(150,189),-1,1.22,func(f: LandPainter) -> void: _lord(f,-1.0,"ground",.42),Color("ffb060",.62),Vector2.RIGHT)
	_person(Vector2(226,191),1,1.1,func(f: LandPainter) -> void: _helmet(f,-1.0),Color("ffb060",.55),Vector2.RIGHT)
	# Half of his mask.
	_figure(Vector2(92,196),1,func(f: LandPainter) -> void:
		_form(f,[Vector2(-6,0),Vector2(-7,-6),Vector2(-2,-10),Vector2(3,-9),Vector2(1,-5),Vector2(3,-2),Vector2(0,0)],IVORY,1.0,[],.5)
		f.line(Vector2(-4,-6),Vector2(-1,-5),SCARF[1])
		f.line(Vector2(-4,-2),Vector2(-1,-2),INK))

## 2. He breaks the seal with shaking hands.
func _letter() -> void:
	_sky([Color("2a2038"),Color("45304a"),Color("704252"),Color("a45c50"),Color("d8864f"),Color("f6b66c"),Color("ffdc9c")],150)
	for k in 8: c.cloud(Vector2(c.rng.randf_range(90,300),c.rng.randf_range(34,96)),c.rng.randf_range(60,130),c.rng.randf_range(8,15),[Color("5a3a4c"),Color("8c5650"),Color("cc8456"),Color("f8c484")],9,.4)
	_shine(Vector2(192,122),90,Color("fff0c0",.8),1.0)
	c.mountains(96,40,8,23,[Color("4a3450"),Color("60425a"),Color("7c5664"),Color("a0706c")])
	c.wooded_hill(122,22,7,29,[Color("2c2034"),Color("3c2a3c"),Color("523a46"),Color("70504e")],5,3,6)
	# The highest room of the keep. The wall towards the mountains is gone.
	var wood: Array[Color]=[Color("100a0d"),Color("1e1418"),Color("322224"),Color("4a3330"),Color("6a4a3e"),Color("94694e")]
	_floor(150,[Color("1c1216"),Color("32211f"),Color("50352c"),Color("77503c"),Color("a8764e"),Color("d8a468")],.56,.16,83)
	var y: int=151
	for board in 8:
		for x in c.w:
			c.put(x,y,wood[0])
			var middle: float=absf(x-190)/190.0
			if c.chance(x/5,board,3)>.35: c.put(x,y+1,c.tone([wood[3],wood[4],Color("c08a58"),Color("f0bc7a")],1.0-middle*1.3,x,y,.8))
		for q in 5: c.box(int(c.chance(q,board,5)*376),y,1,3+board,wood[0])
		y+=3+board
	_shine(Vector2(190,168),100,Color("ffc67a",.55),.9)
	# Left: paper doors, torn; behind them it is already bright.
	c.box(0,18,92,133,wood[1])
	for panel in 2:
		var x: int=6+panel*42
		for yy in 118:
			for xx in 38:
				var light: float=.80-absf(xx-19)/60.0-yy/260.0+panel*.08+(c.noise(x+xx,yy,30,22,7)-.5)*.3
				c.put(x+xx,26+yy,c.tone([Color("6e4a44"),Color("a06f54"),Color("cf9a66"),Color("efc88c"),Color("fce6b4")],light,xx,yy,.6))
		for q in range(0,39,9): c.box(x+q,26,1,118,wood[2])
		for q in range(0,119,13): c.box(x,26+q,38,1,wood[2])
		c.box(x,118,38,26,wood[2])
		c.box(x,118,38,1,wood[4])
	# Some panes are gone: there the sky looks in, and a rag of paper hangs from the wood.
	for pane: Array in [[0,1,2],[0,2,2],[0,2,3],[1,0,1],[1,3,5],[1,2,5],[0,0,6]]:
		var x: int=6+int(pane[0])*42+int(pane[1])*9+1
		var top: int=26+int(pane[2])*13+1
		for yy in 12:
			for xx in 8:
				var rag: float=c.chance(x+xx,top,23)*6.0
				if yy<rag: c.put(x+xx,top+yy,Color("fff2cc") if yy>rag-1.4 else Color("e8be80"))
				else: c.put(x+xx,top+yy,c.tone([Color("704252"),Color("a45c50"),Color("d8864f"),Color("f6b66c")],(top+yy-20)/110.0,x+xx,yy,.8))
	# Right: a folding screen with a pine on gold, its last leaf burnt.
	c.box(292,18,88,133,wood[1])
	for leaf in 3:
		var x: int=298+leaf*27
		var lean: int=3 if leaf%2 else 0
		for yy in 104:
			for xx in 26:
				var light: float=.74-xx/60.0-(.16 if leaf%2 else 0.0)+(c.noise(x+xx,yy,24,16,11)-.5)*.3-yy/300.0
				c.put(x+xx,42+lean+yy,c.tone([LACE[0],Color("8a6224"),Color("b98a38"),LACE[2],LACE[3]],light,xx,yy,.6))
		c.box(x,42+lean,26,2,wood[0])
		c.box(x,42+lean,1,104,wood[0])
		c.box(x,42+lean+102,26,2,wood[0])
	c.stroke(Vector2(312,142),Vector2(322,112),3.2,2.4,BARK[1])
	c.stroke(Vector2(322,112),Vector2(346,92),2.2,1.2,BARK[1])
	c.stroke(Vector2(320,116),Vector2(304,98),1.8,1.0,BARK[1])
	for at: Vector2 in [Vector2(304,94),Vector2(324,84),Vector2(340,90),Vector2(312,82),Vector2(330,98)]: for q in 3: c.tuft(at+Vector2(c.rng.randf_range(-6,6),c.rng.randf_range(-3,3)),8,3.4,[Color("1c2c22"),Color("2c4630"),Color("486a40"),Color("6c8c50")])
	for yy in range(40,152):
		for xx in range(350,380):
			if c.noise(xx,yy,20,12,13)*40.0+absf(yy-80)*.14<xx-352: c.put(xx,yy,wood[1] if c.chance(xx,yy,3)>.08 else FIRE[1])
	# Posts and beams, charred; the lintel has come down on one side.
	for x: int in [90,286]:
		_pillar(x+4,154,146,11,10,wood,0,.3)
		for q in 30: c.dot(Vector2(x+c.rng.randf_range(0,9),c.rng.randf_range(20,90)),wood[0])
	c.box(0,6,380,13,wood[2])
	c.box(0,6,380,1,wood[4])
	c.box(0,18,380,1,wood[0])
	for x in range(0,380,46): _block(x,0,9,8,wood,.4)
	_beam(Vector2(96,24),Vector2(168,46),4.2,.35)
	_beam(Vector2(250,20),Vector2(284,62),3.4,.35)
	# The railing outside, broken where somebody came through; a sparrow is the first guest.
	for part: Array in [[98,142],[232,284]]:
		c.timber(part[0],124,part[1]-part[0],3,RED)
		c.timber(part[0],134,part[1]-part[0],2,RED)
		for x in range(part[0],part[1],11): _pillar(x+1,151,28,3,3,RED,0,.1)
	for dot: Array in [[144,28,6,4],[148,25,4,4],[139,29,6,2],[136,28,4,1],[146,32,1,2],[148,32,1,2]]: c.box(dot[0],dot[1],dot[2],dot[3],Color("3a2624"))
	c.box(152,27,2,1,Color("1c1214"))
	c.box(149,26,2,1,Color("8a5a40"))
	c.box(145,30,4,1,Color("b88a64"))
	c.dot(Vector2(150.5,26.5),Color("fff0cc"))
	# His sword lies on his right side: nobody draws from there.
	c.stroke(Vector2(74,194),Vector2(160,197),1.9,1.5,Color("1c1620"))
	c.line(Vector2(74,193),Vector2(160,196),Color("54465c"))
	c.stroke(Vector2(54,193),Vector2(72,194),1.8,1.8,SCARF[1])
	for q in 5: c.dot(Vector2(56+q*4,193),LACE[2])
	c.stroke(Vector2(73,192),Vector2(73,196),1.6,1.6,LACE[1])
	_person(Vector2(126,189),1,1.24,func(f: LandPainter) -> void: _old_ronin(f,-1.0,"offer"),Color("ffdc9c",.74),Vector2.UP)
	_person(Vector2(256,189),-1,1.24,func(f: LandPainter) -> void: _lord(f,1.0,"take",.26,false),Color("ffdc9c",.66),Vector2.UP)
	_person(Vector2(338,192),-1,1.0,func(f: LandPainter) -> void: _helmet(f,1.0),Color("ffdc9c",.5),Vector2.UP)
	# The letter: the seal is open.
	_figure(Vector2(191,137),1,func(f: LandPainter) -> void:
		f.poly([Vector2(-19,-3),Vector2(0,-7),Vector2(19,-3),Vector2(18,10),Vector2(0,7),Vector2(-18,10)],IVORY[2])
		f.poly([Vector2(-19,-3),Vector2(0,-7),Vector2(0,7),Vector2(-18,10)],IVORY[3])
		for q in 5: f.line(Vector2(-15+q*3,-2-q*.6),Vector2(-14.4+q*3,7-q*.5),Color("5c4a44"))
		for q in 5: f.line(Vector2(4+q*3,-5+q*.6),Vector2(4+q*3,5+q*.6),Color("7c6658"))
		f.disc(Vector2(-1,1),3.0,SCARF[1])
		f.disc(Vector2(-1.4,.4),1.8,SCARF[3]))
	for side: float in [-1.0,1.0]:
		_figure(Vector2(191,137),side,func(f: LandPainter) -> void:
			f.stroke(Vector2(23,2),Vector2(16.5,-.5),1.9,1.3,SKIN[2])
			f.line(Vector2(22,1),Vector2(16,-1),SKIN[3]))

## All colours fade to those of an old print; `keep` says how much of their own they hold on to.
func _faded(keep: float) -> void:
	var old: Array[Color]=[Color("2c1a12"),Color("5a3a26"),Color("8c6442"),Color("bd9466"),Color("e2c494"),Color("f6e6c2"),Color("fffaf0")]
	for y in c.h:
		for x in c.w:
			var colour: Color=c.img.get_pixel(x,y)
			c.img.set_pixel(x,y,c.tone(old,colour.get_luminance()*1.06,x,y,.35).lerp(colour,keep))

## 3. The cherry tree. A boy with a wooden sword.
func _remember() -> void:
	_sky([Color("c8d2c8"),Color("dcdcc8"),Color("ece6cc"),Color("f8f0d8")],160)
	for k in 7: c.cloud(Vector2(c.rng.randf_range(0,380),c.rng.randf_range(26,76)),c.rng.randf_range(70,150),c.rng.randf_range(9,18),[Color("c4c0ac"),Color("dcd6be"),Color("f0ead2"),Color("fffbec")],11,.35)
	c.mountains(72,46,7,31,[Color("7e8478"),Color("949a88"),Color("aeb29a"),Color("c8cab0")])
	c.wooded_hill(104,24,7,37,[Color("4c5840"),Color("66744e"),Color("84905e"),Color("a8b078")],5,4,7)
	c.hall(Vector2(54,160),92,38,[Color("4a3a30"),Color("7c6650"),Color("b09a78"),Color("dccaa4")],[Color("2c2628"),Color("443c3e"),Color("625858"),Color("8a7e78")])
	_floor(158,[Color("3c4628"),Color("56643a"),Color("76864e"),Color("9aa868"),Color("c0c888")],.60,.7,41)
	for k in 170:
		var at:=Vector2(c.rng.randf()*380,c.rng.randf_range(160,200))
		c.line(at,at+Vector2(c.rng.randf_range(-2,2),-c.rng.randf_range(2,6)),[Color("56643a"),Color("76864e"),Color("a8b470"),Color("ccd294")][c.rng.randi()%4])
	# A path, and two straw posts on which pupils practise.
	for k in 2:
		var x: int=18+k*40
		_pillar(x,182,38,7,6,STRAW,0,.4)
		for q in 4: c.box(x-4,148+q*9,9,2,BARK[1])
		c.box(x-9,152,20,3,BARK[2])
	_person(Vector2(126,190),1,1.2,func(f: LandPainter) -> void: _young_lord(f,1.0))
	_person(Vector2(206,190),-1,1.24,func(f: LandPainter) -> void: _boy(f,1.0))
	# The wooden sword on two pairs of hands.
	_figure(Vector2(168,139),1,func(f: LandPainter) -> void:
		f.stroke(Vector2(-20,-3),Vector2(21,2),1.9,1.4,PALE_WOOD[2])
		f.line(Vector2(-20,-4),Vector2(21,1),PALE_WOOD[4])
		f.stroke(Vector2(-20,-3),Vector2(-9,-1.6),2.0,2.0,PALE_WOOD[1]))
	_faded(.30)
	# Only the blossoms and the scarf have kept their colour.
	var tree:=Image.load_from_file(ProjectSettings.globalize_path("res://art/scenery/cherry.png"))
	for y in tree.get_height():
		for x in tree.get_width():
			var dot: Color=tree.get_pixel(x,y)
			if dot.a<.5: continue
			var grey: float=dot.get_luminance()
			c.put(x+196,y+2,dot.lerp(Color("2c1a12").lerp(Color("fff2dc"),grey),.30))
	_person(Vector2(206,190),-1,1.24,func(f: LandPainter) -> void:
		_form(f,[Vector2(-4,-44),Vector2(-10,-40),Vector2(-16,-31),Vector2(-20,-19),Vector2(-16,-17),Vector2(-11,-27),Vector2(-5,-37)],SCARF,1.0,[[Vector2(-7,-41),Vector2(-16,-21)]])
		_form(f,[Vector2(-7,-46),Vector2(6,-46),Vector2(7,-41),Vector2(-1,-39),Vector2(-8,-41)],SCARF,1.0,[[Vector2(-5,-43),Vector2(4,-43)]]))
	# A memory has no corners.
	for y in c.h:
		for x in c.w:
			var out: float=maxf(absf(x-190)/190.0,absf(y-100)/100.0)
			var round_out: float=Vector2((x-190)/190.0,(y-100)/100.0).length()
			var share: float=clampf((maxf(out*.92,round_out*.80)-.80)/.24,0,1)*1.1+(c.clouds_of(x,y,14,8,61)-.5)*.3*clampf((round_out-.9)*4.0,0,1)-.07
			if share>c.dither(x,y): c.img.set_pixel(x,y,Color("f6e8c6"))

## 4. Dawn over five lands.
func _dawn() -> void:
	_sky([Color("262650"),Color("423a6c"),Color("6e4e82"),Color("a86a88"),Color("e08c7c"),Color("ffb982"),Color("ffe2a8"),Color("fff4cc")],134,1.2)
	for k in 26: c.dot(Vector2(c.rng.randf()*380,c.rng.randf()*34),Color(1,1,1,.35+.4*c.rng.randf()))
	var sun:=Vector2(262,104)
	_shine(sun,150,Color("fff0bc",.9),1.0)
	c.disc(sun,17,Color("fff8dc"))
	c.disc(sun,14,Color("fffdf0"))
	for k in 11: c.cloud(Vector2(c.rng.randf_range(-10,390),c.rng.randf_range(20,84)),c.rng.randf_range(80,190),c.rng.randf_range(6,13),[Color("6a4a7c"),Color("a0607c"),Color("ea8c78"),Color("ffc890")],9,.25)
	# Snow on the far range; then the hills of the temple with its tower; then the castle, and a last thread of smoke.
	c.mountains(84,38,8,47,[Color("5c4a80"),Color("745a8c"),Color("946e98"),Color("b88aa4")],[Color("b08cac"),Color("dcaab4"),Color("ffd6bc"),Color("fff0d4")],13)
	c.wooded_hill(112,16,9,53,[Color("4a3460"),Color("6a4262"),Color("94545e"),Color("c87660")],4,3,5)
	c.pagoda(Vector2(74,120),4,20,[Color("3a284c"),Color("5a3a58"),Color("8a5660")],[Color("2e2242"),Color("46304e"),Color("6a4458")],Color("ffe0a0"))
	c.torii(Vector2(108,124),11,[Color("5a2434"),Color("8a3440"),Color("c05048")],Color("3a1c34"))
	_smoke(Vector2(336,98),Vector2(366,24),1.6,12.0,[Color("5c4674"),Color("7e5c84"),Color("b47e90")],.95)
	c.keep(Vector2(336,132),3,40,[Color("2c2240"),Color("46345a"),Color("6c4c68"),Color("9c6c74"),Color("d09880")],[Color("221a36"),Color("342848"),Color("50385a"),Color("7c5468")],[Color("281e3a"),Color("3c2c4c"),Color("584058"),Color("7c5a66")])
	# The marsh: water that holds the whole sky, houses on stilts, a few lanterns still lit.
	for y in range(126,158):
		for x in c.w:
			var near: float=(y-126)/32.0
			var glitter: float=maxf(0.0,1.0-absf(x-sun.x)/(10.0+near*46.0))
			var bright: float=.50-near*.32+glitter*.6+(c.noise(x,y*3.0,26,60,67)-.5)*.5
			c.put(x,y,c.tone([Color("2c2850"),Color("4c3c68"),Color("7e567c"),Color("c07a80"),Color("f4ac84"),Color("ffe4ac")],bright,x,y,.6))
	for bank: Array in [[-10,70,137],[96,190,134],[208,250,131],[286,390,136]]:
		for x in range(bank[0],bank[1]):
			var thick: int=int(3.5*sin(clampf(float(x-bank[0])/(bank[1]-bank[0]),0,1)*PI))+1
			c.box(x,bank[2]-thick,1,thick*2,Color("2e2444"))
			c.put(x,bank[2]-thick,Color("6e4c68"))
		for k in int((bank[1]-bank[0])/7.0): c.tuft(Vector2(c.rng.randf_range(bank[0],bank[1]),bank[2]-2),c.rng.randf_range(3,6),c.rng.randf_range(2,4),[Color("2a2240"),Color("3c2e4e"),Color("584058")])
	for x: int in [122,146,300]:
		for q in 3: c.box(x-6+q*6,132,1,7,Color("2a2040"))
		c.house(Vector2(x,133),15,7,[Color("2c2240"),Color("4a3654"),Color("6c4c60")],[Color("241c38"),Color("3a2c48"),Color("5a4054")],Color("ffcf86"))
	# Bamboo on the last hill below them.
	c.wooded_hill(146,12,7,59,[Color("20263c"),Color("2c3a48"),Color("42584e"),Color("6a8258")],5,3,5)
	for k in 26:
		var x: float=c.rng.randf()*380
		if x>92 and x<246: continue
		c.bamboo(x,c.rng.randf_range(112,134),186,2,[Color("1c2434"),Color("2c4040"),Color("4a6a4c")],[Color("22303c"),Color("36504a"),Color("587a54")],c.rng.randf_range(-5,5))
	# The summit, grass and stone.
	for x in c.w:
		var top: int=int(170+7.0*pow(absf(x-178)/150.0,2.0)+c.noise(x,0,40,1,73)*3.0)
		for y in range(top,c.h):
			var bright: float=.46-(y-top)/70.0+(.34 if y==top else 0.0)+clampf((x-120)/500.0,-.1,.25)+(c.clouds_of(x,y*2.0,22,16,79)-.5)*.6
			c.put(x,y,c.tone([Color("15172a"),Color("232a3a"),Color("36443f"),Color("566a48"),Color("93a05a"),Color("dccc80")],bright,x,y,.8))
	for k in 240:
		var x: float=c.rng.randf()*380
		var foot: float=173+7.0*pow(absf(x-178)/150.0,2.0)+c.rng.randf_range(0,8)
		c.line(Vector2(x,foot),Vector2(x+c.rng.randf_range(-4,1),foot-c.rng.randf_range(2,8)),[Color("232a3a"),Color("36443f"),Color("667c4c"),Color("c8bc74")][c.rng.randi()%4])
	# His sword stands in the earth; it is not needed any more.
	_figure(Vector2(252,186),1,func(f: LandPainter) -> void:
		f.stroke(Vector2(3,-31),Vector2(0,0),1.3,1.1,IRON[3])
		f.line(Vector2(4,-31),Vector2(1,0),Color("fff0cc"))
		f.stroke(Vector2(-1,-32),Vector2(8,-31),1.5,1.5,LACE[1])
		f.stroke(Vector2(3.4,-34),Vector2(5,-47),1.9,1.7,SCARF[1])
		for q in 4: f.dot(Vector2(4+q*.3,-36-q*3),LACE[3]))
	_person(Vector2(152,190),1,1.06,func(f: LandPainter) -> void: _ronin_back(f,-1.0),Color("ffe6ac",.85),Vector2.RIGHT)
	_person(Vector2(194,191),1,1.04,func(f: LandPainter) -> void: _lord_back(f,-1.0),Color("ffe6ac",.85),Vector2.RIGHT)

# --- The night before -------------------------------------------------------------------------------------------

## A room, a lamp, a letter, and through the round window a castle that burns.
func _night_before() -> void:
	var lamp:=Vector2(132,66)
	for y in c.h:
		for x in c.w:
			var far: float=Vector2(x,y).distance_to(lamp)
			var bright: float=.96-far/170.0+(c.clouds_of(x,y,16,7,5)-.5)*.34
			c.put(x,y,c.tone([Color("120e14"),Color("1f171b"),Color("32251f"),Color("4c3826"),Color("6e5230"),Color("967240")],bright,x,y,.9))
	# The round window.
	var window:=Vector2(214,42)
	for y in c.h:
		for x in c.w:
			var far: float=Vector2(x+.5,y+.5).distance_to(window)
			if far<34: c.put(x,y,c.tone([Color("0a1024"),Color("101a36"),Color("1c2a4c"),Color("3a3054"),Color("7a3434"),Color("c85a2c")],clampf((y-10)/62.0,0,1),x,y,1.1))
	var view: LandPainter=Painter.new(c.w,c.h,17)
	view.wrap_x=false
	for k in 18: view.dot(Vector2(c.rng.randf_range(182,246),c.rng.randf_range(10,38)),Color("dfe6f6"))
	for x in c.w:
		for y in range(int(56+6.0*c.noise(x,0,26,1,3)+absf(x-222)*.16),c.h): view.put(x,y,Color("0e0f1e") if y%2 or x%2 else Color("161a2c"))
	view.keep(Vector2(222,58),4,24,[Color("1a1018"),Color("38202a"),Color("5c3030"),Color("8c4a34")],[Color("120c14"),Color("20141c"),Color("3a2024")],[Color("140e16"),Color("281a20"),Color("3c2628")],Color("ffc060"))
	var room: LandPainter=c
	c=view
	_smoke(Vector2(223,40),Vector2(240,6),2.0,12.0,[Color("2a1824"),Color("5a2a2a"),Color("9a4a30")],1.2)
	c=room
	for stem: Array in [[186,2],[193,1],[242,2]]:
		view.box(stem[0],0,stem[1],c.h,Color("0c1620"))
		for q in range(8,90,13): view.box(stem[0]-1,q,stem[1]+2,1,Color("1c2c34"))
		for q in 5: view.line(Vector2(stem[0],20+q*9),Vector2(stem[0]+(7 if q%2 else -7),25+q*9),Color("142430"))
	for y in c.h:
		for x in c.w:
			var far: float=Vector2(x+.5,y+.5).distance_to(window)
			if far<34 and view.img.get_pixel(x,y).a>0: c.img.set_pixel(x,y,c.img.get_pixel(x,y).blend(view.img.get_pixel(x,y)))
			elif far>=34 and far<37.4: c.put(x,y,c.tone(WOOD,.64-(y-window.y)/90.0-(x-window.x)/160.0-(.3 if far>36.4 or far<34.8 else 0.0),x,y,.3))
	for x: int in [203,224]: c.box(x,int(window.y-sqrt(34.0*34.0-pow(x-window.x,2))),1,int(2*sqrt(34.0*34.0-pow(x-window.x,2))),WOOD[1])
	c.box(181,int(window.y)+10,67,1,WOOD[1])
	# Posts, the beam above, mats on the floor.
	c.timber(0,0,320,5,WOOD)
	for x: int in [0,164,312]: _pillar(x+4,88,83,8,8,WOOD,0,.3)
	for y in range(87,c.h):
		for x in c.w:
			var far: float=Vector2(x,(y-87)*2.0+66).distance_to(lamp+Vector2(0,16))
			var bright: float=.94-far/150.0+(c.chance(x/2,y,3)-.5)*.14
			c.put(x,y,c.tone([Color("14120f"),Color("272216"),Color("423a20"),Color("69602f"),Color("978a4a"),Color("c4b46c")],bright,x,y,.8))
	c.box(0,86,320,1,WOOD[1])
	c.box(0,97,320,1,Color("1c2a20"))
	for seam in 8:
		var x: float=(seam-3.5)*52.0+(26.0 if seam%2 else 0.0)
		for y in range(87 if seam%2 else 98,97 if seam%2 else c.h): c.box(int(160+x*(1.0+(y-87)*.022)),y,2,1,Color("1c2a20"))
	# The alcove on the left: a scroll with one word, a branch in a vase.
	c.box(20,8,38,58,WOOD[1])
	for yy in 56:
		for xx in 34: c.put(22+xx,9+yy,c.tone([Color("8a7454"),Color("b49c70"),Color("d8c494"),Color("f0e2b8")],.40+xx/60.0+(c.noise(xx,yy,30,9,3)-.5)*.2,xx,yy,.5))
	# It says "with one heart".
	for stroke: Array in [[Vector2(29,21),Vector2(49,19)],[Vector2(29,36),Vector2(27,44)],[Vector2(33,33),Vector2(35,44)],[Vector2(35,44),Vector2(40,47)],[Vector2(40,47),Vector2(46,45)],[Vector2(46,45),Vector2(46,40)],[Vector2(38,31),Vector2(41,36)],[Vector2(47,31),Vector2(50,36)]]: c.stroke(stroke[0],stroke[1],1.8,1.3,Color("241a1c"))
	c.box(48,55,4,4,SCARF[2])
	c.box(19,6,40,2,WOOD[3])
	c.box(19,65,40,3,WOOD[3])
	# His two swords on their stand.
	_figure(Vector2(276,90),1,func(f: LandPainter) -> void:
		for side: float in [-14.0,14.0]:
			f.stroke(Vector2(side,-1),Vector2(side,-24),1.4,1.2,WOOD[2])
			f.line(Vector2(side-1,-2),Vector2(side-1,-24),WOOD[4])
			for q in 2: f.stroke(Vector2(side,-13-q*9),Vector2(side+4,-16-q*9),1.0,.8,WOOD[3])
		f.stroke(Vector2(-19,0),Vector2(19,0),1.5,1.5,WOOD[1])
		f.stroke(Vector2(-28,-22),Vector2(25,-26),1.7,1.3,Color("241c2c"))
		f.line(Vector2(-28,-23),Vector2(25,-27),Color("65546e"))
		f.stroke(Vector2(25,-26),Vector2(34,-27),1.6,1.5,SCARF[1])
		for q in 3: f.dot(Vector2(27+q*3,-27),LACE[3])
		f.stroke(Vector2(-20,-14),Vector2(16,-16),1.5,1.2,Color("241c2c"))
		f.line(Vector2(-20,-15),Vector2(16,-17),Color("65546e"))
		f.stroke(Vector2(16,-16),Vector2(23,-17),1.5,1.4,SCARF[1]))
	# The lamp: paper around a flame.
	_shine(lamp,46,Color("ffd27a",.55),1.1)
	_figure(Vector2(lamp.x,92),1,func(f: LandPainter) -> void:
		f.poly([Vector2(-9,-3),Vector2(-8,-36),Vector2(8,-36),Vector2(9,-3)],Color("ffd98c"))
		for y in range(-35,-3):
			for x in range(-8,9):
				var far: float=Vector2(x,(y+18)*.62).length()/12.0
				f.dot(Vector2(x,y),f.tone([Color("b06a2c"),Color("e49a48"),Color("ffd07c"),Color("fff0bc"),Color("fffbe6")],1.06-far,x+200,y+200,.7))
		for x: float in [-9.0,0.0,9.0]: f.line(Vector2(x,-37),Vector2(x,-1),WOOD[1])
		for y: float in [-37.0,-20.0,-3.0]: f.line(Vector2(-9,y),Vector2(9,y),WOOD[1])
		f.stroke(Vector2(-10,-1),Vector2(10,-1),1.2,1.2,WOOD[2]))
	# A low table with the letter on it; his brush and ink beside.
	_figure(Vector2(182,100),1,func(f: LandPainter) -> void:
		_form(f,[Vector2(-31,-15),Vector2(31,-15),Vector2(34,-10),Vector2(-34,-10)],[Color("2c1612"),Color("5a2c1e"),Color("8e4c2e"),Color("c87c46")],1.0)
		f.line(Vector2(-31,-15),Vector2(30,-15),Color("f0b070"))
		for side: float in [-28.0,26.0]: f.poly([Vector2(side,-10),Vector2(side+4,-10),Vector2(side+3,0),Vector2(side+1,0)],Color("4a2418"))
		# The letter: an old envelope, a red seal.
		f.poly([Vector2(-15,-15),Vector2(-10,-22),Vector2(12,-22),Vector2(10,-15)],IVORY[2])
		f.line(Vector2(-10,-22),Vector2(12,-22),IVORY[3])
		f.line(Vector2(-15,-15),Vector2(10,-15),IVORY[1])
		f.line(Vector2(-10,-21),Vector2(0,-18),IVORY[1])
		f.line(Vector2(11,-21),Vector2(0,-18),IVORY[1])
		f.disc(Vector2(0,-18),2.5,SCARF[1])
		f.disc(Vector2(-.5,-18.5),1.4,SCARF[3])
		var stone: Vector2=f.place(Vector2(18,-18))
		f.box(int(stone.x),int(stone.y),8,3,Color("1c1820"))
		f.line(Vector2(17,-20),Vector2(28,-23),PALE_WOOD[3]))
	_person(Vector2(84,104),1,.90,func(f: LandPainter) -> void: _old_ronin(f,-1.0,"rest"),Color("ffcf80",.66),Vector2.RIGHT)

# --- The end of the road --------------------------------------------------------------------------------------

## The stone under the cherry tree, in the first light: the letter, a cup, a wooden sword.
func _home() -> void:
	_sky([Color("e8a890"),Color("f4bf98"),Color("fcd8a8"),Color("fff0cc")],70)
	for k in 5: c.cloud(Vector2(c.rng.randf()*320,c.rng.randf_range(16,40)),c.rng.randf_range(60,130),c.rng.randf_range(5,10),[Color("d8948c"),Color("f0b498"),Color("ffdcb0")],8,.3)
	c.mountains(36,22,7,3,[Color("a8788c"),Color("bc8c94"),Color("d0a49c"),Color("e4bca8")])
	c.wooded_hill(52,10,8,9,[Color("5c5a5c"),Color("787260"),Color("9c9068"),Color("c4b47c")],4,3,5)
	_floor(64,[Color("27391f"),Color("3c5428"),Color("587436"),Color("7c9648"),Color("aebc62"),Color("dcdc8c")],.70,.6,15)
	# The trunk, as wide as a door, and its roots.
	for y in range(0,82):
		var t: float=y/82.0
		var half: float=17.0+9.0*pow(t,3.0)
		var middle: float=250-6.0*t
		for x in range(int(-half),int(half)+1):
			var u: float=x/half
			var ridge: float=c.chance((x+60)/3+int(sin(y*.16)*1.4),y/9,7)
			c.put(int(middle)+x,y,c.tone(BARK,.66-u*.48+(ridge-.5)*.5,x,y,.5))
	for root: Array in [[Vector2(228,72),Vector2(196,84),6.0],[Vector2(240,78),Vector2(226,94),5.0],[Vector2(256,78),Vector2(270,94),5.4],[Vector2(264,70),Vector2(306,82),6.0]]:
		c.stroke(root[0],root[1],root[2],1.4,BARK[2])
		c.line(root[0]+Vector2(0,-root[2]*.7),root[1]+Vector2(0,-1),BARK[4])
		c.line(root[0]+Vector2(0,root[2]*.7),root[1]+Vector2(0,1),BARK[0])
	_mossy(0.0)
	for k in 70:
		var at:=Vector2(c.rng.randf()*320,c.rng.randf_range(66,96))
		c.line(at,at+Vector2(c.rng.randf_range(-2,2),-c.rng.randf_range(3,8)),[Color("3c5428"),Color("587436"),Color("8ca850"),Color("c8d078")][c.rng.randi()%4])
	# The stone: two steps and a table, old and mossy.
	_block(96,76,104,12,STONE,.60)
	_block(106,64,84,12,STONE,.66)
	c.box(106,64,84,1,STONE[5])
	for k in 9: c.tuft(Vector2(98+k*13+c.rng.randf_range(-3,3),88),c.rng.randf_range(4,7),2.6,MOSS)
	for k in 5: c.tuft(Vector2(108+c.rng.randf()*30,76),c.rng.randf_range(3,5),1.8,MOSS)
	# A wooden sword leans on it, as long as a boy was tall.
	_figure(Vector2(190,86),1,func(f: LandPainter) -> void:
		f.stroke(Vector2(10,2),Vector2(-8,-40),1.8,1.3,PALE_WOOD[2])
		f.line(Vector2(9,1),Vector2(-9,-40),PALE_WOOD[4])
		f.stroke(Vector2(10,2),Vector2(5,-9),2.0,2.0,PALE_WOOD[1]))
	# The letter, open; a petal on it; a cup of sake.
	_figure(Vector2(146,64),1,func(f: LandPainter) -> void:
		f.poly([Vector2(-25,0),Vector2(-20,-11),Vector2(-1,-8),Vector2(-2,1)],IVORY[3])
		f.poly([Vector2(-2,1),Vector2(-1,-8),Vector2(19,-11),Vector2(23,0)],IVORY[2])
		for q in 5: f.line(Vector2(-17+q*3.2,-8+q*.5),Vector2(-20+q*3.5,-2+q*.3),Color("6a564c"))
		for q in 4: f.line(Vector2(5+q*3.2,-8-q*.4),Vector2(6+q*3.5,-2),Color("8a7464"))
		f.disc(Vector2(-1.6,-3),3.0,SCARF[1])
		f.disc(Vector2(-2,-3.6),1.7,SCARF[3]))
	_figure(Vector2(116,64),1,func(f: LandPainter) -> void:
		f.poly([Vector2(-5,-6),Vector2(5,-6),Vector2(3,0),Vector2(-3,0)],Color("8e2a26"))
		f.line(Vector2(-4,-5),Vector2(-3,-1),Color("d8664c"))
		f.line(Vector2(-4,-6),Vector2(4,-6),Color("f4e0b8")))
	# What the tree has given to it.
	for bough: Array in [[Vector2(238,14),Vector2(176,4),3.0],[Vector2(262,10),Vector2(320,6),3.0]]: c.stroke(bough[0],bough[1],bough[2],1.2,BARK[2])
	for k in 34:
		var at:=Vector2(c.rng.randf_range(150,324),c.rng.randf_range(-3,11))
		if absf(at.x-250)<16 and at.y>4: continue
		c.tuft(at,c.rng.randf_range(8,13),c.rng.randf_range(4,7),BLOSSOM.slice(0,4) if k<16 else BLOSSOM.slice(1))
	for k in 120:
		var at:=Vector2(c.rng.randf()*320,c.rng.randf_range(66,95))
		c.box(int(at.x),int(at.y),2,1,BLOSSOM[2+c.rng.randi()%3])
	for k in 16: c.box(int(c.rng.randf_range(108,188)),63+(c.rng.randi()%2),2,1,BLOSSOM[3+c.rng.randi()%2])
	_shine(Vector2(20,30),150,Color("fff0c8",.5),.8)
