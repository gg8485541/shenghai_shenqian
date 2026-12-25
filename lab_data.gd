extends RefCounted
# 阶段 B · 首战回实验室：持久仓库、接驳位阶级、预设、追猎、克隆、活性槽与本能。
# 规则来源：docs/01 第 4、5.4、6.3、9、10.3 章；docs/02「首战接回实验室」。

const SAVE := "user://lab_save.json"
const OrganGen := preload("res://organ_gen.gd")
const Registry := preload("res://organ_registry.gd")
const CULTURE_COST := 20
const CULTURE_TUTORIAL_TARGET := 70
const CULTURE_NORMAL_TARGET := 240
const PARTS := ["arm_meat_drill", "arm_blood_sickle", "off_saw_shield", "off_tentacles", "torso_boiler", "torso_brood", "head_compound_eye", "back_hive", "legs_piston", "legs_frog"]
const NAMES := ["暴胀肉钻臂", "血镰螳臂", "折跃锯齿盾", "贪食触手群", "双联高压锅炉", "寄生母巢胸腔", "复眼狙击颅冠", "六联发条蜂巢", "弹簧撞桩腿", "筋腱蛙足"]
const SLOT_OF := [0, 0, 1, 1, 2, 2, 3, 4, 5, 5]
const SLOTS := ["主臂", "副臂", "躯干", "头部", "背部", "下肢"]
const CD := [3.5, 2.0, 4.5, 4.0, 6.0, 5.5, 4.5, 5.0, 4.0, 4.2]
const COSTS := [2, 3, 5, 8, 12, 16, 22, 32, 44, 60]
# 素体初始六槽：仅主臂自带素体短钳，其余五槽为空。
const STARTER := [-1, -1, -1, -1, -1, -1]
const RARITY := ["white", "blue", "purple"]
const RARITY_NAME := {"white": "素白", "blue": "精工蓝", "purple": "畸变紫"}
const TRAITS := {
	"twin": ["双生", "0.45 秒后追击首个目标，威力 40%"],
	"regrowth": ["逆生长", "生命不高于 40% 时向其他目标溅射 50%"],
	"hunger": ["饥饿", "每次攻击后增伤 10%，上限 50%，击杀重置"],
	"payback": ["复仇", "受击或护膜受损后 3 秒内下次出手伤害 +35%"],
	"shatter_ward": ["碎膜反爆", "护膜被击碎时向前排溅射护膜原值 60% 伤害与破韧"],
	"ember_echo": ["余烬回响", "命中灼烧目标给随机火器官 -0.8 秒 CD"],
	"overflow": ["溢流", "自然出手向其他目标溅射 1 层主打状态"],
}
const RELIC_POWERS := {
	"relic_ichor_leech": ["圣膏回流", "本件造成伤害的 15%/22%/30% 转为护膜与圣膏（同名取高）"],
	"relic_neural_steal": ["神经窃取", "对麻痹或破口目标增伤 20%/30%/40% 并偷取 0.4s 读条（同名取高）"],
	"relic_dual_port": ["双口适配", "管路单源跳数上限 +1/+1/+2 并额外触发跨系共鸣（同名取高）"],
}
const BRANCH3 := {
	0: [["return_rend", "收钻再撕一次（高破韧）"], ["pierce_burn_3", "贯穿额外附带 3 层灼烧"]],
	2: [["guard_saw", "格挡弹锯（伤害与破韧）"], ["guard_push", "格挡反推并给主臂减 1.2 秒"]],
}
const BRANCH5 := {
	0: [["break_to_back", "破拆向背部发一次免费齐射"], ["burn_tag_haste", "命中已灼烧目标，下次锅炉引爆减免 +0.5 秒"]],
	2: [["guard_head_ready", "格挡使头部立即就绪"], ["saw_vuln", "反锯命中令目标 3 秒内受机巧伤害 +35%"]],
}
const DEFAULT_BRANCH8 := [
	["ult_overdrive", "终极超频 · 增伤 +20% 并触发 1.5s 1.25×超频"],
	["ult_siphon", "终极反哺 · 回 4% 血、+12 护膜并减随机槽 0.8s CD"],
]
const INSTINCTS := {
	"irritable": ["暴躁", "每波开场首个 CD 瞬发完成，代价是自身不稳定度 +20%"],
	"jealous": ["嫉妒", "没有手动锁定时优先瞄准敌方当前读条最快的可拆器官"],
}
const FACTION_VARIANTS := {
	"wild": ["野生原种", "保留原生器官基础结构与本能亲和"],
	"brass_order": ["黄铜修会", "附加【机巧】接口，自然出手挂 1 层灼烧并付与 1.25×【超频】"],
	"brood_hive": ["万巢母群", "血月斩/收割或破拆时直接为母巢产出 +1【养料/虫卵】"],
	"heretic_lab": ["渎神堕化", "自然出手自损 2% 当前生命，换取 +2 层【狂怒】、+4 压力并挂【血咒烙印】"],
	"bone_court": ["白骨圣庭", "自然出手生成护膜并给目标挂【审判烙印】，开启【圣膏】溢出转化"],
	"rot_garden": ["腐生庭园", "自然出手附加【孢蚀】并回复 2% 生命，死亡扩散减益"],
	"deep_abyss": ["深海异族", "自然出手附加【麻痹】延缓敌方读条，破拆触发【神经截停】传染"],
}
const HEARTS := {
	"heart_embryo": {"name": "原生胚胎心", "short": "原生心", "desc": "平稳充压 · 全槽基础护膜获取 +10%", "unlock_hint": "初始默认解锁"},
	"heart_brass": {"name": "黄铜永动心", "short": "永动心", "desc": "高压区常驻 1.20×【超频】 · 泄压真空期减半（每秒自损 0.5%）", "unlock_hint": "首次击败骨钟工坊首领自动解锁"},
	"heart_frenzy": {"name": "狂战双生心", "short": "狂战心", "desc": "每损 10% 血 +1【狂怒】 · 跌破 30% 血送 15% 护膜与 4 狂怒", "unlock_hint": "首次进入炼血熔炉或击败熔炉精英解锁"},
	"heart_rot": {"name": "腐生菌心", "short": "腐生心", "desc": "敌每层【孢蚀】每秒回 0.4% 血（封顶 3.5%）且减伤 3%", "unlock_hint": "登记毒囊基因自动解锁"},
	"heart_ichor": {"name": "圣膏金心", "short": "圣膏心", "desc": "开启【圣膏】溢出转化 · 满池降净蚀审判并主臂 -1.0s CD", "unlock_hint": "首次进入灵视菌塔自动解锁"},
	"heart_abyss": {"name": "深海慢搏心", "short": "慢搏心", "desc": "冷却流速 0.90× · 敌减益时长 +40% · 自然出手伤与破韧 +25%", "unlock_hint": "首次击败炼血熔炉首领自动解锁"},
	"heart_mimic": {"name": "幼神拟态心", "short": "拟态心", "desc": "破拆或借招给全槽 2.5s 1.30×【超频】并叠 +1【拟态印】", "unlock_hint": "首次击败灵视菌塔首领自动解锁"},
}
const GENE_SEEDS := {
	"seed_ossmodula": {"slot": "frame", "name": "巨骸骨化模组", "short": "巨骸骨化", "desc": "身高×1.22 · 宽肩厚肋骨板 · 最大生命+30% · 护膜上限180%（充压-10%）", "unlock_hint": "首次击败泄压肉渠首领自动解锁"},
	"seed_chitin_limb": {"slot": "frame", "name": "节肢修长骨", "short": "节肢修长", "desc": "四肢拉长×1.15 · 窄肩微弓 · 自然冷却流速+8%（最大生命-15%）", "unlock_hint": "登记螳臂基因自动解锁"},
	"seed_fetal_coil": {"slot": "frame", "name": "畸缩胎躯", "short": "畸缩胎躯", "desc": "身高×0.86低重心 · 多段/范围伤-20% · 蜕壳次挡再减10%（破韧-10%）", "unlock_hint": "首次进入灵视菌塔自动解锁"},
	"seed_pustule_sac": {"slot": "dermal", "name": "腐殖脓球囊", "short": "腐殖脓球", "desc": "背后隆起4颗搏动脓球 · 受击/碎膜爆破1颗溅射2层【孢蚀】并回3%血（每6秒再生）", "unlock_hint": "登记毒囊基因自动解锁"},
	"seed_black_carapace": {"slot": "dermal", "name": "黑铁神经甲壳", "short": "黑铁甲壳", "desc": "体表嵌入黑钢接驳板 · 护膜存续减伤12% · 管路单源跳数上限提至5跳", "unlock_hint": "首次击败骨钟工坊首领自动解锁"},
	"seed_vent_spines": {"slot": "dermal", "name": "背脊泄压骨刺", "short": "泄压骨刺", "desc": "脊柱竖排骨刺与铜阀 · 三箍暴走时长+1.5s · 暴走自然出手溅射骨刺碎伤", "unlock_hint": "首次击败炼血熔炉首领自动解锁"},
	"seed_sacred_porcelain": {"slot": "dermal", "name": "开片圣瓷表皮", "short": "圣瓷表皮", "desc": "冰冷白瓷与冷金裂纹 · 每2s自动生2点护膜 · 溢出直灌【圣膏】池", "unlock_hint": "首次进入灵视菌塔自动解锁"},
	"seed_magma_hide": {"slot": "dermal", "name": "高压熔岩裂皮", "short": "熔岩裂皮", "desc": "躯干布满随压力炽亮的熔岩裂纹 · 自损/低血获【狂怒】速度+50%（受疗-20%）", "unlock_hint": "首次进入炼血熔炉自动解锁"},
	"seed_furnace_gland": {"slot": "gland", "name": "双心过载炉腺", "short": "过载炉腺", "desc": "胸腹侧裸露第二搏动炉腺 · 每波首次跌破25%血立回22%血并获3.5s 1.35×【超频】", "unlock_hint": "首次击败炼血熔炉首领或骨钟加压通关解锁"},
	"seed_shoulder_maw": {"slot": "gland", "name": "异位咀嚼肩嘴", "short": "咀嚼肩嘴", "desc": "锁骨裂开自主咀嚼小嘴 · 每次敌怪阵亡/破拆产出+1【养料】并吐出24伤骨弹", "unlock_hint": "登记修复腺或进入炼血熔炉解锁"},
	"seed_ocular_node": {"slot": "gland", "name": "多瞳视神经结", "short": "多瞳神经", "desc": "颈肩睁开多颗独立活眼 · 全攻击破韧+15% · 夺招窗口延长+0.25s", "unlock_hint": "首次进入灵视菌塔自动解锁"},
	"seed_leech_nest": {"slot": "gland", "name": "皮下血蛭巢腺", "short": "血蛭巢腺", "desc": "皮下苍白细虫游动 · 流血收割/引爆吸血4%并使血虱/蜂巢增伤25%", "unlock_hint": "首次击败灵视菌塔首领或熔炉加压通关解锁"},
}
const BOSS_PARTS := [0, 2]
const BOSS_SAMPLES := 15
const SEGMENT_NUTRIENT := 12
const CLONE_COST := 10
const CONTRACT_COST := 25
const GROWTH_STEPS := 3
const BREAK_PREFS := ["smart", "attack", "defense", "uncollected", "hunt", "random"]
const BREAK_PREF_NAMES := {
	"smart": "智能破拆",
	"attack": "优先攻击器官",
	"defense": "优先防御器官",
	"uncollected": "优先未收集",
	"hunt": "优先追猎目标",
	"random": "随机破拆",
}
const ENDINGS := {
	"return": {
		"id": "return",
		"title": "归 还",
		"short": "成为新心脏",
		"color": "5ce1e6",
		"summary": "接替半苏醒造物主，让整座深渊第一次完整呼吸。",
		"lines": [
			"你拆下胸腔里仍在轰鸣的旧泵，将自己缝进心室中央的动脉总管。",
			"倒吊的肋骨钟摆停止摆动，沸血熔炉的轰鸣沉入温和的节律。",
			"从泄压肉渠到无尽海沟，整座深渊迎来了诞生以来的第一次完整呼吸。",
		],
	},
	"usurp": {
		"id": "usurp",
		"title": "篡 位",
		"short": "抢走神心",
		"color": "f4ca72",
		"summary": "夺取造物主神心，远景拉开，地表山脉随你第一次握拳而移动。",
		"lines": [
			"你连根撕下仍在跳动的黄金神心，强行接驳进自己的六槽回路。",
			"镜头自万米深海急速拉远——潮汐退却，大陆架发出骨骼错位般的低吼。",
			"当你第一次握紧新的主臂，地表远方的山脉随之缓缓抬起。",
		],
	},
	"sever": {
		"id": "sever",
		"title": "脱 离",
		"short": "剪断脐带",
		"color": "ff6b8a",
		"summary": "斩断维系深渊的养分脐带，在寂静中听见自己的独立心跳。",
		"lines": [
			"锯刃落下，贯穿五层生态的苍白脐带在高压海流中断裂、退潮。",
			"造物主的回路彻底熄灭，再无神明与修会向你的神经广播节拍。",
			"面罩后只剩下一声清脆而孤独的搏动——那是完全属于你自己的心跳。",
		],
	},
}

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
		presets.append({"name": "原身体" if n == 0 else "试装", "slots": slots, "slot_settings": {}})
	return {
		"version": 2, "reef": {}, "genes": {}, "research": {}, "deep_clear": false,
		"bell_unlocked": false, "bell_wins": 0, "bell_deep_clear": false,
		"furnace_unlocked": false, "furnace_wins": 0, "furnace_deep_clear": false,
		"spire_unlocked": false, "spire_wins": 0, "spire_deep_clear": false,
		"chamber_unlocked": false, "chamber_wins": 0, "chamber_deep_clear": false,
		"endless_unlocked": false, "endless_wins": 0, "endless_best": 0,
		"hunt_contract": {}, "contract_serial": 0,
		"dive_zone": "reef",
		"dive_pressure": 1,
		"skeleton": "humanoid",
		"stance": "default",
		"links": {},
		"auto_policy": {"reserve_nutrient": false, "keep_burn_for_boiler": false, "boost_slot": -1},
		"unlocked_skeletons": ["humanoid"],
		"registered_organs": {},
		"catalysts": {},
		"unlocked_blueprints": [],
		"claimed_research": [],
		"pending_reroll": {},
		"rift_misses": 0,
		"catalyst_frac": 0.0,
		"tide_bounty": {},
		"unlocked_pressures": {"reef": 1, "bell": 0, "furnace": 0, "spire": 0, "chamber": 0},
		"gallery": [], "next_uid": 1, "nutrition": 0, "organs": [], "samples": {},
		"cultures": [], "culture_history": [], "culture_events": [], "culture_serial": 0, "culture_tutorial_used": false,
		"sockets": [0, 0, 0, 0, 0, 0], "spent": [0, 0, 0, 0, 0, 0],
		"presets": presets, "active_preset": 0, "hunt": -1,
		"boss_wins": 0, "boss_fights": 0, "gift_slot": -1, "gift_claimed": false,
		"lab_unlocked": false, "clone_free_used": false,
		"species_instincts": {}, "growth": {}, "dive_active": false,
		"expedition_serial": 0, "settled": [], "report": [],
		"gene_seeds": {"frame": "", "dermal": "", "gland": ""},
		"unlocked_seeds": [],
		"heart": "heart_embryo",
		"break_pref": "smart",
		"aberration_tier": 0,
		"endings_unlocked": [],
		"last_ending": "",
	}

