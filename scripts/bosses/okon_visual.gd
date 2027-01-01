extends NightFigure
## Okon in the ronin's pixel style: a fox in the white robe and red skirt of a shrine maiden, with a
## painted face and nine tails behind her like an open fan. The tails tell what she does: they flare
## for a leap, bend into the ground for the stabs, and carry fire at their tips in the second phase.
## Her two gates are drawn here as well. Opening: she kneels, and the tails lie on the ground.
var ROBE:=Color("f4efe6")
var SKIRT:=Color("b8322e")
var FUR:=Color("f0c78a")
var FUR_SHADE:=Color("c98a4c")
var MASK:=Color("fbf7ee")
var FIRE:=Color("8fd8ff")
const GOLD:=Color("e6b84c")

func _ready() -> void:
	super()
	shadow=24.0
	crown=106.0
	ghost_speed=400.0

func _body() -> void:
	_gates()
	var intro: float=owner_intro()
	var leap: float=ease_to(&"leap",strikes("pounce") and b.clock<.36 or strikes("ambush") and b.clock<.36)
	var low: float=flow(&"low",15.0*minf(1.0,warned()*2.0) if warns("pounce") or warns("ambush") else (22.0 if owner_winded() or b.state=="staggered" else 0.0))
	var lift: float=ease_to(&"lift",on("foxfire") or on("rain"))
	var stab: float=ease_to(&"stab",on("tails"))
	var giggle: float=ease_to(&"giggle",owner_taunting())
	var spread: float=flow(&"spread",smoothstep(.2,.8,intro) if intro>=0.0 else (1.25 if leap>.5 else (1.15 if b.phase>=1 else 1.0)))
	var lean: float=flow(&"lean",.24 if warns("pounce") or warns("ambush") else (.85 if leap>.5 else (.22 if owner_winded() else (.16 if on("tails") else clampf(b.velocity.x*b.facing/1500.0,-.12,.16)))))
	var float_up: float=sin(b.age*2.2)*2.0*(1.0-winded)
	xform(Vector2(0,low*.55-lift*8.0+float_up-leap*6.0)+taunt_hop()*.4,lean*b.facing,Vector2(b.facing,1))
	_tails(Vector2(-7,-32),spread,stab,leap,lean)
	# The red skirt falls to the ground and swings after her.
	var swing: float=clampf(-b.velocity.x*b.facing/38.0,-16.0,16.0)+sin(b.age*2.0)*1.6
	var hem: float=-1.0-low*.35
	for x in [-6.0,9.0]: P([Vector2(x+swing*.5,hem-2),Vector2(x+6+swing*.5,hem-3),Vector2(x+11+swing*.5,hem+1),Vector2(x+swing*.5,hem+1)],ROBE)
	P([Vector2(-9,-48),Vector2(9,-48),Vector2(13+low*.3+swing*.2,hem-20),Vector2(17+low*.4+swing*.4,hem),Vector2(11+swing*.6,hem-2),Vector2(4+swing*.8,hem+1),Vector2(-4+swing*.9,hem-2),Vector2(-11+swing,hem+1),Vector2(-18-low*.4+swing,hem-1),Vector2(-13+swing*.5,hem-22)],SKIRT)
	for k in 6: L(Vector2(-7+k*2.8,-45),Vector2(-14+k*5.4+swing*.8,hem-2),1.2,SKIRT.darkened(.34) if k%2==0 else SKIRT.lightened(.14))
	L(Vector2(-17-low*.4+swing,hem-3),Vector2(16+low*.4+swing*.4,hem-3),1.5,GOLD)
	# The robe with its crossed collar.
	P([Vector2(-10,-71),Vector2(8,-72),Vector2(12,-46),Vector2(-11,-46)],ROBE)
	P([Vector2(-10,-71),Vector2(-4,-71),Vector2(-5,-47),Vector2(-11,-46)],ROBE.darkened(.13))
	L(Vector2(-4,-71),Vector2(5,-52),2.4,SKIRT)
	L(Vector2(7,-71),Vector2(-2,-52),2.4,SKIRT)
	L(Vector2(-2,-71),Vector2(5,-57),1.2,GOLD)
	# The belt with its bow, and a string of little bells.
	R(Rect2(-11,-51,23,6),SKIRT.darkened(.2))
	P([Vector2(2,-49),Vector2(-4,-53),Vector2(-5,-46)],SKIRT.lightened(.12))
	P([Vector2(2,-49),Vector2(9,-53),Vector2(10,-46)],SKIRT.lightened(.12))
	for k in 2: strand(Vector2(1+k*3,-48),Vector2(-2+k*5+swing*.3,15+sin(b.age*3.0+k)),2.6,SKIRT.lightened(.12))
	for k in 5: C(Vector2(-7+k*3.6,-58+sin(k/4.0*PI)*3.4),1.5,GOLD)
	# Long sleeves: one hand before the mouth when she laughs, both up when she calls the fire.
	var near_hand: Vector2=Vector2(17,-44).lerp(Vector2(22,-88),lift).lerp(Vector2(36,-50),leap).lerp(Vector2(17,-80),giggle).lerp(Vector2(19,-20),winded)
	var far_hand: Vector2=Vector2(-14,-46).lerp(Vector2(-18,-92),lift).lerp(Vector2(30,-38),leap).lerp(Vector2(-10,-24),winded)
	_sleeve(Vector2(-7,-67),far_hand,ROBE.darkened(.14),leap)
	_head(Vector2(3,-82)+Vector2(leap*4.0,winded*3.0))
	_sleeve(Vector2(6,-67),near_hand,ROBE,leap)
	_flush()
	if lift>.4:
		for hand in [near_hand,far_hand]:
			DR(Rect2(hand+Vector2(-3,-12+sin(b.age*20.0)*2.0),Vector2(6,8)),Color(FIRE,.9*lift))
			DR(Rect2(hand+Vector2(-1,-9),Vector2(3,5)),Color(1,1,1,.9*lift))
	breath_puffs(Vector2(23,-76),1.1)
	_flush()

