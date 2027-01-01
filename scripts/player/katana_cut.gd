class_name KatanaCut
extends Resource
## One cut of the katana combo. Timing, reach, damage and footwork are all here, so each cut can be
## balanced in the Inspector without touching code.
@export var animation: StringName=&"attack_1"
@export var sound: String="katana_1"
@export_group("Timing (seconds)")
@export var anticipation: float=0.06
@export var active: float=0.08
@export var recovery: float=0.14
## How far into recovery a queued press starts the next cut.
@export var chain_after: float=0.04
@export_group("Hitbox (px, facing right)")
@export var hitbox_size:=Vector2(70,30)
@export var hitbox_offset:=Vector2(40,-30)
@export_group("Footwork")
## Share of his running speed he keeps while he cuts: 1 runs on as if nothing had happened, 0 plants
## his feet (the third cut).
@export_range(0.0,1.0) var run_share: float=0.0
## The step forward of a cut made from a stand, and the leap of a planted one (px/s and seconds).
@export var lunge_speed: float=210.0
@export var lunge_time: float=0.10
## How hard the cut pushes him back when it lands (px/s, for CombatFeel.recoil_time seconds).
@export var recoil: float=0.0
@export_group("Effect on the target")
@export var damage: int=1
## The speed at which it throws an enemy of weight 1 (px/s). A heavier one moves less, a lighter one
## flies further (EnemyProfile.weight).
@export var knockback: float=120.0
@export var stagger: float=8.0
## Throws an ordinary enemy into the air at this speed (px/s); 0 leaves it on the ground.
@export var launch: float=0.0
## Lifts an ordinary enemy that is already in the air at this speed (px/s), so the next cut of an
## air combo can still reach it.
@export var hold_up: float=0.0
## Real-time freeze when the cut lands, 0.04 to 0.08 s.
@export var hit_stop: float=0.05
@export_group("Slash effect")
## The crescent bends along this arc (radians, facing right: 0 is ahead, negative is up). Its size
## is not set here: it always fills the hitbox.
@export var arc_from: float=-1.2
@export var arc_to: float=0.9
## Thickness of the crescent; 1 is a full half-moon.
@export_range(0.1,1.0) var arc_body: float=0.6
## The mark it leaves on a body: its slant (degrees, facing right: positive goes down) and length (px).
@export_range(-90.0,90.0) var mark_angle: float=0.0
@export var mark_length: float=70.0

func duration() -> float:
	return anticipation+active+recovery
