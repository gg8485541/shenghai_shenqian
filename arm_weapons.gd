extends RefCounted
const Ascension:=preload("res://ascension_vfx.gd")
const Fusion=preload("res://arm_fusion.gd")
const Art:=preload("res://weapon_art.gd")
const Evolution:=preload("res://weapon_evolution.gd")
const InkFX=preload("res://weapon_ink.gd")
const Mastery:=preload("res://weapon_mastery.gd")
# 武器跟随身体接驳位。只响应自然动作，延迟命中不再生成施放或管路。
const FAMILIES:=["冷兵器","热武器","魔法","飞剑","盾牌","弓弩"]
# 类别、名称、单次基础伤害（纯护盾为基础护膜）、颜色、卡片效果、基础冷却（厘秒）。
const LIST := {
	"cleaver":["冷兵器","骨刃斩刀",13,"ffbe7e","横斩 %d 伤，同排其余各 6 伤",340],
	"lance":["冷兵器","破城长枪",15,"f2d490","直刺 %d 伤、24 破韧",440],
	"scythe":["冷兵器","割脉弯镰",10,"ef688a","弧斩 %d 伤，叠 2 层流血",260],
	"maul":["冷兵器","震钟重锤",21,"ffb548","%d 伤、20 破韧，延迟读条 0.60 秒",480],
	"twin":["冷兵器","双生刺刃",12,"fd8c6f","双击共 %d 伤，对流血目标加 4 伤",220],
	"hook":["冷兵器","沉锚钩链",15,"70e0c8","后排 %d 伤，拉离掩护 3 秒并触发位移",380],
	"gun":["热武器","三联铆钉铳",12,"ff9150","三发共 %d 伤，每发 4 破韧",240],
	"scatter":["热武器","裂膛霰弹枪",19,"ffd583","三发共 %d 伤，优先分射同排",360],
	"flamer":["热武器","焚髓喷枪",8,"ff7144","%d 伤，点燃 3 层",280],
	"mortar":["热武器","深水迫击炮",23,"ffc274","延迟爆破 %d 伤，其余各 7 伤",500],
	"rail":["热武器","穿盾轨道炮",22,"69ecff","狙击后排 %d 伤，无视护盾",460],
	"coil":["热武器","脉冲电铳",10,"82c8ff","%d 伤、2 麻痹，电弧跳至另一敌 5 伤",300],
	"frost":["魔法","霜纹法杖",11,"73e7ff","后排 %d 伤，叠 3 层霜冻",340],
	"sun":["魔法","赤日法印",14,"ff9952","%d 伤，对燃烧目标加 11 伤",380],
	"venom":["魔法","孢雾灯笼",8,"c1ef65","%d 伤、2 孢蚀，同排其余各 1 层",260],
	"blood":["魔法","汲血圣杯",9,"ff668e","%d 伤，命中回复 3 生命",290],
	"hex":["魔法","裂纹魔典",11,"dc93ff","%d 伤，施加 1 层易伤 4 秒",320],
	"storm":["魔法","鸣雷宝珠",17,"99abff","%d 伤，同排全体叠 3 麻痹",460],
	"swords":["飞剑","浮光剑阵",13,"a0ffdc","三剑共 %d 伤，末剑刻印",270],
	"split":["飞剑","两仪飞剑",19,"70e4ff","双剑共 %d 伤，分刺主目标与后排",360],
	"hunt":["飞剑","追魂剑",18,"ffa9e6","追最低血比敌人，%d 伤，低于35%%加12",420],
	"halo":["飞剑","护体剑轮",11,"89ffbf","飞剑 %d 伤，出手获 5 膜 2 秒",300],
	"silence":["飞剑","断咏飞剑",13,"c0acff","%d 伤，追最快读条并延迟 0.65 秒",340],
	"seasons":["飞剑","霜焰双剑",13,"ff8b65","双剑共 %d 伤，先叠 2 霜再点 1 火",320],
	"disc":["盾牌","回旋锯片盾",19,"ffe786","往返%d伤，回切流血并获3膜1.5秒",360],
	"tower":["盾牌","铆骨塔盾",12,"87d7d5","护膜 %s，存续 3.5 秒，减伤 15%%",460],
	"thorn":["盾牌","棘刺圆盾",18,"ff97a0","3 秒内首次直击减 6，反刺 %d 伤",380],
	"mirror":["盾牌","凝霜镜盾",13,"80dbff","3 秒内挡首击 5，反击 %d 伤、2 霜",380],
	"ram":["盾牌","撞角战盾",11,"ffb575","盾击 %d 伤、16 破韧，获 4 膜 2 秒",320],
	"aegis":["盾牌","净秽圣盾",9,"c1ff9a","护膜 %s，存续 3 秒，净化 2 层",420],
	"markbow":["弓弩","鹰眼长弓",13,"fff79c","%d 伤，标记 2.5 秒使受伤增加 25%%",360],
	"viper":["弓弩","毒牙手弩",11,"b0df52","%d 伤，已有孢蚀加 6 伤，再叠 1 层",290],
	"harpoon":["弓弩","破壳鲸弩",19,"ffb16c","追最高剩余韧性，%d 伤、24 破韧",480],
	"volley":["弓弩","群鸦短弓",8,"c5acff","%d 伤，另射两名敌人各 4 伤",250],
	"leech":["弓弩","嗜血骨弓",13,"ff7f91","%d 伤，对流血目标命中回血 4",330],
	"repeater":["弓弩","电鳗连弩",11,"64ebff","后排双箭共 %d 伤，每箭 1 麻痹",220],
}
const INTERVAL:=350
const QUALITIES:=["white","blue","purple"]
const SCRAP:=[1,2,4]
const COSTS:=[2,4,6,8,10]

