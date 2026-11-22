extends StaticBody2D
## A wall the katana can break: cracked stone, a rotten bamboo fence, a sheet of hollow ice or
## charred planks. Three cuts break it; an Iaido Strike breaks it at once. A solid wall closes an
## alcove; a cover (not solid) only hides a door behind it. Once broken it stays broken (a
## "wall_<id>" flag in the save).
signal broken(id: String)
@export var id: String=""
@export var dimensions:=Vector2(16,80)
## "stone", "bamboo", "ice" or "wood".
@export var style: String="stone"
@export var solid: bool=true
@export var toughness: int=3
var health: CourierHealth
var shake: float=0.0
var age: float=0.0

func _ready() -> void:
	add_to_group("breakable_walls")
	collision_layer=1 if solid else 0
	collision_mask=0
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	if solid:
		var collider:=CollisionShape2D.new()
		var shape:=RectangleShape2D.new()
		shape.size=dimensions
		collider.shape=shape
		collider.position=dimensions/2
		add_child(collider)
	health=CourierHealth.new()
	health.name="Health"
	health.maximum=toughness
	health.invulnerability=.15
	add_child(health)
	health.damaged.connect(_on_damaged)
	health.died.connect(_break)
	var hurtbox:=DeliveryHurtbox.new()
	hurtbox.name="Hurtbox"
	hurtbox.collision_layer=16
	hurtbox.collision_mask=0
	hurtbox.monitoring=false
	var area:=CollisionShape2D.new()
	var box:=RectangleShape2D.new()
	box.size=dimensions+Vector2(6,0)
	area.shape=box
	area.position=dimensions/2
	hurtbox.add_child(area)
	add_child(hurtbox)

## The Iaido Strike breaks any of them in one blow.
func adjust_damage(hit: HitData) -> int:
	return toughness if hit.guard_break else 1

func cracks() -> int:
	return health.maximum-health.current

func _on_damaged(_amount: int,_direction: Vector2) -> void:
	shake=.25
	Sound.play("stone_crack",-10,1.25 if style!="ice" else 1.6)
	var room=get_parent()
	if room.get("fx")!=null: room.fx.burst(global_position+dimensions*.5,_debris(),6,140)

func _break() -> void:
	Progress.set_flag("wall_"+id)
	var room=get_parent()
	if room.get("fx")!=null:
		room.fx.burst(global_position+dimensions*.5,_debris(),18,240)
		room.fx.dust(global_position+Vector2(dimensions.x*.5,dimensions.y),0,8,1.3)
	Sound.play("crumble",-6)
	set_deferred("collision_layer",0)
	broken.emit(id)
	queue_free()

func _debris() -> Color:
	match style:
		"bamboo": return Color("a3c46a")
		"ice": return Color("d8f1ff")
		"wood": return Color("8a5a36")
	return Color("9a96a0")

func _process(delta: float) -> void:
	age+=delta
	shake=maxf(0.0,shake-delta)
	queue_redraw()

func _draw() -> void:
	var off:=Vector2(sin(age*80)*2*shake/.25,0).round()
	var w: float=dimensions.x
	var h: float=dimensions.y
	var damage: int=cracks()
	match style:
		"bamboo":
			# A rotten fence of bamboo poles tied with rope, a curtain of web across it.
			for k in int(w/12):
				var x: float=k*12+2
				var lean: float=sin(k*1.7)*3
				draw_rect(Rect2(off+Vector2(x+lean*.3,6+absf(lean)),Vector2(9,h-6-absf(lean))),Color("6f8f3c").darkened(.1*(k%2)))
				draw_rect(Rect2(off+Vector2(x+lean*.3,6+absf(lean)),Vector2(2,h-6)),Color("9cbf5e"))
				for y in range(26,int(h),36): draw_rect(Rect2(off+Vector2(x-1,y),Vector2(11,2)),Color("3e5222"))
			for y in [h*.3,h*.7]: draw_rect(Rect2(off+Vector2(0,y),Vector2(w,3)),Color("b89a5a"))
			for k in 6: draw_line(off+Vector2(w*.5,h*.35),off+Vector2(w*.5,h*.35)+Vector2.from_angle(k*TAU/6)*w*.45,Color(1,1,1,.35),1)
			if damage>0: draw_line(off+Vector2(w*.3,0),off+Vector2(w*.55,h),Color("2a2a18"),2)
			if damage>1: draw_line(off+Vector2(w*.75,h*.1),off+Vector2(w*.4,h*.9),Color("2a2a18"),2)
		"ice":
			draw_rect(Rect2(off,Vector2(w,h)),Color(.75,.9,1.0,.78))
			draw_rect(Rect2(off,Vector2(w,4)),Color(1,1,1,.9))
			draw_rect(Rect2(off+Vector2(4,6),Vector2(4,h-12)),Color(1,1,1,.45))
			draw_rect(Rect2(off+Vector2(w-8,10),Vector2(3,h-20)),Color(.55,.75,.9,.7))
			_cracks(off,w,h,damage,Color(.35,.55,.7))
		"wood":
			for k in int(h/14):
				draw_rect(Rect2(off+Vector2(0,k*14),Vector2(w,12)),Color("5a3a24").darkened(.15*(k%2)))
				draw_rect(Rect2(off+Vector2(0,k*14+11),Vector2(w,2)),Color("2a1a10"))
			draw_rect(Rect2(off+Vector2(w*.5-1,0),Vector2(2,h)),Color("ff8b3e",.25+.15*sin(age*4)))
			_cracks(off,w,h,damage,Color("1a0e08"))
		_:
			for k in int(h/16):
				var shade: Color=Color("6e6a72").darkened(.12*((k+int(w))%2))
				draw_rect(Rect2(off+Vector2(0,k*16),Vector2(w,15)),shade)
				draw_rect(Rect2(off+Vector2(0,k*16+15),Vector2(w,1)),Color("3a3640"))
			_cracks(off,w,h,damage+1,Color("26222c"))

func _cracks(off: Vector2,w: float,h: float,damage: int,colour: Color) -> void:
	# A hairline that is visible from the start, wider with every cut.
	var points:=PackedVector2Array([off+Vector2(w*.5,0),off+Vector2(w*.2,h*.3),off+Vector2(w*.7,h*.55),off+Vector2(w*.3,h*.8),off+Vector2(w*.6,h)])
	draw_polyline(points,colour,1.0+damage)
	if damage>1: draw_line(off+Vector2(w*.7,h*.55),off+Vector2(w,h*.45),colour,1.0+damage*.5)
