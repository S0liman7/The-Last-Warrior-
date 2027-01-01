extends SamuraiBoss
## Kagemaru, the Bamboo Shadow. A ninja in Kurogane's service.
## Phase 1: a spread of three kunai, a dash slash across the clearing, and a vanish into the
## bamboo that brings him out behind the ronin. Phase 2 (half health): five kunai instead of three,
## two shadow clones (only the real one casts a ground shadow) and smoke bombs that hide the clearing.
const CLONE:=preload("res://scripts/bosses/shadow_clone.gd")
@export var kunai_speed: float=430.0
@export var dash_speed: float=900.0
var dash_target: float=0.0
var clones: Array=[]

func attacks() -> Array:
	if phase==0: return ["kunai","dash_slash","vanish","ambush","kunai","dash_slash"]
	return ["clones","kunai","smoke","dash_slash","vanish","ambush","kunai"]

func telegraph_time(name: String) -> float:
	return {"kunai":.55,"dash_slash":.62,"vanish":.45,"ambush":.45,"clones":.6,"smoke":.5}[name]

func attack_time(name: String) -> float:
	return {"kunai":.35,"dash_slash":.55,"vanish":.6,"ambush":.25,"clones":.4,"smoke":.3}[name]

func recovery_time(name: String) -> float:
	# The vanish chains straight into the ambush; the rest leave an opening.
	return {"kunai":.8,"dash_slash":1.05,"vanish":0.0,"ambush":1.0,"clones":.7,"smoke":.6}[name]

func parryable(name: String) -> bool:
	return name in ["dash_slash","ambush"]

## His dash is a lesson at first; once he fights in earnest it costs two seals.
func heavy(name: String) -> bool: return name=="dash_slash" and phase>0

func attack_sound(name: String) -> String:
	return {"kunai":"kunai","dash_slash":"dash","vanish":"smoke","ambush":"katana_2","clones":"smoke","smoke":"smoke"}[name]

func warning(name: String) -> String:
	return {"kunai":"Kagemaru fans his kunai. Parry one back, or slip between them.",
		"dash_slash":"He sinks low, blade back: the dash will cross the whole clearing.",
		"vanish":"Smoke! He is gone into the bamboo.",
		"ambush":"Behind you! The blade is already rising.",
		"clones":"He splits into shadows. Only the real Kagemaru casts a shadow on the ground.",
		"smoke":"Smoke bombs scatter across the clearing."}[name]

func begin_telegraph(name: String) -> void:
	if name=="dash_slash":
		# The dash commits to the far side of the ronin, past him.
		var side: float=signf(player.position.x-position.x) if player.position.x!=position.x else float(facing)
		dash_target=clampf(player.position.x+side*260,arena_left,arena_right)
		facing=int(side)
	if name=="ambush": _face_player()

func step_telegraph(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)

func begin_attack(name: String) -> void:
	match name:
		"kunai":
			var from: Vector2=position+Vector2(facing*18,-38)
			var aim: Vector2=(player.position+Vector2(0,-28)-from).normalized()
			for spread: float in ([-.36,-.18,0.0,.18,.36] if phase>0 else [-.2,0.0,.2]):
				emit_hazard({"kind":"kunai","at":from,"warning":0.0,"duration":1.4,"size":Vector2(18,8),"velocity":aim.rotated(spread)*kunai_speed,"parryable":true})
		"dash_slash":
			velocity.x=facing*dash_speed
		"vanish":
			vanished=true
			_set_hurt(false)
			emit_hazard({"kind":"smoke","at":position+Vector2(0,-30),"warning":0.0,"duration":.7,"size":Vector2(90,70)})
		"ambush":
			# A short lunge, so the cut still reaches a ronin who stepped away.
			_face_player()
			velocity.x=facing*420
			melee(Vector2(32,-30),Vector2(68,40))
		"clones":
			_spawn_clones()
		"smoke":
			for k in 3:
				var x: float=clampf(player.position.x+(k-1)*220+randf_range(-40,40),arena_left,arena_right)
				emit_hazard({"kind":"smoke","at":Vector2(x,floor_y-60),"warning":0.0,"duration":4.0,"size":Vector2(230,170)})

func step_attack(delta: float) -> void:
	match action:
		"dash_slash":
			melee(Vector2(30,-28),Vector2(64,40))
			if (facing>0 and position.x>=dash_target) or (facing<0 and position.x<=dash_target) or is_on_wall():
				velocity.x=move_toward(velocity.x,0,6000*delta)
			if clock>.08 and absf(velocity.x)<40: clock=attack_time(action)
		"vanish":
			velocity=Vector2.ZERO if flying() else Vector2(0,velocity.y)
			if clock>=.5 and vanished:
				# Out of the bamboo, behind the ronin.
				var behind: float=player.position.x-player.facing*95
				if behind<arena_left or behind>arena_right: behind=player.position.x+player.facing*95
				position.x=clampf(behind,arena_left,arena_right)
				vanished=false
				_set_hurt(true)
				_face_player()
				emit_hazard({"kind":"smoke","at":position+Vector2(0,-30),"warning":0.0,"duration":.5,"size":Vector2(80,60)})
		"ambush":
			velocity.x=move_toward(velocity.x,0,1800*delta)
		_:
			velocity.x=move_toward(velocity.x,0,3000*delta)

func end_attack(name: String) -> void:
	if name=="vanish" and vanished:
		vanished=false
		_set_hurt(true)

func step_idle(delta: float) -> void:
	_face_player()
	# He keeps a striking distance, drifting away when the ronin crowds him.
	var gap: float=absf(player.position.x-position.x)
	var want: float=0.0
	if gap<150: want=-facing*120.0
	elif gap>420: want=facing*120.0
	velocity.x=move_toward(velocity.x,want,1200*delta)

func _spawn_clones() -> void:
	for clone in clones:
		if is_instance_valid(clone): clone.vanish()
	clones.clear()
	for side in [-1,1]:
		var clone:=Node2D.new()
		clone.set_script(CLONE)
		clone.master=self
		clone.position=Vector2(clampf(player.position.x+side*230,arena_left,arena_right),floor_y)
		clone.facing=-side
		room().add_child(clone)
		clones.append(clone)
	Sound.play("ghost_wail",-12,1.4)

func on_phase(index: int) -> void:
	if index==1: tempo=.9

func on_death() -> void:
	for clone in clones:
		if is_instance_valid(clone): clone.vanish()
	clones.clear()

## Out of breath, he cannot keep his shadows.
func on_rest() -> void: on_death()

func abort_encounter() -> void:
	super()
	on_death()

## What each attack is good for (SamuraiBoss.attack_weight() picks with it).
func attack_tags(name: String) -> Array:
	return {"kunai":["ranged"],"dash_slash":["reach"],"vanish":["reach","counter"],"clones":["ranged","area","finisher","opener"],"smoke":["area","opener"]}.get(name,[])

## Attacks that follow another at once.
func chains() -> Dictionary:
	return {"vanish":"ambush"}
