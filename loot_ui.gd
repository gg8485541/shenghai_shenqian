extends RefCounted
# 19 号方案：战后掉落三段式演出、品质×六槽正交光效、顶部综合状态栏、三页签抽屉与潜钟结算升级。

const Lab := preload("res://lab_data.gd")
const Circuit := preload("res://circuit.gd")
const Registry := preload("res://organ_registry.gd")
const VfxDraw := preload("res://vfx_draw.gd")
const UiChrome := preload("res://ui_chrome.gd")
const EnemyDraw := preload("res://enemy_draw.gd")

const COMBAT_BAG_CENTER := Vector2(1492.0, 158.0)
const DRAWER_RECT := Rect2(110.0, 128.0, 1380.0, 684.0)

const COL_BG := Color("071217f5")
const COL_PANEL := Color("0a171ef2")
const COL_GOLD := Color("f4ca72")
const COL_BRASS := Color("b88b4e")
const COL_TEXT := Color("efe5d1")
const COL_MUTED := Color("8ca1a8")
const COL_TEAL := Color("5ce1e6")
const COL_ROSE := Color("ff6b82")
const COL_LIME := Color("8ee67e")
const COL_EMBER := Color("ff9447")
const COL_PURPLE := Color("c96bff")

const FACTION_COLORS := {
	"wild": Color("8b969c"),
	"brass_order": Color("e8a642"),
	"brood_hive": Color("d85a6a"),
	"heretic_lab": Color("ff5c38"),
	"bone_court": Color("efe4c8"),
	"rot_garden": Color("8ae668"),
	"deep_abyss": Color("5ad0ff"),
}

const FACTION_SHORT := {
	"wild": "野生",
	"brass_order": "修会",
	"brood_hive": "母群",
	"heretic_lab": "渎神",
	"bone_court": "圣庭",
	"rot_garden": "腐生",
	"deep_abyss": "深海",
}

const SLOT_SHORT := ["主臂", "副臂", "躯干", "头部", "背部", "下肢"]

# ==================== 一、数据汇总与品质分级 ====================

static func quality_info(item: Dictionary) -> Dictionary:
	var kind := str(item.get("kind", "organ"))
	var rar := str(item.get("rarity", "white"))
	var relic := str(item.get("relic", ""))
	var cat_id := str(item.get("catalyst_id", ""))
	var is_gilded := (kind == "contract") or (relic != "") or (cat_id == "aberrant_fluid") or (rar == "special")
	if kind == "sample" or rar == "sample":
		return {"label": "样本", "color": Color("72c8b0"), "core": Color("c6ffee"), "beam_h": 0.0, "rank": 0, "is_gilded": false, "gold": COL_GOLD}
	if kind == "nutrition" or rar == "nutrition":
		return {"label": "营养液", "color": Color("78e67e"), "core": Color("d8ffcf"), "beam_h": 0.0, "rank": 0, "is_gilded": false, "gold": COL_GOLD}
	if kind == "catalyst":
		if cat_id == "aberrant_fluid" or rar == "special":
			return {"label": "禁忌液", "color": COL_PURPLE, "core": Color("fff2c6"), "beam_h": 240.0, "rank": 4, "is_gilded": true, "gold": COL_GOLD}
		return {"label": "触媒", "color": Color("56c4ff"), "core": Color("d4f3ff"), "beam_h": 140.0, "rank": 2, "is_gilded": false, "gold": COL_GOLD}
	if kind == "contract":
		return {"label": "契约紫", "color": COL_PURPLE, "core": Color("fff4cc"), "beam_h": 268.0, "rank": 4, "is_gilded": true, "gold": COL_GOLD}
	if rar == "crimson":
		return {"label": "绯红禁忌", "color": Color("ff3b5c"), "core": Color("ffd8e0"), "beam_h": 292.0, "rank": 5, "is_gilded": true, "gold": COL_GOLD}
	if rar == "gold":
		return {"label": "熔金圣骸", "color": Color("ffbe42"), "core": Color("fff4c8"), "beam_h": 276.0, "rank": 4, "is_gilded": true, "gold": COL_GOLD}
	if kind == "research" or rar == "purple":
		return {"label": "研究" if kind == "research" else "畸变紫", "color": COL_PURPLE, "core": Color("ffe6a8"), "beam_h": 258.0, "rank": 4 if is_gilded else 3, "is_gilded": is_gilded, "gold": COL_GOLD}
	if rar == "blue":
		return {"label": "精工蓝", "color": Color("56c4ff"), "core": Color("d4f3ff"), "beam_h": 152.0, "rank": 4 if is_gilded else 2, "is_gilded": is_gilded, "gold": COL_GOLD}
	if rar == "green":
		return {"label": "翠锈绿", "color": Color("6fd68a"), "core": Color("dcffe4"), "beam_h": 112.0, "rank": 4 if is_gilded else 1, "is_gilded": is_gilded, "gold": COL_GOLD}
	return {"label": "素白", "color": Color("ebe1cf"), "core": Color("fffaf0"), "beam_h": 74.0, "rank": 4 if is_gilded else 1, "is_gilded": is_gilded, "gold": COL_GOLD}

static func _history_key(e: Dictionary) -> String:
	var reward_id:=str(e.get("reward_id",""))
	if reward_id!="":return reward_id
	# 老版两张表字段名不同，使用来源和结算结果逐笔配对，不吞同一敌人的多份奖励。
	return JSON.stringify([str(e.get("origin_uid",e.get("uid",""))),int(e.get("part",-1)),
		str(e.get("source","")),str(e.get("reason","")),str(e.get("outcome","")),int(e.get("amount",1))])

static func collect_run_loot(trip: Dictionary) -> Array:
	var out: Array = trip.get("haul_loot", []).duplicate()
	var remaining: Dictionary = {}
	for row in out:
		var key:=_history_key(row)
		remaining[key]=int(remaining.get(key,0))+1
	for e in trip.get("reward_log", []):
		if not e is Dictionary:continue
		var key:=_history_key(e)
		if int(remaining.get(key,0))>0:
			remaining[key]-=1
			continue
		var kind := str(e.get("kind", "sample"))
		var part := int(e.get("part", -1))
		var rar := str(e.get("rarity", "sample" if kind == "sample" else ("purple" if kind == "contract" else "white")))
		out.append({
			"kind": kind,
			"part": part,
			"slot": Registry.slot_of(part) if part >= 0 else -1,
			"rarity": rar,
			"faction": str(e.get("faction", "wild")),
			"relic": str(e.get("relic", "")),
			"relic_tier": int(e.get("relic_tier", 0)),
			"amount": int(e.get("amount", 1)),
			"is_new": false,
			"broken": bool(e.get("broken", false)),
			"reason": str(e.get("reason", "")),
			"source": str(e.get("source", "")),
			"title": Registry.short_of(part) if part >= 0 else str(e.get("part_name", "")),
			"full_name": Registry.name_of(part) if part >= 0 else str(e.get("part_name", "")),
			"outcome": str(e.get("outcome", "")),
			"origin_uid": str(e.get("origin_uid", e.get("uid",""))),
			"reward_id": str(e.get("reward_id","")),
			"catalyst_id": "",
			"won": true,
		})
	return out

static func summarize_loot(items: Array) -> Dictionary:
	var organs: Array = []
	var weapons: Array = []
	var scrap := 0
	var samples := {}
	var catalysts := {}
	var nutrition := 0
	var sample_total := 0
	var catalyst_total := 0
	var relic_or_contract := 0
	var best_rank := -1
	var best_color := COL_MUTED
	for it in items:
		var kind := str(it.get("kind", "organ"))
		var q := quality_info(it)
		if int(q.rank) > best_rank:
			best_rank = int(q.rank)
			best_color = q.gold if bool(q.is_gilded) else q.color
		if kind in ["organ", "contract", "research"]:
			organs.append(it)
			if kind == "contract" or str(it.get("relic", "")) != "":
				relic_or_contract += 1
		elif kind == "weapon":
			weapons.append(it)
			scrap += int(it.get("scrap", 0))
		elif kind == "sample":
			var p := int(it.get("part", -1))
			var amt := int(it.get("amount", 1))
			sample_total += amt
			if not samples.has(p):
				samples[p] = {"part": p, "amount": 0, "title": str(it.get("title", Registry.short_of(p) if p >= 0 else "样本"))}
			samples[p]["amount"] = int(samples[p]["amount"]) + amt
		elif kind == "catalyst":
			var cid := str(it.get("catalyst_id", it.get("title", "cat")))
			var amt_c := int(it.get("amount", 1))
			catalyst_total += amt_c
			if not catalysts.has(cid):
				catalysts[cid] = {"id": cid, "name": str(it.get("title", cid)), "amount": 0, "special": cid == "aberrant_fluid"}
			catalysts[cid]["amount"] = int(catalysts[cid]["amount"]) + amt_c
		elif kind == "nutrition":
			nutrition += int(it.get("amount", 0))
	return {
		"organs": organs,
		"weapons": weapons,
		"scrap": scrap,
		"samples": samples,
		"catalysts": catalysts,
		"nutrition": nutrition,
		"sample_total": sample_total,
		"catalyst_total": catalyst_total,
		"relic_count": relic_or_contract,
		"total_entries": items.size(),
		"badge_count": weapons.size() + organs.size() + samples.size() + catalysts.size() + (1 if nutrition > 0 else 0),
		"best_rank": best_rank,
		"best_color": best_color,
	}

# ==================== 二、品质 × 六槽正交光效与图标绘制 ====================

