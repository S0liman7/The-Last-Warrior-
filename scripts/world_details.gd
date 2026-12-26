extends Node2D
## World-space scenery behind the actors: torii, stone lanterns, bamboo, bells, temple halls,
## stilt houses, lantern strings, pines, prayer flags, burning houses and more, placed by each
## room's "decor" list, plus water with ripples and lantern reflections. Whatever is loose moves
## with the room's wind (`Room.air_at`). No collision, no damage.
var data: Dictionary
var seed_value: int=0
var age: float=0
var p: Dictionary
## Whatever sways is redrawn as one batch per item instead of dozens of single shapes.
var batch:=DrawBatch.new(self)

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	age+=delta
	queue_redraw()

## The wind at a point of the scenery (px/s, negative blows to the left).
func _air(at: Vector2) -> float:
	var room=get_parent()
	return room.air_at(at) if room!=null and room.has_method("air_at") else 0.0

func _hash(i: int) -> float:
	return fposmod(sin(float(i*37+seed_value)*12.9898)*43758.5453,1.0)

func _draw() -> void:
	if data.is_empty(): return
	p=RoninWorld.region(data.region)
	_light_shafts()
	for item in data.get("decor",[]):
		_decor(item[0],item[1])
		batch.draw(get_canvas_item())
	if data.has("water_y"): _water(float(data.water_y))
	var main=get_parent().get_parent()
	var ending=main.get("ending_clock") if is_instance_valid(main) else null
	if ending is float and ending>=2:
		for i in 14:
			var x: float=fposmod(age*120+i*230,data.size.x)
			var y: float=200+(i%3)*70+sin(age+i)*8
			draw_rect(Rect2(x,y,3,2),Color("ffc6d9"))

