extends SceneTree
# 渲染两张 1600x900（严格匹配 project.godot 视口）2D 活体畸变与禁忌改造实机对照图：
# 1. build/aberration-frames-preview.png（基准素体 / 节肢修长骨+脓球 / 畸缩胎躯+肩嘴 / 低伏虫兽接缝融合+多瞳）
# 2. build/aberration-tiers-preview.png（同套 6 槽器官 0阶 → 1阶 → 2阶 → 3阶终极禁忌渐进演进，走 AberrationRig + aberration.gdshader）

const AberrationRig := preload("res://aberration_rig.gd")

class _Backdrop extends "res://ink.gd":
	var bg_tex: Texture2D = null
	var header_title := ""
	var header_sub := ""
	var cards := []
	var serif := SystemFont.new()
	var ui_font := SystemFont.new()

	func _ready():
		serif.font_names = PackedStringArray(["KaiTi", "STKaiti", "SimSun", "Microsoft YaHei"])
		ui_font.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC"])
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/gate/canal.png")) == OK:
			bg_tex = ImageTexture.create_from_image(img)
		queue_redraw()

	func _draw():
		if bg_tex:
			draw_texture_rect(bg_tex, Rect2(0, 0, 1600, 900), false, Color(0.52, 0.48, 0.50, 1.0))
		else:
			draw_rect(Rect2(0, 0, 1600, 900), Color("100b0d"))
		# 顶部与底部暗色信息栏
		draw_rect(Rect2(0, 0, 1600, 96), Color("0a0709ec"))
		draw_line(Vector2(0, 96), Vector2(1600, 96), Color("8c6239"), 2.0)
		draw_rect(Rect2(0, 738, 1600, 162), Color("0a0709ee"))
		draw_line(Vector2(0, 738), Vector2(1600, 738), Color("8c6239"), 2.0)
		# 地平线铜边舞台线
		draw_line(Vector2(36, 704), Vector2(1564, 704), Color("6b4b30"), 2.5)
		# 列分割微光线
		for i in range(1, 4):
			var sx := 400.0 * float(i)
			draw_line(Vector2(sx, 110), Vector2(sx, 728), Color(0.62, 0.45, 0.30, 0.24), 1.2)

		draw_string(serif, Vector2(44, 48), header_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("f6dfc0"))
		draw_string(ui_font, Vector2(44, 79), header_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("b9a8a2"))

		for i in cards.size():
			var c: Dictionary = cards[i]
			var cx := 200.0 + float(i) * 400.0
			draw_string(serif, Vector2(cx - 185.0, 778.0), str(c.title), HORIZONTAL_ALIGNMENT_CENTER, 370.0, 23, Color("ffe2b2"))
			draw_string(ui_font, Vector2(cx - 185.0, 812.0), str(c.line1), HORIZONTAL_ALIGNMENT_CENTER, 370.0, 14, Color("d8cac4"))
			draw_string(ui_font, Vector2(cx - 185.0, 838.0), str(c.line2), HORIZONTAL_ALIGNMENT_CENTER, 370.0, 13, Color("a9948f"))
			draw_string(ui_font, Vector2(cx - 185.0, 868.0), str(c.tag), HORIZONTAL_ALIGNMENT_CENTER, 370.0, 13, Color("e3846e"))

func _init():
	call_deferred("_run")

func _capture(path: String):
	for _k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.save_png(path) != OK:
		push_error("Failed to save " + path)
		quit(1)
	print("Saved " + path)

func _build_stage(title: String, sub: String, configs: Array) -> Node2D:
	var holder := Node2D.new()
	var bg := _Backdrop.new()
	bg.header_title = title
	bg.header_sub = sub
	bg.cards = configs
	holder.add_child(bg)

	for i in configs.size():
		var cfg: Dictionary = configs[i]
		var cx := 200.0 + float(i) * 400.0
		var rig := AberrationRig.new(Vector2i(720, 720), Vector2(360.0, 590.0))
		rig.position = Vector2(cx, 704.0)
		holder.add_child(rig)
		rig.configure(
			cfg.parts,
			float(cfg.get("zoom", 0.78)),
			float(cfg.get("time", 1.35 + float(i) * 0.45)),
			Vector2(240.0, -260.0),
			cfg.pose,
			cfg.get("fx", {}),
			cfg.get("shader", {})
		)
	return holder

