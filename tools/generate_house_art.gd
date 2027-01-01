extends "res://tools/scenery_tool.gd"
## Paints the houses beside the road into res://art/scenery/: farmhouse, houses on stilts, temple
## hall, pagoda, castle wall, towers, the mill, the bandits' tent, the market stall. The windows are
## painted lit; the game lets the light tremble, and adds flames, smoke, flags and the turning wheel.
##   godot --headless --path . --script res://tools/generate_house_art.gd [-- --only=minka,pagoda]
const PLASTER: Array[Color]=[Color("6d5f52"),Color("94836f"),Color("b8a68c"),Color("d6c6a8"),Color("ece0c4")]
const CLAY: Array[Color]=[Color("3a2c20"),Color("574330"),Color("745a40"),Color("8f7252"),Color("ab8c66")]
const CASTLE: Array[Color]=[Color("1c1617"),Color("2f2728"),Color("463b3a"),Color("5e504c"),Color("7a6a62")]
const WHEEL_FRAMES: int=6

func _init() -> void: pictures={
	"minka":[134,96,_minka,["snow"]],"stilt_house":[122,108,_stilt_house,[]],"stilt_house_b":[122,108,_stilt_house,[]],
	"shrine_hall":[214,124,_shrine_hall,[]],"pagoda":[112,172,_pagoda,["snow","burnt"]],
	"castle_wall":[212,124,_castle_wall,[]],"burning_house":[136,104,_burning_house,[]],
	"watchtower":[76,172,_watchtower,["burnt"]],"siege_tower":[92,184,_siege_tower,[]],
	"tent":[64,60,_tent,["snow"]],"campfire":[44,34,_campfire,["snow"]],"chest":[26,20,_chest,["snow"]],
	"stall":[76,68,_stall,[]],"mill":[76,86,_mill,[]],"wheel":[68*WHEEL_FRAMES,68,_mill_wheel,[]]}

## Boards laid along or upright, each a little different, with nails.
func _boards(x: int,y: int,wide: int,high: int,ramp: Array,board: int=5,upright: bool=false) -> void:
	for yy in high:
		for xx in wide:
			var row: int=(xx if upright else yy)/board
			var in_row: int=(xx if upright else yy)%board
			var along: int=yy if upright else xx
			var bright: float=.46+(c.chance(row,x+y,13)-.5)*.22+(c.chance(along/9,row*3+in_row,14)-.5)*.22
			if in_row==0: bright+=.14
			if in_row==board-1: bright-=.34
			c.put(x+xx,y+yy,c.tone(ramp,bright,x+xx,y+yy,.25))

## A wall of clay or plaster: stains below, cracks, straw that shows through.
func _wall(x: int,y: int,wide: int,high: int,ramp: Array) -> void:
	for yy in high:
		for xx in wide:
			var bright: float=.66-.22*xx/wide-(.22 if yy<4 else 0.0)+(c.noise(x+xx,y+yy,maxi(3,c.w/7),maxi(3,c.h/7),31)-.5)*.34-(.18*maxf(0.0,(yy-high*.7)/(high*.3)))
			c.put(x+xx,y+yy,c.tone(ramp,bright,x+xx,y+yy,.5))

func _cloth_stripe(at: Vector2,wide: int,high: int,colour: Array) -> void:
	for y in high:
		for x in wide: c.put(int(at.x)+x,int(at.y)+y,c.tone(colour,.66-x*.03-(.2 if posmod(x+y/3,5)==0 else 0.0),x,y,.3))

