extends SceneTree
## The brushes that all painters of scenery share: colours, stone, timber, tiles, thatch, paper, rope,
## and the three looks of a piece (as it is, under snow, burnt). A painter extends this script and
## fills `pictures`; run it with `-- --only=<beginning of a name>,…` to paint only a part.
const Painter:=preload("res://tools/land_painter.gd")

# Ramps, from dark to light.
const WOOD: Array[Color]=[Color("1f140e"),Color("36251a"),Color("523a28"),Color("6e5038"),Color("8c6a4a"),Color("b0906a")]
const PALE_WOOD: Array[Color]=[Color("3a2a1a"),Color("6b4e30"),Color("957148"),Color("b89464"),Color("d8bb8a"),Color("f0dcb2")]
const RED: Array[Color]=[Color("4a1218"),Color("7a1f20"),Color("a5302a"),Color("c84a38"),Color("e67c58")]
const STONE: Array[Color]=[Color("2f2d37"),Color("4a4852"),Color("67656f"),Color("85838b"),Color("a4a2a6"),Color("c6c4c2")]
const TILE: Array[Color]=[Color("15131d"),Color("23202e"),Color("343042"),Color("4a465a"),Color("6a667c")]
const STRAW: Array[Color]=[Color("3c2e18"),Color("614c28"),Color("856b3a"),Color("a88c50"),Color("cbb070"),Color("e6d29a")]
const PAPER: Array[Color]=[Color("a08c68"),Color("cbb88e"),Color("e6d8b4"),Color("f6eed4")]
const GOLD: Array[Color]=[Color("5a3c14"),Color("926a24"),Color("c99a3c"),Color("ecc868"),Color("fff0b0")]
const IRON: Array[Color]=[Color("14161c"),Color("262a34"),Color("3e4450"),Color("5e6672"),Color("8b949e")]
const LEAF: Array[Color]=[Color("1c3420"),Color("2f5230"),Color("4a7440"),Color("6d9850"),Color("9cc070")]
const PINE: Array[Color]=[Color("14261f"),Color("1f3a2c"),Color("2f523a"),Color("466e48"),Color("66905c")]
const MOSS: Array[Color]=[Color("34492a"),Color("4d6a36"),Color("6c8c46"),Color("90ae5c")]
const SNOW: Array[Color]=[Color("8ea6c2"),Color("b8cde0"),Color("dde9f4"),Color("f7fbff")]
const FIRE: Array[Color]=[Color("5e1c10"),Color("a83814"),Color("ff7a26"),Color("ffc06a")]
const DARK:=Color("120e14")
const LAMP:=Color("ffd48a")

## name: [width, height, painter, the other looks]
var pictures: Dictionary={}
var folder: String="res://art/scenery/"
var c: LandPainter
## The look that is being painted: "", "snow" or "burnt".
var look: String=""
## Set by a painter whose piece has a roof: snow falls straight down, what is under the roof stays dry.
var roofed: bool=false

func _initialize() -> void:
	var only: String=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): only=arg.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for id: String in pictures:
		if not only.is_empty() and not Array(only.split(",")).any(func(part: String) -> bool: return id.begins_with(part)): continue
		var plan: Array=pictures[id]
		for kind: String in [""]+plan[3]:
			look=kind
			c=Painter.new(plan[0],plan[1],id.hash()&0xffffff)
			c.wrap_x=false
			roofed=false
			plan[2].call()
			if look=="snow": _snowed()
			elif look=="burnt": _charred()
			c.img.save_png(folder+id+("_"+look if look!="" else "")+".png")
		print("SCENERY ",id," ",plan[0],"x",plan[1])
	quit()

# --- Helpers ----------------------------------------------------------------------------------------------

func _ramp(dark: String,light: String,steps: int=5) -> Array:
	var ramp: Array=[]
	for k in steps: ramp.append(Color(dark).lerp(Color(light),float(k)/(steps-1)))
	return ramp

func _filled(x: int,y: int) -> bool:
	return x>=0 and y>=0 and x<c.w and y<c.h and c.img.get_pixel(x,y).a>.5

