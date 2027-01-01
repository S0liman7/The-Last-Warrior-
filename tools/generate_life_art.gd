extends SceneTree
## Paints the small life of the five lands into res://art/life/: one painted dot is one pixel, every
## animal looks to the right and stands on the last row but one of its cell. What each frame shows is
## told at each animal; scripts/world/ambient_life.gd plays them.
##   godot --headless --path . --script res://tools/generate_life_art.gd [-- --only=deer,cat]
const Canvas:=preload("res://tools/pixel_canvas.gd")
const EDGE:=Color("1d1722")
const BROWN: Array[Color]=[Color("6b4a30"),Color("93683f"),Color("bd9058")]
const BLACK: Array[Color]=[Color("14131b"),Color("25242f"),Color("4a4c63")]
const GREEN: Array[Color]=[Color("3a5e2c"),Color("5a8a3a"),Color("93bd58")]
const SNOW: Array[Color]=[Color("a9b8cc"),Color("dfe7f0"),Color("ffffff")]
const DEER: Array[Color]=[Color("7a4a2a"),Color("a86a3a"),Color("cf935a")]
const GREY: Array[Color]=[Color("4c4644"),Color("756b62"),Color("a0958a")]
const FUR: Array[Color]=[Color("7c6750"),Color("a98f70"),Color("d2bb98")]
const STONE_GREY: Array[Color]=[Color("6e7c90"),Color("a4b0c0"),Color("dce4ec")]
const CREAM: Array[Color]=[Color("b8a68c"),Color("e6dac4"),Color("fbf6ea")]
## Name: width and height of a cell, number of frames, painter.
var kinds: Dictionary={"sparrow":[18,16,6,_sparrow],"crow":[34,28,6,_crow],"frog":[20,14,3,_frog],"hare":[36,28,4,_hare],"deer":[76,68,5,_deer],"tanuki":[42,28,4,_tanuki],
	"cat":[34,24,5,_cat],"monkey":[36,32,5,_monkey],"heron":[60,60,6,_heron],"koi":[30,16,2,_koi],"fox":[52,30,4,_fox],"rat":[24,12,3,_rat],
	"dragonfly":[16,9,2,_dragonfly],"butterfly":[13,11,3,_butterfly],"crane":[44,28,3,_crane],"far_bird":[16,10,3,_far_bird],"foxfire":[12,16,3,_foxfire]}
var main
var cell:=Vector2i.ZERO
var foot:=Vector2.ZERO

func _initialize() -> void:
	var only: PackedStringArray=[]
	for arg in OS.get_cmdline_user_args(): if arg.begins_with("--only="): only=arg.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/life"))
	for id: String in kinds:
		if not only.is_empty() and id not in only: continue
		var kind: Array=kinds[id]
		cell=Vector2i(kind[0],kind[1])
		foot=Vector2(floorf(cell.x*.5),cell.y-1)
		var strip:=Image.create(cell.x*int(kind[2]),cell.y,false,Image.FORMAT_RGBA8)
		for k: int in kind[2]:
			main=_canvas()
			kind[3].call(k)
			strip.blit_rect(main.img,Rect2i(Vector2i.ZERO,cell),Vector2i(k*cell.x,0))
		strip.save_png("res://art/life/%s.png" % id)
		print("LIFE ",id)
	quit()

func _canvas():
	var c=Canvas.new(cell.x,cell.y)
	c.origin=foot
	return c

## One part of an animal: painted in the middle tone of `ramp`, then lit from above, dark below, with
## its own outline, and laid over what is there.
func part(ramp: Array,paint: Callable,edge: Color=EDGE) -> void:
	var c=_canvas()
	paint.call(c)
	var flat: Image=c.img.duplicate()
	for y in cell.y: for x in cell.x:
		if not flat.get_pixel(x,y).is_equal_approx(ramp[1]): continue
		if y==0 or flat.get_pixel(x,y-1).a==0 or (x>0 and flat.get_pixel(x-1,y-1).a==0): c.put(x,y,ramp[2])
		elif y+1<cell.y and flat.get_pixel(x,y+1).a==0 or y+2<cell.y and (x+y)%2==0 and flat.get_pixel(x,y+2).a==0: c.put(x,y,ramp[0])
	c.outline(edge)
	for y in cell.y: for x in cell.x:
		var dot: Color=c.img.get_pixel(x,y)
		if dot.a>0: main.put(x,y,dot)

func legs(ramp: Array,lines: Array,wide: float=1.3) -> void:
	part(ramp,func(c) -> void:
		for way: Array in lines:
			for k in way.size()-1: c.stroke(way[k],way[k+1],wide,wide*.85,ramp[1]))

