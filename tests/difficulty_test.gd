extends SceneTree
## How hard the road is (version 2.6):
## - the three paths: their numbers, the page before a new journey, the button in Settings, and that
##   the older "relaxed route" setting still means the Traveller's path;
## - foes who set their feet when they are cut again and again, heavy blows, blades knocked aside;
## - the limited Healing Breath, the lighter bounces of the Falling Cut;
## - guardians: heavy blows with their red mark, the last stand, and no peace for a kneeling man;
## - no living on somebody's head: the guardians' shout, and the heavy foes' cut straight up.
## Test mode: nothing of the player's is written.
const QA_SAVE:="user://qa-difficulty.json"
const QA_SETTINGS:="user://qa-difficulty-settings.json"
const ACTIONS: Array[String]=["move_left","move_right","jump","attack","heavy","parry","dash","skill","interact","ui_up","ui_down"]
var game
var progress
var p
var checks: int=0
var errors: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("DIFFICULTY PASS: ",message)
	else:
		errors+=1
		push_error("DIFFICULTY FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func release_all() -> void:
	for action in ACTIONS: Input.action_release(action)

func on(action: String) -> void: Input.action_press(action)
func off(action: String) -> void: Input.action_release(action)

func until(condition: Callable,limit: int=180) -> bool:
	for i in limit:
		if condition.call(): return true
		await physics_frame
	return condition.call()

func texts() -> String:
	var all: Array[String]=[]
	for kind in ["Label","Button","CheckButton"]:
		for node in game.ui.overlay.find_children("*",kind,true,false): all.append(node.text)
	return "\n".join(all)

func clear_foes() -> void:
	for enemy in get_nodes_in_group("enemies"): enemy.free()
	for blade in get_nodes_in_group("player_projectiles"): blade.free()

## Solid, open ground at the far end of the Whispering Grove.
func ground(x: float=3420.0) -> void:
	release_all()
	if game.room_id!="bamboo_grove": await game.load_room("bamboo_grove",Vector2(x,600))
	p=game.player
	clear_foes()
	p.reset_at(Vector2(x,639))
	p.facing=1
	p.health.immune_left=0
	p.add_ki(1000)
	await frames(6)

func foe(kind: String,at: Vector2):
	var enemy=game.room.spawn_enemy(kind,at)
	await frames(2)
	return enemy

## A plain cut that lands on a foe (without the ronin's own arm, so its timing is exact).
func cut(enemy,damage: int=1) -> int:
	enemy.health.immune_left=0
	return enemy.get_node("Hurtbox").take_hit(HitData.make(damage,Vector2(signf(enemy.position.x-p.position.x),0),p,true))

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	table_checks()
	await menu_checks()
	await finished_checks()
	await game.begin_session(RoninWorld.START_ROOM,RoninWorld.START_POSITION)
	p=game.player
	await change_checks()
	await foe_checks()
	await heavy_checks()
	await aside_checks()
	await breath_checks()
	await slam_checks()
	await overhead_checks()
	await shout_checks()
	await guardian_checks()
	release_all()
	print("DIFFICULTY: ",checks," checks, ",errors," failures")
	DirAccess.remove_absolute(QA_SAVE)
	DirAccess.remove_absolute(QA_SETTINGS)
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	quit(0 if errors==0 else 1)

# --- The paths --------------------------------------------------------------------------------------
func table_checks() -> void:
	check(RoninPath.ORDER==["traveller","ronin","master"] and RoninPath.ORDER.all(func(id: String) -> bool: return RoninPath.has(id)),"There are three paths")
	var keys: Array=RoninPath.info("ronin").keys()
	check(RoninPath.ORDER.all(func(id: String) -> bool: return RoninPath.info(id).keys()==keys),"Every path sets the same numbers")
	var softer: Dictionary=RoninPath.info("traveller")
	var normal: Dictionary=RoninPath.info("ronin")
	var harder: Dictionary=RoninPath.info("master")
	check(softer.seals>normal.seals and normal.seals>harder.seals and softer.breaths>normal.breaths and normal.breaths>harder.breaths,"Each path leaves him less room for mistakes than the one before")
	check(softer.foe_health<normal.foe_health and normal.foe_health<harder.foe_health and softer.boss_health<normal.boss_health and normal.boss_health<harder.boss_health,"And meets him with tougher foes and guardians")
	check(softer.foe_pace>normal.foe_pace and normal.foe_pace>harder.foe_pace and softer.boss_pace>normal.boss_pace and normal.boss_pace>harder.boss_pace,"Who are quicker, too")
	var guard: EnemyProfile=load("res://enemies/monk.tres")
	var before: int=guard.health_points
	for id in RoninPath.ORDER:
		for file in DirAccess.get_files_at("res://enemies"):
			var profile: EnemyProfile=load("res://enemies/"+file.trim_suffix(".remap"))
			var tuned: EnemyProfile=RoninPath.foe(profile,id)
			if tuned.warning_seconds<.3 or tuned.health_points<1: check(false,"%s on the %s path keeps a warning you can see" % [profile.id,id])
	check(guard.health_points==before,"Tuning a foe never changes the shared resource")
	progress.set_setting("assist",true)
	check(progress.path()=="traveller" and progress.settings.path=="traveller" and progress.max_health()==8,"The old relaxed route is the Traveller's path")
	progress.set_setting("path","master")
	check(progress.path()=="master" and not progress.settings.assist and progress.max_health()==4 and progress.max_breaths()==2,"Choosing the Master's path ends it")
	progress._atomic_write(QA_SETTINGS,progress.settings)
	progress.settings=progress.DEFAULT_SETTINGS.duplicate()
	progress._load_settings(QA_SETTINGS)
	check(progress.path()=="master","The path is kept with the settings")
	progress._atomic_write(QA_SETTINGS,{"assist":true,"music":.4})
	progress.settings=progress.DEFAULT_SETTINGS.duplicate()
	progress._load_settings(QA_SETTINGS)
	check(progress.path()=="traveller","Settings of an older version with the relaxed route open on the Traveller's path")
	progress._atomic_write(QA_SETTINGS,{"path":"dragon"})
	progress.settings=progress.DEFAULT_SETTINGS.duplicate()
	progress._load_settings(QA_SETTINGS)
	check(progress.path()=="ronin","An unknown path in the file is ignored")
	progress.settings=progress.DEFAULT_SETTINGS.duplicate()

func menu_checks() -> void:
	# (Test mode writes nothing by itself: this is the old journey the menu asks about.)
	progress._atomic_write(QA_SAVE,progress.payload())
	game._on_command("new")
	await frames(2)
	var page: String=texts()
	check(game.ui.mode=="path" and page.contains("Traveller") and page.contains("Ronin") and page.contains("Master") and page.count("Walk this path")==3,"A new journey begins with the choice of a path")
	check(root.gui_get_focus_owner()!=null and root.gui_get_focus_owner().text=="Walk this path","The path walked last has the focus")
	game._on_command("path_master")
	check(progress.path()=="ronin","Choosing a path changes nothing while the old journey can still be kept")
	game._on_command("back_title")
	check(game.ui.mode=="title" and progress.path()=="ronin","And going back leaves everything as it was")
	game._on_command("new")
	game._on_command("path_master")
	game._on_command("new_confirm")
	await until(func() -> bool: return game.ui.mode=="intro",120)
	check(progress.path()=="master" and game.player.health.maximum==4 and game.player.breaths==2,"The new journey is walked on the chosen path")
	game._on_command("intro_done")
	game._on_command("pause")
	game._on_command("settings_pause")
	check(texts().contains("Path:  Master"),"Settings names the path")
	game._on_command("path_next")
	check(progress.path()=="traveller" and texts().contains("Path:  Traveller") and root.gui_get_focus_owner()!=null and root.gui_get_focus_owner().text.begins_with("Path:"),"One press moves on to the next, and the cursor stays there")
	check(game.player.health.maximum==8 and game.player.breaths==5,"The seals and breaths follow at once")
	game._on_command("path_next")
	game.resume()
	check(progress.path()=="ronin" and game.player.health.maximum==5 and game.player.health.current==5 and game.player.breaths==3,"And go back again without harm")

## Whoever has finished the road is offered the next harder path; whoever has not is asked as before.
func finished_checks() -> void:
	check(RoninPath.harder("traveller")=="ronin" and RoninPath.harder("ronin")=="master" and RoninPath.harder("master").is_empty(),"After each path comes a harder one, until the last")
	check(not progress.rush_unlocked(),"(This journey is not finished yet)")
	game.ui.path_menu()
	await frames(2)
	var first: Control=root.gui_get_focus_owner()
	check(texts().contains("BEFORE THE FIRST STEP") and first!=null and first.pressed.get_connections().size()==1,"An unfinished road: the page asks as before")
	var seen: Array[float]=[]
	progress.completed=true
	for path: String in RoninPath.ORDER:
		progress.set_setting("path",path)
		game.ui.path_menu()
		await frames(2)
		seen.append(root.gui_get_focus_owner().global_position.x)
		var harder: String=RoninPath.harder(path)
		var said: String=texts()
		if harder.is_empty(): check(said.contains("BEFORE THE FIRST STEP"),"The Master has nothing harder before him")
		else: check(said.contains("%s's path is behind you" % RoninPath.info(path).name) and said.contains("%s's is waiting" % RoninPath.info(harder).name),"%s finished: the page offers the path of the %s" % [RoninPath.info(path).name,RoninPath.info(harder).name])
		check(progress.path()==path,"...and changes nothing by itself")
		game.ui.completion()
		await frames(2)
		said=texts()
		check(said.contains("THE %s'S PATH" % path.to_upper()) and said.contains("it is waiting")==(not harder.is_empty()),"The end of the road names the path of the %s" % RoninPath.info(path).name)
	check(seen[0]<seen[1] and is_equal_approx(seen[1],seen[2]),"The cursor stands on the harder path, and stays on the last one")
	progress.completed=false
	progress.set_setting("path","ronin")
	game.resume()

func change_checks() -> void:
	await ground()
	var bandit=await foe("bandit",Vector2(3620,640))
	var normal: int=bandit.health.maximum
	progress.set_setting("path","traveller")
	var soft=await foe("bandit",Vector2(3680,640))
	progress.set_setting("path","master")
	var hard=await foe("bandit",Vector2(3740,640))
	progress.set_setting("path","ronin")
	check(soft.health.maximum<normal and normal<hard.health.maximum,"A bandit stands %d, %d or %d cuts" % [soft.health.maximum,normal,hard.health.maximum])

# --- Foes -------------------------------------------------------------------------------------------
func foe_checks() -> void:
	await ground()
	var bandit=await foe("bandit",Vector2(3480,640))
	bandit.health.configure(20)
	bandit.change("rest")
	cut(bandit)
	var first: String=bandit.state
	await frames(14)
	cut(bandit)
	var second: String=bandit.state
	await frames(14)
	check(first=="hurt" and second=="hurt" and bandit.braced_left<=0,"The first cuts drive him back")
	cut(bandit)
	check(bandit.braced_left>0 and bandit.state=="windup" and bandit.health.current==17,"Then he sets his feet: the cut still wounds him, and he answers it")
	var left: float=bandit.profile.warning_seconds-bandit.clock
	check(left>=.29,"His answer is announced for %.2f s" % left)
	cut(bandit)
	check(bandit.state=="windup","Cutting on does not stop it")
	p.health.immune_left=100
	await until(func() -> bool: return bandit.state=="recover",90)
	check(bandit.braced_left<=0,"Once his blow is spent he is open again")
	cut(bandit)
	check(bandit.state=="hurt","And can be driven back once more")
	# What does stop him.
	await ground()
	bandit=await foe("bandit",Vector2(3480,640))
	bandit.health.configure(20)
	for i in 3:
		cut(bandit)
		await frames(3)
	var braced: bool=bandit.braced_left>0
	var iaido:=HitData.make(3,Vector2.RIGHT,p,true)
	iaido.guard_break=true
	bandit.health.immune_left=0
	bandit.get_node("Hurtbox").take_hit(iaido)
	check(braced and bandit.state=="stunned" and bandit.braced_left<=0,"An Iaido Strike breaks through it")
	await ground()
	bandit=await foe("bandit",Vector2(3480,640))
	bandit.health.configure(20)
	for i in 3:
		cut(bandit)
		await frames(3)
	var rising:=HitData.make(2,Vector2.RIGHT,p,true)
	rising.launch=460
	bandit.health.immune_left=0
	bandit.get_node("Hurtbox").take_hit(rising)
	await frames(3)
	check(bandit.state=="launched" and bandit.braced_left<=0 and bandit.position.y<638,"A Rising Cut takes him off his feet")
	await ground()
	bandit=await foe("bandit",Vector2(3480,640))
	bandit.health.configure(20)
	for i in 3:
		cut(bandit)
		await frames(3)
	bandit.on_parried(p)
	check(bandit.state=="stunned" and bandit.braced_left<=0,"So does a parry")
	# A ghost and an archer answer in their own way.
	await ground()
	var ghost=await foe("yurei",Vector2(3500,600))
	ghost.health.configure(20)
	ghost.fade=1.0
	cut(ghost)
	await frames(2)
	ghost.fade=1.0
	cut(ghost)
	check(ghost.state=="slip","A ghost slips away instead")
	await frames(34)
	check(ghost.position.x<p.position.x,"And comes back behind him")
	# Not on the Traveller's path.
	progress.set_setting("path","traveller")
	await ground()
	bandit=await foe("bandit",Vector2(3480,640))
	bandit.health.configure(20)
	for i in 6:
		cut(bandit)
		await frames(3)
	check(bandit.braced_left<=0 and bandit.state=="hurt","On the Traveller's path nobody sets his feet")
	progress.set_setting("path","ronin")
	# Nobody lets a kneeling man breathe in peace.
	await ground()
	bandit=await foe("bandit",Vector2(3600,640))
	bandit.change("approach")
	await frames(4)
	var plain: float=absf(bandit.velocity.x)
	p.health.current=2
	progress.skills.assign(progress.SKILL_IDS)
	on("ui_down");on("skill")
	await until(func() -> bool: return p.kneeling(),30)
	await frames(3)
	check(p.kneeling() and absf(bandit.velocity.x)>plain+20,"A foe who sees him kneel hurries (%d instead of %d px/s)" % [absf(bandit.velocity.x),plain])
	release_all()

func heavy_checks() -> void:
	await ground()
	var monk=await foe("monk",Vector2(3480,640))
	var bandit=await foe("bandit",Vector2(3820,640))
	check(monk.strike.damage==2 and bandit.strike.damage==1,"A monk's staff costs two seals, a bandit's blade one")
	bandit.free()
	monk.facing=-1
	monk.change("windup")
	p.health.immune_left=0
	var before: int=p.health.current
	await until(func() -> bool: return p.health.current<before,120)
	check(p.health.current==before-2 and p.last_blow==2,"And it does cost him two")
	progress.set_setting("path","traveller")
	await ground()
	monk=await foe("monk",Vector2(3480,640))
	check(monk.strike.damage==1,"On the Traveller's path no blow costs more than one")
	progress.set_setting("path","ronin")

func aside_checks() -> void:
	await ground()
	var bandit=await foe("bandit",Vector2(3620,640))
	bandit.health.configure(20)
	var results: Array=[]
	for i in 4:
		bandit.facing=-1
		bandit.change("approach")
		bandit.health.immune_left=0
		var blade:=HitData.make(1,Vector2.RIGHT,p,false)
		blade.thrown=true
		results.append(bandit.get_node("Hurtbox").take_hit(blade))
	check(results==[HitData.Result.BLOCKED,HitData.Result.HIT,HitData.Result.BLOCKED,HitData.Result.HIT],"A bandit who sees it coming knocks every second kunai aside")
	bandit.facing=1
	bandit.change("approach")
	bandit.health.immune_left=0
	var behind:=HitData.make(1,Vector2.RIGHT,p,false)
	behind.thrown=true
	check(bandit.get_node("Hurtbox").take_hit(behind)==HitData.Result.HIT,"Never one from behind")
	var monk=await foe("monk",Vector2(3720,640))
	monk.facing=-1
	monk.change("approach")
	var plain:=HitData.make(1,Vector2.RIGHT,p,false)
	plain.thrown=true
	var stopped: int=monk.get_node("Hurtbox").take_hit(plain)
	var sure:=HitData.make(1,Vector2.RIGHT,p,false)
	sure.thrown=true
	sure.sure=true
	check(stopped==HitData.Result.BLOCKED and monk.get_node("Hurtbox").take_hit(sure)==HitData.Result.HIT,"A mastered kunai finds its way past a raised staff")

# --- The ronin ----------------------------------------------------------------------------------------
func breath_checks() -> void:
	await ground()
	progress.skills.assign(progress.SKILL_IDS)
	p.max_ki=1000
	p.ki=1000
	p.health.current=1
	on("ui_down");on("skill")
	await until(func() -> bool: return p.breaths==0,400)
	await frames(4)
	check(p.health.current==4 and p.breaths==0 and p.fsm.state_name=="Idle","He has three breaths, and rises when they are spent")
	release_all()
	await frames(20)
	var ki: float=p.ki
	on("ui_down");on("skill")
	await frames(20)
	check(p.fsm.state_name!="Heal" and is_equal_approx(p.ki,ki) and game.ui.toast_label.text.contains("No breath left"),"Without a breath he cannot kneel, and the screen says why")
	release_all()
	check(game.ui.stamp_art.breaths==0 and game.ui.stamp_art.breaths_maximum==3,"The panel shows three flames, all out")
	for object in game.room.objects:
		if object.kind=="checkpoint": game.interact(object); break
	check(p.breaths==3 and p.health.current==p.health.maximum,"Resting at a shrine brings them all back")
	p.breaths=0
	p.reset_at(p.position)
	check(p.breaths==3,"So does rising again after a fall")
	p.max_ki=progress.max_ki()

func slam_checks() -> void:
	await ground()
	progress.skills.assign(progress.SKILL_IDS)
	# One under the blade, and one a few steps away, whom only the shaking ground reaches.
	var under=await foe("dummy",Vector2(3420,640))
	var beside=await foe("dummy",Vector2(3350,640))
	for mastered in [false,true]:
		if mastered: progress.set_flag("trial_leaf")
		for straw in [under,beside]:
			straw.health.configure(100)
			straw.regen_clock=0
		p.reset_at(Vector2(3420,440))
		p.facing=1
		on("ui_down")
		on("attack")
		await frames(2)
		off("attack")
		off("ui_down")
		await until(func() -> bool: return p.is_on_floor(),60)
		await frames(14)
		var worth: Array=[100-under.health.current,100-beside.health.current]
		if mastered: check(worth==[2,2],"Once the Trial of the Falling Leaf is won, the shockwave cuts as deep as the blade: %s" % str(worth))
		else: check(worth==[2,1],"A Falling Cut is worth two, its shockwave one, and nobody is struck by both: %s" % str(worth))
	progress.flags.erase("trial_leaf")
	p.reset_at(Vector2(3420,639))
	await frames(4)
	under.free()
	beside.free()

## A blow on the head, as the Falling Cut deals it (past a raised guard).
func from_above(target) -> void:
	var hit:=HitData.make(1,Vector2(target.facing,0),p,true)
	hit.from_above=true
	target.health.immune_left=0
	target.get_node("Hurtbox").take_hit(hit)

## Holds the ronin in the air over somebody's head until the condition is met.
func hover(target,height: float,condition: Callable,limit: int=120) -> void:
	for i in limit:
		if condition.call(): return
		p.position=target.position+Vector2(0,-height)
		p.velocity=Vector2.ZERO
		await physics_frame

func overhead_checks() -> void:
	await ground()
	var monk=await foe("monk",Vector2(3480,640))
	monk.health.configure(20)
	p.position=monk.position+Vector2(0,-100)
	from_above(monk)
	var first: String=monk.state
	await frames(3)
	p.position=monk.position+Vector2(0,-100)
	from_above(monk)
	check(first=="hurt" and monk.state=="rise_windup" and monk.rise_warning>=.4,"A monk with somebody on his head cuts straight up, %.2f s after he says so" % monk.rise_warning)
	p.health.immune_left=0
	var before: int=p.health.current
	await hover(monk,100.0,func() -> bool: return p.health.current<before or monk.state=="recover")
	check(p.health.current==before-1,"It costs whoever is still there one seal")
	await until(func() -> bool: return monk.state=="recover",60)
	check(monk.strike.damage==2,"His staff still costs two")
	# Whoever stands before him is answered the usual way.
	await ground()
	monk=await foe("monk",Vector2(3480,640))
	monk.health.configure(20)
	for i in 2:
		from_above(monk)
		await frames(2)
	check(monk.state=="windup","Nobody over his head: he strikes forward")
	await ground()
	var oni=await foe("oni_guard",Vector2(3480,640))
	oni.health.configure(20)
	p.position=oni.position+Vector2(0,-110)
	from_above(oni)
	var once: String=oni.state
	from_above(oni)
	check(once!="rise_windup" and oni.state=="rise_windup","Nothing drives an oni guard back, but every second blow on the head makes him look up")
	progress.set_setting("path","traveller")
	await ground()
	oni=await foe("oni_guard",Vector2(3480,640))
	oni.health.configure(20)
	p.position=oni.position+Vector2(0,-110)
	for i in 4: from_above(oni)
	check(oni.state!="rise_windup","On the Traveller's path nobody looks up")
	progress.set_setting("path","ronin")
	await ground()

# --- Guardians -----------------------------------------------------------------------------------------
func duel(room_id: String):
	release_all()
	await game.load_room(room_id,Vector2(530,600))
	p=game.player
	p.reset_at(Vector2(530,600))
	await frames(4)
	if paused: game.resume()
	var b=game.room.boss
	await until(func() -> bool: return b.state=="idle",400)
	return b

func hold_still(b) -> void:
	b.state="idle"
	b.resting=false
	b.clock=-10.0
	b.strike.disable()
	game.room.clear_boss_dangers()

func the_shout():
	for danger in get_nodes_in_group("boss_dangers"):
		if danger.kind=="shout" and not danger.cancelled: return danger
	return null

func strike_head(b,times: int) -> void:
	for i in times: from_above(b)
	await frames(2)

func shout_checks() -> void:
	var b=await duel("tetsu_arena")
	b.health.configure(400)
	b.position.x=900.0
	hold_still(b)
	p.position=Vector2(960,640)
	await strike_head(b,2)
	check(b.shouts==0 and the_shout()==null,"A guardian puts up with two strikes from above")
	await strike_head(b,1)
	var shout=the_shout()
	check(b.shouts==1 and shout!=null and shout.warning_seconds>=.5,"At the third it draws breath, %.2f s long" % (shout.warning_seconds if shout!=null else 0.0))
	if shout==null: return
	b.position.x=930.0
	await frames(2)
	check(absf(shout.position.x-930.0)<4.0,"The shout goes with the guardian")
	p.health.immune_left=0
	var before: int=p.health.current
	await until(func() -> bool: return shout.age>=shout.warning_seconds-.03,60)
	var waited: bool=p.health.current==before
	await until(func() -> bool: return p.health.current<before,20)
	check(waited and p.health.current==before-1,"Whoever is still near is thrown off and loses a seal")
	# Out of its reach, or through it with a dash.
	hold_still(b)
	await strike_head(b,3)
	shout=the_shout()
	p.reset_at(Vector2(b.position.x+shout.dimensions.x*.5+30.0,639))
	p.health.immune_left=0
	before=p.health.current
	await until(func() -> bool: return the_shout()==null,90)
	check(p.health.current==before,"Whoever has left the circle in time is safe")
	hold_still(b)
	p.reset_at(Vector2(b.position.x+60.0,639))
	p.facing=1
	await strike_head(b,3)
	shout=the_shout()
	p.health.immune_left=0
	before=p.health.current
	await until(func() -> bool: return shout.age>=shout.warning_seconds-.06,60)
	on("move_right");on("dash")
	await until(func() -> bool: return the_shout()==null,60)
	release_all()
	check(p.health.current==before,"So is whoever dashes as it comes")
	# Out of breath it cannot shout; and it loses its breath when its balance breaks.
	hold_still(b)
	b.state="recover"
	b.resting=true
	var shouts: int=b.shouts
	await strike_head(b,3)
	check(b.shouts==shouts and the_shout()==null,"In its opening it has no breath for that")
	b.resting=false
	b.state="idle"
	await frames(2)
	check(b.shouts==shouts+1,"But it has not forgotten")
	hold_still(b)
	await strike_head(b,3)
	b.add_stagger(b.stagger_max)
	await frames(2)
	check(b.state=="staggered" and the_shout()==null,"Brought to its knees it never gets to shout")
	hold_still(b)
	b.provocations.assign([Vector2(b.age-b.shout_memory-1.0,1.0),Vector2(b.age-b.shout_memory-.5,1.0)])
	shouts=b.shouts
	await strike_head(b,1)
	check(b.shouts==shouts,"Strikes long ago are forgotten")
	for path in [["master",2,"On the Master's path two strikes are enough"],["traveller",6,"On the Traveller's path it never shouts"]]:
		progress.set_setting("path",path[0])
		b.provocations.clear()
		hold_still(b)
		shouts=b.shouts
		await strike_head(b,path[1])
		check((b.shouts==shouts+1)==(path[0]=="master"),path[2])
	progress.set_setting("path","ronin")
	hold_still(b)

func guardian_checks() -> void:
	progress.skills.assign(progress.SKILL_IDS)
	var b=await duel("tetsu_arena")
	var points: int=b.profile.health_points
	check(b.health.maximum==points and is_equal_approx(game.ui.boss_bar.max_value,points),"The guardian's bar shows its health on this path")
	check(b.heavy("overhead") and not b.heavy("sweep"),"The iron ogre has heavy blows and ordinary ones")
	hold_still(b)
	b.position.x=700.0
	p.position.x=610.0
	p.health.immune_left=0
	b.action="overhead"
	b.state="telegraph"
	b.clock=0
	b.begin_telegraph("overhead")
	await frames(2)
	var mark=b.get_node("HeavyMark")
	check(mark.showing() and mark.visible,"A red mark hangs over it while it winds up a heavy blow")
	var before: int=p.health.current
	await until(func() -> bool: return p.health.current<before,120)
	check(p.health.current==before-2,"Which costs two seals")
	hold_still(b)
	b.action="sweep"
	b.state="telegraph"
	b.clock=0
	await frames(2)
	check(not mark.showing(),"No mark for an ordinary one")
	# A thrown blade between two attacks, and during one.
	hold_still(b)
	var blade:=HitData.make(1,Vector2.RIGHT,p,false)
	blade.thrown=true
	b.health.immune_left=0
	var idle: int=b.get_node("Hurtbox").take_hit(blade)
	b.state="recover"
	b.health.immune_left=0
	var between: int=b.get_node("Hurtbox").take_hit(blade)
	b.resting=true
	b.health.immune_left=0
	check(idle==HitData.Result.BLOCKED and between==HitData.Result.BLOCKED and b.get_node("Hurtbox").take_hit(blade)==HitData.Result.HIT,"Between its attacks it knocks a kunai aside; once it is out of breath the blade finds its mark")
	# The last stand.
	hold_still(b)
	var calm: float=b.quickness()
	b.phase=1
	b.phase_pending=1
	b.on_phase(1)
	var enraged: float=b.quickness()
	b.health.immune_left=0
	b.health.current=int(points*.25)+2
	b.health.damage(2)
	check(b.last_stand and b.quickness()<enraged and enraged<calm,"At a quarter of its health it makes a last stand and is quicker still")
	var shortest: float=9.0
	for name in b.attacks():
		b.action=name
		shortest=minf(shortest,b.current_telegraph())
	check(shortest>=.4,"Even then every warning lasts at least .4 s (%.2f)" % shortest)
	# And it finds the breath for one more attack in every string.
	p.health.immune_left=1000
	hold_still(b)
	b.string_left=0
	b.strings_begun=0
	b._choose()
	var strung: int=1
	var last: String=b.state
	for i in 3000:
		await physics_frame
		# (There is no wall for its charge here: running into one would end the string too soon.)
		if b.action=="charge": b.position.x=(b.arena_left+b.arena_right)*.5
		if b.state=="telegraph" and last!="telegraph": strung+=1
		last=b.state
		if b.resting: break
	var usual: int=b.profile.strings[(b.strings_begun-1)%b.profile.strings.size()]+b.string_extra
	check(b.resting and strung==usual+b.last_stand_extra,"Then it strings %d attacks together instead of %d" % [strung,usual])
	# It is harder to bring down twice.
	var needed: float=b.stagger_max
	hold_still(b)
	b.add_stagger(needed)
	check(b.state=="staggered" and b.stagger_max>needed,"Once brought to its knees, its balance is harder to break")
	# Kneeling in front of it.
	b=await duel("tetsu_arena")
	hold_still(b)
	p.health.current=2
	p.add_ki(1000)
	on("ui_down");on("skill")
	await until(func() -> bool: return p.kneeling(),30)
	b.clock=0
	var waited: int=0
	while b.state=="idle" and waited<90:
		waited+=1
		await physics_frame
	check(b.state=="telegraph" and waited<=14,"It does not wait while he kneels (%d frames instead of %d)" % [waited,int(b.idle_seconds*60)])
	release_all()
	# The Traveller's path.
	progress.set_setting("path","traveller")
	b=await duel("tetsu_arena")
	check(b.health.maximum<points and b.health.maximum>=points/2,"On the Traveller's path it has %d health instead of %d" % [b.health.maximum,points])
	b.health.immune_left=0
	b.health.current=5
	b.health.damage(1)
	hold_still(b)
	b.action="overhead"
	b.state="telegraph"
	b.clock=0
	await frames(2)
	check(not b.last_stand and not b.get_node("HeavyMark").showing(),"There it makes no last stand, and no blow costs more than one seal")
	progress.set_setting("path","ronin")
	hold_still(b)
	p.breaths=0
	b.health.immune_left=0
	b.health.current=1
	b.health.damage(1)
	await frames(3)
	check(p.breaths==p.breath_limit,"A guardian's fall gives him his breath back")
