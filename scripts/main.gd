extends Node2D
## Session orchestration. Actors, room construction and UI each own their own logic.
const PLAYER := preload("res://scenes/player.tscn")
const ROOM := preload("res://scenes/room.tscn")
## Shown after a guardian falls and leaves its skill behind. Keys are filled in by expand().
const SKILL_LESSONS: Dictionary = {
	"air_dash":["SKILL LEARNED · AIR DASH","Press {dash} in the air to dash. Landing, or touching a wall once you can wall jump, refreshes it."],
	"wall_jump":["SKILL LEARNED · WALL JUMP","While falling, hold toward a wall to slide down it. Press {jump} to kick off the wall."],
	"spirit_slash":["SKILL LEARNED · SPIRIT SLASH","Press {skill} to send a crescent of Ki forward. It passes through enemies and costs Ki, which your cuts and parries restore."],
	"double_jump":["SKILL LEARNED · DOUBLE JUMP","Press {jump} again in the air for a second jump. It refreshes when you land or touch a wall."]}
## What the road says when each guardian falls.
const GUARDIAN_FALLEN: Dictionary = {
	"kagemaru":"Kagemaru melts into the bamboo shadows. The road climbs to the Mountain Temple.",
	"tetsu_oni":"The iron ogre falls and the bell tower is quiet. The road down to the Lantern Swamp is open.",
	"chochin":"The Lantern Bride is at peace at last. The Frozen Pass lies beyond the swamp.",
	"yukiko":"Yukiko's armour melts into the snow. Burning Castle waits beyond the pass.",
	"kurogane":"The fire dies on the summit.",
	"jorogumo":"The webs fall slack. Kaede is free.",
	"karasu_tengu":"The tengu bows, and flies off into the clouds.",
	"kappa":"The kappa slips back into its pool, still bowing.",
	"kamaitachi":"The wind dies down in the gorge.",
	"wanyudo":"The burning wheel crumbles into ash."}
## What a mini-boss leaves behind (see Progress.REWARD_FROM_BOSS).
const REWARD_LESSONS: Dictionary = {
	"seal":["SEAL OF ENDURANCE · +1 HEALTH SEAL","Its strength passes to you: one more health seal, already filled."],
	"ki":["SPIRIT VESSEL · +25 KI","Your Ki bar grows. More Iaido Strikes and Spirit Slashes between cuts."]}
@onready var ui = $Interface
@onready var background = $BackgroundLayer/Background
@onready var foreground = $ForegroundLayer/Foreground
var player: CharacterBody2D
var room: Node2D
var room_id: String = RoninWorld.START_ROOM
var playing: bool = false
var busy: bool = false
var transition_cooldown: float = 0
var shake: float = 0
## A short push of the camera that settles back: toward a landed cut, away from a blow taken.
var kick := Vector2.ZERO
## Real seconds of hit-stop left; Engine.time_scale stays low until it runs out.
var stop_left: float = 0
## The time scale this frame's delta was computed with (set at the end of the previous frame).
var frame_scale: float = 1
var ending_clock: float = -1
var gate_notice: bool = false
## Where the letter is laid at the end of the road.
var beacon_position := Vector2(1100,640)
var quitting: bool = false
var touched_terminal: Node2D
var retry_room: String = ""
var retry_streak: int = 0
## Region of the previous room; a change shows the region's title card.
var last_region: int = -1
## The intro's camera pan toward a guardian and back.
var camera_tween: Tween
const CAMERA_HOME := Vector2(0,-140)
## Guardians whose pre-fight words were already heard this session (not repeated on a retry).
var heard_dialogue: Array[String] = []

func _ready() -> void:
	get_tree().auto_accept_quit=false
	ui.command.connect(_on_command)
	Progress.save_failed.connect(func(message: String) -> void: ui.toast(message,8))
	Progress.changed.connect(_sync_health)
	Controls.pad_connected.connect(_on_pad_connected)
	Controls.pad_disconnected.connect(_on_pad_disconnected)
	Controls.pad_needs_mapping.connect(_on_pad_needs_mapping)
	show_title()
	# A controller plugged in before the game opened and unknown to Godot is offered on the title.
	for id in Controls.waiting_for_mapping: _on_pad_needs_mapping.call_deferred(id)
	if OS.get_cmdline_user_args().has("--qa-smoke"):
		var verifier:=Node.new()
		verifier.set_script(load("res://scripts/build_verifier.gd"))
		add_child(verifier)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()

