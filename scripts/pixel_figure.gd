class_name PixelFigure
extends Node2D
## Base for pixel-style figures (enemies and guardians) drawn from flat shapes. Parts are
## collected, then drawn as a one-pixel dark outline pass and a fill pass, so the figures sit
## beside the Old Ronin's sprite. Details (eyes, glints) are drawn last without an outline.
##
## The shared look every figure gets from here (see CharacterIdentity):
##  - light from the top-left of the screen: each part shows a lighter band along its upper-left
##    edge, whichever way the figure faces (figure scripts call xform() for that reason);
##  - the white damage flash and the death dissolve, drawn by art/character.gdshader;
##  - afterimages in the character's colour while it moves fast;
##  - its identity's palette, outline and colours, taken by name (use_identity()).
const OUTLINE:=Color("0d0b10")
const CHARACTER_SHADER:=preload("res://art/character.gdshader")
const LIGHT:=Color(1.0,.97,.9)
const GHOST_LIFE: float=.2
const GHOST_SPACING: float=15.0
const GHOST_COUNT: int=5
## Microseconds spent drawing figures, and flushes made, since the counters were last reset
## (read by tests/perf_benchmark.gd).
static var flush_usec: int=0
static var flush_count: int=0
## Benchmark switch: draw the way 2.2 did before the speed-up (every part drawn separately, eight
## times, and no off-screen skipping), so tests/perf_benchmark.gd can compare both in one run.
static var legacy_draw: bool=false
var parts: Array=[]
var details: Array=[]
## 0..1: the white damage flash.
var flash: float=0.0
## Optional tint mixed into every fill (an enraged glow, a frozen look).
var tint:=Color(1,1,1,0)
## 0..1: how much of the figure has dissolved. Follows the owner's death unless auto_dissolve is off.
var dissolve: float=0.0
var auto_dissolve: bool=true
## The character's look (null for plain enemies).
var identity: CharacterIdentity
var outline_colour: Color=OUTLINE
## Light from the top-left: how far each part's upper-left edge is pushed toward white.
var light_amount: float=.2
## The owner's speed (px/s) above which it leaves afterimages.
var ghost_speed: float=470.0
## Set by a figure script to force afterimages (a spin, a lunge) whatever the speed.
var ghosting: bool=false
## Past poses still fading: {groups, at (global position), life}.
var ghosts: Array=[]
## What the figure shows this frame: "intro", "taunt" or "" (read by the tests and the gallery).
var pose: String=""
var _frame_parts: Array=[]
var _frame_at:=Vector2.ZERO
var _frame: int=-1
var _last_ghost_at:=Vector2(INF,INF)
var _xf:=Transform2D.IDENTITY
var _mirror: float=1.0
## Screen offset (1, 1) expressed in the current local space.
var _shift:=Vector2.ONE
var _record_ghosts: bool=false
var _sent_flash: float=-1.0
var _sent_dissolve: float=-1.0

# --- Feel: a springy scale around the feet ------------------------------------------------------
## The figure squashes when it is hit or lands, crouches before an attack and stretches into it,
## pinches when it turns, and breathes while at rest. A damped spring brings it back to normal.
var feel_scale:=Vector2.ONE
var feel_enabled: bool=true
var _feel_velocity:=Vector2.ZERO
var _feel_facing: int=0
var _feel_state: String=""
var _feel_immune: float=0.0
var _feel_airborne: bool=false
var _feel_fall: float=0.0
const FEEL_STIFFNESS: float=380.0
const FEEL_DAMPING: float=21.0
## States in which a figure breathes.
const RESTING: Array[String]=["idle","rest","recover","approach","dormant"]

## A kick to the spring: positive x widens, positive y stretches up.
func feel_kick(amount: Vector2) -> void:
	feel_scale+=amount

