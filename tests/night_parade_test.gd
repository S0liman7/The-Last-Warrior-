extends "res://tests/combat_case.gd"
## The night parade (version 2.7): the ten night gates beside the road and what their lanterns wait
## for, the ten secret arts one by one, the button, the page and the small panel that carry them, the
## map, the save file, and controls that were saved before there was an art button. (What the ten yokai
## do is in boss_lifecycle_test; part of this check can run on its own: BOT_ONLY=gates,arts,page,saves.)
const QA_SAVE:="user://qa-night.json"
const QA_CFG:="user://qa-night-controls.cfg"
const LIGHTS_EARLY: Array[String]=["bunbuku","raitaro","umibozu","iwao","gashadokuro"]
var only: PackedStringArray=[]

func wanted(part: String) -> bool: return only.is_empty() or only.has(part)

func checks() -> void:
	label="NIGHT"
	if not OS.get_environment("BOT_ONLY").is_empty(): only=OS.get_environment("BOT_ONLY").split(",")
	if wanted("arts"): await arts()
	if wanted("page"): await page()
	if wanted("saves"): saves()
	if wanted("gates"): await gates()

# --- Helpers --------------------------------------------------------------------------------------
## He knows these arts, and wears the first three of them.
func learn(list: Array) -> void:
	progress.flags.clear()
	progress.arts.assign(["","",""])
	for id: String in list: progress.set_flag(str(RoninArts.TABLE[id].boss)+"_defeated")

## In the dojo with one art, a full bar of Ki, and nobody else.
func alone_with(art: String,x: float=700.0) -> void:
	await clear_enemies()
	for thing in get_nodes_in_group("secret_arts"): thing.queue_free()
	learn([art])
	await stand(x)
	p.health.restore()
	p.health.immune_left=0
	p.add_ki(1000)

func in_the_air() -> void:
	await tap("jump",9)
	await frames(6)

## Presses the art button and waits until the art has happened. True when it did.
func use(aim: String="") -> bool:
	if aim.is_empty(): await tap("art")
	else: await aimed(aim,"art")
	if not await until(func() -> bool: return p.fsm.is_in("Art"),24): return false
	return await until(func() -> bool: return not p.fsm.is_in("Art") or p.fsm.current.released,60)

func left_behind(art: String) -> Array:
	return get_nodes_in_group("secret_arts").filter(func(thing) -> bool: return thing.art==art and not thing.is_queued_for_deletion())

func blow(damage: int=1,pierce: bool=false,from: Node=null) -> int:
	var hit:=HitData.make(damage,Vector2(-1,0),from,false)
	hit.pierce=pierce
	return p.get_node("Hurtbox").take_hit(hit)

func shoot(distance: float) -> Node:
	var before: Array=get_nodes_in_group("projectiles")
	game.room.spawn_shot({"at":p.position+Vector2(distance,-30),"motion":Vector2(-430,0),"style":"arrow"})
	for shot in get_nodes_in_group("projectiles"):
		if not before.has(shot): return shot
	return null

func thing(kind: String,id: String=""):
	for object in game.room.objects:
		if object.kind==kind and (id=="" or object.id==id): return object
	return null

func push(action: String,pad: bool=false) -> void:
	for event in InputMap.action_get_events(action):
		if (event is InputEventJoypadButton) if pad else (event is InputEventKey):
			for down in [true,false]:
				var copy: InputEvent=event.duplicate()
				copy.pressed=down
				if pad: copy.device=0
				Input.parse_input_event(copy)
				await process_frame
				await physics_frame
			return
	check(false,"(the action %s has no %s)" % [action,"button" if pad else "key"])

# --- The ten arts ---------------------------------------------------------------------------------
func arts() -> void:
	await the_button()
	await kettle()
	await foxes()
	await thunder()
	await chain()
	await wave()
	await returning()
	await shout()
	await moon()
	await hand()
	await parade()
	await on_a_guardian()

