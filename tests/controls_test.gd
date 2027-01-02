extends SceneTree
## Controller support (PS4 and a PS2 pad through a USB adapter). The PS4 default layout in the
## InputMap, PlayStation button names in prompts that follow the last device, controller rebinding
## with swaps and reserved buttons, the dead zone and vibration, saving to controls.cfg (and the old
## controls.json read once), "Map your controller" for an unknown pad (fallback layout, the steps,
## the SDL mapping it saves), hot-plugging (a pause when the pad in hand is unplugged), and menus
## driven entirely by pad events. Uses QA files only; the player's own controls are never written.
const QA_CFG:="user://qa-controls.cfg"
const QA_LEGACY:="user://qa-controls-legacy.json"
const PS2_GUID:="030000001008000001e5000000000000"
var game
var progress
var controls
var checks: int=0
var errors: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("CONTROLS PASS: ",message)
	else:
		errors+=1
		push_error("CONTROLS FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func pad_event(index: int,pressed: bool,device: int=0) -> InputEventJoypadButton:
	var event:=InputEventJoypadButton.new()
	event.device=device
	event.button_index=index
	event.pressed=pressed
	return event

func axis_event(axis: int,value: float,device: int=0) -> InputEventJoypadMotion:
	var event:=InputEventJoypadMotion.new()
	event.device=device
	event.axis=axis
	event.axis_value=value
	return event

func pad_tap(index: int,device: int=0) -> void:
	Input.parse_input_event(pad_event(index,true,device))
	await frames(2)
	Input.parse_input_event(pad_event(index,false,device))
	await frames(2)

func key_event(code: Key) -> InputEventKey:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	return event

func pad_buttons(action: String) -> Array:
	return InputMap.action_get_events(action).filter(func(e) -> bool: return e is InputEventJoypadButton).map(func(e) -> int: return e.button_index)

func has_axis(action: String,axis: int) -> bool:
	return InputMap.action_get_events(action).any(func(e) -> bool: return e is InputEventJoypadMotion and e.axis==axis)

func overlay_button(prefix: String) -> Button:
	for node in game.ui.overlay.find_children("*","Button",true,false):
		if String(node.text).begins_with(prefix): return node
	return null

func run() -> void:
	progress=root.get_node("Progress")
	controls=root.get_node("Controls")
	var player_file: bool=FileAccess.file_exists(controls.CONTROLS_FILE)
	progress.test_mode=true
	progress.new_adventure()
	defaults_and_names()
	rebinding_rules()
	await options_and_files()
	mapping_logic()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	await menus_on_the_pad()
	await controls_card()
	await mapping_screen()
	await in_game()
	# Leave everything as a fresh run would find it.
	controls.pads.clear()
	controls.mappings.clear()
	controls.waiting_for_mapping.clear()
	controls.controls_path=controls.CONTROLS_FILE
	controls.legacy_path=controls.LEGACY_FILE
	controls.use_defaults()
	for path in [QA_CFG,QA_LEGACY]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	check(FileAccess.file_exists(controls.CONTROLS_FILE)==player_file,"The player's own controls file was never written")
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("CONTROLS: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)

# --- The InputMap and the names -------------------------------------------------------------------
func defaults_and_names() -> void:
	check(pad_buttons("jump")==[JOY_BUTTON_A] and pad_buttons("attack")==[JOY_BUTTON_X] and pad_buttons("heavy")==[JOY_BUTTON_Y] and pad_buttons("dash")==[JOY_BUTTON_B],"PS4 defaults in the InputMap: ✕ jump, □ attack, △ heavy, ○ dash")
	check(pad_buttons("parry")==[JOY_BUTTON_RIGHT_SHOULDER] and pad_buttons("skill")==[JOY_BUTTON_LEFT_SHOULDER] and pad_buttons("pause_game")==[JOY_BUTTON_START],"R1 parry, L1 skill, OPTIONS pause")
	check(pad_buttons("map").has(JOY_BUTTON_TOUCHPAD) and pad_buttons("map").has(JOY_BUTTON_BACK),"The touchpad opens the map, and so does SELECT on a PS2 pad")
	check(has_axis("move_left",JOY_AXIS_LEFT_X) and pad_buttons("move_left")==[JOY_BUTTON_DPAD_LEFT] and pad_buttons("move_right")==[JOY_BUTTON_DPAD_RIGHT],"The left stick and the D-pad move")
	check(has_axis("dash_slash",JOY_AXIS_TRIGGER_LEFT) and has_axis("whirlwind",JOY_AXIS_TRIGGER_RIGHT) and pad_buttons("art")==[JOY_BUTTON_RIGHT_STICK],"L2 is the Dash Slash, R2 the Whirlwind, and R3 a secret art")
	var used: Dictionary={}
	var twice: Array=[]
	for action: String in controls.PAD_REBINDABLE:
		for name: String in controls.pad_names(action).split(" or "):
			if used.has(name) and not (action in ["interact","map"] or used[name] in ["interact","map"]): twice.append(name)
			used[name]=action
	check(twice.is_empty() and used.size()>=controls.PAD_REBINDABLE.size(),"No button of the controller has two moves %s" % str(twice))
	check(is_equal_approx(InputMap.action_get_deadzone("move_left"),.2) and is_equal_approx(controls.deadzone,.2),"The movement dead zone starts at 0.2")
	controls.gamepad=true
	controls.pads.clear()
	check(controls.label("jump")=="✕" and controls.label("attack")=="□" and controls.label("heavy")=="△" and controls.label("dash")=="○","Prompts use the PlayStation shapes ✕ □ △ ○")
	check(controls.label("parry")=="R1" and controls.label("skill")=="L1" and controls.label("pause")=="OPTIONS" and controls.label("map")=="TOUCHPAD","...and R1, L1, OPTIONS and TOUCHPAD on a PS4 pad")
	check(controls.expand("{jump} jumps, {dash} dashes")=="✕ jumps, ○ dashes","Tutorial text names the pad's buttons")
	controls.pads[0]={"name":"Twin USB Joystick","guid":PS2_GUID,"known":false,"mapped":"fallback"}
	controls.device=0
	check(controls.pad_family()=="ps2" and controls.label("map")=="SELECT" and controls.label("pause")=="START","A PS2 pad through an adapter reads SELECT for the map and START for pause")
	controls.pads[0]={"name":"Wireless Controller","guid":"","known":true,"mapped":""}
	check(controls.pad_family()=="ps4" and controls.label("map")=="TOUCHPAD","A DualShock 4 ('Wireless Controller') reads TOUCHPAD")
	controls.pads.clear()
	controls.gamepad=false
	check(controls.label("jump")=="Space" and controls.label("attack")=="J or left-click","On the keyboard the prompts name keys")
	check(controls.label("skill")=="U" and controls.label("dash_slash")=="I" and controls.label("whirlwind")=="O" and controls.label("art")=="P","The three skills lie on U, I and O, the secret arts beside them on P")
	check(controls.expand("{skill} {dash_slash} {whirlwind} {art}")=="U I O P","...and every text can name them")
	# The last input decides.
	controls._input(pad_event(JOY_BUTTON_A,true))
	check(controls.gamepad and controls.label("jump")=="✕","A pad press switches the prompts to the pad")
	controls._input(key_event(KEY_E))
	check(not controls.gamepad and controls.label("interact")=="E or W","A key press switches them back")
	controls._input(axis_event(JOY_AXIS_LEFT_X,.3))
	check(not controls.gamepad,"A resting stick (inside the dead zone) does not switch devices")

# --- Rebinding -----------------------------------------------------------------------------------
func rebinding_rules() -> void:
	controls.rebind_pad("jump",pad_event(JOY_BUTTON_Y,true),false)
	check(pad_buttons("jump")==[JOY_BUTTON_Y] and pad_buttons("heavy")==[JOY_BUTTON_A],"Binding jump to △ hands jump's ✕ to the heavy attack (a swap)")
	check(not controls.can_bind_pad(pad_event(JOY_BUTTON_START,true)) and not controls.can_bind_pad(pad_event(JOY_BUTTON_DPAD_LEFT,true)),"OPTIONS and D-pad left/right stay reserved")
	controls.rebind_pad("attack",pad_event(JOY_BUTTON_START,true),false)
	check(pad_buttons("attack")==[JOY_BUTTON_X],"A reserved button is refused")
	controls.rebind_pad("dash",axis_event(JOY_AXIS_TRIGGER_RIGHT,1.0),false)
	check(has_axis("dash",JOY_AXIS_TRIGGER_RIGHT) and pad_buttons("dash").is_empty(),"A trigger (R2) can take an action")
	controls.gamepad=true
	check(controls.label("dash")=="R2","...and the prompt says R2")
	controls.gamepad=false
	controls.use_defaults()
	check(pad_buttons("jump")==[JOY_BUTTON_A] and pad_buttons("dash")==[JOY_BUTTON_B] and pad_buttons("heavy")==[JOY_BUTTON_Y],"Reset brings back the PS4 layout")

# --- Dead zone, vibration and the file -----------------------------------------------------------
func options_and_files() -> void:
	controls.set_deadzone(.35,false)
	check(is_equal_approx(InputMap.action_get_deadzone("move_left"),.35) and is_equal_approx(InputMap.action_get_deadzone("move_right"),.35),"The dead zone slider sets the movement dead zone")
	check(InputMap.action_get_deadzone("ui_left")>=.5,"Menus keep a firm dead zone so a resting stick never scrolls them")
	controls.set_deadzone(.9,false)
	check(is_equal_approx(controls.deadzone,.6),"The dead zone is kept within 0.05-0.6")
	controls.gamepad=true
	controls.vibration=true
	var before: int=controls.rumbles
	controls.rumble(.3,.5,.1)
	check(controls.rumbles==before+1 and is_equal_approx(controls.last_rumble.strong,.5),"Vibration is sent while it is on")
	controls.set_vibration(false,false)
	controls.rumble(.3,.5,.1)
	check(controls.rumbles==before+1,"Vibration off: nothing is sent")
	controls.set_vibration(true,false)
	controls.gamepad=false
	controls.rumble(.3,.5,.1)
	check(controls.rumbles==before+1,"Nothing vibrates while the player is on the keyboard")
	controls.rumble(.3,.5,.1)
	# Saving and loading user://controls.cfg (a QA copy here).
	controls.controls_path=QA_CFG
	controls.rebind("jump",key_event(KEY_G),false)
	controls.rebind_pad("jump",pad_event(JOY_BUTTON_Y,true),false)
	controls.set_deadzone(.3,false)
	controls.set_vibration(false,false)
	controls.save_controls()
	var config:=ConfigFile.new()
	check(config.load(QA_CFG)==OK and config.has_section("keyboard") and config.has_section("gamepad") and config.has_section("options"),"Controls are saved to a config file with keyboard, gamepad and options sections")
	controls.use_defaults()
	check(pad_buttons("jump")==[JOY_BUTTON_A] and controls.vibration,"(defaults in memory before loading)")
	controls.load_controls()
	var keys: Array=InputMap.action_get_events("jump").filter(func(e) -> bool: return e is InputEventKey)
	check(not keys.is_empty() and keys[0].physical_keycode==KEY_G and pad_buttons("jump")==[JOY_BUTTON_Y],"Loading restores the keyboard and controller bindings")
	check(is_equal_approx(controls.deadzone,.3) and is_equal_approx(InputMap.action_get_deadzone("move_left"),.3) and not controls.vibration,"...the dead zone and vibration")
	controls.use_defaults()
	DirAccess.remove_absolute(QA_CFG)
	# Key bindings from 2.1 (controls.json) are read when there is no controls.cfg yet.
	var legacy:=FileAccess.open(QA_LEGACY,FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"attack":[{"key":KEY_H}]}))
	legacy.close()
	controls.legacy_path=QA_LEGACY
	controls.load_controls()
	check(InputMap.action_get_events("attack").any(func(e) -> bool: return e is InputEventKey and e.physical_keycode==KEY_H),"Older key bindings (controls.json) carry over")
	controls.use_defaults()
	controls.legacy_path=controls.LEGACY_FILE
	await frames(1)

