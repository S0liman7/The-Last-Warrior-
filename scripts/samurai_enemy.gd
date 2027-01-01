extends TacticalEnemy
## Kurogane's road: ten samurai-era enemies and a straw practice dummy on one lifecycle.
## Every attack is telegraphed by a wind-up state (the visual raises a weapon and flashes "!")
## before its strike; melee strikes can be parried, shockwaves cannot.
signal shot_requested(spec: Dictionary)
const WARN_SOUND: Dictionary={"bandit":"blade_warn","archer":"bow_draw","ice_archer":"bow_draw","monk":"heavy_warn","komainu":"stone_growl","yurei":"ghost_wail","villager":"villager_moan","wolf":"wolf_growl","elite":"blade_warn","oni_guard":"heavy_warn"}
const ATTACK_SOUND: Dictionary={"bandit":"blade_swing","monk":"heavy_swing","komainu":"pounce","yurei":"ghost_dive","villager":"grab","wolf":"wolf_bite","elite":"blade_swing","oni_guard":"heavy_swing"}
@export var lunge_speed: float=230.0
@export_group("Cut straight up")
## The heavy ones look up: when somebody dances on their head and their patience is over, they cut
## straight up at him. How long they warn, and how long the cut lasts (seconds).
@export var rise_warning: float=.42
@export var rise_seconds: float=.22
const LOOKS_UP: Array[String]=["monk","elite","oni_guard"]
## Target fixed when an aimed attack starts, so a dodge always works.
var aim:=Vector2.ZERO
var volley_left: int=0
var volley_size: int=1
## Yūrei visibility, 0..1; a faded ghost cannot be cut.
var fade: float=1.0
var fade_clock: float=0.0
var combo_hit: int=0
var regen_clock: float=0.0
var landed_once: bool=false
## Wind-ups so far: every fourth bandit wind-up is a feint.
var windups: int=0
var feinting: bool=false
## Seconds before a wolf may hop clear of a cut again; how many times it has.
var evade_left: float=0.0
var evades: int=0
## When an elite last blocked cuts (two in quick succession bring a riposte).
var blocks: Array[float]=[]
## Kunai he has seen coming (a bandit knocks every second one out of the air).
var blades_seen: int=0
## Blows on the head so far (the oni guard).
var head_blows: int=0

func _ready() -> void:
	super()
	if kind=="yurei":
		# Ghosts drift through walls and floors.
		collision_mask=0
		motion_mode=CharacterBody2D.MOTION_MODE_FLOATING
	if kind=="komainu": state="dormant"
	# (A straw target has 999 points: no row of dots can show them.)
	if kind=="dummy": pips.visible=false
	strike.damage=RoninPath.blow(profile.heavy_blow,Progress.path())
	fade_clock=fmod(float(get_instance_id()%997)*.37,3.6)

## (Launched, a ghost has weight like anybody else.)
func flying() -> bool: return kind=="yurei" and not tumble.tumbling()
func super_armor() -> bool: return kind=="oni_guard"

func sees_player() -> bool:
	# A ghost drifts through walls, so it also sees through them.
	if kind!="yurei": return super()
	if not is_instance_valid(player) or player.health.dead or player.locked: return false
	return position.distance_to(player.position)<=profile.awareness and visible_in_camera()

func guarding() -> bool:
	if not active: return false
	if kind=="monk": return state in ["rest","approach"]
	if kind=="elite": return state in ["rest","approach","guard"]
	return false

func accepts_directional_hit(direction: Vector2) -> bool:
	if guarding() and direction.x*facing< -.1:
		block_flash=.18
		Sound.play("guard_block",-11)
		var fx=effects()
		if fx!=null: fx.burst(position+Vector2(facing*14,-36),Color("fff1c2"),5,120)
		# An elite who has turned two cuts in quick succession answers at once.
		if kind=="elite":
			blocks.append(age)
			blocks=blocks.filter(func(at: float) -> bool: return age-at<1.5)
			if blocks.size()>=2 and may_strike():
				blocks.clear()
				_face()
				combo_hit=0
				change("windup")
		return false
	return true

