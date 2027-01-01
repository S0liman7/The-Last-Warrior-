extends NightFigure
## Gashadokuro in the ronin's pixel style: the upper half of a skeleton that stands in the earth: a
## spine, five pairs of ribs, long arm bones that lean on the ground, a torn red banner around its
## neck, and a skull that is held by nothing but green fire. When it falls apart, the same bones lie in
## a heap; when it gathers, they fly to their places. Opening: the skull lies before its ribs.
var BONE:=Color("e6dcc4")
var BONE_SHADE:=Color("a4977e")
var HOLLOW:=Color("1a1114")
var GLOW:=Color("7ff0c0")
var RAG:=Color("6a2a26")
var TOOTH:=Color("f6f0de")
const EARTH:=Color("5a4636")
const RUST:=Color("6e4434")
const RUST_DARK:=Color("3c2622")

func _ready() -> void:
	super()
	shadow=66.0
	crown=172.0

func _body() -> void:
	var intro: float=owner_intro()
	# 0: a heap of bones, 1: standing.
	var whole: float=1.0
	if intro>=0.0: whole=smoothstep(.05,.8,intro)
	elif strikes("fall_apart"): whole=1.0-smoothstep(0.0,.8,struck())
	elif strikes("gather"): whole=smoothstep(0.0,.12,b.clock)
	var tired: float=maxf(winded,1.0 if b.state=="staggered" else 0.0)
	var rattle: float=sin(b.age*40.0)*(1.6 if owner_taunting() or on("skulls") else 0.0)
	var raise: float=ease_to(&"raise",on("skulls") or on("ribs"))
	var press: float=ease_to(&"press",on("hands"))
	var up: float=flow(&"up",14.0*b.phase*(1.0-tired))
	xform(Vector2(rattle,0)+taunt_hop()*.2,0.0,Vector2(b.facing,1))
	var sway: float=sin(b.age*1.3)*3.0
	var hips:=Vector2(-14,-10)
	var chest: Vector2=Vector2(-6+sway*.5,-78-up+tired*22.0).lerp(Vector2(-4,-16),1.0-whole)
	_flames(chest,whole)
	# The far arm, then the spine and the ribs, then the near arm.
	var far_hand: Vector2=Vector2(-58+foot_step(PI,8.0,.5).x,-5).lerp(chest+Vector2(-46,-52),raise).lerp(Vector2(-40,-3),tired)
	var near_hand: Vector2=Vector2(56+foot_step(0.0,8.0,.5).x,-5).lerp(chest+Vector2(52,-50),raise).lerp(Vector2(38,-2),press).lerp(Vector2(26,-3),tired)
	if strikes("gather") and b.clock<.3:
		near_hand=Vector2(84,-96+b.clock*180.0)
		far_hand=Vector2(60,-120+b.clock*200.0)
	_arm(chest+Vector2(-26,-14),far_hand,BONE_SHADE,whole,0)
	_spine(hips,chest,whole)
	_ribs(chest,whole)
	_arm(chest+Vector2(25,-14),near_hand,BONE,whole,1)
	# The torn banner around its neck.
	var cloth: float=sin(b.age*2.4)*5.0
	if whole>.5:
		P([chest+Vector2(-22,-22),chest+Vector2(20,-23),chest+Vector2(24,-13),chest+Vector2(6,-8),chest+Vector2(-20,-11)],RAG)
		var rag: float=.55 if worn(&"banner",.46,chest+Vector2(-26,14),RAG) else 1.0
		P([chest+Vector2(-20,-16),chest+Vector2(-12,-12),chest+Vector2(-20+cloth*.6,6),chest+Vector2(-12,-12)+Vector2(-14+cloth,36)*rag,chest+Vector2(-12,-12)+Vector2(-19+cloth,24)*rag,chest+Vector2(-12,-12)+Vector2(-25+cloth,32)*rag],RAG)
		for k in 3: L(chest+Vector2(-18+k*14,-20),chest+Vector2(-13+k*14,-12),1.4,RAG.darkened(.35))
		# The sign of the army it once was.
		C(chest+Vector2(8,-16),3.4,Color("c8a24a"))
		C(chest+Vector2(8,-16),1.8,RAG)
		# A sword that was left between its ribs, and an arrow.
		L(chest+Vector2(4,16),chest+Vector2(-22,34),2.6,Color("9aa0aa"))
		L(chest+Vector2(4,16),chest+Vector2(13,10),3.4,RUST_DARK)
		L(chest+Vector2(1,21),chest+Vector2(6,12),2.0,Color("b08a3c"))
		if not worn(&"arrow",.24,chest+Vector2(-26,-34),Color("8a6a44")):
			L(chest+Vector2(-14,-12),chest+Vector2(-33,-37),1.8,Color("8a6a44"))
			for k in 2: P([chest+Vector2(-29-k*3,-32-k*4),chest+Vector2(-36-k*3,-33-k*4),chest+Vector2(-33-k*3,-37-k*4)],Color("d8d0c0"))
	_flush()
	# (The earth stays where it is when a launcher tears him out of it.)
	_xf=Transform2D(0.0,Vector2(b.facing,1),0.0,Vector2(rattle,over_ground()))
	_heap()
	_flush()
	xform(Vector2(rattle,0),0.0,Vector2(b.facing,1))
	var at: Vector2=b.skull
	if whole<1.0: at=at.lerp(Vector2(22,-20),1.0-whole)
	# Green fire holds the skull on its neck.
	for k in 5:
		var t: float=(k+1)/6.0
		var link: Vector2=(chest+Vector2(4,-24)).lerp(at+Vector2(-6,20),t)+Vector2(sin(b.age*8.0+k*1.7)*4.0,cos(b.age*6.0+k)*2.0)
		if whole>.6: DR(Rect2(link-Vector2(4,4),Vector2(8,8)),Color(GLOW,.75-.08*k))
	_flush()
	_skull(at,tired)

