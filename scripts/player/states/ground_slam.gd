extends PlayerState
## Earth Breaker (down + heavy in the air), learned from the iron ogre: the blade goes up over his
## head, he crashes down, and a shockwave runs along the ground to both sides. Costs Ki. Nothing
## can strike him while he falls.
const WAVE:=preload("res://scripts/earth_wave.gd")
@export var raise_time: float=.16
@export var drop_speed: float=940.0
@export var recovery: float=.34
@export var damage: int=3
## What the shockwave is worth further out than `core` px from the blow.
@export var outer_damage: int=2
@export var core: float=80.0
@export var stagger: float=40.0
## How far the shockwave runs to each side (px).
@export var reach: float=170.0
## "raise", "drop" or "land".
var phase: String="raise"
var landed_at: float=0.0

func enter(_previous: String,_data: Dictionary) -> void:
	var p=player
	phase="raise"
	p.pay("earth_breaker")
	if p.input_x()!=0: p.facing=int(p.input_x())
	p.katana.deactivate()
	p.visual.play_anim(&"slam",true)
	p.visual.pause()
	Sound.play("iaido_charge",-12,1.3)

func physics_update(delta: float) -> void:
	var p=player
	match phase:
		"raise":
			p.velocity=Vector2(move_toward(p.velocity.x,0,1600*delta),move_toward(p.velocity.y,-40.0,5200*delta))
			p.visual.frame=mini(2,int(elapsed/raise_time*3.0))
			if elapsed>=raise_time:
				phase="drop"
				p.invulnerable_left=maxf(p.invulnerable_left,.06)
				p.effects.ghosting=true
				Sound.play("heavy_swing",-8)
		"drop":
			p.run(delta,.35,false)
			p.velocity.y=drop_speed
			p.invulnerable_left=maxf(p.invulnerable_left,.06)
			p.visual.frame=3+int(elapsed*20.0)%2
			if p.is_on_floor(): _strike_ground()
		"land":
			p.velocity.x=move_toward(p.velocity.x,0,p.deceleration*delta)
			p.fall(delta)
			var age: float=elapsed-landed_at
			p.visual.frame=mini(11,5+int(age/recovery*7.0))
			if age>=recovery*.5 and p.wants_dash(true): machine.change("Dash")
			elif age>=recovery*.6 and p.can_ground_jump(): machine.change("Jump")
			elif age>=recovery: settle()

func _strike_ground() -> void:
	var p=player
	phase="land"
	landed_at=elapsed
	p.effects.ghosting=false
	p.invulnerable_left=maxf(p.invulnerable_left,.12)
	var wave=WAVE.new()
	wave.source=p
	wave.damage=p.power(damage)
	wave.outer_damage=p.power(outer_damage)
	wave.core=core
	wave.stagger=stagger
	wave.reach=reach
	wave.position=p.position
	p.get_parent().add_child(wave)
	Sound.play("heavy_slam",-4)
	p.slammed.emit(p.global_position)

func exit() -> void:
	player.effects.ghosting=false

func part() -> String: return {"raise":"startup","drop":"active","land":"recovery"}[phase]
