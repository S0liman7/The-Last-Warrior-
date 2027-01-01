extends NightFigure
## Oroku in the ronin's pixel style: a kimono with a golden sash and a big bow, folded sleeves, and a
## white face with a black bun and three pins. Between them is her neck: as short as anybody's while
## she waits, and thirteen pieces long when it strikes. When the head flies alone, the collar is empty.
## Opening: the neck lies on the floor in a loop, with the head at its end.
var KIMONO:=Color("7a4a6e")
var SASH:=Color("e0a83e")
var SKIN:=Color("f6e6d8")
var HAIR:=Color("1a141c")
var LIPS:=Color("c4283a")
var PIN:=Color("ffd98a")
const JOINTS: int=13
const PLUM:=Color("f2a0b8")
const PAPER:=Color("fbf4ea")

func _ready() -> void:
	super()
	shadow=20.0
	crown=128.0

func _body() -> void:
	var intro: float=owner_intro()
	var bow: float=sin(clampf(intro,0,1)*PI) if intro>=0.0 else 0.0
	var kneel: float=ease_to(&"kneel",winded>.5 or b.state=="staggered" or b.health.dead)
	var giggle: float=ease_to(&"giggle",owner_taunting())
	var reach: float=ease_to(&"reach",on("pins"))
	var lean: float=flow(&"lean",-.12 if warns("bite") else (.16 if strikes("bite") else 0.0))+bow*.5
	var low: float=kneel*16.0
	xform(taunt_hop()*.3,lean*b.facing,Vector2(b.facing,1))
	var sway: float=clampf(-b.velocity.x*b.facing/40.0,-7.0,7.0)+sin(b.age*1.6)
	# The big bow on her back, the skirt with its hem, the coat with its collar.
	strand(Vector2(-17,-46+low),Vector2(-5+sway*.5,30),9.0,SASH.darkened(.28),2.0)
	P([Vector2(-11,-52+low),Vector2(-20,-63+low),Vector2(-29,-60+low),Vector2(-28,-50+low),Vector2(-18,-47+low)],SASH.darkened(.05))
	P([Vector2(-11,-48+low),Vector2(-24,-48+low),Vector2(-29,-40+low),Vector2(-24,-33+low),Vector2(-12,-42+low)],SASH.darkened(.16))
	for k in 2: L(Vector2(-13,-50+low+k*4),Vector2(-25,-56+low+k*14),1.2,SASH.darkened(.4))
	# White socks on lacquered clogs show under the hem.
	for x in [-8.0,7.0]:
		P([Vector2(x+sway*.5,-6),Vector2(x+6+sway*.5,-6),Vector2(x+10+sway*.5,-2),Vector2(x+sway*.5,-2)],PAPER)
		R(Rect2(Vector2(x-1+sway*.5,-2),Vector2(12,2)),LIPS.darkened(.35))
	P([Vector2(-11,-46+low),Vector2(11,-46+low),Vector2(13+sway*.2+kneel*6,-20+low*.4),Vector2(15+sway*.4+kneel*8,-3),Vector2(-16+sway-kneel*8,-3),Vector2(-13+sway*.4-kneel*6,-22+low*.4)],KIMONO)
	P([Vector2(-11,-46+low),Vector2(-3,-46+low),Vector2(-5+sway*.7,-3),Vector2(-16+sway-kneel*8,-3),Vector2(-13+sway*.4-kneel*6,-22+low*.4)],KIMONO.darkened(.2))
	P([Vector2(-16+sway-kneel*8,-7),Vector2(15+sway*.4+kneel*8,-7),Vector2(16+sway*.4+kneel*8,-2),Vector2(-17+sway-kneel*8,-2)],LIPS.darkened(.1))
	for k in 5: L(Vector2(-14+k*7+sway*.7,-5),Vector2(-11+k*7+sway*.7,-5),1.2,SASH)
	# The edge where the cloth crosses, plum blossom on a branch.
	L(Vector2(3,-45+low),Vector2(7+sway*.5,-7),1.8,LIPS)
	L(Vector2(-7+sway*.5,-12+low*.3),Vector2(9+sway*.2,-34+low*.7),1.2,KIMONO.darkened(.5))
	for k in 6:
		var at:=Vector2([-8,-3,2,8,11,-6][k]+sway*.4,[-13,-21,-27,-33,-16,-32][k]+low*.6)
		R(Rect2(at-Vector2(2.3,.9),Vector2(4.6,1.8)),PLUM)
		R(Rect2(at-Vector2(.9,2.3),Vector2(1.8,4.6)),PLUM)
		DR(Rect2(at-Vector2(.5,.5),Vector2(1,1)),SASH)
	P([Vector2(-12,-70+low),Vector2(10,-71+low),Vector2(13,-46+low),Vector2(-13,-46+low)],KIMONO)
	P([Vector2(-12,-70+low),Vector2(-5,-70+low),Vector2(-6,-48+low),Vector2(-13,-46+low)],KIMONO.darkened(.2))
	# The collar stands off her neck in three layers.
	P([Vector2(-5,-72+low),Vector2(9,-72+low),Vector2(3,-57+low)],SKIN)
	L(Vector2(-6,-72+low),Vector2(4,-54+low),3.0,PAPER)
	L(Vector2(10,-72+low),Vector2(1,-54+low),3.0,PAPER)
	L(Vector2(-8,-71+low),Vector2(3,-53+low),1.6,LIPS)
	# The golden sash with its pattern, its cord and a clasp.
	R(Rect2(-13,-54+low,26,11),SASH)
	for k in 5: L(Vector2(-12+k*5.4,-53+low),Vector2(-8+k*5.4,-44+low),1.2,SASH.darkened(.28) if k%2 else SASH.lightened(.35))
	L(Vector2(-13,-48.5+low),Vector2(13,-48.5+low),2.0,LIPS)
	C(Vector2(4,-48.5+low),2.4,PIN)
	var near: Vector2=Vector2(12,-46+low).lerp(Vector2(15,-82),giggle).lerp(Vector2(27,-66),reach).lerp(Vector2(15,-16),kneel)
	_sleeve(Vector2(-8,-66+low),Vector2(4,-45+low).lerp(Vector2(-14,-14),kneel),KIMONO.darkened(.18))
	_sleeve(Vector2(8,-66+low),near,KIMONO)
	_flush()
	# The neck and the head are drawn in the directions of the room.
	xform(Vector2.ZERO)
	var collar:=Vector2(b.facing*(1.0+lean*60.0),-68+low+bow*10)
	var alone: bool=strikes("night_head") and b.clock>.12 and b.clock<b.dives*b.dive_gap+.2
	var at: Vector2=b.head+Vector2(b.facing*bow*30,bow*34)
	if not alone:
		_neck(collar,at)
		_flush()
	else:
		# Nobody at home: a dark collar, and a thread of mist after the head.
		DR(Rect2(collar+Vector2(-5,-3),Vector2(10,4)),Color("140a10"))
		for k in 6: DR(Rect2(collar.lerp(at,(k+1)/7.0)+Vector2(sin(b.age*7.0+k)*6,cos(b.age*5.0+k)*5)-Vector2(2,2),Vector2(4,4)),Color("f2a0b8",.6-.07*k))
	_head(at)
	_flush()