# --- Birds --------------------------------------------------------------------------------------------
## 0 stands, 1 looks back, 2 pecks, 3 crouches, 4 wings up, 5 wings down.
func _sparrow(k: int) -> void:
	var low: float=1.0 if k in [2,3] else 0.0
	if k<3: for x in [-1,1]: main.line(Vector2(x,-3),Vector2(x,-1),Color("5a3a28"))
	part(BROWN,func(c) -> void:
		c.stroke(Vector2(-7,-5+low),Vector2(-3,-5+low),.9,1.8,BROWN[1])
		c.stroke(Vector2(-2,-5+low),Vector2(1,-5.5+low),2.8,3.0,BROWN[1])
		c.stroke(Vector2(0,-4+low),Vector2(2,-4+low),1.6,1.8,CREAM[1]))
	var head:=Vector2(3.5,-9.5+low)
	var way: float=1.0
	if k==1: way=-1.0
	if k==2: head=Vector2(5,-4.5)
	part(BROWN,func(c) -> void:
		c.disc(head,2.5,BROWN[1])
		c.dot(head+Vector2(0,1),CREAM[2]))
	main.dot(head+Vector2(way*1.0,-1),Color("120e14"))
	main.dot(head+Vector2(way*3.0,0 if k!=2 else 1),Color("3c3440"))
	if k<4: main.line(Vector2(-4,-5+low),Vector2(0,-5+low),Color("5b3d27"))
	else:
		part(BROWN,func(c) -> void:
			if k==4: c.poly([Vector2(-3,-6),Vector2(2,-6),Vector2(0,-14),Vector2(-5,-14)],BROWN[1])
			else: c.poly([Vector2(-4,-6),Vector2(2,-6),Vector2(-1,-0.5),Vector2(-5,-1)],BROWN[1]))

## 0 stands, 1 caws, 2 pecks, 3 wings up, 4 wings level, 5 wings down.
func _crow(k: int) -> void:
	var air: float=-5.0 if k>2 else 0.0
	if k<3: legs(BLACK,[[Vector2(-1,-6),Vector2(-1,-1)],[Vector2(3,-6),Vector2(4,-1)]],.8)
	part(BLACK,func(c) -> void:
		c.poly([Vector2(-5,-11+air),Vector2(-15,-7+air),Vector2(-14,-4+air),Vector2(-4,-6+air)],BLACK[1])
		c.stroke(Vector2(-3,-9+air),Vector2(4,-11+air),3.8,4.0,BLACK[1]))
	var head: Vector2=Vector2(8,-16)
	if k==1: head=Vector2(10,-15)
	elif k==2: head=Vector2(11,-7)
	elif k>2: head=Vector2(9,-13+air)
	part(BLACK,func(c) -> void:
		c.stroke(Vector2(5,-12+air),head,3.0,3.2,BLACK[1])
		if k==2: c.poly([head+Vector2(1,1),head+Vector2(4,2),head+Vector2(3,6)],GREY[1])
		elif k==1:
			c.poly([head+Vector2(2,-2),head+Vector2(7,-4),head+Vector2(2,0)],GREY[1])
			c.poly([head+Vector2(2,1),head+Vector2(6,2),head+Vector2(2,3)],GREY[1])
		else: c.poly([head+Vector2(2,-2),head+Vector2(8,1),head+Vector2(2,2)],GREY[1]))
	main.dot(head+Vector2(1,-1),Color("e8d9a0"))
	if k<3:
		main.line(Vector2(-9,-7),Vector2(3,-9),BLACK[2])
		main.line(Vector2(-7,-9),Vector2(3,-12),BLACK[2])
		return
	var wing: Array=[[Vector2(-4,-14),Vector2(5,-15),Vector2(4,-21),Vector2(-2,-27),Vector2(-9,-26),Vector2(-8,-20)],
		[Vector2(-4,-13),Vector2(5,-14),Vector2(0,-20),Vector2(-12,-22),Vector2(-16,-19),Vector2(-9,-15)],
		[Vector2(-4,-15),Vector2(5,-15),Vector2(2,-6),Vector2(-5,-1),Vector2(-10,-1),Vector2(-9,-8)]][k-3]
	part(BLACK,func(c) -> void: c.poly(wing,BLACK[1]))