func _run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.size = Vector2i(1600, 900)

	# 1. 素体异化与基因小件对照图
	var frames_cfgs := [
		{
			"title": "01 · 基准直立素体",
			"line1": "原版深潜工装 · 无骨骼异化",
			"line2": "肉钻 + 锯盾 + 锅炉 + 复眼 + 蜂巢 + 撞桩",
			"tag": "对照组 · aberration_tier = 0",
			"parts": [0, 2, 4, 6, 7, 8],
			"zoom": 0.76,
			"pose": {"skeleton": "humanoid", "aberration_tier": 0},
			"shader": {"corruption": 0.0, "blur_flesh": 0.0, "rim_ink": 0.45},
		},
		{
			"title": "02 · 节肢修长骨 + 腐殖脓球",
			"line1": "反关节昆虫长腿 + 前倾节肢胸架 + 接缝虫膜",
			"line2": "血镰 + 触手 + 母巢 + 复眼 + 腐翼",
			"tag": "seed_chitin_limb + seed_pustule_sac",
			"parts": [1, 3, 5, 6, 24, -1],
			"zoom": 0.72,
			"pose": {"skeleton": "humanoid", "gene_seeds": {"frame": "seed_chitin_limb", "dermal": "seed_pustule_sac"}, "seam_bridge": true, "lineage": "insect", "pressure": 0.35},
			"shader": {"corruption": 0.14, "blur_flesh": 0.06, "pressure": 0.35, "rim_ink": 0.55},
		},
		{
			"title": "03 · 畸缩胎躯 + 异位咀嚼肩嘴",
			"line1": "蜷缩苍白胚胎素体硬扛巨钻重盾 + 铰链利齿肩嘴",
			"line2": "肉钻 + 锯盾 + 蜂巢（空躯干/下肢展示完整胎躯）",
			"tag": "seed_fetal_coil + seed_shoulder_maw",
			"parts": [0, 2, -1, -1, 7, -1],
			"zoom": 0.80,
			"pose": {"skeleton": "humanoid", "gene_seeds": {"frame": "seed_fetal_coil", "gland": "seed_shoulder_maw"}, "seam_bridge": true, "pressure": 0.55},
			"shader": {"corruption": 0.22, "blur_flesh": 0.12, "pressure": 0.55, "rim_ink": 0.55},
		},
		{
			"title": "04 · 低伏虫兽 + 接缝融合 + 多瞳",
			"line1": "虫膜领口+肌腱桥接消除拼接感 + 手绘猩红眼簇",
			"line2": "撞锤 + 触手 + 肋炮 + 耳冠 + 腐翼 + 蛙足",
			"tag": "crawler + seed_ocular_node + 1阶畸变",
			"parts": [11, 3, 46, 51, 24, 9],
			"zoom": 0.74,
			"pose": {"skeleton": "crawler", "gene_seeds": {"gland": "seed_ocular_node"}, "aberration_tier": 1, "lineage": "flesh", "pressure": 0.5},
			"shader": {"corruption": 0.24, "blur_flesh": 0.12, "pressure": 0.5, "rim_ink": 0.55},
		},
	]
	var s1 := _build_stage(
		"《圣骸深潜》2D 分段素体异化、手绘基因小件与接缝桥接实机对照",
		"淘汰代码画圆与粗暴缩放 · 100% 保留原有暗黑厚涂描边画风与 72 器官兼容（Godot 4.4 gl_compatibility 实机渲染）",
		frames_cfgs
	)
	root.add_child(s1)
	await _capture("res://build/aberration-frames-preview.png")
	s1.queue_free()
	await process_frame

	# 2. 同套装备 0 -> 3 阶禁忌改造渐进演进对照图
	var base_parts := [0, 2, 4, 6, 7, 8]
	var tiers_cfgs := [
		{
			"title": "0 阶 · 常态深潜造躯",
			"line1": "完全保持原版厚涂金属与潜水工装质感",
			"line2": "Shader 腐化 0% · 模糊血肉 0% · 无寄生覆写",
			"tag": "aberration_tier = 0",
			"parts": base_parts,
			"zoom": 0.76,
			"time": 1.4,
			"pose": {"skeleton": "humanoid", "aberration_tier": 0, "pressure": 0.0},
			"shader": {"corruption": 0.0, "blur_flesh": 0.0, "pressure": 0.0, "rim_ink": 0.45},
		},
		{
			"title": "1 阶 · 渗血接缝与窥视红眼",
			"line1": "肩颈接口长出血肉缝合领口 + 零星猩红眼追踪目标",
			"line2": "Shader 腐化 24% · 模糊血肉 10% · 压力 30%",
			"tag": "aberration_tier = 1 · 轻度禁忌",
			"parts": base_parts,
			"zoom": 0.76,
			"time": 1.6,
			"pose": {"skeleton": "humanoid", "aberration_tier": 1, "pressure": 0.30},
			"shader": {"corruption": 0.24, "blur_flesh": 0.10, "pressure": 0.30, "rim_ink": 0.55},
		},
		{
			"title": "2 阶 · 器官裂口利齿 + 模糊血肉",
			"line1": "胸炉/盾面长出咬合利齿口与猩红眼簇 · 局部材质血肉化",
			"line2": "Shader 腐化 52% · 模糊血肉 42% · 压力 65%",
			"tag": "aberration_tier = 2 · 器官侵蚀",
			"parts": base_parts,
			"zoom": 0.76,
			"time": 1.9,
			"pose": {"skeleton": "humanoid", "aberration_tier": 2, "pressure": 0.65},
			"shader": {"corruption": 0.52, "blur_flesh": 0.42, "pressure": 0.65, "rim_ink": 0.60},
		},
		{
			"title": "3 阶 · 深渊终极禁忌异化",
			"line1": "多处猩红恐怖眼球锁敌 + 撕裂利齿嘶吼 + 模糊血肉溢流破轮廓",
			"line2": "Shader 腐化 78% · 模糊血肉 68% · 满压猩红脉动",
			"tag": "aberration_tier = 3 · 终极禁忌",
			"parts": base_parts,
			"zoom": 0.76,
			"time": 2.2,
			"pose": {"skeleton": "humanoid", "aberration_tier": 3, "pressure": 1.0},
			"shader": {"corruption": 0.78, "blur_flesh": 0.68, "pressure": 1.0, "rim_ink": 0.65},
		},
	]
	var s2 := _build_stage(
		"《圣骸深潜》72 器官通用「0 阶 → 3 阶」禁忌改造演进实机对照",
		"同一套 6 槽器官零重画 · 通过 aberration.gdshader（血肉腐化/模糊蠕动）+ 通用猩红眼/利齿/肉团寄生覆写实时异化",
		tiers_cfgs
	)
	root.add_child(s2)
	await _capture("res://build/aberration-tiers-preview.png")
	s2.queue_free()
	await process_frame

	print("All aberration previews rendered successfully.")
	quit(0)
