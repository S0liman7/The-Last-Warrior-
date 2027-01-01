extends Node2D
## What lies behind the road, by land: a dithered sky with a sun or moon and passing clouds, then
## painted layers from the mountains on the horizon to the trees beside the road, each scrolling at
## its own speed (art/land/, painted by tools/generate_landscape_art.gd). What lives or burns is
## drawn on top of them every frame: birds, fireflies, lanterns, mist, flames, embers, snow.
## `scroll` is the camera centre in room space.
const ART: Dictionary={
	"sky":preload("res://art/land/sky.png"),"glow":preload("res://art/land/glow.png"),"moon":preload("res://art/land/moon.png"),"flame":preload("res://art/land/flame.png"),"mist":preload("res://art/land/mist.png"),
	"bamboo_clouds":preload("res://art/land/bamboo_clouds.png"),"bamboo_far":preload("res://art/land/bamboo_far.png"),"bamboo_hills":preload("res://art/land/bamboo_hills.png"),
	"bamboo_grove":preload("res://art/land/bamboo_grove.png"),"bamboo_near":preload("res://art/land/bamboo_near.png"),
	"temple_clouds":preload("res://art/land/temple_clouds.png"),"temple_far":preload("res://art/land/temple_far.png"),"temple_ridge":preload("res://art/land/temple_ridge.png"),
	"temple_halls":preload("res://art/land/temple_halls.png"),"temple_near":preload("res://art/land/temple_near.png"),
	"swamp_clouds":preload("res://art/land/swamp_clouds.png"),"swamp_far":preload("res://art/land/swamp_far.png"),
	"swamp_village":preload("res://art/land/swamp_village.png"),"swamp_near":preload("res://art/land/swamp_near.png"),
	"snow_clouds":preload("res://art/land/snow_clouds.png"),"snow_peaks":preload("res://art/land/snow_peaks.png"),"snow_range":preload("res://art/land/snow_range.png"),
	"snow_forest":preload("res://art/land/snow_forest.png"),"snow_near":preload("res://art/land/snow_near.png"),
	"castle_smoke":preload("res://art/land/castle_smoke.png"),"castle_keep":preload("res://art/land/castle_keep.png"),"castle_town":preload("res://art/land/castle_town.png"),
	"castle_ruins":preload("res://art/land/castle_ruins.png"),"castle_near":preload("res://art/land/castle_near.png"),
	"dawn_clouds":preload("res://art/land/dawn_clouds.png"),"dawn_far":preload("res://art/land/dawn_far.png"),"dawn_hills":preload("res://art/land/dawn_hills.png"),"dawn_near":preload("res://art/land/dawn_near.png"),
	"hall_dojo":preload("res://art/land/hall_dojo.png"),"hall_burnt":preload("res://art/land/hall_burnt.png")}
## One dot of a painted picture is this many pixels.
const DOT: float=2.0
const SCREEN:=Vector2(1280,720)
const FLAMES: int=8
const FLAME:=Vector2(24,36)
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
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED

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
	var p: Dictionary=RoninWorld.palette_of(region,view_kind)
	if NightSky.COLOURS.has(view_kind):
		NightSky.paint(self,view_kind,p)
		return
	if view_kind=="dawn":
		_dawn(p)
		return
	if view_kind=="mirror":
		_mirror_night()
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

## Where the moon behind the mirror stands on the screen (the lake reflects it: MirrorLake).
static func mirror_moon(camera_x: float) -> float: return 806.0-camera_x*.03
const MIRROR_HORIZON: float=478.0

