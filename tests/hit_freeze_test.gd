extends "res://tests/combat_case.gd"
## What a hit feels like. The freeze (HitFreeze): only the two fighters stand still, the rest of the world goes on,
## both move again in the same frame, nobody stays behind in it, and no press is lost in it. The sounds: launcher and
## slam have their own. The camera: it shakes for these two and for no other cut, and not at all if the setting is off.
## And the buttons of the menus: they come from the Input Map, never from a fixed number.
## Frames for which a cut holds still (KatanaCut.freeze_time: 0.05 s and 0.1 s).
const SHORT: int=3
const LONG: int=6
var heard: Array[String]=[]
var sound

func checks() -> void:
	label="HIT FREEZE"
	know_all()
	count_lost_presses()
	sound=root.get_node("Sound")
	sound.played.connect(func(id: String,_volume: float,_pitch: float) -> void: heard.append(id))
	if wanted("two"):
		await everybody_has_one()
		await how_long()
		await the_world_goes_on()
		await from_afar()
		await turned_off()
	if wanted("presses"): await no_press_is_lost()
	if wanted("ends"):
		await pause_in_it()
		await struck_in_it()
		await the_foe_is_gone()
		await a_new_room()
		await he_dies_in_it()
	if wanted("carried"):
		await a_moving_floor()
		await marks_wait()
	if wanted("feel"):
		await the_sounds()
		await the_camera()
	if wanted("menus"): await no_fixed_buttons()

# --- Helpers --------------------------------------------------------------------------------------
## Plays the presses and counts the frames in which he does not move on, and those in which the foe does not; `apart`
## are the frames in which only one of the two stands still.
func still(foe: Node,keys_of: Array,limit: int) -> Dictionary:
	var found: Dictionary={"he":0,"foe":0,"apart":0,"slow":0,"seen":[]}
	var was: Array=[false,false]
	found.seen=await play(keys_of,limit,func(_tick: int) -> void:
		var now: Array=[frozen(p),is_instance_valid(foe) and frozen(foe)]
		# (A frame stands still if he is switched off before it and after it.)
		found.he+=int(was[0] and now[0])
		found.foe+=int(was[1] and now[1])
		found.apart+=int(now[0]!=now[1])
		found.slow+=int(not is_equal_approx(Engine.time_scale,1.0))
		was.assign(now))
	return found

## He stands in front of somebody who lives through everything.
func face(kind: String="bandit",apart: float=42.0) -> Node:
	await clear_enemies()
	await stand(300)
	lost.clear()
	heard.clear()
	return await immortal(kind,300.0+apart)

## Strikes the foe once (J), and comes back in the first frame in which the two stand still.
func into_the_freeze() -> bool:
	press("attack")
	await frames(2)
	release("attack")
	return await until(func() -> bool: return frozen(),30)

# --- The two, and nobody else ---------------------------------------------------------------------
func everybody_has_one() -> void:
	var without: Array[String]=[]
	var who: int=0
	var lab: Dictionary=load("res://scripts/lab/combat_lab.gd").get_script_constant_map()
	for kind: String in lab.ENEMIES:
		var foe: Node=lab.DUMMY.instantiate() if kind=="dummy" else spawn(kind,500)
		who+=1
		if not foe.has_node("HitFreeze"): without.append(kind)
		foe.queue_free()
	var others: Dictionary=load("res://tests/boss_input_test.gd").get_script_constant_map()
	for arena: Array in others.GUARDIANS+others.PARADE:
		var path: String="res://scenes/bosses/%s.tscn" % arena[1]
		var boss: Node=load(path).instantiate()
		who+=1
		if not boss.has_node("HitFreeze"): without.append(arena[1])
		boss.free()
	check(who>=30 and without.is_empty() and p.has_node("HitFreeze"),"The ronin, and all %d enemies and guardians, can be held by a hit %s" % [who,without])
	await clear_enemies()

