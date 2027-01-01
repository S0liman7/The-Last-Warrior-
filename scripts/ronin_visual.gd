extends AnimatedSprite2D
## Shows the Old Ronin's sprite animations. States call play_anim(); this script adds facing, the
## sheathed stance, the second-jump somersault, the invulnerability flicker, the white damage
## flash, the death dissolve and the light from the top-left (all three in art/character.gdshader).
##
## One rule keeps him both heavy and quick: realism lives here, speed lives in the states. Nothing
## in this script delays a press; every landing, stop and turn gives way to the next move at once.
##  - On the ground the frames follow the ground he covers, so a planted foot never slides, not even
##    under a cut made on the run.
##  - In the air the frames follow the speed of the rise and the fall.
##  - He leans into his run and against the wind, and balances when his toes hang over a ledge.
##
## The sheathed stance: he keeps his katana in its scabbard, a hand on the hilt, until he fights.
## The first cut from the scabbard is a draw cut; any blade action draws it. After a quiet moment
## standing still he sheathes it again. While sheathed, movement uses the *_sheathed strips.
## `logical` always names the animation a state asked for ("run"), whichever strip shows.
##
## His look comes from a CharacterIdentity (res://identity/ronin*.tres): the Old Ronin or one of
## his unlockable skins. Each look has its own sprite frames of the same layout (art/ronin/README.md).
const DEFAULT_IDENTITY:="res://identity/ronin.tres"
const CHARACTER_SHADER:=preload("res://art/character.gdshader")
## Feet sit 43 px below the centre of each 128x96 frame.
const FEET_OFFSET:=Vector2(0,-43)
## A somersault turns the sprite around the middle of the body, not around the feet.
const FLIP_CENTRE:=Vector2(0,-28)
## Movement strips that have a sheathed version.
const SHEATHED_VARIANTS: Array[StringName]=[&"idle",&"habit",&"walk",&"run",&"run_start",&"turn",&"stop",&"edge",&"edge_back",&"jump",&"fall",&"land",&"land_hard",&"roll",&"dash",&"wall_slide",&"throw",&"throw_air",&"glide"]
## Animations that need the blade in his hand: playing one draws it.
const BLADE_OUT: Array[StringName]=[&"attack_1",&"attack_2",&"attack_3",&"attack_air",&"heavy_attack",&"parry",&"hurt",&"death",&"rising_cut",&"falling_cut",&"slam",&"heal"]
## Animations that finish by themselves while he stands: a landing, a hard stop, the old habit.
const SETTLING: Array[StringName]=[&"land",&"land_hard",&"stop",&"roll"]
## Where the scarf is tied when the sprite frames carry no notes of their own (hand-made art).
const DEFAULT_KNOT:=Vector2(-4.5,-44)
## Steps of the stride in every row of a *_run sheet: the cuts made on the run (art/ronin/README.md).
const RUN_STEPS: int=16
## Seconds standing still after a fight before he returns his sword to its scabbard.
@export var sheathe_after: float=2.5
## Fall speed (px/s) that earns a landing crouch.
@export var landing_speed: float=300.0
## Below this pace (px/s) he walks: pushing against the wind, or slowed by frost.
@export var walk_below: float=135.0
## Seconds of standing quietly before the old habit: the thumb eases the blade out and back.
@export var habit_after: float=5.0
@export_group("Lean (radians)")
## Into the run and out of a stop, against the wind, and along a jump.
@export var lean_run: float=.05
@export var lean_wind: float=.12
@export var lean_air: float=.05
@export_group("")
@export var somersault_time: float=0.34
## Seconds after he falls before the dissolve starts, how long it lasts, and how far it goes
## before the death screen covers him.
@export var dissolve_delay: float=.45
@export var dissolve_time: float=.5
@export var dissolve_limit: float=.92
var identity: CharacterIdentity
## True while the katana is in its scabbard.
var sheathed: bool=true
## The animation a state asked for, whatever strip is showing.
var logical: StringName=&"idle"
## Draw cuts played so far (read by the tests).
var draws: int=0
var idle_time: float=0.0
var delivery_pose: bool=false
var time: float=0.0
var spin_left: float=0.0
var flash_left: float=0.0
## Wounds show on his coat: one cut for every seal he has lost, and they close again when he heals.
@export_range(0.0,1.0) var wear_shown: float=.85
var wear: float=0.0
var flash_total: float=1.0
var dead_time: float=0.0
var dissolve: float=0.0
## Where he is in the stride, 0..1 (0: the near heel touches down in front).
var phase: float=0.0
var air_time: float=0.0
var habit_clock: float=0.0
## How far he leans right now (radians, + is toward the right of the screen).
var lean: float=0.0
## Turns the sprite along an aimed dash (the eight-way dash).
var dash_tilt: float=0.0
## In a Whirlwind he shows his other side for half of every turn, while he goes on facing the same way.
var other_side: bool=false
var _stepped: bool=false
var _last_speed: float=0.0
var _last_x: float=0.0
## Notes that come with the sprite frames: the scarf's knot in every frame, the gaits' lengths, and
## where both feet are in the cuts made from a stand.
var _knots: Dictionary={}
var _strides: Dictionary={"run":107.4,"walk":46.6}
var _feet: Dictionary={}
var _toe_ray:=PhysicsRayQueryParameters2D.new()

