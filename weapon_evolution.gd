extends RefCounted
const Ascension:=preload("res://ascension_vfx.gd")
const Mastery:=preload("res://weapon_mastery.gd")
# 每型号依次为 +3 A/B 和 +5 A/B。选项包含名称、触发事件、目标模式和每段效果。
const TIERS:=[3,5]
# +10 changes the primary cast. It is never dispatched as an on-hit evolution.
const SPECIAL={
	"gun":[["转轮连射","六发连射，后半分火","第三次 · 过载加两发"],["聚束钉枪","前后排重钉，无后排减伤","蓄三次后 · 强化前钉"]],
	"cleaver":[["裂浪弧斩","横扫同排，最多三靶","第三次 · 逆向回锋"],["断骨重劈","集中斩击，流血三层增伤","第三次 · 斩杀返冷却"]],
	"volley":[["鸦影箭雨","天降箭矢，首击流血","第三次 · 雷鸦追落"],["幽鸦连射","集中连射，末箭标记","第三次 · 末箭穿盾"]],
	"venom":[["孢囊寄主","四孢汲取，三秒爆裂扩散","第三次 · 扩散至三敌"],["母孢孵化","保孢双噬，四孢遇血溃烂","第三次 · 强化双噬"]],
	"aegis":[["圣光护阵","三秒护阵，两次补膜净化","净化三层后 · 强护阵"],["净秽圣印","消耗已净化层数反击","累计净化三层后 · 圣裁刻印"]],
	"swords":[["万剑天坠","双波剑雨，最多三靶","三次出手 · 天剑归宗"],["裁决合剑","剑影合一，巨剑贯刺","两次有效清算后 · 天剑"]],
	"hunt":[["五剑蓄杀","每次存一剑，第五次齐射","第五次 · 血月合剑"],["绝命一剑","追低血，低于45%穿盾增伤","三次出手 · 血月处决"]],
	"seasons":[["冰火剑雨","六剑交替，四击可引毒火","三次出手 · 冰焰天幕"],["双极交锋","冰火夹击，四击可触发热爆","三次出手 · 冬夏终章"]]
}

static func tiers_for(id:String)->Array:
	return [3,5,10] if id in SPECIAL else TIERS
