extends Control
## The page of the secret arts: ten paper lanterns, one for each yokai of the night parade. A lantern
## that is out belongs to a yokai he has beaten, and shows the art it taught him. A press puts that art
## on the art button; pressing again moves it on to the button with up, then with down. Every lantern
## is an ordinary button, so the mouse, the keys and the controller all work.
const COLUMNS: int=5
const CELL:=Vector2(134,206)
const GAP: float=8.0
const TOP: float=92.0
const WORDS:=Rect2(722,92,406,420)
const IVORY:=Color("dee7e3")
const MUTED:=Color("9dafba")
const GOLD:=Color("ffd98a")
const JADE:=Color("8edbca")
const RED:=Color("d8434e")
## Set by Interface: false in the middle of a fight, when there is no time to think it over.
var may_change: bool=true
var costs: Dictionary={}
var cells: Array[Button]=[]
var chosen: String=RoninArts.ORDER[0]
var known: Array[String]=[]
var refusal: String=""
var refusal_left: float=0.0
var time: float=0.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	known=RoninArts.known(Progress)
	for index in RoninArts.ORDER.size():
		var id: String=RoninArts.ORDER[index]
		var cell:=Button.new()
		cell.position=Vector2(index%COLUMNS*(CELL.x+GAP),TOP+index/COLUMNS*(CELL.y+GAP))
		cell.size=CELL
		for look in ["normal","hover","pressed"]: cell.add_theme_stylebox_override(look,_frame(Color(1,1,1,.05),Color.TRANSPARENT))
		cell.add_theme_stylebox_override("focus",_frame(Color.TRANSPARENT,JADE))
		cell.focus_entered.connect(_choose.bind(id))
		cell.mouse_entered.connect(cell.grab_focus)
		cell.pressed.connect(_press.bind(id))
		cell.draw.connect(_draw_cell.bind(cell,id))
		add_child(cell)
		cells.append(cell)
	if not known.is_empty(): chosen=known[0]

func _process(delta: float) -> void:
	time+=delta
	refusal_left=maxf(0,refusal_left-delta)
	# The lanterns that still burn flicker.
	queue_redraw()
	for cell in cells: cell.queue_redraw()

func _frame(fill: Color,edge: Color) -> StyleBoxFlat:
	var frame:=StyleBoxFlat.new()
	frame.bg_color=fill
	frame.border_color=edge
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(5)
	return frame

func _choose(id: String) -> void:
	chosen=id
	refusal_left=0

## Not worn yet: into the first empty place, or onto the button alone. Worn: on to the next place.
func _press(id: String) -> void:
	_choose(id)
	if not known.has(id): return
	if not may_change:
		refusal="Not in the middle of a fight."
		refusal_left=2.5
		Sound.play("ki_empty",-14)
		return
	var place: int=Progress.arts.find(id)
	if place>=0: place=(place+1)%RoninArts.SLOTS
	else: place=maxi(0,Progress.arts.find(""))
	Progress.wear_art(id,place)
	Sound.play("paper_turn",-9)

static func keys_of(id: String) -> String:
	var place: int=Progress.arts.find(id)
	return RoninArts.KEYS[place] if place>=0 else ""

# --- Drawing --------------------------------------------------------------------------------------
## A paper lantern: lit in the colour of its yokai as long as that yokai walks, dark when it has been
## beaten.
func _lantern(canvas: CanvasItem,at: Vector2,id: String,out: bool,size_of: float) -> void:
	var light: Color=RoninArts.light(id)
	var beat: float=.8+.2*sin(time*5.0+at.x)
	var w: float=30.0*size_of
	var h: float=40.0*size_of
	if not out: canvas.draw_rect(Rect2(at-Vector2(w*1.25,h*1.15),Vector2(w*2.5,h*2.3)),Color(light,.05*beat))
	var paper: Color=Color("2a2f3a") if out else light.darkened(.12+.1*(1.0-beat))
	canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(-w*.7,-h),at+Vector2(w*.7,-h),at+Vector2(w,-h*.5),at+Vector2(w,h*.5),at+Vector2(w*.7,h),at+Vector2(-w*.7,h),at+Vector2(-w,h*.5),at+Vector2(-w,-h*.5)]),paper)
	for k in 5:
		var y: float=-h*.8+k*h*.4
		canvas.draw_line(at+Vector2(-w*.94,y),at+Vector2(w*.94,y),Color(0,0,0,.22),1.0)
	for side in [-1.0,1.0]: canvas.draw_rect(Rect2(at+Vector2(-w*.55,h*side-4),Vector2(w*1.1,7)),Color("12161f"))
	canvas.draw_line(at+Vector2(0,-h-3),at+Vector2(0,-h-12),Color("12161f"),2.0)