func show_title() -> void:
	get_tree().paused = false
	_clear_hit_stop()
	end_boss_rush()
	Progress.in_adventure = false
	playing = false
	busy = false
	ending_clock = -1
	last_region = -1
	if is_instance_valid(room):
		remove_child(room)
		room.queue_free()
	room = null
	player = null
	background.region = 0
	background.view_kind = "open"
	background.lit = 0
	background.dim = 0
	background.scroll = Vector2(640,450)
	foreground.region = 0
	foreground.view_kind = "open"
	foreground.wind = 0
	ui.boss_visible(false)
	ui.title()
	Sound.music("bamboo")
	Sound.ambience("forest",-33)

func _on_command(action: String) -> void:
	match action:
		"new":
			if FileAccess.file_exists(Progress.save_path): ui.confirm_new()
			else: begin_new()
		"new_confirm": begin_new()
		"continue":
			if Progress.load_game():
				await begin_session(Progress.checkpoint_room,Progress.checkpoint_position)
			else:
				ui.title()
				ui.toast("The save could not be read. You can begin a new journey.",8)
		"intro_done":
			resume()
			ui.toast("Carry the letter to Burning Castle. The road begins in the Bamboo Forest.",7)
		"pause":
			if playing and not busy and ending_clock<0:
				_clear_hit_stop()
				get_tree().paused=true
				ui.pause_menu(rush_status())
		"resume": resume()
		"map":
			if playing and not busy and ending_clock<0:
				_clear_hit_stop()
				get_tree().paused=true
				ui.map_menu(room_id)
		"settings_title": ui.settings_menu(false)
		"settings_pause": ui.settings_menu(true)
		"controls_title": ui.controls_menu(false)
		"controls_pause": ui.controls_menu(true)
		"back_title": show_title()
		"back_pause": ui.pause_menu(rush_status())
		"reset_keys":
			Controls.reset_bindings()
			ui.controls_menu(ui.return_to_pause)
		"skin_next":
			# The pause menu's Look button: the next unlocked look, worn at once.
			Progress.next_skin()
			apply_look()
			ui.pause_menu(rush_status(),"skin")
		"pad_map_open":
			ui.pad_map_menu(Controls.active_pad(),"controls_pause" if ui.return_to_pause else "controls_title")
		"pad_map_start": ui.pad_map_menu(ui.map_device,ui.map_return)
		"pad_map_keep":
			Controls.waiting_for_mapping.erase(ui.map_device)
			_leave_pad_map("The standard layout stays. You can map this controller any time from Controls.")
		"pad_map_done": _leave_pad_map("Controller mapped. Its buttons now follow the PlayStation layout.")
		"pad_map_cancel": _leave_pad_map("Mapping cancelled. The previous layout is back.")
		"pad_resume":
			if playing and ui.mode=="pad_lost": resume()
		"retry": retry_from_shrine()
		"boss_rush": await begin_boss_rush()
		"rush_quit": show_title()
		"dialog_next": ui.advance_dialog()
		"cutscene_next": ui.advance_cutscene()
		"cutscene_done":
			if ui.mode=="cutscene":
				resume()
				ui.toast("Walk on into the dawn, and lay the letter beneath the cherry tree.",7)
		"return_title":
			Progress.save_game()
			show_title()
		"quit":
			quit_game()

func quit_game() -> void:
	if quitting:
		return
	quitting=true
	if playing: Progress.save_game()
	Sound.release_audio()
	# Two music players may be mid cross-fade; give the audio thread time to release both.
	await get_tree().create_timer(.2,true,false,true).timeout
	get_tree().quit()

func begin_new() -> void:
	Progress.new_adventure()
	await begin_session(RoninWorld.START_ROOM,RoninWorld.START_POSITION)
	get_tree().paused=true
	ui.intro()

func begin_session(id: String, at: Vector2) -> void:
	get_tree().paused=false
	if is_instance_valid(room):
		remove_child(room)
		room.queue_free()
	room=null
	last_region=-1
	player=PLAYER.instantiate()
	player.died.connect(_on_player_died)
	player.hit_confirmed.connect(_on_hit_confirmed)
	player.hit_stop.connect(_hit_stop)
	player.parried.connect(_on_player_parried)
	player.damaged.connect(_on_player_damaged)
	player.jumped.connect(func() -> void: room.fx.dust(player.position,0,3,.7))
	player.dashed.connect(_on_player_dashed)
	player.scuffed.connect(func(direction: float,strength: float) -> void: room.fx.dust(player.position,-direction,2+int(strength*3.0),strength*.9))
	player.landed.connect(_on_player_landed)
	player.ki_short.connect(func() -> void: ui.stamp_art.deny())
	ui.set_ki_costs(player.heavy_ki_cost,player.skill_ki_cost)
	# Looks earned by a loaded journey are remembered (the chosen one is worn once he is placed).
	Progress.check_skin_unlocks()
	playing=true
	Progress.in_adventure=true
	retry_room=""
	retry_streak=0
	heard_dialogue.clear()
	ui.dismiss()
	await load_room(id,at)
	player.health.configure(Progress.max_health())
	player.max_ki=Progress.max_ki()
	player.reset_player_state()
	apply_look()
	if Progress.completed and not Progress.rush:
		ui.toast("The road is quiet now. The letter rests beneath the cherry tree.",7)

