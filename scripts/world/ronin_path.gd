class_name RoninPath
extends RefCounted
## How hard the road is. The player chooses one of three paths when a journey begins and may change
## it in Settings at any time. Everything that differs between the paths is in this one table, so
## the balance of the whole game can be read and changed in one place. Free of autoload names, like
## RoninWorld: callers hand in the name of the path.
##
##   seals        health seals he starts with
##   breaths      Healing Breaths between two shrines
##   foe_health   the health of ordinary enemies is multiplied by this
##   foe_pace     so are their warnings and rests (below 1 they are quicker)
##   boss_health  the health of guardians and mini-bosses
##   boss_pace    their warnings, rests and pauses
##   string       attacks a guardian adds to every string of its profile before it is out of breath
##   head         strikes from above or dashes through it, within a few seconds, before a guardian shouts
##                (0: it never does)
##   shaken       how much of a plain cut's (or a dash's) stagger fills a guardian's bar; a parry, a heavy
##                strike, a skill and a secret art always fill it with all they have
##   heavy        seals a heavy blow costs (the red mark)
##   brace        whether a foe who is cut again and again sets his feet and answers
##   last_stand   whether a guardian close to defeat fights harder than before
##   strikers     how many foes of a crowd may strike at the same time
const ORDER: Array[String]=["traveller","ronin","master"]
const NORMAL: String="ronin"
const TABLE: Dictionary={
	"traveller":{"name":"Traveller","kanji":"旅","line":"For the story and the road.",
		"notes":["8 health seals, 5 breaths","Foes are weaker and slower","Shrines heal as you pass"],
		"seals":8,"breaths":5,"foe_health":.6,"foe_pace":1.2,"boss_health":.65,"boss_pace":1.12,"string":0,"head":0,"shaken":1.0,"heavy":1,"brace":false,"last_stand":false,"strikers":2},
	"ronin":{"name":"Ronin","kanji":"浪","line":"The road as it was meant to be walked.",
		"notes":["5 health seals, 3 breaths","Foes answer a careless blade","A red mark costs two seals"],
		"seals":5,"breaths":3,"foe_health":1.0,"foe_pace":1.0,"boss_health":1.0,"boss_pace":1.0,"string":1,"head":3,"shaken":.6,"heavy":2,"brace":true,"last_stand":true,"strikers":2},
	"master":{"name":"Master","kanji":"鬼","line":"For those who already know every stone.",
		"notes":["4 health seals, 2 breaths","Foes are stronger and quicker","Three may strike at once"],
		"seals":4,"breaths":2,"foe_health":1.3,"foe_pace":.86,"boss_health":1.25,"boss_pace":.9,"string":1,"head":2,"shaken":.5,"heavy":2,"brace":true,"last_stand":true,"strikers":3}}

static func has(path: String) -> bool:
	return TABLE.has(path)

static func info(path: String) -> Dictionary:
	return TABLE.get(path,TABLE[NORMAL])

## The path after this one, for the button in Settings.
static func next(path: String) -> String:
	return ORDER[(ORDER.find(path)+1)%ORDER.size()]

## The next harder path, for whoever has finished the road ("" after the hardest).
static func harder(path: String) -> String:
	var index: int=ORDER.find(path)+1
	return ORDER[index] if index<ORDER.size() else ""

## An enemy's numbers on a path: a copy, so the shared resource keeps the values of the Inspector.
static func foe(profile: EnemyProfile,path: String) -> EnemyProfile:
	var tuned: EnemyProfile=profile.duplicate()
	if profile.id=="dummy": return tuned
	var way: Dictionary=info(path)
	tuned.health_points=maxi(1,int(round(profile.health_points*float(way.foe_health))))
	tuned.warning_seconds=maxf(.3,profile.warning_seconds*float(way.foe_pace))
	tuned.recovery_seconds=profile.recovery_seconds*float(way.foe_pace)
	return tuned

## A guardian's health on a path.
static func boss_health(points: int,path: String) -> int:
	return maxi(1,int(round(points*float(info(path).boss_health))))

## Seals a blow costs: heavy ones carry the red mark.
static func blow(heavy: bool,path: String) -> int:
	return int(info(path).heavy) if heavy else 1
