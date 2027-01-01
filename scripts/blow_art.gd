class_name BlowArt
extends RefCounted
## The pictures of everything that is thrown, called down or let rise in a fight, by a guardian or by the
## ronin's secret arts. Painted by tools/generate_missile_art.gd and tools/generate_force_art.gd: one dot
## is one pixel, and what moves along the floor runs to the right. Only the looks are here; how big a blow
## is and when it can hurt stays with whoever strikes it.
const PICTURES: Dictionary={
	"kunai":preload("res://art/blows/kunai.png"),"feather":preload("res://art/blows/feather.png"),"arrow":preload("res://art/blows/arrow.png"),
	"ice_arrow":preload("res://art/blows/ice_arrow.png"),"spit":preload("res://art/blows/spit.png"),"pin":preload("res://art/blows/pin.png"),"web":preload("res://art/blows/web.png"),
	"web_drop":preload("res://art/blows/web_drop.png"),"lid":preload("res://art/blows/lid.png"),"boulder":preload("res://art/blows/boulder.png"),"mochi":preload("res://art/blows/mochi.png"),
	"venom":preload("res://art/blows/venom.png"),"bell":preload("res://art/blows/bell.png"),"rock":preload("res://art/blows/rock.png"),"glaive":preload("res://art/blows/glaive.png"),
	"icicle":preload("res://art/blows/icicle.png"),"debris":preload("res://art/blows/debris.png"),"plume":preload("res://art/blows/plume.png"),"skull":preload("res://art/blows/skull.png"),
	"lantern":preload("res://art/blows/lantern.png"),"spider":preload("res://art/blows/spider.png"),"claw":preload("res://art/blows/claw.png"),"sword":preload("res://art/blows/sword.png"),
	"flame":preload("res://art/blows/flame.png"),"fire_low":preload("res://art/blows/fire_low.png"),"fire_run":preload("res://art/blows/fire_run.png"),
	"fire_tall":preload("res://art/blows/fire_tall.png"),"wisp":preload("res://art/blows/wisp.png"),"foxfire":preload("res://art/blows/foxfire.png"),"foxlight":preload("res://art/blows/foxlight.png"),
	"fireball":preload("res://art/blows/fireball.png"),"foxfall":preload("res://art/blows/foxfall.png"),"foxfly":preload("res://art/blows/foxfly.png"),
	"burst":preload("res://art/blows/burst.png"),"burst_big":preload("res://art/blows/burst_big.png"),"snap":preload("res://art/blows/snap.png"),"ice_run":preload("res://art/blows/ice_run.png"),
	"stone_run":preload("res://art/blows/stone_run.png"),"stone_low":preload("res://art/blows/stone_low.png"),"water_run":preload("res://art/blows/water_run.png"),
	"water_low":preload("res://art/blows/water_low.png"),"shade_run":preload("res://art/blows/shade_run.png"),"crescent":preload("res://art/blows/crescent.png"),
	"crescent_low":preload("res://art/blows/crescent_low.png"),"whirl":preload("res://art/blows/whirl.png"),"whirl_low":preload("res://art/blows/whirl_low.png"),
	"gale":preload("res://art/blows/gale.png"),"crystal":preload("res://art/blows/crystal.png"),"jet":preload("res://art/blows/jet.png"),"stake":preload("res://art/blows/stake.png"),
	"frost":preload("res://art/blows/frost.png"),"puff":preload("res://art/blows/puff.png"),"smoke":preload("res://art/blows/smoke.png"),"bolt":preload("res://art/blows/bolt.png"),
	"strike":preload("res://art/blows/strike.png"),"moonbeam":preload("res://art/blows/moonbeam.png"),"current":preload("res://art/blows/current.png"),
	"creep":preload("res://art/blows/creep.png"),"orb":preload("res://art/blows/orb.png"),"bone_hand":preload("res://art/blows/bone_hand.png"),"sea_hand":preload("res://art/blows/sea_hand.png"),
	"fox_tail":preload("res://art/blows/fox_tail.png"),"palm":preload("res://art/blows/palm.png"),"wave":preload("res://art/blows/wave.png"),"ribs":preload("res://art/blows/ribs.png"),
	"coil":preload("res://art/blows/coil.png"),"kasa":preload("res://art/blows/kasa.png"),"chochin":preload("res://art/blows/chochin.png"),"drum":preload("res://art/blows/drum.png"),
	"faceless":preload("res://art/blows/faceless.png"),"puddle":preload("res://art/blows/puddle.png"),"dough":preload("res://art/blows/dough.png"),"splash":preload("res://art/blows/splash.png"),
	"dough_splash":preload("res://art/blows/dough_splash.png"),"rubble":preload("res://art/blows/rubble.png"),"slab":preload("res://art/blows/slab.png"),
	"kettle":preload("res://art/blows/kettle.png")}