## Smoke has blackened the ridge, corn and persimmons dry under the eaves, wood stands ready.
func _minka() -> void:
	var foot: int=c.h
	var left: int=20
	_block(left-3,foot-4,100,4,STONE,.36)
	for q in 12: c.stone(Vector2(left+q*8.4,foot-2),4.4,2.2,STONE)
	_wall(left,foot-40,94,36,CLAY)
	_boards(left,foot-17,94,13,WOOD.slice(0,5),4)
	for x in [left,left+27,left+57,left+90]: c.timber(x,foot-42,4,39,WOOD)
	c.timber(left,foot-22,94,3,WOOD)
	# The door: one half stands open, a step of stone before it.
	c.box(left+31,foot-34,26,31,Color("1c130e"))
	c.box(left+33,foot-30,8,27,Color("3a2415"))
	for q in 9: c.box(left+33+q%3*3,foot-12+q,2,1,Color("a8622c"))
	_paper(left+43,foot-34,14,30,1.0)
	c.box(left+43,foot-12,14,8,WOOD[2])
	_block(left+30,foot-3,28,3,STONE,.6)
	# The window: a lattice with light behind it, and a shelf.
	c.box(left+63,foot-35,22,14,WOOD[0])
	_paper(left+64,foot-34,20,12,1.0)
	c.timber(left+61,foot-21,26,2,WOOD.slice(1))
	for pot: Array in [[66,2.6],[73,2.0],[80,2.8]]: c.round_thing(Vector2(left+pot[0],foot-23-pot[1]+1),pot[1],pot[1],[Color("4a2c20"),Color("7a4630"),Color("a8683e"),Color("cf925c")])
	_boards(left+5,foot-36,21,13,CLAY.slice(1),3,true)
	# Under the eaves: corn, persimmons, garlic, a straw coat.
	for q in 7:
		var x: int=left+6+q*3
		for y in 9-(q%3)*2: c.disc(Vector2(x,foot-39+y),1.2,Color("e0862c") if q%2 else Color("e6c05a"))
	# Fire wood along the wall, a tub, a broom.
	for q in 21: c.disc(Vector2(left+4+(q%7)*3.4+(q/7)*1.6,foot-6-(q/7)*3.2),1.9,PALE_WOOD[2] if q%3 else PALE_WOOD[1])
	for q in 21: c.put(int(left+4+(q%7)*3.4+(q/7)*1.6),int(foot-6-(q/7)*3.2),PALE_WOOD[4])
	_barrel(left+72,foot-3,12,10)
	c.line(Vector2(left+86,foot-26),Vector2(left+88,foot-8),PALE_WOOD[2])
	for q in 5: c.line(Vector2(left+88,foot-9),Vector2(left+85+q*1.6,foot-3),STRAW[3])
	_thatch(Vector2(67,foot-40),130,58,42)
	# The ridge: crossed logs tied over a mat of bark.
	c.timber(37,foot-88,60,7,WOOD.slice(0,5))
	for q in 7:
		var x: float=42+q*8.4
		for side in [-1.0,1.0]: c.stroke(Vector2(x-3.4*side,foot-78),Vector2(x+3.4*side,foot-92),1.5,1.2,WOOD[4 if side>0 else 2])
		c.box(int(x)-1,foot-86,3,2,STRAW[4])
	if look!="snow": for k in 9: c.tuft(Vector2(c.rng.randf_range(78,118),foot-c.rng.randf_range(44,66)),c.rng.randf_range(2,5),1.6,MOSS)

## A fisherman's house: it stands on stakes, with a ladder, nets and a lit window.
func _stilt_house() -> void:
	var foot: int=c.h
	var other: bool=c.rng.randf()<.5
	for q in 5: _pillar(26+q*17.5,foot,34,4,3.6,WOOD.slice(0,4),0,.3)
	for q in 4: c.stroke(Vector2(26+q*17.5,foot-4),Vector2(43.5+q*17.5,foot-28),1.0,1.0,WOOD[1 if q%2 else 2])
	for q in 5: c.box(24+q*17,foot-3-q%2,5,2,MOSS[1])
	c.timber(12,foot-35,98,5,WOOD)
	for x in range(14,108,8): c.box(x,foot-35,1,5,WOOD[1])
	_boards(20,foot-74,82,39,WOOD.slice(0,5),5,true)
	for x in [18,48,76,100]: c.timber(x,foot-76,4,42,WOOD)
	c.timber(18,foot-56,86,2,WOOD.slice(1))
	# The window and the curtain in the door.
	var win: int=54 if other else 26
	c.box(win-2,foot-66,22,19,WOOD[0])
	_paper(win,foot-64,18,15,1.0)
	c.timber(win-4,foot-48,26,2,WOOD.slice(1))
	var door: int=80 if other else 80
	c.box(door,foot-65,18,30,Color("1a120d"))
	c.box(door+2,foot-60,14,25,Color("3c2516"))
	for q in 3: _cloth_stripe(Vector2(door+q*6,foot-66),5,13+q%2,[Color("1f2c4c"),Color("2f4470"),Color("4a639a"),Color("7a92c0")])
	# Nets, floats, dried fish on a line, a railing.
	for q in 26:
		c.line(Vector2(24+q%13*1.6,foot-52+q/13*4),Vector2(28+q%13*1.3,foot-38),STRAW[2] if q%2 else STRAW[1])
	for q in 4: c.disc(Vector2(26+q*6,foot-39+q%2),1.7,RED[3])
	for q in 5:
		var x: int=(24 if other else 50)+q*5
		c.line(Vector2(x,foot-72),Vector2(x,foot-69),STRAW[1])
		c.stroke(Vector2(x,foot-69),Vector2(x,foot-64),1.5,.5,Color("9aa8b4") if q%2 else Color("7d8a98"))
	c.timber(8,foot-45,14,2,WOOD.slice(1))
	for x in [9,15]: c.timber(x,foot-45,2,11,WOOD)
	for side in [0,5]: c.stroke(Vector2(6+side,foot),Vector2(12+side,foot-36),1.0,.9,PALE_WOOD[2])
	for q in 6: c.box(7+q,foot-6-q*5,6,1,PALE_WOOD[3])
	_thatch(Vector2(61,foot-75),120,64,27,[Color("221d14"),Color("3a3220"),Color("55492e"),Color("716240"),Color("8e7d54"),Color("ab9a6c")])
	c.timber(30,foot-106,62,5,WOOD.slice(0,5))
	for q in 6: for side in [-1.0,1.0]: c.stroke(Vector2(36+q*10-2.6*side,foot-99),Vector2(36+q*10+2.6*side,foot-107),1.2,1.0,WOOD[4 if side>0 else 2])
	for k in 12: c.tuft(Vector2(c.rng.randf_range(16,106),foot-c.rng.randf_range(77,90)),c.rng.randf_range(2,5),1.5,MOSS)
	# Stones hold the straw when the wind comes from the sea.
	for q in 6: c.stone(Vector2(22+q*15,foot-79-absf(q-2.5)*-2.0),2.2,1.6,STONE)

