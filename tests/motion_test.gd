extends SceneTree
## The feel of moving (version 2.3), driven through real input actions:
## - forgiveness: jumps a moment late or early, corners and ledges that are clipped, late wall jumps,
##   presses made too soon or during a freeze-frame;
## - the arc of the jump, held against the numbers the levels were built for;
## - the animation: planted feet, push-off, turn, stop, ledge, long falls, the old habit; and that
##   none of it ever holds up a press;
## - the scarf, the wind, the comfort settings and the F3 movement panel.
## Test mode: nothing of the player's is written.
var game
var progress
var p
var v
var scarf
var checks: int=0
var errors: int=0
## The jump of version 2.2, which every level was laid out for: its height, and how far it carries
## at full speed (px, measured in the game). First held to the top, then by the length of the press
## in frames.
const OLD_HEIGHT: float=114.9
const OLD_REACH: float=200.1
const OLD_JUMPS: Dictionary={3:[44.6,118.4],6:[63.2,134.8],10:[83.6,155.2],14:[98.9,171.5],18:[114.8,200.1]}
const ACTIONS: Array[String]=["move_left","move_right","jump","attack","heavy","parry","dash","skill","interact","ui_up","ui_down"]

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("MOTION PASS: ",message)
	else:
		errors+=1
		push_error("MOTION FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func release_all() -> void:
	for action in ACTIONS: Input.action_release(action)

func tap(action: String,hold: int=2) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)

func until(condition: Callable,limit: int=180) -> bool:
	for i in limit:
		if condition.call(): return true
		await physics_frame
	return condition.call()

## Stands him on the ground at x, rested and safe.
func settle_at(x: float,y: float=639.0) -> void:
	release_all()
	p.reset_at(Vector2(x,y))
	p.facing=1
	p.health.immune_left=1000
	await frames(12)

## Hangs him in the air at a point with a speed of his own.
func hang(at: Vector2,speed: Vector2) -> void:
	release_all()
	p.reset_at(at)
	p.health.immune_left=1000
	# He has to notice first that the ground is gone.
	await frames(3)
	p.position=at
	p.peak_y=at.y
	p.velocity=speed

func enter(room: String,at: Vector2) -> void:
	release_all()
	await game.load_room(room,at)
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	p=game.player
	v=p.visual
	scarf=p.get_node("Scarf")
	await settle_at(at.x,at.y)

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(300,600))
	await enter("dojo",Vector2(300,639))
	await jump_checks()
	await forgiveness_checks()
	await dash_checks()
	await blade_checks()
	await climb_checks()
	await stride_checks()
	await standing_checks()
	await scarf_checks()
	await wind_checks()
	await comfort_checks()
	warning_checks()
	print("MOTION: ",checks," checks, ",errors," failures")
	release_all()
	progress.in_adventure=false
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	quit(0 if errors==0 else 1)

# --- The jump -------------------------------------------------------------------------------------
## A jump at full speed with the button held for `hold` frames: [height, reach].
func running_jump(hold: int) -> Array:
	await settle_at(60)
	Input.action_press("move_right")
	await frames(30)
	var from: Vector2=p.position
	var top: float=from.y
	Input.action_press("jump")
	for tick in 90:
		await physics_frame
		if tick==hold-1: Input.action_release("jump")
		top=minf(top,p.position.y)
		if tick>3 and p.is_on_floor(): break
	release_all()
	return [from.y-top,p.position.x-from.x]

