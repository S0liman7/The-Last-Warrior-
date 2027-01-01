extends NightFigure
## Mochizuki in the ronin's pixel style: a hare on two long feet, in an indigo vest and wide trousers,
## with ears that answer every movement and a rice mallet as tall as himself. The mallet tells what he
## does: on his shoulder while he waits, over his ears before a blow, level before the whirl, pointing
## at the moon before its light falls. Opening: he leans on it, and his ears hang down.
var FUR:=Color("f6f3ee")
var FUR_SHADE:=Color("bdb8cc")
var VEST:=Color("3a4a86")
var TROUSERS:=Color("e8e2d2")
var WOOD:=Color("a8703c")
var EAR:=Color("e8a0ac")
const DARK:=Color("20182a")
const BAND:=Color("c4283a")
const GOLD:=Color("e8c860")

func _ready() -> void:
	super()
	shadow=22.0
	crown=116.0
	ghost_speed=520.0

func _body() -> void:
	var intro: float=owner_intro()
	var pound: float=absf(sin(b.age*6.5)) if intro>=0.0 else 0.0
	var spin: float=b.clock*21.0 if strikes("whirl") else 0.0
	var turning: bool=strikes("whirl")
	var crouch: float=ease_to(&"crouch",warns("moon_leap") or warns("whirl"))
	var up: float=ease_to(&"up",strikes("moon_leap"))
	var fall: float=ease_to(&"fall",strikes("moon_fall") and not b.landed,40.0)
	var tired: float=maxf(winded,1.0 if b.state=="staggered" else 0.0)
	var lean: float=flow(&"lean",-.16 if warns("mallet") else (.24 if strikes("mallet") else (.22 if tired>.5 else clampf(b.velocity.x*b.facing/1100.0,-.14,.2))))
	var low: float=flow(&"low",12.0*crouch+9.0*tired)
	var face: float=b.facing*(1.0 if not turning else (1.0 if cos(spin)>=0.0 else -1.0))
	ghosting=turning or strikes("moon_fall") and not b.landed
	xform(Vector2(0,stride_bob(4.0))+taunt_hop(),lean*face,Vector2(face,1))
	# Long feet, wide trousers.
	var tuck: float=maxf(up,fall)
	var far_foot: Vector2=level(Vector2(-7,-1)+foot_step(PI,8.0),lean).lerp(Vector2(-14,2),up).lerp(Vector2(-8,-12),fall)
	var near_foot: Vector2=level(Vector2(7,-1)+foot_step(0.0,8.0),lean).lerp(Vector2(-4,4),up).lerp(Vector2(10,-12),fall)
	var hip:=Vector2(-1,-26+low-tuck*4.0)
	for pair in [[far_foot,TROUSERS.darkened(.18),-3.0],[near_foot,TROUSERS,4.0]]:
		var foot: Vector2=pair[0]
		P([hip+Vector2(pair[2]-6,-4),hip+Vector2(pair[2]+6,-4),foot+Vector2(8,-12),foot+Vector2(5,-7),foot+Vector2(-5,-7),foot+Vector2(-8,-12)],pair[1])
		# Folds, a row of small waves, and cords at the ankle.
		for k in 3: L(hip+Vector2(pair[2]-3+k*3,-2),foot+Vector2(-5+k*5,-12),1.1,pair[1].darkened(.2))
		for k in 3: L(foot+Vector2(-6+k*4,-14),foot+Vector2(-4+k*4,-12.6),1.1,VEST.lightened(.25))
		L(foot+Vector2(-5,-8),foot+Vector2(5,-8),2.0,VEST)
		P([foot+Vector2(-6,-6),foot+Vector2(4,-6),foot+Vector2(15,-2),foot+Vector2(14,1),foot+Vector2(-6,1)],FUR if pair[1]==TROUSERS else FUR_SHADE)
		for k in 2: L(foot+Vector2(9+k*2.6,-2.6+k*.8),foot+Vector2(10.6+k*2.6,.6),1.0,FUR_SHADE.darkened(.25))
	# A tail like a snowball.
	for k in 5: P([hip+Vector2(-11,-5+k*1.6),hip+Vector2(-20+absf(k-2),-7+k*3),hip+Vector2(-11,-1+k*1.2)],FUR if k%2 else FUR_SHADE.lightened(.3))
	C(hip+Vector2(-12,-2),5.5,FUR)
	var chest: Vector2=hip+Vector2(1,-22)
	var hands: Array=_mallet_pose(chest,spin,pound,crouch,up,fall,tired)
	var near: Vector2=hands[0]
	var far: Vector2=hands[1]
	var tip: Vector2=hands[2]
	L(chest+Vector2(-7,2),far,6,FUR_SHADE)
	P([hip+Vector2(-10,3),hip+Vector2(10,3),chest+Vector2(11,-3),chest+Vector2(6,-9),chest+Vector2(-7,-9),chest+Vector2(-11,-2)],VEST)
	P([chest+Vector2(0,-8),chest+Vector2(8,-7),hip+Vector2(7,1),hip+Vector2(1,1)],FUR)
	for k in 3: P([chest+Vector2(1+k*2,-7+k*4),chest+Vector2(5+k,0+k*4),chest+Vector2(6+k*.6,-6+k*4)],FUR_SHADE.lightened(.35))
	# The vest: a moon on its back, a white hem, a cord; later one side of it hangs in rags.
	P([hip+Vector2(-10,3),hip+Vector2(-4,3),chest+Vector2(-5,-8),chest+Vector2(-11,-2)],VEST.darkened(.22))
	C(chest+Vector2(-5,2),3.4,GOLD)
	C(chest+Vector2(-3.6,1),2.8,VEST)
	if worn(&"vest",.66,hip+Vector2(-6,-6),VEST): for k in 2: strand(hip+Vector2(-8+k*5,1),Vector2(-3+k,13+k*3+sin(b.age*3.0+k)),5.0,VEST.darkened(k*.15))
	R(Rect2(hip+Vector2(-10,-2),Vector2(20,5)),Color("c8b46a"))
	for k in 5: L(hip+Vector2(-9+k*4,-2),hip+Vector2(-7+k*4,2.6),1.1,Color("94824a"))
	# A pouch with rice cakes at his belt.
	P([hip+Vector2(-9,2),hip+Vector2(-3,2),hip+Vector2(-2,8),hip+Vector2(-6,11),hip+Vector2(-11,8)],BAND.darkened(.15))
	L(hip+Vector2(-9,3.4),hip+Vector2(-3,3.4),1.2,GOLD)
	L(chest+Vector2(-1,-8),hip+Vector2(1,-3),2,VEST.lightened(.3))
	_head(chest+Vector2(4,-19+tired*4.0),tired,lean)
	_hammer(far.lerp(near,.5),tip)
	L(chest+Vector2(7,1),near,6.5,FUR)
	C(near,3.8,FUR)
	C(far,3.5,FUR_SHADE)
	_flush()
	if turning:
		# The ring that the mallet draws.
		for k in 10:
			var t: float=spin-k*.24
			DR(Rect2(Vector2(cos(t)*70,-34+sin(t)*8)-Vector2(4,3),Vector2(8,6)),Color(1,.98,.88,.5-.045*k))
	if on("moonbeam"):
		for k in 6:
			var t: float=fposmod(b.age*.9+k*.17,1.0)
			DR(Rect2(tip+Vector2(sin(k*2.4)*20.0,-40.0+t*44.0),Vector2(3,3)),Color("fff3c4",t))
	breath_puffs(chest+Vector2(22,-14),1.0)
	_flush()

