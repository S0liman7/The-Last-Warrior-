extends Node2D
## Small life in the scenery, by region: sparrows and crows that take off when the ronin comes
## near, fireflies, butterflies, frogs that hop away into the water, foxfire drifting over the
## swamp, snow hares that leap the gaps, rising embers and dust motes. Decoration only: no
## collision, no damage. Nothing here ever lands on air: hops look for ground first.
## Placement is seeded by the room, so every visit looks the same.
var data: Dictionary
var seed_value: int=0
var age: float=0.0
var critters: Array[Dictionary]=[]
var rng:=RandomNumberGenerator.new()
## How close the ronin can come before animals flee.
const SHY_DISTANCE: float=150.0

func _ready() -> void:
	add_to_group("ambient_life")
	z_index=2
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	rng.seed=seed_value
	if data.is_empty(): return
	var view: String=data.get("view","open")
	var interior: bool=view=="interior"
	match int(data.region):
		0:
			if not interior:
				_spawn_on_ground("sparrow",5)
				_spawn_in_air("firefly",12,280.0)
			else: _spawn_in_air("mote",14,320.0)
		1:
			if not interior:
				_spawn_on_ground("crow",3)
				_spawn_in_air("butterfly",6,120.0)
			else: _spawn_in_air("mote",14,320.0)
		2:
			_spawn_on_ground("frog",5)
			_spawn_in_air("firefly",16,240.0)
			_spawn_in_air("foxfire",4,300.0)
		3:
			if not interior:
				_spawn_on_ground("hare",3)
				_spawn_on_ground("crow",2)
		_:
			if view=="dawn":
				_spawn_on_ground("sparrow",6)
			else:
				_spawn_on_ground("crow",2 if not interior else 0)
				_spawn_embers(20)

func _floors() -> Array:
	# Wide platform tops make good perches; walls and thin ledges do not.
	return data.platforms.filter(func(r: Rect2) -> bool: return r.size.x>=110 and r.size.y>=20)

func _spawn_on_ground(kind: String,count: int) -> void:
	var floors: Array=_floors()
	if floors.is_empty(): return
	for i in count:
		var rect: Rect2=floors[rng.randi()%floors.size()]
		var at:=Vector2(rng.randf_range(rect.position.x+24,rect.end.x-24),rect.position.y)
		critters.append({"kind":kind,"at":at,"home":at,"start":at,"state":"idle","vel":Vector2.ZERO,"phase":rng.randf()*TAU,"facing":1.0 if rng.randf()<.5 else -1.0,"gone":false})

func _spawn_in_air(kind: String,count: int,band: float) -> void:
	var floors: Array=_floors()
	if floors.is_empty(): return
	for i in count:
		var rect: Rect2=floors[rng.randi()%floors.size()]
		var home:=Vector2(rng.randf_range(rect.position.x,rect.end.x),rect.position.y-rng.randf_range(30,band))
		critters.append({"kind":kind,"at":home,"home":home,"state":"idle","phase":rng.randf()*TAU,"rx":rng.randf_range(16,46),"ry":rng.randf_range(8,26),
			"sx":rng.randf_range(.4,1.1),"sy":rng.randf_range(.5,1.3),"gone":false})

func _spawn_embers(count: int) -> void:
	var floors: Array=_floors()
	if floors.is_empty(): return
	for i in count:
		var rect: Rect2=floors[rng.randi()%floors.size()]
		var home:=Vector2(rng.randf_range(rect.position.x,rect.end.x),rect.position.y)
		critters.append({"kind":"ember","at":home,"home":home,"phase":rng.randf()*3.0,"drift":rng.randf_range(-14,14),"gone":false})

func _process(delta: float) -> void:
	age+=delta
	var player=get_tree().get_first_node_in_group("player")
	var near:=Vector2(-99999,-99999)
	if is_instance_valid(player) and player.get_parent()==get_parent(): near=player.position
	for c in critters:
		if c.gone: continue
		match c.kind:
			"sparrow","crow":
				if c.state=="idle":
					if near.distance_to(c.at)<SHY_DISTANCE:
						# Startled: off it goes, away from the ronin and up.
						c.state="fly"
						var away: float=signf(c.at.x-near.x) if c.at.x!=near.x else c.facing
						c.facing=away
						c.vel=Vector2(away*rng.randf_range(150,220),-rng.randf_range(170,230))
				else:
					c.at+=c.vel*delta
					c.vel.y-=40*delta
					if c.at.y<-120 or c.at.x<-100 or c.at.x>data.size.x+100: c.gone=true
			"frog","hare":
				if c.state=="idle":
					if near.distance_to(c.at)<SHY_DISTANCE*.8: hop(c,signf(c.at.x-near.x) if c.at.x!=near.x else c.facing)
				elif move_hopper(c,delta):
					# Down again: on it goes while the ronin is close.
					if near.distance_to(c.at)<SHY_DISTANCE*.8: hop(c,c.facing)
					else: c.state="idle"
			"firefly","mote","butterfly":
				var speed: float=3.0 if c.kind=="butterfly" else 1.0
				c.at=c.home+Vector2(sin(age*c.sx*speed+c.phase)*c.rx,cos(age*c.sy*speed+c.phase*1.3)*c.ry)
			"foxfire":
				c.at=c.home+Vector2(sin(age*.25+c.phase)*120,sin(age*.6+c.phase)*20)
			"ember":
				var t: float=fposmod(age*.35+c.phase,3.0)
				c.at=c.home+Vector2(sin(t*2+c.phase)*8+c.drift*t,-t*70)
	queue_redraw()

