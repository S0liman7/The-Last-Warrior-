extends "res://tests/combat_case.gd"
## The ground combo (combat upgrade, stage 2): one state for every cut, its numbers in a resource, a step
## forward with each hit, no press that is lost, a dash out of the end of every attack, and a clean way out
## of every state when he is struck, falls, talks to somebody or changes rooms.
## (Parts of it can run on their own: BOT_ONLY=combo,presses,exits.)
const PLAIN: Array[String]=["Cut1","Cut2","Cut3"]
## Presses of which nothing came, by button.
var lost: Array[String]=[]
## Named parts to run; empty runs everything.
var only: PackedStringArray=[]

func wanted(part: String) -> bool: return only.is_empty() or only.has(part)

func checks() -> void:
	label="GROUND COMBO"
	if not OS.get_environment("BOT_ONLY").is_empty(): only=OS.get_environment("BOT_ONLY").split(",")
	know_all()
	p.presses.lost.connect(func(action: String) -> void: lost.append(action))
	if wanted("combo"):
		await the_states()
		await the_numbers()
		await half_points()
		await the_step()
		await in_range()
		await in_the_corner()
	if wanted("presses"):
		await every_rhythm()
		await every_moment()
		await in_order()
		await both_devices()
		await memory()
		await off_the_edge()
	if wanted("exits"):
		await dash_out()
		await clean_exits()

## Somebody who can be thrown about but does nothing himself: no guard, no answer, no step of his own. He
## lives through many cuts.
func target(kind: String,x: float) -> Node:
	var foe=spawn(kind,x,true)
	foe.profile=foe.profile.duplicate()
	foe.profile.awareness=0.0
	foe.profile.patrol_speed=0.0
	foe.profile.recovery_seconds=INF
	foe.profile.patience=99
	foe.health.configure(90)
	foe.set_vulnerable(true)
	foe.change("recover")
	await frames(4)
	return foe

## Everything it has lost so far, half points too.
func taken(foe: Node) -> float: return foe.health.maximum-foe.health.current+foe.health.wounds

## Presses buttons at set frames ([frame, button] or [frame, button, direction]) and gives back the states
## he went through in `limit` frames.
func play(keys: Array,limit: int) -> Array[String]:
	var seen: Array[String]=[p.fsm.state_name]
	var clock: float=0.0
	for tick in limit:
		for key: Array in keys:
			if key[0]==tick-2:
				release(key[1])
				if key.size()>2: release(key[2])
		for key: Array in keys:
			if key[0]==tick:
				if key.size()>2: press(key[2])
				press(key[1])
		await physics_frame
		# (A state that begins again starts its clock again.)
		if p.fsm.state_name!=seen[-1] or (p.fsm.current.elapsed<clock and p.fsm.state_name!="Dash"): seen.append(p.fsm.state_name)
		clock=p.fsm.current.elapsed
	release_all()
	return seen

func only_moves(seen: Array[String]) -> Array: return seen.filter(func(name: String) -> bool: return name not in ["Idle","Run","Fall"])

# --- One state for every cut ----------------------------------------------------------------------
func the_states() -> void:
	check(p.fsm.get_state("Attack")==null and (PLAIN+["AirCut"]).all(func(name: String) -> bool: return p.fsm.get_state(name)!=null and p.fsm.get_state(name).cut is KatanaCut),"Every cut is a state of its own, with a resource of its own")
	await stand(300)
	var seen: Array[String]=await play([[0,"attack"],[10,"attack"],[20,"attack"]],80)
	check(Array(seen,TYPE_NIL,"",null)==["Idle","Cut1","Cut2","Cut3","Idle"],"Three presses: %s" % " > ".join(seen))
	seen=await play([[0,"attack"]],50)
	check(only_moves(seen)==["Cut1"],"After a pause the combo begins again")
	# In the air he has a cut of his own, and on the way back to the ground nothing is left over.
	await stand(300)
	seen=await play([[0,"jump"],[6,"attack"]],80)
	check(only_moves(seen)==["Jump","AirCut"] and seen[-1]=="Idle","In the air: %s" % " > ".join(seen))