func _spine(hips: Vector2,chest: Vector2,whole: float) -> void:
	for k in 7:
		var t: float=k/6.0
		var at: Vector2=hips.lerp(chest+Vector2(-7,-16),t)+Vector2(-sin(t*PI)*10.0,0)
		if whole<.95: at=at.lerp(Vector2(-30+k*9,-7+(k%2)*-5),1.0-whole)
		P([at+Vector2(-6,-4),at+Vector2(6,-4),at+Vector2(4.6,0),at+Vector2(6,3.4),at+Vector2(-6,3.4),at+Vector2(-4.6,0)],BONE_SHADE)
		P([at+Vector2(-5,-3),at+Vector2(-13,-1),at+Vector2(-5,2)],BONE_SHADE.darkened(.18))
		L(at+Vector2(-3,-1),at+Vector2(4,-1.4),1.2,BONE)

func _ribs(chest: Vector2,whole: float) -> void:
	for k in 5:
		var y: float=-14+k*11
		var wide: float=[25.0,29.0,30.0,27.0,21.0][k]
		var fall: float=1.0-whole
		var root: Vector2=(chest+Vector2(-9,y)).lerp(Vector2(-44+k*17,-4),fall)
		for far in [true,false]:
			var c: Color=BONE_SHADE.darkened(.25) if far else BONE
			var side: float=.55 if far else 1.0
			var middle: Vector2=(chest+Vector2(wide*side+4,y+1)).lerp(root+Vector2(14,-9),fall)
			var tip: Vector2=(chest+Vector2(wide*side-4,y+11)).lerp(root+Vector2(26,-2),fall)
			if not far and (k==3 and worn(&"rib",.34,middle,BONE) or k==1 and worn(&"second_rib",.6,middle,BONE)):
				# Broken: a sharp stump is left.
				P([root+Vector2(0,-3.4),root.lerp(middle,.5)+Vector2(0,-3),root.lerp(middle,.36),root.lerp(middle,.6)+Vector2(0,3),root+Vector2(0,3.4)],c)
				continue
			L(root,middle,6.0 if far else 7.0,c)
			L(middle,tip,5.0,c)
			if not far:
				L(root.lerp(middle,.15)+Vector2(0,2.4),middle+Vector2(-2,2.4),1.2,BONE_SHADE)
				L(root.lerp(middle,.3)-Vector2(0,1.6),root.lerp(middle,.62)-Vector2(0,1.6),1.2,BONE.lightened(.5))
	if whole>.6: R(Rect2(chest+Vector2(15,-12),Vector2(7,42)),BONE)

