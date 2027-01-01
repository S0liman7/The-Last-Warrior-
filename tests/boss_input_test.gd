extends SceneTree
## Real input against the five guardians, with normal health and damage and no combat cheats.
## The bot reads positions, states and warning marks the way a player reads the screen: it keeps
## its distance during telegraphs, jumps shockwaves and spike lines, steps out of marked spots,
## dashes through thrown blades, punishes recoveries (Iaido Strike when it has the Spirit), cuts the
## true lantern, and parries Kurogane's desperation cut when the kanji completes.
const GUARDIANS: Array=[["kagemaru_arena","kagemaru"],["tetsu_arena","tetsu_oni"],["chochin_arena","chochin"],["yukiko_arena","yukiko"],["kurogane_arena","kurogane"],
	["spider_nest","jorogumo"],["tengu_perch","karasu_tengu"],["kappa_pool","kappa"],["weasel_den","kamaitachi"],["wheel_yard","wanyudo"],
	["mirror_hall","kage"]]
## The ten of the night parade, each in the arena behind its gate.
const PARADE: Array=[["kettle_hollow","bunbuku"],["fox_shrine","okon"],["thunder_terrace","raitaro"],["centipede_pit","omukade"],["black_shallows","umibozu"],
	["quiet_inn","oroku"],["ape_quarry","iwao"],["moon_field","mochizuki"],["unburied_field","gashadokuro"],["last_lantern","nurarihyon"]]
## The five named thieves of the road, met on the open road with nobody else about.
const CHAMPIONS: Array=[["bamboo_grove","gonta"],["bell_court","gankei"],["lantern_village","groom"],["snow_trail","shirogane"],["castle_gate","jubei"]]
## Skills follow the route: each boss is met with the ten skills of the first stones and those of
## the guardians before it. The bot itself fights with the plain moves: cuts, Iaido, dash and parry.
const STONES: Array=["double_jump","air_dash","falling_cut","healing_breath","rising_cut","kunai","spirit_slash","wall_jump","dash_slash","whirlwind"]
const SKILLS: Dictionary={"bunbuku":[],"okon":["shadow_step"],"raitaro":["shadow_step"],"omukade":["shadow_step","earth_breaker"],"umibozu":["shadow_step","earth_breaker"],
	"oroku":["shadow_step","earth_breaker","lantern_drift"],"iwao":["shadow_step","earth_breaker","lantern_drift"],"mochizuki":["shadow_step","earth_breaker","lantern_drift","frozen_cut"],
	"gashadokuro":["shadow_step","earth_breaker","lantern_drift","frozen_cut"],"nurarihyon":["shadow_step","earth_breaker","lantern_drift","frozen_cut"],
	"kagemaru":[],"tetsu_oni":["shadow_step"],"chochin":["shadow_step","earth_breaker"],"yukiko":["shadow_step","earth_breaker","lantern_drift"],"kurogane":["shadow_step","earth_breaker","lantern_drift","frozen_cut"],
	"kage":["shadow_step","earth_breaker","lantern_drift","frozen_cut"],
	"jorogumo":[],"karasu_tengu":["shadow_step"],"kappa":["shadow_step","earth_breaker"],"kamaitachi":["shadow_step","earth_breaker","lantern_drift"],"wanyudo":["shadow_step","earth_breaker","lantern_drift","frozen_cut"],
	"gonta":[],"gankei":["shadow_step"],"groom":["shadow_step","earth_breaker"],"shirogane":["shadow_step","earth_breaker","lantern_drift"],"jubei":["shadow_step","earth_breaker","lantern_drift","frozen_cut"]}
## Distance kept from each boss while it is winding up or striking.
const SPACING: Dictionary={"kagemaru":230.0,"tetsu_oni":250.0,"chochin":230.0,"yukiko":300.0,"kurogane":250.0,"kage":230.0,
	"jorogumo":210.0,"karasu_tengu":230.0,"kappa":230.0,"kamaitachi":260.0,"wanyudo":270.0,
	"bunbuku":230.0,"okon":230.0,"raitaro":230.0,"omukade":250.0,"umibozu":260.0,"oroku":240.0,"iwao":260.0,"mochizuki":240.0,"gashadokuro":260.0,"nurarihyon":230.0,
	"gonta":200.0,"gankei":220.0,"groom":200.0,"shirogane":220.0,"jubei":210.0}
