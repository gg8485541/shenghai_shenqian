extends RefCounted
# 动态条带蒙皮（Textured Ribbon）与五系独立微器官渲染器（docs/07-五系生态美术与活体表现规范.md）
# 100% 保留原有 20 段数学曲线动态，将纯色线条升级为手绘厚涂无缝条带蒙皮 + 活体微器官挂点。

const LINEAGES := ["flesh", "insect", "sacred", "demon", "biomech", "spine"]
const LINEAGE_NAMES := {
	"flesh": "血肉寄生",
	"insect": "虫族异化",
	"sacred": "神圣系",
	"demon": "恶魔堕化",
	"biomech": "生物机械",
	"spine": "血脊禁忌",
}

const MICRO_PATH := "res://art/culture/micro_organs.png"
const FORBIDDEN_PATH := "res://art/culture/forbidden_parts.png"
const MICRO_RECTS := {
	"sacred_feather": Rect2(12, 24, 368, 153),
	"micro_mouth": Rect2(392, 14, 179, 173),
	"micro_eye": Rect2(583, 12, 176, 176),
	"micro_grub": Rect2(771, 17, 172, 166),
	"micro_heart_gear": Rect2(955, 12, 168, 177),
}
const FORBIDDEN_RECTS := {
	"relic_head_servo": Rect2(81, 35, 218, 253),
	"relic_head_twin": Rect2(469, 35, 204, 253),
	"pale_torso": Rect2(846, 25, 239, 263),
	"grafted_arms": Rect2(35, 288, 316, 276),
	"spine_full": Rect2(398, 288, 370, 225),
	"clinging_hands": Rect2(768, 288, 323, 250),
	"flayed_shield": Rect2(63, 580, 258, 258),
	"crab_shield_base": Rect2(440, 581, 272, 255),
	"visceral_face_relief": Rect2(865, 589, 191, 238),
}

static var _ribbons := {}
static var _micro: Texture2D = null
static var _forbidden: Texture2D = null
static var _loaded := false

static func _ensure_loaded():
	if _loaded:
		return
	_loaded = true
	for key in LINEAGES:
		var p := "res://art/culture/ribbon_%s.png" % key
		if FileAccess.file_exists(p):
			var img := Image.new()
			if img.load_png_from_buffer(FileAccess.get_file_as_bytes(p)) == OK:
				img.generate_mipmaps()
				_ribbons[key] = ImageTexture.create_from_image(img)
	if FileAccess.file_exists(MICRO_PATH):
		var mimg := Image.new()
		if mimg.load_png_from_buffer(FileAccess.get_file_as_bytes(MICRO_PATH)) == OK:
			mimg.generate_mipmaps()
			_micro = ImageTexture.create_from_image(mimg)
	if FileAccess.file_exists(FORBIDDEN_PATH):
		var fimg := Image.new()
		if fimg.load_png_from_buffer(FileAccess.get_file_as_bytes(FORBIDDEN_PATH)) == OK:
			fimg.generate_mipmaps()
			_forbidden = ImageTexture.create_from_image(fimg)

static func get_forbidden_texture() -> Texture2D:
	_ensure_loaded()
	return _forbidden

static func draw_forbidden(canvas, base_xf: Transform2D, key: String, pos: Vector2, rot: float, sc: Vector2, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE):
	_ensure_loaded()
	if _forbidden == null or not FORBIDDEN_RECTS.has(key):
		return
	var r: Rect2 = FORBIDDEN_RECTS[key]
	canvas.draw_set_transform_matrix(base_xf * Transform2D(rot, sc, 0.0, pos))
	canvas.draw_texture_rect_region(_forbidden, Rect2(-r.size * pivot_norm, r.size), r, tint)
	canvas.draw_set_transform_matrix(base_xf)

