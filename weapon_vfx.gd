extends RefCounted
# 武器实时动态特效与异质融合挂件渲染器（V2.0 品质呼吸光 + 元素环绕 + 12 终极兵器专属演出 + 五系融合叠层）
# 严格仅使用 CanvasItem 原生 API、PartVfx 与 CombatBrush（不调用 engine_room 专属 glow()），100% 兼容战斗与实验室预览。

const PartVfx := preload("res://part_vfx.gd")
const Brush := preload("res://combat_brush.gd")
const Art := preload("res://weapon_art.gd")

const QUALITY_COLORS := {
	"white": Color("c8c4bc"),
	"green": Color("6fd68a"),
	"blue": Color("5cc8ff"),
	"purple": Color("c47aff"),
	"gold": Color("ffbe42"),
	"crimson": Color("ff3b5c"),
}

const QUALITY_RANK := {
	"white": 0, "green": 1, "blue": 2, "purple": 3, "gold": 4, "crimson": 5,
}

static func _q_rank(fx: Dictionary) -> int:
	return int(QUALITY_RANK.get(str(fx.get("weapon_quality", "white")), 0))

static func _q_color(fx: Dictionary) -> Color:
	return QUALITY_COLORS.get(str(fx.get("weapon_quality", "white")), QUALITY_COLORS.white)

static func _local_pt(center: Vector2, angle: float, local_offset: Vector2) -> Vector2:
	return center + local_offset.rotated(angle)

