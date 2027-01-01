extends SceneTree
## What there is to do beside the road: the five named thieves and the letters they carried, the
## readers who still wait for them, the seals of the five trials, the little stone Jizo, travel
## between shrines, the journal and the map. (Part of the check can run on its own:
## BOT_ONLY=gonta,groom; the others are tables, seals, jizo, roads, journal, mirror and rush.)
const POSTS: Dictionary={"gonta":"bamboo_grove","gankei":"bell_court","groom":"lantern_village","shirogane":"snow_trail","jubei":"castle_gate"}
var game
var progress
var p
var quests
var world
var errors: int=0
var checks: int=0
var only: PackedStringArray=[]

func _initialize() -> void: run.call_deferred()
func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("ADVENTURE PASS: ",message)
	else: errors+=1; push_error("ADVENTURE FAIL: "+message)
func frames(n: int) -> void:
	for i in n: await physics_frame
func until(condition: Callable,limit: int=300) -> bool:
	for i in limit:
		if condition.call(): return true
		await physics_frame
	return condition.call()
func wanted(part: String) -> bool: return only.is_empty() or only.has(part)

func hit(target,damage: int,direction: Vector2,guard_break: bool=false,parryable: bool=false) -> int:
	var data:=HitData.make(damage,direction,p,parryable)
	data.guard_break=guard_break
	data.kind="cut"
	target.health.immune_left=0
	return target.get_node("Hurtbox").take_hit(data)

## The room of a champion, with nobody else about; the ronin stands `away` px to the left of him.
func visit(who: String,away: float=700.0) -> Node:
	var id: String=POSTS[who]
	await game.load_room(id,world.room(id).champion[1]-Vector2(away,40))
	game.ui.dismiss()
	p.reset_player_state(world.room(id).champion[1]-Vector2(away,40))
	p.health.immune_left=1000
	var foe=game.room.champion
	for other in get_nodes_in_group("enemies"): if other!=foe: other.free()
	for trap in game.room.traps: trap.queue_free()
	game.room.traps.clear()
	await frames(2)
	return foe

func dangers() -> Array:
	return get_nodes_in_group("boss_dangers").filter(func(d) -> bool: return not d.cancelled)