## Where his hands hold the mallet, and where its head is: near hand, far hand, head.
func _mallet_pose(chest: Vector2,spin: float,pound: float,crouch: float,up: float,fall: float,tired: float) -> Array:
	var angle: float=-2.15
	var pace: float=0.0
	var grip: Vector2=chest+Vector2(14,8)
	if strikes("whirl"):
		angle=0.0 if cos(spin)>=0.0 else .06
		grip=chest+Vector2(8,12)
		pace=60.0
	elif warns("whirl"): angle=-2.9
	elif warns("mallet"):
		angle=-1.95
		grip=chest+Vector2(4,-12)
	elif strikes("mallet"):
		var since: float=b.clock-(b.back_swing if b.phase>=1 and b.clock>=b.back_swing else 0.0)
		angle=lerpf(-1.9,.42,clampf(since/.07,0,1)) if since<.22 else .30
		grip=chest+Vector2(18,8)
		pace=70.0
	elif warns("moonbeam") or strikes("moonbeam"):
		angle=-1.25
		grip=chest+Vector2(13,-10)
	elif up>.5: angle=1.9
	elif fall>.4 or strikes("moon_fall"):
		angle=1.35 if fall>.4 else .55
		grip=chest+Vector2(12,10)
		pace=70.0
	elif on("mochi"): angle=-2.5
	elif tired>.5:
		angle=1.42
		grip=chest+Vector2(19,-2)
	elif pound>0.0:
		angle=lerpf(-1.3,.5,1.0-pound)
		grip=chest+Vector2(16,6)
	elif crouch>.5: angle=-2.7
	angle=flow(&"mallet",angle,pace)
	var along:=Vector2.from_angle(angle)
	var near: Vector2=grip
	var far: Vector2=grip-along*13.0
	var tip: Vector2=grip+along*(47.0 if tired<.5 else 34.0)
	if on("mochi"): near=chest+(Vector2(24,-14) if strikes("mochi") else Vector2(-4,-26))
	return [near,far,tip]

