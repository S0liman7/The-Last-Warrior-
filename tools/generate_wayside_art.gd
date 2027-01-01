extends "res://tools/scenery_tool.gd"
## Paints what hangs, stands and lies at the wayside into res://art/scenery/: lanterns, bells,
## banners, flags, casks, boats, nets, posts and chains, and what can hurt or stop him: spikes, arena
## gates, walls that break. Pictures in strips hold one column or row for each of the five lands.
##   godot --headless --path . --script res://tools/generate_wayside_art.gd [-- --only=lamp,bell]
const CLOTH_RED: Array[Color]=[Color("3a0c10"),Color("5e1518"),Color("86201f"),Color("a93329"),Color("c9503a")]
const CLOTH_WHITE: Array[Color]=[Color("8a7e70"),Color("b4a792"),Color("d6cab2"),Color("ece2ca"),Color("fbf4e2")]
const GREEN_CANE: Array[Color]=[Color("33451f"),Color("506b2a"),Color("76963a"),Color("a0bf58"),Color("cfe08c")]
const WET_WOOD: Array[Color]=[Color("17120e"),Color("2c241b"),Color("463a2b"),Color("63533d"),Color("857255")]
const FROST_WOOD: Array[Color]=[Color("2a2a34"),Color("454450"),Color("66626a"),Color("8c8686"),Color("b6b0aa")]
const COAL_WOOD: Array[Color]=[Color("120a09"),Color("231512"),Color("38221b"),Color("523427"),Color("744c38")]
const ICE: Array[Color]=[Color("4a7ea4"),Color("76abcd"),Color("a4d0e6"),Color("cfeaf6"),Color("ffffff")]
## What a post is made of, by land; the sixth is plain wood.
const POSTS: Array=[GREEN_CANE,RED,WET_WOOD,FROST_WOOD,COAL_WOOD,WOOD]
const POST_CELL: int=8
const BARRIER_CELL: int=24
const TOP_CELL: int=32

func _init() -> void: pictures={
	"lamp":[17,23,_lamp,[]],"lamp_post":[30,62,_lamp_post,["snow"]],"bell":[30,35,_bell,[]],"bell_roof":[88,18,_bell_roof,["snow"]],
	"ema_rack":[66,50,_ema_rack,["snow"]],"ema":[48,13,_ema,[]],"offering_box":[44,30,_offering_box,[]],"bell_rope":[14,48,_bell_rope,[]],
	"boat":[76,48,_boat,[]],"net":[66,56,_net,[]],"barrels":[46,46,_barrels,["burnt"]],"crates":[48,46,_crates,["burnt"]],
	"anvil":[60,56,_anvil,[]],"fallen_banner":[78,20,_fallen_banner,["burnt"]],"scarecrow":[52,62,_scarecrow,["snow"]],
	"taiko":[48,62,_taiko,[]],"beams":[250,172,_beams,[]],"sunken_torii":[104,90,_sunken_torii,[]],
	"flags":[50,12,_flags,[]],"banner_red":[18,60,_banner_red,[]],"banner_white":[18,60,_banner_white,[]],"banner_pole":[26,92,_banner_pole,["snow"]],
	"noren":[54,16,_noren,[]],"chain":[5,12,_chain,[]],"posts":[POST_CELL*6,64,_posts,[]],"feet":[12*6,6,_feet,[]],"plank":[18,7,_plank,[]],
	"pennant":[20,13,_pennant,[]],"scroll":[22,14,_scroll,[]],"letter":[17,12,_letter,[]],"talisman":[7,13,_talisman,[]],
	"spikes":[64,16*4,_spikes,[]],"coals":[64,10,_coals,[]],"barrier":[BARRIER_CELL*5,64,_barrier,[]],"barrier_top":[TOP_CELL*5,18,_barrier_top,[]],
	"way_gate":[66,74,_way_gate,["snow","burnt"]],"walls":[32*4,32,_walls,[]]}

## A paper lantern with a sign on it, lit.
func _lamp() -> void:
	c.box(8,0,1,3,DARK)
	for y in range(3,20):
		var half: float=7.4*sqrt(maxf(0.0,1.0-pow((y-11.0)/10.6,2.0)))
		for x in range(int(-half),int(half)+1):
			var glow: float=1.0-absf(x/8.0)*.62-absf(y-12.0)/20.0-(.20 if y%3==0 else 0.0)
			c.put(8+x,y,c.tone([Color("6a1a14"),Color("a83020"),Color("e2562c"),Color("ff9a4a"),Color("ffd48a"),Color("fff2c4")],glow,x,y,.5))
	for row: Array in [[6,8,5],[8,9,1],[6,11,5],[8,12,3],[6,14,2],[9,14,2]]: c.box(row[0],row[1],row[2],1 if row[2]>1 else 2,Color("5a1410"))
	for y in [2,20]: c.box(5,y,7,2,Color("1a1210"))
	c.box(5,2,7,1,Color("4a3a30"))
	c.box(8,22,1,1,RED[3])

## A post with an arm, a small roof on its head, a rope, moss at its foot. The lantern is separate.
func _lamp_post() -> void:
	var foot: int=c.h
	_pillar(7,foot,57,5,4,WOOD,0,.35)
	c.timber(4,foot-55,22,3,WOOD.slice(1))
	c.stroke(Vector2(9,foot-44),Vector2(17,foot-52),1.2,1.0,WOOD[2])
	for y in 4: c.box(3-y/2+1,foot-61+y,7+y,1,TILE[3-y/2])
	c.box(1,foot-57,13,1,TILE[0])
	c.box(4,foot-30,6,3,STRAW[3])
	c.box(4,foot-28,6,1,STRAW[1])
	c.line(Vector2(9,foot-28),Vector2(11,foot-23),STRAW[2])
	for q in 4: c.stone(Vector2(4+q*2.4,foot-1),2.4,1.8,STONE)
	_mossy(.30)

