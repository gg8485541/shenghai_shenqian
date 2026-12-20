extends RefCounted
# 阶段 B · 首战回实验室：持久仓库、接驳位阶级、预设、追猎、克隆、活性槽与本能。
# 规则来源：docs/01 第 4、5.4、6.3、9、10.3 章；docs/02「首战接回实验室」。

const SAVE := "user://lab_save.json"
const OrganGen := preload("res://organ_gen.gd")
const CULTURE_COST := 20
const CULTURE_TUTORIAL_TARGET := 70
const CULTURE_NORMAL_TARGET := 240
const PARTS := ["arm_meat_drill", "arm_blood_sickle", "off_saw_shield", "off_tentacles", "torso_boiler", "torso_brood", "head_compound_eye", "back_hive", "legs_piston", "legs_frog"]
const NAMES := ["暴胀肉钻臂", "血镰螳臂", "折跃锯齿盾", "贪食触手群", "双联高压锅炉", "寄生母巢胸腔", "复眼狙击颅冠", "六联发条蜂巢", "弹簧撞桩腿", "筋腱蛙足"]
const SLOT_OF := [0, 0, 1, 1, 2, 2, 3, 4, 5, 5]
const SLOTS := ["主臂", "副臂", "躯干", "头部", "背部", "下肢"]
const CD := [3.5, 2.0, 4.5, 4.0, 6.0, 5.5, 4.5, 5.0, 4.0, 4.2]
const COSTS := [2, 3, 5, 8, 12, 16, 22, 32]
# 素体初始六槽：短钳起步，没有首领器官。
const STARTER := [-1, -1, 4, 6, 7, -1]
const RARITY := ["white", "blue", "purple"]
const RARITY_NAME := {"white": "素白", "blue": "精工蓝", "purple": "畸变紫"}
const TRAITS := {
	"twin": ["双生", "0.45 秒后追击首个目标，威力 40%"],
	"regrowth": ["逆生长", "生命不高于 40% 时向其他目标溅射 50%"],
	"hunger": ["饥饿", "每次攻击后增伤 10%，上限 50%，击杀重置"],
}
const BRANCH3 := {
	0: [["return_rend", "收钻再撕一次（高破韧）"], ["pierce_burn_3", "贯穿额外附带 3 层灼烧"]],
	2: [["guard_saw", "格挡弹锯（伤害与破韧）"], ["guard_push", "格挡反推并给主臂减 1.2 秒"]],
}
const INSTINCTS := {
	"irritable": ["暴躁", "每波开场首个 CD 瞬发完成，代价是自身不稳定度 +20%"],
	"jealous": ["嫉妒", "没有手动锁定时优先瞄准敌方当前读条最快的可拆器官"],
}
const BOSS_PARTS := [0, 2]
const BOSS_SAMPLES := 15
const SEGMENT_NUTRIENT := 12
const CLONE_COST := 10
const GROWTH_STEPS := 3

var data := {}
var path := SAVE
var persistent := true
var message := ""

func _init(save_path := SAVE, persist := true):
	path = save_path
	persistent = persist
	data = fresh()

static func fresh() -> Dictionary:
	var presets := []
	for n in 2:
		var slots := {}
		for s in 6:
			slots[str(s)] = ""
		presets.append({"name": "原身体" if n == 0 else "试装", "slots": slots})
	return {
		"version": 1, "reef": {}, "genes": {}, "research": {}, "deep_clear": false, "gallery": [], "next_uid": 1, "nutrition": 0, "organs": [], "samples": {},
		"cultures": [], "culture_history": [], "culture_events": [], "culture_serial": 0, "culture_tutorial_used": false,
		"sockets": [0, 0, 0, 0, 0, 0], "spent": [0, 0, 0, 0, 0, 0],
		"presets": presets, "active_preset": 0, "hunt": -1,
		"boss_wins": 0, "boss_fights": 0, "gift_slot": -1, "gift_claimed": false,
		"lab_unlocked": false, "clone_free_used": false,
		"species_instincts": {}, "growth": {}, "dive_active": false,
		"expedition_serial": 0, "settled": [], "report": [],
	}

