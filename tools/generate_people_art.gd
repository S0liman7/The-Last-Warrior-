extends SceneTree
## Paints the ten travellers of the road into res://art/people/ in the style of the Old Ronin: one
## painted dot is one pixel, three tones of every colour and a dark outline. Each strip has four
## frames: at rest, breathing in, a blink, and a small movement of their own.
##   godot --headless --path . --script res://tools/generate_people_art.gd [-- --only=monk,taro]
const Canvas:=preload("res://tools/pixel_canvas.gd")
const CELL:=Vector2i(104,96)
const FOOT:=Vector2(50,92)
const FRAMES: int=4
const INK:=Color("1b1524")
const SKIN: Array[Color]=[Color("a8704e"),Color("dfa67c"),Color("f2c49c")]
const PALE_SKIN: Array[Color]=[Color("bd8a70"),Color("ecc3a2"),Color("fbe0c8")]
const STRAW: Array[Color]=[Color("8a6a34"),Color("c2a055"),Color("e6cd88")]
const WOOD: Array[Color]=[Color("4a3222"),Color("74502f"),Color("a07848")]
const STEEL: Array[Color]=[Color("5c6472"),Color("98a2ae"),Color("e4ebf0")]
const HAIR: Array[Color]=[Color("17131c"),Color("2a242e"),Color("463e4c")]
const GREY_HAIR: Array[Color]=[Color("8c8a98"),Color("bcbac6"),Color("ecebf2")]
const WHITE: Array[Color]=[Color("a8a2a4"),Color("dcd6cc"),Color("f8f3e8")]
const RED: Array[Color]=[Color("7a1c1c"),Color("b83028"),Color("dc5a42")]
const GOLD: Array[Color]=[Color("8c5f1e"),Color("d2a03c"),Color("f6dc8c")]
var people: Dictionary={"woodcutter":_woodcutter,"monk":_monk,"ferrywoman":_ferrywoman,"pilgrim":_pilgrim,"retainer":_retainer,
	"kaede":_kaede,"kaede_bound":_kaede_bound,"ichiro":_ichiro,"taro":_taro,"hana":_hana,"genzo":_genzo}
var main
## The frame being painted, how far the chest has risen in it (px), and whether the eyes are closed.
var frame: int=0
var up: float=0.0
var blink: bool=false

func _initialize() -> void:
	var only: PackedStringArray=[]
	for arg in OS.get_cmdline_user_args(): if arg.begins_with("--only="): only=arg.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/people"))
	for id: String in people:
		if not only.is_empty() and id not in only: continue
		var strip:=Image.create(CELL.x*FRAMES,CELL.y,false,Image.FORMAT_RGBA8)
		for k in FRAMES:
			frame=k
			up=-1.0 if k==1 else 0.0
			blink=k==2
			main=_canvas()
			people[id].call()
			strip.blit_rect(main.img,Rect2i(Vector2i.ZERO,CELL),Vector2i(k*CELL.x,0))
		strip.save_png("res://art/people/%s.png" % id)
		print("PEOPLE ",id)
	quit()

# --- Brushes ----------------------------------------------------------------------------------------
func _canvas():
	var c=Canvas.new(CELL.x,CELL.y)
	c.origin=FOOT
	return c

## Something with its own outline, laid over what is already there.
func layer(paint: Callable) -> void:
	var c=_canvas()
	paint.call(c)
	c.outline(INK)
	for y in CELL.y: for x in CELL.x:
		var dot: Color=c.img.get_pixel(x,y)
		if dot.a>0: main.put(x,y,dot)

func tones(colour: String) -> Array:
	var c:=Color(colour)
	return [c.darkened(.36).lerp(Color("2a1c48"),.14),c,c.lightened(.20).lerp(Color("fff0cc"),.10)]

## Cloth or a limb: light along its left edge, dark on its right third, folds as thin dark lines.
func form(c,points: Array,ramp: Array,folds: Array=[]) -> void:
	var mask=_canvas()
	mask.poly(points,Color.WHITE)
	for y in CELL.y:
		var from: int=-1
		var to: int=-1
		for x in CELL.x:
			if mask.img.get_pixel(x,y).a>0:
				if from<0: from=x
				to=x
		if from<0: continue
		for x in range(from,to+1):
			if mask.img.get_pixel(x,y).a<=0: continue
			var t: float=(x-from+.5)/(to-from+1.0)
			c.put(x,y,ramp[2] if t<.20 else ramp[0] if t>.70 else ramp[1])
	for fold: Array in folds:
		var a: Vector2=c.place(fold[0])
		var b: Vector2=c.place(fold[1])
		var steps: int=int(maxf(absf(b.x-a.x),absf(b.y-a.y)))+1
		for k in steps+1:
			var at: Vector2i=Vector2i(a.lerp(b,k/float(steps)).floor())
			if at.x>=0 and at.y>=0 and at.x<CELL.x and at.y<CELL.y and mask.img.get_pixelv(at).a>0: c.put(at.x,at.y,fold[2] if fold.size()>2 else ramp[0])

