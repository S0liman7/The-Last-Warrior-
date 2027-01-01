extends SceneTree
## Paints what lies behind the road into res://art/land/ (every picture is drawn by this script; one
## dot here is two pixels on the screen). Each land has clouds and three or four layers, from the
## mountains on the horizon to the trees beside the road; every layer fits its own beginning, so it
## can be laid end to end (scripts/background.gd does that, and moves what moves).
##   sky.png     the dither between the upper and the lower colour of any sky
##   glow.png    a soft light, for suns, moons and lamps
##   moon.png    the full moon
##   flame.png   eight pictures of a burning flame
##   mist.png    a wisp of mist
## Run it, then import:
##   godot --headless --path . --script res://tools/generate_landscape_art.gd [-- --only=temple]
const Painter:=preload("res://tools/land_painter.gd")
const FOLDER: String="res://art/land/"

# Ramps, from dark to light.
const WOOD: Array[Color]=[Color("20150e"),Color("3a281a"),Color("553c26"),Color("6b4a2e"),Color("86623f"),Color("a88458")]
const FIRE: Array[Color]=[Color("6a1c0c"),Color("b83c14"),Color("ff6b1b"),Color("ffb46c"),Color("fff0c0")]

## name: [width, height, painter]
var pictures: Dictionary={
	"sky":[8,360,_sky],"glow":[128,128,_glow],"moon":[48,48,_moon],"flame":[24*8,36,_flame],"mist":[320,28,_mist],
	"bamboo_clouds":[800,90,_bamboo_clouds],"bamboo_far":[800,210,_bamboo_far],"bamboo_hills":[1024,120,_bamboo_hills],
	"bamboo_grove":[1024,360,_bamboo_grove],"bamboo_near":[1024,360,_bamboo_near],
	"temple_clouds":[800,130,_temple_clouds],"temple_far":[1024,210,_temple_far],"temple_ridge":[1024,140,_temple_ridge],
	"temple_halls":[1024,150,_temple_halls],"temple_near":[1024,300,_temple_near],
	"swamp_clouds":[800,110,_swamp_clouds],"swamp_far":[800,150,_swamp_far],"swamp_village":[1024,170,_swamp_village],
	"swamp_near":[1024,300,_swamp_near],
	"snow_clouds":[800,130,_snow_clouds],"snow_peaks":[1024,230,_snow_peaks],"snow_range":[1024,150,_snow_range],
	"snow_forest":[1024,140,_snow_forest],"snow_near":[1024,240,_snow_near],
	"castle_smoke":[800,180,_castle_smoke],"castle_keep":[1300,280,_castle_keep],"castle_town":[1024,120,_castle_town],
	"castle_ruins":[1024,150,_castle_ruins],"castle_near":[1024,230,_castle_near],
	"dawn_clouds":[800,130,_dawn_clouds],"dawn_far":[1024,210,_dawn_far],"dawn_hills":[1024,140,_dawn_hills],"dawn_near":[1024,300,_dawn_near],
	"hall_dojo":[512,360,_hall_dojo],"hall_burnt":[512,360,_hall_burnt]}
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

# --- For every land ---------------------------------------------------------------------------------------

## White dots, none at the top and all at the bottom: laid in the lower colour over the upper one.
func _sky() -> void:
	for y in c.h:
		for x in c.w:
			var steps: float=float(y)/(c.h-1)*14.0
			c.img.set_pixel(x,y,Color(1,1,1,(int(steps)+(1.0 if steps-int(steps)>c.dither(x,y) else 0.0))/14.0))

func _glow() -> void:
	for y in c.h:
		for x in c.w:
			var far: float=Vector2(x-63.5,y-63.5).length()/64.0
			var steps: float=pow(maxf(0.0,1.0-far),1.7)*12.0
			c.img.set_pixel(x,y,Color(1,1,1,minf(1.0,(int(steps)+(1.0 if steps-int(steps)>c.dither(x,y) else 0.0))/12.0)))

func _moon() -> void:
	c.wrap_x=false
	var ramp: Array=[Color("9aa6cc"),Color("bcc6e2"),Color("d8def0"),Color("eef1fa"),Color("ffffff")]
	for y in c.h:
		for x in c.w:
			var d:=Vector2(x-23.5,y-23.5)/21.0
			if d.length()>1.0: continue
			var sea: float=c.clouds_of(x,y,5,5,8)
			c.put(x,y,c.tone(ramp,.92-(d.x*.5+d.y*.6)*.26-(.36 if sea>.56 else 0.0)-d.length_squared()*.12,x,y,.5))
	for crater: Array in [[13,20,2],[31,36,3],[36,18,2],[20,37,2],[25,9,2]]:
		for y in range(-3,4):
			for x in range(-3,4):
				if Vector2(x,y).length()<=crater[2]+.2: c.put(crater[0]+x,crater[1]+y,ramp[4] if x+y>crater[2]*.9 else ramp[1])

## Three tongues that lick and sway, and sparks of flame that tear off at the top. All of it turns
## with whole steps of one round of eight pictures, so that it burns without an end.
func _flame() -> void:
	c.wrap_x=false
	var frames: int=8
	for f in frames:
		var turn_now: float=TAU*f/frames
		# foot x, height, half width, phase, how often it sways in one round
		var tongues: Array=[[11.5,33.0,7.6,0.0,1],[6.5,21.0,4.6,2.1,2],[17.0,24.0,4.8,4.0,1],[12.5,27.0,5.0,1.2,2]]
		for y in c.h:
			for x in 24:
				var up: float=c.h-1-y
				var heat: float=0.0
				for t: Array in tongues:
					var high: float=t[1]*(.90+.10*sin(turn_now*t[4]+t[3]*2.0))
					var rise: float=up/high
					if rise>1.0: continue
					var sway: float=(2.6*sin(turn_now*t[4]+t[3]-up*.20)+1.2*sin(turn_now*2.0+t[3]-up*.42))*rise
					var half: float=t[2]*(.62+1.1*rise)*pow(1.0-rise,.78)
					var off: float=absf(x-t[0]-sway)/maxf(half,.4)
					if off<1.0: heat=maxf(heat,(1.0-pow(off,1.7))*(1.28-1.02*rise))
				# Ragged edges that rise with the fire (32 rows, four in every picture).
				heat-=.20*c.chance(x/2,posmod(y+f*4,32)/2,7)
				if heat>.06: c.put(f*24+x,y,FIRE[clampi(int((heat-.06)*5.6),0,4)])
		for k in 3:
			var gone: float=fposmod(float(f)/frames+k/3.0,1.0)
			var at:=Vector2(f*24+11.5+5.0*sin(k*2.4+gone*3.0),12-gone*13)
			if gone<.8: c.disc(at,1.7-gone*1.4,FIRE[2 if gone<.35 else 1])

