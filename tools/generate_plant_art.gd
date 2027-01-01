extends "res://tools/scenery_tool.gd"
## Paints what grows and lies at the ronin's feet: one strip per land in res://art/plants/, eight
## cells of 26 x 20 dots (one dot is two screen pixels). The lowest row of a cell is the foot, its
## middle column the place of the plant. What stands in which cell: scripts/world/undergrowth.gd.
##   godot --headless --path . --script res://tools/generate_plant_art.gd
const CELL:=Vector2i(26,20)
const GRASS: Array[Color]=[Color("27502c"),Color("3f7a38"),Color("62a346"),Color("94cb5e")]
const DRY: Array[Color]=[Color("5a4426"),Color("8a6a38"),Color("b8924e"),Color("e0c27a")]
const SEDGE: Array[Color]=[Color("1e3a34"),Color("33584a"),Color("527c5c"),Color("86a874")]
const SOOT: Array[Color]=[Color("140e0e"),Color("2a1c1a"),Color("463230"),Color("6a4a40")]
const BLOOM: Array[Color]=[Color("8a1420"),Color("cc2430"),Color("f2503e")]
const BLUE: Array[Color]=[Color("3a3c8c"),Color("6468c8"),Color("a4a8f0")]
var lands: Dictionary={
	"forest":[_fern,_fern_small,_bluebells,_shoot,_blades,_toadstools,_fern_b,_daisies],
	"temple":[_lily,_lilies,_dry_grass,_leaf_heap,_moss_stones,_lily_bud,_maple_child,_dry_grass_b],
	"swamp":[_sedge,_iris,_horsetail,_glow_caps,_sedge_b,_arrowhead,_snag,_iris_b],
	"snow":[_snow_tuft,_berries,_snow_heap,_fir_child,_snow_tuft_b,_twig,_snow_stone,_berries_b],
	"castle":[_arrow,_arrows,_broken_spear,_shards,_burnt_tuft,_helmet,_burnt_tuft_b,_mon_tile],
	"dawn":[_blades,_daisies,_shards,_sprout,_arrow,_blades_b,_sprout_b,_poppy]}

func _initialize() -> void:
	folder="res://art/plants/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for land: String in lands:
		var strip:=Image.create(CELL.x*8,CELL.y,false,Image.FORMAT_RGBA8)
		for k in 8:
			c=Painter.new(CELL.x,CELL.y,(land+str(k)).hash()&0xffffff)
			c.wrap_x=false
			lands[land][k].call()
			strip.blit_rect(c.img,Rect2i(Vector2i.ZERO,CELL),Vector2i(k*CELL.x,0))
		strip.save_png(folder+land+".png")
		print("PLANTS ",land)
	quit()

const MID: int=13
const FOOT: int=19

## One blade: from the foot up to its tip, which leans `lean` dots to the side.
func _blade(x: float,high: int,lean: float,ramp: Array,bow: float=1.8) -> Vector2:
	var tip:=Vector2.ZERO
	for y in high:
		var t: float=float(y)/high
		tip=Vector2(x+lean*pow(t,bow),FOOT-y)
		c.put(int(tip.x),int(tip.y),ramp[clampi(int(t*ramp.size()+.15),0,ramp.size()-1)])
	return tip

## A frond: a bowed rib with leaflets that grow shorter towards the tip.
func _frond(x: float,high: float,lean: float,ramp: Array,leaflet: float) -> void:
	var steps: int=int(maxf(high,absf(lean))*1.5)
	for k in steps:
		var t: float=float(k)/steps
		var at:=Vector2(x+lean*t,FOOT-high*sin(t*PI*.62)/sin(PI*.62))
		c.put(int(at.x),int(at.y),ramp[1 if t<.5 else 2])
		if k%2 or t<.14: continue
		var long: int=int(leaflet*(1.0-t*.75)+.5)
		for q in range(1,long+1):
			c.put(int(at.x-signf(lean)*q*.3),int(at.y)-q,ramp[3 if q==long else 2])
			c.put(int(at.x-signf(lean)*q*.3),int(at.y)+q,ramp[0 if q==long else 1])

