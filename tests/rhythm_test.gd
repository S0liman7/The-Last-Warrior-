extends "res://tests/combat_case.gd"
## Step 8 of the combat: guardians with a rhythm. Each guardian strings two or three attacks together
## (and as many more as the player's path adds: one, on the Ronin's), then stands open long enough for a full combination of cuts or for one Healing Breath. Nothing of
## the string can hurt him during the opening, and a parry brings it at once.
## (Parts of it can run on their own: BOT_ONLY=kage,okon meets only those two; "rest" is what comes after
## the guardians: the parry, the blow that lands, the moment to heal, what is left, the Inspector.)
const ALL: Array=[["kagemaru_arena","kagemaru"],["tetsu_arena","tetsu_oni"],["chochin_arena","chochin"],["yukiko_arena","yukiko"],["kurogane_arena","kurogane"],
	["spider_nest","jorogumo"],["tengu_perch","karasu_tengu"],["kappa_pool","kappa"],["weasel_den","kamaitachi"],["wheel_yard","wanyudo"],
	["mirror_hall","kage"],
	["kettle_hollow","bunbuku"],["fox_shrine","okon"],["thunder_terrace","raitaro"],["centipede_pit","omukade"],["black_shallows","umibozu"],
	["quiet_inn","oroku"],["ape_quarry","iwao"],["moon_field","mochizuki"],["unburied_field","gashadokuro"],["last_lantern","nurarihyon"]]
var b

func checks() -> void:
	label="RHYTHM"
	for pair in ALL:
		if not only.is_empty() and not only.has(pair[1]): continue
		await meet(pair[0],pair[1])
		numbers(pair[1])
		await strings(pair[1],1,"")
		await opening_of(pair[1])
		var last: int=b.phase_thresholds.size()
		b._begin_phase(last)
		await until(func() -> bool: return b.state=="idle",200)
		await strings(pair[1],2,", in its last phase")
	if not only.is_empty() and not only.has("rest"): return
	await the_parry()
	await the_blow_that_lands()
	await the_moment_to_heal()
	await what_is_left()
	await in_the_inspector()

# --- The guardian ---------------------------------------------------------------------------------
## Goes to its arena and waits until it is ready to fight; nobody is hurt yet.
func meet(room: String,id: String) -> void:
	release_all()
	progress.flags.erase(id+"_defeated")
	await game.load_room(room,Vector2(530,600))
	p=game.player
	v=p.visual
	p.reset_at(Vector2(530,639))
	p.health.immune_left=100000
	b=game.room.boss
	# Its numbers are changed below, never the file they came from.
	b.profile=b.profile.duplicate()
	for i in 900:
		if b.state!="intro" and b.state!="dormant": break
		if b.state=="intro": b.clock=b.profile.intro_seconds
		if paused: game.resume()
		await physics_frame
	hold()

## It stands and waits until the test lets it go.
func hold() -> void:
	if b.state=="attack": b.end_attack(b.action)
	b.strike.disable()
	b.state="idle"
	b.clock=-1000.0
	b.string_left=0
	b.resting=false
	b.taunt_left=0.0
	b.stagger=0.0
	b.velocity=Vector2.ZERO
	game.room.clear_boss_dangers()

## The next attack, as if it had chosen it, with `left` more to come in its string.
func order(action: String,left: int) -> void:
	hold()
	b.action=action
	b.string_left=left
	b.state="telegraph"
	b.clock=0.0
	b.extra_recovery=0.0
	b._face_player()
	b.begin_telegraph(action)

func numbers(id: String) -> void:
	var data=b.profile
	var breath: float=p.fsm.states["Heal"].breath_time
	check(not data.strings.is_empty() and data.strings.all(func(n: int) -> bool: return n==2 or n==3),"%s strings two or three attacks together %s" % [id,str(data.strings)])
	check(data.opening_seconds>=breath+.5,"...and its opening of %.1f s is long enough for a breath of %.1f s" % [data.opening_seconds,breath])

## Anything of its that could hurt him this very moment.
func danger() -> bool:
	if b.strike.enabled: return true
	return get_nodes_in_group("boss_dangers").any(func(d) -> bool: return not d.cancelled and d.is_dangerous() and d.get("deflected")!=true)

