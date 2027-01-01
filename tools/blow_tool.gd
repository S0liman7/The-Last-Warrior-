extends SceneTree
## The brushes behind everything that is thrown, called down or let rise in a fight. One painted dot is
## one pixel, the light comes from the upper left, and every solid thing has a dark outline. Each picture
## is a strip of cells of one size, written to res://art/blows/. What flies lies around the middle of its
## cell; what stands on the ground stands on the last row. scripts/blow_art.gd shows them in the game.
##   godot --headless --path . --script res://tools/generate_missile_art.gd [-- --only=boulder,skull]
##   godot --headless --path . --script res://tools/generate_force_art.gd [-- --only=wave,bolt]
const Canvas:=preload("res://tools/pixel_canvas.gd")
const EDGE:=Color("15121a")
const WHITE:=Color.WHITE
const STEEL: Array[Color]=[Color("2b2f3a"),Color("4d5464"),Color("818b9c"),Color("bcc5d2"),Color("f0f5fa")]
const GOLD: Array[Color]=[Color("7a5218"),Color("c08a2c"),Color("eec45c"),Color("ffe79a"),Color("fffbe4")]
const IRON: Array[Color]=[Color("17181e"),Color("2b2e38"),Color("454a57"),Color("69707e"),Color("98a1ad")]
const BRONZE: Array[Color]=[Color("2e2616"),Color("51442a"),Color("7c6b3e"),Color("a8955a"),Color("d8c98c")]
const BRASS: Array[Color]=[Color("5a3a1a"),Color("8f6430"),Color("c8924a"),Color("ecc27c"),Color("fff0c0")]
const ROCK: Array[Color]=[Color("262d39"),Color("3d4757"),Color("5a6779"),Color("7e8c9e"),Color("aebccb")]
const STONE: Array[Color]=[Color("2f2c34"),Color("4b4750"),Color("6a666f"),Color("8b8790"),Color("b3b0b4")]
const SOIL: Array[Color]=[Color("2a1d14"),Color("453020"),Color("65482f"),Color("876446")]
const WOOD: Array[Color]=[Color("22140d"),Color("3c2718"),Color("5c3f28"),Color("7e5a3a"),Color("a57e55")]
const SNOW: Array[Color]=[Color("8ea6c2"),Color("b8cde0"),Color("dde9f4"),Color("fbfdff")]
const ICE: Array[Color]=[Color("35608f"),Color("5f97c6"),Color("97c9ea"),Color("cdeafb"),Color("ffffff")]
const WATER: Array[Color]=[Color("1b4468"),Color("2f72a4"),Color("57a2d6"),Color("97d2f2"),Color("effaff")]
const SEA: Array[Color]=[Color("0e2136"),Color("173a5a"),Color("2a6490"),Color("5597c4"),Color("a6d4ec"),Color("f2fbff")]
const FIRE: Array[Color]=[Color("8a2410"),Color("d8441a"),Color("ff8a2c"),Color("ffc85a"),Color("fff6c8")]
const FOX: Array[Color]=[Color("2b4fae"),Color("3f86e0"),Color("72c4ff"),Color("bdeeff"),Color("ffffff")]
const GREEN_FIRE: Array[Color]=[Color("12604e"),Color("1f9a78"),Color("4fd4a4"),Color("a4f4d0"),Color("ffffff")]
const SHADE: Array[Color]=[Color("0c0914"),Color("1e1530"),Color("392858"),Color("5f4490"),Color("9a70cc")]
const VENOM: Array[Color]=[Color("27420f"),Color("4c751c"),Color("7fae30"),Color("b6df58"),Color("f2ffb8")]
const DOUGH: Array[Color]=[Color("9a8f86"),Color("c4baac"),Color("e2dacb"),Color("f7f2e6"),Color("ffffff")]
const BONE: Array[Color]=[Color("4d4232"),Color("85775c"),Color("b9ab8a"),Color("e0d4b6"),Color("fbf3dc")]
const SILK: Array[Color]=[Color("8b95a8"),Color("b8c2d0"),Color("dfe6ee"),Color("ffffff")]
const FEATHER: Array[Color]=[Color("0c0b12"),Color("1f1c27"),Color("37333f"),Color("625c70")]
const SHELL: Array[Color]=[Color("34100b"),Color("5e1d13"),Color("8c3322"),Color("b9532f"),Color("e08a52")]
const AMBER: Array[Color]=[Color("6a3612"),Color("a6641f"),Color("dd9438"),Color("f8c673")]
const FUR: Array[Color]=[Color("8e5a2c"),Color("c4884a"),Color("ecc080"),Color("fde6bc")]
const LAMP: Array[Color]=[Color("9a5620"),Color("d88a3a"),Color("ffc46a"),Color("ffe8ac"),Color("fffdec")]
const RED: Array[Color]=[Color("57141a"),Color("8c2420"),Color("c03a30"),Color("e8705a"),Color("ffc0a8")]
const BAYER: Array[int]=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5]
## What one tool paints: name -> [width, height, number of cells, painter(k), stands on the ground].
var kinds: Dictionary={}
var main
var cell:=Vector2i.ZERO
var ground: bool=false
## Turns everything that is painted around the middle of the cell (or around its foot on the ground).
var turning: float=0.0
## Makes it wider and taller.
var stretching:=Vector2.ONE

