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
## A dash begins: Main lets the whole world hold its breath for so many real seconds. (A hit stops only the two
## fighters: see freeze().)
signal world_held(seconds: float)
signal ki_changed(value: float,maximum: float)
## A Ki move was pressed without enough Ki; the HUD flashes the bar.
signal ki_short
signal parried(at: Vector2)
## His blade rang on a raised guard or on a wall.
signal rang(at: Vector2)
## His cut and an enemy's blade met in the air.
signal clashed(at: Vector2)
## The launcher has struck, or the slam has come down: the camera shakes this much (KatanaCut.shake).
signal jolted(strength: float)
## The Earth Breaker struck the ground here; and a breath gave back a health seal.
signal slammed(at: Vector2)
signal healed(at: Vector2)
## A Healing Breath was asked for, but none is left until the next shrine.
signal breath_short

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
## Seconds a press of an attack, parry, skill, art or heavy button made too early is remembered, so that
## the next move always comes out. While a move cannot be broken off the seconds do not run (PressMemory).
@export var action_buffer_time: float=0.15
## The same for a dash pressed just before it is ready.
@export var dash_buffer_time: float=0.10
## Seconds after a cut or a skill button in which up or down still counts. Fingers never press two
## keys in the same instant.
@export var aim_grace: float=0.05
## A head that clips the corner of a platform slides around it, up to this many pixels.
@export var corner_nudge: int=8
## A jump or dash that only just misses a ledge steps up onto it, up to this many pixels.
@export var ledge_help: int=8
@export_group("Blade")
## Seconds after a cut of the ground combo in which another press still goes on with it.
@export var combo_window: float=0.4
## He and his foe stand still for this long (s) when a cut finishes it; other cuts have their own freeze_time.
@export var finishing_stop: float=0.10
## The Spirit bar. (In the code it still has its first name: Ki.)
@export_group("Spirit (Ki)")
@export var max_ki: float=100.0
@export var ki_per_hit: float=8.0
@export var ki_per_parry: float=25.0
## (The Wind Blade, the Dash Slash and the Whirlwind have their prices in data/katana: SkillCut.cost.)
@export var heavy_ki_cost: float=25.0
@export var kunai_ki_cost: float=8.0
@export var heal_ki_cost: float=60.0
@export var slam_ki_cost: float=25.0

@export_group("Omamori")
## The cords he sets out with, and how many more each guardian he beats gives him. An omamori takes
## one or more of them (its cost, in data/omamori).
@export var first_cords: int=3
@export var cords_per_guardian: int=1
## Everything the omamori he wears do, added up. He changes them at a shrine (ui/omamori_page.gd).
var omamori: Omamori:
	get: return Progress.omamori

@onready var health: CourierHealth=$Health
@onready var hurtbox: DeliveryHurtbox=$Hurtbox
@onready var fsm: StateMachine=$StateMachine
@onready var katana: Hitbox=$Katana
@onready var visual=$Visual
@onready var effects=$Effects
## How blows feel: recoil, crossed blades and wounds, with all their numbers.
@onready var feel=$CombatFeel
@onready var hit_freeze: HitFreeze=$HitFreeze
@onready var camera: Camera2D=$Camera2D

