extends "res://tools/fusion_capture.gd"
# Batch 4 capture script: melee weight, living bio deformation, distinct force delivery, and 3-arm hierarchy.
const GRIPS={
	"melee_maul":[10,"maul",-1,"",-1,""],
	"melee_scythe":[-1,"",22,"scythe",-1,""],
	"melee_hook":[38,"hook",-1,"",-1,""],
	"magic_storm_blood":[12,"storm",18,"blood",-1,""],
	"magic_frost_bow":[17,"frost",42,"harpoon",-1,""],
	"multi_3arm":[10,"evo_magma_axe",22,"scythe",12,"storm"]
}

func run():
	var args:=OS.get_cmdline_user_args()
	var tag:=args[0] if args.size()>0 else "after"
	var out:="res://build/batch4_"+tag
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.training=1
	var log_file:=FileAccess.open(out+"/anchors.txt",FileAccess.WRITE)
	for key in GRIPS:
		equip(GRIPS[key])
		var ticks:=[-1,8,15,19,26,35,44]
		if "movie" in args:
			ticks.clear()
			for i in range(-6,36):ticks.append(roundi(i*100./30.))
		for tick in ticks:
			if tick==0 or (tick==8 and "movie" not in args):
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
				log_file.store_line(str(key," ",tick," ",slot," ",f.anchor," ",f.mount," ",f.port," ",f.get("role","")," ",f.get("force_style","")," ",room.d.slot_dmg))
			if root.get_texture().get_image().get_region(Rect2i(168,264,1080,420)).save_png(out+"/"+key+str(tick)+".png")!=OK:failures+=1
	log_file.close()
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.3).timeout
	print("BATCH4_CAPTURE failures=",failures)
	quit(1 if failures else 0)