static func _blit_micro(canvas, base_xf: Transform2D, key: String, pos: Vector2, rot: float, sc: Vector2, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE):
	_ensure_loaded()
	if _micro == null or not MICRO_RECTS.has(key):
		return
	var r: Rect2 = MICRO_RECTS[key]
	canvas.draw_set_transform_matrix(base_xf * Transform2D(rot, sc, 0.0, pos))
	canvas.draw_texture_rect_region(_micro, Rect2(-r.size * pivot_norm, r.size), r, tint)
	canvas.draw_set_transform_matrix(base_xf)

static func draw_ribbon(canvas, base_xf: Transform2D, path: PackedVector2Array, radius: float, style := "flesh", time := 0.0, index := 0, pressure := 0.0):
	_ensure_loaded()
	var n := path.size()
	if n < 2:
		return
	var tex: Texture2D = _ribbons.get(style, _ribbons.get("flesh", null))
	if tex == null:
		return

	canvas.draw_set_transform_matrix(base_xf)
	# 不同系别的条带宽度与质感增益（demon/spine 含尖刺骨节需要略宽）
	var width_mul := 1.65 if style == "spine" else (1.48 if style == "demon" else (1.28 if style == "biomech" else 1.18))
	# 按 2 段周期映射 U（[0..1]），确保单四边形内绝不跨缝且纹理细密自然
	var half_n := maxi(1, (n - 1) / 2)
	var left_pts := PackedVector2Array()
	var right_pts := PackedVector2Array()

	for k in n:
		var f := float(k) / float(n - 1)
		var dir: Vector2
		if k == 0:
			dir = (path[1] - path[0]).normalized()
		elif k == n - 1:
			dir = (path[n - 1] - path[n - 2]).normalized()
		else:
			dir = (path[k + 1] - path[k - 1]).normalized()
		if dir.length_squared() < 0.0001:
			dir = Vector2.RIGHT
		var perp := dir.orthogonal()
		# 皮下蠕动鼓包波：血肉/虫族波动更明显，神圣/机械更克制
		var crawl_amp := 0.11 if style in ["flesh", "insect"] else 0.05
		var crawl := 1.0 + crawl_amp * sin(time * 4.5 - f * 8.5 + float(index) * 1.9)
		var taper := 1.0 - f * 0.66
		if k == n - 1:
			taper *= 0.42
		var hw := radius * width_mul * taper * crawl
		left_pts.append(path[k] - perp * hw)
		right_pts.append(path[k] + perp * hw)

	# 压力或活体呼吸亮度调节
	var base_tint := Color.WHITE
	if style == "demon" and pressure > 0.05:
		base_tint = Color(1.0 + pressure * 0.35, 1.0 + pressure * 0.10, 1.0 - pressure * 0.15, 1.0)
	elif style == "sacred":
		base_tint = Color(1.03, 1.01, 0.98, 1.0)

	for k in range(1, n):
		var seg_idx := k - 1
		var u0: float
		var u1: float
		if seg_idx < half_n:
			u0 = float(seg_idx) / float(half_n)
			u1 = float(seg_idx + 1) / float(half_n)
		else:
			var span := maxi(1, (n - 1) - half_n)
			u0 = float(seg_idx - half_n) / float(span)
			u1 = float(seg_idx - half_n + 1) / float(span)
		var shade := 1.0 - 0.14 * (float(k) / float(n))
		var col := Color(base_tint.r * shade, base_tint.g * shade, base_tint.b * shade, base_tint.a)
		var tri_cols := PackedColorArray([col, col, col])
		var l0 := left_pts[k - 1]
		var l1 := left_pts[k]
		var r1 := right_pts[k]
		var r0 := right_pts[k - 1]
		if absf((l1 - l0).cross(r1 - l0)) > 0.05:
			canvas.draw_polygon(PackedVector2Array([l0, l1, r1]), tri_cols, PackedVector2Array([Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0)]), tex)
		if absf((r1 - l0).cross(r0 - l0)) > 0.05:
			canvas.draw_polygon(PackedVector2Array([l0, r1, r0]), tri_cols, PackedVector2Array([Vector2(u0, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0)]), tex)

	# 沿触手脊柱附着系别专属微器官（仅主触手 index % 2 == 0 附着，保持画面呼吸感不杂乱）
	if radius >= 11.0 and index % 2 == 0:
		var mid_k := clampi(int(n * 0.48), 2, n - 3)
		var mid_p := path[mid_k]
		var mid_dir := (path[mid_k + 1] - path[mid_k - 1]).normalized()
		var rot := mid_dir.angle()
		if style == "flesh":
			# 肌肉表面独立活动的小嘴（呼吸咀嚼）
			var chew := 0.80 + 0.24 * sin(time * 3.6 + float(index) * 1.7)
			_blit_micro(canvas, base_xf, "micro_mouth", mid_p, rot, Vector2(0.15, 0.15 * chew))
		elif style == "sacred":
			# 神经触须上的冷金写实眼球（独立眨眼）
			var blink := clampf(absf(fposmod(time + float(index) * 0.9, 4.1) - 2.0) * 9.0, 0.12, 1.0)
			_blit_micro(canvas, base_xf, "micro_eye", mid_p, 0.0, Vector2(0.145, 0.145 * blink))
		elif style == "insect":
			# 探出甲壳缝隙的小型共生幼虫
			var wiggle := sin(time * 4.2 + float(index)) * 0.18
			_blit_micro(canvas, base_xf, "micro_grub", mid_p + mid_dir.orthogonal() * 6.0, rot + wiggle, Vector2(0.15, 0.15))
		elif style == "demon":
			# 恶魔堕化：额外裂口小嘴 + 熔岩微光
			var roar := 0.85 + 0.28 * sin(time * 5.0 + float(index))
			canvas.glow(mid_p, 18.0 + pressure * 16.0, Color(1.0, 0.32, 0.05, 0.38 + pressure * 0.35))
			_blit_micro(canvas, base_xf, "micro_mouth", mid_p, rot, Vector2(0.14, 0.14 * roar), Vector2(0.5, 0.5), Color("d99a94"))
		elif style == "biomech":
			# 生物机械：搏动的迷你心脏齿轮
			var beat := 1.0 + 0.12 * exp(-fposmod(time * 1.7 + float(index) * 0.3, 1.0) * 6.0)
			_blit_micro(canvas, base_xf, "micro_heart_gear", mid_p, rot * 0.3, Vector2(0.15 * beat, 0.15 * beat))
		elif style == "spine":
			# 剥皮血脊鞭：暗红血气 + 沉睡人面浮雕
			canvas.glow(mid_p, 18.0, Color(0.75, 0.08, 0.12, 0.42))
			draw_forbidden(canvas, base_xf, "visceral_face_relief", mid_p, rot * 0.25, Vector2(0.13, 0.13))

