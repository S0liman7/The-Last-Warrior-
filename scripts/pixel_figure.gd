class_name PixelFigure
extends Node2D
## Base for pixel-style figures (enemies and guardians) drawn from flat shapes. Parts are
## collected, then drawn as a one-pixel dark outline and a fill, so the figures sit beside the
## Old Ronin's sprite. Details (eyes, glints) are drawn last without an outline.
##
## The shared look every figure gets from here (see CharacterIdentity):
##  - light from the top-left of the screen: each part shows a lighter band along its upper-left
##    edge, whichever way the figure faces (figure scripts call xform() for that reason), and is
##    shaded like a round thing by the shader, in the same dots as the painted world (every corner
##    of a part says which way it faces);
##  - the white damage flash and the death dissolve, drawn by art/character.gdshader;
##  - afterimages in the character's colour while it moves fast;
##  - its identity's palette, outline and colours, taken by name (use_identity());
##  - the marks of the fight on bosses: cuts, dirt, and things each figure loses (worn()).
const OUTLINE:=Color("0d0b10")
const CHARACTER_SHADER:=preload("res://art/character.gdshader")
const LIGHT:=Color(1.0,.97,.9)
const GHOST_LIFE: float=.2
const GHOST_SPACING: float=15.0
const GHOST_COUNT: int=5
## Microseconds spent in _flush(), and flushes made, since the counters were last reset
## (read by tests/perf_benchmark.gd).
static var flush_usec: int=0
static var flush_count: int=0
## Benchmark switch: draw the way 2.2 did before the speed-up (every part drawn separately, eight
## times, and no off-screen skipping), so tests/perf_benchmark.gd can compare both in one run.
static var legacy_draw: bool=false
## The parts and details one by one, kept only for that switch.
var parts: Array=[]
var details: Array=[]
## The triangles since the last flush, three corners each: the bare shape (for the outline and the
## afterimages), the fill with the facing and the colour of every corner, and the details.
var _shape:=PackedVector2Array()
var _fill:=PackedVector2Array()
var _facings:=PackedVector2Array()
var _colours:=PackedColorArray()
var _fine:=PackedVector2Array()
var _fine_colours:=PackedColorArray()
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
## Light from the top-left: how far each part's upper-left edge is pushed toward LIGHT. A figure script
## sets it before its first frame.
var light_amount: float=.2
## The owner's speed (px/s) above which it leaves afterimages.
var ghost_speed: float=470.0
## Set by a figure script to force afterimages (a spin, a lunge) whatever the speed.
var ghosting: bool=false
## Past poses still fading: {groups, at (global position), life}.
var ghosts: Array=[]
## What the figure shows this frame: "intro", "taunt", "winded" (the opening after a string of
## attacks) or "" (read by the tests and the gallery).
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
var _dying: bool=false
## How much the folds of cloth, the hairs of a fur or the wear of iron show (0: smooth). A figure
## script sets it before its first frame.
var grain: float=.7
## How long those marks are from top to bottom, compared with their width.
var grain_length: float=3.4
## How much of the fight shows on it, 0 (fresh) to 1 (at its last). Only bosses and champions show it:
## a figure script turns it on with shows_wear.
var wear: float=0.0
var shows_wear: bool=false
## What it has lost so far (worn()).
var lost: Dictionary={}
var _sent_wear: float=-1.0
var _sent_leak: float=-1.0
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
			if state in ["telegraph","windup","thrust_windup","slam_windup","rise_windup"]: feel_scale=Vector2(1.06,.94)
			elif state=="rise": feel_scale=Vector2(.9,1.1)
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

# --- The marks of the fight -------------------------------------------------------------------------
## What is left of its strength decides what shows. It never heals on the picture, and a copy of a boss
## (a shadow clone) has the same wounds as the boss itself: they must not give it away.
func _update_wear(owner_node) -> void:
	if not shows_wear or owner_node==null: return
	var whole=owner_node.get("master")
	if not is_instance_valid(whole): whole=owner_node
	if whole.get("health")==null or whole.health.maximum<=1: return
	wear=clampf(maxf(wear,1.0-float(whole.health.current)/float(whole.health.maximum)),0.0,1.0)

