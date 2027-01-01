extends SceneTree
## Original, deterministic music, ambience and effects for the five lands (22050 Hz mono PCM).
## Japanese scales (yo, in, hirajoshi) played by synthesized koto, shakuhachi-like flute,
## shamisen, temple bell and taiko voices. Loops are whole bars long so they repeat cleanly.
## Run: Godot --headless --path . --script res://tools/generate_samurai_music.gd
## (With "-- --only=mirror" after it: only that one theme.)
const RATE:=22050
const YO:=[0,2,5,7,9]
const IN:=[0,1,5,7,8]
const HIRAJOSHI:=[0,2,3,7,8]

func _initialize() -> void:
	generate.call_deferred()

func generate() -> void:
	var tracks: Dictionary={
		"bamboo":{"bpm":84.0,"root":146.83,"scale":YO,"bars":11,"style":"calm"},
		"temple":{"bpm":66.0,"root":130.81,"scale":IN,"bars":9,"style":"temple"},
		"swamp":{"bpm":60.0,"root":110.0,"scale":HIRAJOSHI,"bars":8,"style":"eerie"},
		"snow":{"bpm":72.0,"root":164.81,"scale":IN,"bars":10,"style":"ice"},
		"castle":{"bpm":112.0,"root":110.0,"scale":IN,"bars":15,"style":"war"},
		"boss":{"bpm":128.0,"root":98.0,"scale":IN,"bars":13,"style":"duel"},
		"dawn":{"bpm":72.0,"root":174.61,"scale":YO,"bars":10,"style":"dawn"},
		"mirror":{"bpm":104.0,"root":110.0,"scale":HIRAJOSHI,"bars":12,"style":"mirror"},
		"parade":{"bpm":118.0,"root":123.47,"scale":HIRAJOSHI,"bars":16,"style":"parade"}}
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--only="): continue
		var one: String=arg.trim_prefix("--only=")
		_music(one,tracks[one])
		print("music ",one)
		quit()
		return
	for id: String in tracks:
		_music(id,tracks[id])
		print("music ",id)
	for id in ["forest","temple","swamp","snow","castle"]:
		_ambience(id)
		print("ambience ",id)
	var effects: Dictionary={"blade_warn":.35,"blade_swing":.2,"bow_draw":.6,"bow_release":.18,"heavy_warn":.7,"heavy_swing":.32,"heavy_slam":.6,
		"stone_growl":.6,"stone_crack":.4,"stone_land":.4,"pounce":.25,"ghost_wail":.8,"ghost_dive":.4,"villager_moan":.7,"grab":.2,
		"wolf_growl":.5,"wolf_bite":.18,"gate_close":.7,"crumble":.5,"shrine":1.4,"beacon":3.0,"awaken":1.6,"pickup":.9}
	for id: String in effects:
		_effect(id,effects[id])
	print("effects ",effects.size())
	quit()

# --- Voices: each adds one note into a float buffer -----------------------------------------
func _koto(buffer: PackedFloat32Array,start: float,frequency: float,length: float,gain: float) -> void:
	var from: int=int(start*RATE)
	var count: int=int(minf(length,2.2)*RATE)
	for i in count:
		var index: int=(from+i)%buffer.size()
		var t: float=float(i)/RATE
		var bend: float=1.0+.004*exp(-t*20)
		var v: float=0.0
		for k in range(1,6):
			v+=sin(TAU*frequency*k*bend*t)*exp(-t*(2.6+k*1.3))/k
		buffer[index]+=v*gain*minf(1.0,t*800)

func _shamisen(buffer: PackedFloat32Array,start: float,frequency: float,length: float,gain: float) -> void:
	var from: int=int(start*RATE)
	var count: int=int(minf(length,1.2)*RATE)
	for i in count:
		var index: int=(from+i)%buffer.size()
		var t: float=float(i)/RATE
		var v: float=0.0
		for k in range(1,9):
			v+=sin(TAU*frequency*k*t)*exp(-t*(5.0+k*.9))/k*(1.0 if k%2 else .6)
		buffer[index]+=v*gain*minf(1.0,t*1500)

