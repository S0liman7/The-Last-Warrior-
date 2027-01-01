class_name LandPainter
extends PixelCanvas
## PixelCanvas for landscapes. What leaves one side of the picture comes in at the other, so a
## painted strip can be laid end to end along a whole road. Colours come in ramps: a short list
## from dark to light. Light always falls from the upper left.
var wrap_x: bool=true
var wrap_y: bool=false
var rng:=RandomNumberGenerator.new()
## The order in which the dots of a 4x4 dither appear (0..1).
const DITHER: Array[float]=[.03,.53,.16,.66,.78,.28,.91,.41,.22,.72,.09,.59,.97,.47,.84,.34]

func _init(width: int,height: int,seed_value: int=1) -> void:
	super(width,height)
	rng.seed=seed_value

func put(x: int,y: int,c: Color) -> void:
	if wrap_x: x=posmod(x,w)
	elif x<0 or x>=w: return
	if wrap_y: y=posmod(y,h)
	elif y<0 or y>=h: return
	if c.a>=1.0: img.set_pixel(x,y,c)
	elif c.a>0.0: img.set_pixel(x,y,img.get_pixel(x,y).blend(c))

func at(x: int,y: int) -> Color:
	return img.get_pixel(posmod(x,w),clampi(y,0,h-1) if not wrap_y else posmod(y,h))

func box(x: int,y: int,wide: int,high: int,c: Color) -> void:
	for yy in range(y,y+high):
		for xx in range(x,x+wide): put(xx,yy,c)

func dither(x: int,y: int) -> float:
	return DITHER[posmod(y,4)*4+posmod(x,4)]

## The colour of a ramp at brightness 0..1; between two colours the dots mix (`soft` 0: hard edges).
func tone(ramp: Array,bright: float,x: int,y: int,soft: float=.6) -> Color:
	var place: float=clampf(bright,0.0,.9999)*(ramp.size()-1)
	var step: int=int(place+.5+(dither(x,y)-.5)*soft)
	return ramp[clampi(step,0,ramp.size()-1)]

# --- Noise that fits its own tile ---------------------------------------------------------------------

static func chance(x: int,y: int,seed_value: int) -> float:
	# (A whole-number hash: the same on every machine.)
	var n: int=(x*374761393+y*668265263+seed_value*982451653)&0x7fffffff
	n=((n^(n>>13))*1274126177)&0x7fffffff
	return float((n^(n>>16))&0xffff)/65535.0

## Smooth noise 0..1 with `across` by `down` cells on the whole picture.
func noise(x: float,y: float,across: int,down: int,seed_value: int) -> float:
	var u: float=x/w*across
	var v: float=y/h*down
	var ix: int=int(floor(u))
	var iy: int=int(floor(v))
	var fx: float=u-ix
	var fy: float=v-iy
	fx=fx*fx*(3.0-2.0*fx)
	fy=fy*fy*(3.0-2.0*fy)
	var x0: int=posmod(ix,across)
	var x1: int=posmod(ix+1,across)
	var y0: int=posmod(iy,down) if wrap_y else iy
	var y1: int=posmod(iy+1,down) if wrap_y else iy+1
	return lerpf(lerpf(chance(x0,y0,seed_value),chance(x1,y0,seed_value),fx),lerpf(chance(x0,y1,seed_value),chance(x1,y1,seed_value),fx),fy)

func clouds_of(x: float,y: float,across: int,down: int,seed_value: int,octaves: int=3) -> float:
	var sum: float=0.0
	var weight: float=.5
	var whole: float=0.0
	for k in octaves:
		sum+=noise(x,y,across<<k,down<<k,seed_value+k*17)*weight
		whole+=weight
		weight*=.5
	return sum/whole

# --- Pieces of ground --------------------------------------------------------------------------------

## A stone: an uneven ellipse, lit from the upper left, with a dark foot. `rough` 0 turns it into a
## smooth, round thing (a jar, an animal, a helmet).
func stone(centre: Vector2,rx: float,ry: float,ramp: Array,shadow: Color=Color(0,0,0,0),rough: float=1.0) -> void:
	var seed_at: int=rng.randi()%9999
	for y in range(int(-ry)-1,int(ry)+2):
		for x in range(int(-rx)-1,int(rx)+2):
			var u: float=x/rx
			var v: float=y/ry
			var angle: float=atan2(v,u)
			var edge: float=lerpf(1.0,.86+.14*sin(angle*3.0+seed_at)+.08*sin(angle*5.0+seed_at*.7),rough)
			var far: float=sqrt(u*u+v*v)
			if far>edge:
				if shadow.a>0 and far<edge+.3 and v>.2: put(int(centre.x)+x,int(centre.y)+y,shadow)
				continue
			var bright: float=.5-.42*(u*.6+v*.9)+(chance(x+50,y+50,seed_at)-.5)*.16*rough
			if far>edge-.18 and v>0: bright-=.2
			put(int(centre.x)+x,int(centre.y)+y,tone(ramp,bright,x,y,.3))

func round_thing(centre: Vector2,rx: float,ry: float,ramp: Array) -> void: stone(centre,rx,ry,ramp,Color(0,0,0,0),0.0)

## A clod of earth: a few dots, light above and dark below.
func clod(x: int,y: int,wide: int,high: int,body: Color,light: Color,dark: Color) -> void:
	for yy in high:
		var inset: int=1 if yy==0 or yy==high-1 else 0
		for xx in range(inset,wide-inset): put(x+xx,y+yy,light if yy==0 else body)
	for xx in range(1,wide): put(x+xx,y+high,dark)

