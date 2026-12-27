class_name SamuraiBoss
extends CharacterBody2D
## Shared lifecycle of the five guardians. An intro (name card and camera pan, handled by Main
## when the room reports the encounter), telegraphed attacks (0.4-0.8 s of warning), phases at
## health thresholds, a stagger meter that parries and heavy blows fill (full: a free-hit
## window), and a death sequence. Each guardian script supplies its attacks.
signal defeated
signal intro_finished
signal projectile_requested(at: Vector2,motion: Vector2,wave: bool)
signal hazard_requested(spec: Dictionary)
signal attack_announced(text: String)
signal phase_changed(index: int)
signal staggered
@export var profile: BossProfile
@export_group("Stagger")
@export var stagger_max: float=100.0
## Seconds the guardian stays open after its stagger meter fills.
@export var stagger_time: float=2.6
## Stagger added when one of its attacks is parried.
@export var parry_stagger: float=34.0
## Stagger lost per second while it is not being hit.
@export var stagger_decay: float=5.0
@export_group("Phases")
## Health fractions at which the next phase begins, highest first.
@export var phase_thresholds: Array[float]=[0.5]
@export var phase_seconds: float=1.6
@export_group("Arena")
@export var arena_left: float=430.0
@export var arena_right: float=1620.0
@export var floor_y: float=640.0
@export var idle_seconds: float=.55
@export_group("Tactics")
## Smarter fighting: the next attack is picked from the phase's list by weighing the ronin's
## distance and habits (attack_weight()), never three times the same in a row, chained attacks
## kept together. Off: the fixed cycle through attacks().
@export var adaptive: bool=true
## How much likelier the next attack of the designed list is than any other.
@export var rhythm_bonus: float=3.0
## Attacks tagged "finisher" (a guardian's big moves) need this many others in between.
@export var finisher_gap: int=4
## What the guardian has noticed about the ronin, each 0..1, fading if he stops doing it:
## parry (he parries its attacks), dash (he dashes through them), far (he keeps his distance),
## air (he fights from the air), press (he keeps cutting at close range).
var habits: Dictionary={"parry":0.0,"dash":0.0,"far":0.0,"air":0.0,"press":0.0}
## The attacks chosen so far, newest last (the last six).
var history: Array[String]=[]
## The attack the ronin last parried; the next choice avoids it.
var last_parried: String=""
var tactics_rng:=RandomNumberGenerator.new()
var _dash_noted: bool=false
var _side: float=0.0
@onready var health: CourierHealth=$Health
@onready var strike: DeliveryStrike=$Strike
var player
var active: bool=false
## dormant, intro, idle, telegraph, attack, recover, staggered, phase_shift, dying, defeated, aborted
var state: String="dormant"
var action: String=""
var clock: float=0.0
var age: float=0.0
var facing: int=-1
var phase: int=0
var phase_pending: int=-1
var stagger: float=0.0
var since_hit: float=99.0
var pattern_index: int=0
## True while the guardian cannot be seen or cut (vanished, possessing a lantern...).
var vanished: bool=false
## Telegraph and recovery times are multiplied by this (an enraged guardian is quicker).
var tempo: float=1.0
var extra_recovery: float=0.0
var death_angle: float=0.0
## Lines spoken before the fight, if any (Main shows them before the name card).
var pre_dialogue: Array[String]=[]
## Seconds left of the taunt (one of its blows landed, or the ronin fell). Purely visual: the
## guardian's own figure script draws the taunt while it is not attacking.
var taunt_left: float=0.0
## Taunts played so far (read by the tests).
var taunts: int=0

# Compatibility with the room, the HUD and older fixtures.
var phase_two: bool:
	get: return phase>=1
var attack: Area2D:
	get: return strike

func _ready() -> void:
	add_to_group("boss")
	# Every duel against the same guardian starts from the same dice, so fights replay alike.
	tactics_rng.seed=hash(profile.id)
	health.configure(profile.health_points)
	var shape: RectangleShape2D=$CollisionShape2D.shape.duplicate()
	shape.size=profile.body_size
	$CollisionShape2D.shape=shape
	$CollisionShape2D.position=profile.body_center
	var hurt: RectangleShape2D=$Hurtbox/CollisionShape2D.shape.duplicate()
	hurt.size=profile.hurt_size if profile.hurt_size!=Vector2.ZERO else profile.body_size+Vector2(8,6)
	$Hurtbox/CollisionShape2D.shape=hurt
	$Hurtbox/CollisionShape2D.position=profile.hurt_center if profile.hurt_size!=Vector2.ZERO else profile.body_center
	_set_hurt(false)
	health.damaged.connect(_on_damaged)
	health.died.connect(_die)
	strike.damage=1

