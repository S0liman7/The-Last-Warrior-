extends "res://tools/blow_tool.gd"
## Paints what flies and what falls in a fight into res://art/blows/ (see blow_tool.gd).
## Blades and arrows come in 17 directions, from straight up to straight down (the other half of the
## circle is the same picture, flipped), and once more in gold: that is how they fly back when parried.
const WAYS: int=17

func fill() -> void:
	kinds={"kunai":[60,60,WAYS*2,_kunai],"feather":[46,46,WAYS*2,_feather],"arrow":[56,56,WAYS*2,_arrow],"ice_arrow":[60,60,WAYS*2,_ice_arrow],"spit":[60,60,WAYS*2,_spit],"pin":[64,64,WAYS*2,_pin],
		"web":[44,44,4,_web],"web_drop":[52,64,2,_web_drop],"lid":[66,44,4,_lid],"boulder":[62,62,8,_boulder],"mochi":[42,42,4,_mochi],"venom":[40,40,4,_venom],
		"bell":[74,76,3,_bell],"rock":[62,52,3,_rock],"glaive":[30,96,1,_glaive],"icicle":[32,60,2,_icicle],"debris":[76,70,3,_debris],"plume":[40,62,3,_plume],"skull":[56,56,4,_skull],
		"lantern":[40,60,3,_lantern],"spider":[44,32,4,_spider,true],"claw":[56,56,WAYS,_claw],"sword":[64,64,8,_sword]}

func _aimed(k: int) -> bool:
	turning=aim(k%WAYS)
	return k>=WAYS

func _hoop(c,at: Vector2,r: float,colour: Color) -> void:
	for k in 20: c.dot(at+Vector2.from_angle(k*TAU/20)*r,colour)

## A leaf of steel with a ridge, a grip wound with red cord, a ring and its ribbon.
func _kunai(k: int) -> void:
	var gold: bool=_aimed(k)
	flat(func(c) -> void:
		for j in 4: c.dot(Vector2(-22-j*2,(j%2)*1.0-.5),Color(1,1,1,.5-.1*j))
		c.line(Vector2(-16,0),Vector2(-21,1.5),GOLD[3] if gold else RED[2])
		c.line(Vector2(-16,1),Vector2(-20,3.5),GOLD[2] if gold else RED[1]))
	flat(func(c) -> void:
		_hoop(c,Vector2(-13.5,0),2.6,GOLD[3] if gold else STEEL[3])
		_hoop(c,Vector2(-13.5,0),2.1,GOLD[2] if gold else STEEL[2]),EDGE)
	solid(GOLD if gold else RED,func(c) -> void: c.band(Vector2(-11,0),Vector2(-3,0),1.9,1.9,WHITE),EDGE,1.0,-.2)
	onto(func(c) -> void:
		for x in [-10,-7,-4]: c.line(Vector2(x,-2),Vector2(x+1,2),Color(0,0,0,.45)))
	solid(GOLD if gold else STEEL,func(c) -> void: c.poly([Vector2(15,0),Vector2(5,-4.6),Vector2(0,-3),Vector2(-3,-1.6),Vector2(-3,1.6),Vector2(0,3),Vector2(5,4.6)],WHITE),EDGE,.6,.08)
	onto(func(c) -> void: c.line(Vector2(-2,0),Vector2(11,0),GOLD[1] if gold else STEEL[1]))

func _feather(k: int) -> void:
	var gold: bool=_aimed(k)
	solid(GOLD if gold else FEATHER,func(c) -> void: c.poly([Vector2(17,0),Vector2(12,-3.2),Vector2(3,-5.6),Vector2(-7,-5),Vector2(-14,-2.6),Vector2(-11,0),Vector2(-14,2.8),Vector2(-6,4.6),Vector2(-4,2.4),Vector2(-1,5),Vector2(7,4.2),Vector2(13,2)],WHITE),EDGE,.8)
	onto(func(c) -> void:
		for j in 7:
			c.line(Vector2(9-j*3.4,0),Vector2(6-j*3.4,-4.6),Color(0,0,0,.35))
			c.line(Vector2(9-j*3.4,0),Vector2(6-j*3.4,4.6),Color(0,0,0,.45))
		c.line(Vector2(-10,0),Vector2(14,0),GOLD[1] if gold else Color("8d879c")))
	flat(func(c) -> void: c.line(Vector2(-19,0),Vector2(-11,0),GOLD[2] if gold else Color("a49fae")))

