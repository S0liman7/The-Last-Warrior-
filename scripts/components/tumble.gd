class_name Tumble
extends Node
## What a launcher does to a foe, the same for ordinary enemies and for guardians: it flies, and can do
## nothing. The cuts of an air combo hold it up there, a slam drives it down. It falls on its back, lies there
## for a moment and gets up again. From the first touch of the ground until it stands nothing can strike it, and
## nothing launches it a second time before that.
##
## The node sits in the two scenes from which every foe is made (enemy_tactical.tscn and samurai_boss.tscn), so
## these numbers stand in the Inspector. The body itself does the moving: it calls step() before it moves and
## touch() when it has the ground under its feet.
signal thrown
## It has come down (`slammed`: a slam has driven it into the ground).
signal landed(slammed: bool)
@export_group("In the air")
## A blow has to lift at least this fast (px/s) to count as a launch. A weaker one only makes a light foe hop, and
## it comes down on its feet.
@export var least_launch: float=400.0
## Its weight (px/s²), and how fast it falls at most.
@export var gravity: float=1450.0
@export var fastest_fall: float=700.0
## How far it leans back in flight (1 is flat on its back), and how fast it turns over (per second).
@export_range(0.0,1.0) var lean: float=0.7
@export var turning: float=4.0
## Whoever has only hopped, or falls out of the sky, is thrown on his back by a slam. (Guardians are not: only the
## launcher brings them down.)
@export var slam_topples: bool=true
## In flight nothing but the ground stops it. (Guardians: the ledges of their arenas would catch them.)
@export var through_ledges: bool=false
@export_group("On the ground")
## How fast a slammed one bounces up again (px/s, for weight 1).
@export var bounce: float=120.0
## Seconds it lies there, and seconds it needs to get up. Nothing can strike it in that time.
@export var lie_seconds: float=0.12
@export var rise_seconds: float=0.28
## A body lies flatter than it is wide: how thick it is then, compared with its width.
@export_range(0.1,1.0) var thickness: float=0.6
## "" on its feet, "air", "down" (it lies there), "up" (it gets up), and the seconds since that began.
var part: String=""
var clock: float=0.0
## In the air, launched or not: the seconds left in which a cut keeps it from falling, and the speed at which a slam
## drives it down.
var held: float=0.0
var driven: float=0.0
## For the drawing: how far it has turned over (0 upright, 1 flat on its back), and to which side its head points.
var turn: float=0.0
var way: float=1.0
## Where the ground is for those whom nothing else would stop (ghosts and guardians).
var line: float=INF
var _mask: int=-1
@onready var body: CharacterBody2D=get_parent()

func tumbling() -> bool: return part!=""

## It lies there or gets up.
func on_the_ground() -> bool: return part=="down" or part=="up"

func grounded() -> bool: return body.is_on_floor() or body.position.y>=line-.1

## Whether this blow launches somebody.
func lifts(hit: HitData) -> bool: return hit.launch>=least_launch

# --- Blows ----------------------------------------------------------------------------------------
## What a blow does to its flight: a launcher sends it up (`share` of the full height), and in the air a cut holds it
## where it is and a slam drives it down. False if it was no such blow.
func take(hit: HitData,share: float=1.0) -> bool:
	if part=="" and lifts(hit):
		_throw(hit,share)
		return true
	if grounded(): return false
	if hit.drive>0.0:
		held=0.0
		driven=hit.drive
		body.velocity.y=driven
		if part=="" and slam_topples: _off_its_feet(hit)
		return true
	if hit.hang>0.0:
		driven=0.0
		held=hit.hang
		body.velocity.y=minf(body.velocity.y,0.0)
		return true
	return false

## Everybody is thrown to the same height over the ground, whoever floats or has just hopped as well.
func _throw(hit: HitData,share: float) -> void:
	var above: float=maxf(0.0,hit.source.position.y-body.position.y) if is_instance_valid(hit.source) and hit.source is Node2D else 0.0
	var full: float=hit.launch*hit.launch*share
	held=0.0
	driven=0.0
	body.velocity.y=-sqrt(maxf(full-2.0*gravity*above,full*.1))
	_off_its_feet(hit)

