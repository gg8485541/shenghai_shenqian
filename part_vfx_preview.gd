extends SceneTree
# 渲染 3 张 1600x900 部件活体微动作与常驻环境特效实机验收图：
# 1. build/part-vfx-player-showcase.png
# 2. build/part-vfx-enemy-showcase.png
# 3. build/part-vfx-motion-strip.png

const Diver := preload("res://diver.gd")
const EnemyDraw := preload("res://enemy_draw.gd")
const PartVfx := preload("res://part_vfx.gd")

class _BaseCanvas extends "res://ink.gd":
	var diver = Diver.new()
	var edraw = EnemyDraw.new()
	var bg_tex: Texture2D = null
	var serif := SystemFont.new()
	var ui_font := SystemFont.new()

	func _ready():
		serif.font_names = PackedStringArray(["KaiTi", "STKaiti", "SimSun", "Microsoft YaHei"])
		ui_font.font_names = PackedStringArray(["Microsoft YaHei", "SimHei"])
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/furnace/foundry.png")) == OK:
			bg_tex = ImageTexture.create_from_image(img)
		queue_redraw()

	func _panel_bg(r: Rect2, title: String, sub: String):
		if bg_tex:
			draw_texture_rect(bg_tex, r, false, Color(0.24, 0.21, 0.23, 1.0))
		else:
			draw_rect(r, Color("140d0f"))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 48), Color("0a0709dd"))
		draw_line(r.position + Vector2(0, r.size.y - 36), r.position + Vector2(r.size.x, r.size.y - 36), Color("5e422b"), 2.0)
		draw_rect(r, Color("8c6239"), false, 2.0)
		draw_string(serif, r.position + Vector2(16, 30), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32, 18, Color("ffe2b2"))
		if sub != "":
			draw_string(ui_font, r.position + Vector2(16, r.size.y - 12), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32, 13, Color("b9a8a2"))

class _PlayerShowcase extends _BaseCanvas:
	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a0709"))
		draw_string(serif, Vector2(28, 42), "《圣骸深潜》玩家部件活体微动作与常驻环境特效验收（Doubao-Seedream-5.5 原生透明）", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("f6dfc0"))
		var panels: Array[Rect2] = [
			Rect2(20, 58, 772, 408),
			Rect2(808, 58, 772, 408),
			Rect2(20, 478, 772, 408),
			Rect2(808, 478, 772, 408),
		]

		# 1. 默认黄铜三爪钳夹动迸火 + 04 双联高压锅炉双阀蒸汽 + 02 锯齿盾空转火星
		_panel_bg(panels[0], "01 · 默认黄铜钳真开合迸火 + 锅炉双阀蒸汽 + 锯齿盾", "分件铰链张合 + 合拢火星 + 锅炉左右气阀喷汽")
		# 左侧展示张开瞬间，右侧展示合拢迸火瞬间
		var p1a := panels[0].position + Vector2(220, 372)
		var p1b := panels[0].position + Vector2(545, 372)
		diver.draw(self, [-1, 2, 4, -1, -1, 8], p1a, 0.56, 2.43, p1a + Vector2(220, -140), {"combat": false, "heat": 0.65}, {})
		diver.draw(self, [-1, 2, 4, -1, -1, 8], p1b, 0.56, 2.54, p1b + Vector2(220, -140), {"combat": false, "heat": 0.95}, {})

		# 2. 00 暴胀肉钻空转螺旋火星 + 22 蜕壳重钳真开合 + 61 烟囱浓烟
		_panel_bg(panels[1], "02 · 肉钻高速空转火星 + 22蜕壳重钳真开合 + 烟囱浓烟", "钻体高频震颤/螺旋风纹 + 蟹钳下指铰链开合")
		var p2a := panels[1].position + Vector2(220, 372)
		var p2b := panels[1].position + Vector2(545, 372)
		diver.draw(self, [0, 22, 47, -1, 61, 8], p2a, 0.55, 2.24, p2a + Vector2(240, -140), {"combat": false}, {})
		diver.draw(self, [0, 22, 47, -1, 61, 8], p2b, 0.55, 2.45, p2b + Vector2(240, -140), {"combat": true}, {})

		# 3. 15 电弧骨矛 + 19 神经鞭 + 30 液氮炉寒霜 + 63 脉冲折翼
		_panel_bg(panels[2], "03 · 电弧骨矛 / 神经鞭跳电 + 液氮炉下沉寒霜", "青白双层锯齿电弧 + 冰蓝冷雾结晶下沉")
		var p3a := panels[2].position + Vector2(230, 372)
		var p3b := panels[2].position + Vector2(545, 372)
		diver.draw(self, [15, 19, 30, 33, 63, 68], p3a, 0.55, 1.72, p3a + Vector2(240, -140), {"combat": false}, {})
		diver.draw(self, [13, 19, 30, 33, 26, 68], p3b, 0.55, 2.15, p3b + Vector2(240, -140), {"combat": true}, {})

		# 4. 17 圣裁炽刃圣光金尘 + 48 菌肺荧光孢子 + 杂交多瓣颚咬合
		_panel_bg(panels[3], "04 · 圣裁炽刃金尘 + 菌肺荧光孢子 + 杂交多瓣颚咬合", "圣光微尘星芒 / 幽绿毒孢 / 多瓣颚张合火星")
		var p4a := panels[3].position + Vector2(225, 372)
		var p4b := panels[3].position + Vector2(540, 372)
		diver.draw(self, [17, 21, 48, 35, 27, 69], p4a, 0.55, 1.85, p4a + Vector2(220, -140), {"combat": false}, {})
		var hyb_fx := {0: {"appearance": {"jaw": "thick_pair", "teeth": "sharp", "membrane": "veins", "palette": "wine", "idle_phase": 0.0, "umbilical": "burn"}}}
		diver.draw(self, [0, 3, 5, 55, 24, 9], p4b, 0.55, 0.32, p4b + Vector2(220, -140), {"combat": true}, hyb_fx)

