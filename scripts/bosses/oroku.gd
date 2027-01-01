extends NightYokai
## Oroku, the long-necked innkeeper. By day she carries tea; at night her neck grows. Her head bites
## from across the room (a parry ties a knot into the neck), the neck lashes twice, first low and then
## high, it lays a noose around the ronin, and her hairpins fly. Below half her health the head leaves
## the body altogether and hunts: it dives three times, and all the while the body stands there with
## nobody at home.
@export var bite_reach: float=430.0
## The head stops following him this long before it bites (seconds).
@export var lock_seconds: float=.14
@export var knot_seconds: float=.6
@export var lash_reach: float=250.0
@export var noose_warning: float=.55
## When she is angry a second loop falls this much later, where he has run to (seconds).
@export var second_noose: float=.46
@export var pins: int=3
@export var pins_later: int=5
@export var pin_speed: float=620.0
@export var dives: int=4
@export var dive_gap: float=.8
@export var dive_height: float=190.0
## How long the head stands still over its mark before it dives (seconds).
@export var dive_lock: float=.13
## Her head, from her feet (px, room directions).
var head:=Vector2(0,-92)
var bite_to:=Vector2.ZERO
var thrown: bool=false
var dive_at: float=0.0
## The head as a second place to cut.
var skull: CollisionShape2D

func _init() -> void:
	timing={"bite":Vector3(.5,.75,.9),"lash":Vector3(.55,1.15,.9),"noose":Vector3(.5,.95,.9),"pins":Vector3(.45,.45,.8),"night_head":Vector3(.6,3.4,1.0)}

func moves() -> Dictionary: return {
	"bite":{"words":"Her neck bends like a bow. Parry the bite, and it ties itself in a knot.","sound":"wolf_bite","tags":["reach","counter","ranged"],"parry":true},
	"lash":{"words":"The neck lies on the floor. First it comes low, then it comes high!","sound":"umbrella","tags":["close","area"],"parry":true},
	"noose":{"words":"A noose around your feet. Dash out before it closes!","sound":"chain","tags":["area"]},
	"pins":{"words":"She takes the pins out of her hair. Cut them, or send them back.","sound":"kunai","tags":["ranged"]},
	"night_head":{"words":"The head flies alone. The body cannot defend itself!","sound":"ghost_wail","tags":["area","finisher"]}}

func attacks() -> Array:
	if phase==0: return ["bite","pins","lash","noose","bite","lash","pins"]
	return ["night_head","bite","lash","pins","noose","night_head","bite"]

func attack_time(name: String) -> float:
	return super(name)+(second_noose if name=="noose" and phase>=1 else 0.0)

func _ready() -> void:
	super()
	skull=more_to_cut(Vector2(42,40))

func _physics_process(delta: float) -> void:
	super(delta)
	skull.position=head
	if state in ["idle","staggered","phase_shift","intro","dying"] or state=="recover": _head_home(delta)

## Where the head is when it has nothing to do: on her shoulders, or on the floor in the opening.
func _head_home(delta: float) -> void:
	var home:=Vector2(facing*5,-92)
	if resting or state in ["staggered","dying"]: home=Vector2(facing*58,-14)
	elif state=="idle": home+=Vector2(facing*(16+10*sin(age*1.7)),-14+6*sin(age*2.3))
	head=head.lerp(home,minf(1.0,delta*(5.0 if resting else 9.0)))

func step_idle(delta: float) -> void: keep_distance(150.0,330.0,110.0,delta)

func begin_telegraph(name: String) -> void:
	thrown=false
	if name=="bite": bite_to=_bite_goal()

func _bite_goal() -> Vector2:
	var away: Vector2=player.position+Vector2(0,-28)-position
	return Vector2(clampf(away.x,-bite_reach,bite_reach),clampf(away.y,-240.0,-20.0))