func _sleeve(shoulder: Vector2,hand: Vector2,c: Color,leap: float) -> void:
	var along: Vector2=(hand-shoulder).normalized()
	var down: Vector2=along.orthogonal()*(1.0 if along.x>=0.0 else -1.0)
	if down.y<0.0: down=-down
	var wide: float=lerpf(13.0,6.0,leap)
	if c==ROBE and worn(&"sleeve",.55,hand+down*6.0,ROBE):
		# The near sleeve hangs in strips.
		P([shoulder+Vector2(0,-4),hand+along*2.0-down*3.0,hand+along*2.0+down*4.0,hand-along*2.0+down*3.0,hand-along*1.0+down*wide*1.1,hand-along*6.0+down*wide*.5,shoulder.lerp(hand,.4)+down*wide*.9,shoulder+Vector2(0,5)],c)
	else:
		P([shoulder+Vector2(0,-4),hand+along*2.0-down*3.0,hand+along*3.0+down*wide,shoulder.lerp(hand,.4)+down*wide*.7,shoulder+Vector2(0,5)],c)
		L(hand+along*1.4-down*3.0,hand+along*2.2+down*wide,1.6,SKIRT)
		L(hand+along*2.2+down*wide,hand+along*1.0+down*wide+Vector2(-1,5),1.2,SKIRT)
	C(hand+along*4.0,3,FUR)
	if leap>.5:
		for k in 3: DL(hand+along*5.0,hand+along*13.0+Vector2(0,-4+k*4),1.5,Color.WHITE)

