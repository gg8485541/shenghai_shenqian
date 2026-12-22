extends RefCounted
# Time in centiseconds. Slot order: main, off, torso, head, back, legs.
# 升级承接 docs/08：分层数值护膜、统一 6 减益 / 5 增益状态、定点超频/麻痹、二阶段循环韧性、阵营变体与基因种子。
signal pulse(kind, src, dst, value, message)

const WardLayers = preload("res://ward_layers.gd")
const NAMES=["暴胀肉钻臂","血镰螳臂","折跃锯齿盾","贪食触手群","双联高压锅炉","寄生母巢胸腔","复眼狙击颅冠","六联发条蜂巢","弹簧撞桩腿","筋腱蛙足"]
const SHORT=["肉钻","血镰","锯盾","触手","锅炉","母巢","复眼","蜂巢","撞桩","蛙足"]
const CD=[350,200,450,400,600,550,450,500,400,420]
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
	for id in ids:
		cd.append(CD[id])
		stats.append([0,0,0])
	cd[0]+=offset
	relic_tiers.clear()
	for slot in loadout:
		if ids[slot]!=loadout[slot].part:continue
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
	if heart=="heart_ichor" or gene_seeds.dermal=="seed_sacred_porcelain" or int(relic_tiers.get("relic_ichor_leech",0))>0:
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
	var bf_src=(s0==1 or s1==3 or s2==5 or _has_variant(p_effects,"brood_hive") or _has_variant(p_effects,"heretic_lab"))
	var bf_dst=(s0==0 or s1==2 or s2==4 or s4==7 or _has_variant(p_effects,"brass_order"))
	var bf_st="active" if (p_linked and bf_src and bf_dst) else ("near" if ((bf_src and bf_dst and not p_linked) or (bf_src!=bf_dst)) else "off")
	var bf_hint="管路断开，接通管路即可点亮" if (bf_src and bf_dst and not p_linked) else ("缺血肉/虫族触发件" if bf_dst else "缺机巧接收端")
	out.append({"id":"blood_fuel","category":"cross","name":"血燃驱动","state":bf_st,"missing_hint":"" if bf_st=="active" else bf_hint,"color":Color("ff7f45")})

	var go_src=(s2==4 or s1==2 or p_heart=="heart_brass" or _has_variant(p_effects,"brass_order"))
	var go_dst=(s0==1 or s1==3 or s2==5 or s5==9 or _has_variant(p_effects,"brood_hive") or _has_variant(p_effects,"rot_garden"))
	var go_st="active" if (p_linked and go_src and go_dst) else ("near" if ((go_src and go_dst and not p_linked) or (go_src!=go_dst)) else "off")
	var go_hint="管路断开，接通管路即可点亮" if (go_src and go_dst and not p_linked) else ("缺机巧超频源" if go_dst else "缺血肉/虫族下游")
	out.append({"id":"gear_overclock","category":"cross","name":"齿轮超频","state":go_st,"missing_hint":"" if go_st=="active" else go_hint,"color":Color("64d9ff")})

	var bb_src=(s5==9 or _has_variant(p_effects,"rot_garden") or dermal=="seed_pustule_sac" or p_heart=="heart_rot")
	var bb_dst=(s2==4)
	var bb_st="active" if (bb_src and bb_dst) else ("near" if (bb_src or bb_dst) else "off")
	var bb_hint="缺孢蚀供给(蛙足/腐生/脓球)" if bb_dst else "缺锅炉引爆出口"
	out.append({"id":"blight_burn","category":"cross","name":"毒火爆燃","state":bb_st,"missing_hint":"" if bb_st=="active" else bb_hint,"color":Color("c4ec84")})

	var ib_src=(s0==1 or _has_variant(p_effects,"heretic_lab") or p_heart=="heart_frenzy")
	var ib_dst=(p_heart=="heart_ichor" or _has_variant(p_effects,"bone_court") or dermal=="seed_sacred_porcelain")
	var ib_st="active" if (ib_src and ib_dst) else ("near" if (ib_src or ib_dst) else "off")
	var ib_hint="缺流血/自损源(血镰/渎神)" if ib_dst else "缺圣膏载体(圣心/圣庭/圣瓷)"
	out.append({"id":"ichor_blood","category":"cross","name":"净血祝圣","state":ib_st,"missing_hint":"" if ib_st=="active" else ib_hint,"color":Color("f4d47c")})

	var ni_src=(s5==9 or _has_variant(p_effects,"deep_abyss") or _has_variant(p_effects,"rot_garden") or dermal=="seed_pustule_sac")
	var ni_dst=(s0==0 or s3==6 or p_heart=="heart_abyss")
	var ni_st="active" if (ni_src and ni_dst) else ("near" if (ni_src or ni_dst) else "off")
	var ni_hint="缺麻痹/孢蚀供给" if ni_dst else "缺高频破拆(肉钻/复眼)"
	out.append({"id":"neural_intercept","category":"cross","name":"神经截停","state":ni_st,"missing_hint":"" if ni_st=="active" else ni_hint,"color":Color("7fb8ff")})

	# === 二、四大核心引擎闭环 ===
	var lb_src=(s0==0 or s4==7 or _has_variant(p_effects,"brass_order"))
	var lb_dst=(s2==4)
	var lb_st="active" if (lb_src and lb_dst) else ("near" if (lb_src or lb_dst) else "off")
	out.append({"id":"loop_boiler","category":"loop","name":"熔炉引爆环","state":lb_st,"missing_hint":"" if lb_st=="active" else ("缺铺火源(肉钻/蜂巢)" if lb_dst else "缺锅炉引爆"),"color":Color("ff9d4a")})

	var has_retract=(p_effects.has(0) and str(p_effects[0].get("branch",""))=="return_rend")
	var bl_src=(s1==3 or s0==1 or has_retract)
	var bl_dst=(s0==1)
	var bl_st="active" if (bl_src and bl_dst) else ("near" if (bl_src or bl_dst) else "off")
	out.append({"id":"loop_blood","category":"loop","name":"血月收割环","state":bl_st,"missing_hint":"" if bl_st=="active" else ("缺高效叠血源" if bl_dst else "缺血镰螳臂收割"),"color":Color("f07186")})

	var br_src=(s0==1 or s1==3 or _has_variant(p_effects,"brood_hive") or gland=="seed_shoulder_maw")
	var br_dst=(s2==5)
	var br_st="active" if (br_src and br_dst) else ("near" if (br_src or br_dst) else "off")
	out.append({"id":"loop_brood","category":"loop","name":"虫潮吞噬环","state":br_st,"missing_hint":"" if br_st=="active" else ("缺养料产出源" if br_dst else "缺寄生母巢胸腔"),"color":Color("d2b578")})

	var lw_src=(s1==2 or _has_variant(p_effects,"bone_court") or dermal=="seed_sacred_porcelain")
	var lw_dst=(s1==2 or _has_innate(p_effects,"shatter_ward") or _has_innate(p_effects,"payback") or p_heart=="heart_ichor")
	var lw_st="active" if (lw_src and lw_dst) else ("near" if (lw_src or lw_dst) else "off")
	out.append({"id":"loop_ward","category":"loop","name":"厚膜反打环","state":lw_st,"missing_hint":"" if lw_st=="active" else ("缺护膜生成件" if lw_dst else "缺护膜反打出口"),"color":Color("78e6d5")})

	# === 三、双件同步共振 ===
	var is_pair=((s0==0 and s5==8) or (s0==1 and s5==9))
	var sp_name="跃月斩" if (s0==1 and s5==9) else "地狱贯地钻"
	var sp_st="active" if (is_pair and p_sync) else ("near" if is_pair else "off")
	out.append({"id":"sync_pair","category":"sync","name":sp_name,"state":sp_st,"missing_hint":"" if sp_st=="active" else ("开启同步共振即可点亮" if is_pair else "需肉钻+撞桩或血镰+蛙足"),"color":Color("ffd97a")})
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

