extends RefCounted
# Time in centiseconds. Slot order: main, off, torso, head, back, legs.
# 升级承接 docs/08：分层数值护膜、统一 6 减益 / 5 增益状态、定点超频/麻痹、二阶段循环韧性、阵营变体与基因种子。
signal pulse(kind, src, dst, value, message)

const WardLayers = preload("res://ward_layers.gd")
const Registry = preload("res://organ_registry.gd")
const NAMES=["暴胀肉钻臂","血镰螳臂","折跃锯齿盾","贪食触手群","双联高压锅炉","寄生母巢胸腔","复眼狙击颅冠","六联发条蜂巢","弹簧撞桩腿","筋腱蛙足"]
const SHORT=["肉钻","血镰","锯盾","触手","锅炉","母巢","复眼","蜂巢","撞桩","蛙足"]
const CD=[350,200,450,400,600,550,450,500,400,420]
const CLAW_CD:=130
const CLAW_DMG:=17
const CLAW_FORCE:=14
const FIRE=[0,2,4,6,7,8]
const BROOD=[1,3,5,6,7,9]
const BURN=[0,4,7,8]
const MECH=[0,2,4,7,8]
const NORMAL=0
const RESET=1
const FREE=2
const MAX_HP=1390
const DMG_TAKEN_CAP=0.80
const DMG_DEALT_CAP=1.00
const HASTE_CAP=1.50
# 10 号 §4.4：完整 18 张深渊代谢畸变卡
const MUTATION_POOL=[
	{"id":"mut_ember_spill","name":"过热外泄","slot_type":"catalyst","tag":"burn","desc":"引爆灼烧时随机给1件非火未就绪器官 -1.2s CD，焦封延长 +1.5s","drawback":""},
	{"id":"mut_blood_siphon","name":"血月反刍","slot_type":"catalyst","tag":"bleed","desc":"触发 5/8 层血月时获 14 点护膜，下次主臂附加 1 层脆化","drawback":""},
	{"id":"mut_spore_bloom","name":"腐毯蔓生","slot_type":"catalyst","tag":"blight","desc":"≥3层孢蚀目标每秒额外受 4 伤；带孢蚀阵亡 +1 养料并回 4% 血","drawback":""},
	{"id":"mut_stasis_snap","name":"神经折跃","slot_type":"catalyst","tag":"stasis","desc":"触发 5 层麻痹痉挛或打断红条时，全槽获 2.5s 1.25×超频并延后敌方全体读条 0.6s","drawback":""},
	{"id":"mut_ward_echo","name":"铸膜余震","slot_type":"catalyst","tag":"ward","desc":"生成护膜或消费圣膏时，向前排震荡造成 18 伤与 20 破韧（每 2.0s 限 1 次）","drawback":""},
	{"id":"mut_sync_surge","name":"同步谐振","slot_type":"catalyst","tag":"sync","desc":"触发同步合招或超频态自然出手时，伤害与破韧 +25% 并额外 +6 压力","drawback":""},
	{"id":"mut_graft_surge","name":"神经过载接驳","slot_type":"tactic","tag":"","desc":"借招威力 +45%，使用借招获 18 护膜并令主臂 -1.0s CD","drawback":""},
	{"id":"mut_shell_shatter","name":"裂甲穿透","slot_type":"tactic","tag":"","desc":"自然出手破韧 +30%；每波首次破甲令副臂立刻就绪","drawback":""},
	{"id":"mut_molt_reflex","name":"应急蜕皮","slot_type":"tactic","tag":"","desc":"每波开场获 1 层蜕壳；首次跌破 35% 血补 1 层蜕壳与 12 护膜","drawback":""},
	{"id":"mut_backrow_pierce","name":"跨排穿刺","slot_type":"tactic","tag":"","desc":"前排掩护减伤减半（30%→15%）；自然出手命中后排使其当前读条延后 0.3s","drawback":""},
	{"id":"mut_field_suture","name":"战地缝合","slot_type":"tactic","tag":"","desc":"每波胜利回 8% 血，按修正后实际溢出转下波/下房开场护膜（最多 20，不计入圣膏）","drawback":""},
	{"id":"mut_poise_execute","name":"破口处刑","slot_type":"tactic","tag":"","desc":"对瘫痪/破口/破甲敌人直伤 +25%（计入易伤上限）；过房保留 50% 剩余护膜","drawback":""},
	{"id":"mut_pact_overload","name":"三箍失控契约","slot_type":"pact","tag":"","desc":"暴走阈值降至 80，暴走期间直伤 +20%","drawback":"暴走期每秒自损 1.5% 生命，泄压时间 +0.8s"},
	{"id":"mut_pact_greed","name":"贪婪解剖契约","slot_type":"pact","tag":"","desc":"完整件掉率 ×1.25，样本 +1，段尾营养液 +4","drawback":"精英与首领甲壳韧性 +20%"},
	{"id":"mut_pact_bloodclock","name":"血泵换时契约","slot_type":"pact","tag":"","desc":"全身 6 槽常驻 +15% 自然冷却流速（计入 1.50× 上限）","drawback":"立即扣除 15% 当前生命（至少留 1 血），本趟回复效率 -25%"},
	{"id":"mut_pact_incubate","name":"高压催育契约","slot_type":"pact","tag":"","desc":"每波胜利与首领里程碑胚胎进度 ×1.5，脐带塑形只需 2 波","drawback":"后续所有敌方攻击伤害 +18%"},
	{"id":"mut_pact_glass","name":"脆骨重锤契约","slot_type":"pact","tag":"","desc":"自然出手伤害 +35%、破韧 +25%","drawback":"护膜上限降至 80%，禁用上房护膜结转"},
	{"id":"mut_pact_reclaim","name":"疯癫夺肢契约","slot_type":"pact","tag":"","desc":"破拆敌方任意部位后，借招卡自动额外保留 1 次强化余震释放","drawback":"无法获得蜕壳次挡，敌方招牌技读条速度 +15%"},
]

var ids=[]
var cd=[]
var cd_acc=[0,0,0,0,0,0]
var last=[-100,-100,-100,-100,-100,-100]
var due=[-1,-1,-1,-1,-1,-1]
var pending=[null,null,null,null,null,null]
var stats=[]
var clock=0
var serial=0
var requests=[]
var flights=[]
var history=[]
var casts=[]
var natural_this_step=[]
var linked=true
var broadcast_enabled=true
var sync=true
var offset=0
var focus=0
var targets=[]
var dummy=false
var max_hp=100
var hp=100
var pressure=0
var until=0
var eggs=0
var barrier=null
var shield_end=0
var next_hit=530
var next_heal=400
var primed_fire=false
var broken=0
var broadcasts=0
var combos=0
var hits=0
var peak=0
var streak=0
var last_hit=-200
var dealt=0
var seed_rng=RandomNumberGenerator.new()
var effects={}
var manual_focus=false
var extra_hits=[]
var hunger=[0,0]
var pressure_fraction=0
var boiler_bonus=0

# --- docs/08 新增：分层护膜、我方 5 增益/筹码、基因种子与防膨胀参数 ---
var ward_ledger:Array=[]
var ward:float=0.0
var ward_cap_ratio:float=1.5
var ward_passive_dr:float=0.0
var max_hops:int=4
var molt_stacks:int=0
var molted:bool=false
var overclock_end:int=0
var overclock_rate:float=1.0
var base_haste_bonus:float=0.0
var frenzy:int=0
var frenzy_end:int=0
var ichor:float=0.0
var ichor_enabled:bool=false
var echo_marks:int=0
var player_statuses:Dictionary={} # 敌方施加给主角的减益：bleed/blight/burn/fragile
var gene_seeds:Dictionary={"frame":"","dermal":"","gland":""}
var heart:String="heart_embryo"
var pustules:int=0
var pustule_timer:int=0
var furnace_gland_used:bool=false
var frenzy_heart_used:bool=false
var resonance_triggers:Dictionary={}
var active_mutations:Array=[]
var mut_next_main_fragile:bool=false
var mut_shell_shatter_used:bool=false
var exp_heal_mode:String="off" # "off" | "dr_source" | "partial_ward"
var heal_source_ticks:Dictionary={}
var mut_molt_low_used:bool=false
var mut_ember_used_roots:Dictionary={}
var mut_ward_echo_cd_until:int=0
var mut_ward_echo_busy:bool=false
var mut_sync_surge_active:bool=false
var mut_backrow_delay_roots:Dictionary={}
var mut_bloodclock_applied:bool=false
var self_dmg_total:float=0.0
var relic_tiers:Dictionary={} # 全身唯一取高稀缺威能
var payback_end:int=0
var porcelain_timer:int=200
var mimic_stacks:int=0
var neural_intercept_bonus:bool=false
var locked_slots:Dictionary={}
var skeleton:String="humanoid"
var auto_policy:Dictionary={}
var wait_start:Array=[-1,-1,-1,-1,-1,-1]
var passive_cd:Array=[0,0,0,0,0,0]
var crab_shell=null
var saw_fallback_count:int=0
var last_damage_clock:int=0
var emergency_claw_cd:int=300
var snare=null
var gill_exhale:bool=false
var balance_bank:int=0
var prism_end:int=0
var siphon_queue:Array=[]
var anchor_watch_end:int=0
var anchor_triggered:bool=false
var blood_gun_right:bool=false
var pain_heart_shock_cd:int=0
var cocoon_end:int=0
var cocoon_broken:bool=false
var pain_hood_end:int=0
var pain_hood_max_loss:int=0
var pain_hood_src:int=-1
var suture_borrow_end:int=0
var suture_borrow_used:bool=false
var hot_zone_row:int=-1
var hot_zone_end:int=0
var hot_zone_moved:Dictionary={}
var spider_corpses:int=0
var spider_chip_used:Dictionary={}
var ember_fuses:Array=[] # [{"target":idx,"end":clock,"src_id":cast_id}]
var recoil_attack_count:int=0
var reaction_busy:bool=false
var lung_ward_end:int=0
var lung_burst_done:bool=false
var last_borrow_shape:String="" # "" | "single" | "pierce" | "scatter" | "utility"
var jelly_pulses:Array=[] # [clock_at, ...]
var sucker_ticks:Array=[] # [{"at":clock,"target":idx,"ctx":ctx}]
var frost_rail_end:int=0
var frost_rail_moved:Dictionary={}
var frost_rail_primary:int=-1
var mycelial_extended:Dictionary={}
var mirror_lock_cast:int=-1
var mirror_accum_dmg:float=0.0
var mirror_src_enemy:int=-1
var mirror_weak_cd:int=0
var mirror_weak_seen:Dictionary={}
var decoy_end:int=0
var decoy_used:bool=false
var shunt_end:int=0
var shunt_used:bool=false
var shunt_target_slot:int=-1
var nail_target:int=-1
var nail_end:int=0
var nail_intercepted:bool=false
var pilgrim_kick_at:int=0
var pilgrim_ward_hit:bool=false
var eye_wheel_beam_cd:int=0
var fission_fallback_count:int=0
var incubator_has_embryo:bool=false
var incubator_hatch_blast:bool=false

const EFFECT_NAMES={
	"return_rend":"收钻撕裂","pierce_burn_3":"贯穿灼烧",
	"guard_push":"格挡反推","guard_saw":"格挡弹锯",
	"break_to_back":"破拆齐射","burn_tag_haste":"余烬提速",
	"guard_head_ready":"格挡锁头","saw_vuln":"锯创易伤",
	"irritable":"暴躁","jealous":"嫉妒",
	"twin":"双生","regrowth":"逆生长","hunger":"饥饿",
	"payback":"复仇","shatter_ward":"碎膜反爆","ember_echo":"余烬回响","overflow":"溢流",
	"brass_order":"修会异化","brood_hive":"母群异化","heretic_lab":"渎神堕化",
	"bone_court":"圣庭异化","rot_garden":"腐生异化","deep_abyss":"深海异化",
	"relic_ichor_leech":"圣膏回流","relic_neural_steal":"神经窃取","relic_dual_port":"双口适配",
}

func _init(parts=FIRE, wires=true, paired=true, first_delay=0, training=0, allow_broadcast=true, loadout={}, seeds={}, heart_id:String="heart_embryo"):
	broadcast_enabled=allow_broadcast
	ids=parts.duplicate()
	linked=wires
	sync=paired
	offset=first_delay
	dummy=training>0
	seed_rng.seed=42
	for s in ids.size():
		var trig:=slot_trigger(s)
		cd.append(0 if trig in ["reaction","passive","progress"] else slot_cd_max(s))
		stats.append([0,0,0])
	if ids.size()>0 and int(ids[0])>=0 and slot_trigger(0)=="active":
		cd[0]+=offset
	relic_tiers.clear()
	for slot in loadout:
		if slot<0 or slot>=ids.size() or int(ids[slot])<0 or int(ids[slot])!=loadout[slot].part:continue
		effects[slot]=loadout[slot].duplicate()
		if str(effects[slot].get("instinct",""))=="irritable":cd[slot]=0
		var rp=str(effects[slot].get("relic_power",""))
		var rt=int(effects[slot].get("relic_tier",0))
		if rp!="" and rt>0:
			relic_tiers[rp]=maxi(int(relic_tiers.get(rp,0)),rt)
		if str(effects[slot].get("faction_variant",""))=="bone_court":
			ichor_enabled=true
	apply_gene_seeds(seeds)
	heart=heart_id if heart_id!="" else "heart_embryo"
	if heart=="heart_ichor" or gene_seeds.dermal=="seed_sacred_porcelain" or int(relic_tiers.get("relic_ichor_leech",0))>0 or int(ids[1])==21 or int(ids[2])==31:
		ichor_enabled=true
	if int(relic_tiers.get("relic_dual_port",0))>0:
		max_hops+=2 if int(relic_tiers["relic_dual_port"])>=3 else 1
	for i in (training if dummy else 2):
		targets.append(unit(1000000 if dummy else (MAX_HP if i==0 else 55)))

func apply_gene_seeds(seeds:Dictionary):
	gene_seeds={"frame":str(seeds.get("frame","")),"dermal":str(seeds.get("dermal","")),"gland":str(seeds.get("gland",""))}
	max_hp=100
	ward_cap_ratio=1.5
	ward_passive_dr=0.0
	base_haste_bonus=0.0
	max_hops=4
	pustules=0
	pustule_timer=0
	if gene_seeds.frame=="seed_ossmodula":
		max_hp=130
		ward_cap_ratio=1.8
	elif gene_seeds.frame=="seed_chitin_limb":
		max_hp=85
		base_haste_bonus=0.08
	if gene_seeds.dermal=="seed_pustule_sac":
		pustules=4
		pustule_timer=600
	elif gene_seeds.dermal=="seed_black_carapace":
		ward_passive_dr=0.12
		max_hops=5
	hp=max_hp

func unit(life):
	return {
		"hp":life,"maximum":life,
		"burn":0,"blood":0,"fire_end":0,"bleed_end":0,
		"blight":0,"blight_end":0,
		"stasis":0,"stasis_end":0,
		"frost":0,"frost_end":0,"freeze_end":0,"freeze_cd_end":0,"ice_crack_end":0,
		"fragile":0,"fragile_end":0,
		"brand_judge":0.0,"brand_judge_end":0,
		"brand_hex":0.0,"brand_hex_end":0,
		"marked":0,"weak":0,"mech_vuln":0,"drag":0,"respawn":0,
		"shell":60,"max_shell":60,"shell_stage":1,"cyclic_poise":false,"shell_dr":0.0,"broken_end":0,
		"row":0,"shield":0.0,"shield_end":0,
	}

func over():
	return not dummy and (hp<=0 or targets[0].hp<=0)

func has_mutation(mid:String)->bool:
	return mid in active_mutations

func add_molt(n:int=1)->bool:
	if has_mutation("mut_pact_reclaim"):
		molt_stacks=0
		molted=false
		return false
	molt_stacks=mini(2,molt_stacks+n)
	molted=molt_stacks>0
	return true

func apply_mutations(mut_ids:Array):
	active_mutations.clear()
	for m in mut_ids:
		var s=str(m)
		if s!="" and s not in active_mutations:
			active_mutations.append(s)
	mut_next_main_fragile=false
	mut_shell_shatter_used=false
	mut_molt_low_used=false
	mut_ember_used_roots.clear()
	mut_ward_echo_cd_until=0
	mut_ward_echo_busy=false
	mut_sync_surge_active=false
	mut_backrow_delay_roots.clear()
	if has_mutation("mut_pact_glass"):
		ward_cap_ratio=0.80
	if has_mutation("mut_pact_bloodclock") and not mut_bloodclock_applied:
		base_haste_bonus+=0.15
		mut_bloodclock_applied=true
	if has_mutation("mut_pact_reclaim"):
		molt_stacks=0
		molted=false
	if has_mutation("mut_molt_reflex"):
		add_molt(1)

static func mutation_def(mid:String)->Dictionary:
	for d in MUTATION_POOL:
		if str(d.id)==mid:return d
	return {}

func _record_resonance(badge_id:String):
	var cur:Dictionary=resonance_triggers.get(badge_id,{"count":0,"last_tick":-9999})
	cur["count"]=int(cur.get("count",0))+1
	cur["last_tick"]=clock
	resonance_triggers[badge_id]=cur

static func _has_variant(p_effects:Dictionary, vname:String)->bool:
	for k in p_effects:
		if str(p_effects[k].get("faction_variant",""))==vname:return true
	return false

static func _has_innate(p_effects:Dictionary, iname:String)->bool:
	for k in p_effects:
		if str(p_effects[k].get("innate",""))==iname:return true
	return false

static func _any_tag(p_ids:Array, tag:String)->bool:
	for pid in p_ids:
		if int(pid)>=0 and Registry.has_tag(int(pid), tag):
			return true
	return false

