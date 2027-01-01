extends "res://tools/scenery_tool.gd"
## Paints the things on the road that move by themselves (scripts/world/traps/) into
## res://art/scenery/: the small bell and its gate, what throws the ronin up, the swinging log, the
## dart masks, jets of fire, falling ice, the climbing fire, the drifting lantern and the wisp.
## Strips hold their frames side by side; sheets have one row or column for each of the five lands.
##   godot --headless --path . --script res://tools/generate_trap_art.gd [-- --only=log,jet]
const GREEN_CANE: Array[Color]=[Color("33451f"),Color("506b2a"),Color("76963a"),Color("a0bf58"),Color("cfe08c")]
const WET_WOOD: Array[Color]=[Color("17120e"),Color("2c241b"),Color("463a2b"),Color("63533d"),Color("857255")]
const FROST_WOOD: Array[Color]=[Color("2a2a34"),Color("454450"),Color("66626a"),Color("8c8686"),Color("b6b0aa")]
const COAL_WOOD: Array[Color]=[Color("120a09"),Color("231512"),Color("38221b"),Color("523427"),Color("744c38")]
const ICE: Array[Color]=[Color("4a7ea4"),Color("76abcd"),Color("a4d0e6"),Color("cfeaf6"),Color("ffffff")]
const BEAMS: Array=[GREEN_CANE,RED,WET_WOOD,FROST_WOOD,COAL_WOOD]
const BRASS: Array[Color]=[Color("3a2810"),Color("664818"),Color("946e28"),Color("c09a3e"),Color("e2c468"),Color("fbeeb0")]
## Fire from its red edge to its white heart: flames, marsh fire, frost.
const FIRES: Array=[[Color("a02a10"),Color("e2521a"),Color("ff8a2a"),Color("ffc45a"),Color("fff2c0")],
	[Color("145a78"),Color("1f8ca4"),Color("3fc0c8"),Color("92ecdc"),Color("eafff6")],
	[Color("5a92c4"),Color("86bce0"),Color("b4dcf2"),Color("dcf2fc"),Color("ffffff")]]
const SPRING:=Vector2i(48,28)
const MASK:=Vector2i(22,34)
const JET:=Vector2i(28,64)
const WALL_ROW: int=44

func _init() -> void: pictures={
	"road_bell":[21,24,_road_bell,[]],"bell_beam":[54,12,_bell_beam,["snow","burnt"]],"gate_lintel":[42,14,_gate_lintel,["snow","burnt"]],
	"gate_grid":[15,32,_gate_grid,[]],"gate_shoe":[17,5,_gate_shoe,[]],"trap_beams":[64,30,_trap_beams,[]],
	"spring_0":[SPRING.x*3,SPRING.y,_spring_bamboo,[]],"spring_1":[SPRING.x*3,SPRING.y,_spring_drum,[]],"spring_2":[SPRING.x*3,SPRING.y,_spring_lotus,[]],
	"spring_3":[SPRING.x*3,SPRING.y,_spring_pine,[]],"spring_4":[SPRING.x*3,SPRING.y,_spring_war_drum,[]],
	"log":[72,17,_log,["snow","burnt"]],"masks":[MASK.x*5,MASK.y,_masks,[]],"drift_lamp":[22,30,_drift_lamp,[]],
	"jet":[JET.x*4,JET.y*3,_jet,[]],"jet_mouth":[24,6,_jet_mouth,[]],"drop_ice":[16,26,_drop_ice,[]],"drop_beam":[14,26,_drop_beam,[]],
	"drop_stone":[16,26,_drop_stone,[]],"fire_crest":[64,WALL_ROW*4,_fire_crest,[]],"fire_deep":[64,64,_fire_deep,[]],
	"wisp":[16*4,26,_wisp,[]],"puff":[20*3,20,_puff,[]]}

