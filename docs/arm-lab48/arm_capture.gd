extends SceneTree
var scene
var folder:="res://build/lab/"
var max_err:=0.0
var max_sync_error:=0.0
func _initialize():
	call_deferred("run")
func snap(key:String):
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	if frame.save_jpg(folder+key+".jpg",.97)!=OK:
		push_error("Cannot save "+key)
		quit(1)
		return
	var ap:Dictionary=scene.arm.last
	var u:float=ap.shoulder.distance_to(ap.elbow)
	var v:float=ap.elbow.distance_to(ap.wrist)
	max_err=maxf(max_err,maxf(absf(u-51),absf(v-64)))
	if scene.spec==2:
		var measured:Vector2=ap.grip+((scene.arm.points.far_wrist-scene.arm.points.grip)*scene.arm.S).rotated(ap.fist_angle)
		max_err=maxf(max_err,measured.distance_to(ap.wrist))
	if scene.sync_knife:
		for joint in ["shoulder","elbow","wrist","grip"]:
			max_sync_error=maxf(max_sync_error,scene.left_arm[joint].distance_to(ap[joint]))
func run():
	root.size=Vector2i(1600,900)
	scene=load("res://arm_lab.tscn").instantiate()
	root.add_child(scene)
	scene.capture=true
	await process_frame
	var video:="video" in OS.get_cmdline_user_args()
	var v=Engine.get_version_info()
	folder+="%d%d/" % [v.major,v.minor]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene.clock_time=.7
	for i in 5:
		scene.spec=i
		scene.close=false
		await snap("sample"+str(i))
		scene.close=true
		await snap("near"+str(i))
	scene.close=false
	scene.spec=2
	scene.arm.same_angles=true
	scene.bones=true
	await snap("bones")
	scene.bones=false
	scene.arm.same_angles=false
	scene.close=true
	scene.sync_knife=true
	for t in [-1.,.0432,.144,.346]:
		scene.age=t
		await snap("sync"+str(roundi(1000*t)))
	scene.sync_knife=false
	scene.age=-1.
	if video:
		var n:=0
		# Form, close-up, joint overlay, frame count, locked skeleton, motion rate.
		for shot in [[2,0,0,75,0,1.0],[0,1,0,72,0,.42],[1,1,1,72,0,.42],[2,1,0,105,1,.4],[3,0,0,84,0,.6],[4,0,0,84,0,.6],[2,0,0,72,0,1.0]]:
			scene.spec=shot[0]
			scene.close=bool(shot[1])
			scene.bones=bool(shot[2])
			scene.sync_knife=bool(shot[4])
			for i in shot[3]:
				scene.clock_time=n/30.
				scene.age=(i-24)/30.*shot[5]
				scene.arm.same_angles=false
				await snap("f%04d"%n)
				n+=1
	print("max length / grip error: ",max_err)
	print("max locked skeleton difference: ",max_sync_error)
	quit(1 if maxf(max_err,max_sync_error)>.001 else 0)