func _hammer(grip: Vector2,tip: Vector2) -> void:
	var along: Vector2=(tip-grip).normalized()
	var across: Vector2=along.orthogonal()
	L(grip-along*20.0,tip,4.5,WOOD.darkened(.2))
	for k in 4: L(grip-along*(16-k*3.2)-across*2.2,grip-along*(14-k*3.2)+across*2.2,1.4,BAND)
	# The head of the mallet: grain, two golden hoops, rings at its ends. A corner of it splits off.
	if worn(&"mallet",.5,tip+across*14.0,WOOD.lightened(.3)): P([tip+across*9.0-along*8.0,tip+across*13.0-along*2.0,tip+across*11.0+along*2.0,tip+across*17.0+along*8.0,tip-across*17.0+along*8.0,tip-across*17.0-along*8.0],WOOD)
	else: P([tip+across*17.0-along*8.0,tip+across*17.0+along*8.0,tip-across*17.0+along*8.0,tip-across*17.0-along*8.0],WOOD)
	for side in [-1,1]: L(tip+across*11.0*side-along*8.0,tip+across*11.0*side+along*8.0,3,GOLD)
	for k in 3: L(tip+across*8.0+along*(-5+k*4),tip-across*8.0+along*(-5.6+k*4),1.2,WOOD.lightened(.22) if k%2 else WOOD.darkened(.28))
	C(tip-across*15.0,2.4,WOOD.darkened(.25))

