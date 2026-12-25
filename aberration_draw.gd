extends RefCounted
# 2D 活体畸变、分段素体与 72 器官通用禁忌覆写渲染器（docs/18-2D活体畸变、分段素体与禁忌改造表现方案.md）
# 使用 gemini-nano-banana-3 原生透明通道 2K RGBA PNG（零白边），100% 兼容 diver.gd 520 单位坐标系与 gl_compatibility。

const RibbonDraw := preload("res://ribbon_draw.gd")

const PARTS_PATH := "res://art/culture/aberration_parts.png"
const FRAMES_PATH := "res://art/rig/mutant_frames.png"

# 2048x2048 原生透明 PNG 实测外接矩形
const PART_RECTS := {
	"crimson_eye_large": Rect2(46, 104, 589, 481),
	"crimson_eye_cluster": Rect2(753, 80, 547, 564),
	"crimson_eye_slit": Rect2(1401, 133, 614, 438),
	"maw_base": Rect2(45, 723, 592, 609),
	"maw_jaw_upper": Rect2(713, 803, 623, 356),
	"maw_jaw_lower": Rect2(1409, 879, 596, 388),
	"flesh_mass_melt": Rect2(68, 1432, 546, 570),
	"seam_flesh_collar": Rect2(715, 1411, 619, 597),
	"seam_chitin_collar": Rect2(1437, 1415, 540, 586),
}

const FRAME_RECTS := {
	"fetal_torso": Rect2(157, 49, 695, 977),
	"fetal_limb": Rect2(1269, 94, 533, 859),
	"chitin_torso": Rect2(152, 1022, 747, 965),
	"chitin_leg_seg": Rect2(1207, 1025, 690, 996),
}

# 2K 图集相对 1K 基准的缩放归一化系数（让所有外部缩放参数与贴图分辨率解耦）
const PART_RES_SCALE := 0.48

static var _parts_tex: Texture2D = null
static var _frames_tex: Texture2D = null
static var _loaded := false

static func _ensure_loaded():
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(PARTS_PATH):
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(PARTS_PATH)) == OK:
			img.fix_alpha_edges()
			img.generate_mipmaps()
			_parts_tex = ImageTexture.create_from_image(img)
	if FileAccess.file_exists(FRAMES_PATH):
		var fimg := Image.new()
		if fimg.load_png_from_buffer(FileAccess.get_file_as_bytes(FRAMES_PATH)) == OK:
			fimg.fix_alpha_edges()
			fimg.generate_mipmaps()
			_frames_tex = ImageTexture.create_from_image(fimg)

static func has_assets() -> bool:
	_ensure_loaded()
	return _parts_tex != null and _frames_tex != null

static func shader_params_for_tier(tier: int, pressure := -1.0) -> Dictionary:
	var t := clampi(tier, 0, 3)
	if t <= 0:
		return {"corruption": 0.0, "blur_flesh": 0.0, "pressure": 0.0 if pressure < 0.0 else pressure, "rim_ink": 0.45}
	elif t == 1:
		return {"corruption": 0.24, "blur_flesh": 0.10, "pressure": 0.30 if pressure < 0.0 else pressure, "rim_ink": 0.55}
	elif t == 2:
		return {"corruption": 0.52, "blur_flesh": 0.42, "pressure": 0.65 if pressure < 0.0 else pressure, "rim_ink": 0.60}
	return {"corruption": 0.78, "blur_flesh": 0.68, "pressure": 1.0 if pressure < 0.0 else pressure, "rim_ink": 0.65}

