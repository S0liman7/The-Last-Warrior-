extends Node2D
## The ronin's status panel: health seals, the Ki bar, dash readiness and the skill icons.
## Interface fills the values each frame; drawing is plain primitives in a pixel style.
## The health seals are in the signature colour of his look (crimson for the Old Ronin).
var CRIMSON:=Color("d8434e")
var CRIMSON_DARK:=Color("5a1e2a")
const GOLD:=Color("f2c66d")
const GOLD_DARK:=Color("6b5226")
const INK:=Color("12161f")
const DIM:=Color("3b4350")
const PAPER:=Color("efe6d2")
const SKILL_ORDER: Array[String]=["air_dash","wall_jump","spirit_slash","double_jump"]
var hp: int=5
var maximum: int=5
var ki: float=0.0
var ki_maximum: float=100.0
var heavy_cost: float=25.0
var skill_cost: float=30.0
var dash_ready: bool=true
var skills: Array[String]=[]
var time: float=0.0
var shown_ki: float=0.0
## Seconds left on the red flash shown when a Ki move is pressed without enough Ki.
var deny_left: float=0.0

func deny() -> void:
	deny_left=.45

## Colours the health seals in a look's signature colour.
func use_identity(look: CharacterIdentity) -> void:
	if look==null: return
	CRIMSON=look.signature
	CRIMSON_DARK=look.signature.darkened(.62)

func _process(delta: float) -> void:
	time+=delta
	deny_left=maxf(0.0,deny_left-delta)
	# The bar eases toward the real value so gains and costs read as motion.
	shown_ki=move_toward(shown_ki,ki,delta*ki_maximum*1.6)
	queue_redraw()

func pitch() -> float:
	# Extra seals (relaxed route, mini-boss rewards) sit closer so up to eleven fit the panel.
	if maximum<=5: return 30.0
	return 26.0 if maximum<=8 else 20.0

func _draw() -> void:
	_draw_health()
	_draw_ki(Vector2(0,36))
	_draw_icons(Vector2(0,58))

func _draw_health() -> void:
	var r: float=11.0 if maximum<=8 else 9.0
	for i in maximum:
		var at:=Vector2(i*pitch()+11,11)
		var full: bool=i<hp
		# A lacquered diamond seal: dark rim, crimson face, a pale glint.
		var outer:=PackedVector2Array([at+Vector2(0,-r),at+Vector2(r,0),at+Vector2(0,r),at+Vector2(-r,0)])
		var inner:=PackedVector2Array([at+Vector2(0,-r+4),at+Vector2(r-4,0),at+Vector2(0,r-4),at+Vector2(-r+4,0)])
		draw_colored_polygon(outer,INK)
		draw_colored_polygon(inner,CRIMSON if full else DIM)
		if full:
			draw_rect(Rect2(at+Vector2(-3,-4),Vector2(2,2)),Color(1,.85,.8,.9))
			if hp==1:
				var pulse: float=.45+.35*sin(time*5.5)
				draw_polyline(PackedVector2Array([at+Vector2(0,-14),at+Vector2(14,0),at+Vector2(0,14),at+Vector2(-14,0),at+Vector2(0,-14)]),Color(CRIMSON,pulse),2.0)
		else:
			draw_line(at+Vector2(-3,-3),at+Vector2(3,3),INK,1.0)

