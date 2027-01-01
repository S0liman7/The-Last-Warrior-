extends "res://scripts/samurai_enemy.gd"
## One of the five named thieves of the road (RoninQuests.CHAMPIONS). Each carries a letter that
## never arrived. He is an enemy like the others, only more: larger, with a name, a health bar and
## a list of moves of his own, picked by how far away the ronin stands. Ordinary cuts wound him but
## do not move him; a parry opens him every time, an Iaido Strike once in a while. As long as he reels from
## that, and only then, he can be launched.
## No gate closes behind the ronin: whoever runs far enough is let go, and finds him rested when he
## comes back.
signal met(champion: Node)
signal let_go(champion: Node)
signal beaten(champion: Node)

## What each of them can do.
##   near, far   the distances he uses it from (px)
##   warn, rest  how long the warning lasts, and how long he stands open afterwards (s)
##   pose        the wind-up that announces it
##   heavy       costs two seals (the red mark)
##   above       only against a ronin over his head
##   late        only in the second half of the fight
##   uses        at most so many times
const MOVES: Dictionary={
	"gonta":{
		"chain":{"near":0.0,"far":135.0,"warn":.5,"rest":.8,"pose":"windup"},
		"leap":{"near":150.0,"far":480.0,"warn":.6,"rest":.95,"pose":"windup","heavy":true},
		"knives":{"near":230.0,"far":720.0,"warn":.5,"rest":.5,"pose":"slam_windup"},
		"rise":{"near":0.0,"far":130.0,"warn":.42,"rest":.6,"pose":"windup","above":true},
		"call":{"near":0.0,"far":900.0,"warn":.8,"rest":.5,"pose":"slam_windup","late":true,"uses":1}},
	"gankei":{
		"sweep":{"near":0.0,"far":150.0,"warn":.68,"rest":.95,"pose":"windup","heavy":true},
		"palm":{"near":90.0,"far":340.0,"warn":.52,"rest":.75,"pose":"thrust_windup"},
		"stomp":{"near":120.0,"far":640.0,"warn":.72,"rest":.9,"pose":"slam_windup"},
		"rise":{"near":0.0,"far":140.0,"warn":.45,"rest":.6,"pose":"windup","above":true}},
	"groom":{
		"chain":{"near":0.0,"far":135.0,"warn":.46,"rest":.65,"pose":"windup"},
		"vanish":{"near":110.0,"far":640.0,"warn":.4,"rest":.65,"pose":"slam_windup"},
		"spouts":{"near":170.0,"far":640.0,"warn":.5,"rest":.4,"pose":"slam_windup"},
		"rise":{"near":0.0,"far":130.0,"warn":.42,"rest":.6,"pose":"windup","above":true}},
	"shirogane":{
		"pounce":{"near":0.0,"far":320.0,"warn":.42,"rest":.6,"pose":"windup"},
		"rush":{"near":130.0,"far":620.0,"warn":.55,"rest":.75,"pose":"thrust_windup","heavy":true},
		"ice":{"near":120.0,"far":560.0,"warn":.5,"rest":.35,"pose":"slam_windup"},
		"rise":{"near":0.0,"far":150.0,"warn":.42,"rest":.6,"pose":"windup","above":true},
		"call":{"near":0.0,"far":900.0,"warn":.85,"rest":.4,"pose":"slam_windup","late":true,"uses":1}},
	"jubei":{
		"chain":{"near":0.0,"far":140.0,"warn":.45,"rest":.7,"pose":"windup"},
		"stance":{"near":0.0,"far":190.0,"warn":.4,"rest":.35,"pose":"combo_pause"},
		"iai":{"near":160.0,"far":560.0,"warn":.64,"rest":.8,"pose":"thrust_windup","heavy":true},
		"wave":{"near":180.0,"far":680.0,"warn":.56,"rest":.5,"pose":"slam_windup"},
		"rise":{"near":0.0,"far":130.0,"warn":.42,"rest":.6,"pose":"windup","above":true}}}
