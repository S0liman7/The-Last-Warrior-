extends NightFigure
## Ōmukade in the ronin's pixel style: twelve plates of red armour on orange legs, a flat head with
## yellow eyes, long feelers and two hooked jaws. All its poses are one line, its spine, which is laid
## out anew for every move: raised like a snake while it waits, flat when it races, pouring into the
## ground, standing straight up out of it. Opening: its head lies on the floor.
var SHELL:=Color("7c2f22")
var SHELL_DARK:=Color("471712")
var LEG:=Color("d88a3a")
var JAW:=Color("e8dcc0")
var EYE:=Color("ffe24a")
var BELLY:=Color("b8603a")
const PLATES: int=12
## How high its back lies above the floor when it lies flat.
const BACK: float=-18.0
const EARTH:=Color("6a4a34")
## Plates that burst in the fight: which one, its name, and the share of health it takes.
const BROKEN: Dictionary={4:[&"plate",.34],9:[&"second_plate",.56],7:[&"third_plate",.8]}
var spine: Array[Vector2]=[]
var hidden_from: int=PLATES

func _ready() -> void:
	super()
	shadow=54.0
	crown=112.0
	ghost_speed=560.0
	for k in PLATES: spine.append(Vector2(-150+k*17,BACK))

func _body() -> void:
	xform(taunt_hop()*.3,0.0,Vector2(b.facing,1))
	var intro: float=owner_intro()
	var goal: Array[Vector2]=_lay_out(intro)
	# The plates follow their new places softly, except when it breaks out of the ground.
	var pull: float=1.0 if strikes("burst") and b.clock<.2 or strikes("burrow") else minf(1.0,get_process_delta_time()*16.0)
	for k in PLATES: spine[k]=spine[k].lerp(goal[k],pull)
	var hurry: float=26.0 if on("race") else (9.0 if absf(b.velocity.x)>40.0 or on("rockfall") or on("coil") else 3.0)
	for k in PLATES:
		if k>=hidden_from or spine[k].y>2.0: continue
		_legs(k,hurry,true)
	for k in PLATES:
		if k>=hidden_from or spine[k].y>2.0: continue
		_plate(k)
	for k in PLATES:
		if k>=hidden_from or spine[k].y>2.0: continue
		_legs(k,hurry,false)
	if hidden_from>=PLATES and spine[PLATES-1].y<=2.0: _head(spine[PLATES-1],_way(PLATES-1))
	if on("burrow") or strikes("burst"): _mound(Vector2(34,0) if on("burrow") else Vector2.ZERO,12.0)
	_flush()

## Where each plate belongs, from the tail (0) to the neck (11), looking to the right.
func _lay_out(intro: float) -> Array[Vector2]:
	var places: Array[Vector2]=[]
	hidden_from=PLATES
	for k in PLATES:
		var flat:=Vector2(-152+k*17.5,BACK+sin(b.age*3.0+k*.9)*1.4)
		var place: Vector2=flat
		if strikes("burst"):
			# Straight up out of the earth, then it falls forward onto its legs.
			var up: float=minf(1.0,b.clock/.10)
			var fall: float=smoothstep(.36,.72,b.clock)
			var standing:=Vector2(sin(k*.7+b.age*9.0)*3.0,14.0-(k+1)*14.0*up)
			place=standing.lerp(_raised(k,flat),fall)
		elif strikes("burrow"):
			var s: float=k/float(PLATES)+struck()*1.05
			if s>=1.0: hidden_from=mini(hidden_from,k)
			place=_into_the_ground(s,flat)
		elif warns("burrow"): place=_into_the_ground(k/float(PLATES),flat).lerp(flat,1.0-warned())
		elif on("race"): place=Vector2(-164+k*18.5,BACK+sin(b.age*22.0-k*1.1)*2.6)
		elif winded>.3 or b.state=="staggered" or b.health.dead: place=Vector2(-150+k*17.5,BACK+7.0+(sin(b.age*2.0+k)*.6))
		else:
			place=_raised(k,flat)
			if intro>=0.0: place=flat.lerp(_raised(k,flat,1.35),smoothstep(.1,.6,intro))
			elif on("rockfall"): place+=Vector2(sin(b.age*34.0)*4.0,0)*clampf((k-6)/4.0,0,1)
			elif warns("venom"): place+=Vector2(-14.0*warned(),-6.0*warned())*clampf((k-7)/4.0,0,1)
			elif strikes("venom"): place+=Vector2(16.0,8.0)*clampf((k-7)/4.0,0,1)
			elif warns("race"): place=place.lerp(Vector2(-164+k*17.0,BACK),warned())
		places.append(place)
	return places

## The front third stands up like a snake.
func _raised(k: int,flat: Vector2,tall: float=1.0) -> Vector2:
	if k<7: return flat+Vector2(16,0)
	var t: float=(k-6)/5.0
	return Vector2(-16+sin(t*2.7)*17.0+t*13.0+sin(b.age*1.8)*2.0*t,BACK-3.0-t*66.0*tall)

