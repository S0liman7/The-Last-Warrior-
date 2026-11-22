extends Node
## Original synthesized assets; generator source is included in tools/.
const MUSIC_DB: float = -9.0
const SILENT_DB: float = -45.0
const CROSSFADE_SECONDS: float = 0.9
var voices: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer
var music_idle: AudioStreamPlayer
var music_tween: Tween
var ambience_player: AudioStreamPlayer
var cache: Dictionary = {}
var current_music: String = ""

func release_audio() -> void:
	if is_instance_valid(music_tween): music_tween.kill()
	ambience_player.stop()
	ambience_player.stream=null
	for player in [music_player,music_idle]:
		player.stop()
		player.stream=null
	for voice in voices:
		voice.stop()
		voice.stream=null
	cache.clear()
	current_music=""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus_name in ["Music","SFX"]:
		if AudioServer.get_bus_index(bus_name)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus_name)
	for index in range(12):
		var voice := AudioStreamPlayer.new()
		voice.bus = "SFX"
		voice.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(voice)
		voices.append(voice)
	# Two music players let district and boss themes cross-fade instead of cutting.
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)
	music_idle = AudioStreamPlayer.new()
	music_idle.bus = "Music"
	add_child(music_idle)
	ambience_player=AudioStreamPlayer.new()
	ambience_player.bus="SFX"
	ambience_player.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(ambience_player)
	Progress.changed.connect(apply_settings)
	apply_settings()

func apply_settings() -> void:
	for item in [["Music","music"],["SFX","sfx"]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(item[0]),linear_to_db(maxf(.0001,float(Progress.settings[item[1]]))))

## Whether a sound effect file exists (a guardian may have its own version of a shared sound).
func has(id: String) -> bool:
	return ResourceLoader.exists("res://audio/"+id+".wav")

func play(id: String, volume: float = -7.0, pitch: float = 1.0) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var path := "res://audio/"+id+".wav"
	if not ResourceLoader.exists(path):
		return
	if not cache.has(id):
		cache[id] = load(path)
	for voice in voices:
		if not voice.playing:
			voice.stream = cache[id]
			voice.volume_db = volume
			voice.pitch_scale = pitch
			voice.play()
			return

func music(id: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	if id==current_music:
		return
	current_music = id
	var path := "res://audio/music_"+id+".wav"
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStreamWAV = load(path)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = stream.data.size()/2
	# The outgoing theme fades under the incoming one; the first track simply starts.
	var outgoing: AudioStreamPlayer = music_player
	music_player = music_idle
	music_idle = outgoing
	if is_instance_valid(music_tween): music_tween.kill()
	music_player.stream = stream
	music_player.volume_db = SILENT_DB if outgoing.playing else MUSIC_DB
	music_player.play()
	if not outgoing.playing:
		return
	music_tween = create_tween().set_parallel(true)
	music_tween.tween_property(music_player,"volume_db",MUSIC_DB,CROSSFADE_SECONDS)
	music_tween.tween_property(outgoing,"volume_db",SILENT_DB,CROSSFADE_SECONDS)
	music_tween.chain().tween_callback(outgoing.stop)

func ambience(id: String,volume: float=-27) -> void:
	if DisplayServer.get_name()=="headless": return
	var path: String="res://audio/ambient_"+id+".wav"
	if not ResourceLoader.exists(path): return
	var stream: AudioStreamWAV=load(path)
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin=0
	stream.loop_end=stream.data.size()/2
	if ambience_player.stream==stream and ambience_player.playing:
		# Same district: keep the loop running rather than restarting it at every doorway.
		ambience_player.volume_db=volume
		return
	ambience_player.stream=stream
	ambience_player.volume_db=volume
	ambience_player.play()