func record_ending(ending_id: String) -> bool:
	if not ENDINGS.has(ending_id):
		return false
	var list: Array = data.get("endings_unlocked", [])
	if typeof(list) != TYPE_ARRAY:
		list = []
	if ending_id not in list:
		list.append(ending_id)
	data["endings_unlocked"] = list
	data["last_ending"] = ending_id
	var edef: Dictionary = ENDINGS[ending_id]
	message = "终局已收录：%s · %s" % [str(edef.title).replace(" ", ""), str(edef.short)]
	save()
	return true

func unlocked_endings() -> Array:
	var list = data.get("endings_unlocked", [])
	return list if list is Array else []

const ABERRATION_NAMES := ["0阶常态", "1阶微异", "2阶侵蚀", "3阶终极"]

func aberration_tier() -> int:
	return clampi(int(data.get("aberration_tier", 0)), 0, 3)

func set_aberration_tier(tier: int):
	var t := clampi(tier, 0, 3)
	data["aberration_tier"] = t
	message = "禁忌改造深度：" + ABERRATION_NAMES[t]
	save()

func recommended_aberration_tier(mutation_count: int = 0, zone: String = "") -> int:
	var base_t := aberration_tier()
	var auto_t := 0
	if mutation_count >= 3:
		auto_t = 3
	elif mutation_count == 2:
		auto_t = 3 if zone in ["chamber", "endless"] else 2
	elif mutation_count == 1:
		auto_t = 2 if zone in ["chamber", "endless"] else 1
	elif zone == "endless":
		auto_t = 1
	return maxi(base_t, auto_t)

static func part_name(part: int) -> String:
	return Registry.name_of(part)

static func part_short(part: int) -> String:
	return Registry.short_of(part)

static func part_slot(part: int) -> int:
	return Registry.slot_of(part)

static func part_key(part: int) -> String:
	return Registry.key_of(part)

static func part_cd(part: int) -> float:
	return Registry.cd_of(part)

static func branch_options(part: int, tier: int) -> Array:
	if tier == 3:
		if BRANCH3.has(part):
			return BRANCH3[part]
		var d3: Dictionary = Registry.get_def(part)
		var b3 = d3.get("branch3", [])
		return b3 if b3 is Array else []
	if tier == 5:
		if BRANCH5.has(part):
			return BRANCH5[part]
		var d5: Dictionary = Registry.get_def(part)
		var b5 = d5.get("branch5", [])
		return b5 if b5 is Array else []
	if tier == 8:
		return DEFAULT_BRANCH8 if Registry.has_id(part) else []
	return []

func current_skeleton() -> String:
	var sk := str(data.get("skeleton", "humanoid"))
	return sk if sk in Registry.SKELETONS else "humanoid"

func insect_genes_registered() -> int:
	var seen := {}
	for k in data.get("genes", {}).keys():
		var ks := str(k)
		if ks in ["0", "1", "bell_2", "b2", "furnace_2"]:
			seen[ks] = true
	for oid in data.get("registered_organs", {}).keys():
		var pid := int(oid)
		if Registry.race_of(pid) == "insect":
			seen["id_%d" % pid] = true
	return seen.size()

