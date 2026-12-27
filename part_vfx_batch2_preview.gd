extends SceneTree
# 第二批重点精修验收脚本（3 张 1600x900 实机验收图）：
# 1. build/part-vfx-b2-split-parts.png      — 4 件新拆件活动动画（43 缝线钳 / 18 巨口胃囊 / 39 齿轮锯 / 10 链锯模糊环）
# 2. build/part-vfx-b2-skeletons-combat.png — 虫腹/悬浮三骨架 + 03 触手/06 复眼/44 血铳/07 蜂巢 + 高压战斗狂暴态对比
# 3. build/part-vfx-b2-ingame-lab-reef.png  — 真实 lab.tscn 装调台 + 真实 reef.tscn 熔炉战斗双联实机截帧

const Diver := preload("res://diver.gd")
const EnemyDraw := preload("res://enemy_draw.gd")

class _BaseB2 extends "res://ink.gd":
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
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 46), Color("0a0709dd"))
		draw_line(r.position + Vector2(0, r.size.y - 34), r.position + Vector2(r.size.x, r.size.y - 34), Color("5e422b"), 2.0)
		draw_rect(r, Color("8c6239"), false, 2.0)
		draw_string(serif, r.position + Vector2(16, 30), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32, 18, Color("ffe2b2"))
		if sub != "":
			draw_string(ui_font, r.position + Vector2(16, r.size.y - 11), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32, 13, Color("b9a8a2"))