static func cooldown_cs(id:String)->int:
	return int(LIST[id][5]) if LIST.has(id) and LIST[id].size()>5 else INTERVAL

static func effective_cooldown_cs(sim,id:String)->int:
	var base_cd:=cooldown_cs(id)
	var haste:float=float(sim.current_haste()) if sim.has_method("current_haste") else 1.0
	var weapon_speed:=clampf(1.0+(haste-1.0)*0.5,0.75,1.35)
	return maxi(120,roundi(float(base_cd)/weapon_speed))

static func family_of(id:String)->String:
	return LIST[id][0] if LIST.has(id) else ""

static func vfx_spec(id:String)->Array:
	match id:
		"cleaver": return ["slash","steel"]
		"lance": return ["pierce","steel"]
		"scythe": return ["slash","blood"]
		"maul": return ["wave","fire"]
		"twin": return ["slash","blood"]
		"hook": return ["tendril","arc"]
		"gun": return ["impact","fire"]
		"scatter": return ["burst","fire"]
		"flamer": return ["burst","fire"]
		"mortar": return ["burst","fire"]
		"rail": return ["beam","arc"]
		"coil": return ["arc","arc"]
		"frost": return ["wave","frost"]
		"sun": return ["burst","fire"]
		"venom": return ["summon","blight"]
		"blood": return ["tendril","blood"]
		"hex": return ["burst","abyss"]
		"storm": return ["arc","arc"]
		"swords": return ["slash","sacred"]
		"split": return ["slash","arc"]
		"hunt": return ["pierce","blood"]
		"halo": return ["slash","sacred"]
		"silence": return ["slash","abyss"]
		"seasons": return ["slash","fire"]
		"disc": return ["slash","steel"]
		"tower": return ["ward","steel"]
		"thorn": return ["ward","blood"]
		"mirror": return ["ward","frost"]
		"ram": return ["wave","steel"]
		"aegis": return ["ward","sacred"]
		"markbow": return ["beam","sacred"]
		"viper": return ["impact","blight"]
		"harpoon": return ["pierce","steel"]
		"volley": return ["impact","abyss"]
		"leech": return ["pierce","blood"]
		"repeater": return ["arc","arc"]
	return ["impact","steel"]

static func is_ward(id:String)->bool:
	return id in ["tower","aegis"]

