extends Node2D
## The title screen's stage in front of the bamboo backdrop: a five-storeyed pagoda whose windows
## are still lit, the terrace with a stone lantern on which the old ronin waits, and a bough of the
## cherry tree that lets its petals go. Painted by tools/generate_story_art.gd (one dot is two pixels).
const PAGODA:=preload("res://art/story/title_pagoda.png")
const LIGHTS:=preload("res://art/story/title_lights.png")
const TERRACE:=preload("res://art/story/title_terrace.png")
const BOUGH:=preload("res://art/story/title_bough.png")
const PETALS:=preload("res://art/story/petals.png")
const STROKE:=preload("res://art/story/title_stroke.png")
const SEAL:=preload("res://art/story/seal.png")
const DOT: float=2.0
const PAGODA_AT:=Vector2(700,48)
## The five storeys in the painting, from the ground up: where the windows of each begin and end (dots).
const STOREYS: Array[Vector2]=[Vector2(284,324),Vector2(227,264),Vector2(173,207),Vector2(122,153),Vector2(74,102)]
## The terrace: its stones begin this many dots below the top of its picture (grass stands on them).
const FLOOR: float=610.0
const EDGE: float=11.0
const LANTERN_AT:=Vector2(575,612)
const BOUGH_AT:=Vector2(900,0)
## The shade of the forest behind the words, the stroke of a brush under the name, and its seal.
const SHADE:=Rect2(-230,-30,980,560)
const SHADE_COLOUR:=Color(.015,.085,.075,.80)
const STROKE_AT:=Vector2(80,332)
const SEAL_AT:=Vector2(426,322)
const PETAL: int=6
const PETAL_STEPS: int=6
const PETAL_COUNT: int=24
var time: float=0

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	time+=delta
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(PAGODA,Rect2(PAGODA_AT,PAGODA.get_size()*DOT),false)
	for k in STOREYS.size():
		var rows: Vector2=STOREYS[k]
		var lit: float=.74+.20*sin(time*1.3+k*1.7)*sin(time*.7+k*2.9)
		SceneryArt.glow(self,PAGODA_AT+Vector2(75,(rows.x+rows.y)*.5)*DOT,96.0-k*9.0,Color(1,.72,.36,.15*lit))
		draw_texture_rect_region(LIGHTS,Rect2(PAGODA_AT+Vector2(0,rows.x*DOT),Vector2(LIGHTS.get_width(),rows.y-rows.x)*DOT),Rect2(0,rows.x,LIGHTS.get_width(),rows.y-rows.x),Color(1,1,1,lit))
	draw_texture_rect(SceneryArt.GLOW,SHADE,false,SHADE_COLOUR)
	draw_texture_rect(STROKE,Rect2(STROKE_AT,STROKE.get_size()*DOT),false)
	draw_texture_rect(SEAL,Rect2(SEAL_AT,SEAL.get_size()*DOT),false)
	draw_texture_rect(TERRACE,Rect2(Vector2(0,FLOOR-EDGE*DOT),TERRACE.get_size()*DOT),false)
	var flicker: float=.75+.25*sin(time*7)*sin(time*3.1)
	SceneryArt.piece(self,"stone_lantern",LANTERN_AT,SceneryArt.BAMBOO)
	SceneryArt.glow(self,LANTERN_AT-Vector2(0,54),84.0,Color(1,.78,.42,.22*flicker))
	# The bough sways a little; its blossoms come down, the same way as the leaves and his scarf blow.
	draw_texture_rect(BOUGH,Rect2((BOUGH_AT+Vector2(sin(time*.6)*3.0,sin(time*.9)*2.0)).round(),BOUGH.get_size()*DOT),false)
	for i in PETAL_COUNT:
		var x: float=fposmod(i*71.0-time*26,1320)-20
		var y: float=fposmod(60+i*37.0+time*(14+(i%4)*5),640)
		draw_texture_rect_region(PETALS,Rect2(Vector2(x,y).round(),Vector2.ONE*PETAL*DOT),Rect2((int(time*5.0)+i)%PETAL_STEPS*PETAL,0,PETAL,PETAL),Color(1,1,1,.9))
