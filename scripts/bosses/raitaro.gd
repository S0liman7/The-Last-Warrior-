extends NightYokai
## Raitarō, the child of thunder: a small storm god on a cloud that he stole from his father. He beats
## his drums, and with every beat a bolt falls where the ronin stands. He dives with his whole cloud (a
## parry throws him off it), sends lightning through the floor so that only the air is safe, lets a
## ball of lightning run, and rides across the terrace with bolts falling behind him. Below half his
## health the storm beats longer, and the floor is charged twice.
@export var beats: int=4
@export var beats_later: int=6
@export var beat_seconds: float=.32
@export var bolt_warning: float=.58
@export var bolt_width: float=52.0
@export var dive_speed: float=860.0
## One ball more in the storm; `ball_gap` seconds between two of them.
@export var balls: int=2
@export var ball_speed: float=330.0
@export var ball_gap: float=.62
@export var ride_speed: float=520.0
## Between two bolts of his ride (seconds): the marks leave room for one man between them.
@export var ride_gap: float=.22
## The charged floor: how long its sparks warn, how long it burns, when the second charge follows.
@export var charge_warning: float=.55
@export var charge_seconds: float=.24
@export var second_charge: float=.85
## How much longer he lies there when a parry has thrown him off his cloud (seconds).
@export var fall_seconds: float=.6
var beaten: int=0
var way: int=1
var dive_to:=Vector2.ZERO
var grounded: bool=false

func _init() -> void:
	timing={"drums":Vector3(.5,1.4,.7),"dive":Vector3(.6,1.1,1.0),"ground":Vector3(.66,.7,.9),"ball":Vector3(.5,.5,.8),"ride":Vector3(.55,2.6,.8)}

func moves() -> Dictionary: return {
	"drums":{"words":"He beats his drums. A bolt falls with every beat: keep moving.","sound":"drum","tags":["ranged"]},
	"dive":{"words":"He pulls up his cloud to dive. Step aside, or parry him off it.","sound":"dash","tags":["close","reach","counter"],"parry":true},
	"ground":{"words":"Sparks creep along the floor. Jump when they join!","sound":"thunder","tags":["area"]},
	"ball":{"words":"Balls of lightning run along the floor. Jump over every one.","sound":"fire_burst","tags":["ranged"]},
	"ride":{"words":"He rides over your head. Stand between the marks he leaves.","sound":"dash","tags":["area","finisher"]}}

func attacks() -> Array:
	if phase==0: return ["drums","dive","ball","ground","dive","ride","drums"]
	return ["ride","dive","drums","ground","ball","dive","drums"]

func attack_time(name: String) -> float:
	if name=="drums" and phase>=1: return super(name)+(beats_later-beats)*beat_seconds
	if name=="ground" and phase>=1: return super(name)+second_charge
	return super(name)

func _ready() -> void:
	super()
	collision_mask=0

func _physics_process(delta: float) -> void:
	super(delta)
	position.y=clampf(position.y,floor_y-300.0,floor_y-4.0)

func step_idle(delta: float) -> void:
	_face_player()
	hover_to(Vector2(clampf(player.position.x-facing*190,arena_left,arena_right),floor_y-profile.hover+sin(age*2.4)*10),200.0,delta)

func step_recover(_delta: float) -> void:
	velocity=Vector2(0,-climb_speed if string_left>0 and not in_position() else 0.0)

func in_position() -> bool: return position.y<=floor_y-profile.hover*.85

func begin_telegraph(name: String) -> void:
	if name=="ride": way=1 if position.x<(arena_left+arena_right)*.5 else -1

func step_telegraph(delta: float) -> void:
	# Up a little before he dives; back a little before he rides; still before anything else.
	var goal:=Vector2.ZERO
	if action=="dive": goal=Vector2(0,-46)
	elif action=="ride":
		facing=way
		goal=Vector2(-way*70,-20)
	velocity=velocity.lerp(goal,minf(1.0,delta*8.0))
	if action=="dive" and clock<current_telegraph()-.12:
		_face_player()
		dive_to=Vector2(clampf(player.position.x,arena_left,arena_right),floor_y-5)

func begin_attack(name: String) -> void:
	beaten=0
	grounded=false
	match name:
		"dive": velocity=(dive_to-position).normalized()*dive_speed
		"ground":
			_bolt(position.x,.05)
			_charge(charge_warning)
			if phase>=1: _charge(charge_warning+second_charge)
		"ball":
			for k in balls+phase:
				emit_hazard({"kind":"rank","style":"ball","at":Vector2(position.x+facing*20,floor_y),"warning":.34+k*ball_gap,"duration":3.2,"size":Vector2(40,40),"velocity":Vector2(facing*ball_speed,0)})

func _bolt(x: float,seconds: float=-1.0) -> void:
	emit_hazard({"kind":"bolt","style":"thunder","at":on_floor_at(x),"warning":seconds if seconds>=0.0 else bolt_warning,"duration":.16,"size":Vector2(bolt_width,360)})

func _charge(seconds: float) -> void:
	emit_hazard({"kind":"current","style":"thunder","at":Vector2((arena_left+arena_right)*.5,floor_y),"warning":seconds,"duration":charge_seconds,"size":Vector2(arena_right-arena_left+190.0,30)})

func step_attack(delta: float) -> void:
	match action:
		"drums":
			velocity=velocity.lerp(Vector2.ZERO,minf(1.0,delta*6.0))
			var count: int=beats if phase==0 else beats_later
			if beaten<count and clock>=beaten*beat_seconds:
				beaten+=1
				_face_player()
				# He plays ahead of whoever runs in a straight line.
				_bolt(player.position.x+clampf(player.velocity.x,-260.0,260.0)*(.3 if beaten%2==0 else 0.0))
				Sound.play("drum",-7,.9+.08*beaten)
		"dive":
			if grounded: return
			melee(Vector2(0,-28),Vector2(66,58))
			if position.y>=floor_y-8.0 or position.distance_to(dive_to)<18.0: _crash()
		"ride":
			velocity=Vector2(way*ride_speed,(floor_y-profile.hover-position.y)*3.0)
			if clock>=beaten*ride_gap:
				beaten+=1
				_bolt(position.x)
			if way>0 and position.x>=arena_right-6.0 or way<0 and position.x<=arena_left+6.0: clock=attack_time("ride")
		_: velocity=velocity.lerp(Vector2.ZERO,minf(1.0,delta*6.0))

## The cloud hits the floor. In the storm of the second phase two bolts follow it down.
func _crash() -> void:
	grounded=true
	velocity=Vector2.ZERO
	position.y=floor_y-5.0
	strike.disable()
	clock=maxf(clock,attack_time("dive")-.45)
	shake(4.0)
	Sound.play("heavy_slam",-10,1.3)
	burst(position,identity().palette[4],14,220)
	if phase>=1: for side in [-1,1]: if has_room(position.x+side*104.0): _bolt(position.x+side*104.0,.4)

## Thrown off his cloud he needs a while to climb back on.
func on_parried(by: Node) -> void:
	var diving: bool=action=="dive" and state=="attack"
	super(by)
	if diving: extra_recovery+=fall_seconds