static func _star_poly(center: Vector2, outer_r: float, inner_r: float, points: int, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in points * 2:
		var a := rot + float(i) * PI / float(points)
		var r := outer_r if (i % 2 == 0) else inner_r
		pts.append(center + Vector2.from_angle(a) * r)
	return pts

static func draw_slot_vfx(canvas, slot: int, pos: Vector2, radius: float, col: Color, phase: float, alpha: float):
	if alpha <= 0.02:
		return
	var c := Color(col.r, col.g, col.b, alpha)
	var hi := Color(1.0, 0.96, 0.88, alpha * 0.82)
	match slot:
		0:
			# 主臂：双道 45° 斜向交叉锐利斩芒 + 外迸尖刺
			var pulse := 0.86 + 0.24 * sin(phase * 9.0)
			for sgn in [-1.0, 1.0]:
				var dir := Vector2.from_angle(sgn * 0.76)
				var n := dir.orthogonal()
				var len_d := radius * 1.48 * pulse
				var w_d := radius * 0.14
				var poly := PackedVector2Array([pos - dir * len_d, pos + n * w_d, pos + dir * len_d, pos - n * w_d])
				canvas.draw_colored_polygon(poly, Color(c.r, c.g, c.b, alpha * 0.52))
				canvas.ln(pos - dir * (len_d * 0.85), pos + dir * (len_d * 0.85), hi, 2.0)
			for k in 4:
				var a := float(k) * PI * 0.5 + 0.76
				var p0 := pos + Vector2.from_angle(a) * (radius * 1.15)
				var p1 := pos + Vector2.from_angle(a) * (radius * (1.42 + 0.18 * sin(phase * 7.0 + k)))
				canvas.ln(p0, p1, c, 2.2)
		1:
			# 副臂：双层六边形蜂窝护盾环呼吸式胀缩
			var breath := 1.0 + 0.08 * sin(phase * 5.2)
			for layer in 2:
				var rad := radius * (1.12 if layer == 0 else 0.86) * breath
				var rot := (0.0 if layer == 0 else PI / 6.0) + phase * (0.35 if layer == 0 else -0.45)
				var hex := PackedVector2Array()
				for k in 7:
					hex.append(pos + Vector2.from_angle(rot + float(k) * TAU / 6.0) * rad)
				canvas.draw_polyline(hex, Color(c.r, c.g, c.b, alpha * (0.85 if layer == 0 else 0.48)), 2.4 if layer == 0 else 1.5, true)
		2:
			# 躯干：双层同心脉动心环（锅炉/心脏节拍）
			var beat := pow(maxf(0.0, sin(phase * 6.5)), 2.0)
			var r1 := radius * (0.94 + 0.24 * beat)
			var r2 := radius * (1.18 + 0.30 * fposmod(phase * 1.1, 1.0))
			var a2 := (1.0 - fposmod(phase * 1.1, 1.0)) * alpha * 0.72
			canvas.ring(pos, r1, Color(c.r, c.g, c.b, alpha * 0.88), 2.8)
			canvas.ring(pos, r2, Color(c.r, c.g, c.b, a2), 1.8)
			canvas.glow(pos, radius * (0.85 + 0.25 * beat), Color(c.r, c.g, c.b, alpha * 0.35))
		3:
			# 头部：旋转炼金准星 + 四向刻度线
			if VfxDraw.has_assets():
				VfxDraw._blit(canvas, "beam_reticle", pos, phase * 1.4, radius * 2.45, radius * 2.45, Vector2(0.5, 0.5), Color(col.r, col.g, col.b, alpha * 0.72))
			canvas.ring(pos, radius * 1.08, Color(c.r, c.g, c.b, alpha * 0.78), 1.8)
			for k in 4:
				var a := float(k) * PI * 0.5 + phase * 0.45
				var d_v := Vector2.from_angle(a)
				canvas.ln(pos + d_v * (radius * 0.85), pos + d_v * (radius * 1.38), hi, 2.0)
		4:
			# 背部：左右对称弧形光翼 + 3 颗绕轨微光球
			var flap := 0.14 * sin(phase * 5.8)
			canvas.arc(pos + Vector2(-radius * 0.28, 0.0), radius * 1.12, PI * 0.68 - flap, PI * 1.32 + flap, Color(c.r, c.g, c.b, alpha * 0.86), 3.0)
			canvas.arc(pos + Vector2(radius * 0.28, 0.0), radius * 1.12, -PI * 0.32 - flap, PI * 0.32 + flap, Color(c.r, c.g, c.b, alpha * 0.86), 3.0)
			for k in 3:
				var oa := phase * 2.8 + float(k) * TAU / 3.0
				var op := pos + Vector2(cos(oa) * radius * 1.24, sin(oa) * radius * 0.68)
				canvas.glow(op, 12.0, Color(c.r, c.g, c.b, alpha * 0.65))
				canvas.disk(op, 3.6, hi)
		5:
			# 下肢：双道向上疾风折角 + 升腾气流线
			var rise := fposmod(phase * 1.9, 1.0)
			for k in 2:
				var u := fposmod(rise + float(k) * 0.5, 1.0)
				var y_off := lerpf(radius * 0.85, -radius * 1.15, u)
				var ca := sin(u * PI) * alpha * 0.9
				var w_c := radius * (0.78 - 0.18 * u)
				var pts := PackedVector2Array([pos + Vector2(-w_c, y_off + 12.0), pos + Vector2(0.0, y_off), pos + Vector2(w_c, y_off + 12.0)])
				canvas.draw_polyline(pts, Color(c.r, c.g, c.b, ca), 2.6, true)
			for sx in [-0.72, 0.72]:
				var lx: float = pos.x + radius * float(sx)
				var ly: float = pos.y + lerpf(radius * 0.9, -radius * 0.9, rise)
				canvas.ln(Vector2(lx, ly + 18.0), Vector2(lx, ly - 10.0), Color(hi.r, hi.g, hi.b, alpha * 0.6), 1.8)
		_:
			# 触媒 / 营养液：菱形炼金光环 + 上浮微气泡
			var d_pts := PackedVector2Array([pos + Vector2(0, -radius * 1.12), pos + Vector2(radius * 1.02, 0), pos + Vector2(0, radius * 1.12), pos + Vector2(-radius * 1.02, 0), pos + Vector2(0, -radius * 1.12)])
			canvas.draw_polyline(d_pts, Color(c.r, c.g, c.b, alpha * 0.72), 2.0, true)
			for k in 3:
				var bu := fposmod(phase * 1.2 + float(k) * 0.33, 1.0)
				var bp := pos + Vector2(sin(phase * 3.0 + k * 2.1) * radius * 0.45, lerpf(radius * 0.65, -radius * 1.15, bu))
				canvas.ring(bp, 3.2 + (1.0 - bu) * 2.0, Color(hi.r, hi.g, hi.b, sin(bu * PI) * alpha * 0.75), 1.3)

static func draw_loot_icon(canvas, diver, item: Dictionary, pos: Vector2, size: float, alpha := 1.0):
	var kind := str(item.get("kind", "organ"))
	var part := int(item.get("part", -1))
	var q := quality_info(item)
	var col: Color = q.color
	if kind == "sample":
		# 半透明青绿培养管胶囊 + 内部小号器官图标
		var w := size * 0.86
		var h := size * 1.04
		canvas.cut(pos.x - w * 0.5, pos.y - h * 0.5, w, h, Color(0.05, 0.16, 0.16, 0.86 * alpha), Color(col.r, col.g, col.b, 0.9 * alpha), w * 0.36)
		canvas.rect(pos.x - w * 0.30, pos.y - h * 0.5 - 3.0, w * 0.60, 5.0, Color(COL_BRASS.r, COL_BRASS.g, COL_BRASS.b, alpha))
		var s_icon_key = "helmet" if part == 6 else part
		if diver != null and part >= 0 and diver.has_piece(s_icon_key):
			diver.icon(canvas, s_icon_key, pos + Vector2(0.0, 1.0), size * 0.58)
		else:
			canvas.disk(pos, size * 0.20, Color(col.r, col.g, col.b, 0.75 * alpha))
		var amt := int(item.get("amount", 1))
		if amt > 1:
			canvas.txt("×%d" % amt, pos.x + w * 0.42, pos.y + h * 0.44, maxi(12, int(size * 0.27)), Color(COL_TEXT.r, COL_TEXT.g, COL_TEXT.b, alpha), 2, true)
	elif kind == "catalyst" or kind == "nutrition":
		# 手绘炼金营养液瓶 / 禁忌触媒瓶（缺素材时自动回退几何烧瓶）
		var flask_key := "icon_flask_nutrient" if kind == "nutrition" else "icon_flask_catalyst"
		if UiChrome.has_bag_icons():
			canvas.glow(pos, size * 0.52, Color(col.r, col.g, col.b, 0.34 * alpha))
			UiChrome.draw_bag_icon(canvas, flask_key, pos, size * 0.96, Color(1.0, 1.0, 1.0, alpha))
		else:
			var r := size * 0.34
			canvas.disk(pos + Vector2(0.0, size * 0.08), r, Color(0.06, 0.10, 0.14, 0.90 * alpha))
			canvas.disk(pos + Vector2(0.0, size * 0.12), r * 0.78, Color(col.r, col.g, col.b, 0.85 * alpha))
			canvas.ring(pos + Vector2(0.0, size * 0.08), r, Color(COL_GOLD.r if bool(q.is_gilded) else COL_BRASS.r, COL_GOLD.g if bool(q.is_gilded) else COL_BRASS.g, COL_GOLD.b if bool(q.is_gilded) else COL_BRASS.b, alpha), 2.0)
			canvas.rect(pos.x - r * 0.34, pos.y - r * 1.18, r * 0.68, r * 0.62, Color(COL_BRASS.r, COL_BRASS.g, COL_BRASS.b, alpha))
			canvas.disk(pos + Vector2(-r * 0.26, size * 0.02), r * 0.18, Color(1.0, 1.0, 1.0, 0.65 * alpha))
		var amt2 := int(item.get("amount", 1))
		if amt2 > 1:
			var r2 := size * 0.34
			canvas.txt(("+" if kind == "nutrition" else "×") + str(amt2), pos.x + r2 * 1.25, pos.y + r2 * 1.15, maxi(12, int(size * 0.28)), Color(COL_TEXT.r, COL_TEXT.g, COL_TEXT.b, alpha), 2, true)
	else:
		# 完整器官 / 契约 / 研究成品：圆形黄铜品质底盘 + 阵营弧 + 真实器官图标
		var rad := size * 0.50
		canvas.disk(pos, rad, Color(0.05, 0.09, 0.13, 0.90 * alpha))
		canvas.ring(pos, rad, Color(col.r, col.g, col.b, 0.95 * alpha), 2.6 if int(q.rank) >= 3 else 2.0)
		var fv := str(item.get("faction", "wild"))
		if fv != "" and fv != "wild" and FACTION_COLORS.has(fv):
			var fc: Color = FACTION_COLORS[fv]
			canvas.arc(pos, rad - 3.0, -PI * 0.78, -PI * 0.22, Color(fc.r, fc.g, fc.b, alpha), 3.0)
		var o_icon_key = "helmet" if part == 6 else part
		if kind == "weapon":
			Lab.ArmWeapons.draw_icon(canvas, str(item.get("weapon_id", "")), pos, size / 62.0, -0.55)
		elif diver != null and part >= 0 and diver.has_piece(o_icon_key):
			diver.icon(canvas, o_icon_key, pos, size * 0.82)
		else:
			canvas.disk(pos, rad * 0.45, Color(col.r, col.g, col.b, 0.75 * alpha))

# ==================== 三、战后掉落三段式动画 ====================

static func build_anim_entries(items: Array, unit_pos: Dictionary, bag_pos: Vector2, won: bool) -> Dictionary:
	if items.is_empty():
		return {"entries": [], "end_t": 0.0}
	var sorted := items.duplicate(true)
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(quality_info(a).rank) < int(quality_info(b).rank)
	)
	var max_rank := 0
	for it in sorted:
		max_rank = maxi(max_rank, int(quality_info(it).rank))
	var base_hold := 0.22 if not won else (0.70 if max_rank >= 3 else (0.54 if max_rank == 2 else 0.40))
	var n := sorted.size()
	var per_row := mini(n, 6)
	var spacing := 112.0
	var base_delay := 0.04
	var max_stagger := 0.18 if won else 0.10
	var stagger_step := 0.0 if n <= 1 else minf(0.06 if won else 0.04, max_stagger / float(n - 1))
	var pop_dur := 0.24 if won else 0.20
	var fly_dur := 0.34 if won else 0.28
	var tail_pad := 0.10 if won else 0.08
	var entries: Array = []
	var max_end := 0.0
	for idx in n:
		var it: Dictionary = sorted[idx]
		var q := quality_info(it)
		var row := int(idx / 6)
		var col_i := idx % 6
		var row_count := mini(6, n - row * 6)
		var start_x := 890.0 - float(row_count - 1) * spacing * 0.5
		var disp := Vector2(start_x + float(col_i) * spacing, 378.0 + float(row) * 116.0)
		var uid := str(it.get("origin_uid", ""))
		var origin: Vector2 = unit_pos.get(uid, Vector2(960.0 + float((idx % 3) - 1) * 95.0, 485.0 + float(row) * 32.0))
		origin.x = clampf(origin.x, 420.0, 1420.0)
		origin.y = clampf(origin.y, 260.0, 620.0)
		var delay := base_delay + float(idx) * stagger_step
		var hold_dur := base_hold - (0.08 if (won and max_rank >= 3 and int(q.rank) < 3) else 0.0)
		var end_i := delay + pop_dur + hold_dur + fly_dur
		max_end = maxf(max_end, end_i)
		var mid := disp.lerp(bag_pos, 0.45) + Vector2(lerpf(-70.0, 60.0, float(idx) / maxf(1.0, float(n - 1))), -115.0)
		entries.append({
			"item": it,
			"q": q,
			"won": won,
			"idx": idx,
			"origin": origin,
			"disp": disp,
			"ctrl": mid,
			"bag": bag_pos,
			"delay": delay,
			"pop_dur": pop_dur,
			"hold_dur": hold_dur,
			"fly_dur": fly_dur,
			"pop_sfx": false,
			"reveal_sfx": false,
			"landed": false,
		})
	return {"entries": entries, "end_t": max_end + tail_pad}

