class_name RoninQuests
extends RefCounted
## What there is to do beside the road, in one place: five named foes who carry five lost letters,
## the people those letters belong to, and the master's five last lessons (the trials). Everything
## is remembered as a flag in the save, so older saves keep working:
##   bounty_<champion>    the champion has fallen and the letter is in the ronin's satchel
##   delivered_<person>   the letter has reached its reader
##   trial_<trial>        the lesson has been learned
##   ambush_<id>          an ambush has been beaten and does not come back
##   jizo_<number>        one of the fifteen Jizo has been greeted
## Free of autoload names, like RoninWorld; callers hand in the Progress node where needed.

## Named foes: which kind of enemy they are, where they wait, and whose letter they stole.
##   health  on the Ronin's path (RoninPath scales it), size: how much larger than their kind
##   frame   the style of the frame around his health bar (ui/health_frame.gd)
const CHAMPIONS: Dictionary={
	"gonta":{"name":"Gonta of the Red Fang","title":"Bandit chief of the grove","kind":"bandit","region":0,"letter":"woodcutter","health":25,"size":1.22,
		"robe":Color("b3221c"),"robe_dark":Color("6d1512"),"aura":Color("ff5a3c"),"frame":"smoke"},
	"gankei":{"name":"Gankei the Unbowed","title":"The monk who broke his vows","kind":"monk","region":1,"letter":"monk","health":25,"size":1.25,
		"robe":Color("7a5a1c"),"robe_dark":Color("4c3710"),"aura":Color("ffc24a"),"frame":"iron"},
	"groom":{"name":"The Drowned Groom","title":"He is still on his way to the pier","kind":"elite","region":2,"letter":"ferrywoman","health":31,"size":1.12,
		"robe":Color("8fa3b8"),"robe_dark":Color("56677c"),"aura":Color("7fd6ff"),"frame":"river"},
	"shirogane":{"name":"Shirogane, the White Wolf","title":"The pass belongs to the pack","kind":"wolf","region":3,"letter":"pilgrim","health":23,"size":1.45,
		"robe":Color("f4f8fc"),"robe_dark":Color("b9c9d8"),"aura":Color("9fdcff"),"frame":"ice"},
	"jubei":{"name":"Captain Jūbei","title":"He never left his post","kind":"elite","region":4,"letter":"retainer","health":44,"size":1.2,
		"robe":Color("2b2a33"),"robe_dark":Color("17161c"),"aura":Color("ff8b3e"),"frame":"gold"}}

## The five lost letters, by the person each one belongs to.
##   gift  what the reader gives in return: "breath", "ki" or "seal"
const LETTERS: Dictionary={
	"woodcutter":{"from":"Kaede","name":"The old woodcutter","where":"Forest Edge","gift":"breath",
		"letter":["A LETTER THAT NEVER ARRIVED","To my father, the woodcutter at the Forest Edge.","A lady plays the koto behind the old fence, every evening. I am only going to listen. I will be home before the rice is cooked. Kaede."],
		"thanks":["OLD WOODCUTTER","That is her hand. My Kaede. She wrote this the night she did not come home.","Behind the old fence, at the end of the grove. If you pass that way, cut it down for me.","Here is what I can give: the way we breathe on the long climb with a full load. One more breath, when you need it."]},
	"monk":{"from":"Lord Kurogane","name":"The temple elder","where":"Thousand Steps","gift":"ki",
		"letter":["A LETTER THAT NEVER ARRIVED","To the elder of the mountain temple.","I dream of fire, and in the dream I am laughing. If I ever stand at your gate and do not know my own bell, do not open. K."],
		"thanks":["TEMPLE ELDER","He asked us for help. All this time, and we never knew the letter was lost.","So he saw it coming, and he wrote to the only people who would not laugh.","Take this prayer cord. It was tied for him. Your spirit will hold more than before."]},
	"ferrywoman":{"from":"A bridegroom","name":"The ferrywoman","where":"Drowned Rice Fields","gift":"breath",
		"letter":["A LETTER THAT NEVER ARRIVED","To the one who waits on the pier.","The boats have stopped, so I will walk. Follow the lanterns, they say, and you cannot lose the way. Wait for me. I will be there tonight."],
		"thanks":["FERRYWOMAN","So he did set out. He followed the wrong lights.","I will row to the end of the pier tonight and read it to the water, where both of them can hear.","You carry heavy things gently, old man. Here: river people learn to hold one more breath."]},
	"pilgrim":{"from":"His wife","name":"The frozen pilgrim","where":"Snowbound Trail","gift":"ki",
		"letter":["A LETTER THAT NEVER ARRIVED","To my husband, wherever the snow has him.","You said one more pass, one more prayer. The children do not ask when you are coming home. They ask if you are. Come down, you old fool. I have kept your bowl warm."],
		"thanks":["FROZEN PILGRIM","Three winters I have climbed. I thought I was praying for them.","I am going down. Tonight, before I find another reason.","Take my bell. It kept my spirit burning up here, and I have somewhere warm to be."]},
	"retainer":{"from":"His son","name":"The dying retainer","where":"Burning Gate","gift":"seal",
		"letter":["A LETTER THAT NEVER ARRIVED","To my father, at the castle.","Mother says the castle is burning and that you will not leave your lord. I told the others that this is what a samurai is. But I would rather have you."],
		"thanks":["DYING RETAINER","He can write. When I left, he could not write.","If your road ever passes our village, tell him I kept my post. And that I read this twice.","My armour is no use to me now. Take the plate from over my heart. It has one more blow in it."]}}