func load_save():
	data = fresh()
	if not persistent or not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var base := fresh()
	for key in base:
		if parsed.has(key):
			base[key] = parsed[key]
	# JSON 读回的数字是浮点，统一还原成整数。
	for key in ["next_uid", "nutrition", "active_preset", "hunt", "boss_wins", "boss_fights", "gift_slot", "expedition_serial", "culture_serial"]:
		base[key] = int(base[key])
	for c in base.cultures:
		for key in ["progress", "target", "result_seed", "organ_uid", "umbilical_hits", "recipe_version"]:
			if c.has(key):
				c[key] = int(c[key])
	for key in ["sockets", "spent", "settled"]:
		var arr := []
		for v in base[key]:
			arr.append(int(v))
		base[key] = arr
	for o in base.organs:
		for key in ["uid", "part"]:
			o[key] = int(o[key])
	var samples := {}
	for key in base.samples:
		samples[str(key)] = int(base.samples[key])
	base.samples = samples
	data = base
	if not parsed.has("gallery"):
		for index in 2:
			for s in 6:
				if slot_uid(index,s)>=0:
					collect_work(index,index,false)
					break

func save():
	if not persistent:
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

func collect_work(index,source=-1,commit=true):
	if source<0:source=int(data.active_preset)
	while data.gallery.size()<6:data.gallery.append(null)
	var body=data.presets[source].slots.duplicate(true)
	var settings={}
	for ref in body.values():
		if str(ref)=="":continue
		var o=organ(int(ref))
		if o.is_empty():return
		settings[str(ref)]=[o.choices.duplicate(true),o.active_instinct]
	data.gallery[index]={"slots":body,"settings":settings}
	if not commit:return
	save()

func organ_display_name(o: Dictionary) -> String:
	if o.is_empty():
		return ""
	var custom := str(o.get("custom_name", ""))
	if custom != "":
		return custom
	return NAMES[int(o.part)]

func work_label(index):
	if index>=data.gallery.size() or data.gallery[index]==null:return ""
	var slots=data.gallery[index].slots
	var labels=[]
	for s in [0,1,2]:
		var ref=str(slots[str(s)])
		var o=organ(int(ref)) if ref!="" else {}
		if o.is_empty():
			labels.append("素体")
		elif str(o.get("custom_name", "")) != "":
			labels.append(str(o.custom_name))
		else:
			labels.append(["肉钻","血镰","锯盾","触手","锅炉","母巢"][o.part])
	return "0%d  ·  "%(index+1)+" / ".join(labels)

func wear_work(index):
	if work_label(index)=="":return false
	var body=data.gallery[index]
	for ref in body.settings:
		if organ(int(ref)).is_empty():return false
	for ref in body.settings:
		var o=organ(int(ref))
		o.choices=body.settings[ref][0].duplicate(true)
		o.active_instinct=body.settings[ref][1]
	data.presets[int(data.active_preset)].slots=body.slots.duplicate(true)
	save()
	return true

func organ(uid: int) -> Dictionary:
	for o in data.organs:
		if int(o.uid) == uid:
			return o
	return {}

func add_organ(part: int, rarity := "white", trait_id := "", origin := "drop") -> int:
	var uid: int = int(data.next_uid)
	data.next_uid = uid + 1
	data.organs.append({"uid": uid, "part": part, "rarity": rarity, "innate_trait": trait_id, "origin": origin, "species_key": PARTS[part], "active_instinct": "", "choices": {}, "locked": origin == "drop" and data.organs.is_empty()})
	return uid

func slot_uid(preset: int, slot: int) -> int:
	var v = data.presets[preset].slots.get(str(slot), "")
	return int(v) if str(v) != "" else -1

