extends Node2D
## Small life in the scenery, by land. Sparrows and crows take off as a flock when the ronin comes
## near, frogs hop into the water, snow hares leap the gaps; a deer looks up from the grass and is
## gone, a heron leaves the shore, a carp jumps, cranes cross the evening sky. The cat stays: who
## stands still beside it will see. Decoration only: no collision, no damage, no reward.
## Nothing here ever lands on air: hops look for ground first. Placement is seeded by the room, so
## every visit looks the same. The pictures are in life_art.gd.
var data: Dictionary
var seed_value: int=0
var age: float=0.0
var critters: Array[Dictionary]=[]
var rng:=RandomNumberGenerator.new()
## Whatever is small and in the air is drawn here, in front of everybody; animals stay behind.
var air: Node2D
## The part of the room that is on the screen, a little larger.
var seen:=Rect2(-99999,-99999,199998,199998)
## How close the ronin can come before animals flee.
const SHY_DISTANCE: float=150.0
## A startled bird takes its flock with it: how near the others sit (px), and how long they
## hesitate (seconds).
const FLOCK: float=120.0
const HESITATE: float=.3
## Those that run: how near he may come before they look up and before they run (px), how fast
## (px/s), how many strides a second, and how high each stride carries them (px).
const RUNNERS: Dictionary={"deer":[430.0,290.0,430.0,2.4,14.0],"tanuki":[300.0,180.0,250.0,4.0,3.0],"cat":[230.0,0.0,290.0,4.0,3.0],
	"monkey":[330.0,200.0,300.0,3.2,6.0],"fox":[460.0,320.0,420.0,3.0,6.0],"rat":[240.0,160.0,230.0,6.0,0.0],"heron":[380.0,250.0,170.0,2.2,0.0]}
## A runner is out of sight after this long, or sooner where its ground ends (seconds).
const RUN_SECONDS: float=1.5
const VANISH_SECONDS: float=.4
## The cat: how still he must stand beside it (px/s), for how long (s), how fast it comes (px/s),
## how near (px), and how often it purrs (s).
const CAT_CALM: float=12.0
const CAT_WAITS: float=.9
const CAT_SPEED: float=64.0
const CAT_NEAR: float=26.0
const CAT_PURRS: float=2.6
## A carp jumps this high and this far (px), for so long, and then stays under for a while (s).
const KOI_HIGH: float=74.0
const KOI_FAR: float=64.0
const KOI_SECONDS: float=.95
const KOI_RESTS: float=5.0
## Butterflies are painted white; these are their colours. Moths are brown.
const WINGS: Array[Color]=[Color("f7dc7a"),Color("f4a9c4"),Color("a9d4f2"),Color("ffffff")]
const MOTH:=Color("b99a74")
## Animals are heard at most this often (seconds), and never during a duel.
const QUIET_SECONDS: float=1.4
## How loud each of them is (dB); all others -20.
const VOLUMES: Dictionary={"purr":-14.0,"caw":-23.0,"chirp":-25.0,"croak":-24.0}
var quiet_left: float=2.0
## Now and then one of them calls, though nobody frightened it (seconds between two calls).
const CALLS: Dictionary={"sparrow":"chirp","crow":"caw","frog":"croak"}
const CALL_SECONDS: float=6.0
var call_left: float=3.0