func is_mech_slot(slot:int)->bool:
	if slot<0 or slot>=ids.size():return false
	if ids[slot] in MECH:return true
	if effects.has(slot) and str(effects[slot].get("faction_variant",""))=="brass_order":
		return true
	return false

func effect_text(slot):
	var names=[]
	if effects.has(slot):
		for key in ["branch","branch5","innate","instinct","faction_variant"]:
			var code=str(effects[slot].get(key,""))
			if code in EFFECT_NAMES:names.append(EFFECT_NAMES[code])
	return " · ".join(names)

func effect_note(slot,target,label):
	note("growth",slot,target,0,SHORT[ids[slot]]+" · "+label)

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

# 统一主角承伤结算：蜕壳次挡(仅单发直伤) -> 分层护膜(带 guard_dr 与碎膜回调) -> 生命
func take_player_damage(raw_dmg:float, multi_hit:bool=false, ward_mult:float=1.0, is_dot:bool=false)->Dictionary:
	if dummy or raw_dmg<=0.0:
		return {"absorbed":0.0,"hp_loss":0,"blocked":false,"ward_broken":false}
	var dmg=raw_dmg
	var p_frag=int(player_statuses.get("fragile",0))
	if p_frag>0:dmg*=1.0+0.10*p_frag
	if not is_dot and int(player_statuses.get("bleed",0))>0:
		dmg+=float(player_statuses["bleed"])*1.5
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
		note("wound",-1,0,loss)
		_check_low_hp_triggers()
	if (loss>0 or absorbed>0.0) and not is_dot:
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

func root_event():
	serial+=1
	return {"id":serial,"seen":{},"spent":0}