## A root (or a crack, or a vein): it wanders on from `from`, thinner and thinner, and may fork.
func root(from: Vector2,angle: float,length: int,thick: float,ramp: Array,wander: float=.35,forks: int=1) -> void:
	var place: Vector2=from
	var way: float=angle
	for k in length:
		way+=rng.randf_range(-wander,wander)
		way=lerp_angle(way,angle,.08)
		place+=Vector2.from_angle(way)
		var wide: float=maxf(1.0,thick*(1.0-float(k)/length))
		for t in range(int(-wide*.5),int(ceil(wide*.5))):
			var side: Vector2=Vector2.from_angle(way+PI/2)*t
			put(int(round(place.x+side.x)),int(round(place.y+side.y)),ramp[mini(ramp.size()-1,1+int((t+wide*.5)/wide*(ramp.size()-1)))])
		put(int(round(place.x)),int(round(place.y+wide*.5)),ramp[0])
		if forks>0 and k>length/4 and rng.randf()<2.2/length:
			root(place,way+rng.randf_range(.5,1.0)*(1 if rng.randf()<.5 else -1),int((length-k)*.7),wide*.7,ramp,wander,0)

## Cells like cracked rock or fitted stones: for every dot the number of its cell, how near it is to
## the crack, and where it lies in its cell. Calls `paint(x, y, cell, edge, place)`.
func cells(across: int,down: int,seed_value: int,uneven: float,paint: Callable) -> void:
	var cw: float=float(w)/across
	var ch: float=float(h)/down
	for y in h:
		for x in w:
			var cx: int=int(x/cw)
			var cy: int=int(y/ch)
			var first: float=1e9
			var second: float=1e9
			var cell: int=0
			var centre:=Vector2.ZERO
			for oy in range(-1,2):
				for ox in range(-1,2):
					var gx: int=posmod(cx+ox,across)
					var gy: int=posmod(cy+oy,down)
					var px: float=(cx+ox+.5+(chance(gx,gy,seed_value)-.5)*uneven)*cw
					var py: float=(cy+oy+.5+(chance(gx,gy,seed_value+7)-.5)*uneven)*ch
					var far: float=Vector2(px-x,py-y).length()
					if far<first:
						second=first
						first=far
						cell=gy*across+gx
						centre=Vector2(x-px,y-py)
					elif far<second: second=far
			paint.call(x,y,cell,second-first,centre)

# --- Pieces of a landscape -----------------------------------------------------------------------------

## A bush or the crown of a tree: a heap of leaves, lit from the upper left.
func tuft(centre: Vector2,rx: float,ry: float,ramp: Array) -> void:
	var seed_at: int=rng.randi()%9999
	for y in range(int(-ry)-1,int(ry)+2):
		for x in range(int(-rx)-1,int(rx)+2):
			var u: float=x/rx
			var v: float=y/ry
			if u*u+v*v>1.0-.35*chance(x,y,seed_at): continue
			var bright: float=.48-.4*(u*.5+v*.9)+(chance(x/2+90,y/2+90,seed_at)-.5)*.5
			put(int(centre.x)+x,int(centre.y)+y,tone(ramp,bright,x,y,.2))

## A cedar: tier upon tier of hanging branches, no two alike. `snow` lays white on them.
func cedar(x: float,foot: float,high: float,wide: float,ramp: Array,snow: Array=[]) -> void:
	var seed_at: int=rng.randi()%9999
	box(int(x)-1,int(foot-high*.16),2 if wide<18 else 3,int(high*.16)+1,ramp[0])
	var tier: float=maxf(3.0,high/11.0)
	for y in int(high*.92):
		var down: float=y/(high*.92)
		var row: int=int(y/tier)
		var step: float=fposmod(y,tier)/tier
		var lean: float=(chance(row,seed_at,3)-.5)*wide*.10*down
		var half: float=wide*.5*(.06+.94*pow(down,.85))*(.60+.40*step)*(.84+.3*chance(row,seed_at,5))
		for xx in range(int(-half)-1,int(half)+2):
			var u: float=xx/maxf(half,1.0)
			# The tips are ragged, and the sky shows between the tiers.
			if absf(u)>1.0-.42*chance(xx+60,y,seed_at): continue
			if step>.72 and absf(u)>.25 and chance((xx+60)/2,row,seed_at+9)<.34: continue
			var bright: float=.56-u*.36-step*.40+(chance(xx+60,y,seed_at+3)-.5)*.42
			var c: Color=tone(ramp,bright,xx,y,.3)
			if not snow.is_empty() and step<.14+.42*chance((xx+60)/3,row,seed_at+7) and chance((xx+60)/5,row,seed_at+8)>.2:
				c=snow[snow.size()-1] if u<.2 else snow[maxi(0,snow.size()-2)]
			put(int(x+lean)+xx,int(foot-high)+y,c)

## One stalk of bamboo with its joints and, towards the top, its leaves.
func bamboo(x: float,top: float,foot: float,thick: int,ramp: Array,leaves: Array,lean: float=0.0) -> void:
	var joint: float=rng.randf_range(9,15)
	var next: float=top+rng.randf_range(3,joint)
	for y in range(int(top),int(foot)):
		var bend: float=lean*pow(1.0-(y-top)/(foot-top),2.0)
		for k in thick:
			var c: Color=ramp[mini(ramp.size()-1,ramp.size()-1-k)] if k<thick-1 else ramp[0]
			if thick==1: c=ramp[1]
			put(int(x+bend)+k,y,c)
		if y>=next:
			for k in range(-1,thick+1): put(int(x+bend)+k,y,ramp[0])
			for k in thick: put(int(x+bend)+k,y+1,ramp[ramp.size()-1])
			# From a joint a twig with a few leaves.
			if not leaves.is_empty() and y<foot-(foot-top)*.35 and rng.randf()<.8:
				var side: float=-1.0 if rng.randf()<.5 else 1.0
				var twig:=Vector2(x+bend+(thick if side>0 else 0),y)
				for leaf in rng.randi_range(3,6):
					var hang: Vector2=twig+Vector2(side*(2+leaf*1.7),-3+leaf*1.2+rng.randf_range(-1,1))
					var long: int=rng.randi_range(4,7)
					for q in long: put(int(hang.x+side*q*.8),int(hang.y+q*.62),leaves[mini(leaves.size()-1,rng.randi()%leaves.size())])
			next=y+joint

