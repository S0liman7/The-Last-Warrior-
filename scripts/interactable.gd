extends Area2D
## Things the ronin can use: roadside shrines (rest and save), notice boards, travellers who
## talk, the dojo gate, lore scrolls and the memorial at the end of the road. And the standing
## stones of his master, which need no key: each gives back a technique as he walks past.
@export var kind: String="sign"
@export var id: String=""
var age: float=0
var awakening: bool=false
## Which land's look it wears (SceneryArt.land_of); set by the room.
var land: int=0
## Set by Main when he has rested at this shrine and may walk the old roads from it.
var roads_open: bool=false
## Set by Main when this shrine has just saved the road; fades in under a second.
var pulse: float=0

func _ready() -> void:
	GroundArt.prepare(self)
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
		"checkpoint": return "Rest at the shrine · heal and save" if not roads_open else "Travel to another shrine"
		"npc": return "Give the letter" if RoninQuests.carries(Progress,id) else "Speak"
		"sign": return "Read"
		"door":
			if not night_open(): return "Look at the dark lantern"
			return str(RoninWorld.DOORS[id][2]) if RoninWorld.DOORS.has(id) else "Enter"
		"collectible": return "Take the scroll"
		"charm": return "Take the omamori"
		"memorial": return "Lay the letter beneath the cherry tree" if not Progress.completed else "Remember the delivery"
		"jizo": return "Greet the Jizō" if not Progress.flags.has(id) else "Bow to the Jizō"
		"seal": return "Take the seal" if not Progress.flags.has("trial_"+id) else "Read the seal"
		"mirror": return "Step through the mirror" if RoninQuests.mirror_open(Progress) and not Progress.flags.has("kage_defeated") else "Look into the mirror"
	return "Interact"

## The yokai behind a night gate ("" for every other thing).
func yokai() -> String:
	return id.trim_prefix("night_").trim_suffix("_return") if kind=="door" and id.begins_with("night_") else ""

## Whether the lantern of a night gate burns. Other doors are never shut.
func night_open() -> bool:
	return yokai().is_empty() or id.ends_with("_return") or RoninArts.gate_open(Progress,yokai())

## A night gate in the arena of a guardian is not there as long as that guardian stands.
func is_hidden() -> bool:
	return not night_open() and RoninArts.YOKAI[yokai()].after!="nine"

## The wind here (px/s).
func _air() -> float:
	var room=get_parent()
	return room.air_at(position) if room!=null and room.has_method("air_at") else 0.0

func _draw() -> void:
	if is_hidden(): return
	match kind:
		"checkpoint": _shrine()
		"stone": _stone()
		"sign": _notice_board()
		"npc":
			_traveller()
			if RoninQuests.carries(Progress,id): _letter_mark()
		"door": _door(str(RoninWorld.DOORS[id][3]) if RoninWorld.DOORS.has(id) else "dojo")
		"mirror": _mirror()
		"collectible": _scroll()
		"charm": _charm()
		"memorial": _memorial()
		"jizo": _jizo()
		"seal": _seal_stone()

## The stone at the end of a trial, with the sign of the lesson burning in it. When he has taken the
## seal, its stamp is on the stone.
func _seal_stone() -> void:
	var info: Dictionary=RoninQuests.TRIALS.get(id,{})
	if info.is_empty(): return
	var taken: bool=Progress.flags.has("trial_"+id)
	var beat: float=.5+.5*sin(age*2.2)
	var light:=Color("ffcf7a")
	if not taken:
		SceneryArt.glow(self,Vector2(0,-78),130,Color(light,.30+.12*beat))
		for k in 9:
			var turn: float=age*.7+k*TAU/9.0
			draw_rect(Rect2(Vector2(cos(turn)*(58+6*sin(age*2+k)),-76+sin(turn)*(54+6*cos(age*1.7+k))).snapped(Vector2(2,2)),Vector2(4,4)),Color(light,.5+.4*sin(age*3+k)))
	elif pulse>0: SceneryArt.glow(self,Vector2(0,-78),60+110*(1.0-pulse),Color(light,.7*pulse))
	SceneryArt.piece(self,"seal_stone",Vector2.ZERO,land)
	KanjiArt.draw_char(self,str(info.kanji),Vector2(-17,-97),34,light.lerp(Color.WHITE,.35*beat) if not taken else Color("b8a888"),4.0)
	if taken:
		draw_rect(Rect2(4,-44,18,18),Color("a8322a"))
		draw_rect(Rect2(7,-41,12,12),Color("f1e7cf"),false,2)