func skeleton_preview_allowed(skel: String) -> bool:
	if skel == "humanoid":
		return true
	if skeleton_unlocked(skel):
		return true
	if skel == "crawler":
		return insect_genes_registered() >= 2
	return false

func skeleton_unlocked(skel: String) -> bool:
	if skel == "humanoid":
		return true
	var list: Array = data.get("unlocked_skeletons", ["humanoid"])
	if skel in list:
		return true
	if skel == "crawler" and int(data.get("boss_wins", 0)) > 0 and insect_genes_registered() >= 2:
		return true
	if skel == "hover" and bool(data.get("spire_unlocked", false)):
		return true
	return false

func register_organ_gene(part_id: int):
	if not Registry.has_id(part_id):
		return
	if not data.has("registered_organs") or not (data.registered_organs is Dictionary):
		data["registered_organs"] = {}
	data.registered_organs[str(part_id)] = true

func is_organ_registered(part_id: int) -> bool:
	var reg: Dictionary = data.get("registered_organs", {})
	if reg.has(str(part_id)):
		return true
	# 兼容旧档 genes 键映射
	var legacy_map := {
		1: ["0"], 59: ["1"], 9: ["2"], 3: ["3"],
		22: ["bell_0", "b0"], 11: ["bell_1", "b1"], 24: ["bell_2", "b2"], 4: ["bell_3", "b3"],
		53: ["furnace_0"], 10: ["furnace_1"], 36: ["furnace_2"], 20: ["furnace_3"],
		13: ["spire_0"], 19: ["spire_1"], 67: ["spire_2"], 25: ["spire_3"],
		17: ["chamber_0"], 21: ["chamber_1"], 69: ["chamber_2"], 35: ["chamber_3"],
	}
	if legacy_map.has(part_id):
		var gdict: Dictionary = data.get("genes", {})
		for lk in legacy_map[part_id]:
			if gdict.has(str(lk)):
				return true
	# 若仓库已持有该实物也视为已登记
	for o in data.get("organs", []):
		if int(o.part) == part_id:
			return true
	return false

func catalyst_count(cid: String) -> int:
	return int(data.get("catalysts", {}).get(cid, 0))

func add_catalyst(cid: String, amount: int):
	if amount <= 0 or not Registry.CATALYSTS.has(cid):
		return
	if not data.has("catalysts") or not (data.catalysts is Dictionary):
		data["catalysts"] = {}
	data.catalysts[cid] = int(data.catalysts.get(cid, 0)) + amount

func grant_segment_catalysts(zone: String, depth: int = 1, is_chain_dive: bool = false) -> Dictionary:
	var base_total := 2 if depth <= 1 else (3 if depth == 2 else (4 if depth == 3 else 5))
	var total := base_total
	if is_chain_dive:
		var exact := float(base_total) * 1.35 + float(data.get("catalyst_frac", 0.0))
		total = int(floor(exact))
		data["catalyst_frac"] = exact - float(total)
	var pool_map := {
		"reef": ["blood_crystal", "rot_gland"],
		"bell": ["ember_slag"],
		"furnace": ["blood_crystal", "ember_slag"],
		"spire": ["frost_core", "rot_gland"],
		"chamber": ["ichor_gold"],
	}
	var pool: Array = pool_map.get(zone, ["blood_crystal"])
	var granted := {}
	for i in total:
		var cid := str(pool[i % pool.size()])
		add_catalyst(cid, 1)
		granted[cid] = int(granted.get(cid, 0)) + 1
	return granted

func record_pressure_clear(zone: String, cleared_depth: int):
	if zone not in ["reef", "bell", "furnace", "spire", "chamber"]:
		return
	if not data.has("unlocked_pressures") or not (data.unlocked_pressures is Dictionary):
		data["unlocked_pressures"] = {"reef": 1, "bell": 0, "furnace": 0, "spire": 0, "chamber": 0}
	var cur := int(data.unlocked_pressures.get(zone, 1))
	data.unlocked_pressures[zone] = mini(4, maxi(cur, cleared_depth + 1))

func ensure_tide_bounty() -> Dictionary:
	if not bool(data.get("bell_unlocked", false)):
		return {}
	var tb = data.get("tide_bounty", {})
	if tb is Dictionary and str(tb.get("zone", "")) != "":
		return tb
	return _rotate_tide_bounty(1)

func _rotate_tide_bounty(serial: int) -> Dictionary:
	var open_zones := ["reef"]
	if bool(data.get("bell_unlocked", false)): open_zones.append("bell")
	if bool(data.get("furnace_unlocked", false)): open_zones.append("furnace")
	if bool(data.get("spire_unlocked", false)): open_zones.append("spire")
	if bool(data.get("chamber_unlocked", false)): open_zones.append("chamber")
	if open_zones.size() < 2:
		return {}
	var echoes := ["bell", "furnace", "spire"]
	var z := str(open_zones[absi(serial) % open_zones.size()])
	var ec := str(echoes[absi(serial * 3 + 1) % echoes.size()])
	data["tide_bounty"] = {"zone": z, "echo": ec, "accepted": false, "serial": serial}
	return data["tide_bounty"]

func accept_tide_bounty(enable: bool = true) -> bool:
	var tb := ensure_tide_bounty()
	if tb.is_empty():
		return false
	tb["accepted"] = enable
	data["tide_bounty"] = tb
	save()
	return true

func settle_tide_bounty_on_clear(cleared_zone: String) -> Dictionary:
	var tb := ensure_tide_bounty()
	if tb.is_empty():
		return {}
	var bonus := {}
	if bool(tb.get("accepted", false)) and str(tb.get("zone", "")) == cleared_zone:
		# 潮汐悬赏箱：固定 2 份本章普通触媒（不吃连潜加成）
		bonus = grant_segment_catalysts(cleared_zone, 1, false)
	_rotate_tide_bounty(int(tb.get("serial", 1)) + 1)
	return bonus

func max_pressure_for(zone: String) -> int:
	var up: Dictionary = data.get("unlocked_pressures", {})
	var base: int = int(up.get(zone, 1 if zone == "reef" else 0))
	if zone == "reef" and int(data.get("boss_wins", 0)) > 0:
		base = maxi(base, 2)
	elif zone == "bell" and int(data.get("bell_wins", 0)) > 0:
		base = maxi(base, 2)
	elif zone == "furnace" and int(data.get("furnace_wins", 0)) > 0:
		base = maxi(base, 2)
	elif zone == "spire" and int(data.get("spire_wins", 0)) > 0:
		base = maxi(base, 2)
	elif zone == "chamber" and int(data.get("chamber_wins", 0)) > 0:
		base = maxi(base, 2)
	return maxi(1, base)

func set_dive_pressure(p: int) -> bool:
	var z := str(data.get("dive_zone", "reef"))
	var mx := max_pressure_for(z)
	if p < 1 or p > mx:
		message = "尚未解锁该章此档压强（需先通关前一档压强）"
		return false
	data["dive_pressure"] = p
	var names := ["", "常压 Ⅰ", "加压 Ⅱ", "超压 Ⅲ", "禁忌深度 Ⅳ"]
	message = "已切换压强：" + names[clampi(p, 1, 4)]
	save()
	return true

func recraft_research(part_id: int) -> int:
	if part_id not in data.get("claimed_research", []):
		message = "尚未完成该章节研究，无法复造"
		return -1
	var d := Registry.get_def(part_id)
	var ch := str(d.get("source", {}).get("chapter", "reef"))
	var cat_map := {"reef": ["blood_crystal", "rot_gland"], "bell": ["ember_slag"], "furnace": ["blood_crystal", "ember_slag"], "spire": ["frost_core", "rot_gland"], "chamber": ["ichor_gold"]}
	var allowed: Array = cat_map.get(ch, ["blood_crystal"])
	var total_avail := 0
	for cid in allowed:
		total_avail += catalyst_count(str(cid))
	if total_avail < 2:
		message = "该章普通触媒不足（需要共 2 份）"
		return -1
	var rem := 2
	for cid in allowed:
		var take := mini(rem, catalyst_count(str(cid)))
		if take > 0:
			data.catalysts[str(cid)] = catalyst_count(str(cid)) - take
			rem -= take
		if rem <= 0:
			break
	var uid := add_organ(part_id, "white", "", "research")
	message = "研究复造完成：" + Registry.name_of(part_id)
	save()
	return uid

func chapter_cleared(chapter: String) -> bool:
	match chapter:
		"reef": return int(data.get("boss_wins", 0)) > 0
		"bell": return int(data.get("bell_wins", 0)) > 0
		"furnace": return int(data.get("furnace_wins", 0)) > 0
		"spire": return int(data.get("spire_wins", 0)) > 0
		"chamber": return int(data.get("chamber_wins", 0)) > 0
	return false

