extends Node2D
## A cave that looks like the rest of its cliff, but for a few cracks and a breath of dust. When the
## ronin steps behind the rock face it fades, and shows what is inside.
var dimensions:=Vector2(200,120)
var region: int=0
## 0 while hidden, 1 while he is inside.
var shown: float=0.0
var age: float=0.0
var back: Node2D

func _ready() -> void:
	add_to_group("hidden_caves")
	GroundArt.prepare(self)
	z_index=3
	# The back wall and the floor of the cave, behind everything in it.
	back=Node2D.new()
	back.z_as_relative=false
	back.z_index=-1
	back.draw.connect(_draw_back)
	add_child(back)

func _process(delta: float) -> void:
	age+=delta
	var p=get_tree().get_first_node_in_group("player")
	var inside: bool=is_instance_valid(p) and p.get_parent()==get_parent() and Rect2(position,dimensions).grow(4).has_point(p.position+Vector2(0,-24))
	shown=move_toward(shown,1.0 if inside else 0.0,delta*3.2)
	self_modulate.a=1.0-shown
	if get_viewport_rect().grow(80).intersects(Rect2(get_global_transform_with_canvas().origin,dimensions)): queue_redraw()

## The cave itself, painted by tools/generate_place_art.gd, and drops that fall from its roof.
func _draw_back() -> void:
	GroundArt.prepare(back)
	var picture: Texture2D=SceneryArt.ART.cave_inside
	var dots:=Vector2(dimensions.x*.5,picture.get_height())
	back.draw_rect(Rect2(Vector2.ZERO,dimensions),RoninWorld.region(region).dark)
	back.draw_texture_rect_region(picture,Rect2(Vector2(0,dimensions.y-dots.y*2.0),dots*2.0),Rect2(Vector2.ZERO,dots),SceneryArt.TINT[clampi(region,0,4)])

func _draw() -> void:
	var p: Dictionary=RoninWorld.region(region)
	preload("res://scripts/terrain.gd").draw_rock(self,Rect2(Vector2.ZERO,dimensions),region,position)
	# The cracks: enough to make somebody look twice.
	var middle:=Vector2(dimensions.x*.5,dimensions.y*.55)
	var crack: Texture2D=SceneryArt.ART.cave_crack
	draw_texture_rect(crack,Rect2((middle-crack.get_size()).round(),crack.get_size()*2.0),false)
	for k in 3:
		var fall: float=fposmod(age*.35+k*.37,1.0)
		draw_rect(Rect2((middle+Vector2(-14+k*13,fall*dimensions.y*.4)).round(),Vector2(2,2)),Color(p.top,.5*(1.0-fall)))
