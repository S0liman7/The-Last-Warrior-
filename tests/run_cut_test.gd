extends "res://tests/combat_case.gd"
## The cut on the run: the first two cuts no longer stop him and he may turn away while he cuts; the
## third plants his feet; and in none of them does a foot slide over the ground.
const LOOKS: Array[String]=["ronin","ronin_young","ronin_shadow"]

func checks() -> void:
	label="RUN CUT"
	await on_the_run()
	await the_third()
	await turning()
	await from_a_stand()
	await other_art()
	sheets()

func attack(): return p.fsm.get_state("Attack")

## Runs right at full speed from x=80.
func at_full_speed() -> void:
	await stand(80)
	press("move_right")
	await frames(30)

func on_the_run() -> void:
	await at_full_speed()
	var full: float=p.velocity.x
	var slowest: float=full
	var shown: Dictionary={}
	var from: float=p.position.x
	var last: float=v.phase
	var cycles: float=0.0
	var steps: int=v.footfalls
	var rows: Array[int]=[]
	for tick in 40:
		if tick in [0,9]: press("attack")
		if tick in [2,11]: release("attack")
		await physics_frame
		slowest=minf(slowest,p.velocity.x)
		shown[String(v.animation)]=true
		cycles+=fposmod(v.phase-last,1.0)
		last=v.phase
		if v.animation==&"draw_cut_run": rows.append(int(v.frame/16.0))
	check(slowest>=full*.98,"Two cuts on the run do not slow him down (%.0f of %.0f px/s)" % [slowest,full])
	check(shown.has("draw_cut_run") and shown.has("attack_2_run") and not shown.has("draw_cut") and not shown.has("attack_2"),"Both are drawn with running legs %s" % str(shown.keys()))
	var slip: float=absf(cycles*float(v.sprite_frames.get_meta("strides").run)/(p.position.x-from)-1.0)
	check(slip<.03,"His feet do not slide: the stride covers exactly the ground under him (%.1f %% off)" % (slip*100))
	check(v.footfalls-steps>=2,"His steps go on under the cuts (%d footfalls)" % (v.footfalls-steps))
	var ordered: bool=true
	for i in range(1,rows.size()): ordered=ordered and rows[i]>=rows[i-1]
	check(ordered and rows.size()>=8 and rows[0]==0 and rows[-1]>=4,"The blade follows the clock of the cut, whatever the legs do %s" % str(rows))
	check(p.fsm.state_name=="Run" and v.showing()==&"run","Then the run simply goes on")

func the_third() -> void:
	await at_full_speed()
	var leapt: float=0.0
	var still: float=0.0
	var most: float=0.0
	var planted: bool=false
	var anchor: float=0.0
	for tick in 90:
		if tick in [0,9,18]: press("attack")
		if tick in [2,11,20]: release("attack")
		await physics_frame
		if p.fsm.state_name!="Attack" or attack().index!=2: continue
		var over: float=attack().cut.anticipation+attack().cut.lunge_time+.035
		if attack().elapsed<over:
			leapt=p.position.x
			continue
		if not planted:
			planted=true
			anchor=p.position.x
		still+=1.0/60.0
		most=maxf(most,absf(p.position.x-anchor))
	check(planted and still>.15 and most<.5,"The third cut plants his feet: he stands dead still for %.2f s, although the key is held (%.1f px)" % [still,most])
	check(await until(func() -> bool: return p.fsm.state_name=="Run" and p.velocity.x>200,30),"...and then runs on")

