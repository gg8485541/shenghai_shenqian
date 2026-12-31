extends "res://tools/fusion_capture.gd"
class CleanRoom extends "res://engine_room.gd":
	func heads_up():
		pass

func verify(ok:bool,label:String):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func load_case(id:String,level:int,branch:String):
	var lab=Lab.new("",false)
	lab.equip_to_slot(lab.add_organ(10),0)
	lab.data.weapon_rack[id]={"quality":"gold","level":level,"picks":{}}
	verify(lab.set_weapon(0,id),"equip "+id)
	if level>=3:verify(lab.choose_weapon_evolution(id,3,"a"),"tier3")
	if level>=5:verify(lab.choose_weapon_evolution(id,5,"b" if id in ["swords","hunt","aegis","cleaver","venom"] or (id=="gun" and level==5) else "a"),"tier5")
	if level>=10:verify(lab.choose_weapon_evolution(id,10,branch),"tier10")
	room.use_loadout(lab)
	room.reset()
	room.body_install.advance(3.)
	room.shake_on=false
	room.paused=false
	room.sound.muted=true
	for u in room.d.targets:
		u.hp=100000
		u.maximum=100000
	if id=="hunt":room.d.targets[0].hp=30000
	return lab

func play_case(out:String,id:String,level:int,branch:String,log_file:FileAccess,quick:bool):
	var lab=load_case(id,level,branch)
	var key:=id+str(level)+branch
	var d=room.d
	var store:=id=="hunt" and branch=="a"
	var cycles:=5 if store else (3 if level==15 else 1)
	for cycle in cycles:
		var start:int=d.clock
		var ctx=d.root_event(0)
		d.begin(0,Circuit.NORMAL,ctx)
		d.perform(0,ctx)
		d.cd[0]=600
		if level>=10:
			verify(d.mastery.serial==cycle+1,key+" serial")
			var found:=false
			for row in d.flights:
				if row.size()<5 or not row[4] is Dictionary or not row[4].has("mastery"):continue
				found=true
				verify(row[4].mastery.awake==(level==15 and cycle==cycles-1),key+" awakening "+str(cycle))
			verify(found,key+" missing plan")
		var show:=store or cycle==cycles-1
		var frames:=36 if cycle==cycles-1 else 17
		if show:
			for i in frames:
				var tick:=roundi(i*100./30.)
				while d.clock<start+tick:d.tick()
				if quick and i not in [6,14,20]:continue
				room.time=1.+d.clock*.01
				room.queue_redraw()
				await RenderingServer.frame_post_draw
				verify(room.arm_frames.has(0),key+" no mount")
				var img:=root.get_texture().get_image().get_region(Rect2i(96,64,1504,640))
				var name:=key+"_%d_%02d"%[cycle,i]
				verify(img.save_jpg(out+"/"+name+".jpg",.96)==OK,name)
				log_file.store_line(str(name," ",d.clock," ",d.slot_dmg," ",d.weapon_ready," ",d.flights.size()))
		if cycle<cycles-1:
			while d.clock<start+500:
				# A direct follow-up inside the brand window supplies a real settlement.
				if id=="swords" and branch=="b" and d.clock==start+100:d.hit(0,20,0)
				d.tick()
		print(key," cast=",cycle+1," damage=",d.slot_dmg[0])
	if id=="swords" and level==15 and branch=="b":
		var ui=load("res://lab.tscn").instantiate()
		root.add_child(ui)
		ui.set_process(false)
		ui.lab=lab
		ui.pick=lab.slot_uid(0,0)
		ui.run_action("tab_weapons")
		ui.run_action("weapon_evolve")
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		verify(ui.buttons.has("wevolve_10_a"),"workshop button")
		root.get_texture().get_image().save_png(out+"/workshop.png")
		ui.queue_free()
		await process_frame

func run():
	var args:=OS.get_cmdline_user_args()
	var out:="res://build/sword_"+args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=CleanRoom.new()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.dev_enabled=false
	room.training=3
	var log_file:=FileAccess.open(out+"/frames.txt",FileAccess.WRITE)
	for id in ["swords","hunt","seasons"]:
		for lv in [0,3,5,10,15]:
			for branch in (["a","b"] if lv>=10 else [""]):
				await play_case(out,id,lv,branch,log_file,"quick" in args)
	log_file.close()
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.3).timeout
	print("SWORD_CAPTURE failures=",failures)
	quit(int(failures>0))
