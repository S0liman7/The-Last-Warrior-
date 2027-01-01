extends "res://scripts/samurai_enemy_visual.gd"
## The five champions: the figure of their kind, larger and in their own colours, with the things
## people know them by (a necklace of fangs, prayer beads, a wedding cap, a torn banner) and a
## faint glow in the colour of their health bar.

func _ready() -> void:
	super()
	use_identity(e.card.identity)
	shows_wear=true
	ghost_speed=420.0

func _dress() -> Dictionary:
	var o: Dictionary=super()
	if o.is_empty(): return o
	o.robe=e.info.robe
	o.robe_dark=e.info.robe_dark
	o.scale=e.size
	match e.who:
		"gonta":
			o.pants=Color("2b2226")
			o.hem=9.0
		"gankei":
			o.pants=Color("3a2c18")
			o.armor=Color("a8792c")
		"groom":
			o.pants=Color("3d4a5a")
			o.skin=Color("b4cdd8")
			o.hat="eboshi"
			o.face="none"
			o.wraps=Color("c9d6de")
			o.sash=Color("e6ecf0")
			o.hem=12.0
			o.erase("armor")
			o.erase("sode")
		"jubei":
			o.pants=Color("17161c")
			o.armor=Color("4a3a2a")
	return o

func _fur() -> Array: return [e.info.robe,e.info.robe_dark]
func _grown() -> float: return e.size if e.kind=="wolf" else 1.0

func _draw() -> void:
	var here: bool=is_instance_valid(e) and e.is_node_ready() and not e.health.dead
	if here: _glow()
	super()
	if here: _signs()

## Behind him: his glow, and on the ground the line a long dash will follow.
func _glow() -> void:
	draw_set_transform(Vector2.ZERO)
	var aura: Color=e.info.aura
	var middle: Vector2=e.profile.body_center
	var beat: float=.5+.5*sin(e.age*(5.0 if e.wounded else 2.4))
	var strength: float=(1.0 if e.engaged else .55)*(1.5 if e.wounded else 1.0)
	for k in 3: draw_colored_polygon(_dome(middle,(58-k*15)*e.size),Color(aura,(.035+.02*beat)*strength))
	for k in (7 if e.wounded else 4):
		var rise: float=fposmod(e.age*(.55 if e.wounded else .32)+k*.143,1.0)
		var at:=Vector2(sin(k*2.4+e.age)*24.0*e.size,-6.0-rise*78.0*e.size).floor()
		draw_rect(Rect2(at,Vector2(3,3) if k%2 else Vector2(2,2)),Color(aura.lightened(.2),(1.0-rise)*.75*strength))
	if e.state=="thrust_windup" and e.move in ["iai","rush"]:
		var full: float=clampf(e.clock/maxf(e.warning() if e.doing=="warn" else e.TURN_SECONDS,.01),0.0,1.0)
		var length: float=(e.IAI_LENGTH if e.move=="iai" else 440.0)+40.0
		for k in 16:
			if k/16.0>full*1.4: break
			draw_rect(Rect2(Vector2(e.facing*(30+k*length/16.0)-7,-3),Vector2(14,3)),Color(aura,.25+.6*full))

## A round glow that ends at the ground he stands on.
func _dome(middle: Vector2,radius: float) -> PackedVector2Array:
	var points:=PackedVector2Array()
	for k in 28:
		var at: Vector2=middle+Vector2.from_angle(k*TAU/28.0)*radius
		if at.y<0.0 or e.fade<.5 or not e.is_on_floor(): points.append(at)
		elif points.is_empty() or points[-1].y<0.0:
			# Where the circle would go into the ground, it runs along it.
			var half: float=sqrt(maxf(0.0,radius*radius-middle.y*middle.y))
			points.append(Vector2(half,0))
			points.append(Vector2(-half,0))
	return points

## In front of him: the stance that waits for a careless cut.
func _signs() -> void:
	if e.state!="guard": return
	draw_set_transform(Vector2.ZERO)
	var aura: Color=e.info.aura
	var at:=Vector2(e.facing*8,-32*e.size)
	var side: float=0.0 if e.facing>0 else PI
	for k in 3: draw_arc(at,(34+k*5)*e.size,side-1.1,side+1.1,16,Color(aura.lightened(.3),.75-k*.22),2.0)
	var glint: float=absf(sin(e.clock*9.0))
	var tip: Vector2=at+Vector2(e.facing*30,-16)*e.size
	draw_rect(Rect2(tip-Vector2(8*glint,1),Vector2(16*glint,2)),Color.WHITE)
	draw_rect(Rect2(tip-Vector2(1,8*glint),Vector2(2,16*glint)),Color.WHITE)

