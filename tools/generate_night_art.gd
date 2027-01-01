extends SceneTree
## Paints what stands behind the ten duels of the night parade into res://art/night/ (every picture
## is drawn by this script; one dot here is two pixels on the screen). The arenas also borrow layers
## from art/land/ in their own colours; scripts/world/night_sky.gd lays everything together and
## moves what moves. Run it, then import:
##   godot --headless --path . --script res://tools/generate_night_art.gd [-- --only=fox,pit]
const Painter:=preload("res://tools/land_painter.gd")
const FOLDER: String="res://art/night/"
const LAMP:=Color("ffc46a")

## name: [width, height, painter]
var pictures: Dictionary={
	"moon_big":[76,76,_moon_big],"aurora":[400,90,_aurora],"lamp":[22,30,_lamp],"ghost":[24*8,36,_ghost],"parade":[16*8,20,_parade],
	"kettle_house":[1024,200,_kettle_house],
	"fox_hill":[1024,190,_fox_hill],"fox_gates":[960,300,_fox_gates],
	"storm_clouds":[800,190,_storm_clouds],"storm_peaks":[1024,280,_storm_peaks],"storm_halls":[1024,180,_storm_halls],
	"pit_wall":[512,360,_pit_wall],"pit_props":[1024,360,_pit_props],
	"sea_wrecks":[1024,150,_sea_wrecks],"sea_waves":[512,70,_sea_waves],
	"inn_paper":[512,360,_inn_paper],"inn_frame":[512,360,_inn_frame],
	"quarry_wall":[1024,270,_quarry_wall],
	"field_moon":[216,216,_field_moon],"field_hills":[1024,130,_field_hills],"field_grass":[512,110,_field_grass],
	"dead_hills":[1024,170,_dead_hills],"dead_field":[1024,190,_dead_field],
	"city_far":[1024,232,_city_far],"city_near":[1024,256,_city_near],
	"mirror_moon":[160,160,_mirror_moon],"mirror_hills":[1024,70,_mirror_hills],"mirror_gate":[260,120,_mirror_gate],"mirror_torii":[96,112,_mirror_torii]}
var c: LandPainter

func _initialize() -> void:
	var only: String=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): only=arg.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	for id: String in pictures:
		if not only.is_empty() and not Array(only.split(",")).any(func(part: String) -> bool: return id.begins_with(part)): continue
		var plan: Array=pictures[id]
		c=Painter.new(plan[0],plan[1],id.hash()&0xffffff)
		plan[2].call()
		c.img.save_png(FOLDER+id+".png")
		print("LAND ",id," ",c.w,"x",c.h)
	quit()

# --- Helpers ----------------------------------------------------------------------------------------------

## A ramp of colours from a dark one to a light one.
func _ramp(dark: String,light: String,steps: int=5) -> Array:
	var ramp: Array=[]
	for k in steps: ramp.append(Color(dark).lerp(Color(light),float(k)/(steps-1)))
	return ramp

## A moon with its seas and craters; `ramp` from its shadow to its light.
func _planet(centre: float,radius: float,ramp: Array,seas: Callable) -> void:
	c.wrap_x=false
	for y in c.h:
		for x in c.w:
			var d:=Vector2(x-centre,y-centre)/radius
			if d.length()>1.0: continue
			c.put(x,y,c.tone(ramp,.88-(d.x*.5+d.y*.6)*.24-d.length_squared()*.14+(c.clouds_of(x,y,9,9,4)-.5)*.22-seas.call(d),x,y,.6))

func _moon_big() -> void:
	_planet(37.5,34.0,[Color("8f9cc4"),Color("b0bcdc"),Color("d0d8ee"),Color("eaeefa"),Color("ffffff")],func(d: Vector2) -> float:
		var dark: float=0.0
		for sea: Array in [[-.34,-.26,.30],[.18,-.36,.20],[.38,.10,.24],[-.1,.36,.26],[-.55,.2,.16]]:
			if d.distance_to(Vector2(sea[0],sea[1]))+(c.chance(int(d.x*30+40)/2,int(d.y*30+40)/2,3)-.5)*.08<sea[2]: dark=.34
		return dark)

## A curtain of light, white: a bright hem, and rays that rise from it and die away.
func _aurora() -> void:
	for x in c.w:
		var ray: float=.25+.75*c.noise(x,0,50,1,3)*(.55+.45*c.noise(x,0,17,1,9))+.12*(c.chance(x,1,4)-.5)
		var tall: float=26.0+60.0*c.noise(x,0,23,1,5)
		for y in c.h:
			var up: float=c.h-4-y
			var light: float=ray*(1.0-up/tall)*(1.0 if up>3.0 else .45+up*.18) if up>=0.0 and up<tall else 0.0
			var steps: float=clampf(light*1.25,0,1)*7.0
			c.img.set_pixel(x,y,Color(1,1,1,(int(steps)+(1.0 if steps-int(steps)>c.dither(x,y) else 0.0))/7.0))

## A lantern that swings by itself.
func _lamp() -> void:
	c.wrap_x=false
	c.box(10,0,1,4,Color("120c10"))
	c.lantern(Vector2(10,15),10,Color("ffa24a"))
	for q in 3: c.box(9+q,27,1,3-q%2,Color("b8392c"))

## The flame of a fox, or of somebody nobody buried: white, the game gives it its colour.
func _ghost() -> void:
	c.wrap_x=false
	for f in 8:
		var turn: float=TAU*f/8
		for y in c.h:
			for x in 24:
				var up: float=c.h-5-y
				var rise: float=up/27.0
				if rise>1.0 or rise< -.16: continue
				var sway: float=(2.6*sin(turn-up*.20)+1.1*sin(turn*2.0-up*.4))*maxf(0.0,rise)
				var half: float=6.4*(sqrt(maxf(0.0,1.0-pow((rise-.12)/.28,2.0))) if rise<.12 else pow(1.0-(rise-.12)/.88,.85))
				var off: float=absf(x-11.5-sway)/maxf(half,.4)
				if off>=1.0: continue
				var heat: float=(1.0-off*off)*(1.15-rise)-.12*c.chance(x/2,posmod(y+f*4,32)/2,7)
				c.put(f*24+x,y,Color(1,1,1,[.28,.5,.78,1.0][clampi(int(heat*4.6),0,3)]))
		for k in 2:
			var gone: float=fposmod(float(f)/8.0+k*.5,1.0)
			c.put(f*24+11+int(4*sin(k*3.0+gone*4.0)),int(9-gone*9),Color(1,1,1,.7-gone*.5))

## Eight of the hundred that walk to the last gate: umbrella, lantern bearer, long neck, ogre,
## long nose, frog, cat with a drum, lute.
func _parade() -> void:
	c.wrap_x=false
	var ink: Array=[Color("0b0716"),Color("1c1330"),Color("3a2a52"),Color("6a5484")]
	for k in 8:
		var x: float=k*16+8
		if k!=0 and k!=5: c.poly([Vector2(x-3,19),Vector2(x+3,19),Vector2(x+2,9),Vector2(x-2,9)],ink[1])
		match k:
			0:
				c.poly([Vector2(x-6,12),Vector2(x+6,12),Vector2(x,1)],Color("7a2a3a"))
				c.line(Vector2(x-6,11),Vector2(x+6,11),Color("b8544c"))
				c.box(int(x)-1,12,2,7,ink[2])
				c.box(int(x)-1,7,3,2,Color("f0e4c8"))
				c.put(int(x),7,ink[0])
				c.box(int(x)-1,10,3,1,Color("d8506a"))
			1:
				c.disc(Vector2(x,7),2.4,ink[2])
				c.line(Vector2(x+2,10),Vector2(x+6,4),ink[3])
				c.box(int(x)+5,5,3,5,Color("ffb050"))
			2:
				for q in 9: c.put(int(x+sin(q*.7)*1.6),9-q,Color("d8c4b0"))
				c.disc(Vector2(x+1,1.5),2.0,Color("e8d8c4"))
				c.box(int(x)-1,0,3,1,ink[0])
				c.poly([Vector2(x-3,19),Vector2(x+4,19),Vector2(x+2,9),Vector2(x-2,9)],Color("5a2a4e"))
			3:
				c.poly([Vector2(x-4,19),Vector2(x+4,19),Vector2(x+4,8),Vector2(x-4,8)],Color("7a2c2a"))
				c.disc(Vector2(x,6),3.0,Color("94382e"))
				for side in [-1,1]: c.line(Vector2(x+side*2,4),Vector2(x+side*3,1),Color("e8d8b0"))
				c.stroke(Vector2(x+5,12),Vector2(x+7,2),1.0,1.6,ink[3])
			4:
				c.disc(Vector2(x,6),2.6,Color("8a2f2c"))
				c.line(Vector2(x+2,6),Vector2(x+6,6),Color("b84a3c"))
				c.box(int(x)-1,2,3,2,ink[0])
				c.poly([Vector2(x-2,10),Vector2(x-7,16),Vector2(x-2,17)],ink[2])
			5:
				c.round_thing(Vector2(x,14),5,4.4,[Color("1a2c26"),Color("2c4a3a"),Color("44704e"),Color("6a9a68")])
				for side in [-1,1]: c.disc(Vector2(x+side*2.4,10),1.5,Color("8ab87a"))
				c.box(int(x)-4,18,3,1,Color("2c4a3a"))
				c.box(int(x)+2,18,3,1,Color("2c4a3a"))
			6:
				c.disc(Vector2(x,7),2.8,Color("c8b49a"))
				for side in [-1,1]: c.poly([Vector2(x+side*3,6),Vector2(x+side*2.6,1.6),Vector2(x+side*.6,5)],Color("c8b49a"))
				c.disc(Vector2(x+3,13),2.6,Color("a83c34"))
				c.disc(Vector2(x+3,13),1.6,Color("e8d8b8"))
			7:
				c.round_thing(Vector2(x,6),4,4.6,[Color("3a2014"),Color("6a4024"),Color("9a6638"),Color("c89a5c")])
				c.line(Vector2(x,2),Vector2(x,-1),Color("6a4024"))
				c.box(int(x)-1,5,3,1,ink[0])

