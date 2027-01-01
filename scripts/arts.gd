class_name RoninArts
extends RefCounted
## The ten secret arts, and the ten yokai of the night parade who teach them. Each yokai sits behind a
## night gate somewhere beside the road (a door with a paper lantern); whoever beats it learns its art.
##
## One button uses them all: alone, with up held, or with down held, it is one of the three arts he
## wears (Progress.arts). Which three is chosen on the page "Secret arts" of the pause menu.
##
##   name  what the art is called          text  what it does, for the card and the page
##   boss  the yokai who teaches it        word  what is left of that yokai when the lantern is out
##
## What an art DOES is in scripts/player/states/art.gd (its numbers are in the Inspector there), and in
## the small scripts of scripts/arts.
const TABLE: Dictionary={
	"iron_kettle":{"name":"Iron Kettle","boss":"bunbuku",
		"text":"Turn to iron for a breath. The next blow rings off you, and the ring strikes everyone near.",
		"word":"The kettle is empty now. It still rings."},
	"fox_fire":{"name":"Fox Fire","boss":"okon",
		"text":"Three foxfires circle you for a while. Each one leaps at a foe that comes near.",
		"word":"Nine tails go out. Three small flames follow you home."},
	"thunder_cut":{"name":"Thunder Cut","boss":"raitaro",
		"text":"Raise the blade, and lightning falls on the nearest foe ahead of you.",
		"word":"A drum rolls, far away. It knows your name now."},
	"chain_hook":{"name":"Chain Hook","boss":"omukade",
		"text":"Throw a claw on a chain. It drags a light foe to you, and you to a heavy one.",
		"word":"A hundred legs let go of the mountain. One claw is left."},
	"great_wave":{"name":"Great Wave","boss":"umibozu",
		"text":"A wave runs ahead of you. It carries foes away and swallows arrows and fire.",
		"word":"The black water closes over it without a sound."},
	"returning_blade":{"name":"Returning Blade","boss":"oroku",
		"text":"Throw your short sword. It cuts on the way out, and deeper on the way back.",
		"word":"Her head has found its way home. So will your blade."},
	"kiai":{"name":"Kiai","boss":"iwao",
		"text":"A shout that stops small foes where they stand, shakes the great ones and breaks arrows in the air.",
		"word":"The mountain is quiet. It has heard enough."},
	"full_moon":{"name":"Full Moon Cut","boss":"mochizuki",
		"text":"Whirl once with the blade held out: three cuts all around you, on the ground or in the air.",
		"word":"The mallet rests. The moon is round tonight."},
	"bone_hand":{"name":"Bone Hand","boss":"gashadokuro",
		"text":"Leave a hand of bone in the ground. It seizes the first foe that steps on it.",
		"word":"The unburied lie down again. One hand stays, to help."},
	"night_parade":{"name":"Night Parade","boss":"nurarihyon",
		"text":"The whole parade runs ahead of you, over everything in its way. It asks for a full bar of Spirit.",
		"word":"The last lantern is yours. Where you walk, they follow."}}
const ORDER: Array[String]=["iron_kettle","fox_fire","thunder_cut","chain_hook","great_wave","returning_blade","kiai","full_moon","bone_hand","night_parade"]

## The yokai, two in every land.
##   room   where it waits            gate   the room of the road where its night gate stands
##   after  whose fall lights the lantern of its gate: a guardian, "nine" (all the others of the
##          parade), or nobody ("": it burns from the beginning)
const YOKAI: Dictionary={
	"bunbuku":{"name":"Bunbuku","title":"The Kettle That Walked Off","room":"kettle_hollow","gate":"bamboo_grove","after":""},
	"okon":{"name":"Okon","title":"The Nine-Tailed Fox","room":"fox_shrine","gate":"kagemaru_arena","after":"kagemaru"},
	"raitaro":{"name":"Raitarō","title":"The Child of Thunder","room":"thunder_terrace","gate":"temple_steps","after":""},
	"omukade":{"name":"Ōmukade","title":"The Mountain's Hundred Legs","room":"centipede_pit","gate":"tetsu_arena","after":"tetsu_oni"},
	"umibozu":{"name":"Umibōzu","title":"The Monk of the Black Sea","room":"black_shallows","gate":"drowned_fields","after":""},
	"oroku":{"name":"Oroku","title":"The Long-Necked Innkeeper","room":"quiet_inn","gate":"chochin_arena","after":"chochin"},
	"iwao":{"name":"Iwao","title":"The White Ape of the Quarry","room":"ape_quarry","gate":"glacier_cliffs","after":""},
	"mochizuki":{"name":"Mochizuki","title":"The Hare of the Moon","room":"moon_field","gate":"yukiko_arena","after":"yukiko"},
	"gashadokuro":{"name":"Gashadokuro","title":"The Hunger of the Unburied","room":"unburied_field","gate":"castle_gate","after":""},
	"nurarihyon":{"name":"Nurarihyon","title":"Lord of the Night Parade","room":"last_lantern","gate":"castle_gate","after":"nine"}}
