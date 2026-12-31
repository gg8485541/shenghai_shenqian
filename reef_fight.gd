extends "res://circuit.gd"

# Presentation only. Count committed segments rather than planned projectiles.
signal culture_effect(action:String,slot:int,target:int,segments:int)
# 升级承接 docs/08 & docs/09：
# - 动态 1–5 席编队（含召唤硬上限 6 实体），前/后排掩护减伤；
# - 废除全局 next_hit，每只敌怪与首领每个活体部位独立行动条 + 错峰调度器（高危红条并发上限 2）；
# - 一二层全 10 怪多技能组 + 司闸官/钟楼监工多部位独立行动 + 半血二阶段 + 循环护体韧性；
# - 分层数值护膜、蜕壳高额次挡、毒蟾【孢蚀】、骨钟【超频】。

const SPECIES=["血镰螳螂","清理蟹","毒蟾","修复母虫","铆骨司闸官"]
const LIMBS=["螳臂","蟹壳","毒囊","修复腺","肉钻","锯盾"]
const BELL_SPECIES=["齿轮盾卫","撞锤傀儡","骨翼秃鹫","发条调律虫","钟楼监工"]
const BELL_LIMBS=["齿轮盾","发条撞锤","骨膜腐翼","调律钟芯","肋骨钟槌","发条胸甲"]
const FURNACE_SPECIES=["沸血猎犬","血电哨兵","蛛皇母机","血泵司祭","泵房圣母"]
const FURNACE_LIMBS=["裂骨兽颚","血电臂刃","蛛皇步足","心泵腺体","沸血泵臂","焚炉心囊"]
const SPIRE_SPECIES=["盲视菌卫","深海电母","圣庭骨祭","神经菌母","盲眼司祭"]
const SPIRE_LIMBS=["菌丝盾甲","深海电触","圣骨法杖","灵视菌囊","千眼冠","孢子肺"]
const CHAMBER_SPECIES=["裂变天使","黄金齿轮卫","圣骸拟态体","律法执行官","半苏醒造物主"]
const CHAMBER_LIMBS=["炽光翼刃","黄金枢轮","拟态残臂","圣骸法印","自断武装","黄金律心"]
const ENDLESS_SPECIES=["深渊畸兽","裂膜重卫","异化母体","契约猎主","深渊主宰"]
const ENDLESS_LIMBS=["畸骨锋刃","重铸甲壳","孢血腺囊","契约印记","拟态巨臂","深渊核"]
const ENEMY_TRAITS={
	"tr_iron_shell":["厚壳固守",[0.08,0.12,0.16]],
	"tr_ward_crush":["裂膜重击",[0.30,0.50,0.75]],
	"tr_thorns_shell":["棘壳反震",[4.0,7.0,10.0]],
	"tr_rot_suppress":["腐液抑疗",[1,2,2]],
	"tr_fast_windup":["疾充蓄能",[0.15,0.25,0.35]],
	"tr_carapace_molt":["残甲蜕皮",[1,1,1]],
	"tr_death_spore":["亡语孢爆",[10.0,16.0,22.0]],
	"tr_blood_frenzy":["同群嗜血",[0.15,0.25,0.35]],
	"tr_limb_regen":["肉芽再生",[1400,1200,1000]],
	"tr_link_shield":["共生护膜",[0.12,0.18,0.24]],
}
const MAX_ENTITIES=6
const ENCOUNTER_VERSION=2
const HIGH_WINDUP_GAP_MIN=30
const HIGH_WINDUP_GAP_MAX=50
const HIGH_WINDUP_GAP=40
const LIGHT_SUPPORT_SKILLS=[
	"crab_shell","gear_shield","brood_hatch","spider_hatch",
	"warden_shield","overseer_plate","spire_guard","mother_furnace",
	"priest_lung","creator_heart","sovereign_core_pulse",
	"whale_egg_sac","butcher_bio_lung","eye_mirror_core","janus_coffin_shield","rogue_incubator","lotus_karmic_censer",
	"res_leg_thrust","res_claw_clamp","res_acid_spit","res_abdomen_lash",
	"res_shield_ram","res_iron_fists","res_stumble_peck","res_overpressure_pulse",
	"res_frenzy_claws","res_iron_knee","res_fang_acid","res_self_pulse","res_stump_lunge"
]
const CHAPTERS=["reef","bell","furnace","spire","chamber"]
const ENDLESS_VISUAL_ZONES=["bell","furnace","spire","chamber","reef"]
const CHAPTER_NAMES={"reef":"泄压肉渠","bell":"骨钟工坊","furnace":"炼血熔炉","spire":"灵视菌塔","chamber":"造物主心室"}
const VARIANT_BOSS_META={
	"abyssal_whale":{
		"name":"苍溟胎鲸",
		"limbs":["发光骨颚触鞭","深海育卵胎囊"],
		"p4":["whale_maw_whip","发光骨颚触鞭蓄力",225],
		"p5":["whale_egg_sac","深海育卵胎囊涌动",200],
		"counter":"苍溟逆潮  ·  骨颚反噬",
		"shock":{"id":"whale_surge","windup_label":"深海潮涌蓄力","cast_label":"苍溟胎鲸 · 深海潮涌爆发！","interrupt_label":"循环破韧 · 打断深海潮涌！"},
	},
	"iron_lung":{
		"name":"铁肺屠宰机",
		"limbs":["液压裂骨电锯","铁笼生物肺炉"],
		"p4":["butcher_chainsaw","液压裂骨电锯蓄力",215],
		"p5":["butcher_bio_lung","铁笼生物肺炉鼓风",195],
		"counter":"过载裂骨  ·  电锯反切",
		"shock":{"id":"butcher_steam_burst","windup_label":"超压蒸汽蓄力","cast_label":"铁肺屠宰机 · 超压蒸汽喷爆！","interrupt_label":"循环破韧 · 打断超压蒸汽！"},
	},
	"thousand_eye":{
		"name":"千瞳折镜畸体",
		"limbs":["千手裂爪","裂镜千瞳核"],
		"p4":["eye_myriad_claw","千手裂爪蓄力",220],
		"p5":["eye_mirror_core","裂镜千瞳核折射",200],
		"counter":"折镜反夺  ·  千手逆撕",
		"shock":{"id":"eye_eldritch_gaze","windup_label":"不可名状凝视蓄力","cast_label":"千瞳折镜畸体 · 不可名状凝视！","interrupt_label":"循环破韧 · 打断不可名状凝视！"},
	},
	"janus_split":{
		"name":"双面裂脊者",
		"limbs":["裂棺重盾壳","寄生脊索子体"],
		"p4":["janus_coffin_shield","裂棺重盾壳镇压",215],
		"p5":["janus_spine_spawn","寄生脊索子体突袭",200],
		"counter":"裂棺逆震  ·  脊索反穿",
		"shock":{"id":"janus_dual_shatter","windup_label":"双面共鸣蓄力","cast_label":"双面裂脊者 · 双面共鸣震裂！","interrupt_label":"循环破韧 · 打断双面共鸣！"},
	},
	"rogue_sculptor":{
		"name":"失控造躯师",
		"limbs":["禁忌融合巨臂","失控培养背囊"],
		"p4":["rogue_fused_arm","禁忌融合巨臂蓄力",220],
		"p5":["rogue_incubator","失控培养背囊孵化",200],
		"counter":"禁忌夺臂  ·  过载反穿",
		"shock":{"id":"rogue_overpressure","windup_label":"失控放压蓄力","cast_label":"失控造躯师 · 失控放压过载！","interrupt_label":"循环破韧 · 打断失控放压！"},
	},
	"black_lotus":{
		"name":"黑莲镇狱明王",
		"limbs":["诛仙骨剑臂","黑莲煞骨丹炉"],
		"p4":["lotus_demon_blade","诛仙骨剑臂蓄力",220],
		"p5":["lotus_karmic_censer","黑莲煞骨丹炉燃火",200],
		"counter":"业火逆焚  ·  骨剑反斩",
		"shock":{"id":"lotus_hell_wheel","windup_label":"镇狱法轮蓄力","cast_label":"黑莲镇狱明王 · 镇狱业火法轮！","interrupt_label":"循环破韧 · 打断镇狱法轮！"},
	},
}

static func variant_boss_name(v:String)->String:
	if VARIANT_BOSS_META.has(v):return str(VARIANT_BOSS_META[v].name)
	return ""
const ECHO_KEYS=["bell","furnace","spire"]
const ECHO_NAMES={"bell":"钟摆","furnace":"血池","spire":"潮汐"}

static func scene_chapter(chapter:String,depth:int)->String:
	return str(CHAPTERS[maxi(0,depth-1)%CHAPTERS.size()]) if chapter=="endless" else chapter

static func pressure_echo(run:Dictionary)->String:
	var chapter:=str(run.get("zone","reef"))
	if chapter=="endless" or int(run.get("depth",1))<4:return ""
	var pool:=ECHO_KEYS.duplicate()
	pool.erase(chapter)
	if chapter=="chamber":return "furnace"
	return str(pool[absi(int(run.get("seed",0)))%pool.size()])

static func endless_echoes(depth:int)->Array:
	var index:=maxi(0,depth-1)%ECHO_KEYS.size()
	var modes:=[ECHO_KEYS[index]]
	if depth>=4:modes.append(ECHO_KEYS[(index+1)%ECHO_KEYS.size()])
	return modes

static func echo_names(modes:Array)->String:
	var labels:=PackedStringArray()
	for mode in modes:labels.append(str(ECHO_NAMES.get(mode,"")))
	return "＋".join(labels)

const ZONE_PARTS={
	"reef":[1,59,9,3,0,2],
	"bell":[22,11,24,4,8,6],
	"furnace":[53,10,36,20,29,5],
	"spire":[13,19,67,25,34,30],
	"chamber":[17,21,69,35,27,32],
	"endless":[17,10,36,35,27,32],
}
const ZONE_VARIANT_PARTS={
	"reef":[64,51,60,45,0,2],
	"bell":[40,39,7,65,8,6],
	"furnace":[18,61,38,66,29,5],
	"spire":[41,15,68,55,34,30],
	"chamber":[70,42,12,31,27,32],
	"endless":[70,61,69,31,29,34],
}
const ZONE_SOCKETS={
	"reef":["arm_socket","back_socket","gland_head_socket","gland_head_socket","arm_socket","off_arm_socket"],
	"bell":["arm_socket","arm_socket","back_socket","gland_head_socket","arm_socket","torso_socket"],
	"furnace":["gland_head_socket","arm_socket","leg_socket","gland_head_socket","arm_socket","torso_socket"],
	"spire":["arm_socket","arm_socket","gland_head_socket","back_socket","gland_head_socket","back_socket"],
	"chamber":["back_socket","arm_socket","arm_socket","gland_head_socket","arm_socket","torso_socket"],
	"endless":["back_socket","arm_socket","arm_socket","gland_head_socket","arm_socket","torso_socket"],
}

static func part_table_for(z:String)->Array:
	return ZONE_PARTS.get(z,ZONE_PARTS["reef"])

static func variant_part_table_for(z:String)->Array:
	return ZONE_VARIANT_PARTS.get(z,ZONE_VARIANT_PARTS["reef"])

static func drop_part_for(z:String, sp:int, is_variant:bool=false)->int:
	var tbl:Array=variant_part_table_for(z) if is_variant else part_table_for(z)
	return int(tbl[clampi(sp,0,tbl.size()-1)])

static func socket_for(z:String, sp:int)->String:
	var tbl:Array=ZONE_SOCKETS.get(z,ZONE_SOCKETS["reef"])
	return str(tbl[clampi(sp,0,tbl.size()-1)])

# 规则版本 / run.seed / zone / depth / room / path / wave / uid / event_kind / node_id
static func derive_seed(rule_ver:int, r_seed:int, z:String, depth:int, rm:String, path_key:String, wave:int, uid:String, event_kind:String, node_id:String="")->int:
	var s="%d|%d|%s|%d|%s|%s|%d|%s|%s|%s"%[rule_ver,r_seed,z,depth,rm,path_key,wave,uid,event_kind,node_id]
	var h:int=1469598103
	var bytes=s.to_utf8_buffer()
	for b in bytes:
		h=(h^int(b))*16777619
		h=h&0x7fffffff
	return maxi(1,h)

var zone="reef"
var room=""
var creatures=[]
var torn=[]
var high=false
var side=4
var special=false
var grafts=[]
var sample=-1
# moved molted to circuit.gd
var poison=0
var first_repair=400
var next_bell=-1
var bell_interval=500
var bell_pulse_tick=-1000
var bell_chimes=0
var toughness=[]
var messages=[]
var reversed_at=-1
# 演出事件独立于战报和技能脉冲。来源随接驳队列保存，不能按最近一次破拆推断。
signal combat_moment(kind:String, target:int, part:int)
var reverse_from_boss:=false
var reverse_started:=0
var counter=0
var flash_part=-1
var flash_tick=-1000
var assisted=true
var umb_tags={}
var culture_waves:Array=[]
var carrier_left:=0
var carrier_umb:=""
var boss_phase=1
var boss_shock_cd=900
var boss_shock_wind=0
var boss_shock_max=240
var boss_shock_hit_at=0
var locked_origin_uid=""
var locked_origin_socket=""
var locked_host_uid=""
var combo_links=[] # [{"group":id,"leader":idx,"members":[idx...],"cancel_uid":uid,"cancel_parts":[],"label":str}]
# --- Phase doc15：分级破拆偏好、首领单件锁定、残躯技与战斗统计 ---
var break_pref:String="smart"
var collected_genes:Dictionary={}
var hunt_part:int=-1
var auto_hunt_uid:String=""
var random_pick_uid:String=""
var random_pick_rng:RandomNumberGenerator=null
var boss_native_broken_key:String=""
var boss_native_broken_part:int=-1
var boss_native_locked:bool=false
var combo_used:bool=false
var desperation_triggered:bool=false
var active_synergies:Dictionary={}
const BattleReport=preload("res://battle_report.gd")
var review:BattleReport
var fight_stats:Dictionary={}
var exp_durability_mode:String="current" # "current" | "fast_only" | "legacy_slow" | "tiered"
var exp_ward_break_mode:String="off" # "off" | "heavy_fragile" | "heavy_fragile_front_atk"
var exp_residual_enabled:bool=true
# --- Phase C2：三层炼血熔炉、2 波连续房、沸腾血池与首领「异化再生芽」 ---
var wave_idx=1
var wave_total=1
var pending_waves=[]
var pending_wave_specs=[]
var next_pool=-1
var pool_interval=450
var pool_pulses=0
var pool_ignitions=0
var boss_regen_tick=0
var boss_regen_max=1100
var boss_regen_count=0
var boss_cauterize_end=0
var boss_bud_active=false
var boss_bud_shell=0
var boss_bud_max_shell=45
var boss_cauterize_count=0
var boss_bud_breaks=0
# --- 切片 3B：泵房圣母半血抓取融合状态（承接 matron-rig-v1 与 14 号 §3） ---
var matron_fuse_state="idle" # idle / waiting / grabbing / fused / cancelled
var matron_hound_uid=""
var matron_wait_cd=0
var matron_grab_tick=0
var matron_shoulder_jaw=false
var matron_shoulder_broken=false
var matron_shoulder_shell=0
var matron_core_exposed_end=0
# --- 蛛皇母机「震囊落虱」虫群状态（承接 docs/11 与 spider-rig-v1） ---
var spider_swarms=[]
var spider_pending_second={}
var spider_swarm_seq=0
var spider_swarm_tutorial_shown=false
# --- Phase C3：四层灵视菌塔、孢雾神经潮汐与 10 条三阶敌方特性 ---
var next_tide=-1
var tide_interval=550
var tide_pulses=0
var tide_reversals=0
var tide_break_armed=false
# --- Phase D2：五层「造物主心室」反向嫁接三阶段首领 + 无尽深渊回响 ---
var run_depth=1
var run_seed=0
var run_path=""
var summon_serial=0
var wave_records=[]
var broken_limbs={}
var echo_mode=""
var native_zone:=""
var echo_modes:Array=[]
var extra_timers:Array=[]
var next_same_echo:=-1
var same_echo_interval:=0
var boss_swap_kind="mech"
var boss_swap_count=0
var grafted_active=false
var grafted_slot=-1
var grafted_part=-1
var grafted_shell=0
var grafted_max_shell=55
var grafted_reclaimed=false
var grafted_backfire_count=0
var grafted_atk_cd=280
var hijack_active=false
var hijack_wind=0
var hijack_reversed=false
var hijack_reversed_count=0
var sovereign_phase_echo:String="bell"
var sovereign_phase_idx:int=0
var sovereign_shift_count:int=0
var boss_variant:String=""
var whale_tide_pressure:int=0
var butcher_heat:int=0
var butcher_overheat_end:int=0
var eye_mirror_charges:int=0
var eye_core_exposed:bool=false
var eye_mirror_cd:int=0
var janus_split_active:bool=false
var janus_split_cd:int=0
var rogue_pressure:int=0
var lotus_karma_stacks:int=0
var lotus_heal_siphon_end:int=0

func _add_butcher_heat(amount:int):
	if boss_variant!="iron_lung" or amount<=0:return
	butcher_heat+=amount
	if butcher_heat>=100:
		butcher_heat=0
		butcher_overheat_end=clock+420
		note("butcher_overheat",-1,0,420,"铁肺过热 · 攻强+20% / 暴露破甲窗口（易伤+25% 破韧+35%）")
		announce("铁肺屠宰机过热！暴露破甲窗口（4.2s）！")

func boss_shock_spec()->Dictionary:
	if boss_variant!="" and VARIANT_BOSS_META.has(boss_variant):
		return VARIANT_BOSS_META[boss_variant].shock
	match zone:
		"bell":
			return {"id":"overseer_chime","windup_label":"失律钟鸣蓄力","cast_label":"失律钟鸣 · 延迟冷却！","interrupt_label":"循环破韧 · 打断失律钟鸣！"}
		"furnace":
			return {"id":"mother_boil","windup_label":"熔炉沸血蓄力","cast_label":"熔炉沸血震荡！","interrupt_label":"循环破韧 · 打断熔炉沸血！"}
		"spire":
			return {"id":"priest_resonance","windup_label":"灵视诅咒蓄力","cast_label":"盲眼司祭 · 灵视同步诅咒！","interrupt_label":"循环破韧 · 打断灵视诅咒！"}
		"chamber":
			return {"id":"creator_decree","windup_label":"律法裁决蓄力","cast_label":"半苏醒造物主 · 律法裁决波！","interrupt_label":"循环破韧 · 打断律法裁决！"}
		"endless":
			return {"id":"sovereign_collapse","windup_label":"深渊坍缩蓄力","cast_label":"深渊主宰 · 深渊坍缩波！","interrupt_label":"循环破韧 · 打断深渊坍缩！"}
		_:
			return {"id":"warden_shock","windup_label":"闸门震荡蓄力","cast_label":"闸门泄压震荡！","interrupt_label":"循环破韧 · 打断闸门震荡！"}

func _advance_sovereign_echo():
	var cycle:Array=echo_modes if echo_modes.size()>=2 else ECHO_KEYS
	if cycle.is_empty():return
	sovereign_phase_idx=(sovereign_phase_idx+1)%cycle.size()
	if cycle.size()>1 and str(cycle[sovereign_phase_idx])==sovereign_phase_echo:
		sovereign_phase_idx=(sovereign_phase_idx+1)%cycle.size()
	sovereign_phase_echo=str(cycle[sovereign_phase_idx])
	sovereign_shift_count+=1
	note("sovereign_shift",-1,0,sovereign_shift_count,"深渊主宰换相 · "+str(ECHO_NAMES.get(sovereign_phase_echo,"")))

func species_name(sp:int)->String:
	if sp==4 and boss_variant!="" and VARIANT_BOSS_META.has(boss_variant):
		return str(VARIANT_BOSS_META[boss_variant].name)
	if zone=="endless":return ENDLESS_SPECIES[sp]
	if zone=="chamber":return CHAMBER_SPECIES[sp]
	if zone=="spire":return SPIRE_SPECIES[sp]
	if zone=="furnace":return FURNACE_SPECIES[sp]
	return BELL_SPECIES[sp] if zone=="bell" else SPECIES[sp]

func limb_name(part:int)->String:
	if part in [4,5] and boss_variant!="" and VARIANT_BOSS_META.has(boss_variant):
		return str(VARIANT_BOSS_META[boss_variant].limbs[part-4])
	if zone=="endless":return ENDLESS_LIMBS[part]
	if zone=="chamber":return CHAMBER_LIMBS[part]
	if zone=="spire":return SPIRE_LIMBS[part]
	if zone=="furnace":return FURNACE_LIMBS[part]
	return BELL_LIMBS[part] if zone=="bell" else LIMBS[part]

static func trait_tier(u:Dictionary, tid:String)->int:
	return int(u.get("traits",{}).get(tid,0))

static func assign_enemy_traits(units:Array, rng:RandomNumberGenerator, max_tier:int=1, per_unit:int=1):
	if per_unit<=0 or max_tier<=0:return
	var pool=ENEMY_TRAITS.keys()
	var has_wave_link_or_regen=false
	for u in units:
		if bool(u.get("summon",false)):continue
		var tmap:Dictionary=u.get("traits",{})
		var tries=0
		while tmap.size()<per_unit and tries<24:
			tries+=1
			var cand:String=pool[rng.randi_range(0,pool.size()-1)]
			if tmap.has(cand):continue
			# 防毒瘤互斥铁律：棘壳⊥蜕皮；裂膜⊥疾充；单波至多 1 只共生护膜/肉芽再生
			if cand=="tr_thorns_shell" and tmap.has("tr_carapace_molt"):continue
			if cand=="tr_carapace_molt" and tmap.has("tr_thorns_shell"):continue
			if cand=="tr_ward_crush" and tmap.has("tr_fast_windup"):continue
			if cand=="tr_fast_windup" and tmap.has("tr_ward_crush"):continue
			if cand in ["tr_link_shield","tr_limb_regen"] and has_wave_link_or_regen:continue
			var tier=rng.randi_range(1,clampi(max_tier,1,3))
			tmap[cand]=tier
			if cand in ["tr_link_shield","tr_limb_regen"]:
				has_wave_link_or_regen=true
			if cand=="tr_iron_shell":
				u.shell_dr=minf(0.45,float(u.get("shell_dr",0.0))+float(ENEMY_TRAITS[cand][1][tier-1]))
		u["traits"]=tmap

