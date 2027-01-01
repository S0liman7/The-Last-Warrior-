extends "res://tests/lab_test.gd"
## Who else can stand in the test room: every enemy of the road, every guardian and the five named thieves, still or
## fighting (keys 5, 6 and 7). Nobody dies there, and nothing of one is left when the next one comes.
## How long each of them is watched when he only stands there, and how long he has to begin a fight (frames).
const WATCHED: int=70
const PATIENCE: int=420

func _run() -> void:
	label="LAB FOES"
	progress=root.get_node("Progress")
	progress.test_mode=true
	view=load("res://scripts/lab/box_view.gd")
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(3)
	load("res://scripts/lab/combat_lab.gd").open(game)
	await ready_in_the_lab()
	lab=game.get_node("CombatLab")
	p=game.player
	if wanted("still"):
		await _enemies()
		await _a_guardian()
		await _nobody_dies()
	for part in 2:
		if wanted("guardians_%d" % (part+1)): await _all_guardians(part)
	if wanted("fights"): await _enemies_fight()
	print(label,": ",count," checks, ",errors," failures")
	release_all()
	progress.in_adventure=false
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	quit(0 if errors==0 else 1)

## Presses a key of the test room and waits until somebody stands there.
func call_with(code: Key) -> Node:
	await key(code)
	await until(func() -> bool: return not game.busy and is_instance_valid(lab.foe) and not lab.foe.is_queued_for_deletion(),120)
	p=game.player
	p.health.immune_left=1000
	await frames(4)
	return lab.foe

func busy(foe: Node) -> bool:
	return foe.strike.enabled or foe.state in ["windup","attack","telegraph"] or not get_nodes_in_group("boss_dangers").is_empty() or not get_nodes_in_group("projectiles").is_empty()

func words() -> String: return lab.doing(lab.foe)