const OPTIONS:={
	"cleaver":[
		["横断筋膜","hit","row",{"bleed":1}],
		["刀背架势","hit","self",{"ward":4}],
		["断颈余势","kill","hunt",{"dmg":14,"bleed":2,"w_cdr":180}],
		["裂地回锋","cast","self",{"extra_shots":1}],
	],
	"lance":[
		["贯阵长刺","hit","rear",{"dmg":4}],
		["透骨钉","hit","target",{"fragile":1}],
		["碎壳连枪","shell","twin",{"dmg":6,"force":8,"w_cdr":140}],
		["阵前封喉","hit","row",{"delay":30}],
	],
	"scythe":[
		["血雾飞溅","hit","others",{"bleed":1}],
		["采血槽","hit","self",{"heal":2,"slot_cdr":50}],
		["割脉回响","bleed","twin",{"dmg":4,"bleed":1}],
		["血潮回护","hit","self",{"ward":5,"cleanse":1}],
	],
	"maul":[
		["震荡环","hit","row",{"force":7}],
		["蓄雷锤","hit","target",{"stasis":2}],
		["镇魂余音","hit","all",{"delay":25}],
		["破城余震","shell","row",{"dmg":7,"force":9,"w_cdr":120}],
	],
	"twin":[
		["暗手毒刃","hit","target",{"blight":2}],
		["剜心刃","hit","target",{"bleed":1}],
		["三重追刺","bleed","triple",{"dmg":3}],
		["交叉卸力","last","self",{"ward":5,"charge":5,"w_cdr":70}],
	],
	"hook":[
		["铁索带电","hit","target",{"stasis":2}],
		["扯裂伤口","hit","target",{"bleed":2}],
		["缠足绞索","hit","row",{"delay":40}],
		["沉锚拖击","hit","others",{"dmg":6,"force":10,"displace":1}],
	],
	"gun":[
		["热铆钉","hit","target",{"burn":2}],
		["落钉校准","last","target",{"mark":2,"slot_cdr":60}],
		["连排跳弹","last","bounce",{"dmg":5,"force":4}],
		["五联穿甲簇","cast","self",{"extra_shots":2,"pierce":1}],
	],
	"scatter":[
		["火砂迸射","hit","row",{"burn":1}],
		["锯齿弹丸","last","target",{"bleed":2}],
		["独头补射","last","hunt",{"dmg":7,"force":6}],
		["五弹铺排","cast","self",{"extra_shots":2}],
	],
	"flamer":[
		["余焰漫延","hit","row",{"burn":1}],
		["蓄热阀","hit","self",{"charge":9,"slot_cdr":50}],
		["回火爆燃","burn","row",{"dmg":8,"burn":2,"w_cdr":80}],
		["过热喷口","hit","target",{"burn":3,"force":8}],
	],
	"mortar":[
		["震爆弹片","hit","all",{"force":4}],
		["凝胶燃弹","hit","target",{"burn":2}],
		["子母弹","hit","others",{"dmg":5,"blight":1}],
		["双连重轰","cast","self",{"extra_shots":1}],
	],
	"rail":[
		["狙击信标","hit","target",{"mark":2}],
		["冰芯弹","hit","target",{"frost":2}],
		["越盾回波","shield","twin",{"dmg":5,"pierce":1}],
		["纵贯电轨","hit","others",{"dmg":7,"stasis":1,"pierce":1}],
	],
	"coil":[
		["电流回收","hit","self",{"charge":8,"slot_cdr":60}],
		["引雷针","hit","target",{"fragile":1}],
		["过载跳弧","hit","bounce",{"dmg":5,"stasis":1}],
		["雷笼锁身","hit","target",{"stasis":3,"w_cdr":90}],
	],
	"frost":[
		["寒气外溢","hit","row",{"frost":1}],
		["凝冰护手","cast","self",{"ward":4}],
		["冰核崩解","frost","target",{"dmg":10,"force":18,"w_cdr":100}],
		["极地封锁","hit","all",{"frost":1,"delay":15}],
	],
	"sun":[
		["日珥飞溅","hit","others",{"burn":1}],
		["引火刻印","cast","target",{"burn":1}],
		["灼心三耀","burn","triple",{"dmg":3}],
		["日冕复苏","burn","self",{"heal":4,"cleanse":1,"slot_cdr":80}],
	],
	"venom":[
		["腐蚀脓疮","hit","target",{"fragile":1}],
		["孢衣再生","hit","self",{"ward":3}],
		["孢爆连锁","blight","all",{"dmg":4,"blight":1}],
		["寄生吸取","hit","self",{"heal":3,"charge":6,"slot_cdr":60}],
	],
	"blood":[
		["血债刻痕","hit","target",{"bleed":2}],
		["杯中余血","hit","self",{"cleanse":1,"slot_cdr":60}],
		["濒危输血","low","self",{"heal":6,"ward":3}],
		["赤潮回流","hit","row",{"dmg":4,"bleed":1}],
	],
	"hex":[
		["咒印转写","hit","rear",{"fragile":1}],
		["迟滞咒","hit","target",{"delay":35}],
		["群体诅咒","hit","others",{"fragile":1}],
		["献祭回响","kill","all",{"dmg":9,"mark":3,"w_cdr":160}],
	],
	"storm":[
		["落雷穿透","hit","rear",{"stasis":2}],
		["避雷护膜","cast","self",{"ward":4}],
		["双雷贯穹","cast","self",{"extra_shots":1}],
		["暴风雷网","hit","others",{"dmg":3,"delay":30}],
	],
	"swords":[
		["起剑刻痕","hit","target",{"mark":2,"force":8}],
		["剑气护身","last","self",{"ward":4}],
		["剑阵余锋","last","hunt",{"dmg":10,"bleed":2}],
		["万剑分光","cast","self",{"extra_shots":2}],
	],
	"split":[
		["两仪交错","hit","target",{"frost":2}],
		["阳剑焚脉","last","target",{"burn":2}],
		["三才剑阵","cast","self",{"extra_shots":1}],
		["双极回旋","last","bounce",{"dmg":5,"fragile":1}],
	],
	"hunt":[
		["觅血剑尖","hit","target",{"bleed":2}],
		["狩猎回气","hit","self",{"charge":8}],
		["遗剑索命","kill","hunt",{"dmg":14,"pierce":1,"w_cdr":200}],
		["残月连斩","wounded","twin",{"dmg":5}],
	],
	"halo":[
		["剑轮积霜","hit","target",{"frost":2}],
		["破膜还刃","break","target",{"dmg":9,"w_cdr":120}],
		["绕身剑雨","cast","orbit",{"dmg":3}],
		["剑障续生","break","self",{"ward":7,"cleanse":1}],
	],
	"silence":[
		["消音裂口","hit","target",{"fragile":1}],
		["封喉冰针","hit","target",{"frost":2}],
		["群剑封咒","hit","others",{"delay":50}],
		["绝音追剑","casting","twin",{"dmg":5,"stasis":1,"w_cdr":150}],
	],
	"seasons":[
		["冬至长寒","hit","target",{"frost":2}],
		["余烬不熄","last","target",{"burn":2}],
		["三剑霜焰","cast","self",{"extra_shots":1}],
		["炎夏流火","last","all",{"dmg":5,"burn":2,"w_cdr":80}],
	],
	"disc":[
		["回旋弹射","hit","bounce",{"dmg":4,"bleed":1}],
		["齿刃裂口","hit","target",{"bleed":2}],
		["环身锯阵","last","orbit",{"dmg":3,"force":4}],
		["回收熔铸","last","self",{"ward":5,"charge":6}],
	],
	"tower":[
		["驻盾蓄压","cast","self",{"charge":10,"slot_cdr":70}],
		["碎盾余震","break","row",{"dmg":4,"force":6}],
		["堡垒反攻","break","all",{"dmg":5,"delay":20}],
		["重铸壁垒","break","self",{"ward":6}],
	],
	"thorn":[
		["棘毒反刺","guard","target",{"blight":2}],
		["格挡回气","guard","self",{"charge":12,"slot_cdr":80}],
		["荆棘暴雨","guard","all",{"dmg":4,"bleed":1}],
		["荆棘连壁","cast","self",{"guard_charges":1,"ward":3}],
	],
	"mirror":[
		["霜面扩散","guard","row",{"frost":1}],
		["双面冰镜","cast","self",{"guard_charges":1,"cleanse":2}],
		["折光反射","guard","bounce",{"dmg":6,"frost":1}],
		["寒镜凝结","guard","target",{"frost":4}],
	],
	"ram":[
		["震地冲撞","hit","row",{"force":6}],
		["甲片反冲","break","target",{"dmg":6,"force":5}],
		["裂甲冲锋","shell","target",{"dmg":8,"fragile":2,"w_cdr":100}],
		["破阵波","hit","others",{"dmg":4,"delay":25}],
	],
	"aegis":[
		["洗礼回春","clean","self",{"heal":4,"slot_cdr":90}],
		["圣光反照","break","row",{"dmg":4}],
		["净焰裁决","clean","all",{"dmg":5,"burn":1}],
		["纯白屏障","cast","self",{"ward":4,"cleanse":2}],
	],
	"markbow":[
		["锐眼穿甲","hit","target",{"force":10}],
		["猎手回气","hit","self",{"charge":7,"slot_cdr":60}],
		["群体照明","hit","others",{"mark":2}],
		["追标连矢","marked","triple",{"dmg":3}],
	],
	"viper":[
		["剧毒箭簇","hit","target",{"blight":2}],
		["倒钩撕裂","hit","target",{"bleed":2}],
		["毒液分叉","blight","bounce",{"dmg":5,"blight":2}],
		["腐甲贯穿","blight","target",{"dmg":9,"fragile":2,"pierce":1,"w_cdr":80}],
	],
	"harpoon":[
		["锚刺开裂","hit","target",{"bleed":1,"force":4}],
		["倒刺勾魂","hit","target",{"delay":30}],
		["巨鲸穿甲","shell","target",{"dmg":8,"force":18,"w_cdr":140}],
		["回收锁链","hit","self",{"charge":10,"ward":3}],
	],
	"volley":[
		["鸦羽淬毒","hit","target",{"blight":2}],
		["暗羽坠霜","hit","row",{"frost":1}],
		["鸦群齐袭","cast","self",{"extra_shots":2}],
		["首领猎杀","last","hunt",{"dmg":6,"mark":2}],
	],
	"leech":[
		["嗜血倒刺","hit","target",{"bleed":1}],
		["血浆凝甲","bleed","self",{"ward":5}],
		["赤羽回春","bleed","self",{"heal":4,"cleanse":1,"slot_cdr":70}],
		["血箭分裂","bleed","others",{"dmg":5,"bleed":1}],
	],
	"repeater":[
		["电鳗放电","last","row",{"stasis":1}],
		["双矢寒芯","hit","target",{"frost":2}],
		["四连雷矢","cast","self",{"extra_shots":2}],
		["追电穿心","last","target",{"dmg":6,"stasis":2,"w_cdr":60}],
	],
	"evo_magma_axe":[
		["熔渣飞溅","hit","row",{"burn":2}],
		["过热链锯","hit","target",{"force":12}],
		["炉芯轰燃","burn","row",{"dmg":9,"burn":2,"w_cdr":100}],
		["双旋断头","cast","self",{"extra_shots":1}],
	],
	"evo_flesh_maw":[
		["巨颚扯肉","hit","target",{"bleed":2}],
		["吞噬回血","hit","self",{"heal":4,"ward":4}],
		["血噬连咬","bleed","twin",{"dmg":6,"bleed":1}],
		["狂食沸血","kill","self",{"heal":6,"charge":12,"w_cdr":160}],
	],
	"evo_jellyfish":[
		["箱伞刺丝","hit","row",{"stasis":1}],
		["电浆回充","cast","self",{"charge":9,"slot_cdr":60}],
		["水母雷网","hit","bounce",{"dmg":6,"stasis":2}],
		["三联电浆","cast","self",{"extra_shots":1}],
	],
	"evo_ocular_rifle":[
		["复眼锁弱","hit","target",{"fragile":1}],
		["脓囊增殖","last","row",{"blight":1}],
		["五弹毒潮","cast","self",{"extra_shots":2}],
		["瞳群集火","marked","twin",{"dmg":6,"blight":1,"w_cdr":80}],
	],
	"evo_singularity":[
		["视界撕裂","hit","rear",{"fragile":1}],
		["引力拖曳","hit","row",{"delay":35}],
		["黑洞余震","hit","all",{"dmg":6,"delay":25}],
		["坍缩吞噬","kill","all",{"dmg":10,"w_cdr":160}],
	],
	"evo_ocular_reliquary":[
		["圣瞳净蚀","clean","all",{"dmg":6,"blight":1}],
		["神经菌丝","hit","target",{"fragile":1,"blight":2}],
		["多瞳孢爆","blight","all",{"dmg":5,"blight":1}],
		["圣膏回流","cast","self",{"ward":6,"heal":3,"slot_cdr":60}],
	],
	"evo_phase_rift":[
		["裂片追刺","hit","rear",{"dmg":6,"pierce":1}],
		["相位冷弧","hit","target",{"stasis":2}],
		["三段相位","cast","self",{"extra_shots":1,"pierce":1}],
		["越盾裂空","shield","twin",{"dmg":7,"pierce":1,"w_cdr":100}],
	],
	"evo_sacred_wheel":[
		["圣瓷飞片","hit","others",{"dmg":5}],
		["轮刃蓄护","cast","self",{"ward":5,"cleanse":1}],
		["审判剑环","last","orbit",{"dmg":4}],
		["五刃圣轮","cast","self",{"extra_shots":2}],
	],
	"evo_superconduct_wall":[
		["冷磁扩膜","cast","self",{"ward":5,"charge":8}],
		["超导双壁","cast","self",{"guard_charges":1,"cleanse":1}],
		["冰弧折返","guard","bounce",{"dmg":7,"frost":2}],
		["碎壁冻波","guard","all",{"dmg":6,"frost":2,"delay":25}],
	],
	"evo_carapace_shield":[
		["酸液喷溅","guard","row",{"blight":2}],
		["甲壳双颚","cast","self",{"guard_charges":1,"ward":4}],
		["吞噬反哺","guard","self",{"heal":5,"charge":10,"slot_cdr":70}],
		["巨口毒雨","guard","all",{"dmg":6,"blight":1,"bleed":1}],
	],
	"evo_rail_crossbow":[
		["磁轨破甲","hit","target",{"force":14,"pierce":1}],
		["过载充磁","cast","self",{"charge":10,"slot_cdr":70}],
		["穿盾重矢","shell","target",{"dmg":10,"force":18,"pierce":1,"w_cdr":120}],
		["雷轨贯阵","hit","others",{"dmg":7,"stasis":2,"pierce":1}],
	],
	"evo_bonewing_bow":[
		["骨翼毒羽","hit","row",{"blight":1}],
		["血筋凝膜","cast","self",{"ward":5,"heal":2}],
		["四矢骨雨","cast","self",{"extra_shots":2}],
		["嗜血群翼","bleed","others",{"dmg":6,"bleed":1,"blight":1}],
	],
}
const EVENTS:={
	"cast":"出手时","hit":"首击命中","last":"末段命中","guard":"格挡反击时",
	"break":"本武器护膜被击破","clean":"净化成功","kill":"首击击杀",
	"low":"首击时自身血量低于50%","wounded":"首击敌血低于35%",
	"shell":"首击目标仍有韧性","shield":"首击目标有护盾","casting":"首击目标在读条",
	"bleed":"首击已有流血","burn":"首击已有燃烧","frost":"首击已有霜冻",
	"blight":"首击已有孢蚀","marked":"首击已有标记",
}
const PATTERNS:={
	"target":"追击目标","self":"自身","row":"同排全体","others":"其余敌人",
	"rear":"追击后排","hunt":"追最低血比","all":"敌方全体","bounce":"最多弹射另两敌",
	"twin":"追击两次","triple":"追击三次","orbit":"环绕追击三次",
}
const UNITS:={
	"dmg":"%d伤","force":"%d破韧","pierce":"穿盾","delay":"延迟%.2f秒",
	"ward":"%s护膜3秒","heal":"回血%d","charge":"充压%d","cleanse":"净化%d层",
	"stasis":"麻痹%d","bleed":"流血%d","burn":"燃烧%d","frost":"霜冻%d",
	"blight":"孢蚀%d","mark":"标记%d秒","fragile":"易伤%d",
	"w_cdr":"武器CD−%.2f秒","slot_cdr":"本臂冷却−%.2f秒",
	"extra_shots":"攻击段数+%d","guard_charges":"格挡次数+%d","displace":"触发位移",
}

