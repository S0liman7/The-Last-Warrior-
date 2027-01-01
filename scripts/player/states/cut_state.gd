class_name CutState
extends PlayerState
## One cut of the katana. Every cut is a state of its own: Cut1, Cut2 and Cut3 on the ground (ground_cut.gd),
## the launcher RisingCut (rising_cut.gd), and AirCut1, AirCut2 and AirCut3 in the air (air_cut.gd). This is
## what they share. A cut has three parts:
##   startup    he draws back; until the blade is out he can still turn round
##   active     the blade is out: its hitbox is on, and it strikes each foe once
##   recovery   he can break off into a dash, a parry, a jump, a skill or the next cut
## How long they last, how hard the cut strikes and how far it carries him is in its resource (KatanaCut,
## in data/katana), which the Inspector shows here.
@export var cut: KatanaCut
## Whether the blade has been out in this cut (another blade may have ended it early), and whether it
## has rung on a wall.
var drawn: bool=false
var rang: bool=false

# --- What each cut fills in -----------------------------------------------------------------------
## Called before anything is shown. `previous` is the state he comes from.
func begin(_previous: String) -> void: pass
## The strip that shows it.
func strip() -> StringName: return cut.animation
## Moves him under the cut.
func move(_delta: float) -> void: pass
## His weight under the cut.
func sink(delta: float) -> void: player.fall(delta)
## Whether his legs are running under the cut.
func running() -> bool: return false
## Until the blade is out he can still choose the side it goes to.
func turn() -> void: player.facing=-player.facing
## Whether a wall within reach turns the blade.
func rings_on_walls() -> bool: return true
## The recovery: true when something else has begun.
func leave() -> bool: return false
## The cut is over.
func finish() -> void: settle()

# --- What every cut does --------------------------------------------------------------------------
func enter(previous: String,_data: Dictionary) -> void:
	var p=player
	drawn=false
	rang=false
	if p.input_x()!=0: p.facing=int(p.input_x())
	begin(previous)
	p.cut_landed=false
	p.combo_left=0.0
	p.katana.deactivate()
	p.visual.play_anim(strip(),true)
	p.visual.update_cut(0.0,0.0,running())
	Sound.play(cut.sound,-8,cut.pitch)

func physics_update(delta: float) -> void:
	var p=player
	# (The Swallow's Wing omamori: the whole cut runs faster, its picture with it.)
	elapsed+=delta*(p.omamori.cut_speed-1.0)
	if elapsed<=p.aim_grace and not p.cut_landed:
		# Up or down came a moment after the button: this was meant to be another cut.
		var meant: String=aimed_cut(p.presses.answered["attack"].aim if p.presses.answered.has("attack") else 0,not p.is_on_floor())
		if not meant.is_empty() and meant!=machine.state_name:
			machine.change(meant)
			return
	var now: String=part()
	if now=="startup" and p.input_x()==-p.facing: turn()
	move(delta)
	sink(delta)
	p.visual.update_cut(delta,elapsed,running())
	if p.visual.stepped(): Sound.play("step",-15)
	if now=="active": strike()
	elif p.katana.active: p.katana.deactivate()
	if now!="startup" and now!="active" and leave(): return
	if elapsed>=cut.duration(): finish()

## The blade is out. It is drawn once; if nobody is in the way, a wall within reach turns it.
func strike() -> void:
	var p=player
	if not drawn:
		drawn=true
		p.katana.activate(Vector2(cut.hitbox_offset.x*p.facing,cut.hitbox_offset.y),cut.hitbox_size,p.make_cut_hit(cut))
		p.effects.swing(p.facing,cut)
	elif rings_on_walls() and not rang and not p.cut_landed: rang=p.feel.strike_wall(cut.hitbox_offset.x+cut.hitbox_size.x*.5)

## He never runs, steps or flies into the one he is cutting. True when a foe has stopped him.
func stop_at_the_foe(delta: float) -> bool:
	var p=player
	var pace: float=p.velocity.x*p.facing
	if pace<=0.0: return false
	var room: float=p.feel.room_ahead(reach())
	if pace*delta<=room: return false
	p.velocity.x=p.facing*room/delta
	return true

## As far as the blade can strike at the end of the longest step (px).
func reach() -> float: return cut.hitbox_offset.x+cut.hitbox_size.x*.5+player.feel.longest_step

func exit() -> void:
	player.katana.deactivate()

func part() -> String: return cut.part_at(elapsed)
func times() -> Array[float]: return [cut.startup,cut.active,cut.recovery]
