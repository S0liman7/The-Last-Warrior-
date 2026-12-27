extends Control
## The Skills page of the pause menu: all twelve skills with their buttons, their Ki cost and what
## they do. A skill he does not know yet says where to look for it.
const COLUMNS: int=2
const CELL:=Vector2(556,86)
## Ki cost of each skill that has one (see Player.ki_costs()).
var costs: Dictionary={}

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	Controls.device_changed.connect(func(_pad: bool) -> void: queue_redraw())

func _draw() -> void:
	var font: Font=ThemeDB.fallback_font
	var rows: int=ceili(RoninSkills.ORDER.size()/float(COLUMNS))
	for index in RoninSkills.ORDER.size():
		var at:=Vector2((index/rows)*(CELL.x+16),(index%rows)*(CELL.y+4))
		_cell(font,RoninSkills.ORDER[index],at)

func _cell(font: Font,id: String,at: Vector2) -> void:
	var info: Dictionary=RoninSkills.info(id)
	var known: bool=Progress.has_skill(id)
	var ink: Color=Color("dee7e3") if known else Color("9dafba",.55)
	var gold: Color=Color("ffd98a") if known else Color("6c7a8c",.7)
	draw_rect(Rect2(at,CELL),Color(1,1,1,.04 if known else .018))
	draw_rect(Rect2(at+Vector2(10,14),Vector2(56,56)),Color("12161f"))
	draw_rect(Rect2(at+Vector2(10,14),Vector2(56,56)),Color(gold,.75),false,1.0)
	RoninSkills.draw_icon(self,id,at+Vector2(38,42),34,gold)
	draw_string(font,at+Vector2(80,27),info.name,HORIZONTAL_ALIGNMENT_LEFT,-1,18,ink)
	if not known:
		draw_string(font,at+Vector2(80,52),"Not learned yet",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("9dafba",.6))
		draw_string(font,at+Vector2(80,72),RoninSkills.where(id),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("e9bd80",.8))
		return
	KeyLine.draw(self,font,at+Vector2(80+font.get_string_size(info.name,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+16,21),info.keys,13,Color("8edbca"))
	if costs.has(id): draw_string(font,at+Vector2(CELL.x-90,27),"%d KI" % int(costs[id]),HORIZONTAL_ALIGNMENT_RIGHT,80,14,Color("f2c66d"))
	draw_multiline_string(font,at+Vector2(80,51),info.text,HORIZONTAL_ALIGNMENT_LEFT,CELL.x-92,14,2,Color("9dafba"))
