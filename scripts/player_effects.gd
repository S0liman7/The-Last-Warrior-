extends Node2D
## World-fixed combat effects for the Old Ronin: afterimages on fast moves (the dash and the Iaido
## Strike), the white crescent of each cut and the mark it leaves (shapes in BladeArt), hit sparks,
## the Iaido charge and cut line, the glint of the blade leaving its scabbard, and a perfect parry's
## sparks with falling cherry petals.
## Colours come from his look (CharacterIdentity, see use_identity()). This script never changes
## player velocity. Afterimages draw behind the ronin; everything else on a front layer above him.
@export var tuning: DashPose=preload("res://animations/dash_pose.tres")
## Cherry petals shaken loose by a perfect parry, and how long they drift.
@export var petal_count: int=16
@export var petal_life: float=1.7
@export_group("Slash")
## The crescent is whole for as long as the blade can cut, then burns out in this time (seconds).
@export var slash_fade: float=0.11
@export_range(0.0,1.0) var slash_alpha: float=0.95
## Width of its coloured edge (px).
@export var slash_edge: float=3.0
@export_group("Slash mark")
## How long the mark of a cut stays on what it struck, and how thick it is (px).
@export var mark_life: float=0.26
@export var mark_width: float=9.0
@export_group("Hit sparks")
## How many sparks fly from a blow that lands (more from a long cut), how fast the fastest start (px/s), how hard
## the air holds them back (1/s), and how long they glow (s). They go on the way the blade went: up with the
## launcher, down with the slam.
@export var hit_sparks: int=12
@export var spark_speed: float=860.0
@export var spark_drag: float=10.0
@export var spark_life: float=.3
@export_group("Whirlwind")
## The ribbons that go round him: the height of each over the middle of the hitbox and its radius (shares of
## the box), its thickness (px), how far it reaches back and how far it follows behind the blade (turns).
## The first one is the blade itself, the others are the wind it makes.
@export var ribbons: Array[PackedFloat32Array]=[PackedFloat32Array([0.0,1.0,13.0,.62,0.0]),PackedFloat32Array([-.25,.72,6.0,.5,.16]),PackedFloat32Array([.25,.68,6.0,.5,.34])]
## How flat the ring lies (share of its breadth).
@export_range(0.05,0.5) var ring_tilt: float=0.17
@export_group("Wound")
## The strokes of ink that burst out of him when he is struck: the longest one (px) and how long
## they last after the freeze (seconds).
@export var wound_length: float=190.0
@export var wound_life: float=0.32
const BLADE:=Color("fff6e4")
const GOLD:=Color("ffe1a1")
const SPIRIT:=Color("9fe8ff")
const JADE:=Color("a8f0c0")
const LANTERN:=Color("ffcf6b")
const INK:=Color("16121d")
## The edge of his blade while the Last Ember burns.
const EMBER:=Color("ff8a2c")
## The look's colours; the Old Ronin's crimson until use_identity() is called.
var slash_colour:=Color("e0313f")
var spark_colour:=Color("ff7d8a")
var afterimage_colour:=Color("ff8f9b")
var petal_colour:=Color("ffc4d6")
var afterimages: Array[Dictionary]=[]
var particles: Array[Dictionary]=[]
var flashes: Array[Dictionary]=[]
var slashes: Array[Dictionary]=[]
var marks: Array[Dictionary]=[]
var sparks: Array[Dictionary]=[]
var cut_lines: Array[Dictionary]=[]
var petals: Array[Dictionary]=[]
var glints: Array[Dictionary]=[]
## Small lights that drift: the Healing Breath, and the frost of a Frozen Cut.
var motes: Array[Dictionary]=[]
var dashing: bool=false
## True during a fast move other than the dash (the Iaido Strike's release): it leaves afterimages.
var ghosting: bool=false
var dash_age: float=0
var recovery_left: float=0
var accumulated_distance: float=0
var serial: int=0
## Iaido charge progress 0..1, or -1 when not charging.
var charge_ratio: float=-1.0
## The ring of a Whirlwind: the way the blade has come since it began (in turns), the side it went to first, its
## hitbox, and the seconds it still shows.
var whirl_turn: float=0.0
var whirl_way: int=1
var whirl_box:=Rect2()
var whirl_left: float=0.0
## Healing Breath progress 0..1, or -1 when he is not breathing.
var breath_ratio: float=-1.0
## The lantern under the open umbrella is lit.
var lantern_lit: bool=false
var time: float=0.0
var breath_clock: float=0.0
var front: Node2D
## Between him and everybody else: the ink of a wound.
var back: Node2D
## Draws the afterimages as solid shapes in his colour (art/silhouette.gdshader).
var trail: Node2D
var _shown_last: bool=true

