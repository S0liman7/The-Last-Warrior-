extends PixelFigure
## Pixel-style drawings of the samurai-era enemies, built from flat shapes with a dark one-pixel
## outline so they sit beside the Old Ronin's sprite. Poses follow the AI state: walking,
## wind-up (weapon raised, "!" and a glint), the strike, recovery, hurt, stunned and death. They
## flow from one to the next (PixelFigure.flow), blades blur as they swing, and feet follow the
## ground instead of skating over it.
var e
var _lean: float=0.0

func _ready() -> void:
	e=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _process(_delta: float) -> void:
	queue_redraw()

# --- Pose helpers ------------------------------------------------------------------------------
func _warn() -> bool:
	return e.state in ["windup","thrust_windup","slam_windup","waking"]

func _attack() -> bool:
	return e.state in ["attack","thrust","slam"]

func _draw() -> void:
	if not is_instance_valid(e) or not e.is_node_ready() or e.profile==null: return
	flash=1.0 if (e.health.immune_left>.06 or e.block_flash>.1) else 0.0
	var lean: float=0.0
	var lift:=Vector2.ZERO
	var frozen: bool=e.frozen_left>0 and not e.health.dead
	tint=Color(.62,.86,1.0,.6) if frozen else Color(1,1,1,0)
	if e.state=="hurt": lean=-.14
	if e.state=="stunned" and not frozen: lean=sin(e.age*10)*.09
	if e.kind not in ["dummy","yurei","wolf","komainu"]:
		# Weight: back into the wind-up, through with the blow, and a little into the walk.
		if _warn(): lean=-.07
		elif _attack(): lean=.13 if e.kind not in ["archer","ice_archer"] else -.03
		elif e.state in ["recover","combo_pause"]: lean=.07
		elif e.state in ["rest","approach","retreat","feint"]: lean=clampf(e.velocity.x*e.facing/900.0,-.08,.1)
	if e.state!="stunned" and e.kind!="dummy": lean=flow(&"lean",lean)
	if e.kind=="dummy" and e.hurt_left>0: lean=sin(e.hurt_left*40)*.12
	if e.health.dead:
		modulate.a=clampf(1-e.clock/.6,0,1)
		lean=-e.clock*1.4
		lift=Vector2(0,e.clock*14)
	else:
		modulate.a=e.fade if e.kind=="yurei" else 1.0
	_lean=lean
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
	if frozen: _ice()
	elif e.state=="stunned":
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

## The ice of a Frozen Cut: a clear block around the body and crystals at its feet. It shakes just
## before it cracks.
func _ice() -> void:
	var body: Vector2=e.profile.body_size+Vector2(14,8)
	var shiver: float=sin(e.frozen_left*90)*1.2 if e.frozen_left<.4 else 0.0
	var at:=Vector2(-body.x*.5+shiver,-body.y)
	draw_rect(Rect2(at,body),Color(.75,.92,1.0,.26))
	draw_polyline(PackedVector2Array([at+Vector2(0,body.y),at+Vector2(0,5),at+Vector2(6,0),at+Vector2(body.x-4,0),at+Vector2(body.x,7),at+Vector2(body.x,body.y)]),Color(.9,.98,1.0,.8),1.5)
	draw_line(at+Vector2(5,body.y*.55),at+Vector2(body.x*.45,6),Color(1,1,1,.55),2.0)
	for k in 5:
		var x: float=lerpf(-body.x*.6,body.x*.6,k/4.0)+shiver
		var tall: float=[12.0,19.0,9.0,16.0,11.0][k]
		draw_colored_polygon(PackedVector2Array([Vector2(x-5,1),Vector2(x+(k-2)*1.5,-tall),Vector2(x+5,1)]),Color("d8f1ff") if k%2 else Color("a9d8f0"))

