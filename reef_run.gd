extends RefCounted
const Fight=preload("res://reef_fight.gd")
const PARTS=[1,2,9,3,0,2]
const BELL_PARTS=[2,0,7,4,8,6]
const FURNACE_PARTS=[1,0,9,5,0,4]
const SPIRE_PARTS=[3,6,9,5,0,2]
const CHAMBER_PARTS=[0,2,6,7,0,2]
const ENDLESS_PARTS=[1,3,5,7,0,2]
const ROOMS={"A":"进水口","B":"剥壳浅滩","C":"毒囊池","D":"汇流井","E":"止血龛","F":"蜕壳巢","G":"修复母虫","H":"铆骨司闸官"}
const BELL_ROOMS={"A":"钟摆入口","B":"齿轮车间","C":"悬骨回廊","D":"主轴井","E":"静钟室","F":"共振腔","G":"调律台","H":"钟楼监工"}
const FURNACE_ROOMS={"A":"心泵闸口","B":"沸血浅池","C":"熔丝巢穴","D":"涡轮汇井","E":"冷血静龛","F":"血池加战","G":"血泵圣坛","H":"泵房圣母"}
const SPIRE_ROOMS={"A":"灵视门廊","B":"白骨圣廊","C":"深海菌池","D":"神经汇井","E":"净蚀圣龛","F":"双波菌庭","G":"神经菌坛","H":"盲眼司祭"}
const CHAMBER_ROOMS={"A":"失重门厅","B":"黄金齿廊","C":"裂变圣阶","D":"心室汇轴","E":"静默胚胎龛","F":"双波拟态庭","G":"造躯圣坛","H":"半苏醒造物主"}
const ENDLESS_ROOMS={"A":"深渊断层","B":"变体猎场","C":"异端裂隙","D":"回响汇井","E":"余烬静室","F":"双波深渊","G":"契约精英","H":"深渊主宰"}
const MAX_EXTRA_SAMPLES=2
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
# 掉落规则版本："doc14"（首测提案：普通 15/50、精英 50/100、首领战败仅样本）| "legacy"（旧版对照：18/42、55/85）
var loot_rules:String="doc14"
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
		r={"zone":z,"phase":"start","room":"A","hp":100,"ward":0,"cool":[],"charge":0,"depth":1,
		"path":"","visited":"","side":5 if (z=="reef" and int(lab.data.hunt)==2) else 4,"log":[],"reward_log":[],"amount":0,"points":0,
		"seed":randi()%10000000,"route":0,"goal":-1,"stop":"","wins":0,"attempt":0,"settled_rooms":[],"claimed_contracts":[]}
	else:
		if not r.has("zone"):r["zone"]="reef"
		if not r.has("reward_log"):r["reward_log"]=[]
		if not r.has("attempt"):r["attempt"]=0
		if not r.has("settled_rooms"):r["settled_rooms"]=[]
		if not r.has("claimed_contracts"):r["claimed_contracts"]=[]

func zone_id()->String:
	return str(r.get("zone","reef"))

func room_name(key:String)->String:
	if zone_id()=="endless":return ENDLESS_ROOMS[key]
	if zone_id()=="chamber":return CHAMBER_ROOMS[key]
	if zone_id()=="spire":return SPIRE_ROOMS[key]
	if zone_id()=="furnace":return FURNACE_ROOMS[key]
	return BELL_ROOMS[key] if zone_id()=="bell" else ROOMS[key]

func zone_title()->String:
	if zone_id()=="endless":return "无 尽 深 渊"
	if zone_id()=="chamber":return "造 物 主 心 室"
	if zone_id()=="spire":return "灵 视 菌 塔"
	if zone_id()=="furnace":return "炼 血 熔 炉"
	return "骨 钟 工 坊" if zone_id()=="bell" else "泄 压 肉 渠"

