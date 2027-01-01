extends SkillState
## Whirlwind: he spins with the blade held out. Every turn is a swing of its own and strikes each foe around him
## once. Light foes near by are drawn in, and nobody who is in the air falls while he spins, he himself neither
## (a guardian that has been launched is held there like anybody else).
## He can walk slowly all the while. A blow that reaches him ends it.
## Share of his running speed that the keys give him on the ground and in the air.
@export_range(0.0,1.0) var steering: float=0.5
@export_range(0.0,1.0) var air_steering: float=0.3
## Foes are drawn in only if their feet are no further than this above or below his (px).
@export var pull_height: float=76.0
## Turns he has begun, and whether the last one is over.
var turns: int=0
var over: bool=false
## The side he looked to when it began.
var first: int=1

func enter(previous: String,data: Dictionary) -> void:
	super(previous,data)
	turns=0
	over=false
	player.visual.play_anim(&"attack_2",true)
	player.visual.pause()

func physics_update(delta: float) -> void:
	var p=player
	var into: float=elapsed-cut.startup
	match part():
		"startup":
			brake(delta)
			hover(delta)
			turn()
			_gather(0.0)
		"active":
			p.run(delta,steering if p.is_on_floor() else air_steering,false)
			hover(delta)
			if turns<cut.blows and into>=turns*turn_time(): _next_turn()
			_gather(delta)
			_show(into/turn_time())
		"recovery":
			if not over: _end()
			brake(delta)
			p.fall(delta)
			if leave(into-cut.active): return
			if into-cut.active>=cut.recovery: settle()

func turn_time() -> float: return cut.active/cut.blows

## The blade starts on its way round again: a new swing.
func _next_turn() -> void:
	var p=player
	turns+=1
	if turns==1:
		first=p.facing
		spend()
	p.katana.deactivate()
	var hit:=blow()
	hit.outward=true
	hit.patient=true
	if turns==cut.blows: hit.freeze=cut.last_freeze
	p.katana.activate(cut.hitbox_offset,cut.hitbox_size,hit)
	if p.is_on_floor(): p.scuffed.emit(1.0 if turns%2==0 else -1.0,.5)
	Sound.play(cut.sound,-9,cut.pitch+turns*.04)

## The light ones are drawn in until they stand at arm's length; whoever is in the air stays there. (While he
## draws back he only keeps them up.)
func _gather(delta: float) -> void:
	var p=player
	for foe in p.get_tree().get_nodes_in_group("enemies")+p.get_tree().get_nodes_in_group("boss"):
		if not foe.has_method("draw_in") or foe.get_parent()!=p.get_parent(): continue
		var apart: Vector2=foe.position-p.position
		if absf(apart.x)<=cut.pull_reach and absf(apart.y)<=pull_height: foe.draw_in(p.position,p.feel.arm_length,cut.pull*delta)

func _show(turned: float) -> void:
	var p=player
	p.visual.play_anim(&"heavy_attack")
	p.visual.pause()
	p.visual.frame=2
	p.visual.other_side=fmod(turned,1.0)>=.5
	p.effects.whirl(turned,first,p.katana.box())

## He comes to rest with his face to the nearest of them, or to where he wants to go.
func _end() -> void:
	var p=player
	over=true
	p.visual.other_side=false
	var nearest: float=INF
	for area in p.feel.foes_in(p.katana.box()):
		var apart: float=area.global_position.x-p.global_position.x
		if absf(apart)>=absf(nearest): continue
		nearest=apart
	if p.input_x()!=0: p.facing=int(p.input_x())
	elif not is_inf(nearest) and nearest!=0.0: p.facing=int(signf(nearest))
	p.katana.deactivate()
	p.visual.play_anim(&"attack_2",true)
	p.visual.frame=8

func exit() -> void:
	super()
	player.visual.other_side=false
