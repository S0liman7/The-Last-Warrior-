extends Node
## Sole owner of persistent progress. Room ids come from RoninWorld; courier-era saves migrate.
signal changed
signal save_failed(message: String)
const SAVE_FILE := "user://adventure-save.json"
const SETTINGS_FILE := "user://settings.json"
const ROOM_IDS: Array[String] = RoninWorld.ROOM_IDS
const CHECKPOINTS: Dictionary = RoninWorld.CHECKPOINTS
## Lore scrolls, one per region (the save field is still called "letters" for older builds).
const KEEPSAKES: Array[String] = RoninWorld.SCROLLS
## Old flag names that still mean the same milestone.
const FLAG_ALIASES: Dictionary = {"keeper_defeated":"kagemaru_defeated","matriarch_defeated":"tetsu_oni_defeated","warden_defeated":"chochin_defeated",
	"rook_defeated":"kagemaru_defeated","bellfin_defeated":"tetsu_oni_defeated","postmaster_defeated":"chochin_defeated"}
const DEFAULT_SETTINGS: Dictionary = {"music":.55,"sfx":.75,"shake":true,"flashes":true,"fullscreen":false,"assist":false,"rush_best":0.0,"skin":"ronin","skins":[]}
## The Old Ronin's looks (res://identity/<id>.tres), in the order the pause menu offers them.
## "skin" is the chosen one; "skins" lists the looks earned so far, kept across journeys.
const SKINS: Array[String] = ["ronin","ronin_young","ronin_shadow"]
## Skills the Old Ronin learns, in order: most from the stones on the first stretch of the road, the
## last four from the guardians (scripts/skills.gd describes them all).
const SKILL_IDS: Array[String] = RoninSkills.ORDER
## Defeating a guardian teaches one skill: boss id -> skill id.
const SKILL_FROM_BOSS: Dictionary = RoninSkills.FROM_BOSS
## Each mini-boss leaves a lasting gift: an extra health seal, or a larger Ki bar.
const REWARD_FROM_BOSS: Dictionary = {"jorogumo":"seal","karasu_tengu":"ki","kappa":"seal","kamaitachi":"ki","wanyudo":"seal"}
const STANDARD_SEALS: int = 5
const RELAXED_SEALS: int = 8
const BASE_KI: float = 100.0
const KI_PER_VESSEL: float = 25.0
## Schema 6: twelve skills, eight of them from stones. Schema 5 (four skills, all from guardians)
## and schemas 1-4 (the courier city) migrate on load.
const SAVE_VERSION: int = 6
var checkpoint_room: String=RoninWorld.START_ROOM
var checkpoint_position:=CHECKPOINTS[RoninWorld.START_ROOM]
var keepsakes: Array[String]=[]
var skills: Array[String]=[]
var flags: Array[String]=[]
var visited: Array[String]=[]
var checkpoints: Array[String]=[]
var deaths: int=0
var play_time: float=0
var completed: bool=false
var in_adventure: bool=false
var test_mode: bool=false:
	set(value):
		test_mode=value
		# QA runs never inherit, or overwrite, the player's own preferences or key bindings.
		if value:
			settings=DEFAULT_SETTINGS.duplicate(true)
			Controls.use_defaults()
## True during a boss rush: nothing is written, and the story progress is restored afterwards.
var rush: bool=false
var save_path: String=SAVE_FILE
var settings: Dictionary=DEFAULT_SETTINGS.duplicate(true)

# --- The Old Ronin's looks ------------------------------------------------------------------------
## Whether a look can be worn: the Young Ronin after the first guardian falls, the Shadow Ronin once
## the letter is delivered. A look once earned stays earned (settings "skins").
func skin_unlocked(id: String) -> bool:
	match id:
		"ronin": return true
		"ronin_young": return settings.skins.has(id) or flags.has("kagemaru_defeated") or completed
		"ronin_shadow": return settings.skins.has(id) or completed or flags.has("kurogane_defeated")
	return false
func unlocked_skins() -> Array[String]:
	var list: Array[String]=[]
	for id in SKINS:
		if skin_unlocked(id): list.append(id)
	return list
## The look being worn (the Old Ronin if the chosen one is not unlocked).
func current_skin() -> String:
	var id: String=str(settings.get("skin","ronin"))
	return id if SKINS.has(id) and skin_unlocked(id) else "ronin"
