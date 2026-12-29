extends RefCounted
const Brush = preload("res://combat_brush.gd")

func envelope(t, a, b, c, d):
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))

const CYAN = Color("48caff")
const PEARL = Color("f3ffff")
const HOT = Color("ff4831")
const FLARE = Color("ffc36a")
const MINT = Color("57f7b6")
const LILAC = Color("b59bff")

func h(i) -> float:
	return fposmod(sin(i * 73.173 + 21.135) * 43651.12, 1.0)

func noise(i, t):
	var n = floor(t)
	return lerpf(h(i + n * 5.316), h(i + (n + 1) * 5.316), smoothstep(n, n + 1, t)) * 2.0 - 1.0

func star(c, v, col, r, a, angle):
	if a < 0.01 or r <= 0.5:
		return
	var core := Brush.core_for(col)
	c.glow(v, r * 2.4, Color(col, 0.56 * a))
	c.glow(v, r * 0.56, Color(core, 0.94 * a))
	for i in 4:
		var d = Vector2.from_angle(angle + PI * 0.5 * i)
		Brush.shard(c, v - d * 4.0, v + d * r * (0.55 if i % 2 else 1.15), r * 0.075, Color(core, a))

func sparks(c, v, t, col, count, p, dir, spread, speed, gravity = 300.0):
	var core := Brush.core_for(col)
	for i in count:
		var u = t - h(i + 6.1) * 0.11
		var life = 0.18 + h(i + 4.1) * 0.54
		if u < 0.0 or u > life:
			continue
		var vel = Vector2.from_angle(dir + spread * (h(i * 3.0) - 0.5)) * speed * (0.24 + h(i + 0.34))
		var end = v + vel * u + Vector2(0.0, gravity * u * u)
		var a = p * (1.0 - smoothstep(life * 0.23, life, u))
		var tail = (vel + Vector2(0.0, 2.0 * gravity * u)) * (0.012 + 0.068 * h(7.0 * i)) * (1.0 - u / life)
		Brush.shard(c, end - tail, end + tail * 0.12, 2.1 + h(i) * 2.2, Color(col, a * 0.78))
		Brush.shard(c, end - tail * 0.78, end, 1.35, Color(core, a))
		c.glow(end, 13.0, Color(col, a * 0.64))

func _elem_electric_colors(col: Color) -> Array:
	# [outer_glow, dark_sheath, vibrant_body, hot_core]
	var is_default := col.is_equal_approx(CYAN) or (col.b > 0.78 and col.g > 0.68 and col.r < 0.56)
	if is_default:
		return [Color("268fff"), Color("0b3678"), Color("5be2ff"), Color("f4ffff")]
	var outer := col.lightened(0.08)
	var sheath := Brush.dark_edge_for(col)
	var body := col.lerp(Color.WHITE, 0.22)
	var core := Brush.core_for(col)
	return [outer, sheath, body, core]

# 递归中点位移：产出真实高压电折角（非平滑正弦波），两端锁死在起止点
func _lightning_path(start: Vector2, finish: Vector2, segments: int, amp: float, seed_val: float, step_id: float) -> PackedVector2Array:
	var n := maxi(4, segments)
	var pts := PackedVector2Array()
	pts.resize(n + 1)
	var delta := finish - start
	var normal := delta.normalized().orthogonal() if delta.length_squared() > 0.25 else Vector2.UP
	var disp := PackedFloat32Array()
	disp.resize(n + 1)
	disp[0] = 0.0
	disp[n] = 0.0
	# 逐倍频中点位移（4..64），模拟高压击穿空气的尖锐分形折线
	var stride := n
	var scale := amp
	var oct := 0
	while stride >= 2:
		var half := stride >> 1
		for i in range(half, n, stride):
			var base := (disp[i - half] + disp[i + half]) * 0.5
			var r: float = h(seed_val * 19.7 + step_id * 31.3 + float(i) * 7.13 + float(oct) * 53.9) * 2.0 - 1.0
			# 锐化分布并在高频倍频保留更多折刺，产出真实高压电击穿折角
			var sharp := signf(r) * pow(absf(r), 0.62)
			disp[i] = base + sharp * scale
		stride = half
		scale *= 0.60
		oct += 1
	for i in n + 1:
		var f := float(i) / float(n)
		var env := pow(maxf(0.0, sin(PI * f)), 0.56)
		pts[i] = start + delta * f + normal * (disp[i] * env)
	return pts

