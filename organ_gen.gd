extends RefCounted
# 实验部件培养与个体程序化外观生成器（docs/05-实验部件培养与个体外观生成.md）
# 纯数据输出，与渲染、存档和战斗逻辑解耦。

const APPEARANCE_VERSION := 1

const RECIPES := {
	"drill_stomach": {
		"name": "噬岩螺旋颚",
		"part": 0,
		"slot": 0,
		"mother": "暴胀肉钻臂",
		"donor": "巨口吞噬胃囊",
		"sub_action": "devour_bone",
		"sub_name": "活吞吐骨炮",
		"sub_desc": "钻穿残血目标后活吞，收钻吐出高伤骨炮",
		"requires_genes": [],
		"jaws": ["thick_pair", "slender_tri", "hooked_asym"],
		"miracle_jaw": "porcelain_bloom",
		"teeth": ["blunt", "needle", "barbed"],
		"membranes": ["veins", "spotted", "translucent"],
		"palettes": ["wine", "amber", "abyss"],
		"allows_phenotype": true,
	},
	"drill_sickle": {
		"name": "血镰螺旋钻",
		"part": 0,
		"slot": 0,
		"mother": "暴胀肉钻臂",
		"donor": "血镰螳臂",
		"sub_action": "retract_bleed",
		"sub_name": "收钻追镰",
		"sub_desc": "收钻时附带镰刃横掠，追加 2 层流血",
		"requires_genes": ["0"],
		"jaws": ["twin_scythe", "tri_fang", "serrated_hook"],
		"miracle_jaw": "crimson_crown",
		"teeth": ["barbed", "needle", "blunt"],
		"membranes": ["veins", "translucent", "spotted"],
		"palettes": ["wine", "abyss", "amber"],
		"allows_phenotype": true,
	},
	"shield_crab": {
		"name": "换壳闸盾",
		"part": 2,
		"slot": 1,
		"mother": "折跃锯齿盾",
		"donor": "清理蟹壳",
		"sub_action": "molt_shell",
		"sub_name": "蜕壳替伤",
		"sub_desc": "格挡后留下蜕壳护膜，抵挡下一次来袭",
		"requires_genes": ["1"],
		"jaws": ["layered_dome", "split_carapace", "ridged_crest"],
		"miracle_jaw": "pearl_bastion",
		"teeth": ["blunt", "barbed", "needle"],
		"membranes": ["spotted", "veins", "translucent"],
		"palettes": ["amber", "abyss", "wine"],
		"allows_phenotype": true,
	},
	"drill_seeker": {
		"name": "寻神钻",
		"part": 0,
		"slot": 0,
		"mother": "暴胀肉钻臂",
		"donor": "千眼炼金炮",
		"sub_action": "seeker_curve",
		"sub_name": "折拐追击",
		"sub_desc": "穿过前排后拐向后排，按脐带塑形方向改变追击效果",
		"requires_genes": [],
		"requires_unlock": "bell_or_part12",
		"unlock_hint": "骨钟首胜或登记千眼炼金炮开放",
		"jaws": ["ocular_cone", "prism_beak", "halo_lance"],
		"miracle_jaw": "seraph_ocular",
		"teeth": ["needle", "barbed", "blunt"],
		"membranes": ["translucent", "veins", "spotted"],
		"palettes": ["abyss", "amber", "wine"],
		"allows_phenotype": true,
	},
	"tentacle_hive": {
		"name": "追猎导弹藤",
		"part": 3,
		"slot": 1,
		"mother": "贪食触手群",
		"donor": "发条蜂巢",
		"sub_action": "missile_vine",
		"sub_name": "微弹蓄锋",
		"sub_desc": "拉近猎物时发射 2 枚追猎微弹并强化下一次主臂攻击",
		"requires_genes": ["3"],
		"unlock_hint": "破拆修复母虫登记基因后开放",
		"jaws": ["twin_pod", "tri_whip", "coiled_launcher"],
		"miracle_jaw": "gilded_hydra",
		"teeth": ["barbed", "needle", "blunt"],
		"membranes": ["veins", "spotted", "translucent"],
		"palettes": ["wine", "amber", "abyss"],
		"allows_phenotype": true,
	},
	"frog_mist": {
		"name": "雾囊跳足",
		"part": 9,
		"slot": 5,
		"mother": "筋腱蛙足",
		"donor": "毒蟾毒囊",
		"sub_action": "mist_leap",
		"sub_name": "腐雾抑修",
		"sub_desc": "落地在目标排留下腐蚀雾（+2 孢蚀与易伤），降低敌方下一次修复量",
		"requires_genes": ["2"],
		"unlock_hint": "破拆毒蟾毒囊登记基因后开放",
		"jaws": ["bulb_sac", "twin_gland", "spined_hock"],
		"miracle_jaw": "lotus_spore",
		"teeth": ["blunt", "needle", "barbed"],
		"membranes": ["spotted", "translucent", "veins"],
		"palettes": ["abyss", "wine", "amber"],
		"allows_phenotype": true,
	},
}