static func draw_held_back(ci: CanvasItem, id: String, elem: String, p: Vector2, angle: float, size: float, t: float, burst: float, fx: Dictionary, compact: bool, mild: bool):
	var q_rank := _q_rank(fx)
	var lv := int(fx.get("weapon_level", 0))
	var is_ult := id.begins_with("evo_")
	var sc := clampf(size / 140.0, 0.32, 1.4)
	var xf := Transform2D.IDENTITY

	# 1. 品质呼吸光（蓝品起步，金/绯红与出手爆发显著增强；与元素光分离）
	if q_rank >= 2 or is_ult or (q_rank == 1 and burst > 0.2):
		var qcol := _q_color(fx)
		var breath := 0.55 + 0.45 * sin(t * 4.2 + float(id.hash() % 13))
		var base_a := 0.0
		match q_rank:
			1: base_a = burst * 0.14
			2: base_a = lerpf(0.08, 0.16, breath) + burst * 0.16
			3: base_a = lerpf(0.12, 0.22, breath) + burst * 0.22
			4: base_a = lerpf(0.16, 0.28, breath) + burst * 0.28
			5: base_a = lerpf(0.20, 0.34, breath) + burst * 0.34
			_: base_a = lerpf(0.10, 0.18, breath) + burst * 0.18
		if compact:
			base_a *= 0.65
		var rad := size * (0.46 + 0.08 * breath + 0.16 * burst)
		PartVfx._draw_glow(ci, xf, p, rad, Color(qcol.r, qcol.g, qcol.b, clampf(base_a, 0.0, 0.65)))

	if compact and burst < 0.2 and not is_ult:
		return

	# 2. 终极兵器专属后层动态特效
	match id:
		"evo_jellyfish":
			var count := 2 if compact else 4
			for k in count:
				var root_p := _local_pt(p, angle, Vector2(-size * 0.12 + float(k) * size * 0.10, size * 0.16))
				var pts := PackedVector2Array()
				var ws := PackedFloat32Array()
				for s in 10:
					var f := float(s) / 9.0
					var whip := (14.0 + 16.0 * burst) * sc * f * f
					var wave := sin(t * 9.0 + float(k) * 1.7 - f * 5.0) * whip
					var drift := Vector2(-f * size * 0.26 + wave * 0.5, f * size * 0.55 + cos(t * 6.5 + float(k) - f * 3.6) * whip * 0.35)
					pts.append(root_p + drift.rotated(angle * 0.35))
					ws.append((3.8 - 3.0 * f) * sc)
				Brush.tapered_strip(ci, pts, ws, Color("5ceeff", 0.78) if k % 2 == 0 else Color("e058ff", 0.74))
			return
		"evo_singularity":
			var orb_p := _local_pt(p, angle, Vector2(size * 0.24, 0.0))
			PartVfx.draw_boss_seal(ci, xf, "boss_abyss_vortex", orb_p, size * (0.42 + 0.14 * burst), t * 1.9, Color("b84dff", 0.72 + 0.22 * burst), 0.92)
			if not compact:
				PartVfx.draw_endless_abyss_veil(ci, xf, orb_p, 0.58 * sc, t, 0.4)
			return
		"evo_sacred_wheel":
			var hub := _local_pt(p, angle, Vector2(-size * 0.10, 0.0))
			PartVfx.draw_boss_seal(ci, xf, "boss_sacred_seal", hub, size * (0.48 + 0.14 * burst), t * 1.4, Color("f5e2a8", 0.62 + 0.24 * burst), 1.0)
			if not compact:
				PartVfx.draw_sacred_motes(ci, xf, _local_pt(p, angle, Vector2(size * 0.10, 0.0)), t, 0.6, 0.95 + burst * 0.8, 0.82 * sc)
			return
		"evo_flesh_maw":
			var bcol := Color("76d4b8") if mild else Color("ff2e55")
			PartVfx.draw_blood_mist(ci, xf, _local_pt(p, angle, Vector2(size * 0.08, 0.0)), t, 0.3, 0.9 + burst * 0.8, 0.82 * sc, bcol)
			return
		"evo_ocular_rifle":
			PartVfx.draw_spores(ci, xf, _local_pt(p, angle, Vector2(size * 0.06, -size * 0.04)), t, 0.7, Color("99ff33"), 0.95 + burst * 0.8, 0.80 * sc, mild)
			return
		"evo_ocular_reliquary":
			PartVfx.draw_sacred_motes(ci, xf, _local_pt(p, angle, Vector2(size * 0.16, 0.0)), t, 0.2, 0.95 + burst * 0.8, 0.82 * sc)
			if not compact:
				for k in 3:
					var root_p := _local_pt(p, angle, Vector2(size * 0.14, (-0.10 + float(k) * 0.12) * size))
					var pts := PackedVector2Array()
					var ws := PackedFloat32Array()
					for s in 9:
						var f := float(s) / 8.0
						var whip := (10.0 + 12.0 * burst) * sc * f * f
						pts.append(root_p + Vector2(-f * size * 0.22 + sin(t * 7.8 + float(k) * 2.1 - f * 4.5) * whip * 0.4, f * size * 0.44))
						ws.append((3.0 - 2.3 * f) * sc)
					Brush.tapered_strip(ci, pts, ws, Color("ffdf7a", 0.72) if k % 2 == 0 else Color("5ceeff", 0.68))
			return
		"evo_magma_axe":
			PartVfx.draw_steam_vent(ci, xf, _local_pt(p, angle, Vector2(-size * 0.10, -size * 0.18)), angle - PI * 0.68, t, 0.2, 0.9 + burst * 0.9, 0.82 * sc)
			PartVfx.draw_embers(ci, xf, p, t, 0.5, 1.0 + burst * 1.0, 0.88 * sc)
			return
		"evo_superconduct_wall":
			PartVfx.draw_frost_mist(ci, xf, _local_pt(p, angle, Vector2(0, size * 0.22)), t, 0.3, 0.9 + burst * 0.8, 0.82 * sc)
			return
		"evo_carapace_shield":
			var bcol := Color("76d4b8") if mild else Color("ff2e55")
			PartVfx.draw_blood_mist(ci, xf, p, t, 0.2, 0.85 + burst * 0.8, 0.82 * sc, bcol)
			PartVfx.draw_spores(ci, xf, p, t, 0.8, Color("99ff33"), 0.85 + burst * 0.75, 0.76 * sc, mild)
			return
		"evo_rail_crossbow":
			PartVfx.draw_steam_vent(ci, xf, _local_pt(p, angle, Vector2(-size * 0.12, -size * 0.18)), angle - PI * 0.72, t, 0.4, 0.85 + burst * 0.9, 0.74 * sc)
			return
		"evo_bonewing_bow":
			PartVfx.draw_spores(ci, xf, _local_pt(p, angle, Vector2(size * 0.14, 0.0)), t, 0.5, Color("99ff33"), 0.85 + burst * 0.8, 0.76 * sc, mild)
			for side in [-1.0, 1.0]:
				var tip_p := _local_pt(p, angle, Vector2(-size * 0.06, side * size * 0.36))
				var pts := PackedVector2Array()
				var ws := PackedFloat32Array()
				for s in 9:
					var f := float(s) / 8.0
					var whip := (12.0 + 14.0 * burst) * sc * f * f
					pts.append(tip_p + Vector2(-f * size * 0.40, side * f * size * 0.14 + sin(t * 8.5 + side * 1.8 - f * 4.2) * whip).rotated(angle * 0.4))
					ws.append((3.4 - 2.6 * f) * sc)
				var tcol := Color("76d4b8", 0.75) if (mild and side < 0) else (Color("ff2e55", 0.76) if side < 0 else Color("99ff33", 0.72))
				Brush.tapered_strip(ci, pts, ws, tcol)
			return

	# 3. 36 把基础/中阶武器在蓝品及以上或 +5 时获得克制元素后层呼吸微粒
	if q_rank >= 3 or lv >= 5:
		var intens := (0.65 if q_rank == 3 else 0.90) + burst * 0.75
		match elem:
			"fire":
				PartVfx.draw_embers(ci, xf, p, t, 0.3, intens, 0.74 * sc)
			"frost":
				PartVfx.draw_frost_mist(ci, xf, p, t, 0.2, intens, 0.72 * sc)
			"blight":
				PartVfx.draw_spores(ci, xf, p, t, 0.4, Color("99ff33"), intens, 0.72 * sc, mild)
			"blood":
				PartVfx.draw_blood_mist(ci, xf, p, t, 0.5, intens, 0.70 * sc, Color("76d4b8") if mild else Color("ff2e55"))
			"sacred":
				PartVfx.draw_sacred_motes(ci, xf, p, t, 0.6, intens, 0.72 * sc)

