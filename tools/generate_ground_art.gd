extends SceneTree
## Paints the ground of the five lands into res://art/ground/ (every picture is drawn by this script;
## one dot here is two pixels on the screen):
##   body_<land>.png   what the ground is made of; it can be laid side by side in every direction
##   lip_<land>.png    the edge one walks on: turf, slabs, mud, snow, scorched coping stones
##   side_<land>.png   the left and the right face of a block
##   buried.png        things that lie in the ground, one row for each land
##   ledges.png        the thin ledges: left end, middle (repeats), right end, one row for each land
##   floors.png        the wooden floors of the halls: whole and burnt
##   cellar.png        what is kept under those floors, one row for each
##   broken.png        floors that will not hold: one row for each land, and last their cracks (white)
##   lantern.png       the great paper lantern that carries a plank over the water
##   shade.png         the dark that grows with the depth, as a dither
## Run it, then import:
##   godot --headless --path . --script res://tools/generate_ground_art.gd [-- --only=body_bamboo]
const Painter:=preload("res://tools/land_painter.gd")
const FOLDER: String="res://art/ground/"
const LANDS: Array[String]=["bamboo","temple","swamp","snow","castle"]
const BODY: int=256
const LIP: int=22
const SIDE: int=12
## A cell of buried.png.
const CELL:=Vector2i(52,36)
const BURIED: int=6
## A row of ledges.png: end, middle, end.
const LEDGE:=Vector3i(16,64,16)
const LEDGE_HIGH: int=30

# Ramps, from dark to light. The middle colours are those of RoninWorld.REGIONS.
const SOIL: Array[Color]=[Color("1c140e"),Color("291e16"),Color("32261c"),Color("3b2d22"),Color("483829"),Color("58452f")]
const PEBBLE: Array[Color]=[Color("26211c"),Color("3f3831"),Color("585047"),Color("736a5e"),Color("8f8577")]
const ROOT: Array[Color]=[Color("20150d"),Color("48341f"),Color("63492d"),Color("7f623f")]
const TURF: Array[Color]=[Color("1e3a1d"),Color("315a2a"),Color("47783a"),Color("5f9440"),Color("86ba52"),Color("cbe89a")]
const STONE: Array[Color]=[Color("26232c"),Color("3a3742"),Color("4a4753"),Color("5a5762"),Color("6a6772"),Color("807c87")]
const SLAB: Array[Color]=[Color("4c4854"),Color("6c6872"),Color("8f8b93"),Color("a7a2a6"),Color("c4bcb6"),Color("e2d2bd")]
const MOSS: Array[Color]=[Color("2c3c26"),Color("46603a"),Color("5f7a4a"),Color("83a05f")]
const MUD: Array[Color]=[Color("100f0a"),Color("1b1913"),Color("23211a"),Color("2c2a22"),Color("38352a"),Color("4a4534")]
const MARSH: Array[Color]=[Color("1a2417"),Color("2b3823"),Color("3d4b30"),Color("4c5b3a"),Color("687a4a"),Color("9a9258")]
const ROCK: Array[Color]=[Color("1a202a"),Color("272f3b"),Color("323b49"),Color("3d4757"),Color("4c5a6e"),Color("617188")]
const ICE: Array[Color]=[Color("426f92"),Color("6fa6c8"),Color("9fd0ea"),Color("c9e9f8"),Color("ffffff")]
const SNOW: Array[Color]=[Color("8fa8c4"),Color("b3c7dc"),Color("d2dfec"),Color("eaf1f8"),Color("ffffff")]
const KEEP: Array[Color]=[Color("140f0f"),Color("211a1a"),Color("2e2626"),Color("3b3131"),Color("4a3e3c"),Color("5f504b")]
const COPING: Array[Color]=[Color("2a2020"),Color("453735"),Color("5c4b45"),Color("77625a"),Color("a5836c"),Color("ffb46c")]
const EMBER: Array[Color]=[Color("6a1c0c"),Color("b83c14"),Color("ff6b1b"),Color("ffb46c"),Color("ffe9b0")]
const BONE: Array[Color]=[Color("5a5042"),Color("8f8470"),Color("bfb49c"),Color("e3dac4")]
const WOOD: Array[Color]=[Color("20150e"),Color("3a281a"),Color("553c26"),Color("6b4a2e"),Color("86623f"),Color("a88458")]
const CHAR: Array[Color]=[Color("0f0a09"),Color("1e1412"),Color("2c1d18"),Color("3d2a22"),Color("553a2d"),Color("74503c")]
const RUST: Array[Color]=[Color("2a1a14"),Color("57352a"),Color("8a5a3e"),Color("b9b3ac")]
const CLAY: Array[Color]=[Color("38211a"),Color("6a3d2a"),Color("96583a"),Color("bd7c52")]
const GOLD: Array[Color]=[Color("5e4218"),Color("a8772a"),Color("e0b44a"),Color("fff0b0")]

var only: String=""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): only=arg.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	for land in LANDS.size():
		var id: String=LANDS[land]
		if wanted("body_"+id): save(body(land),"body_"+id)
		if wanted("lip_"+id): save(lip(land),"lip_"+id)
		if wanted("side_"+id): save(sides(land),"side_"+id)
	if wanted("buried"): save(buried(),"buried")
	if wanted("ledges"): save(ledges(),"ledges")
	if wanted("floors"): save(floors(),"floors")
	if wanted("cellar"): save(cellar(),"cellar")
	if wanted("broken"): save(broken(),"broken")
	if wanted("lantern"): save(lantern(),"lantern")
	if wanted("shade"): save(shade(),"shade")
	quit()

func wanted(id: String) -> bool: return only.is_empty() or id.contains(only)

func save(c: Painter,id: String) -> void:
	c.img.save_png(FOLDER+id+".png")
	print("GROUND ",id," ",c.w,"x",c.h)

# --- What the ground is made of ------------------------------------------------------------------------

func body(land: int) -> Painter:
	var c:=Painter.new(BODY,BODY,1200+land)
	c.wrap_y=true
	match land:
		0: _soil(c)
		1: _masonry(c)
		2: _mud(c)
		3: _frozen_rock(c)
		_: _castle_stone(c)
	return c

## Forest earth: soft patches, clods and pebbles, a few real stones, and roots that look for water.
func _soil(c: Painter) -> void:
	for y in c.h:
		for x in c.w:
			var n: float=c.clouds_of(x,y,9,12,5)
			c.put(x,y,c.tone(SOIL,.36+n*.42,x,y,.35))
	for k in 7:
		# Old floods left thin bands.
		var base: float=c.rng.randf()*c.h
		for x in c.w:
			var y: float=base+c.noise(x,0,5,1,40+k)*16
			if c.noise(x,k,23,1,60+k)>.42: c.put(x,int(y),SOIL[1])
			if c.noise(x,k,23,1,60+k)>.62: c.put(x,int(y)+1,SOIL[4])
	for k in 520: c.clod(c.rng.randi()%c.w,c.rng.randi()%c.h,c.rng.randi_range(2,6),c.rng.randi_range(1,3),SOIL[3+(k%3)/2],SOIL[4+(k%5)/4],SOIL[1])
	for k in 9: c.root(Vector2(c.rng.randi()%c.w,c.rng.randi()%c.h),c.rng.randf_range(.7,2.4),c.rng.randi_range(34,80),c.rng.randf_range(1.6,3.2),ROOT,.3,1)
	for k in 70:
		var at:=Vector2(c.rng.randi()%c.w,c.rng.randi()%c.h)
		c.stone(at,c.rng.randf_range(1.4,2.6),c.rng.randf_range(1.2,1.9),PEBBLE,SOIL[0])
	for k in 13: c.stone(Vector2(c.rng.randi()%c.w,c.rng.randi()%c.h),c.rng.randf_range(4.5,10.5),c.rng.randf_range(3.5,7),PEBBLE,SOIL[0])
	for k in 10:
		# Somebody small lives here.
		var at:=Vector2(c.rng.randi()%c.w,c.rng.randi()%c.h)
		c.stone(at,c.rng.randf_range(2.4,4),c.rng.randf_range(1.6,2.4),[SOIL[0],SOIL[0],Color("120c08")],SOIL[4])

