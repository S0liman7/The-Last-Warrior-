class_name DashPose
extends Resource
## Presentation only; distance and cooldown remain owned by Player.
@export var preparation: float=0.026
@export var recovery: float=0.13
@export var stretch: Vector2=Vector2(1.18,0.84)
@export var lean: float=0.31
@export_range(1,4,1) var afterimage_count: int=4
@export var afterimage_spacing: float=32.0
@export var afterimage_lifetime: float=0.17
@export_range(0.05,0.4) var afterimage_opacity: float=0.22
@export var ribbon_length: float=68.0