## The attacks of the night parade, as somebody sees them who only knows those of the guardians.
const LOOKS_LIKE: Dictionary={"lob":"falling","bolt":"falling","hand":"falling","disc":"kunai","needle":"kunai","foxfire":"kunai","wave":"kunai","rank":"shockwave","gust":"breath","current":"spikes"}
## Between which walls he fights.
var field:=Vector2(410,1650)
## Which way he runs from falling skulls, or 0.
var run_way: float=0.0

## A champion seen through the eyes of somebody who only knows guardians.
class Duellist:
	var foe
	func _init(champion) -> void: foe=champion
	var state: String:
		get:
			if foe.doing=="warn": return "telegraph"
			if foe.doing=="act": return "telegraph" if foe.state in ["windup","guard"] else "attack"
			return {"stunned":"staggered","launched":"staggered","recover":"recover","dead":"dying"}.get(foe.state,"idle")
	var action: String:
		get: return foe.move
	var clock: float:
		get: return foe.clock
	var position: Vector2:
		get: return foe.position
	var velocity: Vector2:
		get: return foe.velocity
	var facing: int:
		get: return foe.facing
	var health:
		get: return foe.health
	var phase: int:
		get: return int(foe.wounded)
	var vanished: bool:
		get: return foe.fade<.5
	func current_telegraph() -> float: return foe.warning()
var game
var progress
var errors: int=0
## Fights won in the last sample (BOT_SAMPLE).
var sample_wins: int=0
var jump_until: int=0
var dash_until: int=0
var heavy_until: int=-1
var parry_until: int=0
var breathe_until: int=0
## The way up and down, once a guardian reels: launcher, three cuts in the air, slam ([from, how long, button,
## direction], in frames), and when he pressed the launcher (-1: he is not doing that).
## (First he takes his finger off the button: cuts that still wait would come before the launcher.)
const WAY_UP: Array=[[14,20,"attack","ui_up"],[38,3,"attack"],[50,3,"attack"],[62,3,"attack"],[74,6,"attack","ui_down"]]
var up_from: int=-1
## How often he has done it, and how often somebody flew.
var launches: Array[int]=[0,0]

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func release() -> void:
	for key in ["move_left","move_right","jump","attack","heavy","parry","dash","skill","ui_up","ui_down"]: Input.action_release(key)

func hold(action: String,on: bool) -> void:
	if on: Input.action_press(action)
	else: Input.action_release(action)

func move(direction: float) -> void:
	hold("move_left",direction<-.1)
	hold("move_right",direction>.1)

func unsafe_floor(x: float) -> bool:
	for piece in game.room.collapsible:
		if piece.state!="solid" and x>piece.position.x-14 and x<piece.position.x+piece.dimensions.x+14: return true
	return false

## (Two palms are a place to leave; what stands as high as a gate can only be dashed through.)
func seen_as(d) -> String:
	if d.style=="palm": return "falling"
	if d.kind=="rank" and d.dimensions.y>100.0: return "wall"
	return LOOKS_LIKE.get(d.kind,d.kind)
## Where it will strike, and how wide: something thrown in an arc shows its mark on the floor.
## (Two palms that clap: everything between them.)
func mark_of(d) -> float:
	if d.style=="palm": return d.position.x+d.motion.x*d.active_seconds*.5
	return d.spec.to.x if d.kind=="lob" and not d.landed else d.position.x
func width_of(d) -> float:
	if d.style=="palm": return absf(d.motion.x)*d.active_seconds+d.dimensions.x
	return float(d.spec.get("splash",d.dimensions.x*2.2)) if d.kind=="lob" else d.dimensions.x

