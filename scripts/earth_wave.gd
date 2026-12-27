extends Node2D
## The Earth Breaker's shockwave. It runs along the ground to both sides of the blow, as far as the
## ground goes, strikes every enemy it reaches once, breaks guards and throws them outward.
var source: Node
var damage: int=3
var stagger: float=40.0
var knockback: float=280.0
var launch: float=260.0
var reach: float=170.0
var height: float=62.0
## Seconds the front takes to run its reach, and how long the broken earth stays up after it.
var run_time: float=.2
var linger: float=.34
var age: float=0.0
var left: float=0.0
var right: float=0.0
var shape:=RectangleShape2D.new()
var struck: Array[int]=[]
var earth:=Color("6b5a48")
var edge:=Color("cbb79a")

func _ready() -> void:
	z_index=2
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	left=_ground_to(-1.0)
	right=_ground_to(1.0)
	var room=get_parent()
	if room!=null and room.get("palette") is Dictionary and room.palette.has("ground"):
		earth=room.palette.ground.lightened(.12)
		edge=room.palette.edge

## How far level ground runs to one side: a wall or a drop stops the wave.
func _ground_to(side: float) -> float:
	var space:=get_world_2d().direct_space_state
	var far: float=0.0
	while far<reach:
		var next: float=far+14.0
		var at: Vector2=global_position+Vector2(side*next,0)
		if not space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position+Vector2(side*far,-14),at+Vector2(0,-14),1)).is_empty(): break
		if space.intersect_ray(PhysicsRayQueryParameters2D.create(at+Vector2(0,-14),at+Vector2(0,16),513)).is_empty(): break
		far=next
	return minf(far,reach)

func _physics_process(delta: float) -> void:
	age+=delta
	if age<=run_time+.05: _strike()
	if age>run_time+linger: queue_free()
	queue_redraw()

func front() -> float:
	return reach*clampf(age/run_time,0.0,1.0)

func _strike() -> void:
	# From the middle out to where the front is on each side.
	var from: float=-minf(front(),left)-14.0
	var to: float=minf(front(),right)+14.0
	shape.size=Vector2(to-from,height)
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=shape
	query.transform=Transform2D(0.0,global_position+Vector2((from+to)*.5,-height*.5))
	query.collision_mask=16
	query.collide_with_areas=true
	query.collide_with_bodies=false
	for found in get_world_2d().direct_space_state.intersect_shape(query,16):
		var area=found.collider
		if not area is DeliveryHurtbox or struck.has(area.get_instance_id()): continue
		struck.append(area.get_instance_id())
		var away: float=signf(area.get_parent().global_position.x-global_position.x)
		var hit:=HitData.make(damage,Vector2(away if away!=0 else 1.0,0),source,false)
		hit.kind="slam"
		hit.guard_break=true
		hit.knockback=knockback
		hit.launch=launch
		hit.stagger=stagger
		if area.take_hit(hit)==HitData.Result.HIT and is_instance_valid(source) and source.has_method("on_skill_hit"): source.on_skill_hit(area)

func _draw() -> void:
	# Slabs of the ground tip up one after another as the front passes, then sink again.
	const SLABS: int=9
	for side in [-1.0,1.0]:
		var limit: float=left if side<0 else right
		for k in SLABS:
			var x: float=(k+.6)*reach/SLABS
			if x>limit: break
			var up: float=age-run_time*x/reach
			if up<=0: continue
			var rise: float=sin(clampf(up/linger,0.0,1.0)*PI)
			var tall: float=(30.0-k*1.9)*rise*(1.0 if k%2==0 else .72)
			if tall<1.0: continue
			var w: float=11.0
			var base_x: float=side*x
			var tip:=Vector2(base_x+side*tall*.42,-tall)
			draw_colored_polygon(PackedVector2Array([Vector2(base_x-w*.5,2),tip,Vector2(base_x+w*.5,2)]),Color(.07,.06,.08))
			draw_colored_polygon(PackedVector2Array([Vector2(base_x-w*.5+1.5,2),tip+Vector2(0,2.5),Vector2(base_x+w*.5-1.5,2)]),earth if k%2==0 else earth.darkened(.2))
			draw_line(Vector2(base_x-side*(w*.5-1.5),1),tip+Vector2(0,2.5),edge,1.0)
	# The light of the blow under the blade.
	var flash: float=clampf(1.0-age/.16,0.0,1.0)
	if flash>0:
		draw_rect(Rect2(-front(),-3,front()*2.0,3),Color(1,.95,.8,flash))
		draw_circle(Vector2(0,-6),26*flash,Color(1,.9,.7,flash*.5))
