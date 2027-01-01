class_name RoninFaces
extends RefCounted
## "Faces of the road": everybody the ronin crosses blades with, as they stand on the painted scroll
## (ui/faces_page.gd). Who he has beaten is read from the flags; how it went (how often they met, how
## often he fell, and the fight he won) is kept in Progress.records. Free of autoload names, like
## RoninWorld: callers hand in the progress.

## The five lands, in the order of the road. The fourth in each is its guardian.
const LANDS: Array=[
	["gonta","bunbuku","jorogumo","kagemaru","okon"],
	["gankei","raitaro","karasu_tengu","tetsu_oni","omukade"],
	["groom","umibozu","kappa","chochin","oroku"],
	["shirogane","iwao","kamaitachi","yukiko","mochizuki"],
	["jubei","gashadokuro","wanyudo","kurogane","nurarihyon"]]
## He stands alone at the end of the scroll.
const LAST: String="kage"
## Where the ten of RoninArts.YOKAI are not: the guardians, those beside the road and the thieves.
const PLACES: Dictionary={"kagemaru":"kagemaru_arena","tetsu_oni":"tetsu_arena","chochin":"chochin_arena","yukiko":"yukiko_arena","kurogane":"kurogane_arena",
	"jorogumo":"spider_nest","karasu_tengu":"tengu_perch","kappa":"kappa_pool","kamaitachi":"weasel_den","wanyudo":"wheel_yard","kage":"mirror_hall",
	"gonta":"bamboo_grove","gankei":"bell_court","groom":"lantern_village","shirogane":"snow_trail","jubei":"castle_gate"}
## Name and title of the eleven who have no table of their own (the same as on their name cards).
const NAMES: Dictionary={"kagemaru":["Kagemaru","The Bamboo Shadow"],"tetsu_oni":["Tetsu-Oni","The Iron Ogre"],"chochin":["Lady Chōchin","The Lantern Bride"],
	"yukiko":["Yukiko","The Frost Onna-musha"],"kurogane":["Lord Kurogane","The Fallen Shōgun"],"jorogumo":["Jorōgumo","The Spider of the Hollow"],
	"karasu_tengu":["Karasu-Tengu","The Crow of the Peak"],"kappa":["Kappa","The River Imp"],"kamaitachi":["Kamaitachi","The Sickle Wind"],
	"wanyudo":["Wanyūdō","The Burning Wheel"],"kage":["Kage","The One Who Stayed Behind"]}