static func compute_resonances(p_ids:Array, p_effects:Dictionary={}, p_heart:String="heart_embryo", p_seeds:Dictionary={}, p_linked:bool=true, p_sync:bool=true)->Array:
	var s0=int(p_ids[0]) if p_ids.size()>0 else -1
	var s1=int(p_ids[1]) if p_ids.size()>1 else -1
	var s2=int(p_ids[2]) if p_ids.size()>2 else -1
	var s3=int(p_ids[3]) if p_ids.size()>3 else -1
	var s4=int(p_ids[4]) if p_ids.size()>4 else -1
	var s5=int(p_ids[5]) if p_ids.size()>5 else -1
	var dermal=str(p_seeds.get("dermal",""))
	var gland=str(p_seeds.get("gland",""))
	var out:Array=[]

	# === 一、五大跨系异化共鸣 ===
	var bf_src=(s0==1 or s1==3 or s2==5 or _any_tag(p_ids,"bleed") or _any_tag(p_ids,"brood") or _any_tag(p_ids,"blight") or _any_tag(p_ids,"frenzy") or _has_variant(p_effects,"brood_hive") or _has_variant(p_effects,"heretic_lab"))
	var bf_dst=(s0==0 or s1==2 or s2==4 or s4==7 or _any_tag(p_ids,"mech") or _any_tag(p_ids,"burn") or _has_variant(p_effects,"brass_order"))
	var bf_st="active" if (p_linked and bf_src and bf_dst) else ("near" if ((bf_src and bf_dst and not p_linked) or (bf_src!=bf_dst)) else "off")
	var bf_hint="管路断开，接通管路即可点亮" if (bf_src and bf_dst and not p_linked) else ("缺血肉/虫族触发件" if bf_dst else "缺机巧接收端")
	out.append({"id":"blood_fuel","category":"cross","name":"血燃驱动","state":bf_st,"missing_hint":"" if bf_st=="active" else bf_hint,"color":Color("ff7f45")})

	var go_src=(s2==4 or s1==2 or p_heart=="heart_brass" or _any_tag(p_ids,"mech") or _any_tag(p_ids,"overclock") or _has_variant(p_effects,"brass_order"))
	var go_dst=(s0==1 or s1==3 or s2==5 or s5==9 or _any_tag(p_ids,"bleed") or _any_tag(p_ids,"brood") or _any_tag(p_ids,"blight") or _any_tag(p_ids,"summon") or _has_variant(p_effects,"brood_hive") or _has_variant(p_effects,"rot_garden"))
	var go_st="active" if (p_linked and go_src and go_dst) else ("near" if ((go_src and go_dst and not p_linked) or (go_src!=go_dst)) else "off")
	var go_hint="管路断开，接通管路即可点亮" if (go_src and go_dst and not p_linked) else ("缺机巧超频源" if go_dst else "缺血肉/虫族下游")
	out.append({"id":"gear_overclock","category":"cross","name":"齿轮超频","state":go_st,"missing_hint":"" if go_st=="active" else go_hint,"color":Color("64d9ff")})

	var bb_src=(s5==9 or _any_tag(p_ids,"blight") or _has_variant(p_effects,"rot_garden") or dermal=="seed_pustule_sac" or p_heart=="heart_rot")
	var bb_dst=(s2==4 or _any_tag(p_ids,"detonate_burn") or _any_tag(p_ids,"consume_burn"))
	var bb_st="active" if (bb_src and bb_dst) else ("near" if (bb_src or bb_dst) else "off")
	var bb_hint="缺孢蚀供给(蛙足/腐生/脓球)" if bb_dst else "缺锅炉引爆出口"
	out.append({"id":"blight_burn","category":"cross","name":"毒火爆燃","state":bb_st,"missing_hint":"" if bb_st=="active" else bb_hint,"color":Color("c4ec84")})

	var ib_src=(s0==1 or _any_tag(p_ids,"bleed") or _any_tag(p_ids,"self_dmg") or _has_variant(p_effects,"heretic_lab") or p_heart=="heart_frenzy")
	var ib_dst=(p_heart=="heart_ichor" or _any_tag(p_ids,"ichor") or _any_tag(p_ids,"brand_judge") or _has_variant(p_effects,"bone_court") or dermal=="seed_sacred_porcelain")
	var ib_st="active" if (ib_src and ib_dst) else ("near" if (ib_src or ib_dst) else "off")
	var ib_hint="缺流血/自损源(血镰/渎神)" if ib_dst else "缺圣膏载体(圣心/圣庭/圣瓷)"
	out.append({"id":"ichor_blood","category":"cross","name":"净血祝圣","state":ib_st,"missing_hint":"" if ib_st=="active" else ib_hint,"color":Color("f4d47c")})

	var ni_src=(s5==9 or _any_tag(p_ids,"stasis") or _any_tag(p_ids,"arc") or _any_tag(p_ids,"blight") or _has_variant(p_effects,"deep_abyss") or _has_variant(p_effects,"rot_garden") or dermal=="seed_pustule_sac")
	var ni_dst=(s0==0 or s3==6 or _any_tag(p_ids,"heavy_break") or _any_tag(p_ids,"mark") or p_heart=="heart_abyss")
	var ni_st="active" if (ni_src and ni_dst) else ("near" if (ni_src or ni_dst) else "off")
	var ni_hint="缺麻痹/孢蚀供给" if ni_dst else "缺高频破拆(肉钻/复眼)"
	out.append({"id":"neural_intercept","category":"cross","name":"神经截停","state":ni_st,"missing_hint":"" if ni_st=="active" else ni_hint,"color":Color("7fb8ff")})

	# === 二、四大核心引擎闭环 ===
	var lb_src=(s0==0 or s4==7 or _any_tag(p_ids,"burn") or _has_variant(p_effects,"brass_order"))
	var lb_dst=(s2==4 or _any_tag(p_ids,"detonate_burn") or _any_tag(p_ids,"consume_burn"))
	var lb_st="active" if (lb_src and lb_dst) else ("near" if (lb_src or lb_dst) else "off")
	out.append({"id":"loop_boiler","category":"loop","name":"熔炉引爆环","state":lb_st,"missing_hint":"" if lb_st=="active" else ("缺铺火源(肉钻/蜂巢)" if lb_dst else "缺锅炉引爆"),"color":Color("ff9d4a")})

	var has_retract=(p_effects.has(0) and str(p_effects[0].get("branch",""))=="return_rend")
	var bl_src=(s1==3 or s0==1 or _any_tag(p_ids,"bleed") or has_retract)
	var bl_dst=(s0==1 or _any_tag(p_ids,"reap") or _any_tag(p_ids,"consume_bleed"))
	var bl_st="active" if (bl_src and bl_dst) else ("near" if (bl_src or bl_dst) else "off")
	out.append({"id":"loop_blood","category":"loop","name":"血月收割环","state":bl_st,"missing_hint":"" if bl_st=="active" else ("缺高效叠血源" if bl_dst else "缺血镰螳臂收割"),"color":Color("f07186")})

	var br_src=(s0==1 or s1==3 or _any_tag(p_ids,"produce_nutrient") or _any_tag(p_ids,"brood") or _has_variant(p_effects,"brood_hive") or gland=="seed_shoulder_maw")
	var br_dst=(s2==5 or _any_tag(p_ids,"consume_nutrient") or _any_tag(p_ids,"summon"))
	var br_st="active" if (br_src and br_dst) else ("near" if (br_src or br_dst) else "off")
	out.append({"id":"loop_brood","category":"loop","name":"虫潮吞噬环","state":br_st,"missing_hint":"" if br_st=="active" else ("缺养料产出源" if br_dst else "缺寄生母巢胸腔"),"color":Color("d2b578")})

	var lw_src=(s1==2 or _any_tag(p_ids,"ward") or _any_tag(p_ids,"ichor") or _has_variant(p_effects,"bone_court") or dermal=="seed_sacred_porcelain")
	var lw_dst=(s1==2 or _any_tag(p_ids,"counter") or _any_tag(p_ids,"ward_synergy") or _any_tag(p_ids,"molt") or _any_tag(p_ids,"reflect") or _has_innate(p_effects,"shatter_ward") or _has_innate(p_effects,"payback") or p_heart=="heart_ichor")
	var lw_st="active" if (lw_src and lw_dst) else ("near" if (lw_src or lw_dst) else "off")
	out.append({"id":"loop_ward","category":"loop","name":"厚膜反打环","state":lw_st,"missing_hint":"" if lw_st=="active" else ("缺护膜生成件" if lw_dst else "缺护膜反打出口"),"color":Color("78e6d5")})

	# === 三、双件同步共振 ===
	var is_pair=((s0==0 and s5==8) or (s0==1 and s5==9))
	var sp_name="跃月斩" if (s0==1 and s5==9) else "地狱贯地钻"
	var sp_st="active" if (is_pair and p_sync) else ("near" if is_pair else "off")
	out.append({"id":"sync_pair","category":"sync","name":sp_name,"state":sp_st,"missing_hint":"" if sp_st=="active" else ("开启同步共振即可点亮" if is_pair else "需肉钻+撞桩或血镰+蛙足"),"color":Color("ffd97a")})

	# === 四、17 号方案三条元素/生态反应共鸣 ===
	var ts_src=_any_tag(p_ids,"frost")
	var ts_dst=(_any_tag(p_ids,"burn") or _any_tag(p_ids,"detonate_burn") or _any_tag(p_ids,"consume_burn"))
	var ts_st="active" if (ts_src and ts_dst) else ("near" if (ts_src or ts_dst) else "off")
	out.append({"id":"thermal_shock","category":"reaction","name":"骤冷热爆","state":ts_st,"missing_hint":"" if ts_st=="active" else ("缺霜冻供给" if ts_dst else "缺灼烧/引爆源"),"color":Color("6ce5ff")})

	var sc_src=_any_tag(p_ids,"frost")
	var sc_dst=(_any_tag(p_ids,"stasis") or _any_tag(p_ids,"arc") or p_heart=="heart_abyss" or _has_variant(p_effects,"deep_abyss"))
	var sc_st="active" if (sc_src and sc_dst) else ("near" if (sc_src or sc_dst) else "off")
	out.append({"id":"superconduct","category":"reaction","name":"超导脆断","state":sc_st,"missing_hint":"" if sc_st=="active" else ("缺霜冻供给" if sc_dst else "缺麻痹/电弧触发"),"color":Color("9eb4ff")})

	var fr_src=(_any_tag(p_ids,"blight") or dermal=="seed_pustule_sac" or p_heart=="heart_rot" or _has_variant(p_effects,"rot_garden"))
	var fr_dst=(_any_tag(p_ids,"bleed") or _any_tag(p_ids,"reap") or _any_tag(p_ids,"consume_bleed"))
	var fr_st="active" if (fr_src and fr_dst) else ("near" if (fr_src or fr_dst) else "off")
	out.append({"id":"fester_rot","category":"reaction","name":"脓血溃烂","state":fr_st,"missing_hint":"" if fr_st=="active" else ("缺孢蚀供给" if fr_dst else "缺流血收割/耗血源"),"color":Color("b6e86b")})
	return out

func active_resonances()->Array:
	return compute_resonances(ids,effects,heart,gene_seeds,linked,sync)

func pair():
	return (ids[0]==0 and ids[5]==8) or (ids[0]==1 and ids[5]==9)

func active(i):
	return i>=0 and i<targets.size() and targets[i].hp>0

func victim():
	return focus if active(focus) else 0

func rear():
	for i in range(targets.size()-1,0,-1):
		if active(i) and int(targets[i].get("row",1 if i>0 else 0))==1:
			return i
	return 1 if active(1) else victim()

func slot_trigger(slot:int)->String:
	if slot<0 or slot>=ids.size():return "active"
	var id:=int(ids[slot])
	if id<0:return "active"
	return Registry.trigger_of(id)

func slot_active(slot:int)->bool:
	return slot>=0 and slot<ids.size() and (slot==0 or int(ids[slot])>=0)

func slot_is_active_cast(slot:int)->bool:
	return slot_active(slot) and slot_trigger(slot)=="active"

func _has_projectile_ally(exclude_slot:int=-1)->bool:
	for s in ids.size():
		if s==exclude_slot or not slot_active(s):continue
		var id:=int(ids[s])
		if id>=0 and Registry.has_tag(id,"projectile"):
			return true
	return false

func _has_damaging_active()->bool:
	for s in ids.size():
		if not slot_is_active_cast(s):continue
		var id:=int(ids[s])
		if id<0 and s==0:return true
		if id>=0 and Registry.has_tag(id,"attack"):return true
	return false

func _incoming_enemy_hit_in()->int:
	if dummy or not active(0):return 9999
	return maxi(0,next_hit-clock)

func _find_soonest_cast_to_delay(window_cs:int=50)->int:
	if dummy or not active(0):return -1
	if next_hit>clock and next_hit-clock<=window_cs:
		return 0
	return -1

func _delay_enemy_cast(idx:int, delta_cs:int)->bool:
	if not active(idx):return false
	if idx==0 and next_hit>clock:
		next_hit+=delta_cs
		return true
	return false

func _on_projectile_hit_for_passive(ctx, target_idx:int):
	if ctx==null:return
	for s in ids.size():
		if int(ids[s])==39 and clock>=passive_cd[s] and can_respond_to_source(ctx,s):
			mark_source_responded(ctx,s)
			passive_cd[s]=clock+100
			_fire_boomerang_saw(s,target_idx)

func _on_natural_attack_for_passive(ctx, src_slot:int, target_idx:int):
	if ctx==null:return
	for s in ids.size():
		if int(ids[s])==39 and s!=src_slot and not _has_projectile_ally(s):
			if not can_respond_to_source(ctx,s):continue
			mark_source_responded(ctx,s)
			saw_fallback_count+=1
			if saw_fallback_count>=3 and clock>=passive_cd[s]:
				saw_fallback_count=0
				passive_cd[s]=clock+100
				_fire_boomerang_saw(s,target_idx)

func _on_enemy_displaced(idx:int):
	if snare!=null and not bool(snare.moved) and clock<=int(snare.end):
		if idx==int(snare.a) or idx==int(snare.b):
			snare.moved=true
			var s_ctx=snare.ctx
			if active(int(snare.a)):hit(int(snare.a),16,1,s_ctx,0)
			if int(snare.b)>=0 and active(int(snare.b)):hit(int(snare.b),16,1,s_ctx,0)
			note("snare",1,idx,16,"棘轮绞索 · 拉紧绞伤")
	if hot_zone_end>0 and clock<=hot_zone_end and active(idx) and int(targets[idx].get("row",1 if idx>0 else 0))==hot_zone_row and not hot_zone_moved.has(idx):
		hot_zone_moved[idx]=true
		hit(idx,14,5,null,0)
		note("hot_zone",5,idx,14,"烙铁热区 · 位移爆灼")
	if frost_rail_end>0 and clock<=frost_rail_end and active(idx) and not frost_rail_moved.has(idx):
		frost_rail_moved[idx]=true
		apply_status(idx,"frost",2)
		note("frost_rail",5,idx,2,"霜轨鳍足 · 位移挂霜 ×2")

func is_frozen(i:int)->bool:
	return active(i) and clock<int(targets[i].get("freeze_end",0))

func is_ice_cracked(i:int)->bool:
	return active(i) and clock<int(targets[i].get("ice_crack_end",0))

func _trigger_thermal_shock(i:int):
	if reaction_busy or not active(i):return
	reaction_busy=true
	var t=targets[i]
	t["frost"]=0
	t["frost_end"]=0
	t["freeze_end"]=0
	t.burn=0
	t.fire_end=0
	if int(t.shell)>0:
		t.shell=maxi(0,t.shell-roundi(float(t.shell)*0.35))
	_record_resonance("thermal_shock")
	note("resonate",2,i,24,"骤冷热爆  ·  +24 伤 · 削韧 35%")
	hit(i,24,-1)
	reaction_busy=false

func _trigger_superconduct(i:int):
	if reaction_busy or not active(i):return
	var t=targets[i]
	var frozen_now:bool=is_frozen(i)
	var fr:int=int(t.get("frost",0))
	if not frozen_now and fr<2:return
	reaction_busy=true
	if frozen_now:t["freeze_end"]=0
	else:t["frost"]=maxi(0,fr-2)
	var r_i:int=int(t.get("row",1 if i>0 else 0))
	_record_resonance("superconduct")
	note("resonate",3,i,12,"超导脆断  ·  同排电弧 + 延后 0.6s")
	for j in targets.size():
		if active(j) and int(targets[j].get("row",1 if j>0 else 0))==r_i:
			var d_arc:int=24 if float(targets[j].get("shield",0.0))>0.0 else 12
			hit(j,d_arc,-1)
			_delay_enemy_cast(j,60)
	reaction_busy=false

func _trigger_fester_rot(i:int):
	if reaction_busy or not active(i):return
	if int(targets[i].get("blight",0))<=0:return
	reaction_busy=true
	var r_i:int=int(targets[i].get("row",1 if i>0 else 0))
	for j in targets.size():
		if j!=i and active(j) and int(targets[j].get("row",1 if j>0 else 0))==r_i:
			apply_status(j,"blight",1)
	_record_resonance("fester_rot")
	note("resonate",4,i,2,"脓血溃烂  ·  传孢 + 2 蛆")
	for m in 2:
		flights.append([clock+24+m*10,i,-1,null,{"dmg":8,"force":0,"projectile":false,"bleed":1 if m==0 else 0,"blight":1 if m==1 else 0}])
	reaction_busy=false

func _has_mycelial_head()->bool:
	for s in ids.size():
		if int(ids[s])==55:return true
	return false

func _on_mycelial_debuff(i:int, kind:String, ctx):
	if not _has_mycelial_head() or ctx==null or not (ctx is Dictionary):return
	if kind not in ["burn","bleed","blight","stasis","fragile","frost"]:return
	if not can_respond_to_source(ctx,3):return
	mark_source_responded(ctx,3)
	var r_i:int=int(targets[i].get("row",1 if i>0 else 0))
	var spread_t:int=-1
	for j in targets.size():
		if j!=i and active(j) and int(targets[j].get("row",1 if j>0 else 0))!=r_i:
			spread_t=j
			break
	if spread_t>=0:
		apply_status(spread_t,kind,1)
		note("mycelial",3,spread_t,1,"菌丝寄瞳 · 跨排复制 "+kind)
	else:
		var mkey:String="%d_%s"%[i,kind]
		var used:int=int(mycelial_extended.get(mkey,0))
		if used<200:
			var add_cs:int=mini(60,200-used)
			mycelial_extended[mkey]=used+add_cs
			var end_map:Dictionary={"burn":"fire_end","bleed":"bleed_end","blight":"blight_end","stasis":"stasis_end","fragile":"fragile_end","frost":"frost_end"}
			var ek:String=str(end_map[kind])
			targets[i][ek]=int(targets[i].get(ek,clock))+add_cs
			note("mycelial",3,i,add_cs,"菌丝寄瞳 · 延长 %.1fs"%(add_cs*0.01))

func _record_player_real_loss(loss:int, src_enemy:int=-1):
	if loss<=0:return
	if clock<pain_hood_end and loss>pain_hood_max_loss:
		pain_hood_max_loss=loss
		if src_enemy>=0:pain_hood_src=src_enemy

func _has_chimney_back()->bool:
	for s in ids.size():
		if int(ids[s])==61:return true
	return false

func _add_ember_fuse(target_idx:int, ctx):
	if not _has_chimney_back() or not active(target_idx):return
	if ember_fuses.size()>=3:return
	var cid:int=int(ctx.get("cast_id",0)) if (ctx is Dictionary) else 0
	ember_fuses.append({"target":target_idx,"end":clock+300,"src_id":cid})
	note("chimney",4,target_idx,ember_fuses.size(),"余烬烟囱 · 挂引火线 ×%d"%ember_fuses.size())

func _detonate_ember_fuses(ctx):
	if ember_fuses.is_empty():return
	var cid:int=int(ctx.get("cast_id",0)) if (ctx is Dictionary) else 0
	var kept:Array=[]
	var det_count:=0
	for f in ember_fuses:
		if cid>0 and int(f.src_id)==cid:
			kept.append(f)
			continue
		var ti:int=int(f.target)
		if active(ti):
			mark(ti,true,2)
			hit(ti,14,4,null,0)
			det_count+=1
	ember_fuses=kept
	if det_count>0:
		note("chimney",4,0,det_count,"余烬烟囱 · 贯穿引爆 ×%d"%det_count)

func _on_recoil_natural_attack(ctx, src_slot:int):
	if ctx==null:return
	var pid:int=int(ids[src_slot]) if src_slot>=0 and src_slot<ids.size() else -1
	if pid>=0 and not Registry.has_tag(pid,"attack"):return
	for s in ids.size():
		if int(ids[s])==71 and s!=src_slot:
			if not can_respond_to_source(ctx,s):continue
			mark_source_responded(ctx,s)
			recoil_attack_count+=1
			if recoil_attack_count>=3:
				recoil_attack_count=0
				stats[s][NORMAL]+=1
				var front_any:=false
				for j in targets.size():
					if active(j) and int(targets[j].get("row",1 if j>0 else 0))==0:
						front_any=true
						hit(j,14,s,null,16)
				if not front_any:
					var vt:int=victim()
					if active(vt):hit(vt,14,s,null,16)
				note("recoil",s,0,14,"反冲桩足 · 三击震排")

func _spawn_maggots(count:int, src_slot:int=0):
	var alive_list:Array=[]
	for j in targets.size():
		if active(j):alive_list.append(j)
	if alive_list.is_empty():return
	for m in count:
		var dst:int=alive_list[m%alive_list.size()]
		flights.append([clock+26+m*10,dst,src_slot,null,{"dmg":9,"force":0,"projectile":false}])
	note("maggot",src_slot,alive_list[0],count,"腐肉鞭触 · 孵蛆 ×%d"%count)

func _try_prism_split(ctx, slot:int, dst:int, dmg:int, force:int):
	if clock>=prism_end or ctx==null:return
	if not (ctx is Dictionary):return
	if bool(ctx.get("prism_split",false)):return
	ctx["prism_split"]=true
	var split_dmg:int=maxi(1,roundi(float(dmg)*0.5))
	flights.append([clock+28,dst,slot,null,{"dmg":split_dmg,"force":roundi(float(force)*0.5),"projectile":false}])
	note("prism",3,dst,split_dmg,"火控棱镜 · 分裂半伤弹")

func _trigger_anchor_followup(ctx):
	if clock>anchor_watch_end or anchor_triggered:return
	anchor_triggered=true
	if slot_is_active_cast(0) and (int(ids[0])<0 or Registry.has_tag(int(ids[0]),"attack")):
		note("anchor",5,0,0,"液压锚定 · 主臂免费追击")
		send_signal(ctx if ctx!=null else root_event(5),5,0,0,FREE)
	else:
		var vt:int=victim()
		if active(vt):
			note("anchor",5,vt,16,"液压锚定 · 桩钉追击")
			hit(vt,16,5,null,0)

