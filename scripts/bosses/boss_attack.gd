extends Area2D
## Marked, finite guardian attacks. Each shows its warning on the exact spot it will strike
## before it can hurt. Kinds: kunai (thrown, parried back at the thrower), shockwave (runs along
## the floor; jump it), falling (rocks, bells, debris, ice blades dropping onto a marker), spikes
## (rise from the floor), wisp (drifting fire), blast (a lantern bursting), breath (freezes),
## smoke (hides, never hurts), fire (a burning patch on the floor), shout (goes with the guardian and
## throws whoever is near it off).
## The sign painted over a guardian that draws breath: its size, and how far above the reach of the shout
## it stands (px; clear of whoever is up there).
const SIGN_SIZE: float=60.0
const SIGN_ABOVE: float=66.0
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
	if kind=="kunai": add_to_group("blades")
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

## Whatever is thrown at him, his blade can cut out of the air (see Hitbox.meets_blades).
func crossable() -> bool:
	return is_dangerous() and not deflected

func box() -> Rect2:
	return Rect2(global_position-dimensions*.5,dimensions).grow(3)

func cut_down() -> void:
	var fx=get_parent().get("fx")
	if fx!=null:
		if style in ["web","water","wind"]: fx.burst(position,Color("d8f1ff"),10,150)
		else: fx.halves(position,motion.normalized(),Color("4a4450") if style=="feather" else Color("c9ccd3"))
	cancel()

## A hit holds its owner still: what he has only marked so far waits with him, and the blow falls when he strikes.
## (What is on its way already goes on.)
func waits() -> bool:
	return age<warning_seconds and HitFreeze.stops(source)

func _box_center() -> Vector2:
	# Ground attacks stand on the floor line; flying ones are centred on their position.
	return Vector2(0,-dimensions.y/2) if kind in ["shockwave","spikes","fire","falling"] else Vector2.ZERO

func _physics_process(delta: float) -> void:
	if cancelled or waits(): return
	age+=delta
	if kind=="shout":
		# A guardian that reels, falls or changes its shape has no breath left for it.
		if not is_instance_valid(source) or source.state in ["staggered","phase_shift","dying","defeated","aborted"]:
			cancel()
			return
		position=source.position+source.profile.body_center
		if age>=warning_seconds and age-delta<warning_seconds: _let_out()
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

## The box in which it strikes now; empty while it can do nothing to anybody. (A shout is round: the box around it.)
func danger_box() -> Rect2:
	if not is_dangerous(): return Rect2()
	var reach: Vector2=Vector2.ONE*dimensions.x if kind=="shout" else dimensions
	var middle: Vector2=_box_center()
	if kind=="spikes":
		# Spikes hurt only as high as they have risen, so the hit matches what is drawn.
		reach.y*=clampf((age-warning_seconds)/.12,.15,1.0)
		middle.y=-reach.y*.5
	return Rect2(global_position+middle-reach*.5,reach)

func _strike() -> void:
	var struck: Rect2=danger_box()
	var query:=PhysicsShapeQueryParameters2D.new()
	shape.size=struck.size
	query.shape=shape
	query.transform=Transform2D(0,struck.get_center())
	if kind=="shout":
		var around:=CircleShape2D.new()
		around.radius=dimensions.x*.5
		query.shape=around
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
		elif side==0.0: side=-1.0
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

## The breath is drawn; now everybody hears it.
func _let_out() -> void:
	Sound.play("boss_phase",-7,1.45)
	Sound.play("heavy_slam",-12,1.3)
	var home=get_parent()
	if home.has_signal("tremor"): home.tremor.emit(4.0)
	if home.get("fx")!=null: home.fx.ring(position,accent.lightened(.35),dimensions.x*.62,.35)

func on_parried(_by: Node) -> void:
	# A parried kunai flies back at whoever threw it.
	if kind!="kunai": return
	deflected=true
	motion=-motion*1.25
	hit_ids.clear()
	Sound.play("parry",-8,1.2)

# --- Drawing ------------------------------------------------------------------------------------
## Every picture comes from BlowArt. First the mark of what will be struck, then the blow itself.
## What falls down: its picture, the cells it goes through on its way and how many a second, and how far
## its middle lies above the floor when it has come down (less than half its height: it is stuck).
const FALLS: Dictionary={"bell":["bell",[0,1,2,1],6.0,24.0],"naginata":["glaive",[0],1.0,27.0],"debris":["debris",[0,1,2],12.0,9.0],"icicle":["icicle",[0,0,1,1],3.0,20.0],
	"web":["web_drop",[0,1],3.0,18.0],"feather":["plume",[0,1,2,1],5.0,19.0],"skull":["skull",[0,1,2,3,2,1],10.0,20.0],"foxfire":["foxfall",[0,1,2,3],12.0,19.0],
	"fireball":["fireball",[0,1,2,3],12.0,19.0]}
const SPIKE_PICTURES: Dictionary={"ice":"crystal","water":"jet"}
const DUST:=Color("cdbfa8")