## The cuts of a chain: how long each lasts, the step he takes with it (px/s), the pause after it.
const CHAINS: Dictionary={
	"gonta":[[.2,240.0,.17],[.2,240.0,.3],[.22,330.0,0.0]],
	"groom":[[.2,210.0,.16],[.2,210.0,.26],[.3,410.0,0.0]],
	"jubei":[[.18,240.0,.15],[.18,240.0,.44],[.24,300.0,0.0]]}
## How many moves he strings together before he stands open: one string after the other, then again from
## the first. The rhythm of the guardians, on the open road. A parry or an Iaido Strike breaks a string.
## (On the Traveller's path he stands open after every move.)
const STRINGS: Dictionary={"gonta":[1,2],"gankei":[2,3],"groom":[1,2],"shirogane":[1,2],"jubei":[2,1]}
## Inside a string he takes only this breath (s), and the next warning lasts only this share.
const LINK_SECONDS: float=.14
const LINK_WARNING: float=.8
const STRIDE: Dictionary={"gonta":120.0,"gankei":72.0,"groom":110.0,"shirogane":225.0,"jubei":125.0}
## How long he looks at the ronin before the next move.
const PATIENCE: Dictionary={"gonta":.42,"gankei":.42,"groom":.3,"shirogane":.26,"jubei":.28}
## Who comes when he calls.
const HELPERS: Dictionary={"gonta":"bandit","shirogane":"wolf"}
## How near the ronin must come before he is noticed.
const SIGHT: float=430.0
## He lets the ronin go who gets this far away (px), or who stays this far above or below him.
const REACH:=Vector2(760.0,200.0)
## Or who gets this far beyond his stretch of road. Nearer than the second number he has him back.
const LETS_GO: float=340.0
const COMES_BACK: float=200.0
## After an Iaido Strike has opened him he keeps his feet for this long.
const POISE_SECONDS: float=5.0

var who: String=""
var info: Dictionary={}
## His name card and health bar, in the form the guardians use.
var card: BossProfile
var size: float=1.0
## The stretch of road he fights on (x from, x to).
var span:=Vector2.ZERO
var engaged: bool=false
## The second half of the fight: he is quicker, and has something left to show.
var wounded: bool=false
var greeting: float=0.0
var move: String=""
## "" between two moves, "warn" while one is announced, "act" while it happens.
var doing: String=""
var stage: int=0
var open_for: float=.3
## Moves still to come in this string, the strings begun so far, and whether this move follows another.
var string_left: int=0
var strings_begun: int=0
var linked: bool=false
var poise: float=0.0
var pace: float=1.0
var history: Array[String]=[]
var used: Dictionary={}
var helpers: Array[Node]=[]
var dice:=RandomNumberGenerator.new()
## Where the ronin stood when the blow was let go, and where a dash began.
var spot:=Vector2.ZERO
var dash_from: float=0.0
var _away: float=0.0
var _overhead: float=0.0
var _out_of_reach: float=0.0
var _mending: float=0.0

## Everything that makes him himself; called before he enters the room.
func prepare(id: String) -> void:
	who=id
	info=RoninQuests.CHAMPIONS[id]
	size=float(info.size)
	var own: EnemyProfile=load("res://enemies/"+str(info.kind)+".tres").duplicate()
	own.body_size*=size
	own.body_center*=size
	own.awareness=520.0
	own.heavy_blow=false
	own.accent=info.aura
	own.display_name=info.name
	profile=own
	var look:=CharacterIdentity.new()
	look.id=id
	look.display_name=info.name
	look.signature=info.aura
	look.slash=info.aura
	look.spark=Color(info.aura).lightened(.35)
	look.vfx=info.aura
	look.afterimage=info.aura
	look.dissolve_edge=info.aura
	look.frame_style=info.frame
	look.card_band=Color(info.robe_dark).darkened(.62)
	look.card_stroke=Color(info.aura).darkened(.15)
	look.card_title=Color(info.aura).lightened(.3)
	card=BossProfile.new()
	card.id=id
	card.display_name=info.name
	card.title=info.title
	card.accent=info.aura
	card.health_points=int(info.health)
	card.intro_seconds=2.6
	card.identity=look

