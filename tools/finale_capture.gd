extends "res://tools/sword_capture.gd"
const W=Circuit.ArmWeapons
const CASES={"seasons":"a","swords":"a","volley":"a","hunt":"a","cleaver":"b","gun":"a","venom":"a","aegis":"b"}

func record(out:String,id:String,log_file:FileAccess):
	for lv in [0,10,15]:
		var lab=load_case(id,lv,CASES[id])
		var d=room.d
		var key:=id+str(lv)
		var count:=5 if id=="hunt" else (4 if id=="aegis" else 3)
		for i in 6:d.cd[i]=5000
		for k in count:
			var start:int=d.clock
			if id=="aegis":d.player_statuses.burn=1
			if id=="venom":
				d.hp=80
				d.targets[0].blight=2
			W.fire(d,0)
			if k<count-1:
				while d.clock<start+500:d.tick()
				continue
			verify(d.mastery.finale.casts.size()==int(lv==15),key+" trigger")
			for n in 42:
				var tick:=roundi(n*100./30.)
				while d.clock<start+tick:d.tick()
				room.time=1.+d.clock*.01
				room.queue_redraw()
				await RenderingServer.frame_post_draw
				var name:=key+"_%02d"%n
				var img:=root.get_texture().get_image().get_region(Rect2i(96,64,1504,640))
				verify(img.save_jpg(out+"/"+name+".jpg",.96)==OK,name)
				log_file.store_line(str(name," ",d.clock," ",d.slot_dmg," ",d.weapon_ready," ",d.mastery.awakenings," ",d.hp))
			verify(d.mastery.finale.casts.is_empty(),key+" expired")
			print(key," ",d.mastery.awakenings)

func run():
	var args:=OS.get_cmdline_user_args()
	var out:="res://build/finale_"+args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=CleanRoom.new()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.dev_enabled=false
	room.training=3
	var log_file:=FileAccess.open(out+"/frames.txt",FileAccess.WRITE)
	for id in CASES:await record(out,id,log_file)
	log_file.close()
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.3).timeout
	print("FINALE_CAPTURE failures=",failures)
	quit(int(failures>0))