## Wears the next unlocked look and returns it.
func next_skin() -> String:
	var list: Array[String]=unlocked_skins()
	var next: String=list[(list.find(current_skin())+1)%list.size()]
	set_setting("skin",next)
	return next
## Remembers the looks this journey has earned. Returns the ones that are new.
func check_skin_unlocks() -> Array[String]:
	var fresh: Array[String]=[]
	for id in SKINS:
		if id!="ronin" and not settings.skins.has(id) and skin_unlocked(id): fresh.append(id)
	if not fresh.is_empty():
		var list: Array=settings.skins.duplicate()
		list.append_array(fresh)
		set_setting("skins",list)
	return fresh

func _ready() -> void:
	_load_settings()
	apply_display()
func max_health() -> int: return (RELAXED_SEALS if settings.get("assist",false) else STANDARD_SEALS)+_rewards("seal")
func max_ki() -> float: return BASE_KI+KI_PER_VESSEL*_rewards("ki")
## Omamori charms found (each adds 1 Ki to every cut that lands).
func charms() -> int: return RoninWorld.CHARMS.filter(func(id: String) -> bool: return flags.has(id)).size()
func _rewards(kind: String) -> int:
	var count: int=0
	for boss: String in REWARD_FROM_BOSS:
		if REWARD_FROM_BOSS[boss]==kind and flags.has(boss+"_defeated"): count+=1
	return count
func apply_display() -> void:
	# Borderless fullscreen; windowed or maximised sizes chosen by the player are left alone.
	if DisplayServer.get_name()=="headless" or OS.has_feature("movie"): return
	var mode: int=DisplayServer.window_get_mode()
	var full: bool=mode in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if settings.get("fullscreen",false) and not full: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not settings.get("fullscreen",false) and full: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
func summary() -> Dictionary:
	# Title-screen description of the Continue slot; empty when no valid save exists.
	var data:=read_save()
	if data.is_empty(): return {}
	var room: String=data.checkpoint_room if int(data.version)>=5 and CHECKPOINTS.has(data.checkpoint_room) else _migrated_room(data.flags)
	return {"room":room,"play_time":float(data.play_time),"deaths":int(data.deaths),"completed":bool(data.completed) and int(data.version)>=5}
func _process(delta: float) -> void:
	if in_adventure and not get_tree().paused: play_time+=delta
func new_adventure() -> void:
	checkpoint_room=RoninWorld.START_ROOM
	checkpoint_position=CHECKPOINTS[RoninWorld.START_ROOM]
	for array in [keepsakes,skills,flags,visited,checkpoints]: array.clear()
	deaths=0
	play_time=0
	completed=false
	changed.emit()
	save_game()
func set_flag(id: String) -> void:
	var additions: Array[String]=[id]
	if FLAG_ALIASES.has(id): additions.append(FLAG_ALIASES[id])
	for old: String in FLAG_ALIASES:
		if FLAG_ALIASES[old]==id: additions.append(old)
	var modified:=false
	for value: String in additions:
		if not flags.has(value): flags.append(value); modified=true
	if _sync_skills(): modified=true
	if modified: changed.emit(); save_game()
func _sync_skills() -> bool:
	# A defeated boss always leaves its skill behind, also for saves made before skills existed.
	var learned:=false
	for boss: String in SKILL_FROM_BOSS:
		var skill: String=SKILL_FROM_BOSS[boss]
		if flags.has(boss+"_defeated") and not skills.has(skill):
			skills.append(skill)
			learned=true
	return learned
## Learns whatever the stones of a room teach that he does not know yet (he is leaving it, or a save
## stands beyond it), so a skill can never be missed. Returns the new ones.
func learn_stones(room_id: String,up_to_x: float=INF) -> Array[String]:
	var fresh: Array[String]=[]
	for object: Array in RoninWorld.all_rooms().get(room_id,{}).get("objects",[]):
		if object[0]!="stone" or object[1].x>up_to_x or skills.has(object[2]): continue
		skills.append(object[2])
		fresh.append(object[2])
	if not fresh.is_empty(): changed.emit(); save_game()
	return fresh
