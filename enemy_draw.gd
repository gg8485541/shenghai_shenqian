extends RefCounted
# 只读模块化怪物拆件渲染器（承接 docs/10 §5.3、docs/12、docs/13 与已拍板 4 套 rig 样板）
# 不修改战斗状态、冷却、耐久或掉落；统一按底盘 -> 器官/断口 -> 遮缝领口 -> 阵营变异/特性叠层绘制。

const ROOT := "res://art/rigs/"
const PartVfx := preload("res://part_vfx.gd")

# 阵营叠层图集区域（来自 docs/shared-kit-v1/kit.js，图集原像素 [x, y, w, h]）
const FACTION_REGIONS := {
	"brass_order": {"atlas": "shared/atlas.png", "crest": Rect2(12, 5, 390, 433), "cap": Rect2(12, 444, 390, 452), "seam": Rect2(0, 937, 411, 270), "color": Color("efb35e")},
	"rot_garden": {"atlas": "shared/atlas.png", "crest": Rect2(411, 5, 418, 433), "cap": Rect2(422, 444, 407, 480), "seam": Rect2(414, 937, 417, 272), "color": Color("59e5db")},
	"bone_court": {"atlas": "shared/atlas.png", "crest": Rect2(831, 0, 423, 438), "cap": Rect2(840, 445, 412, 455), "seam": Rect2(837, 937, 417, 270), "color": Color("ffebad")},
	"brood_hive": {"atlas": "shared/atlas-b.png", "crest": Rect2(24, 8, 396, 417), "cap": Rect2(6, 426, 395, 479), "seam": Rect2(0, 912, 415, 304), "color": Color("ffb636")},
	"heretic_lab": {"atlas": "shared/atlas-b.png", "crest": Rect2(437, 0, 397, 428), "cap": Rect2(410, 430, 426, 475), "seam": Rect2(417, 910, 411, 298), "color": Color("ff6245")},
	"deep_abyss": {"atlas": "shared/atlas-b.png", "crest": Rect2(834, 0, 420, 425), "cap": Rect2(842, 425, 406, 480), "seam": Rect2(829, 910, 425, 315), "color": Color("69caff")},
}

# 共享通用臂器图集（art/rigs/shared/shared_arms.png，1536x1024）
const SHARED_ARM_REGIONS := {
	"saw": {"rect": Rect2(28, 8, 672, 498), "pivot": Vector2(588, 187)},
	"bell": {"rect": Rect2(778, 12, 753, 488), "pivot": Vector2(657, 176)},
	"hook": {"rect": Rect2(10, 517, 733, 500), "pivot": Vector2(645, 116)},
	"lash": {"rect": Rect2(757, 534, 779, 467), "pivot": Vector2(691, 111)},
}

# 共享通用器官图集（art/rigs/shared/shared_organs.png，1536x1024）
const SHARED_ORGAN_REGIONS := {
	"wing": {"rect": Rect2(15, 0, 495, 472), "pivot": Vector2(56, 415)},
	"wing_base": {"rect": Rect2(515, 183, 504, 254), "pivot": Vector2(252, 176)},
	"eye": {"rect": Rect2(1080, 4, 414, 466), "pivot": Vector2(206, 433)},
	"venom": {"rect": Rect2(12, 505, 489, 465), "pivot": Vector2(260, 411)},
	"gland": {"rect": Rect2(515, 488, 505, 487), "pivot": Vector2(238, 435)},
	"clock": {"rect": Rect2(1060, 476, 449, 519), "pivot": Vector2(226, 471)},
}

# 肉渠拆分底盘与原生部位图集（res://art/reef/enemies.png，1344x756）
const REEF_BODY_REGIONS := [
	Rect2(23, 57, 301, 302),
	Rect2(345, 139, 318, 207),
	Rect2(682, 95, 315, 263),
	Rect2(1034, 44, 288, 309),
]
const REEF_LIMB_REGIONS := [
	Rect2(29, 453, 286, 256),
	Rect2(352, 471, 306, 195),
	Rect2(711, 454, 260, 240),
	Rect2(1071, 433, 221, 282),
]

const CHAMBER_BG := "res://art/chamber/ventricle.png"
const CREATOR_BODY := "res://art/chamber/creator.png"
const CREATOR_ATLAS := "res://art/chamber/regalia.png"
const CREATOR_ARMS := {
	"mech":{"organ":Rect2(10,0,617,620),"pivot":Vector2(553,70),"size":1.06},
	"bio":{"organ":Rect2(631,0,623,626),"pivot":Vector2(1183,69),"size":1.08},
	"sacred":{"organ":Rect2(0,628,627,626),"pivot":Vector2(556,699),"size":1.12},
}
const CREATOR_HEART := {"organ":Rect2(644,633,598,615),"pivot":Vector2(939,939),"size":0.36}
const CREATOR_PIVOT := Vector2(512,1518)
const CREATOR_SHOULDER := Vector2(254,461)-CREATOR_PIVOT
const CREATOR_CHEST := Vector2(549,471)-CREATOR_PIVOT
const CREATOR_PALM := Vector2(605,883)-CREATOR_PIVOT
const ANGEL_ATLAS := "res://art/chamber/angel.png"
const ANGEL_BODY := {"organ":Rect2(201,0,204,624), "pivot":Vector2(300,304), "size":0.335}
const ANGEL_WING := {"organ":Rect2(625,2,620,617), "pivot":Vector2(688,550), "size":0.205}
const ANGEL_STUMP := {"organ":Rect2(120,699,386,508), "pivot":Vector2(310,902), "size":0.094}
const ANGEL_HALO := {"organ":Rect2(629,625,625,629), "pivot":Vector2(941,930), "size":0.173}
const ANGEL_HINGE := Vector2(20,-32)
const CHAMBER_COURT_ATLAS := "res://art/chamber/court.png"
const CHAMBER_COURT_RIGS := {
	1: {"body": Rect2(129, 38, 599, 1086), "center": Vector2(428, 581), "scale": 0.23,
		"organ": Rect2(113, 1158, 615, 452), "pivot": Vector2(640, 1320), "size": 0.24},
	2: {"body": Rect2(891, 62, 705, 1061), "center": Vector2(1243, 592), "scale": 0.23,
		"organ": Rect2(889, 1186, 734, 408), "pivot": Vector2(1545, 1340), "size": 0.24},
	3: {"body": Rect2(1823, 13, 552, 1098), "center": Vector2(2099, 562), "scale": 0.23,
		"organ": Rect2(1846, 1143, 464, 494), "pivot": Vector2(2078, 1390), "size": 0.21},
}
const ENDLESS_BG := "res://art/endless/abyss_bg.png"
const SOVEREIGN_ATLAS := "res://art/endless/sovereign.png"
const VARIANT_BOSS_SPECS := {
	"abyssal_whale": {
		"atlas": "res://art/bosses/abyssal_whale.png",
		"body": Rect2(56, 47, 683, 681),
		"part4": Rect2(779, 48, 487, 364),
		"part5": Rect2(758, 451, 246, 270),
		"stump": Rect2(1029, 395, 267, 323),
		"scale": 0.68,
		"p4_off": Vector2(-128, -238),
		"p5_off": Vector2(42, -315),
		"color": Color("4ce8e0"),
	},
	"iron_lung": {
		"atlas": "res://art/bosses/iron_lung.png",
		"body": Rect2(138, 0, 530, 737),
		"part4": Rect2(679, 73, 587, 262),
		"part5": Rect2(666, 389, 312, 300),
		"stump": Rect2(990, 405, 314, 266),
		"scale": 0.68,
		"p4_off": Vector2(-118, -285),
		"p5_off": Vector2(-24, -225),
		"color": Color("ff7a3c"),
	},
	"thousand_eye": {
		"atlas": "res://art/bosses/thousand_eye.png",
		"body": Rect2(54, 97, 656, 547),
		"part4": Rect2(729, 67, 570, 327),
		"part5": Rect2(709, 392, 318, 314),
		"stump": Rect2(1063, 440, 237, 268),
		"scale": 0.72,
		"p4_off": Vector2(-132, -278),
		"p5_off": Vector2(18, -252),
		"color": Color("a6ff5e"),
	},
	"janus_split": {
		"atlas": "res://art/bosses/janus_split.png",
		"body": Rect2(34, 28, 651, 715),
		"part4": Rect2(769, 29, 484, 342),
		"part5": Rect2(685, 413, 349, 305),
		"stump": Rect2(1027, 435, 285, 288),
		"scale": 0.68,
		"p4_off": Vector2(-95, -285),
		"p5_off": Vector2(88, -250),
		"color": Color("b88cff"),
	},
	"rogue_sculptor": {
		"atlas": "res://art/bosses/rogue_sculptor.png",
		"body": Rect2(39, 42, 539, 696),
		"part4": Rect2(581, 26, 734, 316),
		"part5": Rect2(634, 400, 291, 326),
		"stump": Rect2(974, 415, 321, 311),
		"scale": 0.68,
		"p4_off": Vector2(-128, -298),
		"p5_off": Vector2(72, -310),
		"color": Color("ff5c72"),
	},
	"black_lotus": {
		"atlas": "res://art/bosses/black_lotus.png",
		"body": Rect2(147, 31, 452, 705),
		"part4": Rect2(648, 50, 604, 414),
		"part5": Rect2(634, 367, 348, 355),
		"stump": Rect2(1044, 412, 225, 307),
		"scale": 0.68,
		"p4_off": Vector2(-126, -285),
		"p5_off": Vector2(-12, -238),
		"color": Color("5ef0a8"),
	},
}
const SOVEREIGN_LAYERS := ["res://art/endless/depth/mantle.png","res://art/endless/depth/armor.png","res://art/endless/depth/crown.png"]
const WARDEN_LAYERS := ["res://art/gate/depth/warden_back.png","res://art/gate/depth/warden_carapace.png","res://art/gate/depth/warden_front.png"]
const OVERSEER_LAYERS := ["res://art/bell/depth/overseer_back.png","res://art/bell/depth/overseer_torso.png","res://art/bell/depth/overseer_front.png"]
const MATRON_LAYERS := ["res://art/furnace/depth/matron_back.png","res://art/furnace/depth/matron_skirt.png","res://art/furnace/depth/matron_front.png"]
const PRIEST_LAYERS := ["res://art/spire/depth/priest_back.png","res://art/spire/depth/priest_torso.png","res://art/spire/depth/priest_front.png"]
const SOVEREIGN_HALO := {"organ":Rect2(188,80,420,167),"pivot":Vector2(398,165),"size":0.34}
const SOVEREIGN_HEAD := {"organ":Rect2(284,6,196,400),"pivot":Vector2(374,350),"size":0.34}
const SOVEREIGN_BODY := {"organ": Rect2(36, 13, 794, 1621), "pivot": Vector2(433, 1520), "size": 0.34}
const SOVEREIGN_ARM := {"organ": Rect2(833, 76, 1656, 677), "pivot": Vector2(2406, 380), "size": 0.22}
const SOVEREIGN_CORE := {"organ": Rect2(872, 855, 792, 752), "pivot": Vector2(1197, 1244), "size": 0.097}
const SOVEREIGN_STUMP := {"organ": Rect2(1721, 914, 670, 679), "pivot": Vector2(2056, 1253), "size": 0.14}
# 画面左侧已有细臂，空肩窝在右侧。挂点相对躯干脚底。
const SOVEREIGN_JOINTS := [(Vector2(650,491)-Vector2(433,1520))*0.34,
	(Vector2(334,501)-Vector2(433,1520))*0.34]
const ARM_AIM := Vector2(-244,0)
const MUTATION_ICONS_A := "res://art/mutations/icons_a.png"
const MUTATION_ICONS_B := "res://art/mutations/icons_b.png"
const MUTATION_FRAMES := "res://art/mutations/card_frames.png"
const MUTATION_ICON_REGIONS := {
	"mut_ember_spill": {"atlas": MUTATION_ICONS_A, "rect": Rect2(37, 75, 603, 574)},
	"mut_blood_siphon": {"atlas": MUTATION_ICONS_A, "rect": Rect2(797, 50, 470, 597)},
	"mut_spore_bloom": {"atlas": MUTATION_ICONS_A, "rect": Rect2(1427, 46, 544, 609)},
	"mut_stasis_snap": {"atlas": MUTATION_ICONS_A, "rect": Rect2(29, 722, 630, 624)},
	"mut_ward_echo": {"atlas": MUTATION_ICONS_A, "rect": Rect2(697, 727, 656, 609)},
	"mut_sync_surge": {"atlas": MUTATION_ICONS_A, "rect": Rect2(1415, 734, 584, 593)},
	"mut_graft_surge": {"atlas": MUTATION_ICONS_A, "rect": Rect2(43, 1411, 608, 604)},
	"mut_shell_shatter": {"atlas": MUTATION_ICONS_A, "rect": Rect2(730, 1413, 586, 588)},
	"mut_molt_reflex": {"atlas": MUTATION_ICONS_A, "rect": Rect2(1424, 1412, 571, 600)},
	"mut_backrow_pierce": {"atlas": MUTATION_ICONS_B, "rect": Rect2(67, 68, 549, 559)},
	"mut_field_suture": {"atlas": MUTATION_ICONS_B, "rect": Rect2(759, 78, 539, 536)},
	"mut_poise_execute": {"atlas": MUTATION_ICONS_B, "rect": Rect2(1433, 70, 542, 562)},
	"mut_pact_overload": {"atlas": MUTATION_ICONS_B, "rect": Rect2(50, 753, 587, 546)},
	"mut_pact_greed": {"atlas": MUTATION_ICONS_B, "rect": Rect2(737, 750, 565, 546)},
	"mut_pact_bloodclock": {"atlas": MUTATION_ICONS_B, "rect": Rect2(1500, 736, 409, 571)},
	"mut_pact_incubate": {"atlas": MUTATION_ICONS_B, "rect": Rect2(135, 1419, 438, 577)},
	"mut_pact_glass": {"atlas": MUTATION_ICONS_B, "rect": Rect2(754, 1421, 568, 562)},
	"mut_pact_reclaim": {"atlas": MUTATION_ICONS_B, "rect": Rect2(1413, 1419, 574, 563)},
}
const MUTATION_FRAME_REGIONS := {
	"catalyst": Rect2(82, 242, 725, 1185),
	"tactic": Rect2(883, 238, 730, 1193),
	"pact": Rect2(1667, 215, 770, 1237),
}
const FOUNDRY_BG := "res://art/furnace/foundry.png"
const PUMP_ATLAS := "res://art/furnace/pumps.png"
const PUMP_BODY := Rect2(50,2,395,507)
const PUMP_GLAND := {"organ":Rect2(547,30,439,434), "pivot":Vector2(766,269), "size":0.17}
const MATRON_HEART := {"organ":Rect2(1108,2,338,505), "pivot":Vector2(1272,267), "size":0.42}
const PUMP_SOCKET := {"organ":Rect2(39,519,430,491), "pivot":Vector2(253,757), "size":0.34}
const RUPTURE := {"organ":Rect2(529,580,463,418), "pivot":Vector2(906,730), "size":0.46}
const FIRE_BUD := {"organ":Rect2(1138,523,300,497), "pivot":Vector2(1291,846), "size":0.47}

# 菌塔独立场景、精英编队和盲眼司祭。
const SPIRE_ATLAS := "res://art/spire/choir.png"
const SPIRE_BG := "res://art/spire/cathedral.png"
const PRIEST_BODY := "res://art/spire/body.png"
const PRIEST_CROWN := "res://art/spire/crown.png"
const PRIEST_LUNG := "res://art/spire/lung.png"
const PRIEST_BUD := "res://art/spire/bud.png"
const PRIEST_JOINTS := [Vector2(-44.1,-395.64), Vector2(-0.42,-316.26)]
const SPIRE_IDS := ["ch_fungal_guard", "ch_medusa", "ch_sacred_seraph", "ch_mycelium"]
# 图集坐标，部件绕自己的根部转动。电触在伞盖后方，盾、法杖和菌囊在前方。
const SPIRE_RIGS := [
	{"body":Rect2(4,10,382,475), "center":Vector2(200,247), "scale":0.53,
	 "organ":Rect2(400,45,370,395), "pivot":Vector2(586,240), "size":0.34},
	{"body":Rect2(777,96,376,297), "center":Vector2(960,287), "scale":0.50,
	 "organ":Rect2(1160,8,360,489), "pivot":Vector2(1427,42), "size":0.31},
	{"body":Rect2(2,523,399,492), "center":Vector2(199,758), "scale":0.44,
	 "organ":Rect2(492,513,169,502), "pivot":Vector2(579,761), "size":0.40},
	{"body":Rect2(733,511,420,505), "center":Vector2(944,748), "scale":0.43,
	 "organ":Rect2(1168,518,360,477), "pivot":Vector2(1364,540), "size":0.224},
]

# 骨钟拆件图集。中心及关节均使用图集绝对像素，击退和蓄力共用同一变换。
const BELL_ATLAS := "res://art/bell/split.png"
const BELL_RIGS := [
	{"body": Rect2(389, 46, 352, 427), "center": Vector2(532, 260), "scale": 0.59,
	 "organ": Rect2(30, 68, 315, 377), "pivot": Vector2(190, 254), "size": 0.36},
	{"body": Rect2(1172, 24, 350, 452), "center": Vector2(1298, 250), "scale": 0.56,
	 "organ": Rect2(784, 158, 356, 201), "pivot": Vector2(1113, 264), "size": 0.30},
	{"body": Rect2(389, 615, 376, 337), "center": Vector2(578, 753), "scale": 0.64,
	 "organ": Rect2(3, 574, 373, 371), "pivot": Vector2(20, 909), "size": 0.36},
	{"body": Rect2(1141, 581, 393, 419), "center": Vector2(1336, 774), "scale": 0.55,
	 "organ": Rect2(795, 596, 299, 303), "pivot": Vector2(944, 747), "size": 0.26},
]

# 10 号方案首轮 10 套非首领底盘权威清单
const FIRST_ROUND_10 := [
	"ch_mantis", "ch_crab", "ch_toad", "ch_brood",
	"ch_gear_guard", "ch_golem", "ch_vulture", "ch_tuner",
	"ch_abyss_hound", "ch_sacred_seraph",
]

# 统一底盘登记表（10 套首轮 + 已接入的哨兵、蛛皇）
# art_mode: full_rig | split_atlas
const CHASSIS_SPECS := {
	"ch_mantis": {
		"name": "血镰螳螂",
		"art_mode": "split_atlas",
		"independent_socket": true,
		"socket_type": "arm_socket",
		"body_asset": "res://art/reef/enemies.png",
		"native_limb_asset": "res://art/reef/enemies.png",
		"stump_asset": "sentinel/arm_stump.png",
		"skill_origin_local": Vector2(-78, 12),
		"stump_local": Vector2(-52, 12),
		"crest_local": Vector2(18, -86),
		"cap_local": Vector2(-26, -10),
		"seam_local": Vector2(-52, 12),
	},
	"ch_crab": {
		"name": "清理蟹",
		"art_mode": "full_rig",
		"independent_socket": true,
		"socket_type": "back_socket",
		"body_asset": "crab/torso.png",
		"native_limb_asset": "crab/shell.png",
		"stump_asset": "crab/socket.png",
		"skill_origin_local": Vector2(-62, -26),
		"stump_local": Vector2(14, -40),
		"crest_local": Vector2(14, -56),
		"cap_local": Vector2(40, -18),
		"seam_local": Vector2(14, -40),
	},
	"ch_toad": {
		"name": "囊兽毒蟾",
		"art_mode": "split_atlas",
		"independent_socket": true,
		"socket_type": "gland_head_socket",
		"body_asset": "res://art/reef/enemies.png",
		"native_limb_asset": "res://art/reef/enemies.png",
		"stump_asset": "crab/socket.png",
		"skill_origin_local": Vector2(-72, -32),
		"stump_local": Vector2(24, -50),
		"crest_local": Vector2(18, -74),
		"cap_local": Vector2(-20, -24),
		"seam_local": Vector2(24, -50),
	},
	"ch_brood": {
		"name": "修复母虫",
		"art_mode": "split_atlas",
		"independent_socket": true,
		"socket_type": "gland_head_socket",
		"body_asset": "res://art/reef/enemies.png",
		"native_limb_asset": "res://art/reef/enemies.png",
		"stump_asset": "crab/socket.png",
		"skill_origin_local": Vector2(-58, 4),
		"stump_local": Vector2(15, 7),
		"crest_local": Vector2(8, -88),
		"cap_local": Vector2(36, -12),
		"seam_local": Vector2(15, 7),
	},
	"ch_gear_guard": {
		"name": "齿轮盾卫",
		"art_mode": "split_atlas",
		"independent_socket": true,
		"socket_type": "arm_socket",
		"body_asset": BELL_ATLAS,
		"native_limb_asset": BELL_ATLAS,
		"bell_rig": 0,
		"stump_asset": "sentinel/arm_stump.png",
		"skill_origin_local": Vector2(-86, -12),
		"stump_local": Vector2(-67, -12),
		"crest_local": Vector2(12, -96),
		"cap_local": Vector2(-34, -36),
		"seam_local": Vector2(-67, -12),
	},
	"ch_golem": {
		"name": "撞锤傀儡",
		"art_mode": "split_atlas",
		"independent_socket": true,
		"socket_type": "arm_socket",
		"body_asset": BELL_ATLAS,
		"native_limb_asset": BELL_ATLAS,
		"bell_rig": 1,
		"stump_asset": "sentinel/arm_stump.png",
		"skill_origin_local": Vector2(-136, 2),
		"stump_local": Vector2(-56, -7),
		"crest_local": Vector2(16, -98),
		"cap_local": Vector2(-32, -32),
		"seam_local": Vector2(-56, -7),
	},
	"ch_vulture": {
		"name": "骨翼禽",
		"art_mode": "split_atlas",
		"independent_socket": true,
		"socket_type": "back_socket",
		"body_asset": BELL_ATLAS,
		"native_limb_asset": BELL_ATLAS,
		"bell_rig": 2,
		"stump_asset": "crab/socket.png",
		"skill_origin_local": Vector2(-16, -20),
		"stump_local": Vector2(-16, -20),
		"crest_local": Vector2(22, -34),
		"cap_local": Vector2(-18, -12),
		"seam_local": Vector2(-16, -20),
	},
	"ch_tuner": {
		"name": "发条调律者",
		"art_mode": "split_atlas",
		"independent_socket": true,
		"socket_type": "gland_head_socket",
		"body_asset": BELL_ATLAS,
		"native_limb_asset": BELL_ATLAS,
		"bell_rig": 3,
		"stump_asset": "crab/socket.png",
		"skill_origin_local": Vector2(-92, -24),
		"stump_local": Vector2(44, -37),
		"crest_local": Vector2(10, -84),
		"cap_local": Vector2(10, -80),
		"seam_local": Vector2(44, -37),
	},
	"ch_abyss_hound": {
		"name": "沸血猎犬",
		"art_mode": "full_rig",
		"independent_socket": true,
		"socket_type": "gland_head_socket",
		"body_asset": "hound/torso.png",
		"native_limb_asset": "hound/jaw_upper.png",
		"stump_asset": "hound/neck_stump.png",
		"skill_origin_local": Vector2(-78, -18),
		"stump_local": Vector2(-46, -24),
		"crest_local": Vector2(6, -68),
		"cap_local": Vector2(28, -26),
		"seam_local": Vector2(-46, -24),
	},
	"ch_sentinel": {
		"name": "血电哨兵",
		"art_mode": "full_rig",
		"independent_socket": true,
		"socket_type": "arm_socket",
		"body_asset": "sentinel/torso.png",
		"native_limb_asset": "sentinel/blade.png",
		"stump_asset": "sentinel/arm_stump.png",
		"skill_origin_local": Vector2(-82, 6),
		"stump_local": Vector2(-54, -8),
		"crest_local": Vector2(12, -92),
		"cap_local": Vector2(-28, -44),
		"seam_local": Vector2(-54, -8),
	},
	"ch_spider": {
		"name": "蛛皇母机",
		"art_mode": "full_rig",
		"independent_socket": true,
		"socket_type": "back_socket",
		"body_asset": "spider/body.png",
		"native_limb_asset": "spider/knee.png",
		"stump_asset": "spider/stump.png",
		"skill_origin_local": Vector2(-62, 22),
		"stump_local": Vector2(-42, 24),
		"crest_local": Vector2(22, -78),
		"cap_local": Vector2(-18, 6),
		"seam_local": Vector2(-42, 24),
	},
	"ch_fission_angel": {
		"name": "裂变天使", "art_mode": "split_atlas", "independent_socket": true,
		"socket_type": "back_socket", "body_asset": ANGEL_ATLAS,
		"native_limb_asset": ANGEL_ATLAS, "stump_asset": ANGEL_ATLAS,
		"skill_origin_local": ANGEL_HINGE, "stump_local": ANGEL_HINGE,
		"crest_local": Vector2(14,-36), "cap_local": Vector2(3,12),
	},
	"ch_gold_gear_guard": {
		"name": "黄金齿轮卫", "art_mode": "split_atlas", "independent_socket": true,
		"socket_type": "arm_socket", "body_asset": CHAMBER_COURT_ATLAS,
		"native_limb_asset": CHAMBER_COURT_ATLAS, "stump_asset": "sentinel/arm_stump.png",
		"skill_origin_local": Vector2(-84, -10), "stump_local": Vector2(-48, -16),
		"crest_local": Vector2(8, -108), "cap_local": Vector2(-34, -36), "seam_local": Vector2(-48, -16),
	},
	"ch_sacred_mimic": {
		"name": "圣骸拟态体", "art_mode": "split_atlas", "independent_socket": true,
		"socket_type": "arm_socket", "body_asset": CHAMBER_COURT_ATLAS,
		"native_limb_asset": CHAMBER_COURT_ATLAS, "stump_asset": "sentinel/arm_stump.png",
		"skill_origin_local": Vector2(-92, -16), "stump_local": Vector2(-46, -24),
		"crest_local": Vector2(12, -104), "cap_local": Vector2(-30, -32), "seam_local": Vector2(-46, -24),
	},
	"ch_law_enforcer": {
		"name": "律法执行官", "art_mode": "split_atlas", "independent_socket": true,
		"socket_type": "gland_head_socket", "body_asset": CHAMBER_COURT_ATLAS,
		"native_limb_asset": CHAMBER_COURT_ATLAS, "stump_asset": "crab/socket.png",
		"skill_origin_local": Vector2(-72, -32), "stump_local": Vector2(-6, -34),
		"crest_local": Vector2(0, -112), "cap_local": Vector2(26, -32), "seam_local": Vector2(-6, -34),
	},
	"ch_pump_priest": {
		"name": "血泵司祭", "art_mode": "split_atlas", "independent_socket": true,
		"socket_type": "gland_head_socket", "body_asset": PUMP_ATLAS,
		"native_limb_asset": PUMP_ATLAS, "stump_asset": PUMP_ATLAS,
		"skill_origin_local": Vector2(-17,-19), "stump_local": Vector2(-5,-19),
		"crest_local": Vector2(34,-61), "cap_local": Vector2(56,-28),
	},
	"ch_fungal_guard": {
		"name": "盲视菌卫", "art_mode": "split_atlas", "independent_socket": true,
		"socket_type": "arm_socket",
		"body_asset": SPIRE_ATLAS, "native_limb_asset": SPIRE_ATLAS, "stump_asset": "crab/socket.png",
		"skill_origin_local": Vector2(-99, -13),
		"stump_local": Vector2(-78, -18),
		"crest_local": Vector2(30, -70),
		"cap_local": Vector2(52, -43),
	},
	"ch_medusa": {
		"name": "深海电母", "art_mode": "split_atlas", "independent_socket": true,
		"socket_type": "arm_socket",
		"body_asset": SPIRE_ATLAS, "native_limb_asset": SPIRE_ATLAS, "stump_asset": "crab/socket.png",
		"skill_origin_local": Vector2(-70, 111),
		"stump_local": Vector2(0, -15),
		"crest_local": Vector2(24, -56),
		"cap_local": Vector2(56, -24),
	},
	"ch_sacred_seraph": {
		"name": "圣骸浮体", "art_mode": "split_atlas", "independent_socket": true,
		"socket_type": "gland_head_socket",
		"body_asset": SPIRE_ATLAS, "native_limb_asset": SPIRE_ATLAS, "stump_asset": "crab/socket.png",
		"skill_origin_local": Vector2(-92, -85),
		"stump_local": Vector2(-71, 4),
		"crest_local": Vector2(0, -64),
		"cap_local": Vector2(36, 5),
	},
	"ch_mycelium": {
		"name": "神经菌母", "art_mode": "split_atlas", "independent_socket": true,
		"socket_type": "back_socket",
		"body_asset": SPIRE_ATLAS, "native_limb_asset": SPIRE_ATLAS, "stump_asset": "crab/socket.png",
		"skill_origin_local": Vector2(-8, 28),
		"stump_local": Vector2(-3, -25),
		"crest_local": Vector2(18, -55),
		"cap_local": Vector2(51, -32),
	},
}

