extends "res://tools/blow_tool.gd"
## Paints what rises, runs and bursts in a fight into res://art/blows/ (see blow_tool.gd): fire, water,
## ice, lightning, wind and smoke, the hands out of the ground, the wave, the marchers of the parade.
## Whatever runs along the floor runs to the right. What rises is painted in full height; the game shows
## as much of its top as has come out of the ground.
const CLOUD: Array[Color]=[Color("aebccb"),Color("ccd7e2"),Color("e6edf3"),Color("ffffff")]
const SMOKE: Array[Color]=[Color("15131b"),Color("211f29"),Color("312e3b"),Color("474353")]
const INK_WATER: Array[Color]=[Color("070d18"),Color("0e1a2c"),Color("183050"),Color("2c5580")]
const BOLT: Array[Color]=[Color("e0a428"),Color("ffdc5c"),Color("fff3b4"),Color("ffffff")]

func fill() -> void:
	kinds={"flame":[32,50,6,_flame,true],"fire_low":[66,40,4,_fire.bind(44,26),true],"fire_run":[72,58,4,_fire.bind(50,44),true],"fire_tall":[76,76,4,_fire.bind(54,60),true],
		"wisp":[38,56,6,_ghost_fire.bind(FIRE,8.0,20.0)],"foxfire":[42,64,6,_ghost_fire.bind(FOX,9.5,23.0)],"foxlight":[26,46,6,_ghost_fire.bind(FOX,5.2,14.0)],"fireball":[56,92,4,_falling_fire.bind(FIRE)],"foxfall":[56,92,4,_falling_fire.bind(FOX)],
		"foxfly":[72,72,34,_flying_fire.bind(FOX)],"burst":[116,116,6,_burst.bind(46.0)],"burst_big":[140,140,6,_burst.bind(56.0)],"snap":[168,128,4,_snap],
		"ice_run":[62,50,4,_ice_run,true],"stone_run":[66,56,4,_stone_run.bind(46,40),true],"stone_low":[58,44,4,_stone_run.bind(38,30),true],"water_run":[76,56,4,_sea.bind(24.0,38.0),true],"water_low":[60,42,4,_sea.bind(18.0,28.0),true],"shade_run":[56,46,4,_shade_run,true],
		"crescent":[64,74,6,_crescent.bind(30.0),true],"crescent_low":[66,46,6,_crescent.bind(17.0,1.7),true],"whirl":[72,70,6,_whirl.bind(50.0),true],"whirl_low":[68,48,6,_whirl.bind(30.0),true],"gale":[56,48,3,_gale],
		"crystal":[22,124,3,_crystal,true],"jet":[26,136,4,_jet,true],"stake":[30,72,3,_stake,true],
		"frost":[15,15,4,_frost],"puff":[52,52,6,_puff.bind(CLOUD)],"smoke":[56,56,3,_smoke],
		"bolt":[76,120,8,_bolt,true],"strike":[96,40,3,_strike,true],"moonbeam":[72,460,2,_moonbeam,true],"current":[60,36,6,_current,true],"creep":[18,18,4,_creep,true],"orb":[92,92,4,_orb],
		"bone_hand":[76,112,4,_bone_hand,true],"sea_hand":[78,106,4,_sea_hand,true],"fox_tail":[64,122,4,_fox_tail,true],"palm":[92,118,3,_palm,true],"wave":[184,112,4,_sea.bind(60.0,90.0),true],
		"ribs":[104,166,1,_ribs,true],"coil":[80,74,4,_coil,true],"kasa":[46,62,4,_kasa,true],"chochin":[46,62,4,_chochin,true],"drum":[46,62,4,_drum,true],"faceless":[54,66,4,_faceless,true],
		"puddle":[80,18,3,_puddle.bind(VENOM,33.0),true],"dough":[104,18,3,_puddle.bind(DOUGH,43.0),true],"splash":[92,54,3,_splash.bind(VENOM,33.0,34.0),true],"dough_splash":[116,48,3,_splash.bind(DOUGH,43.0,30.0),true],"rubble":[136,74,3,_rubble,true],
		"slab":[30,52,4,_slab,true],"kettle":[132,92,1,_kettle,true]}

# --- Fire ---------------------------------------------------------------------------------------------
## One tongue of fire out of the ground.
func _flame(k: int) -> void:
	var s: float=k*TAU/6.0
	var high: float=38.0+6.0*sin(s*2.0)
	glow(FIRE,func(c) -> void:
		tube(c,[Vector2(0,-4),Vector2(sin(s)*2.2,-high*.38),Vector2(sin(s+1.1)*4,-high*.72),Vector2(sin(s+1.9)*5.5,-high)],[8.6,7.2,3.8,.6])
		tube(c,[Vector2(4,-6),Vector2(8+sin(s+2.0)*2,-high*.3),Vector2(9+sin(s+2.6)*3,-high*.52)],[4.6,2.8,.5])
		tube(c,[Vector2(-4,-5),Vector2(-8+sin(s+4.0)*2,-high*.24),Vector2(-9+sin(s+4.4)*3,-high*.4)],[4.2,2.6,.5]),1.7)
	flat(func(c) -> void: for j in 3: c.disc(Vector2(sin(j*2.4+s)*9,-high*.5-fposmod(j*13.0+k*7.0,high*.5)),.9,FIRE[3]))

## A front of flames that runs over the ground; their tips hang back.
func _fire(k: int,wide: float,high: float) -> void:
	glow(FIRE,func(c) -> void:
		var count: int=int(wide/9.0)
		for j in count+1:
			var x: float=-wide*.5+4+j*(wide-8)/count
			var tall: float=high*(.5+.5*absf(sin(j*1.9+k*PI*.5)))*(.62+.38*float(j)/count)
			tube(c,[Vector2(x,-3),Vector2(x-high*.08,-tall*.5),Vector2(x-high*.26,-tall)],[7.0,4.8,.7]),1.5+high*.045)
	# Darker tongues in front of it, so that it is not one pale heap.
	flat(func(c) -> void:
		for j in int(wide/13.0):
			var x: float=-wide*.5+10+j*13.0+3.0*sin(k*1.6+j)
			var tall: float=high*(.26+.2*chance(j*3+k))
			tube(c,[Vector2(x,-1),Vector2(x-2,-tall*.6),Vector2(x-high*.12,-tall)],[2.6,1.8,.5],FIRE[2])
			tube(c,[Vector2(x+4,-1),Vector2(x+3,-tall*.4)],[1.6,.5],FIRE[1]))
	flat(func(c) -> void:
		for j in 6: c.disc(Vector2(-wide*.5+fposmod(j*17.0-k*9.0,wide)-6,-high*(.35+.6*chance(j+k*3))),.9 if j%2 else 1.3,FIRE[3]))

## A small fire that hangs in the air and leans a little.
func _ghost_fire(k: int,ramp: Array,r: float,tail: float) -> void:
	var s: float=k*TAU/6.0
	shine(Vector2(0,-r*.4),r*2.3,ramp[2],.42)
	glow(ramp,func(c) -> void:
		c.disc(Vector2.ZERO,r,WHITE)
		tube(c,[Vector2(0,-2),Vector2(sin(s)*3,-tail*.55),Vector2(sin(s+1.2)*5.5,-tail)],[r*.95,r*.52,.5])
		tube(c,[Vector2(r*.5,-1),Vector2(r*.95+sin(s+2.4),-r*1.25)],[r*.46,.5])
		tube(c,[Vector2(-r*.5,-1),Vector2(-r*1.0+sin(s+4.0),-r*1.05)],[r*.46,.5]),1.5)
	flat(func(c) -> void: c.disc(Vector2(sin(s+.6)*6,-tail-3-k%3*2),1.0,ramp[2]))