func _grasses(count: int,high: int,spread: float,ramp: Array,seed_value: int) -> void:
	for k in count:
		var u: float=(k+.5)/count*2.0-1.0
		_blade(MID+u*spread*.45,int(high*(.55+.45*c.chance(k,seed_value,3))*(1.0-.3*absf(u))),u*spread*.8+(c.chance(k,seed_value,5)-.5)*3.0,ramp)

# --- Forest ---------------------------------------------------------------------------------------------------
func _fern() -> void:
	for k in 7:
		var u: float=(k-3)/3.0
		_frond(MID+u,13.0-absf(u)*6.0,u*11.0+.6,GRASS,2.6)
func _fern_small() -> void:
	for k in 5:
		var u: float=(k-2)/2.0
		_frond(MID+u,9.0-absf(u)*4.0,u*8.0+.6,GRASS,2.0)
func _fern_b() -> void:
	for k in 6:
		var u: float=(k-2.5)/2.5
		_frond(MID+u+1,11.0-absf(u)*4.0,u*9.0+2.5,GRASS,2.4)
func _bluebells() -> void:
	_grasses(6,8,7.0,GRASS,11)
	for stem: Array in [[-3.0,13,-2.0],[0.0,16,1.5],[4.0,11,2.5]]:
		var tip: Vector2=_blade(MID+stem[0],stem[1],stem[2],GRASS)
		for k in 3:
			var at:=Vector2i(tip)+Vector2i((1 if k%2 else -2),k*3-1)
			c.box(at.x,at.y,2,2,BLUE[1])
			c.put(at.x,at.y,BLUE[2])
			c.put(at.x+(1 if k%2 else 0),at.y+2,BLUE[0])
func _shoot() -> void:
	for y in 11:
		var half: float=(1.0-y/11.5)*3.4
		for x in range(int(-half-.5),int(half+.5)+1):
			var u: float=x/(half+.01)
			c.put(MID+x,FOOT-y,c.tone([Color("4a3524"),Color("7a5a38"),Color("a88450"),Color("d2b478")],.62-u*.3-(.3 if (y+absi(x))%4==0 else 0.0),x,y,.3))
	for at: Vector2i in [Vector2i(-3,-4),Vector2i(3,-5),Vector2i(0,-12)]: c.put(MID+at.x,FOOT+at.y,GRASS[3])
	_blade(MID-5,4,-2.0,GRASS)
	_blade(MID+5,5,2.0,GRASS)
func _blades() -> void:
	_grasses(9,15,9.0,GRASS,21)
	for k in 3:
		var tip: Vector2=_blade(MID-3+k*3,17-k%2*3,(k-1)*4.0,GRASS)
		for q in 4: c.put(int(tip.x)+q%2,int(tip.y)+q,DRY[3-q%2])
func _blades_b() -> void: _grasses(8,12,10.0,GRASS,33)
func _toadstools() -> void:
	for cap: Array in [[-4,7,3],[2,10,4],[7,5,2]]:
		c.box(MID+cap[0],FOOT-cap[1]+2,1 if cap[2]<4 else 2,cap[1]-1,PALE_WOOD[4])
		for y in cap[2]:
			for x in range(-cap[2]+(cap[2]-y)/2,cap[2]+1-(cap[2]-y)/2): c.put(MID+cap[0]+x,FOOT-cap[1]-cap[2]+y+2,c.tone(RED,.72-float(x)/cap[2]*.3-y*.08,x,y,.2))
		c.put(MID+cap[0]-1,FOOT-cap[1]-cap[2]+3,PAPER[3])
		c.put(MID+cap[0]+1,FOOT-cap[1]-cap[2]+4,PAPER[3])
