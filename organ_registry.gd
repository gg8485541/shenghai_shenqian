extends RefCounted
# 17 号方案统一器官注册表（00–71 共 72 件基础器官）
# 单一真相源：供 lab_data.gd / circuit.gd / reef_run.gd / reef_fight.gd / diver.gd / lab.gd 共读。

const SKELETONS := ["humanoid", "crawler", "hover"]
const SKELETON_NAMES := {
	"humanoid": "直立人形",
	"crawler": "虫腹多足",
	"hover": "悬浮圣骸",
}
const SLOTS := ["主臂", "副臂", "躯干", "头部", "背部", "下肢"]

# 批次启用状态：批次 0–4 全部 72 件基础器官（00–71）全量开放！
const CURRENT_BATCH := 4
const ENABLED_IDS := [
	0, 1, 2, 3, 4, 5, 6, 7, 8, 9,
	10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
	20, 21, 22, 23, 24, 25, 26, 27, 28, 29,
	30, 31, 32, 33, 34, 35, 36, 37, 38, 39,
	40, 41, 42, 43, 44, 45, 46, 47, 48, 49,
	50, 51, 52, 53, 54, 55, 56, 57, 58, 59,
	60, 61, 62, 63, 64, 65, 66, 67, 68, 69,
	70, 71,
]

