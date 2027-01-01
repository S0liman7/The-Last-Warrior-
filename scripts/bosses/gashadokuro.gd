extends NightYokai
## Gashadokuro, the hunger of the unburied: a skeleton as high as a gate, made of everybody who fell
## in this field. Bone hands come out of the ground from the outside to the inside, two rows of ribs
## close like a gate (too high to jump: dash through them), skulls rain down where the ronin runs, and
## its own skull drops on him from above; there it is stuck for a moment, and can be cut. It falls
## apart, and puts itself together again beside him. Below half its health it stands higher, and
## everything comes in greater numbers.
@export var walk_speed: float=70.0
@export var hands: int=6
@export var hand_step: float=106.0
@export var hand_warning: float=.42
@export var hand_gap: float=.13
@export var ribs_distance: float=215.0
@export var ribs_speed: float=280.0
@export var ribs_warning: float=.5
@export var skulls: int=6
@export var skull_gap: float=.2
@export var skull_warning: float=.62
## Its own skull: how long it hangs still above the mark, how long it stays in the ground (seconds).
@export var lock_seconds: float=.2
@export var stuck_seconds: float=.55
## How far from the ronin its bones come together again (px).
@export var rise_distance: float=135.0
## Its skull, from its feet (px, in the direction it looks).
var skull:=Vector2(20,-124)
var goal_x: float=0.0
var stuck: bool=false
var fallen_skulls: int=0
## The skull as a second place to cut.
var jaw: CollisionShape2D

func _init() -> void:
	timing={"hands":Vector3(.55,1.1,.9),"bite":Vector3(.75,.85,.9),"ribs":Vector3(.6,1.2,.9),"skulls":Vector3(.55,1.5,.9),"fall_apart":Vector3(.42,.5,0.0),"gather":Vector3(.7,.7,1.0)}

func moves() -> Dictionary: return {
	"hands":{"words":"Hands come out of the graves, from far to near. Stand between them!","sound":"bone_rattle","tags":["area","ranged"]},
	"bite":{"words":"Its skull rises over you. Get out from under its teeth, then cut!","sound":"bone_rattle","tags":["close","reach","counter"],"heavy":true},
	"ribs":{"words":"Ribs close like a gate. They are too high to jump: dash!","sound":"bone_rattle","tags":["close","area"]},
	"skulls":{"words":"It shakes the dead loose. Keep running.","sound":"bone_rattle","tags":["ranged","anti_air"]},
	"fall_apart":{"words":"It falls to pieces. That is not the end of it.","sound":"bone_rattle","tags":["reach","opener"]},
	"gather":{"words":"The bones come together beside you. Move!","sound":"bone_rattle","tags":["area"],"parry":true}}

func attacks() -> Array:
	if phase==0: return ["hands","bite","ribs","skulls","fall_apart","gather","bite"]
	return ["fall_apart","gather","ribs","hands","bite","skulls","ribs"]

func chains() -> Dictionary: return {"fall_apart":"gather"}

func _ready() -> void:
	super()
	jaw=more_to_cut(Vector2(66,54))

func _physics_process(delta: float) -> void:
	super(delta)
	if state in ["idle","staggered","recover","phase_shift","intro","dying"] and not stuck: _skull_home(delta)
	jaw.position=Vector2(facing*skull.x,skull.y+16.0)

## The skull floats back over its neck; in the opening it lies before its ribs.
func _skull_home(delta: float) -> void:
	var home:=Vector2(20,-124-14*phase)
	if resting or state in ["staggered","dying"]: home=Vector2(58,-32)
	skull=skull.lerp(home+Vector2(0,sin(age*1.6)*3.0),minf(1.0,delta*6.0))

func step_idle(delta: float) -> void: keep_distance(150.0,330.0,walk_speed,delta)