func _ready() -> void:
	add_to_group("ambient_life")
	z_index=-1
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	air=Node2D.new()
	air.name="Air"
	air.z_index=3
	air.draw.connect(_draw_air)
	add_child(air)
	rng.seed=seed_value
	if data.is_empty(): return
	var view: String=data.get("view","open")
	# Nothing lives behind the mirror.
	if view=="mirror" or NightSky.COLOURS.has(view): return
	var interior: bool=view=="interior"
	match int(data.region):
		0:
			if not interior:
				_spawn_on_ground("sparrow",3,3)
				_spawn_in_air("firefly",12,280.0)
				_spawn_in_air("butterfly",4,110.0)
				_spawn_runner("deer",1)
				_spawn_runner("tanuki",1)
				_spawn_koi(2)
			else: _spawn_indoors()
		1:
			if not interior:
				_spawn_on_ground("crow",3)
				_spawn_in_air("butterfly",6,120.0)
				_spawn_runner("cat",1)
				_spawn_runner("monkey",2)
				_spawn_cranes()
			else: _spawn_indoors()
		2:
			_spawn_on_ground("frog",5)
			_spawn_in_air("firefly",16,240.0)
			_spawn_in_air("foxfire",4,300.0)
			_spawn_in_air("dragonfly",4,90.0)
			_spawn_heron()
			_spawn_koi(4)
		3:
			if not interior:
				_spawn_on_ground("hare",3)
				_spawn_on_ground("crow",2)
				_spawn_runner("fox",1)
		_:
			if view=="dawn":
				_spawn_on_ground("sparrow",3,3)
				_spawn_runner("cat",1)
				_spawn_cranes()
			else:
				_spawn_on_ground("crow",2 if not interior else 0)
				_spawn_embers(20)
				_spawn_runner("rat",3)

# --- Who lives where ------------------------------------------------------------------------------
func _floors() -> Array:
	# Wide platform tops make good perches; walls and thin ledges do not.
	return data.platforms.filter(func(r: Rect2) -> bool: return r.size.x>=110 and r.size.y>=20)

## `flock` of them sit together, `count` times.
func _spawn_on_ground(kind: String,count: int,flock: int=1) -> void:
	var floors: Array=_floors()
	if floors.is_empty(): return
	for i in count:
		var rect: Rect2=floors[rng.randi()%floors.size()]
		var middle: float=rng.randf_range(rect.position.x+24,rect.end.x-24)
		for k in flock:
			var at:=Vector2(clampf(middle+k*rng.randf_range(15,30)*(1.0 if k%2 else -1.0),rect.position.x+12,rect.end.x-12),rect.position.y)
			critters.append({"kind":kind,"at":at,"home":at,"start":at,"state":"idle","vel":Vector2.ZERO,"phase":rng.randf()*TAU,"facing":1.0 if rng.randf()<.5 else -1.0,"gone":false})

func _spawn_in_air(kind: String,count: int,band: float) -> void:
	var floors: Array=_floors()
	if floors.is_empty(): return
	for i in count:
		var rect: Rect2=floors[rng.randi()%floors.size()]
		var home:=Vector2(rng.randf_range(rect.position.x,rect.end.x),rect.position.y-rng.randf_range(30,band))
		critters.append({"kind":kind,"at":home,"home":home,"state":"idle","phase":rng.randf()*TAU,"rx":rng.randf_range(16,46),"ry":rng.randf_range(8,26),
			"sx":rng.randf_range(.4,1.1),"sy":rng.randf_range(.5,1.3),"facing":1.0,"gone":false})

func _spawn_embers(count: int) -> void:
	var floors: Array=_floors()
	if floors.is_empty(): return
	for i in count:
		var rect: Rect2=floors[rng.randi()%floors.size()]
		var home:=Vector2(rng.randf_range(rect.position.x,rect.end.x),rect.position.y)
		critters.append({"kind":"ember","at":home,"home":home,"phase":rng.randf()*3.0,"drift":rng.randf_range(-14,14),"gone":false})

## Under a roof: dust in the light, moths, a rat along the wall.
func _spawn_indoors() -> void:
	_spawn_in_air("mote",14,320.0)
	_spawn_in_air("moth",3,170.0)
	_spawn_runner("rat",1)

