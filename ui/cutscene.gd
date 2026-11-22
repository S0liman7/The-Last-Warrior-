extends Node2D
## A short cutscene of painted panels with a line of text under each, in the game's flat
## pixel style. Panels are [illustration id, text]. advance() finishes the line being written,
## then turns to the next panel; `finished` fires after the last one.
signal finished
const FRAME:=Rect2(260,60,760,400)
const REVEAL_SPEED:=70.0
var panels: Array=[]
var index: int=0
var age: float=0.0
var text_label: Label
var count_label: Label

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	text_label=Label.new()
	text_label.position=Vector2(270,480)
	text_label.size=Vector2(740,110)
	text_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	text_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text_label.visible_characters_behavior=TextServer.VC_CHARS_AFTER_SHAPING
	text_label.add_theme_font_size_override("font_size",21)
	text_label.add_theme_color_override("font_color",Color("ece2cf"))
	text_label.add_theme_color_override("font_shadow_color",Color(0,0,0,.8))
	text_label.add_theme_constant_override("shadow_offset_y",2)
	add_child(text_label)
	count_label=Label.new()
	count_label.position=Vector2(270,600)
	count_label.size=Vector2(200,24)
	count_label.add_theme_font_size_override("font_size",13)
	count_label.add_theme_color_override("font_color",Color("9dafba"))
	add_child(count_label)
	_show()

func _show() -> void:
	age=0.0
	text_label.text=str(panels[index][1]) if index<panels.size() else ""
	text_label.visible_characters=0
	count_label.text="%d / %d" % [index+1,panels.size()]
	Sound.play("paper_turn",-16)

func advance() -> void:
	if text_label.visible_characters>=0:
		text_label.visible_characters=-1
		return
	index+=1
	if index>=panels.size():
		finished.emit()
		return
	_show()

func _process(delta: float) -> void:
	age+=delta
	if text_label.visible_characters>=0:
		var shown: int=int(age*REVEAL_SPEED)
		text_label.visible_characters=-1 if shown>=text_label.text.length() else shown
	queue_redraw()

func _draw() -> void:
	if index>=panels.size(): return
	var fade: float=clampf(age*2.5,0,1)
	# Paper mount and ink frame.
	draw_rect(FRAME.grow(14),Color("e9dcc0",fade))
	draw_rect(FRAME.grow(4),Color("1d1612",fade))
	modulate.a=1.0
	match str(panels[index][0]):
		"ember": _ember(fade)
		"letter": _letter(fade)
		"remember": _remember(fade)
		_: _dawn(fade)
	# The panel's corner seal.
	draw_rect(Rect2(FRAME.end-Vector2(46,46),Vector2(30,30)),Color(.75,.14,.12,.9*fade))
	draw_rect(Rect2(FRAME.end-Vector2(40,40),Vector2(18,18)),Color(.95,.85,.7,.25*fade))

func _sky(top: Color,bottom: Color,fade: float) -> void:
	for k in 10:
		var band:=Rect2(FRAME.position.x,FRAME.position.y+k*FRAME.size.y/10,FRAME.size.x,FRAME.size.y/10+1)
		draw_rect(band,Color(top.lerp(bottom,k/9.0),fade))