func _daisies() -> void:
	_grasses(6,6,8.0,GRASS,41)
	for stem: Array in [[-5.0,8,-1.0],[-1.0,11,0.5],[4.0,9,1.5],[7.0,6,1.0]]:
		var tip:=Vector2i(_blade(MID+stem[0],stem[1],stem[2],GRASS))
		for d: Vector2i in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]: c.put(tip.x+d.x,tip.y+d.y,PAPER[3])
		c.put(tip.x,tip.y,GOLD[3])

# --- Temple -----------------------------------------------------------------------------------------------------
## The flower of the far shore: a bare stem and a burst of red.
func _flower_of_the_shore(x: float,high: int,lean: float,size: float) -> void:
	var tip: Vector2=_blade(x,high,lean,[GRASS[0],GRASS[1],GRASS[1]])
	for k in 9:
		var angle: float=PI+PI*k/8.0
		for q in int(size*2.0):
			var t: float=q/(size*2.0)
			var at: Vector2=tip+Vector2(cos(angle)*size*t,sin(angle)*size*t*.9+t*t*size*.55)
			c.put(int(at.x),int(at.y),BLOOM[1 if t<.5 else 2])
	c.box(int(tip.x)-1,int(tip.y)-1,2,2,BLOOM[0])
func _lily() -> void:
	_flower_of_the_shore(MID,13,1.0,5.0)
	_blade(MID-2,4,-2.0,GRASS)
func _lilies() -> void:
	_flower_of_the_shore(MID-5,10,-2.0,4.0)
	_flower_of_the_shore(MID+5,11,2.0,4.0)
	_flower_of_the_shore(MID,14,0.0,5.0)
func _lily_bud() -> void:
	_flower_of_the_shore(MID+3,12,1.0,4.0)
	var tip:=Vector2i(_blade(MID-3,9,-1.0,[GRASS[0],GRASS[1],GRASS[1]]))
	c.box(tip.x-1,tip.y-3,2,4,BLOOM[1])
	c.put(tip.x-1,tip.y-3,BLOOM[2])
func _dry_grass() -> void: _grasses(9,12,10.0,DRY,51)
func _dry_grass_b() -> void:
	_grasses(7,14,8.0,DRY,57)
	for k in 2:
		var tip: Vector2=_blade(MID-2+k*4,17,(k*2-1)*5.0,DRY)
		for q in 5: c.put(int(tip.x)-q%2,int(tip.y)+q,PAPER[2])
func _leaf_heap() -> void:
	for k in 46:
		var u: float=c.chance(k,1,7)*2.0-1.0
		var y: int=int(c.chance(k,2,7)*(5.0*(1.0-u*u)+1.0))
		var tones: Array=[Color("8c2a1c"),Color("c04a24"),Color("e07a30"),Color("f0a848")]
		c.put(int(MID+u*11.0),FOOT-y,tones[clampi(int(c.chance(k,3,7)*2.5+y*.35),0,3)])
		if k%3==0: c.put(int(MID+u*11.0)+1,FOOT-y,tones[1])
func _moss_stones() -> void:
	c.stone(Vector2(MID-4,FOOT-2),6.0,4.6,STONE)
	c.stone(Vector2(MID+6,FOOT-1),4.4,3.0,STONE)
	for x in range(-9,11):
		for y in range(0,9): if c.at(MID+x,FOOT-y).a>.5 and c.at(MID+x,FOOT-y-1).a<.5 and c.chance(x,y,9)<.75: c.put(MID+x,FOOT-y,MOSS[2 if x<0 else 1])
	for y in 1: pass
func _maple_child() -> void:
	var tip:=Vector2i(_blade(MID,10,1.0,WOOD.slice(1,4)))
	for at: Vector2i in [Vector2i(0,0),Vector2i(-4,2),Vector2i(4,1),Vector2i(-3,-3),Vector2i(3,-3),Vector2i(0,-5),Vector2i(-6,5),Vector2i(6,5)]:
		for d: Vector2i in [Vector2i.ZERO,Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]: c.put(tip.x+at.x+d.x,tip.y+at.y+d.y,Color("e0603a") if d==Vector2i.ZERO or d.y<0 else Color("b03426"))

