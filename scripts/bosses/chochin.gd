extends SamuraiBoss
## Lady Chōchin, the Lantern Bride. A ghost bride who floats above the pier.
## Phase 1: lanterns that burst into fire wisps, long hair-whip lunges, and teleports between
## the pier's lantern posts. Phase 2 (half health): the pier goes dark, lit only by lanterns;
## she possesses one of three hanging lanterns. The right one flickers unevenly: strike it to
## drive her out (she reels, open). A wrong one bursts into fire.
const LANTERN:=preload("res://scripts/bosses/bride_lantern.gd")
@export var lantern_posts: Array[float]=[620.0,950.0,1280.0]
@export var hover_height: float=150.0
@export var whip_speed: float=560.0
var lanterns: Array=[]
var possessed: Node=null
var lunge_to: float=0.0
var teleport_to: float=0.0
var spit_clock: float=0.0

func flying() -> bool: return true

func _ready() -> void:
	super()
	# A ghost: she drifts through the pier's walkways instead of colliding with them.
	collision_mask=0

func _physics_process(delta: float) -> void:
	super(delta)
	position.y=clampf(position.y,floor_y-280.0,floor_y-24.0)

func attack_sound(name: String) -> String:
	return {"lantern_burst":"fire_burst","hair_whip":"blade_swing","teleport":"ghost_dive","possess":"ghost_wail"}[name]

func attacks() -> Array:
	if phase==0: return ["lantern_burst","hair_whip","teleport","lantern_burst","hair_whip"]
	return ["possess","lantern_burst","hair_whip","possess","teleport","hair_whip"]

func telegraph_time(name: String) -> float:
	return {"lantern_burst":.6,"hair_whip":.55,"teleport":.5,"possess":.65}[name]

func attack_time(name: String) -> float:
	return {"lantern_burst":.35,"hair_whip":.5,"teleport":.35,"possess":8.0}[name]

func recovery_time(name: String) -> float:
	return {"lantern_burst":.8,"hair_whip":1.0,"teleport":.35,"possess":.6}[name]

func parryable(name: String) -> bool:
	return name=="hair_whip"

func heavy(name: String) -> bool: return name=="hair_whip"

func warning(name: String) -> String:
	return {"lantern_burst":"Her lanterns swell. Leave the rings before they burst into wisps.",
		"hair_whip":"Her hair rises like a whip. Parry the lunge.",
		"teleport":"She fades toward another lantern post.",
		"possess":"She hides in a lantern. The true one flickers differently. Strike it."}[name]

func begin_telegraph(name: String) -> void:
	if name=="hair_whip": lunge_to=clampf(player.position.x,arena_left,arena_right)
	if name=="teleport":
		var choices: Array=lantern_posts.filter(func(x: float) -> bool: return absf(x-position.x)>80)
		teleport_to=choices[pattern_index%choices.size()] if not choices.is_empty() else lantern_posts[0]

func step_telegraph(delta: float) -> void:
	velocity=velocity.lerp(Vector2.ZERO,minf(1.0,delta*6))

func begin_attack(name: String) -> void:
	spit_clock=0.0
	match name:
		"lantern_burst":
			# Three lanterns drop around the ronin and burst; their wisps rise and drift apart.
			for k in 3:
				var at:=Vector2(clampf(player.position.x+(k-1)*210,arena_left,arena_right),floor_y-40)
				emit_hazard({"kind":"blast","style":"fire","at":at,"warning":.7,"duration":.25,"size":Vector2(88,88)})
				for w in 3:
					var dir:=Vector2.from_angle(-PI*.3-w*PI*.2)
					emit_hazard({"kind":"wisp","at":at+Vector2(0,-20),"warning":.72,"duration":1.6,"size":Vector2(18,18),"velocity":dir*115})
		"hair_whip":
			velocity=Vector2(signf(lunge_to-position.x)*whip_speed,(player.position.y-50-position.y)*2)
		"teleport":
			vanished=true
			_set_hurt(false)
		"possess":
			if lanterns.is_empty(): _hang_lanterns()
			possessed=lanterns[(pattern_index*7+3)%lanterns.size()]
			for lantern in lanterns: lantern.possessed=lantern==possessed
			vanished=true
			_set_hurt(false)
			Sound.play("ghost_wail",-6)