# 72 件完整基础器官定义。
# 字段说明：
#   id: 0..71（保留原 0..9 编号）
#   key: 唯一物种/蓝图键名
#   name: 全称
#   short: 2-4 字短名（用于收藏馆/战报）
#   slot: 0 主臂, 1 副臂, 2 躯干, 3 头部, 4 背部, 5 下肢
#   race: mech | insect | abyss | fungi | beast | sacred | heretic | relic
#   trigger: active | reaction | passive | progress
#   cd: 基础冷却或独立间隔（秒）；纯被动为 0.0
#   wait_cap: 自动等待上限（秒），0 表示就绪即放
#   source: {chapter: "reef"|"bell"|"furnace"|"spire"|"chamber"|"lab", method: "normal"|"variant"|"research"|"blueprint", host: String, part_name: String}
#   clone_need: 定向克隆所需样本数（普通 6 / 精英 12 / 首领 15，研究/蓝图件为 0 表示走触媒复造）
#   batch: 0..4（首次可玩实装批次）
#   tags: 能力标签数组（供管路、共鸣、被动与图鉴共读）
#   branch3 / branch5: 方向占位（[id, label] 二选一）
const DEFINITIONS := {
	# ==================== 主臂 (slot 0, 12 件) ====================
	0: {
		"key": "arm_meat_drill", "name": "暴胀肉钻臂", "short": "肉钻", "slot": 0,
		"race": "mech", "trigger": "active", "cd": 3.5, "wait_cap": 0.0,
		"source": {"chapter": "reef", "method": "normal", "host": "铆骨司闸官", "part_name": "肉钻"},
		"clone_need": 15, "batch": 0,
		"tags": ["attack", "pierce", "burn", "mech", "fire", "heavy_break"],
		"branch3": [["return_rend", "收钻再撕一次（高破韧）"], ["pierce_burn_3", "贯穿额外附带 3 层灼烧"]],
		"branch5": [["break_to_back", "破拆向背部发一次免费齐射"], ["burn_tag_haste", "命中已灼烧目标，下次锅炉引爆减免 +0.5 秒"]],
	},
	1: {
		"key": "arm_blood_sickle", "name": "血镰螳臂", "short": "血镰", "slot": 0,
		"race": "insect", "trigger": "active", "cd": 2.0, "wait_cap": 0.0,
		"source": {"chapter": "reef", "method": "normal", "host": "血镰螳螂", "part_name": "前镰"},
		"clone_need": 6, "batch": 0,
		"tags": ["attack", "bleed", "reap", "brood", "heal_self"],
		"branch3": [["execute_chase", "残血追斩"], ["moon_blight", "月刃带孢"]],
		"branch5": [["reap_feed_egg", "收割喂卵"], ["moon_haste_off", "血月催副臂"]],
	},
	10: {
		"key": "arm_bone_chainsaw", "name": "啮骨链锯臂", "short": "链锯", "slot": 0,
		"race": "mech", "trigger": "active", "cd": 2.6, "wait_cap": 0.0,
		"source": {"chapter": "furnace", "method": "normal", "host": "血电哨兵", "part_name": "链锯臂刃"},
		"clone_need": 6, "batch": 2,
		"tags": ["attack", "multihit", "bleed", "mech", "anti_ward"],
		"branch3": [["saw_shatter", "末段碎甲"], ["saw_frost", "锯齿带霜"]],
		"branch5": [["break_ward_head", "碎膜催头"], ["full_saw_egg", "满锯生卵"]],
	},
	11: {
		"key": "arm_clockwork_ram", "name": "发条撞锤臂", "short": "撞锤", "slot": 0,
		"race": "mech", "trigger": "active", "cd": 4.2, "wait_cap": 0.0,
		"source": {"chapter": "bell", "method": "normal", "host": "撞锤傀儡", "part_name": "发条撞锤"},
		"clone_need": 6, "batch": 1,
		"tags": ["attack", "displace", "delay", "mech", "heavy_break"],
		"branch3": [["ram_stun", "撞排震晕"], ["ram_single_pile", "单体重桩"]],
		"branch5": [["ram_pressure", "撞击蓄压"], ["ram_frost", "撞后铺霜"]],
	},
	12: {
		"key": "arm_thousand_eye_cannon", "name": "千眼炼金炮", "short": "眼炮", "slot": 0,
		"race": "relic", "trigger": "active", "cd": 3.0, "wait_cap": 0.0,
		"source": {"chapter": "chamber", "method": "variant", "host": "圣骸拟态体", "part_name": "模仿眼炮"},
		"clone_need": 6, "batch": 4,
		"tags": ["attack", "projectile", "bounce", "self_cdr"],
		"branch3": [["eye_split", "分裂小眼"], ["eye_pierce_armor", "回弹穿甲"]],
		"branch5": [["last_bounce_back", "末弹催背"], ["chain_brand", "连弹刻印"]],
	},
	13: {
		"key": "arm_abyss_frost_nozzle", "name": "深海霜核喷口", "short": "霜喷", "slot": 0,
		"race": "abyss", "trigger": "active", "cd": 2.8, "wait_cap": 0.0,
		"source": {"chapter": "spire", "method": "normal", "host": "盲视菌卫", "part_name": "霜核喷口"},
		"clone_need": 6, "batch": 3,
		"tags": ["attack", "frost", "aoe"],
		"branch3": [["narrow_freeze", "窄束急冻"], ["wide_frost", "扇面扩霜"]],
		"branch5": [["freeze_ward", "结冰补膜"], ["shatter_torso", "碎冰催胸"]],
	},
	14: {
		"key": "arm_rot_whip", "name": "腐肉鞭触", "short": "腐鞭", "slot": 0,
		"race": "fungi", "trigger": "active", "cd": 2.5, "wait_cap": 0.0,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "09+03"},
		"clone_need": 0, "batch": 1,
		"tags": ["attack", "blight", "summon"],
		"branch3": [["whip_bleed", "鞭梢带血"], ["whip_dual_seed", "双目标播种"]],
		"branch5": [["maggot_heal", "蛆咬补血"], ["hatch_nutrient", "孵化供养料"]],
	},
	15: {
		"key": "arm_arc_bone_spear", "name": "电弧骨矛", "short": "电矛", "slot": 0,
		"race": "abyss", "trigger": "active", "cd": 3.2, "wait_cap": 0.0,
		"source": {"chapter": "spire", "method": "variant", "host": "深海电母", "part_name": "电弧骨矛"},
		"clone_need": 6, "batch": 3,
		"tags": ["attack", "arc", "stasis", "anti_ward"],
		"branch3": [["wet_arc", "湿电扩散"], ["pierce_ward_nail", "贯盾钉刺"]],
		"branch5": [["break_ward_overclock", "碎盾超频"], ["spasm_pressure", "痉挛充压"]],
	},
	16: {
		"key": "arm_bone_mortar", "name": "骸骨迫击炮臂", "short": "迫击炮", "slot": 0,
		"race": "beast", "trigger": "active", "cd": 4.0, "wait_cap": 0.0,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "11+04"},
		"clone_need": 0, "batch": 1,
		"tags": ["attack", "projectile", "aoe", "fragile", "consume_nutrient"],
		"branch3": [["cluster_shell", "子母弹"], ["impact_break", "坠地破韧"]],
		"branch5": [["nutrient_ward", "耗料生膜"], ["impact_burn", "落点点火"]],
	},
	17: {
		"key": "arm_sacred_blade", "name": "圣裁炽刃", "short": "圣裁刃", "slot": 0,
		"race": "sacred", "trigger": "active", "cd": 3.4, "wait_cap": 0.0,
		"source": {"chapter": "chamber", "method": "normal", "host": "裂变天使", "part_name": "圣裁刃"},
		"clone_need": 6, "batch": 4,
		"tags": ["attack", "brand_judge", "consume_ichor", "true_dmg"],
		"branch3": [["wide_cleave", "宽刃横断"], ["ichor_heavy", "膏刃重斩"]],
		"branch5": [["settle_ward", "清算回膜"], ["slash_haste_wheel", "斩印催眼轮"]],
	},
	38: {
		"key": "arm_suture_needle", "name": "自缝针线臂", "short": "缝针", "slot": 0,
		"race": "beast", "trigger": "active", "cd": 4.5, "wait_cap": 1.0,
		"source": {"chapter": "furnace", "method": "variant", "host": "蛛皇母机", "part_name": "缝针前肢"},
		"clone_need": 6, "batch": 2,
		"tags": ["support", "heal", "cleanse"],
		"branch3": [["deep_suture", "深缝急救"], ["detox_suture", "拔毒缝合"]],
		"branch5": [["hemostasis_pressure", "止血充压"], ["aid_haste_back", "急救催背"]],
	},
	39: {
		"key": "arm_boomerang_saw", "name": "回旋齿轮锯", "short": "回旋锯", "slot": 0,
		"race": "mech", "trigger": "passive", "cd": 1.0, "wait_cap": 0.0,
		"source": {"chapter": "bell", "method": "variant", "host": "撞锤傀儡", "part_name": "回旋锯盘"},
		"clone_need": 6, "batch": 1,
		"tags": ["passive", "followup", "mech"],
		"branch3": [["saw_bleed", "回切割血"], ["saw_armor", "回切碎甲"]],
		"branch5": [["saw_haste_src", "锯回催原槽"], ["saw_ward", "锯屑补膜"]],
	},

	# ==================== 副臂 (slot 1, 12 件) ====================
	2: {
		"key": "off_saw_shield", "name": "折跃锯齿盾", "short": "锯盾", "slot": 1,
		"race": "mech", "trigger": "active", "cd": 4.5, "wait_cap": 0.6,
		"source": {"chapter": "reef", "method": "normal", "host": "铆骨司闸官", "part_name": "锯盾"},
		"clone_need": 15, "batch": 0,
		"tags": ["defense", "ward", "counter", "mech", "fire"],
		"branch3": [["guard_saw", "格挡弹锯（伤害与破韧）"], ["guard_push", "格挡反推并给主臂减 1.2 秒"]],
		"branch5": [["guard_head_ready", "格挡使头部立即就绪"], ["saw_vuln", "反锯命中令目标 3 秒内受机巧伤害 +35%"]],
	},
	3: {
		"key": "off_tentacles", "name": "贪食触手群", "short": "触手", "slot": 1,
		"race": "abyss", "trigger": "active", "cd": 4.0, "wait_cap": 0.0,
		"source": {"chapter": "reef", "method": "normal", "host": "修复母虫", "part_name": "牵引触须"},
		"clone_need": 12, "batch": 0,
		"tags": ["attack", "displace", "bleed", "heal_self", "brood", "cdr_main"],
		"branch3": [["strangle_leech", "绞杀吸血"], ["dual_pull", "双向拖拽"]],
		"branch5": [["pull_blight", "拉拽铺毒"], ["feed_haste_legs", "进食催腿"]],
	},
	18: {
		"key": "off_devour_maw", "name": "巨口吞噬胃囊", "short": "胃囊", "slot": 1,
		"race": "abyss", "trigger": "active", "cd": 5.0, "wait_cap": 0.8,
		"source": {"chapter": "furnace", "method": "variant", "host": "沸血猎犬", "part_name": "吞噬胃袋"},
		"clone_need": 6, "batch": 2,
		"tags": ["attack", "execute", "produce_nutrient", "projectile"],
		"branch3": [["bite_armor", "咬甲"], ["spit_splash", "吐炮溅射"]],
		"branch5": [["devour_haste_torso", "吞后催胸"], ["nutrient_to_ward", "养料转膜"]],
	},
	19: {
		"key": "off_neural_whip", "name": "电母神经鞭", "short": "神经鞭", "slot": 1,
		"race": "abyss", "trigger": "active", "cd": 3.8, "wait_cap": 0.7,
		"source": {"chapter": "spire", "method": "normal", "host": "深海电母", "part_name": "神经鞭"},
		"clone_need": 6, "batch": 3,
		"tags": ["attack", "stasis", "delay", "arc"],
		"branch3": [["fork_whip", "跳电分鞭"], ["long_interrupt", "长鞭截招"]],
		"branch5": [["spasm_haste_legs", "痉挛催腿"], ["cancel_ward", "断招回膜"]],
	},
	20: {
		"key": "off_alchemical_needle", "name": "炼金输血针", "short": "输血针", "slot": 1,
		"race": "heretic", "trigger": "active", "cd": 3.2, "wait_cap": 0.0,
		"source": {"chapter": "furnace", "method": "normal", "host": "血泵司祭", "part_name": "输血针"},
		"clone_need": 12, "batch": 2,
		"tags": ["attack", "fragile", "frenzy", "pressure", "heal_self"],
		"branch3": [["overdose_frenzy", "猛灌续怒"], ["siphon_cleanse", "抽血净化"]],
		"branch5": [["siphon_haste_head", "抽血催头"], ["frenzy_burn", "狂怒带火"]],
	},
	21: {
		"key": "off_porcelain_buckler", "name": "圣瓷圆盾", "short": "圣瓷盾", "slot": 1,
		"race": "sacred", "trigger": "active", "cd": 5.0, "wait_cap": 1.0,
		"source": {"chapter": "chamber", "method": "normal", "host": "黄金齿轮卫", "part_name": "圣瓷圆盾"},
		"clone_need": 6, "batch": 4,
		"tags": ["defense", "ward", "cleanse", "ichor"],
		"branch3": [["thick_short_ward", "厚瓷短盾"], ["thin_long_ward", "薄瓷长盾"]],
		"branch5": [["cleanse_haste_torso", "净化催胸"], ["overflow_brand", "溢膜刻印"]],
	},
	22: {
		"key": "off_molt_pincer", "name": "蜕壳重钳", "short": "蜕壳钳", "slot": 1,
		"race": "insect", "trigger": "active", "cd": 4.8, "wait_cap": 0.0,
		"source": {"chapter": "bell", "method": "normal", "host": "齿轮盾卫", "part_name": "盾边重钳"},
		"clone_need": 6, "batch": 1,
		"tags": ["attack", "defense", "heavy_break", "molt"],
		"branch3": [["pincer_rend", "重钳裂甲"], ["molt_ward", "蜕壳补膜"]],
		"branch5": [["deflect_pressure", "卸力充压"], ["clamp_feed_egg", "夹裂喂卵"]],
	},
	40: {
		"key": "off_ratchet_snare", "name": "棘轮绞索", "short": "绞索", "slot": 1,
		"race": "mech", "trigger": "active", "cd": 4.0, "wait_cap": 0.0,
		"source": {"chapter": "bell", "method": "variant", "host": "齿轮盾卫", "part_name": "绞盘索"},
		"clone_need": 6, "batch": 1,
		"tags": ["attack", "tether", "mech"],
		"branch3": [["barbed_bleed", "倒刺带血"], ["anchor_interrupt", "锚绳打断"]],
		"branch5": [["tighten_haste_legs", "收绳催腿"], ["pull_pressure", "拉紧充压"]],
	},
	41: {
		"key": "off_gill_fan", "name": "滤毒鳃扇", "short": "滤毒鳃", "slot": 1,
		"race": "fungi", "trigger": "active", "cd": 4.2, "wait_cap": 0.8,
		"source": {"chapter": "spire", "method": "variant", "host": "盲视菌卫", "part_name": "滤毒鳃"},
		"clone_need": 6, "batch": 3,
		"tags": ["support", "cleanse", "blight", "attack"],
		"branch3": [["cleanse_two", "洗两层"], ["fan_pierce", "风扇穿排"]],
		"branch5": [["cleanse_heal", "净化回血"], ["spread_haste_back", "播孢催背"]],
	},
	42: {
		"key": "off_graft_nail", "name": "移植圣钉", "short": "圣钉", "slot": 1,
		"race": "sacred", "trigger": "active", "cd": 4.6, "wait_cap": 0.0,
		"source": {"chapter": "chamber", "method": "variant", "host": "黄金齿轮卫", "part_name": "移植圣钉"},
		"clone_need": 6, "batch": 4,
		"tags": ["attack", "steal_heal", "ward"],
		"branch3": [["seal_regen", "封住再生"], ["pull_explode", "拔钉爆裂"]],
		"branch5": [["intercept_ichor", "截留产膏"], ["pull_haste_head", "拔钉催头"]],
	},
	43: {
		"key": "off_suture_pliers", "name": "断肢缝线钳", "short": "缝线钳", "slot": 1,
		"race": "relic", "trigger": "active", "cd": 4.0, "wait_cap": 0.0,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "38+03"},
		"clone_need": 0, "batch": 2,
		"tags": ["attack", "borrow_boost", "projectile"],
		"branch3": [["thick_needle_break", "粗针穿甲"], ["extend_borrow", "延长借窗"]],
		"branch5": [["echo_pressure", "副本加压"], ["needle_ward", "缝针回膜"]],
	},
	44: {
		"key": "off_twin_blood_gun", "name": "双管血铳", "short": "血铳", "slot": 1,
		"race": "heretic", "trigger": "active", "cd": 2.4, "wait_cap": 0.0,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "20+10"},
		"clone_need": 0, "batch": 2,
		"tags": ["attack", "projectile", "bleed"],
		"branch3": [["left_scatter", "左管散射"], ["right_snipe", "右管狙击"]],
		"branch5": [["swap_haste_back", "换管催背"], ["dual_break", "双发破甲"]],
	},

	# ==================== 躯干 (slot 2, 12 件) ====================
	4: {
		"key": "torso_boiler", "name": "双联高压锅炉", "short": "锅炉", "slot": 2,
		"race": "mech", "trigger": "active", "cd": 6.0, "wait_cap": 0.6,
		"source": {"chapter": "bell", "method": "normal", "host": "发条调律虫", "part_name": "调律锅炉"},
		"clone_need": 12, "batch": 0,
		"tags": ["attack", "aoe", "burn", "detonate_burn", "mech", "fire", "broadcast"],
		"branch3": [["boiler_focus", "聚爆单体"], ["boiler_embers", "全场余烬"]],
		"branch5": [["detonate_haste_back", "爆燃催背"], ["residual_ward", "余热补膜"]],
	},
	5: {
		"key": "torso_brood", "name": "寄生母巢胸腔", "short": "母巢", "slot": 2,
		"race": "insect", "trigger": "active", "cd": 5.5, "wait_cap": 0.0,
		"source": {"chapter": "furnace", "method": "normal", "host": "泵房圣母", "part_name": "母巢胸腔"},
		"clone_need": 15, "batch": 0,
		"tags": ["attack", "summon", "consume_nutrient", "brood"],
		"branch3": [["brood_leech", "寄生吸血"], ["brood_break", "破甲幼虫"]],
		"branch5": [["hatch_haste_arm", "孵化催手"], ["shell_to_ward", "卵壳化膜"]],
	},
	29: {
		"key": "torso_pain_heart", "name": "深渊痛觉圣心", "short": "痛觉心", "slot": 2,
		"race": "heretic", "trigger": "active", "cd": 5.0, "wait_cap": 0.0,
		"source": {"chapter": "furnace", "method": "normal", "host": "泵房圣母", "part_name": "痛觉泵心"},
		"clone_need": 15, "batch": 2,
		"tags": ["attack", "aoe", "self_dmg", "brand_hex", "true_dmg"],
		"branch3": [["hex_extend", "咒延长"], ["quake_break", "震波破韧"]],
		"branch5": [["self_dmg_haste_legs", "自损催腿"], ["backlash_ward", "反震回膜"]],
	},
	30: {
		"key": "torso_cryo_reactor", "name": "极寒液氮反应炉", "short": "液氮炉", "slot": 2,
		"race": "abyss", "trigger": "active", "cd": 5.8, "wait_cap": 0.0,
		"source": {"chapter": "spire", "method": "normal", "host": "盲眼司祭", "part_name": "液氮炉"},
		"clone_need": 15, "batch": 3,
		"tags": ["attack", "aoe", "frost", "overclock", "ward"],
		"branch3": [["cryo_trail", "寒潮留轨"], ["cryo_pillar", "单体冰柱"]],
		"branch5": [["freeze_haste_back", "冻结催背"], ["thin_ice_cleanse", "薄冰净化"]],
	},
	31: {
		"key": "torso_ichor_furnace", "name": "圣膏熔金胸炉", "short": "熔金炉", "slot": 2,
		"race": "sacred", "trigger": "active", "cd": 5.5, "wait_cap": 0.0,
		"source": {"chapter": "chamber", "method": "variant", "host": "律法执行官", "part_name": "熔金胸炉"},
		"clone_need": 12, "batch": 4,
		"tags": ["attack", "defense", "ward", "ichor", "consume_ichor", "true_dmg", "cdr"],
		"branch3": [["focus_judgement", "聚光审判"], ["split_rain", "分排降雨"]],
		"branch5": [["judge_haste_head", "审判催头"], ["spare_ichor_ward", "余膏回膜"]],
	},
	32: {
		"key": "torso_fission_spine", "name": "异端裂变脊柱", "short": "裂变脊", "slot": 2,
		"race": "relic", "trigger": "passive", "cd": 0.0, "wait_cap": 0.0,
		"source": {"chapter": "chamber", "method": "normal", "host": "半苏醒造物主", "part_name": "裂变脊柱"},
		"clone_need": 15, "batch": 4,
		"tags": ["passive", "dual_main_arm", "cdr"],
		"branch3": [["alt_haste", "轮替提速"], ["dual_strike", "双臂同击"]],
		"branch5": [["alt_ward", "交替补膜"], ["dual_pressure", "同击充压"]],
	},
	45: {
		"key": "torso_twin_gill_heart", "name": "双瓣鳃心", "short": "鳃心", "slot": 2,
		"race": "abyss", "trigger": "active", "cd": 2.6, "wait_cap": 0.0,
		"source": {"chapter": "reef", "method": "variant", "host": "修复母虫", "part_name": "双瓣修复腺"},
		"clone_need": 12, "batch": 1,
		"tags": ["attack", "defense", "ward", "aoe"],
		"branch3": [["deep_inhale_cleanse", "深吸净化"], ["water_blade_bleed", "水刃挂血"]],
		"branch5": [["inhale_haste_off", "吸气催副"], ["exhale_haste_back", "吐气催背"]],
	},
	46: {
		"key": "torso_rib_cannon", "name": "肋骨炮膛", "short": "肋炮", "slot": 2,
		"race": "beast", "trigger": "active", "cd": 3.6, "wait_cap": 0.0,
		"source": {"chapter": "reef", "method": "research", "host": "肉渠研究", "part_name": "清理蟹背甲+螳螂前镰"},
		"clone_need": 0, "batch": 1,
		"tags": ["attack", "projectile", "multihit"],
		"branch3": [["bone_rain_amp", "骨雨增幅"], ["heavy_spear_bleed", "重矛流血"]],
		"branch5": [["last_rib_head", "末骨催头"], ["break_drop_egg", "断甲留卵"]],
	},
	47: {
		"key": "torso_reverse_balance", "name": "逆转摆轮胸", "short": "摆轮胸", "slot": 2,
		"race": "mech", "trigger": "passive", "cd": 0.0, "wait_cap": 0.0,
		"source": {"chapter": "bell", "method": "research", "host": "骨钟研究", "part_name": "拆调律锅炉+通关骨钟"},
		"clone_need": 0, "batch": 1,
		"tags": ["passive", "cdr_overflow", "mech"],
		"branch3": [["store_longer", "长存余秒"], ["split_two_slots", "两槽分摊"]],
		"branch5": [["transfer_ward", "转钟补膜"], ["full_transfer_pressure", "满额充压"]],
	},
	48: {
		"key": "torso_symbiont_lung", "name": "共生菌肺", "short": "菌肺", "slot": 2,
		"race": "fungi", "trigger": "active", "cd": 4.8, "wait_cap": 0.0,
		"source": {"chapter": "spire", "method": "research", "host": "菌塔研究", "part_name": "登记菌母背腺+滤毒鳃"},
		"clone_need": 0, "batch": 3,
		"tags": ["defense", "ward", "blight", "aoe"],
		"branch3": [["thick_curtain", "厚幕"], ["spore_curtain_bleed", "孢幕带血"]],
		"branch5": [["shatter_haste_back", "膜裂催背"], ["expire_heal", "过期回血"]],
	},
	49: {
		"key": "torso_shunt_heart", "name": "分流隔膜心", "short": "分流心", "slot": 2,
		"race": "relic", "trigger": "active", "cd": 4.0, "wait_cap": 0.0,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "32+19"},
		"clone_need": 0, "batch": 4,
		"tags": ["support", "amp_slot", "pierce"],
		"branch3": [["lateral_shunt", "横向分流"], ["armor_shunt", "针对厚甲"]],
		"branch5": [["spent_haste_src", "用完催原槽"], ["empty_ward", "空放补膜"]],
	},
	50: {
		"key": "torso_molt_cocoon", "name": "蜕生茧腔", "short": "蜕生茧", "slot": 2,
		"race": "insect", "trigger": "active", "cd": 6.0, "wait_cap": 1.0,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "05+59"},
		"clone_need": 0, "batch": 2,
		"tags": ["defense", "ward", "molt", "counter"],
		"branch3": [["shatter_thorns", "碎茧带刺"], ["full_molt_heal", "完蜕治疗"]],
		"branch5": [["molt_haste_all", "蜕皮催全身"], ["crack_feed_egg", "茧裂喂卵"]],
	},

	# ==================== 头部 (slot 3, 12 件) ====================
	6: {
		"key": "head_compound_eye", "name": "复眼狙击颅冠", "short": "复眼", "slot": 3,
		"race": "beast", "trigger": "active", "cd": 4.5, "wait_cap": 0.0,
		"source": {"chapter": "bell", "method": "normal", "host": "钟楼监工", "part_name": "测距复眼"},
		"clone_need": 15, "batch": 0,
		"tags": ["attack", "mark", "heavy_break", "fire", "brood"],
		"branch3": [["multi_mark", "多点标记"], ["focus_break", "集中拆甲"]],
		"branch5": [["break_haste_main", "破甲催主"], ["mark_to_back", "标记传背"]],
	},
	33: {
		"key": "head_fire_control_prism", "name": "火控测距棱镜头", "short": "棱镜头", "slot": 3,
		"race": "mech", "trigger": "active", "cd": 4.2, "wait_cap": 0.5,
		"source": {"chapter": "bell", "method": "research", "host": "骨钟研究", "part_name": "登记秃鹫腐翼+替换蜂巢"},
		"clone_need": 0, "batch": 1,
		"tags": ["attack", "support", "burn", "projectile_amp", "mech"],
		"branch3": [["bounce_focus", "回弹聚焦"], ["lateral_fork", "横向分叉"]],
		"branch5": [["split_haste_torso", "分裂催胸"], ["beam_breach", "聚光破口"]],
	},
	34: {
		"key": "head_shriek_mask", "name": "尖啸圣骸面具", "short": "尖啸面", "slot": 3,
		"race": "relic", "trigger": "active", "cd": 5.0, "wait_cap": 1.0,
		"source": {"chapter": "spire", "method": "normal", "host": "盲眼司祭", "part_name": "尖啸面具"},
		"clone_need": 15, "batch": 3,
		"tags": ["attack", "aoe", "interrupt"],
		"branch3": [["loud_break", "强音裂甲"], ["echo_stasis", "余音麻痹"]],
		"branch5": [["interrupt_pressure", "断招充压"], ["shriek_overclock", "啸后超频"]],
	},
	35: {
		"key": "head_judgement_crown", "name": "冷金审判多瞳冠", "short": "审判冠", "slot": 3,
		"race": "sacred", "trigger": "active", "cd": 4.8, "wait_cap": 0.0,
		"source": {"chapter": "chamber", "method": "normal", "host": "律法执行官", "part_name": "审判多瞳"},
		"clone_need": 12, "batch": 4,
		"tags": ["attack", "fragile", "brand_judge", "true_dmg"],
		"branch3": [["short_ledger", "短账速清"], ["long_ledger", "长账蓄满"]],
		"branch5": [["settle_ichor", "清算产膏"], ["break_haste_back", "破韧催背"]],
	},
	51: {
		"key": "head_tide_ear_crown", "name": "听潮耳冠", "short": "耳冠", "slot": 3,
		"race": "abyss", "trigger": "reaction", "cd": 3.6, "wait_cap": 1.5,
		"source": {"chapter": "reef", "method": "variant", "host": "清理蟹", "part_name": "听潮触角"},
		"clone_need": 6, "batch": 1,
		"tags": ["reaction", "attack", "delay"],
		"branch3": [["spike_break", "尖刺穿甲"], ["short_chirp_aoe", "短鸣扩散"]],
		"branch5": [["delay_haste_off", "截招催盾"], ["spike_stasis", "声刺挂麻"]],
	},
	52: {
		"key": "head_blood_snout", "name": "嗅血裂吻", "short": "裂吻", "slot": 3,
		"race": "beast", "trigger": "active", "cd": 2.7, "wait_cap": 0.0,
		"source": {"chapter": "reef", "method": "research", "host": "肉渠研究", "part_name": "登记母虫触须+击败司闸官"},
		"clone_need": 0, "batch": 1,
		"tags": ["attack", "bleed", "execute", "heal_self"],
		"branch3": [["deep_bite", "深咬收割"], ["chase_bleed", "追杀传血"]],
		"branch5": [["kill_haste_legs", "击杀催腿"], ["sated_ward", "饱食补膜"]],
	},
	53: {
		"key": "head_slag_maw", "name": "炉渣吞口", "short": "炉渣口", "slot": 3,
		"race": "mech", "trigger": "active", "cd": 3.0, "wait_cap": 0.0,
		"source": {"chapter": "furnace", "method": "normal", "host": "沸血猎犬", "part_name": "吞渣兽颚"},
		"clone_need": 6, "batch": 2,
		"tags": ["attack", "projectile", "burn", "consume_burn", "mech"],
		"branch3": [["flame_sweep", "喷火扫排"], ["slag_pierce_ward", "炉弹穿盾"]],
		"branch5": [["eat_fire_back", "吞火催背"], ["spit_fire_pressure", "吐火蓄压"]],
	},
	54: {
		"key": "head_sewn_pain_hood", "name": "缝眼痛觉罩", "short": "痛觉罩", "slot": 3,
		"race": "heretic", "trigger": "active", "cd": 4.2, "wait_cap": 0.0,
		"source": {"chapter": "furnace", "method": "research", "host": "熔炉研究", "part_name": "登记猎犬兽颚+司祭输血针"},
		"clone_need": 0, "batch": 2,
		"tags": ["attack", "record_dmg", "mark"],
		"branch3": [["extend_window", "储痛延窗"], ["no_dmg_break", "无伤破甲"]],
		"branch5": [["open_eye_heal", "睁眼回血"], ["pain_haste_torso", "痛觉催胸"]],
	},
	55: {
		"key": "head_mycelial_eye", "name": "菌丝寄瞳", "short": "寄瞳", "slot": 3,
		"race": "fungi", "trigger": "passive", "cd": 0.0, "wait_cap": 0.0,
		"source": {"chapter": "spire", "method": "variant", "host": "神经菌母", "part_name": "寄瞳"},
		"clone_need": 12, "batch": 3,
		"tags": ["passive", "spread_debuff"],
		"branch3": [["same_row_spread", "同排跳传"], ["deep_extend", "深植延时"]],
		"branch5": [["spread_feed_egg", "传染喂卵"], ["extend_ward", "延时回膜"]],
	},
	56: {
		"key": "head_mirror_skull", "name": "镜面颅骨", "short": "镜颅", "slot": 3,
		"race": "relic", "trigger": "reaction", "cd": 6.0, "wait_cap": 0.0,
		"source": {"chapter": "chamber", "method": "research", "host": "心室研究", "part_name": "登记拟态体跪甲+模仿眼炮"},
		"clone_need": 0, "batch": 4,
		"tags": ["reaction", "defense", "reflect"],
		"branch3": [["kaleidoscope_split", "万花分光"], ["charge_break", "蓄光破甲"]],
		"branch5": [["mirror_followup", "镜像追击"], ["light_heal", "光能治疗"]],
	},
	57: {
		"key": "head_shell_beak", "name": "剥壳啄喙", "short": "啄喙", "slot": 3,
		"race": "insect", "trigger": "active", "cd": 2.8, "wait_cap": 0.0,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "01+59"},
		"clone_need": 0, "batch": 1,
		"tags": ["attack", "heavy_break", "ward"],
		"branch3": [["double_peck", "连啄"], ["thick_shell_chip", "厚甲取片"]],
		"branch5": [["break_haste_back", "啄破催背"], ["chip_haste_legs", "衔片催腿"]],
	},
	58: {
		"key": "head_echo_larynx", "name": "借声喉冠", "short": "借声冠", "slot": 3,
		"race": "relic", "trigger": "active", "cd": 4.0, "wait_cap": 0.0,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "34+03"},
		"clone_need": 0, "batch": 3,
		"tags": ["attack", "borrow_echo"],
		"branch3": [["amp_single", "强化单鸣"], ["wide_wave", "扩散声波"]],
		"branch5": [["echo_pressure", "复唱充压"], ["echo_haste_off", "借声催钳"]],
	},

	# ==================== 背部 (slot 4, 12 件) ====================
	7: {
		"key": "back_hive", "name": "六联发条蜂巢", "short": "蜂巢", "slot": 4,
		"race": "mech", "trigger": "active", "cd": 5.0, "wait_cap": 0.0,
		"source": {"chapter": "bell", "method": "variant", "host": "骨翼秃鹫", "part_name": "修会蜂巢"},
		"clone_need": 6, "batch": 0,
		"tags": ["attack", "projectile", "multihit", "burn", "mech", "fire", "brood"],
		"branch3": [["dense_break", "密集破甲"], ["row_sweep", "分排扫射"]],
		"branch5": [["last_shot_arm", "末弹催臂"], ["extra_shot_pressure", "余弹蓄压"]],
	},
	23: {
		"key": "back_homing_pod", "name": "多联追踪飞弹荚", "short": "飞弹荚", "slot": 4,
		"race": "mech", "trigger": "active", "cd": 5.5, "wait_cap": 0.0,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "07+06"},
		"clone_need": 0, "batch": 1,
		"tags": ["attack", "projectile", "multihit", "aoe", "mech"],
		"branch3": [["shrapnel_burn", "爆片挂火"], ["single_drill_missile", "单点钻弹"]],
		"branch5": [["splash_haste_head", "溅射催头"], ["lock_haste", "锁定加速"]],
	},
	24: {
		"key": "back_rot_wings", "name": "骨膜腐翼", "short": "腐翼", "slot": 4,
		"race": "insect", "trigger": "active", "cd": 4.8, "wait_cap": 0.4,
		"source": {"chapter": "bell", "method": "normal", "host": "骨翼秃鹫", "part_name": "腐翼"},
		"clone_need": 6, "batch": 1,
		"tags": ["attack", "aoe", "bleed", "consume_bleed", "heal_self", "cdr_main"],
		"branch3": [["light_skim", "保血轻掠"], ["heavy_skim", "耗血重掠"]],
		"branch5": [["full_leech_ward", "吸满成膜"], ["wing_feed_egg", "翼击喂卵"]],
	},
	25: {
		"key": "back_pustule_gland", "name": "脓泡腐囊背腺", "short": "腐囊腺", "slot": 4,
		"race": "fungi", "trigger": "active", "cd": 5.2, "wait_cap": 0.8,
		"source": {"chapter": "spire", "method": "normal", "host": "神经菌母", "part_name": "脓泡背腺"},
		"clone_need": 12, "batch": 3,
		"tags": ["attack", "aoe", "blight", "heal_self"],
		"branch3": [["blight_burst", "毒爆重伤"], ["carpet_extend", "菌毯续孢"]],
		"branch5": [["overheal_ward", "满疗产膜"], ["burst_haste_off", "爆后催鞭"]],
	},
	26: {
		"key": "back_frost_fin", "name": "极寒霜晶背鳍", "short": "霜晶鳍", "slot": 4,
		"race": "abyss", "trigger": "active", "cd": 5.0, "wait_cap": 0.8,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "13+68"},
		"clone_need": 0, "batch": 3,
		"tags": ["attack", "projectile", "aoe", "frost", "shatter"],
		"branch3": [["shatter_pierce", "碎冰穿排"], ["shard_focus", "碎片集火"]],
		"branch5": [["shatter_ward", "碎冰回膜"], ["crack_haste_head", "冰裂催头"]],
	},
	27: {
		"key": "back_sacred_wheel", "name": "圣光眼轮阵列", "short": "眼轮", "slot": 4,
		"race": "sacred", "trigger": "active", "cd": 4.5, "wait_cap": 0.0,
		"source": {"chapter": "chamber", "method": "normal", "host": "半苏醒造物主", "part_name": "圣光眼轮"},
		"clone_need": 15, "batch": 4,
		"tags": ["attack", "pierce", "ichor"],
		"branch3": [["focus_leader", "聚焦头目"], ["scatter_brand", "光散烙印"]],
		"branch5": [["beam_ward", "追炮补膜"], ["judge_haste_legs", "审判催腿"]],
	},
	28: {
		"key": "back_field_incubator", "name": "战地育婴背囊", "short": "育婴囊", "slot": 4,
		"race": "relic", "trigger": "progress", "cd": 0.0, "wait_cap": 0.0,
		"source": {"chapter": "chamber", "method": "research", "host": "心室研究", "part_name": "完成常规培养+击败造物主"},
		"clone_need": 0, "batch": 4,
		"tags": ["progress", "defense", "ward", "culture_boost"],
		"branch3": [["hatch_heavy", "破壳重击"], ["shell_thick_ward", "余壳厚膜"]],
		"branch5": [["hatch_haste_torso", "孵化催胸"], ["hatch_pressure", "破壳充压"]],
	},
	59: {
		"key": "back_crab_carapace", "name": "翻壳蟹背", "short": "蟹背", "slot": 4,
		"race": "insect", "trigger": "active", "cd": 4.6, "wait_cap": 0.6,
		"source": {"chapter": "reef", "method": "normal", "host": "清理蟹", "part_name": "翻壳背甲"},
		"clone_need": 6, "batch": 1,
		"tags": ["defense", "counter", "attack"],
		"branch3": [["shell_bounce", "弹壳跳击"], ["shell_thick", "合甲厚壳"]],
		"branch5": [["roll_haste_legs", "滚壳催腿"], ["block_feed_egg", "挡击养卵"]],
	},
	60: {
		"key": "back_siphon_tube", "name": "排液虹吸管", "short": "虹吸管", "slot": 4,
		"race": "abyss", "trigger": "active", "cd": 4.0, "wait_cap": 0.0,
		"source": {"chapter": "reef", "method": "variant", "host": "毒蟾", "part_name": "虹吸毒囊"},
		"clone_need": 6, "batch": 1,
		"tags": ["attack", "heal_self", "backrow"],
		"branch3": [["strong_siphon_cleanse", "强吸净毒"], ["burst_blight", "爆液挂孢"]],
		"branch5": [["heal_haste_head", "治愈催头"], ["spray_haste_legs", "喷射催腿"]],
	},
	61: {
		"key": "back_ember_chimney", "name": "余烬烟囱", "short": "烟囱", "slot": 4,
		"race": "mech", "trigger": "passive", "cd": 0.0, "wait_cap": 0.0,
		"source": {"chapter": "furnace", "method": "variant", "host": "血电哨兵", "part_name": "烟囱肩架"},
		"clone_need": 6, "batch": 2,
		"tags": ["passive", "burn", "mech"],
		"branch3": [["smoke_blight", "浓烟挂孢"], ["linger_burn", "延烧留火"]],
		"branch5": [["ignite_haste_torso", "点燃催胸"], ["ash_ward", "灰烬回膜"]],
	},
	62: {
		"key": "back_neural_jelly", "name": "神经浮伞", "short": "浮伞", "slot": 4,
		"race": "abyss", "trigger": "active", "cd": 5.4, "wait_cap": 0.0,
		"source": {"chapter": "spire", "method": "research", "host": "菌塔研究", "part_name": "登记神经鞭+菌塔休整通关"},
		"clone_need": 0, "batch": 3,
		"tags": ["support", "heal", "cdr", "ward"],
		"branch3": [["first_aid_pulse", "急救首跳"], ["tail_cleanse", "尾跳净化"]],
		"branch5": [["full_hp_overclock", "满血超频"], ["heal_ichor", "治疗产膏"]],
	},
	63: {
		"key": "back_pulse_wings", "name": "脉冲折翼", "short": "折翼", "slot": 4,
		"race": "sacred", "trigger": "active", "cd": 4.4, "wait_cap": 0.0,
		"source": {"chapter": "furnace", "method": "research", "host": "熔炉研究", "part_name": "拆哨兵臂刃+烟囱肩架"},
		"clone_need": 0, "batch": 2,
		"tags": ["attack", "aoe", "multihit"],
		"branch3": [["cross_pierce_ward", "交点穿盾"], ["wing_bleed", "翼刃流血"]],
		"branch5": [["cross_haste_arm", "双切催臂"], ["cross_brand", "交点烙印"]],
	},

	# ==================== 下肢 (slot 5, 12 件) ====================
	8: {
		"key": "legs_piston", "name": "弹簧撞桩腿", "short": "撞桩", "slot": 5,
		"race": "mech", "trigger": "active", "cd": 4.0, "wait_cap": 0.0,
		"source": {"chapter": "bell", "method": "normal", "host": "钟楼监工", "part_name": "落锤支腿"},
		"clone_need": 15, "batch": 0,
		"tags": ["attack", "burn", "delay", "mech", "fire", "cdr_main"],
		"branch3": [["double_stomp", "双桩震排"], ["land_ward", "落地护膜"]],
		"branch5": [["haste_to_back", "催臂转背"], ["stomp_pressure", "震火蓄压"]],
	},
	9: {
		"key": "legs_frog", "name": "筋腱蛙足", "short": "蛙足", "slot": 5,
		"race": "beast", "trigger": "active", "cd": 4.2, "wait_cap": 0.0,
		"source": {"chapter": "reef", "method": "normal", "host": "毒蟾", "part_name": "蹬跃后足"},
		"clone_need": 6, "batch": 0,
		"tags": ["attack", "bleed", "backrow", "brood", "reset_off"],
		"branch3": [["land_blight", "落地挂孢"], ["leap_chase", "蛙跃追击"]],
		"branch5": [["reset_to_head", "刷新转头"], ["land_ward", "落地补膜"]],
	},
	36: {
		"key": "legs_spider_steps", "name": "蛛皇多节步足", "short": "蛛皇足", "slot": 5,
		"race": "insect", "trigger": "active", "cd": 3.5, "wait_cap": 0.0,
		"source": {"chapter": "furnace", "method": "normal", "host": "蛛皇母机", "part_name": "多节步足"},
		"clone_need": 6, "batch": 2,
		"tags": ["attack", "multihit", "bleed", "heal_self", "cdr_main"],
		"branch3": [["sweep_steps", "横扫步足"], ["poke_blight", "连刺带孢"]],
		"branch5": [["corpse_haste_back", "踏尸催背"], ["eat_shell_molt", "食甲蜕壳"]],
	},
	37: {
		"key": "legs_hydraulic_anchor", "name": "液压锚定重足", "short": "锚定足", "slot": 5,
		"race": "mech", "trigger": "active", "cd": 4.4, "wait_cap": 0.0,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "08+22"},
		"clone_need": 0, "batch": 1,
		"tags": ["attack", "defense", "ward", "heavy_break", "mech"],
		"branch3": [["anchor_thick_ward", "稳足厚膜"], ["pile_heavy_break", "贯桩破韧"]],
		"branch5": [["followup_to_back", "追击转背"], ["break_overclock", "破甲超频"]],
	},
	64: {
		"key": "legs_burrow_hook", "name": "掘泥钩足", "short": "掘泥足", "slot": 5,
		"race": "beast", "trigger": "active", "cd": 3.6, "wait_cap": 0.0,
		"source": {"chapter": "reef", "method": "variant", "host": "血镰螳螂", "part_name": "掘泥后钩"},
		"clone_need": 6, "batch": 1,
		"tags": ["attack", "displace", "backrow", "heavy_break"],
		"branch3": [["double_hook", "双钩上挑"], ["spike_bleed", "地刺出血"]],
		"branch5": [["emerge_ward", "钻出补膜"], ["launch_haste_off", "顶飞催副"]],
	},
	65: {
		"key": "legs_flywheel_skate", "name": "飞轮滑足", "short": "滑足", "slot": 5,
		"race": "mech", "trigger": "active", "cd": 3.2, "wait_cap": 0.0,
		"source": {"chapter": "bell", "method": "variant", "host": "发条调律虫", "part_name": "腹侧飞轮"},
		"clone_need": 12, "batch": 1,
		"tags": ["attack", "aoe", "displace", "mech"],
		"branch3": [["double_skate", "双程滑斩"], ["wheel_burn", "轮刃点火"]],
		"branch5": [["wall_haste_torso", "撞墙催胸"], ["skate_pressure", "滑行蓄压"]],
	},
	66: {
		"key": "legs_branding_tarsus", "name": "烙铁跗足", "short": "烙铁足", "slot": 5,
		"race": "heretic", "trigger": "active", "cd": 3.8, "wait_cap": 0.0,
		"source": {"chapter": "furnace", "method": "variant", "host": "血泵司祭", "part_name": "烙铁跗足"},
		"clone_need": 12, "batch": 2,
		"tags": ["attack", "burn", "zone"],
		"branch3": [["wide_hot_zone", "火区扩大"], ["scorch_seal", "焦封再生"]],
		"branch5": [["move_haste_arm", "位移催手"], ["ember_ward", "余火补膜"]],
	},
	67: {
		"key": "legs_sucker_tendril", "name": "吸盘缠足", "short": "吸盘足", "slot": 5,
		"race": "abyss", "trigger": "active", "cd": 4.0, "wait_cap": 0.7,
		"source": {"chapter": "spire", "method": "normal", "host": "圣庭骨祭", "part_name": "吸盘足"},
		"clone_need": 6, "batch": 3,
		"tags": ["attack", "heal_self", "delay", "ward"],
		"branch3": [["deep_root_leech", "深根吸血"], ["entangle_stasis", "缠足挂麻"]],
		"branch5": [["drain_haste_head", "抽速催头"], ["overheal_ichor", "溢疗产膏"]],
	},
	68: {
		"key": "legs_frost_rail_fin", "name": "霜轨鳍足", "short": "霜轨足", "slot": 5,
		"race": "abyss", "trigger": "active", "cd": 3.7, "wait_cap": 0.0,
		"source": {"chapter": "spire", "method": "variant", "host": "圣庭骨祭", "part_name": "霜轨鳍"},
		"clone_need": 6, "batch": 3,
		"tags": ["attack", "aoe", "frost", "zone"],
		"branch3": [["long_rail", "长轨"], ["ice_blade_break", "冰刃破甲"]],
		"branch5": [["slide_haste_back", "滑冻催背"], ["rail_end_ward", "轨消补膜"]],
	},
	69: {
		"key": "legs_pilgrim_greaves", "name": "朝圣跪甲", "short": "跪甲", "slot": 5,
		"race": "sacred", "trigger": "active", "cd": 3.9, "wait_cap": 0.0,
		"source": {"chapter": "chamber", "method": "normal", "host": "圣骸拟态体", "part_name": "跪甲"},
		"clone_need": 6, "batch": 4,
		"tags": ["attack", "pierce", "ward_synergy"],
		"branch3": [["high_kick_break", "高踢裂甲"], ["land_brand", "落地挂印"]],
		"branch5": [["sweep_haste_off", "横斩催盾"], ["pierce_ichor", "穿排产膏"]],
	},
	70: {
		"key": "legs_refract_limbs", "name": "折光跃肢", "short": "折光肢", "slot": 5,
		"race": "relic", "trigger": "active", "cd": 5.0, "wait_cap": 0.8,
		"source": {"chapter": "chamber", "method": "variant", "host": "裂变天使", "part_name": "折光跃肢"},
		"clone_need": 6, "batch": 4,
		"tags": ["attack", "defense", "decoy", "backrow"],
		"branch3": [["decoy_extend", "残影延时"], ["phantom_break", "幻刺破韧"]],
		"branch5": [["decoy_haste_head", "替身催头"], ["phantom_heal", "幻刺回血"]],
	},
	71: {
		"key": "legs_recoil_pile", "name": "反冲桩足", "short": "反冲足", "slot": 5,
		"race": "mech", "trigger": "passive", "cd": 0.0, "wait_cap": 0.0,
		"source": {"chapter": "lab", "method": "blueprint", "host": "提纯台蓝图", "part_name": "36+08"},
		"clone_need": 0, "batch": 2,
		"tags": ["passive", "followup", "aoe", "mech"],
		"branch3": [["wave_pierce", "震波穿排"], ["quake_anti_ward", "震地碎盾"]],
		"branch5": [["stomp_haste_arm", "落桩催臂"], ["quake_ward", "震荡补膜"]],
	},
}

