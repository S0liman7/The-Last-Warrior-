extends SceneTree
## Real input against the five guardians, with normal health and damage and no combat cheats.
## The bot reads positions, states and warning marks the way a player reads the screen: it keeps
## its distance during telegraphs, jumps shockwaves and spike lines, steps out of marked spots,
## dashes through thrown blades, punishes recoveries (Iaido Strike when it has the Ki), cuts the
## true lantern, and parries Kurogane's desperation cut when the kanji completes.
const GUARDIANS: Array=[["kagemaru_arena","kagemaru"],["tetsu_arena","tetsu_oni"],["chochin_arena","chochin"],["yukiko_arena","yukiko"],["kurogane_arena","kurogane"],
	["spider_nest","jorogumo"],["tengu_perch","karasu_tengu"],["kappa_pool","kappa"],["weasel_den","kamaitachi"],["wheel_yard","wanyudo"]]
## Skills follow the route: each boss is met with the eight skills of the first stones and those of
## the guardians before it. The bot itself fights with the plain moves: cuts, Iaido, dash and parry.
const STONES: Array=["double_jump","air_dash","falling_cut","healing_breath","rising_cut","kunai","spirit_slash","wall_jump"]
const SKILLS: Dictionary={"kagemaru":[],"tetsu_oni":["shadow_step"],"chochin":["shadow_step","earth_breaker"],"yukiko":["shadow_step","earth_breaker","lantern_drift"],"kurogane":["shadow_step","earth_breaker","lantern_drift","frozen_cut"],
	"jorogumo":[],"karasu_tengu":["shadow_step"],"kappa":["shadow_step","earth_breaker"],"kamaitachi":["shadow_step","earth_breaker","lantern_drift"],"wanyudo":["shadow_step","earth_breaker","lantern_drift","frozen_cut"]}
## Distance kept from each boss while it is winding up or striking.
const SPACING: Dictionary={"kagemaru":230.0,"tetsu_oni":250.0,"chochin":230.0,"yukiko":300.0,"kurogane":250.0,
	"jorogumo":210.0,"karasu_tengu":230.0,"kappa":230.0,"kamaitachi":260.0,"wanyudo":270.0}
var game
var progress
var errors: int=0
var jump_until: int=0
var dash_until: int=0
var heavy_until: int=-1
var parry_until: int=0

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func release() -> void:
	for key in ["move_left","move_right","jump","attack","heavy","parry","dash","skill"]: Input.action_release(key)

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

func safe_spot(p,b,identity: String,open: bool,target: Vector2,reach: float) -> float:
	var best_x: float=p.position.x
	var best: float=-INF
	var spacing: float=SPACING[identity]
	if identity=="yukiko" and b.action in ["spin","frost_breath"]: spacing=340.0
	if identity=="kurogane" and b.action=="flurry": spacing=290.0
	var push: float=game.room.wind_at(p.position+Vector2(0,-20))
	for k in range(-16,17):
		var x: float=clampf(p.position.x+k*14.0,410.0,1650.0)
		var score: float=-absf(x-p.position.x)*.03
		for d in get_nodes_in_group("boss_dangers"):
			if d.cancelled: continue
			var near: bool=absf(d.position.x-x)<d.dimensions.x*.5+22
			if not near: continue
			match d.kind:
				"falling","blast":
					if d.age<d.warning_seconds+d.active_seconds: score-=60.0
				"fire":
					if d.age>=d.warning_seconds-.35: score-=45.0
				"spikes":
					# Long beds always; a short spike or spout while there is still time to step off.
					if d.active_seconds>=1.0 or d.age<d.warning_seconds-.25: score-=45.0
				"breath":
					score-=30.0
		if identity=="kurogane" and unsafe_floor(x): score-=70.0
		if open:
			score-=absf(absf(target.x-x)-reach*.7)*.06
		else:
			var gap: float=absf(b.position.x-x)
			if gap<spacing: score-=(spacing-gap)*.12
			if identity=="yukiko" and b.action=="frost_breath":
				var front: float=float(b.facing)*(x-b.position.x)
				if front>0 and front<360: score-=30.0
		# Leaning into the blizzard keeps the ronin off the edges.
		if push!=0 and ((push<0 and x<520) or (push>0 and x>1540)): score-=25.0
		if score>best:
			best=score
			best_x=x
	return best_x

func hole_ahead(p,direction: float) -> bool:
	if direction==0: return false
	var x: float=p.position.x+signf(direction)*40
	for piece in game.room.collapsible:
		if not piece.is_solid() and x>piece.position.x and x<piece.position.x+piece.dimensions.x: return true
	return false

