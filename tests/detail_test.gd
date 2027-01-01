extends "res://tests/combat_case.gd"
## Every stone and every leaf (version 2.8): the painted pictures and how they join, the pieces of every
## room, the plants, prints and animals that answer the ronin, the marks a fight leaves on both sides, the
## scroll "Faces of the road" with its records, the painted blows (what one sees is what hurts), and the
## pictures of the story.
## (BOT_ONLY=pictures,blows,land,wear,faces,story checks only those parts; wear1 and wear2 are its two halves.)
const QA_SAVE:="user://qa-detail.json"
const THIEVES: Dictionary={"gonta":"bamboo_grove","gankei":"bell_court","groom":"lantern_village","shirogane":"snow_trail","jubei":"castle_gate"}
var only: PackedStringArray=[]

func wanted(part: String) -> bool: return only.is_empty() or only.has(part)

func checks() -> void:
	label="DETAIL"
	if not OS.get_environment("BOT_ONLY").is_empty(): only=OS.get_environment("BOT_ONLY").split(",")
	if wanted("pictures"): pictures()
	if wanted("blows"): await blows()
	if wanted("land"): await land()
	if wanted("wear") or wanted("wear1"): await wear(0)
	if wanted("wear") or wanted("wear2"): await wear(1)
	if wanted("faces"): await faces()
	if wanted("story"): await story()
	if FileAccess.file_exists(QA_SAVE): DirAccess.remove_absolute(QA_SAVE)

func say(list: Array) -> String: return "" if list.is_empty() else " ("+", ".join(list)+")"

func constants(script: String) -> Dictionary: return load("res://"+script).get_script_constant_map()

# --- The pictures -----------------------------------------------------------------------------------
func image_of(texture: Texture2D) -> Image:
	var image: Image=texture.get_image()
	if image.is_compressed(): image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	return image

## What is wrong with a strip of `count` cells (empty when nothing is).
func strip(id: String,texture: Texture2D,cells: int) -> String:
	if cells<1 or texture.get_width()%cells!=0: return "%s: %d px for %d cells" % [id,texture.get_width(),cells]
	var image: Image=image_of(texture)
	var wide: int=texture.get_width()/cells
	for k in cells:
		if image.get_region(Rect2i(k*wide,0,wide,image.get_height())).is_invisible(): return "%s: cell %d is empty" % [id,k]
	return ""

## Whether a picture can be laid next to itself: the edge at the join is hardly harder than the hardest
## edge inside it (a post or a stalk may stand just there). Across, or down.
func joins(texture: Texture2D,down: bool=false) -> bool:
	var image: Image=image_of(texture)
	var bytes: PackedByteArray=image.get_data()
	var row: int=image.get_width()*4
	var count: int=image.get_height() if down else image.get_width()
	var deep: int=image.get_width() if down else image.get_height()
	var along: int=row if down else 4
	var aside: int=4 if down else row
	var hardest: int=0
	var join: int=0
	for a in count:
		var edge: int=0
		for b in range(0,deep,3):
			var one: int=a*along+b*aside
			var two: int=((a+1)%count)*along+b*aside
			for k in 4: edge+=absi(bytes[one+k]-bytes[two+k])
		if a==count-1: join=edge
		else: hardest=maxi(hardest,edge)
	return join<=hardest*1.2