func _update_feel(owner_node,delta: float) -> void:
	if not feel_enabled or owner_node==null or delta<=0: return
	var state: String=str(owner_node.get("state")) if owner_node.get("state")!=null else ""
	var dead: bool=owner_node.get("health")!=null and owner_node.health.dead
	if not dead:
		# A new hit: the figure squashes under the blow.
		var immune: float=float(owner_node.health.immune_left) if owner_node.get("health")!=null else 0.0
		if immune>_feel_immune+.05: feel_scale=Vector2(1.1,.9)
		_feel_immune=immune
		# A turn: a quick pinch, as if it spun on the spot.
		var facing: int=int(owner_node.get("facing")) if owner_node.get("facing")!=null else 0
		if _feel_facing!=0 and facing!=_feel_facing: _feel_velocity.x-=7.0
		_feel_facing=facing
		# Warning and attack: crouch into the wind-up, stretch into the blow.
		if state!=_feel_state:
			if state in ["telegraph","windup","thrust_windup","slam_windup"]: feel_scale=Vector2(1.06,.94)
			elif state in ["attack","thrust","slam","drop"]: feel_scale=Vector2(.9,1.1) if owner_node.get("velocity")!=null and absf(owner_node.velocity.y)>200 else Vector2(1.12,.92)
			elif state=="staggered": feel_scale=Vector2(1.14,.86)
		# A landing: the harder the fall, the deeper the squash.
		if owner_node is CharacterBody2D:
			var on_floor: bool=owner_node.is_on_floor()
			if not on_floor: _feel_fall=maxf(_feel_fall,owner_node.velocity.y)
			elif _feel_airborne and _feel_fall>180.0:
				var depth: float=clampf(_feel_fall/2400.0,.05,.18)
				feel_scale=Vector2(1.0+depth,1.0-depth)
			if on_floor: _feel_fall=0.0
			_feel_airborne=not on_floor
	_feel_state=state
	var target:=Vector2.ONE
	if state in RESTING and not dead:
		target.y+=.012*sin(float(owner_node.get("age") if owner_node.get("age")!=null else 0.0)*2.6)
	_feel_velocity+=(target-feel_scale)*FEEL_STIFFNESS*delta-_feel_velocity*FEEL_DAMPING*delta
	feel_scale+=_feel_velocity*delta
	feel_scale=feel_scale.clamp(Vector2(.7,.7),Vector2(1.3,1.3))

# --- In-betweens: poses flow into each other, and feet follow the ground ---------------------------
## Pose values on their way to where the state wants them, by name.
var _flowing: Dictionary={}
## Where it is in its stride (radians), how long the stride is (px), and how much it is walking 0..1.
var gait: float=0.0
var stride_reach: float=6.0
var walking: float=0.0
## How fast a pose settles in each kind of moment (per second): a wind-up is drawn back in plain
## sight, a blow snaps out within a frame or two, and a recovery sinks back slowly.
const PACE_STRIKE: float=42.0
const PACE_WINDUP: float=17.0
const PACE_REST: float=12.0

## A pose value (a number or a point) on its way to `target`. Only the drawing flows: warnings,
## hitboxes and timing stay exactly where the state machine puts them.
func flow(part: StringName,target,pace: float=0.0):
	var now=_flowing.get(part)
	if now==null or not feel_enabled:
		_flowing[part]=target
		return target
	if pace<=0:
		if _feel_state in ["attack","thrust","slam","drop"]: pace=PACE_STRIKE
		elif _feel_state in ["telegraph","windup","thrust_windup","slam_windup","staggered","stunned","hurt"]: pace=PACE_WINDUP
		else: pace=PACE_REST
	now+=(target-now)*(1.0-exp(-pace*get_process_delta_time()))
	_flowing[part]=now
	return now