func limb(c,a: Vector2,b: Vector2,ra: float,rb: float,ramp: Array) -> void:
	var side: Vector2=(b-a).normalized().orthogonal()
	c.stroke(a,b,ra,rb,ramp[1])
	c.stroke(a+side*ra*.45,b+side*rb*.45,ra*.5,rb*.5,ramp[0] if side.x>0 or side.y>.5 else ramp[2])

func pole(c,a: Vector2,b: Vector2,ramp: Array=WOOD,wide: float=1.1) -> void:
	c.stroke(a,b,wide,wide,ramp[1])
	c.line(a+Vector2(-1,0),b+Vector2(-1,0),ramp[2])

## Two feet in straw sandals, the legs in wraps or bare.
func legs(ramp: Array,wraps: bool=true,apart: float=6.0,sandals: Array=STRAW) -> void:
	for side in [-1,1]:
		layer(func(c) -> void:
			var hip:=Vector2(side*3.0,-24)
			var foot:=Vector2(side*apart-1.0,-3)
			limb(c,hip,foot,4.2,3.0,ramp)
			if wraps: for k in 3: c.line(foot+Vector2(-3,-9+k*3),foot+Vector2(3,-10+k*3),WHITE[1] if k%2==0 else WHITE[0])
			c.poly([foot+Vector2(-3.5,1),foot+Vector2(4,1),foot+Vector2(6,3),foot+Vector2(-3.5,3)],sandals[0])
			c.line(foot+Vector2(-2,1),foot+Vector2(4,1),sandals[2]))

## A long robe down to the ankles, or a jacket to the knees (`hem`).
func robe(ramp: Array,hem: float=-4.0,wide: float=11.0,belt: Array=[],folds: bool=true) -> void:
	layer(func(c) -> void:
		var lines: Array=[]
		if folds: lines=[[Vector2(-3,-22),Vector2(-5,hem)],[Vector2(3,-20),Vector2(4,hem)],[Vector2(-7,-14),Vector2(-8,hem)]]
		form(c,[Vector2(-7,-44+up),Vector2(6,-44+up),Vector2(9,-26),Vector2(wide,hem),Vector2(-wide,hem),Vector2(-9,-26)],ramp,lines)
		# The collar, left over right.
		c.line(Vector2(-2,-44+up),Vector2(4,-33+up),ramp[0])
		c.line(Vector2(5,-44+up),Vector2(0,-35+up),WHITE[2])
		if not belt.is_empty():
			c.poly([Vector2(-9,-29),Vector2(9,-29),Vector2(9.5,-24),Vector2(-9.5,-24)],belt[1])
			c.line(Vector2(-9,-29),Vector2(8,-29),belt[2])
			c.line(Vector2(-9,-25),Vector2(9,-25),belt[0]))

## An arm with a wide sleeve, from the shoulder over the elbow to the hand.
func arm(shoulder: Vector2,elbow: Vector2,hand: Vector2,ramp: Array,skin: Array=SKIN,sleeve: float=4.4) -> void:
	layer(func(c) -> void:
		var top:=shoulder+Vector2(0,up)
		c.stroke(elbow.lerp(hand,.35),hand,2.0,1.8,skin[1])
		c.disc(hand,2.4,skin[1])
		c.dot(hand+Vector2(0,1),skin[0])
		limb(c,top,elbow,3.4,sleeve,ramp)
		limb(c,elbow,elbow.lerp(hand,.45),sleeve,sleeve*.92,ramp))

