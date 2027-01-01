extends Node2D
## What leads out of a room, what shuts it and what stings in it: the wooden gate at every exit, the
## barriers of a duel with their thread of talismans, and the points or the fire in the pits. All of
## it is painted (SceneryArt); what stops or hurts the ronin is made by the room itself (room.gd).
## Set by the room before it adds this.
var data: Dictionary
var land: int=0
var age: float=0.0
## Height at which the beams of a barrier end; above it only the thread of talismans goes on.
const BARRIER_TOP: float=390.0
const BARRIER_FOOT: float=640.0
const TALISMANS: int=13
const TALISMAN_STEP: float=44.0
## The wood of the barriers behind the mirror (the dark one of the swamp).
const MIRROR_WOOD: int=2
## One flame on this many pixels of coals.
const FLAME_EVERY: float=27.0
const COALS:=Vector2(64,10)

func _ready() -> void:
	GroundArt.prepare(self)
	land=SceneryArt.land_of(data)

func _process(delta: float) -> void:
	age+=delta
	# Only fire moves; everything else is drawn again when the room says so.
	if int(data.region)==SceneryArt.CASTLE and not data.spikes.is_empty(): queue_redraw()

func _draw() -> void:
	for rect: Rect2 in data.spikes: _points(rect)
	for side in 2:
		# A weathered gate with a charm that turns in the wind; or the torii that stands there.
		var gate: Rect2=Scenery.exit_gate(data,side)
		if gate.has_area() and not Scenery.torii_in(data,gate): SceneryArt.piece(self,"way_gate",Vector2(gate.get_center().x,gate.end.y),land)
	for wall in get_parent().arena_gates: _barrier((wall.get_child(0) as CollisionShape2D).position.x)

## Sharpened bamboo, iron, thorns or ice, by land; in the castle a bed of coals.
func _points(rect: Rect2) -> void:
	var region: int=clampi(int(data.region),0,SceneryArt.CASTLE)
	if region<SceneryArt.CASTLE:
		SceneryArt.part(self,"spikes",Vector2(rect.position.x,rect.end.y-SceneryArt.SPIKES.y*2.0),Rect2(0,region*SceneryArt.SPIKES.y,rect.size.x/2.0,SceneryArt.SPIKES.y),SceneryArt.BAMBOO)
		return
	SceneryArt.glow(self,Vector2(rect.get_center().x,rect.end.y-14),rect.size.x*.5+40.0,Color(1,.45,.14,.30+.05*sin(age*5.0)))
	SceneryArt.part(self,"coals",Vector2(rect.position.x,rect.end.y-COALS.y*2.0),Rect2(0,0,rect.size.x/2.0,COALS.y),SceneryArt.BAMBOO)
	var count: int=maxi(1,int(rect.size.x/FLAME_EVERY))
	for k in count:
		var x: float=rect.position.x+rect.size.x*(k+.5)/count
		SceneryArt.flame(self,Vector2(x,rect.end.y-6),.40+.09*sin(k*2.3),k*.37,age)

## Beams bound with rope, talismans on them, a small roof; above it a thread of light that fades.
func _barrier(x: float) -> void:
	var wood: int=MIRROR_WOOD if data.get("view","open")=="mirror" else clampi(int(data.region),0,SceneryArt.CASTLE)
	var accent: Color=RoninWorld.palette_of(int(data.region),data.get("view","open")).accent
	for k in TALISMANS:
		var y: float=BARRIER_TOP-40-k*TALISMAN_STEP
		var fade: float=1.0-k/float(TALISMANS)
		draw_line(Vector2(x,y+TALISMAN_STEP*.5),Vector2(x,y-TALISMAN_STEP*.5),Color(accent,.34*fade),2.0)
		if k%2==0: SceneryArt.piece(self,"talisman",Vector2(x,y+13),SceneryArt.BAMBOO,Color(1,1,1,.85*fade))
	SceneryArt.part(self,"barrier",Vector2(x-SceneryArt.BARRIER_CELL,BARRIER_TOP),Rect2(wood*SceneryArt.BARRIER_CELL,0,SceneryArt.BARRIER_CELL,(BARRIER_FOOT-BARRIER_TOP)/2.0),land)
	SceneryArt.part(self,"barrier_top",Vector2(x-SceneryArt.TOP_CELL.x,BARRIER_TOP-SceneryArt.TOP_CELL.y*2.0+6.0),Rect2(Vector2(wood*SceneryArt.TOP_CELL.x,0),SceneryArt.TOP_CELL),land)
