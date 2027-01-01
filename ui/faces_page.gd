extends Control
## "Faces of the road": a painted scroll with everybody the ronin crosses blades with (RoninFaces), land
## after land. Whom he has not met is a black shape and a rumour, whom he has met a drawing in ink, and
## whom he has beaten stands there in colour, with a red seal. Below the scroll: the tale, and how it
## went. The pictures are photographs of the game's own figures (tools/generate_scroll_art.gd).
## Every figure is an ordinary button, so the mouse, the keys and the controller all work; the scroll
## unrolls until the chosen one stands in the middle.
const FOLDER: String="res://art/faces/"
const PAPER:=preload("res://art/faces/paper.png")
const EDGE:=preload("res://art/faces/edge.png")
const EDGE_LOW:=preload("res://art/faces/edge_low.png")
const ROLLER:=preload("res://art/faces/roller.png")
const CIRCLE:=preload("res://art/faces/circle.png")
const LANDS: Array[String]=["forest","temple","swamp","snow","castle"]
const SHADER:=preload("res://art/faces.gdshader")
## One dot of the pictures is two pixels here.
const DOT: float=2.0
## From the top of the page: the upper silk, the paper, the lower silk.
const SILK: float=22.0
const SHEET: float=42.0
const SHEET_HIGH: float=250.0
const SILK_LOW: float=292.0
const SILK_LOW_HIGH: float=26.0
## Where the figures stand, and the room between two of them.
const GROUND: float=SHEET+SHEET_HIGH-7.0
const GAP: float=34.0
const LEAST: float=118.0
## The blank paper in front of a land, for its name; at the beginning and at the end of the scroll.
const HEADING: float=132.0
const START: float=250.0
const END: float=300.0
const WORDS: float=356.0
const INK:=Color("2b2630")
const IVORY:=Color("dee7e3")
const MUTED:=Color("b3a79c")
const GOLD:=Color("f2c66d")
const TEAL:=Color("8edbca")
const RED:=Color("b8352a")
const CREAM:=Color("ece2c6")
## How fast the scroll follows, how long it takes to unroll, and the colours to run into a drawing (s).
@export var follow: float=7.0
@export var unroll_seconds: float=.5
@export var soak_seconds: float=1.5
## The button below the page (set by Interface).
var leave: Button
var cells: Dictionary={}
var chosen: String=""
## Where the scroll is rolled to (px from its beginning), and where it is going.
var at: float=0.0
var goal: float=0.0
var length: float=0.0
var opened: float=0.0
var soaking: String=""
var soak: float=0.0
var stamped: float=1.0
var sheet: Control
var headings: Array[float]=[]
var inks: Array[Texture2D]=[]

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for land in LANDS: inks.append(load(FOLDER+"ink_"+land+".png"))
	sheet=Control.new()
	sheet.clip_contents=true
	sheet.mouse_filter=Control.MOUSE_FILTER_STOP
	sheet.gui_input.connect(_on_wheel)
	sheet.draw.connect(_draw_sheet)
	add_child(sheet)
	var x: float=START
	for index in RoninFaces.LANDS.size():
		headings.append(x)
		x+=HEADING
		for id: String in RoninFaces.LANDS[index]: x=_add_cell(id,x)
	x=_add_cell(RoninFaces.LAST,x+HEADING)
	length=x+END
	var rods:=Control.new()
	rods.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rods.size=size
	rods.draw.connect(_draw_rods.bind(rods))
	add_child(rods)
	rods.name="Rods"