## White, to be laid in the colour of the mist of a land.
func _mist() -> void:
	c.wrap_x=false
	for y in c.h:
		for x in c.w:
			var v: float=absf(float(y)/(c.h-1)*2.0-1.0)
			var u: float=absf(float(x)/(c.w-1)*2.0-1.0)
			var thick: float=(1.0-pow(v,1.6))*(1.0-pow(u,3.0))*(.35+1.0*c.clouds_of(x,y,9,3,4))
			var steps: float=clampf(thick,0,1)*4.0
			c.img.set_pixel(x,y,Color(1,1,1,minf(1.0,(int(steps)+(1.0 if steps-int(steps)>c.dither(x,y) else 0.0))/4.0)))

# --- Bamboo forest: a green morning ------------------------------------------------------------------------

func _bamboo_clouds() -> void:
	var ramp: Array=[Color("8dbd98"),Color("a6cfa9"),Color("c4e2bd"),Color("e4f4d8")]
	for k in 13: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(24,82)),c.rng.randf_range(70,190),c.rng.randf_range(8,18),ramp,16,.3)

func _bamboo_far() -> void:
	var fog:=Color("b7d8b3")
	c.pillars(11,24,50,Vector2(12,24),[Color("84b08f"),Color("93bd9a"),Color("a6cba8"),Color("bcdab8")],[Color("76a583"),Color("88b490"),Color("9ec6a0")])
	c.pillars(8,40,66,Vector2(15,30),[Color("5c8f74"),Color("6f9f80"),Color("88b490"),Color("a6cba6")],[Color("4c7f64"),Color("5f9172"),Color("7aa884")])
	# A temple on one of them, and water that falls for ever.
	for x: int in [int(c.w*.3),int(c.w*.78)]:
		for y in c.h:
			if c.at(x,y).a>0:
				c.pagoda(Vector2(x,y+2),3,17,[Color("3f6b56"),Color("5c8f74"),Color("9ec6a0")],[Color("3a6450"),Color("4c7f64"),Color("6f9f80")])
				break
	for x: int in [int(c.w*.12),int(c.w*.56)]:
		var from: int=0
		while from<c.h-1 and c.at(x,from).a==0: from+=1
		for y in range(from+16,c.h):
			for k in 4: if c.chance(x+k,y/4,5)>.30: c.put(x+k,y,Color("e6f5dc") if k<2 else Color("cde8c8"))
	c.dissolve(96,190,fog,true)

func _bamboo_hills() -> void:
	var far: Array=[Color("3f7659"),Color("4d8566"),Color("639a76"),Color("82b38c")]
	var near: Array=[Color("2c5d46"),Color("376c51"),Color("4a805f"),Color("66986f")]
	c.wooded_hill(8,46,5,31,far,6,7,7)
	c.wooded_hill(38,42,4,57,near,7,9,8)
	var straw: Array=[Color("4a4a2c"),Color("6e6a3c"),Color("948a50"),Color("b8ab68")]
	var wall: Array=[Color("2a3a2c"),Color("54604a"),Color("7a7c5e"),Color("a09c78")]
	for home: Array in [[182,74,26],[214,80,22],[160,83,20],[640,70,24],[672,76,28],[706,82,20]]: c.house(Vector2(home[0],home[1]),home[2],home[2]*.42,wall,straw,Color("f2d98a"))
	# Smoke from their hearths.
	for at: Array in [[188,58],[676,58]]:
		for k in 30: c.disc(Vector2(at[0]+sin(k*.3)*2.0+k*.35,at[1]-k*1.4),1.0+k*.06,Color(.86,.94,.84,.34-.010*k))
	# Rice terraces: steps of water and young green that follow the slope.
	for k in 7:
		var from: int=446-k*9+c.rng.randi_range(-16,10)
		var to: int=505+k*11+c.rng.randi_range(-10,18)
		for x in range(from,to):
			var u: float=float(x-from)/(to-from)
			var edge: int=int(58+k*5+sin(x*.035+k*.5)*3.0-sin(u*PI)*2.0)
			for q in 5: c.put(x,edge+q,Color("86b581") if q<3 else Color("6da06f"))
			c.put(x,edge,Color("a6cb97") if (x+k*3)%9<6 else Color("cfe6b8"))
			c.put(x,edge+5,near[1])

func _bamboo_grove() -> void:
	var back: Array=[Color("3c7659"),Color("4a8566"),Color("5b9674")]
	var middle: Array=[Color("2b5b45"),Color("387053"),Color("478263"),Color("619b77")]
	for k in 58: c.bamboo(c.rng.randf()*c.w,c.rng.randf_range(-10,70),c.h,1 if k%3 else 2,back,back,c.rng.randf_range(-8,8))
	for k in 46: c.spray(Vector2(c.rng.randf()*c.w,c.rng.randf_range(-4,64)),1.0 if k%2 else -1.0,6,9,back)
	for k in 26:
		var x: float=(k+c.rng.randf()*.8)*c.w/26.0
		var top: float=c.rng.randf_range(-30,60)
		c.bamboo(x,top,c.h,3,middle,middle,c.rng.randf_range(-10,10))
		for q in 4: c.spray(Vector2(x+2,top+14+q*17+c.rng.randf()*8),1.0 if q%2 else -1.0,6,11,middle)
	# What grows between them.
	for row in 9:
		for k in 46: c.tuft(Vector2((k+c.rng.randf())*c.w/46.0,298+row*7+c.rng.randf_range(-6,3)),c.rng.randf_range(7,15),c.rng.randf_range(4,8),back if row<2 else middle)
	c.box(0,354,c.w,c.h-354,middle[0])

func _bamboo_near() -> void:
	var ramp: Array=[Color("0f261c"),Color("173526"),Color("1f4633"),Color("2b5a42"),Color("3c7355"),Color("548e69")]
	var leaves: Array=[Color("12291e"),Color("1a3b2a"),Color("255039"),Color("34684a")]
	for k in 9:
		var x: float=(k+.15+c.rng.randf()*.6)*c.w/9.0
		var thick: int=6 if k%3 else 8
		c.bamboo(x,-20,c.h,thick,ramp,[],c.rng.randf_range(-14,14))
		for q in 5:
			var side: float=1.0 if (q+k)%2 else -1.0
			var at:=Vector2(x+(thick if side>0 else 0),c.rng.randf_range(6,150))
			var tip: Vector2=at+Vector2(side*c.rng.randf_range(9,18),-c.rng.randf_range(3,9))
			c.line(at,tip,ramp[2])
			c.spray(tip,side,7,17,leaves)
			c.spray(tip+Vector2(-side*5,2),side,4,13,leaves)
	for k in 34:
		# Ferns.
		var at:=Vector2(c.rng.randf()*c.w,c.rng.randf_range(338,354))
		for q in 7:
			var way: float=-PI*.5+(q-3)*.4
			for s in int(c.rng.randf_range(12,20)):
				var p: Vector2=at+Vector2.from_angle(way)*s+Vector2(0,s*s*.03)
				c.dot(p,leaves[2])
				if s%2: for side in [-1,1]: c.dot(p+Vector2.from_angle(way+side*1.1)*(3.4-s*.13),leaves[3 if side<0 else 1])
	c.box(0,352,c.w,c.h-352,leaves[0])