func _ready() -> void:
	super()
	health.configure(RoninPath.boss_health(int(info.health),Progress.path()))
	pips.visible=false
	pace=float(RoninPath.info(Progress.path()).boss_pace)
	parry_stun=1.05
	# He lies there a little longer than the others.
	lie_time=1.3
	facing=-1
	dice.seed=randi()
	add_to_group("champions")
	var sign:=Node2D.new()
	sign.name="LaunchMark"
	sign.set_script(preload("res://scripts/launch_mark.gd"))
	add_child(sign)
	span=Vector2(home.x-520.0,home.x+520.0)
	var data=get_parent().get("data")
	if data is Dictionary:
		for rect: Rect2 in data.get("platforms",[]):
			if absf(rect.position.y-home.y)<8.0 and home.x>rect.position.x and home.x<rect.end.x:
				span=Vector2(maxf(rect.position.x+46.0,home.x-760.0),minf(rect.end.x-46.0,home.x+760.0))

func super_armor() -> bool: return true
func marks_heavy() -> bool: return strike.damage>1 and (doing=="warn" or state in ["windup","thrust_windup","slam_windup"])
## Everything that makes him quicker or slower.
func quickness() -> float: return pace*(.88 if wounded else 1.0)
func warning() -> float: return clampf(float(spec().get("warn",.5))*quickness()*(LINK_WARNING if linked else 1.0),.4,.95)
func spec() -> Dictionary: return MOVES[who].get(move,{})

## The monk's staff is a wall while he walks; the captain has a stance of his own.
func guarding() -> bool:
	if not active or not engaged: return false
	if who=="gankei": return state=="approach"
	return who=="jubei" and move=="stance" and state=="guard"

func accepts_hit() -> bool:
	return active and state!="dead" and fade>=.5 and not getting_up()

func accepts_directional_hit(direction: Vector2) -> bool:
	if not guarding() or direction.x*facing> -.1: return true
	block_flash=.18
	Sound.play("guard_block",-10)
	var fx=effects()
	if fx!=null: fx.burst(position+Vector2(facing*16,-36)*size,Color("fff1c2"),6,130)
	if who=="jubei":
		# Whoever cuts into the stance is answered at once.
		stage=1
		change("windup")
	else:
		blocks.append(age)
		blocks=blocks.filter(func(at: float) -> bool: return age-at<1.6)
		if blocks.size()>=2:
			blocks.clear()
			begin("palm")
	return false

## Between two moves he knocks every second thrown blade out of the air.
func turns_aside(hit: HitData) -> bool:
	if not active or doing!="" or state!="approach" or hit.direction.x*facing> -.1: return false
	blades_seen+=1
	if blades_seen%2==0: return false
	block_flash=.18
	Sound.play("guard_block",-11,1.25)
	var fx=effects()
	if fx!=null: fx.burst(position+Vector2(facing*16,-36)*size,Color("fff1c2"),5,120)
	return true

func change(next: String) -> void:
	super(next)
	if next in ["stunned","launched","hurt","dead"]:
		# Whatever he was doing is over.
		doing=""
		move=""
		string_left=0
		fade=1.0
		open_for=.25

func answer() -> void: pass

## Whether he can be launched now: the rule of the guardians.
func can_be_launched() -> bool: return state=="stunned" and not tumble.tumbling()

# --- The ronin's blows ------------------------------------------------------------------------------
func _hurt(_amount: int,direction: Vector2) -> void:
	if health.dead: return
	if not engaged: meet()
	block_flash=.12
	if state=="stunned": velocity.x=direction.x*60
	Sound.play("impact",-14)
	var fx=effects()
	if fx!=null: fx.burst(position+profile.body_center,Color(info.aura).lightened(.3),6,150)
	if not wounded and health.current*2<=health.maximum:
		wounded=true
		Sound.play("boss_phase",-10)
		if fx!=null:
			fx.ring(position+profile.body_center,info.aura,110,.5)
			fx.burst(position+profile.body_center,info.aura,14,220)

