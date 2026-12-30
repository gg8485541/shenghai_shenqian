extends "res://tools/fusion_capture.gd"
# Batch 3 (F09-F12 + 3-arm mix) capture script: fixed combat scene, loadout, and tick sequence.
const GRIPS={
	"F09":[-1,"",19,"repeater",-1,""],
	"F10":[-1,"",21,"aegis",-1,""],
	"F11":[12,"rail",-1,"",-1,""],
	"F12":[-1,"",3,"thorn",-1,""],
	"mix3":[12,"rail",19,"repeater",12,"rail"]
}

func run():
	var args:=OS.get_cmdline_user_args()
	var out:="res://build/batch3_"+args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.training=1
	var log_file:=FileAccess.open(out+"/anchors.txt",FileAccess.WRITE)
	for key in GRIPS:
		equip(GRIPS[key])
		var ticks:=[-1,8,15,18,22,26,38,65]
		if "movie" in args:
			ticks.clear()
			for i in range(-9,39):ticks.append(roundi(i*100./30.))
		var hurt_fired:=false
		for tick in ticks:
			if tick==0 or (tick==8 and "movie" not in args):
				for slot in [0,1,4]:
					if room.parts[slot]<0:continue
					var ctx=room.d.root_event(slot)
					room.d.begin(slot,Circuit.NORMAL,ctx)
					room.d.perform(slot,ctx)
			while room.d.clock<tick:room.d.tick()
			# Trigger a real enemy hit at tick 22 for F10 (real ward absorption) & F12 (real thorn guard counter).
			if not hurt_fired and tick>=22 and key in ["F10","F12"]:
				hurt_fired=true
				var prev_dummy:bool=room.d.dummy
				room.d.dummy=false
				room.d.take_player_damage(12.0)
				room.d.dummy=prev_dummy
			room.time=1.+tick*.01
			room.queue_redraw()
			await RenderingServer.frame_post_draw
			for slot in [0,1,4]:
				if room.parts[slot]<0:continue
				var f:Dictionary=room.arm_frames.get(slot,{})
				if not f.get("port",Vector2.INF).is_finite():
					failures+=1
					continue
				log_file.store_line(str(key," ",tick," ",slot," ",f.anchor," ",f.mount," ",f.port," ",room.d.slot_dmg," ",f.elapsed," ",f.binding.visual))
			if root.get_texture().get_image().get_region(Rect2i(168,264,1080,420)).save_png(out+"/"+key+str(tick)+".png")!=OK:failures+=1
	log_file.close()
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.3).timeout
	print("BATCH3_CAPTURE failures=",failures)
	quit(1 if failures else 0)
