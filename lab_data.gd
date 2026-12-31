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
const BOSS_VARIANTS := ["abyssal_whale", "iron_lung", "janus_split", "thousand_eye", "rogue_sculptor", "black_lotus"]
const BOSS_ZONES := ["reef", "bell", "furnace", "spire", "chamber", "endless"]
const MAIN_BOSS_ZONES := ["reef", "bell", "furnace", "spire", "chamber"]
const RARITY_NAME := {"white": "素白", "green": "翠锈绿", "blue": "精工蓝", "purple": "畸变紫", "gold": "熔金圣骸", "crimson": "绯红禁忌"}
const WEAPON_QUALITY_COLOR := {"white": "c8c4bc", "green": "6fd68a", "blue": "5cc8ff", "purple": "c47aff", "gold": "ffbe42", "crimson": "ff3b5c"}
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
const MountCatalog = preload("res://arm_mount_catalog.gd")
const ArmWeapons = preload("res://arm_weapons.gd")
const WeaponEvolution = ArmWeapons.Evolution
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
const RARE_INSTINCTS := {
	"glutton": ["贪食", "每累计击杀 3 名敌人发射 24 伤追踪骨炮，并令躯干/寄生槽 −1.0s CD"],
	"timid": ["胆怯", "每波一次：血量 ≤35% 时获得 +1 蜕壳并延迟全体敌方读条 1.2s"],
	"guardian": ["护主", "每波一次：硬挡致命一击保留 1 点生命并清空护膜，该槽本波停摆"],
	"pyromaniac": ["嗜燃", "每次锅炉引爆事件自身 −0.8s CD，自损 1% 当前生命（每波限 6 次）"],
}
const LINK_KINDS := {
	"haste": ["蒸汽加速管", "源槽自然出手向目标槽发送 −1.5s 冷却脉冲"],
	"ignite": ["血燃催化管", "源槽自然出手向目标槽发送 −1.0s 并附带 1 层灼烧"],
	"overclock": ["齿轮超频管", "源槽自然出手向目标槽发送 −1.0s 并附带 1 层流血"],
}
const MUTAGEN_COST := 1
const MUTAGEN_NUTRIENT := 8
const OFFLINE_SEC_PER_POINT := 180
const OFFLINE_MAX_BONUS := 60
const SALVAGE_YIELD := {"white": 2, "blue": 4, "purple": 6}
const CRAFTED_ORIGINS := ["clone", "culture", "chaos", "purify"]
const ZONE_CATALYSTS := {
	"reef": ["blood_crystal", "rot_gland"],
	"bell": ["ember_slag"],
	"furnace": ["blood_crystal", "ember_slag"],
	"spire": ["frost_core", "rot_gland"],
	"chamber": ["ichor_gold"],
}
const RESEARCH_RULES := [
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

static func is_rare_instinct(key: String) -> bool:
	return RARE_INSTINCTS.has(key)

static func instinct_info(key: String) -> Array:
	if INSTINCTS.has(key):
		return INSTINCTS[key]
	if RARE_INSTINCTS.has(key):
		return RARE_INSTINCTS[key]
	return ["原生", ""]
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
var save_error := ""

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
		"last_boss_variant": "", "boss_pool_history": {}, "endless_boss_bag": [],
		"boss_blind_mode": {"main": false, "endless": false},
		"hunt_contract": {}, "contract_serial": 0,
		"dive_zone": "reef",
		"dive_pressure": 1,
		"skeleton": "humanoid",
		"stance": "default",
		"links": {},
		"auto_policy": {"reserve_nutrient": false, "keep_burn_for_boiler": false, "boost_slot": -1},
		"unlocked_skeletons": ["humanoid"], "frame_unlock_checked": true,
		"registered_organs": {},
		"ever_owned_parts": {},
		"catalysts": {},
		"unlocked_blueprints": [],
		"claimed_research": [],
		"pending_reroll": {},
		"rift_misses": 0,
		"catalyst_frac": 0.0,
		"tide_bounty": {}, "carrier_choice": "auto",
		"unlocked_pressures": {"reef": 1, "bell": 0, "furnace": 0, "spire": 0, "chamber": 0},
		"gallery": [], "work_serial": 0, "active_work_id": "", "active_work_revision": 0, "active_work_dirty": false,
		"next_uid": 1, "nutrition": 0, "organs": [], "samples": {},
		"cultures": [], "culture_history": [], "culture_events": [], "culture_serial": 0, "culture_tutorial_used": false,
		"sockets": [0, 0, 0, 0, 0, 0], "spent": [0, 0, 0, 0, 0, 0],
		"presets": presets, "active_preset": 0, "hunt": -1,
		"weapon_rack": {}, "weapon_scrap": 0,
		"boss_wins": 0, "boss_fights": 0, "gift_slot": -1, "gift_claimed": false,
		"lab_unlocked": false, "clone_free_used": false,
		"species_instincts": {}, "growth": {}, "dive_active": false,
		"expedition_serial": 0, "settled": [], "report": [], "last_review": {},
		"gene_seeds": {"frame": "", "dermal": "", "gland": ""},
		"unlocked_seeds": [],
		"heart": "heart_embryo",
		"break_pref": "smart",
		"aberration_tier": 0,
		"endings_unlocked": [],
		"last_ending": "",
		"mutagen_enzyme": 0,
		"auto_salvage": {"enabled": false, "max_rarity": "white", "keep_traited": true},
		"last_save_unix": 0,
		"last_offline_report": "",
	}

func record_ending(ending_id: String, commit: bool = true) -> bool:
	if not ENDINGS.has(ending_id):
		return false
	var tx := _begin_tx() if commit else {}
	var list: Array = data.get("endings_unlocked", [])
	if typeof(list) != TYPE_ARRAY:
		list = []
	else:
		list = list.duplicate()
	if ending_id not in list:
		list.append(ending_id)
	data["endings_unlocked"] = list
	data["last_ending"] = ending_id
	var edef: Dictionary = ENDINGS[ending_id]
	var msg := "终局已收录：%s · %s" % [str(edef.title).replace(" ", ""), str(edef.short)]
	if commit:
		return _finish_tx(tx, msg)
	message = msg
	return true

func unlocked_endings() -> Array:
	var list = data.get("endings_unlocked", [])
	return list if list is Array else []

const ABERRATION_NAMES := ["0阶常态", "1阶微异", "2阶侵蚀", "3阶终极"]

func aberration_tier() -> int:
	return clampi(int(data.get("aberration_tier", 0)), 0, 3)

func set_aberration_tier(tier: int) -> bool:
	var t := clampi(tier, 0, 3)
	var tx := _begin_tx()
	data["aberration_tier"] = t
	return _finish_tx(tx, "禁忌改造深度：" + ABERRATION_NAMES[t])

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

# 旧档与六席收藏中的通用分支沿用左右位置，界面和实际结算使用同一结果。
static func resolved_branch8(options:Array, saved:String)->String:
	if options.is_empty():return ""
	if saved=="ult_siphon" and options.size()>1:return str(options[1][0])
	for opt in options:
		if saved==str(opt[0]):return saved
	return str(options[0][0])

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
		if not Registry.has_id(part):
			return []
		var d8: Dictionary = Registry.get_def(part)
		var b8 = d8.get("branch8", [])
		if b8 is Array and not b8.is_empty():
			return b8
		return DEFAULT_BRANCH8
	return []

func current_skeleton() -> String:
	var sk := str(data.get("skeleton", "humanoid"))
	return sk if sk in Registry.SKELETONS and skeleton_unlocked(sk) else "humanoid"

const LEGACY_GENES = {
	1: ["0"], 59: ["1"], 9: ["2"], 3: ["3"],
	22: ["bell_0", "b0"], 11: ["bell_1", "b1"], 24: ["bell_2", "b2"], 4: ["bell_3", "b3"],
	53: ["furnace_0"], 10: ["furnace_1"], 36: ["furnace_2"], 20: ["furnace_3"],
	13: ["spire_0"], 19: ["spire_1"], 67: ["spire_2"], 25: ["spire_3"],
	17: ["chamber_0"], 21: ["chamber_1"], 69: ["chamber_2"], 35: ["chamber_3"],
}

func insect_genes_registered() -> int:
	# 只统计登记，库存中的未登记物不计。旧键和新键共用部件编号。
	var seen := {}
	var genes: Dictionary = data.get("genes", {})
	for pid in LEGACY_GENES:
		if Registry.race_of(pid)!="insect":continue
		for alias in LEGACY_GENES[pid]:
			if genes.get(alias,false):seen[pid]=true
	for oid in data.get("registered_organs", {}):
		var pid := int(oid)
		if data.registered_organs[oid] and Registry.has_id(pid) and Registry.race_of(pid)=="insect":
			seen[pid]=true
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
	if skel == "crawler" and bool(data.get("bell_unlocked",false)) and insect_genes_registered() >= 2:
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
	if LEGACY_GENES.has(part_id):
		var gdict: Dictionary = data.get("genes", {})
		for lk in LEGACY_GENES[part_id]:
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
	var pool: Array = ZONE_CATALYSTS.get(zone, ["blood_crystal"])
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
	# 三章开放时，按整轮错开回响，避免每章永远抽中同一种。
	var offset := absi(serial) / 3 if open_zones.size() == 3 else 0
	var ec := str(echoes[(absi(serial) + offset) % echoes.size()])
	data["tide_bounty"] = {"zone": z, "echo": ec, "accepted": false, "serial": serial}
	return data["tide_bounty"]

func accept_tide_bounty(enable: bool = true) -> bool:
	var tx := _begin_tx()
	var tb := ensure_tide_bounty()
	if tb.is_empty():
		return false
	tb["accepted"] = enable
	data["tide_bounty"] = tb
	return _finish_tx(tx)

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
	var tx := _begin_tx()
	data["dive_pressure"] = p
	var names := ["", "常压 Ⅰ", "加压 Ⅱ", "超压 Ⅲ", "禁忌深度 Ⅳ"]
	return _finish_tx(tx, "已切换压强：" + names[clampi(p, 1, 4)])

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
	var tx := _begin_tx()
	var rem := 2
	for cid in allowed:
		var take := mini(rem, catalyst_count(str(cid)))
		if take > 0:
			data.catalysts[str(cid)] = catalyst_count(str(cid)) - take
			rem -= take
		if rem <= 0:
			break
	var uid := add_organ(part_id, "white", "", "research")
	if not _finish_tx(tx, "研究复造完成：" + Registry.name_of(part_id)):
		return -1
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
		return {"ok": false, "reason": "未知固定蓝图", "missing_req": -1, "missing_catalyst": ""}
	if not Registry.is_enabled(part_id):
		return {"ok": false, "reason": "该蓝图将在后续批次开放", "missing_req": -1, "missing_catalyst": ""}
	var bp: Dictionary = Registry.BLUEPRINTS[part_id]
	if not chapter_cleared(str(bp.chapter)):
		return {"ok": false, "reason": "需先通关对应章节常压", "missing_req": -1, "missing_catalyst": ""}
	for req_id in bp.requires_ids:
		if not is_organ_registered(int(req_id)):
			return {"ok": false, "reason": "缺少行为登记：" + Registry.name_of(int(req_id)), "missing_req": int(req_id), "missing_catalyst": ""}
	for cid in bp.catalysts:
		var need := int(bp.catalysts[cid])
		if catalyst_count(str(cid)) < need:
			var cname := str(Registry.CATALYSTS.get(str(cid), {}).get("name", cid))
			return {"ok": false, "reason": "触媒不足：%s %d/%d" % [cname, catalyst_count(str(cid)), need], "missing_req": -1, "missing_catalyst": str(cid)}
	return {"ok": true, "reason": "", "missing_req": -1, "missing_catalyst": ""}

func craft_blueprint(part_id: int) -> int:
	var check := can_craft_blueprint(part_id)
	if not bool(check.ok):
		message = str(check.reason)
		return -1
	var tx := _begin_tx()
	var bp: Dictionary = Registry.BLUEPRINTS[part_id]
	for cid in bp.catalysts:
		data.catalysts[str(cid)] = catalyst_count(str(cid)) - int(bp.catalysts[cid])
	if not data.has("unlocked_blueprints") or not (data.unlocked_blueprints is Array):
		data["unlocked_blueprints"] = []
	if part_id not in data.unlocked_blueprints:
		data.unlocked_blueprints.append(part_id)
	var uid := add_organ(part_id, "white", "", "blueprint")
	register_organ_gene(part_id)
	if not _finish_tx(tx, "蓝图合成完成：" + Registry.name_of(part_id)):
		return -1
	return uid

func check_research_rewards(commit: bool = true) -> Array:
	if not data.has("claimed_research") or not (data.claimed_research is Array):
		data["claimed_research"] = []
	var eligible := []
	for r in RESEARCH_RULES:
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
			eligible.append(pid)
	if eligible.is_empty():
		return []
	var tx := _begin_tx() if commit else {}
	for pid in eligible:
		data.claimed_research.append(pid)
		add_organ(pid, "white", "", "research")
		register_organ_gene(pid)
	if commit and not _finish_tx(tx):
		return []
	return eligible

func set_organ_lock(uid: int, locked: bool) -> bool:
	var o := organ(uid)
	if o.is_empty():return false
	var previous := bool(o.get("locked", false))
	o["locked"] = locked
	if not save():
		o["locked"] = previous
		return false
	return true

# 按基础器官编号保留最后一件。手动解锁只解除手动锁，不解除引用与保底。
func organ_counts() -> Dictionary:
	var counts := {}
	for o in data.organs:
		var pid := int(o.part)
		counts[pid] = int(counts.get(pid, 0)) + 1
	return counts

func is_organ_protected(uid: int, counts: Dictionary = {}) -> bool:
	var o := organ(uid)
	if o.is_empty():
		return true
	if counts.is_empty():counts = organ_counts()
	if int(counts.get(int(o.part), 0)) <= 1:return true
	if int(data.get("pending_reroll", {}).get("uid", -1)) == uid:return true
	for project in data.cultures:
		if str(project.get("status", "")) != "done" and int(project.get("organ_uid", -1)) == uid:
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
	if not organ_rare_instincts(o).is_empty():
		return true
	return false

# 单件检查无法拦住一次勾选同种的全部库存。提纯产出的同种新件计入余量。
func _keeps_last_copy(objs: Array, result_part: int) -> bool:
	var counts := organ_counts()
	counts[result_part] = int(counts.get(result_part, 0)) + 1
	for o in objs:
		var pid := int(o.part)
		counts[pid] -= 1
		if counts[pid] < 1:
			message = "至少保留一件" + Registry.name_of(pid)
			return false
	return true

# ② 活性改造台：锁池洗练（骨钟首胜开，1 触媒 + 4 营养，新旧二选一）
func start_trait_reroll(uid: int, catalyst_id: String, seed_override := -1) -> Dictionary:
	if not data.get("pending_reroll", {}).is_empty():
		message = "请先确认上一次洗练结果"
		return {}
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
	var tx := _begin_tx()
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
	if not _finish_tx(tx, "洗练候选：%s → %s（请选择保留或替换）" % [old_t, new_t]):
		return {}
	return data["pending_reroll"]