# 每档按普通、精英、首领分别指定生命和出招威力。教学、裂隙与无尽沿用原规则。
const ROOM_CURVES := {
	"reef": {
		1:[[1.13,1.00],[1.62,1.18],[1.45,1.32]],
		2:[[1.24,1.10],[1.64,1.20],[1.50,1.33]],
		3:[[1.70,1.40],[1.88,1.45],[1.86,1.50]],
		4:[[2.34,2.00],[3.42,2.62],[4.02,2.88]]},
	"bell": {
		1:[[1.04,1.00],[1.58,1.12],[1.40,1.26]],
		2:[[1.20,1.10],[1.60,1.14],[1.54,1.28]],
		3:[[1.59,1.38],[1.80,1.42],[1.82,1.45]],
		4:[[2.22,1.94],[3.34,2.64],[3.75,2.88]]},
	"furnace": {
		2:[[1.13,1.05],[1.10,1.02],[1.05,1.00]],
		4:[[2.09,1.86],[2.55,2.24],[2.69,2.39]]},
	"spire": {
		1:[[1.00,1.00],[1.00,0.94],[1.00,0.93]],
		4:[[2.03,1.77],[2.26,2.07],[2.42,2.21]]},
	"chamber": {
		1:[[1.00,1.00],[1.00,0.94],[1.00,0.94]],
		2:[[1.16,1.09],[1.20,1.12],[1.22,1.14]],
		4:[[2.02,1.77],[2.26,2.05],[2.42,2.20]]}
}
var room_curve:Array=[]

func _depth_hp_mul()->float:
	if not room_curve.is_empty():return room_curve[0]
	if zone=="endless":return 1.0+0.20*float(maxi(0,run_depth-1))
	return [1.0,1.0,1.28,1.56,1.88][clampi(run_depth,1,4)]

func _depth_sh_mul()->float:
	if not room_curve.is_empty() and zone=="furnace" and run_depth==2:return 1.05
	if zone=="endless":return 1.0+0.10*float(maxi(0,run_depth-1))
	return [1.0,1.0,1.15,1.32,1.50][clampi(run_depth,1,4)]

func _depth_dmg_mul()->float:
	if not room_curve.is_empty():return room_curve[1]
	if zone=="endless":return 1.0+0.12*float(maxi(0,run_depth-1))
	return [1.0,1.0,1.20,1.38,1.55][clampi(run_depth,1,4)]

func _make_enemy(species:int, idx:int, is_summon:bool=false, faction_variant:String="wild")->Dictionary:
	var life:int
	var sh:int
	if is_summon:
		life=110 if zone=="reef" else (160 if zone=="bell" else (200 if zone=="furnace" else (220 if zone=="spire" else 250)))
		sh=16 if zone=="reef" else (22 if zone=="bell" else (26 if zone=="furnace" else (28 if zone=="spire" else 34)))
	else:
		if zone=="endless":
			life=[560,640,480,980,4600][species]
			sh=[66,70,46,72,150][species]
		elif zone=="chamber":
			life=[560,620,470,920,4400][species]
			sh=[65,68,45,68,145][species]
		elif zone=="spire":
			life=[520,580,440,860,4000][species]
			sh=[62,64,42,64,135][species]
		elif zone=="furnace":
			life=[460,540,390,780,3500][species]
			sh=[56,62,38,58,125][species]
		else:
			life=([380,440,310,640,2600][species] if zone=="bell" else [280,360,240,520,1850][species])
			sh=([52,44,30,48,110][species] if zone=="bell" else [30,48,26,40,95][species])
		if room=="G" and species in [0,1]:life=roundi(life*1.12)
		# doc15 §6：分层耐久对照实验（默认 current 保持现有逻辑不变）
		if room in ["A","B","C","D","F"] and species<3:
			if exp_durability_mode=="current":
				if zone in ["reef","bell"] and not (zone=="reef" and room=="A" and not high):
					life=roundi(life*1.25)
					sh=roundi(sh*1.15)
			elif exp_durability_mode=="tiered":
				if zone=="reef":
					var rm_bc:bool=(room in ["B","C"])
					life=roundi(life*(1.30 if rm_bc else 1.18))
					sh=roundi(sh*(1.18 if rm_bc else 1.10))
				elif zone=="bell":
					var bm_bc:bool=(room in ["B","C"])
					life=roundi(life*(1.22 if bm_bc else 1.10))
					sh=roundi(sh*(1.12 if bm_bc else 1.06))
				elif zone=="furnace" and room in ["B","C"]:
					life=roundi(life*1.10)
					sh=roundi(sh*1.08)
	var depth_hp_mul=_depth_hp_mul()
	var depth_sh_mul=_depth_sh_mul()
	var scaled_life=roundi(life*depth_hp_mul)
	var scaled_sh=roundi(sh*depth_sh_mul)
	var u=unit(scaled_life)
	var uid:String
	if is_summon:
		summon_serial+=1
		uid="%d/%s/%d/%s/%d/s%02d"%[run_seed,zone,run_depth,room,wave_idx,summon_serial]
	else:
		uid="%d/%s/%d/%s/%d/%02d"%[run_seed,zone,run_depth,room,wave_idx,idx]
	u.uid=uid
	u.seat=idx
	u.wave=wave_idx
	u.faction_variant=faction_variant
	u.killed=false
	u.swallowed=false
	u.reward_eligible=not is_summon
	var is_boss_unit=(room=="H" and species==4 and not is_summon)
	var limb_sp=side if is_boss_unit else species
	var sock_id=socket_for(zone,limb_sp)
	var drop_p=int(part_table_for(zone)[clampi(limb_sp,0,part_table_for(zone).size()-1)])
	var l_part="%s:%d"%[zone,limb_sp]
	var l_grafted=false
	var l_fv=faction_variant
	# 切片 3A（10 号 §2.5）：加压肉渠中的首只清理蟹嫁接「修会六联发条蜂巢」
	if zone=="reef" and species==1 and high and not is_summon and idx==0 and room in ["B","D","F","G"]:
		l_part="back_hive"
		drop_p=7
		l_grafted=true
		l_fv="brass_order"
		faction_variant="brass_order"
	u.faction_variant=l_fv
	u.limbs=[{
		"origin_uid":uid,
		"origin_socket":sock_id,
		"socket_id":sock_id,
		"limb_part":l_part,
		"drop_part":drop_p,
		"species":limb_sp,
		"host_species":species,
		"is_boss":is_boss_unit,
		"is_summon":is_summon,
		"faction_variant":l_fv,
		"grafted":l_grafted,
		"reward_eligible":not is_summon,
		"broken":false,
		"broken_tick":-1,
		"wave":wave_idx,
		"seat":idx,
		"shell":scaled_sh,
		"max_shell":scaled_sh,
	}]
	u.active_socket=sock_id
	u.desperation_used=false
	u.bleed_chase_armed=false
	u.shell=scaled_sh
	u.max_shell=scaled_sh
	u.row=1 if species in [2,3] else 0
	u.species=species
	u.summon=is_summon
	if zone=="endless" and species<4:
		u["visual_zone"]=ENDLESS_VISUAL_ZONES[posmod(run_depth-1+species+idx,ENDLESS_VISUAL_ZONES.size())]
	u.cyclic_poise=(species in [3,4]) and not is_summon
	u.shell_dr=0.20 if species==4 else (0.14 if species==3 else (0.08 if not is_summon else 0.0))
	u.traits={}
	u.frenzy_mul=1.0
	u.enemy_molt=0
	u.link_sh_cd=600
	u.trait_regen_cd=0
	# 进场错峰偏移（防止多怪同帧秒杀主角）
	var base_atk=[300,380,350,360,360][species] if zone=="reef" else ([360,380,320,370,340][species] if zone=="bell" else [310,360,330,360,340][species])
	var base_sk=[750,850,850,900,680][species] if zone=="reef" else ([800,850,750,800,650][species] if zone=="bell" else [720,780,820,820,640][species])
	# 只调整后续普攻节奏，保留进场错峰与技能预警时间。
	if not room_curve.is_empty():
		if run_depth==4:
			var interval_scale:=0.92
			if room in ["G","H"]:
				interval_scale=0.66 if zone in ["reef","bell"] else 0.82
			base_atk=roundi(base_atk*interval_scale)
		elif zone in ["reef","bell"] and species==4:
			base_atk=mini(base_atk,260 if zone=="reef" else 300)
		elif zone=="furnace" and run_depth==2 and room in ["G","H"]:
			base_atk=roundi(base_atk*1.14)
	u.atk_max=base_atk
	u.atk_cd=180+idx*75
	u.sk_max=base_sk
	u.sk_cd=(320+idx*110) if exp_durability_mode=="legacy_slow" else ((150+idx*70) if room in ["A","B","C","D","F"] else (320+idx*110))
	u.sk2_cd=520 if species==4 else 0 # 首领副部位独立冷却
	u.stagger_cd=0
	u.broken_at_tick=-1
	u.residual_casts=0
	u.pipe_cd=first_repair if species==3 else 0
	u.windup=0
	u.windup_max=0
	u.windup_kind=""
	u.windup_label=""
	u.windup_hit_at=0
	u.windup_tier="normal"
	u.windup_heavy=false
	u.combo_group=""
	u.combo_cancel_uid=""
	u.rate_acc=0
	u.phase=1
	if not is_summon and zone=="furnace" and species==1 and high and room in ["F","G"]:
		equip_sentinel_dual_parts_unit(u)
	return u

func _snapshot_unit(u:Dictionary)->Dictionary:
	var l_copy=[]
	for l in u.get("limbs",[]):
		var lc=l.duplicate(true)
		var bkey="%s|%s"%[str(lc.get("origin_uid","")),str(lc.get("origin_socket",""))]
		if broken_limbs.has(bkey):
			lc["broken"]=true
			lc["broken_tick"]=int(broken_limbs[bkey].get("broken_tick",-1))
		l_copy.append(lc)
	return {
		"uid":str(u.get("uid","")),
		"wave":int(u.get("wave",wave_idx)),
		"seat":int(u.get("seat",0)),
		"species":int(u.get("species",0)),
		"faction_variant":str(u.get("faction_variant","wild")),
		"is_boss":(room=="H" and int(u.get("species",0))==4 and not bool(u.get("summon",false))),
		"summon":bool(u.get("summon",false)),
		"reward_eligible":bool(u.get("reward_eligible",not bool(u.get("summon",false)))),
		"swallowed":bool(u.get("swallowed",false)),
		"killed":(not bool(u.get("swallowed",false))) and int(u.get("hp",1))<=0,
		"limbs":l_copy,
	}

func _archive_wave(units:Array):
	var seen={}
	for r in wave_records:
		seen[str(r.get("uid",""))]=true
	for u in units:
		var uid=str(u.get("uid",""))
		if uid!="" and seen.has(uid):continue
		wave_records.append(_snapshot_unit(u))
		if uid!="":seen[uid]=true

func all_wave_records()->Array:
	var out=[]
	var seen={}
	for r in wave_records:
		var uid=str(r.get("uid",""))
		if uid!="" and seen.has(uid):continue
		out.append(r.duplicate(true))
		if uid!="":seen[uid]=true
	for u in targets:
		var uid=str(u.get("uid",""))
		if uid!="" and seen.has(uid):continue
		out.append(_snapshot_unit(u))
		if uid!="":seen[uid]=true
	return out

func transfer_limb(src_idx:int, dst_idx:int, new_socket_id:String="shoulder_socket")->bool:
	if src_idx<0 or src_idx>=targets.size() or dst_idx<0 or dst_idx>=targets.size() or src_idx==dst_idx:return false
	var src=targets[src_idx]
	var dst=targets[dst_idx]
	var src_limbs:Array=src.get("limbs",[])
	if src_limbs.is_empty():return false
	var moved:Dictionary=src_limbs.pop_front().duplicate(true)
	if bool(moved.get("broken",false)):return false
	# 14 号规则：移植只改当前宿主和插槽，原始 uid / origin_socket / reward_eligible 保持不变；被吞噬不记击杀
	var prev_origin=str(moved.get("origin_uid",""))
	var prev_sock=str(moved.get("origin_socket",""))
	moved["socket_id"]=new_socket_id if new_socket_id!="" else str(moved.get("socket_id",""))
	moved["grafted"]=true
	moved["host_species"]=int(dst.get("species",0))
	var dst_limbs:Array=dst.get("limbs",[])
	dst_limbs.append(moved)
	dst["limbs"]=dst_limbs
	src["limbs"]=src_limbs
	src["swallowed"]=true
	src["killed"]=false
	src["hp"]=0
	src["respawn"]=99999999
	# 14 号规则：若玩家原本锁定该供体或该部件，锁定自动随部位转移到新宿主
	if (locked_origin_uid!="" and locked_origin_uid==prev_origin) or focus==src_idx:
		locked_origin_uid=prev_origin
		locked_origin_socket=prev_sock
		locked_host_uid=str(dst.get("uid",""))
		focus=dst_idx
	return true

func _spawn_formation(run)->Array:
	if room=="X":return [0,1,2]
	if zone in ["chamber","endless"]:
		match room:
			"A":return [0,2,0] if high else [0,2]
			"B":return [0,1,2,0] if high else [0,1,2]
			"C":return [1,0,2,2]
			"D":return [0,1,2,2] if high else [0,1,2]
			"F":return ([0,1,2] if run.path=="B" else [1,2,2])
			"G":return [0,1,3,2]
			"H":return [4]
	if zone=="spire":
		match room:
			"A":return [0,2,0] if high else [0,2]
			"B":return [0,1,2,0] if high else [0,1,2]
			"C":return [1,0,2,2]
			"D":return [0,1,2,2] if high else [0,1,2]
			"F":return ([0,1,2] if run.path=="B" else [1,2,2])
			"G":return [0,1,3,2]
			"H":return [4]
	if zone=="furnace":
		match room:
			"A":return [0,2,0] if high else [0,2]
			"B":return [0,1,2,0] if high else [0,1,2]
			"C":return [1,0,2,2]
			"D":return [0,1,2,2] if high else [0,1,2]
			"F":return ([0,1,2] if run.path=="B" else [1,2,2])
			"G":return [0,1,3,2]
			"H":return [4]
	if zone=="bell":
		match room:
			"A":return [0,2,0] if high else [0,2]
			"B":return [0,1,2,0] if high else [0,1,2]
			"C":return [1,0,2,2]
			"D":return [0,1,2,2] if high else [0,1,2]
			"F":return ([0,0,1] if run.path=="B" else [1,2,2])
			"G":return [0,1,0,3,2] if high else [0,1,3,2]
			"H":return [4]
	else:
		match room:
			"A":return [0,2,0] if high else [0,2]
			"B":return [1,0,2,0] if high else [1,0,2]
			"C":return [0,2,2,1] if high else [0,2,2]
			"D":return [1,0,2,0] if high else [1,0,2]
			"F":return ([1,1,0] if run.path=="B" else [0,2,2])
			"G":return [1,0,3,2] if high else [1,0,3]
			"H":return [4]
	return [0]

func _make_enemy_from_spec(spec:Dictionary, idx:int)->Dictionary:
	var sp=int(spec.get("species",0))
	var fv=str(spec.get("faction_variant","wild"))
	var u=_make_enemy(sp,idx,false,fv)
	var s_uid=str(spec.get("uid",""))
	if s_uid!="":u.uid=s_uid
	u.wave=int(spec.get("wave",wave_idx))
	u.seat=int(spec.get("seat",idx))
	u.row=int(spec.get("row",u.row))
	u.faction_variant=fv
	u.contract_host=bool(spec.get("contract_host",false))
	var s_limbs:Array=spec.get("limbs",[])
	if not s_limbs.is_empty():
		var lc=[]
		for l in s_limbs:
			var ld:Dictionary=l.duplicate(true)
			if not ld.has("shell"):ld["shell"]=int(u.shell)
			if not ld.has("max_shell"):ld["max_shell"]=int(u.max_shell)
			lc.append(ld)
		u.limbs=lc
		u.active_socket=str(lc[0].get("socket_id",socket_for(zone,sp)))
	if zone=="furnace" and sp==1 and high and room in ["F","G"]:
		equip_sentinel_dual_parts_unit(u)
	var s_traits:Dictionary=spec.get("traits",{}).duplicate(true)
	u.traits=s_traits
	if s_traits.has("tr_iron_shell"):
		var tier=int(s_traits["tr_iron_shell"])
		u.shell_dr=minf(0.45,float(u.get("shell_dr",0.0))+float(ENEMY_TRAITS["tr_iron_shell"][1][clampi(tier-1,0,2)]))
	return u

func _auto_lock_hunt_uid(hunt_uid:String):
	if hunt_uid=="":return
	for i in targets.size():
		if str(targets[i].get("uid",""))==hunt_uid and active(i):
			auto_hunt_uid=hunt_uid
			focus=i
			locked_host_uid=hunt_uid
			var limbs:Array=targets[i].get("limbs",[])
			if not limbs.is_empty():
				locked_origin_uid=str(limbs[0].get("origin_uid",""))
				locked_origin_socket=str(limbs[0].get("origin_socket",""))
			return

func enter(run):
	mastery=ArmWeapons.Mastery.new()
	flights.clear()
	if review!=null:review=BattleReport.new()
	reversed_at=-1
	reverse_from_boss=false
	grafts.clear()
	native_zone=str(run.get("zone","reef"))
	room=run.room
	zone=str(run.get("rift_source",native_zone)) if room=="X" else native_zone
	run_depth=maxi(1,int(run.get("depth",1)))
	room_curve=[]
	if room!="X" and not run.get("tutorial_segment",false):
		var bands:Array=ROOM_CURVES.get(zone,{}).get(run_depth,[])
		if not bands.is_empty():room_curve=bands[2 if room=="H" else (1 if room=="G" else 0)]
	run_seed=int(run.get("seed",42))
	run_path=str(run.get("path",""))
	summon_serial=0
	wave_records.clear()
	broken_limbs.clear()
	locked_origin_uid=""
	locked_origin_socket=""
	locked_host_uid=""
	combo_links.clear()
	combo_used=false
	desperation_triggered=false
	active_synergies.clear()
	boss_native_broken_key=""
	boss_native_broken_part=-1
	boss_native_locked=false
	break_pref=str(run.get("break_pref","smart"))
	if break_pref not in ["smart","attack","defense","uncollected","hunt","random"]:
		break_pref="smart"
	collected_genes=(run.get("collected_genes",{}) as Dictionary).duplicate()
	hunt_part=-1 if run.get("hunt_complete",false) else int(run.get("hunt_part",-1))
	auto_hunt_uid=""
	random_pick_uid=""
	random_pick_rng=RandomNumberGenerator.new()
	random_pick_rng.seed=derive_seed(ENCOUNTER_VERSION,run_seed,zone,run_depth,room,run_path,1,"","target_pick")
	heal_source_ticks.clear()
	_reset_fight_stats()
	boss_shock_hit_at=0
	high=run_depth>1
	locked_slots.clear()
	grafted_active=false
	grafted_slot=-1
	grafted_part=-1
	grafted_shell=0
	grafted_reclaimed=false
	grafted_backfire_count=0
	vine_empower=false
	grafted_atk_cd=280
	hijack_active=false
	hijack_wind=0
	hijack_reversed=false
	hijack_reversed_count=0
	boss_swap_kind="mech"
	boss_swap_count=0
	echo_modes.clear()
	if native_zone=="endless":
		echo_modes=endless_echoes(run_depth)
	else:
		for mode in [run.get("tide_echo",""),pressure_echo(run),run.get("rift_echo","") if room=="X" else ""]:
			if mode in ECHO_KEYS:echo_modes.append(mode)
	echo_mode=str(echo_modes[0]) if not echo_modes.is_empty() else ""
	sovereign_phase_echo=echo_mode if echo_mode!="" else "bell"
	sovereign_phase_idx=0
	sovereign_shift_count=0
	var raw_bv:=str(run.get("boss_variant",""))
	boss_variant=raw_bv if (room=="H" and VARIANT_BOSS_META.has(raw_bv)) else ""
	whale_tide_pressure=25 if (boss_variant=="abyssal_whale" and run_depth>=3) else 0
	butcher_heat=30 if (boss_variant=="iron_lung" and run_depth>=3) else 0
	butcher_overheat_end=0
	eye_mirror_charges=1 if (boss_variant=="thousand_eye" and run_depth>=3) else 0
	eye_core_exposed=false
	eye_mirror_cd=0
	janus_split_active=false
	janus_split_cd=0
	rogue_pressure=25 if (boss_variant=="rogue_sculptor" and run_depth>=3) else 0
	lotus_karma_stacks=1 if (boss_variant=="black_lotus" and run_depth>=3) else 0
	lotus_heal_siphon_end=0
	if run.has("auto_policy") and run.auto_policy is Dictionary:
		auto_policy=(run.auto_policy as Dictionary).duplicate(true)
	glutton_kills=0
	timid_used=false
	guardian_used=false
	guardian_spent_slots.clear()
	pyro_triggers_wave=0
	custom_link_triggers=0
	if run.has("links") and run.links is Dictionary:
		custom_links=(run.links as Dictionary).duplicate(true)
	hp=mini(max_hp,int(run.hp))
	if not fight_stats.is_empty():
		fight_stats["min_hp"]=hp
	pressure=int(run.charge)
	WardLayers.clear(ward_ledger)
	apply_mutations(run.get("mutations",[]))
	if float(run.get("ward",0.0))>0.0 and not has_mutation("mut_pact_glass"):
		add_ward(float(run.ward),"carry",0,0.0,false)
	creatures=_spawn_formation(run)
	wave_idx=1
	pending_waves.clear()
	pending_wave_specs.clear()
	var snap_key=("F_B" if str(run.get("path",""))=="B" else "F_C") if room=="F" else room
	var fm:Dictionary=run.get("formations",{})
	var units_map:Dictionary=run.get("encounter_units",{})
	var use_snap=(int(run.get("encounter_version",0))==ENCOUNTER_VERSION and fm.has(snap_key) and not units_map.is_empty())
	var wave1_specs:Array=[]
	if use_snap:
		var rm_waves:Array=fm[snap_key]
		if not rm_waves.is_empty():
			var w1_uids:Array=rm_waves[0]
			var w1_sp:Array=[]
			for uid in w1_uids:
				if units_map.has(uid):
					var sp_d:Dictionary=units_map[uid]
					wave1_specs.append(sp_d)
					w1_sp.append(int(sp_d.get("species",0)))
			if not w1_sp.is_empty():
				creatures=w1_sp
			for wi in range(1,rm_waves.size()):
				var wn_uids:Array=rm_waves[wi]
				var wn_specs:Array=[]
				var wn_sp:Array=[]
				for uid in wn_uids:
					if units_map.has(uid):
						var sd:Dictionary=units_map[uid]
						wn_specs.append(sd)
						wn_sp.append(int(sd.get("species",0)))
				if not wn_specs.is_empty():
					pending_wave_specs.append(wn_specs)
					pending_waves.append(wn_sp)
	elif room=="X":
		pending_waves.append([0,3,2])
	elif zone in ["furnace","spire","chamber","endless"] and room in ["F","G"]:
		pending_waves.append([0,1,2] if room=="F" else [0,1,3,2])
	wave_total=1+pending_waves.size()
	_setup_environment()
	boss_regen_tick=0
	boss_regen_count=0
	boss_cauterize_end=0
	boss_bud_active=false
	boss_bud_shell=0
	boss_cauterize_count=0
	boss_bud_breaks=0
	matron_fuse_state="idle"
	matron_hound_uid=""
	matron_wait_cd=0
	matron_grab_tick=0
	matron_shoulder_jaw=false
	matron_shoulder_broken=false
	matron_shoulder_shell=0
	matron_core_exposed_end=0
	spider_swarms.clear()
	spider_pending_second={}
	spider_swarm_seq=0
	spider_swarm_tutorial_shown=false
	if room=="D":
		if zone=="bell":
			if run.path=="B":
				for s in 6:
					if slot_active(s) and is_mech_slot(s):cd[s]=cd[s]/2
			else:
				poison=0
		else:
			if run.path=="B":add_ward(14.0,"well",0,0.0,false)
			else:poison=4
	if room=="H":side=int(run.side)
	first_repair=300 if high else 400
	next_heal=first_repair
	next_hit=470 if room=="H" else 350
	boss_phase=1
	boss_shock_cd=950 if high else 1100
	boss_shock_wind=0
	targets.clear()
	toughness.clear()
	if not wave1_specs.is_empty():
		for i in wave1_specs.size():
			var u=_make_enemy_from_spec(wave1_specs[i],i)
			targets.append(u)
			toughness.append(u.max_shell)
	else:
		for i in creatures.size():
			var u=_make_enemy(creatures[i],i,false)
			targets.append(u)
			toughness.append(u.max_shell)
		if room=="X" or run_depth>=3 or zone in ["spire","chamber","endless"] or (zone=="furnace" and high):
			var tr_rng=RandomNumberGenerator.new()
			tr_rng.seed=derive_seed(ENCOUNTER_VERSION,run_seed,zone,run_depth,room,run_path,wave_idx,"","traits")
			var max_t=3 if (zone=="endless" or run_depth>=3 or (zone in ["spire","chamber"] and high)) else (2 if (zone in ["spire","chamber"] or room=="X") else 1)
			var per_u=mini(3,1+int(run_depth/2)) if (zone=="endless" or run_depth>=3) else (2 if (zone in ["spire","chamber"] and (high or room in ["G","H"])) or room=="X" else 1)
			assign_enemy_traits(targets,tr_rng,max_t,mini(2,per_u) if zone!="endless" else per_u)
	if room=="C":
		for i in targets.size():
			if creatures[i]==2:
				focus=i
				break
	if has_mutation("mut_pact_greed"):
		for u in targets:
			if int(u.get("species",0)) in [3,4]:
				u.max_shell=roundi(float(u.max_shell)*1.20)
				u.shell=roundi(float(u.shell)*1.20)
	if not run.get("hunt_complete",false):_auto_lock_hunt_uid(str(run.get("hunt_uid","")))
	if zone=="bell" and room=="D" and run.path=="C":
		for i in targets.size():
			mark(i,false,3)
	if run.cool.size()==6:
		for i in 6:
			if not slot_active(i):
				cd[i]=0
				continue
			if not effects.has(i) or effects[i].instinct!="irritable":
				var full_cd:=slot_cd_max(i)
				var c:=clampi(int(run.cool[i]),0,full_cd)
				# 提前击杀不应让下一房的首击等待整轮。只限制攻击主臂，保留已攒好的冷却和骨钟奖励。
				if i==0 and slot_is_active_cast(i) and slot_has_tag(i,"attack"):
					c=mini(c,full_cd/5)
				if zone=="bell" and room=="D" and run.path=="B" and is_mech_slot(i):c=c/2
				cd[i]=c
	_refresh_squad_synergies()
	culture_waves.clear()
	umb_tags={}
	var carrier:Dictionary=run.get("carrier",{})
	carrier_left=int(carrier.get("left",0)) if int(ids[4])==28 else 0
	carrier_umb=str(carrier.get("umb",""))
	incubator_has_embryo=carrier_left>0
	incubator_hatch_blast=bool(run.get("hatch_pending",false)) and int(ids[4])==28
	_open_carrier()