# --- Kettle Hollow --------------------------------------------------------------------------------------------

## The tea house in the bamboo. Beside it hangs a kettle over the fire, and the kettle has a tail.
func _kettle_house() -> void:
	var foot: int=156
	var wall: Array=_ramp("0b1a18","6d7f63")
	var straw: Array=_ramp("0e1f1b","7d8c5e")
	var green: Array=_ramp("0c1e1a","3b6a53",4)
	for k in 13: c.cedar(c.rng.randf()*c.w,foot,c.rng.randf_range(60,112),c.rng.randf_range(24,36),_ramp("0e2320","2f5a4d",4))
	for k in 34: c.tuft(Vector2(c.rng.randf()*c.w,foot-c.rng.randf_range(0,9)),c.rng.randf_range(9,20),c.rng.randf_range(6,12),green)
	c.thatched(Vector2(150,foot-4),84,28,wall,straw,LAMP)
	c.thatched(Vector2(512,foot-2),150,42,wall,straw,LAMP)
	c.thatched(Vector2(842,foot-4),70,26,wall,straw,LAMP)
	c.fence(224,404,foot+2,20,wall)
	c.fence(690,792,foot+2,20,wall)
	# Lanterns under the eaves, wood for the winter, a tub with its ladle.
	for x: int in [430,594]: c.lantern(Vector2(x,foot-46),5)
	for q in 16: c.disc(Vector2(606+(q%6)*5+(q/6)*2.5,foot-3-(q/6)*4.4),2.3,wall[4] if q%3 else wall[3])
	for q in 5: c.disc(Vector2(606+q*5,foot-3),1.0,wall[1])
	c.box(412,foot-13,16,13,wall[2])
	for q in 3: c.box(412+q*6,foot-13,1,13,wall[1])
	c.box(411,foot-10,18,1,wall[4])
	c.line(Vector2(418,foot-14),Vector2(432,foot-20),wall[4])
	# The hearth in the yard: three poles, a chain, the kettle.
	var iron: Array=[Color("10151a"),Color("222b33"),Color("3a4650"),Color("61707a"),Color("9aa9ae")]
	var x: int=664
	for q in 9: c.stone(Vector2(x-16+q*4,foot),3.4,2.4,iron)
	for q in 3: c.stroke(Vector2(x-9+q*7,foot-2),Vector2(x-2+q*3,foot-6),1.6,1.4,Color("4a2c1a"))
	for side: float in [-1.0,.15,1.0]: c.stroke(Vector2(x+side*24,foot+1),Vector2(x+side*2,foot-58),1.5,1.1,wall[3 if side<0 else 2])
	for q in 9: c.box(x-(q%2),foot-54+q*2,1+q%2,2,iron[3])
	for q in 17: c.dot(Vector2(x,foot-30)+Vector2(cos(PI+PI*q/16)*9,sin(PI+PI*q/16)*8),iron[3])
	for q in 11: c.disc(Vector2(x-10-q*1.5,foot-22-sin(q*.32)*9),3.4-absf(q-6)*.28,Color("5a3a24") if q%4<2 else Color("a8784a"))
	c.round_thing(Vector2(x,foot-22),13,10,iron)
	c.stroke(Vector2(x+10,foot-24),Vector2(x+18,foot-31),2.2,1.3,iron[2])
	c.box(x-6,foot-32,13,2,iron[4])
	c.box(x-1,foot-35,3,3,iron[3])
	c.stone_lantern(Vector2(330,foot+3),32,_ramp("121d1e","74867c"),LAMP)
	c.stone_lantern(Vector2(944,foot+3),30,_ramp("121d1e","74867c"),LAMP)
	c.ground(foot+3,green,90)
	for q in 12: c.stone(Vector2(512+sin(q*1.1)*9,foot+3+q*3),7.0+q*.5,2.0+q*.15,_ramp("1a2b28","6f8578"))

# --- Shrine of Nine Tails ---------------------------------------------------------------------------------------

## The hill behind the shrine: red gates climb it, and small lights stand beside them.
func _fox_hill() -> void:
	var back: Array=_ramp("371d42","7a4a72",4)
	var front: Array=_ramp("2a1536","613660",4)
	c.wooded_hill(18,60,5,41,back,6,8,7)
	for k in 15: c.cedar(c.rng.randf()*c.w,c.rng.randf_range(74,96),c.rng.randf_range(34,58),c.rng.randf_range(14,22),back)
	c.pagoda(Vector2(250,60),3,40,_ramp("2a1536","8e5a7c"),_ramp("22102e","6a3e62",4),Color("ffb27a"))
	c.wooded_hill(70,50,4,53,front,8,9,9)
	var red: Array=[Color("4a1530"),Color("7d2438"),Color("b23c3c")]
	for path: Array in [[330,150,-6.4,-3.2,24],[176,72,7.0,-1.2,9],[720,152,7.2,-3.0,26]]:
		for k in path[4]:
			var at:=Vector2(path[0]+k*path[2],path[1]+k*path[3])
			c.box(int(at.x)-4,int(at.y),9,1,Color("a8748c"))
			c.box(int(at.x)-4,int(at.y)+1,9,1,Color("3a1c40"))
			if k%2==0: c.torii(at,19-k*.45,red,Color("1c0d26"))
			if k%5==2: c.box(int(at.x)+8,int(at.y)-4,2,3,Color("ffd08a"))

## The tunnel of gates, seen from inside its mouth. `size` 1 is 46 dots high.
func _gate(foot: Vector2,size: float,red: Array,black: Array) -> void:
	var half: float=20.0*size
	var tall: float=46.0*size
	var thick: int=maxi(2,int(4.4*size))
	for side in [-1,1]:
		for y in int(tall):
			for k in thick:
				var bright: float=.92-float(k)/thick*.8+(c.chance(k/2,int(y/(5.0+size*2.0)),int(size*90)+side)-.5)*.24
				var colour: Color=c.tone(red if y>5.0*size else black,bright,k,y,.35)
				c.put(int(foot.x+side*(half-float(y)/tall*1.6*size)-thick*.5)+k,int(foot.y)-y,colour)
		# A collar where the pillar meets the black foot.
		c.box(int(foot.x+side*half-thick*.5)-1,int(foot.y-5.4*size),thick+2,maxi(1,int(size*.7)),black[2])
	var beam: int=maxi(2,int(3.2*size))
	for x in range(int(-half-5*size),int(half+5*size)+1):
		for y in beam: c.put(int(foot.x)+x,int(foot.y-tall*.80)+y,c.tone(red,.9-float(y)/beam*.7+(c.chance((x+300)/9,y/2,3)-.5)*.2,x,y,.35))
	for x in range(int(-half-10*size),int(half+10*size)+1):
		var bend: int=int(pow(absf(x)/(half+10*size),3.0)*3.4*size)
		for y in beam: c.put(int(foot.x)+x,int(foot.y-tall)+y-bend,c.tone(red,.8-float(y)/beam*.7,x,y,.35))
		for y in maxi(1,int(2.4*size)): c.put(int(foot.x)+x,int(foot.y-tall)-1-y-bend,black[2] if y==int(2.4*size)-1 else black[1])
	if size>.8:
		c.box(int(foot.x-2.6*size),int(foot.y-tall*.94),int(5.2*size),int(6.4*size),black[1])
		c.box(int(foot.x-1.9*size),int(foot.y-tall*.92),int(3.8*size),int(4.9*size),Color("8a6a4a").lerp(red[1],.35))
		for q in 3: c.box(int(foot.x-1.0*size),int(foot.y-tall*.905+q*1.5*size),int(2.0*size),maxi(1,int(size*.6)),black[0])

