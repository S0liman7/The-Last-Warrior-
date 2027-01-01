extends ArtEffect
## Fox Fire: small blue flames circle him for a while. When a foe comes near, one of them leaps at it.
## Lighting new ones puts the old ones out.
var flames: Array[Dictionary]=[]
var leap_clock: float=.3

func _ready() -> void:
	super()
	for other in get_tree().get_nodes_in_group("secret_arts"):
		if other!=self and other.art==art: other.queue_free()
	for k in int(n.flames): flames.append({"angle":TAU*k/float(n.flames),"at":position+Vector2(0,-34),"prey":null,"flown":0.0})
	position=Vector2.ZERO
	Sound.play("fox_fire",-7)

func _physics_process(delta: float) -> void:
	age+=delta
	leap_clock-=delta
	if not is_instance_valid(ronin) or ronin.health.dead or flames.is_empty() or age>float(n.seconds)+.3:
		queue_free()
		return
	var heart: Vector2=ronin.position+Vector2(0,-34)
	for flame in flames.duplicate():
		if is_instance_valid(flame.prey) and not flame.prey.health.dead: _fly(flame,delta)
		else:
			flame.prey=null
			flame.angle+=delta*3.6
			flame.at=flame.at.lerp(heart+Vector2(cos(flame.angle)*36,sin(flame.angle)*17),minf(1.0,delta*14.0))
			if leap_clock<=0.0 and age<float(n.seconds):
				flame.prey=_prey(heart)
				if flame.prey!=null:
					flame.flown=0.0
					leap_clock=float(n.pause)
					Sound.play("fox_fire",-12,1.35)
	queue_redraw()

func _prey(from: Vector2) -> Node2D:
	var best: Node2D=null
	var nearest: float=n.sight
	for foe in foes():
		var far: float=middle_of(foe).distance_to(from)
		if far<nearest and not wall_between(from,middle_of(foe)):
			nearest=far
			best=foe
	return best

func _fly(flame: Dictionary,delta: float) -> void:
	flame.flown+=delta
	var goal: Vector2=middle_of(flame.prey)
	flame.at=flame.at.move_toward(goal,delta*float(n.speed)*(.6+flame.flown*2.0))
	if flame.at.distance_to(goal)<14.0 or not touched(circle(8),flame.at).is_empty():
		struck.clear()
		strike(circle(14),flame.at,n,flame.at.x-facing_to(flame.prey)*10.0)
		if fx()!=null: fx().burst(flame.at,light,10,170)
		Sound.play("fire_burst",-14,1.5)
		flames.erase(flame)
	elif flame.flown>1.2: flames.erase(flame)

func facing_to(foe: Node2D) -> float: return signf(middle_of(foe).x-ronin.position.x)

func _draw() -> void:
	var fade: float=clampf((float(n.seconds)+.3-age)/.6,0.0,1.0)
	for k in flames.size():
		var flame: Dictionary=flames[k]
		# A leaping flame draws two sparks behind it.
		if flame.prey!=null and is_instance_valid(flame.prey):
			var way: Vector2=(middle_of(flame.prey)-flame.at).normalized()
			for j in 2: draw_rect(Rect2((flame.at-way*(11.0+j*8.0)-Vector2(2,2)).round(),Vector2(4-j,4-j)),Color(light,.8-.3*j))
		BlowArt.draw(self,"foxlight",int(age*14.0)+k*2,flame.at,1.0,Color(1,1,1,fade))