func _ready() -> void:
	top_level=true
	global_position=Vector2.ZERO
	z_index=-1
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	trail=Node2D.new()
	trail.name="Trail"
	trail.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var solid:=ShaderMaterial.new()
	solid.shader=preload("res://art/silhouette.gdshader")
	trail.material=solid
	add_child(trail)
	trail.draw.connect(_draw_trail)
	back=Node2D.new()
	back.name="Back"
	back.z_as_relative=false
	back.z_index=2
	add_child(back)
	back.draw.connect(_draw_back)
	front=Node2D.new()
	front.name="Front"
	front.z_as_relative=false
	front.z_index=6
	front.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(front)
	front.draw.connect(_draw_front)
	var visual=get_parent().get_node_or_null("Visual")
	if visual!=null and visual.get("identity")!=null: use_identity(visual.identity)

## Takes the colours of a look: slash arcs, sparks, afterimages and petals.
func use_identity(look: CharacterIdentity) -> void:
	if look==null: return
	slash_colour=look.slash
	spark_colour=look.spark
	afterimage_colour=look.afterimage
	petal_colour=look.vfx

func begin_dash() -> void:
	dashing=true
	dash_age=0
	recovery_left=0
	accumulated_distance=0

func end_dash() -> void:
	if dashing: recovery_left=tuning.recovery
	dashing=false

func clear_effects() -> void:
	dashing=false
	ghosting=false
	dash_age=0
	recovery_left=0
	accumulated_distance=0
	charge_ratio=-1.0
	breath_ratio=-1.0
	whirl_left=0.0
	lantern_lit=false
	for list in [afterimages,particles,flashes,slashes,marks,sparks,cut_lines,petals,glints,motes]: list.clear()
	queue_redraw()
	if is_instance_valid(trail): trail.queue_redraw()
	if is_instance_valid(back): back.queue_redraw()
	if is_instance_valid(front): front.queue_redraw()

func dash_weight() -> float:
	if dashing: return smoothstep(0,tuning.preparation,dash_age)
	return smoothstep(0,tuning.recovery,recovery_left)

func stage() -> String:
	if dashing: return "preparation" if dash_age<tuning.preparation else "burst"
	return "recovery" if recovery_left>0 else "none"

func record_motion(from: Vector2, to: Vector2) -> void:
	if not dashing and not ghosting: return
	var segment:=from.distance_to(to)
	if segment<.01: return
	var needed:=tuning.afterimage_spacing-accumulated_distance
	while needed<=segment:
		var at:=from.lerp(to,needed/segment)
		# A world-fixed copy of the sprite frame that was showing at this point of the move.
		var visual=get_parent().visual
		var pose: Dictionary=visual.capture_pose()
		pose.ghost=true
		afterimages.append({"at":at,"pose":pose,"texture":visual.frame_texture(),"flip":visual.flip_h,"life":tuning.afterimage_lifetime})
		while afterimages.size()>tuning.afterimage_count: afterimages.pop_front()
		for index in range(2):
			serial+=1
			var face: int=get_parent().facing
			particles.append({"at":at+Vector2(-face*18,-24+index*9),"velocity":Vector2(-face*(45+serial%35),-20+serial%31),"life":.20,"max":.20,"color":afterimage_colour.lightened(.45)})
		needed+=tuning.afterimage_spacing
	accumulated_distance=fmod(accumulated_distance+segment,tuning.afterimage_spacing)

