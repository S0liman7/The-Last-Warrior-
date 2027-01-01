extends "res://tools/scenery_tool.gd"
## Paints the things the ronin can use into res://art/scenery/: the shrine of the road, notice boards,
## the stones of his master, the doors that lead off the road, the gates of the night parade, the
## mirror and the last stone. Signs, lights and what looks out of the dark are drawn by the game
## (scripts/interactable.gd).
##   godot --headless --path . --script res://tools/generate_place_art.gd [-- --only=shrine,door]
const CANE: Array[Color]=[Color("1c3320"),Color("2f5530"),Color("4a7a3c"),Color("72a24c"),Color("a8cc70")]
const NIGHT_WOOD: Array[Color]=[Color("0f0b10"),Color("1e161a"),Color("33262a"),Color("4e3a38"),Color("70564a")]
const ICE: Array[Color]=[Color("4a7ea4"),Color("76abcd"),Color("a4d0e6"),Color("cfeaf6"),Color("ffffff")]
const BLACK:=Color("07060d")

func _init() -> void: pictures={
	"shrine":[52,54,_shrine,["snow"]],"shrine_lit":[52,54,_shrine_lit,["snow"]],"notice":[44,48,_notice,["snow","burnt"]],
	"stone":[36,46,_stone,["snow"]],"seal_stone":[48,66,_seal_stone,["snow"]],"memorial":[38,32,_memorial,[]],
	"mirror":[64,66,_mirror,[]],"door_dojo":[66,72,_door_dojo,[]],"door_bamboo":[66,92,_door_bamboo,[]],
	"door_mountain":[60,74,_door_mountain,[]],"door_reeds":[64,66,_door_reeds,[]],"door_ice":[60,66,_door_ice,[]],
	"door_store":[56,66,_door_store,[]],"door_trial":[76,86,_door_trial,["snow","burnt"]],"door_night":[78,78,_door_night,["snow"]],
	"night_lamp":[24,30,_night_lamp,[]],"night_lamp_small":[9,12,_night_lamp_small,[]],
	"cave_inside":[130,56,_cave_inside,[]],"cave_crack":[46,38,_cave_crack,[]]}

## A small house for the god of the road, on two steps of stone.
func _shrine_house(lit: bool) -> void:
	roofed=true
	var foot: int=c.h
	_block(4,foot-5,44,5,STONE,.40)
	for q in 5: c.box(4+q*9,foot-5,1,5,STONE[0])
	_block(9,foot-9,34,4)
	c.timber(12,foot-12,28,3,WOOD)
	_boards_up(15,foot-32,22,20)
	c.box(18,foot-29,16,16,Color("150e0a"))
	if lit:
		for y in 15:
			for x in 15:
				var bright: float=1.02-Vector2(x-7,(y-9)*.9).length()/9.5
				c.put(18+x,foot-28+y,c.tone([Color("4a2412"),Color("8c4a1c"),Color("d88a34"),Color("ffc864"),Color("fff0b4")],bright,x,y,.6))
	# The round mirror in which the god lives, a candle on either side.
	c.disc(Vector2(26,foot-21),3.4,GOLD[1])
	c.disc(Vector2(26,foot-21),2.6,Color("c8d8e8") if lit else Color("56606e"))
	c.dot(Vector2(25,foot-22),Color("ffffff") if lit else Color("8a94a2"))
	for x in [20,31]:
		c.box(x,foot-17,1,4,PAPER[3] if lit else PAPER[0])
		if lit: c.box(x,foot-19,1,2,Color("fff6d0"))
	# The doors stand open.
	for side in [0,1]:
		var x: int=14 if side==0 else 34
		c.timber(x,foot-30,4,18,WOOD.slice(1))
		for q in 4: c.box(x+1,foot-28+q*4,2,2,WOOD[1])
	for x in [13,36]: c.timber(x,foot-34,3,23,WOOD)
	_tiles(Vector2(26,foot-35),50,20,11,TILE,3.0)
	for side in [-1,1]: c.stroke(Vector2(26+side*8,foot-46),Vector2(26+side*12,foot-53),1.2,.8,WOOD[4 if side<0 else 2])
	c.box(19,foot-49,14,1,GOLD[2])
	_rope(Vector2(13,foot-32),Vector2(39,foot-32),3,3)
	for x in [17,25,33]: _streamer(x,foot-29+(1 if x==25 else 0),3)
	# What travellers have left: rice cakes, a bottle, an orange, a string of coins.
	for ball: Array in [[42,-10],[45,-10],[43.5,-12]]: c.disc(Vector2(ball[0],foot+ball[1]+4),1.7,PAPER[3])
	c.box(6,foot-10,3,5,Color("7a9ab0"))
	c.box(7,foot-12,1,2,Color("a8c0d0"))
	c.disc(Vector2(11,foot-10),1.7,Color("f08a34"))
	_mossy(.24)