## Where "Map your controller" returns to, with a word about what happened.
func _leave_pad_map(message: String) -> void:
	match ui.map_return:
		"game":
			if playing: resume()
			else: ui.title()
		"title": ui.title()
		"pause": ui.pause_menu(rush_status())
		"controls_title": ui.controls_menu(false,"map")
		"controls_pause": ui.controls_menu(true,"map")
	ui.toast(message,5)

func _on_pad_connected(_id: int,name: String,known: bool) -> void:
	if ui.mode=="pad_lost":
		ui.pad_found(name)
		return
	ui.toast("Controller connected: %s%s" % [name,"" if known else "  ·  standard layout until it is mapped"],5)

## Only the controller in the player's hands matters: unplugging it mid-game pauses with a
## notice; a spare controller leaving just says so.
func _on_pad_disconnected(id: int,name: String) -> void:
	var in_hands: bool=Controls.gamepad and id==Controls.device
	if in_hands and playing and not busy and ui.mode=="none" and ending_clock<0:
		_clear_hit_stop()
		if is_instance_valid(player): player.cancel_actions(false)
		get_tree().paused=true
		ui.pad_lost_menu(name)
	else:
		ui.toast("Controller disconnected: %s" % name,5)

## A controller Godot does not know: offer to map it (play pauses first).
func _on_pad_needs_mapping(id: int) -> void:
	if ui.mode in ["pad_map","pad_map_offer"] or not Controls.pads.has(id): return
	if playing and not busy and ui.mode=="none" and ending_clock<0:
		_clear_hit_stop()
		if is_instance_valid(player): player.cancel_actions(false)
		get_tree().paused=true
		ui.pad_map_offer(id,"game")
	elif not playing and ui.mode=="title":
		ui.pad_map_offer(id,"title")
	else:
		ui.toast("New controller: %s. If its buttons feel wrong, map it from Controls." % Controls.pad_name(id),7)

## Puts the chosen look on the ronin, his effects and his health seals.
func apply_look() -> void:
	var look: CharacterIdentity=CharacterIdentity.find(Progress.current_skin())
	if is_instance_valid(player): player.visual.apply_identity(look)
	ui.stamp_art.use_identity(look if look!=null else CharacterIdentity.find("ronin"))

func resume() -> void:
	if not playing or busy:
		return
	get_tree().paused=false
	# The press that closed a menu or conversation must not also jump, dash or swing.
	if is_instance_valid(player): player.action_block=.1
	ui.dismiss()

func _sync_health() -> void:
	# The relaxed route can be switched while paused, and mini-bosses add seals and Ki; the
	# ronin's maximums follow at once.
	if not playing or not is_instance_valid(player) or player.health==null or player.health.dead: return
	player.max_ki=Progress.max_ki()
	var wanted: int=Progress.max_health()
	if player.health.maximum==wanted: return
	var gained: int=maxi(0,wanted-player.health.maximum)
	player.health.maximum=wanted
	player.health.current=clampi(player.health.current+gained,1,wanted)
	player.health.changed.emit(player.health.current,wanted)