func _decor(kind: String,at: Vector2) -> void:
	var dark: Color=p.dark
	match kind:
		"torii":
			var red:=Color("b8392c")
			draw_rect(Rect2(at+Vector2(-46,-120),Vector2(9,120)),red)
			draw_rect(Rect2(at+Vector2(37,-120),Vector2(9,120)),red)
			draw_rect(Rect2(at+Vector2(-60,-128),Vector2(120,9)),dark)
			draw_colored_polygon(PackedVector2Array([at+Vector2(-66,-128),at+Vector2(66,-128),at+Vector2(58,-136),at+Vector2(-58,-136)]),dark)
			draw_rect(Rect2(at+Vector2(-50,-104),Vector2(100,7)),red)
			draw_rect(Rect2(at+Vector2(-6,-118),Vector2(12,14)),Color("e9dfc6"))
			draw_rect(Rect2(at+Vector2(-49,-6),Vector2(15,6)),dark)
			draw_rect(Rect2(at+Vector2(34,-6),Vector2(15,6)),dark)
		"stone_lantern":
			var stone:=Color("7d7a82")
			draw_rect(Rect2(at+Vector2(-14,-8),Vector2(28,8)),stone.darkened(.2))
			draw_rect(Rect2(at+Vector2(-5,-40),Vector2(10,32)),stone)
			draw_rect(Rect2(at+Vector2(-13,-58),Vector2(26,18)),stone)
			draw_rect(Rect2(at+Vector2(-7,-54),Vector2(14,10)),Color("ffcf7a",.6+.2*sin(age*3+at.x)))
			draw_colored_polygon(PackedVector2Array([at+Vector2(-20,-58),at+Vector2(20,-58),at+Vector2(8,-70),at+Vector2(-8,-70)]),stone.darkened(.1))
			draw_rect(Rect2(at+Vector2(-2,-76),Vector2(4,6)),stone.darkened(.1))
			draw_circle(at+Vector2(0,-49),22,Color("ffcf7a",.07))
		"bamboo":
			for k in 5:
				var x: float=at.x-40+k*20+_hash(int(at.x)+k)*8
				var top: float=at.y-260-_hash(int(at.x)+k*3)*160
				var green: Color=p.mid.lightened(.05) if k%2 else p.mid
				# The whole stalk gives a little: its foot stands still, its tip moves the most.
				var bend: float=_air(Vector2(x,top))*.2*(1.0+_hash(k+9))+sin(age*.9+x)*2.0
				batch.strip(PackedVector2Array([Vector2(x+bend,top),Vector2(x,at.y)]),PackedVector2Array([Vector2(x+8+bend,top),Vector2(x+8,at.y)]),green)
				batch.strip(PackedVector2Array([Vector2(x+bend,top),Vector2(x,at.y)]),PackedVector2Array([Vector2(x+2+bend,top),Vector2(x+2,at.y)]),green.lightened(.15))
				var y: float=top+30
				while y<at.y-10:
					batch.rect(Rect2(x-1+bend*(at.y-y)/(at.y-top),y,10,2),green.darkened(.3))
					y+=44
				for leaf in 4:
					var base:=Vector2(x+4+bend*(1.0-(20+leaf*36)/(at.y-top)),top+20+leaf*36)
					var sway: float=sin(age*1.2+x)*2+clampf(bend*.5,-14.0,14.0)
					batch.poly(PackedVector2Array([base,base+Vector2(-18+sway,6),base+Vector2(-16+sway,9)]),green.lightened(.1))
		"cart":
			var wood:=Color("6b4a2a")
			draw_rect(Rect2(at+Vector2(-40,-34),Vector2(80,16)),wood)
			draw_rect(Rect2(at+Vector2(-40,-34),Vector2(80,3)),wood.lightened(.2))
			draw_circle(at+Vector2(-24,-14),13,wood.darkened(.35))
			draw_circle(at+Vector2(-24,-14),9,wood.darkened(.1))
			draw_rect(Rect2(at+Vector2(30,-40),Vector2(40,4)),wood)
			draw_rect(Rect2(at+Vector2(-30,-50),Vector2(30,16)),Color("8f7a52"))
		"jizo":
			var stone:=Color("8b8e95")
			draw_rect(Rect2(at+Vector2(-12,-8),Vector2(24,8)),stone.darkened(.25))
			draw_rect(Rect2(at+Vector2(-9,-34),Vector2(18,26)),stone)
			draw_circle(at+Vector2(0,-40),8,stone)
			draw_rect(Rect2(at+Vector2(-10,-30),Vector2(20,7)),Color("c4392e"))
			if data.region==3: draw_rect(Rect2(at+Vector2(-9,-48),Vector2(18,4)),Color("ffffff"))
		"moon_shrine":
			draw_rect(Rect2(at+Vector2(-60,-10),Vector2(120,10)),Color("6e7077"))
			draw_rect(Rect2(at+Vector2(-40,-70),Vector2(80,60)),Color("3a3640"))
			draw_colored_polygon(PackedVector2Array([at+Vector2(-56,-70),at+Vector2(56,-70),at+Vector2(36,-92),at+Vector2(-36,-92)]),Color("24212a"))
			draw_circle(at+Vector2(0,-40),14,Color("e8ecff",.5+.2*sin(age)))
		"banner":
			var pole:=Color("3a2a22")
			draw_rect(Rect2(at+Vector2(-2,-170),Vector2(4,170)),pole)
			draw_rect(Rect2(at+Vector2(-2,-170),Vector2(36,4)),pole)
			var cloth: Color=Color("7a1c18") if data.region==4 else Color("e9dfc6")
			_hanging_cloth(at+Vector2(2,-166),30,106,cloth,Color("e0b44a") if data.region==4 else Color("b8392c"))
		"weapon_rack":
			var wood:=Color("5a3e26")
			draw_rect(Rect2(at+Vector2(-50,-70),Vector2(100,6)),wood)
			draw_rect(Rect2(at+Vector2(-50,-40),Vector2(100,6)),wood)
			draw_rect(Rect2(at+Vector2(-50,-74),Vector2(6,74)),wood)
			draw_rect(Rect2(at+Vector2(44,-74),Vector2(6,74)),wood)
			for k in 4:
				draw_rect(Rect2(at+Vector2(-38+k*24,-100),Vector2(3,96)),Color("b9a37a"))
		"pine":
			var trunk: Color=p.dark.lightened(.15)
			draw_rect(Rect2(at+Vector2(-5,-140),Vector2(10,140)),trunk)
			var blow: float=_air(at+Vector2(0,-140))
			for tier in 4:
				var w: float=110-tier*20
				var y: float=at.y-70-tier*38
				# Boughs give way to the wind and spring back; the crown moves more than the skirt.
				var x: float=at.x+(tier+1)*(blow*.014+sin(age*(1.3+absf(blow)*.03)+tier)*(.3+absf(blow)*.006))
				batch.strip(PackedVector2Array([Vector2(x-w*.32,y-22),Vector2(x-w*.5,y)]),PackedVector2Array([Vector2(x+w*.32,y-22),Vector2(x+w*.5,y)]),p.near.lightened(.12))
				if data.region==3: batch.rect(Rect2(x-w*.32,y-24,w*.64,5),Color("f3f7fb"))
		"shrine_hall":
			var wall:=Color("4a3a40")
			draw_rect(Rect2(at+Vector2(-150,-150),Vector2(300,150)),wall)
			for k in 5: draw_rect(Rect2(at+Vector2(-130+k*56,-120),Vector2(40,100)),Color("e9dfc6",.85))
			draw_colored_polygon(PackedVector2Array([at+Vector2(-200,-150),at+Vector2(200,-150),at+Vector2(170,-172),at+Vector2(110,-196),at+Vector2(-110,-196),at+Vector2(-170,-172)]),Color("2a2230"))
			draw_rect(Rect2(at+Vector2(-160,-6),Vector2(320,6)),Color("6e6a72"))
		"bell":
			var swing: float=sin(age*1.1+at.x)*.12
			var hang:=at+Vector2(0,-40)
			draw_rect(Rect2(at+Vector2(-60,-46),Vector2(120,6)),Color("3a2a22"))
			draw_set_transform(hang,swing)
			draw_rect(Rect2(-2,0,4,12),Color("3a2a22"))
			draw_colored_polygon(PackedVector2Array([Vector2(-20,12),Vector2(20,12),Vector2(26,70),Vector2(-26,70)]),Color("6b5a3a"))
			draw_rect(Rect2(-26,64,52,6),Color("8f7a52"))
			for k in 3: draw_rect(Rect2(-16+k*13,22,6,6),Color("8f7a52"))
			draw_set_transform(Vector2.ZERO)
		"reeds":
			var blow: float=_air(at)
			for k in 9:
				var x: float=at.x-40+k*10
				var h: float=40+_hash(int(at.x)+k)*50
				var sway: float=sin(age*1.4+k)*3+clampf(blow*.003,-.6,.6)*h
				batch.poly(PackedVector2Array([Vector2(x,at.y),Vector2(x+3,at.y),Vector2(x+2+sway,at.y-h)]),Color("4c5b3a"))
				batch.rect(Rect2(x+sway,at.y-h-6,3,8),Color("8a6a3c"))
		"stilt_house":
			var wood:=Color("4a3828")
			for leg in 4: draw_rect(Rect2(at.x-70+leg*46,at.y-60,5,160),wood.darkened(.3))
			draw_rect(Rect2(at+Vector2(-90,-150),Vector2(180,90)),wood)
			draw_rect(Rect2(at+Vector2(-30,-130),Vector2(44,36)),Color("ffb347",.55+.15*sin(age*2+at.x)))
			draw_colored_polygon(PackedVector2Array([at+Vector2(-112,-150),at+Vector2(112,-150),at+Vector2(70,-196),at+Vector2(-70,-196)]),Color("2b2a23"))
		"lantern_post":
			draw_rect(Rect2(at+Vector2(-3,-110),Vector2(6,110)),Color("3a2a1a"))
			draw_rect(Rect2(at+Vector2(-3,-110),Vector2(26,4)),Color("3a2a1a"))
			_paper_lantern(at+Vector2(20,-88))
		"lantern_string":
			var span: float=420.0
			var points:=PackedVector2Array()
			for k in 11:
				var t: float=k/10.0
				points.append(at+Vector2(-span*.5+span*t,sin(t*PI)*40))
			draw_polyline(points,Color("3a2a1a"),2)
			for k in range(1,10,2):
				_paper_lantern(points[k]+Vector2(0,14))
		"snow_rock":
			draw_colored_polygon(PackedVector2Array([at+Vector2(-50,0),at+Vector2(-36,-34),at+Vector2(10,-46),at+Vector2(44,-22),at+Vector2(52,0)]),Color("5a6474"))
			draw_colored_polygon(PackedVector2Array([at+Vector2(-36,-34),at+Vector2(10,-46),at+Vector2(44,-22),at+Vector2(20,-28),at+Vector2(-10,-30)]),Color("f3f7fb"))
		"prayer_flags":
			var span: float=360.0
			var colours: Array[Color]=[Color("3a6fb8"),Color("f3f7fb"),Color("c4392e"),Color("4f9a4a"),Color("e0b44a")]
			var blow: float=_air(at)
			var line:=PackedVector2Array()
			for k in 13: line.append(at+Vector2(-span*.5+span*k/12.0+blow*.04*sin(k*PI/12.0),sin(k*PI/12.0)*30))
			draw_polyline(line,Color("3a3a44"),1)
			for k in 12:
				# Each flag hangs from the string and streams out with the wind.
				var angle: float=clampf(blow/120.0,-1.0,1.0)+sin(age*(3.0+absf(blow)*.07)+k*1.3)*.2
				var down:=Vector2(sin(angle),cos(angle))*(16.0+sin(age*7+k)*1.5)
				var from: Vector2=line[k].lerp(line[k+1],.3)
				var to: Vector2=line[k].lerp(line[k+1],.75)
				batch.strip(PackedVector2Array([from,from+down]),PackedVector2Array([to,to+down]),colours[k%5])
		"icicles":
			for k in 12:
				var x: float=at.x-90+k*15
				var h: float=10+_hash(int(at.x)+k)*28
				draw_colored_polygon(PackedVector2Array([Vector2(x,at.y+10),Vector2(x+8,at.y+10),Vector2(x+4,at.y+10+h)]),Color("cfe9fb"))
		"castle_wall":
			var stone:=Color("3b3131")
			draw_rect(Rect2(at+Vector2(-180,-200),Vector2(360,200)),stone)
			for row in 6:
				for col in 8:
					draw_rect(Rect2(at+Vector2(-180+col*45+(22 if row%2 else 0),-200+row*34),Vector2(1,34)),stone.darkened(.3))
				draw_rect(Rect2(at+Vector2(-180,-200+row*34),Vector2(360,1)),stone.darkened(.3))
			draw_colored_polygon(PackedVector2Array([at+Vector2(-200,-200),at+Vector2(200,-200),at+Vector2(170,-222),at+Vector2(-170,-222)]),Color("1f1414"))
		"burning_house":
			var wood:=Color("2c1d18")
			draw_rect(Rect2(at+Vector2(-100,-140),Vector2(200,140)),wood)
			draw_colored_polygon(PackedVector2Array([at+Vector2(-126,-140),at+Vector2(126,-140),at+Vector2(80,-186),at+Vector2(-80,-186)]),Color("1a100c"))
			for k in 5:
				var h: float=40+18*sin(age*6+k*1.4)
				var x: float=at.x-80+k*40
				draw_colored_polygon(PackedVector2Array([Vector2(x-16,at.y-176),Vector2(x,at.y-176-h),Vector2(x+16,at.y-176)]),Color("ff6b1b",.85))
				draw_colored_polygon(PackedVector2Array([Vector2(x-8,at.y-176),Vector2(x,at.y-176-h*.6),Vector2(x+8,at.y-176)]),Color("ffd27a"))
			draw_rect(Rect2(at+Vector2(-30,-100),Vector2(60,50)),Color("ff8b3e",.5+.3*sin(age*5)))
		"beams":
			var wood:=Color("2a1a14")
			draw_rect(Rect2(at+Vector2(-220,-320),Vector2(14,320)),wood)
			draw_rect(Rect2(at+Vector2(206,-320),Vector2(14,320)),wood)
			draw_rect(Rect2(at+Vector2(-240,-330),Vector2(480,14)),wood)
			draw_line(at+Vector2(-206,-300),at+Vector2(60,-200),wood,8)
			for k in 3:
				var glow: float=.5+.5*sin(age*4+k)
				draw_rect(Rect2(at+Vector2(-150+k*110,-240),Vector2(60,8)),Color("ff8b3e",.25+.3*glow))
		"cherry_tree":
			var bark:=Color("3a2a2a")
			draw_rect(Rect2(at+Vector2(-10,-150),Vector2(20,150)),bark)
			draw_line(at+Vector2(0,-120),at+Vector2(-70,-190),bark,10)
			draw_line(at+Vector2(0,-130),at+Vector2(80,-200),bark,9)
			var blow: float=_air(at)
			for k in 26:
				var c:=at+Vector2(-120+_hash(k)*240,-280+_hash(k+40)*130)
				c.x+=blow*.08*_hash(k+3)+sin(age*1.1+k)*1.5
				draw_circle(c,18+_hash(k+7)*14,Color("f3b6c8") if k%3 else Color("ffd6e2"))
			# The letter rests at the roots once delivered.
			draw_rect(Rect2(at+Vector2(-40,-8),Vector2(80,8)),Color("6e6a72"))
		_:
			_extra_decor(kind,at)