func duel(who: String) -> void:
	var info: Dictionary=quests.CHAMPIONS[who]
	var foe=await visit(who)
	check(foe!=null and foe.who==who and foe.health.maximum==int(info.health),"%s waits at his post with %d health" % [info.name,info.health])
	check(absf(foe.span.x-foe.home.x)>250 and absf(foe.span.y-foe.home.x)>250,"%s has room to fight" % info.name)
	await frames(90)
	check(not foe.engaged and not game.ui.boss_bar.visible and absf(foe.position.x-foe.home.x)<20,"%s stays where he is until somebody comes near" % info.name)
	p.position.x=foe.position.x-260
	p.facing=1
	check(await until(func() -> bool: return foe.engaged,60),"%s notices the ronin" % info.name)
	await frames(3)
	check(game.ui.boss_bar.visible and not game.ui.boss_stagger.visible and game.ui.boss_name.text.begins_with(str(info.name).to_upper()),"%s has a name and a health bar" % info.name)
	check(game.ui.boss_card.visible and game.ui.boss_card.small and not p.locked and not paused,"His name card does not stop the fight")
	for i in 40:
		p.position=Vector2(foe.position.x-200,foe.home.y-190)
		p.velocity=Vector2.ZERO
		await physics_frame
	await process_frame
	check(foe.home.y-(p.camera.get_screen_center_position().y-360.0)<game.ui.boss_name.position.y-20,"However high the ronin jumps, the bar never hides him")
	p.position=Vector2(foe.position.x-260,foe.home.y-1)
	await frames(4)
	# Every move: a harmless warning of at least .4 s, then a blow (or something on the ground).
	for name: String in foe.MOVES[who]:
		foe.greeting=0.0
		foe.wounded=bool(foe.MOVES[who][name].get("late",false))
		foe.health.current=foe.health.maximum
		foe.velocity=Vector2.ZERO
		foe.fade=1.0
		game.room.clear_boss_dangers()
		p.position=Vector2(foe.home.x-60,foe.home.y-.5)
		p.velocity=Vector2.ZERO
		foe.position=Vector2(foe.home.x+(60.0 if name in ["chain","sweep","rise","stance"] else 170.0),foe.home.y)
		await frames(2)
		foe.begin(name)
		var warn: float=foe.warning()
		var harmless: bool=true
		var clock: float=0.0
		while foe.doing=="warn" and clock<1.4:
			if foe.strike.enabled or not dangers().is_empty(): harmless=false
			clock+=1.0/60.0
			await physics_frame
		check(harmless and warn>=.4 and clock>=.38,"%s, %s: a warning of %.2f s that hurts nobody" % [who,name,warn])
		check(foe.marks_heavy() or not bool(foe.MOVES[who][name].get("heavy",false)) or foe.strike.damage==2,"%s, %s: a heavy blow costs two seals" % [who,name])
		if name=="stance":
			await until(func() -> bool: return foe.state=="guard",20)
			var before: int=foe.health.current
			check(hit(foe,1,Vector2(1,0) if foe.facing<0 else Vector2(-1,0))==HitData.Result.BLOCKED and foe.health.current==before,"The captain's stance turns a cut from the front")
			check(await until(func() -> bool: return foe.strike.enabled,60),"And he answers it at once")
		else:
			var struck: bool=false
			for i in 150:
				if foe.strike.enabled or not dangers().is_empty() or not foe.helpers.is_empty(): struck=true
				if foe.doing=="": break
				await physics_frame
			check(struck,"%s, %s: something comes of it" % [who,name])
		check(await until(func() -> bool: return foe.doing=="",200) and foe.state=="recover","%s, %s: it leaves him open" % [who,name])
		if name=="call":
			check(foe.helpers.size()==2 and foe.helpers.all(func(h) -> bool: return h.kind==foe.HELPERS[who]),"%s calls two of his own" % info.name)
			for helper in foe.helpers: helper.free()
			foe.helpers.clear()
	await second_half(foe,who)
	await rhythm(foe,who)
	# What opens him, and what does not.
	game.room.clear_boss_dangers()
	foe.wounded=false
	foe.change("recover")
	foe.open_for=5.0
	var full: int=foe.health.current
	check(hit(foe,1,Vector2(-1,0))==HitData.Result.HIT and foe.health.current==full-1 and foe.state=="recover","A cut wounds him, but he does not reel")
	foe.poise=0.0
	hit(foe,3,Vector2(-1,0),true)
	check(foe.state=="stunned","An Iaido Strike opens him")
	await until(func() -> bool: return foe.state!="stunned",120)
	hit(foe,1,Vector2(-1,0),true)
	check(foe.state!="stunned" and foe.poise>0.0,"But not twice in a row")
	foe.begin(foe.MOVES[who].keys()[0])
	await until(func() -> bool: return foe.strike.enabled,120)
	foe.on_parried(p)
	check(foe.state=="stunned" and foe.doing=="" and not foe.strike.enabled,"A parry always does")
	# Whoever runs is let go, and he gets his strength back.
	foe.health.current=int(foe.health.maximum*.5)
	p.position.x=foe.span.x-420.0 if foe.span.x>700 else foe.span.y+420.0
	check(await until(func() -> bool: return not foe.engaged,300) and not game.ui.boss_bar.visible,"He lets go of whoever runs far enough")
	await frames(40)
	check(not foe.engaged,"And does not come after him again")
	check(await until(func() -> bool: return foe.health.current==foe.health.maximum,900),"And he is rested when the ronin comes back")
	# The end of him.
	foe=await visit(who,300.0)
	await until(func() -> bool: return foe.engaged,120)
	hit(foe,int(ceil(foe.health.maximum*.5)),Vector2(-1,0))
	check(foe.wounded and not foe.health.dead,"At half his health he fights harder")
	p.ki=0.0
	p.breaths=0
	hit(foe,99,Vector2(-1,0))
	check(foe.health.dead and progress.flags.has("bounty_"+who) and not game.ui.boss_bar.visible,"%s falls for good" % info.name)
	check(p.breaths==p.breath_limit and p.ki==p.max_ki,"The ronin gets his breath back")
	check(await until(func() -> bool: return game.ui.mode=="dialog",400) and game.ui.pages[0]==str(quests.LETTERS[info.letter].letter[0]),"The letter he stole is read out")
	check(game.ui.pages[-1].contains(quests.LETTERS[info.letter].where),"And it says whose it is, and where they wait")
	game._on_command("resume")
	await frames(2)
	foe=await visit(who)
	check(foe==null,"%s does not come back" % info.name)
	await deliver(info.letter)