## A roof with eaves that turn up and rows of tiles; `at` is the middle of its lower edge.
func roof(place_at: Vector2,wide: float,high: float,ramp: Array,curl: float=2.0) -> void:
	var px: int=int(place_at.x)
	var foot: int=int(place_at.y)
	var rows: float=maxf(4.0,wide/5.0)
	for y in int(high):
		var up: float=1.0-(y+.5)/high
		var half: float=wide*.5*(.42+.58*pow(1.0-up,1.7))
		for x in range(int(-half),int(half)+1):
			var u: float=x/maxf(half,1.0)
			var bright: float=.62-u*.22-(.26 if fposmod(u*rows,2.0)<.6 else 0.0)-(.2 if y==int(high)-1 else 0.0)
			put(px+x,foot-int(high)+y,tone(ramp,bright,x,y,.2))
	# The ridge beam, the shadow under the eaves, and their tips.
	var ridge: int=int(wide*.21)
	for x in range(-ridge-1,ridge+2): put(px+x,foot-int(high)-1,ramp[ramp.size()-1] if x<ridge*.4 else ramp[ramp.size()-2])
	for side in [-1,1]: put(px+side*(ridge+1),foot-int(high)-2,ramp[ramp.size()-1])
	for x in range(int(-wide*.5),int(wide*.5)+1): put(px+x,foot,ramp[0])
	for side in [-1,1]:
		for k in int(curl): put(px+side*(int(wide*.5)+k),foot-1-k,ramp[1])

## A farmhouse: wall, posts, window (lit when `light` is given) and roof.
func house(place_at: Vector2,wide: float,high: float,wall: Array,tiles: Array,light: Color=Color(0,0,0,0)) -> void:
	var left: int=int(place_at.x-wide*.5)
	var top: int=int(place_at.y-high)
	for y in int(high):
		for x in int(wide):
			var c: Color=tone(wall,.62-.3*x/wide,x,y,.2)
			if x==0 or x==int(wide)-1 or posmod(x,maxi(5,int(wide/4.0)))==0: c=wall[0]
			if y<2: c=wall[0]
			put(left+x,top+y,c)
	if light.a>0:
		var glass: int=maxi(2,int(wide*.16))
		for k in 2:
			var gx: int=left+int(wide*(.24+.42*k))
			box(gx,top+int(high*.35),glass,maxi(2,int(high*.35)),light if (k==0 or rng.randf()<.5) else wall[0])
	roof(Vector2(place_at.x,top+1),wide*1.36,high*.72,tiles)

## A temple hall on a stone foot: posts, plaster, doors with a lattice, and one or two roofs.
func hall(place_at: Vector2,wide: float,high: float,wall: Array,tiles: Array,light: Color=Color(0,0,0,0),roofs: int=1) -> void:
	var left: int=int(place_at.x-wide*.5)
	var foot: int=int(place_at.y)
	var foot_high: int=maxi(2,int(high*.16))
	box(left-3,foot-foot_high,int(wide)+6,foot_high,wall[1])
	box(left-3,foot-foot_high,int(wide)+6,1,wall[wall.size()-1])
	for k in foot_high: box(int(place_at.x)-5-k,foot-foot_high+k,10+k*2,1,wall[wall.size()-2])
	var top: int=foot-int(high)
	var bay: int=maxi(6,int(wide/7.0))
	for y in range(top,foot-foot_high):
		for x in int(wide):
			var in_bay: int=posmod(x,bay)
			var c: Color=tone(wall.slice(1),.72-.4*x/wide-(.3 if y-top<3 else 0.0),x,y,.2)
			if in_bay==0 or x==int(wide)-1: c=wall[0]
			elif y==top+int(high*.3): c=wall[0]
			elif light.a>0 and y>top+int(high*.34) and (x/bay)%2==1: c=light if in_bay%3!=0 and (y-top)%4!=0 else wall[0]
			put(left+x,y,c)
	roof(Vector2(place_at.x,top+1),wide*1.42,high*.62,tiles,3.0)
	if roofs>1:
		var up: int=top-int(high*.56)
		box(int(place_at.x-wide*.24),up-int(high*.2),int(wide*.48),int(high*.24),wall[1])
		for x in range(int(-wide*.22),int(wide*.22),5): box(int(place_at.x)+x,up-int(high*.2),1,int(high*.24),wall[0])
		roof(Vector2(place_at.x,up-int(high*.18)),wide*.84,high*.5,tiles,3.0)

## A pagoda: `storeys` roofs, each smaller than the one below, and a spire.
func pagoda(place_at: Vector2,storeys: int,wide: float,ramp: Array,tiles: Array,light: Color=Color(0,0,0,0)) -> void:
	var foot: float=place_at.y
	for k in storeys:
		var span: float=wide*(1.0-.12*k)
		var high: float=wide*.24
		for y in int(high):
			for x in range(int(-span*.3),int(span*.3)+1):
				put(int(place_at.x)+x,int(foot)-y,ramp[0] if absf(x)>=span*.3-1 or posmod(x,5)==2 else tone(ramp.slice(1),.7-x/span,x,y,.2))
		if light.a>0:
			for q in [-1,1]: box(int(place_at.x+q*span*.14)-1,int(foot-high*.7),maxi(1,int(span*.08)),maxi(2,int(high*.42)),light)
		roof(Vector2(place_at.x,foot-high+1),span,wide*.17,tiles,2.0)
		foot-=high+wide*.12
	for y in int(wide*.5): put(int(place_at.x),int(foot)-y+2,ramp[0])
	for y in range(3,int(wide*.4),3):
		for x in range(-1,2): put(int(place_at.x)+x,int(foot)-y,ramp[mini(2,ramp.size()-1)])