## A face that looks to the right. `hair`: "short", "long", "knot", "bald", "old"; `beard` in its colour.
func head(at: Vector2,skin: Array,hair: String,tone: Array,beard: String="",size: float=1.0) -> void:
	layer(func(c) -> void:
		var h: Vector2=at+Vector2(0,up)
		if hair=="long": form(c,[h+Vector2(-7,-4),h+Vector2(-1,-6),h+Vector2(-2,8),h+Vector2(-3,22),h+Vector2(-9,22),h+Vector2(-9,6)],tone,[[h+Vector2(-6,2),h+Vector2(-6,21),tone[2]]])
		c.stroke(h+Vector2(-1,5)*size,h+Vector2(-1,9),2.6,3.0,skin[0])
		c.disc(h,6.6*size,skin[1])
		c.poly([h+Vector2(3,-3)*size,h+Vector2(6,-3)*size,h+Vector2(8,1)*size,h+Vector2(6,2)*size,h+Vector2(5,6)*size,h+Vector2(0,7)*size],skin[1])
		c.line(h+Vector2(4,-4)*size,h+Vector2(6,0)*size,skin[2])
		c.line(h+Vector2(-3,5)*size,h+Vector2(3,6)*size,skin[0])
		c.dot(h+Vector2(6,3)*size,skin[0])
		c.dot(h+Vector2(5,4)*size,Color("8a4a3a"))
		if hair!="bald":
			# The crown, and the side down to the ear.
			c.poly([h+Vector2(-7,3)*size,h+Vector2(-7.5,-3)*size,h+Vector2(-4,-7.5)*size,h+Vector2(2,-8)*size,h+Vector2(6,-5)*size,h+Vector2(3,-4)*size,h+Vector2(-1,-3)*size,h+Vector2(-2,2)*size,h+Vector2(-4,5)*size],tone[1])
			c.line(h+Vector2(-6,-4)*size,h+Vector2(1,-7)*size,tone[2])
			c.line(h+Vector2(-6,2)*size,h+Vector2(-4,4)*size,tone[0])
			if hair=="knot":
				c.disc(h+Vector2(-3,-9)*size,2.6*size,tone[1])
				c.dot(h+Vector2(-4,-10)*size,tone[2])
				c.line(h+Vector2(-4,-7)*size,h+Vector2(-1,-7.5)*size,RED[1])
		c.dot(h+Vector2(-1,1)*size,skin[0])
		c.dot(h+Vector2(-1,2)*size,skin[0])
		if blink: c.line(h+Vector2(2,0)*size,h+Vector2(4,0)*size,skin[0])
		else:
			c.dot(h+Vector2(3,-1)*size,INK)
			c.dot(h+Vector2(3,0)*size,INK)
		c.line(h+Vector2(2,-3)*size,h+Vector2(5,-3)*size,tone[0] if hair!="bald" else skin[0])
		if beard!="":
			var b: Array=GREY_HAIR if beard=="white" else HAIR
			var long: float=13.0 if beard=="white" else 8.0
			form(c,[h+Vector2(-2,3),h+Vector2(7,3),h+Vector2(7,7),h+Vector2(3,long),h+Vector2(-1,8)],b,[[h+Vector2(3,5),h+Vector2(3,long),b[0]]])
			c.line(h+Vector2(3,3),h+Vector2(7,4),b[2]))

## A wide hat of plaited straw, with a cord under the chin.
func straw_hat(at: Vector2,half: float,high: float,ramp: Array=STRAW) -> void:
	layer(func(c) -> void:
		var h: Vector2=at+Vector2(0,up)
		form(c,[h+Vector2(-half,0),h+Vector2(-half*.35,-high*.75),h+Vector2(0,-high),h+Vector2(half*.35,-high*.75),h+Vector2(half,0),h+Vector2(half*.5,2),h+Vector2(-half*.5,2)],ramp)
		for k in 5: c.line(h+Vector2(-half*.8+k*half*.4,0),h+Vector2(-half*.16+k*half*.08,-high+1),ramp[0] if k>2 else ramp[1].darkened(.10))
		c.line(h+Vector2(-half+1,1),h+Vector2(half-1,1),ramp[0]))

# --- The travellers -----------------------------------------------------------------------------------
## An old woodcutter: a hat of straw, a bundle of firewood on his back, his axe over the shoulder.
func _woodcutter() -> void:
	var coat: Array=tones("5f7347")
	layer(func(c) -> void:
		for k in 7: pole(c,Vector2(-21+k%3*2,-46+k*3),Vector2(-9+k%2,-50+k*3+(k%3)),[Color("4a3222"),Color("7c5a38"),Color("a88458")],1.6)
		for k in 7: c.disc(Vector2(-21+k%3*2,-46+k*3),1.7,Color("d8b98a"))
		c.line(Vector2(-16,-52),Vector2(-15,-26),STRAW[1])
		c.line(Vector2(-11,-53),Vector2(-10,-28),STRAW[1]))
	legs(tones("4a4650"))
	robe(coat,-14,10.0,STRAW)
	layer(func(c) -> void:
		pole(c,Vector2(9,-24+up),Vector2(21,-52+up+(2 if frame==3 else 0)))
		c.poly([Vector2(17,-56+up),Vector2(27,-52+up),Vector2(29,-45+up),Vector2(22,-46+up),Vector2(18,-50+up)],STEEL[1])
		c.line(Vector2(27,-51+up),Vector2(29,-45+up),STEEL[2]))
	head(Vector2(2,-52),SKIN,"old",GREY_HAIR,"white")
	straw_hat(Vector2(1,-56),16,11)
	arm(Vector2(3,-41),Vector2(8,-32),Vector2(11,-28+up),coat)

