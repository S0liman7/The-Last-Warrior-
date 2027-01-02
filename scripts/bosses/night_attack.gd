extends "res://scripts/bosses/boss_attack.gd"
## What the yokai of the night parade throw, call down and let rise. It lives like every other attack
## of a guardian (see boss_attack.gd): first a mark or a harmless wind-up, then the blow, then nothing.
##   lob      thrown in an arc onto its mark, where it bursts; `stays`: seconds the puddle remains
##   disc     flies out, stops, and comes back to whoever threw it (parry: it strikes him instead)
##   needle   straight, thin and fast (parry: it flies back)
##   foxfire  circles its owner, then flies at the ronin; his blade can put it out
##   bolt     falls from the sky onto its mark
##   wave     a wall of water along the floor: dash through it, or stand above it
##   hand     a hand (or a tail) that reaches up out of the ground
##   gust     hot or roaring breath in front of its owner
##   rank     something that runs along the floor: jump over it
##   current  lightning through the whole floor: be in the air when it comes
const NIGHT_KINDS: Array[String]=["lob","disc","needle","foxfire","bolt","wave","hand","gust","rank","current"]
const STANDS: Array[String]=["bolt","wave","hand","rank","current"]
## Thrown things that the ronin's blade can cut out of the air.
const THROWN: Array[String]=["lob","disc","needle","foxfire"]
const LOB_GRAVITY: float=1500.0
## How wide the burst of a thrown thing is against its own size, and how long it lasts.
const SPLASH_SECONDS: float=.16
var landed: bool=false
var puddle: bool=false
var turned: bool=false
var spin: float=0.0
var hum: float=0.0

func _ready() -> void:
	super()
	if kind in THROWN and not spec.get("solid",false): add_to_group("blades")
	if kind=="lob":
		var flight: float=float(spec.get("duration",.8))
		var way: Vector2=spec.to-position
		motion=Vector2(way.x/flight,(way.y-.5*LOB_GRAVITY*flight*flight)/flight)
		active_seconds=flight+SPLASH_SECONDS+float(spec.get("stays",0.0))
	elif kind=="disc":
		active_seconds=maxf(active_seconds,float(spec.get("turn",.5))*2.0+1.2)

func is_dangerous() -> bool:
	if puddle and style=="mochi": return false
	return super()

func crossable() -> bool:
	return kind in THROWN and not landed and super()

func cut_down() -> void:
	var fx=get_parent().get("fx")
	if fx!=null: fx.burst(position,colour(),12,170)
	cancel()

func _box_center() -> Vector2:
	if landed: return Vector2(0,-dimensions.y*.5)
	return Vector2(0,-dimensions.y*.5) if kind in STANDS else Vector2.ZERO

func _physics_process(delta: float) -> void:
	if cancelled or waits(): return
	age+=delta
	spin+=delta*14.0
	if source!=null and not is_instance_valid(source) or is_instance_valid(source) and source.health.dead:
		cancel()
		return
	var live: bool=age>=warning_seconds
	if live and age-delta<warning_seconds: _begin()
	match kind:
		"lob": if live and not landed: _fly_lob(delta)
		"disc": if live: _fly_disc(delta)
		"needle": if live: _fly_straight(delta)
		"foxfire":
			if not live and spec.has("centre"):
				# A ring around a place: they close on it from all sides.
				var around: float=float(spec.get("angle",0.0))+age*float(spec.get("turning",0.0))
				position=spec.centre+Vector2(cos(around),sin(around))*float(spec.get("reach",180.0))*(1.35-.35*minf(1.0,age*3.0))
			elif not live and is_instance_valid(source):
				var angle: float=float(spec.get("angle",0.0))+age*float(spec.get("turning",3.4))
				var reach: float=float(spec.get("reach",74.0))*minf(1.0,age*3.0)
				position=source.position+spec.get("anchor",Vector2(0,-40))+Vector2(cos(angle),sin(angle)*.55)*reach
			elif live: _fly_straight(delta)
		"wave","rank":
			if live:
				position+=motion*delta
				if position.x<spec.get("left",330.0) or position.x>spec.get("right",1710.0):
					cancel()
					return
		"gust":
			if is_instance_valid(source): position=source.position+spec.get("anchor",Vector2(90,-30))*Vector2(source.facing,1)
	if cancelled: return
	if puddle and style=="mochi": _hold_feet()
	if is_dangerous(): _touch()
	if cancelled: return
	if age>=warning_seconds+active_seconds:
		cancel()
		return
	queue_redraw()

