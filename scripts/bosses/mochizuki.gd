extends NightYokai
## Mochizuki, the hare of the moon, who pounds rice up there with a mallet as tall as himself. He
## strikes with it, whirls across the field, throws dough that holds the ronin's feet, calls the
## moonlight down in columns, and leaps out of the picture: then only his shadow on the ground says
## where he comes down. Below half his health the mallet comes back for a second blow, and the whirl
## turns at the wall.
@export var step_speed: float=400.0
@export var back_swing: float=.32
@export var whirl_speed: float=375.0
@export var whirl_beat: float=.38
## The circle of the turning mallet: narrow enough for a dash through it at the right moment.
@export var whirl_size:=Vector2(114,40)
@export var lumps: int=3
@export var lump_flight: float=.75
@export var dough_seconds: float=2.6
## Between two rows of beams (s): the middle is dark again before the third row is announced.
@export var beam_gap: float=.42
@export var beam_warning: float=.58
## From one beam to the next (px): between two of them there is always room to stand.
@export var beam_step: float=140.0
## His shadow: how fast it follows, and how long it stands still before he lands.
@export var shadow_speed: float=520.0
@export var lock_seconds: float=.3
@export var fall_seconds: float=.15
@export var wave_speed: float=370.0
## The dust gathers this long where he has landed, then it runs to both sides: the moment to jump.
@export var wave_warning: float=.2
var way: int=1
var spin_clock: float=0.0
var beams: int=0
var beam_x: float=0.0
var landed: bool=false

func _init() -> void:
	timing={"mallet":Vector3(.5,.5,.9),"whirl":Vector3(.55,1.05,.9),"mochi":Vector3(.5,.5,.8),"moonbeam":Vector3(.6,1.1,.9),"moon_leap":Vector3(.42,.42,0.0),"moon_fall":Vector3(.72,.7,1.0)}

func moves() -> Dictionary: return {
	"mallet":{"words":"He lifts the mallet over his ears. Parry it, or be elsewhere.","sound":"heavy_swing","tags":["close","counter","eyes"],"parry":true,"blade":true},
	"whirl":{"words":"He leans back and begins to turn. Jump the mallet!","sound":"umbrella","tags":["close","reach"],"parry":true},
	"mochi":{"words":"Rice dough. It does not hurt for long, but do not step in it.","sound":"kunai","tags":["ranged"]},
	"moonbeam":{"words":"He points at the moon, and the moon looks down. Off the marks!","sound":"ki_ready","tags":["ranged","area"]},
	"moon_leap":{"words":"He is gone. Watch for his shadow on the ground!","sound":"jump","tags":["reach","opener"]},
	"moon_fall":{"words":"The shadow stands still. Now!","sound":"heavy_slam","tags":["area"],"heavy":true}}

func attacks() -> Array:
	if phase==0: return ["mallet","mochi","whirl","moon_leap","moon_fall","moonbeam","mallet"]
	return ["moon_leap","moon_fall","mochi","whirl","mallet","moonbeam","whirl"]

func chains() -> Dictionary: return {"moon_leap":"moon_fall"}

func attack_time(name: String) -> float:
	if phase>=1 and name=="mallet": return super(name)+back_swing
	if phase>=1 and name=="whirl": return super(name)+.45
	if name=="moonbeam": return (beam_waves()-1)*beam_gap+beam_warning+.1
	return super(name)

## From the middle to both sides, and at last to wherever the ronin stands (later once more).
func beam_waves() -> int: return 3+mini(1,phase)

func step_idle(delta: float) -> void: keep_distance(120.0,270.0,190.0,delta)

func begin_telegraph(name: String) -> void:
	landed=false
	if name=="whirl": way=facing

func step_telegraph(delta: float) -> void:
	if action=="moon_fall" and vanished:
		var away: float=player.position.x-position.x
		velocity.x=clampf(away*10.0,-shadow_speed,shadow_speed) if current_telegraph()-clock>lock_seconds else 0.0
		return
	velocity.x=move_toward(velocity.x,0,2400*delta)