## A monk: shaven, a saffron robe under a brown stole, beads, and a staff whose rings chime.
func _monk() -> void:
	var saffron: Array=tones("cc8430")
	legs(PALE_SKIN,false,5.0)
	robe(saffron,-4,11.5)
	layer(func(c) -> void:
		form(c,[Vector2(-8,-44+up),Vector2(-2,-45+up),Vector2(10,-22),Vector2(10,-10),Vector2(5,-9),Vector2(-9,-28)],tones("6e3c26"),[[Vector2(-5,-41+up),Vector2(7,-14),Color("c99a52")]])
		for k in 3: c.line(Vector2(-6+k*5,-35+k*6),Vector2(-1+k*5,-37+k*6),Color("c99a52")))
	head(Vector2(1,-52),PALE_SKIN,"bald",HAIR)
	layer(func(c) -> void: for k in 9: c.disc(Vector2(-4+k*1.3,-41+up+sin(k/8.0*PI)*8.0),1.4,Color("5a2c1c") if k%3 else GOLD[1]))
	layer(func(c) -> void:
		var tip: float=1.0 if frame==3 else 0.0
		pole(c,Vector2(17,0),Vector2(17,-66))
		for k in 28: c.dot(Vector2(17,-72)+Vector2.from_angle(TAU*k/28.0)*5.0,GOLD[1 if k<14 else 2])
		for side in [-1,1]: for k in 12: c.dot(Vector2(17+side*(5+tip),-67)+Vector2.from_angle(TAU*k/12.0)*2.2,GOLD[1])
		c.disc(Vector2(17,-78),1.3,GOLD[2]))
	arm(Vector2(3,-41),Vector2(10,-33),Vector2(17,-36+up),saffron,PALE_SKIN,5.0)

## The ferrywoman: a broad hat, sleeves tied back with a red cord, the long pole of her boat.
func _ferrywoman() -> void:
	var indigo: Array=tones("425a86")
	legs(PALE_SKIN,false,6.0)
	layer(func(c) -> void: pole(c,Vector2(19,0),Vector2(15,-88),[Color("4d5a2a"),Color("86963f"),Color("c0c878")],1.3))
	robe(indigo,-12,10.0,RED)
	layer(func(c) -> void:
		# White waves along the hem.
		for k in 5: for d in 3: c.dot(Vector2(-8+k*4+d,-15-(1 if d==1 else 0)),WHITE[2]))
	head(Vector2(1,-51),PALE_SKIN,"long",HAIR)
	straw_hat(Vector2(1,-55),19,10)
	layer(func(c) -> void:
		c.line(Vector2(-6,-42+up),Vector2(6,-32+up),RED[1])
		c.line(Vector2(6,-42+up),Vector2(-5,-32+up),RED[1]))
	arm(Vector2(4,-41),Vector2(11,-35),Vector2(17,-41+up-(1 if frame==3 else 0)),indigo,PALE_SKIN,3.6)

