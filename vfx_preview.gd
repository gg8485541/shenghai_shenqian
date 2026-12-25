extends SceneTree
# 渲染两张 1600x900 战斗特效与三段攻击动作实机验收图：
# 1. build/vfx-showcase-preview.png（2x2 四格厚涂手绘 VFX 总览：肉钻气浪+准星 / 血镰月牙斩+血沫 / 放压冲击爆花 / 手绘护膜+地裂+烈焰弹幕）
# 2. build/vfx-reef-combat.png（真实 reef.tscn 熔炉实战高光帧，与旧版白线图直接对照）

const Diver := preload("res://diver.gd")
const VfxDraw := preload("res://vfx_draw.gd")

class _VfxShowcase extends "res://ink.gd":
	var diver = Diver.new()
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
			draw_texture_rect(bg_tex, r, false, Color(0.28, 0.24, 0.25, 1.0))
		else:
			draw_rect(r, Color("140d0f"))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 54), Color("0a0709dd"))
		draw_line(r.position + Vector2(0, r.size.y - 46), r.position + Vector2(r.size.x, r.size.y - 46), Color("5e422b"), 2.0)
		draw_rect(r, Color("8c6239"), false, 2.0)
		draw_string(serif, r.position + Vector2(20, 34), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("ffe2b2"))
		draw_string(ui_font, r.position + Vector2(r.size.x - 320, 33), sub, HORIZONTAL_ALIGNMENT_RIGHT, 300, 14, Color("b9a8a2"))

	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a0709"))
		draw_string(serif, Vector2(36, 44), "《圣骸深潜》暗黑厚涂手绘战斗特效 + 主角三段攻击动作实机对照（Nano Banana 3 原生透明 2K）", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("f6dfc0"))
		var panels: Array[Rect2] = [
			Rect2(20, 62, 772, 404),
			Rect2(808, 62, 772, 404),
			Rect2(20, 480, 772, 404),
			Rect2(808, 480, 772, 404),
		]

		# 1. 肉钻螺旋突刺气浪锥 + 复眼炼金准星
		_panel_bg(panels[0], "01 · 肉钻螺旋突刺 + 炼金复眼准星", "取代旧版 6 条直线与细激光")
		var f1 := panels[0].position + Vector2(180, 358)
		var tgt1 := panels[0].position + Vector2(610, 220)
		diver.draw(self, [0, 2, 4, 6, 7, 8], f1, 0.56, 1.4, tgt1, {"combat": true, "thrust": 0.85, "extension": 160.0, "slot0_age": 0.14}, {})
		VfxDraw.draw_aim_beam(self, diver.joints[3], tgt1, 0.92, A, 1.4)
		VfxDraw.draw_pierce_cone(self, diver.joints[0] + Vector2(30, 0), (tgt1 - diver.joints[0]).angle(), 0.92, 340.0, Color("ffd8a0"))

		# 2. 血镰月牙厚涂斩击 + 命中血沫飙溅
		_panel_bg(panels[1], "02 · 血镰月牙厚涂斩击 + 血沫飙溅", "三段挥斩过冲 + 取代纯色圆弧")
		var f2 := panels[1].position + Vector2(210, 358)
		var tgt2 := panels[1].position + Vector2(560, 230)
		diver.draw(self, [1, 3, 5, 6, 24, 9], f2, 0.56, 1.8, tgt2, {"combat": true, "slash": 0.90, "slot0_age": 0.13}, {})
		VfxDraw.draw_slash(self, tgt2 + Vector2(-46, 0), 0.90, "blood", 320.0, 0.0)
		VfxDraw.draw_hit_splatter(self, tgt2 + Vector2(28, 8), 0.88, Color("ff929e"), 0.4, 210.0)

		# 3. 放压爆破 & 锅炉热浪冲击波（彻底消灭交叉大白线！）
		_panel_bg(panels[2], "03 · 放压爆破 & 碎骨热浪冲击波", "彻底干掉旧版交叉白直线")
		var f3 := panels[2].position + Vector2(165, 358)
		var tgt3 := panels[2].position + Vector2(540, 235)
		diver.draw(self, [0, 2, 4, 6, 7, 8], f3, 0.54, 2.2, tgt3, {"combat": true, "heat": 1.0, "slot2_age": 0.14, "aberration_tier": 2, "pressure": 0.85}, {})
		VfxDraw.draw_blast_burst(self, tgt3, 0.72, Color("ff9742"), 340.0)
		VfxDraw.draw_slash(self, tgt3 + Vector2(-28, -8), 0.78, "steel", 260.0, -0.20)

		# 4. 手绘青金护膜罩 + 撞桩地裂 + 蜂巢烈焰弹幕
		_panel_bg(panels[3], "04 · 手绘青金护膜 + 地裂 + 烈焰弹幕", "取代 4 条青弧与小白圆点")
		var f4 := panels[3].position + Vector2(180, 358)
		var tgt4 := panels[3].position + Vector2(640, 220)
		diver.draw(self, [11, 2, 4, 6, 7, 8], f4, 0.55, 2.6, tgt4, {"combat": true, "block": 0.9, "slot4_age": 0.15, "stomp": 0.65}, {})
		VfxDraw.draw_ward_barrier(self, f4 - Vector2(0, 118), 146.0, 2.6, 0.55)
		VfxDraw.draw_ground_shock(self, f4, 0.34, Color("ff9742"))
		for bi in 4:
			var bp := Vector2(f4.x + 170.0 + float(bi) * 95.0, f4.y - 210.0 + sin(float(bi) * 1.4) * 42.0)
			VfxDraw.draw_bolt(self, bp, bp - Vector2(36, -8), bi % 2 == 1, 2.6)