## The bell of the temple: bronze gone green, rows of knobs, a flower where the beam strikes it.
func _bell() -> void:
	var bronze: Array=[Color("231d18"),Color("40352a"),Color("62523c"),Color("877252"),Color("b09a6e"),Color("d8c698")]
	for q in 9: c.dot(Vector2(15+cos(PI+PI*q/8.0)*3.4,4+sin(PI+PI*q/8.0)*3.4),bronze[3])
	c.box(11,3,8,3,bronze[2])
	for y in range(5,34):
		var t: float=(y-5)/29.0
		var half: float=8.6*sqrt(minf(1.0,t*5.0+.25))+t*3.0+(1.2 if y>30 else 0.0)
		for x in range(int(-half),int(ceil(half))):
			var u: float=(x+.5)/half
			var band: bool=y in [12,19,29]
			var bright: float=.66-u*.44-u*u*.14+(c.noise(x+16,y,9,10,5)-.5)*.26+(.16 if band else 0.0)-(.16 if (y-1) in [12,19,29] else 0.0)-(.2 if y>32 else 0.0)
			var colour: Color=c.tone(bronze,bright,x,y,.35)
			if c.noise(x+16,y+9,8,9,12)>.70: colour=colour.lerp(Color("5f8a72"),.55)
			c.put(15+x,y,colour)
	for row in 2: for q in 5: c.put(9+q*3,14+row*2,bronze[5] if q<3 else bronze[3])
	c.disc(Vector2(15,24),3.0,bronze[1])
	for q in 8: c.dot(Vector2(15,24)+Vector2.from_angle(q*TAU/8)*2.1,bronze[5])
	c.dot(Vector2(15,24),bronze[5])

func _bell_roof() -> void:
	c.timber(7,14,74,4,WOOD)
	for q in 12: c.box(9+q*6,12,3,2,PALE_WOOD[2])
	_tiles(Vector2(44,11),86,50,9,TILE,3.0)

## The rack for wishes: rails, a small roof. The wooden tablets (ema) are laid over it, row by row.
func _ema_rack() -> void:
	roofed=true
	var foot: int=c.h
	for x in [6,56]: c.timber(x,foot-42,4,42,WOOD)
	for x in [4,54]: _block(x,foot-3,8,3,STONE,.4)
	for y in [-39,-26,-12]: c.timber(5,foot+y,56,2,WOOD.slice(1))
	for y in range(foot-37,foot-12):
		for x in range(10,56): if (x+y)%6==0 or (x-y)%6==0: c.put(x,y,WOOD[1])
	_tiles(Vector2(33,foot-43),64,44,5,[Color("241c18"),Color("3a2e26"),Color("544234"),Color("705a46"),Color("907658")],1.0)
	_mossy(.14)

func _ema() -> void:
	for k in 6:
		var x: int=1+k*8
		c.line(Vector2(x+3,0),Vector2(x+3,2),RED[3])
		c.poly([Vector2(x,4),Vector2(x+3.5,2),Vector2(x+7,4),Vector2(x+7,10),Vector2(x,10)],PALE_WOOD[3])
		c.box(x,9,7,2,PALE_WOOD[2])
		c.line(Vector2(x,4),Vector2(x+3,2),PALE_WOOD[5])
		match k%4:
			0: for q in 3: c.box(x+1,5+q*2-q/2,5-q,1,Color("4a3426"))
			1:
				c.disc(Vector2(x+3.5,6.5),1.8,RED[3])
				c.box(x+2,9,3,1,Color("4a3426"))
			2:
				c.poly([Vector2(x+1,9),Vector2(x+3,5),Vector2(x+6,9)],Color("5a7a9a"))
				c.put(x+3,5,Color("ffffff"))
			3:
				c.stroke(Vector2(x+2,8),Vector2(x+5,6),1.0,.8,Color("7a5a3a"))
				c.put(x+5,5,DARK)

func _offering_box() -> void:
	var foot: int=c.h
	for x in [4,36]: c.box(x,foot-3,5,3,WOOD[0])
	for y in 18:
		for x in 34: c.put(5+x,foot-20+y,c.tone(WOOD,.62-x/34.0*.26-(.2 if y in [8,17] else 0.0)+(c.chance(x/9,y,5)-.5)*.22,x,y,.3))
	for x in [5,37]: c.timber(x,foot-22,3,21,WOOD.slice(1))
	c.box(3,foot-24,38,3,WOOD[0])
	for q in 9: c.timber(4+q*4,foot-25,3,3,WOOD.slice(2))
	c.timber(2,foot-22,40,2,PALE_WOOD.slice(0,5))
	# The sign for an offering, burnt into the front.
	for row: Array in [[14,-17,6],[16,-18,1],[15,-14,4],[16,-13,1],[14,-11,6],[23,-17,5],[25,-18,1],[23,-14,6],[25,-12,2],[24,-10,4]]: c.box(row[0],foot+row[1],row[2],1 if row[2]>1 else 7,GOLD[2])
	for q in 4: c.box(7+q*8+q%2,foot-26,2,1,GOLD[3])
	c.disc(Vector2(40,foot-2),1.6,GOLD[2])

