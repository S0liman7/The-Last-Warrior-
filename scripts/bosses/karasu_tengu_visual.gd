extends PixelFigure
## Karasu-Tengu in the ronin's pixel style: a crow-headed mountain goblin with a black beak and
## a small black cap, a white mountain-ascetic robe with orange tassels, great black wings and a
## feather fan.
var b
var FEATHER:=Color("17161c")
var FEATHER_LIGHT:=Color("2e2c36")
var ROBE:=Color("e9e4d8")
var ROBE_SHADE:=Color("b8b2a2")
var TASSEL:=Color("e07a3a")
var BEAK:=Color("2a2622")
var FAN:=Color("3a3440")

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
	var diving: bool=b.action=="dive" and b.state=="attack" and not b.grounded
	var grounded: bool=b.action=="dive" and b.state in ["attack","recover"] and b.grounded
	var fan_up: bool=b.state=="telegraph" and b.action in ["gust","storm","feathers"]
	# He tips into a dive, banks as he glides, and spreads his wings to land.
	var tilt: float=flow(&"tilt",.5 if diving else clampf(b.velocity.x*b.facing/1400.0,-.18,.18) if not grounded else 0.0,18.0 if diving else 9.0)
	var fold: float=flow(&"fold",1.0 if diving else 0.0,20.0)
	xform(taunt_hop(),tilt*b.facing,Vector2(b.facing,1))
	# Wings: beating in the air, folded in a dive, spread wide on the ground.
	var flap: float=sin(t*(14 if not grounded else 3))*14
	flap=lerpf(flap,-24.0,fold)
	for side in [-1,1]:
		var root:=Vector2(-2,-34)
		var tip: Vector2=root+Vector2(side*-34-10,-18-flap*(1.0 if side<0 else .7))
		tip=tip.lerp(root+Vector2(-30,-6+side*4),fold)
		P([root,tip,tip+Vector2(10,18),root+Vector2(0,12)],FEATHER if side<0 else FEATHER_LIGHT)
		for k in 3: L(root+Vector2(-4,4+k*3),tip+Vector2(6+k*3,10+k*3),1,FEATHER_LIGHT)
	# Legs (bird feet) and robe.
	L(Vector2(-4,-8),Vector2(-6,0),3,Color("c9a46a"))
	L(Vector2(4,-8),Vector2(6,0),3,Color("c9a46a"))
	P([Vector2(-10,-8),Vector2(10,-8),Vector2(8,-36),Vector2(-8,-36)],ROBE)
	P([Vector2(-10,-8),Vector2(-3,-8),Vector2(-3,-36),Vector2(-8,-36)],ROBE_SHADE)
	for k in 3: C(Vector2(-4+k*4,-26),2.2,TASSEL)
	# Fan arm.
	var hand: Vector2=flow(&"fan",Vector2(12,-42) if fan_up else Vector2(17,-22) if b.state=="attack" else Vector2(14,-24))
	L(Vector2(6,-32),hand,4,ROBE)
	P([hand,hand+Vector2(14,-10),hand+Vector2(18,4),hand+Vector2(8,10)],FAN)
	for k in 3: L(hand,hand+Vector2(16,-6+k*6),1,Color("55505e"))
	# Crow head with a small black cap and a long beak.
	C(Vector2(1,-44),7,FEATHER)
	P([Vector2(6,-46),Vector2(18,-42),Vector2(6,-40)],BEAK)
	R(Rect2(Vector2(-3,-54),Vector2(6,5)),Color("0a0a0e"))
	_flush()
	DR(Rect2(Vector2(3,-46),Vector2(2,2)),Color("ff4a2a") if b.state=="telegraph" else Color("e0b44a"))
	if fan_up and b.action in ["gust","storm"]:
		for k in 4:
			var swirl: float=fposmod(t*3+k*.25,1.0)
			DR(Rect2(hand+Vector2(20+swirl*40,-12+k*6),Vector2(6,1)),Color(1,1,1,.6*(1-swirl)))
	if b.state=="staggered":
		for i in 3:
			var angle: float=t*6.0+i*TAU/3.0
			DR(Rect2(Vector2(cos(angle)*14,-66+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
	_flush()
	xform(Vector2.ZERO)