func _ember(fade: float) -> void:
	_sky(Color("2a0c10"),Color("8a2a18"),fade)
	var o: Vector2=FRAME.position
	# The burning keep behind him.
	draw_rect(Rect2(o+Vector2(470,150),Vector2(170,250)),Color("1a0a0a",fade))
	draw_colored_polygon(PackedVector2Array([o+Vector2(450,160),o+Vector2(555,95),o+Vector2(660,160)]),Color("1a0a0a",fade))
	for k in 5: draw_rect(Rect2(o+Vector2(490+k*30,190+(k%2)*60),Vector2(12,18)),Color(1,.55,.2,(.6+.4*sin(age*6+k))*fade))
	draw_rect(Rect2(o+Vector2(0,330),Vector2(760,70)),Color("140a0a",fade))
	# Kurogane kneeling in broken armour, helmet fallen beside him.
	var k_at: Vector2=o+Vector2(300,330)
	draw_colored_polygon(PackedVector2Array([k_at+Vector2(-40,0),k_at+Vector2(40,0),k_at+Vector2(30,-60),k_at+Vector2(-26,-64)]),Color("2a2228",fade))
	for k in 4: draw_rect(Rect2(k_at+Vector2(-30,-50+k*12),Vector2(58,3)),Color("8a1f22",fade))
	draw_circle(k_at+Vector2(4,-78),16,Color("c9a080",fade))
	draw_rect(Rect2(k_at+Vector2(-12,-96),Vector2(30,10)),Color("e8e2d8",fade))
	draw_colored_polygon(PackedVector2Array([k_at+Vector2(70,0),k_at+Vector2(84,-22),k_at+Vector2(110,-22),k_at+Vector2(122,0)]),Color("1e1a22",fade))
	draw_line(k_at+Vector2(-50,-10),k_at+Vector2(-120,8),Color("cfd3da",fade),3)
	for k in 26:
		var rise: float=fposmod(age*.25+k*.039,1.0)
		var at: Vector2=o+Vector2(fposmod(k*97.0,760),400-rise*400)
		draw_rect(Rect2(at,Vector2(3,3)),Color(1,.6,.25,(1-rise)*fade))

func _letter(fade: float) -> void:
	_sky(Color("3a1c1c"),Color("b0583a"),fade)
	var o: Vector2=FRAME.position
	draw_rect(Rect2(o+Vector2(0,320),Vector2(760,80)),Color("221414",fade))
	# The old ronin, straw hat and grey robe, holding out the letter.
	var r_at: Vector2=o+Vector2(250,320)
	draw_colored_polygon(PackedVector2Array([r_at+Vector2(-26,0),r_at+Vector2(26,0),r_at+Vector2(20,-90),r_at+Vector2(-20,-90)]),Color("5a5f6a",fade))
	draw_circle(r_at+Vector2(0,-104),14,Color("d4a882",fade))
	draw_colored_polygon(PackedVector2Array([r_at+Vector2(-44,-108),r_at+Vector2(0,-136),r_at+Vector2(44,-108)]),Color("c9a35c",fade))
	draw_line(r_at+Vector2(14,-70),r_at+Vector2(92,-62),Color("5a5f6a",fade),10)
	# The letter with its red seal, between them.
	var letter: Vector2=r_at+Vector2(104,-70)
	draw_rect(Rect2(letter,Vector2(40,24)),Color("efe2c0",fade))
	draw_rect(Rect2(letter+Vector2(17,0),Vector2(6,24)),Color("c4392e",fade))
	draw_circle(letter+Vector2(20,12),6,Color("9a1e1a",fade))
	# Kurogane, kneeling, reaching for it.
	var k_at: Vector2=o+Vector2(470,320)
	draw_colored_polygon(PackedVector2Array([k_at+Vector2(-36,0),k_at+Vector2(36,0),k_at+Vector2(26,-56),k_at+Vector2(-22,-60)]),Color("2a2228",fade))
	draw_circle(k_at+Vector2(0,-74),15,Color("c9a080",fade))
	draw_rect(Rect2(k_at+Vector2(-14,-92),Vector2(28,8)),Color("e8e2d8",fade))
	draw_line(k_at+Vector2(-14,-44),k_at+Vector2(-80,-56),Color("2a2228",fade),9)
	var glow: float=.4+.2*sin(age*3)
	draw_circle(letter+Vector2(20,12),46,Color(1,.9,.7,.12*glow*fade))

