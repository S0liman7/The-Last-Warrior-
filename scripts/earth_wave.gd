extends Node2D
## A shockwave: the great one of the Earth Breaker, and the small one of the slam (falling_cut.gd). It runs
## along the ground to both sides of the blow, as far as the ground goes, strikes every enemy it reaches once
## and throws them outward. The great one also breaks guards.
var source: Node
## What the blow is called (HitData.kind), and whether it breaks a raised guard.
var kind: String="slam"
var guard_break: bool=true
var damage: float=3.0
var outer_damage: float=3.0
var core: float=170.0
var stagger: float=40.0
var knockback: float=280.0
var launch: float=260.0
## Whoever it strikes stands still for this long (s).
var freeze: float=0.1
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

## The ground it has run over: everybody in this box is struck. Empty when it has run out.
func danger_box() -> Rect2:
	if age>run_time+.05: return Rect2()
	# From the middle out to where the front is on each side.
	var from: float=-minf(front(),left)-14.0
	var to: float=minf(front(),right)+14.0
	return Rect2(global_position+Vector2(from,-height),Vector2(to-from,height))

func _strike() -> void:
	var area_struck:=danger_box()
	shape.size=area_struck.size
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=shape
	query.transform=Transform2D(0.0,area_struck.get_center())
	query.collision_mask=16
	query.collide_with_areas=true
	query.collide_with_bodies=false
	for found in get_world_2d().direct_space_state.intersect_shape(query,16):
		var area=found.collider
		if not area is DeliveryHurtbox or struck.has(area.get_instance_id()): continue
		struck.append(area.get_instance_id())
		var away: float=signf(area.get_parent().global_position.x-global_position.x)
		# Its full strength is under the blade; further out it has spent some of it.
		var near: bool=absf(area.get_parent().global_position.x-global_position.x)<=core
		var hit:=HitData.make(damage if near else outer_damage,Vector2(away if away!=0 else 1.0,0),source,false)
		hit.kind=kind
		hit.guard_break=guard_break
		hit.knockback=knockback
		hit.launch=launch
		hit.stagger=stagger
		hit.freeze=freeze
		if area.take_hit(hit)==HitData.Result.HIT and is_instance_valid(source) and source.has_method("on_skill_hit"): source.on_skill_hit(area,hit)

func _draw() -> void:
	# Slabs of the ground tip up one after another as the front passes, then sink again. They take a
	# little of the colour of the land they break out of.
	const SLABS: int=9
	# A low wave lifts small slabs.
	var share: float=height/62.0
	var tint: Color=Color.WHITE.lerp(edge.lightened(.25),.55)
	for side in [-1.0,1.0]:
		var limit: float=left if side<0 else right
		for k in SLABS:
			var x: float=(k+.6)*reach/SLABS
			if x>limit: break
			var up: float=age-run_time*x/reach
			if up<=0: continue
			var tall: float=(38.0-k*2.2)*share*sin(clampf(up/linger,0.0,1.0)*PI)*(1.0 if k%2==0 else .74)
			if tall>=2.0: BlowArt.rise(self,"slab",k,Vector2(side*x,2),tall,side,tint)
	# The light of the blow under the blade.
	var flash: float=clampf(1.0-age/.16,0.0,1.0)
	if flash>0:
		draw_rect(Rect2(-front(),-3,front()*2.0,3),Color(1,.95,.8,flash))
		draw_circle(Vector2(0,-6),26*flash*share,Color(1,.9,.7,flash*.5))
