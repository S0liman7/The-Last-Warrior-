extends Area2D
## Finite, cancellable telegraph/strike effects. No unmarked damaging spawn.
var spec: Dictionary
var age: float=0
var warning_seconds: float=.75
var active_seconds: float=.35
var kind: String="root"
var motion: Vector2=Vector2.ZERO
var accent:=Color("f0c18a")
var collider: CollisionShape2D
var cancelled: bool=false
var activated: bool=false
var hit_ids: Array[int]=[]
var origin:=Vector2.ZERO

func _ready() -> void:
	add_to_group("boss_dangers")
	origin=position
	kind=spec.get("kind","root")
	warning_seconds=spec.get("warning",.75)
	active_seconds=spec.get("duration",.35)
	motion=spec.get("velocity",Vector2.ZERO)
	accent=spec.get("accent",accent)
	collision_layer=0
	collision_mask=8
	monitorable=false
	monitoring=false
	collider=CollisionShape2D.new()
	var shape:=RectangleShape2D.new()
	var dimensions: Vector2=spec.get("size",Vector2(60,50))
	shape.size=dimensions
	collider.shape=shape
	collider.position=Vector2(0,-dimensions.y/2) if kind in ["root","beam","spore","ink","stamp","surge"] else Vector2.ZERO
	collider.disabled=true
	add_child(collider)

func is_dangerous() -> bool:
	return not cancelled and age>=warning_seconds and age<warning_seconds+active_seconds

## The box in which it strikes now; empty while it can do nothing to anybody.
func danger_box() -> Rect2: return collider.global_transform*collider.shape.get_rect() if is_dangerous() else Rect2()

## Whoever has prepared it. While a hit holds him still, what is only marked so far waits with him (see boss_attack.gd).
func owner_of_it() -> Node: return spec.get("source")
func waits() -> bool: return age<warning_seconds and HitFreeze.stops(owner_of_it())

func cancel() -> void:
	cancelled=true
	collision_layer=0
	monitoring=false
	collider.set_deferred("disabled",true)
	queue_free()

func _physics_process(delta: float) -> void:
	if cancelled or waits(): return
	age+=delta
	if is_dangerous():
		if kind=="surge":
			var height: float=maxf(3,spec.size.y*sin(clampf((age-warning_seconds)/active_seconds,0,1)*PI)*.43)
			collider.shape.size=Vector2(spec.size.x,height)
			collider.position=Vector2(0,-height/2)
		if not activated:
			activated=true
			collider.disabled=false
			collision_layer=64
			monitoring=true
			if kind in ["root","beam","spore"]: Sound.play("hazard_"+kind,-13)
			if kind in ["stamp","surge","ink","droplet"]:
				Sound.play({"stamp":"stamp_impact","surge":"water_surge","ink":"ink_splat","droplet":"water_splash"}[kind],-13)
				# Landing dust and a short jolt are decoration; the marked footprint is the hazard.
				var room=get_parent()
				if is_instance_valid(room) and room.get("fx")!=null:
					room.fx.dust(position,0,7 if kind=="stamp" else 4,1.5 if kind=="stamp" else 1.0)
					if kind=="stamp": room.impact.emit(4.0)
		if motion!=Vector2.ZERO or kind=="hook":
			var next:=global_position+motion*delta
			if kind=="hook":
				var u: float=clampf((age-warning_seconds)/active_seconds,0,1)
				next=origin+Vector2(spec.get("direction",1)*spec.get("distance",330)*sin(u*PI),-sin(u*TAU)*18)
			var ray:=PhysicsRayQueryParameters2D.create(global_position,next,1)
			if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
				cancel()
				return
			global_position=next
		var query:=PhysicsShapeQueryParameters2D.new()
		query.shape=collider.shape
		query.transform=collider.global_transform
		query.collision_mask=8
		query.collide_with_areas=true
		query.collide_with_bodies=false
		for result in get_world_2d().direct_space_state.intersect_shape(query,16):
			var area=result.collider
			if area is DeliveryHurtbox and not hit_ids.has(area.get_instance_id()):
				# Thrown things can be parried; ground-wide hazards (shockwaves, spikes) cannot.
				var thrown: bool=kind in ["fan","parcel","letter"]
				var hit:=HitData.make(1,Vector2(signf(area.global_position.x-global_position.x),0),self,spec.get("parryable",thrown))
				hit.kind="hazard"
				var outcome: int=area.take_hit(hit)
				if outcome==HitData.Result.HIT or outcome==HitData.Result.PARRIED:
					hit_ids.append(area.get_instance_id())
				if thrown or outcome==HitData.Result.PARRIED: cancel(); return
	if age>=warning_seconds+active_seconds:
		cancel()
	queue_redraw()

