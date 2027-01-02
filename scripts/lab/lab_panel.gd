class_name LabPanel
extends Control
## The panel of the test room: his state and the part of the move that is running, his Spirit, his opponent,
## what that one has taken, his last moves, and the keys. It only reads the game.
const WIDE: float=296.0
const TALL: float=607.0
const AT:=Vector2(962,74)
const EDGE: float=14.0
## The list of his last moves: how many lines it has, and how far they are apart.
const MOVE_LINES: int=4
const MOVE_LINE: float=17.0
const INK:=Color("f4eee0")
const DIM:=Color("93a5ae")
const TEAL:=Color("79d6c6")
const GOLD:=Color("ffd98a")
const SPIRIT:=Color("6fc7f2")
const WARNING:=Color("ff8a6b")
const PART_NAMES: Dictionary[String,String]={"startup":"START-UP","active":"ACTIVE","recovery":"RECOVERY"}
var lab: CombatLab
var font: Font=ThemeDB.fallback_font
var _y: float=0.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	position=AT
	size=Vector2(WIDE,TALL)

func _process(_delta: float) -> void: queue_redraw()

func _text(x: float,y: float,text: String,colour: Color,pixels: int=14,align: HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font,Vector2(x,y),text,align,WIDE-EDGE-x if align!=HORIZONTAL_ALIGNMENT_LEFT else -1.0,pixels,colour)

## A line of the panel: a name on the left, and its value.
func _row(title: String,value: String,colour: Color=INK) -> void:
	_y+=21.0
	_text(EDGE,_y,title,DIM,13)
	_text(104,_y,value,colour)

func _line() -> void:
	_y+=12.0
	draw_line(Vector2(EDGE,_y),Vector2(WIDE-EDGE,_y),Color(1,1,1,.14),1.0)

func _bar(share: float,colour: Color) -> void:
	_y+=8.0
	draw_rect(Rect2(EDGE,_y,WIDE-EDGE*2.0,9),Color(1,1,1,.10))
	draw_rect(Rect2(EDGE,_y,(WIDE-EDGE*2.0)*clampf(share,0.0,1.0),9),colour)
	_y+=9.0

## How long his last stop was. With "Freeze on blows" off there is none.
func stop_words(stop: HitFreeze) -> String:
	if not Progress.settings.freeze: return "freeze off"
	return "freeze %.2f s" % stop.length if stop.length>0.0 else ""

func _draw() -> void:
	var p=lab.game.player
	if not is_instance_valid(p) or p.fsm==null or p.fsm.current==null: return
	draw_rect(Rect2(Vector2.ZERO,size),Color(.03,.045,.065,.86))
	draw_rect(Rect2(Vector2.ZERO,size),Color("344d5c"),false,1.0)
	_y=22.0
	_text(EDGE,_y,CombatLab.TITLE.to_upper(),TEAL,13)
	_text(EDGE,_y,"%d FPS" % Engine.get_frames_per_second(),DIM,13,HORIZONTAL_ALIGNMENT_RIGHT)
	_y+=8.0
	_row("State",p.fsm.state_name)
	_text(EDGE,_y,stop_words(p.hit_freeze),GOLD if p.hit_freeze.holding else DIM,13,HORIZONTAL_ALIGNMENT_RIGHT)
	_row("Move",CombatLab.move_name(p),BoxView.PARTS[p.fsm.current.part()])
	_parts(p.fsm.current)
	_row("Spirit","%d / %d" % [p.ki,p.max_ki],SPIRIT)
	_bar(p.ki/p.max_ki,SPIRIT)
	_row("Speed","%d, %d" % [p.velocity.x,p.velocity.y])
	_row("In the air","no" if p.is_on_floor() else "yes, %d px up" % maxf(0.0,lab.foe_at.y-p.position.y))
	_row("Air cuts left","%d%s" % [p.air_cuts_left(),"   (+3 from a skill)" if p.spare_combo else " of %d" % p.AIR_COMBO.size()])
	_line()
	if is_instance_valid(lab.foe): _opponent(lab.foe,absf(lab.foe.position.x-p.position.x))
	_line()
	_row("Last blow","%s   %d%%" % [lab.last_blow,roundi(lab.last_share*100.0)] if lab.combo>0 else "none yet",GOLD)
	var running: bool=lab.combo_left>0.0
	_row("Combo","%d %s   %d%%   (best %d)" % [lab.combo if running else 0,"hit" if running and lab.combo==1 else "hits",roundi(lab.combo_share*100.0) if running else 0,lab.best_combo])
	_row("Lost presses","none" if lab.lost==0 else "%d   (the last: %s)" % [lab.lost,lab.last_lost],INK if lab.lost==0 else WARNING)
	_line()
	_y+=19.0
	_text(EDGE,_y,"Last moves",DIM,13)
	_y+=4.0
	_moves()
	_line()
	_hints([["1","Boxes: "+("on" if lab.boxes.visible else "off")],["2","Start again"],["3","Spirit full / empty"],["4","Slow: "+("on" if lab.slow else "off")],
		["5","Next enemy"],["6","Next guardian"],["7","Fights back: "+("yes" if lab.fights else "no")],["Esc","Pause, leave"]])