func jump_checks() -> void:
	await settle_at(300)
	Input.action_press("jump")
	await frames(2)
	check(p.velocity.y<0 and not p.is_on_floor(),"A jump leaves the ground on the very next physics frame")
	release_all()
	# The arc, at full speed with the button held, then for every length of press.
	var full: Array=await running_jump(60)
	check(absf(full[0]/OLD_HEIGHT-1.0)<.05 and absf(full[1]/OLD_REACH-1.0)<.05,"The levels were built for this jump: %.0f px high and %.0f px long (before: %.0f and %.0f)" % [full[0],full[1],OLD_HEIGHT,OLD_REACH])
	var worst: float=0.0
	var tap_height: float=0.0
	for hold: int in OLD_JUMPS:
		var now: Array=await running_jump(hold)
		if hold==3: tap_height=now[0]
		for k in 2: worst=maxf(worst,absf(now[k]/OLD_JUMPS[hold][k]-1.0))
	check(worst<.08,"Short presses, too, go as high and as far as before (at most %.0f %% off)" % (worst*100))
	check(tap_height<full[0]*.6,"A tap gives a short hop (%.0f px)" % tap_height)
	# Gravity: light at the top of a jump, heavy on the way down. Stepping off a ledge is no jump.
	await settle_at(300)
	await tap("jump",20)
	p.velocity.y=-50
	var floating: float=p.pull()
	p.velocity.y=300
	var dropping: float=p.pull()
	await hang(Vector2(300,400),Vector2(0,50))
	check(is_equal_approx(floating,p.gravity*p.peak_gravity) and is_equal_approx(dropping,p.fall_gravity) and is_equal_approx(p.pull(),p.fall_gravity) and p.fall_gravity>p.gravity,"Gravity halves at the top of a jump and grows on the way down; stepping off a ledge, he simply drops")

# --- Forgiveness ----------------------------------------------------------------------------------
## Runs off the dojo's ledge and presses jump `late` physics frames after the ground is gone.
func late_jump(late: int) -> bool:
	await settle_at(960)
	Input.action_press("move_right")
	await until(func() -> bool: return not p.is_on_floor(),60)
	await frames(late)
	Input.action_press("jump")
	await frames(2)
	var rising: bool=p.velocity.y<-300
	release_all()
	return rising

## Falls toward the ground and presses jump `early` physics frames before touching it.
func early_jump(early: int) -> bool:
	# First the same fall without a press, to know when he lands.
	await hang(Vector2(300,480),Vector2.ZERO)
	var landing: int=0
	while not p.is_on_floor():
		await physics_frame
		landing+=1
	await hang(Vector2(300,480),Vector2.ZERO)
	await frames(landing-early)
	Input.action_press("jump")
	var rose: bool=await until(func() -> bool: return p.velocity.y<-300,early+4)
	release_all()
	return rose

func forgiveness_checks() -> void:
	check(await late_jump(4),"A jump pressed a moment after the ledge still counts (coyote time, %.2f s)" % p.coyote_time)
	check(not await late_jump(12),"...but not long after it")
	check(await early_jump(6),"A jump pressed 0.1 s before landing goes off on touchdown (jump buffer, %.2f s)" % p.jump_buffer_time)
	check(not await early_jump(16),"...but not one pressed long before")
	# Rising into the corner of a rock: he slides around it. (He jumps through the dojo's own ledges,
	# so a solid beam is put there for this.) It begins at x=760; his shoulder is 12 px wide, so at
	# 753 it overlaps the beam by 5 px.
	var beam:=StaticBody2D.new()
	var beam_shape:=CollisionShape2D.new()
	beam_shape.shape=RectangleShape2D.new()
	beam_shape.shape.size=Vector2(150,20)
	beam_shape.position=Vector2(835,490)
	beam.add_child(beam_shape)
	game.room.add_child(beam)
	var tops: Array[float]=[]
	for nudge in [p.corner_nudge,0]:
		var kept: int=p.corner_nudge
		p.corner_nudge=nudge
		await settle_at(753)
		Input.action_press("jump")
		var top: float=p.position.y
		for i in 40:
			await physics_frame
			top=minf(top,p.position.y)
		release_all()
		p.corner_nudge=kept
		tops.append(640.0-top)
	beam.queue_free()
	check(tops[0]>OLD_HEIGHT*.95 and tops[1]<tops[0]-3,"A head that clips a corner by a few pixels slides around it (%.0f px high instead of %.0f)" % tops)
	# A jump that falls a few pixels short of a ledge steps up onto it. The dojo's second floor
	# begins at x=1160.
	var made: Array[bool]=[]
	for help in [p.ledge_help,0]:
		var kept: int=p.ledge_help
		p.ledge_help=help
		await hang(Vector2(1138,642),Vector2(245,60))
		Input.action_press("move_right")
		await frames(12)
		made.append(p.is_on_floor() and p.position.x>1150)
		release_all()
		p.ledge_help=kept
		await settle_at(300)
	check(made[0] and not made[1],"A jump that clips the top of a ledge by a few pixels makes it")
	# A wall jump pressed just after letting go of the wall.
	progress.unlock_skill("wall_jump")
	var wall=game.room._wall(Rect2(420,150,30,490))
	for late in [4,14]:
		await hang(Vector2(404,300),Vector2(120,60))
		Input.action_press("move_right")
		var slid: bool=await until(func() -> bool: return p.fsm.state_name=="WallSlide",40)
		await frames(4)
		Input.action_release("move_right")
		Input.action_press("move_left")
		await until(func() -> bool: return p.fsm.state_name!="WallSlide",10)
		await frames(late)
		await tap("jump",3)
		var kicked: bool=p.velocity.y<-300
		release_all()
		if late==4: check(slid and kicked,"A wall jump still works a moment after letting go of the wall (%.2f s)" % p.wall_coyote_time)
		else: check(slid and not kicked,"...but not long after")
	wall.queue_free()
	progress.skills.erase("wall_jump")
	await frames(4)
	# A press made during a freeze-frame is not lost.
	await settle_at(300)
	p.hit_stop.emit(.15,.05)
	await frames(2)
	await tap("jump",3)
	check(Engine.time_scale<.5 and await until(func() -> bool: return p.velocity.y<-300,30),"A jump pressed while the world is frozen by a blow still happens")
	await until(func() -> bool: return p.is_on_floor(),90)