## Temple masonry: courses of hewn stone, no two alike; moss in the joints, here and there a gap.
func _masonry(c: Painter) -> void:
	c.img.fill(STONE[0])
	var course: int=16
	for row in c.h/course:
		var x: int=c.rng.randi()%20
		var end: int=x+c.w
		while x<end:
			var wide: int=mini(c.rng.randi_range(17,42),end-x)
			if end-x-wide<12: wide=end-x
			var kind: float=c.rng.randf()
			if kind<.05: _rubble(c,x,row*course,wide,course)
			else: _block(c,x,row*course,wide,course,c.rng.randf_range(.40,.62),kind)
			x+=wide
	for k in 20:
		# Moss creeps along a joint and hangs down from it, thick in the middle.
		var at:=Vector2i(c.rng.randi()%c.w,(c.rng.randi()%(c.h/course))*course)
		var long: int=c.rng.randi_range(8,30)
		for x in long:
			var thick: float=sin(PI*(x+.5)/long)*4.5*c.chance((at.x+x)/2,at.y,71)
			for y in int(thick+.7): c.put(at.x+x,at.y+y,MOSS[clampi(int(2.6-y*.8+c.chance(at.x+x,at.y+y,72)),0,3)])

func _block(c: Painter,x: int,y: int,wide: int,high: int,bright: float,kind: float) -> void:
	var seed_at: int=c.rng.randi()%9999
	for yy in range(1,high):
		for xx in range(1,wide):
			# Worn corners.
			if (xx<3 or xx>wide-3) and (yy<3 or yy>high-3) and c.chance(xx,yy,seed_at)<.5: continue
			var b: float=bright+(c.chance((x+xx)/2,(y+yy)/2,seed_at)-.5)*.16
			if yy==1 or xx==1: b+=.2
			if yy>=high-2 or xx==wide-1: b-=.24
			c.put(x+xx,y+yy,c.tone(STONE,b,xx,yy,.4))
	if kind>.86:
		# A crack, with light on its lower lip.
		var at:=Vector2(x+c.rng.randi_range(5,wide-5),y+1)
		for k in high-2:
			at+=Vector2(c.rng.randf_range(-1.4,1.4),1)
			c.put(int(at.x),int(at.y),STONE[0])
			c.put(int(at.x)+1,int(at.y),STONE[5])
	elif kind>.80 and wide>20:
		# A mason's mark.
		var m:=Vector2i(x+wide/2,y+high/2)
		for k in range(-3,4):
			c.put(m.x+k,m.y,STONE[1])
			c.put(m.x,m.y+k,STONE[1])
		for k in [-3,3]: c.put(m.x+k,m.y+1,STONE[5])

func _rubble(c: Painter,x: int,y: int,wide: int,high: int) -> void:
	c.box(x,y,wide,high,STONE[0])
	for k in wide/3: c.stone(Vector2(x+2+c.rng.randi()%maxi(1,wide-4),y+3+c.rng.randi()%(high-4)),c.rng.randf_range(2,4.4),c.rng.randf_range(1.6,3.2),STONE.slice(1),STONE[0])
	for k in 5: c.root(Vector2(x+c.rng.randi()%wide,y+high-2),-PI/2+c.rng.randf_range(-.5,.5),c.rng.randi_range(4,8),1,MOSS,.2,0)

## Swamp mud: long smears, sunken roots, shells, and planks somebody once walked on.
func _mud(c: Painter) -> void:
	for y in c.h:
		for x in c.w:
			var n: float=c.clouds_of(x,y+c.noise(x,y,6,8,11)*18.0,5,22,8)
			c.put(x,y,c.tone(MUD,.24+n*.56,x,y,.35))
	for k in 90:
		# Wet smears that catch a little of the moon.
		var at:=Vector2i(c.rng.randi()%c.w,c.rng.randi()%c.h)
		for x in c.rng.randi_range(5,18): c.put(at.x+x,at.y+int(sin(x*.4)*1.2),MUD[4] if k%4 else Color("46566a"))
	for k in 14: c.root(Vector2(c.rng.randi()%c.w,c.rng.randi()%c.h),c.rng.randf_range(-.4,.4)+(PI if k%2 else 0.0),c.rng.randi_range(36,90),c.rng.randf_range(1.8,4),[Color("0e0c08"),Color("2e2417"),Color("443522"),Color("5e4b31")],.26,1)
	for k in 5:
		var at:=Vector2i(c.rng.randi()%c.w,c.rng.randi()%c.h)
		var long: int=c.rng.randi_range(22,40)
		for x in long:
			for y in 5: c.put(at.x+x,at.y+y+int(x*.12),[Color("5e4b31"),Color("443522"),Color("382b1b"),Color("382b1b"),Color("0e0c08")][y] if (x+y)%13 else Color("1b150d"))
	for k in 46: c.stone(Vector2(c.rng.randi()%c.w,c.rng.randi()%c.h),c.rng.randf_range(1.4,3.4),c.rng.randf_range(1.1,2.2),[Color("1a1a18"),Color("30302b"),Color("46463e"),Color("5e5d50")],MUD[0])
	for k in 16:
		# A snail shell.
		var at:=Vector2i(c.rng.randi()%c.w,c.rng.randi()%c.h)
		c.stone(Vector2(at),2.4,2.0,[Color("4a4030"),Color("8a7a5a"),Color("b8a67e")],MUD[0])
		c.put(at.x,at.y,Color("4a4030"))

## Frozen rock: split along flat faces, snow on their shoulders, and veins of blue ice.
func _frozen_rock(c: Painter) -> void:
	var slant: Dictionary={}
	c.cells(7,15,31,.95,func(x: int,y: int,cell: int,edge: float,place: Vector2) -> void:
		if not slant.has(cell): slant[cell]=[c.chance(cell,1,5),c.chance(cell,2,5)*TAU]
		var bright: float=.30+slant[cell][0]*.34-place.dot(Vector2.from_angle(slant[cell][1]))*.012-(place.x+place.y)*.012
		bright+=(c.chance(x/2,y/2,77)-.5)*.10
		if edge<1.3: bright=0.0
		elif edge<3.0: bright+=.2 if place.x+place.y<0 else -.16
		c.put(x,y,c.tone(ROCK,bright,x,y,.35)))
	for k in 5:
		# A vein of ice.
		var at:=Vector2(c.rng.randi()%c.w,c.rng.randi()%c.h)
		var way: float=c.rng.randf_range(.9,2.2)
		for step in c.rng.randi_range(40,90):
			way+=c.rng.randf_range(-.5,.5)
			way=lerpf(way,1.55,.06)
			at+=Vector2.from_angle(way)
			var wide: int=1+int(2.6*c.noise(step*3.0,k*20,16,16,91))
			for t in range(-wide,wide+1): c.put(int(at.x)+t,int(at.y),Color(ICE[clampi(2-t if wide>1 else 1,0,2)],.8) if absi(t)<wide else Color(ICE[0],.55))
	for k in 60:
		# Snow that blew into the cracks.
		var at:=Vector2i(c.rng.randi()%c.w,c.rng.randi()%c.h)
		if c.at(at.x,at.y)!=ROCK[0]: continue
		for x in c.rng.randi_range(4,11):
			c.put(at.x+x,at.y,SNOW[2])
			if x%3: c.put(at.x+x,at.y+1,SNOW[0])

