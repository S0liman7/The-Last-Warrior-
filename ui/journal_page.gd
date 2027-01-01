extends Control
## The Journal: everything there is to do beside the road, and how far he has come with it. The five
## stolen letters, the five trials of his master, the little stone Jizo and the black mirror. What he
## has not seen yet stays a rumour: the land it is in, and no more.
const INK:=Color("dee7e3")
const MUTED:=Color("9dafba")
const DIM:=Color("6c7a8c")
const GOLD:=Color("f2c66d")
const TEAL:=Color("8edbca")
const RED:=Color("d8432f")
const ROW:=Vector2(548,62)
const RIGHT: float=580.0
const GIFTS: Dictionary={"breath":"+1 Healing Breath","ki":"+25 Spirit","seal":"+1 health seal"}
var rooms: Dictionary=RoninWorld.all_rooms()

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var font: Font=ThemeDB.fallback_font
	_heading(font,Vector2.ZERO,"LETTERS THAT NEVER ARRIVED",RoninQuests.delivered(Progress),RoninQuests.LETTERS.size())
	for index in RoninQuests.LETTER_ORDER.size(): _letter(font,RoninQuests.LETTER_ORDER[index],Vector2(0,26+index*(ROW.y+5)))
	_heading(font,Vector2(RIGHT,0),"TRIALS OF YOUR MASTER",RoninQuests.seals(Progress),RoninQuests.TRIALS.size())
	for index in RoninQuests.TRIAL_ORDER.size(): _trial(font,RoninQuests.TRIAL_ORDER[index],Vector2(RIGHT,26+index*(ROW.y+5)))
	_heading(font,Vector2(0,372),"JIZŌ OF THE ROAD",RoninQuests.jizo(Progress),RoninQuests.JIZO_COUNT)
	_jizo_row(font,Vector2(0,398))
	_heading(font,Vector2(RIGHT,372),"THE BLACK MIRROR",-1,0)
	_mirror(font,Vector2(RIGHT,398))

func _heading(font: Font,at: Vector2,text: String,done: int,all: int) -> void:
	draw_string(font,at+Vector2(0,15),text,HORIZONTAL_ALIGNMENT_LEFT,-1,14,TEAL)
	if all>0: draw_string(font,at+Vector2(ROW.x-100,15),"%d / %d" % [done,all],HORIZONTAL_ALIGNMENT_RIGHT,100,14,GOLD)

func _box(at: Vector2,size_value: Vector2,bright: bool) -> void:
	draw_rect(Rect2(at,size_value),Color(1,1,1,.045 if bright else .018))

func _lines(font: Font,at: Vector2,title: String,text: String,ink: Color,tone: Color) -> void:
	draw_string(font,at+Vector2(66,24),title,HORIZONTAL_ALIGNMENT_LEFT,ROW.x-76,17,ink)
	draw_multiline_string(font,at+Vector2(66,43),text,HORIZONTAL_ALIGNMENT_LEFT,ROW.x-76,13,2,tone)

## The room something stands in: a champion ("champion"), or an object of one kind and name.
func _room_with(kind: String,id: String) -> String:
	for name: String in rooms:
		var data: Dictionary=rooms[name]
		if kind=="champion":
			if data.has("champion") and data.champion[0]==id: return name
		elif data.objects.any(func(object: Array) -> bool: return object[0]==kind and object[2]==id): return name
	return ""

# --- Letters ------------------------------------------------------------------------------------------
func _letter(font: Font,person: String,at: Vector2) -> void:
	var letter: Dictionary=RoninQuests.LETTERS[person]
	var thief: String=RoninQuests.thief(person)
	var info: Dictionary=RoninQuests.CHAMPIONS[thief]
	var camp: String=_room_with("champion",thief)
	var reader: String=str(letter.name).replace("The ","the ")
	var delivered: bool=Progress.flags.has("delivered_"+person)
	var carried: bool=RoninQuests.carries(Progress,person)
	_box(at,ROW,delivered or carried)
	var middle: Vector2=at+Vector2(34,31)
	if delivered:
		_envelope(middle,Color("d9c9a0"),true)
		_lines(font,at,"Delivered to "+reader,"From %s.  %s." % [str(letter.from).replace("A ","a ").replace("His ","his "),GIFTS[letter.gift]],INK,TEAL)
	elif carried:
		_envelope(middle,Color("f1e7cf"),false)
		_lines(font,at,"A letter for "+reader,"It is waited for: %s." % letter.where,GOLD,INK)
	elif Progress.visited.has(camp):
		_blade(middle,info.aura)
		_lines(font,at,info.name,"%s.  Sits on a stolen letter." % rooms[camp].name,INK,MUTED)
	else:
		_unknown(font,middle)
		_lines(font,at,"? ? ?","Somewhere in the %s, a thief sits on a stolen letter." % RoninWorld.region(info.region).name,DIM,DIM)

