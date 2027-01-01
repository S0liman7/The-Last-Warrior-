extends ArtEffect
## Full Moon Cut: he whirls once with the blade held out. Three cuts reach all around him, and nothing
## that flies gets through them.
var beat: int=0

func holds() -> bool: return age<float(n.seconds)

func _physics_process(delta: float) -> void:
	age+=delta
	if is_instance_valid(ronin): position=ronin.position
	if beat<3 and age>=beat*float(n.seconds)/3.0:
		beat+=1
		struck.clear()
		Sound.play("katana_%d" % beat,-7,1.15)
	if beat>0 and age<float(n.seconds):
		if strike(box(Vector2(float(n.reach)*2.0,n.height)),position+Vector2(0,-30),n,position.x)>0: Sound.play("katana_hit",-9)
		clear_shots(Rect2(position+Vector2(-n.reach,-36-float(n.height)*.5),Vector2(float(n.reach)*2.0,float(n.height)+12)))
	if age>float(n.seconds)+.16 or not is_instance_valid(ronin): queue_free()
	queue_redraw()

func _draw() -> void:
	var gone: float=clampf((age-float(n.seconds))/.16,0.0,1.0)
	var turn: float=age/float(n.seconds)*TAU*1.5*facing
	# The moon he draws: a flat ring, bright where the blade is, thin where it was.
	var reach: float=n.reach
	for k in 26:
		var back: float=k/26.0
		var a: float=turn-back*5.2*facing
		var b: float=a-.24*facing
		var from:=Vector2(cos(a)*reach,-30+sin(a)*reach*.36)
		var to:=Vector2(cos(b)*reach,-30+sin(b)*reach*.36)
		var wide: float=(1.0-back)*11.0*(1.0-gone)
		draw_line(from,to,Color(light,.75*(1.0-back)*(1.0-gone)),maxf(1.0,wide))
		draw_line(from,to,Color(1,1,1,.95*(1.0-back)*(1.0-gone)),maxf(1.0,wide*.45))
	draw_circle(Vector2(0,-30),reach*.72,Color(light,.10*(1.0-gone)))
