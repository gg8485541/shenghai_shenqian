extends RefCounted
# Commercial-grade 3-pass VFX for Batch 2 (F05-F08) and Batch 3 (F09-F12):
# 1) Base painterly atlas sprites (blend_mix on room)
# 2) Godot 4.8 GPU CanvasItem Shader energy flow (shaders/fusion_flow.gdshader, blend_add)
# 3) True GPU additive painted glow & spark layer (CanvasItemMaterial BLEND_MODE_ADD)
# Zero untextured vector polygons or flat code lines. Pure presentation, no combat RNG/state.

const Brush := preload("res://combat_brush.gd")
const Parts := preload("res://part_vfx.gd")
const VfxDraw := preload("res://vfx_draw.gd")
const Finish := preload("res://weapon_finish.gd")
const Art := preload("res://weapon_art.gd")
const Ribbon := preload("res://ribbon_draw.gd")
const FLOW_SHADER := preload("res://shaders/fusion_flow.gdshader")

const MODE_FLAME := 0
const MODE_BEAM := 1
const MODE_ELECTRIC := 2
const MODE_FLOW := 3
const MODE_BIO_SURGE := 4

static var _paint_tex: Texture2D = null

# Resolve each detached wave once per weapon cast, independently of wrist recovery.
static func departure(c, f: Dictionary, index: int, pos: Vector2)->Vector2:
	var key:="fusion_departure_%d_%d"%[f.slot,index]
	var tick:int=c.d.clock-f.elapsed
	var old:Dictionary=c.events.get(key,{})
	if old.get("tick",-1)!=tick or old.get("id","")!=f.id:
		c.events[key]={"tick":tick,"id":f.id,"point":pos}
	return c.events[key].point

static func _q_mul(quiet: bool) -> float:
	return 0.42 if quiet else 1.0

static func _role_gain(f: Dictionary, quiet: bool) -> float:
	return _q_mul(quiet) * float(f.get("vfx_gain", 1.0))

static func _is_quiet(f: Dictionary, quiet: bool) -> bool:
	return quiet or str(f.get("role", "primary")) == "support"

static func _skin_strip(c, tex: Texture2D, pts: PackedVector2Array, widths: PackedFloat32Array, repeats: float, tint: Color):
	if tex == null or pts.size() < 2 or widths.size() < pts.size() or tint.a <= 0.01:
		return
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idxs := PackedInt32Array()
	var n := pts.size() - 1
	for i in n + 1:
		var u := float(i) / float(n)
		var seg: Vector2 = pts[mini(n, i + 1)] - pts[maxi(0, i - 1)]
		var tang := seg.normalized() if seg.length_squared() > 1e-6 else Vector2.RIGHT
		var norm := Vector2(-tang.y, tang.x) * widths[i]
		var x := 0.07 + 0.86 * pingpong(u * repeats, 1.0)
		verts.append(pts[i] - norm)
		verts.append(pts[i] + norm)
		uvs.append(Vector2(x, 0.0))
		uvs.append(Vector2(x, 1.0))
		cols.append(tint)
		cols.append(tint.darkened(0.20))
		if i > 0:
			var k := i * 2
			idxs.append_array(PackedInt32Array([k - 2, k - 1, k, k, k - 1, k + 1]))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idxs, verts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())

static func _ensure_paint_tex() -> Texture2D:
	if _paint_tex != null:
		return _paint_tex
	if Finish.atlas != null:
		_paint_tex = Finish.atlas
		return _paint_tex
	if FileAccess.file_exists(Finish.FILE):
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(Finish.FILE)) == OK:
			img.generate_mipmaps()
			_paint_tex = ImageTexture.create_from_image(img)
			Finish.atlas = _paint_tex
	return _paint_tex

static func _ensure_layers(c) -> Dictionary:
	if not (c is Node):
		return {}
	var sh_node: Node2D = c.get_node_or_null("_fusion_vfx_shader")
	if sh_node == null:
		sh_node = Node2D.new()
		sh_node.name = "_fusion_vfx_shader"
		var sm := ShaderMaterial.new()
		sm.shader = FLOW_SHADER
		sh_node.material = sm
		c.add_child(sh_node)
	var add_node: Node2D = c.get_node_or_null("_fusion_vfx_add")
	if add_node == null:
		add_node = Node2D.new()
		add_node.name = "_fusion_vfx_add"
		var am := CanvasItemMaterial.new()
		am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		am.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		add_node.material = am
		c.add_child(add_node)
	return {"shader": sh_node, "add": add_node}

static func begin_frame(c):
	if not (c is Node):
		return
	var sh_node: Node2D = c.get_node_or_null("_fusion_vfx_shader")
	if sh_node != null:
		RenderingServer.canvas_item_clear(sh_node.get_canvas_item())
		var sm: ShaderMaterial = sh_node.material
		if sm != null:
			sm.set_shader_parameter("clock_sec", float(c.time))
	var add_node: Node2D = c.get_node_or_null("_fusion_vfx_add")
	if add_node != null:
		RenderingServer.canvas_item_clear(add_node.get_canvas_item())

static func _blit_mix(c, tex: Texture2D, src_rect: Rect2, pos: Vector2, rot: float, dims: Vector2, pivot := Vector2(0.5, 0.5), tint := Color.WHITE):
	if tex == null or tint.a <= 0.008 or dims.x < 1.0 or dims.y < 1.0:
		return
	c.draw_set_transform(pos, rot, Vector2.ONE)
	c.draw_texture_rect_region(tex, Rect2(-dims * pivot, dims), src_rect, tint)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _blit_add(c, tex: Texture2D, src_rect: Rect2, pos: Vector2, rot: float, dims: Vector2, pivot := Vector2(0.5, 0.5), tint := Color.WHITE):
	if tex == null or tint.a <= 0.008 or dims.x < 1.0 or dims.y < 1.0:
		return
	var layers := _ensure_layers(c)
	if layers.is_empty():
		_blit_mix(c, tex, src_rect, pos, rot, dims, pivot, tint)
		return
	var rid: RID = layers.add.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D(rot, pos))
	RenderingServer.canvas_item_add_texture_rect_region(rid, Rect2(-dims * pivot, dims), tex.get_rid(), src_rect, tint)
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)

static func _combat_sprite(c, key: String, pos: Vector2, rot: float, dims: Vector2, tint := Color.WHITE, additive := false, pivot := Vector2(0.5, 0.5)):
	VfxDraw._ensure_loaded()
	if VfxDraw._tex == null or not VfxDraw.RECTS.has(key):
		return
	if additive:
		_blit_add(c, VfxDraw._tex, VfxDraw.RECTS[key], pos, rot, dims, pivot, tint)
	else:
		_blit_mix(c, VfxDraw._tex, VfxDraw.RECTS[key], pos, rot, dims, pivot, tint)

static func _zone_sprite(c, key: String, pos: Vector2, rot: float, dims: Vector2, tint := Color.WHITE, additive := false, pivot := Vector2(0.5, 0.5)):
	VfxDraw._ensure_loaded()
	if VfxDraw._zone_tex == null or not VfxDraw.ZONE_RECTS.has(key):
		return
	if additive:
		_blit_add(c, VfxDraw._zone_tex, VfxDraw.ZONE_RECTS[key], pos, rot, dims, pivot, tint)
	else:
		_blit_mix(c, VfxDraw._zone_tex, VfxDraw.ZONE_RECTS[key], pos, rot, dims, pivot, tint)

static func _part_sprite(c, key: String, pos: Vector2, rot: float, dims: Vector2, tint := Color.WHITE, additive := false, pivot := Vector2(0.5, 0.5)):
	Parts._ensure_loaded()
	if Parts._vfx_tex == null or not Parts.VFX_RECTS.has(key):
		return
	if additive:
		_blit_add(c, Parts._vfx_tex, Parts.VFX_RECTS[key], pos, rot, dims, pivot, tint)
	else:
		_blit_mix(c, Parts._vfx_tex, Parts.VFX_RECTS[key], pos, rot, dims, pivot, tint)

static func _boss_sprite(c, key: String, pos: Vector2, rot: float, dims: Vector2, tint := Color.WHITE, additive := false, pivot := Vector2(0.5, 0.5)):
	Parts._ensure_loaded()
	if Parts._boss_tex == null or not Parts.BOSS_VFX_RECTS.has(key):
		return
	if additive:
		_blit_add(c, Parts._boss_tex, Parts.BOSS_VFX_RECTS[key], pos, rot, dims, pivot, tint)
	else:
		_blit_mix(c, Parts._boss_tex, Parts.BOSS_VFX_RECTS[key], pos, rot, dims, pivot, tint)

static func _frag_sprite(c, key: String, pos: Vector2, rot: float, size: float, tint := Color.WHITE, additive := false):
	if tint.a <= 0.01 or size < 2.0 or not Brush.ensure_atlas() or not Brush.RECTS.has(key):
		return
	var r: Rect2 = Brush.RECTS[key]
	var dims := r.size * (size / maxf(r.size.x, r.size.y))
	if additive:
		_blit_add(c, Brush.atlas, r, pos, rot, dims, Vector2(0.5, 0.5), tint)
	else:
		_blit_mix(c, Brush.atlas, r, pos, rot, dims, Vector2(0.5, 0.5), tint)

static func _paint_add(c, idx: int, pos: Vector2, rot: float, dims: Vector2, col: Color, alpha: float):
	if alpha <= 0.01 or dims.x < 2.0 or dims.y < 2.0:
		return
	var tex := _ensure_paint_tex()
	if tex == null:
		return
	var src := Rect2((idx % 3) * 384.0, floorf(float(idx) / 3.0) * 384.0, 384.0, 384.0)
	_blit_add(c, tex, src, pos, rot, dims, Vector2(0.5, 0.5), Color(col.r, col.g, col.b, clampf(alpha, 0.0, 1.0)))

static func _glow_add(c, pos: Vector2, rad: float, col: Color):
	Parts._ensure_loaded()
	if Parts._glow_tex == null or rad < 2.0 or col.a <= 0.008:
		return
	var layers := _ensure_layers(c)
	if layers.is_empty():
		return
	var rid: RID = layers.add.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)
	RenderingServer.canvas_item_add_texture_rect(rid, Rect2(pos - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0)), Parts._glow_tex.get_rid(), false, col)

