class_name HitData
extends RefCounted
## Everything one attack tells the thing it strikes. Created by a Hitbox (or by the older
## receive_hit() call) and handed to the target's Hurtbox.
enum Result {HIT, BLOCKED, PARRIED, IGNORED, CLASHED}
## Health takes only whole points off and keeps the rest for the next blow (CourierHealth).
var damage: float=1.0
## Horizontal push direction, normally the attacker's facing.
var direction:=Vector2.RIGHT
## Extra push for the target, in px/s; 0 keeps the target's own default.
var knockback: float=0.0
## The push for the body of somebody this blow kills, where it is meant to fly further (px/s).
var fling: float=0.0
## How much this hit fills a boss's stagger meter.
var stagger: float=0.0
## Breaks a raised guard (umbrella, armour) instead of being blocked by it.
var guard_break: bool=false
## Whether the player's parry can deflect it. Ground-wide hazards are not parryable.
var parryable: bool=true
## The attacker, told through on_parried() when its attack is deflected.
var source: Node=null
## Free label for effects and sound: "cut", "heavy", "skill", "wind", "enemy", "hazard". A "skill" is paid with
## Spirit, so it gives none.
var kind: String="enemy"
## The two fighters stand still for this long (s) when it lands (0 = not at all). See HitFreeze.
var freeze: float=0.0
## The cut of the katana it comes from, with all its numbers; null for everything else.
var cut: KatanaCut=null
## Push on the attacker himself when it lands, in px/s (0 = none).
var recoil: float=0.0
## The mark the ronin's blade leaves where it lands: its slant (degrees, facing right) and length (px).
var mark_angle: float=0.0
var mark_length: float=70.0
## Ignores dodge invulnerability (a dash cannot pass through it); only a parry answers it.
var pierce: bool=false
## Finds its way past a raised guard without breaking it (a mastered kunai).
var sure: bool=false
## A dash that merely passes by (the Shadow Step): a raised guard or a sleeping statue lets it go
## without answering it.
var passing: bool=false
## He ran right through his foe with it (the Shadow Step, the Dash Slash).
var through: bool=false
## A thrown blade (a kunai): a ready foe can knock it out of the air.
var thrown: bool=false
## Comes down from above (a Falling Cut): a guardian who meets it often learns to strike upward.
var from_above: bool=false
## Throws the foe into the air at this speed (px/s): see Tumble. A guardian only when its stagger bar is full.
var launch: float=0.0
## A foe that is in the air already does not fall for this long (s).
var hang: float=0.0
## Drives a foe that is in the air down at this speed (px/s).
var drive: float=0.0
## Strikes only living foes: the things on the road (a lantern, a bell) let it pass.
var foes_only: bool=false
## Goes round him (the Whirlwind): everybody is driven away from the middle of the box, not one way.
var outward: bool=false
## Waits for a foe that is still safe from the last blow, instead of passing it by.
var patient: bool=false
## Seconds an ordinary enemy stays frozen; a guardian staggers sooner instead.
var chill: float=0.0

static func make(damage_value: float,direction_value: Vector2,source_node: Node=null,can_parry: bool=true) -> HitData:
	var hit:=HitData.new()
	hit.damage=damage_value
	hit.direction=direction_value
	hit.source=source_node
	hit.parryable=can_parry
	return hit
