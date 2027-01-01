extends PixelFigure
## Yukiko in the ronin's pixel style: an onna-musha in ice-blue and silver lacquered armour, a
## long white tail of hair, and a naginata. While her ice armour holds, frost plates cover her
## shoulders and chest; when an Iaido Strike shatters it, the plates are gone and the dark
## under-armour shows until it grows back. Snowflakes drift around her, frost spreads on the floor
## where she walks and slowly fades, and her naginata spins are wide, trailing arcs of ice and
## afterimages. Intro: she twirls the naginata overhead in a swirl of snow. Taunt: one more twirl,
## then the blade levelled at the ronin. Opening: she plants the shaft and leans on it, her breath
## white in the cold. Colours: res://identity/yukiko.tres.
var b
var ARMOUR:=Color("dfe9f2")
var ARMOUR_SHADE:=Color("9fb4c8")
var UNDER:=Color("2e3550")
var ICE:=Color("8fd3f7")
var HAIR:=Color("f4f7fb")
var SKIN:=Color("e8c4a8")
var SHAFT:=Color("4a3a30")
var BLADE:=Color("e8f6ff")
var BOOT:=Color("2a2430")
## Frost marks on the floor: {at (global position), life, seed}.
var frost: Array=[]
const FROST_LIFE: float=2.6
const FROST_SPACING: float=12.0
var _last_frost:=Vector2(INF,INF)

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find("yukiko"))
	shows_wear=true

func derive_colours() -> void:
	SHAFT=UNDER.lightened(.1)
	BLADE=ICE.lightened(.6)
	BOOT=UNDER.darkened(.25)

func _process(delta: float) -> void:
	_update_frost(delta)
	queue_redraw()