var facing: int=1
var coyote: float=0.0
var jump_buffer: float=0.0
## True from a jump until he lands or is struck.
var leaping: bool=false
## What he pressed a moment too early, and where he aimed with it (see wants() and take()).
var presses:=PressMemory.new()
## The frame in which he last listened to the buttons (listen()).
var _heard: int=-1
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
## Seconds left in which the ground combo goes on, and the state of the cut that comes next.
var combo_left: float=0.0
var combo_next: String="Cut1"
## Whether the current cut has struck anything yet.
var cut_landed: bool=false
## The air combo: one each time he leaves the ground. How many of its cuts he has made since.
const AIR_COMBO: Array[String]=["AirCut1","AirCut2","AirCut3"]
var air_cuts_made: int=0
## A skill used in the air has given him one more air combo. It does so once; then he has to land.
var spare_combo: bool=false
## Seconds left in which a cut that landed in the air keeps him from falling.
var hang_left: float=0.0
var ki: float=0.0
## Healing Breaths left until he rests at a shrine again (Progress.max_breaths() fills them).
var breaths: int=3
var breath_limit: int=3
## Health seals the last blow cost him.
var last_blow: int=0
var locked: bool=false
var safe_position: Vector2=Vector2.ZERO
var safe_clock: float=0.0
var airborne: bool=false
## Seconds left in which he is still slipping through a ledge.
var slipping: float=0.0
## Brief guard after a menu or conversation closes, so the closing press cannot also act.
var action_block: float=0.0
## Grip of the ground underfoot: 1 on earth and stone, much less on ice.
var surface_grip: float=1.0
## Wind push this frame (px/s), read from the room.
var wind: float=0.0
## Rising air this frame (px/s), read from the room; it lifts him under the open umbrella.
var updraft: float=0.0
## Seconds left frozen by a frost breath: movement is slowed while it lasts.
var chill_left: float=0.0
@export var chill_slow: float=0.5
## Seconds left with rice dough on his feet: as slow as in the cold, but without the frost.
var sticky_left: float=0.0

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
	katana.crossed.connect(feel.cross)
	fsm.setup(self)
	fsm.changed.connect(_on_state_changed)
	fsm.change("Idle")
	refill_breaths()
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
	return presses.aim_of(action)

func pressed(action: String) -> bool:
	return action_block<=0.0 and not locked and Input.is_action_just_pressed(action) and not Controls.with_windows()

func chill(seconds: float) -> void:
	if health.dead: return
	if chill_left<=0: Sound.play("freeze",-8)
	chill_left=maxf(chill_left,seconds)

func stick(seconds: float) -> void:
	if health.dead: return
	if sticky_left<=0: Sound.play("grab",-12,1.5)
	sticky_left=maxf(sticky_left,seconds)

## True while the cold or the dough holds his feet back.
func slowed() -> bool: return chill_left>0 or sticky_left>0

## False in a conversation, and for a moment after a menu has closed.
func listens() -> bool:
	return action_block<=0.0 and not locked

## An early press still counts for a moment: true while one is waiting.
func wants(action: String) -> bool:
	return listens() and presses.first(action)!=null

## Uses up a remembered press, and forgets what he pressed before it.
func take(action: String) -> void:
	var press: PressMemory.Press=presses.first(action)
	if press!=null: presses.answer(press)

func wants_dash(cancelling: bool=false) -> bool:
	return wants("dash") and dash_available(cancelling)

func run(delta: float,speed_scale: float=1.0,turn: bool=true) -> void:
	if slowed(): speed_scale*=chill_slow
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
	if hang_left>0.0 and velocity.y>=0.0:
		velocity.y=0.0
		return
	velocity.y=minf(terminal_speed if cap<0 else cap,velocity.y+pull()*delta)

## Gravity right now: lighter at the top of a jump, heavier on the way down. Stepping off a ledge
## is not a jump: there he simply drops.
func pull() -> float:
	if leaping and absf(velocity.y)<peak_speed and not is_on_floor(): return gravity*peak_gravity
	return fall_gravity if velocity.y>0 else gravity

func can_ground_jump() -> bool:
	return jump_buffer>0 and (is_on_floor() or coyote>0)

func can_second_jump() -> bool:
	return not is_on_floor() and air_jumps>0 and has_skill("double_jump")

func consume_jump() -> void:
	jump_buffer=0.0
	coyote=0.0
	leaping=true
	presses.jumped()

func has_skill(id: String) -> bool:
	return Progress.has_skill(id)

## The second jump, the air dash and the Rising Cut are ready again: he landed, touched a wall, or
## was thrown up by a spring, by thorns or by a lantern.
func refresh_air_moves() -> void:
	air_dashes=1
	air_jumps=1
	air_rises=1