## Lets it fight on its own and writes down its strings: the attacks, the pauses between them (in
## frames), how the string ended, how long the opening was, and whether anything could hurt in it.
func watch(wanted: int) -> Array:
	var seen: Array=[]
	var now: Dictionary={"attacks":[],"links":[],"idle":false,"open":0,"danger":false}
	var before: String="idle"
	var pause: int=0
	b.string_left=0
	b.strings_begun=0
	b.clock=0.0
	for i in 6000:
		await physics_frame
		if b.state=="telegraph" and before!="telegraph":
			if before=="recover": now.links.append(pause)
			elif not now.attacks.is_empty(): now.idle=true
			now.attacks.append(b.action)
		if before=="attack" and b.state=="recover": pause=0
		if b.state=="recover":
			pause+=1
			if b.resting:
				now.open+=1
				if danger(): now.danger=true
		var end: String="open" if before=="recover" and b.state=="idle" else ("stagger" if b.state=="staggered" and before!="staggered" else "")
		if not end.is_empty():
			now.end=end
			seen.append(now)
			now={"attacks":[],"links":[],"idle":false,"open":0,"danger":false}
			if seen.size()>=wanted: break
		before=b.state
	hold()
	return seen

func strings(id: String,wanted: int,where: String) -> void:
	p.reset_at(Vector2(760,639))
	p.health.immune_left=100000
	hold()
	var seen: Array=await watch(wanted)
	var told: Array=[]
	var lengths: bool=seen.size()==wanted
	var closed: bool=true
	var clean: bool=true
	var open: bool=true
	var last: bool=true
	var longest: int=0
	for index in seen.size():
		var one: Dictionary=seen[index]
		for pause: int in one.links: longest=maxi(longest,pause)
		told.append("+".join(one.attacks)+("" if one.end=="open" else " (into the wall)"))
		var due: int=b.profile.strings[index%b.profile.strings.size()]+b.string_extra
		# (A guardian that runs into the wall, or is torn out of a lantern, reels before its string is over.)
		if one.end=="open" and one.attacks.size()!=due or one.attacks.size()>due: lengths=false
		if one.idle or one.links.any(func(n: int) -> bool: return n>75): closed=false
		if one.end=="open":
			if absf(one.open-b.profile.opening_seconds*60.0)>3.0: open=false
			var name: String=one.attacks[-1]
			if b.attack_tags(name).has("opener") or b.chains().has(name): last=false
		if one.danger: clean=false
	check(lengths,"%s%s: %s" % [id,where," | ".join(told)])
	check(closed,"...with no more than a short breath between them (%.1f s at most)" % (longest/60.0))
	check(open and clean,"...then it stands open for %.1f s, and nothing can hurt him" % b.profile.opening_seconds)
	check(last,"...and the last attack is a blow, never a move that prepares one")

## All that it has felt so far: whole points, parts of a point, and what its ice has kept off.
func felt() -> float: return taken(b)+(float(b.get("chip")) if b.get("chip")!=null else 0.0)

## The pose of the opening, and whether his cut reaches it. (Over the kappa's pool it is a cut in the air.)
func opening_of(id: String) -> void:
	hold()
	b.position.x=900.0
	b._open("")
	await frames(36)
	check(b.resting and b.get_node("Visual").pose=="winded",id+" shows it: the weapon is down, it is out of breath")
	p.reset_at(Vector2(b.position.x-62,639))
	p.facing=1
	p.health.immune_left=100000
	await frames(3)
	var before: float=felt()
	press("attack")
	await frames(24)
	release("attack")
	check(felt()>before,"...and his cut reaches it")
	await frames(20)
	hold()

# --- What the ronin does --------------------------------------------------------------------------
func the_parry() -> void:
	await meet("kurogane_arena","kurogane")
	p.reset_at(Vector2(700,639))
	p.health.immune_left=0.0
	hold()
	b.position.x=760.0
	order("combo",2)
	p.facing=1
	await until(func() -> bool: return b.state=="telegraph" and b.clock>=b.current_telegraph()-.05,60)
	var parried: Array=[0]
	p.parried.connect(func(_at: Vector2) -> void: parried[0]+=1)
	await tap("parry")
	await until(func() -> bool: return b.resting,40)
	check(parried[0]==1 and b.resting and b.string_left==0 and p.health.current==p.health.maximum,"A parry breaks the string: the opening comes at once")
	p.health.immune_left=100000
	# (In the guardian's own time: the parry slows the world for a moment.)
	var from: float=b.age
	await until(func() -> bool: return b.state!="recover",300)
	check(absf(b.age-from-b.profile.opening_seconds-b.parry_opening)<.1,"...and lasts %.1f s instead of %.1f" % [b.age-from,b.profile.opening_seconds])
	hold()
	b.string_left=2
	b.add_stagger(b.stagger_max)
	check(b.state=="staggered" and b.string_left==0,"A guardian that reels has lost its string too")
	# Two blades that meet cost it one swing, not the string.
	order("combo",2)
	b.state="attack"
	b.on_clash(p)
	check(b.string_left==2 and b.state=="attack","Crossed blades do not break the string")
	hold()

