extends CutState
## A cut of the air combo: the states AirCut1, AirCut2 and AirCut3. He has three of them each time he leaves
## the ground, whether they land or not. Only the ground gives them back (Player.air_cuts_made), and once the
## first skill he uses in the air (Player.spare_combo).
##
## A cut that lands stops both from falling for a moment, him and the foe in the air (KatanaCut.hang_time). A
## cut that meets nobody only slows his fall a little.
## Share of his running speed that the keys still give him while he cuts.
@export_range(0.0,1.0) var steering: float=0.8
## Share of his weight that pulls him down under a cut that has met nobody.
@export_range(0.0,1.0) var slow_fall: float=0.7
## How hard he stops beside the foe his blade has met (px/s²).
@export var hang_braking: float=4000.0

func move(delta: float) -> void:
	var p=player
	# They hang there together.
	if p.hang_left>0.0: p.velocity.x=move_toward(p.velocity.x,0.0,hang_braking*delta)
	else: p.run(delta,steering,false)
	stop_at_the_foe(delta)

func sink(delta: float) -> void:
	var p=player
	var gliding: bool=p.velocity.y>0.0 and not p.cut_landed
	p.fall(delta*slow_fall if gliding else delta)

func strike() -> void:
	if not drawn: player.air_cuts_made+=1
	super()

func leave() -> bool:
	var p=player
	if try_escapes(): return true
	if p.is_on_floor():
		finish()
		return true
	if p.jump_buffer>0.0 and p.can_second_jump():
		machine.change("Jump",{"double":true})
		return true
	return try_attacks(true,elapsed>=cut.startup+cut.active+cut.chain_after)

## (The cut counts as made when the blade comes out.)
func cuts_ahead() -> int: return clampi(player.air_cuts_left()-(0 if drawn else 1),1,player.AIR_COMBO.size())

## A jump pressed under the cut waits for it only if there is a second jump to make.
func keeps(action: String) -> bool:
	return super(action) and (action!="jump" or player.can_second_jump())