static func draw_seed_icon(canvas, seed_id: String, pos: Vector2, size: float, tint := Color.WHITE) -> bool:
	_ensure_loaded()
	if seed_id == "seed_fetal_coil" and _frames_tex != null:
		var r: Rect2 = FRAME_RECTS["fetal_torso"]
		var dim := r.size * (size / maxf(r.size.x, r.size.y))
		canvas.draw_texture_rect_region(_frames_tex, Rect2(pos - dim * 0.5, dim), r, tint)
		return true
	elif seed_id == "seed_ocular_node" and _parts_tex != null:
		var r: Rect2 = PART_RECTS["crimson_eye_cluster"]
		var dim := r.size * (size / maxf(r.size.x, r.size.y))
		canvas.draw_texture_rect_region(_parts_tex, Rect2(pos - dim * 0.5, dim), r, tint)
		return true
	elif seed_id == "seed_shoulder_maw" and _parts_tex != null:
		var rb: Rect2 = PART_RECTS["maw_base"]
		var dim_b := rb.size * (size / maxf(rb.size.x, rb.size.y))
		canvas.draw_texture_rect_region(_parts_tex, Rect2(pos - dim_b * 0.5, dim_b), rb, tint)
		var ru: Rect2 = PART_RECTS["maw_jaw_upper"]
		var dim_u := ru.size * (size * 0.86 / maxf(ru.size.x, ru.size.y))
		canvas.draw_texture_rect_region(_parts_tex, Rect2(pos + Vector2(0, -size * 0.20) - dim_u * 0.5, dim_u), ru, tint)
		var rl: Rect2 = PART_RECTS["maw_jaw_lower"]
		var dim_l := rl.size * (size * 0.84 / maxf(rl.size.x, rl.size.y))
		canvas.draw_texture_rect_region(_parts_tex, Rect2(pos + Vector2(0, size * 0.22) - dim_l * 0.5, dim_l), rl, tint)
		return true
	return false

static func _blit_part(canvas, base_xf: Transform2D, key: String, pos: Vector2, rot: float, sc: Vector2, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE):
	_ensure_loaded()
	if _parts_tex == null or not PART_RECTS.has(key):
		return
	var r: Rect2 = PART_RECTS[key]
	canvas.draw_set_transform_matrix(base_xf * Transform2D(rot, sc * PART_RES_SCALE, 0.0, pos))
	canvas.draw_texture_rect_region(_parts_tex, Rect2(-r.size * pivot_norm, r.size), r, tint)
	canvas.draw_set_transform_matrix(base_xf)

static func _blit_frame(canvas, base_xf: Transform2D, key: String, pos: Vector2, rot: float, sc: Vector2, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE):
	_ensure_loaded()
	if _frames_tex == null or not FRAME_RECTS.has(key):
		return
	var r: Rect2 = FRAME_RECTS[key]
	canvas.draw_set_transform_matrix(base_xf * Transform2D(rot, sc, 0.0, pos))
	canvas.draw_texture_rect_region(_frames_tex, Rect2(-r.size * pivot_norm, r.size), r, tint)
	canvas.draw_set_transform_matrix(base_xf)

static func _sinew_strand(canvas, base_xf: Transform2D, a: Vector2, b: Vector2, radius: float, style: String, t: float, idx: int, pressure: float):
	var perp := (b - a).normalized().orthogonal()
	var sway := sin(t * 3.1 + float(idx) * 1.7) * clampf(a.distance_to(b) * 0.14, 3.0, 14.0)
	var path := PackedVector2Array()
	for k in 9:
		var f := float(k) / 8.0
		var p := a.lerp(b, f) + perp * (sin(PI * f) * sway)
		path.append(p)
	RibbonDraw.draw_ribbon(canvas, base_xf, path, radius, style, t, idx, pressure)
	canvas.draw_set_transform_matrix(base_xf)

static func draw_seam_bridge(canvas, base_xf: Transform2D, pos: Vector2, style := "flesh", scale_val := 0.28, rot := 0.0, t := 0.0, mild_gore := false, pressure := 0.0):
	_ensure_loaded()
	var key := "seam_chitin_collar" if style == "chitin" else "seam_flesh_collar"
	var rib := "insect" if style == "chitin" else ("sacred" if mild_gore else "flesh")
	var tint := Color("8be0d6") if (mild_gore and style != "chitin") else Color.WHITE
	var breath := 1.0 + 0.035 * sin(t * 3.2 + pos.x * 0.05)
	for i in 2:
		var ang := rot + (-0.65 if i == 0 else 0.72)
		var dir := Vector2.from_angle(ang)
		_sinew_strand(canvas, base_xf, pos + dir * (10.0 * scale_val / 0.25), pos + dir * (44.0 * scale_val / 0.25), 4.2 * (scale_val / 0.25), rib, t, i + int(absf(pos.y)), pressure)
	_blit_part(canvas, base_xf, key, pos, rot, Vector2(scale_val * breath, scale_val * (2.0 - breath)), Vector2(0.5, 0.5), tint)

