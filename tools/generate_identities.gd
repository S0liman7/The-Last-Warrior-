extends SceneTree
## Writes one CharacterIdentity per character to res://identity/ and links every guardian's
## profile (bosses/<id>.tres) to its identity. The .tres files are the real data; this table is
## only how they were first written. Edit them in the Inspector, or change the table and run:
##   godot --headless --path . --script res://tools/generate_identities.gd
## Palette names match the colour members of each figure script (SUIT, SASH...): a figure takes
## the identity's colours by name when it is created.
const OUT:="res://identity/"
const IDENTITY:=preload("res://scripts/identity/character_identity.gd")
const TABLE: Array=[
	# --- The Old Ronin and his two unlockable looks ------------------------------------------------
	{"id":"ronin","name":"The Old Ronin",
		"names":["kimono","hair","navy","crimson","skin","steel"],
		"palette":[Color("f1ede2"),Color("e9eaf2"),Color("2c3a63"),Color("8f1e2b"),Color("e2ab80"),Color("d6dce3")],
		"outline":Color("1b1622"),"signature":Color("d8283c"),"slash":Color("e0313f"),"spark":Color("ff7d8a"),
		"vfx":Color("ffc4d6"),"afterimage":Color("ff8f9b"),"dissolve":Color("ff5a64"),"frame":"ronin",
		"style":"Keeps his blade sheathed with a hand on the hilt and draws on the first cut. Thin crimson arcs; a perfect parry flashes white and shakes cherry petals loose.",
		"frames":"res://art/ronin/ronin_frames.tres","art":{"beard":true},"hint":""},
	{"id":"ronin_young","name":"Young Ronin",
		"names":["kimono","hair","navy","crimson","skin","steel"],
		"palette":[Color("9a9ea8"),Color("2b2733"),Color("333a52"),Color("8f1e2b"),Color("ebb88e"),Color("d6dce3")],
		"outline":Color("120f17"),"signature":Color("4aa8e0"),"slash":Color("5cb8f0"),"spark":Color("a8dcff"),
		"vfx":Color("ffc4d6"),"afterimage":Color("8fcaf0"),"dissolve":Color("7cc6f5"),"frame":"ronin",
		"style":"The ronin as he was when Lord Kurogane first put a sword in his hands: black hair, a grey kimono, azure arcs.",
		"frames":"res://art/ronin/young/ronin_frames.tres","art":{"beard":false},"hint":"Defeat Kagemaru, the first guardian"},
	{"id":"ronin_shadow","name":"Shadow Ronin",
		"names":["kimono","hair","navy","crimson","skin","steel"],
		"palette":[Color("2a2731"),Color("1b1920"),Color("17151c"),Color("3d1219"),Color("3b3542"),Color("8a93a0")],
		"outline":Color("050407"),"signature":Color("ff2a3d"),"slash":Color("ff3a4c"),"spark":Color("ff7a84"),
		"vfx":Color("ff2a3d"),"afterimage":Color("d0202f"),"dissolve":Color("ff2a3d"),"frame":"ronin",
		"style":"All black, with red eyes: the ronin's own shadow, cutting in blood-red arcs.",
		"frames":"res://art/ronin/shadow/ronin_frames.tres","art":{"beard":true,"eye":Color("ff2e3e")},"hint":"Deliver the letter (finish the story)"},
	# --- The five guardians -------------------------------------------------------------------------
	{"id":"kagemaru","name":"Kagemaru",
		"names":["suit","suit_light","sash","scarf","skin","blade"],
		"palette":[Color("15111c"),Color("2c2140"),Color("7b4fb0"),Color("a24bd0"),Color("d9a27a"),Color("d9dde3")],
		"outline":Color("07050a"),"signature":Color("9b5de5"),"slash":Color("b98cff"),"spark":Color("d6b8ff"),
		"vfx":Color("6b4a8e"),"afterimage":Color("8a5cc7"),"dissolve":Color("b98cff"),"frame":"smoke",
		"card":[Color("0c0814"),Color("efe6ff"),Color("7b4fb0"),Color("c8a6ff")],"intro":"crouch","taunt":"beckon","taunt_seconds":1.1,
		"style":"A ninja in black and purple who fights low and crouched: kunai fans, a dash cut along a marked line, shadow clones and purple smoke."},
	{"id":"tetsu_oni","name":"Tetsu-Oni",
		"names":["skin","skin_dark","hair","iron","iron_light","tiger"],
		"palette":[Color("a8462a"),Color("6e2a1a"),Color("ece6da"),Color("4a4650"),Color("76727e"),Color("d99a3a")],
		"outline":Color("0d0908"),"signature":Color("e0662e"),"slash":Color("ff8a3d"),"spark":Color("ffb04a"),
		"vfx":Color("c8a47c"),"afterimage":Color("e0662e"),"dissolve":Color("ffb04a"),"frame":"iron",
		"card":[Color("120c0a"),Color("f3e3d3"),Color("b5462e"),Color("e9a46a")],"intro":"stomp","taunt":"pound","taunt_seconds":1.3,
		"style":"A rust-red, iron-grey ogre whose every step shakes the screen. Kanabo slams throw orange sparks and dust; enraged, he glows and charges."},
	{"id":"chochin","name":"Lady Chōchin",
		"names":["silk","silk_shade","hair","face","lips","lantern"],
		"palette":[Color("eef2f5"),Color("a9c4dc"),Color("0e0e14"),Color("f2ece6"),Color("b8202a"),Color("ff9a3c")],
		"outline":Color("0b0b12"),"signature":Color("ff9a3c"),"slash":Color("ffb35a"),"spark":Color("ffd08a"),
		"vfx":Color("9fd3ff"),"afterimage":Color("bfe3ff"),"dissolve":Color("9fd3ff"),"frame":"lantern",
		"card":[Color("06080f"),Color("f4f8ff"),Color("ff9a3c"),Color("9fd3ff")],"intro":"rise","taunt":"laugh","taunt_seconds":1.2,
		"style":"A ghost bride in white, pale blue and lantern orange who floats and flickers in and out of sight: hair whips, lantern bursts, darkness and possession."},
	{"id":"yukiko","name":"Yukiko",
		"names":["armour","armour_shade","under","ice","hair","skin"],
		"palette":[Color("dfe9f2"),Color("9fb4c8"),Color("2e3550"),Color("8fd3f7"),Color("f4f7fb"),Color("e8c4a8")],
		"outline":Color("080b12"),"signature":Color("7fd0ff"),"slash":Color("aee6ff"),"spark":Color("dff6ff"),
		"vfx":Color("ffffff"),"afterimage":Color("9fdcff"),"dissolve":Color("dff6ff"),"frame":"ice",
		"card":[Color("081018"),Color("f2fbff"),Color("6fc3ef"),Color("b9e6ff")],"intro":"twirl","taunt":"fan","taunt_seconds":1.2,
		"style":"An onna-musha in ice-blue and silver armour: wide naginata spins, a frost trail on the floor, falling snowflakes, frost breath and ice pillars."},
	{"id":"kurogane","name":"Lord Kurogane",
		"names":["lacquer","lacquer_light","gold","skin","demon","steel"],
		"palette":[Color("1e1a22"),Color("3a3240"),Color("e0b24a"),Color("caa07e"),Color("b02a22"),Color("dfe3ea")],
		"outline":Color("080608"),"signature":Color("e0b24a"),"slash":Color("ffd36a"),"spark":Color("ffe08a"),
		"vfx":Color("ff7a2a"),"afterimage":Color("e0b24a"),"dissolve":Color("ff9a3e"),"frame":"gold",
		"phases":[Color("e0b24a"),Color("ff7a2a"),Color("e0202a")],
		"card":[Color("0a0806"),Color("fff2d0"),Color("e0b24a"),Color("e0b24a")],"intro":"mirror","taunt":"point","taunt_seconds":1.2,
		"style":"The fallen master in black and gold. Phase 1: he mirrors the ronin's own stance. Phase 2: his blade bursts into flame. Phase 3: the demon-red akuma fights wild."},
	# --- The five mini-bosses ----------------------------------------------------------------------
	{"id":"jorogumo","name":"Jorōgumo",
		"names":["silk","silk_light","obi","skin","hair","abdomen"],
		"palette":[Color("3a2450"),Color("5a3a78"),Color("e0b44a"),Color("efe2d8"),Color("0e0e14"),Color("e0b830")],
		"outline":Color("07050a"),"signature":Color("e9c246"),"slash":Color("f2d36a"),"spark":Color("ffe69a"),
		"vfx":Color("e8e4f0"),"afterimage":Color("b08ad0"),"dissolve":Color("e9c246"),"frame":"web",
		"card":[Color("0d0814"),Color("f6eaff"),Color("e9c246"),Color("c9a6e8")],"intro":"descend","taunt":"weave","taunt_seconds":1.0,
		"style":"The spider bride: silk lines, poison, and a golden abdomen that glows before she strikes."},
	{"id":"karasu_tengu","name":"Karasu Tengu",
		"names":["feather","feather_light","robe","robe_shade","tassel","beak"],
		"palette":[Color("17161c"),Color("2e2c36"),Color("e9e4d8"),Color("b8b2a2"),Color("e07a3a"),Color("2a2622")],
		"outline":Color("060608"),"signature":Color("d9583a"),"slash":Color("ff7a52"),"spark":Color("ffb08a"),
		"vfx":Color("2e2c36"),"afterimage":Color("4a4658"),"dissolve":Color("ff7a52"),"frame":"feather",
		"card":[Color("0a0a0e"),Color("f6f1e6"),Color("d9583a"),Color("e0a080")],"intro":"spread","taunt":"fan_flick","taunt_seconds":1.0,
		"style":"A crow goblin of the high pass: dives, wind from its feather fan, and black feathers on the air."},
	{"id":"kappa","name":"Kappa",
		"names":["skin","skin_dark","shell","shell_light","beak","dish"],
		"palette":[Color("5e9a4a"),Color("3e6a32"),Color("7a5232"),Color("9a7244"),Color("e0b84a"),Color("e8e4d8")],
		"outline":Color("060a05"),"signature":Color("5cc07a"),"slash":Color("7fe09a"),"spark":Color("b8f5c8"),
		"vfx":Color("6ab8e8"),"afterimage":Color("6ab8e8"),"dissolve":Color("8fd0f0"),"frame":"river",
		"card":[Color("06100c"),Color("eefbe9"),Color("5cc07a"),Color("8fd0f0")],"intro":"bow","taunt":"splash","taunt_seconds":1.0,
		"style":"A polite river imp: shell rolls, water jets and a bow that spills the water from its dish."},
	{"id":"kamaitachi","name":"Kamaitachi",
		"names":["fur","fur_shade","blade","wind"],
		"palette":[Color("eef2f6"),Color("b8c4d0"),Color("dfe6ee"),Color(.85,.95,1,.6)],
		"outline":Color("080b10"),"signature":Color("9fe0f5"),"slash":Color("d8f6ff"),"spark":Color("f0fbff"),
		"vfx":Color("d8f0ff"),"afterimage":Color("bfeaff"),"dissolve":Color("d8f6ff"),"frame":"wind",
		"card":[Color("08101a"),Color("f2f8ff"),Color("9fd8f0"),Color("cfeaff")],"intro":"coil","taunt":"whirl","taunt_seconds":0.9,
		"style":"The sickle weasel of the gorge: too fast to follow, it cuts in gusts and leaves wind trails behind."},
	{"id":"wanyudo","name":"Wanyūdō",
		"names":["wood","wood_light","iron","face","face_dark"],
		"palette":[Color("4a2e1e"),Color("6e4a2e"),Color("2e2a30"),Color("b8302a"),Color("7a1a16")],
		"outline":Color("0a0605"),"signature":Color("ff7a26"),"slash":Color("ff9a3e"),"spark":Color("ffc06a"),
		"vfx":Color("ff7a26"),"afterimage":Color("ff7a26"),"dissolve":Color("ffc06a"),"frame":"wheel",
		"card":[Color("120806"),Color("fff0e0"),Color("ff7a26"),Color("ffb070")],"intro":"roll","taunt":"blaze","taunt_seconds":1.0,
		"style":"A burning ox-cart wheel with a demon's face: it rolls, bounces and leaves fire on the floor."}]