# --- The bell and its gate -----------------------------------------------------------------------
func _road_bell() -> void:
	for q in 9: c.box(int(10+cos(PI+PI*q/8.0)*2.6),int(3+sin(PI+PI*q/8.0)*2.6),1,1,BRASS[4])
	for y in range(3,24):
		var t: float=(y-3)/21.0
		var half: float=6.4*sqrt(minf(1.0,t*5.0+.3))+t*2.6+(1.0 if y>21 else 0.0)
		for x in range(int(-half),int(ceil(half))):
			var u: float=(x+.5)/half
			var band: bool=y in [8,19]
			c.put(10+x,y,c.tone(BRASS,.74-u*.46-u*u*.12+(.16 if band else 0.0)-(.16 if y in [9,20] else 0.0)+(c.chance(x+12,y,5)-.5)*.10,x,y,.35))
	for q in 4: c.put(6+q*3,6,BRASS[5] if q<2 else BRASS[3])
	# A red charm that says: strike me.
	c.box(7,11,7,7,RED[2])
	c.box(7,11,7,1,RED[4])
	c.box(13,11,1,7,RED[1])
	c.box(9,13,3,1,PAPER[3])
	c.box(10,13,1,4,PAPER[3])

func _bell_beam() -> void:
	_tiles(Vector2(27,8),52,36,7,TILE,1.6)
	c.timber(4,8,46,4,WOOD.slice(1))
	for x in [9,43]: c.box(x,9,2,2,GOLD[2])

func _gate_lintel() -> void:
	_tiles(Vector2(21,6),40,26,6,TILE,1.4)
	c.timber(1,6,40,6,WOOD)
	for x in [5,20,35]:
		c.box(x,8,3,3,IRON[2])
		c.put(x,8,IRON[4])
	c.box(8,12,26,2,WOOD[1])

## Iron bars with wooden rungs; the rows meet when it repeats.
func _gate_grid() -> void:
	for bar in 3:
		var x: int=1+bar*5
		for y in 32:
			c.put(x,y,IRON[4] if y%16<14 else IRON[3])
			c.put(x+1,y,IRON[3])
			c.put(x+2,y,IRON[1])
	for y in [4,20]:
		c.timber(0,y,15,4,WOOD.slice(1))
		for bar in 3: c.put(2+bar*5,y+1,IRON[4])

func _gate_shoe() -> void:
	c.timber(0,0,17,5,WOOD)
	for x in [2,8,14]: c.box(x,1,2,3,IRON[3])
	for x in 17: c.put(x,4,IRON[1] if x%3 else IRON[4])

func _trap_beams() -> void:
	c.wrap_x=true
	for land in 5:
		var ramp: Array=BEAMS[land]
		for y in 6:
			for x in 64:
				var bright: float=.72-y*.11+(c.chance(x/11,land*7+y/2,17)-.5)*.24-(.24 if land==0 and x%16==15 else 0.0)+(.16 if land==0 and x%16==0 else 0.0)
				c.put(x,land*6+y,c.tone(ramp,bright,x,y,.3))
		match land:
			0: for x in [5,38]: c.box(x,1,3,6,STRAW[3])
			1: for x in [0,32]: c.box(x,6,4,6,GOLD[2])
			2: for k in 26: c.put(c.rng.randi()%64,12+c.rng.randi()%4,MOSS[c.rng.randi()%4])
			3: for x in 64: if c.chance(x/3,2,5)>.25: c.put(x,18,SNOW[3])
			4: for k in 14: c.box(c.rng.randi()%64,24+c.rng.randi()%6,1+c.rng.randi()%3,1,FIRE[c.rng.randi()%4])

# --- What throws him up: at rest, half pressed, pressed --------------------------------------------
func _frames(paint: Callable) -> void:
	for k in 3: paint.call(k*SPRING.x,[0,2,5][k])

func _spring_bamboo() -> void: _frames(func(left: int,press: int) -> void:
	var foot: int=c.h
	# Two stakes hold the thick end down; the cane bows, and a mat of straw rides on it.
	for x in [2,7]: c.timber(left+x,foot-8,2,8,WOOD)
	for k in 34:
		var t: float=k/33.0
		var y: float=foot-3-sin(t*PI*.62)*(11.0-press)
		for d in 4: c.put(left+3+k,int(y)+d-1,c.tone(GREEN_CANE,.86-d*.22,k,d,.2))
		if k%9==8:
			c.box(left+3+k,int(y)-1,1,4,GREEN_CANE[0])
			c.box(left+4+k,int(y)-1,1,3,GREEN_CANE[4])
	c.box(left+4,foot-6,3,4,STRAW[3])
	for x in 30:
		for y in 4: c.put(left+12+x,foot-14+press+y,c.tone(STRAW,.86-y*.16-(.3 if x%5==4 else 0.0),x,y,.3))
	for x in [12,41]: c.box(left+x,foot-14+press,1,5,RED[2])
	c.stroke(Vector2(left+38,foot-10+press),Vector2(left+42,foot-1),.8,.6,STRAW[3])
	for k in 3: c.tuft(Vector2(left+6+k*15,foot-1),3,1.6,LEAF))