static func scale_from(quality:String,level:int)->float:
	var q:=float(Mastery.BONUS.get(quality,0.0))
	var n:=clampi(level,0,int(Mastery.LIMIT.get(quality,5)))
	return 1.0+0.12*q+0.08*float(mini(n,5))+0.04*float(clampi(n-5,0,5))+0.025*float(maxi(n-10,0))

static func scale_for(sim,slot:int)->float:
	var fx:Dictionary=sim.effects.get(slot,{})
	return scale_from(str(fx.get("weapon_quality","white")),int(fx.get("weapon_level",0)))

static func _active_specs(sim,slot:int)->Array:
	var out:Array=[]
	var fx:Dictionary=sim.effects.get(slot,{})
	if not fx.has("weapon_picks") or sim.locked_slots.get(slot,false):return out
	var id:=str(fx.get("weapon",""))
	var picks:=valid_picks(id,int(fx.get("weapon_level",0)),fx.weapon_picks)
	for key in picks:
		if key=="10":continue
		var spec:=option(id,int(key),picks[key])
		if not spec.is_empty():out.append(spec)
	return out

static func extra_shots(sim,slot:int)->int:
	var total:=0
	for spec in _active_specs(sim,slot):
		total+=int(spec[3].get("extra_shots",0))
	return total