func pictures() -> void:
	var wrong: Array[String]=[]
	var strips: int=0
	var growth: Dictionary=constants("scripts/world/undergrowth.gd")
	var things: Dictionary=constants("scripts/interactable.gd")
	var lists: Array=[["blows",BlowArt.PICTURES,BlowArt.CELLS],["life",LifeArt.PICTURES,LifeArt.FRAMES],["people",things.PEOPLE,{}]]
	for list: Array in lists:
		for id: String in list[1]:
			strips+=1
			var problem: String=strip(list[0]+"/"+id,list[1][id],int(list[2].get(id,4 if list[0]=="people" else 0)))
			if not problem.is_empty(): wrong.append(problem)
	for index in growth.STRIPS.size():
		strips+=1
		var problem: String=strip("plants %d" % index,growth.STRIPS[index],8)
		if not problem.is_empty(): wrong.append(problem)
	check(wrong.is_empty() and strips>110,"%d strips hold as many steps as the game counts, and no step is empty" % strips+say(wrong))
	# What repeats must fit itself: the layers behind the road, the walls of the halls, the ground.
	var background: Dictionary=constants("scripts/background.gd")
	var hard: Array[String]=[]
	var laid: int=0
	for art: Dictionary in [background.ART,NightSky.ART]:
		for id: String in art:
			if art[id].get_width()<512: continue
			laid+=1
			if not joins(art[id]): hard.append(id)
	for list: Array in [GroundArt.BODY,GroundArt.LIP]:
		for index in list.size():
			laid+=1
			if not joins(list[index]): hard.append("ground %d across" % index)
	for list: Array in [GroundArt.BODY,GroundArt.SIDE]:
		for index in list.size():
			if not joins(list[index],true): hard.append("ground %d down" % index)
	check(hard.is_empty() and laid>50,"%d pictures that repeat fit their own other side" % laid+say(hard))
	check(GroundArt.BODY.size()==5 and GroundArt.LIP.size()==5 and GroundArt.SIDE.size()==5 and growth.STRIPS.size()==6,"Every land has its own ground, edge, cliff and plants")
	# Every piece that a script asks for by name has been painted.
	var missing: Array[String]=[]
	var asked: Dictionary={}
	var finder:=RegEx.create_from_string("SceneryArt\\.(?:piece|part|bent|frame|cloth|flag)\\(\\w+,\"(\\w+)\"(?: if [^,]+? else \"(\\w+)\")?")
	for script: String in scripts_in("res://scripts"):
		for found in finder.search_all(FileAccess.get_file_as_string(script)):
			for k in [1,2]: if not found.get_string(k).is_empty(): asked[found.get_string(k)]=true
	var details: Dictionary=constants("scripts/world_details.gd")
	for kind: String in details.STANDS: for id: String in details.STANDS[kind]: asked[id]=true
	for kind: String in details.TREES: for id: String in details.TREES[kind][0]: asked[id]=true
	for id: String in asked: if not SceneryArt.ART.has(id): missing.append(id)
	check(missing.is_empty() and asked.size()>70,"%d pieces of scenery are asked for, and every one is painted" % asked.size()+say(missing))
	# Every kind of decor in every room is known to somebody who draws it.
	var source: String=FileAccess.get_file_as_string("res://scripts/world_details.gd")
	var unknown: Array[String]=[]
	var placed: int=0
	for room: String in RoninWorld.ROOM_IDS:
		for item: Array in RoninWorld.room(room).get("decor",[]):
			placed+=1
			var kind: String=item[0]
			if not (details.STANDS.has(kind) or details.TREES.has(kind) or kind in Landmarks.DRAWN or source.contains("\t\""+kind+"\"")): unknown.append(room+": "+kind)
	check(unknown.is_empty() and placed>250,"%d pieces stand in the %d rooms, and all of them have a picture" % [placed,RoninWorld.ROOM_IDS.size()]+say(unknown))
	# All the travellers have a face.
	var faceless: Array[String]=[]
	for room: String in RoninWorld.ROOM_IDS:
		for spec: Array in RoninWorld.room(room).get("objects",[]):
			if spec[0]=="traveller" and not things.PEOPLE.has(spec[2]): faceless.append(str(spec[2]))
	check(faceless.is_empty(),"Every traveller of the road is painted"+say(faceless))

func scripts_in(folder: String) -> PackedStringArray:
	var found: PackedStringArray=[]
	for file in DirAccess.get_files_at(folder): if file.ends_with(".gd"): found.append(folder+"/"+file)
	for inner in DirAccess.get_directories_at(folder): found.append_array(scripts_in(folder+"/"+inner))
	return found

# --- What lives on the road ---------------------------------------------------------------------------
func land() -> void:
	# In each land something grows, it stands on the ground, and it is only there to be looked at.
	for spot: Array in [["forest_edge",0],["temple_steps",1],["drowned_fields",2],["snow_trail",3],["castle_gate",4],["dawn",5]]:
		await game.load_room(spot[0],Vector2(300,600))
		await clear_enemies()
		p=game.player
		p.health.immune_left=1000
		var growth=game.room.get_node("Undergrowth")
		var data: Dictionary=game.room.data
		var wrong: Array[String]=[]
		for plant: Dictionary in growth.plants:
			var at: Vector2=plant.at
			if not data.platforms.any(func(r: Rect2) -> bool: return absf(r.position.y-at.y)<1.0 and at.x>r.position.x and at.x<r.end.x and r.size.y>=Scenery.GROUND_DEPTH): wrong.append("%d in the air" % at.x)
			for thing: Array in data.get("objects",[]):
				if absf(thing[1].x-at.x)<30.0 and absf(thing[1].y-at.y)<60.0: wrong.append("%d before %s" % [at.x,thing[0]])
			for thorns: Rect2 in data.get("spikes",[]): if thorns.grow(4.0).has_point(at): wrong.append("%d hides spikes" % at.x)
		check(growth.land==spot[1] and growth.plants.size()>=10 and wrong.is_empty(),"%s: %d small plants, all on the ground, none before a thing to use" % [spot[0],growth.plants.size()]+say(wrong))
		check(growth.find_children("*","CollisionObject2D",true,false).is_empty() and game.room.get_node("Traces").find_children("*","CollisionObject2D",true,false).is_empty(),"...and nothing of it stands in anybody's way")
	await answers()
	animals()

## The nearest soft plant ahead of x on the ground at his height.
func plant_near(growth: Node,x: float) -> Dictionary:
	var best: Dictionary={}
	for plant: Dictionary in growth.plants:
		if plant.hard or plant.cut or absf(plant.at.y-p.position.y)>4.0: continue
		if best.is_empty() or absf(plant.at.x-x)<absf(best.at.x-x): best=plant
	return best

func bits(kind: String) -> int: return game.room.fx.bits.filter(func(bit: Dictionary) -> bool: return bit.kind==kind).size()

