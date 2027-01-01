extends Node2D
## Session orchestration. Actors, room construction and UI each own their own logic.
const PLAYER := preload("res://scenes/player.tscn")
const ROOM := preload("res://scenes/room.tscn")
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
	"wanyudo":"The burning wheel crumbles into ash.",
	"kage":"The water lies still again.",
	"bunbuku":"The kettle cools down. Somewhere a monk will find it, and make tea.",
	"okon":"Nine fires go out, one after the other. The last one winks.",
	"raitaro":"The cloud drifts away without him. His father is waiting.",
	"omukade":"A hundred legs stop, one by one. It takes a while.",
	"umibozu":"The sea is only a sea again. You can see the ground.",
	"oroku":"The inn is quiet now. It really is.",
	"iwao":"The ape sits down in the snow and lets you pass.",
	"mochizuki":"Somebody is in the moon again.",
	"gashadokuro":"The bones lie down. You stay until the last one is still.",
	"nurarihyon":"The last lantern is out. The parade goes home before the sun comes up."}
## What a mini-boss leaves behind (see Progress.REWARD_FROM_BOSS).
const REWARD_LESSONS: Dictionary = {
	"seal":["SEAL OF ENDURANCE · +1 HEALTH SEAL","Its strength passes to you: one more health seal, already filled."],
	"ki":["SPIRIT VESSEL · +25 SPIRIT","Your Spirit bar grows. More techniques between your cuts."]}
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
## The upper limit of the view (px), see _hold_view().
var view_top: float = 0.0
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
## The path picked for a new journey; it counts from the moment that journey begins.
var chosen_path: String = ""
var retry_room: String = ""
var retry_streak: int = 0
## Region of the previous room; a change shows the region's title card.
var last_region: int = -1
## The intro's camera pan toward a guardian and back.
var camera_tween: Tween
const CAMERA_HOME := Vector2(0,-140)
## In a duel the view keeps to the ground: the floor stays this far down the screen (px), as when he
## stands on it. So both fighters are always in sight, and the health bar lies in the earth below them.
## Only somebody who climbs this near to the upper edge pulls the view up with him.
const DUEL_FLOOR: float=500.0
const DUEL_HEADROOM: float=130.0
## How fast the view settles there, and lets go again (px/s).
const DUEL_VIEW_SPEED: float=420.0
## Guardians whose pre-fight words were already heard this session (not repeated on a retry).
var heard_dialogue: Array[String] = []
## What happens when the conversation on screen is closed (a gift changes hands).
var after_words: Callable
## The shrine he has just rested at: from there he can walk the old roads (see _roads_open()).
var rested_at: Node2D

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
	after_words=Callable()
	ui.title()
	Sound.music("bamboo")
	Sound.ambience("forest",-33)