# 12 张实验室固定蓝图配方（§6.1）
const BLUEPRINTS := {
	14: {"chapter": "reef", "requires_ids": [9, 3], "catalysts": {"rot_gland": 2}, "desc": "以毒蟾组织包覆母虫触须"},
	57: {"chapter": "reef", "requires_ids": [1, 59], "catalysts": {"blood_crystal": 2}, "desc": "壳缘磨成啄喙"},
	16: {"chapter": "bell", "requires_ids": [11, 4], "catalysts": {"ember_slag": 3}, "desc": "撞锤弹簧改作抛射器"},
	23: {"chapter": "bell", "requires_ids": [7, 6], "catalysts": {"ember_slag": 3}, "desc": "让蜂巢读复眼锁定点"},
	37: {"chapter": "bell", "requires_ids": [8, 22], "catalysts": {"ember_slag": 2}, "desc": "桩腿长出钳形固定爪"},
	43: {"chapter": "furnace", "requires_ids": [38, 3], "catalysts": {"blood_crystal": 3}, "desc": "将借来的断肢暂时缝回"},
	44: {"chapter": "furnace", "requires_ids": [20, 10], "catalysts": {"blood_crystal": 2, "ember_slag": 1}, "desc": "血泵推弹、锯齿换管"},
	50: {"chapter": "furnace", "requires_ids": [5, 59], "catalysts": {"rot_gland": 2, "blood_crystal": 1}, "desc": "把卵室改造成蜕生茧"},
	71: {"chapter": "furnace", "requires_ids": [36, 8], "catalysts": {"ember_slag": 3}, "desc": "多节步足储存反冲"},
	26: {"chapter": "spire", "requires_ids": [13, 68], "catalysts": {"frost_core": 3}, "desc": "将霜轨结晶做成背鳍"},
	58: {"chapter": "spire", "requires_ids": [34, 3], "catalysts": {"frost_core": 2, "rot_gland": 1}, "desc": "把借招的振动存进声带"},
	49: {"chapter": "chamber", "requires_ids": [32, 19], "catalysts": {"ichor_gold": 2, "frost_core": 1}, "desc": "用脊柱分叉给指定招式供血"},
}

