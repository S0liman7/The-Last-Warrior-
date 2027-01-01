class_name EnemyProfile
extends Resource
@export var id: String="guard"
@export var display_name: String="Hollow Guard"
@export var health_points: int=4
@export var awareness: float=280
@export var warning_seconds: float=.8
@export var recovery_seconds: float=1.5
@export var patrol_speed: float=28
## Cuts in a row he lets himself be driven back by. After that he sets his feet and answers; only an
## Iaido Strike, a launch, a parry or ice stops him then.
@export var patience: int=2
## His blow is slow but costs two health seals (a red mark warns of it).
@export var heavy_blow: bool=false
@export var body_size: Vector2=Vector2(26,52)
@export var body_center: Vector2=Vector2(0,-27)
## How heavy it is. A cut throws it at the cut's knockback divided by this: anyone of weight 1 or
## less loses his footing and flies, a heavy one hardly moves.
@export_range(0.3,10.0) var weight: float=1.0
## It fights with a sword, a staff or a club, which his cut can meet in the air. A bite cannot.
@export var blade: bool=false
@export var accent: Color=Color("c5a67d")
