class_name RoninRooms
extends RefCounted
## Every room of the Old Ronin's road, written by hand: one function for each region, and one for
## the five trials of the master. Free of autoload names, like RoninWorld, which hands them out.
##
## A room is a Dictionary:
##   platforms   solid ground and walls; land() measures from left to right and down to the bottom
##   ledges      poles and planks (shelf()): he jumps up through them, down and jump lets him drop
##   inner       rock deep inside a cliff, without a lip; caves are the rock faces that hide a cave
##   crumble, collapse, moving, walls, spikes, ice, wind, water_y     as their names say
##   traps       the moving parts of the road: [kind, place, {options}] (see RoadTrap)
##   enemies     [kind, place]; champion: [who, place]
##   objects     what he can use: [kind, place, id]; decor: [kind, place] (see Scenery)
##   dark        only what burns gives light; trial: this is one of the five trials
## His own reach, for whoever draws a new room: a jump is good for 95 px up or 160 px across, a
## double jump for 185 up or 300 across, with the air dash 400; a spring of 900 for 225 px up.

static func land(from: float,to: float,top: float,bottom: float=900.0) -> Rect2:
	return Rect2(from,top,to-from,bottom-top)

static func shelf(from: float,to: float,top: float) -> Rect2:
	return Rect2(from,top,to-from,22)

static func all() -> Dictionary:
	var rooms: Dictionary={}
	for group: Dictionary in [_forest(),_temple(),_swamp(),_snow(),_castle(),_trials(),_night()]:
		for id: String in group: rooms[id]=_finished(group[id])
	return rooms

static func room(id: String) -> Dictionary:
	for region: Callable in [_forest,_temple,_swamp,_snow,_castle,_trials,_night,_lab]:
		var group: Dictionary=region.call()
		if group.has(id): return _finished(group[id])
	return {}

## Ledges and inner rock are ground like any other; only their looks and their use differ.
static func _finished(data: Dictionary) -> Dictionary:
	data.platforms.append_array(data.get("ledges",[]))
	data.platforms.append_array(data.get("inner",[]))
	if not data.has("view"): data.view="open"
	data.anchors=[]
	return data

# --- Region 0: Bamboo Forest ------------------------------------------------------------------
static func _forest() -> Dictionary: return {
	# One technique at a time: every stone is followed by the place where it is needed.
	"forest_edge":{"name":"Forest Edge","region":0,"size":Vector2(4300,900),"map":Vector2i(0,0),"left":"","right":"bamboo_grove","water_y":780.0,
		"purpose":"Remember the first techniques, one stone at a time, and prove each of them on the road behind it.",
		"platforms":[land(0,900,640),land(900,1180,560),land(1310,1690,640),land(1690,1990,735),land(1990,2560,640),land(2690,3190,640),land(3190,3480,555),land(3480,4300,640)],
		"ledges":[shelf(925,1075,385),shelf(1420,1590,395),shelf(4005,4125,470)],
		"spikes":[Rect2(1700,717,280,18)],
		"traps":[["log",Vector2(3740,400),{"rope":200.0,"beat":2.8}]],
		"enemies":[["bandit",Vector2(2260,640)],["bandit",Vector2(3340,555)],["bandit",Vector2(4070,640)],["bandit",Vector2(4160,640)]],
		"objects":[["checkpoint",Vector2(170,640),"forest_edge"],["sign",Vector2(358,640),"intro_controls"],["npc",Vector2(540,640),"woodcutter"],["stone",Vector2(735,640),"double_jump"],
			["sign",Vector2(950,560),"ronin_dash"],["stone",Vector2(1090,560),"air_dash"],["jizo",Vector2(1505,395),"jizo_1"],
			["sign",Vector2(1380,640),"ronin_parry"],["stone",Vector2(1510,640),"falling_cut"],["sign",Vector2(2060,640),"bandit_lesson"],["stone",Vector2(2460,640),"healing_breath"],
			["sign",Vector2(2760,640),"ronin_heavy"],["door",Vector2(2900,640),"dojo"],["stone",Vector2(3060,640),"rising_cut"],["sign",Vector2(3550,640),"log_lesson"],
			["charm",Vector2(1000,385),"charm_well"],["charm",Vector2(4065,470),"charm_reed"]],
		"decor":[["stone_lantern",Vector2(90,640)],["torii",Vector2(268,640)],["minka",Vector2(560,640)],["bamboo",Vector2(840,640)],["broken_bridge",Vector2(1245,600)],["bamboo",Vector2(1628,640)],
			["scarecrow",Vector2(2160,640)],["cart",Vector2(2340,640)],["bamboo",Vector2(2500,640)],["bamboo",Vector2(3130,640)],["fox",Vector2(2990,640)],["bamboo",Vector2(3420,555)],["bamboo",Vector2(4030,640)]]},
	"dojo":{"name":"Training Dojo","region":0,"size":Vector2(2000,900),"map":Vector2i(5,0),"left":"","right":"","view":"interior",
		"purpose":"Practise cuts, parries and the Iaido Strike on straw targets.",
		"platforms":[Rect2(0,640,1040,260),Rect2(1160,640,840,260)],"ledges":[shelf(560,710,560),shelf(760,910,480),shelf(1390,1570,565),shelf(1580,1750,490)],
		"spikes":[],
		"enemies":[["dummy",Vector2(1300,640)],["dummy",Vector2(1750,640)]],
		"objects":[["door",Vector2(180,640),"forest_edge"],["sign",Vector2(420,640),"dojo_combo"],["sign",Vector2(860,640),"dojo_parry"],["sign",Vector2(985,640),"dojo_forms"],["mirror",Vector2(1890,640),"black_mirror"]],
		"decor":[["banner",Vector2(640,640)],["banner",Vector2(1225,640)],["weapon_rack",Vector2(1450,640)]]},
	# Behind the black mirror in the dojo, for whoever carries five seals: a lake without a wind, and
	# the one who stayed behind. It has no place on the map.
	"mirror_hall":{"name":"Beyond the Mirror","region":0,"size":Vector2(1900,900),"map":Vector2i(5,0),"unmapped":true,"left":"","right":"","boss_id":"kage","view":"mirror",
		"purpose":"Face the one who stayed behind.",
		"platforms":[Rect2(0,640,1900,260)],"spikes":[],"enemies":[],
		"objects":[["door",Vector2(90,640),"mirror_return"],["checkpoint",Vector2(230,640),"mirror_hall"],["door",Vector2(1810,640),"mirror_return"]],
		"decor":[]},
	# Two storeys: archers, a scroll and a trial up on the scaffolds; bandits and a swinging log below.
	"bamboo_grove":{"name":"Whispering Grove","region":0,"size":Vector2(4900,900),"map":Vector2i(1,0),"left":"forest_edge","right":"kagemaru_arena","water_y":780.0,
		"purpose":"Take the scaffolds past the archers or the road past the bandits; remember the last techniques; find the first scroll; meet Gonta of the Grove.",
		"platforms":[land(0,920,640),land(1050,1900,640),land(2050,2760,640),land(2900,4900,640),Rect2(2230,300,26,260),Rect2(2380,250,26,310)],
		"ledges":[shelf(640,800,548),shelf(850,1010,458),shelf(1080,1340,368),shelf(1470,1650,338),shelf(1780,1960,368),shelf(2406,2560,250),shelf(2690,2960,300),shelf(4240,4410,545)],
		"spikes":[Rect2(1250,622,90,18)],
		"traps":[["log",Vector2(1600,420),{"rope":190.0,"beat":2.6}],["spring",Vector2(1865,640),{"lift":1060.0}]],
		"enemies":[["bandit",Vector2(730,640)],["archer",Vector2(1210,368)],["bandit",Vector2(2520,640)],["archer",Vector2(4325,545)],["bandit",Vector2(4460,640)]],
		"champion":["gonta",Vector2(3760,640)],
		"objects":[["checkpoint",Vector2(170,640),"bamboo_grove"],["sign",Vector2(330,640),"archer_lesson"],["stone",Vector2(480,640),"kunai"],["stone",Vector2(1140,640),"spirit_slash"],
			["collectible",Vector2(1870,338),"scroll_forest"],["stone",Vector2(2130,640),"wall_jump"],["stone",Vector2(2966,640),"dash_slash"],["stone",Vector2(3990,640),"whirlwind"],["charm",Vector2(1300,368),"charm_swallow"],["charm",Vector2(2436,250),"charm_water"],["jizo",Vector2(2520,250),"jizo_2"],["door",Vector2(2830,300),"trial_leaf"],
			["sign",Vector2(2560,640),"hollow_hint"],["door",Vector2(2680,640),"spider_hollow"],["checkpoint",Vector2(3060,640),"bamboo_grove"],["sign",Vector2(3220,640),"gonta_notice"],["door",Vector2(3312,640),"night_bunbuku"],["sign",Vector2(4640,640),"kagemaru_warning"]],
		"decor":[["bamboo",Vector2(600,640)],["mushrooms",Vector2(860,640)],["bamboo",Vector2(1420,640)],["bamboo",Vector2(2320,640)],["web",Vector2(2740,480)],["bamboo",Vector2(3150,640)],
			["camp",Vector2(3480,640)],["watchtower",Vector2(4080,640)],["bamboo",Vector2(4200,640)],["fox",Vector2(4740,640)],["torii",Vector2(4818,640)]]},
	"kagemaru_arena":{"name":"Moonlit Clearing","region":0,"size":Vector2(1900,900),"map":Vector2i(2,0),"left":"bamboo_grove","right":"temple_steps","boss_id":"kagemaru",
		"purpose":"Face Kagemaru, the Bamboo Shadow.",
		"platforms":[Rect2(0,640,1900,260)],"ledges":[shelf(700,850,550),shelf(1370,1520,550)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"kagemaru_arena"],["sign",Vector2(300,640),"kagemaru_tip"],["door",Vector2(1610,640),"night_okon"]],
		"decor":[["bamboo",Vector2(380,640)],["bamboo",Vector2(1470,640)],["moon_shrine",Vector2(950,640)]]},
	# The side road behind the rotten fence. Something here lures travellers in with a koto song.
	"spider_hollow":{"name":"Spider's Hollow","region":0,"size":Vector2(3200,900),"map":Vector2i(3,0),"left":"","right":"spider_nest",
		"purpose":"A webbed hollow behind the grove; something lures travellers in with a koto song, and bandits wait for whoever follows it.",
		"platforms":[land(0,720,640),land(880,1400,640),land(1560,2360,640),land(2500,3200,640),Rect2(990,385,220,22),Rect2(1100,285,126,20),Rect2(1210,285,16,122)],
		"ledges":[shelf(540,680,545),shelf(760,910,465),shelf(1700,1850,545),shelf(1890,2040,455),shelf(2090,2240,365)],
		"spikes":[Rect2(1180,622,90,18)],
		"walls":[[Rect2(1120,305,16,80),"hollow_niche","stone"]],
		"traps":[["ambush",Vector2(1600,640),{"id":"hollow","width":720.0,"waves":[[["bandit",Vector2(1760,640)],["bandit",Vector2(2200,640)]],[["archer",Vector2(2250,640)],["bandit",Vector2(1690,640)]]]}]],
		"enemies":[["bandit",Vector2(1080,640)],["archer",Vector2(1965,455)],["archer",Vector2(2610,640)]],
		"objects":[["door",Vector2(150,640),"hollow_return"],["checkpoint",Vector2(330,640),"spider_hollow"],["charm",Vector2(1175,385),"charm_bamboo"],["jizo",Vector2(2165,365),"jizo_3"],["npc",Vector2(2820,640),"kaede"],["sign",Vector2(2990,640),"jorogumo_warning"]],
		"decor":[["bamboo",Vector2(430,640)],["web",Vector2(640,420)],["cocoon",Vector2(820,560)],["bamboo",Vector2(1340,640)],["web",Vector2(1345,400)],["mushrooms",Vector2(1640,640)],["cocoon",Vector2(1780,480)],["graves",Vector2(2060,640)],["cocoon",Vector2(2430,600)],["web",Vector2(2720,430)],["bamboo",Vector2(3090,640)]]},
	"spider_nest":{"name":"Jorōgumo's Nest","region":0,"size":Vector2(1900,900),"map":Vector2i(4,0),"left":"spider_hollow","right":"","boss_id":"jorogumo",
		"purpose":"Face Jorōgumo, the Spider of the Hollow.",
		"platforms":[Rect2(0,640,1900,260)],"ledges":[shelf(700,850,545),shelf(1370,1520,545)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"spider_nest"],["sign",Vector2(300,640),"jorogumo_tip"],["door",Vector2(1810,640),"nest_return"]],
		"decor":[["web",Vector2(500,300)],["web",Vector2(1450,280)],["cocoon",Vector2(900,450)],["cocoon",Vector2(1180,420)],["bamboo",Vector2(380,640)],["bamboo",Vector2(1560,640)]]},
	}