func safe_spot(p,b,identity: String,open: bool,target: Vector2,reach: float) -> float:
	var best_x: float=p.position.x
	var best: float=-INF
	var spacing: float=SPACING[identity]
	if identity=="yukiko" and b.action in ["spin","frost_breath"]: spacing=340.0
	if identity=="kurogane" and b.action=="flurry": spacing=290.0
	var push: float=game.room.wind_at(p.position+Vector2(0,-20))
	# The mark on the floor under a hand, a skull or a whole ape in the air.
	# (Asked by name of the method: naming the class here would compile it before the game is there.)
	var under: Vector2=b.landing() if b.has_method("landing") else Vector2.ZERO
	for k in range(-16,17):
		var x: float=clampf(p.position.x+k*14.0,field.x,field.y)
		var score: float=-absf(x-p.position.x)*.03
		for d in get_nodes_in_group("boss_dangers"):
			if d.cancelled: continue
			var near: bool=absf(mark_of(d)-x)<width_of(d)*.5+22
			if not near: continue
			match seen_as(d):
				"falling","blast":
					if d.age<d.warning_seconds+d.active_seconds: score-=60.0
				"fire":
					if d.age>=d.warning_seconds-.35: score-=45.0
				"spikes":
					# Long beds always; a short spike or spout while there is still time to step off.
					if d.active_seconds>=1.0 or d.age<d.warning_seconds-.25: score-=45.0
				"breath":
					score-=30.0
		# A ring of lanterns hangs in the air: out of it before they fly to its middle.
		for d in get_nodes_in_group("boss_dangers"):
			if d.style=="lantern" and not d.cancelled and d.age<d.warning_seconds and absf(x-d.spec.centre.x)<float(d.spec.reach)+26.0: score-=9.0
		if identity=="kurogane" and unsafe_floor(x): score-=70.0
		if under.y>0.0 and absf(under.x-x)<under.y*.5+22: score-=60.0
		if open:
			score-=absf(absf(target.x-x)-reach*.7)*.06
		else:
			var gap: float=absf(b.position.x-x)
			if gap<spacing: score-=(spacing-gap)*.12
			if identity=="yukiko" and b.action=="frost_breath":
				var front: float=float(b.facing)*(x-b.position.x)
				if front>0 and front<360: score-=30.0
		# Leaning into the blizzard keeps the ronin off the edges.
		if push!=0 and ((push<0 and x<field.x+110) or (push>0 and x>field.y-110)): score-=25.0
		if score>best:
			best=score
			best_x=x
	return best_x

## Whether a row of the night parade still runs at him from there: a dash would end in the middle of it.
func row_ahead(p,direction: float) -> bool:
	for d in get_nodes_in_group("boss_dangers"):
		var ahead: float=(d.position.x-p.position.x)*direction
		if d.kind=="rank" and not d.cancelled and ahead>0.0 and ahead<260.0 and signf(d.motion.x)==-direction: return true
	return false

func hole_ahead(p,direction: float) -> bool:
	if direction==0: return false
	var x: float=p.position.x+signf(direction)*40
	for piece in game.room.collapsible:
		if not piece.is_solid() and x>piece.position.x and x<piece.position.x+piece.dimensions.x: return true
	return false

## Long samples run without a picture: nobody looks at the scenery, and painting it takes half the time.
func unseen() -> void:
	for layer in ["BackgroundLayer","ForegroundLayer","Interface"]: game.get_node(layer).visible=false
	for piece in game.room.get_children():
		var paints: Script=piece.get_script()
		if paints!=null and paints.resource_path.get_file() in ["world_details.gd","ambient_life.gd"]: piece.visible=false