class _EnemyShowcase extends _BaseCanvas:
	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a0709"))
		draw_string(serif, Vector2(28, 42), "《圣骸深潜》全章节代表敌人活体特效与断口残烟火花验收", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("f6dfc0"))
		var panels: Array[Rect2] = [
			Rect2(20, 58, 772, 408),
			Rect2(808, 58, 772, 408),
			Rect2(20, 478, 772, 408),
			Rect2(808, 478, 772, 408),
		]

		# 1. 清理蟹双钳夹动火星+蒸汽 + 毒蟾荧光孢子
		_panel_bg(panels[0], "01 · 清理蟹连夹迸火/蒸汽 + 毒蟾背囊荧光孢子", "肉渠：主钳大张快夹火星 + 孢子雾上浮")
		var u_ok := {"shell": 1, "limbs": [{"broken": false, "grafted": false, "limb_part": ""}]}
		edraw.draw_crab(self, u_ok, panels[0].position + Vector2(240, 268), 0.72, 2.34, 0.0, 0.0)
		edraw.draw_split_reef(self, 2, u_ok, panels[0].position + Vector2(585, 272), 0.92, 1.65, 0.0, 0.0)

		# 2. 血电哨兵刀身双色跳电 + 沸血猎犬兽颚张咬火星
		_panel_bg(panels[1], "02 · 血电哨兵刀身跳电弧 + 沸血猎犬咬合喷火", "熔炉：青白/血红电弧 + 兽颚张咬火星")
		var u_sen := {"shell": 1, "limbs": [{"socket_id": "arm_socket", "broken": false}, {"socket_id": "shoulder_socket", "broken": false}]}
		edraw.draw_sentinel(self, u_sen, panels[1].position + Vector2(245, 265), 0.85, 1.58, 0.0, 0.45)
		edraw.draw_hound(self, u_ok, panels[1].position + Vector2(565, 275), 0.86, 2.38, 0.0, 0.20)

		# 3. 泵房圣母重蒸汽/抓爪 + 齿轮盾卫蒸汽火星
		_panel_bg(panels[2], "03 · 泵房圣母高压蒸汽/抓爪 + 齿轮盾卫空转火星", "骨钟/熔炉：双阀重蒸汽 + 抓爪周期狠握")
		edraw.draw_matron(self, u_ok, panels[2].position + Vector2(240, 355), 0.56, 2.28, {"grab_prog": 0.0, "wind": 0.25})
		edraw.draw_bell_chassis(self, 0, u_ok, panels[2].position + Vector2(590, 265), 0.90, 2.55, 0.0, 0.15)

		# 4. 深海电母电弧 + 司祭孢子金尘 + 裂变天使圣光 + 断口残烟短路火花
		_panel_bg(panels[3], "04 · 电母电弧 + 司祭孢子 + 裂变天使圣光 + 断口残烟火花", "尖塔/心室/断口：多元素常驻 + 破拆短路冒烟")
		edraw.draw_spire(self, 1, u_ok, panels[3].position + Vector2(140, 255), 0.72, 1.72, 0.0, 0.2)
		edraw.draw_priest(self, panels[3].position + Vector2(345, 368), 0.54, 1.9, {})
		edraw.draw_fission_angel(self, u_ok, panels[3].position + Vector2(515, 262), 0.76, 1.8, 0.0, 0.2)
		var u_brk := {"shell": 0, "limbs": [{"socket_id": "arm_socket", "broken": true}, {"socket_id": "shoulder_socket", "broken": true}]}
		edraw.draw_sentinel(self, u_brk, panels[3].position + Vector2(675, 272), 0.72, 1.95, 0.0, 0.0)

