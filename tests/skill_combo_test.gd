extends "res://tests/combat_case.gd"
## The Spirit bar and the three skills (combat upgrade, stage 4): what fills the bar and what empties it; the
## Wind Blade, the Dash Slash and the Whirlwind, on the ground and in the air; the one more air combo they give;
## and the whole way from an empty bar, from the ground to the air and back down with a skill in its middle: with
## real keys and with the buttons of a controller, on every foe, in corners, without a lost press, and never in
## the air for ever.
## (Parts of it can run on their own: BOT_ONLY=bar,wind,dash,whirl,spare,chain_whirlwind,chain_skill,
## chain_dash_slash,foes,devices,rough,tight,ever.)
## The button of each skill, its state, its price and what it takes from a foe (1.0 is a plain cut).
const SKILLS: Dictionary={"skill":"WindBlade","dash_slash":"DashSlash","whirlwind":"Whirlwind"}
const PRICES: Dictionary={"skill":25.0,"dash_slash":30.0,"whirlwind":50.0}
const WORTH: Dictionary={"skill":1.5,"dash_slash":2.0,"whirlwind":3.0}
## What they are called in Player.ki_costs().
const NAMES: Dictionary={"skill":"spirit_slash","dash_slash":"dash_slash","whirlwind":"whirlwind"}
## Every foe but the ghost.
const ALL: Array[String]=["bandit","villager","archer","wolf","elite","komainu","monk","oni_guard"]
## How often the empty bar has flashed.
var short: int=0

func checks() -> void:
	label="SKILL COMBO"
	know_all()
	count_lost_presses()
	p.ki_short.connect(func() -> void: short+=1)
	if wanted("bar"):
		await it_fills()
		await the_prices()
		await too_little()
		await not_yet_paid()
	if wanted("wind"):
		await straight_ahead()
		await walls_and_guards()
		await the_wind_in_the_air()
	if wanted("dash"):
		await through_everybody()
		await rows_of_them()
		await nothing_strikes_him()
		await nobody_there()
		await through_the_air()
	if wanted("whirl"):
		await six_turns()
		await drawn_in()
		await nobody_falls()
		await walking_and_struck()
	if wanted("spare"):
		await one_more_air_combo()
		await only_in_the_air()
	for action: String in SKILLS:
		if wanted("chain_"+action): await every_rhythm(action)
	if wanted("foes"): await every_foe()
	if wanted("devices"): await both_devices()
	if wanted("rough"): await broken_off()
	if wanted("tight"): await tight_places()
	if wanted("ever"): await never_for_ever()

## Plays a skill in a full or a given bar and gives back his moves.
func use(action: String,limit: int=90,ki: float=100.0) -> Array:
	p.ki=ki
	return only_moves(await keys([[0,action]],limit))

## Ties on these omamori and no others.
func wear(ids: Array) -> void:
	progress.flags.assign(ids)
	progress.worn.clear()
	progress._worn_changed()
	for id in ids: progress.tie(id,99)

# --- The bar --------------------------------------------------------------------------------------
func it_fills() -> void:
	await stand(300)
	p.ki=0.0
	var foe=await target("bandit",346)
	var after: Array[float]=[]
	await keys([[0,"attack"],[12,"attack"],[24,"attack"],[36,"attack","ui_up",20],[60,"attack"],[72,"attack"],[84,"attack"]],100,func(_tick: int) -> void:
		if after.is_empty() or after[-1]!=p.ki: after.append(p.ki))
	check(after==[0.0,8.0,16.0,24.0,32.0,40.0,48.0,56.0] and p.max_ki==100.0,"Every cut that lands gives 8: three cuts, the launcher and three in the air fill an empty bar to %.0f of %.0f" % [p.ki,p.max_ki])
	await clear_enemies()
	# The bar has an end, and a cut into the air gives nothing.
	await stand(300)
	foe=await target("bandit",346)
	p.ki=97.0
	await keys([[0,"attack"]],30)
	var full: float=p.ki
	await clear_enemies()
	await stand(300)
	p.ki=40.0
	await keys([[0,"attack"]],30)
	check(full==100.0 and p.ki==40.0,"It holds 100, and a cut that meets nobody gives nothing")

func the_prices() -> void:
	# With exactly as much as it costs, on the ground and in the air; and not a drop comes back, however many
	# are struck.
	for action: String in SKILLS:
		var left: Array[String]=[]
		for airborne: bool in [false,true]:
			var foe
			if airborne: foe=await in_the_air("bandit")
			else:
				await stand(300)
				foe=await target("bandit",346)
				await target("villager",352)
				await target("wolf",342)
			var moves: Array=await use(action,90,PRICES[action])
			if moves!=[SKILLS[action]] or p.ki!=0.0 or not is_equal_approx(taken(foe),WORTH[action]): left.append("%s, %.0f Spirit left, %.1f points" % [", ".join(moves),p.ki,taken(foe)])
			await clear_enemies()
		check(left.is_empty(),"%s: costs %.0f and gives nothing back, %.0f per cent, on the ground and in the air%s" % [SKILLS[action],PRICES[action],WORTH[action]*100,"" if left.is_empty() else ": "+"; ".join(left)])

