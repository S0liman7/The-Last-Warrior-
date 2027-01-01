extends PixelFigure
## Karasu-Tengu in the ronin's pixel style: a crow-headed mountain goblin with a black beak and
## a small black cap, a white mountain-ascetic robe with orange tassels, great black wings and a
## feather fan. Opening: he stands on the ground with his wings hanging and his beak open.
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
	shows_wear=true

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	var dying: bool=b.health.dead
	flash=1.0 if b.health.immune_left>.06 else 0.0
	modulate.a=1.0
	var t: float=b.age
	var diving: bool=b.action=="dive" and b.state=="attack" and not b.grounded
	# 0..1: how far he has sunk into his opening.
	var spent: float=flow(&"spent",1.0 if owner_winded() else 0.0,8.0)
	var grounded: bool=(b.action=="dive" and b.state in ["attack","recover"] and b.grounded) or spent>.6
	var fan_up: bool=b.state=="telegraph" and b.action in ["gust","storm","feathers"]
	# He tips into a dive, banks as he glides, and spreads his wings to land.
	var tilt: float=flow(&"tilt",.5 if diving else clampf(b.velocity.x*b.facing/1400.0,-.18,.18) if not grounded else 0.0,18.0 if diving else 9.0)
	var fold: float=flow(&"fold",1.0 if diving else 0.0,20.0)
	xform(taunt_hop(),(tilt+spent*.16)*b.facing,Vector2(b.facing,1))
	# Wings: beating in the air, folded in a dive, spread wide on the ground.
	var flap: float=sin(t*(14 if not grounded else 3))*14
	flap=lerpf(flap,-24.0,fold)
	for side in [-1,1]:
		var root:=Vector2(-2,-34)
		var tip: Vector2=root+Vector2(side*-34-10,-18-flap*(1.0 if side<0 else .7))
		tip=tip.lerp(root+Vector2(-30,-6+side*4),fold)
		# Spent, they hang at his sides with their tips on the ground.
		tip=tip.lerp(root+Vector2(side*15-9,13-panting()*2.0),spent)
		# Seven long feathers on each wing, over a row of short ones. Cuts take some of them.
		var c: Color=FEATHER if side<0 else FEATHER_LIGHT
		for k in 7:
			if side<0 and k in [2,5] and worn(&"far_feathers",.32,tip.lerp(root,.4),FEATHER_LIGHT): continue
			if side>0 and k in [1,4] and worn(&"near_feathers",.6,tip.lerp(root,.4),FEATHER_LIGHT): continue
			var from: Vector2=root.lerp(tip,.12+k*.145)
			var long:=Vector2(3+k*1.3,13+k*1.5).lerp(Vector2(-6,12),fold)
			strand(from,long,6.4,c if k%2 else c.lightened(.07),1.2)
			L(from+long*.15,from+long*.8,.9,c.lightened(.24))
		for k in 5: strand(root.lerp(tip,.08+k*.19),Vector2(2+k*.6,8+k*.5),6.0,c.lightened(.12))
		L(root,tip,4.4,c)
		L(root+Vector2(0,-1),tip+Vector2(0,-1),1.1,c.lightened(.32))
	# Talons on tall clogs with a single tooth, and short wide trousers.
	for side in [-1,1]:
		var foot:=Vector2(side*6,0)
		L(Vector2(side*4,-9),foot+Vector2(0,-4),2.6,Color("c9a46a"))
		for k in 3: L(foot+Vector2(-1,-4.6),foot+Vector2(-4+k*4,-2.6),1.3,Color("c9a46a"))
		R(Rect2(foot+Vector2(-5,-3),Vector2(11,2)),Color("7a4a2a"))
		R(Rect2(foot+Vector2(-1,-1.4),Vector2(3,3)),Color("5a3420"))
	P([Vector2(-9,-18),Vector2(9,-18),Vector2(11,-8),Vector2(6,-6),Vector2(1,-9),Vector2(-5,-6),Vector2(-11,-8)],Color("5a4a78"))
	for k in 4: L(Vector2(-6+k*4,-17),Vector2(-7.4+k*5,-8),1.0,Color("463a60"))
	# The white robe of a mountain priest, crossed bands with their orange tufts, a conch at the belt.
	P([Vector2(-9,-16),Vector2(9,-16),Vector2(8,-34),Vector2(4,-38),Vector2(-5,-38),Vector2(-8,-34)],ROBE)
	P([Vector2(-9,-16),Vector2(-3,-16),Vector2(-3,-36),Vector2(-8,-34)],ROBE_SHADE)
	L(Vector2(-3,-38),Vector2(4,-20),2.0,Color("8a5a34"))
	L(Vector2(6,-38),Vector2(-1,-20),2.0,Color("8a5a34"))
	for k in 2:
		C(Vector2(-1+k*3.0,-32+k*8),2.5,TASSEL)
		C(Vector2(4.6-k*3.4,-32+k*8),2.5,TASSEL)
	R(Rect2(Vector2(-9.4,-20),Vector2(18.8,4)),TASSEL.darkened(.35))
	P([Vector2(-9,-18),Vector2(-14,-16),Vector2(-15,-11),Vector2(-10,-12),Vector2(-7,-15)],Color("f0dcc0"))
	strand(Vector2(5,-17),Vector2(3-tilt*8.0,10+sin(t*4.0)),2.6,TASSEL,1.0)
	# The arm with the fan: seven feathers on a lacquered handle.
	var hand: Vector2=flow(&"fan",Vector2(12,-42) if fan_up else Vector2(17,-22) if b.state=="attack" else Vector2(13,-13) if spent>.1 else Vector2(14,-24))
	P([Vector2(4,-35),hand+Vector2(-1,-3),hand+Vector2(-1,3),hand+Vector2(-6,9),Vector2(3,-26)],ROBE)
	L(hand+Vector2(-5,8),hand+Vector2(-1,2.6),1.2,TASSEL)
	for k in 7:
		if k in [1,5] and worn(&"fan",.46,hand+Vector2(14,-4),FAN.lightened(.2)): continue
		var ray: Vector2=Vector2.from_angle(-1.15+k*.33)*(19.0-absf(k-3)*1.3)
		strand(hand+Vector2(1,0),ray,6.0,FAN if k%2 else FAN.lightened(.1))
		L(hand+ray*.25,hand+ray*.82,.9,FAN.lightened(.35))
	L(hand+Vector2(-5,3),hand+Vector2(2,-1),2.4,Color("b0402e"))
	C(hand,2.4,Color("c9a46a"))
	# Crow head: a ruff, feathers that stand up at the back, a long beak, the little black cap.
	var head: Vector2=Vector2(1,-44)+Vector2(5,5)*spent
	for k in 5: strand(head+Vector2(-5+k*2.6,4),Vector2(-4+k*2.2,7),4.4,FEATHER if k%2 else FEATHER_LIGHT)
	for k in 3: strand(head+Vector2(-4,-4+k*2.6),Vector2(-8-k%2*2,-4+k*3.4+sin(t*5+k)),3.6,FEATHER)
	C(head,7,FEATHER)
	P([head+Vector2(-1,-5),head+Vector2(4,-6),head+Vector2(6,-3),head+Vector2(1,-2)],FEATHER_LIGHT)
	# The beak gapes as he pants.
	var gape: float=spent*(2.0-panting()*1.5)
	P([head+Vector2(4,-3.6),head+Vector2(11,-3-gape*.5),head+Vector2(18,2-gape),head+Vector2(11,1.4-gape*.4),head+Vector2(5,2)],BEAK)
	L(head+Vector2(6,-2.8),head+Vector2(13,-1.4-gape*.7),1.1,BEAK.lightened(.34))
	if spent>.1 or b.state=="attack": P([head+Vector2(5,2),head+Vector2(14,3.4+gape),head+Vector2(4,5)],BEAK.darkened(.3))
	else: P([head+Vector2(5,2),head+Vector2(14,2.6),head+Vector2(4,4.4)],BEAK.darkened(.3))
	if worn(&"cap",.75,head+Vector2(0,-10),Color("2a2a34")): strand(head+Vector2(-1,-6),Vector2(-6,-6+sin(t*6.0)),3.0,FEATHER)
	else:
		P([head+Vector2(-4,-6),head+Vector2(-4,-10),head+Vector2(-1,-12),head+Vector2(2,-10),head+Vector2(3,-6.4)],Color("14141a"))
		L(head+Vector2(-1,-11.4),head+Vector2(-.6,-7),.9,Color("4a4a58"))
		for k in 2: L(head+Vector2(-3.4,-6),head+Vector2(2+k*3,6-k*2),.8,TASSEL.darkened(.5))
	_flush()
	DR(Rect2(head+Vector2(2,-2),Vector2(2,2)),Color("ff4a2a") if b.state=="telegraph" else Color("e0b44a"))
	breath_puffs(head+Vector2(15,3),1.1)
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
