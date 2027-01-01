extends SceneTree
## Stills of version 2.8 (every stone and every leaf), saved to docs/details/: the title, the five lands,
## what a fight leaves on a guardian, some of the painted blows, the scroll "Faces of the road", the small
## life beside the road, and the pictures of the story. Not a test. Run with graphics:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/detail_gallery.gd [-- --only=lands,blows]
## QA save path and default settings; the player's own files are untouched.
const QA_SAVE="user://qa-detail-gallery.json"
const FOLDER="res://docs/details/"
const SCREEN:=Vector2i(1280,720)
## [room, where the ronin stands (x)]
const LANDS: Array=[["forest_edge",900],["temple_steps",800],["drowned_fields",1700],["snow_trail",1200],["castle_gate",1500],["moon_field",900]]
## Each of them unhurt, half beaten, and nearly beaten.
const MARKED: Array[String]=["kagemaru_arena","tetsu_arena","tengu_perch","kurogane_arena"]
const SHARES: Array[float]=[1.0,.45,.1]
## What is cut out around a guardian, and how many times larger it is shown.
const FIGURE:=Vector2i(200,160)
const LARGER: int=2
## [arena, move, frames after the blow has begun]
const BLOWS: Array=[["kettle_hollow","steam",20],["fox_shrine","tails",50],["thunder_terrace","drums",44],["black_shallows","wave",40],["ape_quarry","boulder",16],
	["moon_field","moonbeam",64],["unburied_field","hands",62],["yukiko_arena","ice_spikes",12],["last_lantern","parade",80]]
const SMALL:=Vector2i(480,270)
## [animal, rooms in which it may live]
const LIFE: Array=[["deer","forest_edge"],["tanuki","bamboo_grove","bamboo_cave","forest_edge"],["monkey","temple_steps"],["heron","lantern_village"],["fox","snow_trail"],["cat","temple_steps","bell_court"]]
var game
var progress
var only: PackedStringArray=[]

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func picture() -> Image:
	await RenderingServer.frame_post_draw
	var image: Image=root.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image

func save(image: Image,name: String) -> void:
	image.save_png(FOLDER+name+".png")
	print("SHOT ",name)

## The part of the screen in which `at` (a place in the room) stands in the middle, near the lower edge.
func cut(at: Vector2,size: Vector2i,below: int=40) -> Image:
	var middle: Vector2=game.room.get_global_transform_with_canvas()*at
	var corner:=Vector2i(int(middle.x)-size.x/2,int(middle.y)-size.y+below).clamp(Vector2i.ZERO,SCREEN-size)
	return (await picture()).get_region(Rect2i(corner,size))

func enter(room: String,at: Vector2) -> void:
	await game.load_room(room,at)
	game.ui.visible=false
	game.player.health.immune_left=100000
	game.player.get_node("Hurtbox").collision_layer=0

func wanted(part: String) -> bool: return only.is_empty() or only.has(part)

