extends RefCounted
const Fight=preload("res://reef_fight.gd")
const ArmWeapons=preload("res://arm_weapons.gd")
const PARTS=[1,59,9,3,0,2]
const BELL_PARTS=[22,11,24,4,8,6]
const FURNACE_PARTS=[53,10,36,20,29,5]
const SPIRE_PARTS=[13,19,67,25,34,30]
const CHAMBER_PARTS=[17,21,69,35,27,32]
const ENDLESS_PARTS=[17,10,36,35,27,32]
const ROOMS={"A":"进水口","B":"剥壳浅滩","C":"毒囊池","D":"汇流井","E":"止血龛","F":"蜕壳巢","G":"修复母虫","H":"铆骨司闸官"}
const BELL_ROOMS={"A":"钟摆入口","B":"齿轮车间","C":"悬骨回廊","D":"主轴井","E":"静钟室","F":"共振腔","G":"调律台","H":"钟楼监工"}
const FURNACE_ROOMS={"A":"心泵闸口","B":"沸血浅池","C":"熔丝巢穴","D":"涡轮汇井","E":"冷血静龛","F":"血池加战","G":"血泵圣坛","H":"泵房圣母"}
const SPIRE_ROOMS={"A":"灵视门廊","B":"白骨圣廊","C":"深海菌池","D":"神经汇井","E":"净蚀圣龛","F":"双波菌庭","G":"神经菌坛","H":"盲眼司祭"}
const CHAMBER_ROOMS={"A":"失重门厅","B":"黄金齿廊","C":"裂变圣阶","D":"心室汇轴","E":"静默胚胎龛","F":"双波拟态庭","G":"造躯圣坛","H":"半苏醒造物主"}
const ENDLESS_ROOMS={"A":"深渊断层","B":"变体猎场","C":"异端裂隙","D":"回响汇井","E":"余烬静室","F":"双波深渊","G":"契约精英","H":"深渊主宰"}
const ZONE_VARIANT_BOSS={"reef":"abyssal_whale","bell":"janus_split","furnace":"iron_lung","spire":"thousand_eye","chamber":"rogue_sculptor"}
const ENDLESS_EARLY_BOSSES=["abyssal_whale","iron_lung","janus_split"]
const ENDLESS_FULL_BOSSES=["abyssal_whale","iron_lung","janus_split","thousand_eye","rogue_sculptor","black_lotus"]
const BOSS_REPEAT_WEIGHT:=0.5
const MAX_EXTRA_SAMPLES=2
const GRAFT_WHITELIST={
	"back_socket":[
		{"limb_part":"back_hive","drop_part":7,"faction_variant":"brass_order","label":"修会蜂巢"},
		{"limb_part":"back_hive","drop_part":24,"faction_variant":"brood_hive","label":"骨膜腐翼"},
		{"limb_part":"crab_lung","drop_part":25,"faction_variant":"rot_garden","label":"孢云背囊"},
	],
	"arm_socket":[
		{"limb_part":"arm_drill","drop_part":0,"faction_variant":"brass_order","label":"修会肉钻"},
		{"limb_part":"arm_blade","drop_part":1,"faction_variant":"heretic_lab","label":"渎神血镰"},
		{"limb_part":"arm_shield","drop_part":2,"faction_variant":"bone_court","label":"圣庭锯盾"},
		{"limb_part":"arm_blade","drop_part":10,"faction_variant":"heretic_lab","label":"啮骨链锯"},
		{"limb_part":"arm_drill","drop_part":11,"faction_variant":"brass_order","label":"发条撞锤"},
		{"limb_part":"arm_drill","drop_part":13,"faction_variant":"deep_abyss","label":"霜核喷口"},
		{"limb_part":"arm_blade","drop_part":17,"faction_variant":"bone_court","label":"圣裁炽刃"},
	],
	"gland_head_socket":[
		{"limb_part":"gland_eye","drop_part":6,"faction_variant":"deep_abyss","label":"深海复眼"},
		{"limb_part":"gland_venom","drop_part":9,"faction_variant":"rot_garden","label":"腐生毒囊"},
		{"limb_part":"gland_eye","drop_part":51,"faction_variant":"deep_abyss","label":"耳蜗听骨冠"},
		{"limb_part":"gland_venom","drop_part":53,"faction_variant":"heretic_lab","label":"沸血狼颚"},
		{"limb_part":"gland_eye","drop_part":35,"faction_variant":"bone_court","label":"戒律目镜"},
	],
	"leg_socket":[
		{"limb_part":"arm_blade","drop_part":36,"faction_variant":"brood_hive","label":"蛛皇步足"},
		{"limb_part":"arm_shield","drop_part":67,"faction_variant":"bone_court","label":"圣骨步足"},
	],
}
const FACTION_POOLS={
	"reef":["brass_order","brood_hive"],
	"bell":["brass_order","brood_hive"],
	"furnace":["heretic_lab","rot_garden","bone_court","deep_abyss","brass_order","brood_hive"],
	"spire":["heretic_lab","rot_garden","bone_court","deep_abyss","brass_order","brood_hive"],
	"chamber":["brass_order","brood_hive","heretic_lab","bone_court","rot_garden","deep_abyss"],
	"endless":["brass_order","brood_hive","heretic_lab","bone_court","rot_garden","deep_abyss"],
}
const FACTION_SHORT={
	"wild":"",
	"brass_order":"修会",
	"brood_hive":"母群",
	"heretic_lab":"渎神",
	"bone_court":"圣庭",
	"rot_garden":"腐生",
	"deep_abyss":"深海",
}
var lab
var r={}
var paired_reward_id:=""
# 掉落规则版本："doc15"（正式下潜唯一首测表：普通 20/35、变异 30/55、精英 50/80、首领胜利 100/100）| "doc14"（14号对照：15/50、50/100）| "legacy"（旧版对照：18/42、55/85）
var loot_rules:String="doc15"
func _init(store):
	lab=store
	r=lab.data.reef
	if r.is_empty():
		if lab.growth_active():lab.data.growth.steps=0
		var z=str(lab.data.get("dive_zone","reef"))
		if z=="bell" and not bool(lab.data.get("bell_unlocked",false)):z="reef"
		if z=="furnace" and not bool(lab.data.get("furnace_unlocked",false)):z="bell" if bool(lab.data.get("bell_unlocked",false)) else "reef"
		if z=="spire" and not bool(lab.data.get("spire_unlocked",false)):z="furnace" if bool(lab.data.get("furnace_unlocked",false)) else "reef"
		if z=="chamber" and not bool(lab.data.get("chamber_unlocked",false)):z="spire" if bool(lab.data.get("spire_unlocked",false)) else "reef"
		if z=="endless" and not bool(lab.data.get("endless_unlocked",false)):z="chamber" if bool(lab.data.get("chamber_unlocked",false)) else "reef"
		var init_depth:int=clampi(int(lab.data.get("dive_pressure",1)),1,lab.max_pressure_for(z)) if z!="endless" else 1
		var active_wid:String=str(lab.data.get("active_work_id","")) if not bool(lab.data.get("active_work_dirty",false)) else ""
		var active_wrev:int=int(lab.data.get("active_work_revision",1)) if active_wid!="" else 0
		r={"zone":z,"phase":"start","room":"A","hp":_player_max_hp(),"ward":0,"cool":[],"charge":0,"depth":init_depth,
		"path":"","visited":"","side":5 if (z=="reef" and int(lab.data.hunt)==2) else 4,"log":[],"reward_log":[],"amount":0,"points":0,
		"seed":randi()%10000000,"route":0,"goal":-1,"stop":"","wins":0,"attempt":0,"settled_rooms":[],"claimed_contracts":[],
		"mutations":[],"pending_mutation_offer":[],"mutation_node":"","resume_phase":"","pending_continue":"","claimed_nodes":[],
		"last_battle_loot":[],"haul_loot":[],"work_id":active_wid,"work_revision":active_wrev}
	else:
		if not r.has("zone"):r["zone"]="reef"
		if not r.has("work_id"):r["work_id"]=""
		if not r.has("work_revision"):r["work_revision"]=0
		if not r.has("reward_log"):r["reward_log"]=[]
		if not r.has("attempt"):r["attempt"]=0
		if not r.has("settled_rooms"):r["settled_rooms"]=[]
		if not r.has("claimed_contracts"):r["claimed_contracts"]=[]
		if not r.has("mutations"):r["mutations"]=[]
		if not r.has("pending_mutation_offer"):r["pending_mutation_offer"]=[]
		if not r.has("mutation_node"):r["mutation_node"]=""
		if not r.has("resume_phase"):r["resume_phase"]=""
		if not r.has("pending_continue"):r["pending_continue"]=""
		if not r.has("claimed_nodes"):r["claimed_nodes"]=[]
		if not r.has("last_battle_loot"):r["last_battle_loot"]=[]
		if not r.has("haul_loot"):r["haul_loot"]=[]
		if not r.has("boss_revealed"):
			var entered_h:bool=(str(r.get("room",""))=="H" or ("H" in str(r.get("visited",""))))
			r["boss_revealed"]=entered_h or (not bool(r.get("boss_blind",false)))
		if not r.has("boss_was_public"):
			r["boss_was_public"]=not bool(r.get("boss_blind",false))
		if r.get("rift_open",false) and not r.get("rift_cleared",false):_prepare_rift()

func zone_id()->String:
	return str(r.get("zone","reef"))

func boss_is_hidden()->bool:
	return bool(r.get("boss_blind",false)) and not bool(r.get("boss_revealed",false))

func boss_real_name()->String:
	var bv:String=str(r.get("boss_variant",""))
	if bv!="":
		return Fight.variant_boss_name(bv)
	if zone_id()=="endless":return ENDLESS_ROOMS["H"]
	if zone_id()=="chamber":return CHAMBER_ROOMS["H"]
	if zone_id()=="spire":return SPIRE_ROOMS["H"]
	if zone_id()=="furnace":return FURNACE_ROOMS["H"]
	return BELL_ROOMS["H"] if zone_id()=="bell" else ROOMS["H"]

func boss_limb_name(side:int)->String:
	if boss_is_hidden():
		return "未知部位 Ⅰ" if side==4 else "未知部位 Ⅱ"
	var bv:String=str(r.get("boss_variant",""))
	if bv!="" and Fight.VARIANT_BOSS_META.has(bv):
		var limbs:Array=Fight.VARIANT_BOSS_META[bv].limbs
		return str(limbs[0 if side==4 else 1])
	var names:=limb_names()
	return str(names[clampi(side,0,names.size()-1)])

func boss_limb_names()->Array:
	return [boss_limb_name(4),boss_limb_name(5)]

func can_toggle_boss_blind()->bool:
	return str(r.get("phase",""))=="start" and str(r.get("boss_pool_kind",""))=="explore"

func toggle_boss_blind()->bool:
	if not can_toggle_boss_blind():
		return false
	var z:=zone_id()
	var bucket:="endless" if z=="endless" else "main"
	var tx:=_begin_run_tx()
	var bm:Dictionary=(lab.data.get("boss_blind_mode",{}) as Dictionary).duplicate() if (lab.data.get("boss_blind_mode") is Dictionary) else {"main":false,"endless":false}
	if bool(r.get("boss_blind",false)):
		# 暗牌 -> 明牌：立即揭示已冻结首领（不重抽），放弃本段暗牌加成
		r["boss_blind"]=false
		r["boss_revealed"]=true
		r["boss_was_public"]=true
		bm[bucket]=false
		lab.data["boss_blind_mode"]=bm
	else:
		# 明牌 -> 切换偏好；若本段已明牌（boss_was_public），防偷看白嫖，仅对下段/下趟生效
		var next_pref:bool=not bool(bm.get(bucket,false))
		bm[bucket]=next_pref
		lab.data["boss_blind_mode"]=bm
		if next_pref and not bool(r.get("boss_was_public",false)):
			r["boss_blind"]=true
			r["boss_revealed"]=false
	return _commit_run_tx(tx)

func room_name(key:String)->String:
	if key=="X":return "章节裂隙"
	if key=="H":
		if boss_is_hidden():
			return "未知首领（暗牌）"
		return boss_real_name()
	if zone_id()=="endless":return ENDLESS_ROOMS[key]
	if zone_id()=="chamber":return CHAMBER_ROOMS[key]
	if zone_id()=="spire":return SPIRE_ROOMS[key]
	if zone_id()=="furnace":return FURNACE_ROOMS[key]
	return BELL_ROOMS[key] if zone_id()=="bell" else ROOMS[key]

func pressure_label()->String:
	if zone_id()=="endless":return "无尽 %d 层"%int(r.depth)
	return ["","常压","加压","超压","禁忌深度"][clampi(int(r.depth),1,4)]

func zone_title()->String:
	if zone_id()=="endless":return "无 尽 深 渊"
	if zone_id()=="chamber":return "造 物 主 心 室"
	if zone_id()=="spire":return "灵 视 菌 塔"
	if zone_id()=="furnace":return "炼 血 熔 炉"
	return "骨 钟 工 坊" if zone_id()=="bell" else "泄 压 肉 渠"

func loot_zone()->String:
	if r.get("room","")=="X":return str(r.get("rift_source",zone_id()))
	return zone_id()

func part_table()->Array:
	return Fight.part_table_for(loot_zone())

