class_name KatanaCut
extends Resource
## The numbers of one attack with the katana: timing, reach, damage, footwork and freeze. Every attack has
## a file of its own in data/katana, so each can be tuned in the Inspector without touching code.
@export var animation: StringName=&"attack_1"
## The sound of the blade in the air. Pitch: 1 plays it as it is; more is higher.
@export var sound: String="katana_1"
@export_range(0.5,2.0) var pitch: float=1.0
## The sound of the blade when it strikes somebody, how loud it is (dB), and its pitch.
@export var hit_sound: String="katana_hit"
@export_range(-30.0,6.0) var hit_volume: float=-6.0
@export_range(0.5,2.0) var hit_pitch: float=1.0
@export_group("Timing (seconds)")
## He draws back. Until this is over he can still turn round.
@export var startup: float=0.06
## The blade is out: only now it can strike.
@export var active: float=0.08
## He finds his feet again. A dash can cut this short.
@export var recovery: float=0.14
## How far into the recovery the next cut of the combo may begin.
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
## How hard the cut pushes him back when it lands (px/s, for CombatFeel.recoil_time seconds). The cuts of
## the ground combo have none: they carry him forward.
@export var recoil: float=0.0
@export_group("Effect on the target")
## 1 is the first cut of the combo. Half points count: the foe's Health keeps them.
@export var damage: float=1.0
## The speed at which it throws an enemy of weight 1 (px/s). A heavier one moves less, a lighter one
## flies further (EnemyProfile.weight).
@export var knockback: float=120.0
## The same for the body of a foe this cut kills, where it shall fly further than a living one (px/s).
@export var fling: float=0.0
@export var stagger: float=8.0
## The launcher: throws the foe into the air at this speed (px/s); 0 leaves him on the ground. (A guardian only when
## his stagger bar is full, and the heaviest of them not so high: BossProfile.launch_share.)
@export var launch: float=0.0
## The air combo: a cut that lands stops him from falling for this long (s), and the foe too if he is in
## the air.
@export var hang_time: float=0.0
## The slam: drives a foe who is in the air down at this speed (px/s).
@export var drive: float=0.0
## He and the foe stand still for this long (s) when the cut lands, and nobody else does (HitFreeze).
@export var freeze_time: float=0.05
## The camera shakes a little (px) when the launcher strikes, and when the slam comes down. Only these two do it:
## for every other cut it is 0. (The settings of the game can turn it off.)
@export var shake: float=0.0
@export_group("Shockwave")
## Where the slam lands, the ground shakes this far to both sides (px), and whoever stands there takes this much
## damage and is pushed away at this speed (px/s). 0: no shockwave.
@export var wave_reach: float=0.0
@export var wave_damage: float=0.0
@export var wave_push: float=0.0
## The sound of the slam when it comes down. (It is quieter if he has brought nobody with him.)
@export var land_sound: String=""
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
	return startup+active+recovery

## The part of the cut that runs `seconds` after it began.
func part_at(seconds: float) -> String:
	if seconds<startup: return "startup"
	return "active" if seconds<startup+active else "recovery"
