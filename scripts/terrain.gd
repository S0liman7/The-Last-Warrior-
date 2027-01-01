extends StaticBody2D
## One exact collider, drawn as its region's ground: earth and bamboo poles, temple stone and
## lacquered beams, swamp mud and boardwalks, snow-capped rock and ice, or scorched castle stone.
## The pictures are painted (GroundArt); this script knows which of them a block needs, and where
## its faces are open. Icy stretches get a glassy overlay (the room makes them slippery).
@export var dimensions:=Vector2(200,30)
@export var region: int=0
var decoration_seed: int=1
var icy: bool=false
## Inside a building (the dojo, the keep): drawn as a wooden floor instead of open ground.
var interior: bool=false
## A ledge of poles or planks: he jumps up through it, and drops through it with down and jump.
var ledge: bool=false
## Rock deep inside a cliff, around a hidden cave: no grass and no lip, so that nothing gives it away.
var inner: bool=false
## The black water behind the mirror. It draws itself (scripts/world/mirror_lake.gd).
var glass: bool=false
## Ice rectangles in room space that lie on this platform's top.
var ice_spans: Array=[]
## Everything solid in the room (rectangles): a face that touches a neighbour is not drawn.
var neighbours: Array=[]
## The room's grass shader; blades are drawn on their own node so that only they bend.
var grass_material: ShaderMaterial

func _ready() -> void:
	collision_layer=1
	collision_mask=0
	var collider:=CollisionShape2D.new()
	var shape:=RectangleShape2D.new()
	shape.size=dimensions
	collider.position=dimensions/2
	collider.shape=shape
	collider.one_way_collision=ledge
	if ledge: add_to_group("ledges")
	add_child(collider)
	GroundArt.prepare(self)
	if region in [0,2] and dimensions.y>=55 and not glass and not inner and not (interior and dimensions.x>=120) and not _palisade():
		var blades:=Node2D.new()
		blades.name="Grass"
		blades.material=grass_material
		add_child(blades)
		blades.draw.connect(_draw_grass.bind(blades))

func _hash(i: int) -> float:
	return fposmod(sin(float(i*131+decoration_seed)*12.9898)*43758.5453,1.0)

## A tall, narrow wall in the forest is a palisade of bamboo poles, not a pillar of earth.
func _palisade() -> bool:
	return region==0 and dimensions.x<50 and dimensions.y>=100

func _draw_palisade(p: Dictionary) -> void:
	var w: float=dimensions.x
	var h: float=dimensions.y
	draw_rect(Rect2(0,4,w,h-6),p.top.darkened(.55))
	var poles: int=int(w/8.0)
	var wide: float=w/poles
	for k in poles:
		var x: float=k*wide
		var top: float=[0.0,5.0,2.0,7.0][k%4]
		var pole: Color=p.trim.darkened(.08*(k%2))
		draw_rect(Rect2(x,top,wide-1,h-top-[0.0,4.0,1.0,5.0][k%4]),pole)
		draw_rect(Rect2(x,top,2,h-top-4),p.edge.darkened(.05))
		draw_rect(Rect2(x+wide-3,top,2,h-top-4),p.top)
		for y in range(16+k*9,int(h)-8,34): draw_rect(Rect2(x,y,wide-1,2),p.top.darkened(.4))
	for y in [14.0,h*.5,h-22.0]:
		draw_rect(Rect2(-2,y,w+4,6),Color("c9a46a"))
		draw_rect(Rect2(-2,y+2,w+4,1),Color("8a6a3c"))
		draw_rect(Rect2(-2,y+5,w+4,1),Color("8a6a3c"))

func _draw() -> void:
	if glass: return
	var p: Dictionary=RoninWorld.region(region)
	if inner: draw_rock(self,Rect2(Vector2.ZERO,dimensions),region,position)
	elif _palisade(): _draw_palisade(p)
	elif dimensions.y<55: GroundArt.ledge(self,dimensions,region)
	elif interior and dimensions.x>=120:
		GroundArt.boards(self,dimensions,region,position)
		var deep: float=GroundArt.floor_deep()
		for side in 2:
			for open: Vector2 in open_faces(side): GroundArt.face(self,dimensions,region,position,side,maxf(open.x,deep),open.y)
	else: _draw_block()
	for span: Rect2 in ice_spans:
		var from: float=maxf(0.0,span.position.x-position.x)
		var to: float=minf(dimensions.x,span.end.x-position.x)
		if to<=from: continue
		draw_rect(Rect2(from,0,to-from,7),Color("bfe6f7"))
		draw_rect(Rect2(from,0,to-from,2),Color("ffffff"))
		for x in range(int(from)+6,int(to)-6,28):
			draw_rect(Rect2(x,3,8,1),Color("ffffff",.8))

