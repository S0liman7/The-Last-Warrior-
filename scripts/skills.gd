class_name RoninSkills
extends RefCounted
## Every skill of the Old Ronin in one table. The stones on the road, the guardians' rewards, the
## HUD, the Skills page and the lessons all read it, so a skill is described in one place only.
##   name  what it is called
##   keys  the buttons that use it; {up}, {attack}... are drawn as key caps with the player's own
##         keys or pad buttons (ui/key_line.gd)
##   text  what it does, for the lesson and the Skills page
##   word  what he remembers, or what the guardian leaves him with
##   boss  the guardian who teaches it. A skill without one comes from a stone on the road
##
## What a skill DOES is in scripts/player/states; what it costs is in the Inspector of the player, and for the
## Wind Blade, the Dash Slash and the Whirlwind in data/katana. (On the screen it is called Spirit, in the
## code it kept its first name, Ki.)
const TABLE: Dictionary={
	"double_jump":{"name":"Double Jump","keys":"{jump} in the air",
		"text":"A second jump in the air. It returns when you land or touch a wall.",
		"word":"\"The air is a step, if you trust it.\""},
	"air_dash":{"name":"Air Dash","keys":"{dash} in the air",
		"text":"Dash once while you are in the air, straight through a blow. It returns when you land or touch a wall.",
		"word":"\"Do not wait for the ground to save you.\""},
	"falling_cut":{"name":"Falling Cut","keys":"{down} + {attack} in the air",
		"text":"Drop blade first and drive a foe into the ground; the earth shakes where you land. Spikes and lanterns throw you back up.",
		"word":"\"Fall like a hawk, and rise from what you strike.\""},
	"healing_breath":{"name":"Healing Breath","keys":"hold {down} + {skill}",
		"text":"Kneel and breathe until a health seal returns. You have only a few breaths until the next shrine, and no foe will wait.",
		"word":"\"A long road is walked one breath at a time.\""},
	"rising_cut":{"name":"Rising Cut","keys":"{up} + {attack}",
		"text":"Throw a foe into the air; hold to rise with it. Three cuts up there keep you both from falling. In the air it lifts you once.",
		"word":"\"Cut upward, and go where the blade goes.\""},
	"kunai":{"name":"Kunai","keys":"{up} + {skill}",
		"text":"Throw a quick blade at the nearest foe ahead, from the ground or in the air.",
		"word":"\"An arm is short. A thrown blade is not.\""},
	"spirit_slash":{"name":"Wind Blade","keys":"{skill}",
		"text":"A wave of wind flies straight ahead and cuts every foe in its way. In the air, a skill gives you one more air combo.",
		"word":"\"The sword ends. The will behind it does not.\""},
	"wall_jump":{"name":"Wall Jump","keys":"hold toward a wall, {jump}",
		"text":"Slide slowly down a wall, then kick away from it. Between two walls you can climb.",
		"word":"\"A wall is only a floor that is standing up.\""},
	"dash_slash":{"name":"Dash Slash","keys":"{dash_slash}",
		"text":"Dash through a foe and stop behind it. A moment later the cut opens, and no guard holds against it.",
		"word":"\"Be gone before the cut is felt.\""},
	"whirlwind":{"name":"Whirlwind","keys":"{whirlwind}",
		"text":"Six cuts all around you. They draw light foes in, and nobody in the air falls while you spin.",
		"word":"\"Stand still in the middle, and let the world turn.\""},
	"shadow_step":{"name":"Shadow Step","keys":"{dash} through a foe","boss":"kagemaru",
		"text":"Your dash cuts everything it passes through.",
		"word":"The Bamboo Shadow walks beside you now."},
	"earth_breaker":{"name":"Earth Breaker","keys":"{down} + {heavy} in the air","boss":"tetsu_oni",
		"text":"Crash down and split the ground. The shockwave breaks guards and throws back everyone around you.",
		"word":"The iron ogre's strength settles in your arms."},
	"lantern_drift":{"name":"Lantern Drift","keys":"hold {jump} after the second jump","boss":"chochin",
		"text":"Open the bride's paper umbrella and float gently down.",
		"word":"The bride has no more need of her umbrella."},
	"frozen_cut":{"name":"Frozen Cut","keys":"{heavy}","boss":"yukiko",
		"text":"Your Iaido Strike carries the cold of the pass. It freezes foes where they stand and staggers guardians sooner.",
		"word":"The snow of the pass sleeps in your blade."}}

## The order he learns them in: ten on the first stretch of the road, then one from each guardian.
const ORDER: Array[String]=["double_jump","air_dash","falling_cut","healing_breath","rising_cut","kunai","spirit_slash","wall_jump",
	"dash_slash","whirlwind","shadow_step","earth_breaker","lantern_drift","frozen_cut"]
## Defeating a guardian teaches one skill: guardian -> skill.
const FROM_BOSS: Dictionary={"kagemaru":"shadow_step","tetsu_oni":"earth_breaker","chochin":"lantern_drift","yukiko":"frozen_cut"}
## The moves that cost Spirit, in the order the HUD shows them ("iaido" is his own; he always has it).
const KI_MOVES: Array[String]=["spirit_slash","dash_slash","whirlwind","iaido","kunai","healing_breath","earth_breaker"]
## The short button names under those icons.
const KI_KEYS: Dictionary={"iaido":"{heavy}","kunai":"{up}+{skill}","spirit_slash":"{skill}","dash_slash":"{dash_slash}","whirlwind":"{whirlwind}","healing_breath":"{down}+{skill}","earth_breaker":"{down}+{heavy}"}