func equipped_part(preset: int, slot: int) -> int:
	var uid := slot_uid(preset, slot)
	if uid >= 0:
		var o := organ(uid)
		if not o.is_empty():
			return int(o.part)
	return STARTER[slot]

func preset_parts(preset := -1) -> Array:
	if preset < 0:
		preset = int(data.active_preset)
	var out := []
	for s in 6:
		out.append(equipped_part(preset, s))
	return out

func circuit_parts(preset := -1) -> Array:
	# 六槽试战只认已实装的 10 件；空槽回落到同槽的灼烧锅炉套部件。
	var fire := [0, 2, 4, 6, 7, 8]
	var parts := preset_parts(preset)
	for s in 6:
		if parts[s] < 0:
			parts[s] = fire[s]
	return parts

# Only equipped instances carry upgrades. A trial replacement with the same
# part number as a vacant slot must never inherit another item's properties.
func combat_effects() -> Dictionary:
	var out := {}
	for slot in 6:
		var o := organ(slot_uid(int(data.active_preset),slot))
		if o.is_empty():continue
		var part := int(o.part)
		if SLOT_OF[part]!=slot:continue
		out[slot]=organ_effects(o,slot)
	return out

func organ_effects(o:Dictionary,slot:int) -> Dictionary:
	var part := int(o.part)
	var branch := ""
	if int(data.sockets[slot])>=3 and BRANCH3.has(part):
		var options:Array=BRANCH3[part]
		branch=options[0][0]
		for opt in options:
			if o.choices.get("3","")==opt[0]:branch=opt[0]
	return {
		"part": part,
		"branch": branch,
		"innate": str(o.innate_trait),
		"instinct": str(o.active_instinct),
		"sub_action": str(o.get("sub_action", "")),
		"appearance": o.get("appearance", {}),
		"grade": str(o.get("grade", "")),
		"custom_name": str(o.get("custom_name", "")),
	}

func samples_of(part: int) -> int:
	return int(data.samples.get(str(part), 0))

func roll_trait(serial: int) -> String:
	var keys := TRAITS.keys()
	return keys[serial % keys.size()]

func roll_rarity(serial: int, wins: int) -> String:
	# 首版开白/蓝/紫；首领首件素白，后续挑战提升品质权重。
	var r := (serial * 7 + wins * 3) % 10
	if wins == 0:
		return "white"
	if r < 4:
		return "white"
	if r < 8:
		return "blue"
	return "purple"

# ---------- 下潜与结算 ----------

func begin_dive():
	data.dive_active = true
	save()

func record_boss(won: bool, broken: int):
	data.expedition_serial = int(data.expedition_serial) + 1
	data.pending = {"id": int(data.expedition_serial), "kind": "boss", "won": won, "broken": broken, "dive": bool(data.dive_active)}
	settle_pending()

func record_dive_end(won: bool):
	if not bool(data.dive_active):
		return
	data.expedition_serial = int(data.expedition_serial) + 1
	data.pending = {"id": int(data.expedition_serial), "kind": "circuit", "won": won, "broken": -1, "dive": true}
	settle_pending()

func has_pending() -> bool:
	return data.has("pending") and data.pending != null