# --- Region 1: Mountain Temple ----------------------------------------------------------------
static func _temple() -> Dictionary: return {
	# A climb of eight terraces. Stone masks spit darts, a bell holds the gate, and something is behind the waterfall.
	"temple_steps":{"name":"Thousand Steps","region":1,"size":Vector2(4300,1300),"map":Vector2i(0,1),"left":"kagemaru_arena","right":"bell_court","exit_left_y":1040.0,"exit_right_y":440.0,
		"purpose":"Climb the temple terraces past stone masks and stone lions; ring the bell for the gate; look behind the waterfall.",
		"platforms":[land(0,820,1040,1300),land(820,1340,960,1300),land(1340,1980,880,1300),land(1980,2560,790,1300),land(2690,2760,970,1300),land(2760,3280,700,860),land(3420,3760,605,1300),land(3760,4000,522,1300),land(4000,4300,440,1300)],
		"inner":[Rect2(3020,860,260,110),Rect2(2760,970,520,330)],"caves":[Rect2(2760,860,260,110)],
		"spikes":[],
		"traps":[["dart",Vector2(1935,846),{"dir":Vector2.LEFT,"beat":2.6}],["bell",Vector2(2150,750),{"gate":"steps","seconds":4.5}],["gate",Vector2(2470,790),{"gate":"steps"}],
			["dart",Vector2(3235,666),{"dir":Vector2.LEFT,"beat":2.2}]],
		"enemies":[["monk",Vector2(640,1040)],["monk",Vector2(1620,880)],["komainu",Vector2(2330,790)],["monk",Vector2(3020,700)],["komainu",Vector2(3620,605)],["monk",Vector2(3900,522)]],
		"objects":[["checkpoint",Vector2(170,1040),"temple_steps"],["sign",Vector2(420,1040),"monk_lesson"],["npc",Vector2(1060,960),"monk"],["sign",Vector2(1400,880),"dart_lesson"],["door",Vector2(1700,880),"night_raitaro"],["sign",Vector2(2040,790),"bell_lesson"],
			["jizo",Vector2(2940,970),"jizo_4"]],
		"decor":[["pine",Vector2(290,1040)],["stone_lantern",Vector2(540,1040)],["pine",Vector2(770,1040)],["torii",Vector2(900,960)],["great_buddha",Vector2(1210,960)],["stone_lantern",Vector2(1500,880)],["pine",Vector2(1800,880)],
			["ema_rack",Vector2(2260,790)],["waterfall",Vector2(2730,970)],["pagoda",Vector2(3110,700)],["pine",Vector2(3480,605)],["fox",Vector2(3720,605)],["stone_lantern",Vector2(3800,522)],["pine",Vector2(4060,440)],["torii",Vector2(4218,440)]]},
	# Bells and roofs: one bell is up on the tower, one belongs to a drum, and a stone lion sleeps beside each way.
	"bell_court":{"name":"Bell Courtyard","region":1,"size":Vector2(4300,900),"map":Vector2i(1,1),"left":"temple_steps","right":"tetsu_arena",
		"purpose":"Ring the bells that hold the gates; cross the hall by its roof to the second scroll and a trial; meet Gankei the Stone Fist.",
		"platforms":[land(0,1560,640),land(1710,4300,640),Rect2(2880,285,280,22)],
		"ledges":[shelf(870,1030,548),shelf(1080,1260,458),shelf(1850,1990,548),shelf(2050,2250,446),shelf(2330,2480,365),shelf(2550,2780,285)],
		"spikes":[],
		"traps":[["bell",Vector2(1170,418),{"gate":"court","seconds":5.0}],["gate",Vector2(1450,640),{"gate":"court"}],
			["bell",Vector2(2590,600),{"gate":"roof","seconds":5.5}],["spring",Vector2(2820,640),{"lift":1210.0}],["gate",Vector2(2905,285),{"gate":"roof","height":150.0}]],
		"enemies":[["komainu",Vector2(720,640)],["monk",Vector2(1130,640)],["komainu",Vector2(1960,640)],["monk",Vector2(2300,640)],["monk",Vector2(3900,640)],["komainu",Vector2(3740,640)]],
		"champion":["gankei",Vector2(3150,640)],
		"objects":[["checkpoint",Vector2(170,640),"bell_court"],["sign",Vector2(360,640),"komainu_lesson"],["collectible",Vector2(2405,335),"scroll_temple"],["charm",Vector2(2150,446),"charm_burr"],["door",Vector2(2665,285),"trial_bell"],["jizo",Vector2(3080,285),"jizo_5"],
			["checkpoint",Vector2(2470,640),"bell_court"],["sign",Vector2(2700,640),"drum_lesson"],["sign",Vector2(3420,640),"tengu_hint"],["door",Vector2(3550,640),"tengu_path"],["sign",Vector2(4080,640),"tetsu_warning"]],
		"decor":[["stone_lantern",Vector2(280,640)],["pine",Vector2(470,640)],["ema_rack",Vector2(580,640)],["pine",Vector2(840,640)],["bell",Vector2(1345,470)],["stone_lantern",Vector2(1520,640)],["shrine_hall",Vector2(2150,640)],["offering_box",Vector2(2150,640)],
			["pagoda",Vector2(3290,640)],["pine",Vector2(3650,640)],["stone_lantern",Vector2(3980,640)],["torii",Vector2(4218,640)]]},
	"tetsu_arena":{"name":"Bell Tower Hall","region":1,"size":Vector2(1900,900),"map":Vector2i(2,1),"left":"bell_court","right":"drowned_fields","boss_id":"tetsu_oni",
		"purpose":"Face Tetsu-Oni, the Iron Ogre.",
		"platforms":[Rect2(0,640,1900,260)],"ledges":[shelf(620,770,530),shelf(1250,1400,530)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"tetsu_arena"],["sign",Vector2(300,640),"tetsu_tip"],["door",Vector2(1610,640),"night_omukade"]],
		"decor":[["bell",Vector2(950,300)],["stone_lantern",Vector2(520,640)],["stone_lantern",Vector2(1500,640)]],"view":"interior"},
	# The crow's trail: broken ledges, loose roof stones, and a drum that throws him the last of the way.
	"tengu_ascent":{"name":"Crow's Ascent","region":1,"size":Vector2(3000,1300),"map":Vector2i(3,1),"left":"","right":"tengu_perch","exit_left_y":1040.0,"exit_right_y":480.0,
		"purpose":"A mountain trail of broken ledges above the temple, with loose stones overhead; the drum carries you the last of the way up.",
		"platforms":[land(0,600,1040,1300),land(600,980,955,1300),land(1160,1440,870,1300),land(1620,1900,770,1300),land(2080,2360,670,1300),land(2540,3000,480,1300),
			Rect2(1384,640,170,22),Rect2(1384,535,110,20),Rect2(1368,535,16,127)],
		"ledges":[shelf(2110,2250,470),shelf(2370,2490,290)],
		"spikes":[],
		"walls":[[Rect2(1478,555,16,85),"ascent_niche","stone"]],
		"traps":[["dart",Vector2(1400,836),{"dir":Vector2.LEFT,"beat":2.4}],["icicle",Vector2(2150,492),{"long":40.0}],["icicle",Vector2(2215,492),{"long":46.0}],["spring",Vector2(2315,670),{"lift":1130.0}]],
		"enemies":[["monk",Vector2(1290,870)],["komainu",Vector2(1760,770)],["monk",Vector2(2660,480)]],
		"objects":[["door",Vector2(150,1040),"ascent_return"],["checkpoint",Vector2(330,1040),"tengu_ascent"],["npc",Vector2(780,955),"ichiro"],["charm",Vector2(1425,640),"charm_temple"],["jizo",Vector2(2430,290),"jizo_6"],["sign",Vector2(2800,480),"tengu_warning"]],
		"decor":[["pine",Vector2(450,1040)],["stone_lantern",Vector2(680,955)],["ema_rack",Vector2(890,955)],["pine",Vector2(1220,870)],["torii",Vector2(1760,770)],["graves",Vector2(2170,670)],["pine",Vector2(2580,480)]]},
	"tengu_perch":{"name":"Tengu's Perch","region":1,"size":Vector2(1900,900),"map":Vector2i(4,1),"left":"tengu_ascent","right":"","boss_id":"karasu_tengu",
		"purpose":"Face Karasu-Tengu, the Crow of the Peak.",
		"platforms":[Rect2(0,640,1900,260)],"ledges":[shelf(640,790,545),shelf(1270,1420,545)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"tengu_perch"],["sign",Vector2(300,640),"tengu_tip"],["door",Vector2(1810,640),"perch_return"]],
		"decor":[["pine",Vector2(450,640)],["torii",Vector2(950,640)],["pine",Vector2(1500,640)]]},
	}