func _draw_plasma_bolt_strip(c, pts: PackedVector2Array, base_half_w: float, a: float, pal: Array, detailed: bool, seed_val: float):
	var n := pts.size()
	if n < 2 or a <= 0.015:
		return
	var hw := PackedFloat32Array()
	hw.resize(n)
	for i in n:
		var f := float(i) / float(n - 1)
		# 电弧沿程自然粗细呼吸：起止端略收尖，中间伴随高压节点鼓胀
		var taper := 0.36 + 0.64 * pow(maxf(0.0, sin(PI * f)), 0.35)
		var crackle := 0.76 + 0.44 * h(float(i) * 5.7 + seed_val)
		hw[i] = base_half_w * taper * crackle
	var outer: Color = pal[0]
	var sheath: Color = pal[1]
	var body: Color = pal[2]
	var core: Color = pal[3]
	var w_layer := PackedFloat32Array()
	w_layer.resize(n)
	if detailed:
		# 紧致高对比深色电离边（避免宽硬边蓝带，宽光晕改由柔和径向 glow 负责）
		for i in n:
			w_layer[i] = hw[i] * 1.62
		Brush.tapered_strip(c, pts, w_layer, Color(sheath.r, sheath.g, sheath.b, a * 0.64))
	# 锐利高饱和电浆主体
	for i in n:
		w_layer[i] = hw[i] * 1.08
	Brush.tapered_strip(c, pts, w_layer, Color(body.r, body.g, body.b, a * 0.96))
	# 极亮电离针尖白芯
	for i in n:
		w_layer[i] = maxf(0.7, hw[i] * 0.48)
	Brush.tapered_strip(c, pts, w_layer, Color(core.r, core.g, core.b, a))