func _consume_gill_ward()->float:
	sync_ward()
	var rem:float=0.0
	for k in range(ward_ledger.size()-1,-1,-1):
		var layer:Dictionary=ward_ledger[k]
		if str(layer.get("source",""))=="gill_heart":
			rem+=float(layer.get("amount",0.0))
			ward_ledger.remove_at(k)
	sync_ward()
	return rem

func _has_balance_torso()->bool:
	for s in ids.size():
		if int(ids[s])==47:return true
	return false

func _on_cdr_overflow(overflow_cs:int, exclude_slot:int):
	if overflow_cs<=0 or not _has_balance_torso():return
	var cap_ov:int=mini(100,overflow_cs)
	var best_s:int=-1
	var best_cd:int=0
	for s in 6:
		if s==exclude_slot or not slot_is_active_cast(s):continue
		if cd[s]>best_cd:
			best_cd=cd[s]
			best_s=s
	if best_s>=0:
		var step:int=mini(cd[best_s],cap_ov)
		cd[best_s]=maxi(0,cd[best_s]-step)
		note("balance",2,best_s,step,"逆转摆轮 · 转嫁 −%.1fs"%(step*0.01))
	else:
		balance_bank=mini(100,cap_ov)
		note("balance",2,2,balance_bank,"逆转摆轮 · 暂存 %.1fs"%(balance_bank*0.01))

func _fire_boomerang_saw(slot:int, target_idx:int):
	var t_idx:int=target_idx if active(target_idx) else victim()
	if not active(t_idx):return
	stats[slot][NORMAL]+=1
	note("passive",slot,t_idx,14,"回旋锯回切")
	hit(t_idx,14,slot,null,8)
	var t_row:=int(targets[t_idx].get("row",1 if t_idx>0 else 0))
	for j in targets.size():
		if j!=t_idx and active(j) and int(targets[j].get("row",1 if j>0 else 0))!=t_row:
			hit(j,14,slot,null,8)
			break

func slot_cd_max(slot:int)->int:
	if slot<0 or slot>=ids.size():return 0
	var id:=int(ids[slot])
	if id>=0:return Registry.cd_cs(id)
	return CLAW_CD if slot==0 else 0

func slot_name(slot:int)->String:
	if slot<0 or slot>=ids.size():return "空槽"
	var id:=int(ids[slot])
	if id>=0:return Registry.name_of(id)
	return "素体短钳" if slot==0 else "空槽"

func slot_short(slot:int)->String:
	if slot<0 or slot>=ids.size():return "空槽"
	var id:=int(ids[slot])
	if id>=0:return Registry.short_of(id)
	return "短钳" if slot==0 else "空槽"

func slot_has_tag(slot:int, tag:String)->bool:
	if slot<0 or slot>=ids.size():return false
	var id:=int(ids[slot])
	return id>=0 and Registry.has_tag(id, tag)

func is_burn_slot(slot:int)->bool:
	if slot<0 or slot>=ids.size():return false
	var id:=int(ids[slot])
	return id>=0 and (id in BURN or Registry.has_tag(id, "burn"))

func equipped_count()->int:
	var n:=0
	for s in ids.size():
		if int(ids[s])>=0:n+=1
	return n

func is_mech_slot(slot:int)->bool:
	if slot<0 or slot>=ids.size():return false
	var id:=int(ids[slot])
	if id>=0 and (id in MECH or Registry.has_tag(id, "mech")):return true
	if effects.has(slot) and str(effects[slot].get("faction_variant",""))=="brass_order":
		return true
	return false

func _is_flesh_brood_slot(slot:int)->bool:
	if slot<0 or slot>=ids.size():return false
	var id:=int(ids[slot])
	if id in [1,3,5,9]:return true
	if id>=0 and Registry.has_id(id):
		if Registry.has_tag(id,"bleed") or Registry.has_tag(id,"brood") or Registry.has_tag(id,"blight"):return true
		if Registry.race_of(id) in ["insect","fungi","beast","heretic"]:return true
	if effects.has(slot) and str(effects[slot].get("faction_variant","")) in ["brood_hive","heretic_lab","rot_garden"]:
		return true
	return false

func slot_tier(slot:int)->int:
	if slot<0 or not effects.has(slot):return 0
	return clampi(int(effects[slot].get("tier",0)),0,10)

func slot_branch_index(slot:int, tier_key:String)->int:
	if slot<0 or slot>=ids.size() or not effects.has(slot):return -1
	var code:String=str(effects[slot].get("branch" if tier_key=="3" else ("branch5" if tier_key=="5" else "branch8"),""))
	if code=="":return -1
	var pid:=int(ids[slot])
	if tier_key=="8":
		return 0 if code=="ult_overdrive" else (1 if code=="ult_siphon" else -1)
	var d:Dictionary=Registry.get_def(pid)
	var arr:Array=d.get("branch3" if tier_key=="3" else "branch5",[])
	for idx in arr.size():
		if str(arr[idx][0])==code:return idx
	return -1

func effect_text(slot):
	var names=[]
	if effects.has(slot):
		var st:=slot_tier(slot)
		if st>0:names.append("+%d"%st)
		var pid:=int(ids[slot]) if slot>=0 and slot<ids.size() else -1
		for key in ["branch","branch5","branch8","innate","instinct","faction_variant"]:
			var code=str(effects[slot].get(key,""))
			if code=="":continue
			if code in EFFECT_NAMES:
				names.append(EFFECT_NAMES[code])
			elif code=="ult_overdrive":
				names.append("+8 终极超频")
			elif code=="ult_siphon":
				names.append("+8 终极反哺")
			elif key in ["branch","branch5"] and pid>=0 and Registry.has_id(pid):
				var arr:Array=Registry.get_def(pid).get("branch3" if key=="branch" else "branch5",[])
				for opt in arr:
					if str(opt[0])==code:
						names.append(str(opt[1]))
						break
	return " · ".join(names)

func effect_note(slot,target,label):
	note("growth",slot,target,0,slot_short(slot)+" · "+label)

# --- 统一分层护膜与玩家承伤接口 ---
func _trigger_ward_echo():
	if not has_mutation("mut_ward_echo") or mut_ward_echo_busy or clock<mut_ward_echo_cd_until:return
	var hits_list:Array=[]
	for j in targets.size():
		if active(j) and int(targets[j].get("row",0))==0:
			hits_list.append(j)
	if hits_list.is_empty():
		for j in targets.size():
			if active(j):hits_list.append(j)
	if hits_list.is_empty():return
	mut_ward_echo_busy=true
	mut_ward_echo_cd_until=clock+200
	for j in hits_list:
		hit(j,18,-1,null,20)
	note("mutation",-1,hits_list[0],18,"铸膜余震 · 前排震荡")
	mut_ward_echo_busy=false

func add_ward(amount:float, source:String="", duration_cs:int=0, dr:float=0.0, cap_source:bool=true, feed_ichor:bool=true)->float:
	var eff_amt=amount*(1.10 if heart=="heart_embryo" else 1.0)
	if source!="carry":
		var def_t:=maxi(slot_tier(1),slot_tier(2))
		if def_t>0:
			eff_amt*=(1.0+0.03*float(def_t))
	# 玩家带孢蚀时护膜效率降低（最高 -30%）
	var p_blight=int(player_statuses.get("blight",0))
	if p_blight>0:
		eff_amt*=maxf(0.7,1.0-0.06*p_blight)
	var use_dr=maxf(dr,ward_passive_dr)
	var res=WardLayers.add(ward_ledger,eff_amt,float(max_hp),clock,source,duration_cs,use_dr,cap_source,ward_cap_ratio)
	ward=float(res.total)
	if feed_ichor and ichor_enabled and float(res.overflow)>0.0:
		add_ichor(float(res.overflow))
	if float(res.added)>0.0:
		_trigger_ward_echo()
	return float(res.added)

func sync_ward():
	WardLayers.prune(ward_ledger,clock)
	ward=WardLayers.total(ward_ledger,clock)

func add_ichor(amount:float):
	if not ichor_enabled or amount<=0.0:return
	var cap=float(max_hp)*0.6
	ichor=minf(cap,ichor+amount)
	if ichor>=cap-0.01:
		ichor=0.0
		if heart=="heart_ichor":
			cd[0]=maxi(0,cd[0]-100)
		var v=victim()
		if not active(v):
			for tj in targets.size():
				if active(tj):
					v=tj
					break
		if active(v):
			var dmg=mini(roundi(float(targets[v].maximum)*0.12),95)
			# 跨系共鸣：净血祝圣（圣膏审判命中带【血咒】目标伤害 +35%）
			if int(targets[v].get("brand_hex_end",0))>clock or float(targets[v].get("brand_hex",0.0))>0.0:
				dmg=roundi(float(dmg)*1.35)
				_record_resonance("ichor_blood")
				note("resonate",2,v,dmg,"净血祝圣  ·  圣膏血咒审判")
			else:
				note("ichor",2,v,dmg,"圣膏净蚀审判")
			hit(v,dmg,-1)
			# 27 圣光眼轮阵列：圣膏满池审判免费补一束半伤贯穿光（间隔2s，不回灌圣膏）
			if int(ids[4])==27 and clock>=eye_wheel_beam_cd:
				eye_wheel_beam_cd=clock+200
				for tj in targets.size():
					if active(tj):hit(tj,10,-1)
				note("eye_wheel",4,v,10,"圣光眼轮 · 审判追光")
		_trigger_ward_echo()

func grant_overclock(rate:float, duration_cs:int, label:String=""):
	var clamped=clampf(rate,1.0,HASTE_CAP)
	if clock<overclock_end:
		overclock_rate=maxf(overclock_rate,clamped)
		overclock_end=maxi(overclock_end,clock+duration_cs)
	else:
		overclock_rate=clamped
		overclock_end=clock+duration_cs
	if label!="":note("overclock",2,0,roundi((overclock_rate-1.0)*100),label)

func add_frenzy(n:int=1):
	var mult=1.5 if gene_seeds.dermal=="seed_magma_hide" else 1.0
	frenzy=mini(10,frenzy+maxi(1,roundi(float(n)*mult)))
	frenzy_end=clock+500

func effective_frenzy()->int:
	var base_f=frenzy if clock<frenzy_end else 0
	if heart=="heart_frenzy":
		var missing_pct=clampf(1.0-float(hp)/maxf(1.0,float(max_hp)),0.0,1.0)
		base_f+=int(floor(missing_pct*10.0))
	return mini(10,base_f)

func self_inflict_damage(amount:float, reason:String=""):
	if dummy or amount<=0.0 or hp<=1:return
	var loss=mini(hp-1,maxi(1,roundi(amount)))
	hp-=loss
	self_dmg_total+=float(loss)
	_record_player_real_loss(loss,-1)
	# 29 深渊痛觉圣心：暴走中每笔实际自损震全场 4 倍实损真伤（每秒限1次、每敌上限32）
	if int(ids[2])==29 and clock<until and clock>=pain_heart_shock_cd:
		pain_heart_shock_cd=clock+100
		var shock_d:int=mini(32,loss*4)
		if shock_d>0:
			for j in targets.size():
				if active(j):hit(j,shock_d,-1)
			note("pain_heart",2,0,shock_d,"痛觉圣心 · 暴走自损反震 %d"%shock_d)
	# 自损同步记账进敌方所有激活中的【血咒烙印】（严禁二次自损递归）
	for j in targets.size():
		if active(j) and int(targets[j].get("brand_hex_end",0))>clock:
			targets[j].brand_hex=float(targets[j].get("brand_hex",0.0))+float(loss)*3.0
	# 跨系共鸣：净血祝圣（自损 50% 注入圣膏池）
	if ichor_enabled:
		add_ichor(float(loss)*0.5)
	if reason!="":note("self_dmg",2,0,loss,reason)

func current_haste()->float:
	var base=0.90 if heart=="heart_abyss" else 1.0
	var r=base+base_haste_bonus
	if clock<overclock_end:
		r=maxf(r,overclock_rate)+base_haste_bonus
	if heart=="heart_brass" and pressure>=50 and pressure<100:
		r=maxf(r,1.20+base_haste_bonus)
	return clampf(r,0.5,HASTE_CAP)

func apply_player_status(kind:String, stacks:int, duration_cs:int):
	var cur=int(player_statuses.get(kind,0))
	var cap=5 if kind in ["blight","stasis"] else (4 if kind=="fragile" else 6)
	player_statuses[kind]=mini(cap,cur+stacks)
	player_statuses[kind+"_end"]=clock+duration_cs

func _record_heal_stat(_source:String, _raw_eff:float, _gained:float, _over_heal:float):
	pass

func heal_player(amount:float, source:String="other")->float:
	if amount<=0.0:return 0.0
	var p_blight=int(player_statuses.get("blight",0))
	var eff=amount*maxf(0.4,1.0-0.12*p_blight)
	if gene_seeds.dermal=="seed_magma_hide":eff*=0.80
	if has_mutation("mut_pact_bloodclock"):eff*=0.75
	if exp_heal_mode=="dr_source":
		var raw_arr:Array=heal_source_ticks.get(source,[])
		var kept:Array=[]
		for ts in raw_arr:
			if int(ts)>=clock-400:
				kept.append(int(ts))
		var mult:float=1.0 if kept.size()==0 else (0.75 if kept.size()==1 else 0.55)
		eff*=mult
		kept.append(clock)
		heal_source_ticks[source]=kept
	if exp_heal_mode=="partial_ward":
		var ward_part:float=eff*0.35
		var hp_part:float=eff*0.65
		var before_pw=hp
		hp=mini(max_hp,hp+roundi(hp_part))
		var gained_pw=float(hp-before_pw)
		var over_pw=maxf(0.0,hp_part-gained_pw)
		if ward_part>0.0 and not has_mutation("mut_pact_glass"):
			add_ward(ward_part,"heal_ward",350,0.0,false)
		if ichor_enabled and over_pw>0.0:
			add_ichor(over_pw)
		_record_heal_stat(source,eff,gained_pw,over_pw)
		return gained_pw
	var before=hp
	hp=mini(max_hp,hp+roundi(eff))
	var gained=float(hp-before)
	var over_heal=maxf(0.0,eff-gained)
	if ichor_enabled and over_heal>0.0:
		add_ichor(over_heal)
	_record_heal_stat(source,eff,gained,over_heal)
	return gained

func apply_field_suture()->Dictionary:
	var p_blight:int=int(player_statuses.get("blight",0))
	var eff:float=float(max_hp)*0.08*maxf(0.4,1.0-0.12*float(p_blight))
	if gene_seeds.dermal=="seed_magma_hide":eff*=0.80
	if has_mutation("mut_pact_bloodclock"):eff*=0.75
	var before:int=hp
	hp=mini(max_hp,hp+roundi(eff))
	var gained:float=float(hp-before)
	var overflow_ward:float=minf(20.0,maxf(0.0,eff-gained))
	return {"healed":gained,"overflow_ward":overflow_ward}

func _trigger_shoulder_maw():
	if gene_seeds.gland!="seed_shoulder_maw":return
	eggs=mini(6,eggs+1)
	var v=victim()
	if not active(v):
		for j in targets.size():
			if active(j):
				v=j
				break
	if active(v):
		note("maw",4,v,24,"咀嚼肩嘴 · 吐骨弹 +1养料")
		hit(v,24,-1)

func _check_low_hp_triggers():
	if dummy or hp<=0:return
	if heart=="heart_frenzy" and not frenzy_heart_used and hp*10<=max_hp*3:
		frenzy_heart_used=true
		add_ward(float(max_hp)*0.15,"heart_frenzy",300,0.0)
		add_frenzy(4)
		note("heart",2,0,4,"狂战双生心 · 濒死狂化！")
	if gene_seeds.gland=="seed_furnace_gland" and not furnace_gland_used and hp*4<=max_hp:
		furnace_gland_used=true
		heal_player(float(max_hp)*0.22,"seed")
		grant_overclock(1.35,350,"过载炉腺 · 肾上腺爆发！")
	if has_mutation("mut_molt_reflex") and not mut_molt_low_used and hp*100<=max_hp*35:
		mut_molt_low_used=true
		add_molt(1)
		add_ward(12.0,"mut_molt",350,0.0,false)
		note("mutation",2,0,12,"应急蜕皮 · +1蜕壳 +12护膜")

func _pop_pustule():
	if gene_seeds.dermal!="seed_pustule_sac" or pustules<=0:return
	pustules-=1
	if pustule_timer<=0:pustule_timer=600
	heal_player(float(max_hp)*0.03,"seed")
	note("pustule",4,0,pustules,"脓球爆破 · 溅射孢蚀 (余%d)"%pustules)
	for j in targets.size():
		if active(j) and int(targets[j].get("row",0))==0:
			apply_status(j,"blight",2)

# 56 镜面颅骨：按施放编号整轮拦截可反射弹丸（十发导弹测试边界）
func deliver_enemy_projectile(cast_id:int, src_enemy:int, raw_dmg:float, is_last_in_cast:bool=true)->Dictionary:
	var has_mirror:bool=(int(ids[3])==56)
	if has_mirror:
		if mirror_lock_cast<0 and cd[3]==0:
			mirror_lock_cast=cast_id
			mirror_accum_dmg=0.0
			mirror_src_enemy=src_enemy
			cd[3]=600
			stats[3][NORMAL]+=1
		if mirror_lock_cast==cast_id:
			mirror_accum_dmg+=raw_dmg
			if is_last_in_cast:
				var refl_dmg:int=floori(mirror_accum_dmg*0.5)
				var dst:int=mirror_src_enemy if active(mirror_src_enemy) else victim()
				mirror_lock_cast=-1
				mirror_accum_dmg=0.0
				if refl_dmg>0 and active(dst):
					hit(dst,refl_dmg,3,null,0)
					note("mirror",3,dst,refl_dmg,"镜面颅骨 · 整轮折射 %d"%refl_dmg)
			return {"reflected":true,"absorbed":raw_dmg,"hp_loss":0,"blocked":true,"ward_broken":false}
	return take_player_damage(raw_dmg,false,1.0,false)

