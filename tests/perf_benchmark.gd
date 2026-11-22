extends SceneTree
## Frame-rate benchmark of the characters. Five scenes heavy in characters, each measured for a
## few seconds with the frame rate uncapped (no vsync): frames per second, the 1% slowest frames,
## the engine's process and physics time, the time spent drawing pixel figures, and draw calls.
## Not a test. Run with graphics, optionally naming the run:
##   godot --path . --audio-driver Dummy --script res://tests/perf_benchmark.gd -- --label=before
## Results go to docs/performance/benchmark-<label>.json. Test mode: nothing of the player's is written.
const OUT:="res://docs/performance/"
const SECONDS: float=3.0
var game
var progress
var label: String="run"
var results: Dictionary={}

func _initialize() -> void: run.call_deferred()

func frames(n: int) -> void:
	for i in n: await process_frame

func figure_counters() -> Dictionary:
	var script=load("res://scripts/pixel_figure.gd")
	return {"usec":script.flush_usec,"count":script.flush_count}

func reset_figure_counters() -> void:
	var script=load("res://scripts/pixel_figure.gd")
	script.flush_usec=0
	script.flush_count=0

## Measures the current scene twice, back to back: drawn the old way (every figure part and every
## sky shape a separate draw, no off-screen skipping) and the new way (batched).
func measure(name: String) -> void:
	var figure_script=load("res://scripts/pixel_figure.gd")
	var batch_script=load("res://scripts/draw_batch.gd")
	figure_script.legacy_draw=true
	batch_script.immediate=true
	await measure_once(name+"/old")
	var old: Dictionary=results[name+"/old"]
	figure_script.legacy_draw=false
	batch_script.immediate=false
	await measure_once(name+"/new")
	var new: Dictionary=results[name+"/new"]
	results.erase(name+"/old")
	results.erase(name+"/new")
	results[name]={"old":old,"new":new,"median_speedup":snappedf(old.median_ms/maxf(new.median_ms,.001),.01),"draw_calls_saved":snappedf(1.0-new.draw_calls/maxf(old.draw_calls,1.0),.01)}
	print("BENCH %-16s old %5.1f fps (median %.2f ms)  new %5.1f fps (median %.2f ms)  x%.2f, draw calls %d -> %d" % [name,old.fps,old.median_ms,new.fps,new.median_ms,results[name].median_speedup,int(old.draw_calls),int(new.draw_calls)])

## Measures the current scene for SECONDS of real time.
func measure_once(name: String) -> void:
	await frames(30)
	reset_figure_counters()
	var times: Array[float]=[]
	var process_ms: float=0.0
	var physics_ms: float=0.0
	var draw_calls: float=0.0
	var objects: float=0.0
	var start: int=Time.get_ticks_usec()
	var last: int=start
	while Time.get_ticks_usec()-start<int(SECONDS*1000000.0):
		await process_frame
		var now: int=Time.get_ticks_usec()
		times.append((now-last)/1000.0)
		last=now
		process_ms+=Performance.get_monitor(Performance.TIME_PROCESS)*1000.0
		physics_ms+=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0
		draw_calls+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		objects+=Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var count: int=times.size()
	var counters: Dictionary=figure_counters()
	var sorted: Array[float]=times.duplicate()
	sorted.sort()
	var worst: float=0.0
	var slice: int=maxi(1,int(count*.01))
	for k in slice: worst+=sorted[count-1-k]
	var elapsed: float=(last-start)/1000000.0
	results[name]={
		"fps":snappedf(count/elapsed,.1),
		"frame_ms":snappedf(elapsed*1000.0/count,.001),
		"median_ms":snappedf(sorted[count/2],.001),
		"slowest_1pct_ms":snappedf(worst/slice,.001),
		"process_ms":snappedf(process_ms/count,.001),
		"physics_ms":snappedf(physics_ms/count,.001),
		"figure_draw_ms":snappedf(counters.usec/1000.0/count,.001),
		"figure_flushes":snappedf(float(counters.count)/count,.1),
		"draw_calls":snappedf(draw_calls/count,.1),
		"figures":get_nodes_in_group("enemies").size()+get_nodes_in_group("boss").size()}

func neutral(b) -> void:
	if b.state=="attack": b.end_attack(b.action)
	b.strike.disable()
	b.state="idle"
	b.clock=-30.0
	game.room.clear_boss_dangers()

func enter_arena(room_id: String,id: String):
	progress.flags.erase(id+"_defeated")
	await game.load_room(room_id,Vector2(530,600))
	game.player.reset_at(Vector2(530,600))
	game.player.health.immune_left=1000000
	game.player.get_node("Hurtbox").collision_layer=0
	var b=game.room.boss
	for i in 600:
		if b.state!="intro" and b.state!="dormant": break
		if paused: game.resume()
		await process_frame
	return b

func run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--label="): label=argument.trim_prefix("--label=")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	progress=root.get_node("Progress")
	progress.test_mode=true
	progress.settings.shake=false
	progress.new_adventure()
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	# 1. A road room with its enemies.
	await game.begin_session("forest_edge",Vector2(400,600))
	game.player.health.immune_left=1000000
	game.player.get_node("Hurtbox").collision_layer=0
	await measure("forest_road")
	# 2. A crowd: twelve more enemies around the ronin.
	for k in 12:
		var kind: String=["bandit","archer","monk","wolf"][k%4]
		game.room.spawn_enemy(kind,Vector2(260+k*70,640))
	await measure("enemy_crowd")
	# 3. Kagemaru with his shadow clones and smoke.
	var b=await enter_arena("kagemaru_arena","kagemaru")
	b.phase=1
	b.phase_pending=1
	b.on_phase(1)
	await frames(10)
	await measure("kagemaru_clones")
	# 4. Yukiko spinning: afterimages, ice arcs, frost and snow.
	b=await enter_arena("yukiko_arena","yukiko")
	var spin_frames: int=0
	neutral(b)
	b.position.x=900.0
	b.action="spin"
	b.state="attack"
	b.clock=0
	b.begin_attack("spin")
	for i in 3:
		await frames(1)
	await measure("yukiko_spin")
	# 5. Lord Kurogane as the demon: aura, embers, wild stance.
	b=await enter_arena("kurogane_arena","kurogane")
	neutral(b)
	b.health.immune_left=0
	b.health.damage(b.health.current-int(b.health.maximum*.25))
	b.action="combo"
	b.state="recover"
	b.clock=0
	for i in 600:
		if b.phase>=2 and b.state!="phase_shift": break
		await process_frame
	neutral(b)
	b.position.x=820.0
	await measure("kurogane_demon")
	var file:=FileAccess.open(OUT+"benchmark-%s.json" % label,FileAccess.WRITE)
	file.store_string(JSON.stringify({"label":label,"engine":Engine.get_version_info().string,"renderer":RenderingServer.get_video_adapter_name(),"results":results},"\t"))
	file.close()
	progress.in_adventure=false
	game.show_title()
	game.queue_free()
	root.get_node("Sound").release_audio()
	await frames(3)
	print("BENCH DONE ",label)
	quit()