## Advances the stride by the ground covered (backwards when it backs away).
func _update_gait(owner_node,delta: float) -> void:
	if owner_node==null or not owner_node is CharacterBody2D: return
	var facing: float=float(owner_node.get("facing")) if owner_node.get("facing")!=null else 1.0
	var speed: float=owner_node.velocity.x*facing
	var moving: bool=absf(speed)>12.0 and owner_node.is_on_floor()
	walking=move_toward(walking,1.0 if moving else 0.0,delta*9.0)
	stride_reach=lerpf(stride_reach,clampf(4.5+absf(speed)*.045,4.5,13.0),1.0-exp(-10.0*delta))
	if moving: gait=fposmod(gait+speed*delta*PI/(2.0*stride_reach),TAU)

## Where a foot is in the stride, from where it stands: planted it goes back with the ground, then
## it lifts and swings forward. The other foot uses `offset` PI.
func foot_step(offset: float,lift: float=5.0,size: float=1.0) -> Vector2:
	return Vector2(-cos(gait+offset)*stride_reach,-maxf(0.0,sin(gait+offset))*lift)*walking*size

## A foot of a leaning figure, put back on level ground (the whole figure turns around its origin).
func level(foot: Vector2,lean: float) -> Vector2:
	return foot.rotated(-lean)

## The rise and fall of the body over a stride (px, down is positive).
func stride_bob(amount: float) -> float:
	return (.5-.5*cos(gait*2.0+.6))*amount*walking

## A leg with a knee that bends as the foot lifts.
func leg(hip: Vector2,foot: Vector2,width: float,c: Color,bend: float=2.0) -> void:
	var knee: Vector2=hip.lerp(foot,.5)+Vector2(bend+maxf(0.0,-foot.y-3.0)*.7,-maxf(0.0,-foot.y-3.0)*.3)
	L(hip,knee,width,c)
	L(knee,foot,width*.92,c)
	# The round of the knee only shows when the leg is bent; eight corners are enough for it.
	if absf((knee-hip).normalized().cross((foot-knee).normalized()))>.12: parts.append({"t":3,"o":knee,"r":width*.48,"c":c,"corners":8})

func P(points: Array,c: Color) -> void: parts.append({"t":0,"p":PackedVector2Array(points),"c":c})
func R(rect: Rect2,c: Color) -> void: parts.append({"t":1,"r":rect,"c":c})
func L(a: Vector2,b: Vector2,w: float,c: Color) -> void: parts.append({"t":2,"a":a,"b":b,"w":w,"c":c})
func C(o: Vector2,r: float,c: Color) -> void: parts.append({"t":3,"o":o,"r":r,"c":c})
func D(o: Vector2,r: float,c: Color) -> void: details.append({"t":3,"o":o,"r":r,"c":c})
func DR(rect: Rect2,c: Color) -> void: details.append({"t":1,"r":rect,"c":c})
func DL(a: Vector2,b: Vector2,w: float,c: Color) -> void: details.append({"t":2,"a":a,"b":b,"w":w,"c":c})
func DP(points: Array,c: Color) -> void: details.append({"t":0,"p":PackedVector2Array(points),"c":c})

## The blur a fast blade leaves between two frames, from the angle it had to the angle it has.
func blur(part: StringName,hand: Vector2,angle: float,length: float,c: Color=Color(1,.98,.92,.34)) -> void:
	var before=_flowing.get(part)
	_flowing[part]=[hand,angle]
	if before==null or absf(angle-before[1])<.22 or absf(angle-before[1])>2.8: return
	# A fan of four slices, thin where the blade was and broad where it is. They are drawn as
	# triangles: with the hand moving too, one big outline could cross itself.
	var tips: Array[Vector2]=[]
	var roots: Array[Vector2]=[]
	for k in 5:
		var at: Vector2=before[0].lerp(hand,k/4.0)
		var along: Vector2=Vector2.from_angle(lerpf(before[1],angle,k/4.0))*length
		tips.append(at+along)
		roots.append(at+along*lerpf(.78,.35,k/4.0))
	for k in 4:
		for corners: Array in [[tips[k],tips[k+1],roots[k]],[tips[k+1],roots[k+1],roots[k]]]:
			if absf((corners[1]-corners[0]).cross(corners[2]-corners[0]))>1.0: DP(corners,c)

