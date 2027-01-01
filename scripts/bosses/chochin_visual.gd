extends PixelFigure
## Lady Chōchin in the ronin's pixel style: a ghost bride in a white wedding kimono and hood, with
## pale-blue shading, long black hair that lashes out like a whip, a glowing orange paper lantern
## in her hand, and a wisp where her feet should be. She floats, bobbing on the air, and flickers in
## and out of sight like a guttering flame; pale-blue ghost-fire drifts up around her.
## Intro: she rises out of the dark as her lantern lights up. Taunt: the lantern held high, her hair
## writhing upward, she shakes with silent laughter. Opening: she sinks to the planks, bowed under
## her hair, her lantern almost out. Colours: res://identity/chochin.tres.
var b
var SILK:=Color("eef2f5")
var SILK_SHADE:=Color("a9c4dc")
var HAIR:=Color("0e0e14")
var FACE:=Color("f2ece6")
var LIPS:=Color("b8202a")
var LANTERN:=Color("ff9a3c")
var OBI:=Color("e8d8d0")
const GOLD:=Color("e0b44a")
const BLOSSOM:=Color("f0b8c4")

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find("chochin"))
	shows_wear=true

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
	# 0..1: how far she has sunk into her opening.
	var spent: float=flow(&"spent",1.0 if owner_winded() else 0.0,8.0)
	flash=1.0 if b.health.immune_left>.06 else 0.0
	# She floats: a slow bob, and in her intro she rises out of the dark.
	var bob: float=lerpf(sin(t*2.0)*4.0,-panting()*2.0,spent)
	var rise: float=0.0
	var alpha: float=flicker(t)
	if intro>=0:
		rise=(1.0-smoothstep(0.0,.6,intro))*46.0
		alpha*=clampf(intro*2.5,0.0,1.0)
	modulate.a=.9 if dying else maxf(alpha,.92*spent)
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
	raise-=spent*.75
	var lift:=Vector2(0,bob+rise)
	xform(lift,(sin(t*1.3)*.05*(1.0-spent)+drift*.12+spent*.24 if not dying else b.clock*.4)*b.facing,Vector2(b.facing,1))
	var head: Vector2=Vector2(5,5)*spent
	# The far sleeve is long enough to touch the water.
	var far: float=sway*.8+sin(t*1.9)*2.0
	P([Vector2(-11,-55),Vector2(-20,-46),Vector2(-24+far*.5,-27),Vector2(-21+far,-12),Vector2(-14+far,-14),Vector2(-9,-34)],SILK_SHADE)
	L(Vector2(-21+far,-12.5),Vector2(-14+far,-14.5),1.8,LIPS)
	# The kimono flows down into torn wisps instead of feet.
	P([Vector2(-14,-58),Vector2(12,-58),Vector2(15,-40),Vector2(18,-20),Vector2(14+sway*.5,-8),Vector2(10+sway*.9,1),Vector2(5+sway*.8,-5),Vector2(-3+sway,9),Vector2(-7+sway*.8,-3),Vector2(-13+sway*.7,2),Vector2(-16,-20)],SILK)
	P([Vector2(-14,-58),Vector2(-4,-58),Vector2(-6,-18),Vector2(-10+sway*.5,-5),Vector2(-16,-20)],SILK_SHADE)
	# Folds, the red robe under it along the front edge, cherry blossom toward the hem.
	for k in 3: L(Vector2(-4+k*5,-34),Vector2(-6+k*7+sway*.6,-7-k*2),1.2,SILK_SHADE)
	L(Vector2(5,-36),Vector2(13+sway*.5,-9),1.8,LIPS)
	for k in 6:
		var at:=Vector2([-9,-2,6,12,1,-7][k]+sway*.3,[-24,-14,-25,-18,-29,-12][k])
		R(Rect2(at-Vector2(2,.8),Vector2(4.6,1.8)),BLOSSOM)
		R(Rect2(at-Vector2(.8,2),Vector2(1.8,4.6)),BLOSSOM)
	# The sash with its cord and the big knot behind, the collar three layers deep.
	P([Vector2(-14,-43),Vector2(-25,-50),Vector2(-28,-39),Vector2(-24,-30),Vector2(-14,-36)],OBI.darkened(.08))
	P([Vector2(-15,-45),Vector2(15,-45),Vector2(15.5,-35),Vector2(-15.5,-35)],OBI)
	for k in 4: L(Vector2(-12+k*7,-44),Vector2(-9+k*7,-36),1.2,GOLD)
	L(Vector2(-15,-40),Vector2(15,-40),1.8,LIPS)
	P([Vector2(-5,-60),Vector2(9,-60),Vector2(2,-46)],LIPS)
	L(Vector2(-6,-60),Vector2(3,-46),2.2,SILK)
	L(Vector2(9,-60),Vector2(0,-46),2.2,SILK)
	# The near sleeve; the hand holds her lantern.
	var hand:=Vector2(18,-36-raise*18)
	if worn(&"sleeve",.6,Vector2(14,-28),SILK):
		P([Vector2(6,-55),Vector2(19,-49-raise*16),hand+Vector2(3,-1),hand+Vector2(-1,7),hand+Vector2(-3,2),hand+Vector2(-6,9),Vector2(8,-36)],SILK)
		L(hand+Vector2(-5,2),hand+Vector2(2,2),2.6,FACE)
	else:
		P([Vector2(6,-55),Vector2(19,-49-raise*16),hand+Vector2(4,-2),hand+Vector2(5,6),hand+Vector2(1+sway*.4,22),hand+Vector2(-9+sway*.4,21),Vector2(8,-34)],SILK)
		L(hand+Vector2(1+sway*.4,21),hand+Vector2(-9+sway*.4,20),1.8,LIPS)
		L(hand+Vector2(-4,4),hand+Vector2(-4+sway*.3,18),1.0,SILK_SHADE)
	C(hand+Vector2(3,1),2.3,FACE)
	# A paper lantern on bamboo ribs, black caps, a red tassel.
	var lantern:=hand+Vector2(4,14)+(Vector2(sin(t*9.0)*3.0,0) if taunting else Vector2.ZERO)
	L(hand,lantern+Vector2(0,-11),1,HAIR.lightened(.15))
	P([lantern+Vector2(-5,-9),lantern+Vector2(5,-9),lantern+Vector2(8,-4),lantern+Vector2(8,5),lantern+Vector2(5,10),lantern+Vector2(-5,10),lantern+Vector2(-8,5),lantern+Vector2(-8,-4)],LANTERN.darkened(.14+spent*.4))
	P([lantern+Vector2(-3,-9),lantern+Vector2(3,-9),lantern+Vector2(5,0),lantern+Vector2(3,10),lantern+Vector2(-3,10),lantern+Vector2(-5,0)],LANTERN.lightened(.3*(1.0-spent)).darkened(spent*.3))
	for k in 4: L(lantern+Vector2(-7.4,-5.4+k*4),lantern+Vector2(7.4,-5.4+k*4),.9,LANTERN.darkened(.45))
	for y in [-12.0,10.0]: R(Rect2(lantern+Vector2(-5,y),Vector2(10,3)),HAIR.lightened(.08))
	strand(lantern+Vector2(0,13),Vector2(sin(t*3.0)*1.5-drift*3.0,9),2.4,LIPS)
	# (Its paper tears in the last part of the fight: the flame looks out.)
	if worn(&"paper",.8,lantern,LANTERN): P([lantern+Vector2(-1,-6),lantern+Vector2(6,-4),lantern+Vector2(3,1),lantern+Vector2(6,6),lantern+Vector2(0,5),lantern+Vector2(-4,0)],Color("3a140a"))
	# Hair: long; in the whip it streams far forward; in the taunt it writhes upward.
	for k in 5:
		var base: Vector2=Vector2(-6+k*2,-66)+head
		var end: Vector2
		if b.state=="attack" and b.action=="hair_whip":
			end=Vector2(60+k*24,-40+k*3+sin(t*20+k)*3)
		elif taunting:
			end=base+Vector2(-12+k*7,-26-sin(t*12+k)*6)
		elif owner_winded():
			# It falls over her face.
			end=base+Vector2(-6+k*5,30+k*3+sin(t*3+k)*1.5)
		elif raise>0:
			end=base+Vector2(-16+k*9,-26-raise*15+absf(k-2)*3+sin(t*10+k)*3)
		else:
			end=base+Vector2(-10-k*2-drift*12.0,26+k*4+sin(t*3+k)*2-absf(drift)*6.0)
		end=base+flow(StringName("hair%d" % k),end-base,34.0 if reach>.4 else 14.0)
		var writhe: float=clampf(raise+reach*.6,0.0,1.0)
		curl(base,end-base,4.4,HAIR,lerpf(1.2,5.0,writhe)*sin(t*(3.0+writhe*4.0)+k*1.3))
		if k%2==0 and writhe<.3: L(base.lerp(end,.15),base.lerp(end,.7),1.0,HAIR.lightened(.28))
	# A pale face in black hair, and over it the white hood of a bride, red inside, with gold at its side.
	C(head+Vector2(-1,-67),8,HAIR)
	C(head+Vector2(2,-66),6,FACE)
	P([head+Vector2(-1,-67),head+Vector2(8,-68.5),head+Vector2(7.8,-62),head+Vector2(4,-58.6),head+Vector2(-1,-60)],FACE)
	P([head+Vector2(-8,-60),head+Vector2(-8,-71),head+Vector2(1,-75),head+Vector2(8.6,-71),head+Vector2(7,-68.8),head+Vector2(1,-69.6),head+Vector2(-1.6,-66),head+Vector2(-2.4,-58)],HAIR)
	if worn(&"hood",.34,head+Vector2(0,-76),SILK):
		# It came off: a lock falls over her face, and the comb hangs loose.
		strand(head+Vector2(4,-72),Vector2(4+sway*.4,17+sin(t*5.0)),3.0,HAIR,-1.6)
		strand(head+Vector2(-6,-72),Vector2(-12-drift*6.0,8+sin(t*4.0)*2),3.4,HAIR,1.5)
		L(head+Vector2(-5,-74),head+Vector2(3,-77),2.4,GOLD)
	else:
		P([head+Vector2(-12,-64),head+Vector2(-12.5,-75),head+Vector2(-5,-81),head+Vector2(8,-79),head+Vector2(13,-73),head+Vector2(12.4,-69.4),head+Vector2(5,-72.4),head+Vector2(-4,-71),head+Vector2(-7.4,-64)],SILK)
		P([head+Vector2(-12,-64),head+Vector2(-12.5,-75),head+Vector2(-7,-79),head+Vector2(-8,-71),head+Vector2(-9,-64)],SILK_SHADE)
		L(head+Vector2(-7,-65),head+Vector2(-3.8,-71),1.5,LIPS)
		L(head+Vector2(-3.8,-71),head+Vector2(12,-69.6),1.5,LIPS)
	C(head+Vector2(-7.6,-69),2.4,GOLD)
	for k in 2: L(head+Vector2(-8.6+k*2,-67),head+Vector2(-9+k*2.6-drift*3.0+sin(t*4.0+k),-60),1.0,GOLD)
	_flush()
	DR(Rect2(head+Vector2(4,-62),Vector2(3,1 if not taunting else 2)),LIPS if not taunting else HAIR)
	if b.state=="telegraph" or b.state=="attack" or intro>=0:
		DR(Rect2(head+Vector2(4,-67),Vector2(3,2)),LANTERN.lightened(.2))
		DR(Rect2(head+Vector2(5,-67),Vector2(1,1)),Color.WHITE)
	else: DL(head+Vector2(3,-65.6),head+Vector2(7.4,-66),1.0,HAIR)
	D(lantern,3,Color(1,.95,.7,1.0-spent*.6))
	breath_puffs(head+Vector2(8,-61),1.1,Color("cfe9ff"))
	_flush()
	xform(Vector2.ZERO)
	var glow: float=.08+(.06 if taunting else 0.0)+(.05*intro if intro>=0 else 0.0)-spent*.05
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