func the_button() -> void:
	var state=p.get_node("StateMachine/Art")
	var priced: bool=RoninArts.ORDER.all(func(id: String) -> bool: return p.ki_costs().get(id,0.0)>=20.0 and state.wind_up.has(id) and state.recovery.has(id) and state.get(id) is Dictionary and state.EFFECTS.has(id))
	check(RoninArts.ORDER.size()==10 and priced,"There are ten secret arts, each with a price, a wind-up, a recovery and numbers of its own")
	check(p.ki_costs().night_parade==p.max_ki,"The Night Parade asks for a full bar")
	# Nothing learned: the button does nothing.
	await alone_with("full_moon")
	learn([])
	p.add_ki(1000)
	await tap("art")
	await frames(12)
	check(not p.fsm.is_in("Art") and p.ki==p.max_ki,"Before he has learned an art, the button does nothing")
	# Three places: alone, with up, with down.
	learn(["full_moon","kiai","fox_fire","thunder_cut"])
	check(progress.arts==(["full_moon","kiai","fox_fire"] as Array[String]) and RoninArts.known(progress).size()==4,"The first three he learns go straight to his hand; the fourth waits on the page")
	for case in [["",0],["ui_up",1],["ui_down",2]]:
		await stand(700)
		p.add_ki(1000)
		check(await use(case[0]) and p.fsm.current.art==progress.worn_art(case[1]),"The art button %s: %s" % ["alone" if case[0]=="" else "with up" if case[1]==1 else "with down",RoninArts.title(progress.worn_art(case[1]))])
		await until(func() -> bool: return not p.fsm.is_in("Art"),90)
	# It takes his Ki when it happens, and a blow that stops him before costs nothing.
	await alone_with("bone_hand")
	await tap("art")
	await until(func() -> bool: return p.fsm.is_in("Art"),20)
	check(p.ki==p.max_ki and not p.fsm.current.released,"The wind-up costs no Ki yet")
	blow()
	await frames(20)
	check(p.ki==p.max_ki and left_behind("bone_hand").is_empty() and p.health.current==p.health.maximum-1,"A blow in the wind-up stops the art, and he keeps his Ki")
	await alone_with("bone_hand")
	check(await use() and p.ki==p.max_ki-p.ki_costs().bone_hand,"Once it happens it has its price")
	# Too little Ki: a dry sound, and no art.
	await alone_with("night_parade")
	p.spend_ki(1)
	await tap("art")
	await frames(20)
	check(not p.fsm.is_in("Art") and p.ki==p.max_ki-1,"With one Ki too little nothing happens, and nothing is lost")
	# Half of the recovery can be cut short with a dash.
	await alone_with("great_wave")
	progress.skills.assign(progress.SKILL_IDS)
	await use()
	await frames(10)
	await tap("dash")
	check(await until(func() -> bool: return p.fsm.is_in("Dash"),8),"A dash cuts the recovery short")
	# What needs the ground waits for it.
	await alone_with("great_wave")
	await in_the_air()
	p.velocity.y=520
	await tap("art")
	var too_early: bool=p.fsm.is_in("Art") and not p.is_on_floor()
	check(not too_early and await until(func() -> bool: return p.fsm.is_in("Art") and p.is_on_floor(),24),"The Great Wave, pressed in a fall, begins when he lands")

func kettle() -> void:
	await alone_with("iron_kettle")
	var foe=spawn("bandit",770)
	var far=spawn("bandit",960)
	await use()
	await frames(3)
	check(p.velocity.length()<30.0 and blow(2,false,foe)==HitData.Result.BLOCKED and p.health.current==p.health.maximum,"Iron Kettle: the blow rings off him")
	await frames(2)
	check(foe.health.current==foe.health.maximum-int(p.get_node("StateMachine/Art").iron_kettle.damage) and far.health.current==far.health.maximum,"...and the ring strikes whoever stands near, not further off")
	check(p.invulnerable_left>0.0 or p.is_invulnerable(),"...and leaves him a moment")
	await alone_with("iron_kettle")
	await use()
	await frames(3)
	check(blow(1,true)==HitData.Result.HIT and p.health.current==p.health.maximum-1,"A blow that nothing turns goes through the iron")
	await alone_with("iron_kettle")
	await use()
	await frames(66)
	check(not p.fsm.is_in("Art") and blow()==HitData.Result.HIT,"Iron for %.1f s, and then he is a man again" % p.get_node("StateMachine/Art").iron_kettle.seconds)