func _ready() -> void:
	centered=true
	offset=FEET_OFFSET
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var shader:=ShaderMaterial.new()
	shader.shader=CHARACTER_SHADER
	shader.set_shader_parameter("rim_light",true)
	shader.set_shader_parameter("figure_height",58.0)
	shader.set_shader_parameter("figure_width",24.0)
	material=shader
	apply_identity(chosen_identity())
	play(&"idle_sheathed")
	var p=get_parent()
	if p!=null and p.has_signal("landed"): p.landed.connect(_on_landed)

# --- Feel: squash and stretch around the feet -----------------------------------------------------
## The ronin stretches into jumps, dashes and cuts, squashes on landing (deeper from higher) and
## when struck, and pinches as he turns; a damped spring brings him back.
var feel_scale:=Vector2.ONE
var feel_enabled: bool=true
var _feel_velocity:=Vector2.ZERO
var _feel_facing: int=0
## Footfall dust puffs so far (read by the tests).
var footfalls: int=0
const FEEL_STIFFNESS: float=420.0
const FEEL_DAMPING: float=22.0

func feel_kick(shape: Vector2) -> void:
	if feel_enabled: feel_scale=shape

func _on_landed(_speed: float) -> void:
	# The poses carry the weight; the squash only underlines them.
	var depth: float=clampf(.04+float(get_parent().fall_height)*.0006,.04,.13)
	feel_kick(Vector2(1.0+depth,1.0-depth))

func _update_feel(delta: float,p) -> void:
	if not feel_enabled:
		scale=Vector2.ONE
		return
	if _feel_facing!=0 and p.facing!=_feel_facing: _feel_velocity.x-=6.0
	_feel_facing=p.facing
	_feel_velocity+=(Vector2.ONE-feel_scale)*FEEL_STIFFNESS*delta-_feel_velocity*FEEL_DAMPING*delta
	feel_scale+=_feel_velocity*delta
	# Settled: exactly one, so the pixels sit still.
	if (feel_scale-Vector2.ONE).length()<.002 and _feel_velocity.length()<.02:
		feel_scale=Vector2.ONE
		_feel_velocity=Vector2.ZERO
	scale=feel_scale.clamp(Vector2(.75,.75),Vector2(1.25,1.25))

# --- On the ground: the stride --------------------------------------------------------------------
## The name of the strip that is showing, without "_sheathed".
func showing() -> StringName:
	return StringName(String(animation).trim_suffix("_sheathed"))

## Shows a strip without changing what the state asked for (`logical`).
func _show(anim: StringName,restart: bool=false) -> void:
	var shown: StringName=_strip_for(anim)
	if not restart and animation==shown: return
	play(shown)
	frame=0
	frame_progress=0.0

## Coming to rest: a landing crouch (down on one knee after a long fall), a hard stop, or the idle.
func stand(landed: float) -> void:
	logical=&"idle"
	var p=get_parent()
	if landed>landing_speed: _show(&"land_hard" if p.fell_far() else &"land",true)
	elif showing()==&"stop" and is_playing(): return
	elif p.is_on_floor() and absf(p.velocity.x)>150.0: _show(&"stop",true)
	else: _show(&"idle")

