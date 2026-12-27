extends StaticBody2D
## One exact collider, drawn as its region's ground in a pixel style: earth and bamboo poles,
## temple stone and lacquered beams, swamp mud and boardwalks, snow-capped rock and ice, or
## scorched castle stone. Icy stretches get a glassy overlay (the room makes them slippery).
@export var dimensions:=Vector2(200,30)
@export var region: int=0
var decoration_seed: int=1
var icy: bool=false
## Inside a building (the dojo, the keep): drawn as a wooden floor instead of open ground.
var interior: bool=false
## Ice rectangles in room space that lie on this platform's top.
var ice_spans: Array=[]
## The room's grass shader; blades are drawn on their own node so that only they bend.
var grass_material: ShaderMaterial

func _ready() -> void:
	collision_layer=1
	collision_mask=0
	var collider:=CollisionShape2D.new()
	var shape:=RectangleShape2D.new()
	shape.size=dimensions
	collider.position=dimensions/2
	collider.shape=shape
	add_child(collider)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	if region in [0,2] and dimensions.y>=55 and not (interior and dimensions.x>=120) and not _palisade():
		var blades:=Node2D.new()
		blades.name="Grass"
		blades.material=grass_material
		add_child(blades)
		blades.draw.connect(_draw_grass.bind(blades))

func _hash(i: int) -> float:
	return fposmod(sin(float(i*131+decoration_seed)*12.9898)*43758.5453,1.0)

## A tall, narrow wall in the forest is a palisade of bamboo poles, not a pillar of earth.
func _palisade() -> bool:
	return region==0 and dimensions.x<50 and dimensions.y>=100

func _draw_palisade(p: Dictionary) -> void:
	var w: float=dimensions.x
	var h: float=dimensions.y
	draw_rect(Rect2(0,4,w,h-6),p.top.darkened(.55))
	var poles: int=int(w/8.0)
	var wide: float=w/poles
	for k in poles:
		var x: float=k*wide
		var top: float=[0.0,5.0,2.0,7.0][k%4]
		var pole: Color=p.trim.darkened(.08*(k%2))
		draw_rect(Rect2(x,top,wide-1,h-top-[0.0,4.0,1.0,5.0][k%4]),pole)
		draw_rect(Rect2(x,top,2,h-top-4),p.edge.darkened(.05))
		draw_rect(Rect2(x+wide-3,top,2,h-top-4),p.top)
		for y in range(16+k*9,int(h)-8,34): draw_rect(Rect2(x,y,wide-1,2),p.top.darkened(.4))
	for y in [14.0,h*.5,h-22.0]:
		draw_rect(Rect2(-2,y,w+4,6),Color("c9a46a"))
		draw_rect(Rect2(-2,y+2,w+4,1),Color("8a6a3c"))
		draw_rect(Rect2(-2,y+5,w+4,1),Color("8a6a3c"))

func _draw() -> void:
	var p: Dictionary=RoninWorld.region(region)
	if _palisade(): _draw_palisade(p)
	elif dimensions.y<55: _draw_thin(p)
	else: _draw_block(p)
	for span: Rect2 in ice_spans:
		var from: float=maxf(0.0,span.position.x-position.x)
		var to: float=minf(dimensions.x,span.end.x-position.x)
		if to<=from: continue
		draw_rect(Rect2(from,0,to-from,7),Color("bfe6f7"))
		draw_rect(Rect2(from,0,to-from,2),Color("ffffff"))
		for x in range(int(from)+6,int(to)-6,28):
			draw_rect(Rect2(x,3,8,1),Color("ffffff",.8))

func _draw_floorboards(burnt: bool) -> void:
	var w: float=dimensions.x
	var h: float=dimensions.y
	var wood: Color=Color("6b4a2e") if not burnt else Color("3a2620")
	var under: Color=Color("2a1d14") if not burnt else Color("1a100c")
	draw_rect(Rect2(0,0,w,h),under)
	draw_rect(Rect2(0,0,w,14),wood)
	draw_rect(Rect2(0,0,w,2),wood.lightened(.25))
	for x in range(0,int(w),64):
		draw_rect(Rect2(x,2,1,12),wood.darkened(.35))
	draw_rect(Rect2(0,14,w,3),wood.darkened(.45))
	# Posts under the floor every few metres.
	for x in range(20,int(w)-20,180):
		draw_rect(Rect2(x,17,14,minf(h-17,160)),wood.darkened(.2))
	if burnt:
		for x in range(30,int(w),110):
			draw_rect(Rect2(x,6,10,1),Color("ff8b3e"))