func foxes() -> void:
	await alone_with("fox_fire")
	await use()
	var fire=left_behind("fox_fire")[0]
	await frames(60)
	check(fire.flames.size()==3 and fire.flames.all(func(flame) -> bool: return flame.at.distance_to(p.position+Vector2(0,-34))<60.0),"Fox Fire: three flames circle him")
	var foe=spawn("bandit",p.position.x+120)
	var most: int=0
	for i in 150:
		if not is_instance_valid(fire): break
		most=maxi(most,fire.flames.filter(func(flame) -> bool: return flame.prey!=null).size())
		await physics_frame
	check(foe.health.current==foe.health.maximum-3 and not is_instance_valid(fire),"...and leap, one after another, at a foe that comes near (%d wounds, %d at once)" % [foe.health.maximum-foe.health.current,most])
	await alone_with("fox_fire")
	await use()
	await until(func() -> bool: return not p.fsm.is_in("Art"),60)
	p.add_ki(1000)
	await use()
	await frames(2)
	check(left_behind("fox_fire").size()==1,"New flames put the old ones out")

func thunder() -> void:
	await alone_with("thunder_cut")
	var near=spawn("bandit",900)
	var behind=spawn("bandit",1020)
	var back=spawn("bandit",600)
	await use()
	await frames(12)
	check(near.health.current==near.health.maximum-3,"Thunder Cut: lightning falls on the nearest foe ahead of him")
	check(behind.health.current==behind.health.maximum and back.health.current==back.health.maximum,"...on nobody else, and never behind him")

func chain() -> void:
	await alone_with("chain_hook")
	var foe=spawn("bandit",940,true)
	await use()
	await until(func() -> bool: return absf(foe.position.x-p.position.x)<75.0,60)
	check(absf(foe.position.x-p.position.x)<75.0 and absf(p.position.x-700.0)<30.0 and foe.state=="stunned","Chain Hook: a light foe comes to him, and stands dazed")
	check(foe.health.current==foe.health.maximum-1,"...with a small wound")
	await alone_with("chain_hook")
	var heavy=spawn("oni_guard",960)
	await use()
	await until(func() -> bool: return not p.fsm.is_in("Art"),90)
	check(p.position.x>800.0 and absf(heavy.position.x-960.0)<20.0,"...and he goes to a heavy one")
	await alone_with("chain_hook")
	await use()
	await until(func() -> bool: return not p.fsm.is_in("Art"),90)
	check(absf(p.position.x-700.0)<30.0,"...and nowhere if it meets nobody")

func wave() -> void:
	await alone_with("great_wave")
	var foe=spawn("bandit",830,true)
	var arrow=shoot(260)
	await use()
	await frames(34)
	check(foe.health.current==foe.health.maximum-2 and foe.position.x>870.0,"Great Wave: it strikes a foe and carries him off")
	check(not is_instance_valid(arrow) or arrow.is_queued_for_deletion() or arrow.motion.x>=0.0,"...and swallows an arrow on its way")
	check(p.health.current==p.health.maximum,"...so that nothing reaches him")

func returning() -> void:
	await alone_with("returning_blade")
	var foe=spawn("bandit",830)
	await use()
	await until(func() -> bool: return foe.health.current<foe.health.maximum,40)
	check(foe.health.current==foe.health.maximum-1,"Returning Blade: it cuts on the way out")
	await until(func() -> bool: return not p.fsm.is_in("Art"),60)
	var ki: float=p.ki
	await tap("art")
	await frames(8)
	check(left_behind("returning_blade").size()==1 and p.ki>=ki,"...there is only one of it, so he cannot throw it twice")
	await until(func() -> bool: return left_behind("returning_blade").is_empty(),150)
	check(foe.health.current==foe.health.maximum-3 and left_behind("returning_blade").is_empty(),"...cuts deeper on the way back, and is in his hand again")