## The cut of the air combo that comes next; empty when all of them are made. Only the ground gives them back,
## and once the first skill he uses up there.
func next_air_cut() -> String:
	return AIR_COMBO[air_cuts_made%AIR_COMBO.size()] if air_cuts_left()>0 else ""

func air_cuts_left() -> int:
	return AIR_COMBO.size()*(2 if spare_combo else 1)-air_cuts_made

## A skill was used: in the air that is worth one more air combo.
func renew_air_combo() -> void:
	if not is_on_floor(): spare_combo=true

func _land_the_combo() -> void:
	air_cuts_made=0
	spare_combo=false

## What every Ki move costs him now: the numbers above, or less with the right omamori.
func ki_costs() -> Dictionary:
	var costs: Dictionary={"iaido":heavy_ki_cost,"kunai":kunai_ki_cost,"healing_breath":heal_ki_cost,"earth_breaker":slam_ki_cost}
	# The skills have theirs in data/katana, the secret arts in Player > StateMachine > Art (in the Inspector).
	for state: String in ["WindBlade","DashSlash","Whirlwind"]: costs[PlayerState.KI_NAMES[state]]=get_node("StateMachine/"+state).cut.cost
	costs.merge(get_node("StateMachine/Art").costs)
	for move: String in costs: costs[move]=ceilf(costs[move]*omamori.ki_price)
	return costs

func pay(move: String) -> bool:
	return spend_ki(ki_costs()[move])

## How many cords he has for his omamori.
func cords() -> int:
	return first_cords+cords_per_guardian*Progress.guardians_beaten()

## The damage of one of his blows now: the Last Ember burns while only one seal is left.
func power(damage: float) -> float:
	return damage*omamori.last_seal if burning() else damage

func burning() -> bool:
	return omamori.last_seal>1 and health.current==1

## A dash can break off the recovery of every move. `cancelling` is for the moves that let him go sooner
## (the Iaido charge, a Falling Cut, the riposte after a parry).
func dash_available(cancelling: bool=false) -> bool:
	if health.dead or locked or dash_cooldown_left>0: return false
	if fsm.state_name in ["Dash","Hurt","Dead"]: return false
	if not cancelling and not fsm.current.part() in ["","recovery"]: return false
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

## A shrine, or a guardian's fall, gives him all his breaths back.
func refill_breaths() -> void:
	breath_limit=Progress.max_breaths()
	breaths=breath_limit

func deny_breath() -> void:
	Sound.play("ki_empty",-14)
	breath_short.emit()

func make_cut_hit(cut: KatanaCut) -> HitData:
	var hit:=HitData.make(power(cut.damage),Vector2(facing,0),self,true)
	hit.knockback=cut.knockback
	hit.fling=cut.fling
	hit.stagger=cut.stagger
	hit.launch=cut.launch
	hit.hang=cut.hang_time
	hit.drive=cut.drive
	hit.recoil=cut.recoil
	hit.kind="cut"
	hit.cut=cut
	hit.freeze=cut.freeze_time
	hit.mark_angle=cut.mark_angle
	hit.mark_length=cut.mark_length
	return hit

## How fast the ground really passes under him: his own speed, or the push that has taken its place.
func ground_speed() -> float:
	return (feel.recoil_speed if feel.recoil_left>0.0 else velocity.x)+wind

# --- Hurtbox hooks ---------------------------------------------------------------------------
func try_clash(hit: HitData) -> bool:
	return feel.meets(hit)

## The Iron Kettle: for a moment he is iron, and the blow rings off him.
func rings_off(hit: HitData) -> bool:
	return fsm.is_in("Art") and fsm.current.rings_off(hit)

func try_parry(hit: HitData) -> bool:
	# Only a hit from in front, inside the parry window, is deflected.
	if not fsm.is_in("Parry") or not fsm.current.parrying(): return false
	if hit.direction.x*facing>0.3: return false
	fsm.current.deflect(hit)
	return true

func is_invulnerable() -> bool:
	return invulnerable_left>0

func on_hit(hit: HitData) -> void:
	# Whoever struck him with his own blade stands still with him.
	freeze(feel.hurt_stop,[self,hit.source])
	feel.prick(hit)