# --- The numbers of an attack ---------------------------------------------------------------------
func the_numbers() -> void:
	# The blade is on only while the cut is active, in all three parts of the combo.
	await stand(200)
	var on: Dictionary={}
	var wrong: int=0
	for tick in 90:
		if tick in [0,10,20]: press("attack")
		if tick in [2,12,22]: release("attack")
		await physics_frame
		if not p.katana.active: continue
		var now: String=p.fsm.state_name
		on[now]=int(on.get(now,0))+1
		if p.fsm.current.part()!="active": wrong+=1
	var fits: bool=PLAIN.all(func(name: String) -> bool: return absi(int(on.get(name,0))-int(round(p.fsm.get_state(name).cut.active*60.0)))<=1)
	check(wrong==0 and fits,"The hitbox is on only in the active part of each cut (frames: %s)" % str(on))
	# One blow for each foe and swing, however long the blade stays in it.
	await stand(300)
	var foe=await target("dummy",344)
	var blows: Array[float]=[]
	foe.get_node("Health").damaged.connect(func(_whole: int,_way: Vector2) -> void: blows.append(taken(foe)))
	for tick in 90:
		foe.health.immune_left=0
		if tick in [0,10,20]: press("attack")
		if tick in [2,12,22]: release("attack")
		await physics_frame
	check(blows.size()==3,"Each cut strikes a foe once (%d blows)" % blows.size())
	var shares: Array[float]=[]
	for i in blows.size(): shares.append(blows[i]-(blows[i-1] if i>0 else 0.0))
	check(shares.size()==3 and is_equal_approx(shares[0],1.0) and is_equal_approx(shares[1],1.0) and is_equal_approx(shares[2],1.5),"They are worth 100, 100 and 150 per cent: %s" % str(shares))
	await clear_enemies()
	# What the Inspector changes is what happens.
	var state=p.fsm.get_state("Cut1")
	var kept: KatanaCut=state.cut
	state.cut=kept.duplicate()
	state.cut.startup=.2
	state.cut.active=.1
	state.cut.recovery=.3
	state.cut.damage=2.5
	state.cut.knockback=400.0
	state.cut.freeze_time=.12
	await stand(300)
	foe=await target("bandit",350)
	var timeline: Dictionary={"startup":0,"active":0,"recovery":0}
	var from: float=foe.position.x
	var freeze: Array[float]=[0.0]
	var note:=func(seconds: float,_scale: float) -> void: freeze[0]=seconds
	p.hit_stop.connect(note)
	press("attack")
	for tick in 60:
		await physics_frame
		if tick==2: release("attack")
		# (While a hit freezes the world, the clock of the cut stands still.)
		if p.fsm.state_name=="Cut1" and Engine.time_scale==1.0:
			var now: String=p.fsm.current.part()
			timeline[now]=int(timeline[now])+1
	p.hit_stop.disconnect(note)
	check(absi(timeline.startup-12)<=1 and absi(timeline.active-6)<=1 and absi(timeline.recovery-18)<=1,"Start-up, active and recovery time can be tuned in the Inspector (frames: %s)" % str(timeline))
	check(is_equal_approx(taken(foe),2.5) and foe.position.x-from>90.0 and is_equal_approx(freeze[0],.12),"...and damage, knockback and freeze time too (%.1f points, %.0f px, %.2f s)" % [taken(foe),foe.position.x-from,freeze[0]])
	state.cut=kept
	await clear_enemies()
	var last: KatanaCut=p.fsm.get_state("Cut3").cut
	check(last.damage>kept.damage and last.knockback>kept.knockback and last.freeze_time>kept.freeze_time,"The third cut is the strongest in everything")

