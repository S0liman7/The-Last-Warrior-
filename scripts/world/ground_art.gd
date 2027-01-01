class_name GroundArt
extends RefCounted
## Lays the painted ground of the five lands (art/ground/, painted by tools/generate_ground_art.gd).
## Every picture repeats, and is laid in the coordinates of the room: where two blocks, or a cliff
## and the cave hidden in it, touch each other, the stones simply go on. One dot is two pixels.
## A canvas that uses this needs `texture_repeat` switched on (see `prepare`).
const DOT: float=2.0
const BODY: Array[Texture2D]=[preload("res://art/ground/body_bamboo.png"),preload("res://art/ground/body_temple.png"),preload("res://art/ground/body_swamp.png"),
	preload("res://art/ground/body_snow.png"),preload("res://art/ground/body_castle.png")]
const LIP: Array[Texture2D]=[preload("res://art/ground/lip_bamboo.png"),preload("res://art/ground/lip_temple.png"),preload("res://art/ground/lip_swamp.png"),
	preload("res://art/ground/lip_snow.png"),preload("res://art/ground/lip_castle.png")]
const SIDE: Array[Texture2D]=[preload("res://art/ground/side_bamboo.png"),preload("res://art/ground/side_temple.png"),preload("res://art/ground/side_swamp.png"),
	preload("res://art/ground/side_snow.png"),preload("res://art/ground/side_castle.png")]
const BURIED:=preload("res://art/ground/buried.png")
const LEDGES:=preload("res://art/ground/ledges.png")
const FLOORS:=preload("res://art/ground/floors.png")
const CELLAR:=preload("res://art/ground/cellar.png")
const BROKEN:=preload("res://art/ground/broken.png")
const LANTERN:=preload("res://art/ground/lantern.png")
const SHADE:=preload("res://art/ground/shade.png")
## How dark it is down there, by land (on top of the painted ground).
const DEPTH: Array[float]=[.60,.58,.62,.56,.60]
## The dark begins this far below the edge, and is complete SHADE's height further down (px).
const DARK_FROM: float=24.0
const DARK_HIGH: float=96.0
## Sizes of the painted pieces, in dots (see the generator).
const SIDE_WIDE: float=12.0
const CELL:=Vector2(52,36)
const BURIED_KINDS: int=6
const LEDGE_END: float=16.0
const LEDGE_MIDDLE: float=64.0
const LEDGE_HIGH: float=30.0
const BROKEN_ROW: float=14.0
const BROKEN_HIGH: float=12.0
const BOARD_HIGH: float=11.0
## About one buried thing on this many pixels of road.
const BURIED_EVERY: float=430.0
## Next to a lower neighbour the dark rises in steps of this width, over at most this length (px).
const RISE_STEP: float=8.0
const RISE_LONG: float=112.0
## The posts under a floor: one every BAY pixels, the first bay's middle at BAY_MIDDLE.
const BAY: float=128.0
const BAY_MIDDLE: float=92.0
const CELLAR_FLOOR: float=182.0

static func prepare(canvas: CanvasItem) -> void:
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED

static func _land(region: int) -> int: return clampi(region,0,BODY.size()-1)

## A piece of a repeating picture, so that it fits its neighbours: `origin` is the canvas in the room.
static func _lay(canvas: CanvasItem,picture: Texture2D,rect: Rect2,origin: Vector2,colour: Color=Color.WHITE) -> void:
	if rect.size.x<=0 or rect.size.y<=0: return
	canvas.draw_texture_rect_region(picture,rect,Rect2((origin+rect.position)/DOT,rect.size/DOT),colour)

static func _deep(region: int) -> Color:
	return Color(RoninWorld.region(region).ground_dark.darkened(.45),DEPTH[_land(region)])

## The dark inside of a cliff, the same wherever it is drawn.
static func rock(canvas: CanvasItem,rect: Rect2,region: int,origin: Vector2) -> void:
	_lay(canvas,BODY[_land(region)],rect,origin)
	canvas.draw_rect(rect,_deep(region))

## A block of open ground: what it is made of, and the dark below. `steps` tells how much lower the
## ground beside it is, left (x) and right (y); 0 where nothing lower touches it. There the dark
## begins at the neighbour's depth and rises towards the middle, so that no hard edge shows.
static func block(canvas: CanvasItem,size: Vector2,region: int,origin: Vector2,steps: Vector2=Vector2.ZERO) -> void:
	_lay(canvas,BODY[_land(region)],Rect2(Vector2.ZERO,size),origin)
	var dark: Color=_deep(region)
	var left: float=0.0
	var right: float=size.x
	for side in 2:
		var drop: float=steps.x if side==0 else steps.y
		if drop<=0: continue
		var long: float=minf(minf(RISE_LONG,drop*1.6),size.x*.5)
		var columns: int=int(long/RISE_STEP)
		for k in columns:
			var x: float=k*RISE_STEP if side==0 else size.x-(k+1)*RISE_STEP
			_dark(canvas,x,RISE_STEP,size.y,drop*(1.0-smoothstep(0.0,1.0,(k+.5)/columns)),origin,dark)
		if side==0: left=columns*RISE_STEP
		else: right=size.x-columns*RISE_STEP
	_dark(canvas,left,right-left,size.y,0.0,origin,dark)

static func _dark(canvas: CanvasItem,x: float,wide: float,high: float,from: float,origin: Vector2,dark: Color) -> void:
	from=snappedf(from,DOT)+DARK_FROM
	if wide<=0 or from>=high: return
	var grows: float=minf(DARK_HIGH,high-from)
	canvas.draw_texture_rect_region(SHADE,Rect2(x,from,wide,grows),Rect2((origin.x+x)/DOT,0,wide/DOT,grows/DOT),dark)
	if high>from+grows: canvas.draw_rect(Rect2(x,from+grows,wide,high-from-grows),dark)