## Plants bend, rustle and fall; snow keeps his steps; his breath shows in the cold.
func answers() -> void:
	await enter("forest_edge",Vector2(420,639))
	var growth=game.room.get_node("Undergrowth")
	var plant: Dictionary=plant_near(growth,p.position.x+90)
	await stand(plant.at.x-70)
	var still: float=absf(plant.lean)
	var most: float=0.0
	press("move_right")
	for i in 60:
		await physics_frame
		most=maxf(most,absf(plant.lean))
		if p.position.x>plant.at.x+60: break
	release_all()
	check(still<.2 and most>.25,"A plant bends when he walks through it (%.2f, then %.2f)" % [still,most])
	await frames(110)
	check(absf(plant.lean)<.3,"...and stands up again behind him")
	check(bits("leaf")>0 or growth.age>0.0 and game.room.get_node("Traces")._walked>=0.0,"...and a leaf may come loose")
	# The blade.
	await stand(plant.at.x-34)
	var ki: float=p.ki
	var before: String=JSON.stringify([progress.flags,progress.skills,progress.keepsakes,progress.worn,p.health.current])
	await tap("attack")
	await until(func() -> bool: return plant.cut,30)
	await frames(10)
	check(plant.cut and bits("leaf")>0,"A cut goes through it, and the pieces fly")
	check(is_equal_approx(p.ki,ki) and before==JSON.stringify([progress.flags,progress.skills,progress.keepsakes,progress.worn,p.health.current]),"...and it gives him nothing: no Ki, no health, no secret")
	check(game.room.get_node("Traces").prints.is_empty(),"The grass keeps no footprints")
	await game.load_room("forest_edge",Vector2(420,639))
	check(game.room.get_node("Undergrowth").plants.all(func(one: Dictionary) -> bool: return not one.cut),"When he comes back it has grown again")
	# Snow.
	await enter("snow_trail",Vector2(260,600))
	await until(func() -> bool: return p.is_on_floor(),90)
	var traces=game.room.get_node("Traces")
	press("move_right")
	await frames(70)
	release_all()
	var steps: int=traces.prints.size()
	var apart: bool=true
	for k in range(1,steps): if absf(traces.prints[k].at.x-traces.prints[k-1].at.x)<traces.STEP: apart=false
	check(steps>=4 and apart and traces.prints.all(func(one: Dictionary) -> bool: return absf(Scenery.ground_below(game.room.data,one.at+Vector2(0,-4))-one.at.y)<3.0),"Snow keeps his footsteps, one after the other, on the ground (%d)" % steps)
	check(await until(func() -> bool: return bits("breath")>0,200),"...and his breath shows in the cold")
	check(await until(func() -> bool: return traces.prints.is_empty(),int((traces.PRINT_SECONDS+1.0)*60.0)),"...until new snow has filled them")

## Every animal that was painted lives somewhere, and none is in a place without a picture.
func animals() -> void:
	var homes: Dictionary={}
	var strange: Array[String]=[]
	var drawn: String=FileAccess.get_file_as_string("res://scripts/world/ambient_life.gd")
	for room: String in RoninWorld.ROOM_IDS:
		var life:=Node2D.new()
		life.set_script(load("res://scripts/world/ambient_life.gd"))
		life.data=RoninWorld.room(room)
		life.seed_value=room.hash()
		root.add_child(life)
		life.set_process(false)
		for c: Dictionary in life.critters:
			if LifeArt.PICTURES.has(c.kind): homes[c.kind]=int(homes.get(c.kind,0))+1
			elif drawn.count("\""+str(c.kind)+"\"")<2: strange.append(str(c.kind))
		check_quiet(life,room)
		life.free()
	var homeless: Array[String]=[]
	for kind: String in LifeArt.PICTURES: if not homes.has(kind) and kind!="crane": homeless.append(kind)
	check(homeless.is_empty() and strange.is_empty(),"All %d kinds of animals live somewhere on the road" % homes.size()+say(homeless)+say(strange))

func check_quiet(life: Node,room: String) -> void:
	if not life.find_children("*","CollisionObject2D",true,false).is_empty(): check(false,room+": an animal stands in his way")

# --- The marks of a fight -------------------------------------------------------------------------------
## Everybody with a name shows how the fight goes, and nobody's wounds close again on the picture.
func wear(half: int) -> void:
	var list: Array[String]=RoninFaces.order()
	var middle: int=list.size()/2
	for id: String in (list.slice(0,middle) if half==0 else list.slice(middle)):
		if RoninFaces.thief(id): await wear_of_thief(id)
		else: await wear_of_boss(id)
	if half==0: await wear_of_clones()
	else: await wear_of_ronin()

## The fight is on, and the boss stands still before the ronin.
func face(room: String) -> Node:
	progress.flags.clear()
	await game.load_room(room,game.RUSH_START)
	p=game.player
	p.health.immune_left=100000
	await until(func() -> bool:
		if paused: game.resume()
		return game.room.boss!=null and game.room.boss.active and game.room.boss.state in ["idle","telegraph"],600)
	var b=game.room.boss
	hold(b)
	return b

func hold(b: Node) -> void:
	if b.state=="attack": b.end_attack(b.action)
	b.strike.disable()
	if b.vanished:
		b.vanished=false
		b._set_hurt(true)
	b.state="idle"
	b.clock=-1000.0
	game.room.clear_boss_dangers()