## What stands under a figure whose full name is too long for it.
const SHORT: Dictionary={"gonta":"Gonta","gankei":"Gankei","groom":"The Groom","shirogane":"Shirogane","jubei":"Jūbei","kurogane":"Kurogane"}
## Everybody: [what people say before he has been there, the tale, what became of them]
const TALES: Dictionary={
	"gonta":["A notice hangs in the grove. Somebody there robs the letter carriers.",
		"He robs the letter carriers and keeps what they carried. He cannot read. He says a letter is worth more while somebody is still waiting for it.",
		"Kaede's letter was under his belt, still sealed. He had never even looked."],
	"bunbuku":["A night gate stands in the bamboo grove. Behind it, something is boiling.",
		"A monk set an old kettle on the fire, and it grew four legs and a tail. It has been angry about the fire ever since.",
		"It sits still now and lets you make tea. It only growls when the water boils."],
	"jorogumo":["Every evening somebody plays the koto behind a rotten fence in the grove.",
		"She plays the koto in the hollow, and people follow the music. Down to the belt she is a lady. Nobody who looked further came home to tell about it.",
		"Kaede walked home the same evening. The koto still hangs in the web, and sometimes the wind plays it."],
	"kagemaru":["Something quicker than bandits watches from the bamboo.",
		"Lord Kurogane's spy. He could stand in an empty room and not be seen. When his lord changed he did not ask why. He only asked whom to stop.",
		"Under the torn hood there was grey hair. He had been watching this road as long as you have been walking it."],
	"okon":["Red gates stand in the dark behind the clearing. People leave fried tofu there.",
		"People leave fried tofu at her shrine, and do not ask who eats it. She has nine tails, and nine different stories about how she got them.",
		"Her fires lit your way back through the gates. You left some tofu. It seemed polite."],
	"gankei":["One of the temple's monks no longer opens the gate to anybody.",
		"He broke his vows one after the other and counted them on his beads. The letter he kept back would have warned the whole temple.",
		"His beads rolled down all of the thousand steps. The children are still finding them."],
	"raitaro":["On the Thousand Steps there is thunder without any rain.",
		"He stole his father's drums, and now he will not come down. He is not angry. He is only loud, and nobody has ever told him the difference.",
		"The storm moved on. High above, somebody very large was calling him home for supper."],
	"karasu_tengu":["A black feather, as long as a man's arm, lies behind the courtyard wall.",
		"He took the temple's sutra box so that somebody would climb up and fight him for it. He tests every sword that comes this far, and keeps the ones that fail.",
		"He gave the box back, and he bowed. Long ago a young lord named Kurogane had made him bow too."],
	"tetsu_oni":["Something heavy paces beneath the great bell.",
		"He came down from the mountain the night the castle burned, and lay down under the great bell. Some say that he guards it. Nobody has asked him.",
		"When he fell, the bell rang once, all by itself. That night the temple slept until morning."],
	"omukade":["The bell tower stands on an old mine. The lamps down there are still burning.",
		"The miners dug until the mountain moved. What they had taken for a vein of iron turned over and looked at them.",
		"The mine is quiet now. Nobody has gone down to count whether there were really a hundred legs."],
	"groom":["Somebody walks through the flooded village in wedding clothes.",
		"The boats had stopped, so he went on foot and followed the lanterns. They were the wrong ones. He is still dressed for his wedding.",
		"The letter in his sleeve was his own. He had carried it under water all this time, and it was dry."],
	"umibozu":["The fishermen have run out of barrels. They do not like to say why.",
		"He rises in front of a boat and asks for a barrel. Sailors give him one without a bottom, and row for their lives while he tries to fill it.",
		"The water lay flat again. Something large swam away below, still looking for a barrel."],
	"kappa":["Cucumbers are tied to a post at the edge of the reeds.",
		"It took the cucumbers, and then it took the boat. A thief, but a polite one: whoever bows gets a bow in return, and then the water runs out of the dish on its head.",
		"It gave back the boat, and most of the cucumbers."],
	"chochin":["A bride waits at the end of the pier. Her groom never came.",
		"Her groom was to come over the water by lantern light. She has kept the lanterns burning ever since. They bring her everyone but him.",
		"All her lanterns went out at once, like the lights of a house when the last guest has come home."],
	"oroku":["Beyond the pier stands an inn with rooms from two copper coins.",
		"A clean room, hot soup, two copper coins. After midnight her head goes round the house to see whether everyone is asleep. The rest of her stays in the kitchen.",
		"The inn is still open. Since that night, the guests lock their doors and sleep better."],
	"shirogane":["One of the wolves in the pass is not hunting. It is waiting.",
		"The pass belongs to the pack, and the pack follows the white wolf. A letter carrier once dropped his bag and ran. One letter smelled of a warm kitchen.",
		"The pack stood on the ridge and watched you go. Not one of them followed."],
	"iwao":["No stone has been cut in the quarry for years. Somebody still throws them.",
		"The quarrymen threw stones at him once. He kept the stones, and then he kept the quarry. He counts his blows while he strikes: one, two, three.",
		"He sat down in the snow and held out a stone to you. A small one. It was not for throwing."],
	"kamaitachi":["Behind a wall of hollow ice, something howls with the wind.",
		"Three cuts and no blood: you only notice by the fire that your coat is open. It scattered the courier's letters because they fluttered so nicely.",
		"The last bundle of letters was its bed. Hana counted them twice. They were all there."],
	"yukiko":["The pass is closed, by order of General Yukiko.",
		"Lord Kurogane's finest blade. She closed the pass because he told her to, and then the snow closed over her. Nobody ever took the order back.",
		"Under the ice her hand was warm. She looked at the letter, and let it pass."],
	"mochizuki":["Tonight the moon over the frozen shrine is empty.",
		"On clear nights you can see him up there, pounding rice cakes with his mallet. He came down to find out who was making more noise than he does.",
		"He went home in a single jump. If you look closely, the moon has had a dent since then."],
	"jubei":["The gate of the castle burns, and its captain has not left it.",
		"Captain of the gate. The castle burned and his men ran. He stayed, because nobody had come to relieve him.",
		"You told him that his watch was over. He put down his sword as if it had been heavy for years."],
	"gashadokuro":["Nobody ever buried the dead before the castle. At night the field is not quiet.",
		"Too many fell here to be counted, and nobody came to bury them. At night they stand up as one. They want a grave. All they remember is hunger.",
		"The bones lay down one after the other. In the morning somebody had put a small stone on the field."],
	"wanyudo":["Inside the scorched storehouse something rolls back and forth, and laughs.",
		"A burning wheel with a face in its hub. It carries the damned down to hell. When there are none, it rolls through the storehouse and laughs.",
		"An iron hoop was left in the ashes. Genzō has hung it over his forge."],
	"kurogane":["Above the keep the fire is loudest. Your old master waits there.",
		"He taught you every cut you know. A light in the fog promised him that he would never lose again. It cost him his name, his lands, and every memory of you.",
		"He had asked for this letter himself: bring it back to me, if I forget who I am. You brought it."],
	"nurarihyon":["When nine lanterns have gone out, one will still be burning.",
		"He walks into your house in the evening, drinks your tea, and you take him for the master. So did the hundred demons. Nobody remembers asking him in.",
		"The parade was home before sunrise. He stayed for tea."],
	"kage":["A round black mirror hangs in the dojo. You are not in it.",
		"That night at the castle you walked out through the gate. He stayed. He has been standing there ever since, with your face and your sword.",
		"He asked you to carry it for both of you. Then he stepped back into your feet, where a shadow belongs."]}