## One figure, as a button as wide as its picture. Gives back where the next one begins.
func _add_cell(id: String,x: float) -> float:
	var picture: Texture2D=load(FOLDER+id+".png")
	var wide: float=maxf(LEAST,picture.get_width()*DOT+GAP)
	var cell:=Button.new()
	cell.name=id
	cell.size=Vector2(wide,SHEET_HIGH+SILK_LOW_HIGH)
	cell.set_meta("x",x)
	for look in ["normal","hover","pressed","focus"]: cell.add_theme_stylebox_override(look,StyleBoxEmpty.new())
	cell.focus_entered.connect(choose.bind(id))
	cell.pressed.connect(choose.bind(id))
	cell.gui_input.connect(_on_wheel)
	cell.draw.connect(_draw_behind.bind(cell,id))
	var figure:=TextureRect.new()
	figure.name="Figure"
	figure.texture=picture
	figure.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	figure.stretch_mode=TextureRect.STRETCH_SCALE
	figure.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	figure.size=picture.get_size()*DOT
	figure.position=Vector2(roundf((wide-figure.size.x)*.5),GROUND-SHEET-figure.size.y)
	figure.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var paint:=ShaderMaterial.new()
	paint.shader=SHADER
	paint.set_shader_parameter("dots",picture.get_size())
	paint.set_shader_parameter("state",2 if RoninFaces.beaten(Progress,id) else 1 if RoninFaces.met(Progress,id) else 0)
	paint.set_shader_parameter("soak",0.0 if RoninFaces.fresh(Progress,id) else 1.0)
	figure.material=paint
	cell.add_child(figure)
	var front:=Control.new()
	front.name="Front"
	front.size=cell.size
	front.mouse_filter=Control.MOUSE_FILTER_IGNORE
	front.draw.connect(_draw_front.bind(front,id))
	cell.add_child(front)
	sheet.add_child(cell)
	cells[id]=cell
	return x+wide

## The first look: the scroll lies open at this face.
func open_at(id: String) -> void:
	var list: Array[String]=RoninFaces.order()
	for index in list.size():
		var cell: Button=cells[list[index]]
		cell.focus_neighbor_left=cells[list[maxi(0,index-1)]].get_path()
		cell.focus_neighbor_right=cells[list[mini(list.size()-1,index+1)]].get_path()
		cell.focus_neighbor_top=cell.get_path()
		if leave!=null: cell.focus_neighbor_bottom=leave.get_path()
	cells[id].grab_focus()
	at=goal
	_lay_out()

func choose(id: String) -> void:
	if chosen==id: return
	if not chosen.is_empty(): Sound.play("paper_turn",-17,randf_range(.95,1.15))
	chosen=id
	var cell: Button=cells[id]
	goal=clampf(float(cell.get_meta("x"))+cell.size.x*.5-size.x*.5,0.0,length-size.x)
	if leave!=null: leave.focus_neighbor_top=cell.get_path()
	_finish_soaking()
	if RoninFaces.fresh(Progress,id):
		soaking=id
		soak=0.0
		stamped=0.0
		Progress.show_face(id)
	queue_redraw()

func _finish_soaking() -> void:
	if not soaking.is_empty(): cells[soaking].get_node("Figure").material.set_shader_parameter("soak",1.0)
	soaking=""
	stamped=1.0

func _on_wheel(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or not event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: return
	var list: Array[String]=RoninFaces.order()
	cells[list[clampi(list.find(chosen)+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),0,list.size()-1)]].grab_focus()
	accept_event()

func _process(delta: float) -> void:
	opened=minf(1.0,opened+delta/maxf(.01,unroll_seconds))
	at=goal if absf(goal-at)<.5 else lerpf(at,goal,1.0-exp(-follow*delta))
	if not soaking.is_empty() and opened>=1.0 and absf(goal-at)<40.0:
		soak=minf(1.0,soak+delta/maxf(.01,soak_seconds))
		cells[soaking].get_node("Figure").material.set_shader_parameter("soak",soak)
		if soak>=1.0:
			if stamped<=0.0: Sound.play("stamp_impact",-9)
			stamped=minf(1.0,stamped+delta*6.0)
			if stamped>=1.0: soaking=""
	_lay_out()

## How far the two rods are apart.
func _span() -> float:
	var left: float=1.0-opened
	return lerpf(70.0,size.x-DOT*ROLLER.get_width(),1.0-left*left*left)

func _lay_out() -> void:
	var wide: float=_span()
	sheet.position=Vector2(roundf((size.x-wide)*.5),SILK-8.0)
	sheet.size=Vector2(wide,SILK_LOW+SILK_LOW_HIGH-SILK+8.0)
	var shift: float=roundf(-at/DOT)*DOT-sheet.position.x
	for id: String in cells:
		cells[id].position=Vector2(float(cells[id].get_meta("x"))+shift,SHEET-sheet.position.y)
		cells[id].visible=cells[id].position.x<wide+40.0 and cells[id].position.x+cells[id].size.x>-40.0 or id==chosen
		cells[id].queue_redraw()
		cells[id].get_node("Front").queue_redraw()
	sheet.queue_redraw()
	get_node("Rods").queue_redraw()

