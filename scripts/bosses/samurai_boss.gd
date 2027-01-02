class_name SamuraiBoss
extends CharacterBody2D
## Shared lifecycle of the guardians. An intro (name card and camera pan, handled by Main when the
## room reports the encounter), telegraphed attacks (0.4-0.8 s of warning) in strings of two or
## three with a clear opening after each string, phases at health thresholds, a stagger bar that every
## blow and every parry fills (full: it reels, and can be launched once), and a death sequence. Each
## guardian script supplies its attacks; its profile (bosses/<id>.tres) holds its rhythm.
signal defeated
signal intro_finished
signal projectile_requested(at: Vector2,motion: Vector2,wave: bool)
signal hazard_requested(spec: Dictionary)
signal attack_announced(text: String)
signal phase_changed(index: int)
signal staggered
signal last_stand_began
@export var profile: BossProfile
## It only stands there to be struck (the test room, and the tests): it takes every blow and answers none.
@export var peaceful: bool=false
@export_group("Stagger")
@export var stagger_max: float=100.0
## Seconds the guardian reels when its stagger bar is full. In that time it can be launched, once; then
## the bar is empty, and as soon as it stands again the fight goes on.
@export var stagger_time: float=2.6
## Launched it can be pushed about: how fast that push dies away (px/s²).
@export var air_drag: float=300.0
## Stagger added when one of its attacks is parried.
@export var parry_stagger: float=34.0
## Stagger lost per second while it is not being hit.
@export var stagger_decay: float=5.0
## The push when its blade is crossed by the ronin's (px/s, divided by the weight in the profile).
@export var clash_push: float=420.0
@export_group("Rhythm")
## After the last attack of a string, whatever still runs or flies gets at most this long to spend
## itself; then it is put out and the opening begins (seconds).
@export var settle_seconds: float=.8
## A parry breaks the string: the opening comes at once, and lasts this much longer (seconds).
@export var parry_opening: float=.5
## How fast a guardian that flies sinks into its opening, and climbs out of it (px/s).
@export var climb_speed: float=300.0
## Share of a blow's stagger that counts during the opening. It stands open already: it is shaken by
## parries and by cuts made while it fights, not by those made while it catches its breath.
@export_range(0.0,1.0) var rest_stagger: float=.25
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
## Attacks tagged "eyes" go forward, and its eyes stay on the ronin until this share of the warning is over: whoever
## slips behind it too soon has it in front of him again. (Never on the Traveller's path.)
@export_range(0.0,1.0) var eyes_share: float=.65
## How much likelier the next attack of the designed list is than any other.
@export var rhythm_bonus: float=3.0
## Attacks tagged "finisher" (a guardian's big moves) need this many others in between.
@export var finisher_gap: int=4
@export_group("Last stand")
## Below this share of its health a guardian fights with everything it has left: quicker, and with
## breath for more attacks in every string. (Never on the Traveller's path.)
@export_range(0.0,1.0) var last_stand_at: float=.25
@export var last_stand_tempo: float=.88
## Attacks added to each of its strings in the last stand.
@export var last_stand_extra: int=1
## Each time it has been brought to its knees, its balance needs this much more to break again.
@export var stagger_growth: float=25.0
@export_group("Shout")
## Whoever stays on its head, runs through it again and again or cuts away at it without a pause is thrown off. It
## remembers such a blow for this long; how many it puts up with is a matter of the path (RoninPath, "head").
@export var shout_memory: float=5.0
## A strike from above counts fully, and so does running right through it. A dash through the blow it is striking (a
## fair dodge), a cut in the air and a cut on the ground count for this much.
@export_range(0.0,1.0) var dodge_counts: float=.34
@export_range(0.0,1.0) var air_cut_counts: float=.34
@export_range(0.0,1.0) var cut_counts: float=.25
## How long it draws breath (the warning), and how long the shout lasts (seconds).
@export var shout_warning: float=.55
@export var shout_seconds: float=.14
## How far it carries beyond its body (px).
@export var shout_reach: float=100.0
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
## Its flight after a launcher, until it stands again. (Its state stays "staggered" all that time.)
@onready var tumble: Tumble=$Tumble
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
## The same from the path the player has chosen (RoninPath), and the attacks that path adds to every
## string.
var pace: float=1.0
var string_extra: int=0
var last_stand: bool=false
var extra_recovery: float=0.0
## Attacks still to come in this string (0: the next one begins a new string).
var string_left: int=0
## Strings begun so far: they take the lengths in the profile in turn.
var strings_begun: int=0
## True during the opening: the string is over and it stands there, out of breath.
var resting: bool=false
var death_angle: float=0.0
## The push of the last cut (px/s): it shifts a guardian by a few pixels, whatever it is doing.
var shove: float=0.0
## Lines spoken before the fight, if any (Main shows them before the name card).
var pre_dialogue: Array[String]=[]
## Seconds left of the taunt (one of its blows landed, or the ronin fell). Purely visual: the
## guardian's own figure script draws the taunt while it is not attacking.
var taunt_left: float=0.0
## Taunts played so far (read by the tests).
var taunts: int=0
## The blows of the last seconds that it has no other answer to (x: when, y: how much each counts), and its shouts
## so far.
var provocations: Array[Vector2]=[]
var shouts: int=0
## How tall the ronin is (px).
const TALL: float=50.0
## On which side of it the dash began that it is watching (0: he does not dash), and whether that dash counts already.
var _dash_side: float=0.0
var _dash_counted: bool=false
var ember_clock: float=0.0

