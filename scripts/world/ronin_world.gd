class_name RoninWorld
extends RefCounted
## The Old Ronin's road: five connected regions, each with its own palette, weather, enemies and
## a guardian's arena behind a locked gate. The rooms themselves are in RoninRooms. Free of autoload
## names so tests can load it before the singletons exist; callers hand in the Progress node where
## needed.

## Region look and sound. Palettes are small and hand-picked for a pixel-art read.
const REGIONS: Array[Dictionary]=[
	{"id":"bamboo","name":"Bamboo Forest","kanji":"竹林","subtitle":"Green mist, falling leaves, and bandits in the grove","music":"bamboo","ambience":"forest",
		"sky_top":Color("2c5a4c"),"sky_bottom":Color("a6cfa2"),"far":Color("5b8d72"),"mid":Color("356a50"),"near":Color("1d4231"),"fog":Color("d6ecd0"),
		"ground":Color("3b2d22"),"ground_dark":Color("231a14"),"top":Color("5f9440"),"trim":Color("86ba52"),"edge":Color("cbe89a"),"accent":Color("efe08a"),"dark":Color("12201a")},
	{"id":"temple","name":"Mountain Temple","kanji":"山寺","subtitle":"A thousand steps, silent bells, and the ogre of the tower","music":"temple","ambience":"temple",
		"sky_top":Color("3a2950"),"sky_bottom":Color("eb9a6c"),"far":Color("6d4f70"),"mid":Color("4b3653"),"near":Color("2a1f34"),"fog":Color("f5cba8"),
		"ground":Color("5a5762"),"ground_dark":Color("34313b"),"top":Color("8f8b93"),"trim":Color("b8392c"),"edge":Color("e2d2bd"),"accent":Color("f4a85b"),"dark":Color("1c1523")},
	{"id":"swamp","name":"Lantern Swamp","kanji":"灯沼","subtitle":"Night fog, floating lanterns, and the drowned who follow them","music":"swamp","ambience":"swamp",
		"sky_top":Color("0a0f25"),"sky_bottom":Color("26375e"),"far":Color("1b2645"),"mid":Color("121a34"),"near":Color("0a1023"),"fog":Color("7189ab"),
		"ground":Color("2c2a22"),"ground_dark":Color("16150f"),"top":Color("4c5b3a"),"trim":Color("8b6a3b"),"edge":Color("ddb46b"),"accent":Color("ffb347"),"dark":Color("05070e")},
	{"id":"snow","name":"Frozen Pass","kanji":"雪峠","subtitle":"Snowstorm, slippery ice, and the wind that pushes you back","music":"snow","ambience":"snow",
		"sky_top":Color("6c7f98"),"sky_bottom":Color("cbd8e4"),"far":Color("a9b8c9"),"mid":Color("8091a6"),"near":Color("4f5e72"),"fog":Color("eff4f9"),
		"ground":Color("3d4757"),"ground_dark":Color("232a35"),"top":Color("f3f7fb"),"trim":Color("a3c8e0"),"edge":Color("ffffff"),"accent":Color("c4e8ff"),"dark":Color("1c232e")},
	{"id":"castle","name":"Burning Castle","kanji":"炎城","subtitle":"A red sky, falling embers, and floors that give way","music":"castle","ambience":"castle",
		"sky_top":Color("2a0c0c"),"sky_bottom":Color("c5441d"),"far":Color("5c1f17"),"mid":Color("3b1510"),"near":Color("200b08"),"fog":Color("ff8b3e"),
		"ground":Color("3b3131"),"ground_dark":Color("221b1b"),"top":Color("5c4b45"),"trim":Color("db561f"),"edge":Color("ffb46c"),"accent":Color("ff6b1b"),"dark":Color("130707")}]

## Behind the black mirror: no land of its own, only a moon and black water. Same keys as a region.
const MIRROR: Dictionary={"id":"mirror","name":"Beyond the Mirror","kanji":"影","subtitle":"Black water, and somebody who has been waiting","music":"mirror","duel":"mirror","after":"dawn","ambience":"temple",
	"sky_top":Color("03040a"),"sky_bottom":Color("262b47"),"far":Color("1b1f33"),"mid":Color("121526"),"near":Color("0a0c18"),"fog":Color("a9b6dc"),
	"ground":Color("0a0d19"),"ground_dark":Color("05070f"),"top":Color("39405c"),"trim":Color("7f89a8"),"edge":Color("dfe6fa"),"accent":Color("ff4a5e"),"dark":Color("04050b"),"tint":Color(.50,.57,.80)}