# --- The stop on a hit ------------------------------------------------------------------------
## The moves that send something on its way (a blade, a wave, a shock through the ground, a secret art).
const SENDING: Array[String]=["Throw","WindBlade","FallingCut","GroundSlam","Art"]

## These stand still for so many seconds, and nobody else does (HitFreeze). It can be turned off in the settings.
## Among them may be somebody whom nothing can stop: a wall, a bell, or nobody at all.
func freeze(seconds: float,who: Array) -> void:
	if not Progress.settings.freeze: return
	for fighter: Variant in who:
		var stop:=HitFreeze.of(fighter)
		if stop!=null: stop.hold(seconds)

## Something that has left his hand has struck this foe. He stands still with it only while he is still in such a
## move: nothing that lands far away may stop him on the run.
func _freeze_far_off(foe: Node,seconds: float) -> void:
	var stop:=HitFreeze.of(foe)
	if stop!=null and Progress.settings.freeze: stop.hold(seconds,true)
	if fsm.state_name in SENDING and not hit_freeze.holding: freeze(seconds,[self])

# --- Frame -----------------------------------------------------------------------------------
## What he presses is remembered until a move can answer it. Once in every frame, also while a hit holds him still
## (then HitFreeze calls it, and no time passes): so no press is lost. True if he wants to slip through a ledge.
func listen(delta: float) -> bool:
	if _heard==Engine.get_physics_frames() or (locked and not health.dead): return false
	_heard=Engine.get_physics_frames()
	if not fsm.current.keeps("jump"): jump_buffer=maxf(0.0,jump_buffer-delta)
	var dropping: bool=pressed("jump") and _on_a_ledge()
	if pressed("jump") and not dropping:
		jump_buffer=jump_buffer_time
		presses.jump_pressed()
	presses.grow_older(delta,aim_y(),fsm.current)
	# (Two buttons in the same frame: the one that stands first here comes first.)
	for action: String in ["dash","parry","skill","dash_slash","whirlwind","art","heavy","attack"]:
		if pressed(action): presses.add(action,aim_y(),dash_buffer_time if action=="dash" else action_buffer_time,aim_grace)
	return dropping

func _physics_process(delta: float) -> void:
	action_block=maxf(0.0,action_block-delta)
	dash_cooldown_left=maxf(0.0,dash_cooldown_left-delta)
	parry_cooldown_left=maxf(0.0,parry_cooldown_left-delta)
	invulnerable_left=maxf(0.0,invulnerable_left-delta)
	hang_left=maxf(0.0,hang_left-delta)
	combo_left=maxf(0.0,combo_left-delta)
	chill_left=maxf(0.0,chill_left-delta)
	sticky_left=maxf(0.0,sticky_left-delta)
	katana.reach=omamori.reach
	if locked and not health.dead: return
	if is_on_floor():
		coyote=coyote_time
		refresh_air_moves()
		_land_the_combo()
		leaping=false
		peak_y=position.y
	else:
		coyote=maxf(0.0,coyote-delta)
		peak_y=minf(peak_y,position.y)
	wall_coyote=maxf(0.0,wall_coyote-delta)
	var dropping: bool=listen(delta)
	var room=get_parent()
	surface_grip=room.surface_grip(position) if is_on_floor() and room.has_method("surface_grip") else 1.0
	wind=room.wind_at(position+Vector2(0,-20)) if room.has_method("wind_at") else 0.0
	updraft=room.lift_at(position+Vector2(0,-24)) if room.has_method("lift_at") else 0.0
	fsm.physics_update(delta)
	var previous: Vector2=global_position
	var falling: float=velocity.y
	var was_airborne: bool=airborne
	# The pass wind shoves the body through collisions without touching its own speed.
	if wind!=0.0 and not rushing() and not health.dead: move_and_collide(Vector2(wind*delta,0))
	if dropping:
		# Through the ledge, and on down.
		position.y+=4.0
		velocity.y=maxf(velocity.y,90.0)
		coyote=0.0
		slipping=.2
	slipping=maxf(0.0,slipping-delta)
	if slipping<=0 and (not is_on_floor() or rushing()): _forgive_corners(delta)
	# The push of a cut takes the place of his own speed for a moment; his legs keep theirs.
	var own_speed: float=velocity.x
	var pushed: bool=feel.recoil_left>0.0
	if pushed:
		feel.recoil_left=maxf(0.0,feel.recoil_left-delta)
		velocity.x=feel.recoil_speed
	move_and_slide()
	if pushed: velocity.x=own_speed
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