func _set_hurt(enabled: bool) -> void:
	$Hurtbox.collision_layer=16 if enabled else 0
	$Hurtbox.set_deferred("monitorable",enabled)

func room():
	return get_parent()

# --- To be supplied by each guardian ---------------------------------------------------------
func attacks() -> Array: return ["slash"]
func telegraph_time(_name: String) -> float: return .6
func attack_time(_name: String) -> float: return .4
func recovery_time(_name: String) -> float: return 1.0
func begin_telegraph(_name: String) -> void: pass
func step_telegraph(_delta: float) -> void: velocity.x=0
func begin_attack(_name: String) -> void: pass
func step_attack(_delta: float) -> void: pass
func end_attack(_name: String) -> void: pass
func step_recover(delta: float) -> void: velocity.x=move_toward(velocity.x,0,2400*delta)
func step_idle(delta: float) -> void: velocity.x=move_toward(velocity.x,0,2400*delta)
func parryable(_name: String) -> bool: return true
func warning(_name: String) -> String: return "Watch the warning, then strike while it recovers."
func on_phase(_index: int) -> void: pass
func flying() -> bool: return profile.flying
func defeat_seconds() -> float: return profile.defeat_seconds
## What each attack is good for, used to pick the next one: "close" (needs the ronin near),
## "reach" (closes a gap), "ranged" (from afar), "area" (covers ground, cannot be parried away),
## "anti_air" (catches a jumping ronin), "counter" (punishes a ronin who keeps cutting),
## "finisher" (a big move that needs a few others in between).
func attack_tags(_name: String) -> Array: return []
## Attacks that must follow another at once: {first: second} (vanish, then the ambush).
func chains() -> Dictionary: return {}
## Sound effect played when an attack is released (a shared effect id).
func attack_sound(_name: String) -> String: return "blade_swing"

## The guardian's look and fighting identity (res://identity/<id>.tres).
func identity() -> CharacterIdentity:
	return profile.identity if profile.identity!=null else CharacterIdentity.find(profile.id)

## Its signature colour in the current phase: slash trails, sparks and its health bar.
func signature() -> Color:
	var look: CharacterIdentity=identity()
	return look.signature_for_phase(phase) if look!=null else profile.accent

## Sparks where its blows land, and where the ronin's blows land on it.
func spark_colour() -> Color:
	var look: CharacterIdentity=identity()
	if look==null: return profile.accent.lightened(.3)
	return look.spark if phase==0 or look.phase_signatures.is_empty() else look.signature_for_phase(phase).lightened(.35)

## Starts the taunt: after one of its blows lands on the ronin, or when he falls.
func taunt() -> void:
	if health.dead or state in ["dormant","intro","dying","defeated"]: return
	var look: CharacterIdentity=identity()
	taunt_left=look.taunt_seconds if look!=null else 1.0
	taunts+=1

## True while the taunt shows: never in the middle of a warning or an attack.
func taunting() -> bool:
	return taunt_left>0 and state in ["idle","recover","aborted"]

## Plays the guardian's own version of a cue if it has one, otherwise the shared boss cue.
func sfx(cue: String,volume: float=-7.0) -> void:
	Sound.play(profile.id+"_"+cue if Sound.has(profile.id+"_"+cue) else "boss_"+cue,volume)

# --- Lifecycle ---------------------------------------------------------------------------------
func awaken() -> void:
	if health.dead or state!="dormant": return
	player=get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player): return
	state="intro"
	clock=0
	player.locked=true
	player.cancel_actions(true)
	player.velocity=Vector2.ZERO
	# It notices every parry the ronin makes.
	if player.has_signal("parried") and not player.parried.is_connected(_on_ronin_parried): player.parried.connect(_on_ronin_parried)
	sfx("intro",-6)