## Who stands there, how far away, what he is doing, and how far his balance is shaken.
func _opponent(foe: Node2D,apart: float) -> void:
	_row("Opponent",foe.profile.display_name)
	_row("Distance","%d px" % apart)
	if lab.who!="dummy": _text(EDGE,_y,"health %d / %d" % [foe.health.current,foe.health.maximum],DIM,13,HORIZONTAL_ALIGNMENT_RIGHT)
	var words: String=CombatLab.doing(foe)
	_row("It is",words,GOLD if words.contains("launch") else DIM if foe.getting_up() else INK)
	if foe.has_method("stagger_ratio"):
		_row("Stagger","%d / %d" % [foe.stagger,foe.stagger_max],GOLD)
		_bar(foe.stagger_ratio(),GOLD)
	else: _row("Launch","parry or Iaido Strike first" if foe.has_method("can_be_launched") else "at any time")

## The keys, two in a line.
func _hints(keys: Array) -> void:
	for index in keys.size():
		if index%2==0: _y+=19.0
		var x: float=EDGE if index%2==0 else WIDE*.5+6.0
		_text(x,_y,keys[index][0],GOLD,13)
		_text(x+10.0+font.get_string_size(keys[index][0],HORIZONTAL_ALIGNMENT_LEFT,-1,13).x,_y,keys[index][1],INK,13)

## The three parts of a move; the one that is running is lit.
func _parts(state: PlayerState) -> void:
	var running: String=state.part()
	var seconds: Array[float]=state.times()
	var wide: float=(WIDE-EDGE*2.0-8.0)/3.0
	_y+=9.0
	for index in 3:
		var part: String=PART_NAMES.keys()[index]
		var at:=Rect2(EDGE+index*(wide+4.0),_y,wide,30)
		var lit: bool=part==running
		draw_rect(at,BoxView.PARTS[part] if lit else Color(BoxView.PARTS[part],.13))
		draw_string(font,at.position+Vector2(0,13),PART_NAMES[part],HORIZONTAL_ALIGNMENT_CENTER,wide,11,Color("10161c") if lit else DIM)
		if not seconds.is_empty(): draw_string(font,at.position+Vector2(0,26),"%.2f s" % seconds[index],HORIZONTAL_ALIGNMENT_CENTER,wide,11,Color("10161c") if lit else DIM)
	_y+=32.0

## His last moves in a row, as many as the lines hold. The newest is the brightest.
func _moves() -> void:
	var names: Array[String]=lab.moves.duplicate()
	var places: Array[Vector2]=places_of(names)
	while not names.is_empty() and places[-1].y>=MOVE_LINES*MOVE_LINE:
		names.pop_front()
		places=places_of(names)
	for index in names.size():
		var newest: bool=index==names.size()-1
		_text(places[index].x,_y+MOVE_LINE+places[index].y,names[index]+("" if newest else "  ›"),INK if newest else Color(INK,.62),13)
	_y+=MOVE_LINES*MOVE_LINE

## Where each of these names stands, one behind the other and line under line.
func places_of(names: Array[String]) -> Array[Vector2]:
	var places: Array[Vector2]=[]
	var at:=Vector2(EDGE,0)
	for index in names.size():
		var wide: float=font.get_string_size(names[index]+("" if index==names.size()-1 else "  ›  "),HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
		if at.x+wide>WIDE-EDGE+12.0: at=Vector2(EDGE,at.y+MOVE_LINE)
		places.append(at)
		at.x+=wide
	return places
