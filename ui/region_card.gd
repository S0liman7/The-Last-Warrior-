extends Node2D
## The title card shown on entering a new region: an ink band across the screen, the region's
## two kanji painted stroke by stroke, then its name and a line about it. It never pauses play.
const LIFE: float=3.6
var region: int=0
var left: float=0.0

func show_region(index: int) -> void:
	region=index
	left=LIFE
	visible=true
	queue_redraw()

func _process(delta: float) -> void:
	if left<=0.0:
		visible=false
		return
	left=maxf(0.0,left-delta)
	queue_redraw()

func _draw() -> void:
	if left<=0.0: return
	var age: float=LIFE-left
	var alpha: float=minf(1.0,age*3.0)*minf(1.0,left*1.6)
	var info: Dictionary=RoninWorld.region(region)
	# The ink band.
	var band_h: float=150.0
	draw_rect(Rect2(0,200,1280,band_h),Color(0.03,0.03,0.04,.78*alpha))
	draw_rect(Rect2(0,200,1280,2),Color(info.accent,.7*alpha))
	draw_rect(Rect2(0,200+band_h-2,1280,2),Color(info.accent,.7*alpha))
	# Kanji, painted in about a second.
	var reveal: float=clampf((age-.15)/1.0,0.0,1.0)
	var size_value: float=92.0
	var kanji: String=info.kanji
	var total_w: float=size_value*1.12*kanji.length()-size_value*.12
	var at:=Vector2(340-total_w*.5,225)
	KanjiArt.draw_text(self,kanji,at+Vector2(3,3),size_value,Color(0,0,0,.6*alpha),9.0,reveal)
	KanjiArt.draw_text(self,kanji,at,size_value,Color(.92,.2,.16,alpha),9.0,reveal)
	# Name and subtitle slide in after the strokes.
	var text_alpha: float=alpha*clampf((age-.6)/.4,0.0,1.0)
	var font: Font=ThemeDB.fallback_font
	draw_string(font,Vector2(560,272),str(info.name).to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,40,Color(.95,.92,.86,text_alpha))
	draw_string(font,Vector2(562,306),info.subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color(info.accent,text_alpha*.9))
	draw_rect(Rect2(560,284,420*clampf((age-.6)/.6,0.0,1.0),2),Color(.92,.2,.16,text_alpha))
