class_name NightSky
extends RefCounted
## The ten places of the night parade: their colours, what stands behind the duel, and what drifts
## in front of it. Background and Foreground hand their batch and their small helpers over to this
## script, so nothing here is a node of its own. Free of autoload names, like RoninWorld.
## The pictures are painted by tools/generate_night_art.gd; the arenas also borrow layers of the lands
## (Background.ART) and lay them in their own colours.
const ART: Dictionary={
	"moon_big":preload("res://art/night/moon_big.png"),"aurora":preload("res://art/night/aurora.png"),"lamp":preload("res://art/night/lamp.png"),"ghost":preload("res://art/night/ghost.png"),"parade":preload("res://art/night/parade.png"),
	"kettle_house":preload("res://art/night/kettle_house.png"),"fox_hill":preload("res://art/night/fox_hill.png"),"fox_gates":preload("res://art/night/fox_gates.png"),
	"storm_clouds":preload("res://art/night/storm_clouds.png"),"storm_peaks":preload("res://art/night/storm_peaks.png"),"storm_halls":preload("res://art/night/storm_halls.png"),
	"pit_wall":preload("res://art/night/pit_wall.png"),"pit_props":preload("res://art/night/pit_props.png"),
	"sea_wrecks":preload("res://art/night/sea_wrecks.png"),"sea_waves":preload("res://art/night/sea_waves.png"),
	"inn_paper":preload("res://art/night/inn_paper.png"),"inn_frame":preload("res://art/night/inn_frame.png"),"quarry_wall":preload("res://art/night/quarry_wall.png"),
	"field_moon":preload("res://art/night/field_moon.png"),"field_hills":preload("res://art/night/field_hills.png"),"field_grass":preload("res://art/night/field_grass.png"),
	"dead_hills":preload("res://art/night/dead_hills.png"),"dead_field":preload("res://art/night/dead_field.png"),
	"city_far":preload("res://art/night/city_far.png"),"city_near":preload("res://art/night/city_near.png"),
	"mirror_moon":preload("res://art/night/mirror_moon.png"),"mirror_hills":preload("res://art/night/mirror_hills.png"),"mirror_gate":preload("res://art/night/mirror_gate.png"),"mirror_torii":preload("res://art/night/mirror_torii.png")}
const NONE:=Color(0,0,0,0)

## What changes against the region by day. `tint` lies over the ground and the scenery of the room.
const COLOURS: Dictionary={
	"kettle_hollow":{"sky_top":Color("0a1520"),"sky_bottom":Color("2e5552"),"far":Color("21403e"),"mid":Color("17302c"),"near":Color("0b1a18"),"fog":Color("8fbcae"),"accent":Color("ffb35a"),"edge":Color("b7cf93"),"dark":Color("081110"),"tint":Color(.62,.72,.80),"duel":"parade"},
	"fox_shrine":{"sky_top":Color("120c26"),"sky_bottom":Color("6b3355"),"far":Color("4a2748"),"mid":Color("301838"),"near":Color("180c22"),"fog":Color("d9a8cc"),"accent":Color("ff9a6a"),"edge":Color("e7b6a0"),"dark":Color("0f0818"),"tint":Color(.74,.62,.80),"duel":"parade"},
	"thunder_terrace":{"sky_top":Color("0c0f1a"),"sky_bottom":Color("414a68"),"far":Color("2d3450"),"mid":Color("20263c"),"near":Color("121626"),"fog":Color("a3adc8"),"accent":Color("ffe27a"),"edge":Color("c9cfe0"),"dark":Color("0b0d17"),"tint":Color(.66,.70,.86),"duel":"parade"},
	"centipede_pit":{"sky_top":Color("0b0708"),"sky_bottom":Color("33201a"),"far":Color("2a1a16"),"mid":Color("1d1210"),"near":Color("100a09"),"fog":Color("a8805e"),"accent":Color("ffb050"),"edge":Color("d8b48a"),"dark":Color("0a0606"),"tint":Color(.76,.66,.60),"duel":"parade"},
	"black_shallows":{"sky_top":Color("04060d"),"sky_bottom":Color("1b2b42"),"far":Color("142137"),"mid":Color("0d1727"),"near":Color("070d18"),"fog":Color("7f9bbd"),"accent":Color("ffc06a"),"edge":Color("a9c1da"),"dark":Color("04070d"),"tint":Color(.60,.70,.86),"duel":"parade"},
	"quiet_inn":{"sky_top":Color("1a100c"),"sky_bottom":Color("3a2418"),"far":Color("4a2f1f"),"mid":Color("2c1a12"),"near":Color("180e0a"),"fog":Color("e0b07a"),"accent":Color("ffc67a"),"edge":Color("e8c38e"),"dark":Color("120a07"),"tint":Color(.92,.80,.72),"duel":"parade"},
	"ape_quarry":{"sky_top":Color("081226"),"sky_bottom":Color("456a8e"),"far":Color("5b7ba0"),"mid":Color("3c5676"),"near":Color("1f3049"),"fog":Color("cfe3f2"),"accent":Color("8ff0d0"),"edge":Color("dfeefa"),"dark":Color("0d1828"),"tint":Color(.64,.76,.94),"duel":"parade"},
	"moon_field":{"sky_top":Color("070b1e"),"sky_bottom":Color("36457a"),"far":Color("2c3963"),"mid":Color("1e2848"),"near":Color("10162c"),"fog":Color("b7c3e8"),"accent":Color("fff0c0"),"edge":Color("dfe5fb"),"dark":Color("090d1c"),"tint":Color(.66,.72,.96),"duel":"parade"},
	"unburied_field":{"sky_top":Color("0f0509"),"sky_bottom":Color("5a1d1c"),"far":Color("3b1518"),"mid":Color("260d11"),"near":Color("13070a"),"fog":Color("c98a78"),"accent":Color("ff6a4a"),"edge":Color("d8a48e"),"dark":Color("0d0507"),"tint":Color(.78,.62,.64),"duel":"parade"},
	"last_lantern":{"sky_top":Color("070714"),"sky_bottom":Color("35214e"),"far":Color("2a1d42"),"mid":Color("1c1430"),"near":Color("0e0a1c"),"fog":Color("b79ad0"),"accent":Color("ffc46a"),"edge":Color("e8cfa6"),"dark":Color("090714"),"tint":Color(.74,.68,.90),"duel":"parade"}}

