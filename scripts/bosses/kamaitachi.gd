extends SamuraiBoss
## Kamaitachi, the Sickle Wind (mini-boss): a weasel spirit with sickle claws, riding a
## whirlwind. It crosses the den in a whirlwind dash, sends wind blades low (jump) and then high
## (stay down), and cuts three times in a blur. Below half health, two more whirlwinds race in
## from the edges of the den.
@export var dash_speed: float=1100.0
@export var blade_speed: float=380.0
var dash_target: float=0.0
var cut_index: int=0
var blades_sent: int=0

func attacks() -> Array:
	if phase==0: return ["whirl_dash","wind_blades","triple_cut","whirl_dash","wind_blades"]
	return ["trio","whirl_dash","triple_cut","wind_blades","trio"]

func telegraph_time(name: String) -> float:
	return {"whirl_dash":.55,"wind_blades":.5,"triple_cut":.45,"trio":.6}[name]

func attack_time(name: String) -> float:
	return {"whirl_dash":.5,"wind_blades":.7,"triple_cut":.7,"trio":.5}[name]

func recovery_time(name: String) -> float:
	return {"whirl_dash":1.0,"wind_blades":.7,"triple_cut":.9,"trio":.8}[name]

func parryable(name: String) -> bool:
	return name in ["whirl_dash","triple_cut"]

## In the second half the wind it rides is a storm.
func heavy(name: String) -> bool: return name=="whirl_dash" and phase>0

func attack_sound(name: String) -> String:
	return {"whirl_dash":"dash","wind_blades":"blade_swing","triple_cut":"katana_3","trio":"blizzard"}[name]

func warning(name: String) -> String:
	return {"whirl_dash":"It winds into a whirlwind. The dash will cross the den.",
		"wind_blades":"Two wind blades: jump the low one, stay down for the high one.",
		"triple_cut":"Its sickles blur: three cuts.",
		"trio":"Two more whirlwinds howl in from the edges. Jump them."}[name]

func begin_telegraph(name: String) -> void:
	cut_index=0
	blades_sent=0
	if name=="whirl_dash":
		var side: float=signf(player.position.x-position.x) if absf(player.position.x-position.x)>4 else float(facing)
		facing=int(side)
		dash_target=clampf(player.position.x+side*220,arena_left,arena_right)

func begin_attack(name: String) -> void:
	match name:
		"whirl_dash":
			velocity.x=facing*dash_speed
		"trio":
			emit_hazard({"kind":"shockwave","style":"wind","at":Vector2(arena_left-10,floor_y),"warning":.2,"duration":3.4,"size":Vector2(46,52),"velocity":Vector2(440,0)})
			emit_hazard({"kind":"shockwave","style":"wind","at":Vector2(arena_right+10,floor_y),"warning":.95,"duration":3.4,"size":Vector2(46,52),"velocity":Vector2(-440,0)})

func step_attack(delta: float) -> void:
	match action:
		"whirl_dash":
			melee(Vector2(20,-28),Vector2(60,48))
			if (facing>0 and position.x>=dash_target) or (facing<0 and position.x<=dash_target) or is_on_wall():
				velocity.x=move_toward(velocity.x,0,9000*delta)
			if clock>.06 and absf(velocity.x)<40: clock=attack_time(action)
		"wind_blades":
			velocity.x=0
			var due: int=1 if clock<.42 else 2
			while blades_sent<due:
				# Low first (jump it), then high (stay on the ground).
				var height: float=16.0 if blades_sent==0 else 62.0
				emit_hazard({"kind":"kunai","style":"wind","at":Vector2(position.x+facing*24,floor_y-height),"warning":0.0,"duration":2.0,"size":Vector2(34,18),"velocity":Vector2(facing*blade_speed,0),"parryable":true})
				blades_sent+=1
		"triple_cut":
			var beats: Array=[[.05,.15],[.25,.35],[.45,.57]]
			var live: bool=false
			for i in beats.size():
				if clock>=beats[i][0] and clock<beats[i][1]:
					live=true
					if cut_index<=i:
						cut_index=i+1
						velocity.x=facing*180
			if live: melee(Vector2(34,-28),Vector2(70,40))
			else: strike.disable()
			velocity.x=move_toward(velocity.x,0,900*delta)
		_:
			velocity.x=move_toward(velocity.x,0,2400*delta)

func step_idle(delta: float) -> void:
	_face_player()
	var gap: float=absf(player.position.x-position.x)
	var want: float=0.0
	if gap>320: want=facing*160.0
	elif gap<160: want=-facing*140.0
	velocity.x=move_toward(velocity.x,want,1600*delta)

func on_phase(index: int) -> void:
	if index==1: tempo=.86

## What each attack is good for (SamuraiBoss.attack_weight() picks with it).
func attack_tags(name: String) -> Array:
	return {"whirl_dash":["reach"],"wind_blades":["ranged","anti_air"],"triple_cut":["close","counter","eyes"],"trio":["area","opener"]}.get(name,[])
