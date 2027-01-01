extends Node2D
## Kage's figure: the ronin's own sprites in the colours of his shadow. Each of his moves shows the
## strip the ronin uses for the same technique, one frame for each moment of the warning, the blow and
## the recovery. He wears the scarf too. A thin edge of moonlight runs around him and something red
## burns behind him, so that a black figure stays easy to see at night.
const SHADER:=preload("res://art/character.gdshader")
const SCARF:=preload("res://scripts/player/scarf.gd")
const FEET_OFFSET:=Vector2(0,-43)
const DEFAULT_KNOT:=Vector2(-4.5,-44)
## The ground one full stride of the running strip covers (px), and its steps: as in ronin_visual.gd.
const RUN_STRIDE: float=107.4
const RUN_STEPS: int=16
## [strip, frames of the warning, frames of the blow, frames of the recovery]: first and last.
const MOVES: Dictionary={
	"iai":["heavy_charge",[0,5],"heavy_attack",[1,8],"heavy_attack",[8,11]],
	"kunai":["throw",[0,1],"throw",[2,5],"throw",[5,6]],
	"spirit":["attack_3",[0,2],"attack_3",[3,8],"attack_3",[8,11]],
	"rising":["rising_cut",[0,1],"rising_cut",[2,9],"land",[0,4]],
	"stance":["parry",[0,1],"parry",[1,4],"parry",[5,6]],
	"riposte":["parry",[2,4],"attack_2",[2,6],"attack_2",[6,9]],
	"breath":["land_hard",[0,2],"heal",[0,7],"land_hard",[4,9]],
	"combo":["attack_1",[0,1],"attack_1",[2,9],"attack_3",[7,11]],
	"falling":["land",[1,3],"falling_cut",[0,5],"falling_cut",[7,9]],
	"step":["dash",[0,0],"dash",[1,3],"attack_2",[6,9]]}
var b
var identity: CharacterIdentity
var sprite: AnimatedSprite2D
## Two pale copies behind him, one pixel to each side: the moonlight along his edge.
var edges: Array[Sprite2D]=[]
var scarf: Node2D
## What the scarf asks of whoever wears it.
var flash_left: float=0.0
var flash_total: float=.12
var dissolve: float=0.0
var pose: String="idle"
var time: float=0.0
var stride: float=0.0
var ghost_clock: float=0.0
## How much of the fight shows on him, 0 to 1: red light in the cuts, and flakes of shadow that leave him.
var wear: float=0.0
var _knots: Dictionary={}

func _ready() -> void:
	b=get_parent()
	identity=b.identity()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	sprite=AnimatedSprite2D.new()
	sprite.name="Sprite"
	sprite.sprite_frames=load(identity.frames_path)
	sprite.offset=FEET_OFFSET
	var shader:=ShaderMaterial.new()
	shader.shader=SHADER
	shader.set_shader_parameter("rim_light",true)
	shader.set_shader_parameter("light_strength",.42)
	shader.set_shader_parameter("figure_height",58.0)
	shader.set_shader_parameter("figure_width",26.0)
	shader.set_shader_parameter("leaking",1.0)
	shader.set_shader_parameter("dissolve_color",identity.dissolve_edge)
	sprite.material=shader
	_knots=sprite.sprite_frames.get_meta("scarf",{})
	scarf=Node2D.new()
	scarf.name="Scarf"
	scarf.set_script(SCARF)
	scarf.ronin=b
	scarf.visual=self
	add_child(scarf)
	var pale:=ShaderMaterial.new()
	pale.shader=SHADER
	pale.set_shader_parameter("rim_light",true)
	pale.set_shader_parameter("flash",1.0)
	pale.set_shader_parameter("flash_color",Color(.6,.68,.95))
	pale.set_shader_parameter("figure_height",58.0)
	pale.set_shader_parameter("dissolve_color",identity.dissolve_edge)
	for beside: Vector2 in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1)]:
		var edge:=Sprite2D.new()
		edge.offset=FEET_OFFSET
		edge.position=beside
		edge.material=pale
		add_child(edge)
		edges.append(edge)
	add_child(sprite)
	_show("idle_sheathed",0)
	b.get_node("Health").damaged.connect(func(_amount: int,_direction: Vector2) -> void: flash_left=flash_total)