## How many cells the strip of a picture holds.
const CELLS: Dictionary={
	"kunai":34,"feather":34,"arrow":34,"ice_arrow":34,"spit":34,"pin":34,"web":4,"web_drop":2,"lid":4,"boulder":8,"mochi":4,"venom":4,"bell":3,"rock":3,"glaive":1,"icicle":2,"debris":3,
	"plume":3,"skull":4,"lantern":3,"spider":4,"claw":17,"sword":8,"flame":6,"fire_low":4,"fire_run":4,"fire_tall":4,"wisp":6,"foxfire":6,"foxlight":6,"fireball":4,"foxfall":4,"foxfly":34,"burst":6,
	"burst_big":6,"snap":4,"ice_run":4,"stone_run":4,"stone_low":4,"water_run":4,"water_low":4,"shade_run":4,"crescent":6,"crescent_low":6,"whirl":6,"whirl_low":6,"gale":3,"crystal":3,"jet":4,
	"stake":3,"frost":4,"puff":6,"smoke":3,"bolt":8,"strike":3,"moonbeam":2,"current":6,"creep":4,"orb":4,"bone_hand":4,"sea_hand":4,"fox_tail":4,"palm":3,"wave":4,"ribs":1,"coil":4,"kasa":4,
	"chochin":4,"drum":4,"faceless":4,"puddle":3,"dough":3,"splash":3,"dough_splash":3,"rubble":3,"slab":4,"kettle":1}
## These stand on the last row of their cell. All the others lie around its middle.
const GROUND: Array[String]=[
	"spider","flame","fire_low","fire_run","fire_tall","ice_run","stone_run","stone_low","water_run","water_low","shade_run","crescent","crescent_low","whirl","whirl_low","crystal","jet",
	"stake","bolt","strike","moonbeam","current","creep","bone_hand","sea_hand","fox_tail","palm","wave","ribs","coil","kasa","chochin","drum","faceless","puddle","dough","splash",
	"dough_splash","rubble","slab","kettle"]
## Blades and arrows have a cell for every direction from straight up to straight down. A second row of
## them is golden: the way they fly back when they were parried.
const WAYS: int=17
## Rows of a picture that stand above what can hurt: spray, sparks, the flame on a fox's tail.
const CROWN: Dictionary={"flame":8,"fire_low":14,"fire_run":14,"fire_tall":16,"ice_run":11,"stone_run":16,"stone_low":14,"water_run":16,"water_low":13,"shade_run":12,"jet":13,"bone_hand":10,"sea_hand":13,
	"fox_tail":30,"palm":24,"wave":20,"ribs":14,"coil":12,"splash":18,"dough_splash":16,"rubble":20}

const MARK_EDGE:=Color(.06,.04,.1)

static func size_of(id: String) -> Vector2:
	var picture: Texture2D=PICTURES[id]
	return Vector2(picture.get_width()/float(CELLS[id]),picture.get_height())

## One cell of a picture: on the ground at `at`, or around `at`.
static func draw(canvas: CanvasItem,id: String,cell: int,at: Vector2,facing: float=1.0,colour: Color=Color.WHITE,scale: float=1.0) -> void:
	var size: Vector2=size_of(id)
	var corner:=Vector2(at.x-floorf(size.x*.5)*scale,at.y-(size.y if id in GROUND else floorf(size.y*.5))*scale)
	canvas.draw_texture_rect_region(PICTURES[id],Rect2(corner.round(),Vector2(size.x*(1.0 if facing>=0.0 else -1.0),size.y)*scale),Rect2(Vector2(posmod(cell,CELLS[id])*size.x,0),size),colour)