func _on_command(action: String) -> void:
	if action.begins_with("travel:"):
		travel(action.trim_prefix("travel:"))
		return
	match action:
		"new": ui.path_menu()
		"path_traveller","path_ronin","path_master":
			chosen_path=action.trim_prefix("path_")
			if FileAccess.file_exists(Progress.save_path): ui.confirm_new()
			else: begin_new()
		"new_confirm": begin_new()
		"path_next":
			Progress.set_setting("path",RoninPath.next(Progress.path()))
			ui.settings_menu(ui.return_to_pause,"path")
		"continue":
			if Progress.load_game():
				await begin_session(Progress.checkpoint_room,Progress.checkpoint_position)
				_tell_of_the_parade()
			else:
				ui.title()
				ui.toast("The save could not be read. You can begin a new journey.",8)
		"intro_done":
			# He sets out from the first shrine, which already keeps his place; its own message would
			# only cover this one.
			var shrine=room.checkpoint_near(player.position)
			if shrine!=null: Progress.activate_checkpoint(room_id,shrine.position-Vector2(0,40))
			touched_terminal=shrine
			resume()
			ui.toast("Carry the letter to Burning Castle. The glowing stones along the road remember what your master taught you.",7)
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
		"skills": ui.skills_menu()
		"back_pause_skills": ui.pause_menu(rush_status(),"skills")
		"arts": ui.arts_menu(not _foe_near())
		"back_pause_arts": ui.pause_menu(rush_status(),"arts")
		"faces": ui.faces_menu()
		"back_pause_faces": ui.pause_menu(rush_status(),"faces")
		"omamori": ui.omamori_menu(player.cords(),_shrine_here()!=null,true)
		"back_pause_omamori": ui.pause_menu(rush_status(),"omamori")
		"roads": ui.travel_menu(room_id,known_shrines())
		"journal": ui.journal_menu("back_pause_journal")
		"journal_map": ui.journal_menu("back_map")
		"back_pause_journal": ui.pause_menu(rush_status(),"journal")
		"back_map": ui.map_menu(room_id,"journal")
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
		"pad_map_start": ui.pad_map_menu(ui.map_device,ui.map_return,true)
		"pad_map_keep":
			Controls.keep_layout(ui.map_device)
			_leave_pad_map("The layout stays as it is. You can map this controller any time from Controls.")
		"pad_map_done": _leave_pad_map("Controller mapped. Its buttons now follow the PlayStation layout.")
		"pad_map_cancel": _leave_pad_map("Mapping cancelled. The previous layout is back.")
		"pad_resume":
			if playing and ui.mode=="pad_lost": resume()
		"retry": retry_from_shrine()
		"boss_rush": await begin_boss_rush()
		"combat_lab": CombatLab.open(self)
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
	if not chosen_path.is_empty(): Progress.set_setting("path",chosen_path)
	chosen_path=""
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
	player.rang.connect(_on_player_rang)
	player.clashed.connect(_on_player_clashed)
	player.damaged.connect(_on_player_damaged)
	player.jumped.connect(func() -> void: room.fx.dust(player.position,0,3,.7))
	player.dashed.connect(_on_player_dashed)
	player.scuffed.connect(func(direction: float,strength: float) -> void: room.fx.dust(player.position,-direction,2+int(strength*3.0),strength*.9))
	player.landed.connect(_on_player_landed)
	player.ki_short.connect(func() -> void: ui.stamp_art.deny())
	player.breath_short.connect(_on_breath_short)
	player.slammed.connect(_on_player_slammed)
	player.healed.connect(_on_player_healed)
	ui.set_ki_costs(player.ki_costs())
	ui.skill_card.hide_card()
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

## Older journeys passed the night gates before their lanterns burned: whoever goes on beyond the first
## one without having beaten anybody behind them hears where to look.
func _tell_of_the_parade() -> void:
	if RoninArts.beaten_count(Progress)>0 or not Progress.checkpoints.has("bamboo_grove"): return
	# (Two short lines: the name of the land passes just below them.)
	var news: String="The Night Parade walks: its lanterns are on your map (%s)." % Controls.label("map")
	# Whoever has finished the road on the gentlest path may not know that there are others.
	if Progress.completed and Progress.path()==RoninPath.ORDER[0]: news+="\nYou walk the %s's path, the gentlest of three. The others are in Settings." % RoninPath.info(Progress.path()).name
	ui.toast(news,9)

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

## A controller Godot does not know, or one whose own mapping lacks a button: offer to map it (play pauses first).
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
	if after_words.is_valid():
		var next: Callable=after_words
		after_words=Callable()
		next.call()

func _sync_health() -> void:
	# The path can be changed while paused; mini-bosses, letters and some omamori add seals, Ki or
	# breaths. The ronin's maximums follow at once.
	if not playing or not is_instance_valid(player) or player.health==null or player.health.dead: return
	player.max_ki=Progress.max_ki()
	ui.set_ki_costs(player.ki_costs())
	var most: int=Progress.max_breaths()
	if most!=player.breath_limit:
		player.breaths=clampi(player.breaths+maxi(0,most-player.breath_limit),0,most)
		player.breath_limit=most
	var wanted: int=Progress.max_health()
	if player.health.maximum==wanted: return
	var gained: int=maxi(0,wanted-player.health.maximum)
	player.health.maximum=wanted
	player.health.current=clampi(player.health.current+gained,1,wanted)
	player.health.changed.emit(player.health.current,wanted)

## His seals, his Ki and the name of the room in the corners of the screen.
func _show_state() -> void:
	ui.update_hud(player.health.current,player.health.maximum,player.ki,player.max_ki,player.dash_cooldown_left<=0,rush_status() if rush_active else room.data.name)