## A pilgrim in white under a cape of straw, his hood deep with snow.
func _pilgrim() -> void:
	legs(tones("8a8a98"))
	robe(WHITE,-7,10.5)
	layer(func(c) -> void:
		form(c,[Vector2(-7,-46+up),Vector2(6,-46+up),Vector2(12,-30),Vector2(13,-19),Vector2(-14,-19),Vector2(-12,-32)],STRAW)
		for k in 9: c.line(Vector2(-10+k*2.6,-42+up),Vector2(-13+k*3.2,-17+(k%2)*2),STRAW[0] if k%2 else STRAW[2])
		for k in 5: c.stroke(Vector2(-8+k*3.4,-45+up),Vector2(-9+k*3.8,-43+up),1.6,1.2,Color("f4f9fd")))
	head(Vector2(2,-52),SKIN,"short",HAIR,"dark")
	layer(func(c) -> void:
		var h:=Vector2(0,-53+up)
		c.poly([h+Vector2(-9,10),h+Vector2(-9,-2),h+Vector2(-4,-10),h+Vector2(3,-10),h+Vector2(7,-6),h+Vector2(3,-5),h+Vector2(0,0),h+Vector2(-1,8)],WHITE[1])
		c.line(h+Vector2(-8,-2),h+Vector2(-3,-9),WHITE[2])
		c.poly([h+Vector2(-9,10),h+Vector2(-8,4),h+Vector2(-3,3),h+Vector2(-1,8)],WHITE[0])
		c.stroke(h+Vector2(-5,-9),h+Vector2(3,-10),1.6,1.3,Color("f4f9fd")))
	layer(func(c) -> void:
		pole(c,Vector2(17,0),Vector2(16,-70))
		c.poly([Vector2(12,-76),Vector2(20,-76),Vector2(20,-68),Vector2(12,-68)],RED[1])
		c.line(Vector2(12,-76),Vector2(19,-76),RED[2])
		c.stroke(Vector2(21,-66),Vector2(21+(1 if frame==3 else 0),-61),.7,1.6,GOLD[1]))
	arm(Vector2(3,-40),Vector2(9,-33),Vector2(16,-35+up),WHITE)

## The last retainer sits against a post: red armour, a bandage, his sword across his knees.
func _retainer() -> void:
	var lacquer: Array=tones("9a2c26")
	layer(func(c) -> void:
		form(c,[Vector2(-31,0),Vector2(-31,-66),Vector2(-23,-66),Vector2(-23,0)],WOOD,[[Vector2(-28,-60),Vector2(-28,-8)]])
		for y in [-52,-20]: c.line(Vector2(-31,y),Vector2(-24,y),INK))
	layer(func(c) -> void:
		# His helmet stands beside him.
		var h:=Vector2(30,0)
		c.poly([h+Vector2(-9,-2),h+Vector2(-7,-9),h+Vector2(0,-13),h+Vector2(7,-9),h+Vector2(9,-2)],Color("3a3440"))
		c.line(h+Vector2(-7,-8),h+Vector2(-1,-12),Color("6a6474"))
		for side in [-1,1]: c.stroke(h+Vector2(side*2,-10),h+Vector2(side*8,-19),1.3,.6,GOLD[1])
		c.poly([h+Vector2(-11,-3),h+Vector2(11,-3),h+Vector2(12,0),h+Vector2(-12,0)],lacquer[1])
		c.line(h+Vector2(-11,-2),h+Vector2(11,-2),GOLD[0]))
	layer(func(c) -> void:
		# One leg drawn up, one stretched out.
		limb(c,Vector2(-12,-6),Vector2(12,-4),4.6,3.4,tones("3a3444"))
		c.poly([Vector2(11,-7),Vector2(19,-7),Vector2(20,-1),Vector2(11,-1)],STRAW[0]))
	layer(func(c) -> void:
		limb(c,Vector2(-12,-7),Vector2(2,-19),4.8,4.0,tones("3a3444"))
		limb(c,Vector2(2,-19),Vector2(5,-3),3.8,3.0,tones("3a3444"))
		for k in 3: c.line(Vector2(1,-12+k*3),Vector2(8,-13+k*3),lacquer[1])
		c.poly([Vector2(1,-3),Vector2(10,-3),Vector2(11,0),Vector2(1,0)],STRAW[0]))
	layer(func(c) -> void:
		# The breastplate, laced in rows.
		form(c,[Vector2(-22,-6),Vector2(-21,-32+up),Vector2(-8,-33+up),Vector2(-4,-20),Vector2(-5,-5)],lacquer)
		for k in 5: c.line(Vector2(-21,-28+k*5),Vector2(-6,-28+k*5),INK if k%2==0 else GOLD[0])
		for k in 4: c.line(Vector2(-19+k*4,-26),Vector2(-19+k*4,-23),GOLD[1]))
	head(Vector2(-12,-40),SKIN,"short",HAIR,"dark")
	layer(func(c) -> void:
		var h:=Vector2(-12,-40+up)
		c.poly([h+Vector2(-7,-5),h+Vector2(5,-6),h+Vector2(6,-3),h+Vector2(-7,-1)],WHITE[1])
		c.line(h+Vector2(-7,-4),h+Vector2(5,-5),WHITE[2])
		c.disc(h+Vector2(2,-4),1.6,RED[1]))
	layer(func(c) -> void:
		c.stroke(Vector2(-4,-12),Vector2(36,-24),1.0,.7,STEEL[1])
		c.line(Vector2(-4,-13),Vector2(36,-25),STEEL[2])
		c.stroke(Vector2(-14,-9),Vector2(-5,-12),1.4,1.4,Color("2a242e"))
		c.disc(Vector2(-4,-12),2.2,GOLD[1]))
	arm(Vector2(-16,-28),Vector2(-14,-18),Vector2(-8,-11),tones("3a3444"))
	layer(func(c) -> void: for k in 3: c.line(Vector2(-18,-25+k*3),Vector2(-12,-26+k*3),lacquer[1] if k%2==0 else GOLD[0]))