func limb_names(for_loot:=false)->Array:
	var source_zone:=loot_zone() if for_loot else zone_id()
	if source_zone=="endless":return Fight.ENDLESS_LIMBS
	if source_zone=="chamber":return Fight.CHAMBER_LIMBS
	if source_zone=="spire":return Fight.SPIRE_LIMBS
	if source_zone=="furnace":return Fight.FURNACE_LIMBS
	return Fight.BELL_LIMBS if source_zone=="bell" else Fight.LIMBS

func species_names(for_loot:=false)->Array:
	var source_zone:=loot_zone() if for_loot else zone_id()
	if source_zone=="endless":return Fight.ENDLESS_SPECIES
	if source_zone=="chamber":return Fight.CHAMBER_SPECIES
	if source_zone=="spire":return Fight.SPIRE_SPECIES
	if source_zone=="furnace":return Fight.FURNACE_SPECIES
	return Fight.BELL_SPECIES if source_zone=="bell" else Fight.SPECIES

func checkpoint()->bool:
	lab.data.reef=r
	return lab.save()

func _begin_run_tx()->Dictionary:
	return {
		"data":lab._begin_tx(),
		"r":r.duplicate(true),
		"had_reef":not (lab.data.get("reef",{}) as Dictionary).is_empty(),
	}

func _rollback_run_tx(tx:Dictionary):
	if not lab.persistent:
		return
	lab._restore_tx(tx.data)
	r.clear()
	r.merge(tx.r)
	lab.data["reef"]=r if bool(tx.had_reef) else {}

func _commit_run_tx(tx:Dictionary)->bool:
	if not checkpoint():
		_rollback_run_tx(tx)
		return false
	return true

func _player_max_hp()->int:
	var frame:=str(lab.data.get("gene_seeds",{}).get("frame",""))
	if frame=="seed_ossmodula":return 130
	if frame=="seed_chitin_limb":return 85
	return 100

# 17 号 §5.6 可选章节裂隙 X：已解锁骨钟且本趟加压(depth>=2)时在第二岔路独立出现，永不挤走 E/F
func roll_chapter_rift(force_roll:int=-1)->bool:
	if zone_id()=="endless" or not bool(lab.data.get("bell_unlocked",false)) or int(r.get("depth",1))<2:
		r["rift_open"]=false
		return false
	var misses:int=int(lab.data.get("rift_misses",0))
	var rate:int=25 if int(r.depth)==2 else (35 if int(r.depth)==3 else 50)
	var hit_rift:bool=false
	if misses>=2:
		hit_rift=true
	else:
		var rv:int=force_roll if force_roll>=0 else (int(r.get("seed",1))%100)
		hit_rift=(rv<rate)
	if hit_rift:_prepare_rift()
	r["rift_open"]=hit_rift
	r["rift_cleared"]=false
	lab.data["rift_misses"]=0 if hit_rift else (misses+1)
	return hit_rift

func _prepare_rift():
	var candidates:=[]
	for chapter in Fight.CHAPTERS:
		if chapter!=zone_id() and (chapter=="reef" or lab.data.get(chapter+"_unlocked",false)):
			candidates.append(chapter)
	if candidates.is_empty():return
	var key:=_segment_key()
	if r.get("rift_segment","")==key and r.get("rift_source","") in candidates and r.has("rift_part") and r.has("rift_echo"):return
	var rng:=RandomNumberGenerator.new()
	rng.seed=Fight.derive_seed(Fight.ENCOUNTER_VERSION,int(r.seed),zone_id(),int(r.depth),"X","",1,"","cross_chapter")
	var source:=str(candidates[rng.randi_range(0,candidates.size()-1)])
	var pool:Array=FACTION_POOLS[source]
	r["rift_segment"]=key
	r["rift_source"]=source
	r["rift_part"]=Fight.drop_part_for(source,rng.randi_range(0,3),true)
	r["rift_faction"]=str(pool[rng.randi_range(0,pool.size()-1)])
	var echoes:=Fight.ECHO_KEYS.duplicate()
	echoes.erase(Fight.pressure_echo(r))
	echoes.erase(str(r.get("tide_echo","")))
	r["rift_echo"]=str(echoes[rng.randi_range(0,echoes.size()-1)])

func settle_rift_win(commit:=true)->Dictionary:
	if not bool(r.get("rift_open",false)) or bool(r.get("rift_cleared",false)):
		return {}
	var tx:=_begin_run_tx() if commit else {}
	_prepare_rift()
	if not r.has("rift_source"):
		if commit:_rollback_run_tx(tx)
		return {}
	r["rift_cleared"]=true
	lab.add_catalyst("aberrant_fluid",1)
	var fv:=str(r.rift_faction)
	var rpart:=int(r.rift_part)
	var is_new_r:bool=true
	for o in lab.data.organs:
		if int(o.part)==rpart:
			is_new_r=false
			break
	var uid:int=lab.add_organ(rpart,"blue",lab.roll_trait(int(r.get("seed",1))),"rift",fv)
	var source_label:="裂隙 · "+str(Fight.CHAPTER_NAMES[r.rift_source])
	_record_battle_loot({"kind":"catalyst","catalyst_id":"aberrant_fluid","rarity":"special","amount":1,"reason":"章节裂隙","source":"章节裂隙","title":"禁忌畸变液","full_name":"禁忌畸变液","outcome":"禁忌畸变液 ×1"})
	_record_battle_loot({"kind":"organ","part":rpart,"rarity":"blue","faction":fv,"amount":1,"is_new":is_new_r,"reason":"章节裂隙","source":source_label,"outcome":"跨章变体完整件"})
	r.log.push_front("章节裂隙突破 · 禁忌畸变液 ×1 + 跨章变体")
	if commit and not _commit_run_tx(tx):
		return {}
	return {"source":r.rift_source,"part":rpart,"catalyst":"aberrant_fluid","organ_uid":uid,"faction_variant":fv}

func start_room(key, commit:bool=true)->bool:
	var tx:=_begin_run_tx() if commit else {}
	lab.data.dive_active=false
	r.room=key
	if key=="X":_prepare_rift()
	if key in ["B","C"]:r.path=key
	if key=="E":
		var mhp:=_player_max_hp()
		r.ward=maxf(0.0,(float(r.hp)+25.0-float(mhp))*0.5)
		r.hp=mini(mhp,int(r.hp)+25)
		r.visited+="E"
		r.room="G"
	elif key=="A":
		r.path=""
		r.visited=""
		r["rift_open"]=false
		r["hunt_complete"]=false
		freeze_segment(true)
	elif key=="H":
		r["boss_revealed"]=true
	# 按项目编号锁定本趟胚胎。成熟后不自动换到另一舱。
	var project:Dictionary={}
	if 28 in lab.circuit_parts():
		if not r.has("carrier_id"):r["carrier_id"]=str(lab.selected_embryo().get("project_id",""))
		for candidate in lab.active_cultures():
			if str(candidate.project_id)==str(r.carrier_id):project=candidate
	r["carrier"]={"id":str(project.get("project_id","")),"left":int(project.get("target",0))-int(project.get("progress",0)),"umb":str(project.get("umbilical",""))}
	r["break_pref"]=lab.break_pref()
	r["collected_genes"]=lab.data.genes.duplicate()
	r["hunt_part"]=int(lab.data.hunt)
	r["auto_policy"]=lab.data.get("auto_policy",{}).duplicate(true)
	r["links"]=lab.custom_link()
	var tb=lab.data.get("tide_bounty",{})
	if tb is Dictionary and bool(tb.get("accepted",false)) and str(tb.get("zone",""))==zone_id():
		r["tide_echo"]=str(tb.get("echo",""))
	else:
		r["tide_echo"]=""
	r["attempt"]=int(r.get("attempt",0))+1
	r.phase="fight"
	if commit:
		return _commit_run_tx(tx)
	return true

func is_tutorial_segment()->bool:
	return zone_id()=="reef" and int(r.depth)==1 and int(lab.data.get("boss_wins",0))==0

func _last_explore_boss(z:String)->String:
	var hist=lab.data.get("boss_pool_history",{})
	if hist is Dictionary and hist.has(z):
		var hv:=str(hist[z])
		if z=="endless":
			return hv if hv in ENDLESS_FULL_BOSSES else ""
		if hv==("native:"+z) or hv in ENDLESS_FULL_BOSSES:
			return hv
		return ""
	var legacy:=str(lab.data.get("last_boss_variant",""))
	if legacy=="":
		return ""
	if z=="endless":
		return legacy if legacy in ENDLESS_FULL_BOSSES else ""
	if legacy==("native:"+z):
		return legacy
	if z=="chamber":
		return legacy if legacy in ["rogue_sculptor","black_lotus"] else ""
	return legacy if legacy==str(ZONE_VARIANT_BOSS.get(z,"")) else ""

static func _pick_weighted_boss(rng:RandomNumberGenerator, entries:Array)->String:
	var total:float=0.0
	for e in entries:
		total+=maxf(0.0,float(e.weight))
	if total<=0.0:
		return str(entries[0].id) if not entries.is_empty() else ""
	var roll:float=rng.randf()*total
	var acc:float=0.0
	for e in entries:
		acc+=maxf(0.0,float(e.weight))
		if roll<=acc:
			return str(e.id)
	return str(entries.back().id)

func _pick_segment_boss(z:String, depth:int)->Dictionary:
	# 1. 定向追猎保护：追猎本章原版 BOSS 专属部位时，锁定原版首领且明牌，绝不卡 72 件器官收集
	var hunt_id:int=int(lab.data.get("hunt",-1))
	if z!="endless" and hunt_id>=0:
		var zparts:Array=Fight.part_table_for(z)
		if zparts.size()>=6 and (hunt_id==int(zparts[4]) or hunt_id==int(zparts[5])):
			return {"variant":"","blind":false,"pool_kind":"hunt"}
	var rng:=RandomNumberGenerator.new()
	rng.seed=Fight.derive_seed(Fight.ENCOUNTER_VERSION,int(r.seed),z,depth,"H","",1,"","boss_variant")
	var last_v:String=_last_explore_boss(z)
	# 2. 主线五章：常压固定原版；高压采用 0.5× 同首领权重惩罚（非硬禁重复），禁忌权重按 70% 稳态分布校准；默认明牌、可选暗牌
	if z!="endless":
		if depth<=1:
			return {"variant":"","blind":false,"pool_kind":"fixed"}
		var want_blind:bool=lab.boss_blind_enabled(z)
		if z=="chamber":
			var w_nat:float=50.0 if depth>=4 else 7.0
			var w_r:float=61.0 if depth>=4 else 3.0
			var w_l:float=61.0 if depth>=4 else 3.0
			if last_v=="native:chamber":w_nat*=BOSS_REPEAT_WEIGHT
			elif last_v=="rogue_sculptor":w_r*=BOSS_REPEAT_WEIGHT
			elif last_v=="black_lotus":w_l*=BOSS_REPEAT_WEIGHT
			var ch_pick:=_pick_weighted_boss(rng,[{"id":"","weight":w_nat},{"id":"rogue_sculptor","weight":w_r},{"id":"black_lotus","weight":w_l}])
			return {"variant":ch_pick,"blind":want_blind,"pool_kind":"explore"}
		var alt:String=str(ZONE_VARIANT_BOSS.get(z,""))
		if alt=="":
			return {"variant":"","blind":false,"pool_kind":"fixed"}
		var w_native:float=10.0 if depth>=4 else 1.0
		var w_alt:float=34.0 if depth>=4 else 1.0
		if last_v==("native:"+z):w_native*=BOSS_REPEAT_WEIGHT
		elif last_v==alt:w_alt*=BOSS_REPEAT_WEIGHT
		var chosen:=_pick_weighted_boss(rng,[{"id":"","weight":w_native},{"id":alt,"weight":w_alt}])
		return {"variant":chosen,"blind":want_blind,"pool_kind":"explore"}
	# 3. 无尽深渊：每逢第 5/10/15… 层固定深渊主宰；常规层 ≥3 候选严格不连续，<3 候选走 0.5× 权重惩罚；可选暗牌
	if depth%5==0:
		return {"variant":"","blind":false,"pool_kind":"fixed"}
	var pool:Array=ENDLESS_EARLY_BOSSES if depth<=2 else ENDLESS_FULL_BOSSES
	var raw_bag=lab.data.get("endless_boss_bag",[])
	var bag:Array=[]
	if raw_bag is Array:
		for item in raw_bag:
			var bid:=str(item)
			if bid in ENDLESS_FULL_BOSSES and bid not in bag:
				bag.append(bid)
	var cands:Array=[]
	for bid in pool:
		if not (bid in bag):
			cands.append(bid)
	if cands.is_empty():
		cands=pool.duplicate()
	var pick:String=""
	if cands.size()>=3 and last_v in cands:
		cands.erase(last_v)
		pick=str(cands[rng.randi_range(0,cands.size()-1)])
	elif cands.size()==2 and last_v in cands:
		var entries:Array=[]
		for cid in cands:
			entries.append({"id":str(cid),"weight":BOSS_REPEAT_WEIGHT if str(cid)==last_v else 1.0})
		pick=_pick_weighted_boss(rng,entries)
	else:
		pick=str(cands[rng.randi_range(0,cands.size()-1)])
	return {"variant":pick,"blind":lab.boss_blind_enabled("endless"),"pool_kind":"explore"}