## Snow on every edge that looks up: deep where it is wide and flat, a thin line where it slopes.
func _snowed() -> void:
	var was: Image=c.img.duplicate()
	# How far down each column lies open to the sky.
	var open_to: Array[int]=[]
	for x in c.w:
		var first: int=0
		while first<c.h and was.get_pixel(x,first).a<.5: first+=1
		open_to.append(first if roofed else c.h)
	var free: Callable=func(x: int,y: int) -> bool: return x<0 or x>=c.w or y<0 or was.get_pixel(x,y).a<.5 and y<=open_to[x]
	for y in range(1,c.h-2):
		var x: int=0
		while x<c.w:
			if free.call(x,y) or not free.call(x,y-1):
				x+=1
				continue
			var from: int=x
			while x<c.w and not free.call(x,y) and free.call(x,y-1): x+=1
			var run: int=x-from
			var deep: int=clampi(int(run/5.0),0,3)
			for q in run:
				var end: int=mini(q,run-1-q)
				var thick: int=mini(deep,end+1)
				if run<3:
					if c.chance(from+q,y,5)<.7: c.put(from+q,y,SNOW[2])
					continue
				for k in range(-mini(deep,mini(end,2)),thick+1): c.put(from+q,y+k,SNOW[3] if k<thick-1 else SNOW[2] if k<thick else SNOW[1])
				# Here and there it hangs over.
				if run>6 and c.chance(from+q,y,9)>.8: c.put(from+q,y+thick+1,SNOW[1])

## Black from the fire, and it still glows along the edges.
func _charred() -> void:
	var was: Image=c.img.duplicate()
	for y in c.h:
		for x in c.w:
			var colour: Color=was.get_pixel(x,y)
			if colour.a<.5: continue
			var grey: float=colour.get_luminance()
			var coal:=Color("150c0b").lerp(Color("6a4a40"),grey)
			colour=colour.lerp(coal,.62+.3*c.noise(x,y,maxi(3,c.w/9),maxi(3,c.h/9),7))
			var edge: bool=y==0 or was.get_pixel(x,y-1).a<.5
			var heat: float=c.noise(x,y,maxi(3,c.w/7),maxi(3,c.h/7),21)
			if edge and heat>.60: colour=FIRE[2] if heat>.74 else FIRE[1]
			elif heat>.76 and c.chance(x,y,3)>.72: colour=FIRE[1]
			c.img.set_pixel(x,y,colour)

## Moss on what looks up, more towards the right and the foot, where it stays damp.
func _mossy(amount: float,seed_value: int=3) -> void:
	if look=="burnt": return
	var was: Image=c.img.duplicate()
	for y in range(1,c.h):
		for x in c.w:
			if was.get_pixel(x,y).a<.5: continue
			var open: bool=was.get_pixel(x,y-1).a<.5
			var damp: float=c.noise(x,y,maxi(2,c.w/8),maxi(2,c.h/8),seed_value)+(.12 if y>c.h*.8 else 0.0)
			if open and damp>1.0-amount:
				for k in 1+int(c.chance(x,y,seed_value)*3): if _filled(x,y+k): c.put(x,y+k,MOSS[3-k])
			elif damp>1.08-amount*.6 and c.chance(x,y,seed_value+5)>.45: c.put(x,y,MOSS[1 if c.chance(x,y,seed_value+6)>.4 else 0])

## A dressed stone: its upper and left edges catch the light, a few dots are chipped off.
func _block(x: int,y: int,wide: int,high: int,ramp: Array=STONE,bright: float=.5) -> void:
	for yy in high:
		for xx in wide:
			if (xx==0 or xx==wide-1) and (yy==0 or yy==high-1) and wide>3 and high>3: continue
			var light: float=bright-.18*float(xx)/wide-.12*float(yy)/high+(c.chance(x+xx,y+yy,11)-.5)*.16
			if yy==0: light+=.26
			elif xx==0: light+=.16
			if yy==high-1 or xx==wide-1: light-=.26
			c.put(x+xx,y+yy,c.tone(ramp,light,x+xx,y+yy,.25))