func _kaede_dress(bound: bool) -> void:
	var rose: Array=tones("c45e78")
	if not bound:
		legs(PALE_SKIN,false,4.0,RED)
		robe(rose,-4,10.0)
		layer(func(c) -> void:
			c.poly([Vector2(-9,-33+up),Vector2(8,-33+up),Vector2(9,-23),Vector2(-9.5,-23)],GOLD[1])
			c.line(Vector2(-9,-33+up),Vector2(7,-33+up),GOLD[2])
			c.line(Vector2(-9,-28),Vector2(8,-28),RED[1])
			c.poly([Vector2(-14,-34+up),Vector2(-8,-33+up),Vector2(-9,-24),Vector2(-15,-26)],GOLD[1])
			c.line(Vector2(-13,-33+up),Vector2(-14,-26),GOLD[0]))
		# Maple leaves scattered over the cloth.
		layer(func(c) -> void: pass)
		for at: Vector2 in [Vector2(-5,-18),Vector2(3,-13),Vector2(-7,-9),Vector2(6,-7),Vector2(0,-38)]:
			for d: Vector2 in [Vector2.ZERO,Vector2(1,0),Vector2(0,1),Vector2(-1,0),Vector2(0,-1)]: main.dot(at+d,GOLD[2] if d==Vector2.ZERO else Color("f0a050"))

## The archer's daughter, free: a rose kimono with maple leaves, a flower in her hair.
func _kaede() -> void:
	_kaede_dress(false)
	head(Vector2(1,-51),PALE_SKIN,"long",HAIR)
	layer(func(c) -> void:
		var h:=Vector2(-4,-57+up)
		for k in 5: c.disc(h+Vector2.from_angle(TAU*k/5.0)*2.0,1.4,Color("f8c8d4"))
		c.dot(h,GOLD[1]))
	var sleeve: Array=tones("c45e78")
	arm(Vector2(3,-41),Vector2(7,-31),Vector2(10,-29+up-(3 if frame==3 else 0)),sleeve,PALE_SKIN,5.4)

## Hung up in silk: only her head is free, and she does not stop pulling at it.
func _kaede_bound() -> void:
	var tug: float=1.0 if frame==3 else 0.0
	head(Vector2(tug,-63),PALE_SKIN,"long",HAIR)
	var silk: Array=[Color("8e8a92"),Color("cfcac4"),Color("f6f2ea")]
	layer(func(c) -> void:
		form(c,[Vector2(-7+tug,-57),Vector2(7+tug,-57),Vector2(12,-46),Vector2(14,-28),Vector2(9,-9),Vector2(1,0),Vector2(-8,-9),Vector2(-14,-28),Vector2(-12,-46)],silk)
		for k in 9:
			var y: float=-54+k*6
			var half: float=12.0*sin(clampf((k+1.5)/10.0,0,1)*PI)+2
			c.line(Vector2(-half,y+3),Vector2(half,y-2+(k%3)*2),silk[0] if k%2 else silk[2])
		# A bit of rose cloth shows through.
		c.poly([Vector2(-3,-36),Vector2(4,-37),Vector2(3,-28),Vector2(-2,-27)],Color("c45e78"))
		c.line(Vector2(-4,-33),Vector2(5,-31),silk[2]))

