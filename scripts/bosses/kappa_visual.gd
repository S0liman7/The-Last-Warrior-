extends PixelFigure
## The Kappa in the ronin's pixel style: a squat green water imp with a brown turtle shell, a
## yellow beak, webbed hands and the white dish on its head that holds its water. After a
## parried grab it bows and the dish is empty, water dripping from it.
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
	L(Vector2(-6,-10),far_foot,5,SKIN_DARK)
	L(Vector2(6,-10),near_foot,5,SKIN)
	R(Rect2(far_foot+Vector2(-5,-2),Vector2(9,3)),SKIN_DARK)
	R(Rect2(near_foot+Vector2(-4,-2),Vector2(9,3)),SKIN_DARK)
	# The shell on its back, the belly in front.
	C(Vector2(-6,-22),14,SHELL)
	for k in 3: R(Rect2(Vector2(-16+k*7,-30+k*4),Vector2(6,5)),SHELL_LIGHT)
	P([Vector2(-4,-10),Vector2(10,-10),Vector2(10,-34),Vector2(-2,-34)],SKIN)
	R(Rect2(Vector2(0,-30),Vector2(9,16)),Color("c9c46a"))
	# Arms: the grab reaches out with webbed fingers.
	var hand: Vector2=Vector2(18+reach*14,-24)
	L(Vector2(6,-28),hand,4,SKIN)
	for k in 3: L(hand,hand+Vector2(5,-3+k*3),1,SKIN_DARK)
	# Head: beak, eyes, a fringe of hair and the dish.
	C(Vector2(3,-40),9,SKIN)
	P([Vector2(9,-41),Vector2(19,-38),Vector2(9,-35)],BEAK)
	for k in 5: R(Rect2(Vector2(-6+k*3,-49+absf(k-2)),Vector2(2,4)),Color("1a2a18"))
	P([Vector2(-5,-49),Vector2(11,-49),Vector2(9,-52),Vector2(-3,-52)],DISH)
	_flush()
	DR(Rect2(Vector2(6,-43),Vector2(2,2)),Color("ffef8a") if b.state=="telegraph" else Color("1a1a12"))
	if not bow:
		DR(Rect2(Vector2(-3,-52),Vector2(12,2)),WATER)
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
