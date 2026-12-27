extends SceneTree
# Developer-only stage. Capture the same render code at fixed simulation times.
const Stage = preload("res://tools/vfx_lab/stage.gd")
const PEAKS = [0.79, 1.04, 1.02, 1.32, 1.29, 1.17]
const FPS = 60

func _init():
	call_deferred("start")

func start():
	var args = OS.get_cmdline_user_args()
	root.size = Vector2i(1280,720)
	root.title = "圣骸深潜 · 熔炉试验场"
	var stage = Stage.new()
	root.add_child(stage)
	if not args.has("capture") and not args.has("stills"):
		return
	stage.set_process(false)
	stage.recording = true
	stage.clean = args.has("clean")
	var out = "res://build/vfx_lab/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var stream: FileAccess
	if args.has("capture"):
		stream = FileAccess.open(args[args.find("capture")+1],FileAccess.WRITE)
		if stream == null:
			quit(1)
			return
	for index in PEAKS.size():
		stage.demo = index
		var count = roundi(Stage.DURATION * FPS) if stream else 1
		for frame in count:
			stage.clock = float(frame)/FPS if stream else PEAKS[index]
			stage.queue_redraw()
			await RenderingServer.frame_post_draw
			var img = root.get_texture().get_image()
			if stream:
				img.convert(Image.FORMAT_RGB8)
				stream.store_buffer(img.get_data())
			else:
				print(index, " anchors ", stage.actor.joints)
				if img.save_png(out+"sample_%d.png"%(index+1)) != OK:
					quit(1)
					return
		print("Finished ",index+1," / 6")
	if stream:
		stream.close()
	quit()
