extends Node2D
## What a man leaves behind him: footprints in snow, mud and ash that slowly close again, his breath
## in the cold of the pass, leaves that whirl up under his feet. Decoration only.
const SNOW: int=3
const SWAMP: int=2
const CASTLE: int=4
## Distance between two prints (px), how many are kept, and how long one can be seen (seconds).
const STEP: float=25.0
const PRINTS: int=36
const PRINT_SECONDS: float=9.0
## The dent and its lit edge, by land.
const DENT: Dictionary={SNOW:[Color("8fa9c6"),Color("ffffff")],SWAMP:[Color("14170f"),Color("56663a")],CASTLE:[Color("120b0b"),Color("6a564c")]}
## Seconds between two breaths at rest and on the run.
const BREATH_REST: float=2.7
const BREATH_RUN: float=1.25
const MOUTH:=Vector2(9,-51)
## He whirls up a leaf every so many px, and so many when he dashes or comes down hard.
const LEAF_EVERY: float=120.0
const LEAF_DASH: int=4
const LEAVES: Dictionary={0:Color("8cbf58"),1:Color("d8572e")}
var data: Dictionary
var region: int=0
var bare: bool=false
var prints: Array[Dictionary]=[]
var _last_print: float=INF
var _walked: float=0.0
var _breath: float=1.0
var _was_dashing: bool=false

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	region=int(data.get("region",0))
	var view: String=data.get("view","open")
	bare=view in ["interior","mirror","quiet_inn","dawn"] or NightSky.COLOURS.has(view)

func _process(delta: float) -> void:
	if bare: return
	var room=get_parent()
	var ronin=get_tree().get_first_node_in_group("player")
	if not is_instance_valid(ronin) or ronin.get_parent()!=room or room.get("fx")==null: return
	var fast: bool=absf(ronin.velocity.x)>120.0
	var grounded: bool=ronin.is_on_floor()
	if DENT.has(region):
		for print_of in prints: print_of.left-=delta
		if not prints.is_empty() and prints[0].left<=0.0: prints.pop_front()
		# No print on ice, nor on a ledge of wood.
		if grounded and ronin.surface_grip>=1.0 and absf(ronin.position.x-_last_print)>STEP and _soft(ronin.position):
			_last_print=ronin.position.x
			prints.append({"at":ronin.position.round(),"left":PRINT_SECONDS,"way":float(ronin.facing)})
			if prints.size()>PRINTS: prints.pop_front()
		queue_redraw()
	if region==SNOW:
		_breath-=delta
		if _breath<0.0:
			_breath=BREATH_RUN if fast else BREATH_REST
			room.fx.breath(ronin.position+Vector2(MOUTH.x*ronin.facing,MOUTH.y),float(ronin.facing))
	if LEAVES.has(region):
		var dashing: bool=ronin.dash_left>0.0
		if grounded and _soft(ronin.position):
			_walked+=absf(ronin.velocity.x)*delta
			if _walked>LEAF_EVERY:
				_walked=0.0
				room.fx.leaf(ronin.position+Vector2(0,-2),LEAVES[region],1,-ronin.facing*30.0)
			if dashing and not _was_dashing: room.fx.leaf(ronin.position+Vector2(0,-4),LEAVES[region],LEAF_DASH,-ronin.facing*70.0)
		_was_dashing=dashing

## Real ground under his feet, no ledge of planks or bamboo.
func _soft(at: Vector2) -> bool:
	return data.platforms.any(func(r: Rect2) -> bool: return r.size.y>=Scenery.GROUND_DEPTH and absf(r.position.y-at.y)<6.0 and at.x>r.position.x+4.0 and at.x<r.end.x-4.0)

func _draw() -> void:
	if not DENT.has(region): return
	var tone: Array=DENT[region]
	for print_of in prints:
		var fade: float=minf(1.0,print_of.left/(PRINT_SECONDS*.5))
		draw_rect(Rect2(print_of.at+Vector2(-5,0),Vector2(10,2)),Color(tone[0],.85*fade))
		draw_rect(Rect2(print_of.at+Vector2(-3,2),Vector2(6,2)),Color(tone[0],.5*fade))
		draw_rect(Rect2(print_of.at+Vector2(5 if print_of.way<0 else -7,-2),Vector2(2,2)),Color(tone[1],.8*fade))