## A thrown blade he sees coming is knocked out of the air: always by the castle's samurai, every
## second time by a bandit. Never while he strikes, reels, looks the other way or has not noticed him.
func turns_aside(hit: HitData) -> bool:
	if not active or hit.direction.x*facing> -.1 or not bool(RoninPath.info(Progress.path()).brace): return false
	if state not in ["approach","guard"]: return false
	match kind:
		"elite","oni_guard": pass
		"bandit":
			blades_seen+=1
			if blades_seen%2==0: return false
		_: return false
	block_flash=.18
	Sound.play("guard_block",-11,1.25)
	var fx=effects()
	if fx!=null: fx.burst(position+Vector2(facing*14,-36),Color("fff1c2"),5,120)
	return true

## His patience is over: he strikes back at once, with a shorter warning. An archer hops clear, a
## ghost fades and comes from behind, a heavy one cuts straight up at whoever is over his head.
func answer() -> void:
	_face()
	if kind in LOOKS_UP and _dy()< -50.0 and absf(_dx())<80.0:
		if may_strike(): change("rise_windup")
		return
	match kind:
		"dummy": return
		"archer","ice_archer":
			if _ground_behind(): change("retreat")
			else:
				aim=player.global_position+Vector2(0,-30)
				change("windup")
				clock=_head_start()
			return
		"yurei":
			change("slip")
			return
		"komainu": aim=player.position
		"elite": combo_hit=0
	if not may_strike(): return
	feinting=false
	change("windup")
	clock=_head_start()

## How far into the wind-up an answer starts: up to a third, and never less than .3 s to see it.
func _head_start() -> float:
	return clampf(profile.warning_seconds-.3,0.0,profile.warning_seconds*.3)

func accepts_hit() -> bool:
	if kind=="komainu" and state=="dormant":
		# Striking the statue wakes it; the stone itself shrugs the blow off.
		_wake()
		return false
	if kind=="komainu" and state=="waking": return false
	if kind=="yurei" and fade<.5: return false
	return super()

func change(next: String) -> void:
	# His answer is over: he can be driven back again.
	if next=="recover" and state not in ["hurt","stunned"]:
		braced_left=0.0
		pressed_in=0
	# (Only the cut straight up never costs two seals.)
	if next=="rise": strike.damage=1
	elif state=="rise": strike.damage=RoninPath.blow(profile.heavy_blow,Progress.path())
	state=next
	clock=0
	strike.disable()
	landed_once=false
	if next in ["windup","thrust_windup","slam_windup","rise_windup"]: Sound.play(WARN_SOUND.get(kind,""),-12)
	if next in ["attack","thrust","rise"]: Sound.play(ATTACK_SOUND.get(kind,""),-11)

func _dx() -> float: return player.position.x-position.x
func _dy() -> float: return player.position.y-position.y
func _face() -> void:
	if absf(_dx())>2: facing=1 if _dx()>0 else -1
func _ground_ahead(distance: float) -> bool:
	var hit:=ground_at(position.x+facing*distance,position.y-30)
	return not hit.is_empty() and absf(hit.position.y-position.y)<40

## Solid floor a hop behind (an evading wolf never jumps off a ledge or onto a shrine).
func _ground_behind() -> bool:
	var spot:=Vector2(position.x-facing*90,position.y)
	var hit:=ground_at(spot.x,position.y-30)
	return not hit.is_empty() and absf(hit.position.y-position.y)<24 and checkpoint_clear(spot)

func step(delta: float,seen: bool) -> void:
	if state in ["rise_windup","rise"]:
		_rise(delta)
		return
	match kind:
		"bandit": _bandit(delta,seen)
		"archer": _archer(delta,seen,1,430.0)
		"ice_archer": _archer(delta,seen,2,470.0)
		"monk": _monk(delta,seen)
		"komainu": _komainu(delta,seen)
		"yurei": _yurei(delta,seen)
		"villager": _villager(delta,seen)
		"wolf": _wolf(delta,seen)
		"elite": _elite(delta,seen)
		"oni_guard": _oni(delta,seen)
		_: _dummy(delta)