static func draw_shoulder_maw(canvas, base_xf: Transform2D, pos: Vector2, scale_val := 0.28, t := 0.0, pressure := 0.0, mild_gore := false, rot := 0.0):
	_ensure_loaded()
	var bite := 0.35 + 0.65 * absf(sin(t * (3.6 + pressure * 2.2) + pos.x * 0.04))
	var glow_col := Color(0.28, 0.88, 0.82, 0.32 + 0.20 * pressure) if mild_gore else Color(0.88, 0.10, 0.16, 0.34 + 0.28 * pressure)
	var tint := Color("94d8d2") if mild_gore else Color.WHITE
	canvas.draw_set_transform_matrix(base_xf)
	canvas.glow(pos, 115.0 * scale_val, glow_col)

	_blit_part(canvas, base_xf, "maw_base", pos, rot, Vector2(scale_val, scale_val * (0.96 + 0.08 * bite)), Vector2(0.5, 0.5), tint)

	var tongue_len := (24.0 + 36.0 * bite) * (scale_val / 0.26)
	var tongue_dir := Vector2.from_angle(rot + 0.18 + 0.18 * sin(t * 4.8))
	_sinew_strand(canvas, base_xf, pos + Vector2(2, 4).rotated(rot), pos + tongue_dir * tongue_len, 6.2 * (scale_val / 0.26), "sacred" if mild_gore else "flesh", t * 1.4, 7, pressure)

	var gape := (10.0 + 18.0 * bite) * (scale_val / 0.26)
	var up_off := Vector2(0.0, -gape).rotated(rot)
	var lo_off := Vector2(0.0, gape * 0.92).rotated(rot)
	_blit_part(canvas, base_xf, "maw_jaw_upper", pos + up_off, rot - 0.14 * bite, Vector2(scale_val * 0.92, scale_val * 0.92), Vector2(0.5, 0.62), tint)
	_blit_part(canvas, base_xf, "maw_jaw_lower", pos + lo_off, rot + 0.16 * bite, Vector2(scale_val * 0.90, scale_val * 0.90), Vector2(0.5, 0.38), tint)

static func draw_crimson_eye(canvas, base_xf: Transform2D, pos: Vector2, scale_val := 0.20, look_local := Vector2.RIGHT * 300.0, t := 0.0, phase := 0.0, variant := "large", pressure := 0.0, mild_gore := false, rot := 0.0):
	_ensure_loaded()
	var key := "crimson_eye_cluster" if variant == "cluster" else ("crimson_eye_slit" if variant == "slit" else "crimson_eye_large")
	var blink := clampf(absf(fposmod(t * 0.95 + phase, 4.4) - 2.2) * 11.0, 0.08, 1.0)
	var pulse := 1.0 + 0.05 * sin(t * 4.2 + phase * 3.0)
	var glow_col := Color(0.35, 0.95, 0.88, 0.36 + 0.24 * pressure) if mild_gore else Color(0.95, 0.10, 0.14, 0.38 + 0.34 * pressure)
	var tint := Color("9ae8e2") if mild_gore else Color(1.0 + 0.18 * pressure, 1.0 - 0.06 * pressure, 1.0 - 0.06 * pressure, 1.0)

	canvas.draw_set_transform_matrix(base_xf)
	canvas.glow(pos, 130.0 * scale_val * (1.0 + 0.35 * pressure), glow_col)

	var sy := scale_val * (blink if variant != "cluster" else (0.86 + 0.14 * blink)) * pulse
	_blit_part(canvas, base_xf, key, pos, rot, Vector2(scale_val * pulse, sy), Vector2(0.5, 0.5), tint)

	if blink > 0.25 and variant != "cluster":
		var to_target := (look_local - pos)
		var shift := to_target.limit_length(120.0) * (scale_val * 0.28)
		var p_pos := pos + shift
		var p_rad := maxf(2.2, 24.0 * scale_val * (1.0 - 0.36 * pressure))
		canvas.draw_set_transform_matrix(base_xf * Transform2D(rot, Vector2(0.46, 1.0 * blink), 0.0, p_pos))
		canvas.disk(Vector2.ZERO, p_rad, Color("140307"))
		canvas.disk(Vector2(-p_rad * 0.28, -p_rad * 0.32), maxf(1.2, p_rad * 0.28), Color(1.0, 0.88, 0.85, 0.92))
		canvas.draw_set_transform_matrix(base_xf)