func can_craft_blueprint(part_id: int) -> Dictionary:
	if not Registry.BLUEPRINTS.has(part_id):
		return {"ok": false, "reason": "未知固定蓝图"}
	if not Registry.is_enabled(part_id):
		return {"ok": false, "reason": "该蓝图将在后续批次开放"}
	var bp: Dictionary = Registry.BLUEPRINTS[part_id]
	if not chapter_cleared(str(bp.chapter)):
		return {"ok": false, "reason": "需先通关对应章节常压"}
	for req_id in bp.requires_ids:
		if not is_organ_registered(int(req_id)):
			return {"ok": false, "reason": "缺少行为登记：" + Registry.name_of(int(req_id))}
	for cid in bp.catalysts:
		var need := int(bp.catalysts[cid])
		if catalyst_count(str(cid)) < need:
			var cname := str(Registry.CATALYSTS.get(str(cid), {}).get("name", cid))
			return {"ok": false, "reason": "触媒不足：%s %d/%d" % [cname, catalyst_count(str(cid)), need]}
	return {"ok": true, "reason": ""}

func craft_blueprint(part_id: int) -> int:
	var check := can_craft_blueprint(part_id)
	if not bool(check.ok):
		message = str(check.reason)
		return -1
	var bp: Dictionary = Registry.BLUEPRINTS[part_id]
	for cid in bp.catalysts:
		data.catalysts[str(cid)] = catalyst_count(str(cid)) - int(bp.catalysts[cid])
	if not data.has("unlocked_blueprints") or not (data.unlocked_blueprints is Array):
		data["unlocked_blueprints"] = []
	if part_id not in data.unlocked_blueprints:
		data.unlocked_blueprints.append(part_id)
	var uid := add_organ(part_id, "white", "", "blueprint")
	register_organ_gene(part_id)
	message = "蓝图合成完成：" + Registry.name_of(part_id)
	save()
	return uid

func check_research_rewards() -> Array:
	if not data.has("claimed_research") or not (data.claimed_research is Array):
		data["claimed_research"] = []
	var rules := [
		{"id": 46, "chapter": "reef", "reqs": [59, 1]},
		{"id": 52, "chapter": "reef", "reqs": [3]},
		{"id": 47, "chapter": "bell", "reqs": [4]},
		{"id": 33, "chapter": "bell", "reqs": [24, 7]},
		{"id": 54, "chapter": "furnace", "reqs": [53, 20]},
		{"id": 63, "chapter": "furnace", "reqs": [10, 61]},
		{"id": 48, "chapter": "spire", "reqs": [25, 41]},
		{"id": 62, "chapter": "spire", "reqs": [19]},
		{"id": 56, "chapter": "chamber", "reqs": [69, 12]},
		{"id": 28, "chapter": "chamber", "reqs": []},
	]
	var newly_claimed := []
	for r in rules:
		var pid := int(r.id)
		if not Registry.is_enabled(pid) or pid in data.claimed_research:
			continue
		if not chapter_cleared(str(r.chapter)):
			continue
		var all_ok := true
		for req_id in r.reqs:
			if not is_organ_registered(int(req_id)):
				all_ok = false
				break
		if pid == 28 and not has_completed_culture():
			all_ok = false
		if all_ok:
			data.claimed_research.append(pid)
			add_organ(pid, "white", "", "research")
			register_organ_gene(pid)
			newly_claimed.append(pid)
	if not newly_claimed.is_empty():
		save()
	return newly_claimed

func is_organ_protected(uid: int) -> bool:
	var o := organ(uid)
	if o.is_empty():
		return true
	if bool(o.get("locked", false)):
		return true
	if growth_active() and int(data.growth.get("uid", -1)) == uid:
		return true
	for pi in data.presets.size():
		for s in 6:
			if slot_uid(pi, s) == uid:
				return true
	if not gallery_using_uid(uid).is_empty():
		return true
	return false

# ② 活性改造台：锁池洗练（骨钟首胜开，1 触媒 + 4 营养，新旧二选一）
func start_trait_reroll(uid: int, catalyst_id: String, seed_override := -1) -> Dictionary:
	if int(data.get("bell_wins", 0)) <= 0:
		message = "骨钟工坊首胜后开放词缀洗练"
		return {}
	var o := organ(uid)
	if o.is_empty():
		message = "未找到目标器官"
		return {}
	if not Registry.CATALYSTS.has(catalyst_id) or catalyst_count(catalyst_id) < 1:
		message = "触媒不足：需要 1 份"
		return {}
	if int(data.nutrition) < 4:
		message = "营养液不足：洗练需要 4"
		return {}
	data.catalysts[catalyst_id] = catalyst_count(catalyst_id) - 1
	data.nutrition = int(data.nutrition) - 4
	var keys := TRAITS.keys()
	var old_t := str(o.get("innate_trait", ""))
	var pool := []
	for k in keys:
		if str(k) != old_t:
			pool.append(str(k))
	var sv := seed_override if seed_override >= 0 else (int(data.expedition_serial) * 31 + uid * 17 + int(data.nutrition) * 7)
	var new_t: String = pool[absi(sv) % pool.size()]
	data["pending_reroll"] = {"uid": uid, "old_trait": old_t, "new_trait": new_t, "affected_gallery": gallery_using_uid(uid)}
	message = "洗练候选：%s → %s（请选择保留或替换）" % [old_t, new_t]
	save()
	return data["pending_reroll"]

func resolve_trait_reroll(accept_new: bool) -> bool:
	var pr = data.get("pending_reroll", {})
	if not (pr is Dictionary) or pr.is_empty():
		return false
	var o := organ(int(pr.uid))
	if not o.is_empty() and accept_new:
		o["innate_trait"] = str(pr.new_trait)
	data["pending_reroll"] = {}
	message = "已应用新词缀" if accept_new else "已保留原词缀"
	save()
	return true

# ② 活性改造台：转系接口（熔炉首胜开，3 同种触媒 + 6 营养，替换上次改造）
func convert_faction(uid: int, catalyst_id: String) -> bool:
	if int(data.get("furnace_wins", 0)) <= 0:
		message = "炼血熔炉首胜后开放转系改造"
		return false
	var o := organ(uid)
	if o.is_empty():
		return false
	var cat_to_faction := {
		"blood_crystal": "heretic_lab",
		"rot_gland": "rot_garden",
		"ember_slag": "brass_order",
		"frost_core": "deep_abyss",
		"ichor_gold": "bone_court",
	}
	if not cat_to_faction.has(catalyst_id):
		message = "该触媒不支持定向转系"
		return false
	if catalyst_count(catalyst_id) < 3:
		message = "触媒不足：转系需要 3 份同种触媒"
		return false
	if int(data.nutrition) < 6:
		message = "营养液不足：转系需要 6"
		return false
	var pid := int(o.part)
	var new_fv := str(cat_to_faction[catalyst_id])
	# 纯治疗件禁止强装攻击型挂火接口（§6.2 触媒边界）
	if Registry.has_tag(pid, "heal") and not Registry.has_tag(pid, "attack") and new_fv == "brass_order":
		message = "纯治疗器官不兼容命中灼烧转系"
		return false
	data.catalysts[catalyst_id] = catalyst_count(catalyst_id) - 3
	data.nutrition = int(data.nutrition) - 6
	o["faction_variant"] = new_fv
	message = "转系改造完成：%s · %s" % [Registry.name_of(pid), str(FACTION_VARIANTS[new_fv][0])]
	save()
	return true

# ③ 基因提纯升阶（骨钟首胜开，3 件同槽同品质冗余非锁定件 + 2 同种普通触媒，白→蓝、蓝→紫）
func purify_organs(uids: Array, catalyst_id: String) -> int:
	if int(data.get("bell_wins", 0)) <= 0:
		message = "骨钟工坊首胜后开放基因提纯"
		return -1
	if uids.size() != 3:
		message = "基因提纯需要恰好 3 件同槽同品质实物"
		return -1
	if not Registry.CATALYSTS.has(catalyst_id) or catalyst_id == "aberrant_fluid" or catalyst_count(catalyst_id) < 2:
		message = "普通触媒不足：需要 2 份同种普通触媒"
		return -1
	var seen_u := {}
	var objs := []
	for u in uids:
		var ui := int(u)
		if seen_u.has(ui) or is_organ_protected(ui):
			message = "包含重复或受保护/已装配器官，无法投入提纯"
			return -1
		seen_u[ui] = true
		var o := organ(ui)
		if o.is_empty():
			return -1
		objs.append(o)
	var base_o: Dictionary = objs[0]
	var base_slot := Registry.slot_of(int(base_o.part))
	var base_rar := str(base_o.rarity)
	if base_rar == "purple":
		message = "畸变紫已是最高品质，不可继续提纯"
		return -1
	for o in objs:
		if Registry.slot_of(int(o.part)) != base_slot or str(o.rarity) != base_rar:
			message = "3 件器官必须同槽位且同品质"
			return -1
	var next_rar := "blue" if base_rar == "white" else "purple"
	var inherited_trait := ""
	for o in objs:
		if str(o.get("innate_trait", "")) != "":
			inherited_trait = str(o.innate_trait)
			break
	if inherited_trait == "":
		inherited_trait = roll_trait(int(base_o.uid) + int(data.next_uid))
	data.catalysts[catalyst_id] = catalyst_count(catalyst_id) - 2
	for ui in seen_u.keys():
		for k in range(data.organs.size() - 1, -1, -1):
			if int(data.organs[k].uid) == int(ui):
				data.organs.remove_at(k)
				break
	var new_uid := add_organ(int(base_o.part), next_rar, inherited_trait, "purify", str(base_o.get("faction_variant", "wild")))
	message = "基因提纯成功：%s 升至 %s" % [Registry.name_of(int(base_o.part)), str(RARITY_NAME[next_rar])]
	save()
	return new_uid