## Use instead of draw_set_transform(): it also tells the light and the afterimages which way the
## figure faces, and gives the figure its "feel" (squash, stretch, breathing; see below). A reset
## (xform(Vector2.ZERO)) stays exact, for the effects drawn around the figure.
func xform(origin: Vector2,rotation_value: float=0.0,scale_value: Vector2=Vector2.ONE) -> void:
	if not (origin==Vector2.ZERO and rotation_value==0.0 and scale_value==Vector2.ONE):
		scale_value*=feel_scale
	_xf=Transform2D(rotation_value,scale_value,0.0,origin)
	_mirror=-1.0 if scale_value.x<0 else 1.0
	_shift=Vector2(_mirror/maxf(absf(scale_value.x),.01),1.0/maxf(absf(scale_value.y),.01))
	draw_set_transform_matrix(_xf)

## Takes the identity's outline and palette: each palette entry sets the colour member of the same
## name in capitals (SUIT, SASH...), so a figure script keeps readable names.
func use_identity(look: CharacterIdentity) -> void:
	identity=look
	if look==null: return
	outline_colour=look.outline
	for index in mini(look.palette.size(),look.palette_names.size()):
		var member: String=String(look.palette_names[index]).to_upper()
		if member in self: set(member,look.palette[index])
	if material is ShaderMaterial: material.set_shader_parameter("dissolve_color",look.dissolve_edge)
	derive_colours()

## Figure scripts that use a few more colours than their palette derive them here.
func derive_colours() -> void:
	pass

## True while the owner (a guardian) plays its taunt.
func owner_taunting() -> bool:
	var owner_node=get_parent()
	return owner_node!=null and owner_node.has_method("taunting") and owner_node.taunting()

## 0..1 through the owner's introduction (its name card), or -1 outside it.
func owner_intro() -> float:
	var owner_node=get_parent()
	if owner_node==null or owner_node.get("state")!="intro" or owner_node.get("profile")==null: return -1.0
	return clampf(float(owner_node.clock)/maxf(owner_node.profile.intro_seconds,.01),0.0,1.0)

## A small hop while the owner taunts (the mini-bosses' taunt).
func taunt_hop() -> Vector2:
	if not owner_taunting(): return Vector2.ZERO
	return Vector2(0,-absf(sin(float(get_parent().taunt_left)*11.0))*7.0)

## The colour that marks this figure's slashes and sparks (its signature), for the given phase.
func signature(phase: int=0) -> Color:
	return identity.signature_for_phase(phase) if identity!=null else Color("fff1c2")

# --- Drawing: every part becomes triangles once, then a handful of batched draws ---------------
# The parts of one flush are turned into one triangle list (each polygon triangulated once). The
# outline is that list drawn in the outline colour at six one-pixel offsets, the fill is one list
# with each part's lighter copy and base copy interleaved, and the details are one more list: about
# eight draw commands per figure, however many parts it has.

## Unit circles by segment count, shared by every figure.
static var _unit_circles: Dictionary={}

static func _circle_points(segments: int) -> PackedVector2Array:
	if not _unit_circles.has(segments):
		var ring:=PackedVector2Array()
		for k in segments: ring.append(Vector2.from_angle(TAU*k/segments))
		_unit_circles[segments]=ring
	return _unit_circles[segments]