## Fire that comes down from above, its tail high over it.
func _falling_fire(k: int,ramp: Array) -> void:
	var s: float=k*TAU/4.0
	shine(Vector2(0,0),27,ramp[2],.4)
	glow(ramp,func(c) -> void:
		c.disc(Vector2(0,0),13,WHITE)
		tube(c,[Vector2(0,0),Vector2(sin(s)*3,-20),Vector2(sin(s+1.3)*5,-41)],[12.4,7.4,.6])
		tube(c,[Vector2(-7,-2),Vector2(-11+sin(s+2.0)*2,-15),Vector2(-12+sin(s+2.6)*3,-27)],[5.6,3.4,.5])
		tube(c,[Vector2(7,-2),Vector2(11+sin(s+4.0)*2,-13),Vector2(13+sin(s+4.6)*3,-23)],[5.6,3.2,.5]),2.3)
	flat(func(c) -> void: for j in 4: c.disc(Vector2(sin(j*2.1+k)*13,-22-j*5-k%2*3),1.0 if j%2 else 1.6,ramp[2+j%2]))

## Foxfire on its way: a head, and a tail that streams behind it. Two beats for each of 17 directions.
func _flying_fire(k: int,ramp: Array) -> void:
	turning=aim(k%17)
	var s: float=1.0 if k>=17 else -1.0
	shine(Vector2(4,0),19,ramp[2],.42)
	glow(ramp,func(c) -> void:
		c.disc(Vector2(5,0),9.6,WHITE)
		tube(c,[Vector2(4,0),Vector2(-10,s*2.2),Vector2(-28,-s*3.2)],[9.2,5.2,.5])
		tube(c,[Vector2(1,-5),Vector2(-9,-9-s),Vector2(-19,-9+s*2)],[4.6,2.6,.5])
		tube(c,[Vector2(1,5),Vector2(-8,9-s),Vector2(-16,10+s*2)],[4.6,2.6,.5]),1.7)
	flat(func(c) -> void:
		c.disc(Vector2(-31,s*2),1.2,ramp[2])
		c.disc(Vector2(-24,-s*7),.9,ramp[3]))

## A fire bursts: a white heart, a flower of flames, then rags of it and smoke.
func _burst(k: int,r: float) -> void:
	var size: float=[.5,.78,.95,1.0,1.02,1.05][k]*r
	if k>=2:
		flat(func(c) -> void:
			for j in 11:
				var a: float=j*TAU/11+.3
				c.disc(Vector2.from_angle(a)*size*.84,r*(.17-.018*k)*(.8+.5*chance(j)),Color(SMOKE[2],.62 if k<4 else .4)))
	if k<5:
		glow(FIRE,func(c) -> void:
			var lobes: int=13
			for j in lobes:
				var a: float=(j+.5*chance(j))*TAU/lobes+k*.09
				var reach: float=size*(.74+.28*chance(j*3+1))
				var from: float=size*[0.0,0.0,.34,.6,.78][k]
				var thick: float=r*[.34,.27,.19,.13,.07][k]*(.72+.5*chance(j*5))
				tube(c,[Vector2.from_angle(a)*from,Vector2.from_angle(a+.05)*lerpf(from,reach,.6),Vector2.from_angle(a+.2)*reach],[thick,thick*.95,.6])
			if k<2: c.disc(Vector2.ZERO,size*.6,WHITE),[2.8,r*.1,r*.066,1.9,1.2][k])
	if k in [1,2]:
		# Flames roll through it.
		onto(func(c) -> void:
			for j in 9:
				var a: float=j*TAU/9+k*.5
				tube(c,[Vector2.from_angle(a)*size*.3,Vector2.from_angle(a+.5)*size*.5,Vector2.from_angle(a+.7)*size*.66],[.8,r*.05,.5],FIRE[2] if j%2 else FIRE[3]))
	flat(func(c) -> void:
		for j in 16:
			var a: float=j*TAU/16+.17
			var far: float=size*(.82+.3*chance(j+k*5))
			if k>=1: c.disc(Vector2.from_angle(a)*far,1.7-.2*k,FIRE[3] if j%2 else FIRE[2]))

## A ring that snaps shut: short strokes toward its middle. Grey, so that the game can give it a colour.
func _snap(k: int) -> void:
	var size: float=[1.0,.74,.46,.2][k]
	flat(func(c) -> void:
		for j in 26:
			var a: float=j*TAU/26+k*.06
			var way:=Vector2(cos(a)*76,sin(a)*57)
			var long: float=.16 if j%2 else .27
			c.stroke(way*size,way*maxf(size-long,.02),2.1 if j%2 else 2.9,.5,Color(.86,.86,.86)))
	flat(func(c) -> void:
		for j in 26:
			var a: float=j*TAU/26+k*.06
			var way:=Vector2(cos(a)*76,sin(a)*57)
			c.line(way*size,way*maxf(size-.12,.02),WHITE))
	if k==3:
		flat(func(c) -> void:
			for j in 8:
				var way:=Vector2.from_angle(j*TAU/8+.2)
				c.stroke(way*4,way*(34 if j%2 else 22),3.4,.5,WHITE))

# --- Stone, ice and shade along the ground ------------------------------------------------------------------
## Ice that breaks out of the ground in a row, leaning the way it runs.
func _ice_run(k: int) -> void:
	for j in 6:
		var x: float=[-20.0,-13.0,18.0,-4.0,11.0,4.0][j]
		var tall: float=(15.0+24.0*(.5+.5*sin(j*2.3+k*PI*.5)))*(.7+.3*(x+20.0)/40.0)
		var lean: float=tall*.34
		solid(ICE,func(c) -> void: c.poly([Vector2(x-5,0),Vector2(x-4+lean*.6,-tall*.62),Vector2(x+lean+1,-tall),Vector2(x+4+lean*.5,-tall*.5),Vector2(x+5,0)],WHITE),Color("16263c"),.8,.04)
		onto(func(c) -> void: c.line(Vector2(x,-2),Vector2(x+lean,-tall+3),Color(1,1,1,.55)))
	flat(func(c) -> void:
		for j in 9: c.disc(Vector2(-27+j*6.6,-1-2*chance(j+k)),2.0+1.6*chance(j*3+k),SNOW[3 if j%2 else 2])
		for j in 7: c.dot(Vector2(-24+50*chance(j*7+k*3),-12-30*chance(j*5+k*11)),WHITE))

## The ground itself that is thrown up: slabs, pebbles, dust.
func _stone_run(k: int,wide: float,high: float) -> void:
	flat(func(c) -> void: for j in 7: c.disc(Vector2(-wide*.62+j*wide*.2,-4-3*chance(j+k)),4.0+3.0*chance(j*2+k),Color(SOIL[3],.55)))
	for j in 5:
		var x: float=[-.36,.34,-.14,.18,.02][j]*wide
		var up: float=high*(.52+.46*absf(sin(j*1.7+k*PI*.25)))*(.8+.2*(j%2))
		var turn: float=(x/wide)*1.1+.22*sin(k*1.6+j)
		var size:=Vector2(wide*.15,up*.5)
		solid(STONE if j%2 else ROCK,func(c) -> void: c.poly(turned([Vector2(-size.x,size.y+6),Vector2(-size.x*.9,-size.y*.5),Vector2(-size.x*.2,-size.y),Vector2(size.x*.8,-size.y*.7),Vector2(size.x,size.y+6)],turn,Vector2(x,-up*.5)),WHITE),EDGE,1.1,.04)
	flat(func(c) -> void:
		for j in 9: c.disc(Vector2(-wide*.5+wide*chance(j*3+k*7),-high*(.45+.62*chance(j*5+k*3))),1.1+.8*chance(j),STONE[2+j%2]),EDGE)
	flat(func(c) -> void:
		for j in 9: c.disc(Vector2(-wide*.5+j*wide*.125,-1),2.6+1.2*chance(j+k*2),SOIL[1+j%2])
		for j in 6: c.dot(Vector2(-wide*.45+j*wide*.18,-3),SOIL[3]))

