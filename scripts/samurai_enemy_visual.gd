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
	# Its body lies still before it fades (TacticalEnemy.faded).
	auto_dissolve=false
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _process(_delta: float) -> void:
	if e.at_rest(): fade_out(e.faded())
	else: queue_redraw()

# --- Pose helpers ------------------------------------------------------------------------------
func _warn() -> bool:
	return e.state in ["windup","thrust_windup","slam_windup","rise_windup","waking"]

func _attack() -> bool:
	return e.state in ["attack","thrust","slam","rise"]

## Off its feet: launched, lying there, or cut down. (Halfway up it has its limbs in hand again.)
func _off_its_feet() -> bool: return e.health.dead or e.tumble.part=="air" or _lies()
## It lies on the ground.
func _lies() -> bool: return e.fallen or (e.tumble.on_the_ground() and e.tumble.turn>.5)

func _draw() -> void:
	if not is_instance_valid(e) or not e.is_node_ready() or e.profile==null: return
	flash=1.0 if (e.health.immune_left>.06 or e.block_flash>.1) else 0.0
	var lean: float=0.0
	var lift:=Vector2.ZERO
	var frozen: bool=e.frozen_left>0 and not e.health.dead
	# Ice blue while he is frozen; a warm glow while he stands his ground.
	tint=Color(.62,.86,1.0,.6) if frozen else Color(1.0,.74,.3,.28+.14*sin(e.age*22.0)) if e.braced_left>0 and not e.health.dead else Color(1,1,1,0)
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
	dissolve=e.faded() if e.health.dead else 0.0
	# (A ghost, or the drowned bridegroom, may be half gone; a body fades through the shader.)
	modulate.a=e.fade if e.kind=="yurei" or not e.health.dead else 1.0
	if e.health.dead or e.launched:
		var turn: float=_turned()
		lean=turn*e.facing
		lift=_on_the_ground(turn)
	# (The feet of a standing figure stay level when it leans; those of a falling one go with it.)
	_lean=0.0 if e.health.dead or e.launched else lean
	xform(lift,lean*e.facing,Vector2(e.facing,1)*_grown())
	var dress: Dictionary=_dress()
	if not dress.is_empty(): _humanoid(dress)
	else:
		match e.kind:
			"komainu": _komainu()
			"wolf": _wolf()
			"yurei": _yurei()
			_: _dummy()
	xform(Vector2.ZERO)
	if (_warn() or e.marks_heavy()) and not e.health.dead:
		var top: float=-e.profile.body_size.y-26
		var blink: bool=fmod(e.age,.24)<.16
		if e.marks_heavy():
			# The red mark: this blow costs two seals.
			var red:=Color("ff3b2f") if blink else Color("ffd0c4")
			draw_circle(Vector2(0,top+8),17,Color(1,.12,.08,.16))
			for side: float in [-5.0,3.0]:
				draw_rect(Rect2(side-1,top-5,4,16),red)
				draw_rect(Rect2(side-1,top+14,4,4),red)
		else:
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

# --- The thrown and the fallen --------------------------------------------------------------------
const FOUR_LEGS: Array[String]=["wolf","komainu"]

## How far it has turned over, in radians: launched (Tumble), or cut down. A light body is flung
## round at once, a heavy one starts slowly like a felled tree. Beasts rear up and come down on their belly.
func _turned() -> float:
	var part: float=pow(e.tilt,clampf(e.profile.weight,.8,2.0)) if e.health.dead else e.tumble.turn
	var way: float=e.head_way if e.health.dead else e.tumble.way
	if e.kind=="yurei": return way*part*(.5 if e.health.dead else 1.2)
	if e.kind in FOUR_LEGS: return way*sin(part*PI)*.6
	return way*part*PI*.5

## Where to draw a figure that has turned by `turn` around its middle: its lowest corner always
## touches the ground, so it neither floats nor sinks in, whatever the angle.
func _on_the_ground(turn: float) -> Vector2:
	var middle: float=-e.profile.body_center.y
	var half:=Vector2(e.profile.body_size.x*.5 if e.kind in FOUR_LEGS else e.profile.body_size.x*.36,middle)
	var rise: float=half.y*absf(cos(turn))+half.x*absf(sin(turn))
	return Vector2(0,-rise)+Vector2(0,middle).rotated(turn)

## Where the limbs of somebody off his feet go, as the figure itself sees it: in the air they trail
## behind toward the cut, on the ground they sink to the side he lies on.
func _limbs() -> float:
	if not _off_its_feet(): return 0.0
	return -(e.head_way if e.health.dead else e.tumble.way)*e.facing*(-5.0 if _lies() else 14.0)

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
		BlowArt.rise(self,"crystal",k,Vector2(x,1),tall+4.0,1.0 if k%2 else -1.0)