func turning() -> void:
	# He turns away while the blade is out: it keeps its side, his legs carry him back.
	await at_full_speed()
	await tap("attack")
	await until(func() -> bool: return p.katana.active,10)
	release("move_right")
	press("move_left")
	var kept: bool=true
	var fastest_back: float=0.0
	while p.katana.active:
		await physics_frame
		if p.katana.active: kept=kept and p.facing==1 and p.katana.position.x>0
		fastest_back=minf(fastest_back,p.velocity.x)
	check(kept,"While the blade is out the cut keeps its direction")
	var state=attack()
	var full: float=state.cut.duration()
	await until(func() -> bool: return p.fsm.state_name!="Attack",12)
	check(p.facing==-1 and p.fsm.state_name=="Run" and state.elapsed<full-.05,"Then he turns away at once and lets go of the rest of the cut (after %.2f of %.2f s)" % [state.elapsed,full])
	check(await until(func() -> bool: return p.velocity.x<-200,20),"...and runs the other way")
	# Backing away with the blade out, his legs run backward: no foot slides either way.
	await stand(500)
	press("move_right")
	await frames(20)
	await tap("attack")
	await until(func() -> bool: return p.katana.active,10)
	release("move_right")
	press("move_left")
	p.velocity.x=-60.0
	await frames(1)
	var backward: float=0.0
	var ground: float=0.0
	while p.katana.active:
		var before: Vector2=Vector2(p.position.x,v.phase)
		await physics_frame
		if p.facing!=1: break
		backward+=wrapf(v.phase-before.y,-.5,.5)
		ground+=p.position.x-before.x
	var stride: float=v.sprite_frames.get_meta("strides").run
	check(ground<-6.0 and absf(backward*stride-ground)<1.0,"Backing away with the blade out his stride runs backward with the ground (%.1f px and %.1f px)" % [backward*stride,ground])
	# The other way pressed just after the button: the blade goes there.
	await at_full_speed()
	press("attack")
	await frames(1)
	release("move_right")
	press("move_left")
	await until(func() -> bool: return p.katana.active,10)
	release("attack")
	check(p.katana.active and p.facing==-1 and p.katana.position.x<0,"A turn just after the button still turns the cut")
	# The planted cut does not let him turn.
	await stand(500)
	for i in 3:
		await tap("attack")
		await frames(7)
	press("move_left")
	var stayed: bool=await until(func() -> bool: return attack().index==2 and p.katana.active,30)
	while p.fsm.state_name=="Attack":
		stayed=stayed and p.facing==1
		await physics_frame
	check(stayed,"Once the planted cut has begun he sees it through")

func from_a_stand() -> void:
	# Three cuts with no direction held: a step with each, and no planted foot moves.
	await stand(300)
	var feet: Dictionary=v.sprite_frames.get_meta("feet")
	var worst: float=0.0
	var spots: Array=[null,null]
	var shown: Dictionary={}
	var from: float=p.position.x
	for tick in 60:
		if tick in [0,9,18]: press("attack")
		if tick in [2,11,20]: release("attack")
		await physics_frame
		var strip: String=String(v.animation)
		if p.fsm.state_name!="Attack" or not feet.has(strip): continue
		if not shown.has(strip): spots=[null,null]
		shown[strip]=true
		for foot in 2:
			var at: Vector2=feet[strip][v.frame*2+foot]
			if at.y<0.0:
				spots[foot]=null
				continue
			var x: float=p.position.x+at.x
			if spots[foot]==null: spots[foot]=[x,x]
			spots[foot]=[minf(spots[foot][0],x),maxf(spots[foot][1],x)]
			worst=maxf(worst,spots[foot][1]-spots[foot][0])
	check(shown.keys()==["draw_cut","attack_2","attack_3"],"From a stand he steps into every cut %s" % str(shown.keys()))
	check(p.position.x-from>40 and p.position.x-from<95,"...and gains a little ground (%.0f px over the combo)" % (p.position.x-from))
	check(worst<7.0,"A foot on the ground stays where it is (at most %.1f px)" % worst)
	# A direction pressed in the middle of it sets him running.
	await stand(300)
	await tap("attack")
	await frames(3)
	press("move_right")
	await frames(4)
	check(String(v.animation).ends_with("_run") and p.velocity.x>100,"A direction pressed during the cut sets him running under it")
	release_all()

## Hand-made sprite frames without the new sheets still work: he runs on under the cut he has.
func other_art() -> void:
	var own: SpriteFrames=v.sprite_frames
	var bare: SpriteFrames=own.duplicate()
	for sheet in ["attack_1_run","attack_2_run","draw_cut_run"]: bare.remove_animation(sheet)
	await at_full_speed()
	v.sprite_frames=bare
	await tap("attack")
	await frames(4)
	check(v.animation==&"draw_cut" and p.velocity.x>230,"Art without the running sheets shows the standing cut, and he still runs")
	v.play(&"idle")
	v.sprite_frames=own
	await stand(300)

func sheets() -> void:
	for look in LOOKS:
		var folder: String=String(load("res://identity/%s.tres" % look).frames_path).get_base_dir()
		var deep: int=0
		var blank: int=0
		var sized: bool=true
		for name in ["attack_1_run","attack_2_run","draw_cut_run"]:
			var sheet: Image=load(folder+"/ronin_"+name+".png").get_image()
			sized=sized and sheet.get_size()==Vector2i(16*128,10*96)
			for i in 160:
				var cell: Image=sheet.get_region(Rect2i(i%16*128,int(i/16.0)*96,128,96))
				var used: Rect2i=cell.get_used_rect()
				if used.size.y<50: blank+=1
				for y in [94,95]:
					for x in 128:
						if cell.get_pixel(x,y).a>.9:
							deep+=1
							break
		check(sized and blank==0 and deep==0,look+": three sheets of 16 steps by 10 moments, all drawn, and no blade in the ground (%d empty, %d deep)" % [blank,deep])