## A round pillar or a post that tapers from `wide` at the foot to `top` at its head.
func _pillar(x: float,foot: int,high: int,wide: float,top: float,ramp: Array,lean: float=0.0,grain: float=.2) -> void:
	for y in high:
		var t: float=float(y)/high
		var half: float=lerpf(wide,top,t)*.5
		for xx in range(int(-half),int(ceil(half))):
			var u: float=(xx+.5)/half
			var strand: float=c.chance(xx+40,(foot-y)/11,17)
			c.put(int(x+lean*t)+xx,foot-1-y,c.tone(ramp,.62-u*.42-u*u*.12+(strand-.5)*grain,xx,y,.3))

## A tiled roof seen from the front: rows of tiles that run down to round ends along the eaves.
## `at` is the middle of the eaves, `top` the width of the ridge.
func _tiles(at: Vector2,wide: float,top: float,high: int,ramp: Array=TILE,curl: float=3.0) -> void:
	var foot: int=int(at.y)
	var middle: int=int(at.x)
	for y in high:
		var down: float=(y+.5)/high
		var half: float=lerpf(top,wide,pow(down,1.55))*.5
		for x in range(int(-half),int(half)+1):
			var u: float=x/half
			# Each run of tiles is a small half-pipe that fans out from the ridge.
			var run: float=fposmod(u*wide*.5/4.0,1.0)
			var bright: float=.50-u*.20+(.24 if run<.34 else -.20 if run>.78 else 0.0)-(.16 if posmod(y,4)==3 else 0.0)-(.2 if y>high-3 else 0.0)
			c.put(middle+x,foot-high+y,c.tone(ramp,bright,x,y,.25))
	if look=="snow": _roof_snow(at,wide,top,high,1.55)
	# The eaves: round ends of the tiles over a dark shadow, corners that rise.
	for x in range(int(-wide*.5),int(wide*.5)+1):
		var lift: int=int(pow(absf(x)/(wide*.5),6.0)*curl)
		c.put(middle+x,foot-lift,ramp[4] if posmod(x,4)<2 else ramp[1])
		c.put(middle+x,foot+1-lift,ramp[2] if posmod(x,4)<2 else ramp[0])
		if lift>0: for k in lift: c.put(middle+x,foot-lift-1-k/2,ramp[2])
	# The ridge, with its end tiles.
	for y in 3: c.box(middle-int(top*.5)-1,foot-high-2+y,int(top)+3,1,ramp[4-y])
	for side in [-1,1]: c.box(middle+side*(int(top*.5)+1)-1,foot-high-4,3,5,ramp[3 if side<0 else 2])

## A thatched roof: straw in layers, ragged at the eaves, logs over the ridge.
func _thatch(at: Vector2,wide: float,top: float,high: int,ramp: Array=STRAW) -> void:
	var middle: int=int(at.x)
	var foot: int=int(at.y)
	for y in high:
		var down: float=(y+.5)/high
		var half: float=lerpf(top,wide,pow(down,.92))*.5
		for x in range(int(-half)-1,int(half)+2):
			var u: float=x/half
			if absf(u)>1.0-.04*c.chance(x+300,y/2,5): continue
			var strand: float=c.chance(x+300,(y+int(c.chance(x+300,1,6)*7))/7,7)
			c.put(middle+x,foot-high+y,c.tone(ramp,.60-u*.26+(strand-.5)*.44-(.24 if y%9>6 else 0.0),x,y,.3))
	for x in range(int(-wide*.5),int(wide*.5)+1):
		for y in 3+int(c.chance(x+300,2,8)*3): c.put(middle+x,foot+y-1,ramp[0] if y>1 else ramp[1] if y>0 else ramp[2])
	if look=="snow": _roof_snow(at,wide,top,high,.92)

## A roof under snow: thick on the ridge, it has slid off here and there near the eaves.
func _roof_snow(at: Vector2,wide: float,top: float,high: int,bow: float) -> void:
	for y in high+1:
		var half: float=lerpf(top,wide,pow((y+.5)/high,bow))*.5
		for x in range(int(-half),int(half)+1):
			var edge: float=high*(.70+.42*c.noise(x+c.w*.5+at.x,at.y,maxi(4,int(wide/9.0)),1,41))
			if y>edge: continue
			var u: float=x/half
			var bright: float=.86-u*.30-(.42 if y>edge-2.0 else 0.0)+(c.noise(x+at.x,y+at.y,maxi(3,c.w/8),maxi(3,c.h/6),43)-.5)*.34
			c.put(int(at.x)+x,int(at.y)-high+y,c.tone(SNOW,bright,x,y,.5))