## In the second half of the fight each of them has more to show: the move, and how often its blade comes
## before and after he has been wounded.
const SECOND_HALF: Dictionary={"gonta":["leap",1,2],"gankei":["palm",1,2],"groom":["vanish",1,2],"shirogane":["pounce",2,3],"jubei":["iai",1,2]}
func second_half(foe,who: String) -> void:
	var own: Array=SECOND_HALF[who]
	for hurt: bool in [false,true]:
		game.room.clear_boss_dangers()
		p.health.immune_left=1000
		p.position=Vector2(foe.home.x-110.0,foe.home.y-.5)
		p.velocity=Vector2.ZERO
		foe.position=Vector2(foe.home.x+60.0,foe.home.y)
		foe.velocity=Vector2.ZERO
		foe.wounded=hurt
		foe.begin(own[0])
		var blows: int=0
		var out: bool=false
		for i in 420:
			if foe.strike.enabled and not out: blows+=1
			out=foe.strike.enabled
			if foe.doing=="": break
			await physics_frame
		check(blows==own[2 if hurt else 1],"%s, %s: %d blows in the %s half" % [who,own[0],blows,"second" if hurt else "first"])
	foe.wounded=false

## Lets him fight on his own: how many moves he strings together before he stands open, and for how long.
func rhythm(foe,who: String) -> void:
	var due: Array=foe.STRINGS[who]
	for path in ["ronin","traveller"]:
		progress.set_setting("path",path)
		game.room.clear_boss_dangers()
		foe.wounded=false
		foe.health.current=foe.health.maximum
		foe.history.clear()
		foe.string_left=0
		foe.strings_begun=0
		foe.doing=""
		foe.move=""
		foe.change("approach")
		p.health.immune_left=1000
		var strung: Array=[]
		var count: int=0
		var brief: bool=true
		var before: String=""
		var paused_at: float=0.0
		for i in 2400:
			p.position=Vector2(foe.position.x-(90.0 if foe.position.x>foe.span.x+140.0 else -90.0),foe.home.y-.5) if foe.doing=="" else p.position
			await physics_frame
			if foe.doing=="warn" and before!="warn":
				if count>0 and (foe.age-paused_at>.75 or not foe.linked): brief=false
				count+=1
			if foe.doing=="" and before!="":
				paused_at=foe.age
				if foe.string_left==0:
					strung.append(count)
					count=0
					if strung.size()==due.size(): break
			before=foe.doing
		var wanted: Array=due if path=="ronin" else due.map(func(_n: int) -> int: return 1)
		check(strung==wanted and brief,"%s strings %s moves together on the %s path, with only a breath between them" % [who,str(strung),path.capitalize()])
		check(foe.state=="recover" and foe.open_for>.3,"...and then he stands open for %.2f s" % foe.open_for)
	progress.set_setting("path","ronin")