func _arrow(k: int) -> void:
	var gold: bool=_aimed(k)
	flat(func(c) -> void:
		c.band(Vector2(-16,0),Vector2(11,0),1.1,1.1,GOLD[2] if gold else Color("a47d48"))
		c.line(Vector2(-14,-.6),Vector2(10,-.6),GOLD[3] if gold else Color("cda873")),EDGE)
	solid(GOLD if gold else STEEL,func(c) -> void: c.poly([Vector2(20,0),Vector2(11,-3.8),Vector2(13,0),Vector2(11,3.8)],WHITE),EDGE,.6,.1)
	for way: float in [-1.0,1.0]:
		flat(func(c) -> void:
			c.poly([Vector2(-9,way*.8),Vector2(-13,way*4.2),Vector2(-20,way*4.6),Vector2(-16,way*.8)],GOLD[4] if gold else (Color("f4ecd9") if way<0 else Color("cbbfa8")))
			c.line(Vector2(-12,way),Vector2(-15,way*4.0),GOLD[1] if gold else RED[1]),EDGE)

func _ice_arrow(k: int) -> void:
	var gold: bool=_aimed(k)
	flat(func(c) -> void:
		for j in 7: c.dot(Vector2(-20-j*1.4,sin(j*2.1+k)*2.6),Color(ICE[3],.9-.1*j)))
	flat(func(c) -> void:
		c.band(Vector2(-16,0),Vector2(9,0),1.1,1.1,GOLD[2] if gold else ICE[1])
		c.line(Vector2(-14,-.6),Vector2(8,-.6),GOLD[3] if gold else ICE[2]),Color("16263c"))
	for way: float in [-1.0,1.0]: flat(func(c) -> void: c.poly([Vector2(-9,way*.8),Vector2(-14,way*4.6),Vector2(-20,way*4),Vector2(-16,way*.8)],GOLD[4] if gold else (ICE[4] if way<0 else ICE[2])),Color("16263c"))
	solid(GOLD if gold else ICE,func(c) -> void: c.poly([Vector2(22,0),Vector2(14,-5.4),Vector2(8,-2),Vector2(8,2),Vector2(14,5.4)],WHITE),Color("16263c"),.7,.12)
	onto(func(c) -> void: c.line(Vector2(9,0),Vector2(20,0),Color(1,1,1,.6)))

## A ball of water with its drops behind it. What is parried goes back as light.
func _spit(k: int) -> void:
	var gold: bool=_aimed(k)
	var ramp: Array=GOLD if gold else WATER
	for bead: Array in [[Vector2(-15,2),2.6],[Vector2(-20,-2),2.0],[Vector2(-25,1),1.2]]:
		solid(ramp,func(c) -> void: c.disc(bead[0],bead[1],WHITE),Color(0,0,0,0),.4,.1)
	solid(ramp,func(c) -> void: tube(c,[Vector2(5,0),Vector2(-3,0),Vector2(-12,1)],[8.0,6.2,1.0]),Color("10304c"),1.1)
	turning=0.0
	var head:=Vector2(5,0).rotated(aim(k%WAYS))
	flat(func(c) -> void:
		c.disc(head+Vector2(-2.6,-3),1.9,WHITE)
		c.dot(head+Vector2(2,3),Color(1,1,1,.8)))

