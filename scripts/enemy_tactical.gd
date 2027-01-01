class_name TacticalEnemy
extends CharacterBody2D
## Lifecycle, perception and safety shared by the four new enemy scenes.
signal projectile_requested(at: Vector2,motion: Vector2,wave: bool)
signal hazard_requested(spec: Dictionary)
@export var profile: EnemyProfile
## Seconds an enemy reels after the ronin parries its attack.
@export var parry_stun: float=1.2
## Seconds an enemy reels after an Iaido Strike breaks its guard.
@export var guard_break_stun: float=0.7
@export_group("When thrown")
## Its feet brake a thrown enemy (px/s²); through the air it flies on.
@export var ground_drag: float=1600.0
@export var air_drag: float=300.0
## Share of a throw that goes upward, for the light ones (EnemyProfile.weight up to 1).
@export_range(0.0,1.0) var hop: float=0.5
## Share of a throw that reaches an enemy already in the air, so that an air combo can go on.
@export_range(0.0,1.0) var air_share: float=0.4
## A slam drives it into the ground: how fast it bounces up again (px/s, for weight 1).
@export var crash_bounce: float=150.0
@export_group("When it falls")
## Its last blow throws it this many times as far as the same blow throws a living one.
@export var fall_share: float=1.5
## How fast the last blow lifts it off the ground (px/s, for weight 1).
@export var fall_lift: float=300.0
## Seconds until a body of weight 1 has turned over and lies flat. A heavy one topples slowly.
@export var fall_time: float=0.34
## Share of its speed a body keeps when it bounces off the ground or a wall.
@export_range(0.0,1.0) var fall_bounce: float=0.25
## Seconds the body lies still, and seconds it takes to fade.
@export var lie_time: float=0.9
@export var fade_time: float=0.6
@export_group("Crossed blades")
## The speed at which a crossed blade throws it back (px/s, for weight 1), and how long it reels.
@export var clash_push: float=320.0
@export var clash_time: float=0.24
@export_group("When cut again and again")
## Cuts that follow each other within this many seconds count as one attack on him; after
## EnemyProfile.patience of them he sets his feet and answers. (Never on the Traveller's path.)
@export var press_window: float=1.1
## Seconds he stands his ground, and the share of a throw that still moves him then.
@export var brace_seconds: float=1.0
@export_range(0.0,1.0) var brace_share: float=0.3
## Seconds he needs to find his feet after a cut that did stop him.
@export var flinch_rest: float=0.35
var stun_left: float=0
## Seconds of ice left on it (a Frozen Cut): it stands stock still until the ice cracks.
var frozen_left: float=0
@onready var health: CourierHealth=$Health
@onready var strike: DeliveryStrike=$Strike
var kind: String:
	get: return profile.id
var player
var home:=Vector2.ZERO
var facing: int=-1
var state: String="rest"
var clock: float=0
var age: float=0
var active: bool=true
var block_flash: float=0
var hurt_left: float=0
## What it does when it has found its feet again. After crossed blades it comes straight on.
var after_hurt: String="recover"
var target:=Vector2.ZERO
var floor_y: float=640
var aborted: bool=false
var pips: Node2D
## The body after its last blow: the side it was thrown to, how far it has turned over (0 upright,
## 1 lying flat), whether it has struck the ground, and the seconds it has lain still.
var fall_way: float=1.0
var tilt: float=0.0
var fallen: bool=false
var lying: float=0.0
## Cuts taken in a row (see _hurt()), when the last one landed, and the seconds left in which
## ordinary cuts no longer stop him.
var pressed_in: int=0
var last_cut: float=-9.0
var braced_left: float=0.0
## In the air: thrown up by a launcher and not on its feet again yet (until then nothing throws it up once
## more), the seconds left in which a cut keeps it from falling, and the speed at which a slam drives it down.
var launched: bool=false
var held_up: float=0.0
var driven: float=0.0
func effects():
	# The room's decorative effect layer; absent in bare fixtures.
	var room=get_parent()
	return room.get("fx") if is_instance_valid(room) else null