func deliver(person: String) -> void:
	var letter: Dictionary=quests.LETTERS[person]
	var home: String=""
	var at:=Vector2.ZERO
	for id: String in world.ROOM_IDS:
		for object in world.room(id).objects:
			if object[0]=="npc" and object[2]==person: home=id; at=object[1]
	check(home!="" and world.room(home).name==letter.where,"%s waits where the letter says: %s" % [letter.name,letter.where])
	await game.load_room(home,at-Vector2(40,40))
	p.reset_player_state(at-Vector2(40,40))
	for other in get_nodes_in_group("enemies"): other.free()
	await frames(3)
	var reader=game.room.objects.filter(func(o) -> bool: return o.kind=="npc" and o.id==person)[0]
	check(reader.prompt()=="Give the letter" and game.ui.prompt_label.text=="Give the letter","The letter can be handed over")
	var before: Array=[progress.max_health(),progress.max_ki(),progress.max_breaths()]
	game.interact(reader)
	check(game.ui.mode=="dialog" and game.ui.pages[0]==str(letter.thanks[0]) and progress.flags.has("delivered_"+person),"%s reads it" % letter.name)
	game._on_command("resume")
	await frames(2)
	var after: Array=[progress.max_health(),progress.max_ki(),progress.max_breaths()]
	var gain: Array=[int(letter.gift=="seal"),25.0 if letter.gift=="ki" else 0.0,int(letter.gift=="breath")]
	check(after[0]==before[0]+gain[0] and is_equal_approx(after[1],before[1]+gain[1]) and after[2]==before[2]+gain[2],"And gives him something for the road (%s)" % letter.gift)
	check(p.health.maximum==after[0] and is_equal_approx(p.max_ki,after[1]) and p.breath_limit==after[2],"He carries it at once")
	check(game.ui.banner.text==quests.gift_text(letter.gift)[0],"A banner says what it is")
	check(reader.prompt()=="Speak","The letter is handed over once")
	game.interact(reader)
	check(game.ui.mode=="dialog" and game.ui.pages[0]!=str(letter.thanks[0]) or game.ui.pages[1]!=str(letter.thanks[1]),"After that they talk about something else")
	game._on_command("resume")

## The tables agree with the rooms.
func tables() -> void:
	for who: String in quests.CHAMPIONS:
		var info: Dictionary=quests.CHAMPIONS[who]
		var room: Dictionary=world.room(POSTS[who])
		check(room.get("champion",[])[0]==who and room.region==info.region,"%s stands in %s" % [info.name,room.name])
		check(quests.thief(info.letter)==who and quests.LETTERS[info.letter].letter.size()>=3 and quests.LETTERS[info.letter].thanks.size()>=3,"His letter has a text and an answer")
	check(quests.LETTER_ORDER.size()==5 and quests.LETTERS.size()==5 and quests.CHAMPIONS.size()==5,"Five thieves, five letters")
	var kinds: Array=quests.LETTERS.values().map(func(l: Dictionary) -> String: return l.gift)
	check(kinds.count("breath")==2 and kinds.count("ki")==2 and kinds.count("seal")==1,"Two breaths, two prayer cords, one seal")

func thing(kind: String,id: String=""):
	for object in game.room.objects:
		if object.kind==kind and (id=="" or object.id==id): return object
	return null

## A fresh journey that stands in one room, with nobody else about.
func arrive(room: String,at: Vector2) -> void:
	await game.load_room(room,at)
	game.ui.dismiss()
	paused=false
	p.reset_player_state(at)
	p.health.immune_left=1000
	for other in get_nodes_in_group("enemies"): other.free()
	for trap in game.room.traps: trap.queue_free()
	game.room.traps.clear()
	await frames(3)

func fresh() -> void:
	progress.new_adventure()
	await game.begin_session("forest_edge",Vector2(170,600))
	p=game.player

