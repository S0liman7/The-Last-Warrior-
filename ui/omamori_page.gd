extends Control
## The Omamori page: the twelve pouches, the cords that hold them, and what the chosen one does. At
## a shrine a press ties it on or takes it off; anywhere else the page can only be read. Every pouch
## is an ordinary button, so the mouse, the keys and the controller all work.
const COLUMNS: int=4
const CELL:=Vector2(166,150)
const GAP: float=8.0
## Where the pouches begin, and the panel with the words of the chosen one.
const TOP: float=46.0
const WORDS:=Rect2(712,46,416,466)
const INK:=Color("12161f")
const IVORY:=Color("dee7e3")
const MUTED:=Color("9dafba")
const GOLD:=Color("ffd98a")
const JADE:=Color("8edbca")
const RED:=Color("d8434e")
## Set by Interface: how many cords he has, and whether he stands at a shrine.
var cords: int=3
var at_shrine: bool=false
var cells: Array[Button]=[]
var chosen: String=Omamori.ORDER[0]
## Why the last press changed nothing; it glows for a moment.
var refusal: String=""
var refusal_left: float=0.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for index in Omamori.ORDER.size():
		var id: String=Omamori.ORDER[index]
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

func _process(delta: float) -> void:
	if refusal_left<=0: return
	refusal_left=maxf(0,refusal_left-delta)
	queue_redraw()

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
	queue_redraw()

func _press(id: String) -> void:
	_choose(id)
	if not Progress.flags.has(id): return
	if not at_shrine: _refuse("Only at a shrine can they be tied or untied.")
	elif Progress.worn.has(id):
		Progress.untie(id)
		Sound.play("paper_turn",-10)
	elif Progress.tie(id,cords): Sound.play("pickup",-9)
	else: _refuse("Not enough free cords. Untie another one first.")
	for cell in cells: cell.queue_redraw()
	queue_redraw()

func _refuse(why: String) -> void:
	refusal=why
	refusal_left=2.5
	Sound.play("ki_empty",-14)

# --- Drawing --------------------------------------------------------------------------------------
func _draw_cell(cell: Button,id: String) -> void:
	var found: bool=Progress.flags.has(id)
	var font: Font=ThemeDB.fallback_font
	Omamori.paint(cell,id,Vector2(CELL.x*.5,66),88,found)
	if not found:
		cell.draw_string(font,Vector2(0,78),"?",HORIZONTAL_ALIGNMENT_CENTER,CELL.x,26,Color(MUTED,.6))
		return
	var one:=Omamori.find(id)
	for k in one.cost: _cord(cell,Vector2(17+k*15,20),true)
	cell.draw_string(font,Vector2(0,137),one.title,HORIZONTAL_ALIGNMENT_CENTER,CELL.x,14,IVORY)
	if Progress.worn.has(id):
		cell.draw_rect(Rect2(Vector2(3,3),CELL-Vector2(6,6)),GOLD,false,2.0)
		cell.draw_string(font,Vector2(0,23),"WORN",HORIZONTAL_ALIGNMENT_RIGHT,CELL.x-12,11,GOLD)

## One cord: a red loop with a knot, or only its outline while nothing hangs on it.
func _cord(canvas: CanvasItem,at: Vector2,tied: bool) -> void:
	var colour: Color=RED if tied else Color(MUTED,.55)
	canvas.draw_arc(at+Vector2(0,-3),4.0,0,TAU,14,colour,2.0)
	canvas.draw_line(at+Vector2(-1,2),at+Vector2(-3,9),colour,2.0)
	canvas.draw_line(at+Vector2(1,2),at+Vector2(3,9),colour,2.0)
	if tied: canvas.draw_rect(Rect2(at+Vector2(-2.5,0),Vector2(5,4)),GOLD)

func _draw() -> void:
	var font: Font=ThemeDB.fallback_font
	# The cords along the top: the red ones hold something.
	var used: int=Progress.cords_used()
	draw_string(font,Vector2(0,26),"CORDS",HORIZONTAL_ALIGNMENT_LEFT,-1,14,MUTED)
	for k in maxi(cords,used): _cord(self,Vector2(76+k*24,19),k<used)
	draw_string(font,Vector2(90+maxi(cords,used)*24,26),"%d of %d in use  ·  each guardian you beat gives you one more" % [used,cords],HORIZONTAL_ALIGNMENT_LEFT,-1,14,MUTED)
	draw_rect(WORDS,Color(1,1,1,.04))
	var found: bool=Progress.flags.has(chosen)
	var one:=Omamori.find(chosen)
	var left: float=WORDS.position.x+24
	Omamori.paint(self,chosen,WORDS.position+Vector2(74,92),120,found)
	draw_string(font,Vector2(left+118,100),one.title if found else "Not found yet",HORIZONTAL_ALIGNMENT_LEFT,WORDS.size.x-150,24,GOLD if found else MUTED)
	if not found:
		draw_multiline_string(font,Vector2(left,250),Omamori.where(chosen),HORIZONTAL_ALIGNMENT_LEFT,WORDS.size.x-48,17,3,Color("e9bd80"))
		return
	for k in one.cost: _cord(self,Vector2(left+126+k*20,126),true)
	draw_string(font,Vector2(left+126+one.cost*20,133),"%d cord%s" % [one.cost,"" if one.cost==1 else "s"],HORIZONTAL_ALIGNMENT_LEFT,-1,14,MUTED)
	draw_multiline_string(font,Vector2(left,250),one.text,HORIZONTAL_ALIGNMENT_LEFT,WORDS.size.x-48,19,4,IVORY)
	draw_multiline_string(font,Vector2(left,352),RoninWorld.text(chosen)[1],HORIZONTAL_ALIGNMENT_LEFT,WORDS.size.x-48,14,4,MUTED)
	var word: String="Press to untie it" if Progress.worn.has(chosen) else "Press to tie it on"
	if not at_shrine: word="Worn. " if Progress.worn.has(chosen) else ""
	if not at_shrine: word+="Change your omamori at a shrine."
	if refusal_left>0: word=refusal
	draw_multiline_string(font,Vector2(left,WORDS.end.y-34),word,HORIZONTAL_ALIGNMENT_LEFT,WORDS.size.x-48,15,2,RED.lightened(.3) if refusal_left>0 else JADE)