## Shadow that burns along the floor; something in it looks back.
func _shade_run(k: int) -> void:
	glow([SHADE[2],SHADE[1],SHADE[1],SHADE[0]],func(c) -> void:
		for j in 5:
			var x: float=-15+j*7.5
			var tall: float=34.0*(.5+.5*absf(sin(j*1.8+k*PI*.5)))*(.66+.085*j)
			tube(c,[Vector2(x,-5),Vector2(x-3,-tall*.5),Vector2(x-10,-tall)],[7.0,5.0,.6]),1.3,Color(SHADE[4],.9))
	flat(func(c) -> void:
		for x in [5,12]:
			c.disc(Vector2(x,-13+(k%2)),1.7,SHADE[4])
			c.dot(Vector2(x,-13+(k%2)),WHITE)
		for j in 5: c.disc(Vector2(-22+44*chance(j+k*3),-18-20*chance(j*3+k)),1.0,SHADE[3]))

# --- Water --------------------------------------------------------------------------------------------
## A wave that runs to the right: a long back, a hollow face, and claws of foam along its crest.
func _sea(k: int,w: float,h: float) -> void:
	var s: float=k*TAU/4.0
	var big: bool=w>40.0
	var back: Array=[Vector2(-1.46,0),Vector2(-1.12,-.06),Vector2(-.84,-.2),Vector2(-.58,-.42),Vector2(-.32,-.68),Vector2(-.04,-.88),Vector2(.26,-.99),Vector2(.56,-1.0),Vector2(.8,-.92),Vector2(.97,-.76),Vector2(1.0,-.6)]
	var hollow: Array=[Vector2(.88,-.68),Vector2(.7,-.74),Vector2(.52,-.7),Vector2(.38,-.58),Vector2(.3,-.4),Vector2(.32,-.2),Vector2(.46,0)]
	var skin: Array=(back+hollow).map(func(p: Vector2) -> Vector2: return Vector2(p.x*w,p.y*h)+(Vector2(0,sin(s+p.x*2.0)*1.6) if p.y<-.1 else Vector2.ZERO))
	solid(SEA.slice(0,4),func(c) -> void: c.poly(skin,WHITE),Color("081422"),1.0,-.04)
	# The water that is drawn up the back, in stripes that follow its bend.
	onto(func(c) -> void:
		var stripes: int=6 if big else 3
		for j in stripes:
			var from:=Vector2(-1.3+j*(1.4/stripes),-.02)
			var to:=Vector2(-.1+j*(.9/stripes),-.9+j*(.05/stripes)*3.0)
			var bend:=Vector2(lerpf(from.x,to.x,.62),-.18)
			var last:=Vector2.ZERO
			for t in 25:
				var u: float=t/24.0
				var at: Vector2=from.lerp(bend,u).lerp(bend.lerp(to,u),u)*Vector2(w,h)+Vector2(sin(s+u*6.0)*1.0,0)
				if t>0:
					c.line(last,at,SEA[4] if (j+k)%3 else SEA[3])
					if big: c.line(last+Vector2(1,1),at+Vector2(1,1),SEA[1])
				last=at)
	# The hollow under the crest is darkest.
	onto(func(c) -> void: for p: Vector2 in hollow.slice(1,6): c.disc(p*Vector2(w,h)+Vector2(-2,1),3.0 if big else 1.6,Color(SEA[0],.55)))
	# Foam: round heads along the crest, and from each of them a claw that reaches down.
	var crest: Array=[Vector2(-.16,-.82),Vector2(.06,-.95),Vector2(.3,-1.02),Vector2(.54,-1.03),Vector2(.76,-.96),Vector2(.93,-.82),Vector2(1.01,-.64)]
	solid([SEA[4],Color("d4ecf8"),WHITE],func(c) -> void:
		for j in crest.size():
			var at: Vector2=crest[j]*Vector2(w,h)+Vector2(sin(s+j*1.3)*1.5,cos(s+j*1.7)*1.5)
			var r: float=(4.0+1.8*chance(j*2+1))*(1.0 if big else .52)
			c.disc(at,r,WHITE)
			if j>=2:
				var way:=Vector2(.35+j*.08,1.0).normalized().rotated(.35*sin(s+j*2.0))
				tube(c,[at,at+way*r*1.5,at+way.rotated(-.7)*r*2.5],[r*.72,r*.48,.5]),Color("1b3c58"),.9,.1)
	flat(func(c) -> void:
		for j in (9 if big else 5):
			var far:=Vector2(.7+.62*chance(j*3+k*5),-1.06+.66*chance(j*7+k*3))
			c.disc(far*Vector2(w,h),(1.5 if j%3==0 else .9)*(1.0 if big else .8),WHITE))
	# The white water at its foot.
	solid([SEA[4],Color("d4ecf8"),WHITE],func(c) -> void:
		var count: int=int(w*1.9/(6.0 if big else 4.5))
		for j in count:
			c.disc(Vector2(-w*1.4+j*w*1.9/count,-1-1.4*absf(sin(j*1.9+s))),(2.5+2.0*chance(j+k*2))*(1.0 if big else .7),WHITE),Color(0,0,0,0),.8)

## A column of water that shoots up, with a crown of foam.
func _jet(k: int) -> void:
	var s: float=k*TAU/4.0
	solid(WATER,func(c) -> void:
		var left: Array=[]
		var right: Array=[]
		for j in 15:
			var y: float=-j*9.0
			left.append(Vector2(-7.0+1.3*sin(j*1.1-s),y))
			right.push_front(Vector2(7.0+1.3*sin(j*1.3-s+2.0),y))
		c.poly(left+right,WHITE),Color("10304c"),1.0)
	onto(func(c) -> void:
		for j in 9:
			var y: float=-fposmod(j*16.0+k*12.0,118.0)
			c.line(Vector2(-4+j%3*4,y),Vector2(-4+j%3*4,y-9),WATER[4] if j%2 else WATER[0]))
	solid([WATER[3],Color("d8f2ff"),WHITE],func(c) -> void:
		for j in 6: c.disc(Vector2(-7.5+j*3.0,-121-4*absf(sin(j*1.7+s))),3.6+1.2*chance(j+k),WHITE),Color("10304c"),.8)
	flat(func(c) -> void: for j in 5: c.disc(Vector2(-11+22*chance(j+k*3),-124-10*chance(j*3+k)),1.0,WHITE))

# --- What stands up out of the ground --------------------------------------------------------------------
func _crystal(k: int) -> void:
	var tip: float=[-1.0,2.0,0.0][k]
	solid(ICE,func(c) -> void: c.poly([Vector2(-9,0),Vector2(-8,-92),Vector2(-3.4,-110),Vector2(tip,-124),Vector2(4,-106),Vector2(8,-88),Vector2(9,0)],WHITE),Color("16263c"),.8,.04)
	onto(func(c) -> void:
		c.line(Vector2(tip,-122),Vector2(-1,-88),Color(1,1,1,.85))
		c.line(Vector2(-1,-88),Vector2(-1,0),Color(1,1,1,.4))
		c.line(Vector2(3,-100),Vector2(4,0),Color(ICE[0],.55))
		for j in 8: c.line(Vector2(-7+j%3*3,-84+j*11),Vector2(-3+j%3*3,-80+j*11),Color(ICE[1 if j%2 else 3],.6)))

func _stake(k: int) -> void:
	var tip: float=[-2.0,1.0,3.0][k]
	solid(STONE,func(c) -> void: c.poly([Vector2(-13,0),Vector2(-10,-26),Vector2(-5,-46),Vector2(tip,-70),Vector2(5,-44),Vector2(11,-22),Vector2(13,0)],WHITE),EDGE,1.2)
	onto(func(c) -> void:
		c.line(Vector2(tip,-66),Vector2(1,-30),STONE[1])
		c.line(Vector2(1,-30),Vector2(-3,0),STONE[1])
		for j in 6: c.dot(Vector2(-7+14*chance(j+k),-8-40*chance(j*3+k)),STONE[0]))