func _envelope(at: Vector2,paper: Color,open: bool) -> void:
	draw_rect(Rect2(at-Vector2(21,14),Vector2(42,28)),Color("12161f"))
	draw_rect(Rect2(at-Vector2(19,12),Vector2(38,24)),paper)
	draw_polyline(PackedVector2Array([at+Vector2(-19,-12),at+Vector2(0,3),at+Vector2(19,-12)]),paper.darkened(.35),1.6)
	if open: draw_polyline(PackedVector2Array([at+Vector2(4,6),at+Vector2(10,13),at+Vector2(23,-5)]),TEAL,3.5)
	else: draw_rect(Rect2(at-Vector2(4,1),Vector2(8,8)),RED)

func _blade(at: Vector2,colour: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at+Vector2(0,-20),at+Vector2(20,0),at+Vector2(0,20),at+Vector2(-20,0)]),Color(colour,.22))
	draw_line(at+Vector2(-11,11),at+Vector2(12,-12),Color("dfe6ee"),3.0)
	draw_line(at+Vector2(-9,3),at+Vector2(-3,9),colour,3.0)
	draw_line(at+Vector2(-13,13),at+Vector2(-9,9),Color("6b4a2a"),4.0)

func _unknown(font: Font,at: Vector2) -> void:
	draw_rect(Rect2(at-Vector2(20,20),Vector2(40,40)),Color(DIM,.5),false,1.2)
	draw_string(font,at+Vector2(-20,8),"?",HORIZONTAL_ALIGNMENT_CENTER,40,22,Color(DIM,.8))

# --- Trials -------------------------------------------------------------------------------------------
func _trial(font: Font,id: String,at: Vector2) -> void:
	var info: Dictionary=RoninQuests.TRIALS[id]
	var gate: String=_room_with("door","trial_"+id)
	var taken: bool=Progress.flags.has("trial_"+id)
	var seen: bool=Progress.visited.has(gate) or Progress.visited.has(info.room)
	var skill: String=RoninSkills.title(info.skill) if RoninSkills.ORDER.has(info.skill) else "Iaido Strike"
	_box(at,ROW,taken)
	var middle: Vector2=at+Vector2(34,31)
	if taken:
		draw_rect(Rect2(middle-Vector2(20,20),Vector2(40,40)),Color("3a2a14"))
		draw_rect(Rect2(middle-Vector2(20,20),Vector2(40,40)),GOLD,false,2.0)
		KanjiArt.draw_char(self,str(info.kanji),middle-Vector2(14,14),28,GOLD,3.4)
		_lines(font,at,str(info.seal).capitalize().replace(" Of "," of ").replace(" The "," the "),info.gain,INK,TEAL)
	elif seen:
		draw_rect(Rect2(middle-Vector2(20,20),Vector2(40,40)),Color("12161f"))
		draw_rect(Rect2(middle-Vector2(20,20),Vector2(40,40)),Color(GOLD,.4),false,1.2)
		KanjiArt.draw_char(self,str(info.kanji),middle-Vector2(14,14),28,Color(GOLD,.55),3.0)
		var known: bool=info.skill=="iaido" or Progress.has_skill(info.skill)
		_lines(font,at,info.name,"A black gate off the %s.  It asks for the %s%s." % [rooms[gate].name,skill,"" if known else ", which you have not learned"],INK,MUTED)
	else:
		_unknown(font,middle)
		_lines(font,at,"? ? ?","Your master left a gate somewhere in the %s." % RoninWorld.region(rooms[gate].region).name,DIM,DIM)