static func accelerate_anim(entries: Array, now_t: float) -> float:
	var max_end := now_t + 0.16
	for e in entries:
		if bool(e.landed):
			continue
		var fly_start := float(e.delay) + float(e.pop_dur) + float(e.hold_dur)
		if now_t < fly_start:
			var new_delay := minf(float(e.delay), now_t)
			var new_pop := minf(float(e.pop_dur), maxf(0.0, now_t - new_delay))
			e["delay"] = new_delay
			e["pop_dur"] = new_pop
			e["hold_dur"] = 0.0
			e["fly_dur"] = 0.26
			e["pop_sfx"] = true
			e["reveal_sfx"] = true
		max_end = maxf(max_end, float(e.delay) + float(e.pop_dur) + float(e.hold_dur) + float(e.fly_dur) + 0.10)
	return max_end

static func _entry_pos_state(e: Dictionary, t: float) -> Dictionary:
	var lt := t - float(e.delay)
	if lt < 0.0:
		return {"phase": "wait", "pos": e.origin, "u": 0.0, "scale": 0.0}
	var pop_d := maxf(0.001, float(e.pop_dur))
	if lt < pop_d:
		var u := clampf(lt / pop_d, 0.0, 1.0)
		var ease_u := 1.0 - pow(1.0 - u, 3.0)
		var p: Vector2 = (e.origin as Vector2).lerp(e.disp, ease_u)
		p.y -= sin(u * PI) * 105.0
		return {"phase": "pop", "pos": p, "u": u, "scale": lerpf(0.35, 1.08, ease_u)}
	lt -= float(e.pop_dur)
	if lt < float(e.hold_dur):
		var u_h := clampf(lt / maxf(0.001, float(e.hold_dur)), 0.0, 1.0)
		var p_h: Vector2 = e.disp + Vector2(0.0, sin(lt * 5.2 + float(e.idx)) * 5.0)
		return {"phase": "hold", "pos": p_h, "u": u_h, "scale": 1.0 + 0.06 * sin(u_h * PI)}
	lt -= float(e.hold_dur)
	var fly_d := maxf(0.001, float(e.fly_dur))
	if lt < fly_d:
		var u_f := clampf(lt / fly_d, 0.0, 1.0)
		var eu := u_f * u_f * (3.0 - 2.0 * u_f)
		var a: Vector2 = (e.disp as Vector2).lerp(e.ctrl, eu)
		var b: Vector2 = (e.ctrl as Vector2).lerp(e.bag, eu)
		var p_f := a.lerp(b, eu)
		return {"phase": "fly", "pos": p_f, "u": u_f, "scale": lerpf(1.0, 0.42, eu)}
	return {"phase": "done", "pos": e.bag, "u": 1.0, "scale": 0.0}

static func step_anim(entries: Array, t: float, sound, spawn_burst_cb: Callable) -> Dictionary:
	var landed_now := 0
	var pulse_col := COL_GOLD
	var all_done := true
	for e in entries:
		if bool(e.landed):
			continue
		var st := _entry_pos_state(e, t)
		var ph := str(st.phase)
		var q: Dictionary = e.q
		var col: Color = q.gold if bool(q.is_gilded) else q.color
		if ph != "wait" and not bool(e.pop_sfx):
			e["pop_sfx"] = true
			if sound != null:
				sound.play("loot_pop", -12.0, 0.92 + float(int(e.idx) % 5) * 0.06)
			if spawn_burst_cb.is_valid():
				spawn_burst_cb.call(e.origin, col, 6, 170.0)
		if ph == "hold" and not bool(e.reveal_sfx):
			e["reveal_sfx"] = true
			if bool(e.won):
				var rk := int(q.rank)
				if sound != null:
					if rk >= 3:
						sound.play("loot_epic", -8.0, 1.0)
					elif rk == 2:
						sound.play("loot_rare", -10.0, 1.05)
				if spawn_burst_cb.is_valid() and rk >= 2:
					spawn_burst_cb.call(e.disp, col, 14 if rk >= 3 else 8, 240.0)
		if ph == "done":
			e["landed"] = true
			landed_now += 1
			pulse_col = col
			if sound != null:
				sound.play("loot_bag", -9.0, 0.96 + minf(0.55, float(e.idx) * 0.08))
			if spawn_burst_cb.is_valid():
				spawn_burst_cb.call(e.bag, col, 9, 190.0)
		else:
			all_done = false
	return {"landed_count": landed_now, "pulse_col": pulse_col, "all_done": all_done}