func settle_pending() -> Array:
	var lines := []
	if not has_pending():
		return lines
	var p: Dictionary = data.pending
	data.pending = null
	var id := int(p.id)
	if id in data.settled:
		return lines
	data.settled.append(id)
	var won := bool(p.won)
	var broken := int(p.broken)
	if str(p.kind) == "boss":
		data.boss_fights = int(data.boss_fights) + 1
		var first_win: bool = won and int(data.boss_wins) == 0
		if broken >= 0:
			var part: int = BOSS_PARTS[broken]
			var uid := add_organ(part, roll_rarity(id, int(data.boss_wins)), roll_trait(id) if int(data.boss_wins) > 0 else "", "boss")
			lines.append(("带回" if won else "已拆下并保留") + "：" + NAMES[part] + label_suffix(organ(uid)))
			if first_win:
				data.lab_unlocked = true
				data.gift_slot = SLOT_OF[part]
				# 首次回城保留原身体预设，在第二个预设中试装。
				data.presets[1].slots[str(SLOT_OF[part])] = str(uid)
				data.active_preset = 1
		if won:
			data.boss_wins = int(data.boss_wins) + 1
		if first_win:
			data.nutrition = int(data.nutrition) + SEGMENT_NUTRIENT
			lines.append("首次击败司闸官：本段固定营养液 +%d" % SEGMENT_NUTRIENT)
			lines.append("赠送 1 次「%s」接驳位免费 +3 蜕变" % SLOTS[int(data.gift_slot)] if int(data.gift_slot) >= 0 else "本次未拆下器官，免费 +3 留待首次带回器官时发放")
		elif won and int(data.gift_slot) < 0 and broken >= 0:
			data.gift_slot = SLOT_OF[BOSS_PARTS[broken]]
			lines.append("补发赠送：1 次「%s」接驳位免费 +3 蜕变" % SLOTS[int(data.gift_slot)])
		var hunt := int(data.hunt)
		if won and hunt in BOSS_PARTS and (broken < 0 or BOSS_PARTS[broken] != hunt):
			data.samples[str(hunt)] = samples_of(hunt) + 5
			lines.append("追猎命中未拆到的%s：定向样本 +5（现有 %d / %d）" % [NAMES[hunt], samples_of(hunt), BOSS_SAMPLES])
	if bool(p.dive):
		data.dive_active = false
		lines.append_array(grow(won))
	data.report = lines
	save()
	return lines

func label_suffix(o: Dictionary) -> String:
	if o.is_empty():
		return ""
	var s := "  ·  " + str(RARITY_NAME.get(o.rarity, o.rarity))
	if str(o.innate_trait) != "":
		s += "  ·  先天「%s」" % TRAITS[o.innate_trait][0]
	return s

# ---------- 试装 ----------

func equip(uid: int, preset := -1) -> bool:
	if preset < 0:
		preset = int(data.active_preset)
	var o := organ(uid)
	if o.is_empty():
		return false
	var slot: int = SLOT_OF[int(o.part)]
	for s in 6:
		if slot_uid(preset, s) == uid and s != slot:
			data.presets[preset].slots[str(s)] = ""
	data.presets[preset].slots[str(slot)] = str(uid)
	message = "已将%s装入%s · %s" % [NAMES[int(o.part)], data.presets[preset].name, SLOTS[slot]]
	save()
	return true

func unequip(slot: int, preset := -1):
	if preset < 0:
		preset = int(data.active_preset)
	data.presets[preset].slots[str(slot)] = ""
	save()

func select_preset(n: int):
	data.active_preset = clampi(n, 0, 1)
	save()

# ---------- 蜕变 ----------

func tier_cap() -> int:
	return 3 if int(data.boss_wins) > 0 else 0

func gift_ready() -> bool:
	return int(data.gift_slot) >= 0 and not bool(data.gift_claimed)

func claim_gift(branch := "") -> bool:
	if not gift_ready():
		message = "没有可领取的免费 +3"
		return false
	var slot := int(data.gift_slot)
	data.sockets[slot] = maxi(int(data.sockets[slot]), 3)
	data.gift_claimed = true
	var uid := slot_uid(int(data.active_preset), slot)
	if uid < 0:
		uid = slot_uid(1, slot)
	apply_branch(uid, branch)
	message = "%s接驳位免费升至 +3" % SLOTS[slot]
	save()
	return true

func apply_branch(uid: int, branch: String):
	var o := organ(uid)
	if o.is_empty():
		return
	var options: Array = BRANCH3.get(int(o.part), [])
	if options.is_empty():
		return
	for opt in options:
		if opt[0] == branch:
			o.choices["3"] = branch
			return
	if not o.choices.has("3"):
		o.choices["3"] = options[0][0]