func shout() -> void:
	await alone_with("kiai")
	var foe=spawn("bandit",790,true)
	var far=spawn("bandit",1010)
	var heavy=spawn("oni_guard",610)
	var arrow=shoot(150)
	await use()
	await frames(3)
	check(foe.state=="stunned" and foe.health.current==foe.health.maximum,"Kiai: a small foe stands still, unhurt")
	check(far.state!="stunned" and heavy.state!="stunned","...not one too far away, nor a heavy one")
	check(not is_instance_valid(arrow) or arrow.is_queued_for_deletion() or arrow.motion.x>=0.0,"...and an arrow breaks in the air")
	await until(func() -> bool: return foe.state!="stunned",150)
	p.health.immune_left=1000
	p.add_ki(1000)
	await until(func() -> bool: return not p.fsm.is_in("Art") and p.is_on_floor(),60)
	foe.position.x=p.position.x+80
	await use()
	await frames(3)
	check(foe.state!="stunned","Nobody is frightened twice in a row")

func moon() -> void:
	await alone_with("full_moon")
	var right=spawn("bandit",755)
	var left=spawn("bandit",645)
	await use()
	await until(func() -> bool: return not p.fsm.is_in("Art"),60)
	check(right.health.current==right.health.maximum-3 and left.health.current==left.health.maximum-3,"Full Moon Cut: three cuts on both sides of him")
	check(p.facing==1,"...and he faces the way he faced before")
	# In the air it carries him a little.
	await alone_with("full_moon")
	await in_the_air()
	var high: float=p.position.y
	var worked: bool=await use()
	await frames(20)
	check(worked and p.position.y-high<70.0,"...in the air as well, where it holds him up")

func hand() -> void:
	await alone_with("bone_hand")
	await use()
	await until(func() -> bool: return not p.fsm.is_in("Art"),60)
	check(left_behind("bone_hand").size()==1 and absf(left_behind("bone_hand")[0].position.x-700.0)<20.0,"Bone Hand: it lies in the ground where he knelt")
	p.position.x=500
	var foe=spawn("bandit",720,true)
	foe.position.x=705
	check(await until(func() -> bool: return foe.state=="stunned",60) and foe.health.current==foe.health.maximum-3,"...and seizes the first foe that steps on it")
	await alone_with("bone_hand")
	await use()
	await until(func() -> bool: return not p.fsm.is_in("Art"),60)
	p.position.x=900
	p.add_ki(1000)
	await frames(4)
	await use()
	await frames(3)
	check(left_behind("bone_hand").size()==1 and left_behind("bone_hand")[0].position.x>850.0,"A new hand lets the old one sleep")

func parade() -> void:
	await alone_with("night_parade")
	var heavy=spawn("oni_guard",950)
	var light_one=spawn("bandit",1200)
	await use()
	check(p.ki==0.0,"Night Parade: it takes all of his Ki")
	await until(func() -> bool: return left_behind("night_parade").is_empty(),200)
	check(heavy.health.current==heavy.health.maximum-8,"...each of its four ranks tramples a foe once (%d)" % (heavy.health.maximum-heavy.health.current))
	check(not is_instance_valid(light_one) or light_one.health.dead,"...and few stay on their feet")

