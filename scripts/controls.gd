extends Node
## Controls: the game reads only InputMap actions, and this autoload looks after the bindings,
## the names prompts show, and the controllers themselves.
## - Prompts name what is bound right now: keyboard keys, or PlayStation buttons (✕ ○ □ △, L1, R1,
##   OPTIONS...) after a controller was used; they switch on the last input.
## - Rebinding for the keyboard and the controller, the stick dead zone and vibration on/off, all
##   saved to user://controls.cfg and loaded at startup (older user://controls.json keys are read
##   once). The project's InputMap holds the defaults: PS4 layout ✕ jump, □ attack, △ heavy (hold),
##   ○ dash, R1 parry, L1 Wind Blade (the action "skill"), L2 Dash Slash, R2 Whirlwind, R3 secret art,
##   OPTIONS pause, the touchpad (or SELECT) for the map.
## - Controllers come and go (Input.joy_connection_changed) and are named. One Godot does not know
##   gets a standard PS2-adapter layout and the "Map your controller" screen, whose answers become
##   an SDL mapping (Input.add_joy_mapping), saved per controller and restored at startup. When the
##   game has got new buttons since, or the mapping put buttons on the stick, it is offered again.
## - Vibration on hits, parries and guardian attacks; a pad without motors simply stays quiet.
signal device_changed(gamepad: bool)
signal bindings_changed
signal pad_connected(device: int,name: String,known: bool)
signal pad_disconnected(device: int,name: String)
signal pad_needs_mapping(device: int)
const CONTROLS_FILE:="user://controls.cfg"
const LEGACY_FILE:="user://controls.json"
## Actions the player may rebind on the keyboard. Escape (pause and back) stays fixed so the
## menus can always be reached.
const REBINDABLE: Array[String]=["move_left","move_right","jump","attack","heavy","parry","dash","skill","dash_slash","whirlwind","art","interact","map"]
## Actions the player may rebind on the controller. Movement (stick and D-pad left/right) and
## OPTIONS (pause and back) stay fixed for the same reason.
const PAD_REBINDABLE: Array[String]=["jump","attack","heavy","dash","parry","skill","dash_slash","whirlwind","art","interact","map"]
## Buttons a controller binding may not take: PS, OPTIONS, D-pad left and right.
const PAD_RESERVED: Array[int]=[JOY_BUTTON_GUIDE,JOY_BUTTON_START,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]
const MOVE_ACTIONS: Array[String]=["move_left","move_right"]
const DEFAULT_DEADZONE: float=0.2
## PlayStation names of the standard buttons (Godot's JOY_BUTTON_* indices, SDL layout).
const PS_BUTTONS: Dictionary={0:"✕",1:"○",2:"□",3:"△",4:"SHARE",5:"PS",6:"OPTIONS",7:"L3",8:"R3",9:"L1",10:"R1",11:"D-pad ↑",12:"D-pad ↓",13:"D-pad ←",14:"D-pad →",20:"TOUCHPAD"}
## On a pad without a touchpad (a PS2 pad through a USB adapter) these read differently.
const PS2_BUTTONS: Dictionary={4:"SELECT",6:"START"}
const PS_AXES: Dictionary={4:"L2",5:"R2"}
## SDL names of the standard buttons, used in mapping strings.
const SDL_BUTTONS: Dictionary={0:"a",1:"b",2:"x",3:"y",4:"back",5:"guide",6:"start",7:"leftstick",8:"rightstick",9:"leftshoulder",10:"rightshoulder",11:"dpup",12:"dpdown",13:"dpleft",14:"dpright",20:"touchpad"}
## The layout given to a controller Godot does not know. It matches most USB PS2 adapters ("Twin
## USB Joystick"): raw buttons 0-3 are △ ○ ✕ □, 4-7 L2 R2 L1 R1, 8 SELECT, 9 START, the D-pad on the hat.
const FALLBACK_MAPPING:="a:b2,b:b1,x:b3,y:b0,back:b8,start:b9,leftshoulder:b6,rightshoulder:b7,lefttrigger:b4,righttrigger:b5,leftstick:b10,rightstick:b11,dpup:h0.1,dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a2,righty:a3"
## Names that mark a controller with a touchpad (PS4 / PS5 layout).
const TOUCHPAD_NAMES: Array[String]=["ps4","dualshock 4","wireless controller","playstation 4","ps5","dualsense","playstation 5"]
var gamepad: bool=false
var device: int=0
## The project's own bindings per action, captured before any rebinding.
var defaults: Dictionary={}
var pad_defaults: Dictionary={}
## Stick dead zone of the movement actions (0.05-0.6).
var deadzone: float=DEFAULT_DEADZONE
var vibration: bool=true
## Connected controllers: device -> {name, guid, known, mapped ("", "saved" or "fallback")}.
var pads: Dictionary={}
## Mappings made with the "Map your controller" screen: guid -> SDL mapping string.
var mappings: Dictionary={}
## The standard buttons the screen has asked for so far, answered or not: guid -> names. (What is not in
## the list is a button the game has got since.)
var asked: Dictionary={}
## Controllers that arrived unknown, or with a mapping that lacks something, and wait for the mapping offer.
var waiting_for_mapping: Array[int]=[]
var controls_path: String=CONTROLS_FILE
var legacy_path: String=LEGACY_FILE
## The last vibration asked for, and how many (read by the tests).
var last_rumble: Dictionary={}
var rumbles: int=0
## The frame in which a key counts that was pressed together with the Windows key (see with_windows).
var _windows_frame: int=-1

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	for action in REBINDABLE: defaults[action]=_keyboard_events(action)
	for action in PAD_REBINDABLE: pad_defaults[action]=_pad_events(action)
	load_controls()
	_install_symbol_font()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	for id in Input.get_connected_joypads(): register_pad(id,false)