## The foot of the castle: great stones fitted without mortar, black with soot, and still hot inside.
func _castle_stone(c: Painter) -> void:
	var hot: Dictionary={}
	c.cells(8,11,47,.85,func(x: int,y: int,cell: int,edge: float,place: Vector2) -> void:
		if not hot.has(cell): hot[cell]=[c.chance(cell,3,9),c.chance(cell,4,9)]
		var bright: float=.34+hot[cell][0]*.30-(place.x*.6+place.y)*.013+(c.chance(x/2,y/2,53)-.5)*.13+(c.clouds_of(x,y,7,7,81)-.5)*.3
		if edge<1.6: bright=0.0
		elif edge<3.4: bright+=.24 if place.x+place.y*1.4<0 else -.2
		c.put(x,y,c.tone(KEEP,bright,x,y,.35)))
	for k in 9:
		# Where the fire is still at work a crack glows.
		var at:=Vector2(c.rng.randi()%c.w,c.rng.randi()%c.h)
		var way: float=c.rng.randf()*TAU
		var long: int=c.rng.randi_range(10,26)
		for step in long:
			way+=c.rng.randf_range(-.8,.8)
			at+=Vector2.from_angle(way)
			var heat: float=sin(PI*step/long)
			for t in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				if c.at(int(at.x)+t.x,int(at.y)+t.y).r<.55: c.put(int(at.x)+t.x,int(at.y)+t.y,EMBER[0].lerp(KEEP[1],.35))
			c.put(int(at.x),int(at.y),EMBER[1+int(heat*2.4)])
	for k in 130:
		var at:=Vector2i(c.rng.randi()%c.w,c.rng.randi()%c.h)
		c.box(at.x,at.y,c.rng.randi_range(1,3),1,KEEP[0] if k%3 else KEEP[5])

# --- The edge one walks on -------------------------------------------------------------------------------

func lip(land: int) -> Painter:
	var c:=Painter.new(BODY,LIP,2300+land)
	match land:
		0:
			for x in c.w:
				var deep: float=5.0+c.clouds_of(x,0,22,1,3)*8.0+(4.0 if c.noise(x,0,60,1,8)>.74 else 0.0)
				for y in int(deep):
					var bright: float=1.0-y/deep*.86+(c.chance(x,y,4)-.5)*.24
					c.put(x,y,c.tone(TURF.slice(0,5),bright,x,y,.5))
				c.put(x,0,TURF[5] if c.chance(x,0,6)>.35 else TURF[4])
				if c.chance(x,1,6)>.5: c.put(x,1,TURF[4])
				for y in range(int(deep),int(deep)+3): c.put(x,y,Color(SOIL[0],.75-.22*(y-int(deep))))
			# Blades that hang over the edge, and fine roots below them.
			for k in 58:
				var x: int=c.rng.randi()%c.w
				for y in c.rng.randi_range(7,14): c.put(x+int(y*.18*(1 if k%2 else -1)),y,TURF[clampi(4-y/4,1,4)])
			for k in 20: c.root(Vector2(c.rng.randi()%c.w,9),PI/2,c.rng.randi_range(6,11),1,ROOT.slice(1),.4,0)
			for k in 9:
				var at:=Vector2i(c.rng.randi()%c.w,3+c.rng.randi()%3)
				for q in [Vector2i(0,0),Vector2i(1,1),Vector2i(-1,1),Vector2i(0,2)]: c.put(at.x+q.x,at.y+q.y,Color("f4f0d0") if k%3 else Color("f0c04a"))
				c.put(at.x,at.y+1,Color("e8a83a"))
		1:
			var x: int=0
			while x<c.w:
				var wide: int=mini(c.rng.randi_range(18,34),c.w-x)
				if c.w-x-wide<10: wide=c.w-x
				var bright: float=c.rng.randf_range(.36,.56)
				for xx in wide:
					for y in 7:
						if y==6 and (xx<2 or xx>wide-3): continue
						var b: float=bright+(c.chance((x+xx)/2,y/2,12)-.5)*.2
						if y==0: b=.98 if c.chance(x+xx,0,13)>.2 else .74
						elif y==1: b+=.18
						elif y==6: b-=.34
						if xx==0: b-=.42
						c.put(x+xx,y,c.tone(SLAB,b,xx,y,.4))
				if c.rng.randf()<.3:
					# A chipped corner, and weeds in it.
					c.box(x,0,2,2,SLAB[1])
					for q in 3: c.put(x-1+q,1+q%2,MOSS[3])
				x+=wide
			c.box(0,7,c.w,2,Color(STONE[0],.8))
			c.box(0,9,c.w,1,Color(STONE[0],.35))
			for k in 24:
				var from: int=c.rng.randi()%c.w
				for q in c.rng.randi_range(4,18):
					for y in 2+int(c.chance(from+q,3,17)*6.0): c.put(from+q,5+y,MOSS[clampi(3-y/2,0,3)])
			for k in 9:
				# Ivy.
				var at: int=c.rng.randi()%c.w
				for y in range(6,c.rng.randi_range(12,LIP)):
					c.put(at+int(sin(y*.7+k)*1.6),y,MOSS[1])
					if y%3==0:
						c.put(at+int(sin(y*.7+k)*1.6)+1,y,MOSS[3])
						c.put(at+int(sin(y*.7+k)*1.6)-1,y+1,MOSS[2])
		2:
			for x in c.w:
				var deep: float=4.0+c.clouds_of(x,0,26,1,3)*6.0
				for y in int(deep): c.put(x,y,c.tone(MARSH.slice(0,5),.95-y/deep*.9+(c.chance(x,y,4)-.5)*.3,x,y,.5))
				c.put(x,0,MARSH[5] if c.chance(x,0,6)>.62 else MARSH[4])
				for y in range(int(deep),int(deep)+3): c.put(x,y,Color(MUD[0],.8-.24*(y-int(deep))))
			for k in 40:
				# Slime that drips.
				var x: int=c.rng.randi()%c.w
				var long: int=c.rng.randi_range(7,15)
				for y in range(3,long): c.put(x,y,MARSH[2] if y<long-2 else MARSH[4])
			for k in 12:
				# A puddle keeps a piece of the sky.
				var x: int=c.rng.randi()%c.w
				for q in c.rng.randi_range(7,18):
					c.put(x+q,0,Color("6f8bb0"))
					c.put(x+q,1,Color("33466a"))
		3:
			for x in c.w:
				var deep: float=6.0+c.clouds_of(x,0,18,1,3)*9.0
				for y in int(deep):
					var bright: float=1.0-pow(y/deep,2.2)*.9
					c.put(x,y,c.tone(SNOW,bright,x,y,.7))
				c.put(x,0,SNOW[4])
				c.put(x,int(deep),Color(ROCK[0],.8))
				c.put(x,int(deep)+1,Color(ROCK[0],.4))
			for k in 26:
				# Icicles.
				var x: int=c.rng.randi()%c.w
				var from: int=6+int(c.clouds_of(x,0,18,1,3)*9.0)-1
				var long: int=c.rng.randi_range(3,8)
				for y in long:
					c.put(x,from+y,ICE[3])
					if y<long/2: c.put(x+1,from+y,ICE[1])
			for k in 40: c.put(c.rng.randi()%c.w,1+c.rng.randi()%4,Color("ffffff") if k%2 else SNOW[1])
		_:
			var x: int=0
			while x<c.w:
				var wide: int=mini(c.rng.randi_range(14,30),c.w-x)
				if c.w-x-wide<8: wide=c.w-x
				var bright: float=c.rng.randf_range(.3,.5)
				for xx in wide:
					for y in 7:
						if y==6 and (xx<2 or xx>wide-3): continue
						var b: float=bright+(c.chance((x+xx)/2,y/2,12)-.5)*.24
						if y==0: b=.72 if c.chance(x+xx,0,13)>.25 else .94
						elif y==1: b+=.14
						elif y==6: b-=.3
						if xx==0: b=0.0
						c.put(x+xx,y,c.tone(COPING.slice(0,5) if y>0 else COPING,b,xx,y,.4))
				if c.rng.randf()<.34:
					for q in c.rng.randi_range(3,8):
						c.put(x+3+q,3+(q/2)%3,EMBER[2])
						c.put(x+3+q,4+(q/2)%3,EMBER[0])
				x+=wide
			c.box(0,7,c.w,2,Color(KEEP[0],.85))
			for k in 22:
				# Ash that ran down with the last rain.
				var at: int=c.rng.randi()%c.w
				for y in range(7,c.rng.randi_range(10,LIP)): c.put(at,y,Color(KEEP[0],.6))
	return c

# --- The faces of a block ----------------------------------------------------------------------------------

