extends PixelFigure
## Lord Kurogane in the ronin's pixel style. Phase 1: black lacquered armour laced in gold, a horned
## kabuto with a gold crest and a steel katana; between attacks he mirrors the ronin's own stance
## (sheathed with a hand on the hilt, blade low, guard raised, the iai crouch). Phase 2: the katana
## bursts into flame and embers rise from his shoulders (flame-orange signature). Phase 3: the
## akuma tears free, a larger demon-red form with horns and burning eyes, and fights wild: jerky,
## heaving, never still. Intro: he mirrors the ronin, hand on the hilt. Taunt: the blade levelled at
## the ronin; the demon roars with its arms spread instead. Opening: bent over, the blade's point on
## the ground; even the demon holds still. Colours: res://identity/kurogane.tres.
var b
var LACQUER:=Color("1e1a22")
var LACQUER_LIGHT:=Color("3a3240")
var GOLD:=Color("e0b24a")
var SKIN:=Color("caa07e")
var DEMON:=Color("b02a22")
var STEEL:=Color("dfe3ea")
var LACING:=Color("a8822f")
var DEMON_DARK:=Color("6e1612")
var HIDE:=Color("120e12")
var GRIP:=Color("3a2a22")
var HORN:=Color("e9e1cf")
var CLOAK:=Color("7a1a1c")

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find("kurogane"))
	shows_wear=true

func derive_colours() -> void:
	LACING=GOLD.darkened(.28)
	DEMON_DARK=DEMON.darkened(.4)
	HIDE=LACQUER.darkened(.4)
	GRIP=LACQUER_LIGHT.lerp(DEMON_DARK,.3)

func _process(_delta: float) -> void:
	queue_redraw()

## Phase 1: the ronin's stance, copied. Returns the pose values for this frame.
func mirror_stance() -> Dictionary:
	var stance: Dictionary={"sheathed":false,"blade":.78,"reach":10.0,"crouch":0.0,"lean":.04,"copied":"idle"}
	var ronin=b.player if b.get("player")!=null and is_instance_valid(b.player) else get_tree().get_first_node_in_group("player")
	if not is_instance_valid(ronin) or ronin.get("fsm")==null or ronin.fsm==null: return stance
	var ronin_state: String=ronin.fsm.state_name
	if ronin_state=="HeavyAttack":
		stance={"sheathed":true,"blade":.78,"reach":10.0,"crouch":8.0,"lean":.25,"copied":"iai"}
	elif ronin_state=="Parry":
		stance={"sheathed":false,"blade":-1.3,"reach":12.0,"crouch":2.0,"lean":-.04,"copied":"guard"}
	elif ronin_state in ["Jump","Fall","WallSlide"]:
		stance={"sheathed":false,"blade":-2.2,"reach":9.0,"crouch":0.0,"lean":0.0,"copied":"raised"}
	elif ronin_state in ["Run","Dash"]:
		stance={"sheathed":ronin.visual.get("sheathed")==true,"blade":2.55,"reach":10.0,"crouch":1.0,"lean":.18,"copied":"low"}
	elif ronin.visual.get("sheathed")==true:
		stance={"sheathed":true,"blade":.78,"reach":10.0,"crouch":1.0,"lean":0.0,"copied":"sheathed"}
	return stance