func _segment_key()->String:
	return "%d/%s/%d"%[int(r.seed),zone_id(),int(r.depth)]

func ensure_segment_frozen():
	var sk=_segment_key()
	var fm:Dictionary=r.get("formations",{})
	if int(r.get("encounter_version",0))==Fight.ENCOUNTER_VERSION and str(r.get("segment_key",""))==sk and not fm.is_empty():
		return
	freeze_segment(false)

func _fixed_species_for(z:String, rm_key:String, high:bool)->Array:
	if z in ["bell","furnace","spire","chamber","endless"]:
		match rm_key:
			"A":return [0,2,0] if high else [0,2]
			"B":return [0,1,2,0] if high else [0,1,2]
			"C":return [1,0,2,2]
			"D":return [0,1,2,2] if high else [0,1,2]
			"F_B":return ([0,0,1] if z=="bell" else [0,1,2])
			"F_C":return [1,2,2]
			"G":return [0,1,0,3,2] if (z=="bell" and high) else [0,1,3,2]
			"H":return [4]
	else:
		match rm_key:
			"A":return [0,2,0] if high else [0,2]
			"B":return [1,0,2,0] if high else [1,0,2]
			"C":return [0,2,2,1] if high else [0,2,2]
			"D":return [1,0,2,0] if high else [1,0,2]
			"F_B":return [1,1,0]
			"F_C":return [0,2,2]
			"G":return [1,0,3,2] if high else [1,0,3]
			"H":return [4]
	return [0]

func _row_of(sp:int)->int:
	return 1 if sp in [2,3] else 0

func _is_wave_valid(units:Array, rm_key:String, max_grafts:int)->bool:
	if units.is_empty():return false
	if rm_key=="H":return units.size()==1 and int(units[0].get("species",-1))==4
	if units.size()<2 or units.size()>5:return false
	var front=0
	var back=0
	var elite=0
	var grafts=0
	var link_or_regen=0
	for u in units:
		var sp=int(u.get("species",0))
		if sp in [0,1]:front+=1
		else:back+=1
		if sp==3:elite+=1
		var limbs:Array=u.get("limbs",[])
		for l in limbs:
			if bool(l.get("grafted",false)):grafts+=1
		var tr:Dictionary=u.get("traits",{})
		if tr.has("tr_thorns_shell") and tr.has("tr_carapace_molt"):return false
		if tr.has("tr_ward_crush") and tr.has("tr_fast_windup"):return false
		if tr.has("tr_link_shield") or tr.has("tr_limb_regen"):link_or_regen+=1
	if front<1:return false
	if elite>1:return false
	if rm_key=="G" and elite!=1:return false
	if units.size()==5 and not ((front==2 and back==3) or (front==3 and back==2)):return false
	if grafts>max_grafts:return false
	if link_or_regen>1:return false
	return true

func _build_unit_spec(z:String, depth:int, rm_key:String, wave_no:int, seat:int, sp:int, fv:String="wild", use_variant:bool=false)->Dictionary:
	var uid="%d/%s/%d/%s/%d/%02d"%[int(r.seed),z,depth,rm_key,wave_no,seat+1]
	var is_boss=(rm_key=="H" and sp==4)
	var limb_sp=int(r.get("side",4)) if is_boss else sp
	var sock_id=Fight.socket_for(z,limb_sp)
	var pick_var:bool=(not is_boss) and (use_variant or (fv!="wild" and (depth>=2 or rm_key in ["F_B","F_C","G"])))
	var dp=Fight.drop_part_for(z,limb_sp,pick_var)
	return {
		"uid":uid,
		"wave":wave_no,
		"seat":seat,
		"species":sp,
		"row":_row_of(sp),
		"faction_variant":fv,
		"is_boss":is_boss,
		"contract_host":false,
		"traits":{},
		"limbs":[{
			"origin_uid":uid,
			"origin_socket":sock_id,
			"socket_id":sock_id,
			"limb_part":"%s:%d"%[z,limb_sp],
			"drop_part":dp,
			"species":limb_sp,
			"host_species":sp,
			"is_boss":is_boss,
			"is_summon":false,
			"faction_variant":fv,
			"grafted":false,
			"reward_eligible":true,
			"broken":false,
			"broken_tick":-1,
			"wave":wave_no,
			"seat":seat,
		}],
	}

func _sample_formation(rng:RandomNumberGenerator, rm_key:String, high:bool, z:String)->Array:
	if rm_key=="H":return [4]
	var out:Array=[]
	var size_n:int
	if rm_key=="A":
		size_n=(3 if rng.randi_range(0,1)==1 else 2) if (high or z=="endless") else 2
	elif rm_key=="G":
		size_n=rng.randi_range(4,5) if (high or z=="endless") else rng.randi_range(3,4)
	else:
		size_n=rng.randi_range(3,4) if (high or z=="endless") else 3
	# 主题倾向：B / F_B 偏前排重甲，C / F_C 偏后排火力
	var front_pool:Array=[1,1,0] if rm_key in ["B","F_B"] else ([0,1] if rm_key in ["A","D","G"] else [0,0,1])
	var back_target=1
	if rm_key=="G":
		back_target=1 if size_n<=3 else (2 if size_n==4 else (2 if rng.randi_range(0,1)==0 else 3))
	elif rm_key in ["C","F_C"]:
		back_target=mini(size_n-1,2 if size_n>=3 else 1)
	elif rm_key in ["B","F_B"]:
		back_target=1 if size_n<=3 else rng.randi_range(1,2)
	elif rm_key=="A":
		back_target=1
	else:
		back_target=clampi(size_n/2,1,size_n-1)
	var front_target=size_n-back_target
	if rm_key=="G":
		# G 房必含 1 名精英（species == 3），且辅助配额至多 1
		out.append(3)
		back_target-=1
	for _f in front_target:
		out.append(int(front_pool[rng.randi_range(0,front_pool.size()-1)]))
	for _b in back_target:
		out.append(2)
	# 稳定排序：前排在前（保留原有席位直觉），精英放在后排前位
	out.sort_custom(func(a:int, b:int)->bool:
		var ra=0 if a in [0,1] else (1 if a==3 else 2)
		var rb=0 if b in [0,1] else (1 if b==3 else 2)
		return ra<rb
	)
	return out

func _apply_graft_to_unit(u:Dictionary, graft_def:Dictionary, fv_override:String=""):
	var limbs:Array=u.get("limbs",[])
	if limbs.is_empty():return
	var l:Dictionary=limbs[0]
	var fv=fv_override if (fv_override!="" and fv_override!="wild") else str(graft_def.get("faction_variant","brass_order"))
	l["limb_part"]=str(graft_def.get("limb_part",""))
	l["drop_part"]=int(graft_def.get("drop_part",l.get("drop_part",0)))
	l["faction_variant"]=fv
	l["grafted"]=true
	u["faction_variant"]=fv
	u["limbs"]=[l]

func _find_graft_for_part(part_id:int, sock_id:String)->Dictionary:
	var list:Array=GRAFT_WHITELIST.get(sock_id,[])
	for g in list:
		if int(g.get("drop_part",-1))==part_id:
			return g
	return {}

func _any_graft_for_part(part_id:int)->Dictionary:
	var keys=GRAFT_WHITELIST.keys()
	keys.sort()
	for sk in keys:
		var g=_find_graft_for_part(part_id,sk)
		if not g.is_empty():
			var out=g.duplicate()
			out["socket_id"]=sk
			return out
	return {}

func _ensure_species_in_room(fm:Dictionary, units_map:Dictionary, rm_key:String, sp:int, z:String, depth:int, fv:String="wild", require_part:int=-1)->String:
	var waves:Array=fm.get(rm_key,[])
	if waves.is_empty():return ""
	var w1:Array=waves[0]
	for uid in w1:
		var u:Dictionary=units_map[uid]
		if int(u.get("species",0))==sp and (require_part<0 or int(u.limbs[0].get("drop_part",-1))==require_part):
			return uid
	# 若已存在该物种且非契约猎主，但被嫁接覆盖了原生 drop_part，则优先还原为原生部位
	var target_row=_row_of(sp)
	var replace_idx=-1
	if require_part>=0:
		for i in w1.size():
			var u:Dictionary=units_map[w1[i]]
			if int(u.get("species",0))==sp and not bool(u.get("contract_host",false)):
				replace_idx=i
				break
	# 优先替换同排且非精英、非契约猎主的席位
	if replace_idx<0:
		for i in w1.size():
			var u:Dictionary=units_map[w1[i]]
			if int(u.get("species",0))==3 or bool(u.get("contract_host",false)):continue
			if _row_of(int(u.get("species",0)))==target_row:
				replace_idx=i
				break
	if replace_idx<0:
		for i in w1.size():
			var u:Dictionary=units_map[w1[i]]
			if int(u.get("species",0))==3 or bool(u.get("contract_host",false)):continue
			if sp in [0,1] or _row_of(int(u.get("species",0)))==target_row:
				replace_idx=i
				break
	if replace_idx<0:return ""
	var old_uid:String=w1[replace_idx]
	var old_u:Dictionary=units_map[old_uid]
	var seat=int(old_u.get("seat",replace_idx))
	var keep_fv=fv if fv!="wild" else str(old_u.get("faction_variant","wild"))
	var nu=_build_unit_spec(z,depth,rm_key,1,seat,sp,keep_fv,require_part>=0 and require_part==Fight.drop_part_for(z,sp,true))
	if require_part>=0:
		nu.limbs[0]["drop_part"]=require_part
		if keep_fv=="wild" and require_part==Fight.drop_part_for(z,sp,true) and require_part!=Fight.drop_part_for(z,sp,false):
			var fp:Array=FACTION_POOLS.get(z,["brass_order"])
			var vfv:=str(fp[sp%fp.size()])
			nu["faction_variant"]=vfv
			nu.limbs[0]["faction_variant"]=vfv
	nu["traits"]=old_u.get("traits",{})
	units_map.erase(old_uid)
	units_map[nu.uid]=nu
	w1[replace_idx]=nu.uid
	waves[0]=w1
	fm[rm_key]=waves
	return str(nu.uid)

