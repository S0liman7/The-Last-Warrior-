extends SceneTree
## Step 6: the title menu, settings with key rebinding, the death screen and the boss rush.
## QA save path and default settings; the player's own save, settings and key bindings are
## never read or written.
const QA_SAVE:="user://qa-menus.json"
var game
var progress
var controls
var checks: int=0
var errors: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("MENUS PASS: ",message)
	else:
		errors+=1
		push_error("MENUS FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func buttons() -> Array:
	var found: Array=[]
	var stack: Array=[game.ui.overlay]
	while not stack.is_empty():
		var node=stack.pop_back()
		for child in node.get_children():
			if child is Button: found.append(child)
			stack.append(child)
	return found

func button_named(text: String) -> Button:
	for b in buttons():
		if b.text.begins_with(text): return b
	return null

func key(code: Key) -> InputEventKey:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	return event

func has_key(action: String,code: Key) -> bool:
	return InputMap.action_get_events(action).any(func(e) -> bool: return e is InputEventKey and (e.physical_keycode==code or e.keycode==code))

func defeat_current_boss() -> void:
	var b=game.room.boss
	for i in 400:
		if is_instance_valid(b) and b.active: break
		if paused: game.resume()
		await physics_frame
	b.health.immune_left=0
	b.health.damage(b.health.current)

func run() -> void:
	progress=root.get_node("Progress")
	controls=root.get_node("Controls")
	var player_file: bool=FileAccess.file_exists(controls.CONTROLS_FILE)
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	# --- Title menu ---------------------------------------------------------------------
	var rush_button: Button=button_named("Boss Rush")
	check(game.ui.mode=="title" and rush_button!=null and rush_button.disabled and rush_button.text.contains("locked"),"The title offers a Boss Rush, locked until the letter is delivered")
	for name in ["New Game","Continue","Settings","Controls","Quit"]: check(button_named(name)!=null,"The title menu has "+name)
	# --- Settings and key rebinding ----------------------------------------------------
	game._on_command("settings_title")
	check(game.ui.mode=="settings" and button_named("Key bindings")!=null,"Settings offers key bindings next to volume and fullscreen")
	game._on_command("controls_title")
	check(game.ui.mode=="controls","Key bindings open the controls card")
	var jump_button: Button=button_named("Space")
	check(jump_button!=null and has_key("jump",KEY_SPACE),"The jump row shows its bound key as a rebind button")
	jump_button.pressed.emit()
	check(game.ui.rebinding=="jump" and button_named("Press a key")!=null,"Choosing a key asks for the new one")
	game.ui._input(key(KEY_G))
	check(has_key("jump",KEY_G) and not has_key("jump",KEY_SPACE) and controls.label("jump")=="G","Pressing G rebinds jump to G, and prompts follow")
	check(controls.expand("{jump}")=="G" and game.ui.mode=="controls" and button_named("G")!=null,"Lore prompts and the card show the new key")
	# A key taken from another action swaps with it.
	button_named("K").pressed.emit()
	game.ui._input(key(KEY_G))
	check(has_key("heavy",KEY_G) and has_key("jump",KEY_K) and not has_key("jump",KEY_G),"Binding a key used elsewhere swaps the two actions' keys")
	# Escape cancels; it can never be bound.
	var attack_button: Button=button_named("J")
	if attack_button==null: attack_button=button_named("left-click")
	attack_button.pressed.emit()
	game.ui._input(key(KEY_ESCAPE))
	check(game.ui.rebinding=="" and has_key("pause_game",KEY_ESCAPE) and not has_key("attack",KEY_ESCAPE),"Escape cancels a rebind and stays the pause key")
	game._on_command("reset_keys")
	check(has_key("jump",KEY_SPACE) and has_key("heavy",KEY_K) and not has_key("jump",KEY_G) and controls.label("jump")=="Space","Reset restores the default keys")
	check(FileAccess.file_exists(controls.CONTROLS_FILE)==player_file,"QA rebinding never writes the player's key file")
	game._on_command("back_title")
	# --- The death screen ---------------------------------------------------------------
	await game.begin_session("forest_edge",Vector2(400,600))
	await frames(10)
	for e in get_nodes_in_group("enemies"): e.queue_free()
	game.player.health.immune_left=0
	game.player.health.damage(game.player.health.maximum)
	await frames(70)
	check(paused and game.ui.mode=="death" and button_named("Retry from shrine")!=null and button_named("Return to Title")!=null,"Falling shows 'You have fallen' with Retry from shrine and Return to Title")
	game._on_command("retry")
	await frames(60)
	check(not paused and game.ui.mode=="none" and game.player.health.current==game.player.health.maximum and not game.player.health.dead,"Retry from shrine returns to the road with full health")
	game.player.health.immune_left=0
	game.player.health.damage(game.player.health.maximum)
	await frames(70)
	game._on_command("return_title")
	await frames(3)
	check(game.ui.mode=="title" and not paused,"Return to Title from the death screen")
	# --- Boss rush ----------------------------------------------------------------------
	progress.flags.assign(["kagemaru_defeated","tetsu_oni_defeated"])
	progress.completed=true
	var deaths_before: int=progress.deaths
	game.show_title()
	check(not button_named("Boss Rush").disabled,"Delivering the letter unlocks the Boss Rush")
	await game._on_command("boss_rush")
	await frames(4)
	check(game.rush_active and progress.rush and game.room_id=="kagemaru_arena" and progress.skills.size()==12 and is_instance_valid(game.room.boss),"The rush begins at Kagemaru with every skill")
	game._on_command("pause")
	check(game.ui.mode=="pause" and button_named("Leave the Boss Rush")!=null and button_named("Save & Return")==null,"Pausing the rush offers to leave instead of saving")
	game.resume()
	await frames(2)
	game.player.health.immune_left=1000
	await defeat_current_boss()
	game.player.health.current=2
	await frames(240)
	check(game.room_id=="tetsu_arena" and game.rush_index==1 and game.player.health.current==4,"After a guardian falls the rush moves on and two seals return")
	check(game.ui.room_label.text.contains("BOSS RUSH") and game.ui.room_label.text.contains("2 / 5"),"The HUD shows the rush's progress and clock")
	# A fall in the rush retries the same guardian.
	game.player.health.immune_left=0
	game.player.health.damage(game.player.health.maximum)
	await frames(70)
	check(game.ui.mode=="death" and button_named("Retry this guardian")!=null,"A fall in the rush offers to retry the guardian")
	game._on_command("retry")
	await frames(60)
	check(game.room_id=="tetsu_arena" and is_instance_valid(game.room.boss) and game.player.health.current==game.player.health.maximum and game.rush_falls==1,"The retry faces the same guardian again at full health")
	game.player.health.immune_left=100000
	for index in range(1,5):
		await defeat_current_boss()
		await frames(240)
	check(paused and game.ui.mode=="ending" and button_named("Run it again")!=null,"Five guardians fallen: the rush shows its results")
	check(float(progress.settings.rush_best)>0 and game.ui.overlay.get_children().any(func(n) -> bool: return n is Label and n.text.contains("TIME")),"The rush records its time as the best")
	check(get_nodes_in_group("bride_lanterns").is_empty() and game.ui.cutscene_stage==null or game.ui.mode!="cutscene","The rush skips Kurogane's words and the ending cutscene")
	game._on_command("rush_quit")
	await frames(3)
	check(game.ui.mode=="title" and not game.rush_active and not progress.rush,"Leaving the rush returns to the title")
	var story_flags: bool=progress.flags.has("kagemaru_defeated") and progress.flags.has("tetsu_oni_defeated") and not progress.flags.has("chochin_defeated") and not progress.flags.has("yukiko_defeated") and not progress.flags.has("kurogane_defeated")
	check(story_flags and progress.deaths==deaths_before and progress.completed,"The story progress is exactly as it was before the rush")
	DirAccess.remove_absolute(QA_SAVE)
	progress.save_path=progress.SAVE_FILE
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("MENUS: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)
