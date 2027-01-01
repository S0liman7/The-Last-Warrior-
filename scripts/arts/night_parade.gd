extends ArtEffect
## Night Parade: the lantern goes up, and everything that walks at night runs past him and over his
## enemies. Every one of the ranks tramples a foe once.
var ranks: Array[Dictionary]=[]
var start: float=0.0

func _ready() -> void:
	super()
	start=position.x
	for k in int(n.ranks): ranks.append({"x":start-facing*(90.0+k*float(n.gap)),"y":position.y,"struck":[] as Array[int],"kind":k%4})
	position=Vector2.ZERO
	Sound.play("parade_bell",-3)
	Sound.play("drum",-5)

func _physics_process(delta: float) -> void:
	age+=delta
	var running: bool=false
	for rank in ranks:
		if absf(rank.x-start)>float(n.reach) and (rank.x-start)*facing>0.0: continue
		running=true
		rank.x+=facing*float(n.speed)*delta
		var down: float=ground_under(Vector2(rank.x,rank.y-60),150.0)
		if not is_nan(down): rank.y=move_toward(rank.y,down,500.0*delta)
		if (rank.x-start)*facing<10.0: continue
		struck=rank.struck
		strike(box(Vector2(56,70)),Vector2(rank.x,rank.y-35),n)
		clear_shots(Rect2(rank.x-34,rank.y-76,68,78),true)
		if int(age*60)%9==0 and fx()!=null: fx().dust(Vector2(rank.x,rank.y),facing,2,1.2)
	if not running: queue_free()
	queue_redraw()

## Four of the hundred demons: an umbrella on one leg, a lantern with a tongue, a drum with a face and a
## lady without one. They are the same who march for the Lord of the Parade, but pale: they are his guests.
const GUESTS: Array[String]=["kasa","chochin","drum","faceless"]
const PALE:=Color(.78,.74,1.0)

func _draw() -> void:
	for rank in ranks:
		var gone: float=clampf((absf(rank.x-start)-float(n.reach)+120.0)/120.0,0.0,1.0) if (rank.x-start)*facing>0.0 else 0.0
		var here: float=clampf(age*5.0,0.0,1.0)*(1.0-gone)
		if here<=0.0: continue
		var at:=Vector2(rank.x,rank.y-absf(sin(age*11.0+rank.kind))*9.0)
		for k in 3: draw_rect(Rect2((at+Vector2(-facing*(30+k*11),-46+k*15)).round(),Vector2(12,2)),Color(light,(.6-.15*k)*here))
		BlowArt.draw(self,GUESTS[rank.kind],int(age*13.0)+rank.kind,at,facing,Color(PALE,.9*here))