func _open_carrier():
	if int(ids[4])!=28:return
	var amount:=8 if incubator_has_embryo else (20 if branch_is(4,"shell_thick_ward") else 14)
	if branch_is(4,"incubator_twin_blast"):
		amount+=8
		emit_vfx("ward","sacred",4,-1,8,{"code":"incubator_twin_blast"})
	add_ward(amount,"incubator",0,0.0,false)
	note("incubator",4,0,amount,"育婴背囊 · "+("在育" if incubator_has_embryo else "余壳")+"护膜 +%d"%amount)
	if branch_is(4,"incubator_nursery_pulse"):
		for s in 6:
			if slot_is_active_cast(s) and cd[s]>0:
				cd[s]=maxi(0,cd[s]-80)
				if s!=4:emit_vfx("haste_arc","sacred",4,s,8,{"code":"incubator_nursery_pulse"})
		heal_player(float(max_hp)*0.05,"incubator")
		note("branch",4,0,80,"+8 温床供能")
		emit_vfx("ward","sacred",4,-1,8,{"code":"incubator_nursery_pulse"})
	if not incubator_hatch_blast:return
	incubator_hatch_blast=false
	var strength:=(48 if branch_is(4,"hatch_heavy") else 32)+(24 if branch_is(4,"incubator_twin_blast") else 0)
	if branch_is(4,"hatch_haste_torso"):cd[2]=maxi(0,cd[2]-100)
	elif branch_is(4,"hatch_pressure"):pressure=mini(100,pressure+12)
	if branch_is(4,"incubator_nursery_pulse"):
		for s in 6:
			if slot_is_active_cast(s) and cd[s]>0:
				cd[s]=maxi(0,cd[s]-80)
				if s!=4:emit_vfx("haste_arc","sacred",4,s,8,{"code":"incubator_nursery_pulse"})
		heal_player(float(max_hp)*0.05,"incubator")
		emit_vfx("ward","sacred",4,-1,8,{"code":"incubator_nursery_pulse"})
	note("hatch",4,0,strength,"破壳重击 · 全排 %d"%strength)
	if branch_is(4,"incubator_twin_blast"):
		emit_vfx("burst","sacred",4,0,8,{"code":"incubator_twin_blast","all":true})
	else:
		emit_vfx("burst","sacred",4,0,0,{"code":"hatch","all":true})
	for ti in targets.size():
		if active(ti):hit(ti,strength,4,null,0)

func _advance_wave()->bool:
	if pending_waves.is_empty():return false
	# Enemy slots are reused. Keep player resources and live protection only.
	mastery.pending.clear()
	mastery.finale.casts.clear()
	mastery.traits.clear_wave()
	mastery.timed=mastery.timed.filter(func(a):return a.snapshot.weapon=="aegis")
	for idx in range(flights.size()-1,-1,-1):
		var shot=flights[idx]
		if shot.size()>4 and shot[4] is Dictionary and shot[4].has("mastery"):flights.remove_at(idx)
	# 钉在旧目标身上的圣钉不跟随敌方数组下标进入下一波。
	nail_target=-1
	nail_end=0
	culture_waves.append(umb_tags)
	if incubator_has_embryo:
		carrier_left-=45 if has_mutation("mut_pact_incubate") else 30
		if carrier_umb!="" and umb_tags.has(carrier_umb):carrier_left-=5
		if carrier_left<=0:
			incubator_has_embryo=false
			incubator_hatch_blast=true
	umb_tags={}
	# 14 号/10 号规则：换波覆盖 targets 前先归档本波实例与破拆记录
	_archive_wave(targets)
	spider_swarms.clear()
	spider_pending_second={}
	var nxt:Array=pending_waves.pop_front()
	var nxt_specs:Array=pending_wave_specs.pop_front() if not pending_wave_specs.is_empty() else []
	wave_idx+=1
	mut_shell_shatter_used=false
	mut_backrow_delay_roots.clear()
	if has_mutation("mut_field_suture"):
		var s_res:Dictionary=apply_field_suture()
		if float(s_res.overflow_ward)>0.0:
			add_ward(float(s_res.overflow_ward),"mut_field_suture",0,0.0,false,false)
	if has_mutation("mut_molt_reflex"):
		add_molt(1)
	random_pick_uid=""
	random_pick_rng=RandomNumberGenerator.new()
	random_pick_rng.seed=derive_seed(ENCOUNTER_VERSION,run_seed,zone,run_depth,room,run_path,wave_idx,"","target_pick")
	creatures=nxt.duplicate()
	targets.clear()
	toughness.clear()
	if not nxt_specs.is_empty():
		for i in nxt_specs.size():
			var u=_make_enemy_from_spec(nxt_specs[i],i)
			targets.append(u)
			toughness.append(u.max_shell)
	else:
		for i in creatures.size():
			var u=_make_enemy(creatures[i],i,false)
			targets.append(u)
			toughness.append(u.max_shell)
		if room=="X" or run_depth>=3 or zone in ["spire","chamber","endless"] or (zone=="furnace" and high):
			var tr_rng=RandomNumberGenerator.new()
			tr_rng.seed=derive_seed(ENCOUNTER_VERSION,run_seed,zone,run_depth,room,run_path,wave_idx,"","traits")
			var max_t=3 if (zone=="endless" or run_depth>=3 or (zone in ["spire","chamber"] and high)) else (2 if (zone in ["spire","chamber"] or room=="X") else 1)
			var per_u=mini(3,1+int(run_depth/2)) if (zone=="endless" or run_depth>=3) else (2 if (zone in ["spire","chamber"] and (high or room in ["G","H"])) or room=="X" else 1)
			assign_enemy_traits(targets,tr_rng,max_t,mini(2,per_u) if zone!="endless" else per_u)
	focus=0
	_refresh_squad_synergies()
	_open_carrier()
	announce("第 %d / %d 波增援入场！"%[wave_idx,wave_total])
	return true

func over():
	if hp<=0:return true
	for i in targets.size():
		if active(i):return false
	return pending_waves.is_empty()

func lock_target(idx:int):
	if idx<0 or idx>=targets.size() or not active(idx):return
	focus=idx
	manual_focus=true
	var t=targets[idx]
	locked_host_uid=str(t.get("uid",""))
	var limbs:Array=t.get("limbs",[])
	for l in limbs:
		if not bool(l.get("broken",false)):
			locked_origin_uid=str(l.get("origin_uid",""))
			locked_origin_socket=str(l.get("origin_socket",""))
			return
	if not limbs.is_empty():
		locked_origin_uid=str(limbs[0].get("origin_uid",""))
		locked_origin_socket=str(limbs[0].get("origin_socket",""))
	else:
		locked_origin_uid=""
		locked_origin_socket=""

func lock_limb(origin_uid:String, origin_socket:String="")->bool:
	if origin_uid=="":return false
	for i in targets.size():
		if not active(i):continue
		for l in targets[i].get("limbs",[]):
			if str(l.get("origin_uid",""))==origin_uid and (origin_socket=="" or str(l.get("origin_socket",""))==origin_socket):
				locked_origin_uid=origin_uid
				locked_origin_socket=origin_socket
				locked_host_uid=str(targets[i].get("uid",""))
				focus=i
				manual_focus=true
				return true
	return false

func _reset_fight_stats():
	fight_stats={
		"first_windup_tick":-1,
		"first_skill_tick":-1,
		"first_break_tick":-1,
		"first_residual_tick":-1,
		"min_hp":hp,
		"total_hp_lost":0,
		"ward_absorbed":0.0,
		"ward_broken_count":0,
		"heavy_ward_breaks":0,
		"skills_started":0,
		"skills_settled":0,
		"residual_windups":0,
		"residual_hits":0,
		"combo_triggered":0,
		"combo_cancelled":0,
		"synergy_triggered":0,
		"synergy_broken":0,
		"desperation_triggered":0,
		"desperation_hits":0,
		"heal_effective":0.0,
		"heal_overflow":0.0,
		"heal_by_source":{},
	}

func add_ward(amount:float,source:String="",duration_cs:int=0,dr:float=0.0,cap_source:bool=true,feed_ichor:bool=true)->float:
	var added:=super.add_ward(amount,source,duration_cs,dr,cap_source,feed_ichor)
	if review!=null:review.support(source,added,true)
	return added

func _record_incoming_loss(before:int,after:int):
	if review!=null:review.wound(clock,before,after,review.attack)

func _named_damage(label:String,amount:float,multi:bool=false,ward_scale:float=1.0,dot:bool=false)->Dictionary:
	var previous:=review.attack if review!=null else ""
	if review!=null:review.attack=label
	var result:=take_player_damage(amount,multi,ward_scale,dot)
	if review!=null:review.attack=previous
	return result

func _status_damage(amount:float,label:String):
	_named_damage(label,amount,false,1.0,true)

func heal_player(amount:float, source:String="other")->float:
	if run_depth==4 and room=="H" and not room_curve.is_empty():
		amount*=0.75
	return super.heal_player(amount,source)

func _record_heal_stat(source:String, raw_eff:float, gained:float, over_heal:float):
	if review!=null:review.support(source,gained,false)
	if fight_stats.is_empty():return
	fight_stats["heal_effective"]=float(fight_stats.get("heal_effective",0.0))+gained
	fight_stats["heal_overflow"]=float(fight_stats.get("heal_overflow",0.0))+over_heal
	var bs:Dictionary=fight_stats.get("heal_by_source",{})
	var entry:Dictionary=bs.get(source,{"effective":0.0,"overflow":0.0,"raw":0.0,"count":0})
	entry["effective"]=float(entry.get("effective",0.0))+gained
	entry["overflow"]=float(entry.get("overflow",0.0))+over_heal
	entry["raw"]=float(entry.get("raw",0.0))+raw_eff
	entry["count"]=int(entry.get("count",0))+1
	bs[source]=entry
	fight_stats["heal_by_source"]=bs

func _incoming_enemy_hit_in()->int:
	var best:=9999
	for i in targets.size():
		if not active(i):continue
		var w:=int(targets[i].get("windup",0))
		if w>0 and w<best:best=w
	if boss_shock_wind>0 and boss_shock_wind<best:
		best=boss_shock_wind
	return best

func _find_soonest_cast_to_delay(window_cs:int=50)->int:
	var best_idx:=-1
	var best_w:=window_cs+1
	for i in targets.size():
		if not active(i):continue
		var w:=int(targets[i].get("windup",0))
		if w>0 and w<best_w:
			best_w=w
			best_idx=i
	return best_idx

func _delay_enemy_cast(idx:int, delta_cs:int)->bool:
	if not active(idx):return false
	var t:Dictionary=targets[idx]
	if int(t.get("windup",0))<=0:return false
	# 首领抗控：同一读条累计硬停/直接延迟上限 1.2s（120 cs）
	var is_boss:bool=(room=="H" and idx==0)
	if is_boss:
		var used:=int(t.get("cc_delay_used",0))
		if used>=120:return false
		var actual:=mini(delta_cs,120-used)
		t["cc_delay_used"]=used+actual
		t["windup"]=int(t.windup)+actual
		return actual>0
	t["windup"]=int(t.windup)+delta_cs
	return true

func take_player_damage(raw_dmg:float, multi_hit:bool=false, ward_mult:float=1.0, is_dot:bool=false, cast_id:int=-1)->Dictionary:
	var res:Dictionary=super.take_player_damage(raw_dmg,multi_hit,ward_mult,is_dot,cast_id)
	if not fight_stats.is_empty():
		fight_stats["total_hp_lost"]=int(fight_stats.get("total_hp_lost",0))+int(res.get("hp_loss",0))
		fight_stats["ward_absorbed"]=float(fight_stats.get("ward_absorbed",0.0))+float(res.get("absorbed",0.0))
		if bool(res.get("ward_broken",false)):
			fight_stats["ward_broken_count"]=int(fight_stats.get("ward_broken_count",0))+1
		fight_stats["min_hp"]=mini(int(fight_stats.get("min_hp",hp)),hp)
	return res

func _limb_intact(u:Dictionary)->bool:
	var limbs:Array=u.get("limbs",[])
	if limbs.is_empty():return int(u.get("shell",0))>0
	for l in limbs:
		if not bool(l.get("broken",false)):return true
	return false

func _socket_intact(u:Dictionary, socket_id:String)->bool:
	for l in u.get("limbs",[]):
		if str(l.get("socket_id",""))==socket_id and not bool(l.get("broken",false)):
			return true
	return false

func _active_limb_index(u:Dictionary)->int:
	var limbs:Array=u.get("limbs",[])
	var want:=str(u.get("active_socket",""))
	if want!="":
		for li in limbs.size():
			if str(limbs[li].get("socket_id",""))==want and not bool(limbs[li].get("broken",false)):
				return li
	for li in limbs.size():
		if not bool(limbs[li].get("broken",false)):
			return li
	return -1

func equip_sentinel_dual_parts_unit(u:Dictionary)->bool:
	if _socket_intact(u,"shoulder_socket"):
		return false
	var limbs:Array=u.get("limbs",[])
	if limbs.is_empty():
		return false
	if not (limbs[0] as Dictionary).has("shell"):
		limbs[0]["shell"]=int(u.get("shell",50))
		limbs[0]["max_shell"]=int(u.get("max_shell",50))
	var j_sh:=maxi(16,roundi(float(u.get("max_shell",50))*0.85))
	limbs.append({
		"origin_uid":str(u.get("uid","")),
		"origin_socket":"shoulder_socket",
		"socket_id":"shoulder_socket",
		"limb_part":"shoulder_jaw",
		"drop_part":1,
		"species":0,
		"host_species":int(u.get("species",1)),
		"is_boss":false,
		"is_summon":false,
		"faction_variant":str(u.get("faction_variant","wild")),
		"grafted":true,
		"reward_eligible":true,
		"broken":false,
		"broken_tick":-1,
		"wave":int(u.get("wave",wave_idx)),
		"seat":int(u.get("seat",0)),
		"shell":j_sh,
		"max_shell":j_sh,
	})
	u["limbs"]=limbs
	if int(u.get("sk2_cd",0))<=0:
		u["sk2_cd"]=240
	return true

func equip_sentinel_dual_parts(i:int)->bool:
	if not active(i):return false
	var ok:=equip_sentinel_dual_parts_unit(targets[i])
	if ok:_refresh_squad_synergies()
	return ok

func select_enemy_socket(i:int, socket_id:String)->bool:
	if not active(i):return false
	var u:Dictionary=targets[i]
	var limbs:Array=u.get("limbs",[])
	if limbs.size()<=1:return false
	var dst_li:=-1
	for li in limbs.size():
		if str(limbs[li].get("socket_id",""))==socket_id and not bool(limbs[li].get("broken",false)):
			dst_li=li
			break
	if dst_li<0:return false
	var cur_li:=_active_limb_index(u)
	if cur_li>=0 and cur_li!=dst_li:
		limbs[cur_li]["shell"]=int(u.get("shell",0))
		limbs[cur_li]["max_shell"]=int(u.get("max_shell",limbs[cur_li].get("max_shell",60)))
	u["active_socket"]=socket_id
	u["shell"]=int(limbs[dst_li].get("shell",u.get("shell",50)))
	u["max_shell"]=int(limbs[dst_li].get("max_shell",u.get("max_shell",50)))
	u["limbs"]=limbs
	return true

func _unit_has_intact_limb_part(u:Dictionary, lp:String)->bool:
	for l in u.get("limbs",[]):
		if str(l.get("limb_part",""))==lp and not bool(l.get("broken",false)):
			return true
	return false

func _is_guard_unit(u:Dictionary)->bool:
	if int(u.get("row",0))!=0 or not _limb_intact(u):return false
	var sp:=int(u.get("species",0))
	return (zone=="reef" and sp==1) or (zone=="bell" and sp==0)

func _is_covered_toad(u:Dictionary)->bool:
	if int(u.get("row",0))!=1 or not _limb_intact(u):return false
	return (zone=="reef" and int(u.get("species",0))==2) or _unit_has_intact_limb_part(u,"gland_venom")

func _compute_synergy_map()->Dictionary:
	var out:Dictionary={}
	var has_guard:=false
	var has_toad:=false
	var has_hound:=false
	var has_sentinel:=false
	var has_spider:=false
	for i in targets.size():
		if not active(i):continue
		var u:Dictionary=targets[i]
		if not _limb_intact(u):continue
		var sp:=int(u.get("species",0))
		if _is_guard_unit(u):has_guard=true
		if _is_covered_toad(u):has_toad=true
		if zone=="furnace" and not bool(u.get("summon",false)):
			if sp==0:has_hound=true
			elif sp==1:has_sentinel=true
			elif sp==2:has_spider=true
	if has_guard and has_toad:out["guard_toad"]=true
	if has_hound and has_sentinel:out["hound_sentinel_bleed"]=true
	if has_spider and has_hound:out["spider_hound_charge"]=true
	return out

func _refresh_squad_synergies():
	active_synergies=_compute_synergy_map()

func _check_synergy_breaks():
	var nxt:=_compute_synergy_map()
	var prev_keys:=active_synergies.keys()
	for k in prev_keys:
		var ks:=str(k)
		if not nxt.has(ks):
			active_synergies.erase(ks)
			if not fight_stats.is_empty():
				fight_stats["synergy_broken"]=int(fight_stats.get("synergy_broken",0))+1
			if ks=="guard_toad":
				note("synergy_broken",-1,0,0,"联动解除 · 盾卫掩护毒蟾瓦解")
			elif ks=="hound_sentinel_bleed":
				for u in targets:
					u["bleed_chase_armed"]=false
				note("synergy_broken",-1,0,0,"联动解除 · 猎犬哨兵追击瓦解")
			elif ks=="spider_hound_charge":
				note("synergy_broken",-1,0,0,"联动解除 · 虫群猎犬协同瓦解")
	for nk in nxt.keys():
		active_synergies[str(nk)]=true

func _limb_category(u:Dictionary)->String:
	var sp=int(u.get("species",0))
	if zone=="reef":
		return "defense" if sp==1 else ("support" if sp==3 else "attack")
	if zone=="bell":
		return "defense" if sp==0 else ("support" if sp==3 else "attack")
	if sp==3:return "support"
	return "attack"