# --- The scroll -------------------------------------------------------------------------------------------
func _tile(canvas: CanvasItem,picture: Texture2D,y: float,from: float,wide: float) -> void:
	var step: float=picture.get_width()*DOT
	var x: float=-fposmod(from,step)
	while x<wide:
		canvas.draw_texture_rect(picture,Rect2(x,y,step,picture.get_height()*DOT),false)
		x+=step

func _draw_sheet() -> void:
	sheet.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var wide: float=sheet.size.x
	var from: float=roundf(at/DOT)*DOT+sheet.position.x
	var top: float=-sheet.position.y
	_tile(sheet,PAPER,SHEET+top,from,wide)
	# The lands, as pale ink behind the figures.
	for index in inks.size():
		var first: float=headings[index]
		var last: float=headings[index+1] if index+1<headings.size() else float(cells[RoninFaces.LAST].get_meta("x"))-HEADING
		var broad: float=inks[index].get_width()*DOT
		sheet.draw_texture_rect(inks[index],Rect2(roundf(((first+last)*.5-broad*.5-from)/DOT)*DOT,SHEET+top,broad,SHEET_HIGH),false,Color(INK,.2))
	_tile(sheet,EDGE,SILK+top,from,wide)
	_tile(sheet,EDGE_LOW,SILK_LOW+top,from,wide)
	var font: Font=ThemeDB.fallback_font
	for index in headings.size():
		var x: float=headings[index]-from
		if x<-HEADING or x>wide: continue
		var known: bool=RoninFaces.LANDS[index].any(func(id: String) -> bool: return Progress.visited.has(RoninFaces.place_of(id))) or _walked(index)
		var pair: String=KanjiArt.REGION_KANJI[index]
		for k in 2: KanjiArt.draw_char(sheet,pair[k],Vector2(x+34,SHEET+top+38+k*78),62,Color(INK,.86 if known else .3),5.5)
		sheet.draw_rect(Rect2(x+14,SHEET+top+30,2,174),Color(RED,.6))
		sheet.draw_string(font,Vector2(x,SILK_LOW+top+18),RoninWorld.region(index).name if known else "? ? ?",HORIZONTAL_ALIGNMENT_CENTER,HEADING,13,GOLD if known else Color(CREAM,.5))
	# Before the first face, and after the last.
	sheet.draw_multiline_string(font,Vector2(34-from,SHEET+top+96),"Everybody who stood\nin your way, drawn\nfrom memory.",HORIZONTAL_ALIGNMENT_LEFT,210,17,5,Color(INK,.8))
	KanjiArt.draw_char(sheet,"旅",Vector2(34-from,SHEET+top+20),50,Color(RED,.75),4.6)
	sheet.draw_multiline_string(font,Vector2(length-END+46-from,SHEET+top+118),"There is still\npaper left.",HORIZONTAL_ALIGNMENT_LEFT,210,17,4,Color(INK,.55))

func _walked(index: int) -> bool:
	return Progress.visited.any(func(id: String) -> bool: return int(RoninWorld.room(id).get("region",-1))==index)

func _draw_rods(rods: Control) -> void:
	rods.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var broad: float=ROLLER.get_width()*DOT
	for side in [-1.0,1.0]:
		var x: float=size.x*.5+side*_span()*.5-broad*.5
		# The shadow each rod throws on the paper.
		for k in 4: rods.draw_rect(Rect2(x+(broad if side<0 else -8.0)+(k*2.0 if side<0 else 6.0-k*2.0),SILK,2,SILK_LOW+SILK_LOW_HIGH-SILK),Color(0,0,0,.28-k*.06))
		rods.draw_texture_rect(ROLLER,Rect2(x,0,broad,ROLLER.get_height()*DOT),false)

# --- The figures ------------------------------------------------------------------------------------------
## Behind a figure: the circle if it is being looked at, and the ground it stands on.
func _draw_behind(cell: Button,id: String) -> void:
	cell.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var middle: float=cell.size.x*.5
	if chosen==id:
		var broad: Vector2=CIRCLE.get_size()*DOT
		cell.draw_texture_rect(CIRCLE,Rect2(Vector2(middle,SHEET_HIGH*.5)-broad*.5,broad),false,Color(RED,.5))
	var half: float=roundf(cells[id].get_node("Figure").size.x*.5)
	var foot: float=GROUND-SHEET
	for stroke: Array in [[1.06,0.0,.5],[.8,2.0,.34],[.46,4.0,.2]]:
		cell.draw_rect(Rect2(roundf((middle-half*float(stroke[0]))/2.0)*2.0,foot+float(stroke[1]),roundf(half*float(stroke[0]))*2.0,2),Color(INK,stroke[2]))