func how_long() -> void:
	var foe=await face()
	var all: Dictionary=await still(foe,[[0,"attack"],[14,"attack"],[28,"attack"]],80)
	check(all.he==SHORT*2+LONG and all.foe==all.he and all.apart==0 and only_moves(all.seen)==GROUND,"Three cuts on the ground hold both still for 3, 3 and 6 frames (%d in all), and both move again in the same frame" % all.he)
	foe=await face()
	all=await still(foe,[[0,"attack","ui_up",3]],60)
	check(all.he==LONG and all.foe==LONG and all.apart==0 and only_moves(all.seen)==["RisingCut"] and is_equal_approx(p.hit_freeze.length,.1),"The launcher: %d frames for him, %d for the foe" % [all.he,all.foe])
	await clear_enemies()
	foe=await in_the_air("bandit",170.0)
	foe.health.configure(9999)
	all=await still(foe,[[0,"attack"],[12,"attack"],[24,"attack"]],52)
	check(all.he==SHORT*2+LONG and all.foe==all.he and all.apart==0 and only_moves(all.seen)==AIR,"Three cuts in the air: 3, 3 and 6 again (%d)" % all.he)
	await clear_enemies()
	foe=await in_the_air("bandit",170.0)
	foe.health.configure(9999)
	var down: Array[bool]=[]
	all={"he":0,"foe":0,"apart":0}
	var was: bool=false
	press("ui_down")
	press("attack")
	for i in 70:
		await physics_frame
		if i==2: release("attack"); release("ui_down")
		# (The foe comes down a moment before him and has begun to spring up again.)
		if frozen() and not was: down.append(p.is_on_floor() and foe.position.y>FLOOR-6.0)
		all.he+=int(was and frozen())
		all.apart+=int(frozen()!=frozen(foe))
		was=frozen()
	check(all.he==LONG and all.apart==0 and down==[true],"The slam: it falls through the air without a stop, and when both strike the ground both stand still for %d frames" % all.he)

func the_world_goes_on() -> void:
	var foe=await face()
	# Somebody else falls out of the air behind him, and an arrow flies over them.
	var other=await target("monk",180)
	other.position=Vector2(180,FLOOR-220)
	other.velocity=Vector2.ZERO
	other.change("hurt")
	other.hurt_left=.1
	game.room.spawn_projectile(Vector2(60,FLOOR-170),Vector2(300,0),false)
	var arrow: Node2D=get_nodes_in_group("projectiles")[-1]
	check(await into_the_freeze(),"He strikes: both stand still")
	var at: Array=[p.position,foe.position,v.frame if "frame" in v else 0,p.fsm.current.elapsed,foe.health.immune_left]
	var moved: Array[int]=[0,0]
	var before: Array=[other.position,arrow.position]
	var sparks: int=p.effects.particles.size()
	var spark: Vector2=p.effects.particles[-1].at if sparks>0 else Vector2.ZERO
	var same: bool=true
	var normal: bool=true
	for i in SHORT-1:
		await physics_frame
		moved[0]+=int(other.position.y>before[0].y)
		moved[1]+=int(arrow.position.x>before[1].x)
		before=[other.position,arrow.position]
		same=same and frozen() and frozen(foe) and at==[p.position,foe.position,v.frame if "frame" in v else 0,p.fsm.current.elapsed,foe.health.immune_left]
		normal=normal and is_equal_approx(Engine.time_scale,1.0) and not frozen(other)
	check(same,"Neither of them moves by a pixel, and their clocks stand still")
	check(moved==[SHORT-1,SHORT-1] and normal,"Everybody else goes on at full speed: one falls, an arrow flies, and time runs as always")
	check(sparks>0 and p.effects.particles.size()>0 and p.effects.particles[-1].at!=spark,"The sparks of the hit fly on meanwhile (%d of them)" % sparks)
	check(await until(func() -> bool: return not frozen() and not frozen(foe),10),"Then both go on")
	# Two foes in one blow: both stop, and nobody is held twice as long.
	foe=await face("bandit",36.0)
	var second=await immortal("villager",352)
	var all: Dictionary=await still(foe,[[0,"attack"]],40)
	check(all.he==SHORT and all.apart==0 and taken(second)>0.0 and not frozen(second),"Two foes in one cut: one freeze of %d frames for all three" % all.he)

## What has left his hand goes on while the foe stands still, and so must the foe's moment of safety: otherwise the
## next flame, the next cut of the full moon and the next rank of the parade would find it safe.
func from_afar() -> void:
	var foe=await face("bandit",220.0)
	var box: Area2D=foe.get_node("Hurtbox")
	var hit:=HitData.make(1,Vector2.RIGHT,p,false)
	var struck: bool=box.take_hit(hit)==HitData.Result.HIT
	p.on_skill_hit(box,hit)
	var safe: float=foe.health.immune_left
	var held: int=0
	var was: bool=false
	var he: bool=false
	for i in 8:
		await physics_frame
		held+=int(was and frozen(foe))
		was=frozen(foe)
		he=he or frozen()
	check(struck and safe>.09 and held==SHORT and not he and foe.health.immune_left==0.0,"A blow from afar holds the foe alone (%d frames), and its moment of safety runs on meanwhile (%.3f s left after 8)" % [held,foe.health.immune_left])

