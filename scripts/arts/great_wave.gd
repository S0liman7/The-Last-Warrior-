extends ArtEffect
## Great Wave: a wave of black water runs along the ground ahead of him. It carries light foes away,
## and arrows and fire go out in it.
var start: float=0.0
var ending: float=-1.0

func _ready() -> void:
	super()
	start=position.x
	Sound.play("water_surge",-4)

func _physics_process(delta: float) -> void:
	age+=delta
	if ending>=0.0:
		ending+=delta
		if ending>.3: queue_free()
		queue_redraw()
		return
	var step: float=facing*float(n.speed)*delta
	var down: float=ground_under(position+Vector2(step+facing*20.0,-26.0),64.0)
	if wall_between(position+Vector2(0,-24),position+Vector2(step+facing*26.0,-24)) or is_nan(down) or absf(position.x-start)>=float(n.reach): _break()
	else:
		position=Vector2(position.x+step,move_toward(position.y,down,400.0*delta))
		strike(box(Vector2(62,n.height)),position+Vector2(0,-float(n.height)*.5),n)
		clear_shots(Rect2(position+Vector2(-40,-float(n.height)-14),Vector2(80,float(n.height)+20)),true)
		if fx()!=null and int(age*60)%4==0: fx().burst(position+Vector2(-facing*24,-6),Color("cfe8f6"),3,90)
	queue_redraw()

func _break() -> void:
	ending=0.0
	if fx()!=null: fx().burst(position+Vector2(facing*16,-34),Color("dff2fb"),16,230)
	Sound.play("water_splash",-9)

func _draw() -> void:
	# The same black water as the sea monk's; it swells out of the floor and falls back into it.
	var up: float=clampf(age/.14,0.0,1.0) if ending<0.0 else 1.0-ending/.3
	if up>.1: BlowArt.rise(self,"wave",int(age*12.0),Vector2(-facing*16,2),float(n.height)*up,facing,Color(1,1,1,1.0 if ending<0.0 else up))