## A crane on its way: 0 wings up, 1 level, 2 down.
func _crane(k: int) -> void:
	legs(BLACK,[[Vector2(-7,-12),Vector2(-20,-10)]],.7)
	part(SNOW,func(c) -> void:
		c.stroke(Vector2(-7,-12),Vector2(4,-13),2.2,3.0,SNOW[1])
		c.stroke(Vector2(5,-13),Vector2(15,-15),1.5,1.1,SNOW[1])
		c.disc(Vector2(16,-15),1.6,SNOW[1]))
	main.line(Vector2(8,-13),Vector2(13,-14),BLACK[1])
	main.line(Vector2(18,-15),Vector2(20,-14),GREY[1])
	main.dot(Vector2(16,-17),Color("d0402c"))
	var tips: Array=[[Vector2(-3,-15),Vector2(4,-15),Vector2(0,-26),Vector2(-8,-27)],[Vector2(-3,-14),Vector2(4,-14),Vector2(-6,-20),Vector2(-15,-19)],[Vector2(-3,-13),Vector2(4,-13),Vector2(-2,-3),Vector2(-9,-1)]][k]
	part(SNOW,func(c) -> void:
		c.poly(tips,SNOW[1])
		c.poly([tips[2],tips[3],tips[3].lerp(tips[0],.38),tips[2].lerp(tips[1],.28)],BLACK[1]))

## Cranes so far away that only their wings can be seen: 0 up, 1 level, 2 down.
func _far_bird(k: int) -> void:
	var white:=Color("f6f1ea")
	var tip:=Color("6a6478")
	var lift: float=[-4.0,-1.0,3.0][k]
	main.line(Vector2(-4,-5),Vector2(5,-5),white)
	main.dot(Vector2(6,-5),tip)
	for x in 4:
		var y: float=-5+lift*(x+1)/4.0
		main.dot(Vector2(1-x,y),white if x<3 else tip)
		main.dot(Vector2(0-x,y),white if x<2 else tip)

## 0 stands on one leg, 1 its bill in the water, 2 alert, 3 wings up, 4 level, 5 down.
func _heron(k: int) -> void:
	var fly: bool=k>2
	if fly: legs(GREY,[[Vector2(-9,-27),Vector2(-26,-23)]],.8)
	else:
		legs(GREY,[[Vector2(1,-24),Vector2(1,-12),Vector2(2,-1)]],.9)
		if k!=2: legs(GREY,[[Vector2(-3,-24),Vector2(-5,-16),Vector2(0,-13)]],.8)
		else: legs(GREY,[[Vector2(-3,-24),Vector2(-3,-12),Vector2(-2,-1)]],.9)
	part(STONE_GREY,func(c) -> void:
		c.poly([Vector2(-8,-32),Vector2(-17,-24),Vector2(-8,-25)],STONE_GREY[1])
		c.stroke(Vector2(-7,-28),Vector2(4,-30),5.0,5.0,STONE_GREY[1]))
	var bend: Array=[Vector2(7,-33),Vector2(12,-39),Vector2(8,-46),Vector2(9,-51)]
	if k==1: bend=[Vector2(7,-31),Vector2(14,-32),Vector2(18,-25),Vector2(20,-18)]
	elif k==2: bend=[Vector2(7,-33),Vector2(10,-41),Vector2(10,-48),Vector2(11,-54)]
	elif fly: bend=[Vector2(7,-31),Vector2(12,-28),Vector2(12,-34),Vector2(17,-35)]
	part(SNOW,func(c) -> void:
		for i in 3: c.stroke(bend[i],bend[i+1],2.2-i*.3,1.9-i*.3,SNOW[1])
		c.disc(bend[3],2.4,SNOW[1])
		if k==1: c.poly([bend[3]+Vector2(-1,2),bend[3]+Vector2(2,1),bend[3]+Vector2(3,12)],Color("d6a33a"))
		else: c.poly([bend[3]+Vector2(2,-1),bend[3]+Vector2(12,1),bend[3]+Vector2(2,2)],Color("d6a33a")))
	main.line(bend[3]+Vector2(-1,-1),bend[3]+(Vector2(-7,1) if k!=1 else Vector2(-6,-4)),BLACK[1])
	main.dot(bend[3]+Vector2(1,0),EDGE)
	if not fly:
		main.line(Vector2(-12,-26),Vector2(2,-29),STONE_GREY[0])
		main.line(Vector2(-10,-29),Vector2(3,-32),STONE_GREY[2])
		main.line(Vector2(-15,-24),Vector2(-8,-26),BLACK[2])
		return
	var tips: Array=[[Vector2(-6,-31),Vector2(6,-32),Vector2(2,-54),Vector2(-12,-58)],[Vector2(-6,-31),Vector2(6,-32),Vector2(-8,-44),Vector2(-27,-41)],[Vector2(-6,-30),Vector2(6,-31),Vector2(1,-10),Vector2(-13,-5)]][k-3]
	part(STONE_GREY,func(c) -> void:
		c.poly(tips,STONE_GREY[1])
		c.poly([tips[2],tips[3],tips[3].lerp(tips[0],.42),tips[2].lerp(tips[1],.30)],BLACK[2]))