func freeze_segment(force:bool=false):
	var z=zone_id()
	var depth=maxi(1,int(r.depth))
	var high=depth>1
	var sk=_segment_key()
	var existing_fm:Dictionary=r.get("formations",{})
	if not force and int(r.get("encounter_version",0))==Fight.ENCOUNTER_VERSION and str(r.get("segment_key",""))==sk and not existing_fm.is_empty():
		return
	var tut=is_tutorial_segment()
	var fm:Dictionary={}
	var units_map:Dictionary={}
	var seg_grafts=0
	var seg_graft_cap=0 if tut else (1 if z in ["reef","bell"] else (3 if z in ["furnace","spire"] else 12))
	var wave_graft_cap=0 if tut else (2 if z in ["chamber","endless"] else 1)
	var fv_pool:Array=FACTION_POOLS.get(z,["brass_order","brood_hive"])
	var room_keys=["A","B","C","D","F_B","F_C","G","H"]
	for rm_key in room_keys:
		var wave_count=2 if (z in ["furnace","spire","chamber","endless"] and rm_key in ["F_B","F_C","G"]) else 1
		var path_hint="B" if rm_key=="F_B" else ("C" if rm_key=="F_C" else "")
		var rm_waves:Array=[]
		for w in range(1,wave_count+1):
			var sp_list:Array
			if tut:
				sp_list=_fixed_species_for(z,rm_key,high)
			else:
				var f_rng=RandomNumberGenerator.new()
				f_rng.seed=Fight.derive_seed(Fight.ENCOUNTER_VERSION,int(r.seed),z,depth,rm_key,path_hint,w,"","formation")
				sp_list=_sample_formation(f_rng,rm_key,high,z)
			var w_units:Array=[]
			for seat in sp_list.size():
				var sp=int(sp_list[seat])
				var fv="wild"
				if not tut and rm_key!="H":
					var v_rng=RandomNumberGenerator.new()
					v_rng.seed=Fight.derive_seed(Fight.ENCOUNTER_VERSION,int(r.seed),z,depth,rm_key,path_hint,w,str(seat),"faction")
					var v_chance=28 if z in ["reef","bell"] else (55 if z in ["furnace","spire"] else 85)
					if v_rng.randi_range(1,100)<=v_chance:
						fv=str(fv_pool[v_rng.randi_range(0,fv_pool.size()-1)])
				w_units.append(_build_unit_spec(z,depth,rm_key,w,seat,sp,fv))
			# 嫁接装配（遵守段/波配额与挂点白名单）
			if not tut and rm_key!="H" and seg_grafts<seg_graft_cap:
				var allow_here=(z in ["furnace","spire","chamber","endless"]) or (z in ["reef","bell"] and (high or rm_key in ["F_B","F_C","G"]))
				if allow_here:
					# 切片 3A：加压肉渠 B/F_B 若含巨蟹，优先给首只巨蟹装修会蜂巢
					if z=="reef" and high and rm_key in ["B","F_B","G"]:
						for wu in w_units:
							if int(wu.species)==1 and seg_grafts<seg_graft_cap:
								_apply_graft_to_unit(wu,GRAFT_WHITELIST["back_socket"][0],"brass_order")
								seg_grafts+=1
								break
					else:
						var g_rng=RandomNumberGenerator.new()
						g_rng.seed=Fight.derive_seed(Fight.ENCOUNTER_VERSION,int(r.seed),z,depth,rm_key,path_hint,w,"","graft")
						var wave_grafts=0
						var want_graft=1 if (z in ["chamber","endless"] or rm_key in ["B","C","G"]) else (1 if g_rng.randi_range(1,100)<=55 else 0)
						if z in ["chamber","endless"] and g_rng.randi_range(1,100)<=35:
							want_graft=2
						for wu in w_units:
							if wave_grafts>=want_graft or wave_grafts>=wave_graft_cap or seg_grafts>=seg_graft_cap:break
							var sk_id=str(wu.limbs[0].get("socket_id",""))
							var opts:Array=GRAFT_WHITELIST.get(sk_id,[])
							if opts.is_empty():continue
							var chosen:Dictionary=opts[g_rng.randi_range(0,opts.size()-1)]
							_apply_graft_to_unit(wu,chosen)
							wave_grafts+=1
							seg_grafts+=1
			# 特性分配（使用派生种子，消除第 2 波常量种子 42）
			if not tut and (z in ["spire","chamber","endless"] or (z=="furnace" and high)):
				var t_rng=RandomNumberGenerator.new()
				t_rng.seed=Fight.derive_seed(Fight.ENCOUNTER_VERSION,int(r.seed),z,depth,rm_key,path_hint,w,"","traits")
				var max_t=3 if (z=="endless" or (z in ["spire","chamber"] and high)) else (2 if z in ["spire","chamber"] else 1)
				var per_u=mini(3,1+int(depth/2)) if z=="endless" else (2 if (z in ["spire","chamber"] and (high or rm_key in ["G","H"])) else 1)
				Fight.assign_enemy_traits(w_units,t_rng,max_t,per_u)
			# 合法性校验，违背时回退至安全模板
			if not _is_wave_valid(w_units,rm_key,wave_graft_cap):
				w_units.clear()
				var fb=_fixed_species_for(z,rm_key,high)
				for seat in fb.size():
					w_units.append(_build_unit_spec(z,depth,rm_key,w,seat,int(fb[seat]),"wild"))
			var uid_list:Array=[]
			for wu in w_units:
				units_map[wu.uid]=wu
				uid_list.append(wu.uid)
			rm_waves.append(uid_list)
		fm[rm_key]=rm_waves
	# === 三类追猎与契约 100% 可达性保障（10 号 §1.1） ===
	var hunt_branch=""
	var hunt_uid=""
	var hunt_rooms:Array=[]
	var hunt_warning=""
	# 1. 无尽追猎契约宿主保障
	if z=="endless" and lab.contract_active():
		var c:Dictionary=lab.data.get("hunt_contract",{})
		var c_part=int(c.get("part",-1))
		var c_fv=str(c.get("faction","bone_court"))
		if c_part>=0 and fm.has("G") and not (fm["G"] as Array).is_empty():
			var gw1:Array=fm["G"][0]
			var host_uid=""
			for uid in gw1:
				var u:Dictionary=units_map[uid]
				if int(u.limbs[0].get("drop_part",-1))==c_part:
					u["contract_host"]=true
					u["faction_variant"]=c_fv
					u.limbs[0]["faction_variant"]=c_fv
					host_uid=uid
					break
			if host_uid=="":
				var g_info=_any_graft_for_part(c_part)
				var chosen_uid=""
				for uid in gw1:
					var u:Dictionary=units_map[uid]
					if int(u.species)==3:
						chosen_uid=uid
						break
				if chosen_uid=="":chosen_uid=str(gw1[0])
				var cu:Dictionary=units_map[chosen_uid]
				cu["contract_host"]=true
				if not g_info.is_empty():
					_apply_graft_to_unit(cu,g_info,c_fv)
				else:
					cu["faction_variant"]=c_fv
					cu.limbs[0]["drop_part"]=c_part
					cu.limbs[0]["faction_variant"]=c_fv
					cu.limbs[0]["grafted"]=true
				host_uid=chosen_uid
			if hunt_uid=="":hunt_uid=host_uid
			if "G" not in hunt_rooms:hunt_rooms.append("G")
	# 2. 器官追猎（优先级高于普通登记 r.goal；同时覆盖 HUNT_TABLE 常规件与变体件）
	var hunt_part=int(lab.data.get("hunt",-1))
	var ptbl=Fight.part_table_for(z)
	var vtbl=Fight.variant_part_table_for(z)
	if hunt_part>=0:
		var match_sp:Array=[]
		for sp_i in range(4):
			if int(ptbl[sp_i])==hunt_part or int(vtbl[sp_i])==hunt_part:match_sp.append(sp_i)
		var boss_has=(int(ptbl[4])==hunt_part or int(ptbl[5])==hunt_part)
		if not match_sp.is_empty():
			var sp_t=int(match_sp[0])
			if sp_t==3:
				hunt_uid=_ensure_species_in_room(fm,units_map,"G",3,z,depth,"wild",hunt_part)
				if "G" not in hunt_rooms:hunt_rooms.append("G")
				hunt_branch="BC"
			else:
				var in_b=false
				var in_c=false
				for uid in fm["B"][0]:
					if int(units_map[uid].limbs[0].get("drop_part",-1))==hunt_part:
						in_b=true
						if hunt_uid=="":hunt_uid=uid
				for uid in fm["C"][0]:
					if int(units_map[uid].limbs[0].get("drop_part",-1))==hunt_part:
						in_c=true
						if hunt_uid=="":hunt_uid=uid
				if not in_b and not in_c:
					var put_rm="B" if _row_of(sp_t)==0 else "C"
					var ensured_uid=_ensure_species_in_room(fm,units_map,put_rm,sp_t,z,depth,"wild",hunt_part)
					if hunt_uid=="":hunt_uid=ensured_uid
					if put_rm=="B":in_b=true
					else:in_c=true
				if in_b:
					hunt_rooms.append("B")
					_ensure_species_in_room(fm,units_map,"F_B",sp_t,z,depth,"wild",hunt_part)
					hunt_rooms.append("F_B")
				if in_c:
					hunt_rooms.append("C")
					_ensure_species_in_room(fm,units_map,"F_C",sp_t,z,depth,"wild",hunt_part)
					hunt_rooms.append("F_C")
				hunt_branch=("BC" if (in_b and in_c) else ("B" if in_b else "C"))
		elif boss_has:
			if "H" not in hunt_rooms:hunt_rooms.append("H")
			hunt_branch="BC"
			if not (fm["H"][0] as Array).is_empty() and hunt_uid=="":
				hunt_uid=str(fm["H"][0][0])
	# 3. 普通登记目标 r.goal（与器官追猎冲突时让位于器官追猎并提示）
	var goal_sp=int(r.get("goal",-1))
	if goal_sp in [1,2,3]:
		var goal_part=int(ptbl[clampi(goal_sp,0,ptbl.size()-1)])
		if hunt_part>=0 and goal_part!=hunt_part:
			hunt_warning="已优先保障器官追猎 · 登记目标未强制保障"
		elif hunt_part<0:
			if goal_sp==3:
				hunt_uid=_ensure_species_in_room(fm,units_map,"G",3,z,depth)
				if "G" not in hunt_rooms:hunt_rooms.append("G")
				hunt_branch="BC"
			else:
				var gb=false
				var gc=false
				for uid in fm["B"][0]:
					if int(units_map[uid].species)==goal_sp:
						gb=true
						if hunt_uid=="":hunt_uid=uid
				for uid in fm["C"][0]:
					if int(units_map[uid].species)==goal_sp:
						gc=true
						if hunt_uid=="":hunt_uid=uid
				if not gb and not gc:
					var g_rm="B" if _row_of(goal_sp)==0 else "C"
					hunt_uid=_ensure_species_in_room(fm,units_map,g_rm,goal_sp,z,depth)
					if g_rm=="B":gb=true
					else:gc=true
				if gb:
					if "B" not in hunt_rooms:hunt_rooms.append("B")
					_ensure_species_in_room(fm,units_map,"F_B",goal_sp,z,depth)
					if "F_B" not in hunt_rooms:hunt_rooms.append("F_B")
				if gc:
					if "C" not in hunt_rooms:hunt_rooms.append("C")
					_ensure_species_in_room(fm,units_map,"F_C",goal_sp,z,depth)
					if "F_C" not in hunt_rooms:hunt_rooms.append("F_C")
				hunt_branch=("BC" if (gb and gc) else ("B" if gb else "C"))
	r["encounter_version"]=Fight.ENCOUNTER_VERSION
	r["segment_key"]=sk
	r["tutorial_segment"]=tut
	r["formations"]=fm
	r["encounter_units"]=units_map
	r["hunt_branch"]=hunt_branch
	r["hunt_uid"]=hunt_uid
	r["hunt_rooms"]=hunt_rooms
	r["hunt_warning"]=hunt_warning
	var bv_pick:Dictionary=_pick_segment_boss(z,depth)
	r["boss_variant"]=str(bv_pick.variant)
	r["boss_blind"]=bool(bv_pick.blind)
	r["boss_pool_kind"]=str(bv_pick.get("pool_kind","fixed"))
	r["boss_revealed"]=not bool(bv_pick.blind)
	r["boss_was_public"]=not bool(bv_pick.blind)

func room_preview(rm_key:String)->Dictionary:
	ensure_segment_frozen()
	var fm:Dictionary=r.get("formations",{})
	var units_map:Dictionary=r.get("encounter_units",{})
	var waves:Array=fm.get(rm_key,[])
	var enemies:Array=[]
	var grafts:Array=[]
	var risks:Array=[]
	var sp_names=species_names()
	var seen_risk={}
	for w in waves:
		for uid in w:
			if not units_map.has(uid):continue
			var u:Dictionary=units_map[uid]
			var sp=int(u.get("species",0))
			var sn=room_name("H") if rm_key=="H" else str(sp_names[clampi(sp,0,sp_names.size()-1)])
			enemies.append(sn)
			for l in u.get("limbs",[]):
				if bool(l.get("grafted",false)):
					var fv_s=str(FACTION_SHORT.get(str(l.get("faction_variant","")),""))
					grafts.append(fv_s+str(l.get("limb_part","")))
			for tid in u.get("traits",{}).keys():
				if not seen_risk.has(tid) and Fight.ENEMY_TRAITS.has(tid):
					seen_risk[tid]=true
					risks.append(str(Fight.ENEMY_TRAITS[tid][0]))
	var hunt_rooms:Array=r.get("hunt_rooms",[])
	var has_hunt=rm_key in hunt_rooms
	var misses_hunt=false
	if rm_key=="B" and ("C" in hunt_rooms) and not has_hunt:misses_hunt=true
	elif rm_key=="C" and ("B" in hunt_rooms) and not has_hunt:misses_hunt=true
	elif rm_key=="F_B" and ("F_C" in hunt_rooms) and not has_hunt:misses_hunt=true
	elif rm_key=="F_C" and ("F_B" in hunt_rooms) and not has_hunt:misses_hunt=true
	var summary=" · ".join(enemies.slice(0,4))
	if waves.size()>1:summary="%d波 %s"%[waves.size(),summary]
	if not grafts.is_empty():summary+="  [嫁接]"
	return {
		"enemies":enemies,
		"grafts":grafts,
		"risks":risks,
		"waves":waves.size(),
		"has_hunt":has_hunt,
		"misses_hunt":misses_hunt,
		"summary":summary,
	}

func at_half_health(hp_val:int)->bool:
	return hp_val*2>=_player_max_hp()

func can_reserve_chain()->bool:
	var z:=zone_id()
	if int(r.depth)!=1 or z=="endless":return false
	return bool(lab.data.get("deep_clear" if z=="reef" else z+"_deep_clear",false)) or lab.max_pressure_for(z)>=3

func chain_stop_reason(authorization:int)->String:
	if authorization<=0:return "未预约再潜"
	if not can_reserve_chain():return "请先通关本章加压"
	if str(r.get("stop",""))!="":return str(r.stop)
	if bool(r.get("hunt_complete",false)):return "本段追猎已达成"
	if not lab.awaiting_culture().is_empty():return "胚胎待揭晓"
	if lab.growth_active():
		if authorization<2:return "请确认活性槽风险"
		var growing:Dictionary=lab.organ(int(lab.data.growth.uid))
		if growing.is_empty() or "jealous" in lab.species_instincts(int(growing.part)):return "请确认活性槽风险"
	if not at_half_health(int(r.hp)):return "生命不足 50%"
	return ""

func recommended_branch(page_key:String, route_mode:int, hp_val:int, has_tentacle:bool)->String:
	ensure_segment_frozen()
	if page_key=="fork":
		if route_mode==2 and not bool(r.get("hunt_complete",false)):
			var hb=str(r.get("hunt_branch",""))
			if hb=="B":return "B"
			if hb=="C":return "C"
			if int(r.get("goal",-1))==2:return "C"
			if int(r.get("goal",-1))==1:return "B"
		return "C" if has_tentacle else "B"
	if page_key=="rest":
		var f_key="F_B" if str(r.get("path",""))=="B" else "F_C"
		var fp=room_preview(f_key)
		if route_mode==2 and not bool(r.get("hunt_complete",false)) and bool(fp.get("has_hunt",false)) and at_half_health(hp_val):
			return "F"
		return "E"
	if page_key=="bell":return "deeper"
	return page_key