func _boards_up(x: int,y: int,wide: int,high: int) -> void:
	for yy in high: for xx in wide: c.put(x+xx,y+yy,c.tone(WOOD,.50-xx/float(wide)*.2-(.3 if xx%4==3 else 0.0)+(c.chance(xx/4,yy/6,5)-.5)*.2,xx,yy,.3))

func _shrine() -> void: _shrine_house(false)
func _shrine_lit() -> void: _shrine_house(true)

## A notice board: a roof of bark, papers old and new, a brush on a string.
func _notice() -> void:
	roofed=true
	var foot: int=c.h
	for x in [9,32]:
		_pillar(x+2,foot,36,4,3.4,WOOD,0,.4)
		_block(x-1,foot-2,6,2,STONE,.4)
	for y in 18: for x in 32: c.put(6+x,foot-34+y,c.tone(WOOD,.50-x/32.0*.2-(.3 if y%6==5 else 0.0)+(c.chance(x/8,y/6,5)-.5)*.22,x,y,.3))
	c.timber(5,foot-35,34,2,WOOD.slice(1))
	c.timber(5,foot-17,34,2,WOOD)
	# A large sheet with writing, a smaller one half torn off, a red seal.
	for y in 13: for x in 19: if not (x>16 and y>10): c.put(8+x,foot-32+y,c.tone(PAPER,.86-x*.02-y*.016,x,y,.3))
	for row in 4: c.box(10,foot-30+row*3,[14,11,13,7][row],1,Color("3a2a22"))
	c.box(22,foot-22,3,3,RED[2])
	for y in 9: for x in 8: if x+y<14-int(c.chance(x,1,4)*3): c.put(29+x,foot-31+y,c.tone(PAPER,.62-x*.03,x,y,.3))
	for row in 2: c.box(30,foot-29+row*3,5-row*2,1,Color("5a4a3e"))
	for nail: Vector2i in [Vector2i(8,-32),Vector2i(26,-32),Vector2i(32,-31)]: c.put(nail.x,foot+nail.y,IRON[4])
	c.line(Vector2(37,foot-30),Vector2(38,foot-24),STRAW[3])
	c.line(Vector2(38,foot-24),Vector2(38,foot-20),PALE_WOOD[4])
	_tiles(Vector2(22,foot-36),44,30,7,[Color("241c18"),Color("3a2e26"),Color("544234"),Color("705a46"),Color("907658")],1.0)
	for k in 3: c.tuft(Vector2(8+k*13,foot-1),3,2,LEAF if look!="snow" else SNOW)
	_mossy(.20)

## A standing stone with a smooth face, on which the sign of a lesson burns.
func _standing_stone(middle: float,foot: int,half: float,high: int,seed_at: int) -> void:
	for y in high:
		var t: float=float(y)/high
		var reach: float=half*(1.0-.10*t)*(sqrt(maxf(0.0,1.0-pow(maxf(0.0,(t-.80)/.24),2.0))) if t>.80 else 1.0)+(c.chance(y/4,seed_at,2)-.5)*2.2
		for x in range(int(-reach),int(ceil(reach))):
			var u: float=x/reach
			var facet: float=c.chance(int((x+60)/5.0+sin(y*.2)),int(y/8.0),seed_at)
			var bright: float=.60-u*.36+(facet-.5)*.30+(c.chance(x+60,y,seed_at+3)-.5)*.10-(.2 if t<.05 else 0.0)
			if u<-.82: bright+=.14
			if u>.86: bright-=.18
			c.put(int(middle)+x,foot-1-y,c.tone(STONE,bright,x,y,.3))