static func _flow_strip(c, pts: PackedVector2Array, half_widths: PackedFloat32Array, mode_idx: int, col: Color, alpha: float):
	var n := pts.size()
	if n < 2 or half_widths.size() < n or alpha <= 0.01:
		return
	var layers := _ensure_layers(c)
	if layers.is_empty():
		return
	var sm: ShaderMaterial = layers.shader.material
	if sm != null and c.get("time") != null:
		sm.set_shader_parameter("clock_sec", float(c.time))
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idxs := PackedInt32Array()
	var v_base := float(mode_idx) * 2.0
	var c_tint := Color(col.r, col.g, col.b, clampf(alpha, 0.0, 1.0))
	for i in n:
		var u := float(i) / float(n - 1)
		var prev_p: Vector2 = pts[maxi(0, i - 1)]
		var next_p: Vector2 = pts[mini(n - 1, i + 1)]
		var seg := next_p - prev_p
		var norm := seg.normalized().orthogonal() if seg.length_squared() > 1e-5 else Vector2.UP
		var hw := maxf(1.0, half_widths[i])
		verts.append(pts[i] - norm * hw)
		verts.append(pts[i] + norm * hw)
		uvs.append(Vector2(u, v_base + 0.0))
		uvs.append(Vector2(u, v_base + 1.0))
		cols.append(c_tint)
		cols.append(c_tint)
		if i > 0:
			var k := i * 2
			idxs.append_array(PackedInt32Array([k - 2, k - 1, k, k, k - 1, k + 1]))
	var rid: RID = layers.shader.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)
	RenderingServer.canvas_item_add_triangle_array(rid, idxs, verts, cols, uvs)

static func _line_flow(c, a: Vector2, b: Vector2, w_start: float, w_end: float, bow: float, mode_idx: int, col: Color, alpha: float, steps := 16):
	if a.distance_squared_to(b) < 25.0 or alpha <= 0.01:
		return
	var norm := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array()
	var ws := PackedFloat32Array()
	pts.resize(steps + 1)
	ws.resize(steps + 1)
	for i in steps + 1:
		var u := float(i) / float(steps)
		pts[i] = a.lerp(b, u) + norm * (bow * sin(u * PI))
		ws[i] = lerpf(w_start, w_end, u)
	_flow_strip(c, pts, ws, mode_idx, col, alpha)

# ==============================================================================
# F05 【同轴破城】 00 暴胀肉钻臂 × lance 破城长枪
# ==============================================================================
static func draw_bore_vfx(c, f: Dictionary, base: Vector2, dir: Vector2, axis: float, slide: float, quiet: bool, debris: bool):
	var d: float = float(f.drive)
	var w: float = float(f.elapsed) * 0.01
	var al: float = _role_gain(f, quiet)
	quiet = _is_quiet(f, quiet)
	var tip: Vector2 = f.port
	var span: float = base.distance_to(tip)
	var gold := Color("ffb956")
	if d > 0.12 and span > 40.0:
		var st: float = clampf(d * (0.76 + 0.24 * slide), 0.0, 1.0) * al
		# 1. Painterly golden spiral drill vortex cone wrapping drill-to-lance coupling (tip stays crisp).
		var vortex_pos: Vector2 = base.lerp(tip, 0.56)
		var vortex_w: float = clampf(span * 0.58, 120.0, 260.0)
		var vortex_h: float = 96.0 + 38.0 * slide
		_combat_sprite(c, "pierce_cone", vortex_pos, axis, Vector2(vortex_w, vortex_h), Color(1.0, 0.94, 0.84, 0.44 * st), false, Vector2(0.55, 0.5))
		_part_sprite(c, "drill_spin", base.lerp(tip, 0.42), axis, Vector2(vortex_w * 0.82, vortex_h * 0.95), Color(1.0, 0.88, 0.68, 0.31 * st), true, Vector2(0.52, 0.5))
		# Compressed steam shearing off behind the drill housing.
		if debris:
			_part_sprite(c, "steam_jet", base + dir * 24.0, axis + PI + 0.18, Vector2(118.0, 68.0), Color(0.86, 0.82, 0.76, 0.42 * st), false)
		# 2. GPU Shader aerodynamic slipstream along the extended shaft.
		_line_flow(c, base + dir * 22.0, tip - dir * 8.0, 22.0, 34.0 + 12.0 * slide, 0.0, MODE_FLOW, gold, 0.35 * st, 18)
		# 3. Perspective-compressed painted Mach shock rings (additive).
		for k in 2:
			var frac: float = 0.26 + 0.34 * float(k)
			var rp: Vector2 = tip - dir * (span * frac)
			var rr: float = 52.0 + 26.0 * float(k) + 18.0 * slide
			_paint_add(c, Finish.FILM, rp, axis, Vector2(rr * 0.42, rr * 1.65), gold, 0.66 * st)
	# Target pierce contact burst (lance hits at tick 18, w ~ 0.18..0.42).
	if w >= 0.18 and w <= 0.42 and d > 0.15:
		var u: float = clampf((w - 0.18) / 0.24, 0.0, 1.0)
		var pwr: float = (1.0 - u) * al
		var hit_p: Vector2 = f.target
		if not quiet:
			_glow_add(c, hit_p, 84.0 * pwr, Color(1.0, 0.74, 0.30, 0.62 * pwr))
			_paint_add(c, Finish.RAYS, hit_p, axis + u * 0.4, Vector2.ONE * (145.0 + 75.0 * u), Color("ffdf96"), 0.82 * pwr)
			_part_sprite(c, "arc_spark", hit_p, axis, Vector2.ONE * (135.0 + 48.0 * u), Color(1.0, 0.90, 0.66, 0.88 * pwr), true)
		if debris:
			_part_sprite(c, "spark_burst", hit_p - dir * 18.0, axis + PI, Vector2(150.0, 128.0) * (0.75 + 0.35 * u), Color(1.0, 0.88, 0.68, 0.90 * pwr), true)
			for k in 4:
				var ang: float = axis + PI + (float(k) - 1.5) * 0.52
				var mp: Vector2 = hit_p + Vector2.from_angle(ang) * (18.0 + 58.0 * u) + Vector2(0.0, 26.0 * u * u)
				_frag_sprite(c, "metal", mp, ang + u * 2.2, 34.0 * (0.7 + 0.3 * pwr), Color(1.0, 0.92, 0.76, 0.92 * pwr), false)

# ==============================================================================
# F06 【燃髓切削】 10 啮骨链锯臂 × flamer 焚髓喷枪
# ==============================================================================
static func draw_torch_vfx(c, f: Dictionary, seat: Vector2, aim: float, w: float, quiet: bool, debris: bool):
	var al: float = _role_gain(f, quiet)
	quiet = _is_quiet(f, quiet)
	var d: float = float(f.drive)
	var t_sec: float = float(f.time)
	# 1. Lower chainsaw molten glow & active teeth blur (strictly below nozzle).
	var saw_pos: Vector2 = seat + Vector2(28.0, 26.0)
	if (d > 0.05 or aim > 0.05) and not quiet:
		var ga: float = clampf(maxf(d, aim) * 0.62, 0.0, 0.62)
		_glow_add(c, saw_pos + Vector2(-8.0, 0.0), 42.0, Color(1.0, 0.44, 0.10, ga))
		Parts.draw_chainsaw_blur(c, Transform2D.IDENTITY, saw_pos, 0.05, 72.0, 0.65 + 0.35 * d, t_sec, 0.3, 0.62)
	# Cooldown rising ash/steam plume after flame shuts off.
	if w >= 0.28 and w <= 0.66 and debris:
		var cu: float = clampf((w - 0.28) / 0.38, 0.0, 1.0)
		var ca: float = sin(PI * cu) * 0.48 * al
		for k in 2:
			var sp: Vector2 = f.port.lerp(saw_pos, float(k) * 0.5) + Vector2(12.0 * float(k), -18.0 - cu * 44.0)
			_part_sprite(c, "steam_puff", sp, cu * 0.4 + float(k), Vector2.ONE * (56.0 + 44.0 * cu), Color(0.42, 0.34, 0.30, ca), false)
	# 2. GPU Shader Flamethrower Jet + Painterly Soot/Fire Layers (w in 0.05..0.38).
	if w < 0.05 or w >= 0.38:
		return
	var reach_t: float = smoothstep(0.05, 0.19, w)
	var heat: float = smoothstep(0.05, 0.10, w) * (1.0 - smoothstep(0.24, 0.38, w))
	if heat <= 0.02:
		return
	var start: Vector2 = f.port
	var target: Vector2 = f.target
	var end: Vector2 = start.lerp(target, reach_t)
	var length: float = start.distance_to(end)
	if length < 8.0:
		return
	var dir: Vector2 = start.direction_to(end)
	var n: Vector2 = dir.orthogonal()
	var axis: float = dir.angle()
	# Base dark smoky exhaust wisps behind/above the fire for volumetric depth (blend_mix).
	if debris:
		for k in 5:
			var u: float = fposmod(float(k) / 5.0 + w * 2.1, 1.0)
			var sm_p: Vector2 = start.lerp(end, u) + Vector2(0.0, -14.0 - 16.0 * u)
			_frag_sprite(c, "smoke", sm_p, axis + float(k) * 0.7, 56.0 + 68.0 * u, Color(0.22, 0.14, 0.12, 0.38 * heat * al), false)
	# GPU Shader boiling flamethrower stream (Mode 0 FLAME, blend_add — zero flat edges!).
	var steps := 24
	var pts := PackedVector2Array()
	var ws := PackedFloat32Array()
	pts.resize(steps + 1)
	ws.resize(steps + 1)
	for j in steps + 1:
		var u := float(j) / float(steps)
		var sway := sin(u * 11.0 - w * 26.0) * 8.0 * u * (1.0 - 0.3 * u)
		pts[j] = start.lerp(end, u) + n * sway
		ws[j] = (14.0 + 46.0 * pow(u, 0.65)) * (0.85 + 0.15 * heat)
	_flow_strip(c, pts, ws, MODE_FLAME, Color(1.0, 0.96, 0.88), 0.72 * heat * al)
	# Nozzle ignition flare + painted flame tongues carried along the stream (additive).
	if not quiet:
		_glow_add(c, start + dir * 10.0, 44.0 * heat, Color(1.0, 0.56, 0.16, 0.78 * heat))
		_paint_add(c, Finish.RAYS, start + dir * 8.0, axis, Vector2(88.0, 74.0) * heat, Color("ffcf68"), 0.72 * heat)
	if debris:
		for k in 8:
			var t: float = fposmod(float(k) / 8.0 + w * 2.8, 1.0)
			var fp: Vector2 = start.lerp(end, t) + n * sin(float(k) * 5.3 + w * 22.0) * (10.0 + 14.0 * t)
			_frag_sprite(c, "flame", fp, axis + PI * 0.5 + 0.25 * sin(float(k) * 3.1), 36.0 + 54.0 * t, Color(1.0, 0.82, 0.48, 0.43 * heat * al), true)
	# Target fiery armor splash (painted fire vortex + volumetric blast + spark spray, NO flat cutoff!).
	if w >= 0.22:
		var spl: float = 0.74 * heat * al
		if not quiet:
			_glow_add(c, end, 92.0 * spl, Color(1.0, 0.44, 0.10, 0.62 * spl))
		_boss_sprite(c, "boss_aura_fire", end - dir * 14.0, axis + w * 3.5, Vector2(92.0, 148.0) * (0.78 + 0.26 * spl), Color(1.0, 0.88, 0.68, 0.72 * spl), true)
		_combat_sprite(c, "blast_burst", end - dir * 8.0, axis + w * 1.4, Vector2.ONE * (132.0 + 36.0 * spl), Color(1.0, 0.90, 0.72, 0.78 * spl), true)
		if debris:
			_part_sprite(c, "spark_burst", end - dir * 18.0, axis + PI, Vector2(146.0, 134.0) * spl, Color(1.0, 0.86, 0.62, 0.85 * spl), true)