# 各切片内部支点（= 原 rig.js / engine.js 中的 pivot - rect.pos）
const CRAB_PIVOTS := {
	"torso": Vector2(512, 317),
	"shell": Vector2(530, 285),
	"far": Vector2(590, 294),
	"upper": Vector2(951, 337),
	"lower": Vector2(586, 144),
	"thigh": Vector2(70, 132),
	"foot": Vector2(72, 66),
	"hive": Vector2(512, 497),
	"lung": Vector2(512, 545),
	"drill": Vector2(853, 162),
	"socket": Vector2(512, 240),
	"stump": Vector2(332, 240),
}

const SENTINEL_PIVOTS := {
	"torso": Vector2(361, 338),
	"head": Vector2(142, 297),
	"far_arm": Vector2(310, 74),
	"main_arm": Vector2(68, 75),
	"blade": Vector2(392, 51),
	"arm_stump": Vector2(212, 76),
	"thigh": Vector2(127, 82),
	"shin": Vector2(110, 89),
	"foot": Vector2(242, 37),
	"shoulder_stump": Vector2(164, 179),
	"pauldron_closed": Vector2(351, 159),
	"plate_flap": Vector2(397, 401),
	"ring_front": Vector2(319, 124),
	"jaw_root": Vector2(286, 433),
	"jaw_upper": Vector2(465, 288),
	"jaw_lower": Vector2(344, 47),
	"slits_glow": Vector2(80, 64),
}

const HOUND_PIVOTS := {
	"torso": Vector2(361, 199),
	"neck_stump": Vector2(129, 163),
	"graft_ring": Vector2(132, 157),
	"jaw_neck": Vector2(271, 416),
	"jaw_upper": Vector2(473, 291),
	"jaw_lower": Vector2(341, 48),
	"slits_glow": Vector2(85, 72),
	"fore_upper": Vector2(109, 85),
	"fore_lower": Vector2(87, 53),
	"paw_front": Vector2(254, 31),
	"tail_base": Vector2(36, 282),
	"hind_thigh": Vector2(114, 108),
	"hind_shin": Vector2(79, 54),
	"paw_hind": Vector2(254, 31),
	"tail_tip": Vector2(321, 319),
}

const MATRON_PIVOTS := {
	"body": Vector2(170, 1230),
	"upper": Vector2(47, 146),
	"pump": Vector2(38, 150),
	"grip": Vector2(449, 136),
	"open": Vector2(550, 140),
}

const SPIDER_PIVOTS := {
	"head": Vector2(902, 178),
	"body": Vector2(501, 316),
	"piston": Vector2(85, 204),
	"knee": Vector2(144, 168),
	"needle": Vector2(88, 154),
	"full": Vector2(287, 294),
	"split": Vector2(283, 290),
	"spent": Vector2(294, 217),
	"stump": Vector2(285, 285),
	"strideA": Vector2(309, 170),
	"strideB": Vector2(310, 174),
	"ready": Vector2(243, 181),
	"jump": Vector2(291, 186),
}

# 来自 docs/spider-rig-v1/engine.js 的 8 条独立步足链 [hip_x, hip_y, knee_x, knee_y, ankle_x, ankle_y, foot_x, foot_y, weight]
const SPIDER_LEGS := [
	[966.0, 365.0, 713.0, 264.0, 608.0, 473.0, 536.0, 652.0, 0.78],
	[1100.0, 359.0, 963.0, 321.0, 914.0, 530.0, 929.0, 664.0, 0.73],
	[1210.0, 359.0, 1185.0, 335.0, 1123.0, 501.0, 1114.0, 641.0, 0.76],
	[1253.0, 335.0, 1312.0, 296.0, 1304.0, 465.0, 1270.0, 653.0, 0.81],
	[875.0, 365.0, 661.0, 221.0, 530.0, 426.0, 447.0, 715.0, 0.97],
	[1285.0, 337.0, 1373.0, 191.0, 1475.0, 426.0, 1516.0, 702.0, 0.94],
	[1344.0, 339.0, 1434.0, 259.0, 1452.0, 512.0, 1399.0, 767.0, 1.00],
	[863.0, 416.0, 908.0, 217.0, 873.0, 487.0, 816.0, 774.0, 1.11],
]
const SPIDER_ORIGIN := Vector2(1130.0, 500.0)

var _tex_cache := {}

func tex(rel_path: String) -> Texture2D:
	if _tex_cache.has(rel_path):
		return _tex_cache[rel_path]
	var full := rel_path if rel_path.begins_with("res://") else (ROOT + rel_path)
	var t: Texture2D = null
	# 优先直接读取原始 PNG 字节流，避免 .godot/imported 为空时触发 .ctex 红字报错，同时兼容独立 PCK。
	var img := Image.new()
	if FileAccess.file_exists(full) and img.load_png_from_buffer(FileAccess.get_file_as_bytes(full)) == OK:
		img.generate_mipmaps()
		t = ImageTexture.create_from_image(img)
	elif ResourceLoader.exists(full):
		t = load(full)
	_tex_cache[rel_path] = t
	return t