## Something that flies: the cell whose direction is nearest to `way`. `row` 1 is the golden one.
static func aimed(canvas: CanvasItem,id: String,way: Vector2,at: Vector2=Vector2.ZERO,row: int=0,colour: Color=Color.WHITE) -> void:
	var angle: float=atan2(way.y,absf(way.x))
	draw(canvas,id,row*WAYS+clampi(int(round((angle/PI+.5)*(WAYS-1))),0,WAYS-1),at,-1.0 if way.x<0.0 else 1.0,colour)

## Something that comes up out of the ground: as much of its top as stands `high` above `at`.
static func rise(canvas: CanvasItem,id: String,cell: int,at: Vector2,high: float,facing: float=1.0,colour: Color=Color.WHITE) -> void:
	var size: Vector2=size_of(id)
	var rows: float=clampf(round(high+float(CROWN.get(id,0))),1.0,size.y)
	canvas.draw_texture_rect_region(PICTURES[id],Rect2(Vector2(at.x-floorf(size.x*.5),at.y-rows).round(),Vector2(size.x*(1.0 if facing>=0.0 else -1.0),rows)),Rect2(Vector2(posmod(cell,CELLS[id])*size.x,0),Vector2(size.x,rows)),colour)

## Something that has come down: nothing of it shows below the floor at `floor_y`.
static func fallen(canvas: CanvasItem,id: String,cell: int,at: Vector2,floor_y: float=0.0) -> void:
	var size: Vector2=size_of(id)
	var top: float=roundf(at.y-floorf(size.y*.5))
	var rows: float=minf(size.y,floor_y-top)
	if rows>0.0: canvas.draw_texture_rect_region(PICTURES[id],Rect2(Vector2(roundf(at.x-floorf(size.x*.5)),top),Vector2(size.x,rows)),Rect2(Vector2(posmod(cell,CELLS[id])*size.x,0),Vector2(size.x,rows)))

## The mark of a blow on the ground: exactly as wide as what will be struck, and brighter the nearer it
## is. A dark edge keeps it readable on snow as well as on black earth.
static func mark(canvas: CanvasItem,at: Vector2,wide: float,fraction: float,colour: Color,tall: float=9.0) -> void:
	var left: float=at.x-wide*.5
	canvas.draw_rect(Rect2(left-1,at.y-4,wide+2,4),Color(MARK_EDGE,.3+.35*fraction))
	for x: float in [left,left+wide-2]: canvas.draw_rect(Rect2(x-1,at.y-tall-1,4,tall-3),Color(MARK_EDGE,.65))
	canvas.draw_rect(Rect2(left,at.y-3,wide,3),Color(colour,.35+.5*fraction))
	for x: float in [left,left+wide-2]: canvas.draw_rect(Rect2(x,at.y-tall,2,tall),Color(colour,.85))

## A ring of square dots: how far something will reach.
static func ring(canvas: CanvasItem,at: Vector2,radius: float,colour: Color,dot: float=3.0,turn: float=0.0) -> void:
	if radius<4.0: return
	var count: int=maxi(8,int(TAU*radius/(dot*2.1)))
	for k in count: canvas.draw_rect(Rect2((at+Vector2.from_angle(k*TAU/count+turn)*radius-Vector2(dot,dot)*.5).round(),Vector2(dot,dot)),colour)

## Lightning from `high` above the ground down to `at`; it jumps 24 times a second.
static func lightning(canvas: CanvasItem,at: Vector2,high: float,time: float,colour: Color=Color.WHITE) -> void:
	var beat: int=int(time*24.0)
	for k in int(ceilf(high/120.0)): draw(canvas,"bolt",beat*3+k*5+beat/2,at-Vector2(0,k*120.0),1.0 if (beat+k)%2 else -1.0,colour)
