extends PlayerState
## The slam: the Falling Cut (down + attack in the air). He hangs in the air for a moment, then he drops with
## the blade before him. A foe in the air is driven down with him, and where he lands a shockwave runs a few
## steps to both sides. One slam strikes each foe once: with the blade, or else with the shockwave. A dash
## breaks off the landing at once, a jump only when he has found his feet (KatanaCut.chain_after).
##
## Thorns, and the lanterns over deep water, still throw him back up with his air moves ready again: parts of
## the road are built on that. A foe no longer does, so nobody can stay in the air from one head to the next.
const WAVE:=preload("res://scripts/earth_wave.gd")
@export var cut: KatanaCut=preload("res://data/katana/falling_cut.tres")
@export var drop_speed: float=820.0
## How hard the pause at the top stops him (px/s²).
@export var hang_braking: float=14000.0
## Upward speed after thorns or a lantern (px/s).
@export var bounce: float=500.0
## Physics layer of the spikes, and how far under his feet the point feels for them (px).
@export_flags_2d_physics var spike_mask: int=128
@export var point_reach: float=30.0
## Lanterns and bells only answer the point of the blade, straight under him (px, facing right).
@export var point_size:=Vector2(40,48)
@export var point_offset:=Vector2(4,-8)
## "hang", "drop" or "land".
var phase: String="hang"
var landed_at: float=0.0
## The point has struck a lantern or a bell: it stops him for one frame, and then it throws him up.
var thrown: bool=false
var point:=RectangleShape2D.new()

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	p.cut_landed=false
	thrown=false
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
			p.velocity.y=move_toward(p.velocity.y,0.0,hang_braking*delta)
			p.visual.frame=0 if elapsed<cut.startup*.5 else 1
			if elapsed>=cut.startup: _drop()
		"drop":
			# Straight down with the one he has met; else he can still choose where to land.
			if p.cut_landed: p.velocity.x=move_toward(p.velocity.x,0.0,p.deceleration*delta)
			else: p.run(delta,.6,false)
			p.velocity.y=drop_speed
			p.visual.frame=2+int(elapsed*18.0)%4
			if thrown or _over_spikes(delta): _bounce()
			elif _on_a_thing():
				thrown=true
				p.velocity.y=0.0
			elif p.is_on_floor(): _land()
			elif p.wants_dash(true): machine.change("Dash")
			elif p.pressed("jump") and p.has_skill("double_jump") and p.air_jumps>0: machine.change("Jump",{"double":true})
		"land":
			p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*delta)
			p.fall(delta)
			var age: float=elapsed-landed_at
			p.visual.frame=mini(9,6+int(age/cut.recovery*4.0))
			if try_escapes(): return
			if age>=cut.chain_after and p.can_ground_jump(): machine.change("Jump")
			elif age>=cut.recovery: settle()

func _hit() -> HitData:
	var hit: HitData=player.make_cut_hit(cut)
	hit.from_above=true
	return hit

func _drop() -> void:
	var p=player
	phase="drop"
	var hit:=_hit()
	hit.foes_only=true
	# The blow is felt when they strike the ground together (_land).
	hit.freeze=0.0
	p.katana.activate(Vector2(cut.hitbox_offset.x*p.facing,cut.hitbox_offset.y),cut.hitbox_size,hit)
	p.effects.swing(p.facing,cut)
	p.effects.ghosting=true
	Sound.play(cut.sound,-9,cut.pitch)

# --- Up again -------------------------------------------------------------------------------------
## The point of the blade meets spikes before his feet do.
func _over_spikes(delta: float) -> bool:
	var at: Vector2=player.global_position+Vector2(0,point_reach*.5+drop_speed*delta)
	if _touched(Vector2(30,point_reach),at,spike_mask).is_empty(): return false
	Sound.play("guard_block",-9,1.2)
	return true

## The point has struck a lantern or a bell.
func _on_a_thing() -> bool:
	var p=player
	for found in _touched(point_size,p.global_position+Vector2(point_offset.x*p.facing,point_offset.y),p.katana.target_mask):
		var thing=found.collider
		if not thing is DeliveryHurtbox or not thing.get_parent().is_in_group("road_traps"): continue
		var hit:=_hit()
		hit.freeze=.05
		var result: int=thing.take_hit(hit)
		if result!=HitData.Result.HIT: continue
		p.katana.landed.emit(thing,hit,result)
		return true
	return false

func _touched(size: Vector2,at: Vector2,mask: int) -> Array[Dictionary]:
	point.size=size
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=point
	query.transform=Transform2D(0.0,at)
	query.collision_mask=mask
	query.collide_with_areas=true
	query.collide_with_bodies=false
	return player.get_world_2d().direct_space_state.intersect_shape(query,4)

func _bounce() -> void:
	var p=player
	p.refresh_air_moves()
	p.effects.spring(p.global_position)
	machine.change("Jump",{"bounce":bounce})

# --- The ground -----------------------------------------------------------------------------------
func _land() -> void:
	var p=player
	phase="land"
	landed_at=elapsed
	# He and whoever he has brought down with him stand still for a moment.
	if p.cut_landed: p.freeze(cut.freeze_time,[p]+p.katana.victims())
	_shake_the_ground()
	p.katana.deactivate()
	p.effects.ghosting=false
	Sound.play(cut.land_sound,-3.0 if p.cut_landed else -10.0)
	p.jolted.emit(cut.shake if p.cut_landed else cut.shake*.5)
	for side: float in [-1.0,1.0]: p.scuffed.emit(side,1.0)

## The shockwave strikes everybody near by whom the blade has not struck already. No Ki comes of it.
func _shake_the_ground() -> void:
	var p=player
	if cut.wave_reach<=0.0: return
	var wave=WAVE.new()
	wave.source=p
	wave.kind="shock"
	wave.guard_break=false
	wave.launch=0.0
	wave.damage=p.power(cut.wave_damage)
	wave.outer_damage=wave.damage
	# Once the Trial of the Falling Leaf is won, the ground strikes as hard as the blade.
	if Progress.mastered("falling_cut"): wave.damage=p.power(cut.damage)
	wave.core=cut.wave_reach
	wave.stagger=cut.stagger*.5
	wave.knockback=cut.wave_push
	wave.reach=cut.wave_reach
	wave.height=36.0
	wave.freeze=cut.freeze_time
	wave.run_time=.1
	wave.linger=.24
	wave.struck.assign(p.katana.struck)
	wave.position=p.position
	p.get_parent().add_child(wave)

func exit() -> void:
	player.katana.deactivate()
	player.effects.ghosting=false

func stands_firm() -> bool: return true
func part() -> String: return {"hang":"startup","drop":"active","land":"recovery"}[phase]