func _stone() -> void:
	var foot: int=c.h
	for k in 5: c.stone(Vector2(6+k*6,foot-2),4.6,3.0,STONE)
	_standing_stone(18,foot-2,10.4,41,31)
	# The face, sunk into the rock.
	for y in 15: for x in 14: c.put(11+x,foot-25+y,c.tone([Color("1c1b24"),Color("2a2934"),Color("3a3944")],.3+y/30.0+x/40.0,x,y,.5))
	c.box(11,foot-25,14,1,STONE[0])
	c.box(11,foot-11,14,1,STONE[4])
	c.box(24,foot-25,1,15,STONE[3])
	_rope(Vector2(8,foot-32),Vector2(28,foot-32),2,3)
	for x in [11,17,23]: _streamer(x,foot-28 if x==17 else foot-29,3)
	_mossy(.40)
	for k in 4: c.tuft(Vector2(5+k*9,foot-1),3.4,2.0,LEAF if look!="snow" else SNOW)

func _seal_stone() -> void:
	var foot: int=c.h
	_block(4,foot-5,40,5,STONE,.38)
	_block(8,foot-8,32,3)
	_standing_stone(24,foot-8,13.6,56,77)
	for y in 27:
		for x in 20:
			if Vector2((x-9.5)/10.0,(y-13.0)/14.0).length()>1.06: continue
			c.put(14+x,foot-53+y,c.tone([Color("17161f"),Color("23222d"),Color("32313d")],.3+y/50.0+x/50.0,x,y,.5))
	_rope(Vector2(10,foot-24),Vector2(38,foot-24),3,4)
	for x in [14,22,31]: _streamer(x,foot-20,3)
	for k in 9: c.put(10+k*3+k%2,foot-9,GOLD[2+k%2])
	_mossy(.30)

## The last stone of the road, under the cherry tree.
func _memorial() -> void:
	var foot: int=c.h
	_block(3,foot-5,32,5,STONE,.44)
	_block(6,foot-8,26,3,STONE,.56)
	_standing_stone(19,foot-8,9.6,22,55)
	for row: Array in [[16,-27,7],[19,-28,1],[15,-23,9],[17,-20,5],[19,-22,1],[16,-17,7]]: c.box(row[0],foot+row[1],row[2],1 if row[2]>1 else 6,STONE[1])
	# Incense, and flowers in a cut of bamboo.
	c.box(10,foot-11,6,3,GOLD[1])
	for q in 3: c.box(11+q*2,foot-15-q%2,1,4,RED[2])
	c.box(29,foot-13,3,5,CANE[3])
	for flower: Array in [[27,-17],[30,-19],[33,-17],[31,-15]]:
		c.line(Vector2(30,foot-13),Vector2(flower[0],foot+flower[1]),LEAF[2])
		c.box(flower[0]-1,foot+flower[1]-1,2,2,Color("f6e6f0"))
	for k in 34: c.box(int(c.rng.randf_range(1,36)),foot-1-int(c.rng.randf()*3),2,1,Color("f2b9cb"))
	_mossy(.16)

## The black mirror: bronze on a lacquered stand. What it shows is drawn by the game.
func _mirror() -> void:
	var foot: int=c.h
	var bronze: Array=[Color("1e180e"),Color("3e3220"),Color("665430"),Color("947a42"),Color("c4a55c"),Color("eed48c")]
	for side in [-1,1]:
		c.poly([Vector2(32+side*18,foot),Vector2(32+side*10,foot),Vector2(32+side*20,foot-37),Vector2(32+side*24,foot-37)],TILE[1])
		c.line(Vector2(32+side*18-(1 if side<0 else 0),foot-1),Vector2(32+side*24-(1 if side<0 else 0),foot-37),TILE[4] if side<0 else TILE[2])
		c.disc(Vector2(32+side*22.5,foot-38),2.6,GOLD[2])
		c.disc(Vector2(32+side*22.5-.6,foot-38.6),1.2,GOLD[4])
	c.timber(12,foot-5,40,3,[Color("150b0c"),Color("2a1416"),Color("451c1e"),Color("6a2a2a"),Color("964440")])
	_block(9,foot-3,46,3,STONE,.4)
	for y in range(-28,29):
		for x in range(-28,29):
			var far: float=Vector2(x+.5,y+.5).length()
			if far>26.4 or far<19.6: continue
			var angle: float=atan2(y,x)
			var bright: float=.54-(x*.5+y*.7)/26.0*.36+sin(angle*24.0)*.10*(1.0 if far>21.5 and far<24.6 else 0.0)
			if far>25.4 or far<20.4: bright-=.26
			if far>24.6 and far<=25.4: bright+=.12
			c.put(32+x,foot-34+y,c.tone(bronze,bright,x,y,.3))

# --- Doors off the road ------------------------------------------------------------------------------------------