func _sleeve(shoulder: Vector2,hand: Vector2,c: Color) -> void:
	if c==KIMONO and worn(&"sleeve",.55,hand+Vector2(-2,10),KIMONO): P([shoulder+Vector2(-3,-4),hand+Vector2(-3,-4),hand+Vector2(5,0),hand+Vector2(3,7),hand+Vector2(-1,4),hand+Vector2(-4,14),hand+Vector2(-7,6),hand+Vector2(-11,10),shoulder+Vector2(-5,8)],c)
	else:
		P([shoulder+Vector2(-3,-4),hand+Vector2(-3,-4),hand+Vector2(5,0),hand+Vector2(2,18),hand+Vector2(-10,15),shoulder+Vector2(-5,8)],c)
		L(hand+Vector2(2,17),hand+Vector2(-10,14),1.8,LIPS)
		L(hand+Vector2(4.4,1),hand+Vector2(1.6,17),1.3,PAPER)
		R(Rect2(hand+Vector2(-6,7),Vector2(4.6,1.8)),PLUM)
		R(Rect2(hand+Vector2(-4.6,5.6),Vector2(1.8,4.6)),PLUM)
	C(hand+Vector2(5,0),3,SKIN)
	for k in 2: L(hand+Vector2(6,-1+k*1.6),hand+Vector2(9.4,-1.4+k*2),1.1,SKIN)

## Thirteen joints from the collar to the chin: it bends upward when it is short, sags when it is long,
## and lies in a loop on the floor in the opening.
func _neck(from: Vector2,to: Vector2) -> void:
	var chin: Vector2=to+Vector2(0,10)
	var long: float=from.distance_to(chin)
	var points: Array[Vector2]=[from]
	for k in range(1,JOINTS):
		var t: float=k/float(JOINTS-1)
		var at: Vector2=from.lerp(chin,t)
		var bend: float=sin(t*PI)
		if winded>.3 and b.state!="attack": at+=Vector2(sin(t*TAU*1.5)*20.0,0).lerp(Vector2.ZERO,1.0-winded)+Vector2(0,bend*10.0)
		else: at+=Vector2(0,-bend*clampf(150.0-long*.35,-40.0,34.0))+Vector2(0,sin(t*TAU*2.0-b.age*9.0)*clampf(long*.03,0.0,9.0)*bend)
		at.y=minf(at.y,-5.0)
		points.append(at)
	if on("noose"):
		# A loop of it lies around the ronin's place.
		var ring: Vector2=b.bite_to+Vector2(0,-40)
		var tight: float=1.0-clampf((b.clock-b.noose_warning)*7.0,0,.55) if b.state=="attack" else 1.0
		if b.state=="attack":
			for k in 12:
				var turn: float=TAU*k/12.0
				L(ring+Vector2(cos(turn)*64*tight,sin(turn)*36),ring+Vector2(cos(turn+TAU/12.0)*64*tight,sin(turn+TAU/12.0)*36),8,SKIN.darkened(.12 if sin(turn)<0.0 else 0.0))
	for k in JOINTS-1: L(points[k],points[k+1],9.0 if k<JOINTS-3 else 8.0,SKIN)
	for k in range(1,JOINTS-1,2): DR(Rect2(points[k]-Vector2(1,4),Vector2(2,8)),SKIN.darkened(.14))
	# A red cord with a bell at its root; the cuts it took on the way.
	C(points[1],4.9,LIPS)
	C(points[1]+Vector2(0,4),2.2,PIN)
	for scar: Array in [[4,.28],[7,.46],[9,.64],[6,.82]]:
		if wear>=scar[1]: DL(points[scar[0]]+Vector2(-4,-3),points[scar[0]]+Vector2(4,3),1.6,LIPS.darkened(.25))