func load_room(id: String, at: Vector2) -> void:
	busy=true
	duel=""
	player.locked=true
	player.cancel_actions(true)
	# A locked ronin cannot be struck while the screen fades; a hit here used to leave a
	# defeated ronin in the next room with no retry.
	if player.health!=null: player.health.immune_left=maxf(player.health.immune_left,1.2)
	await ui.fade(1,.16)
	ui.banner_left=0.0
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
	view_top=0.0
	player.camera.limit_top=0
	background.dim=0
	room.announcement.connect(func(text: String) -> void: ui.toast(text,2.6))
	room.impact.connect(func(strength: float) -> void: shake=maxf(shake,strength); Controls.rumble(.3,.5,.12))
	room.tremor.connect(func(strength: float) -> void: shake=maxf(shake,strength))
	room.ambush_began.connect(_on_ambush_began)
	room.ambush_won.connect(_on_ambush_won)
	room.champion_met.connect(_on_champion_met)
	room.champion_left.connect(_on_champion_left)
	room.champion_fallen.connect(_on_champion_fallen)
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
	var palette: Dictionary=room.palette
	Sound.music("dawn" if view=="dawn" or (palette.has("after") and room.boss==null) else palette.music)
	Sound.ambience(palette.ambience,-31 if view!="open" else -27)
	transition_cooldown=.8
	gate_notice=false
	touched_terminal=null
	rested_at=null
	await get_tree().process_frame
	await get_tree().process_frame
	player.camera.reset_smoothing()
	# A guardian may speak at once and stop the clock: the corner names his room before he does.
	_show_state()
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
	_hold_view(delta)
	if rush_active: rush_time+=delta
	ui.stamp_art.breaths=player.breaths
	ui.stamp_art.breaths_maximum=player.breath_limit
	_show_state()
	if is_instance_valid(room.boss) and room.encounter and not room.boss.health.dead:
		ui.boss_bar.max_value=room.boss.health.maximum
		ui.boss_bar.value=room.boss.health.current
		ui.set_boss_stagger(room.boss.stagger_ratio(),room.boss.state=="staggered")
		ui.set_boss_phase(room.boss.phase)
	elif is_instance_valid(room.champion) and room.champion.engaged and not room.champion.health.dead:
		ui.boss_bar.max_value=room.champion.health.maximum
		ui.boss_bar.value=room.champion.health.current
	var terminal=room.checkpoint_near(player.position) if player.is_on_floor() and not player.health.dead and not rush_active else null
	if terminal!=null and terminal!=touched_terminal: _reach_terminal(terminal)
	touched_terminal=terminal
	var stone=room.stone_near(player.position) if not rush_active and not player.health.dead else null
	if stone!=null and not Progress.has_skill(stone.id): _learn_from_stone(stone)
	_show_prompt(room.nearest_object(player.position) if not rush_active else null)
	if transition_cooldown<=0 and not player.health.dead:
		_check_room_exit()

## How far up the view may go: anywhere on the road, but not in a duel (see DUEL_FLOOR).
func _hold_view(delta: float) -> void:
	var lowest: float=0.0
	if is_instance_valid(room.boss) and room.encounter and not room.boss.health.dead: lowest=room.boss.floor_y-DUEL_FLOOR
	elif is_instance_valid(room.champion) and room.champion.engaged and not room.champion.health.dead: lowest=room.champion.home.y-DUEL_FLOOR
	lowest=clampf(minf(lowest,player.position.y-DUEL_HEADROOM),0.0,200.0)
	view_top=move_toward(view_top,lowest,delta*DUEL_VIEW_SPEED)
	player.camera.limit_top=int(view_top)

## What he can use here; beside a stone, the buttons of the technique it holds.
func _show_prompt(object: Node2D) -> void:
	if rested_at!=null and object!=rested_at:
		if is_instance_valid(rested_at): rested_at.roads_open=false
		rested_at=null
	if rested_at!=null: rested_at.roads_open=_roads_open(rested_at)
	var stone=room.stone_near(player.position,84.0) if object==null else null
	var known: bool=stone!=null and Progress.has_skill(stone.id)
	ui.prompt_label.keys=str(RoninSkills.info(stone.id).keys) if known else ""
	ui.prompt_label.text=object.prompt() if object!=null else RoninSkills.title(stone.id) if known else ""
	if object!=null and _can_change_omamori(object): ui.prompt_label.text="Change your omamori"+("  ·  travel" if _can_travel() else "")

## The shrine he stands at, or null. (In the boss rush there is no time for prayers.)
func _shrine_here() -> Node2D:
	return room.checkpoint_near(player.position) if player.is_on_floor() and not rush_active else null

