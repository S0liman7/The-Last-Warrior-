class_name Scenery
extends RefCounted
## What holds up every piece of scenery, so that nothing on the road floats.
##
## Rooms place their scenery by hand (the "decor" and "objects" lists in RoninWorld). This script
## knows how wide each piece's feet are, and finds the ground, the ledge or the cliff around a
## point. The drawing code (scripts/world_details.gd) uses it to give bells, flags and lantern
## strings real posts, and tests/scenery_test.gd uses it to check all the rooms, so that a sign can
## no longer end up over a pit. Free of autoload names, like RoninWorld.

## Left and right end of what touches the ground, measured from the piece's place (px).
const FEET: Dictionary={
	"torii":Vector2(-49,49),"stone_lantern":Vector2(-14,14),"bamboo":Vector2(-40,56),"cart":Vector2(-38,34),
	"jizo":Vector2(-12,12),"moon_shrine":Vector2(-60,60),"banner":Vector2(-2,2),"weapon_rack":Vector2(-50,50),
	"pine":Vector2(-5,5),"shrine_hall":Vector2(-160,160),"reeds":Vector2(-40,43),"stilt_house":Vector2(-70,73),
	"lantern_post":Vector2(-3,3),"snow_rock":Vector2(-50,52),"castle_wall":Vector2(-180,180),
	"burning_house":Vector2(-100,100),"beams":Vector2(-220,220),"cherry_tree":Vector2(-40,40),
	"mushrooms":Vector2(-24,31),"ema_rack":Vector2(-50,50),"offering_box":Vector2(-34,34),
	"fishing_net":Vector2(-56,56),"barrels":Vector2(-34,34),"crates":Vector2(-60,20),"anvil":Vector2(-12,12),
	"fallen_banner":Vector2(-70,60),
	# Things the ronin can use: signs with their roof, the master's stones, shrines, doors, people,
	# the last stone.
	"sign":Vector2(-34,34),"stone":Vector2(-27,27),"checkpoint":Vector2(-34,34),"door":Vector2(-50,50),"npc":Vector2(-16,16),"memorial":Vector2(-26,26)}
## Pieces hung between two posts: how far each post stands from the middle (px).
const POSTS: Dictionary={"bell":56.0,"prayer_flags":180.0,"lantern_string":210.0}
## Plants may grow around a gate or behind a sign; built things keep clear of each other.
const PLANTS: Array[String]=["bamboo","reeds","pine","mushrooms"]
## A platform at least this deep is real ground; thinner ones are ledges.
const GROUND_DEPTH: float=55.0

## Every surface of a room: its platforms and the floors that can give way.
static func surfaces(data: Dictionary) -> Array:
	return data.get("platforms",[])+data.get("crumble",[])+data.get("collapse",[])

## Height of the first surface at or below a point, or INF over a drop. `ground_only` looks past
## thin ledges, down to real ground.
static func ground_below(data: Dictionary,at: Vector2,ground_only: bool=false) -> float:
	var best: float=INF
	for rect: Rect2 in surfaces(data):
		if ground_only and rect.size.y<GROUND_DEPTH: continue
		if at.x>=rect.position.x and at.x<=rect.end.x and rect.position.y>=at.y-1.0: best=minf(best,rect.position.y)
	return best

## The nearest platform above a point (an empty rectangle under the open sky).
static func ledge_above(data: Dictionary,at: Vector2) -> Rect2:
	var best:=Rect2()
	for rect: Rect2 in surfaces(data):
		if at.x<rect.position.x or at.x>rect.end.x or rect.end.y>at.y+1.0: continue
		if not best.has_area() or rect.end.y>best.end.y: best=rect
	return best

## The block of ground whose side is nearest to a point halfway down it (a waterfall's cliff).
static func cliff_beside(data: Dictionary,at: Vector2,reach: float=140.0) -> Rect2:
	var best:=Rect2()
	var nearest: float=reach
	for rect: Rect2 in data.get("platforms",[]):
		if rect.size.y<GROUND_DEPTH or rect.position.y>at.y-40.0 or rect.end.y<at.y: continue
		var distance: float=minf(absf(rect.position.x-at.x),absf(rect.end.x-at.x))
		if distance<nearest:
			nearest=distance
			best=rect
	return best

## True when the whole width of a piece's feet rests on ground at its own height.
static func stands(data: Dictionary,kind: String,at: Vector2) -> bool:
	var feet: Vector2=FEET[kind]
	var x: float=at.x+feet.x
	while x<at.x+feet.y+8.0:
		if absf(ground_below(data,Vector2(minf(x,at.x+feet.y),at.y))-at.y)>1.0: return false
		x+=8.0
	return true

## The gate that frames the left (0) or right (1) exit, or an empty rectangle without an exit.
static func exit_gate(data: Dictionary,side: int) -> Rect2:
	if str(data.get("left" if side==0 else "right","")).is_empty(): return Rect2()
	var x: float=82.0 if side==0 else data.size.x-82.0
	return Rect2(x-56.0,float(data.get("exit_left_y" if side==0 else "exit_right_y",640.0))-136.0,112.0,136.0)

## True when a torii stands in an exit and takes the place of the plain gate.
static func torii_in(data: Dictionary,gate: Rect2) -> bool:
	for item in data.get("decor",[]):
		if item[0]=="torii" and absf(item[1].x-gate.get_center().x)<1.0 and absf(item[1].y-gate.end.y)<1.0: return true
	return false