func choose_branch(uid: int, branch: String) -> bool:
	var o := organ(uid)
	if o.is_empty() or not BRANCH3.has(int(o.part)):
		return false
	var slot: int = SLOT_OF[int(o.part)]
	if int(data.sockets[slot]) < 3:
		message = "该接驳位尚未达到 +3"
		return false
	apply_branch(uid, branch)
	save()
	return true

func upgrade_cost(slot: int) -> int:
	var t := int(data.sockets[slot])
	return COSTS[t] if t < COSTS.size() else -1

func upgrade(slot: int) -> bool:
	var t := int(data.sockets[slot])
	if t >= tier_cap():
		message = "当前最多升至 +%d（+5 在阶段 C 开放）" % tier_cap()
		return false
	var cost: int = COSTS[t]
	if int(data.nutrition) < cost:
		message = "营养液不足：需要 %d" % cost
		return false
	data.nutrition = int(data.nutrition) - cost
	data.sockets[slot] = t + 1
	data.spent[slot] = int(data.spent[slot]) + cost
	message = "%s接驳位升至 +%d，消耗营养液 %d" % [SLOTS[slot], t + 1, cost]
	save()
	return true

# ---------- 追猎与克隆 ----------

func mark_hunt(part: int):
	data.hunt = -1 if int(data.hunt) == part else part
	message = "已取消追猎" if int(data.hunt) < 0 else "已标记追猎：" + NAMES[part]
	save()

func clone_cost() -> int:
	return 0 if not bool(data.clone_free_used) else CLONE_COST

func clone(part: int) -> bool:
	var need=15 if part in BOSS_PARTS else (12 if part==3 else 6)
	if samples_of(part) < need:
		message = "样本不足：%d / %d" % [samples_of(part), need]
		return false
	var cost := clone_cost()
	if int(data.nutrition) < cost:
		message = "营养液不足：重复克隆需要 %d" % cost
		return false
	data.samples[str(part)] = samples_of(part) - need
	data.nutrition = int(data.nutrition) - cost
	data.clone_free_used = true
	add_organ(part, "white", "", "clone")
	message = "定向克隆完成：" + NAMES[part] + ("（首次补缺免费）" if cost == 0 else "（消耗营养液 %d）" % cost)
	save()
	return true

# ---------- 活性槽与本能 ----------

func growth_active() -> bool:
	return data.growth is Dictionary and not data.growth.is_empty()

func put_growth(uid: int) -> bool:
	if int(data.boss_wins) == 0:
		message = "击败司闸官后开放活性槽"
		return false
	if organ(uid).is_empty():
		message = "请先在仓库选择一件器官"
		return false
	data.growth = {"uid": uid, "steps": 0}
	message = NAMES[int(organ(uid).part)] + " 已放入活性槽，原件永久安全入库"
	save()
	return true

func grow(won: bool) -> Array:
	var lines := []
	if not growth_active():
		return lines
	if won:
		data.growth.steps = mini(GROWTH_STEPS, int(data.growth.steps) + 1)
		lines.append("活性槽生长 %d / %d 段" % [int(data.growth.steps), GROWTH_STEPS])
	else:
		data.growth.steps = 0
		lines.append("战败：活性槽未固化的生长清零，原件与样本保留")
	return lines

func growth_candidates() -> Array:
	if not growth_active():
		return []
	var steps := int(data.growth.steps)
	var out := []
	if steps >= 1:
		out.append("irritable")
	if steps >= 2:
		out.append("jealous")
	return out