## A castle keep: a foot of great stones, white walls with windows, a gable in every other roof.
func keep(place_at: Vector2,storeys: int,wide: float,wall: Array,tiles: Array,stones: Array,light: Color=Color(0,0,0,0)) -> void:
	var px: int=int(place_at.x)
	var foot: float=place_at.y
	var base: int=int(wide*.24)
	for y in base:
		var half: float=wide*(.5+.09*pow(float(y)/base,1.6))
		for x in range(int(-half),int(half)+1):
			var stone_seed: float=chance((x+posmod((y/5)*7,9))/8,y/5,77)
			var c: Color=tone(stones,.3+.4*stone_seed-x/half*.16,x,y,.3)
			if y%5==0 or posmod(x+posmod((y/5)*7,9),8)==0: c=stones[0]
			put(px+x,int(foot)-base+y,c)
	foot-=base
	for k in storeys:
		var span: float=wide*(.94-.155*k)
		var high: float=wide*.155
		for y in int(high):
			for x in range(int(-span*.5),int(span*.5)+1):
				put(px+x,int(foot)-y,tone(wall,.72-x/span*.7-(.35 if y>high-3 else 0.0)-(.2 if y<2 else 0.0),x,y,.3))
		var windows: int=maxi(2,int(span/13.0))
		for q in windows:
			var wx: int=px+int(((q+.5)/windows-.5)*span*.88)
			box(wx-1,int(foot-high*.68),3,int(high*.42),light if light.a>0 and chance(q,k,int(place_at.x))>.35 else wall[0])
			box(wx,int(foot-high*.68),1,int(high*.42),wall[0])
		var eaves: float=foot-high+1
		roof(Vector2(px,eaves),span*1.24,wide*.105,tiles,3.0)
		if k%2==0 and k<storeys-1:
			# A gable over the middle windows.
			var g: int=int(span*.17)
			for y in g:
				for x in range(-y,y+1): put(px+x,int(eaves)-g+y,tiles[tiles.size()-1] if absi(x)>=y-1 else wall[1+(x+y)%2] if y>3 else tiles[1])
		foot-=high+wide*.075
	for side in [-1,1]:
		for q in 3: put(px+side*(int(wide*.09)+q),int(foot)-3-q,tiles[tiles.size()-1])

func torii(place_at: Vector2,high: float,ramp: Array,cap: Color) -> void:
	var wide: float=high*.86
	var thick: int=maxi(1,int(high*.08))
	for side in [-1,1]:
		for y in int(high):
			for k in thick: put(int(place_at.x+side*wide*.36)+k,int(place_at.y)-y,ramp[mini(ramp.size()-1,ramp.size()-1-k)])
	box(int(place_at.x-wide*.42),int(place_at.y-high*.8),int(wide*.84)+thick,thick,ramp[1])
	box(int(place_at.x-wide*.5),int(place_at.y-high),int(wide)+thick,thick+1,ramp[ramp.size()-1])
	box(int(place_at.x-wide*.56),int(place_at.y-high)-thick,int(wide*1.12)+thick,thick,cap)

## A stone lantern; `light` burns in it.
func stone_lantern(place_at: Vector2,high: float,ramp: Array,light: Color) -> void:
	var x: int=int(place_at.x)
	var foot: int=int(place_at.y)
	var part: float=high/10.0
	box(x-int(part*2),foot-int(part),int(part*4)+1,int(part)+1,ramp[1])
	box(x-int(part*.7),foot-int(part*6),int(part*1.4)+1,int(part*5),ramp[2])
	box(x-int(part*1.8),foot-int(part*6.6),int(part*3.6)+1,maxi(1,int(part)),ramp[1])
	box(x-int(part*1.3),foot-int(part*8.2),int(part*2.6)+1,maxi(2,int(part*1.8)),light)
	for k in maxi(2,int(part*1.6)): box(x-int(part*2.4)+k,foot-int(part*8.2)-k-1,int(part*4.8)+1-k*2,1,ramp[ramp.size()-1] if k==0 else ramp[2])

## A tree with an open crown: a bent trunk, boughs, and many small heaps of leaves. `crown` is a ramp.
func broad_tree(x: float,foot: float,high: float,wide: float,trunk: Array,crown: Array,heaps: int=20) -> void:
	var fork:=Vector2(x+rng.randf_range(-.08,.08)*high,foot-high*.42)
	var knee:=Vector2(lerpf(x,fork.x,.5)+rng.randf_range(-.04,.04)*high,foot-high*.2)
	var thick: float=maxf(1.0,high*.030)
	for part: Array in [[Vector2(x,foot),knee,1.7,1.25],[knee,fork,1.25,1.0]]:
		stroke(part[0],part[1],thick*part[2],thick*part[3],trunk[1])
		line(part[0]+Vector2(-thick,0),part[1]+Vector2(-thick*.8,0),trunk[trunk.size()-1])
	for side in [-1,1]: stroke(Vector2(x,foot-thick),Vector2(x+side*thick*3.4,foot+1),thick,.6,trunk[1])
	# Four boughs; every twig grows from the nearest of them.
	var boughs: Array[Vector2]=[]
	for angle: float in [-2.72,-2.0,-1.2,-.46]:
		var bough: Vector2=fork+Vector2(cos(angle)*wide*.25,sin(angle)*high*.25)
		stroke(fork,bough,thick*.8,thick*.4,trunk[1])
		boughs.append(bough)
	var tips: Array[Vector2]=[]
	for k in heaps:
		var angle: float=lerpf(-PI*.98,-PI*.02,(k+rng.randf())/heaps)
		var reach: float=sqrt(rng.randf_range(.18,1.0))
		var tip: Vector2=fork+Vector2(cos(angle)*wide*.44*reach,sin(angle)*high*.44*reach-high*.06)
		tips.append(tip)
		var nearest: Vector2=fork
		for bough in boughs: if bough.distance_to(tip)<nearest.distance_to(tip): nearest=bough
		line(nearest,tip,trunk[1])
	tips.sort_custom(func(a: Vector2,b: Vector2) -> bool: return a.y<b.y)
	for tip in tips:
		for q in 3: tuft(tip+Vector2(rng.randf_range(-1,1)*wide*.08,rng.randf_range(-1,1)*high*.04),wide*rng.randf_range(.055,.105),high*rng.randf_range(.035,.065),crown)