## Turns parts into triangles: fills `points` and `indices`, and returns each part's ranges as
## [first vertex, vertex count, first index, index count, colour].
func _triangulate(list: Array,points: PackedVector2Array,indices: PackedInt32Array) -> Array:
	var ranges: Array=[]
	for part in list:
		var first: int=points.size()
		var first_index: int=indices.size()
		match part.t:
			0:
				var outline_points: PackedVector2Array=part.p
				if outline_points.size()<3: continue
				var triangles: PackedInt32Array=PackedInt32Array([0,1,2]) if outline_points.size()==3 else Geometry2D.triangulate_polygon(outline_points)
				if triangles.is_empty(): continue
				points.append_array(outline_points)
				for index in triangles: indices.append(first+index)
			1:
				var rect: Rect2=part.r
				points.append_array(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]))
				indices.append_array(PackedInt32Array([first,first+1,first+2,first,first+2,first+3]))
			2:
				var a: Vector2=part.a
				var b: Vector2=part.b
				var along: Vector2=b-a
				if along.length_squared()<.0001: continue
				var side: Vector2=along.normalized().orthogonal()*(maxf(part.w,1.0)*.5)
				points.append_array(PackedVector2Array([a+side,b+side,b-side,a-side]))
				indices.append_array(PackedInt32Array([first,first+1,first+2,first,first+2,first+3]))
			3:
				var radius: float=part.r
				if radius<=0: continue
				var ring: PackedVector2Array=_circle_points(part.get("corners",clampi(int(radius*2.5)+6,10,32)))
				var centre: Vector2=part.o
				points.append(centre)
				for v in ring: points.append(centre+v*radius)
				var count: int=ring.size()
				for k in count:
					indices.append(first)
					indices.append(first+1+k)
					indices.append(first+1+(k+1)%count)
		ranges.append([first,points.size()-first,first_index,indices.size()-first_index,part.c])
	return ranges

func _flush() -> void:
	var started: int=Time.get_ticks_usec()
	_flush_parts()
	flush_usec+=Time.get_ticks_usec()-started
	flush_count+=1

func _flush_parts() -> void:
	_begin_frame()
	if legacy_draw:
		_flush_legacy()
		return
	var item: RID=get_canvas_item()
	if not parts.is_empty():
		var points:=PackedVector2Array()
		var indices:=PackedInt32Array()
		var ranges: Array=_triangulate(parts,points,indices)
		if not indices.is_empty():
			var lit: bool=light_amount>0
			var offsets: Array=[Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]
			# The lit copy and the base copy sit one pixel apart, so the outline wraps both.
			if lit: offsets.append_array([_shift+Vector2(_mirror,0),_shift+Vector2(0,1)])
			var outline:=PackedColorArray([outline_colour])
			for offset in offsets:
				draw_set_transform_matrix(_xf*Transform2D(0.0,offset))
				RenderingServer.canvas_item_add_triangle_array(item,indices,points,outline)
			draw_set_transform_matrix(_xf)
			_add_fill(item,points,indices,ranges,lit)
			if _record_ghosts: _frame_parts.append({"points":points,"indices":indices,"xf":_xf})
	if not details.is_empty():
		var detail_points:=PackedVector2Array()
		var detail_indices:=PackedInt32Array()
		var detail_ranges: Array=_triangulate(details,detail_points,detail_indices)
		if not detail_indices.is_empty():
			var colours:=PackedColorArray()
			colours.resize(detail_points.size())
			for part_range in detail_ranges:
				for k in part_range[1]: colours[part_range[0]+k]=part_range[4]
			RenderingServer.canvas_item_add_triangle_array(item,detail_indices,detail_points,colours)
	parts.clear()
	details.clear()

## The drawing used before the speed-up, kept only so the benchmark can measure the difference:
## each part drawn on its own, at each of the six outline offsets and twice for the fill.
func _flush_legacy() -> void:
	var lit: bool=light_amount>0
	var offsets: Array=[Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]
	if lit: offsets.append_array([_shift+Vector2(_mirror,0),_shift+Vector2(0,1)])
	for offset in offsets:
		for part in parts: _legacy_part(part,offset,outline_colour)
	for part in parts:
		var colour: Color=part.c
		if tint.a>0: colour=colour.lerp(Color(tint.r,tint.g,tint.b,colour.a),tint.a)
		if lit:
			_legacy_part(part,Vector2.ZERO,colour.lerp(Color(LIGHT.r,LIGHT.g,LIGHT.b,colour.a),light_amount))
			_legacy_part(part,_shift,colour)
		else:
			_legacy_part(part,Vector2.ZERO,colour)
	for part in details: _legacy_part(part,Vector2.ZERO,part.c)
	if not parts.is_empty() and _record_ghosts:
		var points:=PackedVector2Array()
		var indices:=PackedInt32Array()
		_triangulate(parts,points,indices)
		_frame_parts.append({"points":points,"indices":indices,"xf":_xf})
	parts.clear()
	details.clear()