static func pierce_main(sim,slot:int)->bool:
	for spec in _active_specs(sim,slot):
		if spec[1]=="cast" and spec[2]=="self" and spec[3].has("pierce"):return true
	return false

static func extra_guard_charges(sim,slot:int)->int:
	var total:=0
	for spec in _active_specs(sim,slot):
		total+=int(spec[3].get("guard_charges",0))
	return total

static func _apply_cdr(sim,slot:int,effect:Dictionary):
	if effect.has("w_cdr"):
		if sim.mastery.resolving.get("snapshot",{}).get("weapon","")=="cleaver" and sim.mastery.resolving.slot==slot:
			sim.mastery.refund(sim,sim.mastery.resolving,effect.w_cdr)
		else:sim.weapon_ready[slot]=maxi(sim.clock,int(sim.weapon_ready[slot])-int(effect.w_cdr))
	if effect.has("slot_cdr") and sim.slot_is_active_cast(slot) and sim.cd[slot]>0:
		sim.cd[slot]=maxi(0,int(sim.cd[slot])-int(effect.slot_cdr))

static func option(id:String,tier:int,choice:String)->Array:
	if tier==10 and id in SPECIAL and choice in ["a","b"]:return SPECIAL[id][0 if choice=="a" else 1]
	if not OPTIONS.has(id) or tier not in TIERS or choice not in ["a","b"]:return []
	return OPTIONS[id][TIERS.find(tier)*2+(1 if choice=="b" else 0)]