func _draw_part(ci: CanvasItem, rel_path: String, pivot: Vector2, xform: Transform2D, tint: Color = Color.WHITE, s_extra: Vector2 = Vector2.ONE):
	var t := tex(rel_path)
	if t == null:
		return
	var sz := t.get_size()
	var xf := xform * Transform2D(0.0, s_extra, 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture_rect(t, Rect2(-pivot, sz), false, tint)

static func _solve_2bone(a: Vector2, b: Vector2, l1: float, l2: float, bend_dir: float) -> Vector2:
	var ab := b - a
	var d := clampf(ab.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.01)
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var ang := ab.angle() + bend_dir * acos(cos_a)
	return a + Vector2.from_angle(ang) * l1

func _draw_bone(ci: CanvasItem, rel_path: String, pivot: Vector2, p: Vector2, q: Vector2, ref_len: float, thick: float, base_xf: Transform2D, tint: Color = Color.WHITE, dir_y: float = 1.0, vertical: bool = false):
	var v := q - p
	var d := maxf(1.0, v.length())
	var xf: Transform2D
	if vertical:
		xf = base_xf * Transform2D(v.angle() - PI * 0.5, Vector2(thick * dir_y, d / ref_len), 0.0, p)
	else:
		xf = base_xf * Transform2D(v.angle(), Vector2(d / ref_len, thick * dir_y), 0.0, p)
	_draw_part(ci, rel_path, pivot, xf, tint)

func _draw_contact_shadow(ci: CanvasItem, local_pos: Vector2, rx: float, ry: float, col: Color, base_xf: Transform2D):
	if col.a <= 0.01:
		return
	var xf := base_xf * Transform2D(0.0, Vector2(1.0, ry / maxf(1.0, rx)), 0.0, local_pos)
	ci.draw_set_transform_matrix(xf)
	ci.draw_circle(Vector2.ZERO, rx, col)

func _draw_soft_glow(ci: CanvasItem, local_pos: Vector2, rad: float, col: Color, base_xf: Transform2D):
	if col.a <= 0.01:
		return
	ci.draw_set_transform_matrix(base_xf)
	ci.draw_circle(local_pos, rad, col)

func _draw_faction_piece(ci: CanvasItem, fv: String, slot: String, local_xf: Transform2D, size: Vector2, anchor_norm: Vector2, tint: Color = Color.WHITE):
	if not FACTION_REGIONS.has(fv):
		return
	var info: Dictionary = FACTION_REGIONS[fv]
	var t := tex(str(info.atlas))
	if t == null:
		return
	var src_r: Rect2 = info[slot]
	ci.draw_set_transform_matrix(local_xf)
	var dst_r := Rect2(-size * anchor_norm, size)
	ci.draw_texture_rect_region(t, dst_r, src_r, tint)

func _draw_trait_overlay(ci: CanvasItem, traits: Dictionary, base_xf: Transform2D, pos: Vector2, scale_sz: Vector2, broken: bool, t_sec: float):
	if traits.has("tr_thorns_shell") and not broken:
		var thorn_t := tex("shared/tr_thorns_shell.png")
		if thorn_t != null:
			var xf := base_xf * Transform2D(-0.08, scale_sz, 0.0, pos)
			ci.draw_set_transform_matrix(xf)
			ci.draw_texture_rect(thorn_t, Rect2(-thorn_t.get_size() * 0.5, thorn_t.get_size()), false, Color(1, 1, 1, 0.92))
	if traits.has("tr_limb_regen") and broken:
		var bud_t := tex("shared/tr_limb_regen.png")
		if bud_t != null:
			var pulse := 1.0 + 0.08 * sin(t_sec * 5.2)
			var xf := base_xf * Transform2D(0.0, scale_sz * 0.72 * pulse, 0.0, pos)
			ci.draw_set_transform_matrix(xf)
			ci.draw_texture_rect(bud_t, Rect2(-bud_t.get_size() * 0.5, bud_t.get_size()), false, Color(1, 0.9, 0.9, 0.95))
	if not traits.is_empty():
		PartVfx.draw_elite_trait_aura(ci, base_xf, traits, pos, t_sec, broken, maxf(0.75, scale_sz.x * 3.8))

func _limb_info(u: Dictionary) -> Dictionary:
	var limbs: Array = u.get("limbs", [])
	if limbs.is_empty():
		return {}
	var active_sock := str(u.get("active_socket", ""))
	if active_sock != "":
		for l in limbs:
			if str(l.get("socket_id", "")) == active_sock:
				return l
	for l in limbs:
		if not bool(l.get("broken", false)):
			return l
	return limbs[0]

func _limb_by_socket(u: Dictionary, socket_id: String) -> Dictionary:
	for l in u.get("limbs", []):
		if str(l.get("socket_id", "")) == socket_id:
			return l
	return {}

# 半血以下逐渐失力，残血时达到峰值。预览用无血量字典保持健康姿态。
static func injury(u:Dictionary)->float:
	var maximum:=float(u.get("maximum",0))
	if maximum<=0:return 0.0
	return 1.0-smoothstep(0.12,0.55,float(u.get("hp",maximum))/maximum)

static func heartbeat(t:float)->float:
	var phase:=fposmod(t,1.0)
	return exp(-pow((phase-0.16)/0.084,2.0))+0.53*exp(-pow((phase-0.40)/0.10,2.0))

func _tint_for(hit_f: float, wind: float) -> Color:
	return Color(1.0 + hit_f * 1.15, 1.0 + hit_f * 0.65 - wind * 0.08, 1.0 + hit_f * 0.5 - wind * 0.14, 1.0)

# ==============================================================================
# 1. 巨蟹底盘（支持原生背甲 / 修会蜂巢 / 孢子肺 / 断口 + 阵营叠层）
# ==============================================================================
func draw_crab(ci: CanvasItem, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, hit_f: float = 0.0, wind: float = 0.0):
	var limb := _limb_info(u)
	var limb_part := str(limb.get("limb_part", ""))
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var broken := bool(limb.get("broken", false)) or int(u.get("shell", 1)) <= 0
	var traits: Dictionary = u.get("traits", {})
	var sag:=injury(u)*9.0+float(u.get("_fall",0))*80.0
	var breathe := sin(t_sec * 2.65+pos.x*0.01)
	var pitch := 0.012 * breathe - 0.06 * wind + 0.10 * hit_f
	var tint := _tint_for(hit_f, wind)
	var grafted := bool(limb.get("grafted", false))
	var back_key := "hive" if ("hive" in limb_part or int(limb.get("drop_part", -1)) == 7) else ("lung" if "lung" in limb_part else "shell")
	var base := Transform2D(0.0, Vector2.ONE * scale_by, 0.0, pos + Vector2(0, 6.0 * breathe))

	# 接地椭圆影（扁平接触影，不遮挡地面与背景）
	_draw_contact_shadow(ci, Vector2(0, 148), 210.0, 22.0, Color(0, 0.04, 0.05, 0.48), base)
	if grafted and not broken:
		_draw_contact_shadow(ci, Vector2(20, -68), 115.0, 48.0, Color(0.95, 0.68, 0.25, 0.12 + 0.06 * sin(t_sec * 4.0)), base)
	if wind > 0.05:
		_draw_contact_shadow(ci, Vector2(0, -10), 165.0, 110.0, Color(1.0, 0.42, 0.12, 0.16 * wind), base)

	# 步足（简化 4 组双骨支腿）
	var leg_specs := [
		[Vector2(-115, 20), Vector2(-235, 132), 0.72, 0.72],
		[Vector2(105, 24), Vector2(215, 130), 0.70, 0.72],
		[Vector2(-145, 42), Vector2(-278, 148), 0.90, 0.95],
		[Vector2(138, 42), Vector2(252, 148), 0.88, 0.95],
	]
	for ls in leg_specs:
		var hip: Vector2 = ls[0]+Vector2(0,sag)
		var foot: Vector2 = ls[1] + Vector2(0, -4.0 * breathe)
		var dir_x: float = -1.0 if foot.x < hip.x else 1.0
		var knee := _solve_2bone(hip, foot, 118.0, 138.0, -dir_x)
		var l_tint := tint.darkened(0.18 if ls[3] < 0.9 else 0.0)
		_draw_bone(ci, "crab/thigh.png", CRAB_PIVOTS.thigh, hip, knee, 489.0, 0.24 * float(ls[2]), base, l_tint, dir_x)
		_draw_bone(ci, "crab/foot.png", CRAB_PIVOTS.foot, knee, foot, 609.0, 0.21 * float(ls[2]), base, l_tint, dir_x)

	var body_xf := base * Transform2D(pitch, Vector2.ONE, 0.0, Vector2(0,sag))
	# 远钳（加入错峰轻微开合摆动）
	var far_sp := PartVfx.snap_pulse(t_sec, 3.1, pos.x * 0.019 + 0.45, false)
	_draw_part(ci, "crab/far.png", CRAB_PIVOTS.far, body_xf * Transform2D(0.25 + 0.04 * breathe - 0.14 * wind - 0.16 * float(far_sp.open), Vector2(0.42, 0.40), 0.0, Vector2(-150, -4)), tint)
	# 躯干底盘
	_draw_part(ci, "crab/torso.png", CRAB_PIVOTS.torso, body_xf * Transform2D(0.0, Vector2(0.38, 0.31), 0.0, Vector2.ZERO), tint)

	# 背部挂槽（蜂巢 / 孢子肺 / 原生甲 / 断口）
	if not broken:
		if back_key == "hive":
			_draw_part(ci, "crab/hive.png", CRAB_PIVOTS.hive, body_xf * Transform2D(0.015 * breathe, Vector2(0.29, 0.27), 0.0, Vector2(24, -72)), tint)
			if fv != "wild" and FACTION_REGIONS.has(fv):
				_draw_faction_piece(ci, fv, "seam", body_xf * Transform2D(0.0, Vector2.ONE, 0.0, Vector2(24, -74)), Vector2(185, 78), Vector2(0.5, 0.55), tint)
			# 六联喷口微光
			_draw_soft_glow(ci, Vector2(-12, -135), 42.0, Color(1.0, 0.55, 0.12, 0.22 + 0.35 * wind), body_xf)
		elif back_key == "lung":
			var lp := 1.0 + 0.04 * sin(t_sec * 3.8)
			_draw_part(ci, "crab/lung.png", CRAB_PIVOTS.lung, body_xf * Transform2D(0.0, Vector2(0.28 * lp, 0.25 * lp), 0.0, Vector2(24, -72)), tint)
		elif grafted:
			_draw_part(ci, "crab/socket.png", CRAB_PIVOTS.socket, body_xf * Transform2D(0.0, Vector2(0.28, 0.25), 0.0, Vector2(24, -72)), tint)
			var g_xf := body_xf * Transform2D(0.0, Vector2(1.45, 1.45), 0.0, Vector2(24, -72))
			if _draw_graft_organ(ci, limb_part, g_xf, tint):
				if fv != "wild" and FACTION_REGIONS.has(fv):
					_draw_faction_piece(ci, fv, "seam", body_xf * Transform2D(0.0, Vector2.ONE, 0.0, Vector2(24, -74)), Vector2(185, 78), Vector2(0.5, 0.55), tint)
			else:
				_draw_part(ci, "crab/shell.png", CRAB_PIVOTS.shell, body_xf * Transform2D(0.0, Vector2(0.37, 0.33), 0.0, Vector2(3, -36)), tint)
		else:
			_draw_part(ci, "crab/shell.png", CRAB_PIVOTS.shell, body_xf * Transform2D(0.0, Vector2(0.37, 0.33), 0.0, Vector2(3, -36)), tint)
		# 阵营背脊叠层
		if fv != "wild" and FACTION_REGIONS.has(fv) and back_key == "shell" and not grafted:
			_draw_faction_piece(ci, fv, "crest", body_xf * Transform2D(-0.08, Vector2.ONE, 0.0, Vector2(14, -72)), Vector2(220, 185), Vector2(0.5, 0.855), tint)
			_draw_faction_piece(ci, fv, "seam", body_xf * Transform2D(0.0, Vector2.ONE, 0.0, Vector2(14, -74)), Vector2(185, 75), Vector2(0.5, 0.5), tint)
	else:
		_draw_part(ci, "crab/socket.png", CRAB_PIVOTS.socket, body_xf * Transform2D(0.0, Vector2(0.28, 0.25), 0.0, Vector2(24, -72)), tint)
		PartVfx.draw_broken_stump_fx(ci, body_xf, Vector2(24, -76), t_sec, pos.x * 0.011, true, 0.95)
	if not broken:
		if back_key == "hive":
			PartVfx.draw_steam_vent(ci, body_xf, Vector2(-12, -135), -PI * 0.58, t_sec, pos.x * 0.017, 1.05 + wind * 0.6, 0.95)
			PartVfx.draw_embers(ci, body_xf, Vector2(-10, -126), t_sec, pos.x * 0.013, 1.05 + wind * 0.7, 0.92)
		elif back_key == "lung":
			PartVfx.draw_spores(ci, body_xf, Vector2(24, -108), t_sec, pos.x * 0.015, Color("76f5a4"), 1.05 + wind * 0.5, 0.96)
		else:
			PartVfx.draw_steam_vent(ci, body_xf, Vector2(18, -94), -PI * 0.52, t_sec, pos.x * 0.019, 0.85 + wind * 0.5, 0.88)

	# 特性叠件（棘壳 / 断口再生肉芽）
	_draw_trait_overlay(ci, traits, body_xf, Vector2(24, -92 if not broken else -76), Vector2(0.32, 0.32), broken, t_sec)

	# 近侧主钳（接入间歇连夹脉冲 + 合拢火星）
	var c_sp := PartVfx.snap_pulse(t_sec, 2.5, pos.x * 0.013, true)
	var w_pos := Vector2(170, 56 + 4.0 * breathe) + Vector2(24 * wind, -20 * wind)
	var gap := 0.14 + 0.04 * breathe + 0.48 * float(c_sp.open) + 0.30 * wind
	var ang := 0.08 + 0.22 * wind + 0.06 * float(c_sp.open)
	_draw_part(ci, "crab/upper.png", CRAB_PIVOTS.upper, body_xf * Transform2D(ang, Vector2(0.25, 0.22), 0.0, w_pos), tint)
	_draw_part(ci, "crab/lower.png", CRAB_PIVOTS.lower, body_xf * Transform2D(ang - gap, Vector2(0.25, 0.22), 0.0, w_pos), tint)
	if float(c_sp.clank) > 0.04:
		PartVfx.draw_clank_spark(ci, body_xf, w_pos + Vector2(105, 16), float(c_sp.clank), ang, 0.92)

	# 阵营肩盖
	if fv != "wild" and FACTION_REGIONS.has(fv):
		_draw_faction_piece(ci, fv, "cap", body_xf * Transform2D(0.18, Vector2.ONE, 0.0, Vector2(150, -4)), Vector2(145, 155), Vector2(0.5, 0.48), tint)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ==============================================================================
# 2. 血电哨兵（支持主臂骨刃 / 肩颚寄生 / 三道喉缝 / 断口）
# ==============================================================================
func draw_sentinel(ci: CanvasItem, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, hit_f: float = 0.0, wind: float = 0.0):
	var limb := _limb_info(u)
	var arm_limb := _limb_by_socket(u, "arm_socket")
	if arm_limb.is_empty():
		arm_limb = limb
	var sh_limb := _limb_by_socket(u, "shoulder_socket")
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var arm_broken := false
	var shoulder_broken := false
	var has_arm := false
	var has_shoulder := false
	for l in u.get("limbs", []):
		var sid := str(l.get("socket_id", ""))
		if sid == "arm_socket":
			has_arm = true
			arm_broken = bool(l.get("broken", false))
		elif sid == "shoulder_socket":
			has_shoulder = true
			shoulder_broken = bool(l.get("broken", false))
	if not has_arm:
		arm_broken = bool(limb.get("broken", false)) or int(u.get("shell", 1)) <= 0
	if not has_shoulder:
		shoulder_broken = arm_broken
	var broken := arm_broken and shoulder_broken
	var jaw_wind: float = wind if str(u.get("windup_kind", "")) == "sentinel_shoulder_bite" else 0.0
	var traits: Dictionary = u.get("traits", {})
	var hurt:=injury(u)
	var fold:=float(u.get("_fall",0))
	var sag:=hurt*13.0+fold*52.0
	var breathe := sin(t_sec * 2.4+pos.x*0.01)+hurt*0.33*sin(t_sec*12.0)
	var tint := _tint_for(hit_f, wind)
	var rot := 0.015 * breathe + 0.07 * wind + 0.08 * hit_f
	var base := Transform2D(0.0, Vector2.ONE * scale_by, 0.0, pos)

	_draw_contact_shadow(ci, Vector2(0, 142), 115.0, 16.0, Color(0, 0.04, 0.05, 0.50), base)
	if wind > 0.05:
		_draw_contact_shadow(ci, Vector2(-15, -30), 125.0, 95.0, Color(1.0, 0.25, 0.14, 0.15 * wind), base)

	# 双腿 IK（thigh/shin 为竖向原图，vertical=true 严丝合缝连接髋/膝/踝）
	var f_hip := Vector2(-24, 34+sag)
	var b_hip := Vector2(36, 40+sag)
	var f_ank := Vector2(-62, 128)
	var b_ank := Vector2(68, 124)
	var f_knee := _solve_2bone(f_hip, f_ank, 58.0, 60.0, 1.0)
	var b_knee := _solve_2bone(b_hip, b_ank, 56.0, 58.0, -1.0)
	_draw_bone(ci, "sentinel/thigh.png", SENTINEL_PIVOTS.thigh, b_hip, b_knee, 323.0, 0.24, base, tint.darkened(0.14), 1.0, true)
	_draw_bone(ci, "sentinel/shin.png", SENTINEL_PIVOTS.shin, b_knee, b_ank, 328.0, 0.23, base, tint.darkened(0.14), 1.0, true)
	_draw_part(ci, "sentinel/foot.png", SENTINEL_PIVOTS.foot, base * Transform2D(0.0, Vector2(0.20, 0.19), 0.0, b_ank), tint.darkened(0.12))
	_draw_bone(ci, "sentinel/thigh.png", SENTINEL_PIVOTS.thigh, f_hip, f_knee, 323.0, 0.26, base, tint, 1.0, true)
	_draw_bone(ci, "sentinel/shin.png", SENTINEL_PIVOTS.shin, f_knee, f_ank, 328.0, 0.24, base, tint, 1.0, true)
	_draw_part(ci, "sentinel/foot.png", SENTINEL_PIVOTS.foot, base * Transform2D(0.0, Vector2(0.22, 0.21), 0.0, f_ank), tint)

	var body_xf := base * Transform2D(rot-0.09*hurt-0.23*fold, Vector2.ONE, 0.0, Vector2(0, -18 + 3.0 * breathe+sag))
	# 远臂
	_draw_part(ci, "sentinel/far_arm.png", SENTINEL_PIVOTS.far_arm, body_xf * Transform2D(0.06 * breathe + 0.16 * wind, Vector2(0.29, 0.29), 0.0, Vector2(-62, -32)), tint)
	# 圣庭圣环压在躯干与头盔后方
	if fv == "bone_court":
		_draw_faction_piece(ci, fv, "crest", body_xf * Transform2D(0.02, Vector2.ONE, 0.0, Vector2(-12, -55)), Vector2(215, 195), Vector2(0.5, 0.855), tint)
	# 躯干
	_draw_part(ci, "sentinel/torso.png", SENTINEL_PIVOTS.torso, body_xf * Transform2D(0.0, Vector2(0.29, 0.29), 0.0, Vector2.ZERO), tint)
	# 其他阵营背脊叠层
	if fv != "wild" and fv != "bone_court" and FACTION_REGIONS.has(fv):
		_draw_faction_piece(ci, fv, "crest", body_xf * Transform2D(0.32, Vector2.ONE, 0.0, Vector2(45, -48)), Vector2(150, 165), Vector2(0.5, 0.855), tint)
	# 头盔 + 红色目镜（对准面罩眼缝）
	if hurt>0.1 and fold==0 and sin(t_sec*9.0+pos.x*0.01)>0.64:
		PartVfx.draw_electric_arcs(ci,body_xf,Vector2(-38,-10),Vector2(38,12),t_sec,0.3,Color("77f6fd"),0.85*hurt,0.72)
	var head_xf := body_xf * Transform2D(-0.04 * breathe - 0.06 * wind, Vector2(0.27, 0.27), 0.0, Vector2(-4, -44))
	_draw_part(ci, "sentinel/head.png", SENTINEL_PIVOTS.head, head_xf, tint)
	_draw_soft_glow(ci, Vector2(-28, -140), 22.0, Color(1.0, 0.22, 0.08, 0.42 + 0.28 * wind), head_xf)

	# 肩环与寄生副颚（独立读取 shoulder_broken / sh_limb.grafted）
	var sh_pos := Vector2(54, -38)
	var sh_grafted := bool(sh_limb.get("grafted", false))
	var sh_lp := str(sh_limb.get("limb_part", ""))
	var jaw_open_flag: bool = (str(u.get("windup_kind", "")) == "sentinel_shoulder_bite") or (jaw_wind > 0.15)
	if not shoulder_broken:
		if sh_grafted and sh_lp != "shoulder_jaw":
			_draw_part(ci, "sentinel/shoulder_stump.png", SENTINEL_PIVOTS.shoulder_stump, body_xf * Transform2D(0.0, Vector2(0.24, 0.24), 0.0, sh_pos), tint)
			var sh_gxf := body_xf * Transform2D(0.0, Vector2(1.15, 1.15), 0.0, sh_pos)
			if _draw_graft_organ(ci, sh_lp, sh_gxf, tint):
				if fv != "wild" and FACTION_REGIONS.has(fv):
					_draw_faction_piece(ci, fv, "seam", body_xf * Transform2D(0.0, Vector2.ONE, 0.0, sh_pos), Vector2(82, 36), Vector2(0.5, 0.5), tint)
			else:
				_draw_part(ci, "sentinel/pauldron_closed.png", SENTINEL_PIVOTS.pauldron_closed, body_xf * Transform2D(0.05 * breathe, Vector2(0.25, 0.25), 0.0, sh_pos + Vector2(4, -2)), tint)
		elif jaw_open_flag:
			_draw_part(ci, "sentinel/plate_flap.png", SENTINEL_PIVOTS.plate_flap, body_xf * Transform2D(0.02, Vector2(0.22, 0.22), 0.0, sh_pos + Vector2(26, -18)), tint)
			var jr_xf := body_xf * Transform2D(-0.14 * jaw_wind, Vector2(0.24, 0.24), 0.0, sh_pos)
			_draw_part(ci, "sentinel/jaw_root.png", SENTINEL_PIVOTS.jaw_root, jr_xf, tint)
			_draw_part(ci, "sentinel/slits_glow.png", SENTINEL_PIVOTS.slits_glow, jr_xf * Transform2D(0.0, Vector2(0.95, 0.95), 0.0, Vector2(-15, 2)), Color(1, 0.72, 0.35, 0.45 + 0.55 * jaw_wind))
			var jh_xf := jr_xf * Transform2D(0.0, Vector2.ONE, 0.0, Vector2(-172, -280))
			_draw_part(ci, "sentinel/jaw_lower.png", SENTINEL_PIVOTS.jaw_lower, jh_xf * Transform2D(0.25 - 0.38 * jaw_wind, Vector2(0.86, 0.86), 0.0, Vector2(6, 34)), tint)
			_draw_part(ci, "sentinel/jaw_upper.png", SENTINEL_PIVOTS.jaw_upper, jh_xf * Transform2D(0.04 + 0.18 * jaw_wind, Vector2(0.88, 0.88), 0.0, Vector2.ZERO), tint)
		else:
			var sh_sp := PartVfx.snap_pulse(t_sec, 3.2, pos.x * 0.011, false)
			_draw_part(ci, "sentinel/pauldron_closed.png", SENTINEL_PIVOTS.pauldron_closed, body_xf * Transform2D(0.05 * breathe - 0.14 * float(sh_sp.open), Vector2(0.25, 0.25), 0.0, sh_pos + Vector2(4, -2 - 4.0 * float(sh_sp.open))), tint)
			PartVfx.draw_electric_arcs(ci, body_xf, sh_pos + Vector2(-12, -20), sh_pos + Vector2(26, -8), t_sec, pos.x * 0.017 + 0.4, Color("6ef8ff"), 0.72 + wind * 0.8, 0.72)
	else:
		_draw_part(ci, "sentinel/shoulder_stump.png", SENTINEL_PIVOTS.shoulder_stump, body_xf * Transform2D(0.0, Vector2(0.24, 0.24), 0.0, sh_pos), tint)
		PartVfx.draw_broken_stump_fx(ci, body_xf, sh_pos, t_sec, pos.x * 0.013 + 0.2, true, 0.85)

	# 主臂与血电骨刃（独立读取 arm_broken / arm_limb.grafted）
	var arm_xf := body_xf * Transform2D(0.08 * breathe + 0.38 * wind + 0.19*hurt + 0.74*fold, Vector2(0.30, 0.30), 0.0, Vector2(58, -12))
	_draw_part(ci, "sentinel/main_arm.png", SENTINEL_PIVOTS.main_arm, arm_xf, tint)
	if not arm_broken:
		var arm_grafted := bool(arm_limb.get("grafted", false))
		var arm_lp := str(arm_limb.get("limb_part", ""))
		var drawn_arm_graft := false
		if arm_grafted:
			_draw_soft_glow(ci, Vector2(-38, 210), 96.0, Color(0.95, 0.68, 0.25, 0.20 + 0.08 * sin(t_sec * 4.0)), arm_xf)
			var ag_xf := arm_xf * Transform2D(-0.18 - 0.16 * wind, Vector2(3.1, 3.1), 0.0, Vector2(-38, 222))
			drawn_arm_graft = _draw_graft_organ(ci, arm_lp, ag_xf, tint)
			if drawn_arm_graft and fv != "wild" and FACTION_REGIONS.has(fv):
				_draw_faction_piece(ci, fv, "seam", arm_xf * Transform2D(0.0, Vector2(2.4, 2.4), 0.0, Vector2(-36, 200)), Vector2(72, 32), Vector2(0.5, 0.5), tint)
		if not drawn_arm_graft:
			_draw_part(ci, "sentinel/blade.png", SENTINEL_PIVOTS.blade, arm_xf * Transform2D(-0.22 - 0.20 * wind, Vector2(0.82, 0.82), 0.0, Vector2(-38, 222)), tint)
			PartVfx.draw_electric_arcs(ci, arm_xf, Vector2(-32, 185), Vector2(-118, 495), t_sec, pos.x * 0.015, Color("6ef8ff"), 1.05 + wind * 1.15, 2.1)
			PartVfx.draw_electric_arcs(ci, arm_xf, Vector2(-50, 240), Vector2(-106, 460), t_sec, pos.x * 0.015 + 0.55, Color("ff5c72"), 0.88 + wind * 1.1, 1.8)
	else:
		_draw_part(ci, "sentinel/arm_stump.png", SENTINEL_PIVOTS.arm_stump, arm_xf * Transform2D(0.0, Vector2(0.68, 0.68), 0.0, Vector2(-36, 200)), tint)
		PartVfx.draw_broken_stump_fx(ci, arm_xf, Vector2(-36, 200), t_sec, pos.x * 0.019, true, 2.3)

	_draw_trait_overlay(ci, traits, body_xf, sh_pos, Vector2(0.24, 0.24), broken, t_sec)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ==============================================================================
# 3. 沸血猎犬（含可拆裂骨兽颚与三道喉缝；支持 omit_jaw 供圣母抓取后隐藏供体颚）
# ==============================================================================
func draw_beast_jaw(ci: CanvasItem, xf: Transform2D, open_amt: float, slits_val: float, tint: Color = Color.WHITE, is_sentinel: bool = false):
	var pref := "sentinel" if is_sentinel else "hound"
	var neck_key := "jaw_root" if is_sentinel else "jaw_neck"
	var pv: Dictionary = SENTINEL_PIVOTS if is_sentinel else HOUND_PIVOTS
	_draw_part(ci, "%s/%s.png" % [pref, neck_key], pv[neck_key], xf, tint)
	if slits_val > 0.04:
		_draw_part(ci, "%s/slits_glow.png" % pref, pv.slits_glow, xf * Transform2D(0.0, Vector2(0.95, 0.95), 0.0, Vector2(-15, 2)), Color(1.0, 0.78, 0.42, clampf(slits_val, 0.0, 1.0)))
	var condyle_xf := xf * Transform2D(0.0, Vector2.ONE, 0.0, Vector2(-172, -280))
	_draw_part(ci, "%s/jaw_lower.png" % pref, pv.jaw_lower, condyle_xf * Transform2D(0.28 - 0.44 * open_amt, Vector2(0.86, 0.86), 0.0, Vector2(6, 34)), tint)
	_draw_part(ci, "%s/jaw_upper.png" % pref, pv.jaw_upper, condyle_xf * Transform2D(0.06 + 0.18 * open_amt, Vector2(0.88, 0.88), 0.0, Vector2.ZERO), tint)

func draw_hound(ci: CanvasItem, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, hit_f: float = 0.0, wind: float = 0.0, omit_jaw: bool = false):
	var limb := _limb_info(u)
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var broken := bool(limb.get("broken", false)) or int(u.get("shell", 1)) <= 0
	var traits: Dictionary = u.get("traits", {})
	var hurt:=injury(u)
	var fold:=float(u.get("_fall",0))
	var pant:=sin(t_sec*9.8+pos.x*0.013)
	var breathe := lerpf(sin(t_sec*3.2+pos.x*0.013),pant,hurt*0.84)
	var sag:=hurt*11+fold*61
	var tint := _tint_for(hit_f, wind)
	var rot := 0.02 * breathe - 0.12 * wind + 0.09 * hit_f
	var base := Transform2D(0.0, Vector2.ONE * scale_by, 0.0, pos + Vector2(-wind * 18.0, 4.0 * breathe + wind * 8.0))

	_draw_contact_shadow(ci, Vector2(0, 132), 160.0, 18.0, Color(0, 0.04, 0.05, 0.50), base)
	if wind > 0.05:
		_draw_contact_shadow(ci, Vector2(-65, 22), 95.0, 58.0, Color(1.0, 0.34, 0.08, 0.16 * wind), base)

	var body_xf := base * Transform2D(rot-0.065*hurt-0.08*fold, Vector2.ONE, 0.0, Vector2(0,sag))
	# 远侧双足（竖向原图 vertical=true）
	_draw_bone(ci, "hound/hind_thigh.png", HOUND_PIVOTS.hind_thigh, Vector2(56, 26), Vector2(82+sag*0.4,74-sag*0.45), 308.0, 0.22, body_xf, tint.darkened(0.2), 1.0, true)
	_draw_bone(ci, "hound/hind_shin.png", HOUND_PIVOTS.hind_shin, Vector2(82+sag*0.4,74-sag*0.45), Vector2(72,114-sag), 316.0, 0.21, body_xf, tint.darkened(0.2), 1.0, true)
	_draw_part(ci, "hound/paw_hind.png", HOUND_PIVOTS.paw_hind, body_xf * Transform2D(0.0, Vector2(0.16, 0.15), 0.0, Vector2(72,114-sag)), tint.darkened(0.18))
	_draw_bone(ci, "hound/fore_upper.png", HOUND_PIVOTS.fore_upper, Vector2(-66, 32), Vector2(-84-sag*0.4,78-sag*0.45), 314.0, 0.24, body_xf, tint.darkened(0.18), 1.0, true)
	_draw_bone(ci, "hound/fore_lower.png", HOUND_PIVOTS.fore_lower, Vector2(-84-sag*0.4,78-sag*0.45), Vector2(-94,118-sag), 324.0, 0.23, body_xf, tint.darkened(0.18), 1.0, true)
	_draw_part(ci, "hound/paw_front.png", HOUND_PIVOTS.paw_front, body_xf * Transform2D(0.0, Vector2(0.17, 0.16), 0.0, Vector2(-94,118-sag)), tint.darkened(0.15))

	# 双段骨尾
	var tb_rot := 0.12 + 0.38*hurt + 0.42*fold + 0.12 * sin(t_sec * 3.8 - 1.0) - 0.22 * wind
	var tb_xf := body_xf * Transform2D(tb_rot, Vector2(0.28, 0.28), 0.0, Vector2(105, -24))
	_draw_part(ci, "hound/tail_base.png", HOUND_PIVOTS.tail_base, tb_xf, tint)
	_draw_part(ci, "hound/tail_tip.png", HOUND_PIVOTS.tail_tip, tb_xf * Transform2D(-0.14 + 0.18 * sin(t_sec * 3.8 - 2.0), Vector2(1.08, 1.08), 0.0, Vector2(298, -260)), tint)

	# 躯干
	_draw_part(ci, "hound/torso.png", HOUND_PIVOTS.torso, body_xf * Transform2D(0.0, Vector2(0.32, 0.32+0.014*breathe), 0.0, Vector2.ZERO), tint)
	if fv != "wild" and FACTION_REGIONS.has(fv):
		_draw_faction_piece(ci, fv, "crest", body_xf * Transform2D(0.25, Vector2.ONE, 0.0, Vector2(-12, -32)), Vector2(170, 180), Vector2(0.5, 0.855), tint)

	# 近侧双足（竖向原图 vertical=true）
	_draw_bone(ci, "hound/hind_thigh.png", HOUND_PIVOTS.hind_thigh, Vector2(88, 18), Vector2(118+sag*0.4,70-sag*0.45), 308.0, 0.24, body_xf, tint, 1.0, true)
	_draw_bone(ci, "hound/hind_shin.png", HOUND_PIVOTS.hind_shin, Vector2(118+sag*0.4,70-sag*0.45), Vector2(110,118-sag), 316.0, 0.23, body_xf, tint, 1.0, true)
	_draw_part(ci, "hound/paw_hind.png", HOUND_PIVOTS.paw_hind, body_xf * Transform2D(0.0, Vector2(0.18, 0.17), 0.0, Vector2(110,118-sag)), tint)
	_draw_bone(ci, "hound/fore_upper.png", HOUND_PIVOTS.fore_upper, Vector2(-24, 24), Vector2(-42-sag*0.4,74-sag*0.45), 314.0, 0.25, body_xf, tint, 1.0, true)
	_draw_bone(ci, "hound/fore_lower.png", HOUND_PIVOTS.fore_lower, Vector2(-42-sag*0.4,74-sag*0.45), Vector2(-54,120-sag), 324.0, 0.24, body_xf, tint, 1.0, true)
	_draw_part(ci, "hound/paw_front.png", HOUND_PIVOTS.paw_front, body_xf * Transform2D(0.0, Vector2(0.19, 0.18), 0.0, Vector2(-54,120-sag)), tint)

	# 颈位兽颚（转移到圣母肩环后隐藏原颚；支持嫁接器官）
	var nk_pos := Vector2(-94, -14+hurt*9+fold*9)
	var grafted := bool(limb.get("grafted", false))
	var limb_part := str(limb.get("limb_part", ""))
	if not omit_jaw:
		if not broken:
			var drawn_graft := false
			if grafted:
				_draw_soft_glow(ci, nk_pos, 64.0, Color(0.95, 0.68, 0.25, 0.16 + 0.06 * sin(t_sec * 4.0)), body_xf)
				var g_xf := body_xf * Transform2D(-0.22 + 0.05 * breathe - 0.14 * wind, Vector2(1.25, 1.25), 0.0, nk_pos)
				drawn_graft = _draw_graft_organ(ci, limb_part, g_xf, tint)
				if drawn_graft and fv != "wild" and FACTION_REGIONS.has(fv):
					_draw_faction_piece(ci, fv, "seam", body_xf * Transform2D(-0.2, Vector2.ONE, 0.0, nk_pos), Vector2(80, 34), Vector2(0.5, 0.5), tint)
			if not drawn_graft:
				var h_sp := PartVfx.snap_pulse(t_sec, 2.6, pos.x * 0.017, false)
				var jaw_xf := body_xf * Transform2D(-0.34 + 0.06 * breathe - 0.14 * wind, Vector2(0.24, 0.24), 0.0, nk_pos)
				draw_beast_jaw(ci, jaw_xf, clampf(0.18 + 0.62 * float(h_sp.open) + 0.55 * wind + 0.21*hurt*(1.0+pant), 0.0, 1.0), maxf(wind, float(h_sp.open) * 0.72), tint, false)
				if hurt>0.1 and fold==0.0 and not PartVfx.mild_gore and bool(u.get("hp",0)):
					var drop:=fposmod(t_sec*1.44+pos.x*0.017,1.0)
					var lip:=Vector2(-294,-178)
					ci.draw_set_transform_matrix(jaw_xf)
					ci.draw_line(lip,lip+Vector2(0,50*minf(drop*2,1)),Color(0.95,0.73,0.54,0.65*hurt*(1-drop)),4.0,true)
					ci.draw_circle(lip+Vector2(0,250*drop*drop),7,Color(1.0,0.85,0.66,0.86*hurt*(1-drop)))
				PartVfx.draw_embers(ci, body_xf, nk_pos + Vector2(-46, -24), t_sec, pos.x * 0.013, 0.92 + wind * 0.7, 0.85)
				if float(h_sp.clank) > 0.05:
					PartVfx.draw_clank_spark(ci, body_xf, nk_pos + Vector2(-62, -16), float(h_sp.clank), PI, 0.82)
		else:
			_draw_part(ci, "hound/neck_stump.png", HOUND_PIVOTS.neck_stump, body_xf * Transform2D(0.0, Vector2(0.26, 0.26), 0.0, nk_pos), tint)
			PartVfx.draw_broken_stump_fx(ci, body_xf, nk_pos, t_sec, pos.x * 0.015, false, 0.92)
			PartVfx.draw_embers(ci, body_xf, nk_pos + Vector2(-8, -8), t_sec, pos.x * 0.015 + 0.3, 0.75, 0.75)

	_draw_trait_overlay(ci, traits, body_xf, nk_pos, Vector2(0.24, 0.24), broken, t_sec)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ==============================================================================
# 4. 泵房圣母首领（含炉心发光、调律钟芯、抓取爪、泵臂与肩环融合猎犬兽颚）
# ==============================================================================
func draw_pump_priest(ci: CanvasItem, u: Dictionary, pos: Vector2, sc: float, t: float, hit := 0.0, wind := 0.0, miniature := false):
	var sheet := tex(PUMP_ATLAS)
	if not sheet: return
	var spec: Dictionary = CHASSIS_SPECS.ch_pump_priest
	var limb := _limb_info(u)
	var broken := bool(limb.get("broken", int(u.get("shell",1)) <= 0))
	var fv := str(limb.get("faction_variant", u.get("faction_variant","wild")))
	var decorated := not miniature and FACTION_REGIONS.has(fv)
	var wave := sin(t * 3.4 + pos.x * 0.02)
	var hurt:=injury(u)
	var pulse:=lerpf(heartbeat(t*1.14),heartbeat(t*1.87),hurt)*(1.0-float(u.get("_fall",0)))
	var tint := _tint_for(hit, wind).darkened(0.14 if broken else 0.0)
	var base := Transform2D(0.0, Vector2.ONE * sc, 0, pos)
	if not miniature:
		_draw_contact_shadow(ci, Vector2(0,113), 94, 13, Color(0.02,0,0,0.58), base)
	var body := base * Transform2D(0.026 * wave + 0.12 * hit - 0.085 * wind, Vector2(1.0, 1.0 + 0.018 * wave), 0, Vector2(0, 4 * wave - 6 * wind))
	if decorated:
		_draw_faction_piece(ci, fv, "crest", body.translated_local(spec.crest_local), Vector2(92,74), Vector2(0.5,0.87), tint)
	ci.draw_set_transform_matrix(body.scaled_local(Vector2.ONE * 0.426))
	ci.draw_texture_rect_region(sheet, Rect2(PUMP_BODY.position - Vector2(258,250), PUMP_BODY.size), PUMP_BODY, tint)
	if decorated:
		_draw_faction_piece(ci, fv, "cap", body.translated_local(spec.cap_local), Vector2(58,58), Vector2(0.5,0.5), tint)
	var joint := body.translated_local(spec.stump_local)
	if broken:
		_draw_atlas_organ(ci, sheet, PUMP_SOCKET, joint, 0.0, Vector2.ONE * 0.37, tint)
	elif limb.get("grafted",false):
		var graft := joint.translated_local(Vector2(-6,29)).scaled_local(Vector2.ONE * 0.72)
		if _draw_graft_organ(ci, str(limb.get("limb_part","")), graft, tint) and decorated:
			_draw_faction_piece(ci, fv, "seam", graft, Vector2(67,30), Vector2(0.5,0.5), tint)
	else:
		var size := 1.0 + (0.13+0.05*hurt)*pulse - 0.16 * wind
		if not miniature and not u.has("_fall"):
			ci.draw_set_transform_matrix(body)
			for k in 2:
				var sign_x:=1.0 if k==0 else -1.0
				var last:=Vector2(spec.stump_local)
				for j in range(1,12):
					var f:=j/11.0
					var next:=Vector2(spec.stump_local)+Vector2(sign_x*(13*f+25*sin(f*PI)),88*f)
					var intensity:=lerpf(heartbeat(t*1.14-f*0.5),heartbeat(t*1.87-f*0.5),hurt)
					var tone:=Color("ff8952") if not PartVfx.mild_gore else Color("87d2bd")
					ci.draw_line(last,next,Color(tone,0.14+0.74*intensity),2.0+intensity*2.2,true)
					last=next
		_draw_atlas_organ(ci, sheet, PUMP_GLAND, joint, 0.04 * wave, Vector2(size, 1.0 + 0.06 * pulse + wind * 0.09), tint * Color(1.0 + wind,1.0 + wind * 0.28,1.0))
	if not miniature:
		if broken:
			PartVfx.draw_broken_stump_fx(ci, body, Vector2(spec.stump_local), t, pos.x * 0.015, false, 0.92)
			PartVfx.draw_blood_mist(ci, body, Vector2(spec.stump_local), t, pos.x * 0.015 + 0.3, 0.85, 0.82, Color("ff5c6e"))
		else:
			PartVfx.draw_blood_mist(ci, body, Vector2(spec.stump_local) + Vector2(0, -14), t, pos.x * 0.013, 0.95 + pulse * 0.45 + wind * 0.8, 0.92, Color("ff5062"))
			PartVfx.draw_embers(ci, body, Vector2(spec.stump_local) + Vector2(8, -22), t, pos.x * 0.019, 0.85 + wind * 0.9, 0.82)
			PartVfx.draw_steam_vent(ci, body, Vector2(18, -72), -PI * 0.46, t, pos.x * 0.017, 0.75 + wind * 0.5, 0.76)
		_draw_trait_overlay(ci, u.get("traits",{}), body, spec.stump_local if broken else Vector2(35,-52), Vector2(0.15,0.15), broken, t)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

const MATRON_NEAR := Vector2(306,396) - MATRON_PIVOTS.body
const MATRON_CORE := Vector2(158,422) - MATRON_PIVOTS.body
const MATRON_PIPE := Vector2(100,407) - MATRON_PIVOTS.body
const MATRON_SHOULDER := Vector2(144,408) - MATRON_PIVOTS.body
const MATRON_MUZZLE := Vector2(-181,825) - MATRON_PIVOTS.body

static func matron_transform(pos: Vector2, sc: float, t: float, opts: Dictionary) -> Transform2D:
	var rot := -0.14 * float(opts.get("grab_prog",0)) + 0.06 * float(opts.get("hit_f",0)) - 0.08 * float(opts.get("shoulder_wind",0))
	var offset := Vector2(sin(t * 2.0) * 4.0, 4.0 * sin(t * 2.8))
	return Transform2D(rot, Vector2.ONE * sc * 0.50, 0.0, pos + offset)

static func matron_muzzle(opts: Dictionary) -> Vector2:
	return MATRON_MUZZLE - Vector2(140,200) * float(opts.get("pump_wind",0))

static func matron_anchor(part: int, opts: Dictionary, bud := false) -> Vector2:
	if part == 5: return MATRON_CORE
	if bud: return MATRON_PIPE + Vector2(-123,28)
	var muzzle := matron_muzzle(opts)
	return muzzle.lerp(_solve_2bone(MATRON_SHOULDER,muzzle,350,350,1),0.5)

func draw_matron(ci: CanvasItem, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, opts: Dictionary = {}):
	var hit_f := float(opts.get("hit_f", 0.0))
	var wind := float(opts.get("wind", 0.0))
	var grab_prog := float(opts.get("grab_prog", 0.0))
	var fused := bool(opts.get("fused", false))
	var shoulder_broken := bool(opts.get("shoulder_broken", false))
	var pump_broken := bool(opts.get("pump_broken", false))
	var shoulder_wind := float(opts.get("shoulder_wind", 0.0))
	var tint := _tint_for(hit_f, wind)
	var sheet := tex(PUMP_ATLAS)
	var body_xf := matron_transform(pos,scale_by,t_sec,opts)
	if not opts.get("miniature",false):
		_draw_contact_shadow(ci, Vector2(210,-4), 470, 52, Color(0,0.04,0.05,0.56), Transform2D(0,Vector2.ONE * scale_by * 0.5,0,pos))

	# 局部锚点（相对 matron/body.png 左上角）
	var core_p := MATRON_CORE
	var socket_p := MATRON_NEAR
	var root_p := MATRON_NEAR
	var far_p := MATRON_SHOULDER
	var bell_p := Vector2(488, 440) - MATRON_PIVOTS.body

	# 泵臂（远肩）
	if not pump_broken:
		var muzzle_p := matron_muzzle(opts)
		var mid_p := _solve_2bone(far_p, muzzle_p, 350.0, 350.0, 1.0)
		_draw_bone(ci, "matron/upper.png", MATRON_PIVOTS.upper, far_p, mid_p, 526.0, 0.70, body_xf, tint)
		_draw_bone(ci, "matron/pump.png", MATRON_PIVOTS.pump, muzzle_p, mid_p, 522.0, 0.74, body_xf, tint)

	# 调律钟芯（抓取节拍预告）
	var bell_t := tex("shared/tuning_bell.png")
	if bell_t != null:
		var b_xf := body_xf * Transform2D(0.19 + 0.06 * sin(t_sec * 3.0), Vector2(0.76, 0.76), 0.0, bell_p)
		ci.draw_set_transform_matrix(b_xf)
		ci.draw_texture_rect(bell_t, Rect2(Vector2(-226, -471), bell_t.get_size()), false, tint)
		if not opts.get("miniature", false):
			PartVfx.draw_boss_pulse_wave(ci, body_xf, "boss_bell_wave", bell_p + Vector2(36, -120), 220.0 + grab_prog * 70.0, t_sec, 0.35, 2.5, Color(1.0, 0.88, 0.56, 0.65 + grab_prog * 0.3))
			PartVfx.draw_sacred_motes(ci, body_xf, bell_p + Vector2(36, -120), t_sec, 0.27, 0.85 + grab_prog * 0.8, 1.85)
	if grab_prog > 0.02:
		PartVfx._draw_glow(ci,body_xf,bell_p+Vector2(60,-140),155.0,Color(1.0,0.82,0.42,0.35+0.35*sin(t_sec*9.0)))

	# 圣母躯体
	if opts.get("miniature", false) or not _matron_depth(ci, body_xf, t_sec, tint, wind, grab_prog):
		_draw_part(ci, "matron/body.png", MATRON_PIVOTS.body, body_xf, tint)
	# 空胸座遮住旧躯干的红色核心，远肩断管绘在肩甲之前。
	var heart_broken := bool(opts.get("heart_broken",false))
	if sheet:
		if pump_broken:
			_draw_atlas_organ(ci, sheet, RUPTURE, body_xf.translated_local(MATRON_PIPE), -0.24, Vector2.ONE, tint)
		var chest := body_xf.translated_local(core_p)
		ci.draw_set_transform_matrix(chest)
		ci.draw_circle(Vector2.ZERO,64,Color("1d1013"))
		_draw_atlas_organ(ci, sheet, PUMP_SOCKET, chest, 0, Vector2.ONE, tint)
		if not heart_broken:
			var heat := float(opts.get("heart_wind",0))
			var beat:=lerpf(heartbeat(t_sec*1.05),heartbeat(t_sec*1.78),injury(u))
			var size := 1.0 + 0.14 * beat + 0.18 * heat
			_draw_atlas_organ(ci, sheet, MATRON_HEART, chest, -0.12, Vector2.ONE * size, tint * Color(1.0+heat,1.0+heat*0.48,1.0))
		var growth := float(opts.get("bud",0))
		if growth>0 and (pump_broken or heart_broken):
			var bud_p := matron_anchor(4 if pump_broken else 5, opts, true)
			var bud_size := 0.34 + growth * 0.65 + sin(t_sec * 5.0) * 0.04
			var bud_tint := Color("8e554d") if opts.get("sealed",false) else tint
			_draw_atlas_organ(ci, sheet, FIRE_BUD, body_xf.translated_local(bud_p), -0.28 if pump_broken else 0, Vector2.ONE * bud_size, bud_tint)
			if not opts.get("miniature", false):
				if opts.get("sealed", false):
					PartVfx.draw_embers(ci, body_xf, bud_p, t_sec, 0.44, 1.2, 1.8)
				else:
					PartVfx.draw_blood_mist(ci, body_xf, bud_p, t_sec, 0.31, 0.95 + growth * 0.6, 1.75, Color("ff5c72"))
		var side := int(opts.get("side",-1))
		if not pump_broken and not heart_broken and side in [4,5]:
			ci.draw_set_transform_matrix(body_xf)
			var selected := matron_anchor(side, opts)
			for angle in [0.0,PI]:
				ci.draw_arc(selected,95,angle-0.50,angle+0.50,16,Color("ffdc8c"),7.0,true)

	# 抓取机械爪（近肩，待机周期狠握迸火）
	var m_sp := PartVfx.snap_pulse(t_sec, 2.7, 0.35, true)
	var rest_wrist := Vector2(615 + sin(t_sec * 2.2) * 35.0, 926 + sin(t_sec * 3.0) * 40.0) - MATRON_PIVOTS.body
	var grab_target := Vector2(-420, -490)
	var wrist_p := rest_wrist.lerp(grab_target, grab_prog)
	var c_mid := _solve_2bone(root_p, wrist_p, 385.0, 385.0, -1.0)
	_draw_bone(ci, "matron/upper.png", MATRON_PIVOTS.upper, root_p, c_mid, 526.0, 0.74, body_xf, tint)
	_draw_bone(ci, "matron/pump.png", MATRON_PIVOTS.pump, wrist_p, c_mid, 522.0, 0.76, body_xf, tint)
	var claw_closed: bool = (grab_prog > 0.6) or (grab_prog < 0.08 and float(m_sp.snap) > 0.35)
	var claw_key := "matron/grip.png" if claw_closed else "matron/open.png"
	var claw_pv: Vector2 = MATRON_PIVOTS.grip if claw_closed else MATRON_PIVOTS.open
	_draw_part(ci, claw_key, claw_pv, body_xf * Transform2D(lerpf(-0.68, -0.32, grab_prog) + float(m_sp.open) * 0.14, Vector2(0.69, 0.69), 0.0, wrist_p), tint)
	if not opts.get("miniature", false):
		if float(m_sp.clank) > 0.05 and grab_prog < 0.15:
			PartVfx.draw_clank_spark(ci, body_xf, wrist_p + Vector2(-72, 48), float(m_sp.clank), PI * 0.8, 2.2)
		if grab_prog > 0.05:
			PartVfx.draw_electric_arcs(ci, body_xf, wrist_p + Vector2(-95, -20), wrist_p + Vector2(-20, 85), t_sec, 0.25, Color("ffd875"), 1.25, 2.1)
		# 远肩泵管 & 胸腔锅炉常驻高压蒸汽 + 熔炉热浪环 + 沸血雾；断管/断心处剧烈漏汽冒火
		if not pump_broken:
			var pw := float(opts.get("pump_wind", 0.0))
			PartVfx.draw_steam_vent(ci, body_xf, far_p + Vector2(-36, -65), -PI * 0.65, t_sec, 0.15, 1.15 + wind * 0.5 + pw * 0.8, 2.15)
			var mz := matron_muzzle(opts)
			PartVfx.draw_steam_vent(ci, body_xf, mz + Vector2(-20, -10), PI * 0.85, t_sec, 0.45, 0.95 + pw * 1.1, 1.95)
			if pw > 0.12:
				PartVfx.draw_embers(ci, body_xf, mz, t_sec, 0.19, 1.4, 2.1)
		else:
			PartVfx.draw_broken_stump_fx(ci, body_xf, MATRON_PIPE + Vector2(-24, -18), t_sec, 0.25, true, 2.25)
		if not heart_broken:
			var hw := float(opts.get("heart_wind", 0.0))
			PartVfx.draw_boss_pulse_wave(ci, body_xf, "boss_aura_fire", core_p, 250.0 + hw * 95.0, t_sec, 0.2, clampf(2.3 - hw * 0.9, 1.2, 2.3), Color(1.0, 0.64, 0.30, 0.68 + hw * 0.28))
			PartVfx.draw_steam_vent(ci, body_xf, core_p + Vector2(18, -78), -PI * 0.45, t_sec, 0.58, 1.05 + hw * 0.6, 1.95)
			PartVfx.draw_blood_mist(ci, body_xf, core_p + Vector2(-10, -25), t_sec, 0.41, 0.95 + hw * 0.7, 1.85, Color("ff5842"))
			PartVfx.draw_embers(ci, body_xf, core_p + Vector2(0, 10), t_sec, 0.33, 1.05 + hw * 0.8, 1.85)
		else:
			PartVfx.draw_broken_stump_fx(ci, body_xf, core_p, t_sec, 0.48, true, 2.25)

	# 肩环嫁接接口 + 融合后的猎犬兽颚
	_draw_part(ci, "hound/graft_ring.png", HOUND_PIVOTS.graft_ring, body_xf * Transform2D(0.16, Vector2.ONE * 0.47, 0.0, socket_p), tint)
	if grab_prog > 0.02:
		PartVfx._draw_glow(ci, body_xf, socket_p, 125.0, Color(1.0, 0.82, 0.42, 0.35 + 0.3 * sin(t_sec * 10.0)))
	if fused and not shoulder_broken:
		var fj_sp := PartVfx.snap_pulse(t_sec, 2.6, 0.22, false)
		var jaw_xf := body_xf * Transform2D(1.16 + 0.06 * sin(t_sec * 3.0) - 0.12 * shoulder_wind, Vector2.ONE * 0.51, 0.0, socket_p + Vector2(-12, -16))
		draw_beast_jaw(ci, jaw_xf, clampf(0.22 + 0.58 * float(fj_sp.open) + 0.58 * shoulder_wind, 0.0, 1.0), maxf(shoulder_wind, float(fj_sp.open) * 0.7), tint, false)
		_draw_faction_piece(ci, "brass_order", "seam", body_xf * Transform2D(0.18, Vector2.ONE, 0.0, socket_p + Vector2(0, 32)), Vector2(180, 74), Vector2(0.5, 0.5), tint)
		if not opts.get("miniature", false):
			PartVfx.draw_embers(ci, body_xf, socket_p + Vector2(-68, -95), t_sec, 0.42, 0.95 + shoulder_wind * 0.6, 1.75)
			if float(fj_sp.clank) > 0.05:
				PartVfx.draw_clank_spark(ci, body_xf, socket_p + Vector2(-92, -110), float(fj_sp.clank), -2.2, 1.9)
	elif fused and shoulder_broken:
		_draw_part(ci, "hound/neck_stump.png", HOUND_PIVOTS.neck_stump, body_xf * Transform2D(0.0, Vector2(0.58, 0.58), 0.0, socket_p), tint)

	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ==============================================================================
# 5. 蛛皇母机（8 条三段步足、双排 8 囊、可拆近侧输管步足）与震囊落虱虫群
# ==============================================================================
func _spider_seed(n: float) -> float:
	var v := sin(n * 14.723 + 1.2) * 42511.0
	return v - floorf(v)

func _spider_ramp(t: float, a: float, b: float) -> float:
	var x := clampf((t - a) / maxf(0.0001, b - a), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

func _draw_spider_bone(ci: CanvasItem, k: String, p: Vector2, q: Vector2, thick: float, mirror: float, base_xf: Transform2D, tint: Color):
	var ref := Vector2(1081.0, -3.0) if k == "piston" else (Vector2(1048.0, 6.0) if k == "knee" else Vector2(1109.0, 180.0))
	var v := q - p
	var l := maxf(1.0, v.length())
	var s := thick * mirror
	var span := sqrt(maxf(1.0, l * l - (ref.y * s) * (ref.y * s)))
	var rot := v.angle() - atan2(ref.y * s, span)
	var xf := base_xf * Transform2D(rot, Vector2(span / ref.x, s), 0.0, p)
	_draw_part(ci, "spider/%s.png" % k, SPIDER_PIVOTS[k], xf, tint)

func _spider_egg_pos(i: int, motion: Vector2) -> Vector2:
	var row := i >> 2
	var j := i % 4
	return Vector2(1056.0 + float(j) * 92.0 + float(row) * 3.0, 337.0 - float(j) * 15.0 + float(row) * 85.0) - SPIDER_ORIGIN + motion

func _spider_chain(i: int, t_sec: float, motion: Vector2, wind: float, limp: float, fold:=0.0) -> Array:
	var ls: Array = SPIDER_LEGS[i]
	var hip := Vector2(float(ls[0]), float(ls[1])) - SPIDER_ORIGIN + motion
	var knee_rest := Vector2(float(ls[2]), float(ls[3])) - SPIDER_ORIGIN
	var ankle_rest := Vector2(float(ls[4]), float(ls[5])) - SPIDER_ORIGIN
	var foot_rest := Vector2(float(ls[6]), float(ls[7])) - SPIDER_ORIGIN
	var q := fposmod(t_sec * 0.39 + float(i) * 0.376, 1.0)
	var lift := pow(sin(q / 0.17 * PI), 2.0) * 24.0 * (1.0 - wind) if q < 0.17 else 0.0
	var knee := knee_rest + motion * 0.72 + Vector2(0.0, wind * (23.0 if (i % 2) == 1 else -11.0) + limp * 8.0)
	var foot := foot_rest + Vector2((-1.0 if float(ls[6]) < float(ls[0]) else 1.0) * lift * 0.64, -lift)
	foot.x=lerpf(foot.x,hip.x,fold*0.54)
	knee.y+=fold*44
	var a := (ankle_rest - knee_rest).length()
	var c := (foot_rest - ankle_rest).length()
	var ab := foot - knee
	var reach := maxf(1.0, ab.length())
	var l := clampf((a * a - c * c + reach * reach) / (2.0 * reach), -a + 0.01, a - 0.01)
	var h := sqrt(maxf(0.0, a * a - l * l))
	var side_sign := signf((foot_rest.x - knee_rest.x) * (ankle_rest.y - knee_rest.y) - (foot_rest.y - knee_rest.y) * (ankle_rest.x - knee_rest.x))
	if side_sign == 0.0:
		side_sign = 1.0
	var ankle := Vector2(
		knee.x + (ab.x * l - side_sign * ab.y * h) / reach,
		knee.y + (ab.y * l + side_sign * ab.x * h) / reach
	)
	return [hip, knee, ankle, foot, float(ls[8])]

func draw_spider(ci: CanvasItem, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, opts: Dictionary = {}):
	var limb := _limb_info(u)
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var broken := bool(limb.get("broken", false)) or int(u.get("shell", 1)) <= 0
	var traits: Dictionary = u.get("traits", {})
	var hit_f := float(opts.get("hit_f", 0.0))
	var wind := clampf(float(opts.get("wind", 0.0)), 0.0, 1.0)
	var shaking := bool(opts.get("shaking", false))
	var sac_states: Array = opts.get("sac_states", [0, 0])
	var sac_ages: Array = opts.get("sac_ages", [0.0, 0.0])
	var tint := _tint_for(hit_f, wind)
	var hurt:=injury(u)
	var fold:=float(u.get("_fall",0))
	var limp := 1.0 if broken else 0.0
	var shake := sin(t_sec * TAU * 6.0) if (shaking and not broken) else 0.0
	var motion := Vector2(
		sin(t_sec * 1.37) * 4.0 + shake * 7.0 + wind * 18.0 + hit_f * 26.0,
		sin(t_sec * 2.8) * 8.0 + shake * 12.0 - wind * 45.0 + limp * 16.0+hurt*(26+9*sin(t_sec*8))+fold*106
	)
	var base := Transform2D(0.0, Vector2.ONE * (0.34 * scale_by), 0.0, pos)

	# 底层接触影与蓄力琥珀底光（对齐脚尖 y≈268）
	_draw_contact_shadow(ci, Vector2(0.0, 268.0), 540.0, 68.0, Color(0.0, 0.04, 0.06, 0.56), base)
	if wind > 0.05:
		_draw_contact_shadow(ci, Vector2(14.0, 268.0), 300.0, 54.0, Color(1.0, 0.44, 0.08, 0.24 * wind), base)

	# 5 条远侧/后侧步足（索引 0..4）
	for i in range(5):
		var ch := _spider_chain(i, t_sec, motion, wind, limp, fold)
		var hip: Vector2 = ch[0]
		var knee: Vector2 = ch[1]
		var ankle: Vector2 = ch[2]
		var foot: Vector2 = ch[3]
		var w: float = ch[4]
		var dir_x := -1.0 if foot.x < hip.x else 1.0
		var l_tint := tint.darkened(0.22)
		_draw_spider_bone(ci, "piston", hip, knee, 0.244 * w, dir_x, base, l_tint)
		_draw_spider_bone(ci, "knee", knee, ankle, 0.246 * w, dir_x, base, l_tint)
		_draw_spider_bone(ci, "needle", ankle, foot, 0.221 * w, dir_x, base, l_tint)

	# 腹甲与阵营叠层
	var body_pos := Vector2(1180.0, 292.0) - SPIDER_ORIGIN + motion
	_draw_part(ci, "spider/body.png", SPIDER_PIVOTS.body, base * Transform2D(0.014 * sin(t_sec * 2.8), Vector2(0.566, 0.559), 0.0, body_pos), tint)
	if fv != "wild" and FACTION_REGIONS.has(fv):
		_draw_faction_piece(ci, fv, "crest", base * Transform2D(0.08, Vector2.ONE, 0.0, body_pos + Vector2(65, -245)), Vector2(460, 420), Vector2(0.5, 0.855), tint)
		_draw_faction_piece(ci, fv, "seam", base * Transform2D(0.0, Vector2.ONE, 0.0, body_pos + Vector2(-90, -10)), Vector2(360, 160), Vector2(0.5, 0.5), tint)

	# 头胸与复眼微光
	var neck_pos := Vector2(1031.0, 290.0) - SPIDER_ORIGIN + motion
	var head_ang := 0.026 * sin(t_sec * 2.8) - 0.102 * wind - 0.146 * limp
	_draw_part(ci, "spider/head.png", SPIDER_PIVOTS.head, base * Transform2D(head_ang, Vector2(0.487, 0.485), 0.0, neck_pos), tint)
	var eye_p := neck_pos + Vector2(-372.0 * cos(head_ang) - 184.0 * sin(head_ang), -372.0 * sin(head_ang) + 184.0 * cos(head_ang))
	_draw_soft_glow(ci, eye_p, 52.0, Color(1.0, 0.28, 0.04, 0.42 + 0.34 * wind), base)

	# 腹下双排 8 枚琥珀脓囊（row 0 = 第 1 拨，row 1 = 第 2 拨）
	for i in range(8):
		var row := i >> 2
		var st := int(sac_states[row]) if row < sac_states.size() else 0
		var age := float(sac_ages[row]) if row < sac_ages.size() else 0.0
		var ep := _spider_egg_pos(i, motion)
		var size := 1.0 - 0.055 * absf(float(i % 4) - 1.5)
		var q := (1.0 + 0.024 * sin(3.8 * t_sec + float(i)) + 0.084 * wind + 0.034 * wind * sin(14.0 * t_sec + float(i) * 0.7)) * 0.204 * size
		_draw_contact_shadow(ci, ep + Vector2(0.0, -8.0), 74.0, 62.0, Color(0.10, 0.02, 0.0, 0.76), base)
		if st == 0:
			var ripple:=heartbeat(t_sec*1.08-0.13*float(i%4)-row*0.48)
			var full_s := q * (1.0 - 0.09 * limp + ripple*(0.13+0.12*wind))
			_draw_part(ci, "spider/full.png", SPIDER_PIVOTS.full, base * Transform2D(0.06 * sin(float(i) + t_sec), Vector2(full_s, full_s * 1.05), 0.0, ep), tint)
			var f := (0.101 + 0.008 * sin(t_sec * 2.7 + float(i))) * size
			var mv := (4.0+wind*7.0+ripple*4.0)*sin(10.0*t_sec+float(i))
			var b_key := "strideA" if sin(9.0 * t_sec + float(i) * 2.0) > 0.0 else "strideB"
			_draw_part(ci, "spider/%s.png" % b_key, SPIDER_PIVOTS[b_key], base * Transform2D(-0.74 + 0.13 * sin(5.0 * t_sec + float(i)), Vector2(f * 1.25, f * 1.49), 0.0, ep + Vector2(mv, 8.0 + mv * 0.5)), Color(0.18, 0.08, 0.04, 0.30))
			_draw_soft_glow(ci, ep + Vector2(0.0, 14.0), 56.0, Color(1.0, 0.62, 0.14, 0.32 + 0.42 * wind * (0.5 + 0.5 * cos(11.0 * t_sec + float(i)))), base)
		elif st == 1:
			var empty := _spider_ramp(age, 0.21, 0.51)
			if empty < 0.99:
				_draw_part(ci, "spider/split.png", SPIDER_PIVOTS.split, base * Transform2D(0.025, Vector2(q, q * 1.1), 0.0, ep + Vector2(0.0, 6.0)), Color(tint.r, tint.g, tint.b, 1.0 - empty))
			if empty > 0.01:
				_draw_part(ci, "spider/spent.png", SPIDER_PIVOTS.spent, base * Transform2D(-0.15, Vector2(0.192 * size, 0.191 * size), 0.0, ep + Vector2(0.0, -8.0)), Color(tint.r, tint.g, tint.b, empty))
		else:
			_draw_part(ci, "spider/spent.png", SPIDER_PIVOTS.spent, base * Transform2D(-0.15, Vector2(0.192 * size, 0.191 * size), 0.0, ep + Vector2(0.0, -8.0)), tint)

	# 3 条近侧步足（索引 5, 6, 7；索引 7 为可拆输管步足，支持嫁接器官）
	var sp_grafted := bool(limb.get("grafted", false))
	var sp_lp := str(limb.get("limb_part", ""))
	for i in [5, 6, 7]:
		var lost: bool = (int(i) == 7 and broken)
		if lost:
			var stump_p := Vector2(863.0, 416.0) - SPIDER_ORIGIN + motion
			_draw_part(ci, "spider/stump.png", SPIDER_PIVOTS.stump, base * Transform2D(-0.4, Vector2(0.202, 0.20), 0.0, stump_p), tint)
			continue
		if int(i) == 7 and sp_grafted:
			var stump_p := Vector2(863.0, 416.0) - SPIDER_ORIGIN + motion
			_draw_part(ci, "spider/stump.png", SPIDER_PIVOTS.stump, base * Transform2D(-0.4, Vector2(0.202, 0.20), 0.0, stump_p), tint)
			_draw_soft_glow(ci, stump_p, 110.0, Color(0.95, 0.68, 0.25, 0.22 + 0.08 * sin(t_sec * 4.0)), base)
			var g_xf := base * Transform2D(-0.18 - 0.14 * wind, Vector2(2.8, 2.8), 0.0, stump_p)
			if _draw_graft_organ(ci, sp_lp, g_xf, tint):
				if fv != "wild" and FACTION_REGIONS.has(fv):
					_draw_faction_piece(ci, fv, "seam", base * Transform2D(-0.2, Vector2(2.4, 2.4), 0.0, stump_p), Vector2(78, 34), Vector2(0.5, 0.5), tint)
				continue
		var ch := _spider_chain(i, t_sec, motion, wind, limp, fold)
		var hip: Vector2 = ch[0]
		var knee: Vector2 = ch[1]
		var ankle: Vector2 = ch[2]
		var foot: Vector2 = ch[3]
		var w: float = ch[4]
		var dir_x := -1.0 if foot.x < hip.x else 1.0
		_draw_spider_bone(ci, "piston", hip, knee, 0.244 * w, dir_x, base, tint)
		_draw_spider_bone(ci, "knee", knee, ankle, 0.246 * w, dir_x, base, tint)
		_draw_spider_bone(ci, "needle", ankle, foot, 0.221 * w, dir_x, base, tint)
		if i == 7:
			var intensity := 0.34 + wind * 0.56 + 0.16 * sin(t_sec * 13.0)
			_draw_soft_glow(ci, hip, 58.0, Color(1.0, 0.54, 0.08, intensity), base)
			if wind > 0.05:
				var pq := fposmod(t_sec * 2.7, 1.0)
				_draw_soft_glow(ci, hip.lerp(knee, pq), 30.0, Color(1.0, 0.84, 0.32, wind * 0.90), base)

	# 特性叠件（棘壳 / 断足再生肉芽）+ 双关节液压蒸汽/震囊热浪沸雾/断足短路火星
	var sp_stump := Vector2(863.0, 416.0) - SPIDER_ORIGIN + motion
	if broken:
		PartVfx.draw_broken_stump_fx(ci, base, sp_stump, t_sec, 0.22, true, 2.25)
	else:
		PartVfx.draw_steam_vent(ci, base, body_pos + Vector2(-120.0, -140.0), -PI * 0.62, t_sec, 0.18, 0.92 + wind * 0.6, 2.0)
		PartVfx.draw_steam_vent(ci, base, body_pos + Vector2(180.0, -110.0), -PI * 0.35, t_sec, 0.65, 0.85 + wind * 0.6, 1.85)
		PartVfx.draw_embers(ci, base, body_pos + Vector2(60.0, 95.0), t_sec, 0.52, 0.95 + wind * 0.7, 1.9)
		if shaking or wind > 0.2:
			PartVfx.draw_boss_pulse_wave(ci, base, "boss_aura_fire", body_pos + Vector2(30.0, 65.0), 340.0, t_sec, 0.12, 1.5, Color(1.0, 0.68, 0.24, 0.75))
			PartVfx.draw_blood_mist(ci, base, body_pos + Vector2(40.0, 95.0), t_sec, 0.28, 1.15, 2.0, Color("ff7832"))
			PartVfx.draw_electric_arcs(ci, base, sp_stump + Vector2(-80, -40), sp_stump + Vector2(110, 60), t_sec, 0.35, Color("ffc857"), 1.15, 2.1)
	var trait_p := sp_stump if broken else (body_pos + Vector2(0.0, -140.0))
	_draw_trait_overlay(ci, traits, base, trait_p, Vector2(0.62, 0.62), broken, t_sec)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

func draw_spider_swarm(ci: CanvasItem, waves: Array, host_pos_map: Dictionary, hero_pos: Vector2, t_sec: float, clock: int, low_fx: bool = false):
	if waves.is_empty():
		return
	var count := 3 if low_fx else 4
	for w in waves:
		var swept := bool(w.get("swept", false))
		var hit_done := bool(w.get("hit", false))
		var rel_at := int(w.get("released_at", clock))
		var age := float(clock - rel_at) * 0.01
		var sweep_d := 0.0
		if swept:
			sweep_d = clampf(float(clock - int(w.get("swept_at", clock))) / 65.0, 0.0, 1.0)
			if sweep_d >= 1.0:
				continue
			age = maxf(0.0, float(int(w.get("swept_at", clock)) - rel_at) * 0.01)
		if hit_done and age > 2.05:
			continue
		var h_idx := int(w.get("host_idx", -1))
		var host_p: Vector2 = host_pos_map.get(h_idx, Vector2(1060.0, 560.0))
		var wave_no := int(w.get("wave_no", 0))
		# 扑击前的琥珀齿形预告环
		if not swept and not hit_done and age >= 1.45 and age < 1.80:
			var f := clampf((age - 1.45) / 0.35, 0.0, 1.0)
			ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, 0.24), 0.0, hero_pos + Vector2(96.0, -4.0)))
			ci.draw_arc(Vector2.ZERO, 96.0 - 62.0 * f, 0.0, TAU, 28, Color(1.0, 0.60, 0.22, 0.85 - f * 0.2), 2.5)
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		for j in range(count - 1, -1, -1):
			var idx := wave_no * 4 + j
			var drop := clampf(age / 0.25, 0.0, 1.0)
			var drop_ease := 1.0 - (1.0 - drop) * (1.0 - drop)
			var run := clampf((age - 0.25) / 1.20, 0.0, 1.0)
			var wait_x := hero_pos.x + 125.0 + float(j) * 48.0 + (20.0 if wave_no == 1 else 0.0)
			var start_p := host_p + Vector2(-18.0 + float(j) * 20.0, -28.0 + float(wave_no) * 16.0)
			var ground_y := hero_pos.y + 8.0 + float(j) * 6.0 - (24.0 if wave_no == 1 else 0.0) + sin(PI * run) * (-22.0 if wave_no == 1 else 18.0)
			var land_x := start_p.x - 56.0 + float(j) * 8.0
			var jump := _spider_ramp(age, 1.52 + 0.019 * float(j), 1.80)
			var gait := sin(age * 36.0 + float(idx) * 4.0)
			var bx := lerpf(start_p.x, land_x, drop_ease) + (wait_x - land_x) * run
			var by := lerpf(start_p.y + 20.0, ground_y - 16.0, drop * drop)
			if age > 0.25 and age < 0.40:
				by -= 12.0 * sin((age - 0.25) / 0.15 * PI)
			elif age >= 0.40 and age < 1.45:
				by -= absf(gait) * 6.0
			bx = lerpf(bx, hero_pos.x + 58.0 + float(j) * 12.0, jump)
			by -= jump * (38.0 + _spider_seed(float(idx) + 27.0) * 52.0) + sin(PI * jump) * (36.0 + _spider_seed(float(idx) + 15.0) * 44.0)
			var key := "jump" if (age < 0.28 or age > 1.52 + float(j) * 0.019) else ("ready" if age > 1.45 else ("strideA" if gait < 0.0 else "strideB"))
			var ang := ((1.0 - drop) * (3.1 if (idx % 2) == 1 else -2.9)) if age < 0.25 else (jump * 0.95 - 0.025)
			var sz := (0.145 - float(j) * 0.006) * (0.92 if wave_no == 1 else 1.0)
			var alpha := 1.0
			# 地面影
			if not swept and not hit_done:
				_draw_contact_shadow(ci, Vector2(bx, ground_y + 2.0), 36.0, 7.0, Color(0.0, 0.02, 0.04, 0.72), Transform2D.IDENTITY)
			# 落地水花环
			if age >= 0.25 and age < 0.56 and not swept:
				var rf := (age - 0.25) / 0.31
				ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, 0.18), 0.0, Vector2(land_x, ground_y)))
				ci.draw_arc(Vector2.ZERO, 12.0 + rf * 78.0, 0.0, TAU, 18, Color(0.58, 0.90, 0.95, 0.72 * (1.0 - rf)), 1.6)
				ci.draw_set_transform_matrix(Transform2D.IDENTITY)
			if swept:
				bx += sweep_d * (110.0 + _spider_seed(float(idx)) * 190.0)
				by += sweep_d * sweep_d * 290.0 - sweep_d * (340.0 + 120.0 * _spider_seed(float(idx)))
				ang += sweep_d * (5.5 + _spider_seed(float(idx) + 4.0) * 4.5)
				alpha = 1.0 - _spider_ramp(sweep_d, 0.43, 1.0)
				key = "jump"
				_draw_soft_glow(ci, Vector2(bx, by), 30.0, Color(0.28, 0.98, 1.0, alpha * 0.58), Transform2D.IDENTITY)
			elif hit_done:
				var hd := clampf((age - 1.80) / 0.25, 0.0, 1.0)
				bx += hd * 36.0
				by += hd * 58.0
				alpha = 1.0 - hd
			_draw_part(ci, "spider/%s.png" % key, SPIDER_PIVOTS[key], Transform2D(ang, Vector2(sz, sz), 0.0, Vector2(bx, by)), Color(1, 1, 1, alpha))
			if not swept and not hit_done and age > 0.32 and age < 1.45:
				_draw_soft_glow(ci, Vector2(bx + 4.0, by - 9.0), 12.0, Color(1.0, 0.62, 0.08, 0.38), Transform2D.IDENTITY)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ==============================================================================
