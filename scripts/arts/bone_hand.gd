extends ArtEffect
## Bone Hand: a hand of bone lies in the ground where he knelt. The first foe that steps on it is
## seized: a light one is held fast, a guardian is only wounded. A new hand lets the old one sleep.
var caught: float=-1.0
var prey: Node2D

func _ready() -> void:
	super()
	for other in get_tree().get_nodes_in_group("secret_arts"):
		if other!=self and other.art==art and other.caught<0.0: other.queue_free()
	z_index=2
	Sound.play("bone_rattle",-8)

func _physics_process(delta: float) -> void:
	age+=delta
	if caught>=0.0:
		caught+=delta
		if caught>float(n.hold) or (caught>.5 and (not is_instance_valid(prey) or prey.health.dead)): queue_free()
	elif age>float(n.seconds): queue_free()
	elif age>float(n.wakes): _watch()
	queue_redraw()

func _watch() -> void:
	for area in touched(box(Vector2(n.width,26)),position+Vector2(0,-13)):
		var foe: Node=area.get_parent()
		if not foe is Node2D or foe.get("profile")==null: continue
		caught=0.0
		prey=foe
		strike(box(Vector2(n.width,60)),position+Vector2(0,-30),n,position.x)
		if not heavy(foe):
			if hold(foe,float(n.hold)): foe.position.x=move_toward(foe.position.x,position.x,24.0)
			else: caught=float(n.hold)-.35
		else: caught=float(n.hold)-.7
		if fx()!=null:
			fx().dust(position,0,10,1.5)
			fx().burst(position+Vector2(0,-20),light,12,190)
		Sound.play("bone_rattle",-2,.8)
		if get_parent().has_signal("tremor"): get_parent().tremor.emit(3.0)
		return

func _draw() -> void:
	if caught<0.0:
		# Asleep: only the finger tips show, and a pale light around them.
		var glow: float=.5+.3*sin(age*4.0)
		var in_time: float=clampf(age/.25,0.0,1.0)*clampf((float(n.seconds)-age)*2.0,0.0,1.0)
		draw_rect(Rect2(-n.width*.5,-2,n.width,3),Color(light,.5*glow*in_time))
		BlowArt.rise(self,"bone_hand",0,Vector2(0,1),2.0*in_time-9.0*(1.0-in_time),1.0,Color(1,1,1,in_time))
		return
	# Awake: it shoots up and closes over whatever stands there.
	var up: float=clampf(caught/.1,0.0,1.0)*clampf((float(n.hold)-caught)/.2,0.0,1.0)
	draw_rect(Rect2(-n.width*.6,-3,n.width*1.2,4),Color(light,.6*up))
	if up>.02: BlowArt.rise(self,"bone_hand",clampi(int(caught*16.0),0,3),Vector2(0,1),66.0*up)