## The crescent of one of his cuts. The cut that draws the blade from its scabbard goes the other
## way: upward.
func swing(facing: int,cut: KatanaCut) -> void:
	var visual=get_parent().get_node_or_null("Visual")
	var drawn: bool=visual!=null and String(visual.animation).begins_with("draw_cut")
	slash(facing,cut.arc_to if drawn else cut.arc_from,cut.arc_from if drawn else cut.arc_to,cut.arc_body)

## A white crescent over the katana's hitbox. It goes with the blade while that can cut, and is
## exactly as big; then it stays where it was and burns out.
func slash(facing: int,from: float,to: float,body: float,cold: bool=false) -> void:
	var blade: Hitbox=get_parent().katana
	var edge: Color=SPIRIT if cold else EMBER if get_parent().burning() else slash_colour
	slashes.append({"box":blade.box(),"hit":blade.hit,"live":true,"facing":facing,"from":from,"to":to,"body":body,"life":slash_fade,"max":slash_fade,"color":edge})

func _follow(item: Dictionary,delta: float) -> void:
	var blade: Hitbox=get_parent().katana
	item.live=item.live and blade.active and blade.hit==item.hit
	if item.live: item.box=blade.box()
	else: item.life-=delta

## Where a blow lands: the mark of the blade over a stroke of ink, and sparks in the look's colour.
## `slant` is the way the blade went (degrees, facing right).
func impact(at: Vector2,direction: int,slant: float=0.0,length: float=70.0) -> void:
	var way: Vector2=Vector2.from_angle(deg_to_rad(slant))*Vector2(direction,1)
	marks.append({"at":at,"angle":way.angle(),"length":length,"life":mark_life,"max":mark_life})
	var count: int=roundi(hit_sparks*length/70.0)
	for index in count:
		# (The further one turns aside, the slower it is.)
		var aside: float=(index+.5)/count*2.0-1.0
		var speed: float=spark_speed*(1.0-absf(aside)*.55)*(1.0-index*3%4*.15)
		particles.append({"at":at,"velocity":way.rotated(aside*1.2)*speed,"life":spark_life,"max":spark_life,"color":[Color.WHITE,GOLD,spark_colour][index%3],"edge":slash_colour,"drag":spark_drag})
	while particles.size()>64: particles.pop_front()

## He is struck: ink bursts out of him in long strokes, away from the blow.
func wound(at: Vector2,side: float) -> void:
	for stroke in [[-.22,1.0],[.5,.7],[-1.15,.55]]:
		var way: Vector2=Vector2.from_angle(stroke[0])*Vector2(side,1)
		var length: float=wound_length*stroke[1]
		marks.append({"at":at+way*length*.16,"angle":way.angle(),"length":length,"life":wound_life,"max":wound_life,"wound":true})

## Two blades met: a great star, and sparks to both sides.
func clash(at: Vector2) -> void:
	sparks.append({"at":at,"life":.24,"max":.24,"star":1.9})
	for index in 16:
		var angle: float=(index%8-3.5)*.26+(PI if index>=8 else 0.0)
		particles.append({"at":at,"velocity":Vector2.from_angle(angle)*(190+index%4*75),"life":.34,"max":.34,"color":[Color.WHITE,GOLD,spark_colour][index%3]})
	while particles.size()>64: particles.pop_front()

## The blade rang on a guard or a wall: a hard white star, and long sparks that fly back at him.
func clang(at: Vector2,facing: int) -> void:
	sparks.append({"at":at,"life":.16,"max":.16,"star":1.0})
	for index in 9:
		var angle: float=(PI if facing>0 else 0.0)-1.1+index*.275
		particles.append({"at":at,"velocity":Vector2.from_angle(angle)*(150+index%3*70),"life":.28,"max":.28,"color":GOLD if index%3 else Color.WHITE})
	while particles.size()>64: particles.pop_front()