## The PlayStation shapes (✕ ○ □ △) come from a symbol font, at their proper size and in each
## label's colour. Without it Windows draws □ from a font where it is tiny.
func _install_symbol_font() -> void:
	var font: Font=ThemeDB.fallback_font
	if font==null or DisplayServer.get_name()=="headless": return
	if font.fallbacks.any(func(f: Font) -> bool: return f is SystemFont): return
	var symbols:=SystemFont.new()
	symbols.font_names=PackedStringArray(["Segoe UI Symbol","Noto Sans Symbols 2","Noto Sans Symbols","DejaVu Sans","Apple Symbols"])
	var list: Array[Font]=font.fallbacks.duplicate()
	list.insert(0,symbols)
	font.fallbacks=list

## A key pressed together with the Windows key belongs to Windows: Shift is the dash, and Win+Shift+S (a screenshot)
## must not throw him forward. It is only that one press, and never a button of a controller: if Windows keeps the
## release of its own key to itself, the game must not go deaf.
func with_windows() -> bool: return _windows_frame==Engine.get_physics_frames()

func _input(event: InputEvent) -> void:
	# (A press counts in the physics frame after it arrives.)
	if event is InputEventKey and event.pressed and event.meta_pressed and Input.is_key_pressed(KEY_META): _windows_frame=Engine.get_physics_frames()+1
	# The most recent deliberate press decides which names the prompts show.
	var pad: bool=gamepad
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value)>.5):
		pad=true
		device=event.device
	elif (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		pad=false
	if pad!=gamepad:
		gamepad=pad
		device_changed.emit(gamepad)

# --- Controllers --------------------------------------------------------------------------------
func _on_joy_connection_changed(id: int,connected: bool) -> void:
	if connected:
		register_pad(id,true)
		return
	var name: String=str(pads.get(id,{}).get("name","Controller"))
	pads.erase(id)
	waiting_for_mapping.erase(id)
	pad_disconnected.emit(id,name)

## The engine is asked about a controller only while it is connected; otherwise what was recorded
## when it arrived is used (asking about a missing device logs an engine error).
func _connected(id: int) -> bool:
	return Input.get_connected_joypads().has(id)

func _guid(id: int) -> String:
	return Input.get_joy_guid(id) if _connected(id) else str(pads.get(id,{}).get("guid",""))

func _known(id: int) -> bool:
	return Input.is_joy_known(id) if _connected(id) else bool(pads.get(id,{}).get("known",false))

## Records a controller, gives an unknown one its saved or standard layout, and announces it.
func register_pad(id: int,announce: bool) -> void:
	var name: String=Input.get_joy_name(id).strip_edges() if _connected(id) else ""
	if name.is_empty(): name="Controller"
	var guid: String=_guid(id)
	var known: bool=_known(id)
	var mapped: String=""
	if not guid.is_empty() and mappings.has(guid):
		Input.add_joy_mapping(mappings[guid],true)
		mapped="saved"
	elif not known and not guid.is_empty():
		Input.add_joy_mapping(mapping_string(guid,name,FALLBACK_MAPPING),true)
		mapped="fallback"
	pads[id]={"name":name,"guid":guid,"known":known,"mapped":mapped}
	if announce: pad_connected.emit(id,name,known)
	if mapped=="fallback" or (mapped=="saved" and not steps_to_ask(id).is_empty()):
		if not waiting_for_mapping.has(id): waiting_for_mapping.append(id)
		pad_needs_mapping.emit(id)

## The name of a connected controller ("" when there is none).
func pad_name(id: int=-1) -> String:
	if id<0: id=active_pad()
	return str(pads.get(id,{}).get("name",""))

## The controller in use: the last one pressed, or the first connected.
func active_pad() -> int:
	if pads.has(device): return device
	return pads.keys()[0] if not pads.is_empty() else -1

## "ps4" for a pad with a touchpad (and when no name is known), "ps2" for any other.
func pad_family(id: int=-1) -> String:
	var name: String=pad_name(id).to_lower()
	if name.is_empty() or name=="controller": return "ps4"
	for part in TOUCHPAD_NAMES:
		if name.contains(part): return "ps4"
	return "ps2"

# --- Names ---------------------------------------------------------------------------------------
func _keyboard_events(action: String) -> Array:
	if not InputMap.has_action(action): return []
	return InputMap.action_get_events(action).filter(func(e: InputEvent) -> bool: return e is InputEventKey or e is InputEventMouseButton)

func _pad_events(action: String) -> Array:
	if not InputMap.has_action(action): return []
	return InputMap.action_get_events(action).filter(func(e: InputEvent) -> bool: return e is InputEventJoypadButton or e is InputEventJoypadMotion)

static func event_name(event: InputEvent) -> String:
	if event is InputEventKey:
		var code: Key=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT: return "left-click"
			MOUSE_BUTTON_RIGHT: return "right-click"
			MOUSE_BUTTON_MIDDLE: return "middle-click"
		return "mouse %d" % event.button_index
	return "?"

## The PlayStation name of a standard button: ✕ ○ □ △, L1, R1, OPTIONS (START on a PS2 pad)...
func button_name(index: int) -> String:
	if pad_family()=="ps2" and PS2_BUTTONS.has(index): return PS2_BUTTONS[index]
	return PS_BUTTONS.get(index,"Button %d" % index)

func pad_event_name(event: InputEvent) -> String:
	if event is InputEventJoypadButton: return button_name(event.button_index)
	if event is InputEventJoypadMotion:
		if PS_AXES.has(event.axis): return PS_AXES[event.axis]
		return "Left stick" if event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y] else "Right stick"
	return "?"