# Compatibility with the room, the HUD and older fixtures.
var phase_two: bool:
	get: return phase>=1
var attack: Area2D:
	get: return strike

func _ready() -> void:
	add_to_group("boss")
	# Every duel against the same guardian starts from the same dice, so fights replay alike.
	tactics_rng.seed=hash(profile.id)
	health.configure(RoninPath.boss_health(profile.health_points,Progress.path()))
	pace=float(RoninPath.info(Progress.path()).boss_pace)
	string_extra=int(RoninPath.info(Progress.path()).string)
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
	tumble.thrown.connect(_on_thrown)
	tumble.landed.connect(_on_landed)
	strike.damage=1
	for mark: Array in [["HeavyMark",preload("res://scripts/bosses/heavy_mark.gd")],["LaunchMark",preload("res://scripts/launch_mark.gd")]]:
		var sign:=Node2D.new()
		sign.name=mark[0]
		sign.set_script(mark[1])
		add_child(sign)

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
## Its heavy blows cost two health seals; a red mark hangs over it while it winds one up.
func heavy(_name: String) -> bool: return false
func warning(_name: String) -> String: return "Watch the warning, then strike while it recovers."
func on_phase(_index: int) -> void: pass
func flying() -> bool: return profile.flying
func defeat_seconds() -> float: return profile.defeat_seconds
## What each attack is good for, used to pick the next one: "close" (needs the ronin near),
## "reach" (closes a gap), "ranged" (from afar), "area" (covers ground, cannot be parried away),
## "anti_air" (catches a jumping ronin), "counter" (punishes a ronin who keeps cutting),
## "finisher" (a big move that needs a few others in between), "opener" (it only sets something
## going for the attack after it, so it never ends a string). And "eyes": see eyes_share.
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
	return active and not vanished and state not in ["intro","phase_shift","dying","defeated","aborted"] and not getting_up()

func accepts_directional_hit(_direction: Vector2) -> bool: return true
## Standing in a guard that answers frontal blows.
func guarding() -> bool: return false

## Whether the harder ways of fighting are on (everywhere but on the Traveller's path).
func fierce() -> bool: return bool(RoninPath.info(Progress.path()).brace)

## Between two attacks a guardian has its eyes on the ronin: it knocks a thrown blade out of the air.
## While it winds up, strikes, reels or stands open, the kunai finds its mark.
func turns_aside(_hit: HitData) -> bool:
	if not active or vanished or not fierce(): return false
	if state!="idle" and (state!="recover" or resting): return false
	Sound.play("guard_block",-9,1.25)
	var r=room()
	if is_instance_valid(r) and r.get("fx")!=null: r.fx.burst(position+profile.body_center+Vector2(facing*profile.body_size.x*.5,0),spark_colour(),6,150)
	return true

## Everything that makes it quicker or slower: its phase, the path, and its last stand.
func quickness() -> float:
	return tempo*pace*(last_stand_tempo if last_stand else 1.0)

## True while the ronin kneels for a Healing Breath in front of a guardian that will not wait.
func ronin_kneels() -> bool:
	return fierce() and is_instance_valid(player) and player.has_method("kneeling") and player.kneeling()

func _face_player() -> void:
	if is_instance_valid(player) and absf(player.position.x-position.x)>4: facing=1 if player.position.x>position.x else -1