func select_boss_side(new_side:int)->bool:
	if boss_native_locked:return false
	if room!="H" or new_side not in [4,5]:return false
	side=new_side
	if not targets.is_empty() and active(0):
		var u:Dictionary=targets[0]
		var sock_id=socket_for(zone,side)
		var ptbl=part_table_for(zone)
		var dp=int(ptbl[clampi(side,0,ptbl.size()-1)])
		var limbs:Array=u.get("limbs",[])
		if not limbs.is_empty() and not bool(limbs[0].get("broken",false)):
			var l:Dictionary=limbs[0]
			l["species"]=side
			l["origin_socket"]=sock_id
			l["socket_id"]=sock_id
			l["limb_part"]="%s:%d"%[zone,side]
			l["drop_part"]=dp
			u["limbs"]=limbs
	return true

func _smart_pick_from(cands:Array)->int:
	if cands.is_empty():return -1
	var best_idx=int(cands[0])
	var best_score=-1e9
	for idx in cands:
		var t:Dictionary=targets[idx]
		var score=0.0
		var w=int(t.get("windup",0))
		if w>0:
			score+=1000.0 if bool(t.get("windup_heavy",false)) else 400.0
			score+=maxf(0.0,300.0-float(w))
		if int(t.get("species",0))==3 and _limb_intact(t):score+=220.0
		if int(t.get("row",0))==0 and _limb_intact(t):score+=80.0
		score-=float(idx)*0.1
		if score>best_score:
			best_score=score
			best_idx=idx
	return best_idx

func pick_auto_target()->int:
	var alive_all:Array=[]
	var breakable:Array=[]
	for i in targets.size():
		if not active(i):continue
		alive_all.append(i)
		var u:Dictionary=targets[i]
		var is_b=(room=="H" and i==0)
		if is_b and boss_native_locked:continue
		if _limb_intact(u) and int(u.get("shell",0))>0:
			breakable.append(i)
	if alive_all.is_empty():return 0
	if breakable.is_empty():
		var best_b=_smart_pick_from(alive_all)
		return best_b if best_b>=0 else int(alive_all[0])
	if break_pref=="random":
		if random_pick_uid!="":
			for idx in breakable:
				if str(targets[idx].get("uid",""))==random_pick_uid:
					return idx
		if random_pick_rng==null:
			random_pick_rng=RandomNumberGenerator.new()
			random_pick_rng.seed=derive_seed(ENCOUNTER_VERSION,run_seed,zone,run_depth,room,run_path,wave_idx,"","target_pick")
		var chosen=int(breakable[random_pick_rng.randi_range(0,breakable.size()-1)])
		random_pick_uid=str(targets[chosen].get("uid",""))
		return chosen
	var filtered:Array=[]
	match break_pref:
		"attack":
			for idx in breakable:
				if _limb_category(targets[idx])=="attack":filtered.append(idx)
		"defense":
			for idx in breakable:
				if _limb_category(targets[idx])=="defense":filtered.append(idx)
		"uncollected":
			for idx in breakable:
				var sp=int(targets[idx].get("species",0))
				var gkey=("b" if zone=="bell" else "")+str(sp)
				if not collected_genes.has(gkey):filtered.append(idx)
		"hunt":
			if hunt_part>=0:
				for idx in breakable:
					for l in targets[idx].get("limbs",[]):
						if not bool(l.get("broken",false)) and int(l.get("drop_part",-1))==hunt_part:
							filtered.append(idx)
							break
	var pool:Array=filtered if not filtered.is_empty() else breakable
	return _smart_pick_from(pool)

func victim():
	# 1. 手动锁定部件优先（随宿主移动/转移）
	if manual_focus and locked_origin_uid!="":
		for i in targets.size():
			if not active(i):continue
			for l in targets[i].get("limbs",[]):
				if str(l.get("origin_uid",""))==locked_origin_uid and (locked_origin_socket=="" or str(l.get("origin_socket",""))==locked_origin_socket) and not bool(l.get("broken",false)):
					focus=i
					return i
		if locked_host_uid!="":
			for i in targets.size():
				if not active(i):continue
				if str(targets[i].get("uid",""))==locked_host_uid:
					for l in targets[i].get("limbs",[]):
						if not bool(l.get("broken",false)):
							locked_origin_uid=str(l.get("origin_uid",""))
							locked_origin_socket=str(l.get("origin_socket",""))
							focus=i
							return i
					focus=i
					return i
		locked_origin_uid=""
		locked_origin_socket=""
		locked_host_uid=""
		manual_focus=false
	if manual_focus and active(focus):return focus
	if not manual_focus:
		if auto_hunt_uid!="" and break_pref in ["smart","hunt"]:
			for hi in targets.size():
				if str(targets[hi].get("uid",""))==auto_hunt_uid and active(hi) and _limb_intact(targets[hi]):
					focus=hi
					return hi
			auto_hunt_uid=""
		var auto_idx=pick_auto_target()
		if active(auto_idx):
			focus=auto_idx
			return auto_idx
	if active(focus):return focus
	# 3. 优先选择下一个高危威胁（首领 > 精英 > 蓄力中 > 首个存活）
	var best_i=-1
	var best_score=-1
	for i in targets.size():
		if not active(i):continue
		var t=targets[i]
		var tr=warning_tier(i)
		var sc=(30 if tr=="boss" else (20 if tr=="elite" else 10))+(5 if int(t.get("windup",0))>0 else 0)
		if sc>best_score:
			best_score=sc
			best_i=i
	if best_i>=0:
		focus=best_i
		return best_i
	return 0

func part_at(i):
	return side if room=="H" and i==0 else creatures[i]

func announce(s):
	messages.push_front(s)
	if messages.size()>3:messages.pop_back()
	note("graft",0,0,0,s)

func _has_front_guard()->bool:
	for i in targets.size():
		if active(i) and int(targets[i].get("row",0))==0 and _limb_intact(targets[i]) and creatures[i] in [0,1]:
			if (zone=="reef" and creatures[i]==1) or (zone=="bell" and creatures[i]==0):
				return true
	return false

func warning_tier(i:int)->String:
	if i<0 or i>=targets.size():return "normal"
	var t=targets[i]
	if bool(t.get("summon",false)):return "normal"
	var sp=int(t.get("species",0))
	if room=="H" and sp==4:return "boss"
	if sp==3:return "elite"
	return "normal"

func is_heavy_skill(kind:String)->bool:
	return kind!="" and kind not in LIGHT_SUPPORT_SKILLS

func _tier_rank(tier:String)->int:
	return 3 if tier=="boss" else (2 if tier=="elite" else 1)

func _collect_heavy_hit_ticks(exclude_idx:int=-1, exclude_combo:String="")->Array:
	var ticks=[]
	for j in targets.size():
		if j==exclude_idx or not active(j):continue
		var tj=targets[j]
		var w=int(tj.get("windup",0))
		if w<=0:continue
		if not is_heavy_skill(str(tj.get("windup_kind",""))):continue
		var cg=str(tj.get("combo_group",""))
		if exclude_combo!="" and cg==exclude_combo:continue
		ticks.append(int(tj.get("windup_hit_at",clock+w)))
	if boss_shock_wind>0:
		ticks.append(boss_shock_hit_at if boss_shock_hit_at>0 else clock+boss_shock_wind)
	ticks.sort()
	return ticks

func _schedule_windup_dur(base_dur:int, tier:String, kind:String, idx:int=-1, combo_group:String="")->int:
	if not is_heavy_skill(kind):return base_dur
	var existing=_collect_heavy_hit_ticks(idx,combo_group)
	if existing.is_empty():return base_dur
	var hit_at=clock+base_dur
	if tier=="boss":
		# 14 号规则：优先保留首领节拍；不加速已显示倒计时，仅将非首领冲突新招往后推
		return base_dur
	# 若与任意独立高伤招式命中时刻过于接近（<0.30s），延后到相隔 0.40s（0.3–0.5s 区间）
	var changed=true
	var guard=0
	while changed and guard<12:
		changed=false
		guard+=1
		for h in existing:
			if absi(hit_at-int(h))<HIGH_WINDUP_GAP_MIN:
				hit_at=int(h)+HIGH_WINDUP_GAP
				changed=true
	return maxi(base_dur,hit_at-clock)

func has_boss_windup()->bool:
	if boss_shock_wind>0:return true
	for i in targets.size():
		if active(i) and int(targets[i].get("windup",0))>0 and warning_tier(i)=="boss":
			return true
	return false

func has_elite_windup()->bool:
	for i in targets.size():
		if active(i) and int(targets[i].get("windup",0))>0 and warning_tier(i)=="elite":
			return true
	return false

func active_warnings()->Array:
	var has_b=has_boss_windup()
	var has_e=has_elite_windup()
	var out=[]
	for i in targets.size():
		if not active(i):continue
		var t=targets[i]
		var w=int(t.get("windup",0))
		if w<=0:continue
		var tr=warning_tier(i)
		var suppressed=(tr=="normal" and (has_b or has_e)) or (tr=="elite" and has_b)
		out.append({
			"idx":i,
			"uid":str(t.get("uid","")),
			"tier":tr,
			"label":str(t.get("windup_label","")),
			"kind":str(t.get("windup_kind","")),
			"remaining":w,
			"duration":maxi(1,int(t.get("windup_max",w))),
			"hit_at":int(t.get("windup_hit_at",clock+w)),
			"heavy":bool(t.get("windup_heavy",is_heavy_skill(str(t.get("windup_kind",""))))),
			"suppressed":suppressed,
			"dim_fx":tr=="normal" and (has_b or has_e),
			"compact":tr=="elite" and has_b,
			"combo_group":str(t.get("combo_group","")),
			"combo_cancel_uid":str(t.get("combo_cancel_uid","")),
		})
	if boss_shock_wind>0:
		var b_spec:=boss_shock_spec()
		out.append({
			"idx":0,
			"uid":str(targets[0].get("uid","")) if not targets.is_empty() else "",
			"tier":"boss",
			"label":str(b_spec.windup_label),
			"kind":"boss_shock",
			"shock_id":str(b_spec.id),
			"remaining":boss_shock_wind,
			"duration":maxi(1,boss_shock_max),
			"hit_at":boss_shock_hit_at if boss_shock_hit_at>0 else clock+boss_shock_wind,
			"heavy":true,
			"suppressed":false,
			"dim_fx":false,
			"compact":false,
			"combo_group":"",
			"combo_cancel_uid":"",
		})
	out.sort_custom(func(a:Dictionary, b:Dictionary)->bool:
		var ra=_tier_rank(str(a.tier))
		var rb=_tier_rank(str(b.tier))
		if ra!=rb:return ra>rb
		return int(a.remaining)<int(b.remaining)
	)
	return out

func start_coordinated_combo(leader_idx:int, member_indices:Array, dur:int, label:String, cancel_uid:String="", cancel_parts:Array=[])->String:
	if not active(leader_idx):return ""
	var cid="combo_%d_%d"%[clock,leader_idx]
	var members=[]
	for mi in member_indices:
		if active(mi):members.append(mi)
	if members.is_empty():return ""
	var target_cancel=cancel_uid if cancel_uid!="" else str(targets[leader_idx].get("uid",""))
	var cparts:Array=[]
	if not cancel_parts.is_empty():
		cparts=cancel_parts.duplicate()
	else:
		for mi in members:
			var ml:Array=targets[mi].get("limbs",[])
			if not ml.is_empty():
				cparts.append("%s|%s"%[str(ml[0].get("origin_uid","")),str(ml[0].get("origin_socket",""))])
	var sched=_schedule_windup_dur(dur,warning_tier(leader_idx),"coordinated_combo",leader_idx,cid)
	for mi in members:
		var t=targets[mi]
		t.windup=sched
		t.windup_max=sched
		t.windup_kind="coordinated_combo" if mi==leader_idx else "combo_member"
		t.windup_label=label
		t.windup_hit_at=clock+sched
		t.windup_tier=warning_tier(mi)
		t.windup_heavy=(mi==leader_idx)
		t.combo_group=cid
		t.combo_cancel_uid=target_cancel
		t.combo_cancel_parts=cparts
	combo_links.append({"group":cid,"leader":leader_idx,"members":members,"cancel_uid":target_cancel,"cancel_parts":cparts,"label":label})
	combo_used=true
	if int(fight_stats.get("first_windup_tick",-1))<0:fight_stats["first_windup_tick"]=clock
	fight_stats["combo_triggered"]=int(fight_stats.get("combo_triggered",0))+1
	note("windup",-1,leader_idx,sched,label)
	return cid

func _cancel_combo(group_id:String):
	if group_id=="":return
	for j in targets.size():
		if str(targets[j].get("combo_group",""))==group_id:
			targets[j].windup=0
			targets[j].windup_max=0
			targets[j].windup_kind=""
			targets[j].windup_label=""
			targets[j].windup_hit_at=0
			targets[j].combo_group=""
			targets[j].combo_cancel_uid=""
			targets[j].combo_cancel_parts=[]
	var prev_n=combo_links.size()
	combo_links=combo_links.filter(func(x): return str(x.get("group",""))!=group_id)
	if combo_links.size()<prev_n:
		fight_stats["combo_cancelled"]=int(fight_stats.get("combo_cancelled",0))+1

func _active_windups()->int:
	var n=0
	for i in targets.size():
		if active(i) and int(targets[i].get("windup",0))>0:n+=1
	return n

func _summon_ally(species:int, label:String):
	if targets.size()>=MAX_ENTITIES:return
	var idx=targets.size()
	creatures.append(species)
	var u=_make_enemy(species,idx,true)
	targets.append(u)
	toughness.append(u.max_shell)
	announce(label)

func apply_windup_delay(i:int, ticks:int)->int:
	if not active(i) or ticks<=0 or int(targets[i].get("windup",0))<=0:return 0
	var cap:int=60 if (room=="H" and i==0) else 120
	var used:int=int(targets[i].get("windup_delay_used",0))
	var add:int=mini(ticks,maxi(0,cap-used))
	if add<=0:return 0
	targets[i].windup=int(targets[i].windup)+add
	targets[i].windup_max=maxi(int(targets[i].get("windup_max",0)),int(targets[i].windup))
	targets[i].windup_hit_at=int(targets[i].get("windup_hit_at",clock+int(targets[i].windup)))+add
	targets[i].windup_delay_used=used+add
	return add

func _trigger_stasis_snap():
	grant_overclock(1.25,250,"神经折跃 · 全槽超频 1.25×")
	for j in targets.size():
		if active(j) and int(targets[j].get("windup",0))>0:
			apply_windup_delay(j,60)

func _interrupt_enemy(i:int, from_spasm:bool=false):
	if not active(i):return
	var t=targets[i]
	var interrupted_telegraph:bool=false
	var cg=str(t.get("combo_group",""))
	var c_uid=str(t.get("combo_cancel_uid",""))
	var c_parts:Array=t.get("combo_cancel_parts",[])
	var part_match=false
	if not c_parts.is_empty():
		for l in t.get("limbs",[]):
			var lk="%s|%s"%[str(l.get("origin_uid","")),str(l.get("origin_socket",""))]
			if lk in c_parts:
				part_match=true
				break
	if cg!="" and (part_match or c_uid=="" or c_uid==str(t.get("uid",""))):
		_cancel_combo(cg)
		interrupted_telegraph=true
		note("interrupt",-1,i,0,species_name(creatures[i])+" · 合击打断")
	elif int(t.get("windup",0))>0:
		t.windup=0
		t.windup_max=0
		t.windup_kind=""
		t.windup_label=""
		t.windup_hit_at=0
		t.combo_group=""
		t.combo_cancel_uid=""
		interrupted_telegraph=true
		note("interrupt",-1,i,0,species_name(creatures[i])+" · 蓄力打断")
	if room=="H" and i==0 and boss_shock_wind>0:
		if not interrupted_telegraph:combat_moment.emit("interrupt",i,-1)
		boss_shock_wind=0
		boss_shock_hit_at=0
		boss_shock_cd=1100
		interrupted_telegraph=true
		announce(str(boss_shock_spec().interrupt_label))
	# 14 号 §3：抓取中破韧打断圣母 -> 猎犬落回原位，本战不重试抓取
	if zone=="furnace" and room=="H" and i==0 and matron_fuse_state=="grabbing":
		if not interrupted_telegraph:combat_moment.emit("interrupt",i,-1)
		matron_fuse_state="cancelled"
		matron_grab_tick=0
		announce("破韧打断抓取 · 沸血猎犬落回原位，本战不再重试！")
	# 蛛皇母机：破拆/打断取消未离囊的第二拨，已离囊的第一拨继续奔跑
	if bool(spider_pending_second.get("active",false)) and str(spider_pending_second.get("host_uid",""))==str(t.get("uid","")):
		spider_pending_second={}
		note("interrupt",-1,i,0,"截断第二拨幼虫")
	if not from_spasm and interrupted_telegraph and has_mutation("mut_stasis_snap"):
		_trigger_stasis_snap()

func _on_stasis_spasm(i:int):
	if not active(i):return
	var t=targets[i]
	t.atk_cd=int(t.get("atk_cd",0))+120
	t.sk_cd=int(t.get("sk_cd",0))+120
	_interrupt_enemy(i,true)
	if has_mutation("mut_stasis_snap"):
		_trigger_stasis_snap()
	if t.shell>0:
		t.shell=maxi(0,t.shell-18)

func _interrupt_branch(i:int)->bool:
	if not active(i) or int(targets[i].get("windup",0))<=0:return false
	if room=="H" and i==0:return _delay_enemy_cast(i,120)
	_interrupt_enemy(i)
	return int(targets[i].windup)==0

