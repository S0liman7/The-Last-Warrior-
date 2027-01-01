extends SamuraiBoss
## The Kappa, the River Imp (mini-boss): a turtle-shelled water imp with a dish of water on its
## head. It spits water, lunges to grab, and dives into its pool to burst out beneath the ronin
## (a water spout marks the spot first). Parry its grab and it bows: the water spills from its
## dish and it is helpless for a long moment, the old way to beat a kappa. Below half health,
## geysers rise from marked spots.
@export var pool_x: float=1020.0
@export var grab_speed: float=560.0
@export var spit_speed: float=360.0
var emerge_x: float=0.0
## True while it bows with an empty dish after a parried grab.
var spilled: bool=false

func _ready() -> void:
	super()
	# (The water in the hollow of its head is spilt: it reels longer than the others.)
	stagger_time=3.4

func attacks() -> Array:
	if phase==0: return ["spit","submerge","emerge","grab","spit","submerge","emerge","grab"]
	return ["geyser","submerge","emerge","grab","spit","geyser","grab"]

func telegraph_time(name: String) -> float:
	return {"spit":.5,"submerge":.4,"emerge":.6,"grab":.55,"geyser":.6}[name]

func attack_time(name: String) -> float:
	return {"spit":.3,"submerge":.55,"emerge":.6,"grab":.5,"geyser":.5}[name]

func recovery_time(name: String) -> float:
	# Into the pool and straight back out: the dive chains into the emergence.
	return {"spit":.7,"submerge":0.0,"emerge":1.0,"grab":1.0,"geyser":.8}[name]

func parryable(name: String) -> bool:
	return name in ["grab","emerge"]

func heavy(name: String) -> bool: return name=="grab"

func attack_sound(name: String) -> String:
	return {"spit":"projectile","submerge":"water_splash","emerge":"water_surge","grab":"pounce","geyser":"water_surge"}[name]

func warning(name: String) -> String:
	return {"spit":"Its cheeks fill with pond water.",
		"submerge":"It leaps for its pool!",
		"emerge":"Ripples under your feet: it is coming up beneath you. Move!",
		"grab":"It crouches to grab you. Parry it, and it will bow.",
		"geyser":"The pool boils. Geysers will burst from the marks."}[name]

func begin_telegraph(name: String) -> void:
	spilled=false
	if vanished and name!="emerge":
		# Surfaces at the pool before doing anything else.
		vanished=false
		_set_hurt(true)
		position.x=pool_x
	match name:
		"emerge":
			emerge_x=clampf(player.position.x,arena_left,arena_right)
			# The spout itself is the warning, and the blow.
			emit_hazard({"kind":"spikes","style":"water","at":Vector2(emerge_x,floor_y),"warning":current_telegraph(),"duration":.35,"size":Vector2(70,64),"parryable":true})
		"grab": _face_player()

func step_telegraph(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)

func begin_attack(name: String) -> void:
	match name:
		"spit":
			var from: Vector2=position+Vector2(facing*16,-26)
			var aim: Vector2=(player.position+Vector2(0,-24)-from).normalized()
			emit_hazard({"kind":"kunai","style":"water","at":from,"warning":0.0,"duration":1.5,"size":Vector2(16,16),"velocity":aim*spit_speed,"parryable":true})
		"submerge":
			velocity=Vector2(clampf((pool_x-position.x)/.5,-700,700),-420)
		"emerge":
			position=Vector2(emerge_x,floor_y-2)
			vanished=false
			_set_hurt(true)
			velocity=Vector2(0,-380)
			melee(Vector2(0,-36),Vector2(52,72))
			var r=room()
			if is_instance_valid(r) and r.get("fx")!=null: r.fx.burst(position+Vector2(0,-10),Color("8fd0f0"),12,200)
		"grab":
			velocity.x=facing*grab_speed
			melee(Vector2(30,-26),Vector2(60,40))
		"geyser":
			for k in 4:
				var x: float=clampf(player.position.x+(k-1.5)*150,arena_left,arena_right)
				emit_hazard({"kind":"spikes","style":"water","at":Vector2(x,floor_y),"warning":.5+k*.12,"duration":.4,"size":Vector2(60,70)})

func step_attack(delta: float) -> void:
	match action:
		"emerge":
			if clock>.22: strike.disable()
		"grab":
			if clock>.3: velocity.x=move_toward(velocity.x,0,2600*delta)
		"submerge":
			pass
		_:
			velocity.x=move_toward(velocity.x,0,2400*delta)

func end_attack(name: String) -> void:
	if name=="submerge":
		vanished=true
		_set_hurt(false)
		position.x=pool_x
		velocity=Vector2.ZERO
		var r=room()
		if is_instance_valid(r) and r.get("fx")!=null: r.fx.burst(Vector2(pool_x,floor_y+40),Color("8fd0f0"),14,220)

func on_parried(by: Node) -> void:
	if action=="grab" and state=="attack" and active:
		# It bows back, as a polite kappa must, and the water runs out of its dish.
		strike.disable()
		spilled=true
		add_stagger(stagger_max)
		attack_announced.emit("It bows! The water spills from its dish and its strength goes with it.")
		return
	super(by)

func step_idle(delta: float) -> void:
	if vanished:
		velocity=Vector2.ZERO
		return
	spilled=false
	_face_player()
	var gap: float=absf(player.position.x-position.x)
	var want: float=0.0
	if gap>260: want=facing*110.0
	elif gap<130: want=-facing*90.0
	velocity.x=move_toward(velocity.x,want,1000*delta)

func on_phase(index: int) -> void:
	if vanished:
		vanished=false
		position.x=pool_x
	if index==1: tempo=.88

func abort_encounter() -> void:
	super()
	vanished=false

## What each attack is good for (SamuraiBoss.attack_weight() picks with it).
func attack_tags(name: String) -> Array:
	return {"spit":["ranged"],"submerge":["reach"],"grab":["close","counter","eyes"],"geyser":["area","opener"]}.get(name,[])

## Attacks that follow another at once.
func chains() -> Dictionary:
	return {"submerge":"emerge"}
