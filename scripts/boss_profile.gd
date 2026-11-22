class_name BossProfile
extends Resource
## Tuning and presentation data for one guardian (bosses/*.tres).
@export var id: String="kagemaru"
@export var display_name: String="Kagemaru"
## Epithet on the name card, e.g. "The Bamboo Shadow".
@export var title: String=""
@export var phase_message: String="The guardian changes its rhythm."
@export var accent: Color=Color("f2ce91")
## Look and fighting identity: palette, signature colour, health-bar frame, name card, intro pose
## and taunt (res://identity/<id>.tres).
@export var identity: CharacterIdentity
@export var health_points: int=44
## Seconds of the name card and camera pan before the fight starts.
@export var intro_seconds: float=2.6
@export var recovery_seconds: float=2.0
@export var phase_recovery_multiplier: float=0.84
@export var phase_seconds: float=0.9
## Length of the death animation before the reward.
@export var defeat_seconds: float=2.4
@export var body_size: Vector2=Vector2(90,126)
@export var body_center: Vector2=Vector2(0,-63)
@export var hurt_size: Vector2=Vector2.ZERO
@export var hurt_center: Vector2=Vector2.ZERO
@export var flying: bool=false
## Height above the floor where a flying guardian starts.
@export var hover: float=0.0