## A hair pin: a long gold needle, a bead of coral and two little chains.
func _pin(k: int) -> void:
	var gold: bool=_aimed(k)
	flat(func(c) -> void:
		for j in 5: c.dot(Vector2(-25-j*1.6,0),Color(1,1,1,.55-.1*j))
		for way: float in [-1.0,1.0]:
			c.line(Vector2(-15,way*2),Vector2(-20,way*4.6),GOLD[2])
			c.disc(Vector2(-21,way*5),1.2,GOLD[3]))
	solid(GOLD,func(c) -> void: c.poly([Vector2(23,0),Vector2(8,-1.7),Vector2(-11,-2.5),Vector2(-11,2.5),Vector2(8,1.7)],WHITE),EDGE,.7,.1)
	solid(GOLD if gold else RED,func(c) -> void: c.disc(Vector2(-14,0),5.2,WHITE),EDGE)
	flat(func(c) -> void: for j in 5: c.dot(Vector2(-9,0)+Vector2.from_angle(j*TAU/5)*2.4,GOLD[4]))
	turning=0.0
	var bead:=Vector2(-14,0).rotated(aim(k%WAYS))
	flat(func(c) -> void: c.disc(bead+Vector2(-1.6,-1.8),1.3,RED[4]))

## Silk, wound into a ball, with six sticky ends.
func _web(k: int) -> void:
	turning=k*TAU/24
	flat(func(c) -> void:
		for j in 6:
			var way:=Vector2.from_angle(j*TAU/6)
			c.line(way*7,way.rotated(.25)*(15 if j%2 else 13),SILK[2])
			c.disc(way.rotated(.25)*(15 if j%2 else 13),1.5,SILK[3]),Color(.34,.38,.48,.55))
	solid(SILK,func(c) -> void: c.disc(Vector2.ZERO,8.4,WHITE),Color("4d5568"))
	onto(func(c) -> void:
		for j in 3:
			for s in 9:
				var a: float=-1.2+s*.3
				c.dot(Vector2(cos(a)*(3+j*2.4)-2,sin(a)*7.6).rotated(j*1.1),SILK[0]))

## The same, as it hangs down from the roof: a cocoon that has something in it.
func _web_drop(k: int) -> void:
	turning=.06 if k else -.06
	flat(func(c) -> void:
		for x in [-3,0,3]: c.line(Vector2(x*.3,-32),Vector2(x,-12),SILK[1])
		for j in 5:
			var way:=Vector2.from_angle(.35+j*.62)
			c.line(way*8,way*18,SILK[2])
			c.disc(way*18,1.5,SILK[3]),Color(.34,.38,.48,.5))
	solid(SILK,func(c) -> void: c.poly(oval(Vector2(0,1),Vector2(11.5,15)),WHITE),Color("4d5568"))
	onto(func(c) -> void:
		for j in 7: c.line(Vector2(-12,-12+j*4.2),Vector2(12,-9+j*4.2+(j%2)*3),SILK[0])
		c.disc(Vector2(-3,5),2.2,Color(.25,.26,.34,.5))
		c.disc(Vector2(4,6),2.2,Color(.25,.26,.34,.5)))

## The lid of the kettle, seen from the side as it spins.
func _lid(k: int) -> void:
	var high: float=[7.0,10.0,12.0,9.0][k]
	var lean: float=[-.16,-.04,.12,.03][k]
	flat(func(c) -> void:
		for side in 2:
			var from: float=k*TAU/8+side*PI
			for s in 16:
				var a: float=from+s*.11
				c.disc(Vector2(cos(a)*29,sin(a)*(high+6)).rotated(lean),.4+1.3*sin(s/15.0*PI),Color(1,1,1,.62)))
	solid(BRASS,func(c) -> void: c.poly(oval(Vector2(0,2.6),Vector2(22,high),lean),WHITE),EDGE,.8,-.34)
	solid(BRASS,func(c) -> void: c.poly(oval(Vector2(0,0),Vector2(21.5,high),lean),WHITE),Color(0,0,0,0),.9)
	onto(func(c) -> void:
		for s in 56:
			var a: float=s*TAU/56
			c.dot(Vector2(cos(a)*16.5,sin(a)*high*.74).rotated(lean),BRASS[1])
			c.dot(Vector2(cos(a)*16,sin(a)*high*.7-1).rotated(lean),Color(BRASS[4],.5)))
	solid(BRASS,func(c) -> void: c.poly(oval(Vector2(0,-high*.24),Vector2(9.5,high*.5),lean),WHITE),Color(0,0,0,0),.8,.06)
	solid(IRON,func(c) -> void: c.disc(Vector2(0,-high*.5-1),3.6,WHITE),EDGE,.8,.12)