# --- The dash -------------------------------------------------------------------------------------
func dash_checks() -> void:
	await settle_at(300)
	Input.action_press("move_right")
	await frames(20)
	Input.action_press("dash")
	await frames(2)
	check(Engine.time_scale<.5 and v.showing()==&"dash" and v.frame==0,"The world stops for an instant as he coils for a dash")
	Input.action_release("dash")
	await until(func() -> bool: return p.fsm.state_name!="Dash",20)
	var after: float=absf(p.velocity.x)
	await frames(10)
	check(after>p.move_speed+30 and is_equal_approx(p.velocity.x,p.move_speed),"The dash ends above running speed and eases back into the run (%.0f, then %.0f px/s)" % [after,p.velocity.x])
	# Eight directions are a switch, off by default: every arena was built for the level dash.
	progress.unlock_skill("air_dash")
	var climbs: Array[float]=[]
	for eight in [false,true]:
		p.dash_eight_ways=eight
		await hang(Vector2(300,420),Vector2.ZERO)
		await frames(2)
		var y: float=p.position.y
		Input.action_press("ui_up")
		await tap("dash")
		await frames(6)
		climbs.append(y-p.position.y)
		release_all()
		await until(func() -> bool: return p.is_on_floor(),120)
		await until(func() -> bool: return p.dash_cooldown_left<=0,60)
	p.dash_eight_ways=false
	check(climbs[0]<5 and climbs[1]>40,"The dash is level; `dash_eight_ways` lets it follow the stick (up: %.0f px)" % climbs[1])
	progress.skills.erase("air_dash")

# --- The blade ------------------------------------------------------------------------------------
func blade_checks() -> void:
	# A dash pressed late in a swing waits for the moment it is allowed.
	await settle_at(300)
	await tap("attack")
	var cut=p.fsm.states.Attack.cut
	await until(func() -> bool: return p.fsm.states.Attack.elapsed>=cut.anticipation+cut.active-.05,30)
	await tap("dash",1)
	check(p.fsm.state_name=="Attack" and await until(func() -> bool: return p.fsm.state_name=="Dash",8),"A dash pressed a moment too early in a cut follows as soon as the cut has landed")
	await until(func() -> bool: return p.dash_cooldown_left<=0,90)
	# The Iaido charge and a riposte can both break into a dash.
	await settle_at(300)
	p.add_ki(100)
	Input.action_press("heavy")
	await frames(10)
	var charging: bool=p.fsm.state_name=="HeavyAttack"
	await tap("dash")
	check(charging and p.fsm.state_name=="Dash","The Iaido charge can be broken off with a dash")
	release_all()
	await until(func() -> bool: return p.dash_cooldown_left<=0,90)
	await settle_at(300)
	var hit_data=load("res://scripts/components/hit_data.gd")
	var foe:=Node2D.new()
	game.room.add_child(foe)
	foe.position=p.position+Vector2(50,0)
	p.health.immune_left=0
	await tap("parry")
	p.hurtbox.take_hit(hit_data.make(1,Vector2(-1,0),foe,true))
	p.health.immune_left=1000
	await tap("dash")
	check(await until(func() -> bool: return p.fsm.state_name=="Dash",12),"A dash can follow a perfect parry at once")
	foe.queue_free()
	release_all()
	await until(func() -> bool: return p.fsm.state_name!="Dash" and p.dash_cooldown_left<=0 and Engine.time_scale>=1.0,120)
	# The finishing blow stops the world longer than the cuts that lead to it.
	check(p.finishing_stop>=.08 and p.finishing_stop<=.12,"The finishing blow freezes the world for %.2f s" % p.finishing_stop)

