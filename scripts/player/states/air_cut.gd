extends CutState
## The cut in the air: no step, and he steers on under it. It can be repeated for as long as he is up.
## Share of his running speed that the keys still give him while he cuts.
@export_range(0.0,1.0) var steering: float=0.8

func move(delta: float) -> void: player.run(delta,steering,false)

func leave() -> bool:
	var p=player
	if try_escapes(): return true
	if p.is_on_floor():
		finish()
		return true
	if p.jump_buffer>0.0 and _second_jump():
		machine.change("Jump",{"double":true})
		return true
	return try_attacks(true,elapsed>=cut.duration())

func _second_jump() -> bool: return player.air_jumps>0 and player.has_skill("double_jump")

## A jump pressed under the cut waits for it only if there is a second jump to make.
func keeps(action: String) -> bool:
	return super(action) and (action!="jump" or _second_jump())