func _flute(buffer: PackedFloat32Array,start: float,frequency: float,length: float,gain: float,rng: RandomNumberGenerator) -> void:
	var from: int=int(start*RATE)
	var count: int=int(length*RATE)
	var breath: float=0.0
	for i in count:
		var index: int=(from+i)%buffer.size()
		var t: float=float(i)/RATE
		var envelope: float=minf(1.0,t*3.0)*minf(1.0,(length-t)*2.5)
		var vibrato: float=1.0+.006*sin(TAU*5.2*t)*minf(1.0,t*1.5)
		breath=lerpf(breath,rng.randf_range(-1,1),.08)
		var v: float=sin(TAU*frequency*vibrato*t)+.18*sin(TAU*frequency*2*vibrato*t)+breath*.25
		buffer[index]+=v*gain*envelope

func _bell(buffer: PackedFloat32Array,start: float,frequency: float,gain: float) -> void:
	var from: int=int(start*RATE)
	var count: int=int(4.0*RATE)
	var partials: Array=[[1.0,1.0],[2.76,.6],[5.4,.35],[8.93,.2],[.5,.5]]
	for i in count:
		var index: int=(from+i)%buffer.size()
		var t: float=float(i)/RATE
		var v: float=0.0
		for p in partials: v+=sin(TAU*frequency*p[0]*t)*p[1]*exp(-t*(.8+p[0]*.35))
		buffer[index]+=v*gain*minf(1.0,t*400)

func _taiko(buffer: PackedFloat32Array,start: float,gain: float,rng: RandomNumberGenerator,small: bool=false) -> void:
	var from: int=int(start*RATE)
	var count: int=int(.6*RATE)
	var base: float=150.0 if small else 85.0
	for i in count:
		var index: int=(from+i)%buffer.size()
		var t: float=float(i)/RATE
		var f: float=base*(1.0+.8*exp(-t*30))
		var v: float=sin(TAU*f*t)*exp(-t*(9.0 if small else 6.0))+rng.randf_range(-1,1)*exp(-t*60)*.3
		buffer[index]+=v*gain

func _drone(buffer: PackedFloat32Array,frequency: float,gain: float,seconds: float) -> void:
	# Whole cycles per loop so the drone joins itself seamlessly.
	var f: float=round(frequency*seconds)/seconds
	var fifth: float=round(frequency*1.5*seconds)/seconds
	var slow: float=round(.1*seconds)/seconds
	for i in buffer.size():
		var t: float=float(i)/RATE
		buffer[i]+=(sin(TAU*f*t)+.5*sin(TAU*fifth*t))*gain*(.8+.2*sin(TAU*slow*t))

func _note(root: float,scale: Array,degree: int) -> float:
	var octave: int=int(floor(float(degree)/scale.size()))
	var step: int=posmod(degree,scale.size())
	return root*pow(2.0,octave+float(scale[step])/12.0)

func _music(id: String,spec: Dictionary) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=("samurai_"+id).hash()
	var beat: float=60.0/spec.bpm
	var bars: int=spec.bars
	var seconds: float=bars*4*beat
	var buffer:=PackedFloat32Array()
	buffer.resize(int(seconds*RATE))
	var root: float=spec.root
	var scale: Array=spec.scale
	var style: String=spec.style
	_drone(buffer,root*.5,.05 if style!="war" and style!="duel" else .035,seconds)
	if style=="mirror":
		_echo(buffer,rng,beat,bars,root,scale)
		_write("music_"+id,buffer,.9)
		return
	if style=="parade":
		_march(buffer,rng,beat,bars,root,scale)
		_write("music_"+id,buffer,.9)
		return
	var degree: int=5
	for bar in bars:
		var bar_start: float=bar*4*beat
		# Plucked accompaniment.
		var pattern: Array=[0,2,4,2,5,4,2,1] if bar%2==0 else [0,1,3,2,4,3,1,2]
		var step_beats: float=.5 if style in ["calm","war","duel","dawn"] else 1.0
		var steps: int=int(4.0/step_beats)
		for s in steps:
			if style in ["temple","eerie","ice"] and rng.randf()<.35: continue
			var d: int=pattern[s%pattern.size()]+(5 if style=="ice" else 0)
			var f: float=_note(root,scale,d)
			var t: float=bar_start+s*step_beats*beat
			if style in ["war","duel"]: _shamisen(buffer,t,f,.5,.18)
			else: _koto(buffer,t,f,1.6,.16 if style!="ice" else .12)
		# Melody: long notes on a slow random walk.
		if style!="duel" or bar%2==1:
			var held: float=2.0 if style in ["calm","dawn","war"] else 4.0
			var count: int=int(4.0/held)
			for m in count:
				if rng.randf()<(.25 if style!="eerie" else .4): continue
				degree=clampi(degree+rng.randi_range(-2,2),3,9)
				_flute(buffer,bar_start+m*held*beat,_note(root,scale,degree),held*beat*.95,.10 if style!="war" else .07,rng)
		# Percussion by style.
		match style:
			"temple":
				if bar%2==0: _bell(buffer,bar_start,root*.75,.22)
			"eerie":
				if bar%4==3: _bell(buffer,bar_start+beat*2,root*1.5,.08)
			"war":
				for b in 4:
					_taiko(buffer,bar_start+b*beat,.42,rng)
					if b%2==1: _taiko(buffer,bar_start+(b+.5)*beat,.22,rng,true)
			"duel":
				for b in 8:
					_taiko(buffer,bar_start+b*.5*beat,.36 if b%2==0 else .2,rng,b%2==1)
				if bar%4==3:
					for r in 4: _taiko(buffer,bar_start+(3+r*.25)*beat,.25,rng,true)
			"calm","dawn":
				if bar%2==1: _taiko(buffer,bar_start+3*beat,.08,rng,true)
	_write("music_"+id,buffer,.9)