## Behind the mirror it has been the same night for years: a moon too large for its sky, and far out
## on the water the castle gate through which the ronin once walked away, open as he left it.
func _mirror_night() -> void:
	var p: Dictionary=RoninWorld.MIRROR
	_sky(p.sky_top,p.sky_bottom)
	for i in 90:
		var star:=Vector2(fposmod(_hash(i)*1400-scroll.x*.01,1290),_hash(i+71)*430)
		batch.rect(Rect2((star/2).round()*2,Vector2(2,2)),Color(.85,.9,1,(.2+.35*(.5+.5*sin(time*.8+i*2.1)))*(1.0 if i%5==0 else .55)))
	var line: float=roundf(MIRROR_HORIZON+_py(.12))
	var moon:=Vector2(mirror_moon(scroll.x),line-150)
	_glow(moon,430,Color(.62,.70,1,.62))
	_piece("mirror_moon",moon-Vector2(160,160))
	_layer("mirror_hills",.03,MIRROR_HORIZON-120,Color(0,0,0,0),0.0,Color.WHITE,.12)
	# The far water, down to the edge of the lake he stands on.
	batch.rect(Rect2(0,line,1280,720-line),Color("0b0f1e"))
	for k in 6: batch.rect(Rect2(0,line+2+k*3,1280,2),Color(.42,.5,.74,.16-.024*k))
	for k in 8:
		var half: float=roundf((150-k*8)*(.75+.25*sin(time*.9+k*1.7))/2)*2
		batch.rect(Rect2(roundf((moon.x-half+sin(time*.7+k*2.0)*5)/2)*2,line+4+k*4,half*2,2),Color(.86,.9,1,.36-.03*k))
	# The gate: the light of its fire never stands still.
	var gate:=Vector2(330-scroll.x*.05,line)
	_glow(gate+Vector2(0,-40),150,Color(1,.36,.14,.34+.05*sin(time*1.3)+.04*sin(time*3.7)))
	_piece("mirror_gate",gate-Vector2(260,176))
	_glow(gate+Vector2(2,-26),58,Color(1,.6,.26,.45+.14*sin(time*5.3)+.1*sin(time*8.1+1.0)))
	for k in 7: batch.rect(Rect2(roundf((gate.x-20+k+sin(time*1.1+k*1.4)*5)/2)*2,line+4+k*5,44-k*4,2),Color(1,.5,.22,.42-.04*k))
	batch.rect(Rect2(0,line,1280,2),Color(.8,.87,1,.34))
	# A torii in the water, straight before the moon.
	var at:=Vector2(roundf(moon.x+64-scroll.x*.02),line+16)
	_piece("mirror_torii",at-Vector2(96,156))
	for k in 2: batch.rect(Rect2(at.x-62+k*100-4*sin(time*.9+k),at.y+1,24+8*sin(time*.9+k),2),Color(.8,.87,1,.35))
	for k in 3: _mist(line-14+k*14,12,4+k*2,Color(p.fog,.05))

## A single painted picture, its upper left corner at `at`.
func _piece(id: String,at: Vector2) -> void:
	_flush()
	var picture: Texture2D=_picture(id)
	draw_texture_rect(picture,Rect2(at.round(),picture.get_size()*DOT),false)

## A sky in two colours that mix dot by dot from the top to the bottom.
func _sky(top: Color,bottom: Color) -> void:
	batch.rect(Rect2(Vector2.ZERO,SCREEN),top)
	_flush()
	draw_texture_rect_region(ART.sky,Rect2(Vector2.ZERO,SCREEN),Rect2(Vector2.ZERO,SCREEN/DOT),bottom)

## The shapes collected so far must be on the canvas before a picture is laid over them.
func _flush() -> void: batch.draw(get_canvas_item())

## The column of a painted layer at the left edge of the screen. `centre` names the column that stands
## in the middle of the screen when the camera stands in the middle of an arena (an arena is composed
## like a stage); without it the seed of the room decides.
const ARENA_MIDDLE: float=950.0

func _column(factor: float,drift: float,centre: float) -> float:
	if centre<0: return roundf(scroll.x*factor+time*drift)/DOT+seed_value*31.0
	return centre-SCREEN.x*.5/DOT+roundf((scroll.x-ARENA_MIDDLE)*factor+time*drift)/DOT

func _picture(id: String) -> Texture2D: return ART[id] if ART.has(id) else NightSky.ART[id]

## A painted layer across the whole screen. `top` is where it begins at the usual height of the road
## (px), `factor` how fast it scrolls; below it everything is filled with `fill`. `drift` moves it by
## itself (px a second: clouds), `follow` is its share of the camera's up and down.
func _layer(id: String,factor: float,top: float,fill: Color=Color(0,0,0,0),drift: float=0.0,colour: Color=Color.WHITE,follow: float=-1.0,centre: float=-1.0) -> void:
	_flush()
	var picture: Texture2D=_picture(id)
	var high: float=picture.get_height()*DOT
	var y: float=roundf(top+_py(factor*.7 if follow<0 else follow))
	if y<SCREEN.y and y+high>0:
		draw_texture_rect_region(picture,Rect2(0,y,SCREEN.x,high),Rect2(_column(factor,drift,centre),0,SCREEN.x/DOT,high/DOT),colour)
	if fill.a>0 and y+high<SCREEN.y: batch.rect(Rect2(0,maxf(0.0,y+high),SCREEN.x,SCREEN.y-maxf(0.0,y+high)),fill)