## Two columns, each SIDE wide: the left face (its outer edge on the left) and the right face. The first
## three dots lie outside the block: small stones, roots and icicles that break the straight line.
func sides(land: int) -> Painter:
	var c:=Painter.new(SIDE*2,BODY,3400+land)
	c.wrap_x=false
	c.wrap_y=true
	var ramp: Array=[SOIL,STONE,MUD,ROCK,KEEP][land]
	for half in 2:
		for y in c.h:
			var rough: float=c.clouds_of(0,y+half*70,1,26,5)
			for k in SIDE:
				# k counts from the outside to the inside.
				var x: int=k if half==0 else SIDE*2-1-k
				var out: int=k-3
				if out<0:
					# Beyond the edge: a lump here and there.
					if rough>.60 and -out<=int((rough-.60)*14.0): c.put(x,y,ramp[2 if half==0 else 1])
					continue
				if out==0: c.put(x,y,ramp[3] if half==0 and c.chance(y/3,1,9)>.4 else ramp[0])
				elif out<3: c.put(x,y,Color(ramp[4] if half==0 else ramp[0],.55-.15*out))
				elif out<7 and half==1: c.put(x,y,Color(ramp[0],.34-.04*out))
				elif out<5: c.put(x,y,Color(ramp[4],.16))
	match land:
		0:
			for k in 16:
				var half: int=k%2
				c.root(Vector2(3 if half==0 else SIDE*2-4,c.rng.randi()%c.h),PI/2+(.5 if half==0 else -.5)*(1 if k%3 else -1),c.rng.randi_range(8,18),2,ROOT,.4,0)
		1,4:
			for y in range(0,c.h,16 if land==1 else 21):
				for half in 2:
					for k in range(3,SIDE): c.put(k if half==0 else SIDE*2-1-k,y,ramp[0])
		2:
			for k in 20:
				var at: int=c.rng.randi()%c.h
				var x: int=2 if k%2 else SIDE*2-3
				for y in c.rng.randi_range(4,12): c.put(x,at+y,MARSH[3 if y%3 else 4])
		3:
			for half in 2:
				for y in c.h:
					var x: int=3 if half==0 else SIDE*2-4
					if c.noise(0,y+half*50,1,18,61)>.4:
						c.put(x,y,ICE[3])
						c.put(x+(1 if half==0 else -1),y,ICE[2])
						if c.noise(0,y+half*50,1,18,61)>.62: c.put(x+(-1 if half==0 else 1),y,ICE[1])
	return c

# --- Things that lie in the ground -----------------------------------------------------------------------------

func buried() -> Painter:
	var sheet:=Painter.new(CELL.x*BURIED,CELL.y*LANDS.size(),51)
	sheet.wrap_x=false
	for land in LANDS.size():
		for k in BURIED:
			var c:=Painter.new(CELL.x,CELL.y,5100+land*10+k)
			c.wrap_x=false
			_bury(c,land,k)
			sheet.img.blit_rect(c.img,Rect2i(Vector2i.ZERO,CELL),Vector2i(k*CELL.x,land*CELL.y))
	return sheet

## A hollow in the ground: dark inside, with a light lower lip.
func _hollow(c: Painter,rx: float,ry: float,dark: Color,lip_colour: Color) -> void:
	var m:=Vector2(CELL)/2.0
	for y in c.h:
		for x in c.w:
			var far: float=Vector2((x-m.x)/rx,(y-m.y)/ry).length()+(c.chance(x/3,y/3,9)-.5)*.12
			if far<1.0: c.put(x,y,dark)
			elif far<1.14 and y>m.y: c.put(x,y,lip_colour)
			elif far<1.10: c.put(x,y,dark.darkened(.3))

func _skull(c: Painter,at: Vector2) -> void:
	c.round_thing(at,5.4,5,BONE)
	c.box(int(at.x)-3,int(at.y)+3,6,3,BONE[2])
	for k in [-3,1]: c.box(int(at.x)+k,int(at.y),2,2,Color("17100c"))
	for k in [-2,0,2]: c.put(int(at.x)+k,int(at.y)+5,Color("17100c"))

func _blade(c: Painter,from: Vector2,way: Vector2,long: int) -> void:
	for k in long:
		var at: Vector2=from+way*k+Vector2(0,sin(k*.09)*2.0)
		c.put(int(at.x),int(at.y),RUST[3] if k%7 else RUST[2])
		c.put(int(at.x),int(at.y)+1,RUST[1])
	var hilt: Vector2=from-way*2
	c.box(int(hilt.x)-1,int(hilt.y)-3,2,8,GOLD[1])
	for k in 9:
		var at: Vector2=from-way*(3+k)
		c.box(int(at.x),int(at.y),1,3,RUST[1] if k%3 else BONE[1])

func _jar(c: Painter,at: Vector2,size_value: float,ramp: Array) -> void:
	c.round_thing(at,size_value,size_value*1.05,ramp)
	c.box(int(at.x-size_value*.45),int(at.y-size_value*1.35),int(size_value*.9),2,ramp[2])
	c.box(int(at.x-size_value*.32),int(at.y-size_value*1.15),int(size_value*.64),2,ramp[0])
	for x in range(int(-size_value*.8),int(size_value*.8)): if posmod(x,3)<2: c.put(int(at.x)+x,int(at.y-size_value*.2),ramp[3])