## A willow: boughs that rise and bend, and twigs that hang from them like rain.
func willow(x: float,foot: float,high: float,wide: float,trunk: Array,leaves: Array) -> void:
	var head:=Vector2(x+rng.randf_range(-.06,.06)*high,foot-high*.60)
	var knee:=Vector2(x+rng.randf_range(-.07,.07)*high,foot-high*.3)
	var thick: float=maxf(1.0,high*.030)
	stroke(Vector2(x,foot),knee,thick*1.5,thick*1.1,trunk[1])
	stroke(knee,head,thick*1.1,thick*.8,trunk[1])
	line(Vector2(x-thick,foot),knee+Vector2(-thick,0),trunk[trunk.size()-1])
	line(knee+Vector2(-thick,0),head+Vector2(-thick*.7,0),trunk[trunk.size()-1])
	var boughs: int=maxi(5,int(wide/16.0))
	for k in boughs:
		var u: float=clampf((k+.5)/boughs*2.0-1.0+rng.randf_range(-.12,.12),-1,1)
		var tip:=Vector2(head.x+u*wide*.5,head.y-high*rng.randf_range(.10,.30)*(1.0-u*u*.8))
		var steps: int=int(head.distance_to(tip))+2
		for q in steps:
			var t: float=float(q)/steps
			var at_bough: Vector2=head.lerp(tip,t)+Vector2(0,-high*.13*sin(PI*minf(1.0,t*1.15)))
			dot(at_bough,trunk[1])
			if thick>2.0 and t<.5: dot(at_bough+Vector2(0,1),trunk[1])
			if t<.22 or rng.randf()<.45: continue
			var long: int=int(high*rng.randf_range(.16,.50)*(.6+.5*t))
			var c: Color=leaves[rng.randi()%leaves.size()]
			for y in long:
				var fall: float=at_bough.x+u*4.0*sin(minf(1.0,y/18.0)*PI*.5)
				put(int(fall),int(at_bough.y)+y,c)
				if (y+q)%4==0: put(int(fall)+(1 if (y/4)%2 else -1),int(at_bough.y)+y,leaves[0])

## A bunch of pointed leaves, as bamboo has them at the end of a twig: they fan out and droop.
func spray(place_at: Vector2,side: float,count: int,long: float,leaves: Array) -> void:
	for k in count:
		var angle: float=lerpf(-.35,1.7,(k+rng.randf()*.7)/count)
		var way:=Vector2(cos(angle)*side,sin(angle))
		var reach: float=long*rng.randf_range(.7,1.1)
		var shade: int=clampi(int(leaves.size()*(1.0-(k+.5)/count)+rng.randf_range(-.6,.6)),0,leaves.size()-1)
		var from: Vector2=place_at+Vector2(side*k*.5,k*.3)
		for s in int(reach):
			var fat: int=int(sin(PI*minf(1.0,(s+1.0)/reach))*long*.11)
			var p: Vector2=from+way*s+Vector2(0,s*s*.018)
			for q in range(-fat,fat+1): dot(p+way.orthogonal()*q,leaves[shade] if q<=0 else leaves[maxi(0,shade-1)])

## Pillars of rock out of the mist, with trees on their heads.
func pillars(count: int,top: float,spread: float,wide: Vector2,ramp: Array,trees: Array) -> void:
	for k in count:
		var cx: float=(k+rng.randf_range(.15,.85))*w/count
		var half: float=rng.randf_range(wide.x,wide.y)
		var head: float=top+rng.randf()*spread
		var seed_at: int=rng.randi()%9999
		for y in range(int(head),h):
			var deep: float=y-head
			var reach: float=half*sqrt(minf(1.0,deep/(half*1.3)))*(1.0+deep*.0022)+(chance(y/3,seed_at,5)-.5)*2.4
			for x in range(int(-reach),int(reach)+1):
				var u: float=x/maxf(reach,1.0)
				# Upright cracks, and ledges where the light rests.
				var bright: float=.60-u*.44+(chance((x+int(sin(y*.09)*2.0)+90)/3,y/22,seed_at)-.5)*.34
				if chance(x/9+40,y/7,seed_at+3)>.86: bright+=.2
				put(int(cx)+x,y,tone(ramp,bright,x,y,.5))
		for q in int(half*1.1):
			var u: float=rng.randf_range(-1,1)
			tuft(Vector2(cx+u*half*.86,head+half*.5*u*u+rng.randf_range(-1,3)),rng.randf_range(2.5,4.5),rng.randf_range(2.0,3.4),trees)
		for q in int(half*.35):
			var y: float=head+half+rng.randf()*46.0
			tuft(Vector2(cx+half*(1.0 if rng.randf()<.5 else -1.0)*rng.randf_range(.7,1.0),y),rng.randf_range(2.0,3.6),rng.randf_range(1.4,2.4),trees)

## Below `from` the picture dissolves into a colour (mist, haze, smoke), dot by dot; at `to` it is gone.
## `everywhere` also fills what is still empty.
func dissolve(from: float,to: float,c: Color,everywhere: bool=false) -> void:
	for y in range(int(from),h):
		var share: float=clampf((y-from)/(to-from),0,1)
		for x in w:
			if (everywhere or img.get_pixel(x,y).a>0.0) and share>dither(x,y)*.98: img.set_pixel(x,y,c)

