extends SceneTree
## The moving parts of the road (version 2.6), one after another on flat ground: swinging logs,
## springs, dart masks, bells and gates, jets of fire, drifting lanterns, will-o'-wisps, icicles,
## rising air, the rising fire and ambushes. Each must warn, hurt only when it should, cost one seal,
## and let a dash through. Test mode: nothing of the player's is written.
const QA_SAVE:="user://qa-traps.json"
const ACTIONS: Array[String]=["move_left","move_right","jump","attack","heavy","parry","dash","skill","interact","ui_up","ui_down"]
var game
var progress
var p
var room
var checks: int=0
var errors: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("TRAPS PASS: ",message)
	else:
		errors+=1
		push_error("TRAPS FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame
func on(action: String) -> void: Input.action_press(action)
func off(action: String) -> void: Input.action_release(action)
func release_all() -> void:
	for action in ACTIONS: Input.action_release(action)
func until(condition: Callable,limit: int=240) -> bool:
	for i in limit:
		if condition.call(): return true
		await physics_frame
	return condition.call()

## An empty, flat clearing with one trap (or none) and a rested ronin.
func field(kind: String="",at:=Vector2(1000,640),options: Dictionary={},stand:=Vector2(700,639)):
	release_all()
	for trap in room.traps: trap.free()
	room.traps.clear()
	room.updrafts.clear()
	for enemy in get_nodes_in_group("enemies"): enemy.free()
	for shot in get_nodes_in_group("projectiles"): shot.free()
	p.reset_at(stand)
	p.position=stand
	p.facing=1
	p.health.immune_left=0
	await frames(3)
	return room.place_trap(kind,at,options) if not kind.is_empty() else null

func hurt_by(limit: int=240) -> int:
	var before: int=p.health.current
	await until(func() -> bool: return p.health.current<before,limit)
	return before-p.health.current

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	progress.set_flag("kagemaru_defeated")
	progress.skills.assign(progress.SKILL_IDS)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("kagemaru_arena",Vector2(700,600))
	p=game.player
	room=game.room
	await frames(30)
	check(room.boss==null,"The clearing is empty")
	await log_checks()
	await spring_checks()
	await dart_checks()
	await gate_checks()
	await jet_checks()
	await lantern_checks()
	await wisp_checks()
	await icicle_checks()
	await updraft_checks()
	await fire_checks()
	await ambush_checks()
	await cut_checks()
	release_all()
	print("TRAPS: ",checks," checks, ",errors," failures")
	DirAccess.remove_absolute(QA_SAVE)
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	quit(0 if errors==0 else 1)

func log_checks() -> void:
	var trap=await field("log",Vector2(1000,400),{"rope":200.0,"beat":2.6})
	var left: float=0.0
	var right: float=0.0
	for i in 160:
		await physics_frame
		left=minf(left,trap.bob.x)
		right=maxf(right,trap.bob.x)
	check(left< -150 and right>150 and trap.bob.y<=200.5,"A log swings %d px to each side on its ropes" % right)
	p.position=Vector2(1000,639)
	p.velocity=Vector2.ZERO
	check(await hurt_by()==1,"It costs a man in its way one seal")
	# Through it with a dash.
	trap=await field("log",Vector2(1000,400),{"rope":200.0,"beat":2.6},Vector2(850,639))
	await until(func() -> bool: return trap.bob.x>90 and trap.speed<0,200)
	await until(func() -> bool: return trap.bob.x<40,60)
	on("move_right")
	on("dash")
	await frames(12)
	check(p.health.current==p.health.maximum and p.position.x>930,"A dash goes through it unharmed")
	release_all()
	# Hanging still at the end of its swing, it hurts nobody.
	trap=await field("log",Vector2(1000,400),{"rope":200.0,"beat":2.6},Vector2(400,639))
	await until(func() -> bool: return absf(trap.speed)<40 and trap.bob.x>100,200)
	check(trap.strike(Rect2(p.position-Vector2(20,40),Vector2(40,40)),Vector2.RIGHT)==1,"(The strike itself reaches him)")
	# A foe who walks into it.
	trap=await field("log",Vector2(1000,400),{"rope":200.0,"beat":2.6},Vector2(400,639))
	var straw=room.spawn_enemy("bandit",Vector2(1000,640))
	await until(func() -> bool: return straw.health.current<straw.health.maximum,200)
	check(straw.health.current==straw.health.maximum-trap.FOE_DAMAGE,"Foes are struck by it too")

## A trap has no blade that could meet his: what strikes him in the middle of a cut wounds him. (Its strike() is
## something it does. Once it was taken for a blade, and the game stopped there.)
func cut_checks() -> void:
	for kind: String in ["log","jet","icicle","wisp"]:
		for front: bool in [true,false]:
			var trap=await field(kind,Vector2(1700,400))
			on("attack")
			await frames(2)
			off("attack")
			var cutting: bool=await until(func() -> bool: return p.katana.active,30)
			var before: int=p.health.current
			trap.strike(Rect2(p.position-Vector2(20,40),Vector2(40,40)),Vector2.LEFT if front else Vector2.RIGHT)
			await frames(2)
			check(cutting and p.health.current==before-1 and not p.katana.active,"A %s strikes him in the middle of a cut, %s: one seal, and the cut is over" % [kind,"from in front" if front else "from behind"])
			await frames(30)

func spring_checks() -> void:
	var trap=await field("spring",Vector2(1000,640),{"lift":900.0},Vector2(1000,520))
	await until(func() -> bool: return p.velocity.y< -700,60)
	check(p.velocity.y< -700 and p.air_jumps==1,"Landing on a spring throws him up, with his second jump ready")
	var top: float=p.position.y
	for i in 60:
		await physics_frame
		top=minf(top,p.position.y)
	check(640-top>205 and 640-top<270,"About %d px high" % (640-top))
	trap=await field("spring",Vector2(1000,640),{"lift":900.0},Vector2(900,639))
	on("move_right")
	await frames(50)
	check(p.position.x>1060 and p.is_on_floor(),"Walking over it does nothing")
	trap=await field("spring",Vector2(1000,640),{"lift":900.0},Vector2(1000,440))
	on("ui_down")
	on("attack")
	await until(func() -> bool: return p.velocity.y< -700,60)
	release_all()
	var hard: float=p.position.y
	for i in 60:
		await physics_frame
		hard=minf(hard,p.position.y)
	check(640-hard>640-top+30,"A Falling Cut onto it throws him higher (%d px)" % (640-hard))

func dart_checks() -> void:
	var trap=await field("dart",Vector2(1200,600),{"dir":Vector2.LEFT,"beat":2.0})
	var hot: float=0.0
	for i in 200:
		if not get_nodes_in_group("projectiles").is_empty(): break
		hot=maxf(hot,trap.heat())
		await physics_frame
	check(trap.shots>0 and hot>.8,"A mask's eyes burn before its dart comes")
	p.health.immune_left=0
	check(await hurt_by(200)==1,"The dart costs one seal")
	for shot in get_nodes_in_group("projectiles"): shot.free()
	p.reset_at(Vector2(1000,639))
	p.facing=1
	await until(func() -> bool: return not get_nodes_in_group("projectiles").is_empty(),200)
	var shot=get_nodes_in_group("projectiles")[0]
	await until(func() -> bool: return not is_instance_valid(shot) or shot.position.x-p.position.x<62,200)
	on("parry")
	await frames(3)
	off("parry")
	await frames(12)
	check(is_instance_valid(shot) and shot.deflected and shot.motion.x>0,"And can be parried back")
	trap=await field("dart",Vector2(1600,600),{"dir":Vector2.LEFT,"beat":1.0},Vector2(500,639))
	await frames(150)
	check(trap.shots==0,"It sleeps while he is far away")

func gate_checks() -> void:
	var gate=await field("gate",Vector2(1000,640),{"gate":"a"})
	var bell=room.place_trap("bell",Vector2(800,600),{"gate":"a","seconds":2.0})
	on("move_right")
	await frames(110)
	check(p.position.x<985,"A shut gate stops him")
	on("jump")
	await frames(14)
	off("jump")
	await frames(2)
	on("jump")
	await frames(40)
	release_all()
	check(p.position.x<985,"And he cannot leap over it")
	p.reset_at(Vector2(760,639))
	p.facing=1
	await frames(4)
	var ki: float=p.ki
	on("attack")
	await frames(3)
	off("attack")
	check(await until(func() -> bool: return gate.is_open(),60),"A cut rings the bell, and the gate opens")
	check(is_equal_approx(p.ki,ki),"A bell gives no Spirit")
	await frames(20)
	check(await until(func() -> bool: return not gate.is_open(),200),"After a while it closes again")
	# Never on him.
	p.reset_at(Vector2(1000,639))
	p.position=Vector2(1000,639)
	gate.open(.5)
	gate.lift=1.0
	await frames(90)
	check(gate.is_open(),"It never closes on him")
	p.reset_at(Vector2(700,639))
	await until(func() -> bool: return not gate.is_open(),200)
	p.reset_at(Vector2(1090,639))
	check(await until(func() -> bool: return gate.is_open(),60),"From the far side it opens by itself")
	# A kunai rings it from afar.
	gate=await field("gate",Vector2(1300,640),{"gate":"a"},Vector2(700,639))
	bell=room.place_trap("bell",Vector2(1100,600),{"gate":"a","seconds":2.0})
	p.add_ki(50)
	on("ui_up")
	await frames(2)
	on("skill")
	await frames(3)
	release_all()
	check(await until(func() -> bool: return gate.is_open(),90),"A kunai rings it from 400 px away")

func jet_checks() -> void:
	var trap=await field("jet",Vector2(1000,640),{"beat":3.0,"on":1.0,"warn":.5})
	var burning: int=0
	var warned: int=0
	for i in 180:
		await physics_frame
		if trap.burning: burning+=1
		if trap.warming: warned+=1
	check(absi(burning-60)<4 and absi(warned-30)<4,"It burns for a second in every three, after a warning of half a second")
	await until(func() -> bool: return not trap.burning and trap._time()<1.2 and trap._time()>1.02,200)
	p.position=Vector2(1000,639)
	p.velocity=Vector2.ZERO
	var before: int=p.health.current
	await until(func() -> bool: return trap.warming,200)
	check(p.health.current==before,"Standing on it is safe until it burns")
	check(await hurt_by(80)==1,"Then it costs one seal")

func lantern_checks() -> void:
	var trap=await field("lantern",Vector2(1000,520),{"sway":Vector2.ZERO},Vector2(1000,400))
	p.air_jumps=0
	p.air_dashes=0
	var ki: float=p.ki
	on("ui_down")
	on("attack")
	check(await until(func() -> bool: return trap.dim_left>0,60),"A Falling Cut strikes the lantern")
	await until(func() -> bool: return p.velocity.y<0,10)
	check(p.velocity.y< -300 and p.air_jumps==1 and p.air_dashes==1,"It throws him back up, with his second jump and dash ready")
	check(is_equal_approx(p.ki,ki),"And gives no Spirit")
	release_all()
	check(not trap.accepts_hit(),"It dims for a moment")
	await frames(60)
	check(trap.accepts_hit(),"And shines again")

func wisp_checks() -> void:
	var trap=await field("wisp",Vector2(1000,615),{"path":Vector2.ZERO,"beat":4.0})
	p.position=Vector2(1000,639)
	check(await hurt_by(30)==1,"A will-o'-wisp burns whoever it touches")
	trap=await field("wisp",Vector2(1000,615),{"path":Vector2.ZERO,"beat":4.0},Vector2(950,639))
	on("attack")
	await frames(3)
	off("attack")
	check(await until(func() -> bool: return trap.out_left>0,30),"A cut puts it out")
	p.position=Vector2(1000,639)
	p.health.immune_left=0
	var before: int=p.health.current
	await frames(100)
	check(p.health.current==before,"Then it harms nobody")
	p.position=Vector2(700,639)
	check(await until(func() -> bool: return trap.out_left<=0,300),"Until it finds its flame again")

func icicle_checks() -> void:
	var trap=await field("icicle",Vector2(1000,360),{"long":46.0,"wait":.5})
	await frames(60)
	check(trap.state=="hang","An icicle hangs still while nobody is under it")
	p.position=Vector2(985,639)
	await until(func() -> bool: return trap.state=="shake",10)
	var trembled: int=0
	while trap.state=="shake" and trembled<90:
		trembled+=1
		await physics_frame
	check(trembled>=28 and trap.state=="fall","It trembles for half a second, then falls")
	check(await hurt_by(90)==1,"It costs one seal")
	trap=await field("icicle",Vector2(1000,360),{"long":46.0,"wait":.5,"again":1.0},Vector2(985,639))
	await until(func() -> bool: return trap.state=="shake",10)
	p.position=Vector2(800,639)
	check(await until(func() -> bool: return trap.state=="gone",200) and p.health.current==p.health.maximum,"Whoever steps aside is not hurt; it breaks on the ground")
	check(await until(func() -> bool: return trap.state=="hang",200),"And grows back")

func updraft_checks() -> void:
	await field("updraft",Vector2(900,140),{"size":Vector2(200,500),"lift":250.0},Vector2(1000,560))
	await frames(30)
	check(p.is_on_floor(),"Rising air does not lift a man without an umbrella")
	on("jump")
	await frames(16)
	off("jump")
	await frames(2)
	on("jump")
	check(await until(func() -> bool: return p.fsm.state_name=="Glide",90),"He opens the umbrella")
	var from: float=p.position.y
	await frames(50)
	check(p.fsm.state_name=="Glide" and p.velocity.y< -200 and p.position.y<from-100,"In the column it carries him up")
	check(await until(func() -> bool: return p.position.y<170,200),"To the top of it")
	release_all()

func fire_checks() -> void:
	var trap=await field("rising_fire",Vector2(400,900),{"size":Vector2(1100,0),"wake_y":660.0,"stop_y":300.0,"speed":400.0},Vector2(200,639))
	await frames(20)
	check(not trap.awake,"The fire sleeps until he is on its floor")
	p.position=Vector2(900,639)
	p.safe_position=Vector2(900,639)
	check(await until(func() -> bool: return trap.awake,30) and trap.top>p.position.y+200,"Then it wakes, well below him")
	var before: int=p.health.current
	check(await until(func() -> bool: return p.health.current<before,200),"It climbs, and catches a man who stands still")
	check(p.health.current==before-1 and trap.top>p.position.y+180,"That costs one seal, and the fire falls back")

func ambush_checks() -> void:
	var waves: Array=[[["bandit",Vector2(1150,640)]],[["archer",Vector2(1200,640)],["bandit",Vector2(850,640)]]]
	var trap=await field("ambush",Vector2(600,640),{"id":"qa","width":800.0,"waves":waves},Vector2(500,639))
	await frames(30)
	check(trap.state=="wait","An ambush waits until he is in the middle of it")
	p.position=Vector2(900,639)
	check(await until(func() -> bool: return trap.running(),20),"Then the talismans close the road")
	check(await until(func() -> bool: return trap.foes.size()==1,90),"The first wave comes out of the smoke")
	p.health.immune_left=100
	on("move_right")
	await frames(130)
	check(p.position.x<1400,"The road is sealed")
	release_all()
	p.position=Vector2(900,639)
	for foe in trap.foes: foe.health.immune_left=0; foe.health.damage(99)
	check(await until(func() -> bool: return trap.wave==1 and trap.foes.size()==2,200),"The second wave follows once the first has fallen")
	p.health.current=2
	p.breaths=0
	for foe in trap.foes: foe.health.immune_left=0; foe.health.damage(99)
	check(await until(func() -> bool: return trap.state=="over",60) and progress.flags.has("ambush_qa"),"When the last one falls the road opens, for good")
	await frames(3)
	check(p.health.current==3 and p.breaths==1,"He catches his breath: a seal and a Healing Breath")
	on("move_right")
	await frames(200)
	release_all()
	check(p.position.x>1430,"He walks on")
	trap=await field("ambush",Vector2(600,640),{"id":"qa","width":800.0,"waves":waves},Vector2(900,639))
	await frames(40)
	check(trap.state=="done","It does not come back")
