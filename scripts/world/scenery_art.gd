class_name SceneryArt
extends RefCounted
## Lays the painted pieces that stand beside the road (art/scenery/, painted by the scenery painters
## in tools/). The lowest row of a picture is the foot of the piece, the middle of that row its place
## in the room, and one dot is two pixels. Some pieces are painted once more for a land: under snow,
## or charred. Whatever is loose bends with the wind; flames, smoke and light are added here.
## A canvas that uses this needs the nearest filter and `texture_repeat` (see GroundArt.prepare).
const DOT: float=2.0
## The lands, in the order of the regions; the last is the castle on the morning after.
enum {BAMBOO,TEMPLE,SWAMP,SNOW,CASTLE,DAWN}
## Which look a piece has there, if it was painted in it.
const LOOK: Array[String]=["","","","_snow","_burnt",""]
## The light of each land on what stands in it.
const TINT: Array[Color]=[Color(.90,.98,.88),Color(.97,.88,.88),Color(.62,.70,.90),Color(.90,.95,1.0),Color(.98,.80,.72),Color(.98,.92,.94)]
const FLAME:=preload("res://art/land/flame.png")
const FLAMES: int=8
const FLAME_SIZE:=Vector2(24,36)
const GLOW:=preload("res://art/land/glow.png")
## Rows in which a tree or a cloth is bent.
const ROWS: int=8
## Cells of the strips that hold one column for each land (see tools/generate_wayside_art.gd).
const POST_CELL: float=8.0
const FOOT_CELL:=Vector2(12,6)
const PLAIN_POST: int=5
const BARRIER_CELL: float=24.0
const TOP_CELL:=Vector2(32,18)
const SPIKES:=Vector2(64,16)
const ART: Dictionary={
	"anvil":preload("res://art/scenery/anvil.png"),"bamboo_a":preload("res://art/scenery/bamboo_a.png"),"bamboo_b":preload("res://art/scenery/bamboo_b.png"),
	"bamboo_c":preload("res://art/scenery/bamboo_c.png"),"banner_pole":preload("res://art/scenery/banner_pole.png"),"banner_pole_snow":preload("res://art/scenery/banner_pole_snow.png"),
	"banner_red":preload("res://art/scenery/banner_red.png"),"banner_white":preload("res://art/scenery/banner_white.png"),"barrels":preload("res://art/scenery/barrels.png"),
	"barrels_burnt":preload("res://art/scenery/barrels_burnt.png"),"barrier":preload("res://art/scenery/barrier.png"),"barrier_top":preload("res://art/scenery/barrier_top.png"),
	"beams":preload("res://art/scenery/beams.png"),"bell":preload("res://art/scenery/bell.png"),"bell_beam":preload("res://art/scenery/bell_beam.png"),
	"bell_beam_burnt":preload("res://art/scenery/bell_beam_burnt.png"),"bell_beam_snow":preload("res://art/scenery/bell_beam_snow.png"),"bell_roof":preload("res://art/scenery/bell_roof.png"),
	"bell_roof_snow":preload("res://art/scenery/bell_roof_snow.png"),"bell_rope":preload("res://art/scenery/bell_rope.png"),"boat":preload("res://art/scenery/boat.png"),
	"buddha":preload("res://art/scenery/buddha.png"),"burning_house":preload("res://art/scenery/burning_house.png"),"campfire":preload("res://art/scenery/campfire.png"),
	"campfire_snow":preload("res://art/scenery/campfire_snow.png"),"cart":preload("res://art/scenery/cart.png"),"castle_wall":preload("res://art/scenery/castle_wall.png"),
	"cave_crack":preload("res://art/scenery/cave_crack.png"),"cave_inside":preload("res://art/scenery/cave_inside.png"),"chain":preload("res://art/scenery/chain.png"),
	"cherry":preload("res://art/scenery/cherry.png"),"chest":preload("res://art/scenery/chest.png"),"chest_snow":preload("res://art/scenery/chest_snow.png"),"coals":preload("res://art/scenery/coals.png"),
	"cocoon":preload("res://art/scenery/cocoon.png"),"crates":preload("res://art/scenery/crates.png"),"crates_burnt":preload("res://art/scenery/crates_burnt.png"),
	"door_bamboo":preload("res://art/scenery/door_bamboo.png"),"door_dojo":preload("res://art/scenery/door_dojo.png"),"door_ice":preload("res://art/scenery/door_ice.png"),
	"door_mountain":preload("res://art/scenery/door_mountain.png"),"door_night":preload("res://art/scenery/door_night.png"),"door_night_snow":preload("res://art/scenery/door_night_snow.png"),
	"door_reeds":preload("res://art/scenery/door_reeds.png"),"door_store":preload("res://art/scenery/door_store.png"),"door_trial":preload("res://art/scenery/door_trial.png"),
	"door_trial_burnt":preload("res://art/scenery/door_trial_burnt.png"),"door_trial_snow":preload("res://art/scenery/door_trial_snow.png"),"drift_lamp":preload("res://art/scenery/drift_lamp.png"),
	"drop_beam":preload("res://art/scenery/drop_beam.png"),"drop_ice":preload("res://art/scenery/drop_ice.png"),"drop_stone":preload("res://art/scenery/drop_stone.png"),
	"ema":preload("res://art/scenery/ema.png"),"ema_rack":preload("res://art/scenery/ema_rack.png"),"ema_rack_snow":preload("res://art/scenery/ema_rack_snow.png"),
	"fallen_banner":preload("res://art/scenery/fallen_banner.png"),"fallen_banner_burnt":preload("res://art/scenery/fallen_banner_burnt.png"),"feet":preload("res://art/scenery/feet.png"),
	"fire_crest":preload("res://art/scenery/fire_crest.png"),"fire_deep":preload("res://art/scenery/fire_deep.png"),"flags":preload("res://art/scenery/flags.png"),
	"foam":preload("res://art/scenery/foam.png"),"fox":preload("res://art/scenery/fox.png"),"fox_snow":preload("res://art/scenery/fox_snow.png"),"gate_grid":preload("res://art/scenery/gate_grid.png"),
	"gate_lintel":preload("res://art/scenery/gate_lintel.png"),"gate_lintel_burnt":preload("res://art/scenery/gate_lintel_burnt.png"),"gate_lintel_snow":preload("res://art/scenery/gate_lintel_snow.png"),
	"gate_shoe":preload("res://art/scenery/gate_shoe.png"),"graves":preload("res://art/scenery/graves.png"),"graves_b":preload("res://art/scenery/graves_b.png"),
	"graves_b_burnt":preload("res://art/scenery/graves_b_burnt.png"),"graves_b_snow":preload("res://art/scenery/graves_b_snow.png"),"graves_burnt":preload("res://art/scenery/graves_burnt.png"),
	"graves_snow":preload("res://art/scenery/graves_snow.png"),"ice_arch":preload("res://art/scenery/ice_arch.png"),"ice_foot":preload("res://art/scenery/ice_foot.png"),
	"icefall":preload("res://art/scenery/icefall.png"),"icicles":preload("res://art/scenery/icicles.png"),"jet":preload("res://art/scenery/jet.png"),"jet_mouth":preload("res://art/scenery/jet_mouth.png"),
	"jizo":preload("res://art/scenery/jizo.png"),"jizo_plain":preload("res://art/scenery/jizo_plain.png"),"jizo_plain_snow":preload("res://art/scenery/jizo_plain_snow.png"),
	"jizo_snow":preload("res://art/scenery/jizo_snow.png"),"lamp":preload("res://art/scenery/lamp.png"),"lamp_post":preload("res://art/scenery/lamp_post.png"),
	"lamp_post_snow":preload("res://art/scenery/lamp_post_snow.png"),"letter":preload("res://art/scenery/letter.png"),"lilies":preload("res://art/scenery/lilies.png"),
	"log":preload("res://art/scenery/log.png"),"log_burnt":preload("res://art/scenery/log_burnt.png"),"log_snow":preload("res://art/scenery/log_snow.png"),"masks":preload("res://art/scenery/masks.png"),
	"memorial":preload("res://art/scenery/memorial.png"),"mill":preload("res://art/scenery/mill.png"),"minka":preload("res://art/scenery/minka.png"),
	"minka_snow":preload("res://art/scenery/minka_snow.png"),"mirror":preload("res://art/scenery/mirror.png"),"moon_shrine":preload("res://art/scenery/moon_shrine.png"),
	"moon_shrine_snow":preload("res://art/scenery/moon_shrine_snow.png"),"mushrooms_a":preload("res://art/scenery/mushrooms_a.png"),"mushrooms_b":preload("res://art/scenery/mushrooms_b.png"),
	"net":preload("res://art/scenery/net.png"),"night_lamp":preload("res://art/scenery/night_lamp.png"),"night_lamp_small":preload("res://art/scenery/night_lamp_small.png"),
	"noren":preload("res://art/scenery/noren.png"),"notice":preload("res://art/scenery/notice.png"),"notice_burnt":preload("res://art/scenery/notice_burnt.png"),
	"notice_snow":preload("res://art/scenery/notice_snow.png"),"offering_box":preload("res://art/scenery/offering_box.png"),"pagoda":preload("res://art/scenery/pagoda.png"),
	"pagoda_burnt":preload("res://art/scenery/pagoda_burnt.png"),"pagoda_snow":preload("res://art/scenery/pagoda_snow.png"),"pennant":preload("res://art/scenery/pennant.png"),
	"pine_a":preload("res://art/scenery/pine_a.png"),"pine_a_snow":preload("res://art/scenery/pine_a_snow.png"),"pine_b":preload("res://art/scenery/pine_b.png"),
	"pine_b_snow":preload("res://art/scenery/pine_b_snow.png"),"pine_c":preload("res://art/scenery/pine_c.png"),"pine_c_snow":preload("res://art/scenery/pine_c_snow.png"),
	"plank":preload("res://art/scenery/plank.png"),"pond":preload("res://art/scenery/pond.png"),"posts":preload("res://art/scenery/posts.png"),"puff":preload("res://art/scenery/puff.png"),
	"reeds_a":preload("res://art/scenery/reeds_a.png"),"reeds_b":preload("res://art/scenery/reeds_b.png"),"ripples":preload("res://art/scenery/ripples.png"),
	"road_bell":preload("res://art/scenery/road_bell.png"),"scarecrow":preload("res://art/scenery/scarecrow.png"),"scarecrow_snow":preload("res://art/scenery/scarecrow_snow.png"),
	"scroll":preload("res://art/scenery/scroll.png"),"seal_stone":preload("res://art/scenery/seal_stone.png"),"seal_stone_snow":preload("res://art/scenery/seal_stone_snow.png"),
	"shrine":preload("res://art/scenery/shrine.png"),"shrine_hall":preload("res://art/scenery/shrine_hall.png"),"shrine_lit":preload("res://art/scenery/shrine_lit.png"),
	"shrine_lit_snow":preload("res://art/scenery/shrine_lit_snow.png"),"shrine_snow":preload("res://art/scenery/shrine_snow.png"),"siege_tower":preload("res://art/scenery/siege_tower.png"),
	"snow_rock_a":preload("res://art/scenery/snow_rock_a.png"),"snow_rock_a_snow":preload("res://art/scenery/snow_rock_a_snow.png"),"snow_rock_b":preload("res://art/scenery/snow_rock_b.png"),
	"snow_rock_b_snow":preload("res://art/scenery/snow_rock_b_snow.png"),"spikes":preload("res://art/scenery/spikes.png"),"spring_0":preload("res://art/scenery/spring_0.png"),
	"spring_1":preload("res://art/scenery/spring_1.png"),"spring_2":preload("res://art/scenery/spring_2.png"),"spring_3":preload("res://art/scenery/spring_3.png"),
	"spring_4":preload("res://art/scenery/spring_4.png"),"stall":preload("res://art/scenery/stall.png"),"stilt_house":preload("res://art/scenery/stilt_house.png"),
	"stilt_house_b":preload("res://art/scenery/stilt_house_b.png"),"stone":preload("res://art/scenery/stone.png"),"stone_lantern":preload("res://art/scenery/stone_lantern.png"),
	"stone_lantern_snow":preload("res://art/scenery/stone_lantern_snow.png"),"stone_snow":preload("res://art/scenery/stone_snow.png"),"sunken_torii":preload("res://art/scenery/sunken_torii.png"),
	"taiko":preload("res://art/scenery/taiko.png"),"talisman":preload("res://art/scenery/talisman.png"),"tent":preload("res://art/scenery/tent.png"),"tent_snow":preload("res://art/scenery/tent_snow.png"),
	"torii":preload("res://art/scenery/torii.png"),"torii_burnt":preload("res://art/scenery/torii_burnt.png"),"torii_snow":preload("res://art/scenery/torii_snow.png"),
	"trap_beams":preload("res://art/scenery/trap_beams.png"),"walls":preload("res://art/scenery/walls.png"),"watchtower":preload("res://art/scenery/watchtower.png"),
	"watchtower_burnt":preload("res://art/scenery/watchtower_burnt.png"),"water":preload("res://art/scenery/water.png"),"way_gate":preload("res://art/scenery/way_gate.png"),
	"way_gate_burnt":preload("res://art/scenery/way_gate_burnt.png"),"way_gate_snow":preload("res://art/scenery/way_gate_snow.png"),"weapon_rack":preload("res://art/scenery/weapon_rack.png"),
	"weapon_rack_burnt":preload("res://art/scenery/weapon_rack_burnt.png"),"web":preload("res://art/scenery/web.png"),"wheel":preload("res://art/scenery/wheel.png"),
	"wisp":preload("res://art/scenery/wisp.png")}