## In the order of the road.
const LETTER_ORDER: Array[String]=["woodcutter","monk","ferrywoman","pilgrim","retainer"]

## The master's five last lessons. Each hidden trial ends at a seal stone, and the seal masters one
## technique: what it can do more from then on.
const TRIALS: Dictionary={
	"leaf":{"name":"Trial of the Falling Leaf","kanji":"竹","room":"trial_leaf","skill":"falling_cut","seal":"SEAL OF THE LEAF",
		"gain":"Falling Cut mastered: the earth you shake now cuts for two, as deep as the blade."},
	"bell":{"name":"Trial of the Silent Bell","kanji":"寺","room":"trial_bell","skill":"kunai","seal":"SEAL OF THE BELL",
		"gain":"Kunai mastered: it cuts for two, and no guard turns it aside."},
	"lantern":{"name":"Trial of the Drowned Lights","kanji":"灯","room":"trial_lantern","skill":"healing_breath","seal":"SEAL OF THE LANTERN",
		"gain":"Healing Breath mastered: a seal returns in little more than half the time."},
	"wind":{"name":"Trial of the Howling Wind","kanji":"雪","room":"trial_wind","skill":"air_dash","seal":"SEAL OF THE WIND",
		"gain":"Air Dash mastered: your dash is ready again much sooner."},
	"ember":{"name":"Trial of Embers","kanji":"炎","room":"trial_ember","skill":"iaido","seal":"SEAL OF EMBERS",
		"gain":"Iaido Strike mastered: the blade reaches its full power much faster."}}
const TRIAL_ORDER: Array[String]=["leaf","bell","lantern","wind","ember"]

## The little stone Jizo of the road: three in each land, never quite on the way. Greeting one
## restores the ronin, and every five of them leave him something for good: [how many, gift].
const JIZO_COUNT: int=15
const JIZO_GIFTS: Array=[[5,"breath"],[10,"ki"],[15,"seal"]]
## What a Jizo says to somebody who bows a second time.
const JIZO_WORDS: Array[String]=["Fall seven times, stand up eight.","Even monkeys fall from trees.","A road of a thousand ri begins with one step.",
	"The frog in the well knows nothing of the great sea.","After the rain, the ground is firm.","Dust, piled up, becomes a mountain.",
	"The bamboo that bends outlives the oak that does not.","If you wait, there will be fine weather for the crossing.","Ten people, ten colours.",
	"One kind word can warm three winter months.","The reverse side also has a reverse side.","Too many boatmen, and the boat climbs a mountain.",
	"The clever hawk hides its talons.","Good fortune comes in by a laughing gate.","The one who bows is already halfway home."]

static func jizo(progress: Node) -> int:
	return progress.flags.filter(func(flag: String) -> bool: return flag.begins_with("jizo_")).size()

static func jizo_line(progress: Node) -> String:
	return "JIZŌ  %d / %d" % [jizo(progress),JIZO_COUNT]

static func jizo_words(id: String) -> String:
	return JIZO_WORDS[(int(id.trim_prefix("jizo_"))-1)%JIZO_WORDS.size()]

## The banner when the fifth, tenth or fifteenth has been greeted; empty for the others.
static func jizo_gift(met: int) -> Array:
	match met:
		5: return ["FIVE LITTLE GUARDIANS · +1 BREATH","They breathe very slowly, and now so do you: one more Healing Breath between two shrines."]
		10: return ["TEN LITTLE GUARDIANS · +25 SPIRIT","Your Spirit bar grows. More techniques between your cuts."]
		15: return ["GUARDIAN OF TRAVELLERS · +1 HEALTH SEAL","Every Jizō on the road has a red bib again. One more health seal, already filled."]
	return []

## What the readers of the letters and the Jizo have given him: how many gifts of one kind.
static func gifts(progress: Node,kind: String) -> int:
	var count: int=0
	for person: String in LETTERS:
		if LETTERS[person].gift==kind and progress.flags.has("delivered_"+person): count+=1
	for step: Array in JIZO_GIFTS:
		if step[1]==kind and jizo(progress)>=int(step[0]): count+=1
	return count