## True when he holds down while standing on nothing but a ledge of poles or planks.
func _on_a_ledge() -> bool:
	if not is_on_floor() or aim_y()!=1 or fsm.state_name not in ["Idle","Run"]: return false
	var found: bool=false
	for x: float in [-10.0,0.0,10.0]:
		var ray:=PhysicsRayQueryParameters2D.create(global_position+Vector2(x,-6),global_position+Vector2(x,7),collision_mask)
		ray.exclude=[get_rid()]
		var hit:=get_world_2d().direct_space_state.intersect_ray(ray)
		if hit.is_empty(): continue
		if not hit.collider.is_in_group("ledges"): return false
		found=true
	return found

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
func _on_state_changed(_from: String,to: String) -> void:
	# A push belongs to the cut that made it: a dash, a jump or a parry ends it.
	feel.recoil_left=0.0
	# A blow that reaches him ends his hold in the air.
	if to in ["Hurt","Dead"]: hang_left=0.0

## True while he kneels for a Healing Breath: every foe near enough comes for him.
func kneeling() -> bool:
	return fsm!=null and fsm.state_name=="Heal"

## True while he goes straight ahead and nothing but a wall can stop him: a dash, or the way of a Dash Slash.
func rushing() -> bool:
	return fsm.is_in("Dash") or (fsm.is_in("DashSlash") and fsm.current.phase=="dash")

## True while a cut is running: one of the two combos, or the launcher.
func cutting() -> bool:
	return fsm!=null and fsm.current is CutState

## True while the ronin recovers from a cut that hit nothing (enemies and guardians punish it).
func whiffing() -> bool:
	return (cutting() or (fsm!=null and fsm.state_name in ["FallingCut","DashSlash","Whirlwind"])) and fsm.current.part()=="recovery" and not cut_landed

## True while a cut or an Iaido Strike is about to come (quick enemies hop clear).
func winding_up() -> bool:
	return (cutting() or (fsm!=null and fsm.state_name in ["HeavyAttack","DashSlash","Whirlwind"])) and fsm.current.part()=="startup"

func _on_katana_landed(hurtbox_area: Area2D,hit: HitData,result: int) -> void:
	var at: Vector2=katana.contact(hurtbox_area)
	var target: Node=hurtbox_area.get_parent()
	if result in [HitData.Result.HIT,HitData.Result.BLOCKED]: cut_landed=true
	if result==HitData.Result.HIT:
		# (A Whirlwind strikes to both sides of him.)
		var side: int=facing if hit.direction.x==0.0 else int(signf(hit.direction.x))
		effects.impact(at,side,hit.mark_angle,hit.mark_length)
		# Each of the five old omamori adds a little Ki to every cut that lands, and the Deep Well more.
		# A bell or a lantern has no Ki to give, and no ink to spill.
		if not target.is_in_group("road_traps"):
			# (A skill is paid with Spirit, and gives none back.)
			if hit.kind!="skill": add_ki(ki_per_hit+Progress.charms()+omamori.ki_per_cut)
			feel.bleed(at,hit.mark_angle,side)
			hang_left=0.0 if is_on_floor() else hit.hang
		# The blow that finishes an opponent holds a moment longer.
		var finishing: bool=target.get("health")!=null and target.health.dead
		if hit.freeze>0.0: freeze(maxf(hit.freeze,finishing_stop) if finishing else hit.freeze,[self,target])
		feel.recoil(hit.recoil)
		feel.sound_the_hit(hit)
		# (The slam shakes the ground when it comes down: falling_cut.gd.)
		if hit.cut!=null and hit.cut.shake>0.0 and hit.drive<=0.0: jolted.emit(hit.cut.shake)
		hit_confirmed.emit()
	elif result==HitData.Result.BLOCKED: feel.ring(at,target)