func _init():
	call_deferred("_run")

func _capture(node: Node, path: String):
	for _k in 5:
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

	# 1. 2x2 厚涂 VFX 总览
	var show := _VfxShowcase.new()
	root.add_child(show)
	await _capture(show, "res://build/vfx-showcase-preview.png")
	show.queue_free()
	await process_frame

	# 2. 真实 reef.tscn 熔炉实战高光帧（与旧版白线图直接对照）
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 4
	reef.store.data.furnace_unlocked = true
	reef.store.data.dive_zone = "furnace"
	reef.store.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_pustule_sac", "gland": "seed_shoulder_maw"}
	reef.trip = {
		"zone": "furnace", "phase": "fight", "room": "G",
		"hp": 96, "ward": 24, "cool": [], "charge": 88,
		"depth": 1, "path": "B", "visited": "ABDE", "side": 4,
		"log": [], "amount": 0, "points": 30, "seed": 42,
		"route": 0, "goal": -1, "stop": "", "wins": 0,
		"mutations": ["mut_blood_tax", "mut_overclock_vent", "mut_flesh_echo"],
	}
	reef.journey.r = reef.trip
	reef.fight()
	for _k in 140:
		reef.time += 0.01
		reef._advance_visuals(0.01)
		reef.d.tick()
		if reef.d.over():
			break
	# 注入同步高光帧：放压爆破 + 护膜激活 + 复眼准星 + 敌方受击飞溅 + 火弹在途
	reef.d.pressure = 88.0
	reef.d.ward = 24.0
	reef.events["blast"] = reef.time - 0.14
	reef.events["use6"] = reef.time - 0.10
	reef.events["slot0"] = reef.time - 0.13
	reef.events["guard"] = reef.time - 0.12
	if reef.enemy_flash.size() > 0:
		reef.enemy_flash[0] = 0.85
	reef.bolts.append([reef.d.clock * 0.01 - 0.16, 0, 1, 0, 0.42])
	reef.bolts.append([reef.d.clock * 0.01 - 0.24, 1, 2, 0, 0.45])
	await _capture(reef, "res://build/vfx-reef-combat.png")
	reef.queue_free()
	await process_frame

	print("All VFX previews rendered successfully.")
	quit(0)
