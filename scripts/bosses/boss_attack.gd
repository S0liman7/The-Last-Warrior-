extends Area2D
## Marked, finite guardian attacks. Each shows its warning on the exact spot it will strike
## before it can hurt. Kinds: kunai (thrown, parried back at the thrower), shockwave (runs along
## the floor; jump it), falling (rocks, bells, debris, ice blades dropping onto a marker), spikes
## (rise from the floor), wisp (drifting fire), blast (a lantern bursting), breath (freezes),
## smoke (hides, never hurts), fire (a burning patch on the floor).
var spec: Dictionary
var kind: String="shockwave"
var style: String=""
var age: float=0
var warning_seconds: float=.5
var active_seconds: float=.4
var motion:=Vector2.ZERO
var accent:=Color("f0c18a")
var cancelled: bool=false
var hit_ids: Array[int]=[]
var origin:=Vector2.ZERO
var dimensions:=Vector2(50,40)
var deflected: bool=false
var source: Node
var shape:=RectangleShape2D.new()

func _ready() -> void:
	add_to_group("boss_dangers")
	origin=position
	kind=spec.get("kind","shockwave")
	style=spec.get("style","")
	warning_seconds=spec.get("warning",.5)
	active_seconds=spec.get("duration",.4)
	motion=spec.get("velocity",Vector2.ZERO)
	accent=spec.get("accent",accent)
	dimensions=spec.get("size",Vector2(50,40))
	source=spec.get("source")
	collision_layer=0
	collision_mask=0
	monitoring=false
	monitorable=false
	shape.size=dimensions
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	z_index=3

func is_dangerous() -> bool:
	return not cancelled and kind!="smoke" and age>=warning_seconds and age<warning_seconds+active_seconds

func cancel() -> void:
	cancelled=true
	queue_free()

func _box_center() -> Vector2:
	# Ground attacks stand on the floor line; flying ones are centred on their position.
	return Vector2(0,-dimensions.y/2) if kind in ["shockwave","spikes","fire","falling"] else Vector2.ZERO

func _physics_process(delta: float) -> void:
	if cancelled: return
	age+=delta
	if age>=warning_seconds and age<warning_seconds+active_seconds:
		if motion!=Vector2.ZERO:
			if kind=="wisp": motion=motion.rotated(sin(age*5)*delta*.6)
			var step: Vector2=motion*delta
			var ray:=PhysicsRayQueryParameters2D.create(global_position+_box_center(),global_position+_box_center()+step+step.normalized()*dimensions.x*.5,1)
			if kind!="wisp" and not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
				cancel()
				return
			position+=step
		if kind=="breath" and is_instance_valid(source):
			position=source.position+spec.get("anchor",Vector2.ZERO)*Vector2(source.facing,1)
		if kind!="smoke": _strike()
	if age>=warning_seconds+active_seconds:
		cancel()
		return
	queue_redraw()

func _strike() -> void:
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=shape
	query.transform=Transform2D(0,global_position+_box_center())
	if kind=="spikes":
		# Spikes hurt only as high as they have risen, so the hit matches what is drawn.
		var risen: float=clampf((age-warning_seconds)/.12,.15,1.0)
		var rising:=RectangleShape2D.new()
		rising.size=Vector2(dimensions.x,dimensions.y*risen)
		query.shape=rising
		query.transform=Transform2D(0,global_position+Vector2(0,-rising.size.y*.5))
	# A deflected kunai looks for the guardians' hurtboxes instead of the ronin's.
	query.collision_mask=16 if deflected else 8
	query.collide_with_areas=true
	query.collide_with_bodies=false
	for result in get_world_2d().direct_space_state.intersect_shape(query,8):
		var area=result.collider
		if not area is DeliveryHurtbox or hit_ids.has(area.get_instance_id()): continue
		if deflected:
			hit_ids.append(area.get_instance_id())
			var back:=HitData.make(1,Vector2(signf(motion.x),0),null,false)
			# A tengu's own feather, turned back, shames him more than a kunai.
			back.stagger=20.0 if style=="feather" else 12.0
			back.kind="deflect"
			area.take_hit(back)
			cancel()
			return
		if kind=="breath":
			hit_ids.append(area.get_instance_id())
			var actor=area.get_parent()
			if actor.has_method("chill"): actor.chill(spec.get("chill",2.5))
			continue
		var side: float=signf(area.global_position.x-global_position.x)
		if motion.x!=0: side=signf(motion.x)
		var hit:=HitData.make(int(spec.get("damage",1)),Vector2(side,0),self,bool(spec.get("parryable",kind=="kunai")))
		hit.kind="hazard"
		var outcome: int=area.take_hit(hit)
		if outcome==HitData.Result.HIT or outcome==HitData.Result.PARRIED: hit_ids.append(area.get_instance_id())
		if outcome==HitData.Result.PARRIED and kind!="kunai": cancel(); return
		if kind=="kunai" and outcome==HitData.Result.HIT:
			# A web ball also clings and slows.
			if style=="web" and area.get_parent().has_method("chill"): area.get_parent().chill(1.5)
			cancel()
			return