## True once the boss has lost `share` of its health: then this piece of it is gone. The moment it goes,
## splinters in `colour` fly from `at` (a place on the figure).
func worn(piece: StringName,share: float,at:=Vector2.INF,colour: Color=Color.TRANSPARENT) -> bool:
	if wear<share: return false
	if not lost.has(piece):
		lost[piece]=true
		var place=get_parent().get_parent() if get_parent()!=null else null
		if at!=Vector2.INF and place!=null and place.get("fx")!=null and wear<share+.3:
			var spot: Vector2=get_parent().position+_xf*at
			place.fx.burst(spot,colour,9,210)
			place.fx.ink(spot,Vector2(-_mirror,-.6),4,190.0)
	return true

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
		if _feel_state in ["attack","thrust","slam","rise","drop"]: pace=PACE_STRIKE
		elif _feel_state in ["telegraph","windup","thrust_windup","slam_windup","rise_windup","staggered","stunned","hurt"]: pace=PACE_WINDUP
		else: pace=PACE_REST
	now+=(target-now)*(1.0-exp(-pace*get_process_delta_time()))
	_flowing[part]=now
	return now

## Advances the stride by the ground covered (backwards when it backs away).
func _update_gait(owner_node,delta: float) -> void:
	if owner_node==null or not owner_node is CharacterBody2D: return
	var facing: float=float(owner_node.get("facing")) if owner_node.get("facing")!=null else 1.0
	var speed: float=owner_node.velocity.x*facing
	# (A fallen body that slides along the ground does not walk.)
	var moving: bool=absf(speed)>12.0 and owner_node.is_on_floor() and owner_node.get("state")!="dead"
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
	if absf((knee-hip).normalized().cross((foot-knee).normalized()))>.12: C(knee,width*.48,c,8)

## Strips of cloth, or the splints of a greave, round the lower half of a leg() with the same bend.
func shin(hip: Vector2,foot: Vector2,width: float,c: Color,bend: float=2.0,turns: int=3) -> void:
	var knee: Vector2=hip.lerp(foot,.5)+Vector2(bend+maxf(0.0,-foot.y-3.0)*.7,-maxf(0.0,-foot.y-3.0)*.3)
	L(knee.lerp(foot,.25),foot,width,c)
	var across: Vector2=(foot-knee).normalized().orthogonal()*width*.5
	for k in turns:
		var at: Vector2=knee.lerp(foot,.36+k*.7/turns)
		L(at-across+Vector2(0,.8),at+across-Vector2(0,.8),1.0,c.darkened(.38))

## Rows of small plates laced together with cords: `a` to `b` is the upper edge, `d` to `c` the lower one.
func lamellar(a: Vector2,b: Vector2,c: Vector2,d: Vector2,rows: int,cords: int,plate: Color,lace: Color) -> void:
	P([a,b,c,d],plate)
	for row in range(1,rows): L(a.lerp(d,row/float(rows)),b.lerp(c,row/float(rows)),1.0,plate.darkened(.5))
	for cord in cords:
		var along: float=(cord+.5)/cords
		var top: Vector2=a.lerp(b,along)
		var low: Vector2=d.lerp(c,along)
		for row in rows: L(top.lerp(low,(row+.22)/rows),top.lerp(low,(row+.74)/rows),1.0,lace)

## Something long and soft that hangs or streams: a lock of hair, the end of a sash, a torn hem. It
## starts `width` wide at `root`, bends by `bow` in the middle and ends in a point at `root+way`.
func strand(root: Vector2,way: Vector2,width: float,c: Color,bow: float=0.0) -> void:
	if way.length_squared()<4.0: return
	var across: Vector2=way.normalized().orthogonal()
	var middle: Vector2=root+way*.55+across*bow
	P([root+across*width*.5,middle+across*width*.38,root+way,middle-across*width*.38,root-across*width*.5],c)