## The five seal stones: each masters one technique, fills him up, and can be read again.
func seals() -> void:
	await fresh()
	progress.skills.assign(progress.SKILL_IDS)
	for index in quests.TRIAL_ORDER.size():
		var trial: String=quests.TRIAL_ORDER[index]
		var info: Dictionary=quests.TRIALS[trial]
		var spot: Vector2=Vector2.ZERO
		for object in world.room(info.room).objects: if object[0]=="seal": spot=object[1]
		await arrive(info.room,spot+Vector2(-50,-1))
		p.health.current=1
		p.breaths=0
		p.ki=0.0
		check(not quests.mastered(progress,info.skill) and not quests.mirror_open(progress),"%s: nothing is mastered before the stone" % info.name)
		var stone=thing("seal",trial)
		check(stone!=null and stone.prompt()=="Take the seal" and game.room.nearest_object(p.position)==stone,"%s: its stone can be used" % info.name)
		game.interact(stone)
		check(progress.flags.has("trial_"+trial) and quests.seals(progress)==index+1 and quests.mastered(progress,info.skill),"%s: the seal is his, and its technique mastered" % info.name)
		check(p.health.current==p.health.maximum and p.breaths==p.breath_limit and p.ki==p.max_ki,"%s: he leaves it as good as new" % info.name)
		check(game.ui.banner.text==info.seal and game.ui.toast_label.text==info.gain,"%s: a banner says what it gives" % info.name)
		check(quests.mirror_open(progress)==(index==4),"The mirror stirs with the fifth seal, not before")
		await frames(4)
		if index<4:
			game.interact(stone)
			check(game.ui.mode=="dialog" and game.ui.pages[1].contains(info.gain),"%s: the stone can be read again" % info.name)
			game._on_command("resume")
			await frames(2)
	check(await until(func() -> bool: return game.ui.mode=="dialog",480) and game.ui.pages[0]==world.text("mirror_wakes")[0],"After the fifth, something far behind him answers")
	game._on_command("resume")

## Fifteen Jizo, three in each land.
func jizo() -> void:
	await fresh()
	var found: Array=[]
	for id: String in world.ROOM_IDS:
		for object in world.room(id).objects:
			if object[0]=="jizo": found.append([id,object[1],object[2],world.room(id).region])
	check(found.size()==quests.JIZO_COUNT and quests.JIZO_WORDS.size()==quests.JIZO_COUNT,"Fifteen Jizo stand along the road, and each has a proverb")
	check(range(5).all(func(land: int) -> bool: return found.filter(func(one: Array) -> bool: return one[3]==land).size()==3),"Three in every land")
	found.sort_custom(func(a: Array,b: Array) -> bool: return int(a[2].trim_prefix("jizo_"))<int(b[2].trim_prefix("jizo_")))
	for index in found.size():
		if index not in [0,4,9,14]:
			progress.set_flag(found[index][2])
			continue
		await arrive(found[index][0],found[index][1]+Vector2(-40,-1))
		p.health.current=1
		p.breaths=0
		p.ki=0.0
		var before: Array=[progress.max_health(),progress.max_ki(),progress.max_breaths()]
		var statue=thing("jizo",found[index][2])
		check(game.room.nearest_object(p.position)==statue,"Jizo %d can be reached" % (index+1))
		game.interact(statue)
		var after: Array=[progress.max_health(),progress.max_ki(),progress.max_breaths()]
		check(progress.flags.has(statue.id) and quests.jizo(progress)==index+1,"Jizo %d has been greeted" % (index+1))
		check(p.health.current>=before[0] and p.breaths==p.breath_limit and p.ki>=before[1],"And the ronin is as good as new")
		var gain: Array={4:[0,0.0,1],9:[0,25.0,0],14:[1,0.0,0]}.get(index,[0,0.0,0])
		check(after[0]-before[0]==gain[0] and is_equal_approx(after[1]-before[1],gain[1]) and after[2]-before[2]==gain[2],"%d of them give what the journal promises" % (index+1))
		if index==0:
			check(game.ui.mode=="dialog" and game.ui.pages[0]==world.text("jizo_first")[0],"The first one is explained")
			game._on_command("resume")
			await frames(2)
			p.health.current=2
			game.interact(statue)
			check(p.health.current==2 and game.ui.toast_label.text.contains(quests.jizo_words("jizo_1")) and quests.jizo(progress)==1,"A second bow gets a proverb, and no healing")
		else: check(game.ui.banner.text==quests.jizo_gift(index+1)[0],"A banner says so")