static func draw_wrist_organ(canvas, base_xf: Transform2D, wrist: Vector2, style: String, time: float, pressure := 0.0):
	_ensure_loaded()
	if style == "sacred":
		# 腕部白瓷羽翼神经展开 + 独立神圣眼球
		for s in [-1.0, 1.0]:
			var ang := (-0.55 if s < 0 else 0.55) + sin(time * 2.1 + s) * 0.08
			_blit_micro(canvas, base_xf, "sacred_feather", wrist + Vector2(-8, s * 6), ang, Vector2(0.24, 0.24 * s), Vector2(0.12, 0.5))
		var blink := clampf(absf(fposmod(time + 0.6, 4.4) - 2.2) * 9.0, 0.12, 1.0)
		_blit_micro(canvas, base_xf, "micro_eye", wrist, 0.0, Vector2(0.21, 0.21 * blink))
	elif style == "flesh":
		var chew := 0.84 + 0.20 * sin(time * 3.1)
		_blit_micro(canvas, base_xf, "micro_mouth", wrist, 0.1 * sin(time * 2.0), Vector2(0.22, 0.22 * chew))
	elif style == "insect":
		var peek := sin(time * 2.4) * 5.0
		_blit_micro(canvas, base_xf, "micro_grub", wrist + Vector2(peek, -4), -0.35 + sin(time * 3.3) * 0.12, Vector2(0.23, 0.23))
	elif style == "demon":
		canvas.glow(wrist, 28.0 + pressure * 24.0, Color(1.0, 0.28, 0.04, 0.42 + pressure * 0.38))
		_blit_micro(canvas, base_xf, "micro_mouth", wrist, -0.12, Vector2(0.22, 0.22), Vector2(0.5, 0.5), Color("d68f8a"))
	elif style == "biomech":
		var beat := 1.0 + 0.14 * exp(-fposmod(time * 1.6, 1.0) * 6.0)
		_blit_micro(canvas, base_xf, "micro_heart_gear", wrist, 0.0, Vector2(0.23 * beat, 0.23 * beat))
	elif style == "spine":
		canvas.glow(wrist, 26.0, Color(0.68, 0.06, 0.10, 0.48))
		draw_forbidden(canvas, base_xf, "visceral_face_relief", wrist, sin(time * 1.5) * 0.08, Vector2(0.21, 0.21))

