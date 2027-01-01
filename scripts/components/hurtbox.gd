class_name DeliveryHurtbox
extends Area2D
## The one way damage enters an actor. Shared by the player, enemies and bosses. It asks the
## owner, in order: can you parry this? is your own blade in its way? does your guard block it? do
## you accept hits now? are you invulnerable? Only then does Health take the damage.
signal struck(hit: HitData,amount: float)
@export var health_path: NodePath = NodePath("../Health")
## Things on the road that only answer a blow (a bell, a lantern) have no health.
@onready var health: CourierHealth = get_node_or_null(health_path)

func take_hit(hit: HitData) -> int:
	var actor := get_parent()
	if hit.foes_only and actor.is_in_group("road_traps"): return HitData.Result.IGNORED
	if hit.parryable and actor.has_method("try_parry") and actor.try_parry(hit):
		if is_instance_valid(hit.source) and hit.source.has_method("on_parried"): hit.source.on_parried(actor)
		return HitData.Result.PARRIED
	# Iron (the Iron Kettle): whatever strikes it rings off.
	if actor.has_method("rings_off") and actor.rings_off(hit): return HitData.Result.BLOCKED
	if actor.has_method("try_clash") and actor.try_clash(hit): return HitData.Result.CLASHED
	if hit.passing and (actor.get("state")=="dormant" or (actor.has_method("guarding") and actor.guarding() and hit.direction.x*actor.facing< -.1)):
		return HitData.Result.IGNORED
	if not hit.guard_break and not hit.sure and actor.has_method("accepts_directional_hit") and not actor.accepts_directional_hit(hit.direction):
		return HitData.Result.BLOCKED
	if hit.thrown and not hit.sure and actor.has_method("turns_aside") and actor.turns_aside(hit):
		return HitData.Result.BLOCKED
	if actor.has_method("accepts_hit") and not actor.accepts_hit():
		if actor.get("active") and not actor.has_method("accepts_directional_hit"): Sound.play("staff_guard",-20)
		return HitData.Result.IGNORED
	if not hit.pierce and actor.has_method("is_invulnerable") and actor.is_invulnerable():
		return HitData.Result.IGNORED
	# Armour may turn some or all of the damage (a blow it absorbs still counts as landed).
	var amount: float=actor.adjust_damage(hit) if actor.has_method("adjust_damage") else hit.damage
	if amount>0 and health!=null and not health.damage(amount, hit.direction): return HitData.Result.IGNORED
	if actor.has_method("on_hit"): actor.on_hit(hit)
	struck.emit(hit,amount)
	return HitData.Result.HIT

## The older call used by enemy strikes, hazards and projectiles: true when damage landed.
func receive_hit(amount: float, direction: Vector2, source: Node = null, parryable: bool = true) -> bool:
	return take_hit(HitData.make(amount,direction,source,parryable))==HitData.Result.HIT