# --- Mountain temple: the hour of the evening bell ------------------------------------------------------------

func _temple_clouds() -> void:
	var high: Array=[Color("5e4468"),Color("83597a"),Color("b0727e"),Color("dc9880"),Color("f6c49a")]
	var low: Array=[Color("8a5a72"),Color("b87478"),Color("e0937a"),Color("f8bd8c"),Color("ffe4b4")]
	for k in 9: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(20,56)),c.rng.randf_range(70,150),c.rng.randf_range(7,14),high,14,.25)
	for k in 8: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(92,118)),c.rng.randf_range(90,190),c.rng.randf_range(20,38),low,20,.25)

func _temple_far() -> void:
	c.cone=Vector3(612,26,190)
	c.mountains(84,96,7,71,[Color("604569"),Color("755474"),Color("93687f"),Color("bb8287"),Color("e2a08c")],[Color("b08a9c"),Color("d6aeaa"),Color("f6d6bc"),Color("fff1dc")],30)
	c.dissolve(130,214,Color("b98494"))

func _temple_ridge() -> void:
	var pines: Array=[Color("4a3558"),Color("5a4264"),Color("70516f"),Color("8f667a")]
	var near: Array=[Color("3a2a48"),Color("493553"),Color("5c4460"),Color("78566c")]
	c.wooded_hill(10,52,5,17,pines,6,8,7)
	var tiles: Array=[Color("2c2038"),Color("3d2d4a"),Color("543f5c"),Color("745770")]
	var wall: Array=[Color("33243f"),Color("7a5a6a"),Color("a87c78"),Color("cfa088")]
	c.pagoda(Vector2(236,54),5,38,wall,tiles,Color("ffcf86"))
	c.hall(Vector2(300,62),46,15,wall,tiles,Color("ffcf86"),2)
	c.pagoda(Vector2(806,48),3,30,wall,tiles,Color("ffcf86"))
	c.wooded_hill(52,44,4,29,near,7,9,8)
	# Maples burn between the pines.
	for k in 46:
		var x: float=c.rng.randf()*c.w
		var red: Array=[Color("6a2c40"),Color("934048"),Color("bf5a4a"),Color("e58a58")]
		c.tuft(Vector2(x,c.ridge_line(x,52,44,4,29)+c.rng.randf_range(0,34)),c.rng.randf_range(4,7),c.rng.randf_range(3,5.5),red)
	# A stair climbs to the pagoda under a row of gates.
	for k in 26:
		var x: float=430-k*6.2
		var y: float=132-k*2.6
		c.box(int(x)-4,int(y),9,1,Color("c79a8a"))
		c.box(int(x)-4,int(y)+1,9,1,Color("6e4f62"))
	for k in 6: c.torii(Vector2(424-k*25,132-k*10.6),17-k*1.2,[Color("6a2430"),Color("8e3032"),Color("b8453a")],Color("33243f"))

func _temple_halls() -> void:
	var wall: Array=[Color("2a1e36"),Color("4b3653"),Color("654a66"),Color("876478"),Color("ab8488")]
	var tiles: Array=[Color("1f162a"),Color("2e2140"),Color("443253"),Color("634a69"),Color("8a677c")]
	var pines: Array=[Color("241a30"),Color("33253f"),Color("463350"),Color("604662")]
	var foot: int=124
	for k in 26: c.cedar(c.rng.randf()*c.w,foot+4,c.rng.randf_range(48,86),c.rng.randf_range(20,30),pines)
	# The wall of the temple ground, with its small roof.
	for x in c.w:
		for y in range(foot-20,foot): c.put(x,y,c.tone(wall,.62-(y-foot+20)*.02+(c.chance(x/6,y/4,3)-.5)*.12,x,y,.3) if x%34 else wall[0])
		for y in 4: c.put(x,foot-24+y,tiles[clampi(4-y,0,4)] if x%4 else tiles[1])
	for building: Array in [[110,84,36,2],[356,58,28,1],[590,96,40,2],[838,64,30,1]]: c.hall(Vector2(building[0],foot),building[1],building[2],wall,tiles,Color("ffc27a"),building[3])
	# The bell in its tower.
	for x: int in [234,730]:
		for side in [-1,1]: c.box(x+side*13-1,foot-40,3,40,tiles[1])
		c.box(x-15,foot-40,31,2,tiles[1])
		c.roof(Vector2(x,foot-40),50,18,tiles,3.0)
		c.box(x-1,foot-39,2,5,tiles[0])
		c.round_thing(Vector2(x,foot-28),6,8,[Color("3a3420"),Color("6a5a34"),Color("98803e"),Color("cfae5c")])
		c.box(x-6,foot-23,13,2,Color("3a3420"))
	for x: int in [48,172,292,424,520,664,772,908]: c.stone_lantern(Vector2(x,foot+2),20,tiles,Color("ffcf86"))
	for x: int in [470,970]: c.torii(Vector2(x,foot+4),48,[Color("5a1f2a"),Color("7d2a30"),Color("a53a36")],tiles[1])
	c.box(0,foot,c.w,c.h-foot,wall[1])
	for k in 60: c.tuft(Vector2(c.rng.randf()*c.w,foot+c.rng.randf_range(0,6)),c.rng.randf_range(4,9),c.rng.randf_range(2,4),pines)
	for y in range(foot+4,c.h): for x in c.w: if c.chance(x/5,y/2,8)>.8: c.put(x,y,wall[0])

func _temple_near() -> void:
	var ramp: Array=[Color("170f20"),Color("211730"),Color("2e2140"),Color("402f52"),Color("584066")]
	var red: Array=[Color("4a1826"),Color("742534"),Color("a83a38"),Color("d8623e")]
	for k in 7:
		var x: float=(k+.2+c.rng.randf()*.6)*c.w/7.0
		c.cedar(x,286,c.rng.randf_range(120,200),c.rng.randf_range(46,64),ramp)
	for k in 2: c.broad_tree(210+k*520,288,160,130,ramp,red,24)
	for x: int in [96,470,880]: c.stone_lantern(Vector2(x,286),44,ramp,Color("ffc27a"))
	c.box(0,284,c.w,16,ramp[0])
	for k in 60: c.tuft(Vector2(c.rng.randf()*c.w,284),c.rng.randf_range(5,12),c.rng.randf_range(3,6),ramp.slice(0,3))

# --- Lantern swamp: night ---------------------------------------------------------------------------------------

func _swamp_clouds() -> void:
	var ramp: Array=[Color("121a36"),Color("1a2447"),Color("26345f"),Color("3c4f80"),Color("6078a8")]
	for k in 12: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(24,96)),c.rng.randf_range(80,190),c.rng.randf_range(10,24),ramp,16,.3)

const NIGHT_WATER: Array[Color]=[Color("0b1128"),Color("101938"),Color("17234a"),Color("22325f"),Color("50689a")]

