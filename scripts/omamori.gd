class_name Omamori
extends Resource
## One omamori: a prayer sewn into a small cloth pouch. Twelve of them hang along the road, and he
## ties on as many as his cords allow, at a shrine. Each is a file in data/omamori: open it in the
## Inspector to change what it costs and what it does.
##
## Every number below does nothing at its default, so a file only sets what its omamori changes.
## Those he wears are added up into one (see together), and the ronin's states read only that one:
## player.omamori.reach, for example.

## All twelve, in the order he meets them on the road.
const ORDER: Array[String]=["charm_well","charm_reed","charm_swallow","charm_water","charm_bamboo","charm_burr",
	"charm_temple","charm_daruma","charm_swamp","charm_fox","charm_snow","charm_castle"]

@export var title: String="Omamori"
## How many cords it takes to tie it on.
@export_range(1,4) var cost: int=1
@export_multiline var text: String=""
@export var cloth:=Color("b8392c")
@export_group("Blade")
## How fast his cuts are, how far his blade reaches, and how much of his recoil is left.
@export var cut_speed: float=1.0
@export var reach: float=1.0
@export_range(0.0,1.0) var recoil: float=1.0
## While only one health seal is left, his blows are this many times as strong.
@export var last_seal: int=1
@export_group("Spirit (Ki)")
## Spirit added to every cut that lands, and the share he pays of what a move costs.
@export var ki_per_cut: float=0.0
@export var ki_price: float=1.0
@export_group("Body")
## More health seals, and how fast he draws the Healing Breath.
@export var seals: int=0
@export var breath_speed: float=1.0
## Seconds added to his safety after a blow, and the damage done to whoever struck him up close.
@export var safe_time: float=0.0
@export var thorns: int=0
## The share left of the wait between two dashes, and seconds added to the moment of a parry.
@export var dash_rest: float=1.0
@export var parry_window: float=0.0

## The numbers that are multiplied when he wears several, and those that are added.
const SHARES: Array[String]=["cut_speed","reach","recoil","last_seal","ki_price","breath_speed","dash_rest"]
const AMOUNTS: Array[String]=["ki_per_cut","seals","safe_time","thorns","parry_window"]

## Each file is read once and then kept: one that hangs in view is drawn sixty times a second.
static var known: Dictionary={}

static func find(id: String) -> Omamori:
	if not known.has(id) and ORDER.has(id): known[id]=load("res://data/omamori/%s.tres" % id)
	return known.get(id)

## Everything he wears, added up into one omamori.
static func together(ids: Array[String]) -> Omamori:
	var all:=Omamori.new()
	for id in ids:
		var one:=find(id)
		for number in SHARES: all.set(number,all.get(number)*one.get(number))
		for number in AMOUNTS: all.set(number,all.get(number)+one.get(number))
	return all

## Where one that is still missing hangs, for the Omamori page.
static func where(id: String) -> String:
	var rooms: Dictionary=RoninWorld.all_rooms()
	for room_id: String in rooms:
		for object: Array in rooms[room_id].get("objects",[]):
			if object[0]=="charm" and object[2]==id: return ("Behind a cracked wall  ·  " if RoninWorld.CHARMS.has(id) else "On the road  ·  ")+str(rooms[room_id].name)
	return "Somewhere on the road"

