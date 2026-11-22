extends PixelFigure
## Pixel-style drawings of the samurai-era enemies, built from flat shapes with a dark one-pixel
## outline so they sit beside the Old Ronin's sprite. Poses follow the AI state: walking,
## wind-up (weapon raised, "!" and a glint), the strike, recovery, hurt, stunned and death.
var e

func _ready() -> void:
	e=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _process(_delta: float) -> void:
	queue_redraw()

# --- Pose helpers ------------------------------------------------------------------------------
func _walk_phase() -> float:
	var moving: bool=absf(e.velocity.x)>8 and e.is_on_floor()
	return sin(e.age*(11.0 if absf(e.velocity.x)>120 else 7.0)) if moving else 0.0

func _warn() -> bool:
	return e.state in ["windup","thrust_windup","slam_windup","waking"]

func _attack() -> bool:
	return e.state in ["attack","thrust","slam"]

func _draw() -> void:
	if not is_instance_valid(e) or not e.is_node_ready() or e.profile==null: return
	flash=1.0 if (e.health.immune_left>.06 or e.block_flash>.1) else 0.0
	var lean: float=0.0
	var lift:=Vector2.ZERO
	if e.state=="hurt": lean=-.14
	if e.state=="stunned": lean=sin(e.age*10)*.09
	if e.kind=="dummy" and e.hurt_left>0: lean=sin(e.hurt_left*40)*.12
	if e.health.dead:
		modulate.a=clampf(1-e.clock/.6,0,1)
		lean=-e.clock*1.4
		lift=Vector2(0,e.clock*14)
	else:
		modulate.a=e.fade if e.kind=="yurei" else 1.0
	xform(lift,lean*e.facing,Vector2(e.facing,1))
	match e.kind:
		"bandit": _humanoid({"robe":Color("8a3b2c"),"robe_dark":Color("5c271e"),"pants":Color("3b3a45"),"skin":Color("d9a27a"),"hat":"band","weapon":"katana"})
		"archer": _humanoid({"robe":Color("56704d"),"robe_dark":Color("3a4c34"),"pants":Color("3b3a45"),"skin":Color("d9a27a"),"hat":"kasa","weapon":"bow"})
		"ice_archer": _humanoid({"robe":Color("5c7290"),"robe_dark":Color("3e4f66"),"pants":Color("2f3644"),"skin":Color("e6c2a5"),"hat":"fur","weapon":"bow","ice":true})
		"monk": _humanoid({"robe":Color("2f2b3c"),"robe_dark":Color("1e1b28"),"pants":Color("2f2b3c"),"skin":Color("d9a27a"),"hat":"hood","weapon":"staff","armor":Color("6a7080")})
		"villager": _humanoid({"robe":Color("6e6c5a"),"robe_dark":Color("4a493c"),"pants":Color("57554a"),"skin":Color("a9c4a0"),"hat":"none","weapon":"claws","hunch":true})
		"elite": _humanoid({"robe":Color("7c2020"),"robe_dark":Color("511414"),"pants":Color("2b2226"),"skin":Color("d9a27a"),"hat":"kabuto","weapon":"katana","armor":Color("8f2a26")})
		"oni_guard": _humanoid({"robe":Color("23202a"),"robe_dark":Color("141218"),"pants":Color("1d1a22"),"skin":Color("c8432c"),"hat":"oni","weapon":"club","armor":Color("3a3442"),"scale":1.25})
		"komainu": _komainu()
		"wolf": _wolf()
		"yurei": _yurei()
		_: _dummy()
	xform(Vector2.ZERO)
	if _warn() and not e.health.dead:
		var top: float=-e.profile.body_size.y-26
		var blink: bool=fmod(e.age,.24)<.16
		draw_rect(Rect2(-2,top,4,10),Color("ffe27a") if blink else Color("ffffff"))
		draw_rect(Rect2(-2,top+13,4,4),Color("ffe27a") if blink else Color("ffffff"))
	if e.state=="stunned":
		for i in 3:
			var angle: float=e.age*6.0+i*TAU/3.0
			draw_rect(Rect2(Vector2(cos(angle)*14,-e.profile.body_size.y-14+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
	if e.kind in ["archer","ice_archer"] and e.state=="windup":
		# The aim line shows where the arrow will fly.
		var from:=Vector2(e.facing*16,-34)
		var to: Vector2=e.aim-e.global_position
		var dir: Vector2=(to-from).normalized()
		for k in range(1,9):
			var at: Vector2=from+dir*k*22
			draw_rect(Rect2(at-Vector2(1,1),Vector2(2,2)),Color(e.profile.accent,.25+.08*k*fmod(e.clock*3,1.0)))

# --- Humanoids -----------------------------------------------------------------------------
func _humanoid(o: Dictionary) -> void:
	var s: float=o.get("scale",1.0)
	var phase: float=_walk_phase()
	var hunch: bool=o.get("hunch",false)
	var robe: Color=o.robe
	var dark: Color=o.robe_dark
	var hip:=Vector2(0,-24)*s
	var bob: float=absf(phase)*1.5
	var shoulder:=Vector2(2,-42+bob)*s
	if hunch: shoulder=Vector2(6,-38)*s
	var head:=shoulder+Vector2(-1 if not hunch else 4,-8)*s
	# Legs and sandals.
	var stride: float=phase*7*s
	for side in [-1,1]:
		var foot:=Vector2(side*5*s+stride*side,0)
		if e.state in ["windup","thrust_windup","slam_windup"]: foot=Vector2(side*8*s,0)
		if _attack(): foot=Vector2((10 if side==1 else -7)*s,0)
		L(hip+Vector2(side*3*s,0),foot+Vector2(0,-3),5*s,o.pants)
		R(Rect2(foot+Vector2(-3,-3)*s,Vector2(7,3)*s),Color("2a2018"))
	# Torso, belt and optional armour plates.
	P([hip+Vector2(-9,2)*s,hip+Vector2(9,2)*s,shoulder+Vector2(8,2)*s,shoulder+Vector2(-9,2)*s],robe)
	P([hip+Vector2(-9,2)*s,hip+Vector2(-2,2)*s,shoulder+Vector2(-2,4)*s,shoulder+Vector2(-9,2)*s],dark)
	R(Rect2(hip+Vector2(-9,-3)*s,Vector2(18,4)*s),Color("c9a46a") if o.hat!="oni" else Color("7a1c14"))
	if o.has("armor"):
		var plate: Color=o.armor
		for k in 3: R(Rect2(hip+Vector2(-9,2+k*3)*s,Vector2(18,2)*s),plate)
		R(Rect2(shoulder+Vector2(-10,-1)*s,Vector2(8,6)*s),plate)
		R(Rect2(shoulder+Vector2(4,-1)*s,Vector2(8,6)*s),plate)
	# Weapon pose: where the hand is and where the weapon points.
	var hand: Vector2=shoulder+Vector2(10,10)*s
	var angle: float=.6
	match e.state:
		"windup","thrust_windup","slam_windup":
			hand=shoulder+Vector2(-2,-10)*s
			angle=-2.3
			if o.weapon=="bow": hand=shoulder+Vector2(12,2)*s; angle=0.0
			if e.state=="thrust_windup": hand=shoulder+Vector2(-8,4)*s; angle=0.0
		"attack","thrust","slam":
			hand=shoulder+Vector2(14,6)*s
			angle=.25
			if e.state=="thrust": angle=0.0
			if o.weapon=="bow": hand=shoulder+Vector2(12,2)*s; angle=0.0
		"recover","combo_pause":
			hand=shoulder+Vector2(10,14)*s
			angle=1.0
		"guard":
			hand=shoulder+Vector2(10,6)*s
			angle=-.4
		_:
			if o.weapon=="staff" or e.call("guarding"):
				hand=shoulder+Vector2(10,6)*s
				angle=-1.35 if o.weapon=="staff" else -.5
	# Back arm, weapon, then front arm over it.
	L(shoulder+Vector2(-4,1)*s,shoulder+Vector2(-8,14)*s,4*s,dark)
	_weapon(o,hand,angle,s)
	L(shoulder+Vector2(2,1)*s,hand,4*s,robe)
	C(hand,2.4*s,o.skin)
	# Head and headgear.
	C(head,6.5*s,o.skin)
	match o.hat:
		"band":
			R(Rect2(head+Vector2(-7,-4)*s,Vector2(14,3)*s),Color("c43a2e"))
			L(head+Vector2(-7,-3)*s,head+Vector2(-13,1)*s,2*s,Color("c43a2e"))
			R(Rect2(head+Vector2(-6,-7)*s,Vector2(10,4)*s),Color("1d1a1e"))
		"kasa":
			P([head+Vector2(-15,-1)*s,head+Vector2(15,-1)*s,head+Vector2(0,-12)*s],Color("c9a86a"))
			R(Rect2(head+Vector2(-15,-2)*s,Vector2(30,2)*s),Color("8a6a3c"))
		"fur":
			C(head+Vector2(-1,-2)*s,8*s,Color("e8eef5"))
			C(head+Vector2(2,1)*s,5*s,o.skin)
		"hood":
			C(head,7.5*s,Color("e9e3d4"))
			R(Rect2(head+Vector2(-1,-2)*s,Vector2(8,3)*s),o.skin)
		"kabuto":
			P([head+Vector2(-9,-1)*s,head+Vector2(9,-1)*s,head+Vector2(7,-8)*s,head+Vector2(-7,-8)*s],Color("2a1c1c"))
			R(Rect2(head+Vector2(-10,-2)*s,Vector2(20,3)*s),Color("511414"))
			P([head+Vector2(-6,-8)*s,head+Vector2(0,-6)*s,head+Vector2(6,-8)*s,head+Vector2(8,-15)*s,head+Vector2(0,-9)*s,head+Vector2(-8,-15)*s],Color("e0b44a"))
			R(Rect2(head+Vector2(0,1)*s,Vector2(7,4)*s),Color("3a2626"))
		"oni":
			C(head,7*s,Color("c8432c"))
			P([head+Vector2(-6,-4)*s,head+Vector2(-9,-14)*s,head+Vector2(-3,-6)*s],Color("e9e1cf"))
			P([head+Vector2(5,-5)*s,head+Vector2(8,-15)*s,head+Vector2(1,-7)*s],Color("e9e1cf"))
			R(Rect2(head+Vector2(-1,3)*s,Vector2(8,2)*s),Color("f2ede0"))
		_:
			R(Rect2(head+Vector2(-7,-6)*s,Vector2(13,6)*s),Color("1d1a1e"))
			L(head+Vector2(-6,-1)*s,head+Vector2(-8,8)*s,2*s,Color("1d1a1e"))
	_flush()
	# Eyes: bright for the possessed and the masked.
	var eye: Vector2=head+Vector2(3,-1)*s
	if o.hat in ["oni","hood"] or o.get("hunch",false):
		DR(Rect2(eye-Vector2(1,1),Vector2(3,2)),Color("ffd84a") if o.hat=="oni" else (Color("b7ffb0") if o.get("hunch",false) else Color("1d1a1e")))
	else:
		DR(Rect2(eye-Vector2(1,1),Vector2(2,2)),Color("1d1a1e"))
	_flush()

func _weapon(o: Dictionary,hand: Vector2,angle: float,s: float) -> void:
	var dir:=Vector2.from_angle(angle)
	match o.weapon:
		"katana":
			L(hand-dir*7*s,hand,3*s,Color("3a2a22"))
			L(hand,hand+dir*30*s,2*s,Color("d9dde3"))
			if _warn():
				var tip: Vector2=hand+dir*30*s
				DR(Rect2(tip-Vector2(3,0),Vector2(7,1)),Color("ffffff"))
				DR(Rect2(tip-Vector2(0,3),Vector2(1,7)),Color("ffffff"))
		"staff":
			L(hand-dir*26*s,hand+dir*28*s,3*s,Color("7a5232"))
			R(Rect2(hand+dir*28*s-Vector2(2,2)*s,Vector2(4,4)*s),Color("b8b8c0"))
		"club":
			L(hand-dir*6*s,hand+dir*16*s,4*s,Color("3a2a22"))
			L(hand+dir*16*s,hand+dir*34*s,9*s,Color("4a4650"))
			for k in 4:
				var at: Vector2=hand+dir*(18+k*5)*s
				var side:=dir.orthogonal()*5*s
				R(Rect2(at+side-Vector2(1,1),Vector2(3,3)),Color("c9c4b8"))
				R(Rect2(at-side-Vector2(1,1),Vector2(3,3)),Color("c9c4b8"))
		"bow":
			var drawn: float=clampf(e.clock/maxf(e.profile.warning_seconds,.01),0,1) if e.state=="windup" else 0.0
			var top: Vector2=hand+Vector2(0,-16)*s
			var bottom: Vector2=hand+Vector2(0,16)*s
			L(top,hand+Vector2(5,0)*s,2*s,Color("6b4a2a"))
			L(hand+Vector2(5,0)*s,bottom,2*s,Color("6b4a2a"))
			var nock: Vector2=hand+Vector2(-2-drawn*8,0)*s
			L(top,nock,1,Color("e9e1cf"))
			L(nock,bottom,1,Color("e9e1cf"))
			if e.state=="windup":
				L(nock,hand+Vector2(14,0)*s,2,Color("cfe9fb") if o.get("ice",false) else Color("c9a46a"))
			R(Rect2(Vector2(-12,-40)*s,Vector2(5,14)*s),Color("5a3e26"))
		"claws":
			R(Rect2(hand+Vector2(1,-2),Vector2(4,1)),Color("d6e8c8"))
			R(Rect2(hand+Vector2(1,1),Vector2(4,1)),Color("d6e8c8"))

# --- Beasts and spirits ---------------------------------------------------------------------
func _komainu() -> void:
	var stone:=Color("8b8e95")
	var shade:=Color("5f6269")
	var moss:=Color("6c7f4a")
	var dormant: bool=e.state in ["dormant","waking"]
	var shake:=Vector2(sin(e.age*60)*1.5,0) if e.state=="waking" else Vector2.ZERO
	if dormant:
		# Sitting on a plinth like a temple statue.
		R(Rect2(Vector2(-24,-8)+shake,Vector2(48,8)),Color("6e7077"))
		P([Vector2(-16,-8)+shake,Vector2(14,-8)+shake,Vector2(12,-30)+shake,Vector2(-12,-24)+shake],stone)
		C(Vector2(12,-34)+shake,10,stone)
		for k in 5: C(Vector2(6+k*2,-44+k*3)+shake,3,shade)
		R(Rect2(Vector2(-14,-18)+shake,Vector2(9,6)),moss)
		R(Rect2(Vector2(10,-26)+shake,Vector2(6,10)),shade)
	else:
		var pounce: bool=e.state=="attack"
		var crouch: float=5.0 if e.state=="windup" else 0.0
		var stretch: float=8.0 if pounce else 0.0
		var phase: float=_walk_phase()
		for k in 2:
			var x: float=-14+k*24
			L(Vector2(x,-12+crouch),Vector2(x+phase*4+(stretch if k==1 else -stretch),0),6,shade)
		P([Vector2(-22-stretch,-12+crouch),Vector2(16+stretch,-12+crouch),Vector2(18+stretch,-28+crouch),Vector2(-18-stretch,-26+crouch)],stone)
		C(Vector2(20+stretch,-30+crouch),10,stone)
		for k in 6: C(Vector2(12+stretch+sin(k)*6,-40+k*4+crouch),3,shade)
		L(Vector2(-22-stretch,-22+crouch),Vector2(-30-stretch,-34+crouch),4,stone)
		C(Vector2(-31-stretch,-36+crouch),4,shade)
		R(Rect2(Vector2(22+stretch,-26+crouch),Vector2(8,4)),Color("e9e1cf"))
	_flush()
	if not dormant or e.state=="waking":
		var eye:=Vector2(22,-34) if not dormant else Vector2(16,-36)
		DR(Rect2(eye,Vector2(3,2)),e.profile.accent)
	_flush()

func _wolf() -> void:
	var fur:=Color("dfe8f0")
	var shade:=Color("9aa8b8")
	var crouch: float=4.0 if e.state=="windup" else 0.0
	var leap: bool=e.state=="attack"
	var phase: float=_walk_phase()
	for k in 4:
		var x: float=-14+k*9
		var swing: float=phase*6*(1 if k%2==0 else -1)
		if leap: swing=(8 if k>1 else -8)
		L(Vector2(x,-12+crouch),Vector2(x+swing,0),4,shade if k%2 else fur)
	P([Vector2(-20,-12+crouch),Vector2(14,-12+crouch),Vector2(16,-24+crouch),Vector2(-18,-23+crouch)],fur)
	P([Vector2(-18,-14+crouch),Vector2(10,-14+crouch),Vector2(10,-12+crouch),Vector2(-18,-12+crouch)],shade)
	# Head with snout and ears; the jaw drops for the bite.
	P([Vector2(12,-26+crouch),Vector2(26,-22+crouch),Vector2(30,-18+crouch),Vector2(14,-14+crouch)],fur)
	P([Vector2(13,-26+crouch),Vector2(16,-34+crouch),Vector2(19,-26+crouch)],shade)
	if leap: P([Vector2(16,-15),Vector2(30,-12),Vector2(18,-11)],shade)
	P([Vector2(-20,-22+crouch),Vector2(-32,-26+crouch+sin(e.age*8)*2),Vector2(-21,-17+crouch)],fur)
	_flush()
	DR(Rect2(Vector2(22,-23+crouch),Vector2(2,2)),e.profile.accent)
	_flush()

func _yurei() -> void:
	var robe:=Color("eef2f5")
	var shade:=Color("b9c6d2")
	var hair:=Color("0e0e14")
	var wail: bool=e.state=="windup"
	var dive: bool=e.state=="attack"
	var sway: float=sin(e.age*2.4)*3
	var tail: float=12.0 if dive else 0.0
	# A kimono that thins to a wisp instead of feet.
	P([Vector2(-9,-40),Vector2(9,-40),Vector2(12,-14),Vector2(4+sway,-2),Vector2(-6-tail+sway,6),Vector2(-12,-14)],robe)
	P([Vector2(-9,-40),Vector2(-2,-40),Vector2(-4,-12),Vector2(-12,-14)],shade)
	# Long hair over the face; it parts when the ghost wails.
	C(Vector2(1,-46),7,hair)
	P([Vector2(-6,-48),Vector2(8,-48),Vector2(9,-26),Vector2(-7,-24)],hair)
	var reach: float=6.0 if wail else 0.0
	L(Vector2(4,-36),Vector2(16+reach,-30+(4 if not dive else -2)),3,robe)
	R(Rect2(Vector2(16+reach,-31),Vector2(3,6)),Color("dfe6ec"))
	_flush()
	if wail:
		DR(Rect2(Vector2(2,-44),Vector2(4,3)),Color("bfe3ff"))
		DR(Rect2(Vector2(3,-38),Vector2(3,4)),Color("101018"))
	_flush()

func _dummy() -> void:
	L(Vector2(0,0),Vector2(0,-56),5,Color("6b4a2a"))
	L(Vector2(-14,-38),Vector2(14,-38),4,Color("6b4a2a"))
	P([Vector2(-11,-14),Vector2(11,-14),Vector2(12,-46),Vector2(-12,-46)],Color("d8b866"))
	for y in [-20,-30,-40]:
		R(Rect2(Vector2(-12,y),Vector2(24,2)),Color("8a6a3c"))
	C(Vector2(0,-52),6,Color("d8b866"))
	_flush()
	DR(Rect2(Vector2(-3,-33),Vector2(6,6)),Color("c4392e"))
	_flush()
