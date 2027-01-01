extends "res://tests/combat_case.gd"
## Enemies that fall: the last cut throws the body the way it was cut, it strikes the ground, lies
## still and fades. Heavy bodies only topple, a ghost has no body, and nothing ever lies on air.

func checks() -> void:
	label="FALL"
	know_all()
	await the_last_cut()
	await both_ways()
	await which_cut()
	await how_heavy()
	await at_a_wall()
	await over_an_edge()
	await the_ghost()
	await he_falls_too()
	await his_own_numbers()

## An enemy that waits with one health point left.
func victim(kind: String,at: Vector2) -> Node:
	var foe=game.room.spawn_enemy(kind,at)
	foe.profile=foe.profile.duplicate()
	foe.profile.awareness=0.0
	foe.profile.patrol_speed=0.0
	await frames(6)
	foe.state="rest"
	foe.health.configure(1)
	return foe

## The last blow, without the ronin: `slant` is the angle of the cut, `push` how hard it is.
func strike(foe: Node,way: float,push: float=140.0,slant: float=22.0) -> void:
	var hit:=HitData.make(5,Vector2(way,0),p,true)
	hit.guard_break=true
	hit.knockback=push
	hit.mark_angle=slant
	foe.get_node("Hurtbox").take_hit(hit)

## Follows a body until it lies still: how far it went, and how high (px).
func flight(foe: Node) -> Vector2:
	var from: Vector2=foe.position
	var top: float=from.y
	for tick in 240:
		if foe.lying>0.0: break
		await physics_frame
		top=minf(top,foe.position.y)
	return Vector2(foe.position.x-from.x,from.y-top)

func the_last_cut() -> void:
	await stand(300)
	var foe=await victim("bandit",Vector2(350,640))
	await tap("attack")
	await until(func() -> bool: return foe.health.dead,20)
	check(foe.health.dead and foe.velocity.x>0.0 and foe.velocity.y<0.0,"The last cut throws the bandit back and off his feet")
	check(foe.collision_layer==0 and foe.get_node("Hurtbox").collision_layer==0,"...nobody bumps into the body, and no cut meets it any more")
	await frames(3)
	check(foe.tilt>0.0 and foe.tilt<1.0 and not foe.fallen,"...it turns over while it flies")
	await until(func() -> bool: return foe.fallen,90)
	var dust: Array=game.room.fx.bits.filter(func(bit: Dictionary) -> bool: return bit.kind=="dust")
	check(foe.fallen and foe.is_on_floor() and not dust.is_empty(),"It strikes the ground in a cloud of dust")
	await until(func() -> bool: return foe.lying>0.0,90)
	var still: Vector2=foe.position
	check(absf(still.y-640.0)<1.0 and foe.tilt==1.0 and still.x>370.0,"...and comes to lie flat on it (%.0f px further on)" % (still.x-350.0))
	await frames(int(foe.lie_time*60)-4)
	check(foe.position.distance_to(still)<1.0 and foe.faded()==0.0,"It lies still for a while, whole")
	var drawn: Array=[]
	foe.get_node("Visual").draw.connect(func() -> void: drawn.append(1))
	await frames(24)
	check(foe.faded()>.2 and foe.faded()<1.0 and foe.get_node("Visual").dissolve>.2,"...then it fades")
	check(foe.at_rest() and drawn.is_empty(),"...without being drawn again, which would cost time")
	await frames(int(foe.fade_time*60)+10)
	check(not is_instance_valid(foe),"...and is gone")

func both_ways() -> void:
	await stand(950)
	p.facing=-1
	var foe=await victim("bandit",Vector2(900,640))
	await tap("attack")
	await until(func() -> bool: return foe.health.dead,20)
	var went: Vector2=await flight(foe)
	check(went.x<-20.0 and foe.fall_way==-1.0,"Cut from the other side it falls to the other side (%.0f px)" % went.x)
	await clear_enemies()