func on_hit(hit: HitData) -> void:
	if health.dead: _throw_body(hit); return
	if hit.from_above: _overhead+=.3
	if tumble.tumbling() or (can_be_launched() and tumble.lifts(hit)):
		_push(hit)
		_lift(hit,0.0)
		if hit.chill>0: frozen_left=minf(hit.chill,.95)
		return
	if not hit.guard_break: return
	if poise>0.0:
		# He knows that cut by now: it only pushes him back.
		if doing!="act": velocity.x=hit.direction.x*150.0
		return
	poise=POISE_SECONDS
	stun(clampf(maxf(.6,hit.chill),.6,.95),hit.direction.x*170.0)
	if hit.chill>0:
		frozen_left=minf(hit.chill,.95)
		Sound.play("freeze",-10,1.2)

func _die() -> void:
	super()
	for danger in get_tree().get_nodes_in_group("boss_dangers"):
		if danger.source==self: danger.cancel()
	_send_helpers_away()
	Sound.play("boss_down",-8)
	var fx=effects()
	if fx!=null:
		fx.ring(position+profile.body_center,info.aura,150,.7)
		fx.paper(position+profile.body_center,6)
	beaten.emit(self)

func _send_helpers_away() -> void:
	for helper in helpers:
		if is_instance_valid(helper) and not helper.health.dead: helper.health.damage(helper.health.maximum)
	helpers.clear()

# --- Meeting and letting go -------------------------------------------------------------------------
func meet() -> void:
	if engaged or health.dead or not is_instance_valid(player): return
	engaged=true
	greeting=.8
	_away=0.0
	_out_of_reach=0.0
	_face()
	change("rest")
	Sound.play("boss_intro",-12,1.15)
	met.emit(self)

func _ronin_gone(delta: float) -> bool:
	var far: bool=absf(_dx())>REACH.x or absf(_dy())>REACH.y or not _on_his_ground(LETS_GO)
	_away=_away+delta if far else 0.0
	return _away>1.0

func _on_his_ground(beyond: float) -> bool:
	return player.position.x>span.x-beyond and player.position.x<span.y+beyond

func _give_up() -> void:
	engaged=false
	doing=""
	move=""
	_send_helpers_away()
	let_go.emit(self)
	change("rest")

## At his post, or on his way back to it: he looks about and gets his strength back.
func _keep_watch(delta: float,seen: bool) -> void:
	_mend(delta,.2)
	if absf(position.x-home.x)>14.0:
		facing=1 if home.x>position.x else -1
		walk(facing*STRIDE[who],delta)
	else:
		walk(0,delta)
		if state!="rest": change("rest")
		if clock>3.0:
			clock=0.0
			facing=-facing
	if seen and absf(_dx())<SIGHT and absf(_dy())<130.0 and _on_his_ground(COMES_BACK): meet()

func _mend(delta: float,every: float) -> void:
	_mending+=delta
	if _mending<every: return
	_mending=0.0
	if health.heal(1) and health.current*2>health.maximum+2: wounded=false

# --- The fight --------------------------------------------------------------------------------------
func step(delta: float,seen: bool) -> void:
	poise=maxf(0.0,poise-delta)
	if not engaged:
		_keep_watch(delta,seen)
		return
	if greeting>0.0:
		greeting-=delta
		_face()
		walk(0,delta)
		return
	# (Whatever he has begun he brings to its end; then he looks whether anybody is still there.)
	if _ronin_gone(delta) and doing.is_empty():
		_give_up()
		return
	match doing:
		"warn": _announce(delta)
		"act": call("_act_"+move,delta)
		_:
			if state=="recover":
				walk(0,delta)
				if clock>=open_for: change("approach")
			elif state!="approach": change("approach")
			else: _stalk(delta)

func _physics_process(delta: float) -> void:
	super(delta)
	if not health.dead: position.x=clampf(position.x,span.x,span.y)