## A longer strand that swings out to one side and back: hair that writhes, a ribbon in the wind.
func curl(root: Vector2,way: Vector2,width: float,c: Color,bow: float) -> void:
	if way.length_squared()<9.0: return
	var across: Vector2=way.normalized().orthogonal()
	var one: Array=[]
	var other: Array=[]
	for k in 6:
		var t: float=k/5.0
		var at: Vector2=root+way*t+across*sin(t*TAU*.8)*bow
		one.append(at+across*width*.5*(1.0-t*.85))
		other.push_front(at-across*width*.5*(1.0-t*.85))
	P(one+other,c)

# The words every figure is made of. P: a flat part (a plate, a piece of cloth), R: a rectangle, L: a
# limb or a stick, C: something round. DP, DR, DL and D are the same as details, without an outline.
func P(points: Array,c: Color) -> void:
	var corners:=PackedVector2Array(points)
	if legacy_draw: parts.append({"t":0,"p":corners,"c":c})
	var order: PackedInt32Array=_cut(corners)
	if order.is_empty(): return
	var box:=Rect2(corners[0],Vector2.ZERO)
	for v in corners: box=box.expand(v)
	var shape:=PackedVector2Array()
	for index in order: shape.append(corners[index])
	# It is round across its whole face.
	var round_by: Vector2=Vector2(.8,.8)/(box.size*.5).max(Vector2.ONE)
	var facing:=Transform2D(0.0,round_by,0.0,LIT-box.get_center()*round_by)
	var facings: PackedVector2Array=facing*shape
	facing.origin+=SHAPED-LIT
	facings.append_array(facing*shape)
	_add(shape,facings,c)

func R(rect: Rect2,c: Color) -> void:
	if legacy_draw: parts.append({"t":1,"r":rect,"c":c})
	_quad(rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y),
		Vector2(-.7,-.7),Vector2(.7,-.7),Vector2(.7,.7),Vector2(-.7,.7),c)

func L(a: Vector2,b: Vector2,w: float,c: Color) -> void:
	if legacy_draw: parts.append({"t":2,"a":a,"b":b,"w":w,"c":c})
	var along: Vector2=b-a
	if along.length_squared()<.0001: return
	# It is round across its width.
	var across: Vector2=along.normalized().orthogonal()
	var side: Vector2=across*(maxf(w,1.0)*.5)
	_quad(a+side,b+side,b-side,a-side,across,across,-across,-across,c)

func C(o: Vector2,r: float,c: Color,corners: int=0) -> void:
	if legacy_draw: parts.append({"t":3,"o":o,"r":r,"c":c})
	if r<=0: return
	var disc: Array=_disc(corners if corners>0 else _roundness(r))
	_add(Transform2D(0.0,Vector2(r,r),0.0,o)*(disc[0] as PackedVector2Array),disc[1],c)

func DP(points: Array,c: Color) -> void:
	var corners:=PackedVector2Array(points)
	if legacy_draw: details.append({"t":0,"p":corners,"c":c})
	for index in _cut(corners):
		_fine.append(corners[index])
		_fine_colours.append(c)

func DR(rect: Rect2,c: Color) -> void:
	if legacy_draw: details.append({"t":1,"r":rect,"c":c})
	_fine_quad(rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y),c)

func DL(a: Vector2,b: Vector2,w: float,c: Color) -> void:
	if legacy_draw: details.append({"t":2,"a":a,"b":b,"w":w,"c":c})
	var along: Vector2=b-a
	if along.length_squared()<.0001: return
	var side: Vector2=along.normalized().orthogonal()*(maxf(w,1.0)*.5)
	_fine_quad(a+side,b+side,b-side,a-side,c)

