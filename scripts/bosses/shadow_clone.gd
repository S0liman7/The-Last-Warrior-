extends Node2D
## One of Kagemaru's shadow clones: it looks exactly like him but casts no ground shadow. It
## telegraphs and throws a kunai, can be cut down with a single blow, and fades after a while.
const VISUAL:=preload("res://scripts/bosses/kagemaru_visual.gd")
var master: Node
var facing: int=-1
var state: String="telegraph"
var action: String="kunai"
var clock: float=0.0
var age: float=0.0
var vanished: bool=false
var phase: int=1
var stagger: float=0.0
var thrown: bool=false
var life: float=3.2
var health: CourierHealth
var velocity:=Vector2.ZERO

func _ready() -> void:
	add_to_group("shadow_clones")
	health=CourierHealth.new()
	health.name="Health"
	health.maximum=1
	health.invulnerability=0.0
	add_child(health)
	var hurtbox:=Area2D.new()
	hurtbox.set_script(preload("res://scripts/components/hurtbox.gd"))
	hurtbox.name="Hurtbox"
	hurtbox.collision_layer=16
	hurtbox.collision_mask=0
	hurtbox.monitoring=false
	var collider:=CollisionShape2D.new()
	var box:=RectangleShape2D.new()
	box.size=Vector2(30,56)
	collider.shape=box
	collider.position=Vector2(0,-28)
	hurtbox.add_child(collider)
	add_child(hurtbox)
	health.died.connect(vanish)
	var visual:=Node2D.new()
	visual.set_script(VISUAL)
	visual.name="Visual"
	visual.shadow=false
	add_child(visual)

func is_on_floor() -> bool: return true

## The lightest blow is enough, also a cut in the air, which is worth less than a whole point.
func adjust_damage(_hit: HitData) -> float: return 1.0

func _physics_process(delta: float) -> void:
	age+=delta
	clock+=delta
	life-=delta
	if is_instance_valid(master) and master.get("player")!=null and is_instance_valid(master.player):
		facing=1 if master.player.position.x>position.x else -1
	if state=="telegraph" and clock>=.55:
		state="attack"
		clock=0
		if is_instance_valid(master) and is_instance_valid(master.player):
			var from: Vector2=position+Vector2(facing*18,-38)
			var aim: Vector2=(master.player.position+Vector2(0,-28)-from).normalized()
			master.emit_hazard({"kind":"kunai","at":from,"warning":0.0,"duration":1.4,"size":Vector2(18,8),"velocity":aim*master.kunai_speed,"parryable":true})
	elif state=="attack" and clock>=.4:
		state="recover"
		clock=0
	elif state=="recover" and clock>=1.2:
		state="telegraph"
		clock=0
	if life<=0: vanish()

func vanish() -> void:
	if is_queued_for_deletion(): return
	var room=get_parent()
	if is_instance_valid(room) and room.get("fx")!=null:
		room.fx.burst(position+Vector2(0,-30),Color("6a5a8a"),10,140)
	Sound.play("ghost_dive",-12)
	queue_free()