func _stalk(delta: float) -> void:
	_face()
	var distance: float=absf(_dx())
	var above: bool=_dy()< -62.0*size and distance<140.0
	_overhead=_overhead+delta if above else maxf(0.0,_overhead-delta*.5)
	# From a ledge he cannot reach, the ronin gains nothing: he only gives him time to breathe.
	_out_of_reach=_out_of_reach+delta if absf(_dy())>120.0 and player.is_on_floor() else 0.0
	if _out_of_reach>2.5:
		if _mending==0.0 and effects()!=null and health.current<health.maximum and health.current%4==0: effects().note(position+Vector2(0,-profile.body_size.y-18),"RESTING",Color("a8f0c0"))
		_mend(delta,.35)
	walk(facing*STRIDE[who] if distance>84.0*size else 0.0,delta)
	var patience: float=PATIENCE[who]*quickness()
	if string_left>0: patience=0.0
	elif ronin_whiffed(140.0) or ronin_kneels(560.0) or _overhead>.3: patience=.05
	# (Nobody strikes at a man who has already gone.)
	if clock>=patience and _away<=0.0: _choose(distance,above and _overhead>.2)

## Weighs the moves that fit the distance and draws one: rarely the same twice, never three times.
func _choose(distance: float,above: bool) -> void:
	var names: Array[String]=[]
	var weights: Array[float]=[]
	var total: float=0.0
	for name: String in MOVES[who]:
		var way: Dictionary=MOVES[who][name]
		if bool(way.get("above",false))!=above or distance<way.near or distance>way.far: continue
		if way.get("late",false) and not wounded: continue
		if way.has("uses") and int(used.get(name,0))>=int(way.uses): continue
		var weight: float=3.0 if way.get("late",false) else 1.0
		if not history.is_empty() and history[-1]==name: weight*=.3
		if history.size()>1 and history[-1]==name and history[-2]==name: weight=.01
		names.append(name)
		weights.append(weight)
		total+=weight
	if names.is_empty(): return
	var roll: float=dice.randf()*total
	for index in names.size():
		roll-=weights[index]
		if roll<=0.0 or index==names.size()-1:
			begin(names[index])
			return

func begin(name: String) -> void:
	linked=string_left>0
	if not linked:
		var lengths: Array=STRINGS[who]
		string_left=int(lengths[strings_begun%lengths.size()]) if int(RoninPath.info(Progress.path()).string)>0 else 1
		strings_begun+=1
	string_left-=1
	move=name
	doing="warn"
	stage=0
	history.append(name)
	if history.size()>6: history.pop_front()
	used[name]=int(used.get(name,0))+1
	_face()
	change(str(spec().pose))
	strike.damage=RoninPath.blow(bool(spec().get("heavy",false)),Progress.path())
	if state=="combo_pause": Sound.play("blade_warn",-12,.8)

func _announce(delta: float) -> void:
	walk(0,delta)
	# His eyes follow the ronin until just before the blow.
	if clock<warning()*.65: _face()
	if clock<warning(): return
	doing="act"
	stage=0
	spot=player.position
	dash_from=position.x

## The move is over. In the middle of a string he only catches his breath; after its last move he is open.
func _open(seconds: float=-1.0) -> void:
	open_for=(float(spec().get("rest",.8)) if seconds<0 else seconds)*quickness()
	if string_left>0: open_for=LINK_SECONDS
	doing=""
	move=""
	change("recover")

# --- What the moves have in common --------------------------------------------------------------------
func _cut(reach: Vector2=Vector2(34,-30),box: Vector2=Vector2(66,38)) -> void:
	var fresh: bool=not strike.enabled
	strike.enable(Vector2(reach.x*facing,reach.y)*size,box*size,Vector2(facing,0))
	var fx=effects()
	if fresh and fx!=null: fx.crescent(position+Vector2(reach.x*facing*.5,reach.y)*size,facing,maxf(box.x,box.y)*.5*size,info.aura)

func _danger(what: Dictionary) -> void:
	what.accent=what.get("accent",info.aura)
	what.source=self
	if get_parent().has_method("spawn_boss_hazard"): get_parent().spawn_boss_hazard(what)

