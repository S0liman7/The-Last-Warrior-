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
## His feet scrape the ground: a skidding turn, a hard stop, the end of a dash. Main raises dust.
signal scuffed(direction: float,strength: float)
## Ask Main for a hit-stop: real seconds and the time scale to hold meanwhile.
signal hit_stop(seconds: float,scale: float)
signal ki_changed(value: float,maximum: float)
## A Ki move was pressed without enough Ki; the HUD flashes the bar.
signal ki_short
signal parried(at: Vector2)
## The Earth Breaker struck the ground here; and a breath gave back a health seal.
signal slammed(at: Vector2)
signal healed(at: Vector2)

@export_group("Run")
@export var move_speed: float=245.0
## The push-off: he answers the first step at once...
@export var acceleration: float=2600.0
## ...and the last part of his speed eases in, the way a real body gathers speed.
@export var top_acceleration: float=1450.0
## Share of full speed reached at the push-off rate.
@export_range(0.0,1.0) var push_off: float=0.6
@export var deceleration: float=2300.0
## Braking while he still slides the old way in a turn.
@export var turn_acceleration: float=3200.0
@export var air_acceleration: float=1550.0
@export var air_deceleration: float=930.0
@export_group("Jump")
## Pull while he rises. He falls faster than he climbs (fall_gravity): that is what gives him weight.
@export var gravity: float=1800.0
@export var fall_gravity: float=2100.0
## Near the top of a jump (slower than peak_speed) gravity is multiplied by this, for a moment to
## choose where to land. An idea from Celeste.
@export var peak_gravity: float=0.5
@export var peak_speed: float=90.0
@export var jump_velocity: float=-630.0
## Upward speed is multiplied by this when jump is released early.
@export var jump_cut: float=0.40
@export var terminal_speed: float=780.0
@export var coyote_time: float=0.10
@export var jump_buffer_time: float=0.12
@export var double_jump_velocity: float=-563.0
## A fall of at least this many pixels ends in a deep landing (or a roll, on the move).
@export var long_fall: float=170.0
@export_group("Dash")
@export var dash_speed: float=760.0
@export var dash_duration: float=0.16
@export var dash_cooldown: float=0.6
## The world holds its breath for this long (real seconds) as a dash begins; 0 turns it off.
@export var dash_freeze: float=0.034
## On the ground a dash ends at this many times his running speed and eases down to it.
@export var dash_carry: float=1.3
## Celeste's eight-way dash, to try out: aim with the stick, the arrows or WASD. Off by default,
## because dashing upward lets him skip parts of the levels.
@export var dash_eight_ways: bool=false
@export_group("Wall")
@export var wall_slide_speed: float=95.0
@export var wall_jump_velocity:=Vector2(290,-602)
## Seconds after letting go of a wall in which a jump still kicks off it.
@export var wall_coyote_time: float=0.10
@export_group("Forgiveness")
## Seconds a dash, cut, parry, skill or heavy press made too early is remembered (mid-swing,
## mid-freeze, or just before the dash is ready), so a good press is never lost.
@export var action_buffer_time: float=0.10
## Seconds after a cut or a skill button in which up or down still counts. Fingers never press two
## keys in the same instant.
@export var aim_grace: float=0.05
## A head that clips the corner of a platform slides around it, up to this many pixels.
@export var corner_nudge: int=8
## A jump or dash that only just misses a ledge steps up onto it, up to this many pixels.
@export var ledge_help: int=8
@export_group("Blade")
## Freeze (real seconds) when a cut finishes an opponent; ordinary cuts carry their own hit_stop.
@export var finishing_stop: float=0.10
@export_group("Ki")
@export var max_ki: float=100.0
@export var ki_per_hit: float=8.0
@export var ki_per_parry: float=25.0
@export var heavy_ki_cost: float=25.0
@export var skill_ki_cost: float=30.0
@export var kunai_ki_cost: float=8.0
@export var heal_ki_cost: float=60.0
@export var slam_ki_cost: float=25.0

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
## True from a jump until he lands or is struck.
var leaping: bool=false
## Presses remembered for a moment: action name to seconds left (see wants()).
var action_buffer: Dictionary={}
## Where he aimed with each press: up (-1), down (1) or straight ahead (0); and the seconds left in
## which a direction can still join it.
var action_aim: Dictionary={}
var aim_open: Dictionary={}
## The wall he has just let go of (-1 left, 1 right) and the seconds left to kick off it.
var wall_side: float=0.0
var wall_coyote: float=0.0
## Highest point since he left the ground, and how far the last fall was (px).
var peak_y: float=0.0
var fall_height: float=0.0
var dash_cooldown_left: float=0.0
var parry_cooldown_left: float=0.0
var invulnerable_left: float=0.0
var air_dashes: int=1
var air_jumps: int=1
var air_rises: int=1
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

