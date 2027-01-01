extends Node2D
## Small plants and finds along the road: ferns and bluebells in the forest, the red lilies of the far
## shore at the temple, irises and pale mushrooms in the marsh, berries under the snow, arrows and
## roof tiles at the castle. Plants lean in the wind, bend under whoever walks through them, and fall
## when a blade goes through them. Decoration only: nothing here can be stood on, taken or hit.
## Where they stand comes from the room's seed, so every visit looks the same. The pictures are
## painted by tools/generate_plant_art.gd, eight cells to a land.
const STRIPS: Array=[preload("res://art/plants/forest.png"),preload("res://art/plants/temple.png"),preload("res://art/plants/swamp.png"),
	preload("res://art/plants/snow.png"),preload("res://art/plants/castle.png"),preload("res://art/plants/dawn.png")]
const DAWN: int=5
## A cell in dots, and how many pixels a dot is.
const CELL:=Vector2(26,20)
const DOT: float=2.0
## The cells of each land that are no plants: they neither bend nor fall.
const HARD: Array=[[],[3,4],[6],[2,6],[0,1,2,3,5,7],[2,4]]
## What flies up when a plant of this land is cut or brushed.
const BITS: Array[Color]=[Color("7fb84e"),Color("d8452e"),Color("6f9a62"),Color("e6edf5"),Color("5a4038"),Color("8cc458")]
## How far apart they stand: from, to (px), and how many of the places stay empty.
const APART:=Vector2(30,104)
const EMPTY: float=.22
## Nothing grows this close to something he can use (px).
const KEEP_CLEAR: float=40.0
## One plant in so many stands in front of him.
const IN_FRONT: int=4
## Springs: how hard a plant rises again, how soon it is still, how far it can lean.
const STIFF: float=95.0
const DAMPED: float=8.5
const LEAN_MOST: float=1.15
## How far from his feet plants give way (px), and how much the wind moves them.
const TREAD: float=26.0
const WIND: float=.0035
## What is left of a plant that was cut (dots).
const STUB: float=4.0
## Seconds before a plant that was brushed can rustle again, and how often it loses a leaf.
const RUSTLE_AGAIN: float=1.1
const LOSES_A_LEAF: float=.4
var data: Dictionary
var seed_value: int=0
var land: int=0
## Every plant: x, y (its foot), cell, hard, front, flip, lean, speed, cut, rested.
var plants: Array[Dictionary]=[]
var front: Node2D
var age: float=0.0
var seen:=Rect2(-99999,-99999,199998,199998)
var _walkers: Array=[]
var _quiet: float=0.0

func _ready() -> void:
	z_index=-1
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	front=Node2D.new()
	front.name="Front"
	front.z_index=3
	front.draw.connect(_paint.bind(front,true))
	add_child(front)
	if data.is_empty(): return
	var view: String=data.get("view","open")
	# Nothing grows under a roof, behind the mirror or on the mats of an inn.
	if view in ["interior","mirror","quiet_inn"]: return
	land=DAWN if view=="dawn" else clampi(int(data.region),0,4)
	for index in data.platforms.size(): _plant(data.platforms[index],index)

func _hash(a: int,b: int) -> float: return fposmod(sin(float(a%9973)*12.9898+b*78.233+float(seed_value%1013))*43758.5453,1.0)

func _plant(rect: Rect2,index: int) -> void:
	if rect.size.y<Scenery.GROUND_DEPTH or rect.size.x<100.0 or data.get("inner",[]).has(rect): return
	var x: float=rect.position.x+12.0+_hash(index,1)*40.0
	var k: int=0
	while x<rect.end.x-12.0:
		k+=1
		var at:=Vector2(roundf(x),rect.position.y)
		x+=lerpf(APART.x,APART.y,_hash(index*131+k,2))
		if _hash(index*131+k,3)<EMPTY or not _free(at): continue
		var cell: int=int(_hash(index*131+k,4)*8.0)
		plants.append({"at":at,"cell":cell,"hard":cell in HARD[land],"front":k%IN_FRONT==0 and cell not in HARD[land],"flip":_hash(index*131+k,5)<.5,
			"lean":0.0,"speed":0.0,"cut":false,"rested":0.0,"own":_hash(index*131+k,6)*TAU})