## A cut upwards, and the sweep that goes all the way round, hold the weapon differently.
func _hold(hand: Vector2,angle: float,shoulder: Vector2,s: float) -> Array:
	if e.move=="rise":
		if e.doing=="act" and _attack(): return [shoulder+Vector2(6,-14)*s,-1.35]
		return [shoulder+Vector2(3,10)*s,1.9]
	if e.move=="sweep":
		# (The staff goes round: now before him, now behind him.)
		if e.doing=="act" and _attack(): return [shoulder+Vector2(10,16)*s,.12] if int(e.clock/e.WHIRL_BEAT)%2==0 else [shoulder+Vector2(-9,15)*s,PI-.12]
		return [shoulder+Vector2(-10,10)*s,2.75]
	if e.move=="stance" and e.state in ["guard","combo_pause"]: return [shoulder+Vector2(9,2)*s,-1.05]
	if e.move=="iai" and _warn(): return [shoulder+Vector2(-7,14)*s,2.7]
	return [hand,angle]

func _behind(shoulder: Vector2,hip: Vector2,s: float) -> void:
	if e.who=="jubei":
		# The banner of a lord who no longer knows his name.
		var foot: Vector2=hip+Vector2(-7,-4)*s
		var top: Vector2=foot+Vector2(-7,-58)*s
		L(foot,top,2.0*s,Color("6b4a2a"))
		var sway: float=sin(e.age*3.1)*3.0-e.velocity.x*e.facing*.012
		P([top,top+Vector2(-20+sway*.4,3)*s,top+Vector2(-22+sway,22)*s,top+Vector2(-14+sway,30)*s,top+Vector2(-12+sway*.8,24)*s,top+Vector2(-3,34)*s],Color("8e1f1a"))
		C(top+Vector2(-11+sway*.6,13)*s,4.0*s,Color("e0b44a"))
	elif e.who=="groom":
		# Water still runs from his sleeves.
		for k in 3:
			var drop: float=fposmod(e.age*.9+k*.37,1.0)
			D(shoulder+Vector2(-8+k*8,14+drop*30)*s,1.6*s,Color(.6,.86,1.0,.8*(1.0-drop)))

func _extras(shoulder: Vector2,_hip: Vector2,head: Vector2,s: float) -> void:
	match e.who:
		"gonta":
			# A necklace of fangs, and a scar.
			for k in 5: P([shoulder+Vector2(-6+k*3,3+absf(k-2)*-.8)*s,shoulder+Vector2(-4+k*3,3+absf(k-2)*-.8)*s,shoulder+Vector2(-5+k*3,8-absf(k-2)*.8)*s],Color("f2ead6"))
			DL(head+Vector2(1,-3)*s,head+Vector2(5,3)*s,1.4,Color("8e2a22"))
		"gankei":
			for k in 7:
				var turn: float=PI*(.05+.9*k/6.0)
				C(shoulder+Vector2(cos(turn)*9,3+sin(turn)*9)*s,2.4*s,Color("6e2418") if k%3 else Color("e0b44a"))
		"groom":
			# The crest of a house that has forgotten him.
			C(shoulder+Vector2(4,7)*s,2.0*s,Color("eef4f8"))
			DR(Rect2(head+Vector2(1,-2)*s,Vector2(3,2)),Color("bff0ff"))
		"jubei":
			DR(Rect2(head+Vector2(1,-2)*s,Vector2(4,2)),Color("ff9a3e"))

## The old wolf's eye and the scar over it.
func _beast_extras(crouch: float) -> void:
	DL(Vector2(20,-27+crouch),Vector2(25,-19+crouch),1.0,Color("a04a4a"))
	for k in 4: P([Vector2(4+k*3,-25+crouch),Vector2(9+k*3,-25+crouch),Vector2(5+k*3,-33+crouch-(k%2)*2)],Color("ffffff"))