## Everything above the line `y` once more below it, upside down in dark, moving water.
func reflect(y: int,water: Array,strength: float=.42) -> void:
	for yy in range(y,h):
		var deep: int=yy-y
		var from: int=y-1-int(deep*1.15)
		for x in w:
			var bend: int=int(sin(yy*1.7)*.8+(noise(x,yy,24,maxi(4,h/5),91)-.5)*(2.0+deep*.12))
			var c: Color=tone(water,.56-float(deep)/(h-y)*.55,x,yy,.6)
			if from>=0:
				var mirrored: Color=img.get_pixel(posmod(x+bend,w),from)
				if mirrored.a>.5: c=c.lerp(mirrored,strength*(1.0-.5*float(deep)/(h-y)))
			if noise(x,yy,30,h/2,93)>.80 and deep>1: c=c.lerp(water[water.size()-1],.5)
			img.set_pixel(x,yy,c)

## A cloud: heaps of round puffs on a long flat foot, which runs out thin at both ends. `ramp` from
## its shadow to its light.
func cloud(place_at: Vector2,wide: float,high: float,ramp: Array,puffs: int=9,flat: float=.35) -> void:
	var balls: Array=[]
	var links: int=maxi(8,int(wide/maxf(2.0,high*.17)))
	for k in links:
		var u: float=(k+.5)/links*2.0-1.0
		var r: float=maxf(1.1,high*.28*sqrt(1.0-u*u)*rng.randf_range(.7,1.1))
		balls.append([Vector2(place_at.x+u*wide*.5,place_at.y-r*.6),r])
	for k in puffs:
		var u: float=(rng.randf()+rng.randf()+rng.randf())/1.5-1.0
		var r: float=high*.5*(1.0-absf(u)*.7)*rng.randf_range(.55,1.05)
		balls.append([Vector2(place_at.x+u*wide*.42,place_at.y-high*.1-r*rng.randf_range(.5,1.1)),r])
	var foot: float=place_at.y
	for y in range(int(foot-high*1.4),int(foot+high*flat*.4)+1):
		for x in range(int(place_at.x-wide*.5)-2,int(place_at.x+wide*.5)+3):
			var light: float=-1.0
			for ball in balls:
				var d: Vector2=(Vector2(x,y)-ball[0])/ball[1]
				if y>ball[0].y: d.y/=maxf(flat*2.0,.2)
				var inside: float=1.0-d.length_squared()
				if inside>0.0: light=maxf(light,.5-d.x*.34-d.y*.5+inside*.12)
			if light<0.0: continue
			put(x,y,tone(ramp,light,x,y,.75))

# --- Built things and what hangs on them -------------------------------------------------------------------

## A post or a beam of old wood: light on its left or its upper side, and grain along it.
func timber(x: int,y: int,wide: int,high: int,ramp: Array) -> void:
	var upright: bool=high>wide
	for yy in high:
		for xx in wide:
			var across: float=float(xx)/wide if upright else float(yy)/high
			var grain: float=chance((x+xx)/2,(y+yy)/13,31) if upright else chance((x+xx)/15,(y+yy)/2,31)
			put(x+xx,y+yy,tone(ramp,.92-across*.8+(grain-.5)*.28,x+xx,y+yy,.3))

## A house under a thatched roof: a veranda, paper doors with light behind them, logs on the ridge.
func thatched(at: Vector2,wide: int,high: int,wall: Array,straw: Array,light: Color) -> void:
	var left: int=int(at.x)-wide/2
	var deck: int=int(at.y)-7
	for q in 7: box(left-8+q*(wide+14)/6,deck,3,8,wall[0])
	timber(left-12,deck-3,wide+24,4,wall.slice(1))
	var top: int=deck-3-high
	var bay: int=wide/6
	for y in high:
		for x in wide:
			var place: int=x%bay
			var colour: Color=tone(wall.slice(1),.5-.2*x/wide-(.3 if y<4 else 0.0)+(chance(x/4,y/2,3)-.5)*.14,x,y,.3)
			if place<2 or x>wide-3 or y<2: colour=wall[0]
			elif x/bay>0 and x/bay<5 and y>6 and y<high-2:
				if place%6==1 or (y-6)%9==8: colour=light.darkened(.6)
				elif y>high-12: colour=wall[1]
				else: colour=tone([light.darkened(.36),light.darkened(.17),light,light.lightened(.35)],.92-absf(y-high*.5)/high*.9-absf(x-wide*.5)/wide*.6,x,y,.5)
			put(left+x,top+y,colour)
	# Layer upon layer of straw, ragged at the eaves.
	var rise: int=int(wide*.42)
	for y in rise:
		var half: float=wide*(.20+.42*pow(float(y)/rise,.86))
		for x in range(int(-half)-2,int(half)+3):
			var u: float=x/half
			if absf(u)>1.0-.05*chance(x+400,y/2,5): continue
			var strand: float=chance(x+400,(y+int(chance(x+400,1,6)*9))/9,7)
			put(int(at.x)+x,top+6-rise+y,tone(straw,.62-u*.32+(strand-.5)*.42-(.26 if y%13>10 else 0.0),x,y,.3))
	for x in range(-int(wide*.62),int(wide*.62)+1):
		for y in 4+int(chance(x+400,2,8)*4): put(int(at.x)+x,top+6+y,straw[0] if y>1 else straw[1])
	timber(int(at.x)-int(wide*.21),top+1-rise,int(wide*.42),6,wall)
	for q in 6:
		var x: float=at.x-wide*.19+q*wide*.076
		for side in [-1.0,1.0]: stroke(Vector2(x-3*side,top+9-rise),Vector2(x+3*side,top-4-rise),1.3,1.1,wall[3 if side>0 else 2])