func _update_frost(delta: float) -> void:
	for mark in frost: mark.life-=delta
	frost=frost.filter(func(mark: Dictionary) -> bool: return mark.life>0)
	if not is_instance_valid(b) or not b.is_node_ready() or b.health.dead: return
	if b.is_on_floor() and absf(b.velocity.x)>20 and b.global_position.distance_to(_last_frost)>=FROST_SPACING:
		frost.append({"at":b.global_position,"life":FROST_LIFE,"seed":int(absf(b.global_position.x))})
		_last_frost=b.global_position
		while frost.size()>48: frost.pop_front()

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	var dying: bool=b.health.dead
	_draw_frost()
	draw_colored_polygon(PackedVector2Array([Vector2(-26,0),Vector2(-16,-3),Vector2(16,-3),Vector2(26,0),Vector2(16,3),Vector2(-16,3)]),Color(0,0,0,.4))
	flash=1.0 if b.health.immune_left>.06 else 0.0
	modulate.a=1.0
	var t: float=b.age
	var intro: float=owner_intro()
	var taunting: bool=owner_taunting()
	var winded: bool=owner_winded()
	var crouch: float=0.0
	var lean: float=0.0
	var pole: float=-1.2
	var spin: bool=false
	var spin_rate: float=22.0
	var breath: bool=false
	var raised: bool=false
	match b.state:
		"telegraph":
			match b.action:
				"spin": pole=2.8; crouch=4.0
				"ice_spikes": pole=-2.2; raised=true
				"frost_breath": lean=.12; breath=true
				"blizzard","pillars": raised=true; pole=-1.6
				"naginata_rain": pole=-1.57; raised=true
		"attack":
			match b.action:
				"spin": spin=true
				"ice_spikes": pole=.9; lean=.2; crouch=8.0
				"frost_breath": lean=.18; breath=true
				"blizzard","pillars","naginata_rain": raised=true; pole=-1.57
		"staggered":
			crouch=14.0
			lean=-.12
			pole=.4
	if intro>=0:
		# The intro: the naginata twirled overhead.
		spin=true
		spin_rate=11.0
		raised=true
	elif taunting:
		if b.taunt_left>(identity.taunt_seconds if identity!=null else 1.2)*.45:
			spin=true
			spin_rate=14.0
		else:
			# The blade levelled at the ronin.
			pole=-.05
			lean=-.05
	elif winded:
		crouch=11.0-panting()*2.0
		lean=.2
		pole=-1.62
	if dying:
		crouch=minf(18.0,b.clock*20)
		lean=.25
		pole=.6
		spin=false
	# A spinning attack leaves afterimages of the whole figure.
	ghosting=spin and b.state=="attack"
	if not dying: lean+=clampf(b.velocity.x*b.facing/2600.0,-.1,.12)
	lean=flow(&"lean",lean)
	crouch=flow(&"crouch",crouch)
	pole=flow(&"pole",pole)
	xform(Vector2.ZERO,lean*b.facing,Vector2(b.facing,1))
	var hip:=Vector2(0,-28+crouch+stride_bob(1.8))
	var shoulder:=hip+Vector2(2,-20)
	var head:=shoulder+Vector2(1,-10)
	# The white tail of hair streams behind her, harder in the blizzard.
	var wind: float=10.0 if b.action=="blizzard" and b.state=="attack" else 0.0
	for k in 3: strand(head+Vector2(-4,-4+k*2.4),Vector2(-24-wind-k*2,9+k*3+sin(t*4-k*.7)*3),5.6-k,HAIR if k!=1 else HAIR.darkened(.16),2.4-k*1.4)
	# Wide trousers with deep folds and frost along the hem.
	var far_foot: Vector2=level(Vector2(-10,-2)+foot_step(PI,4.0,.8),lean)
	var near_foot: Vector2=level(Vector2(10,-2)+foot_step(0.0,4.0,.8),lean)
	var left: float=minf(near_foot.x,far_foot.x)-3
	var right: float=maxf(near_foot.x,far_foot.x)+3
	P([hip+Vector2(-9,0),hip+Vector2(9,0),Vector2(right,-2),Vector2(left,-2)],UNDER)
	for k in 5: L(hip+Vector2(-7+k*3.5,2),Vector2(lerpf(left,right,(k+.5)/5.0),-3),1.3,UNDER.lightened(.17) if k%2 else UNDER.darkened(.3))
	L(Vector2(left,-3),Vector2(right,-3),1.8,ICE.darkened(.12))
	for foot: Vector2 in [far_foot,near_foot]:
		P([foot+Vector2(-4,2),foot+Vector2(-3,-2),foot+Vector2(2,-2),foot+Vector2(6,1),foot+Vector2(6,2)],BOOT)
		L(foot+Vector2(-1,-2),foot+Vector2(2,1),1.0,HAIR.darkened(.1))
	# Plates laced in blue: three hang from her belt, four rows cover her chest.
	var swing: float=flow(&"skirt",clampf(-b.velocity.x*b.facing*.012,-2.5,2.5)+sin(t*2.0)*.5,8.0)
	for k in 3: lamellar(hip+Vector2(-12+k*8,-2),hip+Vector2(-4.4+k*8,-2),hip+Vector2(-4+k*8.4+swing,10),hip+Vector2(-13+k*8.4+swing,10),3,3,ARMOUR_SHADE if k==0 else ARMOUR.darkened(.07),ICE.darkened(.25))
	if b.armored: lamellar(shoulder+Vector2(-9,1),shoulder+Vector2(9,1),hip+Vector2(9,-3),hip+Vector2(-9,-3),4,4,ARMOUR,ICE.darkened(.2))
	else:
		# The dark cloth under it, bound with white strips.
		P([hip+Vector2(-9,-2),hip+Vector2(9,-2),shoulder+Vector2(9,2),shoulder+Vector2(-9,2)],UNDER)
		for k in 3: L(shoulder+Vector2(-8,5+k*4),shoulder+Vector2(8,3+k*4),1.8,HAIR.darkened(.12))
	P([hip+Vector2(-10,-4),hip+Vector2(10,-4),hip+Vector2(10,-1),hip+Vector2(-10,-1)],ICE.darkened(.35))
	strand(hip+Vector2(-7,-2),Vector2(-8+swing,12),3.0,ICE.darkened(.35),1.0)
	# The collar of a snow fox.
	P([shoulder+Vector2(-11,2),shoulder+Vector2(-9,-4),shoulder+Vector2(-5,-3),shoulder+Vector2(-1,-6),shoulder+Vector2(4,-3),shoulder+Vector2(9,-4),shoulder+Vector2(11,2),shoulder+Vector2(7,4),shoulder+Vector2(4,1),shoulder+Vector2(0,6),shoulder+Vector2(-4,2),shoulder+Vector2(-7,5)],HAIR)
	if b.armored:
		# Frost plates: pale ice over the shoulders and chest, in facets.
		for side: float in [-1.0,1.0]:
			var at: Vector2=shoulder+Vector2(side*9.5,2)
			P([at+Vector2(-5,6),at+Vector2(-6,-3),at+Vector2(-2,-9),at+Vector2(1,-5),at+Vector2(5,-8),at+Vector2(6,1),at+Vector2(4,7)],ICE)
			P([at+Vector2(-5,-2),at+Vector2(-2,-8),at+Vector2(-1,0),at+Vector2(-3,5)],ICE.lightened(.45))
		P([shoulder+Vector2(-6,5),shoulder+Vector2(0,3),shoulder+Vector2(6,5),hip+Vector2(0,-5)],ICE)
		P([shoulder+Vector2(-5,5),shoulder+Vector2(0,4),hip+Vector2(-.4,-7)],ICE.lightened(.4))
	else:
		lamellar(shoulder+Vector2(5,-2),shoulder+Vector2(13,-1),shoulder+Vector2(14,7),shoulder+Vector2(5,6),2,3,ARMOUR_SHADE,ICE.darkened(.3))
		if not worn(&"plate",.5,shoulder+Vector2(-9,2),ARMOUR): lamellar(shoulder+Vector2(-13,-1),shoulder+Vector2(-5,-2),shoulder+Vector2(-5,6),shoulder+Vector2(-14,7),2,3,ARMOUR_SHADE.darkened(.15),ICE.darkened(.4))
	# Arms and the naginata.
	var hand: Vector2=shoulder+Vector2(4,3)+Vector2.from_angle(pole+.9)*8
	hand=hand.lerp(shoulder+Vector2(4,-14),flow(&"raised",1.0 if raised else 0.0))
	hand=hand.lerp(shoulder+Vector2(14,9),flow(&"planted",1.0 if winded else 0.0))
	var dir:=Vector2.from_angle(pole)
	var pivot: Vector2=shoulder+Vector2(4,6) if not raised else hand
	var angle: float=t*spin_rate
	if spin:
		dir=Vector2.from_angle(angle)
		hand=pivot
	elif b.state=="attack": blur(&"blade",hand,pole,58.0,Color(ICE.lightened(.4),.3))
	L(shoulder+Vector2(-3,2),hand+Vector2(-2,2),4.4,UNDER)
	var edge: Vector2=dir.orthogonal()
	# The long shaft: lacquer, two silver rings, a tassel under the curved blade.
	L(hand-dir*26,hand+dir*40,3,SHAFT)
	L(hand-dir*25-edge*.7,hand+dir*38-edge*.7,1.0,SHAFT.lightened(.3))
	for at: float in [-26.0,32.0,37.0]: L(hand+dir*at,hand+dir*(at+2.4),4.4,ARMOUR_SHADE)
	strand(hand+dir*36,Vector2(-4*signf(dir.x+.01),10+sin(t*5.0)*2),3.0,ICE,1.4)
	P([hand+dir*40+edge*2.6,hand+dir*50+edge*3.4,hand+dir*58+edge*6,hand+dir*53-edge*.6,hand+dir*40-edge*2.2],BLADE)
	L(hand+dir*41+edge*2.2,hand+dir*57+edge*5.4,1.1,Color.WHITE)
	# The near arm: a wide sleeve, a guard laced on the forearm.
	var elbow: Vector2=(shoulder+Vector2(4,2)).lerp(hand,.52)+Vector2(-1,1.5)
	L(shoulder+Vector2(4,2),elbow,6,UNDER.lightened(.1))
	L(elbow,hand,4.6,ARMOUR_SHADE)
	for k in 2: L(elbow.lerp(hand,.25+k*.35)+Vector2(-1,-2),elbow.lerp(hand,.4+k*.35)+Vector2(1,2),1.0,UNDER)
	C(hand,2.6,SKIN)
	# Head: a lacquered helmet with a frost crest over a pale face.
	C(head,6.5,SKIN)
	P([head+Vector2(-2,0),head+Vector2(7,-2),head+Vector2(7.4,2),head+Vector2(4,7),head+Vector2(-1,6)],SKIN)
	P([head+Vector2(-7,-4),head+Vector2(-1,-5),head+Vector2(-2,1),head+Vector2(-3,9),head+Vector2(-7,7)],HAIR)
	if worn(&"helm",.66,head+Vector2(0,-8),ARMOUR):
		# The helmet is gone: her hair is white to the roots, held by a band.
		P([head+Vector2(-8,0),head+Vector2(-7,-7),head+Vector2(-1,-10),head+Vector2(5,-8),head+Vector2(8,-3),head+Vector2(2,-4),head+Vector2(-3,-2)],HAIR)
		L(head+Vector2(-7,-3.6),head+Vector2(7.4,-4),2.2,ICE.darkened(.2))
		for k in 2: strand(head+Vector2(-7,-4),Vector2(-10-wind*.6,2+k*5+sin(t*6+k)*2),2.2,ICE.darkened(.2+k*.15),1.0)
		strand(head+Vector2(5,-7),Vector2(4,11+sin(t*4)),2.2,HAIR,-1.0)
	else:
		for k in 3: P([head+Vector2(-3,-2+k*2.6),head+Vector2(-8.6-k*1.2,-2+k*2.6),head+Vector2(-9.6-k*1.2,1+k*2.6),head+Vector2(-3.4,1+k*2.6)],ARMOUR_SHADE if k%2==0 else ARMOUR_SHADE.darkened(.25))
		P([head+Vector2(-8.4,-1.6),head+Vector2(-7.6,-6.4),head+Vector2(-3,-10),head+Vector2(3,-10),head+Vector2(7.4,-6.4),head+Vector2(9.4,-2)],ARMOUR)
		for k in 3: L(head+Vector2(-4.6+k*4.4,-2.4),head+Vector2(-1.6+k*1.8,-9.6),1.0,ARMOUR_SHADE)
		L(head+Vector2(-8,-2.2),head+Vector2(10,-2.6),1.8,ICE.darkened(.3))
		# Two horns of clear ice; the front one breaks first.
		P([head+Vector2(-2,-9),head+Vector2(-5,-14),head+Vector2(-9,-19),head+Vector2(-4,-16),head+Vector2(1,-10)],ICE)
		L(head+Vector2(-1,-9.6),head+Vector2(-7,-17),1.1,Color.WHITE)
		if worn(&"crest",.33,head+Vector2(7,-14),ICE): P([head+Vector2(2,-9),head+Vector2(4.4,-13),head+Vector2(5,-10.6),head+Vector2(7,-11),head+Vector2(5.4,-8.4)],ICE)
		else:
			P([head+Vector2(2,-9),head+Vector2(7,-13),head+Vector2(12,-19),head+Vector2(9,-12),head+Vector2(5.4,-8.4)],ICE)
			L(head+Vector2(3,-9.4),head+Vector2(10,-16.6),1.1,Color.WHITE)
	_flush()
	DR(Rect2(head+Vector2(3,-1),Vector2(3,1)),ICE.lightened(.2) if b.state=="telegraph" else UNDER)
	DR(Rect2(head+Vector2(4.4,3.4),Vector2(2,1)),Color("b8606a"))
	breath_puffs(head+Vector2(6,2),1.5,Color("eaf7ff"))
	if breath:
		for k in 8:
			var along: float=fposmod(t*2.5+k*.13,1.0)
			DR(Rect2(head+Vector2(8+along*60,2+sin(k*3.1+t*4)*along*12),Vector2(3,3)),Color(.86,.96,1,.8*(1-along)))
	if b.state=="telegraph":
		var tip: Vector2=hand+dir*58
		DR(Rect2(tip-Vector2(4,0),Vector2(9,1)),Color("ffffff"))
		DR(Rect2(tip-Vector2(0,4),Vector2(1,9)),Color("ffffff"))
	if not b.armored and not dying:
		# Shards of the broken armour glitter as they regrow.
		for k in 4:
			var spark: float=fposmod(t*1.7+k*.25,1.0)
			DR(Rect2(shoulder+Vector2(-12+k*8,-4-spark*16),Vector2(2,2)),Color(.8,.95,1,1.0-spark))
	_flush()
	if spin:
		# Wide spins: arcs of ice follow the blade around her.
		var trail: Color=signature()
		for k in 3:
			var radius: float=58.0+k*5.0
			draw_arc(pivot,radius,angle-1.5+k*.2,angle,18,Color(trail.r,trail.g,trail.b,.5-k*.14),3.0-k)
	xform(Vector2.ZERO)
	_snow(t,1.0 if intro>=0 or (taunting and spin) else .4)
	if b.state=="staggered":
		for i in 3:
			var a: float=b.age*6.0+i*TAU/3.0
			draw_rect(Rect2(Vector2(cos(a)*16,-82+sin(a)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))

## Frost left on the floor where she walked, fading away.
func _draw_frost() -> void:
	for mark in frost:
		var fade: float=clampf(mark.life/FROST_LIFE,0.0,1.0)
		var at: Vector2=mark.at-global_position
		var width: float=8.0+float(mark.seed%5)
		draw_rect(Rect2(at+Vector2(-width*.5,-1),Vector2(width,2)),Color(ICE.r,ICE.g,ICE.b,.6*fade))
		draw_rect(Rect2(at+Vector2(-width*.3,-2),Vector2(width*.6,1)),Color(1,1,1,.5*fade))

## Snowflakes drifting down around her; `amount` 0..1.
func _snow(t: float,amount: float) -> void:
	var colour: Color=identity.vfx if identity!=null else Color.WHITE
	for k in int(8+amount*10):
		var fall: float=fposmod(t*.35+k*.093,1.0)
		var x: float=sin(k*3.7)*70+sin(t*1.5+k)*6
		var y: float=-130+fall*134
		var alpha: float=.85*sin(fall*PI)
		if k%3==0:
			draw_rect(Rect2(Vector2(x-1,y),Vector2(3,1)),Color(colour,alpha))
			draw_rect(Rect2(Vector2(x,y-1),Vector2(1,3)),Color(colour,alpha))
		else:
			draw_rect(Rect2(Vector2(x,y),Vector2(1,1)),Color(colour,alpha))