static var _bent_uvs: PackedVector2Array
static var _bent_triangles: PackedInt32Array

static func land_of(data: Dictionary) -> int:
	return DAWN if data.get("view","open")=="dawn" else clampi(int(data.get("region",0)),0,CASTLE)

## A piece as it looks in a land.
static func picture(id: String,land: int) -> Texture2D:
	return ART[id+LOOK[land]] if ART.has(id+LOOK[land]) else ART[id]

## A whole piece, its foot at `at`.
static func piece(canvas: CanvasItem,id: String,at: Vector2,land: int,colour: Color=Color.WHITE) -> void:
	var art: Texture2D=picture(id,land)
	var size: Vector2=art.get_size()*DOT
	canvas.draw_texture_rect(art,Rect2((at-Vector2(size.x*.5,size.y)).round(),size),false,TINT[land]*colour)

## A part of a picture (`source` in dots), its upper left corner at `corner`. A source that reaches
## beyond the picture repeats it.
static func part(canvas: CanvasItem,id: String,corner: Vector2,source: Rect2,land: int,colour: Color=Color.WHITE) -> void:
	if source.size.x<=0 or source.size.y<=0: return
	canvas.draw_texture_rect_region(picture(id,land),Rect2(corner.round(),source.size*DOT),source,TINT[land]*colour)