## A guardian is wounded, and never held, pulled or frightened.
func on_a_guardian() -> void:
	learn([])
	await game.load_room("kettle_hollow",game.RUSH_START)
	await until(func() -> bool:
		if paused: game.resume()
		return game.room.boss!=null and game.room.boss.active and game.room.boss.state=="idle",400)
	var b=game.room.boss
	p=game.player
	b.set_physics_process(false)
	learn(["chain_hook","kiai","bone_hand"])
	p.health.immune_left=1000
	b.position.x=p.position.x+230
	p.facing=1
	p.velocity=Vector2.ZERO
	p.add_ki(1000)
	b.health.immune_left=0
	var at: float=b.position.x
	var from: float=p.position.x
	await use()
	await until(func() -> bool: return not p.fsm.is_in("Art"),90)
	check(b.position.x==at and p.position.x>from+90.0 and b.health.current==b.health.maximum-1,"The chain takes him to a guardian, never a guardian to him")
	var before: float=b.stagger
	var hp: int=b.health.current
	p.add_ki(1000)
	await use("ui_up")
	await frames(2)
	check(b.stagger>=before+20.0 and b.health.current==hp and b.state!="staggered","The shout shakes his balance and nothing more")
	check(RoninArts.ORDER.all(func(id: String) -> bool:
		var n: Dictionary=p.get_node("StateMachine/Art").get(id)
		return n.get("damage",0.0)*maxf(1.0,n.get("flames",n.get("ranks",3.0 if id=="full_moon" else 1.0)))/p.ki_costs()[id]<=.115),"For its Ki no art wounds much more than the Spirit Slash")
	b.set_physics_process(true)

# --- The page, the panel, the pause menu ----------------------------------------------------------
func cards() -> Control:
	return game.ui.overlay.find_children("*","Control",true,false).filter(func(node) -> bool: return node.get("cells")!=null)[0]

func page() -> void:
	await enter("dojo",Vector2(500,639))
	learn([])
	await frames(2)
	check(not game.ui.arts_panel.visible,"Without an art there is no panel under his Ki")
	learn(["iron_kettle","fox_fire","thunder_cut","chain_hook"])
	await frames(2)
	await process_frame
	check(game.ui.arts_panel.visible and game.ui.stamp_art.arts==progress.arts,"With one, the three he wears are shown there")
	await push("pause_game")
	var entry: Array=game.ui.overlay.find_children("*","Button",true,false).filter(func(item: Button) -> bool: return item.text.begins_with("Secret arts"))
	check(paused and entry.size()==1 and entry[0].text.contains("4 / 10"),"The pause menu has a page for them")
	if entry.size()!=1: return
	entry[0].grab_focus()
	await push("ui_accept")
	check(game.ui.mode=="arts" and cards().cells.size()==10 and cards().may_change,"It opens: ten lanterns")
	# The fourth goes to the art button; the one that was there makes room.
	cards().cells[3].grab_focus()
	await push("ui_accept")
	check(progress.arts[0]=="chain_hook" and not progress.arts.has("iron_kettle"),"A press puts an art on the button alone")
	await push("ui_accept")
	check(progress.arts[1]=="chain_hook" and progress.arts[0]=="fox_fire","...once more: on the button with up, and the two change places")
	await push("ui_accept")
	await push("ui_accept")
	check(progress.arts[0]=="chain_hook" and progress.arts.has("fox_fire") and progress.arts.has("thunder_cut"),"...and round to the first again, with nothing lost")
	var worn: Array=progress.arts.duplicate()
	cards().cells[8].grab_focus()
	await push("ui_accept")
	check(progress.arts==worn and cards().chosen=="bone_hand","An art he has not learned cannot be worn; the page says where its yokai waits")
	check(RoninArts.where(progress,"bone_hand").contains("Gashadokuro") and RoninArts.where(progress,"night_parade").contains("4 of 9"),"...and what a dark lantern waits for")
	await push("ui_cancel",true)
	var focus: Control=game.ui.get_viewport().gui_get_focus_owner()
	check(paused and game.ui.mode=="pause" and focus is Button and focus.text.begins_with("Secret arts"),"Circle goes back to the pause menu, to the same line")
	game.resume()
	await frames(4)
	# In a fight he can look, but not change.
	var foe=spawn("bandit",p.position.x+160,true)
	await frames(30)
	game._on_command("arts")
	cards().cells[0].grab_focus()
	await push("ui_accept")
	check(not cards().may_change and progress.arts==worn and cards().refusal.contains("fight"),"With a foe near he can read the page, but change nothing")
	game.resume()
	foe.queue_free()
	await frames(4)