func _complete_rate(species:int, broken:bool, is_variant:bool=false)->int:
	var elite=species==3
	var rate:int
	if loot_rules=="legacy":
		rate=(85 if broken else 55) if elite else (42 if broken else 18)
	elif loot_rules=="doc14":
		rate=(100 if broken else 50) if elite else (50 if broken else 15)
	elif elite:
		rate=80 if broken else 50
	elif is_variant:
		rate=55 if broken else 30
	else:
		rate=35 if broken else 20
	if "mut_pact_greed" in r.get("mutations",[]):
		rate=mini(100,roundi(float(rate)*1.25))
	return rate

func mutation_cap()->int:
	return Fight.mutation_limit(zone_id())

func body_mutation_tags()->Dictionary:
	var parts:Array=lab.circuit_parts()
	var fx:Dictionary=lab.combat_effects()
	var seeds:Dictionary=lab.data.get("gene_seeds",{})
	var h:String=str(lab.data.get("heart","heart_embryo"))
	var has_burn:bool=(0 in parts or 4 in parts or 7 in parts or 8 in parts)
	var has_bleed:bool=(1 in parts or 3 in parts or 5 in parts or (fx.has(0) and str(fx[0].get("branch",""))=="return_rend"))
	var has_blight:bool=(9 in parts or str(seeds.get("dermal",""))=="seed_pustule_sac" or h=="heart_rot")
	var has_stasis:bool=(h=="heart_abyss")
	var has_ward:bool=(2 in parts or h in ["heart_ichor","heart_frenzy"] or str(seeds.get("dermal",""))=="seed_sacred_porcelain")
	var has_sync:bool=((parts.size()>=6 and ((parts[0]==0 and parts[5]==8) or (parts[0]==1 and parts[5]==9))) or h=="heart_mimic" or str(seeds.get("gland",""))=="seed_furnace_gland" or (fx.has(0) and str(fx[0].get("faction_variant",""))=="brass_order"))
	for p in parts:
		var pid:=int(p)
		if pid<0 or not lab.Registry.has_id(pid):continue
		var ptags:Array=lab.Registry.tags_of(pid)
		if "burn" in ptags or "detonate_burn" in ptags or "consume_burn" in ptags:has_burn=true
		if "bleed" in ptags or "reap" in ptags or "consume_bleed" in ptags:has_bleed=true
		if "blight" in ptags:has_blight=true
		if "stasis" in ptags or "arc" in ptags:has_stasis=true
		if "ward" in ptags or "ward_synergy" in ptags or "ichor" in ptags:has_ward=true
		if pid>=10 and ("cdr" in ptags or "cdr_main" in ptags or "cdr_overflow" in ptags or "reset_off" in ptags or "overclock" in ptags or "followup" in ptags or "broadcast" in ptags):
			has_sync=true
	for k in fx:
		var fv=str(fx[k].get("faction_variant",""))
		var rp=str(fx[k].get("relic_power",""))
		if fv=="brass_order":has_burn=true
		elif fv in ["brood_hive","heretic_lab"]:has_bleed=true
		elif fv=="rot_garden":has_blight=true
		elif fv=="deep_abyss":has_stasis=true
		elif fv=="bone_court":has_ward=true
		if rp=="relic_neural_steal":has_stasis=true
		elif rp=="relic_ichor_leech":has_ward=true
	return {"burn":has_burn,"bleed":has_bleed,"blight":has_blight,"stasis":has_stasis,"ward":has_ward,"sync":has_sync}

func _clear_pending_mutation():
	r["pending_mutation_offer"]=[]
	r["mutation_node"]=""
	r["resume_phase"]=""
	r["pending_continue"]=""

func offer_mutations(node_id:String, resume_to:String, continue_dest:String="", commit:bool=true)->bool:
	if is_tutorial_segment():return false
	if not r.has("claimed_nodes"):r["claimed_nodes"]=[]
	if node_id in r.claimed_nodes:return false
	if not r.has("mutations"):r["mutations"]=[]
	if str(r.get("mutation_node",""))==node_id and r.get("phase","")=="mutate":
		return true
	var tx:=_begin_run_tx() if commit else {}
	var held:Array=r.get("mutations",[])
	var tags=body_mutation_tags()
	var cats:Array=[]
	var tacs:Array=[]
	var pacts:Array=[]
	for d in Fight.MUTATION_POOL:
		var mid=str(d.id)
		if mid in held:continue
		var st=str(d.slot_type)
		if st=="catalyst":
			var tg=str(d.tag)
			if bool(tags.get(tg,false)):cats.append(mid)
		elif st=="tactic":
			tacs.append(mid)
		elif st=="pact":
			pacts.append(mid)
	cats.sort(); tacs.sort(); pacts.sort()
	var rng=RandomNumberGenerator.new()
	rng.seed=Fight.derive_seed(Fight.ENCOUNTER_VERSION,int(r.seed),zone_id(),int(r.depth),str(r.room),str(r.path),1,node_id,"mutate")
	var offer:Array=[]
	# 左位：引擎催化（仅从当前身体有真实触发源且未持有的卡抽取）
	if not cats.is_empty():
		var c_pick=str(cats[rng.randi_range(0,cats.size()-1)])
		offer.append(c_pick)
		cats.erase(c_pick)
	# 中位：战术破局（低血 <55% 时提高应急蜕皮权重）
	if not tacs.is_empty():
		var t_pick=""
		if int(r.hp)<55 and "mut_molt_reflex" in tacs and rng.randi_range(1,100)<=65:
			t_pick="mut_molt_reflex"
		else:
			t_pick=str(tacs[rng.randi_range(0,tacs.size()-1)])
		offer.append(t_pick)
		tacs.erase(t_pick)
	# 左/中缺位按 §4.3 用剩余通用战术卡或合法催化卡补齐（风险卡只放右位）
	while offer.size()<2 and not tacs.is_empty():
		var extra_t=str(tacs[rng.randi_range(0,tacs.size()-1)])
		offer.append(extra_t)
		tacs.erase(extra_t)
	while offer.size()<2 and not cats.is_empty():
		var extra_c=str(cats[rng.randi_range(0,cats.size()-1)])
		offer.append(extra_c)
		cats.erase(extra_c)
	# 右位：高风险契约卡
	if not pacts.is_empty():
		var p_pick=str(pacts[rng.randi_range(0,pacts.size()-1)])
		offer.append(p_pick)
		pacts.erase(p_pick)
	r["pending_mutation_offer"]=offer
	r["mutation_node"]=node_id
	r["resume_phase"]=resume_to
	r["pending_continue"]=continue_dest
	r.phase="mutate"
	if commit:
		return _commit_run_tx(tx)
	return true

func _apply_mutation_exit(commit:bool=true)->bool:
	var cont=str(r.get("pending_continue",""))
	var next_p=str(r.get("resume_phase","H"))
	_clear_pending_mutation()
	if cont=="deeper":
		r.phase="bell"
		return deeper(commit)
	elif cont=="cross_bell":
		r.phase="bell"
		return cross_to_bell(commit)
	elif cont=="cross_furnace":
		r.phase="bell"
		return cross_to_furnace(commit)
	elif cont=="cross_spire":
		r.phase="bell"
		return cross_to_spire(commit)
	elif cont=="cross_chamber":
		r.phase="bell"
		return cross_to_chamber(commit)
	elif cont=="cross_endless":
		r.phase="bell"
		return cross_to_endless(commit)
	else:
		r.phase=next_p if next_p!="" else "H"
		return checkpoint() if commit else true

func claim_mutation(mut_id:String, replace_idx:int=-1)->bool:
	var nid=str(r.get("mutation_node",""))
	if nid=="" or nid in r.get("claimed_nodes",[]):return false
	var offer:Array=r.get("pending_mutation_offer",[])
	if mut_id not in offer:return false
	var held:Array=r.get("mutations",[])
	if held.size()>=mutation_cap():
		if replace_idx<0 or replace_idx>=held.size():return false
	var tx:=_begin_run_tx()
	held=r.get("mutations",[])
	if held.size()>=mutation_cap():
		held[replace_idx]=mut_id
	else:
		if mut_id not in held:
			held.append(mut_id)
	r["mutations"]=held
	if mut_id=="mut_pact_bloodclock":
		var hp_loss:int=maxi(0,roundi(float(r.hp)*0.15))
		r.hp=maxi(1,int(r.hp)-hp_loss)
	var cn:Array=r.get("claimed_nodes",[])
	cn.append(nid)
	r["claimed_nodes"]=cn
	var mdef=Fight.mutation_def(mut_id)
	r.log.push_front("代谢畸变 · "+str(mdef.get("name",mut_id)))
	if not _apply_mutation_exit(false):
		_rollback_run_tx(tx)
		return false
	return _commit_run_tx(tx)

func claim_mutation_fallback()->bool:
	var nid=str(r.get("mutation_node",""))
	if nid=="" or nid in r.get("claimed_nodes",[]):return false
	var tx:=_begin_run_tx()
	var mhp:=_player_max_hp()
	var heal_amt=roundi(float(mhp)*0.18)
	r.hp=mini(mhp,int(r.hp)+heal_amt)
	r.ward=minf(150.0,float(r.ward)+20.0)
	var cn:Array=r.get("claimed_nodes",[])
	cn.append(nid)
	r["claimed_nodes"]=cn
	r.log.push_front("代谢稳态 · 回复 +18%% 生命（+%d） / +20 护膜"%heal_amt)
	if not _apply_mutation_exit(false):
		_rollback_run_tx(tx)
		return false
	return _commit_run_tx(tx)

func request_continue(dest:String)->bool:
	if r.phase!="bell":return false
	if zone_id()!="endless" and dest in ["deeper","cross_bell","cross_furnace","cross_spire","cross_chamber"] and not is_tutorial_segment():
		var nid="%s/%s/%d/bell/%s"%[str(r.seed),zone_id(),int(r.depth),dest]
		if nid not in r.get("claimed_nodes",[]):
			return offer_mutations(nid,"A",dest,true)
	match dest:
		"deeper":return deeper()
		"cross_bell":return cross_to_bell()
		"cross_furnace":return cross_to_furnace()
		"cross_spire":return cross_to_spire()
		"cross_chamber":return cross_to_chamber()
		"cross_endless":return cross_to_endless()
	return false

func _candidate_priority(c:Dictionary)->int:
	var broken=bool(c.get("broken",false))
	if broken and bool(c.get("is_hunt",false)):return 0
	if broken and bool(c.get("grafted",false)):return 1
	if broken:return 2
	return 3

func _sort_candidates(arr:Array):
	arr.sort_custom(func(a:Dictionary, b:Dictionary)->bool:
		var pa=_candidate_priority(a)
		var pb=_candidate_priority(b)
		if pa!=pb:return pa<pb
		var wa=int(a.get("wave",1))
		var wb=int(b.get("wave",1))
		if wa!=wb:return wa<wb
		var sa=int(a.get("seat",0))
		var sb=int(b.get("seat",0))
		if sa!=sb:return sa<sb
		return str(a.get("origin_uid",""))<str(b.get("origin_uid",""))
	)

func _source_label(species:int, fv:String)->String:
	var sp_names=species_names(true)
	var sp_name=sp_names[clampi(species,0,sp_names.size()-1)]
	var fshort=str(FACTION_SHORT.get(fv,""))
	if fshort=="":return sp_name
	return fshort+sp_name

func _push_reward_log(source:String, part_name:String, fv:String, reason:String, outcome:String, meta:Dictionary={}):
	var line="%s · %s · %s · %s"%[source,part_name,reason,outcome]
	if fv!="" and fv!="wild":
		var fshort=str(FACTION_SHORT.get(fv,""))
		if fshort!="" and not source.begins_with(fshort):
			line="%s%s · %s · %s · %s"%[fshort,source,part_name,reason,outcome]
	r.log.push_front(line)
	if not r.has("reward_log"):r["reward_log"]=[]
	var entry={
		"source":source,
		"part_name":part_name,
		"faction":fv,
		"reason":reason,
		"outcome":outcome,
		"line":line,
	}
	for k in meta:entry[k]=meta[k]
	paired_reward_id="%s/%d/%d/%s/%d"%[zone_id(),int(r.seed),int(r.depth),str(r.room),r.reward_log.size()]
	entry["reward_id"]=paired_reward_id
	r.reward_log.push_front(entry)