const PHENOTYPES := {
	"crab_shell": {"name": "清理蟹壳片", "gene": "1", "desc": "外覆错叠骨壳与蜕壳线，不增加格挡或数值"},
	"toxic_veins": {"name": "毒囊脉纹", "gene": "2", "desc": "囊壁透出深海荧光脉络，不增加毒伤或标签"},
	"clinging_hands": {"name": "攀附苍白手", "gene": "0", "desc": "苍白接肢人手紧攥器柄，仅增强禁忌外观"},
	"face_relief": {"name": "沉睡人面", "gene": "1", "desc": "暗红肌膜中嵌入苍白闭眼人面，不改变数值"},
}

const UMBILICALS := {
	"": ["不接脐带", "常规孵化，保留基础副动作"],
	"break": ["破拆塑形", "每波首次破拆 +5 进度，3 波解锁破甲微纹"],
	"burn": ["灼烧塑形", "每波首次挂火 +5 进度，3 波解锁余烬脉口"],
	"bleed": ["流血塑形", "每波首次挂血 +5 进度，3 波解锁血槽倒刺"],
	"block": ["格挡塑形", "每波首次格挡 +5 进度，3 波解锁骨扣环纹"],
	"blight": ["侵蚀塑形", "每波首次挂孢蚀/麻痹 +5 进度，3 波解锁腐雾脉管"],
	"rite": ["祝咒塑形", "每波首次自损/圣膏转化 +5 进度，3 波解锁熔金血纹"],
}

const GRADE_WEIGHTS := [
	["stable", 65],
	["fine", 25],
	["aberrant", 8],
	["miracle", 2],
]

const FLUID_GRADE_WEIGHTS := [
	[["stable", 65], ["fine", 25], ["aberrant", 8], ["miracle", 2]],
	[["stable", 35], ["fine", 35], ["aberrant", 22], ["miracle", 8]],
	[["stable", 15], ["fine", 30], ["aberrant", 37], ["miracle", 18]],
]

const GRADE_NAMES := {
	"stable": "稳定型",
	"fine": "优秀型",
	"aberrant": "异常型",
	"miracle": "奇迹型",
}

const JAW_NAMES := {
	"thick_pair": "厚双瓣颚",
	"slender_tri": "细三瓣颚",
	"hooked_asym": "偏侧钩颚",
	"porcelain_bloom": "瓷白花苞",
	"twin_scythe": "双镰钳口",
	"tri_fang": "三刃尖颚",
	"serrated_hook": "锯齿弯镰",
	"crimson_crown": "猩红镰冠",
	"layered_dome": "叠瓦厚盾",
	"split_carapace": "裂甲双壳",
	"ridged_crest": "脊棱重甲",
	"pearl_bastion": "珠母壁垒",
	"ocular_cone": "单瞳锥钻",
	"prism_beak": "棱镜窥喙",
	"halo_lance": "眼轮长锥",
	"seraph_ocular": "炽眼圣锥",
	"twin_pod": "双巢弹藤",
	"tri_whip": "三鞭发射腕",
	"coiled_launcher": "盘管弹蔓",
	"gilded_hydra": "鎏金多头藤",
	"bulb_sac": "鼓囊毒踝",
	"twin_gland": "双腺跳足",
	"spined_hock": "棘踝毒踵",
	"lotus_spore": "莲苞孢足",
}

const TEETH_NAMES := {
	"blunt": "钝齿",
	"needle": "针齿",
	"barbed": "倒钩齿",
}

const MEMBRANE_NAMES := {
	"veins": "暗脉膜",
	"spotted": "斑点膜",
	"translucent": "半透囊",
}