## One of `count` pictures that stand side by side in a strip.
static func frame(canvas: CanvasItem,id: String,at: Vector2,land: int,index: int,count: int,colour: Color=Color.WHITE) -> void:
	var art: Texture2D=picture(id,land)
	var size:=Vector2(art.get_width()/float(count),art.get_height())
	part(canvas,id,at-Vector2(size.x*.5,size.y)*DOT,Rect2(Vector2(posmod(index,count)*size.x,0),size),land,colour)

## A picture on a strip of ROWS quads: two points for each edge between them, downwards, or sideways
## with the `uvs` of a flag.
static func _mesh(canvas: CanvasItem,art: Texture2D,points: PackedVector2Array,colours: PackedColorArray,uvs: PackedVector2Array=PackedVector2Array()) -> void:
	if _bent_triangles.is_empty():
		for k in ROWS+1:
			_bent_uvs.append(Vector2(0,float(k)/ROWS))
			_bent_uvs.append(Vector2(1,float(k)/ROWS))
			if k>0: _bent_triangles.append_array(PackedInt32Array([k*2-2,k*2,k*2+1,k*2-2,k*2+1,k*2-1]))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),_bent_triangles,points,colours,uvs if not uvs.is_empty() else _bent_uvs,
		PackedInt32Array(),PackedFloat32Array(),art.get_rid())