## The blade leaving its scabbard: a short four-point glint.
func glint(at: Vector2) -> void:
	glints.append({"at":at,"life":.22,"max":.22})

## Iaido charge glow: ratio 0..1 while charging, -1 to hide.
func charge(ratio: float) -> void:
	charge_ratio=ratio

## The drawing cut: a long line along the path and a delayed flash. A cold one (Frozen Cut) leaves
## frost hanging along it.
func iaido(at: Vector2,facing: int,cold: bool=false) -> void:
	cut_lines.append({"from":at+Vector2(-facing*10,-30),"to":at+Vector2(facing*150,-30),"life":.32,"max":.32,"color":SPIRIT if cold else slash_colour})
	if cold:
		for index in 18: _mote(at+Vector2(facing*(index*9.0-6.0),-30+_scatter()*16.0),Vector2(facing*24.0*_chance(),-16.0-26.0*_chance()),.5+.4*_chance(),SPIRIT if index%3 else Color.WHITE)

## The Shadow Step's cut: one thin line from where the dash began to where it ended.
func shadow_line(from: Vector2,to: Vector2) -> void:
	cut_lines.append({"from":from+Vector2(0,-28),"to":to+Vector2(0,-28),"life":.22,"max":.22,"color":slash_colour})

## The Dash Slash opens: one cut from end to end of its hitbox, on everybody he has passed.
func line_cut(box: Rect2) -> void:
	var middle: Vector2=box.get_center()
	var half:=Vector2(box.size.x*.5,0)
	cut_lines.append({"from":middle-half,"to":middle+half,"life":.3,"max":.3,"color":EMBER if get_parent().burning() else slash_colour})
	marks.append({"at":middle,"angle":0.0 if get_parent().facing>0 else PI,"length":box.size.x,"life":mark_life,"max":mark_life})

## The Whirlwind: the blade has come `turned` times round him since it set off behind his back. Called in
## every frame of it; when it ends, the ring burns out where it is.
func whirl(turned: float,facing: int,box: Rect2) -> void:
	whirl_turn=turned
	whirl_way=facing
	whirl_box=box
	whirl_left=slash_fade*1.3

## A Falling Cut that struck something: sparks fly down from the point as he springs up.
func spring(at: Vector2) -> void:
	flashes.append({"at":at,"life":.11})
	for index in 8:
		var angle: float=.2+index*(PI-.4)/7.0
		particles.append({"at":at,"velocity":Vector2.from_angle(angle)*(110+index%3*35),"life":.24,"max":.24,"color":spark_colour if index%2 else Color.WHITE})
	while particles.size()>64: particles.pop_front()

## The Healing Breath: light gathers around him as the ratio goes from 0 to 1; -1 ends it.
func breathe(ratio: float) -> void:
	breath_ratio=ratio

## A health seal has returned.
func restored(at: Vector2) -> void:
	sparks.append({"at":at+Vector2(0,-28),"life":.34,"max":.34})
	for index in 16: _mote(at+Vector2(_scatter()*20.0,-6.0-40.0*_chance()),Vector2(_scatter()*26.0,-46.0-50.0*_chance()),.7+.5*_chance(),JADE if index%4 else Color.WHITE)
	shed_petals(at+Vector2(0,-40))

## The warm light of the lantern on the bride's umbrella.
func lantern(lit: bool) -> void:
	lantern_lit=lit

func _mote(at: Vector2,velocity: Vector2,seconds: float,colour: Color) -> void:
	motes.append({"at":at,"velocity":velocity,"life":seconds,"max":seconds,"color":colour})
	while motes.size()>72: motes.pop_front()

