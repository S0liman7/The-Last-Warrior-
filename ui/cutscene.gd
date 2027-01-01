extends Node2D
## A short cutscene: painted pictures (story_picture.gd) with a line of text under each.
## Panels are [picture, text]. advance() finishes the line being written, then turns to the next
## panel; `finished` fires after the last one.
signal finished
## Where the pictures hang, and how fast the text is written (letters per second).
const CORNER:=Vector2(260,60)
const REVEAL_SPEED:=70.0
var panels: Array=[]
var index: int=0
var age: float=0.0
var picture: Node2D
var text_label: Label
var count_label: Label

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	picture=Node2D.new()
	picture.set_script(preload("res://ui/story_picture.gd"))
	picture.corner=CORNER
	add_child(picture)
	text_label=Label.new()
	text_label.position=Vector2(270,486)
	text_label.size=Vector2(740,104)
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
	picture.turn_to(str(panels[index][0]) if index<panels.size() else "dawn")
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