static func paint(sky: Node2D,view: String,p: Dictionary) -> void:
	sky._sky(p.sky_top,p.sky_bottom)
	match view:
		"kettle_hollow": _kettle_hollow(sky,p)
		"fox_shrine": _fox_shrine(sky,p)
		"thunder_terrace": _thunder_terrace(sky,p)
		"centipede_pit": _centipede_pit(sky,p)
		"black_shallows": _black_shallows(sky,p)
		"quiet_inn": _quiet_inn(sky,p)
		"ape_quarry": _ape_quarry(sky,p)
		"moon_field": _moon_field(sky,p)
		"unburied_field": _unburied_field(sky,p)
		"last_lantern": _last_lantern(sky,p)

# --- Small helpers -----------------------------------------------------------------------------
static func _stars(sky: Node2D,count: int,deep: float,strength: float=.55) -> void:
	for i in count:
		var at:=Vector2(fposmod(sky._hash(i)*1300-sky.scroll.x*.01,1290),sky._hash(i+90)*deep).round()
		batch_rect(sky,at.x,at.y,2 if i%7==0 else 1,2 if i%7==0 else 1,Color(1,1,1,strength*(.35+.65*absf(sin(sky.time*.9+i*1.7)))))

static func batch_rect(sky: Node2D,x: float,y: float,w: float,h: float,colour: Color) -> void:
	sky.batch.rect(Rect2(x,y,w,h),colour)

## A layer of a duel's stage: `centre` is the column of the picture in the middle of the screen.
static func _stage(sky: Node2D,id: String,factor: float,top: float,centre: float,fill: Color=NONE,colour: Color=Color.WHITE) -> void:
	sky._layer(id,factor,top,fill,0.0,colour,-1.0,centre)

static func _spot(sky: Node2D,id: String,factor: float,top: float,centre: float,dot: Vector2) -> Array[Vector2]:
	return sky._in_layer(id,factor,top,dot,-1.0,centre)

## One curtain of the northern lights: it wanders sideways while its hem rises and falls.
static func _curtain(sky: Node2D,y: float,colour: Color,drift: float,phase: float) -> void:
	sky._flush()
	var size: Vector2=ART.aurora.get_size()
	var from: float=(sky.time*drift+sky.scroll.x*.02)/sky.DOT+phase*90.0
	var points:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var colours:=PackedColorArray()
	var triangles:=PackedInt32Array()
	for k in 42:
		var x: float=k*32.0-16.0
		var lift: float=sin(x*.006+sky.time*.22+phase)*30.0+sin(x*.017-sky.time*.16)*11.0
		points.append(Vector2(x,y+lift))
		points.append(Vector2(x,y+lift+size.y*sky.DOT))
		uvs.append(Vector2((from+x/sky.DOT)/size.x,0))
		uvs.append(Vector2((from+x/sky.DOT)/size.x,1))
		var beat: float=.65+.35*sin(sky.time*.5+x*.008+phase*2.0)
		for q in 2: colours.append(Color(colour,colour.a*beat))
		if k>0: triangles.append_array(PackedInt32Array([k*2-2,k*2,k*2-1,k*2-1,k*2,k*2+1]))
	RenderingServer.canvas_item_add_triangle_array(sky.get_canvas_item(),triangles,points,colours,uvs,PackedInt32Array(),PackedFloat32Array(),ART.aurora.get_rid())