# 6 种触媒定义（§6.1）
const CATALYSTS := {
	"blood_crystal": {"name": "高凝血晶", "chapters": ["reef", "furnace"], "affinity": ["bleed", "frenzy"]},
	"rot_gland": {"name": "腐殖脓腺", "chapters": ["reef", "spire"], "affinity": ["blight", "nutrient"]},
	"ember_slag": {"name": "余烬炉渣", "chapters": ["bell", "furnace"], "affinity": ["burn", "mech"]},
	"frost_core": {"name": "凝霜深海核", "chapters": ["spire"], "affinity": ["frost", "stasis"]},
	"ichor_gold": {"name": "圣骸金膏", "chapters": ["chamber"], "affinity": ["ward", "ichor", "brand_judge"]},
	"aberrant_fluid": {"name": "禁忌畸变液", "chapters": ["rift", "high_pressure"], "affinity": ["aberrant", "chaos"]},
}

# 统一追猎/掉落表（§5.3，50 个可拆基础动作，25 种宿主 × 2 部位）
# room_constraint: "normal"（A/B/C/D/F）| "elite"（G）| "boss"（H）
const HUNT_TABLE := [
	# Ⅰ 泄压肉渠
	{"chapter": "reef", "host": "血镰螳螂", "room": "normal", "socket": "arm_socket", "normal_id": 1, "variant_id": 64},
	{"chapter": "reef", "host": "清理蟹", "room": "normal", "socket": "back_socket", "normal_id": 59, "variant_id": 51},
	{"chapter": "reef", "host": "毒蟾", "room": "normal", "socket": "leg_socket", "normal_id": 9, "variant_id": 60},
	{"chapter": "reef", "host": "修复母虫", "room": "elite", "socket": "off_socket", "normal_id": 3, "variant_id": 45},
	{"chapter": "reef", "host": "铆骨司闸官", "room": "boss", "socket": "boss_dual", "normal_id": 0, "variant_id": 2},
	# Ⅱ 骨钟工坊
	{"chapter": "bell", "host": "齿轮盾卫", "room": "normal", "socket": "off_socket", "normal_id": 22, "variant_id": 40},
	{"chapter": "bell", "host": "撞锤傀儡", "room": "normal", "socket": "arm_socket", "normal_id": 11, "variant_id": 39},
	{"chapter": "bell", "host": "骨翼秃鹫", "room": "normal", "socket": "back_socket", "normal_id": 24, "variant_id": 7},
	{"chapter": "bell", "host": "发条调律虫", "room": "elite", "socket": "torso_socket", "normal_id": 4, "variant_id": 65},
	{"chapter": "bell", "host": "钟楼监工", "room": "boss", "socket": "boss_dual", "normal_id": 8, "variant_id": 6},
	# Ⅲ 炼血熔炉
	{"chapter": "furnace", "host": "沸血猎犬", "room": "normal", "socket": "head_socket", "normal_id": 53, "variant_id": 18},
	{"chapter": "furnace", "host": "血电哨兵", "room": "normal", "socket": "arm_socket", "normal_id": 10, "variant_id": 61},
	{"chapter": "furnace", "host": "蛛皇母机", "room": "normal", "socket": "leg_socket", "normal_id": 36, "variant_id": 38},
	{"chapter": "furnace", "host": "血泵司祭", "room": "elite", "socket": "off_socket", "normal_id": 20, "variant_id": 66},
	{"chapter": "furnace", "host": "泵房圣母", "room": "boss", "socket": "boss_dual", "normal_id": 29, "variant_id": 5},
	# Ⅳ 灵视菌塔
	{"chapter": "spire", "host": "盲视菌卫", "room": "normal", "socket": "arm_socket", "normal_id": 13, "variant_id": 41},
	{"chapter": "spire", "host": "深海电母", "room": "normal", "socket": "off_socket", "normal_id": 19, "variant_id": 15},
	{"chapter": "spire", "host": "圣庭骨祭", "room": "normal", "socket": "leg_socket", "normal_id": 67, "variant_id": 68},
	{"chapter": "spire", "host": "神经菌母", "room": "elite", "socket": "back_socket", "normal_id": 25, "variant_id": 55},
	{"chapter": "spire", "host": "盲眼司祭", "room": "boss", "socket": "boss_dual", "normal_id": 34, "variant_id": 30},
	# Ⅴ 造物主心室
	{"chapter": "chamber", "host": "裂变天使", "room": "normal", "socket": "arm_socket", "normal_id": 17, "variant_id": 70},
	{"chapter": "chamber", "host": "黄金齿轮卫", "room": "normal", "socket": "off_socket", "normal_id": 21, "variant_id": 42},
	{"chapter": "chamber", "host": "圣骸拟态体", "room": "normal", "socket": "leg_socket", "normal_id": 69, "variant_id": 12},
	{"chapter": "chamber", "host": "律法执行官", "room": "elite", "socket": "head_socket", "normal_id": 35, "variant_id": 31},
	{"chapter": "chamber", "host": "半苏醒造物主", "room": "boss", "socket": "boss_dual", "normal_id": 27, "variant_id": 32},
]

