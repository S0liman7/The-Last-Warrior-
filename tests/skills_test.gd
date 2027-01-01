extends SceneTree
## The fourteen skills, driven through real input actions (the Dash Slash and the Whirlwind in
## skill_combo_test as well):
## - where they are learned: ten from the stones of the first two areas, four from the guardians;
##   that none can be missed, and that older saves receive them;
## - what each one does, what it costs, and what breaks it;
## - that aiming up never opens a door in a fight, that every move cleans up after itself, and what
##   the HUD, the card and the Skills page show.
## Test mode: nothing of the player's is written.
var game
var progress
var p
var checks: int=0
var errors: int=0
const QA_SAVE:="user://qa-skills.json"
const ACTIONS: Array[String]=["move_left","move_right","jump","attack","heavy","parry","dash","skill","dash_slash","whirlwind","interact","ui_up","ui_down"]
const STONES: Array[String]=["double_jump","air_dash","falling_cut","healing_breath","rising_cut","kunai","spirit_slash","wall_jump","dash_slash","whirlwind"]

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("SKILLS PASS: ",message)
	else:
		errors+=1
		push_error("SKILLS FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func release_all() -> void:
	for action in ACTIONS: Input.action_release(action)

func on(action: String) -> void: Input.action_press(action)
func off(action: String) -> void: Input.action_release(action)

func tap(action: String,hold: int=2) -> void:
	on(action)
	await frames(hold)
	off(action)

## A technique: a direction held together with a button.
func aimed(direction: String,action: String,hold: int=2) -> void:
	on(direction)
	await tap(action,hold)
	off(direction)

func until(condition: Callable,limit: int=180) -> bool:
	for i in limit:
		if condition.call(): return true
		await physics_frame
	return condition.call()

func know(list: Array) -> void:
	progress.skills.clear()
	for id: String in list: progress.skills.append(id)

func know_all() -> void: know(progress.SKILL_IDS)

## A quiet place with solid ground: the far end of the Whispering Grove.
func ground(x: float=3420.0) -> void:
	release_all()
	if game.room_id!="bamboo_grove": await game.load_room("bamboo_grove",Vector2(x,600))
	p=game.player
	clear_foes()
	p.reset_at(Vector2(x,639))
	p.facing=1
	p.health.immune_left=0
	p.add_ki(1000)
	await frames(10)

func clear_foes() -> void:
	for enemy in get_nodes_in_group("enemies"): enemy.free()
	for blade in get_nodes_in_group("player_projectiles"): blade.free()

## A foe that stands still where it is put (its mind is switched off, its body is not).
## Everything it has lost, half points too.
func taken(enemy) -> float: return enemy.health.maximum-enemy.health.current+enemy.health.wounds

func foe(kind: String,at: Vector2,awake: bool=false):
	var enemy=game.room.spawn_enemy(kind,at)
	await frames(2)
	if not awake:
		enemy.state="rest"
		enemy.home=enemy.position
		enemy.profile=enemy.profile.duplicate()
		enemy.profile.awareness=0.0
		enemy.profile.patrol_speed=0.0
	return enemy

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session(RoninWorld.START_ROOM,RoninWorld.START_POSITION)
	p=game.player
	table_checks()
	await stone_checks()
	await missed_stone_checks()
	save_checks()
	await rising_checks()
	await falling_checks()
	await kunai_checks()
	await breath_checks()
	await shadow_checks()
	await slam_checks()
	await drift_checks()
	await frozen_checks()
	await aiming_checks()
	await timing_checks()
	await tidy_checks()
	await gate_checks()
	await menu_checks()
	release_all()
	print("SKILLS: ",checks," checks, ",errors," failures")
	DirAccess.remove_absolute(QA_SAVE)
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	quit(0 if errors==0 else 1)

# --- The table --------------------------------------------------------------------------------------
func table_checks() -> void:
	var skills=load("res://scripts/skills.gd")
	check(progress.SKILL_IDS.size()==14 and skills.TABLE.size()==14,"There are fourteen skills")
	var stones: Array=progress.SKILL_IDS.filter(func(id: String) -> bool: return skills.from_stone(id))
	check(stones==STONES and progress.SKILL_FROM_BOSS.size()==4,"Ten come from stones, four from guardians")
	var complete: bool=true
	for id: String in progress.SKILL_IDS:
		var info: Dictionary=skills.info(id)
		for key in ["name","keys","text","word"]: complete=complete and not str(info.get(key,"")).is_empty()
		complete=complete and skills.ICONS.has(id) and not game.get_node("Interface").stamp_art.costs.is_empty()
		if info.has("boss"): complete=complete and progress.SKILL_FROM_BOSS[info.boss]==id
	check(complete,"Each has a name, its buttons, a description, an icon and, from a guardian, the right one")
	# Every stone stands once, on the road, before the first guardian.
	var first: Array=skills.stones_in("forest_edge")
	var second: Array=skills.stones_in("bamboo_grove")
	check(first+second==STONES and first.size()==5,"All ten stones stand in the first two areas, five of them in the very first")
	# Nothing on the road floats: every sign, stone, shrine, traveller and door has ground under it.
	var rooms: Dictionary=RoninWorld.all_rooms()
	var floating: Array=[]
	for room_id: String in rooms:
		for object in rooms[room_id].objects:
			if object[0] in ["collectible","charm"]: continue
			if not rooms[room_id].platforms.any(func(r: Rect2) -> bool: return absf(r.position.y-object[1].y)<1 and object[1].x-14>=r.position.x and object[1].x+14<=r.end.x): floating.append(room_id+"/"+str(object[2]))
	check(floating.is_empty(),"Every sign, stone, shrine and door stands on solid ground "+str(floating))
	for id in ["ronin","ronin_young","ronin_shadow"]:
		var frames_of: SpriteFrames=load(load("res://identity/"+id+".tres").frames_path)
		var counts: Dictionary={"rising_cut":10,"falling_cut":10,"slam":12,"throw":7,"throw_sheathed":7,"throw_air":7,"throw_air_sheathed":7,"heal":8,"glide":6,"glide_sheathed":6}
		check(counts.keys().all(func(strip: String) -> bool: return frames_of.has_animation(strip) and frames_of.get_frame_count(strip)==counts[strip]),"The look "+id+" is drawn in every new move")

# --- Learning ---------------------------------------------------------------------------------------
## Walks past every stone of a room, one after the other, and out at its right edge. (That the whole
## road can be walked with only what its stones have taught him so far is checked in walk_test.)
func pass_stones(room_id: String) -> void:
	for stone: Array in game.room.data.objects.filter(func(object: Array) -> bool: return object[0]=="stone"):
		p=game.player
		p.reset_at(stone[1]-Vector2(70,1))
		on("move_right")
		await frames(34)
		release_all()
	p.reset_at(Vector2(game.room.room_size.x-150,639))
	on("move_right")
	await until(func() -> bool: return game.room_id!=room_id,240)
	release_all()
	await until(func() -> bool: return not game.busy,120)
	p=game.player

func stone_checks() -> void:
	progress.new_adventure()
	await game.load_room("forest_edge",Vector2(220,600))
	p=game.player
	clear_foes()
	p.add_ki(-1000)
	check(progress.skills.is_empty(),"A new journey begins with no skill")
	on("move_right")
	await until(func() -> bool: return progress.has_skill("double_jump"),240)
	off("move_right")
	check(progress.has_skill("double_jump") and absf(p.position.x-735)<40,"He remembers the Double Jump as he reaches the first stone")
	check(not paused and game.ui.skill_card.visible and game.ui.skill_card.skill=="double_jump","A card names it, and play goes on")
	check(is_equal_approx(p.ki,p.max_ki),"The stone fills his Spirit, to try things at once")
	await frames(20)
	check(game.ui.prompt_label.text=="Double Jump" and game.ui.prompt_label.keys.contains("{jump}"),"Beside the stone the prompt shows its buttons")
	on("jump")
	await frames(14)
	off("jump")
	await frames(3)
	var before: float=p.velocity.y
	await tap("jump")
	check(p.velocity.y<before-200,"And he can use it on the spot")
	await until(func() -> bool: return p.is_on_floor())
	await pass_stones("forest_edge")
	check(game.room_id=="bamboo_grove" and progress.skills.size()==5,"Walking through the first area teaches five skills (%s)" % ", ".join(progress.skills))
	clear_foes()
	await pass_stones("bamboo_grove")
	check(game.room_id=="kagemaru_arena" and progress.skills==STONES,"Before the first guardian he knows ten of the fourteen")
	# Leaping high over a stone teaches it just the same.
	know([])
	await game.load_room("forest_edge",Vector2(950,600))
	p=game.player
	clear_foes()
	p.position=Vector2(1040,300)
	p.velocity=Vector2(700,-100)
	on("move_right")
	await frames(9)
	off("move_right")
	check(progress.has_skill("air_dash") and p.position.y<420,"A stone also teaches him when he leaps high over it")

func missed_stone_checks() -> void:
	# However he got to the exit, nothing stays behind.
	progress.new_adventure()
	await game.load_room("forest_edge",Vector2(4180,600))
	p=game.player
	clear_foes()
	check(progress.skills.is_empty(),"Beyond the stones he has learned nothing yet")
	on("move_right")
	await until(func() -> bool: return game.room_id=="bamboo_grove",240)
	release_all()
	await until(func() -> bool: return not game.busy,120)
	check(progress.skills.size()==5,"Leaving the area gives him whatever its stones still held")
	# The guardians.
	for boss: String in progress.SKILL_FROM_BOSS:
		progress.set_flag(boss+"_defeated")
		check(progress.has_skill(progress.SKILL_FROM_BOSS[boss]),boss+" teaches "+load("res://scripts/skills.gd").title(progress.SKILL_FROM_BOSS[boss]))
	check(progress.skills.size()==5+progress.SKILL_FROM_BOSS.size(),"A guardian teaches exactly one skill")

func save_checks() -> void:
	# A save of version 2.3, in the Lantern Village: two guardians down, two of the old four skills.
	progress.new_adventure()
	var old: Dictionary=progress.payload().duplicate(true)
	old.version=5
	old.flags=["kagemaru_defeated","tetsu_oni_defeated"]
	old.skills=["air_dash","wall_jump"]
	old.visited=["forest_edge","bamboo_grove","kagemaru_arena","temple_steps","bell_court","tetsu_arena","drowned_fields","lantern_village"]
	old.checkpoints=["lantern_village"]
	old.checkpoint_room="lantern_village"
	old.checkpoint_position=[170,600]
	progress._atomic_write(QA_SAVE,old)
	check(progress.load_game(QA_SAVE) and STONES.all(func(id: String) -> bool: return progress.has_skill(id)),"An older save receives every skill of the stones he has already passed")
	check(progress.has_skill("shadow_step") and progress.has_skill("earth_breaker") and not progress.has_skill("lantern_drift") and progress.skills.size()==STONES.size()+2,"And the new skills of the guardians he has beaten, no more")
	old.flags=[]
	old.skills=[]
	old.visited=["forest_edge"]
	old.checkpoint_room="forest_edge"
	progress._atomic_write(QA_SAVE,old)
	check(progress.load_game(QA_SAVE) and progress.skills.is_empty(),"A save from the first shrine still has its stones ahead")
	old.visited=["forest_edge","bamboo_grove"]
	old.checkpoint_room="bamboo_grove"
	old.checkpoint_position=[2800,600]
	progress._atomic_write(QA_SAVE,old)
	check(progress.load_game(QA_SAVE) and progress.skills==STONES.slice(0,9),"At the grove's shrine nine stones are behind him, and one still ahead (%s)" % ", ".join(progress.skills))
	# A save of this version's first stages, from before there were the two new skills.
	old.version=6
	old.visited=["forest_edge","bamboo_grove","kagemaru_arena","temple_steps"]
	old.checkpoints=["temple_steps"]
	old.checkpoint_room="temple_steps"
	old.checkpoint_position=[170,600]
	old.flags=["kagemaru_defeated"]
	old.skills=STONES.slice(0,8)
	progress._atomic_write(QA_SAVE,old)
	check(progress.load_game(QA_SAVE) and progress.has_skill("dash_slash") and progress.has_skill("whirlwind"),"A save of version 2.8 from beyond the grove receives the Dash Slash and the Whirlwind")
	know(["double_jump","kunai"])
	var now: Dictionary=progress.payload().duplicate(true)
	check(now.version==6 and progress._atomic_write(QA_SAVE,now) and progress.load_game(QA_SAVE) and progress.has_skill("kunai"),"Saves are written as version 6 and keep the new skills")
	progress.new_adventure()

# --- Rising Cut -------------------------------------------------------------------------------------
func rising_checks() -> void:
	know([])
	await ground()
	await aimed("ui_up","attack")
	check(p.fsm.state_name=="Cut1" and p.is_on_floor(),"Before he knows it, up and attack is a plain cut")
	know(["rising_cut"])
	await ground()
	var bandit=await foe("bandit",Vector2(3482,640))
	var floor_y: float=p.position.y
	await aimed("ui_up","attack")
	check(p.fsm.state_name=="RisingCut","Up and attack is the Rising Cut")
	var top: float=floor_y
	var foe_top: float=640.0
	for i in 40:
		await physics_frame
		top=minf(top,p.position.y)
		if is_instance_valid(bandit): foe_top=minf(foe_top,bandit.position.y)
	check(is_equal_approx(taken(bandit),1.2),"It is worth 120 per cent of a cut")
	check(640.0-foe_top>95 and 640.0-foe_top<125,"The bandit is thrown %.0f px into the air, as high as he can jump" % (640.0-foe_top))
	check(floor_y-top<1.0 and p.is_on_floor(),"A tap of the button leaves him on the ground")
	# Held, it takes him along.
	await ground()
	bandit=await foe("bandit",Vector2(3482,640))
	await aimed("ui_up","attack",14)
	top=floor_y
	for i in 30:
		await physics_frame
		top=minf(top,p.position.y)
	check(floor_y-top>95 and floor_y-top<125 and not bandit.is_on_floor(),"With the button held he leaps %.0f px behind the bandit" % (floor_y-top))
	# Once in each jump.
	await ground()
	on("jump")
	await frames(14)
	off("jump")
	await frames(4)
	await aimed("ui_up","attack")
	await frames(6)
	check(p.fsm.state_name=="RisingCut" and p.velocity.y<-150,"In the air it lifts him again")
	await until(func() -> bool: return p.velocity.y>-20)
	await aimed("ui_up","attack")
	check(p.fsm.state_name=="AirCut1","But only once in each jump: the next is a plain air cut")
	await until(func() -> bool: return p.is_on_floor())
	await frames(8)
	check(p.air_rises==1,"Landing makes it ready again")
	# The whole form: rise, cut three times in the air, and a bandit with four seals is done before he lands.
	await ground()
	var victim=await foe("bandit",Vector2(3482,640))
	victim.health.configure(4)
	await aimed("ui_up","attack",14)
	for i in 3:
		await frames(8)
		await tap("attack")
	var done: bool=await until(func() -> bool: return not is_instance_valid(victim) or victim.health.dead,40)
	check(done and not p.is_on_floor(),"Rise, then three quick cuts in the air: no press is lost, and the bandit is held up until the last")
	# His armour does not help a giant either. (Guardians: launch_test.)
	await ground()
	var giant=await foe("oni_guard",Vector2(3482,640))
	await aimed("ui_up","attack")
	await frames(20)
	check(giant.health.current<giant.health.maximum and giant.launched and giant.position.y<600,"Even an armoured oni goes up")

# --- Falling Cut ------------------------------------------------------------------------------------
func falling_checks() -> void:
	know(["double_jump","air_dash"])
	await ground()
	on("jump")
	await frames(16)
	off("jump")
	await aimed("ui_down","attack")
	check(p.fsm.state_name=="AirCut1","Before he knows it, down and attack in the air is a plain cut")
	know(["double_jump","air_dash","falling_cut","rising_cut"])
	await ground()
	await aimed("ui_down","attack")
	check(p.fsm.state_name=="Cut1" and p.is_on_floor(),"On the ground, too")
	# Onto an enemy.
	await ground()
	var bandit=await foe("bandit",Vector2(3420,640))
	p.position=Vector2(3420,520)
	p.velocity=Vector2.ZERO
	await frames(2)
	await aimed("ui_down","attack")
	check(p.fsm.state_name=="FallingCut","Down and attack in the air is the Falling Cut")
	var highest: float=p.position.y
	for i in 40:
		await physics_frame
		highest=minf(highest,p.position.y)
		if p.is_on_floor(): break
	check(p.is_on_floor() and highest>505.0 and is_equal_approx(taken(bandit),2.0),"It cuts for two, and the bandit does not throw him back up")
	# Along a whole bed of spikes, he bounces unharmed.
	release_all()
	await game.load_room("forest_edge",Vector2(1600,600))
	p=game.player
	clear_foes()
	var bed: Rect2=game.room.data.spikes[0]
	var harmed: int=0
	var sprang: int=0
	var tried: int=0
	for x in range(int(bed.position.x)+2,int(bed.end.x),8):
		tried+=1
		p.reset_at(Vector2(x,500))
		p.health.immune_left=0
		await frames(3)
		p.position=Vector2(x,520)
		p.velocity=Vector2.ZERO
		await aimed("ui_down","attack")
		if await until(func() -> bool: return p.velocity.y<-300 or p.is_on_floor(),40) and p.velocity.y<-300: sprang+=1
		if p.health.current<p.health.maximum: harmed+=1
	check(harmed==0 and sprang==tried,"From every spot over the spikes he springs back unharmed (%d of %d)" % [sprang,tried])
	# They make his air moves ready again, but not the cuts of the air combo: only the ground does.
	p.reset_at(Vector2(bed.get_center().x,480))
	await frames(2)
	p.air_jumps=0
	p.air_dashes=0
	p.air_rises=0
	p.air_cuts_made=3
	await aimed("ui_down","attack")
	check(await until(func() -> bool: return p.velocity.y<-300,40) and p.air_jumps==1 and p.air_dashes==1 and p.air_rises==1 and p.air_cuts_made==3,"His second jump, air dash and Rising Cut are ready again, his air combo is not")
	p.reset_at(Vector2(bed.get_center().x,560))
	p.health.immune_left=0
	await frames(30)
	check(p.health.current<p.health.maximum,"Without the cut the spikes still hurt")
	# Onto bare ground.
	await ground()
	p.position=Vector2(3420,500)
	await frames(2)
	await aimed("ui_down","attack")
	await until(func() -> bool: return p.is_on_floor(),60)
	await frames(2)
	check(p.fsm.state_name=="FallingCut" and p.fsm.current.phase=="land","On bare ground he lands behind the blade")
	await until(func() -> bool: return p.fsm.state_name=="Idle",40)
	check(p.fsm.state_name=="Idle","And gets up at once")
	for escape: String in ["dash","jump"]:
		await ground()
		p.position=Vector2(3420,420)
		await frames(2)
		await aimed("ui_down","attack")
		await frames(9)
		await tap(escape)
		check(p.fsm.state_name==("Dash" if escape=="dash" else "Jump"),"He can break out of the drop with a "+escape)
		release_all()
		await until(func() -> bool: return p.is_on_floor(),120)

# --- Kunai ------------------------------------------------------------------------------------------
func blades() -> Array: return get_nodes_in_group("player_projectiles")

func kunai_checks() -> void:
	know(["kunai","spirit_slash"])
	await ground()
	var bandit=await foe("bandit",Vector2(3680,640))
	var before: float=p.ki
	await aimed("ui_up","skill")
	check(p.fsm.state_name=="Throw" and is_equal_approx(p.ki,before-p.kunai_ki_cost),"Up and skill throws a kunai for %d Spirit" % int(p.kunai_ki_cost))
	var hit: bool=await until(func() -> bool: return bandit.health.current<bandit.health.maximum,60)
	check(hit and bandit.health.current==bandit.health.maximum-1 and blades().is_empty(),"It strikes the first foe it meets for one, and is spent")
	await tap("skill")
	await frames(4)
	check(p.fsm.state_name=="WindBlade" and blades().size()==1,"The skill button alone is still the Wind Blade")
	# It finds a foe above him.
	await ground(3300)
	var archer=await foe("archer",Vector2(3520,470))
	archer.set_physics_process(false)
	await aimed("ui_up","skill")
	check(await until(func() -> bool: return archer.health.current<archer.health.maximum,60),"It flies up at an archer on a ledge")
	# From the air, and with nobody there.
	await ground()
	on("jump")
	await frames(12)
	off("jump")
	await aimed("ui_up","skill")
	await frames(6)
	check(blades().size()==1 and absf(blades()[0].motion.y)<1,"With nobody ahead it flies straight, from the air as well")
	# A guard turns it aside, a wall stops it.
	await ground()
	var monk=await foe("monk",Vector2(3620,640))
	monk.facing=-1
	monk.state="approach"
	monk.set_physics_process(false)
	await aimed("ui_up","skill")
	await frames(24)
	check(monk.health.current==monk.health.maximum and blades().is_empty(),"A raised staff turns it aside")
	release_all()
	await game.load_room("bamboo_grove",Vector2(1960,600))
	p=game.player
	clear_foes()
	p.reset_at(Vector2(2155,400))
	p.add_ki(100)
	await frames(2)
	p.position=Vector2(2155,430)
	p.velocity=Vector2.ZERO
	p.facing=1
	await aimed("ui_up","skill")
	await frames(12)
	check(blades().size()==1 and blades()[0].stuck_left>0 and blades()[0].position.x<2240,"It stays stuck in a wall for a moment")
	# Too little Spirit.
	await ground()
	p.add_ki(-1000)
	var denied: Array=[0]
	p.ki_short.connect(func() -> void: denied[0]+=1)
	await aimed("ui_up","skill")
	check(p.fsm.state_name!="Throw" and denied[0]==1,"Without the Spirit nothing flies, and the bar flashes")

# --- Healing Breath ---------------------------------------------------------------------------------
func breath_checks() -> void:
	know(["healing_breath","spirit_slash"])
	await ground()
	p.health.current=2
	var before: float=p.ki
	on("ui_down")
	on("skill")
	await frames(30)
	check(p.fsm.state_name=="Heal" and p.effects.breath_ratio>.3 and is_equal_approx(p.ki,before),"Down and skill: he kneels and breathes; nothing is paid yet")
	off("skill")
	off("ui_down")
	await frames(4)
	check(p.fsm.state_name=="Idle" and p.health.current==2 and is_equal_approx(p.ki,before) and p.effects.breath_ratio<0,"Letting go early costs nothing and gives nothing")
	on("ui_down")
	on("skill")
	await until(func() -> bool: return p.health.current==3,90)
	check(p.health.current==3 and is_equal_approx(p.ki,before-p.heal_ki_cost),"A whole breath gives back one seal for %d Spirit" % int(p.heal_ki_cost))
	await frames(6)
	check(p.fsm.state_name=="Idle","Then, with too little Spirit for another, he rises")
	release_all()
	# With enough Spirit he goes on breathing.
	await ground()
	p.max_ki=200
	p.add_ki(200)
	p.health.current=2
	on("ui_down")
	on("skill")
	await frames(145)
	check(p.health.current==4,"Holding on, he goes on as long as his Spirit lasts")
	release_all()
	p.max_ki=progress.max_ki()
	# A blow breaks it.
	await ground()
	p.health.current=3
	before=p.ki
	on("ui_down")
	on("skill")
	await frames(30)
	p.hurtbox.receive_hit(1,Vector2.LEFT,null,false)
	await frames(2)
	check(p.fsm.state_name=="Hurt" and p.health.current==2 and is_equal_approx(p.ki,before) and p.effects.breath_ratio<0,"A blow breaks the breath")
	release_all()
	# Whole already.
	await ground()
	before=p.ki
	on("ui_down")
	on("skill")
	await frames(70)
	check(p.health.current==p.health.maximum and is_equal_approx(p.ki,before) and p.fsm.state_name!="Heal","With every seal whole it costs nothing")
	release_all()
	# In the air the same buttons are the Wind Blade.
	await ground()
	on("jump")
	await frames(12)
	off("jump")
	await aimed("ui_down","skill")
	check(p.fsm.state_name=="WindBlade","In the air there is no kneeling down")

# --- Shadow Step ------------------------------------------------------------------------------------
func shadow_checks() -> void:
	for learned in [false,true]:
		know(["shadow_step"] if learned else [])
		await ground()
		var first=await foe("bandit",Vector2(3480,640))
		var second=await foe("bandit",Vector2(3520,640))
		await tap("dash")
		await until(func() -> bool: return p.fsm.state_name!="Dash",40)
		await frames(2)
		var lost: Array=[first.health.maximum-first.health.current,second.health.maximum-second.health.current]
		if learned: check(lost==[1,1] and p.position.x>3520,"With the Shadow Step a dash cuts everyone it passes, once each")
		else: check(lost==[0,0],"A plain dash only passes through")
	check(not p.katana.active,"The blade is away again when the dash ends")
	# A dodge is not a careless blow: a raised guard lets it pass, and a sleeping statue sleeps on.
	know(["shadow_step"])
	await ground()
	var guard=await foe("elite",Vector2(3480,640))
	guard.facing=-1
	guard.state="guard"
	guard.set_physics_process(false)
	var lion=await foe("komainu",Vector2(3530,640))
	lion.state="dormant"
	lion.set_physics_process(false)
	await tap("dash")
	await until(func() -> bool: return p.fsm.state_name!="Dash",40)
	check(guard.blocks.is_empty() and guard.health.current==guard.health.maximum and lion.state=="dormant","Dashing past a raised guard or a sleeping lion provokes neither")
	guard.state="recover"
	p.reset_at(Vector2(3420,639))
	p.facing=1
	await frames(6)
	await tap("dash")
	await until(func() -> bool: return p.fsm.state_name!="Dash",40)
	check(guard.health.current==guard.health.maximum-1,"With the guard down, the same dash cuts")
	await kurogane_guard_check()

func kurogane_guard_check() -> void:
	progress.new_adventure()
	know(["shadow_step"])
	await game.load_room("kurogane_arena",Vector2(530,600))
	p=game.player
	game.heard_dialogue.assign(RoninWorld.GUARDIANS)
	await until(func() -> bool: return is_instance_valid(game.room.boss) and game.room.boss.state=="idle",500)
	if paused: game.resume()
	await until(func() -> bool: return game.room.boss.state=="idle",500)
	var boss=game.room.boss
	boss.set_physics_process(false)
	p.reset_at(Vector2(440,639))
	p.health.immune_left=1000
	p.facing=1
	await frames(6)
	boss.position=Vector2(500,boss.position.y)
	boss.facing=-1
	boss.state="attack"
	boss.action="guard"
	boss.guard_countered=false
	await tap("dash")
	await until(func() -> bool: return p.fsm.state_name!="Dash",40)
	check(not boss.guard_countered and p.position.x>500,"Dodging through Lord Kurogane's guard does not wake his counter")
	p.reset_at(Vector2(440,639))
	p.health.immune_left=1000
	p.facing=1
	await frames(6)
	await tap("attack")
	await frames(10)
	check(boss.guard_countered,"A careless cut into it still does")
	release_all()

# --- Earth Breaker ----------------------------------------------------------------------------------
func slam_checks() -> void:
	know(["earth_breaker"])
	await ground()
	await aimed("ui_down","heavy")
	check(p.fsm.state_name=="HeavyAttack","On the ground the heavy button is the Iaido Strike")
	await until(func() -> bool: return p.fsm.state_name=="Idle",90)
	await ground()
	var left_foe=await foe("oni_guard",Vector2(3320,640))
	var right_foe=await foe("oni_guard",Vector2(3530,640))
	var far_foe=await foe("oni_guard",Vector2(3710,640))
	var from: Array=[left_foe.position.x,right_foe.position.x]
	var before: float=p.ki
	on("jump")
	await frames(14)
	off("jump")
	await aimed("ui_down","heavy")
	check(p.fsm.state_name=="GroundSlam" and is_equal_approx(p.ki,before-p.slam_ki_cost),"In the air, down and heavy is the Earth Breaker for %d Spirit" % int(p.slam_ki_cost))
	await until(func() -> bool: return p.fsm.current.get("phase")=="drop",40)
	p.health.immune_left=0
	p.hurtbox.receive_hit(1,Vector2.LEFT,null,false)
	check(p.health.current==p.health.maximum,"Nothing can strike him while he falls")
	await until(func() -> bool: return p.is_on_floor(),60)
	await frames(20)
	check(left_foe.health.current==left_foe.health.maximum-2 and right_foe.health.current==right_foe.health.maximum-2,"Further out than %d px the shockwave strikes on both sides for two, armour or not" % 80)
	check(left_foe.position.x<from[0]-8 and right_foe.position.x>from[1]+8 and left_foe.state=="stunned","And throws them outward, reeling")
	check(far_foe.health.current==far_foe.health.maximum,"It has an end")
	await until(func() -> bool: return p.fsm.state_name=="Idle",60)
	check(p.fsm.state_name=="Idle","He rises from it")
	# It does not run past the edge of the ground.
	release_all()
	await game.load_room("bamboo_grove",Vector2(2660,600))
	p=game.player
	clear_foes()
	p.reset_at(Vector2(2720,639))
	p.add_ki(100)
	await frames(6)
	on("jump")
	await frames(14)
	off("jump")
	await aimed("ui_down","heavy")
	await until(func() -> bool: return p.is_on_floor(),60)
	await frames(3)
	var waves: Array=game.room.get_children().filter(func(n: Node) -> bool: return n.get("run_time")!=null)
	check(waves.size()==1 and waves[0].right<45 and waves[0].left>140,"The wave stops where the ground stops")

# --- Lantern Drift ----------------------------------------------------------------------------------
func drift_checks() -> void:
	know(["double_jump"])
	await ground()
	await double_jump()
	on("jump")
	await frames(30)
	check(p.fsm.state_name!="Glide","Without the umbrella a third press does nothing")
	release_all()
	know(["double_jump","lantern_drift"])
	await ground()
	on("jump")
	await frames(40)
	check(p.fsm.state_name!="Glide","Holding a plain jump never opens it")
	release_all()
	await ground()
	await double_jump()
	on("jump")
	await until(func() -> bool: return p.fsm.state_name=="Glide" and p.velocity.y>0,60)
	await frames(14)
	var sink: float=p.velocity.y
	check(p.fsm.state_name=="Glide" and sink>40 and sink<100 and p.effects.lantern_lit,"Pressed again after the second jump, the umbrella opens and he sinks at %.0f px/s" % sink)
	on("move_right")
	var x: float=p.position.x
	await frames(30)
	check(p.position.x>x+80,"He steers as he drifts")
	off("jump")
	await frames(12)
	check(p.fsm.state_name=="Fall" and p.velocity.y>sink+150 and not p.effects.lantern_lit,"Letting go closes it")
	release_all()
	await until(func() -> bool: return p.is_on_floor(),120)
	# Simply holding on to the second jump opens it as well.
	await ground()
	on("jump")
	await frames(14)
	off("jump")
	await frames(3)
	on("jump")
	check(await until(func() -> bool: return p.fsm.state_name=="Glide",70),"Holding the second jump opens it by itself")
	await until(func() -> bool: return p.is_on_floor(),200)
	await frames(2)
	check(p.is_on_floor() and p.fsm.state_name in ["Idle","Run"],"And he lands softly")
	release_all()
	# Any move breaks out of it.
	know(["double_jump","lantern_drift","air_dash"])
	await ground()
	await double_jump()
	on("jump")
	await until(func() -> bool: return p.fsm.state_name=="Glide",60)
	await frames(8)
	await tap("attack")
	check(p.fsm.state_name=="AirCut1" and not p.effects.lantern_lit,"A cut breaks out of it at once")
	release_all()

func double_jump() -> void:
	on("jump")
	await frames(14)
	off("jump")
	await frames(3)
	await tap("jump",5)
	await frames(8)

# --- Frozen Cut -------------------------------------------------------------------------------------
func frozen_checks() -> void:
	know(["frozen_cut"])
	await ground()
	var giant=await foe("oni_guard",Vector2(3490,640),true)
	on("heavy")
	await frames(4)
	off("heavy")
	await until(func() -> bool: return giant.frozen_left>0,60)
	check(giant.frozen_left>1.0 and giant.state=="stunned","The Iaido Strike freezes what it cuts")
	var still: bool=true
	for i in 60:
		await physics_frame
		still=still and giant.state=="stunned" and giant.frozen_left>0
	check(still,"For more than a second it cannot move")
	await until(func() -> bool: return giant.frozen_left<=0,120)
	await frames(30)
	check(giant.state!="stunned" and not giant.health.dead,"Then the ice cracks and it fights on")
	# A guardian is not held, but its balance suffers more.
	var filled: Array=[]
	for learned in [false,true]:
		progress.new_adventure()
		know(["frozen_cut"] if learned else [])
		await game.load_room("kagemaru_arena",Vector2(530,600))
		p=game.player
		p.add_ki(100)
		var boss=game.room.boss
		await until(func() -> bool: return boss.state=="idle",400)
		p.health.immune_left=1000
		boss.set_physics_process(false)
		p.position=Vector2(boss.position.x-60,639)
		p.velocity=Vector2.ZERO
		p.facing=1
		boss.stagger=0
		on("heavy")
		await frames(4)
		off("heavy")
		await until(func() -> bool: return boss.stagger>0,60)
		filled.append(boss.stagger)
	check(filled[1]>filled[0]+10,"A guardian staggers sooner from it (%.0f instead of %.0f)" % [filled[1],filled[0]])
	release_all()

# --- Aiming -----------------------------------------------------------------------------------------
func key(code: Key,down: bool) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func aiming_checks() -> void:
	var controls=root.get_node("Controls")
	know_all()
	await ground()
	check(controls.aim_y()==0,"With nothing held he aims straight ahead")
	key(KEY_W,true)
	await frames(1)
	check(controls.aim_y()==-1,"W aims up")
	key(KEY_W,false)
	key(KEY_S,true)
	await frames(1)
	check(controls.aim_y()==1,"S aims down")
	key(KEY_S,false)
	await frames(1)
	# The stick: a clean diagonal counts, a nearly flat push does not.
	for tilt in [[.71,.71,1],[.9,.5,0],[.3,.95,1],[0.0,.3,0]]:
		Input.action_press("move_right",tilt[0])
		Input.action_press("ui_down",tilt[1])
		check(controls.aim_y()==tilt[2],"A stick at (%.2f, %.2f) aims %s" % [tilt[0],tilt[1],"down" if tilt[2] else "ahead"])
	release_all()
	# W given to another action no longer aims.
	var jump_key:=InputEventKey.new()
	jump_key.physical_keycode=KEY_W
	controls.rebind("jump",jump_key,false)
	key(KEY_W,true)
	await frames(1)
	check(controls.aim_y()==0 and controls.label("up")=="↑","W bound to another action no longer aims, and the texts say so")
	key(KEY_W,false)
	controls.use_defaults()
	await frames(2)
	# Up near a door opens it, unless a foe is close; E always does.
	await game.load_room("forest_edge",Vector2(2900,600))
	p=game.player
	clear_foes()
	p.health.immune_left=1000
	await frames(4)
	var bandit=await foe("bandit",Vector2(3040,640))
	key(KEY_W,true)
	await frames(2)
	key(KEY_W,false)
	await frames(4)
	check(game.room_id=="forest_edge" and not game.busy,"With a foe near, W belongs to the blade and does not open the dojo")
	bandit.free()
	key(KEY_W,true)
	await frames(2)
	key(KEY_W,false)
	await until(func() -> bool: return game.room_id=="dojo" and not game.busy,120)
	check(game.room_id=="dojo","Alone, W opens the door as before")
	# In the dojo the straw targets do not count as foes, and a technique lands on them.
	p=game.player
	p.reset_at(Vector2(1240,600))
	p.facing=1
	await frames(12)
	key(KEY_W,true)
	key(KEY_J,true)
	await frames(2)
	key(KEY_W,false)
	key(KEY_J,false)
	check(p.fsm.state_name=="RisingCut","Real keys, W and J, do the Rising Cut on the dojo's straw")
	await frames(40)

# --- Uneven fingers ---------------------------------------------------------------------------------
## Two keys never go down in the same instant, and a press may come a little too soon.
func late_direction(button: String,direction: String,gap: int) -> void:
	on(button)
	await frames(gap)
	on(direction)
	await frames(2)
	off(button)
	off(direction)

func timing_checks() -> void:
	know_all()
	for gap in [1,2]:
		await ground()
		await late_direction("attack","ui_up",gap)
		await frames(2)
		check(p.fsm.state_name=="RisingCut","Attack, then up %d frame%s later: still a Rising Cut" % [gap,"" if gap==1 else "s"])
		await ground()
		await late_direction("skill","ui_up",gap)
		await frames(2)
		check(p.fsm.state_name=="Throw" and is_equal_approx(p.ki,p.max_ki-p.kunai_ki_cost),"Skill, then up: a kunai at its own price, no Wind Blade")
		await ground()
		on("jump")
		await frames(18)
		off("jump")
		await late_direction("attack","ui_down",gap)
		await frames(2)
		check(p.fsm.state_name=="FallingCut","In the air, attack, then down: still a Falling Cut")
		await ground()
		on("jump")
		await frames(18)
		off("jump")
		await late_direction("heavy","ui_down",gap)
		await frames(2)
		check(p.fsm.state_name=="GroundSlam","Heavy, then down: still an Earth Breaker")
	await ground()
	p.health.current=2
	on("skill")
	await frames(2)
	on("ui_down")
	await frames(4)
	check(p.fsm.state_name=="Heal" and is_equal_approx(p.ki,p.max_ki),"Skill, then down: the Healing Breath, with nothing spent yet")
	off("skill")
	off("ui_down")
	# With Spirit for a kunai but not for a Wind Blade, the empty bar waits to hear which one he means.
	await ground()
	p.add_ki(-1000)
	p.add_ki(p.kunai_ki_cost+2)
	var denied: Array=[0]
	var count:=func() -> void: denied[0]+=1
	p.ki_short.connect(count)
	await late_direction("skill","ui_up",2)
	await frames(2)
	check(p.fsm.state_name=="Throw" and denied[0]==0,"With ten Spirit, skill then up throws the kunai without a refusal")
	await ground()
	p.add_ki(-1000)
	await tap("skill")
	await frames(12)
	p.ki_short.disconnect(count)
	check(p.fsm.state_name=="Idle" and denied[0]==1,"With none, the empty bar flashes once")
	# Much later, the direction is a new thought.
	await ground()
	await late_direction("attack","ui_up",7)
	await frames(2)
	check(p.fsm.state_name=="Cut1","Up well after the button leaves the plain cut alone")
	# A technique pressed in the last moments of a dash or a cut waits its turn, even if both keys are
	# up again by then.
	await ground()
	await tap("dash")
	await until(func() -> bool: return p.fsm.state_name=="Dash" and p.fsm.current.elapsed>p.dash_duration-.075,30)
	await aimed("ui_up","attack")
	await until(func() -> bool: return p.fsm.state_name!="Dash",20)
	await frames(1)
	check(p.fsm.state_name=="RisingCut","A Rising Cut pressed at the end of a dash comes out of it")
	await ground()
	await tap("attack")
	await until(func() -> bool: return p.fsm.current.elapsed>.2,30)
	await aimed("ui_up","skill")
	var threw: bool=await until(func() -> bool: return p.fsm.state_name=="Throw",14)
	check(threw,"A kunai pressed at the end of a cut follows it")
	# Skills flow out of a cut: pressed during the swing, a Wind Blade cuts the recovery short.
	await ground()
	await tap("attack")
	var since_cut: Array=[1]
	await frames(5)
	await tap("skill")
	since_cut[0]+=7
	await until(func() -> bool:
		since_cut[0]+=1
		return p.fsm.state_name=="WindBlade",20)
	var cut=load("res://data/katana/cut_1.tres")
	check(p.fsm.state_name=="WindBlade" and since_cut[0]<int(cut.duration()*60),"A Wind Blade follows a cut without waiting for its end (%d frames instead of %d)" % [since_cut[0],int(cut.duration()*60)])
	# Down belongs to the button it was pressed with: a cut already waiting does not steal it.
	await ground()
	p.position=Vector2(3420,330)
	p.velocity=Vector2(0,-60)
	await frames(2)
	await tap("attack")
	await frames(4)
	await tap("attack")
	await frames(2)
	await aimed("ui_down","heavy")
	var slammed: bool=await until(func() -> bool: return p.fsm.state_name in ["GroundSlam","FallingCut"],30)
	check(slammed and p.fsm.state_name=="GroundSlam","Two cuts in the air, then down and heavy: an Earth Breaker, not a Falling Cut")
	await until(func() -> bool: return p.is_on_floor(),120)
	# In the air the heavy button alone does nothing, but just before he lands it is an early Iaido.
	await ground()
	p.position=Vector2(3420,618)
	p.velocity=Vector2(0,120)
	await frames(2)
	on("heavy")
	await frames(9)
	check(p.is_on_floor() and p.fsm.state_name=="HeavyAttack","An Iaido pressed just before the ground begins on it")
	off("heavy")
	await frames(60)

# --- Cleaning up ------------------------------------------------------------------------------------
func tidy_checks() -> void:
	know_all()
	var starts: Dictionary={"RisingCut":["ui_up","attack",false],"FallingCut":["ui_down","attack",true],"Throw":["ui_up","skill",false],"Heal":["ui_down","skill",false],"GroundSlam":["ui_down","heavy",true]}
	for state: String in starts:
		for ending in ["cancel","hurt","respawn"]:
			await ground()
			p.health.current=3
			if starts[state][2]:
				p.position=Vector2(3420,360)
				p.velocity=Vector2.ZERO
				await frames(2)
			on(starts[state][0])
			on(starts[state][1])
			await frames(9)
			var began: bool=p.fsm.state_name==state
			match ending:
				"cancel": p.cancel_actions(true)
				"hurt":
					p.invulnerable_left=0
					p.health.immune_left=0
					p.health.damage(1,Vector2.LEFT)
				"respawn": p.reset_player_state(Vector2(3420,639))
			release_all()
			await frames(2)
			var clean: bool=not p.katana.active and not p.effects.ghosting and p.effects.breath_ratio<0 and not p.effects.lantern_lit and p.fsm.state_name in ["Idle","Fall","Hurt","Run"]
			check(began and clean,state+" ends cleanly on "+ending)
	# A real arrow in the middle of a swing. It strikes from inside a physics callback, where the
	# engine refuses to switch a collider directly (that would be an engine error in this run).
	# It comes from behind: one from in front he would cut out of the air (see clash_test).
	await ground()
	await aimed("ui_up","attack")
	await until(func() -> bool: return p.katana.active,20)
	p.health.current=3
	p.health.immune_left=0
	var arrow=load("res://scenes/projectile.tscn").instantiate()
	arrow.style="arrow"
	arrow.motion=Vector2(420,0)*p.facing
	arrow.position=p.position+Vector2(-34*p.facing,-34)
	game.room.add_child(arrow)
	var struck: bool=await until(func() -> bool: return p.fsm.state_name=="Hurt",20)
	await frames(2)
	check(struck and p.health.current==2 and not p.katana.active,"An arrow in his back in the middle of a Rising Cut ends the swing")
	# A fall into a pit during the slam brings him back as any fall does.
	release_all()
	await game.load_room("bamboo_grove",Vector2(700,600))
	p=game.player
	clear_foes()
	p.reset_at(Vector2(700,639))
	await frames(20)
	p.position=Vector2(985,560)
	p.add_ki(100)
	p.velocity=Vector2.ZERO
	await frames(2)
	await aimed("ui_down","heavy")
	await frames(70)
	check(p.is_on_floor() and p.health.current==p.health.maximum-1 and p.fsm.state_name in ["Idle","Hurt","Fall"],"An Earth Breaker into a pit costs a seal and brings him back")

# --- The gates of the arenas ------------------------------------------------------------------------
func gate_checks() -> void:
	progress.new_adventure()
	know_all()
	await game.load_room("kagemaru_arena",Vector2(530,600))
	p=game.player
	await until(func() -> bool: return game.room.encounter,60)
	await frames(200)
	p.health.immune_left=100000
	game.room.boss.set_physics_process(false)
	# Up the gate with everything he has: slide, kick, second jump, Rising Cut, again and again.
	var best: float=640.0
	var outside: bool=false
	var held: int=0
	for tick in 1500:
		p.health.immune_left=1000
		on("move_left")
		if p.is_on_floor(): on("jump")
		elif p.fsm.state_name=="WallSlide":
			held+=1
			on("jump") if tick%6<3 else off("jump")
		elif p.velocity.y>-60 and p.air_jumps>0: on("jump") if tick%6<3 else off("jump")
		elif p.velocity.y>-40 and p.air_rises>0:
			on("ui_up")
			on("attack") if tick%6<3 else off("attack")
		else:
			off("jump")
			off("attack")
			off("ui_up")
		await physics_frame
		best=minf(best,p.position.y)
		outside=outside or p.position.x<game.room.ARENA_LEFT-10
	release_all()
	check(held==0 and not outside and best>200,"The closed gate gives no hold: with every skill he gets %.0f px up it, and never over" % (640-best))
	# The border of a room is the same; an ordinary wall can be climbed.
	for place in [["bamboo_grove",Vector2(4860,600),"move_right",false],["bamboo_grove",Vector2(2190,500),"move_right",true]]:
		await game.load_room(place[0],place[1])
		p=game.player
		clear_foes()
		p.reset_at(place[1])
		game.transition_cooldown=1000
		p.position=place[1]+Vector2(0,-60)
		p.velocity=Vector2.ZERO
		on(place[2])
		var slid: bool=await until(func() -> bool: return p.fsm.state_name=="WallSlide",90)
		release_all()
		check(slid==place[3],"An ordinary wall gives a hold" if place[3] else "The border of a room gives no hold either")
	game.transition_cooldown=0

# --- What the player sees ---------------------------------------------------------------------------
func menu_checks() -> void:
	progress.new_adventure()
	know(["double_jump","air_dash","kunai"])
	await game.load_room("bamboo_grove",Vector2(3420,600))
	p=game.player
	clear_foes()
	await frames(4)
	game._on_command("pause")
	var button=null
	for node in game.ui.overlay.find_children("*","Button",true,false):
		if node.text.begins_with("Skills"): button=node
	check(button!=null and button.text.contains("3 / 14"),"The pause menu has a Skills button with the count")
	button.pressed.emit()
	await process_frame
	check(paused and game.ui.mode=="skills","It opens the Skills page")
	var long: Array[String]=[]
	for id: String in RoninSkills.ORDER:
		var size: Vector2=ThemeDB.fallback_font.get_multiline_string_size(RoninSkills.info(id).text,HORIZONTAL_ALIGNMENT_LEFT,464,14)
		if roundi(size.y/ThemeDB.fallback_font.get_height(14))>2: long.append(id)
	check(long.is_empty(),"What a skill does fits into the two lines of the page%s" % ("" if long.is_empty() else ", but not: "+", ".join(long)))
	var back:=InputEventAction.new()
	back.action="pause_game"
	back.pressed=true
	game.ui._input(back)
	check(game.ui.mode=="pause" and paused,"Escape leads back to the pause menu")
	game.resume()
	check(not game.ui.skill_card.visible,"No card is left on the screen")
	game.ui.show_skill("kunai")
	await frames(3)
	game.ui.toast("A line of text.",3)
	await process_frame
	await process_frame
	check(game.ui.toast_label.position.y>200,"A message waits below the card instead of under it")
	await until(func() -> bool: return not game.ui.skill_card.visible,500)
	check(not game.ui.skill_card.visible,"The card closes by itself")
	check(game.ui.stamp_art.costs.size()==7+RoninArts.ORDER.size() and float(game.ui.stamp_art.costs.kunai)==p.kunai_ki_cost,"The status panel knows what every move costs")
	var rows: Array=[]
	game._on_command("pause")
	game._on_command("controls_pause")
	for node in game.ui.overlay.find_children("*","Label",true,false): rows.append(node.text)
	check(rows.any(func(t: String) -> bool: return t.begins_with("Aim a technique")),"The controls page explains aiming")
	game.resume()
	# A new journey says so, and the message about the stones is not covered by the first shrine's.
	game.show_title()
	game._on_command("new_confirm")
	await until(func() -> bool: return game.ui.mode=="intro",120)
	game._on_command("intro_done")
	await frames(30)
	check(game.ui.toast_label.text.contains("stones") and progress.checkpoints.has("forest_edge"),"The first message of a new journey points to the stones, and the first shrine already keeps his place")
	for id in ["intro_controls","ronin_dash","dojo_forms"]:
		var lines: Array=RoninWorld.text(id).map(func(line: String) -> String: return root.get_node("Controls").expand(line))
		check(lines.all(func(line: String) -> bool: return not line.contains("{")),"Every key is named on the sign "+id)