func part_table()->Array:
	if zone_id()=="endless":return ENDLESS_PARTS
	if zone_id()=="chamber":return CHAMBER_PARTS
	if zone_id()=="spire":return SPIRE_PARTS
	if zone_id()=="furnace":return FURNACE_PARTS
	return BELL_PARTS if zone_id()=="bell" else PARTS

func limb_names()->Array:
	if zone_id()=="endless":return Fight.ENDLESS_LIMBS
	if zone_id()=="chamber":return Fight.CHAMBER_LIMBS
	if zone_id()=="spire":return Fight.SPIRE_LIMBS
	if zone_id()=="furnace":return Fight.FURNACE_LIMBS
	return Fight.BELL_LIMBS if zone_id()=="bell" else Fight.LIMBS

func species_names()->Array:
	if zone_id()=="endless":return Fight.ENDLESS_SPECIES
	if zone_id()=="chamber":return Fight.CHAMBER_SPECIES
	if zone_id()=="spire":return Fight.SPIRE_SPECIES
	if zone_id()=="furnace":return Fight.FURNACE_SPECIES
	return Fight.BELL_SPECIES if zone_id()=="bell" else Fight.SPECIES

func checkpoint():
	lab.data.reef=r
	lab.save()

func start_room(key):
	lab.data.dive_active=false
	r.room=key
	if key in ["B","C"]:r.path=key
	if key=="E":
		r.ward=maxf(0,(r.hp-75)*.5)
		r.hp=mini(100,r.hp+25)
		r.visited+="E"
		r.room="G"
	elif key=="A":
		r.path=""
		r.visited=""
	r["attempt"]=int(r.get("attempt",0))+1
	r.phase="fight"
	checkpoint()

func _complete_rate(species:int, broken:bool)->int:
	var elite=species==3
	if loot_rules=="legacy":
		return (85 if broken else 55) if elite else (42 if broken else 18)
	return (100 if broken else 50) if elite else (50 if broken else 15)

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
	var sp_names=species_names()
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
	r.reward_log.push_front(entry)

func _register_gene_and_research(species:int, broken:bool, complete:bool):
	var z=zone_id()
	var key=("b" if z=="bell" else "")+str(species)
	var boss=species>=4
	var elite=species==3
	if broken and not lab.data.genes.has(key):
		lab.data.genes[key]=true
		r.stop="新登记 · "+limb_names()[clampi(species,0,limb_names().size()-1)]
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
	var z=zone_id()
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
	var reason="精准破拆" if broken else "直接击杀"
	var lnames=limb_names()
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
		lab.data.samples[str(part)]=lab.samples_of(part)+1
		_push_reward_log(_source_label(host_sp,preset_fv),part_label,preset_fv,reason,"额外样本 +1",meta)
		return
	_register_gene_and_research(species,broken,killed)
	var boss_defeat_sample=(boss and not killed and broken and loot_rules=="doc14")
	var give_complete=false
	if boss and not boss_defeat_sample:
		give_complete=true
	elif not boss_defeat_sample:
		give_complete=rng.randi_range(1,100)<=_complete_rate(species,broken)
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
		_push_reward_log(_source_label(host_sp,om.faction),part_label,om.faction,reason,outcome,meta)
		if first:r.stop="首次获得 · "+lab.NAMES[part]
	else:
		var n=rng.randi_range(4,6) if (elite or boss_defeat_sample) else rng.randi_range(1,2)
		lab.data.samples[str(part)]=lab.samples_of(part)+n
		meta["kind"]="sample"
		meta["amount"]=n
		var outcome=("样本 +%d（首领战败）"%n) if boss_defeat_sample else ("样本 +%d"%n)
		_push_reward_log(_source_label(host_sp,preset_fv),part_label,preset_fv,reason,outcome,meta)