# 6. 首轮 10 套非首领底盘统一接口：查询、嫁接件绘制、肉渠拆件、骨钟叠层、圣骸浮体、技能起点与飞肢
# ==============================================================================
static func chassis_id_for(zone: String, species: int) -> String:
	var s := clampi(species, 0, 3)
	match zone:
		"reef":
			return ["ch_mantis", "ch_crab", "ch_toad", "ch_brood"][s]
		"bell":
			return ["ch_gear_guard", "ch_golem", "ch_vulture", "ch_tuner"][s]
		"furnace":
			return ["ch_abyss_hound", "ch_sentinel", "ch_spider", "ch_pump_priest"][s]
		"spire":
			return SPIRE_IDS[s]
		"chamber":
			return ["ch_fission_angel", "ch_gold_gear_guard", "ch_sacred_mimic", "ch_law_enforcer"][s]
		"endless":
			return ["ch_gear_guard", "ch_golem", "ch_sacred_seraph", "ch_tuner"][s]
		_:
			return ["ch_gear_guard", "ch_golem", "ch_vulture", "ch_tuner"][s]

func skill_origin(zone: String, species: int, _u: Dictionary, pos: Vector2, scale_by: float = 1.0) -> Vector2:
	var cid := chassis_id_for(zone, species)
	var spec: Dictionary = CHASSIS_SPECS.get(cid, {})
	var off: Vector2 = spec.get("skill_origin_local", Vector2(-56.0, -16.0))
	return pos + off * scale_by

