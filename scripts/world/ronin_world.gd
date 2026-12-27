class_name RoninWorld
extends RefCounted
## The Old Ronin's road: five connected regions, each with its own palette, weather, enemies and
## a guardian's arena behind a locked gate. Rooms are hand-authored; platform rectangles also
## generate collisions. The ronin's origin is at his feet. Free of autoload names so tests can
## load it before the singletons exist; callers hand in the Progress node where needed.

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

## The main road in order; the dojo and the dawn are reached from it.
const ROUTE: Array[String]=["forest_edge","bamboo_grove","kagemaru_arena","temple_steps","bell_court","tetsu_arena","drowned_fields","lantern_village","chochin_arena","snow_trail","glacier_cliffs","yukiko_arena","castle_gate","castle_keep","kurogane_arena","dawn"]
const ROOM_IDS: Array[String]=["forest_edge","dojo","bamboo_grove","kagemaru_arena","spider_hollow","spider_nest",
	"temple_steps","bell_court","tetsu_arena","tengu_ascent","tengu_perch",
	"drowned_fields","lantern_village","chochin_arena","reed_marsh","kappa_pool",
	"snow_trail","glacier_cliffs","yukiko_arena","wind_gorge","weasel_den",
	"castle_gate","castle_keep","kurogane_arena","smoldering_store","wheel_yard","dawn"]
const START_ROOM: String="forest_edge"
const START_POSITION:=Vector2(220,600)
## Shrines: where the ronin rests, saves and returns after a fall (40 px above the shrine).
const CHECKPOINTS: Dictionary={"forest_edge":Vector2(170,600),"bamboo_grove":Vector2(2800,600),"kagemaru_arena":Vector2(170,600),
	"temple_steps":Vector2(170,1000),"bell_court":Vector2(170,600),"tetsu_arena":Vector2(170,600),
	"drowned_fields":Vector2(170,600),"lantern_village":Vector2(170,600),"chochin_arena":Vector2(170,600),
	"snow_trail":Vector2(170,600),"glacier_cliffs":Vector2(1400,560),"yukiko_arena":Vector2(170,600),
	"castle_gate":Vector2(170,600),"castle_keep":Vector2(170,1200),"kurogane_arena":Vector2(170,600),
	"spider_hollow":Vector2(330,600),"spider_nest":Vector2(170,600),"tengu_ascent":Vector2(330,1000),"tengu_perch":Vector2(170,600),
	"reed_marsh":Vector2(330,600),"kappa_pool":Vector2(170,600),"wind_gorge":Vector2(330,600),"weasel_den":Vector2(170,600),
	"smoldering_store":Vector2(330,600),"wheel_yard":Vector2(170,600)}
## One lore scroll per region.
const SCROLLS: Array[String]=["scroll_forest","scroll_temple","scroll_swamp","scroll_snow","scroll_castle"]
## Guardian of each region (boss ids as their encounters are currently built).
const GUARDIANS: Array[String]=["kagemaru","tetsu_oni","chochin","yukiko","kurogane"]
## The mini-boss at the end of each region's side area.
const MINI_BOSSES: Array[String]=["jorogumo","karasu_tengu","kappa","kamaitachi","wanyudo"]
## Omamori charms hidden behind cracked walls in the side areas, one per region.
const CHARMS: Array[String]=["charm_bamboo","charm_temple","charm_swamp","charm_snow","charm_castle"]
## Passages that are not the left and right exits: [target room, arrival point, prompt, look].
## A door with a fifth entry is hidden behind that breakable wall until it is broken.
const DOORS: Dictionary={
	"dojo":["dojo",Vector2(330,600),"Enter the training dojo","dojo"],
	"forest_edge":["forest_edge",Vector2(2560,600),"Return to the forest road","dojo"],
	"spider_hollow":["spider_hollow",Vector2(220,600),"Push through into the hollow","bamboo_path","hollow_fence"],
	"hollow_return":["bamboo_grove",Vector2(2470,600),"Return to the grove","bamboo_path"],
	"nest_return":["bamboo_grove",Vector2(2470,600),"Return to the grove","bamboo_path"],
	"tengu_path":["tengu_ascent",Vector2(220,1000),"Climb the crow's trail","mountain_path"],
	"ascent_return":["bell_court",Vector2(2900,600),"Return to the courtyard","mountain_path"],
	"perch_return":["bell_court",Vector2(2900,600),"Return to the courtyard","mountain_path"],
	"kappa_marsh":["reed_marsh",Vector2(220,600),"Wade into the reeds","reed_path"],
	"marsh_return":["drowned_fields",Vector2(3300,600),"Return to the rice fields","reed_path"],
	"pool_return":["drowned_fields",Vector2(3300,600),"Return to the rice fields","reed_path"],
	"wind_gorge":["wind_gorge",Vector2(220,600),"Enter the howling cave","ice_cave","gorge_ice"],
	"gorge_return":["glacier_cliffs",Vector2(2000,560),"Return to the cliffs","ice_cave"],
	"den_return":["glacier_cliffs",Vector2(2000,560),"Return to the cliffs","ice_cave"],
	"storehouse":["smoldering_store",Vector2(220,600),"Enter the burning storehouse","store_door"],
	"store_return":["castle_gate",Vector2(2000,600),"Return to the burning gate","store_door"],
	"yard_return":["castle_gate",Vector2(2000,600),"Return to the burning gate","store_door"]}