## From a shrine where he has just rested he can walk to every other shrine he knows.
func roads() -> void:
	await fresh()
	await arrive("forest_edge",world.CHECKPOINTS.forest_edge+Vector2(0,39))
	var shrine=thing("checkpoint")
	game.interact(shrine)
	await frames(3)
	check(shrine.prompt()=="Rest at the shrine · heal and save" and not game.ui.mode=="travel","With only one shrine there is nowhere to go")
	for id in ["bamboo_grove","kagemaru_arena","trial_leaf"]:
		progress.visit(id)
		progress.activate_checkpoint(id,world.CHECKPOINTS[id])
	await arrive("bamboo_grove",world.CHECKPOINTS.bamboo_grove+Vector2(0,39))
	shrine=thing("checkpoint")
	check(shrine.prompt()!="Travel to another shrine","Before he has rested the shrine is only a shrine")
	p.health.current=1
	game.interact(shrine)
	await frames(3)
	check(p.health.current==p.health.maximum and shrine.prompt()=="Travel to another shrine" and game.ui.prompt_label.text=="Travel to another shrine","Rested, the same button opens the old roads")
	p.health.current-=1
	await frames(3)
	check(shrine.prompt()!="Travel to another shrine","Not while he is hurt")
	p.health.current=p.health.maximum
	var foe=game.room.spawn_enemy("bandit",p.position+Vector2(200,0))
	foe.state="idle"
	await frames(3)
	check(shrine.prompt()!="Travel to another shrine","Not with a bandit beside him")
	foe.free()
	await frames(3)
	game.interact(shrine)
	check(game.ui.mode=="travel" and paused,"The page of the old roads opens")
	var card: Node=game.ui.overlay.find_child("Shrine_forest_edge",true,false)
	check(card is Button and game.ui.overlay.find_child("Shrine_kagemaru_arena",true,false)!=null,"Every shrine he knows is a place to go")
	check(game.ui.overlay.find_child("Shrine_trial_leaf",true,false)==null and game.ui.overlay.find_child("Shrine_bell_court",true,false)==null,"Trials and unknown shrines are not")
	game._on_command("resume")
	await frames(3)
	check(not paused and game.room_id=="bamboo_grove","He can stay where he is")
	game._on_command("travel:kagemaru_arena")
	await frames(10)
	check(game.room_id=="bamboo_grove","Nothing moves him while the page is closed")
	p.position.x+=300.0
	await frames(3)
	p.position.x-=300.0
	await frames(3)
	check(shrine.prompt()!="Travel to another shrine","Walking away closes the roads until he rests again")
	game.interact(shrine)
	await frames(2)
	game.interact(shrine)
	card=game.ui.overlay.find_child("Shrine_forest_edge",true,false)
	card.pressed.emit()
	check(await until(func() -> bool: return game.room_id=="forest_edge" and not game.busy,200),"He walks the old road to the Forest Edge")
	check(p.position.distance_to(world.CHECKPOINTS.forest_edge)<60 and progress.checkpoint_room=="forest_edge" and not paused and game.ui.mode=="none","And stands at its shrine, which keeps his place")
	check(not game.ui.toast_label.text.contains("travel"),"The old hint is gone")