func _draw_graft_organ(ci: CanvasItem, limb_part: String, socket_xf: Transform2D, tint: Color) -> bool:
	if limb_part == "back_hive":
		_draw_part(ci, "crab/hive.png", CRAB_PIVOTS.hive, socket_xf * Transform2D(0.0, Vector2(0.18, 0.17), 0.0, Vector2.ZERO), tint)
		return true
	if limb_part == "arm_drill":
		_draw_part(ci, "crab/drill.png", CRAB_PIVOTS.drill, socket_xf * Transform2D(0.18, Vector2(0.18, 0.18), 0.0, Vector2.ZERO), tint)
		return true
	if "lung" in limb_part:
		_draw_part(ci, "crab/lung.png", CRAB_PIVOTS.lung, socket_xf * Transform2D(0.0, Vector2(0.16, 0.16), 0.0, Vector2.ZERO), tint)
		return true
	if limb_part == "arm_blade":
		var t_arm := tex("shared/shared_arms.png")
		if t_arm == null: return false
		var r_hook: Rect2 = SHARED_ARM_REGIONS.hook.rect
		var p_hook: Vector2 = SHARED_ARM_REGIONS.hook.pivot
		ci.draw_set_transform_matrix(socket_xf * Transform2D(-0.14, Vector2(0.20, 0.20), 0.0, Vector2.ZERO))
		ci.draw_texture_rect_region(t_arm, Rect2(-p_hook, r_hook.size), r_hook, tint)
		return true
	if limb_part == "arm_shield":
		var t_arm2 := tex("shared/shared_arms.png")
		if t_arm2 == null: return false
		var r_saw: Rect2 = SHARED_ARM_REGIONS.saw.rect
		var p_saw: Vector2 = SHARED_ARM_REGIONS.saw.pivot
		ci.draw_set_transform_matrix(socket_xf * Transform2D(-0.12, Vector2(0.20, 0.20), 0.0, Vector2.ZERO))
		ci.draw_texture_rect_region(t_arm2, Rect2(-p_saw, r_saw.size), r_saw, tint)
		return true
	if limb_part == "gland_eye":
		var t_org := tex("shared/shared_organs.png")
		if t_org == null: return false
		var r_eye: Rect2 = SHARED_ORGAN_REGIONS.eye.rect
		var p_eye: Vector2 = SHARED_ORGAN_REGIONS.eye.pivot
		ci.draw_set_transform_matrix(socket_xf * Transform2D(-0.08, Vector2(0.22, 0.22), 0.0, Vector2.ZERO))
		ci.draw_texture_rect_region(t_org, Rect2(-p_eye, r_eye.size), r_eye, tint)
		return true
	if limb_part == "gland_venom":
		var t_org2 := tex("shared/shared_organs.png")
		if t_org2 == null: return false
		var r_ven: Rect2 = SHARED_ORGAN_REGIONS.venom.rect
		var p_ven: Vector2 = SHARED_ORGAN_REGIONS.venom.pivot
		ci.draw_set_transform_matrix(socket_xf * Transform2D(0.0, Vector2(0.22, 0.22), 0.0, Vector2.ZERO))
		ci.draw_texture_rect_region(t_org2, Rect2(-p_ven, r_ven.size), r_ven, tint)
		return true
	return false

# 肉渠拆分底盘：螳螂(0)、毒蟾(2)、修复母虫(3)
func draw_split_reef(ci: CanvasItem, sp: int, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, hit_f: float = 0.0, wind: float = 0.0):
	var t_sheet := tex("res://art/reef/enemies.png")
	if t_sheet == null or sp < 0 or sp > 3:
		return
	var cid := chassis_id_for("reef", sp)
	var spec: Dictionary = CHASSIS_SPECS[cid]
	var limb := _limb_info(u)
	var limb_part := str(limb.get("limb_part", ""))
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var grafted := bool(limb.get("grafted", false))
	var broken := bool(limb.get("broken", false)) or int(u.get("shell", 1)) <= 0
	var traits: Dictionary = u.get("traits", {})
	var wave := lerpf(sin(t_sec * 3.6 + pos.x * 0.04),sin(t_sec*8.2+pos.x*0.02)*1.5,injury(u)*0.78)
	var b_sc: float = [0.84, 0.88, 0.86, 0.82][sp]
	var sx := scale_by * b_sc * (1.0 + 0.025 * wave + wind * 0.09 - hit_f * 0.10)
	var sy := scale_by * b_sc * (1.0 - 0.024 * wave - wind * 0.08 + hit_f * 0.09)
	var rot := hit_f * 0.14 - wind * 0.07 + 0.015 * wave
	var tint := _tint_for(hit_f, wind)
	var base := Transform2D(0.0, Vector2.ONE * scale_by, 0.0, pos)

	_draw_contact_shadow(ci, Vector2(0.0, 82.0), 132.0, 20.0, Color(0, 0.04, 0.04, 0.62), base)
	if grafted and not broken:
		_draw_soft_glow(ci, Vector2(0.0, -24.0), 96.0, Color(0.95, 0.68, 0.25, 0.14 + 0.06 * sin(t_sec * 4.0)), base)
	if wind > 0.05:
		_draw_soft_glow(ci, Vector2.ZERO, 138.0, Color(1.0, 0.42, 0.16, 0.24 * wind), base)

	var body_xf := Transform2D(rot, Vector2(sx, sy), 0.0, pos)
	if fv != "wild" and FACTION_REGIONS.has(fv):
		var cr_p: Vector2 = spec.crest_local
		_draw_faction_piece(ci, fv, "crest", base * Transform2D(rot * 0.5, Vector2.ONE, 0.0, cr_p), Vector2(108, 96), Vector2(0.5, 0.855), tint)

	var br: Rect2 = REEF_BODY_REGIONS[sp]
	ci.draw_set_transform_matrix(body_xf)
	ci.draw_texture_rect_region(t_sheet, Rect2(-br.size * 0.5, br.size), br, tint)

	if fv != "wild" and FACTION_REGIONS.has(fv):
		var cp_p: Vector2 = spec.cap_local
		_draw_faction_piece(ci, fv, "cap", base * Transform2D(rot * 0.5, Vector2.ONE, 0.0, cp_p), Vector2(72, 76), Vector2(0.5, 0.5), tint)

	var sock_p: Vector2 = spec.stump_local
	var sock_xf := base * Transform2D(rot, Vector2.ONE, 0.0, sock_p)
	if not broken:
		var drawn_graft := false
		if grafted:
			drawn_graft = _draw_graft_organ(ci, limb_part, sock_xf, tint)
		if not drawn_graft:
			var lr: Rect2 = REEF_LIMB_REGIONS[sp]
			var l_sc: float = [0.56, 0.78, 0.62, 0.56][sp]
			var l_rot: float = [-0.18 + wave * 0.12 - wind * 0.28, wave * 0.03, wave * 0.05, -wave * 0.06][sp]
			var pulse := 1.0 + 0.05 * sin(t_sec * 5.0 + float(sp)) if sp in [2, 3] else 1.0
			var m_sp := PartVfx.snap_pulse(t_sec, 2.6, pos.x * 0.013 + float(sp) * 0.2, false) if sp == 0 else {"open": 0.0, "clank": 0.0}
			ci.draw_set_transform_matrix(sock_xf * Transform2D(l_rot - 0.18 * float(m_sp.open), Vector2.ONE * (b_sc * l_sc * pulse), 0.0, Vector2.ZERO))
			ci.draw_texture_rect_region(t_sheet, Rect2(-lr.size * 0.5, lr.size), lr, tint)
			if sp == 0 and float(m_sp.clank) > 0.05:
				PartVfx.draw_clank_spark(ci, base, sock_p + Vector2(-42, -16), float(m_sp.clank), PI, 0.78)
			elif sp in [2, 3]:
				PartVfx.draw_spores(ci, base, sock_p + Vector2(0, -18), t_sec, pos.x * 0.015 + float(sp) * 0.3, Color("76f5a4"), 0.96 + wind * 0.5, 0.92)
		if (fv != "wild" or grafted) and FACTION_REGIONS.has(fv):
			_draw_faction_piece(ci, fv, "seam", base * Transform2D(rot, Vector2.ONE, 0.0, spec.seam_local), Vector2(72, 32), Vector2(0.5, 0.5), tint)
	else:
		var st_path := str(spec.stump_asset)
		var st_piv: Vector2 = SENTINEL_PIVOTS.arm_stump if st_path == "sentinel/arm_stump.png" else CRAB_PIVOTS.socket
		var st_sc := 0.22 if st_path == "sentinel/arm_stump.png" else 0.11
		_draw_soft_glow(ci, sock_p, 38.0, Color(0.95, 0.26, 0.22, 0.55 + 0.2 * wave), base)
		_draw_part(ci, st_path, st_piv, sock_xf * Transform2D(0.0, Vector2.ONE * st_sc, 0.0, Vector2.ZERO), tint)
		PartVfx.draw_broken_stump_fx(ci, base, sock_p, t_sec, pos.x * 0.019 + float(sp) * 0.2, sp == 1, 0.86)

	var trait_p: Vector2 = sock_p if broken else Vector2(0.0, -48.0)
	_draw_trait_overlay(ci, traits, base, trait_p, Vector2(0.16, 0.16), broken, t_sec)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_atlas_organ(ci: CanvasItem, sheet: Texture2D, rig: Dictionary, joint: Transform2D, angle: float, stretch: Vector2, tint: Color):
	var region: Rect2 = rig.organ
	ci.draw_set_transform_matrix(joint * Transform2D(angle, stretch * float(rig.size), 0.0, Vector2.ZERO))
	ci.draw_texture_rect_region(sheet, Rect2(region.position - Vector2(rig.pivot), region.size), region, tint)

const DEPTH_DIR := "res://art/chamber/depth/"
const CREATOR_LAYERS := ["layer_0_back_hoses","layer_1_veins","layer_2_skirt","layer_3_torso_arm","layer_4_head_crown"]
const CHAMBER_LAYERS := ["bg_0_far","bg_1_mid_heart","bg_2_front_pillars"]
const GRID_X := 12
const GRID_Y := 20
var _grid_uv := PackedVector2Array()
var _grid_indices := PackedInt32Array()

func _ensure_grid():
	if not _grid_uv.is_empty():return
	for y in GRID_Y+1:
		for x in GRID_X+1:
			var i:=_grid_uv.size()
			_grid_uv.append(Vector2(float(x)/GRID_X,float(y)/GRID_Y))
			if x<GRID_X and y<GRID_Y:
				var j:=i+GRID_X+1
				_grid_indices.append_array(PackedInt32Array([i,i+1,j,j,i+1,j+1]))