# 统一主角承伤结算：56 镜面(弹丸已在前步拦截) -> 70 折光替身 -> 59 蟹壳 -> 蜕壳次挡 -> 分层护膜 -> 生命
func take_player_damage(raw_dmg:float, multi_hit:bool=false, ward_mult:float=1.0, is_dot:bool=false, cast_id:int=-1)->Dictionary:
	if dummy or raw_dmg<=0.0:
		return {"absorbed":0.0,"hp_loss":0,"blocked":false,"ward_broken":false}
	var dmg=raw_dmg
	var p_frag=int(player_statuses.get("fragile",0))
	if p_frag>0:dmg*=1.0+0.10*p_frag
	if not is_dot and int(player_statuses.get("bleed",0))>0:
		dmg+=float(player_statuses["bleed"])*1.5
	# 70 折光跃肢替身：仅代受单体单段直击至多 18 点（群攻/多段/持续伤不吞）
	if not is_dot and not multi_hit and decoy_end>0 and clock<=decoy_end and not decoy_used:
		decoy_used=true
		decoy_end=0
		var sub:float=minf(18.0,dmg)
		dmg=maxf(0.0,dmg-18.0)
		note("decoy",5,0,roundi(sub),"折光替身 · 代受 %d 伤"%roundi(sub))
		if dmg<=0.01:
			return {"absorbed":sub,"hp_loss":0,"blocked":true,"ward_broken":false}
	if not is_dot and crab_shell!=null and clock<=int(crab_shell.end):
		var reduced=minf(12.0,dmg)
		dmg=maxf(0.0,dmg-12.0)
		var c_ctx=crab_shell.ctx
		crab_shell=null
		var counter_t=victim()
		if active(counter_t):
			note("guard",4,counter_t,16,"翻壳蟹背 · 减伤%d反掷"%roundi(reduced))
			hit(counter_t,16,4,c_ctx,16)
	var blocked_by_molt=false
	if not is_dot and not multi_hit and molt_stacks>0:
		molt_stacks-=1
		dmg*=(0.15 if gene_seeds.frame=="seed_fetal_coil" else 0.25)
		blocked_by_molt=true
		note("molt",1,0,0,"蜕壳卸力 · 减伤 %d%%"%(85 if gene_seeds.frame=="seed_fetal_coil" else 75))
	if multi_hit and gene_seeds.frame=="seed_fetal_coil":
		dmg*=0.80
	sync_ward()
	var ward_before=ward
	var dr=WardLayers.guard_dr(ward_ledger,clock)
	if dr>0.0 and ward>0.0:
		dmg*=(1.0-dr)
	if heart=="heart_rot":
		var total_bl=0
		for tj in targets.size():
			if active(tj):total_bl+=int(targets[tj].get("blight",0))
		if total_bl>0:dmg*=(1.0-minf(0.18,0.03*float(total_bl)))
	var eff_vs_ward=dmg*ward_mult
	var wres=WardLayers.consume(ward_ledger,eff_vs_ward,clock)
	ward=float(wres.total)
	var absorbed=float(wres.absorbed)
	var ward_broken=not (wres.broken_sources as Array).is_empty()
	var left=float(wres.overflow)/maxf(0.1,ward_mult)
	var loss=ceili(left) if left>0.01 else 0
	if loss>0:
		hp=maxi(0,hp-loss)
		_record_player_real_loss(loss,victim())
		note("wound",-1,0,loss)
		_check_low_hp_triggers()
	if ward_broken and not is_dot and clock<=cocoon_end and not cocoon_broken:
		if "molt_cocoon" in (wres.broken_sources as Array):
			cocoon_broken=true
			cocoon_end=0
			var hit_fr:=false
			for tj in targets.size():
				if active(tj) and int(targets[tj].get("row",1 if tj>0 else 0))==0:
					hit_fr=true
					hit(tj,24,2,null,0)
			if not hit_fr:
				for tj in targets.size():
					if active(tj):hit(tj,24,2,null,0)
			note("cocoon",2,0,24,"蜕生茧腔 · 碎茧喷骨针")
	if ward_broken and not is_dot and clock<=lung_ward_end and not lung_burst_done:
		if "symbiont_lung" in (wres.broken_sources as Array):
			lung_burst_done=true
			lung_ward_end=0
			for tj in targets.size():
				if active(tj):
					apply_status(tj,"blight",1)
					hit(tj,8,2,null,0)
			note("lung",2,0,8,"共生菌肺 · 碎膜播孢")
	if (loss>0 or absorbed>0.0) and not is_dot:
		if absorbed>0.0 and pilgrim_kick_at>0 and clock<pilgrim_kick_at:
			pilgrim_ward_hit=true
		# 56 镜面颅骨：不可反射直击触发 10 伤弱光（同招限1次、独立间隔3s，不耗挡弹）
		if int(ids[3])==56 and clock>=mirror_weak_cd:
			var ck:String="m_%d_%d"%[cast_id,clock/10] if cast_id<0 else "c_%d"%cast_id
			if not mirror_weak_seen.has(ck):
				mirror_weak_seen[ck]=true
				mirror_weak_cd=clock+300
				var mv:int=victim()
				if active(mv):
					hit(mv,10,3,null,0)
					note("mirror",3,mv,10,"镜面颅骨 · 近战弱光 10")
		for sl in effects:
			if str(effects[sl].get("innate",""))=="payback":
				payback_end=clock+300
				_record_resonance("loop_ward")
				break
	if ward_broken and not is_dot:
		for sl in effects:
			if str(effects[sl].get("innate",""))=="shatter_ward":
				var blast=maxi(8,roundi(maxf(ward_before,absorbed)*0.60))
				_record_resonance("loop_ward")
				note("shatter",sl,0,blast,"碎膜反爆 · 溅射 %d"%blast)
				for tj in targets.size():
					if active(tj) and int(targets[tj].get("row",0))==0:
						hit(tj,blast,-1,null,roundi(blast*0.6))
				break
	if (loss>0 or ward_broken) and not is_dot:
		_pop_pustule()
	# 敌方命中记账进【血咒烙印】
	if not is_dot and (loss>0 or absorbed>0.0):
		for tj in targets.size():
			if active(tj) and int(targets[tj].get("brand_hex_end",0))>clock:
				targets[tj].brand_hex=float(targets[tj].get("brand_hex",0.0))+14.0
	return {"absorbed":absorbed,"hp_loss":loss,"blocked":blocked_by_molt or absorbed>0.0,"ward_broken":ward_broken}

# --- 统一敌方 6 减益接口 ---
func apply_status(i:int, kind:String, stacks:int=1, duration_cs:int=-1):
	if not active(i) or stacks<=0:return
	var t=targets[i]
	var abyss_ext=1.4 if heart=="heart_abyss" else 1.0
	match kind:
		"burn":
			t.burn=mini(8,int(t.burn)+stacks)
			t.fire_end=clock+(duration_cs if duration_cs>0 else 600)
			if stacks>=3 and is_frozen(i) and not reaction_busy:
				_trigger_thermal_shock(i)
		"frost":
			t["frost"]=mini(6,int(t.get("frost",0))+stacks)
			t["frost_end"]=clock+roundi((duration_cs if duration_cs>0 else 550)*abyss_ext)
			if int(t["frost"])>=6:
				t["frost"]=0
				t["frost_end"]=0
				var is_boss_u:bool=(i==0 and int(t.maximum)>=500)
				if clock<int(t.get("freeze_cd_end",0)) or is_boss_u:
					t["ice_crack_end"]=clock+120
					hit(i,0,-1,null,12)
					note("frost",3,i,12,"冰裂 · 抗冻补 12 韧")
				else:
					t["freeze_end"]=clock+120
					t["freeze_cd_end"]=clock+400
					_delay_enemy_cast(i,120)
					note("frost",3,i,120,"霜冻冻结 · 1.2s")
		"bleed":
			t.blood=mini(8,int(t.blood)+stacks)
			t.bleed_end=clock+(duration_cs if duration_cs>0 else 600)
		"blight":
			t.blight=mini(5,int(t.blight)+stacks)
			t.blight_end=clock+(duration_cs if duration_cs>0 else 700)
		"stasis":
			t.stasis=mini(5,int(t.stasis)+stacks)
			t.stasis_end=clock+roundi((duration_cs if duration_cs>0 else 500)*abyss_ext)
			if int(t.stasis)>=5:
				t.stasis=0
				t.stasis_end=0
				note("stasis",3,i,120,"神经痉挛 · 读条延迟")
				_on_stasis_spasm(i)
		"mark":
			t.marked=maxi(int(t.marked),clock+roundi((duration_cs if duration_cs>0 else 400)*abyss_ext))
		"fragile":
			t.fragile=mini(4,int(t.fragile)+stacks)
			t.fragile_end=clock+roundi((duration_cs if duration_cs>0 else 400)*abyss_ext)
		"brand_judge":
			t.brand_judge_end=clock+(duration_cs if duration_cs>0 else 350)
		"brand_hex":
			t.brand_hex_end=clock+(duration_cs if duration_cs>0 else 350)

func _detonate_brand_hex(i:int):
	if not active(i):return
	var t=targets[i]
	var acc=float(t.get("brand_hex",0.0))
	t.brand_hex=0.0
	t.brand_hex_end=0
	if acc<=0.0:return
	var dmg=mini(roundi(acc),mini(110,roundi(float(t.maximum)*0.12)))
	if dmg>0:
		pressure=mini(100,pressure+8)
		note("brand",2,i,dmg,"血咒烙印清算  ·  真伤 %d"%dmg)
		hit(i,dmg,-1)

func _on_stasis_spasm(i:int):
	if i==0:next_hit+=120
	if active(i) and targets[i].shell>0:
		targets[i].shell=maxi(0,targets[i].shell-18)
	_trigger_superconduct(i)

func mark(i,fire,n):
	apply_status(i,"burn" if fire else "bleed",n)

# For piercing attacks the chosen target takes the leading edge. Both rows
# still receive their baseline hit, regardless of the manual lock.
func priority(slot):
	if manual_focus or dummy or effects[slot].instinct!="jealous":return victim()
	var front=active(0) and targets[0].shell>0
	var back=active(1) and targets[1].shell>0 and targets[1].drag<=clock
	if not front and not back:return victim()
	var chosen=1 if back and (not front or next_heal<next_hit) else 0
	effect_note(slot,chosen,"嫉妒锁"+("后排" if chosen else "前排"))
	return chosen

func arm_attack(slot,ctx,joined=false):
	var fx=effects[slot]
	var chosen=priority(slot)
	var drill=slot==0
	var base=28 if drill else 12
	var force=21 if drill else 6
	var before=targets[chosen]
	var buff=1.0
	var expanded=fx.innate=="regrowth" and hp<=roundi(max_hp*0.4)
	if fx.innate=="hunger":
		buff+=hunger[slot]*.1
		if hunger[slot]>0:effect_note(slot,chosen,"饥饿 +%d%%"%(10*hunger[slot]))
	if expanded:effect_note(slot,chosen,"逆生长扩散")
	if fx.branch=="guard_saw":
		base+=10
		force+=18
		effect_note(slot,chosen,"格挡弹锯")
	elif fx.branch=="guard_push":
		next_hit+=50
		var reduction=mini(120,cd[0])
		cd[0]-=reduction
		effect_note(slot,chosen,"反推 −%.1fs"%(reduction*.01))
	elif fx.branch=="pierce_burn_3":
		effect_note(slot,chosen,"贯穿灼烧 +3")
	var killed=false
	var order=[chosen]
	for j in targets.size():
		if j!=chosen:order.append(j)
	var b5=str(fx.get("branch5",""))
	var hit_burning=false
	var hit_any=false
	for j in order:
		if not active(j):continue
		hit_any=true
		if drill and targets[j].burn>0:hit_burning=true
		if drill:mark(j,true,6 if fx.branch=="pierce_burn_3" else 3)
		var impact=36 if joined and j==0 else force
		if fx.instinct=="jealous" and not manual_focus and not dummy and j==chosen and targets[j].shell>0:
			impact+=12
		hit(j,base*buff,slot,ctx,impact)
		if b5=="saw_vuln" and active(j):
			targets[j].mech_vuln=clock+300
		if expanded and j!=chosen and active(j):hit(j,base*buff*.5,slot,null,5)
		if not active(j):killed=true
	if drill and hit_any:_on_full_row_hit("钻阵贯穿清群")
	if b5=="burn_tag_haste" and hit_burning and boiler_bonus<50:
		boiler_bonus=50
		effect_note(slot,chosen,"+5 余烬提速")
	if b5=="guard_head_ready" and not drill:
		effect_note(slot,3,"+5 格挡锁头")
		send_signal(ctx,1,3,0,RESET)
	if b5=="saw_vuln" and not drill:
		effect_note(slot,chosen,"+5 机巧易伤")
	if fx.innate=="hunger":
		hunger[slot]=0 if killed else mini(5,hunger[slot]+1)
		if killed:effect_note(slot,chosen,"饥饿重置")
	if fx.branch=="return_rend":
		extra_hits.append([clock+24,chosen,before,slot,12,32,"收钻撕裂"])
	if fx.innate=="twin":
		extra_hits.append([clock+45,chosen,before,slot,roundi(base*.4),roundi(force*.4),"双生追击"])

func resolve_extras():
	for k in range(extra_hits.size()-1,-1,-1):
		var e=extra_hits[k]
		if clock<e[0]:continue
		extra_hits.remove_at(k)
		if not active(e[1]) or not is_same(targets[e[1]],e[2]):continue
		effect_note(e[3],e[1],e[6])
		hit(e[1],e[4],e[3],null,e[5])
		if not active(e[1]):hunger[e[3]]=0

func note(kind,src,dst,value,label=""):
	if label!="":
		history.push_front([clock,label,src,dst,kind])
		if history.size()>48:history.pop_back()
	pulse.emit(kind,src,dst,value,label)

func root_event(src_slot:int=-1, src_uid:int=-1):
	serial+=1
	var uid:=src_uid
	if uid<0 and src_slot>=0 and effects.has(src_slot):
		uid=int(effects[src_slot].get("uid",-1))
	return {"id":serial,"cast_id":serial,"src_slot":src_slot,"src_uid":uid,"seen":{},"spent":0,"responded":{}}

func can_respond_to_source(ctx, receiver_slot:int)->bool:
	if ctx==null or not (ctx is Dictionary):return false
	var resp:Dictionary=ctx.get("responded",{})
	return not resp.has(receiver_slot)

func mark_source_responded(ctx, receiver_slot:int):
	if ctx==null or not (ctx is Dictionary):return
	if not ctx.has("responded"):ctx["responded"]={}
	ctx["responded"][receiver_slot]=true

# Forced casts have no output ports. All sibling requests are resolved together.
func send_signal(ctx,src,dst,amount,kind=NORMAL,stored=0,hop=1,broadcast=false):
	if ctx==null or hop>max_hops or not (broadcast_enabled if broadcast else linked):return
	if not slot_is_active_cast(dst):return
	if ctx.seen.has(dst):return
	requests.append({"root":ctx,"src":src,"dst":dst,"kind":kind,"amount":amount,"stored":stored,"broadcast":broadcast})

func resolve():
	var picks={}
	for req in requests:
		var i=req.dst
		if not slot_active(i) or due[i]>=0 or i in natural_this_step or req.root.seen.has(i):continue
		var prev=picks.get(i)
		if prev==null or req.kind>prev.kind or (req.kind==prev.kind and req.amount>prev.amount):
			picks[i]=req
	requests.clear()
	for i in picks:
		var req=picks[i]
		var ctx=req.root
		if ctx.spent>=6 or ctx.seen.has(i):continue
		if pending[i]!=null and pending[i].kind>=req.kind:continue
		if req.kind==NORMAL and cd[i]<=0:continue
		ctx.seen[i]=true
		ctx.spent+=1
		var text=slot_short(req.src)+" → "+slot_short(i)
		if req.kind==FREE:
			pending[i]=req
			text+="  追击"
		else:
			var step=mini(cd[i],req.amount)
			var ov:int=maxi(0,int(req.amount)-step)
			cd[i]=0 if req.kind==RESET else cd[i]-step
			if req.kind==NORMAL and ov>0:
				_on_cdr_overflow(ov,i)
			if cd[i]==0:
				req.kind=RESET
				pending[i]=req
				due[i]=-1
				text+="  就绪"
			else:text+="  −%.1f 秒"%(step*.01)
		if _is_flesh_brood_slot(req.src) and is_mech_slot(i):
			_record_resonance("blood_fuel")
			pressure=mini(100,pressure+6)
			add_frenzy(1)
		elif is_mech_slot(req.src) and _is_flesh_brood_slot(i):
			_record_resonance("gear_overclock")
			grant_overclock(1.18,200)
		note("resonate" if req.broadcast else "link",req.src,i,req.kind,text)

func _on_shell_break(i:int, src:int, ctx):
	var t=targets[i]
	broken+=1
	if int(t.get("shell_stage",1))==1:
		note("crack",src,i,0,"甲壳破裂  ·  弱点暴露")
		t.weak=maxi(int(t.weak),clock+320)
		t.broken_end=clock+350
		if has_mutation("mut_shell_shatter") and not mut_shell_shatter_used and slot_active(1):
			mut_shell_shatter_used=true
			cd[1]=0
			note("mutation",0,1,0,"裂甲穿透 · 副臂就绪")
	else:
		note("crack",src,i,0,"护体韧性击破  ·  破绽暴露")
		t.weak=maxi(int(t.weak),clock+300)
		t.broken_end=clock+300
	if clock<t.marked:send_signal(ctx,src,3,0,RESET)
	if src==0 and ids[0]==0:
		if effects.has(0) and str(effects[0].get("branch5",""))=="break_to_back":
			effect_note(0,4,"+5 破拆齐射")
		send_signal(ctx,0,4,0,FREE)
	_trigger_anchor_followup(ctx)
	if not spider_chip_used.has(i):
		spider_chip_used[i]=true
		spider_corpses=mini(6,spider_corpses+1)
	# 触发审判烙印提前清算
	if float(t.get("brand_judge",0.0))>0.0 and active(i):
		var bd=mini(roundi(float(t.brand_judge)*0.25),roundi(float(t.maximum)*0.12))
		t.brand_judge=0.0
		t.brand_judge_end=0
		if bd>0:
			note("brand",3,i,bd,"审判烙印清算")
			hit(i,bd,-1)
	if float(t.get("brand_hex",0.0))>0.0 and active(i):
		_detonate_brand_hex(i)
	# 跨系共鸣：神经截停（对【麻痹】或【孢蚀】目标破拆时传染减益 + 夺招增幅 40%）
	if int(t.get("stasis",0))>0 or int(t.get("blight",0))>0:
		neural_intercept_bonus=true
		for j in targets.size():
			if j!=i and active(j):
				if int(t.get("blight",0))>0:apply_status(j,"blight",int(t.blight))
				if int(t.get("stasis",0))>0:apply_status(j,"stasis",int(t.stasis))
				if int(t.get("fragile",0))>0:apply_status(j,"fragile",int(t.fragile))
				if int(t.burn)>0:apply_status(j,"burn",mini(3,int(t.burn)))
				if int(t.blood)>0:apply_status(j,"bleed",mini(3,int(t.blood)))
				note("resonate",src,j,0,"神经截停  ·  减益传染 + 夺招+40%")
				_record_resonance("neural_intercept")
				break
	# 幼神拟态心：破拆触发全槽 2.5s 1.30x 超频 +1 拟态印
	if heart=="heart_mimic":
		mimic_stacks=mini(6,mimic_stacks+1)
		grant_overclock(1.30,250,"幼神拟态心 · 超频 + 拟态×%d"%mimic_stacks)
	_trigger_shoulder_maw()