## True when an animal comes down on ground here: at this height, or up to `deeper` pixels below.
func _lands(x: float,y: float,deeper: float=0.0) -> bool:
	return data.platforms.any(func(r: Rect2) -> bool: return r.position.y>y-2.0 and r.position.y<y+deeper+2.0 and x>r.position.x+6 and x<r.end.x-6)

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
	if c.at.y>float(data.get("water_y",data.size.y)) or c.at.x<-60 or c.at.x>data.size.x+60: c.gone=true
	return false

func _draw() -> void:
	for c in critters:
		if c.gone: continue
		var at: Vector2=c.at.round()
		match c.kind:
			"sparrow":
				if c.state=="idle":
					var peck: float=1.0 if fmod(age*1.7+c.phase,2.0)<.25 else 0.0
					draw_rect(Rect2(at+Vector2(-3,-4+peck),Vector2(6,4)),Color("8a6a4a"))
					draw_rect(Rect2(at+Vector2(c.facing*2,-6+peck*2),Vector2(3,3)),Color("6a4e36"))
					draw_rect(Rect2(at+Vector2(-1,-1),Vector2(1,1)),Color("3a2a1a"))
				else: _wings(at,Color("7a5c40"),5.0)
			"crow":
				if c.state=="idle":
					draw_rect(Rect2(at+Vector2(-5,-7),Vector2(10,6)),Color("15141a"))
					draw_rect(Rect2(at+Vector2(c.facing*4-2,-10),Vector2(5,4)),Color("15141a"))
					draw_rect(Rect2(at+Vector2(c.facing*7,-9),Vector2(2,1)),Color("4a4a50"))
					draw_rect(Rect2(at+Vector2(-c.facing*7-1,-6),Vector2(4,2)),Color("15141a"))
				else: _wings(at,Color("15141a"),8.0)
			"firefly":
				var blink: float=clampf(sin(age*2.3+c.phase*4)*1.6,0,1)
				if blink>0:
					draw_circle(at,6,Color(.85,1,.45,.12*blink))
					draw_rect(Rect2(at,Vector2(2,2)),Color(.9,1,.55,blink))
			"mote":
				draw_rect(Rect2(at,Vector2(1,1)),Color(1,.95,.8,.5+.3*sin(age+c.phase)))
			"butterfly":
				var flap: float=absf(sin(age*14+c.phase))
				var colour: Color=Color("f2e08a") if int(c.phase*10)%2 else Color("f2a8c0")
				draw_rect(Rect2(at+Vector2(-3,-2*flap),Vector2(3,2+flap)),colour)
				draw_rect(Rect2(at+Vector2(1,-2*flap),Vector2(3,2+flap)),colour)
				draw_rect(Rect2(at+Vector2(0,-1),Vector2(1,3)),Color("3a2a1a"))
			"frog":
				draw_rect(Rect2(at+Vector2(-3,-4),Vector2(7,4)),Color("4e7a3a"))
				draw_rect(Rect2(at+Vector2(-3,-5),Vector2(2,2)),Color("6e9a4a"))
				draw_rect(Rect2(at+Vector2(2,-5),Vector2(2,2)),Color("6e9a4a"))
			"hare":
				var stretch: float=2.0 if c.state=="hop" else 0.0
				draw_rect(Rect2(at+Vector2(-4-stretch,-6),Vector2(9+stretch,6)),Color("eef2f6"))
				draw_rect(Rect2(at+Vector2(c.facing*3,-10),Vector2(2,5)),Color("eef2f6"))
				draw_rect(Rect2(at+Vector2(c.facing*4+1,-5),Vector2(1,1)),Color("2a2a30"))
			"foxfire":
				var flick: float=.7+.3*sin(age*9+c.phase)
				draw_circle(at,14,Color(.4,1,.85,.08*flick))
				draw_colored_polygon(PackedVector2Array([at+Vector2(-4,0),at+Vector2(0,-10*flick),at+Vector2(4,0),at+Vector2(0,3)]),Color(.55,1,.9,.75*flick))
				draw_rect(Rect2(at+Vector2(-1,-3),Vector2(2,3)),Color(.9,1,1,flick))
			"ember":
				var t: float=fposmod(age*.35+c.phase,3.0)
				draw_rect(Rect2(at,Vector2(2,2)),Color(1,.6-.15*t,.2,clampf(1.0-t/3.0,0,1)))

func _wings(at: Vector2,colour: Color,span: float) -> void:
	var flap: float=sin(age*22)*span*.6
	draw_line(at,at+Vector2(-span,-flap),colour,2)
	draw_line(at,at+Vector2(span,-flap),colour,2)
	draw_rect(Rect2(at+Vector2(-2,-1),Vector2(4,3)),colour)