func _legacy_part(part: Dictionary,offset: Vector2,colour: Color) -> void:
	match part.t:
		0:
			var pts: PackedVector2Array=part.p
			if offset!=Vector2.ZERO:
				var moved:=PackedVector2Array()
				for v in pts: moved.append(v+offset)
				pts=moved
			draw_colored_polygon(pts,colour)
		1: draw_rect(Rect2(part.r.position+offset,part.r.size),colour)
		2: draw_line(part.a+offset,part.b+offset,colour,part.w)
		3: draw_circle(part.o+offset,part.r,colour)

## The fill: for each part, its lighter copy, then its own colour one screen pixel down-right; the
## lighter band left showing is the part's upper-left edge, where the light falls.
func _add_fill(item: RID,points: PackedVector2Array,indices: PackedInt32Array,ranges: Array,lit: bool) -> void:
	var copies: int=2 if lit else 1
	var fill_points:=PackedVector2Array()
	var fill_colours:=PackedColorArray()
	var fill_indices:=PackedInt32Array()
	fill_points.resize(points.size()*copies)
	fill_colours.resize(points.size()*copies)
	fill_indices.resize(indices.size()*copies)
	var vertex_at: int=0
	var index_at: int=0
	var tinted: bool=tint.a>0
	for part_range in ranges:
		var first: int=part_range[0]
		var count: int=part_range[1]
		var first_index: int=part_range[2]
		var index_count: int=part_range[3]
		var colour: Color=part_range[4]
		if tinted: colour=colour.lerp(Color(tint.r,tint.g,tint.b,colour.a),tint.a)
		for copy in copies:
			var shift: Vector2=_shift if lit and copy==1 else Vector2.ZERO
			var shade: Color=colour.lerp(Color(LIGHT.r,LIGHT.g,LIGHT.b,colour.a),light_amount) if lit and copy==0 else colour
			for k in count:
				fill_points[vertex_at+k]=points[first+k]+shift
				fill_colours[vertex_at+k]=shade
			var move: int=vertex_at-first
			for k in index_count: fill_indices[index_at+k]=indices[first_index+k]+move
			vertex_at+=count
			index_at+=index_count
	RenderingServer.canvas_item_add_triangle_array(item,fill_indices,fill_points,fill_colours)

# --- Once per frame: material, dissolve and afterimages -----------------------------------------
func _begin_frame() -> void:
	var now: int=Engine.get_process_frames()
	if now==_frame: return
	_frame=now
	_ensure_material()
	pose="intro" if owner_intro()>=0 else ("taunt" if owner_taunting() else "")
	var owner_node=get_parent()
	if auto_dissolve: _follow_death(owner_node)
	# Shader values are sent only when they change.
	if flash!=_sent_flash:
		_sent_flash=flash
		material.set_shader_parameter("flash",flash)
	if dissolve!=_sent_dissolve:
		_sent_dissolve=dissolve
		material.set_shader_parameter("dissolve",dissolve)
	_update_ghosts(owner_node)
	_update_feel(owner_node,get_process_delta_time())
	_update_gait(owner_node,get_process_delta_time())
	_draw_ghosts()