func _head(at: Vector2,tired: float,lean: float) -> void:
	# Ears: up while he listens, back while he runs, down when he is tired, turning when he mocks.
	var wag: float=sin(b.age*13.0)*.5 if owner_taunting() else sin(b.age*2.1)*.06
	var back: float=clampf(absf(b.velocity.x)/520.0,0,1)*.9
	for k in 2:
		var angle: float=flow(StringName("ear%d" % k),-1.62-k*.24-back+tired*(-1.25-k*.35)+(wag if k==0 else -wag)-lean,16.0)
		var root: Vector2=at+Vector2(-1-k*6,-9)
		var middle: Vector2=root+Vector2.from_angle(angle)*15.0
		var tip: Vector2=middle+Vector2.from_angle(angle-.12-tired*.5)*15.0
		var c: Color=FUR if k==0 else FUR_SHADE
		var over: Vector2=(middle-root).normalized().orthogonal()
		var lean_over: Vector2=(tip-middle).normalized().orthogonal()
		if k==0 and worn(&"ear",.33,middle,FUR):
			# One ear is only half as long as it was.
			P([root+over*3.2,middle+over*4.2,middle.lerp(tip,.34)+lean_over*3.0,middle.lerp(tip,.1),middle.lerp(tip,.42)-lean_over*2.6,middle-over*4.2,root-over*3.2],c)
			DL(root+Vector2(0,-3),middle,2.5,EAR)
			continue
		P([root+over*3.2,middle+over*4.2,tip+lean_over*2.8,tip+(tip-middle).normalized()*5.0,tip-lean_over*2.8,middle-over*4.2,root-over*3.2],c)
		if k==0: DL(root+Vector2(0,-3),tip,2.5,EAR)
		else: L(root.lerp(middle,.3),tip,1.6,EAR.darkened(.3))
	P(oval(at,Vector2(12.5,11),0.0,14),FUR)
	for k in 3: P([at+Vector2(-6+k*4,6),at+Vector2(-8+k*4,15-k),at+Vector2(-1+k*4,8)],FUR if k%2 else FUR_SHADE.lightened(.3))
	P([at+Vector2(3,-3),at+Vector2(15,1),at+Vector2(15,6),at+Vector2(5,9)],FUR)
	C(at+Vector2(7,5),3.4,FUR.lightened(.3))
	# A red band around his brow; its ends fly behind him.
	L(at+Vector2(-11,-5),at+Vector2(9,-9),3.0,BAND)
	C(at+Vector2(-11,-5),2.4,BAND.darkened(.15))
	for k in 2: strand(at+Vector2(-11,-5),Vector2(-12-clampf(absf(b.velocity.x)/60.0,0,9),2+k*5+sin(b.age*7.0+k)*2.0),3.0,BAND.darkened(k*.2),1.4)
	DR(Rect2(at+Vector2(13,0),Vector2(4,3)),EAR)
	DL(at+Vector2(10,6),at+Vector2(15,5),1,DARK)
	DR(Rect2(at+Vector2(11,6),Vector2(3,3)),Color.WHITE)
	for k in 2: DL(at+Vector2(11,3+k*2),at+Vector2(20,1+k*4),1,FUR_SHADE)
	var angry: bool=b.state in ["telegraph","attack"]
	if b.state=="staggered" or b.health.dead:
		DL(at+Vector2(3,-5),at+Vector2(8,0),1.5,DARK)
		DL(at+Vector2(8,-5),at+Vector2(3,0),1.5,DARK)
	else:
		DR(Rect2(at+Vector2(4,-5),Vector2(4,5 if tired<.5 else 2)),Color("c4283a"))
		DR(Rect2(at+Vector2(6,-5),Vector2(1,2)),Color.WHITE)
		if angry: DL(at+Vector2(2,-8),at+Vector2(10,-5),2,FUR_SHADE.darkened(.3))
	if b.phase>=1 and not b.health.dead:
		# The moon on his forehead.
		DR(Rect2(at+Vector2(-1,-9),Vector2(4,2)),Color("fff3c4"))
		DR(Rect2(at+Vector2(0,-7),Vector2(2,1)),Color("fff3c4"))

## Out of the picture: his shadow, with ears and mallet, grows on the ground.
func _away() -> void:
	xform(Vector2.ZERO)
	var y: float=b.floor_y-b.position.y
	var near: float=warned() if b.action=="moon_fall" else .1
	var c:=Color(.03,.02,.08,.35+.4*near)
	DP([Vector2(-52*near-8,y),Vector2(-30*near-6,y-5),Vector2(30*near+6,y-5),Vector2(52*near+8,y),Vector2(30*near+6,y+4),Vector2(-30*near-6,y+4)],c)
	for k in 5: DR(Rect2(Vector2(-24+k*12,y-20-fposmod(b.age*70.0+k*31.0,90.0)),Vector2(2,5)),Color("fff3c4",.35+.4*near))
