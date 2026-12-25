extends RefCounted
# 暗黑厚涂手绘战斗特效渲染器（art/vfx/combat_vfx.png，gemini-nano-banana-3 原生透明 2K RGBA PNG）
# 全面替代 engine_room.gd / reef.gd 中白盒时期的纯代码直线、圆弧与纯色圆点，保持 100% 兼容 gl_compatibility 与 PCK 打包。

const ATLAS_PATH := "res://art/vfx/combat_vfx.png"

# 2048x2048 原生透明 PNG 实测外接矩形
const RECTS := {
	"slash_blood": Rect2(71, 73, 558, 560),
	"slash_steel": Rect2(746, 70, 581, 565),
	"pierce_cone": Rect2(1393, 126, 614, 449),
	"blast_burst": Rect2(39, 735, 612, 590),
	"shock_ring": Rect2(698, 721, 647, 611),
	"beam_reticle": Rect2(1411, 728, 592, 593),
	"ward_barrier": Rect2(73, 1413, 503, 605),
	"hit_splatter": Rect2(725, 1427, 641, 565),
	"ember_bolt": Rect2(1362, 1605, 636, 221),
}

static var _tex: Texture2D = null
static var _loaded := false

static func _ensure_loaded():
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(ATLAS_PATH):
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(ATLAS_PATH)) == OK:
			img.fix_alpha_edges()
			img.generate_mipmaps()
			_tex = ImageTexture.create_from_image(img)

static func has_assets() -> bool:
	_ensure_loaded()
	return _tex != null

static func _blit(canvas, key: String, pos: Vector2, rot: float, target_w: float, target_h: float, pivot_norm := Vector2(0.5, 0.5), tint := Color.WHITE):
	_ensure_loaded()
	if _tex == null or not RECTS.has(key):
		return
	var r: Rect2 = RECTS[key]
	var sx := target_w / maxf(1.0, r.size.x)
	var sy := target_h / maxf(1.0, r.size.y)
	canvas.draw_set_transform(pos, rot, Vector2(sx, sy))
	canvas.draw_texture_rect_region(_tex, Rect2(-r.size * pivot_norm, r.size), r, tint)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_slash(canvas, pos: Vector2, power: float, kind := "blood", size := 320.0, rot := 0.0, mirror := false):
	if power <= 0.01:
		return
	var key := "slash_blood" if kind == "blood" else "slash_steel"
	var p := clampf(power, 0.0, 1.0)
	var sweep := (1.0 - p) * 0.52
	var sc_x := size * (0.76 + 0.36 * p) * (-1.0 if mirror else 1.0)
	var sc_y := size * (0.86 + 0.24 * p)
	# 底层柔和辉光 + 残影拖尾
	var gcol := Color(0.95, 0.14, 0.22, p * 0.42) if kind == "blood" else Color(1.0, 0.72, 0.32, p * 0.38)
	canvas.glow(pos, size * 0.52, gcol)
	_blit(canvas, key, pos - Vector2(18.0 * (-1.0 if mirror else 1.0), 0.0), rot - sweep - 0.16, sc_x * 0.96, sc_y * 0.96, Vector2(0.5, 0.5), Color(1.0, 0.85, 0.85, p * 0.45))
	# 主刀光厚涂层
	_blit(canvas, key, pos, rot - sweep, sc_x, sc_y, Vector2(0.5, 0.5), Color(1.0, 1.0, 1.0, clampf(p * 1.18, 0.0, 1.0)))

static func draw_pierce_cone(canvas, origin: Vector2, dir_angle: float, thrust: float, length := 360.0, tint := Color.WHITE):
	if thrust <= 0.01:
		return
	var p := clampf(thrust, 0.0, 1.0)
	var w := length * (0.55 + 0.58 * p)
	var h := w * 0.62
	var dir := Vector2.from_angle(dir_angle)
	canvas.glow(origin + dir * (w * 0.55), h * 0.72, Color(tint.r, tint.g * 0.85, tint.b * 0.55, p * 0.45))
	_blit(canvas, "pierce_cone", origin, dir_angle, w, h, Vector2(0.14, 0.5), Color(tint.r, tint.g, tint.b, clampf(p * 1.12, 0.0, 1.0)))