## A painted layer that is rooted at its foot and bends in the wind: its head moves by up to `sway`
## pixels, one gust after the other from left to right.
func _bending(id: String,factor: float,top: float,sway: float,colour: Color=Color.WHITE,centre: float=-1.0) -> void:
	_flush()
	var picture: Texture2D=_picture(id)
	var size: Vector2=picture.get_size()
	var y: float=roundf(top+_py(factor*.7))
	var from: float=_column(factor,0.0,centre)
	var points:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var colours:=PackedColorArray()
	var triangles:=PackedInt32Array()
	for k in 42:
		var x: float=-32.0+k*32.0
		var gust: float=sin(time*1.25-(x+scroll.x*factor)*.0052)
		var bend: float=sway*(.55*gust+.3*sin(time*2.3-(x+scroll.x*factor)*.013)+.35)
		points.append(Vector2(x+bend,y))
		points.append(Vector2(x,y+size.y*DOT))
		uvs.append(Vector2((from+x/DOT)/size.x,0))
		uvs.append(Vector2((from+x/DOT)/size.x,1))
		for q in 2: colours.append(colour)
		if k>0: triangles.append_array(PackedInt32Array([k*2-2,k*2,k*2-1,k*2-1,k*2,k*2+1]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),triangles,points,colours,uvs,PackedInt32Array(),PackedFloat32Array(),picture.get_rid())

## A soft light round a sun, a moon or a lamp.
func _glow(at: Vector2,radius: float,colour: Color) -> void:
	_flush()
	draw_texture_rect(ART.glow,Rect2((at-Vector2.ONE*radius).round(),Vector2.ONE*radius*2.0),false,colour)

func _moon(at: Vector2,size_value: float=1.0,colour: Color=Color.WHITE) -> void:
	_flush()
	var size: Vector2=ART.moon.get_size()*DOT*size_value
	draw_texture_rect(ART.moon,Rect2((at-size*.5).round(),size),false,colour)

## A burning flame, its foot at `at`. `phase` keeps neighbours from burning in step.
func _flame(at: Vector2,size_value: float,phase: float,colour: Color=Color.WHITE) -> void:
	_flush()
	var frame: int=int(time*12.0+phase*FLAMES)%FLAMES
	var size: Vector2=FLAME*DOT*size_value
	draw_texture_rect_region(ART.flame,Rect2((at-Vector2(size.x*.5,size.y)).round(),size),Rect2(frame*FLAME.x,0,FLAME.x,FLAME.y),colour)

## Where on the screen a place in a painted layer is: its dot (x, y), as often as the layer repeats.
func _in_layer(id: String,factor: float,top: float,dot: Vector2,follow: float=-1.0,centre: float=-1.0) -> Array[Vector2]:
	var wide: float=_picture(id).get_width()*DOT
	var x: float=fposmod((dot.x-_column(factor,0.0,centre))*DOT,wide)
	var y: float=roundf(top+_py(factor*.7 if follow<0 else follow))+dot.y*DOT
	var places: Array[Vector2]=[]
	while x>-120.0: x-=wide
	while x<SCREEN.x+120.0:
		if x>-120.0: places.append(Vector2(x,y))
		x+=wide
	return places

## Wisps of mist that drift across the screen, their middle at `y`.
func _mist(y: float,high: float,speed: float,colour: Color) -> void:
	_flush()
	for k in 3:
		var size:=Vector2(760.0+k*180.0,high*(2.0+k*.5))
		var x: float=fposmod(k*690.0+time*speed*(1.0+k*.2)-scroll.x*.1,SCREEN.x+size.x)-size.x
		draw_texture_rect(ART.mist,Rect2(Vector2(x,y-size.y*.5+(k-1)*high*.4).round(),size),false,Color(colour,minf(1.0,colour.a*2.6)))