## The controller binding of an action, by name. The map shows the touchpad on a PS4 pad and
## SELECT on a pad without one.
func pad_names(action: String) -> String:
	var events: Array=_pad_events(action)
	if events.is_empty(): return "unbound"
	var family: String=pad_family()
	for event in events:
		if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_TOUCHPAD and family!="ps4": continue
		return pad_event_name(event)
	return pad_event_name(events[0])

## The keys bound to one action, e.g. "J or left-click": the first key, then a mouse button if
## one is bound, otherwise the second key.
func key_names(action: String) -> String:
	var keys: Array[String]=[]
	var mice: Array[String]=[]
	for event in _keyboard_events(action):
		var name: String=event_name(event)
		var list: Array[String]=mice if event is InputEventMouseButton else keys
		if not list.has(name): list.append(name)
	var shown: Array[String]=[]
	if not keys.is_empty(): shown.append(keys[0])
	if not mice.is_empty(): shown.append(mice[0])
	elif keys.size()>1: shown.append(keys[1])
	return " or ".join(shown) if not shown.is_empty() else "unbound"

func _first_key(action: String) -> String:
	var events: Array=_keyboard_events(action)
	return event_name(events[0]) if not events.is_empty() else "unbound"

func _keyboard_label(action: String) -> String:
	match action:
		"move":
			var arrows: bool=_keyboard_events("move_left").any(func(e) -> bool: return e is InputEventKey and (e.physical_keycode==KEY_LEFT or e.keycode==KEY_LEFT))
			return _first_key("move_left")+" / "+_first_key("move_right")+(" or arrows" if arrows and _first_key("move_left")!="Left" else "")
		"advance": return _first_key("interact")+" or "+_first_key("jump")
		"up": return "W or ↑" if _free_key(KEY_W) else "↑"
		"down": return "S or ↓" if _free_key(KEY_S) else "↓"
		"pause": return "Escape"
		"back": return "Esc"
	return key_names(action)

func _pad_label(action: String) -> String:
	match action:
		"move": return "Left stick or D-pad"
		"up": return "↑"
		"down": return "↓"
		"advance": return pad_names("ui_accept")
		"back": return pad_names("ui_cancel")
		"pause": return pad_names("pause_game")
	return pad_names(action)

