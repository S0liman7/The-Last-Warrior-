extends PixelFigure
## Lady Chōchin in the ronin's pixel style: a ghost bride in a white wedding kimono and hood, with
## pale-blue shading, long black hair that lashes out like a whip, a glowing orange paper lantern
## in her hand, and a wisp where her feet should be. She floats, bobbing on the air, and flickers in
## and out of sight like a guttering flame; pale-blue ghost-fire drifts up around her.
## Intro: she rises out of the dark as her lantern lights up. Taunt: the lantern held high, her hair
## writhing upward, she shakes with silent laughter. Colours: res://identity/chochin.tres.
var b
var SILK:=Color("eef2f5")
var SILK_SHADE:=Color("a9c4dc")
var HAIR:=Color("0e0e14")
var FACE:=Color("f2ece6")
var LIPS:=Color("b8202a")
var LANTERN:=Color("ff9a3c")
var OBI:=Color("e8d8d0")

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find("chochin"))

func derive_colours() -> void:
	OBI=SILK.lerp(LIPS,.1)

func _process(_delta: float) -> void:
	queue_redraw()

## Opacity of a guttering flame: a soft shimmer with a deep dip now and then.
func flicker(t: float) -> float:
	var alpha: float=.84+.08*sin(t*13.0)+.05*sin(t*37.0)
	var dip: float=fposmod(t*.62,1.0)
	if dip<.05: alpha=.3+dip*6.0
	return clampf(alpha,0.0,1.0)

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	if b.vanished: return
	var dying: bool=b.health.dead
	var t: float=b.age
	var intro: float=owner_intro()
	var taunting: bool=owner_taunting()
	flash=1.0 if b.health.immune_left>.06 else 0.0
	# She floats: a slow bob, and in her intro she rises out of the dark.
	var bob: float=sin(t*2.0)*4.0
	var rise: float=0.0
	var alpha: float=flicker(t)
	if intro>=0:
		rise=(1.0-smoothstep(0.0,.6,intro))*46.0
		alpha*=clampf(intro*2.5,0.0,1.0)
	modulate.a=.9 if dying else alpha
	if not dying: _wisps(t,1.0 if intro<0 else intro)
	var sway: float=sin(t*2.2)*3
	var reach: float=0.0
	var raise: float=0.0
	match b.state:
		"telegraph":
			if b.action=="hair_whip": raise=1.0
			if b.action=="lantern_burst": raise=.6
		"attack":
			if b.action=="hair_whip": reach=1.0
	if taunting:
		raise=1.2
		sway=sin(t*30.0)*2.0
	# She drifts: her body trails behind the way she floats, and nothing about her starts at once.
	reach=flow(&"reach",reach,24.0)
	raise=flow(&"raise",raise)
	var drift: float=flow(&"drift",clampf(b.velocity.x*b.facing/420.0,-1.0,1.3),7.0)
	sway-=drift*9.0
	var lift:=Vector2(0,bob+rise)
	xform(lift,(sin(t*1.3)*.05+drift*.12 if not dying else b.clock*.4)*b.facing,Vector2(b.facing,1))
	# The kimono flows down into a wisp instead of feet.
	P([Vector2(-14,-58),Vector2(12,-58),Vector2(18,-20),Vector2(8+sway,-4),Vector2(-4+sway,8),Vector2(-16,-20)],SILK)
	P([Vector2(-14,-58),Vector2(-4,-58),Vector2(-6,-18),Vector2(-16,-20)],SILK_SHADE)
	R(Rect2(Vector2(-14,-42),Vector2(28,5)),OBI)
	R(Rect2(Vector2(-3,-42),Vector2(6,5)),LIPS)
	# Sleeves; one hand holds her lantern.
	var hand:=Vector2(18,-36-raise*18)
	P([Vector2(6,-54),Vector2(20,-48-raise*16),hand+Vector2(4,6),Vector2(10,-34)],SILK)
	var lantern:=hand+Vector2(4,14)+(Vector2(sin(t*9.0)*3.0,0) if taunting else Vector2.ZERO)
	L(hand,lantern+Vector2(0,-8),1,HAIR.lightened(.15))
	R(Rect2(lantern+Vector2(-7,-8),Vector2(14,16)),LANTERN.darkened(.2))
	R(Rect2(lantern+Vector2(-4,-8),Vector2(8,16)),LANTERN.lightened(.25))
	# Hair: long; in the whip it streams far forward; in the taunt it writhes upward.
	for k in 5:
		var base:=Vector2(-6+k*2,-66)
		var end: Vector2
		if b.state=="attack" and b.action=="hair_whip":
			end=Vector2(60+k*24,-40+k*3+sin(t*20+k)*3)
		elif taunting:
			end=base+Vector2(-12+k*7,-26-sin(t*12+k)*6)
		elif raise>0:
			end=base+Vector2(-10+k*8,-20-raise*12+sin(t*10+k)*3)
		else:
			end=base+Vector2(-10-k*2-drift*12.0,26+k*4+sin(t*3+k)*2-absf(drift)*6.0)
		end=base+flow(StringName("hair%d" % k),end-base,34.0 if reach>.4 else 14.0)
		L(base,end,3,HAIR)
	# Hooded head (tsunokakushi) and a pale face behind the hair.
	C(Vector2(0,-68),9,SILK)
	R(Rect2(Vector2(-10,-76),Vector2(20,6)),SILK)
	C(Vector2(2,-66),6,FACE)
	R(Rect2(Vector2(-4,-70),Vector2(9,10)),HAIR)
	_flush()
	DR(Rect2(Vector2(4,-62),Vector2(3,1 if not taunting else 2)),LIPS if not taunting else HAIR)
	if b.state=="telegraph" or b.state=="attack" or intro>=0:
		DR(Rect2(Vector2(5,-67),Vector2(2,2)),LANTERN.lightened(.2))
	D(lantern,3,Color(1,.95,.7))
	_flush()
	xform(Vector2.ZERO)
	var glow: float=.08+(.06 if taunting else 0.0)+(.05*intro if intro>=0 else 0.0)
	draw_circle(lantern*Vector2(b.facing,1)+lift,26,Color(LANTERN.r,LANTERN.g,LANTERN.b,glow))
	if b.state=="staggered":
		for i in 3:
			var angle: float=b.age*6.0+i*TAU/3.0
			draw_rect(Rect2(Vector2(cos(angle)*16,-92+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))

## Pale-blue ghost-fire drifting up around her.
func _wisps(t: float,strength: float) -> void:
	var colour: Color=identity.vfx if identity!=null else Color("9fd3ff")
	for k in 5:
		var up: float=fposmod(t*.45+k*.2,1.0)
		var at:=Vector2(sin(k*1.9+t*1.3)*22,-20-up*70)
		draw_circle(at,2.6*(1.0-up)+1.0,Color(colour.r,colour.g,colour.b,.55*(1.0-up)*strength))
