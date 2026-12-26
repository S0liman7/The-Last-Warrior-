class_name DashPose
extends Resource
## Presentation only; distance and cooldown remain owned by Player.
@export var preparation: float=0.026
@export var recovery: float=0.13
@export var stretch: Vector2=Vector2(1.18,0.84)
@export var lean: float=0.31
@export_range(1,6,1) var afterimage_count: int=4
@export var afterimage_spacing: float=38.0
@export var afterimage_lifetime: float=0.34
@export_range(0.05,1.0) var afterimage_opacity: float=0.6
@export var ribbon_length: float=68.0