func _bamboo(p: Dictionary) -> void:
	# A pale sun behind mist, and rays that fall between the stalks.
	var sun:=Vector2(980-scroll.x*.02,150+_py(.02))
	_glow(sun,210,Color(p.accent,.55))
	batch.circle(sun,30,Color("fff6cf"))
	_layer("bamboo_clouds",.012,70,Color(0,0,0,0),3.0,Color(1,1,1,.75))
	_layer("bamboo_far",.04,150,Color("b7d8b3"))
	_layer("bamboo_hills",.09,372,Color("2c5d46"))
	for k in 3: _mist(430+k*38+_py(.1),20,8+k*3,Color(p.fog,.12))
	_layer("bamboo_grove",.18,0,Color("234f3c"),0.0,Color.WHITE,0.0)
	_mist(520+_py(.14),26,11,Color(p.fog,.10))
	# Fireflies.
	for i in 22:
		var x: float=_px(i*97,.25,1400,60)+sin(time*.7+i)*14
		var y: float=380+_hash(i+3)*240+cos(time*.9+i*1.7)*10+_py(.2)
		var glow: float=.5+.5*sin(time*3+i*2.1)
		batch.rect(Rect2(x,y,2,2),Color(p.accent,.35+.6*glow))
		if glow>.85: batch.rect(Rect2(x-1,y-1,4,4),Color(p.accent,.18))
	_layer("bamboo_near",.38,0,Color("12291e"),0.0,Color.WHITE,0.0)

func _temple(p: Dictionary) -> void:
	var sun:=Vector2(760-scroll.x*.02,410+_py(.03))
	_glow(sun,330,Color(p.accent,.75))
	batch.circle(sun,58,Color("ffc27a"))
	batch.circle(sun,46,Color("ffe0a4"))
	_layer("temple_clouds",.014,86,Color(0,0,0,0),4.0)
	_layer("temple_far",.03,190,Color("b98494"))
	# Birds crossing the dusk.
	for i in 7:
		var x: float=fposmod(i*230+time*(26+i%3*5),1500)-110
		var y: float=130+i*26+sin(time*2+i)*6
		var flap: float=2.2+1.6*sin(time*8+i)
		batch.poly(PackedVector2Array([Vector2(x,y),Vector2(x+6,y-flap),Vector2(x+8,y),Vector2(x+12,y-flap),Vector2(x+16,y),Vector2(x+8,y+2)]),Color(p.near,.75))
	_layer("temple_ridge",.08,330,Color("3a2a48"))
	_mist(520+_py(.08),18,7,Color(p.fog,.10))
	_layer("temple_halls",.17,366,Color("4b3653"))
	for lamp in 2:
		# Smoke of incense from the two great halls.
		for at in _in_layer("temple_halls",.17,366,Vector2([110,590][lamp],20)):
			for k in 7:
				var t: float=fposmod(time*.10+k/7.0+lamp*.3,1.0)
				batch.circle(at+Vector2(sin(t*5.0+k)*8+t*26,-t*120),5+t*13,Color(p.fog,.10*(1.0-t)))
	_layer("temple_near",.34,110,Color("170f20"))