func label(action: String) -> String:
	return _pad_label(action) if gamepad else _keyboard_label(action)

func short(action: String) -> String:
	# For tight HUD lines: the first key name ("J or left-click" becomes "J"); pad names whole.
	return label(action) if gamepad else label(action).get_slice(" ",0)

## Names that texts may use in braces.
const TEXT_KEYS: Array[String]=["move","up","down","jump","attack","heavy","parry","dash","skill","dash_slash","whirlwind","art","interact","advance","map","pause","back"]

func expand(text: String) -> String:
	# Lore and tutorial copy uses {move}, {jump}, {attack}, {heavy}, {parry}, {dash}, {skill}, {dash_slash},
	# {whirlwind}, {art}, {interact}.
	var names: Dictionary={}
	for key in TEXT_KEYS: names[key]=label(key)
	return text.format(names)

## The same with the shortest names ("W + J"), for key caps and the HUD.
func short_text(text: String) -> String:
	var names: Dictionary={}
	for key in TEXT_KEYS: names[key]=short(key)
	return text.format(names)

# --- Aiming a technique ---------------------------------------------------------------------------
## Up (-1) or down (1) is held together with a button for some techniques: the arrows, W and S, the
## stick or the D-pad. W and S count only while the player has not bound them to another action.
func aim_y() -> int:
	var up: float=Input.get_action_raw_strength("ui_up")
	var down: float=Input.get_action_raw_strength("ui_down")
	if Input.is_physical_key_pressed(KEY_W) and _free_key(KEY_W): up=1.0
	if Input.is_physical_key_pressed(KEY_S) and _free_key(KEY_S): down=1.0
	var aim: float=down-up
	# On a stick, up and down must win over left and right (a clean diagonal still counts).
	var across: float=absf(Input.get_action_raw_strength("move_right")-Input.get_action_raw_strength("move_left"))
	return int(signf(aim)) if absf(aim)>=maxf(.5,across*.9) else 0

## The keys that aim a technique up and down, for the controls page.
func aim_keys() -> String:
	return _keyboard_label("up")+"   /   "+_keyboard_label("down")

func _free_key(code: Key) -> bool:
	for action in REBINDABLE:
		# W also reads signs by default; that does not take it away from aiming.
		if action!="interact" and _keyboard_events(action).any(func(e: InputEvent) -> bool: return e is InputEventKey and (e.physical_keycode==code or e.keycode==code)): return false
	return true

# --- Rebinding -----------------------------------------------------------------------------------
## Binds one key or mouse button to an action, replacing its keyboard bindings. A key already
## used by another action is handed over: that action takes this one's old key instead.
func rebind(action: String,event: InputEvent,save: bool=true) -> void:
	if not REBINDABLE.has(action) or not (event is InputEventKey or event is InputEventMouseButton): return
	var fresh: InputEvent=_clean(event)
	var previous: Array=_keyboard_events(action)
	for other in REBINDABLE:
		if other==action: continue
		for existing in _keyboard_events(other):
			if _same(existing,fresh):
				InputMap.action_erase_event(other,existing)
				if not previous.is_empty() and _keyboard_events(other).is_empty(): InputMap.action_add_event(other,previous[0])
	for old in previous: InputMap.action_erase_event(action,old)
	InputMap.action_add_event(action,fresh)
	if save: save_controls()
	bindings_changed.emit()

## Whether a controller press can become a binding (a button that is not reserved, or L2/R2).
func can_bind_pad(event: InputEvent) -> bool:
	return _clean_pad(event)!=null

## Binds one controller button (or trigger) to an action, replacing its controller bindings. A
## button already used by another action is handed over, as on the keyboard.
func rebind_pad(action: String,event: InputEvent,save: bool=true) -> void:
	if not PAD_REBINDABLE.has(action): return
	var fresh: InputEvent=_clean_pad(event)
	if fresh==null: return
	var previous: Array=_pad_events(action)
	for other in PAD_REBINDABLE:
		if other==action: continue
		for existing in _pad_events(other):
			if _same_pad(existing,fresh):
				InputMap.action_erase_event(other,existing)
				if not previous.is_empty() and _pad_events(other).is_empty(): InputMap.action_add_event(other,previous[0])
	for old in previous: InputMap.action_erase_event(action,old)
	InputMap.action_add_event(action,fresh)
	if save: save_controls()
	bindings_changed.emit()