# 三套体架默认槽位挂点规范（520-unit 局部坐标，供 diver.gd 与回归校验共读）
const SKELETON_MOUNTS := {
	"humanoid": {
		0: {"anchor": Vector2(49, -309), "axis": Vector2(1, 0), "scale": 1.0},
		1: {"anchor": Vector2(-45, -307), "axis": Vector2(1, 0.2), "scale": 1.0},
		2: {"anchor": Vector2(22, -270), "axis": Vector2(1, 0), "scale": 1.0},
		3: {"anchor": Vector2(41, -401), "axis": Vector2(1, 0), "scale": 1.0},
		4: {"anchor": Vector2(-87, -280), "axis": Vector2(0.8, -0.6), "scale": 1.0},
		5: {"anchor": Vector2(38, -57), "axis": Vector2(1, 0), "scale": 1.0},
	},
	"crawler": {
		0: {"anchor": Vector2(63, -301), "axis": Vector2(1, 0), "scale": 1.0},
		1: {"anchor": Vector2(-31, -299), "axis": Vector2(1, 0.2), "scale": 1.0},
		2: {"anchor": Vector2(36, -262), "axis": Vector2(1, 0), "scale": 1.0},
		3: {"anchor": Vector2(55, -393), "axis": Vector2(1, 0), "scale": 1.0},
		4: {"anchor": Vector2(-73, -272), "axis": Vector2(0.8, -0.6), "scale": 1.0},
		5: {"anchor": Vector2(8, -138), "axis": Vector2(1, 0), "scale": 0.95},
	},
	"hover": {
		0: {"anchor": Vector2(68, -328), "axis": Vector2(1, 0), "scale": 0.98},
		1: {"anchor": Vector2(-56, -318), "axis": Vector2(1, 0.1), "scale": 0.95},
		2: {"anchor": Vector2(6, -296), "axis": Vector2(1, 0), "scale": 0.98},
		3: {"anchor": Vector2(18, -424), "axis": Vector2(1, 0), "scale": 0.96},
		4: {"anchor": Vector2(-74, -338), "axis": Vector2(0.8, -0.6), "scale": 1.0},
		5: {"anchor": Vector2(12, -156), "axis": Vector2(1, 0.25), "scale": 0.92},
	},
}

