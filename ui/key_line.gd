class_name KeyLine
extends RefCounted
## A line of text in which {attack}, {up}, {jump}... appear as small key caps with the player's own
## keys or pad buttons: "{down} + {attack} in the air" reads [S] + [J] in the air.
const CAP:=Color("e9d2a0")
const CAP_EDGE:=Color("8f7350")
const CAP_INK:=Color("16303f")

## The pieces of a phrase: [is it a key?, what to write].
static func pieces(phrase: String) -> Array:
	var list: Array=[]
	for part: String in phrase.split("{"):
		var end: int=part.find("}")
		if end<0:
			if not part.is_empty(): list.append([false,part])
			continue
		list.append([true,Controls.short(part.substr(0,end))])
		if end+1<part.length(): list.append([false,part.substr(end+1)])
	return list

static func _piece_width(font: Font,piece: Array,size: int) -> float:
	var wide: float=font.get_string_size(piece[1],HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	return maxf(size*1.55,wide+size*.8) if piece[0] else wide

static func width(font: Font,phrase: String,size: int) -> float:
	var total: float=0.0
	for piece: Array in pieces(phrase): total+=_piece_width(font,piece,size)
	return total

## Draws the phrase with its left edge at `at` and its middle on at.y. Returns its width.
static func draw(canvas: CanvasItem,font: Font,at: Vector2,phrase: String,size: int,colour: Color,alpha: float=1.0) -> float:
	var x: float=at.x
	var line: float=at.y+(font.get_ascent(size)-font.get_descent(size))*.5
	for piece: Array in pieces(phrase):
		var wide: float=_piece_width(font,piece,size)
		if piece[0]:
			var tall: float=size*1.62
			var box:=StyleBoxFlat.new()
			box.bg_color=Color(CAP,alpha)
			box.border_color=Color(CAP_EDGE,alpha)
			box.set_border_width_all(1)
			box.border_width_bottom=3 if not Controls.gamepad else 1
			box.set_corner_radius_all(int(tall*.5) if Controls.gamepad else 5)
			canvas.draw_style_box(box,Rect2(x+1,at.y-tall*.5,wide-2,tall))
			var ink: float=font.get_string_size(piece[1],HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
			canvas.draw_string(font,Vector2(x+(wide-ink)*.5,line-(1 if not Controls.gamepad else 0)),piece[1],HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(CAP_INK,alpha))
		else: canvas.draw_string(font,Vector2(x,line),piece[1],HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(colour,colour.a*alpha))
		x+=wide
	return x-at.x
