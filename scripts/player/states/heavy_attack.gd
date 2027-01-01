extends PlayerState
## Iaido Strike. Hold to charge in a low stance; release for one fast drawing cut that carries
## the ronin forward and breaks guards. Ki is spent on release; releasing too early cancels.
@export var min_charge: float=0.22
@export var full_charge: float=0.75
@export var release_speed: float=760.0
@export var release_time: float=0.13
@export var recovery: float=0.28
@export var damage: int=3
@export var full_damage: int=5
@export var hitbox_size:=Vector2(120,36)
@export var hitbox_offset:=Vector2(34,-30)
@export var knockback: float=320.0
@export var stagger: float=45.0
@export var hit_stop: float=0.08
## The crescent that rides ahead of him (see KatanaCut), and the length of the mark it leaves.
@export var arc_from: float=-1.0
@export var arc_to: float=1.0
@export_range(0.1,1.0) var arc_body: float=0.45
@export var mark_length: float=130.0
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
			if released_early and charge>=min_charge:
				if p.pay("iaido"): _release()
				else: settle()
		"release":
			p.velocity=Vector2(p.facing*release_speed,0)
			if elapsed-phase_start>=release_time or (p.is_on_wall() and elapsed-phase_start>.02):
				p.katana.deactivate()
				p.effects.ghosting=false
				phase="recover"
				phase_start=elapsed
		"recover":
			p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*1.5*delta)
			p.fall(delta)
			if elapsed-phase_start>=recovery: settle()

func _release() -> void:
	var p=player
	phase="release"
	phase_start=elapsed
	var strength: float=charge/full_charge
	var hit:=HitData.make(p.power(int(round(lerpf(damage,full_damage,strength)))),Vector2(p.facing,0),p,true)
	hit.guard_break=true
	hit.knockback=knockback
	hit.stagger=stagger
	hit.kind="heavy"
	hit.freeze=hit_stop
	hit.mark_length=mark_length
	var cold: bool=p.has_skill("frozen_cut")
	if cold:
		hit.chill=chill
		hit.stagger+=chill_stagger
	p.katana.activate(Vector2(hitbox_offset.x*p.facing,hitbox_offset.y),hitbox_size,hit)
	p.invulnerable_left=maxf(p.invulnerable_left,release_time)
	p.effects.charge(-1)
	p.effects.iaido(p.global_position,p.facing,cold)
	p.effects.slash(p.facing,arc_from,arc_to,arc_body,cold)
	# The drawing cut is the ronin's fastest move: it leaves afterimages like the dash.
	p.effects.ghosting=true
	p.visual.play_anim(&"heavy_attack",true)
	p.visual.frame=1
	Sound.play("iaido",-4)

func exit() -> void:
	player.katana.deactivate()
	player.effects.charge(-1)
	player.effects.ghosting=false

func part() -> String: return {"charge":"startup","release":"active","recover":"recovery"}[phase]