## The journal and the map say the same as the save.
func journal() -> void:
	await fresh()
	game._on_command("pause")
	check(game.ui.mode=="pause","The pause menu is open")
	game._on_command("journal")
	check(game.ui.mode=="journal" and paused,"The journal opens from it")
	game._on_command(game.ui.journal_back)
	check(game.ui.mode=="pause","And goes back to it")
	game._on_command("resume")
	game._on_command("map")
	check(game.ui.mode=="map","The map opens")
	game._on_command("journal_map")
	check(game.ui.mode=="journal","The journal opens from the map")
	game._on_command(game.ui.journal_back)
	check(game.ui.mode=="map","And goes back to the map")
	game._on_command("resume")
	await frames(2)
	check(not paused and game.ui.mode=="none","And back to the road")
	# What the map marks: hollow, then filled; a reader only once his letter has been found.
	var edge: Dictionary=world.room("forest_edge")
	var grove: Dictionary=world.room("bamboo_grove")
	check(quests.marks(progress,edge).filter(func(m: Array) -> bool: return m[0]=="letter").is_empty(),"Nobody waits for a letter that has not been found")
	check(quests.marks(progress,grove).has(["champion",false]) and quests.marks(progress,grove).has(["trial",false]),"The grove holds a thief and a trial")
	progress.set_flag("bounty_gonta")
	check(quests.marks(progress,edge).has(["letter",false]) and quests.open_here(progress,edge).contains("somebody waits for a letter"),"With the letter, its reader is marked")
	progress.set_flag("delivered_woodcutter")
	progress.set_flag("trial_leaf")
	check(quests.marks(progress,edge).has(["letter",true]) and quests.marks(progress,grove).has(["champion",true]) and quests.marks(progress,grove).has(["trial",true]),"Done things are filled in")
	for id in ["jizo_1","jizo_2","jizo_3","bunbuku_defeated"]: progress.set_flag(id)
	check(quests.open_here(progress,grove)=="nothing left undone here","And a finished room says so")
	for id: String in world.ROOM_IDS: progress.visit(id)
	var view=load("res://ui/map_view.gd").new()
	check(world.ROOM_IDS.filter(func(id: String) -> bool: return not view.on_map(id)).all(func(id: String) -> bool: return world.room(id).has("trial") or world.room(id).has("unmapped")),"Every place but the hidden ones is on the map")
	var cells: Dictionary={}
	for id: String in world.ROOM_IDS: if view.on_map(id): cells[world.room(id).map]=true
	check(cells.size()==world.ROOM_IDS.filter(func(id: String) -> bool: return view.on_map(id)).size(),"And no two of them share a cell")
	view.free()

## The black mirror in the dojo, the hall behind it, and who waits there.
func mirror() -> void:
	await fresh()
	progress.skills.assign(progress.SKILL_IDS)
	await arrive("dojo",Vector2(1840,639))
	var glass=thing("mirror")
	check(glass!=null and game.room.nearest_object(p.position)==glass and glass.prompt()=="Look into the mirror","A black mirror hangs in the dojo")
	var said: Array=[]
	for count in 5:
		if count>0: progress.set_flag("trial_"+quests.TRIAL_ORDER[count-1])
		game.interact(glass)
		check(game.ui.mode=="dialog" and game.room_id=="dojo" and not said.has(game.ui.pages[2]),"With %d seals it stays dark, and says so" % count)
		said.append(game.ui.pages[2])
		game._on_command("resume")
		await frames(2)
	progress.set_flag("trial_"+quests.TRIAL_ORDER[4])
	check(glass.prompt()=="Step through the mirror","With the fifth it opens")
	game.interact(glass)
	check(await until(func() -> bool: return game.room_id=="mirror_hall" and not game.busy,240),"He steps through")
	await frames(20)
	check(p.is_on_floor() and absf(p.position.x-world.CHECKPOINTS.mirror_hall.x)<30 and progress.checkpoint_room=="mirror_hall","The shrine on the other side keeps his place")
	check(get_nodes_in_group("enemies").is_empty() and game.room.boss.state=="dormant","Nobody moves until he does")
	# Water that shows the two of them as each other.
	var lake=game.room.get_children().filter(func(n) -> bool: return n.has_method("figures"))
	check(lake.size()==1 and lake[0].figures().size()==2,"Two figures stand on the lake, and two in it")
	if lake.size()==1:
		var seen: Array=lake[0].figures()
		check(seen[0][2].resource_path.contains("shadow") and seen[1][2]==p.visual.sprite_frames,"Each of them is mirrored as the other")
	# It is on no map and no road.
	check(not game.known_shrines().has("mirror_hall"),"Nobody travels there from another shrine")
	# There and back.
	var back=thing("door","mirror_return")
	game.interact(back)
	check(await until(func() -> bool: return game.room_id=="dojo" and not game.busy,240) and absf(p.position.x-1810.0)<30,"The frame leads back to the dojo")
	game.interact(thing("mirror"))
	await until(func() -> bool: return game.room_id=="mirror_hall" and not game.busy,240)
	# The words, then the duel.
	p.reset_player_state(Vector2(500,639))
	check(await until(func() -> bool: return game.ui.mode=="dialog",90) and game.ui.pages==world.text("kage_words"),"His shadow speaks first")
	game._on_command("resume")
	var b=game.room.boss
	check(await until(func() -> bool: return b.active,400) and game.room.arena_gates.size()==2,"Then the duel begins")
	p.health.immune_left=1000
	# He learns: what the ronin used last is what comes back.
	b.state="idle"
	b.clock=-10.0
	for pair: Array in [["Dash","step"],["Throw","kunai"],["WindBlade","spirit"],["DashSlash","step"],["Whirlwind","combo"],["RisingCut","rising"],["FallingCut","falling"],["HeavyAttack","iai"]]:
		b.echo=""
		var plain: float=b.attack_weight(pair[1],200.0)
		p.fsm.change(pair[0])
		b._learn(.016)
		check(b.echo==pair[1] and b.attack_weight(pair[1],200.0)>plain*1.5,"%s: he watches, and answers with %s" % [pair[0],pair[1]])
		p.reset_player_state(Vector2(500,639))
		p.health.immune_left=1000
	# The win: his shadow goes home.
	var worn: String=progress.current_skin()
	b.health.immune_left=0
	b.health.damage(b.health.current)
	check(progress.flags.has("kage_defeated"),"The duel is won and remembered")
	check(await until(func() -> bool: return game.ui.mode=="dialog",400) and game.ui.pages==world.text("kage_after"),"The shadow says what it came to say")
	game._on_command("resume")
	await frames(3)
	check(game.ui.banner.text.begins_with("DAWN RONIN") and progress.skin_unlocked("ronin_dawn") and progress.current_skin()==worn,"A new look is his, to wear when he wants")
	lake=game.room.get_children().filter(func(n) -> bool: return n.has_method("figures"))
	check(lake.size()==1 and lake[0].figures()[0][2]==p.visual.sprite_frames,"And the water shows him as he is")
	check(not game.room.palette.is_empty() and progress.payload().flags.has("kage_defeated"),"It is in the save")
	await arrive("dojo",Vector2(1840,639))
	glass=thing("mirror")
	check(glass.prompt()=="Look into the mirror","Afterwards the mirror is only a mirror")
	game.interact(glass)
	check(game.ui.mode=="dialog" and game.room_id=="dojo" and game.ui.pages[1].contains("An old man"),"...with an old man in it")
	game._on_command("resume")

