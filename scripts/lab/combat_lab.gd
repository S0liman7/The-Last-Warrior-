class_name CombatLab
extends Node
## The test room of the combat: an opponent that never dies, every box of the hit detection drawn where
## it really is (BoxView), and what the two are doing written on the screen (LabPanel). At first a dummy
## stands there; every enemy of the road, every guardian and every named thief can take its place.
##
## It runs inside the real game, so what works here works on the road. Two ways in: press F5 and choose
## "Combat Test Room" on the title, or open scenes/combat_lab.tscn in Godot and press F6. Nothing that
## happens here is saved: his journey comes back when he leaves (pause menu).
const TITLE: String="Combat Test Room"
const ROOM: String="combat_lab"
const START:=Vector2(760,639)
const DUMMY: PackedScene=preload("res://scenes/lab_dummy.tscn")
## The keys of the test room. They join the Input Map when it opens and leave it when it closes.
const KEYS: Dictionary[String,Key]={"lab_boxes":KEY_1,"lab_again":KEY_2,"lab_spirit":KEY_3,"lab_slow":KEY_4,"lab_enemy":KEY_5,"lab_guardian":KEY_6,"lab_fights":KEY_7}
## Who comes in with key 5, one after the other. (With key 6: the guardians, and then the named thieves.)
const ENEMIES: Array[String]=["dummy","bandit","villager","archer","wolf","monk","komainu","yurei","ice_archer","elite","oni_guard"]
## What the moves are called on the screen; the others go by the name of their state.
const MOVES: Dictionary[String,String]={"Cut1":"Cut 1","Cut2":"Cut 2","Cut3":"Cut 3","AirCut1":"Air cut 1","AirCut2":"Air cut 2","AirCut3":"Air cut 3","RisingCut":"Rising Cut","FallingCut":"Slam","HeavyAttack":"Iaido Strike","WindBlade":"Wind Blade","DashSlash":"Dash Slash",
	"Throw":"Kunai","GroundSlam":"Earth Breaker","Heal":"Healing Breath","Art":"Secret Art","WallSlide":"Wall slide","Glide":"Lantern Drift"}
## States that are no move of a fight: they do not stand in the list of his last moves.
const QUIET: Array[String]=["Idle","Run","Fall","WallSlide","Glide"]
@export var foe_at:=Vector2(900,640)
## A guardian needs more room, and a ghost floats this high.
@export var guardian_x: float=1000.0
@export var ghost_height: float=40.0
## How fast time runs in slow motion.
@export_range(0.05,1.0) var slow_speed: float=0.25
## Blows that follow each other within this many seconds are one combo.
@export var combo_pause: float=1.2
## How many of his last moves are listed: the whole way from the ground to the air and back down.
@export var moves_listed: int=14

## Who stands there, by name, and whether he fights back. (The dummy never does.)
var who: String="dummy"
var fights: bool=false
var foe: Node2D
var boxes: BoxView
var panel: LabPanel
var open_now: bool=false
var slow: bool=false
## His last moves, the newest at the end.
var moves: Array[String]=[]
## The last blow the opponent took: its name, and its damage against his first cut (1 is 100%).
var last_blow: String=""
var last_share: float=0.0
## The combo on him: blows, damage, and the seconds left in which the next blow joins it.
var combo: int=0
var combo_share: float=0.0
var combo_left: float=0.0
var best_combo: int=0
## Presses of which nothing came (PressMemory), and the last of them.
var lost: int=0
var last_lost: String=""
## The move and the clock of the frame before: a move that starts again starts its clock again.
var _seen: String=""
var _seen_at: float=0.0
var _ronin: Node
@onready var game: Node2D=get_parent()

## The released game has no test room: it is offered only while the game runs from its project.
static func available() -> bool:
	return FileAccess.file_exists("res://project.godot")

static func open(main: Node) -> void:
	if main.has_node("CombatLab"): return
	var lab:=CombatLab.new()
	lab.name="CombatLab"
	main.add_child(lab)