## A round bell under the eaves, and the thick rope with which one wakes the god.
func _bell_rope() -> void:
	c.box(6,0,2,3,WOOD[2])
	c.round_thing(Vector2(7,6),4.8,4.4,GOLD)
	c.box(3,6,9,1,GOLD[1])
	c.box(6,8,2,3,DARK)
	for y in range(10,40):
		for x in range(5,10): c.put(x,y,[RED[3],CLOTH_WHITE[3],Color("5a4a8a")][posmod((x+y)/3,3)] if x<9 else [RED[1],CLOTH_WHITE[1],Color("34285a")][posmod((x+y)/3,3)])
	c.box(4,39,7,2,GOLD[2])
	for q in 7: c.line(Vector2(4+q,41),Vector2(3+q*1.3,47),STRAW[2+q%3])

func _boat() -> void:
	var foot: int=c.h
	for y in 13:
		var t: float=y/13.0
		var l: int=int(3+pow(t,1.6)*10)
		var r: int=int(73-pow(t,1.6)*12)
		var lift: float=3.0
		for x in range(l,r):
			var bow: int=int(pow(absf(x-37)/34.0,4.0)*lift*2.0)
			var plank: bool=y in [4,8]
			c.put(x,foot-13+y-bow,c.tone(WOOD,.66-t*.46-(.24 if plank else 0.0)+(c.chance(x/11,y/4,5)-.5)*.2,x,y,.3))
	for x in range(5,71):
		var bow: int=int(pow(absf(x-37)/34.0,4.0)*6.0)
		c.put(x,foot-14-bow,WOOD[5])
		c.put(x,foot-13-bow,WOOD[1])
	for x in [18,36,54]: c.timber(x,foot-15,4,3,WOOD.slice(1))
	# The pole, a net in a heap, a basket of fish, a rope.
	c.stroke(Vector2(46,foot-12),Vector2(62,foot-47),1.1,.9,PALE_WOOD[3])
	c.line(Vector2(45,foot-12),Vector2(61,foot-47),PALE_WOOD[5])
	for k in 9: c.tuft(Vector2(26+c.rng.randf_range(-6,6),foot-16+c.rng.randf_range(-2,2)),4,2.4,[Color("4a4030"),Color("736448"),Color("9a8a64"),Color("bcae86")])
	for q in 3: c.disc(Vector2(22+q*5,foot-18),1.4,RED[3])
	c.box(39,foot-20,10,6,PALE_WOOD[2])
	for q in 5: c.box(39+q*2,foot-20,1,6,PALE_WOOD[1])
	for q in 3: c.stroke(Vector2(41+q*3,foot-21),Vector2(43+q*3,foot-23),1.1,.6,Color("a9b8c6"))
	c.line(Vector2(8,foot-16),Vector2(2,foot-6),STRAW[3])

func _net() -> void:
	var foot: int=c.h
	for x in [3,59]: _pillar(x+2,foot,52,4,3.4,WET_WOOD,0,.4)
	c.timber(2,foot-51,62,2,WET_WOOD.slice(1))
	for x in range(6,60):
		var deep: float=33+sin((x-6)/53.0*PI)*7.0-pow(absf(x-33)/27.0,2.0)*6.0
		for y in int(deep):
			var bend: int=int(sin(x*.12)*1.6)
			if posmod(x+y+bend,6)==0 or posmod(x-y-bend,6)==0: c.put(x,foot-49+y,Color("b8a882") if (x+y)%3 else Color("8a7a58"))
		if x%7==0: c.disc(Vector2(x,foot-49+deep),1.5,Color("8a5a3a"))
	for q in 4: c.disc(Vector2(10+q*14,foot-51),1.8,RED[3] if q%2 else Color("d8b050"))
	c.stroke(Vector2(38,foot-30),Vector2(43,foot-33),1.8,.9,Color("9fb0be"))
	c.line(Vector2(44,foot-34),Vector2(46,foot-32),Color("9fb0be"))
	_mossy(.16)

func _barrels() -> void:
	var foot: int=c.h
	_barrel(14,foot,20,21,true)
	_barrel(34,foot,20,21,true)
	_barrel(24,foot-21,20,21,true)
	c.line(Vector2(14,foot-39),Vector2(14,foot-29),STRAW[4])
	c.line(Vector2(34,foot-39),Vector2(34,foot-29),STRAW[4])
	c.box(41,foot-4,4,4,Color("7f8a92"))
	c.box(41,foot-4,4,1,Color("aeb8be"))

func _crates() -> void:
	var foot: int=c.h
	for crate: Array in [[1,0],[24,0],[12,-22]]:
		var x: int=crate[0]
		var y: int=foot+crate[1]-22
		for yy in 22:
			for xx in 22:
				var frame: bool=xx<3 or xx>18 or yy<3 or yy>18
				var brace: bool=absi(xx-yy)<2
				var bright: float=.42-xx/22.0*.2+(c.chance(xx/7+x,yy/4+y,5)-.5)*.2-(.2 if yy%4==3 else 0.0)
				if brace: bright=.62-xx/22.0*.2
				if frame: bright=.70-xx/22.0*.3-yy/22.0*.12
				if xx in [3,18] or yy in [3,18]: bright-=.3
				c.put(x+xx,y+yy,c.tone(WOOD,bright,xx,yy,.25))
		for corner: Vector2i in [Vector2i(1,1),Vector2i(20,1),Vector2i(1,20),Vector2i(20,20)]: c.put(x+corner.x,y+corner.y,IRON[4])
	c.box(17,foot-34,11,8,PAPER[2])
	for q in 3: c.box(19,foot-32+q*2,7-q*2,1,Color("4a3426"))
	for x in [6,40]: c.line(Vector2(x,foot-22),Vector2(x,foot-1),STRAW[3])

