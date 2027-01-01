extends SceneTree
## Polish update fixtures: terminals that save as you pass, the relaxed route, safe room
## transitions, controller input through real joypad events, device-aware prompts,
## decorative effects and the menu additions. QA paths only; the player's save is untouched.
var game
var progress
var controls
var p
var checks: int=0
var errors: int=0
const QA_SAVE="user://qa-polish-save.json"
const QA_SETTINGS="user://qa-polish-settings.json"
func _initialize() -> void: run.call_deferred()
func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("POLISH PASS: ",message)
	else: errors+=1;push_error("POLISH FAIL: "+message)
func frames(n: int) -> void:
	for i in n: await physics_frame
func release() -> void:
	for action in ["move_left","move_right","jump","attack","heavy","parry","dash","skill","interact"]: Input.action_release(action)
func pad_button(index: int,pressed: bool) -> void:
	var event:=InputEventJoypadButton.new()
	event.device=0
	event.button_index=index
	event.pressed=pressed
	Input.parse_input_event(event)
func pad_tap(index: int,hold: int=2) -> void:
	pad_button(index,true)
	await frames(hold)
	pad_button(index,false)
	await frames(1)
func pad_axis(axis: int,value: float) -> void:
	var event:=InputEventJoypadMotion.new()
	event.device=0
	event.axis=axis
	event.axis_value=value
	Input.parse_input_event(event)
func key_tap(code: Key) -> void:
	for pressed in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=code
		event.pressed=pressed
		Input.parse_input_event(event)
		await frames(1)
func quiet() -> void:
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
func fixture(id: String,at: Vector2) -> void:
	release()
	if paused: game.resume()
	await game.load_room(id,at)
	quiet()
	p=game.player
	p.reset_at(at)
	await frames(6)
func bits(kind: String) -> Array:
	return game.room.fx.bits.filter(func(bit: Dictionary) -> bool: return bit.kind==kind)
func overlay_text(fragment: String) -> bool:
	for node in game.ui.overlay.find_children("*","Label",true,false):
		if node.text.contains(fragment): return true
	for node in game.ui.overlay.find_children("*","Button",true,false):
		if node.text.contains(fragment): return true
	return false