func _ready() -> void:
	# (It goes on while the game is paused, only to let the menus run at full speed.)
	process_mode=Node.PROCESS_MODE_ALWAYS
	# It looks at a frame when everybody has finished with it.
	process_physics_priority=100
	# (Started with F6, the game around it is not ready yet.)
	if not game.is_node_ready(): await game.ready
	for action: String in KEYS:
		if not InputMap.has_action(action): InputMap.add_action(action)
		var event:=InputEventKey.new()
		event.physical_keycode=KEYS[action]
		InputMap.action_add_event(action,event)
	_put_the_journey_aside()
	boxes=BoxView.new()
	boxes.lab=self
	game.add_child(boxes)
	panel=LabPanel.new()
	panel.lab=self
	game.ui.hud.add_child(panel)
	await game.begin_session(ROOM,START)
	open_now=true

## Like the boss rush: while Progress.rush is true nothing is written, and Main puts the journey back
## when the title returns (end_boss_rush()). Here he knows every skill and wears nothing.
func _put_the_journey_aside() -> void:
	game.end_boss_rush()
	game.rush_backup=Progress.payload().duplicate(true)
	Progress.rush=true
	Progress.new_adventure()
	Progress.skills.assign(Progress.SKILL_IDS)
	Progress.checkpoint_room=ROOM
	Progress.checkpoint_position=START

func _process(_delta: float) -> void:
	# As a dash begins, the game sets the speed of time itself, and back to 1 a moment later.
	if slow and game.stop_left<=0.0: Engine.time_scale=1.0 if get_tree().paused else slow_speed

func _physics_process(delta: float) -> void:
	if not open_now or get_tree().paused: return
	if not game.playing:
		_close()
		return
	if game.busy or not is_instance_valid(game.room) or not is_instance_valid(game.player): return
	# (A room that is built again, after a fall, is empty.)
	if not is_instance_valid(foe): place_foe()
	if game.player!=_ronin:
		_ronin=game.player
		_ronin.presses.lost.connect(_on_press_lost)
	combo_left=maxf(0.0,combo_left-delta)
	_watch_moves()

func _unhandled_input(event: InputEvent) -> void:
	if not open_now or get_tree().paused or game.busy or not is_instance_valid(game.player): return
	if event.is_action_pressed("lab_boxes"): boxes.visible=not boxes.visible
	elif event.is_action_pressed("lab_again"): call_in(who)
	elif event.is_action_pressed("lab_spirit"): fill_spirit(game.player.ki<game.player.max_ki)
	elif event.is_action_pressed("lab_slow"): run_slowly(not slow)
	elif event.is_action_pressed("lab_enemy"): call_in(_next(ENEMIES))
	elif event.is_action_pressed("lab_guardian"): call_in(_next(guardians()))
	elif event.is_action_pressed("lab_fights"):
		fights=not fights
		call_in(who)

# --- The opponent ---------------------------------------------------------------------------------
func guardians() -> Array: return game.room.BOSS_SCENES.keys()+RoninArts.YOKAI.keys()+RoninQuests.CHAMPIONS.keys()

## Who follows in this list; its first one if it is somebody else's turn.
func _next(list: Array) -> String: return list[(list.find(who)+1)%list.size()]

## He comes in and stands at his place, whole. After a guardian or a thief the room is built anew: nothing that
## he set up, lit or called for is left in it.
func call_in(name_of: String) -> void:
	who=name_of
	if is_instance_valid(game.room.boss) or is_instance_valid(game.room.champion): await game.load_room(ROOM,START)
	place_foe()