# --- Mapping an unknown pad: the logic -----------------------------------------------------------
func mapping_logic() -> void:
	var mapping: String=controls.mapping_string(PS2_GUID,"Twin, USB Joystick","a:b2")
	check(mapping.begins_with(PS2_GUID+",Twin  USB Joystick,a:b2,platform:") and mapping.ends_with(","),"Mapping strings follow the SDL format (no stray commas in the name)")
	check(controls.FALLBACK_MAPPING.contains("a:b2") and controls.FALLBACK_MAPPING.contains("back:b8") and controls.FALLBACK_MAPPING.contains("start:b9") and controls.FALLBACK_MAPPING.contains("dpup:h0.1"),"The fallback layout matches the usual PS2 adapter (✕ on button 2, SELECT 8, START 9, D-pad on the hat)")
	var steps: Array=controls.mapping_steps()
	var targets: Array=steps.map(func(step: Dictionary) -> String: return step.target)
	check(steps.size()==17 and targets.slice(0,11)==["a","x","y","b","rightshoulder","leftshoulder","lefttrigger","righttrigger","rightstick","start","back"],"The steps ask for jump, attack, heavy, dash, parry, the three skills, secret art, pause and map %s" % str(targets.slice(0,11)))
	check(targets.slice(11)==["dpup","dpdown","dpleft","dpright","leftx","lefty"] and String(steps[0].prompt)=="Press the button for JUMP","...then the D-pad and the left stick; the first asks \"Press the button for JUMP\"")
	controls.rebind_pad("jump",pad_event(JOY_BUTTON_Y,true),false)
	check(controls.mapping_steps()[0].target=="y","A rebound jump maps to the button jump now uses")
	controls.use_defaults()
	var button_step: Dictionary=steps[0]
	var dpad_step: Dictionary=steps[11]
	var stick_step: Dictionary=steps[15]
	check(controls.raw_binding(button_step,pad_event(2,true))=="b2" and controls.raw_binding(button_step,pad_event(2,false))=="","A raw button press becomes b<n> (releases are ignored)")
	check(controls.raw_binding(dpad_step,pad_event(JOY_BUTTON_DPAD_UP,true))=="h0.1" and controls.raw_binding(dpad_step,axis_event(1,-1.0))=="-a1","The D-pad comes from the hat, or from an axis on some adapters")
	check(controls.raw_binding(stick_step,axis_event(0,-1.0))=="a0" and controls.raw_binding(stick_step,axis_event(0,1.0))=="a0~" and controls.raw_binding(stick_step,pad_event(3,true))=="","Stick steps take an axis (~ marks a reversed one) and ignore buttons")
	check(controls.raw_binding(button_step,axis_event(0,-1.0))=="" and controls.raw_binding(button_step,axis_event(1,1.0))=="" and controls.raw_binding(button_step,axis_event(4,1.0))=="+a4","A button never goes on the left stick, however it is pushed; a trigger that is an axis is fine")