func resolve_trait_reroll(accept_new: bool) -> bool:
	var pr = data.get("pending_reroll", {})
	if not (pr is Dictionary) or pr.is_empty():
		return false
	var tx := _begin_tx()
	var o := organ(int(pr.uid))
	if not o.is_empty() and accept_new:
		o["innate_trait"] = str(pr.new_trait)
	data["pending_reroll"] = {}
	return _finish_tx(tx, "已应用新词缀" if accept_new else "已保留原词缀")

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
	var tx := _begin_tx()
	data.catalysts[catalyst_id] = catalyst_count(catalyst_id) - 3
	data.nutrition = int(data.nutrition) - 6
	o["faction_variant"] = new_fv
	return _finish_tx(tx, "转系改造完成：%s · %s" % [Registry.name_of(pid), str(FACTION_VARIANTS[new_fv][0])])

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
	if not _keeps_last_copy(objs, int(base_o.part)):return -1
	var next_rar := "blue" if base_rar == "white" else "purple"
	var inherited_trait := ""
	for o in objs:
		if str(o.get("innate_trait", "")) != "":
			inherited_trait = str(o.innate_trait)
			break
	if inherited_trait == "":
		inherited_trait = roll_trait(int(base_o.uid) + int(data.next_uid))
	var tx := _begin_tx()
	data.catalysts[catalyst_id] = catalyst_count(catalyst_id) - 2
	for ui in seen_u.keys():
		for k in range(data.organs.size() - 1, -1, -1):
			if int(data.organs[k].uid) == int(ui):
				data.organs.remove_at(k)
				break
	var new_uid := add_organ(int(base_o.part), next_rar, inherited_trait, "purify", str(base_o.get("faction_variant", "wild")))
	if not _finish_tx(tx, "基因提纯成功：%s 升至 %s" % [Registry.name_of(int(base_o.part)), str(RARITY_NAME[next_rar])]):
		return -1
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
	if Registry.trigger_of(int(objs[0].part)) == "progress":
		message = "进度型器官没有战斗触发点，请更换主原体"
		return -1
	# 从副原体提取有效跨系副机制池（严禁复制胚胎/契约/改槽/掉落规则）
	var pool := []
	for idx in range(1, objs.size()):
		var rc := Registry.race_of(int(objs[idx].part))
		var mk := str(Registry.CHAOS_BY_RACE.get(rc, ""))
		if mk != "" and mk not in pool:
			pool.append(mk)
	if pool.is_empty():
		message = "副原体无可用混沌机制池，未消耗材料"
		return -1
	var tx := _begin_tx()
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
	if not _finish_tx(tx, "混沌缝合完成：%s（获得 %d 条混沌机制）" % [Registry.name_of(int(base_o.part)), chosen_mechs.size()]):
		return -1
	return new_uid

func switch_skeleton(skel: String, _force := false) -> bool:
	if skel not in Registry.SKELETONS:
		return false
	if not skeleton_unlocked(skel):
		message = "菌塔首次夺取遗物后开放悬浮" if skel=="hover" else "登记两种虫族部位可试穿，首通肉渠后可保存"
		return false
	var previous:=current_skeleton()
	data["skeleton"] = skel
	_mark_active_work_dirty()
	if not save():
		data.skeleton=previous
		return false
	message = "已切换体架：" + str(Registry.SKELETON_NAMES.get(skel, skel)) + "（保留全部配装与配置）"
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
	var tx := _begin_tx()
	data["break_pref"] = pref
	return _finish_tx(tx)

static func _is_valid_boss_history_entry(val: String, zone_hint: String = "") -> bool:
	if val in BOSS_VARIANTS:
		return true
	if val.begins_with("native:"):
		var nz := val.substr(7)
		return nz in MAIN_BOSS_ZONES and (zone_hint == "" or zone_hint == nz)
	return false

# 菜单和游戏共用同一套校验。v1 允许旧版没有预设的培养档。
static func _valid_snapshot(parsed) -> bool:
	if not parsed is Dictionary or not parsed.get("organs") is Array:return false
	var ver := int(parsed.get("version", 0))
	if ver not in [1, 2]:return false
	if ver == 2 or parsed.has("presets"):
		var presets = parsed.get("presets")
		if not presets is Array or presets.size() != 2:return false
		for preset in presets:
			if not preset is Dictionary or not preset.get("slots") is Dictionary:return false
	for o in parsed.organs:
		if not o is Dictionary or not o.has("uid") or not o.has("part"):return false
	for key in ["sockets", "spent", "settled", "cultures", "gallery", "endless_boss_bag"]:
		if parsed.has(key) and not parsed[key] is Array:return false
	for key in ["sockets", "spent"]:
		if parsed.has(key) and parsed[key].size() != 6:return false
	for project in parsed.get("cultures", []):
		if not project is Dictionary:return false
	for key in ["reef", "samples", "genes", "pending_reroll", "boss_pool_history", "boss_blind_mode"]:
		if parsed.has(key) and not parsed[key] is Dictionary:return false
	return true

static func read_snapshot(file_path: String) -> Dictionary:
	for suffix in ["", ".prev", ".tmp"]:
		var candidate: String = file_path + suffix
		if not FileAccess.file_exists(candidate):continue
		var raw := FileAccess.get_file_as_string(candidate)
		var json := JSON.new()
		if json.parse(raw) == OK and _valid_snapshot(json.data):
			return {"suffix":suffix, "raw":raw, "data":json.data}
	return {}

func load_save():
	data = fresh()
	save_error = ""
	if not persistent:return
	var snapshot := read_snapshot(path)
	if snapshot.is_empty():
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".prev"):
			save_error = "存档损坏，已保留原文件，请检查备份"
		return
	var raw_text: String = snapshot.raw
	var parsed: Dictionary = snapshot.data
	if snapshot.suffix != "":
		message = "主存档不可用，已读取恢复副本"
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
	base.weapon_scrap = maxi(0, int(base.weapon_scrap)) if typeof(base.weapon_scrap) in [TYPE_INT, TYPE_FLOAT] else 0
	var rack := {}
	if base.weapon_rack is Dictionary:
		for id in ArmWeapons.LIST:
			var row = base.weapon_rack.get(id)
			if not row is Dictionary:continue
			var grade := str(row.get("quality", "white"))
			var valid_grade := grade if grade in ArmWeapons.QUALITIES else "white"
			var lv = row.get("level", 0)
			var cap := ArmWeapons.quality_cap(valid_grade)
			rack[id] = {"quality": valid_grade,
				"level": clampi(int(lv), 0, cap) if typeof(lv) in [TYPE_INT, TYPE_FLOAT] else 0}
			rack[id]["picks"] = WeaponEvolution.valid_picks(id, rack[id].level, row.get("picks", {}))
			var g_raw = row.get("grafts", [])
			var g_clean: Array = []
			var g_max := ArmWeapons.graft_slots(valid_grade)
			if g_raw is Array:
				for gid in g_raw:
					var s := str(gid)
					if s in ArmWeapons.GRAFT_IDS and g_clean.size() < g_max:
						g_clean.append(s)
			if not g_clean.is_empty():
				rack[id]["grafts"] = g_clean
	base.weapon_rack = rack
	# JSON 读回的数字是浮点，统一还原成整数。
	for key in ["next_uid", "work_serial", "active_work_revision", "nutrition", "active_preset", "hunt", "boss_wins", "boss_fights", "bell_wins", "furnace_wins", "spire_wins", "chamber_wins", "endless_wins", "endless_best", "gift_slot", "expedition_serial", "culture_serial", "mutagen_enzyme", "last_save_unix"]:
		base[key] = int(base[key])
	base["active_work_id"] = str(base.get("active_work_id", ""))
	base["active_work_dirty"] = bool(base.get("active_work_dirty", false))
	var lbv := str(base.get("last_boss_variant", ""))
	base["last_boss_variant"] = lbv if _is_valid_boss_history_entry(lbv) else ""
	var clean_bag: Array = []
	var raw_bag = base.get("endless_boss_bag", [])
	if raw_bag is Array:
		for item in raw_bag:
			var bid := str(item)
			if bid in BOSS_VARIANTS and bid not in clean_bag:
				clean_bag.append(bid)
	base["endless_boss_bag"] = clean_bag
	var clean_hist := {}
	var raw_hist = base.get("boss_pool_history", {})
	if raw_hist is Dictionary:
		for zk in raw_hist:
			var z := str(zk)
			if z not in BOSS_ZONES:
				continue
			var hv := str(raw_hist[zk])
			if z == "endless":
				if hv in BOSS_VARIANTS:
					clean_hist[z] = hv
			elif _is_valid_boss_history_entry(hv, z):
				clean_hist[z] = hv
	base["boss_pool_history"] = clean_hist
	var raw_bm = base.get("boss_blind_mode", {})
	base["boss_blind_mode"] = {
		"main": bool(raw_bm.get("main", false)) if raw_bm is Dictionary else false,
		"endless": bool(raw_bm.get("endless", false)) if raw_bm is Dictionary else false,
	}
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
		for key in ["progress", "target", "result_seed", "organ_uid", "umbilical_hits", "recipe_version", "fluid_doses"]:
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
		if not (o.get("rare_instincts") is Array):
			o["rare_instincts"] = []
	if not (base.get("auto_salvage") is Dictionary):
		base["auto_salvage"] = {"enabled": false, "max_rarity": "white", "keep_traited": true}
	else:
		var asv: Dictionary = base["auto_salvage"]
		asv["enabled"] = bool(asv.get("enabled", false))
		var mr: String = str(asv.get("max_rarity", "white"))
		asv["max_rarity"] = mr if mr in ["white", "blue"] else "white"
		asv["keep_traited"] = bool(asv.get("keep_traited", true))
	base["last_offline_report"] = str(base.get("last_offline_report", ""))
	if not (base.get("ever_owned_parts") is Dictionary):
		base["ever_owned_parts"] = {}
	for o in base.organs:
		base["ever_owned_parts"][str(int(o.part))] = true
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
	# 旧版菌塔首领胜利保底掉落遗物。兼容在首胜前已从菌塔精英取得遗物的档。
	if not parsed.has("frame_unlock_checked") and "hover" not in base.unlocked_skeletons:
		var earned:=int(base.spire_wins)>0
		for o in base.organs:
			if str(o.get("relic_power",""))!="" and int(o.part) in [25,55,34,30] and str(o.get("origin","")) in ["drop","boss"]:
				earned=true
		if earned:base.unlocked_skeletons.append("hover")
	data = base
	data.skeleton=current_skeleton()
	# 兼容迁移老档六席作品：补齐 skeleton / stance / links / auto_policy / slot_settings / 元数据 / 原貌快照 / 战绩
	for idx in data.gallery.size():
		var body = data.gallery[idx]
		if body == null or not (body is Dictionary):
			continue
		_normalize_gallery_work(body)
	if not parsed.has("gallery"):
		for index in 2:
			for s in 6:
				if slot_uid(index,s)>=0:
					collect_work(index,index,false)
					break
	if persistent and int(data.get("last_save_unix", 0)) > 0:
		apply_offline_culture_catchup()
	if old_ver < 2 and persistent:
		save()

static func write_verified(dest: String, payload: String) -> bool:
	var f := FileAccess.open(dest, FileAccess.WRITE)
	if f == null:return false
	f.store_string(payload)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	return ok and FileAccess.get_file_as_string(dest) == payload

func _save_failed(reason: String) -> bool:
	save_error = "保存失败 · " + reason
	message = save_error
	return false

func save() -> bool:
	if not persistent:return true
	data["last_save_unix"] = int(Time.get_unix_time_from_system())
	var payload := JSON.stringify(data, "\t")
	if not _valid_snapshot(JSON.parse_string(payload)):
		return _save_failed("数据校验未通过")
	var previous := read_snapshot(path)
	if previous.is_empty() and (FileAccess.file_exists(path) or FileAccess.file_exists(path + ".prev")):
		return _save_failed("原档无法读取，未覆盖")
	# 主档始终只通过同目录重命名发布。写临时文件前先保护唯一可读副本。
	if not previous.is_empty() and previous.suffix != ".prev":
		if not write_verified(path + ".prev", previous.raw):
			return _save_failed("无法写入恢复副本，请检查磁盘空间")
	var temp := path + ".tmp"
	if not write_verified(temp, payload):
		return _save_failed("临时文件写入或回读失败")
	if DirAccess.rename_absolute(temp, path) != OK:
		return _save_failed("无法替换主档，已保留恢复文件")
	save_error = ""
	return true

func _begin_tx() -> Dictionary:
	return data.duplicate(true) if persistent else {}

func _restore_tx(snapshot: Dictionary):
	if not persistent:
		return
	data.clear()
	data.merge(snapshot)

func _finish_tx(snapshot: Dictionary, success_msg: String = "") -> bool:
	if not save():
		_restore_tx(snapshot)
		return false
	if success_msg != "":
		message = success_msg
	return true

func set_auto_policy(key: String, value) -> bool:
	if key not in ["reserve_nutrient", "keep_burn_for_boiler", "boost_slot"]:
		return false
	var tx := _begin_tx()
	if not (data.get("auto_policy") is Dictionary):
		data["auto_policy"] = {"reserve_nutrient": false, "keep_burn_for_boiler": false, "boost_slot": -1}
	data.auto_policy[key] = value
	return _finish_tx(tx)

static func _boss_blind_bucket(zone: String) -> String:
	return "endless" if zone == "endless" else "main"

func boss_blind_enabled(zone: String) -> bool:
	var m = data.get("boss_blind_mode", {})
	if not (m is Dictionary):
		return false
	return bool(m.get(_boss_blind_bucket(zone), false))

func set_boss_blind_mode(zone: String, blind: bool) -> bool:
	var bucket := _boss_blind_bucket(zone)
	var tx := _begin_tx()
	var m: Dictionary = (data.get("boss_blind_mode", {}) as Dictionary).duplicate() if (data.get("boss_blind_mode") is Dictionary) else {"main": false, "endless": false}
	m[bucket] = blind
	data["boss_blind_mode"] = m
	var scope := "无尽深渊" if bucket == "endless" else "常规高压"
	var msg := "%s首领情报：暗牌悬赏（未知首领 · 胜得诱变酶 +1）" % scope if blind else "%s首领情报：明牌探索（开局可见首领与部位）" % scope
	return _finish_tx(tx, msg)

func _preset_slot_settings(preset_idx: int) -> Dictionary:
	var pr = data.presets[preset_idx]
	if not pr.has("slot_settings") or not (pr.slot_settings is Dictionary):
		pr["slot_settings"] = {}
	return pr["slot_settings"]

func _mark_active_work_dirty():
	if str(data.get("active_work_id", "")) != "":
		data["active_work_dirty"] = true

func _today_str() -> String:
	return Time.get_date_string_from_system()