## Setting off: a push-off from standing, a roll out of a long fall, or straight into the stride.
func start_run(previous: String,landed: float) -> void:
	logical=&"run"
	idle_time=0.0
	habit_clock=0.0
	var p=get_parent()
	if landed>landing_speed:
		if p.fell_far() and sheathed and p.velocity.x*p.facing>120.0:
			_show(&"roll",true)
			return
		# He lands on one foot and runs on: the stride starts in the middle of a step.
		phase=.13
		_stride(0.0)
	elif (previous=="Idle" or p.fsm.get_state(previous) is CutState) and absf(p.velocity.x)<90.0:
		phase=0.0
		_show(&"run_start",true)
		_footfall()
	else: _stride(0.0)

## Called by the Run state every physics frame. `against` means he is thrown the other way.
func update_run(delta: float,against: bool) -> void:
	var p=get_parent()
	var now: StringName=showing()
	if now==&"roll" and is_playing(): return
	if against and now!=&"turn":
		phase=0.0
		_show(&"turn",true)
		p.scuffed.emit(signf(p.velocity.x),1.0)
		return
	if p.input_x()==0:
		if now==&"stop": return
		if absf(p.velocity.x)>110.0:
			_show(&"stop",true)
			p.scuffed.emit(signf(p.velocity.x),.6)
		else: _show(&"idle")
		return
	if now in [&"turn",&"run_start"] and is_playing(): return
	_stride(delta)

## Advances the walk or the run by the ground that passed under him.
func _stride(delta: float) -> void:
	var p=get_parent()
	var ground: float=absf(p.velocity.x+p.wind)
	# On ice his feet slip faster than he moves.
	if p.surface_grip<1.0: ground=maxf(ground,p.move_speed*.7)
	var pace: float=p.move_speed*(p.chill_slow if p.slowed() else 1.0)+p.wind*p.facing
	var gait: StringName=&"walk" if pace<walk_below else &"run"
	_show(gait)
	pause()
	_advance(ground*delta,gait)
	frame=int(phase*sprite_frames.get_frame_count(animation))

## Moves the stride on by the ground that passed under him (px; less than nothing when he backs away).
func _advance(ground: float,gait: StringName) -> void:
	var before: float=phase
	phase+=ground/float(_strides.get(String(gait),100.0))
	# A foot touches down at the start and in the middle of every cycle.
	if floorf(phase*2.0)!=floorf(before*2.0): _footfall()
	phase=fposmod(phase,1.0)

## A foot comes down `ahead` of him (px): a little dust, and the Run state sounds the step.
func _footfall(ahead: float=-4.0,amount: int=2) -> void:
	footfalls+=1
	_stepped=true
	var p=get_parent()
	var room=p.get_parent()
	if room!=null and room.get("fx")!=null: room.fx.dust(p.position+Vector2(p.facing*ahead,0),-p.facing,amount,.45)

# --- Cutting --------------------------------------------------------------------------------------
## From a stand he sets off on the far foot, with the near knee coming through.
func set_off() -> void:
	if absf(get_parent().velocity.x)<90.0: phase=.6

## A katana cut, called every physics frame. The blade follows the clock of the cut (`seconds`). With
## `running` his legs follow the ground he covers, forward or backward: a *_run sheet has a row for
## every moment of the cut and, in it, a column for every step of the stride.
func update_cut(delta: float,seconds: float,running: bool) -> void:
	var p=get_parent()
	var cut:=StringName(String(animation).trim_suffix("_run"))
	var sheet:=StringName(String(cut)+"_run")
	var moment: int=mini(int(seconds*sprite_frames.get_animation_speed(cut)),sprite_frames.get_frame_count(cut)-1)
	if running and sprite_frames.has_animation(sheet):
		if animation!=sheet: play(sheet)
		pause()
		# Off the edge of a platform his legs hang in the stride they were in.
		if p.is_on_floor(): _advance(p.ground_speed()*p.facing*delta,&"run")
		frame=moment*RUN_STEPS+int(phase*RUN_STEPS)
		return
	var before: int=frame if animation==cut else moment
	if animation!=cut: play(cut)
	pause()
	frame=moment
	_stamp(cut,before,moment)

## In a cut from a stand: dust where a foot comes down, more of it under the planted third cut.
func _stamp(cut: StringName,before: int,now: int) -> void:
	var feet: PackedVector2Array=_feet.get(String(cut),PackedVector2Array())
	if feet.size()<=now*2+1: return
	for foot in 2:
		if feet[before*2+foot].y<0.0 and feet[now*2+foot].y==0.0: _footfall(feet[now*2+foot].x,5 if cut==&"attack_3" else 2)

