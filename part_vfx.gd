extends RefCounted
# 部位活体微动作与常驻环境特效渲染器（玩家 72 器官 / 默认机械钳 / 杂交颚 / 全章节敌人及断口共用）
# 素材：art/vfx/part_ambient_vfx.png 与 art/rig/animated_claws.png（Doubao-Seedream-5.5 原生透明 RGBA PNG）
# 严格只调用 Godot 内置 CanvasItem 绘制 API 与自带 GradientTexture2D，100% 兼容 diver / organ_draw / enemy_draw / SubViewport / mirror。

const Brush = preload("res://combat_brush.gd")
const OrganRegistry := preload("res://organ_registry.gd")

const VFX_ATLAS_PATH := "res://art/vfx/part_ambient_vfx.png"
const CLAW_ATLAS_PATH := "res://art/rig/animated_claws.png"
const PARTS_B2_PATH := "res://art/rig/animated_parts_b2.png"
const BOSS_VFX_PATH := "res://art/vfx/boss_elite_vfx.png"
const INK := Color("241318")

# 实测精确外接矩形（2048x2048，3x3）
const VFX_RECTS := {
	"steam_puff": Rect2(91, 60, 592, 596),
	"steam_jet": Rect2(683, 117, 659, 494),
	"arc_bolt": Rect2(1369, 123, 652, 486),
	"arc_spark": Rect2(34, 728, 607, 584),
	"drill_spin": Rect2(693, 737, 647, 564),
	"spark_burst": Rect2(1415, 747, 577, 529),
	"frost_mist": Rect2(61, 1401, 558, 591),
	"spore_wisp": Rect2(697, 1411, 621, 544),
	"sacred_mote": Rect2(1396, 1410, 586, 585),
}

# 实测精确外接矩形（2304x1536，2x3，其中第1行第3列上下双钳完全分离无粘连）
const CLAW_RECTS := {
	"claw_base": Rect2(76, 202, 878, 568),
	"claw_upper": Rect2(1674, 159, 502, 292),
	"claw_lower": Rect2(1684, 497, 507, 273),
	"pincer_body": Rect2(81, 766, 806, 608),
	"pincer_lower": Rect2(976, 893, 475, 438),
	"drill_helix": Rect2(1563, 766, 685, 603),
}

# 第二批实测精确外接矩形（2304x1536，2x3，6 件独立无粘连）
const PARTS_B2_RECTS := {
	"pliers_upper": Rect2(50, 222, 740, 420),
	"pliers_lower": Rect2(814, 226, 711, 321),
	"gear_saw_blade": Rect2(1608, 108, 633, 640),
	"maw_body": Rect2(45, 791, 719, 569),
	"maw_lower": Rect2(821, 839, 615, 448),
	"chainsaw_blur": Rect2(1453, 876, 820, 522),
}

# BOSS 与精英专属 2K 原生透明大特效图集（2304x1536，2x3 实测外接矩形）
const BOSS_VFX_RECTS := {
	"boss_aura_fire": Rect2(66, 68, 660, 649),
	"boss_bell_wave": Rect2(802, 64, 696, 663),
	"boss_eye_halo": Rect2(1555, 63, 702, 673),
	"boss_sacred_seal": Rect2(50, 806, 685, 663),
	"boss_abyss_vortex": Rect2(793, 807, 710, 660),
	"elite_blood_mist": Rect2(1582, 811, 647, 650),
}

static var _vfx_tex: Texture2D = null
static var _claw_tex: Texture2D = null
static var _b2_tex: Texture2D = null
static var _boss_tex: Texture2D = null
static var _glow_tex: GradientTexture2D = null
static var _loaded := false
static var mild_gore := false

static func _load_png(path: String) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return null
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _ensure_loaded():
	if _loaded:
		return
	_loaded = true
	_vfx_tex = _load_png(VFX_ATLAS_PATH)
	_claw_tex = _load_png(CLAW_ATLAS_PATH)
	_b2_tex = _load_png(PARTS_B2_PATH)
	_boss_tex = _load_png(BOSS_VFX_PATH)
	var grad := Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.55),
		Color(1.0, 1.0, 1.0, 0.14),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 64
	gt.height = 64
	_glow_tex = gt

static func _draw_glow(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, rad: float, col: Color):
	_ensure_loaded()
	if _glow_tex == null or rad <= 0.5 or col.a <= 0.005:
		return
	ci.draw_set_transform_matrix(base_xf)
	ci.draw_texture_rect(_glow_tex, Rect2(pos - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0)), false, col)

static func _blit_vfx(ci: CanvasItem, base_xf: Transform2D, key: String, pos: Vector2, rot: float, target_w: float, target_h: float, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE):
	_ensure_loaded()
	if _vfx_tex == null or not VFX_RECTS.has(key) or tint.a <= 0.005:
		return
	var r: Rect2 = VFX_RECTS[key]
	var sx := target_w / maxf(1.0, r.size.x)
	var sy := target_h / maxf(1.0, r.size.y)
	ci.draw_set_transform_matrix(base_xf * Transform2D(rot, Vector2(sx, sy), 0.0, pos))
	ci.draw_texture_rect_region(_vfx_tex, Rect2(-r.size * pivot_norm, r.size), r, tint)

static func _blit_claw(ci: CanvasItem, base_xf: Transform2D, key: String, pos: Vector2, rot: float, sc: Vector2, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE):
	_ensure_loaded()
	if _claw_tex == null or not CLAW_RECTS.has(key):
		return
	var r: Rect2 = CLAW_RECTS[key]
	ci.draw_set_transform_matrix(base_xf * Transform2D(rot, sc, 0.0, pos))
	ci.draw_texture_rect_region(_claw_tex, Rect2(-r.size * pivot_norm, r.size), r, tint)

static func _blit_b2(ci: CanvasItem, base_xf: Transform2D, key: String, pos: Vector2, rot: float, sc: Vector2, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE):
	_ensure_loaded()
	if _b2_tex == null or not PARTS_B2_RECTS.has(key):
		return
	var r: Rect2 = PARTS_B2_RECTS[key]
	ci.draw_set_transform_matrix(base_xf * Transform2D(rot, sc, 0.0, pos))
	ci.draw_texture_rect_region(_b2_tex, Rect2(-r.size * pivot_norm, r.size), r, tint)

static func _blit_boss(ci: CanvasItem, base_xf: Transform2D, key: String, pos: Vector2, rot: float, target_w: float, target_h: float, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE):
	_ensure_loaded()
	if _boss_tex == null or not BOSS_VFX_RECTS.has(key) or tint.a <= 0.005:
		return
	var r: Rect2 = BOSS_VFX_RECTS[key]
	var sx := target_w / maxf(1.0, r.size.x)
	var sy := target_h / maxf(1.0, r.size.y)
	ci.draw_set_transform_matrix(base_xf * Transform2D(rot, Vector2(sx, sy), 0.0, pos))
	ci.draw_texture_rect_region(_boss_tex, Rect2(-r.size * pivot_norm, r.size), r, tint)

static func _hash1(n: float) -> float:
	var v := sin(n * 127.1 + 311.7) * 43758.5453
	return v - floorf(v)

# ==============================================================================
# 1. 明显可感知的间歇活体脉冲曲线（错峰触发，告别匀速死板）
# ==============================================================================

static func _single_snap(u: float) -> Vector3:
	# u in [0.0, 0.55]: 先张开 0.24s -> 0.07s 瞬间砸合 -> 0.16s 合拢火星衰减
	if u < 0.0 or u > 0.52:
		return Vector3.ZERO
	if u < 0.24:
		var k := u / 0.24
		var open_v := k * k * (3.0 - 2.0 * k)
		return Vector3(open_v, 0.0, 0.0)
	if u < 0.31:
		var k := (u - 0.24) / 0.07
		var open_v := 1.0 - k * k
		return Vector3(open_v, k, k * 0.55)
	var decay := clampf(1.0 - (u - 0.31) / 0.18, 0.0, 1.0)
	return Vector3(0.0, decay * 0.4, decay * decay)

