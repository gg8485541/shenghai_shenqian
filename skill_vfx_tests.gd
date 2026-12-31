extends SceneTree

const Lab := preload("res://lab_data.gd")
const Registry := preload("res://organ_registry.gd")
const Circuit := preload("res://circuit.gd")
const Fight := preload("res://reef_fight.gd")
const Diver := preload("res://diver.gd")
const VfxDraw := preload("res://vfx_draw.gd")
const PartVfx := preload("res://part_vfx.gd")
const ArmWeapons := preload("res://arm_weapons.gd")
const WeaponEvo := preload("res://weapon_evolution.gd")

const VALID_STYLES := ["slash", "pierce", "beam", "arc", "wave", "burst", "tendril", "ward", "summon", "impact", "haste_arc", "support"]
const VALID_ELEMS := ["fire", "blood", "frost", "arc", "blight", "sacred", "abyss", "steel"]
const BATCH1_IDS := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 28, 29]

var checked := 0
var failed := 0

func check(ok: bool, label: String):
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)

class _Phase1Showcase extends "res://ink.gd":
	var diver = Diver.new()
	var bg_tex: Texture2D = null
	var serif := SystemFont.new()
	var ui_font := SystemFont.new()
	var sim_flights = null
	var flight_targets := [Vector2(570, 695), Vector2(675, 635), Vector2(720, 745)]

	func point(i: int) -> Vector2:
		if i >= 0 and i < flight_targets.size():
			return flight_targets[i]
		return flight_targets[0]

	var HERO := Vector2(180, 815)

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
		draw_rect(r, Color("8c6239"), false, 2.0)
		draw_string(serif, r.position + Vector2(18, 32), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffe2b2"))
		draw_string(ui_font, r.position + Vector2(r.size.x - 320, 31), sub, HORIZONTAL_ALIGNMENT_RIGHT, 300, 14, Color("b9a8a2"))

	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a0709"))
		draw_string(serif, Vector2(32, 42), "Phase 1 技能特效总览 · 统一 vfx_pulse 管线 / 144 个 +8 终极分支 / 器官弹道 / 裂变背臂", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f6dfc0"))
		var panels: Array[Rect2] = [
			Rect2(20, 58, 772, 406),
			Rect2(808, 58, 772, 406),
			Rect2(20, 478, 772, 406),
			Rect2(808, 478, 772, 406),
		]
		var now := 2.4

		# Panel 1: Batch-1 +8 ultimates (00 drill_detonate + 04 boiler_superheat + 08 piston_seismic_crack)
		_panel_bg(panels[0], "01 · 第一批 +8 终极技（掘进引爆 / 过热双爆 / 裂地重桩）", "分段刀光 / 冲击环 / 厚涂碎片")
		var f1 := panels[0].position + Vector2(165, 358)
		var t1 := panels[0].position + Vector2(585, 228)
		diver.draw(self, [0, 2, 4, 6, 7, 8], f1, 0.54, now, t1, {"combat": true, "thrust": 0.72, "extension": 110.0, "slot0_age": 0.14}, {})
		var fx1: Array = [
			{"style": "pierce", "elem": "fire", "src_pos": diver.joints[0], "dst_pos": t1, "t0": now - 0.12, "dur": 0.48, "tier": 8, "meta": {"multi": 3}},
			{"style": "burst", "elem": "fire", "src_pos": diver.joints[2], "dst_pos": t1 + Vector2(20, -10), "t0": now - 0.14, "dur": 0.48, "tier": 8, "meta": {"code": "boiler_superheat"}},
			{"style": "wave", "elem": "fire", "src_pos": diver.joints[5], "dst_pos": t1 + Vector2(-40, 45), "t0": now - 0.16, "dur": 0.48, "tier": 8, "meta": {"code": "piston_seismic_crack"}},
		]
		VfxDraw.draw_skill_fx(self, fx1, now, {"blood_level": 2, "debris_on": true, "flash_on": true, "mild_gore": false})

		# Panel 2: Batch-2 elemental +8 (13 cryo_spike + 15 arc_pierce + 27 halo_verdict)
		_panel_bg(panels[1], "02 · 第二批 +8 元素终极技（永冻锥 / 雷矛贯心 / 棱光定罪）", "动态电弧 / 冰晶 / 圣光")
		var f2 := panels[1].position + Vector2(165, 358)
		var t2 := panels[1].position + Vector2(590, 225)
		diver.draw(self, [13, 19, 30, 35, 27, 68], f2, 0.54, now, t2, {"combat": true, "slot0_age": 0.14}, {})
		var fx2: Array = [
			{"style": "wave", "elem": "frost", "src_pos": diver.joints[2], "dst_pos": t2 + Vector2(-35, 36), "t0": now - 0.15, "dur": 0.48, "tier": 8, "meta": {"code": "reactor_zero"}},
			{"style": "arc", "elem": "arc", "src_pos": diver.joints[0], "dst_pos": t2, "t0": now - 0.10, "dur": 0.48, "tier": 8, "meta": {"code": "arc_pierce"}},
			{"style": "beam", "elem": "sacred", "src_pos": diver.joints[4], "dst_pos": t2 + Vector2(36, -32), "t0": now - 0.12, "dur": 0.48, "tier": 8, "meta": {"code": "halo_verdict"}},
		]
		VfxDraw.draw_skill_fx(self, fx2, now, {"blood_level": 2, "debris_on": true, "flash_on": true, "mild_gore": false})

		# Panel 3: Mid-air organ flights (mortar + icicles + eye_beam bounce + missiles)
		_panel_bg(panels[2], "03 · 非武器器官 flights 空中弹道渲染", "迫击炮 / 冰棱 / 千眼弹射 / 追踪飞弹")
		var f3 := panels[2].position + Vector2(160, 356)
		HERO = f3
		var t3: Vector2 = flight_targets[0]
		diver.draw(self, [16, 44, 46, 12, 26, 65], f3, 0.54, now, t3, {"combat": true, "slot0_age": 0.16}, {})
		if sim_flights != null:
			VfxDraw.draw_organ_flights(self, sim_flights, diver.joints, now, {"blood_level": 2, "mild_gore": false})

		# Panel 4: Fission spine slot-4 arm + defensive +8 ward aura + dual blood moon
		_panel_bg(panels[3], "04 · 裂变背臂(槽4) + +8 防守护膜光环 + 双月连斩", "护膜按系着色 + 槽4主臂发招")
		var f4 := panels[3].position + Vector2(165, 358)
		var t4 := panels[3].position + Vector2(585, 228)
		diver.draw(self, [1, 21, 32, 33, 17, 69], f4, 0.54, now, t4, {"combat": true, "slot0_age": 0.13, "slot4_age": 0.15}, {})
		var fx4: Array = [
			{"style": "ward", "elem": "sacred", "src_pos": diver.joints[1], "dst_pos": f4 + Vector2(0, -135), "t0": now - 0.12, "dur": 0.48, "tier": 8, "meta": {"code": "china_glaze"}},
			{"style": "slash", "elem": "blood", "src_pos": diver.joints[4], "dst_pos": t4, "t0": now - 0.10, "dur": 0.48, "tier": 8, "meta": {"code": "sickle_dual_moon", "dual": true}},
			{"style": "slash", "elem": "sacred", "src_pos": diver.joints[4], "dst_pos": t4 + Vector2(-60, -24), "t0": now - 0.14, "dur": 0.36, "tier": 0, "meta": {"organ": 17, "slot": 4}},
		]
		VfxDraw.draw_skill_fx(self, fx4, now, {"blood_level": 2, "debris_on": true, "flash_on": true, "mild_gore": false})

class _Phase2Showcase extends "res://ink.gd":
	var diver = Diver.new()
	var bg_tex: Texture2D = null
	var serif := SystemFont.new()
	var ui_font := SystemFont.new()
	var sim_z1 = null
	var sim_z2 = null
	var sim_st = null
	var pts_z1 := [Vector2(500, 325), Vector2(670, 325), Vector2(560, 210), Vector2(700, 210)]
	var pts_z2 := [Vector2(1380, 295), Vector2(1480, 220)]
	var pts_st := [Vector2(190, 690), Vector2(360, 690), Vector2(530, 690), Vector2(700, 690)]
	var active_pts: Array = []

	func point(i: int) -> Vector2:
		if i >= 0 and i < active_pts.size():
			return active_pts[i]
		return Vector2(560, 300)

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
			draw_texture_rect(bg_tex, r, false, Color(0.22, 0.19, 0.21, 1.0))
		else:
			draw_rect(r, Color("140d0f"))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 48), Color("0a0709dd"))
		draw_rect(r, Color("8c6239"), false, 2.0)
		draw_string(serif, r.position + Vector2(18, 32), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffe2b2"))
		draw_string(ui_font, r.position + Vector2(r.size.x - 320, 31), sub, HORIZONTAL_ALIGNMENT_RIGHT, 300, 14, Color("b9a8a2"))

	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a0709"))
		draw_string(serif, Vector2(32, 42), "Phase 2 技能特效总览 · 持续场域地标 / 敌方全状态 / 元素着色护膜 / +3 链电", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f6dfc0"))
		var panels: Array[Rect2] = [
			Rect2(20, 58, 772, 406),
			Rect2(808, 58, 772, 406),
			Rect2(20, 478, 772, 406),
			Rect2(808, 478, 772, 406),
		]
		var now := 2.6
		var opts := {"blood_level": 2, "debris_on": true, "flash_on": true, "mild_gore": false}

		# Panel 1: Floor Zones & Tethers (hot_zone + frost_rail + snare + ember_fuses)
		_panel_bg(panels[0], "01 · 地面持续场域与连线（烙铁热区 / 双排冰轨 / 绞索 / 引火线）", "Nano Banana 3 透明图集 + 透视地标")
		var f1 := panels[0].position + Vector2(150, 360)
		active_pts = pts_z1
		if sim_z1 != null:
			VfxDraw.draw_battlefield_zones(self, sim_z1, f1, diver.joints, now, "ground", opts)
		diver.draw(self, [0, 40, 4, 6, 61, 66], f1, 0.50, now, pts_z1[0], {"combat": true}, {})
		for ep in pts_z1:
			disk(ep, 22.0, Color("2a1a1f"))
			ring(ep, 22.0, Color("8c6239"), 2.0)
		if sim_z1 != null:
			VfxDraw.draw_battlefield_zones(self, sim_z1, f1, diver.joints, now, "overlay", opts)

		# Panel 2: Hero Field & Stance Landmarks (prism + decoy + sacred_nail + pilgrim + pain_hood)
		_panel_bg(panels[1], "02 · 场域与姿态地标（火控棱镜 / 折光替身 / 圣钉 / 跪甲 / 痛觉罩）", "不遮挡头顶血条与蓄力条")
		var f2 := panels[1].position + Vector2(180, 360)
		active_pts = pts_z2
		if sim_z2 != null:
			VfxDraw.draw_battlefield_zones(self, sim_z2, f2, diver.joints, now, "ground", opts)
		diver.draw(self, [12, 42, 29, 54, 27, 70], f2, 0.50, now, pts_z2[0], {"combat": true}, {})
		disk(pts_z2[0], 28.0, Color("2a1a1f"))
		ring(pts_z2[0], 28.0, Color("8c6239"), 2.0)
		if sim_z2 != null:
			VfxDraw.draw_battlefield_zones(self, sim_z2, f2, diver.joints, now, "overlay", opts)

		# Panel 3: All Enemy Statuses (Frozen cage / Stasis / Blight / Judge / Hex / Anti-heal Seal)
		_panel_bg(panels[2], "03 · 敌方全状态特效（冻结冰笼 / 麻痹电弧 / 孢蚀云 / 审判 / 血咒 / 封修）", "普通敌群与全首领统一渲染")
		active_pts = pts_st
		var st_labels := ["冻结 + 锁定", "麻痹 + 孢蚀", "审判 + 灼烧", "血咒 + 封修 + 破口"]
		for si in 4:
			var sp: Vector2 = pts_st[si]
			disk(sp, 30.0, Color("24161c"))
			ring(sp, 30.0, Color("7a5a44"), 2.0)
			if sim_st != null:
				VfxDraw.draw_enemy_statuses(self, sim_st, si, sp, 0.92, now, opts)
			draw_string(ui_font, sp + Vector2(-52, 92), st_labels[si], HORIZONTAL_ALIGNMENT_CENTER, 104, 14, Color("e6d4be"))

		# Panel 4: Element-tinted Ward Barriers (Fire / Frost / Sacred / Abyss) + wet_arc chain
		_panel_bg(panels[3], "04 · 元素着色护膜（熔渣火 / 霜穹冰 / 重釉圣 / 殉道渊）+ 湿电链", "按 ward_ledger 来源动态着色")
		var elems := ["fire", "frost", "sacred", "abyss"]
		var enames := ["熔渣厚炉(火)", "霜雾穹顶(冰)", "重釉圣壁(圣)", "殉道血壳(渊)"]
		for ei in 4:
			var cx: float = panels[3].position.x + 100.0 + float(ei) * 185.0
			var cy: float = panels[3].position.y + 245.0
			VfxDraw.draw_ward_barrier(self, Vector2(cx - 28.0, cy), 86.0, now, 0.35, elems[ei], false)
			draw_string(ui_font, Vector2(cx - 56.0, cy + 124.0), enames[ei], HORIZONTAL_ALIGNMENT_CENTER, 112, 14, VfxDraw.element_color(elems[ei], false))
		var wet_fx: Array = [
			{"style": "arc", "elem": "arc", "src_pos": panels[3].position + Vector2(120, 120), "dst_pos": panels[3].position + Vector2(410, 110), "t0": now - 0.08, "dur": 0.36, "tier": 3, "meta": {}},
			{"style": "arc", "elem": "arc", "src_pos": panels[3].position + Vector2(410, 110), "dst_pos": panels[3].position + Vector2(680, 130), "t0": now - 0.12, "dur": 0.36, "tier": 3, "meta": {}},
		]
		VfxDraw.draw_skill_fx(self, wet_fx, now, opts)

class _Phase3Showcase extends "res://ink.gd":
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
			draw_texture_rect(bg_tex, r, false, Color(0.22, 0.19, 0.21, 1.0))
		else:
			draw_rect(r, Color("140d0f"))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 48), Color("0a0709dd"))
		draw_rect(r, Color("8c6239"), false, 2.0)
		draw_string(serif, r.position + Vector2(18, 32), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffe2b2"))
		draw_string(ui_font, r.position + Vector2(r.size.x - 320, 31), sub, HORIZONTAL_ALIGNMENT_RIGHT, 300, 14, Color("b9a8a2"))

	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), Color("0a0709"))
		draw_string(serif, Vector2(32, 42), "Phase 3 技能特效总览 · +8 角色常驻进化徽光 / 36 款手臂武器与 144 质变命中差异化", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f6dfc0"))
		var panels: Array[Rect2] = [
			Rect2(20, 58, 772, 406),
			Rect2(808, 58, 772, 406),
			Rect2(20, 478, 1560, 406),
		]
		var now := 2.8
		var opts := {"blood_level": 2, "debris_on": true, "flash_on": true, "mild_gore": false}

		# Panel 1: +8 Left (Offense) vs Right (Defense/Utility) Diver Rig Ambient Evolution
		_panel_bg(panels[0], "01 · +8 角色常驻外观徽光（左：进攻爆发左项 / 右：守护循环右项）", "六槽挂点紧凑法阵 · 零裁边")
		var fx_left := {
			0: {"tier": 8, "branch8": "drill_detonate"},
			1: {"tier": 8, "branch8": "shield_grind_front"},
			2: {"tier": 8, "branch8": "boiler_superheat"},
			3: {"tier": 8, "branch8": "eye_weakpoint_expose"},
			4: {"tier": 8, "branch8": "hive_seeker_salvo"},
			5: {"tier": 8, "branch8": "piston_seismic_crack"},
		}
		var fx_right := {
			0: {"tier": 8, "branch8": "cryo_dome"},
			1: {"tier": 8, "branch8": "china_glaze"},
			2: {"tier": 8, "branch8": "reactor_turbine"},
			3: {"tier": 8, "branch8": "crown_tithe"},
			4: {"tier": 8, "branch8": "halo_grace"},
			5: {"tier": 8, "branch8": "kneel_vow"},
		}
		var fl := panels[0].position + Vector2(210, 365)
		var fr := panels[0].position + Vector2(560, 365)
		diver.draw(self, [0, 2, 4, 6, 7, 8], fl, 0.54, now, fl + Vector2(200, -100), {"combat": false}, fx_left)
		diver.draw(self, [13, 21, 30, 35, 27, 69], fr, 0.54, now, fr + Vector2(200, -100), {"combat": false, "skeleton": "hover"}, fx_right)
		draw_string(ui_font, fl + Vector2(-78, 22), "+8 左项 · 爆发旋转阵", HORIZONTAL_ALIGNMENT_CENTER, 156, 14, Color("ff9742"))
		draw_string(ui_font, fr + Vector2(-78, 22), "+8 右项 · 守护逆旋环", HORIZONTAL_ALIGNMENT_CENTER, 156, 14, Color("ffe08c"))

		# Panel 2: Weapon Evolution Self + Hit Differentiation
		_panel_bg(panels[1], "02 · 武器质变（tier=5）触发与命中差异化", "按质变状态着色 · 次级缩放防遮挡")
		var evo_samples := [
			["冰核崩解(霜)", "wave", "frost"],
			["过载跳弧(电)", "arc", "arc"],
			["回火爆燃(火)", "burst", "fire"],
			["割脉回响(血)", "slash", "blood"],
		]
		for ei in 4:
			var cx: float = panels[1].position.x + 110.0 + float(ei) * 182.0
			var cy: float = panels[1].position.y + 230.0
			var sp_e: Array = evo_samples[ei]
			var efx: Array = [{
				"style": str(sp_e[1]),
				"elem": str(sp_e[2]),
				"src_pos": Vector2(cx - 85.0, cy + 20.0),
				"dst_pos": Vector2(cx + 10.0, cy),
				"t0": now - 0.11,
				"dur": 0.36,
				"tier": 5,
				"meta": {"evo": true, "scale": 0.72},
			}]
			VfxDraw.draw_skill_fx(self, efx, now, opts)
			draw_string(ui_font, Vector2(cx - 58.0, cy + 128.0), str(sp_e[0]), HORIZONTAL_ALIGNMENT_CENTER, 116, 14, VfxDraw.element_color(str(sp_e[2]), false))

		# Panel 3: All 6 Weapon Families Impact Palette
		_panel_bg(panels[2], "03 · 六大武器分类命中特效对照（冷兵器 / 热武器 / 魔法 / 飞剑 / 盾牌反击 / 弓弩）", "36 款武器全覆盖 · 0.64× 次级层不压主技")
		var fam_samples := [
			["冷兵器 · 割脉弯镰", "scythe", "slash", "blood"],
			["热武器 · 脉冲电铳", "coil", "arc", "arc"],
			["魔法 · 孢雾灯笼", "venom", "summon", "blight"],
			["飞剑 · 浮光剑阵", "swords", "slash", "sacred"],
			["盾牌 · 凝霜镜盾", "mirror", "ward", "frost"],
			["弓弩 · 鹰眼长弓", "markbow", "beam", "sacred"],
		]
		for fi in 6:
			var fx_x: float = panels[2].position.x + 130.0 + float(fi) * 255.0
			var fx_y: float = panels[2].position.y + 235.0
			var fs: Array = fam_samples[fi]
			ArmWeapons.draw_icon(self, str(fs[1]), Vector2(fx_x - 62.0, fx_y - 72.0), 1.15, -0.22)
			var wfx: Array = [{
				"style": str(fs[2]),
				"elem": str(fs[3]),
				"src_pos": Vector2(fx_x - 75.0, fx_y + 10.0),
				"dst_pos": Vector2(fx_x + 15.0, fx_y),
				"t0": now - 0.10,
				"dur": 0.34,
				"tier": 0,
				"meta": {"weapon": str(fs[1]), "scale": 0.68},
			}]
			VfxDraw.draw_skill_fx(self, wfx, now, opts)
			draw_string(ui_font, Vector2(fx_x - 90.0, fx_y + 126.0), str(fs[0]), HORIZONTAL_ALIGNMENT_CENTER, 180, 14, VfxDraw.element_color(str(fs[3]), false))

func _init():
	call_deferred("_run")

func _make_circuit(part: int, fx: Dictionary, slot: int):
	var parts := Circuit.FIRE.duplicate()
	parts[slot] = part
	if part == 32:
		parts[4] = 11
	if slot == 4 and Registry.slot_of(part) == 0:
		parts[2] = 32
	var d = Circuit.new(parts, true, true, 0, 0, true, {slot: fx})
	d.clock = 200
	d.next_hit = 240
	d.hp = 48
	d.pressure = 50
	d.eggs = 3
	d.ichor_enabled = true
	d.ichor = 12.0
	d.player_statuses = {"bleed": 2, "blight": 1}
	d.last_borrow_shape = "single"
	d.targets.clear()
	for j in 4:
		var t = d.unit(450)
		t.hp = 320
		t.row = j % 2
		t.shell = 100
		t.burn = 4
		t.blood = 8
		t.blight = 2
		d.targets.append(t)
	return d

func _test_all_72_organs():
	var mapped := 0
	for id in Registry.all_ids():
		var elem := Circuit.vfx_element_of(id)
		var arch := Circuit.vfx_archetype_of(id)
		if elem in VALID_ELEMS and arch in VALID_STYLES:
			mapped += 1
	check(mapped == 72, "all 72 organs map to valid VFX element and archetype (got %d)" % mapped)

func _capture_base(d, events: Array):
	d.vfx_pulse.connect(func(style, elem, src, dst, tier, meta):
		if tier < 8: events.append([style, elem, src, dst, meta])
	)

func _test_action_feedback():
	for pid in [10, 12, 16, 23, 26, 44, 46, 53]:
		var slot := Registry.slot_of(pid)
		var d = _make_circuit(pid, {"part": pid}, slot)
		var events := []
		_capture_base(d, events)
		d.perform(slot, d.root_event(slot))
		check(events.is_empty() and not d.flights.is_empty(), "%d has no premature impact" % pid)
		d.clock += 120
		d.impacts()
		check(not events.is_empty(), "%d shows its actual impact" % pid)

	for pid in [37, 38, 45, 54, 62, 69]:
		var slot := Registry.slot_of(pid)
		var d = _make_circuit(pid, {"part": pid}, slot)
		var events := []
		_capture_base(d, events)
		d.targets[2].shell = 1
		d.perform(slot, d.root_event(slot))
		match pid:
			37: check(events[0][0] == "wave" and events[0][3] == 2, "anchor hits lowest shell")
			38: check(events[0][0] == "support" and events[0][3] == -1, "self stitch stays on hero")
			45:
				check(events[0][0] == "ward" and events[0][3] == -1, "inhale shows shield")
				d.perform(slot, d.root_event(slot))
				check(events.back()[0] == "wave" and events.back()[3] >= 0, "exhale hits enemies")
			54, 69:
				check(events.is_empty(), "no hit during charge %d" % pid)
				d.clock += 210
				d._step_reactions_and_emergencies()
				check(events.any(func(e):return e[4].get("organ") == pid and e[3] >= 0), "delayed hit %d" % pid)
			62:
				check(events.is_empty(), "jelly does not attack on cast")
				d._step_reactions_and_emergencies()
				check(events[0][0] == "support" and events[0][3] == -1, "jelly heals at pulse time")
				d.hp = d.max_hp
				d.cd = [100, 400, 50, 75, 500, 0]
				d.clock += 100
				d._step_reactions_and_emergencies()
				check(d.cd[1] == 355 and events.back()[0] == "haste_arc" and events.back()[3] == 1, "jelly recharges the actual slot")

				d.cd.fill(0)
				d.clock += 100
				d._step_reactions_and_emergencies()
				check(events.back()[0] == "ward" and events.back()[3] == -1, "jelly fallback shows actual barrier")

	for pid in [39, 47, 51, 55, 56, 61, 71]:
		var slot := Registry.slot_of(pid)
		var d = _make_circuit(pid, {"part": pid}, slot)
		var events := []
		_capture_base(d, events)
		match pid:
			39: d._on_projectile_hit_for_passive(d.root_event(4), 0)
			47: d._on_cdr_overflow(80, 0)
			51:
				d.wait_start[slot] = 0
				d._step_reactions_and_emergencies()
			55: d._on_mycelial_debuff(0, "burn", d.root_event(0))
			56: d.deliver_enemy_projectile(1, 0, 32.0, true)
			61:
				d._add_ember_fuse(0, d.root_event(0))
				d._detonate_ember_fuses(d.root_event(0))
			71:
				for n in 3: d._on_recoil_natural_attack(d.root_event(0), 0)
		check(events.any(func(e):return e[4].get("organ") == pid and e[2] == slot), "non-ultimate reaction %d" % pid)

	var w = _make_circuit(0, {"part": 0, "weapon": "seasons", "weapon_level": 5, "weapon_picks": {"5": "a"}}, 0)
	var hits := []
	_capture_base(w, hits)
	ArmWeapons.fire(w, 0)
	check(hits.is_empty() and w.flights.size() == 3, "additional shots do not flash a false barrier")
	for idx in 3:
		w.clock = w.flights[0][0]
		w.impacts()
		check(hits.back()[1] == ["frost", "fire", "frost"][idx], "seasons hit %d matches blade" % idx)

func _test_pull_and_actions():
	for id in Registry.all_ids():
		var opts:=Lab.branch_options(id,8)
		var left:=VfxDraw.Ascension.action({"code":opts[0][0]})
		var right:=VfxDraw.Ascension.action({"code":opts[1][0]})
		check(left!="" and right!="" and left!=right,"distinct branch motions %d" % id)
	var room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.sound.muted=true
	room.d=_make_circuit(3,{"part":3},1)
	room.d.vfx_pulse.connect(room.receive_vfx)
	room.training=3
	room.time=1.0
	var start:Vector2=room.point(2)
	room.d.start_pull(2,1,385)
	check(start==room.point(2),"grapple never teleports on cast")
	room.time+=0.22
	var mid:Vector2=room.point(2)
	check(start.x-mid.x>100 and start.x-mid.x<180,"grapple short travel")
	room.d.start_pull(3,1,385)
	check(room.point(2)==mid,"independent target clocks")
	room.d.start_pull(2,1,500)
	check(room.point(2)==mid,"regrab resumes current position")
	room.time+=0.72
	room.d.clock+=94
	check(is_equal_approx(room.point(2).x,start.x) and room.d.targets[2].drag==500,"visual return preserves exposure duration")
	room.queue_free()

func _test_all_144_ultimates():
	# Batch 2: 60 organs x 2 = 120
	var b2_ok := 0
	for part in Registry.all_ids():
		if part in BATCH1_IDS:
			continue
		var slot: int = Registry.slot_of(part)
		var opts: Array = Lab.branch_options(part, 8)
		for opt in opts:
			var code: String = str(opt[0])
			var fx := {"part": part, "tier": 8, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": code}
			var d = _make_circuit(part, fx, slot)
			var caught: Array = []
			d.vfx_pulse.connect(func(arch, elem, src, dst, tier, meta):
				if tier == 8:
					caught.append([arch, elem, src, dst, meta])
			)
			match part:
				32: d.begin(0, 0, d.root_event(0))
				39: d._on_projectile_hit_for_passive(d.root_event(4), 0)
				47: d._on_cdr_overflow(150, 0)
				51: d._step_reactions_and_emergencies()
				55: d._on_mycelial_debuff(0, "blight", d.root_event(1))
				56: d.deliver_enemy_projectile(1, 0, 32.0, true)
				61:
					d._add_ember_fuse(0, d.root_event(1))
					d._detonate_ember_fuses(d.root_event(0))
				71:
					for _n in 3:
						d._on_recoil_natural_attack(d.root_event(0), 0)
				_:
					var ctx = d.root_event(slot)
					d.begin(slot, 0, ctx)
					d.perform(slot, ctx)
			var valid := caught.any(func(e):return e[0] in VALID_STYLES and e[0]!="haste_arc" and e[1] in VALID_ELEMS and e[4].get("code")==code)
			check(valid, "batch2 +8 vfx %d:%s" % [part, code])
			if valid:
				b2_ok += 1
	check(b2_ok == 120, "batch2 120/120 +8 options emit tier=8 vfx (got %d)" % b2_ok)

	# Batch 1: 12 organs x 2 = 24
	var b1_ok := 0
	for part in BATCH1_IDS:
		var slot: int = Registry.slot_of(part)
		var opts: Array = Lab.branch_options(part, 8)
		for opt in opts:
			var code: String = str(opt[0])
			var fx := {"part": part, "tier": 8, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": code}
			var caught: Array = []
			if part == 28:
				var parts28 := Circuit.FIRE.duplicate()
				parts28[4] = 28
				var f = Fight.new(parts28, true, true, 0, 0, true, {4: fx})
				f.vfx_pulse.connect(func(arch, elem, src, dst, tier, meta):
					if tier == 8:
						caught.append([arch, elem, src, dst, meta])
				)
				f.enter({"zone": "reef", "room": "A", "depth": 1, "hp": 80, "charge": 0, "ward": 0.0, "path": "B", "side": 4, "cool": [], "seed": 42, "hatch_pending": true})
			else:
				var d = _make_circuit(part, fx, slot)
				d.vfx_pulse.connect(func(arch, elem, src, dst, tier, meta):
					if tier == 8:
						caught.append([arch, elem, src, dst, meta])
				)
				if code == "sickle_dual_moon":
					d.targets[0].blood = 3
					var ctx1 = d.root_event(slot)
					d.begin(slot, 0, ctx1)
					d.perform(slot, ctx1)
				elif code == "sickle_crimson_tide":
					d.targets[0].blood = 6
					var ctx2 = d.root_event(slot)
					d.begin(slot, 0, ctx2)
					d.perform(slot, ctx2)
				elif code == "eye_break_chain":
					d.targets[0].marked = d.clock + 200
					d.targets[0].shell = 1
					d.hit(0, 10, 0, d.root_event(0), 20)
				elif code in ["pain_crimson_nova", "pain_martyr_ward"]:
					d.until = d.clock + 300
					d.self_inflict_damage(8.0, "test")
				else:
					var ctx = d.root_event(slot)
					d.begin(slot, 0, ctx)
					d.perform(slot, ctx)
			var valid := caught.any(func(e):return e[0] in VALID_STYLES and e[0]!="haste_arc" and e[1] in VALID_ELEMS and e[4].get("code")==code)
			check(valid, "batch1 +8 vfx %d:%s" % [part, code])
			if valid:
				b1_ok += 1
	check(b1_ok == 24, "batch1 24/24 +8 options emit tier=8 vfx (got %d)" % b1_ok)

func _test_fission_slot4_and_flights_and_haste():
	# 1. Fission spine (32) + slot 4 arm (0 or 17) emits vfx with src == 4
	var d = _make_circuit(17, {"part": 17, "tier": 0, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": ""}, 4)
	var src4_hits: Array = []
	d.vfx_pulse.connect(func(_arch, _elem, src, _dst, _tier, _meta):
		if src == 4:
			src4_hits.append(src)
	)
	d.perform(4, d.root_event(4))
	check(not src4_hits.is_empty(), "fission slot-4 arm emits vfx with src == 4")

	# 2. Organ flights metadata (12, 16, 23, 26, 44, 46, 53, 14)
	var expected_kinds := {12: "eye_beam", 16: "mortar", 23: "missile", 26: "icicle", 44: "blood_shot", 46: "bone_shard", 53: "slag_shot", 14: "maggot"}
	for pid in expected_kinds:
		var sl: int = Registry.slot_of(pid)
		var df = _make_circuit(pid, {"part": pid, "tier": 0, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": ""}, sl)
		if pid == 14:
			df.targets[df.rear()]["whip_mark_end"] = df.clock + 200
		df.perform(sl, df.root_event(sl))
		var found_vk := false
		for row in df.flights:
			if row.size() >= 5 and row[4] is Dictionary and row[4].has("start") and str(row[4].get("vfx_kind", "")) == str(expected_kinds[pid]):
				found_vk = true
				break
		check(found_vk, "organ %d flight carries start & vfx_kind=%s" % [pid, str(expected_kinds[pid])])

	# 3. _branch_haste and _ult_haste emit haste_arc -> engine_room trails without altering history
	var room = load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.sound.muted = true
	room.d.cd[1] = 200
	var hist_before: int = room.d.history.size()
	var trails_before: int = room.trails.size()
	room.d._ult_haste(1, 80, 0)
	check(room.trails.size() == trails_before + 1, "_ult_haste populates engine_room.trails via haste_arc")
	check(room.d.history.size() == hist_before, "_ult_haste VFX does not pollute d.history")

	# 4. Coalescing, pool cap <= 36 preserving tier=8, and low-gore color remap
	room.skill_vfx.clear()
	room.receive_vfx("burst", "fire", 0, 0, 8, {"code": "drill_detonate"})
	for k in 50:
		room.receive_vfx("slash", "steel", 0, k % 2, 0, {})
	check(room.skill_vfx.size() <= 36, "skill_vfx capped at <= 36 (got %d)" % room.skill_vfx.size())
	var kept_ult := false
	for fx in room.skill_vfx:
		if int(fx.get("tier", 0)) >= 8:
			kept_ult = true
			break
	check(kept_ult, "pool cap preserves tier=8 ultimates over tier=0 entries")

	var before_imp: int = room.skill_vfx.size()
	room.skill_vfx.clear()
	room.receive_vfx("impact", "fire", 0, 0, 0, {})
	room.receive_vfx("impact", "fire", 0, 0, 0, {})
	check(room.skill_vfx.size() == 1, "same-target rapid impacts coalesce into 1 entry (got %d, prev %d)" % [room.skill_vfx.size(), before_imp])
	check(VfxDraw.element_color("blood", true) == Color("72e8d8"), "low-gore remaps blood element to cyan-teal")
	room.queue_free()

func _test_skill_overlap():
	var a := Vector2(930, 540)
	var b := Vector2(1290, 300)
	var effects := [
		{"dst_pos": a, "t0": 1.0, "dur": 0.5},
		{"dst_pos": a, "t0": 1.25, "dur": 0.5},
		{"dst_pos": a, "t0": 1.28, "dur": 0.5},
		{"dst_pos": b, "t0": 1.25, "dur": 0.5},
	]
	var weights := VfxDraw._skill_load(effects, 1.25)
	check(is_equal_approx(weights[a], 1.5), "overlap counts fading hits and ignores delayed hits")
	check(is_equal_approx(weights[b], 1.0), "different targets keep independent brightness")
	check(VfxDraw._skill_load(effects, 2.0).is_empty(), "expired hits no longer dim new skills")

	var pile := []
	for style in ["impact","arc","slash","beam","beam"]:
		pile.append({"dst_pos":a, "t0":1.0, "dur":0.5, "style":style, "tier":0})
	pile.append({"dst_pos":a, "t0":1.0, "dur":0.5, "style":"burst", "tier":8})
	pile.append({"dst_pos":b, "t0":1.0, "dur":0.5, "style":"beam", "tier":0})
	pile.append({"dst_pos":b, "t0":1.3, "dur":0.5, "style":"slash", "tier":8})
	var normal := VfxDraw.visible_skills(pile,1.1,false)
	var warn := VfxDraw.visible_skills(pile,1.1,true)
	check(normal.size()==4 and warn.size()==3, "warning reduces layers per target, distant hit survives")
	check(warn.has(pile[5]) and warn.has(pile[6]), "ultimate and second target preserved")
	check(not normal.has(pile[0]) and not normal.has(pile[7]), "suppress extra debris and delayed pulses")
	check(pile.size()==8 and VfxDraw.visible_skills(pile,2.0,false).is_empty(), "drawing never consumes events")
	check(VfxDraw.Brush.ensure_atlas(), "hand painted fragment atlas loaded")
	var bounds := Rect2(Vector2.ZERO,VfxDraw.Brush.atlas.get_size())
	for key in VfxDraw.Brush.RECTS:
		check(bounds.encloses(VfxDraw.Brush.RECTS[key]), "fragment within atlas " + key)

func _test_phase2_zones_statuses_and_wards():
	# 1. Zone atlas loaded and all 6 rects valid
	check(VfxDraw.has_zone_atlas(), "element_zone_vfx.png atlas loaded")
	for k in ["frost_cage", "hot_brand", "prism_field", "sacred_nail", "blight_cloud", "hex_brand"]:
		var r: Rect2 = VfxDraw.ZONE_RECTS.get(k, Rect2())
		check(r.size.x > 100.0 and r.size.y > 100.0, "ZONE_RECTS[%s] has valid dimensions" % k)

	# 2. ward_element_for covers all 8 element families
	var ward_cases := {
		"boiler_slag": "fire",
		"cryo_dome": "frost",
		"china_glaze": "sacred",
		"symbiont_lung": "blight",
		"pain_martyr": "abyss",
		"brood_carapace": "blood",
		"medusa_save": "arc",
		"saw_shield": "cyan",
	}
	for src_name in ward_cases:
		var dw = _make_circuit(0, {"part": 0, "tier": 0, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": ""}, 0)
		dw.ward_ledger.clear()
		dw.add_ward(16.0, src_name, 300, 0.0, false)
		var got_e: String = VfxDraw.ward_element_for(dw)
		check(got_e == str(ward_cases[src_name]), "ward_element_for(%s) == %s (got %s)" % [src_name, str(ward_cases[src_name]), got_e])

	# 3. +3 branch accents & zone displacement triggers emit vfx_pulse without polluting history
	var d15 = _make_circuit(15, {"part": 15, "tier": 3, "innate": "", "instinct": "", "branch": "wet_arc", "branch5": "", "branch8": ""}, 0)
	var arc_jumps: Array = []
	d15.vfx_pulse.connect(func(arch, _elem, _src, _dst, tier, meta):
		if arch == "arc" and tier == 3 and meta.has("from_enemy"):
			arc_jumps.append(meta.from_enemy)
	)
	d15.perform(0, d15.root_event(0))
	check(arc_jumps.size() >= 2, "15 wet_arc emits enemy-to-enemy arc jumps (got %d)" % arc_jumps.size())

	var d01 = _make_circuit(1, {"part": 1, "tier": 3, "innate": "", "instinct": "", "branch": "moon_blight", "branch5": "", "branch8": ""}, 0)
	var mb_hits: Array = []
	d01.vfx_pulse.connect(func(arch, elem, _src, _dst, tier, _meta):
		if arch == "slash" and elem == "blight" and tier == 3:
			mb_hits.append(1)
	)
	d01.perform(0, d01.root_event(0))
	check(not mb_hits.is_empty(), "01 moon_blight emits tier=3 blight slash accent")

	var dz = _make_circuit(66, {"part": 66, "tier": 0, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": ""}, 5)
	dz.hot_zone_row = 0
	dz.hot_zone_end = dz.clock + 200
	dz.frost_rail_end = dz.clock + 200
	var z_events: Array = []
	dz.vfx_pulse.connect(func(_arch, _elem, _src, _dst, _tier, meta):
		var c: String = str(meta.get("code", ""))
		if c in ["hot_zone_pop", "frost_rail_pop"]:
			z_events.append(c)
	)
	dz._on_enemy_displaced(0)
	check("hot_zone_pop" in z_events and "frost_rail_pop" in z_events, "displacement triggers hot_zone_pop and frost_rail_pop VFX")

func _test_phase3_weapons_evos_and_rig_crowns():
	# 1. All registered weapons map to valid VFX styles & elements
	var w_ok := 0
	for wid in ArmWeapons.LIST:
		var sp: Array = ArmWeapons.vfx_spec(wid)
		if sp.size() == 2 and str(sp[0]) in VALID_STYLES and str(sp[1]) in VALID_ELEMS:
			w_ok += 1
	check(w_ok == ArmWeapons.LIST.size() and w_ok >= 48, "valid vfx_spec %d/%d" % [w_ok, ArmWeapons.LIST.size()])

	# 2. Weapon fire (ward) + impact (coil chain) + guard (mirror) emit weapon VFX without polluting history
	var dw = _make_circuit(0, {"part": 0, "tier": 8, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": "drill_detonate", "weapon": "coil", "weapon_quality": "purple", "weapon_level": 5, "weapon_picks": {"3": "a", "5": "a"}}, 0)
	var w_caught: Array = []
	dw.vfx_pulse.connect(func(arch, elem, _src, _dst, tier, meta):
		if meta.has("weapon") or meta.has("evo"):
			w_caught.append([arch, elem, tier, meta])
	)
	ArmWeapons.impact(dw, 0, 0, {"weapon": "coil", "index": 0})
	check(w_caught.size() >= 2, "coil weapon impact emits primary + chain arc VFX (got %d)" % w_caught.size())

	var dg = _make_circuit(2, {"part": 2, "tier": 0, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": "", "weapon": "mirror", "weapon_quality": "blue", "weapon_level": 3, "weapon_picks": {"3": "b"}}, 1)
	var g_caught: Array = []
	dg.vfx_pulse.connect(func(arch, elem, _src, _dst, tier, meta):
		if meta.has("weapon") or meta.has("evo"):
			g_caught.append([arch, elem, tier])
	)
	ArmWeapons.fire(dg, 1)
	ArmWeapons.guard(dg, 20.0)
	check(g_caught.size() >= 3, "mirror fire + guard + self evo emit VFX (got %d)" % g_caught.size())

	# 3. Weapon evolution resolve emits tier=5 VFX without mutating history
	var de = _make_circuit(0, {"part": 0, "tier": 0, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": ""}, 0)
	var evo_caught: Array = []
	de.vfx_pulse.connect(func(arch, elem, _src, _dst, tier, meta):
		if tier == 5 and meta.has("evo"):
			evo_caught.append([arch, elem])
	)
	var h_before: int = de.history.size()
	WeaponEvo.resolve(de, 0, 0, {"dmg": 7, "frost": 2})
	WeaponEvo.resolve(de, 0, 0, {"dmg": 6, "burn": 2})
	WeaponEvo.resolve(de, 0, 0, {"dmg": 5, "stasis": 2})
	check(evo_caught.size() == 3 and evo_caught[0][1] == "frost" and evo_caught[1][1] == "fire" and evo_caught[2][1] == "arc", "WeaponEvo.resolve emits element-matched tier=5 VFX")
	check(de.history.size() == h_before, "WeaponEvo.resolve VFX does not pollute d.history")

	# 4. PartVfx.branch8_visual_profile resolves side & element for all 144 +8 codes
	var p_ok := 0
	for id in Registry.all_ids():
		var opts: Array = Lab.branch_options(id, 8)
		for oi in opts.size():
			var prof: Dictionary = PartVfx.branch8_visual_profile(id, str(opts[oi][0]))
			var want_side := "left" if oi == 0 else "right"
			if str(prof.get("side", "")) == want_side and str(prof.get("elem", "")) in VALID_ELEMS:
				p_ok += 1
	check(p_ok == 144, "all 144 +8 codes resolve valid side & element in PartVfx.branch8_visual_profile (got %d)" % p_ok)

func _capture_showcase():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.size = Vector2i(1600, 900)
	var show := _Phase1Showcase.new()
	var sim = _make_circuit(16, {"part": 16, "tier": 0, "branch": "", "branch5": "", "branch8": ""}, 0)
	sim.flights = [
		[sim.clock + 24, 0, 0, null, {"start": sim.clock - 14, "vfx_kind": "mortar"}],
		[sim.clock + 18, 1, 4, null, {"start": sim.clock - 12, "vfx_kind": "icicle", "shatter": true}],
		[sim.clock + 16, 2, 3, null, {"start": sim.clock - 10, "vfx_kind": "eye_beam", "from_target": 0}],
		[sim.clock + 20, 1, 4, null, {"start": sim.clock - 10, "vfx_kind": "missile"}],
		[sim.clock + 22, 0, 1, null, {"start": sim.clock - 12, "vfx_kind": "blood_shot"}],
		[sim.clock + 20, 2, 2, null, {"start": sim.clock - 10, "vfx_kind": "bone_spear"}],
	]
	show.sim_flights = sim
	root.add_child(show)
	for _k in 5:
		show.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var out_path := "res://build/skill-vfx-phase1-showcase.png"
	check(img.save_png(out_path) == OK, "save Phase 1 showcase PNG")
	show.queue_free()
	await process_frame

	# Phase 2 showcase capture
	var show2 := _Phase2Showcase.new()
	var z1 = _make_circuit(66, {"part": 66, "tier": 3, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": ""}, 5)
	z1.hot_zone_row = 0
	z1.hot_zone_end = z1.clock + 220
	z1.frost_rail_end = z1.clock + 220
	z1.snare = {"a": 0, "b": 2, "end": z1.clock + 200, "moved": false, "ctx": null}
	z1.ember_fuses = [{"target": 1, "end": z1.clock + 200, "src_id": 1}, {"target": 1, "end": z1.clock + 200, "src_id": 2}]
	show2.sim_z1 = z1

	var z2 = _make_circuit(33, {"part": 33, "tier": 8, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": ""}, 3)
	z2.prism_end = z2.clock + 260
	z2.decoy_end = z2.clock + 180
	z2.decoy_used = false
	z2.nail_target = 0
	z2.nail_end = z2.clock + 240
	z2.pilgrim_kick_at = z2.clock + 36
	z2.pain_hood_end = z2.clock + 160
	z2.pain_hood_max_loss = 14
	show2.sim_z2 = z2

	var st = _make_circuit(13, {"part": 13, "tier": 0, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": ""}, 0)
	for j in 4:
		st.targets[j].burn = 0
		st.targets[j].blood = 0
		st.targets[j].blight = 0
	st.targets[0]["freeze_end"] = st.clock + 200
	st.targets[0]["marked"] = st.clock + 200
	st.targets[1]["stasis"] = 3
	st.targets[1]["blight"] = 3
	st.targets[2]["brand_judge_end"] = st.clock + 200
	st.targets[2]["burn"] = 4
	st.targets[3]["brand_hex_end"] = st.clock + 200
	st.targets[3]["seal_end"] = st.clock + 200
	st.targets[3]["weak"] = st.clock + 200
	show2.sim_st = st

	root.add_child(show2)
	for _k in 5:
		show2.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	var img2 := root.get_texture().get_image()
	check(img2.save_png("res://build/skill-vfx-phase2-showcase.png") == OK, "save Phase 2 showcase PNG")
	show2.queue_free()
	await process_frame

	# Phase 3 showcase capture
	var show3 := _Phase3Showcase.new()
	root.add_child(show3)
	for _k in 5:
		show3.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	var img3 := root.get_texture().get_image()
	check(img3.save_png("res://build/skill-vfx-phase3-showcase.png") == OK, "save Phase 3 showcase PNG")
	show3.queue_free()
	await process_frame

	# Real live reef.tscn endgame combat snapshot (6x +8 + weapons + zones + statuses)
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 5
	reef.store.data.furnace_unlocked = true
	reef.store.data.dive_zone = "furnace"
	reef.trip = {
		"zone": "furnace", "phase": "fight", "room": "F",
		"hp": 100, "ward": 20, "cool": [], "charge": 72,
		"depth": 2, "path": "B", "visited": "ABDE", "side": 4,
		"log": [], "amount": 0, "points": 40, "seed": 42,
		"route": 0, "goal": -1, "stop": "", "wins": 0,
	}
	reef.fight()
	reef.parts = [15, 21, 30, 33, 27, 66]
	reef.d.ids = reef.parts.duplicate()
	reef.d.effects = {
		0: {"part": 15, "tier": 8, "innate": "", "instinct": "", "branch": "wet_arc", "branch5": "", "branch8": "arc_pierce", "weapon": "swords", "weapon_quality": "purple", "weapon_level": 5, "weapon_picks": {"3": "a", "5": "b"}},
		1: {"part": 21, "tier": 8, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": "china_glaze", "weapon": "mirror", "weapon_quality": "purple", "weapon_level": 5, "weapon_picks": {"3": "a", "5": "a"}},
		2: {"part": 30, "tier": 8, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": "reactor_zero"},
		3: {"part": 33, "tier": 8, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": "prism_burn"},
		4: {"part": 27, "tier": 8, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": "halo_verdict"},
		5: {"part": 66, "tier": 8, "innate": "", "instinct": "", "branch": "", "branch5": "", "branch8": "iron_brand"},
	}
	reef.d.add_ward(20.0, "china_glaze", 300, 0.10, false)
	reef.d.hot_zone_row = 0
	reef.d.hot_zone_end = reef.d.clock + 240
	reef.d.prism_end = reef.d.clock + 260
	if reef.d.targets.size() >= 1:
		reef.d.targets[0]["freeze_end"] = reef.d.clock + 200
		reef.d.targets[0]["brand_judge_end"] = reef.d.clock + 200
	if reef.d.targets.size() >= 2:
		reef.d.targets[1]["stasis"] = 3
		reef.d.targets[1]["blight"] = 2
	reef.receive_vfx("arc", "arc", 0, 0, 8, {"code": "arc_pierce"})
	reef.receive_vfx("beam", "sacred", 4, mini(1, reef.d.targets.size() - 1), 8, {"code": "halo_verdict"})
	for _k in 6:
		reef.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	var img_live := root.get_texture().get_image()
	check(img_live.save_png("res://build/skill-vfx-endgame-combat.png") == OK, "save live endgame reef combat PNG")
	reef.queue_free()
	await process_frame

func _test_suture_gain():
	var sim=Circuit.new([38,-1,-1,-1,-1,-1],true,true,0,1,true,{})
	for start_hp in [30,95,100]:
		sim.hp=start_hp
		var ctx=sim.root_event(0)
		sim.begin(0,Circuit.NORMAL,ctx)
		sim.perform(0,ctx)
		check(sim.last_suture_gain==float(sim.hp-start_hp),"actual suture amount "+str(start_hp))
		check((sim.last_suture_gain>0.)==(start_hp<100),"full health suppresses recovery")

func _run():
	for id in ["harpoon","leech","hunt","evo_bonewing_bow","lance"]:
		var spec:=ArmWeapons.vfx_spec(id)
		for wave in [0,1]:
			check(VfxDraw.projectile_pierce(spec[0],{"weapon":id,"wave":wave}),"local pierce contact "+id+str(wave))
	for key in ["from_enemy","ink","evo"]:
		var special={"weapon":"harpoon","wave":0}
		special[key]=true
		check(not VfxDraw.projectile_pierce("pierce",special),"keep special effect "+key)
	check(not VfxDraw.projectile_pierce("pierce",{"organ":11}),"keep organ thrust")
	check(not VfxDraw.projectile_pierce("burst",{"weapon":"mortar","wave":0}),"keep explosion")
	_test_suture_gain()
	_test_all_72_organs()
	_test_pull_and_actions()
	_test_action_feedback()
	_test_all_144_ultimates()
	_test_fission_slot4_and_flights_and_haste()
	_test_skill_overlap()
	_test_phase2_zones_statuses_and_wards()
	_test_phase3_weapons_evos_and_rig_crowns()
	if DisplayServer.get_name() != "headless":
		await _capture_showcase()
	root.get_node("AudioHub").stop_bgm(0.)
	await create_timer(.25).timeout
	print("SKILL_VFX_TESTS checked=%d failed=%d" % [checked, failed])
	quit(0 if failed == 0 else 1)
