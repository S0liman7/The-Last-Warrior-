extends SceneTree
## Stills of the night parade (version 2.7): a night gate on the road, the ten yokai in the middle of a
## move (and all of them together on one sheet), some of the secret arts and their page, saved to
## docs/night/. Not a test. Run with graphics:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/night_gallery.gd [-- --arts]
## With --arts only the sheet with the ten arts is made.
## QA save path and default settings; the player's own files are untouched.
const QA_SAVE="user://qa-night-gallery.json"
## [yokai, its move, frames after the blow has begun, where the ronin stands (px from it), its phase]
const POSES: Array=[
	["bunbuku","steam",20,-190,0],["okon","tails",50,-230,0],["raitaro","drums",44,-220,0],["omukade","venom",16,-260,0],
	["umibozu","slam",9,-230,0],["oroku","bite",7,-240,0],["iwao","fists",8,-90,0],["mochizuki","moonbeam",64,-240,0],
	["gashadokuro","hands",62,-250,0],["nurarihyon","parade",96,-250,1]]
## [picture, art, frames after the key]
const ARTS: Array=[["11-fox-fire","fox_fire",40],["12-great-wave","great_wave",28],["13-night-parade","night_parade",62]]
const SMALL:=Vector2i(480,270)
const SMALL_X: float=760.0
## All ten arts on one sheet: [art, frames after the key, how far away the first foe stands (px)]
const ALL_ARTS: Array=[["iron_kettle",16,70],["fox_fire",46,190],["thunder_cut",25,190],["chain_hook",13,230],["great_wave",24,190],
	["returning_blade",20,170],["kiai",16,110],["full_moon",12,62],["bone_hand",48,170],["night_parade",50,230]]
var game
var progress
var sheet: Image

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> Image:
	# (Safe from every blow he flickers: the picture is taken while he can be seen.)
	for i in 30:
		var beat: float=fmod(game.player.visual.time,.12)
		if beat>.055 and beat<.1: break
		await process_frame
	await RenderingServer.frame_post_draw
	var picture: Image=get_root().get_texture().get_image()
	picture.save_png("res://docs/night/"+name+".png")
	print("SHOT ",name)
	return picture

## Puts the ronin into a room, unharmed whatever happens there, and lets the title fade.
func stand(id: String,at: Vector2,facing: int) -> void:
	await game.load_room(id,at)
	var p=game.player
	p.reset_player_state(p.position)
	p.health.immune_left=100000
	p.facing=facing
	await frames(20)
	if paused: game.resume()
	game.ui.dismiss()
	while game.ui.region_card.visible: await physics_frame