## Repeatable scatter, 0..1 and -1..1.
func _chance() -> float:
	serial+=1
	return fposmod(sin(serial*12.9898)*43758.5453,1.0)

func _scatter() -> float: return _chance()*2.0-1.0

## A perfect parry: a white ring, sparks, and cherry petals shaken loose to drift down.
func parry_spark(at: Vector2) -> void:
	sparks.append({"at":at,"life":.28,"max":.28})
	for index in range(12):
		var angle: float=index*TAU/12.0+.13
		particles.append({"at":at,"velocity":Vector2.from_angle(angle)*(140+index%4*40),"life":.3,"max":.3,"color":Color("fff3c4")})
	shed_petals(at)

## Cherry petals around a point, drifting down and sideways.
func shed_petals(at: Vector2) -> void:
	for index in petal_count:
		serial+=1
		var a: float=fposmod(sin(serial*12.9898)*43758.5453,1.0)
		var b: float=fposmod(sin(serial*78.233)*43758.5453,1.0)
		var tone: Color=[petal_colour,petal_colour.lightened(.3),petal_colour.darkened(.12)][index%3]
		petals.append({"at":at+Vector2((a-.5)*80,(b-.6)*44),"velocity":Vector2((b-.5)*110,-15-a*45),"life":petal_life*(.75+a*.25),"max":petal_life,"spin":a*TAU,"seed":float(index),"color":tone})
	while petals.size()>64: petals.pop_front()

func _physics_process(delta: float) -> void:
	if get_parent().health.dead:
		if not afterimages.is_empty() or not slashes.is_empty() or charge_ratio>=0 or breath_ratio>=0 or not petals.is_empty() or not motes.is_empty(): clear_effects()
		return
	time+=delta
	if dashing: dash_age+=delta
	else: recovery_left=maxf(0,recovery_left-delta)
	if breath_ratio>=0:
		# Light is drawn in from around him, thicker toward the end of the breath.
		breath_clock+=delta
		while breath_clock>.05:
			breath_clock-=lerpf(.05,.025,breath_ratio)
			var from: Vector2=Vector2.from_angle(_chance()*TAU)*Vector2(44,34)
			_mote(get_parent().global_position+Vector2(4,-26)+from,-from*1.7,.5,JADE if serial%3 else Color.WHITE)
	# Nothing to show and nothing shown last frame: no redraw at all (most of the time).
	var showing: bool=dashing or recovery_left>0 or charge_ratio>=0 or breath_ratio>=0 or whirl_left>0 or lantern_lit or not (motes.is_empty() and afterimages.is_empty() and particles.is_empty() and flashes.is_empty() and slashes.is_empty() and marks.is_empty() and sparks.is_empty() and cut_lines.is_empty() and petals.is_empty() and glints.is_empty())
	if not showing and not _shown_last:
		return
	_shown_last=showing
	# While a hit holds him still, the crescent and the marks of the blade stay whole; only the sparks fly.
	var still: float=0.0 if HitFreeze.stops(get_parent()) else delta
	whirl_left=maxf(0.0,whirl_left-still)
	for list in [afterimages,marks,cut_lines]:
		for item in list: item.life-=still
	for list in [particles,flashes,sparks,petals,glints,motes]:
		for item in list: item.life-=delta
	for item in slashes: _follow(item,still)
	for particle in particles:
		particle.at+=particle.velocity*delta
		if particle.has("drag"): particle.velocity*=exp(-particle.drag*delta)
	for mote in motes: mote.at+=mote.velocity*delta
	for petal in petals:
		# Light, swaying fall: a little gravity, air drag, and a sideways flutter.
		petal.velocity.y=minf(52.0,petal.velocity.y+120.0*delta)
		petal.velocity.x*=1.0-minf(1.0,1.4*delta)
		petal.at+=petal.velocity*delta+Vector2(sin(time*4.0+petal.seed)*14.0*delta,0)
		petal.spin+=delta*6.0
	afterimages=afterimages.filter(func(i: Dictionary) -> bool: return i.life>0)
	particles=particles.filter(func(p: Dictionary) -> bool: return p.life>0)
	flashes=flashes.filter(func(f: Dictionary) -> bool: return f.life>0)
	slashes=slashes.filter(func(s: Dictionary) -> bool: return s.life>0)
	marks=marks.filter(func(m: Dictionary) -> bool: return m.life>0)
	sparks=sparks.filter(func(s: Dictionary) -> bool: return s.life>0)
	cut_lines=cut_lines.filter(func(c: Dictionary) -> bool: return c.life>0)
	petals=petals.filter(func(p: Dictionary) -> bool: return p.life>0)
	glints=glints.filter(func(g: Dictionary) -> bool: return g.life>0)
	motes=motes.filter(func(m: Dictionary) -> bool: return m.life>0)
	queue_redraw()
	trail.queue_redraw()
	back.queue_redraw()
	front.queue_redraw()

