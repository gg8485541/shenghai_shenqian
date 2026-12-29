extends RefCounted
# 每个片段只包含笔触和材质。方向、轨迹、大小及消散由战斗时间控制。
const ATLAS := "res://art/vfx/paint_fragments.png"
const RECTS := {
	"flame": Rect2(98, 43, 260, 350),
	"smoke": Rect2(507, 42, 274, 344),
	"drops": Rect2(886, 88, 311, 241),
	"ice": Rect2(109, 448, 211, 336),
	"metal": Rect2(484, 491, 276, 284),
	"steam": Rect2(960, 453, 188, 343),
	"spores": Rect2(77, 879, 291, 305),
	"relic": Rect2(474, 892, 294, 310),
	"sparks": Rect2(876, 925, 338, 211),
}
const INK := Color("27171b")
const LIGHT := Color("ffedca")
const COLD_CORE := Color("f3ffff")
const BRASS := Color("c5975a")
const PALETTE := {
	"fire": Color("df8852"), "blood": Color("b8424c"),
	"frost": Color("aecdd9"), "arc": Color("86cad2"),
	"blight": Color("a4ba7a"), "sacred": Color("e5c790"),
	"abyss": Color("a58bbd"), "steel": Color("bcae9d"),
}
static var atlas: Texture2D

static func ensure_atlas() -> bool:
	if atlas != null:
		return true
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(ATLAS)) != OK:
		return false
	img.fix_alpha_edges()
	img.generate_mipmaps()
	atlas = ImageTexture.create_from_image(img)
	return true

static func dark_edge_for(col: Color) -> Color:
	return col.darkened(0.68).lerp(INK, 0.45)

static func core_for(col: Color) -> Color:
	var is_cold := col.b >= col.r * 0.96
	return col.lerp(COLD_CORE if is_cold else LIGHT, 0.78 if is_cold else 0.80)

static func fragment(c: CanvasItem, key: String, pos: Vector2, angle: float, size: float, tint: Color, base := Transform2D.IDENTITY):
	if tint.a < 0.02 or size < 1.0 or not ensure_atlas():
		return
	var region: Rect2 = RECTS[key]
	var dims := region.size * (size / maxf(region.size.x, region.size.y))
	c.draw_set_transform_matrix(base * Transform2D(angle, pos))
	c.draw_texture_rect_region(atlas, Rect2(-dims * 0.5, dims), region, tint)
	c.draw_set_transform_matrix(base)

static func shard(c: CanvasItem, a: Vector2, b: Vector2, width: float, col: Color):
	if col.a < 0.015 or width < 0.25 or a.distance_squared_to(b) < 1.0:
		return
	var n := (b - a).normalized().orthogonal() * width
	var m := a.lerp(b, 0.26)
	c.draw_colored_polygon(PackedVector2Array([a, m + n, b, m - n]), col)

# 三层分色尖头笔触：深色边缘、饱和主体、较窄亮芯（源自 pressure_brush / 司闸官 C 版）
static func stroke3(c: CanvasItem, root: Vector2, tip: Vector2, width: float, col: Color, opacity := 1.0):
	if opacity <= 0.015 or width <= 0.1 or root.distance_squared_to(tip) < 2.0:
		return
	var a := clampf(opacity, 0.0, 1.0)
	var edge := dark_edge_for(col)
	var core := core_for(col)
	shard(c, root, tip, width * 1.28, Color(edge.r, edge.g, edge.b, a * 0.90))
	shard(c, root.lerp(tip, 0.02), tip, width, Color(col.r, col.g, col.b, a))
	shard(c, root.lerp(tip, 0.07), tip, width * 0.48, Color(core.r, core.g, core.b, a * 0.95))

