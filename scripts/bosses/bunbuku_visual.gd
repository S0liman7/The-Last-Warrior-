extends NightFigure
## Bunbuku in the ronin's pixel style: a fat iron kettle on two short legs, a tanuki's head with dark
## eye patches and a leaf on it, a striped tail, and the lid in his paw. Rolling he is only the kettle;
## shut in, two eyes look out under the lid. In the second phase the iron glows. Opening: he sits on
## his tail with his tongue out, and the last steam leaves him.
var FUR:=Color("8a5a34")
var FUR_LIGHT:=Color("d0a56e")
var IRON:=Color("4b474e")
var IRON_LIGHT:=Color("7e7882")
var BELLY:=Color("ead9b0")
var LEAF:=Color("6aa03c")
const CANE:=Color("b88a4c")
var dark:=Color("3a2418")
var iron:=Color("4b474e")
var turn: float=0.0

func _ready() -> void:
	super()
	shadow=30.0
	crown=92.0

func _body() -> void:
	dark=FUR.darkened(.5)
	var glow: float=flow(&"glow",(.34+.1*sin(b.age*5.0)) if b.phase>=1 and not b.health.dead else 0.0)
	iron=IRON.lerp(Color("d8501e"),glow)
	if strikes("roll") or (warns("roll") and warned()>.35) or (b.action=="roll" and b.state=="recover" and not b.resting):
		_rolling()
		return
	# Before the fight there is only an old kettle. It begins to rattle, and then it grows legs.
	var intro: float=owner_intro()
	var asleep: bool=b.state=="dormant" or intro>=0.0 and intro<.4
	var shut: float=ease_to(&"shut",b.shut or warns("scald") or asleep,30.0)
	var steam: float=ease_to(&"steam",on("steam"))
	var throw: float=ease_to(&"throw",strikes("lid"))
	var ready: float=ease_to(&"ready",warns("lid"))
	var low: float=flow(&"low",11.0 if asleep else 9.0*warned() if warns("drop") else (12.0 if owner_winded() else (6.0 if b.shut else 0.0)))
	var tuck: float=ease_to(&"tuck",strikes("drop") and b.in_air)
	var drum: float=sin(b.age*15.0) if intro>=.4 or owner_taunting() else 0.0
	var lean: float=flow(&"lean",-.16*warned() if warns("steam") else (.12 if strikes("steam") else (-.2 if warns("lid") else (.16 if strikes("lid") else clampf(b.velocity.x*b.facing/2400.0,-.08,.12)))))
	var shiver: float=sin(b.age*60.0)*1.6 if b.shut and b.rang or warns("scald") or asleep and intro>.12 else 0.0
	xform(Vector2(shiver,low+stride_bob(3.0)-tuck*10.0)+taunt_hop(),lean*b.facing,Vector2(b.facing,1))
	var far_foot: Vector2=level(Vector2(-11,-1-low)+foot_step(PI,5.0,.7),lean).lerp(Vector2(-14,-10),tuck)
	var near_foot: Vector2=level(Vector2(12,-1-low)+foot_step(0.0,5.0,.7),lean).lerp(Vector2(16,-10),tuck)
	# The tail, fat and striped.
	var wag: float=sin(b.age*3.4)*3.0+drum*3.0
	var open: float=1.0-shut
	if open>.1:
		for k in 4: C(Vector2(-24-k*5.0*open,-16-k*7.0+wag*k*.3),(9.5-absf(k-1.4)*1.3)*open,FUR if k%2==0 else dark)
	if not asleep:
		L(Vector2(-9,-12),far_foot,8,dark)
		P([far_foot+Vector2(-5,1),far_foot+Vector2(-4,-4),far_foot+Vector2(4,-4),far_foot+Vector2(9,-1),far_foot+Vector2(8,1)],dark)
		L(Vector2(9,-12),near_foot,8,FUR)
		P([near_foot+Vector2(-5,1),near_foot+Vector2(-4,-4),near_foot+Vector2(4,-4),near_foot+Vector2(10,-1),near_foot+Vector2(9,1)],FUR)
		for k in 3: L(near_foot+Vector2(2.4+k*2.6,-2),near_foot+Vector2(3.4+k*2.6,1),1,dark)
	_kettle(Vector2(0,-31))
	# The far arm, and the head behind the rim of the kettle.
	var head:=Vector2(7+lean*20.0,-61+shut*22.0+winded*3.0)
	if open>.35:
		_head(head,drum)
	# The lid: in his paw like a cymbal, on the kettle when he is shut in, gone while it flies.
	var paw: Vector2=Vector2(25,-37).lerp(Vector2(-17,-52),ready).lerp(Vector2(37,-42),throw).lerp(Vector2(20,-88),steam).lerp(Vector2(23,-18),winded)
	paw+=Vector2(0,drum*4.0)
	if open>.35:
		L(Vector2(13,-44),paw,7,FUR)
		C(paw,4.5,dark)
		for k in 3: L(paw+Vector2(1,-3+k*3),paw+Vector2(5,-3.6+k*3),1.3,dark.lightened(.25))
		L(Vector2(-13,-44),Vector2(-24,-30-drum*5.0).lerp(Vector2(-22,-16),winded),6,FUR)
	if not _lid_flies():
		var lid: Vector2=(paw+Vector2(2,-3)).lerp(Vector2(0,-57+shiver),shut)
		var tip: float=lerpf(.5-ready*.9+throw*.6,0.0,shut)
		P(oval(lid,Vector2(17,6.5),tip),IRON_LIGHT.lerp(Color("e0602a"),glow))
		P(oval(lid+Vector2(0,-3).rotated(tip),Vector2(11,4),tip),iron)
		for k in 3: L(lid+Vector2(-9+k*7,-.6).rotated(tip),lid+Vector2(-6+k*7,.8).rotated(tip),1.0,iron)
		if not worn(&"knob",.6,lid+Vector2(0,-8),IRON_LIGHT): C(lid+Vector2(0,-7).rotated(tip),3,IRON_LIGHT)
	_flush()
	if b.shut:
		# Two eyes in the dark under the lid.
		if fposmod(b.age,1.3)>.14:
			DR(Rect2(Vector2(2,-52),Vector2(4,3)),Color("ffe9a0"))
			DR(Rect2(Vector2(11,-52),Vector2(4,3)),Color("ffe9a0"))
	if steam>.2 or warns("scald") or b.phase>=1 or winded>.3:
		for k in 4:
			var rise: float=fposmod(b.age*1.3+k*.25,1.0)
			DR(Rect2(Vector2(33+rise*7.0,-46-rise*24.0),Vector2(5,5)*(.6+rise)),Color(1,1,1,.55*(1.0-rise)))
	breath_puffs(head+Vector2(18,4),1.2)
	_flush()