## A stone slab that tips up as the blow runs under it.
func _slab(k: int) -> void:
	var lean: float=.16+.05*k
	solid(SOIL if k==3 else STONE,func(c) -> void: c.poly(turned([Vector2(-8,6),Vector2(-8,-30),Vector2(-3,-40),Vector2(5,-44),Vector2(8,-34),Vector2(8,6)],lean),WHITE),EDGE,1.1)
	onto(func(c) -> void:
		for j in 3: c.line(Vector2(-6,-9-j*11).rotated(lean),Vector2(7,-12-j*11).rotated(lean),Color(0,0,0,.32))
		for j in 7: c.dot(Vector2(-6+12*chance(j+k*5),-4-32*chance(j*3+k)).rotated(lean),Color(1,1,1,.3)))

## The hand of the unburied: two bones of the arm, the wrist, five fingers that close. 0 open .. 3 shut.
func _bone_hand(k: int) -> void:
	var grip: float=k/3.0
	for x: float in [-5.0,5.0]:
		solid(BONE,func(c) -> void: tube(c,[Vector2(x,2),Vector2(x*.8,-26),Vector2(x*.9,-44)],[3.6,2.7,3.8]),EDGE,.9,.02)
	for j in [0,4,1,3,2]:
		var side: float=j-2.0
		var root:=Vector2(side*6.6,-55)
		var knuckle:=Vector2(side*9.4,-75+absf(side)*2.6)
		var open:=Vector2(side*12.6,-94+absf(side)*4.0)
		var joint: Vector2=open.lerp(Vector2(side*9.0,-96+absf(side)*3.0),grip)
		var tip: Vector2=Vector2(side*15.4,-109+absf(side)*6.2).lerp(Vector2(side*3.2,-92+absf(side)*4.0),grip)
		if j==4:
			root=Vector2(11,-50)
			knuckle=Vector2(20,-61)
			joint=Vector2(28,-72).lerp(Vector2(24,-74),grip)
			tip=Vector2(32,-85).lerp(Vector2(13,-82),grip)
		solid(BONE,func(c) -> void: tube(c,[root,knuckle],[3.0,3.5]),EDGE,.8,.02)
		solid(BONE,func(c) -> void: tube(c,[knuckle,knuckle.lerp(joint,.5),joint],[3.6,2.3,3.1]),EDGE,.8,.04)
		solid(BONE,func(c) -> void: tube(c,[joint,tip],[3.0,1.3]),EDGE,.8,.08)
	solid(BONE,func(c) -> void:
		for p: Vector2 in [Vector2(-7,-50),Vector2(0,-52),Vector2(7,-50),Vector2(-3.5,-46),Vector2(4,-46)]: c.disc(p,4.0,WHITE),EDGE,.9,-.02)
	onto(func(c) -> void: for j in 8: c.dot(Vector2(-7+14*chance(j),-8-38*chance(j*3)),BONE[0]))

## A hand of black water. 0 open .. 3 shut.
func _sea_hand(k: int) -> void:
	var grip: float=k/3.0
	solid(INK_WATER,func(c) -> void:
		tube(c,[Vector2(0,3),Vector2(-2,-22),Vector2(0,-46),Vector2(0,-58)],[14.0,9.6,11.0,14.5])
		for j in 5:
			var side: float=j-2.0
			var root:=Vector2(side*6.4,-60)
			var knee:=Vector2(side*10.4,-80+absf(side)*3.0)
			var tip: Vector2=Vector2(side*14.6,-102+absf(side)*6.0).lerp(Vector2(side*4.4,-93+absf(side)*4.0),grip)
			if j==4:
				root=Vector2(10,-50)
				knee=Vector2(25,-60)
				tip=Vector2(33,-76).lerp(Vector2(17,-82),grip)
			tube(c,[root,knee,tip],[6.0,4.8,1.6]),Color("3f6a92"),1.0,-.05)
	onto(func(c) -> void:
		for j in 9:
			var y: float=-6.0-fposmod(j*9.7+k*6.0,78.0)
			c.line(Vector2(-8+16*chance(j),y),Vector2(-8+16*chance(j),y+5),INK_WATER[3])
		for j in 5: c.disc(Vector2((j-2)*9.6,-79+absf(j-2)*3.0),1.3,Color("7fb0d4")))
	solid([SEA[3],SEA[4],WHITE],func(c) -> void: for j in 9: c.disc(Vector2(-20+j*5.0,-1-2*absf(sin(j+k*1.6))),2.4+1.4*chance(j+k),WHITE),Color(0,0,0,0),.8)
	flat(func(c) -> void: for j in 6: c.disc(Vector2(-26+52*chance(j+k*3),-10-26*chance(j*3+k)),1.1,SEA[4]))

## The open hand of the sea monk, its palm to the right, standing on its wrist.
func _palm(k: int) -> void:
	var s: float=k*TAU/3.0
	solid(INK_WATER,func(c) -> void:
		tube(c,[Vector2(-6,4),Vector2(-9,-26),Vector2(-8,-54),Vector2(-4,-70)],[17.0,11.0,12.5,15.0])
		for j in 4:
			var root:=Vector2(-15+j*6.8,-74)
			var tip:=Vector2(-22+j*11.0+2.0*sin(s+j),-112+absf(j-1.6)*5.0)
			tube(c,[root,root.lerp(tip,.55)+Vector2(-2,0),tip],[5.6,5.0,2.2])
		tube(c,[Vector2(4,-56),Vector2(19,-66),Vector2(25,-79+2*sin(s))],[6.4,5.0,2.2]),Color("3f6a92"),1.0,-.04)
	onto(func(c) -> void:
		for way: Array in [[Vector2(-12,-62),Vector2(-2,-58),Vector2(7,-62)],[Vector2(-13,-70),Vector2(-4,-67),Vector2(6,-72)],[Vector2(-9,-50),Vector2(-3,-62),Vector2(-2,-74)]]:
			for j in way.size()-1: c.line(way[j],way[j+1],INK_WATER[3])
		for j in 8:
			var y: float=-4.0-fposmod(j*8.3-k*9.0,62.0)
			c.line(Vector2(-16+18*chance(j),y),Vector2(-16+18*chance(j),y+6),INK_WATER[3] if j%2 else SEA[3]))
	solid([SEA[3],SEA[4],WHITE],func(c) -> void: for j in 11: c.disc(Vector2(-30+j*5.2,-1-3*absf(sin(j*1.3+s))),2.6+1.6*chance(j+k),WHITE),Color(0,0,0,0),.8)
	flat(func(c) -> void: for j in 7: c.disc(Vector2(-32+60*chance(j+k*3),-8-40*chance(j*3+k)),1.1,SEA[4]))

## One of the nine tails: thin where it leaves the ground, thick, and a white tip with foxfire on it.
func _fox_tail(k: int) -> void:
	var s: float=k*TAU/4.0
	var spine: Array=[]
	for j in 10: spine.append(Vector2(sin(j*.42+s)*j*.95,-j*10.2))
	var wide: Array=[4.0,5.4,7.6,10.6,13.6,15.4,15.0,12.0,7.4,1.0]
	solid(FUR,func(c) -> void:
		tube(c,spine,wide)
		# Tufts that lie close and point to the tip.
		for j in range(2,7):
			for side: float in [-1.0,1.0]: c.poly([(spine[j] as Vector2)+Vector2(side*wide[j]*.7,7),(spine[j] as Vector2)+Vector2(side*(wide[j]+.6),1),(spine[j] as Vector2)+Vector2(side*(wide[j]+2.0),-7),(spine[j] as Vector2)+Vector2(side*wide[j]*.8,-5)],WHITE),Color("2a1420"),1.0,.05)
	onto(func(c) -> void:
		for y in range(-118,-44): for x in range(-24,25):
			# The white begins in a ragged line.
			var middle: float=(spine[6] as Vector2).x
			if y<-54-5*absf(fposmod(x-middle,8.0)-4.0)*.9+4.0*sin(x*.9): c.dot(Vector2(x+.5,y+.5),Color("fff8ea"))
		for y in range(-118,-44): for x in range(3,25):
			if y<-58 and bayer(x,y)<(x-(spine[7] as Vector2).x)/26.0: c.dot(Vector2(x+.5,y+.5),Color("d9d3dc")))
	onto(func(c) -> void:
		for j in range(1,9):
			c.line((spine[j] as Vector2)+Vector2(wide[j]*.35,0),(spine[j-1] as Vector2)+Vector2(wide[j-1]*.2,-2),Color(.55,.33,.14,.5) if j<6 else Color(.62,.66,.82,.6))
			c.line((spine[j] as Vector2)+Vector2(-wide[j]*.3,2),(spine[j-1] as Vector2)+Vector2(-wide[j-1]*.25,0),Color(1,1,1,.4)))
	shine((spine[9] as Vector2)+Vector2(0,-6),20,FOX[2],.5)
	glow(FOX,func(c) -> void:
		var top: Vector2=spine[9]
		tube(c,[top+Vector2(0,-4),top+Vector2(sin(s*2.0)*2,-13),top+Vector2(sin(s*2.0+1.0)*4,-27)],[5.4,4.0,.5]),1.2)