# 沿任意折线构建无自交变宽丝滑条带（逐段凸四边形，永不触发三角化失败）
static func tapered_strip(c: CanvasItem, pts: PackedVector2Array, half_widths: PackedFloat32Array, col: Color):
	var n := pts.size()
	if n < 2 or half_widths.size() < n or col.a < 0.012:
		return
	var quad := PackedVector2Array()
	quad.resize(4)
	var prev_l := Vector2.ZERO
	var prev_r := Vector2.ZERO
	var has_prev := false
	for i in n - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var d := b - a
		if d.length_squared() < 0.04:
			continue
		var norm := d.normalized().orthogonal()
		var wa := maxf(0.0, half_widths[i])
		var wb := maxf(0.0, half_widths[i + 1])
		if wa <= 0.02 and wb <= 0.02:
			has_prev = false
			continue
		var la := a + norm * wa
		var ra := a - norm * wa
		var lb := b + norm * wb
		var rb := b - norm * wb
		# 若前后段夹角平滑则桥接拐角，避免尖角自交同时消除折点裂缝
		if has_prev and wa > 0.6:
			var join_l := (prev_l + la) * 0.5
			var join_r := (prev_r + ra) * 0.5
			if (join_l - join_r).length_squared() > 0.25:
				quad[0] = prev_l
				quad[1] = la
				quad[2] = ra
				quad[3] = prev_r
				if (quad[1] - quad[0]).cross(quad[2] - quad[0]) * (quad[2] - quad[0]).cross(quad[3] - quad[0]) > 0.0:
					c.draw_colored_polygon(quad, col)
		quad[0] = la
		quad[1] = lb
		quad[2] = rb
		quad[3] = ra
		c.draw_colored_polygon(quad, col)
		prev_l = lb
		prev_r = rb
		has_prev = true

# 弯曲变宽丝带（支持三层分色或单层纯色）
static func ribbon(c: CanvasItem, root: Vector2, tip: Vector2, bow: float, width: float, col: Color, opacity := 1.0, samples := 20, three_layer := true):
	if root.distance_squared_to(tip) < 9.0 or width <= 0.1 or opacity <= 0.015:
		return
	var a := clampf(opacity, 0.0, 1.0)
	var steps := clampi(samples, 4, 48)
	var normal := (tip - root).orthogonal().normalized()
	var center := PackedVector2Array()
	center.resize(steps + 1)
	var base_w := PackedFloat32Array()
	base_w.resize(steps + 1)
	for i in steps + 1:
		var f := float(i) / float(steps)
		var k := sin(f * PI)
		center[i] = root.lerp(tip, f) + normal * bow * k
		base_w[i] = width * maxf(0.0, k) * (0.50 + 0.90 * f)
	if not three_layer:
		tapered_strip(c, center, base_w, Color(col.r, col.g, col.b, a))
		return
	var edge := dark_edge_for(col)
	var core := core_for(col)
	var muls := [1.22, 1.0, 0.46]
	var cols := [Color(edge.r, edge.g, edge.b, a * 0.88), Color(col.r, col.g, col.b, a), Color(core.r, core.g, core.b, a * 0.94)]
	var layer_w := PackedFloat32Array()
	layer_w.resize(steps + 1)
	for layer in 3:
		var mul: float = muls[layer]
		for i in steps + 1:
			layer_w[i] = base_w[i] * mul
		tapered_strip(c, center, layer_w, cols[layer])

# 非对称扫掠月牙带：前沿饱满厚实，尾端顺滑拉尖收锋（用于刀光、冲击波、护膜能量弧）
static func sweep_crescent(c: CanvasItem, pos: Vector2, r: float, start: float, end: float, peak_w: float, col: Color, bias := 0.72, tail_feather := 0.0):
	if col.a < 0.015 or r < 1.0 or peak_w <= 0.1 or absf(end - start) < 0.01:
		return
	var span := absf(end - start)
	var steps := clampi(ceili(span * r / 8.0), 10, 44)
	var pts := PackedVector2Array()
	pts.resize(steps * 2)
	var b := clampf(bias, 0.15, 0.92)
	for k in steps + 1:
		var f := float(k) / float(steps)
		var ang := lerpf(start, end, f)
		var n := Vector2.from_angle(ang)
		var profile := 0.0
		if f <= b:
			var t := f / b
			profile = pow(t, 1.25) * (1.0 - 0.12 * (1.0 - t))
		else:
			var t := (1.0 - f) / maxf(0.01, 1.0 - b)
			profile = pow(maxf(0.0, t), 0.62)
		var w := peak_w * profile
		var r_out := r + w * 0.36
		var r_in := maxf(1.0, r - w * (0.64 + tail_feather * (1.0 - f)))
		pts[k] = pos + n * r_out
		if k > 0 and k < steps:
			pts[steps * 2 - k] = pos + n * r_in
	c.draw_colored_polygon(pts, col)

