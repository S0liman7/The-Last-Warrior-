extends SamuraiBoss
## Karasu-Tengu, the Crow of the Peak (mini-boss): a crow-headed mountain goblin with a feather
## fan. He throws fans of feathers (parried, they fly back and shame him), dives at the ronin's
## spot and lands within reach, and raises a gale with his fan that drives the ronin back while
## a gust runs along the ground. Below half health the gale brings a rain of feathers.
@export var hover_height: float=140.0
@export var dive_speed: float=720.0
@export var feather_speed: float=400.0
var dive_target:=Vector2.ZERO
var grounded: bool=false

func flying() -> bool: return true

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
	return {"feathers":.3,"dive":1.1,"gust":.5,"storm":.6}[name]

func recovery_time(name: String) -> float:
	return {"feathers":.7,"dive":1.2,"gust":.7,"storm":.9}[name]

func parryable(name: String) -> bool:
	return name=="dive"

func attack_sound(name: String) -> String:
	return {"feathers":"kunai","dive":"dash","gust":"blizzard","storm":"blizzard"}[name]

func warning(name: String) -> String:
	return {"feathers":"He spreads a fan of feathers. Parry one and it flies back at him.",
		"dive":"He folds his wings to dive. Step aside: he will land within reach.",
		"gust":"He raises his fan. The gale will drive you back; jump the gust on the ground.",
		"storm":"A storm of feathers. Leave the marks and lean into the wind."}[name]

func begin_telegraph(name: String) -> void:
	if name=="dive": dive_target=Vector2(clampf(player.position.x,arena_left,arena_right),floor_y-6)

func step_telegraph(delta: float) -> void:
	# He rises a little before a dive, hangs still before anything else.
	velocity=Vector2(0,-50.0 if action=="dive" else 0.0)

func begin_attack(name: String) -> void:
	grounded=false
	match name:
		"feathers":
			var from: Vector2=position+Vector2(facing*16,-34)
			var aim: Vector2=(player.position+Vector2(0,-24)-from).normalized()
			for spread in [-.18,0.0,.18]:
				emit_hazard({"kind":"kunai","style":"feather","at":from,"warning":0.0,"duration":1.5,"size":Vector2(22,10),"velocity":aim.rotated(spread)*feather_speed,"parryable":true})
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

func step_attack(delta: float) -> void:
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
				velocity=Vector2.ZERO
		_:
			velocity=velocity.lerp(Vector2.ZERO,minf(1.0,delta*6))

func step_recover(delta: float) -> void:
	velocity.x=0
	if action=="dive":
		# On the ground for a moment, then back into the air.
		velocity.y=-130.0 if clock>.7 else 0.0
	else:
		velocity.y=move_toward(velocity.y,0,600*delta)

func step_idle(delta: float) -> void:
	_face_player()
	var goal:=Vector2(clampf(player.position.x-facing*200,arena_left,arena_right),floor_y-hover_height+sin(age*2.2)*12)
	velocity=velocity.lerp((goal-position).limit_length(190.0),minf(1.0,delta*3))

func on_phase(index: int) -> void:
	if index==1: tempo=.88

func on_death() -> void:
	var r=room()
	if is_instance_valid(r) and r.has_method("set_arena_wind"): r.set_arena_wind(0.0,0.0)

## What each attack is good for (SamuraiBoss.attack_weight() picks with it).
func attack_tags(name: String) -> Array:
	return {"feathers":["ranged"],"dive":["reach"],"gust":["area"],"storm":["area","anti_air"]}.get(name,[])