## The weapon goes down beside his leg, then straight up over his head.
func _rise(delta: float) -> void:
	walk(0,delta)
	if state=="rise_windup":
		if clock>=rise_warning: change("rise")
		return
	var tall: float=profile.body_size.y
	if clock<rise_seconds:
		if not strike.enabled and effects()!=null: effects().crescent(position+Vector2(facing*4,-tall-20),facing,tall*.85,profile.accent)
		strike.enable(Vector2(facing*4,-tall-24),Vector2(96,tall+34),Vector2(signf(_dx()) if _dx()!=0 else float(facing),0))
	else: strike.disable()
	if clock>rise_seconds+.12: change("recover")

# --- Bamboo Forest ---------------------------------------------------------------------------
func _bandit(delta: float,seen: bool) -> void:
	match state:
		"rest":
			walk(facing*profile.patrol_speed,delta)
			if velocity.x==0 or (position.x-home.x)*facing>90: facing*=-1
			if seen and absf(_dx())<260 and absf(_dy())<70: _face(); change("approach")
		"approach":
			_face()
			var near: bool=absf(_dx())<78 and absf(_dy())<60
			if ronin_whiffed(120.0) and may_strike():
				# A cut that missed: strike back at once.
				_windup()
			elif near and may_strike():
				_windup()
			elif near:
				# Two others are already striking: wait a step back for a turn.
				walk(-facing*40,delta)
			else:
				walk(facing*95,delta)
			if not seen or absf(_dx())>380: change("rest")
		"windup":
			walk(0,delta)
			if feinting and clock>=profile.warning_seconds*.55:
				# The feint: the blade comes up, then he steps back instead of striking.
				change("feint")
			elif clock>=profile.warning_seconds: change("attack")
		"feint":
			walk(-facing*110,delta)
			if clock>.3: change("approach")
		"attack":
			walk(facing*lunge_speed,delta)
			strike.enable(Vector2(facing*30,-26),Vector2(58,28),Vector2(facing,0))
			if clock>.22 or velocity.x==0: change("recover")
		"recover":
			walk(0,delta)
			if clock>=profile.recovery_seconds: change("approach" if seen else "rest")

## A bandit's wind-up; every fourth one is a feint (a careless parry is wasted on it).
func _windup() -> void:
	windups+=1
	feinting=kind=="bandit" and windups%4==2
	change("windup")

func _archer(delta: float,seen: bool,volley: int,speed: float) -> void:
	match state:
		"rest":
			walk(0,delta)
			if seen and absf(_dx())<560:
				_face()
				var back: Dictionary=ground_at(position.x-facing*80,position.y-30)
				var safe_back: bool=not back.is_empty() and absf(back.position.y-position.y)<24
				if absf(_dx())<130 and is_on_floor() and safe_back: change("retreat")
				elif clock>.5:
					# Aimed where a running ronin will be, fixed now so a dodge still works.
					aim=lead_target(speed)
					change("windup")
		"retreat":
			# A hop away from the blade, only where there is ground to land on.
			if clock<.02: velocity=Vector2(-facing*190,-300)
			velocity.y=minf(700,velocity.y+1450*delta)
			if is_on_floor() and clock>.12:
				velocity.x=0
				change("rest")
		"windup":
			walk(0,delta)
			facing=1 if aim.x>position.x else -1
			if clock>=profile.warning_seconds:
				volley_size=volley
				volley_left=volley
				change("attack")
		"attack":
			walk(0,delta)
			if volley_left>0 and clock>=(volley_size-volley_left)*.22:
				_loose(speed)
				volley_left-=1
			if volley_left<=0 and clock>.25: change("recover")
		"recover":
			walk(0,delta)
			if clock>=profile.recovery_seconds: change("rest")

func _loose(speed: float) -> void:
	var origin: Vector2=global_position+Vector2(facing*16,-34)
	var motion: Vector2=(aim-origin).normalized()*speed
	# An arrow never flies backwards out of the bow.
	if motion.x*facing<0: motion.x=absf(motion.x)*facing
	shot_requested.emit({"at":origin,"motion":motion,"style":"ice_arrow" if kind=="ice_archer" else "arrow"})
	Sound.play("bow_release",-10)