func wear_of_boss(id: String) -> void:
	var b=await face(RoninFaces.place_of(id))
	var v2=b.get_node("Visual")
	await frames(6)
	var whole: bool=v2.wear==0.0 and (v2.get("lost")==null or v2.lost.is_empty())
	var lost: Array[int]=[]
	for share: float in [.3,.6,.9]:
		b.health.current=maxi(1,int(ceilf(b.health.maximum*(1.0-share))))
		for i in 8:
			hold(b)
			await physics_frame
		lost.append(v2.lost.size() if v2.get("lost")!=null else int(v2.wear*12.0))
	check(whole and v2.wear>.8,RoninFaces.name_of(id)+" begins unhurt and shows the whole fight in the end (%.2f)" % v2.wear)
	check(lost[2]>0 and lost[2]>=lost[1] and lost[1]>=lost[0] and lost[2]>lost[0],"...piece by piece: %d, %d, %d" % [lost[0],lost[1],lost[2]])
	b.health.current=b.health.maximum
	await frames(4)
	check(v2.wear>.8,"...and no wound closes on the picture")

func wear_of_thief(id: String) -> void:
	progress.flags.clear()
	await game.load_room(THIEVES[id],Vector2(300,600))
	p=game.player
	p.health.immune_left=100000
	var foe=game.room.champion
	p.reset_at(foe.position+Vector2(-220,-2))
	foe.set_physics_process(false)
	await frames(6)
	var v2=foe.get_node("Visual")
	var whole: bool=v2.wear==0.0
	foe.health.current=maxi(1,int(foe.health.maximum*.1))
	await frames(8)
	check(whole and v2.shows_wear and v2.wear>.8,RoninFaces.name_of(id)+" begins unhurt, and in the end his coat shows the whole fight (%.2f)" % v2.wear)

## His shadows are wounded like Kagemaru himself: one still knows him only by the shadow on the ground.
func wear_of_clones() -> void:
	var b=await face("kagemaru_arena")
	b.health.current=int(b.health.maximum*.4)
	b.phase=1
	b._spawn_clones()
	await frames(8)
	var clones: Array=get_nodes_in_group("shadow_clones")
	var mine: Node=b.get_node("Visual")
	check(clones.size()==2 and clones.all(func(c) -> bool: return is_equal_approx(c.get_node("Visual").wear,mine.wear) and c.get_node("Visual").lost.size()==mine.lost.size()),"Kagemaru's shadows have lost what he has lost: his wounds do not give him away")

func wear_of_ronin() -> void:
	progress.flags.clear()
	await enter("dojo",Vector2(300,639))
	p.health.restore()
	await frames(60)
	var fresh: float=v.wear
	p.health.current=1
	await frames(60)
	var hurt: float=v.wear
	check(fresh==0.0 and hurt>.5 and hurt<=v.wear_shown,"The ronin's coat shows what he has lost (%.2f)" % hurt)
	p.health.restore()
	await frames(60)
	check(v.wear==0.0,"...and is whole again when he has healed")

# --- Faces of the road ------------------------------------------------------------------------------------
func scroll() -> Control:
	var found: Array=game.ui.overlay.find_children("*","Control",true,false).filter(func(node) -> bool: return node.get("cells") is Dictionary)
	return found[0] if not found.is_empty() else null

func faces() -> void:
	tables()
	words()
	saves()
	await records()
	await pages()

func tables() -> void:
	var order: Array[String]=RoninFaces.order()
	var wrong: Array[String]=[]
	for id: String in order:
		if not ResourceLoader.exists("res://art/faces/"+id+".png"): wrong.append(id+" has no picture")
		for text: String in [RoninFaces.tale(id),RoninFaces.ending(id),RoninFaces.rumour(id),RoninFaces.name_of(id),RoninFaces.title_of(id),RoninFaces.gift(progress,id)]:
			if text.strip_edges().is_empty(): wrong.append(id+" lacks words")
		var room: Dictionary=RoninWorld.room(RoninFaces.place_of(id))
		if RoninFaces.thief(id):
			if room.get("champion",[""])[0]!=id: wrong.append(id+" is not in "+RoninFaces.place_of(id))
		else:
			if room.get("boss_id","")!=id: wrong.append(id+" is not in "+RoninFaces.place_of(id))
			var profile=load("res://bosses/%s.tres" % id)
			if profile.display_name!=RoninFaces.name_of(id): wrong.append("%s is called %s in the fight" % [id,profile.display_name])
	var seen: Dictionary={}
	for id: String in order: seen[id]=true
	check(order.size()==26 and seen.size()==26 and order[-1]=="kage" and wrong.is_empty(),"26 faces in the order of the road, each with a picture, a tale, and the name and place of the fight"+say(wrong))

## Everything that is written on the page stays inside it.
func words() -> void:
	var page: Dictionary=constants("ui/faces_page.gd")
	var font: Font=ThemeDB.fallback_font
	var long: Array[String]=[]
	for id: String in RoninFaces.order():
		var down: float=page.WORDS+50.0-17.0
		for part: Array in [[RoninFaces.tale(id),4],[RoninFaces.ending(id),3]]:
			down+=font.get_multiline_string_size(part[0],HORIZONTAL_ALIGNMENT_LEFT,686.0,17,-1).y+10.0
		if down>546.0+8.0: long.append("%s: %d px" % [id,down])
		if font.get_string_size(RoninFaces.name_of(id),HORIZONTAL_ALIGNMENT_LEFT,-1,25).x+24.0+font.get_string_size(RoninFaces.title_of(id),HORIZONTAL_ALIGNMENT_LEFT,-1,15).x>720.0: long.append(id+": name")
		if font.get_multiline_string_size("a secret art: "+RoninFaces.gift(progress,id).trim_prefix("a secret art: "),HORIZONTAL_ALIGNMENT_LEFT,364.0,16,-1).y>46.0: long.append(id+": gift")
	check(long.is_empty(),"All tales, names and gifts fit on the page"+say(long))