func D(o: Vector2,r: float,c: Color) -> void:
	if legacy_draw: details.append({"t":3,"o":o,"r":r,"c":c})
	if r<=0: return
	var shape: PackedVector2Array=Transform2D(0.0,Vector2(r,r),0.0,o)*(_disc(_roundness(r))[0] as PackedVector2Array)
	_fine.append_array(shape)
	_fine_colours.append_array(_same(c,shape.size()))

## What a figure holds up before it throws it: the painted picture of the blow itself (BlowArt), over
## everything named so far. Turned back when he looks to the left, so that its light stays where it is.
func held(picture: String,cell: int,at: Vector2) -> void:
	_flush()
	draw_set_transform_matrix(_xf)
	BlowArt.draw(self,picture,cell,at,_mirror)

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
## figure faces, gives the figure its "feel" (squash, stretch, breathing; see below), and turns over a
## guardian who has been launched. A reset (xform(Vector2.ZERO)) stays exact, for the effects drawn
## around the figure.
func xform(origin: Vector2,rotation_value: float=0.0,scale_value: Vector2=Vector2.INF) -> void:
	var exact: bool=scale_value==Vector2.INF and origin==Vector2.ZERO and rotation_value==0.0
	if scale_value==Vector2.INF: scale_value=Vector2.ONE
	if not exact: scale_value*=feel_scale
	_xf=Transform2D(rotation_value,scale_value,0.0,origin)
	if not exact and get_parent()!=null and get_parent().has_method("lying"): _xf=get_parent().lying()*_xf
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

## The directions of the room for a part that hangs on the body (a long neck): turned over only with a guardian
## who has been launched.
func room_xform() -> void:
	xform(Vector2.ZERO)
	if not get_parent().has_method("lying"): return
	_xf=get_parent().lying()
	draw_set_transform_matrix(_xf)

## How high a guardian is over the floor of his arena (px).
func over_ground() -> float:
	var place: float=float(get_parent().floor_y)-get_parent().position.y if get_parent().get("floor_y")!=null else 0.0
	return place if place>1.0 else 0.0

## His shadow stays on the floor, and grows smaller and paler the higher he is.
func cast_shadow(half: float,thick: float=3.0,dark: float=.45) -> void:
	var drop: float=over_ground()
	var wide: float=half*(1.0-clampf(drop/900.0,0.0,.45))
	draw_colored_polygon(PackedVector2Array([Vector2(-wide,drop),Vector2(-wide*.65,drop-thick),Vector2(wide*.65,drop-thick),Vector2(wide,drop),Vector2(wide*.65,drop+thick),Vector2(-wide*.65,drop+thick)]),Color(0,0,0,dark*(1.0-clampf(drop/420.0,0.0,.7))))

## The stars around its head: it reels, and stands on its feet.
func dizzy() -> bool:
	var owner_node=get_parent()
	return owner_node.get("state")=="staggered" and (owner_node.get("tumble")==null or not owner_node.tumble.tumbling())

# --- The opening after a string of attacks: out of breath -----------------------------------------
## Breaths of a winded figure (radians per second: about one breath in nine tenths of a second).
const PANT_PACE: float=7.0

## True while the owner (a guardian) stands in its opening. Each figure lowers its weapon in its own
## way; the panting and the puffs of breath are the same for all.
func owner_winded() -> bool:
	var owner_node=get_parent()
	return owner_node!=null and owner_node.get("resting")==true and owner_node.get("state")=="recover" and not owner_taunting()

## The heavy breathing of a winded figure: 1 breathed in, -1 breathed out.
func panting() -> float:
	return sin(get_parent().age*PANT_PACE)

## The breath it lets go: a few puffs that leave the mouth, drift off and fade.
func breath_puffs(mouth: Vector2,size: float=1.0,colour: Color=Color(1,1,1,.85)) -> void:
	if not owner_winded(): return
	# 0 is the moment it is full of air.
	var breath: float=fposmod(get_parent().age*PANT_PACE/TAU-.25,1.0)
	for k in 5:
		var along: float=(breath-k*.07)/.65
		if along<=0.0 or along>=1.0: continue
		var side: float=(3.0+along*4.0)*size
		var at: Vector2=mouth+Vector2((3.0+along*(17.0+k*4.0)),-along*(6.0+k*3.0)+(k%2)*4.0)*size
		DR(Rect2(at-Vector2(side,side)*.5,Vector2(side,side)),Color(colour,colour.a*(1.0-along*along)))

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