## The afterimages: where he was a moment ago, in his colour, fading from the oldest.
func _draw_trail() -> void:
	for image in afterimages:
		var texture: Texture2D=image.texture
		if texture==null: continue
		var alpha: float=tuning.afterimage_opacity*pow(image.life/tuning.afterimage_lifetime,1.4)
		trail.draw_set_transform_matrix(Transform2D(0.0,image.at)*image.pose.xf*Transform2D(0.0,Vector2(-1 if image.flip else 1,1),0.0,Vector2.ZERO))
		trail.draw_texture(texture,Vector2(0,-43)-texture.get_size()/2,Color(afterimage_colour,alpha))
	trail.draw_set_transform_matrix(Transform2D.IDENTITY)

## One half of the ring that a Whirlwind draws round him: what passes before him, or what is behind him.
func _draw_ring(canvas: Node2D,before: bool) -> void:
	if whirl_left<=0.0: return
	var left: float=minf(1.0,whirl_left/slash_fade)
	for index in ribbons.size():
		var ribbon: PackedFloat32Array=ribbons[index]
		var middle: Vector2=whirl_box.get_center()+Vector2(0,whirl_box.size.y*ribbon[0])
		var radius:=Vector2(whirl_box.size.x*.5*ribbon[1]*whirl_way,whirl_box.size.x*ring_tilt*ribbon[1])
		# (It sets off behind him, comes round to where he looks, and passes before him.)
		var tip: float=((whirl_turn-ribbon[4])*TAU-PI*.5)*whirl_way+(PI if whirl_way<0 else 0.0)
		# (In the first turn there is only as much of it as the blade has come.)
		var length: float=minf(ribbon[3],maxf(0.0,whirl_turn-ribbon[4]))*TAU
		if length<=0.0: continue
		var edges:=BladeArt.ring(middle,radius,tip,length,ribbon[2]*left)
		if index>0:
			BladeArt.paint_half(canvas,edges,Color(1,1,1,.45*left),middle.y,before)
			continue
		BladeArt.paint_half(canvas,edges,Color(EMBER if get_parent().burning() else slash_colour,slash_alpha),middle.y,before)
		BladeArt.paint_half(canvas,BladeArt.within(edges,slash_edge),Color(1,1,1,slash_alpha),middle.y,before)

## The strokes of a wound: thick ink with a white heart. He stands out white before them.
func _draw_back() -> void:
	_draw_ring(back,false)
	for item in marks:
		if not item.has("wound"): continue
		var age: float=1.0-item.life/item.max
		BladeArt.paint(back,BladeArt.leaf(item.at,item.angle,item.length*(1.0+age*.25),mark_width*2.8*(1.0-age*.7),3.0),Color(INK,1.0-age*age))
		BladeArt.paint(back,BladeArt.leaf(item.at,item.angle,item.length*.8,mark_width*.7*maxf(0.0,1.0-age*2.0)),Color.WHITE)

