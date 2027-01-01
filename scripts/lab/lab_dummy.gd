extends "res://scripts/samurai_enemy.gd"
## The dummy of the test room: a straw target that takes every blow, tells CombatLab about it, and
## never dies.
signal struck(hit: HitData)

func on_hit(hit: HitData) -> void:
	super(hit)
	# Every blow finds it whole again.
	health.restore()
	health.immune_left=health.invulnerability
	struck.emit(hit)