# 两端收锋，内外刃共享弧线。短碎弧只需要少量采样。
static func rim(c: CanvasItem, pos: Vector2, r: float, start: float, end: float, width: float, col: Color):
	if col.a < 0.02 or r < 1.0 or width <= 0.05 or absf(end - start) < 0.01:
		return
	var steps := clampi(ceili(absf(end - start) * r / 9.0), 7, 36)
	var pts := PackedVector2Array()
	pts.resize(steps * 2)
	for k in steps + 1:
		var f := float(k) / steps
		var n := Vector2.from_angle(lerpf(start, end, f))
		var w := width * pow(maxf(0.0, sin(f * PI)), 0.74) * 0.5
		pts[k] = pos + n * (r + w)
		if k > 0 and k < steps:
			pts[steps * 2 - k] = pos + n * (r - w)
	c.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	c.draw_polyline(pts, Color(col, col.a * 0.55), 0.85, true)

static func impact(c, pos: Vector2, col: Color, power: float, angle: float, debris: bool, flash: bool):
	var p := clampf(power, 0.0, 1.0)
	if p < 0.04:
		return
	var core := core_for(col)
	var u := 1.0 - p
	if flash:
		var fast := p * p
		c.glow(pos, 26.0 + 38.0 * p, Color(col.lerp(core, 0.42), 0.78 * fast))
		c.glow(pos, 11.0 + 14.0 * fast, Color(core, 0.92 * fast))
		var axis := Vector2.from_angle(angle + 0.25)
		var cross := axis.orthogonal()
		stroke3(c, pos - axis * (16.0 * p), pos + axis * (36.0 * p), 4.2 * fast, col, fast)
		shard(c, pos - cross * (10.0 * fast), pos + cross * (16.0 * fast), 2.1 * fast, Color(core, fast))
		sweep_crescent(c, pos, 12.0 + 26.0 * u, angle - 1.15, angle + 1.15, 7.5 * fast, Color(core, 0.72 * fast), 0.55)
	if debris:
		for i in 7:
			var spread := (float(i) - 3.0) * 0.42 + sin(float(i) * 4.7) * 0.25
			var n := Vector2.from_angle(angle + spread)
			var off := 6.0 + u * (28.0 + float(i % 3) * 12.0)
			var seg_len := (11.0 + float(i % 3) * 9.0) * (0.45 + 0.55 * p)
			shard(c, pos + n * off, pos + n * (off + seg_len), 1.85 * p, Color(core if i % 2 else col, p * 0.94))
		fragment(c, "sparks", pos + Vector2.from_angle(angle) * (16.0 + 10.0 * u), angle, 58.0 * (0.7 + 0.3 * p), Color(1, 1, 1, p * 0.92))