## Unhurt, and with every breath: a shrine has nothing left to give him.
func _rested() -> bool:
	return player.health.current==player.health.maximum and player.breaths==player.breath_limit

## A shrine that has already given him everything: rested, his place kept. Now he can change what he
## wears, if he has found anything yet.
func _can_change_omamori(object: Node2D) -> bool:
	if object.kind!="checkpoint" or rush_active or Progress.found_omamori().is_empty(): return false
	return object.is_active_terminal() and _rested()

## What the next press at this shrine is good for, told while he rests.
func _what_a_shrine_offers(shrine: Node2D) -> String:
	var offers: Array[String]=[]
	if _can_change_omamori(shrine): offers.append("change your omamori")
	if _roads_open(shrine): offers.append("travel")
	return "" if offers.is_empty() else " Press %s again to %s." % [Controls.label("interact")," or to ".join(offers)]

## Lord Kurogane's stones: the technique comes back to him as he walks past, with a full bar of Ki
## to try it at once.
func _learn_from_stone(stone: Node2D) -> void:
	Progress.unlock_skill(stone.id)
	stone.pulse=1.0
	player.add_ki(player.max_ki)
	Sound.play("awaken",-5)
	shake=maxf(shake,1.5)
	room.fx.ring(stone.position+Vector2(0,-40),Color("f2c66d"),84,.7)
	room.fx.orb(stone.position+Vector2(0,-46),player.position,Color("ffd98a"),.8,player)
	ui.show_skill(stone.id)

# --- The old roads ------------------------------------------------------------------------------------
## Shrines he knows and could walk to (the trials and the far side of the mirror are on no road).
func known_shrines() -> Array[String]:
	var list: Array[String]=[]
	for id in RoninWorld.ROOM_IDS:
		if Progress.checkpoints.has(id) and not id.begins_with("trial_") and id!="mirror_hall" and not RoninWorld.NIGHT_ROOMS.has(id): list.append(id)
	return list

## Nobody is around, and he knows another shrine.
func _can_travel() -> bool:
	return not _foe_near() and known_shrines().any(func(id: String) -> bool: return id!=room_id)

## Rested, unhurt and with nobody around: the same button now opens the old roads. (With an omamori
## in his sleeve it opens their page, and the roads are a button there.)
func _roads_open(shrine: Node2D) -> bool:
	return shrine==rested_at and _rested() and _can_travel()

func travel(id: String) -> void:
	if not playing or busy or ui.mode!="travel" or not known_shrines().has(id): return
	resume()
	if id==room_id: return
	var at: Vector2=RoninWorld.CHECKPOINTS[id]
	Sound.play("dash",-14,.8)
	await load_room(id,at)
	Progress.activate_checkpoint(id,at)
	# (What the last shrine said about travelling would still be on the screen.)
	ui.toast("%s. The night was long, and the road is quiet." % room.data.name,4)

func _reach_terminal(terminal: Node2D) -> void:
	# Walking past a shrine is enough to keep your place and move the retry point.
	# Resting (the interact button) still restores health on the standard route.
	var at: Vector2=terminal.position-Vector2(0,40)
	var rested: bool=Progress.relaxed() and (player.health.current<player.health.maximum or player.breaths<player.breath_limit)
	if rested:
		player.health.restore()
		player.refill_breaths()
	var known: bool=Progress.checkpoints.has(room_id) and Progress.checkpoint_room==room_id and Progress.checkpoint_position.distance_to(at)<1
	if known:
		if rested: room.fx.note(terminal.position+Vector2(0,-128),"RESTED",Color("a2ebd6"))
		return
	Progress.activate_checkpoint(room_id,at)
	terminal.pulse=1.0
	room.fx.ring(terminal.position+Vector2(0,-45),Color("f0c98a"),66,.6)
	room.fx.note(terminal.position+Vector2(0,-128),"SHRINE KEPT")
	Sound.play("shrine",-15)
	ui.toast("The shrine will keep your place."+(" Health and breath restored." if rested else " Press %s here to rest: it restores your health and your breaths." % Controls.label("interact")),5)