func the_blow_that_lands() -> void:
	p.reset_at(Vector2(700,639))
	p.health.immune_left=0.0
	hold()
	b.position.x=900.0
	order("dash_cut",1)
	await until(func() -> bool: return p.health.current<p.health.maximum,90)
	var taunt: float=b.taunt_left
	await until(func() -> bool: return b.state=="recover",90)
	var waited: Array=[0]
	await until(func() -> bool:
		waited[0]+=1
		return b.state=="telegraph",200)
	check(taunt>0.0 and b.taunt_left<=0.0 and waited[0]>35,"When a blow of the string has landed it taunts before it goes on (%.1f s)" % (waited[0]/60.0))
	p.health.restore()
	hold()

func the_moment_to_heal() -> void:
	# The whole opening with the real keys: wounded, he takes a breath beside the guardian.
	p.reset_at(Vector2(660,639))
	p.health.restore()
	p.health.current=p.health.maximum-2
	p.ki=100.0
	know_all()
	hold()
	b.position.x=760.0
	b.taunt_left=0.0
	b._open("")
	p.health.immune_left=0.0
	await frames(18)
	press("ui_down")
	press("skill")
	await until(func() -> bool: return p.health.current==p.health.maximum-1,90)
	release_all()
	check(p.health.current==p.health.maximum-1 and b.resting,"There is time to see it and take a full breath before it stirs (%.1f s left)" % (b.profile.opening_seconds-b.clock))
	# Or to cut: three cuts, and time to step back.
	hold()
	p.reset_at(Vector2(700,639))
	p.facing=1
	p.health.immune_left=0.0
	b.health.current=b.health.maximum
	b.position.x=760.0
	b._open("")
	var health: int=b.health.current
	await frames(18)
	for k in 3:
		await tap("attack")
		await frames(14)
	await frames(10)
	check(b.resting and b.health.current<=health-3,"...or for a full combination of cuts (%d damage)" % (health-b.health.current))
	check(b.stagger>0.0 and b.stagger<=28.0*b.rest_stagger+.1,"Those cuts hardly shake its balance: one opening does not lead straight into the next (%.0f of %.0f)" % [b.stagger,b.stagger_max])
	hold()
	b.on_hit(p.make_cut_hit(load("res://data/katana/cut_3.tres")))
	var shaken: float=load("res://scripts/world/ronin_path.gd").info("ronin").shaken
	check(is_equal_approx(b.stagger,14.0*shaken) and shaken>b.rest_stagger,"...cuts made while it fights do, with as much as the path lets a plain cut count (%.1f)" % b.stagger)
	hold()

func what_is_left() -> void:
	# Fire that would burn on is put out; a blade he turned back flies on.
	b.phase=1
	p.reset_at(Vector2(600,639))
	p.health.immune_left=100000
	b.position.x=1000.0
	order("fire_wave",0)
	await until(func() -> bool: return b.state=="recover",90)
	check(danger() or b._dangers_left(true),"The last attack may leave fire behind")
	await until(func() -> bool: return b.resting,90)
	check(b.resting and not danger() and not b._dangers_left(true),"...it is put out when the opening begins")
	hold()
	b.phase=0
	await meet("kagemaru_arena","kagemaru")
	b.position.x=1000.0
	order("kunai",0)
	await until(func() -> bool: return b.state=="attack",60)
	await frames(16)
	var blades: Array=get_nodes_in_group("boss_dangers").filter(func(d) -> bool: return d.kind=="kunai")
	blades[1].on_parried(p)
	b._open("")
	await frames(1)
	check(is_instance_valid(blades[1]) and not blades[1].cancelled and (not is_instance_valid(blades[0]) or blades[0].cancelled),"A kunai he parried still flies back at its thrower")
	# His shadows go too.
	hold()
	b._spawn_clones()
	b._open("")
	await frames(2)
	check(get_nodes_in_group("shadow_clones").is_empty(),"Out of breath, Kagemaru cannot keep his shadows")
	hold()

func in_the_inspector() -> void:
	# Every number is the designer's.
	p.reset_at(Vector2(760,639))
	p.health.immune_left=100000
	b.string_extra=0
	b.profile.strings=[1] as Array[int]
	b.profile.opening_seconds=3.0
	var seen: Array=await watch(2)
	check(seen.all(func(one: Dictionary) -> bool: return one.attacks.size()==1 and absf(one.open-180)<=3),"With strings of one and 3 s in the profile, it rests 3 s after every attack")
	b.profile.strings=[3] as Array[int]
	b.profile.link_share=1.0
	b.profile.opening_seconds=1.5
	seen=await watch(1)
	check(seen[0].attacks.size()==3 and seen[0].links.any(func(n: int) -> bool: return n>=40),"With a link share of 1 it takes its whole recovery between two attacks")