# ==============================================================================
# F07 【震地液压】 11 发条撞锤臂 × maul 震钟重锤
# ==============================================================================
static func draw_press_vfx(c, f: Dictionary, seat: Vector2, p: Vector2, rise: float, slam: float, _kick: float, w: float, quiet: bool, debris: bool):
	var al: float = _role_gain(f, quiet)
	quiet = _is_quiet(f, quiet)
	var amber := Color("ffae48")
	# 1. Windup hydraulic steam exhaust & golden clockwork charge ring.
	if rise > 0.06 and w >= 0.0 and w < 0.19:
		if debris:
			_part_sprite(c, "steam_jet", seat + Vector2(-12.0, -6.0), PI + 0.38, Vector2(110.0, 74.0) * rise, Color(0.92, 0.90, 0.86, 0.62 * rise * al), false)
		if not quiet:
			_boss_sprite(c, "boss_bell_wave", f.port, w * 4.0, Vector2.ONE * (72.0 + 28.0 * (1.0 - rise)), Color(1.0, 0.86, 0.52, 0.52 * rise * al), true)
	# 2. Heavy painted mechanical smash arc on downswing.
	if slam > 0.08 and w >= 0.12 and w < 0.31:
		var sw: float = slam * al
		var arc_p: Vector2 = seat + Vector2(88.0, -6.0)
		_combat_sprite(c, "slash_steel", arc_p, -0.35 + slam * 0.42, Vector2(188.0, 198.0), Color(1.0, 0.92, 0.78, 0.84 * sw), false)
		_paint_add(c, Finish.EDGE, arc_p + Vector2(16.0, 6.0), -0.18 + slam * 0.35, Vector2(185.0, 195.0), amber, 0.72 * sw)
	# 3. Slam origin shock + ground-skimming shader torrent + heavy target detonation.
	if w >= 0.21 and w < 0.56:
		var u: float = clampf((w - 0.21) / 0.35, 0.0, 1.0)
		var pwr: float = (1.0 - u) * al
		var wave_t: float = clampf((w - 0.21) / 0.05, 0.0, 1.0)
		var ease_t: float = 1.0 - pow(1.0 - wave_t, 2.4)
		var origin:=departure(c,f,0,f.port)
		var goal: Vector2 = f.target
		var head: Vector2 = origin.lerp(goal, ease_t)
		f.wave_tip=head
		var axis: float = origin.angle_to_point(goal)
		# Origin cracked-stone shockwave + golden clockwork bell resonance + hydraulic steam puff.
		var bell_f: float = clampf(1.0 - u / 0.62, 0.0, 1.0) * al
		if bell_f > 0.02:
			_combat_sprite(c, "shock_ring", origin + Vector2(0.0, 26.0), 0.0, Vector2(150.0 + 90.0 * u, 56.0 + 30.0 * u), Color(1.0, 0.92, 0.80, 0.82 * bell_f), false)
			_boss_sprite(c, "boss_bell_wave", origin, u * 1.8, Vector2.ONE * (115.0 + 110.0 * u), Color(1.0, 0.86, 0.50, 0.76 * bell_f), true)
			if debris:
				_part_sprite(c, "steam_puff", p + Vector2(-18.0, 10.0), -0.4, Vector2.ONE * (95.0 + 55.0 * u), Color(0.85, 0.80, 0.74, 0.58 * bell_f), false)
		# GPU Shader golden-amber seismic wave torrent racing to target.
		_line_flow(c, origin.lerp(head, 0.18), head + Vector2.from_angle(axis) * 24.0, 20.0, 42.0 * (0.5 + 0.5 * ease_t), -16.0 * (1.0 - u), MODE_FLOW, amber, 0.86 * pwr, 18)
		_paint_add(c, Finish.EDGE, head, axis, Vector2(110.0, 145.0) * (0.7 + 0.4 * ease_t), Color("ffd87a"), 0.78 * pwr)
		# Target heavy slam detonation (maul lands at tick 26, w=0.26).
		if w >= 0.26 and w < 0.54:
			var hu: float = clampf((w - 0.26) / 0.28, 0.0, 1.0)
			var hp: float = (1.0 - hu) * al
			var floor_p: Vector2 = Vector2(goal.x, minf(650.,goal.y+163.))
			_zone_sprite(c, "hot_brand", floor_p, 0.0, Vector2(210.0 + 60.0 * hu, 68.0 + 20.0 * hu), Color(1.0, 0.88, 0.68, 0.78 * hp), false)
			_combat_sprite(c, "blast_burst", goal, hu * 0.7, Vector2.ONE * (155.0 + 72.0 * hu), Color(1.0, 0.92, 0.76, 0.86 * hp), true)
			if not quiet:
				_glow_add(c, goal, 110.0 * hp, Color(1.0, 0.66, 0.22, 0.66 * hp))
				_paint_add(c, Finish.RAYS, goal, axis + hu * 0.5, Vector2.ONE * (175.0 + 85.0 * hu), Color("ffe49a"), 0.78 * hp)
			if debris:
				_part_sprite(c, "spark_burst", goal - Vector2(16.0, 0.0), axis + PI, Vector2(170.0, 150.0), Color(1.0, 0.88, 0.66, 0.88 * hp), true)
				_part_sprite(c, "steam_puff", floor_p + Vector2(0.0, -28.0 - 30.0 * hu), hu * 0.4, Vector2.ONE * (110.0 + 68.0 * hu), Color(0.76, 0.68, 0.58, 0.56 * hp), false)
				for k in 4:
					var ang: float = -PI * 0.75 + float(k) * 0.48
					var mp: Vector2 = goal + Vector2.from_angle(ang) * (24.0 + 70.0 * hu) + Vector2(0.0, 42.0 * hu * hu)
					_frag_sprite(c, "metal", mp, ang + hu * 2.6, 36.0, Color(1.0, 0.92, 0.76, 0.92 * hp), false)

# ==============================================================================
# F08 【蜕甲撞盾】 22 蜕壳重钳 × ram 撞角战盾
# ==============================================================================
static func draw_carapace_vfx(c, f: Dictionary, p: Vector2, dims: Vector2, snap: float, shell: float, w: float, quiet: bool, debris: bool):
	var al: float = _role_gain(f, quiet)
	quiet = _is_quiet(f, quiet)
	var col := Color("7fe4d8") if f.mild else Color("f0a854")
	var chitin := Color("62f0e4")
	# 1. Painted faceted crystal-chitin barrier hugging the horned ram shield (open center).
	if snap > 0.04 or shell > 0.04:
		var ra: float = clampf(maxf(snap, shell) * 0.92, 0.0, 0.92) * al
		var sh_h: float = maxf(dims.x, dims.y) * 1.48
		_combat_sprite(c, "ward_barrier", p + Vector2(18.0, 0.0), 0.0, Vector2(sh_h * 0.72, sh_h), Color(col.lerp(Color.WHITE, 0.35), 0.85 * ra), true)
	# 2. Forward ram-horn kinetic slipstream & armor-shatter impact (ram lands at tick 15).
	if w >= 0.04 and w < 0.40:
		var u: float = clampf((w - 0.04) / 0.36, 0.0, 1.0)
		var pwr: float = (1.0 - u) * al
		var rush_t: float = clampf((w - 0.04) / 0.11, 0.0, 1.0)
		var ease_r: float = 1.0 - pow(1.0 - rush_t, 2.3)
		var start: Vector2 = f.port
		var goal: Vector2 = f.target
		var head: Vector2 = start.lerp(goal, ease_r)
		var axis: float = start.angle_to_point(goal)
		var dir := Vector2.from_angle(axis)
		# GPU Shader kinetic slipstream cone + painted bash crest.
		_line_flow(c, start.lerp(head, 0.63), head, 13.0, 38.0, 0.0, MODE_FLOW, col, 0.55 * pwr, 16)
		_combat_sprite(c, "slash_steel", head - dir * 24.0, axis, Vector2(118.0, 152.0) * (0.7 + 0.35 * ease_r), Color(col.lerp(Color.WHITE, 0.45), 0.82 * pwr), true)
		_paint_add(c, Finish.TRAIL, start.lerp(head, 0.82), axis, Vector2(maxf(40.0, start.distance_to(head) * 0.36), 62.0), col, 0.35 * pwr)
		# Target armor-break impact (w >= 0.15).
		if w >= 0.15 and w < 0.38:
			var hu: float = clampf((w - 0.15) / 0.23, 0.0, 1.0)
			var hp: float = (1.0 - hu) * al
			if not quiet:
				_glow_add(c, goal, 92.0 * hp, Color(col, 0.64 * hp))
				_part_sprite(c, "arc_spark", goal, axis, Vector2.ONE * (138.0 + 54.0 * hu), Color(col.lerp(Color.WHITE, 0.5), 0.88 * hp), true)
				_paint_add(c, Finish.RAYS, goal, axis + hu * 0.4, Vector2.ONE * (150.0 + 62.0 * hu), Color("ffe8b8"), 0.78 * hp)
			if debris:
				_part_sprite(c, "spark_burst", goal - dir * 16.0, axis + PI, Vector2(154.0, 134.0), Color(1.0, 0.90, 0.72, 0.88 * hp), true)
	# 3. Painted crystalline chitin crown when molt triggers (NO raw triangles!).
	if shell > 0.02:
		var ma: float = shell * al
		_zone_sprite(c, "frost_cage", p + Vector2(12.0, 0.0), PI * 0.5, Vector2(115.0, 115.0) * (0.8 + 0.3 * shell), Color(chitin.lerp(Color.WHITE, 0.35), 0.86 * ma), true)
		if debris:
			for i in range(-2, 3):
				var ang: float = float(i) * 0.48
				var ray := Vector2.from_angle(ang)
				_frag_sprite(c, "ice", p + ray * (40.0 + 36.0 * (1.0 - shell)), ang + PI * 0.5, 42.0 * shell, Color(chitin.lerp(Color.WHITE, 0.45), 0.92 * ma), true)