static func draw_flesh_mass(canvas, base_xf: Transform2D, pos: Vector2, scale_val := 0.32, rot := 0.0, t := 0.0, pressure := 0.0, mild_gore := false):
	_ensure_loaded()
	var sq := sin(t * (2.8 + pressure * 1.8) + pos.y * 0.03)
	var sx := scale_val * (1.0 + 0.075 * sq)
	var sy := scale_val * (1.0 - 0.065 * sq)
	var tint := Color("84d4cc") if mild_gore else Color(1.0, 0.94 - 0.08 * pressure, 0.92 - 0.08 * pressure, 1.0)
	var glow_col := Color(0.25, 0.86, 0.82, 0.28) if mild_gore else Color(0.72, 0.06, 0.12, 0.34 + 0.22 * pressure)
	canvas.draw_set_transform_matrix(base_xf)
	canvas.glow(pos, 150.0 * scale_val, glow_col)
	var drop := 54.0 * (scale_val / 0.32)
	_sinew_strand(canvas, base_xf, pos + Vector2(-10, 12) * (scale_val / 0.32), pos + Vector2(-16 + sin(t * 2.5) * 8.0, drop), 5.0 * (scale_val / 0.32), "sacred" if mild_gore else "flesh", t, 3, pressure)
	_sinew_strand(canvas, base_xf, pos + Vector2(12, 10) * (scale_val / 0.32), pos + Vector2(18 + cos(t * 2.2) * 7.0, drop * 0.82), 4.2 * (scale_val / 0.32), "sacred" if mild_gore else "flesh", t, 5, pressure)
	_blit_part(canvas, base_xf, "flesh_mass_melt", pos, rot + sq * 0.05, Vector2(sx, sy), Vector2(0.5, 0.48), tint)

static func draw_fetal_legs(canvas, base_xf: Transform2D, len_sc: float, bulk_sc: float, t: float, state: Dictionary) -> Vector2:
	_ensure_loaded()
	var walk := float(state.get("walk", 0.0))
	var wp := float(state.get("walk_phase", 0.0))
	var spread := float(state.get("stride", 0.0)) * 18.0 + float(state.get("thrust", 0.0)) * 22.0
	var r: Rect2 = FRAME_RECTS["fetal_limb"]
	var axis := Vector2(-0.46 * r.size.x, -0.80 * r.size.y)
	var foot_pivot := Vector2(0.68, 0.94)
	for side in [1, -1]:
		var stride_x := sin(wp) * 30.0 * walk * float(side)
		var lift_y := maxf(0.0, cos(wp) * float(side)) * 12.0 * walk
		var foot := Vector2(float(side) * 26.0 * bulk_sc + stride_x + float(side) * spread, (-5.0 if side == 1 else 0.0) - lift_y)
		var hip := Vector2((float(side) * 18.0 + 2.0) * bulk_sc, -142.0 * len_sc - absf(sin(wp)) * 5.0 * walk)
		var stretch := (hip - foot).length() / axis.length()
		var sc := Vector2(0.21 * sqrt(bulk_sc), stretch)
		var ang := (axis * sc).angle_to(hip - foot)
		var tint := Color("c4b2ab") if side == 1 else Color.WHITE
		_blit_frame(canvas, base_xf, "fetal_limb", foot, ang, sc, foot_pivot, tint)
	return Vector2(26.0 * bulk_sc, -44.0 * len_sc)

static func draw_fetal_torso(canvas, base_xf: Transform2D, waist: Vector2, len_sc: float, bulk_sc: float, t: float):
	_ensure_loaded()
	var breath := 1.0 + 0.025 * sin(t * 3.1)
	var r: Rect2 = FRAME_RECTS["fetal_torso"]
	var base_sc := 185.0 / maxf(1.0, r.size.y)
	var sc := Vector2(base_sc * bulk_sc * breath, base_sc * len_sc * (2.0 - breath))
	_blit_frame(canvas, base_xf, "fetal_torso", waist + Vector2(8.0, 14.0), 0.04 + 0.02 * sin(t * 2.2), sc, Vector2(0.32, 0.92), Color.WHITE)
	canvas.draw_set_transform_matrix(base_xf)
	var heart_p := waist + Vector2(18.0 * bulk_sc, -72.0 * len_sc)
	var beat := 0.32 + 0.25 * exp(-fposmod(t * 1.65, 1.0) * 6.0)
	canvas.glow(heart_p, 42.0 * bulk_sc, Color(0.86, 0.14, 0.18, beat))