func _swamp(p: Dictionary) -> void:
	for i in 70:
		var x: float=fposmod(_hash(i)*1280-scroll.x*.01,1280)
		var y: float=_hash(i+70)*360
		var twinkle: float=.4+.6*absf(sin(time*1.5+i))
		batch.rect(Rect2(x,y,1 if i%4 else 2,1 if i%4 else 2),Color(1,1,1,.25+.5*twinkle))
	var moon:=Vector2(900-scroll.x*.015,130+_py(.02))
	_glow(moon,190,Color("cfd8ff",.5))
	_moon(moon)
	_layer("swamp_clouds",.012,60,Color(0,0,0,0),3.0,Color(1,1,1,.8))
	_layer("swamp_far",.05,330,Color("0b1128"))
	# The path of the moon on the far water.
	var shore: float=330+172+_py(.035)
	for k in 12:
		var half: float=(46-k*2)*(.7+.3*sin(time*1.1+k*1.9))
		batch.rect(Rect2(moon.x-half+sin(time*.8+k*2.3)*6,shore+4+k*7,half*2,2),Color(.81,.85,1,.30-.02*k))
	# Distant lanterns rising into the night.
	for i in 18:
		var x: float=_px(i*113,.1,1580,80)+sin(time*.5+i)*12
		var y: float=fposmod(600-time*(10+_hash(i)*8)-i*67,620)
		batch.circle(Vector2(x+2,y+3),9,Color(p.accent,.10))
		batch.rect(Rect2(x,y,5,6),Color(p.accent,.85))
		batch.rect(Rect2(x+1,y+3,3,2),Color("ffe6b0"))
	_layer("swamp_village",.18,352,Color("0b1128"))
	for lamp: Vector2 in [Vector2(84,83),Vector2(322,80),Vector2(646,80),Vector2(900,81)]:
		# Warm light in front of the houses; it breathes like a fire.
		for at in _in_layer("swamp_village",.18,352,lamp): _glow(at,58+4*sin(time*2.1+lamp.x),Color(p.accent,.22+.05*sin(time*3.0+lamp.x)))
	for k in 4: _mist(470+k*45+_py(.12),24,6+k*2,Color(p.fog,.08))
	_layer("swamp_near",.32,130,Color("050917"))
	# Near reeds.
	for i in 40:
		var x: float=_px(i*37+_hash(i)*20,.36,1480,60)
		var h: float=40+_hash(i+2)*70
		var sway: float=sin(time*1.4+i)*3
		batch.poly(PackedVector2Array([Vector2(x,720),Vector2(x+3,720),Vector2(x+2+sway,720-h)]),p.near)

func _snow(p: Dictionary) -> void:
	var sun:=Vector2(900-scroll.x*.02,130+_py(.02))
	_glow(sun,230,Color(1,1,1,.7))
	batch.circle(sun,30,Color(1,1,1,.8))
	_layer("snow_clouds",.012,40,Color(0,0,0,0),5.0,Color(1,1,1,.85))
	_layer("snow_peaks",.03,120,Color("c3d1de"))
	_mist(400+_py(.03),26,9,Color(p.fog,.22))
	_layer("snow_range",.07,312,Color("b0bfce"))
	_mist(500+_py(.08),24,13,Color(p.fog,.22))
	_layer("snow_forest",.16,398,Color("c6d5e4"))
	_layer("snow_near",.32,212,Color("8fa3ba"))
	# Distant snowfall.
	for i in 60:
		var x: float=fposmod(i*53-time*20-scroll.x*.2,1300)-10
		var y: float=fposmod(i*91+time*(30+_hash(i)*20),740)-10
		batch.rect(Rect2(x,y,2,2),Color(1,1,1,.45))
	for k in 3:
		var y: float=480+k*50+_py(.1)
		batch.rect(Rect2(0,y,1280,30),Color(p.fog,.12))

## Fires in the castle's layers: dots in the picture, and how large they burn.
const KEEP_FIRES: Array=[[Vector2(526,14),1.1],[Vector2(541,10),1.5],[Vector2(555,14),1.0],[Vector2(506,53),.8],[Vector2(574,53),.9],[Vector2(494,83),.7],[Vector2(590,112),.9],[Vector2(470,142),.8],[Vector2(372,146),.8],[Vector2(653,134),1.0]]
const TOWN_FIRES: Array=[Vector2(96,42),Vector2(214,58),Vector2(330,48),Vector2(468,60),Vector2(596,46),Vector2(742,59),Vector2(866,50),Vector2(984,58)]