func _swamp_far() -> void:
	c.mountains(6,46,6,23,[Color("172143"),Color("1c284d"),Color("24325b"),Color("2f406c")])
	var trees: Array=[Color("10182f"),Color("152040"),Color("1d2a50"),Color("293a64")]
	c.wooded_hill(40,26,6,37,trees,5,5,6)
	# A temple on the other shore, and the lights of fishermen.
	c.pagoda(Vector2(520,60),5,30,[Color("0e152c"),Color("1a2546"),Color("2a3a64")],[Color("0c1328"),Color("141e3c"),Color("22305a")],Color("ffb347"))
	c.box(0,84,c.w,2,trees[0])
	for k in 34:
		var at:=Vector2i(c.rng.randi()%c.w,82-c.rng.randi()%10)
		c.box(at.x,at.y,1,2,Color("ffb347") if k%3 else Color("ffe0a0"))
	c.reflect(86,NIGHT_WATER,.55)

func _swamp_village() -> void:
	var wall: Array=[Color("090e20"),Color("121a34"),Color("1c2747"),Color("2a385f"),Color("3e4f7a")]
	var straw: Array=[Color("0a1024"),Color("141d3a"),Color("202c50"),Color("32426c"),Color("4a5d8a")]
	var leaves: Array=[Color("0c1429"),Color("142038"),Color("1d2e4a"),Color("2a4260")]
	var shore: int=110
	for k in 5: c.willow(c.rng.randf()*c.w,shore,c.rng.randf_range(64,92),c.rng.randf_range(46,70),wall,leaves)
	for k in 22: c.tuft(Vector2(c.rng.randf()*c.w,shore-c.rng.randf()*5),c.rng.randf_range(8,18),c.rng.randf_range(5,10),leaves)
	var homes: Array=[[84,54,26],[168,42,22],[322,62,30],[396,44,22],[560,50,26],[646,58,30],[812,46,24],[900,60,28]]
	for home in homes:
		var x: float=home[0]
		var floor_at: float=shore-9
		for k in 5: c.box(int(x-home[1]*.5+k*home[1]/4.0)-1,int(floor_at),2,14,wall[0])
		c.box(int(x-home[1]*.62),int(floor_at),int(home[1]*1.24),2,wall[2])
		c.house(Vector2(x,floor_at),home[1],home[2],wall,straw,Color("ffb347"))
		# The light falls through the door on the boards.
		for k in 5: c.put(int(x)-2+k,int(floor_at),Color("ffb347"))
	for k in 4:
		# Lanterns on a rope from house to house.
		var from: Vector2=Vector2(homes[k*2][0]+20,shore-34)
		var to: Vector2=Vector2(homes[k*2+1][0]-14,shore-30)
		for q in 25:
			var u: float=q/24.0
			var at: Vector2=from.lerp(to,u)+Vector2(0,sin(u*PI)*8)
			c.dot(at,wall[3])
			if q%6==3:
				c.disc(at+Vector2(0,3),4.4,Color(1,.6,.2,.16))
				c.box(int(at.x)-1,int(at.y)+1,3,4,Color("ff8b3e"))
				c.put(int(at.x),int(at.y)+3,Color("ffe0a0"))
	for x: int in [246,482,728]:
		# A jetty with a boat.
		c.box(x-26,shore-4,52,2,wall[3])
		for k in 5: c.box(x-24+k*12,shore-4,2,9,wall[1])
		c.poly([Vector2(x+20,shore-2),Vector2(x+52,shore-2),Vector2(x+47,shore+3),Vector2(x+25,shore+3)],wall[0])
		c.line(Vector2(x+20,shore-3),Vector2(x+52,shore-3),wall[4])
	c.reflect(shore,NIGHT_WATER,.5)

func _swamp_near() -> void:
	var ramp: Array=[Color("050917"),Color("0a1023"),Color("111a32"),Color("1b2844")]
	for k in 3: c.willow(170+k*350,268,250,170,ramp,[Color("070c1b"),Color("0d1528"),Color("142038"),Color("1d2d48")])
	for k in 150:
		# Reeds and bulrushes.
		var x: float=c.rng.randf()*c.w
		var high: float=c.rng.randf_range(18,56)
		var lean: float=c.rng.randf_range(-7,7)
		c.line(Vector2(x,284),Vector2(x+lean,284-high),ramp[1+k%3])
		if k%4==0: c.box(int(x+lean)-1,int(284-high),2,7,Color("2a2130"))
		else: c.line(Vector2(x,284),Vector2(x+lean*2.2,284-high*.6),ramp[1+(k+1)%3])
	for k in 26:
		# Lotus leaves.
		var at:=Vector2(c.rng.randf()*c.w,c.rng.randf_range(276,286))
		for x in range(-7,8): c.put(int(at.x)+x,int(at.y)-(1 if absi(x)<5 else 0),ramp[3] if x<1 else ramp[2])
		if k%5==0:
			for q in 3: c.disc(at+Vector2(q*2-2,-4),1.4,Color("b86a94") if q%2 else Color("e8a0bc"))
	c.box(0,284,c.w,16,ramp[0])

# --- Frozen pass: a white day --------------------------------------------------------------------------------------

func _snow_clouds() -> void:
	var ramp: Array=[Color("8496ac"),Color("9caec2"),Color("b8c8d8"),Color("d6e2ec"),Color("f4f8fc")]
	for k in 8: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(20,50)),c.rng.randf_range(80,170),c.rng.randf_range(9,16),ramp,14,.3)
	for k in 8: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(86,116)),c.rng.randf_range(110,210),c.rng.randf_range(24,42),ramp,22,.25)

const PEAK_SNOW: Array[Color]=[Color("a4b8cf"),Color("c6d5e4"),Color("e6eef6"),Color("ffffff")]

func _snow_peaks() -> void:
	c.cone=Vector3(330,8,150)
	c.mountains(44,124,8,41,[Color("67798f"),Color("7c8ea4"),Color("95a6ba"),Color("b3c2d2")],PEAK_SNOW,62)
	c.dissolve(150,232,Color("c3d1de"))

func _snow_range() -> void:
	c.mountains(10,74,7,83,[Color("596a80"),Color("6d7f96"),Color("8698ae"),Color("a8b8c9")],PEAK_SNOW,40)
	# A monastery under the cliff, with its bridge.
	var wall: Array=[Color("4a566a"),Color("7d6f74"),Color("a8918c"),Color("cbb4a6")]
	var tiles: Array=[Color("434f63"),Color("5b697f"),Color("dfe8f1"),Color("ffffff")]
	for home: Array in [[600,66,30,13],[634,58,24,11],[572,76,22,10]]: c.hall(Vector2(home[0],home[1]),home[2],home[3],wall,tiles,Color("ffd894"))
	c.pagoda(Vector2(664,64),4,22,wall,tiles,Color("ffd894"))
	for x in range(682,772):
		var u: float=(x-682)/90.0
		c.put(x,int(64+sin(u*PI)*8),Color("4a566a"))
		if x%4==0: for y in 5: c.put(x,int(64+sin(u*PI)*8)-y,Color("5b697f"))
		c.put(x,int(60+sin(u*PI)*8),Color("4a566a"))
	c.dissolve(88,152,Color("b0bfce"))