func _fox_gates() -> void:
	c.wrap_x=false
	var centre: float=480.0
	var black: Array=[Color("0c0714"),Color("180d22"),Color("2e1b3a")]
	var stone: Array=_ramp("231330","8f6f94")
	# The path between the gates: slabs that grow towards us.
	for y in range(222,300):
		var near: float=(y-220)/80.0
		var half: float=8+near*150
		var row: int=int(sqrt(near)*17.0)
		for x in range(int(-half),int(half)+1):
			var slab: int=int((x/half+1.0)*2.5+(row%2)*.5)
			var bright: float=.72-near*.42+(c.chance(slab,row,5)-.5)*.3
			c.put(int(centre)+x,y,c.tone(stone,bright,x,y,.4))
	for k in 9:
		var near: float=k/8.0
		var size: float=.42*pow(1.36,k)
		var red: Array=[Color("4a1420").lerp(Color("16091a"),near*.8),Color("8e2c2c").lerp(Color("321020"),near*.85),Color("cf5a3e").lerp(Color("561c2c"),near*.85),Color("ff9a62").lerp(Color("8a3440"),near*.85)]
		_gate(Vector2(centre-near*24.0,221+near*near*42),size,red,black)
	c.shimenawa(Vector2(380,102),Vector2(532,102),12,4.0,[Color("4a3040"),Color("7a5650"),Color("a8806a"),Color("cfa886")])
	for side: float in [-1.0,1.0]:
		c.stone_fox(Vector2(456+side*176,262),1.2,-side,_ramp("251634","a98cb0"))
		c.stone_lantern(Vector2(456+side*232,262),58,_ramp("2c1c3c","b096b4"),Color("ffc68a"))

# --- Thunder Terrace -----------------------------------------------------------------------------------------------

func _storm_clouds() -> void:
	for k in 9: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(44,86)),c.rng.randf_range(150,280),c.rng.randf_range(34,54),_ramp("1d2440","56617f"),26,.4)
	for k in 8: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(104,160)),c.rng.randf_range(160,300),c.rng.randf_range(34,54),_ramp("131830","414b6c"),26,.4)

func _storm_peaks() -> void:
	var rock: Array=_ramp("1b2138","4a5578")
	c.mountains(76,120,4,19,rock)
	c.dissolve(180,280,Color("2d3450"))
	var wall: Array=_ramp("161b30","5a6488")
	var tiles: Array=_ramp("10142a","46507a")
	for place: Array in [[150,5,54],[620,4,44],[900,3,38]]:
		var y: float=c.ridge_line(place[0],76,120,4,19,.8)+6
		c.pagoda(Vector2(place[0],y),place[1],place[2],wall,tiles,Color("ffe08a"))
		c.hall(Vector2(place[0]+58,y+13),52,17,wall,tiles,Color("ffe08a"),1)
		for k in 30:
			# The long stair down into the mist.
			c.box(int(place[0]+20+sin(k*.5)*12),int(y)+8+k*3,9,1,wall[4])
			c.box(int(place[0]+20+sin(k*.5)*12),int(y)+9+k*3,9,1,wall[0])
	for k in 40:
		var x: float=c.rng.randf()*c.w
		c.cedar(x,c.ridge_line(x,76,120,4,19,.8)+c.rng.randf_range(8,50),c.rng.randf_range(12,26),c.rng.randf_range(7,12),tiles)

func _storm_halls() -> void:
	var foot: int=134
	var wall: Array=_ramp("12172a","68749a")
	var tiles: Array=_ramp("0e1224","4c5882")
	var pines: Array=_ramp("0f1526","3a4668",4)
	for k in 20: c.cedar(c.rng.randf()*c.w,foot,c.rng.randf_range(50,96),c.rng.randf_range(20,32),pines)
	for x in c.w:
		for y in range(foot-18,foot): c.put(x,y,c.tone(wall,.46-(y-foot+18)*.02+(c.chance(x/6,y/4,3)-.5)*.12,x,y,.3) if x%30 else wall[0])
		for y in 4: c.put(x,foot-22+y,tiles[clampi(4-y,0,4)] if x%4 else tiles[1])
	for b: Array in [[130,96,38,2],[420,64,30,1],[660,108,42,2],[930,70,30,1]]: c.hall(Vector2(b[0],foot),b[1],b[2],wall,tiles,Color("ffdf86"),b[3])
	var wood: Array=[Color("151224"),Color("2a2036"),Color("402c40"),Color("5a3a48"),Color("7a4e54")]
	var skin: Array=[Color("3e4262"),Color("545a7c"),Color("6c7294"),Color("858aa8")]
	for x: int in [270,540,800]: c.drum(Vector2(x,foot-34),19,wood,skin)
	for x: int in [30,216,350,486,598,742,866,1000]:
		# Tall poles; the storm has torn their banners.
		c.box(x,foot-104,2,106,wall[1])
		c.box(x,foot-104,1,106,wall[4])
		for q in 40:
			var torn: int=int(18*(1.0-.4*c.chance(q/3,x,5)))
			for xx in torn: c.put(x+2+xx,foot-100+q+int(sin(xx*.4+x)*2.0),c.tone([Color("2a2f52"),Color("434c7c"),Color("6a76a8")],.5+.45*sin(xx*.5+q*.12),xx,q,.4))
	for x: int in [184,392,720,980]: c.stone_lantern(Vector2(x,foot+3),26,_ramp("151a2e","7884a6"),Color("ffe08a"))
	c.ground(foot+2,_ramp("121626","333d5c",4),70)

# --- The Hundred-Leg Pit ----------------------------------------------------------------------------------------------

## The rock of the old mine, laid in both directions: strata, veins of gold, and what lies in stone.
func _pit_wall() -> void:
	c.wrap_y=true
	var rock: Array=[Color("0f0908"),Color("1a100e"),Color("271814"),Color("36221b"),Color("493026")]
	c.cells(10,8,23,.8,func(x: int,y: int,cell: int,edge: float,place: Vector2) -> void:
		var band: float=sin((y+c.noise(x,y,4,3,5)*46)*.098)*.14
		var bright: float=.44+(c.chance(cell,3,1)-.5)*.34-(place.x*.6+place.y)*.008+(c.clouds_of(x,y,16,12,9)-.5)*.34+band
		if edge<2.2: bright-=.36
		c.put(x,y,c.tone(rock,bright,x,y,.6)))
	var gold: Array=[Color("4a2a12"),Color("8a5a20"),Color("d09a38"),Color("ffdc84")]
	for k in 8: c.root(Vector2(c.rng.randf()*c.w,c.rng.randf()*c.h),c.rng.randf()*TAU,c.rng.randi_range(40,90),3.0,gold,.34,2)
	for k in 70: c.put(c.rng.randi()%c.w,c.rng.randi()%c.h,gold[2+k%2])
	# Older than the mountain: a shell, and a thing with a hundred legs.
	var bone: Array=[Color("33241c"),Color("5a4436"),Color("806650"),Color("a58a6c")]
	for q in 70:
		var turn: float=q*.23
		c.disc(Vector2(118,92)+Vector2.from_angle(turn)*(2.0+turn*1.7),1.2+turn*.16,bone[1+(q%5)/2])
	for k in 22:
		var at:=Vector2(316+k*7,226+sin(k*.36)*20)
		var way: float=cos(k*.36)*.8
		for side: float in [-1.0,1.0]:
			c.line(at,at+Vector2(-3,side*13).rotated(way),bone[1])
			c.line(at+Vector2(-3,side*13).rotated(way),at+Vector2(2,side*17).rotated(way),bone[1])
		c.stone(at,4.6,5.4,bone,rock[0],.3)
	for k in 14:
		# Marks of the picks.
		var at:=Vector2(c.rng.randf()*c.w,c.rng.randf()*c.h)
		for q in 4: c.line(at+Vector2(q*4,q%2),at+Vector2(q*4-3,8+q%2),rock[4])