const PALETTE_NAMES := {
	"wine": "暗红肉膜",
	"amber": "琥珀骨脂",
	"abyss": "深海幽蓝",
}

const STRENGTH_NAMES := {
	"subtle": "轻微",
	"bold": "明显",
}

static func recipe(recipe_id: String) -> Dictionary:
	return RECIPES.get(recipe_id, {})

static func recipe_ids() -> Array:
	return ["drill_stomach", "drill_sickle", "shield_crab", "drill_seeker", "tentacle_hive", "frog_mist"]

static func normalize_phenotype(phenotype) -> Variant:
	if typeof(phenotype) != TYPE_DICTIONARY or phenotype.is_empty():
		return null
	var pid := str(phenotype.get("id", ""))
	if not PHENOTYPES.has(pid):
		return null
	var strength := str(phenotype.get("strength", "subtle"))
	if strength != "bold":
		strength = "subtle"
	return {"id": pid, "strength": strength}

static func grade_probabilities(recipe_id: String, tutorial := false, fluid_doses: int = 0) -> Dictionary:
	if tutorial:
		return {"stable": 1.0}
	var rec := recipe(recipe_id)
	if rec.is_empty():
		return {}
	var table: Array = FLUID_GRADE_WEIGHTS[clampi(fluid_doses, 0, FLUID_GRADE_WEIGHTS.size() - 1)]
	var avail := []
	var total := 0.0
	for pair in table:
		var g: String = pair[0]
		if g == "miracle" and str(rec.get("miracle_jaw", "")) == "":
			continue
		avail.append(pair)
		total += float(pair[1])
	var out := {}
	if total <= 0.0:
		return out
	for pair in avail:
		out[pair[0]] = float(pair[1]) / total
	return out

static func grade_summary_text(recipe_id: String, tutorial := false, fluid_doses: int = 0) -> String:
	if tutorial:
		return "教学稳定 100%"
	var probs := grade_probabilities(recipe_id, false, fluid_doses)
	var labels := [["stable", "稳定"], ["fine", "优秀"], ["aberrant", "异常"], ["miracle", "奇迹"]]
	var segs: Array = []
	for pair in labels:
		var k: String = pair[0]
		if probs.has(k):
			segs.append("%s%d%%" % [pair[1], roundi(float(probs[k]) * 100.0)])
	return " ".join(segs)

static func roll_grade(recipe_id: String, seed_val: int, tutorial := false, fluid_doses: int = 0) -> String:
	if tutorial:
		return "stable"
	var probs := grade_probabilities(recipe_id, false, fluid_doses)
	if probs.is_empty():
		return "stable"
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_val) ^ 0x51A7F3
	var r := rng.randf()
	var acc := 0.0
	for pair in GRADE_WEIGHTS:
		var g: String = pair[0]
		if not probs.has(g):
			continue
		acc += float(probs[g])
		if r <= acc:
			return g
	return "stable"

static func _row_spec(jaw: String) -> Array:
	# 返回 [颚瓣齿列数, 每列最少齿数, 每列最多齿数]
	if jaw in ["slender_tri", "tri_fang", "porcelain_bloom", "crimson_crown", "halo_lance", "seraph_ocular", "tri_whip", "gilded_hydra", "spined_hock", "lotus_spore"]:
		return [3, 2, 3]
	if jaw in ["layered_dome", "split_carapace", "ridged_crest", "pearl_bastion"]:
		return [2, 3, 4]
	return [2, 3, 4]

static func _make_rows(rng: RandomNumberGenerator, jaw: String, shorten := 0) -> Dictionary:
	var spec := _row_spec(jaw)
	var row_count: int = spec[0]
	var min_n: int = maxi(2, spec[1] - shorten)
	var max_n: int = maxi(min_n, spec[2] - shorten)
	var rows := []
	var scales := []
	for _r in row_count:
		var n := rng.randi_range(min_n, max_n)
		var margin := 0.14
		var span := 1.0 - margin * 2.0
		var step := span / float(maxi(1, n - 1)) if n > 1 else 0.0
		var r_pos := []
		var r_sc := []
		for i in n:
			var base := margin + (step * float(i) if n > 1 else span * 0.5)
			var jitter := rng.randf_range(-0.10, 0.10) * step if n > 1 else 0.0
			var pos := clampf(base + jitter, 0.10, 0.90)
			r_pos.append(snappedf(pos, 0.001))
			r_sc.append(snappedf(rng.randf_range(0.90, 1.10), 0.001))
		r_pos.sort()
		rows.append(r_pos)
		scales.append(r_sc)
	return {"rows": rows, "tooth_scale": scales}

