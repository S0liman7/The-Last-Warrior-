extends "res://tests/combat_case.gd"
## A blow that reaches him: the world stops for a fifth of a second, ink bursts out, the edges of the
## screen darken, the sound goes dull, a health seal cracks, and then he is safe for 1.3 s. Freeze,
## shake and flashes follow the game's settings.
const SETTINGS_FILE:="user://hurt_test_settings.json"
var sound

func checks() -> void:
	label="HURT"
	sound=root.get_node("Sound")
	await a_real_blow()
	await safe_time()
	await comfort()
	await a_fall()
	await settings_file()
	await the_last_blow()

func open_to_blows(x: float=300.0) -> void:
	await stand(x)
	await frames(60)
	p.health.immune_left=0
	p.invulnerable_left=0

func ink() -> int:
	return game.room.fx.bits.filter(func(bit: Dictionary) -> bool: return bit.kind=="ink").size()

## Counts the pictures shown while the world stands still.
func still() -> int:
	var held: int=0
	while Engine.time_scale<.1 and held<60:
		held+=1
		await process_frame
	return held

func a_real_blow() -> void:
	await open_to_blows()
	var foe=spawn("bandit",350,true)
	foe.change("windup")
	foe.clock=foe.profile.warning_seconds-.1
	var full: int=p.health.maximum
	await until(func() -> bool: return p.health.current<full,40)
	check(p.health.current==full-1 and p.fsm.state_name=="Hurt","A bandit's blow costs him one seal")
	check(Engine.time_scale<=.05,"The world stops")
	check(ink()>=p.feel.wound_drops,"Ink bursts out of him (%d drops)" % ink())
	check(p.effects.marks.any(func(mark: Dictionary) -> bool: return mark.has("wound")),"...in long strokes")
	check(sound.is_dull(),"The sound goes dull")
	await process_frame
	await process_frame
	var hud=game.ui.stamp_art
	check(game.ui.tint.hit>.9,"The edges of the screen darken")
	check(hud.cracks.size()==1 and hud.cracks[0].seal==full-1,"The seal he lost cracks, the last one in the row")
	var held: int=2+await still()
	check(held>=11 and held<=14,"The freeze lasts a fifth of a second (%d of 60 pictures)" % held)
	check(game.ui.tint.hit>.8 and hud.cracks.size()==1,"...and holds the dark edges and the crack")
	var away: float=p.position.x
	await frames(12)
	check(p.position.x<away-10,"Then he is thrown back, away from the blow")
	check(sound.is_dull(),"His ears still ring")
	await frames(24)
	check(not sound.is_dull(),"...and are clear again after half a second")
	await frames(20)
	check(hud.cracks.is_empty() and hud.hp==full-1 and game.ui.tint.hit==0.0,"The pieces of the seal are gone, and the screen is clear")
	await clear_enemies()

func safe_time() -> void:
	await open_to_blows()
	p.health.damage(1,Vector2.RIGHT)
	await frames(2)
	await until(func() -> bool: return Engine.time_scale>=1.0,40)
	var safe: int=0
	while p.health.immune_left>0 and safe<200:
		if safe==60: check(p.hurtbox.receive_hit(1,Vector2.LEFT)==false and p.health.current==p.health.maximum-1,"A second blow a second later does nothing")
		safe+=1
		await physics_frame
	check(absf(safe/60.0-1.3)<.05,"He is safe for 1.3 s (%.2f)" % (safe/60.0))
	check(p.hurtbox.receive_hit(1,Vector2.LEFT),"...and not longer")
	await frames(90)

func comfort() -> void:
	# Freeze off: neither a wound nor a cut nor a parry touches the clock.
	progress.settings.freeze=false
	await open_to_blows()
	p.health.damage(1,Vector2.RIGHT)
	var slowest: float=1.0
	for tick in 10:
		slowest=minf(slowest,Engine.time_scale)
		await physics_frame
	check(slowest==1.0 and p.fsm.state_name=="Hurt" and ink()>0,"With freezes turned off a wound does not stop the world, the rest stays")
	await stand(300)
	var foe=spawn("dummy",350)
	await frames(3)
	var health: int=foe.health.current
	press("attack")
	for tick in 12:
		slowest=minf(slowest,Engine.time_scale)
		await physics_frame
	release("attack")
	check(slowest==1.0 and foe.health.current<health,"...nor does a cut that lands")
	await clear_enemies()
	progress.settings.freeze=true
	# Shake and flashes.
	progress.settings.shake=false
	progress.settings.flashes=false
	await open_to_blows()
	p.health.damage(1,Vector2.RIGHT)
	await frames(3)
	check(p.camera.offset==Vector2.ZERO and game.ui.tint.hit==0.0 and Engine.time_scale<.1,"With shake and flashes off the camera is still and the edges stay clear")
	progress.settings.shake=true
	progress.settings.flashes=true
	await frames(60)
	# The switch in the menu.
	game.ui.settings_menu(true)
	var switches: Array=game.ui.overlay.find_children("*","CheckButton",true,false)
	var freeze: Array=switches.filter(func(item: CheckButton) -> bool: return item.text.begins_with("Freeze"))
	check(freeze.size()==1 and freeze[0].button_pressed,"The settings have a switch for it, on by default")
	if freeze.size()==1:
		freeze[0].button_pressed=false
		check(progress.settings.freeze==false,"...and it works")
	progress.settings.freeze=true
	game.ui.dismiss()

func a_fall() -> void:
	await open_to_blows()
	p.safe_position=Vector2(420,639)
	p.position=Vector2(700,900)
	p.hazard_return()
	check(p.position==Vector2(420,639) and p.health.current==p.health.maximum-1 and Engine.time_scale<=.05,"A fall into a pit hurts the same, where he climbs back")
	check(game.room.fx.bits.any(func(bit: Dictionary) -> bool: return bit.kind=="ink" and absf(bit.at.x-420)<30),"...and the ink bursts out there")
	await frames(70)

func settings_file() -> void:
	var kept: Dictionary=progress.settings.duplicate(true)
	for case in [['{"shake":false}',true],['{"freeze":false,"music":0.3}',false],['{"freeze":"no"}',true]]:
		progress.settings=progress.DEFAULT_SETTINGS.duplicate(true)
		var file:=FileAccess.open(SETTINGS_FILE,FileAccess.WRITE)
		file.store_string(case[0])
		file.close()
		progress._load_settings(SETTINGS_FILE)
		check(progress.settings.freeze==case[1],"A settings file with %s: freeze is %s" % [case[0],"on" if case[1] else "off"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_FILE))
	progress.settings=kept
	sound.apply_settings()
	var level: float=AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Near"))
	check(is_equal_approx(level,AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))),"The clear sounds follow the volume of the effects")

func the_last_blow() -> void:
	await open_to_blows()
	p.health.current=1
	await frames(60)
	p.health.damage(1,Vector2.RIGHT)
	check(p.health.dead and Engine.time_scale<=.05 and ink()>=p.feel.wound_drops,"The last blow stops the world too")
	await process_frame
	await process_frame
	check(game.ui.stamp_art.cracks.size()==1 and game.ui.stamp_art.cracks[0].seal==0 and game.ui.tint.hit>.9,"...and breaks the last seal")
	check(await until(func() -> bool: return game.ui.mode=="death",120) and is_equal_approx(Engine.time_scale,1.0),"Then he falls, and time runs on")
	await game.retry_from_shrine()
	p=game.player
	check(not p.health.dead and game.ui.stamp_art.cracks.is_empty(),"He rises at the shrine with whole seals")