func _bury(c: Painter,land: int,k: int) -> void:
	var m:=Vector2(CELL)/2.0
	match land*10+k:
		0:
			# A fox asleep in its den.
			_hollow(c,23,13,Color("150e09"),SOIL[5])
			var fur: Array=[Color("7a3a16"),Color("b45c24"),Color("dc8238"),Color("f2a758")]
			c.round_thing(m+Vector2(2,4),12,6.5,fur)
			c.round_thing(m+Vector2(-9,6),5,3.8,fur)
			for q in [-12,-7]: c.poly([m+Vector2(q,4),m+Vector2(q+1.6,-1),m+Vector2(q+3.4,4)],fur[1])
			c.line(m+Vector2(-12,6),m+Vector2(-10,7),Color("3a1a0c"))
			c.stroke(m+Vector2(11,4),m+Vector2(-2,9),3.4,2.0,fur[2])
			c.stroke(m+Vector2(-2,9),m+Vector2(-5,9),2.2,1.0,Color("f6ead8"))
		1:
			_skull(c,m+Vector2(-9,-1))
			for q in 3: c.stroke(m+Vector2(1+q*5,-5+q*2),m+Vector2(6+q*5,6+q),1.1,1.1,BONE[2-q%2])
			for q in 3: c.disc(m+Vector2(1+q*5,-5+q*2),1.8,BONE[3])
		2: _blade(c,m+Vector2(-9,-3),Vector2(.95,.26),30)
		3:
			_jar(c,m+Vector2(-4,1),9,CLAY)
			for q in 11: c.box(int(m.x)+4+(q*5)%17,int(m.y)+7+(q*3)%6,3,2,GOLD[1+q%3])
		4:
			# A stone Jizō the forest has swallowed.
			c.round_thing(m+Vector2(0,5),7.5,10,PEBBLE)
			c.round_thing(m+Vector2(0,-7),5.2,5.2,PEBBLE)
			for q in [-3,1]: c.box(int(m.x)+q,int(m.y)-7,2,1,PEBBLE[0])
			c.box(int(m.x)-6,int(m.y)-2,12,2,Color("7a2c24"))
			for q in 4: c.root(m+Vector2(-9+q*6,-14),PI/2,18,1.6,ROOT,.3,0)
		5:
			for q in 5: c.root(m+Vector2(-4+q*2,-17),PI/2+(q-2)*.42,30,3.4,ROOT,.22,1)
		10:
			# A niche with a candle and a small Buddha.
			c.poly([m+Vector2(-13,15),m+Vector2(-13,-5),m+Vector2(-7,-14),m+Vector2(7,-14),m+Vector2(13,-5),m+Vector2(13,15)],SLAB[1])
			c.poly([m+Vector2(-11,14),m+Vector2(-11,-4),m+Vector2(-6,-12),m+Vector2(6,-12),m+Vector2(11,-4),m+Vector2(11,14)],Color("17131d"))
			c.disc(m+Vector2(0,3),9,Color("3a2a26"))
			c.round_thing(m+Vector2(0,8),6,5.4,STONE.slice(2))
			c.round_thing(m+Vector2(0,0),3.2,3.4,STONE.slice(2))
			for q in [-9,8]:
				c.box(int(m.x)+q,int(m.y)+8,2,5,BONE[3])
				c.box(int(m.x)+q,int(m.y)+5,2,3,EMBER[3])
			c.box(int(m.x)-13,int(m.y)+14,27,2,SLAB[2])
		11:
			# The wheel of the law.
			for r in [12.0,9.5]: for q in 80: c.dot(m+Vector2.from_angle(TAU*q/80)*r,STONE[5] if q>30 and q<72 else STONE[1])
			for q in 8: c.line(m+Vector2.from_angle(TAU*q/8)*3,m+Vector2.from_angle(TAU*q/8)*12,STONE[5] if q>3 else STONE[1])
			c.stone(m,3,3,STONE.slice(1))
		12:
			# A dragon in relief.
			var last:=m+Vector2(-20,6)
			for q in 40:
				var at: Vector2=m+Vector2(-20+q,6*sin(q*.32))
				c.stroke(last,at,2.6-q*.03,2.6-q*.03,STONE[4])
				if q%3==0: c.dot(at+Vector2(0,-3),STONE[5])
				c.dot(at+Vector2(0,3),STONE[0])
				last=at
			c.stone(last+Vector2(2,-1),4.4,3.6,STONE.slice(2))
			c.dot(last+Vector2(3,-2),Color("f4a85b"))
			c.line(last+Vector2(1,-4),last+Vector2(-4,-8),STONE[5])
		13:
			# A drain, and what grows in its water.
			c.box(int(m.x)-8,int(m.y)-9,16,12,STONE[0])
			for q in 4: c.box(int(m.x)-6+q*4,int(m.y)-9,1,12,STONE[4])
			for y in range(int(m.y)+3,c.h): c.box(int(m.x)-3+int(sin(y*.8)),y,6,1,Color(.46,.62,.72,.55))
			for q in 5: c.tuft(m+Vector2(-9+q*4.5,5+q%2*3),2.6,2.2,MOSS)
		14:
			c.line(m+Vector2(0,-8),m+Vector2(0,-4),Color("1a171e"))
			for q in 60: c.dot(m+Vector2(0,3)+Vector2.from_angle(TAU*q/60)*7,RUST[2] if q>30 and q<56 else RUST[1])
			for q in 60: c.dot(m+Vector2(0,3)+Vector2.from_angle(TAU*q/60)*6,RUST[1])
			c.stone(m+Vector2(0,-7),3,3,RUST)
		15:
			# A fern out of a crack.
			for q in 7:
				var way: float=-PI/2+(q-3)*.42
				for s in 13:
					var at: Vector2=m+Vector2(0,10)+Vector2.from_angle(way)*s+Vector2(0,s*s*.035)
					c.dot(at,MOSS[2])
					if s%2: for side in [-1,1]: c.dot(at+Vector2.from_angle(way+side*1.1)*(3.0-s*.18),MOSS[3])
		20:
			# The ribs of a boat.
			c.stroke(m+Vector2(-20,8),m+Vector2(20,9),2.2,2.2,WOOD[2])
			for q in 6: c.stroke(m+Vector2(-16+q*6.4,8),m+Vector2(-19+q*7.4,-9+absf(q-2.5)*2),1.6,1.0,WOOD[3 if q%2 else 2])
			c.line(m+Vector2(-20,6),m+Vector2(20,7),WOOD[4])
		21:
			# A drowned lantern that has not gone out.
			c.disc(m,13,Color(1,.7,.3,.10))
			c.disc(m,9.5,Color(1,.7,.3,.14))
			c.round_thing(m,6.4,8,[Color("7a3418"),Color("c4622a"),Color("f09a48"),Color("ffd894")])
			for y in range(-6,7,3): c.box(int(m.x)-5,int(m.y)+y,11,1,Color("6a2c16"))
			c.box(int(m.x)-4,int(m.y)-10,8,2,WOOD[1])
			c.box(int(m.x)-4,int(m.y)+8,8,2,WOOD[1])
		22:
			# What the cat of the village left.
			c.line(m+Vector2(-13,0),m+Vector2(12,0),BONE[2])
			for q in 7: for side in [-1,1]: c.line(m+Vector2(-9+q*3,0),m+Vector2(-11+q*3,side*(5-absf(q-2.5)*.7)),BONE[1 if side>0 else 2])
			c.round_thing(m+Vector2(-15,0),5,4,BONE)
			c.box(int(m.x)-17,int(m.y)-2,2,2,Color("14110c"))
			c.poly([m+Vector2(12,0),m+Vector2(18,-5),m+Vector2(18,5)],BONE[1])
		23:
			_jar(c,m+Vector2(-8,0),8,[Color("1c2a34"),Color("35505e"),Color("56788a"),Color("86aabc")])
			_jar(c,m+Vector2(10,3),6,CLAY)
		24:
			# A turtle, waiting for the rain.
			_hollow(c,18,10,Color("0c0b08"),MUD[5])
			c.round_thing(m+Vector2(1,2),10,6,[Color("23301f"),Color("3d5232"),Color("5c7846"),Color("86a060")])
			for q in 4: c.line(m+Vector2(-5+q*4,-2),m+Vector2(-6+q*4,5),Color("23301f"))
			c.round_thing(m+Vector2(-11,3),3,2.4,[Color("4a4a2c"),Color("77764a"),Color("9a9860")])
			c.dot(m+Vector2(-12,2),Color("0c0b08"))
		25:
			for q in 6: c.root(m+Vector2(-18+q*7,-17),PI/2+c.rng.randf_range(-.5,.5),30,3.0,[Color("0e0c08"),Color("2e2417"),Color("443522"),Color("5e4b31")],.3,1)
		30:
			# A warrior the glacier has kept.
			_ice_pocket(c,17,15)
			c.round_thing(m+Vector2(0,-2),7,6,[Color("1c2a3a"),Color("33475c"),Color("536c84"),Color("8aa6bc")])
			c.box(int(m.x)-9,int(m.y)+1,18,2,Color("33475c"))
			for side in [-1,1]: c.line(m+Vector2(side*3,-7),m+Vector2(side*8,-13),GOLD[2])
			c.box(int(m.x)-4,int(m.y)+3,8,5,Color("7f97a8"))
			for q in [-3,2]: c.box(int(m.x)+q,int(m.y)+4,2,1,Color("1c2a3a"))
		31:
			# The tusk of something that died before there were roads.
			for q in 34:
				var at: Vector2=m+Vector2(-16,8)+Vector2(q*.95,-15*sin(q*.075)+q*.12)
				c.disc(at,3.6-q*.09,BONE[2] if q%5 else BONE[1])
				c.dot(at+Vector2(-1,-2),BONE[3])
		32:
			_ice_pocket(c,18,10)
			for q in 2:
				var at: Vector2=m+Vector2(-6+q*11,-2+q*4)
				c.round_thing(at,5.4,2.6,[Color("4a6a86"),Color("e07a3a") if q else Color("7f9cb4"),Color("f6d8b0") if q else Color("c8dae6")])
				c.poly([at+Vector2(4,0),at+Vector2(8,-3),at+Vector2(8,3)],Color("7f9cb4"))
				c.dot(at+Vector2(-3,-1),Color("1a202a"))
		33:
			for q in 7:
				var way: float=-PI/2+(q-3)*.3
				var long: float=20.0-absf(q-3)*3.4
				var foot: Vector2=m+Vector2((q-3)*3.4,13)
				c.stroke(foot,foot+Vector2.from_angle(way)*long,2.2,.6,ICE[1+q%2])
				c.line(foot+Vector2(-1,0),foot+Vector2.from_angle(way)*long+Vector2(-1,0),ICE[4 if q%2 else 3])
		34: _blade(c,m+Vector2(8,-3),Vector2(-.95,.24),28)
		35:
			_hollow(c,20,12,Color("10161f"),SNOW[1])
			for q in 6: c.poly([m+Vector2(-15+q*6,-10),m+Vector2(-10+q*6,-10),m+Vector2(-12.6+q*6,-10+6+q%3*3)],ICE[2+q%2])
			# Two eyes.
			for q in [-2,3]: c.box(int(m.x)+q,int(m.y)+3,2,1,Color("ffe27a"))
		40:
			# A cellar window: somebody forgot the lamp.
			c.box(int(m.x)-13,int(m.y)-10,26,20,KEEP[5])
			c.box(int(m.x)-11,int(m.y)-8,22,16,EMBER[1])
			c.disc(m+Vector2(0,3),7,EMBER[2])
			c.disc(m+Vector2(0,4),4,EMBER[3])
			for q in 5: c.box(int(m.x)-10+q*5,int(m.y)-8,2,16,KEEP[0])
			c.box(int(m.x)-11,int(m.y)-1,22,1,KEEP[0])
		41:
			for q in 9:
				var at: Vector2=m+Vector2(-10+int(q%2),-16+q*4)
				for s in 14: c.dot(at+Vector2(cos(TAU*s/14)*(1.4 if q%2 else 2.6),sin(TAU*s/14)*2.8),RUST[2] if s>6 else RUST[1])
			for q in 7:
				var at: Vector2=m+Vector2(8+int(q%2),-16+q*4)
				for s in 14: c.dot(at+Vector2(cos(TAU*s/14)*(1.4 if q%2 else 2.6),sin(TAU*s/14)*2.8),RUST[1] if s>6 else RUST[0])
		42:
			# Where a cannonball went in.
			_hollow(c,12,11,Color("0c0808"),KEEP[5])
			for q in 9: c.line(m+Vector2.from_angle(TAU*q/9)*11,m+Vector2.from_angle(TAU*q/9+.2)*(15+q%3*4),KEEP[0])
			c.round_thing(m+Vector2(1,3),6,6,[Color("0c0a0c"),Color("26242a"),Color("4a474f"),Color("7c7884")])
		43:
			# The armour of somebody who held the wall: helmet, face guard, breastplate, shoulders.
			var red: Array=[Color("2a100c"),Color("5a1c14"),Color("8e2c1e"),Color("c04a30")]
			c.poly([m+Vector2(-8,-3),m+Vector2(8,-3),m+Vector2(6,12),m+Vector2(-6,12)],red[2])
			for side in [-1,1]:
				c.poly([m+Vector2(side*8,-4),m+Vector2(side*15,-1),m+Vector2(side*14,8),m+Vector2(side*9,5)],red[1 if side>0 else 2])
				for y in 3: c.line(m+Vector2(side*9,-1+y*3),m+Vector2(side*14,1+y*3),red[0])
			for y in range(0,12,3): c.box(int(m.x)-7,int(m.y)+y,15,1,red[0])
			for y in range(1,12,3): for x in range(-6,7,3): c.put(int(m.x)+x,int(m.y)+y,GOLD[2])
			c.round_thing(m+Vector2(0,-9),6,5,[Color("17141a"),Color("33303a"),Color("55515e"),Color("8a8694")])
			c.box(int(m.x)-9,int(m.y)-7,18,2,Color("33303a"))
			c.box(int(m.x)-3,int(m.y)-5,7,3,Color("0c0808"))
			for side in [-1,1]: c.line(m+Vector2(side*2,-13),m+Vector2(side*7,-17),GOLD[2])
		44:
			# The crest of the house of Kurogane.
			for r in [12.0,11.0]: for q in 90: c.dot(m+Vector2.from_angle(TAU*q/90)*r,COPING[4] if q>40 else COPING[2])
			for q in 3:
				var way: float=-PI/2+TAU*q/3
				c.poly([m,m+Vector2.from_angle(way-.5)*7,m+Vector2.from_angle(way)*10,m+Vector2.from_angle(way+.5)*7],COPING[3])
			c.disc(m,2,KEEP[0])
		_:
			# A beam that still glows from within.
			c.stroke(m+Vector2(-20,-6),m+Vector2(20,6),4.4,4.0,CHAR[2])
			c.line(m+Vector2(-20,-9),m+Vector2(20,2),CHAR[4])
			for q in 9: c.box(int(m.x)-17+q*4,int(m.y)-5+int(q*1.2),3,1,EMBER[2+q%2])

