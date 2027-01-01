extends NightFigure
## Nurarihyon in the ronin's pixel style: an old man with a head like a gourd, in a dark kimono with a
## purple coat over his shoulders, on wooden clogs. In one hand he has his stick, in the other a cup
## of tea that he does not spill until the third phase. Whatever he borrows burns as a sign over his
## hand. Opening: he sits down on the ground and wipes his forehead.
var KIMONO:=Color("3a2f5a")
var COAT:=Color("6a4a8e")
var SKIN:=Color("e6cdb4")
var SASH:=Color("d8a83e")
var STEEL:=Color("dfe5ee")
var HAIR:=Color("cfc8d8")
const DARK:=Color("1b1420")
const CUP:=Color("7fa08c")
const CORD:=Color("c4423a")
## The art that he shows over his hand when he borrows, by its owner.
const SIGN: Dictionary={"okon":"fox_fire","raitaro":"thunder_cut","omukade":"chain_hook","umibozu":"great_wave","iwao":"kiai","mochizuki":"full_moon","gashadokuro":"bone_hand"}

func _ready() -> void:
	super()
	shadow=20.0
	crown=112.0
	ghost_speed=430.0

func _body() -> void:
	var intro: float=owner_intro()
	var sits: float=1.0-smoothstep(.45,.75,intro) if intro>=0.0 else 0.0
	sits=maxf(sits,maxf(winded,1.0 if b.state=="staggered" else 0.0))
	var fade: float=1.0
	if strikes("stroll"): fade=1.0-struck()
	elif warns("tap"): fade=minf(1.0,.25+b.clock*5.0)
	modulate.a=fade
	var draw: float=ease_to(&"draw",strikes("cane") or strikes("tap") or strikes("long_cut"),40.0)
	var ready: float=ease_to(&"ready",warns("cane") or warns("tap") or warns("long_cut"))
	var wave: float=ease_to(&"wave",on("parade") or on("lanterns") or on("borrow"))
	var yawn: float=ease_to(&"yawn",owner_taunting())
	var lean: float=flow(&"lean",.20 if ready>.5 else (.30 if strikes("cane") and b.clock<.2 else (.10 if sits>.5 else clampf(b.velocity.x*b.facing/2200.0,-.08,.10))))
	var low: float=sits*21.0+ready*5.0
	xform(Vector2(0,stride_bob(2.5))+taunt_hop()*.2,lean*b.facing,Vector2(b.facing,1))
	var swing: float=clampf(-b.velocity.x*b.facing/45.0,-9.0,9.0)+sin(b.age*1.5)*1.2
	# Clogs and the hem of the kimono.
	for pair in [[-5.0,PI],[6.0,0.0]]:
		var foot: Vector2=level(Vector2(pair[0],-1)+foot_step(pair[1],5.0,.7),lean)
		if sits<.6:
			R(Rect2(foot+Vector2(-5,-5),Vector2(12,3)),Color("7a5236"))
			R(Rect2(foot+Vector2(-3,-3),Vector2(2,3)),Color("5a3a26"))
			R(Rect2(foot+Vector2(3,-3),Vector2(2,3)),Color("5a3a26"))
	P([Vector2(-10,-44+low),Vector2(10,-44+low),Vector2(13+swing*.3+sits*12,-5),Vector2(-13+swing-sits*8,-5)],KIMONO)
	P([Vector2(-10,-44+low),Vector2(-2,-44+low),Vector2(-3+swing*.7,-5),Vector2(-13+swing-sits*8,-5)],KIMONO.darkened(.2))
	# Fine stripes, and along the hem the waves of a river.
	for k in 6: L(Vector2(-8+k*3.2,-42+low),Vector2(-11+k*4.6+swing*.6,-9),1.0,KIMONO.lightened(.22) if k%2 else SASH.darkened(.35))
	for k in 5: L(Vector2(-11+k*5+swing*.7,-7),Vector2(-8+k*5+swing*.7,-8.4),1.3,COAT.lightened(.3))
	# The coat: it hangs from his shoulders like the wings of a moth.
	# (Its tail is cut to ribbons in the second part of the fight.)
	if worn(&"coat",.4,Vector2(-16,-22),COAT): P([Vector2(-9,-68+low),Vector2(-14,-48+low),Vector2(-19+swing,-27+sits*4),Vector2(-15+swing,-31+sits*4),Vector2(-16+swing*1.2,-15+sits*5),Vector2(-11+swing,-29+sits*4),Vector2(-8+swing,-22+sits*4),Vector2(-5,-46+low)],COAT.darkened(.15))
	else:
		P([Vector2(-9,-68+low),Vector2(-14,-48+low),Vector2(-22+swing*1.4,-13+sits*6),Vector2(-16+swing*1.2,-15+sits*5),Vector2(-10+swing,-9+sits*4),Vector2(-5,-46+low)],COAT.darkened(.15))
		L(Vector2(-21+swing*1.4,-15+sits*6),Vector2(-10+swing,-11+sits*4),1.5,SASH)
	for k in 2: L(Vector2(-10-k*2,-60+low),Vector2(-13-k*4+swing,-18+sits*5),1.1,COAT.darkened(.4))
	P([Vector2(-11,-69+low),Vector2(9,-70+low),Vector2(12,-44+low),Vector2(-12,-43+low)],KIMONO)
	P([Vector2(-3,-71+low),Vector2(8,-71+low),Vector2(3,-60+low)],SKIN.darkened(.08))
	L(Vector2(-4,-70+low),Vector2(4,-51+low),2.4,Color("b3a6c8"))
	L(Vector2(8,-70+low),Vector2(-1,-51+low),2.4,Color("b3a6c8"))
	R(Rect2(-12,-49+low,24,7),SASH)
	for k in 5: L(Vector2(-11+k*5,-48.4+low),Vector2(-8+k*5,-42.6+low),1.1,SASH.darkened(.35))
	# A gourd and a long pipe at his belt.
	L(Vector2(1,-45+low),Vector2(13,-36+low),1.6,Color("7a5236"))
	C(Vector2(13.4,-36+low),1.9,SASH.lightened(.2))
	C(Vector2(-6,-35+low+absf(swing)*.2),4.4,Color("b5762e"))
	C(Vector2(-6,-41+low+absf(swing)*.2),2.8,Color("b5762e"))
	L(Vector2(-7.4,-38.4+low),Vector2(-4.6,-38.4+low),1.2,CORD)
	P([Vector2(4,-71+low),Vector2(13,-66+low),Vector2(17,-40+low),Vector2(13+swing*.5,-20+low*.7),Vector2(11,-26+low*.8),Vector2(8,-42+low)],COAT)
	L(Vector2(5,-69+low),Vector2(9,-42+low),1.6,SASH)
	P([Vector2(-12,-71+low),Vector2(6,-73+low),Vector2(13,-66+low),Vector2(-13,-62+low)],COAT)
	# His sign on the shoulder, and the cord that holds the coat, with its tassels.
	C(Vector2(-7,-66+low),2.8,Color("e8e0ee"))
	C(Vector2(-7,-66+low),1.4,COAT)
	L(Vector2(-3,-62+low),Vector2(10,-63+low),1.8,CORD)
	for k in 2: strand(Vector2(3+k*3,-62+low),Vector2(-1+k*2+swing*.2,9+sin(b.age*2.0+k)),2.4,CORD)
	# The hand with the cup (or the hand that waves), the hand with the stick.
	var far_hand: Vector2=Vector2(9,-51+low).lerp(Vector2(11,-94),wave).lerp(Vector2(15,-74+low),yawn).lerp(Vector2(13,-70+low),sits*(1.0-smoothstep(.2,.5,intro) if intro>=0.0 else 1.0))
	_sleeve(Vector2(-6,-65+low),far_hand,KIMONO.darkened(.2))
	if b.phase<1 and wave<.5 and not (on("long_cut")):
		DR(Rect2(far_hand+Vector2(-1,-6),Vector2(9,7)),CUP)
		DR(Rect2(far_hand+Vector2(0,-6),Vector2(7,2)),Color("c7dc8a"))
		for k in 2: DR(Rect2(far_hand+Vector2(1+k*4,-12-fposmod(b.age*9.0+k*4.0,8.0)),Vector2(2,3)),Color(1,1,1,.45))
	_head(Vector2(3,-83+low)+Vector2(lean*10.0,winded*2.0),yawn)
	var near_hand: Vector2=Vector2(19,-37+low).lerp(Vector2(-6,-46+low),ready).lerp(Vector2(33,-49+low),draw).lerp(Vector2(20,-20),sits)
	_sleeve(Vector2(7,-65+low),near_hand,COAT)
	_stick(near_hand,ready,draw,sits)
	_flush()
	if on("borrow"):
		# The sign of the art that he borrowed.
		for k in b.loans.size():
			var at: Vector2=far_hand+Vector2(2+k*30,-24-3*sin(b.age*5.0))
			var id: String=SIGN.get(b.loans[k],"night_parade")
			DP(oval(at,Vector2(15,15),0.0,14),Color(RoninArts.light(id),.28))
			_flush()
			RoninArts.draw_icon(self,id,at,22.0,RoninArts.light(id))
	elif on("parade") or on("lanterns"):
		DP([far_hand+Vector2(-5,-6),far_hand+Vector2(7,-6),far_hand+Vector2(8,-20),far_hand+Vector2(-6,-20)],Color("ffc46a"))
		DR(Rect2(far_hand+Vector2(-4,-22),Vector2(10,2)),DARK)
		DR(Rect2(far_hand+Vector2(-1,-16),Vector2(4,7)),Color("fff1c2"))
	if winded>.4: for k in 2: DR(Rect2(Vector2(17+k*4,-88+low+fposmod(b.age*30.0+k*9.0,16.0)),Vector2(2,4)),Color("bfe4ff"))
	breath_puffs(Vector2(20,-78+low),1.0)
	_flush()

