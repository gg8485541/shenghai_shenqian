extends SceneTree
# See docs/2026-12-28-AI做RPG的16个概念与项目对照.md for both capture commands.
var stage
var frame := 0
var fps := 60
var end_frame := -1
var enhanced := false

func _initialize():
	seed(8078)
	root.size = Vector2i(1600,900)
	enhanced = "--enhanced" in OS.get_cmdline_user_args()
	var path := "res://tools/warden_directed.gd" if enhanced else "res://tools/warden_fixture.gd"
	if "--stylized" in OS.get_cmdline_user_args():path="res://tools/warden_stylized.gd"
	stage = load(path).new()
	root.add_child(stage)
	call_deferred("connect_take")

func connect_take():
	stage.set_process(false)
	stage.set_process_input(false)
	stage.d.pulse.connect(trace_event)
	stage.d.combat_moment.connect(trace_moment)

func trace_event(kind,src,dst,value,label):
	if kind in ["windup","interrupt","limb_break","blast","damage","hit","kill","guard","wound"]:
		print("EVENT ",frame," tick ",stage.d.clock," ",kind," ",value," ",label," hp ",stage.d.targets[0].hp," shell ",stage.d.targets[0].shell)

func trace_moment(kind,idx,part):
	print("CUE ",frame," tick ",stage.d.clock," ",kind," part ",part)
	if kind=="reversal":end_frame=frame+int(1.68*fps)

func _process(_delta):
	if stage.d==null:return false
	frame+=1
	stage.take_frame(frame,1.0/fps)
	if frame%60==0:print("TIME ",frame," tick ",stage.d.clock," cd ",stage.d.cd," wind ",stage.d.targets[0].windup," next ",stage.d.next_hit)
	if end_frame>0 and frame>=end_frame:
		print("DONE ",frame," ",stage.d.clock," ",stage.d.torn," ",stage.d.hp)
		quit()
	if frame>660:
		printerr("Missing reversal")
		quit(1)
	return false