# --- Menus with the pad only ---------------------------------------------------------------------
func menus_on_the_pad() -> void:
	check(game.ui.mode=="title" and get_root().gui_get_focus_owner()!=null,"The title opens with a focused button")
	var first: Control=get_root().gui_get_focus_owner()
	await pad_tap(JOY_BUTTON_DPAD_DOWN)
	var second: Control=get_root().gui_get_focus_owner()
	check(second!=null and second!=first,"D-pad down moves the highlight (%s -> %s)" % [first.text if first is Button else "?",second.text if second is Button else "?"])
	var focus_style=second.get_theme_stylebox("focus") if second!=null else null
	check(focus_style is StyleBoxFlat and focus_style.border_width_left>=2,"The focused button shows a clear frame")
	# Down to Settings, then ✕.
	for i in 6:
		var owner: Control=get_root().gui_get_focus_owner()
		if owner is Button and owner.text=="Settings": break
		await pad_tap(JOY_BUTTON_DPAD_DOWN)
	await pad_tap(JOY_BUTTON_A)
	check(game.ui.mode=="settings","✕ presses the highlighted Settings button")
	await pad_tap(JOY_BUTTON_B)
	check(game.ui.mode=="title","○ steps back to the title")

func controls_card() -> void:
	game._on_command("controls_title")
	await frames(2)
	check(game.ui.mode=="controls","The Controls card opens")
	var jump_pad: Button=overlay_button("✕")
	var jump_key: Button=overlay_button("Space")
	check(jump_pad!=null and jump_key!=null,"Each action shows its keyboard key and its controller button")
	check(jump_key!=null and jump_pad!=null and jump_key.get_node(jump_key.focus_neighbor_right)==jump_pad and jump_pad.get_node(jump_pad.focus_neighbor_left)==jump_key,"Left and right move between the keyboard and controller columns")
	var attack_pad: Button=overlay_button("□")
	check(jump_pad!=null and attack_pad!=null and jump_pad.get_node(jump_pad.focus_neighbor_bottom)==attack_pad,"Up and down move along the controller column")
	# Rebind jump to △ with the pad.
	jump_pad.grab_focus()
	jump_pad.pressed.emit()
	check(game.ui.rebinding_pad=="jump" and overlay_button("Press a button")!=null,"Choosing a controller binding asks for a button")
	game.ui._input(pad_event(JOY_BUTTON_X,true))
	check(pad_buttons("jump")==[JOY_BUTTON_A],"The press that chose the row is not taken as the new button")
	await frames(20)
	game.ui._input(pad_event(JOY_BUTTON_Y,true))
	await frames(1)
	check(pad_buttons("jump")==[JOY_BUTTON_Y] and pad_buttons("heavy")==[JOY_BUTTON_A] and game.ui.rebinding_pad=="","Pressing △ rebinds jump (heavy takes ✕)")
	var owner: Control=get_root().gui_get_focus_owner()
	check(owner is Button and owner.text=="△","The highlight stays on the controller button just changed")
	# OPTIONS cancels.
	overlay_button("○").pressed.emit()
	await frames(20)
	game.ui._input(pad_event(JOY_BUTTON_START,true))
	check(game.ui.rebinding_pad=="" and pad_buttons("dash")==[JOY_BUTTON_B],"OPTIONS cancels a controller rebind")
	# A pad user who chose a keyboard row can back out with ○.
	overlay_button("Space").pressed.emit()
	game.ui._input(pad_event(JOY_BUTTON_B,true))
	check(game.ui.rebinding=="" and game.ui.mode=="controls","○ backs out of a keyboard rebind")
	# The dead zone slider and the vibration switch.
	var sliders: Array=game.ui.overlay.find_children("*","HSlider",true,false)
	var switches: Array=game.ui.overlay.find_children("*","CheckButton",true,false)
	check(sliders.size()==1 and is_equal_approx(sliders[0].value,.2) and switches.size()==1 and switches[0].button_pressed,"The card has the dead zone slider (0.2) and the vibration switch (on)")
	sliders[0].value=.4
	check(is_equal_approx(controls.deadzone,.4) and is_equal_approx(InputMap.action_get_deadzone("move_left"),.4),"Moving the slider changes the dead zone")
	switches[0].button_pressed=false
	check(not controls.vibration,"The switch turns vibration off")
	var reset: Button=overlay_button("Reset to default")
	check(reset!=null,"The card offers Reset to default")
	reset.pressed.emit()
	await frames(2)
	check(pad_buttons("jump")==[JOY_BUTTON_A] and is_equal_approx(controls.deadzone,.2) and controls.vibration,"Reset restores the buttons, the dead zone and vibration")
	var map_button: Button=overlay_button("Map your controller")
	check(map_button!=null and map_button.disabled,"With no controller connected, mapping is unavailable")
	game._on_command("back_title")
	await frames(2)