## The kettle itself: a round belly cast with hail and waves, a seam with rivets, a spout in front and a
## handle wrapped in cane behind. Every hard blow leaves a dent in it.
func _kettle(at: Vector2) -> void:
	for pair: Array in [[Vector2(-20,-12),Vector2(-31,-20)],[Vector2(-31,-20),Vector2(-27,-31)],[Vector2(-27,-31),Vector2(-13,-24)]]: L(at+pair[0],at+pair[1],4.4,iron)
	for k in 3: L(at+Vector2(-33.4+k*1.5,-21-k*3.4),at+Vector2(-28+k*1.5,-22.6-k*3.4),1.5,CANE)
	_spout(at)
	P(oval(at,Vector2(25,23),0.0,16),iron)
	_cast(at)
	P(oval(at+Vector2(0,-21),Vector2(15,4)),iron.darkened(.35))
	DR(Rect2(at+Vector2(-17,-12),Vector2(3,9)),Color(1,1,1,.22))

## (Its tip breaks off in the last part of the fight.)
func _spout(at: Vector2) -> void:
	if worn(&"spout",.78,at+Vector2(34,-15),iron): P([at+Vector2(17,-2),at+Vector2(26,-10),at+Vector2(28,-6),at+Vector2(31,-7),at+Vector2(31,0),at+Vector2(26,9),at+Vector2(17,12)],iron)
	else:
		P([at+Vector2(17,-2),at+Vector2(33,-17),at+Vector2(38,-14),at+Vector2(27,9),at+Vector2(17,12)],iron)
		L(at+Vector2(31.6,-17.6),at+Vector2(39,-13.4),2.8,IRON_LIGHT)

## What is cast and beaten into the iron: soot below, the seam, waves, hail, and the dents.
func _cast(at: Vector2) -> void:
	P([at+Vector2(-20,13),at+Vector2(20,13),at+Vector2(12,20.5),at+Vector2(0,23),at+Vector2(-12,20.5)],iron.darkened(.34))
	R(Rect2(at+Vector2(-27,1),Vector2(54,5)),IRON_LIGHT.lerp(Color("ff8a3a"),clampf((iron.r-IRON.r)*1.6,0,1)))
	for k in 6: DR(Rect2(at+Vector2(-23+k*9,2.4),Vector2(2,2)),Color(0,0,0,.45))
	for k in 5:
		L(at+Vector2(-20+k*8,-1.6),at+Vector2(-16+k*8,-4.6),1.2,iron.lightened(.26))
		L(at+Vector2(-16+k*8,-4.6),at+Vector2(-12+k*8,-1.6),1.2,iron.lightened(.26))
	for row in 3:
		for k in 5-row/2*2: DR(Rect2(at+Vector2(-14+k*7+row%2*3+row/2*7,-9-row*4),Vector2(2,2)),iron.lightened(.25))
	for dent: Array in [[&"dent",.3,Vector2(-12,11),5.4],[&"deep_dent",.5,Vector2(12,-9),4.6]]:
		if not worn(dent[0],dent[1],at+dent[2],iron.lightened(.4)): continue
		P(oval(at+dent[2],Vector2(dent[3],dent[3]*.76),.5,8),iron.darkened(.46))
		L(at+dent[2]+Vector2(-dent[3]*.8,dent[3]*.5),at+dent[2]+Vector2(dent[3]*.6,dent[3]*.9),1.2,iron.lightened(.4))