func _door_dojo() -> void:
	var foot: int=c.h
	_block(4,foot-3,58,3,STONE,.5)
	c.box(15,foot-48,36,45,WOOD[0])
	_paper(16,foot-47,17,36,1.0)
	_paper(34,foot-47,17,36,1.0)
	for x in [16,34]: for y in 8: for xx in 17: c.put(x+xx,foot-11+y,c.tone(WOOD,.5-(.3 if y in [0,7] or xx in [0,16] else 0.0),xx,y,.3))
	c.box(31,foot-28,2,4,DARK)
	c.box(35,foot-28,2,4,DARK)
	for x in [9,51]: _pillar(x+3,foot-3,50,7,6.4,WOOD,0,.4)
	c.timber(5,foot-53,56,4,WOOD)
	# The name board, gold on black.
	c.box(22,foot-65,23,10,DARK)
	c.box(22,foot-65,23,1,GOLD[2])
	c.box(22,foot-56,23,1,GOLD[1])
	for row: Array in [[25,-63,6],[27,-62,1],[25,-59,6],[35,-63,1],[33,-61,7],[34,-58,5]]: c.box(row[0],foot+row[1],row[2],1 if row[2]>1 else 5,GOLD[3])
	_tiles(Vector2(33,foot-54),66,36,9,TILE,3.0)
	c.box(22,foot-63,23,8,DARK)
	for row: Array in [[25,-61,6],[27,-62,1],[25,-58,6],[35,-62,1],[33,-60,7],[34,-57,5]]: c.box(row[0],foot+row[1],row[2],1 if row[2]>1 else 5,GOLD[3])
	for side in [-1,1]: c.lantern(Vector2(33+side*28,foot-41),5,Color("ff9a4a"))

## A dark gap between the stalks, with a rope across it and a paper charm.
func _door_bamboo() -> void:
	var foot: int=c.h
	for y in 60:
		var half: float=15.0*sqrt(maxf(0.0,1.0-pow(maxf(0.0,(y-34.0)/27.0),2.0)))+sin(y*.5)*.8
		for x in range(int(-half),int(half)+1):
			var deep: float=absf(x/maxf(half,1.0))
			c.put(33+x,foot-1-y,c.tone([Color("050a08"),Color("0b1611"),Color("14271c"),Color("1f3a28")],deep*deep*.9+(c.chance(x+30,y/9,5)-.5)*.2,x,y,.6))
	for k in 5: c.bamboo(23+k*5,foot-46+k%2*5,foot,1,[Color("0f1f16"),Color("1a3424"),Color("284a30")],[])
	for side in [-1,1]:
		for k in 3:
			var x: float=33+side*(17+k*6)-2
			var top: int=foot-91+k*9+(4 if side>0 else 0)
			for y in range(top,foot): for q in 4: c.put(int(x)+q,y,c.tone(CANE,.86-q*.22-k*.10+(c.chance(q,y/7,k)-.5)*.14,q,y,.3))
			for y in range(top+7,foot,17):
				c.box(int(x)-1,y,6,1,CANE[0])
				c.box(int(x),y+1,4,1,CANE[4])
				if y<foot-34: c.spray(Vector2(x+(4 if side>0 else 0),y),side,6,10,CANE)
	_rope(Vector2(15,foot-51),Vector2(51,foot-51),4,3)
	for x in [21,43]: _streamer(x,foot-46,4)
	c.box(30,foot-46,6,10,PAPER[2])
	c.box(30,foot-46,5,9,PAPER[3])
	for q in 3: c.box(31,foot-44+q*2,3,1,RED[2])
	c.box(32,foot-45,1,7,RED[2])
	for k in 9: c.tuft(Vector2(4+k*7,foot-1),4,2.6,LEAF)