static func slash(c, pos: Vector2, p: float, size: float, rot: float, mirror: bool, col: Color, opacity: float):
	var cl := clampf(p, 0.0, 1.0)
	if cl <= 0.02 or opacity <= 0.02:
		return
	var u := 1.0 - cl
	var a := rot + (1.38 if mirror else -1.48) + 1.56 * (1.0 - cl * cl)
	var b := a + 2.48 - u * 0.52
	var r := clampf(size * 0.445, 44.0, 134.0)
	var alpha := clampf(cl * opacity, 0.0, 1.0)
	var peak_w := clampf(size * 0.145, 19.0, 42.0) * (0.58 + 0.42 * cl)
	var edge := dark_edge_for(col)
	var core := core_for(col)
	var mid_ang := lerpf(a, b, 0.72)
	var tip_ang := b - 0.14
	var tip := pos + Vector2.from_angle(tip_ang) * r
	# 1. 柔和能量扫掠辉光（沿前沿与刃尖，不糊脸）
	c.glow(pos + Vector2.from_angle(mid_ang) * (r * 0.96), peak_w * 1.9, Color(col, alpha * 0.36))
	c.glow(tip, 32.0 + 16.0 * cl, Color(col.lerp(core, 0.45), alpha * 0.58))
	# 2. 宽幅非对称厚涂刀光主体：深色墨边 -> 饱和主体 -> 内侧柔光带 -> 炽亮外刃锋
	sweep_crescent(c, pos, r - peak_w * 0.12, a, b, peak_w * 1.18, Color(edge, alpha * 0.88), 0.74, 0.15)
	sweep_crescent(c, pos, r - peak_w * 0.08, a + 0.04, b, peak_w * 0.92, Color(col, alpha * 0.95), 0.76, 0.12)
	sweep_crescent(c, pos, r + peak_w * 0.10, a + 0.22, b, peak_w * 0.40, Color(col.lerp(core, 0.55), alpha * 0.85), 0.80, 0.0)
	sweep_crescent(c, pos, r + peak_w * 0.22, a + 0.36, b + 0.02, maxf(3.2, peak_w * 0.15), Color(core, alpha), 0.82, 0.0)
	rim(c, pos, r + peak_w * 0.30, a + 0.58, b - 0.08, 1.8, Color(BRASS, alpha * 0.82))
	# 3. 尾迹剥离丝带与切线飞溅火星（保持丝滑拉丝感）
	for k in 3:
		var phase := clampf((u - 0.07 * k) * 1.55, 0.0, 1.0)
		var theta := lerpf(a, b, 0.24 + 0.28 * k) + phase * 0.28
		var rr := r - (0.09 + 0.065 * k) * r * (0.32 + phase * 0.75)
		sweep_crescent(c, pos, rr, theta - 0.72 + phase * 0.32, theta + 0.18, (6.5 + 3.5 * cl) * (1.0 - 0.18 * k), Color(col, alpha * 0.72 * (1.0 - 0.25 * phase)), 0.72)
		var dir := Vector2.from_angle(theta)
		var tan_dir := dir.orthogonal()
		var sp_root := pos + dir * (r + 2.0)
		var sp_tip := sp_root + dir * (6.0 + phase * 18.0) + tan_dir * (r * 0.20)
		shard(c, sp_root, sp_tip, 2.8 * cl, Color(core, alpha * sin(PI * phase)))
	# 4. 刀尖速度拉丝锐光
	var tip_tan := Vector2.from_angle(tip_ang).orthogonal()
	stroke3(c, tip - tip_tan * (26.0 * cl), tip + tip_tan * (18.0 * cl), 3.6 * cl, col, alpha * 0.88)

static func pierce(c, origin: Vector2, angle: float, p: float, length: float, col: Color, opacity: float):
	var cl := clampf(p, 0.0, 1.0)
	if cl <= 0.02 or opacity <= 0.02 or length < 8.0:
		return
	var u := 1.0 - cl
	var dir := Vector2.from_angle(angle)
	var n := dir.orthogonal()
	var tip := origin + dir * length * (0.80 + 0.20 * cl)
	var al := clampf(cl * opacity, 0.0, 1.0)
	var base := tip - dir * length * (0.48 + 0.48 * cl)
	var mid := base.lerp(tip, 0.52)
	var core := core_for(col)
	var edge := dark_edge_for(col)
	# 1. 沿枪轴能量气旋辉光
	c.glow(mid, length * 0.34, Color(col, al * 0.32), 0.38)
	c.glow(tip, 44.0 * (0.65 + 0.35 * cl), Color(col.lerp(core, 0.5), al * 0.62))
	# 2. 三层分色突刺光锥（宽阔矛身收锋至尖端）
	stroke3(c, base, tip, clampf(length * 0.042, 11.0, 19.0) * cl, col, al)
	# 3. 双股螺旋气浪丝带（司闸官 C 版贯穿感）
	for side in [-1.0, 1.0]:
		var bow: float = side * (16.0 + 18.0 * u)
		var r_start: Vector2 = base + n * side * (14.0 + 14.0 * u)
		var r_tip: Vector2 = tip - dir * (12.0 + 8.0 * u) + n * side * 3.0
		ribbon(c, r_start, r_tip, bow, 6.2 * cl, col, al * 0.88, 16, true)
		# 高速切风细针（不越过矛尖）
		for j in 2:
			var trail_head: Vector2 = tip - dir * length * (0.10 + 0.18 * j + 0.18 * u) + n * side * (13.0 + 9.0 * j + 10.0 * u)
			var trail_tail: Vector2 = trail_head - dir * length * 0.22
			shard(c, trail_tail, trail_head, 2.8 * cl, Color(col, al * 0.82))
			shard(c, trail_tail.lerp(trail_head, 0.4), trail_head, 1.2 * cl, Color(core, al * 0.95))
	# 4. 沿轴套环冲击波（透视压扁，呈现突破音障感）
	for k in 2:
		var frac := 0.26 + 0.34 * float(k) - u * 0.12
		var ring_pos := tip - dir * (length * clampf(frac, 0.08, 0.72))
		var ring_r := (18.0 + 14.0 * float(k) + 22.0 * u)
		c.draw_set_transform(ring_pos, angle, Vector2(0.32, 1.0))
		sweep_crescent(c, Vector2.ZERO, ring_r, -1.65, 1.65, 7.0 * cl, Color(edge, al * 0.75), 0.5)
		sweep_crescent(c, Vector2.ZERO, ring_r, -1.55, 1.55, 4.4 * cl, Color(core, al * 0.92), 0.5)
	c.draw_set_transform(Vector2.ZERO)