func _unhandled_input(event: InputEvent) -> void:
	# (Nothing can be used in the boss rush: a shrine would heal him between two blows.)
	if event.is_action_pressed("interact") and playing and not rush_active and not get_tree().paused and not busy and ending_clock<0 and not player.health.dead:
		# Up also aims a cut or a kunai: with a foe close by, it belongs to the blade.
		var aims_up: bool=event.is_action("ui_up") or (event is InputEventKey and event.physical_keycode==KEY_W)
		if aims_up and _foe_near(): return
		var object=room.nearest_object(player.position)
		if object!=null:
			interact(object)

func _foe_near() -> bool:
	if is_instance_valid(room.boss) and room.encounter and not room.boss.health.dead: return true
	for foe in get_tree().get_nodes_in_group("enemies"):
		if foe.kind!="dummy" and foe.state!="dormant" and not foe.health.dead and foe.position.distance_to(player.position)<280.0: return true
	return false

func _check_room_exit() -> void:
	# The boss rush moves between arenas by itself; the road's exits stay closed.
	if rush_active: return
	var direction:=Input.get_axis("move_left","move_right")
	if player.position.x<40 and direction<0 and not room.data.left.is_empty():
		if absf(player.position.y-float(room.data.get("exit_left_y",640.0)))>105: return
		var target: String=room.data.left
		load_room(target,RoninWorld.entry_point(RoninWorld.room(target),false))
	elif player.position.x>room.room_size.x-40 and direction>0 and not room.data.right.is_empty():
		if absf(player.position.y-float(room.data.get("exit_right_y",640.0)))>105: return
		if room.exit_locked(): return
		# However he got past a stone, he does not leave its technique behind.
		var missed: Array[String]=Progress.learn_stones(room_id)
		if not missed.is_empty(): ui.show_skill(missed[-1])
		var target: String=room.data.right
		load_room(target,RoninWorld.entry_point(RoninWorld.room(target),true))

# --- The record of a duel (for the painted scroll) ------------------------------------------------------
## Whom he is fighting ("" nobody), since when (Progress.play_time), and the seals it has cost him.
var duel: String=""
var duel_since: float=0.0
var duel_cost: int=0

func _begin_duel(id: String) -> void:
	duel=id
	duel_since=Progress.play_time
	duel_cost=0
	Progress.meet_foe(id)

func _win_duel() -> void:
	if not duel.is_empty(): Progress.beat_foe(duel,Progress.play_time-duel_since,duel_cost)
	duel=""

func _on_boss_started() -> void:
	_begin_duel(room.data.boss_id)
	# Pre-fight words (Kurogane), then the name card and a camera pan to the guardian.
	var boss=room.boss
	Sound.music(room.palette.get("duel","boss"))
	ui.region_card.visible=false
	# (What the shrine said on the way in has been read.)
	ui.toast_left=minf(ui.toast_left,.4)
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
	_win_duel()
	ui.boss_visible(false)
	retry_streak=0
	if is_instance_valid(player): player.refill_breaths()
	shake=maxf(shake,7)
	Controls.rumble(.6,.9,.4)
	var boss_id: String=room.data.boss_id
	var fallen: String=GUARDIAN_FALLEN.get(boss_id,"The road is open.")
	if RoninWorld.GUARDIANS.has(boss_id): fallen+="  You have one more cord for your omamori."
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
	if boss_id=="kage":
		# He does not die: he goes back to where a shadow belongs.
		await get_tree().create_timer(3.2,false).timeout
		if playing and not busy and room_id==lesson_room and is_instance_valid(player) and not player.health.dead:
			after_words=func() -> void: _show_gift(["DAWN RONIN · A NEW LOOK","White and gold, for the first morning after the road. Choose it in the pause menu."])
			speak(RoninWorld.text("kage_after"))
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
	# Each guardian leaves a skill behind, and each yokai of the night parade a secret art; teach it once
	# the defeat has played out.
	var skill: String=Progress.SKILL_FROM_BOSS.get(boss_id,RoninArts.of_boss(boss_id))
	if skill.is_empty(): return
	await get_tree().create_timer(1.8,false).timeout
	if playing and not busy and room_id==lesson_room and is_instance_valid(player) and not player.health.dead:
		# A card rather than a dialog: the game keeps running while the skill is explained.
		Sound.play("awaken")
		room.fx.ring(player.position+Vector2(0,-40),Color("f2c66d"),80,.6)
		player.add_ki(player.max_ki)
		ui.show_skill(skill)

