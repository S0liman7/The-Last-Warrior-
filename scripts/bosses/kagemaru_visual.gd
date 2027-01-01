extends PixelFigure
## Kagemaru, drawn in the ronin's pixel style: a hooded ninja in black and purple with a violet
## scarf and a short blade held in reverse grip. He fights low and crouched, and purple smoke curls
## around his feet (thicker in his intro and when he moves fast). The real Kagemaru casts a ground
## shadow; his clones do not. Intro: a low crouch in rising smoke, eyes lit. Taunt: he rises a
## little and beckons with the blade hand. Opening: he sinks forward, the blade hangs with its point
## on the ground. Colours: res://identity/kagemaru.tres.
## Whether to draw the ground shadow (the clones leave it out: that is how to find the real one).
var shadow: bool=true
var b

var SUIT:=Color("15111c")
var SUIT_LIGHT:=Color("2c2140")
var SASH:=Color("7b4fb0")
var SCARF:=Color("a24bd0")
var SKIN:=Color("d9a27a")
var BLADE:=Color("d9dde3")

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var look=b.profile.identity if b.get("profile")!=null and b.profile.identity!=null else CharacterIdentity.find("kagemaru")
	use_identity(look)
	shows_wear=true

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	if b.vanished: return
	var dying: bool=b.health.dead
	var t: float=b.age
	var intro: float=owner_intro()
	var taunting: bool=owner_taunting()
	var winded: bool=owner_winded()
	if not dying: _smoke(t,(.35 if not winded else .1)+(.65 if intro>=0 else 0.0)+clampf(absf(b.velocity.x)/600.0,0.0,1.0))
	if shadow:
		# The tell in phase 2: a crisp, dark shadow on the ground under the real Kagemaru only.
		var w: float=30.0 if b.is_on_floor() else 20.0
		draw_colored_polygon(PackedVector2Array([Vector2(-w,1),Vector2(-w*.65,-3),Vector2(w*.65,-3),Vector2(w,1),Vector2(w*.65,5),Vector2(-w*.65,5)]),Color(0,0,0,.72))
		draw_colored_polygon(PackedVector2Array([Vector2(-w*.6,1),Vector2(-w*.4,-1),Vector2(w*.4,-1),Vector2(w*.6,1),Vector2(w*.4,3),Vector2(-w*.4,3)]),Color(0,0,0,.35))
	flash=1.0 if b.health.immune_left>.06 else 0.0
	modulate.a=1.0
	# He always stands low and leaning in.
	var lean: float=.06
	var crouch: float=5.0
	var arm_angle: float=.5
	var arm_reach: float=10.0
	match b.state:
		"telegraph":
			match b.action:
				"kunai": arm_angle=-2.4; arm_reach=8.0
				"dash_slash": crouch=12.0; lean=.2; arm_angle=2.6; arm_reach=12.0
				"ambush": arm_angle=-1.9; arm_reach=12.0
				"clones","smoke": arm_angle=-1.2; arm_reach=6.0
		"attack":
			match b.action:
				"kunai": arm_angle=-.1; arm_reach=16.0
				"dash_slash": crouch=10.0; lean=.34; arm_angle=-.1; arm_reach=16.0
				"ambush": arm_angle=.55; arm_reach=16.0
		"staggered":
			crouch=14.0
			lean=-.1
		"phase_shift":
			arm_angle=-1.5
			arm_reach=6.0
	if intro>=0:
		# The intro pose: a low crouch, the blade laid back along the forearm.
		crouch=13.0
		lean=.3
		arm_angle=2.9
		arm_reach=8.0
	elif taunting:
		# The taunt: he rises a little and beckons with the blade hand.
		crouch=2.0
		lean=-.04
		arm_angle=-.35+sin(t*14.0)*.45
		arm_reach=12.0
	elif winded:
		crouch=10.0-panting()*2.0
		lean=.26
		arm_angle=1.05
		arm_reach=12.0
	if dying:
		crouch=minf(16.0,b.clock*22)
		lean=.2
	# Every pose flows into the next, and he leans the way he runs.
	if not dying: lean+=clampf(b.velocity.x*b.facing/2600.0,-.1,.12)
	lean=flow(&"lean",lean)
	crouch=flow(&"crouch",crouch)
	arm_angle=flow(&"arm",arm_angle,30.0 if taunting else 0.0)
	arm_reach=flow(&"reach",arm_reach)
	xform(Vector2(0,0),lean*b.facing,Vector2(b.facing,1))
	var hip:=Vector2(0,-24+crouch+stride_bob(2.0))
	var shoulder:=hip+Vector2(3,-17)
	var head:=shoulder+Vector2(1,-8)
	# The scarf streams behind; faster when he dashes.
	var stream: float=flow(&"stream",26.0 if not winded else 11.0)+absf(b.velocity.x)*.03
	var wave: float=sin(t*9)*3+(26.0-minf(stream,26.0))*.5
	# (Cut short by the ronin's blade in the second half of the fight.)
	if worn(&"scarf",.4,head+Vector2(-18,8),SCARF): stream*=.52
	else:
		var late: float=sin(t*9-1.1)*3+(26.0-minf(stream,26.0))*.5
		P([head+Vector2(-3,4),head+Vector2(-stream*.5,9+late*.5),head+Vector2(-stream*.86,13+late),head+Vector2(-stream*.8+3,17+late),head+Vector2(-stream*.45,13+late*.5),head+Vector2(-3,7)],SCARF.darkened(.28))
	P([head+Vector2(-2,1),head+Vector2(-stream*.5,3+wave*.5),head+Vector2(-stream,6+wave),head+Vector2(-stream+6,10+wave),head+Vector2(-stream*.45,8+wave*.5),head+Vector2(-2,6)],SCARF)
	L(head+Vector2(-4,3),head+Vector2(-stream*.8,6.5+wave*.8),1.0,SCARF.lightened(.3))
	# The empty scabbard across his back.
	L(shoulder+Vector2(8,-8),hip+Vector2(-13,4),3.2,SUIT_LIGHT)
	L(hip+Vector2(-10,2),hip+Vector2(-13,4),3.4,SASH.darkened(.15))
	# Legs: a wide, low ninja stance.
	var far_foot: Vector2=level(Vector2(-10,-2)+foot_step(PI,6.0),lean)
	var near_foot: Vector2=level(Vector2(11,-2)+foot_step(0.0,6.0),lean)
	for side: Array in [[hip+Vector2(-3,0),far_foot,3.0,SUIT_LIGHT.darkened(.25)],[hip+Vector2(3,0),near_foot,4.0,SUIT_LIGHT]]:
		leg(side[0],side[1],5.4,SUIT,side[2])
		shin(side[0],side[1],4.8,side[3],side[2],3)
		# Split-toed boots.
		P([side[1]+Vector2(-4,2),side[1]+Vector2(-3,-2),side[1]+Vector2(2,-2),side[1]+Vector2(6,1),side[1]+Vector2(6,2)],side[3])
		L(side[1]+Vector2(3,-1),side[1]+Vector2(4,2),1.0,SUIT)
	# The skirts of his jacket, the jacket itself, and mail at the throat.
	P([hip+Vector2(-8,-1),hip+Vector2(8,-1),hip+Vector2(10,6),hip+Vector2(4,4),hip+Vector2(-1,8),hip+Vector2(-6,5),hip+Vector2(-11,7)],SUIT)
	P([hip+Vector2(-8,2),hip+Vector2(8,2),shoulder+Vector2(8,2),shoulder+Vector2(5,-2),shoulder+Vector2(-5,-2),shoulder+Vector2(-8,2)],SUIT)
	P([hip+Vector2(-8,2),hip+Vector2(-2,2),shoulder+Vector2(-2,3),shoulder+Vector2(-8,2)],SUIT_LIGHT)
	P([shoulder+Vector2(0,-2),shoulder+Vector2(7,-1),shoulder+Vector2(4,6)],Color("7c7c90"))
	L(shoulder+Vector2(-1,-1),shoulder+Vector2(4,8),1.5,SUIT_LIGHT.lightened(.16))
	L(shoulder+Vector2(8,0),hip+Vector2(-1,-4),1.5,SUIT_LIGHT)
	# The purple sash, its knot, a pouch, and the handles of three kunai.
	for k in 3: L(hip+Vector2(-6+k*2,-3),hip+Vector2(-8+k*2,-8),1.3,BLADE.darkened(.3))
	R(Rect2(hip+Vector2(-8,-3),Vector2(16,4)),SASH)
	L(hip+Vector2(-8,0),hip+Vector2(8,0),1.0,SASH.darkened(.35))
	R(Rect2(hip+Vector2(3,-1),Vector2(5,5)),SUIT_LIGHT)
	strand(hip+Vector2(-6,0),Vector2(-7,10+sin(t*7)*2),3.0,SASH,1.0)
	strand(hip+Vector2(-7,0),Vector2(-10,6+sin(t*7+1.0)*2),3.0,SASH.darkened(.25),-1.0)
	# Back arm, blade arm: cloth to the elbow, a corded guard on the forearm.
	L(shoulder+Vector2(-3,1),shoulder+Vector2(-7,7),5,SUIT)
	L(shoulder+Vector2(-7,7),shoulder+Vector2(-8,13),4,SUIT_LIGHT.darkened(.2))
	C(shoulder+Vector2(-8,14),2.2,SKIN.darkened(.2))
	var hand: Vector2=shoulder+Vector2(2,1)+Vector2.from_angle(arm_angle)*arm_reach
	var elbow: Vector2=(shoulder+Vector2(2,1)).lerp(hand,.5)+Vector2(-1,1.5)
	L(shoulder+Vector2(2,1),elbow,5.2,SUIT_LIGHT)
	L(elbow,hand,4.2,SASH.darkened(.45))
	for k in 2: L(elbow.lerp(hand,.25+k*.36)+Vector2(-1,-2),elbow.lerp(hand,.4+k*.36)+Vector2(1,2),1.0,SASH)
	C(hand,2.4,SKIN)
	# Reverse-grip ninjato: the blade runs back along the forearm, or forward when striking.
	var grip: float=arm_angle+flow(&"grip",0.0 if b.state=="attack" or winded else PI)
	var blade_dir:=Vector2.from_angle(grip)
	if b.state=="attack": blur(&"blade",hand,grip,25.0)
	var edge: Vector2=blade_dir.orthogonal()
	P([hand+blade_dir*2-edge*1.2,hand+blade_dir*22-edge*1.2,hand+blade_dir*25+edge,hand+blade_dir*2+edge*1.2],BLADE.darkened(.16))
	L(hand+blade_dir*3+edge*.7,hand+blade_dir*23+edge*.7,1.0,Color.WHITE)
	L(hand-blade_dir*6,hand,3,SUIT_LIGHT)
	L(hand+blade_dir*1.5-edge*3,hand+blade_dir*1.5+edge*3,1.8,Color("b08a3c"))
	# Hooded head with a folded mask; only the eyes show, under an iron plate.
	P([head+Vector2(-4,-6),head+Vector2(-9,-5+wave*.15),head+Vector2(-11,1+wave*.3),head+Vector2(-7,4),head+Vector2(-3,5)],SUIT)
	C(head,6.5,SUIT)
	P([head+Vector2(-2,1),head+Vector2(7,1),head+Vector2(6.4,5),head+Vector2(1,7)],SUIT)
	R(Rect2(head+Vector2(-1,-2),Vector2(8,3)),SKIN)
	L(head+Vector2(-1,2.4),head+Vector2(7,2.2),1.0,SUIT_LIGHT)
	L(head+Vector2(-2,5),head+Vector2(5,4.6),1.0,SUIT_LIGHT)
	if worn(&"plate",.68,head+Vector2(4,-4),BLADE):
		# The hood is torn: grey hair falls out of it.
		P([head+Vector2(-3,-6),head+Vector2(2,-9),head+Vector2(7,-5),head+Vector2(7,-2),head+Vector2(1,-3)],Color("8a8494"))
		strand(head+Vector2(5,-5),Vector2(4,8+sin(t*6)),2.4,Color("8a8494"),1.0)
		strand(head+Vector2(-2,-6),Vector2(-9,1+sin(t*7)*2),2.6,Color("6c6678"),1.0)
	else:
		P([head+Vector2(0,-5.6),head+Vector2(7,-4.8),head+Vector2(7.4,-2),head+Vector2(-.4,-2.4)],BLADE.darkened(.22))
		R(Rect2(head+Vector2(3,-4.6),Vector2(1.6,1.6)),SASH)
		L(head+Vector2(-.4,-4),head+Vector2(-7,-3),1.6,SASH.darkened(.2))
	_flush()
	var lit_eyes: bool=b.state=="telegraph" or intro>=0
	DR(Rect2(head+Vector2(3,-1),Vector2(2,1)),Color("fff1c2") if lit_eyes else SUIT)
	breath_puffs(head+Vector2(6,2))
	if b.state=="telegraph":
		var tip: Vector2=hand+blade_dir*24
		var blink: bool=fmod(b.age,.2)<.12
		if b.action=="kunai":
			for k in 3:
				var fan: Vector2=hand+Vector2.from_angle(-2.4+(k-1)*.35)*10
				DR(Rect2(fan-Vector2(1,1),Vector2(3,3)),Color("ffffff") if blink else BLADE)
		else:
			DR(Rect2(tip-Vector2(3,0),Vector2(7,1)),Color("ffffff"))
			DR(Rect2(tip-Vector2(0,3),Vector2(1,7)),Color("ffffff"))
	if b.state=="phase_shift" or (b.state=="telegraph" and b.action=="clones") or taunting:
		for k in 6:
			var angle: float=t*4+k*TAU/6
			DR(Rect2(Vector2(cos(angle)*22,-30+sin(angle)*22)-Vector2(1,1),Vector2(3,3)),Color(SASH.lightened(.3),.8))
	_flush()
	xform(Vector2.ZERO)
	if b.state=="telegraph" and b.action=="dash_slash" and b.get("dash_target")!=null:
		# The line the dash will follow.
		var to: float=b.dash_target-b.position.x
		var steps: int=int(absf(to)/18)
		for k in steps:
			var x: float=signf(to)*(k*18+10)
			draw_rect(Rect2(x,-30,10,2),Color(signature(),.35+.4*fmod(b.clock*4,1.0)))
	if b.state=="staggered":
		for i in 3:
			var angle: float=b.age*6.0+i*TAU/3.0
			draw_rect(Rect2(Vector2(cos(angle)*16,-70+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))

## Purple smoke curling up around his feet; `amount` 0..2.
func _smoke(t: float,amount: float) -> void:
	var colour: Color=identity.vfx if identity!=null else Color("6b4a8e")
	var puffs: int=int(4+amount*5)
	for k in puffs:
		var rise: float=fposmod(t*.7+k*.137,1.0)
		var x: float=sin(k*2.39+t*.8)*(18+rise*10)
		var radius: float=(3.0+rise*7.0)*(.7+minf(amount,1.5)*.3)
		draw_circle(Vector2(x,-4-rise*46),radius,Color(colour.r,colour.g,colour.b,.34*(1.0-rise)*clampf(amount,0.0,1.0)))