func _arm(shoulder: Vector2,hand: Vector2,c: Color,whole: float,side: int) -> void:
	var elbow: Vector2=(shoulder+hand)*.5+Vector2(-13+side*26,-8)
	if whole<.95:
		var fall: float=1.0-whole
		shoulder=shoulder.lerp(Vector2(-36+side*46,-5),fall)
		elbow=elbow.lerp(Vector2(-10+side*36,-9),fall)
		hand=hand.lerp(Vector2(18+side*32,-4),fall)
	C(shoulder,8,c)
	L(shoulder,elbow,9,c)
	# The knobs at the end of each bone, and cracks along it.
	var upper: Vector2=(elbow-shoulder).normalized()
	for turn in [-1,1]: C(elbow-upper*4.0+upper.orthogonal()*4.0*turn,4.4,c)
	L(shoulder.lerp(elbow,.3)+upper.orthogonal()*2.0,shoulder.lerp(elbow,.62)-upper.orthogonal()*1.0,1.2,c.darkened(.32))
	C(elbow,6.4,c)
	L(elbow+Vector2(-2,0),hand+Vector2(-2,-3),5,c)
	L(elbow+Vector2(3,0),hand+Vector2(3,-3),4,c)
	C(hand,6.5,c)
	var way: Vector2=(hand-elbow).normalized()
	for k in 4:
		var spread: Vector2=way.rotated((k-1.5)*.42)
		var knuckle: Vector2=hand+spread*11.0
		var tip: Vector2=knuckle+way.rotated((k-1.5)*.2)*9.0
		if hand.y>-12.0:
			knuckle.y=minf(knuckle.y,-3.0)
			tip.y=minf(tip.y,-1.0)
			tip.x=knuckle.x+(k-1.2)*5.0
		L(hand,knuckle,4.5,c)
		C(knuckle,2.7,c)
		P([knuckle+(tip-knuckle).normalized().orthogonal()*1.9,tip,knuckle-(tip-knuckle).normalized().orthogonal()*1.9],c)

## The earth it stands in, with older bones in it.
func _heap() -> void:
	P([Vector2(-70,1),Vector2(-52,-10),Vector2(-26,-15),Vector2(6,-13),Vector2(34,-16),Vector2(56,-8),Vector2(72,1)],EARTH)
	for k in 5:
		L(Vector2(-50+k*24,-3),Vector2(-40+k*24,-7-(k%2)*3),3,BONE_SHADE)
		for end: Vector2 in [Vector2(-50+k*24,-3),Vector2(-40+k*24,-7-(k%2)*3)]: C(end,2.2,BONE_SHADE)
	# A skull, a helmet and a broken spear from the same battle.
	C(Vector2(44,-9),5.0,BONE_SHADE)
	for x in [42.0,46.0]: DR(Rect2(x,-10,2,2),HOLLOW)
	P([Vector2(-45,-8),Vector2(-42,-14),Vector2(-34,-16),Vector2(-28,-12),Vector2(-27,-8)],RUST)
	L(Vector2(16,-10),Vector2(33,-30),2.2,Color("7a5a3a"))
	P([Vector2(32,-27),Vector2(38,-36),Vector2(35,-26)],Color("9aa0aa"))
	for k in 4: DR(Rect2(-40+k*26,-11,5,3),EARTH.lightened(.2))

func _flames(chest: Vector2,whole: float) -> void:
	var strong: float=.5+.35*b.phase
	for k in 6:
		var rise: float=fposmod(b.age*.9+k*.17,1.0)
		DR(Rect2(chest+Vector2(-20+k*8+sin(b.age*3.0+k)*4,34-rise*62),Vector2(7,9)*(1.1-rise)),Color(GLOW,strong*(1.0-rise)*whole))
	_flush()

