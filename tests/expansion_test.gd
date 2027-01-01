extends SceneTree
## The side areas of version 2.1: passages in and out, the two hidden entrances, cracked walls
## and the omamori charms behind them, the side-area characters before and after their
## mini-boss, the mini-bosses' rewards, the living scenery, the map, and that all of it is kept
## in the save. QA save path only.
const QA_SAVE:="user://qa-expansion.json"
## [main room, door, path room, return door, den, mini-boss, charm, character, alcove wall]
const SIDE_AREAS: Array=[
	["bamboo_grove","spider_hollow","spider_hollow","hollow_return","spider_nest","jorogumo","charm_bamboo","kaede","hollow_niche"],
	["bell_court","tengu_path","tengu_ascent","ascent_return","tengu_perch","karasu_tengu","charm_temple","ichiro","ascent_niche"],
	["drowned_fields","kappa_marsh","reed_marsh","marsh_return","kappa_pool","kappa","charm_swamp","taro","marsh_niche"],
	["glacier_cliffs","wind_gorge","wind_gorge","gorge_return","weasel_den","kamaitachi","charm_snow","hana","gorge_niche"],
	["castle_gate","storehouse","smoldering_store","store_return","wheel_yard","wanyudo","charm_castle","genzo","store_niche"]]
var game
var progress
var checks: int=0
var errors: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("EXPANSION PASS: ",message)
	else:
		errors+=1
		push_error("EXPANSION FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func quiet() -> void:
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	game.player.health.immune_left=100000

func find_object(kind: String,id: String):
	for item in game.room.objects:
		if is_instance_valid(item) and item.kind==kind and item.id==id: return item
	return null

func find_wall(id: String):
	for wall in get_nodes_in_group("breakable_walls"):
		if wall.id==id and not wall.is_queued_for_deletion(): return wall
	return null

func strike(wall,guard_break: bool=false) -> void:
	var hit:=HitData.make(1,Vector2(1,0),game.player,true)
	hit.guard_break=guard_break
	hit.kind="cut"
	wall.health.immune_left=0
	wall.get_node("Hurtbox").take_hit(hit)

func talk(id: String) -> Array:
	var npc=find_object("npc",id)
	if npc==null: return []
	game.interact(npc)
	var pages: Array=game.ui.pages.duplicate()
	game.resume()
	return pages

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	for skill in progress.SKILL_IDS: progress.unlock_skill(skill)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("forest_edge",Vector2(400,600))
	check(RoninWorld.ROOM_IDS.size()==43 and RoninWorld.NIGHT_ROOMS.size()==10 and RoninWorld.MINI_BOSSES.size()==5 and RoninWorld.CHARMS.size()==5,"Ten side-area rooms, five trials, the hall behind the mirror, the ten arenas of the night parade, five mini-bosses and five charms are part of the road")
	var base_seals: int=progress.max_health()
	for area in SIDE_AREAS:
		await side_area(area)
	check(progress.max_health()==base_seals+3 and is_equal_approx(progress.max_ki(),150.0),"The five rewards: three more health seals and a Spirit bar of 150")
	check(game.player.health.maximum==progress.max_health() and is_equal_approx(game.player.max_ki,150.0),"The ronin carries the rewards")
	check(progress.charms()==5,"All five omamori charms are found")
	# Charms add Spirit to every cut that lands.
	await game.load_room("dojo",Vector2(900,600))
	quiet()
	var dummy=game.room.spawn_enemy("dummy",Vector2(960,640))
	await frames(4)
	game.player.position=Vector2(905,639)
	game.player.facing=1
	game.player.ki=0
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(20)
	check(is_equal_approx(game.player.ki,game.player.ki_per_hit+5),"With five charms, a landed cut gives %d Spirit (got %.0f)" % [int(game.player.ki_per_hit)+5,game.player.ki])
	if is_instance_valid(dummy): dummy.queue_free()
	# The living scenery: birds take off when the ronin comes near.
	await game.load_room("forest_edge",Vector2(150,600))
	quiet()
	var life=game.room.get_children().filter(func(n) -> bool: return n.is_in_group("ambient_life"))
	check(life.size()==1 and life[0].critters.any(func(c) -> bool: return c.kind=="sparrow") and life[0].critters.any(func(c) -> bool: return c.kind=="firefly"),"The forest has sparrows and fireflies")
	if life.size()==1:
		var bird=life[0].critters.filter(func(c) -> bool: return c.kind=="sparrow")[0]
		game.player.position=bird.at+Vector2(-60,-2)
		await frames(10)
		check(bird.state=="fly","A sparrow takes off when the ronin comes near")
	await game.load_room("drowned_fields",Vector2(150,600))
	var swamp=game.room.get_children().filter(func(n) -> bool: return n.is_in_group("ambient_life"))
	check(swamp.size()==1 and swamp[0].critters.any(func(c) -> bool: return c.kind=="foxfire") and swamp[0].critters.any(func(c) -> bool: return c.kind=="frog"),"The swamp has foxfire and frogs")
	# The map draws the side areas and their passages.
	game._on_command("map")
	await process_frame
	check(paused and game.ui.mode=="map" and game.ui.overlay.find_children("*","Label",true,false).any(func(n) -> bool: return n.text.contains("OMAMORI  5 / 12") and n.text.contains("MINI-BOSSES  5 / 5")),"The map counts omamori and mini-bosses")
	game.resume()
	# Everything survives a save and a reload.
	progress._atomic_write(QA_SAVE,progress.payload())
	progress.new_adventure()
	check(progress.charms()==0 and progress.max_health()==base_seals,"A new journey starts without charms or rewards")
	check(progress.load_game(QA_SAVE),"The save with the side areas loads")
	check(progress.charms()==5 and progress.max_health()==base_seals+3 and RoninWorld.MINI_BOSSES.all(func(id: String) -> bool: return progress.flags.has(id+"_defeated")),"Charms, mini-boss victories and rewards are kept in the save")
	await game.load_room("spider_hollow",Vector2(220,600))
	check(find_wall("hollow_niche")==null and not find_object("charm","charm_bamboo").visible,"A broken wall stays broken and a taken charm stays taken")
	await game.load_room("bamboo_grove",Vector2(2300,600))
	check(find_wall("hollow_fence")==null and find_object("door","spider_hollow")!=null,"The hidden passage stays open")
	DirAccess.remove_absolute(QA_SAVE)
	progress.save_path=progress.SAVE_FILE
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("EXPANSION: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)

func side_area(area: Array) -> void:
	var main_room: String=area[0]
	var door_id: String=area[1]
	var path_room: String=area[2]
	var den: String=area[4]
	var boss_id: String=area[5]
	var charm: String=area[6]
	var character: String=area[7]
	var label: String=path_room
	var spec: Array=RoninWorld.DOORS[door_id]
	# The branch on the main road.
	var door_at: Vector2=Vector2.ZERO
	for object in RoninWorld.all_rooms()[main_room].objects:
		if object[0]=="door" and object[2]==door_id: door_at=object[1]
	await game.load_room(main_room,door_at+Vector2(-60,-40))
	quiet()
	await frames(3)
	if spec.size()>4:
		var cover=find_wall(spec[4])
		check(find_object("door",door_id)==null and cover!=null and not cover.solid,label+": the entrance is hidden behind a "+str(cover.style if cover!=null else "?"))
		if cover!=null:
			strike(cover)
			check(find_object("door",door_id)==null and cover.cracks()==1,label+": one cut only cracks the cover")
			strike(cover,true)
			await frames(2)
			check(progress.flags.has("wall_"+str(spec[4])) and find_object("door",door_id)!=null,label+": an Iaido Strike breaks it and reveals the passage")
	var door=find_object("door",door_id)
	check(door!=null and door.prompt()==spec[2],label+": the passage invites you in: "+str(spec[2]))
	game.player.position=door_at+Vector2(-20,-1)
	await frames(2)
	if door!=null: game.interact(door)
	await frames(30)
	check(game.room_id==path_room and game.player.position.distance_to(spec[1])<80,label+": the passage leads into the side area")
	quiet()
	# The character's story, before the mini-boss.
	var before: Array=await talk(character)
	check(before.size()>=2 and before[0]==RoninWorld.text(character)[0] and before==RoninWorld.text(character),label+": "+character+" tells the story before the fight")
	# The cracked wall and the charm behind it.
	var wall=find_wall(area[8])
	var item=find_object("charm",charm)
	check(wall!=null and wall.solid and item!=null,label+": a cracked wall closes an alcove with a charm")
	if wall!=null and item!=null:
		var outside: Vector2=Vector2(wall.position.x+(-30.0 if item.position.x>wall.position.x else wall.dimensions.x+30.0),item.position.y-1)
		game.player.position=outside
		await frames(2)
		check(game.room.nearest_object(game.player.position)!=item,label+": the charm cannot be taken through the wall")
		for i in 3: strike(wall)
		await frames(2)
		check(find_wall(area[8])==null and progress.flags.has("wall_"+str(area[8])),label+": three cuts break the cracked wall")
		game.player.position=item.position+Vector2(0,-1)
		await frames(2)
		var found: int=progress.charms()
		check(game.room.nearest_object(game.player.position)==item,label+": the charm can be reached once the wall is down")
		game.interact(item)
		check(progress.flags.has(charm) and progress.charms()==found+1 and paused and game.ui.pages[0].begins_with("OMAMORI"),label+": the omamori is taken, with its words")
		game.resume()
	# The mini-boss's den.
	var exit_y: float=float(RoninWorld.all_rooms()[path_room].get("exit_right_y",640.0))
	await game.load_room(den,RoninWorld.entry_point(RoninWorld.all_rooms()[den],true))
	check(game.room_id==den and is_instance_valid(game.room.boss) and game.room.boss.profile.id==boss_id,label+": the den holds "+boss_id)
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=100000
	var boss=game.room.boss
	for i in 400:
		if boss.active: break
		await physics_frame
	var seals: int=progress.max_health()
	var ki_max: float=progress.max_ki()
	boss.health.immune_left=0
	boss.health.damage(boss.health.current)
	await frames(4)
	var reward: String=progress.REWARD_FROM_BOSS[boss_id]
	check(progress.flags.has(boss_id+"_defeated") and game.room.arena_gates.is_empty(),label+": victory over "+boss_id+" opens the den")
	if reward=="seal": check(progress.max_health()==seals+1 and game.player.health.maximum==seals+1,label+": "+boss_id+" leaves an extra health seal")
	else: check(is_equal_approx(progress.max_ki(),ki_max+25) and is_equal_approx(game.player.max_ki,ki_max+25),label+": "+boss_id+" leaves a larger Spirit bar")
	await frames(140)
	# Home through the den's far door.
	var home=find_object("door",area[3].replace("hollow","nest").replace("ascent","perch").replace("marsh","pool").replace("gorge","den").replace("store","yard"))
	check(home!=null,label+": the den has a door back to the road")
	if home!=null:
		game.player.position=home.position+Vector2(-10,-1)
		await frames(2)
		game.interact(home)
		await frames(30)
		check(game.room_id==main_room,label+": the far door returns to "+main_room)
	# The character's story, after.
	await game.load_room(path_room,Vector2(220,exit_y-40) if path_room!="tengu_ascent" else Vector2(220,1000))
	quiet()
	var after: Array=await talk(character)
	check(after==RoninWorld.text(character+"_after"),label+": "+character+" speaks differently once "+boss_id+" has fallen")
	# The path room's own way home.
	var back=find_object("door",area[3])
	check(back!=null and RoninWorld.DOORS[area[3]][0]==main_room,label+": the side area's first door leads home")