## The things beside the road in one room, for the map: [kind, done]. Kinds: champion, letter (a
## reader, once the letter is found), trial and jizo.
static func marks(progress: Node,data: Dictionary) -> Array:
	var list: Array=[]
	var post: Array=data.get("champion",[])
	if post.size()>1: list.append(["champion",progress.flags.has("bounty_"+str(post[0]))])
	for object: Array in data.objects:
		var id: String=str(object[2])
		match str(object[0]):
			"npc":
				if carries(progress,id): list.append(["letter",false])
				elif progress.flags.has("delivered_"+id): list.append(["letter",true])
			"door":
				if id.begins_with("trial_") and TRIALS.has(id.trim_prefix("trial_")): list.append(["trial",progress.flags.has(id)])
				# A night gate shows once its lantern burns.
				var yokai: String=id.trim_prefix("night_")
				if id.begins_with("night_") and RoninArts.YOKAI.has(yokai) and RoninArts.gate_open(progress,yokai): list.append(["night",RoninArts.beaten(progress,yokai)])
			"jizo": list.append(["jizo",progress.flags.has(id)])
	return list

## The same in words, for whoever wonders where to go: only what is still open.
static func open_here(progress: Node,data: Dictionary) -> String:
	var list: Array[String]=[]
	if data.has("boss_id") and not progress.flags.has(str(data.boss_id)+"_defeated"): list.append("its guardian still stands")
	var unmet: int=0
	for mark: Array in marks(progress,data):
		if mark[1]: continue
		match str(mark[0]):
			"champion": list.append("%s holds the road" % CHAMPIONS[data.champion[0]].name)
			"letter": list.append("somebody waits for a letter")
			"trial": list.append("a trial of your master")
			"night": list.append("a night gate, and its lantern burns")
			"jizo": unmet+=1
	if unmet>0: list.append("a Jizō nobody has greeted" if unmet==1 else "%d Jizō nobody has greeted" % unmet)
	return "  ·  ".join(list) if not list.is_empty() else "nothing left undone here"

## Whether a technique has been mastered in one of the trials.
static func mastered(progress: Node,skill: String) -> bool:
	for trial: String in TRIALS:
		if TRIALS[trial].skill==skill: return progress.flags.has("trial_"+trial)
	return false

## The champion who stole somebody's letter.
static func thief(person: String) -> String:
	for id: String in CHAMPIONS:
		if CHAMPIONS[id].letter==person: return id
	return ""

## A letter in the ronin's satchel that belongs to this person.
static func carries(progress: Node,person: String) -> bool:
	return LETTERS.has(person) and progress.flags.has("bounty_"+thief(person)) and not progress.flags.has("delivered_"+person)

## The letter as he reads it once it is his to carry, with the name of whoever still waits for it.
static func letter_pages(person: String) -> Array[String]:
	var pages: Array[String]=[]
	pages.assign(LETTERS[person].letter)
	pages.append("It belongs to %s  ·  %s. Somebody is still waiting for it." % [str(LETTERS[person].name).replace("The ","the "),LETTERS[person].where])
	return pages

static func thanks_pages(person: String) -> Array[String]:
	var pages: Array[String]=[]
	pages.assign(LETTERS[person].thanks)
	return pages

static func delivered(progress: Node) -> int:
	return LETTER_ORDER.filter(func(person: String) -> bool: return progress.flags.has("delivered_"+person)).size()

static func seals(progress: Node) -> int:
	return TRIAL_ORDER.filter(func(trial: String) -> bool: return progress.flags.has("trial_"+trial)).size()

## The mirror in the dojo wakes once the five lessons are learned.
static func mirror_open(progress: Node) -> bool:
	return seals(progress)==TRIAL_ORDER.size()

## What he sees in the mirror while it does not let him through.
static func mirror_pages(progress: Node) -> Array[String]:
	if progress.flags.has("kage_defeated"): return ["THE BLACK MIRROR","An old man looks back at you, with a letter in his coat. When you bow, he bows. Neither of you is late."]
	var filled: String=["All five are empty.","One of them holds a seal.","Two of them hold a seal.","Three of them hold a seal.","Four of them hold a seal."][clampi(seals(progress),0,4)]
	return ["THE BLACK MIRROR","A round mirror of black bronze, older than the dojo. It shows the straw targets, the banners and the lamps. It does not show you.","Five settings run around its frame. "+filled]

static func letter_line(progress: Node) -> String:
	return "LETTERS  %d / %d" % [delivered(progress),LETTERS.size()]

static func trial_line(progress: Node) -> String:
	return "TRIALS  %d / %d" % [seals(progress),TRIALS.size()]

## Words for the gift a reader gives.
static func gift_text(kind: String) -> Array:
	match kind:
		"seal": return ["A FATHER'S ARMOUR · +1 HEALTH SEAL","One more health seal, already filled."]
		"ki": return ["A PRAYER CORD · +25 SPIRIT","Your Spirit bar grows. More techniques between your cuts."]
	return ["ONE MORE BREATH","You can kneel for one more Healing Breath between two shrines."]