static func order() -> Array[String]:
	var list: Array[String]=[]
	for land: Array in LANDS: list.append_array(land)
	list.append(LAST)
	return list

static func thief(id: String) -> bool: return RoninQuests.CHAMPIONS.has(id)
static func name_of(id: String) -> String: return str(NAMES[id][0]) if NAMES.has(id) else str(RoninQuests.CHAMPIONS[id].name) if thief(id) else str(RoninArts.YOKAI[id].name)
static func short_name(id: String) -> String: return str(SHORT.get(id,name_of(id)))
static func title_of(id: String) -> String: return str(NAMES[id][1]) if NAMES.has(id) else str(RoninQuests.CHAMPIONS[id].title) if thief(id) else str(RoninArts.YOKAI[id].title)
static func place_of(id: String) -> String: return str(PLACES[id]) if PLACES.has(id) else str(RoninArts.YOKAI[id].room)
static func land_of(id: String) -> int:
	for index in LANDS.size():
		if LANDS[index].has(id): return index
	return -1

# --- What he knows of them --------------------------------------------------------------------------
static func beaten(progress: Node,id: String) -> bool: return progress.flags.has(("bounty_" if thief(id) else "")+id+("" if thief(id) else "_defeated"))
## Journeys from before the scroll have no record: whoever was where they wait has seen them.
static func met(progress: Node,id: String) -> bool:
	return beaten(progress,id) or int(progress.records.get(id,{}).get("met",0))>0 or progress.visited.has(place_of(id))
static func beaten_count(progress: Node) -> int:
	return order().filter(func(id: String) -> bool: return beaten(progress,id)).size()
## Beaten, and not looked at on the scroll since.
static func fresh(progress: Node,id: String) -> bool:
	return beaten(progress,id) and progress.records.has(id) and not progress.records[id].get("shown",false)
static func fresh_count(progress: Node) -> int:
	return order().filter(func(id: String) -> bool: return fresh(progress,id)).size()
## The face the scroll opens at: a new one, or else the one he met last.
static func latest(progress: Node) -> String:
	var found: String=""
	var when: float=-1.0
	for id in order():
		var at: float=float(progress.records.get(id,{}).get("at",-1.0))+(1e9 if fresh(progress,id) else 0.0)
		if at>when:
			when=at
			found=id
	return found if not found.is_empty() else order()[0]

static func tale(id: String) -> String: return str(TALES[id][1])
static func ending(id: String) -> String: return str(TALES[id][2])
static func rumour(id: String) -> String: return str(TALES[id][0])

## What is left to whoever beats them.
static func gift(progress: Node,id: String) -> String:
	if thief(id): return "a letter for %s" % str(RoninQuests.LETTERS[RoninQuests.CHAMPIONS[id].letter].name).replace("The ","the ").replace("His ","his ")
	if id==LAST: return "a new look: the Dawn Ronin"
	if RoninArts.YOKAI.has(id): return "a secret art: %s" % RoninArts.title(RoninArts.of_boss(id))
	if progress.SKILL_FROM_BOSS.has(id): return "the skill %s, and one more cord" % RoninSkills.title(progress.SKILL_FROM_BOSS[id])
	match str(progress.REWARD_FROM_BOSS.get(id,"")):
		"seal": return "one more health seal"
		"ki": return "+25 Spirit"
	return "the road to the dawn, and one more cord"

static func clock(seconds: float) -> String: return "%d:%02d" % [int(seconds)/60,int(seconds)%60]
static func times(count: int,one: String,many: String) -> String: return "%d %s" % [count,one if count==1 else many]

## How it went: two short lines.
static func record(progress: Node,id: String) -> Array[String]:
	var kept: Dictionary=progress.records.get(id,{})
	var count: int=int(kept.get("met",0))
	var falls: int=int(kept.get("falls",0))
	var lines: Array[String]=[]
	if beaten(progress,id):
		if count==0: lines.append("Beaten, before anybody kept count")
		else:
			var cost: int=int(kept.get("seals",0))
			if count==1: lines.append("Beaten at the first meeting")
			else: lines.append("Beaten at meeting %d" % count+(", after "+times(falls,"fall","falls") if falls>0 else ""))
			lines.append("The fight took %s and cost %s" % [clock(float(kept.get("time",0.0))),"nothing" if cost==0 else times(cost,"seal","seals")])
	elif count>0:
		lines.append(times(count,"meeting","meetings")+(", "+times(falls,"fall","falls") if falls>0 else ""))
		lines.append("Not beaten yet")
	else: lines.append("Seen, but not fought yet" if met(progress,id) else "You have not met")
	return lines