func hit(i,damage,src,ctx=null,force=0,bypass:bool=false,shield_pierce:float=0.0):
	if not active(i):return
	var foe=targets[i]
	var before=foe.shell
	var stage_before=int(foe.get("shell_stage",1))
	if mastery.resolving.is_empty() and i==victim() and src>=0:force+=ceili(damage*.23)
	# 首领左盾/胸甲未破减伤与拆后易伤
	if room=="H" and i==0:
		if boss_variant=="iron_lung" and clock<butcher_overheat_end:
			damage*=1.25
			force=ceili(float(force)*1.35)
		elif boss_variant=="thousand_eye":
			if eye_core_exposed:damage*=1.20
			elif eye_mirror_charges>0 and src>=0 and damage>=18.0 and clock>=eye_mirror_cd:
				eye_mirror_charges-=1
				eye_mirror_cd=clock+50
				_named_damage("千瞳折镜畸体 · 折镜反伤",8.0,false,1.0,false)
				apply_player_status("fragile",1,300)
				note("mirror_reflect",-1,0,eye_mirror_charges,"折镜反伤（余 %d 层）"%eye_mirror_charges)
		elif boss_variant=="":
			if zone=="reef" and 5 in torn:damage*=1.15
			elif side==5 and foe.shell>0:damage*=.85
			if zone=="bell" and 5 in torn:damage*=1.25
	# 前排盾卫掩护后排（非贯穿/跳跃单体攻击减伤 30%，盾卫掩护毒蟾联动提升至 45%）
	if int(foe.get("row",0))==1 and foe.drag<=clock and _has_front_guard() and src not in [0,2,5]:
		if active_synergies.has("guard_toad") and _is_covered_toad(foe):
			damage*=(0.70 if has_mutation("mut_backrow_pierce") else 0.55)
		else:
			damage*=(0.85 if has_mutation("mut_backrow_pierce") else 0.70)
	# 敌方特性：残甲蜕皮（首次破壳后获得 1 次 70% 减伤）
	if int(foe.get("enemy_molt",0))>0 and src>=0:
		foe.enemy_molt=0
		damage*=0.30
		note("enemy_molt",-1,i,0,"残甲蜕皮减伤 70%")
	# 敌方特性：棘壳反震（甲壳未破前受直伤反弹，带 0.5s 内置冷却防多段微弹自爆）
	var thorns_t=trait_tier(foe,"tr_thorns_shell")
	if thorns_t>0 and foe.shell>0 and src>=0 and clock>=int(foe.get("thorns_cd",0)):
		foe["thorns_cd"]=clock+50
		_named_damage(species_name(creatures[i])+" · 棘壳反震",float(ENEMY_TRAITS["tr_thorns_shell"][1][thorns_t-1]),false,1.0,false)
	super.hit(i,damage,src,ctx,force,bypass,shield_pierce)
	var sync_limbs:Array=foe.get("limbs",[])
	if not (room=="H" and i==0) and sync_limbs.size()>1:
		var ali:=_active_limb_index(foe)
		if ali>=0:
			sync_limbs[ali]["shell"]=int(foe.get("shell",0))
			foe["limbs"]=sync_limbs
	if active(i) and has_mutation("mut_backrow_pierce") and src>=0 and int(foe.get("row",0))==1 and int(foe.get("windup",0))>0:
		var dkey:String="%d:%d"%[int(ctx.id) if ctx!=null else (clock*10+src),i]
		if not mut_backrow_delay_roots.has(dkey):
			mut_backrow_delay_roots[dkey]=true
			apply_windup_delay(i,30)
	# 14 号结算规则 2：同一击同时打空部位耐久和本体生命时，先登记有效拆件，再清理尸体
	if before>0 and foe.shell==0:
		# 先读取破拆时的剩余蓄力。手动延后接驳不升档，击杀后失效的读条不算打断。
		var perfect:bool=foe.windup>0 and foe.windup<=50
		if room=="H" and i==0:
			perfect=perfect or (boss_shock_wind>0 and boss_shock_wind<=50) or (matron_fuse_state=="grabbing" and matron_grab_tick>0 and matron_grab_tick<=50)
		perfect=perfect and active(i)
		_interrupt_enemy(i)
		if next_tide>=0:tide_break_armed=true
		# 敌方特性：残甲蜕皮与肉芽再生
		if trait_tier(foe,"tr_carapace_molt")>0 and stage_before==1:
			foe.enemy_molt=1
		var reg_t=trait_tier(foe,"tr_limb_regen")
		if reg_t>0 and room!="H":
			foe.trait_regen_cd=int(ENEMY_TRAITS["tr_limb_regen"][1][reg_t-1])
		# 替换臂耗尽只触发自断，不再登记原生战利品。后续仍需处理夺臂和倒灌。
		if stage_before==1 and zone=="chamber" and room=="H" and i==0 and boss_native_locked:
			if boss_phase==1 and boss_swap_count==1 and active(0):
				torn.append(4)
				note("creator_shed",-1,0,4)
		elif stage_before==1:
			var is_boss_unit=(room=="H" and i==0)
			var part=part_at(i)
			# doc15 §1.3：首领原生部位整场最多拆取 1 件，跨阶段/韧性重蓄不重置
			if is_boss_unit and boss_native_locked:
				_finish_enemy_death(i,foe)
				note("boss_locked",-1,i,part,"已锁定 · 本场已夺取另一部位")
				return
			var u_limbs:Array=foe.get("limbs",[])
			var multi_limb:bool=(not is_boss_unit and u_limbs.size()>1)
			var newly_broken=false
			var broken_part_val:int=part
			var broken_limb_part:String=""
			if multi_limb:
				var ali:=_active_limb_index(foe)
				if ali>=0:
					var l:Dictionary=u_limbs[ali]
					var bkey="%s|%s"%[str(l.get("origin_uid","")),str(l.get("origin_socket",""))]
					if not broken_limbs.has(bkey):
						l["broken"]=true
						l["broken_tick"]=clock
						l["shell"]=0
						broken_limbs[bkey]=l.duplicate(true)
						newly_broken=true
						broken_part_val=int(l.get("species",part))
						broken_limb_part=str(l.get("limb_part",""))
						u_limbs[ali]=l
						foe["limbs"]=u_limbs
			else:
				for li in u_limbs.size():
					var l:Dictionary=u_limbs[li]
					var bkey="%s|%s"%[str(l.get("origin_uid","")),str(l.get("origin_socket",""))]
					if is_boss_unit and boss_native_locked:break
					if not broken_limbs.has(bkey):
						l["broken"]=true
						l["broken_tick"]=clock
						broken_limbs[bkey]=l.duplicate(true)
						newly_broken=true
						broken_limb_part=str(l.get("limb_part",""))
						if is_boss_unit:
							boss_native_broken_key=bkey
							boss_native_broken_part=part
							boss_native_locked=true
							break
			if not newly_broken:
				_finish_enemy_death(i,foe)
				return
			if multi_limb:
				var next_li:=_active_limb_index(foe)
				if next_li>=0:
					foe["active_socket"]=str(u_limbs[next_li].get("socket_id",""))
					foe["shell"]=int(u_limbs[next_li].get("shell",foe.get("max_shell",50)))
					foe["max_shell"]=int(u_limbs[next_li].get("max_shell",foe.get("max_shell",50)))
					foe["shell_stage"]=1
			part=broken_part_val
			if int(fight_stats.get("first_break_tick",-1))<0:
				fight_stats["first_break_tick"]=clock
			if part not in torn:
				torn.append(part)
			if is_boss_unit and boss_variant!="" and part==5:
				if boss_variant=="iron_lung":
					butcher_heat=0
					butcher_overheat_end=clock+350
					announce("拆毁生物肺炉！强行降温并暴露 3.5s 破甲窗口！")
				elif boss_variant=="thousand_eye":
					eye_mirror_charges=0
					eye_core_exposed=true
					announce("粉碎裂镜千瞳核！折镜失效 · 眼核暴露（易伤 +20%）！")
				elif boss_variant=="janus_split":
					janus_split_active=false
					janus_split_cd=0
					announce("切断寄生脊索子体！后排双线追击已终止！")
				elif boss_variant=="black_lotus":
					lotus_karma_stacks=0
					lotus_heal_siphon_end=0
					foe.hp=maxi(1,int(foe.hp)-180)
					dealt+=180
					announce("粉碎黑莲煞骨丹炉！业火反噬 -180！")
			# 飞肢按本次拆件的真实席位派发，torn 只用于奖励去重。
			if review!=null:review.torn[src if src>=0 and src<6 else 6]+=1
			note("limb_break", -1, i, part, broken_limb_part)
			umb_tags["break"]=true
			# 破壳清敌盾
			if float(foe.get("shield",0.0))>0.0:
				foe.shield=0.0
			if part==3 and clock<first_repair:special=true
			# doc15 §3：破拆失衡 1.0s，禁止失衡后补发积压普攻，并排定残躯首招 1.35s
			if not is_boss_unit:
				foe["stagger_cd"]=100
				foe["broken_at_tick"]=clock
				foe["atk_cd"]=maxi(int(foe.get("atk_cd",0)),120)
				foe["sk_cd"]=135
			_check_synergy_breaks()
			var borrow_win=205 if gene_seeds.gland=="seed_ocular_node" else 180
			grafts.append([part,maxi(clock+1,clock+borrow_win),false,i,perfect])
			if has_mutation("mut_pact_reclaim"):
				grafts.append([part,maxi(clock+1,clock+borrow_win),true,i,false])
			var is_normal_or_var=(not is_boss_unit and int(foe.get("species",0))!=3)
			if is_normal_or_var or assisted:
				borrow()
			else:
				announce("拆下"+limb_name(part)+"  ·  按 E 借招")
			# 三/四层首领断肢触发【异化再生芽】读条（至多 2 次）
			if zone in ["furnace","spire"] and room=="H" and i==0 and boss_regen_count<2 and not boss_bud_active and boss_regen_tick==0:
				boss_regen_tick=1
				announce("断口搏动 · 异化再生芽启动（灼烧焦封 / 孢蚀腐坏 / 麻痹抑长）")
	_finish_enemy_death(i,foe)
	if zone=="chamber" and room=="H" and i==0 and grafted_active and force>0 and active(0):
		grafted_shell=maxi(0,grafted_shell-maxi(6,force))
		if grafted_shell==0:
			_reclaim_grafted_arm()
	if zone=="chamber" and room=="H" and i==0 and hijack_active and before>0 and foe.shell==0 and active(0):
		_reverse_surge()
	# 击打三/四层首领已长成的「畸变再生芽」（薄壳高回报，不重复掉装备）
	if zone in ["furnace","spire"] and room=="H" and i==0 and boss_bud_active and force>0 and active(0):
		boss_bud_shell=maxi(0,boss_bud_shell-force)
		if boss_bud_shell==0:
			boss_bud_active=false
			boss_bud_breaks+=1
			announce("斩断畸变再生芽 · 破绽爆伤 160 + 全槽充能！")
			var bud_dmg=mini(foe.hp,160)
			foe.hp=maxi(0,foe.hp-160)
			dealt+=bud_dmg
			pulse.emit("damage",-1,0,160,"")
			for s in 6:
				if slot_active(s):cd[s]=maxi(0,cd[s]-80)
			if boss_regen_count<2 and active(0):
				boss_regen_tick=1

# 重复破拆只跳过奖励。击杀仍须关闭靶场复生，并且同一敌人的死亡特性只结算一次。
func _finish_enemy_death(i:int,foe:Dictionary):
	if foe.hp>0:return
	foe.respawn=99999999
	if bool(foe.get("killed",false)) or bool(foe.get("swallowed",false)):return
	var d_cg=str(foe.get("combo_group",""))
	var d_cu=str(foe.get("combo_cancel_uid",""))
	if d_cg!="" and (d_cu=="" or d_cu==str(foe.get("uid",""))):
		_cancel_combo(d_cg)
	foe.killed=true
	# 敌方特性：亡语孢爆
	var ds_t=trait_tier(foe,"tr_death_spore")
	if ds_t>0:
		_named_damage(species_name(creatures[i])+" · 亡语孢爆",float(ENEMY_TRAITS["tr_death_spore"][1][ds_t-1]),false,1.0,false)
		note("death_spore",-1,i,ds_t,"亡语孢爆！")
	# 敌方特性：同群嗜血
	for oi in targets.size():
		if oi!=i and active(oi):
			var bf_t=trait_tier(targets[oi],"tr_blood_frenzy")
			if bf_t>0:targets[oi].frenzy_mul=minf(1.8,float(targets[oi].get("frenzy_mul",1.0))+float(ENEMY_TRAITS["tr_blood_frenzy"][1][bf_t-1]))
	_check_synergy_breaks()

func mark(i,burn,amount):
	super.mark(i,burn,amount)
	if amount>0:umb_tags["burn" if burn else "bleed"]=true
	# 高层灼烧触发焦封断口（≥6层火）
	if burn and zone in ["furnace","spire"] and room=="H" and i==0 and boss_regen_tick>0 and clock>=boss_cauterize_end:
		if active(0) and int(targets[0].burn)>=6:
			_cauterize_boss_stump()

func _cauterize_boss_stump():
	if boss_regen_tick<=0:return
	boss_regen_tick=maxi(1,boss_regen_tick/2)
	boss_cauterize_end=clock+400
	boss_cauterize_count+=1
	note("cauterize",2,0,boss_regen_tick,"灼烧焦封断口 · 烧毁50%再生并暂停4s！")
	announce("焦封断口 · 再生读条减半并暂停！")

func _is_backfire_weapon()->bool:
	if grafted_slot<0:return false
	if heart=="heart_frenzy":return true
	if effects.has(grafted_slot):
		var fv=str(effects[grafted_slot].get("faction_variant",""))
		var br=str(effects[grafted_slot].get("branch",""))
		if fv=="heretic_lab" or br=="pierce_burn_3":return true
	if ids[grafted_slot]==0 and pressure>=50:return true
	return false

func _start_reverse_graft():
	if grafted_active or grafted_reclaimed or not active(0):return
	grafted_active=true
	grafted_slot=0
	grafted_part=ids[0]
	grafted_shell=55
	grafted_max_shell=55
	grafted_atk_cd=240
	locked_slots[0]=true
	announce("二阶段 · 反向嫁接！造物主强夺主臂「%s」"% (Registry.short_of(grafted_part) if grafted_part>=0 and Registry.has_id(grafted_part) else "素体短钳"))
	note("reverse_graft",-1,0,55,"反向嫁接 · 击破嫁接壳夺回主臂！")

func _reclaim_grafted_arm():
	if not grafted_active:return
	grafted_active=false
	grafted_reclaimed=true
	locked_slots.erase(0)
	cd[0]=0
	mimic_stacks=mini(6,mimic_stacks+2)
	grant_overclock(1.35,300,"夺回主臂 · 超频 1.35× + 拟态×%d"%mimic_stacks)
	if active(0):
		var sh_dmg=mini(targets[0].hp,220)
		targets[0].hp=maxi(0,targets[0].hp-220)
		dealt+=sh_dmg
		pulse.emit("damage",-1,0,220,"")
	announce("拆断嫁接壳 · 夺回主臂！爆伤 220 + 超频")
	note("reclaim",0,0,220,"夺回主臂 · 爆伤 220")

func _reverse_surge():
	if not hijack_active or hijack_reversed:return
	hijack_active=false
	hijack_wind=0
	hijack_reversed=true
	hijack_reversed_count+=1
	for k in ["bleed","blight","burn","fragile"]:
		player_statuses[k]=0
		player_statuses[k+"_end"]=0
	add_ward(25.0,"reverse_surge",400,0.0,false)
	if active(0):
		var sg_dmg=mini(targets[0].hp,320)
		targets[0].hp=maxi(0,targets[0].hp-320)
		dealt+=sg_dmg
		pulse.emit("damage",-1,0,320,"")
	announce("信号倒灌成功！真伤 320 · 净化全部减益")
	note("reverse_surge",2,0,320,"管路倒灌 · 真伤 320")

func has_active_spider_swarm()->bool:
	if bool(spider_pending_second.get("active",false)):return true
	for w in spider_swarms:
		if not bool(w.get("swept",false)) and not bool(w.get("hit",false)):return true
	for j in targets.size():
		if active(j) and int(targets[j].get("windup",0))>0 and str(targets[j].get("windup_kind",""))=="spider_swarm":
			return true
	return false

func _spawn_spider_wave(host_idx:int, host_uid:String, wave_no:int, dmg:float):
	spider_swarm_seq+=1
	spider_swarms.append({
		"id":spider_swarm_seq,
		"host_uid":host_uid,
		"host_idx":host_idx,
		"wave_no":wave_no,
		"released_at":clock,
		"hit_at":clock+180,
		"dmg":dmg,
		"swept":false,
		"swept_at":0,
		"hit":false,
		"hit_done_at":0,
	})
	note("swarm_release",-1,host_idx,wave_no+1,"震囊落虱 · 第 %d 拨离囊"%(wave_no+1))

func clear_spider_swarms(reason:String="放压清群")->int:
	var cleared=0
	for w in spider_swarms:
		if not bool(w.get("swept",false)) and not bool(w.get("hit",false)):
			w["swept"]=true
			w["swept_at"]=clock
			cleared+=1
	if cleared>0:
		note("swarm_clear",-1,0,cleared,"%s · 清除 %d 拨幼虫"%[reason,cleared])
		announce("%s · 清除 %d 拨幼虫！"%[reason,cleared])
	return cleared

func _on_full_row_hit(reason:String):
	clear_spider_swarms(reason)

func _step_spider_swarms():
	if over():
		spider_swarms.clear()
		spider_pending_second={}
		return
	# 1. 第二拨离囊（同帧拆足/宿主死亡优先于离囊）
	if bool(spider_pending_second.get("active",false)):
		var h_uid=str(spider_pending_second.get("host_uid",""))
		var h_idx=-1
		for j in targets.size():
			if str(targets[j].get("uid",""))==h_uid:
				h_idx=j
				break
		if h_idx<0 or not active(h_idx) or int(targets[h_idx].shell)<=0:
			spider_pending_second={}
		elif clock>=int(spider_pending_second.get("release_at",0)):
			var s_dmg=float(spider_pending_second.get("dmg",5.0))
			spider_pending_second={}
			_spawn_spider_wave(h_idx,h_uid,1,s_dmg)
	# 2. 虫群扑击（同帧防御与满压自动放压优先于命中）
	var has_due=false
	for w in spider_swarms:
		if not bool(w.get("swept",false)) and not bool(w.get("hit",false)) and clock>=int(w.get("hit_at",0)):
			has_due=true
			break
	if has_due and pressure>=overload_threshold():
		discharge()
	for w in spider_swarms:
		if bool(w.get("swept",false)) or bool(w.get("hit",false)):continue
		if clock>=int(w.get("hit_at",0)):
			w["hit"]=true
			w["hit_done_at"]=clock
			note("swarm_hit",-1,int(w.get("host_idx",-1)),roundi(float(w.get("dmg",5.0))),"黑甲幼虫扑击")
			_deliver_enemy_attack(float(w.get("dmg",5.0)),false,1.0,false,"蛛皇母机 · 幼虫扑击")
			if active_synergies.has("spider_hound_charge"):
				var w_host:=int(w.get("host_idx",-1))
				for hj in targets.size():
					if active(hj) and creatures[hj]==0 and _limb_intact(targets[hj]) and int(targets[hj].get("windup",0))==0 and int(targets[hj].get("stagger_cd",0))==0:
						targets[hj].sk_cd=mini(int(targets[hj].get("sk_cd",0)),35)
						if not fight_stats.is_empty():
							fight_stats["synergy_triggered"]=int(fight_stats.get("synergy_triggered",0))+1
						note("synergy",w_host,hj,1,"小队联动 · 虫群耗膜触发猎犬蓄力")
						break
			if over():
				spider_swarms.clear()
				spider_pending_second={}
				return
	# 3. 清理已播完退场动画的波次
	for k in range(spider_swarms.size()-1,-1,-1):
		var w:Dictionary=spider_swarms[k]
		if bool(w.get("swept",false)) and clock-int(w.get("swept_at",clock))>=80:
			spider_swarms.remove_at(k)
		elif bool(w.get("hit",false)) and clock-int(w.get("hit_done_at",clock))>=30:
			spider_swarms.remove_at(k)

func discharge()->bool:
	if not super.discharge():return false
	clear_spider_swarms("放压清群")
	if zone=="chamber" and room=="H" and active(0):
		if grafted_active:
			grafted_shell=maxi(0,grafted_shell-28)
			if grafted_shell==0:_reclaim_grafted_arm()
		if hijack_active:
			_reverse_surge()
	return true

func boiler(ctx):
	super.boiler(ctx)
	if has_mutation("mut_ember_spill") and boss_cauterize_end>clock:
		boss_cauterize_end+=150
	if next_pool>=0:
		# 灼烧引爆同步引燃地面沸腾血池！
		pool_ignitions+=1
		note("pool_burn",2,0,24,"引燃沸腾血池 · 全排爆伤 24")
		for j in targets.size():
			if active(j):hit(j,24,-1)
	if zone in ["furnace","spire"] and room=="H" and boss_regen_tick>0:
		_cauterize_boss_stump()

func borrow():
	if grafts.is_empty():return
	var entry=grafts.pop_front()
	var part=entry[0]
	var is_echo:bool=(entry.size()>=3 and bool(entry[2]))
	var origin:int=entry[3] if entry.size()>3 else -1
	if part==4:
		reverse_started=clock
		reverse_from_boss=room=="H" and origin==0
	if not is_echo and origin>=0:
		combat_moment.emit("perfect" if entry.size()>4 and entry[4] else "borrow",origin,part)
	flash_part=part
	flash_tick=clock
	var bm=1.4 if neural_intercept_bonus else 1.0
	neural_intercept_bonus=false
	last_borrow_shape="pierce" if part in [1,4] else ("single" if part==0 else "utility")
	if suture_borrow_end>clock and not suture_borrow_used:
		suture_borrow_used=true
		if branch_is(1,"echo_pressure"):_charge()
		bm*=1.4
		note("pliers",1,0,40,"断肢缝线钳 · 借招副本 +40%")
	if is_echo:
		bm*=1.15
		note("mutation",0,0,part,"疯癫夺肢 · 余震双发借招")
	if has_mutation("mut_graft_surge"):
		bm*=1.45
		add_ward(18.0,"mut_graft_surge",400,0.0,false)
		cd[0]=maxi(0,cd[0]-100)
		note("mutation",0,0,18,"神经过载接驳 · +18护膜 主臂−1.0s")
	if heart=="heart_mimic":
		mimic_stacks=mini(6,mimic_stacks+1)
		grant_overclock(1.30,250,"幼神拟态心 · 借招超频 + 拟态×%d"%mimic_stacks)
	if zone=="chamber" and room=="H" and boss_variant=="":
		if grafted_active:
			grafted_shell=maxi(0,grafted_shell-22)
			if grafted_shell==0:_reclaim_grafted_arm()
		if hijack_active:
			_reverse_surge()
	if room=="H" and boss_variant!="" and part in [4,5]:
		if part==4:
			reversed_at=maxi(clock+80,entry[1])
			announce(str(VARIANT_BOSS_META[boss_variant].limbs[0])+"反夺  ·  "+str(VARIANT_BOSS_META[boss_variant].counter))
		else:
			match boss_variant:
				"abyssal_whale":
					heal_player(18.0*bm,"borrow")
					add_ward(24.0*bm,"borrow_whale_sac",0,0.0,false)
					whale_tide_pressure=maxi(0,whale_tide_pressure-40)
					announce("深海育卵胎囊  ·  回血 + 护膜 + 泄潮压")
				"iron_lung":
					add_ward(26.0*bm,"borrow_butcher_lung",0,0.0,false)
					butcher_heat=0
					butcher_overheat_end=maxi(butcher_overheat_end,clock+350)
					announce("铁笼生物肺炉  ·  护膜 + 强制过热破甲窗口")
				"thousand_eye":
					eye_mirror_charges=0
					eye_core_exposed=true
					for s in 6:
						if slot_active(s):cd[s]=maxi(0,cd[s]-100)
					announce("裂镜千瞳核  ·  碎镜易伤 + 全槽 -1.0s")
				"janus_split":
					janus_split_active=false
					for i in targets.size():
						if active(i):
							apply_status(i,"bleed",3)
							hit(i,roundi(38*bm),-1)
					announce("寄生脊索子体  ·  断脊反撕 + 流血 ×3")
				"rogue_sculptor":
					add_ward(24.0*bm,"borrow_rogue_incubator",0,0.0,false)
					rogue_pressure=0
					for i in targets.size():
						if active(i):hit(i,roundi(42*bm),-1)
					announce("失控培养背囊  ·  护膜 + 全排破壳炮")
				"black_lotus":
					lotus_karma_stacks=0
					lotus_heal_siphon_end=0
					add_ward(26.0*bm,"borrow_lotus_censer",0,0.0,false)
					for i in targets.size():
						if active(i):
							apply_status(i,"burn",3)
							hit(i,roundi(40*bm),-1)
					announce("黑莲煞骨丹炉  ·  护膜 + 全场业火反烧")
		return
	if zone=="chamber":
		match part:
			0:
				add_ward(28.0*bm,"borrow_chamber_wing",0,0.0,false)
				announce("炽光翼刃  ·  护膜 +%d"%roundi(28.0*bm))
			1:
				for i in targets.size():
					if active(i):
						apply_status(i,"fragile",2)
						hit(i,roundi(38*bm),-1)
				announce("黄金枢轮  ·  全场脆化 ×2 + 破甲")
			2:
				mimic_stacks=mini(6,mimic_stacks+1)
				grant_overclock(1.30,260,"拟态反制 · 超频")
				announce("拟态残臂  ·  拟态×%d + 超频"%mimic_stacks)
			3:
				heal_player(18.0*bm,"borrow")
				for s in 6:
					if slot_active(s):cd[s]=maxi(0,cd[s]-120)
				announce("圣骸法印  ·  回血 + 全槽 -1.2s")
			4:
				reversed_at=maxi(clock+80,entry[1])
				announce("自断武装反夺  ·  逆转圣骸")
			5:
				add_ward(34.0*bm,"borrow_chamber_heart",0,0.0,false)
				announce("黄金律心  ·  护膜 +%d"%roundi(34.0*bm))
		return
	if zone=="endless":
		match part:
			0:
				for i in targets.size():
					if active(i):
						apply_status(i,"bleed",2)
						hit(i,roundi(34*bm),-1)
				announce("畸骨锋刃  ·  全场流血 ×2 + 裂斩")
			1:
				add_ward(30.0*bm,"borrow_endless_bastion",0,0.0,false)
				var worst_k:=""
				var worst_v:=0
				for dk in ["burn","bleed","blight","fragile"]:
					var dv:=int(player_statuses.get(dk,0))
					if dv>worst_v:
						worst_v=dv
						worst_k=dk
				if worst_k!="":player_statuses[worst_k]=maxi(0,worst_v-1)
				announce("重铸甲壳  ·  护膜 +%d + 净蚀"%roundi(30.0*bm))
			2:
				heal_player(14.0*bm,"borrow")
				for i in targets.size():
					if active(i):
						apply_status(i,"blight",2)
						hit(i,roundi(22*bm),-1)
				announce("孢血腺囊  ·  回血 + 全场孢蚀 ×2")
			3:
				pressure=mini(100,pressure+22)
				for s in 6:
					if slot_active(s):cd[s]=maxi(0,cd[s]-110)
				announce("契约印记  ·  压力 +22 + 全槽 -1.1s")
			4:
				reversed_at=maxi(clock+80,entry[1])
				announce("拟态巨臂反夺  ·  深渊裂斩逆转")
			5:
				add_ward(28.0*bm,"borrow_endless_core",0,0.0,false)
				pressure=mini(100,pressure+25)
				var soon_s:=-1
				for s in 6:
					if slot_active(s) and cd[s]>0 and (soon_s<0 or cd[s]<cd[soon_s]):soon_s=s
				if soon_s>=0:cd[soon_s]=maxi(0,cd[soon_s]-140)
				announce("深渊核  ·  护膜 +%d + 夺回压力 +25"%roundi(28.0*bm))
		return
	if zone=="spire":
		match part:
			0:
				add_ward(24.0*bm,"borrow_spire_shield",0,0.0,false)
				announce("菌丝盾甲  ·  护膜 +%d"%roundi(24.0*bm))
			1:
				announce("深海电触  ·  全场麻痹 ×2 + 电击")
				for i in targets.size():
					if active(i):
						apply_status(i,"stasis",2)
						hit(i,roundi(32*bm),-1)
			2:
				add_ward(18.0*bm,"borrow_bone_staff",0,0.0,false)
				announce("圣骨法杖  ·  圣膏护膜 + 审判烙印")
				for i in targets.size():
					if active(i):
						apply_status(i,"brand_judge",1,350)
						hit(i,roundi(28*bm),-1)
			3:
				heal_player(16.0*bm,"borrow")
				for s in 6:
					if slot_active(s):cd[s]=maxi(0,cd[s]-110)
				announce("灵视菌囊  ·  回血 + 全槽 -1.1s")
			4:
				reversed_at=maxi(clock+80,entry[1])
				announce("夺取千眼冠  ·  逆转灵视审判")
			5:
				add_ward(30.0*bm,"borrow_spore_lung",0,0.0,false)
				announce("孢子肺  ·  护膜 +%d · 司祭破甲"%roundi(30.0*bm))
		return
	if zone=="furnace":
		match part:
			0:
				add_frenzy(3)
				announce("裂骨兽颚  ·  狂怒 +3 · 撕裂反击")
				for i in targets.size():
					if active(i):hit(i,34,-1)
			1:
				add_ward(20.0,"borrow_arc",0,0.0,false)
				announce("血电臂刃  ·  护膜 +20 + 灼烧")
				for i in targets.size():
					if active(i):
						mark(i,true,2)
						hit(i,28,-1)
			2:
				announce("蛛皇步足  ·  全场孢蚀 ×2")
				for i in targets.size():
					if active(i):
						apply_status(i,"blight",2)
						hit(i,26,-1)
			3:
				heal_player(14,"borrow")
				for s in 6:
					if slot_active(s):cd[s]=maxi(0,cd[s]-100)
				announce("心泵腺体  ·  回血 +14 · 全槽 -1.0s")
			4:
				reversed_at=maxi(clock+80,entry[1])
				announce("夺取沸血泵臂  ·  反抽血脉")
			5:
				add_ward(28.0,"borrow_furnace_sac",0,0.0,false)
				announce("焚炉心囊  ·  护膜 +28 · 圣母破甲")
		return
	if zone=="bell":
		match part:
			0:
				add_ward(16.0,"borrow_gear_shield",0,0.0,false)
				announce("齿轮盾  ·  护膜 +16")
			1:
				for i in targets.size():
					if active(i):
						targets[i].atk_cd=int(targets[i].get("atk_cd",0))+80
						hit(i,32,-1)
				for s in 6:
					if slot_active(s) and is_mech_slot(s):cd[s]=maxi(0,cd[s]-100)
				announce("发条撞锤  ·  震晕并加速机巧")
			2:
				heal_player(10,"borrow")
				announce("骨膜腐翼  ·  撕裂吸血 +10")
				for i in targets.size():
					if active(i):hit(i,26,-1)
			3:
				for s in 6:
					if slot_active(s):cd[s]=maxi(0,cd[s]-100)
				grant_overclock(1.25,250,"调律钟芯 · 超频 1.25×")
				announce("调律钟芯  ·  全槽 -1.0s + 超频")
			4:
				reversed_at=maxi(clock+80,entry[1])
				announce("夺取肋骨钟槌  ·  继承节拍反打")
			5:
				add_ward(24.0,"borrow_chest_plate",0,0.0,false)
				announce("发条胸甲  ·  护膜 +24 · 监工破甲")
		return
	if part==4:
		reversed_at=maxi(clock+80,entry[1])
		announce("夺钻成功  ·  继承蓄力")
		return
	match part:
		1:
			add_ward(14.0,"borrow_crab",0,0.0,false)
			var got_molt:bool=add_molt(1)
			announce("蟹壳急接  ·  护膜 +14"+(" + 蜕壳" if got_molt else ""))
		3:
			add_ward(14.0,"borrow_gland",0,0.0,false)
			announce("修复腺  ·  护膜 +14")
		5:
			add_ward(26.0,"borrow_saw_shield",0,0.0,false)
			announce("锯盾急接  ·  铸铜护膜 +26")
		2:
			announce("毒囊反喷  ·  全场孢蚀 ×2")
			for i in targets.size():
				if active(i):
					apply_status(i,"blight",2)
					apply_status(i,"fragile",1)
					hit(i,20,-1)
		_:
			announce("螳臂逆斩  ·  双连反击")
			for i in targets.size():
				if active(i):
					mark(i,false,2)
					hit(i,24,-1)

