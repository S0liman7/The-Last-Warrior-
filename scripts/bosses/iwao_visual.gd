extends NightFigure
## Iwao in the ronin's pixel style: a white ape as wide as a door, with a dark face and dark palms, long
## arms that he walks on, ice in his beard and on his shoulders, and the red rope of the quarry shrine
## around his waist. His fists are what to watch: back before a blow, in the rock before a throw.
## Opening: he sits down in the snow, and his arms hang.
var FUR:=Color("eef2f6")
var FUR_SHADE:=Color("a9b8c8")
var FACE:=Color("6b4a54")
var ROPE:=Color("c4392e")
var ICE:=Color("9fd8f0")
var PALM:=Color("4e3640")
const DARK:=Color("1b1420")

func _ready() -> void:
	super()
	shadow=46.0
	crown=124.0
	ghost_speed=620.0

func _body() -> void:
	var intro: float=owner_intro()
	var beat: float=sin(b.age*17.0)
	var chest: float=ease_to(&"chest",intro>=0.0)
	var stamp: float=ease_to(&"stamp",owner_taunting())
	var dig: float=ease_to(&"dig",warns("boulder") and warned()<.5)
	var lift: float=ease_to(&"lift",warns("boulder") and warned()>=.5)
	var throw: float=ease_to(&"throw",strikes("boulder"))
	var crouch: float=ease_to(&"crouch",warns("leap") or warns("wall_leap"))
	var flight: float=ease_to(&"flight",strikes("leap") and b.in_air or b.climb in [1,3])
	var hang: float=ease_to(&"hang",b.climb==2,40.0)
	var roar: float=ease_to(&"roar",on("roar"))
	var pull: float=ease_to(&"pull",warns("fists"))
	var tired: float=winded if b.state!="staggered" else 1.0
	var lean: float=flow(&"lean",.42 if pull>.5 else (-.22 if roar>.5 or chest>.5 or lift>.5 else (.38 if throw>.5 else (.5 if flight>.5 else (.16 if tired>.5 else .24)))))
	var low: float=flow(&"low",16.0*crouch+14.0*tired+5.0*pull-5.0*roar-7.0*lift)
	var bob: float=stride_bob(4.0)+sin(b.age*1.9)*1.2
	var turn: float=-1.35*hang
	xform(Vector2(0,-hang*18.0)+taunt_hop()*.4,turn*b.facing,Vector2(b.facing,1))
	var hip:=Vector2(-13,-36+low+bob*.4)
	var chest_at: Vector2=hip+Vector2(sin(lean)*36.0,-cos(lean)*34.0)+Vector2(4,bob*.5)
	var head: Vector2=chest_at+Vector2(17,-15-roar*7.0+tired*13.0+pull*3.0)
	# Which fist strikes now: 0 near, 1 far, 2 both.
	var blow: int=mini(2,int(b.clock/b.fist_gap)) if strikes("fists") else -1
	var since: float=b.clock-blow*b.fist_gap if blow>=0 else 0.0
	var hit: float=clampf(since/.08,0,1) if since<.2 else clampf(1.0-(since-.2)*8.0,0,1)
	var near: Vector2=Vector2(34,-5)+foot_step(PI,7.0,.6)
	var far: Vector2=Vector2(20,-5)+foot_step(0.0,7.0,.6)
	var over: Vector2=chest_at+Vector2(8,-50)
	near=near.lerp(Vector2(30,2),dig).lerp(over+Vector2(12,0),lift).lerp(Vector2(58,-40),throw).lerp(Vector2(6,-76+low),flight).lerp(chest_at+Vector2(40,-34),roar).lerp(chest_at+Vector2(8,10+beat*8.0),chest).lerp(Vector2(26,-3),tired)
	far=far.lerp(Vector2(20,2),dig).lerp(over+Vector2(-14,0),lift).lerp(Vector2(46,-34),throw).lerp(Vector2(-8,-78+low),flight).lerp(chest_at+Vector2(-34,-36),roar).lerp(chest_at+Vector2(4,10-beat*8.0),chest).lerp(Vector2(-26,-3),tired)
	near=near.lerp(Vector2(-22,-54+low),pull).lerp(Vector2(22,-5+minf(0.0,beat)*30.0),stamp)
	if blow==0: near=Vector2(-14,-52).lerp(Vector2(78,-42),hit)
	elif blow==1: far=Vector2(-14,-52).lerp(Vector2(76,-40),hit)
	elif blow==2:
		near=Vector2(12,-124).lerp(Vector2(66,-10),hit)
		far=Vector2(0,-122).lerp(Vector2(54,-10),hit)
	# The far arm and leg first.
	_arm(chest_at+Vector2(-6,2),far,FUR_SHADE,.9)
	_leg(hip+Vector2(-5,4),Vector2(-24,-2)+foot_step(PI,6.0,.6),FUR_SHADE,flight)
	# Long tufts stand off his back; then the body: back, chest, belly with its longer fur.
	for k in 7:
		var t: float=k/6.0
		var root: Vector2=(hip+Vector2(-18,6)).lerp(chest_at+Vector2(-16,-18),t)+Vector2(-sin(t*PI)*5.0,0)
		P([root+Vector2(4,-5),root+Vector2(-9-k%2*3,1+sin(b.age*2.0+k)*.8),root+Vector2(4,6)],FUR_SHADE.lightened(.2) if k%2 else FUR)
	P([hip+Vector2(-19,8),hip+Vector2(-20,-10),chest_at+Vector2(-25,-3),chest_at+Vector2(-17,-19),chest_at+Vector2(4,-21),chest_at+Vector2(21,-9),chest_at+Vector2(20,10),hip+Vector2(19,-4),hip+Vector2(16,11)],FUR)
	P([chest_at+Vector2(4,-10),chest_at+Vector2(18,-5),chest_at+Vector2(17,11),hip+Vector2(14,-6),hip+Vector2(2,-9)],FUR_SHADE.lightened(.35))
	# Chest muscles under the fur, locks over the belly.
	L(chest_at+Vector2(3,-7),chest_at+Vector2(17,1),1.6,FUR_SHADE)
	L(chest_at+Vector2(4,3),chest_at+Vector2(14,6),1.6,FUR_SHADE)
	for k in 6: strand(hip+Vector2(-15+k*6,-13),Vector2(-2+k*.6,11),5.0,FUR if k%2 else FUR_SHADE.lightened(.3))
	# The rope with its paper strips.
	var torn: bool=worn(&"rope",.8,hip+Vector2(8,0),ROPE)
	if torn:
		# It is torn: an end hangs down.
		P([hip+Vector2(-20,-3),hip+Vector2(2,-5),hip+Vector2(5,1),hip+Vector2(-20,5)],ROPE)
		strand(hip+Vector2(2,-1),Vector2(3,24+sin(b.age*4.0)*2.0),6.0,ROPE.darkened(.12),2.0)
	else: P([hip+Vector2(-20,-3),hip+Vector2(19,-6),hip+Vector2(19,2),hip+Vector2(-20,5)],ROPE)
	for k in 3 if torn else 5: L(hip+Vector2(-17+k*8,4),hip+Vector2(-12+k*8,-5),1.8,ROPE.darkened(.35))
	for k in 1 if torn else 3:
		var strip: Vector2=hip+Vector2(-9+k*9,3+sin(b.age*3.0+k)*1.0)
		DP([strip,strip+Vector2(5,0),strip+Vector2(3,6),strip+Vector2(7,6),strip+Vector2(4,14),strip+Vector2(1,8),strip+Vector2(-2,8)],Color("fffdf4"))
	_leg(hip+Vector2(8,5),Vector2(7,-2)+foot_step(0.0,6.0,.6),FUR,flight)
	_head(head,roar,tired)
	# Ice on his shoulders.
	for k in 3:
		var foot: Vector2=chest_at+Vector2(-20+k*9,-15-k)
		if k==1 and worn(&"ice",.32,foot+Vector2(3,-12),ICE) or k==0 and worn(&"more_ice",.58,foot+Vector2(3,-10),ICE):
			P([foot,foot+Vector2(2,-6),foot+Vector2(4,-3),foot+Vector2(6,-5),foot+Vector2(8,-1)],ICE)
			continue
		P([foot,foot+Vector2(3,-12-(k%2)*6),foot+Vector2(8,-1)],ICE)
		P([foot+Vector2(1,-1),foot+Vector2(3,-11-(k%2)*6),foot+Vector2(3.6,-1)],ICE.lightened(.55))
		P([foot+Vector2(5,-1),foot+Vector2(8,-7-(k%2)*3),foot+Vector2(10,0)],ICE.darkened(.12))
	_arm(chest_at+Vector2(8,1),near,FUR,1.0)
	if lift>.4 and not throw>.4:
		# The boulder over his head: the same that flies next.
		held("boulder",0,(near+far)*.5+Vector2(0,-20))
	_flush()
	if dig>.3:
		for k in 5: DR(Rect2(Vector2(12+k*7,-4-fposmod(b.age*60.0+k*9.0,22.0)),Vector2(4,4)),Color("8b9bad"))
	breath_puffs(head+Vector2(20,6),1.6)
	_flush()

