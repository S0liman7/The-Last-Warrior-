extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	for folder in ["scripts","scripts/bosses","scripts/components","scripts/player","scripts/player/states","scripts/arts","scripts/lab","scripts/world","scripts/world/traps","ui","tools"]:
		for file in DirAccess.get_files_at("res://"+folder):
			if file.ends_with(".gd"):
				var resource=load("res://"+folder+"/"+file)
				print("LOAD ",folder,"/",file," ",resource!=null)
	var main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	print("TITLE READY")
	main.queue_free()
	root.get_node("Sound").release_audio()
	await process_frame
	quit()