## One yokai in the middle of a move, in its own arena.
func pose(k: int) -> void:
	var it: Array=POSES[k]
	await stand(RoninArts.YOKAI[it[0]].room,Vector2(560,600),1)
	var b=game.room.boss
	for i in 900:
		if paused: game.resume()
		if b.state in ["idle","telegraph"]: break
		await physics_frame
	game.player.health.immune_left=100000
	b.adaptive=false
	b.idle_seconds=99.0
	b.state="idle"
	await frames(150)
	if it[4]>0:
		b.phase=it[4]
		b.phase_pending=b.phase
		b.on_phase(b.phase)
	b.position=Vector2(1120,b.floor_y-b.profile.hover)
	game.player.reset_player_state(Vector2(b.position.x+it[3],b.floor_y-1))
	game.player.health.immune_left=100000
	await frames(30)
	b.string_left=0
	b.action=it[1]
	b.state="telegraph"
	b.clock=0.0
	b._face_player()
	b.begin_telegraph(it[1])
	while b.state=="telegraph": await physics_frame
	await frames(it[2])
	var picture: Image=await shot("%d-%s" % [k+1,it[0]])
	picture.convert(Image.FORMAT_RGBA8)
	picture.resize(SMALL.x,SMALL.y,Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(picture,Rect2i(Vector2i.ZERO,SMALL),Vector2i(k%5,k/5)*SMALL)

func art(it: Array) -> void:
	await stand("bamboo_grove",Vector2(420,640),1)
	for foe in get_nodes_in_group("enemies"): foe.free()
	var p=game.player
	for k in 3:
		var foe=game.room.spawn_enemy(["bandit","monk","bandit"][k],Vector2(p.position.x+190+k*105,p.position.y))
		foe.health.immune_left=0
	await frames(6)
	var worn: Array[String]=[it[1],"",""]
	progress.arts=worn
	p.ki=100.0
	Input.action_press("art")
	await frames(3)
	Input.action_release("art")
	await frames(it[2])
	await shot(it[0])
	await frames(40)

## One art as a small picture: the ronin on the left, two foes on the right, its name in the corner.
func small_art(k: int) -> void:
	var it: Array=ALL_ARTS[k]
	await stand("kagemaru_arena",Vector2(SMALL_X,640),1)
	for foe in get_nodes_in_group("enemies"): foe.free()
	var p=game.player
	var foes: Array=[]
	for j in 2:
		foes.append(game.room.spawn_enemy(["bandit","monk"][j],Vector2(p.position.x+it[2]+j*95,p.position.y)))
		foes[j].health.immune_left=0
	await frames(6)
	var worn: Array[String]=[it[0],"",""]
	progress.arts=worn
	p.ki=100.0
	Input.action_press("art")
	await frames(3)
	Input.action_release("art")
	await frames(it[1])
	match it[0]:
		"iron_kettle":
			# Somebody has to strike the iron, or it does not ring.
			p.health.immune_left=0
			p.get_node("Hurtbox").take_hit(HitData.make(1,Vector2(-1,0),foes[0],true))
			await frames(5)
		"bone_hand":
			# He steps back, and a foe steps on the hand.
			foes[0].position.x=p.position.x+4
			p.position.x-=96
			await frames(16)
	var name:=Label.new()
	name.text=RoninArts.TABLE[it[0]].name
	name.add_theme_font_size_override("font_size",22)
	name.add_theme_color_override("font_color",Color("f3e6c8"))
	name.add_theme_color_override("font_outline_color",Color("0a0910"))
	name.add_theme_constant_override("outline_size",8)
	game.ui.add_child(name)
	var from: float=SMALL_X-(192.0 if it[0]=="bone_hand" else 96.0)
	var corner: Vector2=get_root().get_viewport().get_canvas_transform()*Vector2(from,640.0)
	var part:=Rect2i(clampi(int(corner.x),0,1280-SMALL.x),clampi(int(corner.y)-SMALL.y+40,0,720-SMALL.y),SMALL.x,SMALL.y)
	name.position=Vector2(part.position)+Vector2(12,8)
	for i in 30:
		var beat: float=fmod(p.visual.time,.12)
		if beat>.055 and beat<.1: break
		await process_frame
	await RenderingServer.frame_post_draw
	var picture: Image=get_root().get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	sheet.blit_rect(picture,part,Vector2i(k%5,k/5)*SMALL)
	name.queue_free()
	print("SHOT ",it[0])

func run() -> void:
	var only_arts: bool="--arts" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("res://docs/night")
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.save_path=QA_SAVE
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	await game.begin_session("forest_edge",Vector2(170,600))
	progress.skills.assign(progress.SKILL_IDS)
	sheet=Image.create(SMALL.x*5,SMALL.y*2,false,Image.FORMAT_RGBA8)
	# (On the moonlit clearing, once its guardian is gone.)
	progress.flags.append("kagemaru_defeated")
	for k in ALL_ARTS.size(): await small_art(k)
	progress.flags.erase("kagemaru_defeated")
	var none: Array[String]=["","",""]
	progress.arts=none
	sheet.save_png("res://docs/night/the-arts.png")
	if only_arts:
		await finish()
		return
	# The gate of the walking kettle burns from the beginning.
	var door: Vector2=Vector2.ZERO
	for thing in RoninWorld.room("bamboo_grove").objects:
		if thing.size()>2 and str(thing[2])=="night_bunbuku": door=thing[1]
	await stand("bamboo_grove",door+Vector2(-90,-2),1)
	await frames(30)
	await shot("0-night-gate")
	for k in POSES.size(): await pose(k)
	sheet.save_png("res://docs/night/the-ten.png")
	for it in ARTS: await art(it)
	for boss in RoninArts.PARADE.slice(0,7): progress.flags.append(boss+"_defeated")
	var worn: Array[String]=["thunder_cut","iron_kettle","great_wave"]
	progress.arts=worn
	progress.changed.emit()
	game._on_command("arts")
	await frames(10)
	await shot("14-secret-arts")
	await finish()

func finish() -> void:
	progress.save_path=progress.SAVE_FILE
	game.queue_free()
	root.get_node("Sound").release_audio()
	await create_timer(.2).timeout
	quit()