# --- Drawing: parts become triangles at once, then two batched draws --------------------------------
# P, R, L and C cut a part into triangles the moment a figure script names it. One flush then draws
# everything named since the last one in two pieces, however many parts there are: the outline (the
# whole shape at six one-pixel offsets, in the outline colour), and the fill (each part's lighter
# copy, then its own colour one screen pixel down-right; the details last). The lighter band left
# showing is each part's upper-left edge, where the light falls.

## Added to every facing that goes to the shader as a UV, so that it can tell a shaped part from
## everything drawn without one (whose UVs lie between 0 and 1). A facing says which way the surface
## looks at a corner, from (-1, -1) at a part's upper left to (1, 1) at its lower right.
const SHAPED:=Vector2(3,3)
## The same for the lighter copy of a part: the shader gives it the light (light_amount).
const LIT:=Vector2(6,6)
## The same for the outline of a dying figure: added to how far a copy of it is shifted. So it burns
## away in the same cells as the shape it belongs to.
const OUTLINED:=Vector2(-6,-6)
## The renderer draws the corners three by three in the order they come.
static var _as_they_come:=PackedInt32Array()
static var _triangle:=PackedInt32Array([0,1,2])
## Discs of radius 1 by their number of corners, shared by every figure: [triangles, the facings of
## both copies].
static var _discs: Dictionary={}

static func _disc(corners: int) -> Array:
	if not _discs.has(corners):
		var shape:=PackedVector2Array()
		for k in range(1,corners-1):
			shape.append(Vector2.RIGHT)
			shape.append(Vector2.from_angle(TAU*k/corners))
			shape.append(Vector2.from_angle(TAU*(k+1)/corners))
		_discs[corners]=[shape,Transform2D(0.0,LIT)*shape+Transform2D(0.0,SHAPED)*shape]
	return _discs[corners]

static func _roundness(radius: float) -> int: return clampi(int(radius*2.5)+6,10,32)

## The corners of a polygon's triangles, by number (none if it cannot be cut).
static func _cut(corners: PackedVector2Array) -> PackedInt32Array:
	if corners.size()<3: return _as_they_come
	return _triangle if corners.size()==3 else Geometry2D.triangulate_polygon(corners)

static func _same(c: Color,count: int) -> PackedColorArray:
	var colours:=PackedColorArray()
	colours.resize(count)
	colours.fill(c)
	return colours

static func _all(facing: Vector2,count: int) -> PackedVector2Array:
	var facings:=PackedVector2Array()
	facings.resize(count)
	facings.fill(facing)
	return facings

func _tinted(c: Color) -> Color:
	return c.lerp(Color(tint,c.a),tint.a) if tint.a>0 else c

## A part in triangles, with the facings of its lighter copy and then of its own.
func _add(shape: PackedVector2Array,facings: PackedVector2Array,c: Color) -> void:
	_shape.append_array(shape)
	_fill.append_array(shape)
	_fill.append_array(Transform2D(0.0,_shift)*shape)
	_facings.append_array(facings)
	_colours.append_array(_same(_tinted(c),shape.size()*2))