func turned_off() -> void:
	var foe=await face()
	progress.settings.freeze=false
	var all: Dictionary=await still(foe,[[0,"attack"],[14,"attack"],[28,"attack"]],80)
	progress.settings.freeze=true
	check(all.he==0 and all.foe==0 and all.slow==0 and taken(foe)>3.0,"With Freeze on blows off, no hit holds anybody still, and it hurts as much")

# --- Presses --------------------------------------------------------------------------------------
func no_press_is_lost() -> void:
	# In every frame of it, from the one in which the blow falls to the one in which they move again.
	for button: Array in [["attack","Cut2"],["dash","Dash"],["jump","Jump"],["skill","WindBlade"],["heavy","HeavyAttack"]]:
		var missed: Array[int]=[]
		for at in range(0,SHORT+2):
			await face()
			p.ki=100.0
			p.dash_cooldown_left=0.0
			press("attack")
			await frames(2)
			release("attack")
			# (One frame before the stop is seen, the blow falls.)
			await until(func() -> bool: return p.fsm.current.elapsed>.049,20)
			await frames(at)
			press(button[0])
			await frames(1)
			release(button[0])
			if not await until(func() -> bool: return p.fsm.state_name==button[1],30): missed.append(at)
			release_all()
			await frames(4)
		check(missed.is_empty() and lost.is_empty(),"%s pressed in any frame of the freeze comes out as %s %s" % [button[0],button[1],missed])
	# Let go in the freeze, the launcher leaves him on the ground; held through it, he rises.
	var highest: Array[float]=[]
	for held: bool in [false,true]:
		var foe=await face()
		press("ui_up")
		press("attack")
		await until(func() -> bool: return frozen(),30)
		if not held: release("attack")
		var top: float=p.position.y
		for i in 40:
			await physics_frame
			top=minf(top,p.position.y)
		release_all()
		highest.append(FLOOR-top)
		check(FLOOR-foe.position.y>20.0 or foe.tumble.lifted,"The foe flies either way")
	check(highest[0]<8.0 and highest[1]>60.0,"The launcher's button let go in the freeze: he stays on the ground (%.0f px); held on: he rises with the foe (%.0f px)" % [highest[0],highest[1]])

# --- It always ends ---------------------------------------------------------------------------------
func pause_in_it() -> void:
	var foe=await face()
	check(await into_the_freeze(),"A hit, and in the middle of it the game is paused")
	game._on_command("pause")
	await frames(20)
	var waits: bool=paused and frozen() and frozen(foe)
	game._on_command("resume")
	var goes_on: bool=await until(func() -> bool: return not frozen() and not frozen(foe),12)
	check(waits and goes_on and not paused,"The freeze waits with the game, and then it ends as it should")

func struck_in_it() -> void:
	var foe=await face()
	check(await into_the_freeze(),"A hit, and somebody else strikes him in the middle of it")
	p.health.immune_left=0
	p.invulnerable_left=0
	var hit:=HitData.new()
	hit.damage=1
	hit.direction=Vector2.LEFT
	hit.knockback=150
	var seals: int=p.health.current
	p.get_node("Hurtbox").take_hit(hit)
	check(p.health.current==seals-1 and p.fsm.state_name=="Hurt" and not p.katana.active,"The blow finds him: he reels, and his blade is off")
	check(await until(func() -> bool: return not frozen() and not frozen(foe),30) and await until(func() -> bool: return p.fsm.state_name=="Idle",90) and left_over().is_empty(),"Both are free again, and nothing is left of it %s" % [left_over()])

func the_foe_is_gone() -> void:
	var foe=await face()
	check(await into_the_freeze(),"A hit, and in the middle of it the foe is taken out of the room")
	foe.free()
	check(await until(func() -> bool: return not frozen(),10) and await until(func() -> bool: return p.fsm.state_name=="Idle",60),"He goes on alone")
	# The last blow holds both a little longer, and the body falls after it.
	foe=await face()
	foe.health.configure(1)
	var all: Dictionary=await still(foe,[[0,"attack"]],60)
	check(all.he==LONG and not is_instance_valid(foe) or foe.health.dead and not frozen(foe),"The blow that kills holds them for %d frames, and then the body falls" % all.he)

func a_new_room() -> void:
	await face()
	check(await into_the_freeze(),"A hit, and in the middle of it he is in another room")
	await enter("dojo",Vector2(300,639))
	check(not frozen() and is_equal_approx(Engine.time_scale,1.0),"There he is free")
	var from: float=p.position.x
	press("move_right")
	await frames(20)
	release("move_right")
	check(p.position.x>from+40.0,"He runs (%.0f px)" % (p.position.x-from))

