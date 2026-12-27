extends SceneTree
# Exercise the shipping renderer at actual hero scale with controlled visual events.
func _init():
	call_deferred("start")

func start():
	root.size=Vector2i(1600,900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/vfx_lab"))
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.set_process_input(false)
	reef.set_process_unhandled_input(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 5
	reef.store.data.furnace_unlocked = true
	reef.store.data.dive_zone = "furnace"
	reef.trip = {
		"zone": "furnace", "phase": "fight", "room": "F",
		"hp": 100, "ward": 20, "cool": [], "charge": 72,
		"depth": 2, "path": "B", "visited": "ABDE", "side": 4,
		"log": [], "amount": 0, "points": 40, "seed": 42,
		"route": 0, "goal": -1, "stop": "", "wins": 0,
	}
	reef.fight()
	reef.d.add_ward(20.0,"china_glaze",300,0.10,false)
	reef.time=2.0
	var tag="pilot" if OS.get_cmdline_user_args().has("pilot") else "final"
	Engine.max_fps=0
	reef.parts=[15,38,4,33,7,68]
	reef.d.ids=reef.parts.duplicate()
	var report=[]
	if OS.get_cmdline_user_args().has("battle"):
		var result=await battle(reef)
		reef.queue_free()
		await process_frame
		quit(result)
		return
	for mode in 5:
		var warned=0
		var samples=[]
		var counts=[]
		reef.flash_on=mode!=3
		reef.debris_on=mode!=3
		reef.d.hot_zone_row=0
		reef.d.hot_zone_end=300 if mode>0 else 0
		reef.d.frost_rail_end=300 if mode>0 else 0
		reef.d.prism_end=300 if mode>0 else 0
		reef.d.decoy_end=300 if mode>0 else 0
		reef.d.snare={"a":0,"b":1,"end":300,"moved":false} if mode>0 else null
		reef.d.nail_end=300 if mode>0 else 0
		reef.d.nail_target=0
		reef.d.targets[0].burn=3 if mode>0 else 0
		reef.d.targets[1].stasis=3 if mode>0 else 0
		reef.d.targets[1].freeze_end=300 if mode>0 else 0
		reef.d.targets[1].blight=2 if mode>0 else 0
		var previous=0
		for frame in range(-18,120):
			var t=4.0+frame/60.0
			reef.time=t
			reef.d.clock=100+roundi(frame/0.6)
			reef.d.next_hit=reef.d.clock+(45 if mode==4 else 280)
			reef.skill_vfx.clear()
			reef.events.clear()
			reef.d.flights.clear()
			if mode>=2:
				reef.events["suture"]=t-fposmod(t,.97)
				for i in 3:
					for k in 3:
						reef.receive_vfx(["arc","burst","slash"][k],["arc","fire","blood"][k],k,i,0,{"vfx_kind":"mortar"} if k==1 else {})
						reef.skill_vfx.back().t0=t-fposmod(t+i*.07+k*.1,.36)
				for i in 8:
					var start=reef.d.clock-posmod(reef.d.clock+i*7,42)
					reef.d.flights.append([start+42,i%3,i%6,null,{"start":start,"vfx_kind":["icicle","missile","mortar","eye_beam"][i%4]}])
			reef.paused=false
			reef.queue_redraw()
			await RenderingServer.frame_post_draw
			var now=Time.get_ticks_usec()
			if frame>=0:
				samples.append((now-previous)*.001)
				counts.append(reef.frame_skills.size())
				if reef.warning_priority:warned+=1
			previous=now
		samples.sort()
		report.append({"mode":mode,"warning_frames":warned,"frames":samples.size(),"min_skills":counts.min(),"max_skills":counts.max(),"p50_ms":samples[59],"p95_ms":samples[113],"max_ms":samples.back()})
		print(report.back())
		# Restore the full opacity of the fields for the still, outside the timed section.
		if mode>0:
			reef.d.hot_zone_end=400
			reef.d.frost_rail_end=400
			reef.d.decoy_end=400
			reef.d.prism_end=400
			reef.d.nail_end=400
			reef.d.targets[1].freeze_end=400
			reef.queue_redraw()
			await RenderingServer.frame_post_draw
		var path="res://build/vfx_lab/%s_%d.png"%[tag,mode]
		if root.get_texture().get_image().save_png(path)!=OK:
			quit(1)
			return
	var out=FileAccess.open("res://build/vfx_lab/"+tag+".json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"  "))
	out.close()
	reef.queue_free()
	await process_frame
	quit()

# Advance real battle logic at a deterministic rate without triggering the end-of-room save.
func battle(reef):
	var samples=[]
	var previous=0
	var peak=0
	var warnings=0
	var film:FileAccess
	var args=OS.get_cmdline_user_args()
	if args.has("film"):
		# Only the temporary scene is affected. Preserve the player's saved preferences.
		reef.shake_on=reef.shake_on and args.has("shake")
		film=FileAccess.open(args[args.find("film")+1],FileAccess.WRITE)
		if film==null:return 1
	for frame in range(-24,360):
		if frame>=0:
			reef.time+=1.0/60
			# set_process(false) bypasses EngineRoom._process and its camera recovery.
			reef.shake=maxf(0.0,reef.shake-85.0/60.0)
			reef._advance_visuals(1.0/60)
			reef.moments.advance(1.0/60)
			for i in (1 if frame%3==0 else 2):
				if not reef.d.over():reef.step_model()
			for i in range(reef.skill_vfx.size()-1,-1,-1):
				var fx=reef.skill_vfx[i]
				if reef.time-fx.t0>fx.dur+.12:reef.skill_vfx.remove_at(i)
		# Offscreen capture may lose window focus. Never encode the pause screen.
		while true:
			reef.paused=false
			reef.queue_redraw()
			await RenderingServer.frame_post_draw
			if not reef.paused:break
		var now=Time.get_ticks_usec()
		if frame>=0:
			samples.append((now-previous)*.001)
			if film:
				if not reef.shake_on and not reef.camera.is_zero_approx():
					push_error("Unexpected camera offset on frame %d"%frame)
					film.close()
					return 1
				var img=root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				film.store_buffer(img.get_data())
			peak=maxi(peak,reef.frame_skills.size()+reef.d.flights.size())
			if reef.warning_priority:warnings+=1
		previous=now
		if reef.d.over():break
	samples.sort()
	var n=samples.size()
	if film:
		film.close()
		print("Recorded ",n," frames")
		return 0
	var stats={"frames":n,"ticks":reef.d.clock,"warning_frames":warnings,"peak_skills_and_flights":peak,"p50_ms":samples[ceili(n*.5)-1],"p95_ms":samples[ceili(n*.95)-1],"max_ms":samples.back()}
	print(stats)
	var out=FileAccess.open("res://build/vfx_lab/battle.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(stats,"  "))
	out.close()
	return root.get_texture().get_image().save_png("res://build/vfx_lab/battle.png")