const FIR: Array[Color]=[Color("34435a"),Color("45566d"),Color("5a6c84"),Color("7487a0")]

func _snow_forest() -> void:
	var hazy: Array=[Color("7e90a6"),Color("8fa1b6"),Color("a3b4c6")]
	for row in 3:
		for k in 40: c.cedar(c.rng.randf()*c.w,84+row*14,c.rng.randf_range(34,56)+row*7,c.rng.randf_range(15,22)+row*3,hazy if row==0 else FIR.slice(2-row),[Color("cbd8e5"),Color("eef4fa")])
		for x in c.w:
			var top: int=80+row*14+int(c.noise(x,0,11,1,row+5)*5.0)
			for y in range(top,c.h): c.put(x,y,c.tone(PEAK_SNOW,.92-(y-top)*.022+(c.noise(x,y,18,40,row+9)-.5)*.24,x,y,.9))
	for k in 16:
		var at:=Vector2(c.rng.randf()*c.w,c.rng.randf_range(110,120))
		c.stone(at,c.rng.randf_range(5,11),c.rng.randf_range(3,6),FIR,Color(0,0,0,0))
		c.tuft(at+Vector2(0,-3),c.rng.randf_range(4,8),2.0,PEAK_SNOW)

func _snow_near() -> void:
	var ramp: Array=[Color("1e2938"),Color("2b384b"),Color("3a495f"),Color("4f6078")]
	for k in 6: c.cedar((k+.2+c.rng.randf()*.6)*c.w/6.0,226,c.rng.randf_range(110,190),c.rng.randf_range(50,72),ramp,[Color("93a7bf"),Color("c3d3e3")])
	for x in c.w:
		var y0: int=220+int(c.noise(x,0,14,1,3)*7.0)
		for y in range(y0,c.h): c.put(x,y,c.tone([Color("7f93ac"),Color("a4b6ca"),Color("c9d7e5")],.95-(y-y0)*.06,x,y,.5))

# --- Burning castle: the sky is red ------------------------------------------------------------------------------------

func _castle_smoke() -> void:
	# Lit from below: the ramp runs the other way round.
	var ramp: Array=[Color("e0602a"),Color("a8391c"),Color("6e2316"),Color("431410"),Color("280c0b")]
	for k in 9: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(40,90)),c.rng.randf_range(110,220),c.rng.randf_range(26,44),ramp.slice(1),20,.4)
	for k in 7: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(130,164)),c.rng.randf_range(120,230),c.rng.randf_range(28,46),ramp,22,.4)

func _castle_keep() -> void:
	var hill: Array=[Color("2c0d0a"),Color("3d120d"),Color("521911"),Color("742616")]
	c.mountains(150,60,5,19,hill)
	var wall: Array=[Color("2a0d0a"),Color("5c1f17"),Color("83301f"),Color("ab4a2a"),Color("d0703c")]
	var tiles: Array=[Color("1c0807"),Color("300f0c"),Color("471812"),Color("6a2618"),Color("9a3d20")]
	var stones: Array=[Color("230b09"),Color("3b1510"),Color("502016"),Color("6e2f1e")]
	# The hill of the castle and its lower walls.
	for x in range(300,760):
		var y0: float=196-34*pow(sin((x-300)/460.0*PI),.6)
		for y in range(int(y0),c.h): c.put(x,y,c.tone(hill,.5-(y-y0)*.006+(c.chance(x/4,y/3,5)-.5)*.2,x,y,.4))
	for part: Array in [[372,186,60],[452,176,44],[650,182,70]]: c.keep(Vector2(part[0],part[1]),2,part[2],wall,tiles,stones,Color("ffb46c"))
	c.keep(Vector2(540,190),5,128,wall,tiles,stones,Color("ffd08a"))
	for x in range(330,740):
		for y in range(182,194): c.put(x,y,c.tone(wall.slice(0,3),.7-(y-182)*.05,x,y,.3) if (x/2)%9 else wall[0])
		for y in 3: c.put(x,179+y,tiles[clampi(3-y,0,4)] if x%4 else tiles[0])
	c.wooded_hill(196,24,6,43,hill,6,8,8)

const ASHES: Array[Color]=[Color("1a0806"),Color("2a0e0a"),Color("3b1510"),Color("552016"),Color("7c3019")]

func _castle_town() -> void:
	for k in 24:
		var x: float=(k+c.rng.randf()*.6)*c.w/24.0
		c.house(Vector2(x,64+c.rng.randf_range(-8,8)),c.rng.randf_range(24,40),c.rng.randf_range(12,18),ASHES,ASHES,Color("ff8b3e"))
	for k in 18:
		var x: float=(k+c.rng.randf()*.7)*c.w/18.0
		c.house(Vector2(x,86+c.rng.randf_range(-6,6)),c.rng.randf_range(34,52),c.rng.randf_range(16,24),ASHES.slice(0,4),ASHES.slice(0,4),Color("ff6b1b"))
	c.box(0,88,c.w,c.h-88,ASHES[1])
	# These burn: their fires are in scripts/background.gd (TOWN_FIRES), on the ridge of each roof.
	for at: Vector2 in [Vector2(96,40),Vector2(214,56),Vector2(330,46),Vector2(468,58),Vector2(596,44),Vector2(742,57),Vector2(866,48),Vector2(984,56)]:
		c.house(at+Vector2(0,34),40,20,ASHES.slice(0,4),ASHES.slice(0,4),Color("ffb46c"))
		for q in 14: c.box(int(at.x)+c.rng.randi_range(-12,10),int(at.y)+c.rng.randi_range(2,12),c.rng.randi_range(1,4),1,FIRE[1+q%3])