## Something heavy lands: the ground jumps, and a wave runs off to both sides.
func _slam(speed: float,seconds: float,height: float) -> void:
	Sound.play("heavy_slam",-6)
	var fx=effects()
	if fx!=null: fx.dust(position,0,9,1.5)
	if get_parent().has_signal("tremor"): get_parent().tremor.emit(3.0)
	for side in [-1.0,1.0]:
		_danger({"kind":"shockwave","at":Vector2(position.x+side*34*size,home.y),"warning":.1,"duration":seconds,"size":Vector2(44,height),"velocity":Vector2(side*speed,0)})

# --- Gonta of the Red Fang ------------------------------------------------------------------------------
## Cuts that follow each other. The groom's last is a thrust; the captain's last falls from high
## above and carries the red mark.
func _act_chain(delta: float) -> void:
	var cuts: Array=CHAINS[who]
	if state in ["attack","thrust"]:
		walk(facing*cuts[stage][1] if clock<cuts[stage][0]*.8 else 0.0,delta)
		_cut(Vector2(38,-28),Vector2(74,24)) if state=="thrust" else _cut()
		if clock<cuts[stage][0]: return
		stage+=1
		if stage>=cuts.size():
			_open()
			return
		if who=="jubei" and stage==2:
			change("windup")
			strike.damage=RoninPath.blow(true,Progress.path())
		else: change("combo_pause")
		return
	walk(0,delta)
	if clock<.08: _face()
	if stage>0 and clock<cuts[stage-1][2]*maxf(.85,quickness()): return
	change("thrust" if who=="groom" and stage==2 else "attack")

## He throws himself at the place where the ronin stood. Once he is wounded he crouches, looks where the
## ronin went, and leaps a second time.
func _act_leap(delta: float) -> void:
	if state!="attack":
		walk(0,delta)
		_face()
		if stage>0:
			if clock<LEAP_AGAIN: return
			spot=player.position
		stage+=1
		velocity=Vector2(clampf((clampf(spot.x,span.x,span.y)-position.x)/.65,-640.0,640.0),-470.0)
		change("attack")
		return
	velocity.y=minf(760.0,velocity.y+1450.0*delta)
	if velocity.y>40.0: _cut(Vector2(14,-22),Vector2(82,54))
	if (clock>.15 and is_on_floor()) or clock>1.4:
		velocity.x=0
		_slam(250.0,.7,34.0)
		if wounded and stage<2: change("windup")
		else: _open()
const LEAP_AGAIN: float=.42

func _act_knives(delta: float) -> void:
	walk(0,delta)
	if stage==0:
		stage=1
		change("attack")
		Sound.play("kunai",-7)
		var from: Vector2=position+Vector2(facing*20,-36)*size
		var aim_at: Vector2=(player.position+Vector2(0,-28)-from).normalized()
		for spread in ([-.17,0.0,.17] if wounded else [-.09,.09]):
			_danger({"kind":"kunai","at":from,"warning":0.0,"duration":1.5,"size":Vector2(18,8),"velocity":aim_at.rotated(spread)*440.0,"parryable":true})
	elif clock>.26: _open()

## For whoever dances on his head: a cut straight up.
func _act_rise(delta: float) -> void:
	if stage==0:
		stage=1
		_overhead=0.0
		velocity=Vector2(0,-300)
		change("attack")
		return
	velocity.y=minf(700.0,velocity.y+1450.0*delta)
	if clock<.26: _cut(Vector2(4,-78),Vector2(104,112))
	else: strike.disable()
	if (clock>.3 and is_on_floor()) or clock>1.0: _open()

## The bandit whistles for his men, the wolf howls for the pack.
func _act_call(delta: float) -> void:
	walk(0,delta)
	if stage==0:
		stage=1
		change("slam")
		Sound.play("wolf_growl" if who=="shirogane" else "blade_warn",-3,.75 if who=="shirogane" else 1.9)
		var fx=effects()
		if fx!=null: fx.ring(position+profile.body_center,info.aura,170,.7)
		for side in [-1.0,1.0]:
			var at:=Vector2(clampf(player.position.x+side*330.0,span.x+20.0,span.y-20.0),home.y)
			var helper=get_parent().spawn_enemy(HELPERS[who],at)
			helpers.append(helper)
			if fx!=null: fx.burst(at+Vector2(0,-24),Color("d8d4cc"),12,130)
	elif clock>.4: _open()
