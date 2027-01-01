extends "res://tests/combat_case.gd"
## Running, jumping and dashing must feel exactly as they did before the combat upgrade. Version 2.8
## was given the keys below, and where he was in every frame was written down (tests/data/moves_2_8.json).
## The same keys must take him along the same way, to a hundredth of a pixel.
## To write the file anew (only ever with the version that is the measure):
##   --script res://tests/same_moves_test.gd -- --record
const FILE: String="res://tests/data/moves_2_8.json"
## As far as he may be from the old way (px, and px/s): rounding only.
const NEAR: float=0.02
const ALL: String="all"
## Each way: the room, where he starts, what he knows, how many frames, and the keys: [action, pressed
## in frame, let go in frame].
const WAYS: Dictionary={
	"run and stop":["dojo",Vector2(300,639),"",85,[["move_right",0,50]]],
	"turn at full speed":["dojo",Vector2(300,639),"",120,[["move_right",0,40],["move_left",40,90]]],
	"small steps":["dojo",Vector2(300,639),"",70,[["move_right",0,3],["move_right",12,15],["move_left",24,28],["move_right",36,44]]],
	"short jump":["dojo",Vector2(300,639),"",60,[["jump",2,5]]],
	"high jump":["dojo",Vector2(300,639),"",75,[["jump",2,42]]],
	"jump on the run":["dojo",Vector2(300,639),"",95,[["move_right",0,70],["jump",18,44]]],
	"jump asked for too early":["dojo",Vector2(300,639),"",95,[["jump",2,5],["jump",25,40],["move_right",10,80]]],
	"jump a moment after the edge":["dojo",Vector2(960,639),"",80,[["move_right",0,80],["jump",29,50]]],
	"second jump":["dojo",Vector2(300,639),ALL,105,[["jump",2,16],["jump",26,44],["move_right",12,70]]],
	"umbrella":["dojo",Vector2(300,639),ALL,120,[["jump",2,20],["jump",26,40],["jump",46,110],["move_right",30,100]]],
	"dash from a stand":["dojo",Vector2(300,639),ALL,70,[["dash",3,5]]],
	"dash on the run, then a jump":["dojo",Vector2(300,639),ALL,110,[["move_right",0,80],["dash",22,24],["jump",34,54]]],
	"jump asked for early in a dash":["dojo",Vector2(300,639),ALL,90,[["move_right",0,80],["dash",22,24],["jump",25,45]]],
	"jump asked for late in a dash":["dojo",Vector2(300,639),ALL,90,[["move_right",0,80],["dash",22,24],["jump",30,45]]],
	"dash asked for again in a dash":["dojo",Vector2(300,639),ALL,90,[["move_right",0,80],["dash",22,24],["dash",28,30]]],
	"dash in the air":["dojo",Vector2(300,639),ALL,100,[["jump",2,24],["move_right",12,80],["dash",22,24]]],
	"dash asked for a little too early":["dojo",Vector2(300,639),ALL,110,[["dash",3,5],["move_right",20,90],["dash",36,38]]],
	"dash asked for much too early":["dojo",Vector2(300,639),ALL,110,[["dash",3,5],["move_right",20,90],["dash",30,32]]],
	"down through a ledge":["dojo",Vector2(640,559),"",60,[["ui_down",2,20],["jump",6,9]]],
	"long fall from a ledge":["dojo",Vector2(860,479),"",95,[["move_right",0,70]]],
	"up a shaft":["lantern_village",Vector2(1560,639),ALL,190,[["move_right",0,26],["jump",2,14],["jump",26,38],["move_left",26,58],["jump",58,70],["move_right",58,90],["jump",90,102],["move_left",90,122],["jump",122,134],["move_right",122,160]]],
}

func checks() -> void:
	label="SAME MOVES"
	var record: bool=OS.get_cmdline_user_args().has("--record")
	var old: Dictionary={}
	if not record:
		old=JSON.parse_string(FileAccess.get_file_as_string(FILE))
		check(old.size()==WAYS.size(),"The ways of version 2.8 are there (%d)" % old.size())
	var now: Dictionary={}
	for title: String in WAYS:
		now[title]=await walk(WAYS[title])
		if not record: compare(title,old.get(title,[]),now[title])
	if record:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FILE.get_base_dir()))
		var file:=FileAccess.open(FILE,FileAccess.WRITE)
		file.store_string(JSON.stringify(now))
		file.close()
		for title: String in now: print("RECORDED ",title,": ",now[title].size()," frames, states ",states_of(now[title]))

## Gives him the keys of a way; returns [x, y, speed x, speed y, state] of every frame.
func walk(way: Array) -> Array:
	progress.skills.clear()
	if way[2]==ALL: know_all()
	if game.room_id!=way[0]: await enter(way[0],way[1])
	await stand(way[1].x,way[1].y)
	# (He forgets how he stood before: the ground under him, and the last touch of a wall.)
	await frames(20)
	var line: Array=[]
	for tick: int in way[3]:
		for key: Array in way[4]:
			if key[2]==tick: release(key[0])
		for key: Array in way[4]:
			if key[1]==tick: press(key[0])
		await physics_frame
		line.append([snappedf(p.position.x,.001),snappedf(p.position.y,.001),snappedf(p.velocity.x,.001),snappedf(p.velocity.y,.001),p.fsm.state_name])
	release_all()
	return line

func states_of(line: Array) -> Array:
	var seen: Array=[]
	for frame: Array in line:
		if seen.is_empty() or seen[-1]!=frame[4]: seen.append(frame[4])
	return seen

func compare(title: String,old: Array,now: Array) -> void:
	var worst: float=0.0
	var at: int=-1
	for tick in mini(old.size(),now.size()):
		for part in 4:
			var off: float=absf(float(old[tick][part])-float(now[tick][part]))
			if off>worst:
				worst=off
				if at<0 and off>NEAR: at=tick
		if old[tick][4]!=now[tick][4] and at<0:
			at=tick
			worst=maxf(worst,999.0)
	check(old.size()==now.size() and not old.is_empty() and worst<=NEAR,"%s: as in version 2.8 (%d frames%s)" % [title.capitalize(),now.size(),"" if at<0 else ", another way from frame %d on: %s instead of %s" % [at,now[at],old[at]]])
