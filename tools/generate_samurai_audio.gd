extends SceneTree
## Original, deterministic synthesis for the Old Ronin's actions (22050 Hz, 16-bit PCM).
## Writes only the samurai sound effects; the older generator keeps the district music.
## Run: Godot --headless --path . --script res://tools/generate_samurai_audio.gd
const RATE:=22050

func _initialize() -> void:
	generate.call_deferred()

func generate() -> void:
	var sounds: Dictionary={
		"katana_1":.17,"katana_2":.18,"katana_3":.24,"katana_hit":.2,"launch_hit":.36,"slam_hit":.62,"iaido_charge":.55,"ki_ready":.4,
		"iaido":.42,"parry":.7,"parry_whiff":.13,"parry_stun":.35,"wall_jump":.2,"wall_slide":.32,
		"ronin_death":1.0,"spirit_slash":.5,"ki_empty":.14,
		# His blade on a raised guard or a wall.
		"blade_ring":.42,
		# Two blades that meet, and an arrow cut in two.
		"clash":.8,"arrow_cut":.2,
		# A blow that reaches him, and the health seal that breaks with it.
		"wound":.75,"seal_crack":.4,
		# A body that strikes the ground.
		"body_fall":.34,
		# The Healing Breath (drawn in, then answered) and the paper umbrella.
		"breath":1.0,"heal":.95,"umbrella":.3,
		# The guardians: shared cues, then attack sounds.
		"boss_intro":1.6,"boss_warning":.22,"boss_phase":1.4,"boss_hit":.16,"boss_down":2.2,"boss_rest":.95,
		"kunai":.22,"smoke":.5,"fire_burst":.6,"freeze":.7,"blizzard":1.6,"kanji_slash":.9}
	for id: String in sounds:
		_write(id,sounds[id])
	print("Generated ",sounds.size()," samurai sound effects.")
	quit()