const PARADE: Array[String]=["bunbuku","okon","raitaro","omukade","umibozu","oroku","iwao","mochizuki","gashadokuro","nurarihyon"]
## What is written on the sign in front of each of them.
const SIGNS: Dictionary={
	"bunbuku_tip":["THE KETTLE THAT WALKED OFF","A monk once set an old kettle on the fire. It grew four legs and a tail, and it has been angry about the fire ever since.","It rolls, and the wall sends it back: jump it, or turn it with your blade. When it shuts itself in, keep your sword still. Iron rings."],
	"okon_tip":["NINE TAILS","People leave fried tofu at this shrine. They do not ask who eats it.","She goes in at one gate and comes out of another, so watch where the red posts begin to glow. Where her fires gather on the ground, do not stand."],
	"raitaro_tip":["THE CHILD OF THUNDER","He stole his father's drums, and now he will not come down.","Lightning falls where the ground is lit, always in the beat of the drums. When he dives, your blade can knock him off his cloud."],
	"omukade_tip":["A HUNDRED LEGS","The miners dug until the mountain moved. Then they left their lamps burning and ran.","Dust shows where it comes up. Its back is iron on the run, so jump over it, and strike at the head when it lies still."],
	"umibozu_tip":["THE MONK OF THE BLACK SEA","Sailors give him a barrel without a bottom, so that he can never fill it. We have run out of barrels.","The sea draws back before his great wave: climb a rock, or dash straight through it. Strike the hand that strikes you."],
	"oroku_tip":["THE QUIET INN","Rooms from two copper coins. Guests are asked not to look at the landlady after midnight.","Her head comes a long way for a bite, and her neck pays for it if you parry. If the head flies alone, the body cannot run."],
	"iwao_tip":["THE WHITE APE","The quarrymen threw stones at him once. He kept the stones.","He is slow to begin and hard to stop. Go under his leap or far away from it, and count the blows of his fists: there are three."],
	"mochizuki_tip":["THE HARE OF THE MOON","On clear nights you can see him up there, pounding rice cakes with his mallet. Tonight the moon is empty.","Where the light falls straight down, do not stand. When he has jumped out of sight, look for his shadow, and leave it."],
	"gashadokuro_tip":["THE HUNGER OF THE UNBURIED","Too many fell here to be counted, and nobody came to bury them. At night they stand up as one.","Hands come out of the ground where the bones rattle. When the ribs close, dash through them. It has to come down to bite: then strike."],
	"nurarihyon_tip":["THE LAST LANTERN","He walks into your house in the evening, drinks your tea, and you take him for the master. So did the hundred demons.","His cane is a sword. He strolls where you do not look. The parade leaves gaps: jump into them."]}
## The buttons of the three he wears: alone, with up, with down.
const KEYS: Array[String]=["{art}","{up} + {art}","{down} + {art}"]
const SLOTS: int=3

static func info(id: String) -> Dictionary: return TABLE.get(id,{})
static func title(id: String) -> String: return str(info(id).get("name",id))

## The art a yokai teaches ("" for any other guardian).
static func of_boss(boss: String) -> String:
	for id in ORDER:
		if TABLE[id].boss==boss: return id
	return ""

## Which of the three places a press belongs to: ahead (0), up (1), down (2).
static func slot(aim: int) -> int: return 1 if aim<0 else 2 if aim>0 else 0

static func beaten(progress: Node,boss: String) -> bool: return progress.flags.has(boss+"_defeated")

## The arts he has learned. (Nothing of its own is saved for this: a yokai that has fallen taught him.)
static func known(progress: Node) -> Array[String]:
	var list: Array[String]=[]
	for id in ORDER:
		if beaten(progress,TABLE[id].boss): list.append(id)
	return list

static func beaten_count(progress: Node) -> int:
	return PARADE.filter(func(boss: String) -> bool: return beaten(progress,boss)).size()