func _castle_ruins() -> void:
	var foot: int=126
	for k in 9:
		var x: float=(k+.2+c.rng.randf()*.5)*c.w/9.0
		var wide: float=c.rng.randf_range(56,90)
		var high: float=c.rng.randf_range(30,42)
		var ramp: Array=[Color("120605"),Color("1e0a08"),Color("2c100c"),Color("421912")]
		if k%3==1:
			# Only the frame still stands.
			for q in 5: c.stroke(Vector2(x-wide*.5+q*wide/4,foot),Vector2(x-wide*.5+q*wide/4+c.rng.randf_range(-3,3),foot-high*(1.0-.12*absf(q-2))),1.6,1.2,ramp[1])
			c.stroke(Vector2(x-wide*.55,foot-high*.8),Vector2(x+wide*.55,foot-high*.62),1.4,1.2,ramp[2])
			for q in 6: c.line(Vector2(x-wide*.4+q*wide*.16,foot-high*.76),Vector2(x-wide*.32+q*wide*.14,foot-high*1.3),ramp[2])
			c.line(Vector2(x-wide*.34,foot-high*1.28),Vector2(x+wide*.4,foot-high*1.2),ramp[3])
		else:
			c.house(Vector2(x,foot),wide,high,ramp,ramp,Color("ff7a28"))
			# A hole in the roof, with the fire below it.
			var hole:=Vector2(x+c.rng.randf_range(-.2,.2)*wide,foot-high*1.35)
			for q in 26: c.disc(hole+Vector2(c.rng.randf_range(-11,11),c.rng.randf_range(-3,6)),c.rng.randf_range(1.2,2.6),FIRE[1] if q%3 else FIRE[2])
			for q in 4: c.line(hole+Vector2(-10+q*6,-7),hole+Vector2(-6+q*6,9),ramp[0])
	c.box(0,foot,c.w,c.h-foot,Color("1a0906"))
	for k in 90: c.stone(Vector2(c.rng.randf()*c.w,foot+c.rng.randf_range(-3,5)),c.rng.randf_range(3,9),c.rng.randf_range(2,5),[Color("120605"),Color("220c09"),Color("341510"),Color("4e2016")])
	for k in 60: c.put(c.rng.randi()%c.w,foot+c.rng.randi()%18,FIRE[1+k%3])

func _castle_near() -> void:
	var ramp: Array=[Color("0c0404"),Color("170807"),Color("250d0a"),Color("3a1610"),Color("5a2417")]
	var foot: int=214
	for k in 5:
		# What is left of the palisade: charred, pointed posts, and rails that hang by one nail.
		var x: float=(k+.1+c.rng.randf()*.3)*c.w/5.0
		for q in c.rng.randi_range(4,7):
			var at: float=x+q*17
			var high: float=c.rng.randf_range(34,72)
			var lean: float=c.rng.randf_range(-5,5)
			c.poly([Vector2(at-4,foot),Vector2(at+4,foot),Vector2(at+4+lean,foot-high),Vector2(at+lean,foot-high-7),Vector2(at-4+lean,foot-high)],ramp[1])
			c.line(Vector2(at-4,foot),Vector2(at-4+lean,foot-high),ramp[3])
			for e in 3: c.put(int(at)+c.rng.randi_range(-3,2),foot-c.rng.randi_range(8,int(high)),FIRE[1+e%2])
		c.stroke(Vector2(x-6,foot-26),Vector2(x+c.rng.randf_range(40,96),foot-c.rng.randf_range(12,34)),1.8,1.5,ramp[2])
	for k in 4:
		# A beam of a fallen roof, still glowing.
		var at:=Vector2(130+k*250+c.rng.randf_range(-40,40),foot)
		var tip: Vector2=at+Vector2(c.rng.randf_range(34,60)*(1 if k%2 else -1),-c.rng.randf_range(70,120))
		c.stroke(at,tip,4.0,2.8,ramp[1])
		for q in 9: c.box(int(lerpf(at.x,tip.x,q/9.0)),int(lerpf(at.y,tip.y,q/9.0)),2,1,FIRE[1+q%3])
	for k in 5:
		# Banners of the house of Kurogane.
		var x: float=60+k*205
		c.stroke(Vector2(x,foot),Vector2(x+4,foot-168),1.6,1.0,ramp[2])
		c.line(Vector2(x+4,foot-164),Vector2(x+34,foot-162),ramp[2])
		for q in 86:
			var torn: float=1.0 if q<60 else c.chance(q/3,k,9)
			for xx in int(30*torn-(q*.05)):
				var fold: float=.55+.35*sin(xx*.42+q*.05+k)
				c.put(int(x)+5+xx,foot-160+q,c.tone([Color("2c0a08"),Color("4e120d"),Color("741c12"),Color("9c2a18")],fold,xx,q,.4))
		for q in 30: c.dot(Vector2(x+19,foot-128)+Vector2.from_angle(TAU*q/30)*7,Color("d07a3a"))
		for q in 3: c.disc(Vector2(x+19,foot-128)+Vector2.from_angle(-PI*.5+TAU*q/3)*3.4,1.9,Color("d07a3a"))
	for k in 26:
		# Spears and arrows that missed.
		var x: float=c.rng.randf()*c.w
		var lean: float=c.rng.randf_range(-22,22)
		var high: float=c.rng.randf_range(26,74)
		c.line(Vector2(x,foot),Vector2(x+lean,foot-high),ramp[3])
		if k%2: c.stroke(Vector2(x+lean,foot-high),Vector2(x+lean*1.12,foot-high*1.12),1.2,.4,Color("6a5a58"))
		else: for q in 3: c.line(Vector2(x+lean*(1.0-q*.05),foot-high*(1.0-q*.05)),Vector2(x+lean*(1.0-q*.05)+2,foot-high*(1.0-q*.05)-2),Color("8a4a38"))
	c.box(0,foot-2,c.w,c.h-foot+2,ramp[1])
	for k in 50: c.stone(Vector2(c.rng.randf()*c.w,foot-1),c.rng.randf_range(4,12),c.rng.randf_range(3,6),ramp.slice(0,4))

# --- The last dawn --------------------------------------------------------------------------------------------------------

func _dawn_clouds() -> void:
	var high: Array=[Color("6a5486"),Color("946a94"),Color("c4869c"),Color("eaa8a0"),Color("ffd6b4")]
	var low: Array=[Color("a8748c"),Color("d08e92"),Color("f2ae98"),Color("ffd0a4"),Color("fff2d0")]
	for k in 9: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(20,56)),c.rng.randf_range(80,170),c.rng.randf_range(7,14),high,14,.25)
	for k in 7: c.cloud(Vector2(c.rng.randf()*c.w,c.rng.randf_range(96,120)),c.rng.randf_range(100,200),c.rng.randf_range(18,34),low,20,.25)

func _dawn_far() -> void:
	c.cone=Vector3(560,20,200)
	c.mountains(92,92,7,29,[Color("6b5080"),Color("835f8c"),Color("a87898"),Color("d2989c"),Color("f6bfa4")],[Color("c898b0"),Color("eec0b8"),Color("ffe2cc"),Color("fff8ea")],34)
	c.dissolve(136,214,Color("dba4a4"))

func _dawn_hills() -> void:
	var far: Array=[Color("6a4c74"),Color("7d5a7c"),Color("9a6e86"),Color("c28c90")]
	var near: Array=[Color("49365a"),Color("5b4366"),Color("745472"),Color("9a6e80")]
	c.wooded_hill(12,44,5,63,far,6,7,7)
	c.wooded_hill(46,40,4,87,near,7,9,8)
	var straw: Array=[Color("4a3a50"),Color("70566a"),Color("a07c78"),Color("d6a88c")]
	var wall: Array=[Color("40304c"),Color("84647a"),Color("b88c8c"),Color("e6b8a0")]
	for home: Array in [[300,76,28],[336,82,24],[266,84,22],[372,88,26],[792,78,26],[828,84,22]]: c.house(Vector2(home[0],home[1]),home[2],home[2]*.44,wall,straw,Color("ffe6a8"))
	for at: Array in [[306,58],[798,60]]:
		for k in 34: c.disc(Vector2(at[0]+sin(k*.25)*3.0+k*.3,at[1]-k*1.5),1.0+k*.07,Color(1,.9,.86,.30-.008*k))
	for k in 34:
		var x: float=c.rng.randf()*c.w
		c.tuft(Vector2(x,c.ridge_line(x,46,40,4,87)+c.rng.randf_range(4,50)),c.rng.randf_range(4,8),c.rng.randf_range(3,5.5),BLOSSOM)