func _enemies() -> void:
	var seen: Array[String]=[lab.who]
	var wrong: Array[String]=[]
	for index in lab.ENEMIES.size():
		var foe=await call_with(KEY_5)
		seen.append(lab.who)
		p.reset_at(Vector2(foe.position.x-46.0,639))
		p.facing=1
		p.health.immune_left=1000
		var worked: int=0
		for i in WATCHED:
			await physics_frame
			if busy(foe): worked+=1
		if worked>0: wrong.append("%s strikes back" % lab.who)
		await aimed("ui_up","attack")
		await frames(16)
		if not foe.launched or words()!="in the air": wrong.append("%s does not fly (%s)" % [lab.who,foe.state])
		await until(func() -> bool: return foe.getting_up(),120)
		await frames(3)
		if words()!="down: nothing can hit it" or colours(view.GREY).is_empty(): wrong.append("%s: nothing shows that he cannot be struck (%s)" % [lab.who,words()])
		await until(func() -> bool: return not foe.launched,60)
		if foe.launched or foe.state not in ["recover","rest","idle"]: wrong.append("%s does not stand again (%s)" % [lab.who,foe.state])
		if get_nodes_in_group("enemies").size()!=1: wrong.append("%d of them stand there" % get_nodes_in_group("enemies").size())
	check(seen==Array(lab.ENEMIES.slice(0,1)+lab.ENEMIES.slice(1)+lab.ENEMIES.slice(0,1),TYPE_STRING,"",null),"Key 5 brings them in one after the other: %s" % ", ".join(seen))
	check(wrong.is_empty(),"Each of them only stands there, flies, lies in grey and stands again%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))

func _a_guardian() -> void:
	var b=await call_with(KEY_6)
	check(lab.who=="kagemaru" and game.room.boss==b and b.active and b.peaceful and not p.locked,"Key 6 brings in the first guardian, and the fight is on at once")
	check(game.ui.boss_bar.visible and game.ui.boss_name.text.begins_with("KAGEMARU") and not game.ui.boss_card.visible,"with his bars and without his card")
	p.reset_at(Vector2(b.position.x-50.0,639))
	p.facing=1
	p.health.immune_left=1000
	await frames(10)
	await aimed("ui_up","attack")
	await frames(16)
	check(not b.tumble.tumbling() and b.stagger>0.0 and words()==b.state,"A launcher only shakes him while his bar is not full")
	b.add_stagger(b.stagger_max)
	await frames(2)
	check(words()=="reeling: launch it now","Then the panel says what to do")
	p.reset_at(Vector2(b.position.x-50.0,639))
	p.facing=1
	await frames(6)
	await aimed("ui_up","attack")
	await frames(16)
	check(b.tumble.tumbling() and words()=="in the air" and b.stagger==0.0,"and he flies")
	await until(func() -> bool: return not b.tumble.tumbling(),150)
	# He fights.
	b=await call_with(KEY_7)
	check(lab.who=="kagemaru" and not b.peaceful and lab.fights,"Key 7 lets the same guardian fight back")
	check(await until(func() -> bool: return b.state=="attack",PATIENCE),"and he does")
	p.health.immune_left=0.0
	p.health.damage(99,Vector2.LEFT)
	await until(func() -> bool: return game.ui.mode=="death",400)
	game._on_command("retry")
	await until(func() -> bool: return not game.busy and game.ui.mode=="none" and is_instance_valid(lab.foe),300)
	await frames(4)
	p=game.player
	check(lab.who=="kagemaru" and game.room.boss==lab.foe and lab.foe.active and lab.foe.health.current==lab.foe.health.maximum,"If he wins, he waits there again")
	# Back to the dummy: nothing of the guardian is left.
	var foe=await call_with(KEY_5)
	check(lab.who=="dummy" and game.room.boss==null and not game.ui.boss_bar.visible and get_nodes_in_group("boss").is_empty() and get_nodes_in_group("boss_dangers").is_empty(),"Key 5 brings the dummy back, and nothing of the guardian is left")
	check(foe.get_parent()==game.room and absf(foe.position.x-lab.foe_at.x)<1.0,"at its place")
	await call_with(KEY_7)
	check(not lab.fights,"Key 7 again: they only stand there")

func _nobody_dies() -> void:
	var foe=await call_with(KEY_5)
	for i in 12:
		foe.health.immune_left=0
		foe.get_node("Hurtbox").take_hit(HitData.make(5,Vector2.RIGHT,p,false))
		await physics_frame
	check(is_instance_valid(foe) and not foe.health.dead and foe.health.current==1,"Nobody dies here: 60 points of damage, and the bandit still has one left")
	foe=await call_with(KEY_2)
	check(lab.who=="bandit" and foe.health.current==foe.health.maximum and get_nodes_in_group("enemies").size()==1,"Key 2 makes him whole again")

## Every guardian and thief in turn: still first, then in a fight.
func _all_guardians(part: int) -> void:
	var all: Array=lab.guardians()
	check(all.size()==26,"Key 6 knows the 21 guardians and the five thieves")
	var wrong: Array[String]=[]
	for index in all.size():
		if index%2!=part: continue
		lab.fights=false
		await lab.call_in(all[index])
		var b=lab.foe
		p=game.player
		p.health.immune_left=1000
		p.reset_at(Vector2(b.position.x-b.profile.body_size.x*.5-26.0,639))
		p.facing=1
		var worked: int=0
		var place: float=b.position.x
		for i in WATCHED:
			await physics_frame
			if busy(b): worked+=1
		if worked>0: wrong.append("%s does not stand still (%d of %d frames)" % [all[index],worked,WATCHED])
		if absf(b.position.x-place)>3.0: wrong.append("%s walks away (%d px)" % [all[index],absf(b.position.x-place)])
		await tap("attack")
		await frames(10)
		if lab.combo==0: wrong.append("%s is out of reach of a cut" % all[index])
		lab.fights=true
		await lab.call_in(all[index])
		b=lab.foe
		p=game.player
		p.health.immune_left=1000
		# He goes through his phases, too: nobody dies, but everybody bleeds.
		if not await until(func() -> bool: return b.state in ["attack","windup","thrust_windup","slam_windup","thrust","slam","combo_pause"],PATIENCE): wrong.append("%s does not fight (%s)" % [all[index],b.state])
		for blow in 3:
			b.health.immune_left=0
			b.health.damage(b.health.maximum*.45,Vector2.RIGHT)
			await frames(110)
		if b.health.dead or b.health.current<1: wrong.append("%s has died" % all[index])
		if b.has_method("stagger_ratio") and b.phase!=b.phase_thresholds.size(): wrong.append("%s has not reached his last phase (%d)" % [all[index],b.phase])
		if get_nodes_in_group("boss").size()+get_nodes_in_group("champions").size()!=1: wrong.append("%s is not alone" % all[index])
	lab.fights=false
	await lab.call_in("dummy")
	await frames(3)
	check(wrong.is_empty(),"Every one of them stands still when he shall, and fights when he shall, through all his phases%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	check(game.room.boss==null and game.room.darkness==null and game.room.arena_wind_left<=0.0 and get_nodes_in_group("boss_dangers").is_empty() and get_nodes_in_group("enemies").size()==1,"After the last of them the room is as it was")

func _enemies_fight() -> void:
	var wrong: Array[String]=[]
	lab.fights=true
	for kind: String in lab.ENEMIES:
		if kind=="dummy": continue
		await lab.call_in(kind)
		var foe=lab.foe
		p=game.player
		p.reset_at(Vector2(foe.position.x-120.0,639))
		p.health.immune_left=1000
		# (A statue sleeps until somebody strikes it.)
		if kind=="komainu": foe.get_node("Hurtbox").take_hit(p.make_cut_hit(p.fsm.get_state("Cut1").cut))
		if not await until(func() -> bool: return busy(foe),PATIENCE): wrong.append("%s (%s)" % [kind,foe.state])
		await frames(30)
	lab.fights=false
	await lab.call_in("dummy")
	check(wrong.is_empty(),"With key 7 every enemy of the road fights as he does out there%s" % ("" if wrong.is_empty() else "; not: "+", ".join(wrong)))