static func burst(c, pos: Vector2, power: float, col: Color, size: float, debris: bool, flash: bool, opacity: float, elem: String):
	var p := clampf(power, 0.0, 1.0)
	var u := 1.0 - p
	var al := clampf(p * opacity, 0.0, 1.0)
	if al < 0.025:
		return
	var expand := 1.0 - p * p * p
	var rad := size * (0.20 + 0.36 * expand)
	var edge := dark_edge_for(col)
	var core := core_for(col)
	var tone := col.lerp(core, 0.22)
	var hot := clampf(1.0 - u / 0.42, 0.0, 1.0) * al
	# 1. 体积光晕底层（高亮先退）
	c.glow(pos, rad * 1.42, Color(col, al * (0.54 if flash else 0.22)))
	if flash and hot > 0.02:
		c.glow(pos, rad * 0.68, Color(core, hot * 0.84))
	if debris and elem in ["fire", "blood", "sacred", "abyss"]:
		var core_key := "flame" if elem in ["fire", "sacred"] else ("drops" if elem == "blood" else "smoke")
		fragment(c, core_key, pos + Vector2(0.0, -rad * 0.10), u * 0.6, rad * 1.05 * (0.55 + 0.45 * p), Color(col.lerp(Color.WHITE, 0.55), al * 0.72))
	# 2. 宽幅扫掠冲击波月牙（替代原版 6 段细圆弧）
	for j in 3:
		var a := j * TAU / 3.0 + u * 0.65
		var span := 1.65 - u * 0.32
		var w := clampf(size * 0.068, 12.0, 24.0) * (0.35 + 0.65 * p)
		sweep_crescent(c, pos, rad, a, a + span, w * 1.24, Color(edge, al * 0.86), 0.70)
		sweep_crescent(c, pos, rad, a + 0.05, a + span, w * 0.90, Color(tone, al * 0.92), 0.74)
		sweep_crescent(c, pos, rad + w * 0.18, a + 0.24, a + span, maxf(2.6, w * 0.30), Color(core, al * 0.96), 0.78)
	# 3. 爆心瞬态放射尖芒（前 40% 生命周期先收束，让位给烟尘与元素碎片）
	if hot > 0.02:
		var ray_cnt := 8 if debris else 4
		for j in ray_cnt:
			var ang := j * TAU / float(ray_cnt) + sin(float(j) * 5.3) * 0.22
			var d := Vector2.from_angle(ang)
			var r_len := rad * (0.72 + 0.38 * fposmod(sin(float(j) * 19.3) * 43.1, 1.0))
			stroke3(c, pos + d * (rad * 0.12), pos + d * r_len, (5.5 + float(j % 3) * 2.2) * hot, col, hot)
	if not debris:
		return
	# 4. 元素体积羽焰/冰晶/血珠/孢雾 + 冷却上升烟团
	var key: String = {"fire": "flame", "blood": "drops", "sacred": "relic", "frost": "ice", "blight": "spores", "abyss": "smoke", "arc": "sparks"}.get(elem, "metal")
	var frag_tint := Color(1, 1, 1, al * 0.94)
	if elem in ["abyss", "arc", "frost"]:
		frag_tint = Color(col.lerp(Color.WHITE, 0.55), al * 0.94)
	for k in 12:
		var ang := 2.4 * float(k) + u * 0.18
		var n := Vector2.from_angle(ang)
		var dist := rad * (0.58 + 0.08 * float(k % 6))
		var at := pos + n * dist
		# 方向性火星拉丝
		shard(c, at, at + n * ((10.0 + 9.0 * float(k % 4)) * (0.4 + 0.6 * p)), 1.6 + float(k % 3) * 0.7, Color(core if k % 2 else col, al * 0.95))
		if k % 2 == 0:
			var part := key if k % 6 != 0 else "metal"
			var rot := ang + 0.85 + u * (1.3 if k % 4 else -1.3)
			var fsz := (48.0 + float(k % 5) * 9.0) * (0.45 + 0.55 * p) + 14.0
			fragment(c, part, at + Vector2(0.0, 34.0 * u * u), rot, fsz, frag_tint)
		if k % 4 == 0:
			var sm_col := Color(col.lerp(Color(0.88, 0.82, 0.76), 0.72), al * 0.58)
			fragment(c, "smoke", at - Vector2(0.0, 44.0 * u), u * 0.9 + float(k), 58.0 + 76.0 * u, sm_col)