func battle(room_id: String,identity: String) -> bool:
	var named: bool=CHAMPIONS.any(func(pair: Array) -> bool: return pair[1]==identity)
	var fallen: String="bounty_"+identity if named else identity+"_defeated"
	progress.flags.erase(fallen)
	progress.skills.clear()
	for skill in STONES+SKILLS[identity]: progress.unlock_skill(skill)
	progress.activate_checkpoint(room_id,Vector2(170,600))
	# BOT_SAMPLE=8 plays eight separate fights against each guardian and counts the wins (to weigh the
	# balance of the game); without it the bot has to win once, in ten tries. (It never heals and uses no
	# technique, so the later duels are hard for it.) BOT_FIRST=8 goes on with the ninth fight, for more
	# fights that differ from the first eight.
	var sample: int=int(OS.get_environment("BOT_SAMPLE"))
	var first: int=int(OS.get_environment("BOT_FIRST"))
	var wins: int=0
	# How often each blow was struck, and how many seals it cost him: shows what a foe wins or loses by.
	var struck: Dictionary={}
	var cost: Dictionary={}
	for attempt in (sample if sample>0 else 10):
		release()
		if sample>0: progress.flags.erase(fallen)
		var from:=Vector2(530,600)
		if named: from=load("res://scripts/world/ronin_world.gd").room(room_id).champion[1]-Vector2(500,40)
		if sample>0:
			# Separate fights for the statistics: other chances, another first step.
			seed(7919*(first+attempt+1))
			from.x+=((first+attempt)*37)%120
		await game.load_room(room_id,from)
		game.player.reset_at(from)
		if sample>0: unseen()
		await frames(4)
		if paused:
			# Kurogane's words before the duel.
			game.resume()
		# Each new try begins a moment later, as a player's would; otherwise a retry would be the
		# very same fight again, blow for blow.
		# (In a long sample the waiting starts again after eight fights: it must not cost him seals.)
		await frames((10 if named else 200)+((attempt+first)%8 if sample>0 else attempt)*7)
		var b=game.room.boss
		if named:
			var foe=game.room.champion
			for other in get_nodes_in_group("enemies"): if other!=foe: other.free()
			for trap in game.room.traps: trap.queue_free()
			game.room.traps.clear()
			field=Vector2(foe.span.x+12,foe.span.y-12)
			b=Duellist.new(foe)
			for i in 300:
				if foe.engaged: break
				move(1.0)
				await physics_frame
			if not foe.engaged: print("BOT NOTE: ",identity," did not notice the ronin")
		# In the game every duel against a guardian starts from the same dice. Here each try gets its own: ten
		# tries with the same ones are nearly the same fight ten times, and show little about whether he can
		# be beaten.
		else: b.tactics_rng.seed=7919*(first+attempt+1)+hash(identity)
		if OS.get_environment("BOT_DEBUG")!="":
			game.player.health.damaged.connect(func(amount: int,_direction: Vector2) -> void:
				if not is_instance_valid(b) or not is_instance_valid(game.player): return
				var near: Array=[]
				for d in get_nodes_in_group("boss_dangers"):
					if not d.cancelled and d.position.distance_to(game.player.position)<140: near.append(d.kind+"@"+str(int(d.position.x-game.player.position.x))+"/"+str(int(d.position.y-game.player.position.y)))
				print("  HIT -",amount," boss ",b.action,"/",b.state," c=",snappedf(b.clock,.01)," dx=",int(b.position.x-game.player.position.x)," dy=",int(b.position.y-game.player.position.y)," p=",game.player.fsm.state_name," near=",near))
		jump_until=0
		dash_until=0
		heavy_until=-1
		parry_until=0
		breathe_until=0
		up_from=-1
		var alone: int=0
		var before: String=""
		var seals: int=game.player.health.current
		for tick in 21600:
			if b.health.dead:
				print("BOSS INPUT VICTORY: ",identity," attempt ",attempt+1," HP ",game.player.health.current,"/",game.player.health.maximum," seconds ",snappedf(tick/60.0,.1))
				release()
				if sample==0: return true
				wins+=1
				break
			if game.player.health.dead: break
			# A named thief lets go of whoever falls off his ledge: that fight is over, and not won.
			if named and not paused:
				alone=0 if b.foe.engaged else alone+1
				if alone>300: break
			if paused:
				# (The scene after Lord Kurogane's fall or the words after Kage's, when more fights follow.)
				if sample>0 and game.ui.mode in ["cutscene","dialog"]: game.resume()
				await physics_frame
				continue
			step(b,identity,tick)
			await physics_frame
			if sample>0 and is_instance_valid(b) and is_instance_valid(game.player):
				var now: String=b.action if b.state=="attack" else ""
				if now!=before and not now.is_empty(): struck[now]=int(struck.get(now,0))+1
				if game.player.health.current<seals:
					var by: String=b.action if not b.action.is_empty() else "between two moves"
					cost[by]=int(cost.get(by,0))+seals-game.player.health.current
				seals=game.player.health.current
				before=now
		if (named and not is_instance_valid(b.foe)) or not is_instance_valid(b) or b.health.dead: continue
		print("BOSS RETRY: ",identity," attempt ",attempt+1," boss HP ",b.health.current,"/",b.health.maximum," phase ",b.phase," player HP ",game.player.health.current)
		release()
		# "You have fallen": choose Retry, as a player would.
		for i in 150:
			if game.ui.mode=="death": break
			await physics_frame
		game._on_command("retry")
		await frames(60)
	sample_wins=wins
	if sample>0:
		print("BOT SAMPLE: ",identity," ",wins," of ",sample)
		print("BOT LAUNCH: ",identity," ",launches[0]," times, in the air ",launches[1])
		launches.assign([0,0])
		for name: String in struck: print("BOT BLOW: ",identity," ",name," struck ",struck[name]," seals ",cost.get(name,0))
		for name: String in cost: if not struck.has(name): print("BOT BLOW: ",identity," ",name," struck 0 seals ",cost[name])
		return true
	return false

