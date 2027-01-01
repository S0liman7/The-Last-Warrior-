extends "res://tests/combat_case.gd"
## The slash: a white crescent with a coloured edge that covers exactly what the blade can cut, for
## exactly as long; and the mark, the ink and the sparks where it lands.
var shapes=load("res://scripts/player/blade_art.gd")

func checks() -> void:
	label="SLASH"
	know_all()
	await every_cut()
	await on_the_run()
	await burns_out()
	await inspector()
	await marks()
	await no_mark()

## True when the crescent on the screen and the hitbox are the same rectangle.
func same() -> bool:
	if p.effects.slashes.size()!=1: return false
	var seen: Rect2=shapes.bounds(p.effects.crescent_of(p.effects.slashes[0]))
	var cuts: Rect2=p.katana.box()
	return seen.position.distance_to(cuts.position)<.5 and seen.end.distance_to(cuts.end)<.5

## Starts one cut and follows it: [ticks the blade was out, ticks the crescent matched it].
func follow(limit: int=60) -> Array:
	var out: int=0
	var fits: int=0
	for tick in limit:
		await physics_frame
		if p.katana.active:
			out+=1
			if same(): fits+=1
		elif out>0: break
	return [out,fits]

func every_cut() -> void:
	for side in [1,-1]:
		for index in 3:
			await stand(300 if side>0 else 440)
			p.facing=side
			p.combo_next="Cut%d" % (index+1)
			p.combo_left=1.0 if index>0 else 0.0
			press("attack")
			var seen: Array=await follow()
			release("attack")
			check(seen[0]>=4 and seen[1]==seen[0],"Cut %d to the %s: the crescent is the hitbox, for all of its %d frames" % [index+1,"right" if side>0 else "left",seen[0]])
	var moves: Dictionary={
		"The cut in the air":func() -> void:
			await tap("jump")
			await frames(8)
			press("attack"),
		"The Rising Cut":func() -> void:
			press("ui_up")
			press("attack"),
		"The Falling Cut":func() -> void:
			p.reset_at(Vector2(300,420))
			await frames(2)
			press("ui_down")
			press("attack"),
		"The Iaido Strike":func() -> void:
			p.ki=100
			press("heavy")
			await frames(16)
			release("heavy")}
	for name in moves:
		await stand(300)
		await moves[name].call()
		var seen: Array=await follow()
		check(seen[0]>=4 and seen[1]==seen[0],"%s too (%d frames)" % [name,seen[0]])
		release_all()
		await until(func() -> bool: return p.is_on_floor() and p.fsm.state_name=="Idle",90)

func on_the_run() -> void:
	await stand(140)
	press("move_right")
	await frames(20)
	press("attack")
	await until(func() -> bool: return p.katana.active,12)
	var from: float=p.effects.slashes[0].box.position.x
	var seen: Array=await follow()
	check(seen[0]==seen[1] and p.effects.slashes[0].box.position.x>from+10,"On the run it goes with him (%.0f px)" % (p.effects.slashes[0].box.position.x-from))
	release_all()
	await frames(20)

func burns_out() -> void:
	await stand(300)
	press("attack")
	await until(func() -> bool: return p.katana.active,12)
	release("attack")
	var whole: float=shapes.bounds(p.effects.crescent_of(p.effects.slashes[0])).get_area()
	await until(func() -> bool: return not p.katana.active,12)
	var place: Rect2=p.effects.slashes[0].box
	await frames(3)
	check(not p.effects.slashes.is_empty() and not p.effects.slashes[0].live and shapes.bounds(p.effects.crescent_of(p.effects.slashes[0])).get_area()<whole*.95 and p.effects.slashes[0].box==place,"When the blade can no longer cut, the crescent stays behind and burns away from its tail")
	await frames(6)
	check(p.effects.slashes.is_empty(),"...and is gone within a tenth of a second")
	await stand(300)
	p.effects.slashes.clear()
	press("attack")
	await until(func() -> bool: return p.katana.active,12)
	release("attack")
	p.cancel_actions(true)
	check(p.effects.slashes.is_empty(),"A cut that is broken off leaves nothing behind")