# --- The save file and older files ----------------------------------------------------------------
func saves() -> void:
	learn(["iron_kettle","fox_fire","kiai","bone_hand"])
	progress.wear_art("bone_hand",0)
	var worn: Array=progress.arts.duplicate()
	check(worn==["bone_hand","fox_fire","kiai"],"He wears three of the four he knows")
	var data: Dictionary=progress.payload().duplicate(true)
	progress._atomic_write(QA_SAVE,data)
	progress.new_adventure()
	check(progress.arts==(["","",""] as Array[String]) and RoninArts.known(progress).is_empty(),"A new journey begins without any")
	check(progress.load_game(QA_SAVE) and Array(progress.arts)==worn and RoninArts.known(progress).size()==4,"The save keeps them, each in its place")
	var old: Dictionary=data.duplicate(true)
	old.erase("arts")
	old.flags=old.flags.filter(func(flag) -> bool: return not RoninArts.PARADE.has(str(flag).trim_suffix("_defeated")))
	old.flags.append_array(["kagemaru_defeated","kage_defeated"])
	progress._atomic_write(QA_SAVE,old)
	check(progress.load_game(QA_SAVE) and progress.arts==(["","",""] as Array[String]) and progress.flags.has("kagemaru_defeated"),"A save from version 2.6 loads: no art yet, nothing lost")
	check(RoninArts.gate_open(progress,"okon") and not RoninArts.gate_open(progress,"omukade"),"...and the lanterns know which guardians have fallen in it")
	var label: Label=game.ui.toast_label
	progress.checkpoints=["forest_edge"] as Array[String]
	label.text=""
	game._tell_of_the_parade()
	check(label.text.is_empty(),"Nobody hears of the gates before he can have seen one")
	progress.checkpoints.append("bamboo_grove")
	game._tell_of_the_parade()
	check(label.text.contains("Night Parade") and label.text.contains(root.get_node("Controls").label("map")),"An older journey that goes on is told about the gates, and which button opens the map")
	check(not label.text.contains("path"),"...and of nothing else, as long as he is on the road")
	var before: String=progress.path()
	var finished: bool=progress.completed
	progress.completed=true
	for path: String in RoninPath.ORDER:
		progress.set_setting("path",path)
		game._tell_of_the_parade()
		check(label.text.contains("Settings")==(path=="traveller") and label.text.get_slice_count("\n")<=2,"A finished road, %s: %s" % [path,"he hears that there are harder paths" if path=="traveller" else "nothing more to say"])
	progress.completed=finished
	progress.set_setting("path",before)
	label.text=""
	progress.set_flag("bunbuku_defeated")
	game._tell_of_the_parade()
	check(label.text.is_empty(),"Whoever has beaten one of the ten is not told again")
	var odd: Dictionary=data.duplicate(true)
	odd.arts=["great_wave","kiai","kiai","iron_kettle"]
	progress._atomic_write(QA_SAVE,odd)
	check(progress.load_game(QA_SAVE) and Array(progress.arts)==["","kiai",""],"Only an art he has learned can be worn, and only once")
	odd.arts="all of them"
	progress._atomic_write(QA_SAVE,odd)
	check(not progress.load_game(QA_SAVE),"A damaged list is refused, like every damaged save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_SAVE))
	old_controls()

## Controls written before there was an art button.
func old_controls() -> void:
	var controls=root.get_node("Controls")
	controls.use_defaults()
	controls.controls_path=QA_CFG
	var keys: Callable=func(action: String) -> Array:
		return InputMap.action_get_events(action).filter(func(e) -> bool: return e is InputEventKey).map(func(e) -> int: return e.physical_keycode)
	check(keys.call("art").has(KEY_I) and controls.pad_names("art").contains("L2"),"The art button is I, and L2 on a controller")
	controls.save_controls()
	var file:=ConfigFile.new()
	file.load(QA_CFG)
	file.erase_section_key("keyboard","art")
	file.erase_section_key("gamepad","art")
	file.save(QA_CFG)
	controls.use_defaults()
	controls.load_controls()
	check(keys.call("art").has(KEY_I) and controls.pad_names("art").contains("L2"),"With controls saved by version 2.6 it is the same")
	# Somebody has put the attack on I and the dash on L2 long ago.
	controls.use_defaults()
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_I
	controls.rebind("art",_key(KEY_P),false)
	controls.rebind("attack",key,false)
	controls.save_controls()
	file=ConfigFile.new()
	file.load(QA_CFG)
	file.erase_section_key("keyboard","art")
	file.save(QA_CFG)
	controls.use_defaults()
	controls.load_controls()
	var now: Array=keys.call("art")
	check(keys.call("attack").has(KEY_I) and not now.has(KEY_I) and now.size()==1,"If I was taken already, the attack keeps it and the art gets a free key")
	controls.use_defaults()
	controls.controls_path=controls.CONTROLS_FILE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_CFG))

