class_name HitFreeze
extends Node
## The short stop on a hit. Only the fighter this node belongs to stands still: he is switched off with all that
## hangs on him (his picture, his blade, his clocks), and a moment later on again. The rest of the world goes on.
##
## The ronin has one (player.tscn), and so has every foe (enemy_tactical.tscn, samurai_boss.tscn). Who stops, and
## for how long, is said where the blow lands: see Player.freeze(). The numbers come from the cut (KatanaCut.freeze_time).

## Seconds of it that are left. (In slow motion they last longer, like everything else.)
var left: float=0.0
## How long the last one was (s). The test room writes it on the screen.
var length: float=0.0
var holding: bool=false
## What has struck him has left the ronin's hand and goes on meanwhile: a wave, a flame, a blade that flies. Then his
## moment of safety runs on as well. (After a blow of the katana it waits, because the katana waits too.)
var from_afar: bool=false
@onready var body: Node=get_parent()

func _ready() -> void:
	# It runs on while its fighter is switched off, and before all fighters: two whom one blow has stopped move again
	# in the same frame.
	process_mode=Node.PROCESS_MODE_PAUSABLE
	process_physics_priority=-100
	set_physics_process(false)

## The freeze of somebody; null if nothing can stop him (a wall, a bell, an arrow).
static func of(somebody: Variant) -> HitFreeze:
	return somebody.get_node_or_null("HitFreeze") if is_instance_valid(somebody) and somebody is Node else null

## Whether a hit holds him still now.
static func stops(somebody: Variant) -> bool:
	var stop:=of(somebody)
	return stop!=null and stop.holding

func hold(seconds: float,afar: bool=false) -> void:
	if seconds<=0.0: return
	from_afar=afar
	length=maxf(length,seconds) if holding else seconds
	left=maxf(left,seconds)
	holding=true
	_stop.call_deferred()

## At the end of the frame in which the blow fell. Until then everything of both goes on, so that no clock of the one
## gets ahead of a clock of the other. Then his picture is made anew: what the blow has done to him is seen at once.
func _stop() -> void:
	if not holding: return
	if body.process_mode!=Node.PROCESS_MODE_DISABLED:
		# (Switched off, his body and his boxes stay where they are: whoever runs into him still does.)
		for part: CollisionObject2D in [body]+body.find_children("*","CollisionObject2D",true,false): part.disable_mode=CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
		body.process_mode=Node.PROCESS_MODE_DISABLED
		set_physics_process(true)
	body.propagate_call("_process",[0.0])

func _physics_process(delta: float) -> void:
	if left<.001:
		release()
		return
	left-=delta
	if from_afar: body.health.run_out(delta)
	# A moving floor carries him on, and the ronin's fingers never stand still.
	if body is CharacterBody2D and body.is_on_floor(): body.global_position+=body.get_platform_velocity()*delta
	if body.has_method("listen"): body.listen(0.0)

func release() -> void:
	left=0.0
	if not holding: return
	holding=false
	body.process_mode=Node.PROCESS_MODE_INHERIT
	set_physics_process(false)
