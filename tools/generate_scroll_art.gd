extends SceneTree
## Makes the pictures of the painted scroll "Faces of the road" (ui/faces_page.gd) in res://art/faces/:
##   <opponent>.png                everybody the ronin crosses blades with, photographed from the game's
##                                 own drawing: the tool walks into each arena, poses its master and
##                                 takes the picture through a second camera that sees nothing else
##   paper, edge, edge_low, roller, circle   the scroll itself (one dot here is two pixels on the screen)
##   ink_<land>                    the five lands as pale drawings in ink, made from art/land/
## The portraits need graphics. Run it, then import:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tools/generate_scroll_art.gd [-- --only=kappa,paper]
const Painter:=preload("res://tools/land_painter.gd")
const FOLDER: String="res://art/faces/"
## Only the portrait camera sees this layer.
const LAYER: int=1<<9
const LENS:=Vector2i(640,440)
## Where the feet stand in the picture, from its lower edge.
const FEET: int=110
## The scroll has room for figures this high (dots).
const ROOM: int=125
## opponent: [arena, its move, "idle" (at rest), "warn" (the wind-up) or "blow", frames after that,
##   rows kept (from the top; negative: from below; 0: all of them), empty rows under its feet]
const POSES: Dictionary={
	"kagemaru":["kagemaru_arena","ambush","blow",5,0,0],"tetsu_oni":["tetsu_arena","","idle",70,0,0],
	"chochin":["chochin_arena","lantern_burst","warn",.8,0,8],"yukiko":["yukiko_arena","","idle",70,0,0],
	"kurogane":["kurogane_arena","combo","blow",5,0,0],"jorogumo":["spider_nest","","idle",70,-ROOM,0],
	"karasu_tengu":["tengu_perch","","idle",70,0,10],"kappa":["kappa_pool","","idle",70,0,0],
	"kamaitachi":["weasel_den","wind_blades","warn",.8,0,16],"wanyudo":["wheel_yard","flame_ring","warn",.8,0,0],
	"bunbuku":["kettle_hollow","","idle",70,0,0],"okon":["fox_shrine","foxfire","warn",.8,0,0],
	"raitaro":["thunder_terrace","drums","blow",5,0,12],"omukade":["centipede_pit","","idle",70,0,0],
	"umibozu":["black_shallows","wave","blow",5,ROOM,0],"oroku":["quiet_inn","lash","warn",.8,0,0],
	"iwao":["ape_quarry","roar","blow",5,0,0],"mochizuki":["moon_field","mallet","blow",5,0,0],
	"gashadokuro":["unburied_field","skulls","blow",5,ROOM,0],"nurarihyon":["last_lantern","","idle",70,0,0],
	"kage":["mirror_hall","falling","warn",.8,0,0]}
## The five thieves of the road stand still for theirs.
const THIEVES: Array[String]=["gonta","gankei","groom","shirogane","jubei"]
## Loose dots smaller than this are not part of anybody (sparks, flakes, the line of a warning).
const SPECK: int=40
## land: [picture of art/land/, its first row, how dark it becomes]
const LANDS: Dictionary={"forest":["bamboo_grove",150,1.0],"temple":["temple_halls",25,1.0],"swamp":["swamp_village",45,1.0],"snow":["snow_peaks",70,1.0],"castle":["castle_keep",120,1.0]}
const INK_WIDTH: int=640
var c: LandPainter
var game
var lens: SubViewport
var only: PackedStringArray=[]

func _initialize() -> void: run.call_deferred()