## A picture that covers the screen like wallpaper, in both directions.
static func _wall(sky: Node2D,id: String,factor: float,rows: float) -> void:
	sky._flush()
	var from:=Vector2(roundf((sky.scroll.x-sky.ARENA_MIDDLE)*factor)/sky.DOT,rows+roundf((sky.scroll.y-500.0)*factor*.7)/sky.DOT)
	sky.draw_texture_rect_region(ART[id],Rect2(Vector2.ZERO,sky.SCREEN),Rect2(from,sky.SCREEN/sky.DOT))

static func _big_moon(sky: Node2D,at: Vector2,colour: Color,halo: float) -> void:
	sky._glow(at,halo,Color(colour,.55))
	var size: Vector2=ART.moon_big.get_size()*sky.DOT
	sky.draw_texture_rect(ART.moon_big,Rect2((at-size*.5).round(),size),false,colour)

## A paper lantern that hangs in the air, and its light. `size` 1 is 44 pixels wide.
static func _lamp(sky: Node2D,at: Vector2,size: float,light: Color,flicker: float=0.0) -> void:
	var beat: float=.8+.2*sin(sky.time*3.1+flicker)
	sky._glow(at,84*size,Color(light,.34*beat))
	var area: Vector2=ART.lamp.get_size()*sky.DOT*size
	sky.draw_texture_rect(ART.lamp,Rect2((at-area*.5).round(),area),false)

## A flame without wood: the light of a fox, or of somebody nobody buried. `size` 1 is 48 pixels wide.
static func _ghost_fire(sky: Node2D,at: Vector2,size: float,colour: Color,n: int) -> void:
	sky._glow(at,62*size,Color(colour,.42+.08*sin(sky.time*4.0+n)))
	var frame: int=int(sky.time*11.0+n*3)%8
	sky.draw_texture_rect_region(ART.ghost,Rect2((at-Vector2(24,50)*size).round(),Vector2(48,72)*size),Rect2(frame*24,0,24,36),colour)
	sky._glow(at+Vector2(0,2)*size,13*size,Color(1,1,1,.95))

static func _wisps(sky: Node2D,y: float,rows: int,gap: float,colour: Color,strength: float) -> void:
	for k in rows: sky._mist(y+k*gap+sky._py(.1),20,7+k*3,Color(colour,strength))

# --- The ten places ----------------------------------------------------------------------------
## A tea house deep in the bamboo, with something on its fire.
static func _kettle_hollow(sky: Node2D,p: Dictionary) -> void:
	_stars(sky,40,300)
	var moon:=Vector2(985-sky.scroll.x*.02,150+sky._py(.02))
	sky._glow(moon,200,Color("f4ecc4",.5))
	sky._moon(moon,1.0,Color("fff2cc"))
	sky._layer("bamboo_clouds",.012,84,NONE,3.0,Color(.34,.50,.54,.9))
	var far:=Color(.19,.31,.33)
	sky._layer("bamboo_far",.03,200,Color("b7d8b3")*far,0.0,far)
	sky._layer("bamboo_grove",.11,0,NONE,0.0,Color(.36,.50,.55),0.0)
	_wisps(sky,420,3,34,p.fog,.07)
	_stage(sky,"kettle_house",.2,194,560,Color("0c1e1a"))
	for lamp: Vector2 in [Vector2(430,110),Vector2(594,110),Vector2(330,135),Vector2(944,137)]:
		for at in _spot(sky,"kettle_house",.2,194,560,lamp): sky._glow(at,60,Color(p.accent,.36+.06*sin(sky.time*3.1+lamp.x)))
	for at in _spot(sky,"kettle_house",.2,194,560,Vector2(512,128)): sky._glow(at,250,Color(p.accent,.16+.02*sin(sky.time*2.3)))
	for at in _spot(sky,"kettle_house",.2,194,560,Vector2(664,155)):
		# The fire under the kettle, the steam from its spout, the smoke from the roof.
		sky._glow(at+Vector2(0,-20),92,Color("ff8b3e",.5+.08*sin(sky.time*7.0)))
		sky._flame(at,.62,.2)
		for k in 7:
			var rise: float=fposmod(sky.time*.34+k/7.0,1.0)
			sky.batch.circle(at+Vector2(37+rise*22+sin(rise*7.0+k)*4,-64-rise*58),3+rise*9,Color(.86,.95,.92,.26*(1.0-rise)))
		for k in 9:
			var rise: float=fposmod(sky.time*.10+k/9.0,1.0)
			sky.batch.circle(at+Vector2(-304+sin(rise*7.0+k)*12+rise*46,-240-rise*170),9+rise*26,Color(p.fog,.12*(1.0-rise)))
	for i in 18:
		var glow: float=.5+.5*sin(sky.time*3+i*2.1)
		sky.batch.rect(Rect2(sky._px(i*97,.25,1400,60)+sin(sky.time*.7+i)*14,360+sky._hash(i+3)*220+cos(sky.time*.9+i*1.7)*10,2,2),Color(p.accent,.3+.6*glow))
	sky._layer("bamboo_near",.38,0,NONE,0.0,Color(.50,.66,.76),0.0)

