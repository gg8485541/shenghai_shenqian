extends SceneTree

# Run with Godot 4.8 --audio-driver Dummy --disable-vsync --script res://tools/vine_lance/sample_tests.gd
# The GPU pass reads the actual endpoints written during CanvasItem drawing.
var failures:=0
var checks:=0
const PATH:="res://tools/vine_lance/"

func _initialize():
	call_deferred("run")

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<12:printerr("FAIL ",msg)

func press(stage,key:int):
	var e:=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	stage._unhandled_input(e)

func seek(stage,seconds:float):
	stage.elapsed=seconds
	stage.queue_redraw()
	await RenderingServer.frame_post_draw

func test_controls(stage):
	press(stage,KEY_SPACE)
	check(stage.paused,"pause")
	press(stage,KEY_LEFT)
	check(absf(stage.elapsed-stage.duration+1./60.)<.0001,"frame wrap")
	press(stage,KEY_RIGHT)
	press(stage,KEY_S)
	press(stage,KEY_F)
	press(stage,KEY_M)
	press(stage,KEY_ENTER)
	stage._process(.03)
	check(stage.slow and stage.sfx.muted and not stage.camera_fx and is_equal_approx(stage.elapsed,.25),"slow + restart")
	press(stage,KEY_M)
	press(stage,KEY_S)
	stage.elapsed=stage.lead+stage.HIT-.02
	stage._process(.03)
	press(stage,KEY_R)
	check(not stage.sfx.motor.playing and stage.sfx.voices.all(func(v):return not v.playing),"restart stops audio")
	stage.elapsed=0.
	stage.sfx.play_history.clear()
	for i in roundi(stage.duration*60.):
		stage._process(1./60.)
	for cue in stage.cues:
		var expected:int=stage.cues.filter(func(row):return row[1]==cue[1]).size()
		check(stage.sfx.play_history.count(cue[1])==expected,"missing cue "+str(cue[1]))
	stage.sfx.stop_all()

func sample(stage,id:String):
	var h=stage.hunter
	var last:=0.
	var err:=0.
	var min_floor:=900.
	var top:=900.
	var high_angle:=INF
	var low_angle:=-INF
	for i in roundi(240.*stage.duration)+1:
		stage.elapsed=i/240.
		var t:float=stage.action_time()
		if id=="mantis":
			var pose:Dictionary=stage.solve(t)
			var ap:Dictionary=pose.main_arm
			var endpoint:Vector2=h.blade_frame(ap,pose.root)*(h.SICKLE_TIP-h.SICKLE_CENTER)
			if t>=1.74 and t<2.23:
				top=minf(top,endpoint.y)
				high_angle=minf(high_angle,ap.grip_angle)
				low_angle=maxf(low_angle,ap.grip_angle)
			min_floor=minf(min_floor,736.-endpoint.y)
			check(stage.feet(t)==stage.feet(0.),"stationary cast")
			check(absf(ap.wrist.distance_to(ap.elbow)-64.)<.001 and absf(ap.elbow.distance_to(ap.shoulder)-51.)<.001,"two-bone lengths")
			check(h.kick==0. or (h.slash==0. and h.tucked==0.),"recoil during blade swing")
			if t>=1.77 and t<=2.42:check(h.tucked==1.,"gun not stowed")
			continue
		h.clock_s=t
		h.knife_pose({"c0":Vector3.ZERO,"shoulder":Vector2.ZERO},0.,stage.idle_time(t),false)
		if id=="drill":
			check(h.phase>=last-.0001,"phase jumps backwards")
			last=h.phase
			for j in 2:
				var angle:float=h.phase-j*PI*h.split
				var pivot:Vector2=h.plane(angle,j)*Vector2(28.*h.loaded/h.SCALE_BLADE,0.)
				var expected:Vector2=Vector2(-3.+13.*h.loaded,0.)+Vector2(h.AXIAL*sin(angle),-cos(angle))*(52.+6.*j+11.*h.spread)
				err=maxf(err,pivot.distance_to(expected))
		elif id=="cleaver":
			if t>=.53 and t<=1.60:check(h.cover==1.,"blade showing during launch")
			if t>=.667 and t<=1.395:check(h.growth==1.,"bone tip not extended")
			if t<=.18 or t>=2.05:check(h.cover==0. and h.growth==0.,"blade absent at rest")
	if id=="drill":
		print("turns=",last/TAU," hinge_error_px=",err)
		check(absf(last/TAU-4.)<.00001 and err<.001 and h.loaded==0. and h.split==0. and h.spread==0.,"indexed return")
	if id=="mantis":
		print("min_floor_clearance_px=",min_floor)
		print("arc_degrees=",rad_to_deg(low_angle-high_angle)," travel_y=",736.-min_floor-top," top=",top)
		check(min_floor>18. and top>70.,"blade crosses framing limits")
		check(low_angle-high_angle>2. and 736.-min_floor-top>545.,"full sickle follow-through")
		var previous_y:=-INF
		for i in 25:
			var down:=stage.solve(1.94+i*.006) as Dictionary
			var edge:Vector2=h.blade_frame(down.main_arm,down.root)*(h.SICKLE_TIP-h.SICKLE_CENTER)
			check(edge.y>previous_y,"sickle must descend through the hit")
			previous_y=edge.y

func render_checks(stage,id:String):
	var h=stage.hunter
	await seek(stage,0.)
	var start:Vector2=h.edge if id=="mantis" else h.tip
	await seek(stage,stage.duration-1./60.)
	var end:Vector2=h.edge if id=="mantis" else h.tip
	print(id," seam_px=",start.distance_to(end))
	check(start.distance_to(end)<3.,"seam "+id)
	if id=="mantis":
		for i in 3:
			await seek(stage,h.SHOTS[i])
			var error:float=h.muzzle.distance_to(stage.shots[i].start)
			print("shot ",i+1," departure_error_px=",error)
			check(error<.05 and h.aim==1.,"muzzle registration")
		await seek(stage,stage.CUT)
		print("wave tip=",h.wave_tip)
		check(h.wave_tip.distance_to(stage.TARGET)<1. and h.edge.x<900. and h.tucked==1.,"cut misses torso")
	else:
		await seek(stage,stage.lead+stage.HIT)
		var hit:Vector2=h.tip
		await seek(stage,stage.lead+stage.HIT+stage.STOP-.001)
		check(hit.distance_to(h.tip)<.01,"hit stop "+id)
		if id!="drill":
			await seek(stage,stage.lead+stage.EXIT+stage.STOP)
			print(id," exit=",h.tip)
			check(h.tip.distance_to(stage.EXIT_POINT)<3.,"exit timing")
			await seek(stage,stage.lead+1.)
			check(h.tip.x>1490. and h.tip.x<1540.,"pierce distance")

func run():
	var gpu:=DisplayServer.get_name()!="headless"
	for id in ["preview","cleaver","drill","mantis"]:
		var stage=load(PATH+id+".tscn").instantiate()
		root.add_child(stage)
		stage.set_process(false)
		test_controls(stage)
		sample(stage,id)
		if gpu:await render_checks(stage,id)
		stage.free()
		await process_frame
	print("ARM_SAMPLES gpu=",gpu," checks=",checks," failures=",failures)
	quit(1 if failures else 0)
