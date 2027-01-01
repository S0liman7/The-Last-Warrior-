extends ArtEffect
## Returning Blade: his short sword, thrown. It cuts whoever it passes on the way out, hangs in the
## air for a moment, and cuts deeper on the way back to his hand.
var phase: String="out"
var start: float=0.0
var speed: float=0.0
var hang: float=0.0
var spin: float=0.0

func _ready() -> void:
	super()
	position+=Vector2(facing*20,-36)
	start=position.x
	speed=n.speed
	Sound.play("kunai",-4,.8)

func busy() -> bool: return true

func _physics_process(delta: float) -> void:
	age+=delta
	spin+=delta*facing*(26.0 if phase!="hang" else 34.0)
	if not is_instance_valid(ronin) or ronin.get_parent()!=get_parent():
		queue_free()
		return
	match phase:
		"out":
			# It slows down the further it goes.
			var left: float=1.0-absf(position.x-start)/float(n.reach)
			var step: float=facing*speed*clampf(left+.18,.2,1.0)*delta
			if left<=.02 or wall_between(position,position+Vector2(step+facing*14.0,0)):
				phase="hang"
				struck.clear()
			else: position.x+=step
			_cut({"damage":n.damage,"stagger":n.stagger,"push":60.0})
		"hang":
			hang+=delta
			if hang>.1:
				phase="back"
				struck.clear()
				Sound.play("kunai",-10,.65)
		"back":
			var home: Vector2=ronin.position+Vector2(0,-34)
			position=position.move_toward(home,speed*minf(1.5,.5+hang*2.0)*delta)
			hang+=delta
			_cut({"damage":n.back_damage,"stagger":n.back_stagger,"push":-90.0})
			if position.distance_to(home)<16.0:
				Sound.play("grab",-12,1.4)
				queue_free()
	clear_shots(Rect2(position-Vector2(16,16),Vector2(32,32)))
	queue_redraw()

func _cut(blow: Dictionary) -> void:
	if strike(circle(18),position,blow)>0: Sound.play("katana_hit",-10,1.2)

func _draw() -> void:
	# A wheel of light, and the blade turning in it: eight pictures for one turn.
	draw_arc(Vector2.ZERO,22,spin,spin+2.2,12,Color(1,.92,.95,.6),3)
	draw_arc(Vector2.ZERO,22,spin+PI,spin+PI+2.2,12,Color(light,.6),3)
	BlowArt.draw(self,"sword",int(round(spin/TAU*8.0)),Vector2.ZERO)