static func snap_pulse(t: float, period := 2.7, phase := 0.0, double_snap := true) -> Dictionary:
	var p := maxf(0.8, period)
	var cyc_f := (t + phase * p) / p
	var cyc_i := int(floor(cyc_f))
	var local_t := (cyc_f - float(cyc_i)) * p
	var s1 := _single_snap(local_t)
	var open_v := s1.x
	var snap_v := s1.y
	var clank_v := s1.z
	if double_snap and (cyc_i % 2 == 0):
		var s2 := _single_snap(local_t - 0.36)
		open_v = maxf(open_v, s2.x * 0.88)
		snap_v = maxf(snap_v, s2.y)
		clank_v = maxf(clank_v, s2.z)
	return {"open": open_v, "snap": snap_v, "clank": clank_v}

static func rev_pulse(t: float, period := 2.9, phase := 0.0) -> Dictionary:
	var p := maxf(1.1, period)
	var u := fposmod(t + phase * p, p)
	var rev := 0.0
	if u < 0.88:
		if u < 0.18:
			var k := u / 0.18
			rev = k * k * (3.0 - 2.0 * k)
		elif u < 0.62:
			rev = 1.0
		else:
			var k := (u - 0.62) / 0.26
			rev = 1.0 - k * k * (3.0 - 2.0 * k)
	var jitter := Vector2(sin(t * 78.0 + phase * 11.0), cos(t * 64.0 + phase * 7.0)) * rev
	var surge := sin(u * 22.0) * 0.5 * rev + 0.5 * rev
	return {"rev": rev, "jitter": jitter, "surge": surge}

# ==============================================================================
# 2. 分层活动机械部件绘制（默认黄铜三爪钳 / 22 蜕壳重钳）
# ==============================================================================

static func draw_animated_claw(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, scale_val: float, angle: float, t: float, phase: float, atk_open := 0.0, atk_shut := 0.0) -> bool:
	_ensure_loaded()
	if _claw_tex == null:
		return false
	var sp := snap_pulse(t, 2.6, phase, true)
	var open_amt := clampf(float(sp.open) * 0.92 + atk_open * 0.75 - atk_shut * 0.95, 0.0, 1.0)
	var clank := clampf(maxf(float(sp.clank), atk_shut * 0.9), 0.0, 1.0)
	# 像素缩放对齐原 base.png 右下角黄铜钳体量（scale_val≈0.25 时全长约 210px）
	var s := scale_val * 0.96
	var claw_xf := base_xf * Transform2D(angle, Vector2.ONE, 0.0, pos)
	var base_r: Rect2 = CLAW_RECTS.claw_base
	var wrist_piv := Vector2(0.10, 0.45)
	# 底座中心齿轮铰链轴位于 claw_base 约 (0.43, 0.44)
	var hub_local := Vector2((0.43 - wrist_piv.x) * base_r.size.x * s, (0.44 - wrist_piv.y) * base_r.size.y * s)
	var jaw_ang := lerpf(0.05, 0.52, open_amt)
	var jaw_sc := Vector2.ONE * (s * 0.92)
	# 先画可动上下钳爪（铰链环压在齿轮轴下方，严丝合缝）
	_blit_claw(ci, claw_xf, "claw_upper", hub_local + Vector2(0.0, -4.0 * s), -jaw_ang, jaw_sc, Vector2(0.14, 0.56), Color.WHITE)
	_blit_claw(ci, claw_xf, "claw_lower", hub_local + Vector2(0.0, 4.0 * s), jaw_ang, jaw_sc, Vector2(0.14, 0.42), Color.WHITE)
	# 再画底座与中央直尖刺盖住铰链
	_blit_claw(ci, claw_xf, "claw_base", Vector2.ZERO, 0.0, Vector2.ONE * s, wrist_piv, Color.WHITE)
	# 合拢瞬间在钳口前缘迸出炽热金橙火星
	if clank > 0.04:
		var tip_local := pos + Vector2.from_angle(angle) * (base_r.size.x * 0.72 * s)
		draw_clank_spark(ci, base_xf, tip_local, clank, angle, 0.82 * (scale_val / 0.25))
	ci.draw_set_transform_matrix(base_xf)
	return true

static func draw_animated_pincer(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, scale_val: float, angle: float, t: float, phase: float, atk_snap := 0.0) -> bool:
	_ensure_loaded()
	if _claw_tex == null:
		return false
	var sp := snap_pulse(t, 2.85, phase, true)
	var open_amt := clampf(float(sp.open) * 0.95 - atk_snap * 0.85, 0.0, 1.0)
	var clank := clampf(maxf(float(sp.clank), atk_snap * 0.95), 0.0, 1.0)
	var s := scale_val * 0.94
	var p_xf := base_xf * Transform2D(angle, Vector2.ONE, 0.0, pos)
	var body_r: Rect2 = CLAW_RECTS.pincer_body
	var wrist_piv := Vector2(0.15, 0.22)
	# 下钳指铰链藏在蟹钳掌部下前缘 (0.50, 0.72)
	var hinge_local := Vector2((0.50 - wrist_piv.x) * body_r.size.x * s, (0.72 - wrist_piv.y) * body_r.size.y * s)
	var jaw_rot := lerpf(0.02, 0.56, open_amt)
	# 下可动钳指先绘于掌部后层，使连接处自然咬合
	_blit_claw(ci, p_xf, "pincer_lower", hinge_local, jaw_rot, Vector2.ONE * (s * 0.80), Vector2(0.38, 0.72), Color.WHITE)
	_blit_claw(ci, p_xf, "pincer_body", Vector2.ZERO, 0.0, Vector2.ONE * s, wrist_piv, Color.WHITE)
	if clank > 0.04:
		var tip_world := pos + Vector2(body_r.size.x * 0.68 * s, body_r.size.y * 0.44 * s).rotated(angle)
		draw_clank_spark(ci, base_xf, tip_world, clank, angle + 0.15, 0.78 * (scale_val / 0.26))
	ci.draw_set_transform_matrix(base_xf)
	return true

static func draw_animated_pliers(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, scale_val: float, angle: float, t: float, phase: float, atk_snap := 0.0, intensity := 1.0) -> bool:
	_ensure_loaded()
	if _b2_tex == null:
		return false
	var period := clampf(2.55 / maxf(0.8, sqrt(intensity)), 1.5, 2.7)
	var sp := snap_pulse(t, period, phase, true)
	var open_amt := clampf(float(sp.open) * 0.96 - atk_snap * 0.90, 0.0, 1.0)
	var clank := clampf(maxf(float(sp.clank), atk_snap * 0.95), 0.0, 1.0)
	var s := scale_val * 1.15
	var p_xf := base_xf * Transform2D(angle, Vector2.ONE, 0.0, pos)
	# 中央铆钉轴心前移 52*s，让手柄贴合袖口腕部，双钳嘴朝右剪刀开合
	var pivot_local := Vector2(180.0 * s, 10.0 * s)
	var jaw_ang := lerpf(0.03, 0.44, open_amt)
	_blit_b2(ci, p_xf, "pliers_lower", pivot_local, jaw_ang, Vector2.ONE * s, Vector2(0.41, 0.56), Color("e2d8d0"))
	_blit_b2(ci, p_xf, "pliers_upper", pivot_local, -jaw_ang, Vector2.ONE * s, Vector2(0.42, 0.45), Color.WHITE)
	if clank > 0.04:
		var tip_world := pos + Vector2(560.0 * s, 10.0 * s).rotated(angle)
		draw_clank_spark(ci, base_xf, tip_world, clank, angle, 0.85 * (scale_val / 0.22))
	ci.draw_set_transform_matrix(base_xf)
	return true