# --- Swamp -------------------------------------------------------------------------------------------------------
func _sedge() -> void:
	_grasses(10,17,10.0,SEDGE,61)
func _sedge_b() -> void:
	_grasses(8,14,12.0,SEDGE,67)
	for k in 3:
		var tip: Vector2=_blade(MID-4+k*4,16-k%2*2,(k-1)*3.0,SEDGE)
		c.box(int(tip.x),int(tip.y),2,4,WOOD[3])
		c.put(int(tip.x),int(tip.y),WOOD[5])
func _bloom(at: Vector2i,ramp: Array) -> void:
	c.box(at.x-1,at.y-3,2,3,ramp[2])
	c.box(at.x-3,at.y-1,2,2,ramp[1])
	c.box(at.x+1,at.y-1,2,2,ramp[1])
	c.put(at.x-3,at.y+1,ramp[0])
	c.put(at.x+2,at.y+1,ramp[0])
	c.put(at.x,at.y,GOLD[3])
func _iris() -> void:
	_grasses(7,12,6.0,SEDGE,71)
	var violet: Array=[Color("4a2c78"),Color("7c52b4"),Color("b892e4")]
	_bloom(Vector2i(_blade(MID-2,13,-2.0,SEDGE)),violet)
	_bloom(Vector2i(_blade(MID+3,16,1.5,SEDGE)),violet)
func _iris_b() -> void:
	_grasses(7,11,7.0,SEDGE,77)
	_bloom(Vector2i(_blade(MID+1,15,1.0,SEDGE)),GOLD.slice(1,4))
func _horsetail() -> void:
	for k in 5:
		var x: int=MID-6+k*3
		var high: int=9+int(c.chance(k,7,9)*9)
		for y in high: c.put(x,FOOT-y,SEDGE[1] if y%4==3 else SEDGE[3] if y%4==1 else SEDGE[2])
		c.box(x,FOOT-high-1,1,2,WOOD[4])
		if k%2: for y in range(3,high,4):
			c.put(x-1,FOOT-y,SEDGE[1])
			c.put(x+1,FOOT-y,SEDGE[1])
func _glow_caps() -> void:
	var pale: Array=[Color("2c6a78"),Color("4fb0ae"),Color("9df0d8"),Color("eafff4")]
	for cap: Array in [[-6,5,2],[-1,10,4],[5,7,3],[8,4,2]]:
		c.box(MID+cap[0],FOOT-cap[1]+2,1,cap[1]-1,pale[2])
		for y in cap[2]:
			for x in range(-y-1,y+2): c.put(MID+cap[0]+x,FOOT-cap[1]-cap[2]+y+2,c.tone(pale,.9-absf(x)*.16-y*.06,x,y,.2))
func _arrowhead() -> void:
	for leaf: Array in [[-5.0,10,-3.0],[0.0,14,0.5],[5.0,9,3.0]]:
		var tip:=Vector2i(_blade(MID+leaf[0],leaf[1],leaf[2],SEDGE))
		for y in 5: for x in range(-y/2-1,y/2+2): c.put(tip.x+x,tip.y-3+y,SEDGE[3] if x<0 else SEDGE[2])
		c.put(tip.x-2,tip.y+2,SEDGE[2])
		c.put(tip.x+2,tip.y+2,SEDGE[1])
func _snag() -> void:
	c.root(Vector2(MID-7,FOOT),-.5,16,2.6,WOOD.slice(0,4),.2,1)
	_grasses(4,6,10.0,SEDGE,79)