## A tree or a reed: its foot stands still, its head gives way by `push` pixels, and a shiver of
## `shiver` pixels runs up through it.
static func bent(canvas: CanvasItem,id: String,foot: Vector2,land: int,push: float,shiver: float,age: float,colour: Color=Color.WHITE) -> void:
	var art: Texture2D=picture(id,land)
	var size: Vector2=art.get_size()*DOT
	var points:=PackedVector2Array()
	for k in ROWS+1:
		var up: float=1.0-float(k)/ROWS
		var x: float=foot.x+push*pow(up,1.7)+sin(age*1.7+up*4.0+foot.x)*shiver*up
		points.append(Vector2(x-size.x*.5,foot.y-size.y*up))
		points.append(Vector2(x+size.x*.5,foot.y-size.y*up))
	_mesh(canvas,art,points,PackedColorArray([TINT[land]*colour]))

## Cloth that hangs from its upper edge at `corner`: the wind (px/s) carries the loose end furthest,
## and ripples run down it. Folds turned away from the light are darker.
static func cloth(canvas: CanvasItem,id: String,corner: Vector2,land: int,wind: float,age: float) -> void:
	var art: Texture2D=picture(id,land)
	var size: Vector2=art.get_size()*DOT
	var push: float=clampf(wind/150.0,-1.3,1.3)
	var points:=PackedVector2Array()
	var colours:=PackedColorArray()
	for k in ROWS+1:
		var t: float=float(k)/ROWS
		var beat: float=age*(2.2+absf(push)*7.0)-t*4.5+corner.x
		var at: Vector2=corner+Vector2(push*size.y*.49*t*t+sin(beat)*(1.5+absf(push)*5.0)*t,size.y*(t-absf(push)*.23*t*t))
		points.append(at)
		points.append(at+Vector2(size.x,0))
		var shade: float=.95-.08*cos(beat)*minf(1.0,t*3.0)
		for side in 2: colours.append(TINT[land]*Color(shade,shade,shade))
	_mesh(canvas,art,points,colours)