func _draw_ki(at: Vector2) -> void:
	var font: Font=ThemeDB.fallback_font
	draw_string(font,at+Vector2(0,10),"KI",HORIZONTAL_ALIGNMENT_LEFT,-1,13,GOLD)
	var bar:=Rect2(at+Vector2(26,0),Vector2(212,11))
	draw_rect(bar.grow(2),INK)
	draw_rect(bar,GOLD_DARK)
	var ratio: float=clampf(shown_ki/maxf(ki_maximum,1.0),0.0,1.0)
	var fill:=Rect2(bar.position,Vector2(bar.size.x*ratio,bar.size.y))
	var ready: bool=ki>=heavy_cost
	draw_rect(fill,GOLD if ready else GOLD.darkened(.25))
	draw_rect(Rect2(fill.position,Vector2(fill.size.x,3)),Color(1,.95,.75,.55))
	# Notches mark what the current Ki can pay for: the Iaido Strike and the Spirit Slash.
	for cost in [heavy_cost,skill_cost]:
		var x: float=bar.position.x+bar.size.x*cost/ki_maximum
		draw_line(Vector2(x,bar.position.y-2),Vector2(x,bar.end.y+2),PAPER if ki>=cost else DIM,1.0)
	if ki>=ki_maximum:
		draw_rect(bar.grow(3),Color(GOLD,.35+.25*sin(time*7)),false,1.5)
	if deny_left>0:
		draw_rect(bar.grow(3),Color(CRIMSON,deny_left/.45),false,2.0)

func _draw_icons(at: Vector2) -> void:
	_icon_frame(at,dash_ready,Color("bfe3ff"))
	_dash_icon(at+Vector2(11,11),Color("bfe3ff") if dash_ready else DIM)
	for index in SKILL_ORDER.size():
		var id: String=SKILL_ORDER[index]
		var origin: Vector2=at+Vector2(36+index*28,0)
		var learned: bool=skills.has(id)
		var colour: Color=PAPER if learned else DIM
		if id=="spirit_slash" and learned and ki>=skill_cost: colour=Color("9fe8ff")
		_icon_frame(origin,learned,colour)
		var c: Vector2=origin+Vector2(11,11)
		match id:
			"air_dash":
				draw_line(c+Vector2(-6,2),c+Vector2(5,-3),colour,2.0)
				draw_line(c+Vector2(5,-3),c+Vector2(1,-5),colour,2.0)
				draw_line(c+Vector2(5,-3),c+Vector2(2,1),colour,2.0)
				draw_line(c+Vector2(-7,6),c+Vector2(-2,4),Color(colour,.6),1.0)
			"wall_jump":
				draw_rect(Rect2(c+Vector2(-7,-7),Vector2(3,14)),colour)
				draw_line(c+Vector2(-3,5),c+Vector2(5,-5),colour,2.0)
				draw_line(c+Vector2(5,-5),c+Vector2(1,-5),colour,2.0)
				draw_line(c+Vector2(5,-5),c+Vector2(5,-1),colour,2.0)
			"spirit_slash":
				draw_arc(c+Vector2(-3,0),7,-1.1,1.1,10,colour,2.0)
				draw_arc(c+Vector2(-5,0),5,-1.0,1.0,8,Color(colour,.6),1.0)
			"double_jump":
				for row in 2:
					var y: float=2.0-row*6.0
					draw_polyline(PackedVector2Array([c+Vector2(-5,y+3),c+Vector2(0,y-2),c+Vector2(5,y+3)]),colour,2.0)
		if not learned:
			draw_rect(Rect2(origin+Vector2(15,15),Vector2(5,5)),INK)

func _icon_frame(at: Vector2,lit: bool,colour: Color) -> void:
	draw_rect(Rect2(at,Vector2(22,22)),INK)
	draw_rect(Rect2(at+Vector2(1,1),Vector2(20,20)),Color(colour,.18) if lit else Color(.1,.12,.16,.9))
	draw_rect(Rect2(at,Vector2(22,22)),Color(colour,.8) if lit else DIM,false,1.0)

func _dash_icon(c: Vector2,colour: Color) -> void:
	for row in 3:
		var y: float=-5.0+row*5.0
		draw_line(c+Vector2(-7+row*2,y),c+Vector2(5-row,y),Color(colour,1.0-row*.25),2.0)
	draw_line(c+Vector2(3,-7),c+Vector2(7,0),colour,2.0)
	draw_line(c+Vector2(7,0),c+Vector2(3,7),colour,2.0)