## The black mirror of the dojo: bronze on a lacquered stand, with five settings for five seals. It
## shows nobody, until all five are filled: then it shows somebody who does not move when you do.
## `glass` is what is in it: "" (what it shows now) or "dojo" (the way back, seen from behind it).
func _mirror(glass: String="") -> void:
	var middle:=Vector2(0,-68)
	var awake: bool=RoninQuests.mirror_open(Progress)
	var calm: bool=Progress.flags.has("kage_defeated")
	var beat: float=.5+.5*sin(age*1.7)
	if awake and not calm and glass=="": SceneryArt.glow(self,middle,120,Color(1,.2,.3,.22+.12*beat))
	if glass=="dojo":
		draw_circle(middle,39,Color("c98a4a"))
		for x in [-24,-8,8]: draw_rect(Rect2(middle+Vector2(x,-22),Vector2(14,40)),Color("f3e2bd"))
		draw_rect(Rect2(middle+Vector2(-30,18),Vector2(60,5)),Color("6b4a2e"))
		draw_circle(middle,39,Color(1,.82,.5,.16+.1*beat))
	else:
		draw_circle(middle,39,Color("06080f") if not calm else Color("1c2735"))
		# Lamps of the dojo, far away in the black.
		for x in [-19.0,15.0]: draw_rect(Rect2(middle+Vector2(x,-12),Vector2(3,9)),Color(1,.75,.4,.22))
		if awake or calm: _looks_out(middle,calm,beat)
		draw_arc(middle,33,PI*1.05,PI*1.45,16,Color(1,1,1,.13),3.0)
	if pulse>0: SceneryArt.glow(self,middle,60+90*(1.0-pulse),Color(1,.45,.5,.8*pulse))
	# The bronze ring on its stand lies over the edge of the glass.
	SceneryArt.piece(self,"mirror",Vector2.ZERO,land)
	for index in 5:
		var spot: Vector2=middle+Vector2.from_angle(-PI*.5+index*TAU/5.0)*45.0
		var filled: bool=glass=="dojo" or Progress.flags.has("trial_"+RoninQuests.TRIAL_ORDER[index])
		draw_circle(spot,5.5,Color("14100a"))
		if filled:
			draw_circle(spot,4.2,Color("ffcf7a"))
			SceneryArt.glow(self,spot,18,Color(1,.8,.45,.34+.14*beat))

## Head and shoulders in the glass: the shadow, or, once it has gone home, the ronin himself.
var glass_look: String=""
var glass_frames: SpriteFrames
func _looks_out(middle: Vector2,calm: bool,beat: float) -> void:
	var wanted: String=Progress.current_skin() if calm else "ronin_shadow"
	if wanted!=glass_look:
		glass_look=wanted
		glass_frames=load(CharacterIdentity.find(wanted).frames_path)
	var picture: Texture2D=glass_frames.get_frame_texture("idle_sheathed",int(age*7.5)%glass_frames.get_frame_count("idle_sheathed") if calm else 0)
	if not calm: draw_circle(middle+Vector2(0,4),31,Color(.75,.1,.2,.2+.12*beat))
	draw_set_transform(middle,0.0,Vector2(-1,1))
	draw_texture_rect_region(picture,Rect2(-28,-25,56,56),Rect2(45,30,35,35),Color(1,1,1,.95) if not calm else Color(.8,.88,1,.9))
	draw_set_transform(Vector2.ZERO)

## A little stone Jizō, the protector of travellers, somewhere off the road. Once he has been
## greeted he wears his red bib and cap, and a light burns before him.
func _jizo() -> void:
	var met: bool=Progress.flags.has(id)
	var beat: float=.5+.5*sin(age*2.2)
	if not met:
		SceneryArt.glow(self,Vector2(0,-30),74,Color(.75,.95,1,.24+.10*beat))
		for k in 4:
			var rise: float=fposmod(age*.3+k*.25,1.0)
			draw_rect(Rect2(Vector2(sin(k*2.1+age)*18,-14-rise*52).snapped(Vector2(2,2)),Vector2(2,2)),Color(.85,1,1,(1.0-rise)*.8))
	elif pulse>0: SceneryArt.glow(self,Vector2(0,-30),50+90*(1.0-pulse),Color(1,.85,.5,.7*pulse))
	SceneryArt.piece(self,"jizo" if met else "jizo_plain",Vector2.ZERO,land)
	if met:
		# A candle burns before him.
		SceneryArt.glow(self,Vector2(23,-15),26,Color(1,.78,.4,.40+.12*beat))
		draw_rect(Rect2(20,-10,6,10),Color("e6d8b4"))
		draw_rect(Rect2(20,-10,2,10),Color("fbf4e2"))
		draw_rect(Rect2(22,-16-int(beat*2.0),2,5+int(beat*2.0)),Color("ffd07a"))