## The hall of the temple: stone foot, veranda with a railing, red posts, doors of light, and a roof
## that is as high as all the rest.
func _shrine_hall() -> void:
	var foot: int=c.h
	var middle: int=107
	_block(18,foot-8,178,8,STONE,.40)
	for q in 15: c.box(18+q*12,foot-8,1,8,STONE[0])
	for q in 4: _block(middle-19+q*2,foot-2-q*2,38-q*4,2,STONE,.62)
	c.timber(22,foot-13,170,5,WOOD)
	# The wall, bay by bay: doors with light behind them in the middle, plaster and lattice outside.
	_wall(32,foot-57,150,44,PLASTER)
	for bay in 7:
		var x: int=35+bay*21
		if bay in [2,3,4]:
			c.box(x,foot-49,19,36,WOOD[0])
			_paper(x+1,foot-48,17,24,1.0)
			_boards(x+1,foot-23,17,10,WOOD.slice(0,5),4)
			c.box(x+9,foot-48,1,35,WOOD[0])
		elif bay in [1,5]:
			c.box(x+1,foot-44,17,18,WOOD[0])
			for q in 6: c.box(x+2+q*3,foot-43,1,16,Color("e8a850"))
			c.box(x+1,foot-36,17,1,WOOD[1])
		else: _boards(x,foot-32,19,19,WOOD.slice(0,5),4)
	c.timber(32,foot-53,150,3,RED)
	for bay in 8: _pillar(33+bay*21,foot-13,46,5,5,RED,0,.12)
	for bay in 8: c.box(31+bay*21,foot-18,5,2,GOLD[2])
	# Brackets under the eaves, row over row.
	c.timber(28,foot-61,158,4,WOOD)
	for q in 27:
		var x: int=29+q*6
		_block(x,foot-64,4,3,PLASTER,.5)
		c.box(x,foot-61,4,1,WOOD[0])
	# The railing.
	for side in [0,1]:
		var from: int=20 if side==0 else 130
		c.timber(from,foot-22,64,2,RED)
		c.timber(from,foot-17,64,1,RED)
		for q in 9: c.box(from+q*8,foot-22,2,10,RED[2])
		for end in [from,from+62]: c.round_thing(Vector2(end+1,foot-24),2,2.4,GOLD)
	_tiles(Vector2(middle,foot-65),210,108,40,TILE,6.0)
	# The gable over the steps, with a carved board, and a rope before the doors.
	for y in 17:
		var half: float=5.0+pow(y/17.0,.7)*30.0
		for x in range(int(-half),int(half)+1):
			var rim: bool=absf(x)>half-3.0
			c.put(middle+x,foot-83+y,c.tone(TILE,.86-x/half*.2,x,y,.3) if rim else c.tone(WOOD.slice(0,5),.3+(c.chance(x/5+30,y/2,5)-.5)*.3,x,y,.3))
	c.disc(Vector2(middle,foot-72),4.4,GOLD[1])
	c.disc(Vector2(middle,foot-72),3.4,GOLD[3])
	c.disc(Vector2(middle,foot-72),1.4,GOLD[1])
	for side in [-1,1]: c.stroke(Vector2(middle+side*7,foot-70),Vector2(middle+side*19,foot-68),1.6,.6,GOLD[2])
	_rope(Vector2(middle-27,foot-58),Vector2(middle+27,foot-58),7,4)
	for x in [-19,-6,7,19]: _streamer(middle+x-1,foot-52-int(absf(x)*.14),5)
	# The ridge ornaments and a phoenix nobody has gilded again.
	c.box(middle-50,foot-109,100,1,GOLD[1])
	for side in [-1,1]:
		c.poly([Vector2(middle+side*54,foot-105),Vector2(middle+side*60,foot-117),Vector2(middle+side*57,foot-118),Vector2(middle+side*49,foot-108)],TILE[3 if side<0 else 2])
		c.dot(Vector2(middle+side*58,foot-117),GOLD[3])
	for bell in [-1,1]:
		c.box(middle+bell*101,foot-68,1,3,GOLD[1])
		c.box(middle+bell*101-1,foot-65,3,4,GOLD[2])
	_mossy(.16)