## Three ribs of the giant that come up through the floor, their points to the right.
func _ribs(_k: int) -> void:
	for j in [2,1,0]:
		var root:=Vector2(-6-j*13.0,2)
		var high: float=154.0-j*14.0
		var bend: Array=[root,root+Vector2(-12,-high*.28),root+Vector2(-13,-high*.56),root+Vector2(-2,-high*.8),root+Vector2(16,-high*.94),root+Vector2(34-j*3,-high)]
		solid(BONE.slice(0,5-j),func(c) -> void: tube(c,bend,[6.4,5.8,5.2,4.4,3.2,.7]),EDGE,1.0,.02)
		onto(func(c) -> void:
			for n in 9:
				var at: Vector2=root+Vector2(-12+4*chance(n+j),-high*(.1+.07*n))
				c.line(at,at+Vector2(3,-1),Color(BONE[0],.7)))
	shine(Vector2(28,-150),11,GREEN_FIRE[2],.6)
	solid(SOIL,func(c) -> void: for j in 13: c.disc(Vector2(-44+j*6.2,-2-3*chance(j*3)),4.0+2.4*chance(j),WHITE),EDGE,1.0)
	flat(func(c) -> void: for j in 8: c.disc(Vector2(-40+72*chance(j*5),-9-9*chance(j*7)),1.2,SOIL[2]),EDGE)

## A loop of the hundred legs that stands up out of the floor.
func _coil(k: int) -> void:
	var s: float=k*TAU/4.0
	for j in 6:
		var y: float=-5.0-j*10.0
		for side: float in [-1.0,1.0]:
			var beat: float=sin(s+j*1.5+side)
			flat(func(c) -> void: tube(c,[Vector2(side*12,y),Vector2(side*22,y-5+beat*3),Vector2(side*(30+beat*2),y+5+beat*4)],[2.2,1.8,.7],AMBER[2] if j%2 else AMBER[1]),Color("1c0a06"))
	for j in 6:
		var y: float=-4.0-j*10.4
		var x: float=sin(s+j*.9)*1.8
		solid(SHELL,func(c) -> void: c.poly([Vector2(x-15,y+5),Vector2(x-17,y-2),Vector2(x-12,y-8),Vector2(x+12,y-8),Vector2(x+17,y-2),Vector2(x+15,y+5)],WHITE),Color("1c0a06"),1.0,.02)
		onto(func(c) -> void:
			c.line(Vector2(x-13,y-6),Vector2(x+12,y-6),SHELL[4])
			c.line(Vector2(x-14,y+3),Vector2(x+14,y+3),SHELL[0])
			for way: float in [-1.0,1.0]: c.disc(Vector2(x+way*8,y-1),1.7,AMBER[2]))
	solid(SHELL,func(c) -> void: c.poly([Vector2(-13,-62),Vector2(-9,-70),Vector2(0,-73),Vector2(9,-70),Vector2(13,-62)],WHITE),Color("1c0a06"),1.0,.1)
	flat(func(c) -> void: for j in 8: c.disc(Vector2(-28+j*8+2*sin(s+j),-2-2*chance(j+k)),2.6,SOIL[1+j%2]),EDGE)

# --- The marchers ------------------------------------------------------------------------------------
func _feet(k: int,tone: Color,wide: float=6.0) -> void:
	for way: float in [0.0,PI]:
		var beat: float=sin(k*PI*.5+way)
		flat(func(c) -> void:
			c.stroke(Vector2(-1+beat*2,-14),Vector2(beat*wide,-3-maxf(0.0,cos(k*PI*.5+way))*4),2.3,1.7,tone)
			c.stroke(Vector2(beat*wide,-2-maxf(0.0,cos(k*PI*.5+way))*4),Vector2(beat*wide+4,-2-maxf(0.0,cos(k*PI*.5+way))*4),1.5,1.3,tone),EDGE)

## The umbrella with one eye, one tongue and one wooden sandal.
func _kasa(k: int) -> void:
	var lift: float=absf(sin(k*PI*.5))*6.0
	var top:=Vector2(-2,-50-lift)
	solid([Color("6e4630"),Color("a8785a"),Color("d8b08c")],func(c) -> void: tube(c,[Vector2(0,-18-lift),Vector2(1,-5-lift)],[2.8,2.2]),EDGE,.8)
	flat(func(c) -> void:
		c.band(Vector2(-6,-3-lift),Vector2(8,-3-lift),1.6,1.6,Color("7e5a3a"))
		c.band(Vector2(-3,-1.4-lift),Vector2(-3,.6-lift),1.4,1.4,Color("5c3f28"))
		c.band(Vector2(5,-1.4-lift),Vector2(5,.6-lift),1.4,1.4,Color("5c3f28")),EDGE)
	solid([Color("40204a"),Color("6c3466"),Color("9c4e7c"),Color("cc7e98")],func(c) -> void: c.poly([top,Vector2(6,-44-lift),Vector2(14,-26-lift),Vector2(17,-16-lift),Vector2(10,-18-lift),Vector2(5,-14-lift),Vector2(-1,-17-lift),Vector2(-7,-14-lift),Vector2(-11,-18-lift),Vector2(-18,-16-lift),Vector2(-14,-28-lift),Vector2(-8,-44-lift)],WHITE),EDGE,1.0)
	onto(func(c) -> void:
		for x in [-11,-7,-1,5,10]: c.line(top,Vector2(x,-17-lift),Color(.14,.06,.16,.6))
		c.line(Vector2(-14,-24-lift),Vector2(13,-24-lift),Color(1,.88,.84,.5)))
	flat(func(c) -> void: c.poly(oval(Vector2(5,-31-lift),Vector2(6.4,5.4)),Color("fff8e0")),EDGE)
	flat(func(c) -> void:
		c.disc(Vector2(7.5,-31-lift),2.9,Color("c43a2c"))
		c.disc(Vector2(8,-31-lift),1.4,Color("160f14"))
		c.dot(Vector2(6.5,-33-lift),WHITE))
	solid(RED,func(c) -> void: tube(c,[Vector2(6,-20-lift),Vector2(11,-15-lift),Vector2(13,-9-lift+2*sin(k*PI*.5))],[2.8,2.6,1.4]),EDGE,.8)
	flat(func(c) -> void: c.line(top,top+Vector2(-1,-4),Color("d8b08c")),EDGE)