## Over somebody whose letter he carries.
func _letter_mark() -> void:
	var at:=Vector2(0,-98+sin(age*2.6)*4.0)
	SceneryArt.glow(self,at,40,Color(1,.86,.5,.34+.10*sin(age*3.0)))
	SceneryArt.piece(self,"letter",at+Vector2(0,12),SceneryArt.BAMBOO)

## A small hokora: steps of stone, a wooden house with the god's mirror, a rope with streamers. Once
## he has rested here its candles burn; a red pennant marks where a fall returns him.
func _shrine() -> void:
	var active: bool=is_active_terminal()
	var lit: bool=Progress.checkpoints.has(id)
	SceneryArt.glow(self,Vector2(0,-44),118+40*pulse,Color(1,.78,.42,.16+pulse*.34+(.10 if lit else 0.0)+(.05 if active else 0.0)))
	if active:
		draw_rect(Rect2(-48,-128,4,128),Color("523a28"))
		draw_rect(Rect2(-48,-128,2,128),Color("8c6a4a"))
		draw_rect(Rect2(-49,-131,6,4),Color("c99a3c"))
		SceneryArt.flag(self,"pennant",Vector2(-45,-114),land,_air(),age)
	SceneryArt.piece(self,"shrine_lit" if lit else "shrine",Vector2.ZERO,land)
	if lit: SceneryArt.glow(self,Vector2(0,-40),40,Color(1,.86,.5,.36+.12*sin(age*3)))

func _stone() -> void:
	# A standing stone with a technique cut into its face. It burns until he remembers it.
	var known: bool=Progress.has_skill(id)
	var ember: float=.5+.5*sin(age*2.6)
	var light:=Color("ffcf7a")
	if not known:
		SceneryArt.glow(self,Vector2(0,-42),96,Color(light,.30+.16*ember))
		# Sparks rise from it, so that it is seen from far off.
		for k in 6:
			var rise: float=fposmod(age*.42+k*.37,1.0)
			draw_rect(Rect2(Vector2(sin(k*2.4+age*.8)*22,-20-rise*92).snapped(Vector2(2,2)),Vector2(2,2)),Color(light,(1.0-rise)*.9))
	elif pulse>0: SceneryArt.glow(self,Vector2(0,-42),50+80*(1.0-pulse),Color(light,.7*pulse))
	SceneryArt.piece(self,"stone",Vector2.ZERO,land)
	RoninSkills.draw_icon(self,id,Vector2(0,-35),23,light.lerp(Color.WHITE,.4*ember) if not known else Color("d9c9a0").lerp(light,pulse))

func _notice_board() -> void: SceneryArt.piece(self,"notice",Vector2.ZERO,land)

## The travellers of the road, painted like the ronin himself (tools/generate_people_art.gd): one dot
## is one pixel. Four frames: at rest, breathing in, a blink, a small movement of their own.
const PEOPLE: Dictionary={"woodcutter":preload("res://art/people/woodcutter.png"),"monk":preload("res://art/people/monk.png"),
	"ferrywoman":preload("res://art/people/ferrywoman.png"),"pilgrim":preload("res://art/people/pilgrim.png"),"retainer":preload("res://art/people/retainer.png"),
	"kaede":preload("res://art/people/kaede.png"),"kaede_bound":preload("res://art/people/kaede_bound.png"),"ichiro":preload("res://art/people/ichiro.png"),
	"taro":preload("res://art/people/taro.png"),"hana":preload("res://art/people/hana.png"),"genzo":preload("res://art/people/genzo.png")}
const PERSON:=Vector2(104,96)
const PERSON_FOOT:=Vector2(50,92)
## They turn their heads to him from this far (px).
const NOTICE: float=230.0
## Who cannot turn around: one leans on a post, one hangs in silk.
const TIED: Array[String]=["retainer","kaede_bound"]