func load_room(id: String, at: Vector2) -> void:
	busy=true
	player.locked=true
	player.cancel_actions(true)
	# A locked ronin cannot be struck while the screen fades; a hit here used to leave a
	# defeated ronin in the next room with no retry.
	if player.health!=null: player.health.immune_left=maxf(player.health.immune_left,1.2)
	await ui.fade(1,.16)
	if is_instance_valid(player.get_parent()):
		player.get_parent().remove_child(player)
	if is_instance_valid(room):
		remove_child(room)
		room.queue_free()
	room=ROOM.instantiate()
	room.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(room)
	room.build(id)
	room.add_child(player)
	room_id=id
	room.boss_started.connect(_on_boss_started)
	room.boss_won.connect(_on_boss_won)
	if is_instance_valid(camera_tween): camera_tween.kill()
	player.camera.position=CAMERA_HOME
	background.dim=0
	room.announcement.connect(func(text: String) -> void: ui.toast(text,2.6))
	room.impact.connect(func(strength: float) -> void: shake=maxf(shake,strength); Controls.rumble(.3,.5,.12))
	room.tremor.connect(func(strength: float) -> void: shake=maxf(shake,strength))
	player.position=room.safe_spawn(at)
	player.safe_position=player.position
	player.reset_motion()
	player.health.immune_left=maxf(player.health.immune_left,.6)
	player.camera.limit_right=int(room.room_size.x)
	player.camera.limit_bottom=int(room.room_size.y)
	player.camera.reset_smoothing()
	Progress.visit(id)
	var region: int=room.data.region
	var view: String=room.data.get("view","open")
	background.region=region
	background.view_kind=view
	background.seed_value=id.hash()%29
	background.lit=0.55 if Progress.completed else 0
	foreground.region=region
	foreground.view_kind=view
	foreground.wind=0
	for item in room.objects:
		if item.kind=="memorial": beacon_position=item.position
	ui.boss_visible(false)
	var palette: Dictionary=RoninWorld.region(region)
	Sound.music("dawn" if view=="dawn" else palette.music)
	Sound.ambience(palette.ambience,-31 if view=="interior" else -27)
	transition_cooldown=.8
	gate_notice=false
	touched_terminal=null
	await get_tree().process_frame
	await get_tree().process_frame
	player.camera.reset_smoothing()
	await ui.fade(0,.22)
	# A new region gets its painted title card; any other room just names itself.
	if region!=last_region and view!="interior":
		ui.show_region_card(region)
	else:
		ui.toast(room.data.name,3)
	last_region=region
	player.locked=player.health.dead
	busy=false

func _process(delta: float) -> void:
	if stop_left>0:
		# Delta was scaled by the time scale in force when this frame began; dividing by that
		# scale (not one a hit set mid-frame) restores real seconds.
		stop_left-=delta/maxf(frame_scale,.001)
		if stop_left<=0: _clear_hit_stop()
	frame_scale=Engine.time_scale
	if not playing or not is_instance_valid(player) or not is_instance_valid(player.camera):
		return
	background.scroll=player.camera.get_screen_center_position()
	foreground.scroll=background.scroll.x
	foreground.scroll_y=background.scroll.y
	if is_instance_valid(room):
		foreground.wind=room.wind_at(player.position+Vector2(0,-20))
		# The Bride's darkness also falls over the painted sky behind the pier.
		background.dim=move_toward(background.dim,.85 if room.darkness!=null else 0.0,delta*1.5)
	if ending_clock>=0:
		ending_clock+=delta
		background.lit=minf(1,ending_clock/4)
		player.position.x=move_toward(player.position.x,beacon_position.x-70,delta*100)
		player.visual.delivery_pose=true
		if ending_clock>2.0:
			for object in room.objects:
				if object.kind=="memorial": object.awakening=true
		queue_redraw()
		if ending_clock>5.0:
			ending_clock=-1
			Progress.finish()
			Progress.check_skin_unlocks()
			get_tree().paused=true
			ui.completion()
		return
	if get_tree().paused or busy:
		return
	transition_cooldown=maxf(0,transition_cooldown-delta)
	shake=move_toward(shake,0,delta*24)
	kick=kick.lerp(Vector2.ZERO,minf(1.0,delta*14.0))
	player.camera.offset=Vector2(sin(Time.get_ticks_msec()*.13),cos(Time.get_ticks_msec()*.17))*shake+kick if Progress.settings.shake else Vector2.ZERO
	if rush_active: rush_time+=delta
	ui.update_hud(player.health.current,player.health.maximum,player.ki,player.max_ki,player.dash_cooldown_left<=0,rush_status() if rush_active else room.data.name)
	if is_instance_valid(room.boss) and room.encounter and not room.boss.health.dead:
		ui.boss_bar.max_value=room.boss.health.maximum
		ui.boss_bar.value=room.boss.health.current
		ui.set_boss_stagger(room.boss.stagger_ratio(),room.boss.state=="staggered")
		ui.set_boss_phase(room.boss.phase)
	var terminal=room.checkpoint_near(player.position) if player.is_on_floor() and not player.health.dead and not rush_active else null
	if terminal!=null and terminal!=touched_terminal: _reach_terminal(terminal)
	touched_terminal=terminal
	var object=room.nearest_object(player.position)
	ui.prompt_label.text=object.prompt() if object!=null else ""
	if transition_cooldown<=0 and not player.health.dead:
		_check_room_exit()