func _key(code: Key) -> InputEventKey:
	var key:=InputEventKey.new()
	key.physical_keycode=code
	return key

# --- The gates ------------------------------------------------------------------------------------
func gates() -> void:
	progress.new_adventure()
	await the_table()
	await a_burning_one()
	await a_dark_one()
	await the_last_one()

func the_table() -> void:
	check(RoninArts.PARADE.size()==10 and RoninArts.YOKAI.size()==10,"Ten yokai walk in the night parade")
	var lands: Dictionary={}
	for boss: String in RoninArts.PARADE:
		var info: Dictionary=RoninArts.YOKAI[boss]
		var region: int=RoninWorld.room(info.gate).region
		lands[region]=int(lands.get(region,0))+1
		var there: Array=RoninWorld.DOORS.get("night_"+boss,[])
		var back: Array=RoninWorld.DOORS.get("night_"+boss+"_return",[])
		var gate: Array=RoninWorld.room(info.gate).objects.filter(func(o: Array) -> bool: return o[2]=="night_"+boss)
		var way_out: Array=RoninWorld.room(info.room).objects.filter(func(o: Array) -> bool: return o[2]=="night_"+boss+"_return")
		check(there.size()==4 and there[0]==info.room and back.size()==4 and back[0]==info.gate and gate.size()==1 and way_out.size()==2 and absf(back[1].x-gate[0][1].x)<120.0 and RoninWorld.room(info.room).boss_id==boss,"%s: a gate in %s, a place behind it, and the way back to the same gate" % [info.name,RoninWorld.room(info.gate).name])
		check(RoninArts.TABLE[RoninArts.of_boss(boss)].boss==boss and RoninArts.SIGNS[boss+"_tip"].size()>=3 and RoninWorld.text(boss+"_tip").size()>=2,"%s teaches %s, and a sign tells of him" % [info.name,RoninArts.title(RoninArts.of_boss(boss))])
	check(lands.size()==5 and lands.values().all(func(n: int) -> bool: return n==2),"Two in every land")
	check(RoninArts.PARADE.all(func(boss: String) -> bool: return RoninArts.gate_open(progress,boss)==LIGHTS_EARLY.has(boss)),"On a new journey five lanterns burn, one in every land")
	for pair in [["kagemaru","okon"],["tetsu_oni","omukade"],["chochin","oroku"],["yukiko","mochizuki"]]:
		progress.set_flag(pair[0]+"_defeated")
		check(RoninArts.gate_open(progress,pair[1]) and not RoninArts.gate_open(progress,"nurarihyon"),"When %s has fallen, the lantern of %s is lit" % [pair[0],pair[1]])
	for id: String in RoninArts.PARADE.slice(0,8): progress.set_flag(id+"_defeated")
	check(not RoninArts.gate_open(progress,"nurarihyon") and RoninArts.waits_for(progress,"nurarihyon").contains("8 of 9"),"The last lantern waits for all nine")
	progress.set_flag("gashadokuro_defeated")
	check(RoninArts.gate_open(progress,"nurarihyon"),"...and burns when they have gone out")
	# The map shows a gate once its lantern burns, and fills the mark when it is out.
	progress.new_adventure()
	var quests=load("res://scripts/world/ronin_quests.gd")
	var clearing: Dictionary=RoninWorld.room("kagemaru_arena")
	check(not quests.marks(progress,clearing).any(func(m: Array) -> bool: return m[0]=="night"),"No mark on the map while a lantern is dark")
	progress.set_flag("kagemaru_defeated")
	check(quests.marks(progress,clearing).has(["night",false]) and quests.open_here(progress,clearing).contains("night gate"),"The mark appears with the light")
	progress.set_flag("okon_defeated")
	check(quests.marks(progress,clearing).has(["night",true]) and not quests.open_here(progress,clearing).contains("night gate"),"...and is filled in when the yokai has fallen")