# Forced casts have no output ports. All sibling requests are resolved together.
func send_signal(ctx,src,dst,amount,kind=NORMAL,stored=0,hop=1,broadcast=false):
	if ctx==null or hop>max_hops or not (broadcast_enabled if broadcast else linked):return
	if ctx.seen.has(dst):return
	requests.append({"root":ctx,"src":src,"dst":dst,"kind":kind,"amount":amount,"stored":stored,"broadcast":broadcast})

func resolve():
	var picks={}
	for req in requests:
		var i=req.dst
		if due[i]>=0 or i in natural_this_step or req.root.seen.has(i):continue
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
		var text=SHORT[ids[req.src]]+" → "+SHORT[ids[i]]
		if req.kind==FREE:
			pending[i]=req
			text+="  追击"
		else:
			var step=mini(cd[i],req.amount)
			cd[i]=0 if req.kind==RESET else cd[i]-step
			if cd[i]==0:
				req.kind=RESET
				pending[i]=req
				due[i]=-1
				text+="  就绪"
			else:text+="  −%.1f 秒"%(step*.01)
		var src_id=ids[req.src]
		var dst_id=ids[i]
		if src_id in [1,3,5] and dst_id in [0,2,4,7,8]:
			_record_resonance("blood_fuel")
		elif src_id in [0,2,4,7,8] and dst_id in [1,3,5,9]:
			_record_resonance("gear_overclock")
		note("resonate" if req.broadcast else "link",req.src,i,req.kind,text)

func _on_shell_break(i:int, src:int, ctx):
	var t=targets[i]
	broken+=1
	if int(t.get("shell_stage",1))==1:
		note("crack",src,i,0,"甲壳破裂  ·  弱点暴露")
		t.weak=maxi(int(t.weak),clock+320)
		t.broken_end=clock+350
		if has_mutation("mut_shell_shatter") and not mut_shell_shatter_used:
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
	dealt+=mini(t.hp,points)
	t.hp=maxi(0,t.hp-points)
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
			if s!=src and ids[s] in BURN and cd[s]>0:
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
		# 跨系共鸣：毒火爆燃（引爆灼烧命中 ≥3 层孢蚀时提前引爆孢蚀）
		if n>0 and int(t.get("blight",0))>=3:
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
					if s!=2 and cd[s]>0 and ids[s] not in BURN:cands_nf.append(s)
				if not cands_nf.is_empty():
					var pick_s=int(cands_nf[seed_rng.randi_range(0,cands_nf.size()-1)])
					cd[pick_s]=maxi(0,cd[pick_s]-120)
					note("mutation",2,pick_s,120,"过热外泄 · 非火 −1.2s")
		if ctx!=null and broadcast_enabled:
			broadcasts+=1
			var step_bonus=boiler_bonus
			boiler_bonus=0
			for s in 6:
				if s!=2 and ids[s] in BURN:send_signal(ctx,2,s,200+step_bonus,NORMAL,old,1,true)

func begin(slot,kind,source):
	last[slot]=clock
	stats[slot][kind]+=1
	casts.append([clock,slot,kind,source.id])
	if kind!=FREE:
		cd[slot]=CD[ids[slot]]
		due[slot]=-1
	if kind==NORMAL:
		natural_this_step.append(slot)
		var irritable=effects.has(slot) and effects[slot].instinct=="irritable"
		if irritable and stats[slot][NORMAL]==1:effect_note(slot,victim(),"暴躁首击")
		if clock>=until+250 or until==0:
			var base_p=8 if gene_seeds.frame=="seed_ossmodula" else 9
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
	pulse.emit("cast",slot,kind,source.id,"")

func perform(slot,ctx,stored=0,joined=false):
	var i=victim()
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
		if row[2]==2:hit(j,roundi(9*leech_mul),2,row[3],2)
		else:hit(j,roundi(3*leech_mul),4,row[3],1)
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
			if cd[j]>0 and j!=1:options.append(j)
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
				if is_mech_slot(j) and linked:send_signal(ctx,2,j,0,RESET,0,1,true)
	note("blast",2,0,power,["","一箍释放","二箍释放","三箍崩裂  ·  暴走"][power])
	for j in targets.size():
		mark(j,ids[2]==4,power)
		hit(j,18*power,2,ctx,12*power)
	resolve()

func _on_full_row_hit(_reason:String):
	pass

func ready(i):
	if bool(locked_slots.get(i,false)):return false
	return cd[i]==0 and clock-last[i]>=35 and (pending[i]==null or pending[i].kind==FREE)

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
		if cd[i]>0:
			cd_acc[i]+=haste_step
			var dec=cd_acc[i]/100
			cd_acc[i]%=100
			cd[i]=maxi(0,cd[i]-dec)
		if ready(i) and due[i]<0:due[i]=clock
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
		if clock-last[i]<35:continue
		if ready(i):
			if sync and pair() and i in [0,5] and clock-due[i]<25 and cd[5-i]<=25-(clock-due[i]) and pending[5-i]==null:continue
			pending[i]=null
			var ctx=root_event()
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