## What the miners left: frames of timber, lamps, ladders, chains, rails and a cart.
func _pit_props() -> void:
	var foot: int=248
	var wood: Array=[Color("120a08"),Color("26170f"),Color("3c2517"),Color("573722"),Color("7a5233")]
	var iron: Array=[Color("14100f"),Color("2a2422"),Color("463c38"),Color("6c5f58"),Color("988a80")]
	var gold: Array=[Color("4a2a12"),Color("8a5a20"),Color("d09a38"),Color("ffdc84")]
	for k in 6:
		var x: int=40+k*170
		c.timber(x-6,40,12,foot-36,wood)
		c.timber(x-86,30,172,12,wood)
		for side in [-1,1]:
			c.stroke(Vector2(x+side*6,92),Vector2(x+side*44,42),3.4,3.0,wood[1])
			c.line(Vector2(x+side*6-2,90),Vector2(x+side*44-2,40),wood[3])
		c.box(x-9,38,18,5,iron[2])
		for q in 4: c.put(x-7+q*5,40,iron[4])
		# The lamp on its chain (the game lets it swing and glow).
		if k%2==0:
			for q in 14: c.box(x+26+(q%2),42+q*2,1+(q+1)%2,2,iron[3])
			c.lantern(Vector2(x+27,78),7,Color("ffa040"))
	# The mouth of the tunnel stands between two double frames.
	for x: int in [330,492]: c.timber(x-9,130,20,foot-126,wood)
	c.timber(312,114,202,18,wood)
	c.box(312,132,202,2,wood[0])
	for q in 5: c.disc(Vector2(326+q*44,122),1.8,iron[4])
	c.box(392,98,44,17,wood[3])
	c.box(394,100,40,13,wood[1])
	for q in 4: c.box(399+q*8,103,5,1+(q%2)*5,Color("d8b48a"))
	# A ladder, a chain with its hook, baskets.
	for y in range(46,foot,7): c.box(596,y,18,2,wood[3])
	for x: int in [594,613]: c.timber(x,40,3,foot-40,wood)
	for q in 52: c.box(720+(q%2),42+q*2,1+(q+1)%2,2,iron[3])
	for q in 14: c.dot(Vector2(717,152)+Vector2.from_angle(-1.2+q*.32)*5,iron[4])
	# Rails out of the tunnel, and a cart that nobody has emptied.
	for x in range(330,900,13): c.box(x,foot-1,8,3,wood[1])
	c.box(330,foot-4,570,2,iron[3])
	c.box(330,foot-4,570,1,iron[4])
	var cart:=Vector2(812,foot-5)
	for q in 15: c.stone(cart+Vector2(c.rng.randf_range(-19,19),-26-c.rng.randf_range(0,7)),c.rng.randf_range(4,8),c.rng.randf_range(3,6),_ramp("1a100e","5e4132"))
	for q in 9: c.stone(cart+Vector2(c.rng.randf_range(-16,16),-29-c.rng.randf_range(0,6)),2.4,1.8,gold)
	c.poly([cart+Vector2(-26,-26),cart+Vector2(26,-26),cart+Vector2(20,-6),cart+Vector2(-20,-6)],wood[2])
	for q in 3: c.line(cart+Vector2(-25+q*2,-20+q*5),cart+Vector2(25-q*2,-20+q*5),wood[1])
	c.line(cart+Vector2(-26,-26),cart+Vector2(26,-26),wood[4])
	for x: float in [-22.0,0.0,20.0]: c.stroke(cart+Vector2(x,-26),cart+Vector2(x*.8,-6),1.1,1.1,iron[2])
	for x: float in [-12.0,12.0]:
		c.disc(cart+Vector2(x,-3),5.6,iron[1])
		c.disc(cart+Vector2(x-.6,-3.6),4.2,iron[3])
		c.disc(cart+Vector2(x,-3),1.6,iron[0])
	for heap: Array in [[80,44],[250,30],[566,34],[950,52]]:
		for q in 26:
			var u: float=c.rng.randf_range(-1,1)
			c.stone(Vector2(heap[0]+u*heap[1],foot-c.rng.randf()*heap[1]*.42*(1.0-absf(u))),c.rng.randf_range(4,10),c.rng.randf_range(3,7),_ramp("150c0a","513628"),Color("0c0706"))
		for q in 5: c.stone(Vector2(heap[0]+c.rng.randf_range(-.6,.6)*heap[1],foot-c.rng.randf()*heap[1]*.3),2.4,1.8,gold)
	for pick: Array in [[210,-1.0],[640,1.0]]:
		c.stroke(Vector2(pick[0],foot),Vector2(pick[0]+pick[1]*22,foot-40),1.5,1.3,wood[4])
		c.stroke(Vector2(pick[0]+pick[1]*8,foot-44),Vector2(pick[0]+pick[1]*36,foot-34),1.0,1.6,iron[4])
	c.ground(foot+1,_ramp("100a09","3a2820",4),60)

# --- The Black Shallows -----------------------------------------------------------------------------------------------

const DEEP: Array[Color]=[Color("060b16"),Color("0b1424"),Color("121f35"),Color("1d3049"),Color("4a6a8c")]

## Ships that did not carry a barrel, and a gate that stands in the sea. The horizon is at 90.
func _sea_wrecks() -> void:
	var line: int=90
	var far: Array=_ramp("0f1a2e","2a4060")
	c.mountains(62,24,7,31,far.slice(0,4))
	for x in c.w: for y in range(86,line): c.put(x,y,far[1])
	var hull: Array=_ramp("070d18","3a4e68")
	var cloth: Array=_ramp("0c1424","66809c")
	for ship: Array in [[130,1.0,-.16],[330,.5,.10],[610,.8,.2],[884,.62,-.08]]:
		var s: float=ship[1]
		var foot:=Vector2(ship[0],line+2)
		var up:=Vector2(sin(ship[2]),-cos(ship[2]))
		var side: Vector2=-up.orthogonal() if up.orthogonal().x<0 else up.orthogonal()
		# The hull lies on its side, half full of sand; its ribs show.
		c.poly([foot+Vector2(-52,-16)*s,foot+Vector2(-40,-9)*s,foot+Vector2(44,-13)*s,foot+Vector2(66,-26)*s,foot+Vector2(58,2)*s,foot+Vector2(-44,2)*s],hull[1])
		c.line(foot+Vector2(-52,-16)*s,foot+Vector2(-40,-9)*s,hull[4])
		c.line(foot+Vector2(-40,-9)*s,foot+Vector2(44,-13)*s,hull[4])
		c.line(foot+Vector2(44,-13)*s,foot+Vector2(66,-26)*s,hull[4])
		for q in 3: c.line(foot+Vector2(-42,-6+q*3)*s,foot+Vector2(58,-10+q*4)*s,hull[2])
		for q in 6: c.stroke(foot+Vector2(4+q*7,1)*s,foot+Vector2(8+q*7,-9-q%2*3)*s,1.0,.8,hull[0])
		c.stroke(foot+up*4*s,foot+up*84*s,2.2*s,1.2*s,hull[2])
		c.line(foot+up*4*s-side*1.6*s,foot+up*84*s-side*1.0*s,hull[4])
		c.stroke(foot+up*74*s-side*30*s,foot+up*70*s+side*30*s,1.2*s,1.0*s,hull[3])
		for x in range(int(-27*s),int(23*s)):
			# What is left of the sail.
			var u: float=x/(27.0*s)
			var long: int=int(46*s*(.55+.45*c.chance((x+90)/4,int(ship[0]),7))*(1.0 if u<.3 else .5))
			for q in long:
				if c.chance((x+90)/5,q/6,int(ship[0]))>.90: continue
				var at: Vector2=foot+up*(72*s-q)+side*(x+sin(q*.12)*2.0)
				c.dot(at,c.tone(cloth,.42+.28*sin(x*.35+q*.05)-u*.14,x,q,.5))
		for end: float in [-50.0,56.0]: c.line(foot+up*82*s,foot+Vector2(end,-14)*s,hull[3])
	# The gate in the water: the tide has been at its feet for a thousand years.
	c.torii(Vector2(470,line+2),52,[Color("2a1420"),Color("4e1f2a"),Color("7d3034")],Color("0b1220"))
	for rock: Array in [[250,16,9],[730,22,14],[762,12,8],[1000,18,10]]:
		c.stone(Vector2(rock[0],line),rock[1],rock[2],hull,hull[0])
		for q in 5: c.put(rock[0]-6+q*3,line-int(rock[2]*.7),hull[4])
	c.reflect(line,DEEP,.5)

## One long wave, laid three times one behind the other: a crest with foam, and scales of light below.
func _sea_waves() -> void:
	for x in c.w:
		var crest: float=12+4.0*sin(TAU*x*5/c.w)+2.4*sin(TAU*x*11/c.w+1.3)+1.4*sin(TAU*x*23/c.w)
		var steep: float=cos(TAU*x*5/c.w)
		for y in range(int(crest),c.h):
			var deep: float=y-crest
			var bright: float=.62-deep*.018+(c.noise(x,y,40,9,5)-.5)*.3-steep*.08
			# Bows of light, like the scales of a fish.
			var row: int=int(deep/9.0)
			var u: float=fposmod(x+(row%2)*8,16.0)/8.0-1.0
			if deep>6 and absf(fposmod(deep,9.0)-6.4*(1.0-u*u*.8)-1.2)<.7 and c.chance(x/16,row,8)>.35: bright+=.24
			c.put(x,y,c.tone(DEEP.slice(0,4),bright,x,y,.6))
		var foam: float=c.noise(x,0,64,1,4)
		c.put(x,int(crest),Color("a9c1da") if foam>.42 else DEEP[4])
		if foam>.58:
			c.put(x,int(crest)+1,Color("7f9bbd"))
			if steep>.2: c.put(x,int(crest)+2+int(c.chance(x,1,6)*3),Color("5d7a9c"))

# --- The Quiet Inn ------------------------------------------------------------------------------------------------------

## Paper with lamps behind it. (The shadow of the innkeeper walks between this picture and the next.)
func _inn_paper() -> void:
	c.wrap_y=true
	var paper: Array=[Color("6e4526"),Color("8f6036"),Color("b07f48"),Color("cf9f5e"),Color("e8c281")]
	for y in c.h:
		for x in c.w:
			var lamp: float=Vector2((fposmod(x,256.0)-150.0)/118.0,(y-196)/104.0).length()
			c.put(x,y,c.tone(paper,.86-lamp*.46+(c.clouds_of(x,y,32,22,5)-.5)*.16+(c.chance(x/2,y/7,2)-.5)*.05,x,y,.7))
	# A pine stands outside in the lamplight.
	for branch: Array in [[286,150,1.0],[420,128,-1.0],[96,170,1.0]]:
		var at:=Vector2(branch[0],branch[1])
		for q in 46: c.disc(at+Vector2(branch[2]*q*1.4,sin(q*.14)*5),1.8-q*.03,paper[0])
		for q in 7: c.tuft(at+Vector2(branch[2]*(10+q*9),sin(q*1.7)*4-3),12,4,paper.slice(0,2))
	for patch: Array in [[52,232],[214,214],[330,246],[470,220]]:
		# Holes mended with flowers of paper.
		for q in 5: c.disc(Vector2(patch[0],patch[1])+Vector2.from_angle(TAU*q/5-.3)*3.4,2.6,paper[4])
		c.disc(Vector2(patch[0],patch[1]),1.4,paper[3])