# --- Region 2: Lantern Swamp ------------------------------------------------------------------
static func _swamp() -> Dictionary: return {
	# Two ways over the black water: ride the great lantern and wait, or bounce from lantern to lantern.
	"drowned_fields":{"name":"Drowned Rice Fields","region":2,"size":Vector2(4600,900),"map":Vector2i(0,2),"left":"tetsu_arena","right":"lantern_village","water_y":715.0,
		"purpose":"Cross the flooded fields: ride the great lanterns, or strike the drifting ones from above; beware what waits in the reeds.",
		"platforms":[land(0,760,640),land(1080,1480,640),land(2060,2860,640),land(3440,4600,640)],
		"ledges":[shelf(1990,2110,345),shelf(2950,3070,590),shelf(3200,3320,545)],
		"spikes":[],
		"moving":[[Vector2(790,600),Vector2(960,560),Vector2(90,20),3.0,false,"lantern"],[Vector2(1510,610),Vector2(1940,610),Vector2(90,20),4.6,false,"lantern"]],
		"traps":[["lantern",Vector2(1610,540),{"phase":0.0}],["lantern",Vector2(1760,520),{"phase":.35}],["lantern",Vector2(1910,540),{"phase":.7}],
			["ambush",Vector2(2120,640),{"id":"fields","width":680.0,"waves":[[["villager",Vector2(2300,640)],["villager",Vector2(2680,640)]],[["yurei",Vector2(2460,500)],["villager",Vector2(2240,640)]]]}],
			["wisp",Vector2(3010,500),{"radius":74.0,"beat":3.6}],["wisp",Vector2(3260,452),{"radius":74.0,"beat":3.2}]],
		"enemies":[["yurei",Vector2(1300,520)],["villager",Vector2(3620,640)],["yurei",Vector2(4180,500)],["villager",Vector2(4330,640)]],
		"objects":[["checkpoint",Vector2(170,640),"drowned_fields"],["sign",Vector2(380,640),"yurei_lesson"],["npc",Vector2(1180,640),"ferrywoman"],["sign",Vector2(1410,640),"lantern_lesson"],["jizo",Vector2(2050,345),"jizo_7"],["charm",Vector2(3260,545),"charm_daruma"],
			["sign",Vector2(3780,640),"kappa_hint"],["door",Vector2(3920,640),"kappa_marsh"],["door",Vector2(4400,640),"night_umibozu"]],
		"decor":[["reeds",Vector2(280,640)],["scarecrow",Vector2(470,640)],["water_wheel",Vector2(590,640)],["boat",Vector2(1000,715)],["reeds",Vector2(1290,640)],["lily_pads",Vector2(1720,715)],["graves",Vector2(2420,640)],["reeds",Vector2(2560,640)],
			["scarecrow",Vector2(2700,640)],["sunken_torii",Vector2(3140,715)],["lantern_post",Vector2(3480,640)],["fishing_net",Vector2(4060,640)],["reeds",Vector2(4260,640)],["reeds",Vector2(4440,640)]]},
	# A village on stilts, crossed over its roofs or through its streets. The groom is still waiting at the end of it.
	"lantern_village":{"name":"Lantern Village","region":2,"size":Vector2(4500,900),"map":Vector2i(1,2),"left":"drowned_fields","right":"chochin_arena","water_y":715.0,
		"purpose":"Cross the stilt village by its streets or by its roofs; climb the wall shaft for the third scroll; meet the Drowned Groom.",
		"platforms":[land(0,860,640),land(1010,1760,640),land(2010,2560,640),land(2710,3760,640),land(3910,4500,640),Rect2(1450,250,30,310),Rect2(1620,200,30,360)],
		"ledges":[shelf(446,554,520),shelf(610,750,446),shelf(830,1010,430),shelf(1100,1240,446),shelf(1650,1790,200),shelf(2300,2440,446),shelf(2540,2780,370),shelf(3346,3454,520),shelf(3530,3670,446)],
		"spikes":[],
		"traps":[["wisp",Vector2(935,560),{"path":Vector2(0,-110),"beat":3.4}],["jet",Vector2(2110,640),{"beat":2.8,"on":1.0}],["wisp",Vector2(2560,520),{"path":Vector2(150,0),"beat":3.6}],["wisp",Vector2(3835,560),{"radius":56.0,"beat":2.8}]],
		"enemies":[["villager",Vector2(730,640)],["yurei",Vector2(1330,470)],["yurei",Vector2(2370,330)],["villager",Vector2(2420,640)],["villager",Vector2(4050,640)],["yurei",Vector2(4180,500)]],
		"champion":["groom",Vector2(3260,640)],
		"objects":[["checkpoint",Vector2(170,640),"lantern_village"],["sign",Vector2(340,640),"villager_lesson"],["sign",Vector2(1330,640),"wall_jump_lesson"],["collectible",Vector2(1720,170),"scroll_swamp"],["door",Vector2(2660,370),"trial_lantern"],
			["checkpoint",Vector2(2800,640),"lantern_village"],["jizo",Vector2(3600,446),"jizo_8"],["sign",Vector2(4280,640),"chochin_warning"]],
		"decor":[["stall",Vector2(500,640)],["stilt_house",Vector2(680,640)],["stilt_house",Vector2(1170,640)],["reeds",Vector2(1700,640)],["lantern_post",Vector2(2050,640)],["stilt_house",Vector2(2370,640)],["graves",Vector2(2960,640)],["lantern_string",Vector2(3150,400)],
			["stall",Vector2(3400,640)],["stilt_house",Vector2(3600,640)],["lantern_post",Vector2(3950,640)],["reeds",Vector2(4370,640)]],
		"links":[[1,6]]},
	"chochin_arena":{"name":"The Bride's Pier","region":2,"size":Vector2(1900,900),"map":Vector2i(2,2),"left":"lantern_village","right":"snow_trail","boss_id":"chochin",
		"purpose":"Face Lady Chōchin, the Lantern Bride.",
		"platforms":[Rect2(0,640,1900,260)],"ledges":[shelf(760,900,540),shelf(1110,1250,540)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"chochin_arena"],["sign",Vector2(300,640),"chochin_tip"],["door",Vector2(1640,640),"night_oroku"]],
		"decor":[["lantern_post",Vector2(480,640)],["lantern_post",Vector2(1560,640)],["reeds",Vector2(1000,640)]]},
	# Marsh fire breathes out of the mud here, and the lanterns are the only friends he has.
	"reed_marsh":{"name":"Reed Marsh","region":2,"size":Vector2(3400,900),"map":Vector2i(3,2),"left":"","right":"kappa_pool","water_y":715.0,
		"purpose":"Flooded reeds and a fishing hamlet; the marsh breathes fire, the lanterns carry you, and the stilts hide something.",
		"platforms":[land(0,620,640),land(900,1240,640),land(1480,1860,640),land(2100,2500,640),land(2780,3400,640),
			Rect2(1560,360,30,200),Rect2(1700,300,30,260),Rect2(1730,300,130,20),Rect2(1780,210,100,20),Rect2(1860,210,16,112)],
		"ledges":[shelf(2580,2700,330)],
		"spikes":[],
		"moving":[[Vector2(650,600),Vector2(780,600),Vector2(90,20),3.0,false,"lantern"],[Vector2(1270,600),Vector2(1370,600),Vector2(90,20),3.2,false,"lantern"]],
		"walls":[[Rect2(1790,230,16,70),"marsh_niche","wood"]],
		"traps":[["jet",Vector2(1070,640),{"beat":2.6,"on":1.0}],["wisp",Vector2(1900,590),{"path":Vector2(160,0),"beat":3.2}],["jet",Vector2(2210,640),{"beat":3.0,"on":1.1}],["jet",Vector2(2390,640),{"beat":3.0,"on":1.1,"phase":.5}],
			["lantern",Vector2(2640,560)]],
		"enemies":[["yurei",Vector2(1000,500)],["villager",Vector2(1800,640)],["yurei",Vector2(2300,470)],["villager",Vector2(2920,640)]],
		"objects":[["door",Vector2(150,640),"marsh_return"],["checkpoint",Vector2(330,640),"reed_marsh"],["charm",Vector2(1835,300),"charm_swamp"],["jizo",Vector2(2640,330),"jizo_9"],["npc",Vector2(3200,640),"taro"],["sign",Vector2(3080,640),"kappa_warning"]],
		"decor":[["reeds",Vector2(450,640)],["fishing_net",Vector2(530,640)],["boat",Vector2(1370,715)],["stilt_house",Vector2(1650,640)],["lily_pads",Vector2(1990,715)],["reeds",Vector2(2300,640)],["lantern_post",Vector2(2480,640)],["scarecrow",Vector2(2820,640)],["reeds",Vector2(3000,640)]],
		"links":[[2,6]]},
	"kappa_pool":{"name":"Kappa's Pool","region":2,"size":Vector2(1900,900),"map":Vector2i(4,2),"left":"reed_marsh","right":"","boss_id":"kappa","water_y":700.0,
		"purpose":"Face the Kappa, the River Imp.",
		"platforms":[Rect2(0,640,800,260),Rect2(1240,640,660,260)],"ledges":[shelf(920,1030,654),shelf(1090,1200,654)],"spikes":[],"enemies":[],
		"boss_floor":[Rect2(800,640,440,40)],
		"objects":[["checkpoint",Vector2(170,640),"kappa_pool"],["sign",Vector2(300,640),"kappa_tip"],["door",Vector2(1810,640),"pool_return"]],
		"decor":[["reeds",Vector2(738,640)],["lily_pads",Vector2(1020,700)],["reeds",Vector2(1294,640)],["lantern_post",Vector2(480,640)],["lantern_post",Vector2(1560,640)]]},
	}

