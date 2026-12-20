extends RefCounted
# 个体程序化外观渲染器：手绘部件图集（art/culture/jaw_parts.png）+ 程序化关节拼装 + 局部配色与呼吸形变。
# 供 diver.gd 与 lab.gd 共享。

const INK := Color("241318")
const BONE := Color("e8d8be")
const BONE_SHADE := Color("bda382")
const BRASS := Color("c9893d")
const GOLD := Color("ffe0a1")
const SHELL := Color("c7975c")
const SHELL_DARK := Color("7d522e")
const TOXIC := Color("78e67e")
const PORCELAIN := Color("f3efe6")

const ATLAS_PATH := "res://art/culture/jaw_parts.png"
const RibbonDraw := preload("res://ribbon_draw.gd")
const SPRITES := {
	"thick_pair": Rect2(39, 46, 312, 222),
	"slender_tri": Rect2(405, 94, 346, 124),
	"hooked_asym": Rect2(800, 47, 314, 215),
	"shaft_base": Rect2(35, 325, 314, 216),
	"sac_base": Rect2(462, 324, 231, 221),
	"porcelain_bloom": Rect2(791, 351, 332, 163),
	"crab_shell": Rect2(39, 632, 313, 179),
	"toxic_veins": Rect2(411, 637, 346, 165),
	"tooth_blunt": Rect2(818, 642, 100, 161),
	"tooth_needle": Rect2(947, 637, 53, 171),
	"tooth_barbed": Rect2(1022, 637, 79, 171),
}

# 局部色板（仅作用于胃膜囊，保留手绘明暗笔触）
const SAC_TINTS := {
	"wine": Color("d45a68"),
	"amber": Color("e8b25e"),
	"abyss": Color("5ec7cc"),
}

const PALETTES := {
	"wine": [Color("7e222e"), Color("b93c46"), Color("f08b7d")],
	"amber": [Color("8c4d19"), Color("cf832a"), Color("f7cb74")],
	"abyss": [Color("1a4c57"), Color("2f8992"), Color("8ef0e3")],
}

static var _atlas: Texture2D = null
static var _atlas_loaded := false

static func _get_atlas() -> Texture2D:
	if not _atlas_loaded:
		_atlas_loaded = true
		if FileAccess.file_exists(ATLAS_PATH):
			var img := Image.new()
			if img.load_png_from_buffer(FileAccess.get_file_as_bytes(ATLAS_PATH)) == OK:
				img.generate_mipmaps()
				_atlas = ImageTexture.create_from_image(img)
	return _atlas

static func _pal(name: String) -> Array:
	return PALETTES.get(name, PALETTES["wine"])

static func _poly(host, pts: Array, fill: Color, line := INK, width := 2.4):
	var p := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		p.append(Vector2(pts[i], pts[i + 1]))
	if p.size() < 3:
		return
	host.draw_colored_polygon(p, fill)
	p.append(p[0])
	host.draw_polyline(p, line, width, true)

static func _blit(host, tex: Texture2D, key: String, base_xf: Transform2D, pos: Vector2, rot: float, sc: Vector2, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE):
	var r: Rect2 = SPRITES[key]
	var local := Transform2D(rot, sc, 0.0, pos)
	host.draw_set_transform_matrix(base_xf * local)
	var dest := Rect2(-r.size * pivot_norm, r.size)
	host.draw_texture_rect_region(tex, dest, r, tint)

static func _draw_tooth_sprite(host, tex: Texture2D, base_xf: Transform2D, pos: Vector2, dir: Vector2, teeth_kind: String, sc_val: float, tint := Color.WHITE):
	var key := "tooth_" + teeth_kind
	if not SPRITES.has(key):
		key = "tooth_blunt"
	# 图集里牙齿默认朝下 (+Y)，旋转到 dir 方向
	var rot := dir.angle() - PI * 0.5
	var s := 0.145 * sc_val
	_blit(host, tex, key, base_xf, pos, rot, Vector2(s, s), Vector2(0.5, 0.14), tint)

static func _draw_umbilical(host, base_xf: Transform2D, umbilical: String, anchor: Vector2):
	if umbilical == "":
		return
	host.draw_set_transform_matrix(base_xf)
	var col := Color("ff7b3b") if umbilical == "burn" else (Color("e84a5f") if umbilical == "bleed" else (Color("72f2eb") if umbilical == "block" else GOLD))
	host.draw_circle(anchor, 7.5, INK)
	host.draw_circle(anchor, 4.8, col)