## The lantern whose paper has torn into a mouth.
func _chochin(k: int) -> void:
	var lift: float=absf(sin(k*PI*.5+.8))*5.0
	_feet(k,Color("6a3a22"))
	shine(Vector2(0,-32-lift),25,LAMP[2],.36)
	glow(LAMP,func(c) -> void:
		c.poly([Vector2(-9,-52-lift),Vector2(9,-52-lift),Vector2(14,-45-lift),Vector2(15,-36-lift),Vector2(17,-31-lift),Vector2(-14,-31-lift),Vector2(-14.5,-42-lift)],WHITE)
		c.poly([Vector2(-14,-27-lift),Vector2(13,-25-lift),Vector2(12,-18-lift),Vector2(8,-13-lift),Vector2(-9,-13-lift),Vector2(-13,-19-lift)],WHITE),2.2,Color("4a2210"))
	flat(func(c) -> void: c.poly([Vector2(-13,-31-lift),Vector2(16,-31-lift),Vector2(13,-25-lift),Vector2(-13,-27-lift)],Color("2a0c0c")))
	onto(func(c) -> void:
		for y in [-48,-43,-38,-33,-22,-17]: c.line(Vector2(-16,y-lift),Vector2(17,y-lift),Color(.62,.3,.1,.42)))
	flat(func(c) -> void:
		for x in [-3,8]:
			c.poly(oval(Vector2(x,-41-lift),Vector2(3.6,4)),Color("fff8e0"))
			c.disc(Vector2(x+1.2,-40.6-lift),1.6,Color("160f14"))
		c.line(Vector2(-7,-47-lift),Vector2(-1,-45-lift),Color("4a2210"))
		c.line(Vector2(12,-47-lift),Vector2(6,-45-lift),Color("4a2210")))
	solid(RED,func(c) -> void: tube(c,[Vector2(4,-27-lift),Vector2(14,-24-lift),Vector2(20,-15-lift+2*sin(k*PI*.5))],[2.6,3.2,1.6]),EDGE,.8)
	flat(func(c) -> void:
		c.band(Vector2(0,-56-lift),Vector2(0,-52-lift),8,9,Color("241612"))
		c.band(Vector2(0,-13-lift),Vector2(0,-10-lift),8,7,Color("241612"))
		c.line(Vector2(-7,-55-lift),Vector2(7,-55-lift),Color("5c4636")))

## The drum that beats itself: a skin with a face, a red rim with studs.
func _drum(k: int) -> void:
	var lift: float=absf(sin(k*PI*.5+1.5))*6.0
	_feet(k,Color("5a2420"),7.0)
	var at:=Vector2(0,-31-lift)
	for side: float in [-1.0,1.0]:
		flat(func(c) -> void:
			c.stroke(at+Vector2(side*15,0),at+Vector2(side*19,-9+6*sin(k*PI*.5+side)),2.0,1.5,Color("7e3a2c"))
			c.stroke(at+Vector2(side*19,-9+6*sin(k*PI*.5+side)),at+Vector2(side*12,-16+5*sin(k*PI*.5+side)),1.5,2.2,Color("e0c090")),EDGE)
	solid(RED,func(c) -> void: c.disc(at,18.5,WHITE),EDGE,1.0)
	flat(func(c) -> void: for j in 12: c.disc(at+Vector2.from_angle(j*TAU/12)*16,1.2,GOLD[3]))
	solid([Color("b8a67e"),Color("dccdaa"),Color("f6ecd2")],func(c) -> void: c.disc(at,13.4,WHITE),Color("3a1a14"),.9)
	flat(func(c) -> void:
		for x in [-1,8]:
			c.poly(oval(at+Vector2(x,-3),Vector2(2.2,3)),Color("160f14"))
			c.dot(at+Vector2(x,-4),WHITE)
			c.line(at+Vector2(x-3,-8+absf(x-3.5)*.2),at+Vector2(x+2,-9),Color("160f14"))
		c.poly([at+Vector2(-5,4),at+Vector2(10,3),at+Vector2(7,9),at+Vector2(0,9)],Color("7a1f20"))
		c.line(at+Vector2(-4,4.6),at+Vector2(9,4),Color("fff8e0"))
		c.disc(at+Vector2(-6,2),1.6,Color("e88a78")))

## The lady without a face.
func _faceless(k: int) -> void:
	var lift: float=absf(sin(k*PI*.5+.4))*3.0
	var sway: float=sin(k*PI*.5)*2.0
	solid([Color("1c2444"),Color("2f3c6a"),Color("4a5c94"),Color("7486ba")],func(c) -> void:
		c.poly([Vector2(-7,-42-lift),Vector2(8,-42-lift),Vector2(11,-26-lift),Vector2(13+sway,-2),Vector2(-16+sway,-2),Vector2(-10,-24-lift)],WHITE)
		tube(c,[Vector2(6,-38-lift),Vector2(15,-32-lift),Vector2(19,-34-lift)],[4.0,5.0,5.6]),EDGE,1.0)
	onto(func(c) -> void:
		c.line(Vector2(3,-42-lift),Vector2(-2,-30-lift),Color("f2e8d8"))
		c.line(Vector2(4,-42-lift),Vector2(-1,-30-lift),Color("c8bca8"))
		for j in 6: c.disc(Vector2(-11+22*chance(j)+sway*.5,-20*chance(j*3)-3),1.5,Color("d88aa6"))
		for y in 3: c.line(Vector2(-10,-30+y*3-lift),Vector2(10,-30+y*3-lift),Color("a83a4a")))
	flat(func(c) -> void: c.disc(Vector2(20,-34-lift),2.2,Color("f6ece4")),EDGE)
	solid([Color("0d0b14"),Color("1f1b2a"),Color("3a3448")],func(c) -> void:
		c.disc(Vector2(-1,-53-lift),9.4,WHITE)
		tube(c,[Vector2(-5,-52-lift),Vector2(-11,-38-lift),Vector2(-10+sway,-26-lift)],[6.0,4.4,1.4]),EDGE,1.0)
	solid([Color("c9bdc4"),Color("eee6e8"),WHITE],func(c) -> void: c.poly(oval(Vector2(2.4,-51-lift),Vector2(6.4,8)),WHITE),EDGE,.8,.14)
	flat(func(c) -> void:
		c.line(Vector2(-4,-60-lift),Vector2(4,-60-lift),GOLD[3])
		c.disc(Vector2(5,-61-lift),1.3,RED[3]))

# --- Air, smoke and light ---------------------------------------------------------------------------------
func _gale(k: int) -> void:
	var s: float=k*TAU/3.0
	flat(func(c) -> void:
		c.poly(sickle(Vector2(-12,0),24,-1.12,1.12,9.0),Color("9fc6dc"))
		c.poly(sickle(Vector2(-11,0),23.4,-1.06,1.06,5.4),Color("dff4ff"))
		c.poly(sickle(Vector2(-10.4,0),23.0,-.9,.9,2.6),WHITE),Color(.16,.28,.38,.8))
	flat(func(c) -> void:
		c.poly(sickle(Vector2(-22,0),19,-.95,.95,3.2),Color(.8,.93,1,.55))
		for j in 6:
			var y: float=-14+j*5.6
			c.line(Vector2(-3-5*chance(j+k),y),Vector2(-16-8*chance(j*3+k),y+sin(s+j)),Color(.86,.96,1,.6)))

## A low whirlwind: turning bands, and what it has picked up.
func _whirl(k: int,high: float) -> void:
	var levels: int=int(high/8.0)
	for j in levels:
		var y: float=-5.0-j*(high-8.0)/(levels-1)
		var r: float=9.0+j*19.0/levels+(3.0 if high<40.0 else 0.0)
		var lean: float=sin(j*.8+k*TAU/6)*3.0
		for back in 2:
			flat(func(c) -> void:
				var from: float=k*TAU/6+j*.9+back*PI
				for s in 26:
					var a: float=from+s*.105
					var behind: bool=sin(a)<0.0
					var thick: float=(1.9 if high>40.0 else 1.6)*sin((s+1)/27.0*PI)
					if behind: c.disc(Vector2(lean+cos(a)*r,y+sin(a)*r*.24),maxf(.5,thick*.6),Color(.56,.72,.84,.75))
					else: c.disc(Vector2(lean+cos(a)*r,y+sin(a)*r*.24),maxf(.6,thick),Color("dcf2fc") if s%9>2 else WHITE))
	flat(func(c) -> void:
		for j in 6:
			var a: float=k*TAU/6+j*1.9
			var y: float=-6-high*.9*chance(j*3)
			c.band(Vector2(cos(a)*(14+10*chance(j)),y),Vector2(cos(a)*(14+10*chance(j))+3,y-1),1.0,1.0,Color("7f9a4a") if j%2 else Color("d8b060")))

