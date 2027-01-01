extends "res://tests/combat_case.gd"
## The twelve omamori: where they hang, what they cost, that he wears only as many as his cords
## allow and changes them only at a shrine, what each one does (measured in play), the page by keys
## and by controller, the save, and the boss rush.
const QA_SAVE:="user://omamori_test_save.json"
## The room of each new one; the five old ones stay behind the cracked walls (expansion_test).
const ON_THE_ROAD: Dictionary={"charm_well":"forest_edge","charm_reed":"forest_edge","charm_swallow":"bamboo_grove","charm_water":"bamboo_grove",
	"charm_burr":"bell_court","charm_daruma":"drowned_fields","charm_fox":"snow_trail"}

func checks() -> void:
	label="OMAMORI"
	the_files()
	await the_places()
	the_cords()
	await blade()
	await ki()
	await body()
	await last_ember()
	await picking_up()
	await at_a_shrine()
	await in_the_pause_menu()
	await by_controller()
	saves()
	await a_guardian()
	await the_rush()

## He wears exactly these, as if he had tied them on.
func wear(ids: Array) -> void:
	progress.flags.assign(ids)
	progress.worn.clear()
	progress._worn_changed()
	for id in ids: progress.tie(id,99)

# --- Files, places, cords -------------------------------------------------------------------------
func the_files() -> void:
	var good: bool=true
	var total: int=0
	var idle:=Omamori.new()
	for id in Omamori.ORDER:
		var one:=Omamori.find(id)
		total+=one.cost
		var works: bool=(Omamori.SHARES+Omamori.AMOUNTS).any(func(number: String) -> bool: return one.get(number)!=idle.get(number))
		good=good and one.cost in [1,2,3] and one.text.length()>20 and one.title.length()>4 and works and Omamori.SIGNS.has(id) and RoninWorld.text(id).size()==2
	check(Omamori.ORDER.size()==12 and good,"There are twelve omamori, each with a name, a cost, words, a sign, and something that it does")
	var most: int=p.first_cords+p.cords_per_guardian*RoninWorld.GUARDIANS.size()
	check(p.cords()==3 and most==8 and total>most,"He begins with 3 cords and can have %d; all twelve would take %d" % [most,total])
	var both:=Omamori.together(["charm_reed","charm_well"] as Array[String])
	check(both.reach==1.25 and both.ki_per_cut==4.0 and both.cut_speed==1.0,"Those he wears add up")
	check(Omamori.find("charm_well")==Omamori.find("charm_well") and Omamori.find("nothing")==null,"Each file is read from the disk only once")

func the_places() -> void:
	var hung: Dictionary={}
	var rooms: Dictionary=RoninWorld.all_rooms()
	for room: String in rooms:
		for object: Array in rooms[room].get("objects",[]):
			if object[0]=="charm":
				check(not hung.has(object[2]) and Omamori.ORDER.has(object[2]),"%s hangs in %s" % [object[2],rooms[room].name])
				hung[object[2]]=room
	check(hung.size()==12,"All twelve can be found")
	var early: int=hung.values().filter(func(room: String) -> bool: return room in ["forest_edge","bamboo_grove"]).size()
	check(early==4,"Four of them hang in the first two areas")
	for id: String in ON_THE_ROAD:
		if game.room_id!=ON_THE_ROAD[id]: await game.load_room(ON_THE_ROAD[id],Vector2(200,600))
		await clear_enemies()
		var pouch=game.room.objects.filter(func(object) -> bool: return object.kind=="charm" and object.id==id)[0]
		var ray:=PhysicsRayQueryParameters2D.create(pouch.position+Vector2(0,-12),pouch.position+Vector2(0,6),1)
		check(not game.room.get_world_2d().direct_space_state.intersect_ray(ray).is_empty() and game.room.nearest_object(pouch.position)==pouch,"%s hangs over solid ground, with nothing else in its way" % id)
	# The Still Water one is the reward for the wall-jump shaft: he climbs it by real input.
	progress.unlock_skill("wall_jump")
	await enter("bamboo_grove",Vector2(2318,639))
	var up: bool=await up_the_shaft()
	var found=game.room.nearest_object(p.position)
	check(up and found!=null and found.id=="charm_water","Kicking from wall to wall he gets up the shaft in the grove, to the omamori at its top")
	progress.skills.erase("wall_jump")
	await enter("dojo",Vector2(300,639))