static func ward(c, center: Vector2, radius: float, t: float, pulse: float, col: Color):
	var pos := center + Vector2(radius * 0.065, 0.0)
	var r := radius * 0.78
	var alpha := 0.84 + 0.06 * sin(t * 3.1)
	var edge := dark_edge_for(col)
	var core := core_for(col)
	var p_clamp := clampf(pulse, 0.0, 1.0)
	# 1. 柔和外弧半透明能量护膜内层（保留角色中心通透）
	c.glow(pos + Vector2(r * 0.86, 0.0), r * 0.58, Color(col, 0.22 + p_clamp * 0.28), 1.45)
	for side in [-1.0, 1.0]:
		var s_end: float = 1.08 * side
		# 宽幅半透明能量膜带
		sweep_crescent(c, pos, r - 6.0, s_end, 0.01 * side, 26.0 + p_clamp * 12.0, Color(col, 0.22 + p_clamp * 0.16), 0.78)
		# 三层厚涂弧刃护边
		sweep_crescent(c, pos, r, s_end, 0.01 * side, 12.5, Color(edge, alpha * 0.90), 0.74)
		sweep_crescent(c, pos, r, s_end * 0.98, 0.01 * side, 7.2, Color(col.lerp(core, 0.18), alpha * 0.96), 0.76)
		sweep_crescent(c, pos, r + 4.5, s_end * 0.90, 0.02 * side, 2.8, Color(core, alpha), 0.80)
		# 流动护膜光泽涟漪
		var wave_a: float = side * fposmod(t * 0.72, 0.92)
		sweep_crescent(c, pos, r + 2.0, wave_a, wave_a + side * 0.34, 4.2, Color(core, alpha * 0.78), 0.65)
		for k in 3:
			var dir := Vector2.from_angle((0.20 + 0.28 * float(k)) * side)
			fragment(c, "relic", pos + dir * r, dir.angle() + 2.46, r * 0.14, Color(1, 1, 1, alpha * 0.92))
	# 2. 正面焦点圣徽与格挡扩散波
	var h := pos + Vector2(r, 0.0)
	c.glow(h, 24.0 + p_clamp * 36.0, Color(col.lerp(core, 0.35), 0.38 + p_clamp * 0.42))
	if p_clamp > 0.04:
		var rip_r := r + 8.0 + (1.0 - p_clamp) * 26.0
		sweep_crescent(c, pos, rip_r, -0.78 * p_clamp, 0.78 * p_clamp, 7.5 * p_clamp, Color(core, p_clamp * 0.88), 0.5)
	var w := r * 0.064
	shard(c, h + Vector2(0.0, -w), h + Vector2(0.0, 2.0 * w), w, edge)
	shard(c, h + Vector2(0.0, -w), h + Vector2(0.0, 1.75 * w), w * 0.78, BRASS)
	shard(c, h + Vector2(0.0, -w * 0.72), h + Vector2(0.0, w), w * 0.48, core)