func _traveller() -> void:
	var who: String="kaede_bound" if id=="kaede" and not Progress.flags.has("jorogumo_defeated") else id
	if not PEOPLE.has(who): return
	var own: float=age+position.x*.013
	var frame: int=1 if fposmod(own,2.8)>1.5 else 0
	if fposmod(own,4.3)<.13: frame=2
	elif fposmod(own,6.1)>5.5: frame=3
	var ronin=get_tree().get_first_node_in_group("player")
	var side: float=1.0
	if who not in TIED and is_instance_valid(ronin):
		var there: float=ronin.global_position.x-global_position.x
		if absf(there)<NOTICE and there<0: side=-1.0
	if who=="kaede_bound":
		draw_line(Vector2(0,-position.y-80),Vector2(0,-66),Color(1,1,1,.45),2)
		for end: float in [-70.0,64.0]: draw_line(Vector2(0,-50),Vector2(end,0),Color(1,1,1,.3),1)
	else: draw_rect(Rect2(-14,-1,28,3),Color(0,0,0,.24))
	draw_set_transform(Vector2.ZERO,0.0,Vector2(side,1))
	draw_texture_rect_region(PEOPLE[who],Rect2(-PERSON_FOOT,PERSON),Rect2(Vector2(frame*PERSON.x,0),PERSON))
	draw_set_transform(Vector2.ZERO)

## Passages off the road, each in its region's style, and the light that comes out of them.
func _door(look: String) -> void:
	match look:
		"bamboo_path":
			SceneryArt.piece(self,"door_bamboo",Vector2.ZERO,land)
			for k in 3:
				# Fireflies in the dark between the stalks.
				var at:=Vector2(sin(age*.7+k*2.1)*17,-46-k*14+cos(age*.9+k)*9)
				SceneryArt.glow(self,at,14,Color(.9,1,.6,.5+.4*sin(age*2+k*1.7)))
		"mountain_path": SceneryArt.piece(self,"door_mountain",Vector2.ZERO,land)
		"reed_path":
			SceneryArt.piece(self,"door_reeds",Vector2.ZERO,land)
			SceneryArt.glow(self,Vector2(28,-92),62,Color(1,.7,.3,.40+.10*sin(age*3)))
		"ice_cave": SceneryArt.piece(self,"door_ice",Vector2.ZERO,SceneryArt.BAMBOO)
		"trial": _trial_gate()
		"night": _night_gate()
		"mirror": _mirror("dojo")
		"store_door":
			SceneryArt.piece(self,"door_store",Vector2.ZERO,land)
			# Something still burns in there: light through the gap and under the doors.
			draw_rect(Rect2(-2,-106,2,106),Color(1,.55,.2,.5+.3*sin(age*5)))
			SceneryArt.glow(self,Vector2(-1,-40),60,Color(1,.5,.2,.22+.08*sin(age*5)))
		_:
			SceneryArt.piece(self,"door_dojo",Vector2.ZERO,land)
			SceneryArt.glow(self,Vector2(0,-62),92,Color(1,.78,.42,.24+.03*sin(age*1.7)))
			for x: float in [-56.0,56.0]: SceneryArt.glow(self,Vector2(x,-82),44,Color(1,.7,.36,.36+.06*sin(age*2.6+x)))

## The gate to one of the master's trials: black posts, a rope, and the sign of the trial on a
## board. Once the trial is passed a red seal is stamped on it.
func _trial_gate() -> void:
	var trial: String=id.trim_prefix("trial_").trim_suffix("_return")
	var info: Dictionary=RoninQuests.TRIALS.get(trial,{})
	if info.is_empty(): return
	var passed: bool=Progress.flags.has("trial_"+trial)
	var glow: Color=Color("f2c66d") if passed else Color("8fd0ff")
	var beat: float=.5+.5*sin(age*1.9)
	SceneryArt.piece(self,"door_trial",Vector2.ZERO,land)
	SceneryArt.glow(self,Vector2(0,-46),62,Color(glow,.30+.10*beat))
	for k in 5:
		var rise: float=fposmod(age*.22+k*.2,1.0)
		draw_rect(Rect2(Vector2(sin(k*2.2+age*.8)*22,-rise*84).snapped(Vector2(2,2)),Vector2(2,2)),Color(glow,(1.0-rise)*.8))
	KanjiArt.draw_char(self,str(info.kanji),Vector2(-12,-162),25,Color("2a1d1a"),3.2)
	if passed:
		draw_rect(Rect2(4,-146,14,14),Color("a8322a"))
		draw_rect(Rect2(6,-144,10,10),Color("f1e7cf"),false,2)