# --- The shafts -----------------------------------------------------------------------------------
## Climbs a shaft from wall to wall: `hold` frames on every press, `wait` frames on every wall.
## Returns the wall jumps it took to reach `goal`, or 99.
func climb(at: Vector2,goal: float,hold: int,wait: int) -> int:
	await settle_at(at.x,at.y)
	var side: String="move_right"
	Input.action_press(side)
	Input.action_press("jump")
	var held: int=0
	var clinging: int=0
	var kicks: int=0
	for tick in 900:
		await physics_frame
		held+=1
		if held==hold: Input.action_release("jump")
		if p.position.y<=goal: break
		if tick>30 and p.is_on_floor(): return 99
		if p.fsm.state_name!="WallSlide": continue
		clinging+=1
		if clinging<wait: continue
		Input.action_release("jump")
		await physics_frame
		Input.action_press("jump")
		kicks+=1
		clinging=0
		await frames(3)
		held=3
		Input.action_release(side)
		side="move_left" if side=="move_right" else "move_right"
		Input.action_press(side)
	release_all()
	return kicks if p.position.y<=goal else 99

func climb_checks() -> void:
	# Version 2.2 needed 9 and 6 wall jumps in the lantern shaft. (The ice chimney is a new one.)
	progress.unlock_skill("wall_jump")
	for shaft in [["glacier_cliffs",Vector2(1120,1439),1010.0,8,6],["lantern_village",Vector2(1560,639),262.0,9,6]]:
		await enter(shaft[0],shaft[1])
		var short: int=await climb(shaft[1],shaft[2],8,1)
		var easy: int=await climb(shaft[1],shaft[2],12,6)
		check(short<=shaft[3] and easy<=shaft[4],"The shaft in %s is climbed in as few wall jumps as before, even with short presses (%d and %d)" % [shaft[0],short,easy])
	progress.skills.erase("wall_jump")
	await enter("dojo",Vector2(300,639))

# --- The stride -----------------------------------------------------------------------------------
## How many stride cycles pass while he covers ground, against how many should.
func stride_error(gait: StringName,ticks: int) -> float:
	var cycles: float=0.0
	var last: float=v.phase
	var from: float=p.position.x
	for i in ticks:
		await physics_frame
		cycles+=fposmod(v.phase-last,1.0)
		last=v.phase
	var ground: float=absf(p.position.x-from)
	return absf(cycles*float(v.sprite_frames.get_meta("strides")[String(gait)])/ground-1.0) if v.showing()==gait and ground>20 else 1.0

func stride_checks() -> void:
	await settle_at(80)
	Input.action_press("move_right")
	await frames(3)
	check(v.showing()==&"run_start","He pushes off from standing")
	await frames(24)
	var slip: float=await stride_error(&"run",60)
	check(slip<.03,"His feet do not slide: the run covers exactly the ground under him (%.1f %% off)" % (slip*100))
	# Thrown the other way, and stopping dead.
	Input.action_release("move_right")
	Input.action_press("move_left")
	await frames(3)
	check(v.showing()==&"turn" and p.facing==-1,"A sudden turn digs in and skids, and he already faces the other way")
	Input.action_press("jump")
	await frames(2)
	check(p.velocity.y<0,"...and a jump breaks out of it at once")
	release_all()
	await settle_at(80)
	Input.action_press("move_right")
	await frames(30)
	Input.action_release("move_right")
	await frames(2)
	check(v.showing()==&"stop" and p.velocity.x>0,"Letting go at full speed brakes with a planted foot")
	await until(func() -> bool: return p.velocity.x==0,20)
	check(p.velocity.x==0,"...and he stands")
	# Frost slows him to a walk, whose stride also fits the ground.
	await settle_at(80)
	p.chill(3.0)
	Input.action_press("move_right")
	await frames(24)
	slip=await stride_error(&"walk",60)
	check(slip<.03,"Slowed by frost he walks, and the walk fits the ground too (%.1f %% off)" % (slip*100))
	p.chill_left=0.0
	release_all()