## Three storeys and a spire with nine rings.
func _pagoda() -> void:
	var foot: int=c.h
	_block(14,foot-7,84,7,STONE,.42)
	for q in 8: c.box(14+q*11,foot-7,1,7,STONE[0])
	for q in 3: _block(48-q*2,foot-7+q*2,16+q*4,2,STONE,.62)
	var y: int=foot-7
	for storey in 3:
		var half: int=31-storey*6
		var high: int=31-storey*3
		_wall(56-half,y-high,half*2,high,PLASTER)
		c.timber(56-half,y-high+int(high*.62),half*2,2,RED)
		for bay in 3:
			var x: int=56-half+int((bay+.5)*half*2/3.0)
			if bay==1:
				c.box(x-7,y-high+6,14,high-6,WOOD[0])
				_paper(x-6,y-high+7,12,high-9,1.0)
			else:
				c.box(x-4,y-high+7,8,8,WOOD[0])
				for q in 3: c.box(x-3+q*3,y-high+8,1,6,Color("e8a850"))
		for q in 4: _pillar(56-half+2+q*(half*2-4)/3.0,y,high,4,4,RED,0,.12)
		# A railing around each upper storey.
		if storey>0:
			c.timber(56-half-3,y-6,half*2+6,1,RED)
			for q in range(-half-2,half+3,4): c.box(56+q,y-6,1,6,RED[2])
		for q in range(-half-2,half+2,4): _block(56+q,y-high-1,3,3,PLASTER,.5)
		_tiles(Vector2(56,y-high-2),half*2+42,half*1.3,13,TILE,5.0)
		for side in [-1,1]:
			var x: int=56+side*(half+20)
			c.box(x,y-high-5,1,3,GOLD[1])
			c.box(x-1,y-high-2,3,3,GOLD[3])
		y-=high+17
	c.timber(55,y-34,3,38,GOLD)
	for q in 9: c.box(56-(4-q/4),y-7-q*3,8-(q/4)*2+1,1,GOLD[3] if q%2 else GOLD[2])
	c.round_thing(Vector2(56.5,y-35),2,3,GOLD)
	_mossy(.16)

## The outer wall of the castle: boulders fitted without mortar, white plaster black with soot,
## loopholes, and tiles.
func _castle_wall() -> void:
	var foot: int=c.h
	var ramp: Array=CASTLE
	# Great stones, course over course, each its own height.
	var y: int=foot
	var course: int=0
	while y>foot-64:
		var high: int=[13,11,12,10,9,9,9][course%7]
		var x: int=6+int((foot-y)*.05)
		var right: int=206-int((foot-y)*.05)
		while x<right:
			var wide: int=mini(int(c.rng.randf_range(12,25)),right-x)
			if right-x-wide<7: wide=right-x
			var bright: float=c.rng.randf_range(.38,.62)
			for yy in high:
				for xx in wide:
					var round: float=pow(absf(xx-wide*.5)/(wide*.5),5.0)+pow(absf(yy-high*.5)/(high*.5),5.0)
					var light: float=bright-xx/float(wide)*.16-yy/float(high)*.18+(c.chance(x+xx,yy+y,11)-.5)*.14-(.4 if round>1.0 else 0.0)+(.2 if yy==1 and round<1.0 else 0.0)
					c.put(x+xx,y-high+yy,c.tone(ramp,light,xx,yy,.3))
			x+=wide
		y-=high
		course+=1
	var top: int=y
	_wall(12,top-28,188,28,[Color("3a302c"),Color("5a4c44"),Color("7c6c60"),Color("9c8a7a"),Color("b8a694")])
	c.timber(10,top-3,192,3,WOOD.slice(0,4))
	for q in 7:
		# Loopholes: for arrows a slot, for guns a triangle.
		var x: int=26+q*27
		if q%2: c.poly([Vector2(x,top-10),Vector2(x+4,top-17),Vector2(x+8,top-10)],DARK)
		else: c.box(x+2,top-19,3,10,DARK)
	for k in 40:
		# Soot runs down from under the roof.
		var x: int=int(c.rng.randf_range(12,199))
		for q in int(c.rng.randf_range(4,20)): c.put(x,top-28+q,Color("241b19",.75-q*.03))
	_tiles(Vector2(106,top-28),212,184,14,TILE,3.0)
	for k in 26: c.put(int(c.rng.randf_range(8,204)),top-28-int(c.rng.randf_range(0,14)),FIRE[2 if k%3 else 3])
	c.root(Vector2(150,top-26),PI*.55,50,1.6,[DARK,Color("241b19")],.5,2)

