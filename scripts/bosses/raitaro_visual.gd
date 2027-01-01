extends NightFigure
## Raitarō in the ronin's pixel style: a child with a red skin, white hair and two small horns, in a
## tiger skin, on a cloud of his own. Seven drums hang on a ring behind him, and the one he strikes
## lights up. In the second phase the cloud turns dark and flashes. Opening: the cloud lies on the
## floor like a wet cushion, and he sits on it with his tongue out.
var SKIN:=Color("d2563c")
var SKIN_DARK:=Color("93301f")
var TIGER:=Color("e8b84a")
var DRUM:=Color("6a3a2a")
var CLOUD:=Color("c9d2ea")
var HORN:=Color("f6ecd2")
const HAIR:=Color("f2f4fb")
const DARK:=Color("1a1014")
const SILK:=Color("3f9a8c")
const GOLD:=Color("e6b84c")

func _ready() -> void:
	super()
	shadow=30.0
	crown=96.0
	ghost_speed=500.0

func _body() -> void:
	var intro: float=owner_intro()
	var beat: float=sin(b.age*20.0) if intro>=0.0 else (cos(b.clock/b.beat_seconds*TAU) if strikes("drums") else (sin(b.age*12.0)*.6 if warns("drums") else 0.0))
	var drums: float=ease_to(&"drums",on("drums") or intro>=0.0)
	var dive: float=ease_to(&"dive",strikes("dive") and not b.grounded)
	var ride: float=ease_to(&"ride",on("ride"))
	var raise: float=ease_to(&"raise",warns("ground") or warns("dive"))
	var slam: float=ease_to(&"slam",strikes("ground") or on("ball"))
	var tongue: float=ease_to(&"tongue",owner_taunting())
	var fallen: float=ease_to(&"fallen",b.state=="staggered" or b.health.dead)
	var lean: float=flow(&"lean",.62 if dive>.5 else (.42 if ride>.5 else (-.18 if raise>.5 else (.10 if winded>.5 else clampf(b.velocity.x*b.facing/1400.0,-.14,.14)))))
	xform(Vector2(0,sin(b.age*2.6)*2.0*(1.0-winded)+taunt_hop().y*.5),lean*b.facing,Vector2(b.facing,1))
	var seat: float=lerpf(-20.0,-13.0,winded)+fallen*4.0
	# The ribbon that the sky people wear: it floats behind him whatever the wind does.
	var stream: float=clampf(absf(b.velocity.x)/300.0,0.0,1.0)
	curl(Vector2(-6,seat-17),Vector2(-34-stream*16.0,-20+stream*14.0+sin(b.age*2.0)*3.0),5.0,SILK,4.0*sin(b.age*3.0))
	curl(Vector2(-8,seat-8),Vector2(-38-stream*14.0,2+sin(b.age*2.4)*3.0),4.4,SILK.darkened(.22),4.0*sin(b.age*3.4+2.0))
	_ring(Vector2(-3,seat-26),beat)
	_cloud(dive,winded,false)
	# The child on it.
	var body:=Vector2(0,seat)
	if fallen>.5: body+=Vector2(-6,0)
	var nod: float=winded*4.0
	var far_hand: Vector2=(body+Vector2(-15,-10)).lerp(body+Vector2(-14,-46+beat*13.0),drums).lerp(body+Vector2(-17,-53),raise).lerp(body+Vector2(16,4),slam).lerp(body+Vector2(-24,-30),dive).lerp(body+Vector2(15,-3),ride).lerp(body+Vector2(-13,1),winded)
	var near_hand: Vector2=(body+Vector2(17,-12)).lerp(body+Vector2(20,-46-beat*13.0),drums).lerp(body+Vector2(25,-53),raise).lerp(body+Vector2(27,2),slam).lerp(body+Vector2(-18,-38),dive).lerp(body+Vector2(20,-1),ride).lerp(body+Vector2(12,2),winded)
	near_hand=near_hand.lerp(body+Vector2(13,-34),tongue)
	_arm(body+Vector2(-7,-17),far_hand,SKIN_DARK)
	L(body+Vector2(-4,-2),body+Vector2(-14,3),6,SKIN_DARK)
	P([body+Vector2(-9,-19),body+Vector2(9,-19),body+Vector2(11,-6),body+Vector2(8,1),body+Vector2(-9,1),body+Vector2(-11,-6)],SKIN)
	P([body+Vector2(-11,-6),body+Vector2(11,-6),body+Vector2(13,4),body+Vector2(4,2),body+Vector2(-2,6),body+Vector2(-13,4)],TIGER)
	for k in 4: P([body+Vector2(-9+k*5,-5),body+Vector2(-7+k*5,-5),body+Vector2(-9+k*6,2)],DARK)
	strand(body+Vector2(-11,0),Vector2(-12,7+sin(b.age*3.0)*2.0),4.0,TIGER,2.0)
	# A round belly, and the ribbon across his chest.
	P([body+Vector2(0,-15),body+Vector2(8,-15),body+Vector2(10,-7),body+Vector2(1,-7)],SKIN.lightened(.1))
	L(body+Vector2(-9,-17),body+Vector2(9,-8),3.0,SILK)
	DR(Rect2(body+Vector2(3,-9),Vector2(2,2)),SKIN_DARK)
	L(body+Vector2(6,-1),body+Vector2(17,2),6.5,SKIN)
	L(body+Vector2(13,-1),body+Vector2(14,4),2.4,GOLD)
	C(body+Vector2(19,2),3.5,SKIN)
	for k in 3: L(body+Vector2(20,0+k*1.6),body+Vector2(23,-.4+k*1.8),1.2,SKIN_DARK)
	_head(body+Vector2(3,-29+nod),tongue)
	_arm(body+Vector2(8,-17),near_hand,SKIN)
	_cloud(dive,winded,true)
	_flush()
	if not b.health.dead and (b.phase>=1 or b.state in ["telegraph","attack"]):
		# Small lightnings run through the cloud.
		for k in 2+b.phase:
			if fposmod(b.age*3.0+k*.37,1.0)<.34:
				var at:=Vector2(-22+k*17+sin(floorf(b.age*12.0)+k)*6,-14)
				DL(at,at+Vector2(5,6),2,Color("fffbe0"))
				DL(at+Vector2(5,6),at+Vector2(1,9),2,Color("ffe27a"))
				DL(at+Vector2(1,9),at+Vector2(7,17),2,Color("fffbe0"))
	breath_puffs(body+Vector2(17,-23),1.0)
	_flush()