# --- Region 3: Frozen Pass --------------------------------------------------------------------
static func _snow() -> Dictionary: return {
	# Wind in his face, a lake that cracks under him, and the first wind that lifts instead of pushing.
	"snow_trail":{"name":"Snowbound Trail","region":3,"size":Vector2(4700,900),"map":Vector2i(0,3),"left":"chochin_arena","right":"glacier_cliffs","exit_right_y":360.0,"water_y":668.0,
		"purpose":"Cross the icy trail against the wind, and the lake before its ice breaks; ride the rising wind up the cliff, where the White Wolf waits.",
		"platforms":[land(0,1000,640),land(1150,2020,640),land(2600,3120,640),land(3330,4700,360)],
		"ledges":[shelf(1420,1620,470),shelf(2890,3040,330)],
		"crumble":[Rect2(2050,640,130,24),Rect2(2230,640,130,24),Rect2(2420,640,130,24)],
		"ice":[Rect2(430,640,230,8),Rect2(1280,640,620,8),Rect2(3640,360,380,8)],
		"wind":[[Rect2(1150,180,870,470),-130.0]],
		"spikes":[],
		"traps":[["icicle",Vector2(1470,492),{"long":44.0}],["icicle",Vector2(1570,492),{"long":52.0}],["updraft",Vector2(3135,250),{"size":Vector2(180,650)}]],
		"enemies":[["ice_archer",Vector2(1520,470)],["wolf",Vector2(1760,640)],["wolf",Vector2(1900,640)],["wolf",Vector2(2840,640)],["ice_archer",Vector2(3000,640)]],
		"champion":["shirogane",Vector2(4120,360)],
		"objects":[["checkpoint",Vector2(170,640),"snow_trail"],["sign",Vector2(360,640),"ice_lesson"],["npc",Vector2(945,640),"pilgrim"],["sign",Vector2(1210,640),"wolf_lesson"],["sign",Vector2(2690,640),"updraft_lesson"],
			["charm",Vector2(1580,470),"charm_fox"],["jizo",Vector2(2965,330),"jizo_10"],["checkpoint",Vector2(3450,360),"snow_trail"]],
		"decor":[["pine",Vector2(270,640)],["snow_rock",Vector2(550,640)],["camp",Vector2(790,640)],["prayer_flags",Vector2(1450,340)],["pine",Vector2(1680,640)],["pine",Vector2(1970,640)],["snow_rock",Vector2(2800,640)],
			["frozen_falls",Vector2(3310,900)],["pine",Vector2(3580,360)],["graves",Vector2(3820,360)],["prayer_flags",Vector2(4250,180)],["pine",Vector2(4480,360)]]},
	# A chimney of ice with something loose at the top of it, a shaft of rising wind, and a plateau with no shelter.
	"glacier_cliffs":{"name":"Glacier Cliffs","region":3,"size":Vector2(3700,1700),"map":Vector2i(1,3),"left":"snow_trail","right":"yukiko_arena","exit_left_y":1440.0,"exit_right_y":600.0,
		"purpose":"Kick up the ice chimney past its icicle, float up the shaft of wind, and cross the plateau; the fourth scroll stands on a pillar of ice.",
		"platforms":[land(0,1180,1440,1700),land(1180,1640,1000,1700),land(1840,3700,600,1700),Rect2(1020,900,40,440),Rect2(1380,700,40,200),Rect2(1768,850,72,22)],
		"ledges":[shelf(1060,1250,905),shelf(2850,3010,250),shelf(3250,3430,240)],
		"ice":[Rect2(1430,1000,180,8),Rect2(2420,600,460,8)],
		"wind":[[Rect2(2320,180,700,430),-90.0]],
		"spikes":[],
		"traps":[["icicle",Vector2(1120,927),{"long":50.0,"wide":28.0}],["updraft",Vector2(1655,520),{"size":Vector2(170,1180)}],["icicle",Vector2(1802,872),{"long":40.0}],
			["ambush",Vector2(2330,600),{"id":"cliffs","width":670.0,"waves":[[["wolf",Vector2(2480,600)],["wolf",Vector2(2860,600)]],[["ice_archer",Vector2(2900,600)],["wolf",Vector2(2440,600)],["wolf",Vector2(2660,600)]]]}],
			["updraft",Vector2(3055,160),{"size":Vector2(150,440)}]],
		"enemies":[["wolf",Vector2(620,1440)],["wolf",Vector2(800,1440)],["ice_archer",Vector2(1530,1000)]],
		"objects":[["checkpoint",Vector2(170,1440),"glacier_cliffs"],["door",Vector2(400,1440),"night_iwao"],["sign",Vector2(910,1440),"chimney_lesson"],["collectible",Vector2(1400,670),"scroll_snow"],["checkpoint",Vector2(1960,600),"glacier_cliffs"],["sign",Vector2(2080,600),"gorge_hint"],
			["door",Vector2(2200,600),"wind_gorge"],["jizo",Vector2(2930,250),"jizo_11"],["door",Vector2(3340,240),"trial_wind"],["sign",Vector2(3500,600),"yukiko_warning"]],
		"decor":[["pine",Vector2(290,1440)],["ice_arch",Vector2(600,1440)],["snow_rock",Vector2(800,1440)],["frozen_falls",Vector2(1160,1440)],["pine",Vector2(1290,1000)],["frozen_falls",Vector2(1820,1700)],["pine",Vector2(1890,600)],
			["prayer_flags",Vector2(2560,420)],["snow_rock",Vector2(2700,600)],["graves",Vector2(3340,600)]]},
	"yukiko_arena":{"name":"Frozen Shrine","region":3,"size":Vector2(1900,900),"map":Vector2i(2,3),"left":"glacier_cliffs","right":"castle_gate","boss_id":"yukiko",
		"purpose":"Face Yukiko, the Frost Onna-musha.",
		"platforms":[Rect2(0,640,1900,260)],"ledges":[shelf(650,800,550),shelf(1100,1250,550)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"yukiko_arena"],["sign",Vector2(300,640),"yukiko_tip"],["door",Vector2(1610,640),"night_mochizuki"]],
		"decor":[["torii",Vector2(950,640)],["pine",Vector2(420,640)],["pine",Vector2(1500,640)]]},
	# The gorge where the wind never stops. Twice it blows upward, and there an umbrella is worth more than a sword.
	"wind_gorge":{"name":"Howling Gorge","region":3,"size":Vector2(3500,900),"map":Vector2i(3,3),"left":"","right":"weasel_den",
		"purpose":"Float over the gorge from one rising wind to the next; ice underfoot, icicles overhead, and wolves on the far side.",
		"platforms":[land(0,640,640),land(1120,1640,640),land(1840,2280,640),land(2620,3500,640),Rect2(1340,465,180,22),Rect2(1420,370,100,20),Rect2(1520,370,16,117)],
		"ledges":[shelf(1160,1300,550),shelf(825,935,235),shelf(1900,2080,470)],
		"crumble":[Rect2(2310,640,120,24),Rect2(2470,625,120,24)],
		"ice":[Rect2(430,640,180,8),Rect2(1890,640,340,8),Rect2(2760,640,260,8)],
		"wind":[[Rect2(1120,150,520,500),-120.0],[Rect2(2620,150,880,500),-110.0]],
		"spikes":[],
		"walls":[[Rect2(1430,390,16,75),"gorge_niche","ice"]],
		"traps":[["updraft",Vector2(670,150),{"size":Vector2(140,780)}],["updraft",Vector2(950,150),{"size":Vector2(140,780)}],["icicle",Vector2(1945,492),{"long":46.0}],["icicle",Vector2(2035,492),{"long":38.0}]],
		"enemies":[["wolf",Vector2(1250,640)],["wolf",Vector2(1480,640)],["ice_archer",Vector2(1990,470)],["wolf",Vector2(2150,640)],["wolf",Vector2(2800,640)],["ice_archer",Vector2(2980,640)]],
		"objects":[["door",Vector2(150,640),"gorge_return"],["checkpoint",Vector2(330,640),"wind_gorge"],["charm",Vector2(1485,465),"charm_snow"],["jizo",Vector2(880,235),"jizo_12"],["npc",Vector2(3300,640),"hana"],["sign",Vector2(3170,640),"kamaitachi_warning"]],
		"decor":[["pine",Vector2(250,640)],["snow_rock",Vector2(520,640)],["frozen_falls",Vector2(1105,900)],["icicles",Vector2(1430,490)],["pine",Vector2(1590,640)],["graves",Vector2(2150,640)],["prayer_flags",Vector2(2900,420)],["pine",Vector2(3080,640)]]},
	"weasel_den":{"name":"Weasel's Den","region":3,"size":Vector2(1900,900),"map":Vector2i(4,3),"left":"wind_gorge","right":"","boss_id":"kamaitachi",
		"purpose":"Face Kamaitachi, the Sickle Wind.",
		"platforms":[Rect2(0,640,1900,260)],"ledges":[shelf(650,800,545),shelf(1100,1250,545)],"spikes":[],"enemies":[],
		"ice":[Rect2(560,640,300,8),Rect2(1150,640,300,8)],
		"objects":[["checkpoint",Vector2(170,640),"weasel_den"],["sign",Vector2(300,640),"kamaitachi_tip"],["door",Vector2(1810,640),"den_return"]],
		"decor":[["snow_rock",Vector2(450,640)],["pine",Vector2(950,640)],["snow_rock",Vector2(1500,640)]]},
	}