# ==============================================================================
# F09 【神经雷轨】 19 电母神经鞭 × repeater 电鳗连弩
# ==============================================================================
static func draw_volt_vfx(c, f: Dictionary, root: Vector2, _xf: Transform2D, _dims: Vector2, whip: float, aim: float, w: float, quiet: bool, debris: bool):
	var al: float = _role_gain(f, quiet)
	quiet = _is_quiet(f, quiet)
	var t_sec: float = float(f.time)
	var electric := Color("42e8ff")
	var whip_col := Color("58c4e0") if f.mild else Color("5a7cff")
	var ports: PackedVector2Array = f.get("ports", PackedVector2Array())
	var p0: Vector2 = ports[0] if ports.size() >= 1 else f.port
	var p1: Vector2 = ports[1] if ports.size() >= 2 else f.port
	var goal: Vector2 = f.target
	# 1. Painted electric glow & crackling arcs along the upper/lower rail conduits.
	if not quiet:
		var ca: float = clampf(maxf(aim, 0.32), 0.0, 1.0) * al
		_glow_add(c, p0, 22.0 * ca, Color(electric, 0.55 * ca))
		_glow_add(c, p1, 22.0 * ca, Color(electric, 0.55 * ca))
		_part_sprite(c, "arc_bolt", root.lerp(p0, 0.6), root.angle_to_point(p0), Vector2(maxf(46.0, root.distance_to(p0)), 26.0), Color(electric.lerp(Color.WHITE, 0.4), 0.62 * ca), true)
	# 2. Alternating dual-rail ionized bolts (shot 0 upper w=0..0.30; shot 1 lower w=0.14..0.44 -> rear target).
	for shot_idx in 2:
		var start_w: float = 0.0 if shot_idx == 0 else 0.14
		var muzzle: Vector2 = p0 if shot_idx == 0 else p1
		var local_w: float = w - start_w
		if local_w >= 0.0 and local_w <= 0.33:
			muzzle=departure(c,f,shot_idx,muzzle)
			var t_fly: float = clampf(local_w / 0.30, 0.0, 1.0)
			var head: Vector2 = muzzle.lerp(goal, t_fly)
			var dir: Vector2 = muzzle.direction_to(goal)
			var axis: float = dir.angle()
			var tail: Vector2 = muzzle.lerp(head, maxf(0.0, 1.0 - 0.55 / maxf(0.32, t_fly)))
			# Muzzle discharge flare right at active rail port.
			if local_w < 0.12 and not quiet:
				var mf: float = 1.0 - local_w / 0.12
				_glow_add(c, muzzle, 40.0 * mf, Color(electric, 0.78 * mf * al))
				_part_sprite(c, "arc_spark", muzzle, axis + t_sec * 4.0, Vector2.ONE * (72.0 * mf), Color(0.75, 0.96, 1.0, 0.90 * mf * al), true)
			# GPU Shader crackling lightning bolt + hand-painted arc_bolt sprite wake!
			if t_fly > 0.02 and t_fly < 0.99:
				var bow: float = (14.0 if shot_idx == 0 else -14.0) * sin(t_fly * PI)
				_line_flow(c, tail, head, 18.0, 22.0, bow, MODE_ELECTRIC, electric, 0.96 * al, 16)
				var span_b: float = maxf(64.0, tail.distance_to(head))
				_part_sprite(c, "arc_bolt", tail.lerp(head, 0.55), axis, Vector2(span_b * 0.92, 54.0), Color(0.76, 0.96, 1.0, 0.78 * al), true)
				_glow_add(c, head, 28.0, Color(electric, 0.72 * al))
		# Target paralysis arc burst on impact (w in [0.30..0.50] / [0.44..0.64]).
		var hit_w: float = local_w - 0.30
		if hit_w >= 0.0 and hit_w < 0.20:
			var hu: float = hit_w / 0.20
			var hp: float = (1.0 - hu) * al
			var axis: float = muzzle.angle_to_point(goal)
			if not quiet:
				_glow_add(c, goal, 92.0 * hp, Color(electric, 0.68 * hp))
				_part_sprite(c, "arc_spark", goal, axis + float(shot_idx) * 1.1, Vector2.ONE * (145.0 + 48.0 * hu), Color(0.74, 0.96, 1.0, 0.92 * hp), true)
				_paint_add(c, Finish.FILM, goal, axis + hu * 0.8, Vector2.ONE * (95.0 + 68.0 * hu), electric, 0.72 * hp)
				_paint_add(c, Finish.RAYS, goal, axis, Vector2.ONE * (140.0 + 55.0 * hu), Color("c4f8ff"), 0.74 * hp)
			if debris:
				_part_sprite(c, "arc_bolt", goal, axis + 0.55 * (1.0 if shot_idx == 0 else -1.0), Vector2(138.0, 86.0), Color(0.72, 0.95, 1.0, 0.72 * hp), true)
	# 3. Distinct curving bio-nerve whip lash (clearly separated in hue & curvature below straight rail bolts).
	if whip > 0.05:
		var wh_a: float = whip * al
		var whip_tip: Vector2 = root.lerp(goal, 0.58 * whip) + Vector2(0.0, 22.0 + 18.0 * sin(whip * PI))
		_line_flow(c, root + Vector2(18.0, 6.0), whip_tip, 14.0, 24.0, 48.0 * whip, MODE_ELECTRIC, whip_col, 0.84 * wh_a, 16)
		_paint_add(c, Finish.TRAIL, root.lerp(whip_tip, 0.5), root.angle_to_point(whip_tip), Vector2(maxf(50.0, root.distance_to(whip_tip)), 48.0), whip_col, 0.54 * wh_a)

# ==============================================================================
# F10 【圣瓷合壁】 21 圣瓷圆盾 × aegis 净秽圣盾
# ==============================================================================
static func draw_porcelain_vfx(c, f: Dictionary, center: Vector2, expand: float, w: float, quiet: bool, debris: bool):
	var al: float = _role_gain(f, quiet)
	quiet = _is_quiet(f, quiet)
	var t_sec: float = float(f.time)
	var gold := Color("f5dfa0")
	var jade := Color("9ef0d6")
	var ward_live: bool = bool(f.get("ward_active", false))
	var block_f: float = float(f.get("block_flash", 0.0))
	var aura: float = clampf(maxf(expand, 0.44 if ward_live else 0.0), 0.0, 1.0) * al
	# 1. Unfolding painted sacred-porcelain geometric seals behind the composite shield plates (blend_mix to preserve shield center).
	if expand > 0.06:
		var sa: float = expand * al * 0.66
		var seal_sz: float = 112.0 + 44.0 * expand
		_zone_sprite(c, "prism_field", center, t_sec * 0.45, Vector2.ONE * seal_sz, Color(1.0, 0.96, 0.86, 0.56 * sa), false)
		_combat_sprite(c, "beam_reticle", center, -t_sec * 0.35, Vector2.ONE * (seal_sz * 0.96), Color(1.0, 0.94, 0.78, 0.48 * sa), false)
		if not quiet:
			_boss_sprite(c, "boss_sacred_seal", center, t_sec * 0.25, Vector2.ONE * (seal_sz * 1.12), Color(gold, 0.16 * sa), true)
	# 2. Open-center painted perimeter ward barrier + silky sacred motes offset forward (never blowing out shield center).
	if aura > 0.04:
		var bh: float = 132.0 + 34.0 * expand
		_combat_sprite(c, "ward_barrier", center + Vector2(30.0, 0.0), 0.0, Vector2(bh * 0.64, bh), Color(gold.lerp(jade, 0.35), 0.62 * aura), true)
	if expand > 0.08 and debris and (w >= 0.0 and w < 0.65 or float(f.age) >= 0.0 and float(f.age) < 0.50):
		_part_sprite(c, "sacred_mote", center + Vector2(34.0, -24.0), sin(t_sec * 2.0) * 0.12, Vector2.ONE * (76.0 + 18.0 * expand), Color(1.0, 0.96, 0.84, 0.42 * expand * al), true)
		for k in 3:
			var ang: float = -0.82 + float(k) * 0.82
			var rp: Vector2 = center + Vector2.from_angle(ang) * (58.0 + 18.0 * expand)
			_frag_sprite(c, "relic", rp, ang + 2.4, 24.0 * expand, Color(1.0, 0.96, 0.84, 0.82 * expand * al), false)
	# 3. Real ward absorption / deflection ripple (additive, offset along shield rim).
	if block_f > 0.02:
		var bf: float = block_f * al * 0.54
		var rip_sz: float = 142.0 + (1.0 - block_f) * 95.0
		_paint_add(c, Finish.FILM, center + Vector2(26.0, 0.0), t_sec * 0.8, Vector2(rip_sz * 0.56, rip_sz), jade, 0.58 * bf)
		_paint_add(c, Finish.SIGIL, center + Vector2(42.0, 0.0), -t_sec * 0.6, Vector2.ONE * (rip_sz * 0.96), gold, 0.42 * bf)
		if not quiet:
			_part_sprite(c, "arc_spark", center + Vector2(46.0, 0.0), 0.0, Vector2.ONE * (86.0 * bf), Color(1.0, 0.98, 0.86, 0.54 * bf), true)

