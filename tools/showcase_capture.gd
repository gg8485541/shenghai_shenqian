extends "res://tools/sword_capture.gd"
const ARMS=["gun","cleaver","volley","venom","aegis"]

func take(out:String,id:String,lv:int,b:String,log_file:FileAccess):
	var lab=load_case(id,lv,b)
	var d=room.d
	var key:=id+str(lv)+b
	var count:=1
	if lv==15:count=2 if id=="aegis" else (4 if id=="gun" and b=="b" else 3)
	if id=="aegis" and lv==10 and b=="b":count=2
	for turn in count:
		var start:int=d.clock
		if id=="aegis":d.player_statuses.burn=4
		if id=="cleaver":d.targets[0].blood=3
		var ctx=d.root_event(0)
		d.begin(0,Circuit.NORMAL,ctx)
		d.perform(0,ctx)
		d.cd[0]=600
		if lv>=10:
			verify(d.mastery.serial==turn+1,key+" serial")
			var plans:Array=d.mastery.timed.duplicate()
			for f in d.flights:
				if f.size()>=5 and f[4] is Dictionary and f[4].has("mastery"):plans.append(f[4].mastery)
			verify(not plans.is_empty(),key+" plan")
			for plan in plans:verify(plan.awake==(lv==15 and turn==count-1),key+" awake "+str(turn))
		if turn<count-1:
			while d.clock<start+500:d.tick()
			continue
		var frames:=39
		if lv>=10 and id=="venom":frames=112 if b=="a" else 92
		if lv>=10 and id=="aegis":frames=94 if b=="a" else 52
		for i in frames:
			var tick:=roundi(i*100./30.)
			while d.clock<start+tick:d.tick()
			room.time=1.+d.clock*.01
			room.queue_redraw()
			await RenderingServer.frame_post_draw
			verify(room.arm_frames.get(0,{}).get("port",Vector2.INF).is_finite(),key+" mount")
			var name:=key+"_%03d"%i
			var img:=root.get_texture().get_image().get_region(Rect2i(96,64,1504,640))
			verify(img.save_jpg(out+"/"+name+".jpg",.96)==OK,name)
			log_file.store_line(str(name," ",d.clock," ",d.slot_dmg," ",d.weapon_ready," ",d.flights.size()," ",d.ward))
		print(key," ",frames," damage=",d.slot_dmg[0])
	if lv==15 and b=="b":
		var ui=load("res://lab.tscn").instantiate()
		root.add_child(ui)
		ui.set_process(false)
		ui.lab=lab
		ui.pick=lab.slot_uid(0,0)
		ui.run_action("tab_weapons")
		ui.run_action("weapon_evolve")
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		verify(ui.buttons.has("wevolve_10_a") and ui.buttons.has("wevolve_10_b"),"buttons "+id)
		root.get_texture().get_image().save_png(out+"/"+id+"_shop.png")
		ui.run_action("wevolve_10_a")
		verify(lab.combat_effects()[0].weapon_picks["10"]=="a","switch "+id)
		ui.queue_free()
		await process_frame

func run():
	var args:=OS.get_cmdline_user_args()
	var out:="res://build/showcase_"+args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=CleanRoom.new()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.dev_enabled=false
	room.training=3
	var log_file:=FileAccess.open(out+"/frames.txt",FileAccess.WRITE)
	for id in ARMS:
		for lv in [0,3,5,10,15]:
			for branch in (["a","b"] if lv>=10 else [""]):
				await take(out,id,lv,branch,log_file)
	log_file.close()
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.3).timeout
	print("SHOWCASE_CAPTURE failures=",failures)
	quit(int(failures>0))