func _choose() -> void:
	if string_left<=0:
		string_left=string_length()
		strings_begun+=1
	var sequence: Array=attacks()
	var follow: String=str(chains().get(action,""))
	if not follow.is_empty() and sequence.has(follow) and not history.is_empty() and history[-1]==action:
		# A chained attack comes at once (out of the smoke, the ambush).
		action=follow
	elif adaptive and is_instance_valid(player):
		action=pick_attack(sequence)
	else:
		action=sequence[pattern_index%sequence.size()]
	string_left-=1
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

## How many attacks the string that begins now has: the number in its profile, what the path adds, and
## one more in its last stand.
func string_length() -> int:
	var length: int=profile.strings[strings_begun%profile.strings.size()] if not profile.strings.is_empty() else 1
	return length+string_extra+(last_stand_extra if last_stand else 0)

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
	# The last attack of a string is a blow of its own, never a move that only prepares another.
	if string_left==1 and (tags.has("opener") or chains().has(name)): return 0.0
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
	# Kneeling in front of a guardian calls for the attack that gets there first.
	if ronin_kneels(): lean*=1.7 if tags.has("reach") or tags.has("ranged") else .7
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
	if (player.cutting() or ronin=="HeavyAttack") and distance<170.0: habits.press=minf(1.0,habits.press+delta*.6)
	if state=="attack" and not _dash_noted and ronin=="Dash" and distance<180.0:
		_dash_noted=true
		habits.dash=minf(1.0,habits.dash+.35)

## True while the ronin is recovering from a cut that hit nothing, within `reach`.
func ronin_whiffed(reach: float) -> bool:
	return is_instance_valid(player) and player.has_method("whiffing") and player.whiffing() and absf(player.position.x-position.x)<reach

func current_telegraph() -> float:
	# Every warning lasts between 0.4 and 0.8 seconds, even when the guardian is enraged.
	return clampf(telegraph_time(action)*quickness(),.4,.8)

func _physics_process(delta: float) -> void:
	if state=="aborted":
		_come_down(delta)
		return
	taunt_left=maxf(0.0,taunt_left-delta)
	if last_stand and active and not vanished:
		# Its strength burns away in sparks.
		ember_clock-=delta
		if ember_clock<=0:
			ember_clock=.16
			var r=room()
			if is_instance_valid(r) and r.get("fx")!=null: r.fx.burst(position+profile.body_center+Vector2(randf_range(-14,14),0),signature(),1,70)
	# Always the ronin of the "player" group, never a stale reference.
	var found=get_tree().get_first_node_in_group("player")
	if found!=null and state!="dormant": player=found
	age+=delta
	clock+=delta
	since_hit+=delta
	if health.dead:
		if state=="dying" and clock>=defeat_seconds(): state="defeated"
		if not flying() or not is_inf(tumble.line): velocity.y=minf(780,velocity.y+1450*delta)
		velocity.x=move_toward(velocity.x,0,900*delta)
		tumble.fall_dead(delta)
		move_and_slide()
		tumble.stop_at_line()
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
		_come_down(delta)
		return
	if since_hit>1.2: stagger=maxf(0.0,stagger-stagger_decay*delta)
	_learn(delta)
	_watch_the_dash()
	if not provocations.is_empty() and not peaceful: _look_up()
	match state:
		"idle":
			# (A peaceful one does not step back: it stands there, within reach.)
			if peaceful:
				_face_player()
				step_rest(delta)
			else: step_idle(delta)
			# A cut that misses close by is answered sooner (the warning still comes in full).
			if ronin_whiffed(170.0): clock+=delta*1.5
			if ronin_kneels(): clock+=delta*2.0
			if clock>=idle_seconds*quickness() and not peaceful: _choose()
		"telegraph":
			step_telegraph(delta)
			if clock<current_telegraph()*eyes_share and fierce() and attack_tags(action).has("eyes"): _face_player()
			if clock>=current_telegraph():
				state="attack"
				clock=0
				strike.damage=RoninPath.blow(heavy(action),Progress.path())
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
				resting=false
				clock=0
		"recover":
			_recover(delta)
		"staggered": _reel(delta)
		"phase_shift":
			velocity=Vector2.ZERO if flying() else Vector2(0,velocity.y)
			if clock>=phase_seconds:
				_set_hurt(true)
				on_phase(phase)
				state="idle"
				clock=0
	if not flying() and state!="staggered": velocity.y=minf(780,velocity.y+1450*delta)
	if shove!=0.0:
		move_and_collide(Vector2(shove*delta,0))
		shove=move_toward(shove,0.0,1600.0*delta)
	_move()

