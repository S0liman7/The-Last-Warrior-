extends SceneTree
## Game feel: the Old Ronin stretches into jumps, dashes and cuts, squashes on landing (deeper from
## higher) and when struck, pinches as he turns, kicks up dust as he runs, and settles back to his
## exact pixels; the camera stays still under his cuts and shakes only for the launcher and the slam;
## guardians and enemies squash under blows, crouch into their warnings and stretch into attacks, pinch as they turn and breathe at rest.
## Test mode: nothing of the player's is written.
var game
var progress
var checks: int=0
var errors: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("FEEL PASS: ",message)
	else:
		errors+=1
		push_error("FEEL FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String,hold: int=2) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)

func settle(x: float=300) -> void:
	for action in ["move_left","move_right","jump","attack","heavy","parry","dash"]: Input.action_release(action)
	game.player.reset_at(Vector2(x,600))
	game.player.facing=1
	game.player.health.immune_left=1000
	await frames(40)

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(300,600))
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	var p=game.player
	var v=p.visual
	await settle()
	check(v.scale==Vector2.ONE,"At rest the ronin is drawn at exactly his own size")
	# Jump: a stretch upward.
	Input.action_press("jump")
	var tallest: float=0.0
	for i in 10:
		await physics_frame
		tallest=maxf(tallest,v.scale.y)
	Input.action_release("jump")
	check(tallest>1.05,"Jumping stretches him upward (%.2f)" % tallest)
	# Landing from a height: a squash, deeper than from a hop.
	await settle()
	p.position.y-=260
	var widest: float=0.0
	for i in 80:
		await physics_frame
		widest=maxf(widest,v.scale.x)
	check(widest>1.06,"Landing from a height squashes him (%.2f wide)" % widest)
	await frames(60)
	check(v.scale==Vector2.ONE,"He settles back to his exact size")
	# Dash: a stretch along the dash.
	await settle()
	await tap("dash")
	var longest: float=0.0
	for i in 5:
		await physics_frame
		longest=maxf(longest,v.scale.x)
	check(longest>1.08,"A dash stretches him along it (%.2f)" % longest)
	# A turn: a quick pinch.
	await settle()
	Input.action_press("move_left")
	var narrowest: float=1.0
	for i in 8:
		await physics_frame
		narrowest=minf(narrowest,v.scale.x)
	Input.action_release("move_left")
	check(narrowest<.96,"Turning around pinches him for a moment (%.2f)" % narrowest)
	# Running kicks up dust at each footfall.
	await settle()
	var steps: int=v.footfalls
	Input.action_press("move_right")
	await frames(50)
	Input.action_release("move_right")
	check(v.footfalls-steps>=3,"Running kicks up dust at each footfall (%d puffs)" % (v.footfalls-steps))
	# Struck: a squash.
	await settle()
	p.health.immune_left=0
	p.invulnerable_left=0
	p.health.damage(1,Vector2(-1,0))
	await frames(2)
	check(v.scale.y<.95,"A blow squashes him (%.2f tall)" % v.scale.y)
	p.health.restore()
	# The camera stays still when a cut lands. Only the launcher and the slam shake it.
	await settle()
	progress.settings.shake=true
	game.kick=Vector2.ZERO
	game.shake=0.0
	game._on_hit_confirmed()
	await frames(2)
	check(game.kick==Vector2.ZERO and game.shake==0.0 and p.camera.offset==Vector2.ZERO,"A cut that lands leaves the camera still")
	p.jolted.emit(4.0)
	var jolt: float=game.shake
	await frames(40)
	check(jolt==4.0 and game.shake<.5,"The launcher shakes it a little (%.1f), and it settles" % jolt)
	progress.settings.shake=false
	var moved: float=0.0
	p.jolted.emit(6.0)
	for i in 12:
		await frames(1)
		moved=maxf(moved,p.camera.offset.length())
	check(moved==0.0,"With camera shake off the camera never moves")
	# Enemies and guardians.
	progress.flags.erase("kagemaru_defeated")
	await game.load_room("kagemaru_arena",Vector2(530,600))
	p.reset_at(Vector2(530,600))
	p.health.immune_left=100000
	var b=game.room.boss
	var figure=b.get_node("Visual")
	for i in 400:
		if b.state!="intro" and b.state!="dormant": break
		await physics_frame
	# Breathing at rest.
	b.state="idle"
	b.clock=-30.0
	var low: float=2.0
	var high: float=0.0
	for i in 90:
		await physics_frame
		low=minf(low,figure.feel_scale.y)
		high=maxf(high,figure.feel_scale.y)
	check(high-low>.012 and high<1.03 and low>.97,"At rest a guardian breathes (%.3f-%.3f)" % [low,high])
	# A blow: a squash.
	b.health.immune_left=0
	b.health.damage(1,Vector2(1,0))
	await frames(2)
	check(figure.feel_scale.y<.95,"A blow squashes the guardian (%.2f tall)" % figure.feel_scale.y)
	await frames(40)
	# The warning crouches, the attack stretches.
	b.action="kunai"
	b.state="telegraph"
	b.clock=0
	b.begin_telegraph("kunai")
	await frames(2)
	check(figure.feel_scale.y<.98,"Its warning crouches into the wind-up (%.2f tall)" % figure.feel_scale.y)
	for i in 80:
		if b.state=="attack": break
		await physics_frame
	await frames(2)
	check(figure.feel_scale.x>1.03,"Its attack stretches into the blow (%.2f wide)" % figure.feel_scale.x)
	b.state="idle"
	b.clock=-30.0
	game.room.clear_boss_dangers()
	await frames(40)
	# A turn: the ronin steps behind the guardian, who turns to face him, with a pinch.
	var behind: float=b.position.x-140.0*b.facing
	p.reset_at(Vector2(clampf(behind,b.arena_left+20,b.arena_right-20),600))
	p.health.immune_left=100000
	var pinch: float=2.0
	var facing_before: int=b.facing
	for i in 12:
		await physics_frame
		pinch=minf(pinch,figure.feel_scale.x)
	check(b.facing!=facing_before and pinch<.97,"Turning to face the ronin pinches the guardian for a moment (%.2f)" % pinch)
	# The feel never changes a hit box: the hurtbox follows the profile, not the drawing.
	var hurt_size: Vector2=b.get_node("Hurtbox/CollisionShape2D").shape.size
	check(hurt_size==b.profile.hurt_size or hurt_size==b.profile.body_size+Vector2(8,6),"Squash and stretch are drawing only; the hurtbox keeps its size")
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("FEEL: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)