## The main road in order; the dojo and the dawn are reached from it.
const ROUTE: Array[String]=["forest_edge","bamboo_grove","kagemaru_arena","temple_steps","bell_court","tetsu_arena","drowned_fields","lantern_village","chochin_arena","snow_trail","glacier_cliffs","yukiko_arena","castle_gate","castle_keep","kurogane_arena","dawn"]
const ROOM_IDS: Array[String]=["forest_edge","dojo","bamboo_grove","kagemaru_arena","spider_hollow","spider_nest",
	"temple_steps","bell_court","tetsu_arena","tengu_ascent","tengu_perch",
	"drowned_fields","lantern_village","chochin_arena","reed_marsh","kappa_pool",
	"snow_trail","glacier_cliffs","yukiko_arena","wind_gorge","weasel_den",
	"castle_gate","castle_keep","kurogane_arena","smoldering_store","wheel_yard","dawn",
	"trial_leaf","trial_bell","trial_lantern","trial_wind","trial_ember","mirror_hall",
	"kettle_hollow","fox_shrine","thunder_terrace","centipede_pit","black_shallows",
	"quiet_inn","ape_quarry","moon_field","unburied_field","last_lantern"]
## The arenas of the night parade, in the order of RoninArts.PARADE. Like the trials they are part of
## the room their gate stands in: no road leads there and no map shows them.
const NIGHT_ROOMS: Array[String]=["kettle_hollow","fox_shrine","thunder_terrace","centipede_pit","black_shallows",
	"quiet_inn","ape_quarry","moon_field","unburied_field","last_lantern"]
const START_ROOM: String="forest_edge"
const START_POSITION:=Vector2(220,600)
## Shrines: where the ronin rests, saves and returns after a fall (40 px above the shrine).
## (Long rooms have a second one further on, see RoninRooms.)
const CHECKPOINTS: Dictionary={"forest_edge":Vector2(170,600),"bamboo_grove":Vector2(170,600),"kagemaru_arena":Vector2(170,600),
	"temple_steps":Vector2(170,1000),"bell_court":Vector2(170,600),"tetsu_arena":Vector2(170,600),
	"drowned_fields":Vector2(170,600),"lantern_village":Vector2(170,600),"chochin_arena":Vector2(170,600),
	"snow_trail":Vector2(170,600),"glacier_cliffs":Vector2(170,1400),"yukiko_arena":Vector2(170,600),
	"castle_gate":Vector2(170,600),"castle_keep":Vector2(170,1800),"kurogane_arena":Vector2(170,600),
	"spider_hollow":Vector2(330,600),"spider_nest":Vector2(170,600),"tengu_ascent":Vector2(330,1000),"tengu_perch":Vector2(170,600),
	"reed_marsh":Vector2(330,600),"kappa_pool":Vector2(170,600),"wind_gorge":Vector2(330,600),"weasel_den":Vector2(170,600),
	"smoldering_store":Vector2(330,600),"wheel_yard":Vector2(170,600),
	"trial_leaf":Vector2(330,600),"trial_bell":Vector2(330,600),"trial_lantern":Vector2(330,600),"trial_wind":Vector2(330,1000),"trial_ember":Vector2(330,2200),
	"mirror_hall":Vector2(230,600),
	"kettle_hollow":Vector2(170,600),"fox_shrine":Vector2(170,600),"thunder_terrace":Vector2(170,600),"centipede_pit":Vector2(170,600),"black_shallows":Vector2(170,600),
	"quiet_inn":Vector2(170,600),"ape_quarry":Vector2(170,600),"moon_field":Vector2(170,600),"unburied_field":Vector2(170,600),"last_lantern":Vector2(170,600)}
