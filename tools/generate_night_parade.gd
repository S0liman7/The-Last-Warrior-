extends SceneTree
## Writes the data of the ten yokai of the night parade: their look (identity/<id>.tres), their numbers
## (bosses/<id>.tres) and their scene (scenes/bosses/<id>.tscn, only for those whose scripts exist).
## (Their names and titles stand in RoninArts.YOKAI.)
## The files are the real data; this table is only how they were first written. Edit them in the
## Inspector, or change the table and run:
##   godot --headless --path . --script res://tools/generate_night_parade.gd
const IDENTITY:=preload("res://scripts/identity/character_identity.gd")
const PROFILE:=preload("res://scripts/boss_profile.gd")
const TABLE: Array=[
	{"id":"bunbuku","phase":"The fire is lit again. The kettle begins to boil.","accent":Color("f0a04a"),
		"health":48,"body":Vector2(48,58),"hurt":Vector2(58,66),"strings":[3,2,3],"opening":1.9,"weight":2.6,
		"names":["fur","fur_light","iron","iron_light","belly","leaf"],
		"palette":[Color("8a5a34"),Color("d0a56e"),Color("4b474e"),Color("7e7882"),Color("ead9b0"),Color("6aa03c")],
		"outline":Color("120c08"),"signature":Color("f0a04a"),"slash":Color("ffb96a"),"spark":Color("ffd9a0"),"vfx":Color("eef4f6"),"afterimage":Color("f0a04a"),"dissolve":Color("ffcf8a"),
		"frame":"kettle","card":[Color("120b07"),Color("fff1da"),Color("d87a32"),Color("ffcf8a")],"intro":"drum","taunt":"belly","taunt_seconds":1.1,
		"style":"A tanuki who lives in an iron tea kettle: he rolls and bounces off the walls, blows steam, throws his lid like a disc and shuts himself in when he is pressed."},
	{"id":"okon","phase":"All nine tails unfold, and every one of them burns.","accent":Color("8fd8ff"),
		"health":62,"body":Vector2(38,84),"hurt":Vector2(46,90),"strings":[2,3,3],"opening":2.0,"weight":2.2,
		"names":["robe","skirt","fur","fur_shade","mask","fire"],
		"palette":[Color("f4efe6"),Color("b8322e"),Color("f0c78a"),Color("c98a4c"),Color("fbf7ee"),Color("8fd8ff")],
		"outline":Color("140a14"),"signature":Color("7fd0ff"),"slash":Color("a6e2ff"),"spark":Color("dff5ff"),"vfx":Color("c9a0ff"),"afterimage":Color("8fd8ff"),"dissolve":Color("c9a0ff"),
		"frame":"fox","card":[Color("12081c"),Color("fff6ee"),Color("b8322e"),Color("9fdcff")],"intro":"unfold","taunt":"sleeve","taunt_seconds":1.2,
		"style":"A fox in the dress of a shrine maiden: she pounces through her red gates, lets blue fires circle and fly, and stabs with nine tails out of the ground."},
	{"id":"raitaro","phase":"He beats all his drums at once. The storm comes down.","accent":Color("ffe27a"),
		"health":70,"body":Vector2(54,60),"hurt":Vector2(66,70),"strings":[2,3,2],"opening":2.1,"weight":2.4,"flying":true,"hover":158.0,"rest":6.0,
		"names":["skin","skin_dark","tiger","drum","cloud","horn"],
		"palette":[Color("d2563c"),Color("93301f"),Color("e8b84a"),Color("6a3a2a"),Color("c9d2ea"),Color("f6ecd2")],
		"outline":Color("0c0a14"),"signature":Color("ffe27a"),"slash":Color("fff0a0"),"spark":Color("fffbe0"),"vfx":Color("9fb4ff"),"afterimage":Color("ffe27a"),"dissolve":Color("fff0a0"),
		"frame":"thunder","card":[Color("0a0c16"),Color("fff8dc"),Color("e0b43a"),Color("b9c8ff")],"intro":"drumroll","taunt":"tongue","taunt_seconds":1.0,
		"style":"A small thunder god on a stolen cloud. Bolts fall on marks in the beat of his drums, he dives, charges the floor and lets ball lightning run."},
	{"id":"omukade","phase":"The pit trembles. All hundred legs are awake.","accent":Color("ff7a4a"),
		"health":68,"body":Vector2(74,54),"hurt":Vector2(92,64),"strings":[2,3,3],"opening":2.2,"weight":5.0,
		"names":["shell","shell_dark","leg","jaw","eye","belly"],
		"palette":[Color("7c2f22"),Color("471712"),Color("d88a3a"),Color("e8dcc0"),Color("ffe24a"),Color("b8603a")],
		"outline":Color("0c0504"),"signature":Color("ff7a4a"),"slash":Color("ff9a6a"),"spark":Color("ffd0a8"),"vfx":Color("a6d04a"),"afterimage":Color("d8502e"),"dissolve":Color("ffb050"),
		"frame":"centipede","card":[Color("0f0605"),Color("ffe9d6"),Color("c8502e"),Color("e0c07a")],"intro":"rear","taunt":"clack","taunt_seconds":1.1,
		"style":"A centipede as long as a hall: it bursts out of the floor, races along it, spits venom, shakes rocks loose and closes its body around the ronin."},
	{"id":"umibozu","phase":"The sea rises to its knees.","accent":Color("6fb0e0"),
		"health":70,"body":Vector2(92,132),"hurt":Vector2(104,140),"strings":[2,2,3],"opening":2.2,"weight":9.0,
		"names":["deep","deep_light","eye","foam","bead","mouth"],
		"palette":[Color("1a2740"),Color("35507a"),Color("fff2b0"),Color("cfe6f4"),Color("8a5a3a"),Color("3a1420")],
		"outline":Color("04070d"),"signature":Color("6fb0e0"),"slash":Color("9fd0f0"),"spark":Color("dff2ff"),"vfx":Color("cfe6f4"),"afterimage":Color("4a78a8"),"dissolve":Color("9fd0f0"),
		"frame":"tide","card":[Color("04080f"),Color("eef8ff"),Color("3f7fb0"),Color("bfe0f4")],"intro":"rise","taunt":"stare","taunt_seconds":1.3,
		"style":"A black shape as big as a boat with two pale eyes: it slams and sweeps with its hands, sends tall waves, pulls the water back and sinks to rise elsewhere."},
	{"id":"oroku","phase":"Her head leaves for the night. The body stays.","accent":Color("f2a0b8"),
		"health":70,"body":Vector2(38,76),"hurt":Vector2(46,82),"strings":[2,3,3],"opening":2.1,"weight":2.4,
		"names":["kimono","sash","skin","hair","lips","pin"],
		"palette":[Color("7a4a6e"),Color("e0a83e"),Color("f6e6d8"),Color("1a141c"),Color("c4283a"),Color("ffd98a")],
		"outline":Color("0f0a10"),"signature":Color("f2a0b8"),"slash":Color("ffc0d0"),"spark":Color("ffe4ec"),"vfx":Color("ffd98a"),"afterimage":Color("f2a0b8"),"dissolve":Color("ffc0d0"),
		"frame":"inn","card":[Color("140a10"),Color("fff0f4"),Color("c4506e"),Color("ffd98a")],"intro":"bow","taunt":"giggle","taunt_seconds":1.1,
		"style":"An innkeeper whose neck has no end: the head bites from across the room, the neck whips and coils, hairpins fly, and later the head hunts alone."},
	{"id":"iwao","phase":"He beats his chest, and the whole quarry answers.","accent":Color("a8d8f0"),
		"health":74,"body":Vector2(78,84),"hurt":Vector2(90,92),"strings":[2,3,3],"opening":2.1,"weight":6.5,
		"names":["fur","fur_shade","face","rope","ice","palm"],
		"palette":[Color("eef2f6"),Color("a9b8c8"),Color("6b4a54"),Color("c4392e"),Color("9fd8f0"),Color("4e3640")],
		"outline":Color("0c121c"),"signature":Color("8fd0f0"),"slash":Color("c4ecff"),"spark":Color("f0fbff"),"vfx":Color("dfeefa"),"afterimage":Color("a8d8f0"),"dissolve":Color("dff6ff"),
		"frame":"stone","card":[Color("081220"),Color("f6fbff"),Color("6fa8cc"),Color("d8ecf8")],"intro":"chest","taunt":"stamp","taunt_seconds":1.2,
		"style":"A white ape with a quarry rope around his waist: three blows of his fists, boulders, a leap that cracks the ice, and a roar that shakes the icicles down."},
	{"id":"mochizuki","phase":"The moon leans closer to watch.","accent":Color("fff0c0"),
		"health":74,"body":Vector2(38,72),"hurt":Vector2(46,80),"strings":[3,2,3],"opening":2.0,"weight":2.4,
		"names":["fur","fur_shade","vest","trousers","wood","ear"],
		"palette":[Color("f6f3ee"),Color("bdb8cc"),Color("3a4a86"),Color("e8e2d2"),Color("a8703c"),Color("e8a0ac")],
		"outline":Color("0a0c1a"),"signature":Color("fff0c0"),"slash":Color("fff6d8"),"spark":Color("ffffff"),"vfx":Color("cfd8ff"),"afterimage":Color("cfd8ff"),"dissolve":Color("fff6d8"),
		"frame":"moon","card":[Color("080b1c"),Color("fffdf2"),Color("c8b46a"),Color("cfd8ff")],"intro":"pound","taunt":"ears","taunt_seconds":1.0,
		"style":"A hare with a rice mallet as tall as himself: he pounds, whirls, throws sticky dough, calls the moonlight down and jumps out of the picture."},
	{"id":"gashadokuro","phase":"More bones climb out of the ground, and it stands higher.","accent":Color("9fe0c0"),
		"health":94,"body":Vector2(96,120),"hurt":Vector2(112,128),"strings":[2,3,3],"opening":2.3,"weight":12.0,
		"names":["bone","bone_shade","hollow","glow","rag","tooth"],
		"palette":[Color("e6dcc4"),Color("a4977e"),Color("1a1114"),Color("7ff0c0"),Color("6a2a26"),Color("f6f0de")],
		"outline":Color("0a0607"),"signature":Color("7fe0b8"),"slash":Color("b0f4d8"),"spark":Color("e4fff4"),"vfx":Color("7ff0c0"),"afterimage":Color("9fe0c0"),"dissolve":Color("9fffd8"),
		"frame":"bones","card":[Color("0b0607"),Color("fbf5e4"),Color("5aa88a"),Color("c8f4e0")],"intro":"assemble","taunt":"rattle","taunt_seconds":1.3,
		"style":"A skeleton made of everybody who fell here: hands out of the ground, a bite from above, ribs that close like a gate, a rain of skulls, and it falls apart to rise elsewhere."},
	{"id":"nurarihyon","phase":"He finishes his tea. Now he takes the evening seriously.","accent":Color("c9a0ff"),
		"health":74,"body":Vector2(34,78),"hurt":Vector2(42,86),"strings":[2,3,3],"opening":1.9,"weight":2.4,"thresholds":2,
		"names":["kimono","coat","skin","sash","steel","hair"],
		"palette":[Color("3a2f5a"),Color("6a4a8e"),Color("e6cdb4"),Color("d8a83e"),Color("dfe5ee"),Color("cfc8d8")],
		"outline":Color("0a0814"),"signature":Color("c9a0ff"),"slash":Color("dcc0ff"),"spark":Color("f2e6ff"),"vfx":Color("ffc46a"),"afterimage":Color("a070e0"),"dissolve":Color("dcc0ff"),
		"phases":[Color("c9a0ff"),Color("ffc46a"),Color("ff6a8a")],
		"frame":"parade","card":[Color("0a0716"),Color("f8f0ff"),Color("8a5ac8"),Color("ffc46a")],"intro":"tea","taunt":"yawn","taunt_seconds":1.3,
		"style":"An old man who walks into any house as if it were his own. A sword in his cane, a stroll that ends behind you, nine lanterns, and the parade itself."}]