func _inn_frame() -> void:
	c.wrap_y=true
	var wood: Array=[Color("160c08"),Color("26160e"),Color("3a2316"),Color("543521"),Color("74502f")]
	for door in 8:
		var x0: int=door*64
		for y in range(96,300):
			for x in 64:
				if y<262 and x>2 and x<61 and (x-3)%12!=11 and (y-96)%18!=17: continue
				if y>=262: c.put(x0+x,y,c.tone(wood,.44+(c.chance(x/9+door*9,y/2,3)-.5)*.3-(.3 if x<3 or x>60 or y<265 or y>296 else 0.0),x,y,.3))
				else: c.put(x0+x,y,wood[3] if x<2 else wood[1] if x>61 else wood[2])
		if door%2==0:
			# A field of waves on the lower boards.
			for q in 4: for t in 14: c.dot(Vector2(x0+14+q*12,290)+Vector2.from_angle(PI+PI*t/13)*8,wood[4])
		c.box(x0+(56 if door%2==0 else 4),190,4,12,wood[0])
	for y in range(0,96):
		for x in c.w: c.put(x,y,c.tone(wood.slice(0,4),.42+(c.chance(x/14,y/3,8)-.5)*.24,x,y,.3))
	# The carving above the doors: cranes over the sea; light comes through it.
	for bay in 4:
		var x0: int=bay*128+18
		c.box(x0,62,100,24,Color("a8743f"))
		for x in range(0,100): for q in 2: c.put(x0+x,81+q+int(sin(x*.32)*2.0),wood[1])
		for q in 3:
			var at:=Vector2(x0+20+q*28,72-(q%2)*3)
			c.poly([at+Vector2(-9,-4),at+Vector2(0,1),at+Vector2(9,-5),at+Vector2(3,4),at+Vector2(-3,4)],wood[1])
			c.line(at+Vector2(0,2),at+Vector2(-7,6),wood[1])
			c.line(at+Vector2(2,1),at+Vector2(7,-1),wood[1])
		for edge: Array in [[0,62,100,2],[0,84,100,2],[0,62,2,24],[98,62,2,24]]: c.box(x0+edge[0],edge[1],edge[2],edge[3],wood[3])
	for x in 4:
		c.timber(x*128-7,0,15,c.h,wood)
		c.box(x*128-9,88,19,3,wood[0])
	c.timber(0,88,c.w,10,wood)
	c.timber(0,298,c.w,12,wood)
	c.box(0,310,c.w,50,wood[0])
	for x in range(0,c.w,32): c.timber(x+12,310,8,50,wood.slice(0,4))
	c.timber(0,14,c.w,12,wood)
	# A board with the name of the house, 宿.
	c.box(242,34,30,26,wood[4])
	c.box(244,36,26,22,wood[1])
	for s: Array in [[257,38,257,40],[248,42,266,42],[248,42,248,45],[266,42,266,45],[252,46,249,50],[251,48,251,56],[255,46,265,46],[260,46,259,49],[256,49,264,49],[256,49,256,56],[264,49,264,56],[256,52,264,52],[256,56,264,56]]:
		c.line(Vector2(s[0],s[1]),Vector2(s[2],s[3]),Color("e0b07a"))

# --- The White Quarry ----------------------------------------------------------------------------------------------------

const ICE_ROCK: Array[Color]=[Color("223551"),Color("32496a"),Color("456088"),Color("5e7ba2"),Color("7f9bbd")]
const NIGHT_SNOW: Array[Color]=[Color("8fabc9"),Color("b6cde2"),Color("d9e8f5"),Color("f4faff")]

func _snow_edge(x: int,y: int,wide: int,deep: int=3) -> void:
	for q in wide:
		var high: int=deep+int(c.chance((x+q)/4,y,6)*2.4)
		for t in high: c.put(x+q,y-1+t,NIGHT_SNOW[3-mini(2,t)])
		if c.chance(x+q,y,9)>.93: for t in c.rng.randi_range(2,6): c.put(x+q,y+high-1+t,NIGHT_SNOW[1])

## The wall that Iwao has cut for four hundred years, and the giant he has not finished.
func _quarry_wall() -> void:
	var foot: int=232
	for step in 6:
		# Terraces: every one is a row of blocks, loosened or half taken away.
		var y0: int=44+step*32
		var from: int=560-step*66
		for y in range(y0,foot):
			for x in range(from,c.w-24-step*4):
				var block: float=c.chance((x+step*37)/41,step,5)
				var b: float=.60-step*.05-float(y-y0)*.006+(block-.5)*.2+(c.chance(x/2,(y+int(c.chance(x/2,3,4)*5))/6,8)-.5)*.22
				if (x+step*37)%41==0 or (y-y0)%32==31: b-=.3
				c.put(x,y,c.tone(ICE_ROCK,b,x,y,.45))
		_snow_edge(from-1,y0,c.w-24-step*4-from,3)
		for q in 5: c.box(from+30+q*83+step*11,y0+8,2,3,ICE_ROCK[0])
	# The giant: a face as high as a house comes out of the rock. Its left half is still a cliff.
	var m:=Vector2(716,136)
	var skin: Array=ICE_ROCK.slice(1)+[Color("a5bcd6")]
	c.stone(m+Vector2(4,58),84,40,skin,Color(0,0,0,0),.4)
	c.round_thing(m,46,58,skin)
	for row in 4: for q in 11-row: c.round_thing(m+Vector2((q-(10-row)*.5)*8.2,-48-row*7+absf(q-(10-row)*.5)*2.2),4.6,4.4,skin)
	c.round_thing(m+Vector2(0,-80),17,13,skin)
	c.stone(m+Vector2(47,2),8,20,skin,Color(0,0,0,0),.1)
	for side in [-1,1]:
		for q in 26:
			var u: float=q/25.0
			c.dot(m+Vector2(side*(7+u*25),-14-sin(u*PI)*6),ICE_ROCK[0])
			c.box(int(m.x+side*(9+u*22)),int(m.y-1+sin(u*PI)*4),1,2,ICE_ROCK[0])
			c.dot(m+Vector2(side*(9+u*22),3+sin(u*PI)*4),NIGHT_SNOW[1])
	c.poly([m+Vector2(-3,-12),m+Vector2(3,-12),m+Vector2(8,16),m+Vector2(-7,16)],skin[3])
	c.poly([m+Vector2(2,-12),m+Vector2(4,-12),m+Vector2(9,16),m+Vector2(3,16)],skin[1])
	for q in 24: c.dot(m+Vector2(-12+q,27+sin(q/23.0*PI)*3),ICE_ROCK[0])
	for q in 14: c.dot(m+Vector2(-7+q,34+sin(q/13.0*PI)*2),skin[1])
	c.disc(m+Vector2(0,-26),2.6,NIGHT_SNOW[2])
	for y in range(-70,96):
		# Not cut yet.
		for x in range(-64,-16+int(6*sin(y*.2)+c.chance(y/5,2,3)*9)):
			var b: float=.52+(c.chance((x+90)/13,(y+90)/11,5)-.5)*.42+(c.chance(x+90,(y+90)/4,6)-.5)*.16-(.28 if (x+90)%13==0 or (y+90)%11==0 else 0.0)
			c.put(int(m.x)+x,int(m.y)+y,c.tone(ICE_ROCK,b,x,y,.4))
	_snow_edge(int(m.x)-64,int(m.y)-70,52,4)
	for q in 34: c.disc(m+Vector2(-16+q,-92+absf(q-17)*.35),1.8,NIGHT_SNOW[3 if q<20 else 2])
	# Scaffolding: poles, boards, ladders.
	var wood: Array=[Color("141a28"),Color("28303f"),Color("454a54"),Color("6b6a68"),Color("93897c")]
	for x: int in [636,676,744,790]: c.timber(x,64,3,foot-62,wood)
	for y: int in [92,134,178]:
		c.timber(626,y,178,4,wood)
		_snow_edge(626,y,178,1)
	for ladder: Array in [[652,96,134],[770,138,178],[660,182,230]]:
		for x in [0,9]: c.line(Vector2(ladder[0]+x,ladder[2]),Vector2(ladder[0]+x+5,ladder[1]-6),wood[4])
		for y in range(ladder[1],ladder[2],5): c.box(ladder[0]+int((ladder[2]-y)*.12)+1,y,9,1,wood[3])
	c.timber(318,foot-128,6,130,wood)
	c.stroke(Vector2(292,foot),Vector2(319,foot-62),2.4,2.0,wood[2])
	c.stroke(Vector2(350,foot),Vector2(322,foot-62),2.4,2.0,wood[1])
	c.stroke(Vector2(288,foot-104),Vector2(398,foot-146),2.6,1.9,wood[3])
	c.line(Vector2(288,foot-106),Vector2(398,foot-148),NIGHT_SNOW[2])
	c.line(Vector2(320,foot-128),Vector2(392,foot-145),wood[4])
	c.disc(Vector2(398,foot-146),3.2,wood[1])
	c.disc(Vector2(398,foot-146),1.4,wood[4])
	for q in 7: c.box(284+q%2,foot-103+q*3,9,3,ICE_ROCK[1+q%2])
	# Blocks that wait for a sledge, one of them on it.
	for b: Array in [[60,24,18],[86,26,20],[72,20,14],[208,30,22],[904,28,20],[936,22,17],[420,26,18]]:
		var lift: int=20 if b[0]==72 else 6 if b[0]==208 else 0
		for y in b[2]: for x in b[1]: c.put(b[0]+x,foot-lift-b[2]+y,c.tone(ICE_ROCK,.86-float(x)/b[1]*.4-float(y)/b[2]*.3+(c.chance(x/2,y/5,int(b[0]))-.5)*.2,x,y,.4) if x>0 and y<b[2]-1 else ICE_ROCK[0])
		_snow_edge(b[0],foot-lift-b[2],b[1],2)
	c.stroke(Vector2(196,foot-3),Vector2(246,foot-3),2.2,2.2,wood[3])
	c.stroke(Vector2(196,foot-3),Vector2(188,foot-9),1.6,1.2,wood[3])
	c.box(0,foot,c.w,c.h-foot,Color("8fabc9"))
	for x in c.w:
		for y in range(foot-1-int(c.noise(x,0,26,1,3)*4.0),foot+7): c.put(x,y,c.tone(NIGHT_SNOW,.9-(y-foot+3)*.07,x,y,.7))
	c.dissolve(foot+6,foot+20,Color("5a7ca0"),true)

