extends ArtEffect
## Iron Kettle: for a moment an old iron kettle stands where he stood. The first blow that strikes it
## rings off, and the ring strikes everyone near. Blows that nothing can turn go through it.
var rung: float=-1.0

func holds() -> bool: return age<float(n.seconds) if rung<0.0 else rung<.16
func iron() -> bool: return rung<0.0 and age<float(n.seconds)

## A blow has struck the iron.
func ring_out() -> void:
	rung=0.0
	strike(circle(n.radius),position+Vector2(0,-30),n,position.x)
	clear_shots(Rect2(position+Vector2(-n.radius,-30-n.radius),Vector2(n.radius,n.radius)*2.0))
	if fx()!=null:
		fx().ring(position+Vector2(0,-30),light.lightened(.4),n.radius,.34)
		fx().burst(position+Vector2(0,-30),Color("ffe9c0"),16,300)
	Sound.play("kettle_ring",-2)
	if is_instance_valid(ronin): ronin.hit_stop.emit(.06,.05)

func _physics_process(delta: float) -> void:
	age+=delta
	if rung>=0.0: rung+=delta
	if is_instance_valid(ronin): position=ronin.position
	if rung>.4 or (rung<0.0 and age>float(n.seconds)+.12): queue_free()
	queue_redraw()

func _draw() -> void:
	var shown: float=clampf(age/.08,0.0,1.0)
	if rung>=0.0: shown=1.0-clampf(rung/.4,0.0,1.0)
	elif not iron(): shown=1.0-clampf((age-float(n.seconds))/.12,0.0,1.0)
	var jolt: float=sin(rung*90.0)*3.0*shown if rung>=0.0 else 0.0
	# One can see him through the iron; where it was struck it lights up.
	BlowArt.draw(self,"kettle",0,Vector2(jolt,0),facing,Color(1,1,1,.66*shown) if rung<0.0 else Color(1.5,1.35,1.1,.8*shown))
	if rung>=0.0:
		for k in 3: BlowArt.ring(self,Vector2(0,-30),20+rung*420+k*9,Color(1,.92,.7,(.8-k*.2)*shown),4.0-k,k*.2)
