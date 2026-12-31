extends RefCounted
# One instance per battle. Only the combat clock advances these states.
const HINTS={
	"volley":"5 羽唤鸦 8 秒，最多 3 只。专精后依血、霜、孢分工，破膜反击",
	"gun":"专精 · 六钉引爆，聚束每击双钉。破韧后异臂可追击 3 秒",
	"cleaver":"专精 · 三斩追加 24 破韧与易伤，破韧后异臂可追击 3 秒",
	"seasons":"同靶交替四击，A 三孢点燃，B 三霜或冻结热爆，均需火",
	"venom":"A 四孢汲取回血，B 保孢，末噬遇四孢流血触发溃烂",
	"aegis":"主膜每挡 4 点直击蓄一格，最多三格。破膜反震并重组",
	"swords":"清算回护 2 秒。搭配专精圣盾，碎盾放剑，A 分射 B 集中",
	"hunt":"专精 · 主剑击杀时回收 8 点压力"
}
const LIFE:=800
const INTERVAL:=150
const LIMIT:=3
const THRESHOLD:={"gun":6,"cleaver":3,"seasons":4}
const PAIRS={"cleaver":"gun","hunt":"volley","seasons":"venom","swords":"aegis"}
const COMBOS={
	"gun":["裂口钉爆","三斩裂甲后，同靶六钉齐爆追加 18 破韧"],
	"volley":["血引奔雷","主剑留印，伴飞鸦优先追击，首道雷伤翻倍"],
	"venom":["霜火催生","冰火四击后，灯笼主击同靶补 2 孢，A 可汲取"],
	"aegis":["剑瓷重铸","清算回护后，直击破盾重组量由 5 提至 10"]
}
const WINDOW:=400
var links:Dictionary={}
var counter=preload("res://weapon_counter.gd").new()

# One pending charge per pair. Both arms must remain equipped throughout.
func prime(sim,slot:int,j:int):
	var fx:Dictionary=sim.effects[slot]
	var id:String=PAIRS[fx.weapon]
	for other in [0,1,4]:
		var peer:Dictionary=sim.effects.get(other,{})
		if peer.get("weapon","")!=id or sim.locked_slots.get(other,false):continue
		if not sim.mastery.specialized(peer):continue
		links[id]={"slot":slot,"snapshot":fx.duplicate(true),"target":j,"unit":sim.targets[j] if j>=0 else null,
			"peer":{"slot":other,"snapshot":peer.duplicate(true)},"until_tick":sim.clock+WINDOW}
		return

func live(sim,e:Dictionary)->bool:
	return sim.clock<e.until_tick and valid(sim,e) and valid(sim,e.peer) and attached(sim,e) and (e.target<0 or sim.active(e.target))

func redeem(sim,id:String,slot:int,j:int,seat:=-1)->bool:
	if not links.has(id):return false
	var e:Dictionary=links[id]
	if e.target!=j or e.peer.slot!=slot or not live(sim,e):return false
	links.erase(id)
	show(sim,slot,j,id,COMBOS[id][0],seat)
	flashes.back().paired=true
	return true

var flock:Array=[]
var feathers:Dictionary={}
var marks:Array=[]
var flashes:Array=[]

func clear_wave():
	counter.clear()
	rotation=0
	arc_ready=0
	guard_end=0
	links.clear()
	flock.clear()
	feathers.clear()
	marks.clear()
	flashes.clear()

func valid(sim,entry:Dictionary)->bool:
	return not sim.locked_slots.get(entry.slot,false) and sim.effects.get(entry.slot,{})==entry.snapshot

func attached(sim,entry:Dictionary)->bool:
	if entry.has("host") and (entry.host>=sim.targets.size() or not is_same(entry.host_unit,sim.targets[entry.host])):return false
	return entry.target<0 or (entry.target<sim.targets.size() and is_same(entry.unit,sim.targets[entry.target]))