static func draw_animated_maw(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, scale_val: float, angle: float, t: float, phase: float, atk_snap := 0.0, mild_gore := false) -> bool:
	_ensure_loaded()
	if _b2_tex == null:
		return false
	var sp := snap_pulse(t, 2.65, phase, false)
	var open_amt := clampf(float(sp.open) * 0.95 + 0.10 * sin(t * 2.8 + phase) - atk_snap * 0.85, 0.0, 1.0)
	var clank := clampf(maxf(float(sp.clank), atk_snap * 0.90), 0.0, 1.0)
	var s := scale_val * 1.08
	var m_xf := base_xf * Transform2D(angle, Vector2.ONE, 0.0, pos)
	var body_r: Rect2 = PARTS_B2_RECTS.maw_body
	var wrist_piv := Vector2(0.12, 0.34)
	var hinge_local := Vector2((0.46 - wrist_piv.x) * body_r.size.x * s, (0.62 - wrist_piv.y) * body_r.size.y * s)
	var jaw_rot := lerpf(-0.18, 0.44, open_amt)
	# 先画胃囊掌体与上颌，再在下方铰链叠加可动下颌骨咬合
	_blit_b2(ci, m_xf, "maw_body", Vector2.ZERO, 0.0, Vector2.ONE * s, wrist_piv, Color.WHITE)
	_blit_b2(ci, m_xf, "maw_lower", hinge_local, jaw_rot, Vector2.ONE * (s * 0.72), Vector2(0.24, 0.45), Color.WHITE)
	var mouth_world := pos + Vector2(body_r.size.x * 0.66 * s, body_r.size.y * 0.22 * s).rotated(angle)
	var scol := Color("76f5a4") if mild_gore else Color("e85d75")
	draw_spores(ci, base_xf, mouth_world, t, phase, scol, 0.85 + open_amt * 0.5, 0.82 * (scale_val / 0.22), mild_gore)
	if clank > 0.04:
		draw_clank_spark(ci, base_xf, mouth_world + Vector2.from_angle(angle) * 18.0, clank * 0.85, angle, 0.74 * (scale_val / 0.22))
	ci.draw_set_transform_matrix(base_xf)
	return true

static func draw_animated_gear_saw(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, scale_val: float, angle: float, t: float, phase: float, atk_strike := 0.0, intensity := 1.0) -> bool:
	_ensure_loaded()
	if _b2_tex == null:
		return false
	var rp := rev_pulse(t, clampf(2.7 / maxf(0.8, sqrt(intensity)), 1.5, 2.9), phase)
	var rev := clampf(maxf(0.22, maxf(float(rp.rev), atk_strike)), 0.0, 1.0)
	var j_off: Vector2 = rp.jitter
	var hub: Vector2 = pos + Vector2.from_angle(angle) * (62.0 * (scale_val / 0.42)) + j_off * (3.2 * rev)
	var spin := t * (3.6 + 1.8 * intensity) + sin(t * 2.2 + phase) * 0.45 + rev * 11.5 * fposmod(t, 1.0) + atk_strike * 5.2
	var s := scale_val * 0.56
	_draw_glow(ci, base_xf, hub, 58.0 * rev, Color(1.0, 0.68, 0.24, 0.28 * rev))
	_blit_b2(ci, base_xf, "gear_saw_blade", hub, spin, Vector2.ONE * s, Vector2(0.5, 0.5), Color.WHITE)
	if rev > 0.35 or atk_strike > 0.1:
		var rim_ang := angle - 0.55 + sin(t * 16.0) * 0.25
		var rim_p: Vector2 = hub + Vector2.from_angle(rim_ang) * (PARTS_B2_RECTS.gear_saw_blade.size.x * 0.44 * s)
		draw_clank_spark(ci, base_xf, rim_p, maxf(rev * 0.9, atk_strike), rim_ang + PI * 0.5, 0.82 * intensity)
	ci.draw_set_transform_matrix(base_xf)
	return true

static func draw_chainsaw_blur(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, angle: float, length: float, rev: float, t: float, phase: float, scale := 1.0):
	_ensure_loaded()
	var r := clampf(rev, 0.0, 1.0)
	if r <= 0.04:
		return
	var dir := Vector2.from_angle(angle)
	var center := pos + dir * (length * 0.52)
	var flip_y := -1.0 if int(floor(t * 32.0 + phase * 7.0)) % 2 == 0 else 1.0
	if _b2_tex != null:
		var br: Rect2 = PARTS_B2_RECTS.chainsaw_blur
		var sx := (length * 1.05) / maxf(1.0, br.size.x)
		var sy := (length * 0.46) / maxf(1.0, br.size.y) * flip_y
		_blit_b2(ci, base_xf, "chainsaw_blur", center, angle, Vector2(sx, sy), Vector2(0.5, 0.5), Color(1.0, 0.94, 0.80, clampf(0.32 + r * 0.66, 0.0, 0.96)))
	if r > 0.30 and _vfx_tex != null:
		var tip := pos + dir * (length * 0.88)
		_blit_vfx(ci, base_xf, "spark_burst", tip, angle + PI + 0.30 * sin(t * 24.0), 82.0 * scale, 72.0 * scale, Vector2(0.24, 0.50), Color(1.0, 0.82, 0.46, r * 0.92))
	ci.draw_set_transform_matrix(base_xf)

static func draw_sniper_glint(ci: CanvasItem, base_xf: Transform2D, eye_pos: Vector2, aim_ang: float, t: float, phase: float, intensity := 1.0):
	_ensure_loaded()
	# 间歇性炼金复眼瞄准微闪星芒（每 2.5s 亮闪 0.65s，不遮挡面部）
	var u := fposmod(t + phase * 2.5, 2.5)
	var glint := 0.22
	if u < 0.65:
		glint = 0.22 + 0.78 * sin((u / 0.65) * PI)
	glint = clampf(glint * intensity, 0.0, 1.0)
	_draw_glow(ci, base_xf, eye_pos, 18.0 + 16.0 * glint, Color(0.42, 0.98, 0.92, 0.36 * glint))
	ci.draw_set_transform_matrix(base_xf)
	var r := 9.0 + 16.0 * glint
	ci.draw_line(eye_pos - Vector2(r, 0), eye_pos + Vector2(r, 0), Color(0.86, 1.0, 0.98, glint), 1.8, true)
	ci.draw_line(eye_pos - Vector2(0, r * 0.75), eye_pos + Vector2(0, r * 0.75), Color(0.86, 1.0, 0.98, glint), 1.8, true)
	if glint > 0.45:
		var dir := Vector2.from_angle(aim_ang)
		ci.draw_line(eye_pos + dir * 6.0, eye_pos + dir * (44.0 + 32.0 * glint), Color(0.45, 1.0, 0.92, (glint - 0.45) * 1.15), 2.0, true)
	ci.draw_set_transform_matrix(base_xf)

static func draw_muzzle_smoke(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, dir_ang: float, t: float, phase: float, firing := 0.0, scale := 1.0):
	_ensure_loaded()
	# 待机细缕膛口热烟 + 周期微火；开火时爆发炽亮膛口火光
	draw_steam_vent(ci, base_xf, pos, -PI * 0.48 + 0.2 * sin(t + phase), t, phase, 0.62 + firing * 0.9, scale * 0.74)
	var glow_v := clampf(0.28 + 0.24 * sin(t * 5.0 + phase * 4.0) + firing * 0.95, 0.0, 1.0)
	_draw_glow(ci, base_xf, pos, (22.0 + 36.0 * firing) * scale, Color(1.0, 0.56, 0.16, glow_v * 0.55))
	if firing > 0.12:
		draw_clank_spark(ci, base_xf, pos + Vector2.from_angle(dir_ang) * (10.0 * scale), firing, dir_ang, scale * 1.15)
	ci.draw_set_transform_matrix(base_xf)

