class_name CourierHealth
extends Node
## Sole owner of an actor's HP and invulnerability clock. A blow may be worth a fraction of a point (the
## third cut is worth one and a half): health goes down in whole points, and the rest stays here until the
## next blow makes a whole point of it.

signal changed(current: int, maximum: int)
signal damaged(amount: int, direction: Vector2)
signal died

@export var maximum: int = 5
@export var invulnerability: float = 1.05
## Health never falls below this. (In the test room nobody dies: 1.)
@export var least: int = 0
var current: int = 5
var immune_left: float = 0.0
var dead: bool = false
## The part of a point that the blows so far have left over (0 to 1).
var wounds: float = 0.0

func _ready() -> void:
	current = maximum

func _physics_process(delta: float) -> void: run_out(delta)

## His moment of safety after a blow runs out.
func run_out(delta: float) -> void:
	immune_left -= delta
	# (Six frames of a sixtieth are not quite 0.1 s in a computer: what is left over is no frame more.)
	if immune_left < 0.001: immune_left = 0.0

## True when the blow counted, even if it has not taken a whole point yet.
func damage(amount: float = 1.0, direction: Vector2 = Vector2.ZERO) -> bool:
	if dead or immune_left > 0.0:
		return false
	wounds += amount
	# (A hair is added, because ten times 0.1 is not quite 1 in a computer.)
	var whole: int = int(wounds + 0.0001)
	wounds = maxf(0.0, wounds - whole)
	current = maxi(least, current - whole)
	immune_left = invulnerability
	dead = current == 0
	changed.emit(current, maximum)
	damaged.emit(whole, direction)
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
	wounds = 0.0
	dead = false
	immune_left = 0.0
	changed.emit(current, maximum)

func configure(value: int) -> void:
	maximum=maxi(1,value)
	restore()