func he_dies_in_it() -> void:
	progress.activate_checkpoint("dojo",Vector2(300,600))
	await face()
	check(await into_the_freeze(),"A hit, and in the middle of it he loses his last seal")
	p.health.immune_left=0
	p.invulnerable_left=0
	p.health.damage(p.health.maximum)
	check(await until(func() -> bool: return game.ui.mode=="death",200),"He falls, and the scroll of his death opens")
	game._on_command("retry")
	await until(func() -> bool: return not game.busy and not paused,150)
	p=game.player
	v=p.visual
	await frames(20)
	check(not p.health.dead and not frozen() and p.fsm.state_name=="Idle","Back at the shrine he is alive and free")
	var foe=await face()
	await tap("attack")
	await frames(20)
	check(taken(foe)>0.0,"And his blade cuts")

# --- Carried, and waited for -------------------------------------------------------------------------
func a_moving_floor() -> void:
	await clear_enemies()
	await stand(300)
	var lift=load("res://scenes/moving_platform.tscn").instantiate()
	lift.position=Vector2(420,FLOOR-60)
	lift.destination=Vector2(700,FLOOR-60)
	lift.dimensions=Vector2(170,20)
	lift.travel_seconds=2.0
	game.room.add_child(lift)
	p.position=Vector2(480,FLOOR-70)
	await frames(34)
	# (Only the ronin rides on such floors; somebody who floats is in his way.)
	var foe=await immortal("yurei",p.position.x+44.0)
	foe.set_physics_process(false)
	foe.position=Vector2(p.position.x+46.0,FLOOR-70)
	var on_it: bool=p.is_on_floor() and p.position.y<FLOOR-50
	check(on_it and await into_the_freeze(),"He strikes somebody while a floor carries him")
	var gap: float=p.position.x-lift.position.x
	var from: float=lift.position.x
	for i in SHORT-1: await physics_frame
	var slid: float=absf(p.position.x-lift.position.x-gap)
	check(frozen() and lift.position.x-from>2.0 and slid<1.5,"It carries him on while he stands still (%.1f px; he slips by %.1f)" % [lift.position.x-from,slid])
	await frames(20)
	check(p.is_on_floor() and p.position.y<FLOOR-50,"He still stands on it")
	lift.queue_free()
	await frames(2)

## What a guardian has only marked waits with it. What is on its way goes on.
func marks_wait() -> void:
	var foe=await face()
	var marks: Array=[]
	for warning: float in [.5,.01]:
		var mark=load("res://scripts/bosses/boss_attack.gd").new()
		mark.spec={"kind":"spikes","warning":warning,"duration":2.0,"source":foe,"size":Vector2(20,20)}
		mark.position=Vector2(900,FLOOR)
		game.room.add_child(mark)
		marks.append(mark)
	await frames(6)
	check(await into_the_freeze(),"He strikes somebody who has marked two places")
	var ages: Array=[marks[0].age,marks[1].age]
	for i in SHORT-1: await physics_frame
	check(is_equal_approx(marks[0].age,ages[0]) and marks[1].age>ages[1],"The mark waits with its owner; the blow that had already begun goes on")
	await frames(4)
	check(marks[0].age>ages[0],"Afterwards the mark goes on too")
	for mark in marks: mark.queue_free()

# --- Sound and camera --------------------------------------------------------------------------------
func the_sounds() -> void:
	var of: Dictionary={}
	for state: String in GROUND+AIR+["RisingCut","FallingCut","HeavyAttack","WindBlade","DashSlash","Whirlwind"]: of[state]=p.fsm.get_state(state).cut
	var missing: Array[String]=[]
	for state: String in of:
		for id: String in [of[state].sound,of[state].hit_sound]:
			if not sound.has(id): missing.append(state+" "+id)
	check(missing.is_empty() and sound.has(of.FallingCut.land_sound),"Every cut has a sound for the air and one for the blow, and the files are there %s" % [missing])
	check(of.RisingCut.hit_sound!=of.Cut1.hit_sound and of.FallingCut.land_sound not in [of.Cut1.hit_sound,of.RisingCut.hit_sound],"The launcher sounds different from a cut, and the slam from both")
	await face()
	await tap("attack")
	await frames(20)
	check(heard.count("katana_hit")==1 and not heard.has("launch_hit") and not heard.has("slam_hit"),"J: the sound of a cut, once")
	await face()
	await play([[0,"attack","ui_up",3]],40)
	check(heard.count("launch_hit")==1 and not heard.has("katana_hit"),"W + J: the sound of the launcher, once")
	await clear_enemies()
	await in_the_air("bandit",150.0)
	heard.clear()
	var when: Array[bool]=[]
	await play([[0,"attack","ui_down",3]],60,func(_tick: int) -> void:
		if heard.has("slam_hit") and when.is_empty(): when.append(p.is_on_floor()))
	check(heard.count("slam_hit")==1 and when==[true],"S + J: the sound of the slam, when it comes down")

