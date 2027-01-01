class_name RoadTrap
extends Node2D
## Shared by the things on the road that move by themselves: swinging logs, springs, dart masks,
## bells and their gates, jets of fire, floating lanterns, will-o'-wisps, icicles, rising air, the
## rising fire of the keep and ambushes. A room places them with its "traps" list:
##   [kind, position, {options}]
## They keep time with the room, so a row of them has the same rhythm on every visit, and each
## one warns before it hurts. A trap costs one health seal and cannot be parried; a dash passes
## through. Foes are hurt by them too, so a good player can use them.
## What a trap does to a foe that walks into it.
const FOE_DAMAGE: int=2
## Seconds before the same trap can strike the same body again.
const AGAIN: float=.7
var kind: String=""
var options: Dictionary={}
var region: int=0
## Which land's look it wears (SceneryArt).
var land: int=0
var room: Node2D
## Seconds since the room was built, plus this trap's share of its own beat.
var clock: float=0.0
var struck: Dictionary={}

func _ready() -> void:
	add_to_group("road_traps")
	GroundArt.prepare(self)
	build()

## What each kind sets up, does every physics frame, and draws.
func build() -> void: pass
func tick(_delta: float) -> void: pass
func paint() -> void: pass

func _physics_process(delta: float) -> void:
	clock+=delta
	tick(delta)

func _process(_delta: float) -> void:
	if on_screen(): queue_redraw()

func _draw() -> void: paint()

func opt(name: String,fallback: Variant) -> Variant:
	return options.get(name,fallback)

## Only what the camera can see is drawn again.
func on_screen(margin: float=260.0) -> bool:
	return get_viewport_rect().grow(margin).has_point(get_global_transform_with_canvas().origin)

func ronin():
	var p=get_tree().get_first_node_in_group("player")
	return p if is_instance_valid(p) and p.get_parent()==room and not p.health.dead and not p.locked else null

func near(distance: float) -> bool:
	var p=ronin()
	return p!=null and p.position.distance_to(position)<distance

## A sound only the ones close by can hear.
func sound(id: String,volume: float,pitch: float=1.0,reach: float=720.0) -> void:
	if near(reach): Sound.play(id,volume,pitch)

func fx(): return room.get("fx")

## Where this trap stands in its own rhythm: 0..1 of `beat` seconds, shifted by `phase` (0..1).
func rhythm(beat: float) -> float:
	return fposmod(clock/beat+float(opt("phase",0.0)),1.0)

## Strikes everyone inside a rectangle of the room. Returns how many it struck.
func strike(area: Rect2,direction: Vector2,foes: bool=true) -> int:
	var shape:=RectangleShape2D.new()
	shape.size=area.size
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=shape
	query.transform=Transform2D(0.0,room.global_position+area.get_center())
	query.collision_mask=24 if foes else 8
	query.collide_with_areas=true
	query.collide_with_bodies=false
	var count: int=0
	for result in get_world_2d().direct_space_state.intersect_shape(query,8):
		var target=result.collider
		if not target is DeliveryHurtbox: continue
		var body=target.get_parent()
		var foe: bool=body.is_in_group("enemies")
		if not foe and not body.is_in_group("player"): continue
		if clock-float(struck.get(target.get_instance_id(),-9.0))<AGAIN: continue
		var hit:=HitData.make(FOE_DAMAGE if foe else 1,direction,self,false)
		hit.kind="hazard"
		hit.knockback=160.0
		if target.take_hit(hit)!=HitData.Result.HIT: continue
		struck[target.get_instance_id()]=clock
		count+=1
	return count

## A place on this trap that answers the ronin's blade. The trap itself is the owner: its on_hit()
## is called for every cut, kunai or spirit slash that reaches it.
func answer_blades(size: Vector2,center: Vector2=Vector2.ZERO) -> DeliveryHurtbox:
	var hurtbox:=DeliveryHurtbox.new()
	hurtbox.name="Hurtbox"
	hurtbox.collision_layer=16
	hurtbox.collision_mask=0
	hurtbox.monitoring=false
	var collider:=CollisionShape2D.new()
	var shape:=RectangleShape2D.new()
	shape.size=size
	collider.shape=shape
	collider.position=center
	hurtbox.add_child(collider)
	add_child(hurtbox)
	return hurtbox

## A post from this height down to the ground (or out of sight, over a pit), in this trap's own space.
func post(x: float,top: float) -> void:
	var foot: float=minf(Scenery.ground_below(room.data,position+Vector2(x,top),true),room.room_size.y+20.0)-position.y
	SceneryArt.post(self,x,top,foot,clampi(region,0,SceneryArt.CASTLE),land)

## A beam that lies across the road (its upper left corner), in this land's wood.
const BEAM: float=6.0
func beam(at: Vector2,long: float) -> void:
	SceneryArt.part(self,"trap_beams",at,Rect2(0,clampi(region,0,SceneryArt.CASTLE)*BEAM,long/2.0,BEAM),land)

## How long a cord from a point goes up before it meets a ledge (or leaves the picture).
func cord_top(x: float) -> float:
	var ledge: Rect2=Scenery.ledge_above(room.data,position+Vector2(x,0))
	return (ledge.end.y if ledge.has_area() else -900.0)-position.y