static func power(id:String,quality:String,level:int)->float:
	return Mastery.power(LIST[id][2],quality,level,is_ward(id))

static func description(id:String,value:float)->String:
	if not LIST.has(id):return ""
	var label:String=LIST[id][4]
	return label%str(value) if is_ward(id) else label%int(value)

static func _power_for(sim,slot:int,id:String)->float:
	var fx:Dictionary=sim.effects[slot]
	return power(id,str(fx.get("weapon_quality","white")),int(fx.get("weapon_level",0)))

static func _third(total:int,n:int)->int:
	return total/3+(1 if n<total%3 else 0)

static func valid(id:String,slot:int,part:int)->bool:
	return slot in [0,1,4] and part in [0,1] and (slot==1)==(part==1) and (id=="" or LIST.has(id))

# 部分型号在出手时独立选敌，不改动玩家锁定。
static func _priority(sim,id:String,first:int)->int:
	var pick:=first
	for j in sim.targets.size():
		if not sim.active(j):continue
		var u:Dictionary=sim.targets[j]
		var best:Dictionary=sim.targets[pick]
		match id:
			"hunt":
				if u.hp*best.maximum<best.hp*u.maximum:pick=j
			"harpoon":
				if u.shell>best.shell:pick=j
			"silence":
				var remaining:=int(u.get("windup",0))
				if remaining>0 and (best.get("windup",0)<=0 or remaining<best.windup):pick=j
	return pick

static func _spread(sim,first:int,same_row:bool)->Array:
	var live:=[first]
	for j in sim.targets.size():
		if j!=first and sim.active(j) and (not same_row or sim._row(j)==sim._row(first)):live.append(j)
	return live