## A piece of the mountain, snow still on one side of it.
func _boulder(k: int) -> void:
	turning=k*TAU/8
	var skin: Array=[Vector2(-24,-5),Vector2(-17,-18),Vector2(-4,-24),Vector2(11,-21),Vector2(21,-11),Vector2(24,4),Vector2(16,18),Vector2(2,24),Vector2(-12,21),Vector2(-22,10)]
	solid(ROCK,func(c) -> void: c.poly(skin,WHITE),EDGE,1.3)
	onto(func(c) -> void:
		c.poly([Vector2(-17,-18),Vector2(-4,-24),Vector2(5,-9),Vector2(-10,-3)],Color(1,1,1,.13))
		c.poly([Vector2(5,-9),Vector2(21,-11),Vector2(24,4),Vector2(9,8)],Color(0,0,0,.16))
		c.poly([Vector2(-10,-3),Vector2(9,8),Vector2(2,24),Vector2(-12,21)],Color(0,0,0,.10)))
	onto(func(c) -> void:
		for way: Array in [[Vector2(5,-9),Vector2(-10,-3),Vector2(-22,8)],[Vector2(5,-9),Vector2(9,8),Vector2(4,22)],[Vector2(9,8),Vector2(23,5)],[Vector2(-10,-3),Vector2(-16,-16)]]:
			for j in way.size()-1:
				c.line(way[j],way[j+1],ROCK[0])
				c.line(way[j]+Vector2(0,1),way[j+1]+Vector2(0,1),Color(1,1,1,.16)))
	onto(func(c) -> void:
		c.poly([Vector2(-25,-5),Vector2(-18,-19),Vector2(-4,-25),Vector2(11,-22),Vector2(14,-16),Vector2(7,-17),Vector2(3,-13),Vector2(-3,-17),Vector2(-9,-10),Vector2(-14,-11),Vector2(-17,-4)],SNOW[2])
		c.poly([Vector2(-25,-5),Vector2(-18,-19),Vector2(-4,-25),Vector2(11,-22),Vector2(6,-19),Vector2(-4,-20),Vector2(-12,-14),Vector2(-19,-8)],SNOW[3]))

## A lump of hot rice dough, never quite round.
func _mochi(k: int) -> void:
	var size: Vector2=[Vector2(13,12),Vector2(12,13.4),Vector2(13,12),Vector2(14.2,11)][k]
	flat(func(c) -> void: for j in 7: c.dot(Vector2.from_angle(j*.9+k*1.7)*(16.0+3.0*chance(j+k*7)),Color(1,1,1,.85)))
	solid(DOUGH,func(c) -> void:
		c.poly(oval(Vector2.ZERO,size),WHITE)
		c.disc(Vector2(size.x*.55*(1 if k%2 else -1),size.y*.5),5.4,WHITE),Color("2a2438"),.9,.1)
	onto(func(c) -> void:
		for s in 8: c.dot(Vector2(-4+s*1.4,3.5+sin(s*.5)*2.4),DOUGH[1])
		c.disc(Vector2(-4.5,-5),2.4,WHITE))

func _venom(k: int) -> void:
	var wide: float=[11.5,10.5,11.5,12.2][k]
	flat(func(c) -> void:
		for drop: Array in [[Vector2(-5,13),1.7],[Vector2(4,15+k%2),2.2],[Vector2(0,17),1.1]]: c.disc(drop[0],drop[1],VENOM[2]),VENOM[0])
	solid(VENOM,func(c) -> void:
		c.poly(oval(Vector2(0,-1),Vector2(wide,22.0-wide)),WHITE)
		c.stroke(Vector2(4,6),Vector2(4,12),2.4,1.2,WHITE)
		c.stroke(Vector2(-5,6),Vector2(-5,10),2.0,1.0,WHITE),Color("16240a"),1.0)
	onto(func(c) -> void:
		for bubble: Array in [[Vector2(3,-3),3.0],[Vector2(-3,3),2.0],[Vector2(6,3),1.4]]:
			_hoop(c,bubble[0]+Vector2(0,[0.0,-1.0,-.5,.5][k]),bubble[1],VENOM[3])
		c.disc(Vector2(-4.5,-6),2.0,WHITE))