# ==============================================================================
# F11 【千瞳贯轨】 12 千眼炼金炮 × rail 穿盾轨道炮
# ==============================================================================
static func draw_optic_vfx(c, f: Dictionary, eye_ports: PackedVector2Array, w: float, quiet: bool, debris: bool):
	var al: float = _role_gain(f, quiet)
	quiet = _is_quiet(f, quiet)
	var t_sec: float = float(f.time)
	var cyan := Color("2ae8ff")
	var amber := Color("ffd058")
	var muzzle: Vector2 = f.port
	var goal: Vector2 = f.target
	var dir: Vector2 = muzzle.direction_to(goal)
	var axis: float = dir.angle()
	# 1. Independent organ 12 ocular barrel fire glow (separate from upper railgun muzzle).
	var o_age: float = float(f.age)
	if o_age >= 0.0 and o_age < 0.30 and not quiet:
		var oa: float = (1.0 - o_age / 0.30) * al
		for ep in eye_ports:
			_glow_add(c, ep, 26.0 * oa, Color(amber, 0.72 * oa))
	# 2. Multi-pupil optical convergence into calibrated rail muzzle (w in 0.0..0.16).
	if w >= 0.0 and w < 0.16:
		var ch: float = smoothstep(0.0, 0.10, w) * (1.0 - smoothstep(0.11, 0.16, w))
		if ch > 0.02:
			# Spinning painted multi-eye occult halo around the carriage!
			var hub: Vector2 = muzzle - dir * 32.0
			_boss_sprite(c, "boss_eye_halo", hub, t_sec * 1.6, Vector2.ONE * (112.0 - 28.0 * ch), Color(1.0, 0.94, 0.82, 0.78 * ch * al), true)
			for ep in eye_ports:
				if not quiet:
					_glow_add(c, ep, 18.0 * ch, Color(amber, 0.78 * ch * al))
				_paint_add(c, Finish.TRAIL, ep.lerp(muzzle, 0.5), ep.angle_to_point(muzzle), Vector2(maxf(24.0, ep.distance_to(muzzle)), 14.0 * ch), amber.lerp(cyan, 0.45), 0.82 * ch * al)
			if not quiet:
				_part_sprite(c, "arc_spark", muzzle, axis + t_sec * 4.0, Vector2.ONE * (86.0 * ch), Color(0.76, 0.98, 1.0, 0.92 * ch * al), true)
				_paint_add(c, Finish.RAYS, muzzle, axis, Vector2.ONE * (95.0 * ch), Color("dffaff"), 0.85 * ch * al)
	# 3. GPU Shader hyper-velocity shield-piercing rail beam strictly from calibrated muzzle to rear target (w in 0.09..0.38).
	if w >= 0.09 and w < 0.38:
		var u: float = clampf((w - 0.09) / 0.29, 0.0, 1.0)
		var beam_a: float = smoothstep(0.09, 0.12, w) * (1.0 - smoothstep(0.20, 0.38, w)) * al
		var hot: float = clampf(1.0 - u / 0.52, 0.0, 1.0) * al
		var over_end: Vector2 = goal + dir * (58.0 * (0.4 + 0.6 * (1.0 - u)))
		if beam_a > 0.02 and muzzle.distance_to(over_end) > 20.0:
			# Mode 1 PLASMA BEAM shader strip — smooth Gaussian incandescent white-cyan core + turbulent plasma corona!
			var hw: float = 28.0 * (0.45 + 0.55 * beam_a)
			_line_flow(c, muzzle, over_end, hw * 0.72, hw * 1.15, 0.0, MODE_BEAM, cyan, beam_a * 0.78, 20)
			# Crackling painted lightning filaments hugging the plasma shaft.
			if not quiet:
				_part_sprite(c, "arc_bolt", muzzle.lerp(goal, 0.35), axis, Vector2(muzzle.distance_to(goal) * 0.45, 52.0 * beam_a), Color(0.68, 0.96, 1.0, 0.68 * beam_a), true)
				_part_sprite(c, "arc_bolt", muzzle.lerp(goal, 0.72), axis + PI, Vector2(muzzle.distance_to(goal) * 0.45, 48.0 * beam_a), Color(0.68, 0.96, 1.0, 0.64 * beam_a), true)
				_glow_add(c, muzzle, 52.0 * hot, Color(cyan, 0.82 * hot))
				_part_sprite(c, "arc_spark", muzzle, axis, Vector2.ONE * (96.0 * hot), Color(0.84, 0.99, 1.0, 0.92 * hot), true)
			# 3 perspective-compressed painted Mach shock rings along trajectory.
			for k in 3:
				var frac: float = 0.16 + 0.28 * float(k) + u * 0.08
				var rp: Vector2 = muzzle.lerp(goal, clampf(frac, 0.08, 0.92))
				var rr: float = 48.0 + 22.0 * float(k) + 28.0 * u
				_paint_add(c, Finish.FILM, rp, axis, Vector2(rr * 0.36, rr * 1.65), cyan, 0.72 * beam_a)
		# Breech cooling steam after discharge.
		if w >= 0.18 and debris:
			_part_sprite(c, "steam_jet", muzzle - dir * 24.0, axis - PI * 0.68, Vector2(96.0, 62.0), Color(0.82, 0.94, 0.98, 0.54 * (1.0 - u) * al), false)
	# 4. Shield-pierce contact & far-side exit burst at rear target (rail lands at tick 20, w=0.20).
	if w >= 0.20 and w < 0.44:
		var hu: float = clampf((w - 0.20) / 0.24, 0.0, 1.0)
		var hp: float = (1.0 - hu) * al
		if not quiet:
			_glow_add(c, goal, 108.0 * hp, Color(cyan, 0.74 * hp))
			_part_sprite(c, "arc_spark", goal, axis, Vector2.ONE * (162.0 + 62.0 * hu), Color(0.76, 0.98, 1.0, 0.63 * hp), true)
			_paint_add(c, Finish.RAYS, goal + dir * 14.0, axis, Vector2(180.0 + 80.0 * hu, 130.0 + 50.0 * hu), Color("d6fbff"), 0.84 * hp)
		if debris:
			for k in 4:
				var ang: float = axis + (float(k) - 1.5) * 0.24
				var ray := Vector2.from_angle(ang)
				_frag_sprite(c, "ice", goal + ray * (28.0 + 64.0 * hu), ang + PI * 0.5, 36.0 * (0.6 + 0.4 * hp), Color(0.62, 0.96, 1.0, 0.88 * hp), true)

# ==============================================================================
# F12 【缠棘吞甲】 03 贪食触手群 × thorn 棘刺圆盾
# ==============================================================================
static func draw_briar_vfx(c, f: Dictionary, center: Vector2, dims: Vector2, counter_t: float, stance_t: float, w: float, quiet: bool, debris: bool):
	var al: float = _role_gain(f, quiet)
	quiet = _is_quiet(f, quiet)
	var col := Color("6ce0c6") if f.mild else Color("e83a56")
	var guard_live: bool = bool(f.get("guard_live", false))
	var rim_str: float = clampf(maxf(stance_t, 0.48 if guard_live else 0.0), 0.0, 1.0) * al
	# 1. Painted thorny occult rim & guard barrier while thorn stance is active (open center).
	if rim_str > 0.04:
		var sz: float = maxf(dims.x, dims.y) * 1.42
		_zone_sprite(c, "hex_brand", center, float(f.time) * 0.35, Vector2.ONE * sz, Color(col.lerp(Color.WHITE, 0.25), 0.68 * rim_str), false)
		_combat_sprite(c, "ward_barrier", center + Vector2(18.0, 0.0), 0.0, Vector2(sz * 0.62, sz * 1.05), Color(col.lerp(Color.WHITE, 0.30), 0.72 * rim_str), true)
	# 2. Real guard counter briar eruption along shield rim + retaliatory briar lash (ONLY when f.counter is true).
	if counter_t > 0.02 and bool(f.get("counter", false)):
		var u: float = clampf(w / 0.42, 0.0, 1.0)
		var pwr: float = counter_t * al
		# Painted radial splatter & bloody crimson mist erupting off the thorny shield rim (no second arm).
		_combat_sprite(c, "hit_splatter", center + Vector2(16.0, 0.0), u * 0.5, Vector2.ONE * (118.0 + 48.0 * u), Color(col.lerp(Color.WHITE, 0.2), 0.86 * pwr), false)
		_combat_sprite(c, "slash_blood", center + Vector2(26.0, 0.0), -0.15, Vector2(138.0, 152.0), Color(col.lerp(Color.WHITE, 0.22), 0.84 * pwr), false)
		if debris:
			_boss_sprite(c, "elite_blood_mist", center + Vector2(24.0, -8.0), 0.2, Vector2.ONE * (126.0 + 44.0 * u), Color(col.lerp(Color.WHITE, 0.15), 0.68 * pwr), true)
		# Retaliatory briar lash streaks curving into target (GPU shader flow + painted wake).
		var goal: Vector2 = f.target
		var fly_t: float = clampf(w / 0.08, 0.0, 1.0)
		var start: Vector2 = f.port
		var axis: float = start.angle_to_point(goal)
		var n: Vector2 = Vector2.from_angle(axis).orthogonal()
		for j in 3:
			var sgn: float = float(j - 1)
			var orig_j: Vector2 = start + n * sgn * 14.0
			var head_j: Vector2 = orig_j.lerp(goal + n * sgn * 12.0, fly_t)
			_line_flow(c, orig_j.lerp(head_j, 0.12), head_j, 10.0, 4.0, sgn * 54.0 * (1.0 - fly_t * 0.4), MODE_FLOW, col, 0.88 * pwr, 14)
			if fly_t > 0.1:
				_paint_add(c, Finish.TRAIL, orig_j.lerp(head_j, 0.55), orig_j.angle_to_point(head_j), Vector2(maxf(44.0, orig_j.distance_to(head_j)), 18.0), col.lightened(0.2), 0.21 * pwr)
		# Target thorny impact burst.
		if w >= 0.08 and w < 0.38:
			var hu: float = clampf((w - 0.08) / 0.30, 0.0, 1.0)
			var hp: float = (1.0 - hu) * al
			_combat_sprite(c, "hit_splatter", goal, axis + hu * 0.6, Vector2.ONE * (142.0 + 58.0 * hu), Color(col.lerp(Color.WHITE, 0.2), 0.88 * hp), false)
			if not quiet:
				_glow_add(c, goal, 88.0 * hp, Color(col, 0.62 * hp))
				_paint_add(c, Finish.RAYS, goal, axis, Vector2.ONE * (135.0 + 50.0 * hu), col.lightened(0.35), 0.78 * hp)
			if debris:
				_frag_sprite(c, "sparks" if f.mild else "drops", goal, axis + PI, 98.0 * (0.7 + 0.3 * hp), Color(col.lerp(Color.WHITE, 0.28), 0.90 * hp), true)