## The smith's place: anvil on a stump, hammer, tongs, a trough of water, a blade that still glows.
func _anvil() -> void:
	var foot: int=c.h
	_pillar(30,foot,18,20,17,WOOD,0,.5)
	c.box(20,foot-18,19,2,PALE_WOOD[3])
	for q in 3: c.box(23+q*4,foot-17,2,1,PALE_WOOD[1])
	c.poly([Vector2(22,foot-18),Vector2(38,foot-18),Vector2(35,foot-23),Vector2(25,foot-23)],IRON[1])
	for y in 7:
		var l: int=14+y/2
		var r: int=48-y
		for x in range(l,r): c.put(x,foot-30+y,c.tone(IRON,.74-y*.09-(x-14)/60.0+(.2 if y==0 else 0.0),x,y,.3))
	c.stroke(Vector2(17,foot-32),Vector2(42,foot-32),1.4,1.0,Color("ff9a3a"))
	c.line(Vector2(20,foot-32),Vector2(38,foot-32),Color("fff0b8"))
	# Hammer and tongs.
	c.stroke(Vector2(44,foot-25),Vector2(53,foot-46),1.3,1.2,PALE_WOOD[2])
	c.box(47,foot-52,12,6,IRON[2])
	c.box(47,foot-52,12,1,IRON[4])
	c.line(Vector2(9,foot),Vector2(16,foot-24),IRON[3])
	c.line(Vector2(13,foot),Vector2(14,foot-24),IRON[2])
	_boards_of(0,foot-9,12,9)
	c.box(1,foot-9,10,1,Color("6fb0cc"))
	for k in 14: c.put(int(c.rng.randf_range(16,46)),foot-1-c.rng.randi()%2,FIRE[1+c.rng.randi()%3])

func _boards_of(x: int,y: int,wide: int,high: int) -> void:
	for xx in wide: for yy in high: c.put(x+xx,y+yy,c.tone(WOOD,.5-xx/float(wide)*.2-(.26 if xx%4==3 else 0.0),xx,yy,.3))

func _fallen_banner() -> void:
	var foot: int=c.h
	c.stroke(Vector2(2,foot-2),Vector2(46,foot-10),1.3,1.3,WOOD[2])
	c.line(Vector2(2,foot-3),Vector2(46,foot-11),WOOD[4])
	for q in 5: c.line(Vector2(46,foot-10),Vector2(50+q,foot-14+q*2),WOOD[3+q%2])
	c.stroke(Vector2(56,foot-2),Vector2(75,foot-1),1.3,1.2,WOOD[2])
	for x in range(18,56):
		var u: float=(x-18)/38.0
		var top: float=foot-7-u*5+sin(u*9.0)*1.2
		var bottom: float=foot-1-maxf(0.0,sin(u*7.0+1.0))*2.0
		for y in range(int(top),int(bottom)+1):
			if u>.93 and c.chance(x,y,4)>.5: continue
			c.put(x,y,c.tone(CLOTH_RED,.62+sin(u*21.0+(y-top)*.5)*.26-(y-top)*.03,x,y,.4))
	c.disc(Vector2(36,foot-6),2.6,GOLD[2])
	c.disc(Vector2(36,foot-6),1.2,CLOTH_RED[1])

## A scarecrow in somebody's old coat. The crows know him by now.
func _scarecrow() -> void:
	var foot: int=c.h
	_pillar(26,foot,50,3,3,WOOD,0,.4)
	c.timber(5,foot-37,42,3,WOOD)
	var coat: Array=[Color("1c2436"),Color("2f3c58"),Color("48587a"),Color("66789a"),Color("8a9ab8")]
	for y in 25:
		var t: float=y/25.0
		var half: float=lerpf(12,8.5,t)
		for x in range(int(-half),int(half)+1):
			var ragged: float=22+c.chance((x+20)/2,1,5)*5-3
			if y>ragged: continue
			var fold: float=sin(x*.9+y*.12)*.16
			c.put(26+x,foot-39+y,c.tone(coat,.58-x/half*.26+fold+(.14 if absi(x)<2 else 0.0),x,y,.4))
	for side in [-1,1]:
		for y in 10:
			for x in range(11,20): if y<8+int(c.chance(x,side+5,6)*3): c.put(26+side*x,foot-39+y,c.tone(coat,.52-(.2 if side>0 else 0.0)+sin(x*1.3)*.14,x,y,.4))
		for q in 5: c.line(Vector2(26+side*20,foot-36),Vector2(26+side*(24+q%2),foot-39+q*1.6),STRAW[2+q%3])
	c.box(20,foot-22,13,2,RED[2])
	c.box(29,foot-30,5,5,Color("8a6a4a"))
	for q in 3: c.put(29+q*2,foot-31,Color("d8c8a0"))
	# A sack for a head, with a face somebody drew kindly.
	c.round_thing(Vector2(26,foot-44),5.6,5.4,PALE_WOOD.slice(1))
	c.box(23,foot-45,2,1,DARK)
	c.box(28,foot-45,2,1,DARK)
	for row: Array in [[24,-41],[25,-40],[26,-40],[27,-40],[28,-41]]: c.put(row[0],foot+row[1],DARK)
	for y in 7:
		var half: float=2+y*1.9
		for x in range(int(-half),int(half)+1): c.put(26+x,foot-54+y,c.tone(STRAW,.70-x/half*.24-(.2 if posmod(x+y,4)==0 else 0.0),x,y,.3))
	c.box(13,foot-47,27,1,STRAW[0])
	c.crow(Vector2(10,foot-38),1.0,Color("121018"))
	c.put(13,foot-45,Color("e8c870"))

