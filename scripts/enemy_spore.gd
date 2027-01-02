extends "res://scripts/boss_hazard.gd"
## Reuses the marked hazard lifecycle, with a separate regular-enemy group and owner.
var emitter: WeakRef
func _ready() -> void:
	super()
	remove_from_group("boss_dangers")
	add_to_group("enemy_dangers")
	emitter=spec.get("emitter")
func owner_of_it() -> Node: return emitter.get_ref()
func _physics_process(delta: float) -> void:
	if emitter==null or not is_instance_valid(emitter.get_ref()) or emitter.get_ref().health.dead:
		cancel()
		return
	super(delta)
