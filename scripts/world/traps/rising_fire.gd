extends RoadTrap
## The fire that climbs the keep behind him. It wakes when he has passed `wake_y`, rises steadily,
## and waits a little when he is far ahead. When it catches him he loses a seal, stands on the last
## safe floor again, and the fire falls back.
##   size Vector2(1300,0) (its width), wake_y 1000, stop_y 480, speed 58
const FALL_BACK: float=300.0
const LEASH: float=430.0
var awake: bool=false
var top: float=0.0
var start: float=0.0

func build() -> void:
	z_index=3
	start=position.y
	top=start

func on_screen(_margin: float=0.0) -> bool: return true

func tick(delta: float) -> void:
	var p=ronin()
	if p==null: return
	var width: float=Vector2(opt("size",Vector2(1300,0))).x
	var inside: bool=p.position.x>position.x-20 and p.position.x<position.x+width+20
	if not awake:
		if inside and p.position.y<float(opt("wake_y",1000.0)) and p.is_on_floor():
			awake=true
			top=minf(start,p.position.y+FALL_BACK+60.0)
			Sound.play("fire_burst",-6,.7)
			room.announcement.emit("The fire is climbing. Do not stand still.")
		return
	# He is through: it burns on below, and no longer follows.
	var ahead: float=top-p.position.y
	var pace: float=float(opt("speed",58.0))*(1.0 if ahead<LEASH else 2.4)
	top=maxf(float(opt("stop_y",480.0)),top-pace*delta)
	if inside and p.position.y>top+6.0 and p.health.immune_left<=0:
		p.hazard_return()
		top=minf(start,maxf(top,p.safe_position.y+FALL_BACK))

## The painted front of the fire: four frames, each a row this high (dots).
const CREST:=Vector2(64,44)

func paint() -> void:
	var size: float=Vector2(opt("size",Vector2(1300,0))).x
	var level: float=round(top-position.y)
	if not awake: return
	var bottom: float=room.room_size.y-position.y+20.0
	# Only the part near the ronin is drawn; the pattern stays where it is.
	var who=room.get_node_or_null("Player")
	var from: float=clampf(snappedf((who.position.x-position.x if who!=null else 0.0)-800.0,128.0),0.0,size)
	var wide: float=minf(size-from,1920.0)
	if wide<=0: return
	SceneryArt.part(self,"fire_deep",Vector2(from,level+30),Rect2(0,clock*9.0,wide*.5,maxf(0.0,bottom-level-30)*.5),SceneryArt.BAMBOO)
	draw_rect(Rect2(from,level+90,wide,maxf(0.0,bottom-level-90)),Color(.2,.02,.02,.35))
	draw_rect(Rect2(from,level-64,wide,70),Color(1,.45,.12,.08))
	draw_rect(Rect2(from,level-34,wide,40),Color(1,.45,.12,.10))
	for layer in 2:
		# A darker front behind, a bright one before it, moving against each other.
		var step: int=int(clock*11.0)+layer*2
		var drift: float=round(clock*(9.0 if layer==0 else -14.0))
		SceneryArt.part(self,"fire_crest",Vector2(from,level-46+layer*8),Rect2(drift+layer*23,(step%4)*CREST.y,wide*.5,CREST.y),SceneryArt.BAMBOO,Color(.86,.62,.55) if layer==0 else Color.WHITE)
	for k in 26:
		var rise: float=fposmod(clock*(.35+.03*(k%5))+k*.173,1.0)
		draw_rect(Rect2(Vector2(from+fposmod(k*317.0+sin(clock+k)*20.0,wide),level-20-rise*150).snapped(Vector2(2,2)),Vector2(4,4) if k%4==0 else Vector2(2,2)),Color(1,.75-.3*rise,.3,1.0-rise))
