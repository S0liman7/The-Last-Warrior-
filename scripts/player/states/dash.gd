extends PlayerState
## A short, fast dash with invulnerability frames and an afterimage trail. Gravity is held
## off for its length; a wall stops it early. The cooldown lives on the player (0.6 s).
func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	p.dash_cooldown_left=p.dash_cooldown
	if not p.is_on_floor(): p.air_dashes-=1
	p.invulnerable_left=maxf(p.invulnerable_left,p.dash_duration)
	p.katana.deactivate()
	p.velocity=Vector2(p.facing*p.dash_speed,0)
	p.effects.begin_dash()
	p.visual.play_anim(&"dash",true)
	Sound.play("dash",-8)
	p.dashed.emit()

func physics_update(_delta: float) -> void:
	var p=player
	p.velocity=Vector2(p.facing*p.dash_speed,0)
	var blocked: bool=p.is_on_wall() and elapsed>.02
	if elapsed>=p.dash_duration or blocked:
		# A wall stops the dash dead; on the ground it ends crisply at running speed; in the
		# air its speed carries on and bleeds off through normal steering, which is what lets
		# an air dash clear the wider gaps.
		if blocked: p.velocity.x=0.0
		elif p.is_on_floor(): p.velocity.x=p.facing*p.move_speed
		settle()

func exit() -> void:
	player.effects.end_dash()
