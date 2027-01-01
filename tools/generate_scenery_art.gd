extends "res://tools/scenery_tool.gd"
## Paints what stands beside the road into res://art/scenery/: gates, lanterns, houses, trees, carts,
## signs, shrines (every picture is drawn by this script; one dot is two pixels on the screen). The
## foot of a piece is the lowest row of its picture, its place in the room the middle of that row.
## Some pieces are painted once more for a land: "_snow" with snow on everything that can carry it,
## "_burnt" charred, with embers along the edges. What moves (cloth, bells, flames) has its own
## picture; scripts/world/scenery_art.gd lays them, bends them and lights them.
## Run it, then import:
##   godot --headless --path . --script res://tools/generate_scenery_art.gd [-- --only=torii,bell]
func _init() -> void: pictures={
	"torii":[78,74,_torii,["snow","burnt"]],"stone_lantern":[26,42,_stone_lantern,["snow"]],
	"jizo":[20,30,_jizo,["snow"]],"jizo_plain":[20,30,_jizo_plain,["snow"]],"fox":[30,42,_fox,["snow"]],"moon_shrine":[72,56,_moon_shrine,["snow"]],
	"graves":[70,40,_graves,["snow","burnt"]],"graves_b":[70,40,_graves,["snow","burnt"]],
	"buddha":[126,122,_buddha,[]],"cart":[66,34,_cart,[]],"weapon_rack":[60,56,_weapon_rack,["burnt"]]}
# --- Holy places ------------------------------------------------------------------------------------------

func _torii() -> void:
	var foot: int=c.h
	for side in [-1,1]:
		var x: float=39+side*21.5
		_pillar(x,foot-4,62,6,5,RED,-side*1.6,.14)
		# The black foot, on a stone.
		_pillar(x,foot-3,8,7,6.6,TILE,0,.1)
		_block(int(x)-5,foot-4,10,4)
		# Bands where the wood is tied.
		c.box(int(x-side*.4)-4,foot-14,7,1,GOLD[2])
	# The lower beam goes through both pillars, held by wedges.
	c.timber(9,foot-55,60,4,RED)
	for side in [-1,1]: c.box(39+side*25-(1 if side>0 else 1),foot-57,2,2,TILE[2])
	# The name board.
	c.timber(35,foot-63,9,10,PALE_WOOD.slice(0,5))
	c.box(36,foot-62,7,8,PALE_WOOD[4])
	for row: Array in [[38,-61,3],[39,-60,1],[37,-58,5],[39,-57,1],[38,-56,3]]: c.box(row[0],foot+row[1],row[2],1,DARK)
	# The upper beams: red below, black above, bent like a ship.
	for x in range(3,76):
		var u: float=(x-39)/36.0
		var bend: int=int(pow(absf(u),2.6)*3.2)
		for y in 4: c.put(x,foot-67-bend+y,c.tone(RED,.82-y*.18+(c.chance(x/9,y,3)-.5)*.16,x,y,.3))
		for y in 4: if absf(u)<1.0: c.put(x,foot-71-bend+y,c.tone(TILE,.86-y*.22,x,y,.3))
	for side in [-1,1]:
		for k in 3: c.put(39+side*(37+k/2),foot-73-k/2,TILE[3])
	# Old paint: it has peeled near the ground.
	for k in 26:
		var x: int=39+(-22 if k%2 else 21)+int(c.rng.randf_range(-3,3))
		var y: int=foot-12-int(pow(c.rng.randf(),2.0)*30)
		if _filled(x,y): c.box(x,y,1,1+k%2,WOOD[3])
	_rope(Vector2(19,foot-51),Vector2(59,foot-51),5,3)
	for x in [26,37,48]: _streamer(x,foot-46+(0 if x==37 else -1),4)
	_mossy(.24)

