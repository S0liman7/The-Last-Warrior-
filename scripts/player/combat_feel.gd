extends Node
## What a blow feels like in his hands and on his body: his own cut pushes him back a little; a guard
## or a wall throws the blade back, and him with it; a cut that meets an enemy's blade throws both men
## back; and a blow that reaches him goes through and through him. Every number of it is here, on the node
## Player > CombatFeel. Whoever takes part in a blow stands still for a moment, and nobody else (Player.freeze).
## What it all looks like is drawn by PlayerEffects.
@export_group("Recoil")
## His own cut pushes him back for this long (s), at the speed the cut asks for (KatanaCut.recoil).
## Meanwhile no key moves him; then he has the speed of his legs again, so a run goes straight on.
@export var recoil_time: float=0.065
## A raised guard or a wall throws the blade back, and him with it (px/s).
@export var bounce_speed: float=300.0
## Freeze (s) when the blade rings on a guard or a wall.
@export var ring_stop: float=0.04
## Every push is multiplied by this: 0 takes the recoil away.
@export var recoil_share: float=1.0
@export_group("Footwork under a cut")
## Slower than this (px/s), and with no direction held, he cuts from a stand, with a step forward.
@export var stand_below: float=60.0
## How hard the planted cut stops him when its leap is over (px/s²).
@export var plant_braking: float=12000.0
## No cut carries him closer to a foe than this: from the middle of his body to the foe's near side (px).
@export var arm_length: float=26.0
## When his last cut has thrown the foe away, he goes after it, at most this far in one step (px).
@export var longest_step: float=48.0
@export_group("Crossed blades")
## His cut and an enemy's blade meet at the same moment: both stand still for this long (s), nobody is hurt,
## and he has a moment of safety. A perfect parry gives more of everything.
@export var clash_stop: float=0.10
@export var clash_safety: float=0.30
@export var ki_per_clash: float=8.0
## Freeze (s) when he cuts an arrow out of the air.
@export var arrow_stop: float=0.03
@export_group("From afar")
## Freeze of a foe (s) that is struck by something that has left his hand: a kunai, or a secret art.
@export var far_stop: float=0.05
@export_group("Wounds")
## When he is struck, he and whoever did it stand still for this long (s). How long he is safe afterwards is
## set on his Health node (invulnerability).
@export var hurt_stop: float=0.20
## The ink that bursts out of him: how many drops, and how fast (px/s).
@export var wound_drops: int=22
@export var wound_speed: float=360.0
## For this long he hears everything as if under water: no sound above this pitch (Hz).
@export var dull_time: float=0.5
@export var dull_pitch: float=520.0
@export_group("Ink")
## Ink thrown from whatever his blade cuts: how many drops, and how fast (px/s).
@export var ink_drops: int=9
@export var ink_speed: float=260.0

## The push of his own blade: seconds left, and its speed (px/s, right is positive).
var recoil_left: float=0.0
var recoil_speed: float=0.0
## The ronin.
@onready var p=get_parent()

# --- Recoil ---------------------------------------------------------------------------------------
## Pushes him back, a little from a body, hard from a guard or a wall. Never off a ledge.
func recoil(speed: float) -> void:
	speed*=recoil_share*p.omamori.recoil
	if speed<=0.0 or (p.is_on_floor() and _edge_behind(speed*recoil_time)): return
	recoil_left=recoil_time
	recoil_speed=-p.facing*speed

func _edge_behind(distance: float) -> bool:
	var heel: Vector2=p.global_position+Vector2(-p.facing*distance,-8)
	return _ray(heel,heel+Vector2(0,32)).is_empty()

func _ray(from: Vector2,to: Vector2) -> Dictionary:
	return p.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from,to,1))

## Steel on steel, or on stone: sparks, a short freeze, and he bounces off. `foe`: whoever raised his guard.
func ring(at: Vector2,foe: Node=null) -> void:
	p.effects.clang(at,p.facing)
	Sound.play("blade_ring",-8)
	p.freeze(ring_stop,[p,foe])
	# Nothing stops a slam on its way down, nor a Whirlwind.
	if not p.fsm.current.stands_firm(): recoil(bounce_speed)
	if p.is_on_floor() and recoil_left>0.0: p.scuffed.emit(-p.facing,.5)
	p.rang.emit(at)

## True when the blade meets a wall within `reach` px in front of him, and rings on it.
func strike_wall(reach: float) -> bool:
	var from: Vector2=p.global_position+Vector2(0,-30)
	var wall: Dictionary=_ray(from,from+Vector2(p.facing*reach*p.omamori.reach,0))
	# The borders of a room stand just outside the picture: there is nothing to ring on.
	if wall.is_empty() or wall.position.x<=0.0 or wall.position.x>=p.get_parent().room_size.x: return false
	ring(wall.position)
	return true

# --- Sound ----------------------------------------------------------------------------------------
## The blade has struck somebody. Every cut says what that sounds like (KatanaCut.hit_sound), and no two blows
## sound quite the same.
func sound_the_hit(hit: HitData) -> void:
	if hit.cut==null: Sound.play("katana_hit",-6)
	else: Sound.play(hit.cut.hit_sound,hit.cut.hit_volume,hit.cut.hit_pitch*randf_range(.97,1.03))