func wanted(id: String) -> bool: return only.is_empty() or only.has(id)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): only=arg.trim_prefix("--only=").split(",",false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var things: Dictionary={"paper":[256,ROOM,_paper],"edge":[32,10,_edge],"edge_low":[32,13,_edge_low],"roller":[15,ROOM+23+22,_roller],"circle":[124,124,_circle]}
	for id: String in things:
		if not wanted(id): continue
		c=Painter.new(things[id][0],things[id][1],id.hash()&0xffffff)
		things[id][2].call()
		_save(c.img,id)
	for land: String in LANDS:
		if wanted("ink_"+land): _ink(land)
	if POSES.keys().any(wanted) or THIEVES.any(wanted): await _portraits()
	quit()

func _save(picture: Image,id: String) -> void:
	picture.save_png(FOLDER+id+".png")
	print("FACE ",id," ",picture.get_width(),"x",picture.get_height())

# --- The scroll ---------------------------------------------------------------------------------------------
## Old paper: clouds of age, fibres, and flakes of gold leaf blown over it while it was wet.
func _paper() -> void:
	var ramp: Array=[Color("c9b78e"),Color("d6c69f"),Color("dfd1ad"),Color("e6dab9"),Color("ece2c6")]
	for y in c.h:
		var edge: float=absf(y/float(c.h-1)*2.0-1.0)
		for x in c.w:
			c.put(x,y,c.tone(ramp,.62+(c.clouds_of(x,y,64,40,3)-.5)*.75-pow(edge,5.0)*.42,x,y,.5))
	for k in 110:
		var x: float=c.rng.randf()*c.w
		var y: float=c.rng.randf()*c.h
		var way: float=c.rng.randf()*TAU
		var fibre: Color=Color("ece2c8") if k%3 else Color("cbb98f")
		for step in c.rng.randi_range(4,13):
			c.put(int(x)%c.w,int(y),fibre)
			way+=c.rng.randf_range(-.35,.35)
			x=fposmod(x+cos(way),c.w)
			y+=sin(way)*.7
			if y<0 or y>=c.h: break
	for k in 74:
		# The gold lies in drifts along the top and the bottom.
		var x: int=c.rng.randi_range(0,c.w-1)
		var depth: float=absf(c.rng.randfn(0.0,13.0))+sin(x*TAU/128.0)*5.0
		var y: int=int(depth) if k%2 else int(c.h-1-depth)
		var gold: Color=[Color("d9b25a"),Color("e8cd84"),Color("c0934a")][k%3]
		for dot in c.rng.randi_range(1,3): c.put((x+dot%2)%c.w,clampi(y+dot/2,0,c.h-1),gold)

## Brocade above and below the paper: gold dots in a lattice of blue silk.
func _edge() -> void:
	for y in c.h:
		for x in c.w:
			var colour: Color=Color("262b4c")
			if posmod(x+y,8)==0 or posmod(x-y,8)==0: colour=Color("46508a")
			if posmod(x,8) in [3,4] and posmod(y,8) in [3,4] and y<9: colour=Color("d8b15c")
			if y==0 or y==c.h-1: colour=Color("b98b41") if (x+y)%5 else Color("e3c67c")
			elif y==1 or y==c.h-2: colour=Color("171a30")
			c.put(x,y,colour)

## The lower one is wider and plain in the middle: the names stand on it.
func _edge_low() -> void:
	for y in c.h:
		for x in c.w:
			var colour: Color=Color("262b4c") if y in [2,c.h-3] else Color("1d2140")
			if y in [2,c.h-3] and posmod(x,8)==3: colour=Color("d8b15c")
			if y==0 or y==c.h-1: colour=Color("b98b41") if (x+y)%5 else Color("e3c67c")
			elif y==1 or y==c.h-2: colour=Color("171a30")
			c.put(x,y,colour)

## The wooden rod at each end, with the paper that is still rolled around it.
func _roller() -> void:
	for y in c.h:
		var knob: bool=y<11 or y>=c.h-11
		var silk: bool=not knob and (y<21 or y>=c.h-24)
		for x in c.w:
			var across: float=(x+.5)/c.w*2.0-1.0
			var light: float=clampf(.82-absf(across+.3)*.85,0.0,1.0)
			if knob:
				if absf(across)>.62: continue
				var ring: bool=y in [8,9] or y in [c.h-10,c.h-9]
				c.put(x,y,c.tone([Color("7a5620"),Color("b98b41"),Color("e3c67c")] if ring else [Color("120d10"),Color("2a1a1d"),Color("5a3030"),Color("94584c")],light,x,y,.3))
			elif silk: c.put(x,y,c.tone([Color("12142a"),Color("262b4c"),Color("46508a")],light if (x+y)%8 else light+.3,x,y,.4))
			else: c.put(x,y,c.tone([Color("7d6a48"),Color("a8946a"),Color("cdbb93"),Color("e6dab9"),Color("f3ead2")],light-(.16 if x%4==0 else 0.0),x,y,.35))

## One breath, one stroke: the circle behind the figure that is being looked at. White; the page colours it.
func _circle() -> void:
	var middle:=Vector2(c.w,c.h)*.5
	for y in c.h:
		for x in c.w:
			var from: Vector2=Vector2(x+.5,y+.5)-middle
			var along: float=fposmod(from.angle()-2.0,TAU)/TAU/.94
			if along>1.0: continue
			var off: float=from.length()-51.0-sin(from.angle()*3.0)*1.2
			var thick: float=lerpf(7.5,2.6,along)*(1.0 if along>.02 else .6)
			if absf(off)>thick+c.noise(along*220.0,0.0,220,1,5)*1.6-.8: continue
			# Towards the end the brush runs dry: the hairs leave stripes.
			var dry: float=c.noise(along*64.0,(off+12.0)*1.3,64,32,9)
			if dry<lerpf(-.1,.62,along*along): continue
			c.put(x,y,Color.WHITE)

## A landscape as a drawing in ink: only its darkness is left, and it fades out at both ends.
func _ink(land: String) -> void:
	var plan: Array=LANDS[land]
	var picture: Image=load("res://art/land/%s.png" % plan[0]).get_image()
	picture.decompress()
	picture.convert(Image.FORMAT_RGBA8)
	c=Painter.new(INK_WIDTH,ROOM,7)
	var start: int=(picture.get_width()-INK_WIDTH)/2
	var low: float=1.0
	var high: float=0.0
	for y in range(0,ROOM,3):
		for x in range(0,INK_WIDTH,3):
			var dot: Color=picture.get_pixel(start+x,clampi(int(plan[1])+y,0,picture.get_height()-1))
			if dot.a<.5: continue
			low=minf(low,dot.get_luminance())
			high=maxf(high,dot.get_luminance())
	for y in ROOM:
		for x in INK_WIDTH:
			var dot: Color=picture.get_pixel(start+x,clampi(int(plan[1])+y,0,picture.get_height()-1))
			if dot.a<.5: continue
			var dark: float=(1.0-(dot.get_luminance()-low)/maxf(.01,high-low))*float(plan[2])
			dark*=smoothstep(0.0,90.0,minf(x,INK_WIDTH-1-x))*smoothstep(ROOM,ROOM-34.0,y)
			var level: float=floorf(dark*5.0+c.dither(x,y)*.9)/5.0
			if level>0.0: c.put(x,y,Color(1,1,1,minf(1.0,level)))
	_save(c.img,"ink_"+land)

# --- The portraits ------------------------------------------------------------------------------------------
func frames(count: int) -> void:
	for i in count: await physics_frame

func _portraits() -> void:
	seed(7)
	var progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path="user://qa-faces.json"
	progress.new_adventure()
	progress.settings.path="traveller"
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	lens=SubViewport.new()
	lens.size=LENS
	lens.transparent_bg=true
	lens.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	lens.canvas_cull_mask=LAYER
	lens.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	lens.world_2d=root.world_2d
	root.add_child(lens)
	await game.begin_session("forest_edge",Vector2(200,600))
	for id: String in POSES:
		if wanted(id): await _master(id,POSES[id])
	if THIEVES.any(wanted):
		await game.load_room("forest_edge",Vector2(2100,600))
		for enemy in get_nodes_in_group("enemies"): enemy.free()
		for who in THIEVES:
			if not wanted(who): continue
			_out_of_harm(Vector2(2080,639))
			var thief=game.room.spawn_champion(who,Vector2(2300,630))
			await frames(40)
			await _take(thief,who,0,0)
			thief.free()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await create_timer(.2).timeout

## The ronin waits to the left, where nothing can touch him: everybody looks that way.
func _out_of_harm(at: Vector2) -> void:
	var ronin=game.player
	ronin.reset_player_state(at)
	ronin.health.immune_left=100000
	ronin.get_node("Hurtbox").collision_layer=0
	if paused: game.resume()

## The master of an arena, in the pose of the table.
func _master(id: String,pose: Array) -> void:
	await game.load_room(pose[0],Vector2(620,600))
	_out_of_harm(Vector2(620,600))
	var boss=game.room.boss
	boss.adaptive=false
	while not boss.state in ["idle","telegraph"]:
		if paused: game.resume()
		await physics_frame
	boss.idle_seconds=99.0
	boss.state="idle"
	boss.position=Vector2(1120,boss.floor_y-boss.profile.hover)
	_out_of_harm(Vector2(820,boss.floor_y-1))
	await frames(70)
	if pose[2]!="idle":
		boss.string_left=0
		boss.action=pose[1]
		boss.state="telegraph"
		boss.clock=0.0
		boss._face_player()
		boss.begin_telegraph(pose[1])
		var share: float=pose[3] if pose[2]=="warn" else 2.0
		while boss.state=="telegraph" and boss.clock<share*boss.telegraph_time(pose[1])*boss.tempo*boss.pace: await physics_frame
		if pose[2]=="blow": await frames(int(pose[3]))
	await _take(boss,id,pose[4],pose[5])

func _into_view(node: Node) -> void:
	if node is CanvasItem: node.visibility_layer|=LAYER
	for child in node.get_children(): _into_view(child)

func _take(who: Node2D,id: String,rows: int,lift: int) -> void:
	_into_view(who.get_node("Visual"))
	var above: Node=who
	while above!=null:
		if above is CanvasItem: above.visibility_layer|=LAYER
		above=above.get_parent()
	lens.canvas_transform=Transform2D(0.0,Vector2(LENS.x*.5,LENS.y-FEET)-who.global_position.round())
	await RenderingServer.frame_post_draw
	_save(_trim(lens.get_texture().get_image(),rows,lift),id)

## Only the figure: no glow, no shadow, no loose specks, and no empty border.
func _trim(seen: Image,rows: int,lift: int) -> Image:
	seen.convert(Image.FORMAT_RGBA8)
	var box: Rect2i=seen.get_used_rect()
	var picture: Image=seen.get_region(box)
	var wide: int=picture.get_width()
	var high: int=picture.get_height()
	for y in high:
		for x in wide:
			var dot: Color=picture.get_pixel(x,y)
			# (Seen against nothing, a colour has been darkened by what it lets through.)
			picture.set_pixel(x,y,Color(dot.r/dot.a,dot.g/dot.a,dot.b/dot.a,1.0) if dot.a>.75 else Color(0,0,0,0))
	var visited:=BitMap.new()
	visited.create(Vector2i(wide,high))
	for y in high:
		for x in wide:
			if visited.get_bit(x,y) or picture.get_pixel(x,y).a<.5: continue
			var part: Array[Vector2i]=[Vector2i(x,y)]
			visited.set_bit(x,y,true)
			var next: int=0
			while next<part.size():
				var here: Vector2i=part[next]
				next+=1
				for dy in [-1,0,1]:
					for dx in [-1,0,1]:
						var there: Vector2i=here+Vector2i(dx,dy)
						if there.x<0 or there.y<0 or there.x>=wide or there.y>=high or visited.get_bitv(there) or picture.get_pixelv(there).a<.5: continue
						visited.set_bitv(there,true)
						part.append(there)
			if part.size()<SPECK:
				for dot in part: picture.set_pixelv(dot,Color(0,0,0,0))
	box=picture.get_used_rect()
	if rows>0: box.size.y=mini(rows,box.size.y)
	elif rows<0 and box.size.y>-rows:
		box.position.y=box.end.y+rows
		box.size.y=-rows
	picture=picture.get_region(box)
	box=picture.get_used_rect()
	var result:=Image.create(box.size.x,box.size.y+lift,false,Image.FORMAT_RGBA8)
	result.blit_rect(picture,box,Vector2i.ZERO)
	return result