static func draw_hover_aura(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, bulk_sc: float, t: float):
	_ensure_loaded()
	for i in 2:
		var age := fposmod(t * 0.52 + float(i) * 0.5, 1.0)
		var off := Vector2(sin(age * 5.0 + float(i) * 3.1) * 34.0 * bulk_sc, -age * 68.0)
		var a := sin(age * PI) * 0.62
		var sz := (42.0 + age * 28.0) * bulk_sc
		if _vfx_tex != null:
			_blit_vfx(ci, base_xf, "sacred_mote", pos + off, age * 0.4, sz, sz, Vector2(0.5, 0.5), Color(0.76, 0.98, 0.94, a))
	ci.draw_set_transform_matrix(base_xf)
	for k in 5:
		var age := fposmod(t * 0.72 + float(k) * 0.2, 1.0)
		var p := pos + Vector2((float(k) - 2.0) * 26.0 * bulk_sc + sin(age * 6.0 + float(k)) * 10.0, -age * 84.0)
		var a := sin(age * PI) * 0.85
		ci.draw_circle(p, 2.4 * bulk_sc, Color(0.68, 0.98, 0.92, a))
	ci.draw_set_transform_matrix(base_xf)

# ==============================================================================
# 3. 通用部位环境特效绘制函数（全员原生透明厚涂贴图 + 精致手绘辅助层）
# ==============================================================================

static func draw_steam_vent(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, dir_ang: float, t: float, phase: float, intensity := 1.0, scale := 1.0):
	_ensure_loaded()
	var dir := Vector2.from_angle(dir_ang)
	var perp := Vector2(-dir.y, dir.x)
	# 周期性高压喷射脉冲（每 2.4s 爆发 0.9s，期间可见清晰喷射锥）
	var burst_u := fposmod(t + phase * 2.4, 2.4)
	var jet_pow := 0.0
	if burst_u < 0.95:
		jet_pow = sin((burst_u / 0.95) * PI)
	var str_v := clampf(intensity, 0.2, 2.2)

	if _vfx_tex != null and jet_pow > 0.05:
		var jw := (84.0 + 46.0 * jet_pow) * scale
		Brush.fragment(ci,"steam",pos+dir*jw*0.36,dir_ang+PI*0.5,jw*0.85,Color(1,0.97,0.91,minf(0.76,jet_pow*str_v*0.78)),base_xf)

	# 3 团错峰上升扩散淡出的翻涌蒸汽烟团
	for i in 3:
		var age := fposmod(t * 0.72 + phase + float(i) * 0.333, 1.0)
		var drift := dir * ((14.0 + age * 76.0) * scale) + Vector2(0.0, -age * 28.0 * scale) + perp * (sin(age * 5.0 + float(i) * 2.1 + phase * 6.0) * 14.0 * scale)
		var fade := sin(age * PI) * (1.0 - age * 0.28)
		var a := clampf(fade * (0.58 + 0.34 * jet_pow) * str_v, 0.0, 0.88)
		if a <= 0.02:
			continue
		var sz := (36.0 + age * 58.0) * scale
		if _vfx_tex != null:
			Brush.fragment(ci,"smoke",pos+drift,dir_ang*0.15+age*0.48,sz*0.8,Color(1,0.98,0.94,a*0.65),base_xf)
		else:
			ci.draw_set_transform_matrix(base_xf)
			ci.draw_circle(pos + drift, sz * 0.34, Color(0.86, 0.84, 0.80, a * 0.7))
	ci.draw_set_transform_matrix(base_xf)

static func draw_arc_burst(ci: CanvasItem, pos: Vector2, col: Color, alpha: float, scale := 1.0, rot := 0.0):
	_ensure_loaded()
	var a := clampf(alpha, 0.0, 1.0)
	if a <= 0.03 or _vfx_tex == null:
		return
	var tint := Color(col.lerp(Color.WHITE, 0.42), a)
	var sz := 66.0 * scale
	_blit_vfx(ci, Transform2D.IDENTITY, "arc_spark", pos, rot, sz, sz, Vector2(0.5, 0.5), tint)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_electric_arcs(ci: CanvasItem, base_xf: Transform2D, p0: Vector2, p1: Vector2, t: float, phase: float, col := Color("6ef8ff"), intensity := 1.0, scale := 1.0, skill := false):
	_ensure_loaded()
	var span := p1 - p0
	var dist := maxf(18.0, span.length())
	var live := skill or dist > 150.0
	var str_v := clampf(intensity, 0.0, 2.5)
	var u := fposmod(t + phase * 1.45, 1.45)
	var surge := 1.0 if live or u < 0.78 else (0.52 if str_v > 1.05 else 0.0)
	var flicker := 0.55 + 0.45 * sin(t * 48.0 + phase * 19.0)
	var vis := clampf(surge * str_v * (0.72 + 0.28 * flicker if live else flicker), 0.0, 1.0)
	if vis <= 0.05 or span.length_squared() < 4.0:
		return
	var dir := span / dist
	var perp := dir.orthogonal()
	# 2 的幂次段数做中点位移，18Hz 跳变呈现利落的高压折角而非平直折线
	var segs := 16 if live else 8
	var tick := floorf(t * 18.0 + phase * 9.0)
	var amp := minf(20.0, dist * 0.16) * scale
	var disp := PackedFloat32Array()
	disp.resize(segs + 1)
	disp[0] = 0.0
	disp[segs] = 0.0
	var stride := segs
	var s_amp := amp
	var oct := 0
	while stride >= 2:
		var half := stride >> 1
		for i in range(half, segs, stride):
			var r := _hash1(tick * 17.3 + float(i) * 6.7 + phase * 11.1 + float(oct) * 41.0) * 2.0 - 1.0
			disp[i] = (disp[i - half] + disp[i + half]) * 0.5 + signf(r) * pow(absf(r), 0.74) * s_amp
		stride = half
		s_amp *= 0.55
		oct += 1
	var pts := PackedVector2Array()
	pts.resize(segs + 1)
	var hw := PackedFloat32Array()
	hw.resize(segs + 1)
	var base_w := (3.1 if live else 2.2) * scale
	for i in segs + 1:
		var f := float(i) / float(segs)
		var env := pow(maxf(0.0, sin(f * PI)), 0.55)
		pts[i] = p0.lerp(p1, f) + perp * (disp[i] * env)
		hw[i] = base_w * (0.38 + 0.62 * env) * (0.78 + 0.36 * _hash1(float(i) * 4.3 + tick))
	var edge := Brush.dark_edge_for(col)
	var core := Brush.core_for(col)
	if live:
		_draw_glow(ci, base_xf, p0.lerp(p1, 0.5), minf(68.0, dist * 0.32) * scale, Color(col.r, col.g, col.b, vis * 0.24))
		if _vfx_tex != null and vis > 0.52:
			_blit_vfx(ci, base_xf, "arc_bolt", p0.lerp(p1, 0.5), dir.angle(), minf(dist * 0.82, 160.0) * scale, 48.0 * scale, Vector2(0.5, 0.5), Color(col.lerp(Color.WHITE, 0.3), vis * 0.32))
	ci.draw_set_transform_matrix(base_xf)
	var w_buf := PackedFloat32Array()
	w_buf.resize(segs + 1)
	for i in segs + 1:
		w_buf[i] = hw[i] * 2.1
	Brush.tapered_strip(ci, pts, w_buf, Color(col.r, col.g, col.b, vis * 0.24))
	for i in segs + 1:
		w_buf[i] = hw[i] * 1.45
	Brush.tapered_strip(ci, pts, w_buf, Color(edge.r, edge.g, edge.b, vis * 0.72))
	Brush.tapered_strip(ci, pts, hw, Color(col.r, col.g, col.b, vis * 0.96))
	for i in segs + 1:
		w_buf[i] = maxf(0.65, hw[i] * 0.46)
	Brush.tapered_strip(ci, pts, w_buf, Color(core.r, core.g, core.b, vis))
	# 高压收锋分叉
	if live:
		for idx in [5, 11]:
			var root: Vector2 = pts[idx]
			var b_side := 1.0 if int(idx + int(tick)) % 2 == 0 else -1.0
			var b_dir := (dir * 0.65 + perp * b_side * 0.76).normalized()
			var b_len := minf(44.0, dist * 0.20) * scale
			var b_mid := root + b_dir * (b_len * 0.52) + perp * (b_side * 7.0 * scale)
			var b_tip := root + b_dir * b_len
			var b_pts := PackedVector2Array([root, b_mid, b_tip])
			var b_hw := PackedFloat32Array([base_w * 0.62, base_w * 0.34, 0.4])
			Brush.tapered_strip(ci, b_pts, b_hw, Color(col.r, col.g, col.b, vis * 0.80))
			b_hw = PackedFloat32Array([base_w * 0.28, base_w * 0.16, 0.25])
			Brush.tapered_strip(ci, b_pts, b_hw, Color(core.r, core.g, core.b, vis * 0.92))
			_draw_glow(ci, base_xf, root, 26.0 * scale, Color(col.r, col.g, col.b, vis * 0.22))
	ci.draw_set_transform_matrix(base_xf)