func _taiko() -> void:
	c.drum(Vector2(24,33),16.0,[Color("241210"),Color("4a2018"),Color("7a3222"),Color("a84a30"),Color("d07a4c")],[Color("8a7450"),Color("b89c6c"),Color("dcc494"),Color("f2e2ba")])
	for q in 18: c.dot(Vector2(24,33)+Vector2.from_angle(TAU*q/18)*16.4,GOLD[3])
	for x in [16,31]: c.stroke(Vector2(x,58),Vector2(x+4,44),1.0,.9,PALE_WOOD[4])

## What is left of a hall: two posts, a beam that still glows, a rafter that has come down.
func _beams() -> void:
	var foot: int=c.h
	for x in [15,228]: _pillar(x+3,foot,160,8,7,COAL_WOOD,0,.4)
	c.stroke(Vector2(21,foot-150),Vector2(229,foot-86),3.4,2.8,COAL_WOOD[1])
	c.line(Vector2(21,foot-153),Vector2(229,foot-89),COAL_WOOD[3])
	c.timber(5,foot-166,240,8,COAL_WOOD)
	for x in range(18,240,31): c.timber(x,foot-171,5,6,COAL_WOOD)
	for side in [-1,1]: c.stroke(Vector2(125+side*106,foot-138),Vector2(125+side*88,foot-159),2,1.8,COAL_WOOD[2])
	for k in 60:
		var u: float=c.rng.randf()
		var x: int=int(lerpf(40,220,u))
		if c.noise(x,3,14,1,5)>.52: c.box(x,foot-166+c.rng.randi()%3,2+c.rng.randi()%4,1,FIRE[1+c.rng.randi()%3])
	for k in 16:
		var u: float=c.rng.randf()
		c.box(int(lerpf(21,229,u)),int(foot-152+u*64),2,1,FIRE[1+c.rng.randi()%2])
	# Roof tiles hang on by habit.
	for x in range(8,60,5): c.box(x,foot-168,4,3,TILE[1+c.rng.randi()%3])

## The marsh has it by the knees.
func _sunken_torii() -> void:
	var foot: int=c.h
	var red: Array=[Color("35100f"),Color("571b18"),Color("7a2a22"),Color("9c4130"),Color("bc6248")]
	c.turn=.13
	c.origin=Vector2(50,foot-2)
	c.pivot=Vector2.ZERO
	for side in [-1,1]:
		var x: float=side*23.5
		c.band(Vector2(x,8),Vector2(x,-64),3.0,2.7,red[2])
		c.band(Vector2(x-1.8,8),Vector2(x-1.8,-64),.9,.9,red[4])
		c.band(Vector2(x+2.0,8),Vector2(x+2.0,-64),.9,.8,red[1])
	c.band(Vector2(-31,-53),Vector2(31,-53),2.2,2.2,red[2])
	c.band(Vector2(-31,-54.4),Vector2(31,-54.4),.7,.7,red[4])
	c.poly([Vector2(-37,-65),Vector2(37,-65),Vector2(39,-69),Vector2(-39,-69)],red[3])
	c.poly([Vector2(-38,-69),Vector2(39,-69),Vector2(42,-74),Vector2(-41,-74)],TILE[2])
	c.band(Vector2(-40,-73.6),Vector2(41,-73.6),.6,.6,TILE[4])
	c.poly([Vector2(-4,-64),Vector2(4,-64),Vector2(4,-55),Vector2(-4,-55)],PALE_WOOD[2])
	c.band(Vector2(-2,-62),Vector2(-2,-57),.6,.6,DARK)
	c.band(Vector2(1,-61),Vector2(1,-58),.6,.6,DARK)
	c.turn=0.0
	c.origin=Vector2.ZERO
	# Barnacles, weeds that hang from the beam, a broken rope.
	for k in 60:
		var x: int=int(c.rng.randf()*c.w)
		var y: int=foot-1-int(pow(c.rng.randf(),1.6)*34)
		if _filled(x,y): c.put(x,y,MOSS[c.rng.randi()%4])
	for k in 16:
		var x: int=int(c.rng.randf_range(14,92))
		for y in range(4,c.h-8):
			if _filled(x,y) and not _filled(x,y+1):
				for q in int(c.rng.randf_range(2,9)): c.put(x+int(sin(q*.7)),y+1+q,MOSS[1+q%2])
				break
	_mossy(.44)

func _flags() -> void:
	var colours: Array=[Color("3a6fb8"),Color("f0f2f4"),Color("c4392e"),Color("4f9a4a"),Color("e8bc4c")]
	for k in 5:
		var ramp: Array=[colours[k].darkened(.42),colours[k].darkened(.18),colours[k],colours[k].lightened(.22)]
		for y in 11:
			for x in 9: if y<10 or c.chance(x,k,5)>.4: c.put(k*10+x,y,c.tone(ramp,.72-x*.03-(.3 if y==0 else 0.0),x,y,.3))
		for row in 3: for q in 5: if c.chance(q,row,k)>.3: c.put(k*10+2+q,3+row*2,ramp[0])

func _banner(cloth: Array,edge: Color,sign: Color) -> void:
	for y in 58:
		for x in 16:
			if y>53 and y-53>c.chance(x/2,3,7)*5: continue
			var rim: bool=x<2 or x>13
			c.put(1+x,y,c.tone(cloth,.60-x*.012+sin(y*.23+x*.2)*.10+(c.chance(x,y,5)-.5)*.10,x,y,.4) if not rim else edge.darkened(.12*(y%6/3)))
	c.box(1,0,16,2,edge.darkened(.3))
	# The crest of the clan: three stars in a ring.
	c.disc(Vector2(9,14),6.0,sign)
	c.disc(Vector2(9,14),4.9,cloth[2])
	for q in 3: c.disc(Vector2(9,14)+Vector2.from_angle(-PI*.5+TAU*q/3.0)*2.5,1.5,sign)
	for row: Array in [[6,25,7],[9,23,1],[6,29,7],[7,32,2],[11,32,2],[6,37,7],[9,35,1],[8,40,4],[7,43,5]]: c.box(row[0],row[1],row[2],1 if row[2]>1 else 8,sign)

