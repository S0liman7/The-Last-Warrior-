extends RoadTrap
## A gate that a bell opens for a few seconds. It never closes on anyone, and from its far side it
## opens by itself, so nobody is ever shut in. A thread of talismans above it keeps him from leaping
## over.
##   gate "a", height 190, free 1 (the side it opens from by itself: 1 right, -1 left, 0 neither)
const WIDTH: float=26.0
## The painted lattice is this many dots wide.
const GRID: float=15.0
var open_left: float=0.0
var open_for: float=1.0
## 0 shut .. 1 open.
var lift: float=0.0
var body: StaticBody2D
var collider: CollisionShape2D

func build() -> void:
	var top: float=room.SKY-position.y
	body=StaticBody2D.new()
	body.collision_layer=1
	body.collision_mask=0
	body.add_to_group("sealed")
	collider=CollisionShape2D.new()
	var shape:=RectangleShape2D.new()
	shape.size=Vector2(WIDTH,-top)
	collider.shape=shape
	collider.position=Vector2(0,top*.5)
	body.add_child(collider)
	add_child(body)

func open(seconds: float) -> void:
	if open_left<=0 and lift<.5: sound("lever",-9)
	open_left=maxf(open_left,seconds)
	open_for=maxf(seconds,.01)

func is_open() -> bool: return collider.disabled

func tick(delta: float) -> void:
	open_left=maxf(0.0,open_left-delta)
	var free: float=float(opt("free",1.0))
	var p=ronin()
	if p!=null and free!=0 and absf(p.position.y-position.y)<240.0:
		var side: float=(p.position.x-position.x)*free
		if side>0 and side<130.0: open(.8)
	var wanted: float=1.0 if open_left>0 or _somebody_under() else 0.0
	var before: float=lift
	lift=move_toward(lift,wanted,delta*(5.0 if wanted>0 else 2.4))
	if before>0 and lift<=0: sound("gate_close",-12,1.2)
	var passable: bool=lift>.55
	if collider.disabled!=passable: collider.set_deferred("disabled",passable)

func _somebody_under() -> bool:
	if lift<=0: return false
	var around:=Rect2(position.x-WIDTH*.5-16,position.y-float(opt("height",190.0)),WIDTH+32,float(opt("height",190.0))+10)
	for body_in in get_tree().get_nodes_in_group("enemies")+get_tree().get_nodes_in_group("player"):
		if body_in.get_parent()==room and around.has_point(body_in.position+Vector2(0,-4)): return true
	return false

func paint() -> void:
	var height: float=float(opt("height",190.0))
	# The lattice slides up into its frame.
	var shown: float=snappedf(height*(1.0-lift*.9),2.0)
	SceneryArt.part(self,"gate_grid",Vector2(-15,-height),Rect2(0,height*lift*.45,GRID,shown*.5),land)
	if shown>20: SceneryArt.piece(self,"gate_shoe",Vector2(0,-height+shown),land)
	for side: float in [-1.0,1.0]: SceneryArt.post(self,side*24,-height-10,0,clampi(region,0,SceneryArt.CASTLE),land)
	SceneryArt.piece(self,"gate_lintel",Vector2(0,-height+2),land)
	if lift<.5:
		SceneryArt.piece(self,"talisman",Vector2(0,-height*.55+26),SceneryArt.BAMBOO)
		for k in 9:
			var fade: float=1.0-k/9.0
			draw_line(Vector2(0,-height-24-k*44),Vector2(0,-height-68-k*44),Color(1,.9,.6,.3*fade),2)
			if k%2==0: SceneryArt.piece(self,"talisman",Vector2(0,-height-36-k*44),SceneryArt.BAMBOO,Color(1,1,1,.85*fade))
	elif open_left>0:
		draw_rect(Rect2(-30,-height-36,60*clampf(open_left/open_for,0,1),4),Color("ffe08a"))