## A town house that burns: the paper is gone, the frame stands black against the fire inside.
func _burning_house() -> void:
	var foot: int=c.h
	var coal: Array=[Color("0f0908"),Color("1f1311"),Color("33211b"),Color("4a3127"),Color("66463a")]
	c.box(18,foot-68,100,68,Color("6a1f0c"))
	for y in 66:
		for x in 98:
			var heat: float=c.clouds_of(x+20,y+20,12,10,5)*1.1+y/66.0*.34-.22
			c.put(19+x,foot-67+y,c.tone([Color("2c100b"),Color("6a1f0c"),Color("b03c12"),Color("ff7a26"),Color("ffc06a")],heat,x,y,.7))
	for x in [16,40,66,92,114]: _pillar(x+2,foot,70,5,5,coal,0,.3)
	for y in [-68,-44,-20]: c.timber(14,foot+y,108,4,coal)
	# What is left of the walls.
	_boards(18,foot-17,22,17,coal,4)
	_boards(96,foot-40,20,40,coal,4,true)
	for q in 4: c.box(44+q*6,foot-41,1,21,coal[1])
	for q in 3: c.box(43,foot-38+q*7,22,1,coal[1])
	c.stroke(Vector2(70,foot-2),Vector2(92,foot-42),2,1.8,coal[2])
	c.line(Vector2(69,foot-3),Vector2(91,foot-43),FIRE[2])
	# The roof: half its tiles have fallen in, the rafters glow.
	_tiles(Vector2(68,foot-69),132,84,24,[Color("0f0a0c"),Color("1c1417"),Color("2c2124"),Color("3f3032"),Color("584444")],3.0)
	for k in 5:
		var x: int=38+k*15+int(c.rng.randf_range(-4,4))
		var y: int=foot-83+int(c.rng.randf_range(-3,6))
		var r: float=c.rng.randf_range(4,8)
		for yy in range(int(-r),int(r)+1):
			for xx in range(int(-r*1.3),int(r*1.3)+1):
				var far: float=Vector2(xx/1.3,yy).length()/r+(c.chance(xx+20,yy+20,k)-.5)*.5
				if far<1.0 and _filled(x+xx,y+yy): c.put(x+xx,y+yy,c.tone([Color("3a120a"),Color("b03c12"),Color("ff7a26"),Color("ffc06a")],1.0-far*.9,xx,yy,.6))
		c.line(Vector2(x-r,y+3),Vector2(x+r,y-2),coal[1])
	for k in 50:
		var x: int=int(c.rng.randf()*c.w)
		var y: int=foot-int(c.rng.randf()*96)
		if _filled(x,y) and not _filled(x,y-1): c.put(x,y,FIRE[2 if k%2 else 3])