func _head(at: Vector2) -> void:
	# A white ruff at the throat, ears with dark tips (one is notched), a gold clasp with bells.
	for k in 4: P([at+Vector2(-9+k*5,4),at+Vector2(-7+k*5,15+(k%2)*3),at+Vector2(-2+k*5,5)],MASK if k%2 else MASK.darkened(.1))
	P([at+Vector2(-11,-6),at+Vector2(-8,-24),at+Vector2(0,-10)],FUR)
	if worn(&"ear",.3,at+Vector2(8,-20),FUR): P([at+Vector2(1,-10),at+Vector2(5,-18),at+Vector2(7,-15),at+Vector2(10,-17),at+Vector2(12,-7)],FUR)
	else:
		P([at+Vector2(1,-10),at+Vector2(9,-25),at+Vector2(12,-7)],FUR)
		P([at+Vector2(6.4,-20),at+Vector2(9,-25),at+Vector2(10.2,-18)],FUR_SHADE.darkened(.35))
	P([at+Vector2(-9,-18),at+Vector2(-8,-24),at+Vector2(-5.4,-18)],FUR_SHADE.darkened(.35))
	DP([at+Vector2(-8,-10),at+Vector2(-7,-18),at+Vector2(-2,-10)],SKIRT.lightened(.2))
	DP([at+Vector2(4,-10),at+Vector2(7,-16),at+Vector2(10,-9)],SKIRT.lightened(.2))
	P([at+Vector2(-13,-2),at+Vector2(-9,-11),at+Vector2(4,-13),at+Vector2(13,-8),at+Vector2(14,0),at+Vector2(4,9),at+Vector2(-8,8)],FUR)
	# The painted face: white muzzle, red marks, narrow eyes.
	P([at+Vector2(4,-6),at+Vector2(13,-6),at+Vector2(25,2),at+Vector2(22,6),at+Vector2(8,8),at+Vector2(2,3)],MASK)
	DR(Rect2(at+Vector2(22,1),Vector2(4,3)),Color("1a1014"))
	DL(at+Vector2(6,6),at+Vector2(18,5),1,SKIRT)
	DP([at+Vector2(3,-12),at+Vector2(5,-8),at+Vector2(3,-6),at+Vector2(1,-8)],SKIRT)
	for k in 2: DL(at+Vector2(15,3+k),at+Vector2(25,6+k*3),1,MASK)
	for k in 2: DR(Rect2(at+Vector2(-12,-4+k*4+sin(b.age*4.0+k)),Vector2(3,3)),GOLD)
	DL(at+Vector2(-7,0),at+Vector2(1,2),2,SKIRT)
	DL(at+Vector2(-6,4),at+Vector2(1,5),2,SKIRT)
	var angry: bool=b.state in ["telegraph","attack"]
	DL(at+Vector2(5,-3),at+Vector2(12,-5 if angry else -2),2.5,Color("1a1014"))
	DR(Rect2(at+Vector2(8,-4),Vector2(3,2)),FIRE if angry else Color("ffd84a"))
	P([at+Vector2(-13,-2),at+Vector2(-9,8),at+Vector2(-14,22),at+Vector2(-20,14)],FUR_SHADE)

