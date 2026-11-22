extends CharacterBody2D
## The Old Ronin. This script owns the body: shared movement helpers, timers, Ki, unlocked
## skills and signals. Every action is its own state under StateMachine (scripts/player/states),
## and every velocity a state sets is applied once per frame by move_and_slide() here.
signal died
signal hit_confirmed
signal damaged
signal jumped
signal dashed
signal landed(speed: float)
## Ask Main for a hit-stop: real seconds and the time scale to hold meanwhile.
signal hit_stop(seconds: float,scale: float)
signal ki_changed(value: float,maximum: float)
## A Ki move was pressed without enough Ki; the HUD flashes the bar.
signal ki_short
signal parried(at: Vector2)

@export_group("Run")
@export var move_speed: float=245.0
@export var acceleration: float=2100.0
@export var deceleration: float=2600.0
@export var air_acceleration: float=1550.0
@export var air_deceleration: float=930.0
@export_group("Jump")
@export var gravity: float=1450.0
@export var jump_velocity: float=-565.0
## Upward speed is multiplied by this when jump is released early.
@export var jump_cut: float=0.46
@export var terminal_speed: float=780.0
@export var coyote_time: float=0.10
@export var jump_buffer_time: float=0.10
@export var double_jump_velocity: float=-505.0
@export_group("Dash")
@export var dash_speed: float=760.0
@export var dash_duration: float=0.16
@export var dash_cooldown: float=0.6
@export_group("Wall")
@export var wall_slide_speed: float=95.0
@export var wall_jump_velocity:=Vector2(290,-540)
@export_group("Ki")
@export var max_ki: float=100.0
@export var ki_per_hit: float=8.0
@export var ki_per_parry: float=25.0
@export var heavy_ki_cost: float=25.0
@export var skill_ki_cost: float=30.0

@onready var health: CourierHealth=$Health
@onready var hurtbox: DeliveryHurtbox=$Hurtbox
@onready var fsm: StateMachine=$StateMachine
@onready var katana: Hitbox=$Katana
@onready var visual=$Visual
@onready var effects=$Effects
@onready var camera: Camera2D=$Camera2D

var facing: int=1
var coyote: float=0.0
var jump_buffer: float=0.0
var dash_cooldown_left: float=0.0
var parry_cooldown_left: float=0.0
var invulnerable_left: float=0.0
var air_dashes: int=1
var air_jumps: int=1
var combo_left: float=0.0
var combo_next: int=0
## Whether the current cut has struck anything yet.
var cut_landed: bool=false
var ki: float=0.0
var locked: bool=false
var safe_position: Vector2=Vector2.ZERO
var safe_clock: float=0.0
var airborne: bool=false
## Brief guard after a menu or conversation closes, so the closing press cannot also act.
var action_block: float=0.0
## Grip of the ground underfoot: 1 on earth and stone, much less on ice.
var surface_grip: float=1.0
## Wind push this frame (px/s), read from the room.
var wind: float=0.0
## Seconds left frozen by a frost breath: movement is slowed while it lasts.
var chill_left: float=0.0
@export var chill_slow: float=0.5

## Read-only views kept for older callers.
var dash_left: float:
	get: return maxf(0.0,dash_duration-fsm.current.elapsed) if fsm!=null and fsm.is_in("Dash") else 0.0
var hurt_left: float:
	get: return maxf(0.0,fsm.current.duration-fsm.current.elapsed) if fsm!=null and fsm.is_in("Hurt") else 0.0

## Collision layers and masks as authored in the scene, restored on every respawn.
var _home_layers: Dictionary={}

func _ready() -> void:
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	katana.landed.connect(_on_katana_landed)
	fsm.setup(self)
	fsm.change("Idle")
	safe_position=position
	_home_layers={"body":collision_layer,"body_mask":collision_mask,"hurt":hurtbox.collision_layer,"hurt_mask":hurtbox.collision_mask,"katana_mask":katana.target_mask}

# --- Helpers the states share ------------------------------------------------------------
func input_x() -> float:
	# Sticks act like keys: any tilt past the dead zone is a full, predictable run.
	return signf(Input.get_axis("move_left","move_right"))

func pressed(action: String) -> bool:
	return action_block<=0.0 and not locked and Input.is_action_just_pressed(action)

func chill(seconds: float) -> void:
	if health.dead: return
	if chill_left<=0: Sound.play("freeze",-8)
	chill_left=maxf(chill_left,seconds)

func run(delta: float,speed_scale: float=1.0,turn: bool=true) -> void:
	if chill_left>0: speed_scale*=chill_slow
	var direction: float=input_x()
	var rate: float
	if is_on_floor(): rate=(acceleration if direction!=0 else deceleration)*surface_grip
	else: rate=air_acceleration if direction!=0 else air_deceleration
	velocity.x=move_toward(velocity.x,direction*move_speed*speed_scale,rate*delta)
	if direction!=0 and turn: facing=int(direction)