## The moment it becomes real.
func _begin() -> void:
	var home=get_parent()
	match kind:
		"current": Sound.play("thunder",-7,1.35)
		"bolt":
			Sound.play("thunder" if style=="thunder" else "ki_ready",-9,1.0+.1*sin(position.x))
			if home.has_signal("tremor") and style=="thunder": home.tremor.emit(3.0)
			if home.get("fx")!=null: home.fx.burst(position+Vector2(0,-6),colour(),10,190)
		"hand":
			Sound.play({"bone":"bone_rattle","tail":"pounce"}.get(style,"water_surge"),-12,1.0+.08*sin(position.x))
			if home.get("fx")!=null: home.fx.dust(position,0,6,1.1)
		"foxfire":
			var target=get_tree().get_first_node_in_group("player")
			var goal: Vector2=spec.centre if spec.has("centre") else (target.position+Vector2(0,-22) if target!=null else position+Vector2.RIGHT)
			var aim: Vector2=(goal-position).normalized()
			motion=aim*float(spec.get("speed",420.0))
			Sound.play("fox_fire",-14,1.2)

func _fly_lob(delta: float) -> void:
	motion.y+=LOB_GRAVITY*delta
	position+=motion*delta
	if position.y<spec.to.y or motion.y<0: return
	# It bursts on the floor.
	landed=true
	position.y=spec.to.y
	hit_ids.clear()
	var wide: float=float(spec.get("splash",dimensions.x*2.2))
	dimensions=Vector2(wide,float(spec.get("splash_height",44.0)))
	age=warning_seconds+active_seconds-SPLASH_SECONDS-float(spec.get("stays",0.0))
	Sound.play({"venom":"water_splash","mochi":"stone_land","boulder":"heavy_slam"}.get(style,"stone_crack"),-9)
	var home=get_parent()
	if home.get("fx")!=null: home.fx.burst(position+Vector2(0,-6),colour(),12,190)
	if style=="boulder" and home.has_signal("tremor"): home.tremor.emit(5.0)

## Rice dough does not hurt; it holds whoever steps into it.
func _hold_feet() -> void:
	var ronin=get_tree().get_first_node_in_group("player")
	if ronin!=null and ronin.is_on_floor() and absf(ronin.position.x-position.x)<dimensions.x*.5+8.0 and absf(ronin.position.y-position.y)<14.0: ronin.stick(.3)

func _fly_disc(delta: float) -> void:
	if deflected:
		if is_instance_valid(source): motion=(source.position+source.profile.body_center-position).normalized()*760.0
	elif not turned:
		var turn: float=float(spec.get("turn",.5))
		motion=spec.velocity*(1.0-(age-warning_seconds)/turn)
		if age-warning_seconds>=turn:
			turned=true
			hit_ids.clear()
	elif is_instance_valid(source):
		var home_at: Vector2=source.position+source.profile.body_center
		motion=motion.move_toward((home_at-position).normalized()*absf(float(spec.velocity.length())),delta*2200.0)
		if position.distance_to(home_at)<34.0:
			Sound.play("kettle_ring",-16,1.3)
			cancel()
			return
	position+=motion*delta

func _fly_straight(delta: float) -> void:
	var step: Vector2=motion*delta
	var ray:=PhysicsRayQueryParameters2D.create(global_position,global_position+step+step.normalized()*dimensions.x*.4,1)
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		var home=get_parent()
		if home.get("fx")!=null: home.fx.burst(position,colour(),6,110)
		cancel()
		return
	position+=step

func danger_box() -> Rect2:
	if not is_dangerous(): return Rect2()
	var reach: Vector2=dimensions
	if kind=="hand": reach.y*=risen()
	var middle: Vector2=Vector2(0,-reach.y*.5) if kind=="hand" else _box_center()
	return Rect2(global_position+middle-reach*.5,reach)

