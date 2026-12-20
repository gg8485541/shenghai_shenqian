extends SceneTree
func _init():
	run.call_deferred()
func run():
	var stage=load("res://arena.tscn").instantiate()
	root.add_child(stage)
	stage.set_process(false)
	stage.sound.muted=true
	if not stage.atlas or not stage.canal:
		quit(1)
		return
	for route in ["drill","shield"]:
		stage.last_aim=0 if route=="drill" else 1
		stage.reset()
		for tick in ([0,705,802,810] if route=="drill" else [725,845]):
			while stage.d.clock<tick and not stage.d.over():
				stage.update_game(1./60)
			stage.queue_redraw()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/"+route+str(tick)+"-preview.png")
	quit()