static func draw_loot_anim(canvas, diver, entries: Array, t: float, time: float):
	if entries.is_empty():
		return
	for e in entries:
		if bool(e.landed):
			continue
		var st := _entry_pos_state(e, t)
		var ph := str(st.phase)
		if ph == "wait" or ph == "done":
			continue
		var it: Dictionary = e.item
		var q: Dictionary = e.q
		var won := bool(e.won)
		var pos: Vector2 = st.pos
		var sc: float = float(st.scale)
		var col: Color = q.color if won else Color("6ea6b2")
		var core: Color = q.core if won else Color("b6dce6")
		var rk := int(q.rank)
		var slot := int(it.get("slot", -1))

		# 1. 飞行光带拖尾
		if ph == "fly":
			var u_f := float(st.u)
			var trail := PackedVector2Array()
			for s in 8:
				var su := maxf(0.0, u_f - float(s) * 0.045)
				var eu := su * su * (3.0 - 2.0 * su)
				var a: Vector2 = (e.disp as Vector2).lerp(e.ctrl, eu)
				var b: Vector2 = (e.ctrl as Vector2).lerp(e.bag, eu)
				trail.append(a.lerp(b, eu))
			if trail.size() >= 2:
				canvas.draw_polyline(trail, Color(col.r, col.g, col.b, 0.72), 6.5 * sc, true)
				canvas.draw_polyline(trail, Color(core.r, core.g, core.b, 0.85), 2.4 * sc, true)
			canvas.glow(pos, 46.0 * sc, Color(col.r, col.g, col.b, 0.65))
			draw_loot_icon(canvas, diver, it, pos, 54.0 * sc, 0.96)
			continue

		# 2. 品质光柱与揭示冲击环（仅悬停与弹跳后段）
		var beam_h := float(q.beam_h) * (1.0 if won else 0.30)
		var reveal_a := 1.0 if ph == "hold" else clampf((float(st.u) - 0.35) * 1.6, 0.0, 1.0)
		if beam_h > 1.0 and reveal_a > 0.02:
			var bw := (34.0 if rk >= 3 else (24.0 if rk == 2 else 16.0)) * sc
			var p_top := pos + Vector2(0.0, -beam_h)
			var beam_poly := PackedVector2Array([
				pos + Vector2(-bw * 0.65, 18.0),
				p_top + Vector2(-bw * 0.28, 0.0),
				p_top + Vector2(bw * 0.28, 0.0),
				pos + Vector2(bw * 0.65, 18.0),
			])
			var cols := PackedColorArray([
				Color(col.r, col.g, col.b, 0.44 * reveal_a),
				Color(col.r, col.g, col.b, 0.0),
				Color(col.r, col.g, col.b, 0.0),
				Color(col.r, col.g, col.b, 0.44 * reveal_a),
			])
			canvas.draw_polygon(beam_poly, cols)
			var core_poly := PackedVector2Array([
				pos + Vector2(-bw * 0.22, 10.0),
				p_top + Vector2(-bw * 0.06, 20.0),
				p_top + Vector2(bw * 0.06, 20.0),
				pos + Vector2(bw * 0.22, 10.0),
			])
			var c_cols := PackedColorArray([
				Color(core.r, core.g, core.b, 0.68 * reveal_a),
				Color(core.r, core.g, core.b, 0.0),
				Color(core.r, core.g, core.b, 0.0),
				Color(core.r, core.g, core.b, 0.68 * reveal_a),
			])
			canvas.draw_polygon(core_poly, c_cols)

		# 畸变紫 / 遗物 / 契约：揭示瞬间扩散冲击环
		if won and rk >= 3 and ph == "hold":
			var u_h := float(st.u)
			if u_h < 0.45 and VfxDraw.has_assets():
				var rp := u_h / 0.45
				var rsz := lerpf(64.0, 210.0, rp)
				VfxDraw._blit(canvas, "shock_ring", pos, rp * 0.6, rsz, rsz, Vector2(0.5, 0.5), Color(col.r, col.g, col.b, (1.0 - rp) * 0.92))

		# 3. 底部柔和辉光 + 部位正交几何光效
		canvas.glow(pos, (64.0 if rk >= 3 else 48.0) * sc, Color(col.r, col.g, col.b, (0.52 if won else 0.26) * sc))
		draw_slot_vfx(canvas, slot, pos, 32.0 * sc, col, time + float(e.idx) * 0.7, 0.92 if won else 0.45)

		# 4. 遗物 / 契约 / 禁忌畸变液 鎏金四角星芒叠加
		if won and bool(q.is_gilded):
			var sp := _star_poly(pos, 46.0 * sc, 13.0 * sc, 4, time * 1.6 + float(e.idx))
			canvas.draw_colored_polygon(sp, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.34))
			var sp2 := sp.duplicate()
			sp2.append(sp[0])
			canvas.draw_polyline(sp2, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.92), 1.6, true)

		# 5. 图标本体
		draw_loot_icon(canvas, diver, it, pos, 54.0 * sc, 1.0)

		# 6. 轻量角标（新 / 破拆）与悬停短名
		if bool(it.get("is_new", false)):
			var bp := pos + Vector2(24.0 * sc, -24.0 * sc)
			canvas.disk(bp, 11.0, Color("201207ee"))
			canvas.ring(bp, 11.0, COL_GOLD, 1.6)
			canvas.txt("新", bp.x, bp.y + 5.0, 12, COL_GOLD, 1, true)
		if ph == "hold":
			var lbl := str(it.get("title", ""))
			if str(it.get("kind", "")) == "sample":
				lbl = lbl + "样本"
			var tw := maxf(76.0, float(lbl.length()) * 14.5 + 18.0)
			canvas.rect(pos.x - tw * 0.5, pos.y + 34.0, tw, 24.0, Color("071217e2"))
			canvas.rect(pos.x - tw * 0.5, pos.y + 34.0, tw, 2.0, col)
			canvas.fitted(lbl, pos.x, pos.y + 51.0, 14, col if rk >= 2 else COL_TEXT, tw - 8.0, 1)
			if bool(it.get("broken", false)):
				canvas.txt("破拆", pos.x, pos.y + 72.0, 12, COL_TEAL, 1)
			elif not won:
				canvas.txt("残骸保留", pos.x, pos.y + 72.0, 12, COL_MUTED, 1)

# ==================== 四、顶部综合状态与快捷栏 ====================

static func _count_active_resonances(d, store) -> Dictionary:
	var list: Array = []
	if d != null and d.has_method("active_resonances"):
		list = d.active_resonances()
	elif store != null:
		var ids: Array = store.circuit_parts()
		var eff: Dictionary = store.combat_effects()
		var heart := str(store.data.get("heart", "heart_embryo"))
		var seeds: Dictionary = store.data.get("gene_seeds", {})
		list = Circuit.compute_resonances(ids, eff, heart, seeds, true, true)
	var act := 0
	var near := 0
	for item in list:
		if str(item.state) == "active":
			act += 1
		elif str(item.state) == "near":
			near += 1
	return {"active": act, "near": near, "list": list}

static func _draw_satchel_glyph(canvas, center: Vector2, col: Color, pulse: float):
	if UiChrome.draw_bag_icon(canvas, "icon_bag", center, 28.0 * (1.0 + pulse * 0.22), Color.WHITE.lerp(col, 0.22)):
		return
	var s := 1.0 + pulse * 0.24
	var w := 18.0 * s
	var h := 16.0 * s
	canvas.cut(center.x - w * 0.5, center.y - h * 0.35, w, h, Color("132229"), col, 4.0)
	canvas.arc(center + Vector2(0.0, -h * 0.35), w * 0.34, PI, TAU, col, 2.0)
	canvas.disk(center + Vector2(0.0, h * 0.10), 2.6 * s, col)

static func _draw_dock_pill(canvas, buttons_dict: Dictionary, key: String, box: Rect2, title: String, sub: String, tone: Color, mouse: Vector2, glow_boost := 0.0, is_bag := false, bag_col := COL_GOLD):
	buttons_dict[key] = box
	var over := box.has_point(mouse)
	var sc_y := glow_boost * 3.0
	var r := Rect2(box.position - Vector2(sc_y, sc_y * 0.6), box.size + Vector2(sc_y * 2.0, sc_y * 1.2))
	if UiChrome.has_ui():
		var tint := Color(1.18, 1.13, 1.04, 1.0) if (over or glow_boost > 0.15) else Color(0.95, 0.96, 0.98, 0.96)
		UiChrome.draw_nine_slice(canvas, "btn_brass_gold" if (over or glow_boost > 0.25) else "btn_brass_dark", r, 10.0, 0.22, tint)
	else:
		canvas.cut(r.position.x, r.position.y, r.size.x, r.size.y, Color("0a1820f2").lerp(tone, 0.22 if over else 0.08), tone if (over or glow_boost > 0.1) else COL_BRASS, 8)
	if glow_boost > 0.03:
		canvas.glow(r.get_center(), r.size.x * 0.52, Color(bag_col.r, bag_col.g, bag_col.b, glow_boost * 0.55))
		canvas.ring(r.get_center(), r.size.y * (0.65 + (1.0 - glow_boost) * 0.7), Color(bag_col.r, bag_col.g, bag_col.b, glow_boost * 0.85), 2.2)
	var drew_icon := false
	if is_bag:
		_draw_satchel_glyph(canvas, Vector2(r.position.x + 22.0, r.get_center().y), bag_col, glow_boost)
		drew_icon = true
	else:
		var ikey := "icon_bond" if key == "dock_build" else ("icon_mutation" if key == "dock_mut" else "")
		if ikey != "" and UiChrome.draw_bag_icon(canvas, ikey, Vector2(r.position.x + 21.0, r.get_center().y), 24.0, Color.WHITE if (over or tone != COL_MUTED) else Color(0.75, 0.78, 0.82, 0.88)):
			drew_icon = true
		else:
			canvas.disk(Vector2(r.position.x + 17.0, r.get_center().y), 5.0, tone)
	var tx := r.position.x + (38.0 if drew_icon else 30.0)
	var tw := r.size.x - (46.0 if drew_icon else 38.0)
	if sub == "":
		canvas.fitted(title, tx, r.get_center().y + 6.0, 16, tone if over else COL_TEXT, tw)
	else:
		canvas.fitted(title, tx, r.position.y + 24.0, 17, tone if over else COL_TEXT, tw)
		canvas.fitted(sub, tx, r.position.y + 44.0, 13, tone, tw)