# --- What a champion changes about the figure of his kind (champion_visual.gd) -----------------
## The clothes, headgear and weapon of a two-legged foe; empty for beasts, spirits and straw.
func _dress() -> Dictionary:
	match e.kind:
		"bandit": return {"robe":Color("8a3b2c"),"robe_dark":Color("5c271e"),"pants":Color("3b3a45"),"skin":Color("d9a27a"),"hat":"band","weapon":"katana","face":"stubble","sash":Color("c9a46a"),"wraps":Color("b9a88a"),"hem":7.0,"bare":true}
		"archer": return {"robe":Color("56704d"),"robe_dark":Color("3a4c34"),"pants":Color("3b3a45"),"skin":Color("d9a27a"),"hat":"kasa","weapon":"bow","face":"scarf","scarf":Color("a8522e"),"sash":Color("8a6a3c"),"wraps":Color("8a8672"),"hem":6.0}
		"ice_archer": return {"robe":Color("5c7290"),"robe_dark":Color("3e4f66"),"pants":Color("2f3644"),"skin":Color("e6c2a5"),"hat":"fur","weapon":"bow","ice":true,"face":"scarf","scarf":Color("c9dcec"),"sash":Color("d8e2ec"),"wraps":Color("e8eef5"),"hem":8.0}
		"monk": return {"robe":Color("2f2b3c"),"robe_dark":Color("1e1b28"),"pants":Color("e0d8c6"),"skin":Color("d9a27a"),"hat":"hood","weapon":"staff","armor":Color("6a7080"),"lace":Color("c9a04c"),"face":"none","sash":Color("c9a46a"),"wraps":Color("f2ecdc"),"beads":Color("8a3020")}
		"villager": return {"robe":Color("6e6c5a"),"robe_dark":Color("4a493c"),"pants":Color("57554a"),"skin":Color("a9c4a0"),"hat":"none","weapon":"claws","hunch":true,"face":"teeth","sash":Color("8a7a52"),"hem":8.0,"torn":true,"bare":true}
		"elite": return {"robe":Color("7c2020"),"robe_dark":Color("511414"),"pants":Color("2b2226"),"skin":Color("d9a27a"),"hat":"kabuto","weapon":"katana","armor":Color("8f2a26"),"lace":Color("e0b44a"),"face":"menpo","sash":Color("c9a46a"),"wraps":Color("3a2c30"),"sode":true}
		"oni_guard": return {"robe":Color("23202a"),"robe_dark":Color("141218"),"pants":Color("c8432c"),"skin":Color("c8432c"),"hat":"oni","weapon":"club","armor":Color("3a3442"),"lace":Color("7a7488"),"scale":1.25,"face":"fangs","sash":Color("7a1c14"),"tiger":true,"brawn":true}
	return {}
## Fur and its shadow, and how much larger than others the beast is.
func _fur() -> Array: return [Color("dfe8f0"),Color("9aa8b8")]
func _grown() -> float: return 1.0
## Where the hand is and where the weapon points, for a move only he knows.
func _hold(hand: Vector2,angle: float,_shoulder: Vector2,_s: float) -> Array: return [hand,angle]
## Things on his back, and things he wears.
func _behind(_shoulder: Vector2,_hip: Vector2,_s: float) -> void: pass
func _extras(_shoulder: Vector2,_hip: Vector2,_head: Vector2,_s: float) -> void: pass
func _beast_extras(_crouch: float) -> void: pass