## Characters whose words change once a mini-boss falls: character -> mini-boss.
const SIDE_STORIES: Dictionary={"kaede":"jorogumo","ichiro":"karasu_tengu","taro":"kappa","hana":"kamaitachi","genzo":"wanyudo"}

static func region(index: int) -> Dictionary:
	return REGIONS[clampi(index,0,REGIONS.size()-1)]

static func all_rooms() -> Dictionary:
	var rooms: Dictionary={
	# --- Region 0: Bamboo Forest ---------------------------------------------------------
	"forest_edge":{"name":"Forest Edge","region":0,"size":Vector2(3200,900),"map":Vector2i(0,0),"left":"","right":"bamboo_grove",
		"purpose":"Learn the blade in safety, remember the first techniques, then meet the first bandits.",
		"platforms":[Rect2(0,640,1180,260),Rect2(1300,640,900,260),Rect2(2320,640,880,260),Rect2(560,560,150,24),Rect2(760,480,150,24),Rect2(1500,540,180,24),Rect2(1760,460,160,24)],
		"spikes":[Rect2(1700,622,90,18)],
		"enemies":[["bandit",Vector2(2000,640)],["bandit",Vector2(2850,640)]],
		"objects":[["checkpoint",Vector2(170,640),"forest_edge"],["sign",Vector2(345,640),"intro_controls"],["npc",Vector2(520,640),"woodcutter"],["stone",Vector2(735,640),"double_jump"],
			["sign",Vector2(950,640),"ronin_dash"],["stone",Vector2(1090,640),"air_dash"],["sign",Vector2(1370,640),"ronin_parry"],["stone",Vector2(1475,640),"falling_cut"],
			["sign",Vector2(1840,640),"bandit_lesson"],["stone",Vector2(2130,640),"healing_breath"],["sign",Vector2(2420,640),"ronin_heavy"],["door",Vector2(2560,640),"dojo"],["stone",Vector2(2690,640),"rising_cut"]],
		"decor":[["torii",Vector2(257,640)],["stone_lantern",Vector2(110,640)],["bamboo",Vector2(640,640)],["bamboo",Vector2(1010,640)],["cart",Vector2(1950,640)],["bamboo",Vector2(2790,640)],["bamboo",Vector2(3100,640)]]},
	"dojo":{"name":"Training Dojo","region":0,"size":Vector2(2000,900),"map":Vector2i(5,0),"left":"","right":"","view":"interior",
		"purpose":"Practise cuts, parries and the Iaido Strike on straw targets.",
		"platforms":[Rect2(0,640,1040,260),Rect2(1160,640,840,260),Rect2(560,560,150,24),Rect2(760,480,150,24),Rect2(1390,565,180,24),Rect2(1580,490,170,24)],
		"spikes":[],
		"enemies":[["dummy",Vector2(1300,640)],["dummy",Vector2(1750,640)]],
		"objects":[["door",Vector2(180,640),"forest_edge"],["sign",Vector2(420,640),"dojo_combo"],["sign",Vector2(860,640),"dojo_parry"],["sign",Vector2(985,640),"dojo_forms"]],
		"decor":[["banner",Vector2(640,640)],["weapon_rack",Vector2(1450,640)],["banner",Vector2(1850,640)]]},
	"bamboo_grove":{"name":"Whispering Grove","region":0,"size":Vector2(3600,900),"map":Vector2i(1,0),"left":"forest_edge","right":"kagemaru_arena",
		"purpose":"Climb the bamboo scaffolds past archers and bandits; remember the last techniques; find the first scroll.",
		"platforms":[Rect2(0,640,900,260),Rect2(1030,640,700,260),Rect2(1880,640,640,260),Rect2(2650,640,950,260),Rect2(700,540,160,24),Rect2(900,450,170,24),Rect2(1140,380,200,24),
			Rect2(1560,540,150,24),Rect2(1760,450,150,24),Rect2(2250,540,170,24),Rect2(2450,450,170,24),
			Rect2(2040,300,26,260),Rect2(2190,250,26,310),Rect2(2216,250,130,24)],
		"spikes":[Rect2(1250,622,90,18)],
		"enemies":[["archer",Vector2(1230,380)],["bandit",Vector2(1550,640)],["bandit",Vector2(2300,640)],["archer",Vector2(2530,450)],["bandit",Vector2(3050,640)]],
		"objects":[["sign",Vector2(300,640),"archer_lesson"],["stone",Vector2(470,640),"kunai"],["stone",Vector2(1120,640),"spirit_slash"],["stone",Vector2(1960,640),"wall_jump"],
			["collectible",Vector2(1835,420),"scroll_forest"],["checkpoint",Vector2(2800,640),"bamboo_grove"],["sign",Vector2(3320,640),"kagemaru_warning"],
			["sign",Vector2(2330,640),"hollow_hint"],["door",Vector2(2470,640),"spider_hollow"]],
		"decor":[["bamboo",Vector2(150,640)],["bamboo",Vector2(600,640)],["mushrooms",Vector2(760,640)],["bamboo",Vector2(1450,640)],["bamboo",Vector2(2130,640)],["web",Vector2(2560,520)],["jizo",Vector2(2730,640)],["bamboo",Vector2(3200,640)],["torii",Vector2(3518,640)]]},
	"kagemaru_arena":{"name":"Moonlit Clearing","region":0,"size":Vector2(1900,900),"map":Vector2i(2,0),"left":"bamboo_grove","right":"temple_steps","boss_id":"kagemaru",
		"purpose":"Face Kagemaru, the Bamboo Shadow.",
		"platforms":[Rect2(0,640,1900,260),Rect2(700,550,150,22),Rect2(1370,550,150,22)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"kagemaru_arena"],["sign",Vector2(300,640),"kagemaru_tip"]],
		"decor":[["bamboo",Vector2(380,640)],["bamboo",Vector2(1560,640)],["moon_shrine",Vector2(950,640)]]},
	# --- Region 1: Mountain Temple -------------------------------------------------------
	"temple_steps":{"name":"Thousand Steps","region":1,"size":Vector2(3400,1300),"map":Vector2i(0,1),"left":"kagemaru_arena","right":"bell_court","exit_left_y":1040.0,"exit_right_y":440.0,
		"purpose":"Climb the temple terraces; the broken stair needs the air dash.",
		"platforms":[Rect2(0,1040,820,260),Rect2(820,960,520,340),Rect2(1340,880,520,420),Rect2(1860,780,420,520),Rect2(2480,700,440,600),Rect2(2920,600,200,700),Rect2(2990,520,120,24),Rect2(3150,440,250,860)],
		"spikes":[],
		"enemies":[["monk",Vector2(1550,880)],["monk",Vector2(2100,780)],["komainu",Vector2(2750,700)]],
		"objects":[["checkpoint",Vector2(170,1040),"temple_steps"],["sign",Vector2(420,1040),"monk_lesson"],["npc",Vector2(1050,960),"monk"],["sign",Vector2(2200,780),"air_dash_lesson"]],
		"decor":[["torii",Vector2(960,960)],["stone_lantern",Vector2(1400,880)],["pine",Vector2(1750,880)],["torii",Vector2(2560,700)],["stone_lantern",Vector2(3200,440)]]},
	"bell_court":{"name":"Bell Courtyard","region":1,"size":Vector2(3400,900),"map":Vector2i(1,1),"left":"temple_steps","right":"tetsu_arena",
		"purpose":"Wake the stone lions and cross the silent bell court; find the second scroll.",
		"platforms":[Rect2(0,640,1500,260),Rect2(1640,640,1760,260),Rect2(600,540,140,24),Rect2(800,450,160,24),Rect2(1250,540,160,24),Rect2(2100,540,160,24),Rect2(2300,450,170,24),Rect2(2650,540,160,24)],
		"spikes":[],
		"enemies":[["komainu",Vector2(980,640)],["monk",Vector2(1330,640)],["komainu",Vector2(2000,640)],["monk",Vector2(2550,640)]],
		"objects":[["checkpoint",Vector2(170,640),"bell_court"],["sign",Vector2(360,640),"komainu_lesson"],["collectible",Vector2(2385,420),"scroll_temple"],["sign",Vector2(3200,640),"tetsu_warning"],
			["sign",Vector2(2780,640),"tengu_hint"],["door",Vector2(2900,640),"tengu_path"]],
		"decor":[["bell",Vector2(880,330)],["ema_rack",Vector2(1180,640)],["shrine_hall",Vector2(1900,640)],["stone_lantern",Vector2(1460,640)],["offering_box",Vector2(1900,640)],["bell",Vector2(2385,330)],["torii",Vector2(3318,640)]]},
	"tetsu_arena":{"name":"Bell Tower Hall","region":1,"size":Vector2(1900,900),"map":Vector2i(2,1),"left":"bell_court","right":"drowned_fields","boss_id":"tetsu_oni",
		"purpose":"Face Tetsu-Oni, the Iron Ogre.",
		"platforms":[Rect2(0,640,1900,260),Rect2(620,530,150,22),Rect2(1250,530,150,22)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"tetsu_arena"],["sign",Vector2(300,640),"tetsu_tip"]],
		"decor":[["bell",Vector2(950,300)],["stone_lantern",Vector2(520,640)],["stone_lantern",Vector2(1500,640)]],"view":"interior"},
	# --- Region 2: Lantern Swamp ---------------------------------------------------------
	"drowned_fields":{"name":"Drowned Rice Fields","region":2,"size":Vector2(3600,900),"map":Vector2i(0,2),"left":"tetsu_arena","right":"lantern_village","water_y":715.0,
		"purpose":"Ride the floating lanterns across the flooded fields.",
		"platforms":[Rect2(0,640,700,260),Rect2(980,640,420,260),Rect2(1700,640,360,260),Rect2(2380,640,420,260),Rect2(3100,640,500,260),Rect2(1150,540,140,24),Rect2(2500,540,140,24)],
		"spikes":[],
		"moving":[[Vector2(780,600),Vector2(860,560),Vector2(90,20),3.0,false,"lantern"],[Vector2(1470,600),Vector2(1560,580),Vector2(90,20),3.4,false,"lantern"],
			[Vector2(2130,600),Vector2(2220,560),Vector2(90,20),3.0,false,"lantern"],[Vector2(2870,590),Vector2(2960,600),Vector2(90,20),2.8,false,"lantern"]],
		"enemies":[["yurei",Vector2(1150,520)],["villager",Vector2(1850,640)],["yurei",Vector2(2550,500)],["villager",Vector2(3300,640)]],
		"objects":[["checkpoint",Vector2(170,640),"drowned_fields"],["sign",Vector2(380,640),"yurei_lesson"],["npc",Vector2(1080,640),"ferrywoman"],
			["sign",Vector2(3180,640),"kappa_hint"],["door",Vector2(3300,640),"kappa_marsh"]],
		"decor":[["reeds",Vector2(560,640)],["boat",Vector2(820,715)],["stilt_house",Vector2(1250,640)],["reeds",Vector2(1900,640)],["lily_pads",Vector2(2220,715)],["lantern_post",Vector2(2420,640)],["fishing_net",Vector2(2700,640)],["reeds",Vector2(3460,640)]]},
	"lantern_village":{"name":"Lantern Village","region":2,"size":Vector2(3400,900),"map":Vector2i(1,2),"left":"drowned_fields","right":"chochin_arena","water_y":715.0,
		"purpose":"Cross the stilt village; climb the wall shaft for the third scroll.",
		"platforms":[Rect2(0,640,1000,260),Rect2(1150,640,700,260),Rect2(2100,640,500,260),Rect2(2850,640,550,260),Rect2(1450,250,30,310),Rect2(1620,200,30,360),Rect2(1650,200,130,20)],
		"spikes":[],
		"enemies":[["villager",Vector2(850,640)],["yurei",Vector2(1300,470)],["villager",Vector2(2350,640)],["yurei",Vector2(2950,520)],["villager",Vector2(3200,640)]],
		"objects":[["checkpoint",Vector2(170,640),"lantern_village"],["sign",Vector2(360,640),"villager_lesson"],["sign",Vector2(1300,640),"wall_jump_lesson"],["collectible",Vector2(1715,170),"scroll_swamp"],["sign",Vector2(3170,640),"chochin_warning"]],
		"decor":[["stilt_house",Vector2(600,640)],["lantern_string",Vector2(1000,420)],["stilt_house",Vector2(2350,640)],["lantern_string",Vector2(2700,400)],["lantern_post",Vector2(3000,640)]],
		"links":[[1,6]]},
	"chochin_arena":{"name":"The Bride's Pier","region":2,"size":Vector2(1900,900),"map":Vector2i(2,2),"left":"lantern_village","right":"snow_trail","boss_id":"chochin",
		"purpose":"Face Lady Chōchin, the Lantern Bride.",
		"platforms":[Rect2(0,640,1900,260),Rect2(760,540,140,22),Rect2(1110,540,140,22)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"chochin_arena"],["sign",Vector2(300,640),"chochin_tip"]],
		"decor":[["lantern_post",Vector2(480,640)],["lantern_post",Vector2(1560,640)],["reeds",Vector2(1000,640)]]},
	# --- Region 3: Frozen Pass -----------------------------------------------------------
	"snow_trail":{"name":"Snowbound Trail","region":3,"size":Vector2(3600,900),"map":Vector2i(0,3),"left":"chochin_arena","right":"glacier_cliffs",
		"purpose":"Cross the icy trail against the wind; beware the wolf packs.",
		"platforms":[Rect2(0,640,1100,260),Rect2(1250,640,900,260),Rect2(2300,640,1300,260),Rect2(700,540,150,24),Rect2(1700,540,160,24),Rect2(2900,540,150,24)],
		"ice":[Rect2(400,640,500,8),Rect2(1400,640,500,8),Rect2(2600,640,600,8)],
		"wind":[[Rect2(1250,200,900,440),-150.0],[Rect2(2300,200,700,440),-120.0]],
		"spikes":[],
		"enemies":[["wolf",Vector2(1550,640)],["wolf",Vector2(1700,640)],["ice_archer",Vector2(1780,540)],["wolf",Vector2(2750,640)],["wolf",Vector2(2900,640)],["ice_archer",Vector2(3250,640)]],
		"objects":[["checkpoint",Vector2(170,640),"snow_trail"],["sign",Vector2(380,640),"ice_lesson"],["npc",Vector2(1000,640),"pilgrim"],["sign",Vector2(2400,640),"wolf_lesson"]],
		"decor":[["pine",Vector2(260,640)],["snow_rock",Vector2(900,640)],["pine",Vector2(1500,640)],["jizo",Vector2(2115,640)],["prayer_flags",Vector2(2800,430)],["pine",Vector2(3400,640)]]},
	"glacier_cliffs":{"name":"Glacier Cliffs","region":3,"size":Vector2(2800,1500),"map":Vector2i(1,3),"left":"snow_trail","right":"yukiko_arena","exit_left_y":1240.0,"exit_right_y":600.0,
		"purpose":"Wall-jump up the ice chimney, then cross the windy plateau; find the fourth scroll.",
		"platforms":[Rect2(0,1240,1300,260),Rect2(1140,700,40,440),Rect2(1300,600,1500,900),Rect2(2450,520,150,24)],
		"ice":[Rect2(1500,600,400,8),Rect2(2100,600,300,8)],
		"wind":[[Rect2(1300,250,1500,350),-110.0]],
		"spikes":[],
		"enemies":[["wolf",Vector2(500,1240)],["wolf",Vector2(760,1240)],["ice_archer",Vector2(1950,600)],["wolf",Vector2(2200,600)],["ice_archer",Vector2(2525,520)]],
		"objects":[["sign",Vector2(300,1240),"chimney_lesson"],["collectible",Vector2(1160,690),"scroll_snow"],["checkpoint",Vector2(1400,600),"glacier_cliffs"],["sign",Vector2(2636,600),"yukiko_warning"],
			["sign",Vector2(1880,600),"gorge_hint"],["door",Vector2(2000,600),"wind_gorge"]],
		"decor":[["pine",Vector2(200,1240)],["snow_rock",Vector2(900,1240)],["frozen_falls",Vector2(1250,1240)],["pine",Vector2(1700,600)],["prayer_flags",Vector2(2300,400)]],
		"links":[[0,1],[0,2],[1,2]]},
	"yukiko_arena":{"name":"Frozen Shrine","region":3,"size":Vector2(1900,900),"map":Vector2i(2,3),"left":"glacier_cliffs","right":"castle_gate","boss_id":"yukiko",
		"purpose":"Face Yukiko, the Frost Onna-musha.",
		"platforms":[Rect2(0,640,1900,260),Rect2(650,550,150,22),Rect2(1100,550,150,22)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"yukiko_arena"],["sign",Vector2(300,640),"yukiko_tip"]],
		"decor":[["torii",Vector2(950,640)],["pine",Vector2(420,640)],["pine",Vector2(1500,640)]]},
	# --- Region 4: Burning Castle --------------------------------------------------------
	"castle_gate":{"name":"Burning Gate","region":4,"size":Vector2(3600,900),"map":Vector2i(0,4),"left":"yukiko_arena","right":"castle_keep",
		"purpose":"Fight through Kurogane's samurai at the burning gate; find the last scroll.",
		"platforms":[Rect2(0,640,1300,260),Rect2(1450,640,800,260),Rect2(2400,640,1200,260),Rect2(900,540,150,24),Rect2(1650,540,160,24),Rect2(1850,450,160,24),Rect2(2700,540,150,24),Rect2(3000,460,200,24)],
		"spikes":[Rect2(1150,622,90,18)],
		"enemies":[["elite",Vector2(1000,640)],["oni_guard",Vector2(1950,640)],["elite",Vector2(2650,640)],["oni_guard",Vector2(3350,640)]],
		"objects":[["checkpoint",Vector2(170,640),"castle_gate"],["sign",Vector2(380,640),"samurai_lesson"],["npc",Vector2(700,640),"retainer"],["collectible",Vector2(3100,430),"scroll_castle"],
			["sign",Vector2(1880,640),"store_hint"],["door",Vector2(2000,640),"storehouse"]],
		"decor":[["banner",Vector2(520,640)],["barrels",Vector2(1100,640)],["castle_wall",Vector2(1655,640)],["fallen_banner",Vector2(2150,640)],["banner",Vector2(2455,640)],["crates",Vector2(2620,640)],["burning_house",Vector2(2950,640)]]},
	"castle_keep":{"name":"Collapsing Keep","region":4,"size":Vector2(2600,1500),"map":Vector2i(1,4),"left":"castle_gate","right":"kurogane_arena","exit_left_y":1240.0,"exit_right_y":440.0,"view":"interior",
		"purpose":"Climb the burning keep over floors that give way; the double jump is needed.",
		"platforms":[Rect2(0,1240,800,260),Rect2(1380,940,320,560),Rect2(1480,760,160,24),Rect2(1220,620,160,24),Rect2(1700,440,900,1060)],
		"crumble":[Rect2(830,1160,130,24),Rect2(1010,1080,130,24),Rect2(1190,1000,130,24),Rect2(1450,520,130,24)],
		"spikes":[],
		"enemies":[["oni_guard",Vector2(560,1240)],["elite",Vector2(1560,940)],["elite",Vector2(2000,440)],["oni_guard",Vector2(2350,440)]],
		"objects":[["checkpoint",Vector2(170,1240),"castle_keep"],["sign",Vector2(400,1240),"crumble_lesson"],["sign",Vector2(2405,440),"kurogane_warning"]],
		"decor":[["beams",Vector2(440,1240)],["banner",Vector2(1500,940)],["beams",Vector2(2100,440)]]},
	"kurogane_arena":{"name":"Keep Summit","region":4,"size":Vector2(1900,900),"map":Vector2i(2,4),"left":"castle_keep","right":"dawn","boss_id":"kurogane",
		"purpose":"Face Lord Kurogane, the Fallen Shōgun.",
		# The middle of the summit floor is burnt through: Kurogane can bring those pieces down.
		"platforms":[Rect2(0,640,560,260),Rect2(1340,640,560,260),Rect2(600,520,160,22),Rect2(1140,520,160,22)],"spikes":[],"enemies":[],
		"collapse":[Rect2(560,640,195,40),Rect2(755,640,195,40),Rect2(950,640,195,40),Rect2(1145,640,195,40)],
		"objects":[["checkpoint",Vector2(170,640),"kurogane_arena"],["sign",Vector2(300,640),"kurogane_tip"]],
		"decor":[["banner",Vector2(450,640)],["banner",Vector2(1450,640)]]},
	# --- Side areas: an optional path and a mini-boss's den off each region --------------
	# Each path room is entered by a door from the main road and returns by its first door; a
	# cracked wall hides an omamori charm. The den's far door (behind its gate) leads home.
	"spider_hollow":{"name":"Spider's Hollow","region":0,"size":Vector2(2600,900),"map":Vector2i(3,0),"left":"","right":"spider_nest",
		"purpose":"A webbed hollow behind the grove; something lures travellers in with a koto song.",
		"platforms":[Rect2(0,640,720,260),Rect2(880,640,520,260),Rect2(1560,640,420,260),Rect2(2120,640,480,260),Rect2(540,545,140,22),Rect2(760,465,150,22),
			Rect2(990,385,220,22),Rect2(1100,285,126,20),Rect2(1210,285,16,122),Rect2(1700,545,150,22),Rect2(1880,465,150,22)],
		"spikes":[Rect2(1180,622,90,18)],
		"walls":[[Rect2(1120,305,16,80),"hollow_niche","stone"]],
		"enemies":[["bandit",Vector2(1100,640)],["archer",Vector2(1950,465)],["bandit",Vector2(1750,640)],["archer",Vector2(2380,640)]],
		"objects":[["door",Vector2(150,640),"hollow_return"],["checkpoint",Vector2(330,640),"spider_hollow"],["charm",Vector2(1175,385),"charm_bamboo"],["npc",Vector2(2250,640),"kaede"],["sign",Vector2(2410,640),"jorogumo_warning"]],
		"decor":[["bamboo",Vector2(420,640)],["web",Vector2(640,420)],["cocoon",Vector2(820,560)],["bamboo",Vector2(1335,640)],["web",Vector2(1345,400)],["mushrooms",Vector2(1650,640)],["cocoon",Vector2(2050,600)],["web",Vector2(2300,450)],["bamboo",Vector2(2540,640)]]},
	"spider_nest":{"name":"Jorōgumo's Nest","region":0,"size":Vector2(1900,900),"map":Vector2i(4,0),"left":"spider_hollow","right":"","boss_id":"jorogumo",
		"purpose":"Face Jorōgumo, the Spider of the Hollow.",
		"platforms":[Rect2(0,640,1900,260),Rect2(700,545,150,22),Rect2(1370,545,150,22)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"spider_nest"],["sign",Vector2(300,640),"jorogumo_tip"],["door",Vector2(1810,640),"nest_return"]],
		"decor":[["web",Vector2(500,300)],["web",Vector2(1450,280)],["cocoon",Vector2(900,450)],["cocoon",Vector2(1180,420)],["bamboo",Vector2(380,640)],["bamboo",Vector2(1560,640)]]},
	"tengu_ascent":{"name":"Crow's Ascent","region":1,"size":Vector2(2600,1300),"map":Vector2i(3,1),"left":"","right":"tengu_perch","exit_left_y":1040.0,"exit_right_y":480.0,
		"purpose":"A mountain trail of broken ledges above the temple; the air dash carries you up.",
		"platforms":[Rect2(0,1040,600,260),Rect2(600,960,360,340),Rect2(1100,880,300,420),Rect2(1560,780,260,520),Rect2(1980,680,240,620),Rect2(2060,580,100,22),Rect2(2300,480,300,820),
			Rect2(1380,690,140,22),Rect2(1370,590,90,20),Rect2(1364,590,16,122)],
		"spikes":[],
		"walls":[[Rect2(1440,610,16,80),"ascent_niche","stone"]],
		"enemies":[["monk",Vector2(1250,880)],["komainu",Vector2(1700,780)],["monk",Vector2(2450,480)]],
		"objects":[["door",Vector2(150,1040),"ascent_return"],["checkpoint",Vector2(330,1040),"tengu_ascent"],["npc",Vector2(780,960),"ichiro"],["charm",Vector2(1405,690),"charm_temple"],["sign",Vector2(2380,480),"tengu_warning"]],
		"decor":[["pine",Vector2(450,1040)],["stone_lantern",Vector2(700,960)],["ema_rack",Vector2(1165,880)],["pine",Vector2(1310,880)],["torii",Vector2(1700,780)],["pine",Vector2(2100,680)]]},
	"tengu_perch":{"name":"Tengu's Perch","region":1,"size":Vector2(1900,900),"map":Vector2i(4,1),"left":"tengu_ascent","right":"","boss_id":"karasu_tengu",
		"purpose":"Face Karasu-Tengu, the Crow of the Peak.",
		"platforms":[Rect2(0,640,1900,260),Rect2(640,545,150,22),Rect2(1270,545,150,22)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"tengu_perch"],["sign",Vector2(300,640),"tengu_tip"],["door",Vector2(1810,640),"perch_return"]],
		"decor":[["pine",Vector2(450,640)],["torii",Vector2(950,640)],["pine",Vector2(1500,640)]]},
	"reed_marsh":{"name":"Reed Marsh","region":2,"size":Vector2(3000,900),"map":Vector2i(3,2),"left":"","right":"kappa_pool","water_y":715.0,
		"purpose":"Flooded reeds and a fishing hamlet; ride the lanterns and climb the stilts.",
		"platforms":[Rect2(0,640,620,260),Rect2(900,640,300,260),Rect2(1480,640,360,260),Rect2(2100,640,320,260),Rect2(2600,640,400,260),
			Rect2(1560,360,30,280),Rect2(1700,300,30,340),Rect2(1730,300,130,20),Rect2(1780,210,100,20),Rect2(1860,210,16,112)],
		"spikes":[],
		"moving":[[Vector2(650,600),Vector2(770,600),Vector2(90,20),3.0,false,"lantern"],[Vector2(1240,600),Vector2(1360,600),Vector2(90,20),3.2,false,"lantern"]],
		"walls":[[Rect2(1790,230,16,70),"marsh_niche","wood"]],
		"enemies":[["yurei",Vector2(1000,520)],["villager",Vector2(1790,640)],["yurei",Vector2(2250,500)],["villager",Vector2(2700,640)]],
		"objects":[["door",Vector2(150,640),"marsh_return"],["checkpoint",Vector2(330,640),"reed_marsh"],["charm",Vector2(1835,300),"charm_swamp"],["npc",Vector2(2820,640),"taro"],["sign",Vector2(2745,640),"kappa_warning"]],
		"decor":[["reeds",Vector2(480,640)],["boat",Vector2(1340,715)],["stilt_house",Vector2(1650,640)],["lily_pads",Vector2(1990,715)],["fishing_net",Vector2(2250,640)],["lantern_post",Vector2(2640,640)],["reeds",Vector2(2880,640)]],
		"links":[[2,7]]},
	"kappa_pool":{"name":"Kappa's Pool","region":2,"size":Vector2(1900,900),"map":Vector2i(4,2),"left":"reed_marsh","right":"","boss_id":"kappa","water_y":700.0,
		"purpose":"Face the Kappa, the River Imp.",
		"platforms":[Rect2(0,640,800,260),Rect2(1240,640,660,260),Rect2(930,600,110,22),Rect2(1100,580,110,22)],"spikes":[],"enemies":[],
		"boss_floor":[Rect2(800,640,440,40)],
		"objects":[["checkpoint",Vector2(170,640),"kappa_pool"],["sign",Vector2(300,640),"kappa_tip"],["door",Vector2(1810,640),"pool_return"]],
		"decor":[["reeds",Vector2(752,640)],["lily_pads",Vector2(1020,700)],["reeds",Vector2(1280,640)],["lantern_post",Vector2(480,640)],["lantern_post",Vector2(1560,640)]]},
	"wind_gorge":{"name":"Howling Gorge","region":3,"size":Vector2(2800,900),"map":Vector2i(3,3),"left":"","right":"weasel_den",
		"purpose":"A gorge where the wind never stops; ice underfoot and wolves on the ledges.",
		"platforms":[Rect2(0,640,700,260),Rect2(860,640,560,260),Rect2(1600,640,460,260),Rect2(2240,640,560,260),Rect2(1000,550,140,22),Rect2(1180,465,180,22),
			Rect2(1260,370,100,20),Rect2(1360,370,16,117)],
		"ice":[Rect2(300,640,350,8),Rect2(1650,640,350,8)],
		"wind":[[Rect2(860,200,560,440),-130.0],[Rect2(2240,200,560,440),-110.0]],
		"spikes":[],
		"walls":[[Rect2(1270,390,16,75),"gorge_niche","ice"]],
		"enemies":[["wolf",Vector2(1100,640)],["wolf",Vector2(1300,640)],["ice_archer",Vector2(1850,640)],["wolf",Vector2(2500,640)]],
		"objects":[["door",Vector2(150,640),"gorge_return"],["checkpoint",Vector2(330,640),"wind_gorge"],["charm",Vector2(1325,465),"charm_snow"],["npc",Vector2(2600,640),"hana"],["sign",Vector2(2390,640),"kamaitachi_warning"]],
		"decor":[["snow_rock",Vector2(500,640)],["icicles",Vector2(1265,490)],["pine",Vector2(1750,640)],["frozen_falls",Vector2(2115,900)],["prayer_flags",Vector2(2470,420)]]},
	"weasel_den":{"name":"Weasel's Den","region":3,"size":Vector2(1900,900),"map":Vector2i(4,3),"left":"wind_gorge","right":"","boss_id":"kamaitachi",
		"purpose":"Face Kamaitachi, the Sickle Wind.",
		"platforms":[Rect2(0,640,1900,260),Rect2(650,545,150,22),Rect2(1100,545,150,22)],"spikes":[],"enemies":[],
		"ice":[Rect2(560,640,300,8),Rect2(1150,640,300,8)],
		"objects":[["checkpoint",Vector2(170,640),"weasel_den"],["sign",Vector2(300,640),"kamaitachi_tip"],["door",Vector2(1810,640),"den_return"]],
		"decor":[["snow_rock",Vector2(450,640)],["pine",Vector2(950,640)],["snow_rock",Vector2(1500,640)]]},
	"smoldering_store":{"name":"Burning Storehouse","region":4,"size":Vector2(3000,900),"map":Vector2i(3,4),"left":"","right":"wheel_yard","view":"interior",
		"purpose":"The castle's burning storehouse; floors give way and embers fill the aisles.",
		"platforms":[Rect2(0,640,600,260),Rect2(1000,640,500,260),Rect2(1700,640,420,260),Rect2(2300,640,700,260),Rect2(1150,545,140,22),Rect2(1320,455,140,22),
			Rect2(1500,355,160,22),Rect2(1570,255,90,20),Rect2(1660,255,16,122)],
		"crumble":[Rect2(630,600,130,24),Rect2(820,560,130,24)],
		"spikes":[Rect2(1250,622,90,18),Rect2(2500,622,100,18)],
		"walls":[[Rect2(1580,275,16,80),"store_niche","wood"]],
		"enemies":[["elite",Vector2(1350,640)],["oni_guard",Vector2(1900,640)],["elite",Vector2(2600,640)]],
		"objects":[["door",Vector2(150,640),"store_return"],["checkpoint",Vector2(330,640),"smoldering_store"],["charm",Vector2(1625,355),"charm_castle"],["npc",Vector2(2800,640),"genzo"],["sign",Vector2(2690,640),"wanyudo_warning"]],
		"decor":[["barrels",Vector2(480,640)],["beams",Vector2(1250,640)],["crates",Vector2(1800,640)],["weapon_rack",Vector2(2030,640)],["anvil",Vector2(2420,640)]]},
	"wheel_yard":{"name":"Wheel Yard","region":4,"size":Vector2(1900,900),"map":Vector2i(4,4),"left":"smoldering_store","right":"","boss_id":"wanyudo",
		"purpose":"Face Wanyūdō, the Burning Wheel.",
		"platforms":[Rect2(0,640,1900,260),Rect2(620,545,160,22),Rect2(1160,545,160,22)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"wheel_yard"],["sign",Vector2(300,640),"wanyudo_tip"],["door",Vector2(1810,640),"yard_return"]],
		"decor":[["banner",Vector2(450,640)],["fallen_banner",Vector2(950,640)],["barrels",Vector2(1450,640)],["banner",Vector2(1600,640)]]},
	"dawn":{"name":"The Last Dawn","region":4,"size":Vector2(1800,900),"map":Vector2i(5,4),"left":"kurogane_arena","right":"","view":"dawn",
		"purpose":"Deliver the letter.",
		"platforms":[Rect2(0,640,1800,260)],"spikes":[],"enemies":[],
		"objects":[["sign",Vector2(400,640),"dawn"],["memorial",Vector2(1100,640),"letter"]],
		"decor":[["cherry_tree",Vector2(1180,640)]]}}
	for id: String in rooms:
		var data: Dictionary=rooms[id]
		if not data.has("view"): data.view="open"
		data.anchors=[]
	return rooms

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
	return "CHARMS  %d / %d" % [CHARMS.filter(func(id: String) -> bool: return progress.flags.has(id)).size(),CHARMS.size()]

