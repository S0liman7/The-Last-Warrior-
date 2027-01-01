extends SceneTree
## Original, deterministic synthesis for the night parade (22050 Hz, 16-bit PCM): eight sounds that its
## yokai and the secret arts share, and a voice for the entrance of each of the ten. (Their duel theme,
## "parade", is made by tools/generate_samurai_music.gd like all the other music.)
## Run: Godot --headless --path . --script res://tools/generate_night_audio.gd
const RATE:=22050
## Every sound with its length (seconds) and how loud its loudest moment is.
const SOUNDS: Dictionary={
	"kettle_ring":[.9,.85],"fox_fire":[.55,.6],"thunder":[1.2,.95],"chain":[.5,.6],"kiai":[.55,.9],"bone_rattle":[.62,.7],"parade_bell":[1.2,.7],"drum":[.45,.9],
	"bunbuku_intro":[1.6,.9],"okon_intro":[1.6,.8],"raitaro_intro":[1.8,.95],"omukade_intro":[1.7,.8],"umibozu_intro":[2.0,.95],
	"oroku_intro":[1.7,.75],"iwao_intro":[1.7,.95],"mochizuki_intro":[1.7,.85],"gashadokuro_intro":[2.0,.9],"nurarihyon_intro":[2.0,.8]}
var rng:=RandomNumberGenerator.new()
var wave:=PackedFloat32Array()

func _initialize() -> void: generate.call_deferred()

func generate() -> void:
	for id: String in SOUNDS:
		rng.seed=("night_"+id).hash()
		wave=PackedFloat32Array()
		wave.resize(int(float(SOUNDS[id][0])*RATE))
		call("_"+id)
		_write(id,float(SOUNDS[id][1]))
	print("Generated ",SOUNDS.size()," sounds of the night parade.")
	quit()

# --- Instruments: each adds one stroke to the wave, `at` seconds after its start ------------------
## A sum of tones that die away: [frequency, loudness, decay], struck with a short knock.
func _struck(at: float,tones: Array,gain: float,knock: float=.3,bend: float=0.0) -> void:
	var from: int=int(at*RATE)
	for i in range(from,wave.size()):
		var t: float=float(i-from)/RATE
		var v: float=rng.randf_range(-1,1)*exp(-t*150.0)*knock if t<.04 else 0.0
		for tone: Array in tones: v+=sin(TAU*float(tone[0])*(1.0+bend*exp(-t*26.0))*t)*float(tone[1])*exp(-t*float(tone[2]))
		wave[i]+=v*gain*minf(1.0,t*900.0)

func _taiko(at: float,gain: float,low: float=78.0) -> void: _struck(at,[[low,1.0,7.0],[low*1.6,.35,13.0]],gain,.35,.7)
func _click(at: float,pitch: float,gain: float) -> void: _struck(at,[[pitch,1.0,85.0],[pitch*1.71,.5,110.0]],gain,.6)
func _bell(at: float,pitch: float,gain: float,decay: float=5.0) -> void:
	_struck(at,[[pitch,1.0,decay],[pitch*2.76,.55,decay*1.5],[pitch*5.4,.3,decay*2.3],[pitch*1.005,.6,decay]],gain,.15)
func _pluck(at: float,pitch: float,gain: float) -> void:
	_struck(at,[[pitch,1.0,3.6],[pitch*2,.5,5.0],[pitch*3,.33,6.5],[pitch*4,.25,8.0]],gain,.2)

## Breath, wind, water or fire: noise through a low pass that moves from one width to another.
func _air(at: float,length: float,gain: float,from: float,to: float,tremble: float=0.0) -> void:
	var low: float=0.0
	var under: float=0.0
	var start: int=int(at*RATE)
	for i in range(start,mini(wave.size(),start+int(length*RATE))):
		var t: float=float(i-start)/RATE
		var f: float=t/length
		low=lerpf(low,rng.randf_range(-1,1),lerpf(from,to,f))
		under=lerpf(under,low,.01)
		wave[i]+=(low-under)*gain*sin(f*PI)*(1.0-tremble*.5+tremble*.5*sin(TAU*17.0*t))