# --- Humanoids -----------------------------------------------------------------------------
func _humanoid(o: Dictionary) -> void:
	var s: float=o.get("scale",1.0)
	var hunch: bool=o.get("hunch",false)
	var robe: Color=o.robe
	var dark: Color=o.robe_dark
	# He sinks into a wind-up and drives forward out of it; at rest he only breathes.
	var sink: float=flow(&"sink",3.0 if _warn() else 4.0 if _attack() else 2.0 if e.state=="recover" else 0.0)
	var drive: float=flow(&"drive",-2.0 if _warn() else 4.0 if _attack() else 0.0)
	var breath: float=sin(e.age*2.3)*.5
	var hip:=Vector2(drive*.6,-24+sink+stride_bob(1.6))*s
	var shoulder: Vector2=Vector2(2+drive,-42+sink+stride_bob(2.2)-breath)*s
	if hunch: shoulder=Vector2(6+drive,-38+sink+stride_bob(2.4)-breath)*s
	var head:=shoulder+Vector2(-1 if not hunch else 4,-8)*s
	# Legs and sandals.
	for side in [-1,1]:
		var stance: float=side*5.0
		if _warn(): stance=side*8.0
		if _attack(): stance=11.0 if side==1 else -8.0
		var foot: Vector2=Vector2(flow(&"foot_near" if side==1 else &"foot_far",stance)*s,0)+foot_step(0.0 if side==1 else PI,4.5,s)
		foot=level(foot,_lean)
		leg(hip+Vector2(side*3*s,0),foot+Vector2(0,-3),5*s,o.pants if side==1 else Color(o.pants).darkened(.18),1.5*s)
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
		# (walking, the weapon arm swings a little with the step)
	hand=shoulder+flow(&"hand",hand-shoulder)+Vector2(sin(gait)*1.6,0)*walking*s
	angle=flow(&"angle",angle)
	# Back arm, weapon, then front arm over it.
	var swing_arm: Vector2=flow(&"back_arm",Vector2(-9,9) if _attack() else Vector2(-2,13) if _warn() else Vector2(-8,14))*s
	L(shoulder+Vector2(-4,1)*s,shoulder+swing_arm+Vector2(-sin(gait)*4.0,-absf(sin(gait))*1.0)*walking*s,4*s,dark)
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
			blur(&"blade",hand,angle,31*s)
			L(hand-dir*7*s,hand,3*s,Color("3a2a22"))
			L(hand,hand+dir*30*s,2*s,Color("d9dde3"))
			if _warn():
				var tip: Vector2=hand+dir*30*s
				DR(Rect2(tip-Vector2(3,0),Vector2(7,1)),Color("ffffff"))
				DR(Rect2(tip-Vector2(0,3),Vector2(1,7)),Color("ffffff"))
		"staff":
			blur(&"blade",hand,angle,30*s,Color(1,.98,.92,.22))
			L(hand-dir*26*s,hand+dir*28*s,3*s,Color("7a5232"))
			R(Rect2(hand+dir*28*s-Vector2(2,2)*s,Vector2(4,4)*s),Color("b8b8c0"))
		"club":
			blur(&"blade",hand,angle,36*s,Color(1,.95,.9,.26))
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
		var crouch: float=flow(&"crouch",6.0 if e.state=="windup" else 4.0 if e.state=="recover" else 0.0)+stride_bob(2.0)
		var stretch: float=flow(&"stretch",8.0 if pounce else -2.0 if e.state=="windup" else 0.0)
		for k in 4:
			# Four paws in a padding walk; the far pair is darker.
			var x: float=-15+int(k/2)*24+(k%2)*5
			var paw: Vector2=foot_step([0.0,PI,PI*.5,PI*1.5][k],4.0)
			leg(Vector2(x,-12+crouch),Vector2(x+(stretch if k>1 else -stretch),-1)+paw,6 if k%2 else 5,shade if k%2 else shade.darkened(.2),1.0)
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
	var leap: bool=e.state=="attack"
	var reach: float=flow(&"leap",1.0 if leap else 0.0)
	var crouch: float=flow(&"crouch",5.0 if e.state=="windup" else 2.0 if e.state=="recover" else 0.0)
	# Running, the back arches and stretches with every bound.
	var arch: float=sin(gait)*2.2*walking
	for k in 4:
		var x: float=-14+k*9
		# Hind legs drive together, then the forelegs reach: a gallop, not a shuffle.
		var paw: Vector2=foot_step([0.0,.7,PI,PI+.7][k],6.0,1.15)*(1.0-reach)
		leg(Vector2(x,-12+crouch+(arch if k<2 else -arch)),Vector2(x+(9.0 if k>1 else -9.0)*reach,-1.0-3.0*reach)+paw,4,shade if k%2 else fur,-1.5 if k<2 else 1.0)
	P([Vector2(-20,-12+crouch+arch),Vector2(14,-12+crouch-arch),Vector2(16,-24+crouch-arch),Vector2(-2,-24+crouch-absf(arch)),Vector2(-18,-23+crouch+arch)],fur)
	P([Vector2(-18,-14+crouch+arch),Vector2(10,-14+crouch-arch),Vector2(10,-12+crouch-arch),Vector2(-18,-12+crouch+arch)],shade)
	crouch-=arch
	# Head with snout and ears; the jaw drops for the bite.
	P([Vector2(12,-26+crouch),Vector2(26,-22+crouch),Vector2(30,-18+crouch),Vector2(14,-14+crouch)],fur)
	P([Vector2(13,-26+crouch),Vector2(16,-34+crouch),Vector2(19,-26+crouch)],shade)
	if leap: P([Vector2(16,-15),Vector2(30,-12),Vector2(18,-11)],shade)
	var tail: float=crouch+arch*2.0
	P([Vector2(-20,-22+tail),Vector2(-32-reach*4.0,-26+tail+sin(e.age*8)*2+walking*5.0),Vector2(-21,-17+tail)],fur)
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
	var tail: float=flow(&"tail",14.0 if dive else clampf(e.velocity.x*e.facing*.06,-6.0,6.0),9.0)
	# A kimono that thins to a wisp instead of feet.
	P([Vector2(-9,-40),Vector2(9,-40),Vector2(12,-14),Vector2(4+sway,-2),Vector2(-6-tail+sway,6),Vector2(-12,-14)],robe)
	P([Vector2(-9,-40),Vector2(-2,-40),Vector2(-4,-12),Vector2(-12,-14)],shade)
	# Long hair over the face; it parts when the ghost wails.
	C(Vector2(1,-46),7,hair)
	P([Vector2(-6,-48),Vector2(8,-48),Vector2(9,-26),Vector2(-7,-24)],hair)
	var reach: float=flow(&"reach",6.0 if wail else 2.0 if dive else 0.0)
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