## Larger animals keep away from foes, traps, doors and the ends of the road, and never come into an
## arena.
func _spawn_runner(kind: String,count: int) -> void:
	if data.has("boss_id"): return
	var floors: Array=_floors().filter(func(r: Rect2) -> bool: return r.size.x>=300 and r.size.y>=60)
	for i in count:
		for attempt in 14:
			if floors.is_empty(): return
			var rect: Rect2=floors[rng.randi()%floors.size()]
			var at:=Vector2(rng.randf_range(rect.position.x+60,rect.end.x-60),rect.position.y)
			if not _peaceful(at): continue
			critters.append({"kind":kind,"at":at,"home":at,"start":at,"state":"idle","phase":rng.randf()*TAU,"facing":1.0 if rng.randf()<.5 else -1.0,"gone":false,"ran":0.0,"calm":0.0})
			break

func _peaceful(at: Vector2) -> bool:
	if at.x<430.0 or at.x>float(data.size.x)-260.0: return false
	for foe: Array in data.get("enemies",[]):
		if at.distance_to(foe[1])<260.0: return false
	for thing: Array in data.get("objects",[])+data.get("traps",[]):
		if at.distance_to(thing[1])<96.0: return false
	for points: Rect2 in data.get("spikes",[]):
		if points.grow(70.0).has_point(at): return false
	return not critters.any(func(c: Dictionary) -> bool: return RUNNERS.has(c.kind) and absf(c.at.x-at.x)<240.0)

## The gaps between two floors that have water at the bottom: [left edge, right edge].
func _waters() -> Array:
	if not data.has("water_y"): return []
	var edges: Array=[]
	var floors: Array=data.platforms.filter(func(r: Rect2) -> bool: return r.end.y>float(data.water_y))
	floors.sort_custom(func(a: Rect2,b: Rect2) -> bool: return a.position.x<b.position.x)
	for i in floors.size()-1:
		if floors[i+1].position.x-floors[i].end.x>=110.0: edges.append([floors[i].end.x,floors[i+1].position.x])
	return edges

func _spawn_koi(count: int) -> void:
	var waters: Array=_waters()
	if waters.is_empty(): return
	for i in count:
		var gap: Array=waters[rng.randi()%waters.size()]
		var at:=Vector2(rng.randf_range(gap[0]+20.0,gap[1]-20.0),float(data.water_y))
		critters.append({"kind":"koi","at":at,"home":at,"state":"idle","phase":rng.randf()*KOI_RESTS,"facing":1.0 if rng.randf()<.5 else -1.0,"gone":false,"wait":rng.randf()*KOI_RESTS,"jump":-1.0})

## A heron fishes at the edge of the water, looking out over it.
func _spawn_heron() -> void:
	if data.has("boss_id"): return
	for gap: Array in _waters():
		for side: float in [-1.0,1.0]:
			var x: float=gap[0]-24.0 if side<0 else gap[1]+24.0
			var tops: Array=data.platforms.filter(func(r: Rect2) -> bool: return x>r.position.x+10 and x<r.end.x-10 and r.size.x>=200)
			if tops.is_empty() or rng.randf()<.45: continue
			var at:=Vector2(x,tops[0].position.y)
			if not _peaceful(at): continue
			critters.append({"kind":"heron","at":at,"home":at,"start":at,"state":"idle","phase":rng.randf()*TAU,"facing":-side,"gone":false,"ran":0.0,"calm":0.0})
			return

## Cranes far off in the evening sky, and now and then one that passes nearer.
func _spawn_cranes() -> void:
	for k in 7: critters.append({"kind":"far_bird","at":Vector2.ZERO,"home":Vector2(-abs(k-3)*21.0,86.0+(k-3)*11.0+(9.0 if k%2 else 0.0)),"state":"idle","phase":k*.37,"facing":1.0,"gone":false})
	critters.append({"kind":"crane","at":Vector2.ZERO,"home":Vector2(0,150),"state":"idle","phase":rng.randf()*20.0,"facing":-1.0,"gone":false})

