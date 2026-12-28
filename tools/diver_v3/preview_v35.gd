# godot_console --audio-driver Dummy --script tools/diver_v3/preview_v35.gd [-- --check | --frames]
extends SceneTree
const OUT := "res://build/diver-review/v35frames/"

class BgStage extends "res://ink.gd":
	var backgrounds: Array[Texture2D] = []
	var seconds := 0.0
	var aim := 0.0

	func load_assets() -> bool:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		light_mask = 1
		for key in ["far", "mid", "front"]:
			var image := Image.new()
			if image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/bell/depth/" + key + ".png")) != OK:
				return false
			image.generate_mipmaps()
			backgrounds.append(ImageTexture.create_from_image(image))
		return true

	func _draw():
		var pan := sin(seconds * PI) * 0.5 + aim
		draw_texture_rect(backgrounds[0], Rect2(-35 - 22 * pan, -16, 1670, 930), false, Color("93aab2"))
		draw_texture_rect(backgrounds[1], Rect2(-15 - 10 * pan, -6, 1630, 912), false, Color("a6b9c0"))
		draw_texture_rect(backgrounds[2], Rect2(0, 0, 1600, 900), false, Color("a4b4b8"))
		# Slightly richer cool-teal depth veil to separate warm copper diver from gothic workshop
		rect(0, 0, 1600, 900, Color(0.071, 0.137, 0.169, 0.28))
		glow(Vector2(669, 380), 540, Color(0.24, 0.56, 0.62, 0.17), 0.94)
		for i in 38:
			var pos := Vector2(fposmod(i * 673 + 44 * sin(seconds * 0.52 + i), 1600), 900 - fposmod(i * 137 + seconds * (7 + i % 12), 900))
			disk(pos, 1 + i % 4 * 0.42, Color(1, 0.88, 0.57, 0.20 + 0.115 * sin(i + seconds)))

class DiverStage extends "res://ink.gd":
	var rig = preload("res://tools/diver_v3/layered_diver_v35.gd").new()

	func load_assets() -> bool:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		light_mask = 3
		return rig.load_delivery()

	func _draw():
		rig.draw_prepared(self)

class Controller extends Node2D:
	var bg: BgStage
	var diver_stage: DiverStage
	var core_light: PointLight2D
	var core_halo: Sprite2D
	var seconds := 0.0
	var playing := false
	var mirror := false
	var aim := 0.0

	func setup() -> bool:
		bg = BgStage.new()
		if not bg.load_assets():
			bg.free()
			return false
		diver_stage = DiverStage.new()
		if not diver_stage.load_assets():
			bg.free()
			diver_stage.free()
			return false
		add_child(bg)
		add_child(diver_stage)

		var light_tex := _make_radial_tex(
			PackedFloat32Array([0.0, 0.45, 0.78, 1.0]),
			PackedColorArray([
				Color(1.0, 1.0, 1.0, 1.0),
				Color(1.0, 0.68, 0.40, 0.45),
				Color(0.95, 0.38, 0.08, 0.12),
				Color(0.0, 0.0, 0.0, 0.0),
			])
		)
		core_light = PointLight2D.new()
		core_light.range_item_cull_mask = 2
		core_light.blend_mode = Light2D.BLEND_MODE_ADD
		core_light.color = Color("#ff9442")
		core_light.texture = light_tex
		core_light.energy = 0.85
		diver_stage.add_child(core_light)

		var halo_tex := _make_radial_tex(
			PackedFloat32Array([0.0, 0.35, 0.72, 1.0]),
			PackedColorArray([
				Color(1.0, 0.90, 0.68, 1.0),
				Color(1.0, 0.56, 0.22, 0.48),
				Color(1.0, 0.32, 0.05, 0.12),
				Color(0.0, 0.0, 0.0, 0.0),
			])
		)
		var halo_mat := CanvasItemMaterial.new()
		halo_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		halo_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		core_halo = Sprite2D.new()
		core_halo.texture = halo_tex
		core_halo.material = halo_mat
		core_halo.z_index = 2
		diver_stage.add_child(core_halo)

		sync_time(0.0)
		return true

	func _make_radial_tex(offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture2D:
		var g := Gradient.new()
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
		g.offsets = offsets
		g.colors = colors
		var gt := GradientTexture2D.new()
		gt.width = 256
		gt.height = 256
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		gt.gradient = g
		return gt

	func sync_time(s: float) -> void:
		seconds = s
		bg.seconds = s
		bg.aim = aim
		var feet := Vector2(810, 1180) if s >= 9.6 else Vector2(937.5 if mirror else 662.5, 728.75)
		var zoom := 2.18 if s >= 9.6 else 1.30
		var fx: Dictionary = diver_stage.rig.prepare_pose(s, feet, zoom, aim, mirror)
		var breath: float = fx.breath
		var surge: float = fx.surge
		var guard: float = fx.guard
		var flicker: float = (sin(s * 23.0) * 0.6 + sin(s * 41.0) * 0.4) * 0.045
		var z_ratio: float = zoom / 1.30

		core_light.position = fx.core_world
		core_light.texture_scale = 1.65 * z_ratio
		core_light.energy = maxf(0.15, 0.85 + breath * 0.24 + flicker + surge * 0.65)

		core_halo.position = fx.core_world
		var h_sc: float = 0.58 * z_ratio * (1.0 + breath * 0.06 + surge * 0.20)
		core_halo.scale = Vector2(h_sc, h_sc)
		var h_alpha: float = clampf((0.28 + (breath + 1.0) * 0.07 + surge * 0.22) * (1.0 - 0.35 * guard), 0.0, 0.78)
		core_halo.modulate = Color(1.0, 0.48, 0.14, h_alpha)

		bg.queue_redraw()
		diver_stage.queue_redraw()

	func _process(delta):
		if playing:
			aim = lerpf(aim, clampf((get_local_mouse_position().x - 800.0) / 800.0, -1.0, 1.0), minf(delta * 6.0, 1.0))
			sync_time(fposmod(seconds + delta, 12.0))

	func _unhandled_key_input(ev):
		if not ev.is_pressed():
			return
		match ev.keycode:
			KEY_ESCAPE:
				get_tree().quit()
			KEY_SPACE:
				playing = not playing
			KEY_M:
				mirror = not mirror
				sync_time(seconds)
			KEY_LEFT, KEY_RIGHT:
				playing = false
				sync_time(fposmod(seconds + (-1.0 if ev.keycode == KEY_LEFT else 1.0) / 30.0, 12.0))
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
				sync_time([0.0, 2.0, 3.4, 5.0, 6.2, 9.6][ev.keycode - KEY_1])

func _init():
	call_deferred("run")

func run():
	var ctrl := Controller.new()
	var opts := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	if not ctrl.setup():
		printerr("Missing or invalid delivery")
		ctrl.free()
		quit(1)
		return
	root.add_child(ctrl)
	if "--frames" not in opts and "--check" not in opts:
		ctrl.playing = true
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var frames = range(360) if "--frames" in opts else [0, 65, 70, 116, 155, 216, 250, 311, 322]
	for f in frames:
		ctrl.sync_time(f / 30.0)
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image.save_jpg(OUT + "%04d.jpg" % f, 0.975) != OK:
			quit(1)
			return
	print("frames=", frames.size(), " layers=", ctrl.diver_stage.rig.drawn.size(), " anchor_error=", ctrl.diver_stage.rig.max_seam)
	quit(0 if ctrl.diver_stage.rig.drawn.size() == 11 and ctrl.diver_stage.rig.max_seam < 0.01 else 1)
