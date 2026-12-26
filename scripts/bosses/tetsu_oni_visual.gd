extends PixelFigure
## Tetsu-Oni in the ronin's pixel style: a towering rust-red ogre with horns and wild white hair,
## a tiger-striped loincloth, iron shoulder and belt plates, and a spiked iron kanabo. Enraged,
## he glows red and steams. Every step shakes the screen and kicks up dust and orange sparks
## (tetsu_oni.gd does the shaking). Intro: he stomps left, right, left, the club on his shoulder.
## Taunt: club raised overhead, he pounds his chest. Colours: res://identity/tetsu_oni.tres.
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
	var head:=shoulder+Vector2(4,-14)+(Vector2(-3,-3) if taunting else Vector2.ZERO)
	var far_foot: Vector2=level(Vector2(-18,-4-lift_back)+foot_step(PI,8.0,1.3),lean)
	var near_foot: Vector2=level(Vector2(20,-4-lift_front)+foot_step(0.0,8.0,1.3),lean)
	# Legs and feet.
	leg(hip+Vector2(-10,0),far_foot,12,SKIN_DARK,3.0)
	leg(hip+Vector2(10,0),near_foot,12,SKIN,5.0)
	R(Rect2(far_foot+Vector2(-8,-2),Vector2(16,6)),HIDE)
	R(Rect2(near_foot+Vector2(-6,-2),Vector2(16,6)),HIDE)
	# Tiger-skin loincloth and iron belt.
	P([hip+Vector2(-20,-4),hip+Vector2(20,-4),hip+Vector2(16,12),hip+Vector2(-16,12)],TIGER)
	for k in 4: R(Rect2(hip+Vector2(-16+k*9,0),Vector2(3,9)),HIDE)
	R(Rect2(hip+Vector2(-21,-9),Vector2(42,7)),IRON)
	# Massive torso.
	P([hip+Vector2(-20,-6),hip+Vector2(20,-6),shoulder+Vector2(22,0),shoulder+Vector2(-20,2)],SKIN)
	P([hip+Vector2(-20,-6),hip+Vector2(-8,-6),shoulder+Vector2(-8,4),shoulder+Vector2(-20,2)],SKIN_DARK)
	R(Rect2(shoulder+Vector2(-26,-4),Vector2(16,12)),IRON)
	R(Rect2(shoulder+Vector2(12,-4),Vector2(16,12)),IRON_LIGHT)
	# The kanabo: a long iron club studded with spikes.
	var hand: Vector2=shoulder+Vector2(16,6)+Vector2.from_angle(club-.6)*20
	var dir:=Vector2.from_angle(club)
	# The free arm hangs, or pounds the chest during the taunt.
	var fist: Vector2=shoulder+Vector2(-18,26)
	if taunting: fist=shoulder+Vector2(lerpf(-4.0,6.0,pound),10.0-pound*4.0)
	L(shoulder+Vector2(-8,4),fist,9,SKIN_DARK)
	if b.state=="attack": blur(&"club_blur",hand,club,66.0,Color(1,.94,.88,.26))
	L(hand-dir*8,hand+dir*20,6,HIDE)
	L(hand+dir*20,hand+dir*62,16,IRON)
	for k in 5:
		var at: Vector2=hand+dir*(26+k*8)
		var side: Vector2=dir.orthogonal()*9
		R(Rect2(at+side-Vector2(2,2),Vector2(4,4)),IRON_LIGHT.lightened(.45))
		R(Rect2(at-side-Vector2(2,2),Vector2(4,4)),IRON_LIGHT.lightened(.45))
	L(shoulder+Vector2(14,4),hand,10,SKIN)
	C(hand,6,SKIN_DARK)
	if b.state=="telegraph" and b.action=="bell_throw":
		var bell: Vector2=shoulder+Vector2(0,-40)
		P([bell+Vector2(-14,-12),bell+Vector2(14,-12),bell+Vector2(19,16),bell+Vector2(-19,16)],TIGER.darkened(.35))
	# Head: horns, a fanged grimace, wild hair.
	C(head,13,SKIN)
	P([head+Vector2(-10,-8),head+Vector2(-16,-26),head+Vector2(-4,-11)],HORN)
	P([head+Vector2(6,-10),head+Vector2(10,-28),head+Vector2(12,-9)],HORN)
	for k in 6:
		L(head+Vector2(-8+k*3,-10),head+Vector2(-18-k*2,-4+k*3+sin(t*5+k)*2),3,HAIR)
	R(Rect2(head+Vector2(0,5),Vector2(12,4 if not taunting else 6)),HIDE)
	_flush()
	DR(Rect2(head+Vector2(5,-3),Vector2(4,3)),Color("ffd84a") if b.state!="staggered" else Color("fff1c2"))
	DR(Rect2(head+Vector2(2,5),Vector2(2,3)),HAIR)
	DR(Rect2(head+Vector2(9,5),Vector2(2,3)),HAIR)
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
