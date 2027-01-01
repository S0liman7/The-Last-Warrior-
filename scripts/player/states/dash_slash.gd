extends SkillState
## Dash Slash: he draws back, dashes through the foe before him, stops at arm's length behind it and turns to
## face it. A moment later the cut opens along the whole way he came, on everybody he has passed. Nothing can
## strike him while he dashes; and as he is past the foe before the cut counts, no raised guard helps against it.
##
## Whoever stands where he would come to a stop is passed as well. In the air he goes straight for the middle of
## a foe that is up there with him. With nobody before him he dashes a short way and looks on. A wall stops him,
## and from the ground he never ends over a drop.
## With nobody before him he goes this far (px).
@export var alone: float=110.0
## He never goes further than this, however many stand in his way (px).
@export var furthest: float=360.0
## From the ground he stops at least this far from the edge of a drop (px).
@export var edge: float=10.0
## Half the breadth of his body, and how high it reaches over his feet (px).
const BODY:=Vector2(12,46)
## "draw", "dash", "wait", "cut" or "rest", and when it began.
var phase: String="draw"
var began: float=0.0
## Where the dash began, which way it went, and the place he wants to reach.
var from:=Vector2.ZERO
var way: int=1
var goal:=Vector2.ZERO
var passed: Array[DeliveryHurtbox]=[]
var _last:=Vector2.ZERO

func enter(previous: String,data: Dictionary) -> void:
	super(previous,data)
	passed.clear()
	_begin("draw")
	player.visual.play_anim(&"heavy_charge",true)
	Sound.play("iaido_charge",-13,1.5)

func _begin(next: String) -> void:
	phase=next
	began=elapsed

func physics_update(delta: float) -> void:
	var p=player
	var age: float=elapsed-began
	match phase:
		"draw":
			brake(delta)
			hover(delta)
			turn()
			_hold_up(p.feel.foes_ahead(cut.distance))
			if age>=cut.startup:
				_go()
				_dash(delta)
		"dash": _dash(delta)
		"wait":
			_stand(delta)
			_hold_up(passed)
			if age>=cut.delay: _strike()
		"cut":
			_stand(delta)
			if age>=cut.active:
				p.katana.deactivate()
				_begin("rest")
		"rest":
			brake(delta)
			p.fall(delta)
			if leave(age): return
			if age>=cut.recovery: settle()

# --- Through them ---------------------------------------------------------------------------------
func _go() -> void:
	var p=player
	spend()
	way=p.facing
	from=p.global_position
	_last=from
	goal=_behind_them()
	_begin("dash")
	p.effects.ghosting=true
	p.visual.play_anim(&"dash",true)
	if p.is_on_floor(): p.scuffed.emit(-float(way),1.0)
	Sound.play("dash",-6,.85)

func _dash(delta: float) -> void:
	var p=player
	_pass_them()
	var left: Vector2=goal-p.global_position
	var age: float=elapsed-began
	if left.x*way<.5 or (age>.02 and p.is_on_wall()) or age>furthest/cut.speed+.1:
		_stop()
		return
	p.velocity=left.normalized()*minf(cut.speed,left.length()/delta)
	p.invulnerable_left=maxf(p.invulnerable_left,.05)

## Where he stops: past the nearest foe before him, and past the next one too if he would stand inside it.
func _behind_them() -> Vector2:
	var p=player
	# The near and the far side of each, from the middle of his body, and how high its middle is.
	var bodies: Array[Vector3]=[]
	for area in p.feel.foes_ahead(furthest):
		var foe: Node=area.get_parent()
		if foe.get("state")=="dormant": continue
		var box: Rect2=Hitbox.box_of(area)
		var sides:=Vector2(box.position.x-from.x,box.end.x-from.x) if way>0 else Vector2(from.x-box.end.x,from.x-box.position.x)
		var up_there: bool=not p.is_on_floor() and foe is CharacterBody2D and not foe.is_on_floor()
		if sides.y>4.0: bodies.append(Vector3(sides.x,sides.y,box.get_center().y+BODY.y*.5-from.y if up_there else 0.0))
	bodies.sort()
	var stop: float=0.0
	for body in bodies:
		if body.x>(cut.distance if stop==0.0 else stop+BODY.x): break
		stop=maxf(stop,body.y+p.feel.arm_length)
	if stop==0.0: stop=alone
	stop=minf(stop,furthest)
	if p.is_on_floor():
		while stop>0.0 and not (_ground_at(stop) and _ground_at(stop+edge)): stop-=8.0
	return from+Vector2(way*maxf(stop,0.0),bodies[0].z if not bodies.is_empty() and bodies[0].x<=cut.distance else 0.0)

func _ground_at(ahead: float) -> bool:
	var at:=from+Vector2(way*ahead,-10)
	var ray:=PhysicsRayQueryParameters2D.create(at,at+Vector2(0,44),player.collision_mask)
	return not player.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

## Whoever his body touches on the way.
func _pass_them() -> void:
	var p=player
	var at: Vector2=p.global_position
	var swept:=Rect2(_last,Vector2.ZERO).expand(at).grow_individual(BODY.x,BODY.y,BODY.x,-4.0)
	_last=at
	for area in p.feel.foes_in(swept):
		if not passed.has(area): passed.append(area)
	_hold_up(passed)

## Those who are in the air stay there until the cut opens.
func _hold_up(foes: Array[DeliveryHurtbox]) -> void:
	for area in foes:
		if is_instance_valid(area) and area.get_parent().has_method("hold_up"): area.get_parent().hold_up(.05)

# --- Behind them ----------------------------------------------------------------------------------
func _stop() -> void:
	var p=player
	_begin("wait")
	p.velocity=Vector2.ZERO
	p.effects.ghosting=false
	if passed.any(func(area) -> bool: return is_instance_valid(area) and (area.global_position.x-p.global_position.x)*way<0.0): p.facing=-way
	p.visual.play_anim(&"heavy_attack",true)
	p.visual.frame=11
	p.visual.pause()
	if p.is_on_floor(): p.scuffed.emit(float(way),.8)

func _stand(delta: float) -> void:
	var p=player
	p.velocity.x=0.0
	if p.is_on_floor(): p.fall(delta)
	else: p.velocity.y=0.0

## The cut opens: one box over the whole way he came. Whoever has left it since is struck where he is.
func _strike() -> void:
	var p=player
	_begin("cut")
	var hit:=blow()
	hit.sure=true
	hit.through=true
	var back: float=from.x-p.global_position.x
	p.katana.activate(Vector2(back*.5,cut.hitbox_offset.y),Vector2(absf(back)+cut.hitbox_size.x,cut.hitbox_size.y),hit)
	for area in passed:
		if is_instance_valid(area): p.katana.strike(area)
	p.effects.line_cut(p.katana.box())
	p.visual.play_anim(&"heavy_attack",true)
	p.visual.frame=8
	Sound.play(cut.sound,-5,cut.pitch)

func exit() -> void:
	super()
	var p=player
	p.effects.ghosting=false
	# Broken off in the middle of it, he keeps no more speed than his legs can give him.
	if phase=="dash": p.velocity.x=clampf(p.velocity.x,-p.move_speed,p.move_speed)

func part() -> String: return {"draw":"startup","dash":"active","wait":"active","cut":"active","rest":"recovery"}[phase]
## (How long he is under way depends on the foe.)
func times() -> Array[float]: return []