func _ice_pocket(c: Painter,rx: float,ry: float) -> void:
	var m:=Vector2(CELL)/2.0
	for y in c.h:
		for x in c.w:
			var far: float=Vector2((x-m.x)/rx,(y-m.y)/ry).length()+(c.chance(x/4,y/4,9)-.5)*.2
			if far<1.0: c.put(x,y,c.tone([Color("2c4d68"),Color("41708f"),Color("5d93b2")],.7-far*.4-(x-m.x+y-m.y)*.012,x,y,.6))
			elif far<1.12: c.put(x,y,ICE[3] if x+y<m.x+m.y else ICE[0])
	for k in 4: c.line(m+Vector2(-rx*.6+k*4,-ry*.5),m+Vector2(-rx*.3+k*4,-ry*.8),Color(1,1,1,.5))

# --- Ledges -----------------------------------------------------------------------------------------------------

func ledges() -> Painter:
	var wide: int=LEDGE.x+LEDGE.y+LEDGE.z
	var c:=Painter.new(wide,LEDGE_HIGH*LANDS.size(),61)
	c.wrap_x=false
	# Two poles of bamboo, tied with rope.
	for pole in 2:
		var ramp: Array=[Color("2e4a22"),Color("44702f"),Color("5f9440"),Color("86ba52"),Color("b6dc80"),Color("e2f6bc")] if pole==0 else [Color("243c1c"),Color("345626"),Color("47783a"),Color("5f9440"),Color("7fae4e"),Color("9cc968")]
		for y in 5:
			for x in wide:
				var b: float=[.98,.72,.56,.34,.08][y]+(c.chance(x/5,pole*9+y,4)-.5)*.14
				c.put(x,pole*5+y,c.tone(ramp,b,x,y,.3))
		for x in range(9+pole*7,wide,16):
			c.box(x,pole*5,1,5,ramp[0])
			c.box(x+1,pole*5,1,4,ramp[5])
	for x: int in [3,wide-7]:
		for y in 13:
			for k in 4: c.put(x+k,y-1,[Color("e8c88e"),Color("c9a46a"),Color("a8844e"),Color("7a5c34")][k] if (y+k)%4 else Color("6a4e2c"))
		c.box(x+1,12,1,5,Color("a8844e"))
		c.box(x+2,12,1,3,Color("7a5c34"))
	# A leaf that would not give up.
	for k in 3: c.line(Vector2(30+k*2,10),Vector2(27+k*3,14+k),TURF[3+k%2])
	# Lacquered beam with brass ends.
	var row: int=LEDGE_HIGH
	var lacquer: Array=[Color("4a1410"),Color("7a221a"),Color("a5322a"),Color("c8453a"),Color("e47a5c"),Color("f6c8a0")]
	for y in 11:
		for x in wide:
			var b: float=[1.0,.76,.60,.56,.54,.50,.44,.36,.2,.1,.02][y]+(c.chance(x/7,y/2,14)-.5)*.1
			c.put(x,row+y,c.tone(lacquer,b,x,y,.3))
	for x in range(LEDGE.x,LEDGE.x+LEDGE.y,16):
		# A carved cloud every few hands.
		for q in 5: c.put(x+4+q,row+5+(q%2),lacquer[4])
		for q in 3: c.put(x+5+q,row+7,lacquer[1])
	for side in 2:
		for x in 6:
			for y in 11:
				var xx: int=x if side==0 else wide-1-x
				c.put(xx,row+y,GOLD[[3,2,2,1,1,0][x]] if y>0 and y<10 else GOLD[1])
		c.box(2 if side==0 else wide-4,row+4,2,3,GOLD[0])
	c.box(LEDGE.x,row+11,LEDGE.y,2,Color(0,0,0,.35))
	# Boards of a pier, tarred underneath.
	row=LEDGE_HIGH*2
	for x in range(0,wide,8):
		var bright: float=.42+c.chance(x,0,24)*.3
		for xx in 7:
			for y in 8:
				var b: float=bright+(.34 if y==0 else 0.0)-(.2 if xx==6 else 0.0)-(.22 if y>6 else 0.0)+(c.chance(x+xx,y/3,25)-.5)*.2
				c.put(x+xx,row+y,c.tone(WOOD,b,xx,y,.3))
		c.put(x+3,row+2,WOOD[0])
	c.box(0,row+8,wide,3,WOOD[1])
	c.box(0,row+8,wide,1,WOOD[0])
	for x: int in [4,wide-8]: c.box(x,row+8,4,LEDGE_HIGH-9,WOOD[1])
	for k in 9:
		var x: int=LEDGE.x+k*7
		for y in 3+int(c.chance(k,3,26)*7.0): c.put(x,row+11+y,MARSH[2+k%2])
	# Ice on a frozen beam.
	row=LEDGE_HIGH*3
	for x in wide:
		var drip: int=int(c.noise(x,0,24,1,34)*3.0)
		for y in 11:
			var b: float=.62-y*.06+(c.chance(x/3,y/3,33)-.5)*.2+(.2 if posmod(x+y,17)<2 else 0.0)
			c.put(x,row+y,c.tone(ICE,b,x,y,.5))
		for y in 3+drip: c.put(x,row+y,SNOW[4] if y<2 else SNOW[2 if y==2+drip else 3])
	for x in range(3,wide-2,5):
		var long: int=2+int(c.chance(x,1,35)*9.0)
		for y in long:
			c.put(x,row+11+y,ICE[3])
			if y<long*.6: c.put(x+1,row+11+y,ICE[1])
	# A charred beam with fire in its grain.
	row=LEDGE_HIGH*4
	for y in 11:
		for x in wide:
			var b: float=[.98,.7,.5,.46,.42,.4,.36,.3,.22,.12,.02][y]+(c.chance(x/6,y,44)-.5)*.26
			c.put(x,row+y,c.tone(CHAR,b,x,y,.3))
	for x in range(5,wide-6,11):
		var y: int=3+c.rng.randi()%4
		for q in c.rng.randi_range(3,7):
			c.put(x+q,row+y+(q/3)%2,EMBER[2 if q%3 else 3])
			c.put(x+q,row+y+1+(q/3)%2,EMBER[0])
	for x: int in [2,wide-6]:
		for y in 11: c.box(x,row+y,4,1,Color("4a4a52") if y%5 else Color("7c7c88"))
	return c

