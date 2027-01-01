extends Node2D
## World-space scenery behind the actors: torii, stone lanterns, bamboo, bells, temple halls,
## stilt houses, lantern strings, pines, prayer flags, burning houses and more, placed by each
## room's "decor" list, plus water with ripples and lantern reflections. The pieces are painted
## (SceneryArt, art/scenery/); here they get their place, their light and the room's wind
## (`Room.air_at`). What hangs is given real posts, ropes or ledges, found with Scenery, so nothing
## floats. No collision, no damage.

## Pieces that only stand there, and the pictures each of them may be.
const STANDS: Dictionary={"torii":["torii"],"stone_lantern":["stone_lantern"],"cart":["cart"],"jizo":["jizo"],"moon_shrine":["moon_shrine"],"weapon_rack":["weapon_rack"],
	"shrine_hall":["shrine_hall"],"snow_rock":["snow_rock_a","snow_rock_b"],"castle_wall":["castle_wall"],"mushrooms":["mushrooms_a","mushrooms_b"],"fishing_net":["net"],
	"barrels":["barrels"],"anvil":["anvil"],"fallen_banner":["fallen_banner"],"graves":["graves","graves_b"],"taiko":["taiko"],"fox":["fox"],"great_buddha":["buddha"],"ice_arch":["ice_arch"]}
## Trees and reeds: their pictures, how far their heads give way to the wind (px for each px/s), and
## how much they shiver in still air (px).
const TREES: Dictionary={"pine":[["pine_a","pine_b","pine_c"],.062,1.6],"bamboo":[["bamboo_a","bamboo_b","bamboo_c"],.20,3.0],
	"reeds":[["reeds_a","reeds_b"],.10,3.4],"cherry_tree":[["cherry"],.035,1.6],"scarecrow":[["scarecrow"],.03,1.6]}
## Lamps and lit windows: where they shine in a piece, and how far (px).
const LIGHTS: Dictionary={"stone_lantern":[[Vector2(0,-54),40.0]],"moon_shrine":[[Vector2(0,-42),60.0]],"anvil":[[Vector2(-2,-64),40.0]],
	"shrine_hall":[[Vector2(-41,-72),64.0],[Vector2(1,-72),64.0],[Vector2(43,-72),64.0]],"minka":[[Vector2(54,-56),58.0],[Vector2(8,-36),52.0]],
	"pagoda":[[Vector2(0,-42),52.0],[Vector2(0,-134),46.0],[Vector2(0,-222),42.0]]}
const LAMP_LIGHT:=Color(1,.74,.36)
const MOON_LIGHT:=Color(.80,.86,1)
## Where the lamp of a lantern post hangs, from the foot of the post (px).
const POST_LAMP:=Vector2(28,-104)
const LAMP_HIGH: float=46.0
## Which picture of the strip each of the wishing tablets shows, and how wide one is, in dots.
const EMA_CELL: float=8.0
const EMA_HIGH: float=13.0
const FLAG_CELL:=Vector2(10,12)
var data: Dictionary
var seed_value: int=0
var age: float=0
var p: Dictionary
## Which land's look the pieces wear (SceneryArt.land_of).
var land: int=0
## Grounds and ledges looked up so far: a room never moves, so one look at each place is enough.
var known: Dictionary={}
## Whatever sways is redrawn as one batch per item instead of dozens of single shapes.
var batch:=DrawBatch.new(self)
## The part of the room on the screen.
var view:=Rect2()

func _ready() -> void:
	GroundArt.prepare(self)
	land=SceneryArt.land_of(data)

func _process(delta: float) -> void:
	age+=delta
	queue_redraw()

## The wind at a point of the scenery (px/s, negative blows to the left).
func _air(at: Vector2) -> float:
	var room=get_parent()
	return room.air_at(at) if room!=null and room.has_method("air_at") else 0.0

## The ground below a point (see Scenery.ground_below).
func _ground(at: Vector2,ground_only: bool=false) -> float:
	var place:=Vector3(at.x,at.y,1.0 if ground_only else 0.0)
	if not known.has(place): known[place]=Scenery.ground_below(data,at,ground_only)
	return known[place]