func _default_work_name(slots: Dictionary, snapshot_parts: Array = []) -> String:
	var picks: Array = []
	for s in [0, 1, 2, 3, 4, 5]:
		var part_id := -1
		var ref := str(slots.get(str(s), ""))
		if ref != "":
			var o := organ(int(ref))
			if not o.is_empty():
				part_id = int(o.part)
		if part_id < 0 and s < snapshot_parts.size() and int(snapshot_parts[s]) >= 0:
			part_id = int(snapshot_parts[s])
		if part_id >= 0:
			var sn := Registry.short_of(part_id)
			if sn != "" and sn not in picks:
				picks.append(sn)
		if picks.size() >= 2:
			break
	if picks.is_empty():
		return "素体标本"
	return " · ".join(picks)

func _build_work_snapshot(slots: Dictionary, slot_settings: Dictionary, skel: String, seeds: Dictionary, heart_id: String, ab_tier: int) -> Dictionary:
	var snap_parts := [-1, -1, -1, -1, -1, -1]
	var snap_sockets := []
	for s in 6:
		snap_sockets.append(int(data.sockets[s]) if s < data.sockets.size() else 0)
	var snap_effects := {}
	for s in 6:
		var sk := str(s)
		var ref := str(slots.get(sk, ""))
		if ref == "":
			continue
		var o := organ(int(ref))
		if o.is_empty():
			continue
		snap_parts[s] = int(o.part)
		var ov: Dictionary = slot_settings.get(sk, {}) if slot_settings.get(sk, {}) is Dictionary else {}
		snap_effects[sk] = organ_effects(o, s, ov).duplicate(true)
	return {
		"parts": snap_parts,
		"sockets": snap_sockets,
		"effects": snap_effects,
		"skeleton": skel,
		"gene_seeds": seeds.duplicate(true),
		"heart": heart_id,
		"aberration_tier": clampi(ab_tier, 0, 3),
	}

func _normalize_gallery_work(body: Dictionary):
	if not body.has("slots") or not (body.slots is Dictionary):
		body["slots"] = {"0": "", "1": "", "2": "", "3": "", "4": "", "5": ""}
	if not body.has("skeleton") or str(body.skeleton) not in Registry.SKELETONS or not skeleton_unlocked(str(body.skeleton)):
		body["skeleton"] = "humanoid"
	if not body.has("stance"):
		body["stance"] = "default"
	if not body.has("links") or not (body.links is Dictionary):
		body["links"] = {}
	if not body.has("auto_policy") or not (body.auto_policy is Dictionary):
		body["auto_policy"] = {"reserve_nutrient": false, "keep_burn_for_boiler": false, "boost_slot": -1}
	else:
		body["auto_policy"]["boost_slot"] = int(body["auto_policy"].get("boost_slot", -1))
	if not body.has("gene_seeds") or not (body.gene_seeds is Dictionary):
		body["gene_seeds"] = {"frame": "", "dermal": "", "gland": ""}
	if not body.has("heart") or not HEARTS.has(str(body.heart)):
		body["heart"] = "heart_embryo"
	body["aberration_tier"] = clampi(int(body.get("aberration_tier", 0)), 0, 3)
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
	if str(body.get("work_id", "")) == "":
		data["work_serial"] = int(data.get("work_serial", 0)) + 1
		body["work_id"] = "body_%04d" % int(data["work_serial"])
	body["revision"] = maxi(1, int(body.get("revision", 1)))
	body["locked"] = bool(body.get("locked", false))
	var today := _today_str()
	if str(body.get("created_at", "")) == "":
		body["created_at"] = today
	if str(body.get("updated_at", "")) == "":
		body["updated_at"] = str(body["created_at"])
	if not body.has("snapshot") or not (body.snapshot is Dictionary) or not (body.snapshot.get("parts") is Array):
		body["snapshot"] = _build_work_snapshot(body.slots, body.slot_settings, str(body.skeleton), body.gene_seeds, str(body.heart), int(body.aberration_tier))
	else:
		var sp: Array = body.snapshot.get("parts", [])
		var clean_p := []
		for i in 6:
			clean_p.append(int(sp[i]) if i < sp.size() else -1)
		body.snapshot["parts"] = clean_p
		var ssock: Array = body.snapshot.get("sockets", [])
		var clean_s := []
		for i in 6:
			clean_s.append(int(ssock[i]) if i < ssock.size() else 0)
		body.snapshot["sockets"] = clean_s
		body.snapshot["aberration_tier"] = clampi(int(body.snapshot.get("aberration_tier", body.aberration_tier)), 0, 3)
	if str(body.get("name", "")).strip_edges() == "":
		body["name"] = _default_work_name(body.slots, body.snapshot.get("parts", []))
	if not body.has("milestones") or not (body.milestones is Dictionary):
		body["milestones"] = {"wins": 0, "boss_kills": 0, "deepest_zone": "", "deepest_depth": 0, "first_boss": "", "history": []}
	else:
		var ms: Dictionary = body["milestones"]
		ms["wins"] = int(ms.get("wins", 0))
		ms["boss_kills"] = int(ms.get("boss_kills", 0))
		ms["deepest_zone"] = str(ms.get("deepest_zone", ""))
		ms["deepest_depth"] = int(ms.get("deepest_depth", 0))
		ms["first_boss"] = str(ms.get("first_boss", ""))
		if not (ms.get("history") is Array):
			ms["history"] = []

func _gallery_work(index: int) -> Dictionary:
	if index < 0 or index >= data.gallery.size():
		return {}
	var body = data.gallery[index]
	return body if body is Dictionary else {}

func collect_work(index, source=-1, commit=true) -> bool:
	if index < 0 or index >= 6:
		return false
	if source < 0:
		source = int(data.active_preset)
	var tx := _begin_tx() if commit else {}
	while data.gallery.size() < 6:
		data.gallery.append(null)
	var existing = data.gallery[index]
	if existing is Dictionary and bool(existing.get("locked", false)):
		message = "该席位已锁定，无法覆盖；请先解锁或另选空席"
		return false
	var body = data.presets[source].slots.duplicate(true)
	var p_ss := _preset_slot_settings(source)
	var settings = {}
	var slot_settings = {}
	for s in 6:
		var sk := str(s)
		var ref := str(body.get(sk, ""))
		if ref == "":
			continue
		var o = organ(int(ref))
		if o.is_empty():
			return false
		var sc: Dictionary = p_ss[sk].choices.duplicate(true) if (p_ss.has(sk) and p_ss[sk] is Dictionary and p_ss[sk].has("choices")) else o.choices.duplicate(true)
		var si: String = str(p_ss[sk].active_instinct) if (p_ss.has(sk) and p_ss[sk] is Dictionary and p_ss[sk].has("active_instinct")) else str(o.active_instinct)
		settings[ref] = [sc.duplicate(true), si]
		slot_settings[sk] = {"choices": sc.duplicate(true), "active_instinct": si}
	var skel := current_skeleton()
	var seeds: Dictionary = data.gene_seeds.duplicate(true)
	var heart_id := str(data.get("heart", "heart_embryo"))
	var ab_tier := aberration_tier()
	var snap := _build_work_snapshot(body, slot_settings, skel, seeds, heart_id, ab_tier)
	var weapons := {}
	for s in [0, 1, 4]:
		var id := weapon_at(s, source)
		if id != "":
			weapons[str(s)] = id
			_apply_weapon(snap.effects[str(s)], id, source, s)
	var today := _today_str()
	var work_id := ""
	var rev := 1
	var wname := ""
	var created := today
	var ms := {"wins": 0, "boss_kills": 0, "deepest_zone": "", "deepest_depth": 0, "first_boss": "", "history": []}
	if existing is Dictionary:
		work_id = str(existing.get("work_id", ""))
		rev = int(existing.get("revision", 1)) + 1
		wname = str(existing.get("name", "")).strip_edges()
		created = str(existing.get("created_at", today))
		if existing.get("milestones") is Dictionary:
			ms = existing.milestones.duplicate(true)
	if work_id == "":
		data["work_serial"] = int(data.get("work_serial", 0)) + 1
		work_id = "body_%04d" % int(data["work_serial"])
	if wname == "":
		wname = _default_work_name(body, snap.parts)
	data.gallery[index] = {
		"work_id": work_id,
		"revision": rev,
		"name": wname,
		"locked": false,
		"created_at": created,
		"updated_at": today,
		"slots": body,
		"settings": settings,
		"slot_settings": slot_settings,
		"weapons": weapons,
		"visual_off": _visual_flags(data.presets[source]).duplicate(),
		"skeleton": skel,
		"stance": str(data.get("stance", "default")),
		"links": data.get("links", {}).duplicate(true),
		"auto_policy": data.get("auto_policy", {}).duplicate(true),
		"gene_seeds": seeds,
		"heart": heart_id,
		"aberration_tier": ab_tier,
		"snapshot": snap,
		"milestones": ms,
	}
	data["active_work_id"] = work_id
	data["active_work_revision"] = rev
	data["active_work_dirty"] = false
	if not commit:
		return true
	return _finish_tx(tx)

func organ_display_name(o: Dictionary) -> String:
	if o.is_empty():
		return ""
	var custom := str(o.get("custom_name", ""))
	if custom != "":
		return custom
	return Registry.name_of(int(o.part))

func work_name(index: int) -> String:
	var body := _gallery_work(index)
	if body.is_empty():
		return ""
	var n := str(body.get("name", "")).strip_edges()
	if n != "":
		return n
	var snap_p: Array = body.get("snapshot", {}).get("parts", []) if body.get("snapshot") is Dictionary else []
	return _default_work_name(body.get("slots", {}), snap_p)

func work_label(index):
	var body := _gallery_work(index)
	if body.is_empty():
		return ""
	var slots = body.get("slots", {})
	var snap_p: Array = body.get("snapshot", {}).get("parts", []) if body.get("snapshot") is Dictionary else []
	var labels = []
	for s in [0, 1, 2]:
		var ref = str(slots.get(str(s), ""))
		var o = organ(int(ref)) if ref != "" else {}
		if not o.is_empty():
			if str(o.get("custom_name", "")) != "":
				labels.append(str(o.custom_name))
			else:
				labels.append(Registry.short_of(int(o.part)))
		elif ref != "":
			var orig_p: int = int(snap_p[s]) if s < snap_p.size() else -1
			labels.append((Registry.short_of(orig_p) if orig_p >= 0 else "器官") + "(缺)")
		else:
			labels.append("素体")
	return "0%d  ·  " % (index + 1) + " / ".join(labels)

func _work_slot_candidates(body: Dictionary, slot: int, orig_part: int) -> Array:
	var used_uids := {}
	var gslots: Dictionary = body.get("slots", {})
	for s in 6:
		if s == slot:
			continue
		var r := str(gslots.get(str(s), ""))
		if r != "":
			used_uids[int(r)] = true
	var torso_part := -1
	var t_ref := str(gslots.get("2", ""))
	if t_ref != "" and not organ(int(t_ref)).is_empty():
		torso_part = int(organ(int(t_ref)).part)
	var exact := []
	var same_slot := []
	for o in data.organs:
		var uid := int(o.uid)
		if used_uids.has(uid):
			continue
		var pid := int(o.part)
		var expected := Registry.slot_of(pid)
		var dual_ok := (slot == 4 and expected == 0 and torso_part == 32)
		if expected != slot and not dual_ok:
			continue
		if orig_part >= 0 and pid == orig_part:
			exact.append(uid)
		else:
			same_slot.append(uid)
	exact.append_array(same_slot)
	return exact

func work_missing_slots(index: int) -> Array:
	var body := _gallery_work(index)
	if body.is_empty():
		return []
	var gslots: Dictionary = body.get("slots", {})
	var snap_p: Array = body.get("snapshot", {}).get("parts", []) if body.get("snapshot") is Dictionary else []
	var missing := []
	for s in 6:
		var ref := str(gslots.get(str(s), ""))
		if ref == "":
			continue
		if organ(int(ref)).is_empty():
			var orig_p := int(snap_p[s]) if s < snap_p.size() else -1
			missing.append({
				"slot": s,
				"uid": int(ref),
				"orig_part": orig_p,
				"orig_name": part_name(orig_p) if orig_p >= 0 else (SLOTS[s] + "原件"),
				"candidates": _work_slot_candidates(body, s, orig_p),
			})
	return missing

func work_is_broken(index: int) -> bool:
	return not work_missing_slots(index).is_empty()

func rename_work(index: int, new_name: String) -> bool:
	var body := _gallery_work(index)
	if body.is_empty():
		message = "该席位为空，无法改名"
		return false
	var clean := new_name.strip_edges()
	if clean == "":
		message = "作品名称不能为空"
		return false
	if clean.length() > 14:
		clean = clean.left(14)
	var tx := _begin_tx()
	body["name"] = clean
	body["updated_at"] = _today_str()
	return _finish_tx(tx, "已重命名为「%s」" % clean)

func toggle_work_lock(index: int) -> bool:
	var body := _gallery_work(index)
	if body.is_empty():
		message = "空席位无法锁定"
		return false
	var tx := _begin_tx()
	var next_lock := not bool(body.get("locked", false))
	body["locked"] = next_lock
	return _finish_tx(tx, ("已锁定第 %d 席「%s」" if next_lock else "已解锁第 %d 席「%s」") % [index + 1, work_name(index)])

func move_work(index: int, delta: int) -> int:
	if delta == 0 or index < 0 or index >= 6:
		return -1
	var target := index + delta
	if target < 0 or target >= 6:
		return -1
	while data.gallery.size() < 6:
		data.gallery.append(null)
	if data.gallery[index] == null:
		return -1
	var tmp = data.gallery[target]
	data.gallery[target] = data.gallery[index]
	data.gallery[index] = tmp
	message = "已将「%s」移至第 %d 席" % [work_name(target), target + 1]
	if not save():
		data.gallery[index] = data.gallery[target]
		data.gallery[target] = tmp
		return -1
	return target

func remove_work(index: int) -> bool:
	var body := _gallery_work(index)
	if body.is_empty():
		message = "该席位为空"
		return false
	if bool(body.get("locked", false)):
		message = "该席位已锁定，请先解锁再移出"
		return false
	var removed_name := work_name(index)
	var removed_id := str(body.get("work_id", ""))
	var backup := body
	data.gallery[index] = null
	if removed_id != "" and str(data.get("active_work_id", "")) == removed_id:
		data["active_work_id"] = ""
		data["active_work_revision"] = 0
		data["active_work_dirty"] = false
	if not save():
		data.gallery[index] = backup
		return false
	message = "已移出「%s」（仓库器官与培养进度均保留）" % removed_name
	return true