# --- The Moon Field ---------------------------------------------------------------------------------------------------------

## The hare has left it: on the moon there is only his mortar, and the place where he stood.
func _field_moon() -> void:
	var ramp: Array=[Color("5a658f"),Color("66719c"),Color("737fab"),Color("828eb9"),Color("94a0c8")]
	_planet(107.5,103.0,ramp,func(d: Vector2) -> float:
		var dark: float=0.0
		for sea: Array in [[-.40,-.30,.24],[-.14,-.52,.17],[.32,-.34,.20],[.52,-.08,.14],[-.62,.08,.13]]:
			if d.distance_to(Vector2(sea[0],sea[1]))+(c.chance(int(d.x*100+110)/3,int(d.y*100+110)/3,3)-.5)*.05<sea[2]: dark=.26
		# The mortar: a round bowl, a waist, a foot; the hammer leans on it.
		var m:=Vector2(d.x-.20,d.y-.20)
		var wide: float=.25*sqrt(maxf(0.0,1.0-pow(m.y/.21,2.0))) if m.y>0.0 and m.y<.20 else 0.0
		if m.y>.17 and m.y<.34: wide=maxf(wide,.075+.16*pow((m.y-.17)/.17,2.4))
		if m.y> -.03 and m.y<=0.0: wide=.27
		if absf(m.x)<wide: dark=.34 if m.y<=0.0 or m.y>.04 else .20
		var grip: float=(d-Vector2(-.34,.16)).dot(Vector2(.55,.835))
		var off: float=absf((d-Vector2(-.34,.16)).dot(Vector2(-.835,.55)))
		if grip>0.0 and grip<.42 and off<.022 or grip> -.06 and grip<.07 and off<.13: dark=.32
		return dark)
	for crater: Array in [[52,150,7],[150,44,5],[180,112,6],[70,184,5],[112,84,4],[30,100,4],[164,160,4],[96,30,3]]:
		for y in range(-8,9):
			for x in range(-8,9):
				var far: float=Vector2(x,y).length()
				if far>crater[2]+.4: continue
				var rim: bool=far>crater[2]-.9
				var lit: float=(x+y)/(crater[2]*1.6)
				c.put(crater[0]+x,crater[1]+y,(ramp[4] if lit>.1 else ramp[0]) if rim else c.tone(ramp,.42+lit*.3,x,y,.5))

func _field_hills() -> void:
	var back: Array=_ramp("222d54","4d5c92",4)
	var front: Array=_ramp("1a2344","3f4d7e",4)
	for hill: Array in [[12,34,5,13,back],[44,30,4,27,front]]:
		for x in c.w:
			var top: float=c.ridge_line(x,hill[0],hill[1],hill[2],hill[3],.2)
			for y in range(int(top),c.h):
				# Grass combed by the wind.
				var wave: float=sin(x*TAU*16.0/c.w+y*.42+c.noise(x,y,9,5,4)*9.0)
				c.put(x,y,c.tone(hill[4],.54+wave*.17-(y-top)*.010+(c.chance(x/2,y,6)-.5)*.2,x,y,.5) if y>top+1 else hill[4][3])
	# A table for the moon with its pyramid of rice cakes, a hare of stone, a lonely pine.
	var stone: Array=_ramp("1a2344","aab6dc")
	c.box(214,70,30,3,stone[3])
	for x: int in [217,238]: c.box(x,73,3,9,stone[1])
	for row in 3: for q in 3-row: c.round_thing(Vector2(224+q*6+row*3,67-row*4),3,2.6,_ramp("6a76a4","eef0fa"))
	c.box(250,58,2,22,stone[1])
	for q in 5: c.line(Vector2(250,60),Vector2(256+q*2,48+q*3),stone[2])
	c.round_thing(Vector2(640,72),11,8,stone)
	c.round_thing(Vector2(650,64),6,5,stone)
	for q in 2: c.stroke(Vector2(647+q*3,60),Vector2(641+q*3,49),1.5,1.2,stone[3-q])
	c.cedar(860,58,46,24,back)
	c.cedar(884,62,30,16,back)
	c.torii(Vector2(448,66),24,[Color("2c2348"),Color("4a3058"),Color("6e4166")],Color("151c38"))

## Pampas grass; the game bends it in the wind.
func _field_grass() -> void:
	var stems: Array=_ramp("111831","4c5a8c")
	var plume: Array=[Color("5a6594"),Color("7d88b4"),Color("a2abd0"),Color("ccd2ea")]
	for k in 230:
		var x: float=c.rng.randf()*c.w
		var high: float=c.rng.randf_range(26,52)
		c.line(Vector2(x,c.h),Vector2(x+c.rng.randf_range(-12,16),c.h-high),stems[1+k%3])
	for k in 58:
		var x: float=(k+c.rng.randf())*c.w/58.0
		var high: float=c.rng.randf_range(52,86)
		var top:=Vector2(x+c.rng.randf_range(3,9),c.h-high)
		c.line(Vector2(x,c.h),top,stems[3])
		for q in 24:
			# A feather: it stands on the stalk, leans with the wind, and its hairs fall to the right.
			var u: float=q/23.0
			var at: Vector2=top+Vector2(q*.22+q*q*.016,-q*.92)
			var half: float=.5+2.7*sin(PI*minf(1.0,u*.92+.08))
			for t in range(int(-half*.6),int(half)+1): c.dot(at+Vector2(t,absf(t)*.5),plume[clampi(3-int((t+half*.6)/half*1.5)-(1 if c.rng.randf()<.3 else 0),0,3)])
			if q%3==0: for t in 4: c.dot(at+Vector2(half+t*.7,1+t*1.2),plume[1 if t<2 else 0])
	c.box(0,c.h-14,c.w,14,stems[0])
	for k in 120: c.tuft(Vector2(c.rng.randf()*c.w,c.h-14),c.rng.randf_range(5,11),c.rng.randf_range(4,8),stems.slice(0,3))

# --- Field of the Unburied ----------------------------------------------------------------------------------------------------

func _dead_hills() -> void:
	c.mountains(24,70,5,43,_ramp("2a0f13","5e2422"))
	c.dissolve(96,170,Color("3b1518"))
	# The castle they died for burns small on its hill (its fires are in scripts/world/night_sky.gd).
	var y: float=c.ridge_line(250,24,70,5,43,.8)
	c.keep(Vector2(250,y+10),3,52,_ramp("2a0f13","8c4030"),_ramp("1c0a0d","55201c"),_ramp("1c0a0d","55201c"),Color("ffb46c"))
	for x: int in [196,306]: c.house(Vector2(x,y+22),26,11,_ramp("1c0a0d","6a2c24"),_ramp("1c0a0d","55201c"),Color("ff9a50"))
	for k in 11: c.bare_tree(c.rng.randf()*c.w,104+c.rng.randf_range(-8,14),c.rng.randf_range(20,38),_ramp("1c0a0d","4a1c1a"))

## A cheap copy of a helmet: bowl, neck guard, and the horns of its crest.
func _helmet(at: Vector2,s: float,ramp: Array) -> void:
	c.round_thing(at,7*s,6*s,ramp)
	for q in 3: c.box(int(at.x-(7+q*1.5)*s),int(at.y+(2+q*2)*s),int((14+q*3)*s),maxi(1,int(1.6*s)),ramp[2-q%2])
	for side: float in [-1.0,1.0]: c.stroke(at+Vector2(side*2*s,-5*s),at+Vector2(side*8*s,-14*s),1.0*s,.5,Color("b88a3e"))

