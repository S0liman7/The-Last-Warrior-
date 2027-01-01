extends SceneTree
## The first room of the ronin's road: a safe start, the lesson signs, the region title card,
## the dojo gate both ways, interruptions that clean up, a real exit, and a duel at the end.
var game
var progress
var errors: int=0
var count: int=0
func _initialize() -> void: run.call_deferred()
func check(value: bool,message: String) -> void:
	count+=1
	if value: print("RONIN SLICE PASS: ",message)
	else: errors+=1; push_error("RONIN SLICE FAIL: "+message)
func frames(n: int) -> void:
	for i in n: await physics_frame
func release_inputs() -> void:
	for action in ["move_left","move_right","jump","attack","heavy","parry","dash","skill"]: Input.action_release(action)
func obj(kind: String,id: String=""):
	for item in game.room.objects:
		if item.kind==kind and (id.is_empty() or item.id==id): return item
	return null
func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session(RoninWorld.START_ROOM,RoninWorld.START_POSITION)
	await frames(16)
	var p=game.player
	check(game.room_id=="forest_edge" and p.is_on_floor() and p.health.current==5,"The road begins safely at the Forest Edge")
	check(game.ui.region_card.visible and game.ui.region_card.region==0,"Entering the Bamboo Forest shows its painted title card")
	check(progress.skills.is_empty() and progress.checkpoint_room=="forest_edge","A fresh journey has no skills and starts at the first shrine")
	check(p.visual is AnimatedSprite2D and p.visual.sprite_frames.has_animation("heavy_attack"),"The Old Ronin is drawn from his pixel-art sprite sheets")
	check(game.background.region==0 and game.foreground.region==0,"The Bamboo Forest's backdrop and weather are showing")
	for lesson in [["intro_controls","katana"],["ronin_dash","dash"],["ronin_parry","parry"],["ronin_heavy","Iaido"],["bandit_lesson","bandit"]]:
		var sign=obj("sign",lesson[0])
		check(sign!=null,"The Forest Edge has the "+lesson[0]+" sign")
		if sign==null: continue
		game.interact(sign)
		check(paused and game.ui.mode=="dialog" and " ".join(game.ui.pages).to_lower().contains(lesson[1].to_lower()),"The "+lesson[0]+" sign teaches the "+lesson[1])
		check(not " ".join(game.ui.pages).contains("{"),"The "+lesson[0]+" sign has every key name filled in")
		game.resume()
		await frames(2)
	game.interact(obj("npc","woodcutter"))
	check(paused and game.ui.pages[0].contains("WOODCUTTER"),"The woodcutter talks about the road ahead")
	game.resume()
	# The dojo gate leads to the training dojo and back.
	game.interact(obj("door","dojo"))
	await frames(40)
	check(game.room_id=="dojo" and p.is_on_floor() and get_nodes_in_group("enemies").size()==2,"The dojo gate opens on the training dojo and its straw targets")
	game.interact(obj("door","forest_edge"))
	await frames(40)
	check(game.room_id=="forest_edge" and absf(p.position.x-2900)<40,"The dojo's door returns the ronin beside the gate")
	# Damage interrupts a swing and closes its hitbox.
	p.reset_at(Vector2(400,600))
	await frames(10)
	Input.action_press("attack")
	await frames(5)
	Input.action_release("attack")
	check(p.fsm.state_name=="Attack","The swing has begun")
	p.health.immune_left=0
	p.health.damage(1,Vector2(-1,0))
	await frames(1)
	check(p.fsm.state_name=="Hurt" and not p.katana.active,"Damage interrupts the swing and deactivates its hitbox")
	release_inputs()
	await frames(30)
	# Walking out of the right exit, mid-dash, arrives safely in the next room.
	for e in get_nodes_in_group("enemies"): e.queue_free()
	p.reset_at(Vector2(4180,600))
	p.health.immune_left=1000
	await frames(8)
	Input.action_press("move_right")
	for i in 60:
		await physics_frame
		if game.room_id!="forest_edge": break
	Input.action_press("dash")
	await frames(2)
	release_inputs()
	await frames(50)
	check(game.room_id=="bamboo_grove" and p.position.x<400 and p.is_on_floor(),"The right exit leads into the Whispering Grove, on safe ground")
	check(p.effects.afterimages.is_empty() or p.fsm.state_name!="Dash","No dash trail is left over from the transition")
	check(not game.ui.region_card.visible or game.ui.region_card.left<3.0,"A room in the same region does not repeat the region card")
	# A real duel: no health or immunity overrides after this setup.
	await game.load_room("forest_edge",Vector2(2080,600))
	p.reset_at(Vector2(2080,600))
	p.health.immune_left=0
	await frames(12)
	var bandit
	for e in get_nodes_in_group("enemies"):
		if bandit==null or absf(e.position.x-p.position.x)<absf(bandit.position.x-p.position.x): bandit=e
	for tick in 1200:
		if not is_instance_valid(bandit) or bandit.health.dead or p.health.dead: break
		var dx: float=bandit.position.x-p.position.x
		Input.action_release("move_left"); Input.action_release("move_right")
		if absf(dx)>56: Input.action_press("move_right" if dx>0 else "move_left")
		else: p.facing=1 if dx>0 else -1
		# Parry the lunge at the end of the wind-up, cut otherwise.
		if bandit.state=="windup" and bandit.clock>bandit.profile.warning_seconds-.08: Input.action_press("parry")
		else: Input.action_release("parry")
		if tick%14==0 and bandit.state in ["recover","stunned","approach","rest"]: Input.action_press("attack")
		elif tick%14==2: Input.action_release("attack")
		await physics_frame
	release_inputs()
	check((not is_instance_valid(bandit) or bandit.health.dead) and not p.health.dead,"A bandit is defeated with ordinary movement, parries and cuts")
	check(p.ki>0,"Landed cuts and parries filled the Ki bar during the duel")
	print("RONIN SLICE: ",count," checks, ",errors," failures; duel HP ",p.health.current)
	progress.in_adventure=false
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	quit(0 if errors==0 else 1)