func repair_work_slot(index: int, slot: int, replacement_uid: int) -> bool:
	var body := _gallery_work(index)
	if body.is_empty() or slot < 0 or slot >= 6:
		message = "无效的修复目标"
		return false
	var sk := str(slot)
	var gslots: Dictionary = body.get("slots", {})
	var ss: Dictionary = body.get("slot_settings", {})
	var old_settings: Dictionary = body.get("settings", {})
	if replacement_uid < 0:
		var tx0 := _begin_tx()
		gslots[sk] = ""
		ss.erase(sk)
		body["revision"] = int(body.get("revision", 1)) + 1
		body["updated_at"] = _today_str()
		return _finish_tx(tx0, "已将%s留空，可继续载入或更换其他件" % SLOTS[slot])
	var o := organ(replacement_uid)
	if o.is_empty():
		message = "所选替代器官不存在"
		return false
	var expected := Registry.slot_of(int(o.part))
	var torso_part := -1
	var t_ref := str(gslots.get("2", ""))
	if t_ref != "" and not organ(int(t_ref)).is_empty():
		torso_part = int(organ(int(t_ref)).part)
	var dual_ok := (slot == 4 and expected == 0 and torso_part == 32)
	if expected != slot and not dual_ok:
		message = "替代器官与%s不匹配" % SLOTS[slot]
		return false
	for s in 6:
		if s != slot and str(gslots.get(str(s), "")) == str(replacement_uid):
			message = "该实物已装在作品的另一槽位"
			return false
	var tx := _begin_tx()
	gslots[sk] = str(replacement_uid)
	ss[sk] = {"choices": o.choices.duplicate(true), "active_instinct": str(o.active_instinct)}
	old_settings[str(replacement_uid)] = [o.choices.duplicate(true), str(o.active_instinct)]
	body["slot_settings"] = ss
	body["settings"] = old_settings
	body["revision"] = int(body.get("revision", 1)) + 1
	body["updated_at"] = _today_str()
	return _finish_tx(tx, "已修复%s：换入「%s」" % [SLOTS[slot], organ_display_name(o)])

func preview_work_repair(index: int) -> Array:
	var missing := work_missing_slots(index)
	var plan := []
	var claimed := {}
	for m in missing:
		var chosen := -1
		for cand in m.candidates:
			if not claimed.has(int(cand)):
				chosen = int(cand)
				claimed[chosen] = true
				break
		plan.append({
			"slot": int(m.slot),
			"orig_name": str(m.orig_name),
			"replacement_uid": chosen,
			"replacement_name": organ_display_name(organ(chosen)) if chosen >= 0 else "留空",
		})
	return plan

func apply_work_repair_plan(index: int, plan: Array) -> bool:
	var body := _gallery_work(index)
	if body.is_empty() or plan.is_empty():
		return false
	var prev_body := body.duplicate(true)
	for step in plan:
		if not repair_work_slot(index, int(step.slot), int(step.replacement_uid)):
			data.gallery[index] = prev_body
			return false
	message = "已完成 %d 处缺件修复" % plan.size()
	return true

func work_diff_from_snapshot(index: int) -> Array:
	var body := _gallery_work(index)
	if body.is_empty() or not (body.get("snapshot") is Dictionary):
		return []
	var snap: Dictionary = body.snapshot
	var snap_p: Array = snap.get("parts", [])
	var snap_s: Array = snap.get("sockets", [])
	var snap_fx: Dictionary = snap.get("effects", {})
	var gslots: Dictionary = body.get("slots", {})
	var diffs := []
	for s in 6:
		var sk := str(s)
		var ref := str(gslots.get(sk, ""))
		var old_p := int(snap_p[s]) if s < snap_p.size() else -1
		var old_tier := int(snap_s[s]) if s < snap_s.size() else 0
		var cur_tier := int(data.sockets[s]) if s < data.sockets.size() else 0
		if ref != "":
			var o := organ(int(ref))
			if o.is_empty():
				diffs.append("%s原件「%s」缺失（待修复）" % [SLOTS[s], part_name(old_p) if old_p >= 0 else "器官"])
				continue
			if old_p >= 0 and int(o.part) != old_p:
				diffs.append("%s已修复替换：%s → %s" % [SLOTS[s], Registry.short_of(old_p), Registry.short_of(int(o.part))])
			if cur_tier != old_tier:
				diffs.append("%s接驳位 +%d → +%d（出战按当前阶级生效）" % [SLOTS[s], old_tier, cur_tier])
			var old_fx: Dictionary = snap_fx.get(sk, {}) if snap_fx.get(sk, {}) is Dictionary else {}
			var wid := str(old_fx.get("weapon", ""))
			if ArmWeapons.LIST.has(wid):
				var current := weapon_info(wid)
				var old_q := str(old_fx.get("weapon_quality", "white"))
				var old_lv := int(old_fx.get("weapon_level", 0))
				if old_q != current.quality or old_lv != current.level:
					diffs.append("%s %s +%d → %s +%d" % [ArmWeapons.LIST[wid][1], RARITY_NAME.get(old_q, old_q), old_lv, RARITY_NAME[current.quality], current.level])
				var original := WeaponEvolution.valid_picks(wid, old_lv, old_fx.get("weapon_picks", {}))
				if original != current.picks:
					var before := WeaponEvolution.names(wid, original)
					var after := WeaponEvolution.names(wid, current.picks)
					diffs.append("%s质变 %s → %s" % [ArmWeapons.LIST[wid][1], "无" if before == "" else before, "无" if after == "" else after])
			if not old_fx.is_empty() and str(old_fx.get("innate", "")) != str(o.get("innate_trait", "")):
				diffs.append("%s先天词缀已洗练变更" % SLOTS[s])
		elif old_p >= 0:
			diffs.append("%s原件「%s」已留空" % [SLOTS[s], Registry.short_of(old_p)])
	var snap_sk := str(snap.get("skeleton", "humanoid"))
	if snap_sk != str(body.get("skeleton", "humanoid")):
		diffs.append("体架：%s → %s" % [Registry.SKELETON_NAMES.get(snap_sk, snap_sk), Registry.SKELETON_NAMES.get(str(body.skeleton), str(body.skeleton))])
	return diffs

func record_work_milestone(work_id: String, zone: String, depth: int, boss_name: String = "", rev: int = 0, commit: bool = false) -> bool:
	if work_id == "":
		return false
	const ZONE_RANK := {"reef": 1, "bell": 2, "furnace": 3, "spire": 4, "chamber": 5, "endless": 6}
	for idx in data.gallery.size():
		var body = data.gallery[idx]
		if not (body is Dictionary) or str(body.get("work_id", "")) != work_id:
			continue
		_normalize_gallery_work(body)
		var ms: Dictionary = body.milestones
		ms["wins"] = int(ms.get("wins", 0)) + 1
		if boss_name != "":
			ms["boss_kills"] = int(ms.get("boss_kills", 0)) + 1
			if str(ms.get("first_boss", "")) == "":
				ms["first_boss"] = boss_name
		var cur_z := str(ms.get("deepest_zone", ""))
		var cur_d := int(ms.get("deepest_depth", 0))
		var new_rank := int(ZONE_RANK.get(zone, 1))
		var old_rank := int(ZONE_RANK.get(cur_z, 0))
		if new_rank > old_rank or (new_rank == old_rank and depth > cur_d):
			ms["deepest_zone"] = zone
			ms["deepest_depth"] = depth
		var hist: Array = ms.get("history", [])
		hist.push_front({
			"zone": zone,
			"depth": depth,
			"boss": boss_name,
			"date": _today_str(),
			"rev": rev if rev > 0 else int(body.get("revision", 1)),
		})
		while hist.size() > 8:
			hist.pop_back()
		ms["history"] = hist
		if commit:
			return save()
		return true
	return false

func wear_work(index):
	var body := _gallery_work(index)
	if body.is_empty():
		return false
	var missing := work_missing_slots(index)
	if not missing.is_empty():
		message = "该作品缺件（%d 槽待修复），请在展馆中修复后再载入" % missing.size()
		return false
	var tx := _begin_tx()
	var gslots = body.get("slots", {})
	var preset_idx := int(data.active_preset)
	data.presets[preset_idx].slots = gslots.duplicate(true)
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
	data.presets[preset_idx]["visual_off"] = _visual_flags(body).duplicate()
	data.presets[preset_idx]["weapons"] = body.weapons.duplicate(true) if body.get("weapons") is Dictionary else {}
	if body.has("skeleton") and str(body.skeleton) in Registry.SKELETONS:
		data["skeleton"] = str(body.skeleton) if skeleton_unlocked(str(body.skeleton)) else "humanoid"
	if body.has("stance"):
		data["stance"] = str(body.stance)
	if body.has("links") and body.links is Dictionary:
		data["links"] = body.links.duplicate(true)
	if body.has("auto_policy") and body.auto_policy is Dictionary:
		data["auto_policy"] = body.auto_policy.duplicate(true)
	if body.has("gene_seeds") and body.gene_seeds is Dictionary:
		data.gene_seeds = {"frame": str(body.gene_seeds.get("frame", "")), "dermal": str(body.gene_seeds.get("dermal", "")), "gland": str(body.gene_seeds.get("gland", ""))}
	if body.has("heart") and HEARTS.has(str(body.heart)):
		data["heart"] = str(body.heart)
	data["aberration_tier"] = clampi(int(body.get("aberration_tier", 0)), 0, 3)
	data["active_work_id"] = str(body.get("work_id", ""))
	data["active_work_revision"] = int(body.get("revision", 1))
	data["active_work_dirty"] = false
	return _finish_tx(tx)

func organ(uid: int) -> Dictionary:
	for o in data.organs:
		if int(o.uid) == uid:
			return o
	return {}

func add_organ(part: int, rarity := "white", trait_id := "", origin := "drop", faction_variant := "wild", relic_power := "", relic_tier := 0) -> int:
	var uid: int = int(data.next_uid)
	data.next_uid = uid + 1
	data.organs.append({"uid": uid, "part": part, "rarity": rarity, "innate_trait": trait_id, "origin": origin, "species_key": Registry.key_of(part), "faction_variant": faction_variant, "relic_power": relic_power, "relic_tier": relic_tier, "active_instinct": "", "rare_instincts": [], "choices": {}, "locked": origin == "drop" and data.organs.is_empty()})
	if not (data.get("ever_owned_parts") is Dictionary):
		data["ever_owned_parts"] = {}
	data["ever_owned_parts"][str(part)] = true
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
	var tx := _begin_tx()
	data["heart"] = heart_id
	_mark_active_work_dirty()
	return _finish_tx(tx, "已灌流心脏：" + str(HEARTS[heart_id].name))

func equip_gene_seed(seed_id: String, slot_key := "") -> bool:
	if seed_id == "":
		if slot_key in ["frame", "dermal", "gland"]:
			var tx0 := _begin_tx()
			data.gene_seeds[slot_key] = ""
			_mark_active_work_dirty()
			return _finish_tx(tx0, "已卸下素体基因种子")
		return false
	if not GENE_SEEDS.has(seed_id) or not seed_unlocked(seed_id):
		message = "尚未解锁该基因种子蓝图"
		return false
	var tx := _begin_tx()
	var sk := str(GENE_SEEDS[seed_id].slot)
	data.gene_seeds[sk] = "" if str(data.gene_seeds.get(sk, "")) == seed_id else seed_id
	_mark_active_work_dirty()
	return _finish_tx(tx, ("已植入基因种子：" + str(GENE_SEEDS[seed_id].name)) if data.gene_seeds[sk] != "" else ("已卸下：" + str(GENE_SEEDS[seed_id].name)))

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
func _visual_flags(body:Dictionary)->Dictionary:
	return body.visual_off if body.get("visual_off") is Dictionary else {}

func mount_info(slot:int)->Dictionary:
	var preset:=int(data.active_preset)
	var part:=equipped_part(preset,slot)
	var rig:=current_skeleton()=="humanoid" and str(data.gene_seeds.get("frame","")) not in ["seed_fetal_coil","seed_chitin_limb"]
	var flags:=_visual_flags(data.presets[preset])
	return MountCatalog.resolve(slot,part,weapon_at(slot),rig,str(flags.get(str(slot),"")))

func toggle_arm_visual(slot:int)->bool:
	var info:=mount_info(slot)
	if not info.get("ready",false):return false
	var body:Dictionary=data.presets[int(data.active_preset)]
	var before:=body.duplicate(true)
	var dirty:=bool(data.get("active_work_dirty",false))
	var flags:=_visual_flags(body)
	if info.visual=="":flags.erase(str(slot))
	else:flags[str(slot)]=info.key
	body.visual_off=flags
	_mark_active_work_dirty()
	if not save():
		data.presets[int(data.active_preset)]=before
		data.active_work_dirty=dirty
		return false
	message="已切换演出，伤害与冷却不变"
	return true

func weapon_at(slot: int, preset := -1) -> String:
	if preset < 0:
		preset = int(data.active_preset)
	var weapons = data.presets[preset].get("weapons", {})
	var id := str(weapons.get(str(slot), "")) if weapons is Dictionary else ""
	var part := equipped_part(preset, slot)
	if slot == 4 and equipped_part(preset, 2) != 32:
		return ""
	return id if part >= 0 and ArmWeapons.valid(id, slot, Registry.slot_of(part)) else ""

# 同型号共享品质和锻造进度。预设只引用型号，六席原貌另存当时的数值。
func weapon_info(id: String) -> Dictionary:
	if not ArmWeapons.LIST.has(id):return {}
	var row: Dictionary = data.weapon_rack.get(id, {})
	var quality := str(row.get("quality", "white"))
	var cap := ArmWeapons.quality_cap(quality)
	var level := clampi(int(row.get("level", 0)), 0, cap)
	var value := ArmWeapons.power(id, quality, level)
	var cost := int(ArmWeapons.COSTS[level]) if level < cap and level < ArmWeapons.COSTS.size() else 0
	var promote_to := ArmWeapons.next_quality(quality)
	var promote_cost := int(ArmWeapons.PROMOTE_COSTS.get(quality, 0)) if promote_to != "" else 0
	var g_slots := ArmWeapons.graft_slots(quality)
	var grafts: Array = row.get("grafts", []).duplicate() if row.get("grafts", []) is Array else []
	return {"quality": quality, "level": level, "cap": cap, "power": value, "cost": cost,
		"promote_to": promote_to, "promote_cost": promote_cost, "graft_slots": g_slots, "grafts": grafts,
		"cd": ArmWeapons.cooldown_cs(id) * 0.01, "evo_scale": WeaponEvolution.scale_from(quality, level),
		"picks": WeaponEvolution.valid_picks(id, level, row.get("picks", {})),
		"next_power": ArmWeapons.power(id, quality, mini(level + 1, cap)), "description": ArmWeapons.description(id, value)}

func _apply_weapon(fx: Dictionary, id: String, preset:int, slot:int):
	var off:=str(_visual_flags(data.presets[preset]).get(str(slot),""))
	if off!="":fx.visual_off=off
	fx["weapon"] = id
	if id == "":return
	var row: Dictionary = data.weapon_rack.get(id, {})
	fx["weapon_quality"] = row.get("quality", "white")
	fx["weapon_level"] = row.get("level", 0)
	var picks := WeaponEvolution.valid_picks(id, fx.weapon_level, row.get("picks", {}))
	if not picks.is_empty():fx["weapon_picks"] = picks
	var grafts = row.get("grafts", [])
	if grafts is Array and not grafts.is_empty():fx["weapon_grafts"] = grafts.duplicate()

