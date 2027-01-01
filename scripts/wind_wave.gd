extends Node2D
## The wave of a Wind Blade: it flies straight ahead from his sword, cuts every foe it passes once, and breaks
## on walls. It uses the shared Hitbox, so enemies and guardians take it like any cut. Its numbers come from
## data/katana/wind_blade.tres.
var hit: HitData
var size:=Vector2(40,58)
var direction: int=1
var speed: float=760.0
## How far it still flies (px).
var left: float=420.0
var source: Node
var age: float=0.0
var hitbox: Hitbox
## Seconds since it broke; -1 while it flies.
var fading: float=-1.0
const FADE: float=0.12

func _ready() -> void:
	add_to_group("player_projectiles")
	z_index=4
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	hitbox=Hitbox.new()
	hitbox.target_mask=16
	add_child(hitbox)
	hitbox.activate(Vector2.ZERO,size,hit)
	hitbox.landed.connect(_on_landed)

func _on_landed(area: Area2D,_hit: HitData,result: int) -> void:
	if result==HitData.Result.HIT and is_instance_valid(source) and source.has_method("on_wave_hit"): source.on_wave_hit(area,hitbox.contact(area),hit)

func _physics_process(delta: float) -> void:
	age+=delta
	if fading>=0:
		fading+=delta
		if fading>FADE: queue_free()
		queue_redraw()
		return
	var step: float=speed*delta
	var ray:=PhysicsRayQueryParameters2D.create(global_position,global_position+Vector2(direction*(step+18.0),0),1)
	if left<=0.0 or not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		_break()
		return
	position.x+=direction*step
	left-=step
	queue_redraw()

func _break() -> void:
	fading=0.0
	hitbox.deactivate()

func _draw() -> void:
	var fade: float=1.0 if fading<0 else 1.0-fading/FADE
	var beat: int=int(age*24.0)
	# The body of the crescent in the colour of his Spirit, then its white edge; it opens forward.
	BlowArt.draw(self,"crescent",beat%3,Vector2(direction*4,31),direction,Color(.55,.86,1.0,.85*fade))
	BlowArt.draw(self,"crescent",3+beat%3,Vector2(direction*4,31),direction,Color(1,1,1,fade))
	for index in 3:
		var y: float=-14+index*14
		draw_line(Vector2(-direction*(20+index*6),y),Vector2(-direction*(44+index*10),y),Color(.7,.93,1.0,.35*fade),2)