func _castle(p: Dictionary) -> void:
	# The fire below lights the clouds of smoke.
	_glow(Vector2(640-scroll.x*.025,560),620,Color(p.accent,.34+.03*sin(time*1.7)))
	_layer("castle_smoke",.010,-10,Color(0,0,0,0),9.0,Color(1,1,1,.92))
	_layer("castle_keep",.03,60,Color("2c0d0a"))
	for fire: Array in KEEP_FIRES:
		for at in _in_layer("castle_keep",.03,60,fire[0]):
			_glow(at+Vector2(0,-20),70*fire[1],Color(p.accent,.28+.06*sin(time*5.0+fire[0].x)))
			_flame(at,fire[1],fire[0].x*.13)
			# Smoke that the wind takes to the right.
			for puff in 6:
				var t: float=fposmod(time*.10+puff/6.0+fire[0].x*.037,1.0)
				batch.circle(at+Vector2(t*150,-40-t*300),12+t*34,Color(.10,.04,.03,.20*(1-t)))
	_layer("castle_town",.09,372,Color("2a0e0a"))
	for k in TOWN_FIRES.size():
		for at in _in_layer("castle_town",.09,372,TOWN_FIRES[k]): _flame(at,.7+.1*(k%4),k*.31)
	_layer("castle_ruins",.17,352,Color("1a0906"))
	for x: float in [38,250,430,592,744,936]:
		for at in _in_layer("castle_ruins",.17,352,Vector2(x,128)): _flame(at,.8+fposmod(x,3.0)*.2,x*.17)
	# Rising embers far off.
	for i in 40:
		var x: float=fposmod(i*71+sin(time+i)*20-scroll.x*.2,1300)-10
		var y: float=fposmod(720-time*(40+_hash(i)*30)-i*37,740)
		batch.rect(Rect2(x,y,2,2),Color(p.edge,.7))
	_layer("castle_near",.34,250,Color("170807"))

## Inside: a dojo with paper screens, or a hall of the burning keep. The painted wall repeats
## upwards too: a tall room has as many storeys as it needs.
func _interior(p: Dictionary) -> void:
	var burning: bool=region==4
	_flush()
	var from:=Vector2(roundf(scroll.x*.4)/DOT+seed_value*31.0,roundf((scroll.y-450.0)*.3)/DOT)
	draw_texture_rect_region(ART.hall_burnt if burning else ART.hall_dojo,Rect2(Vector2.ZERO,SCREEN),Rect2(from,SCREEN/DOT))
	if not burning:
		# The light of the morning lies on the wall; dust turns in it.
		for i in 26:
			var x: float=fposmod(_hash(i)*1400+sin(time*.3+i)*30-scroll.x*.45,1300)-10
			var y: float=fposmod(_hash(i+31)*700-time*(3+_hash(i+7)*5),720)
			batch.rect(Rect2(x,y,2,2),Color(1,.95,.8,.18+.14*sin(time*1.3+i*2.0)))
		return
	# The fire behind the walls breathes, and embers fly.
	batch.rect(Rect2(Vector2.ZERO,SCREEN),Color(p.accent,.05+.03*sin(time*2.3)))
	for i in 44:
		var x: float=fposmod(i*53-scroll.x*.45+sin(time*1.4+i)*16,1300)
		var y: float=fposmod(720-time*(50+_hash(i)*30)-i*41,740)
		batch.rect(Rect2(x,y,2,2) if i%5 else Rect2(x,y,3,3),Color(p.edge,.75))

func _dawn(_p: Dictionary) -> void:
	# The fire is out: a rose-gold sunrise over quiet hills.
	_sky(Color("3f3a6b"),Color("ffb38a"))
	var sun:=Vector2(700-scroll.x*.02,440+_py(.02)-lit*40)
	_glow(sun,420,Color("ffd9a0",.9))
	batch.circle(sun,62,Color("fff0c8"))
	_layer("dawn_clouds",.014,70,Color(0,0,0,0),4.0)
	_layer("dawn_far",.03,190,Color("dba4a4"))
	_layer("dawn_hills",.09,344,Color("49365a"))
	_mist(520+_py(.08),20,6,Color(1,.86,.8,.12))
	# Cranes fly home.
	for i in 5:
		var x: float=fposmod(1400-time*34-i*46,1700)-200
		var y: float=170+absf(i-2)*16+sin(time*.8)*8
		var flap: float=5.0*sin(time*4.5+i*.4)
		batch.poly(PackedVector2Array([Vector2(x-2,y),Vector2(x+8,y-flap-2),Vector2(x+12,y+1)]),Color(1,.96,.94,.9))
		batch.rect(Rect2(x-9,y,24,2),Color(1,.96,.94,.9))
	_layer("dawn_near",.32,116,Color("22182e"))
	for i in 40:
		var x: float=fposmod(i*61+time*25+sin(time+i)*14-scroll.x*.3,1320)-20
		var y: float=fposmod(i*47+time*(18+_hash(i)*10),740)-10
		batch.rect(Rect2(x,y,4,2) if int(time*3.0+i)%2 else Rect2(x,y,2,4),Color("ffc6d9",.85))