func _record_battle_loot(item:Dictionary):
	if not r.has("last_battle_loot"):r["last_battle_loot"]=[]
	if not r.has("haul_loot"):r["haul_loot"]=[]
	var part:int=int(item.get("part",-1))
	if item.get("is_new",false) and str(r.get("stop",""))=="" and part>=0:
		r.stop="首次获得 · "+lab.part_name(part)
	if part>=0 and part==int(lab.data.hunt) and str(item.get("kind","organ")) in ["organ","contract","research"]:
		r["hunt_complete"]=true
	var slot:int=lab.part_slot(part) if part>=0 else -1
	var title:String=str(item.get("title",""))
	var full_name:String=str(item.get("full_name",""))
	if part>=0:
		if title=="":title=lab.Registry.short_of(part)
		if full_name=="":full_name=lab.part_name(part)
	var entry:Dictionary={
		"kind":str(item.get("kind","organ")),
		"part":part,
		"slot":slot,
		"rarity":str(item.get("rarity","white")),
		"faction":str(item.get("faction","wild")),
		"relic":str(item.get("relic","")),
		"relic_tier":int(item.get("relic_tier",0)),
		"amount":int(item.get("amount",1)),
		"is_new":bool(item.get("is_new",false)),
		"broken":bool(item.get("broken",false)),
		"reason":str(item.get("reason","")),
		"source":str(item.get("source","")),
		"title":title,
		"full_name":full_name if full_name!="" else title,
		"outcome":str(item.get("outcome","")),
		"origin_uid":str(item.get("origin_uid","")),
		"catalyst_id":str(item.get("catalyst_id","")),
		"room":str(r.get("room","")),
		"won":true,
	}
	if entry.kind=="weapon":
		entry["weapon_id"]=item.weapon_id
		entry["scrap"]=item.scrap
	if paired_reward_id!="":
		entry["reward_id"]=paired_reward_id
		paired_reward_id=""
	if zone_id()=="spire" and r.room!="X" and entry.kind=="organ" and entry.relic!="" and not lab.skeleton_unlocked("hover"):
		lab.data.unlocked_skeletons.append("hover")
		r.stop="首次夺取菌塔遗物 · 已开放悬浮体架"
		r.log.push_front(r.stop)
	r["last_battle_loot"].append(entry)
	r["haul_loot"].push_front(entry.duplicate(true))

func _register_gene_and_research(species:int, broken:bool, complete:bool):
	var z=loot_zone()
	var key=str(species) if z=="reef" else ("%s_%d"%[z,species])
	var boss=species>=4
	var elite=species==3
	if broken and int(lab.data.hunt)<0 and int(r.get("goal",-1))==species:
		r["hunt_complete"]=true
	if broken and not lab.data.genes.has(key):
		lab.data.genes[key]=true
		r.stop="新登记 · "+limb_names(true)[clampi(species,0,limb_names(true).size()-1)]
		r.log.push_front(r.stop)
	if complete:
		lab.data.research[key]=int(lab.data.research.get(key,0))+(5 if boss else (3 if elite else 1))

func _roll_organ_meta(rng:RandomNumberGenerator, z:String, part:int, elite:bool, boss:bool, preset_fv:String)->Dictionary:
	var rarity=lab.roll_rarity(rng.randi_range(1,50000),int(lab.data.boss_wins)+(9 if z in ["chamber","endless"] else (6 if z=="spire" else (4 if z=="furnace" else (2 if z=="bell" else 0)))))
	var fv=preset_fv if (preset_fv!="" and preset_fv!="wild") else "wild"
	var vr=rng.randi_range(1,100)
	if fv=="wild":
		if z in ["chamber","endless"]:
			var fkeys=["bone_court","heretic_lab","rot_garden","deep_abyss","brass_order","brood_hive"]
			fv=fkeys[rng.randi_range(0,fkeys.size()-1)]
		elif z=="spire":
			if vr<=34:fv="bone_court"
			elif vr<=68:fv="rot_garden"
			elif vr<=92:fv="deep_abyss"
		elif part==1:
			if z=="furnace" and vr<=60:fv="heretic_lab"
			elif z=="bell" and vr<=55:fv="brass_order"
			elif vr<=28:fv="brood_hive"
			elif vr<=48:fv="brass_order"
	var rp=""
	var rt=0
	if z in ["furnace","spire","chamber","endless"] and (elite or boss):
		var rkeys=lab.RELIC_POWERS.keys()
		rp=rkeys[rng.randi_range(0,rkeys.size()-1)]
		rt=mini(3,(3 if z=="endless" and int(r.depth)>=3 else (2 if z in ["spire","chamber","endless"] else 1))+(1 if int(r.depth)>=2 and z!="endless" else 0))
	return {"rarity":rarity,"faction":fv,"relic":rp,"relic_tier":rt}

func _settle_candidate(cand:Dictionary, is_extra_sample:bool=false, contract_replace:bool=false):
	var z=loot_zone()
	var species=int(cand.get("species",0))
	var host_sp=int(cand.get("host_species",species))
	var part=int(cand.get("drop_part",part_table()[clampi(species,0,part_table().size()-1)]))
	var broken=bool(cand.get("broken",false))
	var killed=bool(cand.get("killed",false))
	var elite=(not bool(cand.get("is_boss",false))) and host_sp==3
	var boss=bool(cand.get("is_boss",false)) or species>=4
	var origin_uid=str(cand.get("origin_uid",""))
	var origin_socket=str(cand.get("origin_socket",""))
	var wave_num=int(cand.get("wave",1))
	var preset_fv=str(cand.get("faction_variant","wild"))
	var is_variant=(not elite and not boss) and (bool(cand.get("grafted",false)) or (preset_fv!="" and preset_fv!="wild"))
	var reason="精准破拆" if broken else "直接击杀"
	var lnames=limb_names(true)
	var part_label=lnames[clampi(species,0,lnames.size()-1)]
	var meta={"uid":origin_uid,"socket_id":origin_socket,"part":part,"species":species,"wave":wave_num,"broken":broken,"killed":killed,"extra_sample":is_extra_sample,"contract":contract_replace}
	if contract_replace:
		_register_gene_and_research(species,broken,killed)
		_fulfill_contract(meta)
		return
	var rng=RandomNumberGenerator.new()
	rng.seed=Fight.derive_seed(Fight.ENCOUNTER_VERSION,int(r.seed),z,int(r.depth),str(r.room),str(r.path),wave_num,origin_uid,"loot",origin_socket)
	if is_extra_sample:
		_register_gene_and_research(species,broken,false)
		if broken:lab.register_organ_gene(part)
		lab.data.samples[str(part)]=lab.samples_of(part)+1
		var ex_src:String=_source_label(host_sp,preset_fv)
		_push_reward_log(ex_src,part_label,preset_fv,reason,"额外样本 +1",meta)
		_record_battle_loot({"kind":"sample","part":part,"rarity":"sample","faction":preset_fv,"amount":1,"broken":broken,"reason":reason,"source":ex_src,"outcome":"额外样本 +1","origin_uid":origin_uid})
		return
	_register_gene_and_research(species,broken,killed)
	var boss_defeat_sample=(boss and not killed and broken and loot_rules in ["doc14","doc15"])
	var give_complete=false
	if boss and not boss_defeat_sample:
		give_complete=true
	elif not boss_defeat_sample:
		give_complete=rng.randi_range(1,100)<=_complete_rate(species,broken,is_variant)
	if broken or give_complete:
		lab.register_organ_gene(part)
	if give_complete:
		var om=_roll_organ_meta(rng,z,part,elite,boss,preset_fv)
		var first=true
		for o in lab.data.organs:
			if int(o.part)==part:first=false
		lab.add_organ(part,om.rarity,lab.roll_trait(rng.randi_range(1,50000)) if (boss or z in ["spire","chamber","endless"]) else "","boss" if boss else "drop",om.faction,om.relic,om.relic_tier)
		var outcome="完整件（首领保底）" if boss else "完整件"
		if om.relic!="":outcome+=" · "+str(lab.RELIC_POWERS[om.relic][0])+"%d"%int(om.relic_tier)
		meta["kind"]="organ"
		meta["faction"]=om.faction
		meta["rarity"]=om.rarity
		meta["amount"]=1
		var org_src:String=_source_label(host_sp,om.faction)
		_push_reward_log(org_src,part_label,om.faction,reason,outcome,meta)
		_record_battle_loot({"kind":"organ","part":part,"rarity":om.rarity,"faction":om.faction,"relic":om.relic,"relic_tier":om.relic_tier,"amount":1,"is_new":first,"broken":broken,"reason":reason,"source":org_src,"outcome":outcome,"origin_uid":origin_uid})
		if first:r.stop="首次获得 · "+lab.part_name(part)
	else:
		var n=rng.randi_range(4,6) if (elite or boss_defeat_sample) else rng.randi_range(1,2)
		if "mut_pact_greed" in r.get("mutations",[]):n+=1
		lab.data.samples[str(part)]=lab.samples_of(part)+n
		meta["kind"]="sample"
		meta["amount"]=n
		var outcome=("样本 +%d（首领战败）"%n) if boss_defeat_sample else ("样本 +%d"%n)
		var smp_src:String=_source_label(host_sp,preset_fv)
		_push_reward_log(smp_src,part_label,preset_fv,reason,outcome,meta)
		_record_battle_loot({"kind":"sample","part":part,"rarity":"sample","faction":preset_fv,"amount":n,"broken":broken,"reason":reason,"source":smp_src,"outcome":outcome,"origin_uid":origin_uid})

func reward(species,broken,complete=true):
	var part=part_table()[clampi(species,0,part_table().size()-1)]
	_settle_candidate({
		"origin_uid":"legacy/%d/%s/%d"%[int(r.seed),str(r.room),species],
		"origin_socket":Fight.socket_for(loot_zone(),species),
		"species":species,
		"host_species":species,
		"drop_part":part,
		"faction_variant":"wild",
		"wave":1,
		"seat":species,
		"broken":broken,
		"killed":complete,
		"is_boss":species>=4,
		"grafted":false,
		"is_hunt":int(lab.data.hunt)==part,
	})

func _collect_candidates(f, boss_only:bool)->Array:
	var out=[]
	var seen_breaks={}
	var hunt_part=int(lab.data.hunt)
	var records:Array=f.all_wave_records() if f.has_method("all_wave_records") else []
	for rec in records:
		if bool(rec.get("summon",false)):continue
		if not bool(rec.get("reward_eligible",true)):continue
		if bool(rec.get("swallowed",false)):continue
		var is_boss_rec=bool(rec.get("is_boss",false))
		if boss_only and not is_boss_rec:continue
		if not boss_only and is_boss_rec:continue
		var killed=bool(rec.get("killed",false))
		var limbs:Array=rec.get("limbs",[])
		for l in limbs:
			if bool(l.get("is_summon",false)):continue
			if not bool(l.get("reward_eligible",true)):continue
			var broken=bool(l.get("broken",false))
			if not killed and not broken:continue
			var o_uid=str(l.get("origin_uid",rec.get("uid","")))
			var o_sock=str(l.get("origin_socket",l.get("socket_id","")))
			var bkey="%s|%s"%[o_uid,o_sock]
			if broken:
				if seen_breaks.has(bkey):continue
				seen_breaks[bkey]=true
			var sp=int(l.get("species",rec.get("species",0)))
			var dp=int(l.get("drop_part",part_table()[clampi(sp,0,part_table().size()-1)]))
			out.append({
				"origin_uid":o_uid,
				"origin_socket":o_sock,
				"socket_id":str(l.get("socket_id",o_sock)),
				"species":sp,
				"host_species":int(rec.get("species",sp)),
				"drop_part":dp,
				"faction_variant":str(l.get("faction_variant",rec.get("faction_variant","wild"))),
				"wave":int(l.get("wave",rec.get("wave",1))),
				"seat":int(l.get("seat",rec.get("seat",0))),
				"broken":broken,
				"killed":killed,
				"is_boss":is_boss_rec or bool(l.get("is_boss",false)),
				"grafted":bool(l.get("grafted",false)),
				"is_hunt":(hunt_part>=0 and dp==hunt_part),
			})
	return out

func _settle_culture(f,win:bool):
	# 战斗端只预测波间破壳。培养、入库和跨房余炮随房间结算一起提交。
	r["hatch_pending"]=false
	var tags:Array=f.culture_waves.duplicate(true)
	if win or r.room=="H":tags.append(f.umb_tags)
	var pact:bool="mut_pact_incubate" in r.get("mutations",[])
	var carrier_id:=str(r.get("carrier",{}).get("id","")) if int(f.ids[4])==28 else ""
	for wi in tags.size():
		var boss:bool=r.room=="H" and wi==tags.size()-1
		var delta:=10+(20 if boss and f.targets[0].hp*2<=f.targets[0].maximum else 0)
		if pact:delta=delta*3/2
		var event:="%s:%d:%d:%s"%[zone_id(),int(r.seed),int(r.depth),str(r.room)]
		if wi>0:event+=":wave%d"%(wi+1)
		var result:Dictionary=lab.advance_culture(event,delta,false,tags[wi],2 if pact else 3,carrier_id,30 if pact else 20,false)
		if result.get("duplicate",false):continue
		r.points+=delta
		if result.get("matured",false):
			r.log.push_front(lab.message)
			if r.stop=="":r.stop="胚胎已成熟"
		if result.get("hatched",false):
			r["hatch_pending"]=win and not boss and wi==tags.size()-1
			r.log.push_front("育婴背囊 · 破壳，下一波全排重击" if r.hatch_pending else "育婴背囊 · 已破壳")

