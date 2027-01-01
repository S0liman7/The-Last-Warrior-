extends Node2D
## The ronin's status panel: health seals, the Spirit bar, dash readiness, and the moves that cost Spirit.
## (In the code Spirit has its first name: Ki.)
## Interface fills the values each frame; drawing is plain primitives in a pixel style.
## The health seals are in the signature colour of his look (crimson for the Old Ronin).
var CRIMSON:=Color("d8434e")
var CRIMSON_DARK:=Color("5a1e2a")
const GOLD:=Color("f2c66d")
const GOLD_DARK:=Color("6b5226")
const INK:=Color("12161f")
const DIM:=Color("3b4350")
const PAPER:=Color("efe6d2")
## The row of moves: one every so many pixels, and the three skills in the blue of their wave.
const ICON_STEP: float=34.0
const SPIRIT_SKILLS: Array[String]=["spirit_slash","dash_slash","whirlwind"]
var hp: int=5
var maximum: int=5
var ki: float=0.0
var ki_maximum: float=100.0
## What each move costs (Player.ki_costs()).
var costs: Dictionary={"iaido":25.0,"spirit_slash":25.0,"dash_slash":30.0,"whirlwind":50.0}
var dash_ready: bool=true
## Healing Breaths left until the next shrine, and how many he can hold.
var breaths: int=3
var breaths_maximum: int=3
## Seconds left on the flash shown when he kneels without a breath left.
var breathless_left: float=0.0
var skills: Array[String]=[]
## The secret arts he wears ("" for an empty place).
var arts: Array[String]=["","",""]
var time: float=0.0
var shown_ki: float=0.0
## Seconds left on the red flash shown when a Ki move is pressed without enough Ki.
var deny_left: float=0.0
## What the panel showed when it was last drawn.
var drawn: Array=[]
## Health seals that are breaking now: {"seal" its place in the row, "age" seconds}. Each takes
## `breaking` seconds (set by Interface).
var cracks: Array[Dictionary]=[]
var breaking: float=.7
var seen_hp: int=0
var seen_maximum: int=0

func _ready() -> void:
	Controls.bindings_changed.connect(queue_redraw)

func deny() -> void:
	deny_left=.45

func deny_breath() -> void:
	breathless_left=.6

## Colours the health seals in a look's signature colour.
func use_identity(look: CharacterIdentity) -> void:
	if look==null: return
	CRIMSON=look.signature
	CRIMSON_DARK=look.signature.darkened(.62)
	queue_redraw()

func _process(delta: float) -> void:
	time+=delta
	deny_left=maxf(0.0,deny_left-delta)
	breathless_left=maxf(0.0,breathless_left-delta)
	# The bar eases toward the real value so gains and costs read as motion.
	shown_ki=move_toward(shown_ki,ki,delta*ki_maximum*1.6)
	_watch_seals(delta)
	# The panel is drawn again only when something on it has changed, or while something pulses.
	var now: Array=[hp,maximum,ki,shown_ki,ki_maximum,dash_ready,skills.size(),arts.duplicate(),deny_left,Controls.gamepad,costs,breaths,breaths_maximum,breathless_left]
	if now!=drawn or hp==1 or ki>=ki_maximum or not cracks.is_empty():
		drawn=now
		queue_redraw()

## A seal that was there a moment ago and is gone now has been broken.
func _watch_seals(delta: float) -> void:
	for crack in cracks: crack.age+=delta
	if cracks.any(func(crack: Dictionary) -> bool: return crack.age>=breaking):
		cracks=cracks.filter(func(crack: Dictionary) -> bool: return crack.age<breaking)
		queue_redraw()
	if hp<seen_hp and maximum==seen_maximum:
		for seal in range(hp,seen_hp): cracks.append({"seal":seal,"age":0.0})
		Sound.play("seal_crack",-5,1.0,true)
	seen_hp=hp
	seen_maximum=maximum

func pitch() -> float:
	# Extra seals (relaxed route, mini-boss rewards) sit closer so up to eleven fit the panel.
	if maximum<=5: return 30.0
	return 26.0 if maximum<=8 else 20.0

func _draw() -> void:
	_draw_health()
	_draw_ki(Vector2(0,34))
	if skills.has("healing_breath"): _draw_breaths(Vector2(0,51))
	_draw_icons(Vector2(0,70))
	_draw_arts(Vector2(0,131))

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
	for crack in cracks: _draw_crack(Vector2(crack.seal*pitch()+11,11),r,crack.age/breaking)

## White-hot and split at first (the freeze of the blow holds this picture), then the two halves of the
## seal come apart and fall.
func _draw_crack(at: Vector2,r: float,share: float) -> void:
	var split: Array[Vector2]=[Vector2(1,-r),Vector2(3,-r*.35),Vector2(-3,r*.25),Vector2(0,r)]
	var fallen: float=maxf(0.0,share-.12)
	var hot: float=clampf(1.0-share*6.0,0.0,1.0)
	for side in [-1.0,1.0]:
		var half:=PackedVector2Array(split)
		half.append(Vector2(r*side,0))
		draw_set_transform(at+Vector2(side*(1.5+fallen*16.0),fallen*fallen*90.0),side*fallen*1.6,Vector2.ONE*(1.0+hot*.35))
		draw_colored_polygon(half,Color(CRIMSON.lerp(Color.WHITE,hot),1.0-fallen))
	draw_set_transform(at,0.0,Vector2.ONE*(1.0+hot*.35))
	if hot>0.0:
		draw_polyline(PackedVector2Array(split),INK,2.0)
		for index in 6:
			var ray:=Vector2.from_angle(index*TAU/6.0+.3)
			draw_line(ray*(r+3),ray*(r+5+7*hot),Color(1,1,1,hot),1.5)
	draw_set_transform(Vector2.ZERO)