func _initialize() -> void:
	fill()
	var only: PackedStringArray=[]
	for arg in OS.get_cmdline_user_args(): if arg.begins_with("--only="): only=arg.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/blows"))
	for id: String in kinds:
		if not only.is_empty() and id not in only: continue
		var kind: Array=kinds[id]
		cell=Vector2i(kind[0],kind[1])
		ground=kind.size()>4 and bool(kind[4])
		var strip:=Image.create(cell.x*int(kind[2]),cell.y,false,Image.FORMAT_RGBA8)
		for k: int in kind[2]:
			turning=0.0
			stretching=Vector2.ONE
			main=canvas()
			kind[3].call(k)
			strip.blit_rect(main.img,Rect2i(Vector2i.ZERO,cell),Vector2i(k*cell.x,0))
		strip.save_png("res://art/blows/%s.png" % id)
		print("BLOW ",id)
	quit()

## Every tool lists its pictures here.
func fill() -> void:
	pass

func canvas():
	var c=Canvas.new(cell.x,cell.y)
	c.origin=Vector2(floorf(cell.x*.5),cell.y if ground else floorf(cell.y*.5))
	c.turn=turning
	c.stretch=stretching
	return c

func bayer(x: int,y: int) -> float:
	return (BAYER[posmod(y,4)*4+posmod(x,4)]+.5)/16.0

func over(c) -> void:
	for y in cell.y: for x in cell.x:
		var dot: Color=c.img.get_pixel(x,y)
		if dot.a<=0.0: continue
		if dot.a<1.0:
			var under: Color=main.img.get_pixel(x,y)
			if under.a>0.0: dot=under.blend(dot)
		main.put(x,y,dot)

func _full(c,x: int,y: int) -> bool:
	return x>=0 and y>=0 and x<cell.x and y<cell.y and c.img.get_pixel(x,y).a>0.0

## A solid body: whatever `paint` draws gets its tones from how near it is to the side of the light.
## `rough` mixes the tones; `bias` makes all of it lighter or darker.
func solid(ramp: Array,paint: Callable,edge: Color=EDGE,rough: float=1.0,bias: float=0.0) -> void:
	var c=canvas()
	paint.call(c)
	var flat=canvas()
	flat.img.copy_from(c.img)
	for y in cell.y: for x in cell.x:
		if not _full(flat,x,y): continue
		var lit: int=1
		while lit<40 and _full(flat,x-lit,y-lit): lit+=1
		var dark: int=1
		while dark<40 and _full(flat,x+dark,y+dark): dark+=1
		var value: float=float(dark)/(lit+dark)+bias
		c.put(x,y,ramp[clampi(int(floorf(value*ramp.size()+(bayer(x,y)-.5)*rough)),0,ramp.size()-1)])
	if edge.a>0.0: c.outline(edge)
	over(c)