## The records travel with the save; older and damaged saves still open.
func saves() -> void:
	progress.new_adventure()
	check(progress.records.is_empty(),"A new journey has met nobody")
	progress.set_flag("gonta_seen")
	progress.play_time=100.0
	progress.meet_foe("kagemaru")
	progress.fall_to("kagemaru")
	progress.meet_foe("kagemaru")
	progress.beat_foe("kagemaru",83.4,2)
	progress.set_flag("kagemaru_defeated")
	var kept: Dictionary=progress.records.kagemaru.duplicate()
	progress._atomic_write(QA_SAVE,progress.payload())
	progress.new_adventure()
	check(progress.load_game(QA_SAVE) and progress.records.kagemaru==kept and RoninFaces.fresh(progress,"kagemaru"),"The records are in the save file and come back from it")
	check(RoninFaces.record(progress,"kagemaru")==(["Beaten at meeting 2, after 1 fall","The fight took 1:23 and cost 2 seals"] as Array[String]),"...in plain words: "+"; ".join(RoninFaces.record(progress,"kagemaru")))
	var old: Dictionary=progress.payload()
	old.erase("records")
	progress._atomic_write(QA_SAVE,old)
	check(progress.load_game(QA_SAVE) and progress.records.is_empty() and RoninFaces.beaten(progress,"kagemaru") and not RoninFaces.fresh(progress,"kagemaru"),"A save from before the scroll opens: who was beaten is known, nobody kept count")
	check(RoninFaces.record(progress,"kagemaru")[0]=="Beaten, before anybody kept count","...and the page says so")
	old["records"]={"kagemaru":{"met":"often","falls":-3,"time":1e400,"seals":2.7,"path":"nobody","at":[],"shown":1},"somebody":{"met":4},"yukiko":"none"}
	check(progress.apply(old) and progress.records.keys()==["kagemaru"] and progress.records.kagemaru=={"met":0,"falls":0,"seals":2,"time":0.0,"at":0.0,"path":"","shown":false},"Damaged records are put right, and never cost anybody the save")
	progress.new_adventure()
	progress.rush=true
	progress.meet_foe("kagemaru")
	progress.fall_to("kagemaru")
	progress.beat_foe("kagemaru",10.0,0)
	progress.rush=false
	check(progress.records.is_empty(),"The boss rush leaves no record")

## The fights themselves are counted: a meeting, a fall, the second try, the victory. And a thief.
func records() -> void:
	progress.new_adventure()
	progress.activate_checkpoint("kagemaru_arena",Vector2(170,600))
	await game.load_room("kagemaru_arena",game.RUSH_START)
	p=game.player
	await until(func() -> bool: return progress.records.has("kagemaru"),300)
	check(progress.records.get("kagemaru",{}).get("met",0)==1 and RoninFaces.met(progress,"kagemaru") and not RoninFaces.beaten(progress,"kagemaru"),"When the duel begins, they have met")
	await until(func() -> bool: return game.room.boss.active,400)
	p.health.immune_left=0
	p.health.damage(p.health.maximum)
	check(progress.records.kagemaru.falls==1,"When he falls, the scroll knows")
	await until(func() -> bool: return paused and game.ui.mode=="death",200)
	game._on_command("retry")
	await frames(60)
	p=game.player
	p.reset_at(Vector2(530,600))
	await until(func() -> bool: return game.room.boss.active,400)
	check(progress.records.kagemaru.met==2,"The second try is the second meeting")
	p.health.immune_left=0
	p.health.damage(1)
	p.health.immune_left=1000
	await frames(150)
	var b=game.room.boss
	b.health.immune_left=0
	b.health.damage(b.health.current)
	var kept: Dictionary=progress.records.kagemaru
	check(kept.time>1.5 and kept.time<20.0 and kept.seals==1 and kept.path==progress.path() and not kept.shown,"The victory is written down: %.1f s, %d seal, on the path of the %s" % [kept.time,kept.seals,kept.path])
	check(RoninFaces.fresh(progress,"kagemaru") and RoninFaces.latest(progress)=="kagemaru","...and the picture waits for its colours")
	# A thief, who lets him go.
	await game.load_room("bamboo_grove",Vector2(300,600))
	p=game.player
	p.health.immune_left=1000
	var foe=game.room.champion
	p.reset_at(foe.position+Vector2(-150,-2))
	check(await until(func() -> bool: return progress.records.has("gonta"),200) and progress.records.gonta.met==1,"A thief is counted as well")
	foe.health.immune_left=0
	foe.health.damage(foe.health.current)
	await frames(20)
	check(RoninFaces.beaten(progress,"gonta") and progress.records.gonta.time>=0.0 and RoninFaces.beaten_count(progress)==2,"...and so is his fall")

func ui_key(action: String) -> void:
	for down in [true,false]:
		var event:=InputEventAction.new()
		event.action=action
		event.pressed=down
		Input.parse_input_event(event)
		await process_frame
	await process_frame

func focus_name() -> String:
	var owner_of=root.gui_get_focus_owner()
	return "" if owner_of==null else str(owner_of.name)