func too_little() -> void:
	# The bar flashes, nothing is spent, and he is free at once.
	for action: String in SKILLS:
		await stand(300)
		var before: int=short
		p.ki=PRICES[action]-1.0
		var moves: Array=only_moves(await keys([[0,action],[4,"attack"]],40))
		check(moves==["Cut1"] and short==before+1 and p.ki==PRICES[action]-1.0,"%s with %.0f: the bar flashes, and he can cut at once" % [SKILLS[action],p.ki])
	# What he has not learned yet does nothing at all.
	progress.skills.clear()
	var before: int=short
	var wrong: Array[String]=[]
	for action: String in SKILLS:
		await stand(300)
		var moves: Array=await use(action,20)
		if not moves.is_empty() or p.ki!=100.0: wrong.append(action)
	know_all()
	check(wrong.is_empty() and short==before,"Before a stone has taught him a skill its button does nothing")

func not_yet_paid() -> void:
	# A blow that reaches him before the skill strikes costs him no Spirit.
	for action: String in SKILLS:
		await stand(300)
		p.ki=100.0
		await tap(action,1)
		await until(func() -> bool: return p.fsm.state_name==SKILLS[action],6)
		p.health.immune_left=0
		p.hurtbox.receive_hit(1,Vector2.LEFT,null,false)
		await frames(3)
		check(p.fsm.state_name=="Hurt" and p.ki==100.0,"Struck while he draws back for the %s, he keeps his Spirit" % SKILLS[action])
		await frames(50)
		p.health.restore()

# --- Wind Blade -----------------------------------------------------------------------------------
func waves() -> Array: return get_nodes_in_group("player_projectiles")

func straight_ahead() -> void:
	await stand(300)
	var foes: Array=[]
	for where: float in [356.0,450.0,540.0,640.0,800.0]: foes.append(await target("bandit",where))
	p.ki=100.0
	await tap("skill",1)
	await until(func() -> bool: return not waves().is_empty(),12)
	var high: Array[float]=[]
	var far: float=0.0
	for tick in 60:
		if waves().is_empty(): break
		if not high.has(waves()[0].position.y): high.append(waves()[0].position.y)
		far=maxf(far,waves()[0].position.x-p.position.x)
		await physics_frame
	check(high.size()==1 and absf(far-446.0)<16.0,"The wave flies level, %.0f px far" % far)
	var worth: Array=foes.map(func(foe) -> float: return taken(foe))
	check(worth==[1.5,1.5,1.5,1.5,0.0],"It passes everybody in its way and strikes each once: %s" % str(worth))
	await clear_enemies()
	await frames(20)

func walls_and_guards() -> void:
	await stand(300)
	var stone=game.room._wall(Rect2(420,400,24,240))
	await frames(2)
	var behind=await target("bandit",480)
	await use("skill",40)
	check(taken(behind)==0.0 and waves().is_empty(),"A wall breaks it")
	stone.queue_free()
	await clear_enemies()
	# A raised guard holds it off, from behind it is open.
	var worth: Array[float]=[]
	for side: int in [-1,1]:
		await stand(300)
		var monk=await target("monk",420)
		monk.change("rest")
		monk.facing=side
		monk.set_physics_process(false)
		await use("skill",40)
		worth.append(taken(monk))
		await clear_enemies()
	check(worth==[0.0,1.5],"A raised guard holds it off, in the back it strikes: %s" % str(worth))

func the_wind_in_the_air() -> void:
	# It leaves at his height, and while it flies he hangs there. Whoever it strikes hangs there, too.
	var foe=await in_the_air("bandit",150.0,90.0)
	var below=await target("bandit",390)
	p.ki=100.0
	await tap("skill",1)
	await until(func() -> bool: return taken(foe)>0.0,24)
	var from:=Vector2(p.position.y,foe.position.y)
	var still: Array[int]=[0,0]
	for tick in 40:
		await physics_frame
		if frozen(): continue
		if absf(p.position.y-from.x)<1.5: still[0]+=1
		if absf(foe.position.y-from.y)<1.5: still[1]+=1
	check(taken(foe)==1.5 and taken(below)==0.0,"In the air it strikes whoever is up there, not who stands below")
	check(still[0]>=8 and still[1]>=12 and still[0]<=20 and still[1]<=20,"Both hang there for a moment (%.2f s and %.2f s)" % [still[0]/60.0,still[1]/60.0])
	await clear_enemies()

