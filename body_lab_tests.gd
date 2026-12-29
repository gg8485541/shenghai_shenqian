extends SceneTree
const Body=preload("res://body_rig.gd")
const OUT="res://build/body-v1/"
var lab
var checks:=0
var failures:=0

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<10:printerr("FAIL ",label)

func _initialize():
	call_deferred("run")

func snap(tag:String):
	lab.queue_redraw()
	await RenderingServer.frame_post_draw
	check(lab.poses.size()==(1 if lab.fitting or lab.solo else 3),"actor count")
	for pose in lab.poses:
		var a:Dictionary=pose.arm
		check(absf(a.shoulder.distance_to(a.elbow)-51.)<.001,"upper")
		check(absf(a.elbow.distance_to(a.wrist)-64.)<.001,"forearm")
		check(pose.grip.distance_to(pose.root*a.grip)<.001,"world grip")
		check(absf(pose.near[1].distance_to(pose.near[2])-64.)<.001,"near forearm")
		check(pose.legs.size()==(2 if pose.parts[5]<0 else 0),"human legs only")
		check(pose.human_head==(pose.parts[3]!=52),"face visibility")
		if pose.parts[1]>=0:
			check(pose.near.size()==3,"off-hand replacement hides fingers")
			# The saw shield reports its hub (3 units past the unguarded wrist).
			var offset:=Vector2(3,0) if pose.parts[1]==2 else Vector2.ZERO
			check(pose.off.distance_to(pose.root*(pose.near[2]+offset))<.001,"off-arm mount "+tag)
		else:check(pose.near.size()==4,"restore open hand")
		if pose.parts==lab.EMPTY:
			check(pose.legs==lab.poses[0].legs,"same gait")
			check(pose.body==lab.poses[0].body,"same torso")
	check(root.get_texture().get_image().save_jpg(OUT+tag+".jpg",.97)==OK,"screenshot")

func click(box:Rect2):
	var event:=InputEventMouseButton.new()
	event.pressed=true
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=box.get_center()
	lab._unhandled_input(event)

func compare_grafts(gpu:bool,expected:bool):
	var original:Array=lab.parts.duplicate()
	var time:float=lab.age
	var crop:=Rect2i(0,90,900,670)
	var before:Image
	var joints:Array
	if gpu:
		await RenderingServer.frame_post_draw
		before=root.get_texture().get_image().get_region(crop)
		joints=lab.poses.duplicate(true)
	click(lab.GRAFT_BUTTON)
	check(not lab.grafts and lab.paused and lab.age==time,"toggle without attacking")
	if gpu:
		await RenderingServer.frame_post_draw
		var after:=root.get_texture().get_image().get_region(crop)
		check((before.get_data()!=after.get_data())==expected,"visible graft change "+str(original))
		check(joints==lab.poses,"same body, arm and world anchors")
	lab.command(KEY_J)
	check(lab.grafts and lab.parts==original and lab.paused,"keyboard restores detail only")