## The page: how each face looks, and the way through it with keys, wheel and button.
func pages() -> void:
	await enter("dojo",Vector2(300,639))
	progress.visited.assign(["forest_edge","dojo","bamboo_grove","kagemaru_arena","tetsu_arena"])
	await until(func() -> bool: return game.playing and not game.busy and not paused,200)
	game._on_command("pause")
	var button: Button=null
	for one in game.ui.overlay.find_children("*","Button",true,false): if one.text.begins_with("Faces of the road"): button=one
	check(button!=null and button.text.contains("2 / 26") and button.text.contains("new") and not button.disabled,"The pause menu leads to the scroll, and says that there is something new")
	game._on_command("faces")
	await process_frame
	var page=scroll()
	check(game.ui.mode=="faces" and page!=null and page.cells.size()==26,"It opens: 26 faces")
	var state: Callable=func(id: String) -> int: return int(page.cells[id].get_node("Figure").material.get_shader_parameter("state"))
	check(state.call("kagemaru")==2 and state.call("tetsu_oni")==1 and state.call("yukiko")==0,"Who was beaten has colours, who was seen is ink, who was not is a shape in the mist")
	check(page.chosen=="gonta" and focus_name()=="gonta","It lies open at the last new face")
	# The colours run in, then the seal comes down.
	var soaked: Callable=func(id: String) -> float: return float(page.cells[id].get_node("Figure").material.get_shader_parameter("soak"))
	check(soaked.call("gonta")<.2 and page.stamped==0.0,"...which is still a drawing in ink")
	for i in 400:
		if page.soaking.is_empty() and page.stamped>=1.0: break
		await process_frame
	check(soaked.call("gonta")==1.0 and page.stamped>=1.0 and progress.records.gonta.shown and not RoninFaces.fresh(progress,"gonta"),"The colours run into it, the seal comes down, and that happens once")
	await ui_key("ui_left")
	check(page.chosen=="kagemaru" or focus_name()==RoninFaces.order()[maxi(0,RoninFaces.order().find("gonta")-1)],"Left goes to the face before it")
	page.cells["kagemaru"].grab_focus()
	await process_frame
	page.cells["kage"].grab_focus()
	await process_frame
	check(soaked.call("kagemaru")==1.0 and progress.records.kagemaru.shown,"Who does not wait for the colours finds them there")
	await ui_key("ui_right")
	check(focus_name()=="kage","The scroll ends at the last face")
	page.cells[RoninFaces.order()[0]].grab_focus()
	await process_frame
	await ui_key("ui_left")
	check(focus_name()==RoninFaces.order()[0],"...and begins at the first")
	var wheel:=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed=true
	page._on_wheel(wheel)
	await process_frame
	check(page.chosen==RoninFaces.order()[1],"The wheel of the mouse rolls it")
	await ui_key("ui_down")
	check(root.gui_get_focus_owner()==page.leave,"Down leads to the button Back")
	await ui_key("ui_up")
	check(focus_name()==RoninFaces.order()[1],"...and up to the face he looked at")
	for i in 90: await process_frame
	check(page.goal>=0.0 and page.goal<=page.length-page.size.x+.5 and is_equal_approx(page.at,page.goal),"The scroll comes to rest where there is paper")
	var outside: Array[String]=[]
	for id: String in page.cells:
		page.cells[id].grab_focus()
		page.at=page.goal
		page._lay_out()
		var box: Rect2=Rect2(page.cells[id].position,page.cells[id].size)
		if box.position.x<-1.0 or box.end.x>page.sheet.size.x+1.0: outside.append(id)
	check(outside.is_empty(),"Every face can be looked at whole"+say(outside))
	game._on_command("back_pause_faces")
	await process_frame
	var back=root.gui_get_focus_owner()
	check(game.ui.mode=="pause" and back is Button and back.text.begins_with("Faces of the road") and not back.text.contains("new"),"Back leads to the pause menu, and nothing is new any more")
	game.resume()
	await frames(3)
	check(not paused and game.ui.mode=="none","...and the road goes on")

# --- The blows -----------------------------------------------------------------------------------------------
## Which picture a blow is drawn with, by kind and style; where it depends on the height, the next one is
## used above that height. (What fills its whole space with many small pictures has none of its own.)
const SHOWN: Dictionary={"kunai/":["kunai"],"kunai/web":["web"],"kunai/feather":["feather"],"kunai/water":["spit"],"kunai/wind":["gale"],"needle/pin":["pin"],"disc/lid":["lid"],
	"shockwave/":["stone_low",34,"stone_run"],"shockwave/stone":["stone_low",34,"stone_run"],"shockwave/fire":["fire_low",30,"fire_run",50,"fire_tall"],"shockwave/ice":["ice_run"],
	"shockwave/water":["water_low",34,"water_run"],"shockwave/wind":["whirl_low",40,"whirl"],"shockwave/shadow":["shade_run"],"shockwave/spider":["spider"],"shockwave/crescent":["crescent_low",44,"crescent"],
	"falling/rock":["rock"],"falling/stone":["rock"],"falling/bell":["bell"],"falling/naginata":["glaive"],"falling/debris":["debris"],"falling/icicle":["icicle"],"falling/web":["web_drop"],
	"falling/feather":["plume"],"falling/skull":["skull"],"falling/foxfire":["foxfall"],"falling/fireball":["fireball"],"spikes/ice":["crystal"],"spikes/water":["jet"],
	"wisp/":["wisp"],"blast/fire":["burst",100,"burst_big"],"blast/noose":["snap"],"blast/toll":[],"hand/bone":["bone_hand"],"hand/sea":["sea_hand"],"hand/tail":["fox_tail"],
	"rank/ball":["orb"],"rank/ribs":["ribs"],"rank/coil":["coil"],"rank/palm":["palm"],"rank/parade":["drum"],"wave/sea":["wave"],"bolt/moon":["moonbeam"],"bolt/thunder":["strike"],
	"lob/boulder":["boulder"],"lob/mochi":["mochi"],"lob/venom":["venom"],"foxfire/lantern":["lantern"],"foxfire/fox":["foxfire"],
	"fire/fire":[],"smoke/":[],"breath/":[],"shout/":[],"gust/steam":[],"gust/roar":[],"current/thunder":[],"surge/":["stone_run"]}
