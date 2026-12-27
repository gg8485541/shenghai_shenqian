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
	for k in 4:
		reef.skill_vfx.clear()
		reef.d.flights.clear()
		reef.events.clear()
		reef.parts=[15,38,4,6,7,8]
		reef.d.ids=reef.parts.duplicate()
		reef.flash_on=k!=3
		reef.debris_on=k!=3
		reef.events["guard"]=1.87
		if k==1:
			reef.parts[0]=16
			reef.receive_vfx("burst","fire",0,0,0,{"vfx_kind":"mortar","scale":.78})
			reef.events["use6"]=1.89
		elif k==2:
			reef.receive_vfx("wave","frost",0,0,0,{})
			reef.receive_vfx("tendril","blood",1,1,0,{})
			reef.receive_vfx("summon","blight",2,0,0,{})
			reef.receive_vfx("slash","blood",0,1,0,{})
		else:
			reef.events["suture"]=1.68
			reef.receive_vfx("arc","arc",0,0,0,{})
			reef.receive_vfx("arc","arc",0,1,0,{"from_enemy":0,"scale":.78})
			reef.d.flights.append([reef.d.clock+4,1,3,null,{"start":reef.d.clock-19,"vfx_kind":"eye_beam"}])
		for fx in reef.skill_vfx:
			fx.t0=1.96 if k==1 else 1.9
		for tick in 5:
			reef.queue_redraw()
			await process_frame
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		if image.save_png("res://build/vfx_lab/combat_%d.png"%(k+1))!=OK:
			quit(1)
			return
		print("combat pass ",k+1," events ",reef.frame_skills.size())
	reef.queue_free()
	await process_frame
	quit()