# ④ 混沌缝合（灵视菌塔开放，2 或 3 件不同生态冗余非锁定件 + 1 禁忌畸变液）
func chaos_stitch(uids: Array, seed_override := -1) -> int:
	if not bool(data.get("spire_unlocked", false)):
		message = "进入灵视菌塔后开放混沌缝合"
		return -1
	if uids.size() < 2 or uids.size() > 3:
		message = "混沌缝合需要 2 或 3 件不同生态的冗余实物"
		return -1
	if catalyst_count("aberrant_fluid") < 1:
		message = "缺少禁忌畸变液（需要 1 份）"
		return -1
	var seen_u := {}
	var races := {}
	var objs := []
	for u in uids:
		var ui := int(u)
		if seen_u.has(ui) or is_organ_protected(ui):
			message = "包含重复或受保护/已装配器官，无法投入缝合"
			return -1
		seen_u[ui] = true
		var o := organ(ui)
		if o.is_empty():
			return -1
		var rc := Registry.race_of(int(o.part))
		if races.has(rc):
			message = "混沌缝合要求投入的器官来自不同生态/种族"
			return -1
		races[rc] = true
		objs.append(o)
	# 从副原体提取有效跨系副机制池（严禁复制胚胎/契约/改槽/掉落规则）
	var mech_map := {
		"mech": "chaos_spark_shrapnel",
		"insect": "chaos_maggot_tail",
		"abyss": "chaos_frost_rail",
		"fungi": "chaos_spore_cloud",
		"beast": "chaos_rend_fang",
		"sacred": "chaos_ward_brand",
		"heretic": "chaos_blood_surge",
		"relic": "chaos_mirror_pulse",
	}
	var pool := []
	for idx in range(1, objs.size()):
		var rc := Registry.race_of(int(objs[idx].part))
		var mk := str(mech_map.get(rc, ""))
		if mk != "" and mk not in pool:
			pool.append(mk)
	if pool.is_empty():
		message = "副原体无可用混沌机制池，未消耗材料"
		return -1
	data.catalysts["aberrant_fluid"] = catalyst_count("aberrant_fluid") - 1
	var base_o: Dictionary = objs[0]
	var sv := seed_override if seed_override >= 0 else (int(data.next_uid) * 97 + int(base_o.part) * 13)
	var take_two := (objs.size() == 3 and pool.size() >= 2 and (absi(sv) % 100) < 25)
	var chosen_mechs := [pool[0]]
	if take_two:
		chosen_mechs.append(pool[1])
	for ui in seen_u.keys():
		for k in range(data.organs.size() - 1, -1, -1):
			if int(data.organs[k].uid) == int(ui):
				data.organs.remove_at(k)
				break
	var new_uid := add_organ(int(base_o.part), "purple", roll_trait(sv), "chaos", str(base_o.get("faction_variant", "wild")))
	var no := organ(new_uid)
	no["chaos_mechanisms"] = chosen_mechs
	no["sub_action"] = ",".join(chosen_mechs)
	message = "混沌缝合完成：%s（获得 %d 条混沌机制）" % [Registry.name_of(int(base_o.part)), chosen_mechs.size()]
	save()
	return new_uid

func switch_skeleton(skel: String, force := false) -> bool:
	if skel not in Registry.SKELETONS:
		return false
	if not force and not skeleton_unlocked(skel):
		message = "尚未解锁体架：" + str(Registry.SKELETON_NAMES.get(skel, skel))
		return false
	data["skeleton"] = skel
	message = "已切换体架：" + str(Registry.SKELETON_NAMES.get(skel, skel)) + "（保留全部配装与配置）"
	save()
	return true

func gallery_using_uid(uid: int) -> Array:
	var out := []
	for idx in data.gallery.size():
		var body = data.gallery[idx]
		if body == null or not (body is Dictionary):
			continue
		var slots = body.get("slots", {})
		for ref in slots.values():
			if str(ref) != "" and int(ref) == uid:
				out.append(idx)
				break
	return out

func break_pref() -> String:
	var p := str(data.get("break_pref", "smart"))
	return p if p in BREAK_PREFS else "smart"

func set_break_pref(pref: String) -> bool:
	if pref not in BREAK_PREFS:
		return false
	data["break_pref"] = pref
	save()
	return true

func load_save():
	data = fresh()
	if not persistent or not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var raw_text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var old_ver := int(parsed.get("version", 1))
	if old_ver < 2:
		var bak_path := path + ".v1.bak"
		if not FileAccess.file_exists(bak_path):
			var bf := FileAccess.open(bak_path, FileAccess.WRITE)
			if bf != null:
				bf.store_string(raw_text)
				bf.close()
	var base := fresh()
	for key in base:
		if parsed.has(key):
			base[key] = parsed[key]
	base["version"] = 2
	# JSON 读回的数字是浮点，统一还原成整数。
	for key in ["next_uid", "nutrition", "active_preset", "hunt", "boss_wins", "boss_fights", "bell_wins", "furnace_wins", "spire_wins", "chamber_wins", "endless_wins", "endless_best", "gift_slot", "expedition_serial", "culture_serial"]:
		base[key] = int(base[key])
	if bool(base.deep_clear) and not bool(base.bell_unlocked):
		base.bell_unlocked = true
	if int(base.bell_wins) > 0 and not bool(base.furnace_unlocked):
		base.furnace_unlocked = true
	if int(base.furnace_wins) > 0 and not bool(base.spire_unlocked):
		base.spire_unlocked = true
	if int(base.spire_wins) > 0 and not bool(base.chamber_unlocked):
		base.chamber_unlocked = true
	if int(base.chamber_wins) > 0 and not bool(base.endless_unlocked):
		base.endless_unlocked = true
	if str(base.get("break_pref", "smart")) not in BREAK_PREFS:
		base["break_pref"] = "smart"
	if str(base.dive_zone) not in ["reef", "bell", "furnace", "spire", "chamber", "endless"]:
		base.dive_zone = "reef"
	if str(base.dive_zone) == "bell" and not bool(base.bell_unlocked):
		base.dive_zone = "reef"
	if str(base.dive_zone) == "furnace" and not bool(base.furnace_unlocked):
		base.dive_zone = "bell" if bool(base.bell_unlocked) else "reef"
	if str(base.dive_zone) == "spire" and not bool(base.spire_unlocked):
		base.dive_zone = "furnace" if bool(base.furnace_unlocked) else "reef"
	if str(base.dive_zone) == "chamber" and not bool(base.chamber_unlocked):
		base.dive_zone = "spire" if bool(base.spire_unlocked) else "reef"
	if str(base.dive_zone) == "endless" and not bool(base.endless_unlocked):
		base.dive_zone = "chamber" if bool(base.chamber_unlocked) else "reef"
	if typeof(base.get("hunt_contract", {})) != TYPE_DICTIONARY:
		base["hunt_contract"] = {}
	elif not base.hunt_contract.is_empty():
		base.hunt_contract["part"] = int(base.hunt_contract.get("part", 0))
	if not HEARTS.has(str(base.get("heart", ""))):
		base["heart"] = "heart_embryo"
	if typeof(base.get("endings_unlocked", [])) != TYPE_ARRAY:
		base["endings_unlocked"] = []
	else:
		var clean_endings: Array = []
		for eid in base.endings_unlocked:
			var es := str(eid)
			if ENDINGS.has(es) and es not in clean_endings:
				clean_endings.append(es)
		base["endings_unlocked"] = clean_endings
	if str(base.get("last_ending", "")) != "" and not ENDINGS.has(str(base.get("last_ending", ""))):
		base["last_ending"] = ""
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
	if str(base.get("skeleton", "humanoid")) not in Registry.SKELETONS:
		base["skeleton"] = "humanoid"
	if not (base.get("links") is Dictionary):
		base["links"] = {}
	if not (base.get("auto_policy") is Dictionary):
		base["auto_policy"] = {"reserve_nutrient": false, "keep_burn_for_boiler": false, "boost_slot": -1}
	else:
		base["auto_policy"]["boost_slot"] = int(base["auto_policy"].get("boost_slot", -1))
	if not (base.get("unlocked_skeletons") is Array) or base.unlocked_skeletons.is_empty():
		base["unlocked_skeletons"] = ["humanoid"]
	if "humanoid" not in base.unlocked_skeletons:
		base.unlocked_skeletons.append("humanoid")
	if not (base.get("catalysts") is Dictionary):
		base["catalysts"] = {}
	else:
		var cats := {}
		for ck in base.catalysts:
			cats[str(ck)] = int(base.catalysts[ck])
		base["catalysts"] = cats
	if not (base.get("unlocked_pressures") is Dictionary):
		base["unlocked_pressures"] = {"reef": 1, "bell": 0, "furnace": 0, "spire": 0, "chamber": 0}
	var up: Dictionary = base["unlocked_pressures"]
	up["reef"] = maxi(int(up.get("reef", 1)), 2 if int(base.boss_wins) > 0 else 1)
	if bool(base.bell_unlocked):
		up["bell"] = maxi(int(up.get("bell", 0)), 2 if int(base.bell_wins) > 0 else 1)
	if bool(base.furnace_unlocked):
		up["furnace"] = maxi(int(up.get("furnace", 0)), 2 if int(base.furnace_wins) > 0 else 1)
	if bool(base.spire_unlocked):
		up["spire"] = maxi(int(up.get("spire", 0)), 2 if int(base.spire_wins) > 0 else 1)
	if bool(base.chamber_unlocked):
		up["chamber"] = maxi(int(up.get("chamber", 0)), 2 if int(base.chamber_wins) > 0 else 1)
	for pr in base.presets:
		if pr is Dictionary and not pr.has("slot_settings"):
			pr["slot_settings"] = {}
	data = base
	# 兼容迁移老档六席作品：补齐 skeleton / stance / links / auto_policy / slot_settings
	for idx in data.gallery.size():
		var body = data.gallery[idx]
		if body == null or not (body is Dictionary):
			continue
		if not body.has("skeleton") or str(body.skeleton) not in Registry.SKELETONS:
			body["skeleton"] = "humanoid"
		if not body.has("stance"):
			body["stance"] = "default"
		if not body.has("links") or not (body.links is Dictionary):
			body["links"] = {}
		if not body.has("auto_policy") or not (body.auto_policy is Dictionary):
			body["auto_policy"] = {"reserve_nutrient": false, "keep_burn_for_boiler": false, "boost_slot": -1}
		else:
			body["auto_policy"]["boost_slot"] = int(body["auto_policy"].get("boost_slot", -1))
		if not body.has("slot_settings") or not (body.slot_settings is Dictionary):
			var ss := {}
			var old_settings = body.get("settings", {})
			var gslots = body.get("slots", {})
			for s in 6:
				var ref := str(gslots.get(str(s), ""))
				if ref != "" and old_settings is Dictionary and old_settings.has(ref):
					var pair = old_settings[ref]
					if pair is Array and pair.size() >= 2:
						ss[str(s)] = {"choices": pair[0].duplicate(true) if pair[0] is Dictionary else {}, "active_instinct": str(pair[1])}
			body["slot_settings"] = ss
	if not parsed.has("gallery"):
		for index in 2:
			for s in 6:
				if slot_uid(index,s)>=0:
					collect_work(index,index,false)
					break
	if old_ver < 2 and persistent:
		save()