## The same for four corners in a row. Most parts are limbs and a crowd has thousands of them: written
## out corner by corner, this is much faster than going through lists.
func _quad(p: Vector2,q: Vector2,r: Vector2,s: Vector2,at_p: Vector2,at_q: Vector2,at_r: Vector2,at_s: Vector2,c: Color) -> void:
	_shape.append(p)
	_shape.append(q)
	_shape.append(r)
	_shape.append(p)
	_shape.append(r)
	_shape.append(s)
	_fill.append(p)
	_fill.append(q)
	_fill.append(r)
	_fill.append(p)
	_fill.append(r)
	_fill.append(s)
	_facings.append(LIT+at_p)
	_facings.append(LIT+at_q)
	_facings.append(LIT+at_r)
	_facings.append(LIT+at_p)
	_facings.append(LIT+at_r)
	_facings.append(LIT+at_s)
	p+=_shift
	r+=_shift
	_fill.append(p)
	_fill.append(q+_shift)
	_fill.append(r)
	_fill.append(p)
	_fill.append(r)
	_fill.append(s+_shift)
	_facings.append(SHAPED+at_p)
	_facings.append(SHAPED+at_q)
	_facings.append(SHAPED+at_r)
	_facings.append(SHAPED+at_p)
	_facings.append(SHAPED+at_r)
	_facings.append(SHAPED+at_s)
	if tint.a>0: c=_tinted(c)
	_colours.append(c)
	_colours.append(c)
	_colours.append(c)
	_colours.append(c)
	_colours.append(c)
	_colours.append(c)
	_colours.append(c)
	_colours.append(c)
	_colours.append(c)
	_colours.append(c)
	_colours.append(c)
	_colours.append(c)

func _fine_quad(p: Vector2,q: Vector2,r: Vector2,s: Vector2,c: Color) -> void:
	_fine.append(p)
	_fine.append(q)
	_fine.append(r)
	_fine.append(p)
	_fine.append(r)
	_fine.append(s)
	_fine_colours.append(c)
	_fine_colours.append(c)
	_fine_colours.append(c)
	_fine_colours.append(c)
	_fine_colours.append(c)
	_fine_colours.append(c)

func _flush() -> void:
	var started: int=Time.get_ticks_usec()
	_flush_parts()
	flush_usec+=Time.get_ticks_usec()-started
	flush_count+=1

func _flush_parts() -> void:
	_begin_frame()
	if legacy_draw: _flush_legacy()
	else: _flush_batched()
	if _record_ghosts and not _shape.is_empty(): _frame_parts.append({"shape":_shape,"xf":_xf})
	# New lists, not cleared ones: an afterimage may still hold the old.
	_shape=PackedVector2Array()
	_fill=PackedVector2Array()
	_facings=PackedVector2Array()
	_colours=PackedColorArray()
	_fine=PackedVector2Array()
	_fine_colours=PackedColorArray()

## Where the copies of the outline go. The lit copy and the base copy of a part sit one pixel apart, so
## the outline wraps both.
func _outline_offsets() -> Array[Vector2]:
	return [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1),_shift+Vector2(_mirror,0),_shift+Vector2(0,1)]

func _flush_batched() -> void:
	var item: RID=get_canvas_item()
	if not _shape.is_empty():
		draw_set_transform_matrix(_xf)
		var outline:=PackedVector2Array()
		var shifts:=PackedVector2Array()
		for offset in _outline_offsets():
			outline.append_array(Transform2D(0.0,offset)*_shape)
			if _dying: shifts.append_array(_all(OUTLINED+offset,_shape.size()))
		RenderingServer.canvas_item_add_triangle_array(item,_as_they_come,outline,PackedColorArray([outline_colour]),shifts)
	if not _fine.is_empty():
		# Details are not shaded: their facing is nought.
		_fill.append_array(_fine)
		_facings.append_array(_all(Vector2.ZERO,_fine.size()))
		_colours.append_array(_fine_colours)
	if not _fill.is_empty(): RenderingServer.canvas_item_add_triangle_array(item,_as_they_come,_fill,_colours,_facings)

## The drawing used before the speed-up, kept only so the benchmark can measure the difference:
## each part drawn on its own, at each of the six outline offsets and twice for the fill.
func _flush_legacy() -> void:
	for offset in _outline_offsets():
		for part in parts: _legacy_part(part,offset,outline_colour)
	for part in parts:
		var colour: Color=_tinted(part.c)
		_legacy_part(part,Vector2.ZERO,colour.lerp(Color(LIGHT,colour.a),light_amount))
		_legacy_part(part,_shift,colour)
	for part in details: _legacy_part(part,Vector2.ZERO,part.c)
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

