extends CanvasLayer
## Menus use PROCESS_MODE_ALWAYS; gameplay, including platforms, pauses separately.
signal command(action: String)
@export_group("When he is struck")
## The edges of the screen go dark: how much (0..1), how far in (px), and how long until they clear.
@export_range(0.0,1.0) var edge_darkness: float=0.9
@export var edge_reach: float=230.0
@export var edge_clearing: float=0.6
## How long the lost health seal takes to break and fall (seconds).
@export var seal_breaking: float=0.7
const IVORY := Color("dee7e3")
const MUTED := Color("9dafba")
const TEAL := Color("8edbca")
const AMBER := Color("e9bd80")
## Conversation text is written out at this many characters per second.
const REVEAL_SPEED := 95.0
var root: Control
var overlay: Control
var hud: Control
var mode: String = "title"
var health_label: Label
var status_panel: Panel
var arts_panel: Panel
## The plate behind the room's name, as wide as the name needs.
var room_panel: Panel
## Health seals, Ki bar, dash readiness and skill icons (ui/ronin_hud.gd).
var stamp_art: Node2D
var tint: Control
var room_label: Label
var prompt_label: Control
var toast_label: Label
var boss_name: Label
var boss_bar: ProgressBar
var boss_chip: ProgressBar
## The guardian's stagger bar under its health bar; full means that it reels and can be launched.
var boss_stagger: ProgressBar
## Small marks on the health bar where the next phases begin.
var boss_ticks: Array[ColorRect]=[]
## The frame in the guardian's colours and style around its health bar.
var boss_frame: Node2D
## The guardian whose bar is shown (its identity colours the bar and frame).
var boss_identity: CharacterIdentity
var boss_phase: int=0
## Full-screen white flash of a perfect parry.
var white_rect: ColorRect
var white_tween: Tween
## Name card shown during a guardian's intro (ui/boss_card.gd).
var boss_card: Node2D
## Painted kanji warning (ui/kanji_flash.gd).
var kanji: Node2D
var stagger_style: StyleBoxFlat
## Large non-pausing announcement (a newly learned skill).
var banner: Label
var banner_left: float=0
## Ink-and-kanji card shown on entering a new region (ui/region_card.gd).
var region_card: Node2D
## The card of a newly learned skill.
var skill_card: Node2D
var fade_rect: ColorRect
var toast_left: float = 0
var pages: Array[String] = []
var page_index: int = 0
var dialog_title: String = ""
var dialog_body: Label
var dialog_count: Label
var reveal: float = 0
var current_room: String = "h0"
var return_to_pause: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	tint = Control.new()
	tint.set_script(preload("res://ui/screen_tint.gd"))
	tint.darkness=edge_darkness
	tint.reach=edge_reach
	tint.clearing=edge_clearing
	hud.add_child(tint)
	status_panel=panel(hud,Rect2(22,14,300,132),Color(.05,.06,.09,.9))
	# The secret arts he wears have a small panel of their own below it.
	arts_panel=panel(hud,Rect2(22,150,142,50),Color(.05,.06,.09,.9))
	arts_panel.visible=false
	stamp_art=Node2D.new()
	stamp_art.set_script(preload("res://ui/ronin_hud.gd"))
	stamp_art.breaking=seal_breaking
	stamp_art.position=Vector2(36,26)
	hud.add_child(stamp_art)
	health_label = label(hud,Rect2(196,27,110,26),"",16,AMBER)
	room_label = label(hud,Rect2(830,27,410,24),"",15,MUTED)
	room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fit_room_panel()
	prompt_label = Control.new()
	prompt_label.set_script(preload("res://ui/prompt_bar.gd"))
	prompt_label.position = Vector2(190,634)
	prompt_label.size = Vector2(900,48)
	hud.add_child(prompt_label)
	toast_label = label(hud,Rect2(340,126,780,58),"",18,AMBER)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var motion_panel := Control.new()
	motion_panel.set_script(preload("res://ui/motion_panel.gd"))
	motion_panel.position = Vector2(22,206)
	hud.add_child(motion_panel)
	boss_name = label(hud,Rect2(280,575,720,24),"",16,IVORY)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Each guardian's own frame around its bar (ui/health_frame.gd), drawn behind the bar.
	boss_frame=Node2D.new()
	boss_frame.set_script(preload("res://ui/health_frame.gd"))
	hud.add_child(boss_frame)
	# A pale bar under the fill trails each hit, so recent damage stays visible for a moment.
	boss_chip = ProgressBar.new()
	boss_chip.position = Vector2(380,609)
	boss_chip.show_percentage = false
	boss_chip.add_theme_stylebox_override("background",box(Color("253047"),3))
	boss_chip.add_theme_stylebox_override("fill",box(Color("f4e3bd"),3))
	boss_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(boss_chip)
	boss_chip.size = Vector2(520,10)
	boss_bar = ProgressBar.new()
	boss_bar.position = Vector2(380,609)
	boss_bar.size = Vector2(520,10)
	boss_bar.show_percentage = false
	boss_bar.add_theme_stylebox_override("background",box(Color(0,0,0,0),3))
	boss_bar.add_theme_stylebox_override("fill",box(Color("c09a82"),3))
	hud.add_child(boss_bar)
	boss_bar.size = Vector2(520,10)
	boss_stagger = ProgressBar.new()
	boss_stagger.position = Vector2(380,623)
	boss_stagger.show_percentage = false
	boss_stagger.max_value = 1.0
	boss_stagger.step = 0.0
	boss_stagger.add_theme_stylebox_override("background",box(Color("1a2233"),2))
	stagger_style=box(Color("e9bd80"),2)
	boss_stagger.add_theme_stylebox_override("fill",stagger_style)
	boss_stagger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(boss_stagger)
	boss_stagger.size = Vector2(520,7)
	boss_card=Node2D.new()
	boss_card.set_script(preload("res://ui/boss_card.gd"))
	boss_card.visible=false
	hud.add_child(boss_card)
	kanji=Node2D.new()
	kanji.set_script(preload("res://ui/kanji_flash.gd"))
	kanji.visible=false
	hud.add_child(kanji)
	banner=label(hud,Rect2(190,232,900,50),"",30,AMBER)
	banner.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	banner.modulate.a=0
	region_card=Node2D.new()
	region_card.set_script(preload("res://ui/region_card.gd"))
	region_card.visible=false
	hud.add_child(region_card)
	skill_card=Node2D.new()
	skill_card.set_script(preload("res://ui/skill_card.gd"))
	skill_card.position=Vector2(336,112)
	hud.add_child(skill_card)
	boss_visible(false)
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(overlay)
	white_rect=ColorRect.new()
	white_rect.size=Vector2(1280,720)
	white_rect.color=Color.WHITE
	white_rect.modulate.a=0
	white_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(white_rect)
	fade_rect = ColorRect.new()
	fade_rect.size = Vector2(1280,720)
	fade_rect.color = Color("040810")
	fade_rect.modulate.a = 0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_rect)

func _process(delta: float) -> void:
	if not get_tree().paused:
		toast_left = maxf(0,toast_left-delta)
		# A toast waits below the card of a new skill.
		toast_label.position.y=236.0 if skill_card.visible else 126.0
		toast_label.modulate.a = minf(1,toast_left)
		banner_left=maxf(0,banner_left-delta)
		banner.modulate.a=minf(1,banner_left*1.5)
		boss_chip.max_value=boss_bar.max_value
		if boss_chip.value>boss_bar.value: boss_chip.value=move_toward(boss_chip.value,boss_bar.value,delta*boss_bar.max_value*.22)
		else: boss_chip.value=boss_bar.value
	if mode=="dialog" and is_instance_valid(dialog_body) and dialog_body.visible_characters>=0:
		reveal+=delta*REVEAL_SPEED
		dialog_body.visible_characters=-1 if reveal>=dialog_body.text.length() else int(reveal)
	rebind_ignore=maxf(0.0,rebind_ignore-delta)
	if mode=="pad_map":
		map_ignore=maxf(0.0,map_ignore-delta)
		map_idle+=delta
		# A button the controller does not have is skipped after a while.
		if map_idle>10.0: _skip_map_step()

