extends AnimatedSprite2D
## Shows the Old Ronin's sprite animations. States call play_anim(); this script adds facing, the
## sheathed stance, the second-jump somersault, the invulnerability flicker, the white damage
## flash, the death dissolve and the light from the top-left (all three in art/character.gdshader).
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
const SHEATHED_VARIANTS: Array[StringName]=[&"idle",&"run",&"jump",&"fall",&"land",&"dash",&"wall_slide"]
## Animations that need the blade in his hand: playing one draws it.
const BLADE_OUT: Array[StringName]=[&"attack_1",&"attack_2",&"attack_3",&"heavy_attack",&"parry",&"hurt",&"death"]
## Seconds standing still after a fight before he returns his sword to its scabbard.
@export var sheathe_after: float=2.5
## Fall speed (px/s) that earns a landing crouch.
@export var landing_speed: float=260.0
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
var flash_total: float=1.0
var dead_time: float=0.0
var dissolve: float=0.0

func _ready() -> void:
	centered=true
	offset=FEET_OFFSET
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var shader:=ShaderMaterial.new()
	shader.shader=CHARACTER_SHADER
	shader.set_shader_parameter("rim_light",true)
	shader.set_shader_parameter("figure_height",58.0)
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
var _step_frame: int=-1
## Footfall dust puffs so far (read by the tests).
var footfalls: int=0
const FEEL_STIFFNESS: float=420.0
const FEEL_DAMPING: float=22.0

func feel_kick(shape: Vector2) -> void:
	if feel_enabled: feel_scale=shape

func _on_landed(speed: float) -> void:
	var depth: float=clampf(speed/2200.0,.04,.18)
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
	# Running: a puff of dust at each footfall.
	if animation in [&"run",&"run_sheathed"] and p.is_on_floor():
		if frame in [1,5] and frame!=_step_frame:
			footfalls+=1
			var room=p.get_parent()
			if room!=null and room.get("fx")!=null: room.fx.dust(p.position+Vector2(-p.facing*4,0),-p.facing,2,.45)
		_step_frame=frame
	else:
		_step_frame=-1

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

func reset_motion() -> void:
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
	if anim!=&"idle": idle_time=0.0
	var shown: StringName=_strip_for(anim)
	if restart or animation!=shown:
		play(shown)
		frame=0
		frame_progress=0.0
		match anim:
			&"jump": feel_kick(Vector2(.88,1.14))
			&"dash": feel_kick(Vector2(1.18,.86))
			&"hurt": feel_kick(Vector2(1.12,.88))
			&"attack_1",&"attack_2",&"attack_3": feel_kick(Vector2(1.07,.95))
			&"heavy_attack": feel_kick(Vector2(1.2,.85))
			&"parry": feel_kick(Vector2(.95,1.05))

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
	if delivery_pose:
		if animation!=&"idle_sheathed": play(&"idle_sheathed")
		return
	if animation in [&"land",&"land_sheathed"] and is_playing(): return
	if sheathed:
		if animation!=&"idle_sheathed": play(&"idle_sheathed")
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
		flip_h=p.facing<0
		spin_left=maxf(0.0,spin_left-delta)
		var turned: float=spin_angle()
		rotation=turned
		position=FLIP_CENTRE-FLIP_CENTRE.rotated(turned)
		modulate.a=.35 if p.health.immune_left>0 and fmod(time,.12)<.05 and not p.health.dead and not p.fsm.is_in("Dash") else 1.0
		# Frost-bitten: a pale blue cast while the chill lasts.
		var frozen: bool=p.get("chill_left")!=null and p.chill_left>0
		modulate.r=.72 if frozen else 1.0
		modulate.g=.9 if frozen else 1.0
		_update_feel(delta,p)
		# Fallen: after the death animation he dissolves into the dark of the death screen.
		if p.health.dead:
			dead_time+=delta
			dissolve=clampf((dead_time-dissolve_delay)/maxf(dissolve_time,.01),0.0,dissolve_limit)
		elif dead_time>0:
			dead_time=0.0
			dissolve=0.0
	flash_left=maxf(0.0,flash_left-delta)
	_send(&"flash",flash_left/flash_total if flash_left>0 else 0.0)
	_send(&"facing",-1.0 if flip_h else 1.0)
	_send(&"dissolve",dissolve)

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
	return {"state":state_name.to_snake_case(),"face":p.facing if p is CharacterBody2D else 1,"tilt":spin_angle(),"anim":String(animation),"frame":frame}