## One lore scroll per region.
const SCROLLS: Array[String]=["scroll_forest","scroll_temple","scroll_swamp","scroll_snow","scroll_castle"]
## Guardian of each region (boss ids as their encounters are currently built).
const GUARDIANS: Array[String]=["kagemaru","tetsu_oni","chochin","yukiko","kurogane"]
## The mini-boss at the end of each region's side area.
const MINI_BOSSES: Array[String]=["jorogumo","karasu_tengu","kappa","kamaitachi","wanyudo"]
## The five old omamori behind the cracked walls of the side areas, one per region. The other seven
## hang along the road (Omamori.ORDER has all twelve).
const CHARMS: Array[String]=["charm_bamboo","charm_temple","charm_swamp","charm_snow","charm_castle"]
## Passages that are not the left and right exits: [target room, arrival point, prompt, look].
## A door with a fifth entry is hidden behind that breakable wall until it is broken.
const DOORS: Dictionary={
	"dojo":["dojo",Vector2(330,600),"Enter the training dojo","dojo"],
	"forest_edge":["forest_edge",Vector2(2900,600),"Return to the forest road","dojo"],
	"spider_hollow":["spider_hollow",Vector2(220,600),"Push through into the hollow","bamboo_path","hollow_fence"],
	"hollow_return":["bamboo_grove",Vector2(2680,600),"Return to the grove","bamboo_path"],
	"nest_return":["bamboo_grove",Vector2(2680,600),"Return to the grove","bamboo_path"],
	"tengu_path":["tengu_ascent",Vector2(220,1000),"Climb the crow's trail","mountain_path"],
	"ascent_return":["bell_court",Vector2(3550,600),"Return to the courtyard","mountain_path"],
	"perch_return":["bell_court",Vector2(3550,600),"Return to the courtyard","mountain_path"],
	"kappa_marsh":["reed_marsh",Vector2(220,600),"Wade into the reeds","reed_path"],
	"marsh_return":["drowned_fields",Vector2(3920,600),"Return to the rice fields","reed_path"],
	"pool_return":["drowned_fields",Vector2(3920,600),"Return to the rice fields","reed_path"],
	"wind_gorge":["wind_gorge",Vector2(220,600),"Enter the howling cave","ice_cave","gorge_ice"],
	"gorge_return":["glacier_cliffs",Vector2(2200,560),"Return to the cliffs","ice_cave"],
	"den_return":["glacier_cliffs",Vector2(2200,560),"Return to the cliffs","ice_cave"],
	"storehouse":["smoldering_store",Vector2(220,600),"Enter the burning storehouse","store_door"],
	"store_return":["castle_gate",Vector2(2360,600),"Return to the burning gate","store_door"],
	"yard_return":["castle_gate",Vector2(2360,600),"Return to the burning gate","store_door"],
	# The five trials of the master, each behind a black gate off the road.
	"trial_leaf":["trial_leaf",Vector2(170,600),"Enter the Trial of the Falling Leaf","trial"],
	"trial_leaf_return":["bamboo_grove",Vector2(2830,260),"Return to the grove","trial"],
	"trial_bell":["trial_bell",Vector2(170,600),"Enter the Trial of the Silent Bell","trial"],
	"trial_bell_return":["bell_court",Vector2(2665,245),"Return to the courtyard","trial"],
	"trial_lantern":["trial_lantern",Vector2(170,600),"Enter the Trial of the Drowned Lights","trial"],
	"trial_lantern_return":["lantern_village",Vector2(2660,330),"Return to the village","trial"],
	"trial_wind":["trial_wind",Vector2(170,1000),"Enter the Trial of the Howling Wind","trial"],
	"trial_wind_return":["glacier_cliffs",Vector2(3340,200),"Return to the cliffs","trial"],
	"trial_ember":["trial_ember",Vector2(170,2200),"Enter the Trial of Embers","trial"],
	"trial_ember_return":["castle_gate",Vector2(2220,245),"Return to the burning gate","trial"],
	# The ten gates of the night parade (RoninArts.YOKAI tells which lantern burns when).
	"night_bunbuku":["kettle_hollow",Vector2(170,600),"Go through the night gate","night"],
	"night_bunbuku_return":["bamboo_grove",Vector2(3312,600),"Return to the grove","night"],
	"night_okon":["fox_shrine",Vector2(170,600),"Go through the night gate","night"],
	"night_okon_return":["kagemaru_arena",Vector2(1610,600),"Return to the clearing","night"],
	"night_raitaro":["thunder_terrace",Vector2(170,600),"Go through the night gate","night"],
	"night_raitaro_return":["temple_steps",Vector2(1700,840),"Return to the steps","night"],
	"night_omukade":["centipede_pit",Vector2(170,600),"Go through the night gate","night"],
	"night_omukade_return":["tetsu_arena",Vector2(1610,600),"Return to the bell tower","night"],
	"night_umibozu":["black_shallows",Vector2(170,600),"Go through the night gate","night"],
	"night_umibozu_return":["drowned_fields",Vector2(4400,600),"Return to the rice fields","night"],
	"night_oroku":["quiet_inn",Vector2(170,600),"Go through the night gate","night"],
	"night_oroku_return":["chochin_arena",Vector2(1640,600),"Return to the pier","night"],
	"night_iwao":["ape_quarry",Vector2(170,600),"Go through the night gate","night"],
	"night_iwao_return":["glacier_cliffs",Vector2(400,1400),"Return to the cliffs","night"],
	"night_mochizuki":["moon_field",Vector2(170,600),"Go through the night gate","night"],
	"night_mochizuki_return":["yukiko_arena",Vector2(1610,600),"Return to the frozen shrine","night"],
	"night_gashadokuro":["unburied_field",Vector2(170,600),"Go through the night gate","night"],
	"night_gashadokuro_return":["castle_gate",Vector2(3985,600),"Return to the burning gate","night"],
	"night_nurarihyon":["last_lantern",Vector2(170,600),"Go through the night gate","night"],
	"night_nurarihyon_return":["castle_gate",Vector2(2720,600),"Return to the burning gate","night"],
	# (The mirror in the dojo opens only to five seals: see Main.interact().)
	"mirror_return":["dojo",Vector2(1810,600),"Step back through the mirror","mirror"]}
