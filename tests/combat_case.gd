extends SceneTree
## What the tests of the combat (version 2.5) share: the game in the training dojo with nobody else in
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