## A throat: a buzzing tone whose overtones are loudest near two places (what makes a vowel of it).
func _throat(at: float,length: float,from: float,to: float,gain: float,first: float=700.0,second: float=1200.0,rough: float=0.0) -> void:
	var start: int=int(at*RATE)
	var turn: float=0.0
	for i in range(start,mini(wave.size(),start+int(length*RATE))):
		var t: float=float(i-start)/RATE
		var f: float=t/length
		var pitch: float=lerpf(from,to,f)
		turn+=TAU*pitch/RATE
		var v: float=0.0
		for k in range(1,18):
			var tone: float=pitch*k
			if tone>5000.0: break
			var loud: float=1.0/(1.0+pow((tone-first)/220.0,2.0))+.6/(1.0+pow((tone-second)/300.0,2.0))+.05/k
			v+=sin(turn*k)*loud
		wave[i]+=v*gain*minf(1.0,t*60.0)*minf(1.0,(length-t)*22.0)*(1.0-rough*absf(sin(TAU*31.0*t)))

# --- What the yokai and the arts share -----------------------------------------------------------
## An empty iron kettle, struck.
func _kettle_ring() -> void:
	_struck(0.0,[[412,.8,4.2],[1087,1.0,5.0],[1093,.8,5.4],[1962,.6,7.5],[2874,.4,10.0],[4130,.2,14.0]],.4,.8)
	_struck(0.0,[[150,1.0,24.0]],.45,0.0)

## A small flame that whispers.
func _fox_fire() -> void:
	_air(0.0,.55,1.1,.35,.12,.8)
	for i in wave.size():
		var t: float=float(i)/RATE
		wave[i]+=sin(TAU*(430.0*t+390.0*t*t)+sin(TAU*21.0*t)*1.4)*.16*sin(t/.55*PI)

## The sky tears, and then it rolls away over the hills.
func _thunder() -> void:
	for crack in [0.0,.045,.11]: _struck(crack,[[95,1.0,9.0]],.5,1.6)
	_air(0.0,.3,2.2,.7,.2)
	_air(.08,1.12,5.5,.05,.012,.7)

## Links that run over an edge.
func _chain() -> void:
	for k in 9: _struck(k*.036+rng.randf()*.012,[[rng.randf_range(1900,3300),1.0,34.0],[rng.randf_range(3600,5200),.6,48.0]],.24*(1.0-k*.06),.35)

## A shout out of the belly.
func _kiai() -> void:
	_throat(0.0,.44,238.0,168.0,.42,820.0,1300.0,.25)
	_air(0.0,.34,1.3,.5,.12)
	_taiko(0.0,.35,62.0)

## Old bones that knock together.
func _bone_rattle() -> void:
	for k in 11: _click(.02+k*.05+rng.randf()*.018,rng.randf_range(820,1650),.5+.2*rng.randf())

## The bell at the head of the parade.
func _parade_bell() -> void:
	_bell(0.0,1244.0,.3,6.0)
	_bell(.17,1244.0,.2,6.0)
	_bell(.34,932.0,.34,3.6)
	_taiko(.34,.3)

func _drum() -> void: _taiko(0.0,.9)

# --- Ten entrances --------------------------------------------------------------------------------
## Bunbuku drums on his belly, and the kettle rings.
func _bunbuku_intro() -> void:
	for at in [0.0,.22,.44,.55,.66]: _struck(at,[[205,1.0,15.0],[410,.35,24.0]],.62,.15,.45)
	_struck(.92,[[412,.8,3.4],[1087,1.0,4.0],[1962,.6,6.0],[2874,.35,8.0]],.3,.6)

## "Kon! Kon!", and small bells.
func _okon_intro() -> void:
	for k in 2:
		_throat(.02+k*.27,.15,760.0,470.0,.34,1100.0,2300.0)
		_air(.02+k*.27,.1,.6,.6,.3)
	for k in 7: _bell(.62+k*.075,[1568.0,1760.0,2093.0,2349.0,2637.0,3136.0,3520.0][k],.12,7.0)
	_air(.6,.95,.7,.1,.35,.6)