func _write(id: String,duration: float) -> void:
	var count:=int(RATE*duration)
	var pcm:=PackedByteArray()
	pcm.resize(count*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=id.hash()
	# Two one-pole filters shape white noise into airy swishes or low scrapes.
	var low: float=0.0
	var high_prev: float=0.0
	var band: float=0.0
	for sample in count:
		var t:=float(sample)/RATE
		var f:=t/duration
		var noise:=rng.randf_range(-1,1)
		var value: float=0.0
		match id:
			"katana_1","katana_2","katana_3":
				# A blade cutting air: band-passed noise that sweeps up then down, plus a thin whistle.
				var centre: float=lerpf(.08,.32,sin(f*PI))*(1.15 if id=="katana_2" else (.9 if id=="katana_3" else 1.0))
				low=lerpf(low,noise,centre)
				band=low-high_prev
				high_prev=lerpf(high_prev,low,.12)
				var whistle: float=sin(TAU*(1800+900*sin(f*PI))*t)*.08
				value=(band*1.6+whistle)*sin(f*PI)*(1.25 if id=="katana_3" else 1.0)
			"katana_hit":
				# Steel meeting a body: a short noise crack, a low thump and a fast metallic ring.
				var crack: float=noise*exp(-t*90)*.7
				var thump: float=sin(TAU*95*t)*exp(-t*22)*.55
				var ring: float=(sin(TAU*1520*t)+sin(TAU*2410*t)*.7+sin(TAU*3690*t)*.4)*exp(-t*28)*.22
				value=crack+thump+ring
			"launch_hit":
				# The launcher: the crack of the blade from below, then steel and wind that go up with the foe.
				low=lerpf(low,noise,lerpf(.12,.62,f))
				band=low-high_prev
				high_prev=lerpf(high_prev,low,.1)
				var knock: float=noise*exp(-t*85)*.6+sin(TAU*120*t)*exp(-t*20)*.5
				var up: float=(sin(TAU*(560*t+1900*t*t))+sin(TAU*(905*t+3070*t*t))*.6)*exp(-t*8)*.2
				value=knock+up+band*1.1*sin(sqrt(f)*PI)
			"slam_hit":
				# The slam comes down: a drum that drops deep, the crack of stone, a dull note of steel, and
				# earth that settles.
				low=lerpf(low,noise,.07)
				var drop: float=sin(TAU*(44*t+3.4*(1.0-exp(-t*24))))*exp(-t*6.5)*.95
				var stone: float=noise*exp(-t*48)*.6
				var steel: float=(sin(TAU*720*t)+sin(TAU*1130*t)*.6)*exp(-t*18)*.14
				value=(drop+stone+steel+low*exp(-t*5.5)*1.3)*.84
			"iaido_charge":
				# The blade eased back into its scabbard: a rising hum with a soft rattle.
				var hum: float=sin(TAU*(140+160*f)*t)*.25+sin(TAU*(280+320*f)*t)*.1
				low=lerpf(low,noise,.05)
				value=(hum+low*.5)*minf(1,t*8)*(1-f*.3)
			"ki_ready":
				var chime: float=sin(TAU*1318.5*t)*.3+sin(TAU*1975.5*t)*.18+sin(TAU*2637*t)*.08
				value=chime*exp(-t*7)*minf(1,t*200)
			"iaido":
				# One long, sharp draw: a bright swish and a ringing edge.
				low=lerpf(low,noise,lerpf(.45,.1,f))
				band=low-high_prev
				high_prev=lerpf(high_prev,low,.2)
				var edge: float=(sin(TAU*2200*t)*.25+sin(TAU*3300*t)*.12)*exp(-t*9)
				value=band*2.0*exp(-t*7)*minf(1,t*400)+edge
			"parry":
				# A bright clang: inharmonic steel partials with a long decay over a click.
				var click: float=noise*exp(-t*160)*.6
				var clang: float=(sin(TAU*1980*t)+sin(TAU*3140*t)*.75+sin(TAU*4410*t)*.5+sin(TAU*990*t)*.4)*exp(-t*6.5)*.2
				value=click+clang
			"blade_ring":
				# Steel turned aside: a hard knock, and a short bright ring that dies quickly.
				var knock: float=sin(TAU*185*t)*exp(-t*42)*.55+noise*exp(-t*130)*.55
				var tone: float=(sin(TAU*2350*t)+sin(TAU*3725*t)*.7+sin(TAU*5240*t)*.35)*exp(-t*13)*.24
				value=knock+tone
			"clash":
				# Two swords at full swing: a crack, the weight of both arms, and two edges ringing a
				# little out of tune with each other.
				var crack: float=noise*exp(-t*110)*.8
				var weight: float=sin(TAU*92*t)*exp(-t*20)*.6
				var edges: float=(sin(TAU*1640*t)+sin(TAU*1672*t)+sin(TAU*2790*t)*.7+sin(TAU*2835*t)*.7+sin(TAU*4260*t)*.4)*exp(-t*6)*.13
				value=crack+weight+edges
			"arrow_cut":
				# A dry snap of wood under a small tick of steel.
				value=noise*exp(-t*95)*.7+sin(TAU*640*t)*exp(-t*60)*.4+sin(TAU*3300*t)*exp(-t*34)*.16
			"boss_rest":
				# Out of breath: two heavy breaths let go, the second one softer.
				low=lerpf(low,noise,.17)
				high_prev=lerpf(high_prev,low,.03)
				for breath_at: float in [0.0,.48]:
					var along: float=(t-breath_at)/.44
					if along>=0.0 and along<=1.0: value+=(low-high_prev)*sin(sqrt(along)*PI)*(2.0 if breath_at==0.0 else 1.25)
			"body_fall":
				# A dull thump that sinks in pitch, and the rustle of the clothes a moment later.
				low=lerpf(low,noise,.09)
				value=sin(TAU*(86.0-90.0*t)*t)*exp(-t*17)*.85+low*(exp(-t*26)*1.5+exp(-absf(t-.11)*34)*.7)
			"wound":
				# A heavy blow heard from inside: the crack of it, a drum that drops, and a thin ringing in
				# his ears that stays a moment.
				var drum: float=sin(TAU*(62*t+7.0*(1.0-exp(-t*26))))*exp(-t*7)*.85
				var crunch: float=noise*exp(-t*55)*.55
				var ears: float=(sin(TAU*3100*t)+sin(TAU*3118*t))*.035*minf(1,t*14)*(1-f)
				value=drum+crunch+ears
			"seal_crack":
				# Lacquer splitting: three dry snaps close together, and a few chips falling.
				var snaps: float=0.0
				for hit_at in [0.0,.035,.085]:
					if t>=hit_at: snaps+=(noise*.7+sin(TAU*1250*t)*.4)*exp(-(t-hit_at)*(120 if hit_at<.05 else 60))
				value=snaps*.7+noise*(1.0 if fmod(t*23.0,1.0)<.12 else 0.0)*exp(-t*9)*.18
			"parry_whiff":
				low=lerpf(low,noise,.2)
				value=low*1.2*sin(f*PI)
			"parry_stun":
				# A dazed twang for a stunned enemy.
				var wobble: float=sin(TAU*(520+60*sin(t*40))*t)*.3
				value=wobble*exp(-t*8)*minf(1,t*300)
			"wall_jump":
				var kick: float=sin(TAU*120*t)*exp(-t*30)*.6
				low=lerpf(low,noise,.25)
				value=kick+low*.6*sin(f*PI)
			"wall_slide":
				# Sandals scraping down stone.
				low=lerpf(low,noise,.06)
				value=low*1.4*sin(f*PI)*(.7+.3*sin(t*70))
			"ronin_death":
				var fall: float=sin(TAU*(220*(1-f*.6))*t)*.3*exp(-t*2.2)
				low=lerpf(low,noise,.03)
				var breath: float=low*.8*sin(f*PI)
				var thud: float=sin(TAU*60*t)*exp(-maxf(0,t-.55)*14)*(.5 if t>.55 else 0.0)
				value=fall+breath+thud
			"spirit_slash":
				# An airy crescent with a shimmering tone.
				low=lerpf(low,noise,.3)
				band=low-high_prev
				high_prev=lerpf(high_prev,low,.15)
				var shimmer: float=(sin(TAU*880*t)+sin(TAU*1320*t+sin(t*30)))*.12
				value=(band*1.4+shimmer)*sin(minf(1,f*1.3)*PI)*exp(-t*2)
			"ki_empty":
				value=sin(TAU*(180-60*f)*t)*.35*(1-f)*minf(1,t*300)
			"breath":
				# One long breath drawn in: soft air that opens and closes over a very low hum.
				low=lerpf(low,noise,lerpf(.03,.16,sin(f*PI)))
				value=low*1.5*pow(sin(f*PI),1.4)+sin(TAU*(98+14*f)*t)*.07*sin(f*PI)
			"heal":
				# Three warm bowl tones, one opening after another.
				var bowls: float=0.0
				for k in 3:
					var from: float=k*.09
					if t<from: continue
					var tone: float=[523.25,659.26,783.99][k]
					var g: float=t-from
					bowls+=(sin(TAU*tone*g)+sin(TAU*tone*2.01*g)*.35+sin(TAU*tone*3.03*g)*.12)*exp(-g*4.2)*minf(1,g*90)*.2
				value=bowls
			"umbrella":
				# Oiled paper snapping open: a dry crackle and a soft thump of caught air.
				low=lerpf(low,noise,.35)
				band=low-high_prev
				high_prev=lerpf(high_prev,low,.18)
				value=band*1.9*exp(-t*20)*(.6+.4*signf(sin(t*420)))+sin(TAU*(150-190*t)*t)*exp(-t*16)*.6
			"boss_intro":
				# Two taiko strikes, then a temple gong blooming underneath.
				var drum: float=0.0
				for hit_at in [0.0,.32]:
					if t>=hit_at:
						var d: float=t-hit_at
						drum+=sin(TAU*(70-20*minf(1,d*6))*d)*exp(-d*9)*.7
				var gong: float=0.0
				if t>.55:
					var g: float=t-.55
					gong=(sin(TAU*110*g)+sin(TAU*164.5*g)*.6+sin(TAU*231*g)*.35+sin(TAU*297*g)*.2)*exp(-g*1.6)*.22*minf(1,g*12)
				value=drum+gong
			"boss_warning":
				# A short, bright metallic tick: something is coming.
				value=(sin(TAU*2400*t)*.3+sin(TAU*3600*t)*.15)*exp(-t*28)+noise*exp(-t*120)*.2
			"boss_phase":
				# A taiko roll swelling into a low gong.
				var roll: float=sin(TAU*80*t)*(.3+.3*sin(t*60))*minf(1,t*2)*(1-f)
				var swell: float=(sin(TAU*98*t)+sin(TAU*147*t)*.5)*.25*sin(f*PI)
				value=roll+swell
			"boss_hit":
				value=sin(TAU*85*t)*exp(-t*30)*.6+noise*exp(-t*70)*.35
			"boss_down":
				# A great gong struck once and left to ring out.
				var ring: float=(sin(TAU*82*t)+sin(TAU*123*t)*.7+sin(TAU*174*t)*.45+sin(TAU*246*t)*.25)*exp(-t*1.4)*.24
				value=ring+sin(TAU*55*t)*exp(-t*10)*.5
			"kunai":
				# A thin whistle through the air.
				low=lerpf(low,noise,.5)
				band=low-high_prev
				high_prev=lerpf(high_prev,low,.3)
				value=(band*1.2+sin(TAU*(2600-900*f)*t)*.12)*sin(f*PI)
			"smoke":
				# A soft puff: low-passed noise with a quick swell.
				low=lerpf(low,noise,.04)
				value=low*2.2*sin(minf(1,f*3)*PI*.5)*(1-f)
			"fire_burst":
				# A whoomp of flame: a low thump under roaring noise.
				low=lerpf(low,noise,lerpf(.35,.08,f))
				value=low*1.4*exp(-t*3.5)+sin(TAU*60*t)*exp(-t*14)*.5
			"freeze":
				# Glassy crystals forming: high partials that sparkle and fade.
				var glass: float=(sin(TAU*3100*t+sin(t*90)*2)+sin(TAU*4300*t)*.6)*.12
				low=lerpf(low,noise,.6)
				value=(glass+low*.15*(1-f))*exp(-t*3)
			"blizzard":
				# Howling wind: slowly swept noise.
				var sweep: float=.03+.05*(.5+.5*sin(t*3.2))
				low=lerpf(low,noise,sweep)
				value=low*2.6*sin(f*PI)
			"kanji_slash":
				# The demon's last cut: a deep, long swish with a ringing edge.
				low=lerpf(low,noise,lerpf(.5,.05,f))
				band=low-high_prev
				high_prev=lerpf(high_prev,low,.1)
				var edge: float=(sin(TAU*1800*t)*.2+sin(TAU*2700*t)*.1)*exp(-t*4)
				value=band*2.2*exp(-t*3)+edge+sin(TAU*45*t)*exp(-t*6)*.4
		var envelope: float=minf(1,t*400)*minf(1,(duration-t)*60)
		pcm.encode_s16(sample*2,int(clampf(value*envelope,-1,1)*27000))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	stream.data=pcm
	if stream.save_to_wav("res://audio/"+id+".wav")!=OK: push_error("Audio generation failed: "+id)
