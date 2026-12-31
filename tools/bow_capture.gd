extends "res://tools/fusion_capture.gd"
# Fixed-tick ranged comparison. Change only the tag between recordings.
const GRIPS={
	"mark":[10,"markbow",-1,"",-1,""],
	"fang":[-1,"",22,"viper",-1,""],
	"crow":[17,"volley",-1,"",-1,""],
	"blood":[-1,"",22,"leech",-1,""],
	"wing":[10,"evo_bonewing_bow",-1,"",-1,""],
	"rail":[38,"evo_rail_crossbow",-1,"",-1,""],
	"mixed":[10,"evo_bonewing_bow",22,"viper",38,"volley"]
}

# Optional full-width take. Only the HUD is hidden so it cannot cover the rear dummy.
class CleanRoom extends "res://engine_room.gd":
	func heads_up():
		pass

func run():
	var args:=OS.get_cmdline_user_args()
	var tag:=args[0] if args.size()>0 else "after"
	var out:="res://build/bow_"+tag
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=CleanRoom.new() if "wide" in args else load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.dev_enabled=false
	room.training=1
	var log_file:=FileAccess.open(out+"/anchors.txt",FileAccess.WRITE)
	var cases:=GRIPS.duplicate()
	if "raven" in args:cases={"solo":GRIPS.crow,"crow":GRIPS.crow,"mixed":GRIPS.mixed}
	for key in cases:
		if "wide" in args and "raven" not in args and key not in ["crow","mixed"]:continue
		room.training=3 if key in ["crow","mixed"] else 1
		equip(cases[key])
		var ticks:=[-1,8,15,19,26,35,44]
		if "movie" in args:
			ticks.clear()
			for i in range(-5,28):ticks.append(roundi(i*100./30.))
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
				log_file.store_line(str(key," ",tick," ",slot," ",f.anchor," ",f.mount," ",f.port," ",f.get("role","")," ",f.get("force_style","")," ",room.d.slot_dmg," ",room.d.cd," ",room.d.weapon_ready))
			if root.get_texture().get_image().get_region(Rect2i(136,164,1440,520)).save_png(out+"/"+key+str(tick)+".png")!=OK:failures+=1
	log_file.close()
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.3).timeout
	print("RANGED_CAPTURE failures=",failures)
	quit(1 if failures else 0)
