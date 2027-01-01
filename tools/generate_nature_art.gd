extends "res://tools/scenery_tool.gd"
## Paints what grows and flows beside the road into res://art/scenery/: firs, bamboo, reeds, the great
## cherry tree, mushrooms, lilies, webs, rocks under snow, ice and falling water. Whatever is loose is
## painted upright; the game bends it with the wind.
##   godot --headless --path . --script res://tools/generate_nature_art.gd [-- --only=pine,reeds]
const ICE: Array[Color]=[Color("4a7ea4"),Color("76abcd"),Color("a4d0e6"),Color("cfeaf6"),Color("ffffff")]
const BLOSSOM: Array[Color]=[Color("a0567c"),Color("cf82a2"),Color("eba9c0"),Color("f9cfdc"),Color("fff0f4")]
const BARK: Array[Color]=[Color("1c1418"),Color("33252a"),Color("4d383a"),Color("6b4f4c"),Color("8d6c64")]

func _init() -> void: pictures={
	"pine_a":[72,126,_pine,["snow"]],"pine_b":[72,126,_pine,["snow"]],"pine_c":[72,126,_pine,["snow"]],
	"bamboo_a":[84,200,_bamboo,[]],"bamboo_b":[84,200,_bamboo,[]],"bamboo_c":[84,200,_bamboo,[]],
	"reeds_a":[60,56,_reeds,[]],"reeds_b":[60,56,_reeds,[]],"cherry":[190,176,_cherry,[]],
	"mushrooms_a":[40,18,_mushrooms,[]],"mushrooms_b":[40,18,_mushrooms,[]],"lilies":[84,16,_lilies,[]],
	"snow_rock_a":[64,34,_rock,["snow"]],"snow_rock_b":[64,34,_rock,["snow"]],
	"icefall":[52,128,_icefall,[]],"ice_foot":[72,20,_ice_foot,[]],"icicles":[64,20,_icicles,[]],
	"ice_arch":[156,118,_ice_arch,[]],"water":[36,64,_water,[]],"foam":[44*4,16,_foam,[]],
	"pond":[128,110,_pond,[]],"ripples":[128,40,_ripples,[]],
	"web":[56,56,_web,[]],"cocoon":[14,28,_cocoon,[]]}

## A fir: a straight trunk and boughs that hang like wings, tier under tier, no two trees alike.
func _pine() -> void:
	var foot: int=c.h
	var x0: int=36
	var ramp: Array=PINE
	for side in [-1,1]: c.stroke(Vector2(x0,foot-4),Vector2(x0+side*7,foot),2.0,.8,BARK[1])
	_pillar(x0,foot,100,6,2,BARK,0,.4)
	var tiers: int=9
	for k in tiers:
		# From the crown down: each tier lies over the one below it.
		var tier: int=tiers-1-k
		var y: float=foot-c.h+8+tier*11.2
		var wide: float=6.0+tier*3.3+c.rng.randf_range(-2,2)
		var lean: float=c.rng.randf_range(-1.6,1.6)
		var seed_at: int=c.rng.randi()%9999
		for x in range(int(-wide),int(wide)+1):
			var u: float=x/wide
			# The upper edge of a bough sinks towards its tip, the lower one is fringed.
			var up: float=pow(absf(u),1.5)*8.0
			var long: float=(12.0+tier*.7)*(1.0-pow(absf(u),2.2)*.72)*(.72+.5*c.chance((x+90)/3,seed_at,3))
			for yy in int(long):
				if c.chance(x+90,yy,seed_at+5)<.10 and absf(u)>.4: continue
				var strand: float=c.chance((x+90)/2,yy/3,seed_at+7)
				var bright: float=.80-float(yy)/long*.62-u*.20+(strand-.5)*.40
				c.put(int(x0+lean+x),int(y+up)+yy,c.tone(ramp,bright,x,yy,.35))
			if look=="snow" and c.chance((x+90)/4,seed_at,9)>.10:
				for yy in 2+int(3.4*(1.0-absf(u))*c.chance((x+90)/3,seed_at,11)+1.6): c.put(int(x0+lean+x),int(y+up)-1+yy,SNOW[3] if u<.25 and yy<3 else SNOW[2] if yy<3 else SNOW[1])
	for yy in 10: c.box(x0-(yy/5),yy+1,1+(yy/5)*2,1,ramp[3] if look!="snow" else SNOW[2])
	for k in 5: c.tuft(Vector2(x0+c.rng.randf_range(-12,12),foot-1),c.rng.randf_range(3,5),2,ramp if look!="snow" else SNOW)

