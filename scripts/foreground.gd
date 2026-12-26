extends Node2D
## Weather and near-camera silhouettes in front of the play layer, in screen space: falling
## bamboo leaves, maple leaves, swamp fog and lantern sparks, snow, embers and ash, dojo dust,
## dawn petals. The room's wind carries all of it. Everything is computed from time, so it is
## cheap and repeatable.
var scroll: float=0
var scroll_y: float=450
var region: int=0
var view_kind: String="open"
## Wind push near the ronin (px/s).
var wind: float=0.0
## The wind the weather shows: it swells and dies down instead of jumping, and `blown` is how far
## it has carried things so far (px).
var gale: float=0.0
var blown: float=0.0
var time: float=0
## Every shape of a frame, drawn as one batch (see DrawBatch).
var batch:=DrawBatch.new(self)

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	time+=delta
	gale=lerpf(gale,clampf(wind,-225.0,225.0),1.0-exp(-delta*3.0))
	blown+=gale*delta
	queue_redraw()

func _hash(i: int) -> float:
	return fposmod(sin(float(i)*12.9898+78.233)*43758.5453,1.0)

## Where falling thing number `i` is now; `carried` is how much of the wind it takes on.
func _fall(i: int,speed_x: float,speed_y: float,parallax: float,carried: float=1.2) -> Vector2:
	var x: float=fposmod(_hash(i)*1340+time*speed_x+blown*carried-scroll*parallax,1340)-30
	var y: float=fposmod(_hash(i+500)*780+time*speed_y,780)-30
	return Vector2(x,y)

func _draw() -> void:
	_paint()
	batch.draw(get_canvas_item())

## Everything the layer shows, collected into one batch.
func _paint() -> void:
	if view_kind=="dawn":
		for i in 26:
			var at: Vector2=_fall(i,-24-_hash(i)*10,40+_hash(i+3)*20,1.1)+Vector2(sin(time*1.5+i)*12,0)
			batch.rect(Rect2(at,Vector2(4,3)),Color("ffc6d9"))
			batch.rect(Rect2(at+Vector2(1,0),Vector2(2,1)),Color("ffe3ec"))
		return
	if view_kind=="interior":
		for i in 24:
			var at:=Vector2(fposmod(_hash(i)*1300+sin(time*.3+i)*30-scroll*.5,1300),fposmod(_hash(i+9)*720+time*(region*8+6)*(-1 if region==4 else 1),720))
			batch.rect(Rect2(at,Vector2(2,2)),Color("ffb46c",.7) if region==4 else Color("efe2c0",.25))
		return
	match region:
		0: _leaves(Color("86ba52"),Color("cbe89a"),30)
		1: _maple()
		2: _swamp()
		3: _snow()
		_: _embers()

func _leaves(colour: Color,light: Color,count: int) -> void:
	for i in count:
		var at: Vector2=_fall(i,-30-_hash(i)*30,55+_hash(i+1)*35,1.15)+Vector2(sin(time*2+i*1.7)*16,0)
		var tilt: float=sin(time*3+i)*.8
		var tip: Vector2=at+Vector2.from_angle(tilt)*7
		batch.poly(PackedVector2Array([at,tip+Vector2(0,-2),tip+Vector2(1,2)]),colour if i%3 else light)
	# Two near bamboo trunks passing in front of the camera, dark and narrow.
	for k in 2:
		var x: float=fposmod(k*900+300-scroll*1.3,2000)-160
		batch.rect(Rect2(x,0,9,720),Color("0f2219",.5))
		for y in range(40,720,58): batch.rect(Rect2(x-1,y,11,3),Color("08130e",.55))

func _maple() -> void:
	var colours: Array[Color]=[Color("d8452f"),Color("f08a3a"),Color("b8392c")]
	for i in 26:
		var at: Vector2=_fall(i,-20-_hash(i)*25,48+_hash(i+4)*30,1.1)+Vector2(sin(time*1.6+i*2.3)*18,0)
		var c: Color=colours[i%3]
		batch.rect(Rect2(at+Vector2(-2,-1),Vector2(5,3)),c)
		batch.rect(Rect2(at+Vector2(-1,-3),Vector2(3,7)),c)
		batch.rect(Rect2(at+Vector2(0,3),Vector2(1,2)),c.darkened(.3))

func _swamp() -> void:
	for k in 3:
		var y: float=640+k*26
		var drift: float=fposmod(time*(10+k*5)+blown*.3-scroll*(1.1+k*.1),1280)
		for half in [-1280.0,0.0]:
			batch.rect(Rect2(drift+half,y,1280,30),Color("7189ab",.10+k*.03))
	for i in 18:
		var x: float=fposmod(_hash(i)*1300+sin(time*.6+i)*20-scroll*1.05,1300)
		var y: float=fposmod(720-time*(14+_hash(i)*10)-i*43,740)
		var glow: float=.5+.5*sin(time*4+i)
		batch.rect(Rect2(x,y,2,2),Color("ffb347",.4+.5*glow))

func _snow() -> void:
	var force: float=minf(absf(gale)/80.0,1.0)
	for i in 70+int(50*force):
		var speed_y: float=70+_hash(i+2)*60
		var at: Vector2=_fall(i,-14-_hash(i)*10,speed_y,1.2,1.5)
		var size_value: float=2.0 if i%5 else 3.0
		batch.rect(Rect2(at,Vector2(size_value,size_value)),Color(1,1,1,.85))
	if force>.05:
		# Blizzard streaks show which way the wind is pushing.
		for i in 26:
			var at: Vector2=_fall(i+300,0,90,1.3,4.0)
			batch.rect(Rect2(at,Vector2(18+_hash(i)*20,1)),Color(1,1,1,.35*force))

func _embers() -> void:
	for i in 34:
		var x: float=fposmod(_hash(i)*1320+sin(time*1.3+i)*24-scroll*1.1,1320)-20
		var y: float=fposmod(760-time*(60+_hash(i)*50)-i*29,780)-20
		var c: Color=Color("ffb46c") if i%3 else Color("ff6b1b")
		batch.rect(Rect2(x,y,2 if i%4 else 3,2 if i%4 else 3),c)
	for i in 16:
		var at: Vector2=_fall(i+60,10,30+_hash(i)*20,1.05)
		batch.rect(Rect2(at,Vector2(3,2)),Color("6b5f5a",.7))