const BLOSSOM: Array[Color]=[Color("b0607e"),Color("dc88a0"),Color("f8b4c4"),Color("ffe0e8")]

func _dawn_near() -> void:
	var trunk: Array=[Color("22182e"),Color("33243f"),Color("4c3650"),Color("7a5668")]
	for k in 5: c.broad_tree(110+k*205+c.rng.randf_range(-30,30),288,c.rng.randf_range(120,170),c.rng.randf_range(110,150),trunk,BLOSSOM,24)
	c.box(0,284,c.w,16,trunk[0])
	for k in 120:
		var x: float=c.rng.randf()*c.w
		c.line(Vector2(x,286),Vector2(x+c.rng.randf_range(-3,3),286-c.rng.randf_range(4,12)),trunk[1+k%2])
	for k in 70: c.put(c.rng.randi()%c.w,283+c.rng.randi()%5,BLOSSOM[1+k%3])

# --- Halls -----------------------------------------------------------------------------------------------------------------

## Both halls repeat to the side and upwards: a tall room simply has more storeys.
func _hall_dojo() -> void:
	c.wrap_y=true
	var wall: Array=[Color("20150e"),Color("2e1f15"),Color("3b2a1e"),Color("4a3527"),Color("5c4431")]
	var paper: Array=[Color("b8a888"),Color("d3c4a2"),Color("e9dfc6"),Color("f8f0dc")]
	for y in c.h: for x in c.w: c.put(x,y,c.tone(wall,.42+(c.chance(x/11,y/2,3)-.5)*.2+(c.noise(x,y,6,5,9)-.5)*.2,x,y,.3))
	for bay in 4:
		var x0: int=bay*128
		if bay==3:
			# The alcove of the master: a scroll, a sword, a branch in a vase.
			for y in range(96,292): for x in range(x0+18,x0+118): c.put(x,y,c.tone([Color("4a3a28"),Color("5f4b34"),Color("77603f"),Color("8d744e")],.6-(y-96)*.0016+(c.chance(x/3,y/9,5)-.5)*.16,x,y,.4))
			c.box(x0+50,104,36,96,paper[1])
			c.box(x0+53,110,30,84,paper[3])
			for y in [101,200]: c.box(x0+46,y,44,4,WOOD[1])
			_brush(Vector2(x0+68,150))
			c.box(x0+24,262,88,4,WOOD[4])
			c.box(x0+24,266,88,26,WOOD[1])
			for q in [40,76]: c.box(x0+q,246,3,16,WOOD[2])
			for q in 64:
				var y: int=251-int(sin(q/64.0*PI)*4.0)
				if q<46: for t in 3: c.put(x0+28+q,y+t,[Color("4a3a4c"),Color("1c1420"),Color("120c14")][t])
				elif q<48: c.box(x0+28+q,y-1,1,5,Color("e0b44a"))
				else: for t in 3: c.put(x0+28+q,y+t,Color("e3dac4") if (q+t)%4 else Color("7a1f24"))
			c.box(x0+44,253,4,9,Color("a5322a"))
			c.round_thing(Vector2(x0+104,254),5,8,[Color("1c3440"),Color("34586a"),Color("5f8a9c"),Color("a4c8d0")])
			c.line(Vector2(x0+104,246),Vector2(x0+96,214),WOOD[1])
			for q in 8: c.disc(Vector2(x0+97+q*1.4-sin(q)*5,216+q*4),1.7,Color("f4b8c4") if q%2 else Color("e07a90"))
		else:
			# Two sliding screens: paper on a lattice, light behind them, a torn corner here and there.
			for door in 2:
				var dx: int=x0+20+door*50
				for y in range(96,292):
					for x in 48:
						var edge: bool=x<2 or x>45 or y<99 or y>288
						var lattice: bool=x%12==11 or (y-96)%20==19
						if y>=258: c.put(dx+x,y,WOOD[2] if not edge and (y-258)%30>2 else WOOD[1])
						elif edge or lattice: c.put(dx+x,y,WOOD[3] if edge and x<2 else WOOD[2])
						else: c.put(dx+x,y,c.tone(paper,.86-absf(y-180)*.0032-(.14 if (x%12==0 or (y-96)%20==0) else 0.0),x,y,.5))
				if (bay+door)%3==1: _finger_holes(dx+12,236)
				elif (bay+door)%3==2: _mended_pane(dx+24,180,paper)
			# Bamboo stands in the light outside.
			if bay!=1:
				for q in 3:
					var sx: int=x0+34+q*26
					for y in range(100,256):
						if c.at(sx,y).v>.6: c.put(sx,y,Color("a9b08a"))
						if c.at(sx+1,y).v>.6: c.put(sx+1,y,Color("b9bd98"))
					for l in 7:
						var from:=Vector2(sx+1,112+l*13+q*7)
						for s in 8:
							var p: Vector2=from+Vector2((s if l%2 else -s)*1.0,s*.55)
							if c.at(int(p.x),int(p.y)).v>.6: c.put(int(p.x),int(p.y),Color("a9b08a"))
		# The post, with the lamp that hangs on it.
		for y in c.h: for k in 14: c.put(x0+k,y,c.tone(WOOD.slice(0,4),.86-k*.055+(c.chance(k/2,y/13,7+bay)-.5)*.2,k,y,.3))
		if bay%2==0:
			c.box(x0+14,148,10,2,WOOD[1])
			c.disc(Vector2(x0+22,162),15,Color(1,.76,.4,.08))
			c.disc(Vector2(x0+22,162),10,Color(1,.76,.4,.12))
			c.box(x0+18,150,9,2,WOOD[0])
			for y in 20: for k in 9: c.put(x0+18+k,152+y,c.tone([Color("c8813a"),Color("f0b45c"),Color("ffdf9a"),Color("fff4cc")],.95-absf(k-4)*.13-absf(y-10)*.03,k,y,.4) if y%5 else Color("b87434"))
			c.box(x0+18,172,9,2,WOOD[0])
	# Beams along the wall, with the carving over the doors.
	for beam: Array in [[72,12],[292,10],[336,18]]:
		for y in beam[1]: for x in c.w: c.put(x,beam[0]+y,c.tone(WOOD.slice(0,4),.82-float(y)/beam[1]*.7+(c.chance(x/17,y/2,8)-.5)*.16,x,y,.3))
		c.box(0,beam[0]+beam[1],c.w,2,Color(0,0,0,.35))
	for x in range(20,c.w,8):
		if x%128<18 or x>400: continue
		for y in range(86,95): if (x/8+y)%3==0: c.box(x,y,5,1,WOOD[4])
	for x in range(0,c.w,32):
		# The heads of the rafters above.
		c.box(x+8,0,12,72,wall[1])
		c.box(x+8,0,2,72,wall[3])
	c.box(0,302,c.w,34,wall[1])
	for x in range(0,c.w,16): c.box(x,302,1,34,wall[0])