static func draw_drill_rev(ci: CanvasItem, base_xf: Transform2D, origin: Vector2, axis_ang: float, length: float, rev: float, t: float, phase: float, scale := 1.0, hot := false):
	_ensure_loaded()
	if rev <= 0.04:
		return
	var r := clampf(rev, 0.0, 1.0)
	var dir := Vector2.from_angle(axis_ang)
	var flip_y := -1.0 if int(floor(t * 28.0 + phase * 7.0)) % 2 == 0 else 1.0
	var tint := Color(1.0, 0.62, 0.25, r * 0.92) if hot else Color(1.0, 0.88, 0.62, r * 0.86)
	var tip := origin + dir * (length * 0.86)
	_draw_glow(ci, base_xf, tip, 46.0 * scale * r, Color(1.0, 0.56, 0.14, r * (0.48 if hot else 0.32)))

	if _claw_tex != null:
		var hx_w := length * (0.92 + 0.08 * sin(t * 42.0))
		var hx_h := length * 0.52 * flip_y
		_blit_claw(ci, base_xf, "drill_helix", origin + dir * (length * 0.12), axis_ang, Vector2(hx_w / CLAW_RECTS.drill_helix.size.x, hx_h / CLAW_RECTS.drill_helix.size.y), Vector2(0.16, 0.50), tint)
	if _vfx_tex != null:
		var sp_w := length * (0.98 + 0.10 * cos(t * 36.0))
		var sp_h := length * 0.58 * (-flip_y)
		_blit_vfx(ci, base_xf, "drill_spin", origin + dir * (length * 0.10), axis_ang, sp_w, sp_h, Vector2(0.18, 0.50), Color(1.0, 0.92, 0.78, r * 0.84))
		# 钻尖向后飞溅炽热摩擦火星
		var burst_a := r * (0.65 + 0.35 * sin(t * 32.0 + phase * 5.0))
		_blit_vfx(ci, base_xf, "spark_burst", tip, axis_ang + PI + 0.28 * sin(t * 20.0), 86.0 * scale, 78.0 * scale, Vector2(0.22, 0.50), Color(1.0, 0.84, 0.52, burst_a))
	ci.draw_set_transform_matrix(base_xf)

static func draw_clank_spark(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, flash: float, dir_ang := 0.0, scale := 1.0):
	_ensure_loaded()
	if flash <= 0.03:
		return
	var f := clampf(flash, 0.0, 1.0)
	_draw_glow(ci, base_xf, pos, (38.0 + 26.0 * f) * scale, Color(1.0, 0.76, 0.28, f * 0.62))
	if _vfx_tex != null:
		var sz := (74.0 + 46.0 * f) * scale
		_blit_vfx(ci, base_xf, "spark_burst", pos, dir_ang, sz, sz * 0.92, Vector2(0.24, 0.50), Color(1.0, 0.92, 0.70, f))
		var core := (44.0 + 24.0 * f) * scale
		_blit_vfx(ci, base_xf, "arc_spark", pos, dir_ang * 0.5 + f * 0.8, core, core, Vector2(0.5, 0.5), Color(1.0, 0.92, 0.62, f * 0.9))
	else:
		ci.draw_set_transform_matrix(base_xf)
		ci.draw_circle(pos, 10.0 * f * scale, Color(1.0, 0.92, 0.55, f))
	ci.draw_set_transform_matrix(base_xf)

static func draw_embers(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, t: float, phase: float, intensity := 1.0, scale := 1.0):
	_ensure_loaded()
	var str_v := clampf(intensity, 0.2, 2.2)
	var pulse := 0.55 + 0.45 * sin(t * 5.2 + phase * 7.0)
	_draw_glow(ci, base_xf, pos, 34.0 * scale, Color(1.0, 0.45, 0.10, 0.28 * pulse * str_v))
	if _vfx_tex != null:
		var age0 := fposmod(t * 0.95 + phase, 1.0)
		var burst_a := sin(age0 * PI) * 0.78 * str_v
		_blit_vfx(ci, base_xf, "spark_burst", pos + Vector2(sin(age0 * 6.0) * 8.0 * scale, -age0 * 32.0 * scale), -PI * 0.5 + 0.25 * sin(t * 3.0 + phase), 56.0 * scale, 52.0 * scale, Vector2(0.30, 0.50), Color(1.0, 0.78, 0.42, clampf(burst_a, 0.0, 0.9)))
	ci.draw_set_transform_matrix(base_xf)
	for i in 5:
		var age := fposmod(t * 0.85 + phase + float(i) * 0.21, 1.0)
		var off := Vector2(sin(age * 7.5 + float(i) * 2.4 + phase * 5.0) * 18.0 * scale, -age * 62.0 * scale)
		var a := clampf(sin(age * PI) * 0.95 * str_v, 0.0, 1.0)
		var r := (3.2 - age * 1.6) * scale
		ci.draw_circle(pos + off, r + 1.1, Color(INK.r, INK.g, INK.b, a * 0.65))
		ci.draw_circle(pos + off, r, Color(1.0, 0.64 + 0.3 * (1.0 - age), 0.18, a))
	ci.draw_set_transform_matrix(base_xf)

static func draw_frost_mist(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, t: float, phase: float, intensity := 1.0, scale := 1.0):
	_ensure_loaded()
	var str_v := clampf(intensity, 0.2, 2.2)
	_draw_glow(ci, base_xf, pos, 40.0 * scale, Color(0.55, 0.88, 1.0, 0.24 * str_v))
	for i in 3:
		var age := fposmod(t * 0.55 + phase + float(i) * 0.333, 1.0)
		# 寒雾向下沉降并微幅左右摇摆
		var off := Vector2(sin(age * 4.5 + float(i) * 2.1 + phase * 4.0) * 18.0 * scale, age * 46.0 * scale - 10.0 * scale)
		var a := clampf(sin(age * PI) * 0.78 * str_v, 0.0, 0.86)
		var sz := (42.0 + age * 42.0) * scale
		if _vfx_tex != null:
			Brush.fragment(ci,"steam",pos+off,0.26*sin(age*4.0+i),sz*0.75,Color(0.7,0.9,1.0,a*0.65),base_xf)
	ci.draw_set_transform_matrix(base_xf)
	for k in 4:
		var age := fposmod(t * 0.7 + phase + float(k) * 0.25, 1.0)
		var p := pos + Vector2(cos(float(k) * 2.0 + t * 1.8) * 24.0 * scale, age * 42.0 * scale - 8.0 * scale)
		var a := clampf(sin(age * PI) * 0.9 * str_v, 0.0, 1.0)
		ci.draw_circle(p, 2.4 * scale, Color(0.86, 0.97, 1.0, a))
	ci.draw_set_transform_matrix(base_xf)