# --- What they do ---------------------------------------------------------------------------------
func _process(delta: float) -> void:
	age+=delta
	quiet_left=maxf(0.0,quiet_left-delta)
	var player=get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player) or player.get_parent()!=get_parent(): player=null
	var near: Vector2=player.position if player!=null else Vector2(-99999,-99999)
	seen=(get_canvas_transform().affine_inverse()*get_viewport_rect()).grow(90.0)
	for c in critters:
		if c.gone: continue
		match c.kind:
			"sparrow","crow": _bird(c,near,delta)
			"frog","hare":
				if c.state=="idle":
					if near.distance_to(c.at)<SHY_DISTANCE*.8: hop(c,signf(c.at.x-near.x) if c.at.x!=near.x else c.facing)
				elif move_hopper(c,delta):
					# Down again: on it goes while the ronin is close.
					if near.distance_to(c.at)<SHY_DISTANCE*.8: hop(c,c.facing)
					else: c.state="idle"
			"cat": _cat(c,player,delta)
			"deer","tanuki","monkey","fox","rat","heron": _runner(c,near,delta)
			"koi": _koi(c,delta)
			"firefly","mote","butterfly","moth","dragonfly":
				var speed: float=3.0 if c.kind=="butterfly" else 5.0 if c.kind=="moth" else 1.0
				var from: float=c.at.x
				# A dragonfly stands in the air, then darts to the next place.
				var clock: float=age if c.kind!="dragonfly" else floorf(age*.7+c.phase)*1.9+smoothstep(0.0,.16,fposmod(age*.7+c.phase,1.0))*1.9
				c.at=c.home+Vector2(sin(clock*c.sx*speed+c.phase)*c.rx*(2.0 if c.kind=="dragonfly" else 1.0),cos(clock*c.sy*speed+c.phase*1.3)*c.ry)
				if absf(c.at.x-from)>.05: c.facing=signf(c.at.x-from)
			"foxfire":
				c.at=c.home+Vector2(sin(age*.25+c.phase)*120,sin(age*.6+c.phase)*20)
			"ember":
				var t: float=fposmod(age*.35+c.phase,3.0)
				c.at=c.home+Vector2(sin(t*2+c.phase)*8+c.drift*t,-t*70)
			"far_bird": c.at=seen.position+Vector2(90,90)+Vector2(fposmod(age*17.0+500.0,2300.0)-260.0,sin(age*.8+c.phase)*3.0)+c.home
			"crane": c.at=seen.position+Vector2(90,90)+Vector2(1400.0-fposmod(age*74.0+c.phase*180.0,3600.0),sin(age*.9)*7.0)+c.home
	call_left-=delta
	if call_left<0.0:
		call_left=CALL_SECONDS*(.6+rng.randf())
		var callers: Array=critters.filter(func(c: Dictionary) -> bool: return CALLS.has(c.kind) and not c.gone and c.state=="idle" and seen.has_point(c.at))
		if not callers.is_empty(): voice(CALLS[callers[rng.randi()%callers.size()].kind],callers[0].at)
	queue_redraw()
	air.queue_redraw()

func _bird(c: Dictionary,near: Vector2,delta: float) -> void:
	if c.state!="idle":
		c.at+=c.vel*delta
		c.vel.y-=40*delta
		if c.at.y<-120 or c.at.x<-100 or c.at.x>data.size.x+100: c.gone=true
		return
	if c.has("scare"):
		c.scare-=delta
		if c.scare>0: return
	elif near.distance_to(c.at)>=SHY_DISTANCE: return
	# Startled: off it goes, away from the ronin and up, and the others after it.
	var away: float=signf(c.at.x-near.x) if c.at.x!=near.x else c.facing
	c.state="fly"
	c.facing=away
	c.vel=Vector2(away*rng.randf_range(150,220),-rng.randf_range(170,230))
	voice("caw" if c.kind=="crow" else "flutter",c.at)
	for other in critters:
		if other.kind==c.kind and other.state=="idle" and not other.has("scare") and other.at.distance_to(c.at)<FLOCK: other.scare=rng.randf()*HESITATE

