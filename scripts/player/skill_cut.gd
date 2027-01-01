class_name SkillCut
extends KatanaCut
## The numbers of a skill that is paid with Spirit: the Wind Blade, the Dash Slash and the Whirlwind. How long
## it takes, how far it reaches and how hard it strikes is written as for every cut (KatanaCut); what only a
## skill has comes first.
@export_group("Skill")
## Spirit it costs. The bar holds 100, and every cut that lands gives 8.
@export var cost: float=25.0
## Wind Blade: how fast the wave flies. Dash Slash: how fast he goes (px/s).
@export var speed: float=760.0
## Wind Blade: how far the wave flies. Dash Slash: how far ahead he finds a foe (px).
@export var distance: float=420.0
## Dash Slash: the cut opens this long after he has stopped behind the foe (s).
@export var delay: float=0.0
## Whirlwind: how many turns he makes in the active time. Each of them strikes every foe once.
@export var blows: int=1
## Whirlwind: light foes this close (px) are drawn in, this fast (px/s).
@export var pull_reach: float=0.0
@export var pull: float=0.0
## Whirlwind: the last turn holds still for this long (real seconds), the others for `freeze_time`.
@export var last_freeze: float=0.0