# --- Snow ---------------------------------------------------------------------------------------------------------
func _drift(from: int,to: int,high: float) -> void:
	for x in range(from,to):
		var u: float=(x-from+.5)/(to-from)*2.0-1.0
		var top: int=int(high*(1.0-u*u)+.5)
		for y in top: c.put(x,FOOT-y,SNOW[3 if y>=top-1 else 2 if u<.35 else 1])
func _snow_tuft() -> void:
	_grasses(7,10,9.0,DRY,81)
	_drift(MID-7,MID+7,2.6)
func _snow_tuft_b() -> void:
	_grasses(6,12,7.0,DRY,87)
	_drift(MID-5,MID+8,3.4)
func _berry(x: int,y: int) -> void:
	c.box(x,y,2,2,Color("c22a2a"))
	c.put(x,y,Color("ff7a5e"))
func _berries() -> void:
	c.root(Vector2(MID-2,FOOT),-1.9,13,1.6,WOOD.slice(1,5),.22,2)
	for at: Vector2i in [Vector2i(-6,-11),Vector2i(-3,-14),Vector2i(1,-12),Vector2i(3,-8),Vector2i(-7,-7),Vector2i(-1,-9)]: _berry(MID+at.x,FOOT+at.y)
	for at: Vector2i in [Vector2i(-6,-12),Vector2i(-3,-15),Vector2i(1,-13)]: c.box(MID+at.x,FOOT+at.y,2,1,SNOW[3])
	_drift(MID-7,MID+6,2.8)
func _berries_b() -> void:
	c.root(Vector2(MID+1,FOOT),-1.2,14,1.6,WOOD.slice(1,5),.22,2)
	for at: Vector2i in [Vector2i(3,-11),Vector2i(6,-13),Vector2i(8,-9),Vector2i(1,-7),Vector2i(4,-7)]: _berry(MID+at.x,FOOT+at.y)
	_drift(MID-5,MID+9,2.4)
func _snow_heap() -> void:
	_drift(MID-11,MID+5,4.6)
	_drift(MID-2,MID+12,3.4)
func _fir_child() -> void:
	for tier in 4:
		var wide: int=2+tier*2
		for y in 4:
			for x in range(-wide*(y+1)/4,wide*(y+1)/4+1): c.put(MID+x,FOOT-15+tier*3+y,c.tone(PINE,.62-float(x)/wide*.3-y*.06,x,y+tier,.35))
			for x in range(-wide*(y+1)/4,wide*(y+1)/4): if y<1+tier%2 and c.chance(x,tier,9)<.8: c.put(MID+x,FOOT-15+tier*3+y,SNOW[3 if x<1 else 2])
	c.box(MID,FOOT-2,1,2,WOOD[2])
	_drift(MID-6,MID+7,2.0)
func _twig() -> void:
	c.root(Vector2(MID,FOOT),-1.57,13,1.4,WOOD.slice(1,5),.25,2)
	_drift(MID-5,MID+6,2.2)
func _snow_stone() -> void:
	c.stone(Vector2(MID,FOOT-2),7.0,5.0,[Color("35405a"),Color("4c5a76"),Color("6a7a94"),Color("8c9cb2")])
	for x in range(-7,8):
		for y in range(0,9): if c.at(MID+x,FOOT-y).a>.5 and c.at(MID+x,FOOT-y-1).a<.5:
			c.put(MID+x,FOOT-y,SNOW[3])
			c.put(MID+x,FOOT-y+1,SNOW[2])

# --- The castle -----------------------------------------------------------------------------------------------------
func _shaft(x: int,high: int,lean: float) -> void:
	for y in high:
		var at: int=int(x+lean*y/high)
		c.put(at,FOOT-y,WOOD[4] if y%5 else WOOD[3])
		if y>high-6 and y%2: for side in [-1,1]: c.put(at+side,FOOT-y+1,PAPER[2 if side<0 else 1])
