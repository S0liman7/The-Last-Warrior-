extends NightYokai
## Umibōzu, the monk of the black sea: a shape as big as a boat. He is slow, but his arms are as long
## as the water: a hand follows the ronin and falls on him, the other sweeps the floor, waves run up
## the beach, two palms clap together around him, and the undertow drags him along while hands rise.
## The hand that has struck lies there for a moment: whoever cuts it, cuts the monk. Below half his
## health the second hand follows the first, and every wave has a sister.
@export var walk_speed: float=80.0
## The hand over the ronin's head stops following this long before it falls (seconds).
@export var lock_seconds: float=.2
## From the first hand to the second one (seconds): it hangs over him, stands still, and falls.
@export var second_hand: float=.66
@export var splash_speed: float=310.0
@export var sweep_reach: float=400.0
## When he is angry the arm lies still this long (seconds), and then it sweeps out again.
@export var sweep_back: float=.3
@export var wave_speed: float=350.0
@export var second_wave: float=.8
@export var palm_distance: float=152.0
@export var palm_warning: float=.62
@export var pull_strength: float=105.0
@export var hands: int=4
@export var hand_gap: float=.3
## Where his striking hand is (px from his feet, in the direction he looks), for the blow and the drawing.
var hand:=Vector2(66,-10)
var goal_x: float=0.0
var blows: int=0
var fallen: bool=false
var risen: int=0
## The hand as a second place to cut.
var wrist: CollisionShape2D

func _init() -> void:
	timing={"slam":Vector3(.72,.62,.9),"sweep":Vector3(.6,.7,.9),"wave":Vector3(.6,.7,.9),"sink":Vector3(.45,.5,0.0),"clap":Vector3(.45,1.05,.9),"pull":Vector3(.55,1.6,.9)}

func moves() -> Dictionary: return {
	"slam":{"words":"His hand hangs over your head. Run, and cut it when it lies there!","sound":"water_surge","tags":["close","reach"],"heavy":true},
	"sweep":{"words":"He lays his arm on the water. Jump it when it comes, or parry it.","sound":"water_surge","tags":["close","counter"],"parry":true},
	"wave":{"words":"The sea stands up. Dash through it, or climb out of it.","sound":"water_surge","tags":["ranged"]},
	"sink":{"words":"He sinks. Do not look for him: look at the water.","sound":"water_splash","tags":["reach","opener"]},
	"clap":{"words":"Two palms rise around you. Dash out from between them!","sound":"water_surge","tags":["area"]},
	"pull":{"words":"The undertow! Walk against it, and off the marks.","sound":"water_surge","tags":["area","ranged"]}}

func attacks() -> Array:
	if phase==0: return ["slam","wave","sweep","sink","clap","pull","slam"]
	return ["slam","sink","clap","wave","sweep","pull","slam"]

func chains() -> Dictionary: return {"sink":"clap"}

func attack_time(name: String) -> float:
	match name:
		"slam": return super(name)+second_hand
		"sweep": return super(name)+(sweep_back+.42 if phase>=1 else 0.0)
	return super(name)

func _ready() -> void:
	super()
	wrist=more_to_cut(Vector2(74,44))

func _physics_process(delta: float) -> void:
	super(delta)
	var lies: bool=fallen and not vanished and state in ["attack","recover"] and not resting
	wrist.position=Vector2(facing*hand.x,-20) if lies else Vector2(0,-60)
	if not action in ["slam","sweep"] or not state in ["telegraph","attack","recover"]: fallen=false

func step_idle(delta: float) -> void: keep_distance(130.0,300.0,walk_speed,delta)

func begin_telegraph(name: String) -> void:
	fallen=false
	if name=="slam": goal_x=player.position.x