## Five stalks from one root. The upper half carries the leaves.
func _bamboo() -> void:
	var foot: int=c.h
	var back: Array=[Color("1e4430"),Color("2c5f3e"),Color("3d7a4c")]
	var front: Array=[Color("24502c"),Color("3a7638"),Color("5c9a46"),Color("93c464")]
	var leaves: Array=[Color("1f4a2e"),Color("35703a"),Color("569448"),Color("8abc5e")]
	for k in 3: c.bamboo(18+k*20+c.rng.randf_range(-3,3),c.rng.randf_range(20,64),foot,2,back,[],c.rng.randf_range(-5,5))
	for k in 4:
		var x: float=19+k*13.5+c.rng.randf_range(-3,3)
		var top: float=c.rng.randf_range(2,46)
		var thick: int=3+c.rng.randi()%2
		var y: float=foot
		var seed_at: int=c.rng.randi()%999
		var joint: float=foot-c.rng.randf_range(6,14)
		for yy in range(int(top),foot):
			for q in thick:
				var bright: float=[.92,.66,.40,.12,.05][q] if thick>3 else [.92,.5,.10][q]
				c.put(int(x)+q,yy,c.tone(front,bright+(c.chance(q,yy/6,seed_at)-.5)*.14,q,yy,.3))
		while joint>top+4:
			c.box(int(x)-1,int(joint),thick+2,1,front[0])
			c.box(int(x)-1,int(joint)+1,thick+1,1,front[3])
			if joint<foot-62:
				# Twigs, and bunches of leaves that hang from them.
				var side: float=-1.0 if c.rng.randf()<.5 else 1.0
				var root_at:=Vector2(x+(thick if side>0 else 0),joint)
				var tip: Vector2=root_at+Vector2(side*c.rng.randf_range(5,12),-c.rng.randf_range(2,8))
				c.line(root_at,tip,front[1])
				c.spray(tip,side,7,12,leaves)
				c.spray(root_at.lerp(tip,.5),-side,5,9,leaves)
				if c.rng.randf()<.5: c.spray(tip,-side,4,8,leaves)
			joint-=c.rng.randf_range(15,21)
		y=top
	# Shoots and fallen leaves at the foot.
	for q in 3: c.poly([Vector2(12+q*18,foot),Vector2(15+q*18,foot-9-q%2*4),Vector2(18+q*18,foot)],PALE_WOOD[1])
	for q in 9: c.tuft(Vector2(c.rng.randf_range(4,60),foot-1),c.rng.randf_range(3,5),c.rng.randf_range(1.6,3.0),leaves)

func _reeds() -> void:
	var foot: int=c.h
	var ramp: Array=[Color("26331f"),Color("3b4d2a"),Color("566b38"),Color("77894a"),Color("9fa868")]
	for k in 34:
		# Long leaves, bent over at the tip.
		var x: float=c.rng.randf_range(8,52)
		var high: float=c.rng.randf_range(18,46)
		var lean: float=c.rng.randf_range(-9,9)
		var shade: int=1+c.rng.randi()%4
		for q in int(high):
			var t: float=q/high
			c.dot(Vector2(x+lean*t*t,foot-q*(1.0-.12*t*absf(lean)/9.0)),ramp[shade])
			if t<.55: c.dot(Vector2(x+1+lean*t*t,foot-q),ramp[maxi(0,shade-1)])
	for k in 7:
		var x: float=c.rng.randf_range(12,48)
		var high: float=c.rng.randf_range(34,51)
		var lean: float=c.rng.randf_range(-4,4)
		for q in int(high): c.dot(Vector2(x+lean*q/high,foot-q),ramp[3])
		var tip:=Vector2(x+lean,foot-high)
		if k%3:
			c.stroke(tip+Vector2(0,1),tip+Vector2(-lean*.2,9),1.7,1.6,Color("6a4326"))
			c.line(tip+Vector2(-1,1),tip+Vector2(-1-lean*.2,8),Color("99683c"))
			c.line(tip,tip+Vector2(lean*.1,-4),ramp[4])
		else:
			# A plume that leans over.
			for q in 13:
				var spine: Vector2=tip+Vector2(-lean*.1*q+sin(q*.25)*2.0,q)
				for hair in [-1,1]:
					var long: float=sin(PI*(q+1)/14.0)*3.4
					c.line(spine,spine+Vector2(hair*long+1.4,2.2),STRAW[3 if hair<0 else 2])
				c.dot(spine,STRAW[5])
	for k in 10: c.tuft(Vector2(c.rng.randf_range(4,56),foot-1),c.rng.randf_range(3,5),2,ramp)