## The ledge above a point (see Scenery.ledge_above).
func _ledge(at: Vector2) -> Rect2:
	if not known.has(at): known[at]=Scenery.ledge_above(data,at)
	return known[at]

func _hash(i: int) -> float:
	return fposmod(sin(float(i*37+seed_value)*12.9898)*43758.5453,1.0)

func _draw() -> void:
	if data.is_empty(): return
	p=RoninWorld.palette_of(data.region,data.get("view","open"))
	view=get_global_transform_with_canvas().affine_inverse()*get_viewport_rect()
	_light_shafts()
	_supports()
	for item in data.get("decor",[]):
		# Only what the camera can see (the widest pieces reach 260 px to each side).
		if item[1].x<view.position.x-260.0 or item[1].x>view.end.x+260.0: continue
		_decor(item[0],item[1])
	if data.has("water_y"): _water(float(data.water_y))
	var main=get_parent().get_parent()
	var ending=main.get("ending_clock") if is_instance_valid(main) else null
	if ending is float and ending>=2:
		for i in 14:
			var x: float=fposmod(age*120+i*230,data.size.x)
			var y: float=200+(i%3)*70+sin(age+i)*8
			draw_rect(Rect2(x,y,3,2),Color("ffc6d9"))

## One of several pictures of a piece, the same one on every visit.
func _pick(pictures: Array,at: Vector2) -> String:
	return pictures[int(_hash(int(at.x)+int(at.y)*3)*pictures.size())]

func _decor(kind: String,at: Vector2) -> void:
	if STANDS.has(kind): SceneryArt.piece(self,_pick(STANDS[kind],at),at,land)
	elif TREES.has(kind):
		var tree: Array=TREES[kind]
		SceneryArt.bent(self,_pick(tree[0],at),at,land,clampf(_air(at+Vector2(0,-140))*tree[1],-46.0,46.0),tree[2],age)
		if kind=="cherry_tree": _petals(at)
	elif kind in Landmarks.DRAWN: Landmarks.draw(self,kind,at,data,land,age,_air(at+Vector2(0,-60)))
	else: _hanging(kind,at)
	for light: Array in LIGHTS.get(kind,[]):
		if kind=="pagoda" and land==SceneryArt.CASTLE: continue
		SceneryArt.glow(self,at+light[0],light[1],Color(LAMP_LIGHT if kind!="moon_shrine" else MOON_LIGHT,.24+.05*sin(age*2.6+at.x+light[0].y)))

## Petals that the great cherry tree lets go of.
func _petals(at: Vector2) -> void:
	var blow: float=_air(at)
	for k in 12:
		var fall: float=fposmod(age*.11+_hash(k+20),1.0)
		var from: Vector2=at+Vector2(-150+_hash(k)*300,-300+_hash(k+40)*150)
		var spot: Vector2=from.lerp(Vector2(from.x+40.0+blow*.8,at.y),fall)+Vector2(sin(age*1.7+k)*14.0,0)
		draw_rect(Rect2(spot.round(),Vector2(4,2) if int(age*3.0+k)%2 else Vector2(2,2)),Color("f9cfdc") if k%3 else Color("eba9c0"))

