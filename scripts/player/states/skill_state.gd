class_name SkillState
extends PlayerState
## What the three skills share: the Wind Blade (wind_blade.gd), the Dash Slash (dash_slash.gd) and the Whirlwind
## (whirlwind.gd). Each works on the ground and in the air, and is paid with Spirit in the moment it strikes: a
## blow that stops him before that costs him nothing. A skill gives no Spirit back. The first one he uses in
## the air gives him one more air combo until he lands. All their numbers are in data/katana (SkillCut).
@export var cut: SkillCut
## Whether it has been paid for: from then on it cannot be taken back.
var spent: bool=false

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	spent=false
	if p.input_x()!=0: p.facing=int(p.input_x())
	p.cut_landed=false
	p.combo_left=0.0
	p.katana.deactivate()

## Until it strikes he can still turn round.
func turn() -> void:
	if player.input_x()==-player.facing: player.facing=-player.facing

func spend() -> void:
	spent=true
	player.pay(KI_NAMES[String(name)])
	player.renew_air_combo()

## The blow of the skill. No parry and no crossed blade answers it.
func blow() -> HitData:
	var hit: HitData=player.make_cut_hit(cut)
	hit.kind="skill"
	hit.parryable=false
	return hit

func brake(delta: float) -> void: player.velocity.x=move_toward(player.velocity.x,0.0,player.deceleration*delta)

## In the air he rises on as far as his leap carries him, but he does not fall.
func hover(delta: float) -> void:
	var p=player
	if p.is_on_floor() or p.velocity.y<0.0: p.fall(delta)
	else: p.velocity.y=0.0

## The recovery: true when something else has begun. `rest` seconds of it are over.
func leave(rest: float) -> bool:
	var p=player
	if try_escapes(): return true
	if p.can_ground_jump():
		machine.change("Jump")
		return true
	if p.jump_buffer>0.0 and p.can_second_jump():
		machine.change("Jump",{"double":true})
		return true
	return try_attacks(not p.is_on_floor(),rest>=cut.chain_after)

func exit() -> void: player.katana.deactivate()

## A whole combo may follow: on the ground, and in the air after the first skill he uses there.
func cuts_ahead() -> int:
	var p=player
	var whole: int=p.AIR_COMBO.size()
	return whole if p.is_on_floor() or not (spent or p.spare_combo) else clampi(p.air_cuts_left(),1,whole)

## In the air a jump waits for the end of the skill only if there is a second jump to make.
func keeps(action: String) -> bool:
	return super(action) and (action!="jump" or player.is_on_floor() or player.can_second_jump())

func stands_firm() -> bool: return true
func part() -> String: return cut.part_at(elapsed)
func times() -> Array[float]: return [cut.startup,cut.active,cut.recovery]