func _door_mountain() -> void:
	var foot: int=c.h
	# Steps that climb away into the mist between two old cedars.
	for k in 11:
		var half: int=19-k
		var y: int=foot-4-k*4
		_block(30-half,y,half*2,4,STONE,.62-k*.035)
		for q in 3: if c.chance(k,q,5)>.5: c.put(30-half+int(c.chance(k,q,7)*half*2),y,MOSS[2])
	for y in range(foot-50,foot-22): for x in range(12,49): if c.img.get_pixel(x,y).a>0 and (y-foot+50)/26.0<c.dither(x,y)*.9: c.put(x,y,Color("8d8aa0"))
	for side in [-1,1]:
		_pillar(30+side*18,foot-2,56,5,4,RED,-side,.14)
		_pillar(30+side*18,foot,6,6,5.6,TILE)
	c.timber(6,foot-50,48,3,RED)
	for x in range(1,59):
		var bend: int=int(pow(absf(x-30)/29.0,2.6)*3)
		for y in 3: c.put(x,foot-61-bend+y,c.tone(RED,.8-y*.2,x,y,.3))
		for y in 3: c.put(x,foot-64-bend+y,c.tone(TILE,.86-y*.22,x,y,.3))
	c.box(27,foot-58,7,9,PALE_WOOD[3])
	for row: Array in [[29,-56,3],[30,-57,1],[28,-53,5]]: c.box(row[0],foot+row[1],row[2],1 if row[2]>1 else 6,DARK)
	_rope(Vector2(14,foot-47),Vector2(46,foot-47),4,2)
	for x in [20,38]: _streamer(x,foot-43,3)
	_mossy(.28)

func _door_reeds() -> void:
	var foot: int=c.h
	var reed: Array=[Color("1c2a1c"),Color("2e4227"),Color("475e33"),Color("687f42"),Color("93a45c")]
	for y in 40:
		var half: float=17-y*.18
		for x in range(int(-half),int(half)+1): if c.chance(x+20,y/3,5)>.12: c.put(30+x,foot-4-y,c.tone([Color("060b0d"),Color("0c1518"),Color("162428")],.2+absf(x/half)*.6+y/90.0,x,y,.6))
	# Boards that lead into the reeds.
	for k in 6:
		var half: int=18-k*2
		for x in range(-half,half): for y in 2: c.put(30+x,foot-3-k*3+y,c.tone(WOOD,.72-y*.3-k*.05+(c.chance((x+20)/5,k,3)-.5)*.3,x,y,.3))
	for k in 60:
		var side: float=-1.0 if k%2 else 1.0
		var x: float=30+side*c.rng.randf_range(15,29)
		var high: float=c.rng.randf_range(24,54)
		var lean: float=side*c.rng.randf_range(-2,7)
		var shade: int=c.rng.randi()%5
		for q in int(high): c.dot(Vector2(x+lean*pow(q/high,2.0),foot-q),reed[shade])
		if k%5==0: c.stroke(Vector2(x+lean,foot-high),Vector2(x+lean*.9,foot-high+7),1.5,1.4,Color("6a4326"))
	_pillar(50,foot,58,4,3.4,WOOD,0,.4)
	c.timber(42,foot-57,12,2,WOOD)
	c.line(Vector2(44,foot-55),Vector2(44,foot-52),DARK)
	c.lantern(Vector2(44,foot-46),5,Color("ff9a4a"))
	for k in 9: c.tuft(Vector2(3+k*7,foot-1),4,2.4,reed)

func _door_ice() -> void:
	var foot: int=c.h
	for y in 64:
		for x in range(-29,30):
			var outer: float=pow(absf(x/28.0),2.4)+pow(y/63.0,2.6)+(c.chance((x+40)/4,y/5,9)-.5)*.10
			if outer>1.0: continue
			var inner: float=pow(absf(x/19.0),2.4)+pow(y/51.0,2.6)+(c.chance((x+40)/3,y/4,19)-.5)*.10
			if inner<1.0: c.put(30+x,foot-1-y,c.tone([Color("05080f"),Color("0b1422"),Color("152740"),Color("264468")],pow(inner,2.4)*.95,x,y,.7))
			else: c.put(30+x,foot-1-y,c.tone(ICE,.66-x/28.0*.3-(.24 if inner<1.14 else 0.0)+(c.chance((x+40)/4,y/7,29)-.5)*.34,x,y,.4))
	for k in 9:
		var x: float=30+(k-4)*4.1
		var top: float=foot-51.0*pow(maxf(0.0,1.0-pow(absf((x-30)/19.0),2.4)),1.0/2.6)
		var long: float=c.rng.randf_range(5,15)
		c.poly([Vector2(x-1.6,top-1),Vector2(x+1.6,top-1),Vector2(x,top+long)],ICE[2])
		c.line(Vector2(x-1,top-1),Vector2(x,top+long-1),ICE[4])
	for k in 3:
		var x: float=[15,43,38][k]
		c.poly([Vector2(x-3,foot),Vector2(x,foot-[13,17,9][k]),Vector2(x+3,foot)],ICE[1])
		c.poly([Vector2(x-2.6,foot),Vector2(x,foot-[13,17,9][k]),Vector2(x-.4,foot)],ICE[3])
	for k in 14: c.tuft(Vector2(c.rng.randf_range(3,57),foot-1),c.rng.randf_range(3,6),2.4,SNOW)
	_snowed()

