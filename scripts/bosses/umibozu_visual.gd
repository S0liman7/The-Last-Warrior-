extends NightFigure
## Umibōzu in the ronin's pixel style: a black dome of water with sloping shoulders, two round pale
## eyes, a string of wooden prayer beads, and arms that are as long as he needs them. He has no feet:
## he grows out of the water, and melts back into it. Opening: his head sinks on his chest, and the
## eyes are half shut.
var DEEP:=Color("121b2b")
var DEEP_LIGHT:=Color("243650")
var EYE:=Color("fff2b0")
var FOAM:=Color("cfe6f4")
var BEAD:=Color("8a5a3a")
var MOUTH:=Color("3a1420")
const RIM:=Color("6d93bd")

## How far he leans: his head goes with it, his base stays in the water.
var lean: float=0.0

func _ready() -> void:
	super()
	shadow=64.0
	crown=172.0
	light_amount=.12

func _body() -> void:
	var intro: float=owner_intro()
	var stands: float=1.0
	if intro>=0.0: stands=smoothstep(0.0,.75,intro)
	elif strikes("sink"): stands=1.0-struck()
	elif strikes("clap"): stands=minf(1.0,b.clock*3.2)
	var stare: float=ease_to(&"stare",owner_taunting())
	var bow: float=ease_to(&"bow",winded>.5 or b.state=="staggered")
	var raised: float=ease_to(&"raised",on("pull") or on("wave"))
	lean=flow(&"lean",.17 if on("slam") or on("sweep") else (.08+.06*stare if owner_taunting() else (.10 if bow>.5 else 0.0)))
	var swell: float=sin(b.age*1.6)*2.0
	xform(taunt_hop()*.2,0.0,Vector2(b.facing*(1.0+.45*(1.0-stands)),maxf(.04,stands)))
	var drop: float=bow*18.0
	# The far arm behind the body.
	var far_hand: Vector2=Vector2(-72,-6).lerp(Vector2(-58,-128),raised).lerp(Vector2(-60,-2),bow)
	_arm(_up(Vector2(-40,-84+drop*.6)),far_hand,DEEP.darkened(.22),false)
	P([Vector2(-66,0),Vector2(-61,-34),Vector2(-52,-68+drop*.4),Vector2(-37,-91+drop*.7),Vector2(-31,-104+drop),Vector2(-30,-126+drop+swell),Vector2(-20,-145+drop+swell),Vector2(0,-153+drop+swell),Vector2(21,-146+drop+swell),Vector2(32,-128+drop+swell),Vector2(34,-104+drop),Vector2(42,-89+drop*.7),Vector2(56,-66+drop*.4),Vector2(64,-32),Vector2(68,0)].map(_up),DEEP)
	P([Vector2(-55,-6),Vector2(-51,-40),Vector2(-41,-74+drop*.5),Vector2(-28,-92+drop*.7),Vector2(-34,-60+drop*.4),Vector2(-41,-26)].map(_up),DEEP_LIGHT)
	P([Vector2(-24,-118+drop+swell),Vector2(-16,-139+drop+swell),Vector2(-1,-147+drop+swell),Vector2(-10,-134+drop+swell),Vector2(-17,-116+drop+swell)].map(_up),DEEP_LIGHT)
	# Fish swim inside him, pale as paper.
	for k in 3:
		var round: float=fposmod(b.age*(.10+k*.03)+k*.37,1.0)
		var way: float=1.0 if k%2==0 else -1.0
		var fish: Vector2=_up(Vector2(way*lerpf(-32,32,round),-30-k*17+sin(b.age*1.7+k*2.0)*4.0+drop*.5))
		var seen: float=sin(round*PI)*.5
		DP([fish+Vector2(way*6,0),fish+Vector2(0,-2.4),fish+Vector2(-way*5,0),fish+Vector2(0,2.4)],Color(RIM,seen))
		DP([fish+Vector2(-way*4,0),fish+Vector2(-way*8,-3),fish+Vector2(-way*8,3)],Color(RIM,seen))
	# Folds of water on his chest; old wood, barnacles and weed hang on him.
	for k in 3: L(_up(Vector2(-30+k*20,-58+k*5+drop*.5)),_up(Vector2(-34+k*25,-14)),2.0,DEEP_LIGHT if k!=1 else DEEP.darkened(.3))
	for spot: Array in [[Vector2(-43,-70),3.4],[Vector2(-37,-77),2.6],[Vector2(46,-70),3.6],[Vector2(51,-62),2.6],[Vector2(-20,-134),2.6],[Vector2(-25,-127),2.0]]:
		var shell: Vector2=_up(spot[0]+Vector2(0,drop*.6))
		C(shell,spot[1],Color("8fa0a6"))
		DR(Rect2(shell-Vector2(1,1),Vector2(2,2)),DEEP.darkened(.3))
	for k in 5:
		var from: Vector2=_up(Vector2([-52,-46,-33,38,48][k],[-64,-76,-88,-90,-76][k]+drop*.6))
		curl(from,Vector2(-3+k*.6+sin(b.age*1.3+k)*2.0,24+(k*7)%13),4.6,Color("2f5a4a") if k%2 else Color("3f7358"),2.4*sin(b.age*1.6+k))
	# A broken oar that someone left in his shoulder.
	if not worn(&"oar",.62,_up(Vector2(-38,-108)),BEAD):
		L(_up(Vector2(-33,-84+drop*.6)),_up(Vector2(-51,-121+drop*.6)),4.0,BEAD.darkened(.15))
		P([_up(Vector2(-47,-116+drop*.6)),_up(Vector2(-55,-119+drop*.6)),_up(Vector2(-61,-138+drop*.6)),_up(Vector2(-56,-135+drop*.6)),_up(Vector2(-53,-141+drop*.6))],BEAD)
	# The moon stands behind him: a pale edge along his head and his shoulders.
	var edge: Array=[Vector2(-50,-68+drop*.4),Vector2(-36,-90+drop*.7),Vector2(-30,-104+drop),Vector2(-29,-126+drop+swell),Vector2(-19,-144+drop+swell),Vector2(0,-152+drop+swell),Vector2(20,-145+drop+swell),Vector2(31,-128+drop+swell),Vector2(33,-104+drop),Vector2(41,-89+drop*.7),Vector2(55,-66+drop*.4),Vector2(63,-32)].map(_up)
	for k in edge.size()-1: DL(edge[k],edge[k+1],2.5,RIM)
	# Water runs down his sides.
	for k in 6:
		var x: float=-46+k*18.5
		var y: float=fposmod(b.age*46.0+k*31.0,86.0)
		DR(Rect2(_up(Vector2(x,-88+drop*.5+y)),Vector2(2,9)),Color(DEEP_LIGHT.lightened(.25),.8))
	# The beads around his neck.
	for k in 11:
		var angle: float=PI*(.04+k*.092)
		# The string breaks: three beads are lost early, three more before the end.
		if k in [2,3,4] and worn(&"beads",.36,_up(Vector2(-14,-70)),BEAD) or k in [7,8,9] and worn(&"more_beads",.7,_up(Vector2(26,-74)),BEAD): continue
		C(_up(Vector2(2+cos(angle)*39.0,-88+drop*.8+sin(angle)*21.0)),5.0 if k!=5 else 7.0,BEAD if k%2==0 else BEAD.darkened(.2))
	_face(_up(Vector2(10,-122+drop+swell)),stare,bow)
	var near_hand: Vector2=b.hand
	if not (on("slam") or on("sweep") or b.fallen): near_hand=Vector2(70,-6).lerp(Vector2(58,-134),raised).lerp(Vector2(64,-2),bow)
	_arm(_up(Vector2(44,-82+drop*.6)),near_hand,DEEP,true)
	# The sea he stands in.
	for k in 13:
		var x: float=-84+k*14
		DR(Rect2(Vector2(x+sin(b.age*2.0+k)*3.0,-5-3*sin(b.age*3.1+k*1.7)),Vector2(11,5)),Color(FOAM,.75 if k%3 else .95))
	_flush()