# --- Humanoids -----------------------------------------------------------------------------
func _humanoid(o: Dictionary) -> void:
	var s: float=o.get("scale",1.0)
	var hunch: bool=o.get("hunch",false) and not e.health.dead
	var robe: Color=o.robe
	var dark: Color=o.robe_dark
	# He sinks into a wind-up and drives forward out of it; at rest he only breathes.
	var limbs: float=_limbs()
	var sink: float=flow(&"sink",3.0 if _warn() else 4.0 if _attack() else 2.0 if e.state=="recover" else 0.0)
	var drive: float=flow(&"drive",-2.0 if _warn() else 4.0 if _attack() else limbs*.35)
	var breath: float=sin(e.age*2.3)*.5 if not e.health.dead else 0.0
	var hip:=Vector2(drive*.6,-24+sink+stride_bob(1.6))*s
	var shoulder: Vector2=Vector2(2+drive,-42+sink+stride_bob(2.2)-breath)*s
	if hunch: shoulder=Vector2(6+drive,-38+sink+stride_bob(2.4)-breath)*s
	var head:=shoulder+Vector2(-1 if not hunch else 4,-8)*s
	# Loose cloth trails behind his step and swings on when he stops.
	var trail: float=flow(&"trail",clampf(-e.velocity.x*e.facing*.022,-5.0,5.0)+sin(e.age*2.1)*.6,7.0)
	_behind(shoulder,hip,s)
	if o.weapon=="katana":
		# The scabbard at his hip.
		L(hip+Vector2(1,-2)*s,hip+Vector2(-15,3-trail*.4)*s,2.8*s,Color("2a1a1c"))
		L(hip+Vector2(-12,2-trail*.3)*s,hip+Vector2(-15,3-trail*.4)*s,2.8*s,Color("b08a3c"))
	# Legs and sandals.
	for side in [-1,1]:
		var stance: float=side*5.0
		if _warn(): stance=side*8.0
		if _attack(): stance=11.0 if side==1 else -8.0
		if _off_its_feet(): stance=limbs*.8+side*2.0
		var foot: Vector2=Vector2(flow(&"foot_near" if side==1 else &"foot_far",stance)*s,0)+foot_step(0.0 if side==1 else PI,4.5,s)
		foot=level(foot,_lean)
		var top: Vector2=hip+Vector2(side*3*s,0)
		var cloth: Color=o.pants if side==1 else Color(o.pants).darkened(.22)
		leg(top,foot+Vector2(0,-3),(6.4 if o.get("brawn",false) else 5.6)*s,cloth,1.5*s)
		if o.has("wraps"): shin(top,foot+Vector2(0,-3),5.2*s,Color(o.wraps) if side==1 else Color(o.wraps).darkened(.25),1.5*s)
		R(Rect2(foot+Vector2(-3,-3)*s,Vector2(7,3)*s),Color("5a4426") if side==1 else Color("3a2c1a"))
		R(Rect2(foot+Vector2(0,-3)*s,Vector2(2,2)*s),Color("c9a86a") if side==1 else Color("8a7044"))
	_skirt(o,hip,trail,s)
	# Torso: the robe lies left over right, with the pale edge of the under-robe.
	P([hip+Vector2(-9,2)*s,hip+Vector2(9,2)*s,shoulder+Vector2(8,2)*s,shoulder+Vector2(5,-2)*s,shoulder+Vector2(-6,-2)*s,shoulder+Vector2(-9,2)*s],robe)
	P([hip+Vector2(-9,2)*s,hip+Vector2(-2,2)*s,shoulder+Vector2(-2,4)*s,shoulder+Vector2(-9,2)*s],dark)
	if o.get("brawn",false):
		# A bare chest like a barrel.
		P([shoulder+Vector2(-5,0)*s,shoulder+Vector2(7,0)*s,shoulder+Vector2(7,8)*s,shoulder+Vector2(1,10)*s,shoulder+Vector2(-5,8)*s],o.skin)
		L(shoulder+Vector2(1,2)*s,shoulder+Vector2(1,9)*s,1.0*s,Color(o.skin).darkened(.35))
		L(shoulder+Vector2(-3,8)*s,shoulder+Vector2(6,8)*s,1.0*s,Color(o.skin).darkened(.35))
	else:
		if o.get("bare",false): P([shoulder+Vector2(-1,-1)*s,shoulder+Vector2(6,-1)*s,shoulder+Vector2(3,9)*s],o.skin)
		L(shoulder+Vector2(-2,-1)*s,shoulder+Vector2(3,10)*s,1.6*s,Color("e4dac4") if o.face!="teeth" else Color("8f8a72"))
		L(shoulder+Vector2(6,0)*s,hip+Vector2(-1,-5)*s,1.6*s,dark)
	if o.has("armor"): _plates(o,shoulder,hip,s)
	R(Rect2(hip+Vector2(-9,-3)*s,Vector2(18,4)*s),o.sash)
	L(hip+Vector2(-9,0)*s,hip+Vector2(9,0)*s,1.0*s,Color(o.sash).darkened(.35))
	if not o.has("armor"):
		# The knot of the sash and its two ends.
		for k in 2: L(hip+Vector2(-6,-1)*s,hip+Vector2(-10-k*3+trail,7+k*2)*s,2.2*s,Color(o.sash).darkened(.12*k))
		R(Rect2(hip+Vector2(-9,-3)*s,Vector2(4,4)*s),Color(o.sash).lightened(.12))
	if o.has("beads"):
		for k in 6:
			var at: Vector2=shoulder+Vector2(-5+k*2.4,2+sin(k/5.0*PI)*8.0)*s
			R(Rect2(at-Vector2(1.2,1.2)*s,Vector2(2.6,2.6)*s),Color(o.beads) if k!=3 else Color("d8b45a"))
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
		"rise_windup":
			# Down beside the leg, and then straight up. (A club is long: he holds it higher.)
			hand=shoulder+Vector2(3,0 if o.weapon=="club" else 10)*s
			angle=1.9
		"rise":
			hand=shoulder+Vector2(6,-14)*s
			angle=-1.35
		"recover","combo_pause":
			hand=shoulder+Vector2(10,14)*s
			angle=1.0
		"guard":
			hand=shoulder+Vector2(10,6)*s
			angle=-.4
		"hurt":
			# A crossed blade is flung up and back; a wounded man lets his hang.
			if e.after_hurt=="approach":
				hand=shoulder+Vector2(2,-6)*s
				angle=-2.1
		"dead","launched":
			# The arm trails with the rest, then the weapon lies beside the body.
			if _off_its_feet():
				hand=shoulder+Vector2(limbs,12 if _lies() else -3)*s
				# (On his face: round over his back, not through the floor.)
				angle=(PI*.5 if limbs<0 else -PI*1.5) if _lies() else (-.5 if limbs>0 else -2.6)
			elif _flowing.get(&"angle",0.0)<-PI: _flowing[&"angle"]+=TAU
		_:
			if o.weapon=="staff" or e.call("guarding"):
				hand=shoulder+Vector2(10,6)*s
				angle=-1.35 if o.weapon=="staff" else -.5
		# (walking, the weapon arm swings a little with the step)
	var held: Array=_hold(hand,angle,shoulder,s)
	hand=held[0]
	angle=held[1]
	hand=shoulder+flow(&"hand",hand-shoulder)+Vector2(sin(gait)*1.6,0)*walking*s
	angle=flow(&"angle",angle)
	# Back arm, weapon, then front arm over it.
	var swing_arm: Vector2=flow(&"back_arm",Vector2(-9,9) if _attack() else Vector2(-2,13) if _warn() else Vector2(limbs*.8,-6) if _off_its_feet() else Vector2(-8,14))*s
	_sleeve(o,shoulder+Vector2(-4,1)*s,shoulder+swing_arm+Vector2(-sin(gait)*4.0,-absf(sin(gait))*1.0)*walking*s,dark,true,s)
	_weapon(o,hand,angle,s)
	_sleeve(o,shoulder+Vector2(2,1)*s,hand,robe,false,s)
	C(hand,2.4*s,o.skin)
	if o.get("sode",false) and o.has("armor"): _shoulder_plate(o,shoulder,s)
	_head(o,head,shoulder,limbs,trail,s)
	_extras(shoulder,hip,head,s)
	_flush()
	_eyes(o,head,s)
	_flush()

## What hangs below the belt: the tails of a robe, a tiger's skin, or plates on laces.
func _skirt(o: Dictionary,hip: Vector2,trail: float,s: float) -> void:
	if o.get("tiger",false):
		P([hip+Vector2(-10,0)*s,hip+Vector2(10,0)*s,hip+Vector2(11,8)*s,hip+Vector2(5,12)*s,hip+Vector2(0,8)*s,hip+Vector2(-6+trail*.4,12)*s,hip+Vector2(-11+trail*.4,8)*s],Color("d69a3a"))
		for k in 5: L(hip+Vector2(-8+k*4,2)*s,hip+Vector2(-9+k*4.4,7)*s,1.6*s,Color("2e1c16"))
		return
	if o.has("armor"): return
	var long: float=o.get("hem",6.0)
	var hem: Array=[hip+Vector2(-9,1)*s,hip+Vector2(9,1)*s,hip+Vector2(10+trail*.5,long)*s]
	if o.get("torn",false): for k in 5: hem.append(hip+Vector2(7-k*3.6+trail*.7,long+(3.0 if k%2==0 else -2.0))*s)
	hem.append(hip+Vector2(-11+trail,long+1.0)*s)
	P(hem,o.robe)
	P([hip+Vector2(-9,1)*s,hip+Vector2(-3,1)*s,hip+Vector2(-4+trail*.8,long)*s,hip+Vector2(-11+trail,long+1.0)*s],o.robe_dark)