## What he shows right now: "mirror:<stance>", "wild", "taunt", "winded" or "" (read by the tests).
var showing: String=""

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	var dying: bool=b.health.dead
	var demon: bool=b.akuma
	var size: float=1.3 if demon else 1.0
	var w: float=28.0*size
	draw_colored_polygon(PackedVector2Array([Vector2(-w,0),Vector2(-w*.65,-3),Vector2(w*.65,-3),Vector2(w,0),Vector2(w*.65,3),Vector2(-w*.65,3)]),Color(0,0,0,.45))
	flash=1.0 if b.health.immune_left>.06 else 0.0
	modulate.a=1.0
	var t: float=b.age
	var intro: float=owner_intro()
	var taunting: bool=owner_taunting()
	var winded: bool=owner_winded()
	if demon and not dying:
		# The akuma's aura: dark smoke and embers rising around him.
		for k in 10:
			var rise: float=fposmod(t*.9+k*.1,1.0)
			var x: float=sin(k*2.7+t)*26
			draw_circle(Vector2(x,-20-rise*110),9*(1-rise)+3,Color(.12,.02,.04,.35*(1-rise)))
			draw_rect(Rect2(Vector2(x*.7,-30-rise*120),Vector2(2,2)),Color(signature(2).lightened(.3),1-rise))
	var crouch: float=0.0
	var lean: float=0.0
	var blade: float=.6
	var reach: float=10.0
	var sheathed: bool=false
	var roar: bool=false
	showing=""
	match b.state:
		"telegraph":
			match b.action:
				"combo","flame_combo","flurry": blade=-2.3; reach=8.0
				"dash_cut": crouch=8.0; lean=.2; blade=2.7
				"iaido","desperation": crouch=10.0; lean=.15; sheathed=true
				"guard": blade=-.1; reach=14.0
				"fire_wave","collapse": blade=-1.6; reach=10.0
				"debris": blade=-1.9
		"attack":
			match b.action:
				"combo","flame_combo":
					var swings: Array=[.5,-1.9,.2]
					blade=swings[clampi(b.cut_index-1,0,2)]
					reach=16.0
					lean=.1
				"dash_cut","iaido": crouch=6.0; lean=.3; blade=-.05; reach=17.0
				"guard": blade=-.1; reach=14.0
				"flurry": blade=sin(t*40)*1.6; reach=16.0; lean=.12
				"fire_wave","collapse": blade=1.45; reach=12.0; crouch=10.0
				"desperation": blade=-.05; reach=18.0; lean=.35
				"debris": blade=-1.6
		"staggered":
			crouch=14.0
			lean=-.12
			blade=1.2
		"phase_shift":
			blade=-1.57
			reach=6.0
	if taunting:
		showing="taunt"
		if demon:
			# The demon roars, arms spread.
			roar=true
			blade=-2.6
			reach=16.0
			lean=-.14
		else:
			# The blade levelled at the ronin.
			blade=0.0
			reach=18.0
			lean=-.03
	elif winded:
		showing="winded"
		crouch=11.0-panting()*2.4
		lean=.22
		blade=1.0
	elif not demon and not b.flame and (intro>=0 or b.state in ["idle","recover"]):
		var stance: Dictionary=mirror_stance()
		sheathed=stance.sheathed
		blade=stance.blade
		reach=stance.reach
		crouch=stance.crouch
		lean=stance.lean
		showing="mirror:"+str(stance.copied)
	if demon and not dying and not winded and b.state in ["idle","recover","telegraph"]:
		# Wild: the demon never holds still.
		showing="wild" if showing.is_empty() else showing
		lean+=sin(t*23.0)*.07+sin(t*41.0)*.04
		blade+=sin(t*17.0)*.45
		crouch+=absf(sin(t*9.0))*3.0
	if dying:
		crouch=minf(26.0,b.clock*18)
		lean=.15
		blade=1.4
		sheathed=false
	# Every pose flows into the next; the demon's jerks are too quick for that and stay sharp.
	if not dying: lean+=clampf(b.velocity.x*b.facing/2600.0,-.1,.12)
	var quick: float=60.0 if demon else 0.0
	lean=flow(&"lean",lean,quick)
	crouch=flow(&"crouch",crouch,quick)
	blade=flow(&"blade_angle",blade,quick if b.action!="flurry" else 60.0)
	reach=flow(&"reach",reach,quick)
	xform(Vector2.ZERO,lean*b.facing,Vector2(b.facing*size,size))
	var hip:=Vector2(0,-30+crouch/size+stride_bob(2.2))
	var shoulder:=hip+Vector2(2,-22)
	var head:=shoulder+Vector2(1,-10)+(Vector2(-3,-2) if roar else Vector2.ZERO)
	var far_foot: Vector2=level(Vector2(-10,-2)+foot_step(PI,5.0),lean)
	var near_foot: Vector2=level(Vector2(11,-2)+foot_step(0.0,5.0),lean)
	var body: Color=DEMON if demon else LACQUER
	if not demon:
		# The war cloak behind him, torn at the hem. Half of it is gone before the fire comes.
		var blow: float=flow(&"cloak",clampf(-b.velocity.x*b.facing*.03,-9.0,14.0)+sin(t*2.3)*1.6,6.0)
		var low: float=-20.0 if worn(&"cloak",.28,shoulder+Vector2(-14,16),CLOAK) else -4.0
		P([shoulder+Vector2(-10,-3),shoulder+Vector2(2,-3),hip+Vector2(-3,5),Vector2(-9+blow*-.5,low-4),Vector2(-13-blow*.7,low+3),Vector2(-17-blow*.9,low-5),Vector2(-22-blow,low+2),Vector2(-22-blow*.9,low-12),shoulder+Vector2(-17-blow*.2,12)],CLOAK)
		for k in 2: L(shoulder+Vector2(-9+k*4,4),Vector2(-18+k*6-blow*.8,low-6),1.3,CLOAK.darkened(.4))
		if not sheathed:
			# The scabbard at his hip.
			L(hip+Vector2(3,-4),hip+Vector2(-20,5),3.4,HIDE.lightened(.14))
			L(hip+Vector2(-17,4),hip+Vector2(-20,5),3.6,GOLD)
	# Legs in splinted greaves, a gold cap on each knee; the demon's are bare, with claws.
	for which: Array in [[hip+Vector2(-4,0),far_foot,2.0,.25],[hip+Vector2(4,0),near_foot,3.0,0.0]]:
		leg(which[0],which[1],7 if demon else 6,(DEMON_DARK if demon else LACQUER).darkened(which[3]),which[2])
		var at: Vector2=which[1]
		if demon:
			P([at+Vector2(-6,2),at+Vector2(-4,-4),at+Vector2(3,-3),at+Vector2(7,2)],DEMON_DARK.darkened(which[3]))
			for k in 3: P([at+Vector2(1+k*2.6,0),at+Vector2(4.6+k*2.6,2),at+Vector2(1+k*2.6,2)],HORN)
		else:
			shin(which[0],at,6.4,LACQUER_LIGHT.darkened(which[3]),which[2],3)
			C(which[0].lerp(at,.5)+Vector2(which[2]+.6,-1),2.2,GOLD.darkened(which[3]))
			P([at+Vector2(-5,2),at+Vector2(-4,-2),at+Vector2(2,-3),at+Vector2(6,0),at+Vector2(6,2)],HIDE)
	# Skirt plates (kusazuri) laced in gold, four pieces that swing with his step.
	var sway: float=flow(&"skirt",clampf(-b.velocity.x*b.facing*.012,-3.0,3.0)+sin(t*2.0)*.5,8.0)
	for k in 4:
		if demon and k in [1,3]: continue
		lamellar(hip+Vector2(-13+k*6.6,-3),hip+Vector2(-7+k*6.6,-3),hip+Vector2(-7.4+k*7.2+sway,10),hip+Vector2(-14.6+k*7.2+sway,10),3,2,LACQUER if k>0 else LACQUER.darkened(.3),LACING)
	if demon:
		# The demon's chest, heavy and scarred, with the last pieces of armour hanging on it.
		P([hip+Vector2(-9,-2),hip+Vector2(9,-2),hip+Vector2(10,-8),shoulder+Vector2(13,1),shoulder+Vector2(8,-4),shoulder+Vector2(-7,-4),shoulder+Vector2(-13,2),hip+Vector2(-10,-8)],DEMON)
		P([hip+Vector2(-9,-2),hip+Vector2(-3,-2),shoulder+Vector2(-5,4),shoulder+Vector2(-12,2)],DEMON_DARK)
		for k in 3: L(hip+Vector2(-4,-4-k*3.4),hip+Vector2(7,-4-k*3.4),1.2,DEMON_DARK)
		L(shoulder+Vector2(-5,8),shoulder+Vector2(2,10),1.6,DEMON_DARK)
		L(shoulder+Vector2(3,10),shoulder+Vector2(10,7),1.6,DEMON_DARK)
		P([hip+Vector2(-10,-5),hip+Vector2(10,-5),hip+Vector2(10,-1),hip+Vector2(-10,-1)],LACQUER_LIGHT)
		lamellar(shoulder+Vector2(-17,-4),shoulder+Vector2(-7,-6),shoulder+Vector2(-7,5),shoulder+Vector2(-16,7),3,3,LACQUER_LIGHT,LACING)
		# What burns in him shines through the cracks.
		var hot:=Color(signature(2).lightened(.35),.95)
		L(shoulder+Vector2(0,0),shoulder+Vector2(3,5),1.3,hot)
		L(shoulder+Vector2(3,5),shoulder+Vector2(1,9),1.3,hot)
		L(shoulder+Vector2(3,5),shoulder+Vector2(8,4),1.1,hot)
	else:
		lamellar(shoulder+Vector2(-10,1),shoulder+Vector2(10,1),hip+Vector2(10,-4),hip+Vector2(-10,-4),4,5,LACQUER,LACING)
		P([hip+Vector2(-11,-5),hip+Vector2(11,-5),hip+Vector2(11,-1),hip+Vector2(-11,-1)],CLOAK.lightened(.08))
		R(Rect2(hip+Vector2(1,-6),Vector2(4,6)),GOLD)
		# His crest, three scales in gold.
		for spot: Vector2 in [Vector2(2,4),Vector2(-.6,8),Vector2(4.6,8)]: C(shoulder+spot,1.7,GOLD)
		# The great shoulder plates.
		lamellar(shoulder+Vector2(-16,-4),shoulder+Vector2(-5,-6),shoulder+Vector2(-5,7),shoulder+Vector2(-17,9),4,4,LACQUER_LIGHT.darkened(.2),LACING)
		lamellar(shoulder+Vector2(5,-6),shoulder+Vector2(16,-4),shoulder+Vector2(17,9),shoulder+Vector2(6,7),4,4,LACQUER_LIGHT,GOLD.darkened(.12))
		L(shoulder+Vector2(5,-5.6),shoulder+Vector2(16,-3.6),1.4,GOLD)
	# Sword arm and katana.
	var hand: Vector2=shoulder+Vector2(3,2)+Vector2.from_angle(blade+.7)*reach*.6
	var dir:=Vector2.from_angle(blade)
	var back_hand: Vector2=shoulder+Vector2(-8,14) if not roar else shoulder+Vector2(-16,-6)
	back_hand=back_hand.lerp(hip+Vector2(-5,12),flow(&"knee",1.0 if winded else 0.0))
	L(shoulder+Vector2(-4,2),back_hand,6 if demon else 5,body)
	if demon: for k in 3: L(back_hand,back_hand+Vector2(-2+k*2.4,5),1.5,HORN)
	var elbow: Vector2=(shoulder+Vector2(4,2)).lerp(hand,.5)+Vector2(-.6,1.6)
	L(shoulder+Vector2(4,2),elbow,6.4 if demon else 5.4,DEMON if demon else CLOAK.darkened(.25))
	L(elbow,hand,5.4 if demon else 5.0,DEMON if demon else LACQUER_LIGHT)
	if not demon: for k in 3: L(elbow.lerp(hand,.2+k*.28)+Vector2(-1.4,-1.8),elbow.lerp(hand,.2+k*.28)+Vector2(1.4,1.8),1.0,LACING)
	if sheathed:
		# Hand on the hilt at the hip: the draw is coming.
		hand=hip+Vector2(8,-6)
		L(hip+Vector2(-6,-2),hip+Vector2(22,-10),4,HIDE.lightened(.1))
		L(hand,hand+Vector2(-6,2),3,GRIP)
	else:
		var length: float=34.0
		if b.state in ["attack","telegraph"]: blur(&"blade",hand,blade,length+1.0,Color(signature(b.phase).lightened(.4),.34))
		var edge: Vector2=dir.orthogonal()
		L(hand-dir*8,hand,3,GRIP)
		for k in 2: L(hand-dir*(2+k*3)-edge*1.4,hand-dir*(3.6+k*3)+edge*1.4,1.0,GOLD)
		L(hand+dir*1.6-edge*3.4,hand+dir*1.6+edge*3.4,2.0,GOLD)
		var steel: Color=signature(1) if b.flame else STEEL
		P([hand+dir*2.4-edge*1.3,hand+dir*(length-4)-edge*1.3,hand+dir*length+edge*1.2,hand+dir*2.4+edge*1.3],steel.darkened(.14))
		L(hand+dir*3+edge*.8,hand+dir*(length-1.6)+edge*.8,1.1,steel.lightened(.6))
	C(hand,2.6,DEMON if demon else SKIN)
	# Head: horned kabuto with a gold crest and a mask; the demon wears only its horns.
	if demon:
		# A mane like black smoke, curled horns, a jaw full of teeth.
		var mane: Array=[Vector2(5,-8),Vector2(0,-15),Vector2(-4,-9),Vector2(-12,-14),Vector2(-10,-6),Vector2(-20,-6),Vector2(-12,0),Vector2(-21,6),Vector2(-10,6),Vector2(-15,14),Vector2(-4,8)]
		for k in mane.size(): mane[k]=head+mane[k]+(Vector2(sin(t*9+k)*1.6,cos(t*7+k)*1.4) if k%2==1 else Vector2.ZERO)
		P(mane,HIDE.lightened(.06))
		C(head,8,DEMON)
		P([head+Vector2(-3,2),head+Vector2(8,-3),head+Vector2(11,1),head+Vector2(9,8),head+Vector2(2,10)],DEMON)
		P([head+Vector2(-6,-5),head+Vector2(-12,-11),head+Vector2(-13,-21),head+Vector2(-7,-14),head+Vector2(-1,-8)],HORN)
		if worn(&"demon_horn",.86,head+Vector2(10,-15),HORN): P([head+Vector2(4,-7),head+Vector2(7,-12),head+Vector2(9,-9),head+Vector2(8,-4)],HORN)
		else: P([head+Vector2(4,-7),head+Vector2(10,-12),head+Vector2(12,-22),head+Vector2(14,-11),head+Vector2(8,-4)],HORN)
		for k in 2:
			L(head+Vector2(-10.6-k*1.4,-10-k*4),head+Vector2(-7.4-k*2,-12.4-k*3.6),1.1,HORN.darkened(.4))
		P([head+Vector2(0,-5),head+Vector2(9,-4),head+Vector2(8,-1.4),head+Vector2(1,-2)],DEMON_DARK)
		R(Rect2(head+Vector2(1,4),Vector2(9,3 if not roar else 5)),HIDE)
		for k in 3: P([head+Vector2(1.6+k*2.8,4),head+Vector2(3.8+k*2.8,4),head+Vector2(2.7+k*2.8,6.6)],HORN)
	else:
		# The neck guard in rows, the ribbed bowl, the golden crescent, the iron mask with its moustache.
		C(head,7,SKIN)
		for k in 3: P([head+Vector2(-3,-2+k*3.2),head+Vector2(-9.6-k*1.5,-2+k*3.2),head+Vector2(-11-k*1.5,1.6+k*3.2),head+Vector2(-3.4,1.6+k*3.2)],LACQUER_LIGHT if k%2==0 else LACQUER)
		for k in 2: L(head+Vector2(-10.6-k*1.5,1.4+k*3.2),head+Vector2(-4,1.4+k*3.2),1.0,LACING)
		P([head+Vector2(-9,-1),head+Vector2(-8.4,-6.6),head+Vector2(-3.6,-11),head+Vector2(3.6,-11),head+Vector2(8.4,-6.6),head+Vector2(10,-1.4)],LACQUER)
		for k in 4: L(head+Vector2(-6+k*4,-2.4),head+Vector2(-2.4+k*1.7,-10.4),1.0,LACQUER_LIGHT.lightened(.16))
		P([head+Vector2(-9,-2.6),head+Vector2(10.4,-3),head+Vector2(12,-.4),head+Vector2(-9,.4)],LACQUER_LIGHT)
		L(head+Vector2(-9,-2.4),head+Vector2(11,-2.8),1.1,GOLD)
		P([head+Vector2(-1,-7),head+Vector2(-7,-11),head+Vector2(-10.6,-20),head+Vector2(-4.6,-14.6),head+Vector2(2,-10.4)],GOLD)
		if worn(&"crescent",.45,head+Vector2(9,-15),GOLD): P([head+Vector2(1,-7),head+Vector2(6,-9.4),head+Vector2(6.6,-13),head+Vector2(4,-11.6),head+Vector2(1,-10.4)],GOLD)
		else: P([head+Vector2(1,-7),head+Vector2(8,-10),head+Vector2(13,-19.6),head+Vector2(6.6,-14.4),head+Vector2(0,-10.4)],GOLD)
		C(head+Vector2(1.4,-8),2.0,GOLD.lightened(.3))
		P([head+Vector2(-2,1),head+Vector2(9,.4),head+Vector2(8,7),head+Vector2(1,8.4)],HIDE.lightened(.1))
		L(head+Vector2(1.6,3.4),head+Vector2(9,3.6),1.6,HORN)
		L(head+Vector2(3,5.8),head+Vector2(7.4,5.6),1.0,DEMON)
	_flush()
	var eye: Color=GOLD.lightened(.2) if demon else (signature(1) if b.state=="telegraph" else SKIN.lightened(.3))
	if demon and fmod(t,.5)<.06: eye=Color.WHITE
	DR(Rect2(head+Vector2(3,-2),Vector2(3,2)),eye)
	breath_puffs(head+Vector2(8,4),1.3,Color(1,1,1,.85) if not demon else Color("ffb48a"))
	if b.flame and not sheathed and not dying:
		# Flames lick along the burning blade.
		for k in 6:
			var along: float=(k+.5)/6.0
			var at: Vector2=hand+dir*34*along
			var lick: float=fposmod(t*6+k*.37,1.0)
			DR(Rect2(at+Vector2(0,-3-lick*8),Vector2(3,3)),Color(1,.75-lick*.4,.3,1-lick))
	if b.flame and not demon and not dying:
		# Phase 2: embers rise from his burning shoulders.
		for k in 6:
			var rise: float=fposmod(t*1.6+k*.17,1.0)
			var side: float=-12.0 if k%2==0 else 10.0
			DR(Rect2(shoulder+Vector2(side+sin(t*5+k)*2,-4-rise*18),Vector2(2,2)),Color(signature(1),1.0-rise))
	if b.state=="telegraph" and not sheathed:
		var tip: Vector2=hand+dir*34
		DR(Rect2(tip-Vector2(4,0),Vector2(9,1)),Color("ffffff"))
		DR(Rect2(tip-Vector2(0,4),Vector2(1,9)),Color("ffffff"))
	if b.state=="attack" and b.action=="guard":
		# A pale ring shows the stance that turns a careless cut.
		DL(hand+Vector2(4,-16),hand+Vector2(4,16),1,Color(1,.95,.8,.6))
	_flush()
	xform(Vector2.ZERO)
	if b.state=="staggered":
		for i in 3:
			var angle: float=b.age*6.0+i*TAU/3.0
			draw_rect(Rect2(Vector2(cos(angle)*18,-88*size+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
	if dying and b.clock>.6:
		# The demon burns away in embers, leaving the man.
		var fade: float=clampf((b.clock-.6)/2.0,0,1)
		for k in 14:
			var rise: float=fposmod(fade*1.5+k*.07,1.0)
			draw_rect(Rect2(Vector2(sin(k*3.3)*24,-20-rise*90),Vector2(3,3)),Color(1,.55,.2,(1-rise)*(1-fade*.5)))
