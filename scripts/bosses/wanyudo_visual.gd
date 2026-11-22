extends PixelFigure
## Wanyūdō in the ronin's pixel style: a great ox-cart wheel wrapped in flame, its rim and spokes
## turning as it rolls, with a horned demon's face fixed upright in the hub. Toppled against a
## wall it lies on its side, the flames burning low.
var b
var WOOD:=Color("4a2e1e")
var WOOD_LIGHT:=Color("6e4a2e")
var IRON:=Color("2e2a30")
var FACE:=Color("b8302a")
var FACE_DARK:=Color("7a1a16")
const RADIUS: float=34.0

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find(b.profile.id))

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	var dying: bool=b.health.dead
	flash=1.0 if b.health.immune_left>.06 else 0.0
	modulate.a=1.0
	var t: float=b.age
	var toppled: bool=b.state=="staggered"
	var hub:=Vector2(0,-RADIUS-2)
	draw_colored_polygon(PackedVector2Array([Vector2(-30,0),Vector2(-20,-3),Vector2(20,-3),Vector2(30,0),Vector2(20,3),Vector2(-20,3)]),Color(0,0,0,.45))
	if toppled:
		# Fallen flat: an ellipse of wood with the face looking up, flames low.
		xform(Vector2(0,-10)+taunt_hop(),0.0,Vector2(1,.32))
		hub=Vector2.ZERO
	# Flames around the rim (bigger while it threatens).
	var fierce: float=1.4 if b.state in ["telegraph","attack"] else 1.0
	if toppled: fierce=.5
	for k in 14:
		var angle: float=k*TAU/14+t*2
		var lick: float=(10+6*sin(t*12+k*1.7))*fierce
		var base: Vector2=hub+Vector2.from_angle(angle)*RADIUS
		var tip: Vector2=hub+Vector2.from_angle(angle)*(RADIUS+lick)+Vector2(0,-lick*.6)
		draw_colored_polygon(PackedVector2Array([base+Vector2.from_angle(angle+1.6)*5,tip,base+Vector2.from_angle(angle-1.6)*5]),Color(1,.45+.2*sin(t*9+k),.15,.85))
	# Rim, iron band and turning spokes, with the dark gaps between them.
	C(hub,RADIUS,Color("1a100c"))
	_flush()
	draw_arc(hub,RADIUS-4,0,TAU,32,WOOD,8)
	draw_arc(hub,RADIUS-1,0,TAU,32,IRON,3)
	draw_arc(hub,RADIUS-8,0,TAU,32,WOOD_LIGHT,1)
	for k in 8:
		var angle: float=b.spin+k*TAU/8
		draw_line(hub+Vector2.from_angle(angle)*12,hub+Vector2.from_angle(angle)*(RADIUS-6),WOOD_LIGHT,4)
	# The demon's face in the hub, always upright.
	C(hub,13,FACE)
	P([hub+Vector2(-11,-6),hub+Vector2(-16,-20),hub+Vector2(-6,-10)],Color("e9e1cf"))
	P([hub+Vector2(6,-10),hub+Vector2(16,-20),hub+Vector2(11,-6)],Color("e9e1cf"))
	R(Rect2(hub+Vector2(-8,4),Vector2(16,4)),FACE_DARK)
	_flush()
	var eye: Color=Color("ffe14a") if b.state=="telegraph" else Color("ffb43a")
	DR(Rect2(hub+Vector2(-7,-4),Vector2(4,3)),eye)
	DR(Rect2(hub+Vector2(3,-4),Vector2(4,3)),eye)
	DR(Rect2(hub+Vector2(-6,5),Vector2(2,3)),Color("f2ede0"))
	DR(Rect2(hub+Vector2(4,5),Vector2(2,3)),Color("f2ede0"))
	_flush()
	xform(Vector2.ZERO)
	if toppled:
		for i in 3:
			var angle: float=t*6.0+i*TAU/3.0
			draw_rect(Rect2(Vector2(cos(angle)*16,-46+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