func scarf_point() -> Vector2:
	var knots: PackedVector2Array=_knots.get(String(sprite.animation),PackedVector2Array())
	var at: Vector2=knots[mini(sprite.frame,knots.size()-1)] if not knots.is_empty() else DEFAULT_KNOT
	return Vector2(-at.x if sprite.flip_h else at.x,at.y)

func _show(strip: String,index: int) -> void:
	if String(sprite.animation)!=strip: sprite.animation=strip
	sprite.pause()
	sprite.frame=clampi(index,0,sprite.sprite_frames.get_frame_count(strip)-1)

## The frame of a strip that plays by itself, over and over.
func _loop(strip: String,rate: float) -> void:
	_show(strip,int(time*rate)%sprite.sprite_frames.get_frame_count(strip))

func _span(strip: String,frames: Array,part: float) -> void:
	_show(strip,int(lerpf(frames[0],frames[1]+.99,clampf(part,0.0,1.0))))

func _process(delta: float) -> void:
	time+=delta
	flash_left=maxf(0.0,flash_left-delta)
	sprite.flip_h=b.facing<0
	_pick(delta)
	sprite.material.set_shader_parameter("facing",-1.0 if sprite.flip_h else 1.0)
	sprite.material.set_shader_parameter("flash",.85 if flash_left>0 else 0.0)
	var share: float=1.0-float(b.health.current)/float(b.health.maximum)
	if share>wear:
		wear=share
		sprite.material.set_shader_parameter("wear",wear)
		sprite.material.set_shader_parameter("leak_color",b.signature())
	dissolve=clampf((b.clock-b.defeat_seconds()*.42)/(b.defeat_seconds()*.5),0.0,1.0) if b.health.dead else 0.0
	sprite.material.set_shader_parameter("dissolve",dissolve)
	for edge in edges:
		edge.texture=sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
		edge.flip_h=sprite.flip_h
		edge.visible=dissolve<=0.0
	# Half there while he passes through the ronin; flickering while he gets up and nothing can strike him.
	modulate.a=.45 if pose=="step" or b.getting_up() and fmod(time,.1)<.05 else 1.0
	# Launched he turns over as a whole.
	transform=b.lying()
	_ghosts(delta)
	queue_redraw()

func _pick(delta: float) -> void:
	pose=b.state
	if b.taunting():
		# One blow was enough, he thinks: the blade goes home, slowly, and he waits.
		pose="taunt"
		var gone: float=identity.taunt_seconds-b.taunt_left
		if gone<.7: _span("sheathe",[0,99],gone/.7)
		else: _loop("idle_sheathed",7.5)
		return
	match b.state:
		"dormant": _loop("idle_sheathed",7.5)
		"intro":
			# He stands as the ronin stands, and then his hand moves first.
			var part: float=b.clock/b.profile.intro_seconds
			if part<.62: _loop("idle_sheathed",7.5)
			else: _span("draw_cut",[0,9],(part-.62)/.38)
		"aborted": _loop("idle_sheathed",7.5)
		"idle":
			if absf(b.velocity.x)>30.0:
				stride+=absf(b.velocity.x)*delta/RUN_STRIDE*signf(b.velocity.x*b.facing)
				_show("run" if absf(b.velocity.x)>130.0 else "walk",int(fposmod(stride,1.0)*(RUN_STEPS if absf(b.velocity.x)>130.0 else 12)))
			else: _loop("idle",8.0)
		"telegraph": _move(0,b.clock/maxf(b.current_telegraph(),.01))
		"attack":
			if b.action=="combo": stride+=absf(b.velocity.x)*delta/RUN_STRIDE
			_strike()
		"recover":
			if b.resting:
				# Out of breath, like the other guardians: bent low, the point of his blade on the water.
				pose="winded"
				_show("land_hard",roundi(5.0+sin(time*7.0)))
			# (Inside a string his recovery is short, and so is what it shows.)
			elif MOVES.has(b.action): _move(4,b.clock/maxf(b.recovery_time(b.action)*maxf(b.profile.link_share,.3),.01))
			else: _loop("idle",8.0)
		"staggered":
			if b.clock<.25: _span("hurt",[0,4],b.clock/.25)
			else: _show("land_hard",1+int(time*3.0)%2)
		"phase_shift": _loop("heavy_charge",12.0)
		"dying","defeated": _show("death",int(b.clock*11.0))

