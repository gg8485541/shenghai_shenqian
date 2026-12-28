# godot_console --audio-driver Dummy --script tools/diver_v3/preview.gd [-- --frames]
extends SceneTree
const OUT := "res://build/diver-review/v3frames/"
class Stage extends "res://ink.gd":
	var rig=preload("res://tools/diver_v3/layered_diver.gd").new()
	var backgrounds: Array[Texture2D]=[]
	var seconds:=0.0
	var playing:=false
	var mirror:=false
	var aim:=0.0
	func load_assets()->bool:
		if not rig.load_delivery():return false
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for key in ["far","mid","front"]:
			var image:=Image.new()
			if image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/bell/depth/"+key+".png"))!=OK: return false
			image.generate_mipmaps()
			backgrounds.append(ImageTexture.create_from_image(image))
		return true
	func _draw():
		var pan:=sin(seconds*PI)*.5+aim
		draw_texture_rect(backgrounds[0],Rect2(-35-22*pan,-16,1670,930),false,Color("9eb3b9"))
		draw_texture_rect(backgrounds[1],Rect2(-15-10*pan,-6,1630,912),false,Color("b2c2c7"))
		draw_texture_rect(backgrounds[2],Rect2(0,0,1600,900),false,Color("afbcbd"))
		rect(0,0,1600,900,Color(.018,.075,.083,.22))
		glow(Vector2(669,380),525,Color(.27,.60,.64,.18),.94)
		for i in 38:
			var pos:=Vector2(fposmod(i*673+44*sin(seconds*.52+i),1600),900-fposmod(i*137+seconds*(7+i%12),900))
			disk(pos,1+i%4*.42,Color(1,.88,.57,.20+.115*sin(i+seconds)))
		# Separate close-up for the unarmed test, without sliding the feet in stance.
		if seconds>=9.6:
			rig.show_pose(self,seconds,Vector2(810,1180),2.18,aim,mirror)
		else:
			rig.show_pose(self,seconds,Vector2(937.5 if mirror else 662.5,728.75),1.30,aim,mirror)
	func _process(delta):
		if playing:
			seconds=fposmod(seconds+delta,12)
			aim=lerpf(aim,clampf((get_local_mouse_position().x-800)/800,-1,1),minf(delta*6,1))
			queue_redraw()
	func _unhandled_key_input(ev):
		if not ev.is_pressed():return
		match ev.keycode:
			KEY_ESCAPE:get_tree().quit()
			KEY_SPACE:playing=not playing
			KEY_M:mirror=not mirror
			KEY_LEFT,KEY_RIGHT:
				playing=false
				seconds=fposmod(seconds+(-1.0 if ev.keycode==KEY_LEFT else 1.0)/30,12)
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:seconds=[0,2,3.4,5,6.2,9.6][ev.keycode-KEY_1]
		queue_redraw()

func _init():
	call_deferred("run")

func run():
	var stage:=Stage.new()
	var opts:=OS.get_cmdline_user_args()
	root.size=Vector2i(1600,900)
	if not stage.load_assets():
		printerr("Missing or invalid delivery")
		stage.free()
		quit(1)
		return
	root.add_child(stage)
	if "--frames" not in opts and "--check" not in opts:
		stage.playing=true
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var frames=range(360) if "--frames" in opts else [0,65,70,116,153,216,250,311,322]
	for f in frames:
		stage.seconds=f/30.0
		stage.queue_redraw()
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		if image.save_jpg(OUT+"%04d.jpg"%f,.975)!=OK:
			quit(1)
			return
	print("frames=",frames.size()," layers=",stage.rig.drawn.size()," anchor_error=",stage.rig.max_seam)
	quit(0 if stage.rig.drawn.size()==11 and stage.rig.max_seam<.01 else 1)