func _sleeve(shoulder: Vector2,hand: Vector2,c: Color) -> void:
	var down:=Vector2(0,9)
	P([shoulder+Vector2(-3,-4),hand+Vector2(-2,-4),hand+Vector2(4,0),hand+Vector2(1,3)+down,hand+Vector2(-9,1)+down,shoulder+Vector2(-4,7)],c)
	C(hand+Vector2(2,0),3.2,SKIN)

## The stick: on the ground while he stands, a blade when it is drawn.
func _stick(hand: Vector2,ready: float,draw: float,sits: float) -> void:
	if draw>.3:
		var angle: float=-.12 if not strikes("long_cut") else -.02
		var along:=Vector2.from_angle(angle)
		L(hand-along*6.0,hand+along*4.0,3.4,Color("7a5236"))
		DP([hand+along*4.0+Vector2(0,-2),hand+along*52.0,hand+along*4.0+Vector2(0,2)],STEEL)
		DL(hand+along*4.0,hand+along*50.0,1,Color.WHITE)
		if b.clock<.16: blur(&"cane",hand,angle,56.0)
		L(Vector2(-8,-40),Vector2(-26,-32),3.4,Color("7a5236"))
		return
	if ready>.3:
		# Held at his side, the thumb on the handle.
		var along:=Vector2(-.96,.28)
		L(hand+along*-8.0,hand+along*36.0,3.4,Color("7a5236"))
		DR(Rect2(hand+Vector2(4,-4),Vector2(4,3)),STEEL)
		return
	L(hand+Vector2(0,-6),Vector2(hand.x+2,-1) if sits<.5 else hand+Vector2(26,16),3.4,Color("7a5236"))
	C(hand+Vector2(0,-7),3.2,SASH)