func fall(delta: float,cap: float=-1.0) -> void:
	velocity.y=minf(terminal_speed if cap<0 else cap,velocity.y+gravity*delta)

func can_ground_jump() -> bool:
	return jump_buffer>0 and (is_on_floor() or coyote>0)

func consume_jump() -> void:
	jump_buffer=0.0
	coyote=0.0

func has_skill(id: String) -> bool:
	return Progress.has_skill(id)

func dash_available() -> bool:
	if health.dead or locked or dash_cooldown_left>0: return false
	if fsm.state_name in ["Dash","Hurt","Dead","HeavyAttack","Parry","Skill"]: return false
	return is_on_floor() or (has_skill("air_dash") and air_dashes>0)

func parry_ready() -> bool:
	return parry_cooldown_left<=0 and not health.dead and not locked

func skill_ready() -> bool:
	return has_skill("spirit_slash") and ki>=skill_ki_cost and not health.dead and not locked

func wall_slide_ready() -> bool:
	if not has_skill("wall_jump") or is_on_floor() or not is_on_wall() or velocity.y<0: return false
	var wall_dir: float=-signf(get_wall_normal().x)
	return input_x()==wall_dir

func add_ki(amount: float) -> void:
	var before: float=ki
	ki=clampf(ki+amount,0.0,max_ki)
	if ki!=before: ki_changed.emit(ki,max_ki)

func spend_ki(amount: float) -> bool:
	if ki<amount: return false
	add_ki(-amount)
	return true

func deny_ki() -> void:
	Sound.play("ki_empty",-14)
	ki_short.emit()

func make_cut_hit(cut: KatanaCut) -> HitData:
	var hit:=HitData.make(cut.damage,Vector2(facing,0),self,true)
	hit.knockback=cut.knockback
	hit.stagger=cut.stagger
	hit.kind="cut"
	hit.freeze=cut.hit_stop
	return hit

# --- Hurtbox hooks ---------------------------------------------------------------------------
func try_parry(hit: HitData) -> bool:
	# Only a hit from in front, inside the parry window, is deflected.
	if not fsm.is_in("Parry") or not fsm.current.parrying(): return false
	if hit.direction.x*facing>0.3: return false
	fsm.current.deflect(hit)
	return true

func is_invulnerable() -> bool:
	return invulnerable_left>0

# --- Frame -----------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	action_block=maxf(0.0,action_block-delta)
	dash_cooldown_left=maxf(0.0,dash_cooldown_left-delta)
	parry_cooldown_left=maxf(0.0,parry_cooldown_left-delta)
	invulnerable_left=maxf(0.0,invulnerable_left-delta)
	combo_left=maxf(0.0,combo_left-delta)
	chill_left=maxf(0.0,chill_left-delta)
	if locked and not health.dead: return
	if is_on_floor():
		coyote=coyote_time
		air_dashes=1
		air_jumps=1
	else:
		coyote=maxf(0.0,coyote-delta)
	jump_buffer=maxf(0.0,jump_buffer-delta)
	if pressed("jump"): jump_buffer=jump_buffer_time
	var room=get_parent()
	surface_grip=room.surface_grip(position) if is_on_floor() and room.has_method("surface_grip") else 1.0
	wind=room.wind_at(position+Vector2(0,-20)) if room.has_method("wind_at") else 0.0
	fsm.physics_update(delta)
	var previous: Vector2=global_position
	var falling: float=velocity.y
	var was_airborne: bool=airborne
	# The pass wind shoves the body through collisions without touching its own speed.
	if wind!=0.0 and not fsm.is_in("Dash") and not health.dead: move_and_collide(Vector2(wind*delta,0))
	move_and_slide()
	# Fast moves leave afterimages: the dash, and the Iaido Strike's release.
	if fsm.is_in("Dash") or effects.ghosting: effects.record_motion(previous,global_position)
	airborne=not is_on_floor()
	# Any touchdown from a real fall raises dust, whatever state the ronin is in.
	if was_airborne and not airborne and falling>150: landed.emit(falling)
	safe_clock+=delta
	if safe_clock>.2 and is_on_floor() and not _on_moving_floor():
		safe_clock=0.0
		if room.has_method("is_safe_floor") and room.is_safe_floor(position): safe_position=position
	if position.y>get_parent().data.get("water_y",get_parent().room_size.y+30): hazard_return()

func _on_moving_floor() -> bool:
	for index in get_slide_collision_count():
		if get_slide_collision(index).get_collider() is AnimatableBody2D: return true
	return false

# --- Events ----------------------------------------------------------------------------------
## True while the ronin recovers from a cut that hit nothing (enemies and guardians punish it).
func whiffing() -> bool:
	if fsm==null or fsm.state_name!="Attack": return false
	var attack=fsm.get_node_or_null("Attack")
	return attack!=null and attack.cut!=null and attack.elapsed>=attack.cut.anticipation+attack.cut.active and not cut_landed