# --- The five thieves and the letters they carried ----------------------------------------------------
func _on_champion_met(champion: Node) -> void:
	_begin_duel(champion.who)
	shake=maxf(shake,3.0)
	ui.reveal_boss(champion.card,[.5],true)

func _on_champion_left(champion: Node) -> void:
	duel=""
	ui.boss_visible(false)
	ui.toast("%s lets you go. When you come back, the fight begins anew." % champion.card.display_name,4)

## The thief is down. What he took from a letter carrier long ago is in the ronin's hands now.
func _on_champion_fallen(who: String,at: Vector2) -> void:
	var info: Dictionary=RoninQuests.CHAMPIONS[who]
	var here: Node2D=room
	_win_duel()
	ui.boss_visible(false)
	retry_streak=0
	shake=maxf(shake,7.0)
	Controls.rumble(.6,.9,.4)
	_hit_stop(.35,.3)
	if not is_instance_valid(player) or player.health.dead: return
	player.refill_breaths()
	player.add_ki(player.max_ki)
	room.fx.orb(at+Vector2(0,-40),player.position+Vector2(0,-30),info.aura,1.7,player)
	ui.toast("%s has fallen." % info.name,3)
	await get_tree().create_timer(2.2,false).timeout
	if not playing or busy or room!=here or get_tree().paused or player.health.dead: return
	Sound.play("pickup")
	room.fx.paper(player.position+Vector2(0,-40),4)
	speak(RoninQuests.letter_pages(info.letter))

## A letter reaches its reader, and the reader gives what they can.
func _hand_over(reader: Node2D) -> void:
	var person: String=reader.id
	var gift: String=RoninQuests.LETTERS[person].gift
	Progress.set_flag("delivered_"+person)
	reader.pulse=1.0
	Sound.play("paper_turn",-6)
	room.fx.paper(reader.position+Vector2(0,-46),3)
	after_words=func() -> void: _show_gift(RoninQuests.gift_text(gift))
	speak(RoninQuests.thanks_pages(person))

## A Jizo by the wayside. The first greeting restores him, and every five of them leave him something
## for good. After that they only have proverbs.
func _greet_jizo(statue: Node2D) -> void:
	statue.pulse=1.0
	Sound.play("bell_ring",-13,1.6)
	if Progress.flags.has(statue.id):
		ui.toast("\""+RoninQuests.jizo_words(statue.id)+"\"",5)
		return
	Progress.set_flag(statue.id)
	var met: int=RoninQuests.jizo(Progress)
	player.health.restore()
	player.refill_breaths()
	player.add_ki(player.max_ki)
	room.fx.ring(statue.position+Vector2(0,-30),Color("ffcf7a"),62,.6)
	room.fx.burst(statue.position+Vector2(0,-34),Color("ffe9a8"),10,110)
	room.fx.note(statue.position+Vector2(0,-92),"JIZŌ  %d / %d" % [met,RoninQuests.JIZO_COUNT],Color("ffd98a"))
	var gift: Array=RoninQuests.jizo_gift(met)
	if not gift.is_empty(): _show_gift(gift)
	elif met==1: speak(RoninWorld.text("jizo_first"))
	else: ui.toast("You tie a red bib around the little Jizō. Health, breath and Spirit restored.",4)

## The stone at the end of a trial: its seal masters one technique for good.
func _take_seal(stone: Node2D) -> void:
	var info: Dictionary=RoninQuests.TRIALS.get(stone.id,{})
	if info.is_empty(): return
	if Progress.flags.has("trial_"+stone.id):
		var lines: Array[String]=[str(info.name).to_upper(),"Your seal is on the stone. "+str(info.gain)]
		speak(lines)
		return
	var here: Node2D=room
	Progress.set_flag("trial_"+stone.id)
	stone.pulse=1.0
	player.health.restore()
	player.refill_breaths()
	player.add_ki(player.max_ki)
	shake=maxf(shake,4.0)
	Controls.rumble(.4,.6,.25)
	Sound.play("stamp_impact")
	room.fx.ring(stone.position+Vector2(0,-62),Color("ffcf7a"),120,.8)
	room.fx.burst(stone.position+Vector2(0,-62),Color("ffe9a8"),18,190)
	room.fx.orb(stone.position+Vector2(0,-62),player.position,Color("ffcf7a"),1.0,player)
	_show_gift([info.seal,info.gain])
	if not RoninQuests.mirror_open(Progress): return
	await get_tree().create_timer(6.5,false).timeout
	if playing and not busy and room==here and not get_tree().paused: speak(RoninWorld.text("mirror_wakes"))