func reward(species,broken,complete=true):
	var part=part_table()[clampi(species,0,part_table().size()-1)]
	_settle_candidate({
		"origin_uid":"legacy/%d/%s/%d"%[int(r.seed),str(r.room),species],
		"origin_socket":Fight.socket_for(zone_id(),species),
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

func settle(f):
	if r.phase!="fight" or r.room!=f.room:return
	var rkey="%s/%d/%d/%s#%d"%[zone_id(),int(r.seed),int(r.depth),str(r.room),int(r.get("attempt",0))]
	if not r.has("settled_rooms"):r["settled_rooms"]=[]
	if rkey in r.settled_rooms:return
	r.settled_rooms.append(rkey)
	var win=f.hp>0
	r.hp=f.hp
	r.ward=0
	r.cool=f.cd.duplicate()
	r.charge=f.pressure
	r.visited+=r.room
	var contract_fulfilled_here=false
	var c_part=int(lab.data.get("hunt_contract",{}).get("part",-1)) if lab.contract_active() else -1
	if r.room=="H":
		var z=zone_id()
		lab.data.boss_fights+=1
		var c_delta=10+(20 if f.targets[0].hp*2<=f.targets[0].maximum else 0)
		r.points+=c_delta
		var c_res=lab.advance_culture("%s:%d:%d:%s"%[z,int(r.seed),int(r.depth),str(r.room)],c_delta,false,f.umb_tags)
		if c_res.get("matured",false):r.log.push_front(lab.message)
		var boss_cands=_collect_candidates(f,true)
		if not boss_cands.is_empty():
			_sort_candidates(boss_cands)
			var winner=boss_cands[0]
			var replace_c=(win and lab.contract_active() and int(winner.drop_part)==c_part)
			if replace_c:contract_fulfilled_here=true
			_settle_candidate(winner,false,replace_c)
		elif win or f.torn.size():
			reward(f.side,f.torn.size()>0,win)
		if win:
			lab.data.boss_wins+=1
			var hunt=int(lab.data.hunt)
			if z=="reef":
				if hunt in lab.BOSS_PARTS and PARTS[f.side]!=hunt:
					lab.data.samples[str(hunt)]=lab.samples_of(hunt)+5
					r.log.push_front(lab.NAMES[hunt]+"  追猎样本 +5")
				elif hunt==PARTS[f.side]:r.stop="首领追猎完成"
				if not bool(lab.data.bell_unlocked):
					lab.data.bell_unlocked=true
					r.stop="已解锁第二层 · 骨钟工坊"
					r.log.push_front(r.stop)
				if int(r.depth)==2:lab.data.deep_clear=true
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
			else:
				lab.data["endless_wins"]=int(lab.data.get("endless_wins",0))+1
				lab.data["endless_best"]=maxi(int(lab.data.get("endless_best",0)),int(r.depth))
				r.stop="无尽第 %d 层突破 · 最高记录 %d 层"%[int(r.depth),int(lab.data["endless_best"])]
				r.log.push_front(r.stop)
			var gain=16+mini(20,(int(r.depth)-1)*2) if z=="endless" else (16 if z=="chamber" else 12)
			lab.data.nutrition+=gain
			r.amount+=gain
			r.wins+=1
			lab.grow(true)
	else:
		if win:
			r.points+=10
			var c_res=lab.advance_culture("%s:%d:%d:%s"%[zone_id(),int(r.seed),int(r.depth),str(r.room)],10,false,f.umb_tags)
			if c_res.get("matured",false):r.log.push_front(lab.message)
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
				var replace_c=(win and not contract_fulfilled_here and r.room=="G" and lab.contract_active() and int(winner.drop_part)==c_part)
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
		var ekey="b_early" if zone_id()=="bell" else "early"
		if f.special and not lab.data.genes.has(ekey):
			lab.data.genes[ekey]=true
			r.stop="首次登记 · 断律钟芯" if zone_id()=="bell" else "首次登记 · 抑制修复"
			r.log.push_front(r.stop)
	# 无尽深渊追猎契约结算（精英 G 或首领 H 获胜时兑现一次，战败绝不消耗契约）
	if win and not contract_fulfilled_here and r.room in ["G","H"] and lab.contract_active():
		_fulfill_contract()
	if not win:
		lab.grow(false)
		r.phase="lost"
	else:
		r.phase={"A":"fork","B":"D","C":"D","D":"rest","F":"G","G":"H","H":"bell"}[r.room]
	checkpoint()

func _fulfill_contract(meta:Dictionary={}):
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
	c["fulfilled"]=true
	lab.data["hunt_contract"]=c
	r.claimed_contracts.append(cid)
	var outcome="契约保底完整件"+(" · "+str(lab.RELIC_POWERS[rp][0])+"%d"%rt if rp!="" else "")
	var src=str(meta.get("source","追猎契约"))
	if meta.is_empty():
		var tag=str(lab.FACTION_VARIANTS.get(fv,["",""])[0])+(" · "+str(lab.RELIC_POWERS[rp][0])+"%d"%rt if rp!="" else "")
		r.stop="契约达成 · 获得 %s（%s）"%[lab.NAMES[part],tag]
		_push_reward_log(src,lab.NAMES[part],fv,"契约兑现",outcome,{"kind":"contract","part":part,"amount":1,"contract_id":cid})
	else:
		r.stop="契约达成 · 获得 %s"%lab.NAMES[part]
		var m=meta.duplicate()
		m["kind"]="contract"
		m["amount"]=1
		m["contract_id"]=cid
		_push_reward_log(_source_label(int(meta.get("species",0)),fv),lab.NAMES[part],fv,"契约兑现",outcome,m)

func deeper():
	if r.phase!="bell":return
	if zone_id()!="endless" and r.depth!=1:return
	r.depth=int(r.depth)+1
	r.cool=[]
	r.charge=0
	r.stop=""
	start_room("A")

func cross_to_chamber():
	if r.phase!="bell" or zone_id()!="spire" or not bool(lab.data.get("chamber_unlocked",false)):return
	r.zone="chamber"
	r.depth=1
	r.side=4
	r.cool=[]
	r.charge=0
	r.stop=""
	lab.data.dive_zone="chamber"
	start_room("A")

func cross_to_endless():
	if r.phase!="bell" or zone_id()!="chamber" or not bool(lab.data.get("endless_unlocked",false)):return
	r.zone="endless"
	r.depth=1
	r.side=4
	r.cool=[]
	r.charge=0
	r.stop=""
	lab.data.dive_zone="endless"
	start_room("A")

func cross_to_bell():
	if r.phase!="bell" or zone_id()!="reef" or not bool(lab.data.bell_unlocked):return
	r.zone="bell"
	r.depth=1
	r.side=4
	r.cool=[]
	r.charge=0
	r.stop=""
	lab.data.dive_zone="bell"
	start_room("A")

func cross_to_furnace():
	if r.phase!="bell" or zone_id()!="bell" or not bool(lab.data.get("furnace_unlocked",false)):return
	r.zone="furnace"
	r.depth=1
	r.side=4
	r.cool=[]
	r.charge=0
	r.stop=""
	lab.data.dive_zone="furnace"
	start_room("A")

func cross_to_spire():
	if r.phase!="bell" or zone_id()!="furnace" or not bool(lab.data.get("spire_unlocked",false)):return
	r.zone="spire"
	r.depth=1
	r.side=4
	r.cool=[]
	r.charge=0
	r.stop=""
	lab.data.dive_zone="spire"
	start_room("A")

func candidates():
	var out=[]
	if lab.growth_active():
		var part=lab.organ(int(lab.data.growth.uid)).part
		for option in lab.growth_candidates():
			if option not in lab.species_instincts(part):out.append(option)
	return out

func finish(instinct=""):
	if instinct!="" and instinct not in candidates():return
	var title="撤离 · 生长回退" if r.phase=="lost" else "返航 · 通过 %d 段"%r.wins
	lab.data.report=[title+"    营养液 +%d"%r.amount,"所得实物与样本已保留，杂交页查看登记"]
	lab.data.reef={}
	if instinct!="":
		lab.withdraw_growth(instinct)
		lab.data.report.append(lab.message)
	elif lab.growth_active():lab.data.growth.steps=0
	lab.save()