func save():
	if not persistent:
		return
	var payload := JSON.stringify(data, "\t")
	var tmp_path := path + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(payload)
	f.close()
	var verify := FileAccess.open(tmp_path, FileAccess.READ)
	if verify == null:
		return
	var check_parsed = JSON.parse_string(verify.get_as_text())
	verify.close()
	if typeof(check_parsed) != TYPE_DICTIONARY:
		return
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var wf := FileAccess.open(path, FileAccess.WRITE)
	if wf != null:
		wf.store_string(payload)
		wf.close()
	DirAccess.remove_absolute(abs_tmp)

func _preset_slot_settings(preset_idx: int) -> Dictionary:
	var pr = data.presets[preset_idx]
	if not pr.has("slot_settings") or not (pr.slot_settings is Dictionary):
		pr["slot_settings"] = {}
	return pr["slot_settings"]

func collect_work(index,source=-1,commit=true):
	if source<0:source=int(data.active_preset)
	while data.gallery.size()<6:data.gallery.append(null)
	var body=data.presets[source].slots.duplicate(true)
	var p_ss := _preset_slot_settings(source)
	var settings={}
	var slot_settings={}
	for s in 6:
		var sk := str(s)
		var ref := str(body.get(sk, ""))
		if ref == "":
			continue
		var o=organ(int(ref))
		if o.is_empty():return
		var sc: Dictionary = p_ss[sk].choices.duplicate(true) if (p_ss.has(sk) and p_ss[sk] is Dictionary and p_ss[sk].has("choices")) else o.choices.duplicate(true)
		var si: String = str(p_ss[sk].active_instinct) if (p_ss.has(sk) and p_ss[sk] is Dictionary and p_ss[sk].has("active_instinct")) else str(o.active_instinct)
		settings[ref]=[sc.duplicate(true),si]
		slot_settings[sk]={"choices":sc.duplicate(true),"active_instinct":si}
	data.gallery[index]={
		"slots":body,
		"settings":settings,
		"slot_settings":slot_settings,
		"skeleton":current_skeleton(),
		"stance":str(data.get("stance","default")),
		"links":data.get("links",{}).duplicate(true),
		"auto_policy":data.get("auto_policy",{}).duplicate(true),
		"gene_seeds":data.gene_seeds.duplicate(true),
		"heart":str(data.get("heart","heart_embryo")),
		"aberration_tier":aberration_tier(),
	}
	if not commit:return
	save()

func organ_display_name(o: Dictionary) -> String:
	if o.is_empty():
		return ""
	var custom := str(o.get("custom_name", ""))
	if custom != "":
		return custom
	return Registry.name_of(int(o.part))

func work_label(index):
	if index>=data.gallery.size() or data.gallery[index]==null:return ""
	var slots=data.gallery[index].slots
	var labels=[]
	for s in [0,1,2]:
		var ref=str(slots.get(str(s),""))
		var o=organ(int(ref)) if ref!="" else {}
		if o.is_empty():
			labels.append("素体")
		elif str(o.get("custom_name", "")) != "":
			labels.append(str(o.custom_name))
		else:
			labels.append(Registry.short_of(int(o.part)))
	return "0%d  ·  "%(index+1)+" / ".join(labels)

func wear_work(index):
	if work_label(index)=="":return false
	var body=data.gallery[index]
	var gslots = body.get("slots", {})
	for ref in gslots.values():
		if str(ref)!="" and organ(int(ref)).is_empty():return false
	var preset_idx := int(data.active_preset)
	data.presets[preset_idx].slots=gslots.duplicate(true)
	var new_ss := {}
	if body.has("slot_settings") and body.slot_settings is Dictionary and not body.slot_settings.is_empty():
		new_ss = body.slot_settings.duplicate(true)
	else:
		var old_settings = body.get("settings", {})
		for s in 6:
			var sk := str(s)
			var ref := str(gslots.get(sk, ""))
			if ref != "" and old_settings is Dictionary and old_settings.has(ref):
				var pair = old_settings[ref]
				if pair is Array and pair.size() >= 2:
					new_ss[sk] = {"choices": pair[0].duplicate(true) if pair[0] is Dictionary else {}, "active_instinct": str(pair[1])}
	data.presets[preset_idx]["slot_settings"] = new_ss
	if body.has("skeleton") and str(body.skeleton) in Registry.SKELETONS:
		data["skeleton"] = str(body.skeleton)
	if body.has("stance"):
		data["stance"] = str(body.stance)
	if body.has("links") and body.links is Dictionary:
		data["links"] = body.links.duplicate(true)
	if body.has("auto_policy") and body.auto_policy is Dictionary:
		data["auto_policy"] = body.auto_policy.duplicate(true)
	if body.has("gene_seeds") and body.gene_seeds is Dictionary:
		data.gene_seeds={"frame":str(body.gene_seeds.get("frame","")),"dermal":str(body.gene_seeds.get("dermal","")),"gland":str(body.gene_seeds.get("gland",""))}
	if body.has("heart") and HEARTS.has(str(body.heart)):
		data["heart"]=str(body.heart)
	data["aberration_tier"]=clampi(int(body.get("aberration_tier",0)),0,3)
	save()
	return true

func organ(uid: int) -> Dictionary:
	for o in data.organs:
		if int(o.uid) == uid:
			return o
	return {}

func add_organ(part: int, rarity := "white", trait_id := "", origin := "drop", faction_variant := "wild", relic_power := "", relic_tier := 0) -> int:
	var uid: int = int(data.next_uid)
	data.next_uid = uid + 1
	data.organs.append({"uid": uid, "part": part, "rarity": rarity, "innate_trait": trait_id, "origin": origin, "species_key": Registry.key_of(part), "faction_variant": faction_variant, "relic_power": relic_power, "relic_tier": relic_tier, "active_instinct": "", "choices": {}, "locked": origin == "drop" and data.organs.is_empty()})
	return uid

func seed_unlocked(seed_id: String) -> bool:
	if not GENE_SEEDS.has(seed_id):
		return false
	if seed_id in data.unlocked_seeds:
		return true
	match seed_id:
		"seed_ossmodula":
			return int(data.boss_wins) > 0
		"seed_chitin_limb":
			return data.genes.has("0")
		"seed_fetal_coil":
			return bool(data.get("spire_unlocked", false))
		"seed_pustule_sac":
			return data.genes.has("2")
		"seed_black_carapace":
			return int(data.bell_wins) > 0
		"seed_vent_spines":
			return int(data.get("furnace_wins", 0)) > 0
		"seed_sacred_porcelain":
			return bool(data.get("spire_unlocked", false))
		"seed_magma_hide":
			return bool(data.get("furnace_unlocked", false))
		"seed_furnace_gland":
			return int(data.get("furnace_wins", 0)) > 0 or bool(data.get("bell_deep_clear", false))
		"seed_shoulder_maw":
			return data.genes.has("3") or bool(data.get("furnace_unlocked", false))
		"seed_ocular_node":
			return bool(data.get("spire_unlocked", false))
		"seed_leech_nest":
			return int(data.get("spire_wins", 0)) > 0 or bool(data.get("furnace_deep_clear", false))
	return false

