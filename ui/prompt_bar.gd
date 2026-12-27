extends Control
## Bottom-centre interaction prompt: a drawn key or pad button, then the action text.
## The cap follows whichever device was used last, so the hint always matches the hand.
## `keys` is a phrase shown instead of the interact key: a stone names the buttons of its technique.
var keys: String="":
	set(value):
		if value==keys: return
		keys=value
		queue_redraw()
var text: String="":
	set(value):
		if value==text: return
		text=value
		queue_redraw()
var backing:=StyleBoxFlat.new()
var key_cap:=StyleBoxFlat.new()
var pad_cap:=StyleBoxFlat.new()

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	backing.bg_color=Color(.02,.05,.08,.72)
	backing.set_corner_radius_all(21)
	key_cap.bg_color=Color("e9d2a0")
	key_cap.border_color=Color("8f7350")
	key_cap.set_border_width_all(1)
	key_cap.border_width_bottom=3
	key_cap.set_corner_radius_all(6)
	pad_cap.bg_color=Color("e9d2a0")
	pad_cap.border_color=Color("8f7350")
	pad_cap.set_border_width_all(2)
	pad_cap.set_corner_radius_all(15)
	Controls.device_changed.connect(func(_pad: bool) -> void: queue_redraw())

func _draw() -> void:
	if text.is_empty(): return
	var font: Font=ThemeDB.fallback_font
	if not keys.is_empty():
		_draw_technique(font)
		return
	var key: String=Controls.label("interact")
	var key_width: float=font.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	var cap: float=maxf(30,key_width+18)
	var width: float=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var left: float=(size.x-(cap+12+width))/2
	var middle: float=size.y/2
	draw_style_box(backing,Rect2(left-14,middle-21,cap+12+width+34,42))
	draw_style_box(pad_cap if Controls.gamepad else key_cap,Rect2(left,middle-15,cap,30))
	var key_line: float=middle+(font.get_ascent(17)-font.get_descent(17))/2
	draw_string(font,Vector2(left+(cap-key_width)/2,key_line-(1 if not Controls.gamepad else 0)),key,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("16303f"))
	var line: float=middle+(font.get_ascent(18)-font.get_descent(18))/2
	draw_string(font,Vector2(left+cap+12,line+2),text,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(0,0,0,.8))
	draw_string(font,Vector2(left+cap+12,line),text,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("dee7e3"))

## The name of a technique, then the buttons that use it.
func _draw_technique(font: Font) -> void:
	var middle: float=size.y/2
	var name_width: float=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var keys_width: float=KeyLine.width(font,keys,16)
	var left: float=(size.x-(name_width+18+keys_width))/2
	draw_style_box(backing,Rect2(left-20,middle-21,name_width+18+keys_width+40,42))
	var line: float=middle+(font.get_ascent(18)-font.get_descent(18))/2
	draw_string(font,Vector2(left,line),text,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("ffd98a"))
	KeyLine.draw(self,font,Vector2(left+name_width+18,middle),keys,16,Color("dee7e3"))