func _stone_lantern() -> void:
	var foot: int=c.h
	_block(4,foot-4,18,4,STONE,.42)
	_block(7,foot-7,12,3)
	_pillar(13,foot-7,13,6,5.4,STONE,0,.3)
	c.box(9,foot-15,8,1,STONE[1])
	_block(6,foot-23,14,3,STONE,.56)
	# The house of the light, with its window.
	_block(7,foot-31,12,8)
	c.box(10,foot-30,6,6,Color("2a1c14"))
	c.box(11,foot-29,4,4,Color("ffd88e"))
	c.box(12,foot-28,2,2,Color("fff6d8"))
	c.box(12,foot-30,1,6,STONE[1])
	# Its roof: curled corners, a jewel on top.
	for y in 7:
		var half: float=3.0+pow(y/6.0,1.5)*8.5
		for x in range(int(-half),int(half)+1): c.put(13+x,foot-38+y,c.tone(STONE,.62-x/half*.26-y*.03+(c.chance(x+30,y,5)-.5)*.16,x,y,.3))
	for side in [-1,1]:
		c.put(13+side*12,foot-33,STONE[4] if side<0 else STONE[2])
		c.put(13+side*11,foot-32,STONE[2])
	c.box(3,foot-31,21,1,STONE[0])
	c.round_thing(Vector2(13,foot-40),2.2,2.4,STONE)
	_mossy(.34)

## The one beside the road wears his bib; the hidden ones get theirs when the ronin greets them.
func _jizo() -> void: _jizo_of(true)
func _jizo_plain() -> void: _jizo_of(false)
func _jizo_of(dressed: bool) -> void:
	var foot: int=c.h
	_block(2,foot-4,16,4,STONE,.42)
	for q in 5: c.round_thing(Vector2(4+q*3,foot-4),2,1.4,STONE)
	# A robe of stone, two hands, a round, patient head.
	c.poly([Vector2(5,foot-4),Vector2(15,foot-4),Vector2(14,foot-18),Vector2(12,foot-20),Vector2(8,foot-20),Vector2(6,foot-18)],STONE[2])
	for y in range(foot-19,foot-4):
		for x in range(5,16): if _filled(x,y): c.put(x,y,c.tone(STONE,.72-(x-5)*.05+(c.chance(x,y,4)-.5)*.12-(.12 if (x+y/3)%4==0 else 0.0),x,y,.3))
	c.round_thing(Vector2(10,foot-24),4.6,5.0,STONE.slice(1))
	for x in [7,11]: c.box(x,foot-24,2,1,STONE[0])
	c.box(9,foot-21,2,1,STONE[1])
	c.box(5,foot-25,1,3,STONE[2])
	c.box(8,foot-14,4,3,STONE[4])
	if dressed:
		# The red bib that somebody ties again every spring, and a coin.
		c.poly([Vector2(5,foot-20),Vector2(15,foot-20),Vector2(14,foot-14),Vector2(10,foot-12),Vector2(6,foot-14)],RED[2])
		c.box(5,foot-20,10,1,RED[4])
		c.line(Vector2(7,foot-18),Vector2(9,foot-14),RED[1])
		c.box(2,foot-6,3,2,Color("e8c46a"))
	_mossy(.26 if dressed else .44)

func _fox() -> void:
	c.stone_fox(Vector2(14,c.h),.78,-1.0,_ramp("4a4854","dedad2"))
	_mossy(.18)

func _moon_shrine() -> void:
	var foot: int=c.h
	_block(2,foot-4,68,4,STONE,.40)
	_block(8,foot-7,56,3)
	for q in 9: c.box(2+q*8,foot-4,1,4,STONE[0])
	# Walls of dark wood around a moon of polished silver.
	c.timber(16,foot-35,40,28,WOOD.slice(0,4))
	for x in range(16,56,5): c.box(x,foot-35,1,28,WOOD[0])
	for x in [16,53]: c.timber(x,foot-36,4,29,WOOD)
	c.timber(14,foot-37,44,3,WOOD)
	c.disc(Vector2(36,foot-21),10,GOLD[1])
	c.round_thing(Vector2(36,foot-21),8.6,8.6,[Color("5a6a94"),Color("8fa2c8"),Color("c4d2ea"),Color("f0f6ff")])
	for crater: Array in [[33,-24,1.6],[39,-19,2.2],[34,-17,1.2]]: c.disc(Vector2(crater[0],foot+crater[1]),crater[2],Color("9fb2d4"))
	_tiles(Vector2(36,foot-37),70,30,12)
	for side in [-1,1]:
		c.stroke(Vector2(36+side*13,foot-50),Vector2(36+side*17,foot-55),1.2,.8,WOOD[3])
	c.box(24,foot-52,24,1,GOLD[2])
	_rope(Vector2(18,foot-34),Vector2(54,foot-34),3,2)
	for x in [23,34,46]: _streamer(x,foot-31,3)
	# Offerings on the step: rice cakes, a cup.
	c.box(28,foot-9,8,2,PALE_WOOD[2])
	for ball: Array in [[30,-10],[33,-10],[31.5,-12]]: c.disc(Vector2(ball[0],foot+ball[1]),1.6,PAPER[3])
	c.box(42,foot-9,3,2,Color("8fa2c8"))
	_mossy(.16)