func _ready() -> void:
	# His numbers follow the path the player has chosen (a copy, never the shared resource).
	profile=RoninPath.foe(profile,Progress.path())
	home=position
	target=home
	health.configure(profile.health_points)
	pips=Node2D.new()
	pips.set_script(preload("res://scripts/health_pips.gd"))
	add_child(pips)
	for path in ["CollisionShape2D","Hurtbox/CollisionShape2D"]:
		var collider: CollisionShape2D=get_node(path)
		collider.shape=collider.shape.duplicate()
		collider.shape.size=profile.body_size
		collider.position=profile.body_center
	floor_snap_length=0 if flying() else 6
	health.damaged.connect(_hurt)
	health.died.connect(_die)
## Flying enemies ignore gravity when knocked about.
func flying() -> bool: return kind in ["weaver","drifter","ray","cable"]
func change(next: String) -> void:
	state=next
	clock=0
	strike.disable()
	if next=="windup": Sound.play(kind+"_warn",-13)
	if next in ["attack","drop","burrow"]: Sound.play(kind+"_attack",-13)
func set_vulnerable(value: bool) -> void:
	$Hurtbox.collision_layer=16 if value else 0
	# Deferred: this can run inside a physics callback (a deflected arrow striking its archer).
	$Hurtbox.set_deferred("monitorable",value)
func accepts_hit() -> bool: return active and state not in ["burrow","mark","dead"]
func accepts_directional_hit(_direction: Vector2) -> bool: return true
func visible_in_camera() -> bool:
	if not is_instance_valid(player): return false
	var camera: Camera2D=player.camera
	var span:=Vector2(1280,720)/camera.zoom
	return Rect2(camera.get_screen_center_position()-span*.5+Vector2(65,75),span-Vector2(130,145)).has_point(global_position+profile.body_center)
func sees_player() -> bool:
	if not is_instance_valid(player) or player.health.dead or player.locked: return false
	if position.distance_to(player.position)>profile.awareness or not visible_in_camera(): return false
	var ray:=PhysicsRayQueryParameters2D.create(global_position+profile.body_center,player.global_position+Vector2(0,-25),1)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
func ground_at(x: float,from_y: float) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x,from_y),Vector2(x,from_y+480),1))
func checkpoint_clear(point: Vector2,margin: float=155) -> bool:
	for object in get_parent().objects:
		if object.kind=="checkpoint" and absf(object.position.y-point.y)<85 and absf(object.position.x-point.x)<margin: return false
	return true
func safe_ground(point: Vector2) -> bool:
	return checkpoint_clear(point) and get_parent().is_safe_floor(point)
func walk(speed: float,delta: float) -> void:
	if state=="approach" and ronin_kneels(profile.awareness): speed=clampf(speed*1.7,-300.0,300.0)
	_sink(delta)
	var ray:=PhysicsRayQueryParameters2D.create(global_position+Vector2(signf(speed)*32,-6),global_position+Vector2(signf(speed)*32,25),1)
	var hit:=get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or is_on_wall(): velocity.x=0
	else: velocity.x=speed
func step(_delta: float,_seen: bool) -> void: pass

## Whether the blow he winds up costs two seals (the red mark over his head).
func marks_heavy() -> bool: return strike.damage>1 and state=="windup"

# --- Tactics shared by the enemies ----------------------------------------------------------------
## States in which an enemy is winding up or striking.
const STRIKE_STATES: Array[String]=["windup","attack","thrust_windup","thrust","slam_windup","slam","rise_windup","rise","combo_pause"]
## A crowd presses without piling in: at most this many nearby enemies strike at once; the others
## wait their turn a little way off. (The Master's path allows one more.)
const MAX_STRIKERS: int=2

func may_strike() -> bool:
	var strikers: int=0
	for other in get_tree().get_nodes_in_group("enemies"):
		if other==self or not is_instance_valid(other) or other.get("health")==null or other.health.dead: continue
		if other.state in STRIKE_STATES and other.position.distance_to(position)<420.0: strikers+=1
	return strikers<maxi(MAX_STRIKERS,int(RoninPath.info(Progress.path()).strikers))

