extends "res://tools/fusion_capture.gd"
# Compare a real heal and three-arm combat with identical clock and loadout.
const GRIPS={
	"heal":[38,"evo_ocular_rifle",-1,"",-1,""],
	"mixed":[10,"mortar",22,"harpoon",38,"evo_ocular_rifle"],
	"full":[38,"evo_ocular_rifle",-1,"",-1,""],
	"quiet":[38,"evo_ocular_rifle",-1,"",-1,""]
}
func run():
	var args:=OS.get_cmdline_user_args()
	var tag:=args[0] if args.size()>0 else "after"
	var out:="res://build/heal_"+tag
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.training=1
	var log_file:=FileAccess.open(out+"/anchors.txt",FileAccess.WRITE)
	for key in GRIPS:
		equip(GRIPS[key])
		room.flash_on=key!="quiet"
		room.debris_on=key!="quiet"
		room.d.hp=room.d.max_hp if key=="full" else 30
		var ticks:=[-1,0,12,26,42,64,84,112]
		if "movie" in args and key in ["heal","mixed"]:
			ticks.clear()
			for i in range(-6,36):ticks.append(roundi(i*100./30.))
		for tick in ticks:
			if tick==0:
				for slot in [0,1,4]:
					if room.parts[slot]<0:continue
					var ctx=room.d.root_event(slot)
					room.d.begin(slot,Circuit.NORMAL,ctx)
					room.d.perform(slot,ctx)
			while room.d.clock<tick:room.d.tick()
			room.time=1.+maxi(0,tick)*.01
			room.queue_redraw()
			await RenderingServer.frame_post_draw
			for slot in [0,1,4]:
				if room.parts[slot]<0:continue
				var f:Dictionary=room.arm_frames.get(slot,{})
				if not f.get("port",Vector2.INF).is_finite():
					failures+=1
					continue
				log_file.store_line(str(key," ",tick," ",slot," ",f.anchor," ",f.mount," ",f.port," ",f.get("role","")," ",f.get("force_style","")," ",room.d.slot_dmg," ",room.d.cd," ",room.d.weapon_ready," ",room.d.hp))
			if root.get_texture().get_image().get_region(Rect2i(75,202,620,490)).save_png(out+"/"+key+str(tick)+".png")!=OK:failures+=1
	log_file.close()
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.3).timeout
	print("HEAL_CAPTURE failures=",failures)
	quit(1 if failures else 0)