## A hundred red gates in a row, and nine fires between them.
static func _fox_shrine(sky: Node2D,p: Dictionary) -> void:
	_stars(sky,46,280)
	sky._layer("temple_clouds",.014,70,NONE,4.0,Color(.50,.34,.60,.85))
	_stage(sky,"fox_hill",.06,150,500,Color("2a1536"))
	_wisps(sky,440,2,40,p.fog,.07)
	for at in _spot(sky,"fox_gates",.1,6,480,Vector2(480,206)):
		# Somebody waits with a light at the end of the way.
		sky._glow(at,230,Color(p.accent,.55+.05*sin(sky.time*1.7)))
		sky._glow(at,70,Color("ffe6b8",.8))
	_stage(sky,"fox_gates",.1,6,480)
	for side: float in [-1.0,1.0]:
		for at in _spot(sky,"fox_gates",.1,6,480,Vector2(456+side*232,218)): sky._glow(at,86,Color(p.accent,.42+.06*sin(sky.time*3.0+side)))
	var middle:=Vector2(660-(sky.scroll.x-950)*.1,390+sky._py(.08))
	for i in 9:
		var turn: float=PI*1.06+i*(PI*.88/8.0)
		var at:=middle+Vector2(cos(turn)*(342+18*sin(sky.time*.5+i)),sin(turn)*196+14+sin(sky.time*1.1+i*1.3)*9)
		_ghost_fire(sky,at,.62,Color("8fd8ff") if i%2 else Color("c9a0ff"),i)
	_wisps(sky,500,2,34,p.fog,.07)

## Above the temple, inside the storm.
static func _thunder_terrace(sky: Node2D,p: Dictionary) -> void:
	# Now and then lightning walks behind the clouds, far away and without a sound.
	var round_time: float=fposmod(sky.time,6.4)
	var struck: float=maxf(0.0,1.0-absf(round_time-.22)*4.2) if round_time<.5 else maxf(0.0,.7-absf(round_time-.72)*4.0) if round_time<1.0 else 0.0
	var number: int=int(sky.time/6.4)
	var place: float=180+900*sky._hash(number+4)
	var lit: Color=Color.WHITE.lerp(Color(1.7,1.7,1.5),struck)
	sky._layer("storm_clouds",.010,-70,NONE,6.0,Color(.84,.88,1.0)*lit)
	if struck>0:
		sky._glow(Vector2(place,230),420,Color(p.accent,.5*struck))
		var from:=Vector2(place,96)
		for k in 9:
			var to:=from+Vector2((sky._hash(k+number*7)-.5)*76,36)
			sky.batch.poly(PackedVector2Array([from+Vector2(-2,0),from+Vector2(2,0),to+Vector2(2,1),to+Vector2(-2,1)]),Color(1,1,.88,.85*struck))
			if k%3==1:
				# A branch that dies away.
				var side: float=-1.0 if sky._hash(k+number)<.5 else 1.0
				sky.batch.poly(PackedVector2Array([to,to+Vector2(3,1),to+Vector2(side*38,44)]),Color(1,1,.88,.5*struck))
			from=to
	sky._layer("storm_clouds",.024,14,NONE,15.0,Color(.70,.74,.90)*lit,-1.0,700)
	_stage(sky,"storm_peaks",.04,96,330,Color("2d3450"),Color.WHITE.lerp(Color(1.35,1.35,1.25),struck))
	_wisps(sky,410,2,44,p.fog,.08)
	_stage(sky,"storm_halls",.16,234,560,Color("121626"),Color.WHITE.lerp(Color(1.25,1.25,1.2),struck))
	for lamp: int in [184,392,720,980]:
		for at in _spot(sky,"storm_halls",.16,234,560,Vector2(lamp,116)): sky._glow(at,54,Color(p.accent,.34+.05*sin(sky.time*3.4+lamp)))