## True once per footfall (the Run state plays the step sound).
func stepped() -> bool:
	var was: bool=_stepped
	_stepped=false
	return was

## -1 or 1 when that side of his feet hangs over a drop, else 0.
func drop_side() -> int:
	var p=get_parent()
	if not p.is_on_floor(): return 0
	var toes: bool=_ground_under(p,p.facing*10.0)
	var heels: bool=_ground_under(p,-p.facing*9.0)
	if toes==heels: return 0
	return p.facing if not toes else -p.facing

func _ground_under(p,ahead: float) -> bool:
	_toe_ray.from=p.global_position+Vector2(ahead,-8)
	_toe_ray.to=p.global_position+Vector2(ahead,14)
	_toe_ray.collision_mask=p.platform_floor_layers
	return not p.get_world_2d().direct_space_state.intersect_ray(_toe_ray).is_empty()

# --- In the air -----------------------------------------------------------------------------------
## Picks the frame from the speed of the rise or the fall: the launch, the tuck, the slow top of the
## jump, the legs reaching for the ground, and the flutter of a fast fall.
func update_air(delta: float) -> void:
	var p=get_parent()
	air_time+=delta
	var rise: float=-p.velocity.y/maxf(-p.jump_velocity,1.0)
	if spin_left>0:
		_show(&"jump")
		pause()
		frame=3
	elif rise>0:
		_show(&"jump")
		pause()
		frame=0 if rise>.84 else 1 if rise>.6 else 2 if rise>.34 else 3 if rise>.13 else 4
	else:
		_show(&"fall")
		pause()
		frame=0 if rise>-.13 else 1 if rise>-.36 else 2 if rise>-.7 else 3+int(air_time*15.0)%3

## Dash frames: coiled while the world is frozen, then the long flat stride, then the brake.
func update_dash(progress: float,grounded: bool) -> void:
	pause()
	frame=0 if progress<=0 else 1 if progress<.3 else 2 if progress<.58 else 3 if progress<.86 or not grounded else 4

# --- The lean -------------------------------------------------------------------------------------
func _update_lean(delta: float,p) -> void:
	var goal: float=0.0
	var state: String=p.fsm.state_name
	if spin_left<=0 and not p.health.dead:
		if state in ["Run","Idle"]:
			# Into the push-off, back against the stop, and into the wind.
			goal=clampf((p.velocity.x-_last_speed)/maxf(delta,.001)/2600.0,-1.0,1.0)*lean_run
			goal-=clampf(p.wind/150.0,-1.4,1.4)*lean_wind
		elif state in ["Jump","Fall","Glide"]: goal=clampf(p.velocity.x/p.move_speed,-1.0,1.0)*lean_air
	_last_speed=p.velocity.x
	lean=lerpf(lean,goal,1.0-exp(-13.0*delta))
	# At rest he stands on his exact pixels.
	if absf(lean)<.004 and goal==0.0: lean=0.0
	skew=lean

## Where the scarf hangs from, in the player's space: the knot follows the frame, the facing, the
## lean, the squash and the somersault.
func scarf_point() -> Vector2:
	var knots: PackedVector2Array=_knots.get(String(animation),PackedVector2Array())
	var at: Vector2=knots[mini(frame,knots.size()-1)] if not knots.is_empty() else DEFAULT_KNOT
	if flip_h: at.x=-at.x
	return transform*at

## The look picked in the pause menu if it is unlocked, otherwise the Old Ronin.
static func chosen_identity() -> CharacterIdentity:
	var progress=Engine.get_main_loop().root.get_node_or_null("Progress") if Engine.get_main_loop() is SceneTree else null
	var id: String=progress.current_skin() if progress!=null and progress.has_method("current_skin") else "ronin"
	var look: CharacterIdentity=CharacterIdentity.find(id)
	return look if look!=null else load(DEFAULT_IDENTITY)