func _deliver_enemy_attack(raw_dmg:float, multi_hit:bool=false, ward_mult:float=1.0, shatter_fragile:bool=false, label:String=""):
	if not room_curve.is_empty():
		if run_depth==4:
			var ward_scale:=1.22
			if room in ["G","H"]:
				ward_scale=1.50
				if zone=="spire":ward_scale=1.42
				if zone=="chamber":ward_scale=1.31
			ward_mult*=ward_scale
		elif room=="H" and zone in ["reef","bell"]:
			ward_mult*=1.25 if zone=="reef" else 1.10
	if has_mutation("mut_pact_incubate"):
		raw_dmg*=1.18
	if sample>=0:
		if not multi_hit and molt_stacks>0:
			molt_stacks-=1
			molted=molt_stacks>0
			announce("蜕壳卸力 · 减伤 75%")
			return
		if barrier!=null and clock<=shield_end:
			_trigger_saw_counter()
		return
	var countered=false
	if barrier!=null and clock<=shield_end:
		countered=true
		_trigger_saw_counter()
	var res:Dictionary=_named_damage(label if label!="" or review==null else review.attack,raw_dmg,multi_hit,ward_mult)
	if shatter_fragile and bool(res.get("ward_broken",false)) and exp_ward_break_mode in ["heavy_fragile","heavy_fragile_front_atk"]:
		apply_player_status("fragile",1,200)
		if not fight_stats.is_empty():
			fight_stats["heavy_ward_breaks"]=int(fight_stats.get("heavy_ward_breaks",0))+1
		note("ward_break",-1,0,1,"重击破膜 · 脆化 1 层 (2s)")
	molted=molt_stacks>0
	if countered and hp<=0:return

func _trigger_saw_counter():
	var ctx=barrier.source
	barrier=null
	umb_tags["block"]=true
	_record_resonance("loop_ward")
	note("guard",1,0,0,"反锯")
	var off_sub=str(effects[1].get("sub_action","")) if effects.has(1) else ""
	if (sample==1 or off_sub=="molt_shell") and not special:
		special=true
		var previous_shells:=molt_stacks
		if add_molt(1):
			if off_sub=="molt_shell" and molt_stacks>previous_shells:
				culture_effect.emit(off_sub,1,-1,1)
			announce("换壳闸盾  ·  留下蜕壳次挡")
	if effects.has(1):arm_attack(1,ctx)
	else:hit(victim(),12,1,ctx,6)
	send_signal(ctx,1,0,150)

func _start_windup(i:int, dur:int, kind:String, label:String):
	var t=targets[i]
	var tr=warning_tier(i)
	var heavy=is_heavy_skill(kind)
	var sched_dur=_schedule_windup_dur(dur,tr,kind,i)
	t.windup=sched_dur
	t.windup_max=sched_dur
	t.windup_kind=kind
	t.windup_label=label
	t.windup_hit_at=clock+sched_dur
	t.windup_delay_used=0
	t.windup_tier=tr
	t.windup_heavy=heavy
	t.combo_group=""
	t.combo_cancel_uid=""
	if int(fight_stats.get("first_windup_tick",-1))<0:
		fight_stats["first_windup_tick"]=clock
	fight_stats["skills_started"]=int(fight_stats.get("skills_started",0))+1
	if kind.begins_with("res_"):
		fight_stats["residual_windups"]=int(fight_stats.get("residual_windups",0))+1
		if int(fight_stats.get("first_residual_tick",-1))<0:
			fight_stats["first_residual_tick"]=clock
	note("windup",-1,i,sched_dur,label)

func _start_residual_windup(i:int):
	var sp=creatures[i]
	if zone=="reef":
		match sp:
			0:_start_windup(i,125,"res_leg_thrust","步足突刺")
			1:_start_windup(i,135,"res_claw_clamp","狂钳破膜夹")
			2:_start_windup(i,130,"res_acid_spit","焦躁酸溅")
			3:_start_windup(i,135,"res_abdomen_lash","腹足抽击")
			_:_start_windup(i,130,"res_stump_lunge","残躯冲撞")
	elif zone=="bell":
		match sp:
			0:_start_windup(i,135,"res_shield_ram","残盾冲撞")
			1:_start_windup(i,130,"res_iron_fists","铁拳连击")
			2:_start_windup(i,125,"res_stumble_peck","失衡啄击")
			3:_start_windup(i,135,"res_overpressure_pulse","过压脉冲")
			_:_start_windup(i,130,"res_stump_lunge","残躯冲撞")
	elif zone=="furnace":
		match sp:
			0:_start_windup(i,125,"res_frenzy_claws","断颈双爪狂斩")
			1:_start_windup(i,135,"res_iron_knee","铁膝破膜撞")
			2:_start_windup(i,130,"res_fang_acid","毒牙酸喷")
			3:_start_windup(i,135,"res_self_pulse","过压自损脉冲")
			_:_start_windup(i,130,"res_stump_lunge","残躯冲撞")
	else:
		_start_windup(i,130,"res_stump_lunge","残躯冲撞")

func _resolve_enemy_skill(i:int):
	var old:=review.attack if review!=null else ""
	if review!=null:
		var label=str(targets[i].get("windup_label",""))
		review.attack=species_name(creatures[i])+" · "+(label if label!="" else "蓄力攻击")
	_resolve_skill_body(i)
	if review!=null:review.attack=old

func _resolve_skill_body(i:int):
	var t=targets[i]
	var kind=str(t.windup_kind)
	var cg=str(t.get("combo_group",""))
	t.windup=0
	t.windup_max=0
	t.windup_kind=""
	t.windup_label=""
	t.windup_hit_at=0
	t.combo_group=""
	t.combo_cancel_uid=""
	if cg!="" and kind=="coordinated_combo":
		_cancel_combo(cg)
		if int(fight_stats.get("first_skill_tick",-1))<0:
			fight_stats["first_skill_tick"]=clock
		fight_stats["skills_settled"]=int(fight_stats.get("skills_settled",0))+1
		_deliver_enemy_attack(14.0*_depth_dmg_mul(),false,1.15,true)
		return
	if kind=="combo_member":
		return
	if int(fight_stats.get("first_skill_tick",-1))<0 and kind!="combo_member":
		fight_stats["first_skill_tick"]=clock
	fight_stats["skills_settled"]=int(fight_stats.get("skills_settled",0))+1
	if kind.begins_with("res_"):
		fight_stats["residual_hits"]=int(fight_stats.get("residual_hits",0))+1
		t["residual_casts"]=int(t.get("residual_casts",0))+1
	var scale_d=_depth_dmg_mul()
	match kind:
		"res_leg_thrust":
			_deliver_enemy_attack(5.5*scale_d,false,1.0)
		"res_claw_clamp":
			_deliver_enemy_attack(6.0*scale_d,false,1.35,true)
		"res_acid_spit":
			_deliver_enemy_attack(5.0*scale_d,false,1.0)
			apply_player_status("blight",1,350)
		"res_abdomen_lash":
			_deliver_enemy_attack(6.5*scale_d,false,1.0)
		"res_shield_ram":
			_deliver_enemy_attack(6.5*scale_d,false,1.30,true)
		"res_iron_fists":
			_deliver_enemy_attack(3.8*scale_d,true,1.0)
			_deliver_enemy_attack(3.8*scale_d,true,1.0)
		"res_stumble_peck":
			_deliver_enemy_attack(6.0*scale_d,false,1.0)
		"res_overpressure_pulse":
			_deliver_enemy_attack(7.0*scale_d,false,1.0)
		"res_frenzy_claws":
			_deliver_enemy_attack(4.2*scale_d,true,1.0)
			_deliver_enemy_attack(4.2*scale_d,true,1.0)
		"res_iron_knee":
			_deliver_enemy_attack(7.5*scale_d,false,1.35,true)
		"res_fang_acid":
			_deliver_enemy_attack(6.0*scale_d,false,1.0)
			apply_player_status("blight",1,350)
		"res_self_pulse":
			t.hp=maxi(1,t.hp-roundi(t.maximum*0.06))
			_deliver_enemy_attack(8.0*scale_d,false,1.15)
		"res_stump_lunge":
			_deliver_enemy_attack(6.0*scale_d,false,1.0)
		"double_slash":
			# 血镰螳螂：2 段连斩（专破单次蜕壳）+ 挂 1 层流血
			_deliver_enemy_attack(3.5*scale_d,true,1.0)
			_deliver_enemy_attack(3.5*scale_d,true,1.0)
			apply_player_status("bleed",1,450)
		"crab_shell":
			_enemy_shield(i,90.0*(1.2 if high else 1.0))
			t.shield_end=clock+420
			note("enemy_shield",-1,i,roundi(t.shield),"清理蟹 · 蜕壳凝膜")
		"hive_volley":
			# 切片 3A：嫁接修会蜂巢蟹 -> 6 连微弹齐射（取代蜕壳凝膜）
			for _k in 6:
				_deliver_enemy_attack(1.8*scale_d,true,1.0)
			note("blast",-1,i,6,"修会蜂巢蟹 · 六联微弹齐射！")
		"matron_shoulder_bite":
			if matron_shoulder_jaw and not matron_shoulder_broken:
				_deliver_enemy_attack(12.0*scale_d,false,1.1)
				note("bite",-1,i,12,"圣母肩颚 · 喉缝追咬！")
		"toad_mist":
			_deliver_enemy_attack(5.0*scale_d,false,1.0)
			apply_player_status("blight",2,500)
			note("blight",-1,i,2,"毒蟾 · 鼓囊腐雾")
		"brood_hatch":
			_summon_ally(0,"修复母虫 · 催卵吐虱")
		"gear_shield":
			for j in targets.size():
				if active(j) and int(targets[j].get("row",0))==0:
					_enemy_shield(j,100.0*(1.2 if high else 1.0))
					targets[j].shield_end=clock+420
			note("enemy_shield",-1,i,100,"齿轮盾卫 · 发条联盾")
		"hammer_crush":
			_deliver_enemy_attack(13.0*scale_d,false,1.5,true)
			var best_s=-1
			for s in 6:
				if slot_active(s) and cd[s]>0 and (best_s<0 or cd[s]<cd[best_s]):best_s=s
			if best_s>=0:cd[best_s]+=60
			note("crush",-1,i,13,"撞锤 · 裂膜重击")
		"vulture_dive":
			_deliver_enemy_attack(9.0*scale_d,false,1.0)
			apply_player_status("bleed",2,450)
			_restore_enemy(i,"hp",roundi(t.maximum*0.06))
		"tuner_pulse":
			_deliver_enemy_attack(7.0*scale_d,false,1.0)
			apply_player_status("fragile",2,350)
		"warden_drill":
			var dmg=(22.0 if boss_phase>=2 else 18.0)*scale_d
			_deliver_enemy_attack(dmg,false,1.25,true)
			apply_player_status("burn",2,400)
			announce("司闸官 · 暴胀巨钻贯穿！")
		"warden_shield":
			_enemy_shield(i,140.0*(1.25 if high else 1.0))
			t.shield_end=clock+420
			announce("司闸官 · 折跃闸盾护膜")
		"overseer_hammer":
			_deliver_enemy_attack(20.0*scale_d,false,1.2,true)
			_trigger_bell_chime()
			announce("钟楼监工 · 肋骨钟槌重砸")
		"overseer_plate":
			_enemy_shield(i,260.0*(1.25 if high else 1.0))
			t.shield_end=clock+420
			announce("钟楼监工 · 发条胸甲过载")
		"hound_bite":
			_deliver_enemy_attack(10.0*scale_d,false,1.0)
			apply_player_status("bleed",2,450)
			if active_synergies.has("hound_sentinel_bleed"):
				for sj in targets.size():
					if active(sj) and creatures[sj]==1 and _limb_intact(targets[sj]) and int(targets[sj].get("windup",0))==0 and int(targets[sj].get("stagger_cd",0))==0:
						targets[sj]["bleed_chase_armed"]=true
						if _socket_intact(targets[sj],"arm_socket"):
							targets[sj].sk_cd=mini(int(targets[sj].get("sk_cd",0)),60)
						else:
							targets[sj].sk2_cd=mini(int(targets[sj].get("sk2_cd",240)),60)
						if not fight_stats.is_empty():
							fight_stats["synergy_triggered"]=int(fight_stats.get("synergy_triggered",0))+1
						note("synergy",i,sj,1,"小队联动 · 猎犬挂血引导哨兵追击")
						break
		"arc_blade":
			var ab_mul:=1.20 if (bool(t.get("bleed_chase_armed",false)) and int(player_statuses.get("bleed",0))>0) else 1.0
			t["bleed_chase_armed"]=false
			_deliver_enemy_attack(13.0*scale_d*ab_mul,false,1.35,true)
			apply_player_status("burn",1,400)
		"sentinel_shoulder_bite":
			var sb_mul:=1.20 if (bool(t.get("bleed_chase_armed",false)) and int(player_statuses.get("bleed",0))>0) else 1.0
			t["bleed_chase_armed"]=false
			_deliver_enemy_attack(11.0*scale_d*sb_mul,false,1.15,true)
			apply_player_status("bleed",1,400)
			note("bite",-1,i,roundi(11.0*sb_mul),"血电哨兵 · 肩颚追咬！")
		"desperation_surge":
			if not fight_stats.is_empty():
				fight_stats["desperation_hits"]=int(fight_stats.get("desperation_hits",0))+1
			_deliver_enemy_attack(11.0*scale_d,false,1.2,true)
			announce(species_name(creatures[i])+" · 濒死反扑结算！")
		"spider_hatch":
			_summon_ally(0,"蛛皇母机 · 熔丝产卵")
		"spider_swarm":
			var h_uid=str(t.get("uid",""))
			var s_dmg=5.0*scale_d
			_spawn_spider_wave(i,h_uid,0,s_dmg)
			spider_pending_second={"active":true,"host_idx":i,"host_uid":h_uid,"release_at":clock+45,"dmg":s_dmg}
			if not spider_swarm_tutorial_shown:
				spider_swarm_tutorial_shown=true
				announce("震囊落虱 · 拆步足阻止后续产虫，放压清除已离囊幼虫")
		"pump_curse":
			_deliver_enemy_attack(8.0*scale_d,false,1.0)
			apply_player_status("fragile",1,350)
		"mother_pump":
			_deliver_enemy_attack(20.0*scale_d,false,1.15,true)
			var bl_pen=maxf(0.4,1.0-0.12*int(t.get("blight",0)))
			_restore_enemy(i,"hp",roundi(120.0*bl_pen))
			announce("泵房圣母 · 沸血泵臂抽血")
		"mother_furnace":
			_deliver_enemy_attack(18.0*scale_d,false,1.25,true)
			apply_player_status("burn",2,400)
			_enemy_shield(i,280.0*(1.25 if high else 1.0))
			t.shield_end=clock+420
			announce("泵房圣母 · 焚炉心囊喷发")
		"spire_guard":
			_enemy_shield(i,140.0*(1.25 if high else 1.0))
			t.shield_end=clock+420
			_deliver_enemy_attack(10.0*scale_d,false,1.0)
		"abyss_shock":
			_deliver_enemy_attack(12.0*scale_d,false,1.2)
			var slow_s=-1
			for s in 6:
				if slot_active(s) and cd[s]>0 and (slow_s<0 or cd[s]<cd[slow_s]):slow_s=s
			if slow_s>=0:cd[slow_s]+=75
		"bone_rite":
			_deliver_enemy_attack(11.0*scale_d,false,1.25)
			apply_player_status("fragile",2,350)
		"mycelium_link":
			_deliver_enemy_attack(9.0*scale_d,false,1.0)
			apply_player_status("blight",2,450)
		"priest_eyes":
			_deliver_enemy_attack(21.0*scale_d,false,1.2,true)
			apply_player_status("fragile",2,400)
			announce("盲眼司祭 · 千眼冠凝视审判")
		"priest_lung":
			_deliver_enemy_attack(16.0*scale_d,false,1.15)
			apply_player_status("blight",2,450)
			_enemy_shield(i,300.0*(1.25 if high else 1.0))
			t.shield_end=clock+420
			announce("盲眼司祭 · 孢子肺腐雾弥漫")
		"chamber_wing":
			_deliver_enemy_attack(11.5*scale_d,true,1.1)
			var w2_mul:=1.35 if int(player_statuses.get("fragile",0))>0 else 1.1
			_deliver_enemy_attack(11.5*scale_d,true,w2_mul)
		"chamber_gear":
			_enemy_shield(i,145.0*scale_d)
			t.shield_end=clock+420
			for j in targets.size():
				if j!=i and active(j) and int(targets[j].get("row",0))==0:
					_enemy_shield(j,70.0*scale_d)
					targets[j].shield_end=clock+420
			_deliver_enemy_attack(12.5*scale_d,false,1.25)
		"chamber_mimic":
			if ids[0] in [0,10,11,39]:
				_deliver_enemy_attack(11.0*scale_d,false,1.15)
				apply_player_status("burn",2,350)
				apply_player_status("fragile",1,350)
			elif ids[0] in [1,16,38]:
				_deliver_enemy_attack(6.0*scale_d,true,1.05)
				_deliver_enemy_attack(6.0*scale_d,true,1.05)
				apply_player_status("bleed",2,400)
			else:
				_deliver_enemy_attack(11.0*scale_d,false,1.15)
				apply_player_status("fragile",2,350)
				var ms:=-1
				for s in 6:
					if slot_active(s) and cd[s]>0 and (ms<0 or cd[s]<cd[ms]):ms=s
				if ms>=0:cd[ms]+=45
			note("mimic",-1,i,ids[0],"圣骸拟态体 · 拟态反制")
		"chamber_law":
			_deliver_enemy_attack(10.0*scale_d,false,1.1)
			apply_player_status("blight",1,420)
			var ls:=-1
			for s in 6:
				if slot_active(s) and cd[s]>0 and (ls<0 or cd[s]<cd[ls]):ls=s
			if ls>=0:cd[ls]+=55
			for j in targets.size():
				if j!=i and active(j) and int(targets[j].get("row",0))==0 and targets[j].shell>0:
					_restore_enemy(j,"shell",10)
		"endless_rend":
			_deliver_enemy_attack(11.0*scale_d,true,1.1)
			_deliver_enemy_attack(11.0*scale_d,true,1.1)
			apply_player_status("bleed",2,420)
		"endless_bastion":
			_enemy_shield(i,150.0*scale_d)
			t.shield_end=clock+420
			for j in targets.size():
				if j!=i and active(j) and int(targets[j].get("row",0))==0:
					_enemy_shield(j,75.0*scale_d)
					targets[j].shield_end=clock+420
			_deliver_enemy_attack(13.0*scale_d,false,1.45,true)
		"endless_blight":
			_deliver_enemy_attack(10.5*scale_d,false,1.1)
			apply_player_status("blight",2,450)
			var low_j:=-1
			var low_ratio:=2.0
			for j in targets.size():
				if active(j):
					var r:=float(targets[j].hp)/float(maxi(1,targets[j].maximum))
					if r<low_ratio:
						low_ratio=r
						low_j=j
			if low_j>=0:
				var bl_pen=maxf(0.4,1.0-0.12*int(targets[low_j].get("blight",0)))
				_restore_enemy(low_j,"hp",roundi(float(targets[low_j].maximum)*0.06*bl_pen))
		"endless_verdict":
			_deliver_enemy_attack(11.0*scale_d,false,1.30)
			apply_player_status("fragile",2,380)
			pressure=maxi(0,pressure-10)
		"creator_barrage":
			var cdmg=(22.0 if boss_swap_kind=="bio" else (24.0 if boss_swap_kind=="sacred" else 20.0))*scale_d
			_deliver_enemy_attack(cdmg,false,1.25,true)
			apply_player_status("burn" if boss_swap_kind=="mech" else ("bleed" if boss_swap_kind=="bio" else "fragile"),2,400)
			announce("半苏醒造物主 · %s武装斩击"%{"mech":"机巧","bio":"虫群","sacred":"圣骸"}[boss_swap_kind])
		"creator_heart":
			_deliver_enemy_attack(18.0*scale_d,false,1.2)
			_enemy_shield(i,340.0*scale_d)
			t.shield_end=clock+420
			announce("半苏醒造物主 · 黄金律心护膜")
		"sovereign_cleave":
			match sovereign_phase_echo:
				"bell":
					_deliver_enemy_attack(21.0*scale_d,false,1.35,true)
					if slot_active(0):cd[0]+=50
					announce("深渊主宰 · 钟律裂劈（主臂迟滞）")
				"furnace":
					_deliver_enemy_attack(20.0*scale_d,false,1.20,true)
					apply_player_status("burn",2,400)
					var s_pen=maxf(0.4,1.0-0.12*int(t.get("blight",0)))
					_restore_enemy(i,"hp",roundi(95.0*s_pen))
					announce("深渊主宰 · 熔渊噬劈（灼烧吸血）")
				_:
					_deliver_enemy_attack(10.5*scale_d,true,1.15,true)
					_deliver_enemy_attack(10.5*scale_d,true,1.15,true)
					apply_player_status("blight",2,450)
					announce("深渊主宰 · 灵渊双裂斩")
			_advance_sovereign_echo()
		"sovereign_core_pulse":
			var drained:=mini(pressure,12)
			pressure=maxi(0,pressure-drained)
			_deliver_enemy_attack(15.0*scale_d,false,1.15)
			_enemy_shield(i,(290.0+float(drained)*6.0)*scale_d)
			t.shield_end=clock+420
			announce(("深渊主宰 · 虚空虹吸（抽压 -%d）"%drained) if drained>0 else "深渊主宰 · 深渊核过载护膜")
		"whale_maw_whip":
			_deliver_enemy_attack(18.0*scale_d,false,1.20,true)
			whale_tide_pressure=mini(100,whale_tide_pressure+(35 if run_depth>=3 else 25))
			announce("苍溟胎鲸 · 骨颚触鞭噬咬（潮压 %d%%）"%whale_tide_pressure)
		"whale_egg_sac":
			_enemy_shield(i,240.0*scale_d)
			t.shield_end=clock+420
			var w_pen:=maxf(0.4,1.0-0.12*int(t.get("blight",0)))
			_restore_enemy(i,"hp",roundi(110.0*w_pen))
			whale_tide_pressure=mini(100,whale_tide_pressure+20)
			announce("苍溟胎鲸 · 吞噬胎囊回血（潮压 %d%%）"%whale_tide_pressure)
		"butcher_chainsaw":
			var oh_mul:=1.20 if clock<butcher_overheat_end else 1.0
			for _k in 3:
				_deliver_enemy_attack(6.8*scale_d*oh_mul,true,1.15,true)
			apply_player_status("bleed",2,420)
			_add_butcher_heat(45 if run_depth>=3 else 35)
			announce("铁肺屠宰机 · 液压裂骨三连锯")
		"butcher_bio_lung":
			_enemy_shield(i,260.0*scale_d)
			t.shield_end=clock+420
			_add_butcher_heat(40)
			announce("铁肺屠宰机 · 生物肺炉鼓风升温")
		"eye_myriad_claw":
			_deliver_enemy_attack(9.5*scale_d,true,1.10,true)
			_deliver_enemy_attack(9.5*scale_d,true,1.10,true)
			var delayed:=0
			var cands_cd:Array=[]
			for s in 6:
				if slot_active(s) and cd[s]>0:cands_cd.append([cd[s],s])
			cands_cd.sort_custom(func(a,b):return int(a[0])<int(b[0]))
			for item in cands_cd:
				cd[int(item[1])]+=50
				delayed+=1
				if delayed>=2:break
			announce("千瞳折镜畸体 · 千手抓取迟滞")
		"eye_mirror_core":
			_enemy_shield(i,230.0*scale_d)
			t.shield_end=clock+420
			if not eye_core_exposed:
				eye_mirror_charges=mini(3,eye_mirror_charges+(2 if run_depth>=3 else 1))
			announce("千瞳折镜畸体 · 折镜反伤膜（%d层）"%eye_mirror_charges)
		"janus_coffin_shield":
			_enemy_shield(i,300.0*scale_d)
			t.shield_end=clock+420
			_deliver_enemy_attack(16.0*scale_d,false,1.35,true)
			announce("双面裂脊者 · 裂棺重盾镇压")
		"janus_spine_spawn":
			_deliver_enemy_attack(17.0*scale_d,false,1.15,true)
			apply_player_status("bleed",2,420)
			announce("双面裂脊者 · 寄生脊索突袭")
		"rogue_fused_arm":
			_deliver_enemy_attack(11.5*scale_d,true,1.30,true)
			apply_player_status("burn",2,400)
			_deliver_enemy_attack(9.5*scale_d,true,1.10,true)
			apply_player_status("bleed",2,400)
			rogue_pressure=mini(100,rogue_pressure+35)
			announce("失控造躯师 · 禁忌钻镰贯穿（压力 %d%%）"%rogue_pressure)
		"rogue_incubator":
			_enemy_shield(i,240.0*scale_d)
			t.shield_end=clock+420
			if targets.size()<MAX_ENTITIES:
				_summon_ally(0,"失控造躯师 · 孵化畸变胚胎！")
			rogue_pressure=mini(100,rogue_pressure+25)
			announce("失控造躯师 · 培养背囊过载（压力 %d%%）"%rogue_pressure)
		"lotus_demon_blade":
			_deliver_enemy_attack((19.0+float(lotus_karma_stacks)*2.0)*scale_d,false,1.35,true)
			apply_player_status("burn",2,400)
			lotus_karma_stacks=mini(5,lotus_karma_stacks+1)
			announce("黑莲镇狱明王 · 诛仙骨剑业火斩（业火 ×%d）"%lotus_karma_stacks)
		"lotus_karmic_censer":
			_enemy_shield(i,250.0*scale_d)
			t.shield_end=clock+420
			apply_player_status("blight",1,420)
			lotus_heal_siphon_end=clock+400
			lotus_karma_stacks=mini(5,lotus_karma_stacks+1)
			announce("黑莲镇狱明王 · 黑莲煞骨丹炉燃火（业火 ×%d）"%lotus_karma_stacks)