## Characters whose words change once a mini-boss falls: character -> mini-boss.
const SIDE_STORIES: Dictionary={"kaede":"jorogumo","ichiro":"karasu_tengu","taro":"kappa","hana":"kamaitachi","genzo":"wanyudo"}

static func region(index: int) -> Dictionary:
	return REGIONS[clampi(index,0,REGIONS.size()-1)]

## The colours and the music of a room: those of its region, the mirror's, or the region's at night
## (NightSky.COLOURS) for an arena of the parade.
static func palette_of(index: int,view: String) -> Dictionary:
	if view=="mirror": return MIRROR
	if not NightSky.COLOURS.has(view): return region(index)
	var palette: Dictionary=region(index).duplicate()
	palette.merge(NightSky.COLOURS[view],true)
	return palette

## Every room of the road (see RoninRooms, where they are written). `room` builds one of them only.
static func all_rooms() -> Dictionary: return RoninRooms.all()
static func room(id: String) -> Dictionary: return RoninRooms.room(id)

## Spawn point when arriving through the left or right exit of a room.
static func entry_point(data: Dictionary,from_left: bool) -> Vector2:
	if from_left: return Vector2(150,float(data.get("exit_left_y",640.0))-40)
	return Vector2(data.size.x-150,float(data.get("exit_right_y",640.0))-40)

static func objective(progress: Node) -> String:
	# One plain sentence for the pause menu and map: where the road goes next.
	if progress.completed: return "The letter has been delivered. Walk the five lands again, or begin a new journey."
	if not progress.flags.has(GUARDIANS[0]+"_defeated"): return "Cross the Bamboo Forest and face the guardian of the Moonlit Clearing."
	if not progress.flags.has(GUARDIANS[1]+"_defeated"): return "Climb the Thousand Steps to the Mountain Temple's bell tower."
	if not progress.flags.has(GUARDIANS[2]+"_defeated"): return "Cross the Lantern Swamp to the Bride's Pier."
	if not progress.flags.has(GUARDIANS[3]+"_defeated"): return "Brave the Frozen Pass and climb to the Frozen Shrine."
	if not progress.flags.has(GUARDIANS[4]+"_defeated"): return "Storm the Burning Castle and climb to the keep summit."
	return "Carry the letter into the dawn beyond the castle."

static func scroll_line(progress: Node) -> String:
	return "SCROLLS  %d / %d" % [progress.keepsakes.size(),SCROLLS.size()]

static func charm_line(progress: Node) -> String:
	return "OMAMORI  %d / %d" % [progress.found_omamori().size(),Omamori.ORDER.size()]

## A side-area character speaks differently once the mini-boss of their story has fallen, and the
## reader of a lost letter once it has arrived. The woodcutter also has a daughter to talk about.
static func npc_line(id: String,progress: Node) -> String:
	if SIDE_STORIES.has(id) and progress.flags.has(str(SIDE_STORIES[id])+"_defeated"): return id+"_after"
	if progress.flags.has("delivered_"+id): return id+("_home" if id=="woodcutter" and progress.flags.has("jorogumo_defeated") else "_letter")
	return id

