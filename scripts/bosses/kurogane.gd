extends SamuraiBoss
## Lord Kurogane, the Fallen Shōgun: the ronin's former master, consumed by an akuma.
## Phase 1 (100-66%): he fights like the ronin, with three-cut combinations, dash cuts, an
## Iaido draw and a guard stance that parries a careless cut and answers it. Phase 2 (66-33%):
## his katana burns; fire waves run along the floor and parts of the floor collapse. Phase 3
## (33-0%): the akuma takes him (a larger, faster demon form): a five-cut flurry, burning debris,
## and a desperation strike announced by a painted kanji that must be parried.
signal telegraph_kanji(character: String,seconds: float)
@export var dash_speed: float=820.0
@export var iaido_speed: float=1000.0
@export var desperation_damage: int=3
var flame: bool=false
var akuma: bool=false
var guard_countered: bool=false
var cut_index: int=0
var dash_target: float=0.0
var counter_left: float=0.0

func _ready() -> void:
	super()
	pre_dialogue=RoninWorld.text("kurogane_challenge")

func attacks() -> Array:
	match phase:
		0: return ["combo","dash_cut","guard","iaido","combo","guard"]
		1: return ["flame_combo","fire_wave","dash_cut","collapse","flame_combo","iaido"]
		_: return ["flurry","debris","flurry","desperation","flame_combo","debris","fire_wave"]

func telegraph_time(name: String) -> float:
	return {"combo":.45,"dash_cut":.5,"guard":.4,"iaido":.7,"flame_combo":.5,"fire_wave":.6,"collapse":.55,"flurry":.5,"debris":.55,"desperation":.8}[name]

func attack_time(name: String) -> float:
	return {"combo":.95,"dash_cut":.5,"guard":1.1,"iaido":.45,"flame_combo":.95,"fire_wave":.4,"collapse":.4,"flurry":1.2,"debris":.4,"desperation":.3}[name]

func recovery_time(name: String) -> float:
	return {"combo":.85,"dash_cut":.8,"guard":.4,"iaido":1.1,"flame_combo":.85,"fire_wave":.8,"collapse":.8,"flurry":1.0,"debris":.7,"desperation":1.6}[name]

func parryable(name: String) -> bool:
	return name in ["combo","dash_cut","iaido","flame_combo","flurry","desperation","guard"]

func heavy(name: String) -> bool: return name in ["iaido","desperation"]

func attack_sound(name: String) -> String:
	return {"combo":"katana_1","dash_cut":"dash","guard":"parry_whiff","iaido":"iaido","flame_combo":"fire_burst","fire_wave":"fire_burst",
		"collapse":"crumble","flurry":"katana_3","debris":"crumble","desperation":"kanji_slash"}[name]

func warning(name: String) -> String:
	return {"combo":"Kurogane steps in: three cuts, like your own.",
		"dash_cut":"He lowers his blade to dash through you.",
		"guard":"He raises his guard. A careless cut will be turned and answered.",
		"iaido":"He sheathes his blade. The draw will cross the summit in a heartbeat.",
		"flame_combo":"The burning blade comes in three cuts, each one throwing fire.",
		"fire_wave":"He drives the blade into the floor. Fire will run both ways.",
		"collapse":"He strikes the floor itself. It will give way beneath the mark.",
		"flurry":"The demon's blade blurs: five cuts.",
		"debris":"The keep is coming down. Watch the burning marks.",
		"desperation":"ZAN. The demon's final cut crosses the whole summit. Parry it, or fall."}[name]

func guarding() -> bool: return state=="attack" and action=="guard"

func accepts_directional_hit(direction: Vector2) -> bool:
	# In his guard stance he turns a frontal cut aside, and answers it.
	if guarding() and direction.x*facing< -.1:
		if not guard_countered:
			guard_countered=true
			counter_left=.12
			Sound.play("parry",-6)
			var r=room()
			if is_instance_valid(r) and r.get("fx")!=null: r.fx.ring(position+Vector2(facing*20,-50),Color("fff1c2"),40,.3)
			if is_instance_valid(player):
				player.velocity.x=player.facing*-240
		return false
	return true

func begin_telegraph(name: String) -> void:
	cut_index=0
	guard_countered=false
	counter_left=0.0
	if name in ["dash_cut","iaido"]:
		var side: float=signf(player.position.x-position.x) if player.position.x!=position.x else float(facing)
		facing=int(side)
		dash_target=clampf(player.position.x+side*(150 if name=="dash_cut" else 320),arena_left,arena_right)
	if name=="desperation": telegraph_kanji.emit("斬",current_telegraph())