## Looks up when he comes, then runs from him until it is out of sight.
func _runner(c: Dictionary,near: Vector2,delta: float) -> void:
	var how: Array=RUNNERS[c.kind]
	var far: float=near.distance_to(c.at)
	if c.state in ["idle","look"]:
		c.state="look" if far<how[0] else "idle"
		if c.state=="look" and c.kind!="heron" and c.at.x!=near.x: c.facing=signf(near.x-c.at.x)
		if far<how[1]:
			c.state="run"
			c.facing=signf(c.at.x-near.x) if c.at.x!=near.x else c.facing
			voice("flutter" if c.kind=="heron" else "rustle",c.at)
		return
	c.ran+=delta
	c.at.x+=c.facing*how[2]*delta
	if c.kind=="heron":
		c.at.y-=(40.0+90.0*c.ran)*delta
		if c.at.y<-80.0 or c.at.x<-80.0 or c.at.x>float(data.size.x)+80.0: c.gone=true
		return
	# Where the ground ends or rises, it is already between the trees.
	if c.ran<RUN_SECONDS and not (_lands(c.at.x+c.facing*30.0,c.home.y) and _open(c.at+Vector2(c.facing*40.0,-14.0))): c.ran=RUN_SECONDS
	if c.ran>RUN_SECONDS+VANISH_SECONDS: c.gone=true

## The cat sleeps, sits up when somebody comes, and walks over to whoever stands still beside it.
## A drawn sword sends it off like every other animal.
func _cat(c: Dictionary,player: Node2D,delta: float) -> void:
	if c.state=="run":
		_runner(c,Vector2(c.at.x-c.facing,c.at.y),delta)
		return
	var there: Vector2=player.position-c.at if player!=null else Vector2(99999,0)
	var how: Array=RUNNERS.cat
	if absf(there.x)<how[0] and absf(there.y)<80.0 and player.katana.active:
		c.state="run"
		c.facing=-signf(there.x) if there.x!=0 else c.facing
		return
	if absf(there.x)>how[0] or absf(there.y)>40.0:
		if c.state!="idle": c.calm=0.0
		c.state="idle"
		return
	c.calm=c.calm+delta if absf(player.velocity.x)<CAT_CALM else 0.0
	if absf(there.x)>1.0: c.facing=signf(there.x)
	if c.state=="purr":
		if absf(there.x)>CAT_NEAR*2.4: c.state="look"
		elif fposmod(age+c.phase,CAT_PURRS)<delta:
			voice("purr",c.at,true)
			_say(c.at+Vector2(0,-28),"purr")
	elif absf(there.x)<=CAT_NEAR: c.state="purr" if c.calm>CAT_WAITS*.5 else "look"
	elif c.calm>CAT_WAITS and _lands(c.at.x+c.facing*16.0,c.home.y):
		c.state="come"
		c.at.x+=c.facing*CAT_SPEED*delta
	else: c.state="look"

func _koi(c: Dictionary,delta: float) -> void:
	if c.jump<0.0:
		c.wait-=delta
		if c.wait>0.0: return
		c.jump=0.0
		if seen.has_point(c.home): voice("plop",c.home)
		return
	c.jump+=delta
	var t: float=c.jump/KOI_SECONDS
	c.at=c.home+Vector2((t-.5)*KOI_FAR*c.facing,-KOI_HIGH*4.0*t*(1.0-t))
	if t>1.6:
		c.jump=-1.0
		c.facing=-c.facing
		c.wait=KOI_RESTS*(.6+rng.randf())

## An animal is heard when it is on the screen, now and then, never while a guardian fights.
func voice(id: String,at: Vector2,close: bool=false) -> void:
	if (quiet_left>0.0 and not close) or not seen.has_point(at) or get_parent().get("encounter")==true: return
	quiet_left=QUIET_SECONDS
	Sound.play(id,VOLUMES.get(id,-20.0),.94+rng.randf()*.14)

