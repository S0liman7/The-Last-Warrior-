extends "res://tools/generate_night_audio.gd"
## Eight soft sounds of the small life, made with the instruments of the night parade's sounds.
## Run: Godot --headless --path . --script res://tools/generate_life_audio.gd
const LIFE: Dictionary={"flutter":[.5,.55],"rustle":[.45,.5],"chirp":[.42,.5],"caw":[.75,.6],"croak":[.5,.55],"plop":[.4,.6],"purr":[1.5,.6],"leaves":[.3,.5]}

func generate() -> void:
	for id: String in LIFE:
		rng.seed=("life_"+id).hash()
		wave=PackedFloat32Array()
		wave.resize(int(float(LIFE[id][0])*RATE))
		call("_"+id)
		_write(id,float(LIFE[id][1]))
	print("Generated ",LIFE.size()," sounds of the small life.")
	quit()

## A tone that slides from one pitch to another.
func _slide(at: float,length: float,from: float,to: float,gain: float) -> void:
	var start: int=int(at*RATE)
	var turn: float=0.0
	for i in range(start,mini(wave.size(),start+int(length*RATE))):
		var f: float=float(i-start)/RATE/length
		turn+=TAU*lerpf(from,to,f)/RATE
		wave[i]+=(sin(turn)+.25*sin(turn*2.0))*gain*sin(f*PI)

## Wings, quick at first.
func _flutter() -> void:
	for k in 7: _air(k*.062,.055,2.4*(1.0-k*.11),.30,.14)

## Something larger pushes off through the grass.
func _rustle() -> void:
	_air(0.0,.24,1.8,.5,.22,.8)
	_air(.12,.32,1.2,.4,.12,.9)
	_struck(.02,[[92,1.0,26.0]],.3,.1)

func _chirp() -> void:
	_slide(0.0,.06,3300.0,4300.0,.5)
	_slide(.09,.05,4300.0,3600.0,.42)
	_slide(.22,.07,3500.0,4600.0,.45)

func _caw() -> void:
	_throat(0.0,.26,560.0,430.0,.4,1150.0,1900.0,.45)
	_throat(.36,.32,540.0,390.0,.36,1100.0,1850.0,.5)
	_air(0.0,.24,.5,.5,.3)

func _croak() -> void:
	for k in 2: _throat(k*.23,.17,152.0,128.0,.42,640.0,1500.0,.85)

func _plop() -> void:
	_slide(.0,.09,260.0,820.0,.7)
	_air(.03,.3,1.1,.5,.10,.4)
	_slide(.16,.05,620.0,1150.0,.25)

## Breath in, breath out, and a small engine under both.
func _purr() -> void:
	for half in 2:
		var start: int=int(half*.75*RATE)
		var low: float=0.0
		for i in range(start,mini(wave.size(),start+int(.7*RATE))):
			var t: float=float(i-start)/RATE
			low=lerpf(low,rng.randf_range(-1,1),.09)
			var beat: float=pow(.5+.5*sin(TAU*(26.0 if half==0 else 23.0)*t),3.0)
			wave[i]+=(low*1.6+.4*sin(TAU*88.0*t))*beat*sin(clampf(t/.7,0,1)*PI)

func _leaves() -> void: _air(0.0,.3,1.6,.6,.3,.9)
