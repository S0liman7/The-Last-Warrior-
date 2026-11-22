extends Node2D
## One of the three hanging lanterns of the Bride's Pier. It glows in the dark (a light the
## ronin can see by) and can be struck while the bride hides in one of them. The possessed
## lantern flickers unevenly; the others flicker smoothly. A wrong lantern bursts into fire.
var bride: Node
var possessed: bool=false
var dark_left: float=0.0
var age: float=0.0
var health: CourierHealth
var light: PointLight2D
var flicker: float=1.0

func _ready() -> void:
	add_to_group("bride_lanterns")
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	health=CourierHealth.new()
	health.name="Health"
	health.maximum=99
	health.invulnerability=.25
	add_child(health)
	health.damaged.connect(_struck)
	var hurtbox:=Area2D.new()
	hurtbox.set_script(preload("res://scripts/components/hurtbox.gd"))
	hurtbox.name="Hurtbox"
	hurtbox.collision_layer=16
	hurtbox.collision_mask=0
	hurtbox.monitoring=false
	var collider:=CollisionShape2D.new()
	var box:=RectangleShape2D.new()
	box.size=Vector2(44,56)
	collider.shape=box
	hurtbox.add_child(collider)
	add_child(hurtbox)
	light=PointLight2D.new()
	light.texture=_glow_texture()
	light.texture_scale=2.2
	light.color=Color(1,.72,.38)
	light.energy=1.2
	add_child(light)

static func _glow_texture() -> Texture2D:
	var gradient:=Gradient.new()
	gradient.set_color(0,Color(1,1,1,1))
	gradient.set_color(1,Color(1,1,1,0))
	var texture:=GradientTexture2D.new()
	texture.gradient=gradient
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(1,.5)
	texture.width=256
	texture.height=256
	return texture

func accepts_hit() -> bool:
	# Only while the bride is hiding in a lantern, and not while this one is burnt out.
	return is_instance_valid(bride) and bride.action=="possess" and bride.state=="attack" and dark_left<=0

func _process(delta: float) -> void:
	age+=delta
	dark_left=maxf(0.0,dark_left-delta)
	if possessed:
		# Uneven: it gutters in sudden drops, never in a steady rhythm.
		var noise: float=sin(age*13.7)*sin(age*7.3+1.7)
		flicker=.35 if noise>.55 else (.75 if noise>.1 else 1.0)
	else:
		flicker=.8+.2*sin(age*3.0+position.x*.01)
	if dark_left>0: flicker=.15
	light.energy=1.3*flicker
	queue_redraw()

func _struck(_amount: int,_direction: Vector2) -> void:
	if not is_instance_valid(bride): return
	if possessed:
		bride.expel(self)
		return
	# The wrong lantern: it bursts into fire wisps and goes dark for a while.
	dark_left=3.0
	bride.emit_hazard({"kind":"blast","style":"fire","at":global_position,"warning":.25,"duration":.25,"size":Vector2(96,96)})
	for w in 6:
		var dir:=Vector2.from_angle(w*TAU/6+.3)
		bride.emit_hazard({"kind":"wisp","at":global_position,"warning":.27,"duration":1.6,"size":Vector2(18,18),"velocity":dir*140})
	Sound.play("ghost_wail",-10,1.3)

func _draw() -> void:
	draw_rect(Rect2(-1,-260,2,234),Color("3a2a1a"))
	var glow: float=flicker
	draw_circle(Vector2.ZERO,46,Color(1,.7,.3,.05+.08*glow))
	draw_rect(Rect2(-20,-26,40,52),Color("b8342a"))
	draw_rect(Rect2(-16,-26,32,52),Color("e0552f").lerp(Color("ffb15a"),glow*.6))
	draw_rect(Rect2(-8,-22,16,44),Color(1,.85,.55,.4+.5*glow))
	for y in [-18,-8,2,12]:
		draw_rect(Rect2(-20,y,40,2),Color("6a1e16"))
	draw_rect(Rect2(-14,-32,28,6),Color("2b1a12"))
	draw_rect(Rect2(-14,26,28,6),Color("2b1a12"))
	if possessed and glow<.8:
		# For a heartbeat, a face shows through the paper.
		draw_rect(Rect2(-7,-6,4,3),Color("1a0e0a"))
		draw_rect(Rect2(3,-6,4,3),Color("1a0e0a"))
		draw_rect(Rect2(-4,4,8,2),Color("8a1a1a"))