## Old graves: leaning stones, name boards behind them, a cup, a few flowers.
func _graves() -> void:
	var foot: int=c.h
	for k in 4:
		var x: int=9+k*16+int(c.rng.randf_range(-3,3))
		c.timber(x,foot-32+int(c.rng.randf_range(0,8)),3,34,PALE_WOOD.slice(0,5))
		for q in 5: c.box(x+1,foot-26+q*4+k%2,1,2,DARK)
	for k in 5:
		var x: int=8+k*13+int(c.rng.randf_range(-2,2))
		var high: int=int(c.rng.randf_range(13,25))
		var wide: int=int(c.rng.randf_range(7,10))
		_block(x-wide/2-2,foot-4,wide+4,4,STONE,.36)
		var lean: float=c.rng.randf_range(-2.4,2.4)
		var seed_at: int=c.rng.randi()%99
		for y in high:
			var t: float=float(y)/high
			var half: float=wide*.5*(sqrt(maxf(0.0,1.0-pow(maxf(0.0,(t-.78)/.22),2.0))) if t>.78 else 1.0)
			for xx in range(int(-half),int(ceil(half))):
				c.put(x+int(lean*t)+xx,foot-4-y,c.tone(STONE,.62-xx/float(wide)*.7+(c.chance(xx+20,y,seed_at)-.5)*.2-(.2 if t<.08 else 0.0),xx,y,.3))
		# The name, half worn away.
		for q in int(high/4.0)-1: if c.chance(q,k,seed_at)>.2: c.box(x+int(lean*.5)-1,foot-high+q*3,2+q%2,2,STONE[1])
	c.box(30,foot-6,3,2,Color("8fa2b8"))
	for flower: Array in [[57,-8],[60,-10],[62,-7]]:
		c.line(Vector2(59,foot-1),Vector2(flower[0],foot+flower[1]),LEAF[2])
		c.box(flower[0]-1,foot+flower[1]-1,2,2,Color("e8d8e8"))
	_mossy(.42)

