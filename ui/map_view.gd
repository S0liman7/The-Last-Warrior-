extends Control
## The five lands: one row per region (its kanji and name on the left), rooms left to right:
## the main road in the first three columns, each side area in the next two, the dojo and the
## dawn last. Only visited rooms are drawn; shrines carry a red mark, arenas a banner, and gold
## marks you. Dotted lines join rooms linked by a passage rather than the road.
## The small marks in the corner of a room are the things beside the road (RoninQuests.marks()):
## hollow while they are open, filled once they are done. The trials and the far side of the mirror
## have no place on a map, and neither have the arenas of the night parade: they are drawn as part of
## the room their gate stands in.
var current_room: String = RoninWorld.START_ROOM
## The room under the finger on the travel page.
var picked: String = ""
var rooms: Dictionary = RoninWorld.all_rooms()
const CELL:=Vector2(148,52)
const ORIGIN:=Vector2(130,6)
const LEGEND: Array=[["here","you"],["shrine","shrine"],["guardian","guardian's arena"],["champion","named thief"],["letter","letter to give"],["trial","trial"],["night","night gate"],["jizo","Jizō"]]

func on_map(id: String) -> bool:
	return Progress.visited.has(id) and not rooms[id].has("trial") and not rooms[id].get("unmapped",false)

func _cell(data: Dictionary) -> Vector2:
	return ORIGIN+Vector2(data.map.x*CELL.x,data.map.y*(CELL.y+4))

func _centre(data: Dictionary) -> Vector2:
	return _cell(data)+Vector2(CELL.x*.5-8,CELL.y*.5-4)

## The frame of a room on the map.
func frame_of(id: String) -> Rect2:
	return Rect2(_cell(rooms[id]),Vector2(CELL.x-16,CELL.y-10))

func _draw() -> void:
	var font: Font=ThemeDB.fallback_font
	for index in RoninWorld.REGIONS.size():
		var info: Dictionary=RoninWorld.REGIONS[index]
		var y: float=ORIGIN.y+index*(CELL.y+4)
		var reached: bool=rooms.keys().any(func(id: String) -> bool: return rooms[id].region==index and Progress.visited.has(id))
		var tint: Color=info.accent if reached else Color("4a5466")
		draw_rect(Rect2(0,y,122,CELL.y-6),Color(info.near,.55 if reached else .25))
		KanjiArt.draw_text(self,info.kanji,Vector2(6,y+4),20,Color(.92,.2,.16,1.0 if reached else .3),2.5)
		draw_string(font,Vector2(6,y+40),str(info.name).to_upper() if reached else "? ? ?",HORIZONTAL_ALIGNMENT_LEFT,-1,10,tint)
		# Seals for a fallen guardian (red) and a fallen mini-boss (gold).
		if Progress.flags.has(RoninWorld.GUARDIANS[index]+"_defeated"): draw_rect(Rect2(104,y+6,10,10),Color("d8432f"))
		if Progress.flags.has(RoninWorld.MINI_BOSSES[index]+"_defeated"): draw_rect(Rect2(104,y+20,10,10),Color("f2c66d"))
	# The road between visited neighbours.
	for id: String in rooms:
		if not on_map(id): continue
		var data: Dictionary=rooms[id]
		var neighbour: String=data.right
		if neighbour!="" and on_map(neighbour):
			draw_line(_centre(data),_centre(rooms[neighbour]),Color("6c7a8c"),2)
	# Passages (the dojo gate, the side areas): dotted.
	for id: String in rooms:
		if not on_map(id): continue
		for object in rooms[id].objects:
			if object[0]!="door" or not RoninWorld.DOORS.has(object[2]): continue
			var target: String=RoninWorld.DOORS[object[2]][0]
			if not rooms.has(target) or not on_map(target): continue
			var a: Vector2=_centre(rooms[id])
			var b: Vector2=_centre(rooms[target])
			for k in 12: draw_rect(Rect2(a.lerp(b,k/12.0),Vector2(3,3)),Color("6c7a8c"))
	for id: String in rooms:
		if on_map(id): _room(font,id)
	_legend(font)