## Brother Ichirō, an ascetic of the mountain: black cap, a stole with four tufts, a conch shell.
func _ichiro() -> void:
	legs(tones("c8c0b0"),true)
	robe(WHITE,-10,11.5,tones("4a5a78"))
	layer(func(c) -> void:
		c.poly([Vector2(-7,-44+up),Vector2(-3,-44+up),Vector2(-2,-28),Vector2(-6,-28)],Color("b8863a"))
		c.poly([Vector2(3,-44+up),Vector2(7,-44+up),Vector2(6,-28),Vector2(2,-28)],Color("b8863a"))
		for at: Vector2 in [Vector2(-5,-39),Vector2(-4,-32),Vector2(5,-39),Vector2(4,-32)]:
			c.disc(at+Vector2(0,up),2.5,Color("e0713a"))
			c.dot(at+Vector2(-1,-1+up),Color("ffb27a")))
	head(Vector2(1,-52),SKIN,"short",HAIR)
	layer(func(c) -> void:
		c.poly([Vector2(1,-60+up),Vector2(7,-59+up),Vector2(7,-65+up),Vector2(3,-66+up)],Color("1c1a22"))
		c.line(Vector2(2,-65+up),Vector2(3,-61+up),Color("5a5668"))
		c.line(Vector2(-5,-60+up),Vector2(2,-59+up),Color("3a3848")))
	layer(func(c) -> void:
		pole(c,Vector2(-15,0),Vector2(-15,-70))
		for k in 26: c.dot(Vector2(-15,-75)+Vector2.from_angle(TAU*k/26.0)*4.6,GOLD[1 if k<13 else 2])
		for side in [-1,1]: for k in 12: c.dot(Vector2(-15+side*(4+(1 if frame==3 else 0)),-70)+Vector2.from_angle(TAU*k/12.0)*2.0,GOLD[1]))
	arm(Vector2(-5,-41),Vector2(-11,-33),Vector2(-15,-36+up),WHITE)
	layer(func(c) -> void:
		var s:=Vector2(13,-24)
		form(c,[s+Vector2(-6,-3),s+Vector2(0,-6),s+Vector2(6,-2),s+Vector2(8,3),s+Vector2(0,5),s+Vector2(-6,2)],[Color("a07050"),Color("e4c49c"),Color("fbeed4")])
		c.line(s+Vector2(-3,-3),s+Vector2(-2,3),Color("a07050"))
		c.line(s+Vector2(1,-5),s+Vector2(2,4),Color("a07050")))
	arm(Vector2(4,-40),Vector2(9,-31),Vector2(12,-26+up),WHITE)

## The boy Tarō: a head shorter than the others, a fishing rod, one small fish in his bucket.
func _taro() -> void:
	var blue: Array=tones("4c7aa6")
	layer(func(c) -> void:
		var b:=Vector2(-17,0)
		form(c,[b+Vector2(-7,-12),b+Vector2(7,-12),b+Vector2(6,0),b+Vector2(-6,0)],WOOD)
		c.line(b+Vector2(-7,-9),b+Vector2(6,-9),INK)
		c.line(b+Vector2(-6,-3),b+Vector2(5,-3),INK)
		c.stroke(b+Vector2(0,-13),b+Vector2(5,-18-(2 if frame==3 else 0)),1.8,.9,STEEL[1])
		c.poly([b+Vector2(4,-18-(2 if frame==3 else 0)),b+Vector2(9,-22-(2 if frame==3 else 0)),b+Vector2(8,-16-(2 if frame==3 else 0))],STEEL[2]))
	for side in [-1,1]:
		layer(func(c) -> void:
			limb(c,Vector2(side*2.5,-18),Vector2(side*4.5-.5,-2),3.2,2.4,SKIN)
			c.poly([Vector2(side*4.5-3.5,-2),Vector2(side*4.5+4,-2),Vector2(side*4.5+5,0),Vector2(side*4.5-3.5,0)],STRAW[0]))
	layer(func(c) -> void:
		form(c,[Vector2(-6,-36+up),Vector2(5,-36+up),Vector2(8,-22),Vector2(9,-11),Vector2(-9,-11),Vector2(-8,-22)],blue,[[Vector2(-2,-20),Vector2(-3,-11)],[Vector2(4,-20),Vector2(5,-11)]])
		c.line(Vector2(4,-36+up),Vector2(0,-28+up),WHITE[2])
		c.poly([Vector2(-8,-24),Vector2(8,-24),Vector2(8,-20),Vector2(-8,-20)],RED[1])
		c.line(Vector2(-8,-24),Vector2(7,-24),RED[2])
		for at: Vector2 in [Vector2(-5,-31),Vector2(3,-16),Vector2(-6,-15)]: c.line(at,at+Vector2(2,0),WHITE[1]))
	head(Vector2(1,-43),SKIN,"knot",HAIR,"",.96)
	layer(func(c) -> void:
		var tip:=Vector2(40,-82+(3 if frame==3 else 0))
		c.stroke(Vector2(6,-22),tip,1.1,.6,Color("a08a48"))
		c.line(Vector2(6,-23),tip+Vector2(0,-1),Color("d8c888")))
	for y in range(-80+(3 if frame==3 else 0),-38,2): main.dot(Vector2(40+sin(y*.2),y),Color(.92,.95,1,.75))
	arm(Vector2(3,-33),Vector2(7,-26),Vector2(11,-28+up),blue,SKIN,3.6)