## Whatever hangs, floats or is hung between two posts.
func _hanging(kind: String,at: Vector2) -> void:
	match kind:
		"banner":
			SceneryArt.piece(self,"banner_pole",at+Vector2(14,0),land)
			SceneryArt.cloth(self,"banner_red" if land==SceneryArt.CASTLE else "banner_white",at+Vector2(2,-170),land,_air(at+Vector2(2,-166)),age)
		"bell":
			_bell_frame(at)
			draw_set_transform(at+Vector2(0,-42),sin(age*1.1+at.x)*.08+clampf(_air(at)*.0008,-.1,.1))
			SceneryArt.piece(self,"bell",Vector2(0,70),land)
			draw_set_transform(Vector2.ZERO)
		"stilt_house":
			var other: bool=_hash(int(at.x))>.5
			# Over water its stakes go down to the mud.
			if _ground(at)>at.y+4.0:
				for leg in 5: SceneryArt.post(self,at.x-68+leg*35,at.y-4,at.y+100,SceneryArt.PLAIN_POST,land,false)
			SceneryArt.piece(self,"stilt_house_b" if other else "stilt_house",at,land)
			SceneryArt.glow(self,at+Vector2(4 if other else -52,-114),64,Color(LAMP_LIGHT,.30+.05*sin(age*2.0+at.x)))
		"lantern_post":
			SceneryArt.piece(self,"lamp_post",at+Vector2(16,0),land)
			_paper_lantern(at+POST_LAMP,at.y+POST_LAMP.y)
		"lantern_string":
			var span: float=2.0*Scenery.POSTS.lantern_string
			_poles(at,Scenery.POSTS.lantern_string)
			var before: Vector2=at-Vector2(span*.5,0)
			for k in range(1,11):
				var t: float=k/10.0
				var next: Vector2=at+Vector2(-span*.5+span*t,sin(t*PI)*40)
				Landmarks.rope(self,before,next)
				before=next
			for k in range(1,10,2): _paper_lantern(at+Vector2(-span*.5+span*k/10.0,sin(k/10.0*PI)*40+4.0),at.y+sin(k/10.0*PI)*40)
		"prayer_flags":
			var span: float=2.0*Scenery.POSTS.prayer_flags
			_poles(at,Scenery.POSTS.prayer_flags)
			var blow: float=_air(at)
			var line:=PackedVector2Array()
			for k in 13: line.append(at+Vector2(-span*.5+span*k/12.0+blow*.04*sin(k*PI/12.0),sin(k*PI/12.0)*30))
			draw_polyline(line,Color("3a3a44"),2)
			for k in 12:
				# Each flag hangs from the string by its upper edge; the wind carries the lower one along.
				var push: float=clampf(blow/150.0,-.85,.85)+sin(age*(3.0+absf(blow)*.07)+k*1.3)*.16
				draw_set_transform_matrix(Transform2D(line[k].direction_to(line[k+1]),Vector2(push,1.0-absf(push)*.35),line[k].lerp(line[k+1],.5)))
				SceneryArt.part(self,"flags",Vector2(-FLAG_CELL.x,0),Rect2(Vector2(k%5*FLAG_CELL.x,0),FLAG_CELL),land)
			draw_set_transform(Vector2.ZERO)
		"icicles":
			# Along the whole underside of the ledge above them.
			var ledge: Rect2=_ledge(at)
			if ledge.has_area(): SceneryArt.part(self,"icicles",Vector2(ledge.position.x+2,ledge.end.y-2),Rect2(0,0,ledge.size.x/2.0-2.0,20),land)
		"web":
			# Anchor threads: up to a ledge or into the canopy, and down to the ground.
			for across: float in [-120.0,96.0,-84.0,90.0]:
				var end:=Vector2(at.x+across,-80)
				if across in [-120.0,96.0]:
					var ledge: Rect2=_ledge(Vector2(end.x,at.y))
					if ledge.has_area(): end.y=ledge.end.y
				else:
					end.y=_ground(Vector2(end.x,at.y))
					if end.y==INF: continue
				draw_line(at+at.direction_to(end)*48.0,end,Color(1,1,1,.26),1)
			SceneryArt.piece(self,"web",at+Vector2(0,56),land,Color(1,1,1,.8))
		"cocoon":
			# Its thread comes from the ledge above, or from the trees out of sight.
			var ledge: Rect2=_ledge(at)
			var sway: float=sin(age*.9+at.x)*3+_air(at)*.05
			draw_line(Vector2(at.x,ledge.end.y if ledge.has_area() else -80.0),at+Vector2(sway,-18),Color(1,1,1,.4),1)
			SceneryArt.piece(self,"cocoon",at+Vector2(sway,34),land)
		"ema_rack":
			SceneryArt.piece(self,"ema_rack",at,land)
			for row in 2:
				for k in 6:
					var swing: float=sin(age*1.6+k*1.7+row)*1.4+_air(at)*.05
					SceneryArt.part(self,"ema",at+Vector2(-48+k*16+swing,-78+row*26),Rect2(k*EMA_CELL,0,EMA_CELL,EMA_HIGH),land)
		"offering_box":
			# The bell rope hangs from the eaves of the hall behind it.
			SceneryArt.cloth(self,"bell_rope",at+Vector2(-14,-140),land,_air(at)*.4,age*.6)
			SceneryArt.piece(self,"offering_box",at,land)
		"lily_pads": SceneryArt.piece(self,"lilies",at+Vector2(0,14+sin(age*.8+at.x)),land)
		"boat": SceneryArt.piece(self,"boat",at+Vector2(0,12+sin(age*1.2+at.x)*2),land)
		"crates": SceneryArt.piece(self,"crates",at+Vector2(-20,0),land)
		"sunken_torii":
			SceneryArt.piece(self,"sunken_torii",at+Vector2(0,16),land)
			# Rings where its legs go under.
			for x: float in [-49.0,45.0]: draw_arc(at+Vector2(x,2),12+3*sin(age*1.6+x),PI*1.05,PI*1.95,12,Color(1,1,1,.3),2)
		"frozen_falls": _frozen_falls(at)

