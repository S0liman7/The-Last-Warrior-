extends PixelFigure
## Kamaitachi in the ronin's pixel style: a white weasel standing on a whirlwind, with curved
## sickle blades for forearms and red eyes. In its dash it becomes a streak of wind.
var b
var FUR:=Color("eef2f6")
var FUR_SHADE:=Color("b8c4d0")
var BLADE:=Color("dfe6ee")
var WIND:=Color(.85,.95,1,.6)

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find(b.profile.id))

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	var dying: bool=b.health.dead
	flash=1.0 if b.health.immune_left>.06 else 0.0
	modulate.a=1.0
	var t: float=b.age
	var dashing: bool=b.state=="attack" and b.action=="whirl_dash"
	# The whirlwind it rides.
	for k in 3:
		var r: float=12+k*6
		draw_arc(Vector2(0,-6-k*4),r,t*14+k,t*14+k+3.6,12,Color(WIND,.55-k*.12),2)
	if dashing:
		for k in 5: draw_line(Vector2(-b.facing*(20+k*14),-36+k*7),Vector2(-b.facing*(60+k*20),-36+k*7),Color(1,1,1,.45-k*.07),2)
	# It arcs back before it goes, and its tail follows a moment late.
	var tip_over: float=flow(&"tip",.38 if dashing else -.14 if b.state=="telegraph" else clampf(b.velocity.x*b.facing/1800.0,-.14,.16))
	xform(taunt_hop(),tip_over*b.facing,Vector2(b.facing,1))
	var raise: float=flow(&"raise",1.0 if b.state=="telegraph" else -.35 if b.state=="attack" else 0.0)
	var tail: float=flow(&"tail",clampf(b.velocity.x*b.facing/900.0,-1.0,1.0),6.0)
	var cut: float=sin(t*30) if b.state=="attack" and b.action=="triple_cut" else 0.0
	# A long, low body with a bushy tail.
	P([Vector2(-22,-14),Vector2(-34-absf(tail)*8.0,-26+sin(t*5)*3+tail*8.0),Vector2(-28-absf(tail)*6.0,-30+tail*8.0),Vector2(-14,-22)],FUR_SHADE)
	P([Vector2(-14,-12),Vector2(8,-12),Vector2(10,-34),Vector2(-8,-32)],FUR)
	P([Vector2(-14,-12),Vector2(-6,-12),Vector2(-4,-32),Vector2(-8,-32)],FUR_SHADE)
	# Sickle forearms.
	for side in [0,1]:
		var shoulder:=Vector2(4-side*6,-28)
		var hand:=shoulder+Vector2(12+cut*6,-6-raise*12+side*8)
		L(shoulder,hand,3,FUR_SHADE if side else FUR)
		P([hand,hand+Vector2(16,-10),hand+Vector2(20,2),hand+Vector2(6,4)],BLADE)
	# Head: pointed snout and round ears.
	C(Vector2(6,-40),7,FUR)
	P([Vector2(10,-42),Vector2(20,-38),Vector2(10,-35)],FUR)
	C(Vector2(2,-48),3,FUR_SHADE)
	_flush()
	DR(Rect2(Vector2(9,-42),Vector2(2,2)),Color("ff3a2a"))
	DR(Rect2(Vector2(19,-39),Vector2(2,2)),Color("2a2a30"))
	if b.state=="staggered":
		for i in 3:
			var angle: float=t*6.0+i*TAU/3.0
			DR(Rect2(Vector2(cos(angle)*14,-62+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
	_flush()
	xform(Vector2.ZERO)