## Plates laced together in rows: over the chest, and hanging from the belt in three pieces.
func _plates(o: Dictionary,shoulder: Vector2,hip: Vector2,s: float) -> void:
	var plate: Color=o.armor
	var lace: Color=o.lace
	if o.get("sode",false) or o.hat=="hood":
		P([shoulder+Vector2(-7,2)*s,shoulder+Vector2(8,2)*s,hip+Vector2(8,-3)*s,hip+Vector2(-8,-3)*s],plate)
		for k in 3: L(shoulder+Vector2(-7,5+k*3.6)*s,shoulder+Vector2(8,5+k*3.6)*s,1.0*s,plate.darkened(.45))
		for k in 5: L(shoulder+Vector2(-5+k*2.8,4)*s,shoulder+Vector2(-5+k*2.8,6)*s,1.0*s,lace)
	for piece in (0 if o.get("tiger",false) else 3):
		var x: float=-9.5+piece*6.6
		var swing: float=flow(&"trail",0.0,.001)*(.3-.15*piece)
		P([hip+Vector2(x,1)*s,hip+Vector2(x+6,1)*s,hip+Vector2(x+6.4+swing,11)*s,hip+Vector2(x-.4+swing,11)*s],plate if piece!=0 else plate.darkened(.25))
		for k in 2: L(hip+Vector2(x+swing*.5,4.2+k*3.4)*s,hip+Vector2(x+6+swing*.5,4.2+k*3.4)*s,1.0*s,plate.darkened(.45))
		for k in 2: L(hip+Vector2(x+1.6+k*2.8,2)*s,hip+Vector2(x+1.6+k*2.8+swing*.6,9)*s,.9*s,lace.darkened(.1 if piece!=0 else .35))
	if not o.get("sode",false):
		R(Rect2(shoulder+Vector2(-11,-2)*s,Vector2(8,7)*s),plate.darkened(.15))
		L(shoulder+Vector2(-11,1)*s,shoulder+Vector2(-3,1)*s,1.0*s,plate.darkened(.5))

## The big plate on his sword arm.
func _shoulder_plate(o: Dictionary,shoulder: Vector2,s: float) -> void:
	var at: Vector2=shoulder+Vector2(-4,-3)*s
	P([at,at+Vector2(8,-1)*s,at+Vector2(10,10)*s,at+Vector2(-1,11)*s],o.armor)
	for k in 3:
		L(at+Vector2(-.2*k,2.5+k*3)*s,at+Vector2(8.5+.4*k,1.8+k*3)*s,1.0*s,Color(o.armor).darkened(.5))
		for q in 3: R(Rect2(at+Vector2(1.2+q*2.8,.6+k*3)*s,Vector2(1.2,1.6)*s),o.lace)

## A wide sleeve to the elbow, the bare or armoured forearm out of it.
func _sleeve(o: Dictionary,from: Vector2,to: Vector2,cloth: Color,far: bool,s: float) -> void:
	if o.get("brawn",false):
		var skin: Color=Color(o.skin).darkened(.25) if far else o.skin
		L(from,to,5.6*s,skin)
		C(from,4.2*s,skin)
		L(from.lerp(to,.66),from.lerp(to,.86),6.2*s,Color("4a4650"))
		return
	var elbow: Vector2=from.lerp(to,.56)
	var across: Vector2=(to-from).normalized().orthogonal()*s
	L(elbow,to,3.4*s,Color(o.armor).darkened(.2) if o.has("armor") else Color(o.skin).darkened(.2 if far else 0.0))
	P([from+across*2.6,elbow+across*4.2+(to-from).normalized()*2.0*s,elbow-across*4.2,from-across*2.6],cloth)
	L(elbow+across*4.0+(to-from).normalized()*1.6*s,elbow-across*4.0,1.0*s,cloth.darkened(.4))