func _arm(shoulder: Vector2,hand: Vector2,c: Color,size: float) -> void:
	var away: Vector2=hand-shoulder
	var elbow: Vector2=shoulder+away*.5+(Vector2(-10,2) if absf(away.y)>absf(away.x) else Vector2(0,9))
	L(shoulder,elbow,19*size,c)
	C(elbow,9*size,c)
	L(elbow,hand,16*size,c)
	# Tufts at the elbow, a rope around the wrist, four knuckles.
	var along: Vector2=(hand-elbow).normalized()
	var over: Vector2=along.orthogonal()
	for k in 3: P([elbow+along*(k*9-6)+over*6*size,elbow+along*(k*9+3)+over*(14-k*2)*size,elbow+along*(k*9+5)+over*5*size],c.darkened(.06*k))
	C(hand,10.5*size,PALM)
	var wrist: Vector2=hand-along*12.0*size
	L(wrist-over*8.5*size,wrist+over*8.5*size,4.4,ROPE.darkened(.1))
	L(wrist-over*6.0*size-along*1.6,wrist-over*2.0*size+along*1.6,1.2,ROPE.darkened(.45))
	L(wrist+over*2.0*size-along*1.6,wrist+over*6.0*size+along*1.6,1.2,ROPE.darkened(.45))
	for k in 4: L(hand+along*4.0+over*(-7.5+k*5)*size,hand+along*9.5+over*(-6.5+k*4.3)*size,1.5,PALM.darkened(.3))

