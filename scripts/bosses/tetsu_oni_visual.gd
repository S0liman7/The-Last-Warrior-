extends PixelFigure
## Tetsu-Oni in the ronin's pixel style: a towering rust-red ogre with horns and wild white hair,
## a tiger-striped loincloth, iron shoulder and belt plates, and a spiked iron kanabo. Enraged,
## he glows red and steams. Every step shakes the screen and kicks up dust and orange sparks
## (tetsu_oni.gd does the shaking). Intro: he stomps left, right, left, the club on his shoulder.
## Taunt: club raised overhead, he pounds his chest. Opening: he leans on the club, one fist on his
## knee, steaming. Colours: res://identity/tetsu_oni.tres.
var b
var SKIN:=Color("a8462a")
var SKIN_DARK:=Color("6e2a1a")
var HAIR:=Color("ece6da")
var IRON:=Color("4a4650")
var IRON_LIGHT:=Color("76727e")
var TIGER:=Color("d99a3a")
var HIDE:=Color("2a1c14")
var HORN:=Color("e9e1cf")

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find("tetsu_oni"))
	shows_wear=true

func derive_colours() -> void:
	HIDE=SKIN_DARK.darkened(.6)
	HORN=HAIR.darkened(.04)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	var dying: bool=b.health.dead
	draw_colored_polygon(PackedVector2Array([Vector2(-46,0),Vector2(-30,-4),Vector2(30,-4),Vector2(46,0),Vector2(30,4),Vector2(-30,4)]),Color(0,0,0,.45))
	flash=1.0 if b.health.immune_left>.06 else 0.0
	tint=Color(1,.25,.15,.25+.1*sin(b.age*8)) if b.enraged and not dying else Color(1,1,1,0)
	modulate.a=1.0
	var t: float=b.age
	var intro: float=owner_intro()
	var taunting: bool=owner_taunting()
	var winded: bool=owner_winded()
	var crouch: float=0.0
	var club: float=.9
	var lean: float=0.0
	# Which foot is raised, and how high (the intro stomp).
	var lift_back: float=0.0
	var lift_front: float=0.0
	var pound: float=0.0
	match b.state:
		"telegraph":
			match b.action:
				"overhead": club=-2.0; lean=-.05
				"sweep": club=2.6; crouch=6.0
				"bell_throw": club=-1.6
				"jump_slam": crouch=16.0; club=-1.2
				"charge": crouch=10.0; lean=.25; club=2.4
		"attack":
			match b.action:
				"overhead": club=.6; lean=.15; crouch=8.0
				"sweep": club=-.2; lean=.12
				"bell_throw": club=.3
				"jump_slam": club=-1.0 if b.velocity.y<0 else .5
				"charge": lean=.35; crouch=6.0; club=2.0
		"staggered":
			crouch=22.0
			lean=-.15
			club=1.6
		"phase_shift":
			club=-1.8
	if intro>=0:
		# The intro: three heavy stomps, the kanabo resting on his shoulder.
		var beat: float=fposmod(b.clock/b.STOMP_SECONDS,1.0)
		var raised: float=sin(clampf(beat*1.25,0.0,1.0)*PI)*12.0
		if int(b.clock/b.STOMP_SECONDS)%2==0: lift_front=raised
		else: lift_back=raised
		club=-.5
		lean=-.04
		crouch=(1.0-beat)*4.0 if beat>.8 else 0.0
	elif taunting:
		# The taunt: club raised high, the free fist pounding his chest.
		club=-2.3
		lean=-.08
		pound=absf(sin(t*16.0))
	elif winded:
		crouch=16.0-panting()*3.0
		lean=.17
		club=.78
	if dying:
		crouch=minf(40.0,b.clock*35)
		lean=.3
	# So much weight does not start or stop at once: slower in the wind-up, a snap in the blow.
	if not dying: lean+=clampf(b.velocity.x*b.facing/3200.0,-.08,.1)
	var heft: float=11.0 if b.state=="telegraph" else 0.0
	lean=flow(&"lean",lean,heft)
	crouch=flow(&"crouch",crouch,heft)
	club=flow(&"club",club,heft)
	xform(Vector2.ZERO,lean*b.facing,Vector2(b.facing,1))
	var hip:=Vector2(0,-44+crouch+stride_bob(4.0))
	var shoulder:=hip+Vector2(4,-34)
	var head: Vector2=shoulder+Vector2(4,-14)+flow(&"head",Vector2(-3,-3) if taunting else Vector2(7,9) if winded else Vector2.ZERO)
	var far_foot: Vector2=level(Vector2(-18,-4-lift_back)+foot_step(PI,8.0,1.3),lean)
	var near_foot: Vector2=level(Vector2(20,-4-lift_front)+foot_step(0.0,8.0,1.3),lean)
	# Legs like pillars, iron round the ankles, three claws on each foot.
	leg(hip+Vector2(-10,0),far_foot,12,SKIN_DARK,3.0)
	leg(hip+Vector2(10,0),near_foot,12,SKIN,5.0)
	for which: Array in [[far_foot,SKIN_DARK,IRON.darkened(.25)],[near_foot,SKIN,IRON]]:
		var at: Vector2=which[0]
		P([at+Vector2(-9,4),at+Vector2(-7,-3),at+Vector2(5,-5),at+Vector2(11,0),at+Vector2(12,4)],which[1])
		L(at+Vector2(-7,-7),at+Vector2(7,-7),4,which[2])
		for k in 3: P([at+Vector2(3+k*3.6,0),at+Vector2(8+k*3.2,4),at+Vector2(3+k*3.6,4)],HORN)
	# The tiger's skin with its stripes, under a rope he tore from a shrine: twisted straw and paper.
	P([hip+Vector2(-21,-5),hip+Vector2(21,-5),hip+Vector2(18,10),hip+Vector2(11,15),hip+Vector2(5,9),hip+Vector2(-2,16),hip+Vector2(-9,10),hip+Vector2(-18,13)],TIGER)
	for k in 5: P([hip+Vector2(-18+k*8,-3),hip+Vector2(-14+k*8,-3),hip+Vector2(-15+k*8,8)],HIDE)
	L(hip+Vector2(-22,-6),hip+Vector2(22,-6),7,Color("cdb98a"))
	for k in 7: L(hip+Vector2(-21+k*6.6,-3),hip+Vector2(-17+k*6.6,-9),1.6,Color("84704a"))
	for x in [-13.0,7.0]:
		var wave: float=sin(t*3.0+x)*1.4
		P([hip+Vector2(x,-3),hip+Vector2(x+5,-3),hip+Vector2(x+3+wave,3),hip+Vector2(x+7+wave,3),hip+Vector2(x+4+wave,11),hip+Vector2(x-1+wave,11),hip+Vector2(x+1+wave,5),hip+Vector2(x-2,5)],HAIR)
	# Massive torso: chest, belly, old scars.
	P([hip+Vector2(-19,-7),hip+Vector2(19,-7),hip+Vector2(22,-18),shoulder+Vector2(24,2),shoulder+Vector2(14,-6),shoulder+Vector2(-12,-6),shoulder+Vector2(-22,3),hip+Vector2(-22,-18)],SKIN)
	P([hip+Vector2(-19,-7),hip+Vector2(-8,-7),shoulder+Vector2(-9,6),shoulder+Vector2(-20,2),hip+Vector2(-22,-18)],SKIN_DARK)
	P([shoulder+Vector2(-9,1),shoulder+Vector2(6,1),shoulder+Vector2(6,11),shoulder+Vector2(-3,14),shoulder+Vector2(-10,10)],SKIN)
	P([shoulder+Vector2(7,1),shoulder+Vector2(20,2),shoulder+Vector2(19,11),shoulder+Vector2(12,14),shoulder+Vector2(7,11)],SKIN)
	for k in 3: L(hip+Vector2(-8,-11-k*4.6),hip+Vector2(13,-11-k*4.6),1.4,SKIN_DARK)
	L(hip+Vector2(3,-9),shoulder+Vector2(6.5,11),1.4,SKIN_DARK)
	L(shoulder+Vector2(11,16),shoulder+Vector2(19,25),1.4,SKIN.lightened(.3))
	L(shoulder+Vector2(16,16),shoulder+Vector2(14,22),1.2,SKIN.lightened(.3))
	# Beads as large as plums around his neck.
	for k in 7: C(shoulder+Vector2(-11+k*4.6,-1+sin(k/6.0*PI)*10.0),3.2,HIDE.lightened(.12) if k!=3 else Color("d8b45a"))
	# Iron on his shoulders, laced and riveted. The far plate is the first thing he loses.
	if not worn(&"plate",.36,shoulder+Vector2(-18,2),IRON_LIGHT):
		lamellar(shoulder+Vector2(-26,-5),shoulder+Vector2(-9,-9),shoulder+Vector2(-7,6),shoulder+Vector2(-28,10),3,4,IRON,Color("8a5a2a"))
	else: L(shoulder+Vector2(-20,0),shoulder+Vector2(-10,-4),2.0,Color("8a5a2a"))
	lamellar(shoulder+Vector2(10,-9),shoulder+Vector2(27,-5),shoulder+Vector2(30,10),shoulder+Vector2(11,7),3,4,IRON_LIGHT,Color("c98a3a"))
	# The kanabo: a long iron club studded with spikes.
	var hand: Vector2=shoulder+Vector2(16,6)+Vector2.from_angle(club-.6)*20
	var dir:=Vector2.from_angle(club)
	# The free arm hangs, or pounds the chest during the taunt.
	var fist: Vector2=shoulder+Vector2(-18,26)
	fist=fist.lerp(hip+Vector2(-12,22),flow(&"knee",1.0 if winded else 0.0))
	if taunting: fist=shoulder+Vector2(lerpf(-4.0,6.0,pound),10.0-pound*4.0)
	var far_elbow: Vector2=(shoulder+Vector2(-10,4)).lerp(fist,.5)+Vector2(-4,1)
	L(shoulder+Vector2(-10,4),far_elbow,11,SKIN_DARK)
	L(far_elbow,fist,9.5,SKIN_DARK)
	L(far_elbow.lerp(fist,.45),far_elbow.lerp(fist,.85),11,IRON.darkened(.2))
	C(fist,5.5,SKIN_DARK.darkened(.12))
	if b.state=="attack": blur(&"club_blur",hand,club,66.0,Color(1,.94,.88,.26))
	# The kanabo: wrapped at the grip, eight-sided, wider toward its end, studded all over.
	var edge: Vector2=dir.orthogonal()
	L(hand-dir*9,hand+dir*18,6,HIDE)
	for k in 4: L(hand+dir*(-6+k*6)-edge*3,hand+dir*(-3+k*6)+edge*3,1.4,Color("9a7448"))
	C(hand-dir*10,4.2,IRON)
	P([hand+dir*17-edge*5.5,hand+dir*58-edge*9.5,hand+dir*63-edge*6,hand+dir*63+edge*6,hand+dir*58+edge*9.5,hand+dir*17+edge*5.5],IRON)
	P([hand+dir*18-edge*3,hand+dir*58-edge*5,hand+dir*58-edge*1,hand+dir*18-edge*.5],IRON_LIGHT)
	L(hand+dir*19-edge*6.5,hand+dir*19+edge*6.5,2.4,IRON_LIGHT)
	var blunt: bool=worn(&"club",.72,hand+dir*50,IRON_LIGHT.lightened(.3))
	for k in 5:
		var at: Vector2=hand+dir*(26+k*8)
		var side: Vector2=edge*(7.4+k*.8)
		if not (blunt and k in [1,4]): P([at+side-dir*2.4,at+side*1.55,at+side+dir*2.4],IRON_LIGHT.lightened(.45))
		if not (blunt and k in [2,3]): P([at-side-dir*2.4,at-side*1.55,at-side+dir*2.4],IRON_LIGHT.lightened(.45))
		R(Rect2(at+edge*2.4-Vector2(1.5,1.5),Vector2(3,3)),IRON_LIGHT.lightened(.45))
	if blunt:
		for k in 3: L(hand+dir*(40+k*5)+edge*(-7+k*4),hand+dir*(45+k*5)+edge*(-4+k*4),1.5,HIDE)
	var near_elbow: Vector2=(shoulder+Vector2(14,4)).lerp(hand,.5)+Vector2(1,3)
	L(shoulder+Vector2(14,4),near_elbow,12,SKIN)
	L(near_elbow,hand,10,SKIN)
	L(near_elbow.lerp(hand,.3),near_elbow.lerp(hand,.72),12,IRON)
	for k in 2: R(Rect2(near_elbow.lerp(hand,.4+k*.22)-Vector2(1,1),Vector2(2.4,2.4)),IRON_LIGHT.lightened(.4))
	C(hand,6,SKIN)
	for k in 3: L(hand+Vector2(-1+k*2.4,-3),hand+Vector2(-1.6+k*2.4,2),1.0,SKIN_DARK)
	if b.state=="telegraph" and b.action=="bell_throw" and club<-1.2:
		# The bell he tore from the beam hangs over the end of his club: the same that comes down next.
		held("bell",[0,1,2,1][int(t*7.0)%4],hand+dir*50)
	# Head: horns, a fanged grimace, wild hair.
	# The mane: a storm of white spikes.
	var mane: Array=[Vector2(6,-12),Vector2(1,-20),Vector2(-5,-14),Vector2(-14,-21),Vector2(-13,-11),Vector2(-26,-13),Vector2(-17,-4),Vector2(-30,2),Vector2(-17,4),Vector2(-26,15),Vector2(-11,10),Vector2(-5,2)]
	for k in mane.size(): mane[k]=head+mane[k]+(Vector2(sin(t*5+k)*1.6,cos(t*4+k)*1.2) if k%2==1 else Vector2.ZERO)
	P(mane,HAIR)
	for k in 3: L(head+Vector2(-9-k,-9+k*6),head+Vector2(-21-k*1.5,-10+k*10),1.4,HAIR.darkened(.3))
	C(head,13,SKIN)
	# A heavy jaw, a broad nose, an ear with a ring, tusks.
	P([head+Vector2(-7,3),head+Vector2(13,-3),head+Vector2(17,3),head+Vector2(14,12),head+Vector2(3,16),head+Vector2(-8,10)],SKIN)
	P([head+Vector2(10,-4),head+Vector2(18,2),head+Vector2(11,4)],SKIN)
	P([head+Vector2(-6,-4),head+Vector2(-13,-7),head+Vector2(-9,3),head+Vector2(-5,3)],SKIN_DARK)
	C(head+Vector2(-10,4),2.2,Color("d8b45a"))
	P([head+Vector2(-4,9),head+Vector2(8,15),head+Vector2(3,24+sin(t*4)),head+Vector2(-1,17),head+Vector2(-6,19)],HAIR)
	P([head+Vector2(-10,-7),head+Vector2(-17,-18),head+Vector2(-16,-29),head+Vector2(-9,-18),head+Vector2(-2,-12)],HORN)
	for k in 3: L(head+Vector2(-14.5-k*.9,-13-k*4),head+Vector2(-7.5-k*1.8,-14.5-k*4),1.2,HORN.darkened(.35))
	if worn(&"horn",.6,head+Vector2(10,-20),HORN):
		P([head+Vector2(5,-11),head+Vector2(7,-18),head+Vector2(9,-15),head+Vector2(12,-17),head+Vector2(13,-8)],HORN)
	else:
		P([head+Vector2(5,-11),head+Vector2(8,-20),head+Vector2(14,-31),head+Vector2(16,-18),head+Vector2(13,-8)],HORN)
		for k in 3: L(head+Vector2(6.6+k*1.6,-14.5-k*4),head+Vector2(14.4+k*.6,-12.6-k*4),1.2,HORN.darkened(.35))
	# Brows like snow on a ledge.
	P([head+Vector2(-1,-7),head+Vector2(8,-8),head+Vector2(16,-4),head+Vector2(8,-4),head+Vector2(1,-3)],HAIR)
	R(Rect2(head+Vector2(0,5),Vector2(14,4 if not taunting else 7)),HIDE)
	_flush()
	DR(Rect2(head+Vector2(5,-3),Vector2(4,3)),Color("ffd84a") if b.state!="staggered" else Color("fff1c2"))
	for x in [1.0,10.0]: DP([head+Vector2(x,9),head+Vector2(x+4,9),head+Vector2(x+2,1)],HAIR)
	for k in 2: DR(Rect2(head+Vector2(5.4+k*2.4,5),Vector2(1.6,2)),HAIR)
	breath_puffs(head+Vector2(12,6),1.9)
	if b.state=="telegraph":
		var tip: Vector2=hand+dir*62
		DR(Rect2(tip-Vector2(4,0),Vector2(9,2)),Color("ffffff"))
		DR(Rect2(tip-Vector2(0,4),Vector2(2,9)),Color("ffffff"))
	if taunting:
		# Orange sparks jump from the iron as he bellows.
		var spark: Color=identity.spark if identity!=null else Color("ffb04a")
		for k in 5:
			var fly: float=fposmod(t*3.0+k*.21,1.0)
			var at: Vector2=hand+dir*(40+k*5)+Vector2(sin(k*2.1)*10,-fly*22)
			DR(Rect2(at,Vector2(2,2)),Color(spark,1.0-fly))
	if b.enraged and not dying:
		for k in 5:
			var puff: float=fposmod(t*1.4+k*.2,1.0)
			DR(Rect2(head+Vector2(-12+k*6,-20-puff*40),Vector2(4,4)),Color(1,1,1,.35*(1-puff)))
	_flush()
	xform(Vector2.ZERO)
	if b.state=="staggered":
		for i in 3:
			var angle: float=b.age*6.0+i*TAU/3.0
			draw_rect(Rect2(Vector2(cos(angle)*22,-118+sin(angle)*5)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
