extends Control
## The five lands: one row per region (its kanji and name on the left), rooms left to right:
## the main road in the first three columns, each side area in the next two, the dojo and the
## dawn last. Only visited rooms are drawn; shrines carry a red mark, arenas a banner, and gold
## marks you. Dotted lines join rooms linked by a passage rather than the road.
var current_room: String = RoninWorld.START_ROOM
const CELL:=Vector2(148,52)
const ORIGIN:=Vector2(130,6)

func _cell(data: Dictionary) -> Vector2:
	return ORIGIN+Vector2(data.map.x*CELL.x,data.map.y*(CELL.y+4))

func _centre(data: Dictionary) -> Vector2:
	return _cell(data)+Vector2(CELL.x*.5-8,CELL.y*.5-4)

func _draw() -> void:
	var rooms: Dictionary=RoninWorld.all_rooms()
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
		if not Progress.visited.has(id): continue
		var data: Dictionary=rooms[id]
		var neighbour: String=data.right
		if neighbour!="" and Progress.visited.has(neighbour):
			draw_line(_centre(data),_centre(rooms[neighbour]),Color("6c7a8c"),2)
	# Passages (the dojo gate, the side areas): dotted.
	for id: String in rooms:
		if not Progress.visited.has(id): continue
		for object in rooms[id].objects:
			if object[0]!="door" or not RoninWorld.DOORS.has(object[2]): continue
			var target: String=RoninWorld.DOORS[object[2]][0]
			if not Progress.visited.has(target) or not rooms.has(target): continue
			var a: Vector2=_centre(rooms[id])
			var b: Vector2=_centre(rooms[target])
			for k in 12: draw_rect(Rect2(a.lerp(b,k/12.0),Vector2(3,3)),Color("6c7a8c"))
	for id: String in rooms:
		if not Progress.visited.has(id): continue
		var data: Dictionary=rooms[id]
		var at: Vector2=_cell(data)
		var here: bool=id==current_room
		var colour: Color=Color("f2c66d") if here else Color("8a96a8")
		var box:=Rect2(at,Vector2(CELL.x-16,CELL.y-10))
		draw_rect(box,Color("1b2333"))
		draw_rect(box,colour,false,2)
		draw_string(font,at+Vector2(6,26),str(data.name),HORIZONTAL_ALIGNMENT_LEFT,CELL.x-26,11,colour)
		if Progress.checkpoints.has(id):
			draw_rect(Rect2(at+Vector2(CELL.x-28,5),Vector2(7,7)),Color("d8432f"))
		if data.has("boss_id"):
			draw_rect(Rect2(at+Vector2(CELL.x-41,5),Vector2(3,15)),Color("e2d2bd"))
			draw_rect(Rect2(at+Vector2(CELL.x-38,5),Vector2(9,7)),Color("b8392c") if not Progress.flags.has(str(data.boss_id)+"_defeated") else Color("6c7a8c"))
		if here:
			var pulse: float=.6+.4*sin(Time.get_ticks_msec()*.006)
			draw_rect(Rect2(at+Vector2(6,CELL.y-20),Vector2(CELL.x-28,3)),Color(colour,pulse))