## True while a cut or an Iaido Strike is about to come (quick enemies hop clear).
func winding_up() -> bool:
	if fsm==null: return false
	if fsm.state_name=="Attack":
		var attack=fsm.get_node_or_null("Attack")
		return attack!=null and attack.cut!=null and attack.elapsed<attack.cut.anticipation
	if fsm.state_name=="HeavyAttack":
		var heavy=fsm.get_node_or_null("HeavyAttack")
		return heavy!=null and heavy.phase=="charge"
	return false

func _on_katana_landed(hurtbox_area: Area2D,hit: HitData,result: int) -> void:
	var at: Vector2=hurtbox_area.global_position
	if result in [HitData.Result.HIT,HitData.Result.BLOCKED]: cut_landed=true
	if result==HitData.Result.HIT:
		# Each omamori charm adds a little Ki to every cut that lands.
		add_ki(ki_per_hit+Progress.charms())
		effects.impact(at,facing)
		if hit.freeze>0: hit_stop.emit(hit.freeze,.05)
		Sound.play("katana_hit",-6)
		hit_confirmed.emit()
	elif result==HitData.Result.BLOCKED:
		effects.impact(at,-facing)
		Sound.play("guard_block",-10)

func on_skill_hit(_area: Area2D) -> void:
	hit_stop.emit(.04,.08)
	hit_confirmed.emit()

func _on_damaged(_amount: int,direction: Vector2) -> void:
	if health.dead: return
	fsm.change("Hurt",{"direction":direction})
	damaged.emit()

func _on_died() -> void:
	locked=true
	velocity=Vector2.ZERO
	fsm.change("Dead")
	died.emit()

func cancel_actions(clear_visuals: bool=false) -> void:
	# Interrupts whatever the ronin is doing (conversations, room changes, boss intros), so a
	# frozen ronin stands or falls instead of running or swinging in place.
	if is_instance_valid(katana): katana.deactivate()
	if fsm!=null and not health.dead and fsm.state_name!="Hurt":
		var wanted: String="Idle" if is_on_floor() else "Fall"
		if fsm.state_name!=wanted: fsm.change(wanted)
	if is_instance_valid(effects):
		if clear_visuals: effects.clear_effects()
		else: effects.end_dash()

func reset_motion() -> void:
	# Fresh movement resources on arrival in a room; Ki and health are kept.
	katana.deactivate()
	velocity=Vector2.ZERO
	dash_cooldown_left=0.0
	parry_cooldown_left=0.0
	air_dashes=1
	air_jumps=1
	combo_left=0.0
	airborne=false
	if not health.dead: fsm.change("Idle")

func hazard_return() -> void:
	if locked or health.dead: return
	cancel_actions(true)
	health.damage(1,Vector2.ZERO)
	if not health.dead:
		position=safe_position
		velocity=Vector2.ZERO
		health.immune_left=maxf(health.immune_left,1.2)
		camera.reset_smoothing()

## The one place that brings the ronin back to a fresh, working state. Called on every respawn
## (shrine retry, boss-rush retry, a new session): full health, empty Ki, the state machine back
## to Idle, every timer and flag cleared, body, hurtbox and katana on their authored layers, the
## "player" group, normal time and no velocity. Given a point, he is also placed there.
func reset_player_state(at: Variant=null) -> void:
	if at is Vector2:
		var room=get_parent()
		position=room.safe_spawn(at) if room!=null and room.has_method("safe_spawn") else at
	safe_position=position
	health.restore()
	ki=0.0
	locked=false
	action_block=0.0
	jump_buffer=0.0
	coyote=0.0
	invulnerable_left=0.0
	chill_left=0.0
	dash_cooldown_left=0.0
	parry_cooldown_left=0.0
	combo_left=0.0
	combo_next=0
	air_dashes=1
	air_jumps=1
	airborne=false
	wind=0.0
	surface_grip=1.0
	velocity=Vector2.ZERO
	if not _home_layers.is_empty():
		collision_layer=_home_layers.body
		collision_mask=_home_layers.body_mask
		hurtbox.collision_layer=_home_layers.hurt
		hurtbox.collision_mask=_home_layers.hurt_mask
		katana.target_mask=_home_layers.katana_mask
	hurtbox.set_deferred("monitorable",true)
	katana.deactivate()
	if not is_in_group("player"): add_to_group("player")
	Engine.time_scale=1.0
	fsm.change("Idle")
	effects.clear_effects()
	visual.reset_motion()
	ki_changed.emit(ki,max_ki)
	if is_inside_tree(): camera.reset_smoothing()

## Older name, kept for callers and tests.
func reset_at(at: Vector2) -> void:
	reset_player_state(at)