static func valid_picks(id:String,level:int,raw)->Dictionary:
	var result:={}
	if raw is Dictionary:
		for tier in tiers_for(id):
			var key:=str(tier)
			if level>=tier and not option(id,tier,str(raw.get(key,""))).is_empty():result[key]=raw[key]
	return result

static func names(id:String,picks:Dictionary)->String:
	var labels:=PackedStringArray()
	for tier in tiers_for(id):
		var spec:=option(id,tier,str(picks.get(str(tier),"")))
		if not spec.is_empty():labels.append(spec[0])
	return " · ".join(labels)

static func describe(spec:Array,scale:float=1.0)->String:
	var parts:=PackedStringArray()
	for key in spec[3]:
		var value:int=spec[3][key]
		if key in ["pierce","displace"]:parts.append(UNITS[key])
		elif key in ["delay","w_cdr","slot_cdr"]:parts.append(UNITS[key]%(value/100.0))
		elif key in ["dmg","force"]:parts.append(UNITS[key]%maxi(1,roundi(float(value)*scale)))
		elif key=="ward":
			var wv:=snappedf(float(value)*scale,0.5)
			parts.append(UNITS[key]%(str(int(wv)) if is_equal_approx(wv,round(wv)) else String.num(wv,1)))
		else:parts.append(UNITS[key]%value)
	return PATTERNS[spec[2]]+" · "+"、".join(parts)