## Water frozen as it fell over the edge of the cliff beside it: longest at the rock.
func _frozen_falls(at: Vector2) -> void:
	var cliff: Rect2=Scenery.cliff_beside(data,at)
	if not cliff.has_area(): return
	var right: bool=absf(cliff.position.x-at.x)<absf(cliff.end.x-at.x)
	var edge: float=cliff.position.x if right else cliff.end.x
	for k in 6:
		var x: float=edge-(k+1)*18 if right else edge+k*18
		var top: float=snappedf(cliff.position.y+2+k*k*3.0+(k*(8.0+_hash(int(at.x)+k)*16.0)),2.0)
		SceneryArt.part(self,"icefall",Vector2(x,top),Rect2(k*8.0,k*23.0,9,(at.y-top)/2.0),land,Color(1,1,1,.94-k*.05))
		draw_rect(Rect2(x,top-2,18,4),Color(1,1,1,.95))
	if _ground(at)<INF: SceneryArt.piece(self,"ice_foot",Vector2(edge-54 if right else edge+54,at.y+2),land)

## What a temple bell hangs from: two posts and a small roof on the ledge below it, or ropes from
## the rafters indoors.
func _bell_frame(at: Vector2) -> void:
	var reach: float=Scenery.POSTS.bell
	for side: float in [-1.0,1.0]:
		var x: float=at.x+side*reach
		if data.get("view","open")=="interior":
			SceneryArt.part(self,"chain",Vector2(x-5,-80),Rect2(0,0,5,(at.y+34)/2.0),land,Color("c9a46a"))
			continue
		SceneryArt.post(self,x,at.y-48,minf(_ground(Vector2(x,at.y)),data.size.y),SceneryArt.PLAIN_POST,land)
	if data.get("view","open")!="interior": SceneryArt.piece(self,"bell_roof",at+Vector2(0,-38),land)
	else: draw_rect(Rect2(at+Vector2(-66,-46),Vector2(132,6)),Color("5a3e26"))

## The two poles that hold up a string of flags or lanterns, down to real ground.
func _poles(at: Vector2,reach: float) -> void:
	for side: float in [-1.0,1.0]:
		var x: float=at.x+side*reach
		SceneryArt.post(self,x,at.y-12,minf(_ground(Vector2(x,at.y),true),data.size.y),SceneryArt.PLAIN_POST,land)

## A ledge never hangs in the air. It stands on two posts, down to whatever is below it; where it
## meets a wall it rests on a bracket; between two banks of one height it is a rope bridge; and high
## up under a roof it hangs from chains.
func _legs_of(rect: Rect2) -> Array:
	var key: String="legs%s" % rect
	if not known.has(key):
		var legs: Array=[]
		var banks: int=0
		var hung: bool=false
		for side: float in [-1.0,1.0]:
			var edge: float=rect.position.x if side<0 else rect.end.x
			var x: float=edge-side*13.0
			var wall: bool=false
			for other: Rect2 in data.get("platforms",[]):
				if other==rect or other.size.y<Scenery.GROUND_DEPTH: continue
				if absf((other.end.x if side<0 else other.position.x)-edge)>6.0 or other.end.y<rect.end.y: continue
				if absf(other.position.y-rect.position.y)<6.0 and other.size.x>60: banks+=1
				if other.position.y<=rect.position.y+6.0: wall=true
			var foot: float=Scenery.footing_below(data,Vector2(x,rect.end.y+1.0))
			if foot==INF: foot=float(data.get("water_y",data.size.y))+16.0
			legs.append([x,"bracket" if wall else "post",foot,side])
			if not wall and data.get("view","open")=="interior" and foot-rect.end.y>300.0: hung=true
		# Under a roof a high ledge hangs from it, on both sides.
		if hung:
			for leg: Array in legs:
				if leg[1]=="post": leg[1]="chain"
		known[key]=[banks==2,legs]
	return known[key]

