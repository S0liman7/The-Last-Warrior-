class_name PixelCanvas
extends RefCounted
## A tiny pixel-art raster used by the art generators. Every shape samples pixel centres and
## never anti-aliases, so the result is crisp pixel art in a limited palette.
var img: Image
var w: int
var h: int
## Added to every coordinate: lets callers draw in a local space whose origin is the feet.
var origin:=Vector2.ZERO
## Turns everything drawn around a pivot (a forward roll); 0 draws upright.
var turn: float=0.0
## Everything is painted this much wider and taller.
var stretch:=Vector2.ONE
var pivot:=Vector2.ZERO

func _init(width: int,height: int) -> void:
	w=width
	h=height
	img=Image.create(width,height,false,Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))

## Where a local point lands on the canvas.
func place(v: Vector2) -> Vector2:
	v*=stretch
	return origin+(v if turn==0.0 else pivot+(v-pivot).rotated(turn))

func put(x: int,y: int,c: Color) -> void:
	if x>=0 and y>=0 and x<w and y<h: img.set_pixel(x,y,c)

func poly(points: Array,c: Color) -> void:
	# Even-odd scanline fill; a pixel is inside when its centre is.
	if points.size()<3: return
	var pts:=PackedVector2Array()
	for point: Vector2 in points: pts.append(place(point))
	var top: float=INF
	var bottom: float=-INF
	for p in pts:
		top=minf(top,p.y)
		bottom=maxf(bottom,p.y)
	for y in range(int(floor(top)),int(ceil(bottom))+1):
		var yc: float=y+.5
		var xs: Array[float]=[]
		for i in pts.size():
			var a: Vector2=pts[i]
			var b: Vector2=pts[(i+1)%pts.size()]
			if (a.y<=yc and b.y>yc) or (b.y<=yc and a.y>yc):
				xs.append(a.x+(yc-a.y)*(b.x-a.x)/(b.y-a.y))
		xs.sort()
		var k: int=0
		while k+1<xs.size():
			for x in range(int(ceil(xs[k]-.5)),int(ceil(xs[k+1]-.5))): put(x,y,c)
			k+=2

func disc(center: Vector2,r: float,c: Color) -> void:
	var at: Vector2=place(center)
	for y in range(int(floor(at.y-r))-1,int(ceil(at.y+r))+1):
		for x in range(int(floor(at.x-r))-1,int(ceil(at.x+r))+1):
			if Vector2(x+.5,y+.5).distance_squared_to(at)<=r*r: put(x,y,c)

func stroke(a: Vector2,b: Vector2,ra: float,rb: float,c: Color) -> void:
	# Capsule whose radius changes from ra at a to rb at b.
	var pa: Vector2=place(a)
	var pb: Vector2=place(b)
	var reach: float=maxf(ra,rb)+1
	var ab: Vector2=pb-pa
	var length2: float=maxf(ab.length_squared(),.0001)
	for y in range(int(floor(minf(pa.y,pb.y)-reach)),int(ceil(maxf(pa.y,pb.y)+reach))+1):
		for x in range(int(floor(minf(pa.x,pb.x)-reach)),int(ceil(maxf(pa.x,pb.x)+reach))+1):
			var p:=Vector2(x+.5,y+.5)
			var t: float=clampf((p-pa).dot(ab)/length2,0,1)
			var r: float=lerpf(ra,rb,t)
			if p.distance_squared_to(pa+ab*t)<=r*r: put(x,y,c)

func band(a: Vector2,b: Vector2,ra: float,rb: float,c: Color) -> void:
	# Like stroke, but with flat ends: a trouser leg or a sleeve that ends in a straight hem.
	var side: Vector2=(b-a).normalized().orthogonal()
	poly([a+side*ra,b+side*rb,b-side*rb,a-side*ra],c)

func line(a: Vector2,b: Vector2,c: Color) -> void:
	var pa: Vector2=place(a)
	var pb: Vector2=place(b)
	var steps: int=int(maxf(absf(pb.x-pa.x),absf(pb.y-pa.y)))+1
	for i in steps+1:
		var p: Vector2=pa.lerp(pb,float(i)/steps)
		put(int(floor(p.x)),int(floor(p.y)),c)

func dot(at: Vector2,c: Color) -> void:
	var p: Vector2=place(at)
	put(int(floor(p.x)),int(floor(p.y)),c)

func outline(c: Color) -> void:
	# One-pixel silhouette outline around everything drawn so far.
	var src: Image=img.duplicate()
	for y in h:
		for x in w:
			if src.get_pixel(x,y).a>0: continue
			for d: Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var nx: int=x+d.x
				var ny: int=y+d.y
				if nx>=0 and ny>=0 and nx<w and ny<h and src.get_pixel(nx,ny).a>0:
					img.set_pixel(x,y,c)
					break

## Lays another canvas behind this one: its pixels show only where this one is empty.
func behind(other) -> void:
	for y in h:
		for x in w:
			if img.get_pixel(x,y).a>0: continue
			var c: Color=other.img.get_pixel(x,y)
			if c.a>0: img.set_pixel(x,y,c)