# --- Mountain Temple -------------------------------------------------------------------------
func _monk(delta: float,seen: bool) -> void:
	match state:
		"rest":
			walk(0,delta)
			if seen: _face(); change("approach")
		"approach":
			_face()
			walk(facing*42 if absf(_dx())>92 else 0.0,delta)
			if ronin_whiffed(124.0) and may_strike(): change("windup")
			elif absf(_dx())<104 and absf(_dy())<70 and clock>.5 and may_strike(): change("windup")
			elif not seen and clock>1.5: change("rest")
		"windup":
			walk(0,delta)
			if clock>=profile.warning_seconds: change("attack")
		"attack":
			walk(0,delta)
			if clock>.08 and clock<.26: strike.enable(Vector2(facing*48,-34),Vector2(72,62),Vector2(facing,0))
			else: strike.disable()
			if clock>.1 and not landed_once:
				landed_once=true
				var fx=effects()
				if fx!=null: fx.dust(position+Vector2(facing*70,0),0,5,1.0)
			if clock>.34: change("recover")
		"recover":
			walk(0,delta)
			if clock>=profile.recovery_seconds: change("approach" if seen else "rest")

func _wake() -> void:
	if state!="dormant": return
	change("waking")
	Sound.play("stone_crack",-8)
	var fx=effects()
	if fx!=null: fx.burst(position+profile.body_center,Color("b9bcc2"),10,140)

func _komainu(delta: float,seen: bool) -> void:
	match state:
		"dormant":
			walk(0,delta)
			if seen and absf(_dx())<210 and absf(_dy())<80: _wake()
		"waking":
			walk(0,delta)
			if is_instance_valid(player): _face()
			if clock>.65: change("rest")
		"rest":
			# An awake lion stalks closer until the ronin is within pouncing range.
			if seen: _face()
			walk(facing*70 if seen and absf(_dx())>260 else 0.0,delta)
			if seen and absf(_dx())<320 and absf(_dy())<90 and clock>.45:
				aim=player.position
				change("windup")
		"windup":
			walk(0,delta)
			if clock>=profile.warning_seconds:
				velocity=Vector2(clampf((aim.x-position.x)*1.6,-290,290),-390)
				change("attack")
		"attack":
			velocity.y=minf(700,velocity.y+1450*delta)
			strike.enable(Vector2(facing*10,-24),Vector2(56,38),Vector2(facing,0))
			if clock>.12 and is_on_floor():
				var fx=effects()
				if fx!=null: fx.dust(position,0,7,1.3)
				Sound.play("stone_land",-8)
				velocity.x=0
				change("recover")
			elif clock>1.3: change("recover")
		"recover":
			walk(0,delta)
			if clock>=profile.recovery_seconds: change("rest")

# --- Lantern Swamp ---------------------------------------------------------------------------
func _yurei(delta: float,seen: bool) -> void:
	fade_clock+=delta
	# Visible for 2.4 s, faded for 1.2 s while drifting; always visible when attacking or hurt.
	var drifting: bool=state=="rest"
	var want: float=.15 if drifting and fmod(fade_clock,3.6)>2.4 else 1.0
	if state=="slip": want=0.0
	fade=move_toward(fade,want,delta*(6.0 if state=="slip" else 3.0))
	match state:
		"slip":
			# Out of sight, and back behind him.
			velocity=velocity.lerp(Vector2.ZERO,minf(1.0,delta*8.0))
			if clock>.5:
				position=player.position+Vector2(-player.facing*150,-60)
				velocity=Vector2.ZERO
				fade_clock=0.0
				change("rest")
				clock=.7
		"rest":
			var goal: Vector2=home
			if is_instance_valid(player) and (seen or position.distance_to(player.position)<profile.awareness*.8) and not player.health.dead:
				_face()
				goal=player.position+Vector2(-facing*140,-70)
			velocity=velocity.lerp((goal-position).limit_length(60.0),minf(1.0,delta*2.5))
			if seen and fade>.9 and absf(_dx())<230 and clock>1.4:
				aim=player.position+Vector2(0,-24)
				change("windup")
		"windup":
			velocity=velocity.lerp(Vector2(0,-12),minf(1.0,delta*6))
			facing=1 if aim.x>position.x else -1
			if clock>=profile.warning_seconds:
				velocity=(aim-position).normalized()*300
				change("attack")
		"attack":
			strike.enable(Vector2(0,-22),Vector2(36,44),Vector2(signf(velocity.x) if velocity.x!=0 else float(facing),0))
			if clock>.55: change("recover")
		"recover":
			velocity=velocity.lerp(Vector2.ZERO,minf(1.0,delta*4))
			if clock>=profile.recovery_seconds: change("rest")