func _head(o: Dictionary,head: Vector2,shoulder: Vector2,limbs: float,trail: float,s: float) -> void:
	var skin: Color=o.skin
	var shade: Color=skin.darkened(.28)
	# Neck, skull, jaw and nose: he looks to the right.
	L(head+Vector2(-1,4)*s,shoulder+Vector2(0,1)*s,5.0*s,shade)
	C(head,6.3*s,skin)
	P([head+Vector2(-2,1)*s,head+Vector2(6,-3)*s,head+Vector2(8.2,1.2)*s,head+Vector2(6,2)*s,head+Vector2(5.4,6)*s,head+Vector2(0,7)*s],skin)
	R(Rect2(head+Vector2(-3,-1)*s,Vector2(2,3)*s),shade)
	match o.face:
		"stubble": P([head+Vector2(-2,2.6)*s,head+Vector2(3,3)*s,head+Vector2(6,2.6)*s,head+Vector2(5.6,6.4)*s,head+Vector2(0,7.4)*s,head+Vector2(-3,5)*s],skin.lerp(Color("2a1f22"),.62))
		"scarf":
			P([head+Vector2(-6,2)*s,head+Vector2(8,1)*s,head+Vector2(7,6)*s,head+Vector2(3,9)*s,head+Vector2(-5,8)*s],o.scarf)
			L(head+Vector2(-4,5)*s,head+Vector2(6,4)*s,1.0*s,Color(o.scarf).darkened(.35))
			L(head+Vector2(-5,6)*s,head+Vector2(-12+trail,9+sin(e.age*3.0))*s,2.6*s,Color(o.scarf).darkened(.15))
		"menpo":
			# An iron half-mask with a white moustache.
			P([head+Vector2(-3,1)*s,head+Vector2(8.4,.6)*s,head+Vector2(7,7)*s,head+Vector2(0,8.4)*s],Color("3a2626"))
			L(head+Vector2(1,3.4)*s,head+Vector2(8.4,3.6)*s,1.6*s,Color("e9e1d4"))
			L(head+Vector2(3,5.8)*s,head+Vector2(7,5.6)*s,1.0*s,Color("120a0c"))
		"teeth":
			P([head+Vector2(2,2.4)*s,head+Vector2(7,2)*s,head+Vector2(6,6.4)*s,head+Vector2(2,6)*s],Color("2a1a1c"))
			for k in 3: R(Rect2(head+Vector2(2.4+k*1.6,2.4)*s,Vector2(1,1.4)*s),Color("e8e2c4"))
		"fangs":
			L(head+Vector2(0,4.2)*s,head+Vector2(7.4,3.8)*s,1.8*s,Color("3a100c"))
			for k in 2: P([head+Vector2(2+k*3.4,5)*s,head+Vector2(4+k*3.4,5)*s,head+Vector2(3+k*3.4,.6)*s],Color("f2ede0"))
	match o.hat:
		"band":
			# A tangle of hair tied up with a red band.
			P([head+Vector2(-7,2)*s,head+Vector2(-7.6,-4)*s,head+Vector2(-3,-9)*s,head+Vector2(3,-8.4)*s,head+Vector2(6.4,-4)*s,head+Vector2(-2,-3)*s,head+Vector2(-3,2)*s],Color("1d1a1e"))
			P([head+Vector2(-4,-8)*s,head+Vector2(-9,-12+trail*.3)*s,head+Vector2(-5,-12)*s,head+Vector2(-4,-15)*s,head+Vector2(-1,-8)*s],Color("1d1a1e"))
			P([head+Vector2(-7.4,-4.4)*s,head+Vector2(6.8,-5)*s,head+Vector2(7,-2)*s,head+Vector2(-7.4,-1.4)*s],Color("c43a2e"))
			for k in 2: L(head+Vector2(-7,-3)*s,head+Vector2(-13+trail,0+k*4+sin(e.age*4.0+k))*s,2*s,Color("c43a2e").darkened(k*.25))
		"kasa":
			# (Lying down, the wide brim is pushed up by the ground.)
			var brim: Vector2=head-Vector2(limbs*1.2 if _lies() else 0.0,0)*s
			P([brim+Vector2(-15,-1)*s,brim+Vector2(15,-1)*s,brim+Vector2(4,-10)*s,brim+Vector2(0,-12)*s,brim+Vector2(-4,-10)*s],Color("c9a86a"))
			for k in 6: L(brim+Vector2(-12+k*4.8,-2)*s,brim+Vector2(-1.5+k*.6,-11)*s,.9*s,Color("9a7c48"))
			L(brim+Vector2(-8,-6)*s,brim+Vector2(8,-6)*s,.9*s,Color("a88a52"))
			R(Rect2(brim+Vector2(-15,-2)*s,Vector2(30,2)*s),Color("8a6a3c"))
		"fur":
			P([head+Vector2(-9,4)*s,head+Vector2(-9.6,-3)*s,head+Vector2(-7,-6)*s,head+Vector2(-7.4,-9)*s,head+Vector2(-3,-9)*s,head+Vector2(-1,-12)*s,head+Vector2(2,-9.4)*s,head+Vector2(6,-9)*s,head+Vector2(6.4,-4)*s,head+Vector2(1,-4)*s,head+Vector2(-2,0)*s,head+Vector2(-3,6)*s],Color("e8eef5"))
			for k in 3: L(head+Vector2(-7+k*3,-7+k%2)*s,head+Vector2(-8+k*3,-3)*s,1.0*s,Color("a9bccd"))
		"hood":
			# A white cowl: only the eyes show.
			P([head+Vector2(-8,1)*s,head+Vector2(-7.6,-5)*s,head+Vector2(-2,-9.4)*s,head+Vector2(4,-8.6)*s,head+Vector2(8,-4)*s,head+Vector2(8.6,1)*s,head+Vector2(8,6)*s,head+Vector2(10,11)*s,head+Vector2(-10,11)*s],Color("e9e3d4"))
			P([head+Vector2(1,-3)*s,head+Vector2(8.6,-3)*s,head+Vector2(8.8,.6)*s,head+Vector2(1,.6)*s],skin.darkened(.12))
			L(head+Vector2(-5,-6)*s,head+Vector2(-6,8)*s,1.0*s,Color("b8b09c"))
			L(head+Vector2(-1,2)*s,head+Vector2(-2,10)*s,1.0*s,Color("b8b09c"))
			L(head+Vector2(4,3)*s,head+Vector2(5,10)*s,1.0*s,Color("b8b09c"))
		"kabuto":
			# The neck guard in rows, the ribbed bowl, the brim and the golden horns.
			for k in 3: P([head+Vector2(-3,-2+k*3)*s,head+Vector2(-9.5-k*1.4,-2+k*3)*s,head+Vector2(-10.6-k*1.4,1.4+k*3)*s,head+Vector2(-3.4,1.4+k*3)*s],Color("7c2020") if k%2==0 else Color("511414"))
			P([head+Vector2(-9,-1)*s,head+Vector2(9,-1)*s,head+Vector2(8,-6)*s,head+Vector2(3,-10)*s,head+Vector2(-3,-10)*s,head+Vector2(-8,-6)*s],Color("3a2a2c"))
			for k in 4: L(head+Vector2(-6+k*4,-2)*s,head+Vector2(-2+k*1.4,-9.6)*s,.9*s,Color("6a5658"))
			P([head+Vector2(-9,-2)*s,head+Vector2(10.5,-2.6)*s,head+Vector2(12,.4)*s,head+Vector2(-9,1)*s],Color("511414"))
			P([head+Vector2(-1,-6)*s,head+Vector2(4,-5)*s,head+Vector2(9,-8)*s,head+Vector2(10.6,-15.6)*s,head+Vector2(5,-9)*s,head+Vector2(0,-9)*s,head+Vector2(-6,-15.6)*s,head+Vector2(-5,-8)*s],Color("e0b44a"))
			C(head+Vector2(2,-6.4)*s,2.0*s,Color("f6dc8c"))
		"eboshi":
			# The tall cap of a bridegroom, and wet hair under it.
			P([head+Vector2(-7,-3)*s,head+Vector2(7,-5)*s,head+Vector2(5,-11)*s,head+Vector2(-1,-17)*s,head+Vector2(-12,-20)*s,head+Vector2(-9,-13)*s,head+Vector2(-8,-8)*s],Color("16151b"))
			L(head+Vector2(-1,-16)*s,head+Vector2(-11,-19)*s,1.2*s,Color("4a5563"))
			L(head+Vector2(6,-5)*s,head+Vector2(5,4)*s,1.0*s,Color("8a2f3a"))
			L(head+Vector2(-6,-2)*s,head+Vector2(-8,10)*s,2.4*s,Color("1b1f28"))
			L(head+Vector2(-4,0)*s,head+Vector2(-5,12)*s,1.4*s,Color("2a303c"))
		"oni":
			# A wild mane, ringed horns, heavy brows.
			P([head+Vector2(3,-7)*s,head+Vector2(-2,-11)*s,head+Vector2(-5,-9)*s,head+Vector2(-10,-11)*s,head+Vector2(-9,-6)*s,head+Vector2(-14,-5)*s,head+Vector2(-10,0)*s,head+Vector2(-13,4)*s,head+Vector2(-7,5)*s,head+Vector2(-4,0)*s,head+Vector2(-3,-5)*s],Color("191419"))
			P([head+Vector2(-5,-5)*s,head+Vector2(-9,-15)*s,head+Vector2(-1,-7)*s],Color("e9e1cf"))
			P([head+Vector2(6,-5)*s,head+Vector2(9,-16)*s,head+Vector2(1,-7)*s],Color("e9e1cf"))
			L(head+Vector2(-6.4,-9)*s,head+Vector2(-3.8,-8.6)*s,1.0*s,Color("a89878"))
			L(head+Vector2(4.6,-9)*s,head+Vector2(7.6,-9.6)*s,1.0*s,Color("a89878"))
			L(head+Vector2(-1,-4)*s,head+Vector2(7.4,-2.4)*s,2.0*s,Color("5a140e"))
			C(head+Vector2(-3,4)*s,1.6*s,Color("e0b44a"))
		_:
			# Hair that has not been combed for a long time.
			P([head+Vector2(-7,4)*s,head+Vector2(-8,-3)*s,head+Vector2(-4,-8)*s,head+Vector2(3,-8)*s,head+Vector2(7,-4)*s,head+Vector2(2,-4)*s,head+Vector2(-2,-1)*s,head+Vector2(-3,6)*s],Color("1d1a1e"))
			for k in 4: L(head+Vector2(-7+k*2.4,-2)*s,head+Vector2(-9+k*2.6+trail*.5,7+(k%2)*3)*s,1.2*s,Color("1d1a1e"))