## A look-out: four poles, a ladder, a roof of straw, and a bell to wake the valley.
func _watchtower() -> void:
	var foot: int=c.h
	var pole: Array=PALE_WOOD.slice(0,5) if look!="burnt" else WOOD
	for side in [-1,1]:
		_pillar(38+side*15,foot-1,112,3,3,WOOD.slice(0,4),-side*5,.3)
		_block(int(38+side*24)-4,foot-3,8,3,STONE,.4)
	for k in 3:
		var y: float=foot-6-k*35
		var half: float=23-k*2.4
		c.stroke(Vector2(38-half,y),Vector2(38+half-3,y-33),1.0,1.0,pole[1])
		c.stroke(Vector2(38+half,y),Vector2(38-half+3,y-33),1.0,1.0,pole[2])
		c.timber(int(38-half),int(y)-34,int(half*2),3,pole)
		for side in [-1,1]: c.box(int(38+side*(half-1))-1,int(y)-35,3,5,STRAW[4])
	for side in [-1,1]: _pillar(38+side*23,foot-2,112,4.4,4,pole,-side*8,.22)
	# The ladder.
	for side in [0,6]: c.line(Vector2(35+side,foot),Vector2(35+side,foot-112),pole[4])
	for q in 18: c.box(35,foot-5-q*6,7,1,pole[3])
	c.timber(11,foot-116,54,4,WOOD)
	c.timber(9,foot-113,58,1,WOOD.slice(0,3))
	for x in [12,24,36,48,60]: c.timber(x,foot-129,3,14,WOOD)
	c.timber(10,foot-130,56,3,WOOD.slice(1))
	c.timber(12,foot-123,52,1,WOOD)
	for x in [14,59]: c.timber(x,foot-150,3,24,WOOD)
	# The bell.
	c.line(Vector2(38,foot-150),Vector2(38,foot-144),STRAW[2])
	c.poly([Vector2(35,foot-144),Vector2(41,foot-144),Vector2(43,foot-136),Vector2(33,foot-136)],GOLD[1])
	c.line(Vector2(36,foot-143),Vector2(34,foot-137),GOLD[3])
	_thatch(Vector2(38,foot-147),72,22,18)
	c.timber(28,foot-167,20,3,WOOD)
	c.timber(37,foot-171,2,8,WOOD)

## The tower the clan's enemies left against the wall: wheels, ladders, wet hides, arrows in the wood.
func _siege_tower() -> void:
	var foot: int=c.h
	var wood: Array=[Color("17100d"),Color("2a1d17"),Color("402d23"),Color("5a4132"),Color("7a5a44")]
	for side in [-1,1]: c.stroke(Vector2(46+side*37,foot-16),Vector2(46+side*25,foot-158),2.6,2.2,wood[3 if side<0 else 2])
	for side in [-1,1]: c.line(Vector2(46+side*37-2,foot-16),Vector2(46+side*25-2,foot-158),wood[4])
	for k in 4:
		var y: int=foot-50-k*32
		var half: int=37-k*3
		if k in [0,2]: _boards(46-half+3,y+4,half*2-6,20,wood,5)
		c.stroke(Vector2(46-half,y+30),Vector2(46+half-3,y+3),1.3,1.3,wood[1])
		c.timber(46-half,y,half*2,4,wood)
		for q in 5: c.put(46-half+4+q*int(half*.45),y+1,IRON[4])
	# Hides against the fire arrows, and the arrows that came all the same.
	for hide: Array in [[18,-120,24,26],[46,-86,26,24]]:
		for yy in hide[3]+4:
			for xx in hide[2]:
				if yy>hide[3]+int(c.chance((xx+hide[0])/3,1,8)*5)-3: continue
				c.put(hide[0]+xx,foot+hide[1]+yy,c.tone([Color("2c1c16"),Color("4a3024"),Color("6a4836"),Color("8a6248")],.6-xx/float(hide[2])*.3+(c.noise(xx+hide[0],yy,20,18,4)-.5)*.5,xx,yy,.5))
	for k in 11:
		var at:=Vector2(c.rng.randf_range(16,76),foot-c.rng.randf_range(46,166))
		if not _filled(int(at.x),int(at.y)): continue
		c.line(at,at+Vector2(8,-5),PALE_WOOD[3])
		c.box(int(at.x)+7,int(at.y)-7,2,3,PAPER[2])
	for side in [0,9]: c.line(Vector2(41+side,foot-18),Vector2(41+side,foot-150),wood[4])
	for q in 20: c.box(41,foot-24-q*6,10,1,wood[4])
	_boards(14,foot-172,64,19,wood,5,true)
	c.timber(12,foot-154,68,4,wood)
	for q in 6: _block(14+q*11,foot-181,8,10,wood,.5)
	c.timber(4,foot-22,84,6,wood)
	for side in [-1,1]: _wheel(Vector2(46+side*28,foot-10),10,wood,6)
	for k in 40:
		var x: int=int(c.rng.randf_range(12,80))
		var y: int=foot-int(c.rng.randf_range(120,182))
		if _filled(x,y): c.put(x,y,FIRE[1 if k%3 else 2])

