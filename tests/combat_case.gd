extends SceneTree
## What the tests of the combat share: the game in the training dojo with nobody else in
## it, real key presses, and a few ways to wait and to measure. Each test extends this file, names
## itself in `label` and fills in checks().
## Test mode: nothing of the player's is written.
const ACTIONS: Array[String]=["move_left","move_right","jump","attack","heavy","parry","dash","skill","art","interact","ui_up","ui_down"]
var label: String="COMBAT"
var game
var progress
var p
var v
var count: int=0
var errors: int=0
## Presses of which nothing came, by button (count_lost_presses() starts it).
var lost: Array[String]=[]
## Named parts of the test to run (BOT_ONLY=one,two); empty runs everything.
var only: PackedStringArray=OS.get_environment("BOT_ONLY").split(",",false)

func wanted(part: String) -> bool: return only.is_empty() or only.has(part)

func _initialize() -> void: _run.call_deferred()

## Filled in by each test.
func checks() -> void: pass

func _run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(300,600))
	await enter("dojo",Vector2(300,639))
	await checks()
	print(label,": ",count," checks, ",errors," failures")
	release_all()
	progress.in_adventure=false
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	quit(0 if errors==0 else 1)

func check(value: bool,message: String) -> void:
	count+=1
	if value: print(label," PASS: ",message)
	else:
		errors+=1
		push_error(label+" FAIL: "+message)

# --- Time and keys --------------------------------------------------------------------------------
func frames(n: int) -> void:
	for i in n: await physics_frame

func until(condition: Callable,limit: int=180) -> bool:
	for i in limit:
		if condition.call(): return true
		await physics_frame
	return condition.call()

func press(action: String) -> void: Input.action_press(action)
func release(action: String) -> void: Input.action_release(action)

func release_all() -> void:
	for action in ACTIONS: Input.action_release(action)

func tap(action: String,hold: int=2) -> void:
	press(action)
	await frames(hold)
	release(action)

## A button pressed while up or down is held: "ui_up" and "attack" is the Rising Cut.
func aimed(direction: String,action: String) -> void:
	press(direction)
	await tap(action)
	release(direction)

func know_all() -> void:
	progress.skills.clear()
	for id in progress.SKILL_IDS: progress.skills.append(id)

# --- The place ------------------------------------------------------------------------------------
## Goes to a room and leaves the ronin alone in it.
func enter(room: String,at: Vector2) -> void:
	release_all()
	await game.load_room(room,at)
	await clear_enemies()
	p=game.player
	v=p.visual
	await stand(at.x,at.y)

## Stands him on the ground at x: rested, safe, facing right.
func stand(x: float,y: float=639.0) -> void:
	release_all()
	p.reset_at(Vector2(x,y))
	p.facing=1
	p.health.immune_left=1000
	await frames(12)
	p.dash_cooldown_left=0
	p.parry_cooldown_left=0

## An enemy on the dojo's floor that faces him. It only stands there unless it is `thinking`.
func spawn(kind: String,x: float,thinking: bool=false) -> Node:
	var actor=game.room.spawn_enemy(kind,Vector2(x,640))
	actor.facing=-1 if x>p.position.x else 1
	if not thinking: actor.set_physics_process(false)
	return actor

func clear_enemies() -> void:
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	await frames(2)

# --- Foes, presses and what is left of them -------------------------------------------------------
## Somebody who can be thrown about but does nothing himself: no guard, no answer, no step of his own. He
## lives through many cuts.
func target(kind: String,x: float) -> Node:
	var foe=spawn(kind,x,true)
	foe.profile=foe.profile.duplicate()
	foe.profile.awareness=0.0
	foe.profile.patrol_speed=0.0
	foe.profile.recovery_seconds=INF
	foe.profile.patience=99
	foe.health.configure(90)
	foe.set_vulnerable(true)
	foe.change("recover")
	await frames(4)
	return foe

## Everything it has lost so far, half points too.
func taken(foe: Node) -> float: return foe.health.maximum-foe.health.current+foe.health.wounds

## Presses buttons at set frames ([frame, button], [frame, button, direction] or [.., frames held], else 2) and
## gives back the states he went through in `limit` frames.
func play(keys: Array,limit: int,each_frame: Callable=Callable()) -> Array[String]:
	var seen: Array[String]=[p.fsm.state_name]
	var clock: float=0.0
	for tick in limit:
		for key: Array in keys:
			if key[0]+(key[3] if key.size()>3 else 2)==tick:
				release(key[1])
				if key.size()>2: release(key[2])
		for key: Array in keys:
			if key[0]==tick:
				if key.size()>2: press(key[2])
				press(key[1])
		await physics_frame
		if each_frame.is_valid(): each_frame.call(tick)
		# (A state that begins again starts its clock again.)
		if p.fsm.state_name!=seen[-1] or (p.fsm.current.elapsed<clock and p.fsm.state_name!="Dash"): seen.append(p.fsm.state_name)
		clock=p.fsm.current.elapsed
	release_all()
	return seen

func only_moves(seen: Array[String]) -> Array: return seen.filter(func(name: String) -> bool: return name not in ["Idle","Run","Fall"])

func count_lost_presses() -> void:
	p.presses.lost.connect(func(action: String) -> void: lost.append(action))

## A real key, or a button of a controller, as the system reports it.
func device(code: int,down: bool,pad: bool) -> void:
	var event: InputEvent
	if pad:
		event=InputEventJoypadButton.new()
		event.button_index=code
	else:
		event=InputEventKey.new()
		event.physical_keycode=code
		event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)

## What may be left over when a move has been broken off: nothing.
func left_over() -> Array[String]:
	var found: Array[String]=[]
	if p.katana.active: found.append("the blade is still out")
	if p.effects.ghosting: found.append("afterimages")
	if p.effects.charge_ratio>0.0: found.append("the glow of a charge")
	if p.visual.dash_tilt!=0.0: found.append("a tilted picture")
	if not p.presses.waiting.is_empty(): found.append("a press that waits")
	if p.collision_layer!=2 or p.collision_mask!=513: found.append("another collision layer")
	return found