# --- Standing, landing ----------------------------------------------------------------------------
func standing_checks() -> void:
	# From a hop, from high up, and from high up on the run.
	await hang(Vector2(300,560),Vector2.ZERO)
	await until(func() -> bool: return p.is_on_floor(),60)
	await frames(2)
	check(v.showing()==&"land","A short fall ends in a small dip")
	await hang(Vector2(300,380),Vector2.ZERO)
	await until(func() -> bool: return p.is_on_floor(),60)
	await frames(2)
	check(v.showing()==&"land_hard" and p.scale==Vector2.ONE and v.scale.y<1.0,"A long fall bends him deep onto one knee; only the drawing is squashed, never his body")
	Input.action_press("jump")
	await frames(2)
	check(p.velocity.y<0,"...and a jump gets him out of it on the next frame")
	release_all()
	await hang(Vector2(300,380),Vector2(240,0))
	Input.action_press("move_right")
	await until(func() -> bool: return p.is_on_floor(),60)
	await frames(2)
	check(v.showing()==&"roll" and is_equal_approx(p.velocity.x,p.move_speed),"On the run he rolls out of it without losing speed")
	release_all()
	# Toes, then heels, over the edge of the floor (it ends at x=1040).
	await settle_at(1044)
	await frames(8)
	check(v.showing()==&"edge","With his toes over a drop he balances")
	p.facing=-1
	await frames(8)
	check(v.showing()==&"edge_back","...and with his heels over it, the other way")
	# Rest: breathing, and after a while the old habit.
	await settle_at(300)
	var seen: Dictionary={}
	for i in 100:
		await physics_frame
		seen[v.frame]=true
	check(v.animation==&"idle_sheathed" and seen.size()>=10,"At rest he breathes (%d different frames)" % seen.size())
	check(await until(func() -> bool: return v.showing()==&"habit",int(v.habit_after*60)+20),"After %.0f quiet seconds he falls into an old habit" % v.habit_after)
	Input.action_press("move_right")
	await frames(3)
	check(v.showing()==&"run_start","...which any step ends")
	release_all()

# --- The scarf ------------------------------------------------------------------------------------
func scarf_checks() -> void:
	await settle_at(80)
	check(scarf.enabled and scarf.visible and scarf.tails.size()==2 and scarf.shown_colour().is_equal_approx(v.identity.signature),"He wears a scarf in his look's own colour, bright while the dash is ready")
	Input.action_press("move_right")
	await frames(40)
	var tail: Dictionary=scarf.tails[0]
	var tip: Vector2=tail.at[tail.at.size()-1]-tail.at[0]
	var worst: float=0.0
	for i in range(1,tail.at.size()): worst=maxf(worst,absf(tail.at[i].distance_to(tail.at[i-1])/tail.spec.gap-1.0))
	check(tip.x<-15 and worst<.25,"It streams behind his run and does not stretch")
	var bright: float=scarf.shown_colour().s
	Input.action_press("dash")
	await frames(2)
	check(not p.dash_ready() and scarf.spent==1.0 and scarf.shown_colour().s<bright*.7,"It fades the moment the dash is spent")
	Input.action_release("dash")
	var ahead: float=-99.0
	for i in 24:
		await frames(1)
		ahead=maxf(ahead,(tail.at[tail.at.size()-1]-tail.at[0]).x)
	check(ahead<0,"It stays behind him when the dash ends, and never flies ahead of him")
	await until(func() -> bool: return p.dash_ready(),60)
	await frames(2)
	check(scarf.flash_left>0,"...and flashes when the dash is back")
	release_all()
	await frames(20)
	check(scarf.shown_colour().is_equal_approx(v.identity.signature),"...then it is bright again")
	var before: Vector2=p.position
	scarf.enabled=false
	await frames(3)
	check(not scarf.visible and p.position.is_equal_approx(before),"It can be switched off, and never moves him")
	scarf.enabled=true