## The stones a loaded journey has already walked past: those of every room before the furthest one
## he has seen, and those before the shrine he stands at.
func _stones_behind_him() -> void:
	var furthest: int=RoninWorld.ROUTE.find(checkpoint_room)
	for id in visited: furthest=maxi(furthest,RoninWorld.ROUTE.find(id))
	for boss: String in SKILL_FROM_BOSS:
		if flags.has(boss+"_defeated"): furthest=maxi(furthest,RoninWorld.ROUTE.find(boss+"_arena" if boss!="tetsu_oni" else "tetsu_arena"))
	for index in maxi(furthest,0): learn_stones(RoninWorld.ROUTE[index])
	learn_stones(checkpoint_room,checkpoint_position.x)
func collect(id: String) -> bool:
	if not KEEPSAKES.has(id) or keepsakes.has(id): return false
	keepsakes.append(id)
	changed.emit()
	save_game()
	return true
func has_skill(id: String) -> bool:
	return skills.has(id)
func unlock_skill(id: String) -> bool:
	# True only the first time, so callers can play the reward once.
	if not SKILL_IDS.has(id) or skills.has(id): return false
	skills.append(id)
	changed.emit()
	save_game()
	return true
func activate_checkpoint(room_id: String,at: Vector2) -> void:
	if not CHECKPOINTS.has(room_id): return
	checkpoint_room=room_id
	checkpoint_position=at
	if not checkpoints.has(room_id): checkpoints.append(room_id)
	changed.emit()
	save_game()
func visit(id: String) -> void:
	if ROOM_IDS.has(id) and not visited.has(id): visited.append(id); changed.emit()
func record_death() -> void: deaths+=1; save_game()
func finish() -> void:
	completed=true
	set_flag("letter_delivered")
func payload() -> Dictionary:
	return {"version":SAVE_VERSION,"checkpoint_room":checkpoint_room,"checkpoint_position":[checkpoint_position.x,checkpoint_position.y],"letters":keepsakes,"skills":skills,"flags":flags,"visited":visited,"checkpoints":checkpoints,"deaths":deaths,"play_time":play_time,"completed":completed}
func save_game() -> bool:
	return true if test_mode or rush else _atomic_write(save_path,payload())
## The boss rush opens once a journey has delivered the letter.
func rush_unlocked() -> bool:
	var saved:=summary()
	return completed or (not saved.is_empty() and saved.completed)
func _atomic_write(path: String,data: Dictionary) -> bool:
	var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null: save_failed.emit("Could not save. Check free space and folder permissions."); return false
	file.store_string(JSON.stringify(data,"\t"))
	file.close()
	var error:=DirAccess.rename_absolute(path+".tmp",path)
	if error!=OK: save_failed.emit("Could not replace the save file.")
	return error==OK
func _valid(data: Dictionary) -> bool:
	# JSON numbers are floats; Array.has() is type-sensitive, numeric equality is not.
	var version=data.get("version")
	if not (version is float or version is int) or not int(version) in [1,2,3,4,5,6] or float(version)!=int(version) or not data.get("checkpoint_room") is String: return false
	if not data.get("completed") is bool: return false
	# Courier-era saves (schema 1-3) always carried the dash permit flag.
	if int(version)<4 and not data.get("dash") is bool: return false
	if data.has("tether") and not data.tether is bool: return false
	for key in ["flags","visited","checkpoints"]:
		if not data.get(key) is Array: return false
		for item in data[key]:
			if not item is String: return false
	for key in ["letters","keepsakes","deliveries","abilities","skills"]:
		if data.has(key):
			if not data[key] is Array: return false
			for item in data[key]:
				if not item is String: return false
	var pos=data.get("checkpoint_position")
	if not pos is Array or pos.size()!=2: return false
	for item in pos:
		if not (item is float or item is int) or not is_finite(float(item)): return false
	for key in ["deaths","play_time"]:
		if not (data.get(key) is float or data.get(key) is int) or not is_finite(float(data[key])) or data[key]<0: return false
	return true
func read_save(path: String="") -> Dictionary:
	if path.is_empty(): path=save_path
	if not FileAccess.file_exists(path): return {}
	var parser:=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK: return {}
	return parser.data if parser.data is Dictionary and _valid(parser.data) else {}
func has_save() -> bool: return not read_save().is_empty()
func _unique_known(source: Array,allowed: Array) -> Array[String]:
	var result: Array[String]=[]
	for value in source:
		if allowed.has(value) and not result.has(value): result.append(value)
	return result
