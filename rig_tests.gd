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

func _rig_of(scene):
	var r = scene.get("hero_rig")
	if r != null:
		return r
	return scene.get("combat_rig")

func frame(scene,label):
	scene.queue_redraw()
	if DisplayServer.get_name()=="headless":
		await process_frame
		await process_frame
	else:
		await RenderingServer.frame_post_draw
		check(scene.diver.sheets.size()==3 and scene.diver.joints.all(func(p):return p.is_finite() and p!=Vector2.ZERO),"first_frame "+label)
		var rig=_rig_of(scene)
		if rig!=null:
			for _wait in 4:
				if rig.is_joints_ready():
					break
				await RenderingServer.frame_post_draw
			check(rig.is_joints_ready(),"rig_ready "+label)
			var predicted:Array[Vector2]=rig.compute_world_joints(rig._sync_world_feet)
			var max_err:=0.0
			if predicted.size()>=6:
				for s in 6:
					max_err=maxf(max_err,predicted[s].distance_to(scene.diver.joints[s]))
			else:
				max_err=999.0
			check(max_err<0.1,"parity "+label+" err=%.4f"%max_err)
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
	room.use_loadout(lab.lab)
	room.reset()
	check(room.parts==lab.display_parts() and room.d.effects[0].branch=="pierce_burn_3","same rig loadout")
	# 首次切换体架与槽位连线验证（在加入 room 之前渲染 lab 画面，并关闭落盘以免写用户存档）
	lab.lab.persistent=false
	lab.lab.data["unlocked_skeletons"]=["humanoid","crawler","hover"]
	lab.run_action("skel_crawler")
	lab.mouse=Vector2(105,375)
	await frame(lab,"switch_crawler")
	var crawler_joints=lab.diver.joints.duplicate()
	check(crawler_joints.all(func(p):return p.x>=150.0 and p.x<=650.0 and p.y>=120.0 and p.y<=680.0),"crawler joints in bench")
	lab.run_action("skel_hover")
	lab.mouse=Vector2(650,375)
	await frame(lab,"switch_hover")
	var hover_joints=lab.diver.joints.duplicate()
	check(hover_joints.all(func(p):return p.x>=150.0 and p.x<=650.0 and p.y>=120.0 and p.y<=680.0),"hover joints in bench")
	check(hover_joints[2].y<crawler_joints[2].y-30.0,"hover lift applied on first switch")
	lab.queue_free()
	await process_frame
	root.add_child(room)
	room.set_process(false)
	room.sound.muted=true
	# 战斗场景首帧挂点与特效起点验证
	await frame(room,"room_first")
	check(room.diver.joints[0].x>=120.0 and room.diver.joints[0].x<=650.0 and room.diver.joints[0].y>=220.0 and room.diver.joints[0].y<=720.0,"room first weapon joint")
	check(room.diver.joints[1].x>=120.0 and room.diver.joints[1].x<=650.0 and room.diver.joints[1].y>=220.0 and room.diver.joints[1].y<=720.0,"room first guard joint")
	check(room.diver.joints[3].x>=120.0 and room.diver.joints[3].x<=650.0 and room.diver.joints[3].y>=220.0 and room.diver.joints[3].y<=720.0,"room first aim joint")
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
