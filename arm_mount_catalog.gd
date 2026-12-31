extends RefCounted
# 配方只定演出。槽位合法性、冷却和伤害仍由原战斗系统裁决。
const Registry=preload("res://organ_registry.gd")
const SOCKETS={
	0:"hardpoint",1:"graft",10:"hardpoint",11:"hardpoint",12:"hardpoint",13:"hardpoint",
	14:"wrap",15:"hardpoint",16:"hardpoint",17:"graft",38:"grip",39:"hardpoint",
	2:"clamp",3:"wrap",18:"graft",19:"wrap",20:"grip",21:"clamp",
	22:"clamp",40:"hardpoint",41:"graft",42:"graft",43:"clamp",44:"hardpoint"
}
const LABELS={"hardpoint":"硬点","graft":"移植","wrap":"缠握","grip":"握持","clamp":"夹持","levitate":"浮游"}
# 裁边后贴图上的归一化握点、主要有效端、姿态及候选标签。标签不产生状态。
const WEAPONS={
	"evo_magma_axe":[Vector2(.19,.52),Vector2(.91,.84),"重劈","heavy,break,burn"],
	"evo_flesh_maw":[Vector2(.17,.51),Vector2(.94,.48),"撕咬","edge,bleed,heal"],
	"evo_jellyfish":[Vector2(.25,.55),Vector2(.92,.46),"双发","arc,stasis,projectile"],
	"evo_ocular_rifle":[Vector2(.27,.56),Vector2(.95,.40),"三连射","rapid,blight,mark"],
	"evo_singularity":[Vector2(.86,.5),Vector2(.86,.5),"引力坍缩","field,delayed,curse"],
	"evo_ocular_reliquary":[Vector2(.23,.5),Vector2(.84,.5),"贯穿净化","pierce,blight,cleanse"],
	"evo_phase_rift":[Vector2(.5,.5),Vector2(.98,.5),"相位穿盾","pierce,shield_hunt,edge"],
	"evo_sacred_wheel":[Vector2(.49,.5),Vector2(.99,.5),"环刃","orbit,ward,mark"],
	"evo_superconduct_wall":[Vector2(.5,.5),Vector2(.5,.5),"偏转反击","guard,frost,retaliate"],
	"evo_carapace_shield":[Vector2(.5,.5),Vector2(.5,.56),"甲壳反噬","guard,blight,heal"],
	"evo_rail_crossbow":[Vector2(.26,.59),Vector2(.99,.5),"穿甲狙击","charged,pierce,stasis"],
	"evo_bonewing_bow":[Vector2(.69,.5),Vector2(.99,.5),"双矢","bleed,blight,heal,projectile"],
	"cleaver":[Vector2(0.18,0.44),Vector2(0.96,0.76),"横扫","edge,sweep,bleed"],
	"lance":[Vector2(0.18,0.50),Vector2(0.99,0.50),"贯刺","pierce,break,heavy"],
	"scythe":[Vector2(0.16,0.39),Vector2(0.92,0.77),"回旋","edge,reap,bleed"],
	"maul":[Vector2(0.17,0.51),Vector2(0.82,0.90),"蓄力","heavy,break,interrupt"],
	"twin":[Vector2(0.16,0.50),Vector2(0.97,0.50),"交替刺击","rapid,edge,bleed"],
	"hook":[Vector2(0.30,0.50),Vector2(0.97,0.50),"牵引","tether,pierce,break"],
	"gun":[Vector2(0.11,0.50),Vector2(0.97,0.50),"连射","rapid,projectile,break"],
	"scatter":[Vector2(0.26,0.59),Vector2(0.97,0.38),"扇射","projectile,fan,heavy"],
	"flamer":[Vector2(0.23,0.64),Vector2(0.98,0.40),"持续喷射","channel,burn,heat"],
	"mortar":[Vector2(0.19,0.53),Vector2(0.96,0.42),"高抛","projectile,delayed,break"],
	"rail":[Vector2(0.20,0.53),Vector2(0.98,0.43),"蓄力贯穿","charged,pierce,shield_hunt"],
	"coil":[Vector2(0.18,0.56),Vector2(0.98,0.48),"电弧","arc,stasis,ricochet"],
	"frost":[Vector2(0.22,0.50),Vector2(0.81,0.49),"举杖","frost,field,break"],
	"sun":[Vector2(0.21,0.50),Vector2(0.77,0.50),"法印展开","burn,consume,field"],
	"venom":[Vector2(0.19,0.50),Vector2(0.72,0.50),"提灯孵化","blight,parasite,deploy"],
	"blood":[Vector2(0.18,0.50),Vector2(0.97,0.50),"虹吸","bleed,heal,mark"],
	"hex":[Vector2(0.20,0.50),Vector2(0.61,0.50),"诅咒","mark,delayed,curse"],
	"storm":[Vector2(0.75,0.50),Vector2(0.75,0.50),"浮游","arc,stasis,field"],
	"swords":[Vector2(0.50,0.50),Vector2(0.98,0.50),"环绕","orbit,mark,projectile"],
	"split":[Vector2(0.50,0.50),Vector2(0.98,0.50),"交叉贯线","frost,burn,pierce"],
	"hunt":[Vector2(0.50,0.50),Vector2(0.98,0.50),"追猎","execute,marked,edge"],
	"halo":[Vector2(0.50,0.50),Vector2(0.50,0.50),"环绕护膜","guard,ward,orbit"],
	"silence":[Vector2(0.50,0.50),Vector2(0.98,0.50),"精准打断","interrupt,delayed,marked"],
	"seasons":[Vector2(0.50,0.50),Vector2(0.98,0.50),"交替","frost,burn,consume"],
	"disc":[Vector2(0.50,0.50),Vector2(0.50,0.50),"回旋脱手","return,edge,ward"],
	"tower":[Vector2(0.50,0.50),Vector2(0.50,0.50),"举盾","guard,ward,store_damage"],
	"thorn":[Vector2(0.50,0.50),Vector2(0.50,0.50),"格挡反刺","guard,bleed,retaliate"],
	"mirror":[Vector2(0.50,0.50),Vector2(0.50,0.50),"格挡折射","guard,frost,retaliate"],
	"ram":[Vector2(0.50,0.50),Vector2(0.98,0.50),"冲锋","guard,break,heavy"],
	"aegis":[Vector2(0.50,0.50),Vector2(0.50,0.50),"展盾","ward,cleanse,mark"],
	"markbow":[Vector2(0.56,0.50),Vector2(0.94,0.50),"蓄弦","marked,charged,projectile"],
	"viper":[Vector2(0.32,0.56),Vector2(0.98,0.43),"连弩","blight,projectile,consume"],
	"harpoon":[Vector2(0.27,0.59),Vector2(0.98,0.43),"蓄力重锚","tether,pierce,break"],
	"volley":[Vector2(0.52,0.50),Vector2(0.98,0.50),"扇射","rapid,projectile,rain"],
	"leech":[Vector2(0.55,0.50),Vector2(0.96,0.50),"虹吸","bleed,heal,projectile"],
	"repeater":[Vector2(0.29,0.55),Vector2(0.98,0.50),"连射","rapid,stasis,arc"],
}
# 末列留空的条目仅作排期，工坊不会宣称已激活。
const RECIPES={
	"0/cleaver":["F01","旋钻双刃","rotor"],
	"1/gun":["F02","螳镰铆枪","mantis"],
	"14/lance":["F03","肉藤贯枪","vine"],
	"14/cleaver":["F04","吞刃螺旋骨锥","auger"],
	"0/lance":["F05","同轴破城","bore"],
	"10/flamer":["F06","燃髓切削","torch"],
	"11/maul":["F07","震地液压","press"],
	"22/ram":["F08","蜕甲撞盾","carapace"],
	"19/repeater":["F09","神经雷轨","volt"],
	"21/aegis":["F10","圣瓷合壁","porcelain"],
	"12/rail":["F11","千瞳贯轨","optic"],
	"3/thorn":["F12","缠棘吞甲","briar"],
}
# 同一模型有多条弹道时按段序选端口，专属枪口由动作骨架直接提供。
const PORTS={
	"scatter":[Vector2(.97,.38),Vector2(.93,.38)],
	"evo_jellyfish":[Vector2(.92,.32),Vector2(.92,.60)],
	"gun":[Vector2(.97,.26),Vector2(.97,.50),Vector2(.94,.74)],
	"twin":[Vector2(.97,.23),Vector2(.97,.77)],
	"repeater":[Vector2(.98,.39),Vector2(.98,.64)],
	"volley":[Vector2(.91,.40),Vector2(.99,.50),Vector2(.94,.60)],
	"swords":[Vector2(.88,.24),Vector2(.99,.50),Vector2(.88,.76)],
	"split":[Vector2(.99,.24),Vector2(.99,.76)],
	"seasons":[Vector2(.99,.24),Vector2(.99,.76)]
}
const SHARED={"lance":"vine","cleaver":"auger"}

static func resolve(slot:int,part:int,id:String,rig:bool=true,disabled:String="")->Dictionary:
	if not SOCKETS.has(part) or not WEAPONS.has(id):return {}
	if slot not in [0,1,4] or Registry.slot_of(part)!=(0 if slot==4 else slot):return {}
	var row:Array=WEAPONS[id]
	var socket:String=SOCKETS[part]
	if id in ["evo_phase_rift","evo_sacred_wheel","evo_singularity","storm","swords","split","hunt","halo","silence","seasons"]:socket="levitate"
	var key:="%d/%s"%[part,id]
	var recipe:Array=RECIPES.get(key,["","",""])
	var visual:String=recipe[2]
	if visual=="" and part in [3,19]:visual=SHARED.get(id,"")
	var ready:=visual!="" and rig and slot in [0,1]
	return {"key":key,"socket":socket,"grip":row[0],"tip":row[1],"pose":row[2],"tags":row[3],
		"code":recipe[0],"title":recipe[1],"ready":ready,"visual":visual if ready and disabled!=key else ""}
