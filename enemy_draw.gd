extends RefCounted
# 只读模块化怪物拆件渲染器（承接 docs/10 §5.3、docs/12、docs/13 与已拍板 4 套 rig 样板）
# 不修改战斗状态、冷却、耐久或掉落；统一按底盘 -> 器官/断口 -> 遮缝领口 -> 阵营变异/特性叠层绘制。

const ROOT := "res://art/rigs/"

# 阵营叠层图集区域（来自 docs/shared-kit-v1/kit.js，图集原像素 [x, y, w, h]）
const FACTION_REGIONS := {
	"brass_order": {"atlas": "shared/atlas.png", "crest": Rect2(12, 5, 390, 433), "cap": Rect2(12, 444, 390, 452), "seam": Rect2(0, 937, 411, 270), "color": Color("efb35e")},
	"rot_garden": {"atlas": "shared/atlas.png", "crest": Rect2(411, 5, 418, 433), "cap": Rect2(422, 444, 407, 480), "seam": Rect2(414, 937, 417, 272), "color": Color("59e5db")},
	"bone_court": {"atlas": "shared/atlas.png", "crest": Rect2(831, 0, 423, 438), "cap": Rect2(840, 445, 412, 455), "seam": Rect2(837, 937, 417, 270), "color": Color("ffebad")},
	"brood_hive": {"atlas": "shared/atlas-b.png", "crest": Rect2(24, 8, 396, 417), "cap": Rect2(6, 426, 395, 479), "seam": Rect2(0, 912, 415, 304), "color": Color("ffb636")},
	"heretic_lab": {"atlas": "shared/atlas-b.png", "crest": Rect2(437, 0, 397, 428), "cap": Rect2(410, 430, 426, 475), "seam": Rect2(417, 910, 411, 298), "color": Color("ff6245")},
	"deep_abyss": {"atlas": "shared/atlas-b.png", "crest": Rect2(834, 0, 420, 425), "cap": Rect2(842, 425, 406, 480), "seam": Rect2(829, 910, 425, 315), "color": Color("69caff")},
}

# 各切片内部支点（= 原 rig.js / engine.js 中的 pivot - rect.pos）
const CRAB_PIVOTS := {
	"torso": Vector2(512, 317),
	"shell": Vector2(530, 285),
	"far": Vector2(590, 294),
	"upper": Vector2(951, 337),
	"lower": Vector2(586, 144),
	"thigh": Vector2(70, 132),
	"foot": Vector2(72, 66),
	"hive": Vector2(512, 497),
	"lung": Vector2(512, 545),
	"drill": Vector2(853, 162),
	"socket": Vector2(512, 240),
	"stump": Vector2(332, 240),
}

const SENTINEL_PIVOTS := {
	"torso": Vector2(361, 338),
	"head": Vector2(142, 297),
	"far_arm": Vector2(310, 74),
	"main_arm": Vector2(68, 75),
	"blade": Vector2(392, 51),
	"arm_stump": Vector2(212, 76),
	"thigh": Vector2(127, 82),
	"shin": Vector2(110, 89),
	"foot": Vector2(242, 37),
	"shoulder_stump": Vector2(164, 179),
	"pauldron_closed": Vector2(351, 159),
	"plate_flap": Vector2(397, 401),
	"ring_front": Vector2(319, 124),
	"jaw_root": Vector2(286, 433),
	"jaw_upper": Vector2(465, 288),
	"jaw_lower": Vector2(344, 47),
	"slits_glow": Vector2(80, 64),
}

const HOUND_PIVOTS := {
	"torso": Vector2(361, 199),
	"neck_stump": Vector2(129, 163),
	"graft_ring": Vector2(132, 157),
	"jaw_neck": Vector2(271, 416),
	"jaw_upper": Vector2(473, 291),
	"jaw_lower": Vector2(341, 48),
	"slits_glow": Vector2(85, 72),
	"fore_upper": Vector2(109, 85),
	"fore_lower": Vector2(87, 53),
	"paw_front": Vector2(254, 31),
	"tail_base": Vector2(36, 282),
	"hind_thigh": Vector2(114, 108),
	"hind_shin": Vector2(79, 54),
	"paw_hind": Vector2(254, 31),
	"tail_tip": Vector2(321, 319),
}

const MATRON_PIVOTS := {
	"body": Vector2(170, 1230),
	"upper": Vector2(47, 146),
	"pump": Vector2(38, 150),
	"grip": Vector2(449, 136),
	"open": Vector2(550, 140),
}

const SPIDER_PIVOTS := {
	"head": Vector2(902, 178),
	"body": Vector2(501, 316),
	"piston": Vector2(85, 204),
	"knee": Vector2(144, 168),
	"needle": Vector2(88, 154),
	"full": Vector2(287, 294),
	"split": Vector2(283, 290),
	"spent": Vector2(294, 217),
	"stump": Vector2(285, 285),
	"strideA": Vector2(309, 170),
	"strideB": Vector2(310, 174),
	"ready": Vector2(243, 181),
	"jump": Vector2(291, 186),
}

# 来自 docs/spider-rig-v1/engine.js 的 8 条独立步足链 [hip_x, hip_y, knee_x, knee_y, ankle_x, ankle_y, foot_x, foot_y, weight]
const SPIDER_LEGS := [
	[966.0, 365.0, 713.0, 264.0, 608.0, 473.0, 536.0, 652.0, 0.78],
	[1100.0, 359.0, 963.0, 321.0, 914.0, 530.0, 929.0, 664.0, 0.73],
	[1210.0, 359.0, 1185.0, 335.0, 1123.0, 501.0, 1114.0, 641.0, 0.76],
	[1253.0, 335.0, 1312.0, 296.0, 1304.0, 465.0, 1270.0, 653.0, 0.81],
	[875.0, 365.0, 661.0, 221.0, 530.0, 426.0, 447.0, 715.0, 0.97],
	[1285.0, 337.0, 1373.0, 191.0, 1475.0, 426.0, 1516.0, 702.0, 0.94],
	[1344.0, 339.0, 1434.0, 259.0, 1452.0, 512.0, 1399.0, 767.0, 1.00],
	[863.0, 416.0, 908.0, 217.0, 873.0, 487.0, 816.0, 774.0, 1.11],
]
const SPIDER_ORIGIN := Vector2(1130.0, 500.0)

var _tex_cache := {}

func tex(rel_path: String) -> Texture2D:
	if _tex_cache.has(rel_path):
		return _tex_cache[rel_path]
	var full := ROOT + rel_path
	var t: Texture2D = null
	if ResourceLoader.exists(full):
		t = load(full)
	if t == null:
		var abs_path := ProjectSettings.globalize_path(full)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				img.generate_mipmaps()
				t = ImageTexture.create_from_image(img)
	_tex_cache[rel_path] = t
	return t