func _arm(shoulder: Vector2,hand: Vector2,c: Color) -> void:
	var elbow: Vector2=(shoulder+hand)*.5+Vector2(-3,4)
	L(shoulder,elbow,6,c)
	L(elbow,hand,5.5,c)
	C(hand,3.6,c)
	var along: Vector2=(hand-elbow).normalized()
	L(hand-along*5.0-along.orthogonal()*3.0,hand-along*5.0+along.orthogonal()*3.0,2.2,GOLD)
	L(hand-along*3.0,hand+along*13.0+Vector2(0,-4),2.6,HORN)
	C(hand+along*14.0+Vector2(0,-4),2.6,HORN)

func _head(at: Vector2,tongue: float) -> void:
	var mane: Array=[Vector2(-9,6),Vector2(-17,11),Vector2(-14,3),Vector2(-22,2),Vector2(-14,-4),Vector2(-22,-11),Vector2(-12,-10),Vector2(-14,-20),Vector2(-5,-14),Vector2(0,-24),Vector2(5,-14),Vector2(15,-18),Vector2(12,-6)]
	for k in mane.size(): mane[k]=at+mane[k]+(Vector2(sin(b.age*6.0+k)*1.2,cos(b.age*5.0+k)) if k%2==1 else Vector2.ZERO)
	P(mane,HAIR)
	for k in 3: L(at+Vector2(-8-k*1.5,-9+k*5),at+Vector2(-17-k,-9+k*7),1.3,HAIR.darkened(.26))
	P([at+Vector2(-7,-11),at+Vector2(-9,-24),at+Vector2(-2,-13)],HORN)
	if worn(&"horn",.62,at+Vector2(8,-20),HORN): P([at+Vector2(4,-13),at+Vector2(6,-17),at+Vector2(8,-15),at+Vector2(10,-10)],HORN)
	else:
		P([at+Vector2(4,-13),at+Vector2(9,-25),at+Vector2(10,-10)],HORN)
		L(at+Vector2(5.4,-16),at+Vector2(9.6,-15),1.1,HORN.darkened(.35))
	L(at+Vector2(-8,-16),at+Vector2(-4,-15),1.1,HORN.darkened(.35))
	P(oval(at,Vector2(11.5,10.5),0.0,12),SKIN)
	# Ears that stand off, round cheeks.
	P([at+Vector2(-7,-3),at+Vector2(-14,-5),at+Vector2(-11,3),at+Vector2(-6,3)],SKIN)
	C(at+Vector2(7,4),3.4,SKIN.lightened(.12))
	P([at+Vector2(-9,-6),at+Vector2(-4,-11),at+Vector2(1,-6),at+Vector2(5,-11),at+Vector2(10,-5),at+Vector2(8,-11),at+Vector2(-4,-14)],HAIR)
	var angry: bool=b.state in ["telegraph","attack"]
	if b.state=="staggered" or b.health.dead:
		for x in [7.0,-1.0]:
			DL(at+Vector2(x-2,-4),at+Vector2(x+2,0),1,Color.WHITE)
			DL(at+Vector2(x+2,-4),at+Vector2(x-2,0),1,Color.WHITE)
	else:
		for x in [5.0,-2.0]:
			DR(Rect2(at+Vector2(x,-4),Vector2(5,4)),Color("ffe27a") if angry else Color.WHITE)
			DR(Rect2(at+Vector2(x+3,-3),Vector2(2,3)),DARK)
			DL(at+Vector2(x-1,-6),at+Vector2(x+5,-4 if angry else -6),2,DARK)
	DR(Rect2(at+Vector2(1,4),Vector2(9,3)),Color("5a1410"))
	DR(Rect2(at+Vector2(2,3),Vector2(2,3)),Color.WHITE)
	DR(Rect2(at+Vector2(8,3),Vector2(2,3)),Color.WHITE)
	if tongue>.4 or winded>.4: DR(Rect2(at+Vector2(4,5),Vector2(4,7-panting()*2.0)),Color("ef8a8f"))