## The bottom of the old mine. The lamps are still burning.
static func _centipede_pit(sky: Node2D,p: Dictionary) -> void:
	_wall(sky,"pit_wall",.10,20)
	# Gold that nobody carries away any more.
	for i in 26:
		var glint: float=maxf(0.0,sin(sky.time*1.6+i*2.4))
		sky.batch.rect(Rect2(sky._px(sky._hash(i)*1400,.10,1400,40),60+sky._hash(i+31)*430,2,2),Color(p.accent,.2+.7*glint))
	# The tunnel, and something with too many legs that keeps walking past its mouth.
	for mouth in _spot(sky,"pit_props",.2,8,330,Vector2(411,132)):
		sky.batch.rect(Rect2(mouth+Vector2(-142,0),Vector2(284,240)),Color("070404"))
		for k in 5: sky.batch.rect(Rect2(mouth+Vector2(-142+k*9,240-k*6),Vector2(284-k*18,6)),Color(p.mid,.5))
		var walk: float=fposmod(sky.time*46,980)-340
		for k in 17:
			var x: float=walk-k*24
			if absf(x)>150: continue
			var at:=mouth+Vector2(x,132+sin(sky.time*3-k*.7)*7)
			var shell: Color=p.far.lightened(.05)
			sky.batch.circle(at,17,shell.darkened(.35))
			sky.batch.circle(at+Vector2(-2,-3),13,shell)
			sky.batch.rect(Rect2(at+Vector2(-9,-13),Vector2(11,3)),shell.lightened(.14))
			for side: float in [-5.0,5.0]:
				var step: float=sin(sky.time*9-k+side)*6
				sky.batch.poly(PackedVector2Array([at+Vector2(side-2,8),at+Vector2(side+2,8),at+Vector2(side+step+3,34),at+Vector2(side+step,44),at+Vector2(side+step-1,34)]),shell.darkened(.2))
			if k==0:
				for eye: float in [2.0,9.0]: sky.batch.rect(Rect2(at+Vector2(eye,-6),Vector2(3,3)),Color("ffcf5a"))
				for side: float in [-1.0,1.0]: sky.batch.poly(PackedVector2Array([at+Vector2(12,-6),at+Vector2(14,-4),at+Vector2(44,-20+side*9+sin(sky.time*6+side)*5)]),shell.lightened(.1))
	for lamp: int in [67,407,747]:
		for at in _spot(sky,"pit_props",.2,8,330,Vector2(lamp,78)): sky._glow(at,250,Color(p.accent,.17+.03*sin(sky.time*2.7+lamp)))
	_stage(sky,"pit_props",.2,8,330)
	for lamp: int in [67,407,747]:
		for at in _spot(sky,"pit_props",.2,8,330,Vector2(lamp,78)): sky._glow(at,64,Color(p.accent,.5+.08*sin(sky.time*3.3+lamp)))

## Where the sea is only knee-deep, and goes on without an end.
static func _black_shallows(sky: Node2D,p: Dictionary) -> void:
	_stars(sky,56,300)
	var line: float=392+sky._py(.035)
	var moon:=Vector2(880-(sky.scroll.x-950)*.02,196+sky._py(.02))
	_big_moon(sky,moon,Color("e6eefb"),250)
	sky._layer("swamp_clouds",.012,96,NONE,4.0,Color(.72,.84,1.0,.8))
	_stage(sky,"sea_wrecks",.05,212,350,Color("0b1424"))
	for k in 16:
		var half: float=(24+k*8)*(.7+.3*sin(sky.time*1.1+k*1.3))
		sky.batch.rect(Rect2(moon.x-half+sin(sky.time*.8+k)*6,line+4+k*9,half*2,2),Color(.87,.92,1,.40-.018*k))
	# Three rows of slow swell, and between them the lights of those who did not come home.
	for row in 3:
		var bob: float=sin(sky.time*(.8+.15*row)+row*2.0)*5
		sky._layer("sea_waves",.10+.08*row,424+row*34+bob,Color("060b16"),(9.0+row*6.0)*(1.0 if row%2 else -1.0),Color(.84,.88,.94).lerp(Color(.52,.57,.66),row*.5),.05+.04*row,100.0+row*140.0)
		for i in 2+row%2:
			var x: float=fposmod(i*560+row*250+sky.time*5-sky.scroll.x*(.10+.08*row),1500)-90
			var y: float=438+row*34+bob+sin(sky.time*.8+i*2)*4+sky._py(.05+.04*row)
			_lamp(sky,Vector2(x,y),.36,p.accent,i)
			sky.batch.rect(Rect2(x-11,y+9,22,4),p.near)
			for k in 3: sky.batch.rect(Rect2(x-6+k*2+sin(sky.time*2+k)*2,y+17+k*6,12-k*3,2),Color(p.accent,.4-.1*k))