func place_foe() -> void:
	if is_instance_valid(foe): foe.queue_free()
	if game.room.has_guardian(who): foe=_guardian()
	elif RoninQuests.CHAMPIONS.has(who): foe=game.room.spawn_champion(who,foe_at)
	elif who=="dummy": foe=game.room.place_enemy(DUMMY.instantiate(),foe_at)
	else: foe=game.room.spawn_enemy(who,foe_at-Vector2(0,ghost_height if who=="yurei" else 0.0))
	# Nobody dies here.
	foe.health.least=1
	if not fights: _hold_still()
	foe.get_node("Hurtbox").struck.connect(_on_foe_struck)
	combo=0
	combo_left=0.0
	lost=0

## A guardian with his bars, but without his greeting: the fight is on.
func _guardian() -> Node2D:
	game.room.place_guardian(who,guardian_x)
	game.room.encounter=true
	var boss=game.room.boss
	boss.awaken()
	boss.clock=boss.profile.intro_seconds
	game.ui.reveal_boss(boss.profile,boss.phase_thresholds)
	game.ui.boss_card.hide_card()
	return boss

## He only stands there. (A statue that sleeps, a raised shield or a ghost that fades away would be in the way.)
func _hold_still() -> void:
	if who=="dummy": return
	foe.peaceful=true
	if foe is SamuraiBoss: return
	foe.change("recover")
	foe.fade=1.0

## What he is doing, in words.
static func doing(foe: Node) -> String:
	if foe.getting_up(): return "down: nothing can hit it"
	if foe.tumble.tumbling(): return "in the air"
	if foe.has_method("can_be_launched") and foe.can_be_launched(): return "reeling: launch it now"
	return foe.state

func fill_spirit(full: bool) -> void:
	var p=game.player
	p.add_ki(p.max_ki if full else -p.max_ki)

func run_slowly(on: bool) -> void:
	slow=on
	if not on and game.stop_left<=0.0: Engine.time_scale=1.0

# --- What he is doing -----------------------------------------------------------------------------
## His move by name: "Cut 2", "Air cut 1", "Launcher", or the state he is in.
static func move_name(p: Node) -> String:
	# The same cut is the launcher from the ground, and carries him up in the air.
	if p.fsm.is_in("RisingCut") and not p.fsm.current.in_the_air: return "Launcher"
	return MOVES.get(p.fsm.state_name,p.fsm.state_name)

## Keeps the list of his last moves.
func _watch_moves() -> void:
	var p=game.player
	var name_now: String=move_name(p)
	var clock: float=p.fsm.current.elapsed
	if (name_now!=_seen or clock<_seen_at) and not QUIET.has(p.fsm.state_name):
		moves.append(name_now)
		if moves.size()>moves_listed: moves.pop_front()
	_seen=name_now
	_seen_at=clock

func _on_press_lost(action: String) -> void:
	lost+=1
	last_lost=action

func _on_foe_struck(hit: HitData,amount: float) -> void:
	var p=game.player
	last_blow=move_name(p)
	# What has left his hand is known by its own name: he may already be doing something else.
	if hit.thrown: last_blow="Kunai"
	elif hit.kind=="wind": last_blow="Wind Blade"
	elif hit.kind=="slam": last_blow="Earth Breaker"
	elif hit.kind=="shock": last_blow="Shockwave"
	elif QUIET.has(p.fsm.state_name): last_blow=hit.kind.capitalize()
	last_share=amount/maxf(.01,p.fsm.get_state("Cut1").cut.damage)
	if combo_left<=0.0:
		combo=0
		combo_share=0.0
	combo+=1
	combo_share+=last_share
	combo_left=combo_pause
	best_combo=maxi(best_combo,combo)
	# Side by side, so that quick blows do not cover each other.
	game.room.fx.note(foe.position+Vector2((combo%3-1)*36,-56-foe.profile.body_size.y-combo%2*14),"%d%%" % roundi(last_share*100.0),Color("ffd98a"))

# --- The way out ----------------------------------------------------------------------------------
## The title is back (Main has put the journey back already).
func _close() -> void:
	open_now=false
	run_slowly(false)
	for action: String in KEYS: InputMap.erase_action(action)
	boxes.queue_free()
	panel.queue_free()
	queue_free()