# --- Drawing --------------------------------------------------------------------------------------
const INK:=Color("16121d")
const GOLD:=Color("e0b44a")
const LABEL:=Color("f1e7cf")
## The sign on each label, a few strokes on a 16 x 16 grid like the skill icons: [width, x, y, ...].
const SIGNS: Dictionary={
	"charm_well":[[2,-3,-6,-4,7],[2,4,-6,4,7],[2,-7,-2,7,-2],[2,-7,3,7,3]],
	"charm_reed":[[2,0,7,0,-7],[1.6,0,3,-5,-3],[1.6,0,0,5,-5],[3,0,-7,0,-3]],
	"charm_swallow":[[1.2,-8,-2,-5,-2],[3,-5,-2,-2,-1,2,1],[1.4,2,1,8,0],[1.4,2,1,6,5],[2,-2,-1,1,-5,6,-8],[2,-2,0,-2,4,1,8]],
	"charm_water":[[2,-7,-3,-4,-6,-1,-3,2,-6,5,-3,7,-5],[2,-7,2,-4,-1,-1,2,2,-1,5,2,7,0],[2,-7,7,-4,4,-1,7,2,4,5,7,7,5]],
	"charm_bamboo":[[3,-3,-7,-3,7],[1.4,-5,-2,-1,-2],[1.4,-5,3,-1,3],[1.8,-2,-4,5,-7],[1.8,-2,1,6,-2],[1.8,-2,5,5,3]],
	"charm_burr":[[2,0,-7,0,7],[2,-7,0,7,0],[1.6,-5,-5,5,5],[1.6,-5,5,5,-5],[3,-2,-2,2,2],[3,-2,2,2,-2]],
	"charm_temple":[[2,-6,5,-4,2,-4,-3,-2,-6,2,-6,4,-3,4,2,6,5,-6,5],[2.4,0,5,0,8],[1.4,-4,-1,4,-1]],
	"charm_daruma":[[2,0,-7,-5,-4,-7,1,-4,6,4,6,7,1,5,-4,0,-7],[2.4,-3,-1,-2,-1],[2.4,2,-1,3,-1],[1.4,-3,3,0,4,3,3]],
	"charm_swamp":[[2,-3,-6,3,-6],[2,-3,-6,-6,-2,-6,3,-3,6],[2,3,-6,6,-2,6,3,3,6],[2,-3,6,3,6],[1.2,-6,-2,6,-2],[1.2,-6,2,6,2]],
	"charm_fox":[[2,-6,-6,-3,-2,3,-2,6,-6],[2,-6,-6,-6,1,0,7,6,1,6,-6],[2,-3,1,-2,2],[2,2,2,3,1]],
	"charm_snow":[[1.2,-7,-6,-4,-7],[2,-4,-7,-2,-6,-3,-3,-1,0],[3.4,-1,1,4,1],[2.4,4,1,7,4],[1.3,1,2,1,8],[1.3,3,2,3,5,4,8]],
	"charm_castle":[[2,0,-7,4,-1,5,3,2,7,-2,7,-5,3,-3,-1,-1,1,0,-7],[2,0,2,2,5,-1,5,0,2]]}

## Draws a pouch around a point. One he has not found is only a dark shape.
static func paint(canvas: CanvasItem,id: String,at: Vector2,height: float,found: bool=true) -> void:
	var one:=find(id)
	var unit: float=height/26.0
	var pouch:=PackedVector2Array()
	for corner: Vector2 in [Vector2(-8,-6),Vector2(-6,-9),Vector2(6,-9),Vector2(8,-6),Vector2(8,12),Vector2(-8,12)]: pouch.append(at+corner*unit)
	canvas.draw_colored_polygon(pouch,one.cloth if found else Color(INK,.7))
	pouch.append(pouch[0])
	canvas.draw_polyline(pouch,INK if found else Color("3b4350"),maxf(1.0,unit*.9))
	if not found: return
	canvas.draw_rect(Rect2(at+Vector2(-7.5,-6)*unit,Vector2(15,2)*unit),GOLD)
	canvas.draw_arc(at+Vector2(0,-11)*unit,2.2*unit,0,TAU,12,GOLD,maxf(1.0,unit))
	canvas.draw_rect(Rect2(at+Vector2(-5.5,-2.5)*unit,Vector2(11,13)*unit),LABEL)
	if height>=40.0: RoninSkills.draw_strokes(canvas,SIGNS[id],at+Vector2(0,4)*unit,8.5*unit,INK)