func _act_sweep(delta: float) -> void:
	if stage==0:
		stage=1
		change("attack")
		return
	var long: float=WHIRL_SECONDS*(1.5 if wounded else 1.0)
	walk(facing*(WHIRL_SPEED*(1.3 if wounded else 1.0) if clock<long else 0.0),delta)
	if clock<long:
		strike.enable(Vector2(0,-19*size),Vector2(214,38)*size,Vector2(signf(_dx()) if _dx()!=0 else float(facing),0))
		if clock>=(stage-1)*WHIRL_BEAT:
			# Every turn is seen and heard.
			stage+=1
			Sound.play("heavy_swing",-11,1.0+.06*stage)
			var fx=effects()
			if fx!=null:
				for side in [-1,1]: fx.crescent(position+Vector2(side*54*size,-20*size),side,58*size,info.aura)
	else: strike.disable()
	if clock>long+.16: _open()

## A long step behind the flat of his hand. Once he is wounded he turns on his heel, and it comes back.
func _act_palm(delta: float) -> void:
	if stage>0 and state=="thrust_windup":
		walk(0,delta)
		if clock<PALM_TURN*.6: _face()
		if clock<PALM_TURN: return
		stage=2
		change("thrust")
		return
	if stage==0:
		stage=1
		change("thrust")
		return
	walk(facing*470.0 if clock<.32 else 0.0,delta)
	if clock<.34: _cut(Vector2(38,-30),Vector2(60,36))
	else: strike.disable()
	if clock<=.44: return
	if wounded and stage==1: change("thrust_windup")
	else: _open()
const WHIRL_SECONDS: float=.44
const WHIRL_BEAT: float=.15
const WHIRL_SPEED: float=230.0
const PALM_TURN: float=.42

func _act_stomp(delta: float) -> void:
	walk(0,delta)
	if stage==0:
		stage=1
		change("slam")
		_slam(300.0,1.3,46.0)
		if wounded:
			# The roofs of the court let go of their stones.
			for k in 3: _danger({"kind":"falling","style":"stone","at":Vector2(clampf(player.position.x+(k-1)*150.0,span.x,span.y),home.y),"warning":.7+k*.18,"duration":.2,"size":Vector2(48,40)})
	elif clock>.45: _open()

# --- The Drowned Groom ------------------------------------------------------------------------------------
## He goes out like a lantern, and the water puts him down behind the ronin.
func _act_vanish(delta: float) -> void:
	match stage:
		0:
			if state!="rest": change("rest")
			walk(0,delta)
			fade=move_toward(fade,0.0,delta*4.5)
			if clock<.5: return
			var behind: float=player.position.x-player.facing*125.0
			if behind<span.x or behind>span.y: behind=player.position.x+player.facing*125.0
			position=Vector2(clampf(behind,span.x,span.y),home.y)
			velocity=Vector2.ZERO
			_face()
			Sound.play("water_splash",-9,.8)
			var fx=effects()
			if fx!=null: fx.burst(position+Vector2(0,-20),info.aura,12,140)
			stage=1
			change("windup")
		1,3:
			walk(0,delta)
			fade=move_toward(fade,1.0,delta*6.0)
			if clock<(.46 if stage==1 else .24)*maxf(.9,quickness()): return
			if stage==3: _face()
			stage+=1
			change("attack")
		_:
			walk(facing*430.0 if clock<.2 else 0.0,delta)
			_cut()
			if clock<.24: return
			if stage==2 and wounded:
				stage=3
				change("combo_pause")
			else: _open()

func _act_spouts(delta: float) -> void:
	walk(0,delta)
	if stage==0:
		stage=1
		change("slam")
		Sound.play("water_surge",-8)
		for k in (range(-2,3) if wounded else range(-1,2)):
			var x: float=player.position.x+k*135.0
			if x>span.x-30.0 and x<span.y+30.0: _danger({"kind":"spikes","style":"water","at":Vector2(x,home.y),"warning":.6+absi(k)*.16,"duration":.42,"size":Vector2(66,118)})
	elif clock>.4: _open()

