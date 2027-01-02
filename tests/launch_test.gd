extends "res://tests/combat_case.gd"
## Who can be launched, when, and how he comes down again: every enemy of the road, the named
## thieves and all guardians. Nobody strikes back in the air, nobody is launched twice before he stands again,
## nobody can be struck while he gets up, nobody gets stuck, and no combo goes on for ever. And what a guardian
## answers to somebody who tries the same trick again and again.
## (How high a foe flies and the combo in the air: air_combo_test.)
const KINDS: Array[String]=["bandit","villager","archer","ice_archer","wolf","monk","komainu","elite","oni_guard","yurei"]
## Seconds from the first touch of the ground until he stands: in that time nothing can strike him.
const SAFE: float=0.4
## How high a launcher throws (px), for those who get the full share of it.
const HEIGHT: float=117.0
## The guardians in three portions, for three processes at once.
const PORTIONS: int=3
var arenas: Array=[]

func checks() -> void:
	label="LAUNCH"
	know_all()
	count_lost_presses()
	var others: Dictionary=load("res://tests/boss_input_test.gd").get_script_constant_map()
	arenas=others.GUARDIANS+others.PARADE
	if wanted("foes"):
		await no_blow_in_the_air()
		await up_and_down()
		await named_thieves()
	if wanted("places"):
		await walls_and_edges()
	for index in PORTIONS:
		if wanted("guardians_%d" % (index+1)):
			for at in range(index,arenas.size(),PORTIONS): await guardian(arenas[at][1])
	if wanted("ends"):
		await a_new_phase()
		await the_last_blow()
		await the_ronin_falls()
	if wanted("tricks"):
		await running_through()
		await what_counts()
		await its_eyes()
	if wanted("endless"):
		await no_endless_combo()

# --- Helpers --------------------------------------------------------------------------------------
func blow(state: String) -> HitData: return p.make_cut_hit(p.fsm.get_state(state).cut)

func strike(foe: Node,state: String) -> int:
	foe.health.immune_left=0
	return foe.get_node("Hurtbox").take_hit(blow(state))

## Waits until he lies there, and gives back how many seconds pass until he stands. `struck[0]` counts the blows
## that found him in that time (one is tried in every frame).
func gets_up(foe: Node,struck: Array[int]) -> float:
	await until(func() -> bool: return foe.tumble.on_the_ground(),240)
	var seconds: float=0.0
	while foe.tumble.on_the_ground() and seconds<2.0:
		if strike(foe,"Cut1")==HitData.Result.HIT: struck[0]+=1
		await physics_frame
		# (While a hit holds it, its clock stands still.)
		if not frozen(foe): seconds+=1.0/60.0
	return seconds

## A guardian in his arena who does nothing of his own accord, and the ronin at arm's length in front of him.
func face(id: String) -> Node:
	var pair: Array=arenas.filter(func(entry: Array) -> bool: return entry[1]==id)[0]
	release_all()
	progress.flags.erase(id+"_defeated")
	# (Whoever falls comes back to this arena.)
	progress.activate_checkpoint(pair[0],Vector2(170,600))
	await game.load_room(pair[0],Vector2(530,600))
	p=game.player
	v=p.visual
	p.reset_at(Vector2(530,600))
	await frames(4)
	# (Lord Kurogane has something to say first.)
	if paused: game.resume()
	var b=game.room.boss
	b.peaceful=true
	await until(func() -> bool: return b.state=="intro",60)
	b.clock=b.profile.intro_seconds
	await until(func() -> bool: return b.active,10)
	# (Not where the pool of the kappa is.)
	b.position.x=700.0 if id=="kappa" else 900.0
	await beside(b)
	return b

func beside(b: Node) -> void:
	await stand(b.position.x-b.profile.body_size.x*.5-24.0)
	p.facing=1

func reel(b: Node) -> void:
	b.add_stagger(b.stagger_max)
	# (One that flies has to come down first.)
	await until(func() -> bool: return b.position.y>=b.floor_y-1.0,60)