## From wall to wall, then over the edge to the right, where the ledge is.
func up_the_shaft() -> bool:
	var side: String="move_right"
	press(side)
	press("jump")
	for tick in 900:
		await physics_frame
		if p.is_on_floor() and p.position.y<260.0: break
		if p.position.y<300.0:
			# Above the left wall there is nothing more to kick from.
			release("move_left")
			side="move_right"
			press(side)
		if p.fsm.state_name!="WallSlide": continue
		await frames(5)
		release("jump")
		await physics_frame
		press("jump")
		await frames(3)
		release(side)
		side="move_left" if side=="move_right" else "move_right"
		press(side)
	release_all()
	await frames(10)
	return p.is_on_floor() and absf(p.position.y-250.0)<2.0

func the_cords() -> void:
	progress.flags.clear()
	check(not progress.tie("charm_well",3),"One he has not found cannot be tied on")
	progress.flags.assign(["charm_well","charm_reed","charm_swallow"])
	check(progress.tie("charm_well",3) and progress.tie("charm_reed",3) and progress.cords_used()==3,"Two omamori take 1 + 2 of his 3 cords")
	check(not progress.tie("charm_swallow",3) and progress.worn.size()==2,"There is no cord left for a third one")
	check(not progress.tie("charm_well",9),"None can be tied on twice")
	progress.untie("charm_reed")
	check(progress.tie("charm_swallow",3) and progress.omamori.cut_speed==1.25 and progress.omamori.reach==1.0,"Untied, one makes room for another, and stops working")
	progress.flags.append_array(["kagemaru_defeated","jorogumo_defeated"])
	check(p.cords()==4,"Each guardian he has beaten gives one more cord; a mini-boss gives none")
	progress.flags.clear()
	progress.worn.clear()
	progress._worn_changed()

# --- What they do: the blade ----------------------------------------------------------------------
## How many frames his three cuts take, one right after another.
func combo_frames() -> int:
	await stand(300)
	press("attack")
	var taken: int=0
	var last: String=""
	for tick in 120:
		await physics_frame
		var now: String=p.fsm.state_name
		if last=="Cut3" and now!="Cut3": break
		last=now
		if tick%3==0: release("attack")
		if tick%3==1 and now in ["Cut1","Cut2"]: press("attack")
		if p.cutting(): taken+=1
	release_all()
	return taken

## The furthest a dummy can stand (px) and still be struck by his first cut.
func furthest() -> int:
	var far: int=0
	for distance in range(70,150,4):
		await stand(300)
		var foe=spawn("dummy",300+distance)
		await frames(3)
		var health: int=foe.health.current
		await tap("attack")
		await frames(14)
		if foe.health.current<health: far=distance
		await clear_enemies()
		if far<distance: break
	return far

func blade() -> void:
	wear([])
	var slow: int=await combo_frames()
	var near: int=await furthest()
	wear(["charm_swallow"])
	var fast: int=await combo_frames()
	check(absf(fast/float(slow)-.8)<.06,"Swallow's Wing: his three cuts take %d frames instead of %d" % [fast,slow])
	wear(["charm_reed"])
	var far: int=await furthest()
	check(far-near>=12 and far-near<=28,"Long Reed: his first cut reaches a body %d px away instead of %d" % [far,near])
	await stand(300)
	await tap("attack")
	await until(func() -> bool: return p.katana.active,12)
	var cut: KatanaCut=p.fsm.current.cut
	await physics_frame
	var drawn: Rect2=p.effects.slashes[-1].box
	check(p.katana.box().size.is_equal_approx(cut.hitbox_size*1.25) and drawn.size.is_equal_approx(p.katana.box().size),"...and the crescent is exactly as long as the blade")
	await frames(30)
	# Rooted Bamboo: a body, then a wall.
	wear(["charm_bamboo"])
	var stone=game.room._wall(Rect2(460,440,40,200))
	for x in [600.0,400.0]:
		await stand(x)
		var foe=spawn("dummy",x+50) if x==600.0 else null
		await frames(3)
		await tap("attack")
		var least: float=0.0
		var before: float=p.position.x
		for tick in 24:
			await physics_frame
			least=minf(least,p.position.x-before)
			before=p.position.x
		check(least>=0.0,"Rooted Bamboo: nothing pushes him back from a %s" % ("body" if x==600.0 else "wall"))
		if foe!=null: await clear_enemies()
	stone.queue_free()
	await frames(2)