func _hold_up(rect: Rect2) -> void:
	var made: Array=_legs_of(rect)
	var wood: int=clampi(int(data.region),0,4)
	if made[0]:
		# A rope bridge: posts on both banks and two ropes for the hands.
		for x: float in [rect.position.x-4.0,rect.end.x+4.0]: SceneryArt.post(self,x,rect.position.y-46,rect.position.y+2,wood,land,false)
		for rope in 2:
			var before: Vector2=rect.position-Vector2(0,38 if rope==0 else 20)
			for k in range(1,9):
				var next:=Vector2(lerpf(rect.position.x,rect.end.x,k/8.0),rect.position.y-(38 if rope==0 else 20)+sin(k/8.0*PI)*(13 if rope==0 else 9))
				Landmarks.rope(self,before,next)
				before=next
		for k in range(1,int(rect.size.x/26.0)): draw_rect(Rect2(rect.position.x+k*26,rect.position.y-34+sin(k*26.0/rect.size.x*PI)*13,2,34),Color("a88c50"))
		return
	var feet: Array[float]=[]
	var dark: Color=BRACE[wood]*SceneryArt.TINT[land]
	for leg: Array in made[1]:
		var x: float=leg[0]
		match str(leg[1]):
			"bracket":
				var wall: float=x+leg[3]*13.0
				draw_line(Vector2(wall,rect.end.y+30),Vector2(wall-leg[3]*30,rect.end.y),dark,6)
				draw_line(Vector2(wall-leg[3]*2,rect.end.y+26),Vector2(wall-leg[3]*28,rect.end.y),dark.lightened(.22),2)
				SceneryArt.post(self,wall-leg[3]*4,rect.end.y,rect.end.y+36,wood,land,false)
			"chain": _chain(x,rect.position.y)
			_:
				feet.append(leg[2])
				if leg[2]-rect.end.y>=4: SceneryArt.post(self,x,rect.end.y,leg[2]+2.0,wood,land)
	if feet.size()==2 and minf(feet[0],feet[1])-rect.end.y>70:
		# Tall posts are tied together below the ledge.
		var y: float=rect.end.y+16
		draw_rect(Rect2(rect.position.x+9,y,rect.size.x-18,6),dark)
		draw_rect(Rect2(rect.position.x+9,y,rect.size.x-18,2),dark.lightened(.22))
		if rect.size.x<190:
			var low: float=minf(minf(feet[0],feet[1])-12,y+rect.size.x*.8)
			for side: Array in [[rect.position.x+13,rect.end.x-13],[rect.end.x-13,rect.position.x+13]]:
				draw_line(Vector2(side[0],y+6),Vector2(side[1],low),dark.darkened(.2),4)
				draw_line(Vector2(side[0],y+5),Vector2(side[1],low-1),dark.lightened(.10),2)

## The wood of the braces between two posts, by land.
const BRACE: Array[Color]=[Color("506b2a"),Color("5e1518"),Color("2c241b"),Color("454450"),Color("231512")]

func _chain(x: float,down_to: float) -> void:
	SceneryArt.part(self,"chain",Vector2(x-5,-80),Rect2(0,0,5,(down_to+80.0)/2.0),land,Color("8a868e") if data.region==4 else Color("a08a60"))

