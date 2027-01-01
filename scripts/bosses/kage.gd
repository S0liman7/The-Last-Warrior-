extends SamuraiBoss
## Kage, the ronin's own shadow: the secret duel behind the black mirror, which only opens to the
## five seals. He fights with what the ronin knows: three cuts, the Iaido Strike, kunai, the crescent of
## the Wind Blade, the Falling and the Rising Cut, a dash that comes out behind his back, a parry
## stance that answers a careless cut, and, once, a Healing Breath that any blow breaks.
## And he watches: the technique the ronin used last is the likeliest to come back at him.
@export var cut_speed: float=250.0
## He makes his first two cuts on the run, as the ronin does: up to this fast when he has to catch up.
## The third plants his feet.
@export var run_cut_speed: float=430.0
@export var iai_speed: float=900.0
@export var step_speed: float=880.0
@export var riposte_speed: float=640.0
@export var spirit_speed: float=410.0
## Share of his health that an unbroken Healing Breath gives back.
@export var breath_share: float=.16
## When each of his three cuts begins and ends.
const CUTS: Array=[[0.0,.17],[.33,.5],[.7,.9]]
## What he makes of the ronin's techniques: state of the ronin -> his own answer.
const ECHOES: Dictionary={"HeavyAttack":"iai","Throw":"kunai","WindBlade":"spirit","DashSlash":"step","Whirlwind":"combo","FallingCut":"falling","GroundSlam":"falling",
	"RisingCut":"rising","Parry":"stance","Dash":"step","Heal":"breath","Cut1":"combo","Cut2":"combo","Cut3":"combo","AirCut1":"combo","AirCut2":"combo","AirCut3":"combo"}
## The technique he saw last, and all he has seen in this duel.
var echo: String=""
var seen: Dictionary={}
var stage: int=0
## How fast he goes with the cut he is making (px/s).
var cut_stride: float=0.0
## When, inside his dash, he turned round.
var turned_at: float=0.0
var breaths: int=1
## Wind in his scarf, like the ronin's (see scarf.gd).
var wind: float=0.0

func dash_ready() -> bool: return not (action=="step" and state in ["attack","recover"])

func _ready() -> void:
	super()
	pre_dialogue=RoninWorld.text("kage_words")

func attacks() -> Array:
	# The dash through the ronin comes in the second half, or as soon as the ronin has shown him his.
	if phase==0: return ["combo","iai","kunai","combo","falling","stance","spirit","rising"]+(["step"] if seen.has("step") else [])
	return ["step","combo","spirit","iai","falling","breath","stance","step","kunai","rising"]

## Every move he knows, also the one that is only an answer.
func telegraph_names() -> Array:
	return ["combo","iai","kunai","spirit","falling","rising","stance","riposte","step","breath"]

func telegraph_time(name: String) -> float:
	return {"combo":.46,"iai":.7,"kunai":.45,"spirit":.52,"falling":.5,"rising":.45,"stance":.42,"riposte":.4,"step":.45,"breath":.5}[name]

func attack_time(name: String) -> float:
	if name=="spirit" and phase>=1: return .66
	return {"combo":1.0,"iai":.36,"kunai":.3,"spirit":.34,"falling":1.15,"rising":.5,"stance":1.1,"riposte":.32,"step":.78,"breath":1.8}[name]

func recovery_time(name: String) -> float:
	return {"combo":.7,"iai":.9,"kunai":.35,"spirit":.45,"falling":.75,"rising":.6,"stance":.25,"riposte":.75,"step":.65,"breath":.3}[name]

func parryable(name: String) -> bool:
	return name in ["combo","iai","rising","falling","riposte","step"]

func heavy(name: String) -> bool: return name in ["iai","falling"]

func attack_sound(name: String) -> String:
	return {"combo":"katana_1","iai":"iaido","kunai":"kunai","spirit":"spirit_slash","falling":"jump","rising":"katana_3","stance":"parry_whiff","riposte":"katana_2","step":"dash","breath":"breath"}[name]

func warning(name: String) -> String:
	if name==echo and name not in ["combo","rising"]: return "He saw you do that, and does it better."
	return {"combo":"Three cuts, the way you were taught. The last one comes late.",
		"iai":"His blade goes back into the scabbard. Parry it, or be behind him.",
		"kunai":"His hand goes to his belt. A parried kunai flies back.",
		"spirit":"His blade fills with light. Jump what runs over the water.",
		"falling":"He crouches to leap. Do not stay where you are.",
		"rising":"He looks up at you.",
		"stance":"He waits with a still blade. Do not cut into it.",
		"riposte":"He has read your cut!",
		"step":"He leans forward. He will come out behind you.",
		"breath":"He kneels to breathe. Any blow breaks it!"}[name]