func show(sim,slot:int,j:int,kind:String,label:String,seat:=-1):
	if flashes.size()>=18:flashes.pop_front()
	flashes.append({"slot":slot,"target":j,"unit":sim.targets[j] if j>=0 else null,
		"kind":kind,"born":sim.clock,"seat":seat})
	if label!="":sim.note("branch",slot,j,0,label)

func gain_feather(sim,slot:int,fx:Dictionary):
	var s:Dictionary=feathers.get(slot,{})
	if s.get("snapshot",{})!=fx:
		s={"snapshot":fx.duplicate(true),"slot":slot,"points":0}
		feathers[slot]=s
	s.points+=1
	if s.points<5:return
	s.points=0
	var seat:=0
	if flock.size()==LIMIT:
		seat=flock.pop_front().seat
	else:
		var taken:={}
		for bird in flock:taken[bird.seat]=true
		while taken.has(seat):seat+=1
	if sim.clock>=guard_end or not has_familiar(sim):guard_end=0
	var adapt:bool=sim.mastery.specialized(fx)
	flock.append({"adapt":adapt,"role":"","life":LIFE,"used":false,"slot":slot,"snapshot":s.snapshot,"seat":seat,"born":sim.clock,
		"next":sim.clock+INTERVAL,"power":maxi(1,roundi(sim.ArmWeapons._power_for(sim,slot,"volley")*.14))})
	sim.note("branch",slot,-1,flock.size(),"雷鸦伴飞 · %d / 3"%flock.size())

func advance(sim):
	counter.advance(sim)
	for id in links.keys():
		if not live(sim,links[id]):links.erase(id)
	if flashes.is_empty() and marks.is_empty() and flock.is_empty() and feathers.is_empty():return
	for i in range(flashes.size()-1,-1,-1):
		var e:Dictionary=flashes[i]
		if sim.clock-e.born>=46 or not attached(sim,e):flashes.remove_at(i)
	for i in range(marks.size()-1,-1,-1):
		var m:Dictionary=marks[i]
		if sim.clock>=m.until_tick or not valid(sim,m) or not sim.active(m.target) or not attached(sim,m):marks.remove_at(i)
	for slot in feathers.keys():
		if not valid(sim,feathers[slot]):feathers.erase(slot)
	for i in range(flock.size()-1,-1,-1):
		var bird:Dictionary=flock[i]
		if sim.clock-bird.born>=bird.life or not valid(sim,bird):flock.remove_at(i)
	if sim.clock>=guard_end or not has_familiar(sim):guard_end=0
	for bird in flock:
		if sim.clock<bird.next:continue
		bird.next=sim.clock+INTERVAL
		strike(sim,bird)

const ROLES=["blood","arc","rot"]
const NAMES={"blood":"血鸦","arc":"雷鸦","rot":"腐鸦"}
var rotation:=0
var arc_ready:=0
var guard_end:=0

func has_familiar(sim)->bool:
	for b in flock:
		if b.adapt and sim.clock-b.born<b.life and valid(sim,b):return true
	return false

func recipient(sim,j:int)->int:
	var dst:=-1
	var best:=20
	for k in sim.targets.size():
		if k==j or not sim.active(k) or sim.targets[k].blight>=5:continue
		var score:int=sim.targets[k].blight+(0 if sim._row(k)==sim._row(j) else 6)
		if score<best:
			best=score
			dst=k
	return dst

func affinity(sim,j:int,role:String)->int:
	var t:Dictionary=sim.targets[j]
	match role:
		"blood":return t.blood*15
		"arc":
			if sim.is_frozen(j):return 120
			var frost:int=t.get("frost",0)
			return frost*20 if frost>=2 else 0
		"rot":return t.blight*24 if t.blight>0 and recipient(sim,j)>=0 else 0
	return 0