static func has_id(id: int) -> bool:
	return DEFINITIONS.has(id)

static func get_def(id: int) -> Dictionary:
	return DEFINITIONS.get(id, {})

static func all_ids() -> Array:
	var out: Array = []
	for i in range(72):
		if DEFINITIONS.has(i):
			out.append(i)
	return out

static func enabled_ids(max_batch: int = -1) -> Array:
	var out: Array = []
	for i in range(72):
		if not DEFINITIONS.has(i):
			continue
		if max_batch < 0:
			if i in ENABLED_IDS:
				out.append(i)
		elif int(DEFINITIONS[i].batch) <= max_batch:
			out.append(i)
	return out

static func is_enabled(id: int, max_batch: int = -1) -> bool:
	if not DEFINITIONS.has(id):
		return false
	if max_batch < 0:
		return id in ENABLED_IDS
	return int(DEFINITIONS[id].batch) <= max_batch

static func slot_of(id: int) -> int:
	if not DEFINITIONS.has(id):
		return -1
	return int(DEFINITIONS[id].slot)

static func name_of(id: int) -> String:
	if not DEFINITIONS.has(id):
		return "未知器官"
	return str(DEFINITIONS[id].name)

static func short_of(id: int) -> String:
	if not DEFINITIONS.has(id):
		return "未知"
	return str(DEFINITIONS[id].short)

