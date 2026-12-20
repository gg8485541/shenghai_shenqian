extends SceneTree
var failures=0
func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _init():
	run.call_deferred()

func run():
	var m=load("res://menu.tscn").instantiate()
	var file="user://menu_test_"+str(Time.get_ticks_usec())+".json"
	m.path=file
	m.prefs=m.Preferences.new(file+".cfg")
	root.add_child(m)
	check(m.bg!=null and m.selected==1 and not m.enabled(0),"no save")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/menu-preview.png")
	check(m.create_slot(),"create")
	m.read_slot()
	check(m.resume_scene=="arena","first battle")
	var lab=m.Lab.new(file,true)
	lab.record_boss(true,0)
	m.read_slot()
	check(m.resume_scene=="lab" and m.enabled(2),"lab unlocked")
	m.selected=1
	m.activate()
	check(m.page=="confirm" and m.selected==0,"confirm")
	m.activate()
	check(m.page=="main" and m.resume_scene=="lab","cancel")
	check(m.create_slot(),"reset")
	var dir=DirAccess.open("user://")
	var backed=false
	for name in dir.get_files():
		if name.begins_with(file.get_file()+".") and name.ends_with(".bak"):
			var prev=m.Lab.new("user://"+name,true)
			prev.load_save()
			backed=prev.data.boss_wins==1
			dir.remove(name)
	lab.load_save()
	check(backed and lab.data.boss_wins==0,"backup")
	m.read_slot()
	m.selected=4
	m.activate()
	m.activate(-1)
	m.selected=2
	m.activate()
	var prefs=m.Preferences.new(file+".cfg")
	check(prefs.volume==70 and not prefs.shake,"preferences")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/settings-preview.png")
	dir.remove(file.get_file())
	dir.remove(file.get_file()+".cfg")
	current_scene=m
	m.back()
	check(m.rows()[2]=="自由试穿","trial before first fight")
	m.selected=2
	m.activate()
	await process_frame
	await process_frame
	check(current_scene.fitting_only and not current_scene.lab.persistent,"preview isolated")
	current_scene.run_action("done")
	await process_frame
	await process_frame
	m=current_scene
	check(m.scene_file_path=="res://menu.tscn","return from preview")
	m.selected=3
	m.activate()
	await process_frame
	await process_frame
	check(current_scene.practice_session and current_scene.training==1,"practice")
	current_scene.run_action("home")
	await process_frame
	await process_frame
	check(current_scene.scene_file_path=="res://menu.tscn","back from practice")
	current_scene.go("arena")
	await process_frame
	await process_frame
	current_scene.command("home")
	await process_frame
	await process_frame
	check(current_scene.scene_file_path=="res://menu.tscn","back from arena")
	current_scene.go("lab")
	await process_frame
	await process_frame
	current_scene.run_action("home")
	await process_frame
	await process_frame
	check(current_scene.scene_file_path=="res://menu.tscn","back from lab")
	print("menu failures: ",failures)
	quit(failures)
