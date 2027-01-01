extends PlayerState
## Falling Cut (down + attack in the air): he turns the blade under him and drops. Whatever it
## strikes, an enemy or a bed of spikes, throws him back up and makes his second jump, air dash and
## Rising Cut ready again, so a good player can stay in the air from one foe to the next. The first
## strike of a flight has his whole weight behind it; the ones after a bounce are lighter, until the
## Trial of the Falling Leaf has perfected the technique.
@export var cut: KatanaCut=preload("res://data/katana/falling_cut.tres")
@export var drop_speed: float=820.0
## Upward speed after striking something (px/s).
@export var bounce: float=500.0
## Physics layer of the spikes, and how far under his feet the point feels for them (px).
@export_flags_2d_physics var spike_mask: int=128
@export var point_reach: float=30.0
## What a strike is worth after a bounce, before he has touched the ground again.
@export var bounced_damage: int=1
## "hang", "drop" or "land".
var phase: String="hang"
var landed_at: float=0.0
var point:=RectangleShape2D.new()

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	p.cut_landed=false
	phase="hang"
	if p.input_x()!=0: p.facing=int(p.input_x())
	p.katana.deactivate()
	p.visual.play_anim(cut.animation,true)
	p.visual.pause()

func physics_update(delta: float) -> void:
	var p=player
	match phase:
		"hang":
			# Down and heavy, right behind a cut: he meant the Earth Breaker.
			if p.wants("heavy") and _ki_move(p.presses.first("heavy"),_heavy_move(p.aim_of("heavy"),true)): return
			p.run(delta,.7,false)
			p.velocity.y=move_toward(p.velocity.y,0.0,4200*delta)
			p.visual.frame=0 if elapsed<cut.startup*.5 else 1
			if elapsed>=cut.startup: _drop()
		"drop":
			p.run(delta,.6,false)
			p.velocity.y=drop_speed
			p.visual.frame=2+int(elapsed*18.0)%4
			if p.cut_landed or _over_spikes(delta): _bounce()
			elif p.is_on_floor(): _land()
			elif p.wants_dash(true): machine.change("Dash")
			elif p.pressed("jump") and p.has_skill("double_jump") and p.air_jumps>0: machine.change("Jump",{"double":true})
		"land":
			p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*delta)
			p.fall(delta)
			var age: float=elapsed-landed_at
			p.visual.frame=mini(9,6+int(age/cut.recovery*4.0))
			# The landing never holds up a dash or a jump.
			if p.wants_dash(): machine.change("Dash")
			elif p.can_ground_jump(): machine.change("Jump")
			elif age>=cut.recovery: settle()

func _drop() -> void:
	var p=player
	phase="drop"
	var hit: HitData=p.make_cut_hit(cut)
	hit.from_above=true
	if p.bounced and not Progress.mastered("falling_cut"): hit.damage=minf(hit.damage,p.power(bounced_damage))
	p.katana.activate(Vector2(cut.hitbox_offset.x*p.facing,cut.hitbox_offset.y),cut.hitbox_size,hit)
	p.effects.swing(p.facing,cut)
	p.effects.ghosting=true
	Sound.play(cut.sound,-9,.95)

## The point of the blade meets spikes before his feet do.
func _over_spikes(delta: float) -> bool:
	var p=player
	point.size=Vector2(30,point_reach)
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=point
	query.transform=Transform2D(0.0,p.global_position+Vector2(0,point_reach*.5+drop_speed*delta))
	query.collision_mask=spike_mask
	query.collide_with_areas=true
	query.collide_with_bodies=false
	if p.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty(): return false
	Sound.play("guard_block",-9,1.2)
	return true

func _bounce() -> void:
	var p=player
	p.refresh_air_moves()
	if p.cut_landed: p.bounced=true
	p.effects.spring(p.global_position)
	machine.change("Jump",{"bounce":bounce})

func _land() -> void:
	var p=player
	phase="land"
	landed_at=elapsed
	p.katana.deactivate()
	p.effects.ghosting=false
	Sound.play("stone_land",-16,1.3)

func exit() -> void:
	player.katana.deactivate()
	player.effects.ghosting=false

func part() -> String: return {"hang":"startup","drop":"active","land":"recovery"}[phase]
