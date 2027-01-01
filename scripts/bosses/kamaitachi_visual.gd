extends PixelFigure
## Kamaitachi in the ronin's pixel style: a white weasel standing on a whirlwind, with curved
## sickle blades for forearms and red eyes. In its dash it becomes a streak of wind. Opening: the
## whirlwind dies down and the weasel lies low on its sickles, tongue out.
var b
var FUR:=Color("eef2f6")
var FUR_SHADE:=Color("b8c4d0")
var BLADE:=Color("dfe6ee")
var WIND:=Color(.85,.95,1,.6)

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find(b.profile.id))
	shows_wear=true

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	var dying: bool=b.health.dead
	flash=1.0 if b.health.immune_left>.06 else 0.0
	modulate.a=1.0
	var t: float=b.age
	var dashing: bool=b.state=="attack" and b.action=="whirl_dash"
	# 0..1: how far it has sunk into its opening.
	var spent: float=flow(&"spent",1.0 if owner_winded() else 0.0,8.0)
	# The whirlwind it rides (it dies down when the weasel is spent).
	for k in 3:
		var r: float=(12+k*6)*(1.0-spent*.55)
		draw_arc(Vector2(0,-6-k*4*(1.0-spent)),r,t*14+k,t*14+k+3.6,12,Color(WIND,(.55-k*.12)*(1.0-spent*.6)),2)
	if dashing:
		for k in 5: draw_line(Vector2(-b.facing*(20+k*14),-36+k*7),Vector2(-b.facing*(60+k*20),-36+k*7),Color(1,1,1,.45-k*.07),2)
	# It arcs back before it goes, and its tail follows a moment late.
	var tip_over: float=flow(&"tip",.38 if dashing else -.14 if b.state=="telegraph" else clampf(b.velocity.x*b.facing/1800.0,-.14,.16))
	xform(taunt_hop()+Vector2(0,(9.0-panting()*1.5)*spent),(tip_over+spent*.2)*b.facing,Vector2(b.facing,1))
	var raise: float=flow(&"raise",1.0 if b.state=="telegraph" else -.35 if b.state=="attack" else 0.0)-spent*.75
	var tail: float=flow(&"tail",clampf(b.velocity.x*b.facing/900.0,-1.0,1.0),6.0)
	var cut: float=sin(t*30) if b.state=="attack" and b.action=="triple_cut" else 0.0
	# A tail like a brush, tipped in black, that follows a moment late.
	var curl: float=sin(t*5)*3.0+tail*8.0
	P([Vector2(-10,-13),Vector2(-22,-13+curl*.3),Vector2(-33-absf(tail)*7.0,-20+curl*.8),Vector2(-40-absf(tail)*8.0,-30+curl),Vector2(-31-absf(tail)*6.0,-31+curl*.9),Vector2(-21,-25+curl*.5),Vector2(-12,-23)],FUR)
	P([Vector2(-22,-13+curl*.3),Vector2(-33-absf(tail)*7.0,-20+curl*.8),Vector2(-27-absf(tail)*4.0,-20+curl*.7),Vector2(-16,-16)],FUR_SHADE)
	P([Vector2(-33-absf(tail)*7.0,-22+curl*.8),Vector2(-40-absf(tail)*8.0,-30+curl),Vector2(-33-absf(tail)*6.0,-29+curl*.9)],Color("3a3a48"))
	# A long body that bends like a whip: haunch, waist, chest with its ruff.
	P([Vector2(-15,-12),Vector2(-4,-10),Vector2(5,-14),Vector2(10,-22),Vector2(11,-34),Vector2(4,-38),Vector2(-4,-35),Vector2(-9,-28),Vector2(-16,-20)],FUR)
	P([Vector2(-14,-12),Vector2(-5,-11),Vector2(-3,-20),Vector2(-5,-31),Vector2(-9,-27),Vector2(-15,-19)],FUR_SHADE)
	P([Vector2(2,-35),Vector2(11,-35),Vector2(13,-28),Vector2(9,-29),Vector2(8,-22),Vector2(5,-28),Vector2(2,-25)],FUR.lightened(.3))
	for k in 3: L(Vector2(-12+k*4,-20-k*3),Vector2(-10+k*4,-15-k*3),1.1,FUR_SHADE.darkened(.14))
	for side in [0,1]:
		P([Vector2(-10+side*9,-13),Vector2(-4+side*9,-13),Vector2(-2+side*9,-7),Vector2(-9+side*9,-7)],FUR_SHADE if side==0 else FUR)
	# A torn red scarf: the only thing it owns.
	P([Vector2(-2,-37),Vector2(11,-36),Vector2(11,-32),Vector2(-2,-33)],Color("c43a3a"))
	for k in 2: strand(Vector2(-1,-35),Vector2(-15-absf(tail)*6.0+k*3,1+k*5+sin(t*9+k)*3),3.6,Color("c43a3a").darkened(k*.22),1.5)
	# Sickle forearms: curved steel, as long as its own arms.
	for side in [1,0]:
		var shoulder:=Vector2(4-side*6,-28)
		var hand:=shoulder+Vector2(12+cut*6,-6-raise*12+side*8)
		L(shoulder,hand,4.2,FUR_SHADE if side else FUR)
		L(hand-Vector2(3,1),hand+Vector2(1,0),5,Color("3a3a48"))
		var steel: Color=BLADE if side==0 else BLADE.darkened(.2)
		if side==1 and worn(&"sickle",.55,hand+Vector2(16,-6),BLADE): P([hand+Vector2(0,-2),hand+Vector2(7,-8),hand+Vector2(10,-5),hand+Vector2(8,-2),hand+Vector2(6,3)],steel)
		else:
			P([hand+Vector2(0,-2),hand+Vector2(8,-9),hand+Vector2(17,-11),hand+Vector2(23,-5),hand+Vector2(21,4),hand+Vector2(17,-3),hand+Vector2(10,-3),hand+Vector2(5,4)],steel)
			L(hand+Vector2(8,-7.6),hand+Vector2(17,-9.4),1.2,Color.WHITE)
			L(hand+Vector2(17,-9.4),hand+Vector2(21.6,-4),1.2,Color.WHITE)
	# Head: a sharp snout, round ears (one is notched), whiskers.
	C(Vector2(0,-47),3.6,FUR_SHADE)
	C(Vector2(6,-40),7,FUR)
	C(Vector2(5,-48),3.8,FUR)
	C(Vector2(5.4,-47.6),1.9,Color("e0a0a8"))
	if worn(&"ear",.3,Vector2(5,-50),FUR): P([Vector2(5,-52.6),Vector2(9,-51),Vector2(6,-48.6)],Color("2c3442"))
	P([Vector2(9,-44.6),Vector2(16,-41.6),Vector2(21.4,-38.4),Vector2(17,-35.4),Vector2(9,-34.6)],FUR)
	P([Vector2(10,-36.6),Vector2(19,-36.6),Vector2(15,-34.4),Vector2(9,-34)],FUR_SHADE)
	P([Vector2(5,-44),Vector2(12,-43.4),Vector2(13,-41),Vector2(7,-40.4)],Color("5a6070"))
	_flush()
	DR(Rect2(Vector2(8.6,-43),Vector2(3,2)),Color("ff3a2a"))
	DR(Rect2(Vector2(10.4,-43),Vector2(1,1)),Color.WHITE)
	for k in 3: DL(Vector2(16,-37),Vector2(24,-40+k*3.4),.8,Color(1,1,1,.7))
	if b.state in ["telegraph","attack"]: for k in 2: DP([Vector2(13+k*3,-35.6),Vector2(15+k*3,-35.6),Vector2(14+k*3,-32.4)],Color.WHITE)
	DR(Rect2(Vector2(19,-39),Vector2(2,2)),Color("2a2a30"))
	if spent>.5: DR(Rect2(Vector2(13,-36),Vector2(2,5-panting())),Color("d8606a"))
	breath_puffs(Vector2(18,-35),1.1)
	if b.state=="staggered":
		for i in 3:
			var angle: float=t*6.0+i*TAU/3.0
			DR(Rect2(Vector2(cos(angle)*14,-62+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
	_flush()
	xform(Vector2.ZERO)