## Eyes under a brow: bright for the possessed and the masked. They close for a moment now and then.
func _eyes(o: Dictionary,head: Vector2,s: float) -> void:
	var eye: Vector2=head+Vector2(4,-1)*s
	var hot: bool=o.hat=="oni" or o.get("hunch",false)
	if not e.health.dead and not hot and fposmod(e.age+e.position.x*.37,3.7)<.12:
		DR(Rect2(eye-Vector2(1,0),Vector2(3,1)),Color(o.skin).darkened(.45))
		return
	if hot:
		DR(Rect2(eye-Vector2(1,1),Vector2(3,2)),Color("ffd84a") if o.hat=="oni" else Color("b7ffb0"))
		DR(Rect2(eye+Vector2(1,-1),Vector2(1,1)),Color("fffbe0"))
		return
	DR(Rect2(eye-Vector2(1,1),Vector2(3,2)),Color("f2ece0"))
	DR(Rect2(eye+Vector2(0,-1),Vector2(2,2)),Color("1d1216"))
	if o.hat not in ["hood","kabuto","fur"]: DR(Rect2(eye+Vector2(-2,-3),Vector2(5,1)),Color(o.skin).darkened(.62))

func _weapon(o: Dictionary,hand: Vector2,angle: float,s: float) -> void:
	var dir:=Vector2.from_angle(angle)
	var across:=dir.orthogonal()
	match o.weapon:
		"katana":
			blur(&"blade",hand,angle,31*s)
			L(hand-dir*7*s,hand,3*s,Color("3a2a22"))
			for k in 2: L(hand-dir*(2+k*3)*s-across*1.4*s,hand-dir*(3.4+k*3)*s+across*1.4*s,1.0*s,Color("d8c8a0"))
			L(hand+dir*1.4*s-across*3.2*s,hand+dir*1.4*s+across*3.2*s,2.0*s,Color("c9a04c"))
			# A blade with a bright edge and a point.
			P([hand+dir*2*s-across*1.2*s,hand+dir*27*s-across*1.2*s,hand+dir*31*s+across*1.0*s,hand+dir*2*s+across*1.2*s],Color("b9c0ca"))
			L(hand+dir*3*s+across*.8*s,hand+dir*29*s+across*.8*s,1.0*s,Color("f6fafc"))
			if _warn():
				var tip: Vector2=hand+dir*30*s
				DR(Rect2(tip-Vector2(3,0),Vector2(7,1)),Color("ffffff"))
				DR(Rect2(tip-Vector2(0,3),Vector2(1,7)),Color("ffffff"))
		"staff":
			blur(&"blade",hand,angle,30*s,Color(1,.98,.92,.22))
			L(hand-dir*26*s,hand+dir*28*s,3*s,Color("7a5232"))
			L(hand-dir*25*s-across*.8*s,hand+dir*27*s-across*.8*s,1.0*s,Color("a87a4c"))
			for at: float in [-26.0,-20.0,22.0,28.0]: L(hand+dir*at*s,hand+dir*(at+2.4)*s,4.4*s,Color("9a9ca8"))
		"club":
			blur(&"blade",hand,angle,36*s,Color(1,.95,.9,.26))
			L(hand-dir*6*s,hand+dir*16*s,4*s,Color("3a2a22"))
			for k in 3: L(hand+dir*(1+k*4)*s-across*2*s,hand+dir*(3+k*4)*s+across*2*s,1.0*s,Color("8a6a4a"))
			P([hand+dir*15*s-across*3.4*s,hand+dir*33*s-across*5.4*s,hand+dir*36*s-across*3*s,hand+dir*36*s+across*3*s,hand+dir*33*s+across*5.4*s,hand+dir*15*s+across*3.4*s],Color("4a4650"))
			L(hand+dir*17*s-across*2*s,hand+dir*33*s-across*2.6*s,1.4*s,Color("7e7a88"))
			for k in 4:
				var at: Vector2=hand+dir*(18+k*5)*s
				var side: Vector2=across*(4.4+k*.4)*s
				for turn: Vector2 in [side,-side,Vector2.ZERO]: R(Rect2(at+turn-Vector2(1,1),Vector2(3,3)),Color("c9c4b8"))
		"bow":
			var drawn: float=clampf(e.clock/maxf(e.profile.warning_seconds,.01),0,1) if e.state=="windup" else 0.0
			# A long bow with its ends bent back, bound with red thread.
			var wood:=Color("7a4a2a")
			var bend: float=4.0+drawn*2.0
			var limbs_of: Array=[hand+Vector2(-1-drawn*2,-18)*s,hand+Vector2(bend-1,-11)*s,hand+Vector2(bend,0)*s,hand+Vector2(bend-1,11)*s,hand+Vector2(-1-drawn*2,18)*s]
			for k in 4: L(limbs_of[k],limbs_of[k+1],2.2*s,wood)
			L(limbs_of[0],limbs_of[0]+Vector2(3,-2)*s,1.8*s,wood)
			L(limbs_of[4],limbs_of[4]+Vector2(3,2)*s,1.8*s,wood)
			for k: int in [1,3]: R(Rect2(limbs_of[k]-Vector2(1.4,1)*s,Vector2(3,2)*s),Color("c43a2e") if not o.get("ice",false) else Color("bfe3ff"))
			var nock: Vector2=hand+Vector2(-2-drawn*8,0)*s
			L(limbs_of[0],nock,1,Color("e9e1cf"))
			L(nock,limbs_of[4],1,Color("e9e1cf"))
			if e.state=="windup":
				L(nock,hand+Vector2(14,0)*s,1.6,Color("cfe9fb") if o.get("ice",false) else Color("c9a46a"))
				P([hand+Vector2(13,-2.4)*s,hand+Vector2(19,0)*s,hand+Vector2(13,2.4)*s],Color("eaf6ff") if o.get("ice",false) else Color("c3cad2"))
			# The quiver on his back and the feathers in it.
			P([Vector2(-13,-43)*s,Vector2(-7,-44)*s,Vector2(-5,-27)*s,Vector2(-10,-26)*s],Color("5a3e26"))
			L(Vector2(-12,-39)*s,Vector2(-7,-40)*s,1.2*s,Color("c9a46a"))
			for k in 3: R(Rect2(Vector2(-14+k*2.6,-48-k%2*2)*s,Vector2(2,5)*s),Color("f2ece0") if k%2 else Color("c9584a") if not o.get("ice",false) else Color("9cc8e8"))
		"claws":
			for k in 3: L(hand+Vector2(1,-2+k*2)*s,hand+Vector2(6,-3+k*2.6)*s,1.2*s,Color("d6e8c8"))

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
		var crouch: float=flow(&"crouch",6.0 if e.state=="windup" else 4.0 if e.state=="recover" else 11.0 if _lies() else 0.0)+stride_bob(2.0)
		var stretch: float=flow(&"stretch",8.0 if pounce or _off_its_feet() else -2.0 if e.state=="windup" else 0.0)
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
	var fur: Color=_fur()[0]
	var shade: Color=_fur()[1]
	var leap: bool=e.state=="attack"
	var reach: float=flow(&"leap",1.0 if leap or _off_its_feet() else 0.0)
	var crouch: float=flow(&"crouch",5.0 if e.state in ["windup","thrust_windup"] else 2.0 if e.state in ["recover","combo_pause"] else 11.0 if _lies() else 0.0)
	# Calling the pack, or the ice: the head goes back.
	var howl: float=flow(&"howl",1.0 if e.state in ["slam_windup","slam"] else 0.0)
	# Running, the back arches and stretches with every bound.
	var arch: float=sin(gait)*2.2*walking
	for k in 4:
		var x: float=-14+k*9
		# Hind legs drive together, then the forelegs reach: a gallop, not a shuffle.
		var paw: Vector2=foot_step([0.0,.7,PI,PI+.7][k],6.0,1.15)*(1.0-reach)
		leg(Vector2(x,-12+crouch+(arch if k<2 else -arch)),Vector2(x+(9.0 if k>1 else -9.0)*reach,-1.0-3.0*reach)+paw,4,shade if k%2 else fur,-1.5 if k<2 else 1.0)
	# Round haunches, a drawn-in belly and a deep chest.
	P([Vector2(-20,-16+crouch+arch),Vector2(-18,-22+crouch+arch),Vector2(-12,-25+crouch+arch),Vector2(-3,-23+crouch-absf(arch)),Vector2(7,-25+crouch-arch),Vector2(16,-24+crouch-arch),Vector2(15,-13+crouch-arch),Vector2(8,-10+crouch-arch),Vector2(-3,-14+crouch-absf(arch)*.5),Vector2(-10,-11+crouch+arch),Vector2(-18,-11+crouch+arch)],fur)
	P([Vector2(-17,-12+crouch+arch),Vector2(-10,-13+crouch+arch),Vector2(-3,-16+crouch-absf(arch)*.5),Vector2(8,-13+crouch-arch),Vector2(8,-10+crouch-arch),Vector2(-3,-14+crouch-absf(arch)*.5),Vector2(-10,-11+crouch+arch)],shade)
	L(Vector2(-12,-20+crouch+arch),Vector2(-9,-14+crouch+arch),1.2,shade)
	# The thick ruff around the neck, and the raised hair of the shoulders.
	P([Vector2(6,-26+crouch-arch),Vector2(2,-29+crouch-arch),Vector2(1,-22+crouch-arch),Vector2(5,-19+crouch-arch),Vector2(3,-14+crouch-arch),Vector2(9,-13+crouch-arch),Vector2(11,-8+crouch-arch),Vector2(16,-13+crouch-arch),Vector2(18,-25+crouch-arch),Vector2(11,-30+crouch-arch)],fur)
	for k in 2: L(Vector2(6+k*5,-22+crouch-arch),Vector2(7+k*4.4,-14+crouch-arch),1.2,shade)
	crouch-=arch
	# Head with snout and ears; the jaw drops for the bite.
	P([Vector2(9-howl*3.0,-26+crouch),Vector2(11-howl*8.0,-35+crouch),Vector2(15-howl*4.0,-27+crouch-howl*2.0)],shade.darkened(.2))
	P([Vector2(12,-27+crouch-howl*3.0),Vector2(20-howl*3.0,-26+crouch-howl*9.0),Vector2(26-howl*3.0,-22+crouch-howl*15.0),Vector2(31-howl*2.0,-20+crouch-howl*16.0),Vector2(30-howl*2.0,-16+crouch-howl*14.0),Vector2(14,-14+crouch)],fur)
	P([Vector2(20-howl*3.0,-18+crouch-howl*10.0),Vector2(31-howl*2.0,-18+crouch-howl*15.0),Vector2(29-howl*2.0,-15+crouch-howl*13.0),Vector2(16,-14+crouch)],shade)
	P([Vector2(13-howl*3.0,-26+crouch),Vector2(16-howl*8.0,-36+crouch),Vector2(20-howl*4.0,-26+crouch-howl*2.0)],fur)
	L(Vector2(16-howl*7.0,-32+crouch),Vector2(17-howl*5.0,-27+crouch-howl),1.4,Color("c98a94"))
	C(Vector2(31-howl*2.0,-19+crouch-howl*16.0),1.7,Color("1a161c"))
	_beast_extras(crouch)
	if leap: P([Vector2(16,-15),Vector2(30,-12),Vector2(18,-11)],shade)
	var tail: float=crouch+arch*2.0
	var wag: float=sin(e.age*8)*2+walking*5.0
	# A heavy tail: it hangs while he waits and streams out behind him when he runs.
	var hang: float=10.0*(1.0-maxf(reach,walking))
	P([Vector2(-16,-24+tail),Vector2(-24,-25+tail+hang*.3+wag*.4),Vector2(-31,-23+tail+hang*.8+wag*.8),Vector2(-36-reach*3.0+hang*.3,-19+tail+hang+wag),Vector2(-29,-17+tail+hang*.7+wag*.6),Vector2(-19,-17+tail)],fur)
	P([Vector2(-25,-20+tail+hang*.4+wag*.5),Vector2(-36-reach*3.0+hang*.3,-19+tail+hang+wag),Vector2(-29,-17+tail+hang*.7+wag*.6),Vector2(-22,-17+tail+hang*.1)],shade)
	_flush()
	DR(Rect2(Vector2(22-howl*3.0,-23+crouch-howl*7.0),Vector2(2,2)),e.profile.accent)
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
	for k in 3: L(Vector2(-6+k*5,-30),Vector2(-7+k*5+sway*.6-tail*.3,-8+k*2),1.2,shade)
	# The sash, tied in front as it is for the dead.
	P([Vector2(-10,-30),Vector2(10,-30),Vector2(10.6,-25),Vector2(-10.6,-25)],shade.darkened(.14))
	L(Vector2(6,-27),Vector2(8+sway*.5,-16),2.0,shade.darkened(.14))
	# Long hair over the face; it parts when the ghost wails.
	C(Vector2(1,-46),7,hair)
	P([Vector2(-6,-48),Vector2(8,-48),Vector2(9,-29),Vector2(6,-25),Vector2(4,-29),Vector2(1,-23),Vector2(-2,-28),Vector2(-5,-21),Vector2(-8,-26)],hair)
	for k in 4: L(Vector2(-5+k*3.6,-44),Vector2(-6+k*3.8+sway*.4,-27+k%2*3),.9,Color("2c2c3a"))
	# A face as white as paper behind it, and the white triangle on the brow.
	P([Vector2(3,-46),Vector2(8,-46),Vector2(8,-38),Vector2(4,-36)],Color("d8e4ea"))
	P([Vector2(1,-50),Vector2(8,-50),Vector2(5,-55)],Color("f6f9fb"))
	L(Vector2(-6,-49),Vector2(8,-49.5),1.4,Color("f6f9fb"))
	var reach: float=flow(&"reach",6.0 if wail else 2.0 if dive else 0.0)
	# Wide sleeves, and hands that hang from the wrists.
	var wrist: Vector2=Vector2(14+reach,-32+(2 if not dive else -2)-reach*.6)
	P([Vector2(2,-38),wrist+Vector2(0,-2),wrist+Vector2(-1,9+sway*.4),Vector2(2,-27)],robe)
	L(wrist+Vector2(-2,2),wrist+Vector2(-2,8+sway*.4),1.2,shade)
	L(wrist,wrist+Vector2(4,1),2.4,Color("dfe6ec"))
	for k in 3: L(wrist+Vector2(3+k*.8,1),wrist+Vector2(3.4+k*1.4,6-k),1.0,Color("dfe6ec"))
	_flush()
	if wail:
		DR(Rect2(Vector2(4,-44),Vector2(4,3)),Color("bfe3ff"))
		DR(Rect2(Vector2(5,-40),Vector2(3,4)),Color("101018"))
	else: DR(Rect2(Vector2(5,-43),Vector2(3,1)),Color("4a5a78"))
	# Two small lights go with every ghost.
	for k in 2:
		var angle: float=e.age*1.6+k*PI
		var at:=Vector2(cos(angle)*22.0,-34+sin(angle*1.3)*8.0)
		DP([at+Vector2(-2,1),at+Vector2(0,-6-sin(e.age*9.0+k)*1.5),at+Vector2(2,1),at+Vector2(0,3)],Color(.56,.84,1.0,.62))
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