## A side-area character speaks differently once the mini-boss of their story has fallen.
static func npc_line(id: String,progress: Node) -> String:
	if SIDE_STORIES.has(id) and progress.flags.has(str(SIDE_STORIES[id])+"_defeated"): return id+"_after"
	return id

static func text(id: String) -> Array[String]:
	var texts: Dictionary={
	"intro_controls":["THE OLD RONIN","{move} to move. {jump} jumps; hold it for height. {attack} draws the katana; press it again to chain up to three cuts. {interact} reads and talks.","Shrines keep your place as you walk past. Press {interact} at one to rest and restore health.","Signs teach what every swordsman knows. The old standing stones are Lord Kurogane's: he set them along this road when you were a boy, one for each technique. Walk past one, and you will remember."],
	"ronin_dash":["THE DASH · {dash}","{dash} makes a short, fast dash. While dashing you pass through blows unharmed.","It needs a breath to recover. The stone ahead remembers how to dash in the air as well."],
	"ronin_parry":["THE PARRY · {parry}","Press {parry} just before a blow lands, facing it. A perfect parry turns the blade aside, stuns the attacker and fills your Ki. A parried arrow flies back at the archer.","Raise it too early and you are open. Ground-wide shockwaves cannot be parried: jump or dash through them."],
	"ronin_heavy":["IAIDO STRIKE · {heavy}","Hold {heavy} to ease the blade back into its scabbard, then release for one fast drawing cut that carries you forward.","It breaks guards and costs Ki. Hold it longer for a stronger cut. The gold bar under your health is Ki: every cut that lands and every parry fills it."],
	"bandit_lesson":["BANDITS OF THE GROVE","They raise the blade before the lunge. Parry {parry} as it falls, or dash {dash} through and cut their back."],
	"archer_lesson":["ARCHERS","An archer draws for a breath before loosing. A parried arrow flies back at its owner. Close the distance; archers hop away from a blade."],
	"kagemaru_warning":["A WARNING CARVED IN BAMBOO","TURN BACK. THE CLEARING BELONGS TO THE SHADOW OF LORD KUROGANE."],
	"kagemaru_tip":["MOONLIT CLEARING","Kagemaru warns before every strike. A parried kunai flies back at him, and a parried blade fills his stagger.","When he splits into shadows, look at the ground: only the real Kagemaru casts a shadow."],
	"dojo_combo":["THE DOJO","Straw targets never strike back. Press {attack} up to three times to chain the cuts; each cut steps forward. The third cut hits hardest.","Hold {heavy} and release for the Iaido Strike once your Ki is gold enough."],
	"dojo_forms":["THE MASTER'S FORMS","Aim a technique with {up} or {down}. {up} with {attack} rises; {down} with {attack} in the air falls. {up} with {skill} throws a kunai.","Try them on the straw, one after another: rise, cut twice in the air, then fall on your opponent. The pause menu keeps a list of every skill you know."],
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
	# --- Omamori charms ---------------------------------------------------------------------
	"charm_bamboo":["OMAMORI · BAMBOO","A small charm sewn in green brocade, for protection on the road.","Every omamori you carry steadies your breath: each cut that lands gives a little more Ki."],
	"charm_temple":["OMAMORI · TEMPLE","A charm from the temple's own shrine, stitched with a tiny bell.","Every omamori you carry steadies your breath: each cut that lands gives a little more Ki."],
	"charm_swamp":["OMAMORI · LANTERN","A charm for safe crossings, still dry inside its oilcloth.","Every omamori you carry steadies your breath: each cut that lands gives a little more Ki."],
	"charm_snow":["OMAMORI · SNOW","A charm against the cold, stitched with a white crane.","Every omamori you carry steadies your breath: each cut that lands gives a little more Ki."],
	"charm_castle":["OMAMORI · EMBER","A charm bearing Lord Kurogane's crest, singed at one corner.","Every omamori you carry steadies your breath: each cut that lands gives a little more Ki."]}
	# {move}, {up}, {down}, {jump}, {attack}, {heavy}, {parry}, {dash}, {skill} and {interact} are filled in
	# by Main.speak() with the names of whichever device the player is holding.
	var result: Array[String]=[]
	result.assign(texts.get(id,["A WEATHERED SIGN","The words have faded in the rain."]))
	return result