func _tent() -> void:
	var foot: int=c.h
	var cloth: Array=[Color("3c3020"),Color("5e4d34"),Color("7f6a49"),Color("a08860"),Color("c0a87e")]
	c.stroke(Vector2(31,foot-46),Vector2(28,foot-56),1.2,1.0,WOOD[3])
	for y in 48:
		var t: float=y/48.0
		var l: float=lerpf(30,3,t)
		var r: float=lerpf(32,55,t)
		for x in range(int(l),int(r)):
			var u: float=(x-l)/(r-l)
			var crease: float=sin((x-31)/(3.0+y*.14)*1.6)*.10
			c.put(x,foot-48+y,c.tone(cloth,.80-u*.55+crease+(c.noise(x,y,12,12,6)-.5)*.22-(.2 if y>45 else 0.0),x,y,.4))
	# The way in, one flap thrown back; a patch; pegs and ropes.
	c.poly([Vector2(30,foot-34),Vector2(20,foot),Vector2(38,foot)],Color("17100b"))
	c.poly([Vector2(30,foot-34),Vector2(38,foot),Vector2(43,foot-3)],cloth[4])
	c.line(Vector2(30,foot-34),Vector2(20,foot),cloth[0])
	c.box(42,foot-22,7,7,cloth[1])
	for q in 4: c.put(42+q*2,foot-23,cloth[4])
	for side: Array in [[3,-2],[56,61]]:
		c.line(Vector2(31,foot-44),Vector2(side[1] if side[1]>0 else 0,foot-1),STRAW[2])
	# What they took from the road.
	c.round_thing(Vector2(50,foot-5),6,5,PALE_WOOD.slice(0,5))
	c.line(Vector2(47,foot-9),Vector2(53,foot-9),RED[2])

func _campfire() -> void:
	var foot: int=c.h
	for q in 3: c.stroke(Vector2(8+q*13,foot),Vector2(21+(q-1)*1.6,foot-30),1.2,1.0,WOOD[2+q%2])
	c.box(19,foot-31,5,2,STRAW[3])
	c.line(Vector2(21,foot-29),Vector2(21,foot-20),IRON[2])
	c.round_thing(Vector2(21.5,foot-15),6.4,4.8,IRON)
	c.box(15,foot-20,14,2,IRON[3])
	c.box(15,foot-20,14,1,IRON[4])
	for q in 7: c.stone(Vector2(9+q*4,foot-1),2.6,1.8,STONE)
	for q in 3: c.stroke(Vector2(13+q*3,foot-2),Vector2(29-q*3,foot-4),1.4,1.2,WOOD[1])
	for q in 6: c.put(15+q*2,foot-3,FIRE[2+q%2])
	# A bowl and a jug beside it.
	c.round_thing(Vector2(38,foot-3),3,3,[Color("2a3440"),Color("465668"),Color("6c8094"),Color("9ab0c0")])
	c.box(37,foot-7,2,2,Color("6c8094"))

func _chest() -> void:
	var foot: int=c.h
	_boards(2,foot-11,22,11,PALE_WOOD.slice(0,5),4)
	_boards(2,foot-17,22,6,PALE_WOOD.slice(0,5),3)
	for x in [2,12,22]: c.box(x,foot-17,2,17,IRON[2])
	for x in [2,12,22]: c.box(x,foot-17,1,17,IRON[4])
	c.box(2,foot-11,22,1,WOOD[0])
	c.box(10,foot-13,5,5,GOLD[2])
	c.box(12,foot-11,1,2,DARK)
	for q in 5: c.disc(Vector2(5+q*3.4,foot-18-(q%2)),1.6,GOLD[3] if q%2 else GOLD[2])

## Fruit, fish and pots under a roof of boards; the curtain is hung by the game.
func _stall() -> void:
	var foot: int=c.h
	for x in [10,62]: c.timber(x,foot-56,4,56,WOOD)
	_boards(9,foot-23,58,23,WOOD.slice(0,5),5)
	for x in [9,27,46,63]: c.timber(x,foot-23,3,23,WOOD)
	c.timber(6,foot-26,64,4,PALE_WOOD.slice(0,5))
	for q in 5:
		var x: int=9+q*11
		c.box(x,foot-31,10,5,PALE_WOOD[2])
		c.box(x,foot-31,10,1,PALE_WOOD[4])
		for k in 4:
			var spot:=Vector2(x+2+k*2,foot-32-(1 if k in [1,2] else 0))
			match q:
				0: c.disc(spot,1.5,RED[3])
				1: c.disc(spot,1.5,Color("f0a63a"))
				2: c.disc(spot,1.6,LEAF[3])
				3: c.disc(spot,1.4,Color("8a5a9a"))
				4: c.stroke(spot+Vector2(-2,0),spot+Vector2(1,0),1.1,.6,Color("a9b8c6") if k%2 else Color("8696a8"))
	# Bottles on a shelf behind, a price board, baskets below.
	c.timber(14,foot-42,48,2,WOOD)
	for q in 7:
		c.box(17+q*6,foot-47,3,5,[Color("5a7a8a"),Color("8a5a3a"),Color("4a6a4a"),Color("b8a070")][q%4])
		c.box(18+q*6,foot-49,1,2,PALE_WOOD[3])
	_block(30,foot-17,16,11,PALE_WOOD.slice(1),.6)
	for q in 3: c.box(33,foot-15+q*3,10-q*2,1,DARK)
	for q in 2: c.round_thing(Vector2(18+q*36,foot-6),5.4,4.4,STRAW)
	_tiles(Vector2(38,foot-57),76,56,7,[Color("241c18"),Color("3a2e26"),Color("544234"),Color("705a46"),Color("907658")],1.0)