func _reach_terminal(terminal: Node2D) -> void:
	# Walking past a shrine is enough to keep your place and move the retry point.
	# Resting (the interact button) still restores health on the standard route.
	var at: Vector2=terminal.position-Vector2(0,40)
	var rested: bool=Progress.settings.assist and player.health.current<player.health.maximum
	if rested: player.health.restore()
	var known: bool=Progress.checkpoints.has(room_id) and Progress.checkpoint_room==room_id and Progress.checkpoint_position.distance_to(at)<1
	if known:
		if rested: room.fx.note(terminal.position+Vector2(0,-128),"RESTED",Color("a2ebd6"))
		return
	Progress.activate_checkpoint(room_id,at)
	terminal.pulse=1.0
	room.fx.ring(terminal.position+Vector2(0,-45),Color("f0c98a"),66,.6)
	room.fx.note(terminal.position+Vector2(0,-128),"SHRINE KEPT")
	Sound.play("shrine",-15)
	ui.toast("The shrine will keep your place."+(" Health restored." if rested else " Press %s here to rest and restore health." % Controls.label("interact")),5)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and playing and not get_tree().paused and not busy and ending_clock<0 and not player.health.dead:
		var object=room.nearest_object(player.position)
		if object!=null:
			interact(object)

func _check_room_exit() -> void:
	# The boss rush moves between arenas by itself; the road's exits stay closed.
	if rush_active: return
	var direction:=Input.get_axis("move_left","move_right")
	var rooms: Dictionary=RoninWorld.all_rooms()
	if player.position.x<40 and direction<0 and not room.data.left.is_empty():
		if absf(player.position.y-float(room.data.get("exit_left_y",640.0)))>105: return
		var target: String=room.data.left
		load_room(target,RoninWorld.entry_point(rooms[target],false))
	elif player.position.x>room.room_size.x-40 and direction>0 and not room.data.right.is_empty():
		if absf(player.position.y-float(room.data.get("exit_right_y",640.0)))>105: return
		if room.exit_locked(): return
		var target: String=room.data.right
		load_room(target,RoninWorld.entry_point(rooms[target],true))

func _on_boss_started() -> void:
	# Pre-fight words (Kurogane), then the name card and a camera pan to the guardian.
	var boss=room.boss
	Sound.music("boss")
	ui.region_card.visible=false
	if boss.has_signal("telegraph_kanji"): boss.telegraph_kanji.connect(ui.kanji_warning)
	boss.staggered.connect(func() -> void: shake=maxf(shake,5.0); Controls.rumble(.5,.6,.2))
	boss.phase_changed.connect(func(_index: int) -> void: shake=maxf(shake,6.0))
	if not boss.pre_dialogue.is_empty() and not heard_dialogue.has(boss.profile.id):
		heard_dialogue.append(boss.profile.id)
		speak(boss.pre_dialogue)
		while playing and is_instance_valid(boss) and get_tree().paused:
			await get_tree().process_frame
	if not playing or not is_instance_valid(boss) or boss.health.dead: return
	ui.reveal_boss(boss.profile,boss.phase_thresholds)
	if is_instance_valid(camera_tween): camera_tween.kill()
	var reach: float=clampf(boss.position.x-player.position.x,-900,900)
	camera_tween=create_tween()
	camera_tween.tween_property(player.camera,"position",CAMERA_HOME+Vector2(reach,0),.7).set_trans(Tween.TRANS_SINE)
	camera_tween.tween_interval(maxf(.2,boss.profile.intro_seconds-1.5))
	camera_tween.tween_property(player.camera,"position",CAMERA_HOME,.6).set_trans(Tween.TRANS_SINE)