## The banner for something that stays with him ([title, what it does]).
func _show_gift(words: Array) -> void:
	if not playing or not is_instance_valid(player) or player.health.dead: return
	Sound.play("awaken")
	room.fx.ring(player.position+Vector2(0,-40),Color("f2c66d"),80,.6)
	ui.skill_banner(words[0],words[1])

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
		"checkpoint" when _can_change_omamori(object):
			player.cancel_actions(false)
			_clear_hit_stop()
			get_tree().paused=true
			ui.omamori_menu(player.cords(),true,false,_can_travel())
		"checkpoint":
			if _roads_open(object):
				Sound.play("paper_turn",-8)
				get_tree().paused=true
				ui.travel_menu(room_id,known_shrines())
				return
			rested_at=object
			player.health.restore()
			player.refill_breaths()
			Progress.activate_checkpoint(room_id,object.position-Vector2(0,40))
			object.pulse=1.0
			room.fx.ring(object.position+Vector2(0,-45),Color("f0c98a"),66,.6)
			room.fx.note(object.position+Vector2(0,-128),"RESTED",Color("a2ebd6"))
			Sound.play("shrine")
			ui.toast("You rest at the shrine. Health and breath restored; your place is kept."+_what_a_shrine_offers(object),4)
		"sign": speak(RoninWorld.text(object.id))
		"jizo": _greet_jizo(object)
		"seal": _take_seal(object)
		"mirror":
			if RoninQuests.mirror_open(Progress) and not Progress.flags.has("kage_defeated"):
				Sound.play("ghost_dive",-8,.7)
				object.pulse=1.0
				room.fx.ring(object.position+Vector2(0,-66),Color("ff5a6a"),120,.6)
				load_room("mirror_hall",RoninWorld.CHECKPOINTS.mirror_hall)
			else: speak(RoninQuests.mirror_pages(Progress))
		# Side-area characters say something new once their mini-boss has fallen.
		"npc":
			if RoninQuests.carries(Progress,object.id): _hand_over(object)
			else: speak(RoninWorld.text(RoninWorld.npc_line(object.id,Progress)))
		"charm":
			if Omamori.ORDER.has(object.id) and not Progress.flags.has(object.id):
				Progress.set_flag(object.id)
				Sound.play("pickup")
				room.fx.ring(object.position+Vector2(0,-14),Color("f2c66d"),54,.5)
				room.fx.burst(object.position+Vector2(0,-14),Color("ffe9a8"),10,120)
				var one: Omamori=Omamori.find(object.id)
				var lines: Array[String]=RoninWorld.text(object.id)
				lines.append("Worn: "+one.text+" It takes %d of your %d cords." % [one.cost,player.cords()])
				if RoninWorld.CHARMS.has(object.id): lines[-1]+=" It is old and strong: even in your sleeve it gives 1 more Spirit for every cut that lands."
				lines.append("Rest at a shrine, then press {interact} once more to tie it on. The pause menu shows them all.")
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
			if not object.night_open(): speak(["A GATE WITHOUT A LIGHT",RoninArts.waits_for(Progress,object.yokai())])
			elif not door.is_empty(): load_room(str(door[0]),door[1])
		"memorial":
			# The dawn can only be reached past the keep summit, whose exit stays locked while
			# its master stands, so arriving here is enough.
			begin_ending()

## Talismans close the road, and the first wave is already in the smoke.
func _on_ambush_began(_id: String) -> void:
	shake=maxf(shake,5.0)
	Controls.rumble(.5,.6,.25)
	ui.toast("AMBUSH! The road is sealed until the last of them falls.",3.5)

## He lived: a health seal, a breath and some Ki come back to him.
func _on_ambush_won(_id: String) -> void:
	if not is_instance_valid(player) or player.health.dead: return
	player.health.heal(1)
	player.breaths=mini(player.breath_limit,player.breaths+1)
	player.add_ki(50)
	_on_player_healed(player.position)
	ui.toast("The road is open again. You catch your breath.",4)

## He knelt, but his breaths are spent until he rests again.
func _on_breath_short() -> void:
	ui.stamp_art.deny_breath()
	ui.toast("No breath left. Rest at a shrine to recover them all.",3)

