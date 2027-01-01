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
	GroundArt.prepare(self)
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

## The order of the four kinds in the painted strip, and the size of one of its tiles in dots.
const STYLES: Array[String]=["stone","bamboo","ice","wood"]
const TILE: float=32.0

func _draw() -> void:
	var off:=Vector2(sin(age*80)*2*shake/.25,0).round()
	var w: float=dimensions.x
	var h: float=dimensions.y
	var column: float=maxi(0,STYLES.find(style))*TILE
	var x: float=0.0
	while x<w:
		SceneryArt.part(self,"walls",off+Vector2(x,0),Rect2(column,0,minf(TILE,(w-x)/2.0),h/2.0),SceneryArt.BAMBOO)
		x+=TILE*2.0
	# Light from the upper left, shade on the right and at the foot.
	draw_rect(Rect2(off,Vector2(w,2)),Color(1,1,1,.45))
	draw_rect(Rect2(off,Vector2(2,h)),Color(1,1,1,.22))
	draw_rect(Rect2(off+Vector2(w-4,0),Vector2(4,h)),Color(0,0,0,.34))
	draw_rect(Rect2(off+Vector2(0,h-4),Vector2(w,4)),Color(0,0,0,.34))
	match style:
		"bamboo":
			# Nobody has come this way for long: a web hangs across it.
			SceneryArt.piece(self,"web",off+Vector2(w*.5,h*.42+56),SceneryArt.BAMBOO,Color(1,1,1,.7))
			_cracks(off,w,h,cracks(),Color("1c2a12"),Color("e6f0a8"))
		"ice": _cracks(off,w,h,cracks()+1,Color("3a6a90"),Color.WHITE)
		"wood":
			draw_rect(Rect2(off+Vector2(w*.5-1,0),Vector2(2,h)),Color("ff8b3e",.25+.15*sin(age*4)))
			_cracks(off,w,h,cracks()+1,Color("0c0604"),Color("a8683e"))
		_: _cracks(off,w,h,cracks()+1,Color("16131c"),Color("b8b4bc"))

## A hairline that is visible from the start and grows wider with every cut; its lower edge catches
## the light.
func _cracks(off: Vector2,w: float,h: float,damage: int,dark: Color,light: Color) -> void:
	if damage<=0: return
	var points:=PackedVector2Array()
	for spot: Vector2 in [Vector2(.5,0),Vector2(.24,.16),Vector2(.42,.30),Vector2(.22,.44),Vector2(.68,.56),Vector2(.50,.70),Vector2(.30,.82),Vector2(.6,1)]: points.append(off+(spot*Vector2(w,h)).snapped(Vector2(2,2)))
	var wide: float=2.0*damage
	draw_polyline(PackedVector2Array(Array(points).map(func(v: Vector2) -> Vector2: return v+Vector2(wide*.5+1.0,1))),Color(light,.5),2)
	draw_polyline(points,dark,wide)
	if damage>1:
		draw_line(points[4],off+Vector2(w,h*.45),dark,wide-1.0)
		draw_line(points[1],off+Vector2(0,h*.26),dark,2)
	if damage>2: draw_line(points[5],off+Vector2(w*.95,h*.84),dark,3)