# --- Region 4: Burning Castle -----------------------------------------------------------------
static func _castle() -> Dictionary: return {
	# The outer ward under fire: arrow slits over the trench, burning cracks, a siege tower worth climbing, and Jubei at the inner gate.
	"castle_gate":{"name":"Burning Gate","region":4,"size":Vector2(4700,900),"map":Vector2i(0,4),"left":"yukiko_arena","right":"castle_keep",
		"purpose":"Cross the trench under the arrow slits and the burning ward; climb the siege tower for the last scroll and a trial; meet Captain Jūbei.",
		"platforms":[land(0,900,640),land(900,1180,735),land(1180,2000,640),land(2160,2980,640),land(3130,4700,640)],
		"ledges":[shelf(1630,1770,548),shelf(1800,1930,458),shelf(1640,1760,370),shelf(1800,2010,285),shelf(1650,1750,195),shelf(2130,2310,285),shelf(2420,2560,250)],
		"crumble":[Rect2(2990,640,130,24)],
		"spikes":[Rect2(910,717,260,18)],
		"traps":[["dart",Vector2(1218,594),{"dir":Vector2.LEFT,"beat":2.2}],["jet",Vector2(1360,640),{"beat":2.6,"on":1.0}],["jet",Vector2(1500,640),{"beat":2.6,"on":1.0,"phase":.5}],["dart",Vector2(4470,594),{"dir":Vector2.LEFT,"beat":2.4}]],
		"enemies":[["elite",Vector2(770,640)],["oni_guard",Vector2(1900,640)],["elite",Vector2(2620,640)],["elite",Vector2(4180,640)],["elite",Vector2(4300,640)]],
		"champion":["jubei",Vector2(3650,640)],
		"objects":[["checkpoint",Vector2(170,640),"castle_gate"],["sign",Vector2(380,640),"samurai_lesson"],["npc",Vector2(560,640),"retainer"],["sign",Vector2(840,640),"dart_lesson"],["collectible",Vector2(2490,220),"scroll_castle"],
			["door",Vector2(2220,285),"trial_ember"],["jizo",Vector2(1700,195),"jizo_13"],["sign",Vector2(2230,640),"store_hint"],["door",Vector2(2360,640),"storehouse"],["door",Vector2(2720,640),"night_nurarihyon"],["door",Vector2(3985,640),"night_gashadokuro"],["checkpoint",Vector2(2860,640),"castle_gate"]],
		"decor":[["banner",Vector2(470,640)],["barrels",Vector2(660,640)],["fallen_banner",Vector2(1270,640)],["siege_tower",Vector2(1860,640)],["burning_house",Vector2(2560,640)],["crates",Vector2(3200,640)],["banner",Vector2(3260,640)],
			["castle_wall",Vector2(3625,640)],["graves",Vector2(3856,640)],["banner",Vector2(4060,640)],["burning_house",Vector2(4330,640)]]},
	# The climb through the keep, with the fire coming up behind him. Nothing here waits for anybody.
	"castle_keep":{"name":"Collapsing Keep","region":4,"size":Vector2(3100,2100),"map":Vector2i(1,4),"left":"castle_gate","right":"kurogane_arena","exit_left_y":1840.0,"exit_right_y":500.0,"view":"interior",
		"purpose":"Survive the ambush in the great hall, then outrun the fire up through floors that give way.",
		"platforms":[land(0,1250,1840,2100),land(1830,2080,1500,2100),land(2080,3100,500,2100),Rect2(1010,860,30,290),Rect2(1140,800,30,350)],
		"ledges":[shelf(1600,1760,1415),shelf(930,1230,1240),shelf(1170,1330,800),shelf(640,800,780)],
		"crumble":[Rect2(1290,1755,130,24),Rect2(1470,1670,130,24),Rect2(1650,1585,130,24),Rect2(1430,1330,130,24),Rect2(1260,1250,130,24),Rect2(1370,725,130,24),Rect2(1550,645,130,24),Rect2(1730,565,130,24),Rect2(1905,535,130,24)],
		"spikes":[],
		"traps":[["ambush",Vector2(520,1840),{"id":"keep","width":660.0,"waves":[[["elite",Vector2(700,1840)],["elite",Vector2(1030,1840)]],[["oni_guard",Vector2(860,1840)]]]}],
			["rising_fire",Vector2(0,2130),{"size":Vector2(3100,0),"wake_y":1765.0,"stop_y":600.0,"speed":50.0}],["jet",Vector2(1950,1500),{"beat":2.4,"on":.9}],["icicle",Vector2(1250,822),{"long":52.0}],["jet",Vector2(2380,500),{"beat":2.6,"on":1.0}],["jet",Vector2(2490,500),{"beat":2.6,"on":1.0,"phase":.5}]],
		"enemies":[["elite",Vector2(2650,500)],["oni_guard",Vector2(2790,500)]],
		"objects":[["checkpoint",Vector2(170,1840),"castle_keep"],["sign",Vector2(400,1840),"crumble_lesson"],["jizo",Vector2(720,780),"jizo_14"],["checkpoint",Vector2(2210,500),"castle_keep"],["sign",Vector2(2925,500),"kurogane_warning"]],
		"decor":[["beams",Vector2(700,1840)],["weapon_rack",Vector2(1080,1840)],["banner",Vector2(290,1840)],["banner",Vector2(2300,500)],["beams",Vector2(2660,500)]]},
	"kurogane_arena":{"name":"Keep Summit","region":4,"size":Vector2(1900,900),"map":Vector2i(2,4),"left":"castle_keep","right":"dawn","boss_id":"kurogane",
		"purpose":"Face Lord Kurogane, the Fallen Shōgun.",
		# The middle of the summit floor is burnt through: Kurogane can bring those pieces down.
		"platforms":[Rect2(0,640,560,260),Rect2(1340,640,560,260)],"ledges":[shelf(600,760,520),shelf(1140,1300,520)],"spikes":[],"enemies":[],
		"collapse":[Rect2(560,640,195,40),Rect2(755,640,195,40),Rect2(950,640,195,40),Rect2(1145,640,195,40)],
		"objects":[["checkpoint",Vector2(170,640),"kurogane_arena"],["sign",Vector2(300,640),"kurogane_tip"]],
		"decor":[["banner",Vector2(450,640)],["banner",Vector2(1450,640)]]},
	# The storehouse burns from the roof down: rafters fall, floors give way, and the war drum still answers.
	"smoldering_store":{"name":"Burning Storehouse","region":4,"size":Vector2(3500,900),"map":Vector2i(3,4),"left":"","right":"wheel_yard","view":"interior",
		"purpose":"The castle's burning storehouse: cross the floors before they give way, mind the burning rafters, and use the war drum.",
		"platforms":[land(0,640,640),land(1180,1700,640),land(1860,2360,640),land(2640,3500,640),Rect2(1580,355,160,22),Rect2(1650,255,90,20),Rect2(1740,255,16,122)],
		"ledges":[shelf(1230,1370,548),shelf(1400,1540,455),shelf(1950,2150,450),shelf(2440,2570,330)],
		"crumble":[Rect2(690,615,130,24),Rect2(860,575,130,24),Rect2(1025,615,120,24),Rect2(2430,620,120,24)],
		"spikes":[],
		"walls":[[Rect2(1660,275,16,80),"store_niche","wood"]],
		"traps":[["jet",Vector2(1920,640),{"beat":2.6,"on":1.0}],["icicle",Vector2(2005,472),{"long":46.0}],["icicle",Vector2(2095,472),{"long":54.0}],["spring",Vector2(2300,640),{"lift":1150.0}],["jet",Vector2(2740,640),{"beat":2.4,"on":1.0}]],
		"enemies":[["elite",Vector2(1450,640)],["oni_guard",Vector2(2120,640)],["elite",Vector2(2880,640)],["elite",Vector2(3000,640)]],
		"objects":[["door",Vector2(150,640),"store_return"],["checkpoint",Vector2(330,640),"smoldering_store"],["charm",Vector2(1705,355),"charm_castle"],["jizo",Vector2(2505,330),"jizo_15"],["npc",Vector2(3290,640),"genzo"],["sign",Vector2(3170,640),"wanyudo_warning"]],
		"decor":[["barrels",Vector2(500,640)],["beams",Vector2(1440,640)],["crates",Vector2(1610,640)],["weapon_rack",Vector2(2200,640)],["anvil",Vector2(2880,640)],["beams",Vector2(3030,640)]]},
	"wheel_yard":{"name":"Wheel Yard","region":4,"size":Vector2(1900,900),"map":Vector2i(4,4),"left":"smoldering_store","right":"","boss_id":"wanyudo",
		"purpose":"Face Wanyūdō, the Burning Wheel.",
		"platforms":[Rect2(0,640,1900,260)],"ledges":[shelf(620,780,545),shelf(1160,1320,545)],"spikes":[],"enemies":[],
		"objects":[["checkpoint",Vector2(170,640),"wheel_yard"],["sign",Vector2(300,640),"wanyudo_tip"],["door",Vector2(1810,640),"yard_return"]],
		"decor":[["banner",Vector2(450,640)],["fallen_banner",Vector2(950,640)],["barrels",Vector2(1450,640)],["banner",Vector2(1600,640)]]},
	"dawn":{"name":"The Last Dawn","region":4,"size":Vector2(1800,900),"map":Vector2i(5,4),"left":"kurogane_arena","right":"","view":"dawn",
		"purpose":"Deliver the letter.",
		"platforms":[Rect2(0,640,1800,260)],"spikes":[],"enemies":[],
		"objects":[["sign",Vector2(400,640),"dawn"],["memorial",Vector2(1100,640),"letter"]],
		"decor":[["cherry_tree",Vector2(1180,640)]]},
	}

