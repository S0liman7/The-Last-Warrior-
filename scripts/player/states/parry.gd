extends PlayerState
## Raise the blade for a short window. A parryable hit from in front, inside the window, is
## deflected: no damage, a slow-motion hit-stop and sparks; the attacker is stunned and Ki
## fills. A riposte (attack or dash) may follow at once. A missed parry has a short recovery
## and then a cooldown, so it cannot be held up like a shield.
@export var window: float=0.15
@export var recovery: float=0.24
@export var cooldown: float=0.3
@export var slow_motion: float=0.22
@export var slow_scale: float=0.2
@export var success_invulnerability: float=0.35
var succeeded: bool=false
## Attackers already deflected during this parry, so one blow is rewarded once.
var deflected_ids: Array[int]=[]
var want_attack: bool=false
var want_dash: bool=false

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	p.take("parry")
	succeeded=false
	want_attack=false
	want_dash=false
	deflected_ids.clear()
	p.katana.deactivate()
	p.visual.play_anim(&"parry",true)
	Sound.play("parry_whiff",-12)

func parrying() -> bool:
	return elapsed<=window+player.omamori.parry_window

func deflect(hit: HitData) -> void:
	var p=player
	var id: int=hit.source.get_instance_id() if is_instance_valid(hit.source) else 0
	if id!=0 and deflected_ids.has(id): return
	deflected_ids.append(id)
	succeeded=true
	p.add_ki(p.ki_per_parry)
	p.invulnerable_left=maxf(p.invulnerable_left,success_invulnerability)
	p.hit_stop.emit(slow_motion,slow_scale)
	var at: Vector2=p.global_position+Vector2(p.facing*18,-36)
	p.effects.parry_spark(at)
	p.parried.emit(at)
	p.visual.play_anim(&"parry",true)
	p.visual.frame=3
	Sound.play("parry",-2)

func physics_update(delta: float) -> void:
	var p=player
	p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*delta)
	p.fall(delta)
	# Presses during the parry are remembered; after a deflect they become an instant riposte.
	if p.pressed("attack"):
		want_attack=true
		p.take("attack")
	if p.pressed("dash"): want_dash=true
	if succeeded:
		if want_attack:
			machine.change(_cut_for(not p.is_on_floor()))
			return
		if want_dash and p.dash_available(true):
			machine.change("Dash")
			return
	if elapsed>=window+recovery: settle()

func exit() -> void:
	if not succeeded: player.parry_cooldown_left=cooldown

func part() -> String: return "active" if parrying() else "recovery"