func battle(room_id: String,identity: String) -> bool:
	progress.flags.erase(identity+"_defeated")
	progress.skills.clear()
	for skill in STONES+SKILLS[identity]: progress.unlock_skill(skill)
	progress.activate_checkpoint(room_id,Vector2(170,600))
	for attempt in 5:
		release()
		await game.load_room(room_id,Vector2(530,600))
		game.player.reset_at(Vector2(530,600))
		await frames(4)
		if paused:
			# Kurogane's words before the duel.
			game.resume()
		# Each new try begins a moment later, as a player's would; otherwise a retry would be the
		# very same fight again, blow for blow.
		await frames(200+attempt*7)
		var b=game.room.boss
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
		for tick in 21600:
			if b.health.dead:
				print("BOSS INPUT VICTORY: ",identity," attempt ",attempt+1," HP ",game.player.health.current,"/",game.player.health.maximum," seconds ",snappedf(tick/60.0,.1))
				release()
				return true
			if game.player.health.dead: break
			if paused:
				await physics_frame
				continue
			step(b,identity,tick)
			await physics_frame
		print("BOSS RETRY: ",identity," attempt ",attempt+1," boss HP ",b.health.current,"/",b.health.maximum," phase ",b.phase," player HP ",game.player.health.current)
		release()
		# "You have fallen": choose Retry, as a player would.
		for i in 150:
			if game.ui.mode=="death": break
			await physics_frame
		game._on_command("retry")
		await frames(60)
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
	var airborne_target: bool=target.y<p.position.y-70
	var reach: float=58.0 if airborne_target else 66.0
	# Where to stand: the safest nearby spot (out of marks and holes, away from the guardian
	# while it threatens, within reach of it while it is open).
	var goal: float=safe_spot(p,b,identity,open,target,reach)
	movement=signf(goal-p.position.x) if absf(goal-p.position.x)>6 else 0.0
	if open:
		if adx>170 and p.dash_available() and b.state in ["recover","staggered"] and signf(goal-p.position.x)==toward: want_dash=true
		if adx<reach+26:
			if absf(goal-p.position.x)<=40: movement=toward if adx>reach-20 else 0.0
			if airborne_target:
				if p.is_on_floor() and adx<70: jump_until=tick+24
				if not p.is_on_floor() and p.velocity.y>-260: want_attack=true
			else:
				want_attack=true
		# The Iaido Strike: to crack Yukiko's armour, or to punish a staggered guardian.
		var heavy_target: bool=(identity=="yukiko" and b.armored) or b.state=="staggered" or p.ki>=60
		if heavy_until<0 and not airborne_target and heavy_target and p.ki>=p.heavy_ki_cost and adx>30 and adx<150 and p.is_on_floor() and b.state in ["recover","staggered"]:
			heavy_until=tick+18
			want_heavy=true
		if want_heavy: want_attack=false
	elif (p.position.x<450 or p.position.x>1610) and adx<170 and b.state=="telegraph" and telegraph_left<.25 and p.dash_available():
		# Cornered: slip through the guardian before the blow lands.
		movement=toward
		want_dash=true
	# Lunging attacks: dash through the guardian as it arrives, or jump it from afar.
	var lunge: bool=b.action in ["dash_slash","charge","dash_cut","iaido","ambush","hair_whip","grab","whirl_dash","roll","dive"]
	if lunge and b.state=="attack":
		var coming: bool=signf(b.velocity.x)==signf(p.position.x-b.position.x) and absf(b.velocity.x)>150
		if coming and absf(b.position.x-p.position.x)<150:
			if p.dash_available():
				movement=signf(b.position.x-p.position.x)
				want_dash=true
			elif p.is_on_floor(): jump_until=tick+26
	elif lunge and b.state=="telegraph" and telegraph_left<.1 and absf(b.position.x-p.position.x)>230 and p.is_on_floor() and b.action in ["dash_slash","dash_cut","iaido","charge","whirl_dash"]:
		jump_until=tick+26
	if identity=="kurogane" and b.action=="desperation" and b.state=="telegraph":
		# Face the demon, and parry as the last stroke of the kanji lands.
		movement=signf(b.position.x-p.position.x) if telegraph_left>.12 else 0.0
		if telegraph_left<.1 and parry_until<tick: parry_until=tick+3
		want_parry=parry_until>tick
		want_attack=false
	# Jumps over what runs along the floor; dashes through what flies.
	for d in get_nodes_in_group("boss_dangers"):
		if d.cancelled: continue
		var hx: float=d.position.x-p.position.x
		var half: float=d.dimensions.x*.5
		match d.kind:
			"shockwave":
				var coming: bool=absf(hx)<30 or signf(d.motion.x)==-signf(hx)
				if coming and absf(hx)<half+46 and d.age>=d.warning_seconds-.05 and p.is_on_floor(): jump_until=tick+26
			"spikes":
				if d.active_seconds<1.0 and absf(hx)<half+14 and d.age>=d.warning_seconds-.17 and d.age<d.warning_seconds+d.active_seconds and p.is_on_floor(): jump_until=tick+30
			"falling","blast":
				if absf(hx)<half+20 and d.age<d.warning_seconds+.05:
					# Standing on a mark: get to the nearest safe spot before anything else.
					want_attack=false
					movement=signf(goal-p.position.x) if absf(goal-p.position.x)>2 else -signf(hx)
			"kunai","wisp":
				if d.is_dangerous() and not d.deflected:
					var gap: Vector2=d.position-(p.position+Vector2(0,-30))
					if gap.length()<80 and gap.dot(d.motion)<0:
						if p.dash_available():
							want_dash=true
							if movement==0: movement=-signf(gap.x) if gap.x!=0 else toward
						elif p.is_on_floor(): jump_until=tick+24
	if identity=="kurogane" and hole_ahead(p,movement) and p.is_on_floor() and not want_dash: movement=0.0
	move(movement)
	if want_parry: hold("parry",true)
	else: hold("parry",false)
	hold("jump",tick<jump_until)
	if want_dash and dash_until<tick: dash_until=tick+2
	hold("dash",tick<dash_until)
	hold("heavy",want_heavy)
	if not want_heavy and heavy_until>=0 and heavy_until<tick-30: heavy_until=-1
	hold("attack",want_attack and tick%8<2)

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("forest_edge",Vector2(170,600))
	var only: String=OS.get_environment("BOT_ONLY")
	for pair in GUARDIANS:
		if not only.is_empty() and not only.split(",").has(pair[1]): continue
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