# 高压分形闪电：20Hz 折角跳变 + 前一帧电离残影 + 变宽电浆带 + 尖锐分叉 + 起止电晕火花
func bolt(c, start, finish, t, a, size, seed, detail = true, col = CYAN):
	var delta: Vector2 = finish - start
	var dist := delta.length()
	if dist < 2.0 or a <= 0.015:
		return PackedVector2Array([start, finish])
	var pal := _elem_electric_colors(col)
	var outer: Color = pal[0]
	var body: Color = pal[2]
	var core: Color = pal[3]
	var is_main: bool = float(size) > 0.6
	# 64 段保证兼容 tools/vfx_lab/effects.gd 的 main[18+19*i] 索引且为 2 的幂次
	var n := (64 if detail else 32) if is_main else 16
	var reach := clampf(dist / 310.0, 0.14, 1.15) if is_main else clampf(dist / 170.0, 0.25, 0.85)
	var amp: float = (44.0 if is_main else 26.0) * float(size) * reach
	# ~20Hz 高压跳变频率，带来真实“啪啦”放电节奏而非顺滑正弦扭动
	var snap_rate := 20.0 if is_main else 24.0
	var snap_id: float = floorf(float(t) * snap_rate + float(seed) * 3.17)
	var pts := _lightning_path(start, finish, n, amp, float(seed), snap_id)
	var base_w: float = (3.4 if is_main else 1.8) * float(size)
	# 1. 电离空气光晕带 + 地面电光倒影（柔光用径向 glow，无硬边色带）
	if is_main and detail:
		for i in range(0, n + 1, 5):
			c.glow(pts[i], 52.0 * float(size), Color(outer, 0.34 * float(a)))
		var mid_pt: Vector2 = start.lerp(finish, 0.5)
		c.glow(mid_pt + Vector2(0.0, 128.0), clampf(dist * 0.45, 90.0, 260.0), Color(outer, 0.20 * float(a)), 0.16)
	# 2. 前一拍纤细电离残影（Ghost Afterimage：纤细锐利，增强高频闪烁感）
	if detail and is_main:
		var prev_pts := _lightning_path(start, finish, 32, amp * 0.96, float(seed), snap_id - 1.0)
		var g_hw := PackedFloat32Array()
		g_hw.resize(prev_pts.size())
		for i in prev_pts.size():
			var f := float(i) / float(prev_pts.size() - 1)
			g_hw[i] = base_w * 0.65 * pow(maxf(0.0, sin(PI * f)), 0.45)
		Brush.tapered_strip(c, prev_pts, g_hw, Color(outer.r, outer.g, outer.b, float(a) * 0.42))
	# 3. 主电浆多边形带（宽辉光 + 深边 + 电浆主体 + 炽白核心）
	_draw_plasma_bolt_strip(c, pts, base_w, a, pal, detail, seed + snap_id)
	if not detail:
		return pts
	if not is_main:
		return pts
	var dir := delta / dist
	var normal := dir.orthogonal()
	# 4. 缠绕主干的高频副细电丝（暗黑/阴阳师标志性的双股交错电流感）
	var wrap_pts := _lightning_path(start, finish, 32, amp * 1.18, seed + 17.3, snap_id + 0.5)
	var wrap_hw := PackedFloat32Array()
	wrap_hw.resize(wrap_pts.size())
	for i in wrap_pts.size():
		var f := float(i) / float(wrap_pts.size() - 1)
		wrap_hw[i] = base_w * 0.46 * sin(PI * f)
	Brush.tapered_strip(c, wrap_pts, wrap_hw, Color(body.r, body.g, body.b, a * 0.72))
	for i in wrap_pts.size():
		wrap_hw[i] *= 0.45
	Brush.tapered_strip(c, wrap_pts, wrap_hw, Color(core.r, core.g, core.b, a * 0.85))
	# 5. 多级尖锐收锋树状分叉电弧（主分叉 + 次级针尖分叉）
	for i in range(6, n - 5, 9):
		var peak := pow(0.5 + 0.5 * sin(float(t) * 19.0 + float(i) * 1.7 + float(seed)), 1.4)
		if peak * float(a) < 0.08:
			continue
		var branch_side := 1.0 if int(i + int(snap_id)) % 2 == 0 else -1.0
		var b_dir := (dir * 0.62 + normal * branch_side * (0.68 + 0.48 * h(float(i) + snap_id))).normalized()
		var b_len: float = (58.0 + 54.0 * h(float(i) * 2.3 + snap_id)) * reach * float(size)
		var b_pts := _lightning_path(pts[i], pts[i] + b_dir * b_len, 8, 17.0 * float(size) * reach, float(seed) + float(i), snap_id)
		var b_hw := PackedFloat32Array()
		b_hw.resize(b_pts.size())
		for k in b_pts.size():
			var kf := float(k) / float(b_pts.size() - 1)
			b_hw[k] = base_w * 0.56 * (1.0 - kf * 0.92)
		Brush.tapered_strip(c, b_pts, b_hw, Color(body.r, body.g, body.b, float(a) * peak * 0.90))
		for k in b_pts.size():
			b_hw[k] *= 0.45
		Brush.tapered_strip(c, b_pts, b_hw, Color(core.r, core.g, core.b, float(a) * peak * 0.98))
		# 次级小电叉
		var sub_root := b_pts[4]
		var sub_dir := b_dir.rotated(branch_side * 0.58)
		var sub_pts := _lightning_path(sub_root, sub_root + sub_dir * (b_len * 0.48), 4, 8.0 * float(size), float(seed) + float(i) * 3.1, snap_id)
		var sub_hw := PackedFloat32Array([base_w * 0.28, base_w * 0.22, base_w * 0.16, base_w * 0.10, 0.25])
		Brush.tapered_strip(c, sub_pts, sub_hw, Color(core.r, core.g, core.b, float(a) * peak * 0.85))
		c.glow(pts[i], 32.0 * float(size), Color(outer, 0.46 * float(a) * peak))
	# 6. 沿主干疾驰的高压电流团（增强动态击穿感）
	var pulse_idx := int(fposmod(t * 3.4 + seed * 0.13, 1.0) * float(n - 6)) + 3
	var surge_pts := PackedVector2Array()
	var surge_hw := PackedFloat32Array()
	for k in range(maxi(0, pulse_idx - 5), mini(n, pulse_idx + 4)):
		surge_pts.append(pts[k])
		var dist_k := absf(float(k - pulse_idx)) / 5.0
		surge_hw.append(base_w * 1.15 * maxf(0.1, 1.0 - dist_k))
	Brush.tapered_strip(c, surge_pts, surge_hw, Color(core.r, core.g, core.b, a * 0.95))
	c.glow(pts[pulse_idx], 46.0 * size, Color(outer, a * 0.68))
	# 7. 起止点电晕火花（小范围尖芒与游离电花）
	c.glow(start, 34.0 * size, Color(outer, a * 0.52))
	c.glow(finish, 52.0 * size, Color(outer, a * 0.64))
	for k in 4:
		var sp_ang := dir.angle() + PI + (float(k) - 1.5) * 0.68 + sin(snap_id * 3.1 + float(k)) * 0.25
		var sp_d := Vector2.from_angle(sp_ang)
		var sp_len: float = (16.0 + 18.0 * h(float(k) * 4.1 + snap_id)) * float(size)
		Brush.shard(c, finish + sp_d * 4.0, finish + sp_d * sp_len, 1.8 * size, Color(core, a * 0.90))
	return pts