func _on_boss_won() -> void:
	ui.boss_visible(false)
	retry_streak=0
	shake=maxf(shake,7)
	Controls.rumble(.6,.9,.4)
	var boss_id: String=room.data.boss_id
	var fallen: String=GUARDIAN_FALLEN.get(boss_id,"The road is open.")
	# A guardian can also earn the ronin a new look for the pause menu.
	for id in Progress.check_skin_unlocks():
		var look: CharacterIdentity=CharacterIdentity.find(id)
		if look!=null: fallen+="  New look: %s (pause menu)." % look.display_name
	if not rush_active: ui.toast(fallen,7)
	var lesson_room: String=room_id
	# The reward: a spirit flame rises from the fallen guardian and flies into the ronin.
	if is_instance_valid(room.boss):
		room.fx.orb(room.boss.position+room.boss.profile.body_center,player.position+Vector2(0,-30),room.boss.profile.accent,1.6)
	if rush_active:
		_rush_next(lesson_room)
		return
	if boss_id=="kurogane":
		# The ending: the demon burns away, then the panels tell what passes between them.
		await get_tree().create_timer(3.4,false).timeout
		if playing and not busy and room_id==lesson_room and is_instance_valid(player) and not player.health.dead:
			ending_cutscene()
		return
	var reward: String=Progress.REWARD_FROM_BOSS.get(boss_id,"")
	if not reward.is_empty():
		# A mini-boss's gift (an extra seal or a larger Ki bar) is already applied; announce it.
		await get_tree().create_timer(1.8,false).timeout
		if playing and not busy and room_id==lesson_room and is_instance_valid(player) and not player.health.dead:
			Sound.play("awaken")
			room.fx.ring(player.position+Vector2(0,-40),Color("f2c66d"),80,.6)
			ui.skill_banner(REWARD_LESSONS[reward][0],REWARD_LESSONS[reward][1])
		return
	# Each guardian leaves a skill behind; teach it once the defeat has played out.
	var skill: String=Progress.SKILL_FROM_BOSS.get(boss_id,"")
	if skill.is_empty() or not SKILL_LESSONS.has(skill): return
	await get_tree().create_timer(1.8,false).timeout
	if playing and not busy and room_id==lesson_room and is_instance_valid(player) and not player.health.dead:
		# A banner rather than a dialog: the game keeps running while the skill is explained.
		Sound.play("awaken")
		room.fx.ring(player.position+Vector2(0,-40),Color("f2c66d"),80,.6)
		ui.skill_banner(SKILL_LESSONS[skill][0],Controls.expand(SKILL_LESSONS[skill][1]))

func speak(lines: Array[String]) -> void:
	player.cancel_actions(false)
	_clear_hit_stop()
	get_tree().paused=true
	# Notices name keys or pad buttons to match the device in the player's hands.
	var spoken: Array[String]=[]
	for line: String in lines: spoken.append(Controls.expand(line))
	ui.dialog(spoken)

func interact(object: Node2D) -> void:
	match object.kind:
		"checkpoint":
			player.health.restore()
			Progress.activate_checkpoint(room_id,object.position-Vector2(0,40))
			object.pulse=1.0
			room.fx.ring(object.position+Vector2(0,-45),Color("f0c98a"),66,.6)
			room.fx.note(object.position+Vector2(0,-128),"RESTED",Color("a2ebd6"))
			Sound.play("shrine")
			ui.toast("You rest at the shrine. Health restored; your place is kept.",4)
		"sign": speak(RoninWorld.text(object.id))
		# Side-area characters say something new once their mini-boss has fallen.
		"npc": speak(RoninWorld.text(RoninWorld.npc_line(object.id,Progress)))
		"charm":
			if RoninWorld.CHARMS.has(object.id) and not Progress.flags.has(object.id):
				Progress.set_flag(object.id)
				Sound.play("pickup")
				room.fx.ring(object.position+Vector2(0,-14),Color("f2c66d"),54,.5)
				room.fx.burst(object.position+Vector2(0,-14),Color("ffe9a8"),10,120)
				var lines: Array[String]=RoninWorld.text(object.id)
				lines.append("%s found. Each cut that lands now gives %d Ki." % [RoninWorld.charm_line(Progress).capitalize(),int(player.ki_per_hit)+Progress.charms()])
				speak(lines)
		"collectible":
			if Progress.collect(object.id):
				Sound.play("pickup")
				room.fx.ring(object.position,Color("edd391"),54,.5)
				room.fx.paper(object.position,4)
				var lines: Array[String]=RoninWorld.text(object.id)
				lines.append("%s found. Every scroll tells more of Lord Kurogane's story." % RoninWorld.scroll_line(Progress).capitalize())
				speak(lines)
		"door":
			# Passages off the left/right road: the dojo, and the five side areas.
			var door: Array=RoninWorld.DOORS.get(object.id,[])
			if not door.is_empty(): load_room(str(door[0]),door[1])
		"memorial":
			# The dawn can only be reached past the keep summit, whose exit stays locked while
			# its master stands, so arriving here is enough.
			begin_ending()

