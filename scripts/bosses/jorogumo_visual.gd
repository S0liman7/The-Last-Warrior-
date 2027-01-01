extends PixelFigure
## Jorōgumo in the ronin's pixel style: a pale woman in a dark violet kimono with a gold obi and
## long black hair, whose lower body is a yellow-and-black spider with eight legs. She hangs
## from a silver thread; before a drop, a red shadow marks the floor beneath her. Opening: she hangs
## low and limp, her legs drawn in, her hair over her face.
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
	shows_wear=true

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
	# 0..1: how far she has sunk into her opening.
	var spent: float=flow(&"spent",1.0 if owner_winded() else 0.0,8.0)
	xform(taunt_hop(),spent*.14*b.facing,Vector2(b.facing,1))
	var legs_spread: float=1.0+flow(&"spread",.35 if b.state=="attack" and b.action=="drop" else -.12 if b.state=="telegraph" else 0.0)-spent*.3
	# Hanging from her thread, she swings behind her own movement.
	var hang: float=flow(&"hang",clampf(b.velocity.x*b.facing/500.0,-1.0,1.0),5.0)
	# Eight legs, gently moving, wider when she lands.
	for side in [-1,1]:
		for k in 4:
			var root:=Vector2(side*6,-6+k*3)
			var phase: float=sin(t*(6.0 if spent<.5 else 2.0)+k*1.3+side)*(3.0-spent*2.0)+spent*9.0
			var knee:=root+Vector2(side*(16+k*3)*legs_spread-hang*4.0,-10+phase-(legs_spread-1.0)*10.0)
			var foot:=knee+Vector2(side*(8+k*2)*legs_spread-hang*7.0,18+k*2)
			# (Two of them are cut off before the end.)
			if (side==-1 and k==1 and worn(&"first_leg",.36,knee,ABDOMEN)) or (side==1 and k==2 and worn(&"second_leg",.7,knee,ABDOMEN)):
				L(root,root.lerp(knee,.55),3.2,STRIPE)
				continue
			L(root,knee,3.2,STRIPE)
			L(root.lerp(knee,.4),root.lerp(knee,.72),3.2,ABDOMEN)
			C(knee,2.0,STRIPE)
			L(knee,foot,2.3,STRIPE)
			L(knee.lerp(foot,.22),knee.lerp(foot,.5),2.3,ABDOMEN)
			for hair in 2: L(knee.lerp(foot,.3+hair*.3),knee.lerp(foot,.3+hair*.3)+Vector2(side*3,-2),.9,STRIPE)
	# The spider's body: a round, banded belly with a pale mask on it, and the waist she grows from.
	var belly: float=1.0+panting()*.1*spent
	var round_body: Array=[]
	for k in 16: round_body.append(Vector2(-5,3)+Vector2.from_angle(TAU*k/16.0)*Vector2(15.5,13.5)*belly)
	P(round_body,ABDOMEN)
	for k in 3:
		var y: float=-5+k*7
		var half: float=sqrt(maxf(0.0,1.0-pow((y-3)/13.5,2.0)))*15.0
		P([Vector2(-5-half,y-1.6),Vector2(-5,y+1.4),Vector2(-5+half,y-1.6),Vector2(-5+half*.96,y+1.4),Vector2(-5,y+4.2),Vector2(-5-half*.96,y+1.4)],STRIPE)
	P([Vector2(-8,0),Vector2(-2,0),Vector2(0,4),Vector2(-5,9),Vector2(-10,4)],Color("f2e6c8"))
	for x in [-7.4,-4.0]: R(Rect2(Vector2(x,2.4),Vector2(1.8,2.2)),STRIPE)
	strand(Vector2(-15,11),Vector2(-5,6),4.0,STRIPE)
	# The woman: kimono, obi, sleeves.
	var raise: float=flow(&"raise",1.0 if b.state=="telegraph" and b.action in ["web_spit","web_rain"] else 0.0)
	# The skirts of her kimono lie over the spider's back; spider lilies along the hem.
	P([Vector2(-9,-14),Vector2(9,-14),Vector2(13,-5),Vector2(8,-2),Vector2(4,-5),Vector2(-1,-1),Vector2(-6,-5),Vector2(-12,-3),Vector2(-14,-8)],SILK)
	P([Vector2(-9,-12),Vector2(9,-12),Vector2(8,-34),Vector2(5,-38),Vector2(-4,-38),Vector2(-8,-34)],SILK)
	P([Vector2(-9,-12),Vector2(-2,-12),Vector2(-3,-34),Vector2(-8,-34)],SILK_LIGHT)
	for k in 4:
		var at:=Vector2(-10+k*6.4,-7+(k%2)*2)
		for ray in 3: L(at,at+Vector2.from_angle(-2.4+ray*.85)*3.4,1.0,Color("e0384a"))
	# A web sewn on the cloth in silver, the collar, the golden sash with its knot.
	for k in 3: L(Vector2(7.6,-33),Vector2(-1+k*3.4,-20),.9,Color("b9a8d0"))
	L(Vector2(2.6,-27),Vector2(7.6,-25),.9,Color("b9a8d0"))
	P([Vector2(-1,-38),Vector2(6,-38),Vector2(3,-28)],SKIN)
	L(Vector2(-2,-38),Vector2(3.4,-27),1.8,Color("d8404a"))
	L(Vector2(7,-38),Vector2(1,-26),1.8,Color("f2e6f0"))
	P([Vector2(-9,-20),Vector2(-17,-25),Vector2(-18,-16),Vector2(-9,-13)],OBI.darkened(.14))
	P([Vector2(-9.4,-20),Vector2(9.4,-20),Vector2(9.4,-12),Vector2(-9.4,-12)],OBI)
	L(Vector2(-9.4,-16),Vector2(9.4,-16),1.5,Color("c4283a"))
	for k in 4: L(Vector2(-7+k*4.6,-19.4),Vector2(-5+k*4.6,-12.6),1.0,OBI.darkened(.3))
	# Long sleeves lined in red; white hands with nails.
	var hand: Vector2=Vector2(16,-22-raise*14).lerp(Vector2(13,-9),spent)
	var back_hand: Vector2=Vector2(-14,-20).lerp(Vector2(-5,-10),spent)
	P([Vector2(-7,-35),back_hand+Vector2(-3,-3),back_hand+Vector2(-5-hang*3.0,10),back_hand+Vector2(3-hang*3.0,11),Vector2(-4,-26)],SILK_LIGHT.darkened(.3))
	P([Vector2(5,-35),hand+Vector2(1,-4),hand+Vector2(2,2),hand+Vector2(0-hang*3.0,14),hand+Vector2(-7-hang*3.0,12),Vector2(4,-25)],SILK)
	L(hand+Vector2(0-hang*3.0,13.4),hand+Vector2(-7-hang*3.0,11.4),1.6,Color("d8404a"))
	C(hand+Vector2(2,-1),2.3,SKIN)
	for k in 3: L(hand+Vector2(3,-2+k),hand+Vector2(7,-4+k*2.4),1.0,SKIN)
	# Head with long hair falling down her back; spent, she lets it fall over her face.
	var head: Vector2=Vector2(1,-42)+Vector2(6,6)*spent
	var trail: float=sin(t*2.1)*1.5-hang*9.0
	C(head+Vector2(-1,-1),7,HAIR)
	C(head,6,SKIN)
	P([head+Vector2(0,-3),head+Vector2(6.6,-3),head+Vector2(6.8,1),head+Vector2(3,6.6),head+Vector2(-1,5)],SKIN)
	P([head+Vector2(-7,-5),head+Vector2(-4,-8),head+Vector2(3,-8),head+Vector2(7,-4),head+Vector2(4,-4),head+Vector2(0,-5),head+Vector2(-2,2),Vector2(-9+trail,-10).lerp(Vector2(7,-14),spent),Vector2(-12+trail,-4).lerp(Vector2(2,-10),spent),Vector2(-15+trail,-12).lerp(Vector2(-4,-16),spent)],HAIR)
	strand(head+Vector2(5,-4),Vector2(1+trail*.4,15),2.2,HAIR,1.0)
	for k in 2: L(head+Vector2(-5+k*2,-3),Vector2(-11+k*3+trail*.8,-14).lerp(Vector2(2+k*3,-20),spent),1.0,HAIR.lightened(.26))
	if not worn(&"pins",.52,head+Vector2(-3,-9),OBI):
		# A knot of hair, a red comb, two long pins with a bead.
		C(head+Vector2(-3,-9),4.2,HAIR)
		L(head+Vector2(-10,-12),head+Vector2(4,-8),1.5,OBI)
		L(head+Vector2(-8,-5),head+Vector2(2,-14),1.5,OBI)
		C(head+Vector2(2.6,-14.4),1.6,Color("d8404a"))
	_flush()
	var hunting: bool=b.state in ["telegraph","attack"] or worn(&"mask",.78)
	DR(Rect2(head+Vector2(2,-1),Vector2(3,2 if hunting else 1)),Color("e8283a") if hunting else Color("2a1a22"))
	DR(Rect2(head+Vector2(3,4),Vector2(3,1)),Color("b8202a"))
	if hunting:
		# The other six open on her brow.
		for k in 3: DR(Rect2(head+Vector2(1+k*2,-3-(k%2)),Vector2(1,1)),Color("ff5a5a"))
		for k in 3: DR(Rect2(head+Vector2(1+k*2,-5-(k%2)),Vector2(1,1)),Color("ff5a5a"))
	breath_puffs(head+Vector2(6,3),1.1)
	if b.state=="telegraph" and b.action=="web_spit":
		D(Vector2(8,-38),3,Color(1,1,1,.8))
	if b.state=="staggered":
		for i in 3:
			var angle: float=t*6.0+i*TAU/3.0
			DR(Rect2(Vector2(cos(angle)*14,-62+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
	_flush()
	xform(Vector2.ZERO)