func _door_store() -> void:
	var foot: int=c.h
	var coal: Array=[Color("120a09"),Color("231512"),Color("38221b"),Color("523427"),Color("744c38")]
	c.box(6,foot-58,44,58,Color("0d0706"))
	for side in [0,1]:
		var x: int=9 if side==0 else 29
		for y in 53: for xx in 18: c.put(x+xx,foot-53+y,c.tone(coal,.56-xx/18.0*.16-(.3 if xx%6==5 else 0.0)+(c.chance(xx/6+side*4,y/9,5)-.5)*.24,xx,y,.3))
		for y in [6,26,45]:
			c.box(x,foot-53+y,18,3,IRON[2])
			c.box(x,foot-53+y,18,1,IRON[3])
			for q in 4: c.put(x+2+q*5,foot-52+y,IRON[4])
		c.disc(Vector2(x+(14 if side==0 else 4),foot-30),2.4,IRON[3])
		c.disc(Vector2(x+(14 if side==0 else 4),foot-30),1.2,DARK)
	for x in [3,48]: c.timber(x,foot-58,6,58,coal)
	c.timber(1,foot-63,54,6,coal)
	for k in 30: c.put(int(c.rng.randf_range(3,53)),foot-int(c.rng.randf_range(40,63)),FIRE[1+c.rng.randi()%2])
	c.box(26,foot-64,5,8,PAPER[1])
	c.box(27,foot-62,3,1,RED[1])
	c.box(28,foot-61,1,4,RED[1])

## The gate to a trial of the master: black posts, a rope, an empty board for the sign.
func _door_trial() -> void:
	roofed=true
	var foot: int=c.h
	var black: Array=[Color("100d16"),Color("1f1a29"),Color("332c42"),Color("4c435e"),Color("6c617e")]
	for y in 50: for x in 34: c.put(21+x,foot-1-y,c.tone([Color("06070d"),Color("0c0e18"),Color("151929")],absf(x-17)/17.0*.8+(c.chance(x/3,y/8,5)-.5)*.2,x,y,.6))
	for side in [-1,1]:
		_pillar(38+side*19,foot-3,58,7,6,black,0,.4)
		_block(38+side*19-6,foot-5,12,5,STONE,.38)
		c.box(38+side*19-4,foot-16,8,2,GOLD[1])
	for x in range(3,74):
		var bend: int=int(pow(absf(x-38)/35.0,2.4)*4)
		for y in 5: c.put(x,foot-64-bend+y,c.tone(black,.92-y*.2+(c.chance(x/9,1,3)-.5)*.16,x,y,.3))
	c.timber(12,foot-54,52,3,black)
	_rope(Vector2(21,foot-50),Vector2(55,foot-50),5,4)
	for x in [25,34,43,50]: _streamer(x,foot-45+(0 if x in [25,50] else 2),4)
	# The board: the game writes the sign on it.
	c.timber(28,foot-85,21,21,black)
	for y in 17: for x in 17: c.put(30+x,foot-83+y,c.tone(PAPER,.80-x*.016-y*.014,x,y,.4))