# --- Floors that will not hold ----

const BROKEN:=Vector2i(64,14)

func broken() -> Painter:
	var sheet:=Painter.new(BROKEN.x,BROKEN.y*(LANDS.size()+1),62)
	for land in LANDS.size():
		var c:=Painter.new(BROKEN.x,BROKEN.y,6200+land)
		for x in c.w:
			# The lower edge is eaten away.
			var high: int=12-int(c.clouds_of(x,0,16,1,5)*5.0)
			for y in high:
				var b: float=.62-y*.045+(c.chance(x/3,y,7)-.5)*.3
				match land:
					0:
						# Rotten poles: grey-green, split along the grain.
						b=[.9,.66,.5,.3,.05,.0,.8,.6,.44,.24,.04,.0][y]+(c.chance(x/5,y/6,7)-.5)*.3
						c.put(x,y,c.tone([Color("1c2010"),Color("3a4422"),Color("5c6b35"),Color("7d8a48"),Color("a9ae6a")],b,x,y,.4))
					1: c.put(x,y,c.tone(STONE,b+(.3 if y==0 else 0.0),x,y,.4))
					2:
						b=.5+c.chance(x/8,0,8)*.24-(.4 if x%8==7 else 0.0)-y*.03+(.3 if y==0 else 0.0)
						c.put(x,y,c.tone([Color("17100a"),Color("2c2115"),Color("453420"),Color("5f4a2c"),Color("86703f")],b,x,y,.4))
					3: c.put(x,y,Color(c.tone(ICE,.9-y*.06+(.3 if y==0 else 0.0)-(.2 if (x+y)%19<3 else 0.0),x,y,.5),.82))
					_: c.put(x,y,c.tone(CHAR,b-.06+(.3 if y==0 else 0.0),x,y,.4))
		if land==0: for x in range(6,c.w,21): c.box(x,0,2,11,Color("1c2010"))
		if land==2: for k in 9: c.put(c.rng.randi()%c.w,1+c.rng.randi()%6,Color("0c0a08"))
		sheet.img.blit_rect(c.img,Rect2i(Vector2i.ZERO,BROKEN),Vector2i(0,land*BROKEN.y))
	# The cracks: every floor breaks along the same lines.
	for k in 4:
		var at:=Vector2(8+k*16,LANDS.size()*BROKEN.y)
		for y in 11:
			at+=Vector2(sheet.rng.randi_range(-1,1),1)
			sheet.put(int(at.x),int(at.y),Color.WHITE)
			if y in [3,6]:
				var way: int=1 if (k+y)%2 else -1
				for q in sheet.rng.randi_range(3,6): sheet.put(int(at.x)+way*(q+1),int(at.y)+q/3,Color(1,1,1,.8))
	return sheet

func lantern() -> Painter:
	var c:=Painter.new(34,46,63)
	c.wrap_x=false
	var paper: Array=[Color("6a2014"),Color("a8341f"),Color("d8462f"),Color("ef6a3a"),Color("ff9a50"),Color("ffcf86")]
	var m:=Vector2(16.5,20)
	for y in range(-14,15):
		var half: float=13.0*sqrt(1.0-pow(y/17.0,2.0))
		for x in range(int(-half),int(half)+1):
			# Lit from within, darker at the rims; a rib every four dots.
			var far: float=Vector2(x/half,y/16.0).length()
			var b: float=1.02-far*.86-(.26 if posmod(y,4)==0 else 0.0)+(.06 if posmod(y,4)==1 else 0.0)
			c.put(int(m.x)+x,int(m.y)+y,c.tone(paper,b,x+20,y+20,.6))
	# 灯, the light.
	for stroke: Array in [[-6,-6,-6,-3],[-3,-7,-4,-4],[-5,-4,-5,1],[-5,0,-7,6],[-5,1,-3,5],[0,-6,7,-6],[4,-6,4,6],[4,6,2,5]]:
		c.line(m+Vector2(stroke[0],stroke[1]),m+Vector2(stroke[2],stroke[3]),Color("3a1008"))
	for end: Array in [[-17,8],[14,8]]:
		c.box(int(m.x)-end[1],int(m.y)+end[0],end[1]*2+1,3,WOOD[1])
		c.box(int(m.x)-end[1],int(m.y)+end[0],end[1]*2+1,1,GOLD[1])
	c.box(int(m.x),0,1,3,Color("c9a46a"))
	for k in 5: c.line(m+Vector2(k-2,17),m+Vector2(k-2,22+k%2*3),GOLD[1+k%2])
	return c

# --- Wooden floors ------------------------------------------------------------------------------------------------