func _arrow() -> void: _shaft(MID,14,4.0)
func _arrows() -> void:
	_shaft(MID-4,13,-4.0)
	_shaft(MID+1,16,2.0)
	_shaft(MID+5,11,5.0)
func _broken_spear() -> void:
	for y in 15: c.box(int(MID-3+y*.35),FOOT-y,2,1,WOOD[3+y%2])
	c.put(MID+3,FOOT-15,WOOD[5])
	c.put(MID+2,FOOT-16,WOOD[5])
	for y in 5: c.put(MID+2+y%2,FOOT-11+y,Color("a82a24"))
	c.line(Vector2(MID+4,FOOT),Vector2(MID+11,FOOT-1),IRON[4])
	c.line(Vector2(MID+4,FOOT-1),Vector2(MID+9,FOOT-2),IRON[3])
func _shards() -> void:
	for piece: Array in [[-10,4,2],[-5,6,4],[1,4,3],[6,6,2],[-1,3,5]]:
		for y in piece[2]: for x in piece[1]-y/2: c.put(MID+piece[0]+x+y/3,FOOT-y,TILE[4] if y==piece[2]-1 else TILE[3] if x<2 else TILE[2])
func _burnt_tuft() -> void:
	_grasses(8,9,10.0,SOOT,91)
	for k in 3: c.put(MID-4+k*4,FOOT-4-k%2*2,FIRE[2])
func _burnt_tuft_b() -> void:
	_grasses(6,11,8.0,SOOT,97)
	for k in 3: c.put(MID-3+k*3,FOOT-6+k%2*3,FIRE[2 if k else 3])
func _helmet() -> void:
	for y in 7:
		var half: float=6.0*sqrt(1.0-pow(y/7.5,2.0))
		for x in range(int(-half),int(half)+1): c.put(MID+x,FOOT-2-y,c.tone(IRON,.58-x/half*.34,x,y,.3))
	for k in 3: c.line(Vector2(MID-8-k,FOOT-2+k-1),Vector2(MID+8+k,FOOT-2+k-1),RED[2] if k%2 else IRON[1])
	for side in [-1,1]: for k in 6: c.put(MID+side*(2+k),FOOT-8-k,GOLD[3 if side<0 else 2])
func _mon_tile() -> void:
	c.disc(Vector2(MID-3,FOOT-5),5.6,TILE[2])
	c.disc(Vector2(MID-3,FOOT-5),4.4,TILE[3])
	for k in 3: c.disc(Vector2(MID-3,FOOT-5)+Vector2.from_angle(-PI/2+k*TAU/3.0)*2.3,1.3,TILE[4])
	for piece: Array in [[4,5,3],[8,3,2]]: for y in piece[2]: for x in piece[1]-y/2: c.put(MID+piece[0]+x,FOOT-y,TILE[4] if y==piece[2]-1 else TILE[2])

# --- The morning after ------------------------------------------------------------------------------------------------
func _sprout() -> void:
	_blade(MID,7,0.0,GRASS)
	for side in [-1,1]: for k in 5: c.put(MID+side*(k+1),FOOT-6-int(sin(k/4.0*PI)*2.0),GRASS[3 if side<0 else 2])
func _sprout_b() -> void:
	for at: int in [-5,1,6]:
		_blade(MID+at,5+absi(at)%3,0.0,GRASS)
		for side in [-1,1]: for k in 3: c.put(MID+at+side*(k+1),FOOT-4-absi(at)%3-k%2,GRASS[3 if side<0 else 2])
func _poppy() -> void:
	_grasses(5,6,7.0,GRASS,99)
	for stem: Array in [[-3.0,10,-1.0],[3.0,13,1.5]]:
		var tip:=Vector2i(_blade(MID+stem[0],stem[1],stem[2],GRASS))
		c.box(tip.x-2,tip.y-2,5,3,BLOOM[2])
		c.box(tip.x-2,tip.y,5,1,BLOOM[1])
		c.put(tip.x,tip.y-1,DARK)