func _remember(fade: float) -> void:
	# A memory, in faded sepia: the cherry tree, a master and a boy with a wooden sword.
	_sky(Color("e8d2b0"),Color("c9a27a"),fade)
	var o: Vector2=FRAME.position
	draw_rect(Rect2(o+Vector2(0,320),Vector2(760,80)),Color("a8845e",fade))
	var tree: Vector2=o+Vector2(520,320)
	draw_line(tree,tree+Vector2(-10,-150),Color("5a3a28",fade),18)
	draw_line(tree+Vector2(-8,-110),tree+Vector2(-70,-170),Color("5a3a28",fade),8)
	draw_line(tree+Vector2(-6,-130),tree+Vector2(50,-190),Color("5a3a28",fade),8)
	for k in 9:
		draw_circle(tree+Vector2(-80+k*20,-190-sin(k*1.7)*30),34,Color("e7a6b4",.85*fade))
	var man: Vector2=o+Vector2(330,320)
	draw_colored_polygon(PackedVector2Array([man+Vector2(-22,0),man+Vector2(22,0),man+Vector2(18,-92),man+Vector2(-18,-92)]),Color("6a4a3a",fade))
	draw_circle(man+Vector2(0,-106),14,Color("d4b090",fade))
	draw_line(man+Vector2(16,-70),man+Vector2(60,-58),Color("6a4a3a",fade),8)
	var boy: Vector2=o+Vector2(410,320)
	draw_colored_polygon(PackedVector2Array([boy+Vector2(-13,0),boy+Vector2(13,0),boy+Vector2(10,-50),boy+Vector2(-10,-50)]),Color("8a6a4a",fade))
	draw_circle(boy+Vector2(0,-60),10,Color("dcbc9c",fade))
	draw_line(boy+Vector2(-6,-36),boy+Vector2(-30,-84),Color("b08a5a",fade),4)
	for k in 18:
		var fall: float=fposmod(age*.18+k*.057,1.0)
		var at: Vector2=o+Vector2(fposmod(k*131.0+sin(age+k)*20,760),fall*400)
		draw_rect(Rect2(at,Vector2(4,3)),Color("f0b8c4",(1-fall*.5)*fade))
	draw_rect(Rect2(o,FRAME.size),Color(.4,.25,.1,.12*fade))

func _dawn(fade: float) -> void:
	_sky(Color("3f3a6b"),Color("ffb38a"),fade)
	var o: Vector2=FRAME.position
	var sun: Vector2=o+Vector2(380,300-minf(age,4.0)*8)
	for ring in 5: draw_circle(sun,110-ring*18,Color("ffd9a0",(.06+ring*.04)*fade))
	draw_circle(sun,44,Color("fff0c8",fade))
	draw_colored_polygon(PackedVector2Array([o+Vector2(0,300),o+Vector2(200,250),o+Vector2(420,290),o+Vector2(600,240),o+Vector2(760,280),o+Vector2(760,400),o+Vector2(0,400)]),Color("4f3b58",fade))
	# The castle, no longer burning; a last thread of smoke.
	draw_rect(Rect2(o+Vector2(560,190),Vector2(90,80)),Color("2e2236",fade))
	draw_colored_polygon(PackedVector2Array([o+Vector2(548,196),o+Vector2(605,160),o+Vector2(662,196)]),Color("2e2236",fade))
	for k in 6: draw_circle(o+Vector2(610+k*6+sin(age+k)*4,150-k*16),6+k*1.5,Color(.8,.75,.8,(.25-k*.035)*fade))
	draw_rect(Rect2(o+Vector2(0,340),Vector2(760,60)),Color("2a2030",fade))
	# The old ronin stands alone on the summit, his hat against the sunrise.
	var r_at: Vector2=o+Vector2(200,340)
	draw_colored_polygon(PackedVector2Array([r_at+Vector2(-16,0),r_at+Vector2(16,0),r_at+Vector2(12,-60),r_at+Vector2(-12,-60)]),Color("1a141e",fade))
	draw_circle(r_at+Vector2(0,-70),9,Color("1a141e",fade))
	draw_colored_polygon(PackedVector2Array([r_at+Vector2(-30,-72),r_at+Vector2(0,-90),r_at+Vector2(30,-72)]),Color("1a141e",fade))