## A temple bell: crown, studs, bands, the round plate where the beam strikes it, and a flared rim.
func _bell(k: int) -> void:
	turning=[-.09,0.0,.09][k]
	solid(BRONZE,func(c) -> void: tube(c,[Vector2(-5,-21),Vector2(-4,-28),Vector2(4,-28),Vector2(5,-21)],[2.0,2.2,2.2,2.0]),EDGE)
	solid(BRONZE,func(c) -> void: c.poly([Vector2(-15,-16),Vector2(-10,-22),Vector2(10,-22),Vector2(15,-16),Vector2(18,-2),Vector2(20,11),Vector2(25,18),Vector2(25,22),Vector2(-25,22),Vector2(-25,18),Vector2(-20,11),Vector2(-18,-2)],WHITE),EDGE,.9)
	onto(func(c) -> void:
		for band: Array in [[-10.0,17.0],[2.0,19.0],[14.0,22.0]]:
			c.line(Vector2(-band[1],band[0]),Vector2(band[1],band[0]),BRONZE[0])
			c.line(Vector2(-band[1],band[0]+1),Vector2(band[1],band[0]+1),BRONZE[4])
		for x in [-5.0,5.0]: c.line(Vector2(x,-10),Vector2(x*1.15,2),BRONZE[1])
		for row in 2:
			for x in 3:
				for side: float in [-1.0,1.0]:
					c.disc(Vector2(side*(7.5+x*3.4),-6.6+row*4.4),1.5,BRONZE[1])
					c.disc(Vector2(side*(7.5+x*3.4)-.5,-7.2+row*4.4),.8,BRONZE[4])
		c.disc(Vector2(0,8),4.4,BRONZE[0])
		c.disc(Vector2(0,8),3.2,BRONZE[3])
		c.disc(Vector2(0,8),1.4,BRONZE[1]))
	onto(func(c) -> void: for j in 26: c.dot(Vector2(-20+40*chance(j),-18+38*chance(j+50)),Color("6f9c80",.8)))

## Three stones, none like the other.
func _rock(k: int) -> void:
	stretching=Vector2(1.1,1.16)
	var skins: Array=[[Vector2(-23,-2),Vector2(-15,-15),Vector2(0,-19),Vector2(16,-15),Vector2(23,0),Vector2(16,13),Vector2(-2,17),Vector2(-18,12)],
		[Vector2(-21,4),Vector2(-19,-11),Vector2(-5,-18),Vector2(9,-13),Vector2(22,-9),Vector2(20,8),Vector2(7,16),Vector2(-11,15)],
		[Vector2(-23,-6),Vector2(-9,-17),Vector2(6,-18),Vector2(20,-8),Vector2(21,6),Vector2(10,17),Vector2(-8,14),Vector2(-20,8)]]
	flat(func(c) -> void: for j in 6: c.disc(Vector2(-18+36*chance(j+k*9),-20-4*chance(j+k*5)),1.0,STONE[2]))
	solid(STONE,func(c) -> void: c.poly(skins[k],WHITE),EDGE,1.2)
	# One crack that forks, and the faces it parts.
	var heart: Vector2=[Vector2(4,-6),Vector2(-6,-2),Vector2(5,2)][k]
	var fork: Vector2=[Vector2(-7,2),Vector2(6,4),Vector2(-8,-3)][k]
	var ends: Array=[[2,6,7,4],[1,3,5,6],[3,1,7,5]][k]
	onto(func(c) -> void:
		c.poly([skins[k][ends[0]],heart,fork,skins[k][ends[2]],skins[k][1],skins[k][2]],Color(1,1,1,.10))
		c.poly([heart,skins[k][ends[3]],skins[k][5],skins[k][6],fork],Color(0,0,0,.16))
		for way: Array in [[skins[k][ends[0]],heart],[heart,fork],[fork,skins[k][ends[1]]],[fork,skins[k][ends[2]]],[heart,skins[k][ends[3]]]]:
			var bend: Vector2=(way[0] as Vector2).lerp(way[1],.5)+Vector2(way[1].y-way[0].y,way[0].x-way[1].x)*.12
			for piece: Array in [[way[0],bend],[bend,way[1]]]:
				c.line(piece[0],piece[1],STONE[0])
				c.line(piece[0]+Vector2(1,1),piece[1]+Vector2(1,1),Color(1,1,1,.13)))
	onto(func(c) -> void: for j in 9: c.dot(Vector2(-16+32*chance(j*3+k),-12+24*chance(j*5+k)),STONE[0] if j%2 else STONE[4]))