# --- Spirit -------------------------------------------------------------------------------------------
func ki() -> void:
	for case in [[[],8.0],[["charm_well"],12.0],[["charm_temple"],9.0]]:
		wear(case[0])
		await stand(300)
		spawn("dummy",350)
		await frames(3)
		p.ki=0.0
		await tap("attack")
		await frames(14)
		check(is_equal_approx(p.ki,case[1]),"A cut that lands gives %.0f Spirit with %s" % [p.ki,case[0] if not case[0].is_empty() else "nothing"])
		await clear_enemies()
	know_all()
	wear(["charm_fox"])
	var costs: Dictionary=p.ki_costs()
	var arts: Dictionary=p.get_node("StateMachine/Art").costs
	check(arts.size()==10 and arts.keys().all(func(art: String) -> bool: return costs[art]==ceilf(arts[art]*.75)),"Fox Fire: the ten secret arts cost a quarter less, too")
	var old_moves: Dictionary=costs.duplicate()
	for art: String in arts: old_moves.erase(art)
	check(old_moves=={"iaido":19.0,"spirit_slash":19.0,"dash_slash":23.0,"whirlwind":38.0,"kunai":6.0,"healing_breath":45.0,"earth_breaker":19.0},"Fox Fire: his Spirit moves cost a quarter less (%s)" % str(old_moves.values()))
	await process_frame
	await process_frame
	check(game.ui.stamp_art.costs==costs,"...and the panel shows it")
	await stand(300)
	p.ki=6.0
	await aimed("ui_up","skill")
	await frames(6)
	check(is_equal_approx(p.ki,0.0) or p.ki<6.0,"...and 6 Spirit are enough for a kunai (%.0f left)" % p.ki)
	await frames(30)

# --- Body -----------------------------------------------------------------------------------------
func open_to_blows() -> void:
	await stand(300)
	await frames(60)
	p.health.immune_left=0
	p.invulnerable_left=0

## Frames from the first breath to the seal.
func breath() -> int:
	await stand(300)
	p.health.current=p.health.maximum-1
	p.ki=100.0
	press("ui_down")
	press("skill")
	var taken: int=0
	var seals: int=p.health.current
	while p.health.current==seals and taken<120:
		await physics_frame
		if p.fsm.state_name=="Heal": taken+=1
	release_all()
	await frames(20)
	return taken

## Whether a blow that comes `late` frames after the button is still parried.
func parried(late: int) -> bool:
	await open_to_blows()
	press("parry")
	await until(func() -> bool: return p.fsm.state_name=="Parry",6)
	release("parry")
	await frames(late)
	var outcome: int=p.hurtbox.take_hit(HitData.make(1,Vector2.LEFT,null,true))
	await frames(70)
	return outcome==HitData.Result.PARRIED

func safe_frames() -> int:
	await open_to_blows()
	p.health.damage(1,Vector2.RIGHT)
	await frames(2)
	await until(func() -> bool: return Engine.time_scale>=1.0,40)
	var safe: int=0
	while p.health.immune_left>0 and safe<200:
		safe+=1
		await physics_frame
	return safe

