extends Node2D
## Small hit counter above a regular enemy. It appears briefly after each landed hook,
## so the remaining hits are readable without a permanent bar over every machine.
var shown: float=0

func flash() -> void:
	shown=2.4
	queue_redraw()

func _process(delta: float) -> void:
	if shown<=0: return
	shown=maxf(0,shown-delta)
	queue_redraw()

func _draw() -> void:
	var enemy=get_parent()
	if shown<=0 or enemy.health.dead: return
	var total: int=enemy.health.maximum
	var alpha: float=minf(1,shown*2.5)
	var top: Vector2=enemy.profile.body_center+Vector2(0,-enemy.profile.body_size.y/2-17)
	for index in total:
		var at: Vector2=top+Vector2((index-(total-1)/2.0)*9,0)
		draw_circle(at,3.4,Color(.06,.13,.19,.85*alpha))
		draw_circle(at,2.3,Color(enemy.profile.accent if index<enemy.health.current else Color("3b5360"),alpha))