func prospective_role(sim)->int:
	var best:=-1
	var choice:=-1
	for step in 3:
		var i:=(rotation+step)%3
		var role:String=ROLES[i]
		var count:=0
		for peer in flock:
			if peer.role==role:count+=1
		for j in sim.targets.size():
			if not sim.active(j):continue
			var strength:=affinity(sim,j,role)
			if strength==0:continue
			# Population, focus, normalized stacks, then rotation.
			var score:=(3-count)*1000+(200 if sim.manual_focus and sim.focus==j else 0)+strength
			if score>best:
				best=score
				choice=i
	return choice

func specialize(sim,b:Dictionary):
	var choice:=prospective_role(sim)
	if choice<0:return
	b.role=ROLES[choice]
	rotation=(choice+1)%3
	sim.note("branch",b.slot,-1,0,NAMES[b.role]+"伴飞")

func prey(sim,role:String)->int:
	var dst:=-1
	if role=="":return dst
	for j in sim.targets.size():
		if not sim.active(j) or affinity(sim,j,role)==0:continue
		if sim.manual_focus and sim.focus==j:return j
		var t:Dictionary=sim.targets[j]
		if dst<0 or t.hp*sim.targets[dst].maximum<sim.targets[dst].hp*t.maximum:dst=j
	return dst

func strike(sim,b:Dictionary):
	var marked:int=links.get("volley",{}).get("target",-1)
	var paired:=marked>=0 and redeem(sim,"volley",b.slot,marked,b.seat)
	var guard:bool=not paired and b.adapt and sim.clock<guard_end
	if not paired and not guard and b.adapt and b.role=="":specialize(sim,b)
	var j:=marked if paired else prey(sim,b.role)
	var skill:String=b.role if j>=0 and not paired else ""
	if j<0:j=sim.mastery.weakest(sim)
	if j<0:return
	if guard:
		guard_end=0
		skill="guard"
	var prior:Dictionary=sim.mastery.resolving
	sim.mastery.resolving={"ember_used":true}
	var dst:=-1
	var label:=""
	var arcs:=[]
	if skill=="arc" and not b.used and sim.clock>=arc_ready and not sim.reaction_busy:
		for k in sim.targets.size():
			if k!=j and sim.active(k) and sim._row(k)==sim._row(j):arcs.append(k)
		b.used=true
		arc_ready=sim.clock+300
		sim._trigger_superconduct(j)
		label="雷鸦 · 超导"
	else:
		var hp:int=sim.targets[j].hp
		sim.hit(j,b.power*(2 if paired else 1),b.slot,null,6 if guard else 0)
		if guard:label="守墓反击"
		elif skill=="arc":skill=""
		elif skill=="blood" and not b.used and not sim.active(j):
			b.life+=INTERVAL
			b.used=true
			label="血鸦 · 续猎"
		elif skill=="rot" and not b.used and sim.targets[j].hp<hp:
			dst=recipient(sim,j)
			if dst>=0:
				sim.apply_status(dst,"blight",1)
				b.used=true
				label="腐鸦 · 传孢"
	sim.mastery.resolving=prior
	if paired:return
	show(sim,b.slot,j,"volley",label,b.seat)
	flashes.back().merge({"skill":skill,"dst":dst,"arcs":arcs,"birth":b.born})