static func key_of(id: int) -> String:
	if not DEFINITIONS.has(id):
		return ""
	return str(DEFINITIONS[id].key)

static func cd_of(id: int) -> float:
	if not DEFINITIONS.has(id):
		return 4.0
	return float(DEFINITIONS[id].cd)

static func cd_cs(id: int) -> int:
	return roundi(cd_of(id) * 100.0)

static func trigger_of(id: int) -> String:
	if not DEFINITIONS.has(id):
		return "active"
	return str(DEFINITIONS[id].trigger)

static func race_of(id: int) -> String:
	if not DEFINITIONS.has(id):
		return "mech"
	return str(DEFINITIONS[id].race)

static func tags_of(id: int) -> Array:
	if not DEFINITIONS.has(id):
		return []
	return DEFINITIONS[id].tags

static func has_tag(id: int, tag: String) -> bool:
	if not DEFINITIONS.has(id):
		return false
	return tag in DEFINITIONS[id].tags

static func clone_need(id: int) -> int:
	if not DEFINITIONS.has(id):
		return 6
	return int(DEFINITIONS[id].clone_need)

static func slot_ids(slot: int) -> Array:
	var out: Array = []
	for i in range(72):
		if DEFINITIONS.has(i) and int(DEFINITIONS[i].slot) == slot:
			out.append(i)
	return out