func attack_tags(name: String) -> Array:
	# (The stance and the breath are no blows of their own, so a string never ends with them.)
	return {"combo":["close"],"iai":["reach"],"kunai":["ranged"],"spirit":["ranged","area"],"falling":["reach","area"],
		"stance":["close","counter","opener"],"step":["counter","reach"],"breath":["opener"]}.get(name,[])

func attack_weight(name: String,distance: float) -> float:
	var weight: float=super(name,distance)
	match name:
		"rising":
			# Only for somebody over his head.
			weight*=3.5 if not player.is_on_floor() and distance<150.0 else .12
		"stance":
			if distance>240.0: weight*=.15
		"breath":
			if breaths<=0 or health.current*2>health.maximum or distance<230.0: return 0.0
			weight*=4.0
	if name==echo: weight*=1.9
	return weight

func _learn(delta: float) -> void:
	super(delta)
	if player.get("fsm")==null or player.fsm==null: return
	var answer: String=ECHOES.get(player.fsm.state_name,"")
	if answer.is_empty(): return
	seen[answer]=true
	if answer!="combo" or echo.is_empty(): echo=answer

# --- The moves ----------------------------------------------------------------------------------------
func begin_telegraph(_name: String) -> void:
	stage=0

func step_telegraph(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	# His eyes follow the ronin until just before the blow.
	if clock<current_telegraph()*.65: _face_player()

func begin_attack(name: String) -> void:
	stage=0
	match name:
		"kunai":
			var from: Vector2=position+Vector2(facing*18,-32)
			var aim: Vector2=(player.position+Vector2(0,-26)-from).normalized()
			for spread: float in ([-.16,0.0,.16] if phase==0 else [-.26,-.09,.09,.26]):
				emit_hazard({"kind":"kunai","at":from,"warning":0.0,"duration":1.5,"size":Vector2(18,8),"velocity":aim.rotated(spread)*470.0,"parryable":true})
		"spirit": _crescent()
		"falling":
			var over: float=clampf(player.position.x,arena_left,arena_right)
			velocity=Vector2(clampf((over-position.x)/.62,-760.0,760.0),-600.0)
		"rising":
			velocity=Vector2(facing*70.0,-430.0)

func _crescent() -> void:
	stage+=1
	emit_hazard({"kind":"shockwave","style":"crescent","at":Vector2(position.x+facing*42,floor_y),"warning":.1,"duration":1.6,"size":Vector2(40,60),"velocity":Vector2(facing*spirit_speed,0),"accent":identity().slash})

func step_attack(delta: float) -> void:
	match action:
		"combo":
			for index in CUTS.size():
				if clock<CUTS[index][0] or clock>=CUTS[index][1]: continue
				if stage<=index:
					stage=index+1
					_face_player()
					cut_stride=cut_speed*1.35 if index==2 else clampf((absf(player.position.x-position.x)-40.0)/.2,cut_speed*.4,run_cut_speed)
					if index>0: Sound.play("katana_%d" % (index+1),-7)
				velocity.x=facing*cut_stride
				melee(Vector2(40,-30),Vector2(78,42))
				return
			strike.disable()
			# Between the first two he runs on.
			velocity.x=move_toward(velocity.x,facing*cut_stride*.7 if stage==1 else 0.0,2600*delta)
		"iai":
			velocity.x=facing*iai_speed if clock<.28 else move_toward(velocity.x,0,5200*delta)
			if clock<.3: melee(Vector2(28,-28),Vector2(80,38))
			else: strike.disable()
		"spirit":
			velocity.x=move_toward(velocity.x,0,2400*delta)
			if phase>=1 and stage==1 and clock>.34:
				Sound.play("spirit_slash",-8,1.12)
				_crescent()
		"falling": _fall_on(delta)
		"rising":
			if clock<.26: melee(Vector2(18,-62),Vector2(84,104))
			else: strike.disable()
			velocity.x=move_toward(velocity.x,0,500*delta)
		"riposte":
			velocity.x=facing*riposte_speed if clock<.22 else move_toward(velocity.x,0,4200*delta)
			if clock<.24: melee(Vector2(34,-30),Vector2(76,40))
			else: strike.disable()
		"step": _step_through(delta)
		"breath":
			velocity.x=move_toward(velocity.x,0,2400*delta)
			var r=room()
			if fmod(clock,.16)<delta and is_instance_valid(r) and r.get("fx")!=null: r.fx.orb(position+Vector2(randf_range(-70,70),-randf_range(10,90)),position+Vector2(0,-28),Color("ff5a6a"),.4)
		_: velocity.x=move_toward(velocity.x,0,2400*delta)

## Up, a moment over the ronin's head, and down with the point of the blade.
func _fall_on(delta: float) -> void:
	if stage==0:
		if velocity.y>-60.0:
			stage=1
			Sound.play("blade_swing",-7,.8)
	elif stage==1:
		velocity.x=move_toward(velocity.x,0,2600*delta)
		velocity.y=780.0
		melee(Vector2(4,-16),Vector2(58,62))
		if is_on_floor():
			stage=2
			strike.disable()
			velocity=Vector2.ZERO
			Sound.play("heavy_slam",-9,1.2)
			var r=room()
			if is_instance_valid(r):
				r.tremor.emit(2.5)
				if r.get("fx")!=null: r.fx.dust(position,0,8,1.3)
			if phase>=1:
				for side in [-1.0,1.0]:
					emit_hazard({"kind":"shockwave","style":"crescent","at":Vector2(position.x+side*30,floor_y),"warning":.1,"duration":.6,"size":Vector2(30,34),"velocity":Vector2(side*280,0),"accent":identity().slash})
	else: velocity.x=0

## Through the ronin like the wind, and a cut from behind. Nothing touches him on the way.
func _step_through(delta: float) -> void:
	if stage==0:
		velocity.x=facing*step_speed
		var passed: float=(position.x-player.position.x)*facing
		if clock>.42 or passed>86.0:
			stage=1
			turned_at=clock
			velocity.x=0
			_face_player()
			Sound.play("blade_warn",-13,1.3)
	elif clock>turned_at+.17 and clock<turned_at+.33:
		if stage==1:
			stage=2
			Sound.play("katana_2",-7)
		velocity.x=facing*260.0
		melee(Vector2(38,-30),Vector2(76,42))
	else:
		strike.disable()
		velocity.x=move_toward(velocity.x,0,2600*delta)

func end_attack(name: String) -> void:
	if name!="breath" or breaths<=0 or health.dead: return
	# Nobody stopped him.
	breaths-=1
	health.heal(maxi(1,int(round(health.maximum*breath_share))))
	Sound.play("heal",-6,.8)
	var r=room()
	if is_instance_valid(r) and r.get("fx")!=null:
		r.fx.ring(position+Vector2(0,-30),signature(),80,.6)
		r.fx.note(position+Vector2(0,-86),"HE BREATHES",Color("ff8a94"))

func step_idle(delta: float) -> void:
	_face_player()
	var gap: float=absf(player.position.x-position.x)
	var want: float=0.0
	# (While he puts his blade away he stands.)
	if taunting(): want=0.0
	elif gap>210: want=facing*165.0
	elif gap<90: want=-facing*110.0
	velocity.x=move_toward(velocity.x,want,1400*delta)

# --- What the ronin's blows do -------------------------------------------------------------------------
func guarding() -> bool: return action=="stance" and state=="attack"

func accepts_hit() -> bool:
	return super() and not (action=="step" and state=="attack" and stage==0)

## A cut into the stance is turned, and answered.
func accepts_directional_hit(direction: Vector2) -> bool:
	if not guarding() or direction.x*facing> -.1: return true
	var r=room()
	if is_instance_valid(r) and r.get("fx")!=null:
		r.fx.burst(position+Vector2(facing*18,-34),Color("fff1c2"),10,190)
		r.fx.ring(position+Vector2(facing*14,-34),signature(),46,.3)
	Sound.play("parry",-6)
	action="riposte"
	state="telegraph"
	clock=0
	stage=0
	strike.disable()
	attack_announced.emit(warning(action))
	return false

func _on_damaged(amount: int,direction: Vector2) -> void:
	super(amount,direction)
	if health.dead or action!="breath" or state not in ["telegraph","attack"]: return
	# The breath is broken: that costs him his string, like a parry, and he has to find his feet.
	breaths-=1
	strike.disable()
	extra_recovery=parry_opening
	_open("His breath is broken. Cut now, or heal.")
	Sound.play("guard_block",-6,.8)
	var r=room()
	if is_instance_valid(r) and r.get("fx")!=null: r.fx.note(position+Vector2(0,-86),"BREATH BROKEN",Color("ffd98a"))

func on_phase(index: int) -> void:
	if index==1: tempo=.9