## A spear of the snow guard: black shaft, silver rings, a blade like ice.
func _glaive(_k: int) -> void:
	solid(IRON,func(c) -> void: c.band(Vector2(0,-46),Vector2(0,9),2.0,2.0,WHITE),EDGE,.4,.1)
	onto(func(c) -> void: for y in [-40,-28,-16,-4,6]: c.line(Vector2(-3,y),Vector2(3,y),STEEL[4]))
	flat(func(c) -> void:
		for x in 3: c.line(Vector2(-3+x,6),Vector2(-9+x*2,-2-x*2),RED[2] if x%2 else RED[3]),EDGE)
	solid(ICE,func(c) -> void: c.poly([Vector2(-2.6,8),Vector2(-6.4,16),Vector2(-4.6,27),Vector2(1,37),Vector2(4.4,24),Vector2(3.4,8)],WHITE),Color("16263c"),.7,.1)
	onto(func(c) -> void: c.line(Vector2(1,10),Vector2(0,32),Color(1,1,1,.85)))

func _icicle(k: int) -> void:
	var lean: float=-2.0 if k else 2.0
	solid(ICE,func(c) -> void: c.poly([Vector2(-10,-25),Vector2(-4,-22),Vector2(0,-26),Vector2(5,-22),Vector2(10,-25),Vector2(7.5,-8),Vector2(4,9),Vector2(lean,27),Vector2(-3.5,9),Vector2(-7.5,-8)],WHITE),Color("16263c"),.8,.06)
	onto(func(c) -> void:
		c.line(Vector2(-3,-20),Vector2(0,20),Color(1,1,1,.8))
		c.line(Vector2(3,-20),Vector2(2,8),Color(ICE[0],.7))
		for y in [-14,-4,5]: c.line(Vector2(-7+y*.1,y),Vector2(-2,y+2),Color(ICE[1],.6)))

## A burning beam of the castle.
func _debris(k: int) -> void:
	glow(FIRE,func(c) -> void:
		for j in 5:
			var x: float=-18+j*9
			var high: float=17.0+11.0*chance(j*3+k*11)
			tube(c,[Vector2(x,-5),Vector2(x+2*sin(k*2.1+j),-6-high*.5),Vector2(x+4*sin(k*2.1+j*1.7),-6-high)],[6.6,4.6,.7]),1.15)
	solid(WOOD,func(c) -> void:
		c.poly([Vector2(-25,-5),Vector2(-20,-8),Vector2(4,-10),Vector2(22,-11),Vector2(26,-5),Vector2(24,6),Vector2(8,7),Vector2(-16,11),Vector2(-24,8),Vector2(-27,2)],WHITE),EDGE,.9,-.16)
	onto(func(c) -> void:
		for y in [-5,0,5]: c.line(Vector2(-24,y+2),Vector2(24,y-2),Color(0,0,0,.35))
		for way: Array in [[Vector2(-18,-4),Vector2(-12,0),Vector2(-14,5)],[Vector2(-2,-8),Vector2(2,-2),Vector2(0,3),Vector2(5,6)],[Vector2(14,-8),Vector2(12,-2),Vector2(17,2)]]:
			for j in way.size()-1:
				c.line(way[j],way[j+1],FIRE[2])
				c.line(way[j]+Vector2(1,0),way[j+1]+Vector2(1,0),FIRE[3] if k!=1 else FIRE[1])
		c.disc(Vector2(22,-3),2.6,WOOD[4])
		c.disc(Vector2(22,-3),1.2,WOOD[1]))