func step(b,identity: String,tick: int) -> void:
	var p=game.player
	var target: Vector2=b.position
	# While the bride hides, the true lantern is the target.
	var lantern=null
	if identity=="chochin" and b.vanished and b.action=="possess":
		for l in get_nodes_in_group("bride_lanterns"):
			if l.possessed: lantern=l
		if lantern!=null: target=lantern.global_position
	var dx: float=target.x-p.position.x
	var adx: float=absf(dx)
	var toward: float=signf(dx) if dx!=0 else 1.0
	var movement: float=0.0
	var want_jump: bool=false
	var want_dash: bool=false
	var want_attack: bool=false
	var want_heavy: bool=heavy_until>tick
	var want_parry: bool=parry_until>tick
	var telegraph_left: float=b.current_telegraph()-b.clock if b.state=="telegraph" else 9.0
	var open: bool=(b.state in ["recover","staggered","idle"] and not b.vanished) or lantern!=null
	# His own shadow kneels to breathe: that is the moment to go to him.
	if identity=="kage" and b.action=="breath" and b.state in ["telegraph","attack"]: open=true
	var airborne_target: bool=target.y<p.position.y-70
	var reach: float=58.0 if airborne_target else 66.0
	# Where to stand: the safest nearby spot (out of marks and holes, away from the guardian
	# while it threatens, within reach of it while it is open).
	var goal: float=safe_spot(p,b,identity,open,target,reach)
	movement=signf(goal-p.position.x) if absf(goal-p.position.x)>6 else 0.0
	if open:
		if adx>170 and p.dash_available() and b.state in ["recover","staggered"] and signf(goal-p.position.x)==toward and not row_ahead(p,toward): want_dash=true
		if adx<reach+26:
			if absf(goal-p.position.x)<=40: movement=toward if adx>reach-20 else 0.0
			if airborne_target:
				if p.is_on_floor() and adx<70: jump_until=tick+24
				if not p.is_on_floor() and p.velocity.y>-260: want_attack=true
			else:
				want_attack=true
		# The Iaido Strike: to crack Yukiko's armour, or to punish a staggered guardian.
		var heavy_target: bool=(identity=="yukiko" and b.armored) or b.state=="staggered" or p.ki>=60
		# (Not when the guardian is about to stand again: the blade would still be on its way.)
		if b.state=="staggered" and b.clock>.6 and goes_up(): heavy_target=false
		if heavy_until<0 and not airborne_target and heavy_target and p.ki>=p.heavy_ki_cost and adx>30 and adx<150 and p.is_on_floor() and b.state in ["recover","staggered"]:
			heavy_until=tick+18
			want_heavy=true
		if want_heavy: want_attack=false
	elif (p.position.x<field.x+40 or p.position.x>field.y-40) and adx<170 and b.state=="telegraph" and telegraph_left<.25 and p.dash_available():
		# Cornered: slip through the guardian before the blow lands.
		movement=toward
		want_dash=true
	# Lunging attacks: dash through the guardian as it arrives, or jump it from afar.
	var lunge: bool=b.action in ["dash_slash","charge","dash_cut","iaido","ambush","hair_whip","grab","whirl_dash","roll","dive","chain","palm","rush","iai","pounce","vanish","riposte","sweep","race","leap","wall_leap","whirl","drop","moon_leap","slip_cut","cane"]
	if lunge and b.state=="attack":
		var coming: bool=signf(b.velocity.x)==signf(p.position.x-b.position.x) and absf(b.velocity.x)>150
		# (The turning mallet is wide: through it only at the last moment.)
		if coming and absf(b.position.x-p.position.x)<(100.0 if b.action=="whirl" else 150.0):
			if p.dash_available():
				movement=signf(b.position.x-p.position.x)
				want_dash=true
			elif p.is_on_floor(): jump_until=tick+26
	elif lunge and b.state=="telegraph" and telegraph_left<.1 and absf(b.position.x-p.position.x)>230 and p.is_on_floor() and b.action in ["dash_slash","dash_cut","iaido","charge","whirl_dash","rush","iai"]:
		jump_until=tick+26
	if b.has_method("landing"):
		var under: Vector2=b.landing()
		if under.y>0.0 and absf(under.x-p.position.x)<under.y*.5+20:
			# Under a hand that hangs in the air: away from there, with a dash if it is about to fall.
			movement=signf(goal-p.position.x) if absf(goal-p.position.x)>2 else -signf(under.x-p.position.x)
			if (b.state=="attack" or telegraph_left<.16) and p.dash_available(): want_dash=true
		# An arm or a neck along the floor is jumped as it starts (the neck comes back higher: a small jump).
		if b.action in ["sweep","lash","long_cut"] and b.state=="telegraph" and telegraph_left<(.14 if b.action=="long_cut" else .03) and p.is_on_floor():
			jump_until=tick+(10 if b.action=="lash" else 26)
	if identity=="kurogane" and b.action=="desperation" and b.state=="telegraph":
		# Face the demon, and parry as the last stroke of the kanji lands.
		movement=signf(b.position.x-p.position.x) if telegraph_left>.12 else 0.0
		if telegraph_left<.1 and parry_until<tick: parry_until=tick+3
		want_parry=parry_until>tick
		want_attack=false
	if b is Duellist:
		# Whoever he has called: the nearest of them first, when it stands closer than he does.
		for helper in b.foe.helpers:
			if not is_instance_valid(helper) or helper.health.dead: continue
			var gap: float=helper.position.x-p.position.x
			if absf(gap)<78.0 and absf(gap)<adx and absf(helper.position.y-p.position.y)<60.0 and b.state!="attack":
				movement=signf(gap)
				want_attack=true
				want_heavy=false
				break
	# Jumps over what runs along the floor; dashes through what flies.
	for d in get_nodes_in_group("boss_dangers"):
		if d.cancelled: continue
		var hx: float=mark_of(d)-p.position.x
		var half: float=width_of(d)*.5
		match seen_as(d):
			"shockwave":
				var coming: bool=absf(hx)<30 or signf(d.motion.x)==-signf(hx)
				# What the yokai send along the floor stands higher: he jumps as early as his legs need to
				# get over it, and toward it, so that it is behind him before he lands.
				if d.kind=="rank":
					var rise: float=(630.0-sqrt(maxf(0.0,396900.0-3600.0*(d.dimensions.y+8.0))))/1800.0+.035
					var closing: float=absf(d.motion.x)+250.0
					if coming and absf(hx)<half+12.0+closing*rise and d.age>=d.warning_seconds-.05:
						if p.is_on_floor(): jump_until=tick+26
						# Two of them from two sides: once more in the air, before he comes down on the second one.
						elif p.velocity.y>90.0 and p.position.y>b.floor_y-86.0 and p.air_jumps>0 and jump_until<tick-1: jump_until=tick+14
						if absf(hx)>14: movement=signf(hx)
				# (What stands higher has to be jumped earlier.)
				elif coming and absf(hx)<half+46+maxf(0.0,d.dimensions.y-40.0)*1.6 and d.age>=d.warning_seconds-.05 and p.is_on_floor(): jump_until=tick+26
			"wall":
				if d.is_dangerous() and absf(hx)<72 and signf(d.motion.x)==-signf(hx) and p.dash_available():
					want_dash=true
					movement=signf(hx)
			"spikes":
				if d.active_seconds<1.0 and absf(hx)<half+14 and d.age>=d.warning_seconds-.17 and d.age<d.warning_seconds+d.active_seconds and p.is_on_floor(): jump_until=tick+30
			"falling","blast":
				if absf(hx)<half+20 and d.age<d.warning_seconds+.05:
					# Standing on a mark: get to the nearest safe spot before anything else.
					want_attack=false
					movement=signf(goal-p.position.x) if absf(goal-p.position.x)>2 else -signf(hx)
					# Two palms close faster than he can walk: through one of them, as they start to move.
					if d.style=="palm" and d.age>d.warning_seconds-.06 and p.dash_available(): want_dash=true
			"kunai","wisp":
				# (Out of a ring of lanterns, with a dash if they are about to fly.)
				if d.style=="lantern" and d.age<d.warning_seconds and d.age>d.warning_seconds-.22 and absf(d.spec.centre.x-p.position.x)<float(d.spec.reach)+16.0 and p.dash_available():
					want_dash=true
					movement=signf(goal-p.position.x) if absf(goal-p.position.x)>2 else signf(p.position.x-d.spec.centre.x)
				if d.is_dangerous() and not d.deflected:
					var gap: Vector2=d.position-(p.position+Vector2(0,-30))
					if gap.length()<80 and gap.dot(d.motion)<0:
						if p.dash_available():
							want_dash=true
							if movement==0: movement=-signf(gap.x) if gap.x!=0 else toward
						elif p.is_on_floor(): jump_until=tick+24
	# Skulls fall where he stands and where he is going: he runs to the farther wall and does not stop.
	if identity=="gashadokuro" and b.action=="skulls" and b.state=="attack":
		if run_way==0.0 or p.position.x<field.x+30 or p.position.x>field.y-30: run_way=signf((field.x+field.y)*.5-p.position.x)
		movement=run_way
		want_attack=false
	else: run_way=0.0
	if identity=="kurogane" and hole_ahead(p,movement) and p.is_on_floor() and not want_dash: movement=0.0
	if OS.get_environment("BOT_HEAL")!="" and breathe(b,p,tick): return
	if goes_up() and way_up(b,p,tick): return
	move(movement)
	if want_parry: hold("parry",true)
	else: hold("parry",false)
	hold("jump",tick<jump_until)
	if want_dash and dash_until<tick: dash_until=tick+2
	hold("dash",tick<dash_until)
	hold("heavy",want_heavy)
	if not want_heavy and heavy_until>=0 and heavy_until<tick-30: heavy_until=-1
	hold("attack",want_attack and tick%8<2)