## True while the ronin kneels for a Healing Breath within `reach`: nobody lets him finish in peace.
func ronin_kneels(reach: float) -> bool:
	return is_instance_valid(player) and player.has_method("kneeling") and player.kneeling() and position.distance_to(player.position)<reach and bool(RoninPath.info(Progress.path()).brace)

## True while the ronin recovers from a cut that hit nothing, within `reach`: a moment to punish.
func ronin_whiffed(reach: float) -> bool:
	return is_instance_valid(player) and player.has_method("whiffing") and player.whiffing() and absf(player.position.x-position.x)<reach and absf(player.position.y-position.y)<70.0

## True while the ronin winds up a cut or an Iaido Strike within `reach`.
func ronin_winding_up(reach: float) -> bool:
	return is_instance_valid(player) and player.has_method("winding_up") and player.winding_up() and absf(player.position.x-position.x)<reach and absf(player.position.y-position.y)<60.0

## Where to aim a shot at `speed` so it meets a running ronin (only along the ground he runs on).
func lead_target(speed: float) -> Vector2:
	var target: Vector2=player.global_position+Vector2(0,-30)
	var flight: float=clampf(global_position.distance_to(target)/maxf(speed,1.0),0.0,.5)
	return target+Vector2(player.velocity.x*flight*.8,0)
func hurt_started() -> void: pass
func _physics_process(delta: float) -> void:
	# Always the ronin of the "player" group, never a stored reference that may have gone stale.
	player=get_tree().get_first_node_in_group("player")
	if aborted:
		# The encounter stood down when the ronin fell. Once he is back on his feet in this
		# room, so is this enemy (a retry or any revive), with its hurtbox switched back on.
		if is_instance_valid(player) and not player.health.dead and not player.locked and player.get_parent()==get_parent(): resume_encounter()
		else: return
	if frozen_left<=0: age+=delta
	clock+=delta
	braced_left=maxf(0.0,braced_left-delta)
	block_flash=maxf(0,block_flash-delta)
	held_up=maxf(0.0,held_up-delta)
	if frozen_left>0:
		frozen_left-=delta
		if frozen_left<=0 or health.dead: _thaw()
	if health.dead:
		_fall(delta)
		return
	if not is_instance_valid(player): return
	if player.health.dead: abort_encounter(); return
	if state=="hurt":
		hurt_left=maxf(0,hurt_left-delta)
		_brake(delta)
		if not flying(): _sink(delta)
		# Thrown, it does nothing until it has landed and slid to a stop.
		if hurt_left<=0 and (flying() or (is_on_floor() and absf(velocity.x)<60.0)):
			change(after_hurt)
			# A flinch is no long rest: he is back in the fight soon (the Traveller's foes take their time).
			if after_hurt=="recover" and bool(RoninPath.info(Progress.path()).brace): clock=maxf(0.0,profile.recovery_seconds-flinch_rest)
	elif state=="stunned":
		# Reeling from a parry or a broken guard: harmless and open to every cut.
		stun_left=maxf(0,stun_left-delta)
		_brake(delta)
		if flying(): velocity.y=move_toward(velocity.y,0,700*delta)
		else: _sink(delta)
		if stun_left<=0 and (flying() or is_on_floor()): change("recover")
	else:
		if state in ["rest","approach","guard","recover"] and ronin_kneels(profile.awareness): clock+=delta
		step(delta,sees_player())
	move_and_slide()
	if is_on_floor() and velocity.y>=0.0: _touch_down()
	if position.y>get_parent().room_size.y+70: health.damage(health.maximum)

## Its weight. A cut of the air combo keeps it from falling for a moment; a slam drives it down.
func _sink(delta: float) -> void:
	if held_up>0.0 and velocity.y>=0.0: velocity.y=0.0
	elif driven>0.0: velocity.y=driven
	else: velocity.y=minf(700,velocity.y+1450*delta)

