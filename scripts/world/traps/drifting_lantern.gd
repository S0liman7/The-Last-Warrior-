extends RoadTrap
## One of the lanterns that walk the swamp by themselves. A Falling Cut onto it throws him back up,
## with his second jump and his dash ready again; so a row of them is a road over the water. It
## dims for a moment after each blow.
##   sway Vector2(0,8) (how far it wanders), beat 3.4
const DIM: float=.9
var dim_left: float=0.0
var home:=Vector2.ZERO
var hurtbox: DeliveryHurtbox

func build() -> void:
	home=position
	hurtbox=answer_blades(Vector2(42,48))

func accepts_hit() -> bool: return dim_left<=0

func on_hit(_hit: HitData) -> void:
	dim_left=DIM
	Sound.play("fire_burst",-18,1.6)
	if fx()!=null:
		fx().burst(position,Color("ffcf7a"),8,140)
		fx().ring(position,Color("ffcf7a"),44,.35)

func tick(delta: float) -> void:
	dim_left=maxf(0.0,dim_left-delta)
	position=home+Vector2(opt("sway",Vector2(0,8)))*sin(TAU*(clock/float(opt("beat",3.4))+float(opt("phase",0.0))))
	# In a dark room its light goes out with it.
	var glow=get_node_or_null("Glow")
	if glow!=null: glow.energy=1.15*(1.0-.85*dim_left/DIM)

func paint() -> void:
	var lit: float=clampf(1.0-dim_left/DIM,0.0,1.0) if dim_left>0 else 1.0
	var beat: float=.5+.5*sin(clock*3.0+home.x)
	SceneryArt.glow(self,Vector2.ZERO,66,Color(1,.68,.3,(.34+.10*beat)*lit))
	for k in 3:
		for piece in 4: draw_rect(Rect2(Vector2(-7+k*6+sin(clock*2.4+k-piece*.5)*piece*.9,26+piece*4).snapped(Vector2(2,2)),Vector2(2,4)),Color("c4392e").darkened(piece*.09))
	SceneryArt.piece(self,"drift_lamp",Vector2(0,30),SceneryArt.BAMBOO,Color("5a4a5a").lerp(Color.WHITE,lit))
	SceneryArt.glow(self,Vector2.ZERO,22,Color(1,.95,.7,.42*lit))
	# The mark that says: strike me from above.
	if lit>=1.0:
		var nod: float=snappedf(sin(clock*4.0)*2.0,1.0)
		for k in 4: draw_rect(Rect2(-7+k*2,-46+nod+k*2,14-k*4,2),Color(1,.95,.75,.6))