## The duel with his own shadow. The flute plays a phrase, and two beats later the koto answers with
## the same phrase upside down: what climbs in one falls in the other. Under both a heart beats.
func _echo(buffer: PackedFloat32Array,rng: RandomNumberGenerator,beat: float,bars: int,root: float,scale: Array) -> void:
	const PHRASES: Array=[[5,7,8,7],[5,4,7,5],[8,9,7,8],[7,5,4,5],[5,8,10,9],[7,8,5,4]]
	for bar in bars:
		var start: float=bar*4*beat
		var phrase: Array=PHRASES[(bar/2)%PHRASES.size()]
		for k in 4:
			var at: float=start+k*beat*.5
			var high: int=phrase[k]
			var low: int=10-high
			if bar%2==0:
				_flute(buffer,at,_note(root,scale,high),beat*(.55 if k<3 else 2.2),.10,rng)
				_koto(buffer,at+beat*2.0,_note(root,scale,low),1.4,.17)
			else:
				# Then the shadow leads, and the ronin answers.
				_koto(buffer,at,_note(root,scale,low),1.4,.17)
				_flute(buffer,at+beat*2.0,_note(root,scale,high),beat*(.55 if k<3 else 1.6),.08,rng)
		for s in 8:
			if s in [3,6] and bar%2==0: continue
			_shamisen(buffer,start+s*.5*beat,_note(root,scale,[0,0,2,0,1,0,2,4][s])*.5,.45,.15 if s%2 else .2)
		# A heartbeat, and a roll before every fourth bar.
		for b in [0.0,.5,2.0,2.5]: _taiko(buffer,start+b*beat,.34 if fposmod(b,1.0)==0.0 else .22,rng)
		if bar%4==3:
			for r in 6: _taiko(buffer,start+(2.5+r*.25)*beat,.12+.03*r,rng,true)
		if bar%4==0: _bell(buffer,start,root*1.5,.07)

## The hundred demons pass by: a festival march that has lost its way home. The drums limp (every small
## stroke comes late), a hand bell answers them, the shamisen walks in circles, and the flute laughs.
func _march(buffer: PackedFloat32Array,rng: RandomNumberGenerator,beat: float,bars: int,root: float,scale: Array) -> void:
	const LATE: float=.68
	const TUNES: Array=[[8,7,5,7],[5,7,8,10],[10,9,8,5],[8,10,11,10]]
	const WALK: Array=[0,2,1,2,3,2,1,4]
	for bar in bars:
		var start: float=bar*4*beat
		var turn: int=bar/4
		# Don, and a late ton; at the end of every fourth bar a run on the rim.
		for b in 4:
			_taiko(buffer,start+b*beat,.44 if b%2==0 else .20,rng,b%2==1)
			_taiko(buffer,start+(b+LATE)*beat,.15,rng,true)
		if bar%4==3: for r in 6: _taiko(buffer,start+(2.5+r*.25)*beat,.14+.03*r,rng,true)
		# The hand bell: chan, chiki-chin.
		for at: float in [0.0,1.0,1.0+LATE,2.0,3.0]: _hand_bell(buffer,start+at*beat,.10 if at==0.0 or at==2.0 else .055)
		for s in 8:
			var at: float=start+(s/2+(LATE if s%2 else 0.0))*beat
			_shamisen(buffer,at,_note(root,scale,WALK[s]+(1 if turn%2 and s>=4 else 0)),.45,.19 if s%2==0 else .12)
			if s%4==0: _shamisen(buffer,at,_note(root,scale,WALK[s])*.5,.6,.15)
		# Three bars of tune with a laugh before every note; in the fourth it only trills.
		if turn%4==3 and bar%4<2: continue
		if bar%4==3:
			for k in 8: _flute(buffer,start+k*beat*.25,_note(root*2.0,scale,7 if k%2 else 8),beat*.22,.05,rng)
			_flute(buffer,start+2.0*beat,_note(root*2.0,scale,5),beat*1.6,.08,rng)
			continue
		var tune: Array=TUNES[(bar+turn)%TUNES.size()]
		for k in 4:
			var at: float=start+k*beat
			_flute(buffer,at,_note(root*2.0,scale,tune[k]+1),beat*.13,.05,rng)
			_flute(buffer,at+beat*.11,_note(root*2.0,scale,tune[k]),beat*(.5 if k!=3 else .8),.085,rng)
			if turn>=2 and k%2==0: _koto(buffer,at,_note(root,scale,tune[k]-5),1.2,.13)

