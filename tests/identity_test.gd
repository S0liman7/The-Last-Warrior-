extends SceneTree
## The visual and fighting identity of every character. Identity resources (palette of 4-6 key
## colours, dark outline, signature, slash and spark colours, health-bar frame, name card, intro
## pose, taunt); the shared character shader (white flash, dissolve on death, light from the
## top-left); afterimages; the Old Ronin's sheathed stance, crimson arcs and perfect-parry petals;
## his unlockable looks in the pause menu; and each guardian's own effects. Test mode: no setting
## or save is written. (BOT_ONLY=parade checks only the ten of the night parade, BOT_ONLY=road the others.)
const GUARDIANS: Array=[["kagemaru_arena","kagemaru"],["tetsu_arena","tetsu_oni"],["chochin_arena","chochin"],["yukiko_arena","yukiko"],["kurogane_arena","kurogane"]]
const MINIS: Array=[["spider_nest","jorogumo"],["tengu_perch","karasu_tengu"],["kappa_pool","kappa"],["weasel_den","kamaitachi"],["wheel_yard","wanyudo"]]
const PARADE: Array=[["kettle_hollow","bunbuku"],["fox_shrine","okon"],["thunder_terrace","raitaro"],["centipede_pit","omukade"],["black_shallows","umibozu"],
	["quiet_inn","oroku"],["ape_quarry","iwao"],["moon_field","mochizuki"],["unburied_field","gashadokuro"],["last_lantern","nurarihyon"]]
const ALL: Array=["ronin","ronin_young","ronin_shadow","ronin_dawn","kagemaru","tetsu_oni","chochin","yukiko","kurogane","jorogumo","karasu_tengu","kappa","kamaitachi","wanyudo","kage",
	"bunbuku","okon","raitaro","omukade","umibozu","oroku","iwao","mochizuki","gashadokuro","nurarihyon"]
var game
var progress
var hit_data
var checks: int=0
var errors: int=0

func _initialize() -> void: run.call_deferred()

func check(value: bool,message: String) -> void:
	checks+=1
	if value: print("IDENTITY PASS: ",message)
	else:
		errors+=1
		push_error("IDENTITY FAIL: "+message)

func frames(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String,hold: int=2) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)

func release_all() -> void:
	for action in ["move_left","move_right","jump","attack","heavy","parry","dash","skill","interact"]: Input.action_release(action)

func until(condition: Callable,limit: int=180) -> bool:
	for i in limit:
		if condition.call(): return true
		await physics_frame
	return condition.call()

func settle(x: float=300) -> void:
	release_all()
	game.player.reset_at(Vector2(x,600))
	game.player.facing=1
	game.player.health.immune_left=1000
	await frames(10)
	game.player.dash_cooldown_left=0
	game.player.parry_cooldown_left=0