# --- On four legs --------------------------------------------------------------------------------------
## 0 sits, 1 sniffs, 2 leaps, 3 gathers itself.
func _hare(k: int) -> void:
	var black:=Color("3a3440")
	if k==2:
		legs(SNOW,[[Vector2(-8,-12),Vector2(-15,-6)],[Vector2(6,-12),Vector2(14,-9)]],1.6)
		part(SNOW,func(c) -> void: c.stroke(Vector2(-7,-13),Vector2(6,-14),5.0,4.2,SNOW[1]))
		_hare_head(Vector2(11,-17),Vector2(-9,-4),Vector2(-10,-1),black)
	elif k==3:
		legs(SNOW,[[Vector2(-3,-6),Vector2(2,-1)],[Vector2(4,-6),Vector2(3,-1)]],1.5)
		part(SNOW,func(c) -> void:
			c.stroke(Vector2(-6,-9),Vector2(4,-12),6.0,4.6,SNOW[1])
			c.disc(Vector2(-12,-10),2.2,SNOW[1]))
		_hare_head(Vector2(9,-15),Vector2(-4,-9),Vector2(-7,-7),black)
	else:
		part(SNOW,func(c) -> void:
			c.disc(Vector2(-11,-6),2.4,SNOW[1])
			c.stroke(Vector2(-4,-7.5),Vector2(4,-9),6.6,4.8,SNOW[1])
			c.stroke(Vector2(-5,-1.5),Vector2(2,-1.5),1.5,1.4,SNOW[1])
			c.stroke(Vector2(6,-7),Vector2(8,-1.5),1.7,1.4,SNOW[1]))
		main.line(Vector2(-6,-4),Vector2(0,-4),SNOW[0])
		if k==0: _hare_head(Vector2(9,-15),Vector2(-2,-11),Vector2(1,-11),black)
		else: _hare_head(Vector2(11,-10),Vector2(-6,-8),Vector2(-9,-6),black)

func _hare_head(at: Vector2,near: Vector2,far: Vector2,tip: Color) -> void:
	part(SNOW,func(c) -> void:
		c.stroke(at+Vector2(0,-2),at+far,1.4,1.2,SNOW[0])
		c.stroke(at+Vector2(-2,-2),at+near,1.6,1.3,SNOW[1])
		c.stroke(at+Vector2(-1,0),at+Vector2(2,1),4.0,3.0,SNOW[1]))
	main.dot(at+near,tip)
	main.dot(at+far,tip)
	main.dot(at+Vector2(2,-1),Color("8a2a2a"))
	main.dot(at+Vector2(5,1),Color("c98a94"))