## The great Buddha: older than the temple, worn by rain, moss on his right side.
func _buddha() -> void:
	var foot: int=c.h
	var stone: Array=[Color("33403f"),Color("4c5a57"),Color("687671"),Color("84928b"),Color("a3afa5"),Color("c4ccbf")]
	_block(4,foot-8,118,8,STONE,.40)
	for q in 10: c.box(4+q*12,foot-8,1,8,STONE[0])
	# Two rows of lotus leaves.
	for row in 2:
		for q in 8+row:
			var x: float=63+(q-(7+row)*.5)*13.5
			for y in 16:
				var t: float=y/16.0
				var half: float=8.2*sin(PI*minf(1.0,.28+t*.72))
				for xx in range(int(-half),int(half)+1):
					var rim: bool=absf(xx)>half-1.3
					c.put(int(x)+xx,foot-8-(1-row)*7-y,c.tone(stone,.30+row*.10-xx/maxf(half,1.0)*.16+t*.14+(.24 if rim and t>.3 else 0.0)-(.16 if absi(xx)<1 and t<.7 else 0.0),xx,y,.3))
	var lap: float=foot-25
	# The knees, the robe in folds over them.
	for y in 17:
		var half: float=49.0*sqrt(maxf(0.0,1.0-pow((y-3.0)/15.0,2.0))) if y>3 else 49.0
		for x in range(int(-half),int(half)+1):
			var u: float=x/half
			var fold: float=sin(absf(x)*.32+y*.85)*.12
			c.put(63+x,int(lap)-y,c.tone(stone,.58-u*.24+fold+(y-8)*.014+(c.noise(x+63,y,30,12,5)-.5)*.2,x,y,.35))
	# The body and the arms.
	for y in 46:
		var t: float=y/46.0
		var half: float=lerpf(31,25,t) if t<.72 else 25*sqrt(maxf(0.05,1.0-pow((t-.72)/.30,2.0)))+4
		for x in range(int(-half),int(half)+1):
			var u: float=x/half
			var fold: float=sin((x*.62+y*.95)*.52)*.11 if absf(u)<.7 else sin(y*.5+x*.2)*.06
			c.put(63+x,int(lap)-12-y,c.tone(stone,.60-u*.30+fold+(c.noise(x+63,y+20,30,20,6)-.5)*.18,x,y,.35))
	# The open breast between the hems of the robe.
	c.poly([Vector2(56,lap-56),Vector2(70,lap-56),Vector2(66,lap-34),Vector2(60,lap-30)],stone[3])
	c.line(Vector2(56,lap-56),Vector2(60,lap-30),stone[1])
	c.line(Vector2(70,lap-56),Vector2(66,lap-34),stone[1])
	c.line(Vector2(60,lap-30),Vector2(80,lap-16),stone[1])
	for side in [-1,1]:
		c.stroke(Vector2(63+side*28,lap-34),Vector2(63+side*21,lap-13),5.6,4.8,stone[3 if side<0 else 2])
		c.stroke(Vector2(63+side*30,lap-34),Vector2(63+side*24,lap-14),1.6,1.2,stone[4 if side<0 else 1])
		c.stroke(Vector2(63+side*21,lap-12),Vector2(63+side*6,lap-9),3.8,3.0,stone[3 if side<0 else 2])
	# The hands rest in each other, thumbs touching.
	c.round_thing(Vector2(63,lap-8),10,3.6,stone.slice(1))
	c.box(57,int(lap)-9,12,1,stone[1])
	for side in [-1,1]: c.line(Vector2(63+side*6,lap-10),Vector2(63,lap-13),stone[4])
	# The neck and the head.
	c.box(57,int(lap)-62,12,7,stone[1])
	for q in 3: c.box(57,int(lap)-61+q*2,12,1,stone[2])
	c.round_thing(Vector2(63,lap-73),13.4,15.2,stone.slice(1))
	for side in [-1,1]:
		c.stroke(Vector2(63+side*13,lap-76),Vector2(63+side*13,lap-65),2.0,1.8,stone[3 if side<0 else 1])
		c.line(Vector2(63+side*13,lap-74),Vector2(63+side*13,lap-67),stone[1])
	# Snail curls, in rows, and the bump of wisdom.
	for row in 5:
		var half: float=[13.0,12.4,10.6,7.6,3.0][row]
		for q in range(-5,6):
			var x: float=q*2.8+(1.4 if row%2 else 0.0)
			if absf(x)<=half: c.disc(Vector2(63+x,lap-80-row*2.4+absf(x)*.12),1.7,stone[2] if q<1 else stone[1])
	for row in 4:
		var half: float=[5.6,5.0,3.6,1.4][row]
		for q in range(-3,4): if absf(q*2.2)<=half: c.disc(Vector2(63+q*2.2,lap-91-row*2.0),1.5,stone[2] if q<1 else stone[1])
	# The face: half-closed eyes, a long nose, a small smile.
	for side in [-1,1]:
		c.line(Vector2(63+side*3,lap-76),Vector2(63+side*9,lap-77),stone[1])
		c.line(Vector2(63+side*3,lap-73),Vector2(63+side*9,lap-73),stone[0])
		c.line(Vector2(63+side*3,lap-72),Vector2(63+side*9,lap-72),stone[5 if side<0 else 3])
	c.line(Vector2(62,lap-75),Vector2(62,lap-68),stone[5])
	c.line(Vector2(64,lap-74),Vector2(65,lap-68),stone[2])
	c.box(59,int(lap)-65,8,1,stone[1])
	c.put(58,int(lap)-66,stone[1])
	c.put(67,int(lap)-66,stone[1])
	c.disc(Vector2(63,lap-79),1.3,GOLD[3])
	# Cracks and streaks of rain.
	c.root(Vector2(84,lap-48),PI*.6,26,1.0,[stone[0],stone[1]],.5,1)
	c.root(Vector2(40,lap-4),PI*.1,18,1.0,[stone[0],stone[1]],.5,1)
	for k in 26:
		var x: int=int(c.rng.randf_range(34,94))
		var y: int=int(lap)-int(c.rng.randf_range(6,56))
		if _filled(x,y): c.box(x,y,1,int(c.rng.randf_range(3,9)),Color(stone[1],.5))
	_mossy(.40)
	# Moss has grown over one shoulder and one knee.
	for k in 70:
		var at:=Vector2(c.rng.randf_range(78,96),lap-c.rng.randf_range(38,58)) if k%2 else Vector2(c.rng.randf_range(84,110),lap-c.rng.randf_range(4,17))
		if _filled(int(at.x),int(at.y)): c.tuft(at,2.4,1.5,MOSS)
	# Coins and a bowl of incense before him.
	c.box(58,foot-12,10,4,GOLD[1])
	c.box(57,foot-13,12,1,GOLD[3])
	for q in 3: c.box(60+q*3,foot-17-q%2,1,4,RED[2])