## All his drums, faster and faster, and the answer of the sky.
func _raitaro_intro() -> void:
	var at: float=0.0
	for k in 13:
		_taiko(at,.3+.035*k,92.0 if k%2 else 74.0)
		at+=.15*pow(.88,k)
	_air(.98,.25,2.4,.8,.2)
	_struck(1.0,[[70,1.0,5.0]],.7,1.4)
	_air(1.02,.78,5.0,.05,.012,.6)

## A hundred feet on stone, nearer and nearer.
func _omukade_intro() -> void:
	for k in 58:
		var along: float=k/58.0
		_click(along*1.45+rng.randf()*.02,rng.randf_range(1500,3000),.08+.34*along)
	_air(.3,1.35,1.2,.12,.4,.9)
	_throat(1.12,.5,92.0,64.0,.3,420.0,900.0,.7)

## Something as big as the bay breathes out under water.
func _umibozu_intro() -> void:
	_throat(.1,1.8,58.0,43.0,.55,170.0,360.0,.2)
	_air(0.0,1.3,3.0,.03,.10,.3)
	_air(.9,1.1,2.2,.16,.03)
	_struck(.05,[[41,1.0,2.4]],.55,0.0)

## A sliding door, a small laugh that climbs, and one string.
func _oroku_intro() -> void:
	_air(0.0,.28,1.2,.3,.12)
	for k in 6: _throat(.36+k*.125,.09,[520.0,560.0,545.0,610.0,640.0,720.0][k],[470.0,500.0,490.0,540.0,560.0,600.0][k],.2,900.0,1700.0)
	for k in 3: _pluck(1.08+k*.06,[277.2,293.7,415.3][k],.26)

## Two fists on a chest like a barrel, and his breath.
func _iwao_intro() -> void:
	for k in 7: _struck(k*.115,[[88.0 if k%2 else 74.0,1.0,13.0],[176,.4,20.0]],.62,.25,.4)
	_throat(.85,.75,112.0,78.0,.42,480.0,940.0,.6)
	_air(.85,.8,1.8,.2,.05)

## The mallet falls into the mortar, three times, and the night answers with four strings.
func _mochizuki_intro() -> void:
	for k in 3:
		_struck(k*.27,[[330,1.0,26.0],[122,.9,14.0]],.62,.35,.3)
		_click(k*.27+.13,1250.0,.22)
	for k in 5: _pluck(.84+k*.085,[587.3,622.3,784.0,880.0,1174.7][k],.24)

## Bones find each other, then the teeth.
func _gashadokuro_intro() -> void:
	for k in 34: _click(1.25*pow(k/34.0,.7)+rng.randf()*.02,rng.randf_range(560,1300),.12+.012*k)
	for k in 5: _struck(1.32+k*.11,[[640,1.0,48.0],[980,.8,60.0],[240,.7,30.0]],.5,.7)
	_throat(.7,1.25,66.0,52.0,.4,260.0,620.0,.45)
	_air(.4,1.5,1.4,.02,.06)

## A cup is put down, a bell far away, and an old man who is amused.
func _nurarihyon_intro() -> void:
	_struck(0.0,[[2210,1.0,16.0],[3480,.7,22.0],[5150,.4,30.0]],.34,.4)
	_bell(.26,466.2,.3,1.9)
	for k in 4: _throat(.72+k*.17,.11,[168.0,160.0,152.0,140.0][k],[150.0,142.0,134.0,118.0][k],.26,560.0,1050.0,.2)
	_bell(1.42,349.2,.26,1.9)

# --- The file -----------------------------------------------------------------------------------
func _write(id: String,level: float) -> void:
	var peak: float=.001
	for v in wave: peak=maxf(peak,absf(v))
	var pcm:=PackedByteArray()
	pcm.resize(wave.size()*2)
	var last: int=wave.size()
	for i in last:
		var v: float=wave[i]/peak*level*minf(1.0,(last-i)/(RATE*.03))
		pcm.encode_s16(i*2,int(clampf(v,-1,1)*30000))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	stream.data=pcm
	if stream.save_to_wav("res://audio/"+id+".wav")!=OK: push_error("Audio generation failed: "+id)