static func draw_drill_hybrid(host, app: Dictionary, time: float, open_amount := 0.25, show_base := true, base_xf := Transform2D.IDENTITY):
	var tex := _get_atlas()
	if tex == null:
		return
	var jaw := str(app.get("jaw", "thick_pair"))
	var teeth := str(app.get("teeth", "blunt"))
	var membrane := str(app.get("membrane", "veins"))
	var pal_name := str(app.get("palette", "wine"))
	var rows: Array = app.get("rows", [[0.25, 0.5, 0.75], [0.25, 0.5, 0.75]])
	var scales: Array = app.get("tooth_scale", [[1.0, 1.0, 1.0], [1.0, 1.0, 1.0]])
	var phase := float(app.get("idle_phase", 0.0)) * TAU
	var breath := sin(time * 2.7 + phase)
	var gape := clampf(open_amount + 0.09 * breath, 0.0, 1.0)
	var is_sickle := jaw in ["twin_scythe", "tri_fang", "serrated_hook", "crimson_crown"]

	# 同颚型个体微调（±10% 胖瘦/长短差异，由种子相位决定）
	var len_var := 0.92 + fposmod(phase * 1.73, 0.18)
	var thick_var := 0.93 + fposmod(phase * 2.91, 0.16)
	var jaw_tint := Color("d67a7a") if is_sickle else Color.WHITE
	var back_tint := Color("b69f96") if not is_sickle else Color("9e555a")

	# 1. 中后层：活体胃膜囊（带局部色板染色与呼吸鼓胀）
	var sac_tint: Color = SAC_TINTS.get(pal_name, SAC_TINTS["wine"])
	if membrane == "translucent":
		sac_tint = Color(sac_tint.r * 1.15, sac_tint.g * 1.15, sac_tint.b * 1.15, 0.80)
	elif membrane == "spotted":
		sac_tint = sac_tint.lightened(0.12)
	var sac_sx := 0.30 * (1.0 + 0.07 * breath + gape * 0.08)
	var sac_sy := 0.28 * (1.0 - 0.05 * breath + gape * 0.12)
	_blit(host, tex, "sac_base", base_xf, Vector2(18.0, 0.0), breath * 0.06, Vector2(sac_sx, sac_sy), Vector2(0.5, 0.5), sac_tint)
	if membrane == "spotted":
		host.draw_set_transform_matrix(base_xf)
		for k in 5:
			var a := float(k) * 1.25 + phase * 0.3
			host.draw_circle(Vector2(18.0 + cos(a) * 18.0, sin(a) * 13.0), 2.8 + float(k % 2), Color(1.0, 0.94, 0.78, 0.55))

	# 2. 按轮廓拼装手绘颚瓣与手绘齿列（关节铰链旋转开合）
	var hinge := Vector2(-4.0, 0.0)
	if jaw in ["thick_pair", "twin_scythe"]:
		# 两瓣厚重骨颚（上下铰链开合）
		var ang := 0.14 + gape * 0.34
		var sx := 0.44 * len_var
		var sy := 0.42 * thick_var
		# 齿列先画在颚瓣内侧
		for r_idx in mini(2, rows.size()):
			var side := -1.0 if r_idx == 0 else 1.0
			var j_rot := side * ang
			var arr: Array = rows[r_idx]
			var sc_arr: Array = scales[r_idx]
			for i in arr.size():
				var f := float(arr[i])
				var local_p := Vector2(lerpf(30.0, 108.0 * len_var, f), side * 14.0).rotated(j_rot)
				var t_dir := Vector2(0.15, -side).rotated(j_rot)
				_draw_tooth_sprite(host, tex, base_xf, hinge + local_p, t_dir, teeth, float(sc_arr[i]))
		# 上颚 & 镜像下颚
		_blit(host, tex, "thick_pair", base_xf, hinge + Vector2(0, -8), -ang, Vector2(sx, sy), Vector2(0.12, 0.65), jaw_tint)
		_blit(host, tex, "thick_pair", base_xf, hinge + Vector2(0, 8), ang, Vector2(sx * 0.96, -sy * 0.92), Vector2(0.12, 0.65), back_tint)

	elif jaw in ["slender_tri", "tri_fang"]:
		# 三瓣细长外翻颚（上、中、下三叉剪影）
		var ang := 0.22 + gape * 0.36
		var sx := 0.44 * len_var
		var sy := 0.44 * thick_var
		# 中央后层细叉
		_blit(host, tex, "slender_tri", base_xf, hinge + Vector2(4, 0), 0.02 * breath, Vector2(sx * 0.95, sy * 0.85), Vector2(0.12, 0.55), back_tint)
		# 上下两排齿列
		for r_idx in mini(2, rows.size()):
			var side := -1.0 if r_idx == 0 else 1.0
			var j_rot := side * ang
			var arr: Array = rows[r_idx]
			var sc_arr: Array = scales[r_idx]
			for i in arr.size():
				var f := float(arr[i])
				var local_p := Vector2(lerpf(28.0, 118.0 * len_var, f), side * 8.0).rotated(j_rot)
				var t_dir := Vector2(0.2, -side).rotated(j_rot)
				_draw_tooth_sprite(host, tex, base_xf, hinge + local_p, t_dir, teeth, float(sc_arr[i]) * 0.9)
		# 上外翻细颚 & 下外翻细颚
		_blit(host, tex, "slender_tri", base_xf, hinge + Vector2(0, -6), -ang, Vector2(sx, sy), Vector2(0.12, 0.55), jaw_tint)
		_blit(host, tex, "slender_tri", base_xf, hinge + Vector2(0, 6), ang, Vector2(sx, -sy), Vector2(0.12, 0.55), jaw_tint)

	elif jaw in ["hooked_asym", "serrated_hook"]:
		# 偏侧钩颚：上方巨型下弯钩喙 + 下方短粗骨砧颚
		var ang_top := 0.08 + gape * 0.28
		var ang_bot := 0.16 + gape * 0.24
		var sx := 0.46 * len_var
		var sy := 0.46 * thick_var
		if rows.size() > 0:
			for i in rows[0].size():
				var f := float(rows[0][i])
				var local_p := Vector2(lerpf(30.0, 102.0 * len_var, f), -8.0).rotated(-ang_top)
				_draw_tooth_sprite(host, tex, base_xf, hinge + local_p, Vector2(-0.15, 1.0).rotated(-ang_top), teeth, float(scales[0][i]))
		if rows.size() > 1:
			for i in rows[1].size():
				var f := float(rows[1][i])
				var local_p := Vector2(lerpf(22.0, 74.0 * len_var, f), 10.0).rotated(ang_bot)
				_draw_tooth_sprite(host, tex, base_xf, hinge + local_p, Vector2(0.2, -1.0).rotated(ang_bot), teeth, float(scales[1][i]) * 0.88)
		_blit(host, tex, "thick_pair", base_xf, hinge + Vector2(0, 10), ang_bot, Vector2(sx * 0.72, -sy * 0.72), Vector2(0.12, 0.65), back_tint)
		_blit(host, tex, "hooked_asym", base_xf, hinge + Vector2(0, -10), -ang_top, Vector2(sx, sy), Vector2(0.14, 0.62), jaw_tint)

	else:
		# 奇迹型：瓷白花苞（四瓣手绘金纹花瓣张合，内露环齿）
		var spread := 0.18 + gape * 0.42
		var sx := 0.43 * len_var
		var sy := 0.43 * thick_var
		# 后两瓣
		_blit(host, tex, "porcelain_bloom", base_xf, hinge, -spread * 1.15, Vector2(sx * 0.94, sy * 0.9), Vector2(0.14, 0.5), Color("dfd6c7"))
		_blit(host, tex, "porcelain_bloom", base_xf, hinge, spread * 1.15, Vector2(sx * 0.94, -sy * 0.9), Vector2(0.14, 0.5), Color("dfd6c7"))
		for r_idx in mini(2, rows.size()):
			for i in rows[r_idx].size():
				var a := -0.95 + float(i) * 0.65 + float(r_idx) * 0.25
				var p := Vector2(36.0, 0.0) + Vector2.from_angle(a) * (16.0 + gape * 8.0)
				_draw_tooth_sprite(host, tex, base_xf, p, Vector2.from_angle(a + PI), teeth, float(scales[r_idx][i]) * 0.82)
		# 前两瓣
		_blit(host, tex, "porcelain_bloom", base_xf, hinge, -spread * 0.52, Vector2(sx, sy), Vector2(0.14, 0.5), jaw_tint)
		_blit(host, tex, "porcelain_bloom", base_xf, hinge, spread * 0.52, Vector2(sx, -sy), Vector2(0.14, 0.5), jaw_tint)

	# 3. 母体肉钻黄铜-骨质底座（盖住关节铰链，无缝衔接）
	if show_base:
		_blit(host, tex, "shaft_base", base_xf, Vector2(-52.0, 0.0), 0.0, Vector2(0.36, 0.36), Vector2(0.5, 0.5), Color.WHITE)

	# 4. 可选第三表型基因（手绘蟹壳甲片 / 毒囊荧光脉络，严格在钻柄外层装饰区）
	var ph = app.get("phenotype", null)
	if ph != null and typeof(ph) == TYPE_DICTIONARY:
		var pid := str(ph.get("id", ""))
		var bold := str(ph.get("strength", "subtle")) == "bold"
		if pid == "crab_shell":
			if bold:
				# 明显档：3 节错叠蟹壳甲片包裹钻柄
				_blit(host, tex, "crab_shell", base_xf, Vector2(-68.0, -24.0), -0.06, Vector2(0.24, 0.23), Vector2(0.5, 0.5), Color("f0e2ce"))
				_blit(host, tex, "crab_shell", base_xf, Vector2(-34.0, -25.0), 0.04, Vector2(0.26, 0.24), Vector2(0.5, 0.5), Color.WHITE)
				_blit(host, tex, "crab_shell", base_xf, Vector2(-50.0, 24.0), 0.02, Vector2(0.25, -0.22), Vector2(0.5, 0.5), Color("d6c2a8"))
			else:
				# 轻微档：单节蟹壳护片覆盖钻柄前段
				_blit(host, tex, "crab_shell", base_xf, Vector2(-38.0, -23.0), 0.03, Vector2(0.23, 0.21), Vector2(0.5, 0.5), Color.WHITE)
		elif pid == "toxic_veins":
			var pulse := 0.85 + 0.15 * sin(time * 3.8 + phase)
			if bold:
				_blit(host, tex, "toxic_veins", base_xf, Vector2(-42.0, -8.0), 0.02 * breath, Vector2(0.33, 0.30), Vector2(0.5, 0.5), Color(1.0, 1.0, 1.0, 0.94 * pulse))
				_blit(host, tex, "toxic_veins", base_xf, Vector2(-46.0, 14.0), -0.02 * breath, Vector2(0.30, -0.24), Vector2(0.5, 0.5), Color(0.85, 1.0, 0.95, 0.80 * pulse))
			else:
				_blit(host, tex, "toxic_veins", base_xf, Vector2(-46.0, 2.0), 0.0, Vector2(0.27, 0.22), Vector2(0.5, 0.5), Color(1.0, 1.0, 1.0, 0.68 * pulse))
		elif pid == "clinging_hands":
			# 禁忌表型：苍白接肢小手紧攥钻柄
			RibbonDraw.draw_forbidden(host, base_xf, "clinging_hands", Vector2(-46.0, -2.0), 0.04 * breath, Vector2(0.32 if bold else 0.25, 0.32 if bold else 0.25))
			if bold:
				RibbonDraw.draw_forbidden(host, base_xf, "clinging_hands", Vector2(-68.0, 6.0), -0.05 * breath, Vector2(0.26, -0.26), Vector2(0.5, 0.5), Color("dfd4c8"))
		elif pid == "face_relief":
			# 禁忌表型：沉睡苍白人面浮雕嵌于钻柄
			var sc_f := 0.26 if bold else 0.20
			RibbonDraw.draw_forbidden(host, base_xf, "visceral_face_relief", Vector2(-46.0, 0.0), 0.0, Vector2(sc_f, sc_f))
			if bold:
				RibbonDraw.draw_forbidden(host, base_xf, "visceral_face_relief", Vector2(-78.0, -4.0), -0.15, Vector2(0.18, 0.18), Vector2(0.5, 0.5), Color("d9c8be"))

	# 5. 脐带塑形徽记
	_draw_umbilical(host, base_xf, str(app.get("umbilical", "")), Vector2(-14.0, 0.0))
	host.draw_set_transform_matrix(base_xf)

