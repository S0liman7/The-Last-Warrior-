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
var target:=Vector2.ZERO
var floor_y: float=640
var aborted: bool=false
var pips: Node2D
func effects():
	# The room's decorative effect layer; absent in bare fixtures.
	var room=get_parent()
	return room.get("fx") if is_instance_valid(room) else null
func _ready() -> void:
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
	velocity.y=minf(700,velocity.y+1450*delta)
	var ray:=PhysicsRayQueryParameters2D.create(global_position+Vector2(signf(speed)*32,-6),global_position+Vector2(signf(speed)*32,25),1)
	var hit:=get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or is_on_wall(): velocity.x=0
	else: velocity.x=speed
func step(_delta: float,_seen: bool) -> void: pass

# --- Tactics shared by the enemies ----------------------------------------------------------------
## States in which an enemy is winding up or striking.
const STRIKE_STATES: Array[String]=["windup","attack","thrust_windup","thrust","slam_windup","slam","combo_pause"]
## A crowd presses without piling in: at most this many nearby enemies strike at once; the others
## wait their turn a little way off.
const MAX_STRIKERS: int=2

func may_strike() -> bool:
	var strikers: int=0
	for other in get_tree().get_nodes_in_group("enemies"):
		if other==self or not is_instance_valid(other) or other.get("health")==null or other.health.dead: continue
		if other.state in STRIKE_STATES and other.position.distance_to(position)<420.0: strikers+=1
	return strikers<MAX_STRIKERS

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
	block_flash=maxf(0,block_flash-delta)
	if frozen_left>0:
		frozen_left-=delta
		if frozen_left<=0 or health.dead: _thaw()
	if health.dead:
		if clock>.6: queue_free()
		return
	if not is_instance_valid(player): return
	if player.health.dead: abort_encounter(); return
	if state=="hurt":
		hurt_left=maxf(0,hurt_left-delta)
		velocity.x=move_toward(velocity.x,0,900*delta)
		if not flying(): velocity.y=minf(700,velocity.y+1450*delta)
		if hurt_left<=0: change("recover")
	elif state=="stunned":
		# Reeling from a parry or a broken guard: harmless and open to every cut.
		stun_left=maxf(0,stun_left-delta)
		velocity.x=move_toward(velocity.x,0,700*delta)
		if flying(): velocity.y=move_toward(velocity.y,0,700*delta)
		else: velocity.y=minf(700,velocity.y+1450*delta)
		if stun_left<=0: change("recover")
	else: step(delta,sees_player())
	move_and_slide()
	if position.y>get_parent().room_size.y+70: health.damage(health.maximum)
func stun(seconds: float,push: float=0.0) -> void:
	if health.dead or not active: return
	clear_owned_dangers()
	change("stunned")
	stun_left=seconds
	set_vulnerable(true)
	velocity.x=push
	hurt_started()

func on_parried(by: Node) -> void:
	# The ronin deflected this enemy's attack: it staggers back, open to a counter.
	var side: float=signf(position.x-by.position.x) if is_instance_valid(by) else float(-facing)
	stun(parry_stun,side*140.0)
	Sound.play("parry_stun",-12)
	var fx=effects()
	if fx!=null: fx.ring(position+profile.body_center,Color("fff1c2"),40,.4)

func on_hit(hit: HitData) -> void:
	# Heavier cuts push further; an Iaido Strike also breaks the guard and staggers.
	if health.dead: return
	if hit.knockback>0: velocity.x=hit.direction.x*maxf(100.0,hit.knockback*.7)
	if hit.guard_break: stun(maxf(guard_break_stun,hit.chill),hit.direction.x*maxf(120.0,hit.knockback*.6))
	# Thrown into the air, or held up there by an air cut, it cannot act until it is about to land.
	var lift: float=hit.launch
	if lift<=0 and not is_on_floor(): lift=hit.hold_up
	if lift>0 and not flying():
		velocity.y=-lift
		if state=="hurt": hurt_left=maxf(hurt_left,lift/1450.0*2.0)
	if hit.chill>0:
		frozen_left=hit.chill
		Sound.play("freeze",-10,1.2)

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
	set_vulnerable(true)
	change("hurt")
	hurt_left=.18
	velocity=Vector2(direction.x*100,0 if flying() else -30)
	hurt_started()
	Sound.play("impact",-16)
	pips.flash()
	var fx=effects()
	if fx!=null: fx.burst(position+profile.body_center,profile.accent.lightened(.35),6,165)
func clear_owned_dangers() -> void:
	for danger in get_tree().get_nodes_in_group("enemy_dangers"):
		if danger.emitter!=null and danger.emitter.get_ref()==self: danger.cancel()
func _die() -> void:
	active=false
	change("dead")
	velocity=Vector2.ZERO
	set_vulnerable(false)
	collision_layer=0
	collision_mask=0
	clear_owned_dangers()
	Sound.play("enemy_down",-12)
	var fx=effects()
	if fx!=null:
		# A stopped helper lets go of the post it was holding.
		fx.burst(position+profile.body_center,profile.accent.lightened(.3),12,170)
		fx.ring(position+profile.body_center,profile.accent,44)
		fx.paper(position+profile.body_center,3)
## The state an enemy returns to when an encounter resumes (a stone lion stays a statue).
var resume_state: String="rest"

func abort_encounter() -> void:
	if aborted: return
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
	velocity=Vector2.ZERO
	change(resume_state)
	set_vulnerable(true)
