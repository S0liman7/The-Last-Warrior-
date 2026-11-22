extends SceneTree
## Deterministic original synthesis, 22050 Hz PCM, no downloaded samples.

func _initialize() -> void:
	generate.call_deferred()

func generate() -> void:
	# The general-purpose cues still in use. Region music, ambience and the samurai effects come
	# from generate_samurai_audio.gd and generate_samurai_music.gd.
	var effects := {"step":[95,.075],"jump":[340,.16],"impact":[110,.14],"hurt":[150,.25],"dash":[520,.22],"lever":[185,.5],"projectile":[300,.3],"enemy_down":[95,.4],"ui":[620,.06]}
	effects.merge({"staff_guard":[460,.13],"hazard_root":[115,.22],"hazard_beam":[830,.30],"hazard_spore":[410,.26],"guard_block":[680,.14]})
	for id in effects:
		_write(id,effects[id][0],effects[id][1],false)
	# Cues of the three guardians who still stand in for the redesigned bosses, plus their hazards.
	var guardians: Dictionary={"paper_turn":[340,0.11],"bell_ring":[740,0.65],"ink_splat":[155,0.24],"water_surge":[83,0.65],"water_splash":[220,0.3],"stamp_impact":[57,0.35],"rook_intro":[240,1],"rook_warning":[330,0.35],"rook_slash":[175,0.24],"rook_leap":[145,0.35],"rook_hook":[440,0.55],"rook_hit":[520,0.15],"rook_phase":[290,0.75],"rook_down":[185,1.4],"bellfin_intro":[196,1.4],"bellfin_warning":[392,0.5],"bellfin_surge":[98,0.65],"bellfin_dive":[147,0.5],"bellfin_droplets":[590,0.5],"bellfin_hit":[740,0.15],"bellfin_phase":[294,0.9],"bellfin_down":[196,1.9],"postmaster_intro":[73,1.4],"postmaster_warning":[220,0.65],"postmaster_stamp":[82,0.3],"postmaster_parcels":[110,0.4],"postmaster_letters":[392,0.45],"postmaster_hit":[330,0.15],"postmaster_phase":[146,0.9],"postmaster_down":[55,2.5]}
	for id in guardians: _write(id,guardians[id][0],guardians[id][1],false)
	print("Generated ",effects.size()+guardians.size()," original audio cues.")
	quit()

func _write(id: String, frequency: float, duration: float, music_track: bool) -> void:
	var rate := 22050
	var count := int(rate*duration)
	var pcm := PackedByteArray()
	pcm.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	var notes: Array[float] = [1.0,1.5,1.1892,1.3348,1.0,1.7818,1.5,1.3348]
	for sample in count:
		var t := float(sample)/rate
		var value: float
		if music_track:
			var note := notes[int(t/4)%notes.size()]
			var pad := sin(TAU*frequency*t)*.12 + sin(TAU*frequency*1.5*t)*.06 + sin(TAU*frequency*2*t)*.035
			var local := fmod(t,4)
			var envelope := sin(PI*local/4)*.3
			value = pad + sin(TAU*frequency*note*2*t)*envelope*.3
			if id=="music_boss":
				var beat := fmod(t,.5)
				value += sin(TAU*55*t)*exp(-beat*14)*.27 + rng.randf_range(-1,1)*exp(-beat*45)*.045
			elif id=="music_rooftops":
				value=value*.6+sin(TAU*frequency*note*4*t)*exp(-fmod(t,2)*3)*.09
			elif id=="music_rainworks":
				value=value*.65+sin(TAU*85*t)*exp(-fmod(t,.8)*17)*.16+rng.randf_range(-1,1)*exp(-fmod(t,.4)*55)*.028
			elif id=="music_tower":
				value=value*.75+sin(TAU*62*t)*exp(-fmod(t,.5)*17)*.18+sin(TAU*frequency*3*t)*exp(-fmod(t,1)*5)*.04
			value *= minf(1,t*3)*minf(1,(duration-t)*3)
		else:
			var fraction := t/duration
			var envelope := minf(1,t*100)*pow(1-fraction,2)
			var shift := 1.0 + fraction*(1.2 if id in ["jump","pickup","awaken"] else -.6)
			value = sin(TAU*frequency*shift*t)*.4
			value += sin(TAU*frequency*1.5*t)*.12
			if id.contains("water") or id in ["paper_turn","ink_splat","tether"]: value=value*.5+rng.randf_range(-1,1)*.19
			if id in ["swing","impact","step","boss_slam","dash","staff_whoosh","staff_miss","keeper_slam","keeper_lunge","warden_slam","warden_sweep","hazard_root"]:
				value = value*.45+rng.randf_range(-1,1)*.35
			value *= envelope
		pcm.encode_s16(sample*2,int(clampf(value,-1,1)*28000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = pcm
	var error := stream.save_to_wav("res://audio/"+id+".wav")
	if error!=OK:
		push_error("Audio generation failed: "+id)

func _ambient(id: String) -> void:
	var rate: int=22050
	var pcm:=PackedByteArray()
	pcm.resize(rate*16*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=id.hash()
	var filtered: float=0
	for sample in rate*16:
		var t:=float(sample)/rate
		filtered=lerpf(filtered,rng.randf_range(-1,1),.025)
		var value: float=filtered*(.34+sin(t*.5)*.08)
		if id=="canal": value+=sin(t*TAU*680)*exp(-fmod(t,.7)*50)*.07+sin(t*TAU*310)*exp(-fmod(t,1.6)*30)*.06
		if id=="sorting": value=filtered*.2+sin(t*TAU*65)*.07+sin(t*TAU*190)*exp(-fmod(t,.5)*25)*.02
		pcm.encode_s16(sample*2,int(clampf(value,-1,1)*24000))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=rate
	stream.data=pcm
	if stream.save_to_wav("res://audio/ambient_"+id+".wav")!=OK: push_error("Ambient generation failed: "+id)
