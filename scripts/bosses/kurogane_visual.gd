extends PixelFigure
## Lord Kurogane in the ronin's pixel style. Phase 1: black lacquered armour laced in gold, a horned
## kabuto with a gold crest and a steel katana; between attacks he mirrors the ronin's own stance
## (sheathed with a hand on the hilt, blade low, guard raised, the iai crouch). Phase 2: the katana
## bursts into flame and embers rise from his shoulders (flame-orange signature). Phase 3: the
## akuma tears free, a larger demon-red form with horns and burning eyes, and fights wild: jerky,
## heaving, never still. Intro: he mirrors the ronin, hand on the hilt. Taunt: the blade levelled at
## the ronin; the demon roars with its arms spread instead. Colours: res://identity/kurogane.tres.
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

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find("kurogane"))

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

## What he shows right now: "mirror:<stance>", "wild", "taunt" or "" (read by the tests).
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
	elif not demon and not b.flame and (intro>=0 or b.state in ["idle","recover"]):
		var stance: Dictionary=mirror_stance()
		sheathed=stance.sheathed
		blade=stance.blade
		reach=stance.reach
		crouch=stance.crouch
		lean=stance.lean
		showing="mirror:"+str(stance.copied)
	if demon and not dying and b.state in ["idle","recover","telegraph"]:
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
	# Legs in armoured greaves.
	leg(hip+Vector2(-4,0),far_foot,6,DEMON_DARK if demon else LACQUER)
	leg(hip+Vector2(4,0),near_foot,6,DEMON_DARK if demon else LACQUER_LIGHT,3.0)
	R(Rect2(far_foot+Vector2(-5,-2),Vector2(9,4)),HIDE)
	R(Rect2(near_foot+Vector2(-4,-2),Vector2(9,4)),HIDE)
	# Skirt plates (kusazuri) laced in gold.
	P([hip+Vector2(-12,-3),hip+Vector2(12,-3),hip+Vector2(14,9),hip+Vector2(-14,9)],LACQUER)
	for k in 3: R(Rect2(hip+Vector2(-13,k*3),Vector2(26,1)),LACING)
	# Cuirass, or the demon's chest with the last pieces of armour hanging on it.
	P([hip+Vector2(-10,-3),hip+Vector2(10,-3),shoulder+Vector2(11,2),shoulder+Vector2(-11,2)],body)
	if not demon:
		for k in 4: R(Rect2(hip+Vector2(-9,-6-k*4),Vector2(18,1)),LACING)
		R(Rect2(shoulder+Vector2(-15,-3),Vector2(10,10)),LACQUER_LIGHT)
		R(Rect2(shoulder+Vector2(6,-3),Vector2(10,10)),LACQUER_LIGHT)
		for k in 3: R(Rect2(shoulder+Vector2(-15,-1+k*3),Vector2(10,1)),LACING)
	else:
		R(Rect2(shoulder+Vector2(-16,-3),Vector2(10,8)),LACQUER_LIGHT)
		P([shoulder+Vector2(-6,0),shoulder+Vector2(4,6),shoulder+Vector2(-2,10)],DEMON_DARK)
	# Sword arm and katana.
	var hand: Vector2=shoulder+Vector2(3,2)+Vector2.from_angle(blade+.7)*reach*.6
	var dir:=Vector2.from_angle(blade)
	var back_hand: Vector2=shoulder+Vector2(-8,14) if not roar else shoulder+Vector2(-16,-6)
	L(shoulder+Vector2(-4,2),back_hand,5,body)
	L(shoulder+Vector2(4,2),hand,5,DEMON if demon else LACQUER_LIGHT)
	if sheathed:
		# Hand on the hilt at the hip: the draw is coming.
		hand=hip+Vector2(8,-6)
		L(hip+Vector2(-6,-2),hip+Vector2(22,-10),4,HIDE.lightened(.1))
		L(hand,hand+Vector2(-6,2),3,GRIP)
	else:
		var length: float=34.0
		if b.state in ["attack","telegraph"]: blur(&"blade",hand,blade,length+1.0,Color(signature(b.phase).lightened(.4),.34))
		L(hand-dir*7,hand,3,GRIP)
		L(hand,hand+dir*length,2,signature(1) if b.flame else STEEL)
	C(hand,2.6,DEMON if demon else SKIN)
	# Head: horned kabuto with a gold crest and a mask; the demon wears only its horns.
	if demon:
		C(head,8,DEMON)
		P([head+Vector2(-6,-5),head+Vector2(-14,-20),head+Vector2(-2,-8)],HORN)
		P([head+Vector2(4,-6),head+Vector2(12,-20),head+Vector2(8,-4)],HORN)
		R(Rect2(head+Vector2(1,4),Vector2(8,3 if not roar else 5)),HIDE)
	else:
		C(head,7,SKIN)
		P([head+Vector2(-9,-1),head+Vector2(-8,-8),head+Vector2(8,-8),head+Vector2(9,-1)],LACQUER)
		P([head+Vector2(-2,-8),head+Vector2(-10,-18),head+Vector2(0,-9)],GOLD)
		P([head+Vector2(2,-8),head+Vector2(10,-18),head+Vector2(4,-9)],GOLD)
		R(Rect2(head+Vector2(-1,1),Vector2(9,5)),HIDE.lightened(.08))
		R(Rect2(head+Vector2(-10,-2),Vector2(4,8)),LACQUER_LIGHT)
	_flush()
	var eye: Color=GOLD.lightened(.2) if demon else (signature(1) if b.state=="telegraph" else SKIN.lightened(.3))
	if demon and fmod(t,.5)<.06: eye=Color.WHITE
	DR(Rect2(head+Vector2(3,-2),Vector2(3,2)),eye)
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
