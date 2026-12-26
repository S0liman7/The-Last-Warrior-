extends PixelFigure
## Jorōgumo in the ronin's pixel style: a pale woman in a dark violet kimono with a gold obi and
## long black hair, whose lower body is a yellow-and-black spider with eight legs. She hangs
## from a silver thread; before a drop, a red shadow marks the floor beneath her.
var b
var SILK:=Color("3a2450")
var SILK_LIGHT:=Color("5a3a78")
var OBI:=Color("e0b44a")
var SKIN:=Color("efe2d8")
var HAIR:=Color("0e0e14")
var ABDOMEN:=Color("e0b830")
var STRIPE:=Color("1a1414")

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
	var to_floor: float=b.floor_y-b.position.y
	# The thread she hangs from, and the shadow of a coming drop.
	draw_line(Vector2(0,-46),Vector2(0,-46-600),Color(1,1,1,.35),1)
	if b.state=="telegraph" and b.action=="drop":
		var pulse: float=.4+.4*fmod(b.clock*4,1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-30,to_floor),Vector2(-18,to_floor-4),Vector2(18,to_floor-4),Vector2(30,to_floor),Vector2(18,to_floor+4),Vector2(-18,to_floor+4)]),Color(.75,.1,.1,pulse))
	xform(taunt_hop(),0.0,Vector2(b.facing,1))
	var legs_spread: float=1.0+flow(&"spread",.35 if b.state=="attack" and b.action=="drop" else -.12 if b.state=="telegraph" else 0.0)
	# Hanging from her thread, she swings behind her own movement.
	var hang: float=flow(&"hang",clampf(b.velocity.x*b.facing/500.0,-1.0,1.0),5.0)
	# Eight legs, gently moving, wider when she lands.
	for side in [-1,1]:
		for k in 4:
			var root:=Vector2(side*6,-6+k*3)
			var phase: float=sin(t*6+k*1.3+side)*3
			var knee:=root+Vector2(side*(16+k*3)*legs_spread-hang*4.0,-10+phase-(legs_spread-1.0)*10.0)
			var foot:=knee+Vector2(side*(8+k*2)*legs_spread-hang*7.0,18+k*2)
			L(root,knee,2,STRIPE)
			L(knee,foot,2,STRIPE)
	# The spider abdomen.
	C(Vector2(-4,2),14,ABDOMEN)
	for k in 3: R(Rect2(Vector2(-16,-6+k*6),Vector2(24,2)),STRIPE)
	# The woman: kimono, obi, sleeves.
	var raise: float=flow(&"raise",1.0 if b.state=="telegraph" and b.action in ["web_spit","web_rain"] else 0.0)
	P([Vector2(-9,-6),Vector2(9,-6),Vector2(8,-34),Vector2(-8,-34)],SILK)
	P([Vector2(-9,-6),Vector2(-2,-6),Vector2(-3,-34),Vector2(-8,-34)],SILK_LIGHT)
	R(Rect2(Vector2(-9,-18),Vector2(18,5)),OBI)
	L(Vector2(6,-30),Vector2(16,-22-raise*14),5,SILK)
	L(Vector2(-6,-30),Vector2(-14,-20),5,SILK)
	C(Vector2(17,-23-raise*14),2.2,SKIN)
	# Head with long hair falling down her back.
	C(Vector2(1,-42),6,SKIN)
	var trail: float=sin(t*2.1)*1.5-hang*9.0
	P([Vector2(-6,-48),Vector2(6,-48),Vector2(4,-40),Vector2(-10+trail,-12),Vector2(-14+trail,-14)],HAIR)
	R(Rect2(Vector2(-6,-49),Vector2(12,4)),HAIR)
	_flush()
	DR(Rect2(Vector2(3,-43),Vector2(2,1)),Color("d8202a") if b.state=="telegraph" else Color("2a1a22"))
	DR(Rect2(Vector2(2,-39),Vector2(3,1)),Color("b8202a"))
	if b.state=="telegraph" and b.action=="web_spit":
		D(Vector2(8,-38),3,Color(1,1,1,.8))
	if b.state=="staggered":
		for i in 3:
			var angle: float=t*6.0+i*TAU/3.0
			DR(Rect2(Vector2(cos(angle)*14,-62+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
	_flush()
	xform(Vector2.ZERO)
