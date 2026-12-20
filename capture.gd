extends SceneTree
# Automated run for Movie Writer only. Injects a single A1 input.
func _init():
	record.call_deferred()
func record():
	var stage=load("res://arena.tscn").instantiate()
	root.add_child(stage)
	while not stage.d.over():
		await process_frame
		if stage.d.window and stage.d.clock>=835:
			stage.command("action")
	for i in 86:await process_frame
	quit()
