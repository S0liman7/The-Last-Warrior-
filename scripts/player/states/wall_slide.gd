extends PlayerState
## Sliding down a wall (learned after the second boss). Jump kicks off the wall; pushing away
## or losing the wall drops into a fall. Touching a wall refreshes the air dash and second jump.
var wall_dir: float=1.0
var dust_clock: float=0.0

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	wall_dir=-signf(p.get_wall_normal().x) if p.is_on_wall() else float(p.facing)
	p.facing=-int(wall_dir)
	p.air_dashes=1
	p.air_jumps=1
	p.wall_side=wall_dir
	dust_clock=0.0
	p.visual.play_anim(&"wall_slide")
	Sound.play("wall_slide",-14)

func physics_update(delta: float) -> void:
	var p=player
	p.velocity.x=wall_dir*30.0
	p.velocity.y=minf(p.velocity.y+p.gravity*delta,p.wall_slide_speed)
	p.facing=-int(wall_dir)
	p.wall_coyote=p.wall_coyote_time
	# His foot and hand drag against the wall and shake dust loose.
	dust_clock+=delta
	if dust_clock>=.09:
		dust_clock=0.0
		var room=p.get_parent()
		if room.get("fx")!=null: room.fx.dust(p.position+Vector2(wall_dir*10,-4),wall_dir,1,.4)
	if p.pressed("jump") or p.jump_buffer>0:
		machine.change("Jump",{"wall":true,"wall_dir":wall_dir})
		return
	if p.is_on_floor():
		p.wall_coyote=0.0
		machine.change("Idle")
		return
	if not p.is_on_wall() or p.input_x()==-wall_dir:
		machine.change("Fall")
		return
	try_actions(true)