## 0 stands, 1 grazes, 2 has noticed something, 3 gathered, 4 stretched in the leap.
func _deer(k: int) -> void:
	var high: float=-3.0 if k==4 else 0.0
	var dark: Array=[DEER[0].darkened(.3),DEER[0],DEER[1]]
	match k:
		3:
			legs(dark,[[Vector2(-11,-28),Vector2(-6,-16),Vector2(2,-5)],[Vector2(9,-28),Vector2(6,-14),Vector2(-1,-6)]],1.2)
			legs(DEER,[[Vector2(-13,-28),Vector2(-9,-15),Vector2(-1,-3)],[Vector2(11,-28),Vector2(9,-14),Vector2(3,-4)]],1.4)
		4:
			legs(dark,[[Vector2(-12,-32),Vector2(-20,-22),Vector2(-28,-13)],[Vector2(10,-32),Vector2(19,-26),Vector2(26,-17)]],1.2)
			legs(DEER,[[Vector2(-14,-31),Vector2(-23,-23),Vector2(-32,-17)],[Vector2(12,-31),Vector2(22,-28),Vector2(31,-22)]],1.4)
		_:
			legs(dark,[[Vector2(-10,-28),Vector2(-13,-15),Vector2(-10,-1)],[Vector2(8,-27),Vector2(8,-1)]],1.2)
			legs(DEER,[[Vector2(-14,-28),Vector2(-18,-15),Vector2(-15,-1)],[Vector2(12,-27),Vector2(12,-1)]],1.4)
	# White under the tail, then the body.
	part(CREAM,func(c) -> void: c.stroke(Vector2(-19,-35+high),Vector2(-21,-29+high),2.0,2.6,CREAM[1]))
	var spots: Array=[Vector2(-15,-36),Vector2(-10,-37),Vector2(-5,-37),Vector2(0,-37),Vector2(5,-37),Vector2(-13,-32),Vector2(-7,-33),Vector2(-2,-33),Vector2(3,-32)]
	var head: Vector2=Vector2(20,-51+high)
	var way:=Vector2(7,3)
	if k==1:
		head=Vector2(23,-13)
		way=Vector2(4,7)
	elif k==2:
		head=Vector2(17,-54)
		way=Vector2(6,4)
	elif k>2: head=Vector2(23,-46+high)
	part(DEER,func(c) -> void:
		c.stroke(Vector2(-13,-32+high),Vector2(10,-32+high),7.2,6.6,DEER[1])
		c.stroke(Vector2(11,-34+high),head+Vector2(-1,2),5.6,3.2,DEER[1])
		c.stroke(Vector2(-8,-27+high),Vector2(6,-27+high),2.0,2.0,CREAM[1]))
	for spot: Vector2 in spots: main.dot(spot+Vector2(0,high),CREAM[2])
	part(DEER,func(c) -> void:
		# The far ear, the head with its pale muzzle, the near ear.
		c.stroke(head+Vector2(0,-2),head+(Vector2(4,-8) if k==2 else Vector2(-5,-6)),1.4,.8,DEER[0])
		c.stroke(head,head+way,3.6,2.3,DEER[1])
		c.disc(head+way*1.1,1.5,CREAM[1])
		c.stroke(head+Vector2(-1,-1),head+(Vector2(-8,-7) if k==2 else Vector2(-8,-3)),1.8,.9,DEER[1]))
	main.dot(head+way*1.3+Vector2(1,0),EDGE)
	main.dot(head+way*.35+Vector2(0,-1),EDGE)
	main.dot(head+way*.35+Vector2(1,-1),EDGE)
	var root: Vector2=head+Vector2(0,-4 if k!=1 else -3)
	var lean: float=-3.0 if k!=1 else -8.0
	main.line(root,root+Vector2(lean,-7),CREAM[0])
	main.line(root+Vector2(lean,-7),root+Vector2(lean+3,-11),CREAM[1])
	main.line(root+Vector2(lean*.5,-3),root+Vector2(lean*.5+4,-6),CREAM[1])

## 0 stands, 1 looks back, 2 and 3 run.
func _tanuki(k: int) -> void:
	var mask:=Color("2f2830")
	var dark: Array=[mask.darkened(.3),mask,Color("5a4e54")]
	var steps: Array=[[Vector2(-9,-6),Vector2(-9,-1)],[Vector2(-4,-6),Vector2(-4,-1)],[Vector2(4,-6),Vector2(4,-1)],[Vector2(9,-6),Vector2(9,-1)]]
	if k==2: steps=[[Vector2(-9,-6),Vector2(-15,-2)],[Vector2(-5,-6),Vector2(-10,-1)],[Vector2(5,-6),Vector2(11,-1)],[Vector2(8,-6),Vector2(15,-3)]]
	if k==3: steps=[[Vector2(-9,-6),Vector2(-4,-1)],[Vector2(-5,-6),Vector2(0,-1)],[Vector2(4,-6),Vector2(1,-1)],[Vector2(8,-6),Vector2(5,-1)]]
	legs(dark,steps,1.8)
	part(GREY,func(c) -> void:
		c.stroke(Vector2(-11,-10),Vector2(-18,-8 if k<2 else -11),3.4,2.6,GREY[1])
		c.disc(Vector2(-18,-8 if k<2 else -11),2.6,mask))
	part(GREY,func(c) -> void:
		c.stroke(Vector2(-6,-11),Vector2(6,-11),7.0,6.2,GREY[1])
		for i in 7: c.line(Vector2(-10+i*3,-16+i%2),Vector2(-11+i*3,-13+i%2),GREY[2]))
	var side: float=-1.0 if k==1 else 1.0
	var h:=Vector2(8 if k==1 else 12,-16 if k<2 else -14)
	part(GREY,func(c) -> void:
		for x in [-3.5,3.5]: c.disc(h+Vector2(x,-5),2.0,mask)
		c.disc(h,5.4,GREY[1])
		c.stroke(h+Vector2(side*3,2),h+Vector2(side*6.5,2.5),2.4,1.5,CREAM[1]))
	main.line(h+Vector2(side*0,0),h+Vector2(side*4,-1),mask)
	main.line(h+Vector2(side*-1,1),h+Vector2(side*3,1),mask)
	main.dot(h+Vector2(side*2,-1),Color("f4e8c8"))
	main.dot(h+Vector2(side*8,2),EDGE)

