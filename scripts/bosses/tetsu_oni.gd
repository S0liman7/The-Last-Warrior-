extends SamuraiBoss
## Tetsu-Oni, the Iron Ogre, bound to the temple's bell tower, swinging a spiked kanabo.
## Phase 1: an overhead slam whose shockwave runs along the floor (jump it), a sweeping swing
## (parry it and he staggers badly), and a temple bell torn down and thrown. Phase 2 (half
## health): he enrages (red glow, quicker), leaps to slam the floor so rocks fall from the
## ceiling, and charges; striking the arena wall stuns him.
@export var charge_speed: float=560.0
@export var sweep_parry_stagger: float=70.0
## Screen shake of each footfall, and of the stomps in his intro.
@export var step_shake: float=2.2
@export var stomp_shake: float=3.6
## Seconds between the stomps of his intro (the visual raises a foot in time with it).
const STOMP_SECONDS: float=.6
var leap_target: float=0.0
var landed: bool=false
var charge_hit_wall: bool=false
var enraged: bool=false
var _last_step: int=0
var _last_stomp: int=-1
## Footfalls so far (read by the tests).
var footsteps: int=0

func _physics_process(delta: float) -> void:
	super(delta)
	_footsteps()

## Every footfall shakes the screen a little and kicks up dust and orange sparks; the three stomps
## of his intro shake it harder. The footfalls match the stride of tetsu_oni_visual.gd.
func _footsteps() -> void:
	if health.dead or state in ["dormant","aborted"]: return
	if state=="intro":
		# The foot comes down 80% of the way through each stomp.
		var stomp: int=floori(clock/STOMP_SECONDS-.8)
		if stomp>_last_stomp and stomp>=0:
			_last_stomp=stomp
			footstep(position+Vector2(facing*(20.0 if stomp%2==0 else -18.0),0),stomp_shake)
		return
	var step_index: int=floori(age*6.0/PI)
	if step_index!=_last_step:
		_last_step=step_index
		if is_on_floor() and absf(velocity.x)>30: footstep(position+Vector2(facing*(18.0 if step_index%2==0 else -18.0),0),step_shake)

func footstep(at: Vector2,strength: float) -> void:
	footsteps+=1
	var r=room()
	if not is_instance_valid(r): return
	if r.has_signal("tremor"): r.tremor.emit(strength)
	if r.get("fx")!=null:
		var look: CharacterIdentity=identity()
		r.fx.dust(at,0,4,.9)
		r.fx.burst(at+Vector2(0,-2),look.spark if look!=null else Color("ffb04a"),4,110)
	Sound.play("step",-15)

func attacks() -> Array:
	if phase==0: return ["overhead","sweep","bell_throw","sweep","overhead","bell_throw"]
	return ["jump_slam","charge","sweep","overhead","bell_throw","charge"]

func telegraph_time(name: String) -> float:
	return {"overhead":.8,"sweep":.6,"bell_throw":.7,"jump_slam":.7,"charge":.65}[name]

func attack_time(name: String) -> float:
	return {"overhead":.5,"sweep":.4,"bell_throw":.35,"jump_slam":1.4,"charge":2.2}[name]

func recovery_time(name: String) -> float:
	return {"overhead":1.2,"sweep":1.0,"bell_throw":.9,"jump_slam":1.0,"charge":.9}[name]

func parryable(name: String) -> bool:
	return name in ["sweep","overhead","charge"]

func heavy(name: String) -> bool: return name in ["overhead","jump_slam"]

func attack_sound(name: String) -> String:
	return {"overhead":"heavy_swing","sweep":"heavy_swing","bell_throw":"bell_ring","jump_slam":"pounce","charge":"stone_growl"}[name]

func warning(name: String) -> String:
	return {"overhead":"The kanabo rises high: the slam will split the floor. Jump the shockwave.",
		"sweep":"He drags the club back low. Parry the sweep and he will stagger.",
		"bell_throw":"He tears a bell from the beam. Watch where its shadow falls.",
		"jump_slam":"He crouches to leap. Rocks will fall where he lands.",
		"charge":"He paws the stones. Step aside and let the wall stop him."}[name]

func begin_telegraph(name: String) -> void:
	if name=="jump_slam": leap_target=clampf(player.position.x,arena_left+40,arena_right-40)
	if name=="charge": charge_hit_wall=false