func withdraw_growth(instinct := "") -> bool:
	if not growth_active():
		return false
	var o := organ(int(data.growth.uid))
	var options := growth_candidates()
	if instinct != "":
		if instinct not in options:
			message = "该本能尚未长成"
			return false
		var key := str(o.species_key)
		var list: Array = data.species_instincts.get(key, [])
		if instinct not in list:
			list.append(instinct)
		data.species_instincts[key] = list
		o.active_instinct = instinct
		message = "固化普通「%s」，写入%s物种档案" % [INSTINCTS[instinct][0], NAMES[int(o.part)]]
	else:
		message = "已取回活性槽器官，未固化生长消散"
	data.growth = {}
	save()
	return true

func species_instincts(part: int) -> Array:
	return data.species_instincts.get(PARTS[part], [])

func set_instinct(uid: int, instinct: String) -> bool:
	var o := organ(uid)
	if o.is_empty():
		return false
	if instinct != "" and instinct not in species_instincts(int(o.part)):
		message = "该物种尚未登记此本能"
		return false
	o.active_instinct = instinct
	save()
	return true

# ---------- 实验部件培养与个体外观生成 ----------

func culture_cost() -> int:
	return 0 if not bool(data.culture_tutorial_used) else CULTURE_COST

func active_culture() -> Dictionary:
	for c in data.cultures:
		if str(c.get("status", "")) == "incubating":
			return c
	return {}

func awaiting_culture() -> Dictionary:
	for c in data.cultures:
		if str(c.get("status", "")) == "awaiting_choice":
			return c
	return {}

func has_completed_culture() -> bool:
	for c in data.cultures:
		if str(c.get("status", "")) == "done":
			return true
	return false

func recipe_unlocked(recipe_id: String) -> bool:
	var rec := OrganGen.recipe(recipe_id)
	if rec.is_empty():
		return false
	if not bool(data.culture_tutorial_used) and recipe_id == "drill_stomach":
		return true
	for g in rec.get("requires_genes", []):
		if not data.genes.has(str(g)):
			return false
	return true

func phenotype_unlocked(pid: String) -> bool:
	if not OrganGen.PHENOTYPES.has(pid):
		return false
	var g := str(OrganGen.PHENOTYPES[pid].gene)
	return data.genes.has(g) or int(data.research.get(g, 0)) >= 3

func start_culture(recipe_id: String, phenotype = null, umbilical := "", seed_override := -1, force_grade := "") -> Dictionary:
	if not active_culture().is_empty():
		message = "培养舱已被占用，等待当前胚胎成熟"
		return {}
	var rec := OrganGen.recipe(recipe_id)
	if rec.is_empty():
		message = "未知培养配方"
		return {}
	var is_tutorial := not bool(data.culture_tutorial_used)
	if not recipe_unlocked(recipe_id):
		message = "缺少已登记基因，无法开始培养"
		return {}
	var norm_ph = OrganGen.normalize_phenotype(phenotype)
	if norm_ph != null and not phenotype_unlocked(str(norm_ph.id)):
		message = "尚未登记该表型基因"
		return {}
	if not OrganGen.UMBILICALS.has(umbilical):
		umbilical = ""
	var cost := culture_cost()
	if int(data.nutrition) < cost:
		message = "营养液不足：需要 %d（当前 %d）" % [cost, int(data.nutrition)]
		return {}
	data.nutrition = int(data.nutrition) - cost
	data.culture_tutorial_used = true
	data.culture_serial = int(data.culture_serial) + 1
	var serial := int(data.culture_serial)
	var pid := "culture_%04d" % serial
	var seed_val := seed_override if seed_override >= 0 else (serial * 1103515245 + 12345) & 0x7fffffff
	var grade := force_grade if force_grade != "" else OrganGen.roll_grade(recipe_id, seed_val, is_tutorial)
	var app := OrganGen.generate(recipe_id, seed_val, grade, norm_ph, data.culture_history, "")
	var target := CULTURE_TUTORIAL_TARGET if is_tutorial else CULTURE_NORMAL_TARGET
	var proj := {
		"project_id": pid,
		"recipe_id": recipe_id,
		"recipe_version": OrganGen.APPEARANCE_VERSION,
		"result_seed": seed_val,
		"grade": grade,
		"appearance": app,
		"progress": 0,
		"target": target,
		"umbilical": umbilical,
		"umbilical_hits": 0,
		"tutorial": is_tutorial,
		"status": "incubating",
		"organ_uid": -1,
	}
	data.cultures.append(proj)
	data.culture_history.append({
		"recipe_id": recipe_id,
		"jaw": app.get("jaw", ""),
		"teeth": app.get("teeth", ""),
		"membrane": app.get("membrane", ""),
		"phenotype": app.get("phenotype", null),
	})
	message = "已开启培养：%s（%s，需 %d 进度）" % [rec.name, "教学免费" if is_tutorial else "消耗 %d 营养液" % cost, target]
	save()
	return proj