# --- The master's five trials -------------------------------------------------------------------
# Each lies behind a black gate somewhere off the road and asks for one technique, over and over,
# until it is his own. Few foes or none; a shrine at the entrance; the seal stone at the end.
static func _trials() -> Dictionary: return {
	"trial_leaf":{"name":"Trial of the Falling Leaf","region":0,"size":Vector2(3500,900),"map":Vector2i(1,0),"trial":"leaf","left":"","right":"",
		"purpose":"Two beds of thorns and three stumps of them: only a Falling Cut finds a way across.",
		"platforms":[land(0,620,640),land(620,1180,735),land(1180,1290,640),land(1290,1950,735),land(1950,2310,640),land(2410,2490,565),land(2600,2680,485),land(2790,2870,405),land(2980,3500,330)],
		"ledges":[],
		"spikes":[Rect2(630,717,540,18),Rect2(1300,717,640,18),Rect2(2413,547,74,18),Rect2(2603,467,74,18),Rect2(2793,387,74,18)],
		"traps":[["log",Vector2(1620,395),{"rope":200.0,"beat":2.8}]],
		"enemies":[],
		"objects":[["door",Vector2(150,640),"trial_leaf_return"],["checkpoint",Vector2(330,640),"trial_leaf"],["sign",Vector2(480,640),"trial_leaf_rule"],["seal",Vector2(3200,330),"leaf"],["door",Vector2(3380,330),"trial_leaf_return"]],
		"decor":[["bamboo",Vector2(250,640)],["stone_lantern",Vector2(410,640)],["bamboo",Vector2(556,640)],["bamboo",Vector2(2060,640)],["fox",Vector2(2180,640)],["bamboo",Vector2(3060,330)],["stone_lantern",Vector2(3270,330)],["bamboo",Vector2(3440,330)]]},
	"trial_bell":{"name":"Trial of the Silent Bell","region":1,"size":Vector2(3600,900),"map":Vector2i(1,1),"trial":"bell","left":"","right":"",
		"purpose":"Three bells out of reach and three gates that do not wait: throw, and run through the darts.",
		"platforms":[land(0,1500,640),land(1650,1960,640),land(2360,3600,640)],
		"ledges":[],
		"spikes":[],
		"traps":[["bell",Vector2(690,450),{"gate":"one","seconds":3.7}],["dart",Vector2(1345,596),{"dir":Vector2.LEFT,"beat":1.5}],["gate",Vector2(1420,640),{"gate":"one"}],
			["spring",Vector2(1900,640),{"lift":1040.0}],["bell",Vector2(2170,410),{"gate":"two","seconds":4.2}],["gate",Vector2(2600,640),{"gate":"two"}],
			["bell",Vector2(2880,440),{"gate":"three","seconds":2.3}],["dart",Vector2(3075,596),{"dir":Vector2.LEFT,"beat":1.5}],["gate",Vector2(3140,640),{"gate":"three"}]],
		"enemies":[],
		"objects":[["door",Vector2(150,640),"trial_bell_return"],["checkpoint",Vector2(330,640),"trial_bell"],["sign",Vector2(480,640),"trial_bell_rule"],["seal",Vector2(3310,640),"bell"],["door",Vector2(3480,640),"trial_bell_return"]],
		"decor":[["pine",Vector2(240,640)],["stone_lantern",Vector2(410,640)],["pine",Vector2(960,640)],["great_buddha",Vector2(1150,640)],["stone_lantern",Vector2(1720,640)],["ema_rack",Vector2(2520,640)],["stone_lantern",Vector2(3230,640)],["pine",Vector2(3390,640)]]},
	"trial_lantern":{"name":"Trial of the Drowned Lights","region":2,"size":Vector2(3300,900),"map":Vector2i(1,2),"trial":"lantern","left":"","right":"","water_y":715.0,"dark":true,
		"purpose":"In the dark, over deep water, from one lantern to the next; each goes out as he strikes it.",
		"platforms":[land(0,520,640),land(1390,1590,600),land(2620,3300,330)],
		"ledges":[],
		"spikes":[],
		"traps":[["lantern",Vector2(660,530),{}],["lantern",Vector2(810,505),{"phase":.3}],["lantern",Vector2(960,530),{"phase":.6}],["lantern",Vector2(1110,500),{"phase":.1}],["lantern",Vector2(1255,530),{"phase":.8}],
			["wisp",Vector2(885,440),{"radius":66.0,"beat":3.0}],["wisp",Vector2(1180,430),{"radius":66.0,"beat":2.6}],
			["lantern",Vector2(1720,500),{}],["lantern",Vector2(1860,430),{"phase":.4}],["lantern",Vector2(2000,365),{"phase":.8}],["lantern",Vector2(2140,300),{"phase":.2}],["lantern",Vector2(2290,250),{"phase":.6}],["lantern",Vector2(2440,240),{"phase":.1}],
			["wisp",Vector2(1930,280),{"radius":62.0,"beat":3.0}],["wisp",Vector2(2215,170),{"radius":62.0,"beat":2.8}]],
		"enemies":[],
		"objects":[["door",Vector2(150,640),"trial_lantern_return"],["checkpoint",Vector2(330,640),"trial_lantern"],["sign",Vector2(450,640),"trial_lantern_rule"],["seal",Vector2(2920,330),"lantern"],["door",Vector2(3120,330),"trial_lantern_return"]],
		"decor":[["reeds",Vector2(240,640)],["lily_pads",Vector2(740,715)],["sunken_torii",Vector2(1040,715)],["lantern_post",Vector2(1550,600)],["graves",Vector2(1470,600)],["boat",Vector2(1900,715)],["lily_pads",Vector2(2330,715)],["reeds",Vector2(2760,330)],["lantern_post",Vector2(3010,330)]]},
	"trial_wind":{"name":"Trial of the Howling Wind","region":3,"size":Vector2(3000,1300),"map":Vector2i(1,3),"trial":"wind","left":"","right":"","exit_left_y":1040.0,
		"purpose":"Rise, drift under the icicles against the gale, kick up the chimney, and trust the last wind.",
		"platforms":[land(0,520,1040,1300),land(830,900,640,1300),land(1330,1530,720,1300),Rect2(1365,270,30,360),Rect2(1495,210,30,420),land(2230,3000,420,1300)],
		"ledges":[shelf(770,960,350),shelf(1395,1495,215)],
		"ice":[Rect2(2330,420,260,8)],
		"wind":[[Rect2(900,150,430,900),-70.0],[Rect2(1540,60,690,700),-60.0]],
		"spikes":[],
		"traps":[["updraft",Vector2(560,420),{"size":Vector2(150,880)}],["icicle",Vector2(815,372),{"long":44.0}],["icicle",Vector2(915,372),{"long":52.0}],["updraft",Vector2(1020,440),{"size":Vector2(130,860)}],
			["icicle",Vector2(1445,237),{"long":44.0}],["updraft",Vector2(1860,130),{"size":Vector2(130,1170)}]],
		"enemies":[],
		"objects":[["door",Vector2(150,1040),"trial_wind_return"],["checkpoint",Vector2(330,1040),"trial_wind"],["sign",Vector2(450,1040),"trial_wind_rule"],["seal",Vector2(2660,420),"wind"],["door",Vector2(2850,420),"trial_wind_return"]],
		"decor":[["pine",Vector2(240,1040)],["frozen_falls",Vector2(1310,1300)],["frozen_falls",Vector2(2210,1300)],["snow_rock",Vector2(2420,420)],["pine",Vector2(2560,420)],["pine",Vector2(2750,420)]]},
	"trial_ember":{"name":"Trial of Embers","region":4,"size":Vector2(1800,2500),"map":Vector2i(0,4),"trial":"ember","left":"","right":"","exit_left_y":2240.0,"view":"interior",
		"purpose":"The whole tower burns from below. Nothing holds for long. Up.",
		"platforms":[land(0,620,2240,2500),Rect2(560,900,30,310),Rect2(680,840,30,370)],
		"ledges":[shelf(1180,1430,1890),shelf(1110,1250,1550),shelf(470,780,1300),shelf(710,860,840),shelf(1270,1780,590)],
		"crumble":[Rect2(660,2155,120,24),Rect2(840,2070,120,24),Rect2(1015,1980,120,24),Rect2(950,1465,120,24),Rect2(790,1382,120,24),Rect2(910,755,120,24),Rect2(1085,670,120,24)],
		"spikes":[],
		"traps":[["rising_fire",Vector2(0,2560),{"size":Vector2(1800,0),"wake_y":2170.0,"stop_y":690.0,"speed":84.0}],["icicle",Vector2(1180,1572),{"long":50.0}],["spring",Vector2(1370,1890),{"lift":1180.0}],["icicle",Vector2(815,862),{"long":50.0}]],
		"enemies":[],
		"objects":[["door",Vector2(150,2240),"trial_ember_return"],["checkpoint",Vector2(330,2240),"trial_ember"],["sign",Vector2(480,2240),"trial_ember_rule"],["seal",Vector2(1480,590),"ember"],["door",Vector2(1660,590),"trial_ember_return"]],
		"decor":[["banner",Vector2(240,2240)],["barrels",Vector2(560,2240)],["banner",Vector2(1390,590)]]}}