func _initialize() -> void:
	_write.call_deferred()

func _write() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var written: int=0
	var linked: int=0
	for spec: Dictionary in TABLE:
		var identity=IDENTITY.new()
		identity.id=spec.id
		identity.display_name=spec.name
		identity.palette=PackedColorArray(spec.palette)
		identity.palette_names=PackedStringArray(spec.names)
		identity.outline=spec.outline
		identity.signature=spec.signature
		identity.slash=spec.slash
		identity.spark=spec.spark
		identity.vfx=spec.vfx
		identity.afterimage=spec.afterimage
		identity.dissolve_edge=spec.dissolve
		identity.frame_style=spec.frame
		identity.fighting_style=spec.style
		if spec.has("phases"): identity.phase_signatures=PackedColorArray(spec.phases)
		if spec.has("card"):
			identity.card_band=spec.card[0]
			identity.card_name=spec.card[1]
			identity.card_stroke=spec.card[2]
			identity.card_title=spec.card[3]
		identity.intro_pose=spec.get("intro","")
		identity.taunt=spec.get("taunt","")
		identity.taunt_seconds=float(spec.get("taunt_seconds",1.1))
		identity.frames_path=spec.get("frames","")
		identity.art_options=spec.get("art",{})
		identity.unlock_hint=spec.get("hint","")
		var error: int=ResourceSaver.save(identity,OUT+spec.id+".tres")
		if error!=OK: push_error("Could not save the identity "+spec.id)
		else: written+=1
	for spec: Dictionary in TABLE:
		var path: String="res://bosses/%s.tres" % spec.id
		if not ResourceLoader.exists(path): continue
		var profile=load(path)
		profile.identity=load(OUT+spec.id+".tres")
		if ResourceSaver.save(profile,path)==OK: linked+=1
		else: push_error("Could not link "+path)
	print("IDENTITIES: wrote ",written," identities, linked ",linked," guardian profiles")
	quit()
