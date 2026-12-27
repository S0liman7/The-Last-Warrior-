class_name CourierHealth
extends Node
## Sole owner of an actor's HP and invulnerability clock.

signal changed(current: int, maximum: int)
signal damaged(amount: int, direction: Vector2)
signal died

@export var maximum: int = 5
@export var invulnerability: float = 1.05
var current: int = 5
var immune_left: float = 0.0
var dead: bool = false

func _ready() -> void:
	current = maximum

func _physics_process(delta: float) -> void:
	immune_left = maxf(0.0, immune_left - delta)

func damage(amount: int = 1, direction: Vector2 = Vector2.ZERO) -> bool:
	if dead or immune_left > 0.0:
		return false
	current = maxi(0, current - amount)
	immune_left = invulnerability
	dead = current == 0
	changed.emit(current, maximum)
	damaged.emit(amount, direction)
	if dead:
		died.emit()
	return true

## Gives back lost health; false when there is nothing to give back.
func heal(amount: int=1) -> bool:
	if dead or current>=maximum: return false
	current=mini(maximum,current+amount)
	changed.emit(current,maximum)
	return true

func restore() -> void:
	current = maximum
	dead = false
	immune_left = 0.0
	changed.emit(current, maximum)

func configure(value: int) -> void:
	maximum=maxi(1,value)
	restore()