func hit(i,damage,src,ctx=null,force=0):
	if not active(i):return
	var t=targets[i]
	# 敌方易伤乘区（加算硬帽 +80%，保持旧 marked/weak/mech_vuln 兼容）
	var taken_bonus=0.0
	if clock<t.marked:taken_bonus+=0.25
	if clock<t.weak:taken_bonus+=0.20
	if int(t.get("fragile",0))>0:taken_bonus+=0.10*int(t.fragile)
	if src>=0 and src<6 and is_mech_slot(src) and clock<t.mech_vuln:taken_bonus+=0.35
	if has_mutation("mut_poise_execute") and src>=0 and (int(t.get("stagger_cd",0))>0 or clock<t.weak or t.shell==0):taken_bonus+=0.25
	var taken_mul=1.0+minf(DMG_TAKEN_CAP,taken_bonus)
	# 我方增伤乘区（加算硬帽 +100%）
	var dealt_bonus=0.0
	var eff_f=effective_frenzy()
	if clock<until:dealt_bonus+=0.25
	if clock<until and has_mutation("mut_pact_overload"):dealt_bonus+=0.20
	if has_mutation("mut_pact_glass") and src>=0:dealt_bonus+=0.35
	if has_mutation("mut_sync_surge") and src>=0 and (mut_sync_surge_active or clock<overclock_end):dealt_bonus+=0.25
	if eff_f>0:dealt_bonus+=0.06*eff_f
	if src>=0:
		var st_dmg:=slot_tier(src)
		if st_dmg>0:dealt_bonus+=0.04*float(st_dmg)
		if src<ids.size() and int(ids[src]) not in [0,2] and slot_branch_index(src,"3")==0:
			dealt_bonus+=0.12
		if effects.has(src) and str(effects[src].get("branch8",""))=="ult_overdrive":
			dealt_bonus+=0.20
	if heart=="heart_abyss" and src>=0:dealt_bonus+=0.25
	if heart=="heart_mimic" and mimic_stacks>0:dealt_bonus+=0.05*float(mimic_stacks)
	if clock<payback_end and src>=0:
		dealt_bonus+=0.35
		payback_end=0
	var ns_tier=int(relic_tiers.get("relic_neural_steal",0))
	if ns_tier>0 and src>=0 and (int(t.get("stasis",0))>0 or clock<t.marked):
		dealt_bonus+=[0.0,0.20,0.30,0.40][mini(3,ns_tier)]
		if i==0 and next_hit>clock:next_hit+=40
	var dealt_mul=1.0+minf(DMG_DEALT_CAP,dealt_bonus)
	# 敌方甲壳存续期护甲减伤（仅对开启 shell_dr 的单位生效，不破坏旧测试）
	var armor_mul=1.0-(float(t.get("shell_dr",0.0)) if t.shell>0 else 0.0)
	var points=roundi(damage*taken_mul*dealt_mul*armor_mul)
	# 敌方护盾先吸收伤害
	if float(t.get("shield",0.0))>0.0 and clock<int(t.get("shield_end",0)):
		var abs_sh=minf(float(t.shield),float(points))
		t.shield-=abs_sh
		points-=roundi(abs_sh)
		if t.shield<=0.01:
			t.shield=0.0
			note("shield_break",src,i,0,"敌方护盾击碎")
			_trigger_anchor_followup(ctx)
	var was_alive:bool=t.hp>0
	dealt+=mini(t.hp,points)
	t.hp=maxi(0,t.hp-points)
	if was_alive and t.hp<=0:
		spider_corpses=mini(6,spider_corpses+1)
		if int(t.get("whip_mark_end",0))>clock:
			t["whip_mark_end"]=0
			_spawn_maggots(2,0)
	if src>=0 and points>0:
		last_damage_clock=clock
	if ctx!=null and src>=0 and src<ids.size():
		if int(ids[src])!=39:_on_natural_attack_for_passive(ctx,src,i)
		_on_recoil_natural_attack(ctx,src)
		if int(ids[src])>=0 and Registry.has_tag(int(ids[src]),"pierce"):
			_detonate_ember_fuses(ctx)
		# 49 分流隔膜心：增强下一件自然攻击首击穿排 50% 伤（单敌/已穿排改+20韧）
		if shunt_end>0 and clock<=shunt_end and not shunt_used and src!=2:
			if shunt_target_slot<0 or shunt_target_slot==src:
				if int(ids[src])<0 or Registry.has_tag(int(ids[src]),"attack"):
					shunt_used=true
					shunt_end=0
					var i_row:int=int(targets[i].get("row",1 if i>0 else 0))
					var other_hit:=false
					for tj in targets.size():
						if tj!=i and active(tj) and int(targets[tj].get("row",1 if tj>0 else 0))!=i_row:
							other_hit=true
							hit(tj,maxi(1,roundi(float(points)*0.5)),src,null,0)
					if not other_hit and active(i):
						hit(i,0,src,null,20)
					note("shunt",2,i,points,"分流隔膜心 · 首击穿排分流")
	if src==0 and mut_next_main_fragile and active(i):
		mut_next_main_fragile=false
		apply_status(i,"fragile",1,350)
	# 稀缺威能：圣膏回流（同名唯一取高，伤害的 15%/22%/30% 转护膜与圣膏）
	var il_tier=int(relic_tiers.get("relic_ichor_leech",0))
	if il_tier>0 and src>=0 and points>0:
		var leech=float(points)*[0.0,0.15,0.22,0.30][mini(3,il_tier)]
		add_ward(leech,"relic_ichor",300,0.0,false)
	# 常规词缀：余烬回响（命中灼烧目标给随机火器官 -0.8s CD）
	if src>=0 and effects.has(src) and str(effects[src].get("innate",""))=="ember_echo" and t.burn>0:
		for s in 6:
			if s!=src and slot_active(s) and ids[s] in BURN and cd[s]>0:
				cd[s]=maxi(0,cd[s]-80)
				break
	if float(t.get("brand_judge_end",0))>clock and src>=0:
		t.brand_judge=float(t.get("brand_judge",0.0))+float(points)
	hits+=1
	streak=streak+1 if clock-last_hit<=165 else 1
	last_hit=clock
	peak=maxi(peak,streak)
	pulse.emit("damage",src,i,points,"")
	if t.shell>0 and force>0:
		var p_mult=(1.5 if clock<t.marked else 1.0)*(1.0+(0.04*frenzy if frenzy>0 and clock<frenzy_end else 0.0))
		if is_frozen(i):p_mult*=1.60
		if src>=0:
			var st_poise:=slot_tier(src)
			if st_poise>0:p_mult*=(1.0+0.03*float(st_poise))
			if src<ids.size() and int(ids[src]) not in [0,2] and slot_branch_index(src,"3")==0:
				p_mult*=1.15
		if heart=="heart_abyss" and src>=0:p_mult*=1.25
		if heart=="heart_mimic" and mimic_stacks>0:p_mult*=(1.0+0.05*float(mimic_stacks))
		if gene_seeds.gland=="seed_ocular_node":p_mult*=1.15
		if gene_seeds.frame=="seed_fetal_coil":p_mult*=0.90
		if has_mutation("mut_shell_shatter") and src>=0:p_mult*=1.30
		if has_mutation("mut_pact_glass") and src>=0:p_mult*=1.25
		if has_mutation("mut_sync_surge") and src>=0 and (mut_sync_surge_active or clock<overclock_end):p_mult*=1.25
		t.shell=maxi(0,t.shell-roundi(force*p_mult))
		if t.shell==0:
			_on_shell_break(i,src,ctx)
	if t.hp>0:return
	t.respawn=clock+250
	# 孢蚀死亡向邻排传染半数层数
	if int(t.get("blight",0))>=2:
		var spread=int(t.blight)/2
		for j in targets.size():
			if j!=i and active(j):
				apply_status(j,"blight",spread)
		note("blight",src,i,spread,"孢蚀传染 ×%d"%spread)
	if has_mutation("mut_spore_bloom") and int(t.get("blight",0))>0:
		eggs=mini(6,eggs+1)
		heal_player(float(max_hp)*0.04,"mutation")
		note("mutation",2,i,1,"腐毯蔓生 · +1养料 +4%血")
	if ids[2]==5 and t.blood>0:
		eggs=mini(6,eggs+1)
		note("egg",src,2,eggs,"流血击杀  →  母巢储卵 ×%d"%eggs)
	if src==1 and ids[1]==3:heal_player(6,"tentacle")
	_trigger_shoulder_maw()
	note("kill",src,i,0)

func slice_target(i,ctx):
	if not active(i):return
	var t=targets[i]
	mark(i,false,3)
	var count=t.blood
	var variant=str(effects[0].get("faction_variant","")) if effects.has(0) else ""
	var trigger_blood_siphon=false
	if count>=8:
		t.blood=0
		_record_resonance("loop_blood")
		if has_mutation("mut_blood_siphon"):
			add_ward(14.0,"mut_blood_siphon",400,0.0,false)
			trigger_blood_siphon=true
			note("mutation",0,i,14,"血月反刍 · +14护膜 +脆化")
		note("reap",0,i,8,"八层耗尽  ·  血月收割")
		hit(i,58,0,ctx,24)
		_trigger_fester_rot(i)
		heal_player(5+(float(max_hp)*0.04 if gene_seeds.gland=="seed_leech_nest" else 0.0),"harvest")
		if ichor_enabled:add_ichor(29.0)
		if variant=="brood_hive" and ids[2]==5:
			eggs=mini(6,eggs+1)
			note("egg",0,2,eggs,"母群血镰 · 收割产卵 ×%d"%eggs)
	elif count>=5:
		_record_resonance("loop_blood")
		if has_mutation("mut_blood_siphon"):
			add_ward(14.0,"mut_blood_siphon",400,0.0,false)
			trigger_blood_siphon=true
			note("mutation",0,i,14,"血月反刍 · +14护膜 +脆化")
		note("moon",0,i,count,"五层贯穿  ·  血月斩")
		var moon_any=false
		for j in targets.size():
			if active(j):
				moon_any=true
				hit(j,14,0,ctx,6)
		if moon_any:_on_full_row_hit("血月贯穿清群")
		if variant=="brood_hive" and ids[2]==5:
			eggs=mini(6,eggs+1)
			note("egg",0,2,eggs,"母群血镰 · 血月产卵 ×%d"%eggs)
	hit(i,21,0,ctx,11)
	if trigger_blood_siphon:
		mut_next_main_fragile=true
	if variant=="brass_order":
		mark(i,true,1)
		grant_overclock(1.25,220,"修会血镰 · 超频 1.25×")
	elif variant=="heretic_lab":
		apply_status(i,"brand_hex",1,350)
		self_inflict_damage(float(hp)*0.02,"渎神血镰 · 献血")
		add_frenzy(2)
		pressure=mini(100,pressure+4)
	if ids[2]==5 and linked and ctx!=null:
		send_signal(ctx,0,4,150)
		primed_fire=true

func boiler(ctx):
	var total=0
	var hit_any=false
	var old=targets[victim()].burn
	for j in targets.size():
		if not active(j):continue
		hit_any=true
		var t=targets[j]
		total+=t.burn
		var n=t.burn
		t.burn=0
		hit(j,6+6*n,2,ctx,7)
		var used_thermal:=false
		if n>0 and (int(t.get("frost",0))>=3 or is_frozen(j)):
			used_thermal=true
			_trigger_thermal_shock(j)
		# 跨系共鸣：毒火爆燃（引爆灼烧命中 ≥3 层孢蚀时提前引爆孢蚀；若火已用于热爆则不再引信）
		if n>0 and not used_thermal and int(t.get("blight",0))>=3:
			var bl=int(t.blight)
			t.blight=0
			_record_resonance("blight_burn")
			note("resonate",2,j,bl,"毒火爆燃  ·  引爆孢蚀 ×%d"%bl)
			hit(j,10*bl,2,ctx,6)
		mark(j,true,1)
	if hit_any:_on_full_row_hit("锅炉引爆清群")
	if total>0:
		_record_resonance("loop_boiler")
		note("ignite",2,0,total,"锅炉引爆  ×%d 层"%total)
		if has_mutation("mut_ember_spill"):
			var rk=str(ctx.id) if ctx!=null else str(clock)
			if not mut_ember_used_roots.has(rk):
				mut_ember_used_roots[rk]=true
				var cands_nf:Array=[]
				for s in 6:
					if s!=2 and slot_active(s) and cd[s]>0 and ids[s] not in BURN:cands_nf.append(s)
				if not cands_nf.is_empty():
					var pick_s=int(cands_nf[seed_rng.randi_range(0,cands_nf.size()-1)])
					cd[pick_s]=maxi(0,cd[pick_s]-120)
					note("mutation",2,pick_s,120,"过热外泄 · 非火 −1.2s")
		if ctx!=null and broadcast_enabled:
			broadcasts+=1
			var step_bonus=boiler_bonus
			boiler_bonus=0
			for s in 6:
				if s!=2 and slot_active(s) and is_burn_slot(s):send_signal(ctx,2,s,200+step_bonus,NORMAL,old,1,true)

func begin(slot,kind,source):
	last[slot]=clock
	stats[slot][kind]+=1
	casts.append([clock,slot,kind,source.id])
	if kind!=FREE:
		cd[slot]=slot_cd_max(slot)
		due[slot]=-1
		if kind==NORMAL and balance_bank>0 and slot_is_active_cast(slot):
			var apply_b:int=mini(cd[slot],balance_bank)
			cd[slot]=maxi(0,cd[slot]-apply_b)
			balance_bank=0
			note("balance",2,slot,apply_b,"逆转摆轮 · 释放暂存 −%.1fs"%(apply_b*0.01))
	if kind==NORMAL:
		natural_this_step.append(slot)
		var irritable=effects.has(slot) and effects[slot].instinct=="irritable"
		if irritable and stats[slot][NORMAL]==1:effect_note(slot,victim(),"暴躁首击")
		if clock>=until+250 or until==0:
			var active_n:=0
			for s_i in ids.size():
				if slot_is_active_cast(s_i):active_n+=1
			var is_claw=(slot==0 and int(ids[0])<0)
			if active_n<=0:
				return
			var base_p:int
			if active_n>=6:
				base_p=8 if gene_seeds.frame=="seed_ossmodula" else 9
			elif active_n<=1:
				if is_claw:
					base_p=13 if gene_seeds.frame=="seed_ossmodula" else 14
				else:
					base_p=20 if gene_seeds.frame=="seed_ossmodula" else 22
			else:
				base_p=[15,13,11,10][active_n-2]-(1 if gene_seeds.frame=="seed_ossmodula" else 0)
			pressure_fraction+=18 if irritable else 0
			pressure=mini(100,pressure+base_p+floori(pressure_fraction*.1))
			pressure_fraction%=10
		# 背脊泄压骨刺：暴走期间自然出手溅射骨刺碎伤
		if gene_seeds.dermal=="seed_vent_spines" and clock<until:
			for tj in targets.size():
				if active(tj):hit(tj,10,-1,null,4)
		# 三大终局阵营变体与溢流词缀（自然出手触发）
		if effects.has(slot):
			var fv=str(effects[slot].get("faction_variant","wild"))
			var v=victim()
			if active(v):
				if fv=="bone_court":
					add_ward(6.0,"bone_court",300,0.0,false)
					apply_status(v,"brand_judge",1,350)
				elif fv=="rot_garden":
					apply_status(v,"blight",1,600)
					heal_player(float(max_hp)*0.02,"variant")
				elif fv=="deep_abyss":
					apply_status(v,"stasis",1,500)
			if str(effects[slot].get("innate",""))=="overflow":
				for tj in targets.size():
					if tj!=v and active(tj):
						mark(tj,ids[slot] in BURN,1)
						break
			# 全 72 器官通用 +3 / +5 / +8 分支实战效果（0/2 号保留既有专属 +3/+5 逻辑）
			var spid:=int(ids[slot])
			if spid>=0 and spid not in [0,2]:
				var b3i:=slot_branch_index(slot,"3")
				if b3i==0 and not Registry.has_tag(spid,"attack"):
					add_ward(8.0,"branch3",300,0.0,false)
				elif b3i==1 and active(v):
					var btags:Array=Registry.tags_of(spid)
					if "burn" in btags or "detonate_burn" in btags:apply_status(v,"burn",1)
					elif "bleed" in btags or "reap" in btags:apply_status(v,"bleed",1)
					elif "blight" in btags:apply_status(v,"blight",1)
					elif "frost" in btags:apply_status(v,"frost",1)
					elif "stasis" in btags or "arc" in btags:apply_status(v,"stasis",1)
					elif "fragile" in btags:apply_status(v,"fragile",1)
					else:add_ward(8.0,"branch3",300,0.0,false)
				var b5i:=slot_branch_index(slot,"5")
				if b5i==0:
					var best_s:=-1
					for os in 6:
						if os!=slot and slot_active(os) and cd[os]>0 and (best_s<0 or cd[os]>cd[best_s]):
							best_s=os
					if best_s>=0:cd[best_s]=maxi(0,cd[best_s]-60)
				elif b5i==1:
					pressure=mini(100,pressure+6)
					if Registry.has_tag(spid,"brood") or Registry.has_tag(spid,"summon"):
						eggs=mini(6,eggs+1)
					else:
						add_ward(10.0,"branch5",300,0.0,false)
			var b8:=str(effects[slot].get("branch8",""))
			if b8=="ult_overdrive":
				grant_overclock(1.25,150,"+8 终极超频")
			elif b8=="ult_siphon":
				heal_player(float(max_hp)*0.04,"ult_siphon")
				add_ward(12.0,"ult_siphon",350,0.0,false)
				var best_u:=-1
				for os in 6:
					if os!=slot and slot_active(os) and cd[os]>0 and (best_u<0 or cd[os]>cd[best_u]):
						best_u=os
				if best_u>=0:cd[best_u]=maxi(0,cd[best_u]-80)
		# 32 异端裂变脊柱：主臂(0)与背部(4)自然发动互减 1.0s（若另一臂非主动则每2次给6膜）
		if int(ids[2])==32 and slot in [0,4]:
			var other_s:int=4 if slot==0 else 0
			if slot_is_active_cast(other_s) and Registry.slot_of(int(ids[other_s]))==0:
				cd[other_s]=maxi(0,cd[other_s]-100)
				note("fission",2,other_s,100,"裂变脊柱 · 双臂互催 −1.0s")
			else:
				fission_fallback_count+=1
				if fission_fallback_count>=2:
					fission_fallback_count=0
					add_ward(6.0,"fission_spine",300,0.0,false)
					note("fission",2,0,6,"裂变脊柱 · 补膜 +6")
	pulse.emit("cast",slot,kind,source.id,"")

