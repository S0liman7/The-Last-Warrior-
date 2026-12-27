extends PlayerState
## Rising. Releasing jump early cuts the height. A wall jump briefly locks steering so the
## push away from the wall is not cancelled at once; a second jump plays a somersault. A Falling
## Cut that strikes something throws him back up through here as well.
@export var wall_jump_lock: float=0.16
var lock: float=0.0
var bounced: bool=false

func enter(_previous: String,data: Dictionary) -> void:
	var p=player
	lock=0.0
	bounced=data.has("bounce")
	if bounced:
		p.velocity.y=-float(data.bounce)
		p.consume_jump()
		p.visual.play_anim(&"jump",true)
		return
	if data.get("double",false):
		p.air_jumps-=1
		p.velocity.y=p.double_jump_velocity
		p.visual.somersault()
		Sound.play("jump",-6,1.3)
	elif data.get("wall",false):
		p.velocity=Vector2(-data.wall_dir*p.wall_jump_velocity.x,p.wall_jump_velocity.y)
		p.facing=-int(data.wall_dir)
		lock=wall_jump_lock
		Sound.play("wall_jump",-8)
	else:
		p.velocity.y=p.jump_velocity
		Sound.play("jump")
	p.consume_jump()
	p.wall_coyote=0.0
	p.visual.play_anim(&"jump",true)
	p.jumped.emit()

func physics_update(delta: float) -> void:
	var p=player
	if Input.is_action_just_released("jump") and p.velocity.y< -200 and not bounced: p.velocity.y*=p.jump_cut
	lock=maxf(0.0,lock-delta)
	if lock<=0.0: p.run(delta)
	p.fall(delta)
	p.visual.update_air(delta)
	if air_checks(): return
	if p.is_on_floor() and elapsed>.05: settle()
	elif p.velocity.y>=0: machine.change("Fall")