## Everything on the Controls page back to the project's defaults: keys, buttons, dead zone and
## vibration. The file is rewritten with the defaults (controller mappings are kept).
func reset_bindings(save: bool=true) -> void:
	for action in REBINDABLE:
		for old in _keyboard_events(action): InputMap.action_erase_event(action,old)
		for event in defaults.get(action,[]): InputMap.action_add_event(action,event)
	for action in PAD_REBINDABLE:
		for old in _pad_events(action): InputMap.action_erase_event(action,old)
		for event in pad_defaults.get(action,[]): InputMap.action_add_event(action,event)
	deadzone=DEFAULT_DEADZONE
	vibration=true
	apply_deadzone()
	if save: save_controls()
	bindings_changed.emit()

## Test runs always play with the project's own controls, and never touch the player's file.
func use_defaults() -> void:
	reset_bindings(false)

func _clean(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var key:=InputEventKey.new()
		key.physical_keycode=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
		return key
	var button:=InputEventMouseButton.new()
	button.button_index=event.button_index
	return button

func _clean_pad(event: InputEvent) -> InputEvent:
	if event is InputEventJoypadButton:
		if PAD_RESERVED.has(event.button_index): return null
		var button:=InputEventJoypadButton.new()
		button.device=-1
		button.button_index=event.button_index
		return button
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT] and event.axis_value>.5:
		var trigger:=InputEventJoypadMotion.new()
		trigger.device=-1
		trigger.axis=event.axis
		trigger.axis_value=1.0
		return trigger
	return null

