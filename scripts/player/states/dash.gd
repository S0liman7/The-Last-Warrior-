extends PlayerState
## A short, fast dash with invulnerability frames and an afterimage trail. The world freezes for an
## instant as he coils, then he goes. Gravity is held off for its length; a wall stops it early.
## The cooldown lives on the player (0.6 s).
var direction:=Vector2.RIGHT

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	p.take("dash")
	p.dash_cooldown_left=p.dash_cooldown
	if not p.is_on_floor(): p.air_dashes-=1
	p.invulnerable_left=maxf(p.invulnerable_left,p.dash_duration)
	p.katana.deactivate()
	direction=p.dash_direction()
	if direction.x!=0: p.facing=int(signf(direction.x))
	p.velocity=direction*p.dash_speed
	p.effects.begin_dash()
	p.visual.play_anim(&"dash",true)
	p.visual.dash_tilt=direction.angle() if direction.x>=0 else Vector2(-direction.x,-direction.y).angle()
	if direction.x==0: p.visual.dash_tilt=direction.y*PI*.5*p.facing
	Sound.play("dash",-8)
	p.dashed.emit()
	if p.dash_freeze>0:
		# He coils on the spot for this one frame while the world freezes; the dash itself keeps
		# its full length.
		var tick: float=p.get_physics_process_delta_time()
		elapsed=-tick
		p.invulnerable_left+=tick
		p.velocity=Vector2.ZERO
		p.hit_stop.emit(p.dash_freeze,.05)

func physics_update(_delta: float) -> void:
	var p=player
	p.velocity=direction*p.dash_speed
	p.visual.update_dash(elapsed/p.dash_duration,p.is_on_floor())
	var blocked: bool=p.is_on_wall() and elapsed>.02
	if elapsed>=p.dash_duration or blocked:
		# A wall stops the dash dead; on the ground it ends a little above running speed and eases
		# down to it; in the air its speed carries on and bleeds off through normal steering, which
		# is what lets an air dash clear the wider gaps.
		if blocked: p.velocity.x=0.0
		elif p.is_on_floor():
			p.velocity.x=signf(direction.x)*p.move_speed*p.dash_carry
			p.scuffed.emit(p.facing,.8)
		# An upward dash keeps only part of its lift.
		if direction.y<0: p.velocity.y=direction.y*p.dash_speed*.45
		settle()

func exit() -> void:
	player.effects.end_dash()
	player.visual.dash_tilt=0.0
