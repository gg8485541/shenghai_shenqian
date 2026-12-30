extends "res://tools/fusion_capture.gd"
# Same combat scene, loadout and tick sequence for comparing the grip, pivot and port.
func run():
	var args:=OS.get_cmdline_user_args()
	var out:="res://build/saw_"+args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.training=1
	equip([10,"evo_flesh_maw",-1,"",-1,""])
	for i in range(-54,90):
		var tick:=roundi(i*100./60.)
		if i==0:
			var ctx=room.d.root_event(0)
			room.d.begin(0,Circuit.NORMAL,ctx)
			room.d.perform(0,ctx)
		while room.d.clock<tick:room.d.tick()
		room.time=1.+i/60.
		room.queue_redraw()
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image().get_region(Rect2i(150,260,520,440))
		if img.save_png(out+"/"+str(i)+".png")!=OK:failures+=1
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.3).timeout
	print("SAW_CAPTURE failures=",failures)
	quit(1 if failures else 0)