func _skull(at: Vector2,tired: float) -> void:
	var open: float=flow(&"jaw",1.0 if warns("bite") or on("skulls") else (.15 if b.stuck else (.55+.3*panting() if tired>.5 else (.35+.35*sin(b.age*18.0) if owner_taunting() else .25))),18.0)
	var tilt: float=flow(&"tilt",.5 if warns("bite") else (.32 if tired>.5 else (.2 if b.stuck else sin(b.age*1.4)*.05)))
	xform(Vector2(at.x*b.facing,at.y),tilt*b.facing,Vector2(b.facing,1))
	# The jaw hangs under it.
	P([Vector2(-10,12+open*4),Vector2(22,10+open*15),Vector2(25,18+open*17),Vector2(10,26+open*17),Vector2(-9,22+open*6)],BONE_SHADE)
	P([Vector2(-29,-4),Vector2(-27,-20),Vector2(-14,-32),Vector2(6,-35),Vector2(23,-27),Vector2(30,-11),Vector2(28,4),Vector2(22,14),Vector2(-8,15),Vector2(-20,9)],BONE)
	P([Vector2(-27,-6),Vector2(-24,-20),Vector2(-13,-29),Vector2(-14,-14),Vector2(-18,4)],BONE_SHADE.lightened(.2))
	# Brow, cheekbone, temple.
	P([Vector2(-9,-17),Vector2(4,-17),Vector2(3,-13),Vector2(-10,-12)],BONE.lightened(.25))
	P([Vector2(10,-17),Vector2(25,-15),Vector2(25,-11),Vector2(11,-13)],BONE.lightened(.25))
	L(Vector2(-12,6),Vector2(-2,8),2.2,BONE_SHADE)
	# What is left of its helmet: a rusted bowl and one horn. It falls in the second half of the fight.
	if not worn(&"helmet",.52,Vector2(2,-36),RUST):
		P([Vector2(-29,-16),Vector2(-27,-25),Vector2(-14,-36),Vector2(6,-39),Vector2(24,-31),Vector2(31,-17),Vector2(22,-22),Vector2(8,-25),Vector2(-8,-24),Vector2(-20,-19)],RUST)
		for k in 4: L(Vector2(-19+k*12,-21-sin(k/3.0*PI)*3.0),Vector2(-10+k*6,-35),1.4,RUST_DARK)
		L(Vector2(-28,-17),Vector2(30,-18),2.4,RUST_DARK)
		P([Vector2(14,-30),Vector2(21,-38),Vector2(34,-48),Vector2(29,-35),Vector2(22,-26)],Color("c8a24a").darkened(.2))
		P([Vector2(-4,-32),Vector2(-8,-40),Vector2(-4,-38),Vector2(-1,-42),Vector2(3,-33)],Color("c8a24a").darkened(.35))
	elif worn(&"skull",.82,Vector2(-12,-28),BONE):
		# A hole in the bowl of the skull: the green fire shines out.
		P([Vector2(-18,-25),Vector2(-10,-31),Vector2(-3,-27),Vector2(-6,-21),Vector2(-12,-18)],HOLLOW)
		P([Vector2(-14,-24),Vector2(-9,-28),Vector2(-6,-25),Vector2(-10,-21)],GLOW)
	_flush()
	for x in [-4.0,16.0]:
		DP(oval(Vector2(x,-6),Vector2(8.5,9.5) if x<0.0 else Vector2(7.5,9),0.0,10),HOLLOW)
		var lit: Color=GLOW if b.phase<1 else GLOW.lerp(Color.WHITE,.35)
		if b.state=="staggered" or b.health.dead:
			DL(Vector2(x-4,-10),Vector2(x+4,-2),2,lit)
			DL(Vector2(x+4,-10),Vector2(x-4,-2),2,lit)
		else:
			var big: float=4.6 if b.state in ["telegraph","attack"] else 3.4
			DP(oval(Vector2(x+1.5,-5),Vector2(big,big*(1.0-.55*tired)),0.0,8),lit)
			DR(Rect2(x+1,-6,2,2),Color.WHITE)
	DP([Vector2(7,3),Vector2(11,-3),Vector2(14,4)],HOLLOW)
	for k in 6:
		if k in [1,4] and worn(&"teeth",.42,Vector2(4,14),TOOTH): continue
		DP([Vector2(-5+k*5,10),Vector2(-1.2+k*5,10),Vector2(-1.6+k*5,15),Vector2(-3+k*5,16.6),Vector2(-4.6+k*5,15)],TOOTH)
	for k in 5:
		if k==2 and worn(&"more_teeth",.7,Vector2(8,18),TOOTH): continue
		DR(Rect2(-2+k*5,11+open*11+k*open*.9,3.4,5),TOOTH)
	DL(Vector2(-3,-33),Vector2(1,-24),1.5,BONE_SHADE.darkened(.4))
	DL(Vector2(1,-24),Vector2(-4,-19),1.5,BONE_SHADE.darkened(.4))
	DL(Vector2(1,-24),Vector2(7,-21),1.5,BONE_SHADE.darkened(.4))
	_flush()
	if tired>.4: breath_puffs(Vector2(36,12),1.8)
	_flush()

## Fallen apart: a heap of bones with two green lights; while it gathers they rattle and rise.
func _away() -> void:
	xform(Vector2.ZERO,0.0,Vector2(b.facing,1))
	var up: float=warned() if b.action=="gather" else 0.0
	_heap()
	for k in 9:
		var at:=Vector2(-46+k*11.5,-9-(k%3)*5-up*(14+24*absf(sin(k*2.1))))
		var turn: float=k*1.3+up*sin(b.age*14.0+k)*.8
		var along:=Vector2.from_angle(turn)*(9.0+k%3*3)
		L(at-along,at+along,5,BONE if k%2 else BONE_SHADE)
		C(at-along,3.6,BONE if k%2 else BONE_SHADE)
		C(at+along,3.6,BONE if k%2 else BONE_SHADE)
	_flush()
	for k in 7:
		var rise: float=fposmod(b.age*1.4+k*.15,1.0)
		DR(Rect2(Vector2(-34+k*11,-8-rise*(20+50*up)),Vector2(6,8)*(1.1-rise)),Color(GLOW,(.35+.6*up)*(1.0-rise)))
	if b.action=="gather":
		DR(Rect2(-74,-3,148,3),Color(b.signature(),.3+.6*up))
		for side in [-1,1]: DR(Rect2(side*74-1,-11,3,11),Color(b.signature(),.9))
	for x in [-6.0,10.0]: DR(Rect2(x+10,-19-up*10,5,5),GLOW)