## The cherry tree at the end of the road: four hundred years old, and in bloom.
func _cherry() -> void:
	var foot: int=c.h
	var x: float=95
	var fork:=Vector2(x-6,foot-62)
	for part: Array in [[Vector2(x+3,foot),Vector2(x+7,foot-26),13,10],[Vector2(x+7,foot-26),fork,10,8.4]]:
		var steps: int=60
		for q in steps:
			var t: float=float(q)/steps
			var at: Vector2=part[0].lerp(part[1],t)
			var half: float=lerpf(part[2],part[3],t)
			for xx in range(int(-half),int(half)+1):
				var u: float=xx/half
				var band: float=c.chance((xx+40)/3,int(at.y/3.0),7)
				c.put(int(at.x)+xx,int(at.y),c.tone(BARK,.60-u*.5+(band-.5)*.36,xx,int(at.y),.4))
	for side: float in [-1.6,-.8,.7,1.5]: c.stroke(Vector2(x+3+side*5,foot-7),Vector2(x+3+side*20,foot),4.4,1.2,BARK[2 if side<0 else 1])
	c.disc(Vector2(x+6,foot-34),3.0,BARK[0])
	c.disc(Vector2(x+5.6,foot-33.6),1.8,DARK)
	var tips: Array[Vector2]=[]
	for bough: Array in [[-2.86,72],[-2.42,66],[-1.98,64],[-1.5,58],[-1.05,66],[-.62,72],[-.20,70]]:
		var elbow: Vector2=fork+Vector2(cos(bough[0]),sin(bough[0]))*bough[1]*.45+Vector2(0,c.rng.randf_range(-6,4))
		var tip: Vector2=fork+Vector2(cos(bough[0])*bough[1]*1.12,sin(bough[0])*bough[1]*.92-6)
		c.stroke(fork,elbow,5.0,3.0,BARK[2])
		c.stroke(elbow,tip,3.0,1.0,BARK[2])
		c.line(fork+Vector2(-2,-2),elbow+Vector2(-1,-2),BARK[4])
		c.line(elbow+Vector2(0,-1),tip,BARK[3])
		tips.append_array([elbow.lerp(tip,.35),elbow.lerp(tip,.7),tip])
		for q in 2:
			var twig: Vector2=elbow.lerp(tip,.3+q*.35)
			var end: Vector2=twig+Vector2(c.rng.randf_range(-16,16),-c.rng.randf_range(10,22))
			c.stroke(twig,end,1.4,.6,BARK[2])
			tips.append(end)
	# Clouds of blossom: the dark ones behind first, then the light.
	tips.sort_custom(func(a: Vector2,b: Vector2) -> bool: return a.y>b.y)
	for layer in 3:
		for tip in tips:
			for q in 3:
				var at: Vector2=tip+Vector2(c.rng.randf_range(-15,15),c.rng.randf_range(-10,9)-layer*3)
				at.x=clampf(at.x,16,174)
				at.y=clampf(at.y,13,foot-60)
				c.tuft(at,c.rng.randf_range(8,15)-layer*2,c.rng.randf_range(6,10)-layer,BLOSSOM.slice(0,3) if layer==0 else BLOSSOM.slice(0,4) if layer==1 else BLOSSOM.slice(1))
	for k in 70:
		var at:=Vector2(c.rng.randf_range(20,170),c.rng.randf_range(20,foot-58))
		if _filled(int(at.x),int(at.y)): c.box(int(at.x),int(at.y),2,2,BLOSSOM[4])
	# Petals lie around the roots.
	for k in 90: c.box(int(95+c.rng.randfn(0,34)),foot-1-c.rng.randi()%2,2,1,BLOSSOM[2+c.rng.randi()%3])