## It has the ground under its feet.
func _touch_down() -> void:
	held_up=0.0
	if driven>0.0: _crash()
	elif launched and hurt_left<=0.0 and absf(velocity.x)<60.0: launched=false

## Slammed into the ground: dust, and it bounces once.
func _crash() -> void:
	driven=0.0
	velocity.y=-crash_bounce/maxf(1.0,profile.weight)
	$Visual.feel_kick(Vector2(.16,-.14))
	Sound.play("body_fall",-9,.9)
	var fx=effects()
	if fx!=null: for side: float in [-1.0,1.0]: fx.dust(position,side,6,1.4)

## A thrown enemy: its feet brake it on the ground, through the air it flies on.
func _brake(delta: float) -> void:
	var sliding: bool=flying() or (is_on_floor() and velocity.y>=0.0)
	velocity.x=move_toward(velocity.x,0,(ground_drag if sliding else air_drag)*delta)

func stun(seconds: float,push: float=0.0) -> void:
	if health.dead or not active: return
	clear_owned_dangers()
	braced_left=0.0
	pressed_in=0
	change("stunned")
	stun_left=seconds
	set_vulnerable(true)
	velocity.x=push
	hurt_started()

func on_parried(by: Node) -> void:
	# The ronin deflected this enemy's attack: it staggers back, open to a counter.
	var side: float=signf(position.x-by.position.x) if is_instance_valid(by) else float(-facing)
	stun(parry_stun,side*210.0)
	Sound.play("parry_stun",-12)
	var fx=effects()
	if fx!=null: fx.ring(position+profile.body_center,Color("fff1c2"),40,.4)

## Whether the blow it is making now can be met by a blade.
func swings_blade() -> bool: return profile.blade

## Its blade met the ronin's: it is thrown back as well, unhurt, and comes on again.
func on_clash(by: Node2D) -> void:
	if health.dead or not active: return
	change("hurt")
	hurt_left=clash_time
	after_hurt="approach"
	velocity.x=(1.0 if position.x>=by.position.x else -1.0)*clash_push/profile.weight

func on_hit(hit: HitData) -> void:
	if health.dead: _throw_body(hit); return
	if braced_left>0 and hit.launch>0 and not flying():
		# Lifted off his feet, he cannot stand his ground.
		braced_left=0.0
		change("hurt")
		hurt_left=.18
		after_hurt="recover"
	var thrown: float=_push(hit)
	# An Iaido Strike or an Earth Breaker also breaks the guard, and throws even the heaviest.
	if hit.guard_break: stun(maxf(guard_break_stun,hit.chill),hit.direction.x*maxf(180.0,hit.knockback*.9))
	if not flying(): _lift(hit,thrown)
	if hit.chill>0:
		frozen_left=hit.chill
		Sound.play("freeze",-10,1.2)

## Thrown the way it was cut: a light one flies, a heavy one hardly moves. Gives back how fast (px/s).
func _push(hit: HitData) -> float:
	var grounded: bool=is_on_floor() or flying()
	var thrown: float=hit.knockback/profile.weight*(1.0 if grounded else air_share)
	if braced_left>0: thrown*=brace_share
	if thrown>0: velocity.x=hit.direction.x*thrown
	return thrown

## Off its feet it cannot act until it has landed (see "hurt"). A launcher throws it up, once until it stands
## again; in the air a cut of the air combo holds it where it is, and a slam drives it down.
func _lift(hit: HitData,thrown: float) -> void:
	var lift: float=0.0
	if hit.launch>0.0:
		if not launched: lift=hit.launch
		launched=true
	elif is_on_floor() and profile.weight<=1.0 and frozen_left<=0 and braced_left<=0: lift=thrown*hop
	if lift>0.0:
		held_up=0.0
		driven=0.0
		velocity.y=-lift
		if state=="hurt": hurt_left=maxf(hurt_left,lift/1450.0*2.0)
	elif is_on_floor(): return
	elif hit.drive>0.0:
		held_up=0.0
		driven=hit.drive
		velocity.y=driven
	elif hit.hang>0.0:
		driven=0.0
		held_up=hit.hang
		velocity.y=minf(velocity.y,0.0)