## Whoever it touches is struck (once); a thrown thing that was parried looks for its owner instead.
func _touch() -> void:
	if landed and not puddle and age>=warning_seconds+active_seconds-float(spec.get("stays",0.0)) and float(spec.get("stays",0.0))>0:
		puddle=true
		dimensions.y=12.0
		hit_ids.clear()
	var struck: Rect2=danger_box()
	var query:=PhysicsShapeQueryParameters2D.new()
	shape.size=struck.size
	query.shape=shape
	query.transform=Transform2D(0,struck.get_center())
	query.collision_mask=16 if deflected else 8
	query.collide_with_areas=true
	query.collide_with_bodies=false
	for result in get_world_2d().direct_space_state.intersect_shape(query,8):
		var area=result.collider
		if not area is DeliveryHurtbox or hit_ids.has(area.get_instance_id()): continue
		if deflected:
			hit_ids.append(area.get_instance_id())
			var back:=HitData.make(1,Vector2(signf(motion.x),0),null,false)
			back.stagger=float(spec.get("returned",22.0))
			back.kind="deflect"
			area.take_hit(back)
			cancel()
			return
		var side: float=signf(motion.x) if motion.x!=0 else signf(area.global_position.x-global_position.x)
		if side==0.0: side=-1.0
		var turnable: bool=bool(spec.get("parryable",kind in ["disc","needle"])) and not landed
		var hit:=HitData.make(int(spec.get("damage",1)),Vector2(side,0),self,turnable)
		hit.kind="hazard"
		var outcome: int=area.take_hit(hit)
		if outcome==HitData.Result.HIT or outcome==HitData.Result.PARRIED: hit_ids.append(area.get_instance_id())
		if outcome==HitData.Result.HIT and kind in ["needle","foxfire"]:
			cancel()
			return

## A parried throw goes back where it came from.
func on_parried(_by: Node) -> void:
	if kind not in ["disc","needle"]: return
	deflected=true
	motion=-motion*1.25
	if is_instance_valid(source): motion=(source.position+source.profile.body_center-position).normalized()*maxf(620.0,motion.length())
	active_seconds+=1.0
	hit_ids.clear()
	Sound.play("parry",-8,1.2)

## How far a hand has come out of the ground, 0..1.
func risen() -> float:
	var t: float=(age-warning_seconds)/maxf(active_seconds,.001)
	return clampf(minf(t*6.0,(1.0-t)*5.0),.05,1.0)

func colour() -> Color:
	return {"tail":Color("8fd8ff"),"lid":Color("d8a86a"),"fox":Color("8fd8ff"),"thunder":Color("fff0a0"),"ball":Color("fff0a0"),"venom":Color("a6d04a"),"mochi":Color("f4efe2"),"moon":Color("fff3c4"),
		"sea":Color("6f9fc8"),"bone":Color("e8dfc8"),"boulder":Color("aebccc"),"steam":Color("eef4f6"),"roar":Color("dfeefa"),"pin":Color("ffd98a"),"skull":Color("e8dfc8"),
		"lantern":Color("ffc46a"),"parade":Color("b79ad0"),"legs":Color("c8603a"),"ribs":Color("7ff0c0"),"coil":Color("c8603a")}.get(style,accent)

# --- Drawing: every picture comes from BlowArt ------------------------------------------------------
func _draw() -> void:
	if cancelled: return
	var before: bool=age<warning_seconds
	var fraction: float=clampf(age/maxf(warning_seconds,.001),0,1)
	var t: float=clampf((age-warning_seconds)/maxf(active_seconds,.001),0,1)
	match kind:
		"lob": _draw_lob(before)
		"disc": BlowArt.draw(self,"lid",int(spin*.8),Vector2.ZERO,1.0,Color(1.3,1.25,1.1) if deflected else Color.WHITE)
		"needle":
			draw_line(-motion.normalized()*26,-motion.normalized()*56,Color(1,1,1,.3),2)
			BlowArt.aimed(self,"pin",motion,Vector2.ZERO,1 if deflected else 0)
		"foxfire": _draw_fire(before)
		"bolt": _draw_bolt(before,fraction,t)
		"wave":
			# It swells out of the floor, then it runs.
			BlowArt.rise(self,"wave",int(age*9.0),Vector2(-signf(motion.x)*14.0,0),dimensions.y*(1.0 if not before else .1+.55*fraction),signf(motion.x))
		"hand": _draw_hand(before,fraction,t)
		"gust": _draw_gust(before,t)
		"rank": _draw_rank(before,fraction)
		"current": _draw_current(before,fraction,t)