## A feather of the tengu that sways as it falls.
func _plume(k: int) -> void:
	turning=[-.42,0.0,.42][k]
	solid(FEATHER,func(c) -> void: c.poly([Vector2(0,26),Vector2(-3.6,17),Vector2(-6.4,3),Vector2(-6,-9),Vector2(-3,-19),Vector2(0,-23),Vector2(3,-20),Vector2(6.4,-9),Vector2(6.8,0),Vector2(4,3),Vector2(6,8),Vector2(3.6,17)],WHITE),EDGE,.8)
	onto(func(c) -> void:
		for j in 9:
			c.line(Vector2(0,20-j*4.4),Vector2(-6,15-j*4.4),Color(0,0,0,.38))
			c.line(Vector2(0,20-j*4.4),Vector2(6,15-j*4.4),Color(0,0,0,.38))
		c.line(Vector2(0,-20),Vector2(0,24),Color("8d879c")))
	flat(func(c) -> void: c.line(Vector2(0,-29),Vector2(0,-21),Color("a49fae")))

## One of the unburied: a skull with a green light in it.
func _skull(k: int) -> void:
	turning=[-.42,-.14,.14,.42][k]
	stretching=Vector2(1.24,1.2)
	solid(BONE,func(c) -> void:
		c.poly([Vector2(-9,5),Vector2(9,5),Vector2(8,15),Vector2(5,18),Vector2(-5,18),Vector2(-8,15)],WHITE)
		c.poly(oval(Vector2(0,-5),Vector2(17,15.5)),WHITE)
		c.poly([Vector2(-15,0),Vector2(15,0),Vector2(11,9),Vector2(-11,9)],WHITE),EDGE,1.0,.06)
	onto(func(c) -> void:
		for x: float in [-7.0,7.0]:
			c.poly(oval(Vector2(x,-2),Vector2(5,5)),Color("160f14"))
			c.disc(Vector2(x+.5,-2),2.3,GREEN_FIRE[1])
			c.disc(Vector2(x+.5,-2.4),1.2,GREEN_FIRE[3])
		c.poly([Vector2(0,1),Vector2(2.6,6.4),Vector2(-2.6,6.4)],Color("160f14"))
		c.line(Vector2(-8,10.5),Vector2(8,10.5),Color("2a1e1a"))
		for x in [-6,-3,0,3,6]: c.line(Vector2(x,8.5),Vector2(x,15),Color("3a2c22"))
		for way: Array in [[Vector2(3,-20),Vector2(6,-14),Vector2(4,-10)],[Vector2(6,-14),Vector2(11,-13)]]:
			for j in way.size()-1: c.line(way[j],way[j+1],BONE[0]))

## A paper lantern of the parade: caps of black wood, ribs of bamboo, a red tassel.
func _lantern(k: int) -> void:
	turning=[-.16,0.0,.16][k]
	shine(Vector2(0,0),19,LAMP[2],.34)
	flat(func(c) -> void:
		for x in [-1,1]: c.line(Vector2(x,15),Vector2(x+(k-1)*-1.5,24),RED[2])
		c.disc(Vector2(0,16),1.8,RED[3]),EDGE)
	glow(LAMP,func(c) -> void: c.poly([Vector2(-7,-12),Vector2(7,-12),Vector2(10.5,-7),Vector2(11.5,0),Vector2(10.5,7),Vector2(7,12),Vector2(-7,12),Vector2(-10.5,7),Vector2(-11.5,0),Vector2(-10.5,-7)],WHITE),2.2,Color("4a2210"))
	onto(func(c) -> void:
		for y in [-8,-4,0,4,8]: c.line(Vector2(-12,y),Vector2(12,y),Color(.62,.3,.1,.42))
		c.disc(Vector2(0,0),3.4,Color("b8382a"))
		c.disc(Vector2(0,0),1.6,LAMP[3]))
	flat(func(c) -> void:
		c.band(Vector2(0,-16),Vector2(0,-12),7,8,Color("241612"))
		c.band(Vector2(0,12),Vector2(0,15),8,7,Color("241612"))
		c.line(Vector2(-4,-16),Vector2(0,-21),Color("5a4030"))
		c.line(Vector2(4,-16),Vector2(0,-21),Color("5a4030"))
		c.line(Vector2(-6,-15),Vector2(6,-15),Color("5c4636")))