## Two floors above each other, each 128 by 96: boards, the beam under them, foundation stones, and the
## dark below the house. They repeat to the side.
func floors() -> Painter:
	var sheet:=Painter.new(128,192,71)
	for burnt in 2:
		var c:=Painter.new(128,96,7100+burnt)
		var wood: Array=CHAR if burnt else WOOD
		c.img.fill(Color("120c08") if not burnt else Color("0e0807"))
		# The dark below, with what is stored there.
		for y in range(18,96):
			for x in 128: if c.noise(x,y,8,6,3)>.58: c.put(x,y,Color("1a120c") if not burnt else Color("170d0a"))
		for x in [10,74]:
			for y in range(16,96):
				for k in 8: c.put(x+k,y,c.tone(wood.slice(0,4),.8-k*.1+(c.chance(k,y/6,5)-.5)*.3,k,y,.3))
			c.stone(Vector2(x+4,88),9,6,STONE if not burnt else KEEP,Color(0,0,0,.6))
		if not burnt: for k in 3: c.line(Vector2(18,18),Vector2(18+k*5,18+13-k*3),Color(1,1,1,.12))
		else: for k in 24: c.put(20+c.rng.randi()%100,30+c.rng.randi()%60,EMBER[1+k%2])
		# The long beam, and the ends of the joists.
		for y in range(9,16):
			for x in 128: c.put(x,y,c.tone(wood.slice(0,4),.9-(y-9)*.14+(c.chance(x/9,y,6)-.5)*.2,x,y,.3))
		for x in range(4,128,21):
			c.box(x,9,7,5,wood[2])
			c.box(x,9,7,1,wood[4])
			c.box(x+1,11,5,1,wood[1])
		# The boards.
		var x: int=0
		while x<128:
			var wide: int=mini(c.rng.randi_range(18,34),128-x)
			if 128-x-wide<10: wide=128-x
			var bright: float=c.rng.randf_range(.46,.64)
			for xx in wide:
				for y in 8:
					var b: float=bright+(.36 if y==0 else 0.0)-(.26 if y==7 else 0.0)+(c.chance((x+xx)/8,y,16)-.5)*.24
					if xx==0: b=0.0
					c.put(x+xx,y,c.tone(wood,b,xx,y,.3))
			c.put(x+2,3,wood[0])
			c.put(x+wide-2,3,wood[0])
			if burnt and c.rng.randf()<.6:
				for q in c.rng.randi_range(4,10): c.put(x+4+q,2+(q/4)%2,EMBER[2 if q%4 else 3])
			x+=wide
		c.box(0,8,128,1,Color(0,0,0,.6))
		sheet.img.blit_rect(c.img,Rect2i(0,0,128,96),Vector2i(0,burnt*96))
	return sheet

## What is kept below a floor: whole houses in the first row, burnt ones in the second. Every thing
## stands on the lower edge of its cell.
func cellar() -> Painter:
	var sheet:=Painter.new(CELL.x*BURIED,CELL.y*2,91)
	sheet.wrap_x=false
	for burnt in 2:
		for k in BURIED:
			var c:=Painter.new(CELL.x,CELL.y,9100+burnt*10+k)
			c.wrap_x=false
			_store(c,burnt*10+k)
			sheet.img.blit_rect(c.img,Rect2i(Vector2i.ZERO,CELL),Vector2i(k*CELL.x,burnt*CELL.y))
	return sheet

func _barrel(c: Painter,x: int,wide: int,high: int,wood: Array,hoop: Color) -> void:
	var top: int=CELL.y-high
	for xx in wide:
		for yy in high: c.put(x+xx,top+yy,c.tone(wood,.72-absf(xx-wide*.35)/wide*.8-(.2 if xx%4==3 else 0.0),xx,yy,.3))
	for y in [0,int(high*.34),int(high*.68),high-2]: c.box(x,top+y,wide,1,hoop)
	c.box(x+1,top-1,wide-2,1,wood[4])

func _store(c: Painter,kind: int) -> void:
	var foot: int=CELL.y
	match kind:
		0:
			for k in 3: _barrel(c,2+k*16,14,20-k*2,WOOD,Color("b99a5a"))
			c.box(6,foot-15,6,6,BONE[3])
			c.box(8,foot-14,2,4,Color("7a221a"))
		1:
			c.line(Vector2(14,2),Vector2(25,foot-8),WOOD[4])
			for k in 8: c.line(Vector2(25,foot-9),Vector2(20+k*2,foot-1),Color("8a7a4a") if k%2 else Color("6e6038"))
			_barrel(c,34,12,10,WOOD,RUST[2])
		2:
			# Somebody watches.
			c.round_thing(Vector2(26,foot-6),9,6,[Color("0c0806"),Color("17100c"),Color("211812")])
			c.round_thing(Vector2(18,foot-11),5,4.4,[Color("0c0806"),Color("17100c"),Color("211812")])
			for k in [14,20]: c.poly([Vector2(k-1,foot-13),Vector2(k+.5,foot-18),Vector2(k+2,foot-13)],Color("17100c"))
			for k in [15,19]: c.box(k,foot-12,2,1,Color("e8d46a"))
			c.stroke(Vector2(34,foot-4),Vector2(41,foot-10),1.6,1,Color("17100c"))
		3:
			c.box(8,foot-15,34,15,WOOD[2])
			c.box(8,foot-15,34,1,WOOD[5])
			c.box(8,foot-10,34,1,WOOD[0])
			for x in [8,24,40]: c.box(x,foot-15,2,15,RUST[1])
			c.box(23,foot-12,4,5,GOLD[2])
			c.put(24,foot-10,GOLD[0])
		4:
			# Bales of rice.
			for k in 3:
				var at:=Vector2(12+k*13 if k<2 else 18.5,foot-6 if k<2 else foot-15)
				c.round_thing(at,7.5,6,[Color("5a4726"),Color("8a7040"),Color("b3965a"),Color("d6bd80")])
				for q in [-4,0,4]: c.box(int(at.x)+q,int(at.y)-5,1,10,Color("6a5430"))
		5:
			# An umbrella that waits for the rain.
			c.line(Vector2(10,foot-1),Vector2(38,foot-20),WOOD[4])
			for k in 5: c.stroke(Vector2(34,foot-17),Vector2(17+k*1.6,foot-10+k*1.6),1.0,1.4,Color("8e2c1e") if k%2 else Color("b8493a"))
			for k in 3: c.round_thing(Vector2(44,foot-3-k*4),4,2,[Color("26323a"),Color("4a5e68"),Color("7f98a2")])
		10:
			c.stroke(Vector2(6,foot-2),Vector2(44,foot-26),3,3,CHAR[2])
			for k in 9: c.box(9+k*4,foot-5-int(k*2.5),2,1,EMBER[2+k%2])
		11:
			for x in range(4,48): c.box(x,foot-int(6*sin(PI*(x-4)/44)+3*c.noise(x,0,12,1,8)),1,12,Color("2c2422") if (x*7)%5 else Color("453834"))
			c.round_thing(Vector2(24,foot-9),6,5,[Color("17141a"),Color("33303a"),Color("55515e"),Color("8a8694")])
			c.box(15,foot-7,18,2,Color("33303a"))
		12:
			for x in range(8,44):
				for y in int(7*sin(PI*(x-8)/36)*(.6+.4*c.chance(x,0,5))): c.put(x,foot-1-y,EMBER[clampi(3-y/2+int(c.chance(x,y,6)*1.6)-1,0,4)])
			c.disc(Vector2(26,foot-6),14,Color(1,.42,.1,.10))
		13:
			_barrel(c,6,14,17,CHAR,RUST[1])
			c.poly([Vector2(26,foot),Vector2(29,foot-9),Vector2(33,foot-4),Vector2(37,foot-11),Vector2(42,foot)],CHAR[2])
			for k in 5: c.box(28+k*3,foot-3-k%2*2,2,1,EMBER[1+k%2])
		14:
			for k in 3:
				var x: int=8+k*15
				c.round_thing(Vector2(x+4,foot-3),4,2.6,[Color("0a0606"),Color("140c0a"),Color("1e1411")])
				c.line(Vector2(x+8,foot-2),Vector2(x+13,foot-1),Color("1e1411"))
				c.put(x+1,foot-4,Color("ff6b1b"))
		_:
			for k in 11: for q in 14: c.dot(Vector2(20+k%2,3+k*3.2)+Vector2(cos(TAU*q/14)*(1.4 if k%2 else 2.6),sin(TAU*q/14)*2.4),RUST[2] if q>6 else RUST[1])
			c.poly([Vector2(17,foot),Vector2(25,foot),Vector2(24,foot-3),Vector2(18,foot-3)],RUST[1])

# --- The dark that grows with the depth ------------------------------------------------------------------------------

## White dots that become thicker from the top (none) to the bottom (all): laid over the ground in the
## colour of its depth.
func shade() -> Painter:
	var c:=Painter.new(4,48,81)
	for y in c.h:
		for x in c.w:
			var steps: float=float(y)/(c.h-1)*3.0
			var full: int=int(steps)
			var rest: float=steps-full
			var alpha: float=(full+(1.0 if rest>c.dither(x,y) else 0.0))/3.0
			c.img.set_pixel(x,y,Color(1,1,1,alpha))
	return c