## A cat of three colours: 0 asleep, 1 breathing in its sleep, 2 sits up, 3 and 4 run.
func _cat(k: int) -> void:
	var red:=Color("d98a44")
	var black:=Color("3a3038")
	if k<2:
		var full: float=1.0 if k==1 else 0.0
		part(CREAM,func(c) -> void:
			c.stroke(Vector2(-5,-5.5-full*.5),Vector2(3,-5.5-full*.5),5.0+full*.5,5.0+full*.5,CREAM[1])
			c.disc(Vector2(-6,-8-full),2.6,red)
			c.disc(Vector2(1,-9-full),2.0,black))
		part(CREAM,func(c) -> void:
			c.poly([Vector2(4,-6),Vector2(4,-11),Vector2(7,-8)],black)
			c.poly([Vector2(9,-8),Vector2(12,-11),Vector2(12,-6)],red)
			c.disc(Vector2(8,-4.5),3.9,CREAM[1]))
		main.line(Vector2(6,-4),Vector2(8,-4),EDGE)
		main.line(Vector2(10,-5),Vector2(11,-5),EDGE)
		main.dot(Vector2(10,-3),Color("d07a80"))
		part(CREAM,func(c) -> void: c.stroke(Vector2(-10,-4),Vector2(0,-1.2),1.1,1.0,red))
		return
	if k==2:
		part(CREAM,func(c) -> void: c.stroke(Vector2(-6,-2),Vector2(-12,-5),1.5,1.2,red))
		part(CREAM,func(c) -> void:
			c.stroke(Vector2(-3,-4.5),Vector2(1,-11),4.8,3.4,CREAM[1])
			c.disc(Vector2(-5,-6),2.6,red)
			c.stroke(Vector2(3,-9),Vector2(4,-1.5),1.6,1.4,CREAM[1]))
	else:
		var out: bool=k==3
		legs(CREAM,[[Vector2(-7,-7),Vector2(-14,-2) if out else Vector2(-3,-1.5)],[Vector2(6,-7),Vector2(13,-3) if out else Vector2(2,-1.5)]],1.4)
		part(CREAM,func(c) -> void: c.stroke(Vector2(-9,-10),Vector2(-16,-14),1.5,1.2,red))
		part(CREAM,func(c) -> void:
			c.stroke(Vector2(-7,-9),Vector2(6,-10),3.8,3.6,CREAM[1])
			c.stroke(Vector2(-6,-12),Vector2(-2,-12),1.6,1.6,red)
			c.disc(Vector2(2,-12),1.8,black))
	var h:=Vector2(4,-16) if k==2 else Vector2(10,-13)
	part(CREAM,func(c) -> void:
		c.poly([h+Vector2(-4,-1),h+Vector2(-4,-7),h+Vector2(0,-3)],black)
		c.poly([h+Vector2(1,-3),h+Vector2(4,-7),h+Vector2(4,-1)],red)
		c.disc(h,3.9,CREAM[1]))
	main.dot(h+Vector2(0,-1),Color("6a8a2a"))
	main.dot(h+Vector2(3,-1),Color("6a8a2a"))
	main.dot(h+Vector2(2,1),Color("d07a80"))

## 0 sits, 1 scratches its head, 2 stares, 3 and 4 run.
func _monkey(k: int) -> void:
	var face: Array=[Color("8c3a34"),Color("c8645a"),Color("e8988a")]
	if k>2:
		var out: bool=k==3
		legs(FUR,[[Vector2(-7,-9),Vector2(-13,-2) if out else Vector2(-4,-1.5)],[Vector2(6,-10),Vector2(13,-2) if out else Vector2(4,-1.5)]],2.2)
		part(FUR,func(c) -> void: c.stroke(Vector2(-6,-12),Vector2(6,-14),5.6,5.0,FUR[1]))
		_monkey_face(Vector2(11,-19),face,1.0)
		return
	part(FUR,func(c) -> void:
		c.stroke(Vector2(-3,-7),Vector2(0,-15),6.6,5.0,FUR[1])
		c.stroke(Vector2(-1,-4),Vector2(8,-3),3.0,2.2,FUR[1])
		c.disc(Vector2(10,-2),1.7,face[1]))
	if k==1:
		part(FUR,func(c) -> void:
			c.stroke(Vector2(3,-15),Vector2(10,-17),2.2,1.8,FUR[1])
			c.stroke(Vector2(10,-17),Vector2(7,-25),1.8,1.5,FUR[1]))
	else:
		part(FUR,func(c) -> void:
			c.stroke(Vector2(2,-14),Vector2(6,-7),2.3,1.8,FUR[1])
			c.disc(Vector2(7,-6),1.6,face[1]))
	_monkey_face(Vector2(3,-22),face,-1.0 if k==2 else 1.0)