func _move(column: int,part: float) -> void:
	var move: Array=MOVES.get(b.action,MOVES.combo)
	if move[column]=="heavy_charge": _loop("heavy_charge",12.0)
	else: _span(move[column],move[column+1],part)

func _strike() -> void:
	var part: float=b.clock/maxf(b.attack_time(b.action),.01)
	match b.action:
		"combo":
			# Three strips after each other, each at the moment its cut falls.
			for index in [2,1,0]:
				var from: float=b.CUTS[index][0]
				if b.clock<from and index>0:
					if b.clock<from-.11: continue
					_cut(index+1,[0,1],(b.clock-from+.11)/.11)
					return
				_cut(index+1,[2,9],(b.clock-from)/.3)
				return
		"falling":
			if b.stage==0: _span("jump",[0,4],b.clock/.4)
			elif b.stage==1: _show("falling_cut",2+int(time*18.0)%4)
			else: _span("falling_cut",[6,7],part)
		"step":
			if b.stage==0:
				pose="step"
				_show("dash",1+int(time*30.0)%3)
			elif b.clock<b.turned_at+.17: _show("attack_2",0)
			else: _span("attack_2",[2,8],(b.clock-b.turned_at-.17)/.24)
		"breath": _loop("heal",7.0)
		"stance": _show("parry",1+int(b.clock*5.0)%4)
		_: _move(2,part)

## One of his three cuts. The first two are made on the run, like the ronin's: the blade follows the time
## of the cut, the legs follow the ground (a *_run sheet has RUN_STEPS steps in every row).
func _cut(number: int,frames: Array,part: float) -> void:
	if number==3 or absf(b.velocity.x)<60.0: _span("attack_%d" % number,frames,part)
	else: _show("attack_%d_run" % number,int(lerpf(frames[0],frames[1]+.99,clampf(part,0.0,1.0)))*RUN_STEPS+int(fposmod(stride,1.0)*RUN_STEPS))

## Afterimages while he is faster than the eye.
func _ghosts(delta: float) -> void:
	ghost_clock-=delta
	if ghost_clock>0 or absf(b.velocity.x)<480.0 or b.health.dead: return
	ghost_clock=.035
	var echo:=Sprite2D.new()
	echo.texture=sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame)
	echo.offset=FEET_OFFSET
	echo.flip_h=sprite.flip_h
	echo.position=b.position
	echo.modulate=Color(identity.afterimage,.5)
	echo.z_index=-1
	echo.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	b.get_parent().add_child(echo)
	var tween:=echo.create_tween()
	tween.tween_property(echo,"modulate:a",0.0,.26)
	tween.tween_callback(echo.queue_free)

func _draw() -> void:
	if b.health.dead: return
	var red: Color=b.signature()
	var beat: float=.5+.5*sin(time*(5.5 if b.phase>0 else 2.6))
	# (What burns behind him burns low while he is out of breath.)
	for k in 3: draw_circle(Vector2(0,-30),54-k*14,Color(red,(.03+.025*beat)*(1.6 if b.phase>0 else 1.0)*(.4 if pose=="winded" else 1.0)))
	for k in int(wear*12.0):
		var gone: float=fposmod(time*(.5+k%3*.14)+k*.37,1.0)
		var flake:=Vector2(-b.facing*(4+gone*(18+k%4*5))+sin(k*2.3)*9,-12-k*3.4-gone*26)
		draw_rect(Rect2(flake,Vector2.ONE*(4.0-gone*2.4)),Color(.07,.05,.11,1.0-gone))
		if k%3==0: draw_rect(Rect2(flake+Vector2.ONE,Vector2.ONE),Color(red.lightened(.3),1.0-gone))
	if b.state=="telegraph" and b.action in ["iai","spirit","step"]:
		# What gathers along the blade before it is let go.
		var full: float=clampf(b.clock/maxf(b.current_telegraph(),.01),0.0,1.0)
		draw_arc(Vector2(0,-28),46-30*full,0,TAU,28,Color(red.lightened(.3),.25+.6*full),2.0)
	if b.guarding():
		var side: float=0.0 if b.facing>0 else PI
		for k in 3: draw_arc(Vector2(b.facing*8,-32),32+k*5,side-1.1,side+1.1,16,Color(red.lightened(.35),.8-k*.22),2.0)