## Seven drums on a ring; the one that is struck flashes.
func _ring(at: Vector2,beat: float) -> void:
	var r: float=33.0
	var drop: float=winded*8.0
	for k in 6: L(at+Vector2.from_angle(PI*(1.02+k*.16))*r+Vector2(0,drop),at+Vector2.from_angle(PI*(1.02+(k+1)*.16))*r+Vector2(0,drop),2.4,DRUM)
	var struck_one: int=(b.beaten*2+1)%7 if strikes("drums") else (3+int(signf(beat)*2.0) if beat!=0.0 else -1)
	for k in 7:
		var place: Vector2=at+Vector2.from_angle(PI*(1.02+k*.16))*r+Vector2(0,drop)
		var lit: bool=k==struck_one and b.state!="recover"
		C(place,8.0 if lit else 7.0,DRUM)
		for nail in 6: DR(Rect2(place+Vector2.from_angle(nail*TAU/6.0)*(7.0 if lit else 6.0)-Vector2(.5,.5),Vector2(1,1)),GOLD)
		# Three skins burst before the end; the ring still flashes where a drum is struck.
		if k==1 and worn(&"drum",.3,place,HORN) or k==5 and worn(&"second_drum",.52,place,HORN) or k==3 and worn(&"third_drum",.78,place,HORN):
			C(place,5.0,Color("ffe27a") if lit else DARK)
			P([place+Vector2(-5,-1),place+Vector2(-1,1),place+Vector2(-3,4)],HORN)
			P([place+Vector2(5,0),place+Vector2(1,-1),place+Vector2(3,-4)],HORN)
			continue
		C(place,6.0 if lit else 5.0,Color("ffe27a") if lit else HORN)
		for comma in 3:
			var turn: Vector2=Vector2.from_angle(comma*TAU/3.0+b.age*(6.0 if lit else .4))
			DR(Rect2(place+turn*2.2-Vector2(1,1),Vector2(2,2)),DARK)
			DR(Rect2(place+turn.rotated(.8)*3.2-Vector2(.5,.5),Vector2(1,1)),DARK)

## The cloud in two halves: one behind him, one in front.
func _cloud(dive: float,flat: float,front: bool) -> void:
	var c: Color=CLOUD.lerp(Color("5d6688"),flow(&"storm",1.0 if b.phase>=1 and not b.health.dead else 0.0))
	c=c.lerp(Color("8a90a4"),flat*.6)
	var squash: float=1.0-flat*.35
	if not front:
		for k in 4: C(Vector2(-30-k*(7+dive*7.0),-11+sin(b.age*4.0+k)*2.0-k*1.5),8.0-k*1.6,c.darkened(.12))
		for k in 4: C(Vector2(-20+k*13,-15*squash),10.0*squash,c.darkened(.12))
		return
	for k in 5: C(Vector2(-26+k*13,-7*squash+(2.0 if k in [0,4] else 0.0)),(10.0 if k in [1,3] else 9.0)*squash,c)
	C(Vector2(30,-8*squash),6.5*squash,c)
	for k in 3:
		var at:=Vector2(-17+k*16,-8*squash)
		# Curls, as the painters draw them.
		L(at,at+Vector2(6,-3),1.6,c.darkened(.24))
		L(at+Vector2(6,-3),at+Vector2(9,1),1.6,c.darkened(.24))
		L(at+Vector2(9,1),at+Vector2(5,2),1.6,c.darkened(.24))