func _move() -> void:
	move_and_slide()
	position.x=clampf(position.x,arena_left,arena_right)
	if state!="staggered" and not tumble.tumbling(): return
	tumble.stop_at_line()
	if tumble.grounded() and velocity.y>=0.0: tumble.touch()

# --- The rhythm: two or three attacks, then an opening ----------------------------------------------
## After an attack. Inside a string it only catches its balance and goes on; after the last attack it
## stands open.
func _recover(delta: float) -> void:
	if resting: step_rest(delta)
	else: step_recover(delta)
	# A ronin who dashes through to its back is followed with the eyes at once.
	var side: float=signf(player.position.x-position.x)
	if side!=0.0 and _side!=0.0 and side!=_side: _face_player()
	_side=side
	var pause: float=profile.opening_seconds*pace if resting else recovery_time(action)*quickness()*profile.link_share
	if clock<pause+extra_recovery: return
	if phase_pending>phase:
		_begin_phase(phase_pending)
	elif resting:
		state="idle"
		resting=false
		clock=0
	elif string_left>0:
		# On to the next attack, once the marks of this one have struck. A blow that landed is worth a
		# taunt first.
		if taunt_left<=0.0 and in_position() and not _dangers_left(false): _choose()
	elif clock>=settle_seconds or not _dangers_left(true):
		_open(profile.display_name+" is out of breath. Cut now, or heal.")

## The opening begins: it lowers its weapon, and nothing it left behind may hurt him any more.
func _open(words: String) -> void:
	string_left=0
	state="recover"
	resting=true
	clock=0
	_put_out()
	on_rest()
	sfx("rest",-9)
	attack_announced.emit(words)

## A parry breaks the string: the opening comes at once.
func break_string() -> void:
	end_attack(action)
	extra_recovery=parry_opening
	_open("Parried! "+profile.display_name+" is open. Cut now, or heal.")

## The opening: it stands where it is; a guardian that flies sinks within reach of a cut.
func step_rest(delta: float) -> void:
	velocity.x=move_toward(velocity.x,0,2400*delta)
	if flying(): velocity.y=clampf((floor_y-profile.rest_height-position.y)*8.0,-climb_speed,climb_speed)

## What else its string left behind (clones, wind, pillars) goes when the opening begins.
func on_rest() -> void: pass

## Ready for the next attack of the string (a flyer that came down climbs back first).
func in_position() -> bool: return true

## A flyer on its way to `goal`: it drifts there, and climbs fast while it is still low.
func hover_to(goal: Vector2,drift: float,delta: float) -> void:
	var low: bool=position.y>goal.y+40.0
	velocity=velocity.lerp((goal-position).limit_length(climb_speed if low else drift),minf(1.0,delta*(6.0 if low else 3.0)))

## One that flies stays between `highest` and `lowest` px over the floor. Reeling it falls down to the floor; from
## there it rises by itself again.
func keep_height(highest: float,lowest: float,delta: float) -> void:
	if state=="staggered" or tumble.turn>0.0 or health.dead and not is_inf(tumble.line): return
	position.y=clampf(position.y,floor_y-highest,maxf(floor_y-lowest,position.y-climb_speed*delta))

## Marks of its attacks that have not struck yet; with `running`, also whatever still burns or flies.
## (A blade that was parried back at it is no danger to the ronin.)
func _dangers_left(running: bool) -> bool:
	for danger in get_tree().get_nodes_in_group("boss_dangers"):
		if danger.cancelled or danger.get("deflected")==true: continue
		if danger.age<danger.warning_seconds or (running and danger.is_dangerous()): return true
	return false

func _put_out() -> void:
	var r=room()
	for danger in get_tree().get_nodes_in_group("boss_dangers"):
		if danger.cancelled or danger.get("deflected")==true: continue
		if is_instance_valid(r) and r.get("fx")!=null: r.fx.burst(danger.position+Vector2(0,-8),Color("8d8794"),4,50)
		danger.cancel()