## Whether the lantern of a night gate burns, so that he can go through.
static func gate_open(progress: Node,boss: String) -> bool:
	var after: String=str(YOKAI[boss].after)
	if after.is_empty(): return true
	if after=="nine": return PARADE.all(func(other: String) -> bool: return other==boss or beaten(progress,other))
	return progress.flags.has(after+"_defeated")

## What a gate with a dark lantern waits for.
static func waits_for(progress: Node,boss: String) -> String:
	match str(YOKAI[boss].after):
		"nine": return "Its lantern will burn when the other nine have gone out. %d of 9 are dark." % beaten_count(progress)
		"": return ""
		var guardian: return "Its lantern will burn once %s has fallen." % {"kagemaru":"Kagemaru","tetsu_oni":"Tetsu-Oni","chochin":"Lady Chōchin","yukiko":"Yukiko"}[guardian]

## Where the yokai of an art is to be found, for the page.
static func where(progress: Node,id: String) -> String:
	var boss: String=TABLE[id].boss
	var line: String="%s waits behind a night gate: %s." % [YOKAI[boss].name,str(RoninWorld.room(YOKAI[boss].gate).name)]
	return line if gate_open(progress,boss) else line+" "+waits_for(progress,boss)

# --- Icons ---------------------------------------------------------------------------------------
## As in RoninSkills.ICONS: strokes on a 16 x 16 grid, [width, x, y, x, y, ...].
const ICONS: Dictionary={
	"iron_kettle":[[2,-5,-1,-6,3,-4,6,3,6,5,3,4,-1,-5,-1],[1.5,-4,-1,-3,-6,2,-6,3,-1],[1.8,5,1,8,-2],[1.4,-2,2,1,2]],
	"fox_fire":[[1.7,0,-7,-2,-4,0,-1,2,-4,0,-7],[1.7,-5,0,-7,3,-5,6,-3,3,-5,0],[1.7,5,0,3,3,5,6,7,3,5,0]],
	"thunder_cut":[[2,3,-7,-2,-1,2,-1,-2,6],[1.4,-7,7,-4,5],[1.4,6,7,3,5],[1.4,-6,-6,-1,-6]],
	"chain_hook":[[1.6,-7,6,-5,4],[1.6,-4,3,-2,1],[1.6,-1,0,1,-2],[2,1,-2,4,-6,7,-3,6,1,3,1]],
	"great_wave":[[2,-7,4,-5,-2,0,-6,5,-5,7,-1,4,1,2,-1],[1.6,-7,6,7,6],[1.4,-2,3,2,3]],
	"returning_blade":[[2,-6,-3,1,-6,6,-2,4,3,-3,4],[1.6,0,1,-4,4,0,7],[1.4,-7,0,-2,-1]],
	"kiai":[[2,-6,-2,-4,0,-6,2],[2,-3,-4,0,0,-3,4],[2,1,-6,5,0,1,6]],
	"full_moon":[[1.8,0,-6,4,-4,6,0,4,4,0,6,-4,4,-6,0,-4,-4,0,-6],[1.6,-3,3,4,-4],[1.4,-4,1,-1,4]],
	"bone_hand":[[1.7,-4,6,-4,1,-6,-3],[1.7,-1,6,-1,0,-2,-6],[1.7,1,6,1,0,2,-6],[1.7,4,6,4,1,6,-3],[1.6,-7,7,7,7]],
	"night_parade":[[1.8,-3,-4,-5,0,-3,4,3,4,5,0,3,-4,-3,-4],[1.4,-5,0,5,0],[1.6,0,-7,0,-4],[1.4,0,4,0,7]]}

static func draw_icon(canvas: CanvasItem,id: String,at: Vector2,size: float,colour: Color) -> void:
	RoninSkills.draw_strokes(canvas,ICONS.get(id,[]),at,size,colour)

## The colour an art burns in: the lantern of its yokai.
const LIGHTS: Dictionary={"iron_kettle":Color("d9a36a"),"fox_fire":Color("7fd6ff"),"thunder_cut":Color("ffe27a"),"chain_hook":Color("e0734a"),"great_wave":Color("6ab8e8"),
	"returning_blade":Color("f0a8c0"),"kiai":Color("e8f0ff"),"full_moon":Color("f4ecc0"),"bone_hand":Color("b8f0d0"),"night_parade":Color("c9a0ff")}
static func light(id: String) -> Color: return LIGHTS.get(id,Color("f2c66d"))
