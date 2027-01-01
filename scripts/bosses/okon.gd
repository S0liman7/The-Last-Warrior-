extends NightYokai
## Okon, the nine-tailed fox of the shrine. She pounces, lets blue fires circle her and fly one by one,
## and drives her tails into the ground so that they stab up in a row. Her best trick are the red
## gates: she steps into one and leaps out of another behind the ronin's back; the posts of the second
## gate glow before she comes. Below half her health it rains fire: the wedding of the foxes.
@export var pounce_speed: float=780.0
@export var ambush_speed: float=860.0
## How far from the ronin her second gate rises (px).
@export var gate_distance: float=230.0
@export var fires: int=3
@export var fires_later: int=5
@export var fire_speed: float=430.0
## Between two fires that leave her, and between two tails that come up (seconds).
@export var fire_gap: float=.2
@export var tail_gap: float=.11
## The first tail comes up this long after its mark (seconds); between two marks there is room for one man.
@export var tail_warning: float=.4
@export var tail_step: float=96.0
@export var rain_marks: int=7
## Where her gates stand (room coordinates), and how far each has risen (0..1, for the drawing).
var gate_from: float=0.0
var gate_to: float=0.0
var gate_age: float=9.0

func _init() -> void:
	timing={"pounce":Vector3(.5,.5,.9),"foxfire":Vector3(.5,1.0,.8),"tails":Vector3(.56,1.0,.9),"gate":Vector3(.42,.4,0.0),"ambush":Vector3(.62,.5,1.0),"rain":Vector3(.6,1.2,1.0)}

func moves() -> Dictionary: return {
	"pounce":{"words":"She gathers herself, low to the ground. Parry the leap.","sound":"pounce","tags":["close","reach","counter","eyes"],"parry":true,"blade":true},
	"foxfire":{"words":"Blue fires circle her. They will fly at you, one by one.","sound":"fox_fire","tags":["ranged"]},
	"tails":{"words":"Her tails go into the ground. Stand between the marks.","sound":"crumble","tags":["area"]},
	"gate":{"words":"A red gate rises, and she steps through it.","sound":"smoke","tags":["reach","opener"]},
	"ambush":{"words":"Another gate glows behind you!","sound":"pounce","tags":["reach"],"parry":true,"blade":true},
	"rain":{"words":"It rains, and the moon is out: the foxes hold a wedding.","sound":"fox_fire","tags":["area","finisher"]}}

func attacks() -> Array:
	if phase==0: return ["pounce","foxfire","tails","gate","ambush","pounce","foxfire","tails"]
	return ["gate","ambush","foxfire","tails","rain","pounce","gate","ambush"]

func chains() -> Dictionary: return {"gate":"ambush"}

func _physics_process(delta: float) -> void:
	gate_age+=delta
	super(delta)

func step_idle(delta: float) -> void: keep_distance(150.0,320.0,165.0,delta)

func begin_telegraph(name: String) -> void:
	match name:
		"gate":
			gate_from=position.x-facing*34
			gate_age=0.0
		"ambush":
			# Behind his back, or on his other side when there is no room there.
			var side: float=-float(player.facing)
			var x: float=player.position.x+side*gate_distance
			if x<arena_left or x>arena_right: x=player.position.x-side*gate_distance
			gate_to=clampf(x,arena_left,arena_right)
			gate_age=0.0
			position=Vector2(gate_to,floor_y)
			_face_player()

func begin_attack(name: String) -> void:
	match name:
		"pounce": _leap(pounce_speed)
		"foxfire":
			var count: int=fires if phase==0 else fires_later
			for k in count: emit_hazard({"kind":"foxfire","style":"fox","at":position+Vector2(0,-46),"anchor":Vector2(0,-46),"angle":TAU*k/count,"reach":66.0,"turning":4.2,
				"warning":.42+k*fire_gap,"duration":1.5,"size":Vector2(22,22),"speed":fire_speed})
		"tails":
			var count: int=6+phase*2
			for k in count:
				var x: float=position.x+facing*(64+k*tail_step)
				if not has_room(x): break
				emit_hazard({"kind":"hand","style":"tail","at":Vector2(x,floor_y),"warning":tail_warning+k*tail_gap,"duration":.4,"size":Vector2(40,92)})
		"gate": velocity.x=-facing*150.0
		"ambush":
			come_back()
			_leap(ambush_speed)
			burst(position+Vector2(0,-40),identity().vfx,14,220)
		"rain":
			for k in rain_marks+phase:
				# One on him, the others left and right of him in turn.
				var side: float=(k+1)/2*(1.0 if k%2 else -1.0)
				var x: float=player.position.x+side*132.0
				if has_room(x): emit_hazard({"kind":"falling","style":"foxfire","at":on_floor_at(x),"warning":.62+k*.1,"duration":.2,"size":Vector2(58,54)})

func _leap(speed: float) -> void:
	_face_player()
	velocity=Vector2(facing*speed,-150.0)
	melee(Vector2(28,-36),Vector2(66,56))

func step_attack(delta: float) -> void:
	match action:
		"pounce","ambush":
			if clock>.32:
				strike.disable()
				velocity.x=move_toward(velocity.x,0,3200*delta)
		"gate": pass
		_: velocity.x=move_toward(velocity.x,0,2400*delta)

func end_attack(name: String) -> void:
	if name=="gate" and state=="attack": go_away()

func step_telegraph(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