## Goes to a gate, and stands in front of it.
func to_the_gate(boss: String):
	var info: Dictionary=RoninArts.YOKAI[boss]
	var spot: Vector2=RoninWorld.room(info.gate).objects.filter(func(o: Array) -> bool: return o[2]=="night_"+boss)[0][1]
	await game.load_room(info.gate,spot+Vector2(-10,-1))
	game.ui.dismiss()
	paused=false
	p=game.player
	p.reset_player_state(spot+Vector2(-10,-1))
	p.health.immune_left=1000
	await clear_enemies()
	await frames(4)
	return thing("door","night_"+boss)

func a_burning_one() -> void:
	progress.new_adventure()
	await game.begin_session("forest_edge",Vector2(170,600))
	for boss: String in LIGHTS_EARLY:
		var gate=await to_the_gate(boss)
		var info: Dictionary=RoninArts.YOKAI[boss]
		check(gate!=null and not gate.is_hidden() and gate.prompt()=="Go through the night gate" and game.room.nearest_object(p.position)==gate and p.is_on_floor(),"%s: the lantern burns, and he can stand before it" % info.name)
		game.interact(gate)
		await until(func() -> bool: return game.room_id==info.room and not game.busy,240)
		p=game.player
		check(game.room_id==info.room and game.room.boss!=null and game.room.boss.profile.id==boss and game.room.boss.state=="dormant","...it leads to %s, and somebody is there" % RoninWorld.room(info.room).name)
		check(thing("sign")!=null and thing("door","night_%s_return" % boss)!=null and p.position.x<470.0,"...with a sign, the way back, and room to breathe before the fight")
	var back=thing("door","night_gashadokuro_return")
	game.interact(back)
	await until(func() -> bool: return game.room_id=="castle_gate" and not game.busy,240)
	check(game.room_id=="castle_gate","The way back leads to the road")

func a_dark_one() -> void:
	progress.new_adventure()
	var gate=await to_the_gate("nurarihyon")
	check(gate!=null and not gate.night_open() and not gate.is_hidden() and gate.prompt()=="Look at the dark lantern","The last gate can be seen from the beginning, without a light")
	game.interact(gate)
	await frames(3)
	check(game.room_id=="castle_gate" and paused and " ".join(game.ui.pages).contains("0 of 9"),"...it tells what it waits for, and lets nobody in")
	game.ui.dismiss()
	paused=false
	# In the arena of a guardian it does not even stand there before he has fallen.
	await game.load_room("kagemaru_arena",Vector2(170,600))
	var hidden=thing("door","night_okon")
	check(hidden!=null and hidden.is_hidden() and game.room.nearest_object(hidden.position)!=hidden,"In a guardian's arena there is no gate while he stands")
	progress.set_flag("kagemaru_defeated")
	await frames(2)
	check(not hidden.is_hidden() and hidden.night_open(),"...and one with a light when he has fallen")

func the_last_one() -> void:
	progress.new_adventure()
	for id: String in RoninArts.PARADE.slice(0,9): progress.set_flag(id+"_defeated")
	var gate=await to_the_gate("nurarihyon")
	check(gate.night_open() and gate.prompt()=="Go through the night gate","Nine lanterns are out: the last one burns")
	game.interact(gate)
	await until(func() -> bool: return game.room_id=="last_lantern" and not game.busy,240)
	check(game.room_id=="last_lantern" and game.room.boss.profile.id=="nurarihyon" and game.room.boss.phase_thresholds.size()==2,"Behind it waits Nurarihyon, who fights in three phases")
	check(str(game.room.palette.get("duel",""))=="parade","The parade has music of its own")