## A waist of clear ice, down to the ground.
func _ice_waist(x: float,wide: float,top: float,foot: float) -> void:
	var left:=PackedVector2Array()
	var right:=PackedVector2Array()
	var shine:=PackedVector2Array()
	var waist: Array[float]=[1.0,.66,.5,.62,1.2]
	for k in 5:
		var half: float=wide*.5*waist[k]
		var y: float=lerpf(top,foot,k/4.0)
		left.append(Vector2(x-half,y))
		right.append(Vector2(x+half,y))
		shine.append(Vector2(x-half*.45,y))
	batch.strip(left,right,Color(.72,.88,1,.7))
	batch.strip(shine,PackedVector2Array(Array(shine).map(func(v: Vector2) -> Vector2: return v+Vector2(3,0))),Color(1,1,1,.6))
	batch.draw(get_canvas_item())

## What a floor that gives way rests on: chains from the roof, stakes in the pit, a pillar of ice,
## or the lake it floats on. They stay when it falls.
func _hold_up_loose(rect: Rect2) -> void:
	if data.get("view","open")=="interior":
		for x: float in [rect.position.x+9.0,rect.end.x-9.0]: _chain(x,rect.position.y)
		return
	var water: float=float(data.get("water_y",INF))
	if water-rect.end.y<16.0: return
	var foot: float=Scenery.footing_below(data,Vector2(rect.get_center().x,rect.end.y+1.0))
	if foot==INF: foot=(water if water<INF else float(data.size.y))+16.0
	if data.region==3:
		_ice_waist(rect.get_center().x,rect.size.x*.55,rect.end.y-3,foot)
		return
	for x: float in [rect.position.x+16.0,rect.end.x-16.0]: SceneryArt.post(self,x,rect.end.y-2,foot,clampi(int(data.region),0,4),land)

## Walls that stop above the ground (the stilt walls of the village, the pillar of the ice chimney)
## stand on something the ronin can walk past: wooden stilts, or a waist of clear ice. Ledges stand
## on posts (see _hold_up).
func _supports() -> void:
	for rect: Rect2 in data.get("crumble",[]):
		if rect.end.x>view.position.x-60.0 and rect.position.x<view.end.x+60.0: _hold_up_loose(rect)
	for rect: Rect2 in data.get("platforms",[]):
		if rect.end.x<view.position.x-60.0 or rect.position.x>view.end.x+60.0: continue
		var thin: bool=rect.size.y<Scenery.GROUND_DEPTH
		if thin:
			_hold_up(rect)
			continue
		if rect.size.x>60 or rect.size.y<200 or data.get("inner",[]).has(rect): continue
		var wood: Color=BRACE[clampi(int(data.region),0,4)]*SceneryArt.TINT[land]
		if data.region==3:
			var foot: float=_ground(Vector2(rect.get_center().x,rect.end.y))
			if foot==INF or foot-rect.end.y<4: continue
			_ice_waist(rect.get_center().x,rect.size.x,rect.end.y-2,foot)
			continue
		var feet: Array[float]=[]
		var legs: Array[float]=[rect.position.x+7,rect.end.x-7]
		for x: float in legs:
			var foot: float=_ground(Vector2(x,rect.end.y))
			feet.append(foot if foot!=INF else float(data.get("water_y",data.size.y))+16.0)
			if feet[-1]-rect.end.y>=4: SceneryArt.post(self,x,rect.end.y,feet[-1]+2.0,clampi(int(data.region),0,4),land)
		if feet.min()-rect.end.y>30:
			draw_line(Vector2(legs[0],rect.end.y+6),Vector2(legs[1],feet[1]-10),wood,4)
			draw_line(Vector2(legs[1],rect.end.y+6),Vector2(legs[0],feet[0]-10),wood,4)

func _light_shafts() -> void:
	# Slanting shafts of light: sun through the bamboo and temple air, lamplight through halls.
	var interior: bool=data.get("view","open")=="interior"
	if not interior and int(data.region) not in [0,1] or data.get("view","open")=="mirror" or NightSky.COLOURS.has(data.get("view","open")): return
	var colour: Color=Color("fff4c2") if interior or data.region==1 else Color("eaffc8")
	# Down to the bottom of the room at the same slant, so that no shaft ends in the air over a pit.
	var floor_y: float=data.size.y
	var reach: float=(floor_y+60.0)/(float(data.get("exit_left_y",640.0))+100.0)
	var count: int=int(data.size.x/700.0)+1
	for i in count:
		var x: float=260+i*700+_hash(i+90)*220
		var lean: float=(180.0 if not interior else 90.0)*reach
		var width: float=60+_hash(i+40)*50
		var glow: float=.045+.025*sin(age*.5+i*1.9)
		draw_colored_polygon(PackedVector2Array([Vector2(x,-60),Vector2(x+width,-60),Vector2(x+width+lean,floor_y),Vector2(x+lean,floor_y)]),Color(colour,glow))
		draw_colored_polygon(PackedVector2Array([Vector2(x+width*.3,-60),Vector2(x+width*.6,-60),Vector2(x+width*.6+lean,floor_y),Vector2(x+width*.3+lean,floor_y)]),Color(colour,glow*.8))