func _on_player_damaged() -> void:
	shake=6
	if is_instance_valid(player): kick+=Vector2(signf(player.velocity.x)*5.0,-2.0)
	ui.damage_flash()
	Controls.rumble(.5,.7,.22)
	if is_instance_valid(room):
		room.fx.burst(player.position+Vector2(0,-24),Color("f0a08c"),7,150)
		# A guardian whose blow lands answers with its taunt.
		if is_instance_valid(room.boss) and room.encounter and not room.boss.health.dead: room.boss.taunt()

func _on_player_dashed() -> void:
	room.fx.dust(player.position+Vector2(0,-4),player.facing,5)
	# The camera is thrown a little the way he goes.
	kick+=player.dash_direction()*4.0
	Controls.rumble(.12,.2,.07)

func _on_player_landed(_speed: float) -> void:
	# The further he fell, the more it shakes loose; only a long fall reaches the camera and hands.
	var fallen: float=player.fall_height
	room.fx.dust(player.position,0,4 if fallen<90 else 7 if not player.fell_far() else 11,clampf(.6+fallen/200.0,.6,1.6))
	Sound.play("step",-12)
	if player.fell_far():
		kick+=Vector2(0,6)
		Sound.play("stone_land",-20)
		Controls.rumble(.3,.2,.1)

func _on_player_died() -> void:
	if busy:
		return
	busy=true
	# A fall during a parry's slow motion must not leave the world slowed.
	_clear_hit_stop()
	ui.update_hud(0,player.health.maximum,player.ki,player.max_ki,false,rush_status() if rush_active else room.data.name)
	Progress.record_death()
	if rush_active: rush_falls+=1
	retry_streak=retry_streak+1 if retry_room==room_id else 1
	retry_room=room_id
	room.clear_boss_dangers()
	room.abort_enemies()
	if is_instance_valid(room.boss) and not room.boss.health.dead:
		room.boss.abort_encounter()
		# The guardian stands over the fallen ronin and taunts him.
		room.boss.taunt()
	ui.prompt_label.text=""
	ui.boss_visible(false)
	await get_tree().create_timer(.9,false).timeout
	if not playing: return
	# The world holds still under the death screen; the player chooses when to rise again.
	get_tree().paused=true
	ui.death_screen(rush_active)

## "Retry from shrine" on the death screen (in the boss rush: the same guardian again).
func retry_from_shrine() -> void:
	if not playing or ui.mode!="death": return
	ui.dismiss()
	_clear_hit_stop()
	var target_room: String=RUSH_ARENAS[rush_index] if rush_active else Progress.checkpoint_room
	var target_at: Vector2=RUSH_START if rush_active else Progress.checkpoint_position
	# Revive the ronin BEFORE the room is rebuilt. Enemies created by load_room() start thinking
	# during its fade; a ronin still marked dead then made each of them stand down for good
	# (frozen, hurtbox off), so after a retry no cut could hurt them.
	player.reset_player_state()
	get_tree().paused=false
	await load_room(target_room,target_at)
	player.reset_player_state(target_at)
	if rush_active:
		ui.toast("Again. The guardian waits.",3)
		return
	# Three losses in one place is the moment to mention the gentler option, once per three.
	if retry_streak%3==0 and not Progress.settings.assist:
		ui.toast("A tough stretch. Settings offers a relaxed route with three extra health seals.",8)
	else:
		ui.toast("Back at the shrine. The letter and everything you earned are safe.",4)

# --- Boss rush ---------------------------------------------------------------------------------
## The bonus mode: the five guardians back to back, opened once the letter has been delivered.
## Nothing is saved during the rush; the story progress is restored when it ends.
const RUSH_ARENAS: Array[String]=["kagemaru_arena","tetsu_arena","chochin_arena","yukiko_arena","kurogane_arena"]
const RUSH_START:=Vector2(530,600)
## Health seals restored between two duels of the rush.
const RUSH_HEAL: int=2
var rush_active: bool=false
var rush_index: int=0
var rush_time: float=0.0
var rush_falls: int=0
var rush_backup: Dictionary={}

func begin_boss_rush() -> void:
	if not Progress.rush_unlocked(): return
	end_boss_rush()
	rush_backup=Progress.payload().duplicate(true)
	Progress.rush=true
	Progress.flags.clear()
	Progress.skills.assign(Progress.SKILL_IDS)
	rush_active=true
	rush_index=0
	rush_time=0.0
	rush_falls=0
	await begin_session(RUSH_ARENAS[0],RUSH_START)
	# Kurogane's words belong to the journey, not the rush.
	heard_dialogue.assign(RoninWorld.GUARDIANS)
	ui.toast("BOSS RUSH. Five guardians, back to back. %d seals return after each duel." % RUSH_HEAL,6)