# --- Footwork -------------------------------------------------------------------------------------
## How far he can still go before he stands at arm's length of the nearest foe in front of him (px), as
## far as `reach` px ahead. Infinite if nobody is there.
func room_ahead(reach: float) -> float:
	var nearest: float=INF
	for foe in foes_ahead(reach):
		var body: Rect2=Hitbox.box_of(foe)
		var near: float=body.position.x-p.global_position.x if p.facing>0 else p.global_position.x-body.end.x
		nearest=minf(nearest,near)
	return nearest if is_inf(nearest) else maxf(0.0,nearest-arm_length)

## The foes in front of him, as far as `reach` px ahead and as high as his own body.
func foes_ahead(reach: float) -> Array[DeliveryHurtbox]:
	var at: Vector2=p.global_position
	return foes_in(Rect2(at.x if p.facing>0 else at.x-reach,at.y-48.0,reach,44.0))

## The foes that touch this part of the world. (A bell or a lantern on the road is none.)
func foes_in(area: Rect2) -> Array[DeliveryHurtbox]:
	var box:=RectangleShape2D.new()
	box.size=area.size
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=box
	query.transform=Transform2D(0.0,area.get_center())
	query.collision_mask=p.katana.target_mask
	query.collide_with_areas=true
	query.collide_with_bodies=false
	var foes: Array[DeliveryHurtbox]=[]
	for found in p.get_world_2d().direct_space_state.intersect_shape(query,16):
		if found.collider is DeliveryHurtbox and not found.collider.get_parent().is_in_group("road_traps"): foes.append(found.collider)
	return foes

# --- Crossed blades -------------------------------------------------------------------------------
## The katana met other blades. A sword in the middle of its swing throws a plain cut back; the
## Iaido Strike and the Shadow Step go straight through. Arrows fall to any of them.
func cross(blades: Array) -> void:
	var plain: bool=p.katana.hit.kind=="cut"
	for blade in blades:
		if not blade is DeliveryStrike: _cut_down(blade)
		elif plain: _clash(blade)

## A blow reaches him from in front while his own cut is out: the two blades meet instead.
func meets(hit: HitData) -> bool:
	if not p.katana.active or p.katana.hit.kind!="cut" or hit.direction.x*p.facing>0.3 or not is_instance_valid(hit.source): return false
	# (A trap has no blade: its strike() is something it does.)
	var blade=hit.source.get("strike")
	if not blade is DeliveryStrike or not blade.crossable(): return false
	_clash(blade)
	return true

func _clash(blade: DeliveryStrike) -> void:
	var at: Vector2=p.katana.contact(blade)
	var foe: Node=blade.get_parent()
	blade.turned=true
	p.katana.deactivate()
	p.cut_landed=true
	p.invulnerable_left=maxf(p.invulnerable_left,clash_safety)
	p.add_ki(ki_per_clash)
	recoil(bounce_speed)
	p.effects.clash(at)
	Sound.play("clash",-3)
	p.freeze(clash_stop,[p,foe])
	if p.is_on_floor(): p.scuffed.emit(-p.facing,.7)
	p.clashed.emit(at)
	if foe.has_method("on_clash"): foe.on_clash(p)

func _cut_down(arrow: Node2D) -> void:
	p.cut_landed=true
	p.effects.clang(arrow.global_position,p.facing)
	Sound.play("arrow_cut",-6)
	p.freeze(arrow_stop,[p])
	arrow.cut_down()

# --- Wounds ---------------------------------------------------------------------------------------
## What every blow that reaches him does, the last one too: he stands still, ink bursts out of him to the
## `side` it drives him to, and his ears ring.
func wound(side: float) -> void:
	var at: Vector2=p.global_position+Vector2(0,-28)
	p.effects.wound(at,side)
	spill(at,Vector2(side,-.45),wound_drops,wound_speed)
	Sound.play("wound",-2,1.0,true)
	Sound.dull(dull_time,dull_pitch)
	p.freeze(hurt_stop,[p])

## The ink of a cut that landed, thrown the way the blade went (degrees, facing right) to this `side`.
func bleed(at: Vector2,slant: float,side: int) -> void:
	spill(at,Vector2.from_angle(deg_to_rad(slant))*Vector2(side,1),ink_drops,ink_speed)

## Ink from a wound, his own or another's (the room draws it, so it stays when he moves on).
func spill(at: Vector2,way: Vector2,drops: int,speed: float) -> void:
	var fx=p.get_parent().get("fx")
	if fx!=null: fx.ink(at,way,drops,speed)

## The Chestnut Burr: whoever struck him up close is cut in return.
func prick(hit: HitData) -> void:
	if p.omamori.thorns<=0 or not is_instance_valid(hit.source) or not hit.source.has_node("Hurtbox"): return
	var side: float=-signf(hit.direction.x)
	var sting:=HitData.make(p.omamori.thorns,Vector2(side,0),p,false)
	sting.knockback=160.0
	sting.kind="thorns"
	hit.source.get_node("Hurtbox").take_hit(sting)
	var fx=p.get_parent().get("fx")
	if fx!=null: fx.burst(p.global_position+Vector2(side*16,-30),Color("d9a05a"),12,260)
