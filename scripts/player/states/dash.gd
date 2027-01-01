extends PlayerState
## A short, fast dash with invulnerability frames and an afterimage trail. The world freezes for an
## instant as he coils, then he goes. Gravity is held off for its length; a wall stops it early.
## The cooldown lives on the player (0.6 s). With the Shadow Step the dash also cuts whatever it
## passes through.
@export_group("Shadow Step")
@export var shadow_damage: int=1
@export var shadow_stagger: float=6.0
@export var shadow_reach:=Vector2(58,46)
@export_group("Shorter wait")
## The Trial of the Howling Wind: the next dash is ready after this share of the usual wait.
@export var mastered_cooldown: float=.6
## Whatever he wears and has mastered, he waits at least this long between two dashes (seconds).
@export var shortest_rest: float=.3
var direction:=Vector2.RIGHT
var started:=Vector2.ZERO

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	p.take("dash")
	p.dash_cooldown_left=maxf(minf(shortest_rest,p.dash_cooldown),p.dash_cooldown*p.omamori.dash_rest*(mastered_cooldown if Progress.mastered("air_dash") else 1.0))
	if not p.is_on_floor(): p.air_dashes-=1
	p.invulnerable_left=maxf(p.invulnerable_left,p.dash_duration)
	p.katana.deactivate()
	direction=p.dash_direction()
	started=p.global_position
	if direction.x!=0: p.facing=int(signf(direction.x))
	p.velocity=direction*p.dash_speed
	p.effects.begin_dash()
	p.visual.play_anim(&"dash",true)
	p.visual.dash_tilt=direction.angle() if direction.x>=0 else Vector2(-direction.x,-direction.y).angle()
	if direction.x==0: p.visual.dash_tilt=direction.y*PI*.5*p.facing
	Sound.play("dash",-8)
	p.dashed.emit()
	if p.has_skill("shadow_step"): _shadow_step()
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

## The blade is out and back in its scabbard before anyone sees it.
func _shadow_step() -> void:
	var p=player
	var hit:=HitData.make(p.power(shadow_damage),Vector2(p.facing,0),p,false)
	hit.stagger=shadow_stagger
	hit.knockback=40.0
	hit.kind="dash"
	hit.passing=true
	hit.through=true
	hit.freeze=.04
	p.katana.activate(Vector2(0,-26),shadow_reach,hit)

func exit() -> void:
	if player.katana.active: player.effects.shadow_line(started,player.global_position)
	player.katana.deactivate()
	player.effects.end_dash()
	player.visual.dash_tilt=0.0

func part() -> String: return "active"
## What he presses during a dash comes right after it. (A jump or another dash is remembered as anywhere else.)
func keeps(action: String) -> bool: return action not in ["dash","jump"]