func begin_telegraph(name: String) -> void:
	stuck=false
	if name=="bite": goal_x=player.position.x
	elif name=="gather":
		# Beside him, on the side with more room.
		var side: float=1.0 if player.position.x<(arena_left+arena_right)*.5 else -1.0
		position=Vector2(clampf(player.position.x+side*rise_distance,arena_left,arena_right),floor_y)
		_face_player()

func step_telegraph(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	match action:
		"bite":
			if current_telegraph()-clock>lock_seconds: goal_x=clampf(player.position.x,arena_left-60.0,arena_right+60.0)
			skull=skull.lerp(Vector2((goal_x-position.x)*facing,-232),minf(1.0,delta*10.0))
		_: skull=skull.lerp(Vector2(20,-130-14*phase),minf(1.0,delta*8.0))

func begin_attack(name: String) -> void:
	fallen_skulls=0
	match name:
		"hands":
			var count: int=hands+phase*2
			for k in count:
				# From the far marks to the near ones, left and right in turn.
				var far: float=(count/2-k/2)-.5
				var side: float=1.0 if k%2 else -1.0
				var x: float=player.position.x+side*far*hand_step
				if has_room(x): emit_hazard({"kind":"hand","style":"bone","at":on_floor_at(x),"warning":hand_warning+k*hand_gap,"duration":.42,"size":Vector2(50,100)})
		"ribs":
			for side in [-1,1]: emit_hazard({"kind":"rank","style":"ribs","at":Vector2(player.position.x+side*ribs_distance,floor_y),"warning":ribs_warning,"duration":ribs_distance/ribs_speed-.05,"size":Vector2(38,150),"velocity":Vector2(-side*ribs_speed,0)})
			if phase>=1: emit_hazard({"kind":"falling","style":"skull","at":on_floor_at(player.position.x),"warning":1.05,"duration":.2,"size":Vector2(54,50)})
		"gather":
			come_back()
			shake(6.0)
			burst(position+Vector2(0,-40),identity().vfx,20,280)

func step_attack(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	match action:
		"bite": _bite(delta)
		"skulls":
			var count: int=skulls+phase*2
			if fallen_skulls<count and clock>=fallen_skulls*skull_gap:
				# Every second one falls where he is going.
				var lead: float=player.velocity.x*.45 if fallen_skulls%2 else 0.0
				emit_hazard({"kind":"falling","style":"skull","at":on_floor_at(player.position.x+lead),"warning":skull_warning,"duration":.2,"size":Vector2(54,50)})
				fallen_skulls+=1
		"gather":
			if clock>.05 and clock<.26: melee(Vector2(14,-66),Vector2(150,132))
			else: strike.disable()

func _bite(delta: float) -> void:
	var down:=Vector2((goal_x-position.x)*facing,-26)
	if clock<.1:
		skull=skull.lerp(down,minf(1.0,delta*32.0))
		return
	if not stuck:
		stuck=true
		skull=down
		shake(9.0)
		Sound.play("heavy_slam",-4,.8)
		burst(Vector2(goal_x,floor_y),Color("e6dcc4"),18,280)
		if phase>=1: for side in [-1,1]: emit_hazard({"kind":"shockwave","style":"shadow","at":Vector2(goal_x+side*56,floor_y),"warning":.1,"duration":1.0,"size":Vector2(38,32),"velocity":Vector2(side*330.0,0)})
	if clock<.26: strike.enable(Vector2(down.x*facing,-34),Vector2(92,72),Vector2(facing,0))
	else: strike.disable()

func landing() -> Vector2:
	return Vector2(goal_x,92) if action=="bite" and (state=="telegraph" or state=="attack" and not stuck) else Vector2.ZERO

func end_attack(name: String) -> void:
	if name=="bite": extra_recovery+=stuck_seconds
	if name=="fall_apart" and state=="attack": go_away()

func step_recover(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	if stuck and clock>stuck_seconds:
		stuck=false
		extra_recovery=0.0

func on_rest() -> void:
	super()
	stuck=false
func on_phase(index: int) -> void:
	super(index)
	stuck=false