func begin_attack(name: String) -> void:
	match name:
		"dash_cut": velocity.x=facing*dash_speed
		"iaido": velocity.x=facing*iaido_speed
		"fire_wave":
			for side in [-1,1]:
				emit_hazard({"kind":"shockwave","style":"fire","at":Vector2(position.x+side*40,floor_y),"warning":.12,"duration":1.6,"size":Vector2(48,46),"velocity":Vector2(side*330,0)})
			for k in 2:
				var x: float=clampf(player.position.x+(k*2-1)*160,arena_left,arena_right)
				emit_hazard({"kind":"fire","style":"fire","at":Vector2(x,floor_y),"warning":.6,"duration":2.2,"size":Vector2(90,26)})
		"collapse":
			var r=room()
			if is_instance_valid(r) and r.has_method("collapse_under"): r.collapse_under(player.position.x,5.0)
		"debris":
			for k in 6:
				var x: float=clampf(player.position.x+(k-2.5)*140+randf_range(-30,30),arena_left,arena_right)
				emit_hazard({"kind":"falling","style":"debris","at":Vector2(x,floor_y),"warning":.75+k*.1,"duration":.25,"size":Vector2(54,40)})
		"desperation":
			# One cut that crosses the whole summit, high enough to catch a jump, and no dash
			# passes through it: only a parry turns it. It comes from wherever he stands.
			_face_player()
			strike.pierce=true
			strike.damage=desperation_damage
			strike.enable(Vector2((arena_left+arena_right)*.5-position.x,-200),Vector2(arena_right-arena_left+400,440),Vector2(facing,0))
			var r=room()
			if is_instance_valid(r):
				r.impact.emit(9.0)
				if r.get("fx")!=null: r.fx.slash(Vector2(arena_left-200,position.y-40),Vector2(arena_right+200,position.y-40),Color("ff4a2a"),.5)

func step_attack(delta: float) -> void:
	match action:
		"combo","flame_combo":
			# Three cuts at fixed beats, each with a small step forward.
			var beats: Array=[[.05,.17],[.36,.48],[.67,.82]]
			var live: bool=false
			for i in beats.size():
				if clock>=beats[i][0] and clock<beats[i][1]:
					live=true
					if cut_index<=i:
						cut_index=i+1
						velocity.x=facing*160
						# The burning combo's last cut throws one wave of fire along the floor.
						if action=="flame_combo" and i==2:
							emit_hazard({"kind":"shockwave","style":"fire","at":Vector2(position.x+facing*60,floor_y),"warning":.05,"duration":1.0,"size":Vector2(40,36),"velocity":Vector2(facing*300,0)})
			if live: melee(Vector2(40,-38),Vector2(76,44))
			else: strike.disable()
			velocity.x=move_toward(velocity.x,0,900*delta)
		"dash_cut","iaido":
			melee(Vector2(34,-36),Vector2(72,44))
			if (facing>0 and position.x>=dash_target) or (facing<0 and position.x<=dash_target) or is_on_wall():
				velocity.x=move_toward(velocity.x,0,8000*delta)
			if clock>.06 and absf(velocity.x)<40: clock=attack_time(action)
		"guard":
			velocity.x=0
			if guard_countered:
				counter_left-=delta
				if counter_left<=0 and counter_left>-.14: melee(Vector2(38,-38),Vector2(80,44))
				elif counter_left<=-.14: strike.disable()
		"flurry":
			var beat: int=int(clock/.22)
			if beat<5 and fmod(clock,.22)<.12:
				melee(Vector2(44,-40),Vector2(90,56))
				velocity.x=facing*140
			else:
				strike.disable()
			velocity.x=move_toward(velocity.x,0,700*delta)
		_:
			velocity.x=move_toward(velocity.x,0,2400*delta)

func end_attack(name: String) -> void:
	if name=="desperation":
		strike.pierce=false
		strike.damage=1

func on_parried(by: Node) -> void:
	if action=="desperation" and state=="attack" and active:
		# The perfect answer: the demon's cut is turned and the blow comes back on him.
		strike.disable()
		end_attack(action)
		health.immune_left=0
		health.damage(4,Vector2(-facing,0))
		if not health.dead:
			state="recover"
			_enter_stagger()
		attack_announced.emit("Parried! The demon reels.")
		return
	super(by)

func step_idle(delta: float) -> void:
	_face_player()
	var gap: float=absf(player.position.x-position.x)
	var want: float=0.0
	if gap>260: want=facing*(150.0 if akuma else 110.0)
	elif gap<110: want=-facing*80.0
	velocity.x=move_toward(velocity.x,want,1200*delta)

func on_phase(index: int) -> void:
	# A heavy blow can carry him past both thresholds at once: each later phase includes the last.
	if index>=1:
		flame=true
		tempo=.92
	if index>=2 and not akuma:
		akuma=true
		tempo=.82
		# The demon form is larger: a bigger body to strike, and a bigger reach.
		var hurt: RectangleShape2D=$Hurtbox/CollisionShape2D.shape
		hurt.size=Vector2(52,96)
		$Hurtbox/CollisionShape2D.position=Vector2(0,-48)

func phase_message(index: int) -> String:
	return "The akuma tears free of his armour. The demon is all that is left." if index==2 else profile.phase_message

func on_death() -> void:
	var r=room()
	if is_instance_valid(r) and r.has_method("restore_floor"): r.restore_floor()
	strike.pierce=false

## What each attack is good for (SamuraiBoss.attack_weight() picks with it).
func attack_tags(name: String) -> Array:
	return {"combo":["close","eyes"],"dash_cut":["reach"],"guard":["close","counter"],"iaido":["reach"],"flame_combo":["close","area","eyes"],"fire_wave":["area","ranged","opener"],"collapse":["area","opener"],"flurry":["close","eyes"],"debris":["area","anti_air","opener"],"desperation":["reach","finisher"]}.get(name,[])
