extends RoadTrap
## A will-o'-wisp on its round over the marsh. Its touch burns; a cut, a kunai or a spirit slash
## puts it out for a few seconds.
##   path Vector2(160,0) (it goes there and back) or radius 70 (it circles), beat 4.0, out 4.0
var home:=Vector2.ZERO
var out_left: float=0.0
var trail: Array[Vector2]=[]

func build() -> void:
	home=position
	answer_blades(Vector2(40,40))

func accepts_hit() -> bool: return out_left<=0

func on_hit(_hit: HitData) -> void:
	out_left=float(opt("out",4.0))
	Sound.play("ghost_wail",-20,1.7)
	if fx()!=null: fx().burst(position,Color("a8fff0"),10,150)

func tick(delta: float) -> void:
	out_left=maxf(0.0,out_left-delta)
	var turn: float=TAU*rhythm(float(opt("beat",4.0)))
	if options.has("radius"): position=home+Vector2.from_angle(turn)*float(options.radius)
	else: position=home+Vector2(opt("path",Vector2(160,0)))*(.5-.5*cos(turn))+Vector2(0,sin(turn*3.0)*5.0)
	trail.push_front(position)
	if trail.size()>12: trail.pop_back()
	if out_left<=0:
		var p=ronin()
		if p!=null and p.position.distance_to(position)<220.0: strike(Rect2(position-Vector2(12,12),Vector2(24,24)),Vector2(signf(p.position.x-position.x),0),false)

func paint() -> void:
	if out_left>0:
		# An ember that slowly finds its flame again.
		var back: float=1.0-out_left/float(opt("out",4.0))
		SceneryArt.glow(self,Vector2.ZERO,8+14*back,Color(.5,.95,.95,.5+.4*back))
		draw_rect(Rect2(-2,-2,4,4),Color(.8,1,1,.5+.5*back))
		draw_arc(Vector2.ZERO,13,-PI*.5,-PI*.5+TAU*back,20,Color(.6,1,.95,.25),1.5)
		return
	for k in range(trail.size()-1,0,-1): SceneryArt.glow(self,trail[k]-position,17.0*(1.0-k/13.0),Color(.35,.85,.9,.22))
	SceneryArt.glow(self,Vector2.ZERO,46,Color(.4,.95,.95,.38+.06*sin(clock*9.0)))
	SceneryArt.frame(self,"wisp",Vector2(0,16),SceneryArt.BAMBOO,int(clock*9.0+home.x),4)