func heart_unlocked(heart_id: String) -> bool:
	if not HEARTS.has(heart_id):
		return false
	match heart_id:
		"heart_embryo":
			return true
		"heart_brass":
			return int(data.bell_wins) > 0
		"heart_frenzy":
			return bool(data.get("furnace_unlocked", false))
		"heart_rot":
			return data.genes.has("2")
		"heart_ichor":
			return bool(data.get("spire_unlocked", false))
		"heart_abyss":
			return int(data.get("furnace_wins", 0)) > 0
		"heart_mimic":
			return int(data.get("spire_wins", 0)) > 0
	return false

func equip_heart(heart_id: String) -> bool:
	if not heart_unlocked(heart_id):
		message = "尚未解锁该心脏蓝图"
		return false
	data["heart"] = heart_id
	message = "已灌流心脏：" + str(HEARTS[heart_id].name)
	save()
	return true

func equip_gene_seed(seed_id: String, slot_key := "") -> bool:
	if seed_id == "":
		if slot_key in ["frame", "dermal", "gland"]:
			data.gene_seeds[slot_key] = ""
			message = "已卸下素体基因种子"
			save()
			return true
		return false
	if not GENE_SEEDS.has(seed_id) or not seed_unlocked(seed_id):
		message = "尚未解锁该基因种子蓝图"
		return false
	var sk := str(GENE_SEEDS[seed_id].slot)
	data.gene_seeds[sk] = "" if str(data.gene_seeds.get(sk, "")) == seed_id else seed_id
	message = ("已植入基因种子：" + str(GENE_SEEDS[seed_id].name)) if data.gene_seeds[sk] != "" else ("已卸下：" + str(GENE_SEEDS[seed_id].name))
	save()
	return true

func slot_uid(preset: int, slot: int) -> int:
	if preset < 0:
		preset = int(data.active_preset)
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
	# 下潜真实读取当前装配，空槽保持 -1（主臂回落素体短钳，其余槽位未激活）。
	return preset_parts(preset)

# Only equipped instances carry upgrades. A trial replacement with the same
# part number as a vacant slot must never inherit another item's properties.
func combat_effects() -> Dictionary:
	var out := {}
	var preset_idx := int(data.active_preset)
	var p_ss := _preset_slot_settings(preset_idx)
	for slot in 6:
		var o := organ(slot_uid(preset_idx, slot))
		if o.is_empty():continue
		var part := int(o.part)
		var expected_slot := Registry.slot_of(part)
		# 允许裂变脊柱（32）在背槽（4）装配第二把主臂（0）
		var dual_arm_ok := (slot == 4 and expected_slot == 0 and equipped_part(preset_idx, 2) == 32)
		if expected_slot != slot and not dual_arm_ok:continue
		out[slot]=organ_effects(o, slot, p_ss.get(str(slot), {}))
	return out