## In the boss rush nothing can be used: a shrine would heal him between two blows.
func rush() -> void:
	await fresh()
	progress.completed=true
	progress.set_flag("kurogane_defeated")
	await game.begin_boss_rush()
	await until(func() -> bool: return game.playing and not game.busy,240)
	check(game.rush_active,"The boss rush is on")
	p=game.player
	var shrine=thing("checkpoint")
	p.reset_player_state(shrine.position+Vector2(0,-1))
	await frames(4)
	p.health.current=1
	var press:=InputEventAction.new()
	press.action="interact"
	press.pressed=true
	Input.parse_input_event(press)
	await frames(4)
	check(p.health.current==1 and game.ui.prompt_label.text=="" and game.ui.mode!="travel","A shrine does nothing in the boss rush")
	var release:=InputEventAction.new()
	release.action="interact"
	Input.parse_input_event(release)
	game.end_boss_rush()

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	only=OS.get_environment("BOT_ONLY").split(",",false)
	quests=load("res://scripts/world/ronin_quests.gd")
	world=load("res://scripts/world/ronin_world.gd")
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("forest_edge",Vector2(170,600))
	p=game.player
	if wanted("tables"): tables()
	for who: String in POSTS:
		if wanted(who): await duel(who)
	if wanted("seals"): await seals()
	if wanted("jizo"): await jizo()
	if wanted("roads"): await roads()
	if wanted("journal"): await journal()
	if wanted("mirror"): await mirror()
	if wanted("rush"): await rush()
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("ADVENTURE: %d checks, %d failures" % [checks,errors])
	quit(0 if errors==0 else 1)
