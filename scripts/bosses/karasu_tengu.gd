extends SamuraiBoss
## Karasu-Tengu, the Crow of the Peak (mini-boss): a crow-headed mountain goblin with a feather
## fan. He throws fans of feathers (parried, they fly back and shame him), dives at the ronin's
## spot and lands within reach, and raises a gale with his fan that drives the ronin back while
## a gust runs along the ground. Below half health the gale brings a rain of feathers, and a dive
## does not end where it lands: he crouches, and skims along the ground with his wings spread.
@export var hover_height: float=140.0
@export var dive_speed: float=720.0
@export var feather_speed: float=430.0
## The pass along the ground: how long he crouches before it, how fast it is.
@export var crouch_seconds: float=.42
@export var skim_speed: float=560.0
var dive_target:=Vector2.ZERO
var grounded: bool=false
## Seconds since he landed from a dive.
var landed_for: float=0.0

func flying() -> bool: return true

## Fans thrown in this attack.
var fans: int=0

func _ready() -> void:
	super()
	collision_mask=0

func _physics_process(delta: float) -> void:
	super(delta)
	position.y=clampf(position.y,floor_y-300.0,floor_y-4.0)

func attacks() -> Array:
	if phase==0: return ["feathers","dive","gust","feathers","dive"]
	return ["storm","dive","feathers","gust","dive","storm"]

func telegraph_time(name: String) -> float:
	return {"feathers":.55,"dive":.65,"gust":.6,"storm":.65}[name]

func attack_time(name: String) -> float:
	if name=="dive" and phase>=1: return 1.4
	return {"feathers":.3,"dive":1.1,"gust":.5,"storm":.6}[name]

func recovery_time(name: String) -> float:
	return {"feathers":.45,"dive":1.0,"gust":.4,"storm":.6}[name]

func parryable(name: String) -> bool:
	return name=="dive"

func heavy(name: String) -> bool: return name=="dive"

func attack_sound(name: String) -> String:
	return {"feathers":"kunai","dive":"dash","gust":"blizzard","storm":"blizzard"}[name]

func warning(name: String) -> String:
	return {"feathers":"He spreads a fan of feathers. Parry one and it flies back at him.",
		"dive":"He folds his wings to dive. Step aside: he will land within reach." if phase==0 else "He dives, and he will not stay down. Jump over what follows.",
		"gust":"He raises his fan. The gale will drive you back; jump the gust on the ground.",
		"storm":"A storm of feathers. Leave the marks and lean into the wind."}[name]

func begin_telegraph(name: String) -> void:
	if name=="dive": dive_target=Vector2(clampf(player.position.x,arena_left,arena_right),floor_y-6)

func step_telegraph(delta: float) -> void:
	# He rises a little before a dive, hangs still before anything else.
	velocity=Vector2(0,-50.0 if action=="dive" else 0.0)

func begin_attack(name: String) -> void:
	grounded=false
	landed_for=0.0
	match name:
		"feathers":
			fans=1
			_throw_fan([-.18,0.0,.18])
		"dive":
			velocity=(dive_target-position).normalized()*dive_speed
		"gust","storm":
			var push: float=150.0*(signf(player.position.x-position.x) if absf(player.position.x-position.x)>4 else float(facing))
			var r=room()
			if is_instance_valid(r) and r.has_method("set_arena_wind"): r.set_arena_wind(push,1.6)
			emit_hazard({"kind":"shockwave","style":"wind","at":Vector2(position.x+signf(push)*30,floor_y),"warning":.1,"duration":1.6,"size":Vector2(44,30),"velocity":Vector2(signf(push)*300,0)})
			if name=="storm":
				for k in 6:
					var x: float=clampf(player.position.x+(k-2.5)*120+randf_range(-20,20),arena_left,arena_right)
					emit_hazard({"kind":"falling","style":"feather","at":Vector2(x,floor_y),"warning":.75+k*.08,"duration":.22,"size":Vector2(26,40)})

## A fan of feathers from his wing toward the ronin.
func _throw_fan(spreads: Array) -> void:
	var from: Vector2=position+Vector2(facing*16,-34)
	var aim: Vector2=(player.position+Vector2(0,-24)-from).normalized()
	for spread: float in spreads:
		emit_hazard({"kind":"kunai","style":"feather","at":from,"warning":0.0,"duration":1.5,"size":Vector2(22,10),"velocity":aim.rotated(spread)*feather_speed,"parryable":true})

func step_attack(delta: float) -> void:
	# Once he is wounded, two more feathers follow the first three, at wherever the ronin went.
	if action=="feathers" and phase>=1 and fans==1 and clock>=.24:
		fans=2
		_face_player()
		_throw_fan([-.09,.09])
	match action:
		"dive":
			if not grounded:
				melee(Vector2(0,-30),Vector2(60,54))
				if position.y>=floor_y-8 or position.distance_to(dive_target)<16:
					grounded=true
					velocity=Vector2.ZERO
					position.y=floor_y-4
					strike.disable()
					var r=room()
					if is_instance_valid(r) and r.get("fx")!=null: r.fx.dust(position,0,7,1.1)
			else:
				landed_for+=delta
				velocity=Vector2.ZERO
				if phase==0: return
				if landed_for<crouch_seconds:
					if landed_for<=delta*1.5: Sound.play("blade_warn",-10,1.2)
					if landed_for<crouch_seconds*.7: _face_player()
				elif landed_for<crouch_seconds+.45:
					strike.damage=RoninPath.blow(false,Progress.path())
					velocity.x=facing*skim_speed
					melee(Vector2(16,-22),Vector2(66,40))
				else: strike.disable()
		_:
			velocity=velocity.lerp(Vector2.ZERO,minf(1.0,delta*6))

func step_recover(_delta: float) -> void:
	# Inside a string he is back in the air at once; after the last dive he stays on the ground.
	velocity=Vector2(0,-climb_speed if string_left>0 and not in_position() else 0.0)

func in_position() -> bool: return position.y<=floor_y-hover_height*.85

func step_idle(delta: float) -> void:
	_face_player()
	hover_to(Vector2(clampf(player.position.x-facing*200,arena_left,arena_right),floor_y-hover_height+sin(age*2.2)*12),190.0,delta)

func on_phase(index: int) -> void:
	if index==1: tempo=.88

func on_death() -> void:
	var r=room()
	if is_instance_valid(r) and r.has_method("set_arena_wind"): r.set_arena_wind(0.0,0.0)

## The gale drops with his fan.
func on_rest() -> void: on_death()

## What each attack is good for (SamuraiBoss.attack_weight() picks with it).
func attack_tags(name: String) -> Array:
	return {"feathers":["ranged"],"dive":["reach"],"gust":["area","opener"],"storm":["area","anti_air","opener"]}.get(name,[])