func organ_effects(o:Dictionary,slot:int,slot_override:Dictionary={}) -> Dictionary:
	var part := int(o.part)
	var tier := int(data.sockets[slot])
	var use_choices: Dictionary = slot_override.get("choices", o.choices) if (slot_override is Dictionary and slot_override.has("choices")) else o.choices
	var use_instinct: String = str(slot_override.get("active_instinct", o.active_instinct)) if (slot_override is Dictionary and slot_override.has("active_instinct")) else str(o.active_instinct)
	var branch := ""
	var b3_opts := branch_options(part, 3)
	if tier >= 3 and not b3_opts.is_empty():
		branch = str(b3_opts[0][0])
		for opt in b3_opts:
			if str(use_choices.get("3", "")) == str(opt[0]):
				branch = str(opt[0])
	var branch5 := ""
	var b5_opts := branch_options(part, 5)
	if tier >= 5 and not b5_opts.is_empty():
		branch5 = str(b5_opts[0][0])
		for opt in b5_opts:
			if str(use_choices.get("5", "")) == str(opt[0]):
				branch5 = str(opt[0])
	var branch8 := ""
	var b8_opts := branch_options(part, 8)
	if tier >= 8 and not b8_opts.is_empty():
		branch8 = str(b8_opts[0][0])
		for opt in b8_opts:
			if str(use_choices.get("8", "")) == str(opt[0]):
				branch8 = str(opt[0])
	return {
		"uid": int(o.get("uid", -1)),
		"part": part,
		"tier": tier,
		"branch": branch,
		"branch5": branch5,
		"branch8": branch8,
		"innate": str(o.innate_trait),
		"instinct": use_instinct,
		"faction_variant": str(o.get("faction_variant", "wild")),
		"relic_power": str(o.get("relic_power", "")),
		"relic_tier": int(o.get("relic_tier", 0)),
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
			register_organ_gene(part)
			lines.append(("带回" if won else "已拆下并保留") + "：" + part_name(part) + label_suffix(organ(uid)))
			if first_win:
				data.lab_unlocked = true
				data.gift_slot = part_slot(part)
				# 首次回城保留原身体预设，在第二个预设中试装。
				data.presets[1].slots[str(part_slot(part))] = str(uid)
				data.active_preset = 1
		if won:
			data.boss_wins = int(data.boss_wins) + 1
		if first_win:
			data.nutrition = int(data.nutrition) + SEGMENT_NUTRIENT
			lines.append("首次击败司闸官：本段固定营养液 +%d" % SEGMENT_NUTRIENT)
			lines.append("赠送 1 次「%s」接驳位免费 +3 蜕变" % SLOTS[int(data.gift_slot)] if int(data.gift_slot) >= 0 else "本次未拆下器官，免费 +3 留待首次带回器官时发放")
		elif won and int(data.gift_slot) < 0 and broken >= 0:
			data.gift_slot = part_slot(BOSS_PARTS[broken])
			lines.append("补发赠送：1 次「%s」接驳位免费 +3 蜕变" % SLOTS[int(data.gift_slot)])
		var hunt := int(data.hunt)
		if won and hunt in BOSS_PARTS and (broken < 0 or BOSS_PARTS[broken] != hunt):
			data.samples[str(hunt)] = samples_of(hunt) + 5
			lines.append("追猎命中未拆到的%s：定向样本 +5（现有 %d / %d）" % [part_name(hunt), samples_of(hunt), BOSS_SAMPLES])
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
	var fv := str(o.get("faction_variant", "wild"))
	if fv != "" and fv != "wild" and FACTION_VARIANTS.has(fv):
		s += "  ·  " + str(FACTION_VARIANTS[fv][0])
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
	var slot: int = Registry.slot_of(int(o.part))
	if slot < 0:
		return false
	var p_ss := _preset_slot_settings(preset)
	for s in 6:
		if slot_uid(preset, s) == uid and s != slot:
			data.presets[preset].slots[str(s)] = ""
			p_ss.erase(str(s))
	data.presets[preset].slots[str(slot)] = str(uid)
	p_ss[str(slot)] = {"choices": o.choices.duplicate(true), "active_instinct": str(o.active_instinct)}
	message = "已将%s装入%s · %s" % [Registry.name_of(int(o.part)), data.presets[preset].name, SLOTS[slot]]
	save()
	return true

func equip_to_slot(uid: int, target_slot: int, preset := -1) -> bool:
	if preset < 0:
		preset = int(data.active_preset)
	var o := organ(uid)
	if o.is_empty():
		return false
	var base_slot: int = Registry.slot_of(int(o.part))
	var dual_arm_ok := (target_slot == 4 and base_slot == 0 and equipped_part(preset, 2) == 32)
	if target_slot != base_slot and not dual_arm_ok:
		message = "该器官不能装入此槽位"
		return false
	var p_ss := _preset_slot_settings(preset)
	for s in 6:
		if slot_uid(preset, s) == uid and s != target_slot:
			data.presets[preset].slots[str(s)] = ""
			p_ss.erase(str(s))
	data.presets[preset].slots[str(target_slot)] = str(uid)
	p_ss[str(target_slot)] = {"choices": o.choices.duplicate(true), "active_instinct": str(o.active_instinct)}
	message = "已将%s装入%s · %s" % [Registry.name_of(int(o.part)), data.presets[preset].name, SLOTS[target_slot]]
	save()
	return true

func unequip(slot: int, preset := -1):
	if preset < 0:
		preset = int(data.active_preset)
	var old_part := equipped_part(preset, slot)
	data.presets[preset].slots[str(slot)] = ""
	_preset_slot_settings(preset).erase(str(slot))
	# 拆掉 32 异端裂变脊柱时自动将背槽第二主臂卸回仓库（仅改工作身体）
	if slot == 2 and old_part == 32:
		var back_part := equipped_part(preset, 4)
		if back_part >= 0 and Registry.slot_of(back_part) == 0:
			data.presets[preset].slots["4"] = ""
			_preset_slot_settings(preset).erase("4")
	save()

func select_preset(n: int):
	data.active_preset = clampi(n, 0, 1)
	save()

# ---------- 蜕变 ----------

func tier_cap() -> int:
	if int(data.get("spire_wins", 0)) > 0:
		return 10
	if int(data.get("furnace_wins", 0)) > 0:
		return 8
	if int(data.bell_wins) > 0:
		return 5
	return 3 if int(data.boss_wins) > 0 else 0

func culture_slots() -> int:
	return 2 if int(data.bell_wins) > 0 else 1

func set_dive_zone(zone: String) -> bool:
	if zone == "bell" and not bool(data.bell_unlocked):
		message = "首次通过泄压肉渠首领后开放骨钟工坊"
		return false
	if zone == "furnace" and not bool(data.get("furnace_unlocked", false)):
		message = "首次通过骨钟工坊首领后开放炼血熔炉"
		return false
	if zone == "spire" and not bool(data.get("spire_unlocked", false)):
		message = "首次通过炼血熔炉首领后开放灵视菌塔"
		return false
	if zone == "chamber" and not bool(data.get("chamber_unlocked", false)):
		message = "首次通过灵视菌塔首领后开放造物主心室"
		return false
	if zone == "endless" and not bool(data.get("endless_unlocked", false)):
		message = "首次通关造物主心室后开放无尽深渊"
		return false
	if zone not in ["reef", "bell", "furnace", "spire", "chamber", "endless"]:
		return false
	data.dive_zone = zone
	save()
	return true

# ---------- 无尽深渊追猎契约 ----------

func contract_active() -> bool:
	var c = data.get("hunt_contract", {})
	return typeof(c) == TYPE_DICTIONARY and bool(c.get("active", false)) and not bool(c.get("fulfilled", false))

func sign_hunt_contract(part: int, faction := "bone_court", relic := "") -> bool:
	if not bool(data.get("endless_unlocked", false)):
		message = "通关造物主心室后开放追猎契约"
		return false
	if not Registry.is_enabled(part):
		message = "该器官尚未在当前批次开放契约"
		return false
	# 蓝图与研究件必须先取得首件解锁后才可列入无尽契约（§5.6）
	var src_method := str(Registry.get_def(part).get("source", {}).get("method", ""))
	if src_method == "blueprint" and part not in data.get("unlocked_blueprints", []):
		message = "需先在提纯台合成首件该蓝图，方可签发无尽契约"
		return false
	if src_method == "research" and part not in data.get("claimed_research", []):
		message = "需先完成该章节研究取得首件，方可签发无尽契约"
		return false
	if not FACTION_VARIANTS.has(faction):
		faction = "wild"
	if relic != "" and not RELIC_POWERS.has(relic):
		relic = ""
	if int(data.nutrition) < CONTRACT_COST:
		message = "营养液不足：追猎契约需要 %d" % CONTRACT_COST
		return false
	data.nutrition = int(data.nutrition) - CONTRACT_COST
	var cserial := int(data.get("contract_serial", 0)) + 1
	data["contract_serial"] = cserial
	data["hunt_contract"] = {
		"id": "ct_%d_%d" % [cserial, part],
		"part": part,
		"faction": faction,
		"relic": relic,
		"active": true,
		"fulfilled": false,
	}
	var rp_lbl := (" · " + str(RELIC_POWERS[relic][0])) if relic != "" else ""
	message = "已签发追猎契约：%s · %s%s（消耗 %d 营养液）" % [Registry.name_of(part), str(FACTION_VARIANTS[faction][0]), rp_lbl, CONTRACT_COST]
	save()
	return true

func clear_hunt_contract():
	data["hunt_contract"] = {}
	message = "已取消当前追猎契约"
	save()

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

func apply_branch(uid: int, branch: String, tier := 3):
	var o := organ(uid)
	if o.is_empty():
		return
	var key := str(tier)
	var options: Array = branch_options(int(o.part), tier)
	if options.is_empty():
		return
	var chosen := ""
	for opt in options:
		if str(opt[0]) == branch:
			chosen = branch
			break
	if chosen == "":
		chosen = str(o.choices.get(key, options[0][0]))
	o.choices[key] = chosen
	var preset_idx := int(data.active_preset)
	var p_ss := _preset_slot_settings(preset_idx)
	for s in 6:
		if slot_uid(preset_idx, s) == uid:
			var sk := str(s)
			if not p_ss.has(sk) or not (p_ss[sk] is Dictionary):
				p_ss[sk] = {"choices": o.choices.duplicate(true), "active_instinct": str(o.active_instinct)}
			else:
				p_ss[sk]["choices"][key] = chosen

func choose_branch(uid: int, branch: String, tier := 3) -> bool:
	var o := organ(uid)
	if o.is_empty() or branch_options(int(o.part), tier).is_empty():
		return false
	var slot: int = Registry.slot_of(int(o.part))
	if int(data.sockets[slot]) < tier:
		message = "该接驳位尚未达到 +%d" % tier
		return false
	apply_branch(uid, branch, tier)
	save()
	return true

func upgrade_cost(slot: int) -> int:
	var t := int(data.sockets[slot])
	return COSTS[t] if t < COSTS.size() else -1

func upgrade(slot: int) -> bool:
	var t := int(data.sockets[slot])
	if t >= tier_cap():
		message = "当前最多升至 +%d（%s）" % [tier_cap(), "骨钟工坊首胜后开放 +5" if tier_cap() == 3 else "炼血熔炉首胜后开放 +8"]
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
	message = "已取消追猎" if int(data.hunt) < 0 else "已标记追猎：" + Registry.name_of(part)
	save()

func clone_cost() -> int:
	return 0 if not bool(data.clone_free_used) else CLONE_COST

func clone(part: int) -> bool:
	if not Registry.is_enabled(part):
		message = "该器官尚未开放克隆"
		return false
	var need: int = Registry.clone_need(part)
	if need <= 0:
		message = "该器官通过研究或蓝图复造"
		return false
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
	message = "定向克隆完成：" + Registry.name_of(part) + ("（首次补缺免费）" if cost == 0 else "（消耗营养液 %d）" % cost)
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
	message = Registry.name_of(int(organ(uid).part)) + " 已放入活性槽，原件永久安全入库"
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
		var preset_idx := int(data.active_preset)
		var p_ss := _preset_slot_settings(preset_idx)
		for s in 6:
			if slot_uid(preset_idx, s) == int(o.uid):
				var sk := str(s)
				if not p_ss.has(sk) or not (p_ss[sk] is Dictionary):
					p_ss[sk] = {"choices": o.choices.duplicate(true), "active_instinct": instinct}
				else:
					p_ss[sk]["active_instinct"] = instinct
		message = "固化普通「%s」，写入%s物种档案" % [INSTINCTS[instinct][0], Registry.name_of(int(o.part))]
	else:
		message = "已取回活性槽器官，未固化生长消散"
	data.growth = {}
	save()
	return true

func species_instincts(part: int) -> Array:
	return data.species_instincts.get(Registry.key_of(part), [])

func set_instinct(uid: int, instinct: String) -> bool:
	var o := organ(uid)
	if o.is_empty():
		return false
	if instinct != "" and instinct not in species_instincts(int(o.part)):
		message = "该物种尚未登记此本能"
		return false
	o.active_instinct = instinct
	var preset_idx := int(data.active_preset)
	var p_ss := _preset_slot_settings(preset_idx)
	for s in 6:
		if slot_uid(preset_idx, s) == uid:
			var sk := str(s)
			if not p_ss.has(sk) or not (p_ss[sk] is Dictionary):
				p_ss[sk] = {"choices": o.choices.duplicate(true), "active_instinct": instinct}
			else:
				p_ss[sk]["active_instinct"] = instinct
	save()
	return true

# ---------- 实验部件培养与个体外观生成 ----------

func culture_cost() -> int:
	return 0 if not bool(data.culture_tutorial_used) else CULTURE_COST

func active_cultures() -> Array:
	var out := []
	for c in data.cultures:
		if str(c.get("status", "")) == "incubating":
			out.append(c)
	return out

func active_culture() -> Dictionary:
	var list := active_cultures()
	return list[0] if not list.is_empty() else {}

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
	if active_cultures().size() >= culture_slots():
		message = "培养舱已满（%d / %d），等待当前胚胎成熟" % [active_cultures().size(), culture_slots()]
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

func advance_culture(event_id: String, delta: int, umbilical_hit := false, umb_tags := {}, umb_threshold: int = 3) -> Dictionary:
	var list := active_cultures()
	if list.is_empty():
		return {}
	if event_id != "" and event_id in data.culture_events:
		return {"duplicate": true, "project": list[0]}
	if event_id != "":
		data.culture_events.append(event_id)
	var matured := false
	var uid := -1
	var msgs := []
	for proj in list:
		var add := maxi(0, delta)
		var u_key := str(proj.get("umbilical", ""))
		var hit_u := umbilical_hit if umb_tags.is_empty() else (u_key != "" and umb_tags.has(u_key))
		if hit_u and u_key != "":
			add += 5
			proj["umbilical_hits"] = int(proj.get("umbilical_hits", 0)) + 1
			if int(proj.umbilical_hits) >= maxi(1, umb_threshold):
				proj.appearance["umbilical"] = u_key
		proj["progress"] = mini(int(proj.target), int(proj.progress) + add)
		if int(proj.progress) >= int(proj.target):
			matured = true
			if str(proj.grade) == "aberrant":
				proj["status"] = "awaiting_choice"
				msgs.append("异常胚胎成熟：%s，请在培养台确认稳定版或异常版" % OrganGen.recipe(str(proj.recipe_id)).name)
			else:
				proj["status"] = "done"
				uid = _commit_culture_organ(proj, false)
				msgs.append("培养成熟并入库：%s #%03d（%s）" % [OrganGen.recipe(str(proj.recipe_id)).name, uid, OrganGen.GRADE_NAMES.get(str(proj.grade), "")])
	if not msgs.is_empty():
		message = "  ·  ".join(msgs)
	save()
	return {"duplicate": false, "matured": matured, "organ_uid": uid, "project": list[0]}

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