# --- Half points ----------------------------------------------------------------------------------
func half_points() -> void:
	var body=load("res://scripts/components/health.gd").new()
	root.add_child(body)
	body.invulnerability=0.0
	body.configure(4)
	var steps: Array=[]
	for blow: float in [1.0,1.0,1.5,.5]:
		body.damage(blow)
		steps.append(body.current)
	check(steps==[3,2,1,0] and body.dead,"One and a half takes one point off and keeps the half for the next blow: %s" % str(steps))
	body.configure(3)
	for i in 29: body.damage(.1)
	var alive: bool=not body.dead and body.current==1
	body.damage(.1)
	check(alive and body.dead,"Thirty tenths are exactly three points")
	body.configure(5)
	body.damage(.5)
	body.restore()
	check(body.wounds==0.0 and body.current==5,"Whole again, nothing is left of the wound")
	body.invulnerability=1.0
	body.damage(.5)
	check(body.current==5 and body.immune_left>0.0 and not body.damage(1.0),"A blow of half a point counts as a blow")
	body.queue_free()
	# The omamori of the last seal doubles half points as well.
	progress.worn.assign(["charm_castle"])
	progress._worn_changed()
	p.health.current=1
	check(is_equal_approx(p.power(1.5),3.0),"With one seal left and the right omamori, one and a half are three")
	p.health.restore()
	progress.worn.clear()
	progress._worn_changed()

# --- A small step with every cut ------------------------------------------------------------------
func the_step() -> void:
	await stand(300)
	var at: Dictionary={}
	var from: float=p.position.x
	var back: float=0.0
	for tick in 80:
		if tick in [0,10,20]: press("attack")
		if tick in [2,12,22]: release("attack")
		var before: float=p.position.x
		await physics_frame
		back=maxf(back,before-p.position.x)
		if p.cutting(): at[p.fsm.state_name]=p.position.x
	var steps: Array=[at.Cut1-from,at.Cut2-at.Cut1,at.Cut3-at.Cut2]
	check(steps.all(func(px: float) -> bool: return px>12.0 and px<48.0) and back<.01,"Each cut carries him a small step forward (px: %.0f, %.0f, %.0f), never back" % steps)
	# A third cut that kills throws the body as far as ever; a living foe stays near.
	await stand(300)
	var foe=await target("bandit",350)
	foe.health.current=1
	var hit: HitData=p.make_cut_hit(p.fsm.get_state("Cut3").cut)
	foe.get_node("Hurtbox").take_hit(hit)
	await physics_frame
	var body: float=foe.velocity.x
	check(foe.health.dead and body>400.0,"A third cut that kills still throws the body far (%.0f px/s)" % body)
	await clear_enemies()

## All three cuts reach every kind of ordinary foe, from wherever the first one did, standing and running;
## he never comes closer than arm's length; and after the third the foe is where a rising slash can take it.
func in_range() -> void:
	var rising: KatanaCut=load("res://data/katana/rising_cut.tres")
	var missed: Array[String]=[]
	var close: Array[String]=[]
	var away: Array[String]=[]
	var tried: int=0
	for kind: String in ["bandit","villager","archer","wolf","elite","komainu","oni_guard","yurei"]:
		for start: float in [44.0,64.0,84.0]:
			for running: bool in [false,true]:
				var title: String="%s from %d px%s" % [kind,start,", running" if running else ""]
				await stand(300)
				var foe=await target(kind,300.0+start+(140.0 if running else 0.0))
				if running:
					press("move_right")
					await until(func() -> bool: return foe.position.x-p.position.x<=start,60)
				var side: float=foe.profile.body_size.x*.5
				var nearest: float=INF
				var last: float=INF
				var hits: Dictionary={}
				for tick in 90:
					if tick in [0,10,20]: press("attack")
					if tick in [2,12,22]: release("attack")
					var before: float=taken(foe)
					await physics_frame
					if not p.cutting() and tick>24: break
					if taken(foe)>before: hits[p.fsm.state_name]=true
					var gap: float=foe.position.x-side-p.position.x
					if p.velocity.x>1.0 and not hits.is_empty(): nearest=minf(nearest,gap)
					# When the third cut lets him go (the rising slash needs a moment more).
					if p.fsm.state_name=="Cut3" and p.fsm.current.part()=="recovery" and is_inf(last): last=gap+foe.velocity.x*rising.startup
				tried+=1
				if hits.size()<3: missed.append("%s (%s)" % [title,", ".join(hits.keys())])
				if nearest<p.feel.arm_length-4.5: close.append("%s (%.0f px)" % [title,nearest])
				if last>rising.hitbox_offset.x+rising.hitbox_size.x*.5: away.append("%s (%.0f px)" % [title,last])
				release_all()
				await clear_enemies()
	check(missed.is_empty(),"All three cuts land, on every kind of foe and from every distance (%d tried%s)" % [tried,"" if missed.is_empty() else "; missed: "+"; ".join(missed)])
	check(close.is_empty(),"He never cuts his way into a foe%s" % ("" if close.is_empty() else ": "+"; ".join(close)))
	check(away.is_empty(),"After the third cut the foe is within reach of a rising slash%s" % ("" if away.is_empty() else ", but: "+"; ".join(away)))