## When a guardian reels he does what the arrows over its head ask for: he cuts it freely as long as he may, and
## before the bar has run down he launches it, goes up with it and slams it down. (Not with BOT_STAYS_DOWN=1.)
func goes_up() -> bool: return OS.get_environment("BOT_STAYS_DOWN")==""

func way_up(b,p,tick: int) -> bool:
	var foe=b.foe if b is Duellist else b
	if tick<up_from: up_from=-1
	if up_from<0:
		var gap: float=foe.position.x-p.position.x
		var late: bool=b is Duellist or b.clock>b.stagger_time-1.1
		if not foe.can_be_launched() or not late or not p.is_on_floor() or absf(gap)>foe.profile.body_size.x*.5+44.0 or signf(gap)!=p.facing or p.fsm.state_name in ["Hurt","HeavyAttack"]: return false
		up_from=tick
		launches[0]+=1
	var since: int=tick-up_from
	if since==36 and foe.tumble.tumbling(): launches[1]+=1
	if since>86 or p.fsm.state_name=="Hurt" or since>=36 and not foe.tumble.tumbling():
		up_from=-1
		hold("ui_up",false)
		hold("ui_down",false)
		return false
	var down: Array[String]=[]
	for entry: Array in WAY_UP:
		if since>=entry[0] and since<entry[0]+entry[1]: down.assign(entry.slice(2))
	# (Whatever he holds he keeps holding: a button that goes up and down again is a new press.)
	for key: String in ["move_left","move_right","jump","heavy","parry","dash","skill","ui_up","ui_down","attack"]: hold(key,key in down)
	return true