func step_telegraph(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	var goal:=Vector2(facing*8,-96)
	match action:
		"bite":
			if current_telegraph()-clock>lock_seconds: bite_to=_bite_goal()
			goal=Vector2(-facing*34,-124)
		"lash": goal=Vector2(facing*lash_reach*.8,-16)
		"noose": goal=Vector2(facing*56,-138)
		"night_head": goal=Vector2(facing*20,-dive_height)
	head=head.lerp(goal,minf(1.0,delta*11.0))

func begin_attack(name: String) -> void:
	match name:
		"pins":
			var count: int=pins if phase==0 else pins_later
			var from: Vector2=position+head+Vector2(facing*8,-10)
			var aim: Vector2=(player.position+Vector2(0,-26)-from).normalized()
			for k in count: emit_hazard({"kind":"needle","style":"pin","at":from,"warning":.02+.05*k,"duration":1.4,"size":Vector2(30,10),"velocity":aim.rotated((k-(count-1)*.5)*.16)*pin_speed,"parryable":true})
		"noose": _loop()

## A loop of her neck around the place where he stands now.
func _loop() -> void:
	bite_to=Vector2(clampf(player.position.x,arena_left-40.0,arena_right+40.0),floor_y)-position
	emit_hazard({"kind":"blast","style":"noose","at":position+bite_to+Vector2(0,-44),"warning":noose_warning,"duration":.16,"size":Vector2(134,104)})

func step_attack(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	match action:
		"bite":
			var start:=Vector2(-facing*34,-124)
			if clock<.15:
				head=start.lerp(bite_to,clock/.15)
				_teeth()
			elif clock<.3:
				head=bite_to
				_teeth()
			else:
				strike.disable()
				head=head.lerp(Vector2(facing*5,-92),minf(1.0,delta*7.0))
		"lash": _lash()
		"noose":
			# The head draws the loop, then it pulls.
			if phase>=1 and not thrown and clock>=second_noose:
				thrown=true
				_loop()
			var turn: float=clampf((clock-(second_noose if thrown else 0.0))/noose_warning,0,1)
			head=head.lerp(bite_to+Vector2(cos(turn*TAU*1.4)*66.0,-44+sin(turn*TAU*1.4)*38.0) if turn<1.0 else bite_to+Vector2(-facing*96,-92),minf(1.0,delta*18.0))
		"pins": head=head.lerp(Vector2(facing*14,-96),minf(1.0,delta*10.0))
		"night_head": _hunt(delta)

func _teeth() -> void: melee(Vector2(head.x*facing,head.y),Vector2(48,44))

## Two lashes: the first one along the floor, the second at the height of a man who jumps.
func _lash() -> void:
	var first: float=clampf((clock-.05)/.34,0,1)
	var second: float=clampf((clock-.62)/.34,0,1)
	if clock<.6:
		head=Vector2(facing*lerpf(lash_reach,-lash_reach*.5,first),-16-sin(first*PI)*6)
		if first>0.0 and first<1.0: _swing(34.0)
		else: strike.disable()
	else:
		head=Vector2(facing*lerpf(-lash_reach*.5,lash_reach,second),-104-sin(second*PI)*16)
		if second>0.0 and second<1.0: _swing(46.0)
		else: strike.disable()

func _swing(high: float) -> void:
	# (The neck behind the head strikes as well.)
	strike.enable(Vector2(head.x*.72,head.y),Vector2(maxf(70.0,absf(head.x)*.6),high),Vector2(facing,0))

## The head alone: up, over him, down; and again.
func _hunt(delta: float) -> void:
	var round_at: float=fposmod(clock,dive_gap)
	if clock>=dives*dive_gap:
		strike.disable()
		head=head.lerp(Vector2(facing*5,-92),minf(1.0,delta*7.0))
		return
	var above: Vector2=player.position-position
	if round_at<.46:
		strike.disable()
		thrown=false
		if round_at<.46-dive_lock: dive_at=clampf(above.x,arena_left-60.0-position.x,arena_right+60.0-position.x)
		head=head.lerp(Vector2(dive_at,minf(-dive_height,above.y-130.0)),minf(1.0,delta*9.0))
	elif round_at<.70:
		if not thrown:
			thrown=true
			Sound.play("wolf_bite",-10,1.2)
		head=head.move_toward(Vector2(dive_at,-24),delta*1150.0)
		strike.enable(head,Vector2(50,48),Vector2(facing,0))
	else: strike.disable()

func landing() -> Vector2:
	var hunts: bool=action=="night_head" and state=="attack" and clock<dives*dive_gap and fposmod(clock,dive_gap)<.6
	return Vector2(position.x+dive_at,54) if hunts else Vector2.ZERO

func end_attack(_name: String) -> void: strike.disable()

## A parried bite: the neck has a knot in it.
func on_parried(by: Node) -> void:
	var bitten: bool=action=="bite" and state=="attack"
	super(by)
	if bitten:
		extra_recovery+=knot_seconds
		Sound.play("umbrella",-8,.7)