static func draw_spores(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, t: float, phase: float, col := Color("76f5a4"), intensity := 1.0, scale := 1.0, mild_gore := false):
	_ensure_loaded()
	var str_v := clampf(intensity, 0.2, 2.2)
	var use_col := Color("8be6c8") if mild_gore else col
	_draw_glow(ci, base_xf, pos, 38.0 * scale, Color(use_col.r, use_col.g, use_col.b, 0.22 * str_v))
	for i in 2:
		var age := fposmod(t * 0.52 + phase + float(i) * 0.5, 1.0)
		var off := Vector2(sin(age * 5.0 + float(i) * 3.0 + phase * 4.0) * 18.0 * scale, -age * 52.0 * scale)
		var a := clampf(sin(age * PI) * 0.80 * str_v, 0.0, 0.88)
		var sz := (46.0 + age * 44.0) * scale
		if _vfx_tex != null:
			Brush.fragment(ci,"spores",pos+off,0.25*sin(t*1.5+i),sz*0.62,Color(1,1,1,a),base_xf)
	ci.draw_set_transform_matrix(base_xf)
	for k in 5:
		var age := fposmod(t * 0.68 + phase + float(k) * 0.19, 1.0)
		var p := pos + Vector2(sin(age * 6.0 + float(k) * 2.2 + phase * 3.0) * 24.0 * scale, -age * 58.0 * scale)
		var a := clampf(sin(age * PI) * 0.92 * str_v, 0.0, 1.0)
		var r := (2.8 + float(k % 2) * 1.1) * scale
		ci.draw_circle(p, r + 1.0, Color(INK.r, INK.g, INK.b, a * 0.6))
		ci.draw_circle(p, r, Color(use_col.r, use_col.g, use_col.b, a))
	ci.draw_set_transform_matrix(base_xf)

static func draw_sacred_motes(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, t: float, phase: float, intensity := 1.0, scale := 1.0):
	_ensure_loaded()
	var str_v := clampf(intensity, 0.2, 2.2)
	var pulse := 0.65 + 0.35 * sin(t * 3.4 + phase * 5.0)
	_draw_glow(ci, base_xf, pos, 44.0 * scale, Color(1.0, 0.85, 0.42, 0.26 * pulse * str_v))
	if _vfx_tex != null:
		for i in 2:
			var age := fposmod(t * 0.48 + phase + float(i) * 0.5, 1.0)
			var off := Vector2(cos(age * 4.2 + float(i) * 2.8) * 16.0 * scale, -age * 48.0 * scale)
			var a := clampf(sin(age * PI) * 0.85 * str_v, 0.0, 0.92)
			var sz := (48.0 + age * 30.0) * scale
			_blit_vfx(ci, base_xf, "sacred_mote", pos + off, age * 0.45 * (1.0 if i == 0 else -1.0), sz, sz, Vector2(0.5, 0.5), Color(1.0, 0.94, 0.74, a))
	ci.draw_set_transform_matrix(base_xf)
	for k in 4:
		var age := fposmod(t * 0.62 + phase + float(k) * 0.25, 1.0)
		var p := pos + Vector2(sin(age * 5.0 + float(k) * 1.9) * 24.0 * scale, -age * 54.0 * scale)
		var a := clampf(sin(age * PI) * 0.95 * str_v, 0.0, 1.0)
		var r := 3.2 * scale
		ci.draw_line(p - Vector2(r * 2.0, 0), p + Vector2(r * 2.0, 0), Color(1.0, 0.95, 0.72, a), 1.6 * scale, true)
		ci.draw_line(p - Vector2(0, r * 2.0), p + Vector2(0, r * 2.0), Color(1.0, 0.95, 0.72, a), 1.6 * scale, true)
	ci.draw_set_transform_matrix(base_xf)

static func draw_broken_stump_fx(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, t: float, phase: float, is_mech := true, scale := 1.0):
	if is_mech:
		# 机械断口：细缕白烟 + 间歇短路火星与短电弧
		draw_steam_vent(ci, base_xf, pos, -PI * 0.5 + 0.18 * sin(t + phase), t, phase, 0.55, scale * 0.72)
		var u := fposmod(t + phase * 1.9, 1.9)
		if u < 0.36:
			var f := sin((u / 0.36) * PI)
			draw_clank_spark(ci, base_xf, pos + Vector2(4.0 * scale, -4.0 * scale), f * 0.85, -0.8 + 0.6 * sin(t * 21.0), scale * 0.68)
			draw_electric_arcs(ci, base_xf, pos + Vector2(-14.0 * scale, -6.0 * scale), pos + Vector2(18.0 * scale, -22.0 * scale), t, phase + 0.2, Color("76f7ff"), 0.85, scale * 0.65)
	else:
		# 生物断口：渗出微雾/孢点
		draw_spores(ci, base_xf, pos, t, phase, Color("d96a78"), 0.72, scale * 0.72, false)
	ci.draw_set_transform_matrix(base_xf)

# ==============================================================================
# 3.5 BOSS 首领级法阵/波纹/沸血雾与精英词条威压光环
# ==============================================================================

static func draw_boss_seal(ci: CanvasItem, base_xf: Transform2D, key: String, pos: Vector2, radius: float, rot: float, tint := Color.WHITE, aspect_y := 1.0):
	_ensure_loaded()
	if _boss_tex == null or not BOSS_VFX_RECTS.has(key) or tint.a <= 0.01 or radius <= 1.0:
		return
	var r: Rect2 = BOSS_VFX_RECTS[key]
	var d := radius * 2.0
	var sx := d / maxf(1.0, r.size.x)
	var sy := (d * aspect_y) / maxf(1.0, r.size.y)
	# 若带压扁椭圆（如脚底威压阵），先压扁再内部旋转以保持透视一致
	if absf(aspect_y - 1.0) > 0.01:
		var xf := base_xf * Transform2D(0.0, Vector2(1.0, aspect_y), 0.0, pos) * Transform2D(rot, Vector2(sx, sx), 0.0, Vector2.ZERO)
		ci.draw_set_transform_matrix(xf)
		ci.draw_texture_rect_region(_boss_tex, Rect2(-r.size * 0.5, r.size), r, tint)
	else:
		ci.draw_set_transform_matrix(base_xf * Transform2D(rot, Vector2(sx, sy), 0.0, pos))
		ci.draw_texture_rect_region(_boss_tex, Rect2(-r.size * 0.5, r.size), r, tint)
	ci.draw_set_transform_matrix(base_xf)

static func draw_boss_pulse_wave(ci: CanvasItem, base_xf: Transform2D, key: String, pos: Vector2, max_radius: float, t: float, phase: float, period := 2.4, tint := Color.WHITE):
	_ensure_loaded()
	if _boss_tex == null or not BOSS_VFX_RECTS.has(key):
		return
	var p := maxf(0.8, period)
	for i in 2:
		var age := fposmod(t / p + phase + float(i) * 0.5, 1.0)
		var rad := max_radius * (0.42 + 0.68 * age)
		var a := sin(age * PI) * (1.0 - age * 0.25) * tint.a
		if a <= 0.015:
			continue
		draw_boss_seal(ci, base_xf, key, pos, rad, age * 0.45 * (1.0 if i == 0 else -1.0), Color(tint.r, tint.g, tint.b, a), 1.0)
	ci.draw_set_transform_matrix(base_xf)

static func draw_blood_mist(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, t: float, phase: float, intensity := 1.0, scale := 1.0, col := Color("ff5c6e")):
	_ensure_loaded()
	var str_v := clampf(intensity, 0.2, 2.5)
	var use_col := Color("7ce6c2") if mild_gore else col
	_draw_glow(ci, base_xf, pos, 44.0 * scale, Color(use_col.r, use_col.g * (0.85 if mild_gore else 0.45), use_col.b * (0.85 if mild_gore else 0.45), 0.28 * str_v))
	for i in 3:
		var age := fposmod(t * 0.65 + phase + float(i) * 0.333, 1.0)
		var off := Vector2(sin(age * 4.8 + float(i) * 2.2 + phase * 5.0) * 18.0 * scale, -age * 62.0 * scale)
		var a := clampf(sin(age * PI) * 0.84 * str_v, 0.0, 0.92)
		var sz := (46.0 + age * 52.0) * scale
		Brush.fragment(ci,"spores" if mild_gore else "drops",pos+off,age*0.42-0.64,sz*0.65,Color(1,1,1,a),base_xf)
	ci.draw_set_transform_matrix(base_xf)
	for k in 4:
		var age := fposmod(t * 0.85 + phase + float(k) * 0.25, 1.0)
		var p := pos + Vector2(cos(age * 6.0 + float(k) * 2.0) * 22.0 * scale, -age * 68.0 * scale)
		var a := clampf(sin(age * PI) * 0.95 * str_v, 0.0, 1.0)
		var pcol := Color(0.58, 0.96, 0.84, a) if mild_gore else Color(1.0, 0.46, 0.32, a)
		ci.draw_circle(p, (2.6 - age * 1.1) * scale, pcol)
	ci.draw_set_transform_matrix(base_xf)