func _dead_field() -> void:
	var foot: int=140
	var ramp: Array=_ramp("13070a","5a2a26")
	var iron: Array=_ramp("1a0d10","9a8480")
	var bone: Array=_ramp("4a2c28","d8c0a4",4)
	for k in 5:
		var ends: Array[Vector2]=c.bare_tree(90+k*212+c.rng.randf_range(-20,20),foot,c.rng.randf_range(76,118),ramp)
		for q: int in [1,4]: c.crow(ends[q],1.0 if q>2 else -1.0,Color("0c0406"))
	for k in 66:
		# Spears and arrows, as far as one can see.
		var x: float=c.rng.randf()*c.w
		var lean: float=c.rng.randf_range(-24,24)
		var high: float=c.rng.randf_range(26,86)
		c.line(Vector2(x,foot),Vector2(x+lean,foot-high),ramp[2+k%2])
		if k%3==0: c.stroke(Vector2(x+lean,foot-high),Vector2(x+lean*1.13,foot-high*1.13),1.4,.4,iron[3])
		elif k%3==1: for q in 3: c.line(Vector2(x+lean*(1.0-q*.05),foot-high*(1.0-q*.05)),Vector2(x+lean*(1.0-q*.05)+3,foot-high*(1.0-q*.05)-2),Color("8a4a38"))
	for k in 7:
		# Torn banners of two houses.
		var x: float=50+k*146
		var lean: float=c.rng.randf_range(-14,14)
		c.stroke(Vector2(x,foot),Vector2(x+lean,foot-112),1.4,1.0,ramp[2])
		var cloth: Array=[Color("2a0a0c"),Color("561416"),Color("7e2420"),Color("a43a2c")] if k%2 else [Color("1a1620"),Color("302a38"),Color("4a4252"),Color("665c6c")]
		for q in 66:
			var torn: float=1.0 if q<34 else c.chance(q/3,k,9)*(1.2-q*.012)
			for xx in int(26*torn): c.put(int(x+lean*(1.0-q/112.0))+2+xx,foot-108+q+int(sin(xx*.3+k)*1.6),c.tone(cloth,.55+.4*sin(xx*.42+q*.06+k),xx,q,.4))
	for k in 8:
		var x: float=c.rng.randf()*c.w
		c.stroke(Vector2(x,foot),Vector2(x+c.rng.randf_range(-8,8),foot-30),1.1,.9,iron[3])
		c.box(int(x)-4,foot-31,9,2,Color("b88a3e"))
		if k%2: _helmet(Vector2(x,foot-38),1.0,iron)
	for x: int in [214,640,930]:
		# The wheel of a cart, and ribs in the grass.
		for q in 60: c.disc(Vector2(x,foot-14)+Vector2.from_angle(TAU*q/60)*17,1.5,ramp[3])
		for q in 6: c.line(Vector2(x,foot-14),Vector2(x,foot-14)+Vector2.from_angle(TAU*q/6+.3)*16,ramp[3])
		c.stroke(Vector2(x+8,foot-12),Vector2(x+58,foot-2),2.0,1.4,ramp[2])
		for q in 6: for t in 12: c.disc(Vector2(x+86+q*7,foot)+Vector2(cos(PI*.5+t*.13)*(16-q),-sin(t*.13)*(20-q*1.6)),1.1,bone[2] if t>4 else bone[1])
		c.round_thing(Vector2(x+76,foot-5),6,5,bone)
		for q in 2: c.disc(Vector2(x+73+q*5,foot-5),1.3,ramp[0])
	c.ground(foot,_ramp("170809","4a201c",4),110,8,4)
	for k in 26: c.stone(Vector2(c.rng.randf()*c.w,foot+2),c.rng.randf_range(4,10),c.rng.randf_range(3,5),ramp)

# --- The Last Lantern ------------------------------------------------------------------------------------------------------------

func _city_far() -> void:
	var hill: Array=_ramp("1f1536","4c3a6c",4)
	c.wooded_hill(58,56,5,61,hill,6,7,7)
	var wall: Array=_ramp("1a1230","6e5a8c")
	var tiles: Array=_ramp("140d26","4e3e70")
	c.keep(Vector2(610,104),4,80,wall,tiles,_ramp("140d26","443560"),Color("ffcf86"))
	c.pagoda(Vector2(196,120),5,48,wall,tiles,Color("ffcf86"))
	for row in 5:
		for k in 24:
			var x: float=(k+c.rng.randf()*.7+row*.37)*c.w/24.0
			c.house(Vector2(x,144+row*17),c.rng.randf_range(24,38),c.rng.randf_range(10,15),wall,tiles,LAMP if c.rng.randf()<.34 else Color(0,0,0,0))
	c.box(0,212,c.w,20,tiles[0])

## The last gate and the street before it. The great lantern hangs at (560, 144).
func _city_near() -> void:
	var foot: int=210
	var wall: Array=_ramp("120b22","6a5480")
	var tiles: Array=_ramp("0f091d","55426f")
	var red: Array=[Color("260d20"),Color("45142a"),Color("6e2434"),Color("9a3c40"),Color("c86450")]
	for k in 9:
		var x: float=(k+.2+c.rng.randf()*.4)*c.w/9.0
		if absf(x-560)<120: continue
		c.house(Vector2(x,foot),c.rng.randf_range(58,84),c.rng.randf_range(30,42),wall,tiles,LAMP)
		# The curtain of a shop, in the colours of its trade.
		var cloth: Color=[Color("3c4a86"),Color("7c2f4a"),Color("3f6a5e"),Color("8a5a34")][k%4]
		for q in 4: c.box(int(x)-14+q*7,foot-18,6,8+(q+k)%3,cloth if q%2 else cloth.lightened(.12))
	# A watch tower with its bell against the fire.
	for x: int in [150,860]:
		for side in [-1,1]: c.stroke(Vector2(x+side*13,foot),Vector2(x+side*8,foot-116),1.7,1.5,wall[2])
		for q in 4: c.line(Vector2(x-12+q,foot-14-q*28),Vector2(x+11-q,foot-40-q*28),wall[1])
		for y in range(foot-112,foot,6): c.box(x-3,y,7,1,wall[4])
		c.box(x-13,foot-118,27,3,wall[3])
		for side in [-1,1]: c.box(x+side*10-1,foot-138,2,22,wall[2])
		c.roof(Vector2(x,foot-137),42,16,tiles,3.0)
		c.round_thing(Vector2(x,foot-128),4,5,[Color("4a3620"),Color("8a6830"),Color("c89a48"),Color("f0cc7c")])
	c.lanterns(Vector2(172,foot-88),Vector2(436,foot-96),24,9,5,wall[1])
	c.lanterns(Vector2(684,foot-96),Vector2(838,foot-88),18,5,5,wall[1])
	c.lanterns(Vector2(882,foot-88),Vector2(1024+128,foot-88),24,9,5,wall[1])
	# The gate.
	var x0: int=560
	for side in [-1,1]:
		c.timber(x0+side*70-8,foot-104,17,106,red)
		c.timber(x0+side*44-4,foot-104,9,106,red)
		for y in range(foot-92,foot-6): for x in 22: if (x+y)%6==0 or (x-y)%6==0: c.put(x0+side*57-11+x,y,wall[2])
		c.box(x0+side*70-10,foot-6,21,8,_ramp("1a1230","7a6a8c")[2])
	c.timber(x0-92,foot-112,185,9,red)
	c.timber(x0-84,foot-96,169,6,red)
	c.roof(Vector2(x0,foot-111),236,34,tiles,6.0)
	c.box(x0-62,foot-160,125,17,red[1])
	for x in range(-60,62,10): c.box(x0+x,foot-160,2,17,red[3])
	c.roof(Vector2(x0,foot-158),196,36,tiles,6.0)
	for side in [-1,1]: c.stroke(Vector2(x0+side*42,foot-194),Vector2(x0+side*48,foot-203),1.8,1.0,Color("c89a48"))
	for q in 5: c.box(x0-1,foot-92+q,3,1,Color("120c10"))
	c.lantern(Vector2(x0,foot-66),21,Color("ff5a3a"))
	for s: Array in [[0,-12,0,-9],[-9,-8,9,-8],[-5,-8,-9,2],[-7,-3,-7,11],[2,-7,-2,1],[1,-4,8,-4],[8,-4,-2,11],[0,1,9,11]]: c.stroke(Vector2(x0+s[0],foot-66+s[1]),Vector2(x0+s[2],foot-66+s[3]),1.2,1.0,Color("241018"))
	c.box(0,foot,c.w,c.h-foot,Color("0e0a1c"))
	for k in 46: c.stone(Vector2((k+c.rng.randf())*c.w/46.0,foot+c.rng.randf_range(1,6)),c.rng.randf_range(6,13),c.rng.randf_range(2,4),_ramp("0e0a1c","42345c"))

# --- Behind the mirror ----------------------------------------------------------------------------------------------