# --- The Jizo -------------------------------------------------------------------------------------------
func _jizo_row(font: Font,at: Vector2) -> void:
	_box(at,Vector2(ROW.x,138),false)
	for index in RoninQuests.JIZO_COUNT:
		var land: int=index/3
		var x: float=at.x+26+land*106+(index%3)*30
		_statue(Vector2(x,at.y+56),Progress.flags.has("jizo_%d" % (index+1)))
		if index%3==1:
			var name: String=RoninWorld.region(land).name
			var reached: bool=rooms.keys().any(func(id: String) -> bool: return rooms[id].region==land and Progress.visited.has(id))
			draw_string(font,Vector2(x-50,at.y+74),name if reached else "? ? ?",HORIZONTAL_ALIGNMENT_CENTER,100,11,MUTED if reached else DIM)
	# What five, ten and fifteen of them give.
	var met: int=RoninQuests.jizo(Progress)
	var from: Vector2=at+Vector2(18,96)
	var wide: float=ROW.x-36
	draw_rect(Rect2(from,Vector2(wide,5)),Color(1,1,1,.08))
	draw_rect(Rect2(from,Vector2(wide*met/RoninQuests.JIZO_COUNT,5)),GOLD)
	for step: Array in RoninQuests.JIZO_GIFTS:
		var x: float=from.x+wide*int(step[0])/RoninQuests.JIZO_COUNT
		var reached: bool=met>=int(step[0])
		draw_rect(Rect2(x-3,from.y-3,6,11),GOLD if reached else DIM)
		draw_string(font,Vector2(x-156,from.y+27),"%d:  %s" % [step[0],GIFTS[step[1]]],HORIZONTAL_ALIGNMENT_RIGHT,160,12,TEAL if reached else MUTED)

func _statue(at: Vector2,met: bool) -> void:
	var stone: Color=Color("a4a8b2") if met else Color(DIM,.45)
	draw_rect(Rect2(at-Vector2(9,3),Vector2(18,4)),stone.darkened(.35))
	draw_colored_polygon(PackedVector2Array([at+Vector2(-7,-3),at+Vector2(7,-3),at+Vector2(6,-20),at+Vector2(-6,-20)]),stone)
	draw_circle(at+Vector2(0,-25),6.5,stone)
	if met:
		draw_colored_polygon(PackedVector2Array([at+Vector2(-7,-20),at+Vector2(7,-20),at+Vector2(0,-10)]),RED)
		draw_colored_polygon(PackedVector2Array([at+Vector2(-7,-27),at+Vector2(7,-27),at+Vector2(4,-33),at+Vector2(-4,-33)]),RED)

# --- The mirror -------------------------------------------------------------------------------------------
func _mirror(font: Font,at: Vector2) -> void:
	_box(at,Vector2(ROW.x,138),RoninQuests.mirror_open(Progress))
	var middle: Vector2=at+Vector2(74,69)
	var awake: bool=RoninQuests.mirror_open(Progress)
	var beaten: bool=Progress.flags.has("kage_defeated")
	draw_circle(middle,52,Color("6b5a34"))
	draw_circle(middle,45,Color("05070c") if not awake else Color("241018") if not beaten else Color("2a3a48"))
	if awake and not beaten: draw_circle(middle+Vector2(0,6),24,Color(1,.17,.24,.22))
	for index in 5:
		var spot: Vector2=middle+Vector2.from_angle(-PI*.5+index*TAU/5.0)*48.5
		var taken: bool=Progress.flags.has("trial_"+RoninQuests.TRIAL_ORDER[index])
		draw_circle(spot,7,Color("2a2214"))
		draw_circle(spot,5,GOLD if taken else Color("15110a"))
	var title: String="It has gone dark"
	var text: String="A round mirror of black bronze hangs in the dojo at the Forest Edge, with five empty settings in its frame."
	if beaten:
		title="Your shadow walks with you"
		text="The mirror in the dojo shows an old man with a letter. He looks a little like somebody you used to know."
	elif awake:
		title="Something in it is awake"
		text="Five seals, five lights. In the dojo at the Forest Edge the mirror shows a ronin who does not move when you do."
	elif not Progress.visited.has("dojo"):
		title="? ? ?"
		text="Five seals open one last door. Your master never said where it is."
	draw_string(font,at+Vector2(150,38),title,HORIZONTAL_ALIGNMENT_LEFT,ROW.x-166,18,INK if title!="? ? ?" else DIM)
	draw_multiline_string(font,at+Vector2(150,62),text,HORIZONTAL_ALIGNMENT_LEFT,ROW.x-166,14,4,MUTED)
