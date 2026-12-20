extends SceneTree
var failures=0
func check(valid,label):
	if not valid:
		failures+=1
		printerr("FAIL ",label)
func _init():
	run.call_deferred()
func run():
	var room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.sound.muted=true
	for build in ["fire","blood"]:
		room.run_action(build)
		for i in 280:
			room._process(1.0/30)
			if i in [72,201]:room.run_action("target")
			if i==177:room.run_action("release")
		var original=room.d
		var t=original.clock
		room.run_action("pause")
		room.run_action("replay")
		while room.d.clock<t-1 and room.playback!=null:
			room.step_model()
		room.step_model()
		check(room.d.targets==original.targets and room.d.casts==original.casts and room.d.cd==original.cd,"determinism")
		room.finish_replay()
		check(room.d==original and room.paused,"resume")
		room.run_action("pause")
		for i in 1430:
			room._process(1.0/30)
		check(room.ended>=0 and room.d.over(),"end")
		room.run_action("replay")
		for i in 720:room._process(1.0/30)
		check(room.d==original and room.ended>=0,"end review")
	room.run_action("swap0")
	check(room.custom and room.paused,"swap")
	room.run_action("wire")
	check(not room.d.linked,"wire")
	room.run_action("dummy")
	for i in 2400:room._process(1.0/30)
	check(room.d.clock==6000,"target cap")
	room.queue_free()
	await process_frame
	print("Room failures: ",failures)
	quit(failures)