func step_attack(delta: float) -> void:
	match action:
		"hair_whip":
			melee(Vector2(70,-34),Vector2(150,26))
			if absf(position.x-lunge_to)<30 or is_on_wall(): velocity=velocity.lerp(Vector2.ZERO,minf(1.0,delta*10))
		"teleport":
			velocity=Vector2.ZERO
			if vanished and clock>=.25:
				position=Vector2(teleport_to,floor_y-hover_height)
				vanished=false
				_set_hurt(true)
				_face_player()
		"possess":
			if possessed==null:
				clock=attack_time(action)
				return
			spit_clock+=delta
			if spit_clock>=2.2:
				# The possessed lantern spits a wisp at the ronin.
				spit_clock=0.0
				var from: Vector2=possessed.global_position
				emit_hazard({"kind":"wisp","at":from,"warning":.4,"duration":2.0,"size":Vector2(18,18),"velocity":(player.position+Vector2(0,-30)-from).normalized()*170})
		_:
			velocity=velocity.lerp(Vector2.ZERO,minf(1.0,delta*4))

func end_attack(name: String) -> void:
	if name=="possess" and possessed!=null:
		# Not found in time: she leaves the lantern by herself.
		_leave(possessed,false)
	if name=="teleport" and vanished:
		vanished=false
		_set_hurt(true)

func expel(lantern: Node) -> void:
	# The right lantern was struck: she is torn out of it, hurt and reeling.
	if lantern!=possessed: return
	_leave(lantern,true)
	health.immune_left=0
	health.damage(3,Vector2.ZERO)
	if not health.dead:
		state="recover"
		_enter_stagger()

func _leave(lantern: Node,forced: bool) -> void:
	possessed=null
	for l in lanterns: l.possessed=false
	position=lantern.global_position+Vector2(0,60)
	vanished=false
	_set_hurt(true)
	if forced: Sound.play("parry_stun",-4)

func step_idle(delta: float) -> void:
	_face_player()
	hover_to(Vector2(clampf(player.position.x-facing*170,arena_left,arena_right),floor_y-hover_height+sin(age*1.6)*14),140.0,delta)

func step_recover(delta: float) -> void:
	velocity=velocity.lerp(Vector2.ZERO,minf(1.0,delta*4))

func _hang_lanterns() -> void:
	for x in lantern_posts:
		var lantern:=Node2D.new()
		lantern.set_script(LANTERN)
		lantern.bride=self
		# Low enough for a jumping cut to reach.
		lantern.position=Vector2(x,floor_y-140)
		room().add_child(lantern)
		lanterns.append(lantern)

func on_phase(index: int) -> void:
	if index==1:
		_hang_lanterns()
		var r=room()
		if is_instance_valid(r) and r.has_method("set_darkness"): r.set_darkness(true)

func _clear_phase_two() -> void:
	for lantern in lanterns:
		if is_instance_valid(lantern): lantern.queue_free()
	lanterns.clear()
	possessed=null
	var r=room()
	if is_instance_valid(r) and r.has_method("set_darkness"): r.set_darkness(false)

func on_death() -> void:
	_clear_phase_two()

func abort_encounter() -> void:
	super()
	_clear_phase_two()

## What each attack is good for (SamuraiBoss.attack_weight() picks with it).
func attack_tags(name: String) -> Array:
	return {"lantern_burst":["ranged","area","anti_air"],"hair_whip":["close","reach"],"teleport":["reach","opener"],"possess":["area","finisher","opener"]}.get(name,[])