func _commit_culture_organ(proj: Dictionary, use_aberrant := false) -> int:
	if int(proj.get("organ_uid", -1)) >= 0:
		return int(proj.organ_uid)
	var rec := OrganGen.recipe(str(proj.recipe_id))
	var grade := str(proj.grade)
	var rarity := "purple" if grade in ["miracle", "aberrant"] else ("blue" if grade == "fine" else "white")
	var trait_id := roll_trait(int(proj.result_seed))
	var uid := add_organ(int(rec.part), rarity, trait_id, "culture")
	var o := organ(uid)
	o["custom_name"] = str(rec.name)
	o["recipe_id"] = str(proj.recipe_id)
	o["project_id"] = str(proj.project_id)
	o["sub_action"] = str(rec.sub_action)
	o["grade"] = grade if (grade != "aberrant" or use_aberrant) else "stable"
	o["appearance"] = proj.appearance.duplicate(true)
	if grade == "aberrant" and not use_aberrant:
		o["appearance"]["grade"] = "stable"
	proj["organ_uid"] = uid
	return uid

func advance_culture(event_id: String, delta: int, umbilical_hit := false) -> Dictionary:
	var proj := active_culture()
	if proj.is_empty():
		return {}
	if event_id != "" and event_id in data.culture_events:
		return {"duplicate": true, "project": proj}
	if event_id != "":
		data.culture_events.append(event_id)
	var add := maxi(0, delta)
	if umbilical_hit and str(proj.get("umbilical", "")) != "":
		add += 5
		proj["umbilical_hits"] = int(proj.get("umbilical_hits", 0)) + 1
		if int(proj.umbilical_hits) >= 3:
			proj.appearance["umbilical"] = str(proj.umbilical)
	proj["progress"] = mini(int(proj.target), int(proj.progress) + add)
	var matured := false
	var uid := -1
	if int(proj.progress) >= int(proj.target):
		matured = true
		if str(proj.grade) == "aberrant":
			proj["status"] = "awaiting_choice"
			message = "异常胚胎成熟：%s，请在培养台确认稳定版或异常版" % OrganGen.recipe(str(proj.recipe_id)).name
		else:
			proj["status"] = "done"
			uid = _commit_culture_organ(proj, false)
			message = "培养成熟并入库：%s #%03d（%s）" % [OrganGen.recipe(str(proj.recipe_id)).name, uid, OrganGen.GRADE_NAMES.get(str(proj.grade), "")]
	save()
	return {"duplicate": false, "matured": matured, "organ_uid": uid, "project": proj}

func resolve_aberrant_culture(project_id: String, accept_aberrant: bool) -> int:
	for c in data.cultures:
		if str(c.get("project_id", "")) == project_id:
			if str(c.get("status", "")) == "done":
				return int(c.get("organ_uid", -1))
			if str(c.get("status", "")) != "awaiting_choice":
				return -1
			c["status"] = "done"
			var uid := _commit_culture_organ(c, accept_aberrant)
			message = "已确认%s并入库：%s #%03d" % ["异常版" if accept_aberrant else "稳定版", OrganGen.recipe(str(c.recipe_id)).name, uid]
			save()
			return uid
	return -1
