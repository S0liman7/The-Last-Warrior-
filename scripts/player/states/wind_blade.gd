extends SkillState
## Wind Blade (the skill button): a wave of wind leaves his sword and flies straight ahead (wind_wave.gd). It
## leaves the blade a moment into the swing; until then up or down still turns the press into a kunai or a
## breath, and nothing has been spent. In the air he hangs for a moment while it flies.
const WAVE:=preload("res://scripts/wind_wave.gd")
## Share of his running speed that the keys give him in the air.
@export_range(0.0,1.0) var steering: float=0.6

func enter(previous: String,data: Dictionary) -> void:
	super(previous,data)
	var p=player
	p.velocity.x*=.2
	p.visual.play_anim(cut.animation if p.is_on_floor() else &"attack_air",true)

func physics_update(delta: float) -> void:
	var p=player
	if p.is_on_floor() or p.hang_left>0.0 or not spent: brake(delta)
	else: p.run(delta,steering,false)
	if not spent:
		hover(delta)
		turn()
		var meant: String=_skill_move(p.aim_of("skill"),not p.is_on_floor())
		if meant!="WindBlade":
			if not _ki_move(p.presses.answered.get("skill"),meant): settle()
		elif elapsed>=maxf(cut.startup,p.aim_grace): _send()
		return
	p.fall(delta)
	var rest: float=elapsed-cut.startup-cut.active
	if leave(rest): return
	if rest>=cut.recovery: settle()

func _send() -> void:
	var p=player
	spend()
	if not p.is_on_floor(): p.hang_left=maxf(p.hang_left,cut.hang_time)
	var hit:=blow()
	hit.kind="wind"
	var wave=WAVE.new()
	wave.hit=hit
	wave.size=cut.hitbox_size
	wave.direction=p.facing
	wave.speed=cut.speed
	wave.left=cut.distance
	wave.source=p
	wave.position=p.position+Vector2(cut.hitbox_offset.x*p.facing,cut.hitbox_offset.y)
	p.get_parent().add_child(wave)
	Sound.play(cut.sound,-6,cut.pitch)

## (The wave does the cutting: his own part is over when it has left the sword.)
func part() -> String: return "recovery" if spent else "startup"
func stands_firm() -> bool: return false
