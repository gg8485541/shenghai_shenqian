extends SceneTree
const Lab=preload("res://lab_data.gd")
const Sim=preload("res://circuit.gd")
var failures=0
var checks=0

func check(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func _init():
	run.call_deferred()

func frame(scene,label):
	scene.queue_redraw()
	if DisplayServer.get_name()=="headless":
		await process_frame
		await process_frame
	else:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/rig-"+label+"-preview.png")==OK,"capture "+label)
	check(scene.diver.sheets.size()==3 and scene.diver.joints.all(func(p):return p.is_finite() and p!=Vector2.ZERO),"draw "+label)
	var keys=scene.buttons.keys()
	for i in keys.size():
		for j in i:
			if scene.buttons[keys[i]].intersects(scene.buttons[keys[j]]):
				check(false,[label,keys[i],keys[j]])

func run():
	var lab=load("res://lab.tscn").instantiate()
	set_meta("fitting_only",true)
	root.add_child(lab)
	lab.set_process(false)
	lab.sound.muted=true
	check(not lab.lab.persistent and lab.tab=="try","read-only fitting room")
	lab.run_action("equip")
	lab.run_action("tab_bag")
	check(lab.tab=="try","no inventory access")
	lab.run_action("fit_blood")
	await frame(lab,"brood")
	check(lab.shown_parts==Sim.BROOD,"brood")
	lab.run_action("fit_fire")
	await frame(lab,"fire")
	check(lab.shown_parts==Sim.FIRE,"fire")
	lab.run_action("fit_reset")
	check(lab.display_parts()==Lab.STARTER,"reset")
	lab.queue_free()
	await process_frame
	lab=load("res://lab.tscn").instantiate()
	root.add_child(lab)
	lab.set_process(false)
	lab.sound.muted=true
	lab.mouse=Vector2(1550,390)
	lab.lab.record_boss(true,0)
	lab.lab.claim_gift("pierce_burn_3")
	lab.pick=1
	var snapshot=lab.lab.data.duplicate(true)
	lab.run_action("try")
	for slot in 6:
		for part in lab.FIT_OPTIONS[slot]:
			lab.run_action("fit_%d_%d"%[slot,part])
			check(lab.display_parts()[slot]==part,"swap "+str(part))
	await frame(lab,"base")
	lab.run_action("done")
	check(lab.tab=="bag" and snapshot==lab.lab.data,"no trial writes")
	var shield=lab.lab.add_organ(2)
	lab.pick=shield
	lab.mouse=Vector2(1200,690)
	check(lab.display_parts()[1]==2 and lab.lab.slot_uid(1,1)<0,"hover does not equip")
	lab.mouse=Vector2(1330,434)
	lab.run_action("equip")
	check(lab.display_parts()[1]==2,"equip")
	await frame(lab,"equipped")
	lab.run_action("unequip1")
	check(lab.display_parts()[1]==-1,"remove")
	lab.run_action("preset0")
	check(lab.display_parts()==Lab.STARTER,"original")
	lab.run_action("preset1")
	lab.mouse=Vector2(495,820)
	check(lab.display_parts()==lab.lab.circuit_parts(),"exact launch preview")
	var room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.sound.muted=true
	room.use_loadout(lab.lab)
	room.reset()
	check(room.parts==lab.display_parts() and room.d.effects[0].branch=="pierce_burn_3","same rig loadout")
	lab.queue_free()
	await process_frame
	for build in ["fire","blood"]:
		room.run_action(build)
		for tick in ([20,409,469] if build=="fire" else [20,201,413]):
			while room.d.clock<tick:
				room.time+=.01
				room.step_model()
			await frame(room,build+str(tick))
	room.queue_free()
	await process_frame
	print("Rig checks: ",checks," failures: ",failures)
	quit(failures)
