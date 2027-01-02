class_name ArtEffect
extends Node2D
## The base of what a secret art leaves in the world: a wave, a blade, a flame, a hand of bone. The
## ronin's Art state makes it, hands over the numbers of the art (`n`, all of them in the Inspector:
## Player > StateMachine > Art) and lets it go. It strikes, draws and removes itself.
var art: String=""
var n: Dictionary={}
## The ronin who used the art, and the way he faced.
var ronin: CharacterBody2D
var facing: int=1
var age: float=0.0
var light:=Color("f2c66d")
## Hurtboxes that have had their blow already.
var struck: Array[int]=[]
var _query:=PhysicsShapeQueryParameters2D.new()
var _box:=RectangleShape2D.new()
var _round:=CircleShape2D.new()

func _ready() -> void:
	add_to_group("player_projectiles")
	add_to_group("secret_arts")
	z_index=4
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	light=RoninArts.light(art)

## While this is true he cannot use the same art again (his blade is still in the air).
func busy() -> bool: return false
## While this is true the art still holds his own body (iron, or a chain that pulls him).
func holds() -> bool: return false

func fx() -> Node: return get_parent().get("fx")

# --- Who is struck --------------------------------------------------------------------------------
func box(size: Vector2) -> Shape2D:
	_box.size=size
	return _box
func circle(radius: float) -> Shape2D:
	_round.radius=radius
	return _round

## Every hurtbox of a foe or a guardian that touches the shape around `middle` (in the room).
func touched(shape: Shape2D,middle: Vector2) -> Array[DeliveryHurtbox]:
	var list: Array[DeliveryHurtbox]=[]
	_query.shape=shape
	_query.transform=Transform2D(0.0,middle)
	_query.collision_mask=16
	_query.collide_with_areas=true
	_query.collide_with_bodies=false
	for found in get_world_2d().direct_space_state.intersect_shape(_query,16):
		if found.collider is DeliveryHurtbox: list.append(found.collider)
	return list

## Strikes everybody in the shape who has not been struck yet, and drives them away from `centre_x`.
## Returns how many blows landed.
func strike(shape: Shape2D,middle: Vector2,blow: Dictionary,centre_x: float=NAN) -> int:
	var landed: int=0
	for area in touched(shape,middle):
		if struck.has(area.get_instance_id()): continue
		struck.append(area.get_instance_id())
		var side: float=float(facing) if is_nan(centre_x) else signf(area.global_position.x-centre_x)
		if hit_one(area,blow,side if side!=0.0 else float(facing)): landed+=1
	return landed

## One blow: `damage`, and if they are there `push`, `stagger`, `lift` and `breaks` (the guard).
func hit_one(area: DeliveryHurtbox,blow: Dictionary,side: float) -> bool:
	var damage: float=blow.get("damage",1.0)
	var hit:=HitData.make(ronin.power(damage) if is_instance_valid(ronin) else damage,Vector2(side,0),ronin,false)
	hit.kind="art"
	hit.knockback=float(blow.get("push",0.0))
	hit.stagger=float(blow.get("stagger",0.0))
	hit.launch=float(blow.get("lift",0.0))
	hit.guard_break=float(blow.get("breaks",0.0))>0.0
	if area.take_hit(hit)!=HitData.Result.HIT: return false
	if is_instance_valid(ronin): ronin.on_skill_hit(area,hit)
	return true

## The foes of this room and its guardian, as long as they stand and can be struck.
func foes() -> Array:
	var list: Array=get_tree().get_nodes_in_group("enemies")
	var boss=get_parent().get("boss")
	if is_instance_valid(boss): list.append(boss)
	return list.filter(func(foe) -> bool:
		if foe.get_parent()!=get_parent() or foe.get("health")==null or foe.health.dead or foe.get("state")=="dormant": return false
		return not foe.has_method("accepts_hit") or foe.accepts_hit())

static func middle_of(foe: Node2D) -> Vector2: return foe.position+foe.profile.body_center

## Guardians, the five thieves and whoever wears iron: nothing drags them about.
static func heavy(foe: Node2D) -> bool:
	return foe is SamuraiBoss or (foe.has_method("super_armor") and foe.super_armor()) or foe.profile.weight>1.6

## Holds a light foe where it stands. An art holds nobody twice within `again` seconds: otherwise it
## could keep a foe from ever striking back.
func hold(foe: Node2D,seconds: float,push: float=0.0) -> bool:
	if heavy(foe) or foe.health.dead or int(foe.get_meta("held_until",0))>Engine.get_physics_frames(): return false
	foe.set_meta("held_until",Engine.get_physics_frames()+int((seconds+float(n.get("again",6.0)))*Engine.physics_ticks_per_second))
	foe.stun(seconds,push)
	return true

## Breaks what flies at him inside the box: arrows, ghost lights, thrown knives, and with `fires` also
## the flames, the smoke and the breath of a guardian. Returns how many.
func clear_shots(area: Rect2,fires: bool=false) -> int:
	var count: int=0
	for blade in get_tree().get_nodes_in_group("blades"):
		if blade is DeliveryStrike or not is_instance_valid(blade) or blade.is_queued_for_deletion(): continue
		if blade.crossable() and area.intersects(blade.box()):
			blade.cut_down()
			count+=1
	if fires:
		for danger in get_tree().get_nodes_in_group("boss_dangers"):
			if danger.is_queued_for_deletion() or not str(danger.get("kind")) in ["fire","wisp","smoke","breath"]: continue
			if not area.has_point(danger.global_position+Vector2(0,-10)): continue
			if fx()!=null: fx().burst(danger.position+Vector2(0,-10),Color("e8f4ff"),6,90)
			danger.cancel()
			count+=1
	return count

## The ground under a point (its y), or NAN when there is none within `deep` px.
func ground_under(at: Vector2,deep: float=320.0) -> float:
	var ray:=PhysicsRayQueryParameters2D.create(at,at+Vector2(0,deep),513)
	var found: Dictionary=get_world_2d().direct_space_state.intersect_ray(ray)
	return found.position.y if not found.is_empty() else NAN

func wall_between(from: Vector2,to: Vector2) -> bool:
	return not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from,to,1)).is_empty()
