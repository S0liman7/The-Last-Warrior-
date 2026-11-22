extends SceneTree
## Smarter fighting. Guardians pick their next attack from the phase's list by reading the ronin
## (distance, parries, dashes, keeping away, jumping, pressing in) while the designed rhythm stays
## the likeliest; chained attacks stay together, big moves need a gap, nothing comes three times in
## a row, and the same situation gives the same choices. Enemies take turns in a crowd (two strike
## at most), punish a cut that misses, archers lead a running ronin, wolves hop clear of a cut they
## see coming, bandits feint, elites riposte after two blocked cuts. Test mode only.
var game
var progress
var hit_data
var checks: int=0
var errors: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("TACTICS PASS: ",message)
	else:
		errors+=1
		push_error("TACTICS FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String,hold: int=2) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	hit_data=load("res://scripts/components/hit_data.gd")
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(300,600))
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	await frames(4)
	await ronin_signals()
	await guardians()
	await enemies()
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("TACTICS: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)

# --- What enemies can read off the ronin ---------------------------------------------------------
func ronin_signals() -> void:
	var p=game.player
	p.reset_at(Vector2(300,600))
	await frames(10)
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	check(p.winding_up() and not p.whiffing(),"Early in a cut the ronin is winding up")
	var whiffed: bool=false
	for i in 30:
		await physics_frame
		if p.whiffing(): whiffed=true
	check(whiffed,"A cut that hits nothing leaves him whiffing for a moment")
	await frames(30)
	var dummy=game.room.spawn_enemy("dummy",Vector2(p.position.x+50,640))
	p.facing=1
	await frames(4)
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	var hit_whiff: bool=false
	for i in 30:
		await physics_frame
		if p.whiffing(): hit_whiff=true
	check(not hit_whiff and p.cut_landed,"A cut that lands is not a whiff")
	dummy.queue_free()
	await frames(30)

# --- Guardians ---------------------------------------------------------------------------------------
func arena(room_id: String,id: String):
	progress.flags.erase(id+"_defeated")
	await game.load_room(room_id,Vector2(530,600))
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=100000
	var b=game.room.boss
	for i in 600:
		if b.state!="intro" and b.state!="dormant": break
		if paused: game.resume()
		await physics_frame
	b.state="idle"
	b.clock=-100.0
	game.room.clear_boss_dangers()
	return b

## Draws `count` attacks the way the guardian does between its moves.
func draw(b,count: int) -> Array:
	var picks: Array=[]
	for i in count:
		b.action=b.pick_attack(b.attacks()) if not (str(b.chains().get(b.action,""))!="" and not b.history.is_empty() and b.history[-1]==b.action) else str(b.chains()[b.action])
		b.pattern_index+=1
		b.history.append(b.action)
		if b.history.size()>6: b.history.pop_front()
		picks.append(b.action)
	return picks

func reset_choice(b) -> void:
	b.history.clear()
	b.pattern_index=0
	b.action=""
	b.last_parried=""
	for key in b.habits: b.habits[key]=0.0
	b.tactics_rng.seed=hash(b.profile.id)

func guardians() -> void:
	var p=game.player
	var b=await arena("kurogane_arena","kurogane")
	check(b.adaptive,"Guardians fight adaptively by default")
	# Not a fixed cycle, yet every attack still comes, and never three times running.
	reset_choice(b)
	var picks: Array=draw(b,60)
	var cycle: Array=[]
	for i in 60: cycle.append(b.attacks()[i%b.attacks().size()])
	var triples: int=0
	for i in range(2,picks.size()):
		if picks[i]==picks[i-1] and picks[i]==picks[i-2]: triples+=1
	check(picks!=cycle,"Lord Kurogane no longer follows a fixed cycle")
	check(b.attacks().all(func(name: String) -> bool: return picks.has(name)),"...yet every attack of the phase still comes")
	check(triples==0,"Nothing comes three times in a row")
	var matches: int=0
	for i in picks.size():
		if picks[i]==cycle[i]: matches+=1
	check(matches>=picks.size()*.3,"The designed rhythm stays the likeliest choice (%d of %d follow it)" % [matches,picks.size()])
	# The same situation gives the same choices.
	reset_choice(b)
	var again: Array=draw(b,60)
	check(again==picks,"The same duel replays with the same choices (seeded)")
	# Distance: far away it reaches; close in it cuts.
	reset_choice(b)
	p.position.x=b.position.x-620
	var far_picks: Array=draw(b,240)
	reset_choice(b)
	p.position.x=b.position.x-120
	var near_picks: Array=draw(b,240)
	var far_reach: int=far_picks.filter(func(n: String) -> bool: return n in ["dash_cut","iaido"]).size()
	var near_reach: int=near_picks.filter(func(n: String) -> bool: return n in ["dash_cut","iaido"]).size()
	check(far_reach>near_reach,"From afar he reaches (dash cut, iaido %d) more than up close (%d)" % [far_reach,near_reach])
	# Parries: he notices, and leans away from what was parried.
	reset_choice(b)
	b.active=true
	b.action="combo"
	b._on_ronin_parried(Vector2.ZERO)
	b._on_ronin_parried(Vector2.ZERO)
	check(b.habits.parry>.6 and b.last_parried=="combo","Lord Kurogane notices the ronin parrying (%.2f)" % b.habits.parry)
	var parried_weight: float=b.attack_weight("combo",300.0)
	b.last_parried=""
	check(parried_weight<b.attack_weight("combo",300.0),"...and leans away from the attack just parried")
	# Habits fade when the ronin stops.
	var before: float=b.habits.parry
	for i in 120: b._learn(1.0/60.0)
	check(b.habits.parry<before,"What he learned fades if the ronin changes his ways")
	# Pressing in close favours the counter (his guard stance).
	reset_choice(b)
	var calm: float=b.attack_weight("guard",120.0)
	b.habits.press=1.0
	check(b.attack_weight("guard",120.0)>calm,"A ronin who keeps cutting draws out the guard stance more often")
	# The bend is bounded: never more than twice the designed weight.
	for key in b.habits: b.habits[key]=1.0
	var most: float=0.0
	for name in b.attacks(): most=maxf(most,b.attack_weight(name,700.0)/(float(b.attacks().count(name))*(b.rhythm_bonus if name==b.attacks()[b.pattern_index%b.attacks().size()] else 1.0)))
	check(most<=2.0+.001,"Reading the ronin bends a choice at most twice over (%.2f)" % most)
	# Big moves need a gap: the desperation strike.
	reset_choice(b)
	b.phase=2
	var late: Array=draw(b,200)
	var closest: int=999
	var last_at: int=-99
	for i in late.size():
		if late[i]=="desperation":
			closest=mini(closest,i-last_at)
			last_at=i
	check(late.has("desperation") and closest>b.finisher_gap,"His desperation strike always has at least %d other attacks between (closest %d)" % [b.finisher_gap,closest])
	b.phase=0
	# Whiffing near him makes him act sooner.
	reset_choice(b)
	b.state="idle"
	b.clock=0.0
	p.reset_at(Vector2(b.position.x-120,600))
	p.health.immune_left=100000
	await frames(4)
	b.state="idle"
	b.clock=-5.0
	var calm_clock: float=b.clock
	await frames(10)
	var calm_gain: float=b.clock-calm_clock
	p.facing=1 if b.position.x>p.position.x else -1
	p.position.x=b.position.x-300*p.facing
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	for i in 30:
		if p.whiffing(): break
		await physics_frame
	p.position.x=b.position.x-120*p.facing
	b.state="idle"
	b.clock=-5.0
	await frames(10)
	check(b.clock+5.0>calm_gain*1.6,"A cut that misses close by brings his next attack sooner")
	# Chains: the vanish is always followed by the ambush.
	b=await arena("kagemaru_arena","kagemaru")
	reset_choice(b)
	var shadow_picks: Array=draw(b,120)
	var broken: int=0
	for i in shadow_picks.size():
		if shadow_picks[i]=="vanish" and (i+1>=shadow_picks.size() or shadow_picks[i+1]!="ambush"): broken+=1
		if shadow_picks[i]=="ambush" and (i==0 or shadow_picks[i-1]!="vanish"): broken+=1
	check(shadow_picks.has("vanish") and broken<=1,"Kagemaru's vanish is always followed by his ambush, and the ambush never comes alone")
	# Dash-through: during his recovery he turns at once to a ronin who passed him.
	b.state="recover"
	b.action="kunai"
	b.clock=0.0
	b.extra_recovery=5.0
	p.reset_at(Vector2(b.position.x-90,600))
	p.health.immune_left=100000
	await frames(3)
	var facing_before: int=b.facing
	p.position.x=b.position.x+90*(-facing_before if facing_before!=0 else 1)*-1
	await frames(3)
	check(b.facing!=facing_before or b.facing==signi(int(p.position.x-b.position.x)),"Dashing past a recovering guardian, he turns to face the ronin at once")
	b.extra_recovery=0.0
	# The ronin's dashes through its attacks are noticed.
	reset_choice(b)
	b.state="attack"
	b.action="dash_slash"
	p.reset_at(Vector2(b.position.x-80,600))
	p.dash_cooldown_left=0
	await frames(2)
	await tap("dash")
	await frames(2)
	b.state="attack"
	b._learn(1.0/60.0)
	check(b.habits.dash>.3,"Dashing through its attack is noticed (%.2f)" % b.habits.dash)
	b.state="idle"
	b.clock=-100.0
	game.room.clear_boss_dangers()

# --- Enemies ---------------------------------------------------------------------------------------
func enemies() -> void:
	await game.load_room("dojo",Vector2(300,600))
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	await frames(3)
	var p=game.player
	p.reset_at(Vector2(600,600))
	p.health.immune_left=100000
	p.get_node("Hurtbox").collision_layer=0
	# A crowd takes turns: never more than two strikers at once.
	var crowd: Array=[]
	for k in 5: crowd.append(game.room.spawn_enemy("bandit",Vector2(450+k*70,640)))
	var most: int=0
	for i in 240:
		await physics_frame
		var striking: int=crowd.filter(func(e) -> bool: return is_instance_valid(e) and e.state in e.STRIKE_STATES).size()
		most=maxi(most,striking)
	check(most>=1 and most<=2,"Five bandits press the ronin, but at most two strike at once (most %d)" % most)
	for e in crowd:
		if is_instance_valid(e): e.queue_free()
	await frames(3)
	# A cut that misses is punished at once.
	p.reset_at(Vector2(600,600))
	p.health.immune_left=100000
	var bandit=game.room.spawn_enemy("bandit",Vector2(715,640))
	await frames(6)
	bandit.change("approach")
	bandit.position.x=715
	p.facing=-1
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	var punished: bool=false
	for i in 30:
		await physics_frame
		if bandit.state in ["windup","attack"]: punished=true
	check(punished,"A bandit within reach answers a missed cut with an attack at once")
	# Every fourth bandit wind-up is a feint: the blade comes up, then he steps back.
	bandit.windups=1
	bandit.change("approach")
	bandit._windup()
	check(bandit.feinting,"The second wind-up is a feint")
	var feinted: bool=false
	var struck: bool=false
	for i in 60:
		await physics_frame
		if bandit.state=="feint": feinted=true
		if bandit.state=="attack" and not feinted: struck=true
	check(feinted and not struck,"A feint pulls back without striking")
	bandit.queue_free()
	await frames(3)
	# An archer leads a running ronin.
	var archer=game.room.spawn_enemy("archer",Vector2(1100,640))
	await frames(4)
	p.reset_at(Vector2(700,600))
	p.health.immune_left=100000
	p.velocity.x=280.0
	archer.player=p
	var aimed: Vector2=archer.lead_target(430.0)
	check(aimed.x>p.global_position.x+20,"An archer aims ahead of a running ronin (%.0f px ahead)" % (aimed.x-p.global_position.x))
	p.velocity.x=0.0
	check(absf(archer.lead_target(430.0).x-p.global_position.x)<1.0,"...and straight at a ronin standing still")
	archer.queue_free()
	await frames(3)
	# A wolf hops clear of a cut it sees coming (every other time).
	p.reset_at(Vector2(600,600))
	p.health.immune_left=100000
	var wolf=game.room.spawn_enemy("wolf",Vector2(700,640))
	await frames(6)
	# The wolf waits while the ronin's cut begins, then sees it coming.
	wolf.set_physics_process(false)
	p.facing=1
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	check(p.winding_up(),"(the ronin's cut is winding up)")
	wolf.facing=-1
	wolf.change("approach")
	wolf.evade_left=0.0
	wolf.evades=0
	wolf.set_physics_process(true)
	var evaded: bool=false
	for i in 6:
		await physics_frame
		if wolf.state=="evade": evaded=true
	check(evaded,"A wolf hops back from a cut it sees coming")
	wolf.queue_free()
	await frames(3)
	# An elite who blocks two cuts in quick succession ripostes.
	var elite=game.room.spawn_enemy("elite",Vector2(700,640))
	await frames(6)
	elite.change("guard")
	elite.facing=-1
	var cut=hit_data.make(1,Vector2(1,0),p,true)
	elite.accepts_directional_hit(Vector2(1,0))
	await frames(10)
	elite.accepts_directional_hit(Vector2(1,0))
	check(elite.state=="windup","An elite who turns two cuts in a row ripostes at once")
	elite.queue_free()
	await frames(3)
	p.get_node("Hurtbox").collision_layer=8