static func fire(sim,slot:int):
	if not sim.effects.has(slot) or sim.clock<sim.weapon_ready[slot] or sim.locked_slots.get(slot,false):return
	var id:=str(sim.effects[slot].get("weapon",""))
	if not LIST.has(id) or not valid(id,slot,sim.Registry.slot_of(sim.ids[slot])):return
	var i:int=sim.victim()
	if not sim.active(i):
		var setup:Dictionary=sim.effects[slot]
		var picks=setup.get("weapon_picks",{})
		if id!="aegis" or Mastery.level(setup)<10 or not (picks is Dictionary) or picks.get("10","") not in ["a","b"]:return
	sim.weapon_ready[slot]=sim.clock+effective_cooldown_cs(sim,id)
	sim.note("weapon",slot,i,0,LIST[id][1])
	var value:=_power_for(sim,slot,id)
	var total:=int(value)
	var extra_shots:int=Evolution.extra_shots(sim,slot)
	var pierce_main:bool=Evolution.pierce_main(sim,slot)
	if (id in ["gun","cleaver","volley"] or id in Mastery.TRIO) and sim.mastery.try_fire(sim,slot,i,value,extra_shots,pierce_main):return
	var extra_guards:int=Evolution.extra_guard_charges(sim,slot)
	var events:={"cast":true}
	var initial_count:int=sim.flights.size()
	match id:
		"tower":
			sim.add_ward(value,"tower"+str(slot),350,0.15,false)
			sim.emit_vfx("ward","steel",slot,-1,0,{"weapon":id,"scale":0.68})
		"thorn","mirror":
			sim.thorn_guards[slot]={"end":sim.clock+300,"charges":1+extra_guards}
			sim.emit_vfx("ward","frost" if id=="mirror" else "blood",slot,-1,0,{"weapon":id,"scale":0.68})
		"aegis":
			events.clean=sim._cleanse(2)
			sim.add_ward(value,"aegis"+str(slot),300)
			sim.emit_vfx("ward","sacred",slot,-1,0,{"weapon":id,"scale":0.68})
		"halo","ram":
			var bash:=id=="ram"
			sim.add_ward(4.0 if bash else 5.0,id+str(slot),200)
			sim.emit_vfx("ward","steel" if bash else "sacred",slot,-1,0,{"weapon":id,"scale":0.62})
			_shot(sim,slot,id,i,15 if bash else 34,total,16 if bash else 0,0,pierce_main)
		"cleaver":
			for n in 1+extra_shots:
				_shot(sim,slot,id,i,15+n*14,total if n==0 else maxi(1,roundi(float(total)*0.7)),0,n,pierce_main)
		"lance":_shot(sim,slot,id,i,18,total,24,0,pierce_main)
		"scythe":_shot(sim,slot,id,i,18,total,0,0,pierce_main)
		"maul":_shot(sim,slot,id,i,26,total,20,0,pierce_main)
		"hook","frost","rail":_shot(sim,slot,id,sim.rear(),20 if id=="rail" else 35,total,0,0,pierce_main)
		"gun":
			var shots:=3+extra_shots
			var extra_dmg:=maxi(1,roundi(float(total)/3.0))
			for n in shots:_shot(sim,slot,id,i,22+n*9,_third(total,n) if n<3 else extra_dmg,4,n,pierce_main)
		"swords","scatter":
			var spread:=id=="scatter"
			var live:=_spread(sim,i,spread)
			var shots:=3+extra_shots
			var extra_dmg:=maxi(1,roundi(float(total)/3.0))
			for n in shots:_shot(sim,slot,id,live[n%live.size()],20+n*2 if spread else 34+n*10,_third(total,n) if n<3 else extra_dmg,0,n,pierce_main)
		"twin","split","seasons","repeater":
			var delay:=12 if id=="twin" else 30
			var shots:=2+(extra_shots if id in ["split","repeater","seasons"] else 0)
			for n in shots:
				var dst:int=sim.rear() if id=="repeater" else (sim.rear() if id=="split" and n%2==1 else i)
				var sdmg:int=(total-total/2) if n==0 else (total/2 if n==1 else maxi(1,total/2))
				_shot(sim,slot,id,dst,delay+n*14,sdmg,0,n,pierce_main)
		"hunt","silence","harpoon":
			_shot(sim,slot,id,_priority(sim,id,i),18 if id=="silence" else 32,total,24 if id=="harpoon" else 0,0,pierce_main)
		"volley":
			var live:=_spread(sim,i,false)
			var base_n:=mini(3,live.size())
			for n in base_n:_shot(sim,slot,id,live[n],28+n*4,total if n==0 else 4,0,n,pierce_main)
			for k in extra_shots:_shot(sim,slot,id,live[(base_n+k)%live.size()],28+(base_n+k)*4,4,0,base_n+k,pierce_main)
		"mortar":
			for n in 1+extra_shots:
				var mdmg:=total if n==0 else maxi(1,roundi(float(total)*0.65))
				_shot(sim,slot,id,i,60+n*24,mdmg,0,n,pierce_main)
		"flamer","coil":_shot(sim,slot,id,i,22,total,0,0,pierce_main)
		"storm":
			for n in 1+extra_shots:
				_shot(sim,slot,id,i,30+n*14,total if n==0 else maxi(1,roundi(float(total)*0.65)),0,n,pierce_main)
		"sun","venom","blood","hex","markbow","viper","leech":
			_shot(sim,slot,id,i,30,total,0,0,pierce_main)
		"disc":
			_shot(sim,slot,id,sim.rear(),34,total-total/2+1,4,0,pierce_main)
			_shot(sim,slot,id,i,62,total/2-1,4,1,pierce_main)
	if sim.flights.size()>initial_count and sim.flights.back().size()>=5 and sim.flights.back()[4].get("weapon","")==id:
		sim.flights.back()[4]["final_shot"]=true
		# 连发质变走原生弹道，给本次齐射挂动作，不能再次派发伤害。
		if extra_shots>0:
			var choice:String=sim.effects[slot].weapon_picks["5"]
			var action:=Ascension.weapon_action(id,5,choice)
			for k in range(initial_count,sim.flights.size()):
				var bullet:Dictionary=sim.flights[k][4]
				if bullet.get("weapon")==id and not bullet.has("evolution"):
					bullet.motion=action
					bullet.vfx_tier=5
	Evolution.trigger(sim,slot,i,events)