## Two crooked posts and a beam, tied with old rope: a gate nobody has built. It stands open.
func _door_night() -> void:
	roofed=true
	var foot: int=c.h
	for y in 56:
		var half: float=lerpf(16,19,sin(minf(1.0,y/34.0)*PI*.5)) if y<36 else lerpf(19,12,(y-36)/20.0)
		for x in range(int(-half),int(half)+1): c.put(39+x,foot-1-y,c.tone([Color("050409"),Color("0a0812"),Color("130f20"),Color("1e1830")],pow(absf(x/half),2.0)*.9+(c.chance(x+30,y/5,5)-.5)*.16,x,y,.7))
	for side in [-1,1]:
		var steps: int=66
		for y in steps:
			var t: float=float(y)/steps
			var middle: float=39+side*(20.5+t*2.0)+sin(t*7.0+side)*1.3
			var half: float=lerpf(4.0,3.0,t)
			for x in range(int(-half),int(ceil(half))): c.put(int(middle)+x,foot-1-y,c.tone(NIGHT_WOOD,.66-x/half*.40+(c.chance((x+9)/2,y/7,side+5)-.5)*.40,x,y,.3))
		for q in 3: c.line(Vector2(39+side*19,foot-2),Vector2(39+side*(14+q*6),foot),NIGHT_WOOD[2])
	for x in range(3,76):
		var y0: float=foot-66-(x-39)*.05+sin(x*.16)*1.2
		for y in 5: c.put(x,int(y0)+y,c.tone(NIGHT_WOOD,.90-y*.20+(c.chance(x/10,y/2,7)-.5)*.3,x,y,.3))
	for side in [-1,1]: for q in 5: c.box(39+side*22-4,foot-62+q*2,9,1,STRAW[3 if q%2 else 1])
	_rope(Vector2(18,foot-57),Vector2(61,foot-58),7,4)
	for x in [24,33,45,54]: _streamer(x,foot-51-(2 if x in [24,54] else 0),4)
	# Nails, and strips of paper pasted over each other.
	for k in 5:
		var x: int=39+(-23 if k%2 else 19)+c.rng.randi()%3
		var y: int=foot-16-k*8
		c.box(x,y,3,6,PAPER[1])
		c.box(x,y+1,3,1,RED[1])
	for k in 5: c.stone(Vector2(9+k*15,foot-1),4,2.2,[Color("17141c"),Color("28242f"),Color("3c3744"),Color("544e5c")])

## The great lantern of a night gate, white: the game gives it the light of the yokai behind it.
func _night_lamp() -> void:
	_white_lamp(12,3,26,10.4)

func _night_lamp_small() -> void:
	_white_lamp(4,1,11,3.9)

func _white_lamp(middle: int,top: int,foot: int,wide: float) -> void:
	c.box(middle-(1 if wide>6 else 0),0,2 if wide>6 else 1,top+1,DARK)
	for y in range(top,foot):
		var t: float=(y+.5-(top+foot)*.5)/((foot-top)*.5)
		var half: float=wide*sqrt(maxf(0.0,1.0-pow(absf(t)*.93,2.6)))
		for x in range(int(-half),int(half)+1):
			var bright: float=1.0-pow(absf(x/(wide+.6)),1.6)*.46-absf(t)*.30-(.13 if y%4==0 else 0.0)+(c.chance(x+20,y,5)-.5)*.05
			var g: float=clampf(int(bright*7.0+c.dither(x,y)*.6)/7.0,.3,1.0)
			c.put(middle+x,y,Color(g,g,g))
	var cap: int=int(wide*.95)
	for y in [top-1,foot-1]:
		c.box(middle-cap/2,y,cap+1,3 if wide>6 else 1,DARK)
		if wide>6: c.box(middle-cap/2,y,cap+1,1,Color("4a3a30"))
	if wide>6: c.box(middle-1,foot+2,2,2,RED[2])