func _draw_block(p: Dictionary) -> void:
	var w: float=dimensions.x
	var h: float=dimensions.y
	var ground: Color=p.ground
	var deep: Color=p.ground_dark
	if interior and w>=120:
		_draw_floorboards(region==4)
		return
	draw_rect(Rect2(0,0,w,h),ground)
	# A darker band lower down reads as depth.
	draw_rect(Rect2(0,minf(h,90),w,maxf(0,h-90)),deep)
	match region:
		0:
			for i in int(w*h/1800.0):
				var at:=Vector2(_hash(i)*w,14+_hash(i+977)*maxf(8,minf(h,240)-20))
				draw_rect(Rect2(at.round(),Vector2(2,2)),ground.lightened(.12) if i%3 else deep)
			for i in int(w/70.0):
				var x: float=_hash(i+31)*w
				draw_rect(Rect2(x,10,2,10+_hash(i+5)*14),Color(p.trim.darkened(.45),.8))
			draw_rect(Rect2(0,0,w,9),p.top)
			draw_rect(Rect2(0,0,w,2),p.edge)
		1:
			for row in range(0,int(minf(h,400)/30.0)+1):
				var y: float=8+row*30
				if y>=h: break
				draw_rect(Rect2(0,y,w,1),deep)
				var shift: int=32 if row%2 else 0
				for x in range(-shift,int(w),64):
					if x>0: draw_rect(Rect2(x,y,1,minf(30,h-y)),deep)
					if _hash(x+row*17)>.82 and x>=0 and w-x>16: draw_rect(Rect2(x+3,y+3,minf(56,w-x-6),minf(22,h-y-6)),ground.lightened(.06))
			draw_rect(Rect2(0,0,w,8),p.top)
			draw_rect(Rect2(0,0,w,2),p.edge)
			for x in range(0,int(w),46):
				if _hash(x)>.55: draw_rect(Rect2(x,6,minf(10+_hash(x+1)*16,w-x),3),Color("5f7a4a"))
		2:
			for i in int(w*h/2200.0):
				var at:=Vector2(_hash(i)*w,12+_hash(i+11)*maxf(8,minf(h,200)-14))
				draw_rect(Rect2(at.round(),Vector2(3,2)),deep)
			draw_rect(Rect2(0,0,w,7),p.top)
			draw_rect(Rect2(0,0,w,1),p.edge.darkened(.3))
		3:
			for i in int(w*h/2500.0):
				var at:=Vector2(_hash(i)*w,16+_hash(i+7)*maxf(8,minf(h,260)-20))
				draw_rect(Rect2(at.round(),Vector2(4,2)),ground.lightened(.1))
			# Snow cap with a scalloped lower edge and icicles off the sides.
			draw_rect(Rect2(0,0,w,10),p.top)
			for x in range(0,int(w),12):
				draw_rect(Rect2(x,10,minf(8,w-x),2+int(_hash(x)*4)),p.top)
			draw_rect(Rect2(0,0,w,2),Color("ffffff"))
			draw_rect(Rect2(0,9,w,1),Color("c8d8e8"))
			for side in [0.0,w-6]:
				for k in 3:
					draw_rect(Rect2(side+k*2,10,2,8+k*5),Color("d6efff"))
			if h>200:
				# Tall ice-bound faces carry frozen streaks and a frosted edge.
				for x in range(8,int(w)-4,22):
					var length: float=40+_hash(x)*160
					var top: float=30+_hash(x+9)*120
					draw_rect(Rect2(x,top,2,minf(length,h-top-4)),Color("a9cfe6",.55))
				for edge_x in [0.0,w-3]:
					draw_rect(Rect2(edge_x,12,3,h-12),Color("cfe6f4",.6))
		4:
			for row in range(0,int(minf(h,400)/28.0)+1):
				var y: float=8+row*28
				if y>=h: break
				draw_rect(Rect2(0,y,w,1),deep)
				for x in range(-24 if row%2 else 0,int(w),48):
					if x>0: draw_rect(Rect2(x,y,1,minf(28,h-y)),deep)
			for i in int(w/90.0):
				# Glowing cracks: the stone is still hot.
				var x: float=_hash(i+71)*w
				var y: float=14+_hash(i+3)*minf(h-20,120)
				draw_rect(Rect2(x,y,8,1),p.accent)
				draw_rect(Rect2(x+7,y+1,1,5),p.accent)
				draw_rect(Rect2(x+7,y+5,6,1),Color(p.edge,.8))
			draw_rect(Rect2(0,0,w,7),p.top)
			draw_rect(Rect2(0,0,w,2),Color(p.edge,.7))
	# A dark line under the lip separates the walkable top from the face.
	draw_rect(Rect2(0,10 if region==3 else 8,w,1),Color(deep,.6))

