extends Node2D
## The guardian's name card during its intro: an ink band sweeps across the screen, the name
## is written large with its epithet beneath, and a brush stroke underlines both. Every colour is
## the guardian's own (card colours in its CharacterIdentity).
var display_name: String=""
var title: String=""
var accent:=Color("f2ce91")
var band:=Color(.02,.02,.04)
var name_colour:=Color("f4ead8")
var stroke_colour:=Color(.78,.14,.12)
var title_colour:=Color("f2ce91")
var life: float=0.0
var span: float=2.6

func show_card(profile: BossProfile) -> void:
	display_name=profile.display_name
	title=profile.title
	accent=profile.accent
	var look: CharacterIdentity=profile.identity if profile.identity!=null else CharacterIdentity.find(profile.id)
	if look!=null:
		band=look.card_band
		name_colour=look.card_name
		stroke_colour=look.card_stroke
		title_colour=look.card_title
		accent=look.signature
	span=maxf(1.2,profile.intro_seconds)
	life=span
	visible=true
	queue_redraw()

func hide_card() -> void:
	life=0.0
	visible=false

func _process(delta: float) -> void:
	if life<=0: return
	life-=delta
	if life<=0: visible=false
	queue_redraw()

func _draw() -> void:
	if life<=0: return
	var age: float=span-life
	var sweep: float=clampf(age/.35,0,1)
	var alpha: float=minf(1.0,life/.4)
	var band_width: float=1280*sweep
	draw_rect(Rect2(640-band_width/2,250,band_width,170),Color(band,.82*alpha))
	draw_rect(Rect2(640-band_width/2,250,band_width,3),Color(stroke_colour,.7*alpha))
	draw_rect(Rect2(640-band_width/2,417,band_width,3),Color(stroke_colour,.7*alpha))
	if sweep<1: return
	var font: Font=ThemeDB.fallback_font
	var write: float=clampf((age-.35)/.5,0,1)
	var name_text: String=display_name.to_upper()
	var size_name: int=58
	var width: float=font.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_name).x
	var shown: String=name_text.substr(0,int(ceil(name_text.length()*write)))
	draw_string(font,Vector2(640-width/2+3,343),shown,HORIZONTAL_ALIGNMENT_LEFT,-1,size_name,Color(0,0,0,.7*alpha))
	draw_string(font,Vector2(640-width/2,340),shown,HORIZONTAL_ALIGNMENT_LEFT,-1,size_name,Color(name_colour,alpha))
	# The brush stroke: thick in the middle, tapering at both ends.
	var stroke: float=clampf((age-.6)/.4,0,1)
	var half: float=(width*.55+40)*stroke
	for k in 7:
		var taper: float=1.0-absf(k-3)/4.0
		draw_line(Vector2(640-half,356+k),Vector2(640+half,356+k),Color(stroke_colour,.9*alpha*taper),1)
	if not title.is_empty():
		var size_title: int=22
		var subtitle: String=title.to_upper()
		var title_width: float=font.get_string_size(subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,size_title).x
		var fade: float=clampf((age-.8)/.4,0,1)*alpha
		draw_string(font,Vector2(640-title_width/2,396),subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,size_title,Color(title_colour,fade))