func _banner_red() -> void: _banner(CLOTH_RED,Color("2a0a0c"),GOLD[3])
func _banner_white() -> void: _banner(CLOTH_WHITE,RED[2],Color("a8322a"))

func _banner_pole() -> void:
	var foot: int=c.h
	_pillar(6,foot-2,86,3,2.6,WOOD,0,.4)
	c.timber(5,foot-87,19,2,WOOD.slice(1))
	c.round_thing(Vector2(6,foot-89),2,2.2,GOLD)
	for q in 4: c.stone(Vector2(3+q*2.4,foot-2),2.6,2.0,STONE)
	c.box(4,foot-60,4,2,STRAW[3])

## A small flag with a tail; the wind bends it from its left edge.
func _pennant() -> void:
	for x in 20:
		var half: float=6.0-x*.24
		for y in range(int(6-half),int(6+half)+1):
			if x>15 and absf(y-6)<(x-15)*.7: continue
			c.put(x,y,c.tone(CLOTH_RED,.72-(y-6+half)*.05-x*.008+(c.chance(x,y,5)-.5)*.12,x,y,.4))
	c.disc(Vector2(7,6),2.6,GOLD[3])
	c.disc(Vector2(7,6),1.2,CLOTH_RED[2])

## A scroll with a red ribbon, and a folded letter with a seal.
func _scroll() -> void:
	for y in range(2,12):
		for x in range(3,19): c.put(x,y,c.tone(PAPER,.96-(y-2)*.07-(.3 if y==11 else 0.0),x,y,.3))
	for k in 3: c.box(5+k*2,4,1,5-k,Color("6a5038"))
	for x in [1,18]:
		c.box(x,1,3,12,WOOD[2])
		c.box(x,1,1,12,WOOD[4])
		c.box(x,0,3,1,GOLD[3])
		c.box(x,13,3,1,GOLD[1])
	c.box(12,2,2,10,RED[2])
	c.box(12,2,1,10,RED[3])
	c.disc(Vector2(13,7),1.7,RED[3])
	c.line(Vector2(13,9),Vector2(15,12),RED[2])

func _talisman() -> void:
	c.box(0,0,7,13,PAPER[1])
	c.box(0,0,6,12,PAPER[3])
	c.box(1,1,4,1,RED[2])
	c.box(3,2,1,8,RED[2])
	c.box(1,5,5,1,RED[2])
	c.box(2,8,3,1,RED[2])
	c.box(1,10,2,1,RED[1])
	c.box(4,10,2,1,RED[1])

func _letter() -> void:
	c.box(0,0,17,12,WOOD[0])
	for y in range(1,11): for x in range(1,16): c.put(x,y,c.tone(PAPER,.98-y*.03-x*.012,x,y,.3))
	for x in range(1,9):
		c.put(x,1+x*5/8,PAPER[0])
		c.put(16-x,1+x*5/8,PAPER[0])
	c.disc(Vector2(8,7),2.2,RED[2])
	c.dot(Vector2(8,6),RED[4])

func _noren() -> void:
	for k in 5:
		var cloth: Array=CLOTH_RED if k%2==0 else CLOTH_WHITE
		for y in 15:
			for x in 10: if y<14 or c.chance(x/2,k,5)>.4: c.put(1+k*10.5+x,y,c.tone(cloth,.66-x*.03+sin(x*.8+k)*.10-(.24 if y==0 else 0.0),x,y,.3))
		var sign: Color=CLOTH_WHITE[3] if k%2==0 else CLOTH_RED[2]
		c.disc(Vector2(6+k*10.5,7),2.6,sign)
		c.disc(Vector2(6+k*10.5,7),1.2,cloth[2])
	c.box(0,0,54,1,WOOD[1])

## Links: they repeat downwards. The game gives them the colour of rope or iron.
func _chain() -> void:
	for y in range(0,8): for x in range(0,5): if (x in [0,4] and y in range(1,7)) or (y in [0,7] and x in range(1,4)): c.put(x,y,Color("ffffff") if x<2 or y==0 else Color("a8a8b0"))
	for y in range(6,14): c.put(2,y%12,Color("d8d8e0"))

## Upright posts that repeat downwards, one column for each land.
func _posts() -> void:
	c.wrap_y=true
	for land in 6:
		var ramp: Array=POSTS[land]
		for y in 64:
			for x in 5:
				var u: float=(x-2.0)/2.5
				var bright: float=.58-u*.40+(c.chance(x+land*9,y/9,17)-.5)*.30
				if land==0: bright=.62-u*.42+(c.chance(x,y/20,17)-.5)*.10
				var colour: Color=c.tone(ramp,bright,x,y,.3)
				c.put(land*POST_CELL+1+x,y,colour)
		match land:
			0:
				for y in [10,31,53]:
					c.box(1,y,5,1,ramp[0])
					c.box(1,y+1,4,1,ramp[4])
					c.put(0,y,ramp[1])
					c.put(6,y,ramp[0])
			1:
				for y in [6,40]: c.box(land*POST_CELL+1,y,5,2,GOLD[1])
				for k in 9: c.put(land*POST_CELL+1+c.rng.randi()%5,c.rng.randi()%64,WOOD[2])
			2: for k in 26: c.put(land*POST_CELL+c.rng.randi()%7,c.rng.randi()%64,MOSS[c.rng.randi()%3])
			3:
				for k in 5:
					var y: int=c.rng.randi()%60
					c.box(land*POST_CELL+1,y,1+c.rng.randi()%2,3+c.rng.randi()%5,SNOW[2])
			4: for k in 16: c.box(land*POST_CELL+1+c.rng.randi()%5,c.rng.randi()%64,1,1+c.rng.randi()%2,FIRE[c.rng.randi()%3])
			5:
				c.box(land*POST_CELL+1,20,5,3,STRAW[3])
				c.box(land*POST_CELL+1,22,5,1,STRAW[1])

