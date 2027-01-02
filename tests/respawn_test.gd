extends SceneTree
## After the ronin dies and retries from a shrine, his katana must still hurt enemies and
## bosses: three deaths in a row, and deaths during an attack, a dash, a parry and the freeze of a hit.
## Every check uses real input for the cut. QA save path only.
const QA_SAVE:="user://qa-respawn.json"
var game
var progress
var checks: int=0
var errors: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("RESPAWN PASS: ",message)
	else:
		errors+=1
		push_error("RESPAWN FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)

func die_and_retry() -> void:
	var p=game.player
	p.health.immune_left=0
	p.invulnerable_left=0
	p.health.damage(p.health.maximum)
	for i in 150:
		if game.ui.mode=="death": break
		await physics_frame
	game._on_command("retry")
	for i in 120:
		if not game.busy and not paused: break
		await physics_frame
	await frames(4)

func enemies() -> Array:
	return get_nodes_in_group("enemies").filter(func(e) -> bool: return is_instance_valid(e) and not e.health.dead)

## Puts the ronin beside the nearest living enemy, facing it, and cuts with the real button.
func cut_nearest(label: String) -> void:
	var p=game.player
	var all: Array=enemies()
	check(not all.is_empty(),label+": the shrine room has living enemies")
	if all.is_empty(): return
	var target=all[0]
	check(not target.aborted and target.active and target.get_node("Hurtbox").collision_layer==16,label+": the enemy is awake and can be struck (not frozen by the fall)")
	var hp: int=target.health.current
	p.position=target.position+Vector2(-44,-1)
	p.velocity=Vector2.ZERO
	p.facing=1
	target.health.immune_left=0
	await frames(2)
	await tap("attack")
	await frames(16)
	check(not is_instance_valid(target) or target.health.current<hp,label+": a katana cut after the respawn hurts the enemy (%d -> %d)" % [hp,target.health.current if is_instance_valid(target) else 0])

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	# The forest shrine room has bandits; dying here and retrying rebuilds them.
	await game.begin_session("forest_edge",Vector2(400,600))
	progress.activate_checkpoint("forest_edge",Vector2(170,600))
	await frames(10)
	for death in 3:
		await die_and_retry()
		check(game.room_id=="forest_edge" and not game.player.health.dead and game.player.fsm.state_name in ["Idle","Fall","Run"],"Death %d: back at the shrine, alive, in a normal state" % (death+1))
		check(is_equal_approx(Engine.time_scale,1.0) and not paused,"Death %d: time runs normally again" % (death+1))
		await cut_nearest("Death %d" % (death+1))
	# Dying in the middle of an action.
	for action in ["attack","dash","parry"]:
		var p=game.player
		p.position=Vector2(600,639)
		p.velocity=Vector2.ZERO
		await frames(3)
		Input.action_press(action)
		await frames(3)
		check(p.fsm.state_name==action.capitalize() or (action=="attack" and p.cutting()),"The ronin is mid-%s when the killing blow lands (state %s)" % [action,p.fsm.state_name])
		await die_and_retry()
		Input.action_release(action)
		await cut_nearest("Death during a "+action)
	# Dying while a hit holds him still, and in the breath the world holds as a dash begins.
	game.player.freeze(.5,[game.player])
	game._hold_world(.5)
	await die_and_retry()
	check(is_equal_approx(Engine.time_scale,1.0) and not game.player.hit_freeze.holding,"A death in the freeze of a hit: after it time runs, and so does he")
	await cut_nearest("Death in a freeze")
	# The second safeguard: an enemy that stood down when the ronin fell (hurtbox off) stands back
	# up by itself once he is alive in its room again.
	var standing: Array=enemies()
	if not standing.is_empty():
		var enemy=standing[0]
		enemy.abort_encounter()
		check(enemy.aborted and enemy.get_node("Hurtbox").collision_layer==0,"An enemy stands down, hurtbox off, when its encounter is aborted")
		await frames(3)
		check(not enemy.aborted and enemy.active and enemy.get_node("Hurtbox").collision_layer==16,"The same enemy stands back up while the ronin is alive in its room")
		await cut_nearest("After an enemy stood down and back up")
	# Dying, returning to the title, then continuing the journey (a fresh ronin is created).
	var old_player=game.player
	old_player.health.immune_left=0
	old_player.invulnerable_left=0
	old_player.health.damage(old_player.health.maximum)
	for i in 150:
		if game.ui.mode=="death": break
		await physics_frame
	game._on_command("return_title")
	await frames(3)
	check(game.ui.mode=="title" and not paused,"Return to Title from the death screen reaches the title, unpaused")
	# Test mode never writes the real save, so the QA save file stands in for it.
	progress._atomic_write(QA_SAVE,progress.payload())
	game._on_command("continue")
	for i in 200:
		if game.playing and not game.busy and is_instance_valid(game.player): break
		await physics_frame
	await frames(4)
	check(is_instance_valid(game.player) and game.player!=old_player and game.player.is_in_group("player") and not game.player.health.dead,"Continue builds a fresh, living ronin in the player group")
	if not is_instance_valid(game.player):
		finish()
		return
	check(get_nodes_in_group("player").size()==1,"Exactly one ronin is in the player group after Continue")
	await cut_nearest("After returning to the title and continuing")
	# Bosses after a death: the guardian of the Moonlit Clearing and a mini-boss.
	for pair in [["kagemaru_arena","kagemaru"],["spider_nest","jorogumo"]]:
		progress.flags.erase(pair[1]+"_defeated")
		progress.activate_checkpoint(pair[0],Vector2(170,600))
		await game.load_room(pair[0],Vector2(170,600))
		await die_and_retry()
		var p=game.player
		p.position=Vector2(530,639)
		await frames(4)
		var boss=game.room.boss
		for i in 300:
			if boss.active: break
			await physics_frame
		check(boss.active and boss.accepts_hit(),pair[1]+": after a death the duel starts again")
		# Hold the guardian still (a free-hit window) beside the ronin, then cut with the real button.
		boss._enter_stagger()
		var hp: int=boss.health.current
		var side: float=1.0
		p.position=Vector2(boss.position.x-48,639)
		p.facing=1
		if boss.flying(): boss.position.y=boss.floor_y-20
		boss.health.immune_left=0
		await frames(2)
		await tap("attack")
		await frames(16)
		check(boss.health.current<hp,pair[1]+": a katana cut after the respawn hurts the boss (%d -> %d)" % [hp,boss.health.current])
	finish()

func finish() -> void:
	DirAccess.remove_absolute(QA_SAVE)
	progress.save_path=progress.SAVE_FILE
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("RESPAWN: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)