func perform(slot,ctx,stored=0,joined=false):
	var i=victim()
	if int(ids[slot])<0:
		if slot==0 and active(i):
			hit(i,CLAW_DMG,0,ctx,CLAW_FORCE)
		return
	match ids[slot]:
		0:
			if effects.has(slot):
				arm_attack(slot,ctx,joined)
				return
			var drill_any=false
			for j in targets.size():
				if active(j):
					drill_any=true
					mark(j,true,3)
					hit(j,28,0,ctx,36 if joined and j==0 else 21)
			if drill_any:_on_full_row_hit("肉钻贯穿清群")
		1:slice_target(rear() if joined else i,ctx)
		2:
			# 锯盾改造为：分层数值护膜（15 基础，随阶级提升）+ 3.8s 反击姿态
			var tier_bonus=int(effects[1].get("tier",0))*2 if effects.has(1) else 0
			add_ward(15.0+tier_bonus,"saw_shield",400,0.0)
			barrier={"source":ctx}
			shield_end=clock+380
		3:
			var j=rear()
			targets[j].drag=clock+185
			targets[j].weak=clock+250
			mark(j,false,1)
			hit(j,11,1,ctx,6)
			_on_enemy_displaced(j)
			heal_player(4,"tentacle")
			send_signal(ctx,1,0,120)
		4:boiler(ctx)
		5:
			var used_eggs=mini(4,eggs)
			var swarm=2+used_eggs
			eggs=maxi(0,eggs-used_eggs)
			if used_eggs>0:_record_resonance("loop_brood")
			note("swarm",2,i,swarm,"母巢破壳  ·  血虱 ×%d"%swarm)
			for n in swarm:launch(i,2,n,ctx)
		6:
			targets[i].marked=clock+400
			hit(i,4,3,ctx)
		7:
			var j=i if targets[i].shell<int(targets[i].get("max_shell",60)) else 0
			if not active(j):j=i
			var count=6+maxi(stored,targets[j].burn)
			note("rocket",4,j,count,"蜂巢齐射  ·  微弹 ×%d"%count)
			if primed_fire:
				mark(j,true,1)
				primed_fire=false
			for n in count:launch(j,4,n,ctx)
		8:
			mark(0,true,2)
			hit(0,11,5,ctx,11)
			if next_hit-clock<=80:next_hit+=38
			if not joined:send_signal(ctx,5,0,150)
		9:
			var j=rear()
			mark(j,false,3)
			targets[j].drag=clock+70
			hit(j,8,5,ctx,8)
			send_signal(ctx,5,1,0,RESET)
		11:
			# 11 发条撞锤臂：挑身后有敌的前排；撞击 32 伤、26 韧；撞到后排各 14 伤并延后 0.4s；孤敌或无后排追加 16 韧
			var front_idx:=-1
			var back_list:Array=[]
			for j in targets.size():
				if not active(j):continue
				var r_j:=int(targets[j].get("row",1 if j>0 else 0))
				if r_j==0 and front_idx<0:front_idx=j
				elif r_j==1:back_list.append(j)
			var primary:int=front_idx if (front_idx>=0 and not back_list.is_empty()) else i
			if not active(primary):return
			var pushed_any:=false
			var p_row:=int(targets[primary].get("row",1 if primary>0 else 0))
			if p_row==0 and not back_list.is_empty():
				hit(primary,32,slot,ctx,26)
				_on_enemy_displaced(primary)
				for bj in back_list:
					if active(bj):
						pushed_any=true
						hit(bj,14,slot,ctx,0)
						_delay_enemy_cast(bj,40)
				note("ram",slot,primary,32,"发条撞锤 · 撞排延后")
			else:
				hit(primary,32,slot,ctx,42)
				note("ram",slot,primary,32,"发条撞锤 · 重桩破韧")
			if ctx!=null:_on_natural_attack_for_passive(ctx,slot,primary)
		24:
			# 24 骨膜腐翼：全场各 14 伤，耗半数血层(向上取整)每层+5伤回1%(总上限8%)；耗满5层主臂-1.5s；无血则各挂2血
			var total_consumed:=0
			var hit_list:Array=[]
			for j in targets.size():
				if active(j):hit_list.append(j)
			for j in hit_list:
				var bl:=int(targets[j].blood)
				var take:=ceili(float(bl)*0.5) if bl>0 else 0
				if take>0:
					targets[j].blood=maxi(0,bl-take)
					total_consumed+=take
				hit(j,14+5*take,slot,ctx,4)
				if take>0:_trigger_fester_rot(j)
			if total_consumed>0:
				var heal_pct:=minf(0.08,0.01*float(total_consumed))
				heal_player(float(max_hp)*heal_pct,"rot_wings")
				note("wings",slot,i,total_consumed,"骨膜腐翼 · 耗血 ×%d"%total_consumed)
				if total_consumed>=5:
					send_signal(ctx,slot,0,150)
			else:
				for j in hit_list:
					if active(j):mark(j,false,2)
				note("wings",slot,i,2,"骨膜腐翼 · 割血 ×2")
			if ctx!=null and not hit_list.is_empty():_on_natural_attack_for_passive(ctx,slot,hit_list[0])
		46:
			# 46 肋骨炮膛：双排6骨弹各5伤平分，末弹打最薄甲14韧；单体收束32伤20韧骨矛（实体弹）
			var alive_list:Array=[]
			for j in targets.size():
				if active(j):alive_list.append(j)
			if alive_list.size()==1:
				var t0:=int(alive_list[0])
				note("rib",slot,t0,32,"肋骨炮膛 · 收束骨矛")
				flights.append([clock+34,t0,slot,ctx,{"dmg":32,"force":20,"projectile":true}])
			elif alive_list.size()>1:
				var fronts:Array=[]
				var backs:Array=[]
				for j in alive_list:
					if int(targets[j].get("row",1 if j>0 else 0))==0:fronts.append(j)
					else:backs.append(j)
				if fronts.is_empty():fronts=alive_list.duplicate()
				if backs.is_empty():backs=alive_list.duplicate()
				var thinnest:int=alive_list[0]
				for j in alive_list:
					if int(targets[j].shell)>0 and (int(targets[thinnest].shell)<=0 or int(targets[j].shell)<int(targets[thinnest].shell)):
						thinnest=j
				note("rib",slot,i,6,"肋骨炮膛 · 6 骨弹")
				for n in 6:
					var dst:int=fronts[n%fronts.size()] if n<3 else backs[(n-3)%backs.size()]
					if n==5:dst=thinnest
					flights.append([clock+30+n*5,dst,slot,ctx,{"dmg":5,"force":14 if n==5 else 0,"projectile":true}])
		59:
			# 59 翻壳蟹背：3s内下一次直击减免至多12并反掷16伤16韧；落空滚向前排各12伤
			crab_shell={"end":clock+300,"ctx":ctx}
			note("shell",slot,0,12,"翻壳蟹背 · 合壳待反")
		14:
			# 14 腐肉鞭触：先抽后排/治疗，20伤2孢，标4s死孵2蛆各9伤；再抽/到期孵1蛆
			var t14:int=rear()
			if not active(t14):t14=i
			if active(t14):
				if int(targets[t14].get("whip_mark_end",0))>clock:
					_spawn_maggots(1,slot)
				targets[t14]["whip_mark_end"]=clock+400
				apply_status(t14,"blight",2)
				hit(t14,20,slot,ctx,0)
				note("whip",slot,t14,20,"腐肉鞭触 · 挂孢标记")
		16:
			# 16 骸骨迫击炮臂：打最密集排(平手后排)，落点30伤2脆，同排其余12伤；耗1养料追加半伤炮
			var fr16:Array=[]
			var bk16:Array=[]
			for j in targets.size():
				if not active(j):continue
				if int(targets[j].get("row",1 if j>0 else 0))==0:fr16.append(j)
				else:bk16.append(j)
			var pick_row:Array=bk16 if (bk16.size()>=fr16.size() and not bk16.is_empty()) else fr16
			if pick_row.is_empty():return
			var center:int=int(pick_row[0])
			var spend_nut:bool=eggs>0 and not bool(auto_policy.get("reserve_nutrient",false))
			if spend_nut:eggs-=1
			note("mortar",slot,center,30,"骸骨迫击炮 · 轰排"+(" +养料追炮" if spend_nut else ""))
			flights.append([clock+36,center,slot,ctx,{"dmg":30,"force":0,"projectile":true,"fragile":2,"row_splash":12,"row_list":pick_row.duplicate()}])
			if spend_nut:
				flights.append([clock+56,center,slot,null,{"dmg":15,"force":0,"projectile":false,"fragile":0,"row_splash":6,"row_list":pick_row.duplicate()}])
		22:
			# 22 蜕壳重钳：夹甲最厚部位，18伤26韧，补1蜕壳(已有改8膜)
			var t22:int=i
			var best_sh:int=-1
			for j in targets.size():
				if active(j) and int(targets[j].shell)>best_sh:
					best_sh=int(targets[j].shell)
					t22=j
			if active(t22):
				hit(t22,18,slot,ctx,26)
				if molt_stacks<=0:
					add_molt(1)
					note("pincer",slot,t22,26,"蜕壳重钳 · +1蜕壳")
				else:
					add_ward(8.0,"molt_pincer",350,0.0,false)
					note("pincer",slot,t22,8,"蜕壳重钳 · 备用8膜")
		23:
			# 23 多联追踪飞弹荚：4重弹各11伤6韧(实体弹)，命中破口/有火溅同排5伤(单敌首溅+12韧)
			var alive23:Array=[]
			for j in targets.size():
				if active(j):alive23.append(j)
			if alive23.is_empty():return
			var splash_counts:Dictionary={}
			note("missile",slot,i,4,"追踪飞弹荚 · 4 重弹")
			for n in 4:
				var dst:int=int(alive23[n]) if n<alive23.size() else i
				flights.append([clock+34+n*7,dst,slot,ctx,{"dmg":11,"force":6,"projectile":true,"missile_splash":true,"splash_counts":splash_counts}])
		33:
			# 33 火控测距棱镜头：聚光12伤2火，开4s场域(自然实体弹分裂1枚半伤弹)
			if active(i):
				mark(i,true,2)
				hit(i,12,slot,ctx,0)
			prism_end=clock+400
			note("prism",slot,i,12,"火控棱镜 · 4s 弹道场域")
		37:
			# 37 液压锚定重足：锁最接近破甲/破盾目标，踩12伤18韧获12膜；4s内破甲/破盾主臂免费追击
			var t37:int=i
			var best_low:int=999999
			for j in targets.size():
				if active(j) and int(targets[j].shell)>0 and int(targets[j].shell)<best_low:
					best_low=int(targets[j].shell)
					t37=j
			add_ward(12.0,"hydraulic_anchor",400,0.0,false)
			anchor_watch_end=clock+400
			anchor_triggered=false
			if active(t37):
				hit(t37,12,slot,ctx,18)
			note("anchor",slot,t37,12,"液压锚定 · +12膜破拆追击")
		40:
			# 40 棘轮绞索：拴前排与后排各12伤，留3s；首次位移各16伤；到期未移各8伤(独敌+16韧)
			var a40:int=-1
			var b40:int=-1
			for j in targets.size():
				if not active(j):continue
				var rj:int=int(targets[j].get("row",1 if j>0 else 0))
				if rj==0 and a40<0:a40=j
				elif rj==1 and b40<0:b40=j
			if a40<0:a40=i
			if active(a40):hit(a40,12,slot,ctx,0)
			if b40>=0 and active(b40):hit(b40,12,slot,ctx,0)
			snare={"a":a40,"b":b40,"end":clock+300,"moved":false,"ctx":ctx}
			note("snare",slot,a40,12,"棘轮绞索 · 锚定拴绳")
		45:
			# 45 双瓣鳃心：吸吐交替；吸14膜4s，吐消耗剩余鳃膜打前排14+余、后排半伤
			if not gill_exhale:
				gill_exhale=true
				add_ward(14.0,"gill_heart",400,0.0,false)
				note("gill",slot,0,14,"双瓣鳃心 · 吸气 +14鳃膜")
			else:
				gill_exhale=false
				var rem:float=_consume_gill_ward()
				var main_d:int=14+roundi(rem)
				var back_d:int=roundi(float(main_d)*0.5)
				for j in targets.size():
					if not active(j):continue
					var rj:int=int(targets[j].get("row",1 if j>0 else 0))
					hit(j,main_d if rj==0 else back_d,slot,ctx,0)
				note("gill",slot,i,main_d,"双瓣鳃心 · 吐气水刃 %d"%main_d)
		52:
			# 52 嗅血裂吻：扑生命比例最低者，19伤2血；命中前≤35%回5%；咬死追12伤(最后1敌+1养料)
			var t52:int=i
			var best_ratio:float=2.0
			for j in targets.size():
				if not active(j):continue
				var rat:float=float(targets[j].hp)/maxf(1.0,float(targets[j].maximum))
				if rat<best_ratio:
					best_ratio=rat
					t52=j
			if active(t52):
				if best_ratio<=0.35:
					heal_player(float(max_hp)*0.05,"blood_snout")
				mark(t52,false,2)
				hit(t52,19,slot,ctx,0)
				note("snout",slot,t52,19,"嗅血裂吻 · 撕咬")
				if not active(t52):
					var chased:=false
					for j in targets.size():
						if active(j):
							hit(j,12,slot,null,0)
							chased=true
							break
					if not chased:
						eggs=mini(6,eggs+1)
		57:
			# 57 剥壳啄喙：优先最薄甲壳15伤24韧，啄破补12膜；无甲啄本体23伤+4膜
			var t57:int=-1
			var thin_sh:int=999999
			for j in targets.size():
				if active(j) and int(targets[j].shell)>0 and int(targets[j].shell)<thin_sh:
					thin_sh=int(targets[j].shell)
					t57=j
			if t57>=0:
				var had_sh:bool=targets[t57].shell>0
				hit(t57,15,slot,ctx,24)
				if had_sh and targets[t57].shell==0:
					add_ward(12.0,"shell_beak",350,0.0,false)
					note("beak",slot,t57,12,"剥壳啄喙 · 啄破 +12膜")
				else:
					note("beak",slot,t57,24,"剥壳啄喙 · 啄甲")
			elif active(i):
				hit(i,23,slot,ctx,0)
				add_ward(4.0,"shell_beak",350,0.0,false)
				note("beak",slot,i,23,"剥壳啄喙 · 啄体 +4膜")
		60:
			# 60 排液虹吸管：前排吸14伤，1s后缺血≥8%回7%，否则喷后排各16伤(满血独敌喷原敌)
			var t60:int=0 if active(0) else i
			if active(t60):
				hit(t60,14,slot,ctx,0)
			siphon_queue.append({"at":clock+100,"target":t60,"ctx":ctx})
			note("siphon",slot,t60,14,"排液虹吸 · 蓄液")
		64:
			# 64 掘泥钩足：钻向后排21伤18韧顶到前排2s；无后排改下方刺入30韧
			var t64:int=-1
			for j in targets.size():
				if active(j) and int(targets[j].get("row",1 if j>0 else 0))==1:
					t64=j
					break
			if t64>=0:
				targets[t64].drag=clock+200
				hit(t64,21,slot,ctx,18)
				_on_enemy_displaced(t64)
				note("burrow",slot,t64,21,"掘泥钩足 · 顶出后排")
			elif active(i):
				hit(i,21,slot,ctx,30)
				note("burrow",slot,i,30,"掘泥钩足 · 地刺破韧")
		65:
			# 65 飞轮滑足：沿人多排滑过(优先前排)各13伤；多敌首敌撞邻位双方+8伤；单敌撞墙+14伤10韧
			var fr65:Array=[]
			var bk65:Array=[]
			for j in targets.size():
				if not active(j):continue
				if int(targets[j].get("row",1 if j>0 else 0))==0:fr65.append(j)
				else:bk65.append(j)
			var row65:Array=fr65 if (fr65.size()>=bk65.size() and not fr65.is_empty()) else bk65
			if row65.is_empty():return
			for j in row65:
				hit(int(j),13,slot,ctx,0)
			if row65.size()>=2:
				var a65:int=int(row65[0])
				var b65:int=int(row65[1])
				if active(a65):hit(a65,8,slot,ctx,0)
				if active(b65):hit(b65,8,slot,ctx,0)
				_on_enemy_displaced(a65)
				note("skate",slot,a65,21,"飞轮滑足 · 撞邻滑斩")
			else:
				var solo65:int=int(row65[0])
				if active(solo65):hit(solo65,14,slot,ctx,10)
				note("skate",slot,solo65,27,"飞轮滑足 · 撞墙重击")
		10:
			# 10 啮骨链锯臂：优先护膜/裂甲，0.6s锯4次每段7伤1血，碎膜后余段+3伤；末段留余烬引火线
			var t10:int=i
			for j in targets.size():
				if active(j) and float(targets[j].get("shield",0.0))>0.0:
					t10=j
					break
			note("chainsaw",slot,t10,28,"啮骨链锯 · 4 段锯切")
			var saw_state:Dictionary={"broke_shield":false}
			for n in 4:
				flights.append([clock+15*n,t10,slot,ctx,{"dmg":7,"force":0,"projectile":false,"chainsaw":true,"saw_state":saw_state,"bleed":1,"last_multi":n==3}])
		38:
			# 38 自缝针线臂：恢复8%生命并移除1层流血，治疗前生命<40%再补4%
			var low40:bool=hp*100<max_hp*40
			if int(player_statuses.get("bleed",0))>0:
				player_statuses["bleed"]=maxi(0,int(player_statuses["bleed"])-1)
			var pct:float=0.12 if low40 else 0.08
			heal_player(float(max_hp)*pct,"suture_needle")
			note("suture",slot,0,roundi(pct*100),"自缝针线 · 回复 %d%%"%roundi(pct*100))
		18:
			# 18 巨口吞噬胃囊：非首领≤30%立吞产2养料并吐28伤骨炮；否则咬最弱者24伤12韧+1养料
			var devour_t:int=-1
			for j in targets.size():
				if not active(j):continue
				var is_boss_u:bool=(j==0 and int(targets[j].maximum)>=500)
				if not is_boss_u and targets[j].hp*100<=targets[j].maximum*30:
					devour_t=j
					break
			if devour_t>=0:
				targets[devour_t].hp=0
				spider_corpses=mini(6,spider_corpses+1)
				eggs=mini(6,eggs+2)
				note("maw",slot,devour_t,2,"巨口胃囊 · 吞杀 +2养料")
				var next_e:int=victim()
				if active(next_e):
					flights.append([clock+34,next_e,slot,ctx,{"dmg":28,"force":0,"projectile":true}])
			else:
				var weak_t:int=i
				for j in targets.size():
					if active(j) and targets[j].hp<targets[weak_t].hp:weak_t=j
				if active(weak_t):
					hit(weak_t,24,slot,ctx,12)
					eggs=mini(6,eggs+1)
					note("maw",slot,weak_t,24,"巨口胃囊 · 啃咬 +1养料")
		20:
			# 20 炼金输血针：针刺14伤1脆；压力>=90或暴走改抽血(回4%，流血再+2%)，否则推压+18、+2狂怒
			if active(i):
				apply_status(i,"fragile",1)
				hit(i,14,slot,ctx,0)
			if pressure>=90 or clock<until:
				var pct20:float=0.06 if (active(i) and int(targets[i].blood)>0) else 0.04
				heal_player(float(max_hp)*pct20,"alchemical_needle")
				note("needle",slot,i,roundi(pct20*100),"输血针 · 抽血回 %d%%"%roundi(pct20*100))
			else:
				pressure=mini(100,pressure+18)
				add_frenzy(2)
				note("needle",slot,i,18,"输血针 · 推压 +18 · 狂怒 +2")
		43:
			# 43 断肢缝线钳：夹16伤16韧，留5s借招副本窗；到期未借射14伤缝针(实体弹)
			if active(i):
				hit(i,16,slot,ctx,16)
			suture_borrow_end=clock+500
			suture_borrow_used=false
			note("pliers",slot,i,16,"断肢缝线钳 · 缝合留窗")
		44:
			# 44 双管血铳：多敌交替左管(前排19伤2血)/右管(后排24伤)；独敌双管同发各13伤合1血(实体弹)
			var alive44:Array=[]
			for j in targets.size():
				if active(j):alive44.append(j)
			if alive44.size()==1:
				var u0:int=int(alive44[0])
				mark(u0,false,1)
				flights.append([clock+24,u0,slot,ctx,{"dmg":13,"force":0,"projectile":true}])
				flights.append([clock+32,u0,slot,ctx,{"dmg":13,"force":0,"projectile":false}])
				note("blood_gun",slot,u0,26,"双管血铳 · 双管齐发")
			elif alive44.size()>1:
				if not blood_gun_right:
					blood_gun_right=true
					var fr44:int=0 if active(0) else int(alive44[0])
					mark(fr44,false,2)
					flights.append([clock+24,fr44,slot,ctx,{"dmg":19,"force":0,"projectile":true}])
					note("blood_gun",slot,fr44,19,"双管血铳 · 左管挂血")
				else:
					blood_gun_right=false
					var bk44:int=rear()
					flights.append([clock+24,bk44,slot,ctx,{"dmg":24,"force":0,"projectile":true}])
					note("blood_gun",slot,bk44,24,"双管血铳 · 右管越排")
		29:
			# 29 深渊痛觉圣心：全场血咒+12伤；生命>25%自损当前生命8%
			for j in targets.size():
				if active(j):
					apply_status(j,"brand_hex",1,350)
					hit(j,12,slot,ctx,0)
			if hp*100>max_hp*25:
				self_inflict_damage(float(hp)*0.08,"深渊痛觉圣心 · 献血")
			note("pain_heart",slot,0,12,"深渊痛觉圣心 · 全场血咒")
		50:
			# 50 蜕生茧腔：套22膜2s；提前碎茧喷前排24伤；完整蜕出+1蜕壳(已有回5%)
			add_ward(22.0,"molt_cocoon",200,0.0,false)
			cocoon_end=clock+200
			cocoon_broken=false
			note("cocoon",slot,0,22,"蜕生茧腔 · 结茧 22膜")
		53:
			# 53 炉渣吞口：取主目标至多2火(支持keep_burn_for_boiler留1火)射渣弹；无火喷14伤2火
			if active(i):
				var cur_b:int=int(targets[i].burn)
				var keep_one:bool=bool(auto_policy.get("keep_burn_for_boiler",false))
				var avail:int=maxi(0,cur_b-(1 if keep_one else 0))
				var take:int=mini(2,avail)
				if take>0:
					targets[i].burn=maxi(0,cur_b-take)
					var d53:int=18+7*take
					flights.append([clock+26,i,slot,ctx,{"dmg":d53,"force":10,"projectile":true}])
					note("slag",slot,i,d53,"炉渣吞口 · 吞%d火射渣弹"%take)
				else:
					mark(i,true,2)
					hit(i,14,slot,ctx,0)
					note("slag",slot,i,14,"炉渣吞口 · 吐火星 ×2")
		54:
			# 54 缝眼痛觉罩：闭眼2s记录最大单笔实损，睁眼反击18+2×实损(额外上限36)；无伤挂3s破口
			pain_hood_end=clock+200
			pain_hood_max_loss=0
			pain_hood_src=-1
			note("pain_hood",slot,0,0,"缝眼痛觉罩 · 闭眼记痛 2s")
		63:
			# 63 脉冲折翼：双翼交叉切前后排各14伤，交点再爆14伤14韧；独敌双翼各中+交点
			var alive63:Array=[]
			for j in targets.size():
				if active(j):alive63.append(j)
			if alive63.size()==1:
				var s63:int=int(alive63[0])
				hit(s63,14,slot,ctx,0)
				hit(s63,14,slot,ctx,0)
				hit(s63,14,slot,ctx,14)
				note("pulse_wings",slot,s63,42,"脉冲折翼 · 三段合击")
			else:
				for j in alive63:
					hit(int(j),14,slot,ctx,0)
				if active(i):hit(i,14,slot,ctx,14)
				note("pulse_wings",slot,i,28,"脉冲折翼 · 交叉切排")
		36:
			# 36 蛛皇多节步足：连刺3次各7伤末击+2血；踏1具残骸/甲片回4%且自身与主臂各-0.8s
			note("spider_leg",slot,i,21,"蛛皇步足 · 三刺")
			for n in 3:
				flights.append([clock+12*n,i,slot,ctx,{"dmg":7,"force":0,"projectile":false,"bleed":2 if n==2 else 0,"last_multi":n==2}])
			if spider_corpses>0:
				spider_corpses-=1
				heal_player(float(max_hp)*0.04,"spider_steps")
				cd[slot]=maxi(0,cd[slot]-80)
				send_signal(ctx,slot,0,80)
				note("spider_leg",slot,0,4,"蛛皇步足 · 踏骸回血减冷")
		66:
			# 66 烙铁跗足：踩16伤2火，留3s热区(位移爆14伤，未移到期灼8伤)
			if active(i):
				mark(i,true,2)
				hit(i,16,slot,ctx,0)
				hot_zone_row=int(targets[i].get("row",1 if i>0 else 0))
				hot_zone_end=clock+300
				hot_zone_moved.clear()
				note("hot_zone",slot,i,16,"烙铁跗足 · 3s 烙铁热区")
		13:
			# 13 深海霜核喷口：朝霜最多未冻目标展开扇面：主22伤2霜，其余12伤1霜；命中已冻改打20韧
			var t13:int=i
			var best_fr:int=-1
			for j in targets.size():
				if active(j) and not is_frozen(j) and int(targets[j].get("frost",0))>best_fr:
					best_fr=int(targets[j].get("frost",0))
					t13=j
			for j in targets.size():
				if not active(j):continue
				if is_frozen(j):
					hit(j,22 if j==t13 else 12,slot,ctx,20)
				else:
					apply_status(j,"frost",2 if j==t13 else 1)
					_on_mycelial_debuff(j,"frost",ctx)
					hit(j,22 if j==t13 else 12,slot,ctx,0)
			note("frost",slot,t13,22,"深海霜核 · 扇面挂霜")
		15:
			# 15 电弧骨矛：优先盾最高者24伤，跳邻位2次各10伤，各+1麻，对护膜翻倍；无邻敌回流1次+1麻
			var t15:int=i
			var best_sh15:float=-1.0
			for j in targets.size():
				if active(j) and float(targets[j].get("shield",0.0))>best_sh15:
					best_sh15=float(targets[j].get("shield",0.0))
					t15=j
			if active(t15):
				var d15:int=48 if float(targets[t15].get("shield",0.0))>0.0 else 24
				hit(t15,d15,slot,ctx,0)
				apply_status(t15,"stasis",1)
				_on_mycelial_debuff(t15,"stasis",ctx)
				_trigger_superconduct(t15)
				var jumps:=0
				for j in targets.size():
					if j!=t15 and active(j) and jumps<2:
						jumps+=1
						var dj:int=20 if float(targets[j].get("shield",0.0))>0.0 else 10
						hit(j,dj,slot,ctx,0)
						apply_status(j,"stasis",1)
						_trigger_superconduct(j)
				if jumps==0 and active(t15):
					apply_status(t15,"stasis",1)
					_trigger_superconduct(t15)
				note("arc",slot,t15,d15,"电弧骨矛 · 跳电麻痹")
		19:
			# 19 电母神经鞭：18伤2麻延后0.6s，无条或免控改附12韧；触发超导
			var ct19:int=_find_soonest_cast_to_delay(120)
			var t19:int=ct19 if ct19>=0 else i
			if active(t19):
				var del_ok:bool=_delay_enemy_cast(t19,60)
				hit(t19,18,slot,ctx,0 if del_ok else 12)
				apply_status(t19,"stasis",2)
				_on_mycelial_debuff(t19,"stasis",ctx)
				_trigger_superconduct(t19)
				note("whip_arc",slot,t19,18,"电母神经鞭 · 麻痹延后")
		41:
			# 41 滤毒鳃扇：清自身最深减益1层，向前排扇12伤1孢；净化成功额外全场1孢
			var best_k:String=""
			var best_v:int=0
			for k in ["blight","bleed","burn","fragile"]:
				if int(player_statuses.get(k,0))>best_v:
					best_v=int(player_statuses[k])
					best_k=k
			var cleansed:=false
			if best_k!="":
				player_statuses[best_k]=maxi(0,best_v-1)
				cleansed=true
			for j in targets.size():
				if not active(j):continue
				var rj:int=int(targets[j].get("row",1 if j>0 else 0))
				if rj==0:
					apply_status(j,"blight",1)
					_on_mycelial_debuff(j,"blight",ctx)
					hit(j,12,slot,ctx,0)
				if cleansed:
					apply_status(j,"blight",1)
			note("gill_fan",slot,0,12,"滤毒鳃扇 · "+("净化播孢" if cleansed else "前排播孢"))
		30:
			# 30 极寒液氮反应炉：全场16伤2霜；施放前后有冻结则超频1.25x 2.5s，没冻给6膜
			var any_fr:=false
			for j in targets.size():
				if is_frozen(j):any_fr=true
			for j in targets.size():
				if active(j):
					apply_status(j,"frost",2)
					hit(j,16,slot,ctx,0)
					if is_frozen(j):any_fr=true
			if any_fr:
				grant_overclock(1.25,250,"液氮反应炉 · 冻结超频 1.25×")
			else:
				add_ward(6.0,"cryo_reactor",350,0.0,false)
				note("frost",slot,0,6,"液氮反应炉 · 寒潮 +6膜")
		48:
			# 48 共生菌肺：优先吸各敌1孢(最多4层)生10+3*层膜3s；空场先喷全敌1孢生10膜；膜碎/到期全场1孢+8伤
			var sucked:=0
			for j in targets.size():
				if active(j) and int(targets[j].get("blight",0))>0 and sucked<4:
					targets[j].blight=maxi(0,int(targets[j].blight)-1)
					sucked+=1
			if sucked==0:
				for j in targets.size():
					if active(j):apply_status(j,"blight",1)
			add_ward(10.0+3.0*float(sucked),"symbiont_lung",300,0.0,false)
			lung_ward_end=clock+300
			lung_burst_done=false
			note("lung",slot,0,10+3*sucked,"共生菌肺 · 吸%d孢生膜"%sucked)
		34:
			# 34 尖啸圣骸面具：全场15伤，打断可断招式，其余受16韧；按释放前压力缩短本轮冷却最多30%
			var p_ratio:float=clampf(float(pressure)/100.0,0.0,1.0)
			cd[slot]=maxi(100,roundi(float(cd[slot])*(1.0-0.30*p_ratio)))
			for j in targets.size():
				if not active(j):continue
				var interrupted:bool=_delay_enemy_cast(j,120)
				hit(j,15,slot,ctx,0 if interrupted else 16)
			note("shriek",slot,0,15,"尖啸圣骸面具 · 全场尖啸")
		58:
			# 58 借声喉冠：复唱最近借招形状(single 30 / pierce 全排15 / scatter 5x6)，无记录18伤声波(utility+12韧)
			var sh:String=last_borrow_shape
			last_borrow_shape=""
			if sh=="single":
				if active(i):hit(i,30,slot,ctx,0)
				note("larynx",slot,i,30,"借声喉冠 · 复唱单点 30")
			elif sh=="pierce":
				for j in targets.size():
					if active(j):hit(j,15,slot,ctx,0)
				note("larynx",slot,0,15,"借声喉冠 · 复唱贯穿 15")
			elif sh=="scatter":
				for n in 5:
					flights.append([clock+20+n*5,i,slot,ctx,{"dmg":6,"force":0,"projectile":true}])
				note("larynx",slot,i,30,"借声喉冠 · 复唱散射 ×5")
			else:
				if active(i):hit(i,18,slot,ctx,12 if sh=="utility" else 0)
				note("larynx",slot,i,18,"借声喉冠 · 直线声波")
		25:
			# 25 脓泡腐囊背腺：每敌12+6*自身孢，孢蚀延1s；按全场孢每层回2%(上限12%)；零孢先喷全场1孢
			var total_bl:=0
			for j in targets.size():
				if active(j):total_bl+=int(targets[j].get("blight",0))
			if total_bl==0:
				for j in targets.size():
					if active(j):
						apply_status(j,"blight",1)
						hit(j,12,slot,ctx,0)
				note("pustule",slot,0,12,"腐囊背腺 · 播种 1 孢")
			else:
				for j in targets.size():
					if active(j):
						var bl_j:int=int(targets[j].get("blight",0))
						if bl_j>0:targets[j]["blight_end"]=int(targets[j].get("blight_end",clock))+100
						hit(j,12+6*bl_j,slot,ctx,0)
				var h_pct:float=minf(0.12,0.02*float(total_bl))
				heal_player(float(max_hp)*h_pct,"pustule_gland")
				note("pustule",slot,0,total_bl,"腐囊背腺 · 孢爆回血 %d%%"%roundi(h_pct*100))
		26:
			# 26 极寒霜晶背鳍：全排冰棱各18伤(实体弹)，冻结或冰裂改36伤+16韧；普通补1霜
			note("frost_fin",slot,0,18,"霜晶背鳍 · 冰棱齐射")
			for j in targets.size():
				if not active(j):continue
				var shat:bool=is_frozen(j) or is_ice_cracked(j)
				flights.append([clock+26,j,slot,ctx,{"dmg":36 if shat else 18,"force":16 if shat else 0,"projectile":true,"frost":0 if shat else 1}])
		62:
			# 62 神经浮伞：立即+随后每1s共3次脉冲：缺血回3%，满血给最长CD主动-0.45s(无接收给3膜)
			jelly_pulses.append(clock)
			jelly_pulses.append(clock+100)
			jelly_pulses.append(clock+200)
			note("jelly",slot,0,3,"神经浮伞 · 3 跳脉冲")
		67:
			# 67 吸盘缠足：吸附2跳各9伤回2%，抽延迟0.4s再回3%，满血溢疗最多转6膜
			var ct67:int=_find_soonest_cast_to_delay(100)
			var t67:int=ct67 if ct67>=0 else i
			if active(t67):
				sucker_ticks.append({"at":clock,"target":t67,"ctx":ctx})
				sucker_ticks.append({"at":clock+60,"target":t67,"ctx":ctx})
				if _delay_enemy_cast(t67,40):
					var g67:float=heal_player(float(max_hp)*0.03,"sucker")
					var ov67:float=maxf(0.0,float(max_hp)*0.03-g67)
					if ov67>0.0:add_ward(minf(6.0,ov67),"sucker_ward",300,0.0,false)
				note("sucker",slot,t67,18,"吸盘缠足 · 吸附抽速")
		68:
			# 68 霜轨鳍足：沿两排各划冰轨各12伤1霜，留3s，每敌首次位移+2霜；未移主目标到期+1霜
			for j in targets.size():
				if active(j):
					apply_status(j,"frost",1)
					hit(j,12,slot,ctx,0)
			frost_rail_end=clock+300
			frost_rail_moved.clear()
			frost_rail_primary=i
			note("frost_rail",slot,i,12,"霜轨鳍足 · 3s 双排冰轨")
		12:
			# 12 千眼炼金炮：首击16伤，再弹3次各7伤(单体回弹减半)，每弹减自身0.35s封顶1.05s(实体弹)
			var alive12:Array=[]
			for j in targets.size():
				if active(j):alive12.append(j)
			if alive12.is_empty():return
			flights.append([clock+22,i,slot,ctx,{"dmg":16,"force":0,"projectile":true}])
			var bounces:int=0
			for b in 3:
				var dst:int=int(alive12[(b+1)%alive12.size()])
				var bdmg:int=3 if alive12.size()==1 else 7
				flights.append([clock+34+b*10,dst,slot,ctx,{"dmg":bdmg,"force":0,"projectile":false}])
				bounces+=1
			var cdr12:int=mini(105,bounces*35)
			cd[slot]=maxi(0,cd[slot]-cdr12)
			note("eye_cannon",slot,i,16,"千眼炼金炮 · 弹射减冷 −%.2fs"%(cdr12*0.01))
		17:
			# 17 圣裁炽刃：优先已烙印，斩26伤挂审判；取至多12圣膏(不足用超15点护膜抵)追加等额真伤
			var t17:int=i
			for j in targets.size():
				if active(j) and (clock<int(targets[j].get("brand_judge_end",0)) or clock<int(targets[j].get("brand_hex_end",0))):
					t17=j
					break
			if active(t17):
				apply_status(t17,"brand_judge",1,350)
				hit(t17,26,slot,ctx,0)
				var bonus17:float=0.0
				if ichor_enabled and ichor>0.0:
					var take_ic:float=minf(12.0,ichor)
					ichor-=take_ic
					bonus17+=take_ic
				if bonus17<12.0:
					sync_ward()
					var spare_w:float=maxf(0.0,ward-15.0)
					var take_w:float=minf(12.0-bonus17,spare_w)
					if take_w>0.0:
						WardLayers.consume(ward_ledger,take_w,clock)
						sync_ward()
						bonus17+=take_w
				if bonus17>=1.0 and active(t17):
					hit(t17,roundi(bonus17),-1)
				note("sacred_blade",slot,t17,26+roundi(bonus17),"圣裁炽刃 · 炽斩 +%d真伤"%roundi(bonus17))
		21:
			# 21 圣瓷圆盾：18膜4s，存续减伤20%，净化1层减益，开启圣膏
			ichor_enabled=true
			add_ward(18.0,"porcelain_buckler",400,0.20,false)
			for k in ["blight","bleed","burn","fragile"]:
				if int(player_statuses.get(k,0))>0:
					player_statuses[k]=maxi(0,int(player_statuses[k])-1)
					break
			note("porcelain",slot,0,18,"圣瓷圆盾 · +18膜减伤20%净化")
		42:
			# 42 移植圣钉：钉入16伤，3s内截获治疗/补盾至多15变己方膜；落空拔钉16伤18韧
			var t42:int=i
			for j in targets.size():
				if active(j) and float(targets[j].get("shield",0.0))>0.0:
					t42=j
					break
			if active(t42):
				hit(t42,16,slot,ctx,0)
				nail_target=t42
				nail_end=clock+300
				nail_intercepted=false
				note("nail",slot,t42,16,"移植圣钉 · 钉入截疗")
		31:
			# 31 圣膏熔金胸炉：先压14膜，耗当前圣膏一半打最高血16+所耗真伤；确实耗膏给最长2槽各-1.2s
			ichor_enabled=true
			add_ward(14.0,"ichor_furnace",350,0.0,false)
			var spent_ic:float=ichor*0.5
			ichor-=spent_ic
			var hi_t:int=i
			for j in targets.size():
				if active(j) and targets[j].hp>targets[hi_t].hp:hi_t=j
			if active(hi_t):
				hit(hi_t,16+roundi(spent_ic),-1)
			if spent_ic>=1.0:
				var cands:Array=[]
				for s in 6:
					if s!=slot and slot_is_active_cast(s) and cd[s]>0:cands.append([cd[s],s])
				cands.sort_custom(func(a,b):return int(a[0])>int(b[0]))
				for ci in mini(2,cands.size()):
					var cs:int=int(cands[ci][1])
					cd[cs]=maxi(0,cd[cs]-120)
			note("ichor_furnace",slot,hi_t,16+roundi(spent_ic),"圣膏熔金炉 · 降罚 %d"%(16+roundi(spent_ic)))
		49:
			# 49 分流隔膜心：预选下一件自然攻击(最多保留4s，支持boost_slot)，到期未领自喷18伤
			shunt_end=clock+400
			shunt_used=false
			shunt_target_slot=int(auto_policy.get("boost_slot",-1))
			note("shunt",slot,0,0,"分流隔膜心 · 4s 穿排蓄势")
		35:
			# 35 冷金审判多瞳冠：高血未标记者12伤1脆，烙印3.5s到期/破韧结算25%真伤(上限50)
			var t35:int=i
			for j in targets.size():
				if active(j) and clock>=int(targets[j].get("brand_judge_end",0)) and targets[j].hp>=targets[t35].hp:
					t35=j
			if active(t35):
				apply_status(t35,"fragile",1)
				apply_status(t35,"brand_judge",1,350)
				hit(t35,12,slot,ctx,0)
				note("judge_crown",slot,t35,12,"冷金审判冠 · 记账烙印")
		27:
			# 27 圣光眼轮阵列：直线贯穿两排每敌20伤
			for j in targets.size():
				if active(j):hit(j,20,slot,ctx,0)
			note("eye_wheel",slot,0,20,"圣光眼轮 · 贯穿光束 20")
		69:
			# 69 朝圣跪甲：蓄势0.7s(其他槽照常工作)，落地穿排22伤12韧；蓄势期护膜受损补全排10伤横斩
			pilgrim_kick_at=clock+70
			pilgrim_ward_hit=false
			note("pilgrim",slot,0,0,"朝圣跪甲 · 跪甲蓄势 0.7s")
		70:
			# 70 折光跃肢：跳击远排18伤，留替身1.5s代受单体单段直击至多18点；没挡到残影刺14伤
			var rt70:int=rear()
			if active(rt70):hit(rt70,18,slot,ctx,0)
			decoy_end=clock+150
			decoy_used=false
			note("decoy",slot,rt70,18,"折光跃肢 · 留替身 1.5s")
		28, 32, 39, 47, 51, 55, 56, 61, 71:
			pass