# --- In the hands of a skill ----------------------------------------------------------------------
## In the air it stays where it is for a moment: the ronin dashes past it, or whirls beside it.
func hold_up(seconds: float) -> void:
	if health.dead or flying() or is_on_floor(): return
	driven=0.0
	held_up=maxf(held_up,seconds)
	velocity.y=0.0

## A whirlwind draws it to the ronin's place `to`, `step` px at once, until its near side is `near` px away.
## On the ground it stays on the ground; in the air it is held, at his height. The heavy ones stand fast.
func draw_in(to: Vector2,near: float,step: float) -> void:
	if health.dead or not active or state=="dormant" or flying() or ArtEffect.heavy(self): return
	var apart: float=to.x-position.x
	var way:=Vector2(signf(apart)*clampf(absf(apart)-near-profile.body_size.x*.5,0.0,step),0.0)
	if not is_on_floor():
		hold_up(.05)
		way.y=clampf(to.y-position.y,-step,step)
	elif way.x!=0.0 and ground_at(position.x+signf(apart)*(absf(way.x)+12.0),position.y-10.0).get("position",Vector2(0,INF)).y>position.y+30.0: return
	move_and_collide(way)

func _thaw() -> void:
	frozen_left=0
	Sound.play("stone_crack",-14,1.7)
	var fx=effects()
	if fx!=null: fx.burst(position+profile.body_center,Color("d8f1ff"),12,170)

func _hurt(_amount: int,direction: Vector2) -> void:
	if health.dead: return
	if state=="stunned":
		# A stunned enemy keeps reeling; the cut only flashes it.
		velocity.x=direction.x*80
		pips.flash()
		Sound.play("impact",-16)
		return
	pressed_in=pressed_in+1 if age-last_cut<press_window else 1
	last_cut=age
	if braced_left>0 or (pressed_in>profile.patience and can_brace()):
		_brace(direction)
		return
	set_vulnerable(true)
	change("hurt")
	hurt_left=.18
	after_hurt="recover"
	# (On the way up it goes on rising; on the way down the blow stops its fall.)
	velocity=Vector2(direction.x*100/profile.weight,0.0 if flying() or is_on_floor() else minf(velocity.y,0.0))
	hurt_started()
	Sound.play("impact",-16)
	pips.flash()
	var fx=effects()
	if fx!=null: fx.burst(position+profile.body_center,profile.accent.lightened(.35),6,165)
## Cutting away at one foe without end does not work: after a few cuts in a row he sets his feet.
## Not in the air, not while he reels, and not on the Traveller's path.
func can_brace() -> bool:
	return bool(RoninPath.info(Progress.path()).brace) and frozen_left<=0 and state not in ["dormant","waking","dead"] and (flying() or is_on_floor())

## The cut still wounds him, but it no longer drives him back; and he answers it.
func _brace(direction: Vector2) -> void:
	var fresh: bool=braced_left<=0.0
	braced_left=brace_seconds
	block_flash=.1
	velocity.x=direction.x*40
	pips.flash()
	Sound.play("impact",-15)
	var fx=effects()
	if fx!=null: fx.burst(position+profile.body_center,profile.accent.lightened(.35),5,150)
	if not fresh: return
	pressed_in=0
	Sound.play("guard_block",-9,.72)
	if fx!=null: fx.ring(position+profile.body_center,Color("ffc24a"),42,.35)
	if state not in STRIKE_STATES: answer()

## What he does the moment his patience ends.
func answer() -> void: pass

func clear_owned_dangers() -> void:
	for danger in get_tree().get_nodes_in_group("enemy_dangers"):
		if danger.emitter!=null and danger.emitter.get_ref()==self: danger.cancel()