func body() -> void:
	know_all()
	wear([])
	var plain: int=await breath()
	var parry_plain: bool=await parried(11)
	var safe_plain: int=await safe_frames()
	wear(["charm_water"])
	var quick: int=await breath()
	check(plain>=58 and absf(quick/float(plain)-.667)<.05,"Still Water: a breath takes %d frames instead of %d" % [quick,plain])
	wear(["charm_temple"])
	check(not parry_plain and await parried(11),"Temple Bell: a parry pressed 0.18 s before the blow still succeeds")
	check(not await parried(14),"...but one pressed 0.23 s before it does not")
	wear(["charm_swamp"])
	var safe: int=await safe_frames()
	check(absf((safe-safe_plain)/60.0-.5)<.04,"Dry Lantern: he is safe for %.2f s instead of %.2f" % [safe/60.0,safe_plain/60.0])
	# White Crane: two dashes as close together as he can.
	var gaps: Array[int]=[]
	for ids in [[],["charm_snow"]]:
		wear(ids)
		await stand(200)
		await tap("dash")
		var wait: int=0
		while p.dash_cooldown_left>0 and wait<90:
			wait+=1
			await physics_frame
		gaps.append(wait)
		await frames(20)
	check(absf(gaps[1]/float(gaps[0])-.55)<.08,"White Crane: the next dash is ready after %d frames instead of %d" % [gaps[1],gaps[0]])
	# Daruma.
	var seals: int=p.health.maximum
	progress.flags.assign(["charm_daruma"])
	p.health.restore()
	progress.tie("charm_daruma",3)
	check(p.health.maximum==seals+1 and p.health.current==seals+1,"Daruma: one more seal, and it is whole")
	progress.untie("charm_daruma")
	check(p.health.maximum==seals and p.health.current==seals,"...and gone again without harm when it is untied")
	# Chestnut Burr, against a real blow, and against an arrow.
	for thorny in [false,true]:
		wear(["charm_burr"] if thorny else [])
		await open_to_blows()
		var foe=spawn("bandit",350,true)
		foe.health.configure(9)
		foe.change("windup")
		foe.clock=foe.profile.warning_seconds-.1
		var full: int=p.health.current
		await until(func() -> bool: return p.health.current<full,40)
		check(p.health.current==full-1 and foe.health.current==(8 if thorny else 9),"Chestnut Burr: whoever strikes him is %s in return" % ("cut" if thorny else "not cut (without it)"))
		await clear_enemies()
		await frames(60)
	p.health.immune_left=0
	var arrow=load("res://scenes/projectile.tscn").instantiate()
	game.room.add_child(arrow)
	arrow.global_position=p.global_position+Vector2(-60,-30)
	check(p.hurtbox.take_hit(HitData.make(1,Vector2.RIGHT,arrow,false))==HitData.Result.HIT,"...and an arrow from afar does him the usual harm")
	arrow.queue_free()
	await frames(80)

func last_ember() -> void:
	wear(["charm_castle"])
	var lost: Array[int]=[]
	var edges: Array[Color]=[]
	for seals in [2,1]:
		await stand(300)
		var foe=spawn("dummy",350)
		await frames(3)
		p.health.current=seals
		var health: int=foe.health.current
		await tap("attack")
		await until(func() -> bool: return not p.effects.slashes.is_empty(),12)
		edges.append(p.effects.slashes[-1].color)
		await frames(14)
		lost.append(health-foe.health.current)
		await clear_enemies()
	check(lost==[1,2],"Last Ember: at the last seal his cut does %d damage instead of %d" % [lost[1],lost[0]])
	check(edges[0]==p.effects.slash_colour and edges[1]==p.effects.EMBER,"...and its edge glows like an ember")
	p.health.restore()
	wear([])

# --- Finding and changing them --------------------------------------------------------------------
## A real press of the first key (or controller button) of an action.
func push(action: String,pad: bool=false) -> void:
	for event in InputMap.action_get_events(action):
		if (event is InputEventJoypadButton) if pad else (event is InputEventKey):
			for down in [true,false]:
				var copy: InputEvent=event.duplicate()
				copy.pressed=down
				if pad: copy.device=0
				Input.parse_input_event(copy)
				await process_frame
				await physics_frame
			return
	check(false,"(the action %s has no %s)" % [action,"button" if pad else "key"])

func page() -> Control:
	return game.ui.overlay.find_children("*","Control",true,false).filter(func(node) -> bool: return node.get("cells")!=null)[0]