func _draw_cell(cell: Button,id: String) -> void:
	var font: Font=ThemeDB.fallback_font
	var have: bool=known.has(id)
	var info: Dictionary=RoninArts.TABLE[id]
	_lantern(cell,Vector2(CELL.x*.5,72),id,have,1.0)
	if have: RoninArts.draw_icon(cell,id,Vector2(CELL.x*.5,72),38,RoninArts.light(id).lightened(.2))
	cell.draw_string(font,Vector2(0,146),info.name if have else "? ? ?",HORIZONTAL_ALIGNMENT_CENTER,CELL.x,14,IVORY if have else MUTED)
	cell.draw_string(font,Vector2(0,166),RoninArts.YOKAI[info.boss].name,HORIZONTAL_ALIGNMENT_CENTER,CELL.x,12,Color(MUTED,.75) if have else GOLD)
	var keys: String=keys_of(id)
	if keys.is_empty(): return
	cell.draw_rect(Rect2(Vector2(3,3),CELL-Vector2(6,6)),GOLD,false,2.0)
	cell.draw_string(font,Vector2(0,190),Controls.short_text(keys),HORIZONTAL_ALIGNMENT_CENTER,CELL.x,14,GOLD)

func _draw() -> void:
	var font: Font=ThemeDB.fallback_font
	draw_multiline_string(font,Vector2(0,22),"Ten lanterns burn beside the road at night. Whoever carries one waits behind a night gate, and teaches an art to anyone who can put it out. You can wear three arts at a time, one for each way to press %s." % Controls.label("art"),HORIZONTAL_ALIGNMENT_LEFT,1120,15,3,MUTED)
	draw_rect(WORDS,Color(1,1,1,.04))
	var info: Dictionary=RoninArts.TABLE[chosen]
	var yokai: Dictionary=RoninArts.YOKAI[info.boss]
	var have: bool=known.has(chosen)
	var left: float=WORDS.position.x+22
	var wide: float=WORDS.size.x-44
	_lantern(self,Vector2(left+34,166),chosen,have,1.1)
	if have: RoninArts.draw_icon(self,chosen,Vector2(left+34,166),42,RoninArts.light(chosen).lightened(.2))
	draw_string(font,Vector2(left+90,152),info.name if have else yokai.name,HORIZONTAL_ALIGNMENT_LEFT,wide-90,23,GOLD)
	draw_string(font,Vector2(left+90,176),"taught by "+yokai.name if have else yokai.title,HORIZONTAL_ALIGNMENT_LEFT,wide-90,14,MUTED)
	if not have:
		draw_multiline_string(font,Vector2(left,262),RoninArts.where(Progress,chosen),HORIZONTAL_ALIGNMENT_LEFT,wide,16,6,IVORY)
		return
	draw_string(font,Vector2(left+90,198),"%d Spirit" % int(costs.get(chosen,0)),HORIZONTAL_ALIGNMENT_LEFT,wide-90,14,JADE)
	draw_multiline_string(font,Vector2(left,256),info.text,HORIZONTAL_ALIGNMENT_LEFT,wide,17,5,IVORY)
	draw_multiline_string(font,Vector2(left,384),info.word,HORIZONTAL_ALIGNMENT_LEFT,wide,14,3,MUTED)
	var keys: String=keys_of(chosen)
	var word: String="Not worn. Press to put it on a button."
	if not keys.is_empty(): word="On %s. Press to move it to the next button." % Controls.expand(keys)
	if refusal_left>0: word=refusal
	draw_multiline_string(font,Vector2(left,WORDS.end.y-40),word,HORIZONTAL_ALIGNMENT_LEFT,wide,15,2,RED.lightened(.3) if refusal_left>0 else JADE)
