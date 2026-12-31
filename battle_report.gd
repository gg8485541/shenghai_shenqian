extends RefCounted

const SLOTS=["主臂","副臂","躯干","头部","背部","下肢","其他"]
const EXTERNAL=["heart","seed","mutation","env","well","relic_ichor","heart_frenzy","porcelain","spire_tide","reverse_surge","incubator"]
# Delayed effects may fire outside perform() or during another slot's action.
const SUPPORT_SLOT={"suture_needle":0,"tentacle":1,"alchemical_needle":1,"porcelain_buckler":1,"light_heal":3,"sucker":5,"sucker_ward":5}
var healing:=[0.0,0.0,0.0,0.0,0.0,0.0,0.0]
var wards:=[0.0,0.0,0.0,0.0,0.0,0.0,0.0]
var torn:=[0,0,0,0,0,0,0]
var recent:Array=[]
var fatal:Dictionary={}
var casting:=-1
var attack:=""
var lost:=0

func support(source:String,value:float,is_ward:bool):
	if value<=0 or source=="carry":return
	var idx:int=SUPPORT_SLOT.get(source,casting)
	if source in EXTERNAL or source.begins_with("borrow") or source.begins_with("mut_"):idx=-1
	if idx<0 or idx>=6:idx=6
	var bucket=wards if is_ward else healing
	bucket[idx]+=value

func wound(tick:int,before:int,after:int,source:String):
	if before<=0 or after>=before:return
	var item={"tick":tick,"loss":before-after,"before":before,"after":after,"source":source if source!="" else "敌方伤害"}
	lost+=before-after
	recent.push_front(item)
	if recent.size()>4:recent.pop_back()
	if after==0:fatal=item

func snapshot(f,place:String,retreat:bool=false)->Dictionary:
	var rows:Array=[]
	var direct:=0
	var sum_heal:=0.0
	var sum_ward:=0.0
	var breaks:=0
	for i in 7:
		var dmg:int=int(f.slot_dmg[i]) if i<6 else maxi(0,int(f.dealt)-direct)
		direct+=dmg
		sum_heal+=healing[i]
		sum_ward+=wards[i]
		breaks+=torn[i]
		rows.append({"name":f.slot_name(i) if i<6 else "联动与未归槽","damage":dmg,"heal":healing[i],"ward":wards[i],"breaks":torn[i]})
	var result={"place":place,"ticks":f.clock,"won":f.hp>0 and not retreat,"retreat":retreat,"hp":f.hp,"maximum":f.max_hp,
		"rows":rows,"damage":direct,"heal":sum_heal,"ward":sum_ward,"breaks":breaks,"lost":lost,
		"self":f.self_dmg_total,"recent":recent.duplicate(true),"fatal":{} if retreat or f.hp>0 else fatal.duplicate(),
		"pressure":f.pressure,"ready":f.pressure>=33 and f.vent_remaining()==0,"locked":f.room=="H" and f.boss_native_locked}
	if f.room=="H":
		var b_parts:Array=[f.limb_name(4),f.limb_name(5)]
		var b_broken:Array=[]
		if 4 in f.torn:b_broken.append(b_parts[0])
		if 5 in f.torn:b_broken.append(b_parts[1])
		result["boss_name"]=place
		result["boss_variant"]=str(f.boss_variant)
		result["boss_parts"]=b_parts
		result["boss_broken_parts"]=b_broken
		result["boss_locked_part"]=f.limb_name(f.side)
	result["tip"]=advice(result)
	return result

static func advice(r:Dictionary)->String:
	var source:String=r.fatal.get("source","")
	if r.retreat:return "主动撤离保留实物与样本。下次出发前可在整备身体中更换配装。"
	if "幼虫" in source:
		return "幼虫离囊后按空格放压清群。" if r.ready else "优先拆蛛皇步足，截断下一拨幼虫。放压至少需要 33% 压力。"
	if "接管" in source:return "造物主接管管路时，放压、破韧或借招都能触发倒灌。"
	if "嫁接反击" in source:return "集中攻击嫁接部位，击破后夺回主臂。放压也能削减嫁接耐久。"
	if "孢蚀" in source:return "孢蚀会削弱治疗和护膜。优先打断施加孢蚀的敌人，减少叠层。"
	if "灼烧" in source:return "灼烧会持续扣血。尝试带上提供护膜或治疗的器官。"
	if "合击" in source:return "看顶部合击提示，用 Tab 锁定提示中的目标，优先破拆。"
	if "反震" in source:return "棘壳完整时会反震。优先用高破韧部位拆壳，缩短反震时间。"
	if "亡语" in source:return "亡语在敌人死亡时触发。留意连续击杀，提前补充护膜。"
	if not r.won and r.locked:return "首领部位已经锁定。下次保留破韧手段，在它蓄力时打断。"
	if not r.won and r.ready:return "倒下时还可放压。下次压力达到 33% 后，可按空格提前攻击全排。"
	if not r.won:return "下次先锁定高威胁敌人。血量偏低时，岔路优先选恢复路线。"
	if r.hp*2<r.maximum:return "剩余生命不足一半。遇到补给岔路时优先恢复，再挑战精英。"
	if r.breaks==0:return "想收集器官时，用 Tab 锁定目标，优先击破它的甲壳。"
	return "破拆后可借用敌方招式。关闭自动接驳时，留意 E 键的倒计时。"

