extends SceneTree
# BOSS 与精英怪专场精修验收脚本（2 张 1600x900 高清图）：
# 1. build/boss-vfx-all6-showcase.png  — 2x3 检阅全部 6 大章节首领（含真实 reef.tscn 司闸官 & 钟楼监工截帧）
# 2. build/elite-vfx-all-showcase.png  — 2x2 检阅全章节代表精英怪与词条精英光环

const EnemyDraw := preload("res://enemy_draw.gd")

class _Boss6Canvas extends "res://ink.gd":
	var edraw = EnemyDraw.new()
	var bg_tex: Texture2D = null
	var warden_tex: Texture2D = null
	var overseer_tex: Texture2D = null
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
			draw_texture_rect(bg_tex, r, false, Color(0.22, 0.19, 0.22, 1.0))
		else:
			draw_rect(r, Color("140d0f"))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 42), Color("0a0709dd"))
		draw_line(r.position + Vector2(0, r.size.y - 30), r.position + Vector2(r.size.x, r.size.y - 30), Color("5e422b"), 2.0)
		draw_rect(r, Color("8c6239"), false, 2.0)
		draw_string(serif, r.position + Vector2(14, 28), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28, 17, Color("ffe2b2"))
		draw_string(ui_font, r.position + Vector2(14, r.size.y - 9), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28, 12, Color("b9a8a2"))

	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a0709"))
		draw_string(serif, Vector2(28, 38), "《圣骸深潜》全 6 大章节首领（BOSS）深度活体特效精修总览", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f6dfc0"))
		var pw := 512.0
		var ph := 406.0
		var panels: Array[Rect2] = []
		for row in 2:
			for col in 3:
				panels.append(Rect2(20.0 + col * 524.0, 54.0 + row * 420.0, pw, ph))

		# 1. 肉渠首领 · 铆骨司闸官（真实 reef.tscn 截帧贴入）
		_panel_bg(panels[0], "01 · 肉渠首领 · 铆骨司闸官", "肉钻空转螺旋火星 + 双阀蒸汽 + 锯盾自转 + 烈焰热浪环")
		if warden_tex:
			draw_texture_rect(warden_tex, Rect2(panels[0].position + Vector2(4, 44), Vector2(pw - 8, ph - 76)), false)

		# 2. 骨钟首领 · 钟楼监工（真实 reef.tscn 截帧贴入）
		_panel_bg(panels[1], "02 · 骨钟首领 · 钟楼监工", "黄铜钟鸣声波环 + 发条蒸汽 + 钟槌金电余烬")
		if overseer_tex:
			draw_texture_rect(overseer_tex, Rect2(panels[1].position + Vector2(4, 44), Vector2(pw - 8, ph - 76)), false)

		# 3. 熔炉首领 · 泵房圣母
		_panel_bg(panels[2], "03 · 熔炉首领 · 泵房圣母", "炉心烈焰热浪 + 沸血蒸汽 + 调律钟波 + 融合猎犬兽颚")
		edraw.draw_matron(self, {}, panels[2].position + Vector2(256, 355), 0.56, 2.38, {"grab_prog": 0.0, "fused": true, "heart_wind": 0.48, "pump_wind": 0.42, "shoulder_wind": 0.25, "wind": 0.35})

		# 4. 尖塔首领 · 盲眼司祭
		_panel_bg(panels[3], "04 · 尖塔首领 · 盲眼司祭", "千眼灵视光轮 + 圣金电弧 + 孢子肺荧光孢雾")
		edraw.draw_priest(self, panels[3].position + Vector2(256, 372), 0.72, 1.85, {"wind": 0.55, "kind": "priest_eyes"})

		# 5. 心室首领 · 半苏醒造物主
		_panel_bg(panels[4], "05 · 心室首领 · 半苏醒造物主（三阶）", "双层反转神圣审判大阵 + 圣裁武装电弧 + 律心脉冲")
		edraw.draw_creator(self, panels[4].position + Vector2(276, 372), 0.23, 2.15, {"phase": 3, "kind": "sacred", "opening": 0.85, "arm_wind": 0.45, "heart_wind": 0.45})

		# 6. 无尽首领 · 深渊主宰
		_panel_bg(panels[5], "06 · 无尽首领 · 深渊主宰", "脚底+核心深渊裂隙漩涡法阵 + 回响变色双层电弧")
		edraw.draw_endless_sovereign(self, panels[5].position + Vector2(268, 368), 0.62, 1.92, {"wind": 0.52, "echo_mode": "spire"})

class _EliteCanvas extends "res://ink.gd":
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
			draw_texture_rect(bg_tex, r, false, Color(0.22, 0.19, 0.22, 1.0))
		else:
			draw_rect(r, Color("140d0f"))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 46), Color("0a0709dd"))
		draw_line(r.position + Vector2(0, r.size.y - 32), r.position + Vector2(r.size.x, r.size.y - 32), Color("5e422b"), 2.0)
		draw_rect(r, Color("8c6239"), false, 2.0)
		draw_string(serif, r.position + Vector2(16, 30), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32, 18, Color("ffe2b2"))
		draw_string(ui_font, r.position + Vector2(16, r.size.y - 10), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32, 13, Color("b9a8a2"))

	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a0709"))
		draw_string(serif, Vector2(28, 40), "《圣骸深潜》全章节精英怪与词条精英光环精修总览", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f6dfc0"))
		var panels: Array[Rect2] = [
			Rect2(20, 56, 772, 408),
			Rect2(808, 56, 772, 408),
			Rect2(20, 476, 772, 408),
			Rect2(808, 476, 772, 408),
		]

		# 1. 肉渠/熔炉精英：蜂巢蟹 + 血泵司祭 + 共生词条毒蟾
		_panel_bg(panels[0], "01 · 蜂巢蟹（喷口余烬）+ 血泵司祭（沸血热雾）+ 共生词条毒蟾", "蜂巢六联喷口冒烟火星 / 血泵心腺喷沸血雾 / 词条共生光环")
		var u_hive := {"shell": 1, "limbs": [{"broken": false, "grafted": true, "limb_part": "back_hive", "drop_part": 7}]}
		var u_pump := {"shell": 1, "limbs": [{"broken": false}], "traits": {"tr_thorns_shell": 2}}
		var u_toad := {"shell": 1, "limbs": [{"broken": false}], "traits": {"tr_link_shield": 2}}
		edraw.draw_crab(self, u_hive, panels[0].position + Vector2(195, 272), 0.62, 2.34, 0.0, 0.25)
		edraw.draw_pump_priest(self, u_pump, panels[0].position + Vector2(450, 265), 1.05, 1.85, 0.0, 0.35)
		edraw.draw_split_reef(self, 2, u_toad, panels[0].position + Vector2(645, 272), 0.85, 1.72, 0.0, 0.0)

		# 2. 熔炉重精英：蛛皇母机（震囊热浪沸雾+双关节液压汽）+ 词条血电哨兵
		_panel_bg(panels[1], "02 · 蛛皇母机（震囊热浪涡环+沸雾+液压汽）+ 裂膜词条哨兵", "震囊蓄力爆发热浪涡环与琥珀电弧 / 词条警戒红电")
		var u_sp := {"shell": 1, "limbs": [{"broken": false}]}
		var u_sen := {"shell": 1, "limbs": [{"socket_id": "arm_socket", "broken": false}, {"socket_id": "shoulder_socket", "broken": false}], "traits": {"tr_ward_crush": 2}}
		edraw.draw_spider(self, u_sp, panels[1].position + Vector2(265, 272), 0.92, 1.88, {"wind": 0.65, "shaking": true})
		edraw.draw_sentinel(self, u_sen, panels[1].position + Vector2(610, 266), 0.86, 1.58, 0.0, 0.40)

		# 3. 骨钟精英：骨翼秃鹫 + 发条调律虫（钟鸣声波）+ 撞锤傀儡
		_panel_bg(panels[2], "03 · 骨翼秃鹫（骨屑毒雾）+ 发条调律虫（钟鸣波纹）+ 撞锤傀儡", "补齐骨翼秃鹫展翼雾效与发条调律虫金色声波震荡环")
		var u_ok := {"shell": 1, "limbs": [{"broken": false}]}
		edraw.draw_bell_chassis(self, 2, u_ok, panels[2].position + Vector2(165, 262), 0.92, 1.80, 0.0, 0.30)
		edraw.draw_bell_chassis(self, 3, u_ok, panels[2].position + Vector2(400, 268), 0.95, 1.92, 0.0, 0.25)
		edraw.draw_bell_chassis(self, 1, u_ok, panels[2].position + Vector2(625, 264), 0.90, 2.35, 0.0, 0.35)

		# 4. 心室精英全家福：裂变天使 + 黄金齿轮卫 + 圣骸拟态体 + 律法执行官
		_panel_bg(panels[3], "04 · 心室精英：裂变天使 + 黄金齿轮卫 + 圣骸拟态体 + 律法执行官", "圣印金电 / 金轮火星 / 裂变紫电血雾 / 悬浮审判法阵")
		edraw.draw_fission_angel(self, u_ok, panels[3].position + Vector2(115, 262), 0.84, 1.82, 0.0, 0.45)
		edraw.draw_chamber_court(self, 1, u_ok, panels[3].position + Vector2(305, 266), 0.84, 1.75, 0.0, 0.30)
		edraw.draw_chamber_court(self, 2, u_ok, panels[3].position + Vector2(495, 266), 0.84, 1.88, 0.0, 0.35)
		edraw.draw_chamber_court(self, 3, u_ok, panels[3].position + Vector2(672, 262), 0.84, 1.95, 0.0, 0.40)

func _init():
	call_deferred("_run")

func _capture_img(node: Node) -> Image:
	for _k in 5:
		if node and "paused" in node:
			node.paused = false
		if node and node.has_method("queue_redraw"):
			node.queue_redraw()
		await process_frame
	if node and "paused" in node:
		node.paused = false
		node.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _capture_reef_boss(zone_id: String, t_sec: float) -> ImageTexture:
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 4
	reef.store.data.bell_unlocked = true
	reef.store.data.dive_zone = zone_id
	reef.trip = {
		"zone": zone_id, "phase": "fight", "room": "H",
		"hp": 96, "ward": 24, "cool": [], "charge": 60,
		"depth": 1, "path": "H", "visited": "ABDEGH", "side": 4,
		"log": [], "amount": 0, "points": 30, "seed": 42,
		"route": 0, "goal": -1, "stop": "", "wins": 0,
		"mutations": [],
	}
	reef.journey.r = reef.trip
	reef.fight()
	reef.paused = false
	reef.time = t_sec
	# 模拟蓄力状态以展现首领热浪/钟鸣/钻转高光
	reef.d.next_hit = reef.d.clock + 55
	var full := await _capture_img(reef)
	reef.queue_free()
	await process_frame
	# 裁剪首领特写区域（包含完整身体、蒸汽与钻/锤特效）
	var crop := full.get_region(Rect2i(780, 170, 680, 560))
	return ImageTexture.create_from_image(crop)

func _run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.size = Vector2i(1600, 900)

	var w_tex := await _capture_reef_boss("reef", 2.15)
	var o_tex := await _capture_reef_boss("bell", 1.92)

	var b := _Boss6Canvas.new()
	b.warden_tex = w_tex
	b.overseer_tex = o_tex
	root.add_child(b)
	var img_b := await _capture_img(b)
	img_b.save_png("res://build/boss-vfx-all6-showcase.png")
	print("Saved res://build/boss-vfx-all6-showcase.png")
	b.queue_free()
	await process_frame

	var e := _EliteCanvas.new()
	root.add_child(e)
	var img_e := await _capture_img(e)
	img_e.save_png("res://build/elite-vfx-all-showcase.png")
	print("Saved res://build/elite-vfx-all-showcase.png")
	e.queue_free()
	await process_frame

	quit(0)