func accepts_hit() -> bool:
	return active and not vanished and state not in ["intro","phase_shift","dying","defeated","aborted"]

func accepts_directional_hit(_direction: Vector2) -> bool: return true
## Standing in a guard that answers frontal blows.
func guarding() -> bool: return false

func _face_player() -> void:
	if is_instance_valid(player) and absf(player.position.x-position.x)>4: facing=1 if player.position.x>position.x else -1

func _choose() -> void:
	var sequence: Array=attacks()
	var follow: String=str(chains().get(action,""))
	if not follow.is_empty() and sequence.has(follow) and not history.is_empty() and history[-1]==action:
		# A chained attack comes at once (out of the smoke, the ambush).
		action=follow
	elif adaptive and is_instance_valid(player):
		action=pick_attack(sequence)
	else:
		action=sequence[pattern_index%sequence.size()]
	pattern_index+=1
	history.append(action)
	if history.size()>6: history.pop_front()
	_dash_noted=false
	state="telegraph"
	clock=0
	extra_recovery=0.0
	_face_player()
	strike.disable()
	begin_telegraph(action)
	attack_announced.emit(warning(action))
	sfx("warning",-12)

## Weighs every attack of the phase (attack_weight()) and draws one. Attacks that only come as a
## follow-up (the ambush after the vanish) are never drawn on their own.
func pick_attack(sequence: Array) -> String:
	var follow_ups: Array=chains().values()
	var pool: Array=[]
	for name in sequence:
		if not pool.has(name) and not follow_ups.has(name): pool.append(name)
	if pool.is_empty(): return sequence[pattern_index%sequence.size()]
	var distance: float=absf(player.position.x-position.x)
	var weights: Array=[]
	var total: float=0.0
	for name in pool:
		var weight: float=attack_weight(name,distance)
		weights.append(weight)
		total+=weight
	var roll: float=tactics_rng.randf()*total
	for index in pool.size():
		roll-=weights[index]
		if roll<=0.0: return pool[index]
	return pool[-1]

## How much the guardian wants an attack right now: its place in the designed list, the distance
## to the ronin, what it has learned about him, and variety.
func attack_weight(name: String,distance: float) -> float:
	var tags: Array=attack_tags(name)
	var sequence: Array=attacks()
	var weight: float=float(sequence.count(name))
	# The designed rhythm stays the likeliest: the attack that comes next in the list is favoured;
	# what the guardian has learned only bends it.
	if name==sequence[pattern_index%sequence.size()]: weight*=rhythm_bonus
	# Its big moves come back only after a few others.
	if tags.has("finisher") and history.has(name) and history.size()-1-history.rfind(name)<finisher_gap: return 0.0
	# Reading the ronin bends the choice, never more than twice either way: the distance first...
	var lean: float=1.0
	if tags.has("close"): lean*=1.6 if distance<200.0 else (.6 if distance>380.0 else 1.0)
	if tags.has("reach"): lean*=1.4 if distance>260.0 else .85
	if tags.has("ranged"): lean*=1.3 if distance>320.0 else .85
	# ...then his habits, as one bonus for everything the attack is good against.
	var bonus: float=0.0
	if tags.has("reach") or tags.has("ranged"): bonus+=.4*habits.far
	if tags.has("area"): bonus+=.5*habits.dash+.3*habits.parry
	if tags.has("anti_air"): bonus+=.6*habits.air
	if tags.has("counter"): bonus+=.6*habits.press
	if not parryable(name): bonus+=.5*habits.parry
	lean*=1.0+minf(bonus,.8)
	if name==last_parried: lean*=.5
	weight*=clampf(lean,.4,2.0)
	# Variety: rarely twice in a row, never three times.
	if not history.is_empty() and history[-1]==name: weight*=.3
	if history.size()>=2 and history[-1]==name and history[-2]==name: weight=0.0
	return maxf(weight,0.0)

func _on_ronin_parried(_at: Vector2) -> void:
	if health.dead or not active: return
	habits.parry=minf(1.0,habits.parry+.34)
	last_parried=action