## The dark inside of a cliff, the same wherever it is drawn: `origin` is its place in the room.
static func draw_rock(canvas: CanvasItem,rect: Rect2,of_region: int,origin: Vector2) -> void:
	GroundArt.rock(canvas,rect,of_region,origin)

func _draw_block() -> void:
	GroundArt.block(self,dimensions,region,position,Vector2(_step_down(0),_step_down(1)))
	_draw_buried()
	for side in 2:
		for open: Vector2 in open_faces(side): GroundArt.face(self,dimensions,region,position,side,open.x,open.y)
	GroundArt.lip(self,dimensions,region,position)

## The stretches (from, to) of the left (0) or right (1) face that no other block touches.
func open_faces(side: int) -> Array[Vector2]:
	var x: float=position.x if side==0 else position.x+dimensions.x
	var open: Array[Vector2]=[Vector2(0,dimensions.y)]
	for other: Rect2 in neighbours:
		if side==0 and (other.end.x<x-1.0 or other.position.x>x-2.0): continue
		if side==1 and (other.position.x>x+1.0 or other.end.x<x+2.0): continue
		var from: float=other.position.y-position.y
		var to: float=other.end.y-position.y
		var rest: Array[Vector2]=[]
		for span in open:
			if to<=span.x or from>=span.y:
				rest.append(span)
				continue
			if from>span.x: rest.append(Vector2(span.x,from))
			if to<span.y: rest.append(Vector2(to,span.y))
		open=rest
	return open

## How much lower the ground begins that touches this block on the left (0) or right (1); 0: nothing.
func _step_down(side: int) -> float:
	var x: float=position.x if side==0 else position.x+dimensions.x
	for other: Rect2 in neighbours:
		var touches: bool=absf(other.end.x-x)<2.0 if side==0 else absf(other.position.x-x)<2.0
		var down: float=other.position.y-position.y
		if touches and down>4.0 and down<dimensions.y and other.size.y>55.0: return down
	return 0.0

## Old things in the ground, where there is room for them. Neighbours never show the same thing.
func _draw_buried() -> void:
	var half: Vector2=GroundArt.CELL
	if dimensions.x<half.x*2.0+40.0 or dimensions.y<half.y*2.0+44.0: return
	var places: int=maxi(1,int(dimensions.x/GroundArt.BURIED_EVERY))
	for k in places:
		if places==1 and _hash(5)<.4: return
		var room_for: float=dimensions.x/places-half.x*2.0-20.0
		var x: float=(k+.5)*dimensions.x/places+(_hash(k*3+1)-.5)*room_for
		var y: float=44.0+half.y+_hash(k*3+2)*minf(dimensions.y-half.y*2.0-44.0,96.0)
		var kind: int=posmod(int((position.x+x)/GroundArt.BURIED_EVERY)*5+int(position.y/90.0),GroundArt.BURIED_KINDS)
		GroundArt.buried(self,Vector2(x,y),region,kind)

## Blades of grass in the bamboo forest, reeds in the swamp (drawn once; the shader moves them).
func _draw_grass(blades: Node2D) -> void:
	var p: Dictionary=RoninWorld.region(region)
	var w: float=dimensions.x
	if region==0:
		for x in range(4,int(w)-4,9):
			var tall: int=2+int(_hash(x)*5)
			blades.draw_rect(Rect2(x,-tall,2,tall),p.trim)
			if _hash(x+3)>.7: blades.draw_rect(Rect2(x+2,-tall+2,2,tall-2),p.top)
	else:
		for x in range(6,int(w)-6,13):
			if _hash(x)>.5:
				var tall: int=6+int(_hash(x+2)*16)
				blades.draw_rect(Rect2(x,-tall,2,tall),Color("5d6b40"))
				blades.draw_rect(Rect2(x-1,-tall,4,3),Color("8a7a4a"))