# --- The combat test room --------------------------------------------------------------------------
# It is on no road and on no map: all() leaves it out. CombatLab puts a dummy into it. Two ledges to
# jump from, and a real wall at the far end.
static func _lab() -> Dictionary: return {
	"combat_lab":{"name":"Combat Test Room","region":0,"size":Vector2(2000,900),"map":Vector2i(5,0),"unmapped":true,"left":"","right":"","view":"interior",
		"purpose":"Try every blow on a dummy that never dies.",
		"platforms":[Rect2(0,640,2000,260),Rect2(1860,400,140,240)],"ledges":[shelf(200,380,550),shelf(1540,1720,550)],"spikes":[],"enemies":[],"objects":[],
		"decor":[["banner",Vector2(480,640)],["banner",Vector2(1460,640)]]}}

# --- The night parade -----------------------------------------------------------------------------
# Ten arenas, two for every land, each behind a night gate (RoninArts.YOKAI). They are laid out like
# the arenas of the guardians: a shrine and a sign at the entrance, the duel begins further in.
static func _arena(title: String,region: int,at: Vector2i,boss: String,scene: String,ledges: Array,decor: Array) -> Dictionary:
	return {"name":title,"region":region,"size":Vector2(1900,900),"map":at,"unmapped":true,"left":"","right":"","boss_id":boss,"view":scene,
		"purpose":"Put out the lantern of "+str(RoninArts.YOKAI[boss].name)+".",
		"platforms":[Rect2(0,640,1900,260)],"ledges":ledges,"spikes":[],"enemies":[],
		"objects":[["door",Vector2(76,640),"night_"+boss+"_return"],["checkpoint",Vector2(180,640),scene],["sign",Vector2(310,640),boss+"_tip"],["door",Vector2(1810,640),"night_"+boss+"_return"]],
		"decor":decor}