func _ensure_material() -> void:
	if material is ShaderMaterial and (material as ShaderMaterial).shader==CHARACTER_SHADER: return
	var shader_material:=ShaderMaterial.new()
	shader_material.shader=CHARACTER_SHADER
	var height: float=60.0
	var owner_node=get_parent()
	if owner_node!=null and owner_node.get("profile")!=null and owner_node.profile.get("body_size")!=null:
		height=owner_node.profile.body_size.y
	shader_material.set_shader_parameter("figure_height",height)
	shader_material.set_shader_parameter("dissolve_color",identity.dissolve_edge if identity!=null else Color("ffd2a0"))
	material=shader_material

func _follow_death(owner_node) -> void:
	# The dissolve starts a third of the way into the death and has taken everything just before
	# its end, so each figure's own death pose plays first.
	if owner_node==null or owner_node.get("health")==null or owner_node.get("clock")==null or not owner_node.health.dead:
		dissolve=0.0
		return
	var span: float=owner_node.defeat_seconds() if owner_node.has_method("defeat_seconds") else .6
	dissolve=clampf((float(owner_node.clock)/maxf(span,.01)-.35)/.6,0.0,1.0)

func _update_ghosts(owner_node) -> void:
	if not ghosts.is_empty():
		var delta: float=get_process_delta_time()
		for ghost in ghosts: ghost.life-=delta
		ghosts=ghosts.filter(func(ghost: Dictionary) -> bool: return ghost.life>0)
	var speed: float=owner_node.velocity.length() if owner_node is CharacterBody2D else 0.0
	var dying: bool=owner_node!=null and owner_node.get("health")!=null and owner_node.health.dead
	if (ghosting or speed>ghost_speed) and not dying and not _frame_parts.is_empty() and _frame_at.distance_to(_last_ghost_at)>=GHOST_SPACING:
		ghosts.append({"groups":_frame_parts,"at":_frame_at,"life":GHOST_LIFE})
		_last_ghost_at=_frame_at
		while ghosts.size()>GHOST_COUNT: ghosts.pop_front()
	_frame_parts=[]
	_frame_at=global_position
	# This frame's pose is kept for an afterimage only when one may be needed.
	_record_ghosts=(ghosting or speed>ghost_speed*.75) and not dying

func _draw_ghosts() -> void:
	if ghosts.is_empty(): return
	var shade: Color=identity.afterimage if identity!=null else Color(.85,.9,1.0)
	var item: RID=get_canvas_item()
	for ghost in ghosts:
		var weight: float=clampf(ghost.life/GHOST_LIFE,0.0,1.0)
		var colour:=PackedColorArray([Color(shade.r,shade.g,shade.b,.4*weight*weight)])
		var offset: Vector2=ghost.at-global_position
		for group in ghost.groups:
			draw_set_transform_matrix(Transform2D(0.0,offset)*group.xf)
			RenderingServer.canvas_item_add_triangle_array(item,group.indices,group.points,colour)
	draw_set_transform_matrix(_xf)

# --- Off-screen figures are not drawn --------------------------------------------------------------
## Figures this far beyond the edge of the screen are hidden, so drawing them is skipped (enemies
## further down the road). They show again as soon as they come near.
var cull_offscreen: bool=true
var cull_margin: float=300.0

func _notification(what: int) -> void:
	if what!=NOTIFICATION_PROCESS: return
	if cull_offscreen and not legacy_draw: _cull()
	elif not visible and legacy_draw: visible=true

func _cull() -> void:
	var viewport: Viewport=get_viewport()
	var camera: Camera2D=viewport.get_camera_2d() if viewport!=null else null
	if camera==null: return
	var half: Vector2=viewport.get_visible_rect().size*.5/camera.zoom
	var centre: Vector2=camera.get_screen_center_position()
	var near: bool=absf(global_position.x-centre.x)<half.x+cull_margin and absf(global_position.y-centre.y)<half.y+cull_margin
	if near==visible: return
	visible=near
	if near:
		# Afterimages from before it left the screen are stale.
		ghosts.clear()
		_frame_parts=[]
		_last_ghost_at=Vector2(INF,INF)