static func _shot(sim,slot:int,id:String,target:int,delay:int,dmg:int,force:int,index:=0,bypass_override:=false):
	var meta:={"weapon":id,"start":sim.clock,"index":index,"dmg":dmg,"force":force}
	if id=="disc" and index==1:
		meta.bleed=1
		meta.turn=sim.rear()
	if id=="rail" or bypass_override:meta.bypass=true
	if id=="frost":meta.frost=3
	sim.flights.append([sim.clock+delay,target,slot,null,meta])

# 飞行中原目标可能死亡，按实际命中的敌人检查条件。
static func bonus_damage(target:Dictionary,meta:Dictionary)->int:
	match meta.weapon:
		"twin":return 4 if meta.index==1 and target.blood>0 else 0
		"sun":return 11 if target.burn>0 else 0
		"hunt":return 12 if target.hp*100<target.maximum*35 else 0
		"viper":return 6 if target.blight>0 else 0
	return 0

static func shot_element(id:String,index:int)->String:
	if id=="seasons":return "frost" if index%2==0 else "fire"
	return str(vfx_spec(id)[1])

static func impact(sim,slot:int,target:int,meta:Dictionary):
	var wid:String=str(meta.weapon)
	var spec:Array=vfx_spec(wid)
	var elem:=shot_element(wid,int(meta.get("index",0)))
	var visual:={"weapon":wid,"scale":0.64,"motion":meta.get("motion",""),"wave":meta.get("index",0)}
	if wid in InkFX.IDS:
		visual.ink=InkFX.signature(meta,sim.effects.get(slot,{}))
		visual.ink.surface=meta.get("surface","shell")
	sim.emit_vfx("impact" if meta.get("shape","")=="seal" else str(spec[0]),elem,slot,target,meta.get("vfx_tier",0),visual)
	if int(meta.get("index",0))==0 and family_of(wid) in ["热武器","弓弩","飞剑"] and wid not in ["flamer","coil"] and sim.clock<int(sim.get("prism_end")):
		sim._try_prism_split({"prism_split":false},slot,target,int(meta.get("dmg",0)),int(meta.get("force",0)))
	match meta.weapon:
		"disc":
			if meta.index==1:sim.add_ward(3.0,"disc"+str(slot),150)
		"cleaver":
			if not meta.has("mastery"):sim._splash(target,slot,6,0,true)
		"swords":
			if not meta.has("mastery") and meta.get("final_shot",false):sim.apply_status(target,"brand_judge")
		"scythe":sim.mark(target,false,2)
		"maul":sim._delay_enemy_cast(target,60)
		"hook":
			var enemy:Dictionary=sim.targets[target]
			sim.start_pull(target,slot,maxi(int(enemy.drag),sim.clock+300))
			if sim.has_method("_on_enemy_displaced"):sim._on_enemy_displaced(target)
		"flamer":sim.apply_status(target,"burn",3)
		"mortar":sim._splash(target,slot,7)
		"coil":
			sim.apply_status(target,"stasis",2)
			var next:int=sim._other(target)
			if next>=0:
				sim.hit(next,5,slot)
				sim.emit_vfx("arc","arc",slot,next,0,{"weapon":"coil","from_enemy":target,"scale":0.68})
		"venom","storm":
			if meta.has("mastery"):return
			for j in sim.targets.size():
				if sim._row(j)!=sim._row(target):continue
				if meta.weapon=="venom":sim.apply_status(j,"blight",2 if j==target else 1)
				else:sim.apply_status(j,"stasis",3)
		"blood":sim.heal_player(3,"weapon")
		"hex":sim.apply_status(target,"fragile")
		"silence":sim._delay_enemy_cast(target,65)
		"seasons":
			if meta.index%2==0:sim.apply_status(target,"frost",2)
			else:sim.apply_status(target,"burn")
		"markbow":sim.apply_status(target,"mark",1,250)
		"viper":sim.apply_status(target,"blight")
		"leech":
			if sim.targets[target].blood>0:sim.heal_player(4,"weapon")
		"repeater":sim.apply_status(target,"stasis")