func picking_up() -> void:
	progress.flags.clear()
	await game.load_room("forest_edge",Vector2(980,370))
	await clear_enemies()
	await stand(990,384)
	await process_frame
	await process_frame
	check(game.ui.prompt_label.text=="Take the omamori","Beside the pouch he is asked to take it")
	await push("interact")
	check(paused and progress.flags.has("charm_well") and game.ui.mode=="dialog" and str(game.ui.pages[0]).begins_with("OMAMORI"),"He takes it, and reads whose it was")
	check(" ".join(game.ui.pages).contains("4 more Spirit") and " ".join(game.ui.pages).contains("1 of your 3 cords"),"...what it does, and what it costs")
	check(progress.worn.is_empty(),"...but he does not wear it yet")
	game.resume()
	await frames(10)
	check(game.room.nearest_object(p.position)==null,"The pouch is gone from its place")

func at_a_shrine() -> void:
	progress.flags.clear()
	await game.load_room("forest_edge",Vector2(400,600))
	await clear_enemies()
	# (The only shrine he knows, so there is nowhere to travel to.)
	progress.checkpoints.assign(["forest_edge"])
	await stand(170)
	await frames(3)
	check(game.ui.prompt_label.text.begins_with("Rest"),"With no omamori in his sleeve, a shrine is a place to rest")
	await push("interact")
	check(not paused and game.ui.mode!="omamori","...and nothing else")
	progress.flags.assign(["charm_well","charm_reed","charm_swallow"])
	p.health.current=3
	await push("interact")
	check(not paused and p.health.current==p.health.maximum,"Wounded, he rests first")
	p.breaths=0
	await frames(3)
	check(game.ui.prompt_label.text.begins_with("Rest"),"The shrine also gives him his breaths back, before anything else")
	await push("interact")
	check(not paused and p.breaths==p.breath_limit,"...so he rests again")
	await frames(3)
	check(game.ui.prompt_label.text=="Change your omamori","Rested, he can change his omamori")
	await push("interact")
	check(paused and game.ui.mode=="omamori" and page().at_shrine and page().cells[0].has_focus(),"The page opens at the shrine, on the first pouch")
	check(road_button()==null,"...with no road to another shrine yet")
	await push("ui_accept")
	check(progress.worn==(["charm_well"] as Array[String]) and p.omamori.ki_per_cut==4.0,"Enter ties it on")
	await push("ui_right")
	check(page().chosen=="charm_reed","The arrow keys go from pouch to pouch")
	await push("ui_accept")
	await push("ui_right")
	await push("ui_accept")
	check(progress.worn.size()==2 and page().refusal_left>0 and page().refusal.contains("cords"),"The third one is refused: not enough cords")
	await push("ui_right")
	await push("ui_accept")
	check(page().chosen=="charm_water" and progress.worn.size()==2 and Omamori.where("charm_water").contains("Whispering Grove"),"One he has not found only tells him where to look")
	await push("ui_left")
	await push("ui_left")
	await push("ui_accept")
	check(progress.worn==(["charm_well"] as Array[String]),"Enter unties it again")
	await push("pause_game")
	check(not paused and game.ui.mode!="omamori","Escape takes him back to the road")
	await frames(20)
	# With another shrine behind him the same page also opens the old roads.
	progress.checkpoints.append("bamboo_grove")
	await frames(3)
	check(game.ui.prompt_label.text.begins_with("Change your omamori") and game.ui.prompt_label.text.contains("travel"),"When he knows another shrine, the prompt speaks of travelling too")
	await push("interact")
	check(paused and game.ui.mode=="omamori" and road_button()!=null,"...and the page has a second button")
	if road_button()!=null:
		road_button().grab_focus()
		await push("ui_accept")
		check(paused and game.ui.mode=="travel" and game.ui.overlay.find_child("Shrine_bamboo_grove",true,false)!=null,"It opens the page of the old roads")
		await push("pause_game")
	check(not paused and game.room_id=="forest_edge","Escape leaves him where he is")
	progress.checkpoints.assign(["forest_edge"])
	await frames(20)

## The button that leads from the page of the omamori to the old roads, if there is one.
func road_button() -> Button:
	for item: Button in game.ui.overlay.find_children("*","Button",true,false):
		if item.text=="Travel to another shrine": return item
	return null

