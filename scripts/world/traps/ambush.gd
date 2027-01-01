extends RoadTrap
## An ambush: talismans close the road on both sides, and foes come in waves out of the smoke. Once
## the last one falls the road opens for good, and he catches his breath: a health seal, a Healing
## Breath and some Ki.
##   id "grove", width 700 (from its position to the right), waves [[["bandit",Vector2(..)],..],..]
const SMOKE: float=.75
var state: String="wait"
var since: float=0.0
var wave: int=0
var foes: Array=[]
var walls: Array=[]

func build() -> void:
	z_index=1
	if Progress.flags.has("ambush_"+str(opt("id",""))): state="done"

func on_screen(_margin: float=0.0) -> bool: return state!="done" and near(1500.0)

func running() -> bool: return state in ["smoke","fight"]

func tick(delta: float) -> void:
	if state in ["done","over"]: return
	since+=delta
	var width: float=float(opt("width",700.0))
	match state:
		"wait":
			var p=ronin()
			if p==null or not p.is_on_floor() or absf(p.position.y-position.y)>170.0: return
			if p.position.x>position.x+90.0 and p.position.x<position.x+width-90.0: _close(p)
		"smoke":
			if since>=SMOKE: _arrive()
		"fight":
			for foe in foes:
				if is_instance_valid(foe) and not foe.health.dead: return
			wave+=1
			if wave<opt("waves",[]).size(): _smoke()
			else: _open()

func _close(p) -> void:
	for x in [position.x-12.0,position.x+float(opt("width",700.0))-12.0]:
		var wall=room.seal_road(Rect2(x,room.SKY,24,position.y+20.0-room.SKY))
		walls.append(wall)
	# A fall inside must bring him back inside.
	if p.safe_position.x<position.x+60.0 or p.safe_position.x>position.x+float(opt("width",700.0))-60.0: p.safe_position=p.position
	Sound.play("gate_close",-5)
	room.ambush_began.emit(str(opt("id","")))
	_smoke()

func _smoke() -> void:
	state="smoke"
	since=0.0
	foes.clear()
	for spec in opt("waves",[])[wave]:
		if fx()!=null: fx().ring(spec[1]+Vector2(0,-30),Color("d8432f"),54,SMOKE)
	Sound.play("ghost_wail",-16,.8)

func _arrive() -> void:
	state="fight"
	since=0.0
	for spec in opt("waves",[])[wave]:
		var foe=room.spawn_enemy(spec[0],spec[1])
		# They have come for him: nobody stands around or sleeps.
		if foe.kind=="komainu": foe.state="rest"
		foe.home=spec[1]
		foes.append(foe)
		if fx()!=null: fx().dust(spec[1],0,9,1.4)

func _open() -> void:
	state="over"
	for wall in walls: wall.queue_free()
	walls.clear()
	Progress.set_flag("ambush_"+str(opt("id","")))
	Sound.play("awaken",-9)
	room.ambush_won.emit(str(opt("id","")))

func paint() -> void:
	if not running(): 
		return
	for side in 2:
		var x: float=0.0 if side==0 else float(opt("width",700.0))
		SceneryArt.glow(self,Vector2(x,-150),150,Color(1,.25,.18,.20+.06*sin(clock*5)))
		for k in 16:
			var fade: float=1.0-k/16.0
			var y: float=-14-k*36+sin(clock*2.2+k)*2.0
			draw_line(Vector2(x,y+18),Vector2(x,y-18),Color(1,.35,.25,.6*fade),2)
			if k%2==0: SceneryArt.piece(self,"talisman",Vector2(x+sin(clock*3.0+k)*1.5,y+13),SceneryArt.BAMBOO,Color(1,1,1,fade))
	if state=="smoke":
		var part: float=since/SMOKE
		for spec in opt("waves",[])[wave]:
			var at: Vector2=spec[1]-position
			for k in 9:
				var angle: float=k*TAU/9+clock*2.0
				SceneryArt.frame(self,"puff",at+Vector2(cos(angle)*22,-8+sin(angle)*26).round(),SceneryArt.BAMBOO,(k+int(clock*8.0))%2,3,Color(1,1,1,minf(1.0,part*2.5)))
			for x: float in [-6.0,6.0]:
				draw_rect(Rect2(at+Vector2(x-2,-46),Vector2(4,3)),Color("ff4a36",part))
				SceneryArt.glow(self,at+Vector2(x,-45),12,Color(1,.3,.2,.6*part))