# 每个胜利房最多一把，用独立种子，器官抽取与武器抽取互不消耗随机数。
func _roll_weapon()->Dictionary:
	var room:=str(r.room)
	var depth:=clampi(int(r.depth),1,4)
	var rng:=RandomNumberGenerator.new()
	rng.seed=Fight.derive_seed(Fight.ENCOUNTER_VERSION,int(r.seed),zone_id(),int(r.depth),room,str(r.path),1,"","weapon")
	var chance:=int({"A":10,"B":10,"C":10,"D":10,"F":50,"G":100,"H":100,"X":100}.get(room,0))
	if rng.randi_range(1,100)>chance:return {}
	var preferred:=[]
	for slot in [0,1,4]:
		var equipped:String=lab.weapon_at(slot)
		if equipped!="" and equipped not in preferred:preferred.append(equipped)
	var pool:=ArmWeapons.LIST.keys()
	if not preferred.is_empty() and rng.randi_range(0,1)==1:pool=preferred
	var id:=str(pool[rng.randi_range(0,pool.size()-1)])
	var premium:=room in ["H","X"]
	var roll:=rng.randi_range(1,100)
	var quality:="white"
	if premium:
		var crimson:=8 if depth>=4 else 0
		var gold:=6+(depth-1)*6
		var purple:=16+(depth-1)*5
		if roll<=crimson:quality="crimson"
		elif roll<=crimson+gold:quality="gold"
		elif roll<=crimson+gold+purple:quality="purple"
		else:quality="blue"
	else:
		var gold:=3 if depth>=3 else 0
		var purple:=4+(depth-1)*4
		var blue:=18+(depth-1)*3
		var green:=26
		if roll<=gold:quality="gold"
		elif roll<=gold+purple:quality="purple"
		elif roll<=gold+purple+blue:quality="blue"
		elif roll<=gold+purple+blue+green:quality="green"
		else:quality="white"
	return {"id":id,"quality":quality}

func _settle_weapon():
	var drop:=_roll_weapon()
	if drop.is_empty():return
	var gained:Dictionary=lab.receive_weapon(drop.id,drop.quality)
	var title:=str(ArmWeapons.LIST[drop.id][1])
	var result:="升品 · 旧件" if gained.improved else "回收"
	var outcome:="%s锻材 +%d"%[result,gained.scrap]
	var source:=room_name(r.room)
	r.log.push_front("%s · %s%s · %s"%[source,lab.RARITY_NAME[drop.quality],title,outcome])
	_record_battle_loot({"kind":"weapon","weapon_id":drop.id,"rarity":drop.quality,"is_new":gained.improved,
		"scrap":gained.scrap,"title":title,"source":source,"reason":"武器掉落","outcome":outcome})

func settle(f,retreat:bool=false)->bool:
	if r.phase!="fight" or r.room!=f.room:return false
	var rkey="%s/%d/%d/%s#%d"%[zone_id(),int(r.seed),int(r.depth),str(r.room),int(r.get("attempt",0))]
	if not r.has("settled_rooms"):r["settled_rooms"]=[]
	if rkey in r.settled_rooms:return true
	var tx:=_begin_run_tx()
	r.settled_rooms.append(rkey)
	if f is Fight and f.review!=null:
		var report=f.review.snapshot(f,room_name(r.room),retreat)
		r["last_review"]=report
		lab.data["last_review"]=report
	r["last_battle_loot"]=[]
	var haul_before:int=r.get("haul_loot",[]).size()
	var win=f.hp>0
	r.hp=f.hp
	r.ward=0
	if win:
		if f.has_mutation("mut_field_suture"):
			var s_res:Dictionary=f.apply_field_suture()
			r.hp=f.hp
			if not f.has_mutation("mut_pact_glass") and float(s_res.overflow_ward)>0.0:
				r.ward=minf(150.0,float(r.ward)+float(s_res.overflow_ward))
		if f.has_mutation("mut_poise_execute") and not f.has_mutation("mut_pact_glass"):
			f.sync_ward()
			var carry_w:float=f.ward*0.50
			if carry_w>0.0:
				r.ward=minf(150.0,float(r.ward)+carry_w)
	_settle_culture(f,win)
	r.cool=f.cd.duplicate()
	r.charge=f.pressure
	r.visited+=r.room
	var is_endless:bool=(zone_id()=="endless")
	var contract_fulfilled_here=false
	var c_part=int(lab.data.get("hunt_contract",{}).get("part",-1)) if (is_endless and lab.contract_active()) else -1
	if win and zone_id() in ["spire","chamber","endless"] and r.room in ["G","H"]:
		var enz_gain:int=2 if r.room=="H" else 1
		lab.data["mutagen_enzyme"]=int(lab.data.get("mutagen_enzyme",0))+enz_gain
		r.log.push_front("诱变酶 +%d（用于实验室诱变研究）"%enz_gain)
		_record_battle_loot({"kind":"catalyst","catalyst_id":"mutagen_enzyme","rarity":"special","amount":enz_gain,"reason":"诱变酶收获","source":"深层首领/精英","title":"诱变酶","full_name":"诱变酶","outcome":"诱变酶 ×%d"%enz_gain})
	if r.room=="H":
		var z=zone_id()
		if win:
			var fought_v:String=str(f.boss_variant)
			var pool_kind:String=str(r.get("boss_pool_kind",""))
			if pool_kind=="":
				if is_endless:
					pool_kind="fixed" if int(r.depth)%5==0 else "explore"
				elif int(r.depth)<=1:
					pool_kind="fixed"
				elif not bool(r.get("boss_blind",false)) and str(r.get("boss_variant",""))=="":
					pool_kind="hunt"
				else:
					pool_kind="explore"
			if pool_kind=="explore":
				var hist:Dictionary=(lab.data.get("boss_pool_history",{}) as Dictionary).duplicate() if (lab.data.get("boss_pool_history") is Dictionary) else {}
				if is_endless:
					if fought_v in ENDLESS_FULL_BOSSES:
						hist["endless"]=fought_v
						lab.data["boss_pool_history"]=hist
						lab.data["last_boss_variant"]=fought_v
						var raw_b=lab.data.get("endless_boss_bag",[])
						var bag:Array=[]
						if raw_b is Array:
							for item in raw_b:
								var bid:=str(item)
								if bid in ENDLESS_FULL_BOSSES and bid not in bag:
									bag.append(bid)
						if not (fought_v in bag):bag.append(fought_v)
						var cur_pool:Array=ENDLESS_EARLY_BOSSES if int(r.depth)<=2 else ENDLESS_FULL_BOSSES
						var all_seen:=true
						for pid in cur_pool:
							if not (pid in bag):
								all_seen=false
								break
						if all_seen:bag.clear()
						lab.data["endless_boss_bag"]=bag
				elif fought_v=="" or fought_v in ENDLESS_FULL_BOSSES:
					var entry:String=fought_v if fought_v!="" else ("native:"+z)
					hist[z]=entry
					lab.data["boss_pool_history"]=hist
					lab.data["last_boss_variant"]=entry
			if bool(r.get("boss_blind",false)) and pool_kind=="explore":
				lab.data["mutagen_enzyme"]=int(lab.data.get("mutagen_enzyme",0))+1
				r.log.push_front("暗牌首领讨伐奖励 · 诱变酶 +1")
				_record_battle_loot({"kind":"catalyst","catalyst_id":"mutagen_enzyme","rarity":"special","amount":1,"reason":"暗牌首领悬赏","source":boss_real_name(),"title":"诱变酶","full_name":"诱变酶","outcome":"暗牌悬赏 · 诱变酶 ×1"})
		lab.data.boss_fights+=1
		var boss_cands=_collect_candidates(f,true)
		var b_key=str(f.get("boss_native_broken_key")) if f.get("boss_native_broken_key")!=null else ""
		var picked_boss:Dictionary={}
		if not boss_cands.is_empty():
			# doc15 §1.3：首领首拆生效且互斥；已锁定原生拆件时只认该 origin_uid|origin_socket
			if b_key!="":
				for bc in boss_cands:
					var ck="%s|%s"%[str(bc.get("origin_uid","")),str(bc.get("origin_socket",""))]
					if ck==b_key:
						picked_boss=bc
						break
			if picked_boss.is_empty():
				if b_key=="":
					var b_rng=RandomNumberGenerator.new()
					b_rng.seed=Fight.derive_seed(Fight.ENCOUNTER_VERSION,int(r.seed),z,int(r.depth),"H",str(r.path),1,"","boss_loot")
					picked_boss=boss_cands[b_rng.randi_range(0,boss_cands.size()-1)]
				else:
					_sort_candidates(boss_cands)
					picked_boss=boss_cands[0]
			var replace_c=(win and is_endless and lab.contract_active() and int(picked_boss.drop_part)==c_part)
			if replace_c:contract_fulfilled_here=true
			_settle_candidate(picked_boss,false,replace_c)
		elif win or f.torn.size():
			reward(f.side,f.torn.size()>0,win)
		if win:
			lab.data.boss_wins+=1
			var hunt=int(lab.data.hunt)
			var b_ptbl=Fight.part_table_for(z)
			if hunt in [int(b_ptbl[4]),int(b_ptbl[5])] and int(b_ptbl[f.side])!=hunt:
				lab.data.samples[str(hunt)]=lab.samples_of(hunt)+5
				r.log.push_front(lab.part_name(hunt)+"  追猎样本 +5")
				_record_battle_loot({"kind":"sample","part":hunt,"rarity":"sample","amount":5,"reason":"首领追猎","source":"首领追猎","outcome":"追猎样本 +5"})
			elif hunt==int(b_ptbl[f.side]):
				r.stop="首领追猎完成"
			if z=="reef":
				if not bool(lab.data.bell_unlocked):
					lab.data.bell_unlocked=true
					r.stop="已解锁第二层 · 骨钟工坊"
					r.log.push_front(r.stop)
				if int(r.depth)>=2:lab.data.deep_clear=true
			elif z=="bell":
				var first_bell=int(lab.data.bell_wins)==0
				lab.data.bell_wins=int(lab.data.bell_wins)+1
				if not bool(lab.data.get("furnace_unlocked",false)):
					lab.data["furnace_unlocked"]=true
				if first_bell:
					r.stop="骨钟首胜 · 开放 +5、第二培养舱与三层炼血熔炉"
					r.log.push_front(r.stop)
				if int(r.depth)==2:lab.data.bell_deep_clear=true
			elif z=="furnace":
				var first_f=int(lab.data.get("furnace_wins",0))==0
				lab.data["furnace_wins"]=int(lab.data.get("furnace_wins",0))+1
				if not bool(lab.data.get("spire_unlocked",false)):
					lab.data["spire_unlocked"]=true
				if first_f:
					r.stop="熔炉首胜 · 开放 +8、深海慢搏心与四层灵视菌塔"
					r.log.push_front(r.stop)
				if int(r.depth)==2:lab.data["furnace_deep_clear"]=true
			elif z=="spire":
				var first_s=int(lab.data.get("spire_wins",0))==0
				lab.data["spire_wins"]=int(lab.data.get("spire_wins",0))+1
				if not bool(lab.data.get("chamber_unlocked",false)):
					lab.data["chamber_unlocked"]=true
				if first_s:
					r.stop="灵视首胜 · 开放 +10 蜕变、幼神拟态心与五层造物主心室"
					r.log.push_front(r.stop)
				if int(r.depth)==2:lab.data["spire_deep_clear"]=true
			elif z=="chamber":
				var first_c=int(lab.data.get("chamber_wins",0))==0
				lab.data["chamber_wins"]=int(lab.data.get("chamber_wins",0))+1
				if not bool(lab.data.get("endless_unlocked",false)):
					lab.data["endless_unlocked"]=true
				if first_c:
					r.stop="心室首胜 · 开放无尽深渊与追猎契约！"
					r.log.push_front(r.stop)
				if int(r.depth)>=2:lab.data["chamber_deep_clear"]=true
				r["ending_pending"]=true
			else:
				lab.data["endless_wins"]=int(lab.data.get("endless_wins",0))+1
				lab.data["endless_best"]=maxi(int(lab.data.get("endless_best",0)),int(r.depth))
				r.stop="无尽第 %d 层突破 · 最高记录 %d 层"%[int(r.depth),int(lab.data["endless_best"])]
				r.log.push_front(r.stop)
			var gain=16+mini(20,(int(r.depth)-1)*2) if z=="endless" else (16 if z=="chamber" else 12)
			if "mut_pact_greed" in r.get("mutations",[]):gain+=4
			lab.data.nutrition+=gain
			_record_battle_loot({"kind":"nutrition","rarity":"nutrition","amount":gain,"reason":"首领通关","source":"首领通关","title":"营养液","full_name":"营养液","outcome":"营养液 +%d"%gain})
			if z!="endless":
				var cur_d:int=int(r.depth)
				lab.record_pressure_clear(z,cur_d)
				var is_chain:bool=int(r.get("wins",0))>1
				var granted_cats:Dictionary=lab.grant_segment_catalysts(z,cur_d,is_chain)
				for ck in granted_cats:
					var cname:=str(lab.Registry.CATALYSTS.get(str(ck),{}).get("name",ck))
					var cnt_c:int=int(granted_cats[ck])
					r.log.push_front("触媒收获 · %s ×%d"%[cname,cnt_c])
					_record_battle_loot({"kind":"catalyst","catalyst_id":str(ck),"rarity":"special" if str(ck)=="aberrant_fluid" else "blue","amount":cnt_c,"reason":"触媒收获","source":"首领通关","title":cname,"full_name":cname,"outcome":"%s ×%d"%[cname,cnt_c]})
				if cur_d==3:
					lab.add_catalyst("aberrant_fluid",1)
					r.log.push_front("超压保底 · 禁忌畸变液 ×1")
					_record_battle_loot({"kind":"catalyst","catalyst_id":"aberrant_fluid","rarity":"special","amount":1,"reason":"超压保底","source":"超压保底","title":"禁忌畸变液","full_name":"禁忌畸变液","outcome":"禁忌畸变液 ×1"})
				elif cur_d>=4:
					lab.add_catalyst("aberrant_fluid",2)
					r.log.push_front("禁忌深度保底 · 禁忌畸变液 ×2")
					_record_battle_loot({"kind":"catalyst","catalyst_id":"aberrant_fluid","rarity":"special","amount":2,"reason":"禁忌深度保底","source":"禁忌深度保底","title":"禁忌畸变液","full_name":"禁忌畸变液","outcome":"禁忌畸变液 ×2"})
				elif cur_d==2 and (int(r.get("seed",1))%4)==0:
					lab.add_catalyst("aberrant_fluid",1)
					r.log.push_front("加压首领 · 禁忌畸变液 ×1")
					_record_battle_loot({"kind":"catalyst","catalyst_id":"aberrant_fluid","rarity":"special","amount":1,"reason":"加压首领","source":"加压首领","title":"禁忌畸变液","full_name":"禁忌畸变液","outcome":"禁忌畸变液 ×1"})
				var tide_bonus:Dictionary=lab.settle_tide_bounty_on_clear(z)
				if not tide_bonus.is_empty():
					r.log.push_front("潮汐悬赏箱 · 额外 2 份本章触媒")
					for tck in tide_bonus:
						var tcname:=str(lab.Registry.CATALYSTS.get(str(tck),{}).get("name",tck))
						_record_battle_loot({"kind":"catalyst","catalyst_id":str(tck),"rarity":"blue","amount":int(tide_bonus[tck]),"reason":"潮汐悬赏箱","source":"潮汐悬赏箱","title":tcname,"full_name":tcname,"outcome":"%s ×%d"%[tcname,int(tide_bonus[tck])]})
			var new_res:Array=lab.check_research_rewards(false)
			for rpid in new_res:
				var rname:String=lab.Registry.name_of(int(rpid))
				r.log.push_front("章节研究完成 · 获得 %s"%rname)
				_record_battle_loot({"kind":"research","part":int(rpid),"rarity":"purple","amount":1,"is_new":true,"reason":"章节研究","source":"章节研究","outcome":"研究成品"})
			r.amount+=gain
			r.wins+=1
			if str(r.get("work_id",""))!="":
				lab.record_work_milestone(str(r.work_id),z,int(r.depth),boss_real_name(),int(r.get("work_revision",1)),false)
			lab.grow(true)
	else:
		var cands=_collect_candidates(f,false)
		if not cands.is_empty():
			# 14 号结算规则 3：每房每种原生物种一次普通奖励预算；按追猎拆件 > 嫁接拆件 > 其他拆件 > 击杀排序
			var by_sp={}
			for c in cands:
				var hsp=int(c.host_species)
				if not by_sp.has(hsp):by_sp[hsp]=[]
				by_sp[hsp].append(c)
			var sp_keys=by_sp.keys()
			sp_keys.sort()
			var extras=[]
			for hsp in sp_keys:
				var group:Array=by_sp[hsp]
				_sort_candidates(group)
				var winner:Dictionary=group[0]
				var replace_c=(win and is_endless and not contract_fulfilled_here and r.room=="G" and lab.contract_active() and int(winner.drop_part)==c_part)
				if replace_c:contract_fulfilled_here=true
				_settle_candidate(winner,false,replace_c)
				for gi in range(1,group.size()):
					if bool(group[gi].broken):
						extras.append(group[gi])
			if not extras.is_empty():
				_sort_candidates(extras)
				for ei in mini(MAX_EXTRA_SAMPLES,extras.size()):
					_settle_candidate(extras[ei],true,false)
		else:
			var rewarded_sp={}
			for i in f.creatures.size():
				if i<f.targets.size() and bool(f.targets[i].get("summon",false)):continue
				var sp=f.creatures[i]
				if rewarded_sp.has(sp):continue
				if not f.active(i) or sp in f.torn:
					rewarded_sp[sp]=true
					reward(sp,sp in f.torn,not f.active(i))
		var ekey="early" if loot_zone()=="reef" else ("b_early" if loot_zone()=="bell" else (loot_zone()+"_early"))
		if f.special and not lab.data.genes.has(ekey):
			lab.data.genes[ekey]=true
			r.stop="首次登记 · 断律钟芯" if loot_zone()=="bell" else "首次登记 · 抑制修复"
			r.log.push_front(r.stop)
	# 无尽深渊追猎契约结算（仅无尽精英 G 或首领 H 获胜时兑现一次，战败绝不消耗契约）
	if win and is_endless and not contract_fulfilled_here and r.room in ["G","H"] and lab.contract_active():
		_fulfill_contract()
	# G 房发牌会先写入检查点，武器与本场战利品必须在此前一起提交。
	if win:_settle_weapon()
	if not win:
		lab.grow(false)
		r["mutations"]=[]
		_clear_pending_mutation()
		r.phase="lost"
	elif r.room=="G" and not is_tutorial_segment():
		var g_nid="%s/%s/%d/G/after_elite"%[str(r.seed),zone_id(),int(r.depth)]
		if not offer_mutations(g_nid,"H","",false):
			r.phase="H"
	else:
		if r.room=="D":
			roll_chapter_rift()
		elif r.room=="X":
			settle_rift_win(false)
		r.phase={"A":"fork","B":"D","C":"D","D":"rest","F":"G","X":"G","G":"H","H":"bell"}[r.room]
	for bl in r.get("last_battle_loot",[]):
		bl["won"]=win
	var added_haul:int=maxi(0,r.get("haul_loot",[]).size()-haul_before)
	for hi in added_haul:
		r["haul_loot"][hi]["won"]=win
	return _commit_run_tx(tx)