# --- Dash Slash -----------------------------------------------------------------------------------
func through_everybody() -> void:
	# From anywhere in reach, through every foe: he stops behind it, faces it, and the cut comes a moment later.
	var wrong: Array[String]=[]
	var waits: Array[int]=[]
	for kind in ALL:
		for start: float in [30.0,80.0,150.0,225.0]:
			for way: int in [1,-1]:
				await stand(520)
				p.ki=100.0
				p.facing=way
				var foe=await target(kind,520.0+way*start)
				foe.facing=-way
				var stopped: Array[int]=[-1,-1]
				var at: Array[Vector2]=[Vector2.ZERO,Vector2.ZERO]
				var moves: Array=only_moves(await keys([[0,"dash_slash"]],70,func(tick: int) -> void:
					if stopped[0]<0 and p.fsm.state_name=="DashSlash" and p.fsm.current.phase=="wait":
						stopped[0]=tick
						at[0]=p.position
						at[1]=Vector2(foe.position.x,p.facing)
					if stopped[1]<0 and taken(foe)>0.0: stopped[1]=tick))
				var past: float=(at[0].x-at[1].x)*way
				waits.append(stopped[1]-stopped[0])
				if moves!=["DashSlash"] or not is_equal_approx(taken(foe),2.0) or past<30.0 or past>70.0 or int(at[1].y)!=-way: wrong.append("%s from %.0f px%s: %s, %.1f points, %.0f px past it" % [kind,start,"" if way>0 else " to the left",", ".join(moves),taken(foe),past])
				await clear_enemies()
	check(wrong.is_empty(),"Through every foe from every distance: he stops behind it, looks at it, and takes 200 per cent%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	check(waits.min()>=9 and waits.max()<=14,"The cut opens %.2f seconds after he has stopped" % (waits.max()/60.0))
	# A raised guard is no help: he is behind it before the cut counts.
	await stand(300)
	var monk=await target("monk",380)
	monk.change("rest")
	monk.facing=-1
	await use("dash_slash",70)
	check(is_equal_approx(taken(monk),2.0),"No guard helps against it")
	await clear_enemies()

func rows_of_them() -> void:
	# Whoever stands where he would stop is passed as well; who stands further on is not.
	await stand(300)
	var row: Array=[]
	for where: float in [360.0,384.0,410.0,560.0]: row.append(await target("bandit",where))
	p.ki=100.0
	await keys([[0,"dash_slash"]],70)
	var worth: Array=row.map(func(foe) -> float: return taken(foe))
	check(worth==[2.0,2.0,2.0,0.0] and p.position.x>436.0 and p.position.x<520.0,"Three who stand close together are passed in one dash, a fourth further on is not: %s" % str(worth))
	await clear_enemies()

func nothing_strikes_him() -> void:
	# While he dashes nothing can strike him; before and after it, everything can.
	var seals: Dictionary={}
	for phase: String in ["draw","dash","wait","rest"]:
		await stand(300)
		p.health.restore()
		p.ki=100.0
		await target("bandit",440)
		await tap("dash_slash",1)
		await until(func() -> bool: return p.fsm.state_name=="DashSlash" and p.fsm.current.phase==phase,60)
		await frames(5 if phase=="wait" else 1)
		p.health.immune_left=0
		var before: int=p.health.current
		p.hurtbox.receive_hit(1,Vector2.LEFT,null,false)
		await frames(1)
		seals[phase]=before-p.health.current
		release_all()
		await frames(50)
		await clear_enemies()
	p.health.restore()
	check(seals=={"draw":1,"dash":0,"wait":1,"rest":1},"Nothing strikes him in the dash itself, everything before and after it: %s" % str(seals))

func nobody_there() -> void:
	await stand(300)
	await use("dash_slash",60)
	check(absf(p.position.x-410.0)<8.0 and p.facing==1,"With nobody before him he goes %.0f px and looks on" % (p.position.x-300.0))
	# A wall right behind the foe: he stops at it, and the cut lands all the same.
	var wrong: Array[String]=[]
	for room_left: float in [8.0,24.0,60.0]:
		await stand(300)
		var foe=await target("bandit",370)
		var stone=game.room._wall(Rect2(370.0+12.0+room_left,300,40,340))
		await frames(2)
		await use("dash_slash",70)
		if not is_equal_approx(taken(foe),2.0) or stuck(p) or stuck(foe) or p.position.x>382.0+room_left or p.fsm.state_name!="Idle": wrong.append("%.0f px behind it: %.1f points, he at %.0f" % [room_left,taken(foe),p.position.x])
		stone.queue_free()
		await clear_enemies()
	check(wrong.is_empty(),"A wall behind the foe stops him, and the cut lands all the same%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	# The floor of the dojo ends at 1040. From the ground he never goes over the edge.
	wrong.clear()
	for start: float in [900.0,960.0,1000.0,1026.0]:
		for with_foe: bool in [false,true]:
			await stand(start)
			var foe=await target("bandit",minf(start+40.0,1032.0)) if with_foe else null
			await use("dash_slash",70)
			if not p.is_on_floor() or p.position.x>1040.0 or (with_foe and not is_equal_approx(taken(foe),2.0)): wrong.append("from %.0f%s: he is at %s" % [start," with a foe" if with_foe else "",str(p.position.round())])
			await clear_enemies()
	check(wrong.is_empty(),"At the edge of a drop he stops in time%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))

func through_the_air() -> void:
	# A foe that is up there with him, higher or lower: he goes for its middle, and it waits there for the cut.
	var wrong: Array[String]=[]
	for kind in LIGHT:
		for higher: float in [-24.0,0.0,24.0]:
			var foe=await in_the_air(kind,170.0,90.0)
			foe.position.y-=higher
			var ends: Array=[Vector2.ZERO,Vector2.ZERO]
			p.ki=100.0
			await keys([[0,"dash_slash"]],60,func(_tick: int) -> void:
				if p.fsm.state_name=="DashSlash" and p.fsm.current.phase=="wait": ends.assign([p.position,foe.position]))
			if not is_equal_approx(taken(foe),2.0) or ends[0].x<ends[1].x+20.0 or absf(ends[0].y-ends[1].y)>30.0 or ends[1].y>FLOOR-60.0: wrong.append("%s %.0f px higher: %.1f points, he %s, the foe %s" % [kind,higher,taken(foe),str(ends[0].round()),str(ends[1].round())])
			await until(func() -> bool: return p.is_on_floor(),90)
			await clear_enemies()
	check(wrong.is_empty(),"In the air it works the same, whether the foe is higher or lower%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))

# --- Whirlwind ------------------------------------------------------------------------------------
func six_turns() -> void:
	# Everybody around him is struck six times, once in each turn; the last turn throws them away to both sides.
	await stand(420)
	var foes: Array=[await target("bandit",376),await target("wolf",466),await target("oni_guard",480)]
	var steps: Array=[[],[],[]]
	p.ki=100.0
	await keys([[0,"whirlwind"]],100,func(tick: int) -> void:
		for i in 3:
			if not is_equal_approx(taken(foes[i]),.5*steps[i].size()): steps[i].append(tick))
	check(steps.all(func(list: Array) -> bool: return list.size()==6) and foes.all(func(foe) -> bool: return is_equal_approx(taken(foe),3.0)),"Six turns, and everybody around him is struck once in each: %s" % str(foes.map(func(foe) -> float: return taken(foe))))
	var gaps: Array=range(1,6).map(func(i: int) -> int: return steps[0][i]-steps[0][i-1])
	check(gaps.min()>=6 and gaps.max()<=16,"They come evenly, every %d to %d frames" % [gaps.min(),gaps.max()])
	check(foes[0].position.x<p.position.x-30.0 and foes[1].position.x>p.position.x+30.0,"The last one throws them off to both sides")
	await clear_enemies()
	# (The numbers of the hit: 50 per cent each, and the last turn holds the two for 0.1 seconds.)
	var cut=p.fsm.get_state("Whirlwind").cut
	check(cut.blows==6 and cut.damage==.5 and cut.freeze_time==.05 and cut.last_freeze==.1,"Each turn is worth 50 per cent and freezes for 0.05 seconds, the last for 0.1")

func drawn_in() -> void:
	# Light foes near by come to him, from both sides; the armoured one and whoever is far away stay.
	await stand(420)
	var near: Array=[await target("bandit",290),await target("wolf",552)]
	var heavy=await target("oni_guard",560)
	var far=await target("bandit",640)
	p.ki=100.0
	await tap("whirlwind",1)
	await until(func() -> bool: return p.fsm.state_name=="Whirlwind" and p.fsm.current.turns==6,90)
	var gaps: Array=near.map(func(foe) -> float: return absf(foe.position.x-p.position.x))
	check(gaps.max()<80.0 and gaps.min()>20.0,"Two who stood 130 px away are drawn in to %.0f and %.0f px, and not into him" % gaps)
	check(absf(heavy.position.x-560.0)<14.0 and absf(far.position.x-640.0)<1.0 and near.all(func(foe) -> bool: return taken(foe)>=1.0),"The armoured oni and whoever is far away stay where they are")
	await frames(40)
	await clear_enemies()
	# Nobody is drawn over an edge: he whirls in the air beyond the end of the floor.
	await stand(1000)
	var foe=await target("bandit",1012)
	p.position=Vector2(1110,FLOOR-40)
	p.velocity=Vector2.ZERO
	p.ki=100.0
	await frames(1)
	await tap("whirlwind",1)
	await frames(44)
	check(foe.is_on_floor() and foe.position.x<1040.0 and p.fsm.state_name=="Whirlwind","Nobody is drawn over the edge of the floor")
	await enter("dojo",Vector2(300,639))

func nobody_falls() -> void:
	# In the air he stays up, and everybody else who is up there.
	for kind: String in ["bandit","elite"]:
		var foe=await in_the_air(kind,150.0,60.0)
		var other=await target("wolf",250)
		other.position=Vector2(240,FLOOR-130)
		other.velocity=Vector2.ZERO
		other.change("hurt")
		await frames(1)
		p.ki=100.0
		await tap("whirlwind",1)
		await until(func() -> bool: return p.fsm.state_name=="Whirlwind" and p.fsm.current.turns==1,12)
		var from: float=p.position.y
		var low: float=0.0
		var lowest: float=INF
		while p.fsm.state_name=="Whirlwind" and p.fsm.current.part()=="active":
			low=maxf(low,absf(p.position.y-from))
			lowest=minf(lowest,minf(FLOOR-foe.position.y,FLOOR-other.position.y))
			await physics_frame
		check(low<1.5 and lowest>110.0 and is_equal_approx(taken(foe),3.0) and taken(other)>=2.5,"In the air nobody falls while he spins: a %s and a wolf stay at least %.0f px high and take %.1f and %.1f points" % [kind,lowest,taken(foe),taken(other)])
		await clear_enemies()

func walking_and_struck() -> void:
	# He can walk slowly while he spins.
	await stand(300)
	p.ki=100.0
	press("move_right")
	await tap("whirlwind",1)
	await until(func() -> bool: return p.fsm.state_name=="Whirlwind" and p.fsm.current.turns==1,12)
	var from: float=p.position.x
	await until(func() -> bool: return p.fsm.current.part()=="recovery",70)
	release_all()
	var far: float=p.position.x-from
	check(far>30.0 and far<p.move_speed*.72*.6,"He walks slowly while he spins (%.0f px)" % far)
	await frames(30)
	# A blow that reaches him ends it.
	await stand(300)
	p.ki=100.0
	await tap("whirlwind",1)
	await until(func() -> bool: return p.fsm.state_name=="Whirlwind" and p.fsm.current.turns==3,60)
	p.health.immune_left=0
	p.hurtbox.receive_hit(1,Vector2.LEFT,null,false)
	await frames(2)
	check(p.fsm.state_name=="Hurt" and not p.katana.active and left_over().is_empty() and p.ki==50.0,"A blow that reaches him ends it")
	await frames(60)
	p.health.restore()

# --- One more air combo ---------------------------------------------------------------------------
func one_more_air_combo() -> void:
	# In the air a skill is worth one more air combo, once until he lands.
	for action: String in SKILLS:
		var foe=await in_the_air("bandit",170.0)
		p.ki=100.0
		p.max_ki=200.0
		p.add_ki(200.0)
		lost.clear()
		var second: int=70 if action=="whirlwind" else 34
		var list: Array=[[0,"attack"],[12,"attack"],[24,"attack"],[36,action]]
		for i in 3: list.append([36+second+i*12,"attack"])
		list.append([72+second,action])
		list.append([72+second*2,"attack"])
		var moves: Array=only_moves(await keys(list,72+second*2+1,func(_tick: int) -> void:
			# (He would be on the ground long before the second skill.)
			if p.position.y>FLOOR-60.0 and p.velocity.y>0.0: p.velocity.y=0.0))
		await frames(1)
		check(moves==AIR+[SKILLS[action]]+AIR+[SKILLS[action]] and p.air_cuts_left()==0,"%s in the air gives one more air combo, a second one none: %s" % [SKILLS[action],", ".join(moves)])
		p.max_ki=progress.max_ki()
		await until(func() -> bool: return p.is_on_floor() and p.fsm.state_name=="Idle",120)
		check(p.air_cuts_left()==3 and not p.spare_combo,"...and the ground gives back just the three")
		await clear_enemies()

func only_in_the_air() -> void:
	# Used on the ground, a skill gives nothing for the next leap.
	for action: String in SKILLS:
		await stand(300)
		await use(action,100)
		await tap("jump",16)
		await frames(2)
		if p.is_on_floor() or p.air_cuts_left()!=3:
			check(false,"%s on the ground gave %d cuts for the air" % [action,p.air_cuts_left()])
		await until(func() -> bool: return p.is_on_floor(),90)
	check(p.air_cuts_left()==3,"On the ground a skill gives no cuts for the next leap")
	# Used early, it comes on top of the cuts he still has.
	await in_the_air("bandit",170.0)
	p.ki=100.0
	var list: Array=[[0,"attack"],[12,"skill"]]
	for i in 6: list.append([40+i*12,"attack"])
	var moves: Array=only_moves(await keys(list,130))
	check(moves==["AirCut1","WindBlade","AirCut2","AirCut3","AirCut1","AirCut2","AirCut3"],"After one cut and a skill he has five cuts left, in their order: %s" % ", ".join(moves))
	await clear_enemies()

# --- From the ground to the air and back down -----------------------------------------------------
## The keys of the whole chain with a skill in it, a press every `pause` frames and `wait` more after the skill.
func chain(pause: int,action: String,wait: int=0) -> Array:
	var list: Array=[[0,"attack"],[pause,"attack"],[pause*2,"attack"],[pause*3,"attack","ui_up",pause*2-1],
		[pause*5,"attack"],[pause*6,"attack"],[pause*7,"attack"],[pause*8,action]]
	for i in 3: list.append([pause*(9+i)+wait,"attack"])
	list.append([pause*12+wait,"attack","ui_down"])
	return list

func whole(action: String) -> Array: return GROUND+["RisingCut"]+AIR+[SKILLS[action]]+AIR+["FallingCut"]
## What all of it takes from a foe: 350 per cent on the ground, the launcher, two air combos, the slam, the skill.
func all_of_it(action: String) -> float: return 3.5+1.2+2.8*2.0+2.0+WORTH[action]

func every_rhythm(action: String) -> void:
	# As long as the presses come before he has fallen, whatever the rhythm.
	var waits: Array={"whirlwind":[0,24,48],"dash_slash":[0,20],"skill":[0,8]}[action]
	var wrong: Array[String]=[]
	var runs: int=0
	lost.clear()
	for pause in range(8,19):
		for wait: int in waits:
			await stand(300)
			p.ki=0.0
			var foe=await target("bandit",346)
			var seen: Array=only_moves(await keys(chain(pause,action,wait),pause*12+wait+6,Callable(),260))
			runs+=1
			if seen!=whole(action) or not is_equal_approx(taken(foe),all_of_it(action)): wrong.append("every %d frames, %d more: %s, %.1f points" % [pause,wait,", ".join(seen),taken(foe)])
			await clear_enemies()
	check(wrong.is_empty() and lost.is_empty(),"From an empty bar: three cuts, launcher, three cuts in the air, %s, three more, slam: %.0f per cent, whatever the rhythm (%d tried, a press every 8 to 18 frames)%s%s" % [SKILLS[action],all_of_it(action)*100.0,runs,"" if wrong.is_empty() else ": "+"; ".join(wrong),"" if lost.is_empty() else "; lost: "+", ".join(lost)])

func every_foe() -> void:
	for action: String in SKILLS:
		var wrong: Array[String]=[]
		lost.clear()
		for kind in LIGHT:
			for start: float in [44.0,80.0]:
				await stand(300)
				p.ki=0.0
				var foe=await target(kind,300.0+start)
				var seen: Array=only_moves(await keys(chain(12,action),150,Callable(),260))
				if seen!=whole(action) or not is_equal_approx(taken(foe),all_of_it(action)) or stuck(foe) or stuck(p): wrong.append("%s from %.0f px: %s, %.1f points" % [kind,start,", ".join(seen),taken(foe)])
				await clear_enemies()
		check(wrong.is_empty() and lost.is_empty(),"The chain with the %s lands on every foe that can be lifted%s" % [SKILLS[action],"" if wrong.is_empty() else ": "+"; ".join(wrong)])

## With real keys and with the buttons of a controller, as the system reports them.
func both_devices() -> void:
	var names: Dictionary={"skill":["U","L1"],"dash_slash":["I","L2"],"whirlwind":["O","R2"]}
	for action: String in SKILLS:
		for pad: bool in [false,true]:
			lost.clear()
			# (Away from the door: in front of it, up leads out.)
			await stand(560)
			p.ki=0.0
			var foe=await target("bandit",606)
			var cut: int=JOY_BUTTON_X if pad else KEY_J
			var up: int=JOY_BUTTON_DPAD_UP if pad else KEY_W
			var down: int=JOY_BUTTON_DPAD_DOWN if pad else KEY_S
			var go: Callable=func(pressed: bool) -> void:
				if not pad: device({"skill":KEY_U,"dash_slash":KEY_I,"whirlwind":KEY_O}[action],pressed,false)
				elif action=="skill": device(JOY_BUTTON_LEFT_SHOULDER,pressed,true)
				else: trigger(JOY_AXIS_TRIGGER_LEFT if action=="dash_slash" else JOY_AXIS_TRIGGER_RIGHT,pressed)
			var seen: Array[String]=["Idle"]
			for tick in 270:
				for at: Array in [[0,3],[12,3],[24,3],[36,20],[60,3],[72,3],[84,3],[108,3],[120,3],[132,3],[144,3]]:
					if tick==at[0]: device(cut,true,pad)
					if tick==at[0]+at[1]: device(cut,false,pad)
				if tick in [96,99]: go.call(tick==96)
				if tick in [35,57]: device(up,tick==35,pad)
				if tick in [143,148]: device(down,tick==143,pad)
				await physics_frame
				if p.fsm.state_name!=seen[-1]: seen.append(p.fsm.state_name)
			var moves: Array=only_moves(seen)
			check(moves==whole(action) and lost.is_empty() and is_equal_approx(taken(foe),all_of_it(action)),"%s: %s, %.1f points, no press lost" % [("□ □ □, ↑ + □ held, □ □ □, %s, □ □ □, ↓ + □ on the controller" if pad else "J J J, W + J held, J J J, %s, J J J, S + J on the keyboard") % names[action][int(pad)],", ".join(moves),taken(foe)])
			await clear_enemies()

# --- Rough handling -------------------------------------------------------------------------------
func broken_off() -> void:
	# Struck, in a conversation, in another room or dead in the middle of a skill in the air: nothing of it is left.
	# (Every part of every skill on the ground: ground_combo_test.)
	progress.settings.shake=false
	var ways: Dictionary={
		"struck":func() -> void:
			p.health.immune_left=0
			p.invulnerable_left=0
			p.health.damage(1,Vector2.LEFT),
		"in a conversation":func() -> void: p.cancel_actions(),
		"in another room":func() -> void: await game.load_room("dojo",Vector2(300,639)),
		"dead":func() -> void:
			p.health.immune_left=0
			p.health.damage(99,Vector2.LEFT)}
	var moments: Dictionary={
		"the dash":["dash_slash",func() -> bool: return p.fsm.state_name=="DashSlash" and p.fsm.current.phase=="dash"],
		"the wait behind the foe":["dash_slash",func() -> bool: return p.fsm.state_name=="DashSlash" and p.fsm.current.phase=="wait"],
		"the spin":["whirlwind",func() -> bool: return p.fsm.state_name=="Whirlwind" and p.fsm.current.turns==3],
		"the hold of the wind":["skill",func() -> bool: return p.fsm.state_name=="WindBlade" and p.hang_left>0.0]}
	for way: String in ways:
		var wrong: Array[String]=[]
		for moment: String in moments:
			var foe=await in_the_air("bandit",150.0,70.0)
			p.ki=100.0
			await tap(moments[moment][0],1)
			if not await until(moments[moment][1],60): wrong.append("%s was not reached" % moment)
			await ways[way].call()
			release_all()
			await physics_frame
			var rest: Array[String]=left_over()
			if p.hang_left>0.0: rest.append("he still hangs there")
			if p.fsm.state_name in SKILLS.values(): rest.append("he is still in it")
			if absf(p.velocity.x)>p.move_speed*1.5: rest.append("he still flies along (%.0f px/s)" % p.velocity.x)
			if way=="dead":
				await until(func() -> bool: return game.ui.mode=="death",400)
				game._on_command("retry")
				await until(func() -> bool: return not game.busy and game.ui.mode=="none",300)
			p=game.player
			p.health.immune_left=1000
			if not await until(func() -> bool: return p.is_on_floor() and p.fsm.state_name=="Idle",150): rest.append("he does not come down")
			if p.air_cuts_left()!=3 or p.spare_combo or p.locked: rest.append("no new air combo")
			if not is_equal_approx(Engine.time_scale,1.0) or frozen(): rest.append("time runs at %.2f%s" % [Engine.time_scale,", he stands still" if frozen() else ""])
			if not rest.is_empty(): wrong.append("%s: %s" % [moment,", ".join(rest)])
			# The foe is free again and comes down as well.
			if is_instance_valid(foe) and way in ["struck","in a conversation"] and not await until(func() -> bool: return foe.is_on_floor(),90): wrong.append("%s: the foe stays up there" % moment)
			if is_instance_valid(foe): foe.queue_free()
			await frames(2)
			if way=="dead": await enter("dojo",Vector2(300,639))
		check(wrong.is_empty(),"%s in the dash, behind the foe, in the spin or in the hold: nothing is left behind%s" % [way.capitalize(),"" if wrong.is_empty() else ": "+"; ".join(wrong)])

func tight_places() -> void:
	# In a corner and under a low ceiling nobody gets stuck.
	for action: String in SKILLS:
		var wrong: Array[String]=[]
		for place: String in ["a wall behind the foe","a wall behind him","a low ceiling","both"]:
			var stones: Array=[]
			if place in ["a wall behind the foe","both"]: stones.append(game.room._wall(Rect2(366,300,40,340)))
			if place=="a wall behind him": stones.append(game.room._wall(Rect2(246,300,40,340)))
			if place in ["a low ceiling","both"]: stones.append(game.room._wall(Rect2(200,480,300,30)))
			await frames(2)
			for kind: String in ["bandit","elite","wolf"]:
				await stand(300)
				p.ki=40.0
				var foe=await target(kind,344)
				await keys(chain(11,action),140,Callable(),260)
				await until(func() -> bool: return p.is_on_floor() and foe.is_on_floor(),60)
				if stuck(p) or stuck(foe) or p.fsm.state_name!="Idle" or absf(p.position.y-FLOOR)>1.5 or absf(foe.position.y-FLOOR)>1.5: wrong.append("%s, %s: he %s in %s, the foe %s" % [place,kind,str(p.position.round()),p.fsm.state_name,str(foe.position.round())])
				# He can still walk away.
				var from: float=p.position.x
				press("move_right" if place=="a wall behind him" else "move_left")
				await frames(16)
				if absf(p.position.x-from)<20.0: wrong.append("%s, %s: he cannot walk away" % [place,kind])
				release_all()
				await clear_enemies()
			for stone in stones: stone.queue_free()
			await frames(2)
		check(wrong.is_empty(),"The chain with the %s in corners and under a ceiling: nobody gets stuck%s" % [SKILLS[action],"" if wrong.is_empty() else ": "+"; ".join(wrong)])
	# Over the edge of the floor: he comes back, or stands on it.
	await stand(1000)
	p.ki=100.0
	await target("bandit",1030)
	await keys(chain(11,"dash_slash"),230)
	check(await until(func() -> bool: return p.is_on_floor() and p.fsm.state_name=="Idle",260) and not stuck(p),"At the edge of the floor the chain ends well, too")
	await enter("dojo",Vector2(300,639))

func never_for_ever() -> void:
	# A bot that wants nothing but to stay in the air, over a foe that never dies, with the longest bar and the
	# omamori that help most: every cut, every skill, the second jump, the Rising Cut, the dash, the umbrella.
	# And then twelve that press everything at random.
	var longest: Array[float]=[0.0]
	var clock: Array[float]=[0.0]
	var watch:=func() -> void:
		clock[0]=0.0 if p.is_on_floor() else clock[0]+1.0/60.0
		longest[0]=maxf(longest[0],clock[0])
	physics_frame.connect(watch)
	wear(["charm_fox","charm_well"])
	for first: String in SKILLS:
		await stand(300)
		p.max_ki=150.0
		p.add_ki(150.0)
		var foe=await immortal("bandit",346)
		await keys([[0,"attack","ui_up",22]],24)
		for tick in 900:
			if is_instance_valid(foe) and foe.position.y>p.position.y+20.0: foe.position=Vector2(p.position.x+p.facing*40.0,p.position.y)
			if p.is_on_floor(): break
			var beat: int=tick%8
			if beat==0:
				var skill: String=first if p.ki>=p.ki_costs()[NAMES[first]] else "skill"
				if not p.next_air_cut().is_empty(): press("attack")
				elif p.hang_left>0.0: pass
				elif p.ki>=p.ki_costs().spirit_slash: press(skill)
				elif p.air_rises>0 and p.velocity.y>-40.0:
					press("ui_up")
					press("attack")
				elif p.air_jumps>0 and p.velocity.y>-40.0: press("jump")
				elif p.air_dashes>0: press("dash")
				else: press("jump")
			if beat==4:
				for action: String in ["attack","ui_up","dash","skill","dash_slash","whirlwind"]: release(action)
				if p.fsm.state_name!="Glide": release("jump")
			await physics_frame
		release_all()
		await until(func() -> bool: return p.is_on_floor(),400)
		await clear_enemies()
	wear([])
	p.max_ki=progress.max_ki()
	var clever: float=longest[0]
	check(clever>2.0 and clever<14.0,"Whoever does everything to stay up is down again after %.1f seconds" % clever)
	longest[0]=0.0
	var chance:=RandomNumberGenerator.new()
	var bad: Array[String]=[]
	for number in 12:
		chance.seed=300+number
		await stand(430)
		for where: float in [380.0,500.0,560.0]: await immortal(["bandit","elite","wolf"][int(where/60.0)%3],where)
		for tick in 300:
			if tick%60==0: p.add_ki(100.0)
			if tick%3==0:
				var action: String=["attack","attack","attack","jump","ui_up","ui_down","dash","move_left","move_right","heavy","skill","dash_slash","whirlwind","parry"][chance.randi()%14]
				if chance.randf()<.55: press(action)
				else: release(action)
			p.health.immune_left=1000
			await physics_frame
		release_all()
		if not await until(func() -> bool: return p.is_on_floor() and p.fsm.state_name in ["Idle","Run"],500): bad.append("%d: %s" % [number,p.fsm.state_name])
		if stuck(p): bad.append("%d: stuck" % number)
		await clear_enemies()
	physics_frame.disconnect(watch)
	check(bad.is_empty() and longest[0]<14.0,"Twelve times everything pressed at random: he always stands again, at the latest after %.1f seconds%s" % [longest[0],"" if bad.is_empty() else ": "+"; ".join(bad)])