static func draw_endless_abyss_veil(ci: CanvasItem, base_xf: Transform2D, pos: Vector2, sc: float, t: float, phase: float):
	_ensure_loaded()
	var foot := pos + Vector2(0.0, 96.0 * sc)
	draw_boss_seal(ci, base_xf, "boss_abyss_vortex", foot, 92.0 * sc, t * 0.38 + phase * 3.0, Color(0.78, 0.58, 1.0, 0.44), 0.22)
	var u := fposmod(t + phase * 2.2, 2.2)
	if u < 0.55:
		draw_electric_arcs(ci, base_xf, pos + Vector2(-42.0 * sc, -26.0 * sc), pos + Vector2(44.0 * sc, 18.0 * sc), t, phase, Color("c48aff"), 0.82, sc * 0.78)
	ci.draw_set_transform_matrix(base_xf)

static func draw_boss_lunge_strike(ci: CanvasItem, src: Vector2, dst: Vector2, lunge: float, col: Color, style: String, t: float):
	if lunge <= 0.02:
		return
	var p := clampf(lunge, 0.0, 1.0)
	var span := dst - src
	var ang := span.angle()
	var mid := src.lerp(dst, 0.52)
	# 1. 高能主电弧/能量轨迹（彻底替代旧版纯色 ln() 直线）
	draw_electric_arcs(ci, Transform2D.IDENTITY, src, dst, t, 0.12, col, 1.35 * p, 1.35)
	if style == "abyss" or style == "spire":
		draw_electric_arcs(ci, Transform2D.IDENTITY, src + Vector2(0, -18), dst + Vector2(0, 14), t, 0.54, Color("e6c8ff") if style == "abyss" else Color("9cf8f0"), 1.05 * p, 1.1)
	# 2. 沿轴向的厚涂流光冲击与命中迸火
	_draw_glow(ci, Transform2D.IDENTITY, mid, 64.0 * p, Color(col.r, col.g, col.b, 0.34 * p))
	draw_clank_spark(ci, Transform2D.IDENTITY, dst, p, ang + PI, 0.72)
	if style == "bell":
		draw_boss_seal(ci, Transform2D.IDENTITY, "boss_bell_wave", dst, 48.0 + (1.0 - p) * 52.0, t * 1.4, Color(col.r, col.g, col.b, p * 0.72))
	elif style == "fire":
		draw_boss_seal(ci, Transform2D.IDENTITY, "boss_aura_fire", dst, 48.0 + (1.0 - p) * 52.0, -t * 1.6, Color(col.r, col.g, col.b, p * 0.70))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_elite_trait_aura(ci: CanvasItem, base_xf: Transform2D, traits: Dictionary, pos: Vector2, t: float, broken: bool, scale := 1.0):
	if traits.is_empty():
		return
	if traits.has("tr_thorns_shell") and not broken:
		var sp := snap_pulse(t, 2.8, 0.22, false)
		if float(sp.clank) > 0.05:
			draw_clank_spark(ci, base_xf, pos + Vector2(12.0 * scale, -14.0 * scale), float(sp.clank) * 0.78, -0.5, scale * 0.72)
	if traits.has("tr_limb_regen") and broken:
		draw_blood_mist(ci, base_xf, pos, t, 0.35, 0.92, scale * 0.85, Color("ff5c72"))
	if traits.has("tr_link_shield") and not broken:
		draw_boss_pulse_wave(ci, base_xf, "boss_bell_wave", pos, 54.0 * scale, t, 0.15, 2.8, Color(0.52, 0.96, 0.92, 0.52))
	if (traits.has("tr_ward_crush") or traits.has("tr_fast_windup")) and not broken:
		draw_electric_arcs(ci, base_xf, pos + Vector2(-28.0 * scale, -10.0 * scale), pos + Vector2(28.0 * scale, -22.0 * scale), t, 0.41, Color("ff7854"), 0.85, scale * 0.76)
	ci.draw_set_transform_matrix(base_xf)

# ==============================================================================
# 4. 玩家 72 件器官统一常驻特效分发（覆盖全部 0..71，控制偏移防 SubViewport 裁边）
# ==============================================================================

static func draw_player_organ_ambient(ci: CanvasItem, base_xf: Transform2D, slot: int, id: int, anchor: Vector2, axis_ang: float, t: float, intensity := 1.0, mild_gore := false):
	if id < 0:
		return
	var ph := fposmod(float(id) * 0.173 + float(slot) * 0.29, 1.0)
	var sc := 0.86 if slot in [3, 5] else 1.0

	# 1) 精确 ID 专属分组（优先级最高）
	if id in [4, 61, 8, 37, 71, 11, 47, 65]:
		if id == 61:
			draw_steam_vent(ci, base_xf, anchor + Vector2(-8, -28), -PI * 0.55, t, ph, intensity * 1.15, sc * 1.08)
			draw_embers(ci, base_xf, anchor + Vector2(-4, -22), t, ph + 0.2, intensity * 0.9, sc * 0.85)
		elif id in [8, 37, 71, 65]:
			draw_steam_vent(ci, base_xf, anchor, -PI * 0.75 if id != 65 else PI * 0.85, t, ph, intensity * 0.78, sc * 0.76)
			if id == 65:
				draw_embers(ci, base_xf, anchor + Vector2(-12, 8), t, ph + 0.3, intensity * 0.72, sc * 0.68)
		else:
			draw_steam_vent(ci, base_xf, anchor, axis_ang - 0.6, t, ph, intensity * 0.95, sc * 0.92)
			draw_embers(ci, base_xf, anchor, t, ph + 0.25, intensity * 0.75, sc * 0.75)
		return

	if id in [15, 19, 63, 40, 33, 62]:
		var dir := Vector2.from_angle(axis_ang)
		var p0 := anchor - dir * (24.0 * sc)
		var p1 := anchor + dir * (52.0 * sc)
		if slot in [3, 4]:
			p0 = anchor + Vector2(-34.0 * sc, -12.0 * sc)
			p1 = anchor + Vector2(36.0 * sc, -24.0 * sc)
		draw_electric_arcs(ci, base_xf, p0, p1, t, ph, Color("6ef8ff"), intensity * 1.05, sc * 0.95)
		return

	if id in [0, 10, 39, 2]:
		var rp := rev_pulse(t, 2.8, ph)
		if float(rp.rev) > 0.05:
			draw_clank_spark(ci, base_xf, anchor + Vector2.from_angle(axis_ang) * 28.0, float(rp.rev) * 0.75, axis_ang, sc * 0.78)
		return

	if id in [7, 23, 16, 31, 53, 66]:
		draw_embers(ci, base_xf, anchor, t, ph, intensity * 1.05, sc * 0.95)
		if id in [7, 16, 31]:
			draw_steam_vent(ci, base_xf, anchor + Vector2(0, -14), -PI * 0.6, t, ph + 0.4, intensity * 0.65, sc * 0.74)
		return

	if id in [13, 30, 26, 68]:
		draw_frost_mist(ci, base_xf, anchor, t, ph, intensity * 1.05, sc * 0.96)
		return

	if id in [1, 14, 24, 25, 41, 48, 55, 5, 50]:
		var scol := Color("ff5c72") if id in [1, 5, 50] else Color("76f5a4")
		draw_spores(ci, base_xf, anchor, t, ph, scol, intensity * 0.96, sc * 0.92, mild_gore)
		return

	if id in [17, 21, 27, 35, 42, 69, 12, 56, 70]:
		draw_sacred_motes(ci, base_xf, anchor, t, ph, intensity * 1.02, sc * 0.95)
		return

	# 2) 按 organ_registry.gd 标签/种族自动补齐其余所有器官（确保 72 件零遗漏）
	var def: Dictionary = OrganRegistry.DEFINITIONS.get(id, {})
	if def.is_empty():
		return
	var tags: Array = def.get("tags", [])
	var race := str(def.get("race", ""))
	if "arc" in tags or "stasis" in tags:
		draw_electric_arcs(ci, base_xf, anchor + Vector2(-24, -10), anchor + Vector2(28, -22), t, ph, Color("6ef8ff"), intensity * 0.85, sc * 0.82)
	elif "frost" in tags:
		draw_frost_mist(ci, base_xf, anchor, t, ph, intensity * 0.9, sc * 0.85)
	elif "fire" in tags or "burn" in tags:
		draw_embers(ci, base_xf, anchor, t, ph, intensity * 0.9, sc * 0.85)
	elif "sacred" in tags or race == "sacred" or race == "relic":
		draw_sacred_motes(ci, base_xf, anchor, t, ph, intensity * 0.88, sc * 0.85)
	elif "blight" in tags or "bleed" in tags or race in ["fungi", "insect", "abyss"]:
		var c := Color("ff6c7c") if "bleed" in tags else Color("76f5a4")
		draw_spores(ci, base_xf, anchor, t, ph, c, intensity * 0.82, sc * 0.82, mild_gore)
	elif "mech" in tags or race == "mech":
		draw_steam_vent(ci, base_xf, anchor, -PI * 0.65, t, ph, intensity * 0.72, sc * 0.76)
	else:
		draw_embers(ci, base_xf, anchor, t, ph, intensity * 0.65, sc * 0.72)