## A moon too large for its sky. It has been looked at for years: every sea and every crater is there.
func _mirror_moon() -> void:
	var ramp: Array=[Color("98a3c4"),Color("b2bcd8"),Color("cad3e8"),Color("dfe5f3"),Color("f4f6fc")]
	_planet(79.5,76.0,ramp,func(d: Vector2) -> float:
		var dark: float=0.0
		for sea: Array in [[-.35,-.25,.24],[-.10,-.44,.15],[.22,-.20,.18],[-.20,.16,.27],[.31,.25,.15],[.08,.48,.12],[-.57,.07,.10],[.52,-.06,.10]]:
			var far: float=d.distance_to(Vector2(sea[0],sea[1]))+(c.clouds_of(d.x*80+90,d.y*80+90,9,9,5)-.5)*.13
			if far<sea[2]: dark=maxf(dark,.34 if far<sea[2]*.72 else .22)
		return dark)
	for crater: Array in [[40,112,7],[112,36,6],[132,84,6],[54,138,4],[84,64,3],[24,76,4],[120,122,5],[70,24,4],[96,104,3],[142,58,3]]:
		for y in range(-9,10):
			for x in range(-9,10):
				var far: float=Vector2(x,y).length()
				if far>crater[2]+.4: continue
				var lit: float=(x+y)/(crater[2]*1.6)
				c.put(crater[0]+x,crater[1]+y,(ramp[4] if lit>.1 else ramp[0]) if far>crater[2]-.9 else c.tone(ramp,.5+lit*.3,x,y,.5))
		# Rays of bright dust that were thrown out of the young ones.
		if crater[2]>5:
			for k in 9:
				var way:=Vector2.from_angle(k*TAU/9.0+crater[0])
				for q in range(int(crater[2])+1,int(crater[2]*3.2),2):
					var at:=Vector2(crater[0],crater[1])+way*q
					if c.at(int(at.x),int(at.y)).a>.5 and c.chance(int(at.x),int(at.y),7)>.35: c.put(int(at.x),int(at.y),ramp[4])

## The far shore: low hills that nobody has ever reached.
func _mirror_hills() -> void:
	c.mountains(10,40,7,61,_ramp("0e1122","2b3152",4))
	c.mountains(34,26,11,62,_ramp("090b18","1c2140",4))

## Far out on the water the castle gate through which the ronin once walked away. It stands open as he
## left it, and behind it the fire has never gone out.
func _mirror_gate() -> void:
	c.wrap_x=false
	var foot: int=88
	var wall: Array=_ramp("080a15","3a4163",5)
	var tiles: Array=_ramp("05060e","4b5480",5)
	var stones: Array=_ramp("070811","2c3250",5)
	var fire: Array=[Color("5a140c"),Color("a83216"),Color("ee6a22"),Color("ffb24a"),Color("ffe9a8")]
	# The glow of the fire over the roofs, and smoke that stands still.
	for y in foot:
		for x in c.w:
			var far: float=Vector2((x-130)/96.0,(y-66)/62.0).length()
			if far<1.0 and (1.0-far)*.5>c.dither(x,y): c.put(x,y,Color("2c0f18") if far>.55 else Color("471620"))
	for k in 3: c.cloud(Vector2(96+k*38,26-k*7),46-k*6,13,[Color("150d18"),Color("21121e"),Color("341824")],9)
	# Curtain walls on a foot of great stones, with loopholes and a roof of tiles.
	for x in range(6,254):
		for y in range(foot-26,foot):
			var low: bool=y>foot-11
			var bright: float=.34+(c.chance((x+posmod(y/4,2)*4)/8,y/4,5)-.5)*.3 if low else .62-(y-foot+26)*.02
			if low and (y%4==0 or posmod(x+posmod(y/4,2)*4,8)==0): bright=.05
			if not low and posmod(x,22) in [10,11] and y>foot-21 and y<foot-15: bright=0.0
			c.put(x,y,c.tone(stones if low else wall,bright+.16*(x-130)/130.0,x,y,.3))
		for y in 4: c.put(x,foot-30+y,tiles[clampi(4-y,0,4)] if x%4 else tiles[0])
	for x: float in [22,238]:
		# A watchtower at either end.
		c.box(int(x)-11,foot-48,22,22,wall[1])
		for y in 22: for q in 22: c.put(int(x)-11+q,foot-48+y,c.tone(wall,.34+.02*q,q,y,.3) if q%7 else wall[0])
		for q: int in [-6,1]: c.box(int(x)+q,foot-42,4,6,fire[2] if q<0 else fire[3])
		c.roof(Vector2(x,foot-47),34,11,tiles,3.0)
	# The gatehouse: two storeys over the open gate.
	for y in range(foot-46,foot):
		for x in range(92,169): c.put(x,y,c.tone(wall,.30+.3*(x-92)/77.0,x,y,.3) if posmod(x-92,11) else wall[0])
	c.roof(Vector2(130.5,foot-45),112,15,tiles,4.0)
	for y in range(foot-72,foot-58):
		for x in range(103,158): c.put(x,y,c.tone(wall,.36+.3*(x-103)/55.0,x,y,.3) if posmod(x-103,9) else wall[0])
	for k in 5: c.box(106+k*10,foot-69,6,6,fire[[3,2,3,1,2][k]])
	for k in 5: c.box(108+k*10,foot-69,1,6,wall[0])
	c.roof(Vector2(130.5,foot-71),86,17,tiles,4.0)
	# A golden fish at each end of the ridge.
	for side in [-1,1]:
		for q in 5: c.put(130+side*(18+q/2),foot-90-q,Color("8a6a3c") if q%2 else Color("d8b060"))
	# The opening. Inside, flames; before them the leaves of the gate, thrown wide.
	for y in range(foot-32,foot):
		for x in range(116,146):
			var lick: float=.30+.9*(y-foot+32)/32.0+.34*sin(x*.8+sin(y*.35)*2.0)*(1.0-(y-foot+32)/40.0)+(c.chance(x/2,y/3,9)-.5)*.2
			c.put(x,y,c.tone(fire,lick*.8,x,y,.5))
	for k: Array in [[107,116,1],[146,155,-1]]:
		for x in range(k[0],k[1]):
			var slant: int=int(absf(x-(k[1] if k[2]>0 else k[0]))*.5)
			for y in range(foot-34+slant/2,foot+slant/3): c.put(x,y,wall[2] if (x+y/9)%3 else wall[0])
			c.put(x,foot-24,Color("7a5a30"))
			c.put(x,foot-10,Color("7a5a30"))
	c.box(113,foot-36,36,4,wall[3])
	# Somebody stands in the gate and looks back. He has stood there for a long time.
	for y in 15: c.box(129-(1 if y>4 else 0)-(1 if y>11 else 0),foot-15+y,3+(2 if y>4 else 0)+(2 if y>11 else 0),1,Color("0a0508"))
	c.box(128,foot-15,5,2,Color("0a0508"))
	c.line(Vector2(134,foot-9),Vector2(138,foot-4),Color("0a0508"))
	c.reflect(foot,[Color("080b18"),Color("0c1022"),Color("121831"),Color("1b2344")],.62)
	# Its far ends melt into the night.
	for y in c.h:
		for x in c.w:
			var out: float=minf(x,c.w-1-x)/26.0
			if out<1.0 and out<c.dither(x,y): c.img.set_pixel(x,y,Color(0,0,0,0))

## A torii in the water, straight before the moon: black against it, with a thin edge of light.
func _mirror_torii() -> void:
	c.wrap_x=false
	var foot: int=78
	var ink: Array=[Color("04050b"),Color("0a0c18"),Color("141830"),Color("2b3357")]
	var light:=Color("8f9cc8")
	for side: int in [-1,1]:
		var x0: int=47+side*25
		for y in range(16,foot):
			# The posts lean toward each other.
			var at: int=x0-int(side*(foot-y)*.045)
			for q in 6: c.put(at-3+q,y,ink[1] if q in [1,2] else ink[0])
			c.put(at+2,y,light if c.chance(y/3,side,3)>.25 else ink[3])
		c.box(x0-5,foot-9,11,9,ink[1])
		c.box(x0+5,foot-9,1,9,ink[3])
	c.box(16,31,63,5,ink[1])
	c.box(16,31,63,1,ink[3])
	for side: int in [-1,1]: c.box(47+side*19-1,28,3,11,ink[2])
	c.box(43,22,9,13,ink[2])
	c.box(44,23,7,11,Color("3a3a52"))
	for q in 4: c.put(46+q%3,25+q*2,light)
	# The great beam: two layers, its ends swept up, moss hanging from it.
	for x in range(3,92):
		var up: int=int(pow(absf(x-47)/44.0,3.0)*5.0)
		for y in 4: c.put(x,19-up+y,ink[1])
		for y in 4: c.put(x,15-up+y,ink[2] if y>0 else light)
		if c.chance(x,1,8)>.62: for y in int(2+4*c.chance(x,2,8)): c.put(x,23-up+y,ink[0])
	c.shimenawa(Vector2(26,37),Vector2(68,37),7,2.0,[Color("1c2038"),Color("2b3152"),Color("454d76"),Color("66709c")])
	c.reflect(foot,[Color("080b18"),Color("0c1022"),Color("121831"),Color("1b2344")],.7)
	# Only the posts and their mirror images stay of the water: the lake itself is drawn by the game.
	for y in range(foot,c.h):
		for x in c.w:
			var deep: float=float(y-foot)/(c.h-foot)
			if c.img.get_pixel(x,y).get_luminance()>.075 or deep>.5+.5*c.dither(x,y) or (x+int(sin(y*1.3)*2.0))%96 not in range(16,79): c.img.set_pixel(x,y,Color(0,0,0,0))