# 体积化高能光束（复眼灼线 / 圣光定罪 / 鹰眼狙击 / 千眼弹射共用）
func beam(c, src: Vector2, dst: Vector2, t: float, p: float, col: Color, width_scale := 1.0, detail := true, flash := true):
	var cl := clampf(p, 0.0, 1.0)
	if cl <= 0.015 or src.distance_squared_to(dst) < 9.0:
		return
	var delta := dst - src
	var dist := delta.length()
	var dir := delta / dist
	var n := dir.orthogonal()
	var edge := Brush.dark_edge_for(col)
	var core := Brush.core_for(col)
	var pulse := 0.88 + 0.12 * sin(t * 36.0)
	var w := (5.2 + 5.8 * cl) * width_scale * pulse
	# 构建沿程采样点（起止端略微收束，中段带微妙能量脉动）
	var segs := 14 if detail else 6
	var pts := PackedVector2Array()
	pts.resize(segs + 1)
	var hw := PackedFloat32Array()
	hw.resize(segs + 1)
	for i in segs + 1:
		var f := float(i) / float(segs)
		var wave := sin(f * 18.0 - t * 28.0) * 1.4 * width_scale if detail else 0.0
		pts[i] = src.lerp(dst, f) + n * wave * sin(PI * f)
		var end_taper := smoothstep(0.0, 0.08, f) * smoothstep(0.0, 0.06, 1.0 - f)
		hw[i] = w * (0.48 + 0.52 * end_taper)
	var w_buf := PackedFloat32Array()
	w_buf.resize(segs + 1)
	if detail:
		# 宽幅柔光外鞘
		for i in segs + 1:
			w_buf[i] = hw[i] * 2.9
		Brush.tapered_strip(c, pts, w_buf, Color(col.r, col.g, col.b, cl * (0.24 if flash else 0.14)))
		# 深色轮廓衬底
		for i in segs + 1:
			w_buf[i] = hw[i] * 1.42
		Brush.tapered_strip(c, pts, w_buf, Color(edge.r, edge.g, edge.b, cl * 0.72))
	# 高饱和能量束主体
	for i in segs + 1:
		w_buf[i] = hw[i] * 0.96
	Brush.tapered_strip(c, pts, w_buf, Color(col.r, col.g, col.b, cl * 0.92))
	# 炽白核心射线
	for i in segs + 1:
		w_buf[i] = maxf(1.2, hw[i] * 0.42)
	Brush.tapered_strip(c, pts, w_buf, Color(core.r, core.g, core.b, cl))
	# 沿光束高速流窜的能量丝带与聚焦环
	if detail:
		var stream_cnt := clampi(int(dist / 58.0), 4, 11)
		for i in stream_cnt:
			var f := fposmod(t * 2.4 + h(float(i) * 3.7), 1.0)
			var lateral := sin(float(i) * 5.7 + t * 11.0) * sin(PI * f) * (10.0 * width_scale)
			var head := src.lerp(dst, f) + n * lateral
			var tail := head - dir * minf(68.0 * width_scale, f * dist * 0.55)
			Brush.shard(c, tail, head, 2.2 * width_scale * cl, Color(core, sin(PI * f) * cl * 0.90))
		# 发射口聚能细环
		c.draw_set_transform(src + dir * (10.0 * width_scale), dir.angle(), Vector2(0.36, 1.0))
		Brush.sweep_crescent(c, Vector2.ZERO, 20.0 * width_scale * (0.65 + 0.35 * cl), t * 4.0, t * 4.0 + 3.4, 4.2 * cl, Color(core, cl * 0.85), 0.72)
		c.draw_set_transform(Vector2.ZERO)
	# 起止点焦斑与受击溅射
	if flash:
		star(c, src, col, 24.0 * width_scale * cl, cl * 0.88, dir.angle() + 0.12)
		star(c, dst, col, 36.0 * width_scale * cl, cl * 0.95, dir.angle() - 0.7)
		c.glow(dst, 64.0 * width_scale, Color(col, cl * 0.44))
	if detail:
		for i in 6:
			var sp_a := dir.angle() + PI + (float(i) - 2.5) * 0.42 + sin(t * 18.0 + float(i)) * 0.2
			var sp_d := Vector2.from_angle(sp_a)
			var sp_len := (20.0 + 32.0 * h(float(i) * 2.1 + floorf(t * 16.0))) * width_scale * cl
			Brush.shard(c, dst, dst + sp_d * sp_len, 2.8 * width_scale * cl, Color(core if i % 2 else col, cl * 0.90))