func _into_the_ground(s: float,_flat: Vector2) -> Vector2:
	if s<.6: return Vector2(lerpf(-152,-16,s/.6),BACK)
	var u: float=clampf((s-.6)/.4,0,1)
	return Vector2(9-25*cos(u*PI),BACK*(1.0-u)-42*sin(u*PI)+u*2.0)

func _way(k: int) -> Vector2:
	var from: Vector2=spine[maxi(0,k-1)]
	var to: Vector2=spine[mini(PLATES-1,k+1)]
	return (to-from).normalized() if from!=to else Vector2.RIGHT

func _plate(k: int) -> void:
	var at: Vector2=spine[k]
	var angle: float=_way(k).angle()
	var size: float=[.55,.72,.85,.95,1.0,1.0,1.0,1.0,1.0,.98,.95,.92][k]
	var along: Vector2=Vector2.from_angle(angle)
	var across: Vector2=along.orthogonal()
	if k in BROKEN and worn(BROKEN[k][0],BROKEN[k][1],at,SHELL.lightened(.2)):
		# This plate burst: soft flesh, and splinters of the rim.
		P(oval(at,Vector2(11.0,8.5)*size,angle,10),BELLY)
		for q in 3: P([at+(along*(-9+q*7)-across*10.0)*size,at+(along*(-3+q*7)-across*10.5)*size,at+(along*(-7+q*7)-across*(3.0+q%2*3))*size],SHELL.darkened(.15))
		L(at-along*6*size,at+along*6*size,1.3,BELLY.darkened(.4))
	else:
		P(oval(at,Vector2(12.5,10.5)*size,angle,10),SHELL if k%2 else SHELL.darkened(.1))
		# A dark rim where the next plate slides under, a ridge along the back, two pale spots.
		P([at+(along*-8-across*7.5)*size,at+(along*-4-across*9.5)*size,at+(along*-3+across*9.5)*size,at+(along*-8+across*7.5)*size],SHELL_DARK)
		L(at+(along*-3-across*3.4)*size,at+(along*10-across*3.0)*size,1.4,SHELL.lightened(.22))
		for side in [-1,1]: DR(Rect2(at+(along*4+across*side*5.5)*size-Vector2(1,1),Vector2(2,2)),EYE.darkened(.25))
	var glow: float=b.phase>=1 and not b.health.dead
	if glow: DL(at-across*6.0*size+Vector2.from_angle(angle)*4,at+across*6.0*size+Vector2.from_angle(angle)*4,2,Color("ff7a4a",.55+.4*sin(b.age*7.0-k*.8)))
	DL(at+Vector2(-7,-6*size).rotated(angle),at+Vector2(6,-7*size).rotated(angle),2,SHELL.lightened(.35))
	if k==0 and at.y<-8.0 and absf(_way(0).y)<.6:
		for side in [-1,1]: L(at,at+Vector2.from_angle(angle+PI+side*.35)*20.0,3,LEG)

func _legs(k: int,hurry: float,far: bool) -> void:
	var at: Vector2=spine[k]
	var along: Vector2=_way(k)
	var across: Vector2=along.orthogonal()
	if across.y<0.0: across=-across
	var steep: float=absf(along.y)
	var swing: float=sin(b.age*hurry-k*1.05+(PI if far else 0.0))
	# On the floor both legs of a pair reach down; where it stands upright they spread to both sides.
	var side: Vector2=across if not far else across.lerp(-across,smoothstep(.35,.8,steep)).normalized()
	var reach: float=[9,11,12,13,13,13,13,13,13,12,11,9][k]
	# Two pairs on every plate: from the middle of the plate out to a knee, and down to a sharp foot.
	var c: Color=LEG if not far else LEG.darkened(.38)
	for pair in 2:
		var x: float=-4.5+pair*9.0
		var step: float=swing if pair==0 else -swing
		var knee: Vector2=at+along*(x*1.7+step*2.5)+side*reach*.62
		var foot: Vector2=at+along*(x*2.1+step*6.0)+side*(reach+8.0)
		if steep<.5: foot.y=0.0 if winded<.3 else minf(foot.y,0.0)
		# (Some of its many legs stay on the floor of the pit.)
		if not far and (k==8 and pair==1 and worn(&"leg",.24,knee,LEG) or k==5 and pair==0 and worn(&"second_leg",.5,knee,LEG) or k==2 and worn(&"third_leg",.68,knee,LEG)):
			L(at+along*x+side*2.0,(at+along*x).lerp(knee,.7),3.4,c.darkened(.2))
			continue
		L(at+along*x+side*2.0,knee,3.4,c)
		L(knee,foot,2.6,c)
		L(knee.lerp(foot,.6),foot,2.0,SHELL_DARK if not far else SHELL_DARK.darkened(.3))

