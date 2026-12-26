extends Control
## The movement panel (F3): what the ronin's controller knows at this moment, for tuning and for
## explaining the code. It only reads the player.
const ROW: float=19.0
const WIDTH: float=286.0
var font: Font=ThemeDB.fallback_font

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	visible=false

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F3:
		visible=not visible
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if visible: queue_redraw()

## The rows shown: name, value as text, and how full its bar is (-1: no bar).
func rows(p: Node) -> Array:
	return [
		["State",p.fsm.state_name,-1.0],
		["Animation","%s  %d" % [p.visual.animation,p.visual.frame+1],-1.0],
		["Speed","%d, %d px/s" % [p.velocity.x,p.velocity.y],absf(p.velocity.x)/p.dash_speed],
		["On the ground","yes" if p.is_on_floor() else "no",-1.0],
		["Gravity","%d px/s²" % p.pull(),-1.0],
		["Coyote timer","%.2f s" % maxf(0.0,p.coyote),p.coyote/p.coyote_time],
		["Jump buffer","%.2f s" % maxf(0.0,p.jump_buffer),p.jump_buffer/p.jump_buffer_time],
		["Wall coyote","%.2f s" % maxf(0.0,p.wall_coyote),p.wall_coyote/p.wall_coyote_time],
		["Dash","ready" if p.dash_ready() else "used",1.0-p.dash_cooldown_left/p.dash_cooldown],
		["Wind","%d px/s" % p.wind,-1.0],
	]

func _draw() -> void:
	var p=get_tree().get_first_node_in_group("player")
	if not is_instance_valid(p) or p.fsm==null: return
	var lines: Array=rows(p)
	draw_rect(Rect2(0,0,WIDTH,ROW*lines.size()+14),Color(.03,.04,.06,.82))
	for index in lines.size():
		var y: float=7+index*ROW
		var fill: float=clampf(lines[index][2],0.0,1.0)
		if fill>0: draw_rect(Rect2(118,y+2,(WIDTH-126)*fill,ROW-4),Color("4f7f78"))
		draw_string(font,Vector2(10,y+14),lines[index][0],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("9dafba"))
		draw_string(font,Vector2(124,y+14),str(lines[index][1]),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("dee7e3"))