func _drum_lying(left: int,press: int,body: Array,skin: Array,studs: Color) -> void:
	var foot: int=c.h
	c.timber(left+3,foot-4,42,4,WOOD)
	for x in [5,38]: c.timber(left+x,foot-9,5,6,WOOD.slice(1))
	for y in 9:
		var half: float=17.0+sin((y+.5)/9.0*PI)*2.6
		for x in range(int(-half),int(half)):
			var u: float=x/half
			c.put(left+24+x,foot-13+y,c.tone(body,.62-u*.36-(.16 if posmod(x,7)==0 else 0.0)+(c.chance(x+30,y/4,3)-.5)*.12,x,y,.3))
	for x in range(-15,17,4): for y in [-12,-6]: c.box(left+24+x,foot+y,1,1,studs)
	# The skin gives way in the middle.
	for x in range(-18,18):
		var deep: float=(1.0-pow(x/18.0,2.0))*press*.8
		for y in 3: c.put(left+24+x,int(foot-16+deep)+y,c.tone(skin,.92-absf(x+4)/18.0*.34-y*.2,x,y,.3))
		c.put(left+24+x,int(foot-13+deep*.4),skin[0])

func _spring_drum() -> void: _frames(func(left: int,press: int) -> void:
	_drum_lying(left,press,[Color("3a0f12"),Color("6a1c1a"),Color("962c22"),Color("bc4630"),Color("dc7450")],[Color("8a7450"),Color("c0a878"),Color("e4d0a4"),Color("fbf2d8")],GOLD[3]))

func _spring_war_drum() -> void: _frames(func(left: int,press: int) -> void:
	_drum_lying(left,press,[Color("150f14"),Color("28202a"),Color("3e3440"),Color("564a58"),Color("786a78")],[Color("6a5238"),Color("a0825a"),Color("ccae7e"),Color("ecd8ac")],Color("e2521a"))
	for x in [8,38]: for y in 2: c.put(left+x+y,c.h-5,FIRE[2]))

func _spring_lotus() -> void: _frames(func(left: int,press: int) -> void:
	var foot: int=c.h
	var green: Array=[Color("14382c"),Color("1f5a40"),Color("30805a"),Color("52a870"),Color("8cd090")]
	for k in 3: c.stroke(Vector2(left+24,foot),Vector2(left+24+(k-1)*3,foot-10+press),1.4,1.2,green[1+k%2])
	# The leaf from the side: a wide shallow bowl with a frilled rim, veins running to the stalk.
	for x in range(-22,23):
		var u: float=x/22.0
		var top: float=foot-13-(1.0-press/5.0)*u*u*3.0+press*(1.0-u*u*.4)+sin(x*.9)*.7
		var deep: float=6.0*sqrt(maxf(0.0,1.0-u*u*.96))
		for y in range(int(top),int(top+deep)+1):
			var v: float=(y-top)/maxf(deep,1.0)
			c.put(left+24+x,y,c.tone(green,.86-v*.62-u*.14-(.22 if posmod(x,6)==0 and v>.15 else 0.0),x,y,.35))
		c.put(left+24+x,int(top),green[4] if posmod(x,3) else green[3])
	for bead: Array in [[14,-13],[31,-12],[22,-11]]:
		c.box(left+bead[0],foot+bead[1]+press,2,2,Color("bfeaf0"))
		c.put(left+bead[0],foot+bead[1]+press,Color.WHITE)
	# A bud that is still closed.
	c.stroke(Vector2(left+40,foot),Vector2(left+42,foot-14),.8,.6,green[2])
	c.round_thing(Vector2(left+42,foot-17),2.4,3.4,[Color("8a3a5a"),Color("c4628a"),Color("eaa0b8"),Color("ffdce4")]))