func _same(a: InputEvent,b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		var code_a: Key=a.physical_keycode if a.physical_keycode!=KEY_NONE else a.keycode
		var code_b: Key=b.physical_keycode if b.physical_keycode!=KEY_NONE else b.keycode
		return code_a==code_b
	if a is InputEventMouseButton and b is InputEventMouseButton: return a.button_index==b.button_index
	return false

func _same_pad(a: InputEvent,b: InputEvent) -> bool:
	if a is InputEventJoypadButton and b is InputEventJoypadButton: return a.button_index==b.button_index
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion: return a.axis==b.axis and signf(a.axis_value)==signf(b.axis_value)
	return false

# --- Dead zone and vibration --------------------------------------------------------------------
func set_deadzone(value: float,save: bool=true) -> void:
	deadzone=clampf(value,.05,.6)
	apply_deadzone()
	if save: save_controls()

func apply_deadzone() -> void:
	for action in MOVE_ACTIONS:
		if InputMap.has_action(action): InputMap.action_set_deadzone(action,deadzone)
	# Menus keep a firmer dead zone so a resting stick never scrolls them.
	for action in ["ui_left","ui_right","ui_up","ui_down"]:
		if InputMap.has_action(action): InputMap.action_set_deadzone(action,maxf(deadzone,.5))

func set_vibration(value: bool,save: bool=true) -> void:
	vibration=value
	if save: save_controls()

## A short vibration of the controller in use. Off when vibration is switched off or the player is
## on the keyboard; a pad without motors (many PS2 adapters) simply stays quiet.
func rumble(weak: float,strong: float,seconds: float) -> void:
	if not vibration or not gamepad: return
	last_rumble={"device":device,"weak":weak,"strong":strong,"seconds":seconds}
	rumbles+=1
	if DisplayServer.get_name()=="headless" or not Input.get_connected_joypads().has(device): return
	Input.start_joy_vibration(device,clampf(weak,0.0,1.0),clampf(strong,0.0,1.0),maxf(seconds,0.0))

# --- Mapping an unknown controller --------------------------------------------------------------
static func platform_name() -> String:
	match OS.get_name():
		"macOS": return "Mac OS X"
		"Linux","FreeBSD","NetBSD","OpenBSD","BSD": return "Linux"
		"Android": return "Android"
		"iOS": return "iOS"
	return "Windows"

## An SDL controller mapping: "<guid>,<name>,<bindings>,platform:<platform>,".
static func mapping_string(guid: String,name: String,body: String) -> String:
	var clean: String=name.replace(","," ").strip_edges()
	return "%s,%s,%s,platform:%s," % [guid,clean if not clean.is_empty() else "Controller",body,platform_name()]

## The steps of "Map your controller": what to press, and the standard button it becomes. An
## action's step targets the button that action is bound to now, so a rebinding still holds.
func mapping_steps() -> Array:
	var steps: Array=[]
	for pair in [["jump","JUMP"],["attack","ATTACK"],["heavy","HEAVY ATTACK"],["dash","DASH"],["parry","PARRY"],["skill","WIND BLADE"],["dash_slash","DASH SLASH"],["whirlwind","WHIRLWIND"],["art","SECRET ART"],["pause_game","PAUSE"],["map","MAP"]]:
		var target: String=_sdl_target(pair[0])
		if not target.is_empty(): steps.append({"prompt":"Press the button for "+pair[1],"target":target,"kind":"button","action":pair[0]})
	for pair in [["dpup","UP"],["dpdown","DOWN"],["dpleft","LEFT"],["dpright","RIGHT"]]:
		steps.append({"prompt":"Press %s on the D-pad" % pair[1],"target":pair[0],"kind":"dpad","action":""})
	steps.append({"prompt":"Push the left stick to the LEFT","target":"leftx","kind":"stick","action":""})
	steps.append({"prompt":"Push the left stick UP","target":"lefty","kind":"stick","action":""})
	return steps

## What is still to be asked about a controller the player has mapped: the buttons the game has got since,
## or every button again when some of them lie on the left stick (he could not walk without jumping).
func steps_to_ask(id: int) -> Array:
	var guid: String=_guid(id)
	if not mappings.has(guid): return []
	var steps: Array=mapping_steps()
	var answers: Dictionary=mapping_answers(mappings[guid])
	if not asked.has(guid) and mixed_up(answers): return steps
	return steps.filter(func(step: Dictionary) -> bool: return not answers.has(step.target) and not asked.get(guid,[]).has(step.target))

## What the player's own mapping of a controller says already.
func known_answers(id: int) -> Dictionary: return mapping_answers(mappings.get(_guid(id),""))

## The answers inside a mapping string: {standard button: raw binding}.
static func mapping_answers(mapping: String) -> Dictionary:
	var answers: Dictionary={}
	for part in mapping.split(",").slice(2):
		var pair: PackedStringArray=part.split(":")
		if pair.size()==2 and pair[0]!="platform": answers[pair[0]]=pair[1]
	return answers

## Whether a mapping has put a button on an axis of the left stick.
static func mixed_up(answers: Dictionary) -> bool:
	var stick: Array=[]
	for way in ["leftx","lefty"]:
		if answers.has(way): stick.append(str(answers[way]).trim_suffix("~"))
	return answers.keys().any(func(target) -> bool:
		if target in ["leftx","lefty","dpup","dpdown","dpleft","dpright"]: return false
		return str(answers[target]).trim_prefix("+").trim_prefix("-").trim_suffix("~") in stick)

func _sdl_target(action: String) -> String:
	var events: Array=_pad_events(action)
	# The map goes on SELECT: a PS2 pad has no touchpad.
	for event in events:
		if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_BACK: return "back"
	for event in events:
		if event is InputEventJoypadButton and SDL_BUTTONS.has(event.button_index) and event.button_index!=JOY_BUTTON_TOUCHPAD: return SDL_BUTTONS[event.button_index]
	for event in events:
		if event is InputEventJoypadMotion and event.axis==JOY_AXIS_TRIGGER_LEFT: return "lefttrigger"
		if event is InputEventJoypadMotion and event.axis==JOY_AXIS_TRIGGER_RIGHT: return "righttrigger"
	return ""

## What a raw press from an unmapped controller becomes in a mapping, for one step: "b3" (button),
## "h0.1" (hat), "a1" / "a0~" (a stick axis, ~ when reversed), "+a2" / "-a2" (an axis used as a
## button; never one of the left stick). "" when the press does not fit the step.
func raw_binding(step: Dictionary,event: InputEvent) -> String:
	if event is InputEventJoypadButton and event.pressed:
		if step.kind=="stick": return ""
		if step.kind=="dpad" and event.button_index in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
			# Without a mapping Godot reports a hat as the D-pad buttons.
			return {JOY_BUTTON_DPAD_UP:"h0.1",JOY_BUTTON_DPAD_DOWN:"h0.4",JOY_BUTTON_DPAD_LEFT:"h0.8",JOY_BUTTON_DPAD_RIGHT:"h0.2"}[event.button_index]
		return "b%d" % event.button_index
	if event is InputEventJoypadMotion and absf(event.axis_value)>.6:
		match step.kind:
			"stick": return "a%d" % event.axis if event.axis_value<0 else "a%d~" % event.axis
			"dpad": return ("-a%d" if event.axis_value<0 else "+a%d") % event.axis
		if event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]: return ""
		return "+a%d" % event.axis if event.axis_value>0 else "-a%d" % event.axis
	return ""

## Lifts a controller's mapping so its raw buttons reach the mapping screen.
func begin_mapping(id: int) -> void:
	var guid: String=_guid(id)
	if not guid.is_empty() and _connected(id): Input.remove_joy_mapping(guid)