func in_the_pause_menu() -> void:
	await stand(500)
	await push("pause_game")
	var entry: Array=game.ui.overlay.find_children("*","Button",true,false).filter(func(item: Button) -> bool: return item.text.begins_with("Omamori"))
	check(paused and game.ui.mode=="pause" and entry.size()==1 and entry[0].text.contains("3 / 12"),"The pause menu has a page for them")
	if entry.size()!=1: return
	entry[0].grab_focus()
	await push("ui_accept")
	check(game.ui.mode=="omamori" and not page().at_shrine,"It opens from there")
	await push("ui_right")
	await push("ui_accept")
	check(progress.worn.size()==1 and page().refusal.contains("shrine"),"Away from a shrine nothing can be changed")
	await push("pause_game")
	var focus: Control=game.ui.get_viewport().gui_get_focus_owner()
	check(paused and game.ui.mode=="pause" and focus is Button and focus.text.begins_with("Omamori"),"Escape goes back to the pause menu, to the same line")
	await push("pause_game")
	check(not paused,"...and once more to the road")
	# Paused beside a shrine, he may change them as well.
	await stand(170)
	game._on_command("omamori")
	check(page().at_shrine,"Paused beside a shrine, he can change them too")
	game.resume()
	await frames(10)

func by_controller() -> void:
	await stand(170)
	await frames(3)
	await push("interact",true)
	check(paused and game.ui.mode=="omamori","With the controller: the page opens at the shrine")
	await push("ui_right",true)
	await push("ui_accept",true)
	check(page().chosen=="charm_reed" and progress.worn.size()==2,"...the pad moves, and the button ties it on")
	await push("ui_cancel",true)
	check(not paused,"...and Circle closes it")
	await frames(20)

# --- Save, guardians, rush ------------------------------------------------------------------------
func saves() -> void:
	wear(["charm_well","charm_reed"])
	var data: Dictionary=progress.payload().duplicate(true)
	progress._atomic_write(QA_SAVE,data)
	progress.new_adventure()
	check(progress.worn.is_empty() and progress.omamori.reach==1.0,"A new journey begins without any")
	check(progress.load_game(QA_SAVE) and progress.worn.size()==2 and progress.omamori.reach==1.25,"The save keeps what he wears")
	var old: Dictionary=data.duplicate(true)
	old.erase("worn")
	progress._atomic_write(QA_SAVE,old)
	check(progress.load_game(QA_SAVE) and progress.worn.is_empty() and progress.found_omamori().size()==2,"A save from version 2.4 loads: nothing worn, nothing lost")
	var odd: Dictionary=data.duplicate(true)
	odd.worn=["charm_fox","nonsense","charm_well","charm_well"]
	progress._atomic_write(QA_SAVE,odd)
	check(progress.load_game(QA_SAVE) and progress.worn==(["charm_well"] as Array[String]),"Only what he has found can be worn, and only once")
	odd.worn="all of them"
	progress._atomic_write(QA_SAVE,odd)
	check(not progress.load_game(QA_SAVE),"A damaged list is refused, like every damaged save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE))

func a_guardian() -> void:
	progress.new_adventure()
	await game.load_room("kagemaru_arena",game.RUSH_START)
	await until(func() -> bool:
		if paused: game.resume()
		return game.room.boss.active,300)
	game.room.boss.health.immune_left=0
	game.room.boss.health.damage(game.room.boss.health.current)
	await frames(6)
	check(p.cords()==4 and game.ui.toast_label.text.contains("one more cord"),"A guardian falls: he has a fourth cord, and is told so")

func the_rush() -> void:
	progress.new_adventure()
	progress.completed=true
	progress.flags.assign(["charm_reed","charm_castle","kagemaru_defeated"])
	progress.tie("charm_reed",9)
	await game.begin_boss_rush()
	p=game.player
	check(progress.worn==(["charm_reed"] as Array[String]) and p.omamori.reach==1.25 and p.cords()==8,"In the boss rush he wears what he wore, with all his cords")
	game._on_command("omamori")
	check(not page().at_shrine,"...and cannot change it between the duels")
	game.resume()
	game.end_boss_rush()
	check(progress.found_omamori().size()==2 and progress.worn.size()==1 and p.cords()==4 and progress.completed,"Afterwards his journey is as it was")
	progress.completed=false