# --- Things people left ---------------------------------------------------------------------------------------

## A two-wheeled cart, tipped onto its shafts, with sacks and a barrel.
func _cart() -> void:
	var foot: int=c.h
	# The load.
	for sack: Array in [[17,-22,8,6],[28,-23,8,6.4],[22,-28,7,5]]:
		c.round_thing(Vector2(sack[0],foot+sack[1]),sack[2],sack[3],PALE_WOOD.slice(0,5))
		c.line(Vector2(sack[0]-3,foot+sack[1]-sack[3]+1),Vector2(sack[0]+3,foot+sack[1]-sack[3]+2),RED[2])
	_barrel(41,foot-17,11,13)
	# The bed, the shafts, the prop.
	c.timber(5,foot-18,43,5,WOOD)
	c.timber(3,foot-20,47,2,WOOD.slice(1))
	for x in range(9,48,9): c.box(x,foot-18,1,5,WOOD[0])
	c.stroke(Vector2(47,foot-17),Vector2(64,foot-12),1.4,1.1,WOOD[3])
	c.line(Vector2(47,foot-18),Vector2(64,foot-13),WOOD[5])
	c.timber(58,foot-12,2,12,WOOD)
	_wheel(Vector2(18,foot-9),9,WOOD,8)

## Spears, a halberd, a bow and a sheathed sword in a rack.
func _weapon_rack() -> void:
	var foot: int=c.h
	for x in [2,54]: c.timber(x,foot-38,4,38,WOOD)
	for x in [0,52]: _block(x,foot-3,8,3,STONE,.4)
	for y in [-34,-18]: c.timber(1,foot+y,58,3,WOOD.slice(1))
	var poles: Array=[11,20,29,38]
	for k in 4:
		var x: int=poles[k]
		c.timber(x,foot-46+(k%2)*3,2,44-(k%2)*3,PALE_WOOD.slice(0,5) if k!=2 else RED)
		match k:
			0: c.poly([Vector2(x+1,foot-56),Vector2(x+3,foot-50),Vector2(x+2,foot-46),Vector2(x,foot-46),Vector2(x-1,foot-50)],Color("c8d0d8"))
			1:
				c.poly([Vector2(x+1,foot-54),Vector2(x+4,foot-47),Vector2(x+2,foot-43),Vector2(x,foot-43),Vector2(x-1,foot-47)],Color("9aa4b0"))
				c.box(x-3,foot-47,8,1,Color("9aa4b0"))
			2: c.poly([Vector2(x+4,foot-56),Vector2(x+3,foot-50),Vector2(x+1,foot-45),Vector2(x-1,foot-46),Vector2(x,foot-51)],Color("d8e0e6"))
			3: c.poly([Vector2(x+1,foot-54),Vector2(x+2,foot-43),Vector2(x,foot-43)],Color("aab4c0"))
		if k<3: c.box(x-1,foot-43+(k%2)*3,4,3,RED[2] if k!=2 else GOLD[2])
	# The bow, and a sword on its pegs.
	for q in 34: c.dot(Vector2(48-sin(q/33.0*PI)*4.6,foot-44+q),PALE_WOOD[3] if q%9 else RED[1])
	c.line(Vector2(48,foot-44),Vector2(48,foot-10),Color("d8d0c0"))
	c.stroke(Vector2(9,foot-24),Vector2(33,foot-27),1.6,1.3,TILE[2])
	c.line(Vector2(9,foot-25),Vector2(33,foot-28),TILE[4])
	c.box(33,foot-29,2,4,GOLD[2])
	c.stroke(Vector2(35,foot-27),Vector2(42,foot-28),1.2,1.1,RED[2])