func choose_ending(ending_id:String)->Dictionary:
	var tx:=_begin_run_tx()
	if not lab.record_ending(ending_id,false):
		return {}
	r["ending_pending"]=false
	r["chosen_ending"]=ending_id
	var edef:Dictionary=lab.ENDINGS[ending_id]
	r.log.push_front("终局达成 · %s（%s）"%[str(edef.title).replace(" ",""),str(edef.short)])
	if not _commit_run_tx(tx):
		return {}
	return edef

func _fulfill_contract(meta:Dictionary={}):
	if zone_id()!="endless" or not lab.contract_active():return
	var c:Dictionary=lab.data.get("hunt_contract",{})
	var cid=str(c.get("id","legacy:%d:%s:%s"%[int(c.get("part",0)),str(c.get("faction","")),str(c.get("relic",""))]))
	if not r.has("claimed_contracts"):r["claimed_contracts"]=[]
	if cid in r.claimed_contracts:return
	var part=int(c.get("part",0))
	var fv=str(c.get("faction","bone_court"))
	var rp=str(c.get("relic",""))
	var rt=mini(3,2+(1 if int(r.depth)>=2 else 0)) if rp!="" else 0
	var rng=RandomNumberGenerator.new()
	rng.seed=Fight.derive_seed(Fight.ENCOUNTER_VERSION,int(r.seed),zone_id(),int(r.depth),str(r.room),str(r.path),1,cid,"contract")
	var trait_id=lab.roll_trait(rng.randi_range(1,50000))
	lab.add_organ(part,"purple",trait_id,"contract",fv,rp,rt)
	lab.register_organ_gene(part)
	c["fulfilled"]=true
	lab.data["hunt_contract"]=c
	r.claimed_contracts.append(cid)
	var outcome="契约保底完整件"+(" · "+str(lab.RELIC_POWERS[rp][0])+"%d"%rt if rp!="" else "")
	var src=str(meta.get("source","追猎契约"))
	var pname=lab.part_name(part)
	if meta.is_empty():
		var tag=str(lab.FACTION_VARIANTS.get(fv,["",""])[0])+(" · "+str(lab.RELIC_POWERS[rp][0])+"%d"%rt if rp!="" else "")
		r.stop="契约达成 · 获得 %s（%s）"%[pname,tag]
		_push_reward_log(src,pname,fv,"契约兑现",outcome,{"kind":"contract","part":part,"amount":1,"contract_id":cid})
		_record_battle_loot({"kind":"contract","part":part,"rarity":"purple","faction":fv,"relic":rp,"relic_tier":rt,"amount":1,"reason":"契约兑现","source":src,"outcome":outcome})
	else:
		r.stop="契约达成 · 获得 %s"%pname
		var m=meta.duplicate()
		m["kind"]="contract"
		m["amount"]=1
		m["contract_id"]=cid
		var csrc:String=_source_label(int(meta.get("species",0)),fv)
		_push_reward_log(csrc,pname,fv,"契约兑现",outcome,m)
		_record_battle_loot({"kind":"contract","part":part,"rarity":"purple","faction":fv,"relic":rp,"relic_tier":rt,"amount":1,"broken":bool(meta.get("broken",false)),"reason":"契约兑现","source":csrc,"outcome":outcome,"origin_uid":str(meta.get("uid",""))})

func deeper(commit:bool=true)->bool:
	if r.phase!="bell":return false
	if zone_id()!="endless" and int(r.depth)>=maxi(2,lab.max_pressure_for(zone_id())):return false
	var tx:=_begin_run_tx() if commit else {}
	r.depth=int(r.depth)+1
	r.cool=[]
	r.charge=0
	r.stop=""
	start_room("A",false)
	return _commit_run_tx(tx) if commit else true

func cross_to_chamber(commit:bool=true)->bool:
	if r.phase!="bell" or zone_id()!="spire" or not bool(lab.data.get("chamber_unlocked",false)):return false
	var tx:=_begin_run_tx() if commit else {}
	r.zone="chamber"
	r.depth=1
	r.side=4
	r.cool=[]
	r.charge=0
	r.stop=""
	lab.data.dive_zone="chamber"
	start_room("A",false)
	return _commit_run_tx(tx) if commit else true

func cross_to_endless(commit:bool=true)->bool:
	if r.phase!="bell" or zone_id()!="chamber" or not bool(lab.data.get("endless_unlocked",false)):return false
	var tx:=_begin_run_tx() if commit else {}
	r.zone="endless"
	r.depth=1
	r.side=4
	r.cool=[]
	r.charge=0
	r.stop=""
	lab.data.dive_zone="endless"
	start_room("A",false)
	return _commit_run_tx(tx) if commit else true

func cross_to_bell(commit:bool=true)->bool:
	if r.phase!="bell" or zone_id()!="reef" or not bool(lab.data.bell_unlocked):return false
	var tx:=_begin_run_tx() if commit else {}
	r.zone="bell"
	r.depth=1
	r.side=4
	r.cool=[]
	r.charge=0
	r.stop=""
	lab.data.dive_zone="bell"
	start_room("A",false)
	return _commit_run_tx(tx) if commit else true

func cross_to_furnace(commit:bool=true)->bool:
	if r.phase!="bell" or zone_id()!="bell" or not bool(lab.data.get("furnace_unlocked",false)):return false
	var tx:=_begin_run_tx() if commit else {}
	r.zone="furnace"
	r.depth=1
	r.side=4
	r.cool=[]
	r.charge=0
	r.stop=""
	lab.data.dive_zone="furnace"
	start_room("A",false)
	return _commit_run_tx(tx) if commit else true

func cross_to_spire(commit:bool=true)->bool:
	if r.phase!="bell" or zone_id()!="furnace" or not bool(lab.data.get("spire_unlocked",false)):return false
	var tx:=_begin_run_tx() if commit else {}
	r.zone="spire"
	r.depth=1
	r.side=4
	r.cool=[]
	r.charge=0
	r.stop=""
	lab.data.dive_zone="spire"
	start_room("A",false)
	return _commit_run_tx(tx) if commit else true

func candidates():
	var out=[]
	if lab.growth_active():
		var o=lab.organ(int(lab.data.growth.uid))
		var part=int(o.part)
		var rare_owned:Array=lab.organ_rare_instincts(o)
		for option in lab.growth_candidates():
			if lab.is_rare_instinct(option):
				if option not in rare_owned:out.append(option)
			elif option not in lab.species_instincts(part):
				out.append(option)
	return out

func finish(instinct="")->bool:
	if instinct!="" and instinct not in candidates():return false
	var tx:=_begin_run_tx()
	var title="撤离 · 生长回退" if r.phase=="lost" else "返航 · 通过 %d 段"%r.wins
	lab.data.report=[title+"    营养液 +%d"%r.amount,"所得实物与样本已保留，杂交页查看登记"]
	var weapons:=0
	var scrap:=0
	for item in r.get("haul_loot",[]):
		if item.get("kind","")=="weapon":
			weapons+=1
			scrap+=int(item.scrap)
	if weapons>0:lab.data.report[1]="武器 ×%d · 锻材 +%d，前往仓库 → 武装强化"%[weapons,scrap]
	lab.data.reef={}
	if instinct!="":
		lab.withdraw_growth(instinct,false)
		lab.data.report.append(lab.message)
	elif lab.growth_active():lab.data.growth.steps=0
	var auto_res: Dictionary = lab.maybe_run_auto_salvage(false)
	if int(auto_res.get("count", 0)) > 0:
		lab.data.report.append("自动分解：清理 %d 件冗余标本，营养液 +%d" % [int(auto_res.count), int(auto_res.nutrition)])
	if not lab.save():
		_rollback_run_tx(tx)
		return false
	return true