func fence(from: int,to: int,foot: int,high: int,ramp: Array) -> void:
	for x in range(from,to,4):
		var up: int=high+int(chance(x,3,4)*5)
		box(x,foot-up,3,up,ramp[1])
		box(x,foot-up,1,up,ramp[3])
	for y: int in [foot-high+4,foot-high/2]:
		box(from-2,y,to-from+4,2,ramp[2])
		box(from-2,y,to-from+4,1,ramp[ramp.size()-1])

## A paper lantern on a rope; the game lets it glow.
func lantern(at: Vector2,size: float,body: Color=Color("ff8b3e")) -> void:
	for y in range(-int(size),int(size)+1):
		var half: float=size*.78*sqrt(maxf(0.0,1.0-pow(y/(size*1.25),2.0)))
		for x in range(int(-half),int(half)+1):
			var bright: float=1.0-absf(x/maxf(half,1.0)+.15)*.6-(.22 if posmod(y,3)==0 else 0.0)
			put(int(at.x)+x,int(at.y)+y,tone([body.darkened(.45),body.darkened(.15),body.lightened(.25),Color("fff0c0")],bright,x,y,.4))
	for y in [-int(size)-1,int(size)+1]: box(int(at.x-size*.4),int(at.y)+y,int(size*.8)+1,1,Color("120c10"))

## Lanterns on a rope that hangs through between two places.
func lanterns(from: Vector2,to: Vector2,sag: float,count: int,size: float,rope: Color) -> void:
	var steps: int=int(from.distance_to(to))
	for q in steps+1:
		var u: float=float(q)/steps
		dot(from.lerp(to,u)+Vector2(0,sin(u*PI)*sag),rope)
	for k in count:
		var u: float=(k+.5)/count
		lantern(from.lerp(to,u)+Vector2(0,sin(u*PI)*sag+size+2),size,Color("ff8b3e") if k%3 else Color("ff6a4a"))

## A dead tree; returns the ends of its boughs.
func bare_tree(x: float,foot: float,high: float,ramp: Array) -> Array[Vector2]:
	var ends: Array[Vector2]=[]
	var knot:=Vector2(x+rng.randf_range(-6,6),foot-high*.45)
	stroke(Vector2(x,foot),knot,high*.045,high*.032,ramp[1])
	line(Vector2(x-high*.03,foot),knot+Vector2(-high*.02,0),ramp[3])
	for k in 7:
		var way: float=lerpf(-PI*.92,-PI*.08,(k+rng.randf()*.7)/7.0)
		var elbow: Vector2=knot+Vector2(cos(way)*high*.26,sin(way)*high*.28)
		var tip: Vector2=elbow+Vector2(cos(way+.4)*high*.2,-high*rng.randf_range(.06,.24))
		stroke(knot,elbow,high*.022,high*.012,ramp[1])
		line(elbow,tip,ramp[1])
		ends.append(tip)
		for q in 3: line(elbow.lerp(tip,q*.3),elbow.lerp(tip,q*.3)+Vector2(rng.randf_range(-9,9),-rng.randf_range(3,10)),ramp[1])
	return ends

func crow(at: Vector2,side: float,colour: Color) -> void:
	poly([at+Vector2(-5*side,-1),at+Vector2(-1*side,-5),at+Vector2(3*side,-5),at+Vector2(2*side,0),at+Vector2(-2*side,1)],colour)
	disc(at+Vector2(3*side,-6),1.8,colour)
	line(at+Vector2(4*side,-6),at+Vector2(7*side,-5),colour)

## A rope of straw with paper lightning, as it hangs before a holy place.
func shimenawa(from: Vector2,to: Vector2,sag: float,thick: float,straw: Array) -> void:
	var steps: int=int(from.distance_to(to))
	for q in steps+1:
		var u: float=float(q)/steps
		var at: Vector2=from.lerp(to,u)+Vector2(0,sin(u*PI)*sag)
		var fat: float=thick*(.6+.4*sin(u*PI))
		for y in range(int(-fat),int(fat)+1): put(int(at.x),int(at.y)+y,straw[clampi(int(1.5+sin(q*.9+y*1.1)*1.6),0,straw.size()-1)])
	for k in 4:
		var at: Vector2=from.lerp(to,(k+.5)/4.0)+Vector2(0,sin((k+.5)/4.0*PI)*sag+thick)
		for q in 4: box(int(at.x)+(3 if q%2 else 0)-3,int(at.y)+q*4,5,5,Color("efe2ea") if q%2 else Color("c8b4c8"))

func stone_fox(at: Vector2,s: float,side: float,ramp: Array) -> void:
	var p: Callable=func(x: float,y: float) -> Vector2: return at+Vector2(x*side,y)*s
	for step: Array in [[13,6,0,1],[10,9,6,2]]:
		box(int(at.x-step[0]*s),int(at.y-(step[1]+step[2])*s),int(step[0]*2*s),int(step[1]*s)+1,ramp[step[3]])
		box(int(at.x-step[0]*s),int(at.y-(step[1]+step[2])*s),int(step[0]*2*s),1,ramp[4])
	stroke(p.call(-6,-17),p.call(-12,-31),2.6*s,4.2*s,ramp[2])
	stroke(p.call(-12,-31),p.call(-8,-46),4.2*s,.6*s,ramp[3])
	poly([p.call(-8,-15),p.call(-7,-25),p.call(-1,-36),p.call(5,-37),p.call(8,-27),p.call(8,-15)],ramp[2])
	stroke(p.call(-4,-19),p.call(-3,-23),4.2*s,3.4*s,ramp[3])
	poly([p.call(3,-15),p.call(4,-31),p.call(8,-29),p.call(8.6,-15)],ramp[4])
	poly([p.call(-1,-36),p.call(-1.5,-44),p.call(5,-46),p.call(14,-39),p.call(13,-37),p.call(5,-35)],ramp[3])
	poly([p.call(-1,-43),p.call(-2,-52),p.call(3,-45)],ramp[4])
	poly([p.call(2,-45),p.call(4,-53),p.call(6,-45)],ramp[2])
	line(p.call(5,-41),p.call(8,-40),ramp[0])
	poly([p.call(-1,-36),p.call(7,-34),p.call(6,-26),p.call(1,-28)],Color("a8303a"))
	line(p.call(-1,-36),p.call(7,-34),Color("d8664e"))