func begin_attack(name: String) -> void:
	beams=0
	match name:
		"whirl":
			way=facing
			spin_clock=whirl_beat
		"mochi":
			for k in lumps+phase:
				var side: float=(k+1)/2*(1.0 if k%2 else -1.0)
				var x: float=player.position.x+side*126.0
				if has_room(x): emit_hazard({"kind":"lob","style":"mochi","at":position+Vector2(facing*18,-62),"to":on_floor_at(x),"warning":k*.08,"duration":lump_flight,"size":Vector2(24,24),"splash":86.0,"splash_height":30.0,"stays":dough_seconds})
		"moonbeam": beam_x=player.position.x
		"moon_leap": velocity=Vector2(0,-1500)
		"moon_fall":
			velocity=Vector2.ZERO
			position.y=floor_y-430.0
			come_back()

func step_attack(delta: float) -> void:
	match action:
		"mallet": _mallet(delta)
		"whirl":
			velocity.x=way*whirl_speed*(1.0+.12*phase)
			if position.x<=arena_left+4.0 and way<0 or position.x>=arena_right-4.0 and way>0: way=-way
			# Every turn of the mallet is a blow of its own.
			spin_clock+=delta
			if spin_clock>=whirl_beat:
				spin_clock=0.0
				strike.disable()
				strike.enable(Vector2(0,-32),whirl_size,Vector2(way,0))
				Sound.play("heavy_swing",-13,1.3)
		"moonbeam":
			velocity.x=0.0
			if beams<beam_waves() and clock>=beams*beam_gap:
				if beams<3: for side in ([0] if beams==0 else [-beams,beams]): _beam(beam_x+side*beam_step)
				if beams>=2: _beam(player.position.x)
				beams+=1
		"moon_leap": if position.y<floor_y-420.0: velocity=Vector2.ZERO
		"moon_fall": _fall()
		_: velocity.x=move_toward(velocity.x,0,2400*delta)

func _beam(x: float) -> void:
	if has_room(x): emit_hazard({"kind":"bolt","style":"moon","at":on_floor_at(x),"warning":beam_warning,"duration":.22,"size":Vector2(62,460)})

func _mallet(delta: float) -> void:
	var blow: int=int(clock>=back_swing) if phase>=1 else 0
	var since: float=clock-blow*back_swing
	if since<delta*1.5: _face_player()
	velocity.x=facing*step_speed if since<.10 and gap()>66.0 else move_toward(velocity.x,0,3200*delta)
	if since<.06 or since>.19:
		strike.disable()
		return
	if not strike.enabled:
		shake(4.0)
		Sound.play("heavy_slam",-10,1.25)
	melee(Vector2(56,-36),Vector2(88,74))

func landing() -> Vector2:
	return Vector2(position.x,124) if action=="moon_fall" and (state=="telegraph" or state=="attack" and not landed) else Vector2.ZERO

## Out of the moon, mallet first.
func _fall() -> void:
	velocity=Vector2.ZERO
	if landed:
		if clock>fall_seconds+.18: strike.disable()
		return
	position.y=lerpf(floor_y-430.0,floor_y,clampf(clock/fall_seconds,0,1))
	if clock<fall_seconds: return
	landed=true
	position.y=floor_y
	shake(9.0)
	Sound.play("heavy_slam",-4)
	burst(position,Color("fff6d8"),20,290)
	strike.enable(Vector2(0,-34),Vector2(124,72),Vector2(facing,0))
	for side in [-1,1]: emit_hazard({"kind":"shockwave","style":"crescent","at":Vector2(position.x+side*66,floor_y),"warning":wave_warning,"duration":1.2,"size":Vector2(38,34),"velocity":Vector2(side*wave_speed,0)})

func end_attack(name: String) -> void:
	if name=="moon_leap" and state=="attack":
		go_away()
		position.y=floor_y
