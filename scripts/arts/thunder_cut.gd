extends ArtEffect
## Thunder Cut: lightning falls on the nearest foe ahead of him, out of a clear sky.
var ground: float=0.0
var fallen: bool=false

func _ready() -> void:
	super()
	position=_target()

## Under the nearest foe ahead of him that he can see, or a few steps away if there is nobody.
func _target() -> Vector2:
	var best: Vector2=position+Vector2(facing*float(n.reach)*.45,0)
	var nearest: float=n.reach
	for foe in foes():
		var way: Vector2=middle_of(foe)-(position+Vector2(0,-30))
		if way.x*facing<-10.0 or way.length()>=nearest or wall_between(position+Vector2(0,-34),middle_of(foe)): continue
		nearest=way.length()
		best=middle_of(foe)
	var down: float=ground_under(best+Vector2(0,-6),420.0)
	return Vector2(best.x,down if not is_nan(down) else best.y+30.0)

func _physics_process(delta: float) -> void:
	age+=delta
	if not fallen and age>=float(n.falls):
		fallen=true
		strike(box(Vector2(n.width,640)),position+Vector2(0,-320),n,position.x)
		if fx()!=null:
			fx().burst(position+Vector2(0,-6),Color("fff6c8"),16,280)
			fx().ring(position+Vector2(0,-4),light,58,.3)
		Sound.play("thunder",-3)
		if get_parent().has_signal("tremor"): get_parent().tremor.emit(4.0)
	if age>float(n.falls)+.34: queue_free()
	queue_redraw()

func _draw() -> void:
	if not fallen:
		# A spark on the ground shows where it will fall.
		var near: float=age/float(n.falls)
		draw_rect(Rect2(-n.width*.5*near,-3,n.width*near,3),Color(light,.8))
		return
	var since: float=age-float(n.falls)
	var left: float=1.0-clampf(since/.34,0.0,1.0)
	BlowArt.lightning(self,Vector2.ZERO,660.0,age,Color(1,1,1,left if int(age*60)%4<3 else left*.45))
	BlowArt.draw(self,"strike",int(since*9.0),Vector2.ZERO,1.0,Color(1,1,1,left))