## The ronin's own crescent, along the ground. Cells 0-2: its body, to be given a colour; 3-5: its white edge.
func _crescent(k: int,tall: float,long: float=1.0) -> void:
	var beat: int=k%3
	var heart:=Vector2(-tall*.5,-tall)
	stretching=Vector2(long,1.0)
	if k<3:
		flat(func(c) -> void:
			for j in 5:
				var y: float=-tall*(.36+j*.32)
				var x: float=sqrt(maxf(0.0,1.0-pow((y+tall)/tall,2.0)))*tall*.6-tall*.4
				c.stroke(Vector2(x,y),Vector2(x-tall*(.5+.3*chance(j+beat*5)),y),1.3,.4,Color(.74,.74,.74,.7)))
		flat(func(c) -> void: c.poly(sickle(heart,tall*1.06,-1.24,1.24,tall*.5),Color(.72,.72,.72)))
		onto(func(c) -> void:
			c.poly(sickle(heart,tall*1.0,-1.1,1.1,tall*.3),Color(.92,.92,.92)))
		for y in cell.y: for x in cell.x:
			# Its back edge frays into single dots.
			if main.img.get_pixel(x,y).a<=0.0: continue
			var from: float=(Vector2((x+.5-floorf(cell.x*.5))/long,y+.5-cell.y)-heart).length()/tall
			if from<.82 and bayer(x+beat*2,y)>from*1.25: main.put(x,y,Color(0,0,0,0))
		return
	flat(func(c) -> void: c.poly(sickle(heart,tall*1.02,-1.05,1.05,tall*(.16+.03*beat)),WHITE))

## Ice dust: stars with six points and small splinters.
func _frost(k: int) -> void:
	if k==3:
		flat(func(c) -> void:
			c.line(Vector2(-2,0),Vector2(2,0),WHITE)
			c.line(Vector2(0,-2),Vector2(0,2),WHITE))
		return
	var r: float=[6.0,4.6,3.4][k]
	flat(func(c) -> void:
		for j in 3:
			var way:=Vector2.from_angle(j*PI/3.0+k*.3)
			c.line(-way*r,way*r,ICE[3])
			if k<2:
				for side: float in [-1.0,1.0]:
					c.dot(way.rotated(.5)*r*.62*side,WHITE)
					c.dot(way.rotated(-.5)*r*.62*side,WHITE)
		c.disc(Vector2.ZERO,1.2,WHITE))

## A cloud of steam or breath, from a small ball to a thin rag.
func _puff(k: int,ramp: Array) -> void:
	var r: float=5.0+k*3.1
	solid(ramp,func(c) -> void:
		c.disc(Vector2.ZERO,r*.72,WHITE)
		for j in 5: c.disc(Vector2.from_angle(j*TAU/5+k*.7)*r*.5,r*(.38+.16*chance(j+k*4)),WHITE),Color(0,0,0,0),1.0,.1)
	_fray(r*1.02,[0.0,0.0,.12,.3,.5,.7][k],k)

## Takes single dots out of a cloud: first at its edge, then everywhere.
func _fray(r: float,thin: float,shift: int) -> void:
	for y in cell.y: for x in cell.x:
		if main.img.get_pixel(x,y).a<=0.0: continue
		var far: float=Vector2(x+.5,y+.5).distance_to(Vector2(cell)*.5)/r
		if bayer(x+shift,y)<thin+maxf(0.0,far-.66)*1.7: main.put(x,y,Color(0,0,0,0))

func _smoke(k: int) -> void:
	solid(SMOKE,func(c) -> void:
		c.disc(Vector2.ZERO,17,WHITE)
		for j in 7: c.disc(Vector2.from_angle(j*TAU/7+k*.8)*13,8.0+4.0*chance(j+k*3),WHITE),Color(0,0,0,0),1.1,-.06)
	_fray(27.0,-.05,k)

## A piece of lightning, 120 high, that begins and ends in its middle: pieces can stand on each other.
func _bolt(k: int) -> void:
	var way: Array=[Vector2(0,-120)]
	var x: float=0.0
	for j in range(1,9):
		x=clampf(x*.55+(chance(j*3+k*17)-.5)*34.0*(1.0 if j%2 else .8),-21.0,21.0)
		way.append(Vector2(x,-120+j*13.3+(chance(j+k*5)-.5)*7.0))
	way.append(Vector2(0,1))
	var thick: Array=[]
	for j in way.size(): thick.append(.7+.5*chance(j*5+k) if j>0 and j<way.size()-1 else 1.0)
	flat(func(c) -> void:
		for j in way.size()-1: c.stroke(way[j],way[j+1],6.2*thick[j],6.2*thick[j+1],Color(BOLT[0],.34)))
	flat(func(c) -> void:
		for j in way.size()-1: c.stroke(way[j],way[j+1],3.8*thick[j],3.8*thick[j+1],BOLT[1])
		for arm in 2:
			var from: Vector2=way[2+arm*3+k%2]
			var side: float=signf(from.x+.1)
			tube(c,[from,from+Vector2(side*8,7),from+Vector2(side*7,15),from+Vector2(side*16,21),from+Vector2(side*15,29),from+Vector2(side*(24-arm*5),36)],[2.0,1.7,1.4,1.1,.8,.5],BOLT[1]))
	flat(func(c) -> void:
		for j in way.size()-1: c.stroke(way[j],way[j+1],1.8*thick[j],1.8*thick[j+1],WHITE)
		for arm in 2:
			var from: Vector2=way[2+arm*3+k%2]
			c.line(from,from+Vector2(signf(from.x+.1)*8,7),BOLT[2]))

## Where it strikes: light along the ground and sparks that jump up.
func _strike(k: int) -> void:
	var wide: float=[40.0,46.0,36.0][k]
	glow(BOLT,func(c) -> void:
		c.poly([Vector2(-wide,0),Vector2(-wide*.4,-4),Vector2(-9,-17+k*4),Vector2(0,-24+k*5),Vector2(9,-17+k*4),Vector2(wide*.4,-4),Vector2(wide,0)],WHITE),1.6)
	flat(func(c) -> void:
		for j in 8:
			var x: float=-38+j*11.0
			var up: float=8.0+24.0*chance(j*3+k*7)
			c.line(Vector2(x,-up),Vector2(x+(3 if j%2 else -3),-up+5),BOLT[2])
			c.line(Vector2(x+(3 if j%2 else -3),-up+5),Vector2(x,-up+9),BOLT[1]))

## A pillar of moonlight, 460 high: narrow above, 62 wide where it stands, thin at its sides.
func _moonbeam(k: int) -> void:
	for y in cell.y:
		var part: float=float(y)/cell.y
		var half: float=lerpf(18.6,31.0,part)
		for x in cell.x:
			var off: float=absf(x+.5-cell.x*.5)/half
			if off>=1.0: continue
			var streak: float=.16*sin(x*1.7+k*1.3)+.1*sin(x*.6+y*.02+k)
			var value: float=1.0-off+streak
			if bayer(x,y+k*2)>value*1.9: continue
			var tone: Color=Color("fff3c4") if value<.55 else (Color("fffae2") if value<.8 else WHITE)
			main.put(x,y,Color(tone,.5 if value<.3 else (.72 if value<.6 else .9)))
	flat(func(c) -> void:
		for side: float in [-1.0,1.0]: c.line(Vector2(side*30.5,0),Vector2(side*18.4,-460),Color("9aa6ff",.8))
		for j in 30:
			var y: float=-14.0-j*15.0
			c.disc(Vector2(sin(j*2.3+k*2.0)*20,y),1.2 if j%3 else 1.8,WHITE))