## The small brass bell of a festival, struck from inside with a stick of horn.
func _hand_bell(buffer: PackedFloat32Array,start: float,gain: float) -> void:
	var from: int=int(start*RATE)
	for i in int(.3*RATE):
		var index: int=(from+i)%buffer.size()
		var t: float=float(i)/RATE
		buffer[index]+=(sin(TAU*2093*t)+.7*sin(TAU*3322*t)+.45*sin(TAU*4870*t))*exp(-t*17)*gain*minf(1.0,t*1200)

func _ambience(id: String) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=("ambience_"+id).hash()
	var seconds: float=16.0
	var buffer:=PackedFloat32Array()
	buffer.resize(int(seconds*RATE))
	var low: float=0.0
	var gust: float=0.0
	for i in buffer.size():
		var t: float=float(i)/RATE
		low=lerpf(low,rng.randf_range(-1,1),.02 if id!="snow" else .05)
		var swell: float=.6+.4*sin(TAU*t/seconds*2)
		match id:
			"forest": buffer[i]=low*.35*swell
			"temple": buffer[i]=low*.28*swell
			"swamp": buffer[i]=low*.25
			"snow":
				gust=lerpf(gust,.5+.5*sin(TAU*t/seconds*3+sin(t)),.001)
				buffer[i]=low*(.35+.45*gust)
			"castle": buffer[i]=low*.3+sin(TAU*45*t)*.05
	match id:
		"forest":
			# Insects and a far bird.
			for k in 40:
				var start: float=rng.randf()*seconds
				var f: float=rng.randf_range(3800,5200)
				for i in int(.06*RATE):
					var index: int=(int(start*RATE)+i)%buffer.size()
					var t: float=float(i)/RATE
					buffer[index]+=sin(TAU*f*t)*(.5+.5*sin(TAU*40*t))*exp(-t*30)*.05
			for k in 3:
				var start: float=rng.randf()*seconds
				for i in int(.4*RATE):
					var index: int=(int(start*RATE)+i)%buffer.size()
					var t: float=float(i)/RATE
					buffer[index]+=sin(TAU*(2200+600*sin(t*25))*t)*exp(-t*6)*.05
		"temple":
			_bell(buffer,2.0,196.0,.08)
			_bell(buffer,10.0,196.0,.06)
		"swamp":
			for k in 24:
				var start: float=rng.randf()*seconds
				var f: float=rng.randf_range(90,160)
				for i in int(.18*RATE):
					var index: int=(int(start*RATE)+i)%buffer.size()
					var t: float=float(i)/RATE
					buffer[index]+=sin(TAU*f*t+sin(TAU*f*.5*t)*3)*exp(-t*14)*.12
			for k in 20:
				var start: float=rng.randf()*seconds
				for i in int(.08*RATE):
					var index: int=(int(start*RATE)+i)%buffer.size()
					var t: float=float(i)/RATE
					buffer[index]+=sin(TAU*(1400-6000*t)*t)*exp(-t*50)*.07
		"castle":
			for k in 140:
				var start: float=rng.randf()*seconds
				for i in int(.02*RATE):
					var index: int=(int(start*RATE)+i)%buffer.size()
					buffer[index]+=rng.randf_range(-1,1)*exp(-float(i)/RATE*200)*.25
	_write("ambient_"+id,buffer,.8)