## Paper in a wooden lattice, lit from behind: `glow` 0 is dark paper, 1 a bright room.
func _paper(x: int,y: int,wide: int,high: int,glow: float=1.0,wood: Array=WOOD) -> void:
	var lit: Array=[Color("7a4a24"),Color("c98a44"),Color("f2bd6a"),Color("ffe2a0")] if glow>0 else [Color("4a4450"),Color("6a6470"),Color("8a8488"),Color("a8a29e")]
	for yy in high:
		for xx in wide:
			var bright: float=.9-absf(xx-wide*.5)/wide*.7-absf(yy-high*.45)/high*.7
			c.put(x+xx,y+yy,c.tone(lit,bright,xx,yy,.6))
	for xx in range(0,wide,maxi(4,wide/3)): c.box(x+xx,y,1,high,wood[1])
	for yy in range(0,high,5): c.box(x,y+yy,wide,1,wood[1])

## Paper streamers cut like lightning, as they hang from a holy rope.
func _streamer(x: int,y: int,long: int=4) -> void:
	for q in long: c.box(x+(1 if q%2 else 0),y+q*2,2,2,PAPER[3] if q%2 else PAPER[2])

func _rope(from: Vector2,to: Vector2,sag: float,thick: int=2) -> void:
	var steps: int=int(from.distance_to(to))
	for q in steps+1:
		var u: float=float(q)/steps
		var at: Vector2=from.lerp(to,u)+Vector2(0,sin(u*PI)*sag)
		for y in thick: c.put(int(at.x),int(at.y)+y,STRAW[clampi(2+int((q+y)%3),0,5)] if y<thick-1 or thick==1 else STRAW[1])

func _wheel(at: Vector2,r: float,ramp: Array,spokes: int) -> void:
	for y in range(int(-r)-1,int(r)+2):
		for x in range(int(-r)-1,int(r)+2):
			var far: float=Vector2(x+.5,y+.5).length()
			if far<=r and far>r-2.2: c.put(int(at.x)+x,int(at.y)+y,c.tone(ramp,.6-(x*.5+y*.7)/r*.4,x,y,.3))
			elif far<=r-2.2 and far>r-3.0: c.put(int(at.x)+x,int(at.y)+y,ramp[0])
	for k in spokes:
		var way:=Vector2.from_angle(k*TAU/spokes+.2)
		c.line(at,at+way*(r-2),ramp[3 if way.y<0 else 2])
	c.disc(at,2.2,ramp[1])
	c.disc(at,1.2,ramp[4])

## A cask with hoops of twisted bamboo and the mark of its brewer.
func _barrel(x: int,foot: int,wide: int,high: int,mark: bool=false) -> void:
	for y in high:
		var bulge: float=wide*.5+sin(float(y)/high*PI)*.9
		for xx in range(int(-bulge),int(ceil(bulge))):
			var u: float=(xx+.5)/bulge
			var stave: bool=posmod(xx+20,4)==0
			var bright: float=.66-u*.40-(.16 if stave else 0.0)+(c.chance(xx+20,y/6,9)-.5)*.14
			var hoop: bool=y==2 or y==3 or y==high-4 or y==high-3
			c.put(x+xx,foot-high+y,c.tone(STRAW if hoop else PALE_WOOD.slice(0,5),bright+(.08 if hoop else 0.0),xx,y,.3))
	c.box(x-wide/2,foot-high,wide,1,PALE_WOOD[4])
	c.box(x-wide/2,foot-1,wide,1,WOOD[0])
	if mark:
		c.box(x-4,foot-high+5,8,6,PAPER[2])
		c.box(x-4,foot-high+5,8,1,PAPER[3])
		for row: Array in [[-2,6,4],[-1,7,1],[1,7,1],[-3,8,6],[0,9,1]]: c.box(x+row[0],foot-high+row[1],row[2],1,RED[1])