# --- Shirogane, the White Wolf ------------------------------------------------------------------------------
## One leap after another, each from where the last one landed.
func _act_pounce(delta: float) -> void:
	if state=="attack":
		velocity.y=minf(700.0,velocity.y+1450.0*delta)
		_cut(Vector2(18,-18),Vector2(54,32))
		if (clock<.1 or not is_on_floor()) and clock<1.0: return
		velocity.x=0
		stage+=1
		if stage>=(3 if wounded else 2): _open()
		else: change("combo_pause")
		return
	walk(0,delta)
	_face()
	if stage>0 and clock<.34*maxf(.85,quickness()): return
	velocity=Vector2(facing*clampf(absf(_dx())*1.7,260.0,520.0),-310.0)
	change("attack")

## Straight through the ronin, low over the snow.
func _act_rush(delta: float) -> void:
	if stage==0:
		stage=1
		change("thrust")
		return
	walk(facing*620.0,delta)
	_cut(Vector2(10,-17),Vector2(62,32))
	var at_edge: bool=position.x<=span.x+4.0 or position.x>=span.y-4.0
	if clock>.72 or (clock>.1 and velocity.x==0.0) or at_edge: _open()

func _act_ice(delta: float) -> void:
	walk(0,delta)
	if stage==0:
		stage=1
		change("slam")
		Sound.play("freeze",-8)
		for k in (6 if wounded else 4):
			var x: float=position.x+facing*(96.0+k*92.0)
			if x>span.x-30.0 and x<span.y+30.0: _danger({"kind":"spikes","style":"ice","at":Vector2(x,home.y),"warning":.42+k*.12,"duration":.42,"size":Vector2(58,76)})
	elif clock>.4: _open()

# --- Captain Jubei ----------------------------------------------------------------------------------------
## He waits. Nothing happens to whoever leaves him alone; whoever cuts at him from the front is
## answered before the blade is back.
func _act_stance(delta: float) -> void:
	match stage:
		0:
			if state!="guard": change("guard")
			walk(0,delta)
			_face()
			if clock>1.0: _open(.35)
		1:
			walk(0,delta)
			if clock<.34: return
			stage=2
			change("attack")
		_:
			walk(facing*400.0 if clock<.2 else 0.0,delta)
			_cut(Vector2(38,-30),Vector2(76,40))
			if clock>.24: _open()

## One long drawing cut along the line he has marked on the ground. Once he is wounded he turns on his
## heel, marks a second line and comes back.
func _act_iai(delta: float) -> void:
	if stage>0 and state=="thrust_windup":
		walk(0,delta)
		if clock<TURN_SECONDS*.6: _face()
		if clock<TURN_SECONDS: return
		stage=2
		dash_from=position.x
		change("thrust")
		Sound.play("iaido",-7,.95)
		return
	if stage==0:
		stage=1
		change("thrust")
		Sound.play("iaido",-7,.85)
		return
	walk(facing*980.0,delta)
	_cut(Vector2(30,-28),Vector2(74,36))
	if absf(position.x-dash_from)>IAI_LENGTH or clock>.5 or (clock>.05 and velocity.x==0.0):
		velocity.x=0
		if wounded and stage==1: change("thrust_windup")
		else: _open()
const IAI_LENGTH: float=430.0
const TURN_SECONDS: float=.46

func _act_wave(delta: float) -> void:
	walk(0,delta)
	if stage==0 or (stage==1 and wounded and clock>.36):
		stage+=1
		if stage==1: change("slam")
		Sound.play("fire_burst",-7)
		_danger({"kind":"shockwave","style":"fire","at":Vector2(position.x+facing*46*size,home.y),"warning":.1,"duration":1.5,"size":Vector2(52,60),"velocity":Vector2(facing*350.0,0)})
	elif clock>(.62 if wounded else .4): _open()
