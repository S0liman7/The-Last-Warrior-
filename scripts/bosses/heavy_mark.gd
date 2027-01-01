extends Node2D
## The red mark over a guardian: the blow it is winding up costs two health seals. It shows only
## during that warning, and closes in as the blow comes nearer.
var boss: SamuraiBoss

func _ready() -> void:
	boss=get_parent()
	z_index=6
	position=Vector2(0,boss.profile.body_center.y-boss.profile.body_size.y*.5-58)

func showing() -> bool:
	return boss.state=="telegraph" and not boss.vanished and boss.heavy(boss.action) and RoninPath.blow(true,Progress.path())>1

func _process(_delta: float) -> void:
	var now: bool=showing()
	if now or visible:
		visible=now
		queue_redraw()

func _draw() -> void:
	if not showing(): return
	var ratio: float=clampf(boss.clock/maxf(boss.current_telegraph(),.01),0.0,1.0)
	var red:=Color("ff3b2f") if fmod(boss.clock,.16)<.1 else Color("ffd0c4")
	draw_circle(Vector2.ZERO,20,Color(1,.12,.08,.2))
	draw_arc(Vector2.ZERO,lerpf(46.0,20.0,ratio),0,TAU,32,Color(1,.23,.18,.35+.5*ratio),2.5)
	for side: float in [-6.0,6.0]:
		draw_rect(Rect2(side-3,-12,6,16),Color(.1,.02,.03))
		draw_rect(Rect2(side-2,-11,4,14),red)
		draw_rect(Rect2(side-3,6,6,6),Color(.1,.02,.03))
		draw_rect(Rect2(side-2,7,4,4),red)