func _off_its_feet(hit: HitData) -> void:
	if hit.direction.x!=0.0: way=signf(hit.direction.x)
	if through_ledges and _mask<0:
		_mask=body.collision_mask
		body.collision_mask=0
	_go("air")
	thrown.emit()

## It stays where it is for a moment: the ronin dashes past it, or whirls beside it.
func hold(seconds: float) -> void:
	driven=0.0
	held=maxf(held,seconds)
	body.velocity.y=0.0

## A whirlwind draws it to the ronin's place `to`, `step` px at once, until its near side is `near` px away. In the
## air it is held, at his height.
func draw_in(to: Vector2,near: float,step: float) -> void:
	var apart: float=to.x-body.position.x
	var way:=Vector2(signf(apart)*clampf(absf(apart)-near-body.profile.body_size.x*.5,0.0,step),0.0)
	if not grounded():
		hold(.05)
		way.y=clampf(to.y-body.position.y,-step,step)
	elif way.x!=0.0 and body.has_method("ground_at") and body.ground_at(body.position.x+signf(apart)*(absf(way.x)+12.0),body.position.y-10.0).get("position",Vector2(0,INF)).y>body.position.y+30.0: return
	body.move_and_collide(way)

# --- Frame by frame -------------------------------------------------------------------------------
func _go(next: String) -> void:
	part=next
	clock=0.0

## Before it moves. True in the moment in which it stands again.
func step(delta: float) -> bool:
	clock+=delta
	match part:
		"air": turn=move_toward(turn,1.0 if driven>0.0 else lean,turning*delta)
		"down":
			turn=move_toward(turn,1.0,turning*2.0*delta)
			if clock>=lie_seconds and grounded(): _go("up")
		"up":
			turn=1.0-smoothstep(0.0,1.0,clock/maxf(rise_seconds,.01))
			if clock>=rise_seconds:
				stop()
				return true
	sink(delta)
	return false

## Its weight. (Somebody who only hops falls in the same way.)
func sink(delta: float) -> void:
	held=maxf(0.0,held-delta)
	if held>0.0 and body.velocity.y>=0.0: body.velocity.y=0.0
	elif driven>0.0: body.velocity.y=driven
	else: body.velocity.y=minf(fastest_fall,body.velocity.y+gravity*delta)

## After it has moved: whoever passes through the ground stops where it is.
func stop_at_line() -> void:
	if body.position.y<line: return
	body.position.y=line
	body.velocity.y=minf(body.velocity.y,0.0)

## It has the ground under its feet: the flight is over. A slammed one bounces once.
func touch() -> void:
	var slammed: bool=driven>0.0
	held=0.0
	driven=0.0
	if part!="air": return
	_go("down")
	if slammed: body.velocity.y=-bounce/maxf(1.0,body.profile.weight)
	landed.emit(slammed)

## The last blow has found it in the air: it falls, and its own way of dying takes over while it turns back.
func fall_dead(delta: float) -> void:
	part=""
	held=0.0
	driven=0.0
	turn=move_toward(turn,0.0,delta*3.0)

## Where the figure of somebody lies who has no pictures for it: turned over around his middle, `share` of the whole
## way, and with his lowest corner on the ground. (`size` and `middle` of the body when it stands.)
func lying(size: Vector2,middle: Vector2,share: float) -> Transform2D:
	var angle: float=way*turn*share*PI*.5
	var half: float=size.y*.5*absf(cos(angle))+size.x*thickness*.5*absf(sin(angle))
	var place:=Vector2(middle.x,middle.y+size.y*.5-half)
	return Transform2D(angle,place)*Transform2D(0.0,-middle)

## On its feet, whatever it was: it stands again, or the encounter is over.
func stop() -> void:
	_go("")
	held=0.0
	driven=0.0
	turn=0.0
	line=INF
	if _mask>=0: body.collision_mask=_mask
	_mask=-1