func _villager(delta: float,seen: bool) -> void:
	match state:
		"rest":
			walk(facing*profile.patrol_speed,delta)
			if velocity.x==0 or (position.x-home.x)*facing>70: facing*=-1
			if seen: _face(); change("approach")
		"approach":
			_face()
			walk(facing*50,delta)
			if absf(_dx())<76 and absf(_dy())<60: change("windup")
			elif not seen and clock>2.0: change("rest")
		"windup":
			walk(0,delta)
			if clock>=profile.warning_seconds: change("attack")
		"attack":
			walk(facing*170,delta)
			strike.enable(Vector2(facing*22,-30),Vector2(44,34),Vector2(facing,0))
			if clock>.26 or velocity.x==0: change("recover")
		"recover":
			walk(0,delta)
			if clock>=profile.recovery_seconds: change("approach" if seen else "rest")

# --- Frozen Pass -----------------------------------------------------------------------------
func _wolf(delta: float,seen: bool) -> void:
	match state:
		"rest":
			walk(facing*profile.patrol_speed,delta)
			if velocity.x==0 or (position.x-home.x)*facing>110: facing*=-1
			if seen: _face(); change("approach")
		"approach":
			_face()
			evade_left=maxf(0.0,evade_left-delta)
			if evade_left<=0 and ronin_winding_up(120.0) and _ground_behind():
				# A quick beast: every other time it hops clear of a cut it sees coming.
				evades+=1
				evade_left=2.0
				if evades%2==1:
					change("evade")
					return
			walk(facing*215,delta)
			if absf(_dx())<140 and absf(_dy())<60 and _ground_ahead(minf(absf(_dx())+40,160)) and may_strike(): change("windup")
			elif not seen and clock>1.5: change("rest")
		"evade":
			if clock<.02: velocity=Vector2(-facing*230,-220)
			velocity.y=minf(700,velocity.y+1450*delta)
			if clock>.15 and is_on_floor():
				velocity.x=0
				change("approach")
			elif clock>1.0: change("approach")
		"windup":
			walk(0,delta)
			if clock>=profile.warning_seconds:
				velocity=Vector2(facing*310,-300)
				change("attack")
		"attack":
			velocity.y=minf(700,velocity.y+1450*delta)
			strike.enable(Vector2(facing*16,-18),Vector2(46,26),Vector2(facing,0))
			if clock>.1 and is_on_floor():
				velocity.x=0
				change("recover")
			elif clock>1.0: change("recover")
		"recover":
			walk(0,delta)
			if clock>=profile.recovery_seconds: change("approach" if seen else "rest")

# --- Burning Castle --------------------------------------------------------------------------
func _elite(delta: float,seen: bool) -> void:
	match state:
		"rest":
			walk(0,delta)
			if seen: _face(); change("approach")
		"approach":
			_face()
			var d: float=absf(_dx())
			walk(facing*80 if d>96 else 0.0,delta)
			if (ronin_whiffed(120.0) or (d<100 and absf(_dy())<60 and clock>.35)) and may_strike():
				combo_hit=0
				change("windup")
			elif d>150 and d<320 and absf(_dy())<50 and clock>.9 and _ground_ahead(170): change("thrust_windup")
			elif not seen and clock>2.0: change("rest")
		"windup":
			walk(0,delta)
			if clock>=profile.warning_seconds: change("attack")
		"attack":
			walk(facing*90 if clock<.12 else 0.0,delta)
			if clock<.16: strike.enable(Vector2(facing*34,-30),Vector2(62,34),Vector2(facing,0))
			else: strike.disable()
			if clock>.3:
				combo_hit+=1
				change("combo_pause" if combo_hit<2 else "recover")
		"combo_pause":
			walk(0,delta)
			if clock>.16: change("attack")
		"thrust_windup":
			walk(0,delta)
			if clock>=.6: change("thrust")
		"thrust":
			walk(facing*380,delta)
			strike.enable(Vector2(facing*36,-28),Vector2(64,20),Vector2(facing,0))
			if clock>.3 or velocity.x==0: change("recover")
		"recover":
			walk(0,delta)
			if clock>=profile.recovery_seconds: change("guard")
		"guard":
			walk(0,delta)
			if seen: _face()
			if clock>.6: change("approach" if seen else "rest")

