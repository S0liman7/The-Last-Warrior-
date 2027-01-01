extends SamuraiBoss
## Wanyūdō, the Burning Wheel (mini-boss): a flaming ox-cart wheel with a demon's face in its
## hub. It rolls across the yard leaving fire behind; it cannot turn sharp, so if it smashes into
## the wall it topples, stunned. It bounces toward the ronin with fiery landings and bursts into a
## ring of flame. Below half health it rolls faster and fireballs fall from the smoke.
@export var roll_speed: float=600.0
@export var hop_speed: float=520.0
var hops: int=0
var hop_clock: float=0.0
var airborne_hop: bool=false
var fire_clock: float=0.0
## Rotation of the rim and spokes (the face in the hub stays upright).
var spin: float=0.0

func attacks() -> Array:
	if phase==0: return ["roll","bounce","flame_ring","roll","bounce"]
	return ["inferno","roll","bounce","flame_ring","roll"]

func telegraph_time(name: String) -> float:
	return {"roll":.6,"bounce":.55,"flame_ring":.6,"inferno":.65}[name]

func attack_time(name: String) -> float:
	return {"roll":2.6,"bounce":2.7,"flame_ring":.4,"inferno":.6}[name]

func recovery_time(name: String) -> float:
	return {"roll":.8,"bounce":.9,"flame_ring":.8,"inferno":.8}[name]

func parryable(name: String) -> bool:
	return name=="roll"

func heavy(name: String) -> bool: return name=="roll"

func attack_sound(name: String) -> String:
	return {"roll":"heavy_swing","bounce":"pounce","flame_ring":"fire_burst","inferno":"fire_burst"}[name]

func warning(name: String) -> String:
	return {"roll":"It rocks back to roll. Jump it, or let it hit the wall.",
		"bounce":"It gathers itself to bounce at you. Each landing throws fire.",
		"flame_ring":"Its flames swell: a ring of fire is coming.",
		"inferno":"The smoke above glows. Fireballs will fall on the marks."}[name]

func begin_telegraph(_name: String) -> void:
	_face_player()

func step_telegraph(delta: float) -> void:
	velocity.x=move_toward(velocity.x,-facing*30.0,600*delta)

func begin_attack(name: String) -> void:
	hops=0
	hop_clock=0.0
	airborne_hop=false
	fire_clock=0.0
	match name:
		"roll":
			velocity.x=facing*roll_speed*(1.15 if phase>=1 else 1.0)
		"flame_ring":
			var center: Vector2=position+Vector2(0,-36)
			emit_hazard({"kind":"blast","style":"fire","at":center,"warning":.1,"duration":.25,"size":Vector2(110,110)})
			for k in 8:
				emit_hazard({"kind":"wisp","at":center,"warning":.12,"duration":1.5,"size":Vector2(18,18),"velocity":Vector2.from_angle(-PI+k*PI/7)*140})
		"inferno":
			for k in 6:
				var x: float=clampf(player.position.x+(k-2.5)*130+randf_range(-24,24),arena_left,arena_right)
				emit_hazard({"kind":"falling","style":"fireball","at":Vector2(x,floor_y),"warning":.75+k*.1,"duration":.25,"size":Vector2(40,40)})

func step_attack(delta: float) -> void:
	match action:
		"roll":
			velocity.x=facing*roll_speed*(1.15 if phase>=1 else 1.0)
			melee(Vector2(0,-38),Vector2(70,76))
			fire_clock+=delta
			if fire_clock>=.25:
				fire_clock=0.0
				emit_hazard({"kind":"fire","style":"fire","at":Vector2(position.x-facing*30,floor_y),"warning":.05,"duration":1.4,"size":Vector2(50,22)})
			var at_wall: bool=(facing>0 and position.x>=arena_right-1) or (facing<0 and position.x<=arena_left+1) or is_on_wall()
			if at_wall and clock>.1:
				# It cannot turn sharp: it smashes into the wall and topples.
				strike.disable()
				velocity.x=-facing*120
				var r=room()
				if is_instance_valid(r):
					r.impact.emit(7.0)
					if r.get("fx")!=null: r.fx.burst(position+Vector2(facing*30,-36),Color("ffb46c"),16,240)
				Sound.play("heavy_slam",-4)
				_enter_stagger()
				attack_announced.emit("The wheel smashes into the wall and topples. Strike!")
		"bounce":
			hop_clock+=delta
			if is_on_floor() and airborne_hop:
				# A fiery landing: low flames run both ways.
				airborne_hop=false
				strike.disable()
				for side in [-1,1]:
					emit_hazard({"kind":"shockwave","style":"fire","at":Vector2(position.x+side*30,floor_y),"warning":.05,"duration":.9,"size":Vector2(40,28),"velocity":Vector2(side*260,0)})
				Sound.play("stone_land",-8)
			if is_on_floor() and not airborne_hop and hops<3 and hop_clock>=.12:
				hops+=1
				hop_clock=0.0
				airborne_hop=true
				_face_player()
				velocity=Vector2(clampf((player.position.x-position.x)/.55,-420,420),-hop_speed)
			if airborne_hop and velocity.y>0: melee(Vector2(0,-36),Vector2(70,70))
		_:
			velocity.x=move_toward(velocity.x,0,1800*delta)

func step_idle(delta: float) -> void:
	_face_player()
	velocity.x=move_toward(velocity.x,facing*60.0,600*delta)

func _process(delta: float) -> void:
	spin+=velocity.x*delta/34.0

func on_phase(index: int) -> void:
	if index==1: tempo=.85

## What each attack is good for (SamuraiBoss.attack_weight() picks with it).
func attack_tags(name: String) -> Array:
	return {"roll":["reach","area","eyes"],"bounce":["reach","anti_air"],"flame_ring":["close","area"],"inferno":["area","finisher","opener"]}.get(name,[])
