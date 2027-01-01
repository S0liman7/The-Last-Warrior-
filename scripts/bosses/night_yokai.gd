class_name NightYokai
extends SamuraiBoss
## What the ten of the night parade have in common. A yokai keeps its moves in two tables:
##  - `timing` holds the numbers of every move: warning, blow and recovery in seconds. They are
##    exported, so they can be changed in the Inspector.
##  - moves() tells the rest: what the screen says (words), its sound, what it is good for (tags, see
##    SamuraiBoss.attack_tags), whether a parry turns it (parry) and whether it costs two seals (heavy).
## So each of the ten scripts only has to say what its moves do.
@export var timing: Dictionary[String,Vector3]={}
## How much further than his foe the ronin can go before the gates stop him, left and right (px).
const CORNERS:=Vector2(54,68)

func moves() -> Dictionary: return {}

func telegraph_time(name: String) -> float: return timing[name].x
func attack_time(name: String) -> float: return timing[name].y
func recovery_time(name: String) -> float: return timing[name].z
func warning(name: String) -> String: return moves()[name].words
func attack_sound(name: String) -> String: return moves()[name].get("sound","blade_swing")
func attack_tags(name: String) -> Array: return moves()[name].get("tags",[])
func parryable(name: String) -> bool: return moves()[name].get("parry",false)
func heavy(name: String) -> bool: return moves()[name].get("heavy",false)
## Most of them have no blade that his cut could meet (a move with one says so: "blade").
func swings_blade() -> bool: return active and state=="attack" and moves()[action].get("blade",false)

## Below half its health every yokai of the parade is a little quicker.
func on_phase(index: int) -> void:
	if index>=1: tempo=.88

## Whoever was out of sight stands there again: for a new phase, an opening, or the end of the duel.
func come_back() -> void:
	if not vanished: return
	vanished=false
	_set_hurt(active)

func go_away() -> void:
	vanished=true
	_set_hurt(false)
	strike.disable()
	velocity=Vector2.ZERO

func _begin_phase(index: int) -> void:
	come_back()
	super(index)

func on_rest() -> void: come_back()

func abort_encounter() -> void:
	super()
	vanished=false

## Where a blow of its own body is about to come down: the place on the floor (x) and how wide it is (y).
## A width of 0 says that there is no such blow just now. The figure shows it as a mark on the ground.
func landing() -> Vector2: return Vector2.ZERO

# --- Small helpers ------------------------------------------------------------------------------
## The effects of the room (null in a test without one).
func fx():
	var r=room()
	return r.get("fx") if is_instance_valid(r) else null

func burst(at: Vector2,colour: Color,amount: int=10,speed: float=180.0) -> void:
	var effects=fx()
	if effects!=null: effects.burst(at,colour,amount,speed)

func ring(at: Vector2,colour: Color,radius: float=80.0,seconds: float=.4) -> void:
	var effects=fx()
	if effects!=null: effects.ring(at,colour,radius,seconds)

## The ground shakes (and the camera with it, if the settings allow it).
func shake(power: float) -> void:
	var r=room()
	if is_instance_valid(r) and r.has_signal("tremor"): r.tremor.emit(power)

## What a blow costs on the player's path: one seal, or two for a heavy one.
func cost(mighty: bool=false) -> int: return RoninPath.blow(mighty,Progress.path())

func gap() -> float: return absf(player.position.x-position.x)

## One more part of its body that a cut can reach (a tail, a long neck). Its script moves it along.
func more_to_cut(size: Vector2) -> CollisionShape2D:
	var part:=CollisionShape2D.new()
	var box:=RectangleShape2D.new()
	box.size=size
	part.shape=box
	$Hurtbox.add_child(part)
	return part

## A place on the floor that is meant for the ronin: everywhere he can stand, the corners included.
func on_floor_at(x: float) -> Vector2: return Vector2(clampf(x,arena_left-CORNERS.x,arena_right+CORNERS.y),floor_y)

## One of several marks side by side: false where it would lie behind a gate. (Pushed back into the
## arena, it would close the very gap in which he stands.)
func has_room(x: float) -> bool: return x>arena_left-CORNERS.x-20.0 and x<arena_right+CORNERS.y+20.0

## Walks after the ronin while it waits: nearer than `near` it steps back, further than `far` it follows.
func keep_distance(near: float,far: float,speed: float,delta: float) -> void:
	_face_player()
	var want: float=0.0
	if gap()>far: want=facing*speed
	elif gap()<near: want=-facing*speed*.8
	velocity.x=move_toward(velocity.x,want,1000*delta)
