extends AnimatedSprite2D
## The old ronin on the title screen: his chosen look, standing in the wind of the bamboo forest
## and now and then falling into his old habit. He answers the few questions the scarf asks its
## wearer, so it is the same cloth as in the game.
const SCARF:=preload("res://scripts/player/scarf.gd")
var identity: CharacterIdentity
var facing: int=1
var wind: float=-14.0
var flash_left: float=0.0
var flash_total: float=1.0
var dissolve: float=0.0
var quiet: float=0.0
var time: float=0.0

func _ready() -> void:
	sprite_frames=load(identity.frames_path if identity!=null else "res://art/ronin/ronin_frames.tres")
	offset=Vector2(0,-43)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	play(&"idle_sheathed")
	var scarf:=Node2D.new()
	scarf.set_script(SCARF)
	scarf.ronin=self
	scarf.visual=self
	scarf.show_behind_parent=true
	add_child(scarf)

func _process(delta: float) -> void:
	time+=delta
	# Gusts come and go.
	wind=-22.0-20.0*sin(time*.8)*sin(time*.33+1.0)
	quiet+=delta
	if animation==&"habit_sheathed":
		if not is_playing():
			play(&"idle_sheathed")
			quiet=0.0
	elif quiet>6.0 and sprite_frames.has_animation(&"habit_sheathed"): play(&"habit_sheathed")

func is_on_floor() -> bool:
	return true

func dash_ready() -> bool:
	return true

## Where the scarf is tied in the frame being shown.
func scarf_point() -> Vector2:
	var knots: PackedVector2Array=sprite_frames.get_meta("scarf",{}).get(String(animation),PackedVector2Array())
	return knots[mini(frame,knots.size()-1)] if not knots.is_empty() else Vector2(-4.5,-44)