## Whether he aims a technique up (-1), down (1) or straight ahead (0).
func aim_y() -> int:
	return Controls.aim_y()

## The aim that belongs to the last press of a button, even if he has let go of the direction since.
func aim_of(action: String) -> int:
	return int(action_aim.get(action,0))

func pressed(action: String) -> bool:
	# A key held together with the Windows key belongs to Windows: Shift is the dash, and
	# Win+Shift+S (a screenshot) must not throw him forward.
	return action_block<=0.0 and not locked and Input.is_action_just_pressed(action) and not Input.is_key_pressed(KEY_META)

func chill(seconds: float) -> void:
	if health.dead: return
	if chill_left<=0: Sound.play("freeze",-8)
	chill_left=maxf(chill_left,seconds)

## An early press still counts for a moment: true while one is waiting.
func wants(action: String) -> bool:
	return action_block<=0.0 and not locked and float(action_buffer.get(action,0.0))>0.0

## Uses up a remembered press.
func take(action: String) -> void:
	action_buffer.erase(action)

## True while up or down can still join a press.
func aim_undecided(action: String) -> bool:
	return aim_open.has(action) and aim_of(action)==0

func wants_dash(cancelling: bool=false) -> bool:
	return wants("dash") and dash_available(cancelling)

func run(delta: float,speed_scale: float=1.0,turn: bool=true) -> void:
	if chill_left>0: speed_scale*=chill_slow
	var direction: float=input_x()
	var top: float=move_speed*speed_scale
	var rate: float
	if is_on_floor():
		if direction==0: rate=deceleration
		elif velocity.x*direction<0: rate=turn_acceleration
		elif absf(velocity.x)<top*push_off: rate=acceleration
		else: rate=top_acceleration
		rate*=surface_grip
	else: rate=air_acceleration if direction!=0 else air_deceleration
	velocity.x=move_toward(velocity.x,direction*top,rate*delta)
	if direction!=0 and turn: facing=int(direction)

func fall(delta: float,cap: float=-1.0) -> void:
	velocity.y=minf(terminal_speed if cap<0 else cap,velocity.y+pull()*delta)

## Gravity right now: lighter at the top of a jump, heavier on the way down. Stepping off a ledge
## is not a jump: there he simply drops.
func pull() -> float:
	if leaping and absf(velocity.y)<peak_speed and not is_on_floor(): return gravity*peak_gravity
	return fall_gravity if velocity.y>0 else gravity

func can_ground_jump() -> bool:
	return jump_buffer>0 and (is_on_floor() or coyote>0)

func consume_jump() -> void:
	jump_buffer=0.0
	coyote=0.0
	leaping=true

func has_skill(id: String) -> bool:
	return Progress.has_skill(id)

## The second jump, the air dash and the Rising Cut are ready again: he landed, touched a wall, or
## struck something with a Falling Cut.
func refresh_air_moves() -> void:
	air_dashes=1
	air_jumps=1
	air_rises=1