# 由房间结算统一保存，避免在写入掉落记录前单独落盘。
func receive_weapon(id: String, quality: String) -> Dictionary:
	var rank := ArmWeapons.QUALITIES.find(quality)
	if rank < 0 or not ArmWeapons.LIST.has(id):return {}
	var old := weapon_info(id)
	var previous := ArmWeapons.QUALITIES.find(old.quality)
	var improved := rank > previous
	var scrap := int(ArmWeapons.SCRAP[mini(previous, rank)])
	if improved:
		var next_row := {"quality": quality, "level": old.level, "picks": old.picks}
		if not old.grafts.is_empty():next_row["grafts"] = old.grafts
		data.weapon_rack[id] = next_row
	data.weapon_scrap += scrap
	return {"improved": improved, "scrap": scrap, "previous": old.quality}

func upgrade_weapon(id: String) -> bool:
	var info := weapon_info(id)
	if info.is_empty():
		message = "无法强化未知武器"
		return false
	if info.cost == 0:
		message = "武器强化已满"
		return false
	if data.weapon_scrap < info.cost:
		message = "锻材不足，还需 %d。重复武器和替换下的旧件会自动折成锻材" % (info.cost - data.weapon_scrap)
		return false
	var old = data.weapon_rack.get(id)
	var next_row := {"quality": info.quality, "level": info.level + 1, "picks": info.picks}
	if not info.grafts.is_empty():next_row["grafts"] = info.grafts
	data.weapon_rack[id] = next_row
	data.weapon_scrap -= info.cost
	if not save():
		if old == null:data.weapon_rack.erase(id)
		else:data.weapon_rack[id] = old
		data.weapon_scrap += info.cost
		return false
	message = "%s +%d · %s" % [ArmWeapons.LIST[id][1], info.level + 1, weapon_info(id).description]
	if info.level + 1 in WeaponEvolution.tiers_for(id):message += " · 可选质变"
	return true

func promote_weapon(id: String) -> bool:
	var info := weapon_info(id)
	if info.is_empty():
		message = "无法升品未知武器"
		return false
	if info.promote_to == "" or info.promote_cost <= 0:
		message = "武器已达最高品质"
		return false
	if data.weapon_scrap < info.promote_cost:
		message = "升品锻材不足，还需 %d" % (info.promote_cost - data.weapon_scrap)
		return false
	var old = data.weapon_rack.get(id)
	var next_row := {"quality": info.promote_to, "level": info.level, "picks": info.picks}
	if not info.grafts.is_empty():next_row["grafts"] = info.grafts
	data.weapon_rack[id] = next_row
	data.weapon_scrap -= info.promote_cost
	if not save():
		if old == null:data.weapon_rack.erase(id)
		else:data.weapon_rack[id] = old
		data.weapon_scrap += info.promote_cost
		return false
	message = "%s 升品至 %s（强化上限 +%d）" % [ArmWeapons.LIST[id][1], RARITY_NAME.get(info.promote_to, info.promote_to), ArmWeapons.quality_cap(info.promote_to)]
	return true

func set_weapon_graft(id: String, slot_idx: int, graft_id: String) -> bool:
	var info := weapon_info(id)
	if info.is_empty() or slot_idx < 0 or slot_idx >= info.graft_slots:
		message = "当前品质未开放该融合槽"
		return false
	if graft_id != "" and graft_id not in ArmWeapons.GRAFT_IDS:
		message = "无效的融合核心"
		return false
	var old = data.weapon_rack.get(id)
	var grafts: Array = info.grafts.duplicate()
	if graft_id == "":
		if slot_idx < grafts.size():grafts.remove_at(slot_idx)
	else:
		while grafts.size() <= slot_idx:grafts.append("")
		grafts[slot_idx] = graft_id
		grafts = grafts.filter(func(g): return g != "")
	var next_row := {"quality": info.quality, "level": info.level, "picks": info.picks}
	if not grafts.is_empty():next_row["grafts"] = grafts
	data.weapon_rack[id] = next_row
	if not save():
		if old == null:data.weapon_rack.erase(id)
		else:data.weapon_rack[id] = old
		return false
	message = "%s 融合槽已更新" % ArmWeapons.LIST[id][1]
	return true

# 同款共享，选中另一项直接替换，再点已选项可以取消。只改当前档。
func choose_weapon_evolution(id: String, tier: int, choice: String) -> bool:
	var spec := WeaponEvolution.option(id, tier, choice)
	if spec.is_empty() or weapon_info(id).level < tier:
		message = "请先将武器强化至相应等级"
		return false
	var row: Dictionary = data.weapon_rack[id]
	var old: Dictionary = row.get("picks", {})
	var picks := old.duplicate()
	var key := str(tier)
	var clear: bool = picks.get(key, "") == choice
	if clear:picks.erase(key)
	else:picks[key] = choice
	row["picks"] = picks
	if not save():
		row["picks"] = old
		return false
	message = "%s +%d · %s%s" % [ArmWeapons.LIST[id][1], tier, "已取消" if clear else "已启用", spec[0]]
	return true

func set_weapon(slot: int, id: String) -> bool:
	var preset := int(data.active_preset)
	if slot not in [0, 1, 4] or (slot == 4 and equipped_part(preset, 2) != 32):
		return false
	var part := equipped_part(preset, slot)
	if part < 0 or not ArmWeapons.valid(id, slot, Registry.slot_of(part)):
		message = "请先在此位置装入手臂"
		return false
	var tx := _begin_tx()
	var body: Dictionary = data.presets[preset]
	if not (body.get("weapons") is Dictionary):
		body.weapons = {}
	body.weapons[str(slot)] = id
	_mark_active_work_dirty()
	return _finish_tx(tx, SLOTS[slot] + ("已卸下武器" if id == "" else "已装上" + str(ArmWeapons.LIST[id][1])))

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
		_apply_weapon(out[slot], weapon_at(slot, preset_idx), preset_idx, slot)
	return out