func _load_boss_layers(paths: Array, expected: Vector2) -> Array[Texture2D]:
	var pieces: Array[Texture2D] = []
	for path in paths:
		var img := tex(str(path))
		if not img or img.get_size() != expected:
			return []
		pieces.append(img)
	return pieces

const WARDEN_PIVOT := Vector2(346,500)
const WARDEN_PORTS := [Vector2(147,260),Vector2(534,261)]
const CLOCK_PIVOT := Vector2(296.5,353)
const CLOCK_HAND := Vector2(39,445)
const CLOCK_CHEST := Vector2(230,254)

static func shell_offset(uv:Vector2,t:float,wind:float)->Vector2:
	var breath := sin(t*2.6)
	return Vector2((uv.x-0.5)*14.0*breath,-5.0*breath-4.0*wind)*(1.0-smoothstep(0.68,0.85,uv.y))

static func warden_port(part:int,t:float,wind:float)->Vector2:
	var pixel:Vector2=WARDEN_PORTS[part-4]
	return pixel-WARDEN_PIVOT+shell_offset(pixel/Vector2(752,511),t,wind)

static func clock_offset(uv:Vector2,t:float,wind:float)->Vector2:
	var yaw := sin(t*1.25)*0.22-wind*0.30
	return Vector2(24.0*yaw,-3.5*sin(t*2.5)-5.0*wind)*(1.0-smoothstep(0.55,0.88,uv.y))

func draw_warden_body_depth(ci: CanvasItem, xf: Transform2D, t: float, tint: Color, wind: float) -> bool:
	var pieces := _load_boss_layers(WARDEN_LAYERS, Vector2(752, 511))
	if pieces.is_empty():
		return false
	_ensure_grid()
	ci.draw_set_transform_matrix(xf)
	var yaw := sin(t * 1.35) * 0.20 - wind * 0.28
	var breath := sin(t * 2.6)
	var pivot := WARDEN_PIVOT
	var pts := PackedVector2Array()
	var colors := PackedColorArray()
	pts.resize(_grid_uv.size())
	colors.resize(pts.size())
	for layer in pieces.size():
		for i in pts.size():
			var uv := _grid_uv[i]
			var p := uv * Vector2(752.0, 511.0) - pivot
			var ground := 1.0 - smoothstep(0.76, 0.90, uv.y)
			match layer:
				0:
					p.x -= 22.0 * yaw * ground
					p.y += (1.0 - smoothstep(0.0, 0.45, uv.y)) * 3.5 * sin(t * 6.5 + uv.x * 5.0)
				1:
					p += shell_offset(uv,t,wind)
				2:
					p.x += 24.0 * yaw * ground
					p.y -= ground * 3.0 * breath
			pts[i] = p
			var glint := 0.0
			if layer >= 1:
				var band := uv.x + uv.y * 0.40 - 0.65 - 0.8 * sin(t * 0.95) - wind * 0.25
				glint = (0.14 if layer == 2 else 0.08) * exp(-band * band * 70.0)
			colors[i] = tint * Color(1.0 + glint, 1.0 + glint * 0.82, 1.0 + glint * 0.52)
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _grid_indices, pts, colors, _grid_uv, PackedInt32Array(), PackedFloat32Array(), pieces[layer].get_rid())
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return true

func draw_overseer_body_depth(ci: CanvasItem, xf: Transform2D, t: float, tint: Color, wind: float) -> bool:
	var pieces := _load_boss_layers(OVERSEER_LAYERS, Vector2(593, 706))
	if pieces.is_empty():
		return false
	_ensure_grid()
	ci.draw_set_transform_matrix(xf)
	var yaw := sin(t * 1.25) * 0.22 - wind * 0.30
	var breath := sin(t * 2.5)
	var tick := sin(t * 8.0) * 0.5 + 0.5
	var pivot := CLOCK_PIVOT
	var pts := PackedVector2Array()
	var colors := PackedColorArray()
	pts.resize(_grid_uv.size())
	colors.resize(pts.size())
	for layer in pieces.size():
		for i in pts.size():
			var uv := _grid_uv[i]
			var p := uv * Vector2(593.0, 706.0) - pivot
			var upper := 1.0 - smoothstep(0.55, 0.88, uv.y)
			match layer:
				0:
					p.x -= 26.0 * yaw * upper
					p.y += upper * (2.5 * tick - 3.0 * breath)
				1:
					var chest := smoothstep(0.22, 0.34, uv.y) * (1.0 - smoothstep(0.46, 0.62, uv.y))
					p.x += (uv.x - 0.5) * 11.0 * breath * chest
				2:
					p += clock_offset(uv,t,wind)
			pts[i] = p
			var glint := 0.0
			if layer == 2:
				var band := uv.x + uv.y * 0.35 - 0.62 - 0.9 * sin(t * 0.9) - wind * 0.26
				glint = 0.18 * exp(-band * band * 75.0)
			colors[i] = tint * Color(1.0 + glint, 1.0 + glint * 0.86, 1.0 + glint * 0.54)
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _grid_indices, pts, colors, _grid_uv, PackedInt32Array(), PackedFloat32Array(), pieces[layer].get_rid())
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return true

func _matron_depth(ci: CanvasItem, body_xf: Transform2D, t: float, tint: Color, wind: float, grab_prog: float) -> bool:
	var pieces := _load_boss_layers(MATRON_LAYERS, Vector2(704, 1254))
	if pieces.is_empty():
		return false
	_ensure_grid()
	ci.draw_set_transform_matrix(body_xf)
	var yaw := sin(t * 1.18) * 0.22 - wind * 0.26 - grab_prog * 0.18
	var pts := PackedVector2Array()
	var colors := PackedColorArray()
	pts.resize(_grid_uv.size())
	colors.resize(pts.size())
	for layer in pieces.size():
		for i in pts.size():
			var uv := _grid_uv[i]
			var p := uv * Vector2(704.0, 1254.0) - MATRON_PIVOTS.body
			var skirt := smoothstep(0.42, 0.66, uv.y) * (1.0 - smoothstep(0.90, 0.99, uv.y))
			match layer:
				0:
					var cape := smoothstep(0.28, 0.52, uv.y)
					p.x += cape * (18.0 * sin(t * 2.15 - uv.y * 6.5) - 26.0 * yaw)
					p.y += cape * 6.0 * cos(t * 2.0 + uv.x * 4.5)
				1:
					# Keep chest core socket (uv.y 0.22..0.38) rigid so PUMP_SOCKET/MATRON_HEART stay aligned.
					p.x += skirt * (14.0 * sin(t * 1.95 - uv.y * 5.8) + 10.0 * yaw)
					p.y += skirt * 5.0 * cos(t * 1.95 + uv.x * 4.0)
				2:
					var head := 1.0 - smoothstep(0.0, 0.36, uv.y)
					p.x += 28.0 * yaw * head
					p.y += head * 5.0 * sin(t * 2.2 - 0.3)
			pts[i] = p
			var glint := 0.0
			if layer >= 1:
				var band := uv.x + uv.y * 0.42 - 0.66 - 0.85 * sin(t * 0.92) - wind * 0.24
				glint = (0.18 if layer == 2 else 0.10) * exp(-band * band * 80.0)
			colors[i] = tint * Color(1.0 + glint, 1.0 + glint * 0.68, 1.0 + glint * 0.36)
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _grid_indices, pts, colors, _grid_uv, PackedInt32Array(), PackedFloat32Array(), pieces[layer].get_rid())
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return true

func _priest_depth(ci: CanvasItem, xf: Transform2D, t: float, tint: Color, wind: float) -> bool:
	var pieces := _load_boss_layers(PRIEST_LAYERS, Vector2(1004, 1024))
	if pieces.is_empty():
		return false
	_ensure_grid()
	ci.draw_set_transform_matrix(xf)
	var yaw := sin(t * 1.22) * 0.22 - wind * 0.28
	var breath := sin(t * 2.7)
	var pivot := Vector2(501.0, 1015.0)
	var pts := PackedVector2Array()
	var colors := PackedColorArray()
	pts.resize(_grid_uv.size())
	colors.resize(pts.size())
	for layer in pieces.size():
		for i in pts.size():
			var uv := _grid_uv[i]
			var p := uv * Vector2(1004.0, 1024.0) - pivot
			var ground := 1.0 - smoothstep(0.84, 0.96, uv.y)
			match layer:
				0:
					var cloak := smoothstep(0.32, 0.56, uv.y) * ground
					p.x += cloak * (16.0 * sin(t * 2.0 - uv.y * 6.0) - 28.0 * yaw)
				1:
					var rib := smoothstep(0.20, 0.34, uv.y) * (1.0 - smoothstep(0.46, 0.60, uv.y))
					var hem := smoothstep(0.48, 0.72, uv.y) * ground
					p.x += (uv.x - 0.5) * 14.0 * breath * rib + hem * (13.0 * sin(t * 1.9 - uv.y * 5.2) + 8.0 * yaw)
					p.y += hem * 4.5 * cos(t * 1.9 + uv.x * 4.5)
				2:
					var upper := 1.0 - smoothstep(0.45, 0.72, uv.y)
					var claw := 1.0 - smoothstep(0.08, 0.34, uv.x)
					p += priest_head_offset(t,wind) * upper
					p.y += claw * (12.0 * sin(t * 2.5 - 0.5) - 16.0 * wind)
			pts[i] = p
			var glint := 0.0
			if layer >= 1:
				var band := uv.x + uv.y * 0.38 - 0.64 - 0.85 * sin(t * 0.88) - wind * 0.25
				glint = (0.16 if layer == 2 else 0.09) * exp(-band * band * 75.0)
			colors[i] = tint * Color(1.0 + glint * 0.72, 1.0 + glint * 0.96, 1.0 + glint * 0.92)
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _grid_indices, pts, colors, _grid_uv, PackedInt32Array(), PackedFloat32Array(), pieces[layer].get_rid())
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return true

func _creator_depth(ci:CanvasItem,body:Transform2D,t:float,tint:Color,wind:float,charge:float,broken:bool,opening:float)->bool:
	var pieces:Array[Texture2D]=[]
	for key in CREATOR_LAYERS:
		var img:=tex(DEPTH_DIR+key+".png")
		if not img or img.get_size()!=Vector2(1024,1536):return false
		pieces.append(img)
	_ensure_grid()
	ci.draw_set_transform_matrix(body)
	var turn:=sin(t*1.16)*0.55-wind*0.85
	var heat:=0.0 if broken else 0.19+0.14*heartbeat(t*1.05)+0.45*charge+0.24*opening
	var pts:=PackedVector2Array()
	var colors:=PackedColorArray()
	pts.resize(_grid_uv.size())
	colors.resize(pts.size())
	for layer in pieces.size():
		for i in pts.size():
			var uv:=_grid_uv[i]
			var p:=uv*Vector2(1024,1536)-CREATOR_PIVOT
			var hem:=smoothstep(0.48,1.0,uv.y)
			match layer:
				0:
					p.x+=hem*18.0*sin(t*1.65-uv.y*5.0)-turn*8.0
				1:
					p.x+=hem*(28.0*sin(t*2.5-uv.y*10.0+uv.x*4.0)-turn*18.0)
				2:
					p.x+=hem*(17.0*sin(t*2.0-uv.y*6.0)+turn*14.0)
					p.y+=hem*7.0*cos(t*2.0+uv.x*5.0)
				3:
					# Keep shoulder, chest and palm rigid during swaps.
					p.x+=(uv.x-0.5)*16.0*sin(t*2.3)*smoothstep(0.36,0.43,uv.y)*(1.0-smoothstep(0.44,0.53,uv.y))
				4:
					var crown:=1.0-smoothstep(0.0,0.24,uv.y)
					p.x+=turn*25.0*crown
					p.y+=crown*5.0*sin(t*2.3-0.4)
			pts[i]=p
			var light:=heat*exp(-p.distance_squared_to(CREATOR_CHEST)/60000.0)
			var glint:=0.0
			if layer>=2:
				var band:=uv.x+uv.y*0.46-0.68-0.88*sin(t*0.93)-wind*0.28
				glint=0.16*exp(-band*band*95.0)
			colors[i]=tint*Color(1.0+light+glint,1.0+light*0.56+glint*0.86,1.0+light*0.12+glint*0.5)
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(),_grid_indices,pts,colors,_grid_uv,PackedInt32Array(),PackedFloat32Array(),pieces[layer].get_rid())
	return true

static func creator_transform(feet:Vector2, sc:float, t:float, pose:Dictionary)->Transform2D:
	var lean := 0.034 * float(pose.get("hit",0)) - 0.045 * float(pose.get("arm_wind",0))
	return Transform2D(lean,Vector2.ONE * sc,0,feet+Vector2(0,sin(t*2.3)*sc*15))

static func creator_arm_xf(t:float,pose:Dictionary)->Transform2D:
	var attach := float(pose.get("attach",1))
	var turn := 0.075*sin(t*2.7) + 0.66*float(pose.get("arm_wind",0)) - 0.35*(1.0-attach)
	return Transform2D(turn,CREATOR_SHOULDER+Vector2(-315,-245)*(1.0-attach))

static func creator_anchor(part:int,t:float,pose:Dictionary)->Vector2:
	if part==5:return CREATOR_CHEST
	return creator_arm_xf(t,pose)*Vector2(-270,268)

func draw_creator(ci:CanvasItem,feet:Vector2,sc:float,t:float,pose:Dictionary={}):
	var sheet := tex(CREATOR_ATLAS)
	var ornaments := tex(ANGEL_ATLAS)
	if not sheet or not ornaments:return
	var body := creator_transform(feet,sc,t,pose)
	var chest := body.translated_local(CREATOR_CHEST)
	var halo := body.translated_local(Vector2(479,259)-CREATOR_PIVOT)
	var phase := int(pose.get("phase",1))
	var miniature := bool(pose.get("miniature",false))
	var opening := float(pose.get("opening",0))
	var tint := _tint_for(float(pose.get("hit",0)),0)
	var arm_wind := float(pose.get("arm_wind",0))
	var heart_wind := float(pose.get("heart_wind",0))
	var arm_broken := bool(pose.get("arm_broken",false))
	var heart_broken := bool(pose.get("heart_broken",false))
	if not miniature:
		_draw_contact_shadow(ci,Vector2.ZERO,429,44,Color(0.02,0.01,0.05,0.58),Transform2D(0,Vector2.ONE*sc,0,feet))
	# 头冠随阶段展开，第三阶段的外环独立反转 + 神圣审判大阵演化
	var crown_local := Vector2(479, 259) - CREATOR_PIVOT
	if not miniature:
		PartVfx.draw_boss_seal(ci, body, "boss_sacred_seal", crown_local, 330.0 + float(phase) * 58.0, t * 0.18, Color(1.0, 0.92, 0.68, 0.58 + float(phase) * 0.10))
		if phase >= 2:
			PartVfx.draw_boss_seal(ci, body, "boss_sacred_seal", crown_local, 460.0 + opening * 120.0, -t * 0.26, Color(1.0, 0.84, 0.52, 0.42 + opening * 0.28))
	_draw_atlas_organ(ci,ornaments,ANGEL_HALO,halo,t*.13,Vector2.ONE*(4.65+phase*.55),Color("eac787"))
	if phase>=2 and not miniature:
		_draw_atlas_organ(ci,ornaments,ANGEL_HALO,halo,-t*.32,Vector2.ONE*(4.15+3.65*opening),Color("ffcc88b0"))
	if miniature or not _creator_depth(ci,body,t,tint,arm_wind,heart_wind,heart_broken,opening):
		_draw_part(ci,CREATOR_BODY,CREATOR_PIVOT,body,tint)
	if not arm_broken:
		var kind_s := str(pose.get("kind","mech"))
		var arm:Dictionary=CREATOR_ARMS[kind_s]
		var arm_xf_l := creator_arm_xf(t,pose)
		_draw_atlas_organ(ci,sheet,arm,body*arm_xf_l,0,Vector2.ONE,tint*Color(1.0+arm_wind*.5,1.0+arm_wind*.24,1.0))
		if not miniature:
			var arm_tip := arm_xf_l * Vector2(-285, 290)
			if kind_s == "mech":
				PartVfx.draw_steam_vent(ci, body, arm_tip + Vector2(60, -90), -PI * 0.65, t, 0.22, 1.1 + arm_wind * 0.8, 2.3)
				PartVfx.draw_electric_arcs(ci, body, arm_xf_l * Vector2(-80, 90), arm_tip, t, 0.31, Color("ffd678"), 1.05 + arm_wind * 0.9, 2.2)
			elif kind_s == "bio":
				PartVfx.draw_blood_mist(ci, body, arm_tip, t, 0.25, 1.05 + arm_wind * 0.8, 2.2, Color("ff5c72"))
				PartVfx.draw_spores(ci, body, arm_tip + Vector2(-40, -30), t, 0.51, Color("76f5a4"), 0.95, 2.0)
			else:
				PartVfx.draw_sacred_motes(ci, body, arm_tip, t, 0.18, 1.15 + arm_wind * 0.8, 2.4)
				PartVfx.draw_electric_arcs(ci, body, arm_xf_l * Vector2(-70, 80), arm_tip, t, 0.44, Color("fff0a8"), 1.1 + arm_wind * 0.9, 2.2)
	if phase>=2:
		_draw_atlas_organ(ci,ornaments,ANGEL_STUMP,body.translated_local(CREATOR_PALM),0.15,Vector2(1.28,1.04),tint)
	if opening>0:
		for sign_x in [-1,1]:
			var hinge := chest.translated_local(Vector2(sign_x*84,60))
			_draw_atlas_organ(ci,ornaments,ANGEL_WING,hinge,sign_x*(1.52-opening*1.56),Vector2(sign_x,1)*opening*1.48,tint)
	if not heart_broken:
		var pulse:=lerpf(heartbeat(t*1.05),heartbeat(t*1.85),float(pose.get("injury",0)))
		var size := 1.0 + .15*pulse + .24*heart_wind + .32*opening
		_draw_atlas_organ(ci,sheet,CREATOR_HEART,chest,0,Vector2.ONE*size,tint*Color(1.0+heart_wind*.4,1.0+heart_wind*.27,1.0))
		if not miniature:
			PartVfx.draw_boss_pulse_wave(ci, body, "boss_sacred_seal", CREATOR_CHEST, 230.0 + heart_wind * 90.0 + opening * 75.0, t, 0.12, clampf(2.4 - heart_wind * 0.9, 1.2, 2.4), Color(1.0, 0.90, 0.62, 0.42 + heart_wind * 0.24))
	if not miniature:
		PartVfx.draw_sacred_motes(ci, body, crown_local, t, 0.2, 1.15 + opening * 0.6, 2.3)
		if arm_broken:
			PartVfx.draw_broken_stump_fx(ci, body, CREATOR_SHOULDER, t, 0.4, true, 2.2)
		if heart_broken:
			PartVfx.draw_broken_stump_fx(ci, body, CREATOR_CHEST, t, 0.7, true, 2.2)
	var side := int(pose.get("side",-1))
	if side in [4,5] and not pose.get("locked",false):
		ci.draw_set_transform_matrix(body)
		var center := creator_anchor(side,t,pose)
		for a in [0.0,PI]:
			ci.draw_arc(center,152 if side==4 else 128,a-.48,a+.48,16,Color("ffe299"),9,true)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# 同一背座上的两扇翼刃。待机、蓄力与断翼时共用同一躯干坐标。
static func angel_transform(pos: Vector2, sc: float, t: float, hit: float, wind: float) -> Transform2D:
	var wave := sin(t * 3.1 + pos.x * 0.014)
	return Transform2D(0.025 * wave + 0.13 * hit - 0.08 * wind, Vector2.ONE * sc, 0, pos + Vector2(0,sc * (5 * wave - 6 * wind)))

func draw_fission_angel(ci: CanvasItem, u: Dictionary, pos: Vector2, sc: float, t: float, hit := 0.0, wind := 0.0, miniature := false):
	var sheet := tex(ANGEL_ATLAS)
	if not sheet: return
	var limb := _limb_info(u)
	var broken := bool(limb.get("broken",int(u.get("shell",1))<=0))
	var grafted := bool(limb.get("grafted",false))
	var native := not broken and not grafted
	var faction := str(limb.get("faction_variant",u.get("faction_variant","wild")))
	var decorated := not miniature and FACTION_REGIONS.has(faction)
	var spec: Dictionary = CHASSIS_SPECS.ch_fission_angel
	var tint := _tint_for(hit,wind).darkened(0.19 if broken else 0.0)
	var body := angel_transform(pos,sc,t,hit,wind)
	var joint := body.translated_local(ANGEL_HINGE)
	var halo := body.translated_local(Vector2(-6,-61))
	var flare := smoothstep(0.0,0.9,wind) if native else 0.0
	var angle := 0.76 + 0.09 * sin(t * 4.6 + pos.x * 0.02) - 0.48 * flare + 0.21*injury(u) + 0.48*float(u.get("_fall",0))
	var wing_tint := tint * Color(1.0 + flare * 0.42,1.0 + flare * 0.27,1.0)
	if not miniature:
		var base := Transform2D(0.0, Vector2.ONE * sc, 0, pos)
		_draw_contact_shadow(ci,Vector2(0,111),74,11,Color(0.01,0.015,0.05,0.53),base)
		if not broken:
			PartVfx.draw_boss_seal(ci, body, "boss_sacred_seal", Vector2(-6, -54), 56.0 + flare * 24.0, t * 0.42, Color(1.0, 0.92, 0.68, 0.56 + flare * 0.32))
	_draw_atlas_organ(ci,sheet,ANGEL_HALO,halo,t * 0.24 + flare * 0.6,Vector2.ONE * (1.0 + 0.12 * flare),wing_tint)
	if native:
		_draw_atlas_organ(ci,sheet,ANGEL_WING,body.translated_local(Vector2(-1,-32)),-angle,Vector2(-0.82,0.86),wing_tint.darkened(0.20))
	if decorated:
		_draw_faction_piece(ci,faction,"crest",body.translated_local(spec.crest_local),Vector2(72,60),Vector2(0.5,0.84),tint)
	_draw_atlas_organ(ci,sheet,ANGEL_BODY,body,0,Vector2.ONE,tint)
	if decorated:
		_draw_faction_piece(ci,faction,"cap",body.translated_local(spec.cap_local),Vector2(39,39),Vector2(0.5,0.5),tint)
	if broken:
		_draw_atlas_organ(ci,sheet,ANGEL_STUMP,joint,-0.12,Vector2.ONE,tint)
	elif grafted:
		var graft := joint.translated_local(Vector2(38,12)).scaled_local(Vector2.ONE * 0.59)
		if _draw_graft_organ(ci,str(limb.get("limb_part","")),graft,tint) and decorated:
			_draw_faction_piece(ci,faction,"seam",joint,Vector2(47,24),Vector2(0.5,0.5),tint)
	else:
		_draw_atlas_organ(ci,sheet,ANGEL_WING,joint,angle,Vector2.ONE,wing_tint)
	if not miniature:
		if broken:
			PartVfx.draw_broken_stump_fx(ci, body, ANGEL_HINGE, t, pos.x * 0.015, true, 0.85)
		else:
			PartVfx.draw_sacred_motes(ci, body, Vector2(-6, -54), t, pos.x * 0.013, 1.05 + wind * 0.6, 0.92)
			if flare > 0.08:
				PartVfx.draw_electric_arcs(ci, body, Vector2(-38, -28), Vector2(46, -16), t, pos.x * 0.019, Color("ffe894"), 1.0 + flare, 0.85)
		_draw_trait_overlay(ci,u.get("traits",{}),body,ANGEL_HINGE if broken else Vector2(1,6),Vector2(0.13,0.13),broken,t)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# 骨钟与跨层复用底盘。骨翼分前后两层，共用一个可破拆部位。