## Something that has left his hand has landed: a kunai, a shockwave, or what a secret art has left in the world.
func on_skill_hit(area: Area2D,hit: HitData) -> void:
	_freeze_far_off(area.get_parent(),hit.freeze if hit.freeze>0.0 else feel.far_stop)
	hit_confirmed.emit()

## The wave of a Wind Blade has landed: it leaves the mark of a cut.
func on_wave_hit(area: Area2D,at: Vector2,hit: HitData) -> void:
	effects.impact(at,int(hit.direction.x),hit.mark_angle,hit.mark_length)
	feel.bleed(at,hit.mark_angle,int(hit.direction.x))
	_freeze_far_off(area.get_parent(),hit.freeze)
	Sound.play("katana_hit",-9,1.15)
	hit_confirmed.emit()

func _on_damaged(amount: int,direction: Vector2) -> void:
	last_blow=amount
	feel.wound(signf(direction.x) if direction.x!=0.0 else -float(facing))
	if health.dead: return
	health.immune_left+=omamori.safe_time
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
	if is_instance_valid(hit_freeze): hit_freeze.release()
	if is_instance_valid(katana): katana.deactivate()
	presses.clear()
	hang_left=0.0
	if fsm!=null and not health.dead and fsm.state_name!="Hurt":
		var wanted: String="Idle" if is_on_floor() else "Fall"
		if fsm.state_name!=wanted: fsm.change(wanted)
	if is_instance_valid(effects):
		if clear_visuals: effects.clear_effects()
		else: effects.end_dash()

func reset_motion() -> void:
	# Fresh movement resources on arrival in a room; Ki and health are kept.
	hit_freeze.release()
	katana.deactivate()
	velocity=Vector2.ZERO
	dash_cooldown_left=0.0
	parry_cooldown_left=0.0
	refresh_air_moves()
	combo_left=0.0
	feel.recoil_left=0.0
	_land_the_combo()
	hang_left=0.0
	airborne=false
	leaping=false
	presses.clear()
	wall_coyote=0.0
	peak_y=position.y
	fall_height=0.0
	if not health.dead: fsm.change("Idle")
	visual.settle()

func hazard_return() -> void:
	if locked or health.dead: return
	cancel_actions(true)
	# Back on firm ground first: that is where the blow is seen.
	position=safe_position
	camera.reset_smoothing()
	health.damage(1,Vector2.ZERO)
	velocity=Vector2.ZERO
	if not health.dead: health.immune_left=maxf(health.immune_left,1.2)

## The one place that brings the ronin back to a fresh, working state. Called on every respawn
## (shrine retry, boss-rush retry, a new session): full health, empty Ki, the state machine back
## to Idle, every timer and flag cleared, body, hurtbox and katana on their authored layers, the
## "player" group, normal time and no velocity. Given a point, he is also placed there.
func reset_player_state(at: Variant=null) -> void:
	if at is Vector2:
		var room=get_parent()
		position=room.safe_spawn(at) if room!=null and room.has_method("safe_spawn") else at
	safe_position=position
	hit_freeze.release()
	health.restore()
	refill_breaths()
	ki=0.0
	locked=false
	action_block=0.0
	presses.clear()
	jump_buffer=0.0
	wall_coyote=0.0
	peak_y=position.y
	fall_height=0.0
	coyote=0.0
	invulnerable_left=0.0
	feel.recoil_left=0.0
	chill_left=0.0
	sticky_left=0.0
	dash_cooldown_left=0.0
	parry_cooldown_left=0.0
	combo_left=0.0
	combo_next="Cut1"
	refresh_air_moves()
	_land_the_combo()
	hang_left=0.0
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