func _head(at: Vector2) -> void:
	var tilt: float=0.0
	if winded>.4 or b.state=="staggered" or b.health.dead: tilt=1.2
	elif strikes("bite"): tilt=.25
	elif strikes("night_head") and b.thrown: tilt=.9
	else: tilt=sin(b.age*1.9)*.08
	var bite: float=ease_to(&"bite",strikes("bite") or strikes("night_head") or strikes("lash") or warns("bite") and warned()>.6)
	xform(at,flow(&"tilt",tilt)*b.facing,Vector2(b.facing,1))
	# Hair behind, the face, the fringe, the bun with its pins.
	P([Vector2(-14,2),Vector2(-15,-9),Vector2(-8,-17),Vector2(6,-17),Vector2(13,-9),Vector2(8,2),Vector2(-9,12)],HAIR)
	P([Vector2(-7,-8),Vector2(10,-9),Vector2(13,0),Vector2(9,10),Vector2(1,13),Vector2(-7,7)],SKIN)
	P([Vector2(-10,-8),Vector2(-4,-15),Vector2(8,-15),Vector2(13,-8),Vector2(4,-10)],HAIR)
	L(Vector2(-8,-11),Vector2(4,-14),1.2,HAIR.lightened(.3))
	# A lock on each side of the face, two smudged brows high on the forehead.
	strand(Vector2(-7,-6),Vector2(-1,17),3.4,HAIR,1.0)
	strand(Vector2(11,-8),Vector2(1,12),2.4,HAIR,-1.0)
	if worn(&"bun",.62,Vector2(-6,-22),HAIR):
		# Her hair came down: it streams behind the head.
		for k in 4: curl(Vector2(-9+k*2,-13),Vector2(-20-k*3,-6+k*9+sin(b.age*4.0+k)*3.0),5.0,HAIR if k%2 else HAIR.lightened(.08),3.0*sin(b.age*5.0+k))
		if not strikes("pins"): L(Vector2(-16,-16),Vector2(2,-19),2.4,PIN)
	else:
		C(Vector2(-6,-21),8.5,HAIR)
		C(Vector2(-13,-14),5.0,HAIR)
		L(Vector2(-11,-25),Vector2(-3,-26),1.2,HAIR.lightened(.3))
		P([Vector2(-1,-17),Vector2(6,-18),Vector2(8,-14),Vector2(0,-13)],LIPS)
		if not strikes("pins"):
			L(Vector2(-16,-26),Vector2(4,-17),2.4,PIN)
			if not worn(&"pin",.34,Vector2(1,-28),PIN):
				L(Vector2(-13,-15),Vector2(1,-28),2.4,PIN)
				C(Vector2(4,-29),2.6,LIPS)
			for k in 2: DL(Vector2(5+k*2,-16),Vector2(5.6+k*2.4+sin(b.age*5.0+k),-10),1,PIN)
	for x in [0.0,7.0]: DR(Rect2(x,-9,3,1),Color("8a7684"))
	var awake: bool=b.state in ["telegraph","attack"] or b.phase>=1
	if b.state=="staggered" or b.health.dead:
		for x in [7.0,0.0]:
			DL(Vector2(x-2,-5),Vector2(x+2,-1),1,HAIR)
			DL(Vector2(x+2,-5),Vector2(x-2,-1),1,HAIR)
	elif awake:
		for x in [0.0,7.0]:
			DR(Rect2(x-1,-5,5,4),Color("fff1a8"))
			DR(Rect2(x+1,-5,2,4),LIPS)
	else:
		DL(Vector2(-2,-3),Vector2(3,-3),1.5,HAIR)
		DL(Vector2(6,-3),Vector2(11,-3),1.5,HAIR)
	DR(Rect2(0,1,3,2),Color("f2a0b8"))
	if bite>.2:
		DP([Vector2(1,3),Vector2(13,2),Vector2(12,4+9*bite),Vector2(3,4+10*bite)],Color("4a0c18"))
		for k in 3: DR(Rect2(3+k*3.4,3,2,3),Color.WHITE)
		DR(Rect2(5,2+8*bite,5,3),LIPS)
	else:
		DR(Rect2(5,5,5,3),LIPS)
		if winded>.4: DR(Rect2(8,7,4,6-panting()*2.0),Color("e8707e"))
	_flush()
	breath_puffs(Vector2(17,3),1.0)