## Holes that a child has poked with a finger, to look into the garden.
func _finger_holes(x: int,y: int) -> void:
	for hole: Vector2i in [Vector2i(3,4),Vector2i(7,9)]:
		c.box(x+hole.x-1,y+hole.y,4,2,Color("8f8064"))
		c.box(x+hole.x,y+hole.y-1,2,4,Color("8f8064"))
		c.box(x+hole.x,y+hole.y,2,2,Color("3f5232"))

## A pane that was mended, the old way: with a cherry blossom cut out of paper.
const PAPER_BLOSSOM: Array[String]=["....#.#....","...#####...",".#..###..#.","####.#.####","#####o#####",".###ooo###.","...##o##...","..###.###..",".####.####.","..##...##.."]
func _mended_pane(x: int,y: int,paper: Array) -> void:
	for q in PAPER_BLOSSOM.size():
		for k in PAPER_BLOSSOM[q].length():
			if PAPER_BLOSSOM[q][k]==".": continue
			for shade: Array in [[1,1],[0,1]]: if c.at(x+k+shade[0],y+q+shade[1])!=Color("fbeeee"): c.put(x+k+shade[0],y+q+shade[1],paper[0])
	for q in PAPER_BLOSSOM.size():
		for k in PAPER_BLOSSOM[q].length():
			if PAPER_BLOSSOM[q][k]!=".": c.put(x+k,y+q,Color("fbeeee") if PAPER_BLOSSOM[q][k]=="#" else Color("e79aa6"))

## One great character, 剣 (the sword), as a brush leaves it.
func _brush(m: Vector2) -> void:
	var ink:=Color("241a20")
	for s: Array in [[-1,-30,-12,-18,2.2,1.0],[-1,-30,9,-19,1.6,2.4],[-7,-15,4,-16,1.4,1.4],[-9,-9,-9,4,1.2,1.2],[-9,-9,6,-10,1.2,1.4],[6,-10,5,4,1.4,1.0],[-9,-3,5,-3,1.0,1.0],[-9,4,5,4,1.2,1.2],
		[-2,-16,-2,12,1.6,1.4],[-2,6,-12,24,1.8,.8],[-1,8,6,20,1.6,.8],[10,-14,10,10,1.4,1.4],[15,-20,15,22,1.8,1.8],[15,22,10,18,1.6,.6]]:
		c.stroke(m+Vector2(s[0],s[1]),m+Vector2(s[2],s[3]),s[4],s[5],ink)
	c.box(int(m.x)+7,int(m.y)+30,6,6,Color("b8392c"))

func _hall_burnt() -> void:
	c.wrap_y=true
	var wall: Array=[Color("120807"),Color("1c0d0a"),Color("28130e"),Color("371b13"),Color("4a2519")]
	for y in c.h:
		for x in c.w:
			var board: int=y/13
			var b: float=.46+(c.chance(board,x/64,3)-.5)*.24+(c.chance(x/7,y,4)-.5)*.16-(.4 if y%13==12 else 0.0)
			c.put(x,y,c.tone(wall,b,x,y,.3))
	for k in 9:
		# Holes: behind them the fire has the next room.
		var m:=Vector2(c.rng.randf()*c.w,c.rng.randf_range(20,c.h-20))
		var rx: float=c.rng.randf_range(9,26)
		var ry: float=c.rng.randf_range(12,34)
		for y in range(int(-ry)-3,int(ry)+4):
			for x in range(int(-rx)-3,int(rx)+4):
				var far: float=Vector2(x/rx,y/ry).length()+(c.chance((x+60)/3,(y+60)/3,k)-.5)*.34
				if far<.92: c.put(int(m.x)+x,int(m.y)+y,c.tone([Color("4a160c"),Color("8a2a12"),Color("d2521a"),Color("ff8b3e")],.2+(y+ry)/(ry*2)*.6+(c.noise(m.x+x,m.y+y,60,40,6)-.5)*.5,x,y,.8))
				elif far<1.08: c.put(int(m.x)+x,int(m.y)+y,Color("0a0404") if y<0 else Color("d2521a"))
	for bay in 4:
		var x0: int=bay*128
		for y in c.h: for k in 16: c.put(x0+k,y,c.tone(wall,.98-k*.055+(c.chance(k/2,y/11,7+bay)-.5)*.3,k,y,.3))
		for q in 26: c.put(x0+c.rng.randi()%16,c.rng.randi()%c.h,FIRE[1+q%3])
		if bay%2==1:
			# What is left of a banner.
			for y in 96:
				var torn: float=1.0 if y<54 else c.chance(y/4,bay,3)
				for x in int(34*torn): c.put(x0+52+x,94+y,c.tone([Color("2c0a08"),Color("4e120d"),Color("741c12"),Color("8e2616")],.5+.36*sin(x*.4+y*.06),x,y,.4))
			c.box(x0+46,90,46,3,wall[4])
			for q in 34: c.dot(Vector2(x0+69,122)+Vector2.from_angle(TAU*q/34)*8,Color("c8702e"))
			for q in 3: c.disc(Vector2(x0+69,122)+Vector2.from_angle(-PI*.5+TAU*q/3)*4,2.1,Color("c8702e"))
		else:
			# A chain from the storey above, and a screen the fire has eaten.
			for q in 24: for s in 10: c.dot(Vector2(x0+104+q%2,q*5)+Vector2(cos(TAU*s/10)*(1.2 if q%2 else 2.2),sin(TAU*s/10)*2.8),Color("4a4048") if s<5 else Color("2a2228"))
			for y in range(196,300):
				for x in 58:
					if x%14>1 and (y-196)%22>1 and x>1 and x<56: continue
					if c.chance(x/9,y/9,bay)>.24: c.put(x0+30+x,y,wall[0])
	for beam: Array in [[60,14],[318,16]]:
		for y in beam[1]: for x in c.w: c.put(x,beam[0]+y,c.tone(wall,.96-float(y)/beam[1]*.8+(c.chance(x/15,y/2,8)-.5)*.2,x,y,.3))
		c.box(0,beam[0]+beam[1],c.w,2,Color(0,0,0,.4))
	c.stroke(Vector2(300,60),Vector2(396,316),6,5,wall[1])
	c.line(Vector2(296,60),Vector2(392,316),wall[4])
	for q in 14: c.box(306+q*6,82+q*16,3,1,FIRE[1+q%3])