# 在基础伤害和附带状态结算前记录条件，避免首击自己点火、自己引爆。
static func before_hit(sim,slot:int,i:int,meta:Dictionary):
	if meta.index!=0 or not sim.effects.get(slot,{}).has("weapon_picks"):return
	var u:Dictionary=sim.targets[i]
	meta.conditions={
		"hit":true,"low":sim.hp*2<sim.max_hp,"wounded":u.hp*100<u.maximum*35,
		"shell":u.shell>0,"shield":u.get("shield",0)>0 and u.get("shield_end",0)>sim.clock,
		"casting":u.get("windup",0)>0,"bleed":u.blood>0,"burn":u.burn>0,
		"frost":u.frost>0,"blight":u.blight>0,"marked":u.marked>sim.clock,
	}

static func after_hit(sim,slot:int,i:int,meta:Dictionary):
	if not sim.effects.get(slot,{}).has("weapon_picks"):return
	var events:Dictionary=meta.get("conditions",{})
	if meta.get("shape","") in ["sweep","chop"]:
		if not sim.active(i) and not meta.mastery.get("hunted",false):
			events.kill=true
			meta.mastery.hunted=true
	elif meta.index==0:events.kill=not sim.active(i)
	if meta.get("final_shot",false):events.last=true
	if meta.has("shape") and meta.weapon in ["volley","swords"]:meta.mastery.last_hit=i
	trigger(sim,slot,i,events)