func _on_player_damaged() -> void:
	shake=6
	if is_instance_valid(player): duel_cost+=player.last_blow
	if is_instance_valid(player): kick+=Vector2(signf(player.velocity.x)*5.0,-2.0)
	ui.damage_flash()
	Controls.rumble(.5,.7,.22)
	if is_instance_valid(player) and player.last_blow>1 and is_instance_valid(room):
		# A heavy blow is felt, and named.
		shake=11
		Controls.rumble(.8,1.0,.35)
		room.fx.note(player.position+Vector2(0,-92),"-%d SEALS" % player.last_blow,Color("ff6a5a"))
	# A guardian whose blow lands answers with its taunt.
	if is_instance_valid(room) and is_instance_valid(room.boss) and room.encounter and not room.boss.health.dead: room.boss.taunt()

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

## The Earth Breaker: the ground jumps, and everything loose on it.
func _on_player_slammed(at: Vector2) -> void:
	shake=maxf(shake,8.0)
	kick+=Vector2(0,9)
	Controls.rumble(.6,.8,.25)
	for side in [-1.0,1.0]: room.fx.dust(at+Vector2(side*20,0),-side,8,1.7)
	room.fx.ring(at+Vector2(0,-8),Color("ffe1a1"),96,.35)

## A health seal came back.
func _on_player_healed(at: Vector2) -> void:
	room.fx.ring(at+Vector2(0,-28),Color("a8f0c0"),60,.5)
	room.fx.note(at+Vector2(0,-84),"+1 SEAL",Color("a8f0c0"))
	Controls.rumble(.15,.3,.12)

func _on_player_died() -> void:
	if busy:
		return
	busy=true
	# A fall during a parry's slow motion must not leave the world slowed: only the last blow itself
	# still stops it.
	_clear_hit_stop()
	_hit_stop(player.feel.hurt_stop,.02)
	shake=8
	ui.damage_flash()
	ui.update_hud(0,player.health.maximum,player.ki,player.max_ki,false,rush_status() if rush_active else room.data.name)
	if not duel.is_empty(): Progress.fall_to(duel)
	duel=""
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
	if retry_streak%3==0 and not Progress.relaxed():
		ui.toast("A tough stretch. In Settings you can change to the Traveller's path: more health seals, gentler foes.",8)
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
	# Straight from the title: the journey whose omamori he wears has not been loaded yet.
	if not Progress.completed: Progress.load_game()
	rush_backup=Progress.payload().duplicate(true)
	Progress.rush=true
	# What he has found and learned beside the road goes with him.
	var learned: Array[String]=Progress.found_omamori()
	for yokai in RoninArts.PARADE:
		if RoninArts.beaten(Progress,yokai): learned.append(yokai+"_defeated")
	Progress.flags.assign(learned)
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
	player.refill_breaths()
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
	# The journey comes back while nothing may be written yet: apply() saves when it finds a skill that
	# is missing, and the journey in the file may never have been read.
	if not rush_backup.is_empty(): Progress.apply(rush_backup)
	Progress.rush=false
	rush_backup={}

## What the pause menu says instead of the next step of the journey ("" on the road).
func rush_status() -> String:
	if has_node("CombatLab"): return CombatLab.TITLE
	if not rush_active: return ""
	return "BOSS RUSH  ·  %d / %d  ·  %s" % [mini(rush_index+1,RUSH_ARENAS.size()),RUSH_ARENAS.size(),ui.rush_clock(rush_time)]

func _on_hit_confirmed() -> void:
	shake=maxf(shake,2.5)
	# The camera leans into a cut that lands, giving it weight.
	if is_instance_valid(player): kick+=Vector2(player.facing*4.0,0)
	Controls.rumble(.25,.1,.07)

## His blade rang on a guard or a wall: the jolt runs back through his arms.
func _on_player_rang(_at: Vector2) -> void:
	shake=maxf(shake,3.0)
	kick+=Vector2(-player.facing*5.0,0)
	Controls.rumble(.35,.2,.09)

## Two blades met and threw both men back. A perfect parry still shakes the world more.
func _on_player_clashed(at: Vector2) -> void:
	shake=maxf(shake,3.5)
	kick+=Vector2(-player.facing*7.0,-1.0)
	room.fx.ring(at,Color("ffe1a1"),40,.22)
	Controls.rumble(.45,.5,.12)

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
	if not playing or not Progress.settings.freeze: return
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
