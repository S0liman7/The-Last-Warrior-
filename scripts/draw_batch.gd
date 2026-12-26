class_name DrawBatch
extends RefCounted
## Collects flat shapes (rectangles, polygons, circles, ground-hugging ridges) into one triangle
## list and draws them as a single command. Painting order is kept: later shapes cover earlier
## ones exactly as separate draw calls would. The painted sky and the weather layer draw several
## hundred shapes every frame; one command instead of hundreds is most of their cost saved.
var points:=PackedVector2Array()
var colours:=PackedColorArray()
var indices:=PackedInt32Array()
## Unit circles by segment count, shared by every batch.
static var _unit_circles: Dictionary={}
## Benchmark switch: draw every shape at once with its own draw call (the way the layers drew
## before batching), so tests/perf_benchmark.gd can compare both in one run. Needs `canvas`.
static var immediate: bool=false
var canvas: CanvasItem

func _init(owner_item: CanvasItem=null) -> void:
	canvas=owner_item

func clear() -> void:
	points=PackedVector2Array()
	colours=PackedColorArray()
	indices=PackedInt32Array()

func _colour(count: int,colour: Color) -> void:
	for k in count: colours.append(colour)

## Like CanvasItem.draw_rect(rect, colour) (filled).
func rect(area: Rect2,colour: Color) -> void:
	if immediate and canvas!=null:
		canvas.draw_rect(area,colour)
		return
	if area.size.x==0 or area.size.y==0 or colour.a<=0: return
	var first: int=points.size()
	points.append(area.position)
	points.append(Vector2(area.end.x,area.position.y))
	points.append(area.end)
	points.append(Vector2(area.position.x,area.end.y))
	_colour(4,colour)
	indices.append_array(PackedInt32Array([first,first+1,first+2,first,first+2,first+3]))

## Like CanvasItem.draw_colored_polygon(points, colour).
func poly(outline: PackedVector2Array,colour: Color) -> void:
	if immediate and canvas!=null:
		if outline.size()>=3: canvas.draw_colored_polygon(outline,colour)
		return
	if outline.size()<3 or colour.a<=0: return
	var triangles: PackedInt32Array=PackedInt32Array([0,1,2]) if outline.size()==3 else Geometry2D.triangulate_polygon(outline)
	if triangles.is_empty(): return
	var first: int=points.size()
	points.append_array(outline)
	_colour(outline.size(),colour)
	for index in triangles: indices.append(first+index)

## Like CanvasItem.draw_circle(centre, radius, colour).
func circle(centre: Vector2,radius: float,colour: Color) -> void:
	if immediate and canvas!=null:
		canvas.draw_circle(centre,radius,colour)
		return
	if radius<=0 or colour.a<=0: return
	var segments: int=clampi(int(radius*.8)+12,16,96)
	if not _unit_circles.has(segments):
		var ring:=PackedVector2Array()
		for k in segments: ring.append(Vector2.from_angle(TAU*k/segments))
		_unit_circles[segments]=ring
	var unit: PackedVector2Array=_unit_circles[segments]
	var first: int=points.size()
	points.append(centre)
	for v in unit: points.append(centre+v*radius)
	_colour(segments+1,colour)
	for k in segments:
		indices.append(first)
		indices.append(first+1+k)
		indices.append(first+1+(k+1)%segments)

## A ribbon between two lines with the same number of points (a tail of cloth).
func strip(left: PackedVector2Array,right: PackedVector2Array,colour: Color) -> void:
	if left.size()<2 or right.size()!=left.size() or colour.a<=0: return
	var first: int=points.size()
	for k in left.size():
		points.append(left[k])
		points.append(right[k])
	_colour(left.size()*2,colour)
	for k in left.size()-1:
		var at: int=first+k*2
		indices.append_array(PackedInt32Array([at,at+2,at+3,at,at+3,at+1]))

## The area under a line that runs left to right (a mountain ridge), down to `bottom`: one quad
## per segment, with no polygon triangulation.
func under(line: PackedVector2Array,bottom: float,colour: Color) -> void:
	if immediate and canvas!=null:
		var closed:=PackedVector2Array([Vector2(line[0].x,bottom)])
		closed.append_array(line)
		closed.append(Vector2(line[line.size()-1].x,bottom))
		canvas.draw_colored_polygon(closed,colour)
		return
	if line.size()<2 or colour.a<=0: return
	var first: int=points.size()
	for v in line:
		points.append(v)
		points.append(Vector2(v.x,bottom))
	_colour(line.size()*2,colour)
	for k in line.size()-1:
		var top: int=first+k*2
		indices.append_array(PackedInt32Array([top,top+2,top+3,top,top+3,top+1]))

## Draws everything collected on a canvas item (call from its _draw) and starts afresh.
func draw(item: RID) -> void:
	if not indices.is_empty(): RenderingServer.canvas_item_add_triangle_array(item,indices,points,colours)
	clear()