static func _night() -> Dictionary: return {
	"kettle_hollow":_arena("Kettle Hollow",0,Vector2i(1,0),"bunbuku","kettle_hollow",[shelf(640,800,545),shelf(1210,1370,545)],
		[["bamboo",Vector2(440,640)],["mushrooms",Vector2(700,640)],["stone_lantern",Vector2(1290,640)],["bamboo",Vector2(1540,640)]]),
	"fox_shrine":_arena("Shrine of Nine Tails",0,Vector2i(2,0),"okon","fox_shrine",[shelf(660,800,545),shelf(1200,1340,545)],
		[["fox",Vector2(520,640)],["fox",Vector2(1480,640)]]),
	"thunder_terrace":_arena("Thunder Terrace",1,Vector2i(0,1),"raitaro","thunder_terrace",[shelf(560,720,540),shelf(920,1080,470),shelf(1280,1440,540)],
		[["taiko",Vector2(520,640)],["stone_lantern",Vector2(1000,640)],["taiko",Vector2(1480,640)]]),
	"centipede_pit":_arena("The Hundred-Leg Pit",1,Vector2i(2,1),"omukade","centipede_pit",[shelf(600,760,540),shelf(1240,1400,540)],
		[["barrels",Vector2(480,640)],["crates",Vector2(1520,640)]]),
	"black_shallows":_arena("The Black Shallows",2,Vector2i(0,2),"umibozu","black_shallows",[shelf(560,730,550),shelf(915,1085,480),shelf(1270,1440,550)],
		[["lantern_post",Vector2(470,640)],["fishing_net",Vector2(1000,640)],["reeds",Vector2(1530,640)]]),
	"quiet_inn":_arena("The Quiet Inn",2,Vector2i(2,2),"oroku","quiet_inn",[shelf(620,780,545),shelf(1220,1380,545)],
		[["barrels",Vector2(480,640)],["barrels",Vector2(1540,640)]]),
	"ape_quarry":_arena("The White Quarry",3,Vector2i(1,3),"iwao","ape_quarry",[shelf(640,800,545),shelf(1200,1360,545)],
		[["snow_rock",Vector2(490,640)],["prayer_flags",Vector2(1000,640)],["snow_rock",Vector2(1520,640)]]),
	"moon_field":_arena("The Moon Field",3,Vector2i(2,3),"mochizuki","moon_field",[shelf(620,770,545),shelf(1230,1380,545)],
		[["reeds",Vector2(450,640)],["reeds",Vector2(700,640)],["moon_shrine",Vector2(1000,640)],["reeds",Vector2(1300,640)],["reeds",Vector2(1550,640)]]),
	"unburied_field":_arena("Field of the Unburied",4,Vector2i(0,4),"gashadokuro","unburied_field",[shelf(570,730,540),shelf(920,1080,465),shelf(1270,1430,540)],
		[["graves",Vector2(500,640)],["fallen_banner",Vector2(760,640)],["graves",Vector2(1010,640)],["banner",Vector2(1200,640)],["graves",Vector2(1500,640)]]),
	"last_lantern":_arena("The Last Lantern",4,Vector2i(0,4),"nurarihyon","last_lantern",[shelf(620,780,545),shelf(1220,1380,545)],
		[["stone_lantern",Vector2(470,640)],["stone_lantern",Vector2(870,640)],["stone_lantern",Vector2(1130,640)],["stone_lantern",Vector2(1530,640)]])}