func _up(at: Vector2) -> Vector2: return Vector2(at.x-at.y*lean,at.y)

func _face(at: Vector2,stare: float,bow: float) -> void:
	var angry: bool=b.state in ["telegraph","attack"]
	var c: Color=Color("ff9a7a") if b.phase>=1 and not b.health.dead else EYE
	var r: float=7.0+stare*4.0+(1.5 if angry else 0.0)
	for x in [-11.0,13.0]:
		var eye: Vector2=at+Vector2(x,0)
		if b.state=="staggered" or b.health.dead:
			DL(eye+Vector2(-5,-5),eye+Vector2(5,5),3,c)
			DL(eye+Vector2(5,-5),eye+Vector2(-5,5),3,c)
			continue
		# One eye swells shut in the last part of the fight.
		var shut: float=.55 if x<0.0 and worn(&"eye",.8) else 0.0
		DP(oval(eye,Vector2(r+2.0,(r+2.0)*(1.0-maxf(.62*bow,shut))),0.0,14),Color(c,.25))
		DP(oval(eye,Vector2(r,r*(1.0-maxf(.62*bow,shut))),0.0,14),c)
		DP(oval(eye+Vector2(2.5,1),Vector2(3.0,3.4*(1.0-.5*bow)),0.0,8),DEEP.darkened(.4))
		DR(Rect2(eye+Vector2(-3,-4),Vector2(3,2)),Color.WHITE)
	# A mouth that nobody expects: only when he strikes, or gasps for air.
	var open: float=maxf(ease_to(&"mouth",strikes("wave") or strikes("slam") or strikes("pull")),bow*(.6+.4*panting()))
	if open>.1:
		DP(oval(at+Vector2(3,20),Vector2(13,8.0*open),0.0,12),MOUTH)
		for k in 4: DR(Rect2(at+Vector2(-6+k*5,20-7.0*open),Vector2(3,3.0*open)),FOAM)