func _leg(hip: Vector2,foot: Vector2,c: Color,flight: float) -> void:
	foot=foot.lerp(hip+Vector2(-12,24),flight)
	var knee: Vector2=(hip+foot)*.5+Vector2(9,-1)
	L(hip,knee,16,c)
	L(knee,foot,12,c)
	P([foot+Vector2(-7,2),foot+Vector2(-6,-4),foot+Vector2(6,-5),foot+Vector2(13,-1),foot+Vector2(12,2)],PALM)
	for k in 3: L(foot+Vector2(4+k*3.2,-3),foot+Vector2(6+k*3.2,2),1.2,PALM.darkened(.3))
	for k in 3: P([foot+Vector2(-7+k*5,-9),foot+Vector2(-5+k*5,-2),foot+Vector2(-1+k*5,-9)],c)

func _head(at: Vector2,roar: float,tired: float) -> void:
	# A crown of fur, an ear, the dark face with its folds.
	for k in 6: P([at+Vector2(-16+k*3,6-k*5),at+Vector2(-26+k*4.6,4-k*6.4+sin(b.age*2.4+k)),at+Vector2(-12+k*3,-2-k*3.4)],FUR if k%2 else FUR_SHADE.lightened(.25))
	P(oval(at+Vector2(-3,-2),Vector2(18,17),0.0,14),FUR)
	P([at+Vector2(-13,-13),at+Vector2(-4,-22),at+Vector2(0,-18),at+Vector2(4,-23),at+Vector2(6,-18),at+Vector2(12,-11)],FUR)
	C(at+Vector2(-11,-1),4.0,FACE)
	C(at+Vector2(-11,-1),2.0,FACE.darkened(.35))
	P([at+Vector2(-2,-9),at+Vector2(12,-9),at+Vector2(17,-1),at+Vector2(15,8),at+Vector2(3,10),at+Vector2(-4,2)],FACE)
	P([at+Vector2(7,0),at+Vector2(16,-1),at+Vector2(15.4,7.6),at+Vector2(5,9)],FACE.lightened(.14))
	for k in 2: L(at+Vector2(0,1+k*3),at+Vector2(6,2.4+k*2.6),1.1,FACE.darkened(.35))
	# A scar that he did not have before.
	if wear>.5: L(at+Vector2(4,-12),at+Vector2(9,3),1.4,ROPE.lightened(.2))
	var angry: bool=b.state in ["telegraph","attack"]
	if b.state=="staggered" or b.health.dead:
		for x in [10.0,2.0]:
			DL(at+Vector2(x-2,-5),at+Vector2(x+3,0),1.5,Color.WHITE)
			DL(at+Vector2(x+3,-5),at+Vector2(x-2,0),1.5,Color.WHITE)
	else:
		for x in [9.0,2.0]: DR(Rect2(at+Vector2(x,-5),Vector2(4,3 if tired<.5 else 2)),ICE if angry or b.phase>=1 else Color("fff6e0"))
		DL(at+Vector2(-1,-8),at+Vector2(15,-7),3,DARK)
	DR(Rect2(at+Vector2(13,-1),Vector2(4,3)),DARK)
	var open: float=maxf(roar,tired*(.4+.3*panting()))
	DP([at+Vector2(4,4),at+Vector2(17,3),at+Vector2(16,5+12*open),at+Vector2(6,6+11*open)],Color("5a1a24"))
	if open>.2:
		for x in [6.0,13.0]:
			DR(Rect2(at+Vector2(x,4),Vector2(2,5)),Color.WHITE)
			DR(Rect2(at+Vector2(x,2+10*open),Vector2(2,4)),Color.WHITE)
	# A beard of icicles.
	for k in 4:
		if k==2 and worn(&"beard",.45,at+Vector2(8,16),ICE): continue
		DP([at+Vector2(-4+k*5,9+9*open),at+Vector2(1+k*5,9+9*open),at+Vector2(-2+k*5,20+(k%2)*5+8*open)],ICE if k%2==0 else FUR)
