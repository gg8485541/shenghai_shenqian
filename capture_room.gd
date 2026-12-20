extends SceneTree
# Two unmodified trial runs. Switch presets after each initial overdrive.
func _init():
	record.call_deferred()
func record():
	var stage=load("res://engine_room.tscn").instantiate()
	root.add_child(stage)
	for build in ["fire","blood"]:
		stage.run_action(build)
		while stage.d.clock<1340:
			await process_frame
	quit()