func _setup_environment():
	next_bell=-1
	next_pool=-1
	next_tide=-1
	next_same_echo=-1
	bell_chimes=0
	bell_pulse_tick=-1000
	pool_pulses=0
	pool_ignitions=0
	tide_pulses=0
	tide_reversals=0
	tide_break_armed=false
	var depth:=clampi(run_depth,1,4)
	var periods:Dictionary={
		"bell":[500,500,450,410,370][depth] if zone!="endless" else (450 if high else 500),
		"furnace":[450,450,400,360,320][depth] if zone!="endless" else (400 if high else 450),
		"spire":[550,550,480,440,400][depth] if zone!="endless" else (480 if high else 550)}
	var native:=[native_zone] if native_zone!="chamber" else ["bell","spire"]
	var enabled:=native.duplicate()
	extra_timers.clear()
	for mode in echo_modes:
		if mode in enabled:
			extra_timers.append({"mode":mode,"period":periods[mode]})
		else:enabled.append(mode)
	if "bell" in enabled:
		bell_interval=520 if native_zone=="chamber" else periods.bell
		next_bell=440 if native_zone=="chamber" else (350 if high else 450)
	if "furnace" in enabled:
		pool_interval=periods.furnace
		next_pool=350
	if "spire" in enabled:
		tide_interval=600 if native_zone=="chamber" else periods.spire
		next_tide=500 if native_zone=="chamber" else 400
	var first:={"bell":next_bell,"furnace":next_pool,"spire":next_tide}
	for timer in extra_timers:
		timer["due"]=int(first[timer.mode])+int(timer.period)/2
	if not extra_timers.is_empty():
		next_same_echo=extra_timers[0].due
		same_echo_interval=extra_timers[0].period

func _step_environment():
	if next_bell>=0 and clock>=next_bell:
		next_bell+=bell_interval
		if room!="H" or zone!="bell" or 4 not in torn:_trigger_bell_chime()
	if next_pool>=0 and clock>=next_pool:
		next_pool+=pool_interval
		_trigger_pool()
	if next_tide>=0 and clock>=next_tide:
		next_tide+=tide_interval
		_trigger_tide()
	for timer in extra_timers:
		if clock<int(timer.due):continue
		timer.due+=int(timer.period)
		match timer.mode:
			"bell":_trigger_bell_chime()
			"furnace":_trigger_pool()
			"spire":_trigger_tide()
	if not extra_timers.is_empty():next_same_echo=extra_timers[0].due

func _trigger_pool():
	pool_pulses+=1
	if ids[2]==5 or ids[0]==1:
		heal_player(5,"env")
		add_frenzy(1)
		note("pool",-1,0,5,"沸腾血池 · 血肉吸收回血 +5 · 狂怒 +1")
	else:
		add_frenzy(1)
		note("pool",-1,0,1,"沸腾血池脉动 · 狂怒 +1")

func _trigger_tide():
	tide_pulses+=1
	if tide_break_armed:
		tide_break_armed=false
		tide_reversals+=1
		player_statuses["blight"]=0
		for ti in targets.size():
			if active(ti):
				apply_status(ti,"stasis",1)
				hit(ti,22,-1)
		note("tide",-1,0,22,"破拆逆转神经潮汐 · 净蚀并震荡敌排")
	else:
		apply_player_status("blight",1,350)
		add_ward(10.0,"spire_tide",300,0.0,false)
		note("tide",-1,0,10,"孢雾神经潮汐 · 护膜/圣膏充能 +10")

func _trigger_bell_chime():
	bell_chimes+=1
	bell_pulse_tick=clock
	var boosted=0
	for s in 6:
		if slot_active(s) and is_mech_slot(s) and cd[s]>0:
			cd[s]=maxi(0,cd[s]-100)
			boosted+=1
	grant_overclock(1.20,200,"")
	note("bell",-1,0,boosted,"肋骨钟响  ·  机巧 -1.0s + 超频")
	# 敌方机巧单位同步受益
	for i in targets.size():
		if active(i) and creatures[i] in [0,1,4]:
			targets[i].sk_cd=maxi(20,int(targets[i].get("sk_cd",0))-80)

func _step_boss_mechanics():
	if room!="H" or not active(0):return
	var b=targets[0]
	# 新风格 6 位独立首领阶段与专属机制
	if boss_variant!="":
		var p2_pct:=65 if (boss_variant=="janus_split" and run_depth>=4) else (60 if (boss_variant=="black_lotus" and run_depth>=4) else 50)
		if boss_phase==1 and b.hp*100<=b.maximum*p2_pct:
			boss_phase=2
			b.phase=2
			match boss_variant:
				"abyssal_whale":
					whale_tide_pressure=mini(100,whale_tide_pressure+(50 if run_depth>=4 else 30))
					_summon_ally(2,"二阶段 · 苍溟胎鲸吞噬回潮并释放深海幼体！")
				"iron_lung":
					b.sk_max=maxi(450,roundi(float(b.sk_max)*0.88))
					_add_butcher_heat(45)
					announce("二阶段 · 铁肺锅炉加压暴走！")
				"thousand_eye":
					if not eye_core_exposed and 5 not in torn:
						eye_mirror_charges=mini(3,eye_mirror_charges+1)
					_summon_ally(2,"二阶段 · 千瞳折镜折射出扭曲幻体！")
				"janus_split":
					if 5 not in torn:
						janus_split_active=true
						janus_split_cd=260
						announce("二阶段 · 双面裂脊者反向分裂！脊索子体滑向后排双线夹击！")
					else:
						announce("二阶段 · 裂棺重压狂暴！")
				"rogue_sculptor":
					rogue_pressure=mini(100,rogue_pressure+45)
					b.sk_max=maxi(460,roundi(float(b.sk_max)*0.88))
					announce("二阶段 · 失控造躯师进入禁忌暴走！")
				"black_lotus":
					lotus_karma_stacks=mini(5,lotus_karma_stacks+2)
					b.sk_max=maxi(460,roundi(float(b.sk_max)*0.88))
					_summon_ally(2,"二阶段 · 黑莲镇狱明王显化魔相并唤出业火随从！")
		if boss_variant=="janus_split" and janus_split_active and 5 not in torn:
			janus_split_cd-=1
			if janus_split_cd<=0:
				janus_split_cd=300
				_deliver_enemy_attack(9.5*_depth_dmg_mul(),false,1.10,false,"寄生脊索子体 · 后排追击")
				apply_player_status("bleed",1,360)
				note("janus_split_hit",-1,0,9,"脊索子体后排追击")
	# 造物主心室 · 三阶段专属首领战（自断换装 → 反向嫁接 → 管路接管倒灌）
	elif zone=="chamber":
		if boss_phase==1 and b.hp*100<=b.maximum*66:
			boss_phase=2
			b.phase=2
			_start_reverse_graft()
		elif boss_phase==2 and b.hp*100<=b.maximum*33:
			boss_phase=3
			b.phase=3
			if grafted_active:_reclaim_grafted_arm()
			hijack_active=true
			hijack_wind=420
			_summon_ally(2,"三阶段 · 造物主启动管路接管并唤出圣骸拟态体！")
			note("hijack",-1,0,420,"管路接管中 · 放压/破韧/借招即可信号倒灌！")
		if grafted_active:
			grafted_atk_cd-=1
			if grafted_atk_cd<=0:
				grafted_atk_cd=260
				if _is_backfire_weapon():
					grafted_backfire_count+=1
					var bf_dmg=115
					b.hp=maxi(1,b.hp-bf_dmg)
					dealt+=bf_dmg
					apply_status(0,"burn",2)
					apply_status(0,"fragile",1)
					announce("嫁接反噬！造物主误装过热/渎神主臂自损 %d"%bf_dmg)
					note("graft_backfire",0,0,bf_dmg,"嫁接反噬 · 自损 %d"%bf_dmg)
					pulse.emit("damage",-1,0,bf_dmg,"")
				else:
					_deliver_enemy_attack(18.0*(1.15 if high else 1.0),false,1.2,false,"造物主 · 嫁接反击")
					note("graft_strike",-1,0,grafted_part)
					announce("造物主以你的主臂发动反击！")
		if hijack_active and not hijack_reversed:
			hijack_wind-=1
			if hijack_wind<=0:
				hijack_wind=550
				_deliver_enemy_attack(22.0*(1.15 if high else 1.0),false,1.3,false,"造物主 · 管路接管")
				for s in [0,2]:
					if slot_active(s):cd[s]+=100
				announce("管路接管脉冲 · 冷却延迟 1.0s！（放压/破韧倒灌）")
	# 半血二阶段转场（一至四层与无尽）
	elif boss_phase==1 and b.hp*2<=b.maximum:
		boss_phase=2
		b.phase=2
		if zone=="endless":
			_summon_ally(2,"二阶段 · 深渊主宰唤出异化母体！")
			_advance_sovereign_echo()
			b.sk_max=maxi(460,roundi(float(b.sk_max)*0.86))
			announce("二阶段 · 深渊换相过载（%s相）！"%str(ECHO_NAMES.get(sovereign_phase_echo,"")))
		elif zone=="spire":
			tide_interval=400 if high else 440
			_summon_ally(1,"二阶段 · 盲眼司祭唤出深海电母！")
		elif zone=="furnace":
			pool_interval=320 if high else 360
			_summon_ally(0,"二阶段 · 泵房圣母唤出沸血猎犬！")
			if targets.size()>1 and str(targets.back().get("species",0))=="0":
				matron_hound_uid=str(targets.back().uid)
				matron_fuse_state="waiting"
				matron_wait_cd=260
		elif zone=="bell":
			bell_interval=360 if high else 380
			_summon_ally(3,"二阶段 · 监工召唤发条调律虫！")
		else:
			if 5 not in torn:
				_summon_ally(1,"二阶段 · 司闸官呼唤清理蟹协防！")
			else:
				announce("二阶段 · 司闸官肉钻过热强化！")
	# 三/四层首领「异化再生芽」推进与反制（孢蚀减速、灼烧焦封暂停、麻痹抑长、失衡期暂停）
	if zone in ["furnace","spire"] and boss_regen_tick>0 and not boss_bud_active:
		if clock>=boss_cauterize_end and int(b.get("stagger_cd",0))<=0:
			var bl_n=int(b.get("blight",0))
			var regen_rate=maxf(0.4,1.0-0.12*float(bl_n))
			if int(b.get("stasis",0))>0:regen_rate*=maxf(0.4,1.0-0.15*int(b.stasis))
			var step_r=1 if (clock%10)<roundi(regen_rate*10.0) else 0
			if not _sealed(0):boss_regen_tick+=step_r
			if boss_regen_tick>=boss_regen_max:
				boss_regen_tick=0
				boss_regen_count+=1
				boss_bud_active=true
				boss_bud_max_shell=24 if (bl_n>=3 or int(b.get("stasis",0))>=3) else 45
				boss_bud_shell=boss_bud_max_shell
				announce(("断口长出灵视菌芽" if zone=="spire" else "断口长出畸变沸血肉芽")+"（薄壳 %d · 斩断爆伤）！"%boss_bud_shell)
	if zone in ["furnace","spire"] and boss_bud_active and clock%320==0:
		_deliver_enemy_attack(9.0*(1.2 if high else 1.0),false,1.0,false,"灵视菌芽" if zone=="spire" else "畸变再生芽")
		apply_player_status("blight" if zone=="spire" else "burn",1,350)
	# 本体循环震荡大招（全部 11 位 BOSS 各自独立，可被二阶段循环破韧或麻痹打断）
	var shock_disabled=(boss_variant=="" and zone=="bell" and 4 in torn)
	if not shock_disabled:
		var b_spec:=boss_shock_spec()
		if boss_shock_wind>0:
			boss_shock_wind-=1
			if boss_shock_wind==0:
				var hi_mul:=1.25 if high else 1.0
				if boss_variant!="":
					match boss_variant:
						"abyssal_whale":
							var w_dmg:=(13.0+float(whale_tide_pressure)*0.12)*hi_mul
							whale_tide_pressure=0
							_deliver_enemy_attack(w_dmg,false,1.25,false,"苍溟胎鲸 · 深海潮涌")
							apply_player_status("blight",2,420)
						"iron_lung":
							var b_mul:=1.20 if clock<butcher_overheat_end else 1.0
							_deliver_enemy_attack(16.0*hi_mul*b_mul,false,1.35,false,"铁肺屠宰机 · 超压蒸汽")
							apply_player_status("burn",2,400)
							_add_butcher_heat(30)
						"thousand_eye":
							_deliver_enemy_attack(14.0*hi_mul,false,1.15,false,"千瞳折镜畸体 · 不可名状凝视")
							apply_player_status("fragile",2,380)
							if not eye_core_exposed and 5 not in torn:
								eye_mirror_charges=mini(3,eye_mirror_charges+1)
						"janus_split":
							_deliver_enemy_attack(15.0*hi_mul,false,1.25,false,"双面裂脊者 · 双面共鸣")
							apply_player_status("fragile",1,360)
							apply_player_status("bleed",1,360)
						"rogue_sculptor":
							var r_dmg:=(14.0+float(rogue_pressure)*0.10)*hi_mul
							rogue_pressure=0
							_deliver_enemy_attack(r_dmg,false,1.25,false,"失控造躯师 · 失控放压")
							if slot_active(0):cd[0]+=55
						"black_lotus":
							var l_dmg:=(14.0+float(lotus_karma_stacks)*2.4)*hi_mul
							lotus_karma_stacks=0
							_deliver_enemy_attack(l_dmg,false,1.25,false,"黑莲镇狱明王 · 镇狱法轮")
							apply_player_status("burn",2,400)
							var ls_lotus:=-1
							for s in 6:
								if slot_active(s) and cd[s]>0 and (ls_lotus<0 or cd[s]<cd[ls_lotus]):ls_lotus=s
							if ls_lotus>=0:cd[ls_lotus]+=70
				else:
					match zone:
						"bell":
							_deliver_enemy_attack(14.0*hi_mul,false,1.15,false,species_name(creatures[0])+" · 失律钟鸣")
							for s in [0,4]:
								if slot_active(s):cd[s]+=70
						"furnace":
							_deliver_enemy_attack(16.0*hi_mul,false,1.15,false,species_name(creatures[0])+" · 熔炉沸血")
							apply_player_status("burn",2,400)
							if next_pool>clock+60:next_pool=maxi(clock+60,next_pool-100)
						"spire":
							_deliver_enemy_attack(14.0*hi_mul,false,1.15,false,species_name(creatures[0])+" · 灵视诅咒")
							apply_player_status("blight",1,400)
							var ss:=-1
							for s in 6:
								if slot_active(s) and cd[s]>0 and (ss<0 or cd[s]<cd[ss]):ss=s
							if ss>=0:cd[ss]+=65
						"chamber":
							_deliver_enemy_attack(15.0*hi_mul,false,1.35,false,species_name(creatures[0])+" · 律法裁决")
							apply_player_status("burn" if boss_swap_kind=="mech" else ("bleed" if boss_swap_kind=="bio" else "fragile"),1,380)
						"endless":
							_deliver_enemy_attack(15.0*hi_mul,false,1.25,false,species_name(creatures[0])+" · 深渊坍缩")
							if sovereign_phase_echo=="bell":
								var es:=-1
								for s in 6:
									if slot_active(s) and cd[s]>0 and (es<0 or cd[s]<cd[es]):es=s
								if es>=0:cd[es]+=60
							elif sovereign_phase_echo=="furnace":
								apply_player_status("burn",2,400)
							else:
								apply_player_status("blight",2,420)
							_advance_sovereign_echo()
						_:
							var sdmg:=12.0*hi_mul
							if zone=="reef" and not room_curve.is_empty():sdmg+=6.0
							_deliver_enemy_attack(sdmg,false,1.15,false,species_name(creatures[0])+" · 闸门震荡")
							apply_player_status("fragile",1,350)
				announce(str(b_spec.cast_label))
				boss_shock_cd=950 if high else 1100
		else:
			boss_shock_cd-=1
			if boss_shock_cd<=0:
				boss_shock_wind=240
				boss_shock_max=240
				boss_shock_hit_at=clock+240
				note("windup",-1,0,240,str(b_spec.windup_label))