static func guard(sim,dmg:float)->float:
	for slot in sim.thorn_guards.keys():
		var entry=sim.thorn_guards[slot]
		var expiry:int=int(entry.get("end",0)) if entry is Dictionary else int(entry)
		var charges:int=int(entry.get("charges",1)) if entry is Dictionary else 1
		if expiry<=sim.clock or charges<=0 or sim.locked_slots.get(slot,false):
			sim.thorn_guards.erase(slot)
			continue
		charges-=1
		if charges<=0:sim.thorn_guards.erase(slot)
		else:sim.thorn_guards[slot]={"end":expiry,"charges":charges}
		var dst:int=sim.victim()
		var id:=str(sim.effects[slot].weapon)
		var block:=5.0 if id=="mirror" else 6.0
		sim.blocked_total+=minf(dmg,block)
		var damage:=int(_power_for(sim,slot,id))
		sim.note("weapon",slot,dst,damage,LIST[id][1]+" · 反击")
		sim.hit(dst,damage,slot,null,0 if id=="mirror" else 6)
		if id=="mirror":sim.apply_status(dst,"frost",2)
		sim.emit_vfx("wave" if id=="mirror" else "slash","frost" if id=="mirror" else "blood",slot,dst,0,{"weapon":id,"scale":0.78})
		Evolution.trigger(sim,slot,dst,{"guard":true})
		return maxf(0.0,dmg-block)
	return dmg

# 图标、随身武器和出手轨迹共用轮廓。坐标以刃尖向右为基准。
static func draw_icon(canvas,id:String,p:Vector2,scale:float,angle:float):
	if not LIST.has(id):return
	Art.sprite(canvas,id,p,angle,54*scale)

