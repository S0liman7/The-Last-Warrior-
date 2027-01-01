class_name NightFigure
extends PixelFigure
## What the figures of the night parade share: the shadow on the ground, the white flash of a hit, the
## stars of a stagger, and small values that flow from pose to pose. Each figure only has to draw its
## body (_body(), with xform() and _flush() like every other figure), and what is left to see of it
## while it is out of sight (_away()).
var b
## Half the width of its shadow (px), and the height at which the stars of a stagger turn.
var shadow: float=26.0
var crown: float=80.0
## How much it is out of breath now, 0..1.
var winded: float=0.0

func _ready() -> void:
	b=get_parent()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	use_identity(b.profile.identity if b.profile.identity!=null else CharacterIdentity.find(b.profile.id))
	shows_wear=true

func _process(_delta: float) -> void:
	queue_redraw()

func _body() -> void: pass
func _away() -> void: pass

func _draw() -> void:
	if not is_instance_valid(b) or not b.is_node_ready(): return
	modulate.a=1.0
	flash=1.0 if b.health.immune_left>.06 and not b.health.dead else 0.0
	if b.vanished:
		_away()
		_flush()
		xform(Vector2.ZERO)
		_landing_mark()
		return
	_shade()
	_landing_mark()
	winded=flow(&"winded",1.0 if owner_winded() else 0.0)
	_body()
	if b.state=="staggered":
		xform(Vector2.ZERO)
		for i in 3:
			var angle: float=b.age*6.0+i*TAU/3.0
			DR(Rect2(Vector2(cos(angle)*16,-crown+sin(angle)*5)-Vector2(2,2),Vector2(4,4)),Color("fff1c2"))
	_flush()
	xform(Vector2.ZERO)

## Its shadow stays on the floor and grows paler the higher it is.
func _shade() -> void:
	var height: float=maxf(0.0,b.floor_y-b.position.y)
	var wide: float=shadow*(1.0-clampf(height/900.0,0.0,.45))
	draw_colored_polygon(PackedVector2Array([Vector2(-wide,height),Vector2(-wide*.6,height-3),Vector2(wide*.6,height-3),Vector2(wide,height),Vector2(wide*.6,height+3),Vector2(-wide*.6,height+3)]),Color(0,0,0,.4*(1.0-clampf(height/420.0,0.0,.7))))

## The mark under a hand, a skull or a whole ape in the air, red when the blow costs two seals.
func _landing_mark() -> void:
	var spot: Vector2=b.landing()
	if spot.y<=0.0: return
	var c: Color=Color("ff5a44") if b.heavy(b.action) else b.signature()
	var at:=Vector2(spot.x-b.position.x,b.floor_y-b.position.y)
	var near: float=warned() if b.state=="telegraph" else 1.0
	var half: float=spot.y*.5
	draw_colored_polygon(PackedVector2Array([at+Vector2(-half*.9,0),at+Vector2(-half*.5,-5),at+Vector2(half*.5,-5),at+Vector2(half*.9,0),at+Vector2(half*.5,4),at+Vector2(-half*.5,4)]),Color(0,0,0,.25+.3*near))
	draw_rect(Rect2(at+Vector2(-half,-3),Vector2(half*2.0,3)),Color(c,.3+.55*near))
	for side in [-1,1]: draw_rect(Rect2(at+Vector2(side*half-1,-11),Vector2(3,11)),Color(c,.9))

# --- What it is doing -----------------------------------------------------------------------------
## True while it warns of a move or makes it.
func on(name: String) -> bool: return b.action==name and b.state in ["telegraph","attack"]
func warns(name: String) -> bool: return b.action==name and b.state=="telegraph"
func strikes(name: String) -> bool: return b.action==name and b.state=="attack"
## 0..1 through the warning, and through the move itself.
func warned() -> float: return clampf(b.clock/b.current_telegraph(),0,1) if b.state=="telegraph" else 0.0
func struck() -> float: return clampf(b.clock/maxf(b.attack_time(b.action),.01),0,1) if b.state=="attack" else 0.0
## 1 while `yes`, flowing there and back.
func ease_to(part: StringName,yes: bool,pace: float=0.0) -> float: return flow(part,1.0 if yes else 0.0,pace)

## A shape given once, moved, turned and scaled (for plates, masks and other rigid pieces).
func turned(points: Array,at: Vector2,angle: float=0.0,size: Vector2=Vector2.ONE) -> Array:
	return points.map(func(v: Vector2) -> Vector2: return at+(v*size).rotated(angle))

## A flat round shape seen from the side (a lid, a dish, a cloud's belly): `corners` points.
func oval(at: Vector2,half: Vector2,angle: float=0.0,corners: int=12) -> Array:
	var points: Array=[]
	for k in corners: points.append(at+(Vector2.from_angle(TAU*k/corners)*half).rotated(angle))
	return points
