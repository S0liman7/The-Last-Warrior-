extends Area2D
## Things the ronin can use: roadside shrines (rest and save), notice boards, travellers who
## talk, the dojo gate, lore scrolls and the memorial at the end of the road. And the standing
## stones of his master, which need no key: each gives back a technique as he walks past.
@export var kind: String="sign"
@export var id: String=""
var age: float=0
var awakening: bool=false
## Set by Main when this shrine has just saved the road; fades in under a second.
var pulse: float=0

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var collider:=CollisionShape2D.new()
	var shape:=CircleShape2D.new()
	shape.radius=65
	collider.position=Vector2(0,-24)
	collider.shape=shape
	add_child(collider)

func _process(delta: float) -> void:
	age+=delta
	pulse=maxf(0,pulse-delta*1.4)
	# Only what the camera can see is drawn again.
	if get_viewport_rect().grow(170).has_point(get_global_transform_with_canvas().origin): queue_redraw()
	if kind=="collectible" and Progress.keepsakes.has(id): visible=false
	if kind=="charm" and Progress.flags.has(id): visible=false

func is_active_terminal() -> bool:
	# The shrine a retry returns to.
	return kind=="checkpoint" and Progress.checkpoints.has(id) and Progress.checkpoint_room==id and Progress.checkpoint_position.distance_to(position-Vector2(0,40))<2

func prompt() -> String:
	# The key or pad button is drawn separately by the HUD prompt bar.
	match kind:
		"checkpoint": return "Rest at the shrine · heal and save"
		"npc": return "Speak"
		"sign": return "Read"
		"door": return str(RoninWorld.DOORS[id][2]) if RoninWorld.DOORS.has(id) else "Enter"
		"collectible": return "Take the scroll"
		"charm": return "Take the omamori"
		"memorial": return "Lay the letter beneath the cherry tree" if not Progress.completed else "Remember the delivery"
	return "Interact"

func _draw() -> void:
	match kind:
		"checkpoint": _shrine()
		"stone": _stone()
		"sign": _notice_board()
		"npc": _traveller()
		"door": _door(str(RoninWorld.DOORS[id][3]) if RoninWorld.DOORS.has(id) else "dojo")
		"collectible": _scroll()
		"charm": _charm()
		"memorial": _memorial()