## A banner hung from its bar: the wind carries the loose end furthest and ripples run down it.
func _hanging_cloth(corner: Vector2,width: float,length: float,cloth: Color,crest: Color) -> void:
	var push: float=clampf(_air(corner)/150.0,-1.3,1.3)
	var before:=corner
	var crest_at:=corner
	for k in range(1,11):
		var t: float=k/10.0
		var beat: float=age*(2.2+absf(push)*7.0)-t*4.5+corner.x
		var next: Vector2=corner+Vector2(push*52.0*t*t+sin(beat)*(1.5+absf(push)*5.0)*t,length*t-absf(push)*24.0*t*t)
		# Folds turned away from the light are darker.
		batch.strip(PackedVector2Array([before,next]),PackedVector2Array([before+Vector2(width,0),next+Vector2(width,0)]),cloth.darkened(.07+.07*cos(beat)))
		if k==3: crest_at=next
		before=next
	batch.rect(Rect2(crest_at+Vector2(width*.5-5,-5),Vector2(10,10)),crest)

func _light_shafts() -> void:
	# Slanting shafts of light: sun through the bamboo and temple air, lamplight through halls.
	var interior: bool=data.get("view","open")=="interior"
	if not interior and int(data.region) not in [0,1]: return
	var colour: Color=Color("fff4c2") if interior or data.region==1 else Color("eaffc8")
	var floor_y: float=float(data.get("exit_left_y",640.0))+40
	var count: int=int(data.size.x/700.0)+1
	for i in count:
		var x: float=260+i*700+_hash(i+90)*220
		var lean: float=180.0 if not interior else 90.0
		var width: float=60+_hash(i+40)*50
		var glow: float=.045+.025*sin(age*.5+i*1.9)
		draw_colored_polygon(PackedVector2Array([Vector2(x,-60),Vector2(x+width,-60),Vector2(x+width+lean,floor_y),Vector2(x+lean,floor_y)]),Color(colour,glow))
		draw_colored_polygon(PackedVector2Array([Vector2(x+width*.3,-60),Vector2(x+width*.6,-60),Vector2(x+width*.6+lean,floor_y),Vector2(x+width*.3+lean,floor_y)]),Color(colour,glow*.8))