func on_parried(_by: Node) -> void:
	# A parried kunai flies back at whoever threw it.
	if kind!="kunai": return
	deflected=true
	motion=-motion*1.25
	hit_ids.clear()
	Sound.play("parry",-8,1.2)

func _draw() -> void:
	if cancelled: return
	var warning: bool=age<warning_seconds
	var fraction: float=clampf(age/maxf(warning_seconds,.001),0,1)
	var c: Vector2=_box_center()
	match kind:
		"kunai":
			draw_set_transform(Vector2.ZERO,motion.angle())
			var tint:=Color("fff1c2") if deflected else Color("c9ccd3")
			match style:
				"web":
					draw_circle(Vector2.ZERO,7,Color(1,1,1,.85))
					for k in 6: draw_line(Vector2.ZERO,Vector2.from_angle(k*TAU/6)*11,Color(1,1,1,.5),1)
					draw_line(Vector2(-8,0),Vector2(-30,0),Color(1,1,1,.3),1)
				"feather":
					draw_colored_polygon(PackedVector2Array([Vector2(12,0),Vector2(0,-4),Vector2(-12,-2),Vector2(-12,2),Vector2(0,4)]),Color("fff1c2") if deflected else Color("1d1a22"))
					draw_line(Vector2(-14,0),Vector2(12,0),Color("6a6470"),1)
				"water":
					draw_circle(Vector2.ZERO,7,Color("6ab8e8"))
					draw_circle(Vector2(2,-2),3,Color(1,1,1,.7))
					for k in 3: draw_rect(Rect2(-12-k*7,-1+k%2*2,4,3),Color(.42,.72,.9,.6-k*.15))
				"wind":
					draw_arc(Vector2(-6,0),dimensions.y*.7,-1.2,1.2,12,Color(.9,.97,1,.9),3)
					draw_arc(Vector2(-12,0),dimensions.y*.55,-1.1,1.1,10,Color(.8,.92,1,.5),2)
				_:
					draw_colored_polygon(PackedVector2Array([Vector2(10,0),Vector2(2,-3),Vector2(-6,-2),Vector2(-6,2),Vector2(2,3)]),tint)
					draw_rect(Rect2(-12,-1,6,2),Color("3a2a22"))
					draw_circle(Vector2(-13,0),2,Color("3a2a22"))
					draw_line(Vector2(-14,0),Vector2(-26,0),Color(1,1,1,.25),2)
			draw_set_transform(Vector2.ZERO)
		"shockwave","fire":
			if warning:
				_ground_mark(fraction)
				return
			var t: float=clampf((age-warning_seconds)/maxf(active_seconds,.001),0,1)
			if style=="spider":
				# A spiderling scuttling along the floor.
				var dir: float=signf(motion.x) if motion.x!=0 else 1.0
				var step: float=sin(age*40)*2
				draw_circle(Vector2(0,-7),6,Color("2a2420"))
				draw_circle(Vector2(dir*6,-8),3.5,Color("3a2e28"))
				for k in 4:
					var x: float=-5+k*3.5
					draw_line(Vector2(x,-6),Vector2(x-5,-1+(step if k%2 else -step)),Color("15110e"),1.5)
					draw_line(Vector2(x,-6),Vector2(x+5,-1+(-step if k%2 else step)),Color("15110e"),1.5)
				draw_rect(Rect2(-3,-11,6,2),Color("e0b44a"))
				return
			if style=="wind":
				# A low whirlwind.
				for k in 4:
					var r: float=dimensions.x*(.25+k*.08)
					draw_arc(Vector2(0,-dimensions.y*(.2+k*.2)),r,age*12+k,age*12+k+4.2,14,Color(.9,.97,1,.75-k*.12),2)
				return
			var height: float=dimensions.y*(1.0 if kind=="fire" else sin(minf(1.0,t*3)*PI*.5))
			var body: Color=_style_colour()
			var points:=PackedVector2Array([Vector2(-dimensions.x/2,0)])
			for i in 9:
				var x: float=-dimensions.x/2+i*dimensions.x/8
				points.append(Vector2(x,-height*(.55+.35*absf(sin(i*1.7+age*(18 if kind=="fire" else 9))))))
			points.append(Vector2(dimensions.x/2,0))
			draw_colored_polygon(points,Color(body,.85))
			for i in 4: draw_rect(Rect2(-dimensions.x/2+i*dimensions.x/4+4,-height*.4,4,4),body.lightened(.4))
		"falling":
			_ground_mark(fraction)
			if warning:
				var drop: float=lerpf(-560,-dimensions.y*.5,fraction*fraction)
				_falling_body(Vector2(0,drop))
			else:
				_falling_body(Vector2(0,-dimensions.y*.5))
				draw_rect(Rect2(-dimensions.x*.6,-6,dimensions.x*1.2,6),Color(.9,.85,.75,.5))
		"spikes":
			if warning:
				_ground_mark(fraction)
				for i in 5: draw_rect(Rect2(-dimensions.x/2+i*dimensions.x/5+4,-3,6,3),Color(accent,.4+fraction*.5))
				return
			var t: float=clampf((age-warning_seconds)/.12,0,1)
			for i in 5:
				var x: float=-dimensions.x/2+i*dimensions.x/5
				var h: float=dimensions.y*t*(.7+.3*sin(i*2.3))
				draw_colored_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+dimensions.x/10,-h),Vector2(x+dimensions.x/5,0)]),_style_colour())
				draw_line(Vector2(x+dimensions.x/10,-h),Vector2(x+dimensions.x/10,-h*.4),Color(1,1,1,.6),1)
		"wisp":
			var flick: float=.8+.2*sin(age*30)
			draw_circle(Vector2.ZERO,dimensions.x*.9,Color(1,.6,.25,.12*flick))
			draw_circle(Vector2.ZERO,dimensions.x*.45,Color(1,.55,.2,.85*flick))
			draw_circle(Vector2(0,-2),dimensions.x*.22,Color(1,.92,.6,flick))
			draw_colored_polygon(PackedVector2Array([Vector2(-6,0),Vector2(0,-dimensions.x),Vector2(6,0)]),Color(1,.7,.3,.7*flick))
		"blast":
			if warning:
				var r: float=dimensions.x*.5
				draw_arc(Vector2.ZERO,r,0,TAU,24,Color(accent,.35+.5*fraction),2)
				draw_arc(Vector2.ZERO,r*fraction,0,TAU,20,Color(accent,.6),2)
				return
			var t: float=clampf((age-warning_seconds)/maxf(active_seconds,.001),0,1)
			draw_circle(Vector2.ZERO,dimensions.x*.5*(.6+.4*t),Color(1,.6,.2,.75*(1-t)))
			draw_circle(Vector2.ZERO,dimensions.x*.3,Color(1,.95,.7,(1-t)))
		"breath":
			var t: float=clampf((age-warning_seconds)/maxf(active_seconds,.001),0,1)
			var dir: float=float(source.facing) if is_instance_valid(source) else 1.0
			for i in 26:
				var along: float=fposmod(i*.137+age*1.8,1.0)
				var spread: float=along*dimensions.y*.5
				var at:=Vector2(dir*(along*dimensions.x-dimensions.x*.5),sin(i*7.1)*spread)
				draw_rect(Rect2(at,Vector2(4,4)),Color(.85,.95,1,.8*(1-along)*(1-t*.5)))
		"smoke":
			var t: float=clampf(age/maxf(warning_seconds+active_seconds,.001),0,1)
			var fade: float=minf(1.0,age*3)*minf(1.0,(warning_seconds+active_seconds-age)*1.5)
			for i in 9:
				var at:=Vector2(sin(i*2.4)*dimensions.x*.4,cos(i*1.7)*dimensions.y*.3-t*20)
				draw_circle(at,dimensions.x*(.18+.05*sin(i+age)),Color(.16,.15,.18,.82*fade))
		_:
			draw_circle(c,8,accent)

