class_name BladeArt
extends RefCounted
## The shapes of a cut: the crescent of a swing, and the mark it leaves on what it strikes. Each
## shape is two edges, lists of points that begin and end together; paint() fills the band between
## them. Only geometry here: PlayerEffects decides when to draw them and in which colours.
const STEPS: int=20
const RING_STEPS: int=32

## The outer and the inner edge of a crescent, both from its tail to its tip. It bends along the arc
## from..to (radians, facing right) and is stretched until it touches all four sides of `box`: what
## the eye sees is what cuts. `body` is its thickness, up to 1 for a full half-moon.
static func crescent(from: float,to: float,box: Rect2,facing: int,body: float) -> Array[PackedVector2Array]:
	var tail:=Vector2.from_angle(from)
	var tip:=Vector2.from_angle(to)
	var outer:=PackedVector2Array()
	var inner:=PackedVector2Array()
	var bounds:=Rect2(tail,Vector2.ZERO)
	for index in STEPS+1:
		var share: float=float(index)/STEPS
		var bow:=Vector2.from_angle(lerpf(from,to,share))
		outer.append(bow)
		# Somewhere between the bow and its string, so both edges meet in a point at either end.
		inner.append(bow.lerp(tail.lerp(tip,share),body))
		bounds=bounds.expand(bow)
	for index in STEPS+1:
		outer[index]=_fit(outer[index],bounds,box,facing)
		inner[index]=_fit(inner[index],bounds,box,facing)
	return [outer,inner]

static func _fit(point: Vector2,bounds: Rect2,box: Rect2,facing: int) -> Vector2:
	var place: Vector2=(point-bounds.position)/bounds.size.max(Vector2(.001,.001))
	if facing<0: place.x=1.0-place.x
	return box.position+place*box.size

## The same crescent while it goes out: its tail has burnt away up to `gone` (0..1), and `left` of
## its thickness remains.
static func burnt(edges: Array[PackedVector2Array],gone: float,left: float) -> Array[PackedVector2Array]:
	var outer:=PackedVector2Array()
	var inner:=PackedVector2Array()
	var first: int=int(gone*STEPS)
	for index in range(first,STEPS+1):
		outer.append(edges[0][index])
		inner.append(edges[0][index].lerp(edges[1][index],left*minf(1.0,(index-first)/5.0)))
	return [outer,inner]

## The crescent without the outermost `rim` px: the white body inside its coloured edge.
static func within(edges: Array[PackedVector2Array],rim: float) -> Array[PackedVector2Array]:
	var outer:=PackedVector2Array()
	var last: int=edges[0].size()-1
	for index in last+1:
		# Straight in from the edge, but never through the other side where it is thin.
		var across: Vector2=(edges[0][mini(index+1,last)]-edges[0][maxi(index-1,0)]).normalized().orthogonal()
		var thick: float=(edges[1][index]-edges[0][index]).dot(across)
		outer.append(edges[0][index]+across*clampf(thick*.6,-rim,rim))
	return [outer,edges[1]]

## The way of a blade that is swung in a circle: a ribbon on a flat ring, `length` radians long, thick and
## round at its tip and thin at its tail. Both edges go from the tail to the tip, like those of a crescent.
static func ring(middle: Vector2,radius: Vector2,tip: float,length: float,thick: float) -> Array[PackedVector2Array]:
	var outer:=PackedVector2Array()
	var inner:=PackedVector2Array()
	for index in RING_STEPS+1:
		var share: float=float(index)/RING_STEPS
		var out:=Vector2.from_angle(tip-length*signf(radius.x)*(1.0-share))
		var half: float=thick*.5*minf(1.0,share*1.5)*minf(1.0,(1.0-share)*9.0)
		var at: Vector2=middle+out*Vector2(absf(radius.x),radius.y)
		outer.append(at+Vector2(out.x*half*.5,half))
		inner.append(at-Vector2(out.x*half*.5,half))
	return [outer,inner]

## A long leaf through `at`: the mark of a blade, or one stroke of a brush if it is `rough` (px).
static func leaf(at: Vector2,angle: float,length: float,width: float,rough: float=0.0) -> Array[PackedVector2Array]:
	var along:=Vector2.from_angle(angle)
	var across:=along.orthogonal()
	var upper:=PackedVector2Array()
	var lower:=PackedVector2Array()
	for index in STEPS+1:
		var share: float=float(index)/STEPS
		var middle: Vector2=at+along*(share-.5)*length
		# Thickest a little before its end, where the blade was fastest.
		var half: float=width*.5*sin(PI*pow(share,1.4))
		upper.append(middle+across*(half+rough*sin(index*2.3)*minf(1.0,half)))
		lower.append(middle-across*(half+rough*sin(index*3.7+1.0)*minf(1.0,half)))
	return [upper,lower]

## Fills the band between two edges.
static func paint(item: CanvasItem,edges: Array[PackedVector2Array],colour: Color) -> void:
	for index in edges[0].size()-1:
		item.draw_primitive([edges[0][index],edges[0][index+1],edges[1][index+1],edges[1][index]],[colour],[])

## The same, but only what lies below this height of the picture, or only what lies above it. What goes round
## him passes before him there, and behind him here.
static func paint_half(item: CanvasItem,edges: Array[PackedVector2Array],colour: Color,level: float,below: bool) -> void:
	for index in edges[0].size()-1:
		if (edges[0][index].y+edges[1][index].y+edges[0][index+1].y+edges[1][index+1].y>=level*4.0)!=below: continue
		item.draw_primitive([edges[0][index],edges[0][index+1],edges[1][index+1],edges[1][index]],[colour],[])

## The part of the world a shape covers.
static func bounds(edges: Array[PackedVector2Array]) -> Rect2:
	var area:=Rect2(edges[0][0],Vector2.ZERO)
	for list in edges:
		for point in list: area=area.expand(point)
	return area