## In front of it: the seal, and the name on the silk.
func _draw_front(front: Control,id: String) -> void:
	var font: Font=ThemeDB.fallback_font
	var met: bool=RoninFaces.met(Progress,id)
	front.draw_string(font,Vector2(-20,SILK_LOW-SHEET+18),RoninFaces.short_name(id) if met else "? ? ?",HORIZONTAL_ALIGNMENT_CENTER,front.size.x+40,13,(GOLD if chosen==id else CREAM) if met else Color(CREAM,.45))
	if not RoninFaces.beaten(Progress,id): return
	var press: float=1.0 if not RoninFaces.fresh(Progress,id) and soaking!=id else stamped
	if press<=0.0: return
	# It comes down large and light, and stays small and dark.
	var side: float=roundf(lerpf(58.0,30.0,press))
	var place:=Vector2(front.size.x-side-8.0,GROUND-SHEET-side-10.0)
	front.draw_rect(Rect2(place,Vector2(side,side)),Color(RED,.35+.6*press))
	front.draw_rect(Rect2(place+Vector2(2,2),Vector2(side-4,side-4)),Color(CREAM,.55*press),false,1.0)
	KanjiArt.draw_char(front,"斬",place+Vector2(side,side)*.17,side*.66,Color(CREAM,press),2.2)

# --- The words --------------------------------------------------------------------------------------------
func _draw() -> void:
	if chosen.is_empty(): return
	var font: Font=ThemeDB.fallback_font
	var met: bool=RoninFaces.met(Progress,chosen)
	var beaten: bool=RoninFaces.beaten(Progress,chosen)
	var name_text: String=RoninFaces.name_of(chosen) if met else "? ? ?"
	draw_string(font,Vector2(8,WORDS+18),name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,25,GOLD)
	var after: float=font.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x+24.0
	draw_string(font,Vector2(after,WORDS+17),RoninFaces.title_of(chosen) if met else "Only a rumour so far",HORIZONTAL_ALIGNMENT_LEFT,-1,15,MUTED)
	var wide: float=686.0
	var text: String=RoninFaces.tale(chosen) if met else RoninFaces.rumour(chosen)
	draw_multiline_string(font,Vector2(8,WORDS+50),text,HORIZONTAL_ALIGNMENT_LEFT,wide,17,4,IVORY if met else MUTED)
	if beaten:
		var down: float=font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,wide,17,4).y
		draw_multiline_string(font,Vector2(8,WORDS+50+down+10),RoninFaces.ending(chosen),HORIZONTAL_ALIGNMENT_LEFT,wide,17,3,GOLD.lerp(CREAM,.45))
	# How it went, and what it is worth.
	var x: float=734.0
	draw_rect(Rect2(x,WORDS-4,size.x-x,188),Color(1,1,1,.045))
	draw_string(font,Vector2(x+18,WORDS+20),"HOW IT WENT",HORIZONTAL_ALIGNMENT_LEFT,-1,12,TEAL)
	var lines: Array[String]=RoninFaces.record(Progress,chosen)
	for index in lines.size(): draw_string(font,Vector2(x+18,WORDS+44+index*23),lines[index],HORIZONTAL_ALIGNMENT_LEFT,size.x-x-30,16,IVORY if index==0 else MUTED)
	var road: String=str(Progress.records.get(chosen,{}).get("path",""))
	if beaten and not road.is_empty(): draw_string(font,Vector2(x+18,WORDS+90),"On the %s's path" % RoninPath.info(road).name,HORIZONTAL_ALIGNMENT_LEFT,size.x-x-30,16,MUTED)
	draw_string(font,Vector2(x+18,WORDS+124),"LEFT YOU" if beaten else "LEAVES BEHIND",HORIZONTAL_ALIGNMENT_LEFT,-1,12,TEAL)
	draw_multiline_string(font,Vector2(x+18,WORDS+147),RoninFaces.gift(Progress,chosen) if met else "? ? ?",HORIZONTAL_ALIGNMENT_LEFT,size.x-x-30,16,2,GOLD if beaten else MUTED)