static func draw_chitin_legs(canvas, base_xf: Transform2D, len_sc: float, bulk_sc: float, t: float, state: Dictionary) -> Vector2:
	_ensure_loaded()
	var walk := float(state.get("walk", 0.0))
	var wp := float(state.get("walk_phase", 0.0))
	var spread := float(state.get("stride", 0.0)) * 28.0 + float(state.get("thrust", 0.0)) * 34.0
	var r: Rect2 = FRAME_RECTS["chitin_leg_seg"]
	# 新 2K 原生透明昆虫完整反关节长腿：球形髋节在左上 (0.11, 0.08)，爪尖在右下 (0.86, 0.95)
	var foot_pivot := Vector2(0.86, 0.95)
	var axis := Vector2(-0.75 * r.size.x, -0.87 * r.size.y)
	for side in [1, -1]:
		var stride_x := sin(wp) * 48.0 * walk * float(side)
		var lift_y := maxf(0.0, cos(wp) * float(side)) * 22.0 * walk
		var foot := Vector2(float(side) * 42.0 * bulk_sc + stride_x + float(side) * spread, (-6.0 if side == 1 else 0.0) - lift_y)
		var hip := Vector2((float(side) * 18.0 + 2.0) * bulk_sc, -206.0 * len_sc - absf(sin(wp)) * 8.0 * walk)
		var stretch := (hip - foot).length() / axis.length()
		var sc := Vector2(0.24 * sqrt(bulk_sc), stretch)
		var ang := (axis * sc).angle_to(hip - foot)
		var tint := Color("b49e8d") if side == 1 else Color.WHITE
		_blit_frame(canvas, base_xf, "chitin_leg_seg", foot, ang, sc, foot_pivot, tint)
		_blit_part(canvas, base_xf, "seam_chitin_collar", hip, -0.22 if side == -1 else 0.22, Vector2(0.18 * bulk_sc, 0.18 * bulk_sc), Vector2(0.5, 0.5), tint)
	return Vector2(44.0 * bulk_sc, -62.0 * len_sc)

static func draw_chitin_torso(canvas, base_xf: Transform2D, waist: Vector2, len_sc: float, bulk_sc: float, t: float):
	_ensure_loaded()
	var breath := 1.0 + 0.02 * sin(t * 2.5)
	var r: Rect2 = FRAME_RECTS["chitin_torso"]
	var base_sc := 208.0 / maxf(1.0, r.size.y)
	var sc := Vector2(base_sc * bulk_sc * breath, base_sc * len_sc)
	_blit_frame(canvas, base_xf, "chitin_torso", waist + Vector2(8.0, 14.0), 0.03 + 0.015 * sin(t * 2.1), sc, Vector2(0.32, 0.92), Color.WHITE)