## Nine tails, from the lowest to the highest. `stab` bends them over her into the ground, `leap`
## draws them out behind her.
func _tails(root: Vector2,spread: float,stab: float,leap: float,lean: float) -> void:
	# Thrown on her back, they fan out past her head and not into the ground.
	var thrown: float=flow(&"thrown",b.tumble.turn if b.tumble.way*b.facing<0.0 else 0.0)
	for k in 9:
		var share: float=(k-4)/4.0
		var angle: float=PI*.97+share*.95*spread+sin(b.age*1.9+k*.8)*.07
		# (In a leap they stream out behind her, whichever way the body leans.)
		angle=lerpf(angle,PI-lean+share*.30+sin(b.age*16.0+k)*.05,leap)
		angle=lerpf(angle,PI*.80-(k%3)*.10,winded)
		angle=lerpf(angle,PI*1.34+share*.42+sin(b.age*3.0+k*.8)*.05,thrown)
		var long: float=(52.0+7.0*cos(share*2.0))*(.55+.45*minf(spread,1.0))
		var middle: Vector2=root+Vector2.from_angle(angle)*long*.55
		var tip: Vector2=middle+Vector2.from_angle(angle+.34+.1*sin(b.age*2.3+k))*long*.62
		if stab>0.0:
			middle=middle.lerp(root+Vector2(-16-k*4.5,-30-10.0*sin(k*2.1)),stab)
			tip=tip.lerp(Vector2(-22-k*7.5,5),stab)
		var c: Color=FUR if k%2==0 else FUR.lerp(FUR_SHADE,.45)
		var along: Vector2=(tip-middle).normalized()
		var over: Vector2=along.orthogonal()
		var first: Vector2=(middle-root).normalized().orthogonal()
		if k==2 and worn(&"tail",.38,middle,c) or k==6 and worn(&"second_tail",.72,middle,c):
			# Cut off: a stump, and eight tails (then seven) to fight with.
			P([root+first*2.6,root.lerp(middle,.85)+first*4.6,root.lerp(middle,.72),root.lerp(middle,.95)-first*3.0,root-first*2.6],c)
			continue
		var point: float=lerpf(10.0,3.0,stab)
		P([root+first*2.6,middle+(first+over)*2.6,tip+over*5.6,tip+along*point,tip-over*5.6,middle-(first+over)*2.6,root-first*2.6],c)
		L(middle-over*3.6,tip-over*4.6,1.3,c.darkened(.26))
		P([tip+over*5.6-along*3.0,tip+along*point,tip-over*5.6-along*3.0,tip-over*2.6+along,tip-along*4.5,tip+over*2.6+along],MASK)
		if (b.phase>=1 or on("foxfire")) and stab<.5 and not b.health.dead:
			DR(Rect2(tip+Vector2(-3,-12+sin(b.age*18.0+k)*2.0),Vector2(6,10)),Color(FIRE,.85))
			DR(Rect2(tip+Vector2(-1,-8),Vector2(3,6)),Color.WHITE)

# --- Her gates -------------------------------------------------------------------------------------
## The gate she leaves by, and the one she comes out of: its posts glow before she leaps.
func _gates() -> void:
	xform(Vector2.ZERO)
	if b.gate_age<1.4 and b.action=="gate" and b.state in ["telegraph","attack"]: _torii(b.gate_from,minf(1.0,b.gate_age*4.0),.4)
	if b.action=="ambush" and b.state in ["telegraph","attack"]: _torii(b.gate_to,minf(1.0,b.gate_age*4.0) if b.state=="telegraph" else 1.0-struck(),warned() if b.state=="telegraph" else 1.0)
	_flush()

func _away() -> void:
	xform(Vector2.ZERO)
	if b.action=="gate": _torii(b.gate_from,maxf(0.0,1.0-b.clock*4.0),.2)
	else: _torii(b.gate_to,minf(1.0,b.gate_age*4.0),warned())

func _torii(x: float,risen: float,glow: float) -> void:
	if risen<=.03: return
	var at:=Vector2(x-b.position.x,b.floor_y-b.position.y)
	var h: float=112.0*risen
	var red: Color=SKIRT.lerp(Color("ff8a5a"),glow*.7)
	DP([at+Vector2(-28,0),at+Vector2(-26,-h*.8),at+Vector2(26,-h*.8),at+Vector2(28,0)],Color(.06,.03,.12,.75))
	for k in 3: DR(Rect2(at+Vector2(-20+k*4,-h*(.7-k*.1)),Vector2(40-k*8,h*(.7-k*.1))),Color(FIRE,.10+.12*glow))
	for side in [-1,1]: P([at+Vector2(side*31-4,0),at+Vector2(side*28-4,-h*.93),at+Vector2(side*28+4,-h*.93),at+Vector2(side*31+4,0)],red)
	P([at+Vector2(-44,-h*.93),at+Vector2(44,-h*.93),at+Vector2(50,-h*1.03),at+Vector2(-50,-h*1.03)],Color("2a1420"))
	P([at+Vector2(-37,-h*.76),at+Vector2(37,-h*.76),at+Vector2(37,-h*.70),at+Vector2(-37,-h*.70)],red)
	if glow>.3:
		for k in 5:
			var rise: float=fposmod(b.age*1.6+k*.2,1.0)
			DR(Rect2(at+Vector2(-30+k*15,-rise*h),Vector2(3,5)),Color(FIRE,(1.0-rise)*glow))