## Lightning that lies over the floor, 60 wide; pieces can lie next to each other.
func _current(k: int) -> void:
	for row in 2:
		var way: Array=[Vector2(-31,-10-row*7)]
		for j in range(1,6): way.append(Vector2(-30+j*10.0+(chance(j+k*9+row*4)-.5)*5.0,-3-27.0*chance(j*3+k*7+row*13)))
		way.append(Vector2(31,-10-row*7))
		flat(func(c) -> void: for j in way.size()-1: c.stroke(way[j],way[j+1],2.5,2.5,BOLT[0 if row else 1]))
		flat(func(c) -> void: for j in way.size()-1: c.line(way[j],way[j+1],WHITE))
	flat(func(c) -> void:
		c.band(Vector2(-31,-1),Vector2(31,-1),1.2,1.2,BOLT[1])
		for j in 4: c.dot(Vector2(-28+56*chance(j+k*3),-34*chance(j*5+k)),BOLT[2]))

func _creep(k: int) -> void:
	var high: float=[6.0,11.0,15.0,9.0][k]
	var way: Array[Vector2]=[Vector2(-8,-1),Vector2(-5,-high*.62),Vector2(-3,-high*.3),Vector2(0,-high),Vector2(1,-high*.42),Vector2(5,-high*.7),Vector2(8,-1)]
	flat(func(c) -> void: for j in 6: c.stroke(way[j],way[j+1],1.5,1.3,BOLT[1]))
	flat(func(c) -> void: for j in 6: c.line(way[j],way[j+1],WHITE))

## A ball of thunder with arms that feel for the ground.
func _orb(k: int) -> void:
	shine(Vector2.ZERO,40,BOLT[2],.44)
	for j in 6:
		var a: float=k*.55+j*TAU/6.0
		var way: Array=[Vector2.from_angle(a)*15,Vector2.from_angle(a+.34)*25,Vector2.from_angle(a+.06)*31,Vector2.from_angle(a+.3*(1 if (j+k)%2 else -1))*41]
		flat(func(c) -> void: for n in 3: c.stroke(way[n],way[n+1],2.3-n*.5,1.8-n*.6,BOLT[1]))
		flat(func(c) -> void: for n in 2: c.line(way[n],way[n+1],WHITE))
	glow(BOLT,func(c) -> void: c.disc(Vector2.ZERO,19.6,WHITE),2.4,Color("8a5a10"))
	onto(func(c) -> void:
		for j in 3:
			var a: float=k*1.3+j*TAU/3.0
			c.line(Vector2.from_angle(a)*16,Vector2.from_angle(a+.9)*9,BOLT[1])
			c.line(Vector2.from_angle(a+.9)*9,Vector2.from_angle(a+1.5)*15,BOLT[1]))

# --- What stays on the ground ------------------------------------------------------------------------------
func _puddle(k: int,ramp: Array,half: float) -> void:
	solid(ramp,func(c) -> void:
		c.poly([Vector2(-half,0),Vector2(-half*.9,-3),Vector2(-half*.66,-5),Vector2(-half*.3,-4),Vector2(0,-6),Vector2(half*.34,-5),Vector2(half*.62,-6),Vector2(half*.88,-3.4),Vector2(half,0)],WHITE)
		if ramp==DOUGH:
			c.disc(Vector2(-half*.4,-5),4.4+k*.4,WHITE)
			c.disc(Vector2(half*.3,-6),5.2-k*.4,WHITE),EDGE,1.0,.08)
	onto(func(c) -> void: for j in 6: c.line(Vector2(-half*.8+j*half*.3,-3-j%2),Vector2(-half*.8+j*half*.3+5,-3-j%2),ramp[4]))
	if ramp==DOUGH: return
	flat(func(c) -> void:
		for j in 4:
			var size: float=fposmod(k+j*1.3,3.0)*1.2+.7
			c.disc(Vector2(-half*.66+j*half*.42,-5-size*.6),size,ramp[3]),ramp[0])
	flat(func(c) -> void: for j in 4: c.dot(Vector2(-half*.66+j*half*.42-.6,-7),ramp[4]))

## What bursts up when something soft comes down.
func _splash(k: int,ramp: Array,half: float,high: float) -> void:
	var out: float=[.6,.9,1.1][k]
	solid(ramp,func(c) -> void:
		for j in 9:
			var side: float=(j-4)/4.0
			var root:=Vector2(side*half*.55*out,-2)
			var tip:=Vector2(side*half*out,-high*(1.0-absf(side)*.55)*[.8,1.0,.8][k])
			if k<2: tube(c,[root,root.lerp(tip,.6)+Vector2(0,-3),tip],[5.0-k,3.0-k*.6,1.6])
			c.disc(tip,2.6-k*.4+chance(j),WHITE)
			if k: c.disc(tip+Vector2(side*6,-5+k*4),1.4,WHITE)
		c.poly([Vector2(-half*out,0),Vector2(-half*.5,-7+k),Vector2(0,-9+k*2),Vector2(half*.5,-7+k),Vector2(half*out,0)],WHITE),EDGE,1.0,.08)

## The boulder in pieces.
func _rubble(k: int) -> void:
	var out: float=[.5,.82,1.06][k]
	flat(func(c) -> void: for j in 11: c.disc(Vector2((j-5)*11.0*out,-6-8*chance(j+k)),7.0+4.0*chance(j*3)-k*1.5,Color(ROCK[4],.5-.1*k)))
	_fray(90.0,.1+.16*k,k)
	for j in 9:
		var side: float=(j-4)/4.0
		var at:=Vector2((side*48.0+14.0*(chance(j*3)-.5))*out,-(54.0*(1.0-side*side*.8)*(.22+.78*chance(j*7+2))*[.7,1.0,.86][k])-7.0)
		var r: float=(4.2+5.4*chance(j*5+1))*(1.0-.1*k)
		solid(ROCK,func(c) -> void: c.poly(turned([Vector2(-r,-r*.3),Vector2(-r*.3,-r),Vector2(r*.7,-r*.8),Vector2(r,r*.3),Vector2(r*.2,r),Vector2(-r*.8,r*.7)],j+k*.9,at),WHITE),EDGE,1.0,.05)
	solid(SNOW,func(c) -> void: for j in 9: c.disc(Vector2(-48+j*12.0,-1),2.6+2.0*chance(j+k),WHITE),Color(0,0,0,0),.8)
	flat(func(c) -> void: for j in 10: c.disc(Vector2(-60+120*chance(j*3+k),-10-56*chance(j*7+k)),1.1,SNOW[3]))

## The kettle that closes around the ronin: old iron with knobs, spout, handle and lid.
func _kettle(_k: int) -> void:
	solid(IRON,func(c) -> void:
		for s in 19:
			var a: float=PI*1.05+s*PI*.9/18
			c.disc(Vector2(cos(a)*27,-58+sin(a)*27),2.5,WHITE),EDGE,.8,.1)
	solid(IRON,func(c) -> void: c.poly([Vector2(26,-32),Vector2(38,-38),Vector2(47,-52),Vector2(55,-50),Vector2(48,-32),Vector2(34,-18)],WHITE),EDGE,.9)
	solid(IRON,func(c) -> void: c.poly([Vector2(-25,0),Vector2(-34,-16),Vector2(-36,-30),Vector2(-31,-46),Vector2(-20,-57),Vector2(0,-61),Vector2(20,-57),Vector2(31,-46),Vector2(36,-30),Vector2(34,-16),Vector2(25,0)],WHITE),EDGE,1.0)
	onto(func(c) -> void:
		for row in 4:
			var half: float=[22.0,29.0,31.0,29.0][row]
			for j in 7:
				var at:=Vector2(-half+j*half/3.0+(row%2)*3.0,-46+row*9.0)
				c.disc(at,1.9,IRON[0])
				c.disc(at+Vector2(-.5,-.6),1.1,IRON[4])
		c.line(Vector2(-35,-10),Vector2(35,-10),IRON[0])
		c.line(Vector2(-35,-9),Vector2(35,-9),IRON[3]))
	solid(BRASS,func(c) -> void: c.poly([Vector2(-17,-58),Vector2(-12,-64),Vector2(12,-64),Vector2(17,-58)],WHITE),EDGE,.9)
	solid(BRASS,func(c) -> void: c.disc(Vector2(0,-67),3.6,WHITE),EDGE,.9,.1)