## A glowing body: dark at its edge, lighter with every `step` pixels further in.
func glow(ramp: Array,paint: Callable,step: float=1.6,edge: Color=Color(0,0,0,0),rough: float=.8) -> void:
	var c=canvas()
	paint.call(c)
	var deep: Dictionary={}
	var layer: Array[Vector2i]=[]
	for y in cell.y: for x in cell.x:
		if not _full(c,x,y): continue
		if _full(c,x-1,y) and _full(c,x+1,y) and _full(c,x,y-1) and (_full(c,x,y+1) or (ground and y+1>=cell.y)): continue
		deep[Vector2i(x,y)]=1
		layer.append(Vector2i(x,y))
	var depth: int=1
	while not layer.is_empty():
		depth+=1
		var next: Array[Vector2i]=[]
		for at in layer:
			for way: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var there: Vector2i=at+way
				if deep.has(there) or not _full(c,there.x,there.y): continue
				deep[there]=depth
				next.append(there)
		layer=next
	for at: Vector2i in deep:
		c.put(at.x,at.y,ramp[clampi(int(floorf((deep[at]-1)/step+(bayer(at.x,at.y)-.5)*rough)),0,ramp.size()-1)])
	if edge.a>0.0: c.outline(edge)
	over(c)

## Flat paint, laid over what is there.
func flat(paint: Callable,edge: Color=Color(0,0,0,0)) -> void:
	var c=canvas()
	paint.call(c)
	if edge.a>0.0: c.outline(edge)
	over(c)

## Paint that only touches dots which are already there (cracks, patches, marks on a body).
func onto(paint: Callable) -> void:
	var c=canvas()
	paint.call(c)
	for y in cell.y: for x in cell.x:
		var dot: Color=c.img.get_pixel(x,y)
		var under: Color=main.img.get_pixel(x,y)
		if dot.a<=0.0 or under.a<=0.0 or under.is_equal_approx(EDGE): continue
		main.put(x,y,under.blend(dot) if dot.a<1.0 else dot)

## A soft shine: dots that stand the closer together the nearer they are to the middle.
func shine(at: Vector2,r: float,colour: Color,strength: float=.6) -> void:
	var c=canvas()
	var middle: Vector2=c.place(at)
	for y in cell.y: for x in cell.x:
		var near: float=1.0-Vector2(x+.5,y+.5).distance_to(middle)/r
		if near<=0.0 or _full(main,x,y): continue
		if bayer(x,y)<near*strength: c.put(x,y,colour)
	over(c)

## A curved band through the points, as thick as `wide` says at every one of them.
func tube(c,points: Array,wide: Array,colour: Color=WHITE) -> void:
	for k in points.size()-1: c.stroke(points[k],points[k+1],wide[k],wide[k+1],colour)

func oval(at: Vector2,r: Vector2,turn: float=0.0,steps: int=28) -> Array:
	var points: Array=[]
	for k in steps: points.append(at+Vector2(cos(k*TAU/steps)*r.x,sin(k*TAU/steps)*r.y).rotated(turn))
	return points

func turned(points: Array,turn: float,at: Vector2=Vector2.ZERO) -> Array:
	return points.map(func(p: Vector2) -> Vector2: return at+p.rotated(turn))

## A sickle: thick in its middle, thin at both ends. Angles from `from` to `to` around `at`.
func sickle(at: Vector2,r: float,from: float,to: float,thick: float,inner: float=.62) -> Array:
	var points: Array=[]
	var steps: int=22
	for k in steps+1: points.append(at+Vector2.from_angle(lerpf(from,to,float(k)/steps))*r)
	for k in range(steps,-1,-1):
		var part: float=float(k)/steps
		points.append(at+Vector2.from_angle(lerpf(from,to,part))*(r-thick*pow(sin(part*PI),inner)))
	return points

func chance(k: float) -> float:
	return fposmod(sin(k*12.9898+4.1)*43758.5453,1.0)

## The angle of cell k in a strip that holds every direction from straight up to straight down.
static func aim(k: int,steps: int=17) -> float:
	return -PI*.5+PI*k/(steps-1)