static func draw_combat_dock(canvas, buttons_dict: Dictionary, mouse: Vector2, trip: Dictionary, d, store, bag_pulse: float, bag_pulse_col: Color, _time: float) -> Vector2:
	var res_info := _count_active_resonances(d, store)
	var muts: Array = trip.get("mutations", [])
	var mut_cap := Circuit.mutation_limit(str(trip.get("zone","")))
	var sum := summarize_loot(collect_run_loot(trip))
	var bag_col: Color = bag_pulse_col if bag_pulse > 0.05 else (sum.best_color if int(sum.best_rank) >= 0 else COL_BRASS)
	_draw_dock_pill(canvas, buttons_dict, "dock_build", Rect2(1076, 136, 156, 44), "羁绊 · %d" % int(res_info.active), "", COL_TEAL if int(res_info.active) > 0 else COL_MUTED, mouse)
	_draw_dock_pill(canvas, buttons_dict, "dock_mut", Rect2(1240, 136, 156, 44), "畸变 · %d/%d" % [muts.size(), mut_cap], "", COL_PURPLE if not muts.is_empty() else COL_MUTED, mouse)
	_draw_dock_pill(canvas, buttons_dict, "dock_loot", Rect2(1404, 136, 176, 44), "战利品 · %d" % int(sum.total_entries), "", bag_col, mouse, bag_pulse, true, bag_col)
	return COMBAT_BAG_CENTER

static func draw_route_dock(canvas, buttons_dict: Dictionary, mouse: Vector2, trip: Dictionary, store, bag_pulse: float, bag_pulse_col: Color, has_recent: bool, time: float):
	var res_info := _count_active_resonances(null, store)
	var muts: Array = trip.get("mutations", [])
	var mut_cap := Circuit.mutation_limit(str(trip.get("zone","")))
	var sum := summarize_loot(collect_run_loot(trip))
	var bag_col: Color = sum.best_color if int(sum.best_rank) >= 0 else COL_BRASS
	var recent_glow := bag_pulse
	if has_recent and int(sum.total_entries) > 0:
		recent_glow = maxf(recent_glow, 0.16 + 0.12 * sin(time * 4.0))
	_draw_dock_pill(canvas, buttons_dict, "dock_build", Rect2(852, 38, 138, 56), "羁绊  %d" % int(res_info.active), "临近 %d · 状态" % int(res_info.near), COL_TEAL if int(res_info.active) > 0 else COL_MUTED, mouse)
	_draw_dock_pill(canvas, buttons_dict, "dock_mut", Rect2(998, 38, 138, 56), "畸变  %d/%d" % [muts.size(), mut_cap], "三选一强化", COL_PURPLE if not muts.is_empty() else COL_MUTED, mouse)
	var sub_loot := "器官 %d · 样 %d" % [sum.organs.size(), int(sum.sample_total)] if int(sum.total_entries) > 0 else "本趟暂无收获"
	if not sum.weapons.is_empty():sub_loot = "武器 %d · 锻材 +%d" % [sum.weapons.size(), sum.scrap]
	_draw_dock_pill(canvas, buttons_dict, "dock_loot", Rect2(1144, 38, 154, 56), "战利品  %d" % int(sum.total_entries), sub_loot, bag_col, mouse, recent_glow, true, bag_pulse_col if bag_pulse > 0.05 else bag_col)

# ==================== 五、三页签综合浮层抽屉 ====================