## Blades of grass in the bamboo forest, reeds in the swamp (drawn once; the shader moves them).
func _draw_grass(blades: Node2D) -> void:
	var p: Dictionary=RoninWorld.region(region)
	var w: float=dimensions.x
	if region==0:
		for x in range(4,int(w)-4,9):
			var tall: int=2+int(_hash(x)*5)
			blades.draw_rect(Rect2(x,-tall,2,tall),p.trim)
			if _hash(x+3)>.7: blades.draw_rect(Rect2(x+2,-tall+2,2,tall-2),p.top)
	else:
		for x in range(6,int(w)-6,13):
			if _hash(x)>.5:
				var tall: int=6+int(_hash(x+2)*16)
				blades.draw_rect(Rect2(x,-tall,2,tall),Color("5d6b40"))
				blades.draw_rect(Rect2(x-1,-tall,4,3),Color("8a7a4a"))

func _draw_thin(p: Dictionary) -> void:
	var w: float=dimensions.x
	var h: float=dimensions.y
	match region:
		0:
			# Lashed bamboo poles with nodes, bound with rope at the ends.
			for k in 2:
				var y: float=k*10
				draw_rect(Rect2(0,y,w,9),p.trim if k==0 else p.top)
				draw_rect(Rect2(0,y,w,2),p.edge if k==0 else p.trim)
				for x in range(18,int(w)-4,30):
					draw_rect(Rect2(x,y,3,9),p.top.darkened(.35))
			for x in [6.0,w-12]:
				draw_rect(Rect2(x,-1,6,h+2),Color("c9a46a"))
				draw_rect(Rect2(x,4,6,2),Color("8a6a3c"))
		1:
			draw_rect(Rect2(0,0,w,h),p.trim)
			draw_rect(Rect2(0,0,w,3),p.edge)
			draw_rect(Rect2(0,h-5,w,5),p.trim.darkened(.4))
			for x in [0.0,w-10]:
				draw_rect(Rect2(x,0,10,h),Color("d9a441"))
				draw_rect(Rect2(x+3,3,4,h-6),Color("8a5a1c"))
		2:
			for x in range(0,int(w),16):
				draw_rect(Rect2(x,0,15,h-6),p.trim if (x/16)%2==0 else p.trim.darkened(.15))
				draw_rect(Rect2(x,0,15,2),p.edge.darkened(.2))
			draw_rect(Rect2(0,h-6,w,6),p.trim.darkened(.45))
			for x in [8.0,w-16]:
				draw_rect(Rect2(x,h,6,26),p.trim.darkened(.5))
		3:
			draw_rect(Rect2(0,0,w,h),Color("9fd0ea"))
			draw_rect(Rect2(0,0,w,4),Color("ffffff"))
			draw_rect(Rect2(0,h-4,w,4),Color("6fa6c8"))
			for x in range(6,int(w)-4,14):
				var drip: int=4+int(_hash(x)*10)
				draw_rect(Rect2(x,h,3,drip),Color("cfe9fb"))
		4:
			draw_rect(Rect2(0,0,w,h),Color("2c1d18"))
			draw_rect(Rect2(0,0,w,3),Color("5a3a2c"))
			for x in range(10,int(w)-6,22):
				draw_rect(Rect2(x,6,10,1),p.accent)
				draw_rect(Rect2(x+4,8,2,h-12),Color(p.accent,.55))
			draw_rect(Rect2(0,h-3,w,3),Color("120a08"))