func _free(at: Vector2) -> bool:
	for thing: Array in data.get("objects",[]):
		if absf(thing[1].x-at.x)<KEEP_CLEAR and absf(thing[1].y-at.y)<90.0: return false
	for rect: Rect2 in data.platforms:
		if rect.grow_individual(6,0,6,0).has_point(at+Vector2(0,-12)): return false
	for rect: Rect2 in data.get("spikes",[])+data.get("ice",[])+data.get("caves",[]):
		if rect.grow(14.0).has_point(at): return false
	for side in 2:
		if Scenery.exit_gate(data,side).grow(8.0).has_point(at): return false
	return true

func _process(delta: float) -> void:
	age+=delta
	_quiet=maxf(0.0,_quiet-delta)
	if plants.is_empty(): return
	seen=(get_canvas_transform().affine_inverse()*get_viewport_rect()).grow(40.0)
	var room=get_parent()
	var ronin=get_tree().get_first_node_in_group("player")
	if not is_instance_valid(ronin) or ronin.get_parent()!=room: ronin=null
	# Everybody who walks here: where his feet are, how wide he is, how fast he goes.
	_walkers.clear()
	if ronin!=null: _walkers.append([ronin.position,TREAD,ronin.velocity.x])
	for foe in get_tree().get_nodes_in_group("enemies"):
		if foe is CharacterBody2D and seen.has_point(foe.position): _walkers.append([foe.position,TREAD,foe.velocity.x])
	if is_instance_valid(room.get("boss")) and not room.boss.health.dead: _walkers.append([room.boss.position,TREAD+room.boss.profile.body_size.x*.4,room.boss.velocity.x])
	var blade: Rect2=ronin.katana.box() if ronin!=null and ronin.katana.active else Rect2()
	if blade.has_area(): blade.position-=room.global_position
	for plant in plants:
		if plant.hard or not seen.has_point(plant.at): continue
		var at: Vector2=plant.at
		var goal: float=room.air_at(at)*WIND+sin(age*2.1+plant.own)*.045
		for walker: Array in _walkers:
			var away: float=at.x-walker[0].x
			if absf(away)>walker[1] or absf(walker[0].y-at.y)>46.0: continue
			goal+=(signf(away) if absf(away)>4.0 else signf(walker[2]))*(1.0-absf(away)/walker[1]*.55)
			if absf(walker[2])>90.0 and plant.rested<=0.0 and not plant.cut: _rustle(plant,walker[2])
		plant.rested=maxf(0.0,plant.rested-delta)
		plant.speed+=((goal-plant.lean)*STIFF-plant.speed*DAMPED)*delta
		plant.lean=clampf(plant.lean+plant.speed*delta,-LEAN_MOST,LEAN_MOST)
		if blade.has_area() and not plant.cut and blade.intersects(Rect2(at.x-12,at.y-30,24,26)): cut(plant,signf(at.x-ronin.position.x))
	queue_redraw()
	front.queue_redraw()

func _rustle(plant: Dictionary,way: float) -> void:
	plant.rested=RUSTLE_AGAIN
	if _hash(int(age*60.0),int(plant.at.x))<LOSES_A_LEAF: _fly(plant,1,signf(way)*40.0)
	if _quiet<=0.0:
		_quiet=.45
		Sound.play("leaves",-31.0,.9+.25*_hash(int(age*60.0),7))

## The blade goes through it: the upper part flies off in pieces, a stub stays until he comes back.
func cut(plant: Dictionary,way: float) -> void:
	plant.cut=true
	_fly(plant,6,way*110.0)
	if _quiet<=0.0 or _quiet>.1:
		_quiet=.1
		Sound.play("leaves",-20.0,1.0+.2*_hash(int(age*60.0),9))

func _fly(plant: Dictionary,amount: int,push: float) -> void:
	var fx=get_parent().get("fx")
	if fx!=null: fx.leaf(plant.at+Vector2(0,-16),BITS[land],amount,push)

func _draw() -> void: _paint(self,false)

func _paint(canvas: Node2D,ahead: bool) -> void:
	for plant in plants:
		if plant.front!=ahead or not seen.has_point(plant.at): continue
		var high: float=STUB if plant.cut else CELL.y
		var from:=Rect2(Vector2(plant.cell*CELL.x,CELL.y-high),Vector2(CELL.x,high))
		var to:=Rect2(Vector2(-CELL.x*.5-.5,-high)*DOT,Vector2(CELL.x,high)*DOT)
		# Leaning is a shear: the foot stays where it is.
		canvas.draw_set_transform_matrix(Transform2D(Vector2(-1 if plant.flip else 1,0),Vector2(-plant.lean,1),plant.at+Vector2(0,3 if ahead else 1)))
		canvas.draw_texture_rect_region(STRIPS[land],to,from)
	canvas.draw_set_transform(Vector2.ZERO)