# --- The "Map your controller" screen -------------------------------------------------------------
func mapping_screen() -> void:
	controls.controls_path=QA_CFG
	controls.pads[7]={"name":"Twin USB Joystick","guid":PS2_GUID,"known":false,"mapped":"fallback"}
	game._on_command("controls_title")
	await frames(2)
	var map_button: Button=overlay_button("Map your controller")
	check(map_button!=null and not map_button.disabled and game.ui.overlay.find_children("*","Label",true,false).any(func(l) -> bool: return String(l.text).contains("Twin USB Joystick")),"With a controller connected the card names it and offers mapping")
	controls.device=7
	map_button.pressed.emit()
	await frames(2)
	check(game.ui.mode=="pad_map" and String(game.ui.map_prompt.text).begins_with("Press the button for JUMP"),"The screen asks: Press the button for JUMP…")
	check(String(game.ui.map_status.text)=="Step 1 of 17  ·  usually ✕","...and says which one it usually is")
	await frames(30)
	# A PS2 adapter's raw buttons: △0 ○1 ✕2 □3 L2 4 R2 5 L1 6 R1 7 SELECT 8 START 9 R3 11, hat D-pad.
	var presses: Array=[pad_event(2,true,7),pad_event(3,true,7),pad_event(0,true,7),pad_event(1,true,7),pad_event(7,true,7),pad_event(6,true,7),pad_event(4,true,7),pad_event(5,true,7),pad_event(11,true,7),pad_event(9,true,7),pad_event(8,true,7),
		pad_event(JOY_BUTTON_DPAD_UP,true,7),pad_event(JOY_BUTTON_DPAD_DOWN,true,7),pad_event(JOY_BUTTON_DPAD_LEFT,true,7),pad_event(JOY_BUTTON_DPAD_RIGHT,true,7),axis_event(0,-1.0,7),axis_event(1,-1.0,7)]
	for index in presses.size():
		if index==2:
			# The same button twice is not taken for a second action.
			game.ui._input(pad_event(3,true,7))
			check(game.ui.map_index==2,"A button already given is not taken twice")
		if index==4:
			# Presses from another controller are ignored.
			game.ui._input(pad_event(5,true,3))
			check(game.ui.map_index==4,"Presses from another controller are ignored")
			# A thumb on the left stick is not an answer.
			game.ui._input(axis_event(0,-1.0,7))
			check(game.ui.map_index==4,"A thumb resting on the left stick is not taken for a button")
		game.ui._input(presses[index])
		await frames(18)
	await frames(4)
	var saved: String=str(controls.mappings.get(PS2_GUID,""))
	for part in ["a:b2","x:b3","y:b0","b:b1","rightshoulder:b7","leftshoulder:b6","lefttrigger:b4","righttrigger:b5","rightstick:b11","start:b9","back:b8","dpup:h0.1","dpdown:h0.4","dpleft:h0.8","dpright:h0.2","leftx:a0","lefty:a1","platform:"]:
		if not saved.contains(part): check(false,"The saved mapping has "+part+": "+saved)
	check(saved.begins_with(PS2_GUID+",Twin USB Joystick,") and saved.contains("rightshoulder:b7") and saved.contains("leftx:a0"),"Seventeen presses make a full SDL mapping for this controller")
	var config:=ConfigFile.new()
	check(config.load(QA_CFG)==OK and str(config.get_value("mappings",PS2_GUID,""))==saved,"The mapping is saved to controls.cfg (Input.add_joy_mapping restores it at startup)")
	check(game.ui.mode=="controls" and controls.pads[7].mapped=="saved","Mapping ends back on the Controls card, the controller now on its own mapping")
	check(game.ui.toast_label.text.contains("Controller mapped"),"...with a word that it worked")
	# Esc cancels; Space skips.
	game._on_command("pad_map_open")
	await frames(30)
	game.ui._input(key_event(KEY_SPACE))
	check(game.ui.map_index==1,"Space skips a button the pad does not have")
	game.ui._input(key_event(KEY_ESCAPE))
	await frames(2)
	check(game.ui.mode=="controls" and str(controls.mappings.get(PS2_GUID,""))==saved and game.ui.toast_label.text.contains("cancelled"),"Esc cancels and keeps the earlier mapping")
	# A skipped step left alone.
	game._on_command("pad_map_open")
	await frames(30)
	game.ui.map_idle=10.5
	await frames(2)
	check(game.ui.map_index==1,"A step left alone for 10 seconds is skipped")
	game.ui._input(key_event(KEY_ESCAPE))
	await frames(2)
	game._on_command("back_title")
	await frames(2)
	# Loading the file brings the mapping back.
	controls.mappings.clear()
	controls.load_controls()
	check(str(controls.mappings.get(PS2_GUID,""))==saved,"Mappings load from controls.cfg at startup")
	check(controls.steps_to_ask(7).is_empty(),"A controller whose buttons all have an answer is left in peace")
	# A file with a mapping from before the skills had buttons: it does not say what was asked.
	config=ConfigFile.new()
	config.load(QA_CFG)
	if config.has_section("asked"): config.erase_section("asked")
	config.save(QA_CFG)
	controls.mappings.clear()
	controls.load_controls()
	check(str(controls.mappings.get(PS2_GUID,""))==saved and controls.asked.is_empty(),"An older file with a mapping is read without an error")
	await new_buttons()
	controls.pads.erase(7)
	controls.mappings.clear()
	controls.asked.clear()
	DirAccess.remove_absolute(QA_CFG)
	controls.controls_path=controls.CONTROLS_FILE
	old_files()

