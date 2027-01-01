extends NightYokai
## Iwao, the white ape of the quarry. Three blows of his fists come one after the other (each can be
## parried), he tears boulders out of the ground and throws them, leaps onto the ronin so that the ice
## cracks to both sides, roars the icicles down while his breath pushes the ronin away, and hangs on
## the gate for a moment before he comes down from there. Below half his health two boulders fly, and
## the third blow of his fists breaks the ground.
@export var step_speed: float=360.0
## From one blow of his fists to the next (seconds).
@export var fist_gap: float=.34
@export var boulder_flight: float=.78
@export var leap_speed: float=760.0
@export var wave_speed: float=350.0
@export var icicles: int=6
@export var roar_push: float=165.0
## How long he hangs on the gate, how high, and how fast he comes down (seconds, px, px/s).
@export var cling_seconds: float=.36
@export var cling_height: float=150.0
@export var dive_speed: float=900.0
var goal_x: float=0.0
var in_air: bool=false
## His way over the wall: 0 not on it, 1 leaping there, 2 hanging, 3 coming down, 4 landed.
var climb: int=0
var climb_clock: float=0.0
var climb_from:=Vector2.ZERO
var wall: int=1
var _left: float
var _right: float

func _init() -> void:
	timing={"fists":Vector3(.5,1.1,.9),"boulder":Vector3(.66,.5,.9),"leap":Vector3(.6,1.45,1.0),"roar":Vector3(.6,1.0,.9),"wall_leap":Vector3(.45,1.7,1.0)}

func moves() -> Dictionary: return {
	"fists":{"words":"He leans on his knuckles. Three blows will come: parry one, or step back.","sound":"heavy_swing","tags":["close","counter","eyes"],"parry":true},
	"boulder":{"words":"He digs his fingers into the rock. Leave the mark!","sound":"stone_crack","tags":["ranged"]},
	"leap":{"words":"He crouches, and the ice creaks. He will land on you!","sound":"jump","tags":["reach","area"],"heavy":true},
	"roar":{"words":"He fills his chest. Lean into his breath, and watch the icicles.","sound":"wolf_growl","tags":["area","anti_air"]},
	"wall_leap":{"words":"He looks at the gate, not at you. Follow him with your eyes!","sound":"jump","tags":["reach","ranged"],"parry":true}}

func attacks() -> Array:
	if phase==0: return ["fists","boulder","leap","roar","fists","wall_leap","boulder"]
	return ["leap","fists","boulder","wall_leap","roar","fists","leap"]

func _ready() -> void:
	super()
	_left=arena_left
	_right=arena_right

func step_idle(delta: float) -> void: keep_distance(110.0,260.0,135.0,delta)

func begin_telegraph(name: String) -> void:
	climb=0
	if name=="leap": goal_x=player.position.x
	elif name=="wall_leap":
		wall=1 if position.x>(arena_left+arena_right)*.5 else -1
		facing=wall

