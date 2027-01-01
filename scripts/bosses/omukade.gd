extends NightYokai
## Ōmukade, the mountain's hundred legs: a centipede as long as a hall. It dives into the earth and
## breaks out under the ronin's feet (the ground shows where it is), races along the floor, spits
## venom that stays where it falls, shakes stones from the roof, and closes two loops of its body around
## him. Below half its health its race comes back from the wall, and stones follow it out of the earth.
@export var dig_speed: float=430.0
## Before it breaks out it holds still for this long (seconds): the last moment to leave the mark.
@export var lock_seconds: float=.3
@export var race_speed: float=640.0
@export var venom_drops: int=3
@export var venom_flight: float=.8
@export var puddle_seconds: float=1.7
@export var rocks: int=5
## The two loops of its body: how far from him they rise, and how fast they close in.
@export var coil_distance: float=205.0
@export var coil_speed: float=255.0
var way: int=1
var turned: bool=false
## Where its long back lies: a cut there counts as well.
var back: CollisionShape2D

func _init() -> void:
	timing={"burrow":Vector3(.42,.42,0.0),"burst":Vector3(.75,.8,1.0),"race":Vector3(.55,1.9,.9),"venom":Vector3(.5,.6,.9),"rockfall":Vector3(.55,.8,.9),"coil":Vector3(.6,1.2,.9)}

func moves() -> Dictionary: return {
	"burrow":{"words":"It goes into the earth. Watch the ground, not the beast!","sound":"crumble","tags":["reach","opener"]},
	"burst":{"words":"The earth swells under your feet. Get off it!","sound":"stone_crack","tags":["area"],"heavy":true},
	"race":{"words":"A hundred legs begin to drum. Jump, or parry its jaws.","sound":"wolf_growl","tags":["reach","counter"],"parry":true},
	"venom":{"words":"Its jaws drip. The venom stays where it falls.","sound":"water_splash","tags":["ranged"]},
	"rockfall":{"words":"It beats the walls of the pit. Stones come loose!","sound":"stone_crack","tags":["area","anti_air"]},
	"coil":{"words":"It winds itself around you. Dash through its body, or leap over it!","sound":"crumble","tags":["close","area"]}}

func attacks() -> Array:
	if phase==0: return ["race","venom","coil","burrow","burst","rockfall","race"]
	return ["burrow","burst","coil","race","venom","rockfall","race"]

func chains() -> Dictionary: return {"burrow":"burst"}

func _ready() -> void:
	super()
	back=more_to_cut(Vector2(124,26))

func _physics_process(delta: float) -> void:
	super(delta)
	back.position=Vector2(-facing*96,-13)
	back.set_deferred("disabled",vanished or action in ["burrow","burst"] and state=="attack")

func step_idle(delta: float) -> void: keep_distance(140.0,300.0,150.0,delta)

func step_telegraph(delta: float) -> void:
	if action!="burst" or not vanished:
		velocity.x=move_toward(velocity.x,0,2400*delta)
		return
	# Under the ground it follows him, then it holds still.
	var left: float=current_telegraph()-clock
	var away: float=player.position.x-position.x
	velocity.x=clampf(away*9.0,-dig_speed,dig_speed) if left>lock_seconds else 0.0
	if fmod(clock,.12)<delta: burst(Vector2(position.x,floor_y),Color("7a5a3c"),3,90)

func begin_attack(name: String) -> void:
	match name:
		"burst":
			come_back()
			velocity.x=0.0
			strike.enable(Vector2(0,-74),Vector2(62,150),Vector2(facing,0))
			shake(7.0)
			burst(Vector2(position.x,floor_y),Color("7a5a3c"),20,280)
			if phase>=1: _stones(3,.55)
		"race":
			way=facing
			turned=false
			_run()
		"venom":
			for k in venom_drops+phase:
				var side: float=(k+1)/2*(1.0 if k%2 else -1.0)
				var x: float=player.position.x+side*118.0
				if has_room(x): emit_hazard({"kind":"lob","style":"venom","at":position+Vector2(facing*30,-70),"to":on_floor_at(x),"warning":k*.09,"duration":venom_flight,"size":Vector2(22,22),"splash":66.0,"splash_height":34.0,"stays":puddle_seconds})
		"rockfall":
			shake(6.0)
			_stones(rocks+phase*2,.6)
		"coil":
			for side in [-1,1]: emit_hazard({"kind":"rank","style":"coil","at":Vector2(player.position.x+side*coil_distance,floor_y),"warning":.5,"duration":coil_distance/coil_speed-.04,"size":Vector2(34,58),"velocity":Vector2(-side*coil_speed,0)})

func _run() -> void:
	strike.disable()
	strike.enable(Vector2(16,-23),Vector2(88,44),Vector2(way,0))

func _stones(count: int,warning: float) -> void:
	for k in count:
		var side: float=(k+1)/2*(1.0 if k%2 else -1.0)
		var x: float=player.position.x+side*124.0+randf_range(-14,14)
		if has_room(x): emit_hazard({"kind":"falling","style":"rock","at":on_floor_at(x),"warning":warning+k*.09,"duration":.2,"size":Vector2(50,50)})

func step_attack(delta: float) -> void:
	match action:
		"race":
			velocity.x=way*race_speed
			if fmod(clock,.1)<delta: burst(Vector2(position.x-way*60,floor_y),Color("7a5a3c"),2,80)
			if position.x>arena_left+4.0 and way<0 or position.x<arena_right-4.0 and way>0: return
			shake(5.0)
			Sound.play("stone_crack",-9)
			if phase>=1 and not turned:
				turned=true
				way=-way
				facing=way
				_run()
			else: clock=attack_time("race")
		"burst":
			velocity.x=0.0
			if clock>.34: strike.disable()
		_: velocity.x=move_toward(velocity.x,0,2400*delta)

func landing() -> Vector2: return Vector2(position.x,72) if action=="burst" and vanished else Vector2.ZERO

func end_attack(name: String) -> void:
	if name=="burrow" and state=="attack": go_away()
