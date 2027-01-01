class_name Landmarks
extends RefCounted
## The great pieces of scenery that make a place easy to remember, and what keeps them alive: smoke
## over the farmhouse, water over the cliff, a mill wheel that still turns, the fire in the pagoda and
## on the siege tower, flags, the curtain of the market stall. The pictures are painted
## (SceneryArt); scripts/world_details.gd hands in its `canvas`, the clock and the wind. Nothing here
## can be touched. How wide each one stands is in Scenery.FEET.
const DRAWN: Array[String]=["minka","pagoda","waterfall","water_wheel","camp","siege_tower","burning_house","watchtower","broken_bridge","stall","beams"]
const DOT: float=SceneryArt.DOT
const WHEEL_FRAMES: int=6
const FOAM_FRAMES: int=4
## Seconds the mill wheel takes for one of its eight spokes.
const SPOKE_SECONDS: float=1.4
## How wide a waterfall is, in dots of its picture.
const FALL_WIDE: float=32.0
const WATER_HIGH: float=64.0

static func draw(c: CanvasItem,kind: String,at: Vector2,data: Dictionary,land: int,age: float,wind: float) -> void:
	var fog: Color=RoninWorld.palette_of(int(data.region),data.get("view","open")).fog
	match kind:
		"minka":
			SceneryArt.piece(c,"minka",at,land)
			SceneryArt.smoke(c,at+Vector2(-36,-178),fog,wind,age)
		"pagoda":
			SceneryArt.piece(c,"pagoda",at,land)
			if land==SceneryArt.CASTLE:
				SceneryArt.fire(c,at+Vector2(-6,-262),70,1.1,4,age)
				SceneryArt.fire(c,at+Vector2(54,-172),26,.7,2,age)
				SceneryArt.fire(c,at+Vector2(-66,-86),24,.6,2,age)
		"waterfall": _waterfall(c,at,data,land,age)
		"water_wheel": _mill(c,at,land,age)
		"camp": _camp(c,at,land,age,wind)
		"siege_tower":
			SceneryArt.piece(c,"siege_tower",at,land)
			SceneryArt.fire(c,at+Vector2(-20,-352),70,1.05,4,age)
			SceneryArt.fire(c,at+Vector2(46,-176),18,.55,2,age)
		"burning_house":
			SceneryArt.piece(c,"burning_house",at,land)
			SceneryArt.fire(c,at+Vector2(0,-172),150,1.15,6,age)
			SceneryArt.fire(c,at+Vector2(-86,-140),30,.7,2,age)
			SceneryArt.smoke(c,at+Vector2(20,-240),Color("1a0d0c"),wind,age,170.0)
		"watchtower":
			SceneryArt.piece(c,"watchtower",at,land)
			SceneryArt.flag(c,"pennant",at+Vector2(2,-328),land,wind,age)
			if land==SceneryArt.CASTLE: SceneryArt.fire(c,at+Vector2(8,-300),60,.8,3,age)
		"broken_bridge": _broken_bridge(c,at,data,land,age)
		"stall":
			SceneryArt.piece(c,"stall",at,land)
			SceneryArt.cloth(c,"noren",at+Vector2(-54,-112),land,wind,age)
		"beams":
			SceneryArt.piece(c,"beams",at,land)
			# The top beam still smoulders.
			for k in 3:
				var place: Vector2=at+Vector2(-130+k*112,-328)
				SceneryArt.glow(c,place,54,Color(1,.45,.14,.16+.10*sin(age*3.4+k*2.0)))
				if k!=1: SceneryArt.flame(c,place+Vector2(0,2),.42+.1*k,k*.3,age)

static func _hash(i: int) -> float:
	return fposmod(sin(float(i)*12.9898+4.1)*43758.5453,1.0)