# ==============================================================================
# Batch 4: Universal Physical Force-Delivery & Target-Site Manifestation VFX
# 3-pass painterly atlas + GPU shader flow + additive glow (zero flat blocks).
# ==============================================================================
static func draw_force_vfx(c, f: Dictionary, origin: Vector2, xf: Transform2D, dims: Vector2, opts: Dictionary):
	var elapsed: int = int(f.get("elapsed", -1000))
	if elapsed < 0 or elapsed > 76:
		return
	var style: String = str(f.get("force_style", ""))
	if style == "":
		return
	var w: float = float(elapsed) * 0.01
	var quiet_raw: bool = bool(opts.get("warning", false)) or not bool(opts.get("flash_on", true))
	var al: float = _role_gain(f, quiet_raw)
	if al <= 0.02:
		return
	var quiet: bool = _is_quiet(f, quiet_raw)
	var debris: bool = bool(opts.get("debris_on", true)) and str(f.get("role", "primary")) != "support"
	var wid: String = str(f.get("id", ""))
	var goal: Vector2 = f.get("target", Vector2(1050.0, 440.0))
	var port: Vector2 = f.get("port", xf.origin)
	var kin: Dictionary = f.get("kin", {})
	var mild: bool = bool(f.get("mild", false))
	var t_sec: float = float(f.get("time", 0.0))

	match style:
		"heavy_slam":
			var hit_t: float = 0.26 if wid == "maul" else 0.15
			var is_axe: bool = wid == "evo_magma_axe"
			var col: Color = Color("ff7a28") if is_axe else Color("ffae48")
			var wind: float = float(kin.get("wind", 0.0))
			var stk: float = float(kin.get("strike", 0.0))
			if wind > 0.08 and w < hit_t:
				if is_axe and debris:
					_part_sprite(c, "steam_jet", xf.origin + Vector2(-10.0, -8.0), PI + 0.45, Vector2(96.0, 62.0) * wind, Color(1.0, 0.72, 0.42, 0.56 * wind * al), false)
				elif not quiet:
					_boss_sprite(c, "boss_bell_wave", port, w * 4.5, Vector2.ONE * (62.0 + 26.0 * (1.0 - wind)), Color(1.0, 0.86, 0.52, 0.48 * wind * al), true)
			if stk > 0.08 and w >= hit_t - 0.10 and w < hit_t + 0.14:
				var arc_p: Vector2 = origin + Vector2(82.0, -8.0)
				_combat_sprite(c, "slash_steel", arc_p, -0.40 + stk * 0.48, Vector2(174.0, 186.0), Color(1.0, 0.90, 0.72, 0.78 * stk * al), false)
				_paint_add(c, Finish.EDGE, arc_p + Vector2(14.0, 4.0), -0.22 + stk * 0.36, Vector2(168.0, 178.0), col, 0.68 * stk * al)
			if w >= hit_t - 0.04 and w < hit_t + 0.30:
				var u: float = clampf((w - (hit_t - 0.04)) / 0.34, 0.0, 1.0)
				var pwr: float = (1.0 - u) * al
				var wave_t: float = clampf((w - (hit_t - 0.04)) / 0.05, 0.0, 1.0)
				var head: Vector2 = port.lerp(goal, 1.0 - pow(1.0 - wave_t, 2.2))
				var axis: float = port.angle_to_point(goal)
				_line_flow(c, port.lerp(head, 0.25), head + Vector2.from_angle(axis) * 18.0, 16.0, 36.0, -14.0 * (1.0 - u), MODE_FLOW, col, 0.72 * pwr, 14)
			if w >= hit_t and w < hit_t + 0.30:
				var hu: float = clampf((w - hit_t) / 0.30, 0.0, 1.0)
				var hp: float = (1.0 - hu) * al
				var floor_p := Vector2(goal.x, minf(650.0, goal.y + 158.0))
				_combat_sprite(c, "shock_ring", floor_p, 0.0, Vector2(165.0 + 95.0 * hu, 56.0 + 28.0 * hu), Color(1.0, 0.90, 0.72, 0.78 * hp), false)
				_zone_sprite(c, "hot_brand", floor_p, 0.0, Vector2(190.0 + 55.0 * hu, 62.0 + 18.0 * hu), Color(1.0, 0.84, 0.58, 0.72 * hp), false)
				_combat_sprite(c, "blast_burst", goal, hu * 0.65, Vector2.ONE * (140.0 + 68.0 * hu), Color(1.0, 0.88, 0.66, 0.82 * hp), true)
				if not quiet:
					_glow_add(c, goal, 96.0 * hp, Color(col, 0.60 * hp))
					_paint_add(c, Finish.RAYS, goal, hu * 0.5, Vector2.ONE * (155.0 + 70.0 * hu), Color("ffe49a"), 0.72 * hp)
				if debris:
					_part_sprite(c, "spark_burst", goal - Vector2(14.0, 0.0), PI, Vector2(150.0, 132.0), Color(1.0, 0.86, 0.60, 0.84 * hp), true)
					for k in 3:
						var ang: float = -PI * 0.75 + float(k) * 0.62
						var mp: Vector2 = goal + Vector2.from_angle(ang) * (22.0 + 62.0 * hu) + Vector2(0.0, 38.0 * hu * hu)
						_frag_sprite(c, "flame" if is_axe else "metal", mp, ang + hu * 2.4, 34.0, Color(1.0, 0.90, 0.70, 0.88 * hp), is_axe)

		"reap_hook":
			var col: Color = Color("6ce0c6") if mild else Color("e84868")
			if w >= 0.08 and w < 0.42:
				var u: float = clampf((w - 0.08) / 0.34, 0.0, 1.0)
				var pwr: float = sin(PI * clampf(u * 1.15, 0.0, 1.0)) * (1.0 - u * 0.45) * al
				# Inward reaping sweep: curves from behind/below target BACK toward the diver!
				var far_p: Vector2 = goal + Vector2(58.0, 22.0)
				var pull_p: Vector2 = goal + Vector2(-115.0, -30.0)
				var sweep_t: float = smoothstep(0.08, 0.24, w)
				var head: Vector2 = far_p.lerp(pull_p, sweep_t)
				_line_flow(c, far_p.lerp(head, 0.15), head, 20.0, 8.0, -44.0 * (1.0 - u * 0.5), MODE_FLOW, col, 0.82 * pwr, 16)
				_combat_sprite(c, "slash_blood", goal + Vector2(-14.0, -6.0), PI - 0.32 - u * 0.45, Vector2(168.0, 178.0), Color(col.lerp(Color.WHITE, 0.24), 0.82 * pwr), false)
				_paint_add(c, Finish.EDGE, goal + Vector2(-18.0, -4.0), PI - 0.25, Vector2(158.0, 166.0), col.lightened(0.18), 0.64 * pwr)
			if w >= 0.18 and w < 0.44:
				var hu: float = clampf((w - 0.18) / 0.26, 0.0, 1.0)
				var hp: float = (1.0 - hu) * al
				_combat_sprite(c, "hit_splatter", goal + Vector2(-24.0 * hu, -8.0 * hu), PI + hu * 0.5, Vector2.ONE * (132.0 + 48.0 * hu), Color(col.lerp(Color.WHITE, 0.20), 0.84 * hp), false)
				if not quiet:
					_glow_add(c, goal, 78.0 * hp, Color(col, 0.56 * hp))
				if debris:
					_frag_sprite(c, "sparks" if mild else "drops", goal - Vector2(28.0 * hu, 6.0 * hu), PI - 0.2, 86.0 * (0.7 + 0.3 * hp), Color(col.lerp(Color.WHITE, 0.30), 0.86 * hp), true)

		"lunge_thrust":
			var col := Color("f5cc74")
			var stk: float = float(kin.get("strike", 0.0))
			if w >= 0.07 and w < 0.36:
				var u: float = clampf((w - 0.07) / 0.29, 0.0, 1.0)
				var pwr: float = (1.0 - u * 0.65) * maxf(stk, 0.35) * al
				var axis: float = origin.angle_to_point(goal)
				var dir := Vector2.from_angle(axis)
				var reach_p: Vector2 = port.lerp(goal, smoothstep(0.07, 0.18, w))
				var span: float = maxf(60.0, port.distance_to(reach_p))
				_combat_sprite(c, "pierce_cone", port.lerp(reach_p, 0.55), axis, Vector2(clampf(span * 0.68, 110.0, 240.0), 82.0), Color(1.0, 0.94, 0.82, 0.46 * pwr), false)
				_line_flow(c, port, reach_p, 14.0, 26.0, 0.0, MODE_FLOW, col, 0.58 * pwr, 14)
				_paint_add(c, Finish.FILM, port.lerp(reach_p, 0.68), axis, Vector2(24.0, 92.0), col, 0.62 * pwr)
			if w >= 0.18 and w < 0.42:
				var hu: float = clampf((w - 0.18) / 0.24, 0.0, 1.0)
				var hp: float = (1.0 - hu) * al
				var axis: float = origin.angle_to_point(goal)
				if not quiet:
					_glow_add(c, goal, 78.0 * hp, Color(col, 0.58 * hp))
					_part_sprite(c, "arc_spark", goal, axis, Vector2.ONE * (124.0 + 44.0 * hu), Color(1.0, 0.92, 0.72, 0.84 * hp), true)
					_paint_add(c, Finish.RAYS, goal, axis, Vector2.ONE * (135.0 + 55.0 * hu), Color("ffe4a2"), 0.72 * hp)
				if debris:
					for k in 3:
						var ang: float = axis + PI + (float(k) - 1.0) * 0.55
						_frag_sprite(c, "metal", goal + Vector2.from_angle(ang) * (16.0 + 52.0 * hu), ang + hu * 2.0, 30.0, Color(1.0, 0.92, 0.78, 0.88 * hp), false)

		"twin_jab":
			var col: Color = Color("6ce0c6") if mild else Color("ff7860")
			for j in 2:
				var hit_j: float = 0.12 + float(j) * 0.14
				var lw: float = w - (hit_j - 0.06)
				if lw >= 0.0 and lw < 0.22:
					var u: float = lw / 0.22
					var hp: float = (1.0 - u) * al
					var tilt: float = -0.34 if j == 0 else 0.34
					var base_p: Vector2 = goal + Vector2(-78.0, -24.0 if j == 0 else 24.0)
					var tip_p: Vector2 = goal + Vector2(26.0, 14.0 if j == 0 else -14.0)
					_paint_add(c, Finish.TRAIL, base_p.lerp(tip_p, 0.5), base_p.angle_to_point(tip_p), Vector2(base_p.distance_to(tip_p), 28.0 * (1.0 - u * 0.4)), col, 0.82 * hp)
					if w >= hit_j:
						var cu: float = clampf((w - hit_j) / 0.16, 0.0, 1.0)
						var cp: float = (1.0 - cu) * al
						_combat_sprite(c, "hit_splatter", goal, tilt + cu * 0.4, Vector2.ONE * (104.0 + 38.0 * cu), Color(col.lerp(Color.WHITE, 0.25), 0.78 * cp), false)
						if not quiet:
							_part_sprite(c, "arc_spark", goal, tilt, Vector2.ONE * (96.0 + 32.0 * cu), Color(1.0, 0.88, 0.76, 0.82 * cp), true)

		"tether_yank":
			var col := Color("70e0c8")
			Ribbon._ensure_loaded()
			var chain_tex: Texture2D = Ribbon._ribbons.get("spine", Ribbon._ribbons.get("biomech", null))
			if w >= 0.02 and w < 0.50:
				var fly_t: float = clampf((w - 0.02) / 0.28, 0.0, 1.0)
				var ret_t: float = clampf((w - 0.36) / 0.14, 0.0, 1.0)
				var anchor_p: Vector2 = port.lerp(goal, fly_t * (1.0 - ret_t * 0.82))
				var sag: float = (1.0 - smoothstep(0.26, 0.35, w)) * 34.0 * sin(fly_t * PI)
				var steps := 14
				var pts := PackedVector2Array()
				var ws := PackedFloat32Array()
				pts.resize(steps + 1)
				ws.resize(steps + 1)
				var norm: Vector2 = (anchor_p - xf.origin).normalized().orthogonal() if xf.origin.distance_squared_to(anchor_p) > 4.0 else Vector2.UP
				for i in steps + 1:
					var u := float(i) / float(steps)
					pts[i] = xf.origin.lerp(anchor_p, u) + norm * (sag * sin(PI * u))
					ws[i] = lerpf(5.0, 3.6, u)
				if chain_tex != null:
					_skin_strip(c, chain_tex, pts, ws, 3.2, Color("d8eef0", al))
				_line_flow(c, xf.origin, anchor_p, 6.0, 8.0, sag * 0.5, MODE_FLOW, col, 0.45 * al, 12)
				Art.sprite(c, "hook", anchor_p, xf.origin.angle_to_point(anchor_p), 56.0, Color(1.0, 1.0, 1.0, al))
			if w >= 0.33 and w < 0.52:
				var hu: float = clampf((w - 0.33) / 0.19, 0.0, 1.0)
				var hp: float = (1.0 - hu) * al
				if not quiet:
					_glow_add(c, goal, 76.0 * hp, Color(col, 0.60 * hp))
					_part_sprite(c, "arc_spark", goal, PI, Vector2.ONE * (118.0 + 40.0 * hu), Color(0.75, 0.98, 0.94, 0.84 * hp), true)
				_paint_add(c, Finish.TRAIL, goal.lerp(xf.origin, 0.25), goal.angle_to_point(xf.origin), Vector2(140.0, 26.0), col, 0.72 * hp)

		"maw_chomp":
			var col: Color = Color("6ce0c6") if mild else Color("ff3b5c")
			if w >= 0.06 and w < 0.40:
				var u: float = clampf((w - 0.06) / 0.34, 0.0, 1.0)
				var pwr: float = (1.0 - u) * al
				var snap: float = smoothstep(0.06, 0.16, w)
				_line_flow(c, port, port.lerp(goal, snap), 14.0, 20.0, 12.0 * sin(u * PI), MODE_BIO_SURGE, col, 0.72 * pwr, 14)
				# Closing upper & lower organic jaw crescents at target.
				var jaw_gap: float = (1.0 - snap) * 34.0
				_combat_sprite(c, "slash_blood", goal + Vector2(-8.0, -jaw_gap), 0.35 + snap * 0.25, Vector2(148.0, 126.0), Color(col.lerp(Color.WHITE, 0.20), 0.84 * pwr), false)
				_combat_sprite(c, "slash_blood", goal + Vector2(-8.0, jaw_gap), -0.35 - snap * 0.25, Vector2(148.0, -126.0), Color(col.lerp(Color.WHITE, 0.20), 0.84 * pwr), false)
			if w >= 0.16 and w < 0.42:
				var hu: float = clampf((w - 0.16) / 0.26, 0.0, 1.0)
				var hp: float = (1.0 - hu) * al
				_combat_sprite(c, "hit_splatter", goal, hu * 0.5, Vector2.ONE * (140.0 + 52.0 * hu), Color(col.lerp(Color.WHITE, 0.22), 0.86 * hp), false)
				if debris:
					_boss_sprite(c, "elite_blood_mist", goal, hu * 0.6, Vector2.ONE * (120.0 + 44.0 * hu), Color(col, 0.62 * hp), true)

		"shield_ram":
			var col := Color("f0a854")
			var stk: float = float(kin.get("strike", 0.0))
			if stk > 0.04:
				var sh_h: float = maxf(dims.x, dims.y) * 1.42
				_combat_sprite(c, "ward_barrier", xf.origin + Vector2(16.0, 0.0), 0.0, Vector2(sh_h * 0.68, sh_h), Color(col.lerp(Color.WHITE, 0.35), 0.78 * stk * al), true)
			if w >= 0.04 and w < 0.38:
				var u: float = clampf((w - 0.04) / 0.34, 0.0, 1.0)
				var pwr: float = (1.0 - u) * al
				var head: Vector2 = port.lerp(goal, 1.0 - pow(1.0 - clampf((w - 0.04) / 0.11, 0.0, 1.0), 2.2))
				var axis: float = port.angle_to_point(goal)
				_line_flow(c, port.lerp(head, 0.58), head, 14.0, 36.0, 0.0, MODE_FLOW, col, 0.58 * pwr, 14)
				_combat_sprite(c, "slash_steel", head - Vector2.from_angle(axis) * 20.0, axis, Vector2(110.0, 142.0), Color(col.lerp(Color.WHITE, 0.40), 0.76 * pwr), true)
			if w >= 0.15 and w < 0.38:
				var hu: float = clampf((w - 0.15) / 0.23, 0.0, 1.0)
				var hp: float = (1.0 - hu) * al
				if not quiet:
					_glow_add(c, goal, 82.0 * hp, Color(col, 0.58 * hp))
					_part_sprite(c, "arc_spark", goal, 0.0, Vector2.ONE * (126.0 + 44.0 * hu), Color(1.0, 0.90, 0.72, 0.84 * hp), true)

		"shield_brace":
			if w < 0.52:
				var pwr: float = smoothstep(0.0, 0.08, w) * (1.0 - smoothstep(0.28, 0.52, w)) * al
				var col := Color("a8f0e8") if wid in ["mirror", "evo_superconduct_wall"] else (Color("f5dfa0") if wid == "aegis" else (Color("ff7c8e") if wid == "thorn" and not mild else Color("98dcd8")))
				var sh_h: float = maxf(dims.x, dims.y) * 1.48
				_combat_sprite(c, "ward_barrier", xf.origin + Vector2(20.0, 0.0), 0.0, Vector2(sh_h * 0.64, sh_h), Color(col, 0.66 * pwr), true)
				var zkey := "frost_cage" if wid in ["mirror", "evo_superconduct_wall"] else ("hex_brand" if wid in ["thorn", "evo_carapace_shield"] else "prism_field")
				_zone_sprite(c, zkey, xf.origin, t_sec * 0.4, Vector2.ONE * (sh_h * 0.92), Color(col, 0.42 * pwr), false)

		"flame_channel":
			if w >= 0.04 and w < 0.38:
				var reach_t: float = smoothstep(0.04, 0.19, w)
				var heat: float = smoothstep(0.04, 0.09, w) * (1.0 - smoothstep(0.24, 0.38, w)) * al
				if heat > 0.02:
					var end: Vector2 = port.lerp(goal, reach_t)
					var dir: Vector2 = port.direction_to(end) if port.distance_squared_to(end) > 4.0 else Vector2.RIGHT
					var norm: Vector2 = dir.orthogonal()
					var steps := 20
					var pts := PackedVector2Array()
					var ws := PackedFloat32Array()
					pts.resize(steps + 1)
					ws.resize(steps + 1)
					for j in steps + 1:
						var u := float(j) / float(steps)
						pts[j] = port.lerp(end, u) + norm * (sin(u * 10.0 - w * 24.0) * 7.0 * u)
						ws[j] = (12.0 + 40.0 * pow(u, 0.65)) * (0.85 + 0.15 * heat)
					_flow_strip(c, pts, ws, MODE_FLAME, Color(1.0, 0.95, 0.86), 0.72 * heat)
					if debris:
						for k in 4:
							var su: float = fposmod(float(k) * 0.25 + w * 2.0, 1.0)
							_frag_sprite(c, "smoke", port.lerp(end, su) + Vector2(0.0, -12.0 - 14.0 * su), dir.angle() + float(k), 48.0 + 54.0 * su, Color(0.22, 0.15, 0.12, 0.34 * heat), false)
					if w >= 0.20:
						_boss_sprite(c, "boss_aura_fire", end - dir * 12.0, dir.angle() + w * 3.0, Vector2(84.0, 132.0), Color(1.0, 0.88, 0.66, 0.64 * heat), true)

		"arc_chain":
			var electric := Color("42e8ff")
			var shots: int = 2 if wid == "evo_jellyfish" else 1
			var ports: PackedVector2Array = f.get("ports", PackedVector2Array())
			for si in shots:
				var hit_s: float = (0.24 if wid == "evo_jellyfish" else 0.22) + float(si) * 0.14
				var start_s: float = hit_s - 0.16
				if w >= start_s and w < hit_s + 0.18:
					var u: float = clampf((w - start_s) / 0.34, 0.0, 1.0)
					var pwr: float = sin(PI * clampf(u * 1.1, 0.0, 1.0)) * al
					var muzzle: Vector2 = ports[si] if si < ports.size() else port
					var bow: float = (22.0 if si == 0 else -22.0) * sin(u * PI)
					_line_flow(c, muzzle, goal, 16.0, 20.0, bow, MODE_ELECTRIC, electric, 0.90 * pwr, 16)
					_part_sprite(c, "arc_bolt", muzzle.lerp(goal, 0.5), muzzle.angle_to_point(goal), Vector2(maxf(72.0, muzzle.distance_to(goal) * 0.88), 54.0), Color(0.75, 0.96, 1.0, 0.72 * pwr), true)
					if w >= hit_s and not quiet:
						var hu: float = clampf((w - hit_s) / 0.18, 0.0, 1.0)
						_part_sprite(c, "arc_spark", goal, float(si), Vector2.ONE * (132.0 + 44.0 * hu), Color(0.76, 0.98, 1.0, 0.86 * (1.0 - hu) * al), true)

		"buckshot":
			if w < 0.20:
				var u: float = w / 0.20
				var pwr: float = (1.0 - u) * al
				var axis: float = f.angle
				_combat_sprite(c, "blast_burst", port + Vector2.from_angle(axis) * 18.0, axis, Vector2(96.0 + 46.0 * u, 118.0 + 52.0 * u), Color(1.0, 0.88, 0.62, 0.78 * pwr), true)
				if debris:
					_part_sprite(c, "spark_burst", port + Vector2.from_angle(axis) * 28.0, axis, Vector2(128.0, 112.0) * pwr, Color(1.0, 0.86, 0.60, 0.82 * pwr), true)
					_frag_sprite(c, "smoke", port + Vector2(16.0, -14.0 * u), axis, 54.0 + 36.0 * u, Color(0.32, 0.28, 0.24, 0.44 * pwr), false)

		"mortar_lob":
			if w >= 0.10 and w < 0.36:
				var u: float = clampf((w - 0.10) / 0.26, 0.0, 1.0)
				var pwr: float = (1.0 - u) * al
				var axis: float = f.angle
				if not quiet:
					_paint_add(c, Finish.RAYS, port, axis, Vector2.ONE * (86.0 * pwr), Color("ffd884"), 0.72 * pwr)
				if debris:
					_part_sprite(c, "steam_puff", port + Vector2.from_angle(axis) * (18.0 + 32.0 * u), axis, Vector2.ONE * (64.0 + 54.0 * u), Color(0.76, 0.70, 0.62, 0.56 * pwr), false)

		"bow_draw":
			var draw_t: float = float(f.get("bow_draw", 0.0))
			if draw_t > 0.08 and not quiet:
				var nock: Vector2 = xf * Vector2(-dims.x * 0.16, 0.0)
				_part_sprite(c, "sacred_mote", nock, t_sec * 2.4, Vector2.ONE * (46.0 * draw_t), Color(1.0, 0.94, 0.78, 0.56 * draw_t * al), true)
			if w >= 0.12 and w < 0.26 and not quiet:
				var ru: float = (w - 0.12) / 0.14
				_paint_add(c, Finish.FILM, port, f.angle, Vector2(18.0, 62.0 * (0.7 + 0.5 * ru)), Color("ffe6a8"), 0.58 * (1.0 - ru) * al)
			if wid == "harpoon" and w >= 0.10 and w < 0.36:
				var hu: float = clampf((w - 0.10) / 0.26, 0.0, 1.0)
				_line_flow(c, port, port.lerp(goal, hu), 5.0, 7.0, -18.0 * sin(hu * PI), MODE_FLOW, Color("ffb870"), 0.56 * (1.0 - hu * 0.4) * al, 12)

		"ritual_manifest":
			# Magic manifests AT THE TARGET (or siphons BACK to chalice) — never a flat colored beam from hand!
			if wid == "venom":
				return
			# Quiet local focus sigil at the staff/relic tip during channeling.
			if w < 0.34 and not quiet:
				var ch: float = smoothstep(0.0, 0.10, w) * (1.0 - smoothstep(0.22, 0.34, w)) * al
				var fcol := Color("73e7ff") if wid == "frost" else (Color("ff9952") if wid == "sun" else (Color("99abff") if wid == "storm" else (Color("6ce0c6") if wid == "blood" and mild else (Color("ff5c7c") if wid == "blood" else Color("c48aff")))))
				_paint_add(c, Finish.SIGIL, port, t_sec * 1.4, Vector2.ONE * (62.0 + 18.0 * ch), fcol, 0.58 * ch)
			match wid:
				"frost":
					# Ground rune builds under target -> crystalline ice spire erupts UPWARD from ground!
					var floor_p := Vector2(goal.x, minf(650.0, goal.y + 132.0))
					if w >= 0.06 and w < 0.46:
						var ru: float = smoothstep(0.06, 0.18, w) * (1.0 - smoothstep(0.36, 0.46, w)) * al
						_zone_sprite(c, "frost_cage", floor_p, t_sec * 0.4, Vector2(180.0, 78.0), Color(0.75, 0.96, 1.0, 0.68 * ru), false)
					if w >= 0.28 and w < 0.58:
						var hu: float = clampf((w - 0.28) / 0.30, 0.0, 1.0)
						var hp: float = (1.0 - hu) * al
						var rise: float = smoothstep(0.0, 0.35, hu)
						_part_sprite(c, "frost_mist", goal + Vector2(0.0, 32.0 - 48.0 * rise), hu * 0.3, Vector2(150.0, 185.0 * (0.5 + 0.5 * rise)), Color(0.80, 0.97, 1.0, 0.80 * hp), true)
						for k in 3:
							var sx: float = float(k - 1) * 34.0
							var ip := Vector2(goal.x + sx, lerpf(floor_p.y, goal.y - 24.0, rise))
							_frag_sprite(c, "ice", ip, (float(k - 1) * 0.22), 68.0 + 22.0 * rise, Color(0.84, 0.98, 1.0, 0.90 * hp), true)
						if not quiet:
							_part_sprite(c, "arc_spark", goal, 0.0, Vector2.ONE * (128.0 + 42.0 * hu), Color(0.78, 0.98, 1.0, 0.82 * hp), true)
				"sun":
					# Ground brand ignites -> solar flare DESCENDS from above onto target!
					if w >= 0.06 and w < 0.36:
						var ru: float = smoothstep(0.06, 0.16, w) * (1.0 - smoothstep(0.28, 0.36, w)) * al
						_zone_sprite(c, "hot_brand", goal + Vector2(0.0, 88.0), 0.0, Vector2(175.0, 66.0), Color(1.0, 0.82, 0.48, 0.68 * ru), false)
					if w >= 0.22 and w < 0.54:
						var hu: float = clampf((w - 0.22) / 0.32, 0.0, 1.0)
						var hp: float = (1.0 - hu) * al
						var drop_y: float = lerpf(-160.0, 0.0, smoothstep(0.0, 0.32, hu))
						var sun_p := goal + Vector2(0.0, drop_y)
						_boss_sprite(c, "boss_aura_fire", sun_p, hu * 2.2, Vector2.ONE * (135.0 + 65.0 * hu), Color(1.0, 0.86, 0.52, 0.82 * hp), true)
						_combat_sprite(c, "blast_burst", goal, hu * 0.6, Vector2.ONE * (145.0 + 60.0 * hu), Color(1.0, 0.90, 0.64, 0.84 * hp), true)
						if not quiet:
							_paint_add(c, Finish.RAYS, sun_p, hu * 0.8, Vector2.ONE * (165.0 + 55.0 * hu), Color("ffe48a"), 0.80 * hp)
				"storm":
					# Sky-charge gathers high above target -> vertical lightning strikes DOWN from the sky!
					var sky_p := goal + Vector2(0.0, -245.0)
					if w >= 0.06 and w < 0.34:
						var su: float = smoothstep(0.06, 0.20, w) * (1.0 - smoothstep(0.28, 0.34, w)) * al
						_boss_sprite(c, "boss_abyss_vortex", sky_p, t_sec * 2.4, Vector2(140.0, 68.0), Color(0.68, 0.82, 1.0, 0.76 * su), true)
					if w >= 0.22 and w < 0.52:
						var hu: float = clampf((w - 0.22) / 0.30, 0.0, 1.0)
						var hp: float = (1.0 - hu) * al
						_line_flow(c, sky_p, goal + Vector2(0.0, 16.0), 22.0, 30.0, 10.0 * sin(w * 28.0), MODE_ELECTRIC, Color("84b8ff"), 0.94 * hp, 18)
						_part_sprite(c, "arc_bolt", sky_p.lerp(goal, 0.5), PI * 0.5, Vector2(260.0, 74.0), Color(0.80, 0.92, 1.0, 0.82 * hp), true)
						_combat_sprite(c, "shock_ring", goal + Vector2(0.0, 74.0), 0.0, Vector2(175.0 + 75.0 * hu, 56.0 + 22.0 * hu), Color(0.78, 0.90, 1.0, 0.76 * hp), true)
						if not quiet:
							_part_sprite(c, "arc_spark", goal, hu * 1.4, Vector2.ONE * (152.0 + 54.0 * hu), Color(0.82, 0.94, 1.0, 0.90 * hp), true)
				"blood":
					# REVERSE SIPHON: organic crimson/teal vein pulls FROM target BACK into the chalice!
					var bcol: Color = Color("6ce0c6") if mild else Color("ff3b60")
					if w >= 0.10 and w < 0.50:
						var u: float = clampf((w - 0.10) / 0.40, 0.0, 1.0)
						var pwr: float = sin(PI * u) * al
						var pull_head: Vector2 = goal.lerp(port, smoothstep(0.10, 0.36, w))
						_line_flow(c, goal, pull_head, 16.0, 10.0, -42.0 * sin(PI * u), MODE_BIO_SURGE, bcol, 0.88 * pwr, 18)
						_combat_sprite(c, "hit_splatter", goal, u * 0.8, Vector2.ONE * (112.0 + 34.0 * u), Color(bcol.lerp(Color.WHITE, 0.2), 0.76 * pwr), false)
						if not quiet:
							_glow_add(c, port, 46.0 * pwr, Color(bcol.lightened(0.2), 0.62 * pwr))
						if debris:
							_frag_sprite(c, "sparks" if mild else "drops", goal.lerp(port, u), goal.angle_to_point(port), 58.0, Color(bcol.lerp(Color.WHITE, 0.25), 0.82 * pwr), true)
				"hex", "evo_singularity":
					# Occult vortex / singularity expands at target then IMPLODES inward!
					var hcol := Color("b868ff")
					if w >= 0.06 and w < 0.54:
						var u: float = clampf((w - 0.06) / 0.48, 0.0, 1.0)
						var implode: float = smoothstep(0.45, 0.75, u)
						var sz: float = lerpf(168.0, 62.0, implode) + (1.0 - implode) * 28.0 * sin(u * PI)
						var pwr: float = (1.0 - smoothstep(0.75, 1.0, u)) * al
						_zone_sprite(c, "hex_brand", goal, t_sec * 0.9, Vector2.ONE * sz, Color(hcol.lerp(Color.WHITE, 0.25), 0.72 * pwr), false)
						_boss_sprite(c, "boss_abyss_vortex", goal, -t_sec * 2.1, Vector2.ONE * (sz * 1.12), Color(hcol, 0.78 * pwr), true)
						if w >= 0.28 and w < 0.52 and not quiet:
							var iu: float = (w - 0.28) / 0.24
							_paint_add(c, Finish.FILM, goal, iu * 1.2, Vector2.ONE * (155.0 * (1.0 - iu * 0.55)), hcol.lightened(0.25), 0.78 * (1.0 - iu) * al)
							_part_sprite(c, "arc_spark", goal, iu * 2.0, Vector2.ONE * (124.0 * (1.0 - iu * 0.4)), Color(0.86, 0.74, 1.0, 0.84 * (1.0 - iu) * al), true)
				"evo_ocular_reliquary":
					if w >= 0.08 and w < 0.54:
						var u: float = clampf((w - 0.08) / 0.46, 0.0, 1.0)
						var pwr: float = sin(PI * clampf(u * 1.05, 0.0, 1.0)) * al
						_boss_sprite(c, "boss_eye_halo", goal + Vector2(0.0, -48.0), t_sec * 1.2, Vector2.ONE * (130.0 + 36.0 * u), Color(1.0, 0.92, 0.68, 0.78 * pwr), true)
						_zone_sprite(c, "blight_cloud", goal, u * 0.5, Vector2.ONE * (152.0 + 48.0 * u), Color(0.74, 0.96, 0.52, 0.68 * pwr), false)
						if debris:
							_part_sprite(c, "spore_wisp", goal + Vector2(0.0, -18.0 * u), -u * 0.4, Vector2.ONE * (138.0 + 44.0 * u), Color(0.78, 0.98, 0.56, 0.72 * pwr), true)