## With BOT_HEAL=1 it also heals the way a careful player does: wounded, with enough Spirit, at the start of
## an opening or of a stagger. It kneels until the breath is done or something breaks it.
func breathe(b,p,tick: int) -> bool:
	var free: bool=(b.get("resting")==true or b.state=="staggered") and b.clock<.4
	if breathe_until<tick and free and p.is_on_floor() and p.ki>=60 and p.breaths>0 and p.health.current<p.health.maximum:
		release()
		breathe_until=tick+72
	if breathe_until<tick or p.fsm.state_name=="Hurt" or p.health.current==p.health.maximum:
		if breathe_until>=tick: breathe_until=0
		hold("ui_down",false)
		hold("skill",false)
		return false
	hold("ui_down",true)
	hold("skill",true)
	return true

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	if not OS.get_environment("BOT_PATH").is_empty(): progress.set_setting("path",OS.get_environment("BOT_PATH"))
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("forest_edge",Vector2(170,600))
	var only: String=OS.get_environment("BOT_ONLY")
	for pair in GUARDIANS+PARADE+CHAMPIONS:
		if not only.is_empty() and not only.split(",").has(pair[1]): continue
		field=Vector2(410,1650)
		if not await battle(pair[0],pair[1]):
			errors+=1
			push_error("BOSS INPUT FAILURE: "+pair[1])
	release()
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("BOSS INPUT: ",errors," failures")
	quit(0 if errors==0 else 1)