func _draw() -> void:
	if dashing or recovery_left>0:
		var p=get_parent()
		var origin: Vector2=p.global_position+Vector2(-p.facing*12,-25)
		var fade:=1.0 if dashing else recovery_left/tuning.recovery
		var ribbon: Color=afterimage_colour.lightened(.5)
		draw_polyline(PackedVector2Array([origin+Vector2(-p.facing*tuning.ribbon_length,5),origin+Vector2(-p.facing*31,-1),origin]),Color(ribbon.r,ribbon.g,ribbon.b,.38*fade),2,true)
	if charge_ratio>=0:
		var p=get_parent()
		var centre: Vector2=p.global_position+Vector2(0,-28)
		var ready: bool=charge_ratio>=1.0
		var colour:=GOLD if ready else Color(1,.9,.75)
		var radius: float=lerpf(46,20,charge_ratio)
		draw_arc(centre,radius,0,TAU,28,Color(colour,.25+.45*charge_ratio),2.0)
		for index in 6:
			var angle: float=time*3.0+index*TAU/6.0
			draw_rect(Rect2(centre+Vector2.from_angle(angle)*radius-Vector2(1.5,1.5),Vector2(3,3)),Color(colour,.8))
		if ready: draw_circle(centre,4+sin(time*28)*1.5,Color(GOLD,.6))
	if breath_ratio>=0:
		# A light grows behind him, and the circle on the ground closes as the breath fills.
		var at: Vector2=get_parent().global_position+Vector2(2,-1)
		for k in 3: draw_circle(at+Vector2(0,-26),(20+k*13)*(.7+.3*breath_ratio),Color(JADE,(.05+.09*breath_ratio)*(1.0-k*.2)))
		draw_set_transform(at,0.0,Vector2(1.0,.28))
		draw_circle(Vector2.ZERO,40,Color(JADE,.1+.12*breath_ratio))
		draw_arc(Vector2.ZERO,40,-PI*.5,-PI*.5+TAU*breath_ratio,32,Color(JADE,.9),3.0)
		draw_set_transform(Vector2.ZERO)
	if lantern_lit:
		var glow: Vector2=get_parent().global_position+Vector2(get_parent().facing*28,-62)
		var beat: float=1.0+.06*sin(time*7.0)
		draw_circle(glow,26*beat,Color(LANTERN,.10))
		draw_circle(glow,15*beat,Color(LANTERN,.16))