static func text(id: String) -> Array[String]:
	if RoninArts.SIGNS.has(id):
		var sign_lines: Array[String]=[]
		sign_lines.assign(RoninArts.SIGNS[id])
		return sign_lines
	var texts: Dictionary={
	"intro_controls":["THE OLD RONIN","{move} to move. {jump} jumps; hold it for height. {attack} draws the katana; press it again to chain up to three cuts. {interact} reads and talks.","Shrines keep your place as you walk past. Press {interact} at one to rest and restore health.","Signs teach what every swordsman knows. The old standing stones are Lord Kurogane's: he set them along this road when you were a boy, one for each technique. Walk past one, and you will remember."],
	"ronin_dash":["THE DASH · {dash}","{dash} makes a short, fast dash. While dashing you pass through blows unharmed.","It needs a breath to recover. The stone ahead remembers how to dash in the air as well."],
	"ronin_parry":["THE PARRY · {parry}","Press {parry} just before a blow lands, facing it. A perfect parry turns the blade aside, stuns the attacker and fills your Spirit. A parried arrow flies back at the archer.","Raise it too early and you are open. Ground-wide shockwaves cannot be parried: jump or dash through them."],
	"ronin_heavy":["IAIDO STRIKE · {heavy}","Hold {heavy} to ease the blade back into its scabbard, then release for one fast drawing cut that carries you forward.","It breaks guards and costs Spirit. Hold it longer for a stronger cut. The gold bar under your health is your Spirit: every cut that lands and every parry fills it."],
	"bandit_lesson":["BANDITS OF THE GROVE","They raise the blade before the lunge. Parry {parry} as it falls, or dash {dash} through and cut their back."],
	"archer_lesson":["ARCHERS","An archer draws for a breath before loosing. A parried arrow flies back at its owner. Close the distance; archers hop away from a blade."],
	"kagemaru_warning":["A WARNING CARVED IN BAMBOO","TURN BACK. THE CLEARING BELONGS TO THE SHADOW OF LORD KUROGANE."],
	"kagemaru_tip":["MOONLIT CLEARING","Kagemaru warns before every strike. Every cut shakes him a little, a parry shakes him most. When the gold bar under his health is full, he reels: {up} + {attack} throws him into the air, once.","A parried kunai flies back at him. When he splits into shadows, look at the ground: only the real Kagemaru casts a shadow."],
	"dojo_combo":["THE DOJO","Straw targets never strike back. Press {attack} up to three times to chain the cuts; each cut steps forward. The third cut hits hardest.","Hold {heavy} and release for the Iaido Strike once your Spirit is gold enough."],
	"log_lesson":["SWINGING LOGS","The bandits hang logs over the road. A log keeps its beat: let it pass and walk behind it, or dash {dash} straight through.","It hits bandits just as hard."],
	"gonta_notice":["WANTED · GONTA OF THE GROVE","He robs the letter carriers and keeps what they carried. REWARD: the thanks of everyone still waiting for a letter.","Five such thieves rule a stretch of this road. Each of them carries a letter that never arrived."],
	"dart_lesson":["STONE MASKS","When the eyes of a mask burn, a dart follows. Jump it, dash {dash} through it, or parry {parry} it like any arrow."],
	"bell_lesson":["SILENT BELLS","Strike a bell and its gate opens, but only for as long as the bell rings. Run.","A bell out of reach still answers a kunai: {up} with {skill}."],
	"drum_lesson":["THE TEMPLE DRUM","Land on the drum and it throws you up. Fall on it with a Falling Cut, {down} and {attack} in the air, and it throws you higher."],
	"lantern_lesson":["WALKING LANTERNS","The great lanterns carry whoever waits for them. The small ones carry whoever strikes them: a Falling Cut, {down} and {attack} in the air, throws you on to the next."],
	"updraft_lesson":["RISING WIND","The wind climbs the cliff here. Open the umbrella in it: {jump}, {jump} again, and hold. It will carry you up."],
	"trial_leaf_rule":["TRIAL OF THE FALLING LEAF","A leaf does not fear the thorns. It falls, and is lifted again.","{down} and {attack} in the air, onto the thorns, and on. Touch them with your feet and they will teach you."],
	"trial_bell_rule":["TRIAL OF THE SILENT BELL","The hand is quicker than the foot. Ring from afar, {up} with {skill}, and be through the gate before the bell is silent."],
	"trial_lantern_rule":["TRIAL OF THE DROWNED LIGHTS","The light you strike goes out, and comes back. So does hope. Do not look down."],
	"trial_wind_rule":["TRIAL OF THE HOWLING WIND","Do not fight the wind that lifts you. Save your strength for the one that pushes you back."],
	"trial_ember_rule":["TRIAL OF EMBERS","The fire does not hurry. It only never stops. Do the same."],
	"dojo_forms":["THE MASTER'S FORMS","Aim a technique with {up} or {down}. {up} with {attack} rises; {down} with {attack} in the air falls. {up} with {skill} throws a kunai.","Try them on the straw, one after another: hold the rising cut and go up with it, cut three times in the air, then fall on your opponent. The pause menu keeps a list of every skill you know."],
	"dojo_parry":["THE PARRY STANCE","A parry lasts a heartbeat. Raise it with {parry} just as a blow arrives. After a parry, press {attack} at once for a free counter-cut."],
	"monk_lesson":["IRON MONKS","The temple's monks hold their staves as a wall. Cuts from the front glance off. Break the guard with an Iaido Strike {heavy}, or wait for the overhead slam and answer it."],
	"air_dash_lesson":["THE BROKEN STAIR","The stair has fallen away. Jump, then press {dash} in the air to cross."],
	"komainu_lesson":["STONE GUARDIANS","The komainu lions sleep as statues until a stranger comes near. When the stone cracks, it pounces. Step back, then strike while it recovers."],
	"tetsu_warning":["THE BELL TOWER","The great bell was a gift from Lord Kurogane. Something heavy paces beneath it now."],
	"tetsu_tip":["BELL TOWER HALL","Jump the shockwave of the iron club. Parry his low sweep and the ogre reels.","When he paws the floor to charge, step aside and let the wall stop him."],
	"yurei_lesson":["YŪREI","Ghosts of the drowned drift through walls. A faded ghost cannot be cut; wait for it to show itself, sidestep its dive, then strike."],
	"villager_lesson":["THE POSSESSED","Lanterns lured these villagers into the water. They are slow, but their grasp is strong. Do not let them corner you."],
	"wall_jump_lesson":["STILT WALLS","Hold toward a wall while falling to slide, then press {jump} to kick away. Two walls close together can be climbed. Something glints on the roof above."],
	"chochin_warning":["PAPER CHARM","A lantern charm is nailed to the post: FOR THE BRIDE WHO WAITS. DO NOT KEEP HER WAITING LONGER."],
	"chochin_tip":["THE BRIDE'S PIER","Her lanterns burst into wandering fire: leave the glowing rings. Parry the lash of her hair.","When the pier goes dark she hides in one of three lanterns. The true one flickers unevenly. Jump and cut it."],
	"ice_lesson":["THE FROZEN PASS","Ice gives no grip: start and stop early. The mountain wind pushes against you on the open trail."],
	"wolf_lesson":["FROST WOLVES","They hunt in pairs, crouch, then leap. Parry the bite or jump over it."],
	"chimney_lesson":["ICE CHIMNEY","The only way up is the narrow gap between the stone pillar and the cliff. Slide down one wall, kick to the other, and climb."],
	"yukiko_warning":["BY ORDER OF GENERAL YUKIKO","THE PASS IS CLOSED. THOSE WHO CLIMB TO THE FROZEN SHRINE WILL NOT CLIMB DOWN."],
	"yukiko_tip":["FROZEN SHRINE","Yukiko's ice armour turns an ordinary cut. Shatter it with the Iaido Strike {heavy}, then strike before it grows back.","Her breath freezes you in place. In the blizzard, lean into the wind and keep away from the edges."],
	"samurai_lesson":["KUROGANE'S SAMURAI","Elite guards block a careless cut from the front. Watch for the thrust from range and parry it.","The masked oni guards do not flinch from an ordinary cut: only the Iaido Strike staggers them. Their club sends a shockwave along the ground: jump it."],
	"crumble_lesson":["COLLAPSING KEEP","Burnt floors give way a moment after you land. Keep moving. A second jump in the air carries you over the gaps."],
	"kurogane_warning":["THE KEEP SUMMIT","Above, the fire is loudest. Your old master waits there."],
	"kurogane_tip":["KEEP SUMMIT","He taught you every cut you know. He guards against careless blows and answers them.","When the red brush kanji ZAN burns across your sight, parry. Nothing else will turn that blade."],
	"dawn":["THE LAST DAWN","The fire is out. Below the castle, an old cherry tree stands where your master once taught you to hold a sword.","Lay his letter there, and the delivery is done."],
	"woodcutter":["OLD WOODCUTTER","You walk like a man carrying more than a sword. A letter? For the castle? Nobody comes back from that road.","Bandits camp in the grove past the old torii. And something quicker than bandits watches from the bamboo. Rest at the shrine before you go."],
	"monk":["TEMPLE ELDER","The bells stopped ringing the night the castle burned. Since then, the ogre in the bell tower has been restless.","Lord Kurogane prayed here once. He gave this temple its great bell. I wonder if he remembers."],
	"ferrywoman":["FERRYWOMAN","No boats tonight, traveller. The lanterns walk on their own now, and the drowned walk behind them.","A bride waits at the end of the pier. Her groom never came. Do not look at her lanterns too long."],
	"pilgrim":["FROZEN PILGRIM","The pass is closed by order of General Yukiko. She was Kurogane's finest blade, before the snow took her heart.","If you must cross, keep your Iaido sharp. They say her ice armour cracks only under a drawing cut."],
	"retainer":["DYING RETAINER","You... I know that face. You served at Lord Kurogane's side, before.","He is not himself. A demon wears his armour now. If you carry his letter, deliver it, old friend. Even if you must cut him down first."],
	"scroll_forest":["SCROLL OF THE ROAD · I","When I took this road as a boy, my master walked ahead of me. Now I walk it alone, carrying his words back to him."],
	"scroll_temple":["SCROLL OF THE BELL · II","Lord Kurogane gave the temple its bell after the war, so that the dead would hear it and rest."],
	"scroll_swamp":["SCROLL OF LANTERNS · III","The akuma came to him as a lantern in the fog: a light that promised he would never lose again."],
	"scroll_snow":["SCROLL OF SNOW · IV","Before the fall he wrote one letter and sealed it with his own blood. Bring this back to me, if I forget who I am."],
	"scroll_castle":["SCROLL OF EMBERS · V","A delivery is a promise between two people. Even when one of them no longer remembers making it."],
	"memorial":["THE LAST DELIVERY","Kurogane's letter, carried across five lands. Press {interact} to lay it beneath the cherry tree."],
	"kurogane_challenge":["LORD KUROGANE","So. You came back. You still walk like the boy I taught to hold a sword.","Do you know what I gave for this power? My name. My lands. Every memory of you.","Whatever you carry, I will not take it from you. Draw, old friend, or die where you stand."],
	# --- Side areas: hints, warnings, arena tips --------------------------------------------
	"hollow_hint":["A ROTTEN FENCE","An old bamboo fence sags under a curtain of web. A thread glitters between the stalks, and from somewhere beyond it a koto is playing.","The fence looks weak enough to cut through."],
	"jorogumo_warning":["CARVED INTO BAMBOO","DO NOT FOLLOW THE MUSIC. THE LADY OF THE HOLLOW IS NOT A LADY."],
	"jorogumo_tip":["JORŌGUMO'S NEST","She hangs out of reach and drops down on her thread. Watch the shadow on the floor, step aside, then cut her before she climbs back.","Jump her crawling spiderlings. Her webs slow you down."],
	"tengu_hint":["A CROW'S FEATHER","A black feather as long as a man's arm lies on the stones. A narrow trail climbs behind the courtyard wall toward the peak."],
	"tengu_warning":["A PILGRIM'S WARNING","The crow tengu guards the peak. He tests every sword that climbs this far, and few come back down with theirs."],
	"tengu_tip":["TENGU'S PERCH","Parry his feathers and they fly back at him. When he dives, step aside: he lands within reach.","His fan raises a gale. Lean into it and jump the wind that runs along the ground."],
	"kappa_hint":["A FISHERMAN'S OFFERING","Cucumbers are tied to a post at the edge of the reeds, an old offering to keep the river imp away. A path of planks leads into the marsh."],
	"kappa_warning":["NOTICE","THE POOL BEYOND BELONGS TO THE KAPPA. IF YOU MEET IT, BOW."],
	"kappa_tip":["KAPPA'S POOL","It dives into the pool and bursts out beneath you: move when the ripples appear.","Parry its grab and it bows, spilling the water from the dish on its head. Then it is helpless."],
	"gorge_hint":["HOLLOW ICE","This wall of ice rings hollow when the wind hits it. Something howls behind it.","A strong cut might break it."],
	"kamaitachi_warning":["SCRATCHED INTO THE ROCK","THREE CUTS AND NO BLOOD. THE WIND DID IT."],
	"kamaitachi_tip":["WEASEL'S DEN","The sickle weasel rides the wind. Jump the low wind blade and stay down for the high one.","Punish it after its whirlwind dash. The ice here gives no grip."],
	"store_hint":["A SCORCHED DOOR","The storehouse door hangs off its hinges. Inside, something round and burning rolls back and forth, and laughs."],
	"wanyudo_warning":["A SMITH'S CHALK MARK","THE WHEEL CANNOT TURN SHARP. LET IT HIT THE WALL."],
	"wanyudo_tip":["WHEEL YARD","Jump the rolling wheel, or let it smash into the wall: it topples and burns low.","Stay out of the fire it leaves behind."],
	# --- Side-area characters: before and after their mini-boss falls ----------------------
	"woodcutter_letter":["OLD WOODCUTTER","I read it every evening, about the hour when the koto used to play.","Breathe the way I showed you, old man. The mountain does not ask how strong you are. It asks how long."],
	"woodcutter_home":["OLD WOODCUTTER","She is home! She burnt the rice, and I have never eaten better.","Whatever waits at the end of your road, remember that you have already carried one thing home."],
	"monk_letter":["TEMPLE ELDER","We ring the great bell for him every evening now. If anything of him is left up there, he will know the sound."],
	"ferrywoman_letter":["FERRYWOMAN","I read it to the water. It was very quiet afterwards. Even the lanterns stood still.","Go on, traveller. There is one more letter on this road, and that one is yours."],
	"pilgrim_letter":["FROZEN PILGRIM","One more night to thaw my feet, and then down. Down! I had forgotten that a road goes both ways."],
	"retainer_letter":["DYING RETAINER","I have read it so often that the fold is giving way. Do not worry about me. This is the warmest I have been in days.","Go up, old friend. Bring him back, or bring him peace."],
	"jizo_first":["A LITTLE STONE JIZŌ","Somebody set him here long ago to look after travellers. His bib has rotted away, and it is years since anyone bowed to him.","You tie a strip of red cloth around his neck. He looks pleased, the way stones do.","There are fifteen of them beside this road, never quite on it. The first bow to each one restores you, and every fifth leaves you something to keep."],
	"mirror_wakes":["FIVE SEALS","The last seal is warm in your hand, and for a moment all five of them ring together.","Far behind you, in the dojo at the Forest Edge, something round and black has begun to shine."],
	"kage_words":["YOUR OWN SHADOW","You wear my face, old man, and you carry paper where your sword should be.","That night at the castle you walked out through the gate. I stayed. I have been standing there ever since.","Come. Let us see which of us goes back to the road."],
	"kage_after":["YOUR OWN SHADOW","The shadow lowers its blade and bows, the way you were both taught.","\"Then carry it for both of us,\" it says. And it steps back into your feet, where a shadow belongs."],
	"kaede":["KAEDE, THE WOODCUTTER'S DAUGHTER","Please don't pull at the webs. They only tighten, and she will hear.","A beautiful lady was playing the koto in the bamboo. I followed the music. I should not have.","She lives in the nest past this hollow. Her name is Jorōgumo."],
	"kaede_after":["KAEDE, THE WOODCUTTER'S DAUGHTER","The webs fell away the moment she did. I can go home!","Tell my father I am on my way, old man. And I will never follow music into the bamboo again."],
	"ichiro":["BROTHER ICHIRŌ, MOUNTAIN ASCETIC","The crow tengu took the temple's sutra box and laughs at me from the peak.","Tengu are proud. They respect a strong sword and nothing else. If you climb, parry his feathers. He hates to see them come back."],
	"ichiro_after":["BROTHER ICHIRŌ, MOUNTAIN ASCETIC","The tengu dropped the sutra box at my feet, and bowed. Bowed, to me!","He said your sword reminded him of another he fought long ago. A young lord named Kurogane."],
	"taro":["TARŌ, THE FISHER BOY","The kappa took all our cucumbers, and then it took my uncle's boat.","Grandmother says kappa are very polite. If one bows, the water spills out of the dish on its head, and all its strength goes with it.","Meet its grab with your blade at the right moment. It will bow, I know it!"],
	"taro_after":["TARŌ, THE FISHER BOY","It bowed! You made it bow! Grandmother was right.","It gave the boat back, and the cucumbers. Well, most of the cucumbers."],
	"hana":["HANA, A LOST COURIER","My letters! The wind weasel scattered my whole satchel across the gorge.","I carry the post between the pass villages. Every letter is somebody's promise. I cannot go back without them.","The weasel lives at the end of the gorge. It cuts without drawing blood, like the wind itself."],
	"hana_after":["HANA, A LOST COURIER","You found the last bundle in its den? Every one of them!","You carry a letter too, don't you, old man? I can tell. Deliver it. A delivery is a promise kept."],
	"genzo":["GENZŌ, THE OLD SMITH","I forged Lord Kurogane's first blade in this storehouse, forty years ago.","Now a burning wheel rolls through it with a demon's face in the hub. Wanyūdō. They say it carries the damned down to hell.","It cannot turn sharp. Make it chase you into a wall."],
	"genzo_after":["GENZŌ, THE OLD SMITH","The wheel is ash, and my forge can cool at last.","Kurogane's blade was the finest I ever made. Yours deserves an edge as good, for what you have to do up there."],
	# --- Omamori: where each one comes from (what it does is in data/omamori) -----------------
	"charm_well":["OMAMORI · DEEP WELL","Sewn by a well digger's widow. Whoever draws from a deep well is never in a hurry."],
	"charm_reed":["OMAMORI · LONG REED","A reed bends toward the far bank. In time, the hand that carries it learns to reach as well."],
	"charm_swallow":["OMAMORI · SWALLOW'S WING","No blade has ever caught a swallow in flight. Many a swordsman became fast by trying."],
	"charm_water":["OMAMORI · STILL WATER","A hermit kept a bowl of water beside him until it no longer trembled when he breathed."],
	"charm_burr":["OMAMORI · CHESTNUT BURR","The temple's children throw these at each other in autumn. Nobody picks one up twice."],
	"charm_daruma":["OMAMORI · DARUMA","A little round saint who will not stay down. Fall seven times, stand up eight."],
	"charm_fox":["OMAMORI · FOX FIRE","Blue lights run beside the pass on cold nights. The old people leave them rice, and never follow."],
	"charm_bamboo":["OMAMORI · ROOTED BAMBOO","A small charm sewn in green brocade, for protection on the road."],
	"charm_temple":["OMAMORI · TEMPLE BELL","A charm from the temple's own shrine, stitched with a tiny bell."],
	"charm_swamp":["OMAMORI · DRY LANTERN","A charm for safe crossings, still dry inside its oilcloth."],
	"charm_snow":["OMAMORI · WHITE CRANE","A charm against the cold, stitched with a white crane."],
	"charm_castle":["OMAMORI · LAST EMBER","A charm bearing Lord Kurogane's crest, singed at one corner."]}
	# {move}, {up}, {down}, {jump}, {attack}, {heavy}, {parry}, {dash}, {skill} and {interact} are filled in
	# by Main.speak() with the names of whichever device the player is holding.
	var result: Array[String]=[]
	result.assign(texts.get(id,["A WEATHERED SIGN","The words have faded in the rain."]))
	return result