func explosion(c, dst, age, strength, detail = true, flash = true, opacity = 1.0):
	if age < 0 or age > 2.0:
		return
	var pressure = 1.0 - exp(-7.0 * age)
	for i in (13 if detail else 4):
		var prev = dst
		for k in range(0, 7, 1 if detail else 3):
			var phase = i * 2.4 + h(i + k) * 0.19
			var v = dst + Vector2(cos(phase), sin(phase) * 0.26) * (k + 1) * 31.0 * pressure * strength
			var a = opacity * strength * (1.0 - k / 7.0) * (1.0 - smoothstep(0.36, 1.86, age))
			if detail:
				c.ln(prev, v, Color(Color("451f1d"), a), 7.0)
			c.ln(prev, v, Color(FLARE, a), 2.4)
			prev = v
	c.glow(dst, 340.0 * strength, Color(HOT, opacity * strength * 0.77 * (1.0 - smoothstep(0.18, 1.31, age))), 0.22)
	for i in (3 if age < 0.55 else 0):
		var r = (240.0 + i * 64.0) * pressure * strength
		c.draw_set_transform(dst, 0.0, Vector2(1.0, 0.18))
		Brush.sweep_crescent(c, Vector2.ZERO, r, 0.2 + i * 2.0, 2.92 + i * 2.0, 18.0, Color(FLARE, 0.85 * opacity * (1.0 - smoothstep(0.04, 0.55, age))), 0.74)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in (17 if detail else 0):
		var sign_x = -1 if i % 2 == 0 else 1
		var offset = Vector2(sign_x * (125.0 + 179.0 * h(i)) * pressure, -age * 52.0 * h(i))
		Brush.fragment(c, "smoke", dst + offset * strength, i * 2.4, (52.0 + 75.0 * h(i + 0.7)) * pressure, Color(0.85, 0.67, 0.52, 0.73 * opacity * strength * (1.0 - smoothstep(0.12, 1.04, age))))
	for i in (14 if detail else 3):
		var u = age - 0.08 - 0.27 * h(i)
		if u < 0.0:
			continue
		var a = opacity * envelope(u, 0.0, 0.15, 0.41 + h(i + 0.6) * 0.2, 0.98 + h(i * 8.0) * 0.54)
		var drift = Vector2((h(i + 3.0) * 2.0 - 1.0) * (99.0 + u * 119.0), -55.0 - (112.0 + h(4.0 * i) * 147.0) * u)
		var pos = dst + drift * strength
		Brush.fragment(c, "smoke", pos, sin(i * 62.0) * 0.62, (94.0 + 123.0 * h(i + 2.0)) * strength * (0.58 + 0.58 * u), Color(0.56, 0.39, 0.36, a * 0.78))
		if u > 0.28:
			var peel = Vector2(sin(i * 17.0) * 98.0, -121.0) * (u - 0.28) * strength
			Brush.fragment(c, "smoke", pos + peel, i * 0.64, 97.0 * strength, Color(0.98, 0.78, 0.59, a * 0.75 * smoothstep(0.28, 0.47, u)))
		if u > 0.43:
			Brush.fragment(c, "smoke", pos + Vector2(42.0 * sin(i), -68.0 * u), i, 75.0, Color(0.8, 0.65, 0.56, a * 0.5))
	for i in (15 if detail else 5):
		var u = age - 0.115 * h(i)
		if u < 0.0 or u > 0.77:
			continue
		var a = opacity * envelope(u, 0.0, 0.06, 0.14, 0.38 + 0.39 * h(i + 1.2))
		if a < 0.01:
			continue
		var d = Vector2.from_angle(-PI * 0.5 + sin(i * 7.0) * 1.17)
		var v = dst + d * (45.0 + 167.0 * h(i + 1.0)) * strength * (1.0 - exp(-11.0 * u)) + Vector2(0.0, -u * 117.0 * strength)
		var size = strength * (111.0 + h(i * 0.5) * 154.0) * pow(a, 0.45)
		if a > 0.05:
			Brush.fragment(c, "flame", v - d * size * 0.14, d.angle() + PI * 0.5 - u * 0.6, size * 0.83, Color(1.0, 0.49, 0.24, a * 0.8))
			c.glow(v - d * size * 0.22, size * 0.32, Color(FLARE, a * 0.66))
		Brush.fragment(c, "flame", v, d.angle() + PI * 0.5 + u * sin(i) * 0.85, size, Color(1.0, 0.72 + 0.27 * a, 0.56, a))
		c.glow(v, size * 0.47, Color(HOT, a * 0.44))
	var hot = opacity * strength * (1.0 - smoothstep(0.09, 0.5, age)) * (1.0 if flash else 0.17)
	var core = dst + Vector2(0.0, -51.0 * strength)
	c.glow(core, 164.0, Color(FLARE, 0.83 * hot))
	for i in ((22 if detail else 6) if hot > 0.005 else 0):
		var d = Vector2.from_angle(-0.10 - 2.91 * h(i))
		var v = core + d * (48.0 + 173.0 * h(i + 0.51)) * pressure * strength
		Brush.shard(c, core - d * 9.0, v, 8.0 + h(i) * 18.0, Color(Color("ff7930"), hot))
		Brush.shard(c, core, v.lerp(core, 0.24), 6.0 + h(i) * 7.0, Color(Color("ffe898"), hot))
	c.glow(core, 83.0, Color(PEARL, hot))
	for i in (31 if detail else 0):
		var d = Vector2.from_angle(-0.1 - h(i) * 2.94)
		var u = age - 0.04 * h(i)
		if u <= 0.0 or u > 0.94:
			continue
		var v = dst + d * ((205.0 + 447.0 * h(i + 4.0)) * u) * strength + Vector2(0.0, 485.0 * u * u)
		if v.y > dst.y + 4.0:
			continue
		var col = FLARE.lerp(Color("4d2f32"), smoothstep(0.09, 0.49, u))
		Brush.shard(c, v, v + Vector2.from_angle(i + u * 10.0) * (6.0 + h(i * 4.0) * 16.0), 4.0, Color(col, opacity * (1.0 - smoothstep(0.38, 0.91, u))))
	if detail:
		sparks(c, dst, age, FLARE, 48, strength * opacity, -PI * 0.5, 2.93, 652.0 * strength, 470.0)
		sparks(c, dst + Vector2(0.0, -78.0 * strength), age - 0.17, FLARE, 26, strength * opacity, -PI * 0.5, 2.83, 430.0 * strength, 335.0)
	if flash:
		star(c, dst + Vector2(0.0, -68.0 * strength), FLARE, 157.0 * strength, opacity * (1.0 - smoothstep(0.04, 0.25, age)), -0.18)