func _room(font: Font,id: String) -> void:
	var data: Dictionary=rooms[id]
	var at: Vector2=_cell(data)
	var here: bool=rooms[current_room].map==data.map
	var colour: Color=Color("f2c66d") if here else Color("8edbca") if id==picked else Color("8a96a8")
	var frame:=frame_of(id)
	draw_rect(frame,Color("1b2333"))
	draw_rect(frame,colour,false,2)
	draw_string(font,at+Vector2(6,29),str(data.name),HORIZONTAL_ALIGNMENT_LEFT,CELL.x-26,11,colour)
	if Progress.checkpoints.has(id): _mark("shrine",at+Vector2(CELL.x-24,9),true)
	if data.has("boss_id"): _mark("guardian",at+Vector2(CELL.x-37,10),Progress.flags.has(str(data.boss_id)+"_defeated"))
	var x: float=11.0
	for mark: Array in RoninQuests.marks(Progress,data):
		_mark(mark[0],at+Vector2(x,10),mark[1])
		x+=14.0
	if here:
		var pulse: float=.6+.4*sin(Time.get_ticks_msec()*.006)
		draw_rect(Rect2(at+Vector2(6,CELL.y-17),Vector2(CELL.x-28,3)),Color(colour,pulse))

## One little sign, about ten pixels wide around `at`.
func _mark(kind: String,at: Vector2,done: bool) -> void:
	match kind:
		"here": draw_rect(Rect2(at-Vector2(6,1),Vector2(12,3)),Color("f2c66d"))
		"shrine": draw_rect(Rect2(at-Vector2(3.5,3.5),Vector2(7,7)),Color("d8432f"))
		"guardian":
			draw_rect(Rect2(at-Vector2(4,5),Vector2(3,15)),Color("e2d2bd"))
			draw_rect(Rect2(at-Vector2(1,5),Vector2(9,7)),Color("b8392c") if not done else Color("6c7a8c"))
		"champion":
			var points:=PackedVector2Array([at+Vector2(0,-6),at+Vector2(6,0),at+Vector2(0,6),at+Vector2(-6,0)])
			if done: draw_colored_polygon(points,Color("6c7a8c"))
			else:
				draw_colored_polygon(points,Color("ff6a3c"))
				draw_circle(at,1.8,Color("1b2333"))
		"letter":
			draw_rect(Rect2(at-Vector2(6,4),Vector2(12,8)),Color("f1e7cf") if not done else Color("6c7a8c"))
			draw_polyline(PackedVector2Array([at+Vector2(-6,-4),at+Vector2(0,1),at+Vector2(6,-4)]),Color("1b2333"),1.2)
			if not done: draw_rect(Rect2(at-Vector2(1.5,.5),Vector2(3,3)),Color("c4392e"))
		"trial":
			var square:=Rect2(at-Vector2(4.5,4.5),Vector2(9,9))
			if done: draw_rect(square,Color("f2c66d"))
			else: draw_rect(square,Color("f2c66d"),false,1.6)
		"night":
			# A paper lantern: it burns as long as somebody waits behind the gate.
			var paper:=Rect2(at-Vector2(3.5,4),Vector2(7,8))
			if not done:
				draw_circle(at,8,Color("c9a0ff",.22))
				draw_rect(paper,Color("c9a0ff"))
				draw_rect(Rect2(at-Vector2(1,2.5),Vector2(2,5)),Color("fff4e0"))
			else: draw_rect(paper,Color("6c7a8c"))
			draw_rect(Rect2(at-Vector2(4.5,6),Vector2(9,2)),Color("2a2030") if not done else Color("4a5466"))
			draw_rect(Rect2(at+Vector2(-4.5,4),Vector2(9,2)),Color("2a2030") if not done else Color("4a5466"))
		"jizo":
			if done: draw_circle(at,4.2,Color("d8432f"))
			else: draw_arc(at,3.8,0,TAU,14,Color("dee7e3"),1.5)

func _legend(font: Font) -> void:
	var x: float=ORIGIN.x+8
	var y: float=ORIGIN.y+5*(CELL.y+4)+14
	for entry: Array in LEGEND:
		_mark(entry[0],Vector2(x,y),false)
		draw_string(font,Vector2(x+13,y+5),entry[1],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("9dafba"))
		x+=font.get_string_size(entry[1],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+40
	draw_string(font,Vector2(x-4,y+5),"filled: done",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("6c7a8c"))