## A flag that is held at its left edge. It droops in still air and streams out with the wind.
static func flag(canvas: CanvasItem,id: String,at: Vector2,land: int,wind: float,age: float) -> void:
	var art: Texture2D=picture(id,land)
	var size: Vector2=art.get_size()*DOT
	var blow: float=clampf(absf(wind)/110.0,.10,1.0)
	# The edge at the pole stays upright; the loose end sinks in still air.
	var way:=Vector2.from_angle(lerpf(.95,.04,blow))*size.x
	if wind<-4.0: way.x=-way.x
	var tall:=Vector2(0,size.y*.5)
	var points:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	for k in ROWS+1:
		var t: float=float(k)/ROWS
		var middle: Vector2=at+Vector2(way.x*t,way.y*pow(t,1.4))+Vector2(0,sin(age*(4.0+blow*7.0)-t*5.0+at.x)*(1.0+blow*3.0)*t)
		points.append(middle-tall)
		points.append(middle+tall)
		uvs.append(Vector2(t,0))
		uvs.append(Vector2(t,1))
	_mesh(canvas,art,points,PackedColorArray([TINT[land]]),uvs)

## An upright post from `top` down to `foot` in the wood of a land (or PLAIN_POST), with what it
## stands on.
static func post(canvas: CanvasItem,x: float,top: float,foot: float,wood: int,land: int,stands: bool=true) -> void:
	if foot-top<2.0: return
	part(canvas,"posts",Vector2(x-POST_CELL+1.0,top),Rect2(wood*POST_CELL,0,POST_CELL,ceilf((foot-top)/DOT)),land)
	if stands: part(canvas,"feet",Vector2(x-FOOT_CELL.x,foot-FOOT_CELL.y*DOT+2.0),Rect2(wood*FOOT_CELL.x,0,FOOT_CELL.x,FOOT_CELL.y),land)

## A soft light, or a puff of smoke.
static func glow(canvas: CanvasItem,at: Vector2,radius: float,colour: Color) -> void:
	canvas.draw_texture_rect(GLOW,Rect2((at-Vector2.ONE*radius).round(),Vector2.ONE*radius*2.0),false,colour)

## A burning flame, its foot at `at`. `phase` keeps neighbours from burning in step.
static func flame(canvas: CanvasItem,at: Vector2,size: float,phase: float,age: float) -> void:
	var one: Vector2=FLAME_SIZE*DOT*size
	canvas.draw_texture_rect_region(FLAME,Rect2((at-Vector2(one.x*.5,one.y)).round(),one),Rect2(posmod(int(age*12.0+phase*FLAMES),FLAMES)*FLAME_SIZE.x,0,FLAME_SIZE.x,FLAME_SIZE.y))

## Several flames along a burning edge, and the light they throw.
static func fire(canvas: CanvasItem,at: Vector2,wide: float,size: float,count: int,age: float) -> void:
	glow(canvas,at-Vector2(0,20.0*size),wide*.5+70.0*size,Color(1,.48,.16,.26+.05*sin(age*5.0+at.x)))
	for k in count:
		var u: float=(k+.5)/count
		flame(canvas,at+Vector2((u-.5)*wide,sin(k*2.6)*3.0),size*(.72+.28*absf(sin(k*1.9+1.0))),k*.37+at.x*.01,age)

## Smoke that rises and thins out.
static func smoke(canvas: CanvasItem,at: Vector2,colour: Color,wind: float,age: float,high: float=110.0) -> void:
	for k in 5:
		var rise: float=fposmod(age*.13+k*.2,1.0)
		glow(canvas,at+Vector2(sin(age*.7+k*2.0)*6.0+(18.0+wind*.35)*rise,-rise*high),11.0+rise*24.0,Color(colour,.34*(1.0-rise)*minf(1.0,rise*6.0)))