func run() -> void:
	progress=root.get_node("Progress")
	controls=root.get_node("Controls")
	var city=load("res://scripts/world/ronin_world.gd")
	progress.settings.assist=true
	progress.test_mode=true
	check(progress.settings==progress.DEFAULT_SETTINGS and not progress.settings.assist and not progress.settings.fullscreen,"QA mode starts from default settings instead of inheriting the player's preferences")
	progress.save_path=QA_SAVE
	progress.new_adventure()

	# --- The route hint follows real progress flags -------------------------------------
	check(city.objective(progress).contains("Bamboo Forest"),"A fresh journey points into the Bamboo Forest")
	progress.set_flag("kagemaru_defeated")
	check(city.objective(progress).contains("Mountain Temple"),"After the first guardian, the hint climbs to the Mountain Temple")
	progress.set_flag("tetsu_oni_defeated")
	check(city.objective(progress).contains("Lantern Swamp"),"After the second guardian, the hint crosses the Lantern Swamp")
	progress.set_flag("chochin_defeated")
	check(city.objective(progress).contains("Frozen"),"After the third guardian, the hint braves the Frozen Pass")
	progress.set_flag("yukiko_defeated")
	check(city.objective(progress).contains("Burning Castle"),"After the fourth guardian, the hint storms the Burning Castle")
	progress.set_flag("kurogane_defeated")
	check(city.objective(progress).contains("dawn"),"With every guardian down, the hint walks into the dawn")
	check(city.scroll_line(progress).contains("0 / 5"),"No scrolls found yet shows 0 of 5")
	progress.collect("scroll_forest")
	check(city.scroll_line(progress).contains("1 / 5"),"A found scroll is counted")
	progress.new_adventure()

	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	check(not controls.gamepad and controls.label("interact")=="E or W" and controls.label("parry")=="L","Prompts start with keyboard names")

	# --- Shrines keep the road when the ronin walks past ----------------------------
	await game.begin_session("kagemaru_arena",Vector2(330,600))
	p=game.player
	await frames(8)
	check(progress.checkpoint_room=="forest_edge" and not progress.checkpoints.has("kagemaru_arena"),"A shrine that has not been reached is not yet the retry point")
	p.health.immune_left=0
	p.health.damage(2,Vector2(1,0))
	await frames(30)
	Input.action_press("move_left")
	for tick in 90:
		await physics_frame
		if p.position.x<215: break
	Input.action_release("move_left")
	await frames(4)
	check(progress.checkpoint_room=="kagemaru_arena" and progress.checkpoints.has("kagemaru_arena") and progress.checkpoint_position==Vector2(170,600),"Walking past a shrine keeps the road without pressing interact")
	check(p.health.current==3,"On the standard route passing a shrine does not heal; resting stays a choice")
	check(bits("note").any(func(bit: Dictionary) -> bool: return bit.text=="SHRINE KEPT") and not bits("ring").is_empty(),"The save is announced in the world as well as in the toast")
	check(game.ui.toast_label.text.contains("keep your place") and game.ui.toast_label.text.contains("E"),"The toast explains that resting is still available")
	var terminal=game.room.checkpoint_near(p.position)
	check(is_instance_valid(terminal) and terminal.is_active_terminal(),"The shrine used for a retry raises its pennant")
	var deaths: int=progress.deaths
	p.health.immune_left=0
	p.health.damage(p.health.maximum)
	await frames(70)
	check(paused and game.ui.mode=="death" and game.ui.overlay.get_children().any(func(n) -> bool: return n is Label and n.text=="You have fallen"),"Falling shows the death screen: You have fallen")
	check(game.ui.overlay.get_children().any(func(n) -> bool: return n is Button and n.text=="Retry from shrine"),"The death screen offers a retry from the shrine")
	game._on_command("retry")
	await frames(60)
	p=game.player
	check(game.room_id=="kagemaru_arena" and p.position.distance_to(Vector2(170,640))<60 and p.health.current==5 and progress.deaths==deaths+1,"A retry returns to the shrine beside the guardian, not the first shrine")
	game.interact(terminal if is_instance_valid(terminal) else game.room.checkpoint_near(p.position))
	check(p.health.current==p.health.maximum and not bits("note").is_empty(),"Resting at a shrine still restores health")

	await fixture("bamboo_grove",Vector2(3060,600))
	await frames(4)
	check(progress.checkpoint_room=="bamboo_grove" and progress.checkpoint_position==Vector2(3060,600),"The grove's second shrine, deep in the room, becomes the retry point when reached")

	# --- Relaxed route --------------------------------------------------------------------
	await fixture("drowned_fields",Vector2(600,600))
	progress.set_setting("assist",true)
	check(p.health.maximum==8 and p.health.current==8,"Relaxed route adds three seals immediately, even mid-adventure")
	await frames(3)
	check(game.ui.stamp_art.maximum==8 and game.ui.stamp_art.pitch()<30 and game.ui.health_label.position.x>240,"The HUD fits eight seals inside its panel")
	p.health.immune_left=0
	p.health.damage(3,Vector2(1,0))
	await frames(30)
	Input.action_press("move_left")
	for tick in 150:
		await physics_frame
		if p.position.x<220: break
	Input.action_release("move_left")
	await frames(4)
	check(p.health.current==8 and progress.checkpoint_room=="drowned_fields","On the relaxed route a shrine restores health as the ronin passes")
	progress.set_setting("assist",false)
	check(p.health.maximum==5 and p.health.current==5,"Returning to the standard route trims the extra seals without harm")
	progress.set_setting("assist",true)
	await game.begin_session("forest_edge",Vector2(400,600))
	p=game.player
	check(p.health.maximum==8 and p.health.current==8,"A session started on the relaxed route begins with eight seals")
	progress.set_setting("assist",false)
	check(p.health.maximum==5,"The standard five seals return with the setting")

	# --- A fading transition can no longer strand a defeated ronin ---------------------
	await fixture("bamboo_grove",Vector2(600,600))
	p.health.immune_left=0
	game.load_room("forest_edge",Vector2(400,600))
	check(game.busy and p.locked and p.health.immune_left>=1.0,"Leaving a room protects the locked ronin for the length of the fade")
	check(not p.health.damage(5,Vector2(1,0)) and not p.health.dead,"A hit during the fade is ignored instead of defeating a ronin who cannot retry")
	await frames(45)
	p=game.player
	check(not game.busy and not p.locked and not p.health.dead and game.room_id=="forest_edge","The transition completes with a living, controllable ronin")

	# --- Decorative effects ---------------------------------------------------------------
	await fixture("forest_edge",Vector2(400,600))
	check(game.room.fx.bits.is_empty() and game.room.fx.find_children("*","CollisionObject2D",true,false).is_empty(),"A new room starts with an empty effect layer that owns no collision")
	Input.action_press("jump")
	await frames(3)
	check(not bits("dust").is_empty(),"Jumping kicks up dust")
	await frames(20)
	Input.action_release("jump")
	for tick in 90:
		await physics_frame
		if p.is_on_floor() and tick>4: break
	await frames(1)
	check(bits("dust").size()>=4,"Landing from a full jump raises a larger puff")
	check(p.effects.particles.is_empty(),"World dust stays out of the ronin's own dash/impact particle list")
	var skitter=game.room.spawn_enemy("bandit",Vector2(560,640))
	skitter.set_physics_process(false)
	await frames(3)
	check(skitter.pips.shown<=0,"Enemy hit pips stay hidden until the first landed cut")
	skitter.health.damage(1,Vector2(1,0))
	check(skitter.pips.shown>0 and not bits("spark").is_empty(),"A landed hit shows remaining hits and a spark burst")
	skitter.health.immune_left=0
	skitter.health.damage(skitter.health.maximum,Vector2(1,0))
	check(not bits("paper").is_empty() and not bits("ring").is_empty(),"A defeated enemy leaves scraps and a ring")
	await frames(90)
	check(game.room.fx.bits.is_empty(),"Every effect expires on its own")
	skitter.queue_free()
	p.health.immune_left=0
	p.health.damage(1,Vector2(-1,0))
	check(game.ui.tint.hit>0 and not bits("ink").is_empty(),"Taking damage darkens the screen edge and bursts ink")
	p.health.current=1
	await frames(3)
	check(game.ui.tint.low and game.ui.stamp_art.hp==1,"The last health seal turns on the low-health pulse")
	p.health.restore()
	await frames(3)
	check(not game.ui.tint.low,"Restoring health ends the low-health pulse")
	await game.load_room("bamboo_grove",Vector2(170,600))
	check(game.room.fx.bits.is_empty(),"Room transitions discard the previous room's effects")

	# --- Boss bar keeps recent damage visible ---------------------------------------------
	for flag in ["kagemaru_defeated","rook_defeated","keeper_defeated"]: progress.flags.erase(flag)
	await fixture("kagemaru_arena",Vector2(530,600))
	p.health.immune_left=1000
	await frames(190)
	var boss=game.room.boss
	check(boss.active and game.ui.boss_chip.visible and is_equal_approx(game.ui.boss_chip.value,boss.health.maximum),"The trailing bar appears full with the boss")
	game.room.fx.clear()
	boss.health.immune_left=0
	boss.health.damage(6,Vector2(1,0))
	check(not bits("spark").is_empty(),"A boss hit scatters sparks from the struck mechanism")
	await frames(3)
	check(game.ui.boss_bar.value==boss.health.current and game.ui.boss_chip.value>game.ui.boss_bar.value+2,"A hit drops the bar at once while the pale trail lags behind")
	await frames(140)
	check(is_equal_approx(game.ui.boss_chip.value,game.ui.boss_bar.value),"The trail settles onto the real value")

	# --- Three losses in one place mention the relaxed route ------------------------------
	progress.activate_checkpoint("kagemaru_arena",Vector2(170,600))
	for attempt in 3:
		p=game.player
		p.health.immune_left=0
		p.health.damage(p.health.maximum)
		await frames(70)
		game._on_command("retry")
		await frames(60)
		if attempt<2: check(game.ui.toast_label.text.contains("Back at the shrine"),"Ordinary retries keep the ordinary message, loss "+str(attempt+1))
	check(game.ui.toast_label.text.contains("Traveller's path"),"The third loss in one room mentions the gentler path once")
	progress.set_flag("kagemaru_defeated")

	# --- Controller input through real joypad events --------------------------------------
	await fixture("forest_edge",Vector2(400,600))
	var start: float=p.position.x
	pad_axis(JOY_AXIS_LEFT_X,0.55)
	await frames(24)
	check(controls.gamepad and controls.label("interact")=="D-pad ↑" and controls.label("parry")=="R1" and controls.label("jump")=="✕" and controls.label("attack")=="□","Touching the pad switches every prompt to PlayStation buttons")
	check(p.position.x>start+55 and is_equal_approx(p.velocity.x,p.move_speed),"A half-tilted stick runs at full speed, so jump distances stay predictable")
	pad_axis(JOY_AXIS_LEFT_X,0.15)
	await frames(12)
	check(absf(p.velocity.x)<1,"Stick drift inside the dead zone does not move the ronin")
	pad_axis(JOY_AXIS_LEFT_X,0.0)
	pad_button(JOY_BUTTON_DPAD_LEFT,true)
	await frames(10)
	check(p.velocity.x<-100 and p.facing==-1,"The D-pad moves as well as the stick")
	pad_button(JOY_BUTTON_DPAD_LEFT,false)
	await frames(10)
	pad_button(JOY_BUTTON_A,true)
	await frames(3)
	check(p.velocity.y<0,"✕ jumps")
	pad_button(JOY_BUTTON_A,false)
	await frames(60)
	pad_button(JOY_BUTTON_X,true)
	await frames(2)
	check(p.fsm.state_name=="Cut1","□ draws the katana")
	pad_button(JOY_BUTTON_X,false)
	await frames(30)
	p.facing=1
	pad_button(JOY_BUTTON_B,true)
	await frames(2)
	check(p.fsm.state_name=="Dash","○ dashes")
	pad_button(JOY_BUTTON_B,false)
	await frames(45)
	pad_axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	await frames(2)
	check(p.fsm.state_name!="Dash","R2 is free by default (the dash is on ○)")
	pad_axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	await frames(45)
	pad_button(JOY_BUTTON_RIGHT_SHOULDER,true)
	await frames(2)
	check(p.fsm.state_name=="Parry","R1 parries")
	pad_button(JOY_BUTTON_RIGHT_SHOULDER,false)
	await frames(45)
	p.add_ki(p.max_ki)
	pad_button(JOY_BUTTON_Y,true)
	await frames(12)
	check(p.fsm.state_name=="HeavyAttack","Holding △ charges the Iaido Strike")
	pad_button(JOY_BUTTON_Y,false)
	await frames(50)
	progress.unlock_skill("spirit_slash")
	p.add_ki(p.max_ki)
	pad_button(JOY_BUTTON_LEFT_SHOULDER,true)
	await frames(2)
	check(p.fsm.state_name=="WindBlade","L1 casts the Wind Blade once it is learned")
	pad_button(JOY_BUTTON_LEFT_SHOULDER,false)
	await frames(50)
	for pair: Array in [["dash_slash",JOY_AXIS_TRIGGER_LEFT,"DashSlash","L2 is the Dash Slash"],["whirlwind",JOY_AXIS_TRIGGER_RIGHT,"Whirlwind","R2 is the Whirlwind"]]:
		progress.unlock_skill(pair[0])
		p.add_ki(p.max_ki)
		pad_axis(pair[1],1.0)
		await frames(2)
		check(p.fsm.state_name==pair[2],pair[3])
		pad_axis(pair[1],0.0)
		for i in 120:
			if p.fsm.state_name=="Idle": break
			await physics_frame

	# Conversation, pause and map entirely on the pad.
	p.reset_at(Vector2(330,600))
	await frames(8)
	check(game.ui.prompt_label.text=="Read","The prompt bar carries the action; the key or button is drawn beside it")
	await pad_tap(JOY_BUTTON_DPAD_UP)
	check(paused and game.ui.mode=="dialog","D-pad up reads the notice")
	check(game.ui.pages[1].contains("Left stick") and game.ui.pages[1].contains("✕ jumps") and not game.ui.pages[1].contains("Space"),"Route notices name pad buttons while a pad is in use")
	check(overlay_text("[✕]") and overlay_text("[○]"),"Conversation buttons show the pad's own shortcuts (✕ and ○)")
	check(game.ui.dialog_body.visible_characters>=0 and game.ui.dialog_body.visible_characters<game.ui.dialog_body.text.length(),"Conversation text is written out rather than appearing at once")
	await pad_tap(JOY_BUTTON_A)
	check(game.ui.page_index==1 and game.ui.dialog_body.visible_characters==-1,"The first press completes the line being written")
	await pad_tap(JOY_BUTTON_A)
	check(game.ui.page_index==2 and game.ui.mode=="dialog","The next press turns the page")
	var written: int=game.ui.dialog_body.visible_characters
	await frames(20)
	check(game.ui.dialog_body.visible_characters>written or game.ui.dialog_body.visible_characters==-1,"Writing continues while the world stays paused")
	p.dash_cooldown_left=0
	await pad_tap(JOY_BUTTON_B)
	check(not paused and game.ui.mode=="none","B closes the conversation")
	await frames(4)
	check(p.fsm.state_name!="Dash" and p.is_on_floor(),"The press that closed the conversation does not also dash or jump")
	await pad_tap(JOY_BUTTON_START)
	check(paused and game.ui.mode=="pause" and get_root().gui_get_focus_owner()!=null,"Start pauses with a focused button")
	check(overlay_text("NEXT ON THE ROAD") and overlay_text(city.objective(progress)),"The pause menu states the next step of the road")
	await pad_tap(JOY_BUTTON_A)
	await frames(2)
	check(not paused and game.ui.mode=="none","A activates the focused Resume button")
	await pad_tap(JOY_BUTTON_BACK)
	check(paused and game.ui.mode=="map" and overlay_text("NEXT  ·  ") and overlay_text("[TOUCHPAD]"),"SELECT (or the touchpad) opens the map with the same route hint")
	await pad_tap(JOY_BUTTON_B)
	check(not paused and game.ui.mode=="none","B closes the map")
	game._on_command("pause");game._on_command("controls_pause")
	check(overlay_text("CONTROLLER") and overlay_text("Left stick or D-pad") and overlay_text("J or left-click") and overlay_text("Parry"),"The controls page lists keyboard and controller side by side")
	await pad_tap(JOY_BUTTON_B)
	check(game.ui.mode=="pause","B steps back from Controls to the pause menu")
	game.resume()
	await key_tap(KEY_E)
	check(not controls.gamepad and controls.label("interact")=="E or W","A key press switches the prompts back to keyboard names")
	if paused: game.resume()
	await frames(3)

	# --- Display and comfort settings -----------------------------------------------------
	check(InputMap.has_action("toggle_fullscreen") and not progress.settings.fullscreen,"Fullscreen has its own action and starts off")
	await key_tap(KEY_F11)
	check(progress.settings.fullscreen,"F11 toggles the fullscreen setting")
	await key_tap(KEY_F11)
	check(not progress.settings.fullscreen,"F11 toggles it back")
	game._on_command("pause");game._on_command("settings_pause")
	var toggles: Array=game.ui.overlay.find_children("*","CheckButton",true,false)
	check(toggles.size()==4 and overlay_text("Freeze on blows") and overlay_text("Fullscreen") and overlay_text("Screen flashes") and overlay_text("Path:  Ronin"),"Settings offers shake, freeze, flashes, fullscreen and the path")
	check(get_root().gui_get_focus_owner()!=null and get_root().gui_get_focus_owner().text=="Back","Settings opens with Back focused")
	game.resume()
	progress.settings.fullscreen=true;progress.settings.assist=true
	progress._atomic_write(QA_SETTINGS,progress.settings)
	progress.settings=progress.DEFAULT_SETTINGS.duplicate()
	progress._load_settings(QA_SETTINGS)
	check(progress.settings.fullscreen and progress.settings.assist,"Fullscreen and relaxed route have a validated settings round trip")
	progress.settings=progress.DEFAULT_SETTINGS.duplicate()
	progress._atomic_write(QA_SETTINGS,{"fullscreen":"yes","assist":3,"music":.3})
	progress._load_settings(QA_SETTINGS)
	check(not progress.settings.fullscreen and not progress.settings.assist and is_equal_approx(progress.settings.music,.3),"Malformed new settings are ignored without discarding valid ones")
	progress.settings=progress.DEFAULT_SETTINGS.duplicate()
	progress.changed.emit()

	# --- Title screen describes the Continue slot -----------------------------------------
	progress.activate_checkpoint("kagemaru_arena",Vector2(170,600))
	progress.play_time=426
	check(progress._atomic_write(QA_SAVE,progress.payload()),"A QA save is written for the title summary")
	var summary: Dictionary=progress.summary()
	check(summary.get("room","")=="kagemaru_arena" and is_equal_approx(summary.get("play_time",0.0),426.0),"The save summary reports the saved shrine and time")
	game.show_title()
	check(overlay_text("Moonlit Clearing") and overlay_text("7 min") and overlay_text("VERSION"),"The title names where Continue will resume, and the game version")
	check(get_root().gui_get_focus_owner()!=null and get_root().gui_get_focus_owner().text=="Continue","With a save present the title focuses Continue, not New Game")
	DirAccess.remove_absolute(QA_SAVE)
	game.show_title()
	check(overlay_text("No saved journey yet") and get_root().gui_get_focus_owner().text=="New Game","Without a save the title says so and focuses New Game")

	for path in [QA_SAVE,QA_SETTINGS]: DirAccess.remove_absolute(path)
	progress.save_path=progress.SAVE_FILE
	progress.in_adventure=false
	release()
	game.show_title();game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("POLISH UPDATE: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)