static func _draw_wrapped(canvas, text: String, x: float, y: float, w: float, sz: int, col: Color, line_h := 24) -> float:
	var cur := ""
	var ly := y
	for i in text.length():
		var ch := text[i]
		var nxt := cur + ch
		if canvas.font.get_string_size(nxt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w and cur != "":
			canvas.txt(cur, x, ly, sz, col)
			ly += line_h
			cur = ch
		else:
			cur = nxt
	if cur != "":
		canvas.txt(cur, x, ly, sz, col)
		ly += line_h
	return ly

static func draw_drawer(canvas, drawer_buttons: Dictionary, tab: String, page_idx: int, mouse: Vector2, trip: Dictionary, d, store, diver, enemy_draw, time: float):
	drawer_buttons.clear()
	canvas.rect(0, 0, 1600, 900, Color("040a0fe2"))
	var r := DRAWER_RECT
	canvas.cut(r.position.x, r.position.y, r.size.x, r.size.y, COL_BG, COL_BRASS, 18)

	# 顶部页签栏
	var tabs := [
		["loot", "本趟战利品", "icon_bag"],
		["mutations", "局内畸变（三选一）", "icon_mutation"],
		["build", "状态与羁绊", "icon_bond"],
	]
	var tx := r.position.x + 26.0
	var ty := r.position.y + 18.0
	for tb in tabs:
		var tid: String = tb[0]
		var tlabel: String = tb[1]
		var ticon: String = tb[2]
		var active := (tab == tid)
		var tbox := Rect2(tx, ty, 240.0, 44.0)
		drawer_buttons["drawer_tab_" + tid] = tbox
		var over := tbox.has_point(mouse)
		canvas.cut(tbox.position.x, tbox.position.y, tbox.size.x, tbox.size.y, Color("132730") if active else (Color("0e1e26") if over else Color("081217")), COL_GOLD if active else (COL_TEAL if over else COL_BRASS), 9)
		var has_ic := UiChrome.draw_bag_icon(canvas, ticon, Vector2(tbox.position.x + 24.0, tbox.get_center().y), 24.0, Color.WHITE if (active or over) else Color(0.82, 0.84, 0.88, 0.90))
		canvas.txt(tlabel, tbox.get_center().x + (12.0 if has_ic else 0.0), tbox.position.y + 29.0, 19, COL_GOLD if active else (COL_TEXT if over else COL_MUTED), 1, active)
		tx += 252.0

	var cbox := Rect2(r.end.x - 146.0, ty, 120.0, 44.0)
	drawer_buttons["drawer_close"] = cbox
	var cover := cbox.has_point(mouse)
	canvas.cut(cbox.position.x, cbox.position.y, cbox.size.x, cbox.size.y, Color("291116") if cover else Color("170b0f"), COL_ROSE if cover else COL_BRASS, 9)
	canvas.txt("× 关闭", cbox.get_center().x, cbox.position.y + 29.0, 18, COL_ROSE if cover else COL_TEXT, 1, true)
	canvas.ln(Vector2(r.position.x + 24.0, ty + 56.0), Vector2(r.end.x - 24.0, ty + 56.0), Color(COL_BRASS, 0.52), 1.5)

	if tab == "loot":
		_draw_drawer_loot(canvas, drawer_buttons, page_idx, mouse, trip, diver, r)
	elif tab == "mutations":
		_draw_drawer_mutations(canvas, mouse, trip, store, enemy_draw, r, time)
	else:
		_draw_drawer_build(canvas, trip, d, store, diver, r)

static func _draw_drawer_loot(canvas, drawer_buttons: Dictionary, page_idx: int, mouse: Vector2, trip: Dictionary, diver, r: Rect2):
	var items := collect_run_loot(trip)
	var sum := summarize_loot(items)
	var x0 := r.position.x + 28.0
	var y0 := r.position.y + 92.0
	var stats := "器官 %d   ·   遗物/契约 %d   ·   样本 %d   ·   触媒 %d   ·   营养液 +%d   ·   武器 %d   ·   锻材 +%d" % [
		sum.organs.size(), int(sum.relic_count), int(sum.sample_total), int(sum.catalyst_total), int(sum.nutrition), sum.weapons.size(), sum.scrap
	]
	canvas.txt(stats, x0, y0 + 16.0, 18, COL_GOLD)

	# 上半区：完整器官 / 契约 / 研究成品网格（4列 × 3行 = 每页 12 件）
	var gear: Array = sum.weapons + sum.organs
	var per_page := 12
	var total_pages := maxi(1, int(ceil(float(gear.size()) / float(per_page))))
	var pg := clampi(page_idx, 0, total_pages - 1)
	var hover_org: Dictionary = {}
	var hover_pos := Vector2.ZERO

	if gear.is_empty():
		canvas.cut(x0, y0 + 34.0, r.size.x - 56.0, 316.0, Color("071217b8"), Color(COL_BRASS, 0.35), 12)
		canvas.txt("尚未获得器官或武器。击败精英必掉武器，首领和裂隙保底蓝品。", r.get_center().x, y0 + 196.0, 20, COL_MUTED, 1)
	else:
		var cw := 318.0
		var ch := 94.0
		var gx := 16.0
		var gy := 14.0
		var start_i := pg * per_page
		var end_i := mini(gear.size(), start_i + per_page)
		for idx in range(start_i, end_i):
			var li := idx - start_i
			var col_i := li % 4
			var row_i := int(li / 4)
			var cx := x0 + float(col_i) * (cw + gx)
			var cy := y0 + 34.0 + float(row_i) * (ch + gy)
			var card := Rect2(cx, cy, cw, ch)
			var it: Dictionary = gear[idx]
			var q := quality_info(it)
			var col: Color = q.color
			var hov := card.has_point(mouse)
			if hov:
				hover_org = it
				hover_pos = card.position
			canvas.cut(cx, cy, cw, ch, Color("0d1c24") if hov else Color("08141b"), COL_GOLD if (hov or bool(q.is_gilded)) else col, 10)
			canvas.rect(cx + 2.0, cy + 8.0, 4.0, ch - 16.0, COL_GOLD if bool(q.is_gilded) else col)
			draw_loot_icon(canvas, diver, it, Vector2(cx + 48.0, cy + ch * 0.5), 58.0, 1.0)
			if bool(it.get("is_new", false)):
				canvas.txt("新", cx + 74.0, cy + 22.0, 13, COL_GOLD, 1, true)
			var slot := int(it.get("slot", -1))
			var slot_lbl: String = SLOT_SHORT[slot] if (slot >= 0 and slot < SLOT_SHORT.size()) else "特殊"
			if it.kind == "weapon":slot_lbl = "武器"
			var fv := str(it.get("faction", "wild"))
			var f_lbl: String = str(FACTION_SHORT.get(fv, ""))
			var meta_line := "%s · %s" % [slot_lbl, str(q.label)]
			if fv != "" and fv != "wild" and f_lbl != "":
				meta_line += " · " + f_lbl
			canvas.fitted(str(it.get("full_name", it.get("title", "器官"))), cx + 88.0, cy + 31.0, 18, col, cw - 102.0)
			canvas.fitted(meta_line, cx + 88.0, cy + 56.0, 14, COL_TEXT, cw - 102.0)
			var sub_txt := str(it.get("reason", ""))
			if it.kind == "weapon":sub_txt = str(it.get("outcome", ""))
			var relic := str(it.get("relic", ""))
			if relic != "" and Lab.RELIC_POWERS.has(relic):
				sub_txt = "遗物·" + str(Lab.RELIC_POWERS[relic][0]) + str(int(it.get("relic_tier", 1)))
			canvas.fitted(sub_txt, cx + 88.0, cy + 79.0, 13, COL_GOLD if relic != "" else COL_MUTED, cw - 102.0)

		if total_pages > 1:
			var py := y0 + 358.0
			if pg > 0:
				var pb := Rect2(x0, py, 118.0, 32.0)
				drawer_buttons["drawer_prev"] = pb
				canvas.cut(pb.position.x, pb.position.y, pb.size.x, pb.size.y, Color("0c1b22"), COL_BRASS, 7)
				canvas.txt("‹ 上一页", pb.get_center().x, pb.position.y + 22.0, 15, COL_TEXT, 1)
			canvas.txt("第 %d / %d 页" % [pg + 1, total_pages], x0 + 188.0, py + 22.0, 15, COL_MUTED, 1)
			if pg + 1 < total_pages:
				var nb := Rect2(x0 + 258.0, py, 118.0, 32.0)
				drawer_buttons["drawer_next"] = nb
				canvas.cut(nb.position.x, nb.position.y, nb.size.x, nb.size.y, Color("0c1b22"), COL_BRASS, 7)
				canvas.txt("下一页 ›", nb.get_center().x, nb.position.y + 22.0, 15, COL_TEXT, 1)

	# 下半区：样本、触媒与营养液汇总
	var ly := r.position.y + 494.0
	canvas.ln(Vector2(x0, ly - 10.0), Vector2(r.end.x - 28.0, ly - 10.0), Color(COL_BRASS, 0.42), 1.2)
	canvas.txt("器官样本 / 触媒 / 营养液汇总", x0, ly + 14.0, 17, COL_TEAL)
	var chips: Array = []
	var s_keys: Array = sum.samples.keys()
	s_keys.sort()
	for sk in s_keys:
		var sv: Dictionary = sum.samples[sk]
		chips.append({"kind": "sample", "part": int(sv.part), "amount": int(sv.amount), "title": str(sv.title), "rarity": "sample"})
	for ck in sum.catalysts:
		var cv: Dictionary = sum.catalysts[ck]
		chips.append({"kind": "catalyst", "catalyst_id": str(cv.id), "amount": int(cv.amount), "title": str(cv.name), "rarity": "special" if bool(cv.special) else "blue"})
	if int(sum.nutrition) > 0:
		chips.append({"kind": "nutrition", "amount": int(sum.nutrition), "title": "营养液", "rarity": "nutrition"})
	if chips.is_empty():
		canvas.txt("暂无样本、触媒或营养液记录", x0, ly + 56.0, 16, COL_MUTED)
	else:
		var chip_x := x0
		var chip_y := ly + 30.0
		var chip_w := 208.0
		var chip_h := 56.0
		for ci in mini(12, chips.size()):
			if ci > 0 and ci % 6 == 0:
				chip_x = x0
				chip_y += chip_h + 10.0
			var ch_it: Dictionary = chips[ci]
			var cq := quality_info(ch_it)
			canvas.cut(chip_x, chip_y, chip_w, chip_h, Color("09161c"), COL_GOLD if bool(cq.is_gilded) else cq.color, 8)
			draw_loot_icon(canvas, diver, ch_it, Vector2(chip_x + 28.0, chip_y + chip_h * 0.5), 34.0, 1.0)
			var clbl := str(ch_it.title) + ("样本" if str(ch_it.kind) == "sample" else "")
			canvas.fitted(clbl, chip_x + 54.0, chip_y + 24.0, 15, cq.color, chip_w - 64.0)
			var cnt_s := ("+" if str(ch_it.kind) == "nutrition" else "×") + str(int(ch_it.amount))
			canvas.txt(cnt_s, chip_x + 54.0, chip_y + 45.0, 14, COL_TEXT)
			chip_x += chip_w + 14.0

	# 悬停完整器官详情浮窗
	if not hover_org.is_empty():
		var tip_w := 360.0
		var tip_h := 168.0
		var tx := clampf(hover_pos.x + 20.0, r.position.x + 24.0, r.end.x - tip_w - 24.0)
		var ty := hover_pos.y - tip_h - 10.0
		if ty < r.position.y + 72.0:
			ty = hover_pos.y + 102.0
		var hq := quality_info(hover_org)
		canvas.cut(tx, ty, tip_w, tip_h, Color("061116fc"), COL_GOLD if bool(hq.is_gilded) else hq.color, 10)
		var p_id := int(hover_org.get("part", -1))
		canvas.fitted(str(hover_org.get("full_name", "")), tx + 16.0, ty + 28.0, 19, hq.color, tip_w - 32.0)
		canvas.fitted("来源：%s  ·  %s" % [str(hover_org.get("source", "未知")), str(hover_org.get("outcome", ""))], tx + 16.0, ty + 54.0, 14, COL_TEXT, tip_w - 32.0)
		if p_id >= 0:
			canvas.txt("基础冷却 %.1f 秒  ·  种族 %s" % [Registry.cd_of(p_id), Registry.race_of(p_id)], tx + 16.0, ty + 78.0, 14, COL_MUTED)
		if hover_org.get("kind", "") == "weapon":
			canvas.txt("高品质自动替换，原有强化保留", tx + 16.0, ty + 84.0, 15, COL_TEXT)
			canvas.txt("同款共享强化，旧件和重复件折为锻材", tx + 16.0, ty + 110.0, 15, COL_MUTED)
			canvas.txt("返航后在「仓库 → 武装」使用锻材", tx + 16.0, ty + 136.0, 15, COL_TEAL)
		var fv_h := str(hover_org.get("faction", "wild"))
		if fv_h != "" and fv_h != "wild" and Lab.FACTION_VARIANTS.has(fv_h):
			_draw_wrapped(canvas, "阵营：" + str(Lab.FACTION_VARIANTS[fv_h][1]), tx + 16.0, ty + 104.0, tip_w - 32.0, 13, COL_TEAL, 19)
		var rel_h := str(hover_org.get("relic", ""))
		if rel_h != "" and Lab.RELIC_POWERS.has(rel_h):
			_draw_wrapped(canvas, "遗物：" + str(Lab.RELIC_POWERS[rel_h][1]), tx + 16.0, ty + 136.0, tip_w - 32.0, 13, COL_GOLD, 18)

static func _draw_drawer_mutations(canvas, mouse: Vector2, trip: Dictionary, store, enemy_draw, r: Rect2, _time: float):
	var held: Array = trip.get("mutations", [])
	var cap := Circuit.mutation_limit(str(trip.get("zone","")))
	var x0 := r.position.x + 30.0
	var y0 := r.position.y + 92.0
	canvas.txt("已持有局内畸变 %d / %d 条  ·  继续下潜保留，返航或战败清空" % [held.size(), cap], x0, y0 + 16.0, 19, COL_GOLD)
	if held.is_empty():
		canvas.cut(x0, y0 + 42.0, r.size.x - 60.0, 500.0, Color("071217b8"), Color(COL_BRASS, 0.35), 14)
		canvas.txt("本趟暂未获取局内畸变", r.get_center().x, y0 + 250.0, 26, COL_MUTED, 1)
		canvas.txt("击败精英房（G）后，或在潜钟选择继续下潜/跨区前将触发「三选一」深渊代谢畸变。", r.get_center().x, y0 + 295.0, 18, COL_TEXT, 1)
		return

	var n := held.size()
	var cw := minf(316.0, (r.size.x - 60.0 - float(maxi(0, n - 1)) * 18.0) / float(maxi(1, n)))
	var ch := 482.0
	var total_w := float(n) * cw + float(maxi(0, n - 1)) * 18.0
	var sx := r.get_center().x - total_w * 0.5
	var cy := y0 + 44.0
	var frame_tex = enemy_draw.tex(EnemyDraw.MUTATION_FRAMES) if enemy_draw != null else null
	for i in n:
		var mid := str(held[i])
		var md: Dictionary = Circuit.mutation_def(mid)
		var st := str(md.get("slot_type", "tactic"))
		var tone := COL_TEAL if st == "catalyst" else (COL_GOLD if st == "tactic" else COL_ROSE)
		var st_lbl := "引擎催化" if st == "catalyst" else ("战术破局" if st == "tactic" else "深渊契约")
		var cx := sx + float(i) * (cw + 18.0)
		var hov := Rect2(cx, cy, cw, ch).has_point(mouse)
		canvas.cut(cx, cy, cw, ch, Color("0b1922") if hov else Color("08131a"), tone, 14)
		if frame_tex != null and EnemyDraw.MUTATION_FRAME_REGIONS.has(st):
			canvas.draw_texture_rect_region(frame_tex, Rect2(cx - 6.0, cy - 6.0, cw + 12.0, ch + 12.0), EnemyDraw.MUTATION_FRAME_REGIONS[st], Color(1, 1, 1, 0.88))
		canvas.txt(st_lbl, cx + cw * 0.5, cy + 40.0, 15, tone, 1)
		var ic_p := Vector2(cx + cw * 0.5, cy + 102.0)
		canvas.glow(ic_p, 48.0, Color(tone, 0.28))
		canvas.disk(ic_p, 40.0, Color("071015e8"))
		canvas.ring(ic_p, 40.0, tone, 2.0)
		if enemy_draw != null and EnemyDraw.MUTATION_ICON_REGIONS.has(mid):
			var ic_info: Dictionary = EnemyDraw.MUTATION_ICON_REGIONS[mid]
			var ic_tex = enemy_draw.tex(str(ic_info.atlas))
			if ic_tex != null:
				var ic_r: Rect2 = ic_info.rect
				var dim := ic_r.size * (72.0 / maxf(1.0, maxf(ic_r.size.x, ic_r.size.y)))
				canvas.draw_texture_rect_region(ic_tex, Rect2(ic_p - dim * 0.5, dim), ic_r, Color.WHITE)
		canvas.fitted(str(md.get("name", mid)), cx + cw * 0.5, cy + 172.0, 23, COL_TEXT, cw - 36.0, 1)
		canvas.ln(Vector2(cx + 24.0, cy + 188.0), Vector2(cx + cw - 24.0, cy + 188.0), Color(tone, 0.45), 1.2)
		canvas.txt("增益效果", cx + 24.0, cy + 214.0, 15, COL_LIME)
		_draw_wrapped(canvas, str(md.get("desc", "")), cx + 24.0, cy + 240.0, cw - 48.0, 16, COL_TEXT, 24)
		var db := str(md.get("drawback", ""))
		if db != "":
			canvas.rect(cx + 20.0, cy + 356.0, cw - 40.0, 96.0, Color("290d12d8"))
			canvas.txt("代价", cx + 30.0, cy + 378.0, 14, COL_ROSE)
			_draw_wrapped(canvas, db, cx + 30.0, cy + 400.0, cw - 60.0, 15, Color("ffb8b4"), 21)

static func _draw_drawer_build(canvas, trip: Dictionary, d, store, diver, r: Rect2):
	var lx := r.position.x + 28.0
	var rx := r.position.x + 620.0
	var y0 := r.position.y + 88.0
	var lw := 566.0
	var rw := r.end.x - rx - 28.0

	# === 左栏：当前角色状态、心脏、基因种子与六槽器官 ===
	canvas.txt("当前角色状态与六槽配装", lx, y0 + 14.0, 19, COL_GOLD)
	var cur_hp := int(d.hp) if d != null else int(trip.get("hp", 100))
	var max_hp := int(d.max_hp) if d != null else (130 if (store != null and str(store.data.get("gene_seeds", {}).get("frame", "")) == "seed_ossmodula") else (85 if (store != null and str(store.data.get("gene_seeds", {}).get("frame", "")) == "seed_chitin_limb") else 100))
	var ward := float(d.ward) if d != null else float(trip.get("ward", 0.0))
	var press := int(d.pressure) if d != null else int(trip.get("charge", 0))
	var skel_id: String = str(store.current_skeleton()) if store != null else "humanoid"
	var skel_name: String = str(Registry.SKELETON_NAMES.get(skel_id, skel_id))
	var ab_tier: int = int(store.recommended_aberration_tier(trip.get("mutations", []).size(), str(trip.get("zone", "reef")))) if store != null else 0

	canvas.cut(lx, y0 + 28.0, lw, 84.0, Color("08151d"), COL_BRASS, 10)
	canvas.txt("生命  %d / %d" % [cur_hp, max_hp], lx + 18.0, y0 + 56.0, 18, COL_TEAL)
	canvas.txt("护膜  %.0f" % ward, lx + 218.0, y0 + 56.0, 18, COL_LIME if ward > 0.0 else COL_MUTED)
	canvas.txt("压力  %d%%" % press, lx + 356.0, y0 + 56.0, 18, COL_GOLD)
	canvas.txt("骨架：%s   ·   禁忌畸变 %d 阶" % [skel_name, ab_tier], lx + 18.0, y0 + 92.0, 15, COL_TEXT)
	if store != null and store.growth_active():
		var go = store.organ(int(store.data.growth.uid))
		canvas.fitted("活性槽：%s (%d/2)" % [Lab.part_name(int(go.part)), int(store.data.growth.steps)], lx + 300.0, y0 + 92.0, 15, COL_LIME, lw - 316.0)
	else:
		canvas.txt("活性槽：空", lx + 300.0, y0 + 92.0, 15, COL_MUTED)

	# 心脏与三槽基因种子
	var hy := y0 + 124.0
	var heart_id := str(store.data.get("heart", "heart_embryo")) if store != null else "heart_embryo"
	var hdef: Dictionary = Lab.HEARTS.get(heart_id, Lab.HEARTS["heart_embryo"])
	canvas.cut(lx, hy, lw, 118.0, Color("08151d"), COL_BRASS, 10)
	UiChrome.draw_heart_icon(canvas, heart_id, Vector2(lx + 38.0, hy + 38.0), 46.0)
	canvas.fitted("心脏 · " + str(hdef.name), lx + 72.0, hy + 30.0, 17, COL_GOLD, lw - 88.0)
	canvas.fitted(str(hdef.desc), lx + 72.0, hy + 54.0, 13, COL_TEXT, lw - 88.0)
	var seeds: Dictionary = store.data.get("gene_seeds", {}) if store != null else {}
	var s_parts: Array = []
	for sk in ["frame", "dermal", "gland"]:
		var sid := str(seeds.get(sk, ""))
		if sid != "" and Lab.GENE_SEEDS.has(sid):
			s_parts.append(str(Lab.GENE_SEEDS[sid].short))
	var seed_txt := "基因种子：" + (" · ".join(s_parts) if not s_parts.is_empty() else "未植入")
	canvas.fitted(seed_txt, lx + 18.0, hy + 96.0, 15, COL_TEAL if not s_parts.is_empty() else COL_MUTED, lw - 36.0)

	# 六槽已装备器官
	var sy := y0 + 256.0
	canvas.txt("六槽配装", lx, sy + 14.0, 16, COL_TEAL)
	var cparts: Array = store.circuit_parts() if store != null else [-1, -1, -1, -1, -1, -1]
	var effs: Dictionary = store.combat_effects() if store != null else {}
	var scw := (lw - 14.0) * 0.5
	var sch := 86.0
	for s in 6:
		var sx := lx + float(s % 2) * (scw + 14.0)
		var ssy := sy + 26.0 + float(int(s / 2)) * (sch + 10.0)
		var pid := int(cparts[s]) if s < cparts.size() else -1
		var uid: int = int(store.slot_uid(int(store.data.active_preset), s)) if store != null else -1
		var org = store.organ(uid) if (store != null and uid >= 0) else null
		var rcol := COL_MUTED
		var rlbl := "空槽"
		if org != null:
			var oq := quality_info({"kind": "organ", "rarity": str(org.rarity), "relic": str(org.get("relic", ""))})
			rcol = oq.color
			rlbl = str(oq.label)
		elif pid >= 0:
			rcol = COL_TEXT
			rlbl = "预设"
		canvas.cut(sx, ssy, scw, sch, Color("09151c"), rcol if pid >= 0 else Color(COL_BRASS, 0.35), 8)
		var b_icon_key = "helmet" if pid == 6 else pid
		if pid >= 0 and diver != null and diver.has_piece(b_icon_key):
			diver.icon(canvas, b_icon_key, Vector2(sx + 34.0, ssy + sch * 0.5), 48.0)
		elif s == 0 and diver != null:
			diver.icon(canvas, "claw", Vector2(sx + 34.0, ssy + sch * 0.5), 44.0)
		var pname := Lab.part_name(pid) if pid >= 0 else ("素体短钳" if s == 0 else "未装备")
		canvas.fitted("%s · %s" % [SLOT_SHORT[s], pname], sx + 64.0, ssy + 32.0, 16, rcol if pid >= 0 else COL_MUTED, scw - 76.0)
		var fv := str(effs.get(s, {}).get("faction_variant", "wild"))
		var extra := rlbl + ((" · " + str(FACTION_SHORT.get(fv, ""))) if (fv != "" and fv != "wild") else "")
		var fx: Dictionary = effs.get(s, {})
		var wid := str(fx.get("weapon", ""))
		if Lab.ArmWeapons.LIST.has(wid):
			extra += " · %s %s +%d" % [Lab.ArmWeapons.LIST[wid][1], Lab.RARITY_NAME.get(fx.get("weapon_quality","white"),""), int(fx.get("weapon_level",0))]
		canvas.fitted(extra, sx + 64.0, ssy + 58.0, 13, COL_TEXT if pid >= 0 else COL_MUTED, scw - 76.0)

	# === 右栏：全部共鸣与羁绊（已激活 + 临近激活） ===
	canvas.ln(Vector2(rx - 18.0, y0), Vector2(rx - 18.0, r.end.y - 24.0), Color(COL_BRASS, 0.38), 1.2)
	var res_info := _count_active_resonances(d, store)
	var all_res: Array = res_info.list
	var act_list: Array = []
	var near_list: Array = []
	for item in all_res:
		if str(item.state) == "active":
			act_list.append(item)
		elif str(item.state) == "near":
			near_list.append(item)

	canvas.txt("已激活羁绊 / 共鸣（%d）" % act_list.size(), rx, y0 + 14.0, 19, COL_TEAL)
	var ry := y0 + 30.0
	if act_list.is_empty():
		canvas.cut(rx, ry, rw, 66.0, Color("071217b8"), Color(COL_BRASS, 0.35), 8)
		canvas.txt("当前尚未点亮共鸣 · 混搭不同阵营或配对主臂/躯干/下肢即可激活", rx + 18.0, ry + 40.0, 15, COL_MUTED)
		ry += 80.0
	else:
		var bw := (rw - 14.0) * 0.5
		var bh := 56.0
		for i in mini(8, act_list.size()):
			var item: Dictionary = act_list[i]
			var bx := rx + float(i % 2) * (bw + 14.0)
			var by := ry + float(int(i / 2)) * (bh + 10.0)
			var ic: Color = item.color
			var cat_s: String = str({"cross": "跨系共鸣", "loop": "引擎闭环", "sync": "双件同步", "reaction": "生态反应"}.get(str(item.category), "共鸣"))
			var trig_cnt := 0
			if d != null and d.resonance_triggers.has(str(item.id)):
				trig_cnt = int(d.resonance_triggers[str(item.id)].get("count", 0))
			canvas.cut(bx, by, bw, bh, Color(ic.r * 0.14, ic.g * 0.14, ic.b * 0.14, 0.92), ic, 8)
			canvas.rect(bx + 2.0, by + 8.0, 4.0, bh - 16.0, ic)
			canvas.fitted(str(item.name), bx + 16.0, by + 26.0, 17, ic, bw - 110.0)
			canvas.txt(cat_s, bx + 16.0, by + 46.0, 13, COL_TEXT)
			if trig_cnt > 0:
				canvas.txt("触发 ×%d" % trig_cnt, bx + bw - 14.0, by + 35.0, 15, COL_GOLD, 2, true)
			else:
				canvas.txt("已点亮", bx + bw - 14.0, by + 35.0, 13, COL_LIME, 2)
		ry += float(int((mini(8, act_list.size()) + 1) / 2)) * (bh + 10.0) + 12.0

	canvas.txt("临近激活（差 1 件即可点亮 · %d）" % near_list.size(), rx, ry + 14.0, 17, COL_GOLD)
	ry += 28.0
	var max_near := mini(6, near_list.size())
	var nbw := (rw - 14.0) * 0.5
	var nbh := 52.0
	for i in max_near:
		var item: Dictionary = near_list[i]
		var bx := rx + float(i % 2) * (nbw + 14.0)
		var by := ry + float(int(i / 2)) * (nbh + 8.0)
		if by + nbh > r.end.y - 68.0:
			break
		var ic: Color = item.color
		canvas.cut(bx, by, nbw, nbh, Color("081319e0"), Color(ic.r, ic.g, ic.b, 0.45), 8)
		canvas.fitted(str(item.name), bx + 14.0, by + 22.0, 15, Color(ic.r, ic.g, ic.b, 0.85), nbw - 28.0)
		canvas.fitted(str(item.get("missing_hint", "")), bx + 14.0, by + 42.0, 13, COL_MUTED, nbw - 28.0)

	# 底部追猎与破拆偏好栏
	var fy := r.end.y - 54.0
	canvas.ln(Vector2(rx, fy - 8.0), Vector2(r.end.x - 28.0, fy - 8.0), Color(COL_BRASS, 0.35), 1.0)
	var hunt_id := int(store.data.get("hunt", -1)) if store != null else -1
	var hunt_s := Lab.part_name(hunt_id) if hunt_id >= 0 else "未设定"
	var pref_s := str(Lab.BREAK_PREF_NAMES.get(store.break_pref(), "智能破拆")) if store != null else "智能破拆"
	canvas.fitted("追猎目标：%s   ·   破拆偏好：%s" % [hunt_s, pref_s], rx, fy + 20.0, 16, COL_GOLD, rw)

# ==================== 六、潜钟段尾 & 战败页左侧收获升级 ====================

static func draw_settlement_log(canvas, buttons_dict: Dictionary, mouse: Vector2, trip: Dictionary, diver, log_offset: int):
	var haul := collect_run_loot(trip)
	var sum := summarize_loot(haul)
	# 合并展示列表：优先使用结构化 haul_loot，若无结构化记录则回退 trip.log
	var rows: Array = []
	for h in haul:
		rows.append({"type": "loot", "item": h})
	# 将重要系统里程碑（解锁/首胜/首次登记/契约等非纯掉落行）保留在后段可翻阅
	for line in trip.get("log", []):
		var s := str(line)
		if "已解锁" in s or "首胜" in s or "新登记" in s or "首次登记" in s or "终局达成" in s or "最高记录" in s:
			rows.append({"type": "milestone", "text": s})
	if rows.is_empty():
		for line in trip.get("log", []):
			rows.append({"type": "milestone", "text": str(line)})

	var per_page := 6
	var start_i := clampi(log_offset, 0, maxi(0, rows.size() - 1))
	var shown := mini(per_page, rows.size() - start_i)
	var x0 := 158.0
	var y0 := 334.0
	var w := 496.0
	var rh := 46.0
	for i in shown:
		var row: Dictionary = rows[start_i + i]
		var ry := y0 + float(i) * (rh + 6.0)
		if str(row.type) == "loot":
			var it: Dictionary = row.item
			var q := quality_info(it)
			var col: Color = q.gold if bool(q.is_gilded) else q.color
			canvas.cut(x0, ry, w, rh, Color("09161de8"), Color(col.r, col.g, col.b, 0.72), 7)
			canvas.rect(x0 + 2.0, ry + 5.0, 4.0, rh - 10.0, col)
			draw_loot_icon(canvas, diver, it, Vector2(x0 + 28.0, ry + rh * 0.5), 32.0, 1.0)
			var title := str(it.get("full_name", it.get("title", "")))
			if it.get("kind", "") == "weapon":title = str(q.label) + " · " + title
			if str(it.get("kind", "")) == "sample":
				title += " · 样本"
			canvas.fitted(title, x0 + 52.0, ry + 22.0, 16, col, 240.0)
			var sub := "%s · %s" % [str(it.get("source", "")), str(it.get("reason", ""))]
			canvas.fitted(sub, x0 + 52.0, ry + 40.0, 12, COL_MUTED, 250.0)
			var out_s := str(it.get("outcome", ""))
			if out_s == "":
				out_s = str(q.label)
			canvas.fitted(out_s, x0 + w - 12.0, ry + 28.0, 14, COL_GOLD if bool(q.is_gilded) else COL_TEXT, 185.0, 2)
		else:
			canvas.cut(x0, ry, w, rh, Color("0c1c20e0"), Color(COL_TEAL, 0.55), 7)
			canvas.disk(Vector2(x0 + 22.0, ry + rh * 0.5), 5.0, COL_GOLD)
			canvas.fitted(str(row.text), x0 + 40.0, ry + 29.0, 16, COL_TEXT, w - 52.0)

	if rows.is_empty():
		canvas.txt("本趟暂无收获记录", x0 + 16.0, y0 + 36.0, 19, COL_MUTED)

	# 翻页 + 查看完整战利品抽屉按钮
	var by := 656.0
	if start_i > 0:
		var pb := Rect2(158.0, by, 130.0, 48.0)
		buttons_dict["prev"] = pb
		canvas.cut(pb.position.x, pb.position.y, pb.size.x, pb.size.y, Color("0b1820"), COL_BRASS, 8)
		canvas.txt("‹ 较新", pb.get_center().x, pb.position.y + 30.0, 17, COL_TEXT, 1)
	if start_i + per_page < rows.size():
		var nb := Rect2(298.0, by, 130.0, 48.0)
		buttons_dict["next"] = nb
		canvas.cut(nb.position.x, nb.position.y, nb.size.x, nb.size.y, Color("0b1820"), COL_BRASS, 8)
		canvas.txt("更早 ›", nb.get_center().x, nb.position.y + 30.0, 17, COL_TEXT, 1)
	var lb := Rect2(438.0, by, 216.0, 48.0)
	buttons_dict["bell_loot"] = lb
	var lov := lb.has_point(mouse)
	canvas.cut(lb.position.x, lb.position.y, lb.size.x, lb.size.y, Color("182830") if lov else Color("0d1c24"), COL_GOLD if lov else COL_TEAL, 8)
	canvas.fitted("查看全部战利品 (%d)" % int(sum.total_entries), lb.get_center().x, lb.position.y + 30.0, 16, COL_GOLD if lov else COL_TEAL, lb.size.x - 16.0, 1)