class _SplitPartsShowcase extends _BaseB2:
	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a0709"))
		draw_string(serif, Vector2(28, 40), "《圣骸深潜》第二批核心器官拆片真活动验收（Doubao-Seedream-5.5 原生透明）", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f6dfc0"))
		var panels: Array[Rect2] = [
			Rect2(20, 56, 772, 408),
			Rect2(808, 56, 772, 408),
			Rect2(20, 476, 772, 408),
			Rect2(808, 476, 772, 408),
		]

		# 1. 43 断肢缝线钳：左张开 vs 右瞬时合拢迸火
		_panel_bg(panels[0], "01 · 43 断肢缝线钳（剪刀式真开合 + 咔哒火星）", "左：双钳张开蓄势  |  右：瞬时剪合迸发金橙火星")
		var p1a := panels[0].position + Vector2(220, 368)
		var p1b := panels[0].position + Vector2(545, 368)
		diver.draw(self, [-1, 43, 47, 6, 7, 8], p1a, 0.56, 1.85, p1a + Vector2(240, -140), {"combat": false}, {})
		diver.draw(self, [-1, 43, 47, 6, 7, 8], p1b, 0.56, 1.96, p1b + Vector2(240, -140), {"combat": false}, {})

		# 2. 18 巨口吞噬胃囊：左大张下颌喷雾 vs 右咬合闪光
		_panel_bg(panels[1], "02 · 18 巨口吞噬胃囊（下颌骨铰链张咬 + 毒孢喷雾）", "左：下颌大张喷出毒孢  |  右：狠咬合拢火花")
		var p2a := panels[1].position + Vector2(220, 368)
		var p2b := panels[1].position + Vector2(545, 368)
		diver.draw(self, [1, 18, 5, 52, 24, 9], p2a, 0.56, 1.60, p2a + Vector2(240, -140), {"combat": false}, {})
		diver.draw(self, [1, 18, 5, 52, 24, 9], p2b, 0.56, 1.72, p2b + Vector2(240, -140), {"combat": false}, {})

		# 3. 39 回旋齿轮锯：360°独立锯盘变速飞旋 + 切口火星
		_panel_bg(panels[2], "03 · 39 回旋齿轮锯（360° 独立黄铜锯盘飞旋 + 切口火星）", "左：常驻低速自转  |  右：周期暴转加速迸火")
		var p3a := panels[2].position + Vector2(220, 368)
		var p3b := panels[2].position + Vector2(545, 368)
		diver.draw(self, [39, 2, 4, 33, 61, 8], p3a, 0.55, 0.90, p3a + Vector2(240, -140), {"combat": false}, {})
		diver.draw(self, [39, 2, 4, 33, 61, 8], p3b, 0.55, 1.90, p3b + Vector2(240, -140), {"combat": true, "pressure": 85.0}, {})

		# 4. 10 啮骨链锯臂：链齿模糊环高速循环 + 飞溅火星流
		_panel_bg(panels[3], "04 · 10 啮骨链锯臂（椭圆形链齿模糊环飞转 + 火星流）", "左：怠速运转  |  右：高压狂转链齿模糊飙火")
		var p4a := panels[3].position + Vector2(220, 368)
		var p4b := panels[3].position + Vector2(545, 368)
		diver.draw(self, [10, 44, 4, 6, 7, 8], p4a, 0.55, 1.10, p4a + Vector2(240, -140), {"combat": false}, {})
		diver.draw(self, [10, 44, 4, 6, 7, 8], p4b, 0.55, 2.55, p4b + Vector2(240, -140), {"combat": true, "pressure": 90.0}, {})

class _SkeletonsCombatShowcase extends _BaseB2:
	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a0709"))
		draw_string(serif, Vector2(28, 40), "《圣骸深潜》三大骨架全覆盖 + 经典件补全 + 压强战斗倍率对照", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f6dfc0"))
		var panels: Array[Rect2] = [
			Rect2(20, 56, 772, 408),
			Rect2(808, 56, 772, 408),
			Rect2(20, 476, 772, 408),
			Rect2(808, 476, 772, 408),
		]

		# 1. 虫腹多足骨架（crawler）+ 侧甲下肢器官特效 + 肉钻常驻怠速 + 03 触手孢雾
		_panel_bg(panels[0], "01 · 虫腹多足骨架（crawler）+ 侧甲模块蒸汽/寒霜 + 03 触手", "虫腹侧挂下肢器官自动生效 + 03 贪食触手补齐生物孢雾")
		var c1 := panels[0].position + Vector2(245, 366)
		var c2 := panels[0].position + Vector2(560, 366)
		diver.draw(self, [0, 3, 4, 6, 7, 8], c1, 0.50, 1.55, c1 + Vector2(220, -140), {"skeleton": "crawler", "combat": false}, {})
		diver.draw(self, [15, 3, 30, 33, 26, 68], c2, 0.50, 1.75, c2 + Vector2(220, -140), {"skeleton": "crawler", "combat": true, "pressure": 80.0}, {})

		# 2. 悬浮圣骸骨架（hover）+ 悬浮光尘 + 06 复眼瞄准星芒
		_panel_bg(panels[1], "02 · 悬浮圣骸骨架（hover）+ 悬浮微尘流光 + 06 复眼瞄准星芒", "底环圣光微尘上浮 + 复眼间歇青光扫描射线")
		var h1 := panels[1].position + Vector2(230, 370)
		var h2 := panels[1].position + Vector2(550, 370)
		diver.draw(self, [17, 21, 31, 6, 27, 69], h1, 0.48, 2.15, h1 + Vector2(260, -160), {"skeleton": "hover", "combat": false}, {})
		diver.draw(self, [12, 42, 48, 35, 63, 70], h2, 0.48, 1.85, h2 + Vector2(260, -160), {"skeleton": "hover", "combat": true, "pressure": 75.0}, {})

		# 3. 膛口硝烟/微火（44 双管血铳 + 16 迫击炮 + 07 蜂巢）+ 泵房圣母融合兽颚咬合
		_panel_bg(panels[2], "03 · 枪炮膛口硝烟火光（16 迫击炮/44 血铳）+ 圣母融合兽颚", "待机细烟微火、开火暴涨；圣母融合肩颚待机周期张咬迸火")
		var g1 := panels[2].position + Vector2(215, 366)
		diver.draw(self, [16, 44, 4, 6, 7, 8], g1, 0.54, 1.92, g1 + Vector2(260, -140), {"combat": true, "slot0_age": 0.14, "slot1_age": 0.14, "pressure": 80.0}, {})
		edraw.draw_matron(self, {}, panels[2].position + Vector2(555, 356), 0.54, 2.38, {"grab_prog": 0.0, "fused": true, "shoulder_wind": 0.15, "wind": 0.2})

		# 4. 低压待机（pressure=0）vs 高压战斗狂暴态（pressure=95, combat=true）
		_panel_bg(panels[3], "04 · 压强与战斗倍率对比：低压待机 vs 95% 高压狂暴态", "高压战斗下蒸汽更浓、频率更快、钻锯与火花明显增强")
		var d1 := panels[3].position + Vector2(220, 366)
		var d2 := panels[3].position + Vector2(545, 366)
		diver.draw(self, [0, 22, 4, 6, 7, 8], d1, 0.55, 1.35, d1 + Vector2(240, -140), {"combat": false, "pressure": 0.0, "heat": 0.2}, {})
		diver.draw(self, [0, 22, 4, 6, 7, 8], d2, 0.55, 2.28, d2 + Vector2(240, -140), {"combat": true, "pressure": 95.0, "heat": 1.0}, {})

func _init():
	call_deferred("_run")

func _capture_img(node: Node) -> Image:
	for _k in 5:
		if node and node.has_method("queue_redraw"):
			node.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.size = Vector2i(1600, 900)

	# 1. 新拆件 4 格验收图
	var s1 := _SplitPartsShowcase.new()
	root.add_child(s1)
	var img1 := await _capture_img(s1)
	img1.save_png("res://build/part-vfx-b2-split-parts.png")
	print("Saved res://build/part-vfx-b2-split-parts.png")
	s1.queue_free()
	await process_frame

	# 2. 三骨架 + 压强战斗对照图
	var s2 := _SkeletonsCombatShowcase.new()
	root.add_child(s2)
	var img2 := await _capture_img(s2)
	img2.save_png("res://build/part-vfx-b2-skeletons-combat.png")
	print("Saved res://build/part-vfx-b2-skeletons-combat.png")
	s2.queue_free()
	await process_frame

	# 3. 真实 lab.tscn + 真实 reef.tscn 双联实机截图（验证着色器修复后明度与特效）
	var lab = load("res://lab.tscn").instantiate()
	root.add_child(lab)
	lab.set_process(false)
	lab.sound.muted = true
	lab.run_action("try")
	lab.time = 2.46
	lab.mouse = Vector2(720, 420)
	var img_lab := await _capture_img(lab)
	lab.queue_free()
	await process_frame

	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 4
	reef.store.data.furnace_unlocked = true
	reef.store.data.dive_zone = "furnace"
	reef.trip = {
		"zone": "furnace", "phase": "fight", "room": "G",
		"hp": 96, "ward": 24, "cool": [], "charge": 88,
		"depth": 1, "path": "B", "visited": "ABDE", "side": 4,
		"log": [], "amount": 0, "points": 30, "seed": 42,
		"route": 0, "goal": -1, "stop": "", "wins": 0,
		"mutations": [],
	}
	reef.journey.r = reef.trip
	reef.fight()
	for _k in 80:
		reef.time += 0.01
		reef._advance_visuals(0.01)
		reef.d.tick()
		if reef.d.over():
			break
	reef.d.pressure = 86.0
	var img_reef := await _capture_img(reef)
	reef.queue_free()
	await process_frame

	# 拼合为 1600x900 上下双联图（上半实验室实机、下半熔炉战斗实机）
	var combo := Image.create(1600, 900, false, Image.FORMAT_RGBA8)
	combo.fill(Color("0a0709"))
	img_lab.resize(780, 438, Image.INTERPOLATE_LANCZOS)
	img_reef.resize(780, 438, Image.INTERPOLATE_LANCZOS)
	combo.blit_rect(img_lab, Rect2i(0, 0, 780, 438), Vector2i(14, 231))
	combo.blit_rect(img_reef, Rect2i(0, 0, 780, 438), Vector2i(806, 231))
	combo.save_png("res://build/part-vfx-b2-ingame-lab-reef.png")
	print("Saved res://build/part-vfx-b2-ingame-lab-reef.png")
	quit(0)