func _begin_phase(index: int) -> void:
	string_left=0
	resting=false
	phase=index
	phase_pending=index
	state="phase_shift"
	clock=0
	strike.disable()
	_set_hurt(false)
	tumble.stop()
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
	string_left=0
	resting=false
	state="staggered"
	clock=0
	# Brought down once, it is on its guard: the next time takes more.
	if fierce(): stagger_max+=stagger_growth
	stagger=stagger_max
	strike.disable()
	if vanished: _set_hurt(true)
	vanished=false
	velocity.x=-facing*120
	# (One that flies falls out of the sky.)
	tumble.line=floor_y
	staggered.emit()
	Sound.play("parry_stun",-4)
	attack_announced.emit(profile.display_name+" reels. Cut freely, or launch it: "+Controls.short_text("{up} + {attack}")+".")
	var r=room()
	if is_instance_valid(r) and r.get("fx")!=null:
		r.fx.ring(position+profile.body_center,Color("fff1c2"),90,.5)
		r.fx.burst(position+profile.body_center,spark_colour(),14,220)

# --- Launched -------------------------------------------------------------------
## Whether it can be launched now: only while it reels, and only once.
func can_be_launched() -> bool: return active and state=="staggered" and not tumble.tumbling()

## It lies there after its flight, or gets up: nothing can strike it.
func getting_up() -> bool: return tumble.on_the_ground()

## How its figure is turned in the air and on the ground (PixelFigure asks for it).
func lying() -> Transform2D:
	if tumble.turn<=0.0: return Transform2D.IDENTITY
	var own: bool=profile.hurt_size!=Vector2.ZERO
	return tumble.lying(profile.hurt_size if own else profile.body_size,profile.hurt_center if own else profile.body_center,profile.topple)

## It reels (the bar runs down with the time that is left), or it is in the air, lies there and gets up.
func _reel(delta: float) -> void:
	if tumble.tumbling():
		velocity.x=move_toward(velocity.x,0,air_drag*delta)
		if tumble.step(delta): _steady(true)
		return
	velocity.x=move_toward(velocity.x,0,1800*delta)
	tumble.sink(delta)
	stagger=stagger_max*maxf(0.0,1.0-clock/stagger_time)
	if clock>=stagger_time: _steady(false)

## It stands again and the fight goes on. Whoever has just been thrown about does not wait for the next launcher.
func _steady(at_once: bool) -> void:
	tumble.stop()
	stagger=0.0
	provocations.clear()
	state="idle"
	clock=idle_seconds if at_once and fierce() else 0.0
	if phase_pending>phase: _begin_phase(phase_pending)

## The ronin is dead or gone: one that is in the air comes down all the same.
func _come_down(delta: float) -> void:
	if not tumble.tumbling(): return
	velocity.x=move_toward(velocity.x,0,air_drag*delta)
	if tumble.step(delta): stagger=0.0
	_move()

func _on_thrown() -> void: stagger=0.0

func _on_landed(slammed: bool) -> void:
	Sound.play("body_fall",-5 if slammed else -8,.75)
	if $Visual.has_method("feel_kick"): $Visual.feel_kick(Vector2(.16,-.14) if slammed else Vector2(.1,-.08))
	var r=room()
	if is_instance_valid(r) and r.get("fx")!=null: for side: float in [-1.0,1.0]: r.fx.dust(position,side,8 if slammed else 5,1.6)

## The ronin dashes past it, or whirls beside it.
func hold_up(seconds: float) -> void:
	if tumble.part=="air": tumble.hold(seconds)
func draw_in(to: Vector2,near: float,step: float) -> void:
	if tumble.part=="air": tumble.draw_in(to,near,step)

func on_parried(_by: Node) -> void:
	if not active or health.dead or state!="attack" or not parryable(action): return
	strike.disable()
	add_stagger(parry_stagger)
	if state=="attack": break_string()
	_sparks(10,190)

## Only an attack that a parry can turn is a blade that his cut can meet.
func swings_blade() -> bool:
	return active and state=="attack" and parryable(action)

## The swing was turned aside. The guardian loses nothing but that swing: no wound, no stagger.
func on_clash(by: Node2D) -> void:
	shove=(1.0 if position.x>=by.position.x else -1.0)*clash_push/profile.weight
	_sparks(8,190)