func inspector() -> void:
	var first=p.fsm.get_state("Cut1")
	var kept=first.cut
	first.cut=kept.duplicate()
	first.cut.hitbox_size=Vector2(150,70)
	first.cut.hitbox_offset=Vector2(80,-40)
	await stand(300)
	press("attack")
	var seen: Array=await follow()
	release("attack")
	check(seen[0]>=4 and seen[0]==seen[1],"A longer hitbox in the Inspector makes a longer crescent")
	first.cut=kept
	# White inside, his own colour round it.
	var edges: Array=shapes.crescent(-1.0,1.0,Rect2(0,0,80,50),1,.6)
	var white: Rect2=shapes.bounds(shapes.within(edges,3.0))
	check(white.end.x<=77.5 and white.size.y<=50.0 and white.size.x>40,"The white body lies inside an edge of 3 px")
	check(p.effects.slash_colour==p.visual.identity.slash and p.effects.slash_edge>=2.0,"...in the crimson of the look he wears")

func marks() -> void:
	var fx=game.room.fx
	var slants: Array=[]
	for index in 3:
		await stand(300)
		var foe=spawn("bandit",350)
		foe.health.configure(20)
		await frames(3)
		p.combo_next="Cut%d" % (index+1)
		p.combo_left=1.0 if index>0 else 0.0
		p.effects.marks.clear()
		fx.clear()
		press("attack")
		await until(func() -> bool: return not p.effects.marks.is_empty(),20)
		release("attack")
		var mark: Dictionary=p.effects.marks[0] if not p.effects.marks.is_empty() else {"at":Vector2.ZERO,"angle":0.0}
		var body:=Rect2(foe.position+Vector2(-22,-66),Vector2(44,68))
		var ink: Array=fx.bits.filter(func(bit: Dictionary) -> bool: return bit.kind=="ink")
		slants.append(rad_to_deg(mark.angle))
		check(p.effects.marks.size()==1 and body.has_point(mark.at) and p.katana.box().has_point(mark.at) and ink.size()==p.feel.ink_drops,"Cut %d leaves its mark where the blade met the body, and %d drops of ink" % [index+1,ink.size()])
		if index==2:
			var floors: bool=true
			var blots: int=0
			for tick in 60:
				await physics_frame
				for bit in fx.bits:
					if bit.kind!="ink": continue
					if bit.at.y>640.5: floors=false
					if bit.velocity==Vector2.ZERO: blots=maxi(blots,1)
			check(floors and blots>0,"The ink falls, and stays on the floor as blots")
			await frames(30)
			check(p.effects.marks.is_empty() and fx.bits.filter(func(bit: Dictionary) -> bool: return bit.kind=="ink").is_empty(),"...until it has dried")
		await clear_enemies()
	check(slants[0]>10 and slants[1]<-10 and slants[2]>25,"The first mark falls, the second rises, the third falls hard (%d, %d, %d degrees)" % slants)
	# To the left everything is mirrored.
	await stand(400)
	p.facing=-1
	var left=spawn("bandit",350)
	left.health.configure(20)
	await frames(3)
	p.effects.marks.clear()
	press("attack")
	await until(func() -> bool: return not p.effects.marks.is_empty(),20)
	release("attack")
	check(p.effects.marks.size()==1 and Vector2.from_angle(p.effects.marks[0].angle).x<-.5 and Vector2.from_angle(p.effects.marks[0].angle).y>0,"To the left the mark is mirrored")
	await clear_enemies()

func no_mark() -> void:
	await stand(300)
	await frames(30)
	p.effects.marks.clear()
	await tap("attack")
	await frames(16)
	check(p.effects.marks.is_empty(),"A cut into the air leaves no mark")
	await stand(300)
	var monk=spawn("monk",356)
	await frames(4)
	await tap("attack")
	await frames(12)
	check(p.effects.marks.is_empty(),"Nor does one that a guard has stopped: that one rings")
	monk.queue_free()