## Paper walls with a warm light behind them, and somebody walking there who does not end.
static func _quiet_inn(sky: Node2D,p: Dictionary) -> void:
	_wall(sky,"inn_paper",.4,48)
	sky.batch.rect(Rect2(Vector2.ZERO,sky.SCREEN),Color(p.accent,.05+.04*sin(sky.time*.9)))
	# The shadow on the paper: a body, and a neck that is far too long.
	var walk: float=fposmod(sky.time*34,2300)-420
	var body:=Vector2(walk-(sky.scroll.x-950)*.4+120,470+sky._py(.28)+absf(sin(sky.time*2.6))*3)
	var shade:=Color("2c170d",.66)
	sky.batch.poly(PackedVector2Array([body+Vector2(-52,0),body+Vector2(-40,-70),body+Vector2(-34,-140),body+Vector2(-14,-172),body+Vector2(14,-172),body+Vector2(36,-140),body+Vector2(42,-70),body+Vector2(58,0)]),shade)
	# The bow of her sash, and a tray with a cup.
	for side: float in [-1.0,1.0]: sky.batch.poly(PackedVector2Array([body+Vector2(-34,-104),body+Vector2(-62,-104+side*20),body+Vector2(-56,-104+side*2)]),shade)
	sky.batch.poly(PackedVector2Array([body+Vector2(34,-120),body+Vector2(68,-108),body+Vector2(66,-98),body+Vector2(34,-104)]),shade)
	sky.batch.rect(Rect2(body+Vector2(54,-114),Vector2(40,5)),shade)
	sky.batch.rect(Rect2(body+Vector2(68,-126),Vector2(12,12)),shade)
	var last:=body+Vector2(2,-168)
	for k in 15:
		var t: float=(k+1)/15.0
		var next:=body+Vector2(2+t*170+sin(t*7.0-sky.time*1.2)*34*t,-168-sin(t*PI*.8)*140)
		var across: Vector2=(next-last).orthogonal().normalized()*6.5
		sky.batch.poly(PackedVector2Array([last-across,last+across,next+across,next-across]),shade)
		last=next
	# Her head with its high hair, two combs and a pin.
	sky.batch.circle(last+Vector2(6,0),21,shade)
	sky.batch.circle(last+Vector2(-4,-20),14,shade)
	sky.batch.circle(last+Vector2(14,-20),10,shade)
	sky.batch.poly(PackedVector2Array([last+Vector2(-30,-34),last+Vector2(-28,-37),last+Vector2(34,-20),last+Vector2(33,-17)]),shade)
	_wall(sky,"inn_frame",.4,48)
	for i in 5:
		var x: float=sky._px(i*380+100,.46,1900,200)
		var swing: float=sin(sky.time*.8+i)*4
		sky.batch.rect(Rect2(x+swing*.5-1,0,2,96+sky._py(.3)),p.near.darkened(.4))
		_lamp(sky,Vector2(x+swing,122+sky._py(.3)),1.0,p.accent,i*1.4)

## A cliff cut into steps, under a green curtain of light.
static func _ape_quarry(sky: Node2D,p: Dictionary) -> void:
	_stars(sky,60,320)
	_curtain(sky,56,Color("b79cff",.34),-5.0,1.4)
	_curtain(sky,92,Color(p.accent,.42),8.0,0.0)
	_curtain(sky,150,Color("a8ffd8",.26),13.0,3.1)
	var far:=Color(.40,.55,.76)
	sky._layer("snow_peaks",.03,120,Color("c3d1de")*far,0.0,far)
	_wisps(sky,420,2,44,p.fog,.09)
	_stage(sky,"quarry_wall",.12,40,606,Color("42608a"),Color(.72,.80,.92))
	for hook in _spot(sky,"quarry_wall",.12,40,606,Vector2(398,90)):
		# The crane, with the last block still in its rope.
		var end:=hook+Vector2(sin(sky.time*.7)*10,118)
		for x: float in [-1.0,1.0]: sky.batch.poly(PackedVector2Array([hook+Vector2(x,0),hook+Vector2(x+1.5,0),end+Vector2(x*20+1.5,0),end+Vector2(x*20,0)]),Color("28303f"))
		sky.batch.rect(Rect2(end+Vector2(-26,0),Vector2(52,38)),Color("456088"))
		sky.batch.rect(Rect2(end+Vector2(-26,0),Vector2(5,38)),Color("7f9bbd"))
		sky.batch.rect(Rect2(end+Vector2(12,6),Vector2(14,32)),Color("32496a"))
		sky.batch.rect(Rect2(end+Vector2(-28,-4),Vector2(56,6)),Color("e6f1fa"))
		for x: float in [-20.0,18.0]: sky.batch.rect(Rect2(end+Vector2(x,-2),Vector2(3,40)),Color("28303f"))
	sky._layer("snow_near",.32,216,NONE,0.0,Color(.46,.62,.84))
	_wisps(sky,500,2,60,p.fog,.08)

## Pampas grass up to the sky, and a moon with nobody in it.
static func _moon_field(sky: Node2D,p: Dictionary) -> void:
	_stars(sky,60,420)
	# (Cool and dim: the hare, his dough and the white cuts have to stand out in front of it.)
	var moon:=Vector2(700-(sky.scroll.x-950)*.03,270+sky._py(.03))
	sky._glow(moon,400,Color(p.accent,.24))
	var size: Vector2=ART.field_moon.get_size()*sky.DOT
	sky.draw_texture_rect(ART.field_moon,Rect2((moon-size*.5).round(),size),false)
	sky._layer("swamp_clouds",.012,220,NONE,6.0,Color(.80,.84,1.0,.55))
	_stage(sky,"field_hills",.08,392,560,Color("1a2344"))
	_wisps(sky,470,2,26,p.fog,.07)
	sky._bending("field_grass",.13,338,12.0,Color(.60,.64,.80),90)
	sky._bending("field_grass",.21,372,16.0,Color(.80,.84,.96),300)
	sky._bending("field_grass",.31,414,20.0,Color(.50,.53,.70),200)