func the_camera() -> void:
	# The most it shakes and leans, from the frame of the hit on.
	var most: Dictionary={}
	var watch: Callable=func(name: String) -> Callable:
		game.shake=0.0
		game.kick=Vector2.ZERO
		most[name]=[0.0,0.0,0.0]
		return func(_tick: int) -> void: most[name]=[maxf(most[name][0],game.shake),maxf(most[name][1],game.kick.length()),maxf(most[name][2],p.camera.offset.length())]
	await face()
	await play([[0,"attack"],[14,"attack"],[28,"attack"]],70,watch.call("cuts"))
	await face()
	await play([[0,"heavy","heavy",60]],110,watch.call("iaido"))
	await clear_enemies()
	await in_the_air("bandit",170.0)
	await play([[0,"attack"],[12,"attack"],[24,"attack"]],44,watch.call("air"))
	check(most.cuts==[0.0,0.0,0.0] and most.air[0]==0.0 and most.iaido[0]==0.0,"The camera stands still for cuts on the ground, in the air and for the Iaido Strike %s" % [most])
	await face()
	await play([[0,"attack","ui_up",3]],40,watch.call("launcher"))
	await clear_enemies()
	await in_the_air("bandit",150.0)
	await play([[0,"attack","ui_down",3]],60,watch.call("slam"))
	check(most.launcher[0]>2.0 and most.launcher[0]<5.0 and most.slam[0]>most.launcher[0] and most.slam[0]<8.0,"It shakes a little for the launcher (%.1f px) and for the slam (%.1f px)" % [most.launcher[0],most.slam[0]])
	progress.settings.shake=false
	await clear_enemies()
	await in_the_air("bandit",150.0)
	await play([[0,"attack","ui_down",3]],60,watch.call("off"))
	progress.settings.shake=true
	check(most.off[2]==0.0,"With Camera shake off it does not move at all")

# --- The buttons -----------------------------------------------------------------------------------
func scripts_in(folder: String) -> Array[String]:
	var list: Array[String]=[]
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"): list.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder): list.append_array(scripts_in(folder.path_join(inner)))
	return list

func no_fixed_buttons() -> void:
	# controls.gd fills the Input Map (and knows the adapters); build_verifier.gd checks what it has filled in.
	var found: Array[String]=[]
	for path in scripts_in("res://scripts")+scripts_in("res://ui"):
		if path.get_file() in ["controls.gd","build_verifier.gd"]: continue
		var text: String=FileAccess.get_file_as_string(path)
		if text.contains("JOY_BUTTON") or text.contains("JOY_AXIS") or text.contains("is_joy_button_pressed"): found.append(path.get_file())
	check(found.is_empty(),"No script asks for a button of a controller by its number %s" % [found])
	# Another button closes a menu as soon as the Input Map says so.
	var usual: Array=InputMap.action_get_events("ui_cancel")
	InputMap.action_erase_events("ui_cancel")
	var button:=InputEventJoypadButton.new()
	button.button_index=JOY_BUTTON_Y
	InputMap.action_add_event("ui_cancel",button)
	game._on_command("pause")
	await frames(3)
	var open: bool=game.ui.mode=="pause" and paused
	device(JOY_BUTTON_B,true,true)
	await frames(2)
	device(JOY_BUTTON_B,false,true)
	var stays: bool=game.ui.mode=="pause"
	device(JOY_BUTTON_Y,true,true)
	await frames(2)
	device(JOY_BUTTON_Y,false,true)
	await frames(3)
	var closed: bool=game.ui.mode=="none" and not paused
	InputMap.action_erase_events("ui_cancel")
	for event: InputEvent in usual: InputMap.action_add_event("ui_cancel",event)
	check(open and stays and closed,"Back is the button the Input Map names, and no other")
	game._on_command("pause")
	await frames(3)
	device(JOY_BUTTON_B,true,true)
	await frames(2)
	device(JOY_BUTTON_B,false,true)
	await frames(3)
	check(game.ui.mode=="none","With the usual Input Map that is the circle")
	release_all()