func _mushrooms() -> void:
	var foot: int=c.h
	for k in 6:
		var x: float=5+k*6+c.rng.randf_range(-1.6,1.6)
		var high: float=c.rng.randf_range(3,10)
		var cap: float=c.rng.randf_range(2.4,5.0)
		c.stroke(Vector2(x,foot),Vector2(x+c.rng.randf_range(-1,1),foot-high),1.3,1.0,PALE_WOOD[4])
		c.line(Vector2(x+1,foot),Vector2(x+1,foot-high+1),PALE_WOOD[2])
		var ramp: Array=[Color("5a1a14"),Color("922a20"),Color("c44632"),Color("e8785a")] if k%2 else [Color("6b3f18"),Color("a56a26"),Color("d29a42"),Color("f0c878")]
		for y in int(cap*.9)+1:
			var half: float=cap*sqrt(1.0-pow(y/(cap*.95),2.0)) if y<cap*.95 else 0.0
			for xx in range(int(-half),int(half)+1): c.put(int(x)+xx,int(foot-high)-y,c.tone(ramp,.45-xx/cap*.3+y/cap*.45,xx,y,.3))
		c.box(int(x-cap*.7),int(foot-high)+1,int(cap*1.4),1,PALE_WOOD[1])
		if k%2: for spot: Vector2 in [Vector2(-1,-2),Vector2(1,-1),Vector2(0,-3)]: if spot.y>-cap: c.dot(Vector2(x,foot-high)+spot,PAPER[3])
	for k in 7: c.tuft(Vector2(c.rng.randf_range(2,38),foot),c.rng.randf_range(2,4),1.5,LEAF)

func _lilies() -> void:
	var foot: int=c.h
	var leaf: Array=[Color("17352c"),Color("28543a"),Color("3f7848"),Color("639a56")]
	for k in 7:
		var x: float=6+k*12+c.rng.randf_range(-3,3)
		var half: float=c.rng.randf_range(4.5,7.5)
		var y: int=foot-2-k%2
		for xx in range(int(-half),int(half)+1):
			if xx in [1,2] and k%2: continue
			c.put(int(x)+xx,y,leaf[3 if xx<0 else 2])
			c.put(int(x)+xx,y+1,leaf[1])
			if absf(xx)<half-2: c.put(int(x)+xx,y-1,leaf[2])
		if k in [1,4,6]:
			for q in 5: c.stroke(Vector2(x,y-2),Vector2(x+(q-2)*2.2,y-7+absf(q-2)*1.4),1.2,.8,[Color("c86a92"),Color("e698b4"),Color("fbd6e2"),Color("f2b6ca"),Color("c86a92")][q])
			c.dot(Vector2(x,y-4),GOLD[3])

## A boulder. Under snow it wears a cap (the look does that).
func _rock() -> void:
	var foot: int=c.h
	var ramp: Array=[Color("242c38"),Color("36414f"),Color("4c5968"),Color("667484"),Color("8593a0")]
	for boulder: Array in ([[38,16,22,17],[18,9,14,10],[54,6,8,6]] if c.rng.randf()<.5 else [[26,15,21,16],[46,10,15,11],[8,5,7,5]]):
		var seed_at: int=c.rng.randi()%999
		for y in range(-boulder[3],boulder[3]+1):
			for x in range(-boulder[2],boulder[2]+1):
				var u: float=float(x)/boulder[2]
				var v: float=float(y)/boulder[3]
				var facet: float=floorf(atan2(v,u)*2.4+seed_at)
				if pow(absf(u),2.6)+pow(absf(v),2.2)>1.0-.10*c.chance(int(facet),1,seed_at): continue
				var bright: float=.54-u*.26-v*.34+(c.chance(int(facet),int((absf(u)+absf(v))*2.2),seed_at)-.5)*.30+(c.chance(x+40,y+40,seed_at)-.5)*.12
				c.put(boulder[0]+x,foot-boulder[1]+y+2,c.tone(ramp,bright,x,y,.3))
	if look!="snow": _mossy(.30)

## Frozen water: it repeats downwards. The game lays it in columns that step down from the rock.
func _icefall() -> void:
	c.wrap_x=true
	c.wrap_y=true
	for y in c.h:
		for x in c.w:
			var rope: float=c.noise(x+sin(y*TAU/c.h*2.0)*1.6,y,13,3,5)
			var fine: float=c.noise(x,y,26,8,7)
			var bright: float=.16+rope*.62+fine*.30-(.20 if c.noise(x,y,9,20,9)>.70 else 0.0)
			var colour: Color=c.tone(ICE,bright,x,y,.6)
			colour.a=.80 if bright<.75 else .92
			c.img.set_pixel(x,y,colour)

