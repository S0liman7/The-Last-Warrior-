extends SamuraiBoss
## Jorōgumo, the Spider of the Hollow (mini-boss): a spider woman hanging from her thread above
## the nest. She spits web balls that slow the ronin, creeps along her thread and drops onto
## his spot to slam the floor (low, and open, if her string ends there), and sends spiderlings
## scuttling along the ground. Below half health, web strands rain from the canopy.
@export var hang_height: float=130.0
@export var drop_speed: float=900.0
@export var web_speed: float=330.0
var drop_x: float=0.0
var landed: bool=false

func flying() -> bool: return true

func _ready() -> void:
	super()
	# She hangs from her thread; walkways and walls do not stop her.
	collision_mask=0

func _physics_process(delta: float) -> void:
	super(delta)
	position.y=clampf(position.y,floor_y-300.0,floor_y-4.0)

func attacks() -> Array:
	if phase==0: return ["web_spit","drop","spiderlings","web_spit","drop"]
	return ["web_rain","drop","spiderlings","web_spit","web_rain","drop"]

func telegraph_time(name: String) -> float:
	return {"web_spit":.55,"drop":.65,"spiderlings":.5,"web_rain":.6}[name]

func attack_time(name: String) -> float:
	return {"web_spit":.3,"drop":1.0,"spiderlings":.4,"web_rain":.5}[name]

func recovery_time(name: String) -> float:
	return {"web_spit":.55,"drop":1.05,"spiderlings":.55,"web_rain":.65}[name]

func parryable(name: String) -> bool:
	return name=="drop"

func heavy(name: String) -> bool: return name=="drop"

func attack_sound(name: String) -> String:
	return {"web_spit":"projectile","drop":"pounce","spiderlings":"ghost_dive","web_rain":"blade_warn"}[name]

func warning(name: String) -> String:
	return {"web_spit":"She gathers silk in her mouth. The web will slow you if it lands.",
		"drop":"She creeps along her thread above you. Watch the shadow, then step aside.",
		"spiderlings":"Her brood spills out. Jump the spiderlings as they scuttle in.",
		"web_rain":"The canopy trembles. Web strands will fall on the marks."}[name]

func begin_telegraph(name: String) -> void:
	if name=="drop": drop_x=clampf(player.position.x,arena_left,arena_right)

func step_telegraph(delta: float) -> void:
	velocity=Vector2.ZERO
	if action=="drop":
		# Along her thread until she hangs right above the ronin's spot.
		position.x=move_toward(position.x,drop_x,520*delta)

func begin_attack(name: String) -> void:
	landed=false
	match name:
		"web_spit":
			var from: Vector2=position+Vector2(facing*14,-30)
			var aim: Vector2=(player.position+Vector2(0,-24)-from).normalized()
			for spread in [-.12,.12]:
				emit_hazard({"kind":"kunai","style":"web","at":from,"warning":0.0,"duration":1.6,"size":Vector2(16,16),"velocity":aim.rotated(spread)*web_speed,"parryable":true})
		"drop":
			velocity=Vector2(0,drop_speed)
		"spiderlings":
			var side: float=signf(player.position.x-position.x) if absf(player.position.x-position.x)>4 else float(facing)
			for k in 3:
				emit_hazard({"kind":"shockwave","style":"spider","at":Vector2(position.x+side*20,floor_y),"warning":.15+k*.2,"duration":2.6,"size":Vector2(22,16),"velocity":Vector2(side*(150+k*45),0)})
		"web_rain":
			for k in 5:
				var x: float=clampf(player.position.x+(k-2)*130+randf_range(-20,20),arena_left,arena_right)
				emit_hazard({"kind":"falling","style":"web","at":Vector2(x,floor_y),"warning":.7+k*.08,"duration":.22,"size":Vector2(36,40)})

func step_attack(delta: float) -> void:
	if action=="drop":
		if not landed:
			velocity=Vector2(0,drop_speed)
			melee(Vector2(0,-14),Vector2(80,44))
			if position.y>=floor_y-6:
				landed=true
				velocity=Vector2.ZERO
				var r=room()
				if is_instance_valid(r):
					r.impact.emit(4.0)
					if r.get("fx")!=null: r.fx.dust(position,0,8,1.2)
				Sound.play("heavy_slam",-8,1.3)
		else:
			velocity=Vector2.ZERO
			if clock>.35: strike.disable()
	else:
		velocity=velocity.lerp(Vector2.ZERO,minf(1.0,delta*6))

func step_recover(_delta: float) -> void:
	# Inside a string she climbs her thread at once; after the last drop she stays low.
	velocity=Vector2(0,-climb_speed if string_left>0 and not in_position() else 0.0)

func in_position() -> bool: return position.y<=floor_y-hang_height*.85

func step_idle(delta: float) -> void:
	_face_player()
	hover_to(Vector2(clampf(player.position.x-facing*150,arena_left,arena_right),floor_y-hang_height+sin(age*1.4)*10),160.0,delta)

func on_phase(index: int) -> void:
	if index==1: tempo=.88

## What each attack is good for (SamuraiBoss.attack_weight() picks with it).
func attack_tags(name: String) -> Array:
	return {"web_spit":["ranged"],"drop":["reach","anti_air"],"spiderlings":["area","opener"],"web_rain":["area","opener"]}.get(name,[])