func _mark_at(at: Vector2,wide: float,fraction: float) -> void: BlowArt.mark(self,at,wide,fraction,accent,10.0)

func _draw_lob(before: bool) -> void:
	var c: Color=colour()
	if landed:
		var since: float=age-(warning_seconds+active_seconds-SPLASH_SECONDS-float(spec.get("stays",0.0)))
		var fade: float=clampf((warning_seconds+active_seconds-age)*4.0,0,1) if puddle else 1.0
		if puddle: BlowArt.draw(self,"dough" if style=="mochi" else "puddle",int(age*3.0),Vector2.ZERO,1.0,Color(1,1,1,fade))
		else: BlowArt.draw(self,{"mochi":"dough_splash","boulder":"rubble"}.get(style,"splash"),mini(2,int(since/SPLASH_SECONDS*3.0)),Vector2.ZERO)
		return
	# Its mark on the floor while it is in the air.
	_mark_at(spec.to-position,float(spec.get("splash",dimensions.x*2.2)),clampf(age/maxf(active_seconds,.01),0,1))
	if before: return
	for k in 3: draw_rect(Rect2((Vector2(-3,-3)-motion*.018*(k+1)).round(),Vector2(6-k,6-k)),Color(c,.6-.15*k))
	match style:
		"boulder": BlowArt.draw(self,"boulder",int(spin*.45)*(1 if motion.x>=0.0 else -1),Vector2.ZERO)
		"mochi": BlowArt.draw(self,"mochi",int(age*12.0),Vector2.ZERO)
		_: BlowArt.draw(self,"venom",int(age*12.0),Vector2.ZERO)

func _draw_fire(before: bool) -> void:
	var beat: int=int(age*13.0+float(spec.get("angle",0.0))*3.0)
	var shown:=Color(1,1,1,minf(1.0,age*4.0) if before else 1.0)
	if style=="lantern":
		if not before: for k in 3: BlowArt.draw(self,"wisp",beat+k,-motion.normalized()*(14.0+k*11.0),1.0,Color(1,1,1,.62-.18*k))
		BlowArt.draw(self,"lantern",[0,1,2,1][beat/2%4],Vector2.ZERO,1.0,shown)
	elif before: BlowArt.draw(self,"foxfire",beat,Vector2.ZERO,1.0,shown)
	else: BlowArt.aimed(self,"foxfly",motion,Vector2.ZERO,beat%2)

func _draw_bolt(before: bool,fraction: float,t: float) -> void:
	var c: Color=colour()
	var w: float=dimensions.x
	var h: float=dimensions.y
	var fade: float=1.0-t*t
	if before:
		_mark_at(Vector2.ZERO,w,fraction)
		if style=="moon":
			draw_colored_polygon(PackedVector2Array([Vector2(-w*.5*fraction,0),Vector2(-w*.3*fraction,-h),Vector2(w*.3*fraction,-h),Vector2(w*.5*fraction,0)]),Color(c,.10+.12*fraction))
			for side in [-1,1]: draw_line(Vector2(side*w*.5*fraction,0),Vector2(side*w*.3*fraction,-h),Color("7f8cf0",.35+.5*fraction),2)
		elif fmod(age,.12)<.06: draw_rect(Rect2(-1,-h,2,h),Color(c,.18+.3*fraction))
	elif style=="moon":
		BlowArt.draw(self,"moonbeam",int(age*20.0),Vector2.ZERO,1.0,Color(1,1,1,fade))
		for k in 6: BlowArt.draw(self,"frost",3,Vector2(sin(k*2.3+age*3)*w*.4,-fposmod(age*160+k*70,h*.8)),1.0,Color(1,1,1,fade))
	else:
		BlowArt.lightning(self,Vector2.ZERO,h,age,Color(1,1,1,fade))
		BlowArt.draw(self,"strike",int(t*3.0),Vector2.ZERO,1.0,Color(1,1,1,fade))

func _draw_hand(before: bool,fraction: float,t: float) -> void:
	if before:
		_mark_at(Vector2.ZERO,dimensions.x,fraction)
		for k in 5: draw_rect(Rect2(-dimensions.x*.4+k*dimensions.x*.2+sin(age*40+k)*2,-3-6*fraction*absf(sin(age*24+k*2)),5,5),Color(colour().darkened(.3),.5+.5*fraction))
		return
	# A hand closes while it stands; a tail sways.
	var tail: bool=style=="tail"
	BlowArt.rise(self,"fox_tail" if tail else ("bone_hand" if style=="bone" else "sea_hand"),int(age*10.0) if tail else mini(3,int(t*5.0)),Vector2.ZERO,dimensions.y*risen(),1.0 if int(origin.x)%2 else -1.0)