func draw_bell_chassis(ci: CanvasItem, sp: int, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, hit_f: float = 0.0, wind: float = 0.0):
	var t_sheet := tex(BELL_ATLAS)
	if t_sheet == null or sp < 0 or sp > 3:
		return
	var cid := chassis_id_for("bell", sp)
	var spec: Dictionary = CHASSIS_SPECS[cid]
	var limb := _limb_info(u)
	var limb_part := str(limb.get("limb_part", ""))
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var grafted := bool(limb.get("grafted", false))
	var broken := bool(limb.get("broken", int(u.get("shell", 1)) <= 0))
	var traits: Dictionary = u.get("traits", {})
	var wave := lerpf(sin(t_sec * 3.5 + pos.x * 0.035),sin(t_sec*8.2+pos.x*0.02)*1.5,injury(u)*0.78)
	var rig: Dictionary = BELL_RIGS[sp]
	var sx := scale_by * (1.0 + 0.024 * wave + wind * 0.09 - hit_f * 0.10)
	var sy := scale_by * (1.0 - 0.022 * wave - wind * 0.08 + hit_f * 0.09)
	var rot := hit_f * 0.13 - wind * 0.07 + 0.015 * wave
	var tint := _tint_for(hit_f, wind)
	if broken:
		tint = tint.darkened(0.16)
	var base := Transform2D(rot, Vector2(sx, sy), 0.0, pos)

	_draw_contact_shadow(ci, Vector2(0.0, 114.0 if sp < 2 else 92.0), 148.0, 22.0, Color(0, 0.03, 0.05, 0.68 if sp < 2 else 0.44), base)
	if grafted and not broken:
		_draw_soft_glow(ci, Vector2(0.0, -24.0), 104.0, Color(0.95, 0.68, 0.25, 0.055 + 0.025 * sin(t_sec * 4.0)), base)
	if wind > 0.05:
		_draw_soft_glow(ci, Vector2.ZERO, 145.0, Color(1.0, 0.42, 0.16, 0.11 * wind), base)

	if fv != "wild" and FACTION_REGIONS.has(fv):
		var cr_p: Vector2 = spec.crest_local
		_draw_faction_piece(ci, fv, "crest", base * Transform2D(rot * 0.5, Vector2.ONE, 0.0, cr_p), Vector2(124, 108), Vector2(0.5, 0.855), tint)

	var sock_p: Vector2 = spec.stump_local
	var sock_xf := base.translated_local(sock_p)
	# 蓄力时向两侧展翼，避免翼尖伸进后排读条。
	var flap := 0.10 * sin(t_sec * 5.6 + pos.x * 0.035) + wind * 0.14
	if sp == 2 and not broken and not grafted:
		_draw_atlas_organ(ci, t_sheet, rig, sock_xf.translated_local(Vector2(-9, 0)), 0.17 - flap, Vector2(-0.66, 0.65), tint.darkened(0.32))

	var br: Rect2 = rig.body
	ci.draw_set_transform_matrix(base.scaled_local(Vector2.ONE * float(rig.scale)))
	ci.draw_texture_rect_region(t_sheet, Rect2(br.position - Vector2(rig.center), br.size), br, tint)

	if fv != "wild" and FACTION_REGIONS.has(fv):
		_draw_faction_piece(ci, fv, "cap", base.translated_local(spec.cap_local), Vector2(78, 82), Vector2(0.5, 0.5), tint)

	if broken:
		var st_path := str(spec.stump_asset)
		var st_piv: Vector2 = SENTINEL_PIVOTS.arm_stump if st_path == "sentinel/arm_stump.png" else CRAB_PIVOTS.socket
		var st_sc: float = [0.14, 0.12, 0.052, 0.056][sp]
		_draw_soft_glow(ci, sock_p, 19.0, Color(0.95, 0.24, 0.20, 0.18 + 0.08 * wave), base)
		_draw_part(ci, st_path, st_piv, sock_xf * Transform2D(-0.48 if sp == 2 else 0.0, Vector2.ONE * st_sc, 0.0, Vector2.ZERO), tint)
		PartVfx.draw_broken_stump_fx(ci, base, sock_p, t_sec, pos.x * 0.017 + float(sp) * 0.2, true, 0.88)
	elif grafted:
		var graft_xf := sock_xf
		if sp == 2:
			graft_xf = sock_xf.translated_local(Vector2(28, 0)).scaled_local(Vector2.ONE * 0.63)
		elif sp == 3:
			graft_xf = sock_xf.translated_local(Vector2(0, 25)).scaled_local(Vector2.ONE * 0.68)
		else:
			graft_xf = sock_xf.scaled_local(Vector2.ONE * 0.82)
		if _draw_graft_organ(ci, limb_part, graft_xf, tint) and FACTION_REGIONS.has(fv):
			_draw_faction_piece(ci, fv, "seam", graft_xf, Vector2(78, 34), Vector2(0.5, 0.5), tint)
	else:
		var b_rev := PartVfx.rev_pulse(t_sec, 2.8, pos.x * 0.015 + float(sp) * 0.25)
		match sp:
			0:
				_draw_atlas_organ(ci, t_sheet, rig, sock_xf.translated_local(b_rev.jitter * 2.2), wave * 0.04 - wind * 0.16 + float(b_rev.rev) * 0.14 * sin(t_sec * 36.0), Vector2.ONE, tint)
				PartVfx.draw_steam_vent(ci, base, sock_p + Vector2(14, -46), -PI * 0.48, t_sec, pos.x * 0.013, 0.95 + wind * 0.5, 0.88)
				if float(b_rev.rev) > 0.1:
					PartVfx.draw_clank_spark(ci, base, sock_p + Vector2(-28, 12), float(b_rev.rev) * 0.82, PI, 0.78)
			1:
				_draw_atlas_organ(ci, t_sheet, rig, sock_xf.translated_local(b_rev.jitter * 2.6), wind * 0.12, Vector2(1.0 + wind * 0.16 + float(b_rev.surge) * 0.08, 1.0), tint)
				PartVfx.draw_steam_vent(ci, base, sock_p + Vector2(22, -48), -PI * 0.42, t_sec, pos.x * 0.017 + 0.3, 1.05 + wind * 0.5, 0.92)
				PartVfx.draw_embers(ci, base, sock_p + Vector2(-24, 0), t_sec, pos.x * 0.017, 0.85, 0.82)
			2:
				_draw_atlas_organ(ci, t_sheet, rig, sock_xf, flap, Vector2(1.0, 0.76), tint)
				PartVfx.draw_spores(ci, base, sock_p + Vector2(12, -16), t_sec, pos.x * 0.015, Color("c4d498"), 0.88 + wind * 0.6, 0.86)
				if wind > 0.12:
					PartVfx.draw_embers(ci, base, sock_p + Vector2(-18, -8), t_sec, pos.x * 0.019, 0.95 + wind * 0.8, 0.82)
			3:
				_draw_atlas_organ(ci, t_sheet, rig, sock_xf.translated_local(b_rev.jitter * 1.8), wave * 0.05, Vector2.ONE * (1.0 + 0.04 * wave + 0.10 * wind), tint)
				PartVfx.draw_boss_pulse_wave(ci, base, "boss_bell_wave", sock_p + Vector2(0, -10), 84.0 + wind * 36.0, t_sec, pos.x * 0.017, 2.4, Color(1.0, 0.88, 0.54, 0.62 + wind * 0.25))
				PartVfx.draw_steam_vent(ci, base, sock_p + Vector2(0, -32), -PI * 0.5, t_sec, pos.x * 0.019 + 0.5, 0.85 + wind * 0.5, 0.78)

	var trait_p: Vector2 = sock_p if broken else Vector2(0.0, -54.0)
	_draw_trait_overlay(ci, traits, base, trait_p, Vector2(0.18, 0.18), broken, t_sec)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

func draw_sacred_seraph(ci: CanvasItem, _sp: int, u: Dictionary, pos: Vector2, scale_by: float, t_sec: float, hit_f: float = 0.0, wind: float = 0.0):
	draw_spire(ci, 2, u, pos, scale_by, t_sec, hit_f, wind)

func draw_spire(ci: CanvasItem, sp: int, u: Dictionary, pos: Vector2, scale_by: float, t: float, hit: float = 0.0, wind: float = 0.0, miniature: bool = false):
	var sheet := tex(SPIRE_ATLAS)
	if not sheet or sp < 0 or sp >= 4: return
	var rig: Dictionary = SPIRE_RIGS[sp]
	var spec: Dictionary = CHASSIS_SPECS[SPIRE_IDS[sp]]
	var limb := _limb_info(u)
	var broken := bool(limb.get("broken", int(u.get("shell", 1)) <= 0))
	var grafted := bool(limb.get("grafted", false))
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var decorated := not miniature and FACTION_REGIONS.has(fv)
	var wave := lerpf(sin(t * (2.6 + sp * 0.35) + pos.x * 0.02),sin(t*8.2+pos.x*0.02)*1.5,injury(u)*0.78)
	var tint := _tint_for(hit, wind).darkened(0.14 if broken else 0.0)
	var base := Transform2D(0.0, Vector2.ONE * scale_by, 0.0, pos)
	if not miniature:
		_draw_contact_shadow(ci, Vector2(0, 119), 98, 14, Color(0,0.02,0.05,0.52), base)
	var bob := 0.0 if sp == 0 else 6.0 * wave - 8.0 * wind
	var body := base * Transform2D(0.12 * hit - 0.05 * wind + 0.018 * wave, Vector2(1 + 0.022 * wave, 1 - 0.019 * wave), 0, Vector2(0, bob))
	var joint := body.translated_local(spec.stump_local)
	var native := not broken and not grafted
	if decorated:
		_draw_faction_piece(ci, fv, "crest", body.translated_local(spec.crest_local), Vector2(91,80), Vector2(0.5,0.9), tint)
	if native and sp == 1:
		_draw_atlas_organ(ci, sheet, rig, joint, 0.14 * wave + 0.62 * wind, Vector2(1,1 + wind * 0.13), tint)
	var br: Rect2 = rig.body
	ci.draw_set_transform_matrix(body.scaled_local(Vector2.ONE * float(rig.scale)))
	ci.draw_texture_rect_region(sheet, Rect2(br.position - Vector2(rig.center), br.size), br, tint)
	if decorated:
		_draw_faction_piece(ci, fv, "cap", body.translated_local(spec.cap_local), Vector2(54,54), Vector2(0.5,0.5), tint)
	if broken:
		_draw_part(ci, spec.stump_asset, CRAB_PIVOTS.socket, joint.scaled_local(Vector2(0.053,0.07)), tint)
	elif grafted:
		var modifier: Vector2 = [Vector2.ZERO, Vector2(-18,26), Vector2(4,28), Vector2(0,38)][sp]
		var graft := joint.translated_local(modifier).scaled_local(Vector2.ONE * (0.52 if miniature else 0.74))
		if _draw_graft_organ(ci, str(limb.get("limb_part","")), graft, tint) and decorated:
			_draw_faction_piece(ci, fv, "seam", graft, Vector2(74,32), Vector2(0.5,0.5), tint)
	else:
		match sp:
			0: _draw_atlas_organ(ci, sheet, rig, joint, 0.04 * wave - 0.24 * wind, Vector2.ONE * (1 + 0.13 * wind), tint)
			2:
				ci.draw_set_transform_matrix(body)
				ci.draw_arc(Vector2(-44,-2), 27, 0.15, 3.1, 12, Color("edb959"), 1.8, true)
				_draw_atlas_organ(ci, sheet, rig, joint, -0.16 + 0.07 * wave - 0.55 * wind, Vector2.ONE, tint)
			3: _draw_atlas_organ(ci, sheet, rig, joint, 0.055 * wave, Vector2.ONE * (1 + 0.06 * wave + 0.25 * wind), tint)
	if not miniature:
		if broken:
			PartVfx.draw_broken_stump_fx(ci, body, Vector2(spec.stump_local), t, pos.x * 0.017 + float(sp) * 0.2, sp == 2, 0.85)
		else:
			var sp_p: Vector2 = Vector2(spec.stump_local)
			match sp:
				0: PartVfx.draw_frost_mist(ci, body, sp_p + Vector2(-12, 10), t, pos.x * 0.013, 1.05 + wind * 0.5, 0.96)
				1:
					PartVfx.draw_electric_arcs(ci, body, sp_p + Vector2(-46, -12), sp_p + Vector2(36, 42), t, pos.x * 0.015, Color("6ef8ff"), 1.15 + wind * 0.9, 0.95)
					PartVfx.draw_electric_arcs(ci, body, sp_p + Vector2(-28, 36), sp_p + Vector2(44, -8), t, pos.x * 0.015 + 0.45, Color("90f8ff"), 0.95 + wind * 0.8, 0.85)
				2: PartVfx.draw_sacred_motes(ci, body, sp_p + Vector2(0, -28), t, pos.x * 0.017, 1.05 + wind * 0.5, 0.95)
				3: PartVfx.draw_spores(ci, body, sp_p + Vector2(0, -14), t, pos.x * 0.019, Color("76f5a4"), 1.05 + wind * 0.5, 0.95)
		_draw_trait_overlay(ci, u.get("traits",{}), body, spec.stump_local if broken else Vector2(24,-38), Vector2(0.15,0.15), broken, t)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# 司祭以裙摆为原点。千眼冠和孢子肺独立蓄力，破拆后菌芽只从对应断口生长。
static func priest_transform(feet:Vector2,sc:float,t:float,hit:float,wind:float)->Transform2D:
	return Transform2D(hit*0.055-0.035*wind,Vector2(1.0,1.0+0.01*sin(t*2.7))*sc,0,feet)

static func priest_head_offset(t:float,wind:float)->Vector2:
	return Vector2(30.0*(sin(t*1.22)*0.22-wind*0.28),5.0*sin(t*2.7))

static func priest_joints(t:float,wind:float)->Array:
	return [PRIEST_JOINTS[0]+priest_head_offset(t,wind)*0.42,PRIEST_JOINTS[1]]

func draw_priest(ci: CanvasItem, feet: Vector2, sc: float, t: float, opts: Dictionary = {}):
	var wave := sin(t * 2.7)
	var hit := float(opts.get("hit", 0))
	var wind := float(opts.get("wind", 0))
	var kind := str(opts.get("kind",""))
	var broken := int(opts.get("broken",-1))
	var base := Transform2D(0, Vector2.ONE * sc, 0, feet)
	if not opts.get("miniature",false):
		_draw_contact_shadow(ci, Vector2.ZERO, 212, 21, Color(0.01,0.01,0.04,0.63), base)
	var xf := priest_transform(feet,sc,t,hit,wind)
	var joints:=priest_joints(t,wind) if not opts.get("miniature",false) else PRIEST_JOINTS
	if broken!=4 and not opts.get("miniature",false):
		var charge:=wind if kind=="priest_eyes" else 0.0
		PartVfx.draw_boss_seal(ci,xf,"boss_eye_halo",joints[0]+Vector2(0,-31),90.0+12.0*charge,t*(0.22+charge*0.6),Color(0.86,0.96,1.0,0.42))
	if opts.get("miniature", false) or not _priest_depth(ci, xf.scaled_local(Vector2.ONE * 0.42), t, _tint_for(hit, wind), wind):
		_draw_part(ci, PRIEST_BODY, Vector2(501,1015), xf.scaled_local(Vector2.ONE * 0.42), _tint_for(hit,wind))
	for i in 2:
		var joint := xf.translated_local(joints[i])
		if broken == i+4:
			_draw_part(ci, "crab/socket.png", CRAB_PIVOTS.socket, joint.scaled_local(Vector2(0.046,0.038) if i==0 else Vector2(0.074,0.11)), Color.WHITE)
			var growth := float(opts.get("bud",0))
			if growth > 0:
				var bud_tint := Color("ff8059") if opts.get("sealed",false) else Color.WHITE
				_draw_part(ci, PRIEST_BUD, Vector2(146,230), joint.scaled_local(Vector2.ONE * (0.10 + growth * 0.19 + 0.012 * wave)), bud_tint)
			continue
		var charge := wind if kind == ["priest_eyes","priest_lung"][i] else 0.0
		var selected := int(opts.get("side",-1)) == i+4 and broken < 0
		var tint := _tint_for(hit,0) * Color(1 + charge * 0.60, 1 + charge * 0.36, 1 + charge * 0.14)
		var size := 0.295 + charge * 0.026 if i == 0 else 0.18 + wave * 0.006 + charge * 0.018
		var pivot := Vector2(330,270) if i == 0 else Vector2(270,222)
		_draw_part(ci, PRIEST_CROWN if i == 0 else PRIEST_LUNG, pivot, joint.scaled_local(Vector2.ONE * size), tint)
		if charge > 0.05:
			ci.draw_set_transform_matrix(joint)
			if i == 0:
				var pupil := Vector2(0, -105 * size)
				for k in 8:
					var ray := Vector2.from_angle(k * PI / 4 + t * 0.32)
					ci.draw_line(pupil + ray * 14, pupil + ray * (17 + charge * 24), Color(1,0.8,0.39,charge), 1.6, true)
			else:
				for k in 18:
					var age := fposmod(t * 0.85 + k * 0.618, 1.0)
					var spore := Vector2((k%2*2-1) * (22 + age * 40), sin(k*1.78)*22 - age * 49)
					ci.draw_circle(spore, 1.7 + 2 * age, Color(0.33,1,0.87,charge * (1-age)))
		if selected:
			ci.draw_set_transform_matrix(joint)
			var center := Vector2(0,-30 if i == 0 else 0)
			for side in [0.0, PI]:
				ci.draw_arc(center, 103 if i == 0 else 72, side-0.31, side+0.31, 14, Color("ffe5a4"), 3.0, true)
	if not opts.get("miniature", false):
		var p_growth := float(opts.get("bud", 0.0))
		if broken == 4:
			PartVfx.draw_broken_stump_fx(ci, xf, joints[0], t, 0.2, false, 0.56)
			if p_growth > 0.05:
				if opts.get("sealed", false):
					PartVfx.draw_embers(ci, xf, joints[0], t, 0.3, 1.15, 1.0)
				else:
					PartVfx.draw_spores(ci, xf, joints[0], t, 0.3, Color("9c7cff"), 1.0 + p_growth * 0.6, 1.05)
		else:
			var eye_c := wind if kind == "priest_eyes" else 0.0
			PartVfx.draw_sacred_motes(ci, xf, joints[0] + Vector2(0, -34), t, 0.15, 1.1 + eye_c * 0.8, 1.08)
			if eye_c > 0.12:
				PartVfx.draw_electric_arcs(ci, xf, joints[0] + Vector2(-58, -46), joints[0] + Vector2(58, -18), t, 0.28, Color("ffe594"), 1.1 + eye_c, 1.05)
		if broken == 5:
			PartVfx.draw_broken_stump_fx(ci, xf, joints[1], t, 0.55, false, 1.05)
			if p_growth > 0.05:
				if opts.get("sealed", false):
					PartVfx.draw_embers(ci, xf, joints[1], t, 0.6, 1.15, 1.0)
				else:
					PartVfx.draw_spores(ci, xf, joints[1], t, 0.6, Color("6cf2d8"), 1.05 + p_growth * 0.6, 1.05)
		else:
			var lung_c := wind if kind == "priest_lung" else 0.0
			PartVfx.draw_spores(ci, xf, joints[1] + Vector2(-10, -12), t, 0.42, Color("6cf2d8"), 1.15 + lung_c * 0.9, 1.12 + lung_c * 0.2)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# 第五层心室 3 种专属敌人（黄金齿轮卫 / 圣骸拟态体 / 律法执行官）
func draw_chamber_court(ci: CanvasItem, sp: int, u: Dictionary, pos: Vector2, scale_by: float, t: float, hit: float = 0.0, wind: float = 0.0, miniature: bool = false):
	var sheet := tex(CHAMBER_COURT_ATLAS)
	if sheet == null or not CHAMBER_COURT_RIGS.has(sp):
		return
	var rig: Dictionary = CHAMBER_COURT_RIGS[sp]
	var spec: Dictionary = CHASSIS_SPECS[chassis_id_for("chamber", sp)]
	var limb := _limb_info(u)
	var limb_part := str(limb.get("limb_part", ""))
	var fv := str(limb.get("faction_variant", u.get("faction_variant", "wild")))
	var broken := bool(limb.get("broken", false)) or int(u.get("shell", 1)) <= 0
	var grafted := bool(limb.get("grafted", false))
	var wave := lerpf(sin(t * 2.7 + pos.x * 0.03),sin(t*8.2+pos.x*0.02)*1.5,injury(u)*0.78)
	var tint := _tint_for(hit, wind)
	var bob := (4.0 if sp != 3 else 7.5) * wave
	var base := Transform2D(0, Vector2.ONE * scale_by, 0, pos + Vector2(0, bob))
	if not miniature:
		_draw_contact_shadow(ci, Vector2(0, 126), 102, 16, Color(0.02, 0.02, 0.06, 0.56), base)
	var body := base * Transform2D(hit * 0.10 - wind * 0.06 + 0.014 * wave, Vector2(1.0 + 0.012 * wave, 1.0 - 0.012 * wave), 0, Vector2.ZERO)
	if not miniature and fv != "wild" and FACTION_REGIONS.has(fv):
		_draw_faction_piece(ci, fv, "crest", body * Transform2D(0.0, Vector2.ONE, 0.0, spec.crest_local), Vector2(118, 96), Vector2(0.5, 0.85), tint)
	if not miniature and sp == 3 and not broken:
		PartVfx.draw_boss_seal(ci, body, "boss_sacred_seal", Vector2(spec.stump_local), 66.0 + wind * 24.0, -t * 0.45, Color(1.0, 0.90, 0.56, 0.68 + wind * 0.24))
	ci.draw_set_transform_matrix(body.scaled_local(Vector2.ONE * float(rig.scale)))
	var bsrc: Rect2 = rig.body
	ci.draw_texture_rect_region(sheet, Rect2(bsrc.position - Vector2(rig.center), bsrc.size), bsrc, tint)
	var joint := body.translated_local(Vector2(spec.stump_local))
	if broken:
		if not miniature:
			_draw_part(ci, str(spec.stump_asset), CRAB_PIVOTS.socket if "crab" in str(spec.stump_asset) else SENTINEL_PIVOTS.arm_stump, joint.scaled_local(Vector2.ONE * 0.14), tint)
	elif grafted and _draw_graft_organ(ci, limb_part, joint, tint):
		if not miniature and fv != "wild" and FACTION_REGIONS.has(fv):
			_draw_faction_piece(ci, fv, "seam", joint, Vector2(96, 44), Vector2(0.5, 0.5), tint)
	else:
		var rot := (0.08 * wave - 0.34 * wind) if sp in [1, 2] else (t * 0.55 + wind * 0.8)
		var osc := Vector2.ONE * (1.0 + (0.14 * wind if sp == 3 else 0.06 * wind))
		_draw_atlas_organ(ci, sheet, rig, joint, rot, osc, tint)
		if sp == 3 and wind > 0.05 and not miniature:
			_draw_soft_glow(ci, Vector2(spec.stump_local), 62.0 * wind, Color(1.0, 0.84, 0.42, 0.42 * wind), body)
	if not miniature:
		if broken:
			PartVfx.draw_broken_stump_fx(ci, body, Vector2(spec.stump_local), t, pos.x * 0.013 + float(sp) * 0.2, true, 0.88)
		else:
			var jp := Vector2(spec.stump_local)
			PartVfx.draw_sacred_motes(ci, body, jp + Vector2(0, -24), t, pos.x * 0.015 + float(sp) * 0.3, 1.0 + wind * 0.5, 0.92)
			if sp == 1:
				PartVfx.draw_electric_arcs(ci, body, jp + Vector2(-38, -14), jp + Vector2(30, 24), t, pos.x * 0.019, Color("ffd97a"), 0.95 + wind * 0.8, 0.86)
				PartVfx.draw_clank_spark(ci, body, jp + Vector2(-28, -20), 0.45 + 0.45 * absf(sin(t * 4.5 + pos.x * 0.01)), -2.2, 0.72)
			elif sp == 2:
				PartVfx.draw_electric_arcs(ci, body, jp + Vector2(-42, -16), jp + Vector2(28, 22), t, pos.x * 0.017, Color("c48aff"), 1.0 + wind * 0.8, 0.88)
				PartVfx.draw_blood_mist(ci, body, jp + Vector2(-10, 6), t, pos.x * 0.013, 0.82 + wind * 0.5, 0.78, Color("d46eff"))
		_draw_trait_overlay(ci, u.get("traits", {}), body, Vector2(spec.stump_local) if broken else Vector2(18, -42), Vector2(0.16, 0.16), broken, t)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# 无尽深渊独立首领「深渊主宰」（双独立可拆部位：4=拟态巨臂, 5=深渊核）
var _sovereign_layers: Array[Texture2D] = []
var _sovereign_loaded := false
var _sovereign_uv: Array[PackedVector2Array] = []

func sovereign_depth_ready() -> bool:
	if _sovereign_loaded:return not _sovereign_layers.is_empty()
	_sovereign_loaded = true
	_ensure_grid()
	for path in SOVEREIGN_LAYERS:
		var layer := tex(path)
		if not layer or layer.get_size() != Vector2(2496,1664):
			_sovereign_layers.clear()
			return false
		_sovereign_layers.append(layer)
	# 光环与披风同图，裁开后各自运动。巨臂和头冠也分别绘制。
	for rect:Rect2 in [Rect2(32,248,796,1390), Rect2(30,262,802,1348), SOVEREIGN_ARM.organ]:
		var coords := PackedVector2Array()
		for uv in _grid_uv:
			coords.append((rect.position + uv * rect.size) / _sovereign_layers[0].get_size())
		_sovereign_uv.append(coords)
	return true