func _input(event: InputEvent) -> void:
	if mode=="pad_map" and _capture_mapping(event):
		get_viewport().set_input_as_handled()
		return
	if mode=="controls" and _capture_rebind(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_fullscreen"):
		Progress.set_setting("fullscreen",not Progress.settings.fullscreen)
		if mode=="settings": settings_menu(return_to_pause,"fullscreen")
		get_viewport().set_input_as_handled()
		return
	# On a pad, B backs out of any menu; during play the same button stays the dash.
	var back: bool=event.is_action_pressed("pause_game") or (mode not in ["none","title"] and event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B)
	if back:
		if mode in ["dialog","letter"]:
			command.emit("resume")
			get_viewport().set_input_as_handled()
			return
		if mode=="cutscene":
			# Back skips the rest of the cutscene.
			command.emit("cutscene_done")
			get_viewport().set_input_as_handled()
			return
		if mode in ["none","pause","map","travel"]:
			command.emit("pause" if mode=="none" else "resume")
			get_viewport().set_input_as_handled()
		elif mode=="pad_lost":
			command.emit("pad_resume")
			get_viewport().set_input_as_handled()
		elif mode=="pad_map_offer":
			command.emit("pad_map_keep")
			get_viewport().set_input_as_handled()
		elif mode=="journal":
			command.emit(journal_back)
			get_viewport().set_input_as_handled()
		elif mode in ["settings","controls","skills"]:
			command.emit("back_pause" if return_to_pause else "back_title")
			get_viewport().set_input_as_handled()
		elif mode=="omamori":
			command.emit("back_pause_omamori" if return_to_pause else "resume")
			get_viewport().set_input_as_handled()
		elif mode in ["arts","faces"]:
			command.emit("back_pause_"+mode)
			get_viewport().set_input_as_handled()
		elif mode in ["confirm","path"]:
			command.emit("back_title")
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map") and mode in ["none","map"]:
		command.emit("map" if mode=="none" else "resume")
		get_viewport().set_input_as_handled()
	elif mode in ["dialog","letter"] and (event.is_action_pressed("interact") or event.is_action_pressed("jump")):
		if mode=="letter": command.emit("resume")
		else: advance_dialog()
		get_viewport().set_input_as_handled()
	elif mode=="cutscene" and (event.is_action_pressed("interact") or event.is_action_pressed("jump") or event.is_action_pressed("attack")):
		advance_cutscene()
		get_viewport().set_input_as_handled()

func clear(next_mode: String) -> void:
	mode = next_mode
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	hud.visible = next_mode not in ["title","path","intro","confirm","ending","cutscene"]
	prompt_label.text = ""

func dismiss() -> void:
	clear("none")

func _clock(seconds: float) -> String:
	var minutes: int=int(seconds/60)
	if minutes<1: return "under a minute"
	return "%d min" % minutes if minutes<60 else "%d h %02d min" % [int(minutes/60.0),minutes%60]

func title() -> void:
	clear("title")
	var stage := Node2D.new()
	stage.set_script(load("res://ui/title_stage.gd"))
	overlay.add_child(stage)
	# The Old Ronin in his chosen look, from the same sprite sheets as the game: the sheathed
	# stance, a hand on the hilt, lit from the top-left, his scarf in the wind. He is drawn at game
	# size on a small canvas and shown three times as large, so cloth and sprite share big pixels.
	var canvas := SubViewport.new()
	canvas.size = Vector2i(170,110)
	canvas.transparent_bg = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var ronin := AnimatedSprite2D.new()
	ronin.set_script(preload("res://ui/title_ronin.gd"))
	ronin.identity = CharacterIdentity.find(Progress.current_skin())
	ronin.position = Vector2(110,100)
	var lit := ShaderMaterial.new()
	lit.shader = preload("res://art/character.gdshader")
	lit.set_shader_parameter("rim_light",true)
	ronin.material = lit
	canvas.add_child(ronin)
	stage.add_child(canvas)
	var picture := Sprite2D.new()
	picture.texture = canvas.get_texture()
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.centered = false
	picture.scale = Vector2(3,3)
	picture.position = Vector2(430,610)-ronin.position*3
	stage.add_child(picture)
	label(overlay,Rect2(82,110,640,30),"AN OLD RONIN'S PROMISE",14,TEAL)
	var title_label := label(overlay,Rect2(76,160,680,170),"THE LAST\nWARRIOR",70,IVORY)
	title_label.add_theme_constant_override("line_spacing",-8)
	label(overlay,Rect2(83,362,590,80),"One sealed letter. Five burning lands.\nCarry your master's last words home.",20,Color("d3ded6"))
	var card := panel(overlay,Rect2(948,222,260,416),Color(.025,.043,.065,.96))
	var new_button := button(card,Rect2(20,22,220,44),"New Game","new")
	var continue_button := button(card,Rect2(20,78,220,44),"Continue","continue")
	# The Continue slot says where the saved journey stands before it is loaded.
	var saved: Dictionary=Progress.summary()
	continue_button.disabled = saved.is_empty()
	var slot: String="No saved journey yet"
	if not saved.is_empty():
		slot=str(RoninWorld.all_rooms()[saved.room].name)+"\n"+_clock(saved.play_time)+" on the road"+("  ·  delivered" if saved.completed else "")
	var slot_label := label(card,Rect2(12,127,236,40),slot,12,MUTED)
	slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The bonus: all five guardians back to back, once the letter has been delivered.
	var rush_button := button(card,Rect2(20,178,220,40),"Boss Rush" if Progress.rush_unlocked() else "Boss Rush  ·  locked","boss_rush")
	rush_button.disabled=not Progress.rush_unlocked()
	rush_button.tooltip_text="Deliver the letter to unlock" if rush_button.disabled else "Five guardians, back to back"
	if Progress.rush_unlocked() and float(Progress.settings.get("rush_best",0.0))>0:
		var best := label(card,Rect2(12,219,236,18),"Best  "+rush_clock(float(Progress.settings.rush_best)),11,AMBER)
		best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button(card,Rect2(20,240,220,40),"Settings","settings_title")
	button(card,Rect2(20,290,220,40),"Controls","controls_title")
	button(card,Rect2(20,352,220,40),"Quit","quit")
	if saved.is_empty(): new_button.grab_focus()
	else: continue_button.grab_focus()
	# Only while the game runs from its project: the released game has no test room.
	if CombatLab.available(): button(overlay,Rect2(83,626,230,36),CombatLab.TITLE,"combat_lab")
	label(overlay,Rect2(83,670,800,22),"THE OLD RONIN  /  A DELIVERY IS A PROMISE",12,Color("c6d2ca"))
	var version := label(overlay,Rect2(948,670,260,22),"VERSION "+str(ProjectSettings.get_setting("application/config/version","1.1.0")),12,Color("c6d2ca"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func intro() -> void:
	clear("intro")
	dimmer(.93)
	_story("night_before",52)
	label(overlay,Rect2(200,302,880,30),"THE LAST LETTER",15,TEAL).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var text := label(overlay,Rect2(165,334,950,220),"Lord Kurogane, the master you once served, has fallen to a demon's fury, and his castle burns. Years ago he gave you a sealed letter: bring this back to me, if I ever forget who I am. Five lands lie between you and the castle, and the stones where he once taught you still stand beside the road. The old ronin begins his last delivery.",26,IVORY)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button(overlay,Rect2(490,584,300,52),"Begin the journey","intro_done").grab_focus()

## A painted picture of the story (story_picture.gd) in the middle of the page, `top` px from above.
func _story(id: String,top: float) -> Node2D:
	var picture := Node2D.new()
	picture.set_script(preload("res://ui/story_picture.gd"))
	picture.turn_to(id)
	picture.corner=Vector2(roundf(640.0-picture.size().x*.5),top)
	overlay.add_child(picture)
	return picture

## Before a new journey: how hard the road will be (RoninPath). The path he walked last is chosen;
## whoever has finished the road is offered the next harder one.
func path_menu() -> void:
	clear("path")
	dimmer(.93)
	var chosen: String=Progress.path()
	var heading: String="BEFORE THE FIRST STEP"
	var harder: String=RoninPath.harder(chosen)
	if Progress.rush_unlocked() and not harder.is_empty():
		heading="The %s's path is behind you. The %s's is waiting." % [RoninPath.info(chosen).name,RoninPath.info(harder).name]
		chosen=harder
	label(overlay,Rect2(180,54,920,26),heading,14 if chosen==Progress.path() else 17,TEAL).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label(overlay,Rect2(180,82,920,54),"Choose your path",40,IVORY).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var signs: Array[Color]=[Color("8edbca"),Color("e9bd80"),Color("f0705c")]
	var targets: Dictionary={}
	for index in RoninPath.ORDER.size():
		var id: String=RoninPath.ORDER[index]
		var way: Dictionary=RoninPath.info(id)
		var card := panel(overlay,Rect2(118+index*352,156,340,420),Color("101a29"))
		var sign := Node2D.new()
		sign.set_script(preload("res://ui/path_sign.gd"))
		sign.character=way.kanji
		sign.colour=signs[index]
		sign.position=Vector2(170,82)
		card.add_child(sign)
		label(card,Rect2(16,150,308,38),way.name,27,IVORY).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var line := label(card,Rect2(20,190,300,46),way.line,14,signs[index])
		line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		for row in way.notes.size():
			label(card,Rect2(16,244+row*30,308,24),way.notes[row],15,MUTED).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		targets[id]=button(card,Rect2(30,350,280,48),"Walk this path","path_"+id)
	label(overlay,Rect2(180,592,920,24),"You can change your path at any time in Settings. Nothing is lost.",14,MUTED).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button(overlay,Rect2(540,628,200,42),"Back","back_title")
	targets[chosen].grab_focus()

func confirm_new() -> void:
	clear("confirm")
	dimmer(.92)
	var card := panel(overlay,Rect2(350,220,580,286),Color("101a29"))
	label(card,Rect2(32,28,516,40),"Begin a new adventure?",30,IVORY)
	var text := label(card,Rect2(32,88,516,70),"This will replace your existing adventure progress. Your volume, display and comfort settings will be kept.",18,MUTED)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(card,Rect2(32,199,244,48),"Keep my adventure","back_title").grab_focus()
	button(card,Rect2(296,199,252,48),"Start new adventure","new_confirm")

func pause_menu(rush_status: String="",focus: String="resume") -> void:
	clear("pause")
	dimmer(.75)
	var card := panel(overlay,Rect2(440,28,400,664),Color("101a29"))
	label(card,Rect2(30,28,340,40),"A moment of stillness",27,IVORY)
	label(card,Rect2(30,74,340,30),"The light can wait for you.",16,MUTED)
	# One sentence of direction, so a returning player never has to guess the road.
	var in_lab: bool=rush_status==CombatLab.TITLE
	label(card,Rect2(30,116,340,20),"NEXT ON THE ROAD" if rush_status.is_empty() else "COMBAT" if in_lab else "BOSS RUSH",12,TEAL)
	var next := label(card,Rect2(30,138,340,62),rush_status if not rush_status.is_empty() else RoninWorld.objective(Progress),15,IVORY)
	next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var carried := label(card,Rect2(30,202,340,36),("Nothing is saved here. Your journey is waiting." if in_lab else "Nothing is saved during the rush.") if not rush_status.is_empty() else RoninWorld.scroll_line(Progress)+"  ·  "+RoninWorld.charm_line(Progress),12,AMBER)
	carried.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var targets: Dictionary={}
	targets["resume"]=button(card,Rect2(30,242,340,36),"Resume","resume")
	targets["skills"]=button(card,Rect2(30,282,340,36),"Skills   (%d / %d)" % [Progress.skills.size(),Progress.SKILL_IDS.size()],"skills")
	targets["arts"]=button(card,Rect2(30,322,340,36),"Secret arts   (%d / %d)" % [RoninArts.known(Progress).size(),RoninArts.ORDER.size()],"arts")
	targets["omamori"]=button(card,Rect2(30,362,340,36),"Omamori   (%d / %d)" % [Progress.found_omamori().size(),Omamori.ORDER.size()],"omamori")
	targets["journal"]=button(card,Rect2(30,402,340,36),"Journal   (%d / %d)" % [RoninQuests.delivered(Progress)+RoninQuests.seals(Progress)+RoninQuests.jizo(Progress),RoninQuests.LETTERS.size()+RoninQuests.TRIALS.size()+RoninQuests.JIZO_COUNT],"journal")
	targets["journal"].disabled=not rush_status.is_empty()
	targets["faces"]=button(card,Rect2(30,442,340,36),"Faces of the road   (%d / %d)%s" % [RoninFaces.beaten_count(Progress),RoninFaces.order().size(),"  ·  new" if RoninFaces.fresh_count(Progress)>0 else ""],"faces")
	targets["faces"].disabled=not rush_status.is_empty()
	targets["settings"]=button(card,Rect2(30,482,166,36),"Settings","settings_pause")
	targets["controls"]=button(card,Rect2(204,482,166,36),"Controls","controls_pause")
	# The Old Ronin's look: each press moves to the next unlocked one.
	var looks: Array[String]=Progress.unlocked_skins()
	var current: String=Progress.current_skin()
	var look: CharacterIdentity=CharacterIdentity.find(current)
	var look_name: String=look.display_name if look!=null else "The Old Ronin"
	targets["skin"]=button(card,Rect2(30,522,340,36),"Look:  %s   (%d / %d)" % [look_name,looks.find(current)+1,looks.size()],"skin_next")
	targets["skin"].disabled=looks.size()<2
	# Only the next look that is still hidden, and what it asks for: a list of them all did not fit.
	var hint_text: String="Every look is yours. Press to change."
	for id in Progress.SKINS:
		var hidden_look: CharacterIdentity=null if looks.has(id) else CharacterIdentity.find(id)
		if hidden_look!=null:
			hint_text="Next look  ·  %s: %s" % [hidden_look.display_name,hidden_look.unlock_hint.left(1).to_lower()+hidden_look.unlock_hint.substr(1)]
			break
	var hint := label(card,Rect2(30,562,340,34),hint_text,11,MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if rush_status.is_empty(): targets["leave"]=button(card,Rect2(30,600,340,42),"Save & Return to Title","return_title")
	else: targets["leave"]=button(card,Rect2(30,600,340,42),"Leave the test room" if in_lab else "Leave the Boss Rush","rush_quit")
	var wanted: Control=targets.get(focus,targets["resume"])
	if wanted is BaseButton and wanted.disabled: wanted=targets["resume"]
	wanted.grab_focus()

## Every skill, with its buttons, its cost and what it does.
func skills_menu() -> void:
	return_to_pause=true
	clear("skills")
	dimmer(.90)
	var card := panel(overlay,Rect2(58,22,1164,676),Color("162f40"))
	label(card,Rect2(18,12,700,40),"What the ronin remembers",30,IVORY)
	label(card,Rect2(700,24,446,24),"%d of %d skills" % [Progress.skills.size(),Progress.SKILL_IDS.size()],15,AMBER).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var page := Control.new()
	page.set_script(preload("res://ui/skills_page.gd"))
	page.costs=stamp_art.costs
	page.position=Vector2(18,64)
	page.size=Vector2(1128,536)
	card.add_child(page)
	button(card,Rect2(432,614,300,46),"Back","back_pause_skills").grab_focus()

## The ten secret arts, and which three of them he wears. In the middle of a fight he can only look.
func arts_menu(may_change: bool) -> void:
	return_to_pause=true
	clear("arts")
	dimmer(.90)
	var card := panel(overlay,Rect2(58,22,1164,676),Color("1b2238"))
	label(card,Rect2(18,12,700,40),"Secret arts",30,IVORY)
	label(card,Rect2(700,24,446,24),"%d of %d lanterns are out" % [RoninArts.beaten_count(Progress),RoninArts.PARADE.size()],15,AMBER).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var page := Control.new()
	page.set_script(preload("res://ui/arts_page.gd"))
	page.costs=stamp_art.costs
	page.may_change=may_change
	page.position=Vector2(18,58)
	page.size=Vector2(1128,540)
	card.add_child(page)
	button(card,Rect2(432,618,300,46),"Back","back_pause_arts")
	page.cells[RoninArts.ORDER.find(page.chosen)].grab_focus()

## The painted scroll with everybody he has crossed blades with, and everybody he still will.
func faces_menu() -> void:
	return_to_pause=true
	clear("faces")
	dimmer(.92)
	var card := panel(overlay,Rect2(58,22,1164,676),Color("241b1e"))
	label(card,Rect2(18,12,700,40),"Faces of the road",30,IVORY)
	label(card,Rect2(700,24,446,24),"%d of %d beaten" % [RoninFaces.beaten_count(Progress),RoninFaces.order().size()],15,AMBER).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var page := Control.new()
	page.set_script(preload("res://ui/faces_page.gd"))
	page.position=Vector2(18,60)
	page.size=Vector2(1128,546)
	card.add_child(page)
	page.leave=button(card,Rect2(432,618,300,46),"Back","back_pause_faces")
	page.open_at(RoninFaces.latest(Progress))

## The twelve omamori. At a shrine he can change what he wears; elsewhere he can only look. With
## `roads` the old roads are open as well, and a second button leads there.
func omamori_menu(cords: int,at_shrine: bool,from_pause: bool,roads: bool=false) -> void:
	return_to_pause=from_pause
	clear("omamori")
	dimmer(.90)
	var card := panel(overlay,Rect2(58,22,1164,676),Color("162f40"))
	label(card,Rect2(18,12,700,40),"Omamori",30,IVORY)
	label(card,Rect2(700,24,446,24),"%d of %d found" % [Progress.found_omamori().size(),Omamori.ORDER.size()],15,AMBER).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var page := Control.new()
	page.set_script(preload("res://ui/omamori_page.gd"))
	page.cords=cords
	page.at_shrine=at_shrine
	page.position=Vector2(18,58)
	page.size=Vector2(1128,520)
	card.add_child(page)
	button(card,Rect2(276 if roads else 432,618,300,46),"Back" if from_pause else "Walk on","back_pause_omamori" if from_pause else "resume")
	if roads: button(card,Rect2(588,618,300,46),"Travel to another shrine","roads")
	page.cells[0].grab_focus()

## Letters, trials, Jizo and the mirror. `back` is the command its Back button gives: the journal can
## be opened from the pause menu and from the map.
var journal_back: String="back_pause_journal"
func journal_menu(back: String) -> void:
	journal_back=back
	clear("journal")
	dimmer(.90)
	var card := panel(overlay,Rect2(58,22,1164,676),Color("1d2434"))
	label(card,Rect2(18,12,700,40),"The journal",30,IVORY)
	var minis: int=RoninWorld.MINI_BOSSES.filter(func(id: String) -> bool: return Progress.flags.has(id+"_defeated")).size()
	var guardians: int=RoninWorld.GUARDIANS.filter(func(id: String) -> bool: return Progress.flags.has(id+"_defeated")).size()
	label(card,Rect2(300,24,846,24),"GUARDIANS  %d / %d  ·  MINI-BOSSES  %d / %d  ·  " % [guardians,RoninWorld.GUARDIANS.size(),minis,RoninWorld.MINI_BOSSES.size()]+RoninWorld.scroll_line(Progress)+"  ·  "+RoninWorld.charm_line(Progress),13,AMBER).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var page := Control.new()
	page.set_script(preload("res://ui/journal_page.gd"))
	page.position=Vector2(18,64)
	page.size=Vector2(1128,536)
	card.add_child(page)
	button(card,Rect2(432,614,300,46),"Back",back).grab_focus()

## Shown after the ronin falls: retry from the last shrine (or the guardian, in the rush).
func death_screen(rush: bool) -> void:
	clear("death")
	region_card.visible=false
	toast_left=0
	var veil := ColorRect.new()
	veil.size=Vector2(1280,720)
	veil.color=Color(.05,0,0,.0)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(veil)
	var tween:=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(veil,"color:a",.82,.6)
	var heading := label(overlay,Rect2(140,232,1000,80),"You have fallen",56,Color("e8564a"))
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var stroke := ColorRect.new()
	stroke.position=Vector2(470,318)
	stroke.size=Vector2(340,4)
	stroke.color=Color(.78,.14,.12,.9)
	stroke.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(stroke)
	var line: String="The guardians wait. The rush clock keeps running." if rush else "The letter, your scrolls and every skill you earned are safe."
	var sub := label(overlay,Rect2(240,338,800,30),line,18,MUTED)
	sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button(overlay,Rect2(330,410,295,50),"Retry this guardian" if rush else "Retry from shrine","retry").grab_focus()
	button(overlay,Rect2(655,410,295,50),"Leave the Boss Rush" if rush else "Return to Title","rush_quit" if rush else "return_title")

func rush_clock(seconds: float) -> String:
	return "%02d:%04.1f" % [int(seconds)/60,fmod(seconds,60.0)]

## The end of a boss rush: the time, and whether it beat the best one.
func rush_results(seconds: float,best: float,record: bool,deaths: int) -> void:
	clear("ending")
	dimmer(.88)
	label(overlay,Rect2(180,170,920,28),"BOSS RUSH",15,TEAL).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label(overlay,Rect2(150,230,980,60),"Five guardians fallen.",40,IVORY).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label(overlay,Rect2(200,320,880,45),"TIME  %s     ·     BEST  %s     ·     FALLS  %d" % [rush_clock(seconds),rush_clock(best),deaths],20,AMBER).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if record: label(overlay,Rect2(200,372,880,30),"A new best time.",18,TEAL).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button(overlay,Rect2(330,450,295,48),"Run it again","boss_rush").grab_focus()
	button(overlay,Rect2(655,450,295,48),"Return to Title","rush_quit")

func settings_menu(from_pause: bool,focus: String="back") -> void:
	return_to_pause=from_pause
	clear("settings")
	dimmer(.90)
	var card := panel(overlay,Rect2(350,90,580,540),Color("162f40"))
	label(card,Rect2(32,22,516,40),"Settings",32,IVORY)
	for index in range(2):
		var key := "music" if index==0 else "sfx"
		label(card,Rect2(32,88+index*54,180,24),"Music" if index==0 else "Sound effects",19,IVORY)
		var slider := HSlider.new()
		slider.position = Vector2(225,89+index*54)
		slider.size = Vector2(285,26)
		slider.min_value = 0
		slider.max_value = 1
		slider.step = .05
		slider.value = Progress.settings[key]
		slider.value_changed.connect(func(value: float) -> void: Progress.set_setting(key,value))
		focus_box(slider)
		card.add_child(slider)
	var targets: Dictionary={}
	var toggles: Array=[["shake","Screen shake  ·  vibration is in Controls"],["freeze","Freeze on blows  ·  cuts, wounds and parries"],["flashes","Screen flashes  ·  wounds and perfect parries"],["fullscreen","Fullscreen  ·  F11"]]
	for index in toggles.size():
		var key: String=toggles[index][0]
		var check := CheckButton.new()
		check.position = Vector2(30,190+index*38)
		check.size = Vector2(516,34)
		check.text = toggles[index][1]
		check.add_theme_font_size_override("font_size",17)
		check.button_pressed = Progress.settings[key]
		check.toggled.connect(func(value: bool) -> void: Progress.set_setting(key,value))
		focus_box(check)
		card.add_child(check)
		targets[key]=check
	# How hard the road is: each press moves to the next path, at once and in the middle of a journey.
	var way: Dictionary=RoninPath.info(Progress.path())
	targets["path"]=button(card,Rect2(32,346,516,42),"Path:  %s   (%d / %d)" % [way.name,RoninPath.ORDER.find(Progress.path())+1,RoninPath.ORDER.size()],"path_next")
	var note := label(card,Rect2(34,390,512,22),"  ·  ".join(way.notes.slice(0,2)),13,MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	targets["keys"]=button(card,Rect2(32,418,516,42),"Key bindings…","controls_pause" if from_pause else "controls_title")
	targets["back"]=button(card,Rect2(32,472,516,44),"Back","back_pause" if from_pause else "back_title")
	# Rebuilding after a change keeps the cursor on the control that was just used.
	targets.get(focus,targets["back"]).grab_focus()

## The action whose key is being rebound ("" when none).
var rebinding: String=""
## The action whose controller button is being rebound ("" when none).
var rebinding_pad: String=""
## Seconds during which controller presses are ignored after a rebind starts (the press of ✕
## that chose the row must not become the new binding).
var rebind_ignore: float=0.0

## The controls card: every action with its keyboard and controller bindings side by side, both
## rebindable; the stick dead zone and vibration; the controller in use; "Map your controller";
## reset. Fully usable on a pad: focus moves along rows and columns, ✕ chooses, ○ goes back.
## `focus_action` puts the cursor back on a binding after a change ("jump" for its key,
## "pad:jump" for its controller button, or "deadzone", "vibration", "map", "reset").
## Height of a row on the controls page (px).
const CONTROL_ROW: float=27.0

func controls_menu(from_pause: bool,focus_action: String="") -> void:
	return_to_pause=from_pause
	rebinding=""
	rebinding_pad=""
	clear("controls")
	dimmer(.90)
	var card := panel(overlay,Rect2(190,20,900,680),Color("162f40"))
	label(card,Rect2(34,12,612,40),"The way of the ronin",30,IVORY)
	label(card,Rect2(34,54,250,20),"ACTION",12,TEAL)
	label(card,Rect2(352,54,270,20),"KEYBOARD & MOUSE",12,TEAL)
	label(card,Rect2(626,54,240,20),"CONTROLLER",12,TEAL)
	# Rows: [action text, keyboard: rebindable action(s) or fixed text, controller: rebindable
	# action or fixed text, skill needed]. Skill rows reuse the bindings of the move they extend.
	var rows: Array=[
		["Move",["move_left","move_right"],"Left stick or D-pad",""],
		["Jump · hold for height",["jump"],"jump",""],
		["Katana · press again to chain 3 cuts",["attack"],"attack",""],
		["Iaido Strike · hold, release",["heavy"],"heavy",""],
		["Parry · just before a blow lands",["parry"],"parry",""],
		["Dash · passes through attacks",["dash"],"dash",""],
		["Wind Blade · with ↑ kunai, with ↓ breath",["skill"],"skill",""],
		["Dash Slash · through the foe",["dash_slash"],"dash_slash","dash_slash"],
		["Whirlwind · six cuts all around him",["whirlwind"],"whirlwind","whirlwind"],
		["Secret art · three to wear",["art"],"art",""],
		["Aim a technique · hold with its button",Controls.aim_keys(),"Left stick or D-pad  ↑ ↓",""],
		["Read · talk · rest at a shrine",["interact"],"interact",""],
		["Map",["map"],"map",""],
		["Pause · skip conversation","Escape",Controls.pad_names("pause_game")+"  ·  "+Controls.pad_names("ui_cancel")+" closes menus",""],
		["Fullscreen","F11","Settings menu",""]]
	var focus_target: Control
	# Per row: [keyboard buttons, controller button or null], for the focus neighbours.
	var grid: Array=[]
	for index in rows.size():
		var y: float=76+index*CONTROL_ROW
		if index%2==0:
			var stripe := ColorRect.new()
			stripe.position = Vector2(24,y-2)
			stripe.size = Vector2(852,CONTROL_ROW)
			stripe.color = Color(1,1,1,.035)
			stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(stripe)
		var need: String=rows[index][3]
		var learned: bool=need.is_empty() or Progress.has_skill(need)
		var action: String=rows[index][0] if learned else RoninSkills.title(need)+"  ·  "+RoninSkills.where(need)
		label(card,Rect2(34,y,316,24),action,14,IVORY if learned else MUTED)
		var keys: Array=[]
		var pad_button: Button=null
		if rows[index][1] is Array:
			var actions: Array=rows[index][1]
			var width: float=262.0/actions.size()-(4 if actions.size()>1 else 0)
			for k in actions.size():
				var bound: String=actions[k]
				var text: String=Controls.key_names(bound)
				if actions.size()>1: text=("Left  " if k==0 else "Right  ")+Controls.key_names(bound).get_slice(" or ",0)
				var key_button:=button(card,Rect2(350+k*(width+8),y-1,width,CONTROL_ROW-2),text,"")
				key_button.add_theme_font_size_override("font_size",13)
				key_button.add_theme_color_override("font_color",AMBER if not Controls.gamepad else IVORY)
				key_button.pressed.connect(start_rebind.bind(bound,key_button))
				keys.append(key_button)
				if bound==focus_action: focus_target=key_button
		else:
			label(card,Rect2(352,y,270,24),rows[index][1],14,(AMBER if not Controls.gamepad else MUTED) if learned else Color(MUTED,.55))
		var pad_action: String=rows[index][2]
		if Controls.PAD_REBINDABLE.has(pad_action):
			var pad_text: String=Controls.pad_names(pad_action)
			pad_button=button(card,Rect2(624,y-1,250,CONTROL_ROW-2),pad_text,"")
			# A lone ✕ ○ □ △ is drawn a little larger so its thin strokes read clearly.
			pad_button.add_theme_font_size_override("font_size",19 if pad_text.length()==1 else 15)
			pad_button.add_theme_color_override("font_color",AMBER if Controls.gamepad else IVORY)
			pad_button.pressed.connect(start_pad_rebind.bind(pad_action,pad_button))
			if "pad:"+pad_action==focus_action: focus_target=pad_button
		else:
			label(card,Rect2(626,y,256,24),pad_action,14,(AMBER if Controls.gamepad else MUTED) if learned else Color(MUTED,.55))
		if not keys.is_empty() or pad_button!=null: grid.append([keys,pad_button])
	# The controller in use, the dead zone and vibration.
	var pad_id: int=Controls.active_pad()
	var device_text: String="No controller connected. Prompts show keyboard keys."
	if pad_id>=0:
		var info: Dictionary=Controls.pads.get(pad_id,{})
		var how: String="PS4 layout" if Controls.pad_family(pad_id)=="ps4" else "PS2-style layout (SELECT opens the map)"
		if str(info.get("mapped",""))=="fallback": how="standard PS2-adapter layout · map it below if buttons feel wrong"
		elif str(info.get("mapped",""))=="saved": how+=" · your own mapping"
		device_text="Controller: %s  ·  %s" % [Controls.pad_name(pad_id),how]
	label(card,Rect2(34,486,832,20),device_text,13,TEAL if pad_id>=0 else MUTED)
	label(card,Rect2(34,510,180,24),"Stick dead zone",15,IVORY)
	var zone := HSlider.new()
	zone.position=Vector2(196,511)
	zone.size=Vector2(250,24)
	zone.min_value=.05
	zone.max_value=.6
	zone.step=.05
	zone.value=Controls.deadzone
	focus_box(zone)
	card.add_child(zone)
	var zone_value := label(card,Rect2(456,510,60,24),"%.2f" % Controls.deadzone,15,AMBER)
	zone.value_changed.connect(func(value: float) -> void:
		Controls.set_deadzone(value)
		zone_value.text="%.2f" % value)
	var buzz := CheckButton.new()
	buzz.position=Vector2(540,506)
	buzz.size=Vector2(330,32)
	buzz.text="Vibration"
	buzz.add_theme_font_size_override("font_size",15)
	buzz.button_pressed=Controls.vibration
	focus_box(buzz)
	buzz.toggled.connect(func(value: bool) -> void:
		Controls.set_vibration(value)
		# A short buzz confirms it is on (a pad without motors stays quiet).
		if value: Controls.rumble(.3,.45,.15))
	card.add_child(buzz)
	label(card,Rect2(34,542,832,18),"Choose a binding, then press the new key or button. Esc (OPTIONS on a pad) cancels. A key or button taken from another action swaps with it.",12,MUTED)
	label(card,Rect2(34,560,832,18),"Prompts follow whichever device you used last. The pause menu's Skills page lists every skill and its buttons.",12,MUTED)
	var map_button:=button(card,Rect2(34,596,270,48),"Map your controller","pad_map_open")
	map_button.disabled=pad_id<0
	var reset:=button(card,Rect2(316,596,270,48),"Reset to default","reset_keys")
	var back:=button(card,Rect2(598,596,268,48),"Back","back_pause" if from_pause else "back_title")
	_link_controls_focus(grid,zone,buzz,[map_button,reset,back])
	match focus_action:
		"deadzone": focus_target=zone
		"vibration": focus_target=buzz
		"map": focus_target=map_button if not map_button.disabled else reset
		"reset": focus_target=reset
	if focus_target!=null: focus_target.grab_focus()
	else: back.grab_focus()

## Explicit focus neighbours for the controls card, so a pad moves predictably: left and right
## between the keyboard and controller columns, up and down along a column, then into the dead
## zone, vibration and the buttons at the bottom.
func _link_controls_focus(grid: Array,zone: Control,buzz: Control,bottom: Array) -> void:
	var key_rows: Array=grid.filter(func(row: Array) -> bool: return not row[0].is_empty())
	var pad_rows: Array=grid.filter(func(row: Array) -> bool: return row[1]!=null)
	for row in grid:
		var keys: Array=row[0]
		var pad: Button=row[1]
		for k in keys.size():
			var node: Control=keys[k]
			if k+1<keys.size(): node.focus_neighbor_right=node.get_path_to(keys[k+1])
			elif pad!=null: node.focus_neighbor_right=node.get_path_to(pad)
			if k>0: node.focus_neighbor_left=node.get_path_to(keys[k-1])
		if pad!=null and not keys.is_empty(): pad.focus_neighbor_left=pad.get_path_to(keys[-1])
	for index in key_rows.size():
		for node in key_rows[index][0]:
			node.focus_neighbor_top=node.get_path_to(key_rows[index-1][0][0]) if index>0 else NodePath("")
			node.focus_neighbor_bottom=node.get_path_to(key_rows[index+1][0][0]) if index+1<key_rows.size() else node.get_path_to(zone)
	for index in pad_rows.size():
		var node: Control=pad_rows[index][1]
		node.focus_neighbor_top=node.get_path_to(pad_rows[index-1][1]) if index>0 else NodePath("")
		node.focus_neighbor_bottom=node.get_path_to(pad_rows[index+1][1]) if index+1<pad_rows.size() else node.get_path_to(buzz)
	if not key_rows.is_empty(): zone.focus_neighbor_top=zone.get_path_to(key_rows[-1][0][0])
	if not pad_rows.is_empty(): buzz.focus_neighbor_top=buzz.get_path_to(pad_rows[-1][1])
	zone.focus_neighbor_right=zone.get_path_to(buzz)
	buzz.focus_neighbor_left=buzz.get_path_to(zone)
	zone.focus_neighbor_bottom=zone.get_path_to(bottom[0] if not bottom[0].disabled else bottom[1])
	buzz.focus_neighbor_bottom=buzz.get_path_to(bottom[2])
	for k in bottom.size():
		var node: Control=bottom[k]
		node.focus_neighbor_top=node.get_path_to(zone if k<2 else buzz)
		if k>0: node.focus_neighbor_left=node.get_path_to(bottom[k-1] if not bottom[k-1].disabled else bottom[maxi(k-2,0)])
		if k+1<bottom.size(): node.focus_neighbor_right=node.get_path_to(bottom[k+1])

## A clear teal focus frame for sliders and switches, like the buttons have.
func focus_box(control: Control) -> void:
	var focus:=StyleBoxFlat.new()
	focus.bg_color=Color.TRANSPARENT
	focus.border_color=TEAL
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(5)
	focus.expand_margin_left=4
	focus.expand_margin_right=4
	focus.expand_margin_top=3
	focus.expand_margin_bottom=3
	control.add_theme_stylebox_override("focus",focus)

func start_rebind(action: String,key_button: Button) -> void:
	rebinding=action
	rebinding_pad=""
	key_button.text="Press a key…"
	key_button.add_theme_color_override("font_color",TEAL)

func start_pad_rebind(action: String,pad_button: Button) -> void:
	rebinding_pad=action
	rebinding=""
	rebind_ignore=.25
	pad_button.text="Press a button…"
	pad_button.add_theme_color_override("font_color",TEAL)

func _capture_rebind(event: InputEvent) -> bool:
	# The next key or mouse button (or controller button) becomes the binding; Escape or OPTIONS
	# cancels. Returns true if the event was used.
	if not rebinding_pad.is_empty(): return _capture_pad_rebind(event)
	if rebinding.is_empty(): return false
	var key_press: bool=event is InputEventKey and event.pressed and not event.echo
	var mouse_press: bool=event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_XBUTTON1,MOUSE_BUTTON_XBUTTON2]
	if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_START,JOY_BUTTON_B]:
		# A pad user who chose a keyboard row can back out without a keyboard.
		var waiting: String=rebinding
		rebinding=""
		controls_menu(return_to_pause,waiting)
		return true
	if not key_press and not mouse_press: return false
	var action: String=rebinding
	rebinding=""
	var code: int=0
	if key_press: code=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
	if key_press and code in [KEY_ESCAPE,KEY_F11]:
		controls_menu(return_to_pause,action)
		return true
	Controls.rebind(action,event)
	Sound.play("ui",-12)
	controls_menu(return_to_pause,action)
	return true

func _capture_pad_rebind(event: InputEvent) -> bool:
	var action: String=rebinding_pad
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
		if code==KEY_ESCAPE:
			rebinding_pad=""
			controls_menu(return_to_pause,"pad:"+action)
		return true
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion): return false
	# Every controller event belongs to the rebind while it waits (no menu moves meanwhile).
	if rebind_ignore>0: return true
	if event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START:
		rebinding_pad=""
		controls_menu(return_to_pause,"pad:"+action)
		return true
	var pressed: bool=(event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and event.axis_value>.6)
	if not pressed or not Controls.can_bind_pad(event): return true
	rebinding_pad=""
	Controls.rebind_pad(action,event)
	Sound.play("ui",-12)
	controls_menu(return_to_pause,"pad:"+action)
	return true

# --- Map your controller --------------------------------------------------------------------------
## The controller being mapped, its steps, the answers so far ({standard button: raw binding}).
var map_device: int=-1
var map_steps: Array=[]
var map_index: int=0
var map_answers: Dictionary={}
## Seconds without a press on the current step (10 s skips it), and a short pause after each answer.
var map_idle: float=0.0
var map_ignore: float=0.0
## Where to go when mapping ends: "game", "title", "pause", "controls_title" or "controls_pause".
var map_return: String="game"
var map_prompt: Label
var map_status: Label
var map_list: Label
var lost_label: Label

## Offered when a controller Godot does not know connects. It already plays with a standard
## PS2-adapter layout; mapping it is optional.
## The same for one he has mapped himself, when that layout has no answer to a new button, or has buttons
## on the stick.
func pad_map_offer(id: int,return_to: String) -> void:
	map_device=id
	map_return=return_to
	clear("pad_map_offer")
	dimmer(.9)
	var steps: Array=Controls.steps_to_ask(id)
	var title: String="New controller"
	var words: String="Godot does not know this controller yet, so the standard layout for PS2 adapters is in use: ✕ jump, □ attack, △ heavy, ○ dash, R1 parry, L1 Wind Blade, L2 Dash Slash, R2 Whirlwind, R3 secret art, START pause, SELECT map. If some buttons feel wrong, map them now: the game asks for each one in turn and remembers the answer."
	var yes: String="Map its buttons"
	var no: String="Keep the standard layout"
	if not steps.is_empty():
		no="Leave it as it is"
		if steps.size()==Controls.mapping_steps().size():
			title="This controller's layout looks mixed up"
			words="When it was mapped, buttons ended up on the left stick, so he would jump or cut while he walks. Map it once more: the game asks for each button in turn and remembers the answer."
		else:
			title="New buttons for your controller"
			yes="Map the new buttons"
			words="There are moves that this controller's layout does not know yet: %s. Press each of them once, and the game remembers it. Everything else stays as you mapped it." % ", ".join(steps.map(func(step: Dictionary) -> String: return String(step.prompt).trim_prefix("Press the button for ").capitalize()))
	var card := panel(overlay,Rect2(300,170,680,380),Color("162f40"))
	label(card,Rect2(34,24,612,36),title,28,IVORY)
	label(card,Rect2(34,68,612,26),Controls.pad_name(id),18,AMBER)
	var text := label(card,Rect2(34,108,612,150),words,16,MUTED)
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button(card,Rect2(34,290,300,52),yes,"pad_map_start").grab_focus()
	button(card,Rect2(346,290,300,52),no,"pad_map_keep")

## "Map your controller": asks for each button in turn ("Press the button for JUMP…") and saves
## the answers as the controller's mapping. With `only_new` it asks for what his own mapping lacks, and the
## rest of it stays.
func pad_map_menu(id: int,return_to: String,only_new: bool=false) -> void:
	map_device=id
	map_return=return_to
	map_steps=Controls.mapping_steps()
	map_index=0
	map_answers={}
	if only_new:
		var steps: Array=Controls.steps_to_ask(id)
		if not steps.is_empty() and steps.size()<map_steps.size():
			map_steps=steps
			map_answers=Controls.known_answers(id)
	map_idle=0.0
	map_ignore=.4
	Controls.begin_mapping(id)
	clear("pad_map")
	dimmer(.92)
	var card := panel(overlay,Rect2(260,110,760,500),Color("162f40"))
	label(card,Rect2(34,22,692,36),"Map your controller",28,IVORY)
	label(card,Rect2(34,64,692,24),Controls.pad_name(id),16,AMBER)
	map_prompt=label(card,Rect2(34,120,692,50),"",30,TEAL)
	map_prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	map_status=label(card,Rect2(34,176,692,22),"",14,MUTED)
	map_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	map_list=label(card,Rect2(60,216,640,190),"",14,IVORY)
	map_list.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var help := label(card,Rect2(34,420,692,60),"Space on the keyboard skips a button (a step left alone for 10 seconds is skipped too). Esc cancels and keeps the old layout.",13,MUTED)
	help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_show_map_step()

func _show_map_step() -> void:
	if map_index>=map_steps.size():
		_finish_mapping()
		return
	var step: Dictionary=map_steps[map_index]
	map_prompt.text=step.prompt+"…"
	map_status.text="Step %d of %d" % [map_index+1,map_steps.size()]
	# (Any button will do. But the game calls each by the name it has on a PlayStation pad.)
	if step.kind=="button": map_status.text+="  ·  usually "+Controls.pad_names(step.action)
	var done: Array[String]=[]
	for k in map_index:
		var earlier: Dictionary=map_steps[k]
		var short_name: String=String(earlier.prompt).trim_prefix("Press the button for ").trim_prefix("Press ").trim_prefix("Push the left stick ")
		done.append(("✓ " if map_answers.has(earlier.target) else "– ")+short_name.to_lower())
	map_list.text="   ".join(done)

func _skip_map_step() -> void:
	map_index+=1
	map_idle=0.0
	_show_map_step()

func _capture_mapping(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
		if code==KEY_ESCAPE:
			Controls.cancel_mapping(map_device)
			command.emit("pad_map_cancel")
		elif code==KEY_SPACE:
			_skip_map_step()
		return true
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion): return false
	# Every controller event belongs to the mapping screen while it is open.
	if event.device!=map_device or map_ignore>0 or map_index>=map_steps.size(): return true
	var binding: String=Controls.raw_binding(map_steps[map_index],event)
	if binding.is_empty() or map_answers.values().has(binding): return true
	map_answers[map_steps[map_index].target]=binding
	map_index+=1
	map_idle=0.0
	map_ignore=.25
	Sound.play("ui",-12)
	_show_map_step()
	return true

func _finish_mapping() -> void:
	Controls.save_mapping(map_device,map_answers)
	command.emit("pad_map_done")

## The game pauses here when the controller in the player's hands is unplugged.
func pad_lost_menu(name: String) -> void:
	clear("pad_lost")
	dimmer(.85)
	var card := panel(overlay,Rect2(340,200,600,300),Color("101a29"))
	label(card,Rect2(32,26,536,40),"Controller disconnected",30,Color("e8564a"))
	lost_label=label(card,Rect2(32,84,536,80),"%s was unplugged. Plug it back in to carry on, or continue on the keyboard." % name,17,MUTED)
	lost_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button(card,Rect2(32,206,536,52),"Continue","pad_resume").grab_focus()

## The controller came back while the game waited.
func pad_found(name: String) -> void:
	if mode!="pad_lost" or not is_instance_valid(lost_label): return
	lost_label.text="%s is back. Press %s to carry on." % [name,Controls.button_name(JOY_BUTTON_A)]
	lost_label.add_theme_color_override("font_color",TEAL)

func map_menu(room_id: String,focus: String="resume") -> void:
	clear("map")
	dimmer(.91)
	var card := panel(overlay,Rect2(95,78,1090,564),Color("121d32"))
	label(card,Rect2(38,20,1014,40),"The five lands",32,IVORY)
	label(card,Rect2(38,64,1014,24),"NEXT  ·  "+RoninWorld.objective(Progress),15,TEAL)
	var parade:=label(card,Rect2(538,34,514,24),"NIGHT PARADE  ·  %d of %d lanterns have gone out" % [RoninArts.beaten_count(Progress),RoninArts.PARADE.size()],14,Color("c9a0ff"))
	parade.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_road_map(card,room_id)
	label(card,Rect2(38,426,1014,22),"HERE  ·  "+RoninQuests.open_here(Progress,RoninWorld.room(room_id)),13,TEAL)
	var minis: int=RoninWorld.MINI_BOSSES.filter(func(id: String) -> bool: return Progress.flags.has(id+"_defeated")).size()
	label(card,Rect2(38,450,1014,22),RoninQuests.letter_line(Progress)+"  ·  "+RoninQuests.trial_line(Progress)+"  ·  "+RoninQuests.jizo_line(Progress)+"  ·  "+RoninWorld.scroll_line(Progress)+"  ·  "+RoninWorld.charm_line(Progress)+"  ·  MINI-BOSSES  %d / %d" % [minis,RoninWorld.MINI_BOSSES.size()]+"  ·  SKILLS  "+str(Progress.skills.size())+" / "+str(Progress.SKILL_IDS.size()),13,AMBER)
	var targets: Dictionary={}
	targets["resume"]=button(card,Rect2(38,490,660,44),"Return to the road  [%s]" % Controls.label("map").to_upper(),"resume")
	targets["journal"]=button(card,Rect2(712,490,340,44),"Journal","journal_map")
	targets.get(focus,targets["resume"]).grab_focus()

func _road_map(card: Control,room_id: String) -> Control:
	var map := Control.new()
	map.set_script(load("res://ui/map_view.gd"))
	map.current_room = room_id
	map.position = Vector2(38,98)
	map.size = Vector2(1010,320)
	card.add_child(map)
	return map

## The old roads: from the shrine he has just rested at to any other he knows. Every shrine on the map
## is a button; the line below says what is still open there.
func travel_menu(room_id: String,shrines: Array[String]) -> void:
	clear("travel")
	dimmer(.91)
	var card := panel(overlay,Rect2(95,78,1090,564),Color("121d32"))
	label(card,Rect2(38,20,1014,40),"The old roads",32,IVORY)
	label(card,Rect2(38,64,1014,24),"Every shrine that knows you is a night's walk away. Where to?",15,TEAL)
	var map := _road_map(card,room_id)
	var place := label(card,Rect2(38,426,1014,24),"",17,IVORY)
	var open := label(card,Rect2(38,452,1014,22),"",13,AMBER)
	var stay := button(card,Rect2(38,490,1014,44),"Stay here","resume")
	stay.focus_entered.connect(func() -> void:
		map.picked=""
		map.queue_redraw()
		place.text=RoninWorld.room(room_id).name
		open.text="You are here")
	for id in shrines:
		var data: Dictionary=map.rooms[id]
		var spot := Button.new()
		var frame: Rect2=map.frame_of(id)
		spot.name="Shrine_"+id
		spot.flat=true
		spot.position=map.position+frame.position
		spot.size=frame.size
		focus_box(spot)
		for look in ["normal","hover","pressed"]: spot.add_theme_stylebox_override(look,StyleBoxEmpty.new())
		spot.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		spot.mouse_entered.connect(spot.grab_focus)
		spot.focus_entered.connect(func() -> void:
			map.picked=id
			map.queue_redraw()
			place.text=str(data.name)+"  ·  "+str(RoninWorld.region(data.region).name)
			open.text="You are here" if id==room_id else RoninQuests.open_here(Progress,data).capitalize().substr(0,1)+RoninQuests.open_here(Progress,data).substr(1))
		spot.pressed.connect(func() -> void:
			Sound.play("ui",-14)
			command.emit("travel:"+id))
		card.add_child(spot)
		if id==room_id: spot.grab_focus()
	if not shrines.has(room_id): stay.grab_focus()

func dialog(lines: Array[String]) -> void:
	clear("dialog")
	# A sign read right on arrival must not sit under the region's title card.
	region_card.visible=false
	pages = lines
	page_index = 1
	dialog_title = lines[0]
	var card := panel(overlay,Rect2(200,458,880,220),Color(.065,.09,.15,.98))
	label(card,Rect2(28,20,824,25),dialog_title,16,TEAL)
	dialog_body = label(card,Rect2(28,63,824,109),lines[1],20,IVORY)
	dialog_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Shaping the whole page first stops words jumping between lines as they appear.
	dialog_body.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	dialog_count = label(card,Rect2(28,180,500,24),"",13,MUTED)
	button(card,Rect2(640,166,210,36),"Continue  [%s]" % Controls.label("advance"),"dialog_next").grab_focus()
	button(card,Rect2(445,166,180,36),"Close  [%s]" % Controls.label("back").to_upper(),"resume")
	_update_dialog_count()
	_begin_reveal()

func _begin_reveal() -> void:
	reveal = 0
	dialog_body.visible_characters = 0

func advance_dialog() -> void:
	if is_instance_valid(dialog_body) and dialog_body.visible_characters>=0:
		# The first press finishes the line being written; the next one turns the page.
		dialog_body.visible_characters = -1
		return
	Sound.play("paper_turn",-20)
	page_index += 1
	if page_index >= pages.size():
		command.emit("resume")
	else:
		dialog_body.text = pages[page_index]
		_update_dialog_count()
		_begin_reveal()

func _update_dialog_count() -> void:
	dialog_count.text = "%d / %d" % [page_index,pages.size()-1]

## Painted panels with text (ui/cutscene.gd); "cutscene_done" is sent when they end.
var cutscene_stage: Node2D

func cutscene(panels: Array) -> void:
	clear("cutscene")
	dimmer(.96)
	cutscene_stage=Node2D.new()
	cutscene_stage.set_script(preload("res://ui/cutscene.gd"))
	cutscene_stage.panels=panels
	cutscene_stage.finished.connect(func() -> void: command.emit("cutscene_done"))
	overlay.add_child(cutscene_stage)
	button(overlay,Rect2(790,600,230,40),"Continue  [%s]" % Controls.label("advance"),"cutscene_next").grab_focus()
	button(overlay,Rect2(580,600,194,40),"Skip  [%s]" % Controls.label("back").to_upper(),"cutscene_done")

func advance_cutscene() -> void:
	if is_instance_valid(cutscene_stage): cutscene_stage.advance()

func completion() -> void:
	clear("ending")
	dimmer(.93)
	_story("home",30)
	var way: String=RoninPath.info(Progress.path()).name
	label(overlay,Rect2(180,246,920,28),"THE LAST WARRIOR   ·   THE %s'S PATH" % way.to_upper(),15,TEAL).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label(overlay,Rect2(150,276,980,60),"The letter has come home.",38,IVORY).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var minutes := int(Progress.play_time)/60
	var seconds := int(Progress.play_time)%60
	var minis: int=RoninWorld.MINI_BOSSES.filter(func(id: String) -> bool: return Progress.flags.has(id+"_defeated")).size()
	label(overlay,Rect2(140,352,1000,45),"TIME  %02d:%02d   ·   DEATHS  %d   ·   SCROLLS  %d / %d   ·   %s   ·   MINI-BOSSES  %d / %d" % [minutes,seconds,Progress.deaths,Progress.keepsakes.size(),RoninWorld.SCROLLS.size(),RoninWorld.charm_line(Progress),minis,RoninWorld.MINI_BOSSES.size()],16,AMBER).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var text := "The fires are out. Five lands remember the old ronin who carried one sealed letter through all of them, and laid it where his master first put a sword in his hands."
	if Progress.keepsakes.size()==RoninWorld.SCROLLS.size():
		text += "\nEvery scroll found: the whole story of Lord Kurogane is yours."
	var harder: String=RoninPath.harder(Progress.path())
	if not harder.is_empty(): text += "\nThis was the %s's path. The %s's is harder, and it is waiting." % [way,RoninPath.info(harder).name]
	label(overlay,Rect2(140,382,1000,30),RoninQuests.letter_line(Progress)+"   ·   "+RoninQuests.trial_line(Progress)+"   ·   "+RoninQuests.jizo_line(Progress),16,AMBER).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var message := label(overlay,Rect2(200,428,880,150),text,20,MUTED)
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button(overlay,Rect2(330,612,295,48),"Return to Title","return_title").grab_focus()
	button(overlay,Rect2(655,612,295,48),"New Adventure","new")

func update_hud(hp: int, max_hp: int, ki: float, max_ki: float, dash_ready: bool, room_name: String) -> void:
	health_label.text = "%d / %d" % [hp,max_hp]
	stamp_art.hp=hp
	stamp_art.maximum=max_hp
	stamp_art.ki=ki
	stamp_art.ki_maximum=max_ki
	stamp_art.dash_ready=dash_ready
	stamp_art.skills=Progress.skills
	stamp_art.arts=Progress.arts
	arts_panel.visible=Progress.arts!=["","",""]
	# Extra seals sit closer together; the count follows the last seal.
	health_label.position.x=36.0+max_hp*stamp_art.pitch()+10.0
	tint.low=hp==1
	if room_label.text!=room_name:
		room_label.text = room_name
		_fit_room_panel()

## Makes the plate behind the room's name as wide as the name (in steps, so that the running clock
## of the Boss Rush does not rebuild it all the time).
func _fit_room_panel() -> void:
	var font: Font=room_label.get_theme_font("font")
	var width: float=font.get_string_size(room_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,room_label.get_theme_font_size("font_size")).x
	width=clampf(ceilf((width+32.0)/20.0)*20.0,120.0,432.0)
	if room_panel!=null and room_panel.size.x==width: return
	if room_panel!=null: room_panel.queue_free()
	room_panel=panel(hud,Rect2(1256.0-width,20,width,40),Color(.025,.045,.07,.66))
	hud.move_child(room_panel,status_panel.get_index()+1)

func set_ki_costs(costs: Dictionary) -> void:
	stamp_art.costs=costs

func damage_flash() -> void:
	if Progress.settings.flashes: tint.flash()

## A perfect parry: the whole screen flashes white for a moment (in real time, through the slow
## motion that follows).
func white_flash(strength: float=.55,seconds: float=.18) -> void:
	if not Progress.settings.flashes: return
	if is_instance_valid(white_tween): white_tween.kill()
	white_rect.modulate.a=strength
	white_tween=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	white_tween.set_ignore_time_scale(true)
	white_tween.tween_property(white_rect,"modulate:a",0.0,seconds)

func show_region_card(index: int) -> void:
	banner_left=0
	region_card.show_region(index)

func boss_visible(value: bool) -> void:
	boss_bar.visible=value
	boss_chip.visible=value
	boss_name.visible=value
	boss_stagger.visible=value
	boss_frame.visible=value
	for tick in boss_ticks: tick.visible=value
	if not value:
		boss_card.hide_card()
		kanji.stop()

## Shows the name card and the bottom health bar for a guardian. `thresholds` are the health
## fractions where its later phases begin, marked on the bar. A named foe of the road gets a small
## card, because the fight has already begun, and no stagger meter.
func reveal_boss(profile: BossProfile,thresholds: Array=[],named_foe: bool=false) -> void:
	for tick in boss_ticks: tick.queue_free()
	boss_ticks.clear()
	for fraction in thresholds:
		var tick:=ColorRect.new()
		tick.position=Vector2(380+520*float(fraction)-1,605)
		tick.size=Vector2(2,18)
		tick.color=Color(IVORY,.8)
		tick.mouse_filter=Control.MOUSE_FILTER_IGNORE
		hud.add_child(tick)
		boss_ticks.append(tick)
	boss_visible(true)
	boss_stagger.visible=not named_foe
	boss_name.text=profile.display_name.to_upper()+("  ·  "+profile.title.to_upper() if not profile.title.is_empty() else "")
	# The bar, its frame and the name take the guardian's signature colour and frame style.
	boss_identity=profile.identity if profile.identity!=null else CharacterIdentity.find(profile.id)
	boss_phase=-1
	boss_frame.show_frame(boss_identity)
	set_boss_phase(0)
	var points: int=RoninPath.boss_health(profile.health_points,Progress.path())
	boss_bar.max_value=points
	boss_bar.value=points
	boss_chip.max_value=points
	boss_chip.value=points
	boss_stagger.value=0.0
	# The guardian's card replaces a region card still on screen (a respawn at the arena shrine).
	region_card.visible=false
	boss_card.show_card(profile,named_foe)

## Colours the bar for the guardian's phase (Lord Kurogane: gold, then flame, then demon red).
func set_boss_phase(index: int) -> void:
	if index==boss_phase: return
	boss_phase=index
	var colour: Color=boss_identity.signature_for_phase(index) if boss_identity!=null else Color("c09a82")
	boss_name.add_theme_color_override("font_color",colour.lightened(.25))
	boss_bar.add_theme_stylebox_override("fill",box(colour,3))
	boss_frame.set_phase(index)

## The stagger bar: gold while it fills. Full, it turns white and runs down with the time in which the guardian
## can be launched; then it is empty.
func set_boss_stagger(ratio: float,open: bool) -> void:
	boss_stagger.value=ratio
	stagger_style.bg_color=Color("fff4dc") if open else Color("e9bd80")

func kanji_warning(character: String,seconds: float) -> void:
	kanji.flash(character,seconds)

## The card of a skill he has just learned.
func show_skill(id: String) -> void:
	region_card.visible=false
	skill_card.show_skill(id)

## A line across the screen for a gift. It stands where the card of the region stands.
func skill_banner(title: String, body: String) -> void:
	region_card.visible=false
	banner.text=title
	banner_left=7.0
	toast(body,8)

func toast(text: String, seconds: float = 4) -> void:
	toast_label.text=text
	toast_left=seconds
	toast_label.modulate.a=1

func fade(alpha: float, duration: float = .22) -> void:
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(fade_rect,"modulate:a",alpha,duration)
	await tween.finished

func dimmer(alpha: float) -> void:
	var dim := ColorRect.new()
	dim.size=Vector2(1280,720)
	dim.color=Color(.015,.025,.055,alpha)
	overlay.add_child(dim)

func label(parent: Node, rect: Rect2, text: String, size_value: int, color: Color) -> Label:
	var node := Label.new()
	node.position=rect.position
	node.size=rect.size
	node.text=text
	node.add_theme_font_size_override("font_size",size_value)
	node.add_theme_color_override("font_color",color)
	node.add_theme_color_override("font_shadow_color",Color(0,0,0,.8))
	node.add_theme_constant_override("shadow_offset_y",2)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func panel(parent: Node, rect: Rect2, color: Color) -> Panel:
	var node := Panel.new()
	node.position=rect.position
	node.size=rect.size
	var style:=box(color,8)
	style.border_color=Color("344d5c")
	style.set_border_width_all(1)
	style.shadow_color=Color(0,0,0,.24)
	style.shadow_size=6
	node.add_theme_stylebox_override("panel",style)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	# Small metal corners give the charcoal panels a worn lantern-frame treatment.
	var grain:=Node2D.new()
	grain.set_script(preload("res://ui/paper_grain.gd"))
	grain.dimensions=rect.size
	node.add_child(grain)
	for side in [-1,1]:
		var corner:=Line2D.new()
		var x: float=8 if side<0 else rect.size.x-8
		corner.points=PackedVector2Array([Vector2(x-side*8,5),Vector2(x,5),Vector2(x,12)])
		corner.width=1
		corner.default_color=Color(.57,.63,.57,.45)
		node.add_child(corner)
	return node

func button(parent: Node, rect: Rect2, text: String, action: String) -> Button:
	var node:=Button.new()
	node.position=rect.position
	node.size=rect.size
	node.text=text
	node.add_theme_font_size_override("font_size",18)
	node.add_theme_color_override("font_color",IVORY)
	node.add_theme_color_override("font_hover_color",TEAL)
	node.add_theme_color_override("font_focus_color",TEAL)
	node.add_theme_stylebox_override("normal",box(Color("132332"),5))
	node.add_theme_stylebox_override("hover",box(Color("203b47"),5))
	node.add_theme_stylebox_override("pressed",box(Color("36585e"),5))
	var focus:=StyleBoxFlat.new()
	focus.bg_color=Color.TRANSPARENT
	focus.border_color=TEAL
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(5)
	node.add_theme_stylebox_override("focus",focus)
	node.pressed.connect(func() -> void:
		Sound.play("ui",-14)
		if not action.is_empty(): command.emit(action))
	node.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	parent.add_child(node)
	return node

func box(color: Color, radius: int) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(radius)
	return style
