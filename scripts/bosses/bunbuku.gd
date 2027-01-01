extends NightYokai
## Bunbuku, the kettle that walked off: a tanuki in an iron tea kettle. He rolls across the clearing
## and the wall sends him back, he blows steam, throws his lid (it comes back to him), and comes down
## bottom first. Pressed hard he shuts himself in: then every blow rings, and the ring strikes whoever
## stands near. Below half his health the fire under him burns again, and his rolls leave flames.
@export var roll_speed: float=600.0
## How often the walls send his roll back (once more in the second phase).
@export var bounces: int=1
@export var lid_speed: float=660.0
@export var jump_speed: float=660.0
@export var wave_speed: float=340.0
## The ring of his iron: its warning (seconds) and how wide it carries (px).
@export var ring_warning: float=.4
@export var ring_width: float=200.0
@export var flame_seconds: float=.8
var way: int=1
var bounced: int=0
var goal_x: float=0.0
var in_air: bool=false
## Shut in: iron on every side. One ring for each time he hides.
var shut: bool=false
var rang: bool=false
var flame_clock: float=0.0

func _init() -> void:
	timing={"roll":Vector3(.62,1.7,.9),"steam":Vector3(.5,.62,.9),"lid":Vector3(.46,.55,.8),"drop":Vector3(.6,1.15,1.0),"hide":Vector3(.42,.95,0.0),"scald":Vector3(.58,.6,1.0)}

func moves() -> Dictionary: return {
	"roll":{"words":"He tucks himself in and begins to spin. Jump the kettle, or turn it.","sound":"kettle_ring","tags":["reach"],"parry":true},
	"steam":{"words":"The spout hisses: hot steam, right in front of him.","sound":"smoke","tags":["close","counter","eyes"]},
	"lid":{"words":"He weighs the lid in his paw. It will come back to him.","sound":"kunai","tags":["ranged"]},
	"drop":{"words":"He crouches under his kettle. Stay out from under it!","sound":"jump","tags":["area"],"heavy":true},
	"hide":{"words":"The lid snaps shut. Iron rings: keep your blade still.","sound":"gate_close","tags":["close","counter","opener"]},
	"scald":{"words":"The lid begins to rattle. Get away from the kettle!","sound":"smoke","tags":["area"]}}

func attacks() -> Array:
	if phase==0: return ["roll","lid","steam","drop","hide","scald","roll","steam"]
	return ["roll","drop","lid","steam","roll","hide","scald","drop"]

## What comes out of a kettle that was shut: steam, on both sides.
func chains() -> Dictionary: return {"hide":"scald"}

func step_idle(delta: float) -> void: keep_distance(120.0,280.0,125.0,delta)

func begin_telegraph(name: String) -> void:
	shut=name=="scald" and shut
	if name=="drop": goal_x=player.position.x

func step_telegraph(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	if action=="drop": goal_x=player.position.x

func begin_attack(name: String) -> void:
	match name:
		"roll":
			way=facing
			bounced=0
			flame_clock=0.0
			_roll_on()
		"steam": _blow_steam(1.0)
		"lid": emit_hazard({"kind":"disc","style":"lid","at":position+Vector2(facing*26,-36),"warning":0.0,"velocity":Vector2(facing*lid_speed,0),"turn":.55,"size":Vector2(42,18),"returned":26.0})
		"drop":
			in_air=true
			velocity.y=-jump_speed
			velocity.x=clampf((clampf(goal_x,arena_left,arena_right)-position.x)/(2.0*jump_speed/1450.0),-900.0,900.0)
		"hide":
			shut=true
			rang=false
			Sound.play("kettle_ring",-14,1.4)
		"scald":
			shut=false
			_blow_steam(1.0)
			_blow_steam(-1.0)

func _roll_on() -> void:
	strike.disable()
	strike.enable(Vector2(0,-28),Vector2(58,54),Vector2(way,0))

func _blow_steam(side: float) -> void:
	var from:=Vector2(108*side,-34)
	emit_hazard({"kind":"gust","style":"steam","at":position+from*Vector2(facing,1),"anchor":from,"warning":0.0,"duration":.5,"size":Vector2(150,78)})

func step_attack(delta: float) -> void:
	match action:
		"roll": _roll(delta)
		"drop":
			if in_air and velocity.y>0.0 and not strike.enabled: strike.enable(Vector2(0,-14),Vector2(64,40),Vector2(facing,0))
			if in_air and clock>.2 and is_on_floor(): _land()
			elif not in_air and clock>attack_time("drop")-.55: strike.disable()
		_: velocity.x=move_toward(velocity.x,0,2400*delta)

func _roll(delta: float) -> void:
	velocity.x=way*roll_speed*(1.0+.12*phase)
	var at_wall: bool=position.x<=arena_left+4.0 if way<0 else position.x>=arena_right-4.0
	if phase>=1:
		# The fire is back under the kettle, and it leaves its trace.
		flame_clock-=delta
		if flame_clock<=0.0:
			flame_clock=.24
			emit_hazard({"kind":"fire","style":"fire","at":Vector2(position.x-way*30,floor_y),"warning":.22,"duration":flame_seconds,"size":Vector2(44,30)})
	if not at_wall: return
	shake(4.0)
	Sound.play("kettle_ring",-9,1.0+.12*bounced)
	burst(position+Vector2(way*24,-28),spark_colour(),10,200)
	if bounced<bounces+phase:
		bounced+=1
		way=-way
		facing=way
		_roll_on()
	else: clock=attack_time("roll")

func _land() -> void:
	in_air=false
	velocity.x=0.0
	clock=attack_time("drop")-.6
	shake(8.0)
	Sound.play("heavy_slam",-5)
	Sound.play("kettle_ring",-10,.8)
	strike.enable(Vector2(0,-20),Vector2(92,44),Vector2(facing,0))
	burst(position,Color("d8c0a0"),16,240)
	for side in [-1,1]: emit_hazard({"kind":"shockwave","style":"","at":Vector2(position.x+side*52,floor_y),"warning":.08,"duration":.95,"size":Vector2(38,32),"velocity":Vector2(side*wave_speed,0)})

func end_attack(name: String) -> void:
	in_air=false
	if name=="roll": velocity.x=-way*120.0
	if name!="hide": shut=false

## A parried roll: he bounces off the blade and lands on his back.
func on_parried(by: Node) -> void:
	var rolling: bool=action=="roll" and state=="attack"
	super(by)
	if rolling: velocity.x=-way*260.0

func accepts_directional_hit(_direction: Vector2) -> bool:
	if not shut: return true
	Sound.play("kettle_ring",-6)
	ring(position+Vector2(0,-30),spark_colour(),46,.25)
	if not rang:
		rang=true
		attack_announced.emit("The iron rings. Get back!")
		emit_hazard({"kind":"blast","style":"toll","at":position+Vector2(0,-32),"warning":ring_warning,"duration":.16,"size":Vector2(ring_width,120)})
	return false

func on_phase(index: int) -> void:
	super(index)
	shut=false
func on_rest() -> void:
	super()
	shut=false
func on_death() -> void: shut=false
func abort_encounter() -> void:
	super()
	shut=false
