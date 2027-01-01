extends Node2D
## Spirit Slash: a crescent of Ki that flies forward, cuts every enemy it passes once, and
## breaks on walls. Uses the shared Hitbox, so enemies and bosses take it like any cut.
var direction: int=1
var speed: float=760.0
var lifetime: float=0.55
var damage: float=2.0
var source: Node
var age: float=0.0
var hitbox: Hitbox
var fading: float=-1.0

func _ready() -> void:
	add_to_group("player_projectiles")
	z_index=4
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	hitbox=Hitbox.new()
	hitbox.target_mask=16
	add_child(hitbox)
	var hit:=HitData.make(damage,Vector2(direction,0),source,false)
	hit.kind="skill"
	hit.knockback=160.0
	hit.stagger=12.0
	hit.freeze=0.04
	hitbox.activate(Vector2.ZERO,Vector2(40,58),hit)
	hitbox.landed.connect(_on_landed)

func _on_landed(area: Area2D,_hit: HitData,result: int) -> void:
	if result==HitData.Result.HIT and is_instance_valid(source) and source.has_method("on_skill_hit"): source.on_skill_hit(area)

func _physics_process(delta: float) -> void:
	age+=delta
	if fading>=0:
		fading+=delta
		if fading>.12: queue_free()
		queue_redraw()
		return
	var step:=Vector2(direction*speed*delta,0)
	var ray:=PhysicsRayQueryParameters2D.create(global_position,global_position+step+Vector2(direction*18,0),1)
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty() or age>=lifetime:
		_break()
		return
	position+=step
	queue_redraw()

func _break() -> void:
	fading=0.0
	hitbox.deactivate()

func _draw() -> void:
	var fade: float=1.0 if fading<0 else 1.0-fading/.12
	var beat: int=int(age*24.0)
	# The body of the crescent in the colour of his Ki, then its white edge; it opens forward.
	BlowArt.draw(self,"crescent",beat%3,Vector2(direction*4,31),direction,Color(.55,.86,1.0,.85*fade))
	BlowArt.draw(self,"crescent",3+beat%3,Vector2(direction*4,31),direction,Color(1,1,1,fade))
	for index in 3:
		var y: float=-14+index*14
		draw_line(Vector2(-direction*(20+index*6),y),Vector2(-direction*(44+index*10),y),Color(.7,.93,1.0,.35*fade),2)