func step_telegraph(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	if action=="leap": goal_x=player.position.x
	if action=="wall_leap": facing=wall

func begin_attack(name: String) -> void:
	match name:
		"boulder":
			for k in 1+phase:
				var to: float=player.position.x+player.velocity.x*(.28 if k==0 else 0.0)-k*facing*110.0
				emit_hazard({"kind":"lob","style":"boulder","at":position+Vector2(facing*12,-124),"to":on_floor_at(to),"warning":k*.32,"duration":boulder_flight,"size":Vector2(46,46),"splash":104.0,"splash_height":50.0,"solid":true})
		"leap":
			in_air=true
			velocity=Vector2(clampf((clampf(goal_x,arena_left,arena_right)-position.x)/(2.0*leap_speed/1450.0),-880.0,880.0),-leap_speed)
		"roar":
			var way: float=signf(player.position.x-position.x)
			var r=room()
			if is_instance_valid(r) and r.has_method("set_arena_wind"): r.set_arena_wind(way*roar_push,attack_time("roar"))
			emit_hazard({"kind":"gust","style":"roar","at":position+Vector2(facing*112,-46),"anchor":Vector2(112,-46),"warning":0.0,"duration":.4,"size":Vector2(130,96)})
			shake(6.0)
			for k in icicles+phase*2:
				var side: float=(k+1)/2*(1.0 if k%2 else -1.0)
				var x: float=player.position.x+side*112.0
				if has_room(x): emit_hazard({"kind":"falling","style":"icicle","at":on_floor_at(x),"warning":.62+k*.08,"duration":.2,"size":Vector2(40,50)})
		"wall_leap":
			climb=1
			climb_clock=0.0
			climb_from=position
			# He reaches further than he fights: as far as the bars of the gate.
			arena_left=_left-50.0
			arena_right=_right+34.0

func step_attack(delta: float) -> void:
	match action:
		"fists": _fists(delta)
		"leap":
			if in_air and velocity.y>0.0 and not strike.enabled: strike.enable(Vector2(0,-30),Vector2(92,64),Vector2(facing,0))
			if in_air and clock>.2 and is_on_floor(): _land()
			elif not in_air and clock>attack_time("leap")-.3: strike.disable()
		"wall_leap": _over_the_gate(delta)
		_: velocity.x=move_toward(velocity.x,0,2400*delta)

func _fists(delta: float) -> void:
	var blow: int=mini(2,int(clock/fist_gap))
	var since: float=clock-blow*fist_gap
	if since<delta*1.5: _face_player()
	velocity.x=facing*step_speed if since<.12 and gap()>70.0 else move_toward(velocity.x,0,3000*delta)
	if since<.07 or since>.19:
		strike.disable()
		return
	if not strike.enabled:
		Sound.play("heavy_swing",-10,1.0+.08*blow)
		if blow==2:
			shake(5.0)
			Sound.play("stone_crack",-9)
			if phase>=1: emit_hazard({"kind":"shockwave","style":"ice","at":Vector2(position.x+facing*80,floor_y),"warning":.05,"duration":1.1,"size":Vector2(40,34),"velocity":Vector2(facing*wave_speed,0)})
	melee(Vector2(52,-40) if blow<2 else Vector2(46,-34),Vector2(76,58) if blow<2 else Vector2(92,70))

func _land() -> void:
	in_air=false
	velocity.x=0.0
	clock=attack_time("leap")-.42
	shake(9.0)
	Sound.play("heavy_slam",-4,.9)
	strike.enable(Vector2(0,-26),Vector2(118,56),Vector2(facing,0))
	burst(position,Color("dfeefa"),20,280)
	for side in [-1,1]: emit_hazard({"kind":"shockwave","style":"ice","at":Vector2(position.x+side*62,floor_y),"warning":.08,"duration":1.2,"size":Vector2(40,34),"velocity":Vector2(side*wave_speed,0)})

func landing() -> Vector2:
	if action=="leap" and (state=="telegraph" or state=="attack" and in_air): return Vector2(clampf(goal_x,arena_left,arena_right),118)
	if action=="wall_leap" and state=="attack" and climb in [2,3]: return Vector2(clampf(goal_x,_left,_right),88)
	return Vector2.ZERO

## To the gate, a moment on its bars, and down on the ronin.
func _over_the_gate(delta: float) -> void:
	climb_clock+=delta
	match climb:
		1:
			velocity=Vector2.ZERO
			var t: float=minf(1.0,climb_clock/.34)
			var up:=Vector2(arena_right if wall>0 else arena_left,floor_y-cling_height)
			position=climb_from.lerp(up,t)+Vector2(0,-sin(t*PI)*46.0)
			if t>=1.0: _next_climb(2)
		2:
			velocity=Vector2.ZERO
			facing=-wall
			goal_x=player.position.x
			if climb_clock>=cling_seconds: _next_climb(3)
		3:
			if climb_clock<=delta*1.5:
				var to:=Vector2(clampf(goal_x,_left,_right),floor_y-4.0)
				velocity=(to-position).normalized()*dive_speed
				Sound.play("pounce",-6,.8)
			melee(Vector2(8,-36),Vector2(88,70))
			if climb_clock>.1 and is_on_floor():
				_next_climb(4)
				strike.disable()
				velocity.x=0.0
				shake(6.0)
				Sound.play("heavy_slam",-7)
				burst(position,Color("dfeefa"),14,230)
				clock=maxf(clock,attack_time("wall_leap")-.3)
		_: velocity.x=0.0

func _next_climb(stage: int) -> void:
	climb=stage
	climb_clock=0.0
	if stage>=3:
		arena_left=_left
		arena_right=_right

func end_attack(_name: String) -> void:
	in_air=false
	climb=0
	arena_left=_left
	arena_right=_right

func _calm() -> void:
	arena_left=_left
	arena_right=_right
	climb=0
	var r=room()
	if is_instance_valid(r) and r.has_method("set_arena_wind"): r.set_arena_wind(0.0,0.0)

func on_rest() -> void:
	super()
	_calm()
func on_phase(index: int) -> void:
	super(index)
	_calm()
func on_death() -> void: _calm()
