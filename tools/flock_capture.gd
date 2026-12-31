extends "res://tools/traits_capture.gd"

var audit:FileAccess

func record(out:String,id:String,log_file:FileAccess):
	var lab=setup_case(id)
	var d=room.d
	var state=d.mastery.traits
	var seen:={}
	for tick in 1000:
		while d.clock<tick:d.tick()
		if tick in [0,250,500]:W.fire(d,0)
		if tick==430:d.apply_status(1,"frost",4)
		if tick==690:d.apply_status(2,"blight",3)
		if tick==785:
			d.add_ward(5.,"review",180)
			d.dummy=false
			d.take_player_damage(16.)
			d.dummy=true
		for e in state.flashes:
			var skill:String=e.get("skill","")
			if skill!="" and not seen.has(skill):
				seen[skill]=tick
				print(skill," ",tick," arcs=",e.arcs," dst=",e.dst)
		audit.store_line(str(tick," ",d.slot_dmg," ",d.weapon_ready," ",d.hp," ",d.ward," ",d.hits," ",state.flock," ",d.targets.map(func(u):return [u.hp,u.shell,u.blood,u.blight,u.get("frost",0)])))
		var f:=roundi(tick*.30)
		if roundi(f*100./30.)!=tick:continue
		room.time=1.+d.clock*.01
		room.queue_redraw()
		await RenderingServer.frame_post_draw
		var key:=id+"_%04d"%tick
		var img:=root.get_texture().get_image().get_region(Rect2i(96,64,1504,640))
		verify(img.save_jpg(out+"/"+key+".jpg",.96)==OK,key)
		var roles:=[]
		for bird in state.flock:roles.append(bird.role if bird.role!="" else "plain")
		log_file.store_line(str(key," ",",".join(roles),"|",d.targets[1].get("frost",0)," ",d.targets[2].blight))
	for kind in ["blood","arc","rot","guard"]:verify(seen.has(kind),kind)
	var ui=load("res://lab.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	ui.lab=lab
	ui.pick=lab.slot_uid(0,0)
	ui.run_action("tab_weapons")
	ui.run_action("weapon_evolve")
	ui.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+"/workshop.png")
	ui.queue_free()
	await process_frame
func run():
	var args:=OS.get_cmdline_user_args()
	var out:="res://build/flock_"+args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=CleanRoom.new()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.dev_enabled=false
	var log_file:=FileAccess.open(out+"/frames.txt",FileAccess.WRITE)
	audit=FileAccess.open(out+"/audit.txt",FileAccess.WRITE)
	await record(out,"volley",log_file)
	audit.close()
	log_file.close()
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.3).timeout
	print("FLOCK_CAPTURE failures=",failures)
	quit(int(failures>0))