func _monkey_face(h: Vector2,face: Array,side: float) -> void:
	part(FUR,func(c) -> void:
		c.disc(h,5.6,FUR[1])
		c.disc(h+Vector2(side*2,1),3.4,face[1]))
	main.dot(h+Vector2(side*1,0),EDGE)
	main.dot(h+Vector2(side*4,0),EDGE)
	main.line(h+Vector2(side*2,3),h+Vector2(side*4,3),face[0])

## The white fox of the pass: 0 sits, 1 looks back, 2 and 3 run.
func _fox(k: int) -> void:
	if k<2:
		part(SNOW,func(c) -> void:
			c.stroke(Vector2(-9,-4),Vector2(-18,-8),3.4,4.0,SNOW[1])
			c.stroke(Vector2(-18,-8),Vector2(-21,-15),4.0,1.2,SNOW[1]))
		part(SNOW,func(c) -> void:
			c.stroke(Vector2(-5,-6),Vector2(2,-14),6.0,4.2,SNOW[1])
			c.stroke(Vector2(4,-12),Vector2(5,-1.5),1.8,1.4,SNOW[1])
			c.stroke(Vector2(-4,-1.5),Vector2(1,-1.5),1.4,1.4,SNOW[1]))
		_fox_head(Vector2(5,-20),-1.0 if k==1 else 1.0)
		return
	var out: bool=k==2
	legs(SNOW,[[Vector2(-7,-9),Vector2(-17,-3) if out else Vector2(-2,-1.5)],[Vector2(-4,-9),Vector2(-12,-2) if out else Vector2(2,-1.5)],[Vector2(8,-10),Vector2(18,-4) if out else Vector2(4,-1.5)]],1.5)
	part(SNOW,func(c) -> void:
		c.stroke(Vector2(-9,-13),Vector2(-17,-14),2.6,4.0,SNOW[1])
		c.stroke(Vector2(-17,-14),Vector2(-25,-16),4.0,1.0,SNOW[1]))
	part(SNOW,func(c) -> void: c.stroke(Vector2(-7,-12),Vector2(8,-13),4.4,4.2,SNOW[1]))
	_fox_head(Vector2(15,-17),1.0)

func _fox_head(h: Vector2,side: float) -> void:
	var tip:=Color("3a3440")
	part(SNOW,func(c) -> void:
		c.poly([h+Vector2(-side*4,-1),h+Vector2(-side*4,-9),h+Vector2(0,-4)],SNOW[1])
		c.poly([h+Vector2(side*0,-3),h+Vector2(side*2,-9),h+Vector2(side*4,-1)],SNOW[1])
		c.disc(h,4.2,SNOW[1])
		c.stroke(h+Vector2(side*3,1),h+Vector2(side*8,2.5),2.2,1.0,SNOW[1]))
	main.dot(h+Vector2(-side*4,-8),tip)
	main.dot(h+Vector2(side*2,-8),tip)
	main.line(h+Vector2(side*1,-1),h+Vector2(side*3,0),Color("c23a30"))
	main.dot(h+Vector2(side*9,2),EDGE)

## 0 sits up, 1 and 2 run.
func _rat(k: int) -> void:
	var grey: Array=[Color("3a343c"),Color("5c5560"),Color("8c8492")]
	if k==0:
		part(grey,func(c) -> void:
			c.stroke(Vector2(-3,-3),Vector2(0,-5),2.8,2.2,grey[1])
			c.disc(Vector2(2,-7),2.1,grey[1]))
		main.dot(Vector2(4,-6),Color("d08a90"))
		main.dot(Vector2(2,-8),Color("f0d0c0"))
		main.line(Vector2(-6,-2),Vector2(-11,-1),Color("b07a80"))
		return
	part(grey,func(c) -> void:
		c.stroke(Vector2(-4,-4),Vector2(3,-4),2.6,2.0,grey[1])
		c.stroke(Vector2(4,-4),Vector2(7,-3),1.8,.8,grey[1]))
	main.dot(Vector2(4,-6),Color("d08a90"))
	main.dot(Vector2(6,-4),Color("f0d0c0"))
	main.line(Vector2(-7,-4),Vector2(-11,-6 if k==1 else -3),Color("b07a80"))
	for x: int in ([-5,-1,3] if k==1 else [-3,1,4]): main.dot(Vector2(x,-1),grey[0])