func _ground_mark(fraction: float) -> void:
	# The exact footprint, brightening as the strike nears.
	draw_rect(Rect2(-dimensions.x/2,-3,dimensions.x,3),Color(accent,.35+fraction*.5))
	draw_rect(Rect2(-dimensions.x/2,-9,2,9),Color(accent,.8))
	draw_rect(Rect2(dimensions.x/2-2,-9,2,9),Color(accent,.8))

func _style_colour() -> Color:
	match style:
		"fire": return Color("ff6b1b")
		"ice": return Color("cfe9fb")
		"shadow": return Color("4a3a5a")
		"water": return Color("6ab8e8")
	return Color("9b8f84")

func _falling_body(at: Vector2) -> void:
	match style:
		"bell":
			draw_colored_polygon(PackedVector2Array([at+Vector2(-16,-14),at+Vector2(16,-14),at+Vector2(22,20),at+Vector2(-22,20)]),Color("8f7a52"))
			draw_rect(Rect2(at+Vector2(-22,16),Vector2(44,5)),Color("c9a46a"))
		"naginata":
			draw_line(at+Vector2(0,-40),at+Vector2(0,10),Color("cfe9fb"),3)
			draw_colored_polygon(PackedVector2Array([at+Vector2(-5,10),at+Vector2(0,30),at+Vector2(5,10)]),Color("ffffff"))
		"debris":
			draw_rect(Rect2(at+Vector2(-dimensions.x*.4,-10),Vector2(dimensions.x*.8,18)),Color("3a2620"))
			draw_rect(Rect2(at+Vector2(-dimensions.x*.3,-6),Vector2(10,4)),Color("ff8b3e"))
			draw_circle(at+Vector2(0,-14),8,Color(1,.5,.15,.6))
		"icicle":
			draw_colored_polygon(PackedVector2Array([at+Vector2(-8,-20),at+Vector2(8,-20),at+Vector2(0,20)]),Color("cfe9fb"))
		"web":
			draw_line(at+Vector2(0,-600),at+Vector2(0,-8),Color(1,1,1,.35),1)
			draw_circle(at,10,Color(1,1,1,.8))
			for k in 6: draw_line(at,at+Vector2.from_angle(k*TAU/6)*16,Color(1,1,1,.45),1)
		"feather":
			draw_set_transform(at,sin(age*6)*.5)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-18),Vector2(6,0),Vector2(0,18),Vector2(-6,0)]),Color("1d1a22"))
			draw_line(Vector2(0,-18),Vector2(0,20),Color("6a6470"),1)
			draw_set_transform(Vector2.ZERO)
		"fireball":
			var flick: float=.8+.2*sin(age*30)
			draw_circle(at,16,Color(1,.5,.15,.35*flick))
			draw_circle(at,10,Color(1,.6,.2,flick))
			draw_circle(at+Vector2(0,-2),5,Color(1,.95,.6,flick))
			draw_colored_polygon(PackedVector2Array([at+Vector2(-8,-4),at+Vector2(0,-26),at+Vector2(8,-4)]),Color(1,.7,.3,.7*flick))
		_:
			draw_colored_polygon(PackedVector2Array([at+Vector2(-dimensions.x*.4,-8),at+Vector2(-dimensions.x*.2,-18),at+Vector2(dimensions.x*.3,-16),at+Vector2(dimensions.x*.42,0),at+Vector2(dimensions.x*.2,12),at+Vector2(-dimensions.x*.35,10)]),Color("6e6a72"))
			draw_rect(Rect2(at+Vector2(-6,-10),Vector2(8,4)),Color("8a8690"))
