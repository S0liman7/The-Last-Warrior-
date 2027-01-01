extends ArtEffect
## Chain Hook: a claw on a chain. It bites the first foe in its way: a light one comes to him, and he
## goes to a heavy one. If it meets nobody it comes back with nothing.
var phase: String="fly"
var claw:=Vector2.ZERO
var way:=Vector2.RIGHT
var flown: float=0.0
var pulled: float=0.0
var prey: Node2D

func _ready() -> void:
	super()
	claw=position+Vector2(facing*18,-34)
	way=_aim(claw)
	position=Vector2.ZERO
	Sound.play("chain",-6)

func busy() -> bool: return phase!="back"
func holds() -> bool: return phase!="back"
func hand() -> Vector2: return ronin.position+Vector2(facing*16,-34)

func _aim(from: Vector2) -> Vector2:
	var best:=Vector2(facing,0)
	var nearest: float=n.reach
	for foe in foes():
		var to_foe: Vector2=middle_of(foe)-from
		if to_foe.x*facing<=0.0 or to_foe.length()>=nearest or absf(to_foe.angle_to(Vector2(facing,0)))>.8 or wall_between(from,middle_of(foe)): continue
		nearest=to_foe.length()
		best=to_foe.normalized()
	return best

func _physics_process(delta: float) -> void:
	age+=delta
	if not is_instance_valid(ronin) or ronin.health.dead or ronin.get_parent()!=get_parent():
		queue_free()
		return
	match phase:
		"fly": _fly(delta)
		"drag": _drag(delta)
		"haul": _haul(delta)
		"back":
			claw=claw.move_toward(hand(),float(n.speed)*1.5*delta)
			if claw.distance_to(hand())<10.0: queue_free()
	queue_redraw()

func _fly(delta: float) -> void:
	var step: Vector2=way*float(n.speed)*delta
	if wall_between(claw,claw+step+way*6.0):
		if fx()!=null: fx().burst(claw,Color("d8cdb8"),6,120)
		Sound.play("blade_ring",-14,1.2)
		phase="back"
		return
	claw+=step
	flown+=step.length()
	for area in touched(circle(13),claw):
		var foe: Node=area.get_parent()
		if not hit_one(area,n,float(facing)) or not foe is Node2D or foe.get("profile")==null or foe.health.dead:
			phase="back"
			return
		prey=foe
		phase="haul" if heavy(foe) else "drag"
		if phase=="drag" and not hold(foe,float(n.hold)): phase="back"
		return
	if flown>=float(n.reach): phase="back"

## A light foe comes to him.
func _drag(delta: float) -> void:
	pulled+=delta
	if not is_instance_valid(prey) or prey.health.dead or pulled>.55:
		phase="back"
		return
	claw=middle_of(prey)
	var gap: Vector2=ronin.position+Vector2(facing*float(n.close),0)-prey.position
	if absf(gap.x)<10.0:
		prey.velocity.x=0.0
		phase="back"
		return
	prey.velocity.x=signf(gap.x)*float(n.pull)
	if prey.has_method("flying") and prey.flying(): prey.velocity.y=clampf(gap.y*6.0,-300.0,300.0)

## He goes to a heavy one (the Art state moves him at this speed).
func _haul(delta: float) -> void:
	pulled+=delta
	if not is_instance_valid(prey) or prey.health.dead or pulled>.6 or haul_left()<=0.0: phase="back"
	else: claw=middle_of(prey)

func haul_left() -> float:
	if not is_instance_valid(prey): return 0.0
	return absf(prey.position.x-ronin.position.x)-prey.profile.body_size.x*.5-float(n.close)*.6

func haul_speed() -> Vector2:
	var up: float=clampf((prey.position.y-ronin.position.y)*5.0,-420.0,300.0) if is_instance_valid(prey) else 0.0
	return Vector2(facing*float(n.haul),minf(up,0.0) if ronin.is_on_floor() and up>-60.0 else up)

func _draw() -> void:
	if not is_instance_valid(ronin): return
	var from: Vector2=hand()
	var along: Vector2=claw-from
	var links: int=maxi(1,int(along.length()/9.0))
	var side: Vector2=along.orthogonal().normalized()
	for k in links:
		var at: Vector2=from+along*(k+.5)/links+side*sin(k*.9+age*30.0)*(2.5 if phase=="fly" else .6)
		draw_rect(Rect2(at-Vector2(3,2),Vector2(6,4)),Color("3b3a44"))
		if k%2==0: draw_rect(Rect2(at-Vector2(2,1),Vector2(4,2)),Color("9c98a8"))
	BlowArt.aimed(self,"claw",along if along.length()>6.0 else way,claw)