func _draw() -> void:
	if cancelled: return
	var warning: bool=age<warning_seconds
	var fraction: float=clampf(age/maxf(warning_seconds,.001),0,1)
	var t: float=clampf((age-warning_seconds)/maxf(active_seconds,.001),0,1)
	match kind:
		"kunai": _draw_thrown()
		"shockwave","fire":
			if warning: _ground_mark(fraction)
			elif kind=="fire": _draw_flames()
			else: _draw_runner(t)
		"falling": _draw_falling(warning,fraction,t)
		"spikes": _draw_spikes(warning,fraction)
		"wisp": BlowArt.draw(self,"wisp",int(age*13.0+get_instance_id()%6),Vector2.ZERO)
		"blast": _draw_blast(warning,fraction,t)
		"shout": _draw_shout(warning,fraction,t)
		"breath": _draw_breath(t)
		"smoke": _draw_smoke()
		_: draw_rect(Rect2(_box_center()-Vector2(4,4),Vector2(8,8)),accent)

func _draw_thrown() -> void:
	var back: Vector2=-motion.normalized()
	match style:
		"web":
			draw_line(back*10,back*34,Color(1,1,1,.35),1)
			BlowArt.draw(self,"web",int(age*16.0),Vector2.ZERO)
		"wind": BlowArt.draw(self,"gale",int(age*16.0),Vector2.ZERO,signf(motion.x),Color("fff1c2") if deflected else Color.WHITE)
		_:
			if style!="water": draw_line(back*20,back*38,Color(1,1,1,.28),2)
			BlowArt.aimed(self,{"feather":"feather","water":"spit"}.get(style,"kunai"),motion,Vector2.ZERO,1 if deflected else 0)

## What runs along the floor. It comes up out of the ground in the first third of its way.
func _draw_runner(t: float) -> void:
	var way: float=signf(motion.x) if motion.x!=0 else 1.0
	var tall: float=dimensions.y
	var high: float=tall*sin(minf(1.0,t*3.0)*PI*.5)
	var beat: int=int(age*13.0)
	match style:
		"spider": BlowArt.draw(self,"spider",int(age*18.0),Vector2.ZERO,way)
		"crescent":
			# The ronin's own Wind Blade, in the colour of his shadow.
			var fade: float=minf(1.0,(1.0-t)*5.0)
			var picture: String="crescent" if tall>44.0 else "crescent_low"
			BlowArt.draw(self,picture,beat%3,Vector2.ZERO,way,Color(accent.lightened(.12),.9*fade))
			BlowArt.draw(self,picture,3+beat%3,Vector2.ZERO,way,Color(1,1,1,fade))
		"wind": BlowArt.draw(self,"whirl" if tall>40.0 else "whirl_low",int(age*20.0),Vector2.ZERO,way)
		"fire": BlowArt.rise(self,"fire_low" if tall<=30.0 else ("fire_run" if tall<=50.0 else "fire_tall"),beat,Vector2.ZERO,high,way)
		"ice": BlowArt.rise(self,"ice_run",beat,Vector2.ZERO,high,way)
		"water": BlowArt.rise(self,"water_run" if tall>34.0 else "water_low",beat,Vector2.ZERO,high,way)
		"shadow": BlowArt.rise(self,"shade_run",beat,Vector2.ZERO,high,way)
		_: BlowArt.rise(self,"stone_run" if tall>34.0 else "stone_low",beat,Vector2.ZERO,high,way)

## A patch of the floor that burns: one flame next to the other.
func _draw_flames() -> void:
	var count: int=maxi(2,int(dimensions.x/11.0))
	var out: float=minf(1.0,(warning_seconds+active_seconds-age)*4.0)
	draw_rect(Rect2(-dimensions.x*.5,-3,dimensions.x,3),Color(1,.56,.16,.55*out))
	for k in count:
		var x: float=-dimensions.x*.5+(k+.5)*dimensions.x/count
		BlowArt.rise(self,"flame",int(age*12.0)+k*2,Vector2(x,0),dimensions.y*(.72+.28*absf(sin(k*2.3+age*3.0)))*out,1.0 if k%2 else -1.0)

func _draw_falling(warning: bool,fraction: float,t: float) -> void:
	_ground_mark(fraction)
	var look: Array=FALLS.get(style,["rock",[posmod(int(origin.x),3)],1.0,20.0])
	var at:=Vector2(0,lerpf(-560,-float(look[3]),fraction*fraction) if warning else -float(look[3]))
	if style=="web": draw_line(at+Vector2(0,-600),at+Vector2(0,-30),Color(1,1,1,.4),1)
	# It turns in the air and lies still once it is down.
	var cell: int=int(age*float(look[2])) if warning or float(look[2])>9.0 else 0
	BlowArt.fallen(self,look[0],look[1][cell%look[1].size()],at)
	if warning: return
	for side: float in [-1.0,1.0]:
		for k in 2: BlowArt.draw(self,"puff",1+k+int(t*3.0),Vector2(side*(dimensions.x*.38+t*20.0+k*11.0),-5-k*3),side,Color(DUST,.8*(1.0-t*.6)))