# --- A mapping from before the three skills ------------------------------------------------------
const OLD_MAPPING:="a:b2,x:b3,y:b0,b:b1,rightshoulder:b7,leftshoulder:b6,start:b9,back:b8,dpup:h0.1,dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1"
## The mapping of a PS2-type pad on which somebody pushed the stick while the screen asked for buttons.
const MIXED_MAPPING:="a:-a1,x:-a0,y:b2,b:-a4,rightshoulder:b5,leftshoulder:b4,start:b9,back:b8,dpup:-a1,dpdown:+a1,dpleft:-a0,dpright:+a0,leftx:a0,lefty:a1"

func texts() -> String: return " | ".join(game.ui.overlay.find_children("*","Label",true,false).map(func(l) -> String: return l.text))

func new_buttons() -> void:
	controls.asked.clear()
	controls.mappings[PS2_GUID]=controls.mapping_string(PS2_GUID,"Twin USB Joystick",OLD_MAPPING)
	var open: Array=controls.steps_to_ask(7).map(func(step: Dictionary) -> String: return step.target)
	check(open==["lefttrigger","righttrigger","rightstick"],"A mapping from before the skills lacks three buttons %s" % str(open))
	controls.pads[7].mapped="saved"
	controls.pad_needs_mapping.emit(7)
	await frames(2)
	check(game.ui.mode=="pad_map_offer" and texts().contains("New buttons for your controller") and texts().contains("Dash Slash, Whirlwind, Secret Art"),"...and the game offers to ask for just these: "+texts().left(160))
	game._on_command("pad_map_start")
	await frames(30)
	check(game.ui.mode=="pad_map" and String(game.ui.map_prompt.text).begins_with("Press the button for DASH SLASH"),"The screen begins with the Dash Slash")
	check(String(game.ui.map_status.text)=="Step 1 of 3  ·  usually L2","...which is usually L2")
	game.ui._input(pad_event(2,true,7))
	check(game.ui.map_index==0,"A button that has its move already is not taken for a second one")
	for raw: int in [4,5,11]:
		game.ui._input(pad_event(raw,true,7))
		await frames(20)
	var saved: String=str(controls.mappings.get(PS2_GUID,""))
	check(saved.contains("lefttrigger:b4") and saved.contains("righttrigger:b5") and saved.contains("rightstick:b11") and saved.contains("a:b2") and saved.contains("lefty:a1") and controls.steps_to_ask(7).is_empty(),"Three presses, and the rest stays as it was mapped: "+saved.get_slice(",",2))
	# Somebody does not want to map them.
	controls.asked.clear()
	controls.mappings[PS2_GUID]=controls.mapping_string(PS2_GUID,"Twin USB Joystick",OLD_MAPPING)
	controls.pad_needs_mapping.emit(7)
	await frames(2)
	game._on_command("pad_map_keep")
	await frames(2)
	check(controls.steps_to_ask(7).is_empty() and str(controls.mappings[PS2_GUID]).contains("a:b2") and not str(controls.mappings[PS2_GUID]).contains("lefttrigger"),"\"Leave it as it is\" leaves it")
	controls.asked.clear()
	controls.mappings.clear()
	controls.load_controls()
	check(controls.mappings.has(PS2_GUID) and controls.steps_to_ask(7).is_empty(),"...and is remembered: the offer does not come back")
	# A mapping with the jump on the stick.
	controls.asked.clear()
	controls.mappings[PS2_GUID]=controls.mapping_string(PS2_GUID,"Twin USB Joystick",MIXED_MAPPING)
	check(controls.steps_to_ask(7).size()==controls.mapping_steps().size(),"A mapping with buttons on the left stick is asked for again from the first button")
	controls.pad_needs_mapping.emit(7)
	await frames(2)
	check(game.ui.mode=="pad_map_offer" and texts().contains("looks mixed up"),"...and the offer says why")
	game._on_command("pad_map_start")
	await frames(30)
	check(String(game.ui.map_prompt.text).begins_with("Press the button for JUMP") and game.ui.map_answers.is_empty(),"It begins with the jump and forgets the old answers")
	game.ui._input(key_event(KEY_ESCAPE))
	await frames(2)
	game._on_command("back_title")
	await frames(2)