func _ice_foot() -> void:
	var foot: int=c.h
	for k in 11:
		var x: float=36+c.rng.randfn(0,13)
		var high: float=c.rng.randf_range(5,17)*(1.0-absf(x-36)/52.0)
		var wide: float=c.rng.randf_range(3,6)
		c.poly([Vector2(x-wide,foot),Vector2(x-wide*.3,foot-high),Vector2(x+wide*.2,foot-high*.9),Vector2(x+wide,foot)],ICE[1+k%2])
		c.poly([Vector2(x-wide,foot),Vector2(x-wide*.3,foot-high),Vector2(x-wide*.1,foot)],ICE[3])
		c.line(Vector2(x-wide*.3,foot-high),Vector2(x-wide*.8,foot-1),ICE[4])
	for k in 16: c.tuft(Vector2(36+c.rng.randfn(0,16),foot-1),c.rng.randf_range(3,6),2.4,SNOW)

func _icicles() -> void:
	for k in 13:
		var x: float=k*5+c.rng.randf_range(0,2)
		var long: float=c.rng.randf_range(5,19)
		c.poly([Vector2(x,0),Vector2(x+4,0),Vector2(x+2.2,long)],ICE[2])
		c.line(Vector2(x+1,0),Vector2(x+2,long-1),ICE[4])
		c.line(Vector2(x+3,0),Vector2(x+2,long-2),ICE[1])

## An arch the wind has cut from a glacier; the sky shines through it.
func _ice_arch() -> void:
	var foot: int=c.h
	for y in c.h:
		for x in c.w:
			var u: float=(x-78)/75.0
			var v: float=(foot-y)/112.0
			var outer: float=pow(absf(u),2.3)+pow(v,2.3)
			var iu: float=(x-81)/(48.0+c.noise(x,y,8,6,3)*5.0)
			var iv: float=(foot-y)/(82.0+c.noise(x,y,9,5,4)*7.0)
			var inner: float=pow(absf(iu),2.2)+pow(iv,2.2)
			if outer>1.0+(c.noise(x,y,17,13,8)-.5)*.10 or inner<1.0: continue
			# Layers follow the arch; cracks run across it.
			var layer: float=sin(outer*24.0+c.noise(x,y,9,9,6)*4.0)
			var bright: float=.42-u*.16+layer*.16+(c.noise(x,y,34,26,7)-.5)*.34+(.30 if outer>.93 else 0.0)-(.22 if inner<1.10 else 0.0)
			var colour: Color=c.tone(ICE,bright,x,y,.6)
			colour.a=.88 if bright<.8 else 1.0
			c.img.set_pixel(x,y,colour)
	var solid: Image=c.img.duplicate()
	for k in 7: c.root(Vector2(12+k*22,foot-30-c.rng.randf()*70),c.rng.randf_range(.6,2.4),26,1.0,[ICE[0],ICE[1]],.5,1)
	for y in c.h: for x in c.w: if solid.get_pixel(x,y).a<=0: c.img.set_pixel(x,y,Color(0,0,0,0))
	for k in 15:
		# Icicles inside.
		var angle: float=lerpf(PI*.14,PI*.86,(k+c.rng.randf()*.6)/15.0)
		var at:=Vector2(81+cos(angle)*49,foot-sin(angle)*84)
		var long: float=c.rng.randf_range(5,20)
		c.poly([at+Vector2(-2,-3),at+Vector2(2,-3),at+Vector2(0,long)],ICE[2])
		c.line(at+Vector2(-1,-3),at+Vector2(0,long-1),ICE[4])
	# Snow on its back and at its feet.
	for x in range(8,149):
		for y in c.h:
			if not _filled(x,y): continue
			for q in 2+int(c.noise(x,3,12,1,9)*4.0): c.put(x,y-1+q,SNOW[3] if q<2 else SNOW[2])
			break
	for side in [-1,1]: for k in 9: c.tuft(Vector2(78+side*62+c.rng.randfn(0,8),foot-1),c.rng.randf_range(4,7),2.6,SNOW)

## Falling water: strands that repeat downwards; the game lets two layers of it run.
func _water() -> void:
	c.wrap_x=true
	c.wrap_y=true
	for y in c.h:
		for x in c.w:
			var strand: float=c.noise(x,y,12,2,5)*.7+c.noise(x,y,18,4,7)*.4
			var colour: Color=c.tone([Color("4a86a0"),Color("78b0c4"),Color("a8d2de"),Color("d8f0f4"),Color("ffffff")],strand*1.1-.06,x,y,.6)
			colour.a=clampf(strand*1.5-.18,.16,.95)
			c.img.set_pixel(x,y,colour)