## Spikes of stone or ice, or jets of water. They hurt only as high as they have come up.
func _draw_spikes(warning: bool,fraction: float) -> void:
	if warning:
		_ground_mark(fraction)
		for i in 5: draw_rect(Rect2(-dimensions.x/2+i*dimensions.x/5+4,-3-2*(i%2),6,3+2*(i%2)),Color(accent,.4+fraction*.5))
		return
	var up: float=clampf((age-warning_seconds)/.12,0,1)
	for i in 5:
		var x: float=-dimensions.x*.5+(i+.5)*dimensions.x/5.0
		BlowArt.rise(self,SPIKE_PICTURES.get(style,"stake"),i+(int(age*14.0) if style=="water" else 0),Vector2(x,0),dimensions.y*up*(.74+.26*absf(sin(i*2.3+1.0))),1.0 if i%2 else -1.0)
	if style=="ice": for i in 6: BlowArt.draw(self,"puff",i%2,Vector2(-dimensions.x*.5+i*dimensions.x/5.0,-2),1.0)

func _draw_blast(warning: bool,fraction: float,t: float) -> void:
	var r: float=dimensions.x*.5
	if warning:
		BlowArt.ring(self,Vector2.ZERO,r,Color(accent,.4+.5*fraction),3.0,age*.5)
		BlowArt.ring(self,Vector2.ZERO,r*fraction,Color(accent,.65),3.0,-age*.5)
		return
	# A ring that closes (the neck of the innkeeper), the ring of a struck kettle, or a fire that bursts.
	var tone: Color=Color(accent.lightened(.45),1.0-t*.5)
	match style:
		"noose": BlowArt.draw(self,"snap",int(t*4.0),Vector2.ZERO,1.0,tone)
		"toll": BlowArt.draw(self,"snap",2-mini(2,int(t*6.0)),Vector2.ZERO,1.0,tone,r/76.0)
		_: BlowArt.draw(self,"burst_big" if r>50.0 else "burst",mini(5,int(t*6.0)),Vector2.ZERO)

func _draw_shout(warning: bool,fraction: float,t: float) -> void:
	var r: float=dimensions.x*.5
	if warning:
		# How far it will carry, the breath being drawn, and the sign 喝 painted over its head.
		draw_circle(Vector2.ZERO,r,Color(accent,.05+.13*fraction))
		BlowArt.ring(self,Vector2.ZERO,r,Color(accent.lightened(.35),.5+.5*fraction),4.0,age*.3)
		BlowArt.ring(self,Vector2.ZERO,lerpf(r,r*.3,fraction),Color(1,1,1,.35+.45*fraction),3.0,-age*.6)
		_sign(r,accent.lightened(.45),fraction)
		return
	draw_circle(Vector2.ZERO,r,Color(accent.lightened(.4),.24*(1-t)))
	BlowArt.ring(self,Vector2.ZERO,r*(.6+.4*t),Color(1,1,1,.95-.5*t),7.0)
	for k in 16:
		var way:=Vector2.from_angle(k*TAU/16.0+.1)
		draw_line(way*r*(.45+.3*t),way*r*(.7+.3*t),Color(1,1,1,.8-.5*t),3)
	_sign(r,Color.WHITE,1.0)

## The breath of the snow guard: clouds near her mouth, stars of ice further on.
func _draw_breath(t: float) -> void:
	var dir: float=float(source.facing) if is_instance_valid(source) else 1.0
	for i in 28:
		var along: float=fposmod(i*.137+age*1.8,1.0)
		var at:=Vector2(dir*(along*dimensions.x-dimensions.x*.5),sin(i*7.1)*along*dimensions.y*.5)
		var tone:=Color(.88,.96,1,.9*(1-along*.8)*(1-t*.5))
		if i%4==0: BlowArt.draw(self,"puff",int(along*5.9),at,1.0,Color(tone,tone.a*.6))
		else: BlowArt.draw(self,"frost",i%4,at,1.0,tone)

func _draw_smoke() -> void:
	var t: float=clampf(age/maxf(warning_seconds+active_seconds,.001),0,1)
	var fade: float=minf(1.0,age*3)*minf(1.0,(warning_seconds+active_seconds-age)*1.5)
	var large: bool=dimensions.x>140.0
	for i in 9:
		var at:=Vector2(sin(i*2.4)*dimensions.x*.4,cos(i*1.7)*dimensions.y*.3-t*20+sin(age*2.0+i)*3.0)
		BlowArt.draw(self,"smoke",i,at,1.0 if i%2 else -1.0,Color(1,1,1,.84*fade),2.0 if large else 1.0)

## The sign of the shout, stroke by stroke: with the last one the breath is out.
func _sign(r: float,color: Color,reveal: float) -> void:
	var at:=Vector2(-SIGN_SIZE*.5,-r-SIGN_ABOVE-SIGN_SIZE)
	KanjiArt.draw_char(self,"喝",at+Vector2(2,2),SIGN_SIZE,Color(.05,.04,.08,.8),6.0,reveal)
	KanjiArt.draw_char(self,"喝",at,SIGN_SIZE,color,3.4,reveal)

## The exact footprint, brightening as the strike nears.
func _ground_mark(fraction: float) -> void: BlowArt.mark(self,Vector2.ZERO,dimensions.x,fraction,accent)