func drum(at: Vector2,r: float,wood: Array,skin: Array) -> void:
	for side in [-1,1]:
		stroke(at+Vector2(side*r*1.05,r*1.75),at+Vector2(side*r*.75,-r*.5),r*.13,r*.10,wood[1])
		line(at+Vector2(side*r*1.05-r*.1,r*1.75),at+Vector2(side*r*.75-r*.1,-r*.5),wood[4])
	stroke(at+Vector2(-r*1.2,r*1.25),at+Vector2(r*1.2,r*1.25),r*.1,r*.1,wood[2])
	disc(at,r*1.16,wood[1])
	disc(at+Vector2(-1,-1),r*1.12,wood[3])
	for q in 22: dot(at+Vector2.from_angle(TAU*q/22)*r*1.05,wood[4] if q>10 else wood[0])
	round_thing(at,r*.96,r*.96,skin)
	for q in 3:
		var turn: float=TAU*q/3.0-.6
		for t in 12: disc(at+Vector2.from_angle(turn+t*.15)*r*(.34+t*.022),r*.20*(1.0-t/13.0),Color("20182a"))

## The floor of a layer, with tufts along its edge.
func ground(foot: int,ramp: Array,tufts: int,wide: float=9.0,high: float=4.0) -> void:
	box(0,foot,w,h-foot,ramp[0])
	for k in tufts: tuft(Vector2((k+rng.randf())*w/tufts,foot+rng.randf_range(-2,4)),wide*rng.randf_range(.6,1.3),high*rng.randf_range(.6,1.3),ramp)

# --- Whole layers ----------------------------------------------------------------------------------------

## The height of a ridge at x (px from the top), for a range that joins its own beginning.
func ridge_line(x: float,top: float,high: float,peaks: int,seed_value: int,rough: float=.5) -> float:
	var sum: float=noise(x,0,peaks,1,seed_value)*.62+noise(x,0,peaks*2,1,seed_value+3)*.25*(rough*2.0)+noise(x,0,peaks*5,1,seed_value+9)*.13*(rough*2.0)
	return top+high*(1.0-sum)

## Mountains with lit and shaded faces. The faces follow the ridge: fine near the top, broad below.
## `cone` adds one great mountain: its x, the height of its top (px from above), and how wide it is.
var cone: Vector3=Vector3.ZERO

func _ridge(x: float,top: float,high: float,peaks: int,seed_value: int) -> float:
	var y: float=ridge_line(x,top,high,peaks,seed_value,.8)
	if cone.z<=0: return y
	var far: float=absf(wrapf(x-cone.x,-w*.5,w*.5))
	var slope: float=cone.y+(top+high-cone.y)*1.12*(1.0-exp(-maxf(0.0,far-cone.z*.06)/(cone.z*.42)))
	return minf(y,slope+(noise(x,0,w/7,1,seed_value+61)-.5)*3.0)

func mountains(top: float,high: float,peaks: int,seed_value: int,ramp: Array,snow: Array=[],snow_depth: float=0.0) -> void:
	for x in w:
		var ridge: float=_ridge(x,top,high,peaks,seed_value)
		var line: float=0.0
		for y in range(maxi(0,int(ridge)),h):
			var deep: float=y-ridge
			var reach: float=3.0+deep*.22
			var sway: float=(noise(x,y,peaks*7,maxi(4,h/14),seed_value+21)-.5)*(5.0+deep*.28)
			var slope: float=_ridge(x+sway+reach,top,high,peaks,seed_value)-_ridge(x+sway-reach,top,high,peaks,seed_value)
			var bright: float=.5-clampf(slope/reach*.42,-.42,.42)-deep/high*.1+(noise(x+y*.4,y,peaks*16,maxi(4,h/7),seed_value+41)-.5)*.22
			var c: Color=tone(ramp,bright,x,y,.5)
			if not snow.is_empty():
				# Snow lies above a height, deeper in the gullies.
				line=top+snow_depth*(.55+.9*noise(x,y,peaks*10,6,seed_value+33))
				if cone.z>0 and absf(wrapf(x-cone.x,-w*.5,w*.5))<cone.z*.6: line=maxf(line,cone.y+snow_depth*(.5+1.3*noise(x,y,w/9,5,seed_value+35)))
				if y<line: c=tone(snow,bright+.16,x,y,.4)
			if deep<1.0 and (snow.is_empty() or y>=line): c=ramp[ramp.size()-1]
			put(x,y,c)

## A hill covered with trees: rows of crowns from the back (at the ridge) to the front.
func wooded_hill(top: float,high: float,peaks: int,seed_value: int,ramp: Array,crown: float,rows: int,row_height: float) -> void:
	for x in w:
		for y in range(int(ridge_line(x,top,high,peaks,seed_value)),h): put(x,y,ramp[0])
	for row in rows:
		var x: float=0.0
		while x<w:
			var size: float=crown*(.75+.1*row)*rng.randf_range(.75,1.25)
			var y: float=ridge_line(x,top,high,peaks,seed_value)+row*row_height+rng.randf_range(-1,1)
			tuft(Vector2(x,y),size,size*.8,ramp)
			x+=size*rng.randf_range(1.0,1.5)