func _migrated_room(old_flags: Array) -> String:
	# A courier-era save resumes at the start of the first region whose guardian still stands.
	var starts: Array[String]=["forest_edge","temple_steps","drowned_fields","snow_trail"]
	var index: int=0
	for boss in ["kagemaru","tetsu_oni","chochin"]:
		var aliases: Array=[boss+"_defeated"]
		for old: String in FLAG_ALIASES:
			if FLAG_ALIASES[old]==boss+"_defeated": aliases.append(old)
		if aliases.any(func(flag: String) -> bool: return old_flags.has(flag)): index+=1
		else: break
	return starts[index]
func load_game(path: String="") -> bool:
	var data:=read_save(path)
	if data.is_empty(): return false
	return apply(data)
## Puts a validated save payload into memory (also used to restore the story after a boss rush).
func apply(data: Dictionary) -> bool:
	var version: int=int(data.version)
	flags.clear()
	for value: String in data.flags:
		if not flags.has(value): flags.append(value)
	if version==1:
		# Version 1 predates explicit guardian flags; progress is read from where the save stood.
		if data.get("dash",false) or data.checkpoint_room in ["f0","t1"] or data.visited.has("h2"):
			if not flags.has("keeper_defeated"): flags.append("keeper_defeated")
		if data.checkpoint_room=="t1" or data.visited.any(func(id: String)->bool: return id in ["t0","t1","warden","beacon"]) or data.completed or flags.has("warden_defeated"):
			for flag in ["keeper_defeated","matriarch_defeated"]:
				if not flags.has(flag): flags.append(flag)
	for old: String in FLAG_ALIASES:
		var current: String=FLAG_ALIASES[old]
		if flags.has(old) and not flags.has(current): flags.append(current)
		if flags.has(current) and not flags.has(old): flags.append(old)
	skills=_unique_known(data.get("skills",[]),SKILL_IDS)
	deaths=int(data.deaths)
	play_time=float(data.play_time)
	if version<5:
		# The courier city's rooms, letters and ending do not exist on the ronin's road: keep the
		# beaten guardians (and their skills), deaths and time, and resume at the matching region.
		keepsakes.clear()
		visited.clear()
		checkpoints.clear()
		completed=false
		checkpoint_room=_migrated_room(flags)
		checkpoint_position=CHECKPOINTS.get(checkpoint_room,CHECKPOINTS[RoninWorld.START_ROOM])
		if not CHECKPOINTS.has(checkpoint_room):
			checkpoint_room=RoninWorld.START_ROOM
			checkpoint_position=CHECKPOINTS[checkpoint_room]
	else:
		keepsakes=_unique_known(data.get("letters",data.get("keepsakes",[])),KEEPSAKES)
		visited=_unique_known(data.visited,ROOM_IDS)
		checkpoints=_unique_known(data.checkpoints,CHECKPOINTS.keys())
		completed=data.completed
		checkpoint_room=data.checkpoint_room if CHECKPOINTS.has(data.checkpoint_room) else RoninWorld.START_ROOM
		checkpoint_position=Vector2(data.checkpoint_position[0],data.checkpoint_position[1])
		# A shrine position that drifted (an edited or damaged save) is pulled back to the shrine.
		if checkpoint_position.distance_to(CHECKPOINTS[checkpoint_room])>100:
			checkpoint_position=CHECKPOINTS[checkpoint_room]
	_sync_skills()
	_stones_behind_him()
	changed.emit()
	return true
func set_setting(key: String,value: Variant) -> void:
	if not settings.has(key): return
	settings[key]=value
	if not test_mode: _atomic_write(SETTINGS_FILE,settings)
	if key=="fullscreen": apply_display()
	changed.emit()
func _load_settings(path: String=SETTINGS_FILE) -> void:
	if not FileAccess.file_exists(path): return
	var parser:=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary: return
	var data: Dictionary=parser.data
	for key in ["music","sfx"]:
		if data.get(key) is float or data.get(key) is int: settings[key]=clampf(float(data[key]),0,1)
	for key in ["shake","flashes","fullscreen","assist"]:
		if data.get(key) is bool: settings[key]=data[key]
	if (data.get("rush_best") is float or data.get("rush_best") is int) and is_finite(float(data.rush_best)) and float(data.rush_best)>=0: settings.rush_best=float(data.rush_best)
	if data.get("skin") is String and SKINS.has(data.skin): settings.skin=data.skin
	if data.get("skins") is Array:
		var earned: Array=[]
		for id in data.skins:
			if id is String and SKINS.has(id) and id!="ronin" and not earned.has(id): earned.append(id)
		settings.skins=earned