## Nobody won here.
static func _unburied_field(sky: Node2D,p: Dictionary) -> void:
	_stars(sky,30,200,.3)
	var moon:=Vector2(930-(sky.scroll.x-950)*.02,166+sky._py(.02))
	_big_moon(sky,moon,Color("ff8260"),280)
	sky._layer("storm_clouds",.012,-30,NONE,6.0,Color(.86,.36,.34,.78))
	for i in 7:
		var turn: float=sky.time*.5+i*.9
		var at:=moon+Vector2(cos(turn)*(120+i*13),sin(turn)*(40+i*6)+10)
		var flap: float=3+2.4*sin(sky.time*7+i)
		sky.batch.poly(PackedVector2Array([at,at+Vector2(7,-flap),at+Vector2(9,0),at+Vector2(14,-flap),at+Vector2(18,0),at+Vector2(9,3)]),p.near)
	_stage(sky,"dead_hills",.04,268,430,Color("3b1518"))
	# The castle they died for burns small on its hill.
	for fire: Array in [[Vector2(250,14),.40],[Vector2(262,30),.30],[Vector2(236,34),.32],[Vector2(306,58),.28],[Vector2(198,58),.26]]:
		for at in _spot(sky,"dead_hills",.04,268,430,fire[0]):
			sky._glow(at,96*fire[1],Color(p.accent,.5))
			sky._flame(at,fire[1],fire[0].x*.13)
			for puff in 5:
				var t: float=fposmod(sky.time*.08+puff/5.0+fire[0].x*.03,1.0)
				sky.batch.circle(at+Vector2(t*70,-20-t*170),4+t*17,Color(.07,.02,.03,.24*(1.0-t)))
	_wisps(sky,452,2,30,p.fog,.07)
	_stage(sky,"dead_field",.15,224,540,Color("170809"))
	for i in 8:
		var x: float=sky._px(i*190+sky._hash(i)*60,.2,1520,60)
		_ghost_fire(sky,Vector2(x+sin(sky.time*.6+i)*16,446+sky._hash(i+2)*50+sin(sky.time+i*1.7)*8+sky._py(.16)),.44,Color("7fd0ff"),i)
	_wisps(sky,510,2,34,p.fog,.07)

## The city sleeps, and the parade walks over the hills to the last gate.
static func _last_lantern(sky: Node2D,p: Dictionary) -> void:
	_stars(sky,70,380)
	var moon:=Vector2(420-(sky.scroll.x-950)*.02,120+sky._py(.02))
	sky._glow(moon,190,Color("f0dcb6",.5))
	sky._moon(moon,1.0,Color("ffeccb"))
	sky._layer("swamp_clouds",.012,70,NONE,4.0,Color(.92,.72,.86,.85))
	_stage(sky,"city_far",.05,136,440,Color("140d26"))
	# The parade: a string of lights that comes down from the hills in three bends. Every third of
	# them is carried by somebody, and none of the bearers is a man.
	sky._flush()
	for i in 48:
		var t: float=fposmod(i/48.0+sky.time*.012,1.0)
		var x: float=1290-(sky.scroll.x-950)*.06-t*1010+sin(t*9.5)*118
		var y: float=292+t*150+sin(t*13.0)*15+sky._py(.045)
		var size: float=1.6+t*4.2
		var bob: float=sin(sky.time*4+i*1.9)*size*.4
		var light: Color=p.accent if i%5 else Color("8fd8ff")
		if i%3==0:
			var tall: float=.7+t*1.1
			sky.draw_texture_rect_region(ART.parade,Rect2(Vector2(x-8*tall,y-6*tall+bob*.5).round(),Vector2(16,20)*tall),Rect2((i/3%8)*16,0,16,20))
		sky.draw_texture_rect(sky.ART.glow,Rect2(x-size*4,y-size*4+bob,size*8,size*8),false,Color(light,.55))
		sky.draw_rect(Rect2(x-size*.5,y-size*.7+bob,size,size*1.4),Color(light.lightened(.3),.95))
	_wisps(sky,462,1,30,p.fog,.07)
	var beat: float=pow(.5+.5*sin(sky.time*2.2),4.0)
	for at in _spot(sky,"city_near",.16,86,430,Vector2(560,144)): sky._glow(at,210+16*beat,Color(p.accent,.42+.16*beat))
	_stage(sky,"city_near",.16,86,430,Color("0e0a1c"))
	# The great lantern beats like a heart.
	for at in _spot(sky,"city_near",.16,86,430,Vector2(560,144)): sky._glow(at,150,Color(p.accent,.08+.12*beat))
	for k in 6:
		for at in _spot(sky,"city_near",.16,86,430,Vector2(60+k*180,190)): sky._glow(at,70,Color(p.accent,.13))
	_wisps(sky,520,2,46,p.fog,.07)