func _shrine() -> void:
	# A small hokora: stone base, wooden house, a straw rope with paper streamers, a lantern.
	var active: bool=is_active_terminal()
	var glow: float=.14+pulse*.25+(.06 if active else 0.0)
	draw_circle(Vector2(0,-46),70,Color(1,.78,.42,glow*.4))
	draw_circle(Vector2(0,-46),40,Color(1,.78,.42,glow*.5))
	draw_rect(Rect2(-30,-12,60,12),Color("6e6a72"))
	draw_rect(Rect2(-26,-16,52,4),Color("8a8690"))
	draw_rect(Rect2(-20,-62,40,46),Color("5a3e26"))
	draw_rect(Rect2(-14,-54,28,32),Color("2a1c12"))
	draw_rect(Rect2(-6,-46,12,16),Color("ffcf7a",.5+.4*sin(age*3)) if Progress.checkpoints.has(id) else Color("6b4a2a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-32,-62),Vector2(32,-62),Vector2(22,-78),Vector2(-22,-78)]),Color("2b2420"))
	draw_rect(Rect2(-34,-64,68,4),Color("3a2e26"))
	# Shimenawa rope and shide streamers.
	draw_rect(Rect2(-22,-60,44,3),Color("d8c08a"))
	for x in [-14,-2,10]:
		draw_rect(Rect2(x,-57,4,4),Color("f1e7cf"))
		draw_rect(Rect2(x+2,-53,4,4),Color("f1e7cf"))
	if active:
		# A red pennant marks where a fall returns the ronin.
		var sway: float=sin(age*2.6)*2.5
		draw_rect(Rect2(-36,-120,2,60),Color("6b4a2a"))
		draw_colored_polygon(PackedVector2Array([Vector2(-34,-120),Vector2(-12,-114+sway),Vector2(-34,-106)]),Color("c4392e"))

func _stone() -> void:
	# A standing stone with a technique cut into its face. It burns until he remembers it.
	var known: bool=Progress.has_skill(id)
	var ember: float=.5+.5*sin(age*2.6)
	var light:=Color("ffcf7a")
	if not known:
		draw_circle(Vector2(0,-42),64,Color(light,.07+.05*ember))
		draw_circle(Vector2(0,-42),40,Color(light,.10+.07*ember))
		# Sparks rise from it, so that it is seen from far off.
		for k in 6:
			var rise: float=fposmod(age*.42+k*.37,1.0)
			draw_rect(Rect2(Vector2(sin(k*2.4+age*.8)*20,-20-rise*86).floor(),Vector2(2,2)),Color(light,(1.0-rise)*.9))
	elif pulse>0:
		draw_circle(Vector2(0,-42),30+60*(1.0-pulse),Color(light,.35*pulse))
	var rock:=Color("6f6c77")
	draw_colored_polygon(PackedVector2Array([Vector2(-26,0),Vector2(-21,-9),Vector2(20,-10),Vector2(27,0)]),Color("4c4a53"))
	draw_colored_polygon(PackedVector2Array([Vector2(-19,-2),Vector2(-21,-26),Vector2(-17,-60),Vector2(-8,-73),Vector2(8,-75),Vector2(17,-63),Vector2(20,-24),Vector2(18,-2)]),Color("2c2a33"))
	draw_colored_polygon(PackedVector2Array([Vector2(-17,-3),Vector2(-19,-26),Vector2(-15,-59),Vector2(-7,-71),Vector2(7,-73),Vector2(15,-62),Vector2(18,-24),Vector2(16,-3)]),rock)
	draw_colored_polygon(PackedVector2Array([Vector2(-17,-3),Vector2(-19,-26),Vector2(-15,-59),Vector2(-7,-71),Vector2(-3,-70),Vector2(-10,-56),Vector2(-13,-26),Vector2(-12,-3)]),rock.lightened(.22))
	draw_colored_polygon(PackedVector2Array([Vector2(16,-3),Vector2(18,-24),Vector2(15,-62),Vector2(10,-68),Vector2(12,-40),Vector2(11,-3)]),rock.darkened(.25))
	# The carved face with the sign of the technique.
	draw_rect(Rect2(-12,-44,24,24),Color("3a3842"))
	draw_rect(Rect2(-12,-44,24,1),Color("23212a"))
	RoninSkills.draw_icon(self,id,Vector2(0,-32),19,light.lerp(Color.WHITE,.4*ember) if not known else Color("d9c9a0").lerp(light,pulse))
	# Moss at the foot, and a rope with paper streamers.
	for x in [-20,-13,9,15]: draw_rect(Rect2(x,-7,7,5),Color("5f7a45"))
	draw_rect(Rect2(-18,-56,36,4),Color("d8c08a"))
	draw_rect(Rect2(-18,-53,36,1),Color("a08a58"))
	for x in [-13,-2,9]:
		draw_rect(Rect2(x,-52,4,4),Color("f1e7cf"))
		draw_rect(Rect2(x+2,-48,4,4),Color("f1e7cf"))

func _notice_board() -> void:
	var wood:=Color("6b4a2a")
	draw_rect(Rect2(-24,-62,4,62),wood.darkened(.3))
	draw_rect(Rect2(20,-62,4,62),wood.darkened(.3))
	draw_rect(Rect2(-28,-66,56,34),wood)
	draw_rect(Rect2(-24,-62,48,26),Color("e9dfc6"))
	for row in 3:
		draw_rect(Rect2(-18,-58+row*8,30-row*6,2),Color("3a2a1a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-34,-66),Vector2(34,-66),Vector2(26,-76),Vector2(-26,-76)]),Color("3a2e26"))

func _traveller() -> void:
	# The five travellers of the road.
	var skin:=Color("d9a27a")
	var robe: Color={"woodcutter":Color("5a6b45"),"monk":Color("c9822e"),"ferrywoman":Color("3f4f6e"),"pilgrim":Color("e8eef5"),"retainer":Color("7c2020"),
		"kaede":Color("b8566a"),"ichiro":Color("e9e4d8"),"taro":Color("4a6b8a"),"hana":Color("6a5a8a"),"genzo":Color("4a3a30")}.get(id,Color("6e6a5a"))
	if id=="kaede" and not Progress.flags.has("jorogumo_defeated"):
		# Bound in a web cocoon against the bamboo, only her head free.
		draw_line(Vector2(0,-position.y-80),Vector2(0,-60),Color(1,1,1,.4),1)
		draw_colored_polygon(PackedVector2Array([Vector2(-12,-60),Vector2(12,-60),Vector2(14,-14),Vector2(0,-2),Vector2(-14,-14)]),Color("e6e2d6"))
		for k in 5: draw_line(Vector2(-13,-54+k*10),Vector2(13,-50+k*10),Color("b8b2a2"),1)
		draw_circle(Vector2(0,-66),7,skin)
		draw_rect(Rect2(-7,-74,14,5),Color("1d1a1e"))
		draw_rect(Rect2(Vector2(2,-67),Vector2(2,2)),Color("1d1a1e"))
		return
	if id=="retainer":
		# Wounded, sitting against a post.
		draw_rect(Rect2(-30,-60,6,60),Color("3a2a22"))
		draw_set_transform(Vector2(0,6))
		draw_colored_polygon(PackedVector2Array([Vector2(-22,-6),Vector2(16,-6),Vector2(14,-30),Vector2(-20,-34)]),robe)
		draw_rect(Rect2(-6,-16,26,8),Color("2b2226"))
		draw_circle(Vector2(-12,-40),7,skin)
		draw_rect(Rect2(-19,-48,14,5),Color("1d1a1e"))
		draw_rect(Rect2(-4,-24,6,3),Color("c4392e"))
		draw_line(Vector2(10,-8),Vector2(40,-22),Color("d9dde3"),2)
		return
	var bob: float=sin(age*1.8)*1
	draw_rect(Rect2(-8,-24,6,24),Color("3b3a45"))
	draw_rect(Rect2(2,-24,6,24),Color("3b3a45"))
	draw_colored_polygon(PackedVector2Array([Vector2(-11,-22),Vector2(11,-22),Vector2(9,-46+bob),Vector2(-9,-46+bob)]),robe)
	draw_rect(Rect2(-11,-28,22,4),Color("c9a46a"))
	draw_circle(Vector2(1,-53+bob),7,skin)
	match id:
		"woodcutter":
			draw_colored_polygon(PackedVector2Array([Vector2(-14,-56+bob),Vector2(16,-56+bob),Vector2(1,-66+bob)]),Color("c9a86a"))
			draw_line(Vector2(12,-30),Vector2(22,-6),Color("6b4a2a"),3)
			draw_rect(Rect2(18,-10,10,7),Color("b9bcc2"))
			draw_rect(Rect2(Vector2(-4,-50+bob),Vector2(9,6)),Color("d9d4c8"))
		"monk":
			draw_circle(Vector2(1,-54+bob),7,skin.lightened(.05))
			draw_line(Vector2(-14,-60),Vector2(-14,0),Color("7a5232"),3)
			for k in 5: draw_circle(Vector2(-6+k*3,-38+bob),1.6,Color("3a2a1a"))
		"ferrywoman":
			draw_colored_polygon(PackedVector2Array([Vector2(-16,-55+bob),Vector2(18,-55+bob),Vector2(1,-66+bob)]),Color("b89a5a"))
			draw_line(Vector2(14,-80),Vector2(10,0),Color("6b4a2a"),3)
		"pilgrim":
			draw_circle(Vector2(0,-55+bob),9,Color("e8eef5"))
			draw_circle(Vector2(2,-52+bob),5,skin)
			draw_line(Vector2(14,-70),Vector2(14,0),Color("6b4a2a"),3)
			draw_rect(Rect2(10,-74,8,6),Color("c4392e"))
		"kaede":
			draw_rect(Rect2(-7,-62+bob,14,6),Color("1d1a1e"))
			draw_rect(Rect2(-12,-40+bob,24,3),Color("e0b44a"))
		"ichiro":
			# A mountain ascetic: black tokin cap, pom-pom sash, a staff with rings.
			draw_rect(Rect2(-4,-64+bob,10,6),Color("15141a"))
			for k in 3: draw_circle(Vector2(-6+k*6,-36+bob),2.5,Color("e07a3a"))
			draw_line(Vector2(-14,-74),Vector2(-14,0),Color("7a5232"),3)
			draw_circle(Vector2(-14,-74),4,Color("c9a46a"))
		"taro":
			# A small boy with a fishing pole: drawn a head shorter.
			draw_rect(Rect2(-6,-62+bob,12,4),Color("1d1a1e"))
			draw_line(Vector2(12,-30),Vector2(40,-80),Color("8a6a3c"),2)
			draw_line(Vector2(40,-80),Vector2(44,-40),Color(1,1,1,.4),1)
		"hana":
			# A courier: wide straw hat, satchel across the chest.
			draw_colored_polygon(PackedVector2Array([Vector2(-16,-56+bob),Vector2(18,-56+bob),Vector2(1,-68+bob)]),Color("c9a35c"))
			draw_line(Vector2(-9,-44+bob),Vector2(9,-26),Color("6b4a2a"),3)
			draw_rect(Rect2(4,-30,12,10),Color("8a5a36"))
			draw_rect(Rect2(6,-28,8,3),Color("efe2c0"))
		"genzo":
			# The old smith: leather apron, hammer, white headband.
			draw_rect(Rect2(-9,-44+bob,18,22),Color("6b4a2a"))
			draw_rect(Rect2(-7,-60+bob,16,3),Color("e9e4d8"))
			draw_line(Vector2(12,-30),Vector2(22,-50),Color("6b4a2a"),3)
			draw_rect(Rect2(16,-58,14,8),Color("3a3640"))
	draw_rect(Rect2(Vector2(3,-55+bob),Vector2(2,2)),Color("1d1a1e"))

func _door(look: String) -> void:
	# Passages off the road, each in its region's style.
	match look:
		"bamboo_path":
			# A dark gap between the stalks, roped and marked with a paper charm.
			draw_colored_polygon(PackedVector2Array([Vector2(-30,0),Vector2(-26,-96),Vector2(0,-112),Vector2(26,-96),Vector2(30,0)]),Color("0c1410"))
			for side in [-1,1]:
				for k in 2:
					var x: float=side*(34+k*12)
					draw_rect(Rect2(x-4,-150-k*20,8,150+k*20),Color("3e6a3a").darkened(.15*k))
			draw_line(Vector2(-40,-104),Vector2(40,-104),Color("d8c08a"),3)
			draw_rect(Rect2(-4,-100,8,14),Color("f1e7cf"))
			draw_circle(Vector2(0,-56),3,Color(.9,1,.6,.5+.4*sin(age*2)))
		"mountain_path":
			for k in 5:
				var stone: Color=Color("7d7a82").darkened(.08*k)
				draw_rect(Rect2(-30+k*3,-k*14-14,60-k*6,14),stone.darkened(.22))
				draw_rect(Rect2(-30+k*3,-k*14-14,60-k*6,9),stone)
			var red:=Color("b8392c")
			draw_rect(Rect2(-36,-120,6,120),red)
			draw_rect(Rect2(30,-120,6,120),red)
			draw_rect(Rect2(-42,-126,84,7),Color("2a1f2a"))
			draw_rect(Rect2(-36,-110,72,5),red)
		"reed_path":
			draw_rect(Rect2(-40,-8,80,8),Color("6b4a2a"))
			for k in 4: draw_rect(Rect2(-40+k*20,-8,2,8),Color("3a2a1a"))
			draw_rect(Rect2(30,-110,5,110),Color("3a2a1a"))
			draw_circle(Vector2(32,-114),5,Color(1,.7,.3,.6+.3*sin(age*3)))
			for k in 6:
				var sway: float=sin(age*1.4+k)*3
				draw_line(Vector2(-46+k*6,0),Vector2(-46+k*6+sway,-60-k*5),Color("4c5b3a"),2)
		"ice_cave":
			draw_colored_polygon(PackedVector2Array([Vector2(-40,0),Vector2(-36,-80),Vector2(-14,-108),Vector2(14,-108),Vector2(36,-80),Vector2(40,0)]),Color("1a2433"))
			draw_polyline(PackedVector2Array([Vector2(-40,0),Vector2(-36,-80),Vector2(-14,-108),Vector2(14,-108),Vector2(36,-80),Vector2(40,0)]),Color("cfe9fb"),3)
			for k in 7:
				# Icicles along the arch itself, which slopes down on both sides.
				var x: float=-30+k*10
				var top: float=-108+maxf(absf(x)-14,0)*28.0/22.0
				draw_colored_polygon(PackedVector2Array([Vector2(x-3,top),Vector2(x+3,top),Vector2(x,top+16+k%2*5)]),Color("cfe9fb"))
		"store_door":
			draw_rect(Rect2(-40,-110,80,110),Color("2a1a14"))
			draw_rect(Rect2(-36,-104,34,104),Color("4a3424"))
			draw_rect(Rect2(2,-104,34,104),Color("4a3424"))
			draw_rect(Rect2(-2,-104,4,104),Color(1,.55,.2,.4+.3*sin(age*5)))
			for k in 3: draw_rect(Rect2(-36,-90+k*34,72,3),Color("1a0e08"))
		_:
			_gate()

func _charm() -> void:
	# An omamori: a small brocade pouch on a knotted cord, glowing softly in its niche.
	if Progress.flags.has(id): return
	var at:=Vector2(0,-16+sin(age*2.4)*3)
	draw_circle(at,18,Color(1,.86,.5,.12))
	var cloth: Color={"charm_bamboo":Color("4f8a3a"),"charm_temple":Color("b8392c"),"charm_swamp":Color("3a5a9a"),"charm_snow":Color("e8eef5"),"charm_castle":Color("7a1c18")}.get(id,Color("b8392c"))
	draw_colored_polygon(PackedVector2Array([at+Vector2(-7,-8),at+Vector2(7,-8),at+Vector2(7,9),at+Vector2(0,12),at+Vector2(-7,9)]),cloth)
	draw_rect(Rect2(at+Vector2(-7,-8),Vector2(14,3)),Color("e0b44a"))
	draw_rect(Rect2(at+Vector2(-3,-2),Vector2(6,8)),Color("f1e7cf",.85))
	draw_circle(at+Vector2(0,-11),3,Color("e0b44a"))

func _gate() -> void:
	# The dojo gate: posts, a crossbeam with a name board, sliding doors.
	var wood:=Color("4a3424")
	draw_rect(Rect2(-40,-96,8,96),wood)
	draw_rect(Rect2(32,-96,8,96),wood)
	draw_rect(Rect2(-50,-104,100,10),wood.darkened(.2))
	draw_rect(Rect2(-32,-94,64,94),Color("e9dfc6"))
	for k in 3: draw_rect(Rect2(-32,-80+k*26,64,2),Color("8a6a3c"))
	draw_rect(Rect2(-1,-94,2,94),Color("8a6a3c"))
	draw_rect(Rect2(-20,-119,40,16),Color("2b2420"))
	draw_rect(Rect2(-16,-115,32,8),Color("e0b44a"))

func _scroll() -> void:
	if Progress.keepsakes.has(id): return
	var at:=Vector2(0,sin(age*2.5)*4)
	draw_circle(at,26,Color(1,.86,.5,.10))
	draw_circle(at,16,Color(1,.86,.5,.14))
	draw_rect(Rect2(at+Vector2(-14,-6),Vector2(28,12)),Color("efe2c0"))
	draw_rect(Rect2(at+Vector2(-18,-8),Vector2(5,16)),Color("8a5a2a"))
	draw_rect(Rect2(at+Vector2(13,-8),Vector2(5,16)),Color("8a5a2a"))
	draw_rect(Rect2(at+Vector2(-2,-6),Vector2(4,12)),Color("c4392e"))
	for k in 3: draw_rect(Rect2(at+Vector2(-10+k*4,-3),Vector2(2,6)),Color("3a2a1a",.6))

func _memorial() -> void:
	# A flat stone at the roots of the cherry tree, where the letter will rest.
	var live: bool=Progress.completed or awakening
	draw_circle(Vector2(0,-30),60,Color(1,.85,.75,.10+(.12 if live else 0.0)))
	draw_rect(Rect2(-26,-14,52,14),Color("6e6a72"))
	draw_rect(Rect2(-20,-40,40,26),Color("8a8690"))
	draw_rect(Rect2(-16,-36,32,2),Color("5a5660"))
	if live:
		draw_rect(Rect2(-10,-22,20,12),Color("efe2c0"))
		draw_rect(Rect2(-2,-22,4,12),Color("c4392e"))
