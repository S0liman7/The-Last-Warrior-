extends SamuraiBoss
## Yukiko, the Frost Onna-musha: Kurogane's finest general, armoured in ice, wielding a naginata.
## Phase 1: long sweeping spins, lines of ice spikes that race along the floor, and a freezing
## breath (a frozen ronin moves slowly). Phase 2 (half health): a blizzard that pushes toward
## the arena edge, ice pillars that rise as temporary platforms and walls, and ice naginata that
## fall from the sky. Her ice armour turns most of an ordinary cut; an Iaido Strike shatters it
## and every blow lands in full until it grows back.
const PILLAR:=preload("res://scripts/bosses/ice_pillar.gd")
@export var armor_regrow: float=7.0
@export var spin_speed: float=230.0
var armored: bool=true
var armor_left: float=0.0
var chip: float=0.0
var pillars: Array=[]

func attacks() -> Array:
	if phase==0: return ["spin","ice_spikes","frost_breath","spin","ice_spikes","frost_breath"]
	return ["blizzard","pillars","naginata_rain","spin","frost_breath","ice_spikes","naginata_rain"]

func telegraph_time(name: String) -> float:
	return {"spin":.6,"ice_spikes":.7,"frost_breath":.65,"blizzard":.55,"pillars":.6,"naginata_rain":.7}[name]

func attack_time(name: String) -> float:
	return {"spin":.8,"ice_spikes":.95,"frost_breath":1.0,"blizzard":.4,"pillars":.5,"naginata_rain":.6}[name]

func recovery_time(name: String) -> float:
	return {"spin":.75,"ice_spikes":.8,"frost_breath":.85,"blizzard":.45,"pillars":.55,"naginata_rain":.8}[name]

func parryable(name: String) -> bool:
	return name=="spin"

## In the second half she puts her whole weight into the spin.
func heavy(name: String) -> bool: return name=="spin" and phase>0

func attack_sound(name: String) -> String:
	return {"spin":"blade_swing","ice_spikes":"stone_crack","frost_breath":"freeze","blizzard":"blizzard","pillars":"stone_crack","naginata_rain":"blade_warn"}[name]

func warning(name: String) -> String:
	return {"spin":"Yukiko sets the naginata turning. Parry the spin or stay beyond its reach.",
		"ice_spikes":"She plants the blade: a line of ice will race along the floor toward you.",
		"frost_breath":"She draws breath. The cold will slow you; stay out of it.",
		"blizzard":"The blizzard rises. It will push you toward the edge.",
		"pillars":"The ice shifts beneath the marks. Pillars will rise there.",
		"naginata_rain":"Ice blades gather above. Leave the marks."}[name]

func adjust_damage(hit: HitData) -> float:
	# The ice armour: the Iaido Strike shatters it; ordinary cuts only chip it.
	if hit.guard_break and armored:
		armored=false
		armor_left=armor_regrow
		Sound.play("stone_crack",-2,1.3)
		attack_announced.emit("The ice armour shatters! Every blow lands now.")
		var r=room()
		if is_instance_valid(r) and r.get("fx")!=null: r.fx.burst(position+Vector2(0,-50),Color("cfe9fb"),18,240)
		return hit.damage
	if not armored: return hit.damage
	chip+=hit.damage*.34
	var whole: int=int(chip)
	chip-=whole
	return whole

func _physics_process(delta: float) -> void:
	if not armored and active:
		armor_left-=delta
		if armor_left<=0:
			armored=true
			attack_announced.emit("Her ice armour grows back.")
	super(delta)

func begin_attack(name: String) -> void:
	match name:
		"spin":
			velocity.x=facing*spin_speed
		"ice_spikes":
			# The line races from her blade to the wall behind the ronin.
			for k in 16:
				var x: float=position.x+facing*(70+k*82)
				if x<arena_left-40 or x>arena_right+40: break
				emit_hazard({"kind":"spikes","style":"ice","at":Vector2(x,floor_y),"warning":.22+k*.08,"duration":.3,"size":Vector2(62,46)})
		"frost_breath":
			emit_hazard({"kind":"breath","at":position+Vector2(facing*170,-50),"anchor":Vector2(170,-50),"warning":0.0,"duration":1.0,"size":Vector2(300,90),"chill":2.6})
		"blizzard":
			# The wind drives the ronin away from her, toward the edge, where ice beds rise.
			var r=room()
			var push: float=-140.0 if player.position.x<position.x else 140.0
			if is_instance_valid(r) and r.has_method("set_arena_wind"): r.set_arena_wind(push,5.0)
			for x in [400.0,1664.0]:
				emit_hazard({"kind":"spikes","style":"ice","at":Vector2(x,floor_y),"warning":.6,"duration":4.6,"size":Vector2(72,46)})
		"pillars":
			for offset in [-210.0,40.0,250.0]:
				var x: float=clampf(player.position.x+offset,arena_left,arena_right)
				var pillar:=AnimatableBody2D.new()
				pillar.set_script(PILLAR)
				pillar.position=Vector2(x,floor_y)
				room().add_child(pillar)
				pillars.append(pillar)
		"naginata_rain":
			for k in 6:
				var x: float=clampf(player.position.x+(k-2.5)*120+randf_range(-20,20),arena_left,arena_right)
				emit_hazard({"kind":"falling","style":"naginata","at":Vector2(x,floor_y),"warning":.7+k*.09,"duration":.22,"size":Vector2(30,46)})

func step_attack(delta: float) -> void:
	match action:
		"spin":
			velocity.x=move_toward(velocity.x,0,180*delta)
			melee(Vector2(0,-40),Vector2(270,52))
		_:
			velocity.x=move_toward(velocity.x,0,2400*delta)

func step_idle(delta: float) -> void:
	_face_player()
	var gap: float=absf(player.position.x-position.x)
	var want: float=0.0
	if gap>360: want=facing*110.0
	elif gap<140: want=-facing*90.0
	velocity.x=move_toward(velocity.x,want,900*delta)

func on_phase(index: int) -> void:
	if index==1: tempo=.86

func on_death() -> void:
	for pillar in pillars:
		if is_instance_valid(pillar): pillar.sink()
	pillars.clear()
	var r=room()
	if is_instance_valid(r) and r.has_method("set_arena_wind"): r.set_arena_wind(0.0,0.0)

## The storm rests when she does: the wind drops and the pillars sink.
func on_rest() -> void: on_death()

func abort_encounter() -> void:
	super()
	on_death()

## What each attack is good for (SamuraiBoss.attack_weight() picks with it).
func attack_tags(name: String) -> Array:
	return {"spin":["close","counter"],"ice_spikes":["reach","area"],"frost_breath":["ranged"],"blizzard":["area","finisher","opener"],"pillars":["area","anti_air","finisher","opener"],"naginata_rain":["ranged","area","opener"]}.get(name,[])