## Watches the ronin: how far he keeps, whether he jumps, dashes through its attacks or presses in.
func _learn(delta: float) -> void:
	if not is_instance_valid(player) or player.get("fsm")==null or player.fsm==null: return
	for key in habits: habits[key]=maxf(0.0,habits[key]-habits[key]*delta/15.0)
	var distance: float=absf(player.position.x-position.x)
	habits.far=lerpf(habits.far,1.0 if distance>380.0 else 0.0,delta*.25)
	habits.air=lerpf(habits.air,0.0 if player.is_on_floor() else 1.0,delta*.3)
	var ronin: String=player.fsm.state_name
	if ronin in ["Attack","HeavyAttack","RisingCut"] and distance<170.0: habits.press=minf(1.0,habits.press+delta*.6)
	if state=="attack" and not _dash_noted and ronin=="Dash" and distance<180.0:
		_dash_noted=true
		habits.dash=minf(1.0,habits.dash+.35)

## True while the ronin is recovering from a cut that hit nothing, within `reach`.
func ronin_whiffed(reach: float) -> bool:
	return is_instance_valid(player) and player.has_method("whiffing") and player.whiffing() and absf(player.position.x-position.x)<reach

func current_telegraph() -> float:
	# Every warning lasts between 0.4 and 0.8 seconds, even when the guardian is enraged.
	return clampf(telegraph_time(action)*tempo,.4,.8)

func _physics_process(delta: float) -> void:
	if state=="aborted": return
	taunt_left=maxf(0.0,taunt_left-delta)
	# Always the ronin of the "player" group, never a stale reference.
	var found=get_tree().get_first_node_in_group("player")
	if found!=null and state!="dormant": player=found
	age+=delta
	clock+=delta
	since_hit+=delta
	if health.dead:
		if state=="dying" and clock>=defeat_seconds(): state="defeated"
		if not flying(): velocity.y=minf(780,velocity.y+1450*delta)
		velocity.x=move_toward(velocity.x,0,900*delta)
		move_and_slide()
		return
	if state=="dormant": return
	if state=="intro":
		if clock>=profile.intro_seconds:
			active=true
			player.locked=false
			_set_hurt(true)
			intro_finished.emit()
			state="idle"
			clock=0
		return
	if not is_instance_valid(player) or player.health.dead:
		strike.disable()
		return
	if since_hit>1.2: stagger=maxf(0.0,stagger-stagger_decay*delta)
	_learn(delta)
	match state:
		"idle":
			step_idle(delta)
			# A cut that misses close by is answered sooner (the warning still comes in full).
			if ronin_whiffed(170.0): clock+=delta*1.5
			if clock>=idle_seconds*tempo: _choose()
		"telegraph":
			step_telegraph(delta)
			if clock>=current_telegraph():
				state="attack"
				clock=0
				begin_attack(action)
				Sound.play(attack_sound(action),-7)
				# The controller feels every guardian attack as it is released.
				Controls.rumble(.15,.35,.12)
		"attack":
			step_attack(delta)
			if clock>=attack_time(action):
				strike.disable()
				end_attack(action)
				state="recover"
				clock=0
		"recover":
			step_recover(delta)
			# A ronin who dashes through to its back is followed with the eyes at once.
			var side: float=signf(player.position.x-position.x)
			if side!=0.0 and _side!=0.0 and side!=_side: _face_player()
			_side=side
			if clock>=recovery_time(action)*tempo+extra_recovery:
				if phase_pending>phase:
					_begin_phase(phase_pending)
				else:
					state="idle"
					clock=0
		"staggered":
			velocity.x=move_toward(velocity.x,0,1800*delta)
			if clock>=stagger_time:
				state="idle"
				clock=0
				if phase_pending>phase: _begin_phase(phase_pending)
		"phase_shift":
			velocity=Vector2.ZERO if flying() else Vector2(0,velocity.y)
			if clock>=phase_seconds:
				_set_hurt(true)
				on_phase(phase)
				state="idle"
				clock=0
	if not flying(): velocity.y=minf(780,velocity.y+1450*delta)
	move_and_slide()
	position.x=clampf(position.x,arena_left,arena_right)

func _begin_phase(index: int) -> void:
	phase=index
	phase_pending=index
	state="phase_shift"
	clock=0
	strike.disable()
	_set_hurt(false)
	stagger=0.0
	var r=room()
	if is_instance_valid(r) and r.has_method("clear_boss_dangers"): r.clear_boss_dangers()
	sfx("phase",-6)
	attack_announced.emit(profile.phase_message if index==1 else phase_message(index))
	phase_changed.emit(index)