## Bindings saved before the skills had buttons: the Dash Slash lies where the secret arts used to be.
func old_files() -> void:
	var keys: Callable=func(action: String) -> Array:
		return InputMap.action_get_events(action).filter(func(e) -> bool: return e is InputEventKey).map(func(e) -> int: return e.physical_keycode)
	controls.controls_path=QA_CFG
	var old: Callable=func(art_key: Key,change: Callable) -> void:
		controls.use_defaults()
		controls.save_controls()
		var file:=ConfigFile.new()
		file.load(QA_CFG)
		for action in ["dash_slash","whirlwind"]:
			file.erase_section_key("keyboard",action)
			file.erase_section_key("gamepad",action)
		file.set_value("keyboard","art",[{"key":art_key}])
		file.set_value("gamepad","art",[{"axis":JOY_AXIS_TRIGGER_LEFT}])
		change.call(file)
		file.save(QA_CFG)
		controls.use_defaults()
		controls.load_controls()
	old.call(KEY_I,func(_file: ConfigFile) -> void: pass)
	check(keys.call("dash_slash")==[KEY_I] and keys.call("whirlwind")==[KEY_O] and keys.call("art")==[KEY_P],"Bindings of version 2.8: the arts move over to P")
	check(has_axis("dash_slash",JOY_AXIS_TRIGGER_LEFT) and has_axis("whirlwind",JOY_AXIS_TRIGGER_RIGHT) and pad_buttons("art")==[JOY_BUTTON_RIGHT_STICK] and not has_axis("art",JOY_AXIS_TRIGGER_LEFT),"...and to R3")
	old.call(KEY_T,func(_file: ConfigFile) -> void: pass)
	check(keys.call("art")==[KEY_T] and keys.call("dash_slash")==[KEY_I],"Whoever had put them on another key keeps it")
	old.call(KEY_I,func(file: ConfigFile) -> void: file.set_value("keyboard","attack",[{"key":KEY_O}]))
	check(keys.call("attack")==[KEY_O] and keys.call("dash_slash")==[KEY_I] and keys.call("whirlwind").size()==1 and not keys.call("whirlwind").has(KEY_O),"A key of his own stays his: the Whirlwind takes one that is free (%s)" % str(keys.call("whirlwind")))
	old.call(KEY_I,func(file: ConfigFile) -> void: file.set_value("gamepad","dash",[{"axis":JOY_AXIS_TRIGGER_RIGHT}]))
	check(has_axis("dash",JOY_AXIS_TRIGGER_RIGHT) and not has_axis("whirlwind",JOY_AXIS_TRIGGER_RIGHT) and not controls.pad_names("whirlwind").is_empty(),"The same with a button: the dash keeps R2, the Whirlwind gets "+controls.pad_names("whirlwind"))
	controls.use_defaults()
	DirAccess.remove_absolute(QA_CFG)
	controls.controls_path=controls.CONTROLS_FILE