func begin_attack(name: String) -> void:
	landed=false
	match name:
		"bell_throw":
			var x: float=clampf(player.position.x,arena_left,arena_right)
			emit_hazard({"kind":"falling","style":"bell","at":Vector2(x,floor_y),"warning":.9,"duration":.25,"size":Vector2(60,44)})
			for side in [-1,1]:
				emit_hazard({"kind":"shockwave","style":"stone","at":Vector2(x+side*34,floor_y),"warning":1.05,"duration":.9,"size":Vector2(40,30),"velocity":Vector2(side*260,0)})
		"jump_slam":
			velocity=Vector2(clampf((leap_target-position.x)/.7,-620,620),-560)
		"charge":
			velocity.x=facing*charge_speed

func step_attack(delta: float) -> void:
	match action:
		"overhead":
			if clock>.1 and clock<.3: melee(Vector2(78,-40),Vector2(96,80))
			else: strike.disable()
			if clock>.12 and not landed:
				landed=true
				_slam_waves(position.x+facing*96,300.0)
		"sweep":
			if clock>.06 and clock<.28: melee(Vector2(70,-30),Vector2(150,50))
			else: strike.disable()
		"jump_slam":
			if velocity.y>0: melee(Vector2(0,-30),Vector2(90,70))
			if clock>.15 and is_on_floor() and not landed:
				landed=true
				velocity.x=0
				strike.disable()
				_slam_waves(position.x,320.0)
				# The tower shakes; rocks drop from the beams.
				for k in 4:
					var x: float=clampf(player.position.x+(k-1.5)*170+randf_range(-30,30),arena_left,arena_right)
					emit_hazard({"kind":"falling","style":"rock","at":Vector2(x,floor_y),"warning":.9+k*.12,"duration":.25,"size":Vector2(50,40)})
				clock=maxf(clock,attack_time(action)-.35)
		"charge":
			velocity.x=facing*charge_speed
			melee(Vector2(40,-40),Vector2(80,70))
			var at_wall: bool=(facing>0 and position.x>=arena_right-1) or (facing<0 and position.x<=arena_left+1) or is_on_wall()
			if at_wall and clock>.1:
				# Iron meets stone: the ogre stuns himself.
				charge_hit_wall=true
				strike.disable()
				velocity.x=-facing*160
				var r=room()
				if is_instance_valid(r):
					r.impact.emit(7.0)
					if r.get("fx")!=null: r.fx.dust(position+Vector2(facing*40,0),0,10,1.6)
				Sound.play("heavy_slam",-4)
				_enter_stagger()
				attack_announced.emit("Tetsu-Oni hit the wall and reels. Strike now!")

func _slam_waves(x: float,speed: float) -> void:
	var r=room()
	if is_instance_valid(r):
		r.impact.emit(6.0)
		if r.get("fx")!=null:
			r.fx.dust(Vector2(x,floor_y),0,9,1.5)
			# Iron on stone: a spray of orange sparks.
			r.fx.burst(Vector2(x,floor_y-6),identity().spark if identity()!=null else Color("ffb04a"),12,230)
	Sound.play("heavy_slam",-5)
	for side in [-1,1]:
		emit_hazard({"kind":"shockwave","style":"stone","at":Vector2(x+side*30,floor_y),"warning":.12,"duration":1.5,"size":Vector2(46,40),"velocity":Vector2(side*speed,0)})

func on_parried(by: Node) -> void:
	# Parrying the club swing knocks the ogre badly off balance.
	if action=="sweep" and state=="attack" and active:
		strike.disable()
		add_stagger(sweep_parry_stagger)
		if state=="attack": break_string()
		_sparks(12,200)
		return
	super(by)

func step_idle(delta: float) -> void:
	_face_player()
	var gap: float=absf(player.position.x-position.x)
	velocity.x=move_toward(velocity.x,facing*(80.0 if gap>160 else 0.0)*(1.3 if enraged else 1.0),900*delta)

func on_phase(index: int) -> void:
	if index==1:
		enraged=true
		tempo=.78

func phase_message(_index: int) -> String:
	return profile.phase_message

## What each attack is good for (SamuraiBoss.attack_weight() picks with it).
func attack_tags(name: String) -> Array:
	return {"overhead":["close","area","eyes"],"sweep":["close","counter","eyes"],"bell_throw":["ranged","area","opener"],"jump_slam":["reach","area","anti_air","finisher"],"charge":["reach","eyes"]}.get(name,[])