## Several of them stand side by side in one blow, and the mark on the ground says how wide it is.
const SIDE_BY_SIDE: Array[String]=["spikes","fire","bolt","rank/parade"]

func picture_of(key: String,high: float) -> String:
	var row: Array=SHOWN[key]
	if row.is_empty(): return ""
	var id: String=row[0]
	for k in range(1,row.size(),2): if high>float(row[k]): id=row[k+1]
	return id

func blows() -> void:
	# Everything the scripts of the bosses, of the thieves and of the castle guard send.
	var finder:=RegEx.create_from_string("\\{\"kind\":\"(\\w+)\"(?:,\"style\":\"(\\w*)\")?,[^}]*?\"size\":Vector2\\((\\w+),(\\w+)\\)")
	var falls_down: Dictionary=constants("scripts/bosses/boss_attack.gd").FALLS
	var unknown: Array[String]=[]
	var small: Array[String]=[]
	var used: Dictionary={}
	var sent: int=0
	for script: String in scripts_in("res://scripts/bosses")+PackedStringArray(["res://scripts/champion.gd","res://scripts/samurai_enemy.gd"]):
		for found in finder.search_all(FileAccess.get_file_as_string(script)):
			sent+=1
			var key: String=found.get_string(1)+"/"+found.get_string(2)
			if not SHOWN.has(key):
				unknown.append("%s in %s" % [key,script.get_file()])
				continue
			var size:=Vector2(float(found.get_string(3)),float(found.get_string(4)))
			var id: String=picture_of(key,size.y)
			if id.is_empty() or size.x<=0.0 or size.y<=0.0: continue
			used[id]=true
			# The dots of the picture must fill what hurts: a blow may look larger than it is, not smaller.
			# (What has come down stands in the floor; the mark on the ground says how wide it is.)
			var box: Rect2i=largest(id)
			var falls: bool=found.get_string(1)=="falling"
			var high: float=box.size.y
			if falls: high=minf(high,float(falls_down.get(found.get_string(2),["",[],0.0,20.0])[3])-box.position.y)
			if size.y>high*1.12+2.0 and not key.begins_with("bolt"): small.append("%s is %d high, its blow %d" % [id,high,size.y])
			if not SIDE_BY_SIDE.has(found.get_string(1)) and not SIDE_BY_SIDE.has(key) and size.x*(.5 if falls else .9)>box.size.x: small.append("%s is %d wide, its blow %d" % [id,box.size.x,size.x])
	check(sent>75 and unknown.is_empty(),"%d blows are sent on the road, and every one of them has a picture" % sent+say(unknown))
	check(small.is_empty() and used.size()>38,"None of the %d pictures is smaller than what it does" % used.size()+say(small))
	var golden: Array[String]=[]
	for id: String in ["kunai","feather","arrow","ice_arrow","spit","pin"]: if BlowArt.CELLS[id]!=BlowArt.WAYS*2: golden.append(id)
	check(golden.is_empty(),"What can be parried flies back in gold"+say(golden))
	await struck()

## The largest space the dots of any cell fill, seen from the point it is drawn at.
func largest(id: String) -> Rect2i:
	var image: Image=image_of(BlowArt.PICTURES[id])
	var size: Vector2=BlowArt.size_of(id)
	var best:=Rect2i()
	for k in BlowArt.CELLS[id]:
		var box: Rect2i=image.get_region(Rect2i(k*int(size.x),0,int(size.x),int(size.y))).get_used_rect()
		best=box if best.size==Vector2i.ZERO else best.merge(box)
	best.position-=Vector2i(int(size.x/2.0),int(size.y) if id in BlowArt.GROUND else int(size.y/2.0))
	return best

## The new pictures changed nothing about the blows: each warns first, and hurts where and as long as it did.
func struck() -> void:
	await enter("dojo",Vector2(300,639))
	var harmless: bool=true
	var exact: bool=true
	var gone: bool=true
	var kinds: int=0
	for key: String in SHOWN:
		var kind: String=key.get_slice("/",0)
		if kind in ["surge","smoke","breath","gust","foxfire","lob","shout","disc"]: continue
		kinds+=1
		var size:=Vector2(44,40)
		game.room.spawn_boss_hazard({"kind":kind,"style":key.get_slice("/",1),"at":Vector2(900,640),"warning":.3,"duration":.25,"size":size,"velocity":Vector2(60,0) if kind in ["kunai","shockwave","needle","rank","wave","wisp"] else Vector2.ZERO})
		await physics_frame
		var blow=get_nodes_in_group("boss_dangers").back()
		for i in 14:
			if blow.is_dangerous(): harmless=false
			await physics_frame
		for i in 6: await physics_frame
		if not blow.is_dangerous() or blow.dimensions!=size or absf(blow.shape.size.x-size.x)>.5: exact=false
		for i in 20: await physics_frame
		if is_instance_valid(blow) and not blow.cancelled: gone=false
	check(kinds>40 and harmless,"%d kinds of blows: each of them warns before it hurts" % kinds)
	check(exact and gone,"...hurts exactly as far as it always did, and is gone in time")

