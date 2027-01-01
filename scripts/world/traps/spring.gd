extends RoadTrap
## Something that throws him up when he lands on it: a bent bamboo, a temple drum, a great lotus
## leaf, a snowy bough, a war drum. Walking over it does nothing; a Falling Cut onto it throws him
## higher still. His second jump and dash are ready again.
##   lift 900 (px/s; 900 is about 225 px high, 1000 about 280)
const HARD: float=1.12
const WIDE: float=36.0
var squash: float=0.0
var swing: float=0.0

func tick(delta: float) -> void:
	squash=move_toward(squash,0.0,delta*2.6)
	swing+=delta
	var p=ronin()
	if p==null or p.velocity.y<60.0 or absf(p.position.x-position.x)>WIDE: return
	if p.position.y<position.y-20.0 or p.position.y>position.y+8.0: return
	launch(p)

func launch(p) -> void:
	var lift: float=float(opt("lift",900.0))
	if p.fsm.state_name=="FallingCut": lift*=HARD
	squash=1.0
	swing=0.0
	p.refresh_air_moves()
	p.effects.spring(p.global_position)
	p.fsm.change("Jump",{"bounce":lift})
	Sound.play("heavy_slam" if region in [1,4] else "jump",-13 if region in [1,4] else -5,1.5 if region in [1,4] else .75)
	if fx()!=null: fx().dust(position,0,5,1.1)

func paint() -> void:
	# At rest, half pressed, pressed: it shivers until it is still again.
	var press: float=squash*squash*absf(cos(swing*16.0))
	SceneryArt.frame(self,"spring_%d" % clampi(region,0,SceneryArt.CASTLE),Vector2(0,2),SceneryArt.BAMBOO,0 if press<.2 else 1 if press<.6 else 2,3)
	if squash>.4 and region in [1,4]: draw_arc(Vector2(0,-28),30+60*(1.0-squash),PI,TAU,16,Color(1,1,1,squash*.5),2)
	if squash>.5: for x: float in [-30.0,30.0]: draw_rect(Rect2(x-1,-62,2,26),Color(1,1,1,squash-.4))