func _initialize() -> void: write.call_deferred()

func write() -> void:
	var scenes: int=0
	for spec: Dictionary in TABLE:
		var look=IDENTITY.new()
		look.id=spec.id
		look.display_name=RoninArts.YOKAI[spec.id].name
		look.palette=PackedColorArray(spec.palette)
		look.palette_names=PackedStringArray(spec.names)
		for key in ["outline","signature","slash","spark","vfx","afterimage"]: look.set(key,spec[key])
		look.dissolve_edge=spec.dissolve
		look.frame_style=spec.frame
		look.phase_signatures=PackedColorArray(spec.get("phases",[]))
		look.card_band=spec.card[0]
		look.card_name=spec.card[1]
		look.card_stroke=spec.card[2]
		look.card_title=spec.card[3]
		look.intro_pose=spec.intro
		look.taunt=spec.taunt
		look.taunt_seconds=spec.taunt_seconds
		look.fighting_style=spec.style
		_save(look,"res://identity/%s.tres" % spec.id)
		var profile=PROFILE.new()
		profile.id=spec.id
		profile.display_name=RoninArts.YOKAI[spec.id].name
		profile.title=RoninArts.YOKAI[spec.id].title
		profile.phase_message=spec.phase
		profile.accent=spec.accent
		profile.identity=load("res://identity/%s.tres" % spec.id)
		profile.health_points=spec.health
		profile.intro_seconds=2.4 if spec.id=="nurarihyon" else 2.2
		profile.defeat_seconds=2.6 if spec.id in ["gashadokuro","nurarihyon","umibozu"] else 2.1
		profile.body_size=spec.body
		profile.body_center=Vector2(0,-spec.body.y*.5)
		profile.hurt_size=spec.hurt
		profile.hurt_center=Vector2(0,-spec.hurt.y*.5)
		profile.weight=spec.weight
		profile.flying=spec.get("flying",false)
		profile.hover=spec.get("hover",0.0)
		profile.rest_height=spec.get("rest",10.0)
		profile.strings.assign(spec.strings)
		profile.opening_seconds=spec.opening
		_save(profile,"res://bosses/%s.tres" % spec.id)
		if not ResourceLoader.exists("res://scripts/bosses/%s.gd" % spec.id): continue
		var file:=FileAccess.open("res://scenes/bosses/%s.tscn" % spec.id,FileAccess.WRITE)
		file.store_string("""[gd_scene load_steps=5 format=3]
[ext_resource type="PackedScene" path="res://scenes/bosses/samurai_boss.tscn" id="1"]
[ext_resource type="Script" path="res://scripts/bosses/%s.gd" id="2"]
[ext_resource type="Resource" path="res://bosses/%s.tres" id="3"]
[ext_resource type="Script" path="res://scripts/bosses/%s_visual.gd" id="4"]
[node name="%s" instance=ExtResource("1")]
script = ExtResource("2")
profile = ExtResource("3")
[node name="Visual" parent="."]
script = ExtResource("4")
""" % [spec.id,spec.id,spec.id,String(spec.id).capitalize().replace(" ","")])
		file.close()
		scenes+=1
	print("NIGHT PARADE: ",TABLE.size()," looks and profiles, ",scenes," scenes")
	quit()

func _save(resource: Resource,path: String) -> void:
	if ResourceSaver.save(resource,path)!=OK: push_error("Could not save "+path)