func step_telegraph(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	match action:
		"slam":
			if current_telegraph()-clock>lock_seconds: goal_x=clampf(player.position.x,arena_left-60.0,arena_right+60.0)
			_reach_for(Vector2((goal_x-position.x)*facing,-186.0),delta)
		"sweep": _reach_for(Vector2(sweep_reach,-18.0),delta)
		_: _reach_for(Vector2(70,-34),delta)

func _reach_for(goal: Vector2,delta: float) -> void: hand=hand.lerp(goal,minf(1.0,delta*13.0))

func begin_attack(name: String) -> void:
	blows=1
	risen=0
	match name:
		"wave":
			for k in 1+phase: emit_hazard({"kind":"wave","style":"sea","at":Vector2(position.x+facing*(70+k*0),floor_y),"warning":.22+k*second_wave,"duration":4.0,"size":Vector2(66,84),"velocity":Vector2(facing*wave_speed,0)})
		"clap":
			# He comes up again where there is room, far enough away to watch.
			var side: float=1.0 if player.position.x<(arena_left+arena_right)*.5 else -1.0
			position.x=clampf(player.position.x+side*330.0,arena_left,arena_right)
			come_back()
			_face_player()
			for way in [-1,1]: emit_hazard({"kind":"rank","style":"palm","at":Vector2(player.position.x+way*palm_distance,floor_y),"warning":palm_warning,"duration":.19,"size":Vector2(44,92),"velocity":Vector2(-way*palm_distance/.19,0)})
		"pull":
			var r=room()
			if is_instance_valid(r) and r.has_method("set_arena_wind"): r.set_arena_wind(signf(position.x-player.position.x)*pull_strength,attack_time("pull"))

func step_attack(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	match action:
		"slam": _slam(delta)
		"sweep":
			var along: float=clampf((clock-.08)/.42,0,1)
			var out: float=clampf((clock-.5-sweep_back)/.42,0,1) if phase>=1 else 0.0
			hand=Vector2(lerpf(sweep_reach,34.0,along-out),-18)
			if along>0.0 and along<1.0 or out>0.0 and out<1.0:
				if out>0.0 and not strike.enabled: Sound.play("water_surge",-10,1.2)
				melee(hand+Vector2(0,-4),Vector2(62,38))
			else: strike.disable()
			fallen=along>=1.0 and out<=0.0
		"pull":
			_reach_for(Vector2(52,-120),delta)
			if risen<hands+phase*2 and clock>=risen*hand_gap*(1.0-.15*phase):
				risen+=1
				emit_hazard({"kind":"hand","style":"sea","at":on_floor_at(player.position.x+(risen%3-1)*24.0),"warning":.6,"duration":.4,"size":Vector2(52,92)})
		_: _reach_for(Vector2(66,-10),delta)

## The hand falls and lies there, and the other one follows. When he is angry, the water runs away from
## the place where they fell.
func _slam(delta: float) -> void:
	var since: float=clock-(blows-1)*second_hand
	if since<0.0:
		# The second one hangs over him as the first one did.
		if since<-lock_seconds: goal_x=clampf(player.position.x,arena_left-60.0,arena_right+60.0)
		_reach_for(Vector2((goal_x-position.x)*facing,-186.0),delta)
	elif since<.09: hand=hand.lerp(Vector2((goal_x-position.x)*facing,-14),minf(1.0,delta*34.0))
	elif since<.24:
		if not fallen:
			fallen=true
			hand=Vector2((goal_x-position.x)*facing,-14)
			shake(8.0)
			Sound.play("heavy_slam",-5,.85)
			Sound.play("water_splash",-8)
			burst(Vector2(goal_x,floor_y),Color("cfe6f4"),18,260)
			if phase>=1:
				for side in [-1,1]: emit_hazard({"kind":"shockwave","style":"water","at":Vector2(goal_x+side*56,floor_y),"warning":.1,"duration":.8,"size":Vector2(34,30),"velocity":Vector2(side*splash_speed,0)})
		strike.enable(Vector2(hand.x*facing,-30),Vector2(86,62),Vector2(facing,0))
	else: strike.disable()
	if blows<2 and since>.27:
		blows+=1
		fallen=false
		strike.disable()

func landing() -> Vector2:
	var hangs: bool=state=="telegraph" or state=="attack" and clock<(blows-1)*second_hand+.09
	return Vector2(goal_x,86) if action=="slam" and hangs and state in ["telegraph","attack"] else Vector2.ZERO

func end_attack(name: String) -> void:
	if name=="sink" and state=="attack": go_away()

func _calm() -> void:
	var r=room()
	if is_instance_valid(r) and r.has_method("set_arena_wind"): r.set_arena_wind(0.0,0.0)

func step_recover(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	if clock>.5: fallen=false
	if not fallen: _reach_for(Vector2(66,-10),delta)

func on_rest() -> void:
	super()
	_calm()
func on_death() -> void: _calm()