static func info(id: String) -> Dictionary:
	return TABLE.get(id,{})

static func title(id: String) -> String:
	return str(info(id).get("name",id))

## Learned from a stone on the road rather than from a guardian.
static func from_stone(id: String) -> bool:
	return TABLE.has(id) and not TABLE[id].has("boss")

## The skills whose stones stand in a room.
static func stones_in(room_id: String) -> Array[String]:
	var found: Array[String]=[]
	for object: Array in RoninWorld.room(room_id).get("objects",[]):
		if object[0]=="stone": found.append(str(object[2]))
	return found

## Where a skill that is still missing can be found, for the Skills page.
static func where(id: String) -> String:
	if from_stone(id):
		var rooms: Dictionary=RoninWorld.all_rooms()
		for room_id: String in RoninWorld.ROUTE:
			if stones_in(room_id).has(id): return "A stone in the "+str(rooms[room_id].name)
		return "A stone on the road"
	return "The guardian of the "+str(RoninWorld.region(RoninWorld.GUARDIANS.find(str(info(id).get("boss","")))).name)

# --- Icons ---------------------------------------------------------------------------------------
## Each icon is a few strokes on a 16 x 16 grid whose middle is (0, 0): [width, x, y, x, y, ...].
const ICONS: Dictionary={
	"dash":[[2,-7,-4,3,-4],[2,-5,0,2,0],[2,-7,4,3,4],[2,2,-6,7,0,2,6]],
	"iaido":[[2,-7,5,7,-5],[1.2,-6,-1,-1,-5],[1.2,1,5,6,1],[2,-7,2,-4,6]],
	"double_jump":[[2,-5,0,0,-6,5,0],[2,-5,6,0,0,5,6]],
	"air_dash":[[2,-7,2,6,-3],[2,1,-6,6,-3,3,2],[1.4,-7,6,-1,4],[1.4,-7,-2,-3,-3.5]],
	"falling_cut":[[2,0,-7,0,4],[2,-4,0,0,5,4,0],[1.4,-7,6,-5,2],[1.4,7,6,5,2]],
	"rising_cut":[[2,-6,5,1,4,5,0,5,-6],[2,1,-3,5,-7,8,-3]],
	"healing_breath":[[2,0,6,-4,0,0,-7,4,0,0,6],[1.6,-2,6,-7,3,-7,-2],[1.6,2,6,7,3,7,-2]],
	"kunai":[[2,-2,2,6,-6],[3,1,-1,5,-5],[1.4,-2,2,-5,2,-6,5,-3,6,-2,3,-2,2]],
	"spirit_slash":[[2,-2,-7,3,-4,5,0,3,4,-2,7],[1.4,-5,-4,-1,-2,0,0,-1,2,-5,4]],
	"wall_jump":[[3,-6,-7,-6,7],[2,-3,5,5,-4],[2,0,-5,5,-4,5,1]],
	"dash_slash":[[2.4,-7,4,7,-4],[1.4,-7,-2,-2,-3.5],[1.4,2,4.5,7,3],[2,-1,-6.5,1,6.5]],
	"whirlwind":[[2.4,-7,0,-4,3.5,1,4.5,6,2.5,7,-1,4,-3.5,-1,-4,-4,-2],[1.4,-5,-6,0,-7,5,-6],[1.4,-4,6.5,1,7.2,5,6]],
	"shadow_step":[[2,-7,0,7,0],[2,3,-4,7,0,3,4],[1.4,-3,-6,1,0,-3,6],[1.4,-7,-4,-4,0,-7,4]],
	"earth_breaker":[[2,0,-7,0,2],[2,-3,-1,0,2,3,-1],[2,-7,5,-3,5,-1,7,1,4,3,6,7,5]],
	"lantern_drift":[[2,-7,0,-5,-5,0,-7,5,-5,7,0,-7,0],[1.4,0,-1,0,6,-2,7]],
	"frozen_cut":[[1.6,0,-7,0,7],[1.6,-6,-3.5,6,3.5],[1.6,-6,3.5,6,-3.5],[1.2,-2,-6,0,-4,2,-6],[1.2,-2,6,0,4,2,6]]}

## Draws a skill's icon around a point; `size` is the width of its 16 x 16 grid on screen.
static func draw_icon(canvas: CanvasItem,id: String,at: Vector2,size: float,colour: Color) -> void:
	draw_strokes(canvas,ICONS.get(id,[]),at,size,colour)

static func draw_strokes(canvas: CanvasItem,strokes: Array,at: Vector2,size: float,colour: Color) -> void:
	var scale: float=size/16.0
	for stroke: Array in strokes:
		var points:=PackedVector2Array()
		for k in range(1,stroke.size(),2): points.append(at+Vector2(stroke[k],stroke[k+1])*scale)
		canvas.draw_polyline(points,colour,maxf(1.0,float(stroke[0])*scale))