## What every Ki move costs, for the HUD and the Skills page.
func ki_costs() -> Dictionary:
	return {"iaido":heavy_ki_cost,"spirit_slash":skill_ki_cost,"kunai":kunai_ki_cost,"healing_breath":heal_ki_cost,"earth_breaker":slam_ki_cost}

## `cancelling` is for the moves that may break into a dash themselves (the Iaido charge and the
## riposte after a parry).
func dash_available(cancelling: bool=false) -> bool:
	if health.dead or locked or dash_cooldown_left>0: return false
	if fsm.state_name in ["Dash","Hurt","Dead"]: return false
	if not cancelling and fsm.state_name in ["HeavyAttack","Parry","Skill","GroundSlam"]: return false
	return is_on_floor() or (has_skill("air_dash") and air_dashes>0)

## False from the moment a dash is spent until it is ready again (the scarf's colour shows it).
func dash_ready() -> bool:
	return dash_cooldown_left<=0 and (is_on_floor() or not has_skill("air_dash") or air_dashes>0)

## Which way a dash goes: the way he faces, or where the stick points with dash_eight_ways on.
func dash_direction() -> Vector2:
	if not dash_eight_ways: return Vector2(facing,0)
	var up: float=maxf(Input.get_action_strength("ui_up"),float(Input.is_physical_key_pressed(KEY_W)))
	var down: float=maxf(Input.get_action_strength("ui_down"),float(Input.is_physical_key_pressed(KEY_S)))
	var aim:=Vector2(input_x(),signf(down-up) if absf(down-up)>.4 else 0.0)
	return aim.normalized() if aim!=Vector2.ZERO else Vector2(facing,0)

func parry_ready() -> bool:
	return parry_cooldown_left<=0 and not health.dead and not locked

func wall_slide_ready() -> bool:
	if not has_skill("wall_jump") or is_on_floor() or not is_on_wall() or velocity.y<0: return false
	var wall_dir: float=-signf(get_wall_normal().x)
	return input_x()==wall_dir and not _sealed_wall()

## The gates of a duel and the borders of a room give no hold (the "sealed" group, see Room).
func _sealed_wall() -> bool:
	for index in get_slide_collision_count():
		var hit:=get_slide_collision(index)
		if absf(hit.get_normal().x)>.7 and hit.get_collider() is Node and hit.get_collider().is_in_group("sealed"): return true
	return false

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
	hit.launch=cut.launch
	hit.hold_up=cut.hold_up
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
		refresh_air_moves()
		leaping=false
		peak_y=position.y
	else:
		coyote=maxf(0.0,coyote-delta)
		peak_y=minf(peak_y,position.y)
	wall_coyote=maxf(0.0,wall_coyote-delta)
	jump_buffer=maxf(0.0,jump_buffer-delta)
	if pressed("jump"): jump_buffer=jump_buffer_time
	for action: String in action_buffer.keys():
		action_buffer[action]-=delta
		if action_buffer[action]<=0: action_buffer.erase(action)
	for action: String in aim_open.keys():
		if action_aim[action]==0: action_aim[action]=aim_y()
		aim_open[action]-=delta
		if aim_open[action]<=0: aim_open.erase(action)
	for action: String in ["dash","attack","parry","skill","heavy"]:
		if pressed(action):
			action_buffer[action]=action_buffer_time
			action_aim[action]=aim_y()
			aim_open[action]=aim_grace
	var room=get_parent()
	surface_grip=room.surface_grip(position) if is_on_floor() and room.has_method("surface_grip") else 1.0
	wind=room.wind_at(position+Vector2(0,-20)) if room.has_method("wind_at") else 0.0
	fsm.physics_update(delta)
	var previous: Vector2=global_position
	var falling: float=velocity.y
	var was_airborne: bool=airborne
	# The pass wind shoves the body through collisions without touching its own speed.
	if wind!=0.0 and not fsm.is_in("Dash") and not health.dead: move_and_collide(Vector2(wind*delta,0))
	if not is_on_floor() or fsm.is_in("Dash"): _forgive_corners(delta)
	move_and_slide()
	# Fast moves leave afterimages: the dash, and the Iaido Strike's release.
	if fsm.is_in("Dash") or effects.ghosting: effects.record_motion(previous,global_position)
	airborne=not is_on_floor()
	# Any touchdown from a real fall raises dust, whatever state the ronin is in.
	if was_airborne and not airborne:
		fall_height=position.y-peak_y
		if falling>150: landed.emit(falling)
	safe_clock+=delta
	if safe_clock>.2 and is_on_floor() and not _on_moving_floor():
		safe_clock=0.0
		if room.has_method("is_safe_floor") and room.is_safe_floor(position): safe_position=position
	if position.y>get_parent().data.get("water_y",get_parent().room_size.y+30): hazard_return()