# --- In the reeds ---------------------------------------------------------------------------------------
## 0 sits, 1 with its throat puffed up, 2 leaps.
func _frog(k: int) -> void:
	if k==2:
		legs(GREEN,[[Vector2(-3,-6),Vector2(-8,-3)],[Vector2(3,-7),Vector2(8,-5)]],1.2)
		part(GREEN,func(c) -> void:
			c.stroke(Vector2(-3,-7),Vector2(4,-9),2.6,2.6,GREEN[1])
			c.disc(Vector2(4,-11),1.5,GREEN[1]))
		main.dot(Vector2(5,-12),EDGE)
		return
	part(GREEN,func(c) -> void:
		c.stroke(Vector2(-3,-4),Vector2(3,-6),3.2,3.2,GREEN[1])
		c.disc(Vector2(4,-9.5),1.8,GREEN[1])
		c.stroke(Vector2(-5,-2),Vector2(-1,-1.5),1.7,1.3,GREEN[1])
		c.stroke(Vector2(4,-3),Vector2(5,-1),1.1,1.0,GREEN[1]))
	main.dot(Vector2(5,-10),EDGE)
	main.dot(Vector2(-2,-7),GREEN[0])
	main.dot(Vector2(0,-6),GREEN[0])
	if k==1: part([Color("7f9c58"),Color("b9cd86"),Color("dcebb0")],func(c) -> void: c.disc(Vector2(7,-4),2.5,Color("b9cd86")))

## A carp in the air: its tail to one side, then to the other.
func _koi(k: int) -> void:
	var red:=Color("e0552e")
	var bend: float=-2.5 if k==0 else 2.5
	part(CREAM,func(c) -> void:
		c.poly([Vector2(-8,-7+bend*.4),Vector2(-14,-11+bend),Vector2(-12,-6+bend),Vector2(-14,-2+bend)],red)
		c.stroke(Vector2(-8,-7+bend*.4),Vector2(0,-8),1.6,3.6,CREAM[1])
		c.stroke(Vector2(0,-8),Vector2(8,-7),3.6,2.4,CREAM[1])
		c.stroke(Vector2(-4,-10),Vector2(1,-10),1.6,1.8,red)
		c.disc(Vector2(7,-9),1.9,red)
		c.poly([Vector2(1,-5),Vector2(-2,-1),Vector2(4,-4)],red))
	main.dot(Vector2(9,-8),EDGE)

func _dragonfly(k: int) -> void:
	var red:=Color("d0402c")
	for x in 9: main.dot(Vector2(-6+x,-4),red if x%3 else red.darkened(.3))
	main.disc(Vector2(4,-4),1.4,red.lightened(.2))
	var wing:=Color(.92,.97,1.0,.75)
	if k==0:
		main.line(Vector2(1,-5),Vector2(-2,-9),wing)
		main.line(Vector2(2,-5),Vector2(3,-9),wing)
		main.line(Vector2(0,-5),Vector2(-3,-8),wing)
	else:
		main.line(Vector2(1,-5),Vector2(-4,-6),wing)
		main.line(Vector2(2,-3),Vector2(-2,-1),wing)
		main.line(Vector2(3,-5),Vector2(6,-7),wing)

## Painted white: the game gives each one its colour. 0 open, 1 half closed, 2 closed.
func _butterfly(k: int) -> void:
	var white: Array=[Color("bdb8c4"),Color("ececf0"),Color("ffffff")]
	match k:
		0:
			part(white,func(c) -> void:
				c.poly([Vector2(0,-5),Vector2(-5,-9),Vector2(-6,-5),Vector2(-2,-4),Vector2(-4,-1),Vector2(0,-2)],white[1])
				c.poly([Vector2(1,-5),Vector2(6,-9),Vector2(6,-5),Vector2(3,-4),Vector2(5,-1),Vector2(1,-2)],white[1]),Color("5a4650"))
		1: part(white,func(c) -> void:
				c.poly([Vector2(0,-5),Vector2(-3,-9),Vector2(-3,-3),Vector2(0,-2)],white[1])
				c.poly([Vector2(1,-5),Vector2(4,-9),Vector2(4,-3),Vector2(1,-2)],white[1]),Color("5a4650"))
		_: part(white,func(c) -> void: c.poly([Vector2(0,-3),Vector2(-1,-9),Vector2(3,-9),Vector2(2,-2)],white[1]),Color("5a4650"))
	main.line(Vector2(0,-6),Vector2(0,-2),Color("3a2c34"))

## Cold fire of the marsh, three licks of it.
func _foxfire(k: int) -> void:
	var lean: float=[-1.0,0.0,1.0][k]
	var tones: Array=[Color("2f9c8c"),Color("7ff0d8"),Color("eafffa")]
	for y in 13:
		var t: float=y/12.0
		var half: float=(1.0-t)*4.2*sqrt(minf(1.0,t*3.0+.35))
		var middle: float=lean*t*t*2.6
		for x in range(-5,6):
			var off: float=absf(x+.5-middle)
			if off>half: continue
			main.dot(Vector2(x,-2-y),tones[2] if off<half*.35 and t<.45 else tones[1] if off<half*.72 else tones[0])