# --- The wind -------------------------------------------------------------------------------------
func wind_checks() -> void:
	# A light breeze moves cloth and grass everywhere, but nobody's body.
	await enter("forest_edge",Vector2(700,639))
	var stood: Vector2=p.position
	var least: float=INF
	var most: float=-INF
	for i in 240:
		await physics_frame
		var air: float=game.room.air_at(p.position)
		least=minf(least,air)
		most=maxf(most,air)
	check(game.room.wind_at(p.position)==0.0 and least>-45 and most<0 and most-least>8,"A light breeze comes and goes (%.0f to %.0f px/s)" % [most,least])
	check(p.position.is_equal_approx(stood),"...and does not move the ronin")
	var grass=game.room.get_children().filter(func(n: Node) -> bool: return n.has_node("Grass"))
	check(not grass.is_empty() and grass[0].get_node("Grass").material==game.room.grass and absf(float(game.room.grass.get_shader_parameter("air")))>1.0,"The grass bends with the same air")
	# In the pass the wind takes his scarf, whichever way he faces.
	await enter("snow_trail",Vector2(1700,639))
	var streams: Array[float]=[]
	for side in [1,-1]:
		await settle_at(1900)
		p.facing=side
		await frames(30)
		var tail: Dictionary=scarf.tails[0]
		streams.append(tail.at[tail.at.size()-1].x-tail.at[0].x)
	check(p.wind<0 and streams[0]<-15 and streams[1]<-15,"In the pass the wind carries the scarf off to one side, whichever way he faces")
	check(v.skew!=0.0 and signf(v.skew)==signf(-p.wind),"...and he leans into it")
	await frames(40)
	check(absf(game.foreground.gale-p.wind)<15 and game.foreground.blown<-20,"The snow is driven by the same wind")
	release_all()

# --- Comfort settings, the movement panel ---------------------------------------------------------
func press_key(code: Key) -> void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		Input.parse_input_event(event)
		await frames(2)

func comfort_checks() -> void:
	await enter("dojo",Vector2(300,639))
	var ui=game.ui
	progress.settings.flashes=true
	ui.white_flash()
	ui.damage_flash()
	var flashed: bool=ui.white_rect.modulate.a>.3 and ui.tint.hit>.5
	await frames(60)
	progress.settings.flashes=false
	ui.white_flash()
	ui.damage_flash()
	check(flashed and ui.white_rect.modulate.a<.05 and ui.tint.hit==0.0,"Screen flashes can be turned off")
	progress.settings.flashes=true
	progress.settings.shake=false
	await tap("dash")
	await frames(4)
	check(p.fsm.state_name=="Dash" and p.camera.offset==Vector2.ZERO,"With the camera shake off a dash does not kick the camera either")
	progress.settings.shake=true
	await frames(60)
	var panel=ui.hud.get_children().filter(func(n: Node) -> bool: return n.has_method("rows"))[0]
	check(not panel.visible,"The movement panel starts hidden")
	await press_key(KEY_F3)
	var shown: Array=panel.rows(p).map(func(row: Array) -> String: return row[0])
	check(panel.visible and shown.has("State") and shown.has("Speed") and shown.has("Coyote timer") and shown.has("Jump buffer") and shown.has("Dash"),"F3 shows the state, the speed, the timers and the dash")
	await press_key(KEY_F3)
	check(not panel.visible,"...and hides them again")

# --- Fair warnings --------------------------------------------------------------------------------
func warning_checks() -> void:
	var shortest: float=INF
	for file in DirAccess.get_files_at("res://enemies"):
		if file.trim_suffix(".remap").ends_with(".tres"): shortest=minf(shortest,load("res://enemies/"+file.trim_suffix(".remap")).warning_seconds)
	check(shortest>=.35,"Every enemy warns at least 0.35 s before it strikes (shortest: %.2f s)" % shortest)