func contact(sim,slot:int,j:int,m:Dictionary):
	if m.get("derived",false) or m.has("evolution") or sim.locked_slots.get(slot,false):return
	var id:String=m.weapon
	var fx:Dictionary=sim.effects.get(slot,{})
	if fx.get("weapon","")!=id:return
	if id=="volley":
		gain_feather(sim,slot,fx)
		return
	if not m.has("mastery"):return
	if id=="hunt" and not sim.active(j):
		var before:int=sim.pressure
		sim._charge(8)
		if sim.pressure>before:show(sim,slot,j,id,"收魂 · 充压")
		return
	if not sim.active(j):return
	var unit:Dictionary=sim.targets[j]
	if id=="hunt":prime(sim,slot,j)
	if id=="venom" and redeem(sim,id,slot,j):sim.apply_status(j,"blight",2)
	if id=="venom" and m.mastery.branch=="a" and unit.blight>=4 and sim.hp<sim.max_hp:
		if sim.heal_player(5.,"weapon")>0.:
			unit.blight-=3
			show(sim,slot,j,id,"孢衣汲取 · 消耗 3 层")
		return
	if id not in ["gun","seasons"]:return
	if not advance_mark(sim,slot,j,m):return
	if id=="gun":
		var paired:=redeem(sim,id,slot,j)
		if not paired:show(sim,slot,j,id,"六钉齐爆")
		var shell:int=unit.shell
		sim.hit(j,roundi(m.mastery.power*.56),slot,null,18 if paired else 0)
		if shell>0 and paired:counter.open(sim,slot,j)
	else:
		var a:Dictionary=m.mastery
		var ready:bool=unit.burn>0 and not sim.reaction_busy and not a.get("reacted",false)
		if ready and a.branch=="b" and (unit.get("frost",0)>=3 or sim.is_frozen(j)):
			a.reacted=true
			reaction(sim,slot,j,id,"thermal")
			sim._trigger_thermal_shock(j,slot)
		elif ready and a.branch=="a" and unit.blight>=3:
			a.reacted=true
			unit.burn-=1
			if unit.burn==0:unit.fire_end=0
			reaction(sim,slot,j,id,"toxic")
			sim._detonate_blight(j,slot,null)
		else:
			show(sim,slot,j,id,"冷热迸裂")
			sim.hit(j,roundi(a.power*.63),slot)
		if sim.active(j):prime(sim,slot,j)

func reaction(sim,slot:int,j:int,id:String,kind:String):
	show(sim,slot,j,id,"")
	flashes.back().reaction=kind

# Count the actual cut inside hit so fracture belongs to that hit, without
# a second zero-damage hit that could increment streaks or trigger thorns.
func cut_force(sim,slot:int,j:int)->int:
	if not advance_mark(sim,slot,j,{"weapon":"cleaver"}):return 0
	prime(sim,slot,j)
	show(sim,slot,j,"cleaver","三斩裂甲")
	sim.apply_status(j,"fragile",1,250)
	return 24

func advance_mark(sim,slot:int,j:int,m:Dictionary)->bool:
	var id:String=m.weapon
	var unit:Dictionary=sim.targets[j]
	var fx:Dictionary=sim.effects[slot]
	var mark:Dictionary={}
	for row in marks:
		if row.slot==slot and row.target==j and attached(sim,row) and valid(sim,row):
			mark=row
			break
	if mark.is_empty():
		mark={"slot":slot,"target":j,"unit":unit,"snapshot":fx.duplicate(true),"id":id,"count":0,"element":-1}
		marks.append(mark)
	if id=="seasons":
		var element:=int(m.element)%2
		if element==mark.element:return false
		mark.element=element
	mark.until_tick=sim.clock+900
	mark.count+=2 if id=="gun" and m.mastery.branch=="b" else 1
	if mark.count<THRESHOLD[id]:return false
	marks.erase(mark)
	return true

func broken(sim,sources:Array,guards:Array):
	if sim.hp<=0:return
	var forged:=false
	var fired:=false
	for a in sim.mastery.timed:
		if a.snapshot.weapon!="aegis" or a.source not in sources or a.get("reformed",false) or not valid(sim,a):continue
		var shattered:=false
		for part in guards:
			if part.broken and part.source==a.source and part.end_tick==a.born+300:shattered=true
		if not shattered:continue
		a.reformed=true
		if not fired:fired=counter.launch(sim,a)
		var paired:=redeem(sim,"aegis",a.slot,-1)
		forged=forged or paired
		if sim.add_ward(10. if paired else 5.,"afterglow"+str(a.slot),150)>0. and not paired:
			show(sim,a.slot,-1,"aegis","碎瓷重组")
	if fired or forged or not has_familiar(sim):return
	for source in sources:
		if not str(source).begins_with("afterglow"):
			guard_end=sim.clock+200
			break