static func _validate_four_poses(app: Dictionary) -> bool:
	# 校验闭合、张开、钻进、后坐四姿态的齿列间距与边界约束。
	var rows: Array = app.get("rows", [])
	var scales: Array = app.get("tooth_scale", [])
	if rows.is_empty() or rows.size() != scales.size():
		return false
	for r in rows.size():
		var arr: Array = rows[r]
		var sc: Array = scales[r]
		if arr.size() < 2 or arr.size() != sc.size():
			return false
		for i in arr.size():
			var p := float(arr[i])
			var s := float(sc[i])
			if p < 0.08 or p > 0.92 or s < 0.88 or s > 1.12:
				return false
			if i > 0 and (p - float(arr[i - 1])) < 0.11:
				return false
	# 确认表型字段结构完整（不得遮挡功能识别区）
	var ph = app.get("phenotype", null)
	if ph != null and (typeof(ph) != TYPE_DICTIONARY or not PHENOTYPES.has(str(ph.get("id", "")))):
		return false
	return true

static func default_layout(recipe_id: String, jaw: String, phenotype = null) -> Dictionary:
	var rec := recipe(recipe_id)
	var use_jaw := jaw
	if use_jaw == "" and not rec.is_empty():
		use_jaw = str(rec.jaws[0])
	var spec := _row_spec(use_jaw)
	var rows := []
	var scales := []
	for _r in spec[0]:
		rows.append([0.22, 0.50, 0.78])
		scales.append([1.0, 1.0, 1.0])
	return {
		"version": APPEARANCE_VERSION,
		"recipe_id": recipe_id,
		"atlas": "proc_v1",
		"jaw": use_jaw,
		"teeth": str(rec.teeth[0]) if not rec.is_empty() else "blunt",
		"rows": rows,
		"tooth_scale": scales,
		"membrane": str(rec.membranes[0]) if not rec.is_empty() else "veins",
		"palette": str(rec.palettes[0]) if not rec.is_empty() else "wine",
		"phenotype": normalize_phenotype(phenotype),
		"umbilical": "",
		"idle_phase": 0.25,
		"fallback": true,
	}

static func _same_signature(a: Dictionary, b: Dictionary) -> bool:
	if str(a.get("jaw", "")) != str(b.get("jaw", "")):
		return false
	if str(a.get("teeth", "")) != str(b.get("teeth", "")):
		return false
	if str(a.get("membrane", "")) != str(b.get("membrane", "")):
		return false
	var pa = normalize_phenotype(a.get("phenotype", null))
	var pb = normalize_phenotype(b.get("phenotype", null))
	if pa == null and pb == null:
		return true
	if pa == null or pb == null:
		return false
	return str(pa.id) == str(pb.id) and str(pa.strength) == str(pb.strength)