## Water over the edge of the cliff beside it, down to `at.y`: two curtains that run at their own
## speed, foam at the foot, spray above it.
static func _waterfall(c: CanvasItem,at: Vector2,data: Dictionary,land: int,age: float) -> void:
	var cliff: Rect2=Scenery.cliff_beside(data,at)
	if not cliff.has_area(): return
	var right: bool=absf(cliff.position.x-at.x)<absf(cliff.end.x-at.x)
	var wide: float=FALL_WIDE*DOT
	var edge: float=cliff.position.x if right else cliff.end.x
	var x0: float=edge-wide if right else edge
	# From the very top of the cliff, also when a cave divides it.
	var top: float=cliff.position.y
	for rect: Rect2 in data.platforms:
		if rect.size.y>=Scenery.GROUND_DEPTH and absf((rect.position.x if right else rect.end.x)-edge)<2.0: top=minf(top,rect.position.y)
	var high: float=(at.y-top)/DOT
	for k in 2:
		var run: float=fposmod(-age*(78.0+k*34.0),WATER_HIGH)
		SceneryArt.part(c,"water",Vector2(x0+k*4.0,top+2.0),Rect2(2.0+k*2.0,roundf(run),FALL_WIDE-k*4.0,high-1.0),land,Color(1,1,1,.92 if k==0 else .5))
	# The stream that feeds it runs over the top of the cliff.
	c.draw_rect(Rect2(edge if right else edge-84.0,top,84,2),Color(.86,.96,1,.9))
	c.draw_rect(Rect2(edge+6.0 if right else edge-64.0,top+2,58,2),Color(.62,.84,.94,.7))
	for k in 3: SceneryArt.frame(c,"foam",Vector2(x0+wide*(.12+k*.38),at.y+6.0),land,int(age*9.0)+k*2,FOAM_FRAMES)
	for k in 5:
		var puff: float=fposmod(age*.55+k*.21,1.0)
		SceneryArt.glow(c,Vector2(x0+wide*_hash(k+60),at.y-6-puff*46),20+puff*34,Color(.92,.97,1,.26*(1.0-puff)))

## A mill whose wheel still turns; nobody has ground rice here for years.
static func _mill(c: CanvasItem,at: Vector2,land: int,age: float) -> void:
	SceneryArt.piece(c,"mill",at+Vector2(66,0),land)
	SceneryArt.glow(c,at+Vector2(97,-85),54,Color(1,.74,.36,.24+.04*sin(age*2.0)))
	var axle: Vector2=at+Vector2(-22,-62)
	SceneryArt.post(c,axle.x,axle.y,at.y,SceneryArt.PLAIN_POST,land)
	SceneryArt.frame(c,"wheel",axle+Vector2(0,68),land,int(age*WHEEL_FRAMES/SPOKE_SECONDS),WHEEL_FRAMES)
	for k in 5:
		# Drops from the paddles that have just come up.
		var fall: float=fposmod(age*1.6+k*.2,1.0)
		c.draw_rect(Rect2((axle+Vector2(-54+k*9,10+fall*46+absf(k-2)*6)).round(),Vector2(2,4)),Color(.80,.92,1,.8*(1.0-fall)))

## The bandits' camp: a tent, a cooking fire, and what they took from the road.
static func _camp(c: CanvasItem,at: Vector2,land: int,age: float,wind: float) -> void:
	SceneryArt.piece(c,"tent",at+Vector2(-64,0),land)
	SceneryArt.flag(c,"pennant",at+Vector2(-72,-108),land,wind,age)
	SceneryArt.glow(c,at+Vector2(40,-16),86,Color(1,.60,.25,.30+.05*sin(age*9.0)))
	SceneryArt.piece(c,"campfire",at+Vector2(41,0),land)
	SceneryArt.flame(c,at+Vector2(34,-4),.36,.0,age)
	SceneryArt.flame(c,at+Vector2(48,-4),.30,.5,age)
	SceneryArt.smoke(c,at+Vector2(40,-52),Color(.75,.75,.78,.8),wind,age,80.0)
	SceneryArt.piece(c,"chest",at+Vector2(98,0),land)

## What is left of a bridge: posts on both banks, and planks that hang from one rope.
static func _broken_bridge(c: CanvasItem,at: Vector2,data: Dictionary,land: int,age: float) -> void:
	var left:=Vector2(-INF,0)
	var right:=Vector2(INF,0)
	for rect: Rect2 in data.get("platforms",[]):
		if rect.size.y<Scenery.GROUND_DEPTH: continue
		if rect.end.x<=at.x and rect.end.x>left.x: left=Vector2(rect.end.x,rect.position.y)
		if rect.position.x>=at.x and rect.position.x<right.x: right=rect.position
	if left.x==-INF or right.x==INF: return
	for bank: Vector2 in [left+Vector2(-14,0),right+Vector2(14,0)]: SceneryArt.post(c,bank.x,bank.y-48,bank.y+2,SceneryArt.PLAIN_POST,land)
	var swing: float=sin(age*1.1)*3
	var before: Vector2=left+Vector2(-14,-40)
	for k in range(1,6):
		var next: Vector2=left+Vector2(-14+k*4+swing*k*.2,-40+k*26)
		rope(c,before,next)
		if k>1: SceneryArt.piece(c,"plank",next+Vector2(6,6),land)
		before=next
	rope(c,right+Vector2(14,-40),right+Vector2(2+swing*.4,24))
	SceneryArt.piece(c,"plank",right+Vector2(2+swing*.4,34),land)

## A rope: light above, dark below.
static func rope(c: CanvasItem,from: Vector2,to: Vector2,thick: float=2.0) -> void:
	c.draw_line(from+Vector2(0,thick),to+Vector2(0,thick),Color("5a4526"),thick)
	c.draw_line(from,to,Color("cbb070"),thick)