# --- The enemies of the road ----------------------------------------------------------------------
func no_blow_in_the_air() -> void:
	# Launched in the middle of a wind-up: nothing comes of it, and nothing begins before he stands again.
	var wrong: Array[String]=[]
	for kind in KINDS:
		for moment: String in ["windup","attack"]:
			await stand(300)
			var foe=spawn(kind,352,true)
			foe.health.configure(90)
			if kind=="yurei": foe.position.y=FLOOR-40.0
			await frames(1)
			foe.fade=1.0
			foe.aim=p.position+Vector2(0,-30)
			foe._face()
			foe.change(moment)
			await frames(3)
			var landed: bool=strike(foe,"RisingCut")==HitData.Result.HIT
			var busy: int=0
			var ticks: int=0
			while foe.tumble.tumbling() and ticks<150:
				if foe.state!="launched" or foe.strike.enabled or not get_nodes_in_group("projectiles").is_empty() or not get_nodes_in_group("enemy_dangers").is_empty(): busy+=1
				await physics_frame
				ticks+=1
			if not landed or busy>0 or ticks<40: wrong.append("%s (%s): struck %s, busy in %d of %d frames" % [kind,moment,str(landed),busy,ticks])
			for shot in get_nodes_in_group("projectiles"): shot.queue_free()
			await clear_enemies()
	check(wrong.is_empty(),"Launched in the middle of a blow, nobody finishes it, and nobody begins one in the air%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))

func up_and_down() -> void:
	var wrong: Array[String]=[]
	var safe: Array[float]=[INF,0.0]
	var idle: Array[float]=[0.0]
	for kind in KINDS:
		await stand(300)
		var foe=spawn(kind,352,true)
		foe.health.configure(200)
		if kind=="yurei": foe.position.y=FLOOR-40.0
		foe.fade=1.0
		foe.change("recover")
		strike(foe,"RisingCut")
		var top: float=FLOOR
		for i in 20:
			await physics_frame
			top=minf(top,foe.position.y)
		# A second launcher in the air throws him no higher, and a slam brings him down.
		strike(foe,"RisingCut")
		for i in 24:
			await physics_frame
			top=minf(top,foe.position.y)
		if absf(FLOOR-top-HEIGHT)>14.0: wrong.append("%s flew %.0f px high" % [kind,FLOOR-top])
		strike(foe,"FallingCut")
		var struck: Array[int]=[0]
		var health: int=foe.health.current
		var took: float=await gets_up(foe,struck)
		safe[0]=minf(safe[0],took)
		safe[1]=maxf(safe[1],took)
		if struck[0]>0 or foe.health.current!=health: wrong.append("%s was struck %d times while he got up" % [kind,struck[0]])
		if foe.tumble.turn!=0.0 or stuck(foe) and kind!="yurei": wrong.append("%s does not stand straight" % kind)
		# He answers soon, and can be launched again.
		var waited: int=0
		while foe.state=="recover" and waited<90:
			await physics_frame
			waited+=1
		idle[0]=maxf(idle[0],waited/60.0)
		foe.fade=1.0
		foe.change("recover")
		if strike(foe,"RisingCut")!=HitData.Result.HIT or not foe.launched: wrong.append("%s cannot be launched again" % kind)
		for shot in get_nodes_in_group("projectiles"): shot.queue_free()
		await clear_enemies()
	check(wrong.is_empty(),"Every enemy flies as high as a jump, only once, comes down, gets up and can be launched again%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	check(safe[0]>SAFE-.03 and safe[1]<SAFE+.06,"While he lies there and gets up nothing can strike him (%.2f to %.2f s)" % safe)
	check(idle[0]<.6,"On his feet again he does not wait long with his answer (at most %.2f s)" % idle[0])

func named_thieves() -> void:
	var wrong: Array[String]=[]
	var who_are_they: Array=load("res://scripts/world/ronin_quests.gd").CHAMPIONS.keys()
	for who: String in who_are_they:
		await stand(300)
		var thief=game.room.spawn_champion(who,Vector2(356,640))
		thief.peaceful=true
		thief.change("recover")
		await frames(3)
		if thief.can_be_launched() or strike(thief,"RisingCut")!=HitData.Result.HIT or thief.launched: wrong.append("%s flies at once" % who)
		await frames(10)
		thief.on_parried(p)
		if not thief.can_be_launched(): wrong.append("%s does not reel after a parry" % who)
		strike(thief,"RisingCut")
		await frames(4)
		if not thief.launched or thief.can_be_launched(): wrong.append("%s is not launched after a parry" % who)
		var struck: Array[int]=[0]
		var took: float=await gets_up(thief,struck)
		if struck[0]>0 or absf(took-SAFE)>.05: wrong.append("%s: struck %d times while he got up (%.2f s)" % [who,struck[0],took])
		await clear_enemies()
		game.room.champion=null
	check(wrong.is_empty() and who_are_they.size()==5,"The five named thieves go up only while they reel from a parry%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))

# --- Walls, ledges, edges -------------------------------------------------------------------------
func walls_and_edges() -> void:
	var wrong: Array[String]=[]
	for place: String in ["a wall behind him","a low ceiling","both"]:
		var stones: Array=[]
		if place!="a low ceiling": stones.append(game.room._wall(Rect2(386,300,40,340)))
		if place!="a wall behind him": stones.append(game.room._wall(Rect2(200,540,300,30)))
		await frames(2)
		for kind in KINDS:
			await stand(300)
			var foe=await target(kind,352)
			await keys([[0,"attack","ui_up",24],[24,"attack"],[36,"attack"],[48,"attack"],[60,"attack","ui_down"]],70,Callable(),120)
			await until(func() -> bool: return not foe.tumble.tumbling(),150)
			if foe.tumble.tumbling() or kind!="yurei" and (stuck(foe) or absf(foe.position.y-FLOOR)>1.5) or stuck(p) or p.fsm.state_name!="Idle": wrong.append("%s, %s: he %s in %s, the foe %s" % [place,kind,str(p.position.round()),p.fsm.state_name,str(foe.position.round())])
			await clear_enemies()
		for stone in stones: stone.queue_free()
		await frames(2)
	check(wrong.is_empty(),"In a corner and under a ceiling everybody comes down and stands%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	# On a ledge he comes down where he stood.
	await stand(300)
	var ledge: Rect2=game.room.data.ledges[0] if game.room.data.ledges[0] is Rect2 else game.room.data.ledges[0][0]
	var up_there=await target("bandit",ledge.get_center().x)
	up_there.position.y=ledge.position.y-1.0
	await frames(8)
	var stood: float=up_there.position.y
	strike(up_there,"RisingCut")
	await until(func() -> bool: return not up_there.launched,200)
	check(stood<FLOOR-40.0 and absf(up_there.position.y-stood)<1.5,"On a ledge he comes down on the ledge (%.0f px over the floor)" % (FLOOR-up_there.position.y))
	await clear_enemies()
	# Over the edge of the floor (it ends at 1040) a bandit falls and is gone; a ghost catches itself.
	for kind: String in ["bandit","yurei"]:
		await stand(300)
		var foe=await target(kind,1030)
		strike(foe,"RisingCut")
		foe.velocity.x=240.0
		await frames(6)
		foe.velocity.x=240.0
		if kind=="bandit":
			var gone: bool=await until(func() -> bool: return not is_instance_valid(foe) or foe.health.dead,300)
			check(gone,"A bandit thrown over the edge is gone")
		else:
			await until(func() -> bool: return not foe.launched,300)
			check(not foe.launched and not foe.health.dead and foe.position.x>1040.0 and foe.position.y<game.room.room_size.y,"A ghost thrown over the edge floats there again")
		await clear_enemies()

# --- The guardians --------------------------------------------------------------------------------
## Everything about one guardian: the full bar, one flight, the whole way up and down, and his feet again.
func guardian(id: String) -> void:
	var b=await face(id)
	var wrong: Array[String]=[]
	var share: float=b.profile.launch_share
	var mask: int=b.collision_mask
	var blows: Array[int]=[0]
	b.get_node("Hurtbox").struck.connect(func(_hit: HitData,_amount: float) -> void: blows[0]+=1)
	# The bar is not full: he is cut, and nothing more.
	b.position.y=b.floor_y
	strike(b,"RisingCut")
	await frames(6)
	if blows[0]!=1 or b.tumble.tumbling() or b.can_be_launched(): wrong.append("launched although the bar is not full")
	if b.stagger<=0.0 or b.stagger_ratio()>=1.0: wrong.append("the blow does not fill the bar")
	# It is full: the whole way up and down.
	await reel(b)
	var full: float=b.stagger_ratio()
	if b.state!="staggered" or full<.6 or not b.can_be_launched(): wrong.append("the full bar does not open him (%s, %.2f)" % [b.state,full])
	await beside(b)
	b.clock=0.0
	blows[0]=0
	var top: Array[float]=[b.floor_y]
	var odd: Array[String]=[]
	var tumbled: Array[bool]=[false]
	await keys([[0,"attack","ui_up",24],[24,"attack"],[36,"attack"],[48,"attack"],[60,"attack","ui_down"]],76,func(_tick: int) -> void:
		top[0]=minf(top[0],b.position.y)
		if not b.tumble.tumbling():
			if tumbled[0]: return
			return
		tumbled[0]=true
		if b.state!="staggered" and not odd.has(b.state): odd.append(b.state)
		if b.strike.enabled: odd.append("his blade is out")
		if b.stagger!=0.0: odd.append("the bar is not empty")
		if b.can_be_launched(): odd.append("he could be launched again"))
	var high: float=b.floor_y-top[0]
	if not tumbled[0] or absf(high-HEIGHT*share)>HEIGHT*.16: wrong.append("he flies %.0f px high instead of %.0f" % [high,HEIGHT*share])
	if not odd.is_empty(): wrong.append("in the air: "+", ".join(odd.slice(0,3)))
	var found: int=blows[0]
	if found<4: wrong.append("only %d of the five blows find him" % found)
	var struck: Array[int]=[0]
	var took: float=await gets_up(b,struck)
	if struck[0]>0 or absf(took-SAFE)>.05: wrong.append("struck %d times while he gets up (%.2f s)" % [struck[0],took])
	# He stands, and everything is as it was.
	if b.state not in ["idle","telegraph"] or b.stagger!=0.0 or b.tumble.turn!=0.0: wrong.append("he does not stand again (%s, bar %.0f)" % [b.state,b.stagger])
	if b.collision_mask!=mask or b.position.x<b.arena_left-.1 or b.position.x>b.arena_right+.1 or absf(b.position.y-b.floor_y)>3.0 and not b.flying(): wrong.append("he stands in the wrong place: %s" % str(b.position.round()))
	strike(b,"RisingCut")
	await frames(5)
	if b.tumble.tumbling(): wrong.append("he is launched a second time")
	# A launcher that fills the last bit of the bar launches him itself.
	b.stagger=b.stagger_max-1.0
	strike(b,"RisingCut")
	await frames(6)
	if not b.tumble.tumbling() or b.stagger!=0.0: wrong.append("the launcher that fills the bar does not launch him (bar %.0f)" % b.stagger)
	await until(func() -> bool: return not b.tumble.tumbling(),200)
	if b.flying():
		# (As long as he is peaceful he stays within reach.)
		b.peaceful=false
		if not await until(func() -> bool: return b.position.y<b.floor_y-30.0,150): wrong.append("he does not rise again (%.0f px)" % (b.floor_y-b.position.y))
		b.peaceful=true
	check(wrong.is_empty() and p.fsm.state_name=="Idle" and not stuck(p),"%s: only with a full bar, once, %.0f px high, %d blows on the way, %.2f s to get up%s" % [b.profile.display_name,high,found,took,"" if wrong.is_empty() else ": "+"; ".join(wrong)])

# --- How a flight can end -------------------------------------------------------------------------
func a_new_phase() -> void:
	var wrong: Array[String]=[]
	for id: String in ["kagemaru","kurogane","jorogumo","kappa"]:
		var b=await face(id)
		b.health.current=int(b.health.maximum*b.phase_thresholds[0])+1
		await reel(b)
		await beside(b)
		strike(b,"RisingCut")
		await frames(8)
		strike(b,"AirCut3")
		strike(b,"FallingCut")
		if not b.tumble.tumbling() or b.phase!=0: wrong.append("%s changes in the air" % id)
		await until(func() -> bool: return b.state=="phase_shift",180)
		# (One that flies begins to rise at once.)
		var on_floor: bool=b.position.y>=b.floor_y-(12.0 if b.flying() else 2.0)
		if b.state!="phase_shift" or not on_floor or b.tumble.tumbling(): wrong.append("%s does not change when he stands again (%s)" % [id,b.state])
		await until(func() -> bool: return b.state=="idle",240)
		if b.phase!=1 or b.stagger!=0.0 or b.get_node("Hurtbox").collision_layer!=16: wrong.append("%s is not himself in his second phase" % id)
	check(wrong.is_empty(),"A flight that takes him below half his health ends first; then his next phase begins%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))

func the_last_blow() -> void:
	var wrong: Array[String]=[]
	for id: String in ["kagemaru","tetsu_oni","jorogumo","raitaro"]:
		var b=await face(id)
		b.phase_pending=b.phase_thresholds.size()
		b.phase=b.phase_pending
		await reel(b)
		await beside(b)
		strike(b,"RisingCut")
		await frames(14)
		b.health.current=1
		strike(b,"AirCut3")
		if not b.health.dead or b.position.y>b.floor_y-20.0: wrong.append("%s does not die in the air" % id)
		await frames(70)
		if is_instance_valid(b) and absf(b.position.y-b.floor_y)>3.0: wrong.append("%s does not fall to the ground (%.0f px over it)" % [id,b.floor_y-b.position.y])
		if not progress.flags.has(id+"_defeated"): wrong.append("%s is not counted as beaten" % id)
		await until(func() -> bool: return not p.locked and game.ui.mode=="none" and not game.busy,600)
		if p.locked: wrong.append("the ronin is not free after %s" % id)
		if paused: game.resume()
	check(wrong.is_empty(),"The last blow in the air: he falls to the ground, and the duel is won%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))

func the_ronin_falls() -> void:
	var wrong: Array[String]=[]
	for id: String in ["yukiko","karasu_tengu"]:
		var b=await face(id)
		await reel(b)
		await beside(b)
		strike(b,"RisingCut")
		await frames(12)
		p.health.immune_left=0
		p.health.damage(99,Vector2.LEFT)
		# (The world holds its breath when he falls: that takes longer than usual.)
		await until(func() -> bool: return not b.tumble.tumbling(),200)
		if b.state!="aborted" or b.position.y<b.floor_y-(12.0 if b.flying() else 2.0) or b.tumble.tumbling(): wrong.append("%s hangs in the air (%s, %.0f px)" % [id,b.state,b.floor_y-b.position.y])
		await until(func() -> bool: return game.ui.mode=="death",400)
		game._on_command("retry")
		await until(func() -> bool: return not game.busy and game.ui.mode=="none",300)
		p=game.player
		b=game.room.boss
		if b.state!="dormant" and b.state!="intro" or b.stagger!=0.0 or b.tumble.tumbling() or b.health.current!=b.health.maximum: wrong.append("%s does not begin anew" % id)
	check(wrong.is_empty(),"The ronin falls while the guardian flies: that one comes down, and the next try begins anew%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	# Another room in the middle of a flight leaves nothing behind.
	await face("kagemaru")
	await reel(game.room.boss)
	strike(game.room.boss,"RisingCut")
	await frames(6)
	await enter("dojo",Vector2(300,639))
	check(game.room.boss==null and p.fsm.state_name=="Idle","Another room in the middle of a flight leaves nothing behind")

# --- The same trick again and again ---------------------------------------------------------------
## He stands there and does nothing, but he has his eyes and his voice.
func hold_still(b: Node) -> void:
	b.peaceful=false
	b.state="idle"
	b.resting=false
	b.clock=-30.0
	b.strike.disable()
	game.room.clear_boss_dangers()

func the_shout() -> Node:
	for danger in get_nodes_in_group("boss_dangers"):
		if danger.kind=="shout" and not danger.cancelled: return danger
	return null

func running_through() -> void:
	var wrong: Array[String]=[]
	for id: String in ["kagemaru","tetsu_oni"]:
		var b=await face(id)
		b.health.configure(400)
		hold_still(b)
		var runs: int=0
		var at: Array[float]=[]
		while runs<3 and b.shouts==0:
			p.health.immune_left=100.0
			p.facing=1 if b.position.x>p.position.x else -1
			var side: int=p.facing
			p.position.x=b.position.x-side*(b.profile.body_size.x*.5+26.0)
			await tap("dash")
			await until(func() -> bool: return p.fsm.state_name!="Dash",40)
			if (p.position.x-b.position.x)*side<=0.0: wrong.append("%s: he does not get through" % id)
			runs+=1
			at.append(b.age)
			await until(func() -> bool: return p.dash_available(),90)
		if runs!=3 or b.shouts!=1 or the_shout()==null: wrong.append("%s shouts %d times after %d runs (at %s)" % [id,b.shouts,runs,str(at)])
	check(wrong.is_empty(),"Whoever runs through a guardian three times in a few seconds is shouted off%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	# Right behind a cut it is safe, and the blade finds nothing. It has felt him all the same, once for each dash.
	var b=await face("kagemaru")
	b.health.configure(400)
	hold_still(b)
	var counted: Array[float]=[]
	for safe: float in [0.0,10.0]:
		b.provocations.clear()
		b.health.immune_left=safe
		var had: float=taken(b)
		p.health.immune_left=100.0
		p.facing=1 if b.position.x>p.position.x else -1
		p.position.x=b.position.x-p.facing*(b.profile.body_size.x*.5+26.0)
		await until(func() -> bool: return p.dash_available(),90)
		await tap("dash")
		await until(func() -> bool: return p.fsm.state_name!="Dash",40)
		await frames(2)
		counted.append(b.provocations.reduce(func(sum: float,one: Vector2) -> float: return sum+one.y,0.0))
		counted.append(taken(b)-had)
	b.health.immune_left=0.0
	check(counted==[1.0,1.0,1.0,0.0],"A dash through it counts once, also when his blade finds it safe %s" % [counted])
	# High over its head he is not in its way.
	b.provocations.clear()
	p.facing=1 if b.position.x>p.position.x else -1
	var side: int=p.facing
	p.position=Vector2(b.position.x-side*60.0,b.position.y-b.profile.body_size.y-14.0)
	p.velocity=Vector2.ZERO
	p.air_dashes=1
	p.dash_cooldown_left=0.0
	await tap("dash")
	await until(func() -> bool: return p.fsm.state_name=="Dash",6)
	await until(func() -> bool: return p.fsm.state_name!="Dash",40)
	check((p.position.x-b.position.x)*side>0.0 and b.provocations.is_empty(),"A dash over its head does not")
	# The same with the skill.
	b=await face("yukiko")
	b.health.configure(400)
	hold_still(b)
	var cuts: int=0
	while cuts<3 and b.shouts==0:
		p.health.immune_left=100.0
		p.ki=p.max_ki
		p.facing=1 if b.position.x>p.position.x else -1
		await tap("dash_slash")
		await until(func() -> bool: return p.fsm.state_name=="Idle",90)
		cuts+=1
	await frames(2)
	check(cuts==3 and b.shouts==1,"The Dash Slash is no way round that (%d of them)" % cuts)

## The weight of every kind of blow, for the shout and for the bar.
func what_counts() -> void:
	var b=await face("kagemaru")
	b.health.configure(400)
	hold_still(b)
	var through: HitData=HitData.make(1,Vector2.RIGHT,p,false)
	through.kind="dash"
	through.through=true
	through.stagger=6.0
	var above: HitData=blow("Cut1")
	above.from_above=true
	check(b._provokes(through)==1.0 and b._provokes(above)==1.0,"A run through him and a strike from above count fully")
	var cut: float=b._provokes(blow("Cut1"))
	var air: float=b._provokes(blow("AirCut1"))
	check(cut>0.0 and cut<=.25 and air>cut and air<.5,"A plain cut counts little (%.2f), one in the air a little more (%.2f)" % [cut,air])
	b.state="attack"
	check(b._provokes(through)<.5,"To dash through a blow that is really coming is a fair dodge (%.2f)" % b._provokes(through))
	b.state="staggered"
	var open: float=b._provokes(through)+b._provokes(blow("Cut1"))+b._provokes(blow("AirCut1"))
	hold_still(b)
	b.resting=true
	open+=b._provokes(through)+b._provokes(blow("Cut1"))+b._provokes(blow("AirCut1"))
	check(open==0.0,"While he reels or is out of breath everything is allowed")
	hold_still(b)
	# The bar.
	var fills: Dictionary={}
	for state: String in ["Cut1","Cut3","RisingCut","HeavyAttack","WindBlade","DashSlash"]:
		b.stagger=0.0
		var hit: HitData=p.fsm.get_state(state).blow() if p.fsm.get_state(state).has_method("blow") else blow(state)
		if state=="HeavyAttack": hit.kind="heavy"
		b.on_hit(hit)
		fills[state]=b.stagger/hit.stagger
		b.provocations.clear()
	var share: float=load("res://scripts/world/ronin_path.gd").info("ronin").shaken
	check(share<1.0 and is_equal_approx(fills.Cut1,share) and is_equal_approx(fills.Cut3,share) and is_equal_approx(fills.RisingCut,share) and fills.HeavyAttack==1.0 and fills.WindBlade==1.0 and fills.DashSlash==1.0,"Plain cuts fill only a part of what they could, the Iaido Strike and the skills all of it (%s)" % str(fills))
	progress.set_setting("path","traveller")
	b.stagger=0.0
	b.on_hit(blow("Cut1"))
	check(is_equal_approx(b.stagger,blow("Cut1").stagger),"On the Traveller's path a plain cut fills all of it, too")
	progress.set_setting("path","ronin")
	b.provocations.clear()
	b.stagger=0.0
	for i in 3:
		b.state="attack"
		b.action="dash_slash"
		b.on_parried(p)
	check(b.state=="staggered","Three perfect parries fill the bar")
	# Somebody who only cuts away at him.
	hold_still(b)
	b.stagger=0.0
	b.stagger_max=100000.0
	b.provocations.clear()
	b.shouts=0
	await beside(b)
	var ticks: int=0
	while b.shouts==0 and ticks<900:
		p.health.immune_left=100.0
		hold("attack",ticks%6<3)
		hold("move_right",b.position.x-p.position.x>44.0)
		await physics_frame
		ticks+=1
	release_all()
	check(b.shouts==1 and ticks>150,"Whoever only cuts away at him, without a pause, hears the shout after a while (%.1f s)" % (ticks/60.0))

func hold(action: String,down: bool) -> void:
	if down: press(action)
	else: Input.action_release(action)

## A blow that goes forward goes where the ronin stands, if he slips behind the guardian too early.
func its_eyes() -> void:
	var wrong: Array[String]=[]
	for path: String in ["ronin","traveller"]:
		progress.set_setting("path",path)
		for pair: Array in [["tetsu_oni","overhead"],["iwao","fists"],["mochizuki","mallet"]]:
			for early: bool in [true,false]:
				var b=await face(pair[0])
				hold_still(b)
				await stand(b.position.x-90.0)
				b._face_player()
				b.action=pair[1]
				b.string_left=0
				b.state="telegraph"
				b.clock=0.0
				b.begin_telegraph(pair[1])
				var share: float=b.eyes_share-.25 if early else b.eyes_share+.1
				await until(func() -> bool: return b.clock>=b.current_telegraph()*share,120)
				p.position.x=b.position.x+90.0
				p.health.immune_left=100.0
				await until(func() -> bool: return b.state!="telegraph",120)
				var follows: bool=b.facing==1
				if follows!=(early and path=="ronin"): wrong.append("%s, %s, %s: he looks %s" % [path,pair[0],"early" if early else "late","after him" if follows else "ahead"])
	progress.set_setting("path","ronin")
	check(wrong.is_empty(),"Whoever slips behind him too early has the blow before him again, whoever waits does not (and on the Traveller's path nobody follows)%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))

# --- No combo for ever ----------------------------------------------------------------------------
## Somebody with endless Spirit who knows the longest chain there is and begins it again and again.
func no_endless_combo() -> void:
	var tale: Array[String]=[]
	var wrong: Array[String]=[]
	for id: String in ["kagemaru","tetsu_oni","kurogane"]:
		var b=await face(id)
		b.peaceful=false
		b.health.configure(900)
		b.phase_pending=b.phase_thresholds.size()
		b.phase=b.phase_pending
		var helpless: float=0.0
		var longest: float=0.0
		var flights: int=0
		var blows: int=0
		var in_air: bool=false
		var was: String=b.state
		var last_flight: int=-1
		chain_from=-1
		for tick in 60*45:
			p.health.immune_left=100.0
			p.ki=p.max_ki
			_chain_step(b,tick)
			await physics_frame
			if b.state=="staggered":
				if not frozen(b): helpless+=1.0/60.0
				longest=maxf(longest,helpless)
			else: helpless=0.0
			if b.state=="attack" and was!="attack": blows+=1
			was=b.state
			if b.tumble.tumbling() and not in_air:
				flights+=1
				# Between two flights he has struck at least once.
				if last_flight>=0 and blows==last_flight: wrong.append("%s is launched twice without a blow of his own in between" % id)
				last_flight=blows
			in_air=b.tumble.tumbling()
		release_all()
		tale.append("%s: launched %d times in 45 s, %d blows of his own, helpless for %.1f s at most" % [b.profile.display_name,flights,blows,longest])
		if flights==0 or longest>9.0 or blows<flights: wrong.append(tale[-1])
	check(wrong.is_empty(),"No guardian is caught for ever, even with endless Spirit (%s)%s" % ["; ".join(tale),"" if wrong.is_empty() else ": "+"; ".join(wrong)])

## The longest chain: launcher, three cuts, Whirlwind, three cuts, slam ([from, how long, button, direction], frames).
const CHAIN: Array=[[0,20,"attack","ui_up"],[24,3,"attack"],[36,3,"attack"],[48,3,"attack"],[60,3,"whirlwind"],[72,3,"attack"],[84,3,"attack"],[96,3,"attack"],[108,6,"attack","ui_down"]]
const CHAIN_LASTS: int=130
var chain_from: int=-1

## Close to him three cuts, again and again; as soon as he reels, the chain.
func _chain_step(b: Node,tick: int) -> void:
	var dx: float=b.position.x-p.position.x
	var near: bool=absf(dx)<b.profile.body_size.x*.5+40.0 and signf(dx)==p.facing
	for action: String in ["attack","ui_up","ui_down","whirlwind","move_left","move_right"]: Input.action_release(action)
	if chain_from>=0 and tick-chain_from>CHAIN_LASTS: chain_from=-1
	if chain_from<0 and near and p.is_on_floor() and b.can_be_launched(): chain_from=tick
	if chain_from>=0:
		for entry: Array in CHAIN:
			if tick-chain_from<entry[0] or tick-chain_from>=entry[0]+entry[1]: continue
			if entry.size()>3: press(entry[3])
			press(entry[2])
		return
	if not near: press("move_right" if dx>0.0 else "move_left")
	elif tick%6<3: press("attack")