## With the foe's back to a wall neither of them gets stuck.
func in_the_corner() -> void:
	var stone=game.room._wall(Rect2(460,440,40,200))
	await stand(390)
	var foe=await target("bandit",440)
	for i in 4: await play([[0,"attack"],[10,"attack"],[20,"attack"]],64)
	check(taken(foe)>=14.0 and foe.position.x<448.5 and p.position.x<foe.position.x-20.0 and p.is_on_floor(),"Four combos into a corner: the foe stays in front of the wall (%.0f), he in front of the foe (%.0f)" % [foe.position.x,p.position.x])
	press("move_left")
	await frames(14)
	check(p.position.x<380.0 and p.velocity.x<-200.0,"...and he walks away freely")
	release_all()
	await clear_enemies()
	stone.queue_free()
	await frames(2)

# --- No press is lost -----------------------------------------------------------------------------
func every_rhythm() -> void:
	# From hasty to slow: three presses are three cuts, never more and never fewer.
	var wrong: Array[String]=[]
	lost.clear()
	for pause in range(5,23):
		await stand(300)
		var seen: Array=only_moves(await play([[0,"attack"],[pause,"attack"],[pause*2,"attack"]],pause*2+50))
		if seen!=["Cut1","Cut2","Cut3"]: wrong.append("every %d frames: %s" % [pause,", ".join(seen)])
	check(wrong.is_empty() and lost.is_empty(),"Three presses are three cuts, whatever the rhythm (a press every 5 to 22 frames)%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	# The same with a foe in the way: each freeze stops the clock of the game, and no press falls into it.
	wrong.clear()
	for pause in range(5,23,3):
		await stand(300)
		var foe=await target("bandit",348)
		await play([[0,"attack"],[pause,"attack"],[pause*2,"attack"]],pause*2+50)
		if not is_equal_approx(taken(foe),3.5): wrong.append("every %d frames: %.1f points" % [pause,taken(foe)])
		await clear_enemies()
	check(wrong.is_empty() and lost.is_empty(),"...and all three land%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))

func every_moment() -> void:
	# A second press in any frame of a cut brings the next one; in the third cut, a new combo.
	var wrong: Array[String]=[]
	lost.clear()
	for number in 3:
		var name: String=PLAIN[number]
		var next: String=PLAIN[(number+1)%3]
		var long: int=int(round(p.fsm.get_state(name).cut.duration()*60.0))
		for moment in range(1,long):
			await stand(300)
			p.combo_next=name
			p.combo_left=1.0
			var seen: Array=only_moves(await play([[0,"attack"],[moment+2,"attack"]],long+24))
			if seen.slice(0,2)!=[name,next]: wrong.append("%s, frame %d: %s" % [name,moment,", ".join(seen)])
	check(wrong.is_empty() and lost.is_empty(),"A press in any moment of a cut brings the next one%s" % ("" if wrong.is_empty() else ": "+"; ".join(wrong)))
	# Hammering the button asks for one cut more, not for ten.
	await stand(300)
	var keys: Array=[]
	for i in 9: keys.append([i*4,"attack"])
	var hammered: Array[String]=await play(keys,40)
	var later: Array=only_moves(await play([],70))
	check(hammered.size()>3 and later.size()<=2,"After hammering the button at most one more cut follows (%s)" % ", ".join(later))

func in_order() -> void:
	# Faster than the cuts can follow: the order stays, and nothing falls out.
	lost.clear()
	await stand(300)
	var seen: Array=only_moves(await play([[0,"attack"],[6,"attack"],[12,"attack"],[18,"attack","ui_up"]],70))
	check(seen.slice(0,4)==["Cut1","Cut2","Cut3","RisingCut"],"Three hasty presses and up + attack: %s" % ", ".join(seen))
	for number in 3:
		await stand(300)
		var keys: Array=[]
		for i in number+1: keys.append([i*9,"attack"])
		keys.append([(number+1)*9,"attack","ui_up"])
		seen=only_moves(await play(keys,70))
		check(seen.slice(0,number+2)==PLAIN.slice(0,number+1)+["RisingCut"],"The rising slash follows cut %d: %s" % [number+1,", ".join(seen)])
		await until(func() -> bool: return p.is_on_floor(),90)
	await stand(300)
	p.ki=100
	seen=only_moves(await play([[0,"attack"],[5,"attack"],[10,"skill"]],70))
	check(seen==["Cut1","Cut2","Skill"],"Cut, cut, skill, pressed at once: %s" % ", ".join(seen))
	# The dash comes before everything, and what he pressed before it is out of date.
	await stand(300)
	seen=only_moves(await play([[0,"attack"],[4,"attack"],[7,"dash"]],60))
	check(seen==["Cut1","Dash"],"A dash goes before the cut that was waiting: %s" % ", ".join(seen))
	await stand(300)
	seen=only_moves(await play([[0,"attack"],[5,"dash"],[8,"attack"]],60))
	check(seen==["Cut1","Dash","Cut1"],"...and a cut pressed after the dash follows it: %s" % ", ".join(seen))
	await stand(300)
	seen=only_moves(await play([[0,"attack"],[3,"jump"],[7,"attack"]],60))
	check(seen==["Cut1","Jump","AirCut"],"Cut, jump, cut: %s" % ", ".join(seen))
	check(lost.is_empty(),"Nothing of all this was lost%s" % ("" if lost.is_empty() else ": "+", ".join(lost)))

## The same with real keys and with the buttons of a controller, as the system reports them.
func both_devices() -> void:
	lost.clear()
	for pad: bool in [false,true]:
		# (Away from the door: in front of it, up leads out.)
		await stand(560)
		var cut: int=JOY_BUTTON_X if pad else KEY_J
		var up: int=JOY_BUTTON_DPAD_UP if pad else KEY_W
		var seen: Array[String]=["Idle"]
		for tick in 80:
			for at: int in [0,9,18,27]:
				if tick==at: device(cut,true,pad)
				if tick==at+3: device(cut,false,pad)
			if tick in [26,31]: device(up,tick==26,pad)
			await physics_frame
			if p.fsm.state_name!=seen[-1]: seen.append(p.fsm.state_name)
		check(only_moves(seen)==["Cut1","Cut2","Cut3","RisingCut"] and lost.is_empty(),"%s: three cuts and a rising slash: %s" % ["□ □ □, up and □ on the controller" if pad else "J J J, W and J on the keyboard",", ".join(only_moves(seen))])
		await until(func() -> bool: return p.is_on_floor(),90)

func device(code: int,down: bool,pad: bool) -> void:
	var event: InputEvent
	if pad:
		event=InputEventJoypadButton.new()
		event.button_index=code
	else:
		event=InputEventKey.new()
		event.physical_keycode=code
		event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)

func memory() -> void:
	# He is struck: a press in the last 0.15 s of it still counts, an older one does not.
	var long: float=p.fsm.get_state("Hurt").duration
	var answers: Array[String]=[]
	for early: float in [.12,.2]:
		await stand(300)
		p.health.immune_left=0
		p.health.damage(1,Vector2.ZERO)
		await until(func() -> bool: return p.fsm.state_name=="Hurt" and p.fsm.current.elapsed>=long-early,60)
		await tap("attack")
		await until(func() -> bool: return p.fsm.state_name!="Hurt",40)
		await frames(3)
		answers.append(p.fsm.state_name)
		await frames(20)
	check(Array(answers,TYPE_NIL,"",null)==["Cut1","Idle"],"A press is remembered for 0.15 seconds, and no longer: %s" % str(answers))
	check(is_equal_approx(p.action_buffer_time,.15) and is_equal_approx(p.dash_buffer_time,.1) and is_equal_approx(p.jump_buffer_time,.12),"A dash and a jump are remembered exactly as long as before")
	# The freeze of a blow: a button that is down and up again within it still counts.
	await stand(300)
	var foe=await target("bandit",348)
	p.fsm.get_state("Cut1").cut.freeze_time=.3
	await tap("attack")
	await until(func() -> bool: return Engine.time_scale<1.0,20)
	for down: bool in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=KEY_J
		event.keycode=KEY_J
		event.pressed=down
		Input.parse_input_event(event)
		await process_frame
		await process_frame
	var frozen: bool=Engine.time_scale<1.0
	check(frozen and await until(func() -> bool: return p.fsm.state_name=="Cut2",60),"A tap inside the freeze of a hit is not lost")
	p.fsm.get_state("Cut1").cut.freeze_time=.05
	await clear_enemies()
	await frames(20)
	# A conversation wipes the slate clean.
	await stand(300)
	await tap("attack")
	press("attack")
	await frames(1)
	release("attack")
	p.cancel_actions()
	await frames(20)
	check(p.fsm.state_name=="Idle","What he pressed before a conversation does not come out after it")

func off_the_edge() -> void:
	# The floor of the dojo ends at 1040.
	await stand(960)
	press("move_right")
	await frames(14)
	var seen: Array[String]=await play([[0,"attack"],[14,"attack"]],40)
	check(only_moves(seen).slice(0,2)==["Cut1","AirCut"],"Over the edge in the middle of a cut, the next one is the cut in the air: %s" % ", ".join(only_moves(seen)))
	await stand(300)

# --- A dash out of the end of every attack --------------------------------------------------------
## Every attack he has: what starts it.
func attacks() -> Dictionary:
	var high: Callable=func() -> void:
		p.reset_at(Vector2(300,430))
		p.health.immune_left=1000
		p.ki=100
		await frames(2)
	return {
		"Cut1":func() -> void: await tap("attack",1),
		"Cut2":func() -> void:
			p.combo_next="Cut2"
			p.combo_left=1.0
			await tap("attack",1),
		"Cut3":func() -> void:
			p.combo_next="Cut3"
			p.combo_left=1.0
			await tap("attack",1),
		"AirCut":func() -> void:
			await high.call()
			await tap("attack",1),
		"RisingCut":func() -> void: await aimed("ui_up","attack"),
		"FallingCut":func() -> void:
			await high.call()
			await aimed("ui_down","attack"),
		"GroundSlam":func() -> void:
			await high.call()
			await aimed("ui_down","heavy"),
		"HeavyAttack":func() -> void: await tap("heavy",18),
		"Skill":func() -> void: await tap("skill",1),
		"Throw":func() -> void: await aimed("ui_up","skill"),
		"Art":func() -> void: await tap("art",1)}

func dash_out() -> void:
	progress.arts.assign(["great_wave","",""])
	lost.clear()
	for name: String in attacks():
		await stand(300)
		p.ki=100
		await attacks()[name].call()
		var begun: bool=await until(func() -> bool: return p.fsm.state_name==name,10)
		# Pressed while the move cannot be broken off, the dash comes with the first frame of its recovery.
		var early: bool=p.fsm.current.part()!="recovery"
		await tap("dash",1)
		var waited: bool=early and p.fsm.state_name==name
		var tired: int=0
		for tick in 120:
			if p.fsm.state_name!=name: break
			if p.fsm.current.part()=="recovery": tired+=1
			await physics_frame
		check(begun and waited and p.fsm.state_name=="Dash" and tired<=2,"%s: a dash pressed early waits, and breaks off its recovery (%s after %d frames of it)" % [name,p.fsm.state_name,tired])
		release_all()
		await until(func() -> bool: return p.is_on_floor() and p.fsm.state_name=="Idle",120)
	check(lost.is_empty(),"No dash was lost%s" % ("" if lost.is_empty() else ": "+", ".join(lost)))
	# A missed parry is still paid for.
	await stand(300)
	await tap("parry",1)
	await until(func() -> bool: return p.fsm.state_name=="Parry" and p.fsm.current.part()=="recovery",30)
	await tap("dash",1)
	check(p.fsm.state_name=="Parry","A parry that met nothing cannot be dashed out of")
	await frames(40)

# --- Out of every state, cleanly ------------------------------------------------------------------
## What may be left over when a move has been broken off: nothing.
func left_over() -> Array[String]:
	var found: Array[String]=[]
	if p.katana.active: found.append("the blade is still out")
	if p.effects.ghosting: found.append("afterimages")
	if p.effects.charge_ratio>0.0: found.append("the glow of a charge")
	if p.visual.dash_tilt!=0.0: found.append("a tilted picture")
	if not p.presses.waiting.is_empty(): found.append("a press that waits")
	if p.collision_layer!=2 or p.collision_mask!=513: found.append("another collision layer")
	return found

## The states that are no blow, and what brings him into them. (They have no parts: any moment will do.)
func others() -> Dictionary:
	return {
		"Heal":func() -> void:
			p.health.current=2
			press("ui_down")
			press("skill")
			await frames(8),
		"Glide":func() -> void:
			p.reset_at(Vector2(300,430))
			p.health.immune_left=1000
			p.air_jumps=0
			await frames(8)
			press("jump")
			await frames(8),
		"WallSlide":func() -> void:
			p.reset_at(Vector2(352,430))
			p.health.immune_left=1000
			press("move_right")
			await frames(14)}

func clean_exits() -> void:
	progress.settings.shake=false
	var stone=game.room._wall(Rect2(366,300,30,240))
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
	var states: Array=attacks().keys()+["Dash","Parry"]+others().keys()
	var tried: int=0
	for way: String in ways:
		var wrong: Array[String]=[]
		var reached: Dictionary={}
		for name: String in states:
			for part: String in (["startup","active","recovery"] if name not in others() else [""]):
				# (To be struck down or to change rooms takes long: one part of each move is enough.)
				if way in ["dead","in another room"] and part not in ["active",""]: continue
				await stand(300)
				p.ki=100
				if not is_instance_valid(stone): stone=game.room._wall(Rect2(366,300,30,240))
				if name=="Dash": await tap("dash",1)
				elif name=="Parry": await tap("parry",1)
				elif name in others(): await others()[name].call()
				else: await attacks()[name].call()
				if not await until(func() -> bool: return p.fsm.state_name==name and p.fsm.current.part()==part,60): continue
				tried+=1
				reached[name]=true
				await ways[way].call()
				release_all()
				await physics_frame
				var rest: Array[String]=left_over()
				if p.fsm.state_name==name: rest.append("he is still in it")
				if way=="dead":
					await until(func() -> bool: return game.ui.mode=="death",400)
					game._on_command("retry")
					await until(func() -> bool: return not game.busy and game.ui.mode=="none",300)
					p=game.player
					v=p.visual
					if game.room_id!="dojo": await enter("dojo",Vector2(300,639))
					await clear_enemies()
				elif way=="in another room": await clear_enemies()
				await until(func() -> bool: return p.fsm.state_name=="Idle" and p.is_on_floor(),120)
				p.health.restore()
				if p.fsm.state_name!="Idle": rest.append("he does not come to rest (%s)" % p.fsm.state_name)
				if p.effects.lantern_lit: rest.append("the umbrella is still open")
				# (A dash and a blow hold the world for a moment.)
				if not await until(func() -> bool: return is_equal_approx(Engine.time_scale,1.0),20): rest.append("time runs at %.2f" % Engine.time_scale)
				if p.locked: rest.append("he is locked")
				# He can run and cut again.
				var from: float=p.position.x
				press("move_right")
				await frames(8)
				release("move_right")
				if p.position.x<from+8.0: rest.append("he cannot run")
				await tap("attack",1)
				if not await until(func() -> bool: return p.cutting(),3): rest.append("he cannot cut (%s)" % p.fsm.state_name)
				if not rest.is_empty(): wrong.append("%s, %s: %s" % [name,part,", ".join(rest)])
		# (The Spirit Slash, the kunai and the art have no active part: what they throw strikes on its own.)
		var missed: Array=states.filter(func(name: String) -> bool: return not reached.has(name) and (name not in ["Skill","Throw","Art"] or way not in ["dead","in another room"]))
		for name: String in missed: wrong.append("%s was never reached" % name)
		check(wrong.is_empty(),"Out of every move, %s: nothing is left behind%s" % [way,"" if wrong.is_empty() else " ("+"; ".join(wrong)+")"])
	check(tried>70,"(%d moves and parts were broken off)" % tried)
	if is_instance_valid(stone): stone.queue_free()
	progress.settings.shake=true