# --- In front of the duel -----------------------------------------------------------------------
static func weather(layer: Node2D,view: String) -> void:
	match view:
		"kettle_hollow": layer._leaves(Color("4f7a3e"),Color("8fb368"),20)
		"fox_shrine":
			layer._maple()
			for i in 12:
				var x: float=fposmod(layer._hash(i)*1300+sin(layer.time*.6+i)*24-layer.scroll*1.05,1300)
				layer.batch.rect(Rect2(x,fposmod(720-layer.time*(16+layer._hash(i)*12)-i*61,740),2,3),Color("9fe0ff",.35+.4*absf(sin(layer.time*3+i))))
		"thunder_terrace":
			for i in 74:
				var at: Vector2=layer._fall(i,-180,720+layer._hash(i+2)*260,1.2,1.4)
				layer.batch.poly(PackedVector2Array([at,at+Vector2(1.5,0),at+Vector2(-4,20),at+Vector2(-5.5,20)]),Color(.78,.85,1,.30))
			# Every drop that reaches the stones jumps up once more.
			var floor_y: float=1000.0-layer.scroll_y
			for i in 26:
				var beat: float=layer.time*3.4+layer._hash(i)*9.0
				var t: float=fposmod(beat,1.0)
				var x: float=fposmod(layer._hash(i*31+int(beat))*1340-layer.scroll,1340)-30
				for side: float in [-1.0,1.0]: layer.batch.rect(Rect2(x+side*(2+t*7),floor_y-sin(t*PI)*7,2,2),Color(.82,.88,1,.5*(1.0-t)))
				if t<.4: layer.batch.rect(Rect2(x-3-t*8,floor_y-1,6+t*16,1),Color(.82,.88,1,.35))
		"centipede_pit":
			for i in 30:
				var at: Vector2=layer._fall(i,0,16+layer._hash(i)*30,1.05,.2)+Vector2(sin(layer.time*.7+i)*8,0)
				layer.batch.rect(Rect2(at.round(),Vector2(2,2)),Color("d8a878",.22+.2*layer._hash(i+4)))
		"black_shallows":
			layer.mist(668,80,16,Color(.50,.62,.76,.4))
			for i in 26:
				var at: Vector2=layer._fall(i,-60-layer._hash(i)*30,-(24+layer._hash(i+3)*30),1.1)
				layer.batch.rect(Rect2(at.round(),Vector2(2,2)),Color(.8,.9,1,.18+.3*layer._hash(i+5)))
		"quiet_inn":
			for i in 24:
				var at:=Vector2(fposmod(layer._hash(i)*1300+sin(layer.time*.3+i)*30-layer.scroll*.5,1300),fposmod(layer._hash(i+9)*720+layer.time*7,720))
				layer.batch.rect(Rect2(at,Vector2(2,2)),Color("ffe0a8",.26))
		"ape_quarry": layer._snow()
		"moon_field":
			for i in 34:
				var at: Vector2=layer._fall(i,-34-layer._hash(i)*26,10+layer._hash(i+2)*16,1.1)+Vector2(0,sin(layer.time*1.2+i)*12)
				layer.batch.rect(Rect2(at,Vector2(3,1)),Color("f3f0ff",.55))
				layer.batch.rect(Rect2(at+Vector2(1,-1),Vector2(1,3)),Color("f3f0ff",.55))
		"unburied_field":
			for i in 30:
				var at: Vector2=layer._fall(i,12,26+layer._hash(i)*24,1.08)+Vector2(sin(layer.time*1.1+i)*10,0)
				layer.batch.rect(Rect2(at,Vector2(3,2)),Color("8a7a78",.6))
			for i in 12:
				layer.batch.rect(Rect2(fposmod(layer._hash(i)*1320+sin(layer.time*1.3+i)*24-layer.scroll*1.1,1320)-20,fposmod(760-layer.time*(46+layer._hash(i)*40)-i*63,780)-20,2,2),Color("ff7a4a",.8))
		"last_lantern":
			for i in 22:
				var at: Vector2=layer._fall(i,-26-layer._hash(i)*16,34+layer._hash(i+3)*22,1.1)+Vector2(sin(layer.time*1.5+i)*14,0)
				var turn: float=absf(sin(layer.time*2.2+i*1.3))
				layer.batch.rect(Rect2(at,Vector2(2+turn*4,7)),Color("f3e6c4",.75))
				if turn>.6: layer.batch.rect(Rect2(at+Vector2(2,2),Vector2(1,3)),Color("b8392c",.8))