func _draw_front() -> void:
	for cut in cut_lines:
		var weight: float=cut.life/cut.max
		front.draw_line(cut.from,cut.to,Color(BLADE,weight),3.0*weight+1.0)
		front.draw_line(cut.from+Vector2(0,2),cut.to+Vector2(0,2),Color(cut.color,weight*.8),1.0)
	_draw_ring(front,true)
	for item in slashes: _draw_crescent(item)
	for item in marks: _draw_mark(item)
	for spark in sparks:
		var weight: float=spark.life/spark.max
		if spark.has("star"):
			# Steel on steel: one hard flash, long and thin, gone in a moment.
			for index in 4:
				var ray: Vector2=Vector2.from_angle(index*PI/2+.35)*(26.0 if index%2==0 else 13.0)*(.5+.5*weight)*spark.star
				front.draw_line(spark.at,spark.at+ray,Color(1,1,.92,weight),3.0*weight*spark.star+1.0)
			front.draw_circle(spark.at,6*weight*spark.star+1,Color(1,1,1,weight))
			continue
		var radius: float=(1.0-weight)*34+6
		front.draw_arc(spark.at,radius,0,TAU,20,Color(1,.95,.7,weight),2.5)
		for index in 4:
			var direction:=Vector2.from_angle(index*PI/2+PI/4)
			front.draw_line(spark.at+direction*4,spark.at+direction*(10+22*(1-weight)),Color(1,1,.9,weight),2)
		front.draw_circle(spark.at,5*weight+2,Color(1,1,1,weight))
	for particle in particles:
		var colour: Color=particle.color
		var weight: float=particle.life/particle.max
		if not particle.has("edge"):
			front.draw_line(particle.at,particle.at-particle.velocity.normalized()*4,Color(colour,weight*.8),1.8)
			continue
		# A hit spark: a bright streak with a crimson edge, to be seen before a pale wall and a dark one.
		var tail: Vector2=particle.at-particle.velocity*.035-particle.velocity.normalized()*3.0
		front.draw_line(particle.at+particle.velocity.normalized(),tail,Color(particle.edge,minf(1.0,weight*2.0)),1.5+2.5*weight)
		front.draw_line(particle.at,tail,Color(colour,minf(1.0,weight*2.0)),.8+1.2*weight)
	for flash in flashes:
		var weight: float=flash.life/.11
		front.draw_circle(flash.at,4*weight,Color(1,.95,.9,weight))
		front.draw_arc(flash.at,(1-weight)*14+3,0,TAU,16,Color(slash_colour,weight),2)
	for glint in glints:
		var weight: float=glint.life/glint.max
		var reach: float=2.0+sin((1.0-weight)*PI)*7.0
		front.draw_line(glint.at-Vector2(reach,0),glint.at+Vector2(reach,0),Color(1,1,1,weight),1.0)
		front.draw_line(glint.at-Vector2(0,reach),glint.at+Vector2(0,reach),Color(1,1,1,weight),1.0)
		front.draw_rect(Rect2(glint.at-Vector2(1,1),Vector2(2,2)),Color(slash_colour.lightened(.4),weight))
	for mote in motes:
		var weight: float=mote.life/mote.max
		var side: float=3.0 if mote.max>.6 or mote.color!=Color.WHITE else 2.0
		front.draw_rect(Rect2(mote.at.floor(),Vector2(side,side)),Color(mote.color,minf(1.0,weight*2.0)))
	for petal in petals:
		var alpha: float=clampf(petal.life/(petal.max*.35),0.0,1.0)
		var colour: Color=petal.color
		# Pixel petals: a 3x2 flake that turns 2x3 as it tumbles, with a pale tip.
		var wide: bool=fmod(petal.spin,PI)<PI*.5
		var at: Vector2=petal.at.floor()
		front.draw_rect(Rect2(at,Vector2(3,2) if wide else Vector2(2,3)),Color(colour,alpha))
		front.draw_rect(Rect2(at,Vector2(1,1)),Color(1,1,1,alpha*.7))

## The edges of a crescent as it is now: whole while the blade can cut, then burnt from its tail on.
func crescent_of(item: Dictionary) -> Array[PackedVector2Array]:
	var edges:=BladeArt.crescent(item.from,item.to,item.box,item.facing,item.body)
	if item.live: return edges
	var age: float=1.0-item.life/item.max
	return BladeArt.burnt(edges,age*.8,1.0-age)

func _draw_crescent(item: Dictionary) -> void:
	var edges:=crescent_of(item)
	BladeArt.paint(front,edges,Color(item.color,slash_alpha))
	BladeArt.paint(front,BladeArt.within(edges,slash_edge),Color(1,1,1,slash_alpha))

## A stroke of ink that dries slowly, and over it the cut itself, white and gone at once.
func _draw_mark(item: Dictionary) -> void:
	if item.has("wound"): return
	var age: float=1.0-item.life/item.max
	BladeArt.paint(front,BladeArt.leaf(item.at,item.angle,item.length*1.1,mark_width*1.9*(1.0-age*.5),2.0),Color(INK,1.0-age*age))
	var open: float=1.0-age*1.6
	if open<=0.0: return
	BladeArt.paint(front,BladeArt.leaf(item.at,item.angle,item.length*(.7+.3*open),mark_width*open),slash_colour)
	BladeArt.paint(front,BladeArt.leaf(item.at,item.angle,item.length*(.7+.3*open)*.94,mark_width*.62*open),Color.WHITE)