## One of her children: eight legs in four steps, a yellow band, red eyes.
func _spider(k: int) -> void:
	for front in 2:
		flat(func(c) -> void:
			for j in 4:
				var beat: float=sin(k*PI*.5+j*1.9+front*PI)
				var hip:=Vector2(-4+j*3.4,-10)
				var knee:=Vector2(-15+j*10.5+beat*2.0,-18-absf(beat))
				var foot:=Vector2(-19+j*13.0+beat*3.0,-1-maxf(0.0,beat)*3.0)
				var tone: Color=Color("4a3c34") if front else Color("241b18")
				c.line(hip,knee,tone)
				c.line(knee,foot,tone)
				c.dot(knee,Color("8a6a3a")))
	solid([Color("15100f"),Color("2b2220"),Color("463833"),Color("6c5850")],func(c) -> void: c.poly(oval(Vector2(-5,-11),Vector2(8.4,6.8),-.15),WHITE),Color("0a0708"))
	solid([Color("15100f"),Color("2b2220"),Color("463833"),Color("6c5850")],func(c) -> void: c.disc(Vector2(6,-9.5),4.6,WHITE),Color("0a0708"))
	onto(func(c) -> void:
		c.line(Vector2(-7,-17),Vector2(-8,-6),Color("e0b44a"))
		c.line(Vector2(-6,-17),Vector2(-7,-6),Color("a87c2a"))
		c.line(Vector2(-11,-14),Vector2(-11,-8),Color("e0b44a"))
		c.disc(Vector2(7.5,-10.5),1.0,Color("ff5a44"))
		c.dot(Vector2(9.5,-9),Color("ff9a80")))
	flat(func(c) -> void:
		c.line(Vector2(9,-7),Vector2(11,-5),Color("0a0708"))
		c.line(Vector2(7,-6),Vector2(9,-4),Color("0a0708")))

## The claw at the end of the chain: three hooks of old iron.
func _claw(k: int) -> void:
	turning=aim(k)
	for hook: Array in [[-1.0,IRON],[1.0,IRON],[0.0,STEEL]]:
		var side: float=hook[0]
		solid(hook[1],func(c) -> void:
			if side==0.0: tube(c,[Vector2(-4,0),Vector2(8,0),Vector2(17,0)],[3.4,2.4,.6])
			else: tube(c,[Vector2(-4,side*1.5),Vector2(3,side*8.5),Vector2(10,side*9),Vector2(16,side*4)],[3.2,2.8,2.2,.6]),EDGE,.8,.1)
	solid(BRASS,func(c) -> void: c.band(Vector2(-9,0),Vector2(-3,0),4.2,4.2,WHITE),EDGE,.8)
	onto(func(c) -> void: c.line(Vector2(-6,-5),Vector2(-6,5),BRASS[0]))

## His short sword as it spins: eight turns of it, with the light it leaves behind.
func _sword(k: int) -> void:
	turning=k*TAU/8
	flat(func(c) -> void:
		for s in 14:
			var a: float=-.16-s*.09
			c.disc(Vector2.from_angle(a)*23,2.0*(1.0-s/14.0),Color(1,1,1,.62*(1.0-s/14.0)))
			c.disc(Vector2.from_angle(a+PI)*13,1.3*(1.0-s/14.0),Color(1,1,1,.4*(1.0-s/14.0))))
	solid(RED,func(c) -> void: c.band(Vector2(-15,0),Vector2(-4,0),2.5,2.5,WHITE),EDGE,.7,-.2)
	onto(func(c) -> void: for x in [-14,-11,-8,-5]: c.line(Vector2(x,-3),Vector2(x+2,3),Color(.1,.06,.08,.8)))
	solid(GOLD,func(c) -> void: c.band(Vector2(-4,0),Vector2(-2,0),5,5,WHITE),EDGE,.5,-.1)
	solid(STEEL,func(c) -> void: c.poly([Vector2(-2,-2.6),Vector2(20,-2.2),Vector2(25,1),Vector2(20,2.4),Vector2(-2,2.6)],WHITE),EDGE,.5,.14)
	onto(func(c) -> void: c.line(Vector2(0,1),Vector2(21,1),STEEL[1]))