func on_hit(hit: HitData) -> void:
	since_hit=0.0
	shove=hit.direction.x*hit.knockback/profile.weight
	# (How much of a plain cut counts is a matter of the path.)
	var share: float=float(RoninPath.info(Progress.path()).shaken) if hit.kind in ["cut","dash"] else 1.0
	var reeling: bool=state=="staggered"
	add_stagger(hit.stagger*share*(rest_stagger if resting else 1.0))
	# The launcher that fills the bar launches it, too.
	if state=="staggered" and tumble.take(hit,profile.launch_share) and not reeling and tumble.tumbling():
		attack_announced.emit(profile.display_name+" is thrown off its feet!")
	# Struck from above again and again, it learns to look up.
	if hit.from_above: habits.air=minf(1.0,habits.air+.25)
	var counts: float=_provokes(hit)
	if counts>0.0: provocations.append(Vector2(age,counts))
	if hit.kind=="dash": _dash_counted=true
	if hit.chill>0:
		# A Frozen Cut does not hold a guardian; it only bites deeper into its balance.
		var r=room()
		if is_instance_valid(r) and r.get("fx")!=null: r.fx.burst(position+profile.body_center,Color("d8f1ff"),14,210)

## How much a blow counts for the shout (see shout_memory). While it stands open, all but a strike from above is no
## more than his good right.
func _provokes(hit: HitData) -> float:
	if hit.from_above: return 1.0
	if resting or state=="staggered": return 0.0
	if hit.through: return _run_through()
	if hit.kind=="cut": return air_cut_counts if hit.hang>0.0 else cut_counts
	return 0.0

func _run_through() -> float: return dodge_counts if state=="attack" else 1.0

## He dashes right through it: that counts even when his blade has found nothing. (For a moment after every blow it is
## safe, and a quick dash behind a cut falls into that moment.)
func _watch_the_dash() -> void:
	if vanished or player.get("fsm")==null or player.fsm==null or player.fsm.state_name!="Dash":
		_dash_side=0.0
		_dash_counted=false
		return
	var side: float=1.0 if player.position.x>position.x else -1.0
	if _dash_side==0.0: _dash_side=side
	if side==_dash_side or _dash_counted: return
	# (Over its head, or far below it, is not through it.)
	var above: float=position.y-player.position.y
	if above>=profile.body_size.y or above<=-TALL: return
	_dash_counted=true
	if not resting and state!="staggered": provocations.append(Vector2(age,_run_through()))

func _on_damaged(_amount: int,_direction: Vector2) -> void:
	var fraction: float=float(health.current)/float(health.maximum)
	for index in phase_thresholds.size():
		if fraction<=phase_thresholds[index] and phase_pending<index+1: phase_pending=index+1
	if not last_stand and not health.dead and fraction<=last_stand_at and bool(RoninPath.info(Progress.path()).last_stand): _make_last_stand()
	sfx("hit",-12)
	if not health.dead: _sparks(6,150)

func _make_last_stand() -> void:
	last_stand=true
	sfx("phase",-9)
	attack_announced.emit(profile.display_name+" makes a last stand.")
	last_stand_began.emit()
	var r=room()
	if is_instance_valid(r) and r.get("fx")!=null:
		r.fx.ring(position+profile.body_center,signature(),120,.6)
		r.fx.burst(position+profile.body_center,spark_colour(),18,240)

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

# --- The shout -------------------------------------------------------------------------------
## A Falling Cut costs nothing and comes from above, a cut in the air is out of its reach, and a dash right through
## it leaves it facing the wrong way. Without an answer to these a guardian could be beaten by somebody who never
## looks at what it does. So it draws breath, a sign is painted over its head stroke by stroke, and with the last
## stroke it shouts: whoever is still near is thrown off.
## Out of breath, reeling or out of sight it cannot; then it does so as soon as it can.
func _look_up() -> void:
	provocations=provocations.filter(func(blow: Vector2) -> bool: return age-blow.x<shout_memory)
	var patience: int=int(RoninPath.info(Progress.path()).head)
	if patience<=0 or provocations.reduce(func(sum: float,blow: Vector2) -> float: return sum+blow.y,0.0)<patience-.01: return
	if resting or vanished or state in ["staggered","phase_shift"]: return
	provocations.clear()
	shouts+=1
	var reach: float=maxf(profile.body_size.x,profile.body_size.y)+shout_reach*2.0
	emit_hazard({"kind":"shout","at":position+profile.body_center,"warning":shout_warning,"duration":shout_seconds,"size":Vector2(reach,reach)})
	attack_announced.emit(profile.display_name+" draws breath to shout. Get away from it!")
	sfx("warning",-6)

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
