extends PlayerState
## Iaido Strike. Hold to charge in a low stance; release for one fast drawing cut that carries
## the ronin forward and breaks guards. Ki is spent on release; a quick tap still draws the blade.
## Its numbers, like those of every cut: the start-up is the shortest charge, the active part the leap.
@export var cut: KatanaCut
## Seconds until the charge is full, and how deep the strike cuts then (KatanaCut.damage is the
## shortest charge).
@export var full_charge: float=0.75
@export var full_damage: float=5.0
## Frozen Cut: seconds an ordinary enemy stays frozen, and what a guardian's stagger gains.
@export var chill: float=1.8
@export var chill_stagger: float=15.0
## The Trial of Embers: how much faster the blade gathers its strength.
@export var mastered_speed: float=1.6
var phase: String="charge"
var charge: float=0.0
var phase_start: float=0.0
var full_signalled: bool=false
## A quick tap still cuts: the release waits for the minimum charge.
var released_early: bool=false

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	phase="charge"
	charge=0.0
	full_signalled=false
	released_early=false
	p.katana.deactivate()
	p.visual.play_anim(&"heavy_charge",true)
	Sound.play("iaido_charge",-10)

func physics_update(delta: float) -> void:
	var p=player
	match phase:
		"charge":
			p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*delta)
			p.fall(delta)
			charge=minf(full_charge,charge+delta*(mastered_speed if Progress.mastered("iaido") else 1.0))
			p.effects.charge(charge/full_charge)
			if charge>=full_charge and not full_signalled:
				full_signalled=true
				Sound.play("ki_ready",-10)
				p.visual.flash(.08,Color("ffe6a3"))
			if p.wants_dash(true):
				machine.change("Dash")
				return
			if not Input.is_action_pressed("heavy"): released_early=true
			if released_early and charge>=cut.startup:
				if p.pay("iaido"): _release()
				else: settle()
		"release":
			p.velocity=Vector2(p.facing*cut.lunge_speed,0)
			if elapsed-phase_start>=cut.active or (p.is_on_wall() and elapsed-phase_start>.02):
				p.katana.deactivate()
				p.effects.ghosting=false
				phase="recover"
				phase_start=elapsed
		"recover":
			p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*1.5*delta)
			p.fall(delta)
			if p.wants_dash(): machine.change("Dash")
			elif elapsed-phase_start>=cut.recovery: settle()

func _release() -> void:
	var p=player
	phase="release"
	phase_start=elapsed
	var hit: HitData=p.make_cut_hit(cut)
	# The longer he has charged, the deeper it cuts (in whole points).
	hit.damage=p.power(roundf(lerpf(cut.damage,full_damage,charge/full_charge)))
	hit.guard_break=true
	hit.kind="heavy"
	var cold: bool=p.has_skill("frozen_cut")
	if cold:
		hit.chill=chill
		hit.stagger+=chill_stagger
	p.katana.activate(Vector2(cut.hitbox_offset.x*p.facing,cut.hitbox_offset.y),cut.hitbox_size,hit)
	p.invulnerable_left=maxf(p.invulnerable_left,cut.active)
	p.effects.charge(-1)
	p.effects.iaido(p.global_position,p.facing,cold)
	p.effects.slash(p.facing,cut.arc_from,cut.arc_to,cut.arc_body,cold)
	# The drawing cut is the ronin's fastest move: it leaves afterimages like the dash.
	p.effects.ghosting=true
	p.visual.play_anim(cut.animation,true)
	p.visual.frame=1
	Sound.play(cut.sound,-4)

func exit() -> void:
	player.katana.deactivate()
	player.effects.charge(-1)
	player.effects.ghosting=false

## (He holds the charge for as long as he likes: a jump pressed meanwhile is forgotten as usual.)
func keeps(action: String) -> bool: return super(action) and not (phase=="charge" and action=="jump")
func part() -> String: return {"charge":"startup","release":"active","recover":"recovery"}[phase]