## Puts back the mapping a controller had before an abandoned mapping.
func cancel_mapping(id: int) -> void:
	var guid: String=_guid(id)
	if guid.is_empty(): return
	if mappings.has(guid): Input.add_joy_mapping(mappings[guid],true)
	elif not _known(id): Input.add_joy_mapping(mapping_string(guid,pad_name(id),FALLBACK_MAPPING),true)

## Builds the mapping from the screen's answers ({target: raw binding}), applies it and saves it.
## Returns the mapping string.
func save_mapping(id: int,answers: Dictionary) -> String:
	var guid: String=_guid(id)
	var name: String=pad_name(id)
	if name.is_empty(): name="Controller"
	var parts: Array[String]=[]
	for target in answers: parts.append("%s:%s" % [target,answers[target]])
	var mapping: String=mapping_string(guid,name,",".join(parts))
	if not guid.is_empty():
		Input.add_joy_mapping(mapping,true)
		mappings[guid]=mapping
		asked[guid]=_targets()
		if pads.has(id): pads[id].mapped="saved"
	waiting_for_mapping.erase(id)
	save_controls()
	return mapping

func _targets() -> Array: return mapping_steps().map(func(step: Dictionary) -> String: return step.target)

## The player keeps the layout as it is. (A mapping of his own is not offered again for the same buttons.)
func keep_layout(id: int) -> void:
	waiting_for_mapping.erase(id)
	var guid: String=_guid(id)
	if not mappings.has(guid): return
	asked[guid]=_targets()
	save_controls()

# --- Saving --------------------------------------------------------------------------------------
func save_controls() -> void:
	# Test runs never write the player's file (a test may point controls_path at a QA file).
	if Progress.test_mode and controls_path==CONTROLS_FILE: return
	var config:=ConfigFile.new()
	for action in REBINDABLE:
		var keys: Array=[]
		for event in _keyboard_events(action):
			if event is InputEventKey: keys.append({"key":int(event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode)})
			else: keys.append({"mouse":int(event.button_index)})
		config.set_value("keyboard",action,keys)
	for action in PAD_REBINDABLE:
		var buttons: Array=[]
		for event in _pad_events(action):
			if event is InputEventJoypadButton: buttons.append({"button":int(event.button_index)})
			else: buttons.append({"axis":int(event.axis),"value":signf(event.axis_value)})
		config.set_value("gamepad",action,buttons)
	config.set_value("options","deadzone",deadzone)
	config.set_value("options","vibration",vibration)
	for guid in mappings:
		config.set_value("mappings",guid,mappings[guid])
		if asked.has(guid): config.set_value("asked",guid,asked[guid])
	config.save(controls_path)

func load_controls() -> void:
	var config:=ConfigFile.new()
	if FileAccess.file_exists(controls_path) and config.load(controls_path)==OK:
		_move_the_arts(config)
		for action in REBINDABLE:
			var events: Array=_keyboard_from(config.get_value("keyboard",action,[]))
			if events.is_empty(): continue
			for old in _keyboard_events(action): InputMap.action_erase_event(action,old)
			for event in events: InputMap.action_add_event(action,event)
		for action in PAD_REBINDABLE:
			var events: Array=_pad_from(config.get_value("gamepad",action,[]))
			if events.is_empty(): continue
			for old in _pad_events(action): InputMap.action_erase_event(action,old)
			for event in events: InputMap.action_add_event(action,event)
		_settle_new_actions(config)
		var zone=config.get_value("options","deadzone",DEFAULT_DEADZONE)
		if (zone is float or zone is int) and is_finite(float(zone)): deadzone=clampf(float(zone),.05,.6)
		var buzz=config.get_value("options","vibration",true)
		if buzz is bool: vibration=buzz
		mappings={}
		asked={}
		if config.has_section("mappings"):
			for guid in config.get_section_keys("mappings"):
				var mapping=config.get_value("mappings",guid,"")
				if mapping is String and mapping.begins_with(guid+","):
					mappings[guid]=mapping
					Input.add_joy_mapping(mapping,true)
					var list=config.get_value("asked",guid,[]) if config.has_section_key("asked",guid) else null
					if list is Array: asked[guid]=list
	elif FileAccess.file_exists(legacy_path):
		_load_legacy()
	apply_deadzone()

