extends PlayerState
## Raise the blade for a short window. A parryable hit from in front, inside the window, is
## deflected: no damage, both men stand still for a long moment, and sparks fly; the attacker is stunned and
## Ki fills. A riposte (attack or dash) may follow at once. A missed parry has a short recovery
## and then a cooldown, so it cannot be held up like a shield.
@export var window: float=0.15
@export var recovery: float=0.24
@export var cooldown: float=0.3
## He and the one whose blow he has turned stand still for this long (s).
@export var stop: float=0.18
@export var success_invulnerability: float=0.35
var succeeded: bool=false
## Attackers already deflected during this parry, so one blow is rewarded once.
var deflected_ids: Array[int]=[]

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	p.take("parry")
	succeeded=false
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
	p.freeze(stop,[p,hit.source])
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
	if succeeded:
		if p.wants("attack") and start_cut(p.presses.first("attack"),not p.is_on_floor()): return
		if p.wants_dash(true):
			machine.change("Dash")
			return
	if elapsed>=window+recovery: settle()

func exit() -> void:
	if not succeeded: player.parry_cooldown_left=cooldown

func part() -> String: return "active" if parrying() else "recovery"
func keeps(action: String) -> bool: return action!="jump"
