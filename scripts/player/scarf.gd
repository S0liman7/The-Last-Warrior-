extends Node2D
## The ronin's scarf: two tails of cloth tied at the back of his neck. They hang, stream behind a
## run, whip around in a turn, rise in a fall and blow with the wind of the pass.
##
## Its colour tells the player something (an idea from Celeste): bright while the dash is ready,
## faded from the moment it is spent, with a short flash when it comes back.
##
## Decoration only: it reads the ronin's movement and never changes it. Switch `enabled` off to go
## back to the plain knot.
@export var enabled: bool=true
## Pull on the cloth (px/s²).
@export var gravity: float=430.0
## How strongly the air carries it along.
@export var drag: float=5.2
## Air brakes fast cloth much harder than slow cloth: this share of the speed is added to the drag, so
## the scarf of a dash stays behind him instead of shooting ahead when he slows down.
@export var fast_drag: float=.03
## A light breeze that is always there, from the way he faces (px/s).
@export var breeze: float=36.0
## How much of the room's wind the cloth feels.
@export var wind_share: float=1.6
## Flag-like ripple: the faster the air passes, the harder it beats.
@export var ripple: float=4.8
## Each tail: joints, distance between them, width at the knot and at the end, and its own rhythm.
const TAILS: Array[Dictionary]=[{"joints":8,"gap":4.3,"from":3.0,"to":5.4,"beat":0.0},{"joints":6,"gap":4.0,"from":2.2,"to":4.0,"beat":2.1}]
## The cloth keeps up with him, but a jump further than this is a new place, not a movement.
const TELEPORT: float=80.0
var colour:=Color("d8283c")
var outline:=Color("1b1622")
var tails: Array[Dictionary]=[]
## 0 while the dash is ready, 1 while it is spent.
var spent: float=0.0
var flash_left: float=0.0
var time: float=0.0
var _knot:=Vector2.ZERO
var _was_ready: bool=true
var batch:=DrawBatch.new(self)
## Who wears it, and the sprite that knows where it is tied (the player, unless set beforehand).
var ronin: Node2D
var visual: Node2D

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	if ronin==null:
		ronin=get_parent()
		visual=ronin.get_node("Visual")
	if visual.get("identity")!=null: use_identity(visual.identity)
	settle()

## Takes the colours of a look: its signature colour and its outline.
func use_identity(look: CharacterIdentity) -> void:
	if look==null: return
	colour=look.signature
	outline=look.outline

## Hangs the cloth afresh from the knot (a new room, a respawn).
func settle() -> void:
	if not is_node_ready(): return
	_knot=ronin.position+visual.scarf_point()
	tails.clear()
	for spec in TAILS:
		var at:=PackedVector2Array()
		var speed:=PackedVector2Array()
		for i in int(spec.joints):
			at.append(_knot+Vector2(-ronin.facing*1.8,3.6)*i)
			speed.append(Vector2.ZERO)
		tails.append({"at":at,"speed":speed,"spec":spec})
	spent=0.0
	flash_left=0.0
	_was_ready=true
	queue_redraw()

func _physics_process(delta: float) -> void:
	visible=enabled
	if not enabled: return
	time+=delta
	_update_colour(delta)
	var knot: Vector2=ronin.position+visual.scarf_point()
	var moved: Vector2=knot-_knot
	_knot=knot
	for tail in tails:
		if moved.length()>TELEPORT:
			for i in tail.at.size(): tail.at[i]+=moved
		# While the world holds its breath (a dash begins), the cloth holds still with everything else.
		if delta>.002: _step(tail,delta)
		else: tail.at[0]=knot
	queue_redraw()