## The Dash Slash has taken over the button of the secret arts (I, L2). A file from before that, in which
## the arts are still where they used to be, is read as if it did not know them: they take their new place.
func _move_the_arts(config: ConfigFile) -> void:
	if not config.has_section_key("keyboard","dash_slash"):
		var keys: Array=_keyboard_from(config.get_value("keyboard","art",[]))
		if keys.size()==1 and _same(keys[0],_keyboard_from([{"key":KEY_I}])[0]): config.erase_section_key("keyboard","art")
	if not config.has_section_key("gamepad","dash_slash"):
		var buttons: Array=_pad_from(config.get_value("gamepad","art",[]))
		if buttons.size()==1 and _same_pad(buttons[0],_pad_from([{"axis":JOY_AXIS_TRIGGER_LEFT}])[0]): config.erase_section_key("gamepad","art")

## An action the file does not know yet (it is newer than the file) keeps its default key and button,
## unless the player has given them to something else: then it takes the first one that is free.
const SPARE_KEYS: Array[Key]=[KEY_I,KEY_O,KEY_P,KEY_Y,KEY_H,KEY_G,KEY_N,KEY_B]
func _settle_new_actions(config: ConfigFile) -> void:
	for action in REBINDABLE:
		if config.has_section_key("keyboard",action) or not config.has_section("keyboard"): continue
		var taken: Callable=func(event: InputEvent) -> bool:
			return REBINDABLE.any(func(other: String) -> bool: return other!=action and _keyboard_events(other).any(func(e: InputEvent) -> bool: return _same(e,event)))
		for event in _keyboard_events(action):
			if taken.call(event): InputMap.action_erase_event(action,event)
		for code in SPARE_KEYS:
			if not _keyboard_events(action).is_empty(): break
			var key:=InputEventKey.new()
			key.physical_keycode=code
			if not taken.call(key): InputMap.action_add_event(action,key)
	for action in PAD_REBINDABLE:
		if config.has_section_key("gamepad",action) or not config.has_section("gamepad"): continue
		var taken: Callable=func(event: InputEvent) -> bool:
			return PAD_REBINDABLE.any(func(other: String) -> bool: return other!=action and _pad_events(other).any(func(e: InputEvent) -> bool: return _same_pad(e,event)))
		for event in _pad_events(action):
			if taken.call(event): InputMap.action_erase_event(action,event)
		for spare: InputEvent in _pad_from([{"axis":JOY_AXIS_TRIGGER_LEFT},{"axis":JOY_AXIS_TRIGGER_RIGHT},{"button":JOY_BUTTON_LEFT_STICK},{"button":JOY_BUTTON_RIGHT_STICK}]):
			if not _pad_events(action).is_empty(): break
			if not taken.call(spare): InputMap.action_add_event(action,spare)

func _keyboard_from(list) -> Array:
	var events: Array=[]
	if not list is Array: return events
	for item in list:
		if item is Dictionary and (item.get("key") is float or item.get("key") is int) and int(item.key)>0:
			var key:=InputEventKey.new()
			key.physical_keycode=int(item.key) as Key
			events.append(key)
		elif item is Dictionary and (item.get("mouse") is float or item.get("mouse") is int) and int(item.mouse) in [1,2,3,8,9]:
			var button:=InputEventMouseButton.new()
			button.button_index=int(item.mouse) as MouseButton
			events.append(button)
	return events

func _pad_from(list) -> Array:
	var events: Array=[]
	if not list is Array: return events
	for item in list:
		if item is Dictionary and (item.get("button") is float or item.get("button") is int) and int(item.button)>=0 and int(item.button)<=20 and not PAD_RESERVED.has(int(item.button)):
			var button:=InputEventJoypadButton.new()
			button.device=-1
			button.button_index=int(item.button) as JoyButton
			events.append(button)
		elif item is Dictionary and (item.get("axis") is float or item.get("axis") is int) and int(item.axis) in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
			var trigger:=InputEventJoypadMotion.new()
			trigger.device=-1
			trigger.axis=int(item.axis) as JoyAxis
			trigger.axis_value=1.0
			events.append(trigger)
	return events

func _load_legacy() -> void:
	# Key bindings saved by 2.1 and earlier (user://controls.json); written to controls.cfg next time.
	var parser:=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(legacy_path))!=OK or not parser.data is Dictionary: return
	var known:=ConfigFile.new()
	for action in REBINDABLE:
		var events: Array=_keyboard_from(parser.data.get(action))
		if events.is_empty(): continue
		known.set_value("keyboard",action,true)
		for old in _keyboard_events(action): InputMap.action_erase_event(action,old)
		for event in events: InputMap.action_add_event(action,event)
	_settle_new_actions(known)