func _effect(id: String,duration: float) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=("fx_"+id).hash()
	var buffer:=PackedFloat32Array()
	buffer.resize(int(duration*RATE))
	var low: float=0.0
	var high_prev: float=0.0
	for i in buffer.size():
		var t: float=float(i)/RATE
		var f: float=t/duration
		var noise: float=rng.randf_range(-1,1)
		var v: float=0.0
		match id:
			"blade_warn":
				v=(sin(TAU*3100*t)+.6*sin(TAU*4700*t))*exp(-t*9)*.25+noise*exp(-t*60)*.3
			"blade_swing","pounce","grab","ghost_dive":
				var centre: float=lerpf(.08,.3,sin(f*PI))
				low=lerpf(low,noise,centre)
				var band: float=low-high_prev
				high_prev=lerpf(high_prev,low,.15)
				v=band*1.5*sin(f*PI)*(.7 if id=="ghost_dive" else 1.0)
				if id=="ghost_dive": v+=sin(TAU*(600-300*f)*t)*.15*sin(f*PI)
			"bow_draw":
				low=lerpf(low,noise,.05)
				v=low*.6*f+sin(TAU*(180+120*f)*t)*.08*(1-f)
			"bow_release":
				v=sin(TAU*(220-120*f)*t)*exp(-t*18)*.6+noise*exp(-t*80)*.3
			"heavy_warn":
				v=sin(TAU*(70+40*f)*t)*.5*minf(1,t*4)*(1-f*.5)+sin(TAU*(140+80*f)*t)*.15
			"heavy_swing":
				low=lerpf(low,noise,.06)
				v=low*1.4*sin(f*PI)
			"heavy_slam","stone_land":
				v=sin(TAU*(55+60*exp(-t*20))*t)*exp(-t*7)*.8+noise*exp(-t*25)*.35
			"stone_growl","wolf_growl":
				low=lerpf(low,noise,.04)
				v=low*.8*(.6+.4*sin(TAU*(18 if id=="wolf_growl" else 9)*t))*sin(f*PI)
			"stone_crack","crumble":
				v=noise*exp(-t*(30 if id=="stone_crack" else 8))*.7
				if int(t*40)%3==0: v*=1.6
			"ghost_wail":
				v=sin(TAU*(420+160*sin(f*PI)+12*sin(TAU*6*t))*t)*.3*sin(f*PI)
			"villager_moan":
				v=(sin(TAU*(110-20*f)*t)+.5*sin(TAU*(220-40*f)*t)+.3*sin(TAU*(330-60*f)*t))*.25*sin(f*PI)
			"wolf_bite":
				v=noise*exp(-t*70)*.8+sin(TAU*900*t)*exp(-t*50)*.2
			"gate_close":
				v=sin(TAU*(70+30*exp(-t*15))*t)*exp(-t*6)*.7
				low=lerpf(low,noise,.1)
				v+=low*.3*exp(-t*3)*(1 if t>.15 else 0)
			"shrine":
				v=(sin(TAU*784*t)*.4+sin(TAU*1176*t)*.25+sin(TAU*1568*t)*.12)*exp(-t*2.5)
			"beacon":
				for p in [[1.0,1.0],[2.76,.5],[5.4,.3],[.5,.6]]: v+=sin(TAU*220*p[0]*t)*p[1]*exp(-t*(.7+p[0]*.4))*.35
			"awaken":
				v=(sin(TAU*(523+262*f)*t)*.3+sin(TAU*(784+392*f)*t)*.2)*sin(f*PI)
			"pickup":
				var n: int=int(f*4)
				var note: float=[659.0,784.0,988.0,1319.0][n]
				v=sin(TAU*note*t)*.3*exp(-fmod(t,duration/4)*6)
		buffer[i]=v*minf(1,t*500)*minf(1,(duration-t)*40)
	_write(id,buffer,1.0)

func _write(id: String,buffer: PackedFloat32Array,headroom: float) -> void:
	var peak: float=.001
	for v in buffer: peak=maxf(peak,absf(v))
	var scale_value: float=minf(1.0,headroom/peak)
	var pcm:=PackedByteArray()
	pcm.resize(buffer.size()*2)
	for i in buffer.size():
		# A gentle soft clip keeps loud overlaps musical.
		var v: float=buffer[i]*scale_value
		v=v/(1.0+absf(v)*.25)
		pcm.encode_s16(i*2,int(clampf(v,-1,1)*30000))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	stream.data=pcm
	if stream.save_to_wav("res://audio/"+id+".wav")!=OK: push_error("Audio generation failed: "+id)