## One small flame for each Healing Breath he has left; a shrine lights them all again.
func _draw_breaths(at: Vector2) -> void:
	var green:=Color("a8f0c0")
	var short: float=breathless_left/.6
	draw_string(ThemeDB.fallback_font,at+Vector2(0,10),"BREATH",HORIZONTAL_ALIGNMENT_LEFT,-1,10,green.lerp(CRIMSON.lightened(.2),short))
	for i in breaths_maximum:
		var x: float=52.0+i*15.0
		var lit: bool=i<breaths
		var flame:=PackedVector2Array([at+Vector2(x,-1),at+Vector2(x+4,5),at+Vector2(x+3.4,9),at+Vector2(x,11.5),at+Vector2(x-3.4,9),at+Vector2(x-4,5)])
		var rim:=PackedVector2Array([at+Vector2(x,-3.6),at+Vector2(x+5.6,4.6),at+Vector2(x+4.6,10),at+Vector2(x,13),at+Vector2(x-4.6,10),at+Vector2(x-5.6,4.6)])
		draw_colored_polygon(rim,INK)
		draw_colored_polygon(flame,green if lit else DIM.lerp(CRIMSON,short))
		if lit: draw_colored_polygon(PackedVector2Array([at+Vector2(x,4),at+Vector2(x+2,7.4),at+Vector2(x,10),at+Vector2(x-2,7.4)]),Color("f2fff4"))

func _draw_ki(at: Vector2) -> void:
	var font: Font=ThemeDB.fallback_font
	draw_string(font,at+Vector2(0,10),"SPIRIT",HORIZONTAL_ALIGNMENT_LEFT,-1,12,GOLD)
	var bar:=Rect2(at+Vector2(48,0),Vector2(200,11))
	draw_rect(bar.grow(2),INK)
	draw_rect(bar,GOLD_DARK)
	var ratio: float=clampf(shown_ki/maxf(ki_maximum,1.0),0.0,1.0)
	var fill:=Rect2(bar.position,Vector2(bar.size.x*ratio,bar.size.y))
	var ready: bool=ki>=float(costs.iaido)
	draw_rect(fill,GOLD if ready else GOLD.darkened(.25))
	draw_rect(Rect2(fill.position,Vector2(fill.size.x,3)),Color(1,.95,.75,.55))
	# Notches mark what the current Ki can pay for: every move he knows.
	for id: String in costs:
		if id!="iaido" and not skills.has(id) and not arts.has(id): continue
		var cost: float=costs[id]
		var x: float=bar.position.x+bar.size.x*cost/ki_maximum
		draw_line(Vector2(x,bar.position.y-2),Vector2(x,bar.end.y+2),PAPER if ki>=cost else DIM,1.0)
	if ki>=ki_maximum:
		draw_rect(bar.grow(3),Color(GOLD,.35+.25*sin(time*7)),false,1.5)
	if deny_left>0:
		draw_rect(bar.grow(3),Color(CRIMSON,deny_left/.45),false,2.0)

## The dash, then every move that costs Spirit, each lit while it can be paid for, with its button below.
func _draw_icons(at: Vector2) -> void:
	_icon(at,"dash",dash_ready,Color("bfe3ff"),"{dash}")
	var x: float=ICON_STEP+3.0
	for id in RoninSkills.KI_MOVES:
		if id!="iaido" and not skills.has(id): continue
		_icon(at+Vector2(x,0),id,ki>=float(costs.get(id,0.0)),Color("9fe8ff") if id in SPIRIT_SKILLS else GOLD if id!="healing_breath" else Color("a8f0c0"),RoninSkills.KI_KEYS[id])
		x+=ICON_STEP

## The three places of the art button. An empty place stays dark.
func _draw_arts(at: Vector2) -> void:
	if arts==["","",""]: return
	for place in RoninArts.SLOTS:
		var id: String=arts[place]
		var spot: Vector2=at+Vector2(place*46,0)
		var ready: bool=not id.is_empty() and ki>=float(costs.get(id,0.0))
		var light: Color=RoninArts.light(id)
		_icon_frame(spot,ready,light)
		if not id.is_empty(): RoninArts.draw_icon(self,id,spot+Vector2(11,11),15.5,light if ready else Color("7a8494"))
		draw_string(ThemeDB.fallback_font,spot+Vector2(-12,34),Controls.short_text(RoninArts.KEYS[place]),HORIZONTAL_ALIGNMENT_CENTER,46,10,PAPER if ready else Color("7a8494"))

func _icon(at: Vector2,id: String,ready: bool,colour: Color,keys: String) -> void:
	_icon_frame(at,ready,colour)
	RoninSkills.draw_icon(self,id,at+Vector2(11,11),14.5,colour if ready else Color("7a8494"))
	draw_string(ThemeDB.fallback_font,at+Vector2(-10,34),Controls.short_text(keys),HORIZONTAL_ALIGNMENT_CENTER,42,10,PAPER if ready else Color("7a8494"))

func _icon_frame(at: Vector2,lit: bool,colour: Color) -> void:
	draw_rect(Rect2(at,Vector2(22,22)),INK)
	draw_rect(Rect2(at+Vector2(1,1),Vector2(20,20)),Color(colour,.18) if lit else Color(.1,.12,.16,.9))
	draw_rect(Rect2(at,Vector2(22,22)),Color(colour,.8) if lit else DIM,false,1.0)