func _rush_next(from_room: String) -> void:
	ui.toast(str(room.boss.profile.display_name)+" falls." if is_instance_valid(room.boss) else "The guardian falls.",3)
	await get_tree().create_timer(2.6,false).timeout
	if not rush_active or not playing or busy or room_id!=from_room or player.health.dead: return
	rush_index+=1
	if rush_index>=RUSH_ARENAS.size():
		_rush_finished()
		return
	var seals: int=mini(player.health.maximum,player.health.current+RUSH_HEAL)
	await load_room(RUSH_ARENAS[rush_index],RUSH_START)
	player.health.current=seals
	player.health.changed.emit(seals,player.health.maximum)
	ui.toast("Guardian %d of %d" % [rush_index+1,RUSH_ARENAS.size()],2.5)

func _rush_finished() -> void:
	var best: float=float(Progress.settings.get("rush_best",0.0))
	var record: bool=best<=0.0 or rush_time<best
	if record:
		Progress.set_setting("rush_best",rush_time)
		best=rush_time
	_clear_hit_stop()
	get_tree().paused=true
	ui.rush_results(rush_time,best,record,rush_falls)

func end_boss_rush() -> void:
	if not rush_active and not Progress.rush: return
	rush_active=false
	Progress.rush=false
	if not rush_backup.is_empty(): Progress.apply(rush_backup)
	rush_backup={}

func rush_status() -> String:
	if not rush_active: return ""
	return "BOSS RUSH  ·  %d / %d  ·  %s" % [mini(rush_index+1,RUSH_ARENAS.size()),RUSH_ARENAS.size(),ui.rush_clock(rush_time)]

func _on_hit_confirmed() -> void:
	shake=maxf(shake,2.5)
	# The camera leans into a cut that lands, giving it weight.
	if is_instance_valid(player): kick+=Vector2(player.facing*4.0,0)
	Controls.rumble(.25,.1,.07)

func _on_player_parried(at: Vector2) -> void:
	shake=maxf(shake,4.0)
	if is_instance_valid(player): kick+=Vector2(-player.facing*3.0,-1.0)
	Controls.rumble(.4,.7,.12)
	# A perfect parry: the screen flashes white (the petals come from the ronin's effects).
	ui.white_flash()
	if is_instance_valid(room): room.fx.ring(at,Color("fff1c2"),46,.3)

func _hit_stop(seconds: float, scale: float) -> void:
	# Freeze-frame on impact (40-80 ms) or the parry's slow motion. Overlapping requests keep
	# the longer duration and the slower scale.
	if not playing: return
	Engine.time_scale=minf(Engine.time_scale,scale) if stop_left>0 else scale
	stop_left=maxf(stop_left,seconds)

func _clear_hit_stop() -> void:
	stop_left=0
	Engine.time_scale=1

## What passes between master and student once the demon is gone: [illustration, text].
const ENDING_PANELS: Array = [
	["ember","The demon's fire gutters out. In the ashes kneels an old man in broken armour."],
	["letter","\"You carried it... all this way.\" With shaking hands he breaks the seal and reads his own words: Bring this back to me, if I ever forget who I am."],
	["remember","\"I remember now. The cherry tree. A boy with a wooden sword.\" His voice is his own again."],
	["dawn","\"Lay it beneath the tree, where we began. Let the delivery be done.\" Lord Kurogane closes his eyes, at peace, as dawn breaks over five lands."]]

func ending_cutscene() -> void:
	player.cancel_actions(true)
	_clear_hit_stop()
	get_tree().paused=true
	ui.cutscene(ENDING_PANELS)

func begin_ending() -> void:
	player.cancel_actions(true)
	player.locked=true
	player.velocity=Vector2.ZERO
	Progress.in_adventure=false
	ui.dismiss()
	ui.toast("The letter is home. A delivery is a promise kept.",8)
	Sound.play("beacon")
	ending_clock=0
	player.facing=1

func _draw() -> void:
	if ending_clock>=.5 and ending_clock<3.0 and is_instance_valid(player):
		# The sealed letter leaves the ronin's hand and settles at the roots of the tree.
		var weight:=smoothstep(.5,2.6,ending_clock)
		var at: Vector2=(player.position+Vector2(20,-36)).lerp(beacon_position+Vector2(0,-24),weight)
		DeliveryArt.glow(self,at,Color("ffe3c0"),70,.22)
		draw_rect(Rect2(at-Vector2(12,7),Vector2(24,14)),Color("efe2c0"))
		draw_rect(Rect2(at-Vector2(2,7),Vector2(4,14)),Color("c4392e"))