func _head(at: Vector2,drum: float) -> void:
	P([at+Vector2(-10,-8),at+Vector2(-9,-20),at+Vector2(-1,-11)],FUR)
	P([at+Vector2(3,-11),at+Vector2(9,-20),at+Vector2(12,-7)],FUR)
	for side: Array in [[Vector2(-8,-10),Vector2(-8,-17),Vector2(-3,-11)],[Vector2(5,-11),Vector2(8,-17),Vector2(10,-9)]]: P([at+side[0],at+side[1],at+side[2]],dark)
	# Cheeks with tufts of fur.
	for k in 3: P([at+Vector2(-9,-2+k*4),at+Vector2(-18,0+k*4.6),at+Vector2(-9,4+k*3)],FUR if k%2 else FUR.darkened(.14))
	P(oval(at,Vector2(15,12.5),0.0,14),FUR)
	P([at+Vector2(5,0),at+Vector2(21,3),at+Vector2(19,8),at+Vector2(4,10)],FUR_LIGHT)
	P([at+Vector2(2,-6),at+Vector2(13,-5),at+Vector2(14,2),at+Vector2(5,3)],dark)
	P([at+Vector2(-6,-6),at+Vector2(-1,-7),at+Vector2(0,1),at+Vector2(-7,1)],dark)
	# The leaf that lets him change his shape. Half of it is cut away.
	if worn(&"leaf",.42,at+Vector2(8,-18),LEAF): P([at+Vector2(-3,-12),at+Vector2(1,-18),at+Vector2(3,-15),at+Vector2(6,-16),at+Vector2(4,-11)],LEAF)
	else:
		P([at+Vector2(-3,-12),at+Vector2(0,-20),at+Vector2(6,-23),at+Vector2(13,-19),at+Vector2(11,-13),at+Vector2(5,-11)],LEAF)
		L(at+Vector2(-2,-11),at+Vector2(11,-20),1.2,LEAF.darkened(.4))
		for k in 2: L(at+Vector2(3+k*4,-14.6-k*2.6),at+Vector2(3.6+k*4,-19-k*1.6),1.0,LEAF.darkened(.3))
	for k in 3: DL(at+Vector2(14,4+k),at+Vector2(24,3+k*3),1,FUR_LIGHT.lightened(.3))
	DR(Rect2(at+Vector2(18,1),Vector2(4,3)),Color("1a100c"))
	if b.state=="staggered" or b.health.dead:
		for x in [7.0,-4.0]:
			DL(at+Vector2(x-2,-4),at+Vector2(x+2,0),1,Color("fff6e0"))
			DL(at+Vector2(x+2,-4),at+Vector2(x-2,0),1,Color("fff6e0"))
	else:
		DR(Rect2(at+Vector2(7,-3),Vector2(3,3)),Color("fff1a8") if b.state=="telegraph" else Color("fff6e0"))
		DR(Rect2(at+Vector2(-4,-3),Vector2(2,3)),Color("fff1a8") if b.state=="telegraph" else Color("fff6e0"))
	if winded>.4: DR(Rect2(at+Vector2(13,8),Vector2(4,6-panting())),Color("d8606a"))
	elif drum!=0.0: DR(Rect2(at+Vector2(11,7),Vector2(6,3)),Color("7a2a24"))

## A kettle on its way: it turns with the ground it covers.
func _rolling() -> void:
	turn+=get_process_delta_time()*(b.velocity.x/24.0 if absf(b.velocity.x)>30.0 else 14.0*b.facing*(1.0 if b.state=="telegraph" else 0.0))
	ghosting=b.state=="attack"
	xform(Vector2(0,-26),turn,Vector2.ONE)
	_spout(Vector2.ZERO)
	L(Vector2(-19,-12),Vector2(-30,-18),4,iron)
	L(Vector2(-30,-18),Vector2(-24,-29),4,iron)
	C(Vector2.ZERO,25,iron)
	_cast(Vector2.ZERO)
	P(oval(Vector2(0,-21),Vector2(14,4)),FUR)
	P([Vector2(-22,12),Vector2(-32,20),Vector2(-20,22)],FUR)
	_flush()
	xform(Vector2.ZERO)
	if absf(b.velocity.x)>100.0:
		for k in 4:
			var back: float=fposmod(b.age*5.0+k*.25,1.0)
			DR(Rect2(Vector2(-signf(b.velocity.x)*(20+back*34),-5-back*13),Vector2(5,4)*(1.0-back*.5)),Color(.85,.78,.66,.6*(1.0-back)))
	_flush()

func _lid_flies() -> bool:
	return get_tree().get_nodes_in_group("boss_dangers").any(func(danger) -> bool: return danger.kind=="disc" and not danger.cancelled)