## An arm of water: thick at the shoulder, with a wrist, a palm and four long fingers.
func _arm(shoulder: Vector2,hand: Vector2,c: Color,near: bool) -> void:
	var away: Vector2=hand-shoulder
	var elbow: Vector2=shoulder+away*.48+Vector2(0,-clampf(away.length()*.22,10.0,70.0)*(1.0 if hand.y>-60.0 else -.25))
	L(shoulder,elbow,25,c)
	C(elbow,11,c)
	L(elbow,hand,19,c)
	var way: Vector2=(hand-elbow).normalized()
	var flat: float=1.0 if near and b.fallen else 0.0
	P(oval(hand,Vector2(17+flat*8,13-flat*4),0.0 if flat>0.0 else way.angle(),12),c)
	for k in 4:
		var spread: Vector2=Vector2(-22+k*15,3) if flat>0.0 else way.rotated((k-1.5)*.34)*24.0
		L(hand+spread*.4,hand+spread*(1.25 if flat>0.0 else 1.0),7,c)
	var shine: Color=RIM if near else DEEP_LIGHT
	DL(shoulder+Vector2(-1,-11),elbow+Vector2(-1,-11),2.5,shine)
	DL(elbow+Vector2(-1,-10),hand+Vector2(-3,-9),2.5,shine)
	if near and (warns("slam") or b.fallen):
		for k in 4: DR(Rect2(hand+Vector2(-20+k*13,12+fposmod(b.age*90.0+k*17.0,40.0)*(1.0-flat)),Vector2(3,7)),Color(FOAM,.7))

## Under the water: a dark patch with two eyes that wander, and rings around it.
func _away() -> void:
	xform(Vector2.ZERO)
	var y: float=b.floor_y-b.position.y
	P(oval(Vector2(0,y-3),Vector2(58,6),0.0,16),DEEP)
	for k in 3:
		var wide: float=fposmod(b.age*50.0+k*32.0,96.0)
		DL(Vector2(-wide,y-1),Vector2(-wide+16,y-1),2,Color(FOAM,1.0-wide/96.0))
		DL(Vector2(wide-16,y-1),Vector2(wide,y-1),2,Color(FOAM,1.0-wide/96.0))
	for x in [-9.0,9.0]: DR(Rect2(Vector2(x-3+b.facing*4,y-8),Vector2(7,4)),EYE)