static func valid(r)->bool:
	if not r is Dictionary or not r.get("rows") is Array or r.rows.size()!=7:return false
	if not (r.get("won") is bool and r.get("retreat") is bool and r.get("place") is String and r.get("tip") is String):return false
	if not _numbers(r,["ticks","damage","heal","ward","breaks","self","lost"]):return false
	for row in r.rows:
		if not row is Dictionary or not row.get("name") is String or not _numbers(row,["damage","heal","ward","breaks"]):return false
	if r.has("boss_parts") and not (r.boss_parts is Array):return false
	if not r.get("fatal") is Dictionary or not r.get("recent") is Array or r.recent.size()>4:return false
	for item in r.recent:
		if not _valid_hit(item):return false
	return r.fatal.is_empty() or _valid_hit(r.fatal)

static func _numbers(record:Dictionary,keys:Array)->bool:
	for key in keys:
		if typeof(record.get(key)) not in [TYPE_INT,TYPE_FLOAT]:return false
	return true

static func _valid_hit(item)->bool:
	return item is Dictionary and item.get("source") is String and _numbers(item,["tick","before","after","loss"])

static func close_requested(event,buttons:Dictionary,pos:Vector2)->bool:
	if event is InputEventKey:return event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_R]
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		return buttons.get("close_review",Rect2()).has_point(pos) or not Rect2(96,70,1408,760).has_point(pos)
	return false

static func draw(c,r:Dictionary):
	c.buttons.clear()
	c.rect(0,0,1600,900,Color("020609d9"))
	c.cut(96,70,1408,760,Color("0c171eff"),c.G,18)
	var tone:Color=c.A if r.won else (c.H if r.retreat else c.R)
	c.txt("深 潜 战 报",145,140,37,c.H,0,true)
	c.fitted("%s   /   %s   ·   %.2f 秒"%[r.place,"获胜" if r.won else ("主动撤离" if r.retreat else "战败"),r.ticks*0.01],405,137,23,tone,800)
	var bp:Array=r.get("boss_parts",[]) if r.get("boss_parts") is Array else []
	if bp.size()>=2:
		var brk:Array=r.get("boss_broken_parts",[]) if r.get("boss_broken_parts") is Array else []
		var b_suffix:String=(" · 已破拆："+"、".join(brk)) if not brk.is_empty() else (" · 锁定："+str(r.get("boss_locked_part","")))
		c.fitted("首领部位：%s / %s%s"%[str(bp[0]),str(bp[1]),b_suffix],405,161,15,c.G,840)
	c.btn("close_review",1280,97,175,52,"关闭   Esc",c.P)
	c.ln(Vector2(145,168),Vector2(1455,168),c.BR,2)
	var stats=[["造成伤害",str(int(r.damage)),c.H],["有效治疗",str(int(r.heal)),c.A],["新增护膜","%.1f"%r.ward,c.A],["器官破拆","%d 次"%r.breaks,c.H],["受击失血",str(int(r.lost)),c.R],["主动自损",str(int(r["self"])),c.P]]
	for j in stats.size():
		var x=145+222*j
		c.txt(stats[j][0],x,209,18,c.G)
		c.txt(stats[j][1],x,252,32,stats[j][2])
	c.ln(Vector2(145,276),Vector2(1455,276),c.M)
	c.txt("部位贡献",145,320,24,c.H)
	for item in [["伤害",595],["治疗",691],["护膜",788],["破拆",880]]:
		c.txt(item[0],item[1],318,18,c.P,2)
	for i in 7:
		var row=r.rows[i]
		var y=362+i*45
		if i%2==0:c.rect(140,y-27,751,40,Color("192b33"))
		c.txt(SLOTS[i],153,y,17,c.G)
		c.fitted(row.name,210,y,19,c.P,161)
		c.gauge(385,y-13,121,7,float(row.damage)/maxf(1,r.damage),c.G if i==6 else c.H)
		for cell in [[row.damage,595],[row.heal,691],[row.ward,788],[row.breaks,880]]:
			var n:float=cell[0]
			var label="%.1f"%n if cell[1]==788 else str(int(n))
			c.txt(label if n>0 else "—",cell[1],y,18,c.A if n>0 else c.M,2)
	c.ln(Vector2(918,302),Vector2(918,656),c.M)
	c.txt("最近失血",952,320,24,c.H)
	if r.recent.is_empty():c.txt("本场没有受到生命伤害",952,379,19,c.P)
	for i in mini(4,r.recent.size()):
		var h=r.recent[i]
		var y=361+i*78
		var fatal=int(h.after)==0
		c.txt("%.2fs"%(h.tick*0.01),952,y,17,c.G)
		c.fitted(("致命  " if fatal else "")+h.source,1034,y,19,c.R if fatal else c.P,410)
		c.txt("生命  %d  →  %d"%[h.before,h.after],1034,y+29,17,c.P)
		c.txt("−%d"%h.loss,1444,y+29,19,c.R,2)
	c.fitted("治疗与护膜按施放时实际增量记录。借招、环境及未归槽效果计入其他，护膜不含上场结转。",146,683,17,Color("a4b6bd"),1305)
	c.cut(143,708,1314,82,Color("10292c"),c.M,8)
	c.txt("下一步",167,758,22,c.H)
	c.fitted(r.tip,290,758,21,c.P,1138)