static func mount_of(id: int, skeleton: String = "humanoid") -> Dictionary:
	var sk := skeleton if SKELETON_MOUNTS.has(skeleton) else "humanoid"
	var slot := slot_of(id)
	if slot < 0:
		slot = 0
	return SKELETON_MOUNTS[sk][slot]

static func hunt_entry_for(drop_id: int) -> Dictionary:
	for row in HUNT_TABLE:
		if int(row.normal_id) == drop_id:
			return {"chapter": row.chapter, "host": row.host, "room": row.room, "socket": row.socket, "is_variant": false, "drop_id": drop_id}
		if int(row.variant_id) == drop_id:
			return {"chapter": row.chapter, "host": row.host, "room": row.room, "socket": row.socket, "is_variant": true, "drop_id": drop_id}
	return {}

static func build_legacy_parts() -> Array:
	var out: Array = []
	for i in range(72):
		out.append(key_of(i))
	return out

static func build_legacy_names() -> Array:
	var out: Array = []
	for i in range(72):
		out.append(name_of(i))
	return out

static func build_legacy_shorts() -> Array:
	var out: Array = []
	for i in range(72):
		out.append(short_of(i))
	return out

static func build_legacy_slot_of() -> Array:
	var out: Array = []
	for i in range(72):
		out.append(slot_of(i))
	return out

static func build_legacy_cd() -> Array:
	var out: Array = []
	for i in range(72):
		out.append(cd_of(i))
	return out

static func build_legacy_cd_cs() -> Array:
	var out: Array = []
	for i in range(72):
		out.append(cd_cs(i))
	return out