## Puts on a look: its sprite frames, colours and dissolve edge. The animation keeps playing.
func apply_identity(look: CharacterIdentity) -> void:
	if look==null: look=load(DEFAULT_IDENTITY)
	identity=look
	var frames: SpriteFrames=null
	if not look.frames_path.is_empty() and ResourceLoader.exists(look.frames_path): frames=load(look.frames_path)
	if frames==null: frames=load("res://art/ronin/ronin_frames.tres")
	var current: StringName=animation
	var current_frame: int=frame
	var current_progress: float=frame_progress
	var was_playing: bool=is_playing()
	sprite_frames=frames
	_knots=frames.get_meta("scarf",{})
	_strides=frames.get_meta("strides",_strides)
	_feet=frames.get_meta("feet",{})
	if frames.has_animation(current):
		play(current)
		frame=current_frame
		frame_progress=current_progress
		if not was_playing: pause()
	material.set_shader_parameter("dissolve_color",look.dissolve_edge)
	var p=get_parent()
	if p!=null and p.has_node("Effects"):
		var effects=p.get_node("Effects")
		if effects.has_method("use_identity"): effects.use_identity(look)
	if p!=null and p.has_node("Scarf"): p.get_node("Scarf").use_identity(look)

## A new place (a room, a respawn): nothing of the old movement carries over.
func settle() -> void:
	phase=0.0
	lean=0.0
	skew=0.0
	dash_tilt=0.0
	_last_speed=0.0
	habit_clock=0.0
	var p=get_parent()
	if p!=null and p.has_node("Scarf"): p.get_node("Scarf").settle()

func reset_motion() -> void:
	settle()
	other_side=false
	idle_time=0.0
	spin_left=0.0
	flash_left=0.0
	dead_time=0.0
	dissolve=0.0
	sheathed=true
	rotation=0.0
	position=Vector2.ZERO
	feel_scale=Vector2.ONE
	_feel_velocity=Vector2.ZERO
	scale=Vector2.ONE
	logical=&"idle"
	_send(&"dissolve",0.0)
	play(&"idle_sheathed")

func play_anim(anim: StringName,restart: bool=false) -> void:
	logical=anim
	if anim!=&"idle":
		idle_time=0.0
		habit_clock=0.0
	if anim in [&"jump",&"fall"]: air_time=0.0
	var shown: StringName=_strip_for(anim)
	if restart or animation!=shown:
		play(shown)
		frame=0
		frame_progress=0.0
		match anim:
			&"jump": feel_kick(Vector2(.92,1.09))
			&"dash": feel_kick(Vector2(1.14,.89))
			&"hurt": feel_kick(Vector2(1.12,.88))
			&"attack_1",&"attack_2",&"attack_3",&"attack_air": feel_kick(Vector2(1.05,.96))
			&"heavy_attack": feel_kick(Vector2(1.13,.9))
			&"rising_cut": feel_kick(Vector2(.9,1.12))
			&"falling_cut",&"slam": feel_kick(Vector2(.94,1.07))
			&"glide": feel_kick(Vector2(1.08,.94))
			&"parry": feel_kick(Vector2(.96,1.04))

## The strip that shows a requested animation: the draw cut for a first cut from the scabbard, the
## sheathed version of a movement while the blade is put away, or the animation itself.
func _strip_for(anim: StringName) -> StringName:
	if BLADE_OUT.has(anim):
		var from_scabbard: bool=sheathed
		draw_blade(anim not in [&"hurt",&"death"])
		if from_scabbard and anim==&"attack_1" and sprite_frames.has_animation(&"draw_cut"):
			draws+=1
			return &"draw_cut"
		return anim
	if sheathed and SHEATHED_VARIANTS.has(anim):
		var variant: StringName=StringName(String(anim)+"_sheathed")
		if sprite_frames.has_animation(variant): return variant
	return anim

## Takes the katana out of its scabbard (a blade action), with a glint at the scabbard's mouth.
func draw_blade(with_glint: bool=true) -> void:
	if not sheathed: return
	sheathed=false
	idle_time=0.0
	var p=get_parent()
	if with_glint and p is CharacterBody2D and p.has_node("Effects"):
		p.get_node("Effects").glint(p.global_position+Vector2(p.facing*10,-26))