# --- During play ---------------------------------------------------------------------------------
func in_game() -> void:
	await game.begin_session("forest_edge",Vector2(400,600))
	await frames(10)
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	var p=game.player
	p.health.immune_left=1000
	# The pad in the player's hands is unplugged: the game pauses with a notice.
	controls.pads[0]={"name":"Wireless Controller","guid":"","known":true,"mapped":""}
	controls._input(pad_event(JOY_BUTTON_A,true))
	await frames(2)
	check(controls.gamepad and controls.device==0,"(the player is on the pad)")
	Input.joy_connection_changed.emit(0,false)
	await frames(2)
	check(paused and game.ui.mode=="pad_lost" and overlay_button("Continue")!=null,"Unplugging the controller in use pauses with \"Controller disconnected\"")
	check(game.ui.overlay.find_children("*","Label",true,false).any(func(l) -> bool: return String(l.text).contains("Wireless Controller")),"...naming the controller")
	Input.joy_connection_changed.emit(0,true)
	await frames(2)
	check(game.ui.mode=="pad_lost" and String(game.ui.lost_label.text).contains("is back"),"Plugging it back in says so and waits for a press")
	await pad_tap(JOY_BUTTON_A)
	check(not paused and game.ui.mode=="none","✕ (Continue) carries on")
	# A spare controller leaving does not pause.
	controls.pads[3]={"name":"Spare pad","guid":"","known":true,"mapped":""}
	Input.joy_connection_changed.emit(3,false)
	await frames(2)
	check(not paused and game.ui.mode=="none" and game.ui.toast_label.text.contains("Spare pad"),"A spare controller leaving only shows a notice")
	# An unknown controller arriving mid-game: the offer to map it.
	controls.pads[5]={"name":"Twin USB Joystick","guid":PS2_GUID,"known":false,"mapped":"fallback"}
	controls.pad_needs_mapping.emit(5)
	await frames(2)
	check(paused and game.ui.mode=="pad_map_offer" and overlay_button("Map its buttons")!=null and overlay_button("Keep the standard layout")!=null,"A controller Godot does not know pauses play with the offer to map it")
	game._on_command("pad_map_keep")
	await frames(2)
	check(not paused and game.ui.mode=="none" and not controls.waiting_for_mapping.has(5),"Keeping the standard layout goes straight back to play")
	controls.pads.erase(5)
	controls.pads.erase(3)
	# Vibration on hits, parries and guardian attacks.
	controls._input(pad_event(JOY_BUTTON_A,false))
	controls.gamepad=true
	controls.device=0
	var before: int=controls.rumbles
	game._on_player_damaged()
	check(controls.rumbles==before+1,"Taking a hit vibrates the controller")
	game._on_player_parried(p.global_position)
	check(controls.rumbles==before+2,"A parry vibrates it")
	game._on_hit_confirmed()
	check(controls.rumbles==before+3,"A cut that lands gives a light buzz")
	progress.flags.erase("kagemaru_defeated")
	progress.activate_checkpoint("kagemaru_arena",Vector2(170,600))
	await game.load_room("kagemaru_arena",Vector2(530,600))
	p.reset_at(Vector2(530,600))
	p.health.immune_left=1000
	controls.gamepad=true
	var b=game.room.boss
	for i in 400:
		if b.state=="attack": break
		await physics_frame
	var at_attack: int=controls.rumbles
	check(b.state=="attack" and controls.last_rumble.has("strong"),"A guardian's attack is felt in the controller")
	for i in 300:
		if b.state=="telegraph": break
		await physics_frame
	for i in 300:
		if b.state=="attack": break
		await physics_frame
	check(controls.rumbles>at_attack,"...every attack")
	controls.gamepad=false
	controls.pads.clear()