## Still water in greys (the game colours it): bright under the surface, darker with every row.
func _pond() -> void:
	c.wrap_x=true
	for y in c.h:
		for x in c.w:
			var deep: float=y/float(c.h)
			var bright: float=.74-pow(deep,.55)*.52+(c.noise(x,y*3,8,40,5)-.5)*.22*(1.0-deep)
			var step: float=clampf(floorf(bright*9.0+c.dither(x,y)*.95)/9.0,.10,.92)
			c.img.set_pixel(x,y,Color(step,step,step))
	for k in 46:
		# Light broken on small waves, longer and rarer further down.
		var y: int=2+int(pow(c.rng.randf(),1.8)*60)
		var x: int=c.rng.randi()%128
		for q in int(c.rng.randf_range(4,9)+y*.12): c.put(x+q,y,Color(.92,.92,.92) if y<20 else Color(.66,.66,.66))
	for x in c.w:
		c.img.set_pixel(x,0,Color(1,1,1))
		if c.chance(x/3,1,7)>.3: c.img.set_pixel(x,1,Color(.94,.94,.94))

## Short strokes of light that run over it, in white.
func _ripples() -> void:
	c.wrap_x=true
	for k in 34:
		var y: int=int(pow(c.rng.randf(),1.5)*39)
		var x: int=c.rng.randi()%128
		var long: int=int(c.rng.randf_range(3,8)+y*.35)
		for q in long: c.put(x+q,y,Color(1,1,1,.85 if q>0 and q<long-1 else .4))

func _foam() -> void:
	for frame in 4:
		for k in 15:
			var phase: float=fposmod(c.chance(k,2,5)+frame*.25,1.0)
			var x: float=22+frame*44+(c.chance(k,1,5)-.5)*32*(.6+phase*.5)
			var r: float=1.4+phase*3.6
			var y: float=15-phase*9*(.5+c.chance(k,3,5))
			for yy in range(int(-r),int(r)+1):
				for xx in range(int(-r),int(r)+1):
					if Vector2(xx,yy).length()<=r and (1.0-phase*.85)>c.dither(int(x)+xx,int(y)+yy): c.put(int(x)+xx,int(y)+yy,Color("ffffff") if yy<0 else Color("c4e2ea"))

## A spider's web with dew on it.
func _web() -> void:
	var middle:=Vector2(28,28)
	var silk: Array=[Color(1,1,1,.30),Color(1,1,1,.55)]
	for k in 12: c.line(middle,middle+Vector2.from_angle(k*TAU/12+.1)*(25+(k%3)*2),silk[0])
	for ring in 7:
		for k in 12:
			if c.chance(k,ring,4)<.07: continue
			var a: Vector2=middle+Vector2.from_angle(k*TAU/12+.1)*(4+ring*3.4)
			var b: Vector2=middle+Vector2.from_angle((k+1)*TAU/12+.1)*(4+ring*3.4)
			var sag: Vector2=(middle-a.lerp(b,.5)).normalized()*(.6+ring*.22)
			c.line(a,a.lerp(b,.5)+sag,silk[ring%2])
			c.line(a.lerp(b,.5)+sag,b,silk[ring%2])
			if c.chance(k,ring,6)>.72: c.dot(a.lerp(b,.5)+sag,Color("ffffff"))
	c.disc(middle,1.6,Color(1,1,1,.8))
	c.stroke(Vector2(40,18),Vector2(44,22),1.6,1.2,Color("cfc8b8"))

func _cocoon() -> void:
	for y in range(3,28):
		var t: float=(y-3)/25.0
		var half: float=5.8*sin(PI*pow(t,.72))*.96+.4
		for x in range(int(-half),int(half)+1):
			var wrap: float=.18 if posmod(int(y+x*.7),4)==0 else 0.0
			c.put(7+x,y,c.tone([Color("6f695f"),Color("a09989"),Color("cbc4b2"),Color("ebe6d8")],.78-x/6.5*.42-wrap+(c.chance(x+9,y,3)-.5)*.14,x,y,.3))
	c.line(Vector2(7,0),Vector2(7,4),Color("cbc4b2"))
	c.box(5,13,2,3,Color("6f695f"))