func _spring_pine() -> void: _frames(func(left: int,press: int) -> void:
	var foot: int=c.h
	c.stroke(Vector2(left+4,foot),Vector2(left+13,foot-9+press),2.6,2.0,WOOD[2])
	c.stroke(Vector2(left+13,foot-9+press),Vector2(left+44,foot-10+press),2.0,1.0,WOOD[2])
	c.line(Vector2(left+12,foot-11+press),Vector2(left+42,foot-11+press),WOOD[4])
	for k in 13:
		var x: float=left+10+k*2.7
		for d in 6: c.stroke(Vector2(x,foot-10+press),Vector2(x-3+d*1.3,foot-3+press*.6+c.chance(k,d,4)*2.0),.6,.4,PINE[1+(k+d)%4])
	# Snow lies on it like a bolster.
	for x in range(-16,18):
		var half: float=5.2*sqrt(maxf(0.0,1.0-pow(x/18.0,2.0)))
		for y in range(int(-half),2): c.put(left+27+x,foot-11+press+y,c.tone(SNOW,.96-(y+half)*.09-maxf(0.0,x)*.012,x,y,.4))
	for x in range(-15,17,4): c.box(left+27+x,foot-9+press,1,1+int(c.chance(x+20,2,6)*3),SNOW[2]))

# --- What strikes ----------------------------------------------------------------------------------
## An old trunk bound with iron, a spike at each end.
func _log() -> void:
	var bark: Array=[Color("24170f"),Color("3e291a"),Color("5c4028"),Color("7c5a38"),Color("a07c50")]
	for y in range(2,15):
		var v: float=(y-2)/12.0
		for x in range(8,64):
			c.put(x,y,c.tone(bark,.86-v*.74+(c.noise(x,y*3.0,16,9,7)-.5)*.42-(.2 if c.chance(x/9,y,9)>.86 else 0.0),x,y,.4))
	for x in [15,34,54]:
		for y in range(1,16): for d in 4: c.put(x+d,y,c.tone(IRON,.86-(y-1)/14.0*.7-d*.06,x+d,y,.2))
		c.put(x+1,4,IRON[4])
		c.put(x+1,11,IRON[3])
	# The sawn ends, and a spike in each.
	for side in [-1,1]:
		var x0: int=36+side*28
		for y in range(2,15): for d in 3: c.put(x0+(d if side>0 else -d-1),y,c.tone(PALE_WOOD,.72-absf(y-8)*.06-(.2 if absi(y-8) in [2,4] else 0.0),d,y,.2))
		for d in 5: for y in range(-int((5-d)*.8),int((5-d)*.8)+1): c.put(x0+side*(3+d)-(1 if side<0 else 0),8+y,IRON[4] if y<=0 else IRON[2])

func _masks() -> void:
	var skins: Array=[[Color("2a1c12"),Color("4c3420"),Color("745232"),Color("9c7448"),Color("c8a06a")],[Color("2f2d37"),Color("4a4852"),Color("6c6a74"),Color("908e96"),Color("bcbabc")],
		[Color("1a1f1c"),Color("303a32"),Color("4c5a4a"),Color("6e7e64"),Color("98a688")],[Color("4a7ea4"),Color("76abcd"),Color("a4d0e6"),Color("cfeaf6"),Color("ffffff")],
		[Color("1c0c0c"),Color("3c1614"),Color("6a221a"),Color("983424"),Color("c65a38")]]
	for land in 5: _mask(land*MASK.x,skins[land],land)

