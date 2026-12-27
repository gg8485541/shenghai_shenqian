extends SceneTree
# Godot 4.4 原生 gl_compatibility 2.5D 分层验证脚本（完全隔离，不改动任何正式工程文件）
# 运行：Godot_v4.4-stable_win64_console.exe --audio-driver Dummy --script docs/creator-25d-v1/godot_verify.gd

const DIR := "res://docs/creator-25d-v1/layers/"
const OUT_PATH := "res://docs/creator-25d-v1/preview_compare.png"

class _Stage extends Control:
	var tex := {}
	var serif := SystemFont.new()
	var ui_font := SystemFont.new()

	func _load_png(name: String) -> Texture2D:
		var path := DIR + name + ".png"
		if not FileAccess.file_exists(path):
			return null
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			return null
		img.fix_alpha_edges()
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)

	func _ready():
		size = Vector2(1600, 900)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		serif.font_names = PackedStringArray(["SimSun", "KaiTi", "Microsoft YaHei"])
		serif.font_weight = 700
		ui_font.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC"])
		for k in [
			"bg_0_far", "bg_1_mid_heart", "bg_2_front_pillars", "ventricle_flat",
			"creator_flat", "layer_0_back_hoses", "layer_1_veins", "layer_2_skirt",
			"layer_3_torso_arm", "layer_4_head_crown",
			"part_halo", "part_heart", "part_arm_mech", "part_arm_bio", "part_arm_sacred"
		]:
			tex[k] = _load_png(k)
		queue_redraw()

	func _draw_clipped_panel(rect: Rect2, title: String, subtitle: String, draw_fn: Callable):
		draw_rect(rect, Color("071318"))
		# 简单绘制背景与内容（通过子视口或缩放居中）
		draw_fn.call(rect)
		# 顶部标题条
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 42)), Color(0.02, 0.06, 0.09, 0.84))
		draw_line(rect.position + Vector2(0, 42), rect.position + Vector2(rect.size.x, 42), Color("7c5b32"), 1.5)
		draw_string(serif, rect.position + Vector2(14, 27), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffd793"))
		draw_string(ui_font, rect.position + Vector2(rect.size.x - 354, 26), subtitle, HORIZONTAL_ALIGNMENT_RIGHT, 340, 12, Color("8cdbd4"))
		draw_rect(rect, Color("2b4046"), false, 2.0)

	func _draw_boss_25d(rect: Rect2, yaw: float, pitch: float, arm_key: String, arm_rot: float, is_flat: bool):
		var c := rect.get_center() + Vector2(0, 14)
		var bg_s := rect.size
		if is_flat:
			if tex.get("ventricle_flat"):
				draw_texture_rect(tex["ventricle_flat"], rect, false, Color(0.84, 0.88, 0.92))
		else:
			# 3 层景深视差背景（随 yaw/pitch 按 Z 深度不同位移）
			var bg_layers := [
				["bg_0_far", -1.20, 1.06, Color(0.76, 0.82, 0.88)],
				["bg_1_mid_heart", -0.78, 1.04, Color(0.90, 0.92, 0.96)],
				["bg_2_front_pillars", -0.48, 1.02, Color(0.84, 0.87, 0.90)],
			]
			for bl in bg_layers:
				var t: Texture2D = tex.get(bl[0])
				if t == null:
					continue
				var z: float = bl[1]
				var sc: float = bl[2]
				var off := Vector2(yaw * z * 28.0, pitch * z * 16.0)
				var sz := bg_s * sc
				draw_texture_rect(t, Rect2(rect.get_center() - sz * 0.5 + off, sz), false, bl[3])

		var boss_h := rect.size.y * 0.82
		var boss_w := boss_h * (1024.0 / 1536.0)
		var boss_sz := Vector2(boss_w, boss_h)
		var boss_top_left := c - boss_sz * 0.5 + Vector2(18, 6)

		var pt := func(u: float, v: float, z: float) -> Vector2:
			return boss_top_left + Vector2(u * boss_w, v * boss_h) + Vector2(yaw * z * 34.0, pitch * z * 20.0)

		# 背后光环
		if tex.get("part_halo"):
			var hp: Vector2 = pt.call(0.468, 0.169, 0.0 if is_flat else -0.36)
			var hs := boss_h * 0.36
			draw_texture_rect(tex["part_halo"], Rect2(hp - Vector2(hs, hs) * 0.5, Vector2(hs, hs)), false, Color(1.0, 0.95, 0.80, 0.78))

		if is_flat:
			if tex.get("creator_flat"):
				draw_texture_rect(tex["creator_flat"], Rect2(boss_top_left, boss_sz), false)
		else:
			var layers := [
				["layer_0_back_hoses", -0.26, 0.99],
				["layer_1_veins", -0.11, 1.00],
				["layer_2_skirt", 0.02, 1.00],
				["layer_3_torso_arm", 0.16, 1.01],
			]
			for l in layers:
				var t: Texture2D = tex.get(l[0])
				if t == null:
					continue
				var z: float = l[1]
				var psc: float = l[2]
				var off := Vector2(yaw * z * 34.0, pitch * z * 20.0)
				var sz := boss_sz * psc
				draw_texture_rect(t, Rect2(c - sz * 0.5 + Vector2(18, 6) + off, sz), false)

		# 熔金律心
		if tex.get("part_heart"):
			var heart_p: Vector2 = pt.call(0.536, 0.307, 0.0 if is_flat else 0.23)
			var hsz := boss_h * 0.145
			draw_texture_rect(tex["part_heart"], Rect2(heart_p - Vector2(hsz, hsz) * 0.5, Vector2(hsz, hsz)), false, Color(1.12, 1.04, 0.92))

		# 头冠层（最前部伪 3D 视差偏移）
		if not is_flat and tex.get("layer_4_head_crown"):
			var off := Vector2(yaw * 0.32 * 34.0, pitch * 0.32 * 20.0)
			var sz := boss_sz * Vector2(1.0 - absf(yaw) * 0.04, 1.015)
			draw_texture_rect(tex["layer_4_head_crown"], Rect2(c - sz * 0.5 + Vector2(18, 6) + off, sz), false)

		# 可换装巨臂
		if arm_key != "" and tex.get(arm_key):
			var sp: Vector2 = pt.call(0.248, 0.300, 0.0 if is_flat else 0.44)
			var arm_tex: Texture2D = tex[arm_key]
			var asz := boss_h * 0.42
			var pivot := Vector2(0.88, 0.11) * asz
			draw_set_transform(sp, arm_rot, Vector2.ONE)
			draw_texture_rect(arm_tex, Rect2(-pivot, Vector2(asz, asz)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_exploded(rect: Rect2):
		if tex.get("bg_0_far"):
			draw_texture_rect(tex["bg_0_far"], rect, false, Color(0.42, 0.48, 0.55))
		var items := [
			["layer_0_back_hoses", "L0 背后软管", -0.26],
			["layer_1_veins", "L1 垂落血管", -0.11],
			["layer_2_skirt", "L2 瓷金裙甲", 0.02],
			["layer_3_torso_arm", "L3 肋骨胸腔", 0.16],
			["layer_4_head_crown", "L4 冠冕面具", 0.30],
		]
		var h := rect.size.y * 0.62
		var w := h * (1024.0 / 1536.0)
		var start_x := rect.position.x + 24.0
		var step_x := (rect.size.x - 48.0 - w) / float(items.size() - 1)
		var y0 := rect.position.y + 74.0
		for i in items.size():
			var it = items[i]
			var x := start_x + step_x * float(i)
			var r := Rect2(Vector2(x, y0), Vector2(w, h))
			draw_rect(r, Color(0.04, 0.10, 0.14, 0.42))
			if tex.get(it[0]):
				draw_texture_rect(tex[it[0]], r, false)
			draw_rect(r, Color(1.0, 0.82, 0.54, 0.55), false, 1.5)
			draw_string(ui_font, Vector2(x - 12, y0 + h + 22), it[1], HORIZONTAL_ALIGNMENT_CENTER, w + 24, 12, Color("ffd793"))
			draw_string(ui_font, Vector2(x - 12, y0 + h + 38), "Z = %+.2f" % it[2], HORIZONTAL_ALIGNMENT_CENTER, w + 24, 11, Color("8cdbd4"))

	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("040c10"))
		# 4 宫格对照（各自严格裁切在 790x440 框内）
		var p1 := Rect2(8, 8, 788, 438)
		var p2 := Rect2(804, 8, 788, 438)
		var p3 := Rect2(8, 454, 788, 438)
		var p4 := Rect2(804, 454, 788, 438)

		_draw_clipped_panel(p1, "① 原版单图平面基线 (Before)", "单张整图 · 零视差", func(r):
			_draw_boss_25d(r, 0.0, 0.0, "part_arm_mech", 0.0, true))
		_draw_clipped_panel(p2, "② Godot 4.4 2.5D 左倾视角", "Yaw -16° · 8 层独立视差", func(r):
			_draw_boss_25d(r, -0.95, 0.25, "part_arm_mech", -0.05, false))
		_draw_clipped_panel(p3, "③ Godot 4.4 2.5D 右倾蓄力", "Yaw +18° · 虫群镰臂换装", func(r):
			_draw_boss_25d(r, 1.05, -0.22, "part_arm_bio", 0.42, false))
		_draw_clipped_panel(p4, "④ Nano Banana 3 分层 Z 轴爆炸展开", "原图 1:1 像素对齐 + 遮挡补全", func(r):
			_draw_exploded(r))

func _initialize():
	var stage := _Stage.new()
	stage.clip_contents = true
	root.add_child(stage)
	await process_frame
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(OUT_PATH)
		print("Saved Godot 4.4 verification preview: ", OUT_PATH, " (", img.get_width(), "x", img.get_height(), ")")
	else:
		push_error("Failed to capture viewport image")
	quit(0)