func update_idle(delta: float) -> void:
	# Called every frame while standing: the drawn idle, then the sheathe, then the sheathed idle.
	if delivery_pose: return
	if showing() in SETTLING and is_playing(): return
	var p=get_parent()
	# Over a drop, or still sliding on ice, he spreads his arms and balances.
	var side: int=drop_side()
	if absf(p.velocity.x)>60.0 and p.surface_grip<1.0: side=int(signf(p.velocity.x))
	if side!=0:
		habit_clock=0.0
		_show(&"edge" if side==p.facing else &"edge_back")
		return
	if sheathed:
		habit_clock+=delta
		if habit_clock>=habit_after and sprite_frames.has_animation(&"habit_sheathed"):
			habit_clock=-4.0
			_show(&"habit",true)
		elif animation==&"habit_sheathed" and is_playing(): return
		elif animation!=&"idle_sheathed": play(&"idle_sheathed")
		return
	idle_time+=delta
	if idle_time<sheathe_after:
		if animation!=&"idle": play(&"idle")
	elif animation==&"idle":
		play(&"sheathe")
	elif animation==&"sheathe" and not is_playing():
		sheathed=true
		play(&"idle_sheathed")

func somersault() -> void:
	spin_left=somersault_time

func flash(seconds: float,color: Color=Color.WHITE) -> void:
	flash_left=seconds
	flash_total=maxf(seconds,.001)
	material.set_shader_parameter("flash_color",color)

func spin_angle() -> float:
	var p=get_parent()
	if spin_left<=0 or not p is CharacterBody2D or p.fsm==null or p.fsm.state_name not in ["Jump","Fall"]: return 0.0
	return TAU*smoothstep(0.0,1.0,1.0-spin_left/somersault_time)*p.facing

func _process(delta: float) -> void:
	time+=delta
	var p=get_parent()
	if p is CharacterBody2D and p.is_node_ready() and p.fsm!=null:
		flip_h=(p.facing<0)!=other_side
		spin_left=maxf(0.0,spin_left-delta)
		var turned: float=spin_angle()+dash_tilt
		rotation=turned
		position=FLIP_CENTRE-FLIP_CENTRE.rotated(turned)
		# Safe after a blow: he flickers, once he has his feet under him again.
		modulate.a=.35 if p.health.immune_left>0 and fmod(time,.12)<.05 and not p.health.dead and not p.fsm.is_in("Dash") and not p.fsm.is_in("Hurt") else 1.0
		# Frost-bitten: a pale blue cast while the chill lasts.
		var frozen: bool=p.get("chill_left")!=null and p.chill_left>0
		modulate.r=.72 if frozen else 1.0
		modulate.g=.9 if frozen else 1.0
		_update_feel(delta,p)
		_update_lean(delta,p)
		if delivery_pose: _walk_to_the_tree(delta,p)
		_last_x=p.position.x
		# Fallen: after the death animation he dissolves into the dark of the death screen.
		if p.health.dead:
			dead_time+=delta
			dissolve=clampf((dead_time-dissolve_delay)/maxf(dissolve_time,.01),0.0,dissolve_limit)
		elif dead_time>0:
			dead_time=0.0
			dissolve=0.0
		wear=move_toward(wear,(1.0-float(p.health.current)/maxf(1.0,p.health.maximum))*wear_shown,delta*1.6)
		_send(&"wear",wear)
	flash_left=maxf(0.0,flash_left-delta)
	_send(&"flash",flash_left/flash_total if flash_left>0 else 0.0)
	_send(&"facing",-1.0 if flip_h else 1.0)
	_send(&"dissolve",dissolve)

## The end of the road: he walks the last steps to the cherry tree, then stands before it.
func _walk_to_the_tree(delta: float,p) -> void:
	var moved: float=absf(p.position.x-_last_x)
	if delta<=0 or moved<.05:
		if animation!=&"idle_sheathed": play(&"idle_sheathed")
		return
	sheathed=true
	_show(&"walk")
	pause()
	phase=fposmod(phase+moved/float(_strides.get("walk",46.6)),1.0)
	frame=int(phase*sprite_frames.get_frame_count(animation))

## Shader values last sent; a value is sent again only when it changes.
var _sent: Dictionary={}

func _send(parameter: StringName,value: float) -> void:
	if _sent.get(parameter,-999.0)==value: return
	_sent[parameter]=value
	material.set_shader_parameter(parameter,value)

func frame_texture() -> Texture2D:
	return sprite_frames.get_frame_texture(animation,frame)

func capture_pose() -> Dictionary:
	var p=get_parent()
	var state_name: String=p.fsm.state_name if p is CharacterBody2D and p.fsm!=null else "Idle"
	return {"state":state_name.to_snake_case(),"face":p.facing if p is CharacterBody2D else 1,"tilt":spin_angle(),"anim":String(animation),"frame":frame,"xf":transform}