static func draw_blast_burst(canvas, pos: Vector2, power: float, tint := Color.WHITE, size := 390.0):
	if power <= 0.01:
		return
	var p := clampf(power, 0.0, 1.0)
	var expand := 1.0 - p
	var ring_sz := size * (0.48 + 0.88 * smoothstep(0.0, 1.0, expand))
	var burst_sz := size * (0.62 + 0.42 * sin(p * PI * 0.85))
	canvas.glow(pos, size * 0.68, Color(tint.r, tint.g * 0.75, tint.b * 0.45, p * 0.55))
	# 1. 扩张的碎骨热浪冲击环（彻底替代旧版交叉白直线）
	_blit(canvas, "shock_ring", pos, expand * 0.45, ring_sz, ring_sz, Vector2(0.5, 0.5), Color(tint.r, tint.g, tint.b, clampf(p * 1.15, 0.0, 0.95)))
	# 2. 中心非对称厚涂爆花
	_blit(canvas, "blast_burst", pos, -expand * 0.30, burst_sz, burst_sz, Vector2(0.5, 0.5), Color(tint.r, tint.g, tint.b, clampf(p * 1.25, 0.0, 1.0)))
	# 3. 瞬时飞溅碎屑
	if p > 0.25:
		_blit(canvas, "hit_splatter", pos, expand * 0.6, burst_sz * 0.82, burst_sz * 0.82, Vector2(0.5, 0.5), Color(1.0, 0.92, 0.86, (p - 0.25) * 1.15))

static func draw_aim_beam(canvas, src: Vector2, dst: Vector2, power: float, tint := Color("5df7eb"), time := 0.0):
	if power <= 0.01:
		return
	var p := clampf(power, 0.0, 1.0)
	var d := dst - src
	var dist := d.length()
	if dist > 8.0:
		var n := d.normalized().orthogonal()
		var w0 := 3.5 * p
		var w1 := 14.0 * p
		var ink_poly := PackedVector2Array([src - n * (w0 + 2.5), dst - n * (w1 + 2.5), dst + n * (w1 + 2.5), src + n * (w0 + 2.5)])
		canvas.draw_colored_polygon(ink_poly, Color(0.14, 0.07, 0.09, p * 0.52))
		var beam_poly := PackedVector2Array([src - n * w0, dst - n * w1, dst + n * w1, src + n * w0])
		canvas.draw_colored_polygon(beam_poly, Color(tint.r, tint.g, tint.b, p * 0.55))
		var core_poly := PackedVector2Array([src - n * (w0 * 0.4), dst - n * (w1 * 0.35), dst + n * (w1 * 0.35), src + n * (w0 * 0.4)])
		canvas.draw_colored_polygon(core_poly, Color(0.98, 0.96, 0.88, p * 0.88))
	# 目标处旋转的炼金黄铜准星
	var ret_sz := 165.0 * (1.28 - 0.32 * p)
	canvas.glow(dst, ret_sz * 0.55, Color(tint.r, tint.g, tint.b, p * 0.42))
	_blit(canvas, "beam_reticle", dst, time * 0.9 + (1.0 - p) * 0.8, ret_sz, ret_sz, Vector2(0.5, 0.5), Color(1.0, 1.0, 1.0, clampf(p * 1.2, 0.0, 1.0)))

static func draw_bolt(canvas, pos: Vector2, prev_pos: Vector2, is_insect: bool, time := 0.0):
	var vel := pos - prev_pos
	var ang := vel.angle() if vel.length_squared() > 0.25 else 0.0
	var tint := Color("ff5c72") if is_insect else Color.WHITE
	var tail_col := Color(0.88, 0.16, 0.28, 0.55) if is_insect else Color(1.0, 0.62, 0.20, 0.62)
	if vel.length() > 2.0:
		var dir := vel.normalized()
		var n := dir.orthogonal()
		var tail := pos - dir * minf(62.0, vel.length() * 2.4)
		var poly := PackedVector2Array([pos - n * 6.0, pos + n * 6.0, tail])
		canvas.draw_colored_polygon(poly, tail_col)
	canvas.glow(pos, 34.0, Color(tail_col.r, tail_col.g, tail_col.b, 0.55))
	var w := 88.0 if not is_insect else 76.0
	var h := 34.0 if not is_insect else 30.0
	_blit(canvas, "ember_bolt", pos, ang, w, h, Vector2(0.72, 0.5), tint)