func enemy_step():
	if over():
		spider_swarms.clear()
		spider_pending_second={}
		return
	var any_alive=false
	for ti in targets.size():
		if active(ti):
			any_alive=true
			break
	if not any_alive:
		if _advance_wave():return
		spider_swarms.clear()
		spider_pending_second={}
		return
	_step_spider_swarms()
	if over():return
	if zone=="chamber" and boss_variant=="" and room=="H" and active(0) and 4 in torn and boss_swap_count<2 and boss_phase==1:
		boss_swap_count+=1
		boss_swap_kind="bio" if boss_swap_kind=="mech" else "sacred"
		torn.erase(4)
		targets[0].shell=maxi(65,roundi(targets[0].max_shell*0.65))
		note("creator_swap",-1,0,boss_swap_count)
		announce("造物主自断换装 · 切换至「%s」武装！"%{"bio":"虫群","sacred":"圣骸"}[boss_swap_kind])
	_step_environment()
	if poison>0 and clock%100==0:
		poison-=1
		for i in targets.size():
			if active(i):
				apply_status(i,"blight",1)
				hit(i,targets[i].maximum*.02,-1)
	if not grafts.is_empty() and (assisted or clock>=grafts[0][1]):
		if assisted:borrow()
		else:grafts.pop_front()
	if reversed_at>=0 and clock>=reversed_at:
		reversed_at=-1
		var b_lbl:String=str(VARIANT_BOSS_META[boss_variant].counter) if (boss_variant!="" and VARIANT_BOSS_META.has(boss_variant)) else ("圣骸逆转  ·  造物主反噬" if zone=="chamber" else ("深渊反夺  ·  拟态重穿" if zone=="endless" else ("千眼灵视  ·  审判反穿" if zone=="spire" else ("沸血反抽  ·  泵臂贯穿" if zone=="furnace" else ("钟槌反震  ·  节拍逆转" if zone=="bell" else "逆转钻头  ·  贯穿反击")))))
		var b_dmg=235 if zone in ["chamber","endless"] else (195 if zone=="spire" else (175 if zone=="furnace" else (145 if zone=="bell" else 125)))
		announce(b_lbl)
		note("blast",0,0,b_dmg,b_lbl)
		var returning:bool=reverse_from_boss and room=="H" and active(0)
		reverse_from_boss=false
		hit(0,b_dmg,-1)
		if returning:combat_moment.emit("counter" if active(0) else "reversal",0,4)
	_step_boss_mechanics()
	var scale_d=_depth_dmg_mul() if run_depth!=2 or zone=="endless" else _depth_dmg_mul()*(1.18/1.20)
	var earliest_next=clock+9999
	for i in targets.size():
		if not active(i):continue
		var t=targets[i]
		var sp=creatures[i]
		var stasis_n=int(t.get("stasis",0))
		var fw_t=trait_tier(t,"tr_fast_windup")
		var fw_bonus=float(ENEMY_TRAITS["tr_fast_windup"][1][fw_t-1]) if fw_t>0 else 0.0
		var reclaim_bonus:float=0.15 if (has_mutation("mut_pact_reclaim") and int(t.get("windup",0))>0) else 0.0
		var step_rate=roundi(100.0*maxf(0.5,1.0+fw_bonus+reclaim_bonus-0.10*stasis_n))
		t.rate_acc=int(t.get("rate_acc",0))+step_rate
		var dec=int(t.rate_acc)/100
		t.rate_acc=int(t.rate_acc)%100
		if dec<=0:continue
		# 敌方特性：共生护膜与非首领肉芽再生
		var ls_t=trait_tier(t,"tr_link_shield")
		if ls_t>0 and t.shell>0:
			t.link_sh_cd=maxi(0,int(t.get("link_sh_cd",600))-dec)
			if t.link_sh_cd==0:
				t.link_sh_cd=600
				var sh_pct=float(ENEMY_TRAITS["tr_link_shield"][1][ls_t-1])
				for j in targets.size():
					if active(j) and int(targets[j].get("row",0))==0:
						_enemy_shield(j,float(targets[j].maximum)*sh_pct)
						targets[j].shield_end=clock+400
		if not _sealed(i) and int(t.get("trait_regen_cd",0))>0 and t.shell==0 and int(t.get("stagger_cd",0))<=0:
			var r_dec=0 if (t.burn>=3 or int(t.get("blight",0))>=3) else dec
			t.trait_regen_cd=maxi(0,int(t.trait_regen_cd)-r_dec)
			if t.trait_regen_cd==0:
				t.shell=maxi(10,roundi(float(t.max_shell)*0.35))
				note("poise_regen",-1,i,t.shell,"肉芽再生 · 恢复部分甲壳")
		# 1. 处理蓄力中的招牌技
		if int(t.get("windup",0))>0:
			t.windup=maxi(0,int(t.windup)-dec)
			if t.windup==0:
				_resolve_enemy_skill(i)
				if over():return
			continue
		# 2.5 切片 3B：泵房圣母半血抓取融合时序（14 号 §3）
		if zone=="furnace" and room=="H" and i==0 and matron_fuse_state in ["waiting","grabbing"]:
			var h_idx=-1
			for hj in targets.size():
				if str(targets[hj].get("uid",""))==matron_hound_uid:
					h_idx=hj
					break
			var h_valid=(h_idx>=0 and active(h_idx) and not bool(targets[h_idx].get("swallowed",false)) and int(targets[h_idx].shell)>0)
			if not h_valid:
				matron_fuse_state="cancelled"
				matron_grab_tick=0
				announce("合法供体缺失 · 圣母不再抓取")
			elif matron_fuse_state=="waiting":
				matron_wait_cd-=dec
				if matron_wait_cd<=0:
					matron_fuse_state="grabbing"
					matron_grab_tick=200
					if next_pool>0:next_pool=maxi(next_pool,clock+260) # 抓取窗口避开地池喷发
					note("windup",-1,0,200,"圣母抓取猎犬 · 破韧或拆颚打断")
					announce("泵房圣母伸爪抓取猎犬（2.0s）· 破韧或拆颚可阻止！")
			elif matron_fuse_state=="grabbing":
				matron_grab_tick=maxi(0,matron_grab_tick-dec)
				if matron_grab_tick==0:
					var h_shell_left=int(targets[h_idx].shell)
					if transfer_limb(h_idx,0,"shoulder_socket"):
						matron_fuse_state="fused"
						matron_shoulder_jaw=true
						matron_shoulder_broken=false
						matron_shoulder_shell=h_shell_left
						announce("抓取融合完成 · 肩颚继承剩余耐久 %d！"%h_shell_left)
						note("graft",-1,0,h_shell_left,"肩颚嫁接 · 拆颚取消追咬")
					else:
						matron_fuse_state="cancelled"
		if int(t.get("stagger_cd",0))>0:
			t["stagger_cd"]=maxi(0,int(t.stagger_cd)-dec)
			if int(t.stagger_cd)==0:
				t.sk_cd=mini(int(t.sk_cd),135)
			continue
		# P2 濒死反扑：每场至多触发一次（仅精英或双部位哨兵，生命首次 ≤25%，不抢合击/失衡）
		if not desperation_triggered and room!="H" and not bool(t.get("summon",false)) and (sp==3 or (zone=="furnace" and sp==1 and (t.get("limbs",[]) as Array).size()>=2)):
			if t.hp>0 and t.hp*4<=t.maximum and not bool(t.get("desperation_used",false)) and int(t.get("windup",0))==0 and str(t.get("combo_group",""))=="":
				desperation_triggered=true
				t["desperation_used"]=true
				if not fight_stats.is_empty():
					fight_stats["desperation_triggered"]=int(fight_stats.get("desperation_triggered",0))+1
				_start_windup(i,190,"desperation_surge","濒死反扑 · 过载裂爆")
				continue
		if sp==3 and _limb_intact(t) and t.drag<=clock:
			t.pipe_cd=maxi(0,int(t.get("pipe_cd",0))-dec)
			if t.pipe_cd==0:
				t.pipe_cd=450 if high else 520
				for j in targets.size():
					if j!=i and active(j) and int(targets[j].get("row",0))==0:
						var blight_pen=maxf(0.4,1.0-0.12*int(targets[j].get("blight",0)))
						if targets[j].shell>0:
							_restore_enemy(j,"shell",roundi(16*blight_pen))
						if zone=="furnace":
							_restore_enemy(j,"hp",roundi(targets[j].maximum*0.07*blight_pen))
						elif zone=="bell":
							targets[j].atk_cd=maxi(15,int(targets[j].get("atk_cd",0))-45)
							targets[j].sk_cd=maxi(20,int(targets[j].get("sk_cd",0))-60)
						else:
							_enemy_shield(j,70.0)
							targets[j].shield_end=clock+350
				note("repair",i,0,16)
				announce("血泵司祭 · 心泵输血回韧" if zone=="furnace" else ("调律虫 · 修复并加速前排" if zone=="bell" else "母虫 · 血管输壳护盾"))
		# 3. 精英合击（G 房或加压房至多 1 次：双方均完好且空闲）
		if not combo_used and room=="G" and sp==3 and _limb_intact(t) and int(t.get("windup",0))==0 and clock>=360:
			var partner=-1
			for pj in targets.size():
				if pj!=i and active(pj) and int(targets[pj].get("row",0))==0 and _limb_intact(targets[pj]) and int(targets[pj].get("windup",0))==0 and int(targets[pj].get("stagger_cd",0))==0:
					partner=pj
					break
			if partner>=0:
				var c_label=species_name(sp)+"点名"+species_name(creatures[partner])+" · 合击"
				start_coordinated_combo(i,[i,partner],210,c_label)
				continue
		# 3.5 招牌技 / 残躯技分离判定（doc15 §3：拆件看 limbs，不看循环韧性）
		var part_ok=_limb_intact(t)
		if room=="H" and i==0:
			# 首领双臂独立冷却（14 号规则：取消全场最多两只蓄力限制，改为先排命中时刻再发预警）
			if 4 not in torn:
				t.sk_cd=maxi(0,int(t.get("sk_cd",0))-dec)
				if t.sk_cd==0:
					t.sk_cd=int(t.sk_max)
					if boss_variant!="" and VARIANT_BOSS_META.has(boss_variant):
						var p4:Array=VARIANT_BOSS_META[boss_variant].p4
						_start_windup(i,int(p4[2]),str(p4[0]),str(p4[1]))
					elif zone=="chamber":_start_windup(i,230,"creator_barrage","造物主武装蓄力")
					elif zone=="endless":
						var slbl:="深渊巨臂 · 钟律裂劈" if sovereign_phase_echo=="bell" else ("深渊巨臂 · 熔渊噬劈" if sovereign_phase_echo=="furnace" else "深渊巨臂 · 灵渊裂斩")
						_start_windup(i,220,"sovereign_cleave",slbl)
					elif zone=="spire":_start_windup(i,230,"priest_eyes","千眼冠凝视蓄力")
					elif zone=="furnace":_start_windup(i,230,"mother_pump","沸血泵臂蓄力")
					elif zone=="bell":_start_windup(i,240,"overseer_hammer","肋骨钟槌蓄力")
					else:_start_windup(i,250,"warden_drill","暴胀巨钻蓄力")
					continue
			if 5 not in torn:
				t.sk2_cd=maxi(0,int(t.get("sk2_cd",0))-dec)
				if t.sk2_cd==0:
					t.sk2_cd=920 if zone=="reef" else 820
					if boss_variant!="" and VARIANT_BOSS_META.has(boss_variant):
						var p5:Array=VARIANT_BOSS_META[boss_variant].p5
						_start_windup(i,int(p5[2]),str(p5[0]),str(p5[1]))
					elif zone=="chamber":_start_windup(i,200,"creator_heart","黄金律心护膜")
					elif zone=="endless":_start_windup(i,200,"sovereign_core_pulse","深渊核 · 虚空虹吸")
					elif zone=="spire":_start_windup(i,200,"priest_lung","孢子肺喷发蓄力")
					elif zone=="furnace":_start_windup(i,200,"mother_furnace","焚炉心囊喷发")
					elif zone=="bell":_start_windup(i,180,"overseer_plate","发条胸甲过载")
					else:_start_windup(i,180,"warden_shield","折跃闸盾举盾")
					continue
		elif part_ok and not bool(t.get("summon",false)):
			if zone=="furnace" and sp==1 and (t.get("limbs",[]) as Array).size()>=2:
				var d_arm_ok:=_socket_intact(t,"arm_socket")
				var d_jaw_ok:=_socket_intact(t,"shoulder_socket")
				if d_arm_ok:
					t.sk_cd=maxi(0,int(t.get("sk_cd",0))-dec)
					if t.sk_cd==0:
						t.sk_cd=int(t.sk_max)
						_start_windup(i,190,"arc_blade","高压血弧")
						continue
				if d_jaw_ok:
					if int(t.get("sk2_cd",0))<=0:t.sk2_cd=240
					t.sk2_cd=maxi(0,int(t.get("sk2_cd",240))-dec)
					if t.sk2_cd==0:
						t.sk2_cd=600
						_start_windup(i,175,"sentinel_shoulder_bite","肩颚追咬")
						continue
			else:
				t.sk_cd=maxi(0,int(t.get("sk_cd",0))-dec)
				if t.sk_cd==0:
					t.sk_cd=int(t.sk_max)
					if zone=="chamber":
						match sp:
							0:_start_windup(i,170,"chamber_wing","炽光翼刃")
							1:_start_windup(i,190,"chamber_gear","黄金枢轮")
							2:_start_windup(i,190,"chamber_mimic","拟态破绽")
							3:_start_windup(i,200,"chamber_law","圣骸律印")
					elif zone=="endless":
						match sp:
							0:_start_windup(i,170,"endless_rend","畸骨锋刃")
							1:_start_windup(i,190,"endless_bastion","重铸甲壳")
							2:_start_windup(i,190,"endless_blight","孢血腺囊")
							3:_start_windup(i,200,"endless_verdict","契约审讯")
					elif zone=="spire":
						match sp:
							0:_start_windup(i,170,"spire_guard","菌丝凝盾")
							1:_start_windup(i,190,"abyss_shock","深海电触")
							2:_start_windup(i,190,"bone_rite","圣骨审判")
							3:_start_windup(i,200,"mycelium_link","神经腐雾")
					elif zone=="furnace":
						match sp:
							0:_start_windup(i,170,"hound_bite","撕喉狂咬")
							1:_start_windup(i,190,"arc_blade","高压血弧")
							2:
								if has_active_spider_swarm():
									t.sk_cd=60
								else:
									_start_windup(i,200,"spider_swarm","震囊落虱")
							3:_start_windup(i,190,"pump_curse","血咒献祭")
					elif zone=="reef":
						match sp:
							0:_start_windup(i,180,"double_slash","交叉双镰")
							1:
								var has_hive=false
								for hl in t.get("limbs",[]):
									if str(hl.get("limb_part",""))=="back_hive" and not bool(hl.get("broken",false)):
										has_hive=true
								if has_hive:_start_windup(i,190,"hive_volley","六联微弹齐射")
								else:_start_windup(i,160,"crab_shell","蜕壳凝膜")
							2:_start_windup(i,200,"toad_mist","鼓囊腐雾")
							3:
								if targets.size()<MAX_ENTITIES:_start_windup(i,210,"brood_hatch","催卵吐虱")
					else:
						match sp:
							0:_start_windup(i,160,"gear_shield","发条联盾")
							1:_start_windup(i,210,"hammer_crush","蓄压裂膜锤")
							2:_start_windup(i,190,"vulture_dive","掠血俯冲")
							3:_start_windup(i,190,"tuner_pulse","高频共振")
					continue
		elif exp_residual_enabled and not (room=="H" and i==0) and not bool(t.get("summon",false)):
			t.sk_cd=maxi(0,int(t.get("sk_cd",0))-dec)
			if t.sk_cd==0:
				t.sk_cd=420
				_start_residual_windup(i)
				continue
		# 4. 独立普攻节拍
		t.atk_cd=maxi(0,int(t.get("atk_cd",0))-dec)
		earliest_next=mini(earliest_next,clock+int(t.atk_cd))
		if t.atk_cd==0:
			t.atk_cd=int(t.atk_max)
			if (zone=="bell" or zone=="furnace") and sp==2:
				# 骨翼秃鹫 / 蛛皇母机：三段轻击（专破单次蜕壳）
				for _k in 3:_deliver_enemy_attack((1.55 if zone=="furnace" else 1.35)*scale_d,true,1.0,false,species_name(sp)+" · 三连击")
			else:
				var base_hit:float
				if bool(t.get("summon",false)):base_hit=4.2 if zone in ["chamber","endless"] else (3.8 if zone=="spire" else (3.6 if zone=="furnace" else 3.0))
				elif zone in ["chamber","endless"]:base_hit=[5.5,6.0,4.8,5.2,9.8][sp]
				elif zone=="spire":base_hit=[5.0,5.6,4.4,4.8,9.2][sp]
				elif zone=="furnace":base_hit=[4.6,5.2,4.0,4.5,8.8][sp]
				elif zone=="bell":base_hit=[3.8,4.6,3.4,3.8,7.8][sp]
				else:base_hit=[3.0,3.6,2.8,3.6,6.8][sp]
				if exp_ward_break_mode=="heavy_fragile_front_atk" and not bool(t.get("summon",false)) and sp in [0,1]:
					if zone=="reef":base_hit=[4.5,5.0][sp]
					elif zone=="bell":base_hit=[5.2,6.0][sp]
					elif zone=="furnace":base_hit=[5.8,6.5][sp]
				if sp in [0,1,2] and t.shell==0:base_hit*=0.72
				var wc_t=trait_tier(t,"tr_ward_crush")
				var wm=1.0+(float(ENEMY_TRAITS["tr_ward_crush"][1][wc_t-1]) if wc_t>0 else 0.0)
				_deliver_enemy_attack(base_hit*scale_d*float(t.get("frenzy_mul",1.0)),false,wm,false,species_name(sp)+" · 普攻")
				var rs_t=trait_tier(t,"tr_rot_suppress")
				if rs_t>0:apply_player_status("blight",int(ENEMY_TRAITS["tr_rot_suppress"][1][rs_t-1]),350)
				if zone=="reef" and sp==2:apply_player_status("blight",1,400)
			if over():return
	next_hit=earliest_next

var vine_empower:bool=false

func perform(slot,ctx,stored=0,joined=false):
	var old:=review.casting if review!=null else -1
	if review!=null:review.casting=slot
	_perform_reef(slot,ctx,stored,joined)
	if review!=null:review.casting=old

func _perform_reef(slot,ctx,stored,joined):
	var landing:int=rear() if slot in [1,5] else -1
	super.perform(slot,ctx,stored,joined)
	var sub=str(effects[slot].get("sub_action","")) if effects.has(slot) else ""
	if slot==0 and vine_empower:
		vine_empower=false
		var ev=victim()
		if active(ev):
			announce("导弹藤蓄锋  ·  主臂强化 +12")
			hit(ev,12,0)
			culture_effect.emit("vine_empower",0,ev,1)
	if slot==0 and (sample==0 or sub=="retract_bleed"):
		announce("收钻  ·  血镰追加切割")
		mark(victim(),false,2)
		hit(victim(),14,0)
	if slot==0 and sub=="devour_bone":
		var v=victim()
		if active(v) and targets[v].hp*10<=targets[v].maximum*4:
			announce("噬岩螺旋颚  ·  活吞吐骨炮")
			hit(v,36,0)
			culture_effect.emit(sub,0,v,1)
	if slot in [0,4] and sub=="seeker_curve":
		var rt=rear()
		if not active(rt):rt=victim()
		if active(rt):
			announce("寻神钻  ·  折拐追击")
			hit(rt,18,slot)
			var umb:String=str(effects[slot].get("appearance",{}).get("umbilical","")) if effects.has(slot) and effects[slot].get("appearance",{}) is Dictionary else ""
			match umb:
				"burn":mark(rt,true,2)
				"bleed":mark(rt,false,2)
				"blight":apply_status(rt,"blight",2)
				"rite":apply_status(rt,"brand_judge")
				"break":
					if targets[rt].shell>0:
						hit(rt,0,slot,null,14)
				"block":
					add_ward(8.0,"seeker_curve",350,0.0,false)
				_:
					targets[rt].marked=maxi(int(targets[rt].get("marked",0)),clock+250)
	if slot==1 and sub=="missile_vine":
		var mv=landing if active(landing) else victim()
		if active(mv):
			announce("追猎导弹藤  ·  微弹齐射与主臂蓄锋")
			hit(mv,9,1)
			var shots:=1
			if active(mv):
				hit(mv,9,1)
				shots+=1
			culture_effect.emit(sub,1,mv,shots)
			pulse.emit("rocket",1,mv,shots,"追猎导弹藤")
			vine_empower=true
			if cd.size()>0 and cd[0]>0:
				cd[0]=maxi(0,int(cd[0])-80)
	if slot==5 and (sample==2 or sub=="mist_leap"):
		announce("雾囊跳足  ·  腐蚀雾抑修")
		var v5=landing
		var v_row:int=_row(v5) if v5>=0 and v5<targets.size() else 0
		for ti in targets.size():
			if active(ti) and int(targets[ti].get("row",0))==v_row:
				apply_status(ti,"blight",2)
				targets[ti].weak=maxi(int(targets[ti].get("weak",0)),clock+330)