## The mill: nobody has ground rice here for years, but the wheel still turns.
func _mill() -> void:
	var foot: int=c.h
	_block(8,foot-6,62,6,STONE,.36)
	for q in 7: c.stone(Vector2(12+q*9,foot-2),5,2.6,STONE)
	_boards(10,foot-58,58,52,WOOD.slice(0,5),5)
	for x in [8,37,66]: c.timber(x,foot-60,4,55,WOOD)
	c.timber(8,foot-32,62,3,WOOD)
	c.box(44,foot-50,19,15,WOOD[0])
	_paper(45,foot-49,17,13,1.0)
	c.box(16,foot-28,18,22,Color("17100b"))
	c.box(18,foot-24,6,18,Color("38220f"))
	for k in 3: c.round_thing(Vector2(45+k*8,foot-9),4.4,3.6,PALE_WOOD.slice(0,5))
	# The hole of the axle, wet and green.
	c.disc(Vector2(10,foot-31),4,WOOD[0])
	for k in 16: c.tuft(Vector2(c.rng.randf_range(8,16),foot-c.rng.randf_range(4,40)),1.8,1.4,MOSS)
	_thatch(Vector2(38,foot-58),76,42,22,[Color("2c2618"),Color("463c26"),Color("625436"),Color("7f6f48"),Color("9c8a5c"),Color("b8a674")])
	c.timber(17,foot-84,42,4,WOOD)
	for q in 4: for side in [-1.0,1.0]: c.stroke(Vector2(22+q*11-2.4*side,foot-78),Vector2(22+q*11+2.4*side,foot-86),1.2,1.0,WOOD[4 if side>0 else 2])
	for k in 8: c.tuft(Vector2(c.rng.randf_range(10,66),foot-c.rng.randf_range(60,74)),3,1.5,MOSS)

## The wheel of the mill in WHEEL_FRAMES pictures, which turn it by one of its eight spokes.
func _mill_wheel() -> void:
	for frame in WHEEL_FRAMES:
		var middle:=Vector2(34+frame*68,34)
		var turn: float=TAU/8.0*frame/WHEEL_FRAMES
		for ring: Array in [[31.0,3.0],[23.0,2.0]]:
			for y in range(-33,34):
				for x in range(-33,34):
					var far: float=Vector2(x+.5,y+.5).length()
					if far>ring[0] or far<ring[0]-ring[1]: continue
					c.put(int(middle.x)+x,int(middle.y)+y,c.tone(WOOD,.62-(x*.4+y*.6)/31.0*.34+(c.chance(int((atan2(y,x)-turn+TAU*2)*9),int(ring[0]),6)-.5)*.3-(.3 if far<ring[0]-ring[1]+.9 else 0.0),x,y,.3))
		for k in 8:
			var way:=Vector2.from_angle(turn+k*TAU/8.0)
			var side: Vector2=way.orthogonal()
			c.stroke(middle,middle+way*30,1.3,1.3,WOOD[2 if way.y>0 else 3])
			c.line(middle+way*4-Vector2(0,1),middle+way*29-Vector2(0,1),WOOD[4 if way.y<=0 else 3])
			# The paddles, wet below.
			c.stroke(middle+way*26-side*5,middle+way*32+side*4,1.6,1.6,WOOD[4] if way.y<.2 else WOOD[2])
			if way.y>.2: c.line(middle+way*27-side*5,middle+way*33+side*3,Color("8fc4d8"))
			else: c.line(middle+way*25-side*5,middle+way*31+side*4,WOOD[5])
			if way.y>.5: c.tuft(middle+way*28,1.8,1.3,MOSS)
		c.disc(middle,4.4,WOOD[1])
		c.disc(middle,3.2,IRON[3])
		c.disc(middle,1.4,IRON[1])