func fit_checks(gpu:bool):
	lab.solo=false
	lab.command(KEY_TAB)
	check(lab.fitting,"open fitting")
	check(lab.grafts and lab.rig.graft.ring!=null and lab.rig.graft.wound!=null and lab.rig.graft.hinge!=null,"graft textures and default")
	lab.command(KEY_SPACE)
	for row in lab.SLOTS.size():
		var slot:int=lab.SLOTS[row]
		for col in [1,2,3,0]:
			var id:int=lab.OPTIONS[slot][col]
			var expected:Array=lab.parts.duplicate()
			expected[slot]=id
			click(lab.piece_box(row,col))
			check(lab.parts==expected and lab.age<0,"only selected slot changes")
			if id>=0:
				check(lab.Registry.DEFINITIONS[id].slot==slot and lab.diver.has_piece(id),"valid organ %d"%id)
				await compare_grafts(gpu,true)
	for i in 4:
		click(lab.preset_box(i))
		check(lab.parts==lab.PRESETS[i][2] and lab.hand==lab.PRESETS[i][1],"preset")
		await compare_grafts(gpu,i>0)
		if gpu:
			await snap("fit%d"%i)
			lab.age=.144
			lab.walk=1.
			lab.phase=1.7
			lab.mirrored=true
			await snap("fit_motion%d"%i)
			await compare_grafts(gpu,i>0)
			lab.age=-1.
			lab.walk=0.
			lab.mirrored=false
	lab.command(KEY_F1)
	lab.command(KEY_C)
	for key in [KEY_1,KEY_2,KEY_3,KEY_4]:
		lab.command(key)
		await compare_grafts(gpu,key in [KEY_3,KEY_4])
	lab.command(KEY_SPACE)
	lab.command(KEY_F3)
	click(lab.piece_box(0,0))
	click(lab.piece_box(1,2))
	click(lab.piece_box(2,3))
	click(lab.piece_box(3,2))
	click(lab.piece_box(4,3))
	check(lab.parts==[-1,22,5,-1,27,67],"mixed loadout")
	if gpu:
		await snap("hybrid")
		click(lab.piece_box(0,2))
		lab.command(KEY_C)
		await snap("ear_crown")
	click(lab.FIT_BUTTON)
	check(not lab.fitting,"close fitting")
	if gpu:
		await snap("compare_mix")
		check(lab.poses[0].parts==lab.EMPTY and lab.poses[1].parts==lab.EMPTY,"reference figures stay human")
	lab.command(KEY_F1)
	check(lab.parts==lab.EMPTY and lab.coat and lab.hand==1,"restore hunter")
	lab.command(KEY_TAB)
	if gpu:await snap("restore")