## Behind the waterfall: wet rock, teeth of stone above and below, and what pilgrims have left here. It
## can be laid end to end.
func _cave_inside() -> void:
	c.wrap_x=true
	var rock: Array=[Color("100d18"),Color("1a1626"),Color("272136"),Color("372f49"),Color("4b4160")]
	c.cells(10,5,31,.8,func(x: int,y: int,cell: int,edge: float,place: Vector2) -> void:
		var bright: float=.40+(c.chance(cell,3,1)-.5)*.30-(place.x*.5+place.y)*.012-(c.h-y)*.0015+(c.clouds_of(x,y,12,6,9)-.5)*.24
		if edge<1.6: bright-=.30
		c.put(x,y,c.tone(rock,bright,x,y,.6)))
	# Old prayers, cut into the wall: three columns of signs and a round one.
	for column in 3:
		for q in 7:
			var at:=Vector2i(20+column*8,18+q*4)
			c.box(at.x,at.y,4,1,rock[0])
			c.box(at.x+(q*3+column)%3,at.y-1,1,3,rock[0])
			c.put(at.x+4,at.y+1,rock[4])
	for q in 30: c.dot(Vector2(82,27)+Vector2.from_angle(q*TAU/30)*8,rock[0])
	for q in 30: c.dot(Vector2(82.8,27.8)+Vector2.from_angle(q*TAU/30)*8,rock[4] if q<12 else rock[1])
	for q in 8: c.line(Vector2(82,27),Vector2(82,27)+Vector2.from_angle(q*TAU/8)*6,rock[0])
	# Teeth of stone hang from the roof. They are wet, and every one ends in a drop.
	for k in 13:
		var x: float=k*10.0+c.rng.randf_range(-3,3)
		var long: int=int(c.rng.randf_range(6,20))
		var wide: float=c.rng.randf_range(3.0,5.6)
		for y in long:
			var half: float=wide*pow(1.0-float(y)/long,.8)
			for q in range(int(-half),int(half)+1): c.put(int(x)+q,y,c.tone(rock,.86-(q+half)/(half*2.0+1.0)*.7-y*.006,int(x)+q,y,.4))
			c.put(int(x-half)-1,y,Color("0a0810"))
			c.put(int(x+half)+1,y,Color("0a0810"))
		c.put(int(x),long,Color("9ec4d8"))
		if k%3==0: c.put(int(x),long+1,Color("dff2fb"))
	# The floor: smaller teeth, pebbles and a long thin puddle.
	for k in 11:
		var x: float=k*12.0+c.rng.randf_range(-4,4)
		var long: int=int(c.rng.randf_range(3,9))
		for y in long:
			var half: float=3.4*pow(1.0-float(y)/long,.9)
			for q in range(int(-half),int(half)+1): c.put(int(x)+q,c.h-3-y,c.tone(rock,.92-(q+half)/(half*2.0+1.0)*.7,int(x)+q,y,.4))
	for k in 26: c.stone(Vector2(c.rng.randf()*c.w,c.h-3+c.rng.randf_range(-1,1)),c.rng.randf_range(1.5,3.4),c.rng.randf_range(1.0,1.8),rock.slice(1))
	c.box(0,c.h-2,c.w,2,rock[1])
	for k in c.w: if k%3: c.put(k,c.h-2,rock[3] if c.chance(k/5,1,4)>.3 else rock[2])
	for k in 34: c.put(40+k,c.h-2,Color("6f95aa") if k%5 else Color("cfe9f5"))
	# Candles that burnt down long ago, and coins.
	for at: Array in [[8,5],[12,3],[100,6],[105,4],[110,3]]:
		c.box(at[0],c.h-3-at[1],2,at[1],Color("b8a890"))
		c.put(at[0]+1,c.h-3-at[1]/2,Color("8a7c6a"))
		c.put(at[0],c.h-4-at[1],Color("2a1c14"))
	for x in [17,20,96,116]: c.box(x,c.h-3,2,1,Color("b08a3c"))
	# Glowing moss in the deepest corners.
	for k in 22: c.put(int(60+sin(k*2.1)*14+c.rng.randf_range(-3,3)),int(c.h-6-absf(cos(k*1.7))*9),Color("5fae8c") if k%3 else Color("a8ecc8"))

## The crack in a rock face that is no rock face: broken lines that run out from one place, and chips.
func _cave_crack() -> void:
	var dark:=Color(.05,.04,.08)
	var light:=Color(.66,.64,.74,.7)
	var heart:=Vector2(23,18)
	var arms: Array=[[Vector2(5,-3),Vector2(8,-9),Vector2(14,-11),Vector2(19,-16)],[Vector2(6,2),Vector2(12,1),Vector2(16,5),Vector2(21,4)],[Vector2(2,6),Vector2(5,10),Vector2(4,15),Vector2(7,18)],
		[Vector2(-4,4),Vector2(-6,9),Vector2(-12,12),Vector2(-13,16)],[Vector2(-6,0),Vector2(-11,-3),Vector2(-17,-1),Vector2(-21,-4)],[Vector2(-2,-5),Vector2(-6,-9),Vector2(-5,-14),Vector2(-9,-17)]]
	for arm: Array in arms:
		var at: Vector2=heart
		for k in arm.size():
			c.stroke(at,heart+arm[k],1.3-k*.25,1.1-k*.25,dark)
			at=heart+arm[k]
		# A short side branch, and light on the lower edge of the stone.
		c.stroke(heart+arm[1],heart+arm[1]+Vector2(arm[1].y,-arm[1].x).normalized()*5,.8,.5,dark)
		c.line(heart+arm[0]+Vector2(1,2),heart+arm[1]+Vector2(1,2),light)
		c.line(heart+arm[2]+Vector2(0,1),heart+arm[3]+Vector2(0,1),light)
	for chip: Array in [[0,0,2.5],[4,2,1.5],[-4,1,1.4]]: c.disc(heart+Vector2(chip[0],chip[1]),chip[2],dark)
	c.line(heart+Vector2(-1,3),heart+Vector2(3,2),light)