# --- The story --------------------------------------------------------------------------------------
## The picture of the story on the page that is open, or null.
func story_picture() -> Node:
	for node in game.ui.overlay.find_children("*","Node2D",true,false): if node.has_method("turn_to"): return node
	return null

## What lies on top of something else on a page with a picture, or outside the screen (empty: nothing).
func untidy(picture: Node) -> String:
	var mount: float=constants("ui/story_picture.gd").MOUNT
	var things: Array=[["the picture",Rect2(picture.corner,picture.size()).grow(mount)]]
	for node in game.ui.overlay.find_children("*","Control",true,false):
		if node is Label and not node.text.is_empty() and not node.get_parent() is Button:
			things.append([node.text.left(24),Rect2(node.global_position,Vector2(node.size.x,node.get_line_count()*node.get_line_height())).grow(-1)])
		elif node is Button: things.append([node.text,node.get_global_rect()])
	for k in things.size():
		if not Rect2(0,0,1280,720).encloses(things[k][1]): return "%s leaves the screen" % things[k][0]
		for q in k: if things[k][1].intersects(things[q][1]): return "%s lies on %s" % [things[k][0],things[q][0]]
	return ""

func story() -> void:
	var stage: Dictionary=constants("ui/title_stage.gd")
	var art: Dictionary=constants("ui/story_picture.gd")
	check(strip("petals",stage.PETALS,stage.PETAL_STEPS).is_empty() and stage.PETALS.get_height()==stage.PETAL,"The petals of the title fall in six steps")
	var lights: Image=image_of(stage.LIGHTS)
	var dark: Array[String]=[]
	for y in lights.get_height():
		if lights.get_region(Rect2i(0,y,lights.get_width(),1)).is_invisible(): continue
		if not stage.STOREYS.any(func(rows: Vector2) -> bool: return y>=rows.x and y<rows.y): dark.append(str(y))
	check(dark.is_empty() and stage.LIGHTS.get_size()==stage.PAGODA.get_size(),"Every lit window of the pagoda belongs to one of its five storeys"+say(dark))
	var ids: Array=load("res://scripts/main.gd").ENDING_PANELS.map(func(panel: Array) -> String: return panel[0])
	check(ids.size()==4 and ids.all(func(id: String) -> bool: return art.ART.has(id) and art.ART[id].get_size()==Vector2(380,200)),"The ending has four painted pictures of one size")
	game.ui.title()
	await frames(20)
	check(game.ui.mode=="title" and game.ui.overlay.find_children("*","AnimatedSprite2D",true,false).size()==1,"The ronin waits on the terrace of the title")
	game.ui.intro()
	await frames(20)
	var picture: Node=story_picture()
	check(picture!=null and picture.id=="night_before" and untidy(picture).is_empty(),"The night before the journey hangs above its words "+(untidy(picture) if picture!=null else "no picture"))
	await game.begin_session("forest_edge",Vector2(400,600))
	await frames(5)
	game.ending_cutscene()
	var seen: Array[String]=[]
	for k in 4:
		await frames(12)
		picture=story_picture()
		if picture==null: break
		if untidy(picture).is_empty(): seen.append(picture.id)
		# The first press finishes the line, the second turns to the next picture.
		if k==3: break
		game.ui.advance_cutscene()
		if game.ui.cutscene_stage.index!=k: seen.append("turned too early")
		game.ui.advance_cutscene()
	check(seen==Array(ids,TYPE_STRING,"",null),"The ending shows its four pictures one after the other, each above its words %s" % [seen])
	# The face of the demon is there at first and nearly gone after eight seconds: only the picture changes.
	picture.turn_to("ember")
	check(picture.age==0.0 and picture.demon_until>picture.demon_from and picture.demon_until<9.0,"The demon leaves while one looks")
	picture.turn_to("no such picture")
	check(picture.id=="dawn","An unknown picture is the dawn, not an error")
	game._on_command("cutscene_done")
	await frames(3)
	check(not paused and game.ui.mode=="none","After the ending the road opens again")
	await game.load_room("kurogane_arena",Vector2(420,600))
	check(game.ui.room_label.text==str(game.room.data.name) and game.room.data.name!="Forest Edge","The corner names the lord's courtyard before he speaks (%s)" % game.ui.room_label.text)
	if paused: game.resume()
	var progress=game.get_node("/root/Progress")
	for id in RoninWorld.SCROLLS: if not progress.keepsakes.has(id): progress.keepsakes.append(id)
	game.ui.completion()
	await frames(20)
	picture=story_picture()
	check(picture!=null and picture.id=="home" and untidy(picture).is_empty(),"The letter lies under the tree on the last page, above its words "+(untidy(picture) if picture!=null else "no picture"))