## A gate of the night parade: two posts, a rope, and one big paper lantern in the colour of the yokai
## behind it. Something looks out of the dark. When the yokai has fallen, its lantern is out. On the
## gate of the parade's lord hang nine small lanterns more, one for each of the others.
func _night_gate() -> void:
	var who: String=yokai()
	var out: bool=RoninArts.beaten(Progress,who)
	var burns: bool=night_open() and not out
	var light: Color=RoninArts.light(RoninArts.of_boss(who))
	var beat: float=.5+.5*sin(age*2.3)
	SceneryArt.piece(self,"door_night",Vector2.ZERO,land)
	if burns or id.ends_with("_return"):
		SceneryArt.glow(self,Vector2(0,-44),70,Color(light,.16+.06*beat))
		for k in 6:
			var rise: float=fposmod(age*.16+k*.17,1.0)
			var side: float=sin(k*2.6+age*.7)*20
			draw_rect(Rect2(Vector2(side,-rise*88).floor(),Vector2(3,3)),Color(light,(1.0-rise)*.55))
		# Two eyes, and now and then they close.
		if fposmod(age+position.x*.01,4.2)>.18:
			var look: float=sin(age*.6)*4.0
			for x in [-9.0,5.0]:
				draw_rect(Rect2(x+look,-46,5,4),Color(light,.9))
				draw_rect(Rect2(x+look+2,-46,1,4),Color("07060d"))
	# The lantern hangs from a frame on top of the beam.
	for x: float in [-34.0,30.0]: draw_rect(Rect2(x,-204,4,74),Color("33262a"))
	draw_rect(Rect2(-42,-208,84,6),Color("4e3a38"))
	draw_rect(Rect2(-42,-208,84,2),Color("70564a"))
	var swing: float=sin(age*1.3+position.x)*2.6
	_paper_lantern("night_lamp",Vector2(swing,-172),light,burns,beat)
	RoninArts.draw_icon(self,RoninArts.of_boss(who),Vector2(swing,-172),22,Color("2a1712") if burns else Color("565d6b"))
	if who=="nurarihyon" and not id.ends_with("_return"):
		for k in 9:
			var other: String=RoninArts.PARADE[k]
			_paper_lantern("night_lamp_small",Vector2(-64+k*16,-114+absf(k-4)*-2.6+sin(age*1.7+k)*1.2),RoninArts.light(RoninArts.of_boss(other)),not RoninArts.beaten(Progress,other),beat)

## A white paper lantern in the light of whoever is behind it, its middle at `at`.
func _paper_lantern(size: String,at: Vector2,light: Color,burns: bool,beat: float) -> void:
	var high: float=SceneryArt.ART[size].get_height()
	if burns: SceneryArt.glow(self,at,high*2.1,Color(light,.36+.12*beat))
	SceneryArt.piece(self,size,at+Vector2(0,high),SceneryArt.BAMBOO,light.lightened(.12).darkened(.10*(1.0-beat)) if burns else Color("3a4150"))

func _charm() -> void:
	# An omamori: a small brocade pouch on a knotted cord, glowing softly where it hangs.
	if Progress.flags.has(id): return
	var at:=Vector2(0,-18+sin(age*2.4)*3)
	SceneryArt.glow(self,at,42,Color(1,.86,.5,.42+.08*sin(age*3.0)))
	Omamori.paint(self,id,at,26)

func _scroll() -> void:
	if Progress.keepsakes.has(id): return
	var at:=Vector2(0,sin(age*2.5)*4)
	SceneryArt.glow(self,at,46,Color(1,.86,.5,.42+.08*sin(age*3.0)))
	SceneryArt.piece(self,"scroll",at+Vector2(0,14),SceneryArt.BAMBOO)

func _memorial() -> void:
	# A flat stone at the roots of the cherry tree, where the letter will rest.
	var live: bool=Progress.completed or awakening
	SceneryArt.glow(self,Vector2(0,-30),96,Color(1,.85,.75,.24+(.24 if live else 0.0)))
	SceneryArt.piece(self,"memorial",Vector2.ZERO,land)
	if live: SceneryArt.piece(self,"letter",Vector2(4,-12),SceneryArt.BAMBOO)