func _extra_decor(kind: String,at: Vector2) -> void:
	# Props added with the side areas (they also dress the main road).
	match kind:
		"web":
			var r: float=46.0
			for k in 8: draw_line(at,at+Vector2.from_angle(k*TAU/8)*r,Color(1,1,1,.28),1)
			for ring in range(1,5):
				var pts:=PackedVector2Array()
				for k in 9: pts.append(at+Vector2.from_angle(k*TAU/8)*r*ring/4.0)
				draw_polyline(pts,Color(1,1,1,.2),1)
		"cocoon":
			draw_line(at+Vector2(0,-220),at+Vector2(0,-14),Color(1,1,1,.35),1)
			var sway: float=sin(age*.9+at.x)*2+_air(at)*.05
			draw_colored_polygon(PackedVector2Array([at+Vector2(sway,-16),at+Vector2(9+sway,-4),at+Vector2(7+sway,14),at+Vector2(sway,22),at+Vector2(-7+sway,14),at+Vector2(-9+sway,-4)]),Color("e6e2d6"))
			for k in 3: draw_line(at+Vector2(-7+sway,-2+k*7),at+Vector2(7+sway,1+k*7),Color("b8b2a2"),1)
		"mushrooms":
			for k in 5:
				var x: float=at.x-24+k*11
				var h: float=6+_hash(int(at.x)+k)*8
				draw_rect(Rect2(x,at.y-h,3,h),Color("e8dcc0"))
				draw_rect(Rect2(x-4,at.y-h-4,11,4),Color("b8392c") if k%2 else Color("d8a24a"))
				draw_rect(Rect2(x-1,at.y-h-3,2,1),Color(1,1,1,.8))
		"ema_rack":
			var wood:=Color("5a3e26")
			draw_rect(Rect2(at+Vector2(-50,-80),Vector2(6,80)),wood)
			draw_rect(Rect2(at+Vector2(44,-80),Vector2(6,80)),wood)
			draw_rect(Rect2(at+Vector2(-56,-84),Vector2(112,6)),wood.darkened(.2))
			for row in 2:
				for k in 6:
					var swing: float=sin(age*1.6+k+row)*1.5+_air(at)*.05
					var tag:=at+Vector2(-42+k*15+swing,-72+row*26)
					draw_colored_polygon(PackedVector2Array([tag,tag+Vector2(12,0),tag+Vector2(12,12),tag+Vector2(6,16),tag+Vector2(0,12)]),Color("d8b98a"))
					draw_rect(Rect2(tag+Vector2(3,4),Vector2(6,2)),Color("b8392c"))
		"offering_box":
			var wood:=Color("4a3424")
			draw_rect(Rect2(at+Vector2(-30,-36),Vector2(60,36)),wood)
			for k in 5: draw_rect(Rect2(at+Vector2(-26+k*12,-36),Vector2(6,6)),Color("2a1a10"))
			draw_rect(Rect2(at+Vector2(-34,-40),Vector2(68,5)),wood.lightened(.15))
			draw_line(at+Vector2(0,-180),at+Vector2(0,-70),Color("c9a46a"),3)
			draw_circle(at+Vector2(0,-66),8,Color("c9a46a"))
			draw_rect(Rect2(at+Vector2(-2,-60),Vector2(4,14)),Color("e9dfc6"))
		"lily_pads":
			for k in 5:
				var c:=at+Vector2(-60+k*30+_hash(int(at.x)+k)*10,-2+sin(age*.8+k)*1)
				draw_colored_polygon(PackedVector2Array([c+Vector2(-11,0),c+Vector2(0,-4),c+Vector2(11,0),c+Vector2(0,4)]),Color("3d6a3a"))
				if k==2: draw_circle(c+Vector2(0,-4),3,Color("f2a8c0"))
		"boat":
			var bob: float=sin(age*1.2+at.x)*2
			var hull:=Color("5a3e26")
			draw_colored_polygon(PackedVector2Array([at+Vector2(-60,-14+bob),at+Vector2(60,-14+bob),at+Vector2(46,2+bob),at+Vector2(-46,2+bob)]),hull)
			draw_rect(Rect2(at+Vector2(-56,-16+bob),Vector2(112,3)),hull.lightened(.2))
			draw_line(at+Vector2(30,-14+bob),at+Vector2(52,-70+bob),Color("8a6a3c"),2)
		"fishing_net":
			draw_rect(Rect2(at+Vector2(-56,-100),Vector2(4,100)),Color("4a3424"))
			draw_rect(Rect2(at+Vector2(52,-100),Vector2(4,100)),Color("4a3424"))
			for k in 7: draw_line(at+Vector2(-52+k*17,-96),at+Vector2(-52+k*17,-30-absf(k-3)*4),Color("c9b48a",.6),1)
			for row in 5: draw_line(at+Vector2(-52,-90+row*13),at+Vector2(52,-90+row*13),Color("c9b48a",.5),1)
		"frozen_falls":
			for k in 6:
				var x: float=at.x-50+k*18
				var top: float=at.y-300-_hash(int(at.x)+k)*80
				draw_rect(Rect2(x,top,14,at.y-top),Color(.72,.88,1,.55))
				draw_rect(Rect2(x+3,top,3,at.y-top),Color(1,1,1,.55))
			draw_colored_polygon(PackedVector2Array([at+Vector2(-70,0),at+Vector2(-40,-26),at+Vector2(40,-30),at+Vector2(70,0)]),Color(.85,.95,1,.8))
		"barrels":
			# Two sake barrels with a third stacked on top.
			for offset in [Vector2(-18,0),Vector2(18,0),Vector2(0,-36)]:
				var c: Vector2=at+offset
				draw_rect(Rect2(c+Vector2(-16,-36),Vector2(32,36)),Color("8a5a36"))
				draw_rect(Rect2(c+Vector2(-16,-30),Vector2(32,3)),Color("3a2a1a"))
				draw_rect(Rect2(c+Vector2(-16,-9),Vector2(32,3)),Color("3a2a1a"))
				draw_rect(Rect2(c+Vector2(-8,-24),Vector2(16,10)),Color("e9dfc6"))
		"crates":
			for k in 3:
				var c:=at+Vector2(-40+k*40,0)
				if k==2: c=at+Vector2(-20,-40)
				draw_rect(Rect2(c+Vector2(-20,-40),Vector2(40,40)),Color("6b4a2a"))
				draw_rect(Rect2(c+Vector2(-20,-40),Vector2(40,40)),Color("3a2a1a"),false,2)
				draw_line(c+Vector2(-20,-40),c+Vector2(20,0),Color("3a2a1a"),2)
		"anvil":
			draw_rect(Rect2(at+Vector2(-12,-30),Vector2(24,30)),Color("3a3640"))
			draw_colored_polygon(PackedVector2Array([at+Vector2(-34,-46),at+Vector2(30,-46),at+Vector2(40,-38),at+Vector2(-26,-34)]),Color("4a4650"))
			draw_rect(Rect2(at+Vector2(-12,-52),Vector2(20,6)),Color(1,.55+.2*sin(age*3),.2))
			draw_line(at+Vector2(26,-48),at+Vector2(44,-80),Color("6b4a2a"),3)
			draw_rect(Rect2(at+Vector2(36,-90),Vector2(18,10)),Color("3a3640"))
		"fallen_banner":
			draw_line(at+Vector2(-70,-4),at+Vector2(60,-20),Color("3a2a22"),4)
			draw_colored_polygon(PackedVector2Array([at+Vector2(-10,-12),at+Vector2(40,-18),at+Vector2(46,2),at+Vector2(30,0),at+Vector2(-6,2)]),Color("7a1c18"))
			draw_rect(Rect2(at+Vector2(10,-10),Vector2(8,6)),Color("e0b44a"))