# ---------- 盾类融合件（100% 手绘质感贴图：蟹壳盾 / 剥皮人面骨盾 + 手绘齿列与第三表型） ----------

static func draw_shield_hybrid(host, app: Dictionary, time: float, guard := 0.0, base_xf := Transform2D.IDENTITY):
	var tex := _get_atlas()
	host.draw_set_transform_matrix(base_xf)
	var jaw := str(app.get("jaw", "layered_dome"))
	var teeth := str(app.get("teeth", "blunt"))
	var pal_name := str(app.get("palette", "amber"))
	var rows: Array = app.get("rows", [[0.25, 0.5, 0.75], [0.25, 0.5, 0.75]])
	var scales: Array = app.get("tooth_scale", [[1.0, 1.0, 1.0], [1.0, 1.0, 1.0]])
	var phase := float(app.get("idle_phase", 0.0)) * TAU
	var breath := sin(time * 2.4 + phase)
	var grade := str(app.get("grade", "stable"))
	var use_flayed := grade in ["aberrant", "miracle"] or jaw == "ridged_crest"
	var base_sc := 0.45 + guard * 0.07

	# 1. 盾缘手绘骨齿（外露在盾盘后层）
	if tex != null:
		var rad := 54.0 + guard * 8.0
		for r_idx in mini(2, rows.size()):
			var arr: Array = rows[r_idx]
			var sc_arr: Array = scales[r_idx]
			var base_a := -PI * 0.45 if r_idx == 0 else PI * 0.55
			for i in arr.size():
				var a := base_a + (float(arr[i]) - 0.5) * PI * 0.72
				var dir := Vector2.from_angle(a)
				_draw_tooth_sprite(host, tex, base_xf, dir * (rad - 8.0), dir, teeth, float(sc_arr[i]) * 0.92)

	# 2. 手绘盾体主体（蟹壳重盾 / 剥皮人面骨盾）
	var shield_key := "flayed_shield" if use_flayed else "crab_shield_base"
	var shield_tint := Color("f7f2e8") if grade == "miracle" else Color.WHITE
	if jaw == "split_carapace":
		# 裂甲双壳：左右略微错位呼吸开合
		var split := 3.5 + guard * 5.0 + maxf(0.0, breath) * 2.0
		RibbonDraw.draw_forbidden(host, base_xf, shield_key, Vector2(-split, 0), -0.05, Vector2(base_sc * 0.94, base_sc * 1.02), Vector2(0.5, 0.5), shield_tint)
		RibbonDraw.draw_forbidden(host, base_xf, shield_key, Vector2(split, 0), 0.05, Vector2(base_sc * 0.94, base_sc * 1.02), Vector2(0.5, 0.5), Color("d9c4b0"))
	else:
		RibbonDraw.draw_forbidden(host, base_xf, shield_key, Vector2.ZERO, 0.03 * breath, Vector2(base_sc, base_sc), Vector2(0.5, 0.5), shield_tint)

	# 3. 局部表型与中央活性囊
	if tex != null:
		var sac_tint: Color = SAC_TINTS.get(pal_name, SAC_TINTS["amber"])
		if not use_flayed:
			_blit(host, tex, "sac_base", base_xf, Vector2.ZERO, breath * 0.05, Vector2(0.18, 0.18), Vector2(0.5, 0.5), sac_tint)
		var ph = app.get("phenotype", null)
		if ph != null and typeof(ph) == TYPE_DICTIONARY:
			var pid := str(ph.get("id", ""))
			var bold := str(ph.get("strength", "subtle")) == "bold"
			if pid == "crab_shell":
				var cnt := 3 if bold else 1
				for i in cnt:
					var a := float(i) * TAU / float(cnt) - 0.5
					_blit(host, tex, "crab_shell", base_xf, Vector2.from_angle(a) * 24.0, a + PI * 0.5, Vector2(0.18, 0.18), Vector2(0.5, 0.5), Color.WHITE)
			elif pid == "toxic_veins":
				_blit(host, tex, "toxic_veins", base_xf, Vector2.ZERO, time * 0.1, Vector2(0.28 if bold else 0.20, 0.28 if bold else 0.20), Vector2(0.5, 0.5), Color(1, 1, 1, 0.88 if bold else 0.6))
			elif pid == "clinging_hands":
				RibbonDraw.draw_forbidden(host, base_xf, "clinging_hands", Vector2(0, 4), 0.15, Vector2(0.28 if bold else 0.21, 0.28 if bold else 0.21))
			elif pid == "face_relief":
				RibbonDraw.draw_forbidden(host, base_xf, "visceral_face_relief", Vector2.ZERO, 0.0, Vector2(0.26 if bold else 0.20, 0.26 if bold else 0.20))

	_draw_umbilical(host, base_xf, str(app.get("umbilical", "")), Vector2(0, 34))
	host.draw_set_transform_matrix(base_xf)

static func draw_organ(host, app: Dictionary, pos: Vector2, scale_val: float, angle: float, time: float, open_amount := 0.25, mirror := false, show_base := true):
	if app.is_empty():
		return
	var sc := Vector2(-scale_val if mirror else scale_val, scale_val)
	var base_xf := Transform2D(angle, sc, 0.0, pos)
	var rid := str(app.get("recipe_id", "drill_stomach"))
	if rid == "shield_crab":
		draw_shield_hybrid(host, app, time, open_amount, base_xf)
	else:
		draw_drill_hybrid(host, app, time, open_amount, show_base, base_xf)
	host.draw_set_transform(Vector2.ZERO)
