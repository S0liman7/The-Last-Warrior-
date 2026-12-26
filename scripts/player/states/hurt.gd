extends PlayerState
## Knocked back by a hit. Health has already started its invulnerability; the sprite flashes.
@export var duration: float=0.26
@export var knockback:=Vector2(230,-212)

func enter(_previous: String,data: Dictionary) -> void:
	var p=player
	var direction: Vector2=data.get("direction",Vector2.ZERO)
	var side: float=signf(direction.x) if direction.x!=0 else -float(p.facing)
	p.velocity=Vector2(side*knockback.x,knockback.y)
	p.leaping=false
	p.katana.deactivate()
	p.effects.charge(-1)
	p.visual.play_anim(&"hurt",true)
	p.visual.flash(.12,Color.WHITE)
	Sound.play("hurt")

func physics_update(delta: float) -> void:
	var p=player
	p.velocity.x=move_toward(p.velocity.x,0,500*delta)
	p.fall(delta)
	if elapsed>=duration: settle()