static func draw_combat(canvas,sim,joints:Array,opts:Dictionary={}):
	var mounts:Dictionary=opts.get("arm_frames",{})
	var compact:=bool(opts.get("crowded",false))
	var mild:=bool(opts.get("mild_gore",false)) or int(opts.get("blood_level",2))<=0
	for slot in [0,1,4]:
		if not sim.effects.has(slot) or sim.locked_slots.get(slot,false):continue
		var id:=str(sim.effects[slot].get("weapon",""))
		if not LIST.has(id):continue
		var origin:Vector2=joints[slot]
		var elapsed:int=sim.clock-int(canvas.events.get("weapon_start"+str(slot),-1000))
		var thrown:=id=="disc" and elapsed>=0 and elapsed<82
		if slot==0 and opts.get("detached",false):continue
		if mounts.has(slot):
			Fusion.draw_mount(canvas,mounts[slot],origin,opts)
			origin=mounts[slot].mount
		elif not thrown:
			var fam:=family_of(id)
			var clock_sec:float=float(sim.clock)*0.01
			var phase:float=clock_sec*3.1+float(slot)*1.45
			var breath:float=sin(phase)
			# 错开底座器官核心区，确保主臂/副臂/背部挂件在实机中清晰可辨
			var slot_bias:=Vector2(28.0,-10.0) if slot==0 else (Vector2(28.0,6.0) if slot==1 else Vector2(-14.0,-56.0))
			var offset:=slot_bias+Vector2(0.0,breath*2.6)
			var turn:=-0.24+0.045*cos(phase)
			var scale_w:=1.24
			match fam:
				"冷兵器":
					turn=-0.34+0.055*breath
					offset=slot_bias+Vector2(2.0,-2.0+breath*2.4)
					scale_w=1.30
				"热武器":
					turn=-0.10+0.03*breath
					offset=slot_bias+Vector2(4.0,0.0+breath*1.8)
					scale_w=1.24
				"魔法":
					turn=-0.18+0.06*sin(phase*0.85)
					offset=slot_bias+Vector2(0.0,-8.0+breath*4.2)
					scale_w=1.26
				"飞剑":
					turn=-0.52+0.12*sin(phase*1.2)
					offset=slot_bias+Vector2(cos(phase)*4.0,-10.0+breath*4.5)
					scale_w=1.28
				"盾牌":
					turn=-0.06+0.03*breath
					offset=slot_bias+Vector2(6.0,2.0+breath*1.6)
					scale_w=1.32
				"弓弩":
					turn=-0.14+0.035*breath
					offset=slot_bias+Vector2(3.0,-2.0+breath*2.0)
					scale_w=1.28
			var fx:Dictionary=sim.effects[slot]
			var is_evo5:bool=int(fx.get("weapon_level",0))>=5 and fx.get("weapon_picks",{}).has("5")
			var amp:float=1.28 if is_evo5 else 1.0
			if elapsed>=0 and elapsed<36:
				# 通用 V2 三段式武器动力学：蓄力反拉(ant) -> 爆发过冲(stk) -> 阻尼回稳(rec)
				var u:float=clampf(float(elapsed)/36.0,0.0,1.0)
				var ant:float=sin(clampf(u/0.20,0.0,1.0)*PI) if u<0.20 else 0.0
				var stk:float=sin(clampf((u-0.14)/0.40,0.0,1.0)*PI) if (u>=0.14 and u<0.54) else 0.0
				var rec:float=sin(clampf((u-0.50)/0.50,0.0,1.0)*PI)*0.35 if u>=0.50 else 0.0
				match fam:
					"冷兵器":
						if id=="lance" or id=="hook":
							offset+=Vector2(-10.0*ant+28.0*stk-5.0*rec,-4.0*stk)*amp
							turn+=(-0.22*ant+0.16*stk)*amp
						else:
							turn+=(-0.46*ant+1.26*stk-0.22*rec)*amp
							offset+=Vector2(-8.0*ant+22.0*stk-4.0*rec,-12.0*stk)*amp
						scale_w*=1.0+0.14*stk*amp
					"热武器":
						offset+=Vector2(4.0*ant-16.0*stk+5.0*rec,-4.0*stk)*amp
						turn+=(-0.24*stk+0.08*rec)*amp
						scale_w*=1.0+0.10*stk*amp
					"弓弩":
						offset+=Vector2(-9.0*ant+15.0*stk-3.0*rec,-4.0*stk)*amp
						turn+=(-0.10*ant+0.08*stk)*amp
					"魔法":
						offset+=Vector2(-4.0*ant+12.0*stk,-8.0*ant-20.0*stk+4.0*rec)*amp
						turn+=(-0.18*ant+0.28*stk)*amp
						scale_w*=1.0+0.14*stk*amp
					"飞剑":
						turn+=(0.38*ant-0.98*stk+0.24*rec)*amp
						offset+=Vector2(-6.0*ant+18.0*stk,-10.0*stk)*amp
						scale_w*=1.0+0.12*stk*amp
					"盾牌":
						offset+=Vector2(-6.0*ant+24.0*stk-5.0*rec,-3.0*stk)*amp
						turn+=(-0.08*ant+0.12*stk)*amp
						scale_w*=1.0+0.12*stk*amp
			var wep_p:=origin+offset
			if canvas.has_method("glow"):
				canvas.glow(wep_p,30.0,Color(0.0,0.0,0.0,0.36),1.0)
			draw_icon(canvas,id,wep_p,scale_w,turn)
		if thrown and elapsed>=62:
			var end:Vector2=canvas.point(sim.victim())
			draw_icon(canvas,id,end.lerp(origin,(elapsed-62)/20.0),1.2,elapsed*0.35)
	if sim.get("mastery")!=null and not sim.mastery.timed.is_empty():
		InkFX.Trio.active(canvas,sim,opts.get("hero_mid",Vector2(295,514)),compact)
	# Keep each shot at its own launch point once it leaves a moving arm.
	var old_ports:Dictionary=canvas.events.get("flight_ports",{})
	var live_ports:Dictionary={}
	for row in sim.flights:
		if row.size()<5 or not (row[4] is Dictionary) or not row[4].has("weapon"):continue
		var m:Dictionary=row[4]
		if m.get("fixed",false) and not sim.active(row[1]):continue
		if m.get("cancelled",false) or (m.has("bound_unit") and not is_same(m.bound_unit,sim.targets[row[1]])):continue
		var id:=str(m.weapon)
		var duration:int=row[0]-m.start
		var from:Vector2=joints[row[2]]
		var to:Vector2=canvas.point(row[1] if sim.active(row[1]) else sim.victim())
		var elapsed:int=sim.clock-m.start
		var index:=int(m.get("wave",m.index))
		var elem:=shot_element(id,index)
		if m.get("shape","")=="orbit":
			InkFX.Trio.orbit(canvas,m,from,to,sim.clock,compact)
			continue
		if m.has("evolution"):
			var variant_elem:String=Evolution._evo_vfx(m.evolution)[1]
			if variant_elem!="steel":elem=variant_elem
			if m.origin>=0:from=canvas.point(m.origin)
			if m.orbit:
				var phase:float=minf(0,elapsed)*0.105+float(m.wave)*TAU/3.0
				var axis:=Vector2.from_angle(phase)
				var center:=from+Vector2(24,-16)
				from=center+axis*Vector2(74,50)
				if elapsed<0:
					if id=="disc":draw_icon(canvas,id,from,0.85,phase*2)
					else:Art.draw_projectile(canvas,id,family_of(id),index,from,phase+PI/2,elem,true,mild)
					continue
			elif elapsed<0:continue
		elif id=="disc" and m.index==1:
			if elapsed<34:continue
			from=canvas.point(m.turn)
			elapsed-=34
			duration-=34
		elif m.has("mastery"):
			if elapsed<0:continue
		elif m.index>0:
			var spacing:=14
			match id:
				"swords":spacing=10
				"gun":spacing=9
				"volley":spacing=4
				"scatter":spacing=2
				"mortar":spacing=24
			elapsed-=m.index*spacing
			duration-=m.index*spacing
			if elapsed<0:continue
		if opts.has("arm_frames") and not m.has("turn") and int(m.get("origin",-1))<0 and not m.get("orbit",false):
			var key:=[row[2],id,m.start,m.index,index,row[0]]
			var current:Vector2=mounts.get(row[2],{}).get("port",from)
			from=old_ports.get(key,current)
			live_ports[key]=from
		var t:=clampf(float(elapsed)/duration,0,1)
		if id in InkFX.IDS and not m.has("evolution"):
			InkFX.flight(canvas,InkFX.signature(m,sim.effects.get(row[2],{})),from,to,t,compact,opts.get("flash_on",true),opts.get("debris_on",true))
			continue
		var family:=family_of(id)
		var lift:float=-64.0
		match family:
			"飞剑":lift=-minf(92.0+24.0*m.index, maxf(36.0,minf(from.y,to.y)-184.0))
			"热武器":lift=-140.0 if id=="mortar" else 12.0*(m.index-1)
			"弓弩":lift=-38.0+24.0*m.index
			"冷兵器":lift=-54.0 if m.index==0 else 54.0
		if m.has("evolution"):lift=36.0+22.0*m.wave
		if m.has("turn"):lift=66.0
		var motion:=str(m.get("motion",""))
		if motion!="":
			lift=Ascension.lift(motion,index,lift)
			lift=clampf(lift,164.0-minf(from.y,to.y),670.0-maxf(from.y,to.y))
		var p:=from.lerp(to,t)+Vector2(0,lift*sin(PI*t))
		var angle:=(to-from+Vector2(0,lift*PI*cos(PI*t))).angle()
		if motion!="" and not compact and int(m.get("vfx_tier",0))>=5:
			var tint:Color=Ascension.Brush.PALETTE[elem] if not (mild and elem=="blood") else Color("91bcb4")
			Ascension.draw_trail(canvas,motion,p,angle,tint,t,index)
		if id=="disc":angle=sim.clock*0.35
		Art.draw_projectile(canvas,id,family,index,p,angle,elem,compact,mild)
	if opts.has("arm_frames"):canvas.events.flight_ports=live_ports
