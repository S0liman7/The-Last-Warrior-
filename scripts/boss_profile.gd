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
## How heavy the guardian is: a cut shifts it by the cut's knockback divided by this, a few pixels.
@export_range(1.0,20.0) var weight: float=2.5
@export_group("Launched")
## Once its stagger bar is full it can be launched: to this share of the height an ordinary enemy reaches, and
## how far it topples over (1: it lands on its back; a giant only sways).
@export_range(0.1,1.0) var launch_share: float=1.0
@export_range(0.0,1.0) var topple: float=1.0
@export_group("In the air")
@export var flying: bool=false
## Height above the floor where a flying guardian starts.
@export var hover: float=0.0
@export_group("Rhythm")
## How many attacks it strings together before it is out of breath: one string after the other, then
## again from the first. (Empty: an opening after every single attack.)
@export var strings: Array[int]=[2,3]
## Inside a string it takes only this share of an attack's recovery before the next attack.
@export_range(0.0,1.0) var link_share: float=.3
## How long it stands open after the last attack: the moment to cut, or to heal (seconds). A breath
## takes the ronin one second.
@export_range(0.5,6.0) var opening_seconds: float=1.9
## How low a guardian that flies sinks during its opening (px above the floor): within reach of a cut.
@export var rest_height: float=10.0
