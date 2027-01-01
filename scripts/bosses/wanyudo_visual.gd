extends PixelFigure
## Wanyūdō in the ronin's pixel style: a great ox-cart wheel wrapped in flame, its rim and spokes
## turning as it rolls, with a horned demon's face fixed upright in the hub. Toppled against a
## wall it lies on its side, the flames burning low. Opening: it stands still and smokes, its flames
## almost out, the face gasping.
var b
var WOOD:=Color("4a2e1e")
var WOOD_LIGHT:=Color("6e4a2e")
var IRON:=Color("2e2a30")
var FACE:=Color("b8302a")
var FACE_DARK:=Color("7a1a16")
const RADIUS: float=34.0
## How fast it turns over in the air (radians per second).
const COIN: float=7.5

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find(b.profile.id))
	shows_wear=true

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	var dying: bool=b.health.dead
	flash=1.0 if b.health.immune_left>.06 else 0.0
	modulate.a=1.0
	var t: float=b.age
	var toppled: bool=b.state=="staggered"
	var hub:=Vector2(0,-RADIUS-2)
	cast_shadow(30.0)
	if toppled:
		# Fallen flat: an ellipse of wood with the face looking up, flames low. Launched it turns over and over
		# like a coin.
		var coin: float=flow(&"coin",absf(sin(b.tumble.clock*COIN)) if b.tumble.part=="air" else 0.0,40.0)
		xform(Vector2(0,lerpf(-10.0,-RADIUS-2,coin))+taunt_hop(),0.0,Vector2(1,lerpf(.32,1.0,coin)))
		hub=Vector2.ZERO
	# Flames around the rim (bigger while it threatens).
	var winded: bool=owner_winded()
	var fierce: float=flow(&"fierce",.5 if toppled else .22 if winded else 1.4 if b.state in ["telegraph","attack"] else 1.0,8.0)
	for k in 14:
		var angle: float=k*TAU/14+t*2
		var lick: float=(10+6*sin(t*12+k*1.7))*fierce
		var base: Vector2=hub+Vector2.from_angle(angle)*RADIUS
		var tip: Vector2=hub+Vector2.from_angle(angle)*(RADIUS+lick)+Vector2(0,-lick*.6)
		draw_colored_polygon(PackedVector2Array([base+Vector2.from_angle(angle+1.6)*5,tip,base+Vector2.from_angle(angle-1.6)*5]),Color(1,.45+.2*sin(t*9+k),.15,.85))
	# Rim, iron band and turning spokes, with the dark gaps between them.
	C(hub,RADIUS,Color("1a100c"))
	_flush()
	# Spokes like oars, then the rim in eight curved planks with an iron tyre and its nails. Spokes break
	# first; later a whole plank is gone, and fire fills the gap.
	for k in 8:
		var angle: float=b.spin+k*TAU/8
		var along:=Vector2.from_angle(angle)
		var over: Vector2=along.orthogonal()
		if k in [1,4] and worn(&"spokes",.34,hub+along*20.0,WOOD_LIGHT) or k==6 and worn(&"spoke",.58,hub+along*20.0,WOOD_LIGHT):
			P([hub+along*11+over*2.4,hub+along*17+over*2.8,hub+along*15,hub+along*18-over*2.6,hub+along*11-over*2.4],WOOD_LIGHT)
			continue
		P([hub+along*11+over*1.8,hub+along*19+over*3.2,hub+along*(RADIUS-6)+over*2.0,hub+along*(RADIUS-6)-over*2.0,hub+along*19-over*3.2,hub+along*11-over*1.8],WOOD_LIGHT)
		L(hub+along*13,hub+along*(RADIUS-8),1.0,WOOD)
	for k in 8:
		if k==3 and worn(&"plank",.68,hub+Vector2.from_angle(b.spin+(k+.5)*TAU/8)*RADIUS,WOOD): continue
		var outer: Array=[]
		var inner: Array=[]
		for q in 4:
			var angle: float=b.spin+(k+.02+q*.32)*TAU/8
			outer.append(hub+Vector2.from_angle(angle)*(RADIUS-1))
			inner.push_front(hub+Vector2.from_angle(angle)*(RADIUS-9))
		P(outer+inner,WOOD if k%2 else WOOD.lightened(.07))
		for q in 3: L(outer[q]*1.0,outer[q+1],2.8,IRON)
		R(Rect2(hub+Vector2.from_angle(b.spin+(k+.28)*TAU/8)*(RADIUS-5)-Vector2(1.2,1.2),Vector2(2.4,2.4)),Color("8a8490"))
		R(Rect2(hub+Vector2.from_angle(b.spin+(k+.72)*TAU/8)*(RADIUS-5)-Vector2(1.2,1.2),Vector2(2.4,2.4)),Color("8a8490"))
	# The demon's face in the hub, always upright: a beard of flame, horns, heavy brows, a broad nose.
	var beard: Array=[hub+Vector2(-13,1)]
	for k in 7: beard.append(hub+Vector2(-11+k*3.7,(20.0 if k%2 else 13.0)+sin(t*11+k*1.9)*2.0*fierce))
	beard.append(hub+Vector2(13,1))
	P(beard,Color("e8742a"))
	C(hub,13,FACE)
	P([hub+Vector2(-11,-5),hub+Vector2(-17,-12),hub+Vector2(-18,-23),hub+Vector2(-12,-16),hub+Vector2(-5,-11)],Color("e9e1cf"))
	if worn(&"horn",.82,hub+Vector2(15,-17),Color("e9e1cf")): P([hub+Vector2(5,-11),hub+Vector2(10,-16),hub+Vector2(12,-12),hub+Vector2(11,-5)],Color("e9e1cf"))
	else: P([hub+Vector2(5,-11),hub+Vector2(12,-16),hub+Vector2(18,-23),hub+Vector2(17,-12),hub+Vector2(11,-5)],Color("e9e1cf"))
	for side in [-1,1]: L(hub+Vector2(side*10.6,-12),hub+Vector2(side*15.6,-13.6),1.1,Color("9a8a6a"))
	P([hub+Vector2(-10,-8),hub+Vector2(-1,-4.4),hub+Vector2(-2,-2.4),hub+Vector2(-10,-4.6)],FACE_DARK)
	P([hub+Vector2(10,-8),hub+Vector2(1,-4.4),hub+Vector2(2,-2.4),hub+Vector2(10,-4.6)],FACE_DARK)
	P([hub+Vector2(-3,-2),hub+Vector2(3,-2),hub+Vector2(4.6,3),hub+Vector2(-4.6,3)],FACE)
	for side in [-1,1]: L(hub+Vector2(side*6,1.6),hub+Vector2(side*10.4,4.6),1.2,FACE_DARK)
	# (Out of breath, the mouth gapes and the eyes are half shut.)
	var gape: float=flow(&"gape",3.0-panting()*1.5 if winded else 0.0)
	R(Rect2(hub+Vector2(-8,4),Vector2(16,4+gape)),FACE_DARK)
	_flush()
	var eye: Color=Color("ffe14a") if b.state=="telegraph" else Color("ffb43a")
	var lid: float=2.0 if winded else 0.0
	DR(Rect2(hub+Vector2(-7,-4+lid),Vector2(4,3-lid)),eye)
	DR(Rect2(hub+Vector2(3,-4+lid),Vector2(4,3-lid)),eye)
	breath_puffs(hub+Vector2(6,8),1.7,Color(.75,.72,.74,.85))
	for side in [-1,1]: DP([hub+Vector2(side*6-1.6,8+gape),hub+Vector2(side*6+1.6,8+gape),hub+Vector2(side*6,2)],Color("f2ede0"))
	for k in 3: DR(Rect2(hub+Vector2(-3.4+k*2.6,4),Vector2(1.6,1.8)),Color("f2ede0"))
	_flush()
	xform(Vector2.ZERO)
	if toppled:
		for i in 3:
			var angle: float=t*6.0+i*TAU/3.0
			draw_rect(Rect2(Vector2(cos(angle)*16,-46+sin(angle)*4)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