func _say(at: Vector2,text: String) -> void:
	var fx=get_parent().get("fx")
	if fx!=null: fx.note(at,text,Color("f6d9c8"))

## True when an animal comes down on ground here: at this height, or up to `deeper` pixels below.
func _lands(x: float,y: float,deeper: float=0.0) -> bool:
	return data.platforms.any(func(r: Rect2) -> bool: return r.position.y>y-2.0 and r.position.y<y+deeper+2.0 and x>r.position.x+6 and x<r.end.x-6)

func _open(at: Vector2) -> bool:
	return not data.platforms.any(func(r: Rect2) -> bool: return r.has_point(at))

## Sends a hare or a frog off with a hop. A hare looks first: over a gap it takes a longer leap to
## the far side, off a ledge it jumps down to the ground, and when neither will do it turns back
## past the ronin. A frog jumps right in.
func hop(c: Dictionary,away: float) -> void:
	var hare: bool=c.kind=="hare"
	c.state="hop"
	c.facing=away
	c.vel=Vector2(away*(260 if hare else 150),-(260 if hare else 210))
	if not hare or c.at.x<20 or c.at.x>data.size.x-20 or _lands(c.at.x+c.vel.x*.578,c.home.y): return
	for reach: float in [190.0,230.0,270.0,310.0]:
		if _lands(c.at.x+away*reach,c.home.y):
			c.vel=Vector2(away*reach/.756,-340)
			return
	for reach: float in [150.0,230.0,310.0]:
		if _lands(c.at.x+away*reach,c.home.y,170.0):
			c.vel.x=away*reach/.72
			return
	c.facing=-away
	c.vel.x=-c.vel.x
	# Cornered on a small ledge: it hops on the spot.
	if not _lands(c.at.x+c.vel.x*.578,c.home.y): c.vel.x=0

## Carries a hop on. True at the moment the animal lands; one that finds no ground falls on, and a
## frog is gone with a plop when it meets the water.
func move_hopper(c: Dictionary,delta: float) -> bool:
	var before: float=c.at.y
	c.at+=c.vel*delta
	c.vel.y+=900*delta
	if c.vel.y>0:
		# The first ground it comes down on, whether that is where it started from or lower.
		for r: Rect2 in data.platforms:
			if before<=r.position.y and c.at.y>=r.position.y and c.at.x>r.position.x+2 and c.at.x<r.end.x-2:
				c.at.y=r.position.y
				c.home=c.at
				return true
	if c.at.y>float(data.get("water_y",data.size.y)) or c.at.x<-60 or c.at.x>data.size.x+60:
		c.gone=true
		if is_inside_tree(): voice("plop",c.at)
	return false

# --- How they look --------------------------------------------------------------------------------
func _draw() -> void:
	for c in critters:
		if c.gone or not LifeArt.PICTURES.has(c.kind) or c.kind in ["butterfly","moth","dragonfly","foxfire"]: continue
		if c.kind=="koi":
			_draw_koi(c)
			continue
		if not seen.has_point(c.at): continue
		var frame: int=LifeArt.habit(c.kind,age+c.phase*3.0)
		var at: Vector2=c.at
		var colour:=Color.WHITE
		match c.kind:
			"far_bird":
				frame=[0,1,2,1][int((age+c.phase)*4.0)%4]
				colour=Color(1,.94,.90,.62)
			"crane": frame=[0,1,2,1][int(age*3.2)%4]
			"frog","hare":
				if c.state=="hop": frame=2 if c.kind=="frog" or c.vel.y<60.0 else 3
			_:
				if c.state in ["fly","run","come"]:
					var strides: float=RUNNERS[c.kind][3] if RUNNERS.has(c.kind) else 6.0 if c.kind=="sparrow" else 3.0
					if c.state=="come": strides=2.2
					frame=LifeArt.moving(c.kind,age*strides+c.phase)
					if c.state=="run":
						at.y-=absf(sin((age*strides+c.phase)*PI))*RUNNERS[c.kind][4]
						colour.a=1.0-clampf((c.ran-RUN_SECONDS)/VANISH_SECONDS,0.0,1.0) if c.kind!="heron" else 1.0
				elif c.state in ["look","purr"]: frame=LifeArt.ALERT.get(c.kind,0)
		LifeArt.draw(self,c.kind,frame,at,c.facing,colour)