static func broken(sim,sources:Array):
	for slot in [0,1,4]:
		var id:=str(sim.effects.get(slot,{}).get("weapon",""))
		if id!="" and id+str(slot) in sources:
			trigger(sim,slot,sim.victim(),{"break":true})

static func _evo_vfx(effect:Dictionary)->Array:
	var elem:="steel"
	if effect.has("frost"):elem="frost"
	elif effect.has("burn"):elem="fire"
	elif effect.has("stasis"):elem="arc"
	elif effect.has("blight"):elem="blight"
	elif effect.has("bleed"):elem="blood"
	elif effect.has("mark") or effect.has("cleanse") or effect.has("ward") or effect.has("heal"):elem="sacred"
	elif effect.has("fragile") or effect.has("delay"):elem="abyss"
	var arch:="impact"
	if effect.has("pierce") or effect.has("force"):arch="pierce"
	elif effect.has("stasis"):arch="arc"
	elif effect.has("burn") or effect.has("blight"):arch="burst"
	elif effect.has("frost"):arch="wave"
	elif effect.has("mark"):arch="beam"
	elif effect.has("bleed"):arch="slash"
	return [arch,elem]

static func trigger(sim,slot:int,i:int,events:Dictionary):
	var fx:Dictionary=sim.effects.get(slot,{})
	if not fx.has("weapon_picks") or sim.locked_slots.get(slot,false):return
	var id:=str(fx.get("weapon",""))
	var picks:=valid_picks(id,int(fx.get("weapon_level",0)),fx.weapon_picks)
	var sc:=scale_for(sim,slot)
	for key in picks:
		if key=="10":continue
		var spec:=option(id,int(key),picks[key])
		if not events.get(spec[1],false):continue
		var tier:=int(key)
		var motion:=Ascension.weapon_action(id,tier,picks[key])
		if spec[2]=="self":
			var effect:Dictionary=spec[3]
			if effect.has("heal"):sim.heal_player(effect.heal,"weapon")
			if effect.has("cleanse"):
				if sim.mastery.resolving.get("snapshot",{}).get("weapon","")=="aegis" and sim.mastery.resolving.slot==slot:
					sim.mastery.clean(sim,sim.mastery.resolving,effect.cleanse)
				else:sim._cleanse(effect.cleanse)
			if effect.has("charge"):sim._charge(effect.charge)
			# 再生层独立记账，不再次触发原盾碎裂。
			if effect.has("ward"):sim.add_ward(snappedf(float(effect.ward)*sc,0.5),"evolution_"+id+str(slot),300)
			_apply_cdr(sim,slot,effect)
			# 追加弹已经有实际弹道，只有真实获得防护时才亮盾。
			if not effect.has("extra_shots"):
				var ev_self:Array=_evo_vfx(effect)
				var style:="ward" if effect.has("ward") or effect.has("guard_charges") else "support"
				sim.emit_vfx(style,str(ev_self[1]),slot,-1,tier,{"evo":spec[0],"motion":motion,"weapon":id,"scale":0.66})
		elif not _launch(sim,slot,id,i,spec,tier,motion):continue
		else:_apply_cdr(sim,slot,spec[3])
		sim.note("branch",slot,i,0,"武器质变 · "+spec[0])