static func draw_held_front(ci: CanvasItem, id: String, elem: String, p: Vector2, angle: float, size: float, t: float, burst: float, fx: Dictionary, compact: bool, mild: bool):
	var q_rank := _q_rank(fx)
	var lv := int(fx.get("weapon_level", 0))
	var is_ult := id.begins_with("evo_")
	var sc := clampf(size / 140.0, 0.32, 1.4)
	var xf := Transform2D.IDENTITY

	# 1. 异质融合挂件叠层（紫/金 1 槽，绯红 2 槽，锚定武器局部语义挂点）
	var grafts = fx.get("weapon_grafts", [])
	if grafts is Array and not grafts.is_empty():
		var anchors := [Vector2(size * 0.04, -size * 0.14), Vector2(size * 0.14, size * 0.15)]
		for idx in mini(2, grafts.size()):
			var gid := str(grafts[idx])
			if gid.begins_with("graft_"):
				var gp := _local_pt(p, angle, anchors[idx])
				Art.sprite(ci, gid, gp, angle, size * 0.34)

	if compact and burst < 0.2 and not is_ult:
		return

	# 2. 终极兵器专属前层动态特效（闪电跳动、血/熔岩滴落、公转黑曜碎晶、链锯残影）
	match id:
		"evo_jellyfish":
			var p0 := _local_pt(p, angle, Vector2(-size * 0.16, -size * 0.10))
			var p1 := _local_pt(p, angle, Vector2(size * 0.42, -size * 0.04))
			var p2 := _local_pt(p, angle, Vector2(size * 0.40, size * 0.12))
			PartVfx.draw_electric_arcs(ci, xf, p0, p1, t, 0.1, Color("5ceeff"), 0.95 + burst * 0.9, 0.72 * sc, burst > 0.35)
			if not compact:
				PartVfx.draw_electric_arcs(ci, xf, _local_pt(p, angle, Vector2(-size * 0.14, size * 0.14)), p2, t, 1.9, Color("e058ff"), 0.8 + burst * 0.8, 0.66 * sc, false)
			if burst > 0.2:
				PartVfx.draw_arc_burst(ci, p1, Color("78f0ff"), burst * 0.9, 0.85 * sc, t * 5.0)
			return
		"evo_flesh_maw":
			var dcol := Color("76d4b8") if mild else Color("ff2e55")
			var count := 4 if compact else 6
			for d in count:
				var cyc := fposmod(t * 1.15 + float(d) * 0.29, 1.0)
				var dp := _local_pt(p, angle, Vector2((-0.16 + float(d) * 0.10) * size, size * 0.12)) + Vector2(0, cyc * cyc * 34.0 * sc)
				var r := (3.2 - 2.0 * cyc) * sc
				ci.draw_circle(dp, r, Color(dcol.r, dcol.g, dcol.b, 0.92 * (1.0 - cyc * 0.8)))
			if burst > 0.2:
				Brush.sweep_crescent(ci, _local_pt(p, angle, Vector2(size * 0.20, 0)), size * 0.36, angle - 1.0, angle + 1.0, 12.0 * sc * burst, Color(dcol.r, dcol.g, dcol.b, burst * 0.85))
			return
		"evo_ocular_rifle":
			for e in 3:
				var ep := _local_pt(p, angle, Vector2((-0.06 + float(e) * 0.14) * size, -0.04 * size))
				var pulse := 0.45 + 0.55 * sin(t * 6.5 + float(e) * 1.4)
				PartVfx._draw_glow(ci, xf, ep, (9.0 + 7.0 * burst) * sc * pulse, Color("ffcf44", 0.55 * pulse))
			if burst > 0.2:
				PartVfx._draw_glow(ci, xf, _local_pt(p, angle, Vector2(size * 0.42, 0)), 30.0 * sc * burst, Color("99ff33", 0.68 * burst))
			return
		"evo_phase_rift":
			var tail := _local_pt(p, angle, Vector2(-size * 0.26, 0.0))
			var tip := _local_pt(p, angle, Vector2(size * 0.44, 0.0))
			PartVfx.draw_electric_arcs(ci, xf, tail, tip, t, 0.2, Color("5ceeff"), 1.05 + burst * 0.95, 0.78 * sc, true)
			if not compact:
				PartVfx.draw_electric_arcs(ci, xf, tail, _local_pt(p, angle, Vector2(size * 0.06, -size * 0.12)), t, 2.1, Color("ffffff"), 0.8 + burst * 0.75, 0.62 * sc, false)
			if burst > 0.2:
				PartVfx.draw_arc_burst(ci, tip, Color("9cf8ff"), burst, 0.95 * sc, t * 7.0)
			return
		"evo_singularity":
			var orb_p := _local_pt(p, angle, Vector2(size * 0.24, 0.0))
			var scount := 3 if compact else 5
			for s in scount:
				var ang := t * 2.8 + float(s) * TAU / float(scount)
				var rx := size * 0.30
				var ry := size * 0.18
				var sp := orb_p + Vector2(cos(ang) * rx, sin(ang) * ry)
				var prev := orb_p + Vector2(cos(ang - 0.35) * rx, sin(ang - 0.35) * ry)
				Brush.shard(ci, prev, sp, 2.6 * sc, Color("b84dff", 0.85))
				ci.draw_circle(sp, 2.8 * sc, Color("1a1420"))
				ci.draw_circle(sp, 1.5 * sc, Color("d48cff"))
			if burst > 0.2:
				Brush.rim(ci, orb_p, size * (0.30 + 0.18 * burst), t * 4.0, t * 4.0 + PI * 1.3, 3.2 * sc, Color("d48cff", burst))
			return
		"evo_magma_axe":
			PartVfx.draw_chainsaw_blur(ci, xf, _local_pt(p, angle, Vector2(size * 0.14, size * 0.14)), angle, size * 0.52, 0.75 + 0.25 * burst, t, 0.4, 0.72 * sc)
			var lcount := 3 if compact else 5
			for l in lcount:
				var cyc := fposmod(t * 1.25 + float(l) * 0.31, 1.0)
				var lp := _local_pt(p, angle, Vector2((-0.10 + float(l) * 0.11) * size, size * 0.10)) + Vector2(0, cyc * cyc * 34.0 * sc)
				var lr := (3.6 - 2.2 * cyc) * sc
				ci.draw_circle(lp, lr, Color("ff9922", 0.92 * (1.0 - cyc * 0.7)))
				ci.draw_circle(lp, lr * 0.5, Color("fff0a0", 0.92 * (1.0 - cyc * 0.6)))
			return
		"evo_ocular_reliquary":
			for e in 3:
				var ep := _local_pt(p, angle, Vector2((0.14 + cos(float(e) * 2.1) * 0.10) * size, sin(float(e) * 2.1) * 0.12 * size))
				var pulse := 0.4 + 0.6 * sin(t * 7.2 + float(e) * 1.6)
				var ecol := Color("ffcf44") if e % 2 == 0 else Color("5ceeff")
				PartVfx._draw_glow(ci, xf, ep, (10.0 + 8.0 * burst) * sc * pulse, Color(ecol.r, ecol.g, ecol.b, 0.60 * pulse))
			if burst > 0.2:
				Brush.sweep_crescent(ci, _local_pt(p, angle, Vector2(size * 0.24, 0)), size * 0.38, angle - 1.1, angle + 1.1, 12.0 * sc * burst, Color("ffdf7a", burst * 0.85))
			return
		"evo_sacred_wheel":
			var p0 := _local_pt(p, angle, Vector2(-size * 0.10, -size * 0.22))
			var p1 := _local_pt(p, angle, Vector2(size * 0.40, 0.0))
			PartVfx.draw_electric_arcs(ci, xf, p0, p1, t, 0.3, Color("f5e2a8"), 0.9 + burst * 0.85, 0.68 * sc, burst > 0.35)
			if burst > 0.18:
				Brush.sweep_crescent(ci, _local_pt(p, angle, Vector2(size * 0.16, 0)), size * 0.46, angle - 1.3, angle + 1.3, 14.0 * sc * burst, Color("fff0b8", burst * 0.88))
			return
		"evo_superconduct_wall":
			var tl := _local_pt(p, angle, Vector2(-size * 0.26, -size * 0.26))
			var tr := _local_pt(p, angle, Vector2(size * 0.26, -size * 0.26))
			var br := _local_pt(p, angle, Vector2(size * 0.26, size * 0.26))
			PartVfx.draw_electric_arcs(ci, xf, tl, tr, t, 0.1, Color("5ceeff"), 0.95 + burst * 0.85, 0.68 * sc, false)
			PartVfx.draw_electric_arcs(ci, xf, tl, br, t, 3.1, Color("b8fbff"), 0.8 + burst * 0.9, 0.62 * sc, burst > 0.35)
			if burst > 0.18:
				Brush.rim(ci, p, size * (0.36 + 0.14 * burst), t * 2.5, t * 2.5 + PI * 1.4, 3.5 * sc, Color("78f0ff", burst * 0.9))
			return
		"evo_carapace_shield":
			for d in (3 if compact else 5):
				var cyc := fposmod(t * 1.2 + float(d) * 0.27, 1.0)
				var dp := _local_pt(p, angle, Vector2((-0.20 + float(d) * 0.10) * size, size * 0.12)) + Vector2(0, cyc * cyc * 32.0 * sc)
				var r := (3.2 - 2.0 * cyc) * sc
				var dcol := Color("99ff33") if (d % 2 == 0 or mild) else Color("ff2e55")
				ci.draw_circle(dp, r, Color(dcol.r, dcol.g, dcol.b, 0.92 * (1.0 - cyc * 0.75)))
			if burst > 0.2:
				Brush.sweep_crescent(ci, _local_pt(p, angle, Vector2(size * 0.10, 0)), size * 0.38, angle - 1.0, angle + 1.0, 12.0 * sc * burst, Color("99ff33" if mild else "ff2e55", burst * 0.82))
			return
		"evo_rail_crossbow":
			var r0 := _local_pt(p, angle, Vector2(-size * 0.04, -size * 0.08))
			var r1 := _local_pt(p, angle, Vector2(size * 0.42, -size * 0.03))
			PartVfx.draw_electric_arcs(ci, xf, r0, r1, t, 0.2, Color("5ceeff"), 1.05 + burst * 0.9, 0.74 * sc, true)
			if not compact:
				PartVfx.draw_electric_arcs(ci, xf, _local_pt(p, angle, Vector2(-size * 0.04, size * 0.08)), _local_pt(p, angle, Vector2(size * 0.42, size * 0.03)), t, 2.0, Color("b84dff"), 0.9 + burst * 0.85, 0.68 * sc, false)
			if burst > 0.18:
				PartVfx.draw_arc_burst(ci, _local_pt(p, angle, Vector2(size * 0.44, 0)), Color("8ef4ff"), burst, 0.92 * sc, t * 6.0)
			return
		"evo_bonewing_bow":
			if not mild:
				for d in 3:
					var cyc := fposmod(t * 1.15 + float(d) * 0.33, 1.0)
					var dp := _local_pt(p, angle, Vector2((0.16 + float(d) * 0.06) * size, 0)) + Vector2(0, cyc * cyc * 30.0 * sc)
					ci.draw_circle(dp, (2.8 - 1.8 * cyc) * sc, Color("ff2e55", 0.9 * (1.0 - cyc * 0.75)))
			if burst > 0.2:
				PartVfx._draw_glow(ci, xf, _local_pt(p, angle, Vector2(size * 0.40, 0)), 28.0 * sc * burst, Color("99ff33" if mild else "ff2e55", 0.68 * burst))
			return

	# 3. 36 把基础/中阶武器在高品质（蓝/紫/金/红）或 +5 时的动态元素环绕与出手爆发
	if q_rank >= 2 or lv >= 5:
		if elem == "arc" and (q_rank >= 3 or burst > 0.15):
			var a0 := _local_pt(p, angle, Vector2(-size * 0.15, 0.0))
			var a1 := _local_pt(p, angle, Vector2(size * 0.38, 0.0))
			PartVfx.draw_electric_arcs(ci, xf, a0, a1, t, float(id.hash() % 7), Color("6ef8ff"), 0.75 + burst * 0.85, 0.62 * sc, burst > 0.4)
		elif elem == "abyss" and (q_rank >= 3 or burst > 0.15):
			var tip := _local_pt(p, angle, Vector2(size * 0.22, 0.0))
			Brush.rim(ci, tip, size * (0.22 + 0.12 * burst), t * 3.0, t * 3.0 + PI * 1.1, 2.4 * sc, Color("b84dff", 0.45 + 0.45 * burst))
		elif burst > 0.22 and q_rank >= 3:
			var ecol: Color = Brush.PALETTE.get(elem, Color("ffbe42"))
			if mild and elem == "blood":
				ecol = Color("76d4b8")
			PartVfx._draw_glow(ci, xf, _local_pt(p, angle, Vector2(size * 0.26, 0.0)), 26.0 * sc * burst, Color(ecol.r, ecol.g, ecol.b, 0.58 * burst))