func _draw_part(ci: CanvasItem, rel_path: String, pivot: Vector2, xform: Transform2D, tint: Color = Color.WHITE, s_extra: Vector2 = Vector2.ONE):
	var t := tex(rel_path)
	if t == null:
		return
	var sz := t.get_size()
	var xf := xform * Transform2D(0.0, s_extra, 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture_rect(t, Rect2(-pivot, sz), false, tint)

func _solve_2bone(a: Vector2, b: Vector2, l1: float, l2: float, bend_dir: float) -> Vector2:
	var ab := b - a
	var d := clampf(ab.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.01)
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var ang := ab.angle() + bend_dir * acos(cos_a)
	return a + Vector2.from_angle(ang) * l1

func _draw_bone(ci: CanvasItem, rel_path: String, pivot: Vector2, p: Vector2, q: Vector2, ref_len: float, thick: float, base_xf: Transform2D, tint: Color = Color.WHITE, dir_y: float = 1.0, vertical: bool = false):
	var v := q - p
	var d := maxf(1.0, v.length())
	var xf: Transform2D
	if vertical:
		xf = base_xf * Transform2D(v.angle() - PI * 0.5, Vector2(thick * dir_y, d / ref_len), 0.0, p)
	else:
		xf = base_xf * Transform2D(v.angle(), Vector2(d / ref_len, thick * dir_y), 0.0, p)
	_draw_part(ci, rel_path, pivot, xf, tint)

func _draw_contact_shadow(ci: CanvasItem, local_pos: Vector2, rx: float, ry: float, col: Color, base_xf: Transform2D):
	if col.a <= 0.01:
		return
	var xf := base_xf * Transform2D(0.0, Vector2(1.0, ry / maxf(1.0, rx)), 0.0, local_pos)
	ci.draw_set_transform_matrix(xf)
	ci.draw_circle(Vector2.ZERO, rx, col)

func _draw_soft_glow(ci: CanvasItem, local_pos: Vector2, rad: float, col: Color, base_xf: Transform2D):
	if col.a <= 0.01:
		return
	ci.draw_set_transform_matrix(base_xf)
	ci.draw_circle(local_pos, rad, col)

func _draw_faction_piece(ci: CanvasItem, fv: String, slot: String, local_xf: Transform2D, size: Vector2, anchor_norm: Vector2, tint: Color = Color.WHITE):
	if not FACTION_REGIONS.has(fv):
		return
	var info: Dictionary = FACTION_REGIONS[fv]
	var t := tex(str(info.atlas))
	if t == null:
		return
	var src_r: Rect2 = info[slot]
	ci.draw_set_transform_matrix(local_xf)
	var dst_r := Rect2(-size * anchor_norm, size)
	ci.draw_texture_rect_region(t, dst_r, src_r, tint)

func _draw_trait_overlay(ci: CanvasItem, traits: Dictionary, base_xf: Transform2D, pos: Vector2, scale_sz: Vector2, broken: bool, t_sec: float):
	if traits.has("tr_thorns_shell") and not broken:
		var thorn_t := tex("shared/tr_thorns_shell.png")
		if thorn_t != null:
			var xf := base_xf * Transform2D(-0.08, scale_sz, 0.0, pos)
			ci.draw_set_transform_matrix(xf)
			ci.draw_texture_rect(thorn_t, Rect2(-thorn_t.get_size() * 0.5, thorn_t.get_size()), false, Color(1, 1, 1, 0.92))
	if traits.has("tr_limb_regen") and broken:
		var bud_t := tex("shared/tr_limb_regen.png")
		if bud_t != null:
			var pulse := 1.0 + 0.08 * sin(t_sec * 5.2)
			var xf := base_xf * Transform2D(0.0, scale_sz * 0.72 * pulse, 0.0, pos)
			ci.draw_set_transform_matrix(xf)
			ci.draw_texture_rect(bud_t, Rect2(-bud_t.get_size() * 0.5, bud_t.get_size()), false, Color(1, 0.9, 0.9, 0.95))

func _limb_info(u: Dictionary) -> Dictionary:
	var limbs: Array = u.get("limbs", [])
	if not limbs.is_empty():
		return limbs[0]
	return {}

func _tint_for(hit_f: float, wind: float) -> Color:
	return Color(1.0 + hit_f * 1.15, 1.0 + hit_f * 0.65 - wind * 0.08, 1.0 + hit_f * 0.5 - wind * 0.14, 1.0)

# ==============================================================================
# 1. 巨蟹底盘（支持原生背甲 / 修会蜂巢 / 孢子肺 / 断口 + 阵营叠层）
# ==============================================================================
func draw_crab(ci: CanvasItem, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, hit_f: float = 0.0, wind: float = 0.0):
	var limb := _limb_info(u)
	var limb_part := str(limb.get("limb_part", ""))
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var broken := bool(limb.get("broken", false)) or int(u.get("shell", 1)) <= 0
	var traits: Dictionary = u.get("traits", {})
	var breathe := sin(t_sec * 2.65)
	var pitch := 0.012 * breathe - 0.06 * wind + 0.10 * hit_f
	var tint := _tint_for(hit_f, wind)
	var grafted := bool(limb.get("grafted", false))
	var back_key := "hive" if ("hive" in limb_part or int(limb.get("drop_part", -1)) == 7) else ("lung" if "lung" in limb_part else "shell")
	var base := Transform2D(0.0, Vector2.ONE * scale_by, 0.0, pos + Vector2(0, 6.0 * breathe))

	# 接地椭圆影（扁平接触影，不遮挡地面与背景）
	_draw_contact_shadow(ci, Vector2(0, 148), 210.0, 22.0, Color(0, 0.04, 0.05, 0.48), base)
	if grafted and not broken:
		_draw_contact_shadow(ci, Vector2(20, -68), 115.0, 48.0, Color(0.95, 0.68, 0.25, 0.12 + 0.06 * sin(t_sec * 4.0)), base)
	if wind > 0.05:
		_draw_contact_shadow(ci, Vector2(0, -10), 165.0, 110.0, Color(1.0, 0.42, 0.12, 0.16 * wind), base)

	# 步足（简化 4 组双骨支腿）
	var leg_specs := [
		[Vector2(-115, 20), Vector2(-235, 132), 0.72, 0.72],
		[Vector2(105, 24), Vector2(215, 130), 0.70, 0.72],
		[Vector2(-145, 42), Vector2(-278, 148), 0.90, 0.95],
		[Vector2(138, 42), Vector2(252, 148), 0.88, 0.95],
	]
	for ls in leg_specs:
		var hip: Vector2 = ls[0]
		var foot: Vector2 = ls[1] + Vector2(0, -4.0 * breathe)
		var dir_x: float = -1.0 if foot.x < hip.x else 1.0
		var knee := _solve_2bone(hip, foot, 118.0, 138.0, -dir_x)
		var l_tint := tint.darkened(0.18 if ls[3] < 0.9 else 0.0)
		_draw_bone(ci, "crab/thigh.png", CRAB_PIVOTS.thigh, hip, knee, 489.0, 0.24 * float(ls[2]), base, l_tint, dir_x)
		_draw_bone(ci, "crab/foot.png", CRAB_PIVOTS.foot, knee, foot, 609.0, 0.21 * float(ls[2]), base, l_tint, dir_x)

	var body_xf := base * Transform2D(pitch, Vector2.ONE, 0.0, Vector2.ZERO)
	# 远钳
	_draw_part(ci, "crab/far.png", CRAB_PIVOTS.far, body_xf * Transform2D(0.25 + 0.04 * breathe - 0.14 * wind, Vector2(0.42, 0.40), 0.0, Vector2(-150, -4)), tint)
	# 躯干底盘
	_draw_part(ci, "crab/torso.png", CRAB_PIVOTS.torso, body_xf * Transform2D(0.0, Vector2(0.38, 0.31), 0.0, Vector2.ZERO), tint)

	# 背部挂槽（蜂巢 / 孢子肺 / 原生甲 / 断口）
	if not broken:
		if back_key == "hive":
			_draw_part(ci, "crab/hive.png", CRAB_PIVOTS.hive, body_xf * Transform2D(0.015 * breathe, Vector2(0.29, 0.27), 0.0, Vector2(24, -72)), tint)
			if fv != "wild" and FACTION_REGIONS.has(fv):
				_draw_faction_piece(ci, fv, "seam", body_xf * Transform2D(0.0, Vector2.ONE, 0.0, Vector2(24, -74)), Vector2(185, 78), Vector2(0.5, 0.55), tint)
			# 六联喷口微光
			_draw_soft_glow(ci, Vector2(-12, -135), 42.0, Color(1.0, 0.55, 0.12, 0.22 + 0.35 * wind), body_xf)
		elif back_key == "lung":
			var lp := 1.0 + 0.04 * sin(t_sec * 3.8)
			_draw_part(ci, "crab/lung.png", CRAB_PIVOTS.lung, body_xf * Transform2D(0.0, Vector2(0.28 * lp, 0.25 * lp), 0.0, Vector2(24, -72)), tint)
		else:
			_draw_part(ci, "crab/shell.png", CRAB_PIVOTS.shell, body_xf * Transform2D(0.0, Vector2(0.37, 0.33), 0.0, Vector2(3, -36)), tint)
		# 阵营背脊叠层
		if fv != "wild" and FACTION_REGIONS.has(fv) and back_key == "shell":
			_draw_faction_piece(ci, fv, "crest", body_xf * Transform2D(-0.08, Vector2.ONE, 0.0, Vector2(14, -72)), Vector2(220, 185), Vector2(0.5, 0.855), tint)
			_draw_faction_piece(ci, fv, "seam", body_xf * Transform2D(0.0, Vector2.ONE, 0.0, Vector2(14, -74)), Vector2(185, 75), Vector2(0.5, 0.5), tint)
	else:
		_draw_part(ci, "crab/socket.png", CRAB_PIVOTS.socket, body_xf * Transform2D(0.0, Vector2(0.28, 0.25), 0.0, Vector2(24, -72)), tint)

	# 特性叠件（棘壳 / 断口再生肉芽）
	_draw_trait_overlay(ci, traits, body_xf, Vector2(24, -92 if not broken else -76), Vector2(0.32, 0.32), broken, t_sec)

	# 近侧主钳
	var w_pos := Vector2(170, 56 + 4.0 * breathe) + Vector2(24 * wind, -20 * wind)
	var gap := 0.28 + 0.05 * breathe + 0.32 * wind
	var ang := 0.08 + 0.22 * wind
	_draw_part(ci, "crab/upper.png", CRAB_PIVOTS.upper, body_xf * Transform2D(ang, Vector2(0.25, 0.22), 0.0, w_pos), tint)
	_draw_part(ci, "crab/lower.png", CRAB_PIVOTS.lower, body_xf * Transform2D(ang - gap, Vector2(0.25, 0.22), 0.0, w_pos), tint)

	# 阵营肩盖
	if fv != "wild" and FACTION_REGIONS.has(fv):
		_draw_faction_piece(ci, fv, "cap", body_xf * Transform2D(0.18, Vector2.ONE, 0.0, Vector2(150, -4)), Vector2(145, 155), Vector2(0.5, 0.48), tint)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ==============================================================================
# 2. 血电哨兵（支持主臂骨刃 / 肩颚寄生 / 三道喉缝 / 断口）
# ==============================================================================
func draw_sentinel(ci: CanvasItem, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, hit_f: float = 0.0, wind: float = 0.0):
	var limb := _limb_info(u)
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var broken := bool(limb.get("broken", false)) or int(u.get("shell", 1)) <= 0
	var traits: Dictionary = u.get("traits", {})
	var breathe := sin(t_sec * 2.4)
	var tint := _tint_for(hit_f, wind)
	var rot := 0.015 * breathe + 0.07 * wind + 0.08 * hit_f
	var base := Transform2D(0.0, Vector2.ONE * scale_by, 0.0, pos)

	_draw_contact_shadow(ci, Vector2(0, 142), 115.0, 16.0, Color(0, 0.04, 0.05, 0.50), base)
	if wind > 0.05:
		_draw_contact_shadow(ci, Vector2(-15, -30), 125.0, 95.0, Color(1.0, 0.25, 0.14, 0.15 * wind), base)

	# 双腿 IK（thigh/shin 为竖向原图，vertical=true 严丝合缝连接髋/膝/踝）
	var f_hip := Vector2(-24, 34)
	var b_hip := Vector2(36, 40)
	var f_ank := Vector2(-62, 128)
	var b_ank := Vector2(68, 124)
	var f_knee := _solve_2bone(f_hip, f_ank, 58.0, 60.0, 1.0)
	var b_knee := _solve_2bone(b_hip, b_ank, 56.0, 58.0, -1.0)
	_draw_bone(ci, "sentinel/thigh.png", SENTINEL_PIVOTS.thigh, b_hip, b_knee, 323.0, 0.24, base, tint.darkened(0.14), 1.0, true)
	_draw_bone(ci, "sentinel/shin.png", SENTINEL_PIVOTS.shin, b_knee, b_ank, 328.0, 0.23, base, tint.darkened(0.14), 1.0, true)
	_draw_part(ci, "sentinel/foot.png", SENTINEL_PIVOTS.foot, base * Transform2D(0.0, Vector2(0.20, 0.19), 0.0, b_ank), tint.darkened(0.12))
	_draw_bone(ci, "sentinel/thigh.png", SENTINEL_PIVOTS.thigh, f_hip, f_knee, 323.0, 0.26, base, tint, 1.0, true)
	_draw_bone(ci, "sentinel/shin.png", SENTINEL_PIVOTS.shin, f_knee, f_ank, 328.0, 0.24, base, tint, 1.0, true)
	_draw_part(ci, "sentinel/foot.png", SENTINEL_PIVOTS.foot, base * Transform2D(0.0, Vector2(0.22, 0.21), 0.0, f_ank), tint)

	var body_xf := base * Transform2D(rot, Vector2.ONE, 0.0, Vector2(0, -18 + 3.0 * breathe))
	# 远臂
	_draw_part(ci, "sentinel/far_arm.png", SENTINEL_PIVOTS.far_arm, body_xf * Transform2D(0.06 * breathe + 0.16 * wind, Vector2(0.29, 0.29), 0.0, Vector2(-62, -32)), tint)
	# 圣庭圣环压在躯干与头盔后方
	if fv == "bone_court":
		_draw_faction_piece(ci, fv, "crest", body_xf * Transform2D(0.02, Vector2.ONE, 0.0, Vector2(-12, -55)), Vector2(215, 195), Vector2(0.5, 0.855), tint)
	# 躯干
	_draw_part(ci, "sentinel/torso.png", SENTINEL_PIVOTS.torso, body_xf * Transform2D(0.0, Vector2(0.29, 0.29), 0.0, Vector2.ZERO), tint)
	# 其他阵营背脊叠层
	if fv != "wild" and fv != "bone_court" and FACTION_REGIONS.has(fv):
		_draw_faction_piece(ci, fv, "crest", body_xf * Transform2D(0.32, Vector2.ONE, 0.0, Vector2(45, -48)), Vector2(150, 165), Vector2(0.5, 0.855), tint)
	# 头盔 + 红色目镜（对准面罩眼缝）
	var head_xf := body_xf * Transform2D(-0.04 * breathe - 0.06 * wind, Vector2(0.27, 0.27), 0.0, Vector2(-4, -44))
	_draw_part(ci, "sentinel/head.png", SENTINEL_PIVOTS.head, head_xf, tint)
	_draw_soft_glow(ci, Vector2(-28, -140), 22.0, Color(1.0, 0.22, 0.08, 0.42 + 0.28 * wind), head_xf)

	# 肩环与寄生副颚
	var sh_pos := Vector2(54, -38)
	if not broken:
		if wind > 0.15:
			_draw_part(ci, "sentinel/plate_flap.png", SENTINEL_PIVOTS.plate_flap, body_xf * Transform2D(0.02, Vector2(0.22, 0.22), 0.0, sh_pos + Vector2(26, -18)), tint)
			var jr_xf := body_xf * Transform2D(-0.14 * wind, Vector2(0.24, 0.24), 0.0, sh_pos)
			_draw_part(ci, "sentinel/jaw_root.png", SENTINEL_PIVOTS.jaw_root, jr_xf, tint)
			_draw_part(ci, "sentinel/slits_glow.png", SENTINEL_PIVOTS.slits_glow, jr_xf * Transform2D(0.0, Vector2(0.95, 0.95), 0.0, Vector2(-15, 2)), Color(1, 0.72, 0.35, 0.45 + 0.55 * wind))
			var jh_xf := jr_xf * Transform2D(0.0, Vector2.ONE, 0.0, Vector2(-172, -280))
			_draw_part(ci, "sentinel/jaw_lower.png", SENTINEL_PIVOTS.jaw_lower, jh_xf * Transform2D(0.25 - 0.38 * wind, Vector2(0.86, 0.86), 0.0, Vector2(6, 34)), tint)
			_draw_part(ci, "sentinel/jaw_upper.png", SENTINEL_PIVOTS.jaw_upper, jh_xf * Transform2D(0.04 + 0.18 * wind, Vector2(0.88, 0.88), 0.0, Vector2.ZERO), tint)
		else:
			_draw_part(ci, "sentinel/pauldron_closed.png", SENTINEL_PIVOTS.pauldron_closed, body_xf * Transform2D(0.05 * breathe, Vector2(0.25, 0.25), 0.0, sh_pos + Vector2(4, -2)), tint)
	else:
		_draw_part(ci, "sentinel/shoulder_stump.png", SENTINEL_PIVOTS.shoulder_stump, body_xf * Transform2D(0.0, Vector2(0.24, 0.24), 0.0, sh_pos), tint)

	# 主臂与血电骨刃（断臂时露断腕）
	var arm_xf := body_xf * Transform2D(0.08 * breathe + 0.38 * wind, Vector2(0.30, 0.30), 0.0, Vector2(58, -12))
	_draw_part(ci, "sentinel/main_arm.png", SENTINEL_PIVOTS.main_arm, arm_xf, tint)
	if not broken:
		_draw_part(ci, "sentinel/blade.png", SENTINEL_PIVOTS.blade, arm_xf * Transform2D(-0.22 - 0.20 * wind, Vector2(0.82, 0.82), 0.0, Vector2(-38, 222)), tint)
	else:
		_draw_part(ci, "sentinel/arm_stump.png", SENTINEL_PIVOTS.arm_stump, arm_xf * Transform2D(0.0, Vector2(0.68, 0.68), 0.0, Vector2(-36, 200)), tint)

	_draw_trait_overlay(ci, traits, body_xf, sh_pos, Vector2(0.24, 0.24), broken, t_sec)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ==============================================================================
# 3. 沸血猎犬（含可拆裂骨兽颚与三道喉缝；支持 omit_jaw 供圣母抓取后隐藏供体颚）
# ==============================================================================
func draw_beast_jaw(ci: CanvasItem, xf: Transform2D, open_amt: float, slits_val: float, tint: Color = Color.WHITE, is_sentinel: bool = false):
	var pref := "sentinel" if is_sentinel else "hound"
	var neck_key := "jaw_root" if is_sentinel else "jaw_neck"
	var pv: Dictionary = SENTINEL_PIVOTS if is_sentinel else HOUND_PIVOTS
	_draw_part(ci, "%s/%s.png" % [pref, neck_key], pv[neck_key], xf, tint)
	if slits_val > 0.04:
		_draw_part(ci, "%s/slits_glow.png" % pref, pv.slits_glow, xf * Transform2D(0.0, Vector2(0.95, 0.95), 0.0, Vector2(-15, 2)), Color(1.0, 0.78, 0.42, clampf(slits_val, 0.0, 1.0)))
	var condyle_xf := xf * Transform2D(0.0, Vector2.ONE, 0.0, Vector2(-172, -280))
	_draw_part(ci, "%s/jaw_lower.png" % pref, pv.jaw_lower, condyle_xf * Transform2D(0.28 - 0.44 * open_amt, Vector2(0.86, 0.86), 0.0, Vector2(6, 34)), tint)
	_draw_part(ci, "%s/jaw_upper.png" % pref, pv.jaw_upper, condyle_xf * Transform2D(0.06 + 0.18 * open_amt, Vector2(0.88, 0.88), 0.0, Vector2.ZERO), tint)

func draw_hound(ci: CanvasItem, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, hit_f: float = 0.0, wind: float = 0.0, omit_jaw: bool = false):
	var limb := _limb_info(u)
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var broken := bool(limb.get("broken", false)) or int(u.get("shell", 1)) <= 0
	var traits: Dictionary = u.get("traits", {})
	var breathe := sin(t_sec * 3.2)
	var tint := _tint_for(hit_f, wind)
	var rot := 0.02 * breathe - 0.12 * wind + 0.09 * hit_f
	var base := Transform2D(0.0, Vector2.ONE * scale_by, 0.0, pos + Vector2(-wind * 18.0, 4.0 * breathe + wind * 8.0))

	_draw_contact_shadow(ci, Vector2(0, 132), 160.0, 18.0, Color(0, 0.04, 0.05, 0.50), base)
	if wind > 0.05:
		_draw_contact_shadow(ci, Vector2(-65, 22), 95.0, 58.0, Color(1.0, 0.34, 0.08, 0.16 * wind), base)

	var body_xf := base * Transform2D(rot, Vector2.ONE, 0.0, Vector2.ZERO)
	# 远侧双足（竖向原图 vertical=true）
	_draw_bone(ci, "hound/hind_thigh.png", HOUND_PIVOTS.hind_thigh, Vector2(56, 26), Vector2(82, 74), 308.0, 0.22, body_xf, tint.darkened(0.2), 1.0, true)
	_draw_bone(ci, "hound/hind_shin.png", HOUND_PIVOTS.hind_shin, Vector2(82, 74), Vector2(72, 114), 316.0, 0.21, body_xf, tint.darkened(0.2), 1.0, true)
	_draw_part(ci, "hound/paw_hind.png", HOUND_PIVOTS.paw_hind, body_xf * Transform2D(0.0, Vector2(0.16, 0.15), 0.0, Vector2(72, 114)), tint.darkened(0.18))
	_draw_bone(ci, "hound/fore_upper.png", HOUND_PIVOTS.fore_upper, Vector2(-66, 32), Vector2(-84, 78), 314.0, 0.24, body_xf, tint.darkened(0.18), 1.0, true)
	_draw_bone(ci, "hound/fore_lower.png", HOUND_PIVOTS.fore_lower, Vector2(-84, 78), Vector2(-94, 118), 324.0, 0.23, body_xf, tint.darkened(0.18), 1.0, true)
	_draw_part(ci, "hound/paw_front.png", HOUND_PIVOTS.paw_front, body_xf * Transform2D(0.0, Vector2(0.17, 0.16), 0.0, Vector2(-94, 118)), tint.darkened(0.15))

	# 双段骨尾
	var tb_rot := 0.12 + 0.12 * sin(t_sec * 3.8 - 1.0) - 0.22 * wind
	var tb_xf := body_xf * Transform2D(tb_rot, Vector2(0.28, 0.28), 0.0, Vector2(105, -24))
	_draw_part(ci, "hound/tail_base.png", HOUND_PIVOTS.tail_base, tb_xf, tint)
	_draw_part(ci, "hound/tail_tip.png", HOUND_PIVOTS.tail_tip, tb_xf * Transform2D(-0.14 + 0.18 * sin(t_sec * 3.8 - 2.0), Vector2(1.08, 1.08), 0.0, Vector2(298, -260)), tint)

	# 躯干
	_draw_part(ci, "hound/torso.png", HOUND_PIVOTS.torso, body_xf * Transform2D(0.0, Vector2(0.32, 0.32), 0.0, Vector2.ZERO), tint)
	if fv != "wild" and FACTION_REGIONS.has(fv):
		_draw_faction_piece(ci, fv, "crest", body_xf * Transform2D(0.25, Vector2.ONE, 0.0, Vector2(-12, -32)), Vector2(170, 180), Vector2(0.5, 0.855), tint)

	# 近侧双足（竖向原图 vertical=true）
	_draw_bone(ci, "hound/hind_thigh.png", HOUND_PIVOTS.hind_thigh, Vector2(88, 18), Vector2(118, 70), 308.0, 0.24, body_xf, tint, 1.0, true)
	_draw_bone(ci, "hound/hind_shin.png", HOUND_PIVOTS.hind_shin, Vector2(118, 70), Vector2(110, 118), 316.0, 0.23, body_xf, tint, 1.0, true)
	_draw_part(ci, "hound/paw_hind.png", HOUND_PIVOTS.paw_hind, body_xf * Transform2D(0.0, Vector2(0.18, 0.17), 0.0, Vector2(110, 118)), tint)
	_draw_bone(ci, "hound/fore_upper.png", HOUND_PIVOTS.fore_upper, Vector2(-24, 24), Vector2(-42, 74), 314.0, 0.25, body_xf, tint, 1.0, true)
	_draw_bone(ci, "hound/fore_lower.png", HOUND_PIVOTS.fore_lower, Vector2(-42, 74), Vector2(-54, 120), 324.0, 0.24, body_xf, tint, 1.0, true)
	_draw_part(ci, "hound/paw_front.png", HOUND_PIVOTS.paw_front, body_xf * Transform2D(0.0, Vector2(0.19, 0.18), 0.0, Vector2(-54, 120)), tint)

	# 颈位兽颚（转移到圣母肩环后隐藏原颚）
	var nk_pos := Vector2(-94, -14)
	if not omit_jaw:
		if not broken:
			var jaw_xf := body_xf * Transform2D(-0.34 + 0.06 * breathe - 0.14 * wind, Vector2(0.24, 0.24), 0.0, nk_pos)
			draw_beast_jaw(ci, jaw_xf, 0.25 + 0.55 * wind, wind, tint, false)
		else:
			_draw_part(ci, "hound/neck_stump.png", HOUND_PIVOTS.neck_stump, body_xf * Transform2D(0.0, Vector2(0.26, 0.26), 0.0, nk_pos), tint)

	_draw_trait_overlay(ci, traits, body_xf, nk_pos, Vector2(0.24, 0.24), broken, t_sec)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ==============================================================================
# 4. 泵房圣母首领（含炉心发光、调律钟芯、抓取爪、泵臂与肩环融合猎犬兽颚）
# ==============================================================================
func draw_matron(ci: CanvasItem, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, opts: Dictionary = {}):
	var hit_f := float(opts.get("hit_f", 0.0))
	var wind := float(opts.get("wind", 0.0))
	var grab_prog := float(opts.get("grab_prog", 0.0))
	var fused := bool(opts.get("fused", false))
	var shoulder_broken := bool(opts.get("shoulder_broken", false))
	var pump_broken := bool(opts.get("pump_broken", false))
	var shoulder_wind := float(opts.get("shoulder_wind", 0.0))
	var tint := _tint_for(hit_f, wind)
	var breathe := sin(t_sec * 2.8)
	var rot := -0.14 * grab_prog + 0.06 * hit_f - 0.08 * shoulder_wind
	var base := Transform2D(0.0, Vector2.ONE * scale_by, 0.0, pos + Vector2(sin(t_sec * 2.0) * 4.0, 4.0 * breathe))

	_draw_contact_shadow(ci, Vector2(105, -2), 235.0, 26.0, Color(0, 0.04, 0.05, 0.56), base)
	var body_s := 0.50
	var body_xf := base * Transform2D(rot, Vector2.ONE * body_s, 0.0, Vector2.ZERO)

	# 局部锚点（相对 matron/body.png 左上角）
	var core_p := Vector2(155, 430) - MATRON_PIVOTS.body
	var socket_p := Vector2(394, 489) - MATRON_PIVOTS.body
	var root_p := Vector2(294, 396) - MATRON_PIVOTS.body
	var far_p := Vector2(144, 408) - MATRON_PIVOTS.body
	var bell_p := Vector2(488, 440) - MATRON_PIVOTS.body

	# 泵臂（远肩）
	if not pump_broken:
		var muzzle_p := Vector2(-181 - wind * 140.0, 825 - wind * 200.0) - MATRON_PIVOTS.body
		var mid_p := _solve_2bone(far_p, muzzle_p, 350.0, 350.0, 1.0)
		_draw_bone(ci, "matron/upper.png", MATRON_PIVOTS.upper, far_p, mid_p, 526.0, 0.70, body_xf, tint)
		_draw_bone(ci, "matron/pump.png", MATRON_PIVOTS.pump, muzzle_p, mid_p, 522.0, 0.74, body_xf, tint)
	else:
		_draw_part(ci, "hound/neck_stump.png", HOUND_PIVOTS.neck_stump, body_xf * Transform2D(0.0, Vector2(0.48, 0.48), 0.0, far_p), tint)

	# 调律钟芯（抓取节拍预告）
	var bell_t := tex("shared/tuning_bell.png")
	if bell_t != null:
		var b_xf := body_xf * Transform2D(0.19 + 0.06 * sin(t_sec * 3.0), Vector2(0.76, 0.76), 0.0, bell_p)
		ci.draw_set_transform_matrix(b_xf)
		ci.draw_texture_rect(bell_t, Rect2(Vector2(-226, -471), bell_t.get_size()), false, tint)
	if grab_prog > 0.02:
		_draw_soft_glow(ci, bell_p + Vector2(60, -140), 155.0, Color(1.0, 0.82, 0.42, 0.35 + 0.35 * sin(t_sec * 9.0)), body_xf)

	# 圣母躯体
	_draw_part(ci, "matron/body.png", MATRON_PIVOTS.body, body_xf, tint)
	# 胸口炉心发光
	_draw_soft_glow(ci, core_p, 140.0 + (70.0 if shoulder_broken else 0.0), Color(1.0, 0.36, 0.16, 0.28 + 0.16 * sin(t_sec * 4.0) + (0.42 if shoulder_broken else 0.0)), body_xf)

	# 抓取机械爪（近肩）
	var rest_wrist := Vector2(615 + sin(t_sec * 2.2) * 35.0, 926 + sin(t_sec * 3.0) * 40.0) - MATRON_PIVOTS.body
	var grab_target := Vector2(-420, -490)
	var wrist_p := rest_wrist.lerp(grab_target, grab_prog)
	var c_mid := _solve_2bone(root_p, wrist_p, 385.0, 385.0, -1.0)
	_draw_bone(ci, "matron/upper.png", MATRON_PIVOTS.upper, root_p, c_mid, 526.0, 0.74, body_xf, tint)
	_draw_bone(ci, "matron/pump.png", MATRON_PIVOTS.pump, wrist_p, c_mid, 522.0, 0.76, body_xf, tint)
	var claw_key := "matron/grip.png" if grab_prog > 0.6 else "matron/open.png"
	var claw_pv: Vector2 = MATRON_PIVOTS.grip if grab_prog > 0.6 else MATRON_PIVOTS.open
	_draw_part(ci, claw_key, claw_pv, body_xf * Transform2D(lerpf(-0.68, -0.32, grab_prog), Vector2(0.69, 0.69), 0.0, wrist_p), tint)

	# 肩环嫁接接口 + 融合后的猎犬兽颚
	_draw_part(ci, "hound/graft_ring.png", HOUND_PIVOTS.graft_ring, body_xf * Transform2D(0.16, Vector2(0.72, 0.72), 0.0, socket_p), tint)
	if grab_prog > 0.02:
		_draw_soft_glow(ci, socket_p, 165.0, Color(1.0, 0.82, 0.42, 0.35 + 0.3 * sin(t_sec * 10.0)), body_xf)
	if fused and not shoulder_broken:
		var jaw_xf := body_xf * Transform2D(-0.78 + 0.06 * sin(t_sec * 3.0) + 0.30 * shoulder_wind, Vector2(0.70, 0.70), 0.0, socket_p + Vector2(-12, -16))
		draw_beast_jaw(ci, jaw_xf, 0.28 + 0.58 * shoulder_wind, shoulder_wind, tint, false)
		_draw_faction_piece(ci, "brass_order", "seam", body_xf * Transform2D(0.18, Vector2.ONE, 0.0, socket_p + Vector2(0, 32)), Vector2(180, 74), Vector2(0.5, 0.5), tint)
	elif fused and shoulder_broken:
		_draw_part(ci, "hound/neck_stump.png", HOUND_PIVOTS.neck_stump, body_xf * Transform2D(0.0, Vector2(0.58, 0.58), 0.0, socket_p), tint)

	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ==============================================================================
# 5. 蛛皇母机（8 条三段步足、双排 8 囊、可拆近侧输管步足）与震囊落虱虫群
# ==============================================================================
func _spider_seed(n: float) -> float:
	var v := sin(n * 14.723 + 1.2) * 42511.0
	return v - floorf(v)

func _spider_ramp(t: float, a: float, b: float) -> float:
	var x := clampf((t - a) / maxf(0.0001, b - a), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

func _draw_spider_bone(ci: CanvasItem, k: String, p: Vector2, q: Vector2, thick: float, mirror: float, base_xf: Transform2D, tint: Color):
	var ref := Vector2(1081.0, -3.0) if k == "piston" else (Vector2(1048.0, 6.0) if k == "knee" else Vector2(1109.0, 180.0))
	var v := q - p
	var l := maxf(1.0, v.length())
	var s := thick * mirror
	var span := sqrt(maxf(1.0, l * l - (ref.y * s) * (ref.y * s)))
	var rot := v.angle() - atan2(ref.y * s, span)
	var xf := base_xf * Transform2D(rot, Vector2(span / ref.x, s), 0.0, p)
	_draw_part(ci, "spider/%s.png" % k, SPIDER_PIVOTS[k], xf, tint)

func _spider_egg_pos(i: int, motion: Vector2) -> Vector2:
	var row := i >> 2
	var j := i % 4
	return Vector2(1056.0 + float(j) * 92.0 + float(row) * 3.0, 337.0 - float(j) * 15.0 + float(row) * 85.0) - SPIDER_ORIGIN + motion

func _spider_chain(i: int, t_sec: float, motion: Vector2, wind: float, limp: float) -> Array:
	var ls: Array = SPIDER_LEGS[i]
	var hip := Vector2(float(ls[0]), float(ls[1])) - SPIDER_ORIGIN + motion
	var knee_rest := Vector2(float(ls[2]), float(ls[3])) - SPIDER_ORIGIN
	var ankle_rest := Vector2(float(ls[4]), float(ls[5])) - SPIDER_ORIGIN
	var foot_rest := Vector2(float(ls[6]), float(ls[7])) - SPIDER_ORIGIN
	var q := fposmod(t_sec * 0.39 + float(i) * 0.376, 1.0)
	var lift := pow(sin(q / 0.17 * PI), 2.0) * 24.0 * (1.0 - wind) if q < 0.17 else 0.0
	var knee := knee_rest + motion * 0.72 + Vector2(0.0, wind * (23.0 if (i % 2) == 1 else -11.0) + limp * 8.0)
	var foot := foot_rest + Vector2((-1.0 if float(ls[6]) < float(ls[0]) else 1.0) * lift * 0.64, -lift)
	var a := (ankle_rest - knee_rest).length()
	var c := (foot_rest - ankle_rest).length()
	var ab := foot - knee
	var reach := maxf(1.0, ab.length())
	var l := clampf((a * a - c * c + reach * reach) / (2.0 * reach), -a + 0.01, a - 0.01)
	var h := sqrt(maxf(0.0, a * a - l * l))
	var side_sign := signf((foot_rest.x - knee_rest.x) * (ankle_rest.y - knee_rest.y) - (foot_rest.y - knee_rest.y) * (ankle_rest.x - knee_rest.x))
	if side_sign == 0.0:
		side_sign = 1.0
	var ankle := Vector2(
		knee.x + (ab.x * l - side_sign * ab.y * h) / reach,
		knee.y + (ab.y * l + side_sign * ab.x * h) / reach
	)
	return [hip, knee, ankle, foot, float(ls[8])]

func draw_spider(ci: CanvasItem, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, opts: Dictionary = {}):
	var limb := _limb_info(u)
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var broken := bool(limb.get("broken", false)) or int(u.get("shell", 1)) <= 0
	var traits: Dictionary = u.get("traits", {})
	var hit_f := float(opts.get("hit_f", 0.0))
	var wind := clampf(float(opts.get("wind", 0.0)), 0.0, 1.0)
	var shaking := bool(opts.get("shaking", false))
	var sac_states: Array = opts.get("sac_states", [0, 0])
	var sac_ages: Array = opts.get("sac_ages", [0.0, 0.0])
	var tint := _tint_for(hit_f, wind)
	var limp := 1.0 if broken else 0.0
	var shake := sin(t_sec * TAU * 6.0) if (shaking and not broken) else 0.0
	var motion := Vector2(
		sin(t_sec * 1.37) * 4.0 + shake * 7.0 + wind * 18.0 + hit_f * 26.0,
		sin(t_sec * 2.8) * 8.0 + shake * 12.0 - wind * 45.0 + limp * 16.0
	)
	var base := Transform2D(0.0, Vector2.ONE * (0.34 * scale_by), 0.0, pos)

	# 底层接触影与蓄力琥珀底光（对齐脚尖 y≈268）
	_draw_contact_shadow(ci, Vector2(0.0, 268.0), 540.0, 68.0, Color(0.0, 0.04, 0.06, 0.56), base)
	if wind > 0.05:
		_draw_contact_shadow(ci, Vector2(14.0, 268.0), 300.0, 54.0, Color(1.0, 0.44, 0.08, 0.24 * wind), base)

	# 5 条远侧/后侧步足（索引 0..4）
	for i in range(5):
		var ch := _spider_chain(i, t_sec, motion, wind, limp)
		var hip: Vector2 = ch[0]
		var knee: Vector2 = ch[1]
		var ankle: Vector2 = ch[2]
		var foot: Vector2 = ch[3]
		var w: float = ch[4]
		var dir_x := -1.0 if foot.x < hip.x else 1.0
		var l_tint := tint.darkened(0.22)
		_draw_spider_bone(ci, "piston", hip, knee, 0.244 * w, dir_x, base, l_tint)
		_draw_spider_bone(ci, "knee", knee, ankle, 0.246 * w, dir_x, base, l_tint)
		_draw_spider_bone(ci, "needle", ankle, foot, 0.221 * w, dir_x, base, l_tint)

	# 腹甲与阵营叠层
	var body_pos := Vector2(1180.0, 292.0) - SPIDER_ORIGIN + motion
	_draw_part(ci, "spider/body.png", SPIDER_PIVOTS.body, base * Transform2D(0.014 * sin(t_sec * 2.8), Vector2(0.566, 0.559), 0.0, body_pos), tint)
	if fv != "wild" and FACTION_REGIONS.has(fv):
		_draw_faction_piece(ci, fv, "crest", base * Transform2D(0.08, Vector2.ONE, 0.0, body_pos + Vector2(65, -245)), Vector2(460, 420), Vector2(0.5, 0.855), tint)
		_draw_faction_piece(ci, fv, "seam", base * Transform2D(0.0, Vector2.ONE, 0.0, body_pos + Vector2(-90, -10)), Vector2(360, 160), Vector2(0.5, 0.5), tint)

	# 头胸与复眼微光
	var neck_pos := Vector2(1031.0, 290.0) - SPIDER_ORIGIN + motion
	var head_ang := 0.026 * sin(t_sec * 2.8) - 0.102 * wind - 0.146 * limp
	_draw_part(ci, "spider/head.png", SPIDER_PIVOTS.head, base * Transform2D(head_ang, Vector2(0.487, 0.485), 0.0, neck_pos), tint)
	var eye_p := neck_pos + Vector2(-372.0 * cos(head_ang) - 184.0 * sin(head_ang), -372.0 * sin(head_ang) + 184.0 * cos(head_ang))
	_draw_soft_glow(ci, eye_p, 52.0, Color(1.0, 0.28, 0.04, 0.42 + 0.34 * wind), base)

	# 腹下双排 8 枚琥珀脓囊（row 0 = 第 1 拨，row 1 = 第 2 拨）
	for i in range(8):
		var row := i >> 2
		var st := int(sac_states[row]) if row < sac_states.size() else 0
		var age := float(sac_ages[row]) if row < sac_ages.size() else 0.0
		var ep := _spider_egg_pos(i, motion)
		var size := 1.0 - 0.055 * absf(float(i % 4) - 1.5)
		var q := (1.0 + 0.024 * sin(3.8 * t_sec + float(i)) + 0.084 * wind + 0.034 * wind * sin(14.0 * t_sec + float(i) * 0.7)) * 0.204 * size
		_draw_contact_shadow(ci, ep + Vector2(0.0, -8.0), 74.0, 62.0, Color(0.10, 0.02, 0.0, 0.76), base)
		if st == 0:
			var full_s := q * (1.0 - 0.09 * limp)
			_draw_part(ci, "spider/full.png", SPIDER_PIVOTS.full, base * Transform2D(0.06 * sin(float(i) + t_sec), Vector2(full_s, full_s * 1.05), 0.0, ep), tint)
			var f := (0.101 + 0.008 * sin(t_sec * 2.7 + float(i))) * size
			var mv := wind * 5.0 * sin(16.0 * t_sec + float(i))
			var b_key := "strideA" if sin(9.0 * t_sec + float(i) * 2.0) > 0.0 else "strideB"
			_draw_part(ci, "spider/%s.png" % b_key, SPIDER_PIVOTS[b_key], base * Transform2D(-0.74 + 0.13 * sin(5.0 * t_sec + float(i)), Vector2(f * 1.25, f * 1.49), 0.0, ep + Vector2(mv, 8.0 + mv * 0.5)), Color(0.18, 0.08, 0.04, 0.30))
			_draw_soft_glow(ci, ep + Vector2(0.0, 14.0), 56.0, Color(1.0, 0.62, 0.14, 0.32 + 0.42 * wind * (0.5 + 0.5 * cos(11.0 * t_sec + float(i)))), base)
		elif st == 1:
			var empty := _spider_ramp(age, 0.21, 0.51)
			if empty < 0.99:
				_draw_part(ci, "spider/split.png", SPIDER_PIVOTS.split, base * Transform2D(0.025, Vector2(q, q * 1.1), 0.0, ep + Vector2(0.0, 6.0)), Color(tint.r, tint.g, tint.b, 1.0 - empty))
			if empty > 0.01:
				_draw_part(ci, "spider/spent.png", SPIDER_PIVOTS.spent, base * Transform2D(-0.15, Vector2(0.192 * size, 0.191 * size), 0.0, ep + Vector2(0.0, -8.0)), Color(tint.r, tint.g, tint.b, empty))
		else:
			_draw_part(ci, "spider/spent.png", SPIDER_PIVOTS.spent, base * Transform2D(-0.15, Vector2(0.192 * size, 0.191 * size), 0.0, ep + Vector2(0.0, -8.0)), tint)

	# 3 条近侧步足（索引 5, 6, 7；索引 7 为可拆输管步足）
	for i in [5, 6, 7]:
		var lost: bool = (int(i) == 7 and broken)
		if lost:
			var stump_p := Vector2(863.0, 416.0) - SPIDER_ORIGIN + motion
			_draw_part(ci, "spider/stump.png", SPIDER_PIVOTS.stump, base * Transform2D(-0.4, Vector2(0.202, 0.20), 0.0, stump_p), tint)
			continue
		var ch := _spider_chain(i, t_sec, motion, wind, limp)
		var hip: Vector2 = ch[0]
		var knee: Vector2 = ch[1]
		var ankle: Vector2 = ch[2]
		var foot: Vector2 = ch[3]
		var w: float = ch[4]
		var dir_x := -1.0 if foot.x < hip.x else 1.0
		_draw_spider_bone(ci, "piston", hip, knee, 0.244 * w, dir_x, base, tint)
		_draw_spider_bone(ci, "knee", knee, ankle, 0.246 * w, dir_x, base, tint)
		_draw_spider_bone(ci, "needle", ankle, foot, 0.221 * w, dir_x, base, tint)
		if i == 7:
			var intensity := 0.34 + wind * 0.56 + 0.16 * sin(t_sec * 13.0)
			_draw_soft_glow(ci, hip, 58.0, Color(1.0, 0.54, 0.08, intensity), base)
			if wind > 0.05:
				var pq := fposmod(t_sec * 2.7, 1.0)
				_draw_soft_glow(ci, hip.lerp(knee, pq), 30.0, Color(1.0, 0.84, 0.32, wind * 0.90), base)

	# 特性叠件（棘壳 / 断足再生肉芽）
	var trait_p := (Vector2(863.0, 416.0) - SPIDER_ORIGIN + motion) if broken else (body_pos + Vector2(0.0, -140.0))
	_draw_trait_overlay(ci, traits, base, trait_p, Vector2(0.62, 0.62), broken, t_sec)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

func draw_spider_swarm(ci: CanvasItem, waves: Array, host_pos_map: Dictionary, hero_pos: Vector2, t_sec: float, clock: int, low_fx: bool = false):
	if waves.is_empty():
		return
	var count := 3 if low_fx else 4
	for w in waves:
		var swept := bool(w.get("swept", false))
		var hit_done := bool(w.get("hit", false))
		var rel_at := int(w.get("released_at", clock))
		var age := float(clock - rel_at) * 0.01
		var sweep_d := 0.0
		if swept:
			sweep_d = clampf(float(clock - int(w.get("swept_at", clock))) / 65.0, 0.0, 1.0)
			if sweep_d >= 1.0:
				continue
			age = maxf(0.0, float(int(w.get("swept_at", clock)) - rel_at) * 0.01)
		if hit_done and age > 2.05:
			continue
		var h_idx := int(w.get("host_idx", -1))
		var host_p: Vector2 = host_pos_map.get(h_idx, Vector2(1060.0, 560.0))
		var wave_no := int(w.get("wave_no", 0))
		# 扑击前的琥珀齿形预告环
		if not swept and not hit_done and age >= 1.45 and age < 1.80:
			var f := clampf((age - 1.45) / 0.35, 0.0, 1.0)
			ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, 0.24), 0.0, hero_pos + Vector2(96.0, -4.0)))
			ci.draw_arc(Vector2.ZERO, 96.0 - 62.0 * f, 0.0, TAU, 28, Color(1.0, 0.60, 0.22, 0.85 - f * 0.2), 2.5)
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		for j in range(count - 1, -1, -1):
			var idx := wave_no * 4 + j
			var drop := clampf(age / 0.25, 0.0, 1.0)
			var drop_ease := 1.0 - (1.0 - drop) * (1.0 - drop)
			var run := clampf((age - 0.25) / 1.20, 0.0, 1.0)
			var wait_x := hero_pos.x + 125.0 + float(j) * 48.0 + (20.0 if wave_no == 1 else 0.0)
			var start_p := host_p + Vector2(-18.0 + float(j) * 20.0, -28.0 + float(wave_no) * 16.0)
			var ground_y := hero_pos.y + 8.0 + float(j) * 6.0 - (24.0 if wave_no == 1 else 0.0) + sin(PI * run) * (-22.0 if wave_no == 1 else 18.0)
			var land_x := start_p.x - 56.0 + float(j) * 8.0
			var jump := _spider_ramp(age, 1.52 + 0.019 * float(j), 1.80)
			var gait := sin(age * 36.0 + float(idx) * 4.0)
			var bx := lerpf(start_p.x, land_x, drop_ease) + (wait_x - land_x) * run
			var by := lerpf(start_p.y + 20.0, ground_y - 16.0, drop * drop)
			if age > 0.25 and age < 0.40:
				by -= 12.0 * sin((age - 0.25) / 0.15 * PI)
			elif age >= 0.40 and age < 1.45:
				by -= absf(gait) * 6.0
			bx = lerpf(bx, hero_pos.x + 58.0 + float(j) * 12.0, jump)
			by -= jump * (38.0 + _spider_seed(float(idx) + 27.0) * 52.0) + sin(PI * jump) * (36.0 + _spider_seed(float(idx) + 15.0) * 44.0)
			var key := "jump" if (age < 0.28 or age > 1.52 + float(j) * 0.019) else ("ready" if age > 1.45 else ("strideA" if gait < 0.0 else "strideB"))
			var ang := ((1.0 - drop) * (3.1 if (idx % 2) == 1 else -2.9)) if age < 0.25 else (jump * 0.95 - 0.025)
			var sz := (0.145 - float(j) * 0.006) * (0.92 if wave_no == 1 else 1.0)
			var alpha := 1.0
			# 地面影
			if not swept and not hit_done:
				_draw_contact_shadow(ci, Vector2(bx, ground_y + 2.0), 36.0, 7.0, Color(0.0, 0.02, 0.04, 0.72), Transform2D.IDENTITY)
			# 落地水花环
			if age >= 0.25 and age < 0.56 and not swept:
				var rf := (age - 0.25) / 0.31
				ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, 0.18), 0.0, Vector2(land_x, ground_y)))
				ci.draw_arc(Vector2.ZERO, 12.0 + rf * 78.0, 0.0, TAU, 18, Color(0.58, 0.90, 0.95, 0.72 * (1.0 - rf)), 1.6)
				ci.draw_set_transform_matrix(Transform2D.IDENTITY)
			if swept:
				bx += sweep_d * (110.0 + _spider_seed(float(idx)) * 190.0)
				by += sweep_d * sweep_d * 290.0 - sweep_d * (340.0 + 120.0 * _spider_seed(float(idx)))
				ang += sweep_d * (5.5 + _spider_seed(float(idx) + 4.0) * 4.5)
				alpha = 1.0 - _spider_ramp(sweep_d, 0.43, 1.0)
				key = "jump"
				_draw_soft_glow(ci, Vector2(bx, by), 30.0, Color(0.28, 0.98, 1.0, alpha * 0.58), Transform2D.IDENTITY)
			elif hit_done:
				var hd := clampf((age - 1.80) / 0.25, 0.0, 1.0)
				bx += hd * 36.0
				by += hd * 58.0
				alpha = 1.0 - hd
			_draw_part(ci, "spider/%s.png" % key, SPIDER_PIVOTS[key], Transform2D(ang, Vector2(sz, sz), 0.0, Vector2(bx, by)), Color(1, 1, 1, alpha))
			if not swept and not hit_done and age > 0.32 and age < 1.45:
				_draw_soft_glow(ci, Vector2(bx + 4.0, by - 9.0), 12.0, Color(1.0, 0.62, 0.08, 0.38), Transform2D.IDENTITY)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