# 仅供图鉴/验收读取资格。实际解锁、开关与战斗效果由成长系统另行裁决。
static func eligible_mutation_branch(fx:Dictionary)->String:
	if int(fx.get("tier",0))!=15 or fx.get("organ_quality","") not in ["gold","crimson"]:return ""
	var branch:=str(fx.get("branch8",""))
	for option in branch_options(int(fx.get("part",-1)),8):
		if str(option[0])==branch:return branch
	return ""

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
		branch8 = resolved_branch8(b8_opts,str(use_choices.get("8","")))
	return {
		"uid": int(o.get("uid", -1)),
		"organ_quality": str(o.get("rarity","white")),
		"socket_slot": slot,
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
		"sub_action": str(o.get("sub_action", "")) if o.get("sub_action", "") != "" else ",".join(o.get("chaos_mechanisms", [])),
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
			if str(data.get("active_work_id", "")) != "" and not bool(data.get("active_work_dirty", false)):
				record_work_milestone(str(data.active_work_id), "reef", 1, "铆骨司闸官", int(data.get("active_work_revision", 1)), false)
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
	var auto_res := maybe_run_auto_salvage(false)
	if int(auto_res.get("count", 0)) > 0:
		lines.append("自动分解：清理 %d 件冗余标本，营养液 +%d" % [int(auto_res.count), int(auto_res.nutrition)])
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
	var tx := _begin_tx()
	var p_ss := _preset_slot_settings(preset)
	for s in 6:
		if slot_uid(preset, s) == uid and s != slot:
			data.presets[preset].slots[str(s)] = ""
			p_ss.erase(str(s))
	data.presets[preset].slots[str(slot)] = str(uid)
	p_ss[str(slot)] = {"choices": o.choices.duplicate(true), "active_instinct": str(o.active_instinct)}
	_mark_active_work_dirty()
	return _finish_tx(tx, "已将%s装入%s · %s" % [Registry.name_of(int(o.part)), data.presets[preset].name, SLOTS[slot]])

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
	var tx := _begin_tx()
	var p_ss := _preset_slot_settings(preset)
	for s in 6:
		if slot_uid(preset, s) == uid and s != target_slot:
			data.presets[preset].slots[str(s)] = ""
			p_ss.erase(str(s))
	data.presets[preset].slots[str(target_slot)] = str(uid)
	p_ss[str(target_slot)] = {"choices": o.choices.duplicate(true), "active_instinct": str(o.active_instinct)}
	_mark_active_work_dirty()
	return _finish_tx(tx, "已将%s装入%s · %s" % [Registry.name_of(int(o.part)), data.presets[preset].name, SLOTS[target_slot]])

func unequip(slot: int, preset := -1) -> bool:
	if preset < 0:
		preset = int(data.active_preset)
	var tx := _begin_tx()
	var old_part := equipped_part(preset, slot)
	data.presets[preset].slots[str(slot)] = ""
	_preset_slot_settings(preset).erase(str(slot))
	# 拆掉 32 异端裂变脊柱时自动将背槽第二主臂卸回仓库（仅改工作身体）
	if slot == 2 and old_part == 32:
		var back_part := equipped_part(preset, 4)
		if back_part >= 0 and Registry.slot_of(back_part) == 0:
			data.presets[preset].slots["4"] = ""
			_preset_slot_settings(preset).erase("4")
	_mark_active_work_dirty()
	return _finish_tx(tx)

func select_preset(n: int) -> bool:
	var tx := _begin_tx()
	data.active_preset = clampi(n, 0, 1)
	return _finish_tx(tx)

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
	var tx := _begin_tx()
	data.dive_zone = zone
	return _finish_tx(tx)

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
	var tx := _begin_tx()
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
	return _finish_tx(tx, "已签发追猎契约：%s · %s%s（消耗 %d 营养液）" % [Registry.name_of(part), str(FACTION_VARIANTS[faction][0]), rp_lbl, CONTRACT_COST])

func clear_hunt_contract() -> bool:
	var tx := _begin_tx()
	data["hunt_contract"] = {}
	return _finish_tx(tx, "已取消当前追猎契约")

func gift_ready() -> bool:
	return int(data.gift_slot) >= 0 and not bool(data.gift_claimed)

func claim_gift(branch := "") -> bool:
	if not gift_ready():
		message = "没有可领取的免费 +3"
		return false
	var tx := _begin_tx()
	var slot := int(data.gift_slot)
	data.sockets[slot] = maxi(int(data.sockets[slot]), 3)
	data.gift_claimed = true
	var uid := slot_uid(int(data.active_preset), slot)
	if uid < 0:
		uid = slot_uid(1, slot)
	apply_branch(uid, branch)
	return _finish_tx(tx, "%s接驳位免费升至 +3" % SLOTS[slot])

func apply_branch(uid: int, branch: String, tier := 3):
	var o := organ(uid)
	if o.is_empty():
		return
	var key := str(tier)
	var options: Array = branch_options(int(o.part), tier)
	if tier==8 and branch in ["ult_overdrive","ult_siphon"]:
		branch=resolved_branch8(options,branch)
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

func instance_slot(uid: int) -> int:
	var o := organ(uid)
	if o.is_empty():
		return -1
	if slot_uid(-1, 4) == uid and equipped_part(-1, 2) == 32:
		return 4
	return Registry.slot_of(int(o.part))

func choose_branch(uid: int, branch: String, tier := 3) -> bool:
	var o := organ(uid)
	if o.is_empty() or branch_options(int(o.part), tier).is_empty():
		return false
	var slot := instance_slot(uid)
	if int(data.sockets[slot]) < tier:
		message = "该接驳位尚未达到 +%d" % tier
		return false
	var tx := _begin_tx()
	apply_branch(uid, branch, tier)
	return _finish_tx(tx)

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
	var tx := _begin_tx()
	data.nutrition = int(data.nutrition) - cost
	data.sockets[slot] = t + 1
	data.spent[slot] = int(data.spent[slot]) + cost
	return _finish_tx(tx, "%s接驳位升至 +%d，消耗营养液 %d" % [SLOTS[slot], t + 1, cost])

# ---------- 追猎与克隆 ----------

func mark_hunt(part: int) -> bool:
	var tx := _begin_tx()
	data.hunt = -1 if int(data.hunt) == part else part
	return _finish_tx(tx, "已取消追猎" if int(data.hunt) < 0 else "已标记追猎：" + Registry.name_of(part))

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
	var tx := _begin_tx()
	data.samples[str(part)] = samples_of(part) - need
	data.nutrition = int(data.nutrition) - cost
	data.clone_free_used = true
	add_organ(part, "white", "", "clone")
	return _finish_tx(tx, "定向克隆完成：" + Registry.name_of(part) + ("（首次补缺免费）" if cost == 0 else "（消耗营养液 %d）" % cost))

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
	var tx := _begin_tx()
	data.growth = {"uid": uid, "steps": 0}
	return _finish_tx(tx, Registry.name_of(int(organ(uid).part)) + " 已放入活性槽，原件永久安全入库")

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

func organ_rare_instincts(o: Dictionary) -> Array:
	var list = o.get("rare_instincts", [])
	return list if list is Array else []

func rare_candidate_for(o: Dictionary) -> String:
	if o.is_empty():
		return ""
	var owned := organ_rare_instincts(o)
	var keys := RARE_INSTINCTS.keys()
	var start: int = absi(int(o.get("uid", 0))) % keys.size()
	for i in keys.size():
		var k: String = str(keys[(start + i) % keys.size()])
		if k not in owned:
			return k
	return ""

func growth_candidates() -> Array:
	if not growth_active():
		return []
	var steps := int(data.growth.steps)
	var out := []
	if steps >= 1:
		out.append("irritable")
	if steps >= 2:
		out.append("jealous")
	if steps >= 3:
		var o := organ(int(data.growth.uid))
		var rc := rare_candidate_for(o)
		if rc != "":
			out.append(rc)
	return out

func withdraw_growth(instinct := "", commit := true) -> bool:
	if not growth_active():
		return false
	var o := organ(int(data.growth.uid))
	var options := growth_candidates()
	if instinct != "" and instinct not in options:
		message = "该本能尚未长成"
		return false
	var tx := _begin_tx() if commit else {}
	var done_msg := ""
	if instinct != "":
		if is_rare_instinct(instinct):
			var rlist: Array = organ_rare_instincts(o)
			if instinct not in rlist:
				rlist.append(instinct)
			o["rare_instincts"] = rlist
			o["locked"] = true
			o.active_instinct = instinct
			done_msg = "固化稀有个体本能「%s」（仅归属 #%03d，已自动锁定）" % [str(RARE_INSTINCTS[instinct][0]), int(o.uid)]
		else:
			var key := str(o.species_key)
			var list: Array = data.species_instincts.get(key, [])
			if instinct not in list:
				list.append(instinct)
			data.species_instincts[key] = list
			o.active_instinct = instinct
			done_msg = "固化普通「%s」，写入%s物种档案" % [INSTINCTS[instinct][0], Registry.name_of(int(o.part))]
		var preset_idx := int(data.active_preset)
		var p_ss := _preset_slot_settings(preset_idx)
		for s in 6:
			if slot_uid(preset_idx, s) == int(o.uid):
				var sk := str(s)
				if not p_ss.has(sk) or not (p_ss[sk] is Dictionary):
					p_ss[sk] = {"choices": o.choices.duplicate(true), "active_instinct": instinct}
				else:
					p_ss[sk]["active_instinct"] = instinct
	else:
		done_msg = "已取回活性槽器官，未固化生长消散"
	data.growth = {}
	if commit:
		return _finish_tx(tx, done_msg)
	message = done_msg
	return true

func species_instincts(part: int) -> Array:
	return data.species_instincts.get(Registry.key_of(part), [])

func set_instinct(uid: int, instinct: String) -> bool:
	var o := organ(uid)
	if o.is_empty():
		return false
	var allowed := (instinct == "") or (instinct in species_instincts(int(o.part))) or (instinct in organ_rare_instincts(o))
	if not allowed:
		message = "该物种或个体尚未登记此本能"
		return false
	var tx := _begin_tx()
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
	return _finish_tx(tx)

func mutagen_unlocked() -> bool:
	return bool(data.get("spire_unlocked", false)) or int(data.get("furnace_wins", 0)) > 0

func mutate_organ_instinct(uid: int, seed_override := -1) -> String:
	if not mutagen_unlocked():
		message = "灵视菌塔开放或炼血熔炉首胜后解锁诱变研究"
		return ""
	var o := organ(uid)
	if o.is_empty():
		message = "请先选择一件目标器官"
		return ""
	var owned := organ_rare_instincts(o).duplicate()
	var pool: Array = []
	for k in RARE_INSTINCTS.keys():
		var ks := str(k)
		if ks not in owned:
			pool.append(ks)
	if pool.is_empty():
		message = "该标本已集齐全部 4 条稀有个体本能"
		return ""
	var enz: int = int(data.get("mutagen_enzyme", 0))
	if enz < MUTAGEN_COST:
		message = "诱变酶不足：需要 %d（菌塔及以上精英/首领掉落）" % MUTAGEN_COST
		return ""
	if int(data.nutrition) < MUTAGEN_NUTRIENT:
		message = "营养液不足：诱变研究需要 %d" % MUTAGEN_NUTRIENT
		return ""
	var tx := _begin_tx()
	data["mutagen_enzyme"] = enz - MUTAGEN_COST
	data.nutrition = int(data.nutrition) - MUTAGEN_NUTRIENT
	var sv: int = seed_override if seed_override >= 0 else (int(data.expedition_serial) * 19 + uid * 13 + owned.size() * 7)
	var picked: String = str(pool[absi(sv) % pool.size()])
	owned.append(picked)
	o["rare_instincts"] = owned
	o["locked"] = true
	o["active_instinct"] = picked
	var preset_idx := int(data.active_preset)
	var p_ss := _preset_slot_settings(preset_idx)
	for s in 6:
		if slot_uid(preset_idx, s) == uid:
			var sk := str(s)
			if not p_ss.has(sk) or not (p_ss[sk] is Dictionary):
				p_ss[sk] = {"choices": o.choices.duplicate(true), "active_instinct": picked}
			else:
				p_ss[sk]["active_instinct"] = picked
	if not _finish_tx(tx, "诱变研究完成：#%03d 获得稀有个体本能「%s」（已自动锁定）" % [uid, str(RARE_INSTINCTS[picked][0])]):
		return ""
	return picked

# ---------- 进阶自动分解与手动分解 ----------

func salvage_yield_of(o: Dictionary) -> int:
	if o.is_empty():
		return 0
	var base: int = int(SALVAGE_YIELD.get(str(o.get("rarity", "white")), 2))
	if str(o.get("origin", "")) in CRAFTED_ORIGINS:
		return maxi(1, int(floor(float(base) * 0.5)))
	return base

func salvage_block_reason(uid: int, counts: Dictionary = {}, policy: Dictionary = {}) -> String:
	var o := organ(uid)
	if o.is_empty():
		return "标本不存在"
	if counts.is_empty():
		counts = organ_counts()
	if int(counts.get(int(o.part), 0)) <= 1:
		return "唯一件受保护"
	if bool(o.get("locked", false)):
		return "已手动锁定"
	if int(data.get("pending_reroll", {}).get("uid", -1)) == uid:
		return "正在词缀洗练"
	for project in data.cultures:
		if str(project.get("status", "")) != "done" and int(project.get("organ_uid", -1)) == uid:
			return "培养项目引用中"
	if growth_active() and int(data.growth.get("uid", -1)) == uid:
		return "活性槽生长中"
	for pi in data.presets.size():
		for s in 6:
			if slot_uid(pi, s) == uid:
				return "预设正在装配"
	if not gallery_using_uid(uid).is_empty():
		return "六席收藏馆正在引用"
	if not organ_rare_instincts(o).is_empty():
		return "带稀有个体本能"
	if not policy.is_empty():
		if str(o.get("faction_variant", "wild")) not in ["", "wild"]:
			return "带生态变体"
		if str(o.get("relic_power", "")) != "":
			return "带遗物威能"
		if bool(policy.get("keep_traited", true)) and str(o.get("innate_trait", "")) != "":
			return "带先天词缀"
		var rar: String = str(o.get("rarity", "white"))
		if rar == "purple":
			return "畸变紫不自动分解"
		if str(policy.get("max_rarity", "white")) == "white" and rar != "white":
			return "高于自动分解品级上限"
	return ""

func salvage_candidates(policy := {}) -> Array:
	var use_pol: Dictionary = policy if not policy.is_empty() else data.get("auto_salvage", {"enabled": false, "max_rarity": "white", "keep_traited": true})
	var counts := organ_counts()
	var out: Array = []
	for o in data.organs:
		var uid: int = int(o.uid)
		if salvage_block_reason(uid, counts, use_pol) == "":
			var pid: int = int(o.part)
			counts[pid] = int(counts.get(pid, 1)) - 1
			out.append({
				"uid": uid,
				"part": pid,
				"name": organ_display_name(o),
				"rarity": str(o.get("rarity", "white")),
				"yield": salvage_yield_of(o),
			})
	return out

func salvage_organ(uid: int) -> int:
	var reason := salvage_block_reason(uid)
	if reason != "":
		message = "无法分解 #%03d：%s" % [uid, reason]
		return 0
	var tx := _begin_tx()
	var o := organ(uid)
	var gain: int = salvage_yield_of(o)
	var oname := organ_display_name(o)
	for i in data.organs.size():
		if int(data.organs[i].uid) == uid:
			data.organs.remove_at(i)
			break
	data.nutrition = int(data.nutrition) + gain
	if not _finish_tx(tx, "已分解 %s #%03d，获得营养液 +%d" % [oname, uid, gain]):
		return 0
	return gain

func run_auto_salvage(policy := {}, commit := true) -> Dictionary:
	var cands := salvage_candidates(policy)
	if cands.is_empty():
		message = "没有符合条件的可分解冗余件"
		return {"count": 0, "nutrition": 0, "uids": []}
	var tx := _begin_tx() if commit else {}
	var remove_set := {}
	var removed_uids: Array = []
	var total_gain: int = 0
	for c in cands:
		var uid: int = int(c.uid)
		remove_set[uid] = true
		removed_uids.append(uid)
		total_gain += int(c.yield)
	var kept: Array = []
	for o in data.organs:
		if not remove_set.has(int(o.uid)):
			kept.append(o)
	data.organs = kept
	data.nutrition = int(data.nutrition) + total_gain
	var done_msg := "进阶自动分解完成：清理 %d 件冗余标本，获得营养液 +%d" % [removed_uids.size(), total_gain]
	if commit:
		if not _finish_tx(tx, done_msg):
			return {"count": 0, "nutrition": 0, "uids": []}
	else:
		message = done_msg
	return {"count": removed_uids.size(), "nutrition": total_gain, "uids": removed_uids}

func set_auto_salvage_policy(enabled: bool, max_rarity: String, keep_traited: bool) -> bool:
	var mr: String = max_rarity if max_rarity in ["white", "blue"] else "white"
	var tx := _begin_tx()
	data["auto_salvage"] = {"enabled": enabled, "max_rarity": mr, "keep_traited": keep_traited}
	return _finish_tx(tx, "自动分解策略：%s · %s · %s" % ["开" if enabled else "手动", "白+蓝" if mr == "blue" else "仅素白", "保留词缀" if keep_traited else "含词缀"])

func auto_salvage_enabled() -> bool:
	var asv = data.get("auto_salvage", {})
	return asv is Dictionary and bool(asv.get("enabled", false))

func maybe_run_auto_salvage(commit := true) -> Dictionary:
	if not auto_salvage_enabled():
		return {"count": 0, "nutrition": 0, "uids": []}
	if salvage_candidates().is_empty():
		return {"count": 0, "nutrition": 0, "uids": []}
	return run_auto_salvage({}, commit)

# ---------- 离线培养补时 ----------

func apply_offline_culture_catchup(now_unix: int = -1) -> Dictionary:
	var now_ts: int = now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	var prev_ts: int = int(data.get("last_save_unix", 0))
	if prev_ts <= 0 or now_ts <= prev_ts:
		return {"applied": false, "minutes": 0, "added": 0, "bonus": 0}
	var elapsed: int = now_ts - prev_ts
	var mins: int = int(elapsed / 60)
	var bonus: int = mini(OFFLINE_MAX_BONUS, int(elapsed / OFFLINE_SEC_PER_POINT))
	var list := active_cultures()
	if bonus <= 0 or list.is_empty():
		if now_unix >= 0 or persistent:
			data["last_save_unix"] = now_ts
		return {"applied": false, "minutes": mins, "added": 0, "bonus": bonus}
	var ev_key := "offline_%d_%d" % [prev_ts, now_ts]
	if ev_key in data.culture_events:
		return {"applied": false, "duplicate": true, "minutes": mins, "added": 0, "bonus": bonus}
	var total_added: int = 0
	for proj in list:
		var target_v: int = int(proj.get("target", CULTURE_NORMAL_TARGET))
		var cur_v: int = int(proj.get("progress", 0))
		var cap_add: int = mini(bonus, maxi(0, target_v - 1 - cur_v))
		if cap_add > 0:
			proj["progress"] = cur_v + cap_add
			total_added += cap_add
	data.culture_events.append(ev_key)
	data["last_save_unix"] = now_ts
	if total_added > 0:
		data["last_offline_report"] = "离线培养补时：%d 分钟，在育胚胎进度 +%d（保留最后 1 点待战后揭晓）" % [mins, total_added]
		if persistent:
			save()
	return {"applied": total_added > 0, "minutes": mins, "added": total_added, "bonus": bonus}

# ---------- 编辑一根自改管路 ----------

func link_unlocked() -> bool:
	return bool(data.get("furnace_unlocked", false)) or int(data.get("bell_wins", 0)) > 0

func custom_link() -> Dictionary:
	var raw = data.get("links", {})
	if not (raw is Dictionary) or raw.is_empty():
		return {}
	if not raw.has("src") or not raw.has("dst"):
		return {}
	var s: int = int(raw.get("src", -1))
	var d: int = int(raw.get("dst", -1))
	if s < 0 or s > 5 or d < 0 or d > 5 or s == d:
		return {}
	var k: String = str(raw.get("kind", "haste"))
	if not LINK_KINDS.has(k):
		k = "haste"
	return {"src": s, "dst": d, "kind": k}

func set_custom_link(src: int, dst: int, kind: String = "haste") -> bool:
	if not link_unlocked():
		message = "击败骨钟工坊首领 / 开放炼血熔炉后解锁 1 根自改管路"
		return false
	if src < 0 or src > 5 or dst < 0 or dst > 5 or src == dst:
		message = "管路起点与终点必须为不同槽位"
		return false
	if not LINK_KINDS.has(kind):
		message = "未知管路类型"
		return false
	var tx := _begin_tx()
	data["links"] = {"src": src, "dst": dst, "kind": kind}
	_mark_active_work_dirty()
	return _finish_tx(tx, "已设定自改管路：%s → %s（%s）" % [SLOTS[src], SLOTS[dst], str(LINK_KINDS[kind][0])])

func clear_custom_link() -> bool:
	var tx := _begin_tx()
	data["links"] = {}
	_mark_active_work_dirty()
	return _finish_tx(tx, "已恢复默认躯干管路")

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

func selected_embryo() -> Dictionary:
	var choice := str(data.get("carrier_choice","auto"))
	if choice == "auto":return active_culture()
	for project in active_cultures():
		if str(project.project_id)==choice:return project
	return {}

func cycle_embryo() -> bool:
	var current := str(selected_embryo().get("project_id",""))
	var options := [""]
	for project in active_cultures():options.append(str(project.project_id))
	var previous := str(data.get("carrier_choice","auto"))
	data.carrier_choice=options[(options.find(current)+1)%options.size()]
	if not save():
		data.carrier_choice=previous
		return false
	return true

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

const ANATOMY_ZONES := [
	{"id": "reef", "title": "Ⅰ 泄压肉渠", "organ_site": "腹腔导流管", "env": "潮湿遗迹 · 血镰/蟹壳/毒囊 · 破拆与借招入门", "first_clear": "开放 +3 蜕变、活性槽、骨钟工坊与虫兽体架保存", "unlock_req": "默认开放（需先通过司闸官试炼）"},
	{"id": "bell", "title": "Ⅱ 骨钟工坊", "organ_site": "肋骨钟腔", "env": "肋骨钟摆每 5 秒给敌我机巧 -1.0s 并触发超频", "first_clear": "开放 +5 蜕变、第二培养舱、洗练提纯与炼血熔炉", "unlock_req": "首通 Ⅰ 泄压肉渠后开放"},
	{"id": "furnace", "title": "Ⅲ 炼血熔炉", "organ_site": "心泵炉室", "env": "沸血地池每 6 秒脉动 · 首领断肢长出异化再生芽", "first_clear": "开放 +8 蜕变、阵营转系、深海慢搏心与灵视菌塔", "unlock_req": "首通 Ⅱ 骨钟工坊后开放"},
	{"id": "spire", "title": "Ⅳ 灵视菌塔", "organ_site": "脊髓灵廊", "env": "孢雾神经潮汐 · 破拆逆转潮汐清孢蚀 · 遗物解锁悬浮", "first_clear": "开放 +10 蜕变、混沌缝合、幼神拟态心与造物主心室", "unlock_req": "首通 Ⅲ 炼血熔炉后开放"},
	{"id": "chamber", "title": "Ⅴ 造物主心室", "organ_site": "圣骸中枢", "env": "钟摆与神经潮汐交替 · 三阶段自断换装与反向夺臂", "first_clear": "开放 ∞ 无尽深渊、追猎契约与三结局收录", "unlock_req": "首通 Ⅳ 灵视菌塔后开放"},
	{"id": "endless", "title": "∞ 无尽深渊", "organ_site": "心室底渊", "env": "五章场景轮换 · 1–2 条跨章独立回响 · 契约保底紫装", "first_clear": "记录最高层数 · 无尽 G/H 兑现指定阵营与威能契约", "unlock_req": "首通 Ⅴ 造物主心室后开放"},
]

func zone_unlocked(z: String) -> bool:
	match z:
		"reef": return int(data.boss_wins) > 0
		"bell": return bool(data.get("bell_unlocked", false))
		"furnace": return bool(data.get("furnace_unlocked", false))
		"spire": return bool(data.get("spire_unlocked", false))
		"chamber": return bool(data.get("chamber_unlocked", false))
		"endless": return bool(data.get("endless_unlocked", false))
		_: return false

func zone_collection_progress(z: String) -> Dictionary:
	var ever: Dictionary = data.get("ever_owned_parts", {}) if data.get("ever_owned_parts") is Dictionary else {}
	var collected := 0
	var registered := 0
	var total := 0
	for pid in Registry.all_ids():
		var src: Dictionary = Registry.DEFINITIONS.get(int(pid), {}).get("source", {})
		if str(src.get("chapter", "")) != z:
			continue
		total += 1
		if ever.has(str(pid)) or has_organ_part(int(pid)):
			collected += 1
		if is_organ_registered(int(pid)):
			registered += 1
	return {"collected": collected, "registered": registered, "total": total}

func zone_catalyst_summary(z: String) -> String:
	if z == "endless":
		return "五章轮换触媒 · 契约紫保底"
	var list: Array = ZONE_CATALYSTS.get(z, [])
	var names: Array = []
	for cid in list:
		names.append(str(Registry.CATALYSTS.get(str(cid), {}).get("name", str(cid))))
	return " · ".join(names)

func catalyst_source_route(cid: String) -> Dictionary:
	if not Registry.CATALYSTS.has(cid):
		return {}
	var cdef: Dictionary = Registry.CATALYSTS[cid]
	var cname: String = str(cdef.get("name", cid))
	var znames := {"reef": "Ⅰ 泄压肉渠", "bell": "Ⅱ 骨钟工坊", "furnace": "Ⅲ 炼血熔炉", "spire": "Ⅳ 灵视菌塔", "chamber": "Ⅴ 造物主心室"}
	var target_z := ""
	var min_p := 1
	if cid == "aberrant_fluid":
		for z in ["chamber", "spire", "furnace", "bell", "reef"]:
			if zone_unlocked(z) and max_pressure_for(z) >= 2:
				target_z = z
				min_p = 2
				break
	else:
		for z in cdef.get("chapters", []):
			var zs: String = str(z)
			if zone_unlocked(zs):
				target_z = zs
				min_p = 1
				break
	var found := target_z != ""
	var lbl := ("去刷 · " + str(znames.get(target_z, target_z))) if found else ("未解锁产区 · " + cname)
	return {
		"catalyst": cid,
		"name": cname,
		"chapter": target_z,
		"chapter_name": str(znames.get(target_z, target_z)),
		"unlocked": found,
		"min_pressure": min_p,
		"action_label": lbl,
	}

func jump_to_catalyst_source(cid: String) -> Dictionary:
	var route := catalyst_source_route(cid)
	if route.is_empty():
		message = "未知触媒来源"
		return {"ok": false, "reason": message}
	if not bool(route.unlocked):
		message = "暂无已解锁产区可稳定获取「%s」" % str(route.name)
		return {"ok": false, "reason": message}
	var tz := str(route.chapter)
	data.dive_zone = tz
	data.dive_pressure = clampi(int(route.min_pressure), 1, max_pressure_for(tz))
	message = "已切至 %s 刷取「%s」" % [str(route.chapter_name), str(route.name)]
	save()
	return {"ok": true, "mode": "map", "zone": tz, "catalyst": cid}

static func part_brief(part_id: int) -> String:
	var def: Dictionary = Registry.get_def(part_id)
	if def.is_empty():
		return ""
	var trig_map := {"active": "主动", "reactive": "反应", "passive": "被动", "progress": "进度"}
	var trig_s: String = str(trig_map.get(str(def.get("trigger", "active")), "主动"))
	var cd_v: float = float(def.get("cd", 0.0))
	var pieces: Array = [trig_s]
	if cd_v > 0.05:
		pieces.append("%.1fs" % cd_v)
	const TAG_ZH := {
		"burn": "灼烧", "bleed": "流血", "blight": "孢蚀", "frost": "霜冻",
		"shock": "麻痹", "ward": "护膜", "heal": "回复", "heal_self": "回血",
		"heavy_break": "高破韧", "brood": "母巢", "mech": "机巧",
		"displace": "位移", "delay": "延缓", "projectile": "弹幕",
		"ichor": "圣膏", "reflect": "反伤", "steal": "借招", "cdr": "减CD",
		"anti_ward": "破膜", "execute": "斩杀", "cleanse": "净化",
	}
	var picked_tags: Array = []
	for t in def.get("tags", []):
		var ts: String = str(t)
		if TAG_ZH.has(ts):
			var zh: String = str(TAG_ZH[ts])
			if zh not in picked_tags:
				picked_tags.append(zh)
				if picked_tags.size() >= 2:
					break
	if not picked_tags.is_empty():
		pieces.append("/".join(picked_tags))
	return " · ".join(pieces)

func part_source_route(part_id: int) -> Dictionary:
	var def: Dictionary = Registry.get_def(part_id)
	if def.is_empty():
		return {}
	var src: Dictionary = def.get("source", {})
	var ch: String = str(src.get("chapter", "reef"))
	var method: String = str(src.get("method", "normal"))
	var host: String = str(src.get("host", ""))
	var pname: String = str(src.get("part_name", ""))
	var ever: Dictionary = data.get("ever_owned_parts", {}) if data.get("ever_owned_parts") is Dictionary else {}
	var missing_reqs: Array = []
	if method == "blueprint" and Registry.BLUEPRINTS.has(part_id):
		var bp: Dictionary = Registry.BLUEPRINTS[part_id]
		ch = str(bp.get("chapter", "reef"))
		for req in bp.get("requires_ids", []):
			if not is_organ_registered(int(req)):
				missing_reqs.append(int(req))
	elif method == "research":
		for r in RESEARCH_RULES:
			if int(r.id) == part_id:
				for req in r.reqs:
					if not is_organ_registered(int(req)):
						missing_reqs.append(int(req))
				break
	var ch_ok := zone_unlocked(ch)
	var claimed_res: bool = (method == "research" and part_id in (data.get("claimed_research", []) as Array))
	var needs_culture := (method == "research" and part_id == 28 and not has_completed_culture())
	var min_p := 1
	var variant_hint := ""
	if method == "variant" and not chapter_cleared(ch):
		if max_pressure_for(ch) >= 2:
			min_p = 2
			variant_hint = "异体部位：已自动切至加压提高遭遇率"
		else:
			variant_hint = "异体部位：常压首通或进加压后稳定遭遇"
	var ch_short := str({"reef":"肉渠","bell":"骨钟","furnace":"熔炉","spire":"菌塔","chamber":"心室"}.get(ch, ch))
	var label := "直达来源 · 标记追猎"
	if claimed_res:
		label = "工坊触媒复造"
	elif needs_culture:
		label = "前往培养台"
	elif method in ["blueprint", "research"] and not missing_reqs.is_empty():
		label = "去登记 · " + Registry.short_of(int(missing_reqs[0]))
	elif not ch_ok:
		label = "需先解锁" + ch_short
	elif method == "blueprint":
		label = "前往工坊合成蓝图"
	elif method == "research":
		label = "前往" + ch_short + "完成研究"
	return {
		"part": part_id,
		"name": Registry.name_of(part_id),
		"short": Registry.short_of(part_id),
		"slot": Registry.slot_of(part_id),
		"chapter": ch,
		"chapter_unlocked": ch_ok,
		"method": method,
		"host": host,
		"part_name": pname,
		"cd": Registry.cd_of(part_id),
		"trigger": Registry.trigger_of(part_id),
		"brief": part_brief(part_id),
		"variant_hint": variant_hint,
		"min_pressure": min_p,
		"owned": has_organ_part(part_id),
		"ever_owned": ever.has(str(part_id)) or has_organ_part(part_id),
		"registered": is_organ_registered(part_id),
		"claimed": claimed_res,
		"needs_culture": needs_culture,
		"samples": samples_of(part_id),
		"clone_need": Registry.clone_need(part_id),
		"research_missing": missing_reqs,
		"action_label": label,
	}

func chapter_codex_entries(z: String) -> Array:
	var out: Array = []
	for pid in Registry.all_ids():
		var src: Dictionary = Registry.DEFINITIONS.get(int(pid), {}).get("source", {})
		if str(src.get("chapter", "")) != z:
			continue
		out.append(part_source_route(int(pid)))
	var m_rank := {"normal": 0, "variant": 1, "research": 2, "blueprint": 3}
	out.sort_custom(func(a, b):
		var ma: int = int(m_rank.get(str(a.get("method", "normal")), 9))
		var mb: int = int(m_rank.get(str(b.get("method", "normal")), 9))
		if ma != mb: return ma < mb
		var sa: int = int(a.get("slot", 0))
		var sb: int = int(b.get("slot", 0))
		if sa != sb: return sa < sb
		return int(a.get("part", 0)) < int(b.get("part", 0))
	)
	return out

func jump_to_part_source(part_id: int) -> Dictionary:
	var route := part_source_route(part_id)
	if route.is_empty():
		message = "未知器官来源"
		return {"ok": false, "reason": message}
	var method := str(route.method)
	if bool(route.get("claimed", false)):
		message = "已解锁研究复造，跳转工坊：%s" % str(route.name)
		return {"ok": true, "mode": "forge", "part": part_id}
	if bool(route.get("needs_culture", false)):
		if int(data.boss_wins) <= 0:
			message = "需先击败司闸官开放培养台"
			return {"ok": false, "reason": message}
		message = "请先在培养台完成一次常规培养：%s" % str(route.name)
		return {"ok": true, "mode": "culture", "part": part_id}
	var missing_reqs: Array = route.research_missing
	if method in ["blueprint", "research"] and not missing_reqs.is_empty():
		var req_pid := int(missing_reqs[0])
		var req_route := part_source_route(req_pid)
		if not bool(req_route.get("chapter_unlocked", false)):
			message = "前序登记件「%s」所在章节尚未解锁" % Registry.name_of(req_pid)
			return {"ok": false, "reason": message}
		var rch := str(req_route.chapter)
		data.dive_zone = rch
		data.dive_pressure = clampi(int(req_route.min_pressure), 1, max_pressure_for(rch))
		data.hunt = req_pid
		message = "去登记「%s」：已切至对应章节并标记追猎" % Registry.name_of(req_pid)
		save()
		return {"ok": true, "mode": "map", "zone": rch, "part": req_pid, "for_target": part_id}
	if method == "blueprint":
		message = "已跳转工坊蓝图页：%s" % str(route.name)
		return {"ok": true, "mode": "forge", "part": part_id}
	var ch := str(route.chapter)
	if not bool(route.chapter_unlocked):
		message = str(route.action_label)
		return {"ok": false, "reason": message}
	data.dive_zone = ch
	data.dive_pressure = clampi(int(route.min_pressure), 1, max_pressure_for(ch))
	if method in ["normal", "variant"]:
		data.hunt = part_id
		message = "已锁定来源章节并标记追猎：%s" % str(route.name)
	else:
		message = "已切换至来源章节，通关常压即可领取研究奖励：%s" % str(route.name)
	save()
	return {"ok": true, "mode": "map", "zone": ch, "part": part_id}

func hunt_zone_mismatch(zone_override: String = "") -> Dictionary:
	var h := int(data.get("hunt", -1))
	var cur_z := zone_override if zone_override != "" else str(data.get("dive_zone", "reef"))
	if h < 0 or cur_z == "endless":
		return {"mismatch": false}
	var src: Dictionary = Registry.DEFINITIONS.get(h, {}).get("source", {})
	var ch := str(src.get("chapter", ""))
	if ch == "" or ch == "lab" or ch == cur_z:
		return {"mismatch": false}
	var znames := {"reef": "Ⅰ 泄压肉渠", "bell": "Ⅱ 骨钟工坊", "furnace": "Ⅲ 炼血熔炉", "spire": "Ⅳ 灵视菌塔", "chamber": "Ⅴ 造物主心室"}
	return {
		"mismatch": true,
		"hunt_part": h,
		"hunt_name": Registry.name_of(h),
		"target_zone": ch,
		"target_zone_name": str(znames.get(ch, ch)),
		"can_switch": zone_unlocked(ch),
	}

func has_organ_part(part_id: int) -> bool:
	for o in data.organs:
		if int(o.part) == part_id:
			return true
	return false

func part_unlocked_for_fitting(part_id: int) -> bool:
	if part_id < 0 or not Registry.is_enabled(part_id):
		return false
	if has_organ_part(part_id) or is_organ_registered(part_id):
		return true
	if part_id in data.get("claimed_research", []) or part_id in data.get("unlocked_blueprints", []):
		return true
	var src: Dictionary = Registry.DEFINITIONS.get(part_id, {}).get("source", {})
	var ch: String = str(src.get("chapter", "reef"))
	match ch:
		"reef":
			return int(data.boss_wins) > 0
		"bell":
			return bool(data.get("bell_unlocked", false))
		"furnace":
			return bool(data.get("furnace_unlocked", false))
		"spire":
			return bool(data.get("spire_unlocked", false))
		"chamber":
			return bool(data.get("chamber_unlocked", false))
		_:
			return false

func fitting_parts_for_slot(slot: int, base_pool: Array, fitting_only := false) -> Array:
	if fitting_only:
		return base_pool.duplicate()
	var owned: Array = []
	var unlocked: Array = []
	for pid in Registry.all_ids():
		if Registry.slot_of(int(pid)) != slot:
			continue
		if has_organ_part(int(pid)):
			owned.append(int(pid))
		elif part_unlocked_for_fitting(int(pid)):
			unlocked.append(int(pid))
	var out: Array = []
	for pid in owned:
		if pid not in out:
			out.append(pid)
	for pid in unlocked:
		if pid not in out:
			out.append(pid)
	for bp in base_pool:
		var bi := int(bp)
		if bi >= 0 and bi not in out:
			out.append(bi)
	if -1 not in out:
		out.append(-1)
	return out

func recipe_unlocked(recipe_id: String) -> bool:
	var rec := OrganGen.recipe(recipe_id)
	if rec.is_empty():
		return false
	if not bool(data.culture_tutorial_used) and recipe_id == "drill_stomach":
		return true
	for g in rec.get("requires_genes", []):
		if not data.genes.has(str(g)):
			return false
	var req_u := str(rec.get("requires_unlock", ""))
	if req_u == "bell_or_part12":
		if int(data.get("bell_wins", 0)) <= 0 and not is_organ_registered(12) and not data.genes.has("bell_2") and not data.genes.has("spire_2") and not data.genes.has("chamber_2"):
			return false
	return true

func phenotype_unlocked(pid: String) -> bool:
	if not OrganGen.PHENOTYPES.has(pid):
		return false
	var g := str(OrganGen.PHENOTYPES[pid].gene)
	return data.genes.has(g) or int(data.research.get(g, 0)) >= 3

func start_culture(recipe_id: String, phenotype = null, umbilical := "", seed_override := -1, force_grade := "", fluid_doses: int = 0) -> Dictionary:
	if active_cultures().size() >= culture_slots():
		message = "培养舱已满（%d / %d），等待当前胚胎成熟" % [active_cultures().size(), culture_slots()]
		return {}
	var rec := OrganGen.recipe(recipe_id)
	if rec.is_empty():
		message = "未知培养配方"
		return {}
	var is_tutorial := not bool(data.culture_tutorial_used)
	if not recipe_unlocked(recipe_id):
		message = str(rec.get("unlock_hint", "缺少已登记基因，无法开始培养"))
		return {}
	var norm_ph = OrganGen.normalize_phenotype(phenotype)
	if norm_ph != null and not phenotype_unlocked(str(norm_ph.id)):
		message = "尚未登记该表型基因"
		return {}
	if not OrganGen.UMBILICALS.has(umbilical):
		umbilical = ""
	var doses: int = 0 if is_tutorial else clampi(fluid_doses, 0, 2)
	if doses > 0 and catalyst_count("aberrant_fluid") < doses:
		message = "禁忌畸变液不足：需要 %d 份（当前 %d）" % [doses, catalyst_count("aberrant_fluid")]
		return {}
	var cost := culture_cost()
	if int(data.nutrition) < cost:
		message = "营养液不足：需要 %d（当前 %d）" % [cost, int(data.nutrition)]
		return {}
	var tx := _begin_tx()
	data.nutrition = int(data.nutrition) - cost
	if doses > 0:
		data.catalysts["aberrant_fluid"] = catalyst_count("aberrant_fluid") - doses
	data.culture_tutorial_used = true
	data.culture_serial = int(data.culture_serial) + 1
	var serial := int(data.culture_serial)
	var pid := "culture_%04d" % serial
	var seed_val := seed_override if seed_override >= 0 else (serial * 1103515245 + 12345) & 0x7fffffff
	var grade := force_grade if force_grade != "" else OrganGen.roll_grade(recipe_id, seed_val, is_tutorial, doses)
	var app := OrganGen.generate(recipe_id, seed_val, grade, norm_ph, data.culture_history, "")
	var target := CULTURE_TUTORIAL_TARGET if is_tutorial else CULTURE_NORMAL_TARGET
	var proj := {
		"project_id": pid,
		"recipe_id": recipe_id,
		"recipe_version": OrganGen.APPEARANCE_VERSION,
		"result_seed": seed_val,
		"grade": grade,
		"fluid_doses": doses,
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
	var cost_txt := "教学免费" if is_tutorial else ("消耗 %d 营养液" % cost + (" + %d 份禁忌畸变液" % doses if doses > 0 else ""))
	if not _finish_tx(tx, "已开启培养：%s（%s，需 %d 进度）" % [rec.name, cost_txt, target]):
		return {}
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

func advance_culture(event_id: String, delta: int, umbilical_hit := false, umb_tags := {}, umb_threshold: int = 3, carrier_id := "", extra := 0, commit := true) -> Dictionary:
	var list := active_cultures()
	if list.is_empty():
		return {}
	if event_id != "" and event_id in data.culture_events:
		return {"duplicate": true, "project": list[0]}
	var tx := _begin_tx() if commit else {}
	if event_id != "":
		data.culture_events.append(event_id)
	var matured := false
	var uid := -1
	var msgs := []
	var hatched := false
	for proj in list:
		var carried := carrier_id!="" and str(proj.project_id)==carrier_id
		var add := maxi(0, delta) + (extra if carried else 0)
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
			if carried:hatched=true
			if str(proj.grade) == "aberrant":
				proj["status"] = "awaiting_choice"
				msgs.append("异常胚胎成熟：%s，请在培养台确认稳定版或异常版" % OrganGen.recipe(str(proj.recipe_id)).name)
			else:
				proj["status"] = "done"
				uid = _commit_culture_organ(proj, false)
				msgs.append("培养成熟并入库：%s #%03d（%s）" % [OrganGen.recipe(str(proj.recipe_id)).name, uid, OrganGen.GRADE_NAMES.get(str(proj.grade), "")])
	var done_msg := "  ·  ".join(msgs) if not msgs.is_empty() else ""
	if commit:
		if not _finish_tx(tx, done_msg):
			return {}
	elif done_msg != "":
		message = done_msg
	return {"duplicate": false, "hatched":hatched, "matured": matured, "organ_uid": uid, "project": list[0]}

func resolve_aberrant_culture(project_id: String, accept_aberrant: bool) -> int:
	for c in data.cultures:
		if str(c.get("project_id", "")) == project_id:
			if str(c.get("status", "")) == "done":
				return int(c.get("organ_uid", -1))
			if str(c.get("status", "")) != "awaiting_choice":
				return -1
			var tx := _begin_tx()
			c["status"] = "done"
			var uid := _commit_culture_organ(c, accept_aberrant)
			if not _finish_tx(tx, "已确认%s并入库：%s #%03d" % ["异常版" if accept_aberrant else "稳定版", OrganGen.recipe(str(c.recipe_id)).name, uid]):
				return -1
			return uid
	return -1

# ---------- 开发测试满配档与预设 ----------

const DEV_PRESETS := [
	{
		"name": "裂变多臂全武装",
		"parts": [10, 44, 32, 33, 12, 65],
		"branch_idx": 0,
		"weapons": {"0": "gun", "1": "disc", "4": "swords"},
		"heart": "heart_brass",
		"seeds": {"frame": "seed_chitin_limb", "dermal": "seed_black_carapace", "gland": "seed_ocular_node"},
		"skeleton": "humanoid",
		"aberration_tier": 3,
	},
	{
		"name": "菌蚀虫潮右线",
		"parts": [14, 41, 48, 55, 25, 67],
		"branch_idx": 1,
		"weapons": {"0": "venom", "1": "viper"},
		"heart": "heart_rot",
		"seeds": {"frame": "seed_fetal_coil", "dermal": "seed_pustule_sac", "gland": "seed_leech_nest"},
		"skeleton": "crawler",
		"aberration_tier": 3,
	},
	{
		"name": "圣庭双束审判",
		"parts": [17, 21, 31, 35, 27, 69],
		"branch_idx": 0,
		"weapons": {"0": "swords", "1": "aegis"},
		"heart": "heart_ichor",
		"seeds": {"frame": "seed_ossmodula", "dermal": "seed_sacred_porcelain", "gland": "seed_furnace_gland"},
		"skeleton": "hover",
		"aberration_tier": 3,
	},
	{
		"name": "极寒超导冰电",
		"parts": [15, 19, 30, 33, 26, 68],
		"branch_idx": 0,
		"weapons": {"0": "frost", "1": "repeater"},
		"heart": "heart_abyss",
		"seeds": {"frame": "seed_chitin_limb", "dermal": "seed_black_carapace", "gland": "seed_ocular_node"},
		"skeleton": "hover",
		"aberration_tier": 2,
	},
	{
		"name": "重炮位移连携",
		"parts": [16, 40, 46, 58, 23, 64],
		"branch_idx": 0,
		"weapons": {"0": "mortar", "1": "hook"},
		"heart": "heart_mimic",
		"seeds": {"frame": "seed_ossmodula", "dermal": "seed_vent_spines", "gland": "seed_shoulder_maw"},
		"skeleton": "humanoid",
		"aberration_tier": 3,
	},
	{
		"name": "血镰反冲收割",
		"parts": [1, 18, 5, 52, 24, 71],
		"branch_idx": 0,
		"weapons": {"0": "scythe", "1": "blood"},
		"heart": "heart_frenzy",
		"seeds": {"frame": "seed_chitin_limb", "dermal": "seed_magma_hide", "gland": "seed_leech_nest"},
		"skeleton": "crawler",
		"aberration_tier": 2,
	},
]

static func dev_default_weapon_picks(id: String) -> Dictionary:
	var opts: Array = WeaponEvolution.OPTIONS.get(id, [])
	var pick5 := "a"
	if opts.size() >= 4:
		var fx_b: Dictionary = opts[3][3]
		if fx_b.has("extra_shots") or fx_b.has("w_cdr") or fx_b.has("displace") or fx_b.has("pierce"):
			pick5 = "b"
	return WeaponEvolution.valid_picks(id, 5, {"3": "a", "5": pick5})

func _dev_apply_preset_to(preset_idx: int, spec: Dictionary, part_to_uid: Dictionary):
	var parts_arr: Array = spec.get("parts", [])
	var bidx: int = int(spec.get("branch_idx", 0))
	var slots := {}
	var ss := {}
	for s in 6:
		var pid: int = int(parts_arr[s]) if s < parts_arr.size() else -1
		if pid >= 0 and part_to_uid.has(pid):
			var uid: int = int(part_to_uid[pid])
			slots[str(s)] = str(uid)
			var choices := {}
			for tier in [3, 5, 8]:
				var opts := branch_options(pid, tier)
				if not opts.is_empty():
					choices[str(tier)] = str(opts[mini(bidx, opts.size() - 1)][0])
			var o := organ(uid)
			if not o.is_empty():
				o["choices"] = choices.duplicate(true)
			ss[str(s)] = {"choices": choices, "active_instinct": str(o.get("active_instinct", ""))}
		else:
			slots[str(s)] = ""
	var weapons := {}
	var raw_w: Dictionary = spec.get("weapons", {})
	for sk in raw_w:
		weapons[str(sk)] = str(raw_w[sk])
	data.presets[preset_idx] = {
		"name": str(spec.get("name", "开发预设")),
		"slots": slots,
		"slot_settings": ss,
		"weapons": weapons,
	}
	data["heart"] = str(spec.get("heart", "heart_embryo"))
	var sd: Dictionary = spec.get("seeds", {})
	data["gene_seeds"] = {
		"frame": str(sd.get("frame", "")),
		"dermal": str(sd.get("dermal", "")),
		"gland": str(sd.get("gland", "")),
	}
	data["skeleton"] = str(spec.get("skeleton", "humanoid"))
	data["aberration_tier"] = clampi(int(spec.get("aberration_tier", 3)), 0, 3)

func apply_dev_full_unlock() -> Dictionary:
	var prev_persist := persistent
	persistent = false
	data = fresh()
	data["deep_clear"] = true
	data["boss_wins"] = 5
	data["boss_fights"] = 5
	data["lab_unlocked"] = true
	data["gift_claimed"] = true
	data["bell_unlocked"] = true
	data["bell_wins"] = 5
	data["bell_deep_clear"] = true
	data["furnace_unlocked"] = true
	data["furnace_wins"] = 5
	data["furnace_deep_clear"] = true
	data["spire_unlocked"] = true
	data["spire_wins"] = 5
	data["spire_deep_clear"] = true
	data["chamber_unlocked"] = true
	data["chamber_wins"] = 5
	data["chamber_deep_clear"] = true
	data["endless_unlocked"] = true
	data["endless_wins"] = 3
	data["endless_best"] = 15
	data["dive_zone"] = "chamber"
	data["dive_pressure"] = 4
	data["unlocked_pressures"] = {"reef": 4, "bell": 4, "furnace": 4, "spire": 4, "chamber": 4}
	data["unlocked_skeletons"] = ["humanoid", "crawler", "hover"]
	data["endings_unlocked"] = ["return", "usurp", "sever"]
	data["last_ending"] = "usurp"
	data["unlocked_seeds"] = GENE_SEEDS.keys()
	data["genes"] = {"0": true, "1": true, "2": true, "3": true, "4": true, "5": true, "bell_2": true, "spire_2": true, "chamber_2": true}
	data["sockets"] = [10, 10, 10, 10, 10, 10]
	data["nutrition"] = 99999
	data["weapon_scrap"] = 9999
	data["mutagen_enzyme"] = 999
	for cid in Registry.CATALYSTS.keys():
		data.catalysts[str(cid)] = 999
	var bps := []
	for bid in Registry.BLUEPRINTS.keys():
		bps.append(int(bid))
	bps.sort()
	data["unlocked_blueprints"] = bps
	var res_ids := []
	for rule in RESEARCH_RULES:
		res_ids.append(int(rule.id))
	data["claimed_research"] = res_ids

	var trait_keys := TRAITS.keys()
	var part_to_uid := {}
	var all_ids := Registry.all_ids()
	all_ids.sort()
	for idx in all_ids.size():
		var pid: int = int(all_ids[idx])
		data.registered_organs[str(pid)] = true
		data.ever_owned_parts[str(pid)] = true
		data.samples[str(pid)] = 99
		var trait_id := str(trait_keys[idx % trait_keys.size()])
		var uid := add_organ(pid, "purple", trait_id, "dev", "wild")
		var o := organ(uid)
		var choices := {}
		for tier in [3, 5, 8]:
			var opts := branch_options(pid, tier)
			if not opts.is_empty():
				choices[str(tier)] = str(opts[0][0])
		o["choices"] = choices
		part_to_uid[pid] = uid

	for wid in ArmWeapons.LIST.keys():
		data.weapon_rack[str(wid)] = {
			"quality": "purple",
			"level": 5,
			"picks": dev_default_weapon_picks(str(wid)),
		}

	for g_idx in DEV_PRESETS.size():
		var spec: Dictionary = DEV_PRESETS[g_idx]
		_dev_apply_preset_to(0, spec, part_to_uid)
		collect_work(g_idx, 0, false)
		if g_idx < data.gallery.size() and data.gallery[g_idx] is Dictionary:
			data.gallery[g_idx]["name"] = str(spec.name)

	_dev_apply_preset_to(1, DEV_PRESETS[1], part_to_uid)
	_dev_apply_preset_to(0, DEV_PRESETS[0], part_to_uid)
	data["active_preset"] = 0
	data["active_work_dirty"] = false
	data["last_save_unix"] = int(Time.get_unix_time_from_system())
	persistent = prev_persist
	message = "已生成全解锁满配开发档（72紫器官 / 36紫+5质变武器 / 六席预设）"
	return {
		"organs": data.organs.size(),
		"weapons": data.weapon_rack.size(),
		"gallery": data.gallery.size(),
		"sockets": data.sockets.duplicate(),
	}

static func write_dev_save_file(target_path: String, backup_existing: bool = true) -> bool:
	var lab = new(target_path, false)
	lab.apply_dev_full_unlock()
	var payload := JSON.stringify(lab.data, "\t")
	if not _valid_snapshot(JSON.parse_string(payload)):
		return false
	var base_dir := ProjectSettings.globalize_path(target_path.get_base_dir())
	if base_dir != "":
		DirAccess.make_dir_recursive_absolute(base_dir)
	if backup_existing and FileAccess.file_exists(target_path):
		var raw := FileAccess.get_file_as_string(target_path)
		var ts := int(Time.get_unix_time_from_system())
		var bak := target_path + "." + str(ts) + ".bak"
		if FileAccess.file_exists(bak):
			bak = target_path + "." + str(ts) + "_dev.bak"
		if not write_verified(bak, raw):
			return false
	if not write_verified(target_path, payload):
		return false
	for suffix in [".prev", ".tmp"]:
		if FileAccess.file_exists(target_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(target_path + suffix))
	return true