func which_cut() -> void:
	await stand(300)
	var foe=await victim("bandit",Vector2(350,640))
	await aimed("ui_up","attack")
	await until(func() -> bool: return foe.health.dead,20)
	var high: Vector2=await flight(foe)
	await clear_enemies()
	foe=await victim("bandit",Vector2(850,640))
	strike(foe,1.0)
	var flat: Vector2=await flight(foe)
	await clear_enemies()
	foe=await victim("bandit",Vector2(750,640))
	strike(foe,1.0,330.0,34.0)
	var far: Vector2=await flight(foe)
	await clear_enemies()
	check(high.y>flat.y*2.0 and absf(high.x)<absf(far.x),"A rising cut throws it high (%.0f px), a side cut along the ground (%.0f px)" % [high.y,flat.y])
	check(far.x>flat.x*1.5,"...and the third cut much further than the first (%.0f and %.0f px)" % [far.x,flat.x])

func how_heavy() -> void:
	var went: Dictionary={}
	for kind: String in ["wolf","bandit","monk","oni_guard"]:
		var foe=await victim(kind,Vector2(1010,640))
		strike(foe,-1.0,330.0,34.0)
		went[kind]=-(await flight(foe)).x
		if kind=="oni_guard": check(foe.fallen and foe.tilt==1.0 and foe.position.y<641.0,"An oni guard topples like a tree where he stands (%.0f px)" % went[kind])
		await clear_enemies()
	check(went.wolf>went.bandit and went.bandit>went.monk and went.monk>went.oni_guard and went.oni_guard<30.0,"The lighter the body, the further it flies: wolf %.0f, bandit %.0f, monk %.0f, oni guard %.0f px" % [went.wolf,went.bandit,went.monk,went.oni_guard])

func at_a_wall() -> void:
	var wall:=StaticBody2D.new()
	var shape:=CollisionShape2D.new()
	shape.shape=RectangleShape2D.new()
	shape.shape.size=Vector2(40,300)
	wall.position=Vector2(870,500)
	wall.add_child(shape)
	game.room.add_child(wall)
	var foe=await victim("bandit",Vector2(790,640))
	strike(foe,1.0,330.0,-24.0)
	var nearest: float=0.0
	for tick in 90:
		await physics_frame
		nearest=maxf(nearest,foe.position.x)
	check(foe.fallen and nearest<=840.0 and foe.position.x<nearest-6.0,"Thrown against a wall it bounces off (%.0f px back)" % (nearest-foe.position.x))
	wall.queue_free()
	await clear_enemies()

func over_an_edge() -> void:
	# A shelf in the dojo's air: the body comes over its edge and must not hang there.
	var shelf:=StaticBody2D.new()
	var shape:=CollisionShape2D.new()
	shape.shape=RectangleShape2D.new()
	shape.shape.size=Vector2(200,20)
	shelf.position=Vector2(250,460)
	shelf.add_child(shape)
	game.room.add_child(shelf)
	for start: float in [335.0,342.0,300.0]:
		var foe=await victim("bandit",Vector2(start,450))
		strike(foe,1.0,70.0,60.0)
		await flight(foe)
		var on_shelf: bool=foe.position.y<451.0
		check((on_shelf and foe.position.x<=350.0) or absf(foe.position.y-640.0)<1.0,"A body thrown from x %d lies on something: %s" % [start,"the shelf" if on_shelf else "it slipped off, down to the floor"])
		await clear_enemies()
	shelf.queue_free()
	await frames(2)

func the_ghost() -> void:
	var foe=await victim("yurei",Vector2(600,560))
	foe.fade=1.0
	strike(foe,1.0)
	await frames(24)
	check(foe.faded()>.3 and not foe.fallen and foe.position.x>600.0,"A ghost has no body: it is blown away at once, the way it was cut")
	await frames(30)
	check(not is_instance_valid(foe),"...and is gone")

func he_falls_too() -> void:
	await stand(300)
	var foe=await victim("bandit",Vector2(400,640))
	strike(foe,1.0,140.0,-24.0)
	await frames(3)
	game.room.abort_enemies()
	await until(func() -> bool: return foe.fallen,60)
	check(foe.fallen and foe.is_on_floor(),"When the ronin falls at that moment, the body does not hang in the air")
	await clear_enemies()

func his_own_numbers() -> void:
	var foe=await victim("bandit",Vector2(600,640))
	foe.lie_time=.1
	foe.fade_time=.1
	foe.fall_share=0.0
	strike(foe,1.0)
	await flight(foe)
	check(absf(foe.position.x-600.0)<2.0,"With no throw set in the Inspector the body falls where it stood")
	await frames(16)
	check(not is_instance_valid(foe),"...and with short times it is gone sooner")