static func draw_grafted_back(canvas, base_xf: Transform2D, anchor: Vector2, time: float):
	# 背部接肢祈祷臂群（苍白多指缝合人手从肩背伸展）
	_ensure_loaded()
	var sway := sin(time * 1.9) * 0.08
	draw_forbidden(canvas, base_xf, "grafted_arms", anchor + Vector2(-24, -18), -2.45 + sway, Vector2(0.58, 0.58), Vector2(0.12, 0.5), Color("d8cec4"))
	draw_forbidden(canvas, base_xf, "grafted_arms", anchor + Vector2(-12, 16), -2.92 - sway, Vector2(0.52, -0.52), Vector2(0.12, 0.5), Color("ece2d8"))

static func draw_forbidden_head(canvas, base_xf: Transform2D, head_kind: String, neck: Vector2, time: float):
	# 禁忌人骸头颅（伺服圣骸颅 / 双生合面颅）
	_ensure_loaded()
	var key := "relic_head_servo" if head_kind == "servo" else "relic_head_twin"
	var nod := sin(time * 1.5) * 0.045
	draw_forbidden(canvas, base_xf, key, neck + Vector2(6, -6), nod, Vector2(0.60, 0.60), Vector2(0.48, 0.86), Color.WHITE)

static func draw_sacred_halo(canvas, base_xf: Transform2D, center: Vector2, time: float):
	# 神圣系标志性演出：由大量独立眨眼的写实眼球组成的漂浮光环 + 白瓷羽翼神经
	_ensure_loaded()
	canvas.draw_set_transform_matrix(base_xf)
	canvas.glow(center, 118.0, Color(1.0, 0.90, 0.56, 0.24))
	canvas.ring(center, 86.0, Color("f5dc99"), 2.4)
	canvas.ring(center, 78.0, Color("c49b4b"), 1.3)
	for side in [-1.0, 1.0]:
		var s: float = side
		for j in 2:
			var ang := (-0.42 - float(j) * 0.34) * s + sin(time * 1.8 + float(j)) * 0.06
			var sc_x := 0.34 if j == 0 else 0.27
			_blit_micro(canvas, base_xf, "sacred_feather", center + Vector2(s * 34.0, 26.0 + float(j) * 22.0), ang if s > 0 else PI - ang, Vector2(sc_x, sc_x * (-1.0 if s < 0 else 1.0)), Vector2(0.08, 0.5))
	for i in 7:
		var a := float(i) * TAU / 7.0 + time * 0.22
		var p := center + Vector2(cos(a) * 86.0, sin(a) * 86.0)
		var blink := clampf(absf(fposmod(time * 0.85 + float(i) * 0.73, 4.3) - 2.15) * 9.0, 0.10, 1.0)
		var sc := 0.18 if i % 2 == 0 else 0.145
		_blit_micro(canvas, base_xf, "micro_eye", p, 0.0, Vector2(sc, sc * blink))