func launch(target,slot,index,ctx):
	var flight=38+roundi(index*(5.3 if slot==2 else 2.8)+3.5*(index%4))
	flights.append([clock+flight,target,slot,ctx])

func impacts():
	for k in range(flights.size()-1,-1,-1):
		var row=flights[k]
		if row[0]>clock:continue
		flights.remove_at(k)
		var j=row[1] if active(row[1]) else victim()
		if not active(j):continue
		var leech_mul=1.25 if gene_seeds.gland=="seed_leech_nest" else 1.0
		if row.size()>=5 and row[4] is Dictionary:
			var meta:Dictionary=row[4]
			var mdmg:int=int(meta.get("dmg",0))
			var mforce:int=int(meta.get("force",0))
			if bool(meta.get("chainsaw",false)):
				var sstate:Dictionary=meta.get("saw_state",{})
				if bool(sstate.get("broke_shield",false)):
					mdmg+=3
				var had_sh:bool=float(targets[j].get("shield",0.0))>0.0
				hit(j,mdmg,row[2],row[3],mforce)
				if had_sh and float(targets[j].get("shield",0.0))<=0.01:
					sstate["broke_shield"]=true
			else:
				hit(j,mdmg,row[2],row[3],mforce)
			if int(meta.get("bleed",0))>0 and active(j):
				mark(j,false,int(meta.get("bleed",0)))
			if int(meta.get("blight",0))>0 and active(j):
				apply_status(j,"blight",int(meta.get("blight",0)))
			if int(meta.get("frost",0))>0 and active(j):
				apply_status(j,"frost",int(meta.get("frost",0)))
			if bool(meta.get("last_multi",false)) and active(j):
				_add_ember_fuse(j,row[3])
			if int(meta.get("fragile",0))>0 and active(j):
				apply_status(j,"fragile",int(meta.get("fragile",0)))
			if int(meta.get("row_splash",0))>0:
				var sp_d:int=int(meta.get("row_splash",0))
				for rj in meta.get("row_list",[]):
					if int(rj)!=j and active(int(rj)):
						hit(int(rj),sp_d,row[2],row[3],0)
			if bool(meta.get("missile_splash",false)) and (clock<int(targets[j].marked) or clock<int(targets[j].weak) or int(targets[j].burn)>0):
				var j_row:int=int(targets[j].get("row",1 if j>0 else 0))
				var sp_counts:Dictionary=meta.get("splash_counts",{})
				var splashed_other:=false
				for rj in targets.size():
					if rj!=j and active(rj) and int(targets[rj].get("row",1 if rj>0 else 0))==j_row:
						var cur_c:int=int(sp_counts.get(rj,0))
						if cur_c<2:
							sp_counts[rj]=cur_c+1
							hit(rj,5,row[2],null,0)
						splashed_other=true
				if not splashed_other and not bool(sp_counts.get("solo_force",false)) and active(j):
					sp_counts["solo_force"]=true
					hit(j,0,row[2],null,12)
			if bool(meta.get("projectile",false)) and row[3]!=null:
				_try_prism_split(row[3],row[2],j,mdmg,mforce)
				_on_projectile_hit_for_passive(row[3],j)
		elif row[2]==2:hit(j,roundi(9*leech_mul),2,row[3],2)
		else:
			hit(j,roundi(3*leech_mul),4,row[3],1)
			if row[3]!=null:
				_try_prism_split(row[3],4,j,roundi(3*leech_mul),1)
				_on_projectile_hit_for_passive(row[3],j)
		pulse.emit("land",row[2],j,0,"")

