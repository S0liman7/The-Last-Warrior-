class_name KatanaCut
extends Resource
## One cut of the katana combo. Timing, reach, damage and the forward lunge are all here, so
## each cut can be balanced in the Inspector without touching code.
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
@export_group("Lunge")
@export var lunge_speed: float=210.0
@export var lunge_time: float=0.10
@export_group("Effect on the target")
@export var damage: int=1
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
## Arc of the drawn slash, in radians, measured facing right.
@export var arc_from: float=-1.2
@export var arc_to: float=0.9
@export var arc_radius: float=46.0

func duration() -> float:
	return anticipation+active+recovery