static func draw_ward_barrier(canvas, center: Vector2, radius: float, time: float, pulse := 0.0):
	var breath := 1.0 + 0.022 * sin(time * 3.1) + pulse * 0.08
	var h := radius * 2.05 * breath
	var w := h * 0.82
	var shield_pos := center + Vector2(radius * 0.56, 0.0)
	canvas.glow(shield_pos, radius * 0.72, Color(0.32, 0.92, 0.88, 0.18 + 0.16 * pulse))
	var tint := Color(1.0, 1.0, 1.0, clampf(0.84 + 0.16 * pulse, 0.0, 1.0))
	_blit(canvas, "ward_barrier", shield_pos, 0.0, w, h, Vector2(0.55, 0.5), tint)
	# 沿护膜弧缓慢游走的青金高光点
	var phase := fposmod(time * 0.44, 1.0)
	var glint := center + Vector2.from_angle(1.12 - phase * 2.24) * (radius * 0.96)
	canvas.glow(glint, 28.0, Color(0.55, 1.0, 0.96, sin(PI * phase) * 0.78))

static func draw_molt_shell(canvas, center: Vector2, radius: float, time: float):
	var h := radius * 1.92 * (1.0 + 0.03 * sin(time * 4.2))
	var w := h * 0.82
	var pos := center + Vector2(radius * 0.44, -4.0)
	_blit(canvas, "ward_barrier", pos, -0.05 + 0.04 * sin(time * 2.8), w, h, Vector2(0.55, 0.5), Color(1.0, 0.84, 0.46, 0.58))

static func draw_ground_shock(canvas, hero_pos: Vector2, progress: float, tint := Color("ff9742")):
	var u := clampf(progress, 0.0, 1.0)
	if u <= 0.0 or u >= 1.0:
		return
	var alpha := 1.0 - u
	var p := Vector2(hero_pos.x + 64.0 + u * 860.0, hero_pos.y - 14.0)
	canvas.glow(p, 128.0 * (0.7 + 0.5 * u), Color(tint.r, tint.g, tint.b, alpha * 0.62), 0.35)
	_blit(canvas, "shock_ring", p, 0.0, 220.0 + u * 160.0, 64.0 + u * 36.0, Vector2(0.5, 0.5), Color(tint.r, tint.g, tint.b, alpha * 0.92))
	_blit(canvas, "pierce_cone", p - Vector2(60.0, 18.0), -0.06, 260.0 * (0.8 + 0.4 * alpha), 110.0, Vector2(0.35, 0.5), Color(1.0, 0.92, 0.78, alpha * 0.95))

static func draw_hit_splatter(canvas, pos: Vector2, power: float, tint := Color.WHITE, rot := 0.0, size := 195.0):
	if power <= 0.02:
		return
	var p := clampf(power, 0.0, 1.0)
	var sz := size * (0.72 + 0.45 * (1.0 - p))
	_blit(canvas, "hit_splatter", pos, rot, sz, sz, Vector2(0.5, 0.5), Color(tint.r, tint.g, tint.b, clampf(p * 1.15, 0.0, 1.0)))

static func draw_vfx_particle(canvas, pt: Dictionary):
	var max_l := maxf(0.01, float(pt.get("max", 0.3)))
	var al := clampf(float(pt.get("life", 0.0)) / max_l, 0.0, 1.0)
	if al <= 0.01:
		return
	var p: Vector2 = pt.p
	var v: Vector2 = pt.get("v", Vector2.ZERO)
	var r := float(pt.get("r", 4.0)) * (0.55 + 0.55 * al)
	var c: Color = pt.get("c", Color.WHITE)
	var spd := v.length()
	if spd > 28.0:
		var dir := v / spd
		var n := dir.orthogonal()
		var tail := p - dir * clampf(spd * 0.055, r * 1.8, 28.0)
		var head := p + dir * (r * 1.2)
		var ink_pts := PackedVector2Array([head, p + n * (r + 1.4), tail, p - n * (r + 1.4)])
		canvas.draw_colored_polygon(ink_pts, Color(0.14, 0.07, 0.09, al * 0.75))
		var core_pts := PackedVector2Array([head, p + n * r, tail, p - n * r])
		canvas.draw_colored_polygon(core_pts, Color(c.r, c.g, c.b, al * 0.95))
	else:
		canvas.disk(p, r + 1.2, Color(0.14, 0.07, 0.09, al * 0.70))
		canvas.disk(p, r, Color(c.r, c.g, c.b, al * 0.95))
	canvas.glow(p, r * 2.6, Color(c.r, c.g, c.b, al * 0.38))
