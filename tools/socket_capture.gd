extends "res://tools/fusion_capture.gd"
# Same combat scene, loadout and tick sequence for comparing the grip, pivot and port.
const GRIPS={
	"maw":[10,"evo_flesh_maw",-1,"",-1,""],
	"gun":[10,"evo_jellyfish",-1,"",-1,""],
	"red":[-1,"",3,"evo_flesh_maw",-1,""],
	"blue":[-1,"",19,"gun",-1,""],
	"acid":[14,"evo_jellyfish",-1,"",-1,""],
	"bio":[1,"scythe",-1,"",-1,""],
	"clamp":[-1,"",22,"evo_rail_crossbow",-1,""],
	"grip":[38,"gun",-1,"",-1,""],
	"back":[-1,"",2,"aegis",10,"gun"]
}

func run():
	var args:=OS.get_cmdline_user_args()
	var out:="res://build/socket_"+("clear" if "clear" in args else ("before" if "before" in args else "after"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.training=1
	var log_file:=FileAccess.open(out+"/anchors.txt",FileAccess.WRITE)
	for key in GRIPS:
		equip(GRIPS[key])
		var ticks:=[-1,0,11,22,48,83]
		if "movie" in args and key in ["maw","red","acid"]:
			ticks=[-1,11,22,48,83]
			for i in 28:ticks.append(roundi(i*100./30.))
			ticks.sort()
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
				log_file.store_line(str(key," ",tick," ",slot," ",f.anchor," ",f.mount," ",f.port," ",room.d.slot_dmg))
			if root.get_texture().get_image().save_png(out+"/"+key+str(tick)+".png")!=OK:failures+=1
	log_file.close()
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.3).timeout
	print("SOCKET_CAPTURE failures=",failures)
	quit(1 if failures else 0)