## The road is kind to near misses (ideas from Celeste). Rising into the corner of a platform, he
## slides around it instead of banging his head; a jump or a dash that clips the top of a ledge
## steps up onto it instead of stopping dead.
func _forgive_corners(delta: float) -> void:
	if velocity.y<0 and corner_nudge>0:
		var up:=Vector2(0,velocity.y*delta)
		if test_move(global_transform,up):
			# Only toward where he is going (either way when he rises straight up).
			var sides: Array=[signf(velocity.x)] if absf(velocity.x)>20 else [float(facing),-float(facing)]
			for step in range(1,corner_nudge+1):
				for side: float in sides:
					var aside:=Vector2(side*step,0)
					if test_move(global_transform,aside) or test_move(global_transform.translated(aside),up): continue
					global_position+=aside
					return
	if absf(velocity.x)>20 and velocity.y>-60 and ledge_help>0:
		var ahead:=Vector2(velocity.x*delta+signf(velocity.x),0)
		if not test_move(global_transform,ahead): return
		# Blocked even at full height: a real wall, not a ledge.
		if test_move(global_transform.translated(Vector2(0,-ledge_help)),ahead): return
		for step in range(1,ledge_help+1):
			var lift:=Vector2(0,-step)
			if test_move(global_transform,lift): return
			if test_move(global_transform.translated(lift),ahead): continue
			global_position+=lift
			velocity.y=minf(velocity.y,0.0)
			return

## True when the last touchdown ended a long fall.
func fell_far() -> bool:
	return fall_height>=long_fall

func _on_moving_floor() -> bool:
	for index in get_slide_collision_count():
		if get_slide_collision(index).get_collider() is AnimatableBody2D: return true
	return false

# --- Events ----------------------------------------------------------------------------------
## True while the ronin recovers from a cut that hit nothing (enemies and guardians punish it).
func whiffing() -> bool:
	if fsm==null: return false
	if fsm.state_name=="FallingCut": return fsm.current.phase=="land" and not cut_landed
	if fsm.state_name!="Attack": return false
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
		# The blow that finishes an opponent holds a moment longer.
		var target=hurtbox_area.get_parent()
		var finishing: bool=target!=null and target.get("health")!=null and target.health.dead
		if hit.freeze>0: hit_stop.emit(maxf(hit.freeze,finishing_stop) if finishing else hit.freeze,.05)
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
	refresh_air_moves()
	combo_left=0.0
	airborne=false
	leaping=false
	action_buffer.clear()
	wall_coyote=0.0
	peak_y=position.y
	fall_height=0.0
	if not health.dead: fsm.change("Idle")
	visual.settle()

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
	action_buffer.clear()
	jump_buffer=0.0
	wall_coyote=0.0
	peak_y=position.y
	fall_height=0.0
	coyote=0.0
	invulnerable_left=0.0
	chill_left=0.0
	dash_cooldown_left=0.0
	parry_cooldown_left=0.0
	combo_left=0.0
	combo_next=0
	refresh_air_moves()
	airborne=false
	leaping=false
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