## Steam or a roar: clouds that grow as they roll through the whole space it fills.
func _draw_gust(before: bool,t: float) -> void:
	if before: return
	var way: float=float(source.facing) if is_instance_valid(source) else 1.0
	var c: Color=colour()
	var half: Vector2=dimensions*.5
	draw_colored_polygon(PackedVector2Array([Vector2(-way*half.x,-half.y*.25),Vector2(way*half.x*.7,-half.y),Vector2(way*half.x,-half.y*.5),Vector2(way*half.x,half.y*.6),Vector2(way*half.x*.7,half.y),Vector2(-way*half.x,half.y*.25)]),Color(c,.16*(1.0-t*.6)))
	for i in 20:
		var along: float=fposmod(i*.171+age*2.6,1.0)
		var at:=Vector2(way*(along*2.0-1.0)*half.x,sin(i*5.3+age*2.0)*(.12+along*.66)*half.y)
		BlowArt.draw(self,"puff",int(along*5.9),at,1.0 if i%2 else -1.0,Color(c.lightened(.3),.92*(1.0-t*.5)))
	for k in 3:
		var y: float=(k-1)*dimensions.y*.18
		draw_line(Vector2(-way*dimensions.x*.48,y*.3),Vector2(way*dimensions.x*(.2+.2*fposmod(age*3+k*.3,1.0)),y),Color(1,1,1,.5*(1.0-t)),2)

## The floor itself: first small sparks that creep along it, then one sheet of lightning.
func _draw_current(before: bool,fraction: float,t: float) -> void:
	var left: float=-dimensions.x*.5
	if before:
		for k in 30:
			var x: float=left+fposmod(k*.618034+floorf(age*14.0+fposmod(k*.37,1.0))*.137,1.0)*dimensions.x
			BlowArt.draw(self,"creep",mini(2,int(fraction*3.0+absf(sin(k*3.1+age*9.0))*.9)),Vector2(x,0),1.0 if k%2 else -1.0,Color(1,1,1,.45+.55*fraction))
		draw_rect(Rect2(left,-2,dimensions.x,2),Color(accent,.15+.5*fraction))
		return
	var fade: float=1.0-t*t
	draw_rect(Rect2(left,-dimensions.y*.8,dimensions.x,dimensions.y*.8),Color(accent,.18*fade))
	var beat: int=int(age*26.0)
	for k in int(ceilf(dimensions.x/60.0)): BlowArt.draw(self,"current",beat*5+k*7+(k*k)%5,Vector2(left+30.0+k*60.0,0),1.0,Color(1,1,1,fade))

func _draw_rank(before: bool,fraction: float) -> void:
	var way: float=signf(motion.x) if motion.x!=0 else 1.0
	if style=="palm":
		# It stands on its wrist, the palm toward the ronin, until it claps.
		BlowArt.rise(self,"palm",int(age*7.0),Vector2.ZERO,dimensions.y*minf(1.0,age*5.0),way)
		return
	if before:
		_mark_at(Vector2.ZERO,dimensions.x,fraction)
		return
	match style:
		"ball": BlowArt.draw(self,"orb",int(age*16.0),Vector2(0,-dimensions.y*.5),way)
		"ribs": BlowArt.rise(self,"ribs",0,Vector2.ZERO,dimensions.y*minf(1.0,(age-warning_seconds)*14.0),way)
		"coil": BlowArt.rise(self,"coil",int(age*14.0),Vector2.ZERO,dimensions.y*minf(1.0,(age-warning_seconds)*12.0),way)
		_:
			# A row of the parade: an umbrella, a lantern and a drum.
			for k in 3: BlowArt.draw(self,["drum","chochin","kasa"][k],int(age*11.0)+k,Vector2((k-1)*dimensions.x*.38*way,0),way)
			for k in 4: draw_rect(Rect2(-way*(dimensions.x*.5+k*13),-8-k*4,10,3),Color(colour(),.6-.12*k))