## Hana, the courier: a wide hat, leg wraps, a satchel of letters across her chest.
func _hana() -> void:
	var violet: Array=tones("73629a")
	legs(tones("4c4a5e"),true,7.0)
	robe(violet,-15,10.0,tones("d8c48c"))
	layer(func(c) -> void:
		c.stroke(Vector2(-6,-43+up),Vector2(8,-24),1.2,1.2,WOOD[1])
		form(c,[Vector2(3,-28),Vector2(16,-28),Vector2(17,-15),Vector2(2,-15)],tones("935c36"))
		c.poly([Vector2(3,-28),Vector2(16,-28),Vector2(15,-22),Vector2(4,-22)],Color("a86e42"))
		c.disc(Vector2(10,-21),1.3,GOLD[2])
		c.poly([Vector2(6,-32),Vector2(12,-33),Vector2(13,-28),Vector2(6,-28)],WHITE[2])
		c.dot(Vector2(9,-30),RED[1]))
	head(Vector2(1,-51),PALE_SKIN,"long",HAIR)
	straw_hat(Vector2(1,-55),18,12,[Color("94652c"),Color("cf9f52"),Color("f0d08a")])
	layer(func(c) -> void: for k in 2: c.line(Vector2(-3+k*8,-54+up),Vector2(1+k*2,-45+up),RED[1]))
	arm(Vector2(3,-41),Vector2(9,-35),Vector2(16,-40+up-(2 if frame==3 else 0)),violet,PALE_SKIN,4.0)
	layer(func(c) -> void:
		var l:=Vector2(18,-45+up-(2 if frame==3 else 0))
		c.poly([l+Vector2(-3,-4),l+Vector2(6,-6),l+Vector2(7,1),l+Vector2(-2,3)],WHITE[2])
		c.line(l+Vector2(-3,-4),l+Vector2(3,-1),WHITE[0])
		c.line(l+Vector2(3,-1),l+Vector2(6,-6),WHITE[0])
		c.disc(l+Vector2(3,-1),1.2,RED[1]))

## Genzō, the old smith: bare strong arms, a leather apron full of burns, his hammer on the shoulder.
func _genzo() -> void:
	var cloth: Array=tones("5a4a44")
	legs(tones("3c3844"),true,7.0)
	robe(cloth,-13,11.0)
	layer(func(c) -> void:
		form(c,[Vector2(-6,-40+up),Vector2(5,-40+up),Vector2(9,-26),Vector2(9,-9),Vector2(-9,-9),Vector2(-9,-26)],tones("8a5a34"),[[Vector2(-4,-22),Vector2(-5,-9)],[Vector2(4,-22),Vector2(4,-9)]])
		c.line(Vector2(-9,-26),Vector2(9,-26),Color("d8b98a"))
		for at: Vector2 in [Vector2(-3,-33),Vector2(4,-18),Vector2(-6,-14),Vector2(1,-29)]: c.dot(at,Color("3a2016")))
	layer(func(c) -> void:
		pole(c,Vector2(8,-26+up),Vector2(-14,-54+up+(1 if frame==3 else 0)),WOOD,1.4)
		c.poly([Vector2(-23,-55+up),Vector2(-14,-64+up),Vector2(-8,-58+up),Vector2(-17,-49+up)],Color("5c6472"))
		c.line(Vector2(-22,-55+up),Vector2(-14,-63+up),STEEL[2])
		c.line(Vector2(-16,-50+up),Vector2(-9,-57+up),Color("3a4050")))
	head(Vector2(2,-52),SKIN,"old",GREY_HAIR,"white")
	layer(func(c) -> void:
		c.poly([Vector2(-6,-57+up),Vector2(8,-57+up),Vector2(8,-54+up),Vector2(-6,-54+up)],WHITE[2])
		c.line(Vector2(-6,-54+up),Vector2(8,-54+up),WHITE[0])
		c.stroke(Vector2(-6,-55+up),Vector2(-11,-51+up),1.2,.8,WHITE[1]))
	arm(Vector2(4,-40),Vector2(12,-32),Vector2(8,-27+up),SKIN,SKIN,3.8)