func _paper_lantern(at: Vector2) -> void:
	var pulse: float=.6+.25*sin(age*2.6+at.x*.05)
	at.x+=sin(age*1.5+at.x)*1.2+_air(at)*.07
	draw_circle(at,20,Color(1,.7,.3,.07*pulse+.03))
	draw_rect(Rect2(at+Vector2(-8,-10),Vector2(16,20)),Color("d8462f"))
	draw_rect(Rect2(at+Vector2(-5,-10),Vector2(10,20)),Color("ffb15a",pulse))
	draw_rect(Rect2(at+Vector2(-6,-12),Vector2(12,3)),Color("2b1a12"))
	draw_rect(Rect2(at+Vector2(-6,9),Vector2(12,3)),Color("2b1a12"))

func _water(level: float) -> void:
	var width: float=data.size.x
	var deep: Color=Color("10213a") if data.region==2 else Color("1d3a4e")
	draw_rect(Rect2(0,level,width,data.size.y-level),deep)
	draw_rect(Rect2(0,level,width,2),Color(p.fog,.8))
	for i in range(int(width/60.0)):
		var x: float=i*60+sin(age*.8+i)*10
		var y: float=level+10+(i%4)*18
		draw_rect(Rect2(x,y,26,1),Color(p.fog,.35))
	# Lanterns and lit windows are mirrored as wavering streaks under the surface.
	for item in data.get("decor",[]):
		if item[0] in ["lantern_post","lantern_string","stilt_house","stone_lantern"]:
			var x: float=item[1].x+(20 if item[0]=="lantern_post" else 0)
			for k in 6:
				var wobble: float=sin(age*3+k+x)*3
				draw_rect(Rect2(x-6+wobble,level+6+k*9,12-k,3),Color("ffb347",.35-k*.05))
	for spec in data.get("moving",[]):
		if spec.size()>5 and spec[5]=="lantern":
			var x: float=(spec[0].x+spec[1].x)*.5+spec[2].x*.5
			for k in 5:
				var wobble: float=sin(age*3+k+x)*3
				draw_rect(Rect2(x-8+wobble,level+6+k*10,16-k*2,3),Color("ff8b3e",.3-k*.05))