func run() -> void:
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.new_adventure()
	hit_data=load("res://scripts/components/hit_data.gd")
	var only: String=OS.get_environment("BOT_ONLY")
	data_checks()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.begin_session("dojo",Vector2(300,600))
	for enemy in get_nodes_in_group("enemies"): enemy.queue_free()
	await frames(2)
	if only!="parade":
		await ronin_checks()
		await look_checks()
		for pair in GUARDIANS: await guardian(pair[0],pair[1])
		for pair in MINIS: await mini_boss(pair[0],pair[1])
		await own_shadow()
		await enemy_checks()
	if only!="road":
		for pair in PARADE: await mini_boss(pair[0],pair[1])
	progress.in_adventure=false
	game.show_title()
	await frames(2)
	check(game.ui.mode=="title","The title still opens")
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("IDENTITY: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)

# --- The resources --------------------------------------------------------------------------------
func data_checks() -> void:
	var styles: Array=[]
	for id in ALL:
		var look=load("res://identity/%s.tres" % id)
		check(look!=null,id+" has an identity resource")
		if look==null: continue
		check(look.palette.size()>=4 and look.palette.size()<=6 and look.palette_names.size()==look.palette.size(),"%s: a palette of %d named key colours (4-6)" % [id,look.palette.size()])
		check(look.outline.v<.2,id+": a dark 1 px outline")
		check(look.signature.a>0 and look.slash.a>0 and look.spark.a>0 and look.afterimage.a>0,id+": signature, slash, spark and afterimage colours")
		if id.begins_with("ronin"):
			var frames_res: SpriteFrames=load(look.frames_path)
			var names: PackedStringArray=frames_res.get_animation_names() if frames_res!=null else PackedStringArray()
			check(names.size()==54 and names.has("draw_cut") and names.has("run_sheathed") and names.has("idle_sheathed"),id+": its own sprite frames, with the draw cut and the sheathed moves")
			check(names.has("attack_1_run") and names.has("attack_2_run") and names.has("draw_cut_run") and frames_res.get_meta("feet",{}).has("attack_3"),id+": the first two cuts on the run, and the footwork of the others")
			var moves: Array=["walk","run_start","turn","stop","edge","edge_back","land_hard"]
			check(frames_res!=null and moves.all(func(m: String) -> bool: return names.has(m) and names.has(m+"_sheathed")) and names.has("roll_sheathed") and names.has("attack_air") and names.has("habit_sheathed"),id+": the walk, the push-off, the turn, the stop, the ledge, the hard landing, the roll and the air cut")
			check(frames_res!=null and frames_res.get_meta("scarf",{}).size()==names.size() and frames_res.get_meta("strides",{}).has("run"),id+": every strip notes where the scarf is tied, and the run how much ground it covers")
		else:
			check(not look.intro_pose.is_empty() and not look.taunt.is_empty(),"%s: an intro pose (%s) and a taunt (%s)" % [id,look.intro_pose,look.taunt])
			check(look.card_name!=look.card_band and look.card_stroke.a>0,id+": a name card in its own colours")
			styles.append(look.frame_style)
			var profile=load("res://bosses/%s.tres" % id)
			check(profile!=null and profile.identity!=null and profile.identity.id==id,id+": its boss profile links its identity")
	var unique: Array=[]
	for style in styles:
		if not unique.has(style): unique.append(style)
	check(styles.size()==21 and unique.size()==21,"Every boss has its own health-bar frame "+str(styles))
	var kurogane=load("res://identity/kurogane.tres")
	check(kurogane.phase_signatures.size()==3 and kurogane.signature_for_phase(0)!=kurogane.signature_for_phase(1) and kurogane.signature_for_phase(1)!=kurogane.signature_for_phase(2),"Lord Kurogane's colour changes with each phase")
	var gold: Color=kurogane.signature_for_phase(0)
	var red: Color=kurogane.signature_for_phase(2)
	check(gold.r>.8 and gold.g>.6 and gold.b<.4 and red.r>.8 and red.g<.25,"His phases run from gold to demon red")
	var young=load("res://identity/ronin_young.tres")
	var shadow=load("res://identity/ronin_shadow.tres")
	check(young.colour("hair").v<.25 and young.colour("kimono").s<.12 and young.colour("kimono").v>.5,"The Young Ronin has black hair and a grey kimono")
	check(shadow.colour("kimono").v<.25 and shadow.colour("hair").v<.25 and Color(shadow.art_options.get("eye",Color.BLACK)).r>.8,"The Shadow Ronin is all black, with red eyes")
	var dawn=load("res://identity/ronin_dawn.tres")
	check(dawn.colour("kimono").v>.85 and dawn.colour("kimono").s<.25 and dawn.signature.r>.8 and dawn.signature.g>.5 and dawn.signature.b<.5,"The Dawn Ronin is white and gold")
	check(load("res://identity/kage.tres").frames_path==shadow.frames_path,"Kage wears the strips of the Shadow Ronin: he is the ronin's own shadow")

# --- The Old Ronin --------------------------------------------------------------------------------
func ronin_checks() -> void:
	var p=game.player
	var look=p.visual.identity
	check(look!=null and look.id=="ronin","The Old Ronin wears his own look by default")
	var shader: ShaderMaterial=p.visual.material
	check(shader!=null and shader.shader.resource_path=="res://art/character.gdshader" and shader.get_shader_parameter("rim_light")==true,"His sprite uses the shared character shader, lit from the top-left")
	await settle()
	p.facing=-1
	await frames(2)
	check(is_equal_approx(float(shader.get_shader_parameter("facing")),-1.0),"Turned to the left, the light still falls from the screen's top-left")
	p.facing=1
	await frames(2)
	check(is_equal_approx(float(shader.get_shader_parameter("facing")),1.0),"Turned back, the light follows")
	check(p.visual.sheathed and p.visual.animation==&"idle_sheathed","He stands with the katana sheathed, a hand on the hilt")
	check(p.effects.slash_colour==look.slash and p.effects.spark_colour==look.spark,"His slash arcs and hit sparks are his signature crimson")
	check(look.signature.r>.7 and look.signature.g<.3 and look.signature.b<.35,"His signature colour is crimson")
	check(game.ui.stamp_art.CRIMSON==look.signature,"His health seals are drawn in his signature colour")
	# The first cut is drawn from the scabbard and leaves a thin arc in his colour.
	await tap("attack")
	await frames(1)
	check(p.visual.animation==&"draw_cut","The first cut is a draw cut from the scabbard")
	var arc: bool=false
	for i in 20:
		await physics_frame
		if not p.effects.slashes.is_empty(): arc=true
	check(arc,"The cut leaves a slash arc")
	# Sparks in his spark colour where a blow lands.
	p.effects.impact(p.global_position+Vector2(30,-30),1)
	check(p.effects.particles.any(func(item: Dictionary) -> bool: return item.color==look.spark),"Hit sparks fly in his spark colour")
	# A white flash when he is struck.
	await settle()
	p.health.immune_left=0
	p.invulnerable_left=0
	p.health.damage(1,Vector2(-1,0))
	await frames(1)
	check(float(shader.get_shader_parameter("flash"))>.3 and Color(shader.get_shader_parameter("flash_color"))==Color.WHITE,"A hit flashes him white")
	await frames(30)
	p.health.restore()
	# Afterimages: the dash and the Iaido Strike.
	await settle()
	await tap("dash")
	await frames(5)
	check(not p.effects.afterimages.is_empty(),"The dash leaves afterimages")
	await settle()
	p.ki=p.max_ki
	Input.action_press("heavy")
	await frames(48)
	Input.action_release("heavy")
	var ghosted: bool=false
	for i in 20:
		await physics_frame
		if p.effects.ghosting and not p.effects.afterimages.is_empty(): ghosted=true
	check(ghosted,"The Iaido Strike, his fastest move, leaves afterimages too")
	await until(func() -> bool: return p.fsm.state_name!="HeavyAttack",60)
	check(not p.effects.ghosting,"The afterimages stop with the strike")
	# A perfect parry: a white flash and falling cherry petals.
	await settle()
	var foe:=Node2D.new()
	game.room.add_child(foe)
	foe.position=p.position+Vector2(60,0)
	await tap("parry")
	var result: int=p.hurtbox.take_hit(hit_data.make(1,Vector2(-1,0),foe,true))
	check(result==2,"A blow inside the parry window is deflected")
	check(game.ui.white_rect.modulate.a>.3,"A perfect parry flashes the screen white")
	check(p.effects.petals.size()>=p.effects.petal_count,"...and shakes loose %d cherry petals" % p.effects.petals.size())
	var first_y: float=_average_y(p.effects.petals)
	await frames(70)
	check(not p.effects.petals.is_empty() and _average_y(p.effects.petals)>first_y,"The petals drift down (%.0f -> %.0f)" % [first_y,_average_y(p.effects.petals)])
	check(game.ui.white_rect.modulate.a<.05,"The white flash is brief")
	foe.queue_free()
	await until(func() -> bool: return p.fsm.state_name!="Parry",60)
	# The dissolve on death, and a clean reset.
	await settle()
	p.health.immune_left=0
	p.invulnerable_left=0
	p.health.damage(p.health.maximum)
	await frames(52)
	check(float(shader.get_shader_parameter("dissolve"))>.4,"Fallen, the ronin dissolves (%.2f)" % float(shader.get_shader_parameter("dissolve")))
	for i in 120:
		if game.ui.mode=="death": break
		await physics_frame
	game._on_command("retry")
	for i in 120:
		if not game.busy and not paused: break
		await physics_frame
	await frames(3)
	check(is_zero_approx(float(shader.get_shader_parameter("dissolve"))) and p.visual.sheathed,"After a retry he is whole again, sword sheathed")

# --- His looks ------------------------------------------------------------------------------------
func look_checks() -> void:
	var p=game.player
	progress.flags.clear()
	progress.completed=false
	progress.settings.skins=[]
	progress.settings.skin="ronin_shadow"
	check(progress.unlocked_skins()==["ronin"] and progress.current_skin()=="ronin","At first only the Old Ronin's own look is worn, even if another was picked")
	game._on_command("pause")
	await frames(2)
	var look_button: Button=_button_with("Look:")
	check(look_button!=null and look_button.disabled,"The pause menu's Look button waits until a look is earned")
	check(_label_with("Young Ronin")!=null,"The pause menu tells how the locked looks are earned")
	game._on_command("resume")
	await frames(2)
	progress.set_flag("kagemaru_defeated")
	check(progress.skin_unlocked("ronin_young") and not progress.skin_unlocked("ronin_shadow"),"Defeating Kagemaru unlocks the Young Ronin")
	check(progress.check_skin_unlocks()==["ronin_young"] and progress.settings.skins==["ronin_young"],"An earned look is remembered (for later journeys too)")
	game._on_command("pause")
	await frames(2)
	look_button=_button_with("Look:")
	check(look_button!=null and not look_button.disabled,"The Look button opens once a second look is earned")
	look_button.grab_focus()
	look_button.pressed.emit()
	await frames(2)
	var young=load("res://identity/ronin_young.tres")
	check(progress.current_skin()=="ronin_young" and p.visual.identity==young,"Pressing Look puts on the Young Ronin")
	check(p.visual.sprite_frames.resource_path==young.frames_path,"...with his own sprite frames")
	check(p.effects.slash_colour==young.slash and game.ui.stamp_art.CRIMSON==young.signature,"...his own slash colour and health-seal colour")
	check(game.ui.mode=="pause" and get_root().gui_get_focus_owner()!=null and String(get_root().gui_get_focus_owner().text).begins_with("Look:"),"The menu stays open with the Look button still selected")
	progress.completed=true
	game._on_command("skin_next")
	await frames(2)
	var shadow=load("res://identity/ronin_shadow.tres")
	check(progress.current_skin()=="ronin_shadow" and p.visual.identity==shadow and p.visual.sprite_frames.resource_path==shadow.frames_path,"Delivering the letter unlocks the Shadow Ronin, worn the same way")
	game._on_command("skin_next")
	await frames(2)
	check(progress.current_skin()=="ronin" and p.visual.identity.id=="ronin","The button cycles back to the Old Ronin")
	check(_label_with("Dawn Ronin")!=null and not progress.skin_unlocked("ronin_dawn"),"The Dawn Ronin still waits, and the menu gives a hint")
	progress.set_flag("kage_defeated")
	for i in 3: game._on_command("skin_next")
	await frames(2)
	var dawn=load("res://identity/ronin_dawn.tres")
	check(progress.current_skin()=="ronin_dawn" and p.visual.identity==dawn and p.visual.sprite_frames.resource_path==dawn.frames_path and p.effects.slash_colour==dawn.slash,"The mirror's gift is worn like the others, with its own strips and slash colour")
	game._on_command("skin_next")
	game._on_command("resume")
	await frames(2)
	progress.completed=false
	progress.flags.clear()

func _average_y(items: Array) -> float:
	if items.is_empty(): return 0.0
	var total: float=0.0
	for item in items: total+=item.at.y
	return total/items.size()

func _button_with(prefix: String) -> Button:
	for node in game.ui.overlay.find_children("*","Button",true,false):
		if String(node.text).begins_with(prefix): return node
	return null

func _label_with(part: String) -> Label:
	for node in game.ui.overlay.find_children("*","Label",true,false):
		if String(node.text).contains(part): return node
	return null

# --- The guardians --------------------------------------------------------------------------------
func neutral(b) -> void:
	if b.state=="attack": b.end_attack(b.action)
	b.strike.disable()
	if b.vanished:
		b.vanished=false
		b._set_hurt(true)
	if b.state in ["idle","telegraph","attack","recover","staggered"]:
		b.state="idle"
		b.clock=-10.0
	for clone in get_nodes_in_group("shadow_clones"): clone.vanish()
	game.room.clear_boss_dangers()

func guardian(room_id: String,id: String) -> void:
	progress.flags.erase(id+"_defeated")
	progress.activate_checkpoint(room_id,Vector2(170,600))
	await game.load_room(room_id,Vector2(530,600))
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=1000
	await frames(3)
	var b=game.room.boss
	var look=b.identity()
	var visual=b.get_node("Visual")
	if not b.pre_dialogue.is_empty():
		game.resume()
		await frames(2)
	await frames(4)
	check(b.state=="intro" and visual.pose=="intro",id+": holds its intro pose ("+look.intro_pose+") while the name card shows")
	check(visual.identity==look and visual.outline_colour==look.outline,id+": its figure is drawn in its identity's palette and outline")
	var first_name: String=String(look.palette_names[0]).to_upper()
	check(visual.get(first_name)==look.palette[0],id+": palette colour '"+first_name.to_lower()+"' comes from the identity")
	check(game.ui.boss_card.name_colour==look.card_name and game.ui.boss_card.stroke_colour==look.card_stroke,id+": the name card is in its colours")
	check(game.ui.boss_frame.visible and game.ui.boss_frame.style==look.frame_style,id+": its health bar has its own frame ("+look.frame_style+")")
	var fill: StyleBoxFlat=game.ui.boss_bar.get_theme_stylebox("fill")
	check(fill!=null and fill.bg_color==look.signature_for_phase(0),id+": the bar is filled with its signature colour")
	var material: ShaderMaterial=visual.material
	check(material!=null and material.shader.resource_path=="res://art/character.gdshader" and visual.light_amount>0,id+": the shared character shader and light from the top-left")
	match id:
		"tetsu_oni":
			var before: int=b.footsteps
			await frames(int(b.profile.intro_seconds*60*.9))
			check(b.footsteps-before>=3,"Tetsu-Oni stomps through his intro (%d stomps)" % (b.footsteps-before))
		"chochin":
			await until(func() -> bool: return b.state!="intro",400)
			var low: float=1.0
			var high: float=0.0
			for i in 150:
				await physics_frame
				low=minf(low,visual.modulate.a)
				high=maxf(high,visual.modulate.a)
			check(b.flying() and low<.6 and high>.85,"Lady Chōchin floats and flickers in and out of sight (alpha %.2f-%.2f)" % [low,high])
		"kurogane":
			await until(func() -> bool: return b.state!="intro",400)
			neutral(b)
			b.state="idle"
			b.clock=-10.0
			game.player.reset_at(Vector2(530,600))
			await frames(6)
			check(visual.showing=="mirror:sheathed","Lord Kurogane mirrors the ronin's stance: sheathed, a hand on the hilt")
			game.player.parry_cooldown_left=0
			await tap("parry")
			await frames(1)
			check(visual.showing=="mirror:guard","...and raises his guard when the ronin parries")
			await frames(30)
	await until(func() -> bool: return b.state!="intro",400)
	await frames(2)
	# The taunt after a blow lands on the ronin.
	neutral(b)
	game.player.health.immune_left=0
	game.player.invulnerable_left=0
	game.player.health.damage(1,Vector2(-1,0))
	await frames(2)
	check(b.taunt_left>0 and b.taunting() and visual.pose=="taunt",id+": when its blow lands it plays its taunt ("+look.taunt+")")
	game.player.health.restore()
	game.player.health.immune_left=1000
	# The freeze of the blow comes first.
	await frames(int((look.taunt_seconds+game.player.feel.hurt_stop)*60)+4)
	check(not b.taunting(),id+": the taunt ends")
	# Slash trails and sparks in its own colour.
	b.melee(Vector2(50,-30),Vector2(80,50))
	var crescents: Array=game.room.fx.bits.filter(func(bit: Dictionary) -> bool: return bit.kind=="crescent")
	check(not crescents.is_empty() and crescents[-1].color==b.slash_colour(),id+": its swings leave slash trails in its colour")
	b.strike.disable()
	b.health.immune_left=0
	b._sparks(8,150)
	var sparks: Array=game.room.fx.bits.filter(func(bit: Dictionary) -> bool: return bit.kind=="spark")
	check(not sparks.is_empty() and sparks[-1].color==b.spark_colour(),id+": its sparks are in its colour")
	# The damage flash.
	b.health.damage(1,Vector2(1,0))
	await frames(2)
	check(float(material.get_shader_parameter("flash"))>.5,id+": a cut flashes it white")
	await frames(20)
	match id:
		"kagemaru":
			check(look.colour("suit").v<.15 and look.signature.b>look.signature.g and look.vfx.b>look.vfx.g,"Kagemaru is black and purple, with purple smoke")
		"tetsu_oni":
			neutral(b)
			b.state="idle"
			b.clock=-10.0
			b.position.x=1500.0
			game.player.reset_at(Vector2(560,600))
			var steps: int=b.footsteps
			var shook: bool=false
			for i in 90:
				await physics_frame
				if game.shake>1.0: shook=true
			check(b.footsteps>steps and shook,"Every step of Tetsu-Oni shakes the screen (%d steps)" % (b.footsteps-steps))
		"yukiko":
			neutral(b)
			b.state="idle"
			b.clock=-10.0
			b.position.x=1500.0
			game.player.reset_at(Vector2(560,600))
			await frames(80)
			check(visual.frost.size()>=2,"Yukiko leaves a frost trail where she walks (%d marks)" % visual.frost.size())
			neutral(b)
			b.action="spin"
			b.state="attack"
			b.clock=0
			b.begin_attack("spin")
			await frames(3)
			check(visual.ghosting,"Her naginata spin is wide and leaves afterimages")
			await frames(30)
			check(not visual.ghosts.is_empty() or visual.ghosting,"...ghosts of her spin trail behind")
		"kurogane":
			# A phase begins when the guardian finishes recovering.
			neutral(b)
			b.action="combo"
			b.state="recover"
			b.clock=0
			b.health.immune_left=0
			b.health.damage(b.health.current-int(b.health.maximum*.6))
			await until(func() -> bool: return b.phase>=1 and b.state!="phase_shift",300)
			await frames(2)
			check(game.ui.boss_frame.phase==1 and fill_colour()==look.signature_for_phase(1),"In phase 2 his bar and frame burn flame-orange")
			check(b.flame,"...and his blade is on fire")
			neutral(b)
			b.action="combo"
			b.state="recover"
			b.clock=0
			b.health.immune_left=0
			b.health.damage(b.health.current-int(b.health.maximum*.25))
			await until(func() -> bool: return b.phase>=2 and b.state!="phase_shift",300)
			neutral(b)
			b.state="idle"
			b.clock=-10.0
			await frames(3)
			check(game.ui.boss_frame.phase==2 and fill_colour()==look.signature_for_phase(2) and b.akuma,"In phase 3 the demon is red, and so are its bar and frame")
			check(visual.showing=="wild","The demon fights wild: never still")
	# The dissolve on death.
	neutral(b)
	b.health.immune_left=0
	b.health.damage(b.health.current)
	await frames(int(b.defeat_seconds()*60*.8))
	check(visual.dissolve>.3 and float(material.get_shader_parameter("dissolve"))>.3,id+": it dissolves as it falls (%.2f)" % visual.dissolve)
	await frames(int(b.defeat_seconds()*60*.3)+90)
	# Lord Kurogane's fall leads into the ending cutscene, which pauses the game.
	if game.ui.mode=="cutscene": game._on_command("cutscene_done")
	if paused: game.resume()
	await frames(2)

func fill_colour() -> Color:
	var fill: StyleBoxFlat=game.ui.boss_bar.get_theme_stylebox("fill")
	return fill.bg_color if fill!=null else Color.BLACK

func mini_boss(room_id: String,id: String) -> void:
	progress.flags.erase(id+"_defeated")
	progress.activate_checkpoint(room_id,Vector2(170,600))
	await game.load_room(room_id,Vector2(530,600))
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=1000
	await frames(4)
	var b=game.room.boss
	var look=b.identity()
	var visual=b.get_node("Visual")
	check(visual.identity==look and game.ui.boss_frame.style==look.frame_style and game.ui.boss_card.name_colour==look.card_name,id+": its palette, its own bar frame ("+look.frame_style+") and name card [state %s, frame %s, visual look %s]" % [b.state,game.ui.boss_frame.style,visual.identity.id if visual.identity!=null else "none"])
	await until(func() -> bool: return b.state!="intro",400)
	neutral(b)
	b.taunt()
	await frames(3)
	check(visual.pose=="taunt" and visual.taunt_hop()!=Vector2.ZERO,id+": its taunt")
	b.health.immune_left=0
	b.health.damage(b.health.current)
	await frames(int(b.defeat_seconds()*60*.8))
	check(visual.dissolve>.3,id+": it dissolves as it falls")
	await frames(int(b.defeat_seconds()*60*.3)+60)

## Kage: the ronin's own strips, so he moves the way the ronin does.
func own_shadow() -> void:
	progress.flags.erase("kage_defeated")
	progress.activate_checkpoint("mirror_hall",Vector2(230,600))
	await game.load_room("mirror_hall",Vector2(530,600))
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=1000
	await frames(3)
	game.resume()
	await frames(4)
	var b=game.room.boss
	var look=b.identity()
	var visual=b.get_node("Visual")
	check(b.state=="intro" and visual.sprite.animation==&"idle_sheathed" and visual.sprite.sprite_frames.resource_path==look.frames_path,"Kage stands as the ronin stands, blade in its sheath")
	check(game.ui.boss_frame.style=="mirror" and game.ui.boss_card.name_colour==look.card_name,"...with his own bar frame and name card")
	check(visual.edges.size()==3 and visual.edges.all(func(edge: Sprite2D) -> bool: return edge.visible and edge.texture==visual.sprite.sprite_frames.get_frame_texture(visual.sprite.animation,visual.sprite.frame)),"...and an edge of moonlight, so that black stands out from the night")
	check(await until(func() -> bool: return visual.sprite.animation==&"draw_cut",200),"His hand moves first")
	await until(func() -> bool: return b.state!="intro",400)
	# Every move is shown with a strip the ronin has for it.
	for name: String in b.telegraph_names():
		neutral(b)
		b.state="telegraph"
		b.action=name
		b.clock=0.0
		b.begin_telegraph(name)
		var strips: Dictionary={}
		for i in 40:
			strips[String(visual.sprite.animation)]=true
			if b.state=="recover": break
			await physics_frame
		check(strips.keys().all(func(strip: String) -> bool: return visual.sprite.sprite_frames.has_animation(strip)) and strips.has(String(visual.MOVES[name][0])),"%s: warned with the ronin's strip %s" % [name,visual.MOVES[name][0]])
	neutral(b)
	b.taunt()
	await frames(4)
	check(visual.pose=="taunt" and visual.sprite.animation==&"sheathe","When a blow lands he puts his blade away, slowly")
	await frames(int(look.taunt_seconds*60)+4)
	neutral(b)
	b.health.immune_left=0
	b.health.damage(1,Vector2(1,0))
	await frames(2)
	check(float(visual.sprite.material.get_shader_parameter("flash"))>.5,"A cut flashes him white")
	b.health.immune_left=0
	b.health.damage(b.health.current)
	await frames(int(b.defeat_seconds()*60*.85))
	check(visual.dissolve>.3 and visual.sprite.animation==&"death" and not visual.edges[0].visible,"He falls as the ronin falls, and dissolves")
	await until(func() -> bool: return game.ui.mode=="dialog",300)
	game.resume()
	await frames(4)

# --- Enemies share the figure rules ---------------------------------------------------------------
func enemy_checks() -> void:
	await game.load_room("forest_edge",Vector2(170,600))
	await frames(6)
	var enemies: Array=get_nodes_in_group("enemies").filter(func(e) -> bool: return is_instance_valid(e) and not e.health.dead)
	check(not enemies.is_empty(),"The forest has enemies to check")
	if enemies.is_empty(): return
	var enemy=enemies[0]
	var visual: Node2D=null
	for child in enemy.get_children():
		if child.has_method("_flush"): visual=child
	check(visual!=null and visual.light_amount>0 and visual.material is ShaderMaterial,"Enemies are drawn with the same light and shader")
	# Far away it is not drawn at all; beside the ronin it is.
	game.player.reset_at(Vector2(enemy.position.x-1500 if enemy.position.x>1700 else enemy.position.x+1500,600))
	game.player.camera.reset_smoothing()
	await frames(4)
	var far_hidden: bool=not visual.visible
	game.player.reset_at(enemy.position+Vector2(-110,-20))
	game.player.health.immune_left=1000
	game.player.camera.reset_smoothing()
	await frames(4)
	check(far_hidden and visual.visible,"A figure far off-screen is skipped, and drawn again when the ronin comes near")
	enemy.health.immune_left=0
	enemy.health.damage(enemy.health.current)
	var burning: bool=false
	for tick in 240:
		await physics_frame
		if not is_instance_valid(visual): break
		burning=burning or visual.dissolve>.2
	check(burning and not is_instance_valid(enemy),"A fallen enemy lies on the ground, dissolves and is gone")