func enemy_step():
	if clock>=next_heal:
		next_heal+=400
		if active(1) and targets[1].shell>0 and targets[1].drag<=clock and targets[0].shell>0:
			var blight_pen=maxf(0.4,1.0-0.12*int(targets[0].get("blight",0)))
			targets[0].shell=mini(int(targets[0].get("max_shell",60)),targets[0].shell+roundi(10*blight_pen))
			note("repair",1,0,10)
	if clock<next_hit or not active(0):return
	if dummy and not effects.has(1):return
	next_hit=clock+445
	if barrier!=null and clock<=shield_end:
		var ctx=barrier.source
		barrier=null
		take_player_damage(13.0)
		_record_resonance("loop_ward")
		note("guard",1,0,0,"格挡反锯")
		if effects.has(1):arm_attack(1,ctx)
		else:
			for j in targets.size():hit(j,12,1,ctx,6)
		var options=[]
		for j in 6:
			if slot_active(j) and cd[j]>0 and j!=1:options.append(j)
		if options.size()>0:send_signal(ctx,1,options[seed_rng.randi_range(0,options.size()-1)],150)
	elif not dummy:
		take_player_damage(13.0)

func discharge():
	var vent_len=(125 if heart=="heart_brass" else 250)+(80 if has_mutation("mut_pact_overload") else 0)
	var thresh=80 if has_mutation("mut_pact_overload") else 100
	if pressure<33 or clock<until+vent_len and until>0:return
	var power=3 if pressure>=thresh else (2 if pressure>=66 else 1)
	var ctx=root_event()
	pressure=0
	pressure_fraction=0
	if power==3:
		until=clock+(750 if gene_seeds.dermal=="seed_vent_spines" else 600)
		if ids[2]==4:
			for j in [1,4]:
				if slot_active(j) and is_mech_slot(j) and linked:send_signal(ctx,2,j,0,RESET,0,1,true)
	note("blast",2,0,power,["","一箍释放","二箍释放","三箍崩裂  ·  暴走"][power])
	for j in targets.size():
		if int(ids[2])>=0:mark(j,ids[2]==4,power)
		hit(j,18*power,2,ctx,12*power)
	resolve()

func _on_full_row_hit(_reason:String):
	pass

func ready(i):
	if not slot_is_active_cast(i):return false
	if bool(locked_slots.get(i,false)):return false
	return cd[i]==0 and clock-last[i]>=35 and (pending[i]==null or pending[i].kind==FREE)

func _should_wait_slot(slot:int)->bool:
	var id:=int(ids[slot])
	if id==24:
		# 骨膜腐翼：若血镰将在 0.4s 内收割，最多等 0.4s
		if int(ids[0])==1 and slot_is_active_cast(0) and cd[0]>0 and cd[0]<=40:
			var any_reap:=false
			for j in targets.size():
				if active(j) and int(targets[j].blood)>=5:
					any_reap=true
					break
			if any_reap:
				if wait_start[slot]<0:wait_start[slot]=clock
				if clock-wait_start[slot]<40:return true
	elif id==59:
		# 翻壳蟹背：发现直击即合壳，最多等 0.6s
		if _incoming_enemy_hit_in()>60:
			if wait_start[slot]<0:wait_start[slot]=clock
			if clock-wait_start[slot]<60:return true
	elif id==38:
		# 自缝针线臂：缺血>=8%或流血立即缝，轻伤等最多1s，满血无伤保留
		var has_bl:bool=int(player_statuses.get("bleed",0))>0
		if hp>=max_hp and not has_bl:return true
		if hp>roundi(float(max_hp)*0.92) and not has_bl:
			if wait_start[slot]<0:wait_start[slot]=clock
			if clock-wait_start[slot]<100:return true
	elif id==50:
		# 蜕生茧腔：重击将至立刻结茧，最多等1s
		if _incoming_enemy_hit_in()>80:
			if wait_start[slot]<0:wait_start[slot]=clock
			if clock-wait_start[slot]<100:return true
	wait_start[slot]=-1
	return false

func _step_reactions_and_emergencies():
	# 1. 翻壳蟹背到期未受直击 -> 滚向前排各 12 伤
	if crab_shell!=null and clock>int(crab_shell.end):
		var c_ctx=crab_shell.ctx
		crab_shell=null
		var front_any:=false
		for j in targets.size():
			if active(j) and int(targets[j].get("row",1 if j>0 else 0))==0:
				front_any=true
				hit(j,12,4,c_ctx,0)
		if not front_any:
			for j in targets.size():
				if active(j):hit(j,12,4,c_ctx,0)
		note("shell",4,0,12,"翻壳蟹背 · 落空滚击")
	# 1b. 棘轮绞索到期未移动 -> 收紧各 8 伤（独敌 +16 韧）
	if snare!=null and clock>int(snare.end):
		if not bool(snare.moved):
			var sa:int=int(snare.a)
			var sb:int=int(snare.b)
			if active(sa):hit(sa,8,1,snare.ctx,16 if sb<0 else 0)
			if sb>=0 and active(sb):hit(sb,8,1,snare.ctx,0)
			note("snare",1,sa,8,"棘轮绞索 · 到期收紧")
		snare=null
	# 1c. 排液虹吸管 1s 后决策
	for k in range(siphon_queue.size()-1,-1,-1):
		var sq:Dictionary=siphon_queue[k]
		if clock<int(sq.at):continue
		siphon_queue.remove_at(k)
		var missing_8:bool=hp<=roundi(float(max_hp)*0.92)
		var back_alive:Array=[]
		for j in targets.size():
			if active(j) and int(targets[j].get("row",1 if j>0 else 0))==1:back_alive.append(j)
		if missing_8:
			heal_player(float(max_hp)*0.07,"siphon")
			note("siphon",4,0,7,"排液虹吸 · 回血 7%%")
		elif not back_alive.is_empty():
			for bj in back_alive:
				hit(int(bj),16,4,sq.ctx,0)
			note("siphon",4,int(back_alive[0]),16,"排液虹吸 · 喷射后排")
		else:
			var orig:int=int(sq.target)
			var st:int=orig if active(orig) else victim()
			if active(st):
				hit(st,16,4,sq.ctx,0)
				note("siphon",4,st,16,"排液虹吸 · 满血独敌喷射")
	# 1d. 腐肉鞭触标记到期 -> 孵 1 蛆
	for j in targets.size():
		if active(j) and int(targets[j].get("whip_mark_end",0))>0 and clock>=int(targets[j].whip_mark_end):
			targets[j]["whip_mark_end"]=0
			_spawn_maggots(1,0)
	# 1e. 蜕生茧腔完整蜕出 -> +1 蜕壳(已有回5%)
	if cocoon_end>0 and clock>=cocoon_end:
		cocoon_end=0
		if not cocoon_broken:
			if molt_stacks<=0:
				add_molt(1)
				note("cocoon",2,0,1,"蜕生茧腔 · 完整蜕出 +1蜕壳")
			else:
				heal_player(float(max_hp)*0.05,"molt_cocoon")
				note("cocoon",2,0,5,"蜕生茧腔 · 完整蜕出回 5%%")
	# 1f. 缝眼痛觉罩睁眼结算
	if pain_hood_end>0 and clock>=pain_hood_end:
		pain_hood_end=0
		var pt:int=pain_hood_src if (pain_hood_src>=0 and active(pain_hood_src)) else victim()
		if active(pt):
			if pain_hood_max_loss>0:
				var extra_d:int=mini(36,pain_hood_max_loss*2)
				hit(pt,18+extra_d,3,null,0)
				note("pain_hood",3,pt,18+extra_d,"缝眼痛觉罩 · 睁眼反噬 %d"%(18+extra_d))
			else:
				targets[pt].marked=maxi(int(targets[pt].marked),clock+300)
				hit(pt,18,3,null,0)
				note("pain_hood",3,pt,18,"缝眼痛觉罩 · 无伤挂破口")
	# 1g. 断肢缝线钳借招窗到期 -> 射14伤缝针
	if suture_borrow_end>0 and clock>=suture_borrow_end:
		suture_borrow_end=0
		if not suture_borrow_used:
			var st43:int=victim()
			if active(st43):
				flights.append([clock+24,st43,1,null,{"dmg":14,"force":0,"projectile":true}])
				note("pliers",1,st43,14,"断肢缝线钳 · 缝针补射")
	# 1h. 烙铁热区到期 -> 未移动敌人灼 8 伤
	if hot_zone_end>0 and clock>=hot_zone_end:
		hot_zone_end=0
		for j in targets.size():
			if active(j) and int(targets[j].get("row",1 if j>0 else 0))==hot_zone_row and not hot_zone_moved.has(j):
				hit(j,8,5,null,0)
		hot_zone_row=-1
	# 1i. 余烬烟囱引火线到期 -> 落灰 8 伤 1 火
	for k in range(ember_fuses.size()-1,-1,-1):
		var ef:Dictionary=ember_fuses[k]
		if clock>=int(ef.end):
			ember_fuses.remove_at(k)
			var ti:int=int(ef.target)
			if active(ti):
				mark(ti,true,1)
				hit(ti,8,4,null,0)
				note("chimney",4,ti,8,"余烬烟囱 · 落灰灼伤")
	# 1j. 共生菌肺到期未碎 -> 全场 1 孢 + 8 伤
	if lung_ward_end>0 and clock>=lung_ward_end:
		lung_ward_end=0
		if not lung_burst_done:
			lung_burst_done=true
			for tj in targets.size():
				if active(tj):
					apply_status(tj,"blight",1)
					hit(tj,8,2,null,0)
			note("lung",2,0,8,"共生菌肺 · 到期播孢")
	# 1k. 神经浮伞脉冲
	for k in range(jelly_pulses.size()-1,-1,-1):
		if clock>=int(jelly_pulses[k]):
			jelly_pulses.remove_at(k)
			if hp<max_hp:
				heal_player(float(max_hp)*0.03,"neural_jelly")
			else:
				var best_js:int=-1
				var best_jcd:int=0
				for js in 6:
					if js!=4 and slot_is_active_cast(js) and cd[js]>best_jcd:
						best_jcd=cd[js]
						best_js=js
				if best_js>=0:
					cd[best_js]=maxi(0,cd[best_js]-45)
				else:
					add_ward(3.0,"neural_jelly",300,0.0,false)
	# 1l. 吸盘缠足 2 跳
	for k in range(sucker_ticks.size()-1,-1,-1):
		var st_row:Dictionary=sucker_ticks[k]
		if clock>=int(st_row.at):
			sucker_ticks.remove_at(k)
			var st_t:int=int(st_row.target)
			if not active(st_t):st_t=victim()
			if active(st_t):
				hit(st_t,9,5,st_row.ctx,0)
				var g2:float=heal_player(float(max_hp)*0.02,"sucker")
				var ov2:float=maxf(0.0,float(max_hp)*0.02-g2)
				if ov2>0.0:add_ward(minf(6.0,ov2),"sucker_ward",300,0.0,false)
	# 1m. 霜轨鳍足到期 -> 未移主目标 +1 霜
	if frost_rail_end>0 and clock>=frost_rail_end:
		frost_rail_end=0
		if frost_rail_primary>=0 and active(frost_rail_primary) and not frost_rail_moved.has(frost_rail_primary):
			apply_status(frost_rail_primary,"frost",1)
		frost_rail_primary=-1
	# 1n. 49 分流隔膜心到期无人领取 -> 自喷 18 伤
	if shunt_end>0 and clock>=shunt_end:
		shunt_end=0
		if not shunt_used:
			var sv49:int=victim()
			if active(sv49):
				hit(sv49,18,2,null,0)
				note("shunt",2,sv49,18,"分流隔膜心 · 到期自喷 18")
	# 1o. 42 移植圣钉到期未截获 -> 拔钉 16 伤 18 韧
	if nail_end>0 and clock>=nail_end:
		nail_end=0
		if not nail_intercepted and nail_target>=0 and active(nail_target):
			hit(nail_target,16,1,null,18)
			note("nail",1,nail_target,16,"移植圣钉 · 落空拔钉")
		nail_target=-1
	# 1p. 69 朝圣跪甲 0.7s 落地踢击
	if pilgrim_kick_at>0 and clock>=pilgrim_kick_at:
		pilgrim_kick_at=0
		for j in targets.size():
			if active(j):hit(j,22,5,null,12)
		if pilgrim_ward_hit:
			for j in targets.size():
				if active(j):hit(j,10,5,null,0)
			note("pilgrim",5,0,32,"朝圣跪甲 · 穿排光刃 + 受膜横斩")
		else:
			note("pilgrim",5,0,22,"朝圣跪甲 · 穿排光刃 22")
	# 1q. 70 折光跃肢替身到期未挡 -> 残影刺 14 伤
	if decoy_end>0 and clock>=decoy_end:
		decoy_end=0
		if not decoy_used:
			var dv70:int=victim()
			if active(dv70):
				hit(dv70,14,5,null,0)
				note("decoy",5,dv70,14,"折光跃肢 · 残影补刺 14")
	# 1r. 35 冷金审判烙印到期结算 25% 真伤(上限 50)
	for j in targets.size():
		if active(j) and int(targets[j].get("brand_judge_end",0))>0 and clock>=int(targets[j].brand_judge_end):
			var acc35:float=float(targets[j].get("brand_judge",0.0))
			targets[j].brand_judge=0.0
			targets[j].brand_judge_end=0
			var jd:int=mini(50,roundi(acc35*0.25))
			if jd>0:
				hit(j,jd,-1)
				note("brand",3,j,jd,"冷金审判清算 · 真伤 %d"%jd)
	# 2. 反应槽（51 听潮耳冠）：独立 1.0x 间隔，不吃加速/管路/充压
	for s in ids.size():
		if not slot_active(s) or slot_trigger(s)!="reaction":continue
		if cd[s]>0:
			cd[s]=maxi(0,cd[s]-1)
			continue
		if int(ids[s])==51:
			var cast_t:=_find_soonest_cast_to_delay(50)
			if cast_t>=0:
				cd[s]=360
				wait_start[s]=-1
				stats[s][NORMAL]+=1
				var delayed:=_delay_enemy_cast(cast_t,45)
				if delayed:
					note("reaction",s,cast_t,18,"听潮耳冠 · 声刺延后 0.45s")
					hit(cast_t,18,s,null,0)
				else:
					note("reaction",s,cast_t,12,"听潮耳冠 · 免控破韧")
					hit(cast_t,12,s,null,14)
			else:
				if wait_start[s]<0:wait_start[s]=clock
				if clock-wait_start[s]>=150:
					cd[s]=360
					wait_start[s]=-1
					stats[s][NORMAL]+=1
					var vt:int=victim()
					if active(vt):
						note("reaction",s,vt,12,"听潮耳冠 · 短鸣破韧")
						hit(vt,12,s,null,14)
	# 3. 反卡死应急短钳（§2.5）：无自伤主动件 或 连续6s无真实伤害 -> 每3s 12伤6韧，不充压不连锁
	if not dummy and not over():
		var need_emergency:bool=(not _has_damaging_active()) or (clock-last_damage_clock>=600)
		if need_emergency and not (int(ids[0])<0):
			emergency_claw_cd-=1
			if emergency_claw_cd<=0:
				emergency_claw_cd=300
				var ev:int=victim()
				if active(ev):
					note("claw",0,ev,12,"应急短钳")
					hit(ev,12,-1,null,6)
		else:
			emergency_claw_cd=300

func _tick_statuses():
	sync_ward()
	if clock>=frenzy_end:frenzy=0
	for k in ["bleed","blight","burn","fragile"]:
		if int(player_statuses.get(k+"_end",0))>0 and clock>=int(player_statuses[k+"_end"]):
			player_statuses[k]=0
			player_statuses[k+"_end"]=0
	if gene_seeds.dermal=="seed_pustule_sac" and pustules<4:
		pustule_timer-=1
		if pustule_timer<=0:
			pustules+=1
			pustule_timer=600
	if gene_seeds.dermal=="seed_sacred_porcelain":
		porcelain_timer-=1
		if porcelain_timer<=0:
			porcelain_timer=200
			add_ward(2.0,"porcelain",400,0.0,false)
	for j in targets.size():
		var t=targets[j]
		if j>0 and t.hp<=0 and t.respawn<=clock:
			targets[j]=unit(t.maximum)
			t=targets[j]
			note("spawn",-1,j,0)
		if clock>=t.fire_end:t.burn=0
		if clock>=t.bleed_end:t.blood=0
		if clock>=int(t.get("blight_end",0)):t.blight=0
		if clock>=int(t.get("stasis_end",0)):t.stasis=0
		if clock>=int(t.get("frost_end",0)):t["frost"]=0
		if clock>=int(t.get("fragile_end",0)):t.fragile=0
		if int(t.get("brand_hex_end",0))>0 and clock>=int(t.brand_hex_end):
			_detonate_brand_hex(j)
		if float(t.get("shield",0.0))>0.0 and clock>=int(t.get("shield_end",0)):
			t.shield=0.0
		# 精英/首领二阶段循环护体韧性恢复
		if bool(t.get("cyclic_poise",false)) and t.hp>0 and t.shell==0 and int(t.get("broken_end",0))>0 and clock>=int(t.broken_end):
			t.shell_stage=2
			t.shell=int(t.get("max_shell",60))
			t.broken_end=0
			note("poise_regen",-1,j,t.shell,"护体韧性重蓄")

func tick():
	if over():return
	clock+=1
	natural_this_step.clear()
	_tick_statuses()
	var haste_step=roundi(100.0*current_haste())
	for i in 6:
		if not slot_is_active_cast(i):continue
		if cd[i]>0:
			cd_acc[i]+=haste_step
			var dec=cd_acc[i]/100
			cd_acc[i]%=100
			cd[i]=maxi(0,cd[i]-dec)
		if ready(i) and due[i]<0:due[i]=clock
	_step_reactions_and_emergencies()
	var joint=pair() and sync and ready(0) and ready(5) and absi(due[0]-due[5])<=25
	if joint:
		var ctx=root_event()
		var joint_surge:bool=has_mutation("mut_sync_surge")
		if joint_surge:
			mut_sync_surge_active=true
			if clock>=until:pressure=mini(100,pressure+6)
		for i in [5,0]:
			pending[i]=null
			begin(i,NORMAL,ctx)
		combos+=1
		_record_resonance("sync_pair")
		note("pair",5,0,0,"地狱贯地钻" if ids[0]==0 else "跃月斩")
		perform(5,ctx,0,true)
		perform(0,ctx,0,true)
		if joint_surge:mut_sync_surge_active=false
	for i in [3,5,0,1,2,4]:
		if not slot_active(i):continue
		if clock-last[i]<35:continue
		if ready(i):
			if sync and pair() and i in [0,5] and clock-due[i]<25 and cd[5-i]<=25-(clock-due[i]) and pending[5-i]==null:continue
			if _should_wait_slot(i):continue
			pending[i]=null
			var ctx=root_event(i)
			var surge_now:bool=has_mutation("mut_sync_surge") and clock<overclock_end
			if surge_now:
				mut_sync_surge_active=true
				if clock>=until:pressure=mini(100,pressure+6)
			begin(i,NORMAL,ctx)
			perform(i,ctx)
			if surge_now:mut_sync_surge_active=false
		elif pending[i]!=null:
			var req=pending[i]
			pending[i]=null
			begin(i,req.kind,req.root)
			perform(i,null,req.stored)
	resolve_extras()
	impacts()
	if clock%100==0:
		var total_blight=0
		for j in targets.size():
			if not active(j):continue
			if targets[j].burn>0:hit(j,1,-1)
			if int(targets[j].get("blight",0))>0:
				total_blight+=int(targets[j].blight)
				hit(j,2*int(targets[j].blight)+(4 if (has_mutation("mut_spore_bloom") and int(targets[j].blight)>=3) else 0),-1)
		if has_mutation("mut_pact_overload") and clock<until and hp>1:
			self_inflict_damage(float(hp)*0.015,"三箍失控 · 过载灼蚀")
		if heart=="heart_brass" and pressure>=50 and pressure<100:
			self_inflict_damage(float(max_hp)*0.005)
		if heart=="heart_rot" and total_blight>0:
			heal_player(float(max_hp)*minf(0.035,0.004*float(total_blight)),"heart")
		if int(player_statuses.get("burn",0))>0:
			take_player_damage(float(player_statuses["burn"]),false,1.0,true)
		if int(player_statuses.get("blight",0))>0:
			take_player_damage(float(player_statuses["blight"])*1.2,false,1.0,true)
	enemy_step()
	var auto_thresh=80 if has_mutation("mut_pact_overload") else 100
	if pressure>=auto_thresh and not over():discharge()
	else:resolve()
