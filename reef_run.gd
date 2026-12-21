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
var lab
var r={}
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
		"path":"","visited":"","side":5 if (z=="reef" and int(lab.data.hunt)==2) else 4,"log":[],"amount":0,"points":0,
		"seed":randi()%10000000,"route":0,"goal":-1,"stop":"","wins":0}
	elif not r.has("zone"):
		r["zone"]="reef"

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
	r.phase="fight"
	checkpoint()

func reward(species,broken,complete=true):
	var z=zone_id()
	var part=part_table()[species]
	var key=("b" if z=="bell" else "")+str(species)
	var rng=RandomNumberGenerator.new()
	rng.seed=int(r.seed)+int(r.depth)*10000+r.room.unicode_at(0)*50+species+(700000 if z=="bell" else 0)
	var elite=species==3
	var boss=species>=4
	if broken and not lab.data.genes.has(key):
		lab.data.genes[key]=true
		r.stop="新登记 · "+limb_names()[species]
		r.log.push_front(r.stop)
	if complete:
		lab.data.research[key]=int(lab.data.research.get(key,0))+(5 if boss else (3 if elite else 1))
	var rate=(85 if broken else 55) if elite else (42 if broken else 18)
	if boss or rng.randi_range(1,100)<=rate:
		var rarity=lab.roll_rarity(rng.randi_range(1,50000),int(lab.data.boss_wins)+(9 if z in ["chamber","endless"] else (6 if z=="spire" else (4 if z=="furnace" else (2 if z=="bell" else 0)))))
		var fv="wild"
		var vr=rng.randi_range(1,100)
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
		var first=true
		for o in lab.data.organs:
			if int(o.part)==part:first=false
		lab.add_organ(part,rarity,lab.roll_trait(rng.randi_range(1,50000)) if (boss or z in ["spire","chamber","endless"]) else "","boss" if boss else "drop",fv,rp,rt)
		var tag=(" · "+str(lab.FACTION_VARIANTS[fv][0]) if fv!="wild" else "")+(" · "+str(lab.RELIC_POWERS[rp][0])+"%d"%rt if rp!="" else "")
		r.log.push_front("入库  "+lab.NAMES[part]+tag)
		if first:r.stop="首次获得 · "+lab.NAMES[part]
	else:
		var n=rng.randi_range(4,6) if elite else rng.randi_range(1,2)
		lab.data.samples[str(part)]=lab.samples_of(part)+n
		r.log.push_front(lab.NAMES[part]+"  样本 +"+str(n))

func settle(f):
	if r.phase!="fight" or r.room!=f.room:return
	var win=f.hp>0
	r.hp=f.hp
	r.ward=0
	r.cool=f.cd.duplicate()
	r.charge=f.pressure
	r.visited+=r.room
	if r.room=="H":
		var z=zone_id()
		lab.data.boss_fights+=1
		var c_delta=10+(20 if f.targets[0].hp*2<=f.targets[0].maximum else 0)
		r.points+=c_delta
		var c_res=lab.advance_culture("%s:%d:%d:%s"%[z,int(r.seed),int(r.depth),str(r.room)],c_delta,false,f.umb_tags)
		if c_res.get("matured",false):r.log.push_front(lab.message)
		if win or f.torn.size():reward(f.side,f.torn.size()>0,win)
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
	if win and r.room in ["G","H"] and lab.contract_active():
		_fulfill_contract()
	if not win:
		lab.grow(false)
		r.phase="lost"
	else:
		r.phase={"A":"fork","B":"D","C":"D","D":"rest","F":"G","G":"H","H":"bell"}[r.room]
	checkpoint()

func _fulfill_contract():
	var c:Dictionary=lab.data.get("hunt_contract",{})
	var part=int(c.get("part",0))
	var fv=str(c.get("faction","bone_court"))
	var rp=str(c.get("relic",""))
	var rt=mini(3,2+(1 if int(r.depth)>=2 else 0)) if rp!="" else 0
	var rng=RandomNumberGenerator.new()
	rng.seed=int(r.seed)+int(r.depth)*333+part*17
	var trait_id=lab.roll_trait(rng.randi_range(1,50000))
	lab.add_organ(part,"purple",trait_id,"contract",fv,rp,rt)
	c["fulfilled"]=true
	lab.data["hunt_contract"]=c
	var tag=str(lab.FACTION_VARIANTS.get(fv,["",""])[0])+(" · "+str(lab.RELIC_POWERS[rp][0])+"%d"%rt if rp!="" else "")
	r.stop="契约达成 · 获得 %s（%s）"%[lab.NAMES[part],tag]
	r.log.push_front(r.stop)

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