static func branch8_visual_profile(id: int, code: String) -> Dictionary:
	var def: Dictionary = OrganRegistry.DEFINITIONS.get(id, {})
	var side := "left"
	if code == "ult_siphon":
		side = "right"
	elif code == "ult_overdrive":
		side = "left"
	else:
		var opts: Array = def.get("branch8", [])
		if opts.size() >= 2 and str(opts[1][0]) == code:
			side = "right"
	var elem := ""
	var low := code.to_lower()
	if "cryo" in low or "frost" in low or "rail_sleet" in low or "rail_glide" in low or low.begins_with("fin_") or low.begins_with("reactor_") or "gill_breath" in low:
		elem = "frost"
	elif "arc" in low or "jelly" in low or "medusa" in low or low.begins_with("ear_") or "scream_mute" in low or low.begins_with("eye_") or "hook_drag" in low or "sucker_bind" in low or "prism_long" in low or "wing_capacitor" in low or low.begins_with("throat_"):
		elem = "arc"
	elif "blight" in low or "pus" in low or "lung" in low or "carrion" in low or "gill_p" in low or low.begins_with("pipe_") or low.begins_with("pupil_") or "frog_apex" in low or "spider_net" in low:
		elem = "blight"
	elif "holy" in low or "halo" in low or "aurum" in low or "china" in low or "crown" in low or "kneel" in low or "nail" in low or "incubator" in low or "ult_siphon" in low or low.begins_with("flow_") or "mirror_veil" in low or low.begins_with("lens_") or "stitch_vital" in low:
		elem = "sacred"
	elif "burn" in low or "slag" in low or "ember" in low or low.begins_with("iron_") or "boiler" in low or "drill" in low or "pod_" in low or "mortar_rain" in low or "hive" in low or "piston_seismic" in low or "ult_overdrive" in low or "mirror_ray" in low:
		elem = "fire"
	elif "pain" in low or "hood" in low or "spine" in low or low.begins_with("leap_") or "scream_rift" in low:
		elem = "abyss"
	elif "saw" in low or "sickle" in low or "blood" in low or "brood" in low or "tentacle" in low or "maw" in low or "wing_" in low or "jaw_" in low or "cocoon" in low or low.begins_with("gun_") or low.begins_with("rib_") or "spider_brood" in low or "stitch_thorn" in low or "wheel_saw" in low or "cord_twin" in low or "graft_" in low or "gill_flood" in low or "needle_" in low or "frog_predator" in low or "sucker_drain" in low:
		elem = "blood"
	if elem == "":
		var tags: Array = def.get("tags", [])
		var race: String = str(def.get("race", ""))
		if "frost" in tags: elem = "frost"
		elif "arc" in tags or "stasis" in tags: elem = "arc"
		elif "blight" in tags or race == "fungi": elem = "blight"
		elif "sacred" in tags or "ichor" in tags or race in ["sacred", "relic"]: elem = "sacred"
		elif "burn" in tags or "fire" in tags: elem = "fire"
		elif "bleed" in tags or "brood" in tags or "reap" in tags or race in ["insect", "beast"]: elem = "blood"
		elif race in ["heretic", "abyss"]: elem = "abyss"
		else: elem = "steel"
	return {"side": side, "elem": elem}

static func draw_branch8_organ_crown(ci: CanvasItem, base_xf: Transform2D, slot: int, id: int, anchor: Vector2, code: String, t: float, mild_gore := false):
	if id < 0 or code == "":
		return
	_ensure_loaded()
	var prof: Dictionary = branch8_visual_profile(id, code)
	var side: String = str(prof.get("side", "left"))
	var elem: String = str(prof.get("elem", "steel"))
	var col: Color = Color("72e8d8") if elem=="blood" and mild_gore else Brush.PALETTE.get(elem,Brush.BRASS)
	var ph: float = float(slot) * 0.65 + float(id) * 0.13
	var pulse: float = 0.78 + 0.22 * sin(t * 3.8 + ph)
	var rad: float = (19.0 if slot in [3, 5] else 23.0) * (0.95 + 0.08 * pulse)
	if side == "left":
		# 进攻/爆发左项：紧凑旋转元素法阵 + 双环绕微星
		var skey := "boss_aura_fire" if elem == "fire" else ("boss_sacred_seal" if elem == "sacred" else ("boss_abyss_vortex" if elem in ["abyss", "blood"] else ("boss_eye_halo" if elem in ["arc", "frost"] else "boss_bell_wave")))
		_draw_glow(ci, base_xf, anchor, rad * 1.25, Color(col.r, col.g, col.b, 0.24 * pulse))
		draw_boss_seal(ci, base_xf, skey, anchor, rad, t * 1.35 + ph, Color(col.r, col.g, col.b, 0.36 * pulse), 1.0)
		ci.draw_set_transform_matrix(base_xf)
		for k in 2:
			var a: float = t * 2.8 + ph + float(k) * PI
			var mp: Vector2 = anchor + Vector2(cos(a), sin(a)) * (rad * 0.92)
			ci.draw_circle(mp, 3.2, Color(INK.r, INK.g, INK.b, 0.72))
			ci.draw_circle(mp, 2.0, Color(col.r * 0.4 + 0.6, col.g * 0.4 + 0.6, col.b * 0.4 + 0.6, 0.92))
	else:
		# 防守/循环右项：沉稳逆旋双环圣印 + 柔和上升微粒
		var rkey := "boss_sacred_seal" if elem in ["sacred", "fire", "steel"] else "boss_bell_wave"
		_draw_glow(ci, base_xf, anchor, rad * 1.15, Color(col.r, col.g, col.b, 0.20 * pulse))
		draw_boss_seal(ci, base_xf, rkey, anchor, rad * 0.92, -t * 0.75 + ph, Color(col.r, col.g, col.b, 0.32 * pulse), 1.0)
		var age: float = fposmod(t * 0.62 + ph * 0.2, 1.0)
		var mp2: Vector2 = anchor + Vector2(sin(age * 4.5 + ph) * 12.0, -age * 28.0)
		var ma: float = sin(age * PI) * 0.55
		if _vfx_tex != null:
			var mkey := "frost_mist" if elem == "frost" else ("spore_wisp" if elem == "blight" else "sacred_mote")
			_blit_vfx(ci, base_xf, mkey, mp2, age * 0.5, 28.0, 28.0, Vector2(0.5, 0.5), Color(col.r * 0.5 + 0.5, col.g * 0.5 + 0.5, col.b * 0.5 + 0.5, ma))
	ci.draw_set_transform_matrix(base_xf)
