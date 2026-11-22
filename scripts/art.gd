class_name DeliveryArt
extends RefCounted

static func glow(canvas: CanvasItem, at: Vector2, color: Color, radius: float, alpha: float = 0.15) -> void:
	for index in range(18,0,-1):
		canvas.draw_circle(at,radius * float(index)/18,Color(color,alpha * (1.0-float(index)/19)*.34),true,-1,true)

static func rounded(points: PackedVector2Array) -> PackedVector2Array:
	# Catmull-Rom smoothing of a closed outline, four samples per edge.
	var result:=PackedVector2Array()
	var n:=points.size()
	for i in n:
		var a:=points[(i+n-1)%n]
		var b:=points[i]
		var c:=points[(i+1)%n]
		var d:=points[(i+2)%n]
		for step in 4:
			var t:=float(step)/4
			result.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
	return result

static func line_polygon(canvas: CanvasItem, points: PackedVector2Array, fill: Color, edge: Color, thickness: float = 2) -> void:
	canvas.draw_colored_polygon(points,fill)
	var outline := points.duplicate()
	outline.append(points[0])
	canvas.draw_polyline(outline,edge,thickness,true)

static func lantern(canvas: CanvasItem, at: Vector2, scale_value: float = 1.0, lit: bool = true) -> void:
	canvas.draw_set_transform(at,0,Vector2.ONE * scale_value)
	if lit:
		glow(canvas,Vector2(0,-32),Color("eab37b"),115,0.13)
	canvas.draw_line(Vector2(-14,-56),Vector2(14,-56),Color("8c8178"),3,true)
	canvas.draw_arc(Vector2(0,-59),9,PI,TAU,14,Color("b9a284"),2,true)
	line_polygon(canvas,PackedVector2Array([Vector2(-15,-54),Vector2(15,-54),Vector2(20,-12),Vector2(-20,-12)]),Color("28313c"),Color("75808c"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-9,-48),Vector2(9,-48),Vector2(12,-20),Vector2(-12,-20)]),Color("e9b575") if lit else Color("404b60"))
	canvas.draw_line(Vector2(0,-48),Vector2(0,-18),Color("fff0c8") if lit else Color("778080"),2,true)
	canvas.draw_rect(Rect2(-25,-12,50,12),Color("4a5261"))
	canvas.draw_line(Vector2(-26,-12),Vector2(26,-12),Color("9da298"),2,true)
	canvas.draw_set_transform(Vector2.ZERO)