## A paper lantern, on a cord from the arm or the string above it (`tied` is the cord's upper end).
func _paper_lantern(at: Vector2,tied: float) -> void:
	var pulse: float=.6+.25*sin(age*2.6+at.x*.05)
	var knot:=Vector2(at.x,tied)
	at.x+=sin(age*1.5+at.x)*1.6+_air(at)*.09
	draw_line(knot,at+Vector2(0,4),Color("2b1a12"),2)
	SceneryArt.glow(self,at+Vector2(0,LAMP_HIGH*.5),66,Color(1,.66,.30,.34*pulse))
	SceneryArt.piece(self,"lamp",at+Vector2(0,LAMP_HIGH),land if land!=SceneryArt.SWAMP else SceneryArt.BAMBOO,Color(1,1,1).lerp(Color(.92,.80,.72),1.0-pulse))

## How bright the painted water is in its middle: the land's colour is laid over greys.
const POND_GREY: float=.56
const POND:=Vector2(128,110)
const RIPPLES_HIGH: float=40.0

func _water(level: float) -> void:
	var width: float=data.size.x
	var deep: Color=Color("10213a") if data.region==2 else Color("1d3a4e")
	var tint:=Color(deep.r/POND_GREY,deep.g/POND_GREY,deep.b/POND_GREY)
	var from: float=clampf(view.position.x-20.0,0.0,width)
	var wide: float=clampf(view.end.x+20.0,0.0,width)-from
	from=snappedf(from,2.0)
	if wide<=0 or view.end.y<level: return
	draw_texture_rect_region(SceneryArt.ART.pond,Rect2(from,level,wide,POND.y*2.0),Rect2(from/2.0,0,wide/2.0,POND.y),tint)
	if data.size.y>level+POND.y*2.0: draw_rect(Rect2(from,level+POND.y*2.0,wide,data.size.y-level-POND.y*2.0),deep*Color(.42,.42,.42))
	draw_rect(Rect2(from,level,wide,2),Color(p.fog,.8))
	for k in 2:
		# Two sheets of ripples glide over each other.
		var drift: float=roundf(age*(5.0 if k==0 else -3.4)+from/2.0+k*47.0)
		draw_texture_rect_region(SceneryArt.ART.ripples,Rect2(from,level+4+k*14,wide,RIPPLES_HIGH*2.0),Rect2(drift,0,wide/2.0,RIPPLES_HIGH),Color(p.fog,.34-.12*k))
	# Lanterns and lit windows are mirrored as wavering streaks under the surface.
	for item in data.get("decor",[]):
		if item[0] in ["lantern_post","lantern_string","stilt_house","stone_lantern"]: _mirrored(item[1].x+(POST_LAMP.x if item[0]=="lantern_post" else 0.0),level,Color("ffb347"),.40)
	for spec in data.get("moving",[]):
		if spec.size()>5 and spec[5]=="lantern": _mirrored((spec[0].x+spec[1].x)*.5+spec[2].x*.5,level,Color("ff8b3e"),.34)

func _mirrored(x: float,level: float,light: Color,strength: float) -> void:
	if x<view.position.x-40.0 or x>view.end.x+40.0: return
	for k in 9:
		var half: float=12.0-k+sin(age*2.4+k*1.9+x)*2.0
		draw_rect(Rect2(snappedf(x-half+sin(age*3+k+x)*3,2.0),level+6+k*8,snappedf(half*2.0,2.0),2),Color(light,strength*(1.0-k/9.0)))