# --- Once per frame: material, dissolve and afterimages -----------------------------------------
func _begin_frame() -> void:
	var now: int=Engine.get_process_frames()
	if now==_frame: return
	_frame=now
	_ensure_material()
	pose="intro" if owner_intro()>=0 else ("taunt" if owner_taunting() else ("winded" if owner_winded() else ""))
	var owner_node=get_parent()
	# Whoever gets up after a flight flickers: nothing can strike him now.
	self_modulate.a=1.0 if owner_node==null or not owner_node.has_method("getting_up") or not owner_node.getting_up() else .45 if fmod(owner_node.age,.1)<.05 else .9
	if auto_dissolve: _follow_death(owner_node)
	_update_wear(owner_node)
	_send_looks()
	_update_ghosts(owner_node)
	_update_feel(owner_node,get_process_delta_time())
	_update_gait(owner_node,get_process_delta_time())
	_draw_ghosts()

## Shader values are sent only when they change.
func _send_looks() -> void:
	if flash!=_sent_flash:
		_sent_flash=flash
		material.set_shader_parameter("flash",flash)
	if dissolve!=_sent_dissolve:
		_sent_dissolve=dissolve
		material.set_shader_parameter("dissolve",dissolve)
	if not shows_wear: return
	if absf(wear-_sent_wear)>.004:
		_sent_wear=wear
		material.set_shader_parameter("wear",wear)
	var owner_node=get_parent()
	var leak: float=1.0 if owner_node!=null and owner_node.get("last_stand")==true and not owner_node.health.dead else 0.0
	if leak!=_sent_leak:
		_sent_leak=leak
		material.set_shader_parameter("leaking",leak)
		var phase=owner_node.get("phase") if owner_node!=null else null
		if identity!=null: material.set_shader_parameter("leak_color",signature(int(phase) if phase!=null else 0))

## A figure that does not move any more keeps its last picture: fading is the shader's work alone.
func fade_out(share: float) -> void:
	dissolve=share
	_send_looks()

func _ensure_material() -> void:
	if material is ShaderMaterial and (material as ShaderMaterial).shader==CHARACTER_SHADER: return
	var shader_material:=ShaderMaterial.new()
	shader_material.shader=CHARACTER_SHADER
	var height: float=60.0
	var width: float=30.0
	var owner_node=get_parent()
	if owner_node!=null and owner_node.get("profile")!=null and owner_node.profile.get("body_size")!=null:
		height=owner_node.profile.body_size.y
		width=owner_node.profile.body_size.x
	shader_material.set_shader_parameter("figure_height",height)
	shader_material.set_shader_parameter("figure_width",width)
	shader_material.set_shader_parameter("dissolve_color",identity.dissolve_edge if identity!=null else Color("ffd2a0"))
	shader_material.set_shader_parameter("edge_light",Color(LIGHT,light_amount))
	shader_material.set_shader_parameter("grain",grain)
	shader_material.set_shader_parameter("grain_length",grain_length)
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
	_dying=dissolve>0 or owner_node!=null and owner_node.get("health")!=null and owner_node.health.dead
	if (ghosting or speed>ghost_speed) and not _dying and not _frame_parts.is_empty() and _frame_at.distance_to(_last_ghost_at)>=GHOST_SPACING:
		ghosts.append({"groups":_frame_parts,"at":_frame_at,"life":GHOST_LIFE})
		_last_ghost_at=_frame_at
		while ghosts.size()>GHOST_COUNT: ghosts.pop_front()
	_frame_parts=[]
	_frame_at=global_position
	# This frame's pose is kept for an afterimage only when one may be needed.
	_record_ghosts=(ghosting or speed>ghost_speed*.75) and not _dying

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
			RenderingServer.canvas_item_add_triangle_array(item,_as_they_come,group.shape,colour)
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