func heal(c, foot, t, p, front, scale = 1.0, detail = true, col = MINT):
	var origin = foot
	var edge := Brush.dark_edge_for(col)
	var core := Brush.core_for(col)
	c.draw_set_transform(origin, 0.0, Vector2.ONE * scale)
	foot = Vector2.ZERO
	if not front:
		c.glow(foot, 298.0, Color(col, 0.54 * p), 0.19)
		c.glow(foot + Vector2(0.0, -227.0), 258.0, Color(col, 0.24 * p), 1.28)
		c.draw_set_transform(origin, 0.0, Vector2(1.0, 0.2) * scale)
		for i in range(0, 5, 1 if detail else 2):
			var angle = i * 1.3 + t * 1.3
			Brush.sweep_crescent(c, Vector2.ZERO, 194.0 + 12.0 * sin(t * 5.0 + i), angle, angle + 1.28, 10.0, Color(col, p), 0.72)
			Brush.sweep_crescent(c, Vector2.ZERO, 164.0, angle - 0.31, angle + 0.58, 5.2, Color(core, p), 0.74)
		c.draw_set_transform(origin, 0.0, Vector2.ONE * scale)
	var strands = 6 if scale >= 0.9 else 3
	var steps = 54 if detail else 22
	for i in strands:
		# 连续丝带绘制前后半周螺旋，靠近角色躯干中心柔和降亮不遮挡轮廓
		var seg_pts := PackedVector2Array()
		var seg_hw := PackedFloat32Array()
		var seg_a := 0.0
		var seg_cnt := 0
		for k in steps + 1:
			var u = float(k) / float(steps)
			var a = 5.2 * u - t * 3.6 + i * TAU / float(strands) + 0.12 * sin(t * 3.4 + 8.0 * u + i)
			var radius = (184.0 - 45.0 * u + 22.0 * sin(a * 2.0 + t * 4.0 + i)) * (1.0 - 0.29 * sin(u * PI))
			var v = foot + Vector2(cos(a) * radius, 31.0 * sin(a) - u * 434.0 + sin(u * 16.0 + i + t * 5.0) * 9.0)
			var in_side: bool = (sin(a) > 0.0) == bool(front)
			if in_side:
				var fade = pow(maxf(0.0, sin(PI * u)), 0.65) * (0.64 + 0.36 * sin(7.0 * u - 6.0 * t + i))
				if front:
					fade *= 0.16 + 0.84 * smoothstep(35.0, 124.0, absf(v.x - foot.x))
				seg_pts.append(v)
				seg_hw.append(fade * (5.2 + 2.2 * cos(i * 9.0)))
				seg_a = maxf(seg_a, fade * p)
				seg_cnt += 1
				if detail and k % 8 == 2:
					var side = Vector2.from_angle(a + sin(i)) * (20.0 + 14.0 * sin(t * 4.0 + i))
					Brush.shard(c, v, v + side + Vector2(0.0, -21.0), 4.2, Color(col, fade * p))
					c.glow(v, 26.0, Color(col, fade * p * 0.48))
			if (not in_side or k == steps) and seg_cnt >= 2:
				var w_buf := PackedFloat32Array()
				w_buf.resize(seg_cnt)
				if detail:
					for m in seg_cnt:
						w_buf[m] = seg_hw[m] * 1.55
					Brush.tapered_strip(c, seg_pts, w_buf, Color(edge.r, edge.g, edge.b, seg_a * 0.52))
				Brush.tapered_strip(c, seg_pts, seg_hw, Color(col.r, col.g, col.b, seg_a * 0.92))
				if detail:
					for m in seg_cnt:
						w_buf[m] = maxf(0.8, seg_hw[m] * 0.38)
					Brush.tapered_strip(c, seg_pts, w_buf, Color(core.r, core.g, core.b, seg_a))
				seg_pts.clear()
				seg_hw.clear()
				seg_a = 0.0
				seg_cnt = 0
			elif not in_side:
				seg_pts.clear()
				seg_hw.clear()
				seg_a = 0.0
				seg_cnt = 0
	for i in (44 if detail and scale >= 0.8 else (18 if detail else 0)):
		if (i % 3 == 0) != front:
			continue
		var u = fposmod(h(i) + t * (0.39 + h(i * 9.0) * 0.32), 1.0)
		var side = -1 if i % 2 else 1
		var pos = foot + Vector2(side * (76.0 + h(i + 2.0) * 137.0 + 21.0 * sin(i + t * 5.0)), -u * 501.0)
		var vis = p * sin(u * PI)
		c.glow(pos, 16.0, Color(col, vis * 0.62))
		if i % 4 == 0:
			star(c, pos, col, 8.0 + 7.0 * h(i), vis, 0.14)
		else:
			Brush.shard(c, pos, pos + Vector2(4.0 * sin(i + 3.0 * t), -7.0 - 16.0 * h(i)), 2.6, Color(core, vis))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