static func draw_aberration_overlay(canvas, base_xf: Transform2D, anchors: Dictionary, tier: int, t: float, look_local: Vector2, pressure := 0.0, mild_gore := false, seam_style := "flesh"):
	_ensure_loaded()
	if tier <= 0 and seam_style == "":
		return
	var waist: Vector2 = anchors.get("waist", Vector2(0, -186))
	var neck: Vector2 = anchors.get("neck", waist + Vector2(3, -163))
	var shoulder: Vector2 = anchors.get("shoulder", waist + Vector2(49, -123))
	var off_shoulder: Vector2 = anchors.get("off_shoulder", waist + Vector2(-45, -121))
	var chest_p: Vector2 = anchors.get("chest", waist + Vector2(22, -84))
	var back_p: Vector2 = anchors.get("back", waist + Vector2(-87, -94))
	var arm_tip: Vector2 = anchors.get("arm_tip", shoulder + Vector2(85, 40))
	var off_tip: Vector2 = anchors.get("off_tip", off_shoulder + Vector2(-35, 95))
	var head_p: Vector2 = anchors.get("head", neck + Vector2(20, -45))
	var hip_p: Vector2 = anchors.get("hip", waist + Vector2(0, 12))

	if tier >= 1:
		draw_seam_bridge(canvas, base_xf, shoulder, seam_style, 0.23, -0.35, t, mild_gore, pressure)
		draw_seam_bridge(canvas, base_xf, off_shoulder, seam_style, 0.21, 0.42, t, mild_gore, pressure)
		draw_seam_bridge(canvas, base_xf, neck + Vector2(0, 8), seam_style, 0.22, 0.05, t, mild_gore, pressure)
		draw_crimson_eye(canvas, base_xf, chest_p + Vector2(18, -22), 0.145, look_local, t, 0.3, "slit", pressure, mild_gore, -0.18)
		draw_crimson_eye(canvas, base_xf, shoulder + Vector2(-10, -24), 0.155, look_local, t, 1.4, "large", pressure, mild_gore, 0.12)
		draw_crimson_eye(canvas, base_xf, off_shoulder + Vector2(-8, 18), 0.13, look_local, t, 2.7, "slit", pressure, mild_gore, -0.25)

	if tier >= 2:
		draw_flesh_mass(canvas, base_xf, back_p + Vector2(14, -18), 0.30, -0.35, t, pressure, mild_gore)
		draw_flesh_mass(canvas, base_xf, hip_p + Vector2(18, -10), 0.24, 0.22, t, pressure, mild_gore)
		draw_shoulder_maw(canvas, base_xf, chest_p + Vector2(-6, 18), 0.25, t, pressure, mild_gore, 0.12)
		draw_crimson_eye(canvas, base_xf, off_tip + Vector2(6, -14), 0.19, look_local, t, 0.9, "cluster", pressure, mild_gore, -0.15)
		draw_crimson_eye(canvas, base_xf, arm_tip + Vector2(-16, -10), 0.16, look_local, t, 2.1, "large", pressure, mild_gore, 0.22)
		_sinew_strand(canvas, base_xf, shoulder, chest_p + Vector2(-6, 18), 5.2, "sacred" if mild_gore else "flesh", t, 11, pressure)
		_sinew_strand(canvas, base_xf, off_shoulder, off_tip, 4.6, "sacred" if mild_gore else "flesh", t, 13, pressure)

	if tier >= 3:
		draw_flesh_mass(canvas, base_xf, shoulder + Vector2(22, -34), 0.34, 0.42, t, pressure, mild_gore)
		draw_flesh_mass(canvas, base_xf, off_tip + Vector2(-24, 24), 0.32, -0.28, t, pressure, mild_gore)
		draw_flesh_mass(canvas, base_xf, back_p + Vector2(-34, 26), 0.36, -0.55, t, pressure, mild_gore)
		draw_shoulder_maw(canvas, base_xf, arm_tip + Vector2(8, -14), 0.23, t + 0.9, pressure, mild_gore, -0.32)
		draw_shoulder_maw(canvas, base_xf, back_p + Vector2(-18, -42), 0.21, t + 1.8, pressure, mild_gore, -0.58)
		draw_crimson_eye(canvas, base_xf, head_p + Vector2(-14, -36), 0.22, look_local, t, 0.15, "cluster", pressure, mild_gore, 0.08)
		draw_crimson_eye(canvas, base_xf, head_p + Vector2(22, -16), 0.175, look_local, t, 1.65, "large", pressure, mild_gore, -0.10)
		draw_crimson_eye(canvas, base_xf, back_p + Vector2(-42, -12), 0.20, look_local, t, 2.95, "large", pressure, mild_gore, -0.35)
		draw_crimson_eye(canvas, base_xf, hip_p + Vector2(-18, 42), 0.165, look_local, t, 3.55, "slit", pressure, mild_gore, 0.28)
		draw_crimson_eye(canvas, base_xf, hip_p + Vector2(28, 72), 0.155, look_local, t, 0.72, "large", pressure, mild_gore, -0.18)
		_sinew_strand(canvas, base_xf, head_p + Vector2(-12, -20), back_p + Vector2(-24, -36), 5.6, "sacred" if mild_gore else "flesh", t, 19, pressure)
		_sinew_strand(canvas, base_xf, chest_p, arm_tip, 5.0, "sacred" if mild_gore else "flesh", t, 23, pressure)