## What a post stands on, one for each land.
func _feet() -> void:
	for land in 6:
		var x: int=land*12
		match land:
			0,2: for k in 5: c.tuft(Vector2(x+2+k*2,5),2.6,2.2,LEAF if land==0 else [Color("1e2a1c"),Color("33462a"),Color("4c6236"),Color("6c8348")])
			3: for k in 5: c.tuft(Vector2(x+2+k*2,5),3.0,2.4,SNOW)
			_: _block(x+1,1,10,5,STONE if land!=4 else COAL_WOOD,.44)

func _plank() -> void:
	for y in 5: for x in 17: c.put(x,1+y,c.tone(WOOD,.70-y*.12+(c.chance(x/5,y,5)-.5)*.24-(.2 if x in [0,16] else 0.0),x,y,.3))
	for x in [3,13]: c.box(x,0,2,7,STRAW[3])

## One row for each kind of points: bamboo, iron, thorns, ice. They repeat sideways.
func _spikes() -> void:
	c.wrap_x=true
	for k in 11:
		# Cut slantwise, pale where the knife went, bound together with rope.
		var x: float=k*5.82
		var high: int=12+k*5%4
		for q in 5: for y in high:
			if y<3 and q<3-y: continue
			c.put(int(x)+q,15-high+1+y,c.tone(GREEN_CANE,.78-q*.18,q,y,.3) if y>5 else Color("f4e8b8") if q<4 else Color("c8b478"))
	c.box(0,11,64,2,STRAW[3])
	c.box(0,12,64,1,STRAW[1])
	for k in 9:
		var x: float=k*7.1
		var high: float=12+k*7%4
		c.poly([Vector2(x,32),Vector2(x+3.2,32-high),Vector2(x+6.4,32)],IRON[2])
		c.poly([Vector2(x+.6,32),Vector2(x+3.2,32-high),Vector2(x+3,32)],IRON[4])
		c.line(Vector2(x+3.2,32-high),Vector2(x+3.2,32-high+3),Color("eef2f6"))
		if k%3==0: c.box(int(x)+3,int(32-high*.5),2,3,Color("7a3a24"))
	c.box(0,30,64,2,IRON[0])
	for k in 10:
		var x: float=k*6.4
		var lean: float=[-3.0,2.0,0.0,3.0,-1.0][k%5]
		var high: float=11+k*3%5
		c.stroke(Vector2(x+3,48),Vector2(x+3+lean,48-high),1.6,.4,Color("6a4a3a"))
		c.line(Vector2(x+2,48),Vector2(x+2.6+lean,48-high),Color("a88464"))
		for q in 2: c.line(Vector2(x+3+lean*(.4+q*.25),48-high*(.4+q*.25)),Vector2(x+3+lean*(.4+q*.25)+(3 if q else -3),48-high*(.4+q*.25)-2),Color("e8d8b8"))
		c.dot(Vector2(x+3+lean,48-high),Color("fff4dc"))
	for k in 9: c.tuft(Vector2(k*7+3,47),4,1.6,[Color("1e2a1c"),Color("33462a"),Color("4c6236")])
	for k in 12:
		var x: float=k*5.33
		var high: float=[14,9,12,7][k%4]
		c.poly([Vector2(x,64),Vector2(x+2.8,64-high),Vector2(x+5.6,64)],ICE[1])
		c.poly([Vector2(x+.4,64),Vector2(x+2.8,64-high),Vector2(x+2.7,64)],ICE[3])
		c.line(Vector2(x+2.6,64-high),Vector2(x+1.6,64-high*.4),ICE[4])

## The bed of a fire: coals, black and glowing. The flames stand on it.
func _coals() -> void:
	c.wrap_x=true
	for k in 30:
		var at:=Vector2(c.rng.randf()*64,9-c.rng.randf()*4)
		c.stone(at,c.rng.randf_range(2.4,4),c.rng.randf_range(1.8,2.8),[Color("140a09"),Color("2a1512"),Color("46221a"),Color("6a3020")])
	for k in 60:
		var x: int=c.rng.randi()%64
		var y: int=3+c.rng.randi()%7
		if c.at(x,y).a>.5: c.put(x,y,FIRE[1+c.rng.randi()%3])
	c.box(0,9,64,1,FIRE[1])