## The carp turns with its leap; drops fly where it leaves the water and where it comes back.
func _draw_koi(c: Dictionary) -> void:
	if c.jump<0.0 or not seen.has_point(c.home): return
	var t: float=c.jump/KOI_SECONDS
	if t<1.0:
		var way:=Vector2(KOI_FAR*c.facing,-KOI_HIGH*4.0*(1.0-2.0*t))
		draw_set_transform(c.at,way.angle() if c.facing>0 else way.angle()-PI)
		LifeArt.draw(self,"koi",int(c.jump*14.0)%2,Vector2(0,8),c.facing)
		draw_set_transform(Vector2.ZERO)
	for splash: float in [0.0,1.0]:
		var since: float=(t-splash)*KOI_SECONDS
		if since<0.0 or since>.55: continue
		var at: Vector2=c.home+Vector2((splash-.5)*KOI_FAR*c.facing,0)
		for k in 6:
			var side: float=(k-2.5)*22.0
			var drop: Vector2=at+Vector2(side*since,-(150.0-absf(side))*since+420.0*since*since)
			if drop.y<at.y: draw_rect(Rect2(drop.round(),Vector2(2,3)),Color(.86,.95,1,.8))
		draw_rect(Rect2(at.x-10.0-since*46.0,at.y,20.0+since*92.0,2),Color(.86,.95,1,.6*(1.0-since/.55)))

func _draw_air() -> void:
	for c in critters:
		if c.gone or not seen.has_point(c.at): continue
		var at: Vector2=c.at.round()
		match c.kind:
			"firefly":
				var blink: float=clampf(sin(age*2.3+c.phase*4)*1.6,0,1)
				if blink>0:
					air.draw_rect(Rect2(at-Vector2(4,4),Vector2(10,10)),Color(.85,1,.45,.10*blink))
					air.draw_rect(Rect2(at-Vector2(2,2),Vector2(6,6)),Color(.85,1,.45,.18*blink))
					air.draw_rect(Rect2(at,Vector2(2,2)),Color(.9,1,.55,blink))
			"mote": air.draw_rect(Rect2(at,Vector2(1,1)),Color(1,.95,.8,.5+.3*sin(age+c.phase)))
			"butterfly","moth":
				var flap: int=[0,1,2,1][int(age*(11.0 if c.kind=="moth" else 7.0)+c.phase*3.0)%4]
				LifeArt.draw(air,c.kind,flap,at,c.facing,MOTH if c.kind=="moth" else WINGS[int(c.phase*10)%WINGS.size()])
			"dragonfly": LifeArt.draw(air,"dragonfly",int(age*24.0+c.phase)%2,at,c.facing)
			"foxfire":
				var flick: float=.7+.3*sin(age*9+c.phase)
				air.draw_rect(Rect2(at-Vector2(8,14),Vector2(16,18)),Color(.4,1,.85,.05*flick))
				LifeArt.draw(air,"foxfire",[0,1,2,1][int(age*7.0+c.phase)%4],at,1.0,Color(1,1,1,.78*flick))
			"ember":
				var t: float=fposmod(age*.35+c.phase,3.0)
				air.draw_rect(Rect2(at,Vector2(2,2)),Color(1,.6-.15*t,.2,clampf(1.0-t/3.0,0,1)))