func _draw() -> void:
	if cancelled: return
	var dimensions: Vector2=spec.get("size",Vector2(60,50))
	var warning: bool=age<warning_seconds
	var fraction: float=clampf(age/maxf(warning_seconds,.001),0,1)
	if kind=="surge":
		# The club of the castle guard has split the ground: the stones of the floor break up one by one.
		if warning: BlowArt.mark(self,Vector2.ZERO,dimensions.x,fraction,accent)
		else: BlowArt.rise(self,"stone_run",int(age*13.0),Vector2.ZERO,dimensions.y*.75*sin(clampf((age-warning_seconds)/active_seconds,0,1)*PI),signf(motion.x))
		return
	if warning:
		# Marks are on the exact future damaging footprint, not a different X position.
		draw_line(Vector2(-dimensions.x/2,0),Vector2(dimensions.x/2,0),Color(accent,.7),3,true)
		draw_line(Vector2(-dimensions.x/2,-3),Vector2(-dimensions.x/2,6),accent,2,true)
		draw_line(Vector2(dimensions.x/2,-3),Vector2(dimensions.x/2,6),accent,2,true)
		if kind=="beam":
			draw_line(Vector2(0,-430),Vector2(0,0),Color(accent,.12+fraction*.22),2,true)
			draw_circle(Vector2(0,-8),5+fraction*7,Color(accent,.5))
		elif kind in ["spore","ink","droplet"]:
			var at:=Vector2(0,lerpf(-350,-18,fraction))
			if kind=="ink": at=Vector2(spec.get("origin",global_position+Vector2(0,-200))-global_position).lerp(Vector2(0,-5),fraction)+Vector2(0,-sin(fraction*PI)*85)
			draw_circle(at,6,Color(accent,.75))
			draw_line(at,at+Vector2(0,-18),Color(accent,.2),3,true)
		elif kind=="stamp":
			draw_rect(Rect2(-dimensions.x/2,-dimensions.y,dimensions.x,dimensions.y),Color(accent,.06+fraction*.08))
			for i in range(int(dimensions.x/15)):
				var x: float=-dimensions.x/2+i*15
				draw_line(Vector2(x,-7),Vector2(x+8,-15),Color(accent,.5),2,true)
			draw_string(ThemeDB.fallback_font,Vector2(-25,-dimensions.y-8),"STAMP",HORIZONTAL_ALIGNMENT_LEFT,-1,12,accent)
		elif kind in ["parcel","letter"]:
			draw_rect(Rect2(-dimensions/2,dimensions),Color(accent,.08+fraction*.18),true)
			draw_polyline(PackedVector2Array([Vector2(-9,-5),Vector2(0,4),Vector2(9,-5)]),Color(accent,.35),2,true)
		else:
			for index in range(5):
				draw_circle(Vector2(-dimensions.x/2+index*dimensions.x/4,-4-sin(age*12+index)*2),2,accent)
		return
	if kind=="beam":
		draw_rect(Rect2(-dimensions.x/2,-dimensions.y,dimensions.x,dimensions.y),Color(accent,.23))
		draw_rect(Rect2(-dimensions.x*.2,-dimensions.y,dimensions.x*.4,dimensions.y),Color(accent,.85))
		draw_line(Vector2(0,0),Vector2(0,-dimensions.y),Color("fff4d2"),7,true)
	elif kind=="root":
		for index in range(4):
			var x: float=-dimensions.x/2+index*dimensions.x/3
			var h: float=dimensions.y*(.75+sin(index*7.1)*.18)
			DeliveryArt.line_polygon(self,PackedVector2Array([Vector2(x-10,0),Vector2(x-5,-h*.45),Vector2(x+5,-h),Vector2(x+8,-h*.4),Vector2(x+12,0)]),Color("685839"),accent,1.5)
	elif kind=="ink":
		var shape:=PackedVector2Array([Vector2(-28,-1),Vector2(-30,-8),Vector2(-18,-19),Vector2(8,-22),Vector2(28,-13),Vector2(29,-1)])
		DeliveryArt.line_polygon(self,shape,Color("403e65"),accent,1.5)
		draw_line(Vector2(-13,-13),Vector2(10,-16),Color("c0b5dc"),1.5,true)
	elif kind in ["spore","droplet"]:
		DeliveryArt.glow(self,Vector2(0,-16),accent,40,.1)
		for index in range(7):
			draw_circle(Vector2(sin(index*6.3)*dimensions.x*.4,-10-absf(cos(index*8.5))*18),5,Color(accent,.55))
	elif kind=="stamp":
		draw_rect(Rect2(-dimensions.x/2,-dimensions.y,dimensions.x,dimensions.y-6),Color("405963"))
		draw_rect(Rect2(-dimensions.x/2,-dimensions.y,dimensions.x,dimensions.y-6),Color("d5ab74"),false,3)
		draw_line(Vector2(-dimensions.x/2-4,-5),Vector2(dimensions.x/2+4,-5),Color("f5cf8b"),6,true)
	elif kind=="parcel":
		draw_rect(Rect2(-dimensions/2,dimensions),Color("a66c59"))
		draw_rect(Rect2(-dimensions/2,dimensions),Color("f0cda4"),false,2)
		draw_line(Vector2(-10,-9),Vector2(10,9),Color("ffe1a8"),3,true)
		draw_line(Vector2(-10,9),Vector2(10,-9),Color("ffe1a8"),3,true)
	elif kind=="letter":
		draw_rect(Rect2(-dimensions/2,dimensions),Color("ffebc0"))
		draw_polyline(PackedVector2Array([Vector2(-12,-8),Vector2(0,2),Vector2(12,-8)]),Color("995c61"),2,true)
		draw_circle(Vector2(0,2),3,Color("cc665a"))
		draw_line(Vector2(-signf(motion.x)*15,0),Vector2(-signf(motion.x)*28,0),Color(accent,.35),2,true)
	elif kind=="hook":
		draw_set_transform(Vector2.ZERO,(age-warning_seconds)*8)
		draw_arc(Vector2.ZERO,10,-.4,PI*1.2,24,Color("e6b582"),4,true)
		draw_polyline(PackedVector2Array([Vector2(-8,6),Vector2(-17,15),Vector2(-21,11)]),Color("db9a8a"),3,true)
		draw_set_transform(Vector2.ZERO)
	elif kind=="wave":
		DeliveryArt.line_polygon(self,PackedVector2Array([Vector2(-23,10),Vector2(-12,-3),Vector2(-5,-23),Vector2(4,-10),Vector2(12,-17),Vector2(23,10)]),accent.darkened(.4),accent,2)
	else:
		DeliveryArt.glow(self,Vector2.ZERO,accent,27,.1)
		draw_colored_polygon(PackedVector2Array([Vector2(0,-9),Vector2(7,0),Vector2(0,9),Vector2(-7,0)]),accent)
		draw_line(Vector2(0,-5),Vector2(0,5),Color("e6f4ef"),2,true)
