extends Node2D
var dimensions:=Vector2(400,300)
func _draw() -> void:
	for y in range(9,int(dimensions.y)-5,11):
		draw_line(Vector2(8,y),Vector2(dimensions.x-8,y+1),Color("c5c9aa",.018),1,true)
	for x in range(22,int(dimensions.x)-15,18):
		draw_circle(Vector2(x,2),1.3,Color("a9c7be",.18))
		draw_circle(Vector2(x,dimensions.y-2),1.3,Color("a9c7be",.18))

