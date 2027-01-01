extends ArtEffect
## Kiai: a shout. Small foes stand still with fright, arrows break in the air, and a guardian loses
## his balance a little. It wounds nobody.
func _ready() -> void:
	super()
	position+=Vector2(0,-34)
	var held: int=0
	for foe in foes():
		var way: Vector2=middle_of(foe)-position
		if way.length()>float(n.radius)+foe.profile.body_size.x*.5: continue
		if foe is SamuraiBoss: foe.add_stagger(float(n.stagger))
		elif hold(foe,float(n.hold),signf(way.x)*float(n.push)): held+=1
		if fx()!=null: fx().burst(middle_of(foe),light,8,130)
	clear_shots(Rect2(position-Vector2(n.radius,n.radius),Vector2(n.radius,n.radius)*2.0))
	if get_parent().has_signal("tremor"): get_parent().tremor.emit(5.0)
	if fx()!=null: fx().dust(ronin.position,0,10,1.6)
	Sound.play("kiai",-2)
	if held>0 and is_instance_valid(ronin): ronin.hit_stop.emit(.05,.06)

func _physics_process(delta: float) -> void:
	age+=delta
	if age>.42: queue_free()
	queue_redraw()

func _draw() -> void:
	for k in 4:
		var t: float=clampf((age-k*.045)/.34,0.0,1.0)
		if t<=0.0 or t>=1.0: continue
		var r: float=float(n.radius)*(1.0-pow(1.0-t,2.5))
		BlowArt.ring(self,Vector2.ZERO,r,Color(light,(1.0-t)*(.95-k*.15)),6.0-k,k*.3)
	# Rough strokes, as if the shout were written with a dry brush.
	var out: float=clampf(age/.2,0.0,1.0)
	for k in 12:
		var way:=Vector2.from_angle(k*TAU/12+.13)
		draw_line(way*(28+out*70),way*(44+out*(110+k%3*18)),Color(1,1,1,.7*(1.0-age/.42)),3 if k%2 else 2)