static func lip(canvas: CanvasItem,size: Vector2,region: int,origin: Vector2) -> void:
	var picture: Texture2D=LIP[_land(region)]
	var high: float=minf(picture.get_height()*DOT,size.y)
	canvas.draw_texture_rect_region(picture,Rect2(0,0,size.x,high),Rect2(origin.x/DOT,0,size.x/DOT,high/DOT))

## The left (0) or the right (1) face of a block, from `top` to `bottom`. Its outer three dots reach
## beyond the block: decoration only.
static func face(canvas: CanvasItem,size: Vector2,region: int,origin: Vector2,side: int,top: float,bottom: float) -> void:
	if bottom<=top: return
	var wide: float=SIDE_WIDE*DOT
	var x: float=-3.0*DOT if side==0 else size.x+3.0*DOT-wide
	canvas.draw_texture_rect_region(SIDE[_land(region)],Rect2(x,top,wide,bottom-top),Rect2(side*SIDE_WIDE,(origin.y+top)/DOT,SIDE_WIDE,(bottom-top)/DOT))

## Something that lies in the ground (`kind` 0 to 5), its middle at `at`.
static func buried(canvas: CanvasItem,at: Vector2,region: int,kind: int) -> void:
	canvas.draw_texture_rect_region(BURIED,Rect2((at-CELL).round(),CELL*DOT),Rect2(kind*CELL.x,_land(region)*CELL.y,CELL.x,CELL.y))

## A thin ledge: two ends, and as many middle pieces as it needs. What hangs from it is drawn below it.
static func ledge(canvas: CanvasItem,size: Vector2,region: int) -> void:
	var row: float=_land(region)*LEDGE_HIGH
	var ends: float=minf(LEDGE_END*DOT,size.x*.5)
	var x: float=ends
	while x<size.x-ends:
		var wide: float=minf(LEDGE_MIDDLE*DOT,size.x-ends-x)
		canvas.draw_texture_rect_region(LEDGES,Rect2(x,0,wide,LEDGE_HIGH*DOT),Rect2(LEDGE_END,row,wide/DOT,LEDGE_HIGH))
		x+=wide
	canvas.draw_texture_rect_region(LEDGES,Rect2(0,0,ends,LEDGE_HIGH*DOT),Rect2(0,row,ends/DOT,LEDGE_HIGH))
	canvas.draw_texture_rect_region(LEDGES,Rect2(size.x-ends,0,ends,LEDGE_HIGH*DOT),Rect2(LEDGE_END*2.0+LEDGE_MIDDLE-ends/DOT,row,ends/DOT,LEDGE_HIGH))

## A floor that will not hold, or a part of it: `part` in the floor's own coordinates, drawn at `at`.
static func broken(canvas: CanvasItem,region: int,part: Rect2,at: Vector2,colour: Color=Color.WHITE) -> void:
	var high: float=minf(part.size.y,BROKEN_HIGH*DOT)
	canvas.draw_texture_rect_region(BROKEN,Rect2(at,Vector2(part.size.x,high)),Rect2(part.position.x/DOT,_land(region)*BROKEN_ROW,part.size.x/DOT,high/DOT),colour)

## The cracks in it, in the colour of the light behind them.
static func cracks(canvas: CanvasItem,size: Vector2,at: Vector2,colour: Color) -> void:
	var high: float=minf(size.y,BROKEN_HIGH*DOT)
	canvas.draw_texture_rect_region(BROKEN,Rect2(at,Vector2(size.x,high)),Rect2(0,BODY.size()*BROKEN_ROW,size.x/DOT,high/DOT),colour)

## Plain boards without posts: what moves over the water.
static func planks(canvas: CanvasItem,size: Vector2) -> void:
	canvas.draw_texture_rect_region(LEDGES,Rect2(0,0,size.x,BOARD_HIGH*DOT),Rect2(LEDGE_END,2.0*LEDGE_HIGH,minf(LEDGE_MIDDLE,size.x/DOT),BOARD_HIGH))

## How far down a wooden floor and its foundation reach (px); below them is the land's own rock.
static func floor_deep() -> float: return FLOORS.get_height()*.5*DOT

## The wooden floor of a hall, and what stands under it.
static func boards(canvas: CanvasItem,size: Vector2,region: int,origin: Vector2) -> void:
	var burnt: bool=region==4
	var high: float=FLOORS.get_height()*.5
	var shown: float=minf(high*DOT,size.y)
	canvas.draw_texture_rect_region(FLOORS,Rect2(0,0,size.x,shown),Rect2(origin.x/DOT,high if burnt else 0.0,size.x/DOT,shown/DOT))
	if size.y>shown: rock(canvas,Rect2(0,shown,size.x,size.y-shown),region,origin)
	if size.y<CELLAR_FLOOR: return
	# In about two of three bays something is kept, never the same thing twice in a row.
	for bay in range(int(ceilf((origin.x-BAY_MIDDLE+CELL.x)/BAY)),int((origin.x+size.x-BAY_MIDDLE-CELL.x)/BAY)+1):
		var odd: int=posmod(bay*bay*7+bay*3+int(origin.y),11)
		if odd<4: continue
		var kind: int=posmod(bay*5+int(origin.y/40.0),BURIED_KINDS)
		canvas.draw_texture_rect_region(CELLAR,Rect2(bay*BAY+BAY_MIDDLE-origin.x-CELL.x,CELLAR_FLOOR-CELL.y*DOT,CELL.x*DOT,CELL.y*DOT),
			Rect2(kind*CELL.x,CELL.y if burnt else 0.0,CELL.x,CELL.y))