class _MotionStrip extends _BaseCanvas:
	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a0709"))
		draw_string(serif, Vector2(28, 42), "《圣骸深潜》活体微动作 4 帧连续时间序列条（张开 -> 合拢迸火 / 静止 -> 高速空转）", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f6dfc0"))
		# 上排：默认黄铜钳 + 04 锅炉（period=2.6, phase=0.15 -> 动作起于 t≈2.21, 张开峰≈2.43, 合拢迸火≈2.54, 连夹≈2.85）
		var top_times := [1.60, 2.43, 2.54, 2.91]
		var top_labels := ["F1 · 待机闭合（t=1.60s）", "F2 · 钳口大张蓄势（t=2.43s）", "F3 · 瞬时合拢迸火（t=2.54s）", "F4 · 二次连夹+蒸汽翻涌（t=2.91s）"]
		for i in 4:
			var r := Rect2(20 + i * 392, 62, 380, 400)
			_panel_bg(r, top_labels[i], "默认黄铜钳 + 锅炉")
			var feet := r.position + Vector2(182, 364)
			diver.draw(self, [-1, 2, 4, -1, -1, 8], feet, 0.56, top_times[i], feet + Vector2(220, -140), {"combat": false, "heat": 0.7}, {})

		# 下排：00 肉钻 + 22 蜕壳重钳 + 61 烟囱（rev period=2.8, phase=0.3 -> 空转起于 t≈1.96, 峰值≈2.15..2.55; pincer period=2.85, phase=0.55）
		var bot_times := [1.20, 2.20, 2.52, 2.86]
		var bot_labels := ["F1 · 钻体静息（t=1.20s）", "F2 · 肉钻空转加速（t=2.20s）", "F3 · 峰值螺旋火星（t=2.52s）", "F4 · 蟹钳张合+烟囱余烬（t=2.86s）"]
		for i in 4:
			var r := Rect2(20 + i * 392, 480, 380, 400)
			_panel_bg(r, bot_labels[i], "肉钻 + 蜕壳重钳 + 烟囱")
			var feet := r.position + Vector2(176, 364)
			diver.draw(self, [0, 22, 47, -1, 61, 8], feet, 0.54, bot_times[i], feet + Vector2(240, -140), {"combat": false}, {})

func _init():
	call_deferred("_run")

func _capture(node: Node, path: String):
	for _k in 4:
		if node and node.has_method("queue_redraw"):
			node.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.save_png(path) != OK:
		push_error("Failed to save " + path)
		quit(1)
	print("Saved " + path)

func _run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.size = Vector2i(1600, 900)

	var p := _PlayerShowcase.new()
	root.add_child(p)
	await _capture(p, "res://build/part-vfx-player-showcase.png")
	p.queue_free()
	await process_frame

	var e := _EnemyShowcase.new()
	root.add_child(e)
	await _capture(e, "res://build/part-vfx-enemy-showcase.png")
	e.queue_free()
	await process_frame

	var m := _MotionStrip.new()
	root.add_child(m)
	await _capture(m, "res://build/part-vfx-motion-strip.png")
	m.queue_free()
	await process_frame

	quit(0)