static func _targets(sim,i:int,mode:String)->Array:
	var live:=[]
	for j in sim.targets.size():
		if not sim.active(j):continue
		if mode in ["others","bounce"] and j==i:continue
		if mode=="row" and sim._row(i)!=sim._row(j):continue
		live.append(j)
	if live.is_empty():return []
	var first:int=i if i in live else live[0]
	match mode:
		"row","others","all":return live
		"rear":return [sim.rear() if sim.rear() in live else first]
		"bounce":return live.slice(0,2)
		"hunt":
			for j in live:
				var u:Dictionary=sim.targets[j]
				var best:Dictionary=sim.targets[first]
				if u.hp*best.maximum<best.hp*u.maximum:first=j
		"twin":return [first,first]
		"triple","orbit":return [first,first,first]
	return [first]

# 追加段独立排入飞行队列，既不创建自然出手事件，也不再触发武器本体或质变。
static func _launch(sim,slot:int,id:String,i:int,spec:Array,tier:int,motion:String)->bool:
	var mode:String=spec[2]
	var dest:=_targets(sim,i,mode)
	if id=="venom" and mode=="all" and sim.mastery.resolving.get("snapshot",{}).get("weapon","")=="venom":
		dest=dest.filter(func(j):return sim.targets[j].blight>0)
	for n in dest.size():
		var start:int=sim.clock+n*10
		var origin:=-1
		if mode=="bounce":
			origin=i if n==0 else dest[n-1]
			start=sim.clock+n*18
		if mode=="orbit":start=sim.clock+42+n*60
		var m:={"weapon":id,"evolution":spec[3],"motion":motion,"vfx_tier":tier,"start":start,"index":0,"origin":origin,
			"orbit":mode=="orbit","wave":n,"fixed":mode in ["row","all","others","bounce"]}
		var plan:Dictionary=sim.mastery.resolving
		if not plan.is_empty() and plan.slot==slot and id==plan.snapshot.weapon:
			m.mastery=plan
			m.root_action_id=plan.root_action_id
			m.origin_kind="legacy"
			m.event_id="%s:legacy:%d:%d"%[plan.root_action_id,tier,n]
		sim.flights.append([start+18,dest[n],slot,null,m])
	return not dest.is_empty()

static func resolve(sim,slot:int,i:int,effect:Dictionary,shot:Dictionary={}):
	var sc:=scale_for(sim,slot)
	if effect.has("dmg") or effect.has("force"):
		var d:int=maxi(1,roundi(float(effect.get("dmg",0))*sc)) if int(effect.get("dmg",0))>0 else 0
		var f:int=maxi(1,roundi(float(effect.get("force",0))*sc)) if int(effect.get("force",0))>0 else 0
		sim.hit(i,d,slot,null,f,effect.has("pierce"))
	if effect.has("delay"):sim._delay_enemy_cast(i,effect.delay)
	if effect.has("displace") and sim.has_method("_on_enemy_displaced"):sim._on_enemy_displaced(i)
	if effect.has("mark"):sim.apply_status(i,"mark",1,effect.mark*100)
	for status in ["bleed","burn","frost","blight","fragile","stasis"]:
		if effect.has(status):sim.apply_status(i,status,effect[status])
	var ev:Array=_evo_vfx(effect)
	if ev[1]=="steel" and shot.has("weapon"):
		ev[1]=sim.ArmWeapons.shot_element(shot.weapon,shot.get("wave",0))
	var meta:={"evo":true,"scale":0.66,"motion":shot.get("motion",""),"wave":shot.get("wave",0)}
	if shot.get("origin",-1)>=0:meta.from_enemy=shot.origin
	sim.emit_vfx(str(ev[0]),str(ev[1]),slot,i,int(shot.get("vfx_tier",5)),meta)