func _die() -> void:
	active=false
	change("dead")
	set_vulnerable(false)
	# Nobody bumps into the body any more; the ground and the walls still hold it.
	collision_layer=0
	# It sinks away from the ronin, unless the blow says otherwise (_throw_body comes right after).
	fall_way=-1.0 if is_instance_valid(player) and position.x<player.position.x else 1.0
	velocity=Vector2(fall_way*60.0,-fall_lift*.5)/profile.weight
	# A ghost has no body that could lie there: it is blown away at once.
	if flying(): lying=lie_time
	clear_owned_dangers()
	Sound.play("enemy_down",-12)
	var fx=effects()
	if fx!=null:
		# A stopped helper lets go of the post it was holding.
		fx.burst(position+profile.body_center,profile.accent.lightened(.3),12,170)
		fx.ring(position+profile.body_center,profile.accent,44)
		fx.paper(position+profile.body_center,3)

# --- How it falls -----------------------------------------------------------------------------
## The last cut throws the body the way it was cut: a rising slant lifts it high, a falling one
## keeps it low. A heavy body hardly leaves the ground.
func _throw_body(hit: HitData) -> void:
	if hit.direction.x!=0.0: fall_way=signf(hit.direction.x)
	var slant: float=sin(deg_to_rad(hit.mark_angle))
	velocity.x=fall_way*maxf(maxf(hit.knockback,hit.fling),60.0)*fall_share/profile.weight
	velocity.y=-maxf(fall_lift*(1.0-slant*.6),hit.launch)/profile.weight
	# A slam nails the body to the ground.
	if hit.drive>0.0 and not is_on_floor(): velocity=Vector2(velocity.x*air_share,hit.drive)

## The body flies, strikes the ground, lies still and fades.
func _fall(delta: float) -> void:
	tilt=minf(1.0,tilt+delta/(fall_time*sqrt(profile.weight)))
	_brake(delta)
	if flying(): velocity.y=move_toward(velocity.y,0,air_drag*delta)
	else: velocity.y=minf(700,velocity.y+1450*delta)
	var speed: Vector2=velocity
	move_and_slide()
	if is_on_wall(): velocity.x=-speed.x*fall_bounce
	if is_on_floor():
		# A heavy one that only topples strikes the ground when it has turned over.
		if speed.y>120.0 or (tilt>=1.0 and not fallen): _thud(speed.y)
		# Nothing under its middle: it slips off the edge instead of lying on air.
		var below:=ground_at(position.x,position.y-8)
		if below.is_empty() or below.position.y>position.y+12: velocity.x=fall_way*180.0
	if flying() or (fallen and is_on_floor() and absf(velocity.x)<20.0): lying+=delta
	if faded()>=1.0 or position.y>get_parent().room_size.y+70: queue_free()

func _thud(speed: float) -> void:
	velocity.y=-speed*fall_bounce
	# The first time loudest, and a heavy body louder than a light one.
	Sound.play("body_fall",(-20.0 if fallen else -12.0)+minf(6.0,profile.weight),1.15-minf(.4,profile.weight*.08))
	fallen=true
	$Visual.feel_kick(Vector2(-.14,.06))
	var fx=effects()
	if fx!=null: fx.dust(position,0,7,1.2)

## Whether the body has come to rest: nothing but its fading goes on, so it is not drawn anew.
func at_rest() -> bool: return fallen and tilt>=1.0 and lying>.35

## 0..1: how much of the body has faded.
func faded() -> float: return clampf((lying-lie_time)/maxf(fade_time,.01),0.0,1.0)

## The state an enemy returns to when an encounter resumes (a stone lion stays a statue).
var resume_state: String="rest"

func abort_encounter() -> void:
	# (A body goes on falling whatever happens to the ronin.)
	if aborted or health.dead: return
	aborted=true
	resume_state="dormant" if state=="dormant" else "rest"
	active=false
	strike.disable()
	set_vulnerable(false)
	clear_owned_dangers()

func resume_encounter() -> void:
	if health.dead: return
	aborted=false
	active=true
	launched=false
	held_up=0.0
	driven=0.0
	velocity=Vector2.ZERO
	change(resume_state)
	set_vulnerable(true)