func _oni(delta: float,seen: bool) -> void:
	match state:
		"rest":
			walk(0,delta)
			if seen: _face(); change("approach")
		"approach":
			_face()
			var d: float=absf(_dx())
			walk(facing*34 if d>110 else 0.0,delta)
			if (ronin_whiffed(140.0) or (d<125 and absf(_dy())<70 and clock>.6)) and may_strike(): change("windup")
			elif d>=125 and d<420 and absf(_dy())<70 and clock>2.2: change("slam_windup")
			elif not seen and clock>2.5: change("rest")
		"windup":
			walk(0,delta)
			if clock>=profile.warning_seconds: change("attack")
		"attack":
			walk(0,delta)
			if clock>.06 and clock<.3: strike.enable(Vector2(facing*58,-30),Vector2(116,44),Vector2(facing,0))
			else: strike.disable()
			if clock>.45: change("recover")
		"slam_windup":
			walk(0,delta)
			if clock>=1.0:
				# The club splits the ground: a shockwave runs along the floor. Jump it.
				hazard_requested.emit({"kind":"surge","at":Vector2(position.x+facing*60,position.y),"warning":.25,"duration":1.1,"size":Vector2(54,46),"velocity":Vector2(facing*260,0),"accent":profile.accent,"emitter":weakref(self)})
				var fx=effects()
				if fx!=null: fx.dust(position+Vector2(facing*60,0),0,8,1.4)
				Sound.play("heavy_slam",-6)
				change("slam")
		"slam":
			walk(0,delta)
			if clock>.4: change("recover")
		"recover":
			walk(0,delta)
			if clock>=profile.recovery_seconds: change("approach" if seen else "rest")

# --- Dojo ------------------------------------------------------------------------------------
func _dummy(delta: float) -> void:
	walk(0,delta)
	regen_clock+=delta
	hurt_left=maxf(0,hurt_left-delta)
	if regen_clock>2.5 and health.current<health.maximum:
		health.current=health.maximum
		health.changed.emit(health.current,health.maximum)

func _hurt(amount: int,direction: Vector2) -> void:
	if health.dead: return
	if kind=="dummy":
		# A straw target only sways; it never fights back.
		regen_clock=0
		hurt_left=.25
		pips.flash()
		Sound.play("impact",-16)
		var fx=effects()
		if fx!=null: fx.burst(position+profile.body_center,Color("e8c97a"),6,140)
		return
	if super_armor() and state!="stunned" and not tumble.tumbling():
		# Ordinary cuts do not stagger the oni guard; only the Iaido Strike or a parry does.
		block_flash=.12
		pips.flash()
		Sound.play("impact",-14)
		var fx=effects()
		if fx!=null: fx.burst(position+profile.body_center,profile.accent.lightened(.3),5,130)
		return
	super(amount,direction)

func on_hit(hit: HitData) -> void:
	if kind=="dummy":
		_lift(hit,straw_push(hit))
		return
	if super_armor() and not hit.guard_break and not health.dead and not tumble.tumbling() and not tumble.lifts(hit):
		# Only a launcher moves the oni guard. But every second blow on the head makes him look up.
		if hit.from_above and can_brace():
			head_blows+=1
			if head_blows%2==0 and state not in STRIKE_STATES: answer()
		return
	super(hit)

## A ghost has no body that walls or the ground would stop. Launched it falls all the same, on whatever lies
## under it; where nothing does, it catches itself.
func _tumble(delta: float) -> void:
	if kind=="yurei":
		fade=1.0
		var below:=ground_at(position.x,position.y-14.0)
		if below.is_empty() and velocity.y>0.0:
			tumble.stop()
			change("recover")
			return
		tumble.line=below.position.y if not below.is_empty() else 1e6
	super(delta)

## How far a blow drives a straw target (px/s). Those of the dojo stand fast; only a launcher lifts them.
func straw_push(_hit: HitData) -> float: return 0.0

func on_parried(by: Node) -> void:
	if kind=="dummy": return
	super(by)

## The oni guard's club is turned aside, but the oni himself does not budge.
func on_clash(by: Node2D) -> void:
	if not super_armor(): super(by)