static func sovereign_transform(feet:Vector2, sc:float, t:float, hit:float, wind:float) -> Transform2D:
	var wave := sin(t * 2.3)
	return Transform2D(hit * 0.06 - wind * 0.04, Vector2(1.0,1.0 + 0.01 * wave) * sc, 0, feet + Vector2(0,-10.0 * wave))

# 绕垂直轴投影胸甲曲面。关节、选中提示和破拆飞出点使用相同的局部坐标。
static func _sovereign_project(p:Vector2, yaw:float, z:float) -> Vector2:
	var depth := z * (1.0 - clampf(p.x * p.x / 18000.0, 0.0, 1.0))
	p.x = cos(yaw) * p.x + sin(yaw) * depth
	return p

static func sovereign_yaw(t:float, wind:float) -> float:
	return 0.27 * sin(t * 1.28) - 0.32 * wind

static func sovereign_arm_pose(t:float, wind:float, yaw:float) -> Transform2D:
	var turn := -1.28 + 0.06 * sin(t * 2.3) + 0.105 * wind
	var stretch := Vector2(cos(yaw * 0.68), 1.0 - yaw * 0.18) * (1.0 + 0.06 * wind)
	return Transform2D(turn,stretch,0,_sovereign_project(SOVEREIGN_JOINTS[0],yaw,48.0))

# 肩端保持刚性，肘弯沿圆弧过渡，爪部沿切线向前伸。
static func _bend_arm(p:Vector2) -> Vector2:
	var reach := -p.x-40.0
	if reach<=0.0:return p
	var angle := minf(1.22,reach/126.0)
	var center := Vector2(-40.0-126.0*sin(angle),126.0*(cos(angle)-1.0))
	return center + Vector2(angle*126.0-reach,p.y).rotated(angle)

func sovereign_joint_world(part_id:int, feet:Vector2, sc:float, t:float, hit:float, wind:float, aim:bool=false) -> Vector2:
	var body := sovereign_transform(feet,sc,t,hit,wind)
	var depth := sovereign_depth_ready()
	var yaw := sovereign_yaw(t,wind) if depth else 0.0
	if part_id == 5:return body * _sovereign_project(SOVEREIGN_JOINTS[1],yaw,48.0)
	var arm := body * sovereign_arm_pose(t,wind,yaw)
	if not aim:return arm.origin
	return arm * (_bend_arm(ARM_AIM) if depth else ARM_AIM)

func _sovereign_mesh(ci:CanvasItem, layer:int, xf:Transform2D, t:float, yaw:float, wind:float, tint:Color):
	var sheet := _sovereign_layers[layer]
	var coords := _sovereign_uv[layer]
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	points.resize(coords.size())
	colors.resize(coords.size())
	for i in coords.size():
		var uv := _grid_uv[i]
		var pixel := coords[i] * sheet.get_size()
		var p := (pixel - Vector2(SOVEREIGN_BODY.pivot)) * float(SOVEREIGN_BODY.size)
		var hem := smoothstep(-260.0,25.0,p.y)
		match layer:
			0: # 背部血管与披风滞后于胸甲，肩线以下逐渐放开。
				# 颈后断管根部收进领口，避免转身时从肩甲外露出切面。
				var collar := 1.0 - smoothstep(-426.0,-348.0,p.y)
				p = _sovereign_project(p,yaw,lerpf(-34.0,48.0,collar))
				p.y += collar * 12.0
				p.x += hem * (16.0 * sin(t*2.25 - uv.y*5.5 + uv.x*2.0) - wind*22.0)
				p.y += hem * 7.0 * sin(uv.x*8.0 - t*2.4)
			1:
				p = _sovereign_project(p,yaw,48.0)
				p.x += hem * (8.0 * sin(t*2.25 - uv.y*4.7) + wind*9.0)
				p.y += hem * 3.5 * cos(t*2.25 + uv.x*5.0)
			2: # 锁住肩轴，爪尖随蓄力张开。
				p = (pixel - Vector2(SOVEREIGN_ARM.pivot)) * float(SOVEREIGN_ARM.size)
				var claw := 1.0 - smoothstep(0.16,0.49,uv.x)
				p.y += claw * (p.y * (0.09*sin(t*2.8) + 0.27*wind) + 7.0*sin(t*2.3-0.7))
				p = _bend_arm(p)
		points[i] = p
		var band := uv.x + 0.32 * uv.y - 0.6 - 1.6 * yaw
		var sheen := (0.07 if layer == 0 else 0.34) * exp(-band*band*55.0)
		colors[i] = tint * Color(1.0+sheen,1.0+0.82*sheen,1.0+0.6*sheen)
	ci.draw_set_transform_matrix(xf)
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(),_grid_indices,points,colors,coords,PackedInt32Array(),PackedFloat32Array(),sheet.get_rid())

func _sovereign_body(ci:CanvasItem, xf:Transform2D, t:float, yaw:float, wind:float, tint:Color):
	var halo := (Vector2(SOVEREIGN_HALO.pivot) - Vector2(SOVEREIGN_BODY.pivot)) * 0.34
	halo = _sovereign_project(halo,yaw,-26.0) + Vector2(0,6.0*sin(t*2.0)-wind*12.0)
	_draw_atlas_organ(ci,_sovereign_layers[0],SOVEREIGN_HALO,xf.translated_local(halo),yaw*0.37,Vector2(cos(yaw),1.0+0.17*sin(t*1.8)),tint)
	_sovereign_mesh(ci,0,xf,t,yaw,wind,tint)
	_sovereign_mesh(ci,1,xf,t,yaw,wind,tint)
	var neck := (Vector2(SOVEREIGN_HEAD.pivot) - Vector2(SOVEREIGN_BODY.pivot)) * 0.34
	neck = _sovereign_project(neck,yaw,48.0) + Vector2(0,2.0*sin(t*2.3))
	_draw_atlas_organ(ci,_sovereign_layers[2],SOVEREIGN_HEAD,xf.translated_local(neck),yaw*0.29,Vector2(cos(yaw),1.0),tint)

func draw_endless_sovereign(ci: CanvasItem, feet: Vector2, sc: float, t: float, opts: Dictionary = {}):
	var sheet := tex(SOVEREIGN_ATLAS)
	if sheet == null:
		return
	var wave := sin(t * 2.3)
	var hit := float(opts.get("hit", 0.0))
	var wind := float(opts.get("wind", 0.0))
	var broken_arm := bool(opts.get("arm_broken", false))
	var broken_core := bool(opts.get("core_broken", false))
	var side := int(opts.get("side", 4))
	var echo_mode := str(opts.get("echo_mode", "bell"))
	var miniature := bool(opts.get("miniature", false))
	var echo_col := Color("f4ca72") if echo_mode == "bell" else (Color("ff5c5c") if echo_mode == "furnace" else Color("6cf2e4"))
	var base := Transform2D(0, Vector2.ONE * sc, 0, feet + Vector2(0, -10.0 * wave))
	if not miniature:
		_draw_contact_shadow(ci, Vector2(0, 12), 210, 22, Color(0.03, 0.01, 0.08, 0.65), Transform2D(0, Vector2.ONE * sc, 0, feet))
		PartVfx.draw_boss_seal(ci, Transform2D(0, Vector2.ONE * sc, 0, feet), "boss_abyss_vortex", Vector2(0, 8), 240.0, t * 0.42, Color(echo_col.r * 0.5 + 0.5, echo_col.g * 0.5 + 0.5, echo_col.b * 0.5 + 0.5, 0.62 + wind * 0.3), 0.22)
		PartVfx.draw_boss_seal(ci, base, "boss_abyss_vortex", Vector2(-12, -310), 215.0 + wind * 45.0, -t * 0.34, Color(echo_col.r * 0.55 + 0.45, echo_col.g * 0.55 + 0.45, echo_col.b * 0.55 + 0.45, 0.68 + wind * 0.28))
		PartVfx._draw_glow(ci, base, Vector2(0, -290), 238 + 24 * wave, Color(echo_col, 0.21 + 0.22 * wind))
	var xf := sovereign_transform(feet,sc,t,hit,wind)
	var tint := _tint_for(hit, wind)
	var depth := not miniature and sovereign_depth_ready()
	var yaw := sovereign_yaw(t,wind) if depth else 0.0
	var stump := _sovereign_layers[0] if depth else sheet
	if depth:
		_sovereign_body(ci,xf,t,yaw,wind,tint)
	else:
		_draw_atlas_organ(ci, sheet, SOVEREIGN_BODY, xf, 0.0, Vector2.ONE, tint)
	# 部位 5：深渊核（胸腔空洞）
	var core_j := xf.translated_local(_sovereign_project(SOVEREIGN_JOINTS[1],yaw,48.0))
	if broken_core:
		if not miniature:
			_draw_atlas_organ(ci, stump, SOVEREIGN_STUMP, core_j, 0.1, Vector2.ONE * 0.54, tint)
	else:
		var c_pulse := 1.0 + 0.018 * sin(t * 4.5) + 0.035 * wind
		var c_tint := tint * (Color(1.16, 1.12, 1.24) if side == 5 else Color(0.95, 0.95, 1.0))
		if depth:
			var beat := heartbeat(t * 1.25)
			c_pulse += 0.025 * beat
			PartVfx._draw_glow(ci,core_j,Vector2.ZERO,76.0,Color(echo_col,0.36+0.22*beat+0.24*wind))
		_draw_atlas_organ(ci, _sovereign_layers[1] if depth else sheet, SOVEREIGN_CORE, core_j, 0.06 * wave, Vector2(cos(yaw),1.0) * c_pulse, c_tint)
		if not miniature and side == 5:
			ci.draw_set_transform_matrix(core_j)
			for a in [0.0, PI]:
				ci.draw_arc(Vector2.ZERO, 48, a - 0.36, a + 0.36, 14, Color("ffe5a4"), 3.2, true)
	# 部位 4：拟态巨臂（左肩空槽）
	var arm_j := xf * sovereign_arm_pose(t,wind,yaw)
	if broken_arm:
		if not miniature:
			_draw_atlas_organ(ci, stump, SOVEREIGN_STUMP, arm_j, -0.18, Vector2.ONE * 0.60, tint)
	else:
		var a_tint := tint * (Color(1.18, 1.12, 1.22) if side == 4 else Color(0.94, 0.94, 1.0))
		if depth:
			_sovereign_mesh(ci,2,arm_j,t,yaw,wind,a_tint)
		else:
			_draw_atlas_organ(ci, sheet, SOVEREIGN_ARM, arm_j, 0.0, Vector2.ONE, a_tint)
		if not miniature and side == 4:
			ci.draw_set_transform_matrix(arm_j)
			for a in [0.0, PI]:
				ci.draw_arc(_bend_arm(ARM_AIM) if depth else ARM_AIM, 82, a - 0.32, a + 0.32, 14, Color("ffe5a4"), 3.2, true)
	if not miniature:
		if broken_core:
			PartVfx.draw_broken_stump_fx(ci, core_j, Vector2.ZERO, t, 0.3, true, 1.55)
		else:
			PartVfx.draw_electric_arcs(ci, core_j, Vector2(-23, -15), Vector2(24, 13), t, 0.22, echo_col, 0.65 + wind * 0.7, 0.72)
		if broken_arm:
			PartVfx.draw_broken_stump_fx(ci, arm_j, Vector2.ZERO, t, 0.65, true, 1.55)
		else:
			PartVfx.draw_electric_arcs(ci, arm_j, _bend_arm(Vector2(-180,-19)) if depth else Vector2(-180,-19), Vector2(-42, 15), t, 0.68, Color("ffd27d"), 0.65 + wind * 0.8, 0.75)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# 全层区/嫁接件统一飞肢解析与渲染
func flying_limb_spec(zone: String, species: int, limb_part: String = "") -> Dictionary:
	# 优先按嫁接件与多部位专用名匹配
	if limb_part == "shoulder_jaw":
		return {"path": "sentinel/jaw_upper.png", "region": Rect2(), "scale": 0.24}
	if limb_part.begins_with("variant:"):
		var segs := limb_part.split(":")
		if segs.size() >= 3 and VARIANT_BOSS_SPECS.has(segs[1]):
			var vspec: Dictionary = VARIANT_BOSS_SPECS[segs[1]]
			var reg: Rect2 = vspec.part5 if segs[2] == "5" else vspec.part4
			return {"path": str(vspec.atlas), "region": reg, "scale": float(vspec.scale) * 0.55}
	if limb_part == "back_hive":
		return {"path": "crab/hive.png", "region": Rect2(), "scale": 0.17}
	if limb_part == "arm_drill":
		return {"path": "crab/drill.png", "region": Rect2(), "scale": 0.17}
	if limb_part == "arm_blade":
		return {"path": "shared/shared_arms.png", "region": SHARED_ARM_REGIONS.hook.rect, "scale": 0.20}
	if limb_part == "arm_shield":
		return {"path": "shared/shared_arms.png", "region": SHARED_ARM_REGIONS.saw.rect, "scale": 0.20}
	if limb_part == "gland_eye":
		return {"path": "shared/shared_organs.png", "region": SHARED_ORGAN_REGIONS.eye.rect, "scale": 0.22}
	if limb_part == "gland_venom":
		return {"path": "shared/shared_organs.png", "region": SHARED_ORGAN_REGIONS.venom.rect, "scale": 0.22}
	if "lung" in limb_part:
		return {"path": "crab/lung.png", "region": Rect2(), "scale": 0.16}
	if zone == "chamber" and species == 4:
		if limb_part=="chamber:5":
			return {"path":CREATOR_ATLAS,"region":CREATOR_HEART.organ,"scale":0.135}
		var arm:Dictionary=CREATOR_ARMS.get(limb_part.trim_prefix("chamber:"),CREATOR_ARMS.mech)
		return {"path":CREATOR_ATLAS,"region":arm.organ,"scale":0.29}
	if zone == "chamber" and species == 0:
		return {"path": ANGEL_ATLAS, "region": ANGEL_WING.organ, "scale": 0.16}
	if zone == "chamber" and species in [1, 2, 3]:
		var cr: Dictionary = CHAMBER_COURT_RIGS[species]
		return {"path": CHAMBER_COURT_ATLAS, "region": cr.organ, "scale": cr.size}
	if zone == "endless" and species == 4:
		var sr_part: Dictionary = SOVEREIGN_CORE if limb_part == "endless:5" else SOVEREIGN_ARM
		return {"path": SOVEREIGN_ATLAS, "region": sr_part.organ, "scale": sr_part.size}
	if zone == "spire" and species == 4:
		return {"path": PRIEST_LUNG if limb_part == "spire:5" else PRIEST_CROWN, "region": Rect2(), "scale": 0.22}
	if (zone == "spire" and species in [0,1,2,3]) or (zone == "endless" and species == 2):
		var sr: Dictionary = SPIRE_RIGS[species]
		return {"path": SPIRE_ATLAS, "region": sr.organ, "scale": sr.size}
	# 首领泵房圣母泵臂
	if zone == "furnace" and species == 4:
		if limb_part == "furnace:5":
			return {"path": PUMP_ATLAS, "region": MATRON_HEART.organ, "scale": 0.18}
		return {"path": "matron/pump.png", "region": Rect2(), "scale": 0.26}
	var sp := clampi(species, 0, 3)
	var spec: Dictionary = CHASSIS_SPECS[chassis_id_for(zone, sp)]
	if species == sp and spec.has("bell_rig"):
		var rig: Dictionary = BELL_RIGS[spec.bell_rig]
		return {"path": BELL_ATLAS, "region": rig.organ, "scale": rig.size}
	match zone:
		"reef":
			if sp == 1:
				return {"path": "crab/shell.png", "region": Rect2(), "scale": 0.20}
			return {"path": "res://art/reef/enemies.png", "region": REEF_LIMB_REGIONS[sp], "scale": 0.55}
		"furnace":
			match sp:
				0: return {"path": "hound/jaw_upper.png", "region": Rect2(), "scale": 0.24}
				1: return {"path": "sentinel/blade.png", "region": Rect2(), "scale": 0.26}
				2: return {"path": "spider/knee.png", "region": Rect2(), "scale": 0.24}
				_: return {"path": PUMP_ATLAS, "region": PUMP_GLAND.organ, "scale": PUMP_GLAND.size}
	return {"path": "shared/shared_arms.png", "region": SHARED_ARM_REGIONS.saw.rect, "scale": 0.20}

func draw_flying_limb(ci: CanvasItem, fl: Dictionary) -> bool:
	var z := str(fl.get("zone", "reef"))
	var sp := int(fl.get("species", fl.get("part", 0)))
	var lp := str(fl.get("limb_part", ""))
	var fspec := flying_limb_spec(z, sp, lp)
	var t := tex(str(fspec.path))
	if lp in ["endless:4","endless:5"] and sovereign_depth_ready():
		t = _sovereign_layers[2 if lp == "endless:4" else 1]
	if t == null:
		return false
	var alpha := clampf(float(fl.get("life", 1.0)) * 1.4, 0.0, 1.0)
	var sc := float(fspec.scale)
	var reg: Rect2 = fspec.region
	var p: Vector2 = fl.get("p", Vector2.ZERO)
	var rot := float(fl.get("rot", 0.0))
	ci.draw_set_transform_matrix(Transform2D(rot, Vector2.ONE * sc, 0.0, p))
	if reg.size != Vector2.ZERO:
		ci.draw_texture_rect_region(t, Rect2(-reg.size * 0.5, reg.size), reg, Color(1, 1, 1, alpha))
	else:
		var sz := t.get_size()
		ci.draw_texture_rect(t, Rect2(-sz * 0.5, sz), false, Color(1, 1, 1, alpha))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return true

func variant_boss_joint_world(variant_id: String, part_id: int, feet: Vector2, sc: float, t: float, hit: float, wind: float) -> Vector2:
	var vspec: Dictionary = VARIANT_BOSS_SPECS.get(variant_id, {})
	if vspec.is_empty():
		return feet + Vector2(-90, -260) * sc
	var bob := Vector2(0.0, -9.0 * sin(t * 2.2) - wind * 10.0)
	var off: Vector2 = vspec.p5_off if part_id == 5 else vspec.p4_off
	var reach := Vector2(-wind * 26.0 + hit * 14.0, 0.0) if part_id == 4 else Vector2(hit * 10.0, 0.0)
	return feet + (off + bob + reach) * sc

func draw_variant_boss(ci: CanvasItem, variant_id: String, feet: Vector2, sc: float, t: float, opts: Dictionary = {}):
	var vspec: Dictionary = VARIANT_BOSS_SPECS.get(variant_id, {})
	if vspec.is_empty():
		return
	var sheet := tex(str(vspec.atlas))
	if sheet == null:
		return
	var hit := float(opts.get("hit", 0.0))
	var wind := float(opts.get("wind", 0.0))
	var arm_broken := bool(opts.get("arm_broken", false))
	var core_broken := bool(opts.get("core_broken", false))
	var side := int(opts.get("side", 4))
	var miniature := bool(opts.get("miniature", false))
	var tone: Color = vspec.get("color", Color("8ce8ff"))
	var bsc := float(vspec.scale) * sc
	var bob := -9.0 * sin(t * 2.2)
	var tint := Color.WHITE.lerp(Color(1.45, 0.92, 0.92), hit * 0.65)
	var body_reg: Rect2 = vspec.body
	var body_pos := feet + Vector2(hit * 14.0 - wind * 14.0, bob) * sc
	if not miniature:
		_draw_contact_shadow(ci, Vector2(0, 10), 215, 24, Color(0.03, 0.02, 0.06, 0.64), Transform2D(0, Vector2.ONE * sc, 0, feet))
		PartVfx.draw_boss_seal(ci, Transform2D(0, Vector2.ONE * sc, 0, feet), "boss_abyss_vortex", Vector2(0, 6), 230.0, t * 0.38, Color(tone.r, tone.g, tone.b, 0.48 + wind * 0.28), 0.22)
	# Draw part 5 behind/side if intact (or stump if broken)
	var j5 := variant_boss_joint_world(variant_id, 5, feet, sc, t, hit, wind)
	var p5_reg: Rect2 = vspec.stump if core_broken else vspec.part5
	var p5_tint := tint * (Color(1.18, 1.12, 1.04) if side == 5 and not core_broken else Color.WHITE)
	ci.draw_set_transform(j5, 0.05 * sin(t * 2.5), Vector2.ONE * (bsc * (0.48 if core_broken else 0.56)))
	ci.draw_texture_rect_region(sheet, Rect2(-p5_reg.size * 0.5, p5_reg.size), p5_reg, p5_tint)
	# Draw main body anchored at bottom-center
	var body_draw_rect := Rect2(Vector2(-body_reg.size.x * 0.5, -body_reg.size.y), body_reg.size)
	ci.draw_set_transform(body_pos, -wind * 0.04, Vector2.ONE * bsc)
	ci.draw_texture_rect_region(sheet, body_draw_rect, body_reg, tint)
	# Draw part 4 in front (or stump if broken)
	var j4 := variant_boss_joint_world(variant_id, 4, feet, sc, t, hit, wind)
	var p4_reg: Rect2 = vspec.stump if arm_broken else vspec.part4
	var p4_tint := tint * (Color(1.22, 1.12, 1.02) if side == 4 and not arm_broken else Color.WHITE)
	var p4_rot := (-0.18 * wind + 0.04 * sin(t * 2.8)) if not arm_broken else 0.0
	ci.draw_set_transform(j4, p4_rot, Vector2.ONE * (bsc * (0.50 if arm_broken else 0.64)))
	ci.draw_texture_rect_region(sheet, Rect2(-p4_reg.size * 0.5, p4_reg.size), p4_reg, p4_tint)
	ci.draw_set_transform(Vector2.ZERO)
	# 当前选中未破拆部位的金色锁定提示环
	if not miniature:
		var sel_ok := (side == 4 and not arm_broken) or (side == 5 and not core_broken)
		if sel_ok:
			var sel_p := j4 if side == 4 else j5
			var sel_r := (62.0 if side == 4 else 50.0) * sc
			var pulse := 0.55 + 0.45 * sin(t * 5.0)
			ci.draw_arc(sel_p, sel_r, 0.0, TAU, 36, Color(1.0, 0.84, 0.36, 0.48 + 0.32 * pulse), 3.0 * sc, true)
			ci.draw_arc(sel_p, sel_r + 7.0 * sc, 0.0, TAU, 36, Color(1.0, 0.90, 0.55, 0.22 + 0.16 * pulse), 1.6 * sc, true)

func required_pack_paths() -> Array:
	var out: Array = [
		"art/reef/enemies.png",
		BELL_ATLAS.trim_prefix("res://"),
		FOUNDRY_BG.trim_prefix("res://"), PUMP_ATLAS.trim_prefix("res://"),
		CHAMBER_BG.trim_prefix("res://"), ANGEL_ATLAS.trim_prefix("res://"),
		CHAMBER_COURT_ATLAS.trim_prefix("res://"),
		CREATOR_BODY.trim_prefix("res://"), CREATOR_ATLAS.trim_prefix("res://"),
		ENDLESS_BG.trim_prefix("res://"), SOVEREIGN_ATLAS.trim_prefix("res://"),
		"art/bosses/abyssal_whale.png", "art/bosses/iron_lung.png",
		"art/bosses/thousand_eye.png", "art/bosses/janus_split.png",
		"art/bosses/rogue_sculptor.png", "art/bosses/black_lotus.png",
		MUTATION_ICONS_A.trim_prefix("res://"), MUTATION_ICONS_B.trim_prefix("res://"),
		MUTATION_FRAMES.trim_prefix("res://"),
		SPIRE_BG.trim_prefix("res://"), SPIRE_ATLAS.trim_prefix("res://"),
		PRIEST_BODY.trim_prefix("res://"), PRIEST_CROWN.trim_prefix("res://"),
		PRIEST_LUNG.trim_prefix("res://"), PRIEST_BUD.trim_prefix("res://"),
	]
	for sub in ["crab", "sentinel", "hound", "matron", "spider", "shared"]:
		var dir := DirAccess.open(ROOT + sub)
		if dir:
			dir.list_dir_begin()
			var fn := dir.get_next()
			while fn != "":
				if not dir.current_is_dir() and fn.ends_with(".png"):
					out.append("art/rigs/%s/%s" % [sub, fn])
				fn = dir.get_next()
			dir.list_dir_end()
	return out