func _step(tail: Dictionary,delta: float) -> void:
	var at: PackedVector2Array=tail.at
	var speed: PackedVector2Array=tail.speed
	var before: PackedVector2Array=at.duplicate()
	var last: int=at.size()-1
	var gap: float=tail.spec.gap
	var air:=Vector2(float(ronin.wind)*wind_share-breeze*ronin.facing,0)
	at[0]=_knot
	for i in range(1,last+1):
		var flow: Vector2=air-speed[i]
		var beat: float=sin(time*(8.0+minf(flow.length(),700.0)*.022)-i*1.05+float(tail.spec.beat))
		var pull: Vector2=Vector2(0,gravity)+flow*minf(drag+flow.length()*fast_drag,28.0)+flow.orthogonal()*beat*ripple*(float(i)/last)
		speed[i]=(speed[i]+pull*delta).limit_length(1100.0)
		at[i]+=speed[i]*delta
	# Cloth does not stretch: pull the joints back to their distance, starting from the knot.
	for turn in 5:
		at[0]=_knot
		for i in range(1,last+1):
			var along: Vector2=at[i]-at[i-1]
			var length: float=along.length()
			if length<.001: continue
			var fix: Vector2=along*(1.0-gap/length)
			if i==1: at[i]-=fix
			else:
				at[i]-=fix*.5
				at[i-1]+=fix*.5
	at[0]=_knot
	# Whatever pull is left over at dash speed: no joint is ever further from the last than its gap.
	for i in range(1,last+1):
		var reach: Vector2=at[i]-at[i-1]
		if reach.length()>gap: at[i]=at[i-1]+reach.normalized()*gap
	# It lies on the ground instead of sinking into it.
	if ronin.is_on_floor():
		for i in range(1,last+1): at[i].y=minf(at[i].y,ronin.position.y-2.0)
	for i in range(1,last+1): speed[i]=(at[i]-before[i])/delta
	tail.at=at
	tail.speed=speed

func _update_colour(delta: float) -> void:
	var ready: bool=ronin.dash_ready()
	if ready and not _was_ready: flash_left=.13
	_was_ready=ready
	flash_left=maxf(0.0,flash_left-delta)
	# Spent shows at once, even inside the freeze; the colour floods back.
	spent=1.0 if not ready else move_toward(spent,0.0,delta*8.0)

## The colour right now: bright, faded, or white for the instant the dash returns.
func shown_colour() -> Color:
	var grey: float=colour.get_luminance()
	var faded: Color=colour.lerp(Color(grey*.9,grey,grey*1.25),.66).darkened(.12)
	var now: Color=colour.lerp(faded,spent)
	if flash_left>0: now=now.lerp(Color.WHITE,.85)
	if visual.flash_left>0: now=now.lerp(Color.WHITE,visual.flash_left/visual.flash_total)
	return now

func _draw() -> void:
	if tails.is_empty(): return
	# He flickers, freezes and dissolves together with his scarf.
	modulate=visual.modulate
	modulate.a*=clampf(1.0-float(visual.dissolve)*1.4,0.0,1.0)
	if modulate.a<=0: return
	var fill: Color=shown_colour()
	draw_set_transform(-ronin.position)
	for index in range(tails.size()-1,-1,-1):
		var cloth: Color=fill if index==0 else fill.darkened(.22)
		_ribbon(tails[index],1.0,outline)
		_ribbon(tails[index],0.0,cloth)
		_edge(tails[index],cloth.lightened(.24),cloth.darkened(.26))
	batch.draw(get_canvas_item())

## Both sides of a tail, `grow` pixels wider all round.
func _sides(tail: Dictionary,grow: float) -> Array:
	var at: PackedVector2Array=tail.at.duplicate()
	at[0]=ronin.position+visual.scarf_point()
	var last: int=at.size()-1
	var left:=PackedVector2Array()
	var right:=PackedVector2Array()
	for i in last+1:
		var along: Vector2=(at[mini(i+1,last)]-at[maxi(i-1,0)]).normalized()
		if along==Vector2.ZERO: along=Vector2.DOWN
		var side: Vector2=along.orthogonal()*(lerpf(tail.spec.from,tail.spec.to,float(i)/last)*.5+grow)
		# The free end is cut on a slant.
		var tip: Vector2=along*(grow+2.0) if i==last else Vector2.ZERO
		var heel: Vector2=along*grow if i==last else Vector2.ZERO
		left.append(at[i]+side+tip)
		right.append(at[i]-side+heel)
	return [left,right]

func _ribbon(tail: Dictionary,grow: float,paint: Color) -> void:
	var sides: Array=_sides(tail,grow)
	batch.strip(sides[0],sides[1],paint)

## A lit edge toward the top-left light and a shaded one away from it.
func _edge(tail: Dictionary,lit: Color,shade: Color) -> void:
	var outer: Array=_sides(tail,0.0)
	var inner: Array=_sides(tail,-1.0)
	for k in 2:
		var out: Vector2=(outer[k][2]-inner[k][2])
		var paint: Color=lit if out.dot(Vector2(-1,-1))>0 else shade
		batch.strip(outer[k],inner[k],paint)