## A demon's face, a little turned to the left. Its eyes are holes: the game lights them.
func _mask(left: int,skin: Array,land: int) -> void:
	var bone: Array=[Color("7a6a50"),Color("b4a07a"),Color("e2d2a8"),Color("fbf4dc")]
	# Horns, then the face as a rounded shield.
	for side: Array in [[5,1,1],[16,20,-1]]:
		for k in 10:
			var x: float=lerpf(side[0],side[1],pow(k/9.0,.7))
			var wide: int=maxi(1,int(3.4-k*.32))
			for d in wide: c.put(left+int(x)+d,10-k,bone[clampi(3-d-int(k<2),0,3)])
	for y in range(8,34):
		var t: float=(y-8)/25.0
		var half: float=9.6*sqrt(maxf(0.0,1.0-pow(maxf(0.0,(t-.52)/.52),2.0)))*(1.0-.10*pow(1.0-t,3.0))
		for x in range(int(-half),int(half)+1):
			var u: float=x/10.0
			c.put(left+11+x,y,c.tone(skin,.68-u*.34-maxf(0.0,t-.6)*.5+(c.chance(x+20,y/2,land+3)-.5)*.16,x,y,.3))
	# The brow hangs over the eyes like a roof.
	for x in range(1,21):
		var y: int=12+int(absf(x-10.5)*-.34+3.0)
		c.box(left+x,y-1,1,2,skin[4])
		c.box(left+x,y+1,1,1,skin[0])
	for eye in [4,13]:
		c.box(left+eye,16,5,3,Color("0c070a"))
		c.box(left+eye,19,5,1,skin[1])
	# Nose, cheeks, and a mouth full of teeth with a dark hole.
	c.box(left+9,17,3,5,skin[3])
	c.box(left+8,21,5,2,skin[4])
	c.box(left+8,23,2,1,skin[0])
	c.box(left+11,23,2,1,skin[0])
	c.box(left+4,25,14,6,Color("0c070a"))
	for k in 6: c.box(left+5+k*2,25,1,2 if k in [1,4] else 1,bone[3])
	for x in [5,15]: c.box(left+x,27,2,4,bone[2])
	c.box(left+4,31,14,1,skin[1])
	match land:
		0:
			for k in 7: c.put(left+3+k*2,33-c.rng.randi()%3,MOSS[2])
			c.box(left+2,24,1,4,RED[2])
		1: for k in 18: c.put(left+2+c.rng.randi()%18,9+c.rng.randi()%22,MOSS[1])
		2: for k in 6: c.box(left+2+k*3,30+k%3,1,3,MOSS[k%4])
		3: for x in range(2,20,3): c.box(left+x,31,1,1+c.rng.randi()%3,Color.WHITE)
		4: for x in [2,19]: c.box(left+x,18,1,8,GOLD[2])

func _drift_lamp() -> void:
	var paper: Array=[Color("7a2014"),Color("b83a1e"),Color("ee6a2e"),Color("ffa24e"),Color("ffd488"),Color("fff4cc")]
	c.box(10,0,2,3,DARK)
	for y in range(4,26):
		var half: float=9.6*pow(maxf(0.0,1.0-pow(absf((y-14.5)/11.6),2.6)),.5)
		for x in range(int(-half),int(half)+1):
			var glow: float=1.02-pow(absf(x/10.0),1.6)*.62-absf(y-15.0)/26.0-(.18 if y%4==1 else 0.0)
			c.put(11+x,y,c.tone(paper,glow,x,y,.5))
	# A chrysanthemum as its sign.
	for k in 8: c.stroke(Vector2(11,15),Vector2(11,15)+Vector2.from_angle(k*TAU/8.0)*4.0,.7,.8,Color("8a2416"))
	c.box(10,14,2,2,Color("fff4cc"))
	for y in [2,26]:
		c.box(6,y,10,3,Color("1f1512"))
		c.box(6,y,10,1,Color("4a352a"))

# --- Fire, frost and ice ----------------------------------------------------------------------------
## Four frames of a breath of fire: the pattern climbs a quarter of its length from one to the next,
## so the fourth leads back to the first. One row each for flames, marsh fire and frost.
func _jet() -> void:
	c.wrap_x=false
	for kind in 3:
		for k in 4:
			for y in JET.y:
				var t: float=1.0-(y+.5)/JET.y
				var sway: float=sin(t*7.0+k*TAU/4.0)*1.6*t
				var half: float=12.6*(.62+.38*sin(minf(1.0,t*2.4)*PI*.5))*(1.0-t*t*.62)
				for x in range(-13,14):
					var heat: float=1.08-pow(absf(x-sway)/half,1.7)-t*.46-pow(t,5.0)*.9+(c.noise(x+14,y+k*JET.y/4.0,7,16,kind+5)-.5)*(.5+t*.8)
					if heat<.12: continue
					c.put(k*JET.x+14+x,kind*JET.y+y,c.tone(FIRES[kind],heat*.98,x,y,.35))

func _jet_mouth() -> void:
	c.box(1,2,22,4,IRON[1])
	c.box(1,2,22,1,IRON[3])
	for k in 6: c.box(2+k*4,0,2,5,IRON[3] if k<3 else IRON[2])
	for k in 5: c.box(4+k*4,3,2,2,Color("0a0608"))

