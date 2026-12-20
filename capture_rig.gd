extends SceneTree
# Record the isolated fitting booth, followed by both combat presets at 30 fps.
func _init():
	record.call_deferred()

func record():
	set_meta("fitting_only",true)
	var lab=load("res://lab.tscn").instantiate()
	root.add_child(lab)
	lab.set_process(false)
	lab.sound.muted=true
	var swaps={0:"fit_reset",36:"fit_0_0",65:"fit_1_2",94:"fit_fire",135:"fit_0_1",159:"fit_1_3",185:"fit_2_5",214:"fit_blood"}
	for i in 267:
		if i in swaps:lab.run_action(swaps[i])
		lab.time=i/30.
		lab.mouse=Vector2(405+228*cos(i*.044),314+193*sin(i*.044))
		lab.queue_redraw()
		await process_frame
	lab.queue_free()
	var room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.sound.muted=true
	for build in ["fire","blood"]:
		room.run_action(build)
		for i in 175:
			room._process(1./30)
			await process_frame
	quit()
