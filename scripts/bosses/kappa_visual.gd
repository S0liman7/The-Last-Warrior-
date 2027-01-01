extends PixelFigure
## The Kappa in the ronin's pixel style: a squat green water imp with a brown turtle shell, a
## yellow beak, webbed hands and the white dish on its head that holds its water. After a
## parried grab it bows and the dish is empty, water dripping from it. Opening: it sags on its short
## legs with its arms hanging and its tongue out.
var b
var SKIN:=Color("5e9a4a")
var SKIN_DARK:=Color("3e6a32")
var SHELL:=Color("7a5232")
var SHELL_LIGHT:=Color("9a7244")
var BEAK:=Color("e0b84a")
var DISH:=Color("e8e4d8")
var WATER:=Color("6ab8e8")

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find(b.profile.id))
	shows_wear=true

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	if b.vanished:
		# Only ripples on the pool show where it lurks.
		var to_floor: float=b.floor_y-b.position.y
		for k in 3:
			var r: float=fposmod(b.age*30+k*14,42)
			draw_arc(Vector2(0,to_floor+44),r,PI,TAU,14,Color(.75,.9,1,.5*(1-r/42)),1)
		return
	var dying: bool=b.health.dead
	flash=1.0 if b.health.immune_left>.06 else 0.0
	modulate.a=1.0
	var t: float=b.age
	var bow: bool=b.state=="staggered" and b.spilled
	var lean: float=.55 if bow else 0.0
	var crouch: float=0.0
	var reach: float=0.0
	var winded: bool=owner_winded()
	if winded:
		crouch=7.0-panting()*1.6
		lean=.24
	match b.state:
		"telegraph":
			if b.action=="grab": crouch=8.0
			if b.action=="spit": lean=-.1
		"attack":
			if b.action=="grab": reach=1.0; lean=.25
	draw_colored_polygon(PackedVector2Array([Vector2(-22,0),Vector2(-14,-3),Vector2(14,-3),Vector2(22,0),Vector2(14,3),Vector2(-14,3)]),Color(0,0,0,.4))
	lean=flow(&"lean",lean+clampf(b.velocity.x*b.facing/2600.0,-.08,.1))
	crouch=flow(&"crouch",crouch)
	reach=flow(&"reach",reach)
	xform(Vector2(0,crouch+stride_bob(2.4))+taunt_hop(),lean*b.facing,Vector2(b.facing,1))
	var far_foot: Vector2=level(Vector2(-9,-1-crouch)+foot_step(PI,4.5,.8),lean)
	var near_foot: Vector2=level(Vector2(9,-1-crouch)+foot_step(0.0,4.5,.8),lean)
	# Webbed feet and stubby legs.
	for which: Array in [[Vector2(-6,-10),far_foot,SKIN_DARK],[Vector2(6,-10),near_foot,SKIN]]:
		var at: Vector2=which[1]
		L(which[0],at,5.4,which[2])
		P([at+Vector2(-4,1),at+Vector2(-3,-3),at+Vector2(2,-2),at+Vector2(9,0),at+Vector2(7,1)],which[2])
		for k in 2: L(at+Vector2(0,-1.4),at+Vector2(4+k*3,.6),1.0,SKIN_DARK.darkened(.3))
	# The shell: a rim, and plates like a turtle's. One of them breaks.
	var dome: Array=[]
	for k in 14: dome.append(Vector2(-6,-22)+Vector2.from_angle(TAU*k/14.0)*Vector2(15,15.5))
	P(dome,SHELL.darkened(.3))
	C(Vector2(-7,-22.4),12.6,SHELL)
	for spot: Array in [[Vector2(-9,-31),0],[Vector2(-16,-25),1],[Vector2(-9,-22),2],[Vector2(-15,-16),3],[Vector2(-8,-13),4]]:
		var at: Vector2=spot[0]
		var broken: bool=spot[1]==1 and worn(&"shell",.42,at,SHELL_LIGHT) or spot[1]==4 and worn(&"shell_low",.72,at,SHELL_LIGHT)
		P([at+Vector2(-3.6,-2.6),at+Vector2(1.6,-3.6),at+Vector2(4,0),at+Vector2(1.6,3.4),at+Vector2(-3.6,2.6)],SHELL_LIGHT if not broken else SHELL.darkened(.55))
		if not broken: L(at+Vector2(-2.6,-1.8),at+Vector2(1.4,-2.4),1.0,SHELL_LIGHT.lightened(.25))
	# The belly in rings, a belt of straw, spots on the skin.
	P([Vector2(-4,-9),Vector2(8,-9),Vector2(12,-16),Vector2(12,-27),Vector2(8,-34),Vector2(-2,-34),Vector2(-4,-22)],SKIN)
	P([Vector2(1,-10),Vector2(8,-10),Vector2(11.4,-17),Vector2(11,-26),Vector2(7,-31),Vector2(2,-30),Vector2(0,-20)],Color("d0ca78"))
	for k in 4: L(Vector2(1,-13.6-k*4.2),Vector2(11,-14-k*4),1.0,Color("9c9650"))
	P([Vector2(-5,-12),Vector2(10,-12),Vector2(11,-8),Vector2(7,-5),Vector2(3,-7),Vector2(-1,-4),Vector2(-6,-7)],Color("b89a54"))
	for k in 4: L(Vector2(-3+k*3.4,-11),Vector2(-4+k*3.6,-5.4),.9,Color("866c34"))
	# Arms: the grab reaches out with webbed fingers.
	var hand: Vector2=Vector2(18+reach*14,-24).lerp(Vector2(14,-10),flow(&"hang",1.0 if winded else 0.0))
	L(Vector2(-3,-28),Vector2(-9,-17+sin(t*2.4)),4.4,SKIN_DARK)
	var elbow: Vector2=Vector2(6,-28).lerp(hand,.5)+Vector2(0,2.5)
	L(Vector2(6,-28),elbow,5,SKIN)
	L(elbow,hand,4.2,SKIN)
	for k in 2: R(Rect2(Vector2(6,-28).lerp(hand,.3+k*.3)-Vector2(1,1.4),Vector2(1.8,1.8)),SKIN_DARK)
	P([hand+Vector2(-1,-3),hand+Vector2(6,-5),hand+Vector2(7.4,-1),hand+Vector2(7,3.4),hand+Vector2(-1,3)],SKIN.darkened(.14))
	for k in 3: L(hand,hand+Vector2(7.4,-4.6+k*4),1.3,SKIN_DARK)
	# Head: cheeks, beak in two parts, a fringe of wet hair and the dish.
	C(Vector2(3,-40),9,SKIN)
	C(Vector2(6,-36),4.6,SKIN.lightened(.08))
	P([Vector2(9,-42.6),Vector2(15,-41),Vector2(20,-37.6),Vector2(13,-37),Vector2(8.6,-37.4)],BEAK)
	P([Vector2(8.6,-37.4),Vector2(13,-37),Vector2(18.6,-37),Vector2(12,-33.6),Vector2(8,-34)],BEAK.darkened(.26))
	R(Rect2(Vector2(13,-40),Vector2(1.6,1.2)),BEAK.darkened(.6))
	for k in 7: strand(Vector2(-6+k*2.5,-48),Vector2(-2.4+k*.5,7.4-absf(k-3)*.6+sin(t*3+k)*.5),3.2,Color("16241a") if k%2 else Color("22362a"))
	if worn(&"dish",.55,Vector2(8,-51),DISH): P([Vector2(-6,-49),Vector2(12,-49),Vector2(10.6,-52),Vector2(7,-51),Vector2(5,-49.6),Vector2(3,-52.4),Vector2(-4,-52.4)],DISH)
	else: P([Vector2(-6,-49),Vector2(12,-49),Vector2(10.4,-52.6),Vector2(-4.4,-52.6)],DISH)
	L(Vector2(-5.4,-49.6),Vector2(11.4,-49.6),1.2,DISH.darkened(.3))
	_flush()
	DR(Rect2(Vector2(4.6,-44),Vector2(4,4)),Color("fff6c8") if b.state!="telegraph" else Color("ffef5a"))
	DR(Rect2(Vector2(6.6,-43),Vector2(2,2)),Color("1a1a12"))
	DL(Vector2(3,-45.4),Vector2(9,-44.2 if b.state in ["telegraph","attack"] else -45.6),1.4,SKIN_DARK)
	if winded: DR(Rect2(Vector2(11,-36),Vector2(3,5-panting())),Color("d8606a"))
	breath_puffs(Vector2(16,-34),1.1)
	if not bow:
		DR(Rect2(Vector2(-3,-52.6),Vector2(12,2)),WATER)
		DR(Rect2(Vector2(-1+fposmod(t*5.0,7.0),-52.6),Vector2(3,1)),Color.WHITE)
	else:
		# Water runs out of the dish as it bows.
		for k in 4:
			var fall: float=fposmod(t*2+k*.25,1.0)
			DR(Rect2(Vector2(12+k*2,-46+fall*40),Vector2(2,3)),Color(WATER,1-fall))
	if b.state=="staggered":
		for i in 3:
			var angle: float=t*6.0+i*TAU/3.0
			DR(Rect2(Vector2(cos(angle)*14,-64+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
	_flush()
	xform(Vector2.ZERO)