func install_checks(gpu:bool):
	var anim=lab.install
	lab.load_preset(1)
	check(anim.running and anim.progress[1]<anim.progress[2],"chest before arm")
	anim.advance(.35)
	var chest:float=anim.progress[2]
	click(lab.piece_box(3,1))
	check(anim.progress[1]==0. and anim.metal[1] and anim.progress[2]==chest,"interrupt only arm")
	click(lab.piece_box(3,0))
	check(anim.progress[1]==1. and anim.progress[2]==chest,"remove mid-install")
	lab.command(KEY_SPACE)
	var frozen:Array=anim.progress.duplicate()
	lab.capture=false
	lab._process(.33)
	lab.capture=true
	check(anim.progress==frozen,"pause freezes installation")
	lab.command(KEY_M)
	check(anim.progress==frozen,"mirror preserves timing")
	click(lab.REPLAY_BUTTON)
	check(anim.progress[2]==0. and not lab.paused and lab.age<0.,"replay button")
	lab.command(KEY_J)
	lab.load_preset(2)
	check(not anim.running,"J off instant fitting")
	lab.command(KEY_R)
	check(lab.grafts and anim.running and not lab.paused,"R enables detail and replays")
	anim.advance(3.)
	check(not anim.running and anim.progress.min()==1.,"large timestep finishes")
	lab.command(KEY_M)
	if gpu:
		for i in [1,2,3]:
			lab.load_preset(i)
			lab.mirrored=i==3
			lab.walk=1. if i==3 else 0.
			lab.age=.144 if i==3 else -1.
			anim.advance(2.)
			await snap("settled%d"%i)
			var before:Array=lab.poses.duplicate(true)
			var rect:=Rect2i(0,90,900,670)
			var still:=root.get_texture().get_image().get_region(rect).get_data()
			lab.command(KEY_R)
			for dt in [0.,.38,.25,.27,1.]:
				anim.advance(dt)
				await snap("install%d_%d"%[i,roundi(dt*1000)])
				check(before==lab.poses,"transient art preserves solved joints")
				var pixels:=root.get_texture().get_image().get_region(rect).get_data()
				check((still!=pixels)==anim.running,"visible motion then exact settled pixels")
	lab.command(KEY_F1)
	check(not anim.running,"hunter clears all slot clocks")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size=Vector2i(1600,900)
	var menu=load("res://menu.tscn").instantiate()
	menu.path="user://body_test_%d.json"%Time.get_ticks_usec()
	menu.prefs=menu.Preferences.new(menu.path+".cfg")
	root.add_child(menu)
	current_scene=menu
	await process_frame
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_F9
	menu._input(key)
	menu.selected=4
	check(menu.rows()[4]=="猎人 · 标准人体 V1","dev menu")
	var gpu:=DisplayServer.get_name()!="headless"
	if gpu:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(OUT+"menu.jpg",.94)
	menu.activate()
	await process_frame
	await process_frame
	lab=current_scene
	check(lab!=null and lab.scene_file_path=="res://body_lab.tscn","open")
	if failures>0:quit(1);return
	lab.capture=true
	lab.seconds=.7
	# The weapon arm shows the palm when empty, even when the whole pose flips.
	for outer in [false,true]:
		lab.rig.coat=outer
		var near_id:int=lab.rig.open_hand_piece(true)
		var far_id:int=lab.rig.open_hand_piece(false)
		check(near_id==(3 if outer else 2),"near hand keeps dorsal art")
		check(far_id==(Body.GLOVE_PALM if outer else Body.BARE_PALM),"far hand uses palm")
		check(lab.rig.textures.has(far_id) and lab.rig.textures[far_id]!=lab.rig.textures[near_id],"separate palm texture")
	var max_leg_err:=0.
	var max_slip:=0.
	for j in 2:
		var prev:Vector2
		for i in 121:
			var f:=i/120.
			var pose={"body":Transform2D(.074,Vector2(3*cos(f*TAU),-184-absf(sin(f*TAU))*6)),"walk":1.,"wp":(f-.5*j)*TAU}
			var chain:=Body.leg_pose(pose,j==1)
			max_leg_err=maxf(max_leg_err,absf(chain[0].distance_to(chain[1])-Body.LEG_LEN))
			if i>0 and f<=.56:max_slip=maxf(max_slip,(chain[3]-prev+Vector2(78./.56/120.,0.)).length())
			prev=chain[3]
	check(max_slip<.001,"ground speed")
	check(max_leg_err<.001,"leg lengths")
	if gpu:
		await snap("lineup")
		lab.command(KEY_G)
		await snap("bones")
		lab.command(KEY_G)
		lab.walk=1.
		for i in 8:
			lab.phase=i*TAU/8.
			await snap("step"+str(i))
		lab.walk=0.
		lab.command(KEY_4)
		lab.install.advance(2.)
		lab.age=.144
		await snap("reach")
		lab.command(KEY_Z)
		for item in 4:
			lab.command(KEY_1+item)
			lab.install.advance(2.)
			for t in [-1.,.043,.144,.34]:
				lab.age=t
				await snap("item%d_%d"%[item,roundi(t*1000)])
		lab.command(KEY_M)
		lab.command(KEY_C)
		lab.command(KEY_G)
		await snap("mirror")
		lab.command(KEY_G)
		lab.command(KEY_1)
		lab.age=-1.
		await snap("mirror_bare")
		lab.command(KEY_C)
		await snap("mirror_glove")
		lab.command(KEY_M)
		lab.command(KEY_C)
		await snap("bare")
		lab.command(KEY_C)
		lab.command(KEY_2)
		await snap("reequip")
	await fit_checks(gpu)
	await install_checks(gpu)
	lab.command(KEY_ESCAPE)
	await process_frame
	await process_frame
	check(current_scene.scene_file_path=="res://menu.tscn","return")
	print("body_lab ",checks," checks, failures ",failures,", leg error ",max_leg_err,", slip ",max_slip)
	quit(failures)