## The gates that shut an arena: beams bound with rope, talismans on them; they repeat downwards.
func _barrier() -> void:
	c.wrap_y=true
	for land in 5:
		var ramp: Array=POSTS[land]
		var left: int=land*BARRIER_CELL
		c.box(left+3,0,18,64,Color(ramp[0].darkened(.4),.86))
		for beam in 3:
			var x: int=left+3+beam*7
			for y in 64:
				for q in 4: c.put(x+q,y,c.tone(ramp,.80-q*.20+(c.chance(q+beam*5,y/8,17+land)-.5)*.24,q,y,.3))
				if land==0 and posmod(y+beam*9,21)==0:
					c.box(x-1,y,6,1,ramp[0])
					c.box(x,posmod(y+1,64),4,1,ramp[4])
		for y in [9,41]:
			c.timber(left+1,y,22,4,ramp)
			for beam in 3:
				var x: int=left+3+beam*7
				c.line(Vector2(x-1,y-1),Vector2(x+4,y+4),STRAW[4])
				c.line(Vector2(x+4,y-1),Vector2(x-1,y+4),STRAW[2])
		for paper: Array in [[5,17],[14,49],[11,27]]:
			c.box(left+paper[0],paper[1],5,10,PAPER[2])
			c.box(left+paper[0],paper[1],4,9,PAPER[3])
			c.box(left+paper[0]+1,paper[1]+1,2,1,RED[2])
			c.box(left+paper[0]+1,paper[1]+3,1,4,RED[2])
			c.box(left+paper[0]+2,paper[1]+5,2,1,RED[2])
		if land==4: for k in 24: c.put(left+3+c.rng.randi()%18,c.rng.randi()%64,FIRE[1+c.rng.randi()%2])
		if land==3: for k in 12: c.box(left+3+c.rng.randi()%16,c.rng.randi()%64,2,1,SNOW[2])

func _barrier_top() -> void:
	for land in 5:
		var middle: int=land*TOP_CELL+16
		var ramp: Array=POSTS[land]
		c.timber(middle-14,12,28,6,ramp)
		for y in 8:
			var half: float=5+y*1.35
			for x in range(int(-half),int(half)+1): c.put(middle+x,4+y,c.tone(TILE,.70-x/half*.22-(.2 if posmod(x+y,4)==0 else 0.0),x,y,.3))
		c.box(middle-15,12,31,1,TILE[0])
		c.box(middle-5,2,11,2,ramp[3])
		if land==3: for x in range(-12,13): c.box(middle+x,4+absi(x)*6/12,1,2+int(c.chance(x+20,1,3)*2),SNOW[3])
		if land==4: for k in 7: c.put(middle-10+k*3,5+c.rng.randi()%6,FIRE[2])

## The way out of a room: two weathered posts, a beam, a rope, a charm that turns in the wind.
func _way_gate() -> void:
	roofed=true
	var foot: int=c.h
	for side in [-1,1]:
		_pillar(33+side*21,foot-2,64,6,5,WOOD,0,.44)
		_block(33+side*21-5,foot-4,10,4,STONE,.44)
		c.stroke(Vector2(33+side*18,foot-52),Vector2(33+side*9,foot-63),1.6,1.4,WOOD[2])
	c.timber(6,foot-68,54,5,WOOD)
	c.timber(3,foot-72,60,3,WOOD.slice(1))
	for x in range(5,62,6): c.box(x,foot-73,4,1,WOOD[5])
	for side in [-1,1]: for q in 4: c.box(33+side*21-3,foot-60+q*2,6,1,STRAW[4-q%2])
	_rope(Vector2(14,foot-61),Vector2(52,foot-61),6,3)
	for x in [22,43]: _streamer(x,foot-56,4)
	c.line(Vector2(33,foot-55),Vector2(33,foot-52),STRAW[3])
	c.poly([Vector2(29,foot-52),Vector2(37,foot-52),Vector2(38,foot-42),Vector2(33,foot-39),Vector2(28,foot-42)],PALE_WOOD[3])
	c.line(Vector2(29,foot-52),Vector2(28,foot-42),PALE_WOOD[5])
	for row: Array in [[31,-50,5],[33,-49,1],[31,-47,5],[32,-45,3]]: c.box(row[0],foot+row[1],row[2],1 if row[2]>1 else 4,RED[1])
	_mossy(.26)

## Walls that break, four kinds side by side; they repeat downwards: stone, bamboo, ice, wood.
func _walls() -> void:
	c.wrap_y=true
	for row in 4:
		for col in 3: _block(col*12-(6 if row%2 else 0)+(0 if col or not row%2 else 0),row*8,12,8,STONE,.44+(c.chance(col,row,5)-.5)*.2)
	for y in 32: for x in range(32,c.w): c.put(x,y,Color(0,0,0,0))
	for k in 6:
		var x: int=32+k*5+k/3
		for y in 32: for q in 5: c.put(x+q,y,c.tone(GREEN_CANE,.70-q*.17+(c.chance(k,y/11,3)-.5)*.2,q,y,.3))
		for y in [5+k*7%11,22+k*5%8]:
			c.box(x,y,5,1,GREEN_CANE[0])
			c.box(x,y+1,4,1,GREEN_CANE[4])
	for y in [8,24]:
		c.box(32,y,32,2,STRAW[3])
		for x in range(33,64,5): c.box(x,y-1,2,4,STRAW[1+x%2*2])
	for y in 32:
		for x in 32:
			var bright: float=.42+(c.noise(x*4,y,16,5,7)-.5)*.7+(.26 if absf(fposmod(x+y*.6,16.0)-4.0)<1.4 else 0.0)
			var colour: Color=c.tone(ICE,bright,x,y,.6)
			colour.a=.92
			c.img.set_pixel(64+x,y,colour)
	for row in 4:
		for y in 8:
			for x in 32: c.put(96+x,row*8+y,c.tone(COAL_WOOD,.62-(.36 if y==7 else 0.0)+(.2 if y==0 else 0.0)+(c.chance(x/9+row*7,y,3)-.5)*.34,x,y,.3))
		for x in [98,125]: c.put(x,row*8+3,IRON[4])