func phase_message(_index: int) -> String: return profile.phase_message

# --- Stagger, parries and hits --------------------------------------------------------------
func add_stagger(amount: float) -> void:
	if state in ["staggered","phase_shift","dying","defeated","aborted","intro"] or not active: return
	stagger=minf(stagger_max,stagger+amount)
	if stagger>=stagger_max: _enter_stagger()

func _enter_stagger() -> void:
	state="staggered"
	clock=0
	stagger=0.0
	strike.disable()
	if vanished: _set_hurt(true)
	vanished=false
	velocity.x=-facing*120
	if flying(): velocity.y=0.0
	staggered.emit()
	Sound.play("parry_stun",-4)
	attack_announced.emit(profile.display_name+" is staggered. Strike freely!")
	var r=room()
	if is_instance_valid(r) and r.get("fx")!=null:
		r.fx.ring(position+profile.body_center,Color("fff1c2"),90,.5)
		r.fx.burst(position+profile.body_center,spark_colour(),14,220)

func on_parried(_by: Node) -> void:
	if not active or health.dead or state!="attack" or not parryable(action): return
	strike.disable()
	add_stagger(parry_stagger)
	if state=="attack":
		state="recover"
		clock=0
		extra_recovery=.5
		end_attack(action)
	_sparks(10,190)

func on_hit(hit: HitData) -> void:
	since_hit=0.0
	add_stagger(hit.stagger)
	if hit.chill>0:
		# A Frozen Cut does not hold a guardian; it only bites deeper into its balance.
		var r=room()
		if is_instance_valid(r) and r.get("fx")!=null: r.fx.burst(position+profile.body_center,Color("d8f1ff"),14,210)

func _on_damaged(_amount: int,_direction: Vector2) -> void:
	var fraction: float=float(health.current)/float(health.maximum)
	for index in phase_thresholds.size():
		if fraction<=phase_thresholds[index] and phase_pending<index+1: phase_pending=index+1
	sfx("hit",-12)
	if not health.dead: _sparks(6,150)

func _sparks(amount: int,speed: float) -> void:
	var r=room()
	if not is_instance_valid(r) or r.get("fx")==null: return
	var center: Vector2=position+(profile.hurt_center if profile.hurt_size!=Vector2.ZERO else profile.body_center)
	r.fx.burst(center,spark_colour(),amount,speed)
	if amount>10:
		r.fx.ring(center,signature(),130,.7)
		r.fx.ring(center,Color("fff0c5"),76,.5)

func _die() -> void:
	_sparks(22,260)
	active=false
	vanished=false
	state="dying"
	death_angle=0.0
	clock=0
	strike.disable()
	_set_hurt(false)
	set_deferred("collision_layer",0)
	sfx("down",-4)
	on_death()
	defeated.emit()

func on_death() -> void: pass

func abort_encounter() -> void:
	active=false
	state="aborted"
	clock=0
	velocity=Vector2.ZERO
	strike.disable()
	_set_hurt(false)

# --- Helpers for the guardians -------------------------------------------------------------
func emit_hazard(spec: Dictionary) -> void:
	spec.accent=spec.get("accent",profile.accent)
	spec.source=self
	hazard_requested.emit(spec)

func melee(center: Vector2,size_value: Vector2) -> void:
	# A strike box in front of the guardian (center given facing right).
	var new_swing: bool=not strike.enabled
	strike.enable(Vector2(center.x*facing,center.y),size_value,Vector2(facing,0))
	if new_swing:
		# Each swing leaves a slash trail in the guardian's own colour.
		var r=room()
		if is_instance_valid(r) and r.get("fx")!=null and r.fx.has_method("crescent"):
			r.fx.crescent(position+Vector2(center.x*facing*.45,center.y),facing,clampf(maxf(size_value.x,size_value.y)*.55,26.0,90.0),slash_colour())

## Colour of its slash trails in the current phase.
func slash_colour() -> Color:
	var look: CharacterIdentity=identity()
	if look==null: return profile.accent
	return look.slash if phase==0 or look.phase_signatures.is_empty() else look.signature_for_phase(phase)

func stagger_ratio() -> float:
	return stagger/stagger_max
