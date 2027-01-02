extends "res://scripts/player/states/ground_cut.gd"
## The launcher: the Rising Cut (up + attack). With his feet on the ground he cuts straight up and throws the
## foe about as high as he can jump. If he still holds the button when the blade has struck, he rises with the
## foe; if he has let go, he stays on the ground. In the air the same cut carries him up, once in each jump.
## Upward speed of the leap, from the ground and in the air (px/s).
@export var ground_lift: float=628.0
@export var air_lift: float=430.0
## He rises if he holds the button for this long (s). The freeze of a cut that has landed counts as well: he leaves
## the ground in the same moment as the foe. If the launcher had to wait for the end of another cut, he may have
## let go by now.
@export var hold_time: float=0.15
## The push forward of the cut in the air (px/s and seconds).
@export var air_push: float=150.0
@export var air_push_time: float=0.12
## Share of his running speed that the keys give him in the leap.
@export_range(0.0,1.0) var steering: float=0.85
## The cut from the ground borrows the second cut of the combo until it has a strip of its own.
@export var standing_strip: StringName=&"attack_2"
## Whether the cut began in the air, whether he has left the ground with it, and whether that is settled.
var in_the_air: bool=false
var risen: bool=false
var settled: bool=false
var _just_risen: bool=false

func begin(previous: String) -> void:
	in_the_air=not player.is_on_floor()
	risen=false
	settled=in_the_air
	_just_risen=false
	super(previous)

func strip() -> StringName: return cut.animation if in_the_air or risen else standing_strip

func rings_on_walls() -> bool: return false
func running() -> bool: return not in_the_air and not risen and super()
func turn() -> void:
	if in_the_air: player.facing=-player.facing
	else: super()

# --- On the ground, and the leap ------------------------------------------------------------------
func move(delta: float) -> void:
	var p=player
	if risen:
		# The first step in the air goes forward with the blade; after that he steers as in any jump.
		if in_the_air and elapsed<cut.startup+air_push_time and p.input_x()!=-p.facing: p.velocity.x=p.facing*maxf(air_push,absf(p.velocity.x))
		else: p.run(delta,steering,false)
		stop_at_the_foe(delta)
	elif in_the_air:
		# He coils for a moment before he goes.
		p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*.5*delta)
		p.velocity.y=minf(p.velocity.y,60.0)
		if elapsed>=cut.startup: _rise(air_lift)
	else:
		super(delta)
		if not settled: _settle_it()

## Does he still hold the button? Then he goes up with the foe.
func _settle_it() -> void:
	var p=player
	var press: PressMemory.Press=p.presses.answered.get("attack")
	if press==null or p.feel.recoil_left>0.0:
		# A guard has thrown him back: there is nobody to rise with.
		settled=true
		return
	# (The clock of the cut stands still in the freeze, that of his finger does not.)
	var long_enough: bool=press.held>=hold_time
	if elapsed<hold_time and not (p.cut_landed and (long_enough or press.released)): return
	settled=true
	if long_enough or not press.released: _rise(ground_lift)

func _rise(lift: float) -> void:
	var p=player
	risen=true
	_just_risen=true
	p.velocity.y=-lift
	p.consume_jump()
	p.air_rises=0
	p.visual.play_anim(strip(),true)
	p.jumped.emit()

func sink(delta: float) -> void:
	# (His weight does not pull at him in the very moment of the leap.)
	if not _just_risen: super(delta)
	_just_risen=false

# --- What comes next ------------------------------------------------------------------------------
## Once the blade has passed, the leap is a jump like any other.
func part() -> String:
	var now: String=super()
	return "" if risen and now=="recovery" else now

## Up in the air the whole air combo is before him.
func cuts_ahead() -> int: return player.AIR_COMBO.size() if risen or not settled else 1

## The same cut from the ground again has to wait until this one is over.
func start_cut(press: PressMemory.Press,airborne: bool,ready: bool=true) -> bool:
	if not risen and not ready and aimed_cut(press.aim,airborne)=="RisingCut": return false
	return super(press,airborne,ready)

func leave() -> bool:
	if not risen: return super()
	if air_checks(): return true
	if not player.is_on_floor(): return false
	settle()
	return true

func finish() -> void:
	if risen and player.velocity.y<0.0 and not player.is_on_floor(): return
	super()