func _drop_ice() -> void:
	for y in 26:
		var t: float=y/25.0
		var half: float=7.4*pow(1.0-t,.72)+.4+sin(y*.8)*.5
		for x in range(int(-half),int(ceil(half))): c.put(8+x+int(t*1.4),y,c.tone(ICE,.74-x/half*.44+(c.chance(x/2+9,y/5,3)-.5)*.3,x,y,.4))
	c.line(Vector2(5,2),Vector2(7,18),Color.WHITE)
	for x in 16: for y in 2 if c.chance(x,0,5)>.3 else 1: c.put(x,y,SNOW[3-y])

func _drop_beam() -> void:
	for y in 26: for x in range(2,12): c.put(x,y,c.tone(COAL_WOOD,.66-(x-2)*.06+(c.chance(x,y/7,5)-.5)*.3,x,y,.3))
	for k in 24: c.put(2+c.rng.randi()%10,8+c.rng.randi()%18,FIRE[c.rng.randi()%4])
	for x in range(1,13):
		var high: int=3+int(c.chance(x,3,8)*7)
		for y in high: c.put(x,25-y,FIRES[0][clampi(4-y*5/high,0,4)])

func _drop_stone() -> void:
	c.stone(Vector2(8,12),7.4,12.4,STONE,Color(0,0,0,0),1.2)
	for k in 5: c.box(4+c.rng.randi()%7,4+c.rng.randi()%16,2,1,STONE[1])
	for k in 9: c.put(2+c.rng.randi()%12,1+c.rng.randi()%5,MOSS[c.rng.randi()%4])

## The front of the climbing fire, four frames under each other; each repeats to the side.
func _fire_crest() -> void:
	c.wrap_x=true
	for k in 4:
		for x in 64:
			var tongue: float=10.0+c.noise(x,k*8.0,12,32,3)*20.0+c.noise(x+k*16.0,1,22,4,9)*9.0
			for y in WALL_ROW:
				var up: float=WALL_ROW-y
				var heat: float=1.12-up/tongue*.86+(c.noise(x,y+k*11.0,14,44,6)-.5)*.5
				if up>tongue+3.0 or heat<.14: continue
				c.put(x,k*WALL_ROW+y,c.tone(FIRES[0],minf(heat,.99)*.95,x,y,.4))

func _fire_deep() -> void:
	c.wrap_x=true
	c.wrap_y=true
	for y in 64: for x in 64:
		var heat: float=c.clouds_of(x,y,6,5,4)
		c.put(x,y,c.tone([Color("4a1008"),Color("7a1c0c"),Color("b03410"),Color("e2561a"),Color("ff8a2e")],(heat-.18)*1.35,x,y,.5))

## A will-o'-wisp with a small sad face.
func _wisp() -> void:
	for k in 4:
		var left: int=k*16
		var tip: float=8.0+[0.0,2.0,0.0,-2.0][k]
		for y in 26:
			var t: float=1.0-y/25.0
			var middle: float=lerpf(8.0,tip,t*t)+sin(t*5.0+k*1.57)*1.1*t
			var half: float=6.6*sqrt(maxf(0.0,1.0-pow(absf((t-.30)/.31 if t<.30 else (t-.30)/.72),1.7)))
			for x in range(int(middle-half),int(middle+half)+1):
				var heat: float=1.06-pow(absf(x-middle)/maxf(half,.6),2.0)*.62-maxf(0.0,t-.36)*.7
				c.put(left+x,y,c.tone(FIRES[1],heat*.96,x,y,.4))
		for x in [5,9]: c.box(left+x,16,2,3,Color("0a2a38"))
		c.box(left+7,21,2,1,Color("145a78"))

## Dark smoke out of which somebody steps: thick, torn, nearly gone.
func _puff() -> void:
	for k in 3:
		for y in 20: for x in 20:
			var far: float=Vector2((x-9.5)/9.6,(y-9.5)/9.2).length()
			var thick: float=1.0-far+(c.noise(x+k*7.0,y,5,5,k+2)-.5)*.5-k*.10+.12
			if thick>.10+c.dither(x,y)*(.06+k*.16): c.put(k*20+x,y,c.tone([Color("14101c"),Color("221c2c"),Color("342c40"),Color("4a4058")],thick*.7+.22-(x+y)*.012,x,y,.5))