static func generate(recipe_id: String, seed_val: int, grade := "stable", phenotype = null, history: Array = [], umbilical := "") -> Dictionary:
	var rec := recipe(recipe_id)
	if rec.is_empty():
		return {}
	var norm_ph = normalize_phenotype(phenotype) if bool(rec.get("allows_phenotype", true)) else null
	var rng := RandomNumberGenerator.new()
	# 外观使用独立随机序列，与玩法/档位随机隔离。
	rng.seed = int(seed_val) ^ 0x3C6EF372

	var jaws: Array = rec.jaws
	var teeth_pool: Array = rec.teeth
	var mem_pool: Array = rec.membranes
	var pal_pool: Array = rec.palettes

	var jaw: String = str(rec.miracle_jaw) if grade == "miracle" and str(rec.get("miracle_jaw", "")) != "" else str(jaws[rng.randi() % jaws.size()])
	var teeth: String = str(teeth_pool[rng.randi() % teeth_pool.size()])
	var membrane: String = str(mem_pool[rng.randi() % mem_pool.size()])
	var palette: String = str(pal_pool[rng.randi() % pal_pool.size()])
	var idle_phase := snappedf(rng.randf(), 0.001)

	# 过滤同配方历史记录
	var same_recipe := []
	for h in history:
		if typeof(h) == TYPE_DICTIONARY and str(h.get("recipe_id", "")) == recipe_id:
			same_recipe.append(h)

	# 规则 1：首两件同配方、同档且有多种兼容颚型时，第二件必换颚型。
	if grade != "miracle" and same_recipe.size() == 1 and jaws.size() > 1:
		var prev_jaw := str(same_recipe[0].get("jaw", ""))
		if jaw == prev_jaw:
			var alts := []
			for j in jaws:
				if str(j) != prev_jaw:
					alts.append(str(j))
			if not alts.is_empty():
				jaw = alts[rng.randi() % alts.size()]

	# 规则 2：此后比较最近 3 件的「颚型、齿形、膜纹、表型」，完全相同时优先换颚型，其次换齿形。
	var recent_start := maxi(0, same_recipe.size() - 3)
	var recent := same_recipe.slice(recent_start, same_recipe.size())
	var candidate := {"jaw": jaw, "teeth": teeth, "membrane": membrane, "phenotype": norm_ph}
	var dup := false
	for h in recent:
		if _same_signature(candidate, h):
			dup = true
			break
	if dup and grade != "miracle":
		var resolved := false
		for j in jaws:
			var test_c := {"jaw": str(j), "teeth": teeth, "membrane": membrane, "phenotype": norm_ph}
			var clash := false
			for h in recent:
				if _same_signature(test_c, h):
					clash = true
					break
			if not clash:
				jaw = str(j)
				resolved = true
				break
		if not resolved:
			for t in teeth_pool:
				var test_c := {"jaw": jaw, "teeth": str(t), "membrane": membrane, "phenotype": norm_ph}
				var clash := false
				for h in recent:
					if _same_signature(test_c, h):
						clash = true
						break
				if not clash:
					teeth = str(t)
					break

	# 最多 4 次排齿与四姿态校验，失败则回退默认布局（保留表型与档位）。
	var chosen_rows := {}
	var valid := false
	for attempt in 4:
		var shorten := 1 if attempt >= 2 else 0
		var built := _make_rows(rng, jaw, shorten)
		var app_try := {
			"version": APPEARANCE_VERSION,
			"recipe_id": recipe_id,
			"atlas": "proc_v1",
			"jaw": jaw,
			"teeth": teeth,
			"rows": built.rows,
			"tooth_scale": built.tooth_scale,
			"membrane": membrane,
			"palette": palette,
			"phenotype": norm_ph,
			"umbilical": umbilical,
			"idle_phase": idle_phase,
			"grade": grade,
			"fallback": false,
		}
		if _validate_four_poses(app_try):
			chosen_rows = app_try
			valid = true
			break

	if not valid:
		var fb := default_layout(recipe_id, jaw, norm_ph)
		fb["teeth"] = teeth
		fb["membrane"] = membrane
		fb["palette"] = palette
		fb["umbilical"] = umbilical
		fb["grade"] = grade
		return fb
	return chosen_rows

static func preview_samples(recipe_id: String, phenotype = null) -> Array:
	# 选配方阶段提供 3 张代表性「可能外形」，不占序号、不扣费。
	var rec := recipe(recipe_id)
	if rec.is_empty():
		return []
	var out := []
	for i in 3:
		var j: String = str(rec.jaws[i % rec.jaws.size()])
		var t: String = str(rec.teeth[i % rec.teeth.size()])
		var m: String = str(rec.membranes[i % rec.membranes.size()])
		var p: String = str(rec.palettes[i % rec.palettes.size()])
		var app := generate(recipe_id, 1001 + i * 7919, "stable", phenotype, [])
		app["jaw"] = j
		app["teeth"] = t
		app["membrane"] = m
		app["palette"] = p
		out.append(app)
	return out

static func summary_text(app: Dictionary) -> String:
	if app.is_empty():
		return ""
	var parts := [
		JAW_NAMES.get(str(app.get("jaw", "")), str(app.get("jaw", ""))),
		TEETH_NAMES.get(str(app.get("teeth", "")), ""),
		MEMBRANE_NAMES.get(str(app.get("membrane", "")), ""),
	]
	var ph = normalize_phenotype(app.get("phenotype", null))
	if ph != null:
		parts.append("%s(%s)" % [PHENOTYPES[ph.id].name, STRENGTH_NAMES.get(ph.strength, "轻微")])
	var out := []
	for s in parts:
		if s != "":
			out.append(s)
	return " · ".join(out)