func _head(neck: Vector2,way: Vector2) -> void:
	# It looks forward even where the neck stands upright.
	var look: Vector2=way.lerp(Vector2.RIGHT,.75 if not strikes("burst") or b.clock>.4 else .1).normalized()
	var angle: float=look.angle()
	var at: Vector2=neck+look*13.0
	var open: float=flow(&"open",1.0 if b.state=="telegraph" or owner_intro()>.4 else (.55+.45*sin(b.age*22.0) if owner_taunting() else (.75 if winded>.4 else .3)),20.0)
	for side in [-1,1]:
		# Feelers, in rings. One is cut to half its length.
		var root: Vector2=at+(Vector2(8,side*4)).rotated(angle)
		var middle: Vector2=root+Vector2(12,side*8-5+sin(b.age*4.0+side)*3.0).rotated(angle*.6)
		DL(root,middle,2,LEG)
		DL(root.lerp(middle,.4),root.lerp(middle,.6),2,SHELL_DARK)
		if side==-1 and worn(&"feeler",.42,middle,LEG): continue
		var far: Vector2=middle+Vector2(13,side*3-9+sin(b.age*5.0+side*2.0)*4.0)
		DL(middle,far,2,LEG)
		DL(middle.lerp(far,.4),middle.lerp(far,.6),2,SHELL_DARK)
		DL(far,far+Vector2(6,-7+sin(b.age*6.0+side)*3.0),1.4,LEG)
	P([at+Vector2(-13,-9).rotated(angle),at+Vector2(2,-12).rotated(angle),at+Vector2(14,-7).rotated(angle),at+Vector2(16,2).rotated(angle),at+Vector2(8,10).rotated(angle),at+Vector2(-12,9).rotated(angle)],SHELL)
	P([at+Vector2(-2,4).rotated(angle),at+Vector2(13,3).rotated(angle),at+Vector2(7,10).rotated(angle),at+Vector2(-4,10).rotated(angle)],BELLY)
	# Ridges and short horns on the flat head.
	L(at+Vector2(-11,-5).rotated(angle),at+Vector2(9,-7).rotated(angle),1.5,SHELL.lightened(.25))
	L(at+Vector2(-9,1).rotated(angle),at+Vector2(0,1).rotated(angle),1.5,SHELL_DARK)
	for k in 3: P([at+Vector2(-9+k*6,-9-k*.6).rotated(angle),at+Vector2(-12+k*6,-16).rotated(angle),at+Vector2(-4+k*6,-10-k*.5).rotated(angle)],SHELL.darkened(.2))
	for side in [-1,1]:
		var hook: float=angle+side*(.25+open*.65)
		var root: Vector2=at+Vector2(12,side*5+1).rotated(angle)
		var middle: Vector2=root+Vector2.from_angle(hook)*9.0
		L(root,middle,4.6,JAW)
		L(root,root.lerp(middle,.4),4.8,SHELL_DARK)
		if side==1 and worn(&"jaw",.74,middle,JAW): continue
		var tip: Vector2=middle+Vector2.from_angle(hook-side*1.15)*9.0
		P([middle-Vector2.from_angle(hook)*2.4,middle+Vector2.from_angle(hook)*2.4,tip],JAW)
	if b.state=="staggered" or b.health.dead:
		DL(at+Vector2(2,-6).rotated(angle),at+Vector2(7,-1).rotated(angle),1,EYE)
		DL(at+Vector2(7,-6).rotated(angle),at+Vector2(2,-1).rotated(angle),1,EYE)
	else:
		for k in 3: DR(Rect2(at+Vector2(-3+k*3,-3).rotated(angle),Vector2(1,1)),EYE)
		for x in [1.0,8.0]: DR(Rect2(at+Vector2(x,-6).rotated(angle)-Vector2(1,1),Vector2(4,4)),Color.WHITE if b.state in ["telegraph","attack"] else EYE)
	if warns("venom") or strikes("venom") and b.clock<.2:
		for k in 3: DR(Rect2(at+Vector2(17,4+fposmod(b.age*50.0+k*9.0,26.0)),Vector2(3,4)),Color("a6d04a"))
	breath_puffs(at+Vector2(20,2),1.2)

# --- Under the ground ------------------------------------------------------------------------------
func _away() -> void:
	xform(Vector2.ZERO)
	_mound(Vector2(0,b.floor_y-b.position.y),9.0+15.0*warned()*float(b.action=="burst"))
	spine.assign(range(PLATES).map(func(_k: int) -> Vector2: return Vector2(0,20)))

func _mound(at: Vector2,high: float) -> void:
	var shake: float=sin(b.age*52.0)*(1.0+high*.08)
	P([at+Vector2(-40,1),at+Vector2(-24+shake,-high*.55),at+Vector2(-8+shake,-high),at+Vector2(9-shake,-high*.9),at+Vector2(25-shake,-high*.5),at+Vector2(40,1)],EARTH)
	for k in 6: DR(Rect2(at+Vector2(-28+k*10,-high*(.25+.5*absf(sin(k*2.3+b.age*16.0)))-3),Vector2(6,5)),EARTH.lightened(.18))
	if b.action=="burst" and b.vanished:
		var hot: float=warned()
		for k in 3: DL(at+Vector2(-12+k*11,-2),at+Vector2(-15+k*13,-high*.8),2,Color("ff9a5a",hot))