## A skull like a gourd that grows backward, half-closed eyes, a thin beard.
func _head(at: Vector2,yawn: float) -> void:
	# Thin hair at the back of it, a long ear.
	for k in 3: strand(at+Vector2(-13-k*4,-3-k*4),Vector2(-6-k,11-k*2+sin(b.age*1.6+k)),3.0,HAIR if k%2 else HAIR.darkened(.15),1.0)
	P([at+Vector2(-10,2),at+Vector2(-20,-6),at+Vector2(-29,-15),at+Vector2(-30,-24),at+Vector2(-22,-30),at+Vector2(-9,-27),at+Vector2(3,-19),at+Vector2(11,-10),at+Vector2(12,0),at+Vector2(8,8),at+Vector2(-2,10)],SKIN)
	for fold: Array in [[Vector2(-25,-18),Vector2(-14,-14)],[Vector2(-21,-24),Vector2(-9,-18)],[Vector2(-12,-22),Vector2(-2,-14)],[Vector2(-1,-13),Vector2(8,-11)]]: L(at+fold[0],at+fold[1],1.1,SKIN.darkened(.26))
	for spot: Vector2 in [Vector2(-22,-13),Vector2(-16,-19),Vector2(-12,-10),Vector2(-25,-22)]: DR(Rect2(at+spot,Vector2(2,1)),SKIN.darkened(.34))
	P([at+Vector2(-13,0),at+Vector2(-7,-5),at+Vector2(-5,4),at+Vector2(-11,8)],HAIR)
	C(at+Vector2(-5,0),2.8,SKIN)
	P([at+Vector2(-6,1),at+Vector2(-3,1),at+Vector2(-4,8)],SKIN.darkened(.1))
	# His beard: as long as his patience, until a blade shortens it.
	var beard: float=.42 if worn(&"beard",.6,at+Vector2(8,20),HAIR) else 1.0
	P([at+Vector2(3,7),at+Vector2(10,6),at+Vector2(12,6+20*beard+sin(b.age*2.0)),at+Vector2(9,6+13*beard),at+Vector2(7,6+17*beard),at+Vector2(5,6+9*beard)],HAIR)
	L(at+Vector2(7,8),at+Vector2(9,7+11*beard),1.0,HAIR.darkened(.25))
	strand(at+Vector2(10,3),Vector2(3,9+sin(b.age*2.4)),1.8,HAIR)
	DR(Rect2(at+Vector2(11,-2),Vector2(4,3)),SKIN.darkened(.1))
	if b.state=="staggered" or b.health.dead:
		DL(at+Vector2(3,-6),at+Vector2(8,-1),1.5,DARK)
		DL(at+Vector2(8,-6),at+Vector2(3,-1),1.5,DARK)
	elif b.phase>=2 or b.state=="attack":
		DR(Rect2(at+Vector2(3,-6),Vector2(6,4)),Color.WHITE)
		DR(Rect2(at+Vector2(6,-5),Vector2(2,3)),b.signature())
		DL(at+Vector2(1,-9),at+Vector2(10,-7),2,HAIR)
	else:
		# He smiles with closed eyes.
		DL(at+Vector2(2,-3),at+Vector2(5,-5),1.5,DARK)
		DL(at+Vector2(5,-5),at+Vector2(9,-3),1.5,DARK)
		DL(at+Vector2(1,-9),at+Vector2(9,-9),2,HAIR)
	if yawn>.3: DP(oval(at+Vector2(8,4),Vector2(3.5,4.5*yawn),0.0,8),Color("5a1a24"))
	else: DL(at+Vector2(5,4),at+Vector2(11,3),1.5,Color("8a4a3a"))

func _away() -> void:
	xform(Vector2.ZERO)
	for k in 5: DR(Rect2(Vector2(-12+k*6+sin(b.age*5.0+k)*4,-20-k*12),Vector2(4,4)),Color(COAT.lightened(.3),.5))