# --- The lands --------------------------------------------------------------------------------------
func lands() -> void:
	var sheet:=Image.create(SCREEN.x,SCREEN.y/2*3,false,Image.FORMAT_RGBA8)
	for k in LANDS.size():
		await enter(LANDS[k][0],Vector2(LANDS[k][1],300))
		for foe in get_nodes_in_group("enemies"): foe.free()
		await frames(200)
		var image: Image=await picture()
		image.resize(SCREEN.x/2,SCREEN.y/2,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(image,Rect2i(Vector2i.ZERO,SCREEN/2),Vector2i(k%2,k/2)*(SCREEN/2))
	save(sheet,"1-five-lands")

# --- Guardians ----------------------------------------------------------------------------------------
func meet(room: String) -> Node:
	await enter(room,Vector2(560,600))
	var b=game.room.boss
	b.adaptive=false
	for i in 900:
		if paused: game.resume()
		if b.state in ["idle","telegraph"]: break
		await physics_frame
	game.ui.visible=false
	still(b)
	await frames(60)
	return b

func still(b: Node) -> void:
	b.idle_seconds=99.0
	b.state="idle"
	b.clock=0.0
	game.room.clear_boss_dangers()

func marks() -> void:
	var cell: Vector2i=FIGURE*LARGER
	var sheet:=Image.create(cell.x*MARKED.size(),cell.y*SHARES.size(),false,Image.FORMAT_RGBA8)
	for k in MARKED.size():
		var b=await meet(MARKED[k])
		for row in SHARES.size():
			b.health.current=maxi(1,int(b.health.maximum*SHARES[row]))
			still(b)
			await frames(50)
			var image: Image=await cut(b.position,FIGURE,18)
			image.resize(cell.x,cell.y,Image.INTERPOLATE_NEAREST)
			sheet.blit_rect(image,Rect2i(Vector2i.ZERO,cell),Vector2i(k,row)*cell)
	save(sheet,"2-marks-of-a-fight")

func blows() -> void:
	var sheet:=Image.create(SMALL.x*3,SMALL.y*3,false,Image.FORMAT_RGBA8)
	for k in BLOWS.size():
		var b=await meet(BLOWS[k][0])
		if not b.attacks().has(BLOWS[k][1]): push_error("No such move: "+str(BLOWS[k])+" "+str(b.attacks()))
		b.position=Vector2(1120,b.floor_y-b.profile.hover)
		game.player.reset_player_state(Vector2(880,b.floor_y-1))
		game.player.health.immune_left=100000
		game.player.get_node("Hurtbox").collision_layer=0
		await frames(30)
		b.string_left=0
		b.action=BLOWS[k][1]
		b.state="telegraph"
		b.clock=0.0
		b._face_player()
		b.begin_telegraph(BLOWS[k][1])
		while b.state=="telegraph": await physics_frame
		await frames(BLOWS[k][2])
		sheet.blit_rect(await cut(Vector2(990,b.floor_y),SMALL),Rect2i(Vector2i.ZERO,SMALL),Vector2i(k%3,k/3)*SMALL)
	save(sheet,"3-blows")

# --- The scroll -----------------------------------------------------------------------------------------
func scroll() -> void:
	await enter("bamboo_grove",Vector2(600,600))
	game.ui.visible=true
	# A journey that has come as far as the third land.
	for id: String in RoninFaces.order():
		if RoninFaces.LANDS[0].has(id) or RoninFaces.LANDS[1].has(id):
			progress.meet_foe(id)
			progress.play_time+=90.0
			if id.length()%3==0:
				progress.fall_to(id)
				progress.meet_foe(id)
			if id=="omukade": continue
			progress.flags.append(("bounty_" if RoninFaces.thief(id) else "")+id+("" if RoninFaces.thief(id) else "_defeated"))
			progress.beat_foe(id,48.0+id.length()*7.0,id.length()%4)
			progress.show_face(id)
	for room in ["temple_steps","drowned_fields"]: progress.visit(room)
	await frames(30)
	game._on_command("pause")
	game._on_command("faces")
	await frames(40)
	game.ui.overlay.find_child("karasu_tengu",true,false).grab_focus()
	await frames(90)
	save(await picture(),"4-faces-of-the-road")
	game.resume()

# --- Small life -------------------------------------------------------------------------------------------
func life() -> void:
	var sheet:=Image.create(SMALL.x*3,SMALL.y*2,false,Image.FORMAT_RGBA8)
	for k in LIFE.size():
		var found: Array=[]
		for room: String in LIFE[k].slice(1):
			if not found.is_empty(): break
			await enter(room,Vector2(170,600))
			for foe in get_nodes_in_group("enemies"): foe.free()
			found=get_first_node_in_group("ambient_life").critters.filter(func(c: Dictionary) -> bool: return c.kind==LIFE[k][0])
		if found.is_empty():
			push_error("No %s found" % LIFE[k][0])
			continue
		var at: Vector2=found[0].at
		var side: float=1.0 if at.x<game.room.room_size.x-600.0 else -1.0
		game.player.reset_at(at+Vector2(side*470.0,-4))
		game.player.set_physics_process(false)
		await frames(40)
		sheet.blit_rect(await cut(found[0].at,SMALL,60),Rect2i(Vector2i.ZERO,SMALL),Vector2i(k%3,k/3)*SMALL)
		game.player.set_physics_process(true)
	save(sheet,"5-small-life")

# --- The story ----------------------------------------------------------------------------------------------
## The opening, the four pictures of the ending and the last page, as they hang in the game.
func story() -> void:
	var sheet:=Image.create(SCREEN.x,SCREEN.y/2*3,false,Image.FORMAT_RGBA8)
	game.ui.visible=true
	var pages: Array[Image]=[]
	game.ui.intro()
	await frames(120)
	pages.append(await picture())
	game.ending_cutscene()
	for k in 4:
		await frames(70 if k==0 else 200)
		pages.append(await picture())
		game.ui.advance_cutscene()
		if k<3 and game.ui.cutscene_stage.index==k: game.ui.advance_cutscene()
	game._on_command("cutscene_done")
	game.ui.completion()
	await frames(120)
	pages.append(await picture())
	for k in pages.size():
		pages[k].resize(SCREEN.x/2,SCREEN.y/2,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(pages[k],Rect2i(Vector2i.ZERO,SCREEN/2),Vector2i(k%2,k/2)*(SCREEN/2))
	save(sheet,"6-the-story")

func run() -> void:
	for arg in OS.get_cmdline_user_args(): if arg.begins_with("--only="): only=arg.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(FOLDER)
	seed(7)
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(150)
	if wanted("title"): save(await picture(),"0-title")
	await game.begin_session("forest_edge",Vector2(200,600))
	if wanted("lands"): await lands()
	if wanted("marks"): await marks()
	if wanted("blows"): await blows()
	if wanted("scroll"): await scroll()
	if wanted("life"): await life()
	if wanted("story"): await story()
	DirAccess.remove_absolute(QA_SAVE)
	game.queue_free()
	root.get_node("Sound").release_audio()
	await create_timer(.2).timeout
	quit()
