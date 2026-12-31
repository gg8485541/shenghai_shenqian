extends RefCounted

# Combat-clock only. No second weapon cast or evolution rolls on return hits.
const LIFE:=300
const STEP:=4.
var gaps:Dictionary={}
var shots:Array=[]

func clear():
	gaps.clear()
	shots.clear()

func ready(sim,entry:Dictionary)->bool:
	return sim.slot_active(entry.slot) and sim.mastery.traits.valid(sim,entry)

func mounted(sim,slot:int,id:String)->bool:
	var fx:Dictionary=sim.effects.get(slot,{})
	return fx.get("weapon","")==id and sim.slot_active(slot) and not sim.locked_slots.get(slot,false) and sim.mastery.specialized(fx)

func live(sim,e:Dictionary)->bool:
	return ready(sim,e) and sim.active(e.target) and sim.mastery.traits.attached(sim,e)

func open(sim,slot:int,j:int):
	if not sim.active(j) or sim.targets[j].shell>0:return
	var fx:Dictionary=sim.effects.get(slot,{})
	if fx.get("weapon","") not in ["gun","cleaver"] or not mounted(sim,slot,fx.weapon):return
	gaps[j]={"slot":slot,"snapshot":fx.duplicate(true),"unit":sim.targets[j],"target":j,"end":sim.clock+LIFE}
	sim.note("branch",slot,j,0,"破口 · 异臂接击")

func available(sim,j:int)->bool:
	return gaps.has(j) and sim.clock<gaps[j].end and live(sim,gaps[j]) and sim.targets[j].shell==0

func bonus(sim,slot:int,j:int,power:float)->int:
	if not available(sim,j) or gaps[j].slot==slot:return 0
	if sim.targets[j].get("shield",0)>0 and sim.targets[j].get("shield_end",0)>sim.clock:return 0
	gaps.erase(j)
	sim.mastery.traits.reaction(sim,slot,j,"cleaver","exploit")
	sim.note("branch",slot,j,0,"破口追击")
	return maxi(1,roundi(.30*power))

func bind(sim,a:Dictionary):
	a.stored=0.
	a.peer={}
	for k in [0,1,4]:
		if mounted(sim,k,"swords"):
			a.peer={"slot":k,"snapshot":sim.effects[k].duplicate(true)}
			break

func count(a:Dictionary)->int:
	return mini(3,floori((a.get("stored",0.)+.0001)/STEP))

func absorb(sim,parts:Array):
	if sim.hp<=0:return
	for part in parts:
		for a in sim.mastery.timed:
			if a.snapshot.weapon!="aegis" or a.source!=part.source or a.born+300!=part.end_tick:continue
			if not ready(sim,a) or a.get("reformed",false):continue
			var before:=count(a)
			a.stored=minf(12.,a.stored+part.amount)
			if count(a)>before:sim.note("branch",a.slot,-1,count(a),"圣盾蓄能")
			break

func launch(sim,a:Dictionary)->bool:
	var n:=count(a)
	if n==0:return false
	var first:int=sim.victim()
	if not sim.active(first):first=sim.mastery.weakest(sim)
	if first<0:return false
	if not available(sim,first):
		for j in sim.targets.size():
			if available(sim,j):
				first=j
				break
	var blades:bool=not a.peer.is_empty() and ready(sim,a.peer)
	var owner:Dictionary=a.peer if blades else a
	var fx:Dictionary=owner.snapshot
	var w:float=sim.ArmWeapons._power_for(sim,owner.slot,fx.weapon)
	var split:bool=blades and fx.weapon_picks["10"]=="a"
	var targets:Array=sim.ArmWeapons._spread(sim,first,false)
	for k in (n if blades else 1):
		var j:int=targets[k%targets.size()] if split else first
		shots.append({"slot":owner.slot,"snapshot":fx,"guard":{"slot":a.slot,"snapshot":a.snapshot},
			"unit":sim.targets[j],"target":j,"start":sim.clock,"end":sim.clock+34+k*9,
			"blade":blades,"index":k,"n":n,"power":w,"damage":maxi(1,roundi(w*(.23 if blades else .30*n)))})
	sim.note("branch",owner.slot,first,n,"碎盾飞剑" if blades else "圣盾反震")
	return true

func advance(sim):
	if gaps.is_empty() and shots.is_empty():return
	for j in gaps.keys():
		if not available(sim,j):gaps.erase(j)
	for k in range(shots.size()-1,-1,-1):
		var e:Dictionary=shots[k]
		if not live(sim,e) or not ready(sim,e.guard) or sim.hp<=0:
			shots.remove_at(k)
			continue
		if sim.clock<e.end:continue
		shots.remove_at(k)
		var prior:Dictionary=sim.mastery.resolving
		sim.mastery.resolving={"ember_used":true}
		var damage:int=e.damage+bonus(sim,e.slot,e.target,e.power)
		sim.hit(e.target,damage,e.slot,null,0 if e.blade else 4*e.n)
		sim.mastery.resolving=prior
		sim.mastery.traits.reaction(sim,e.slot,e.target,"aegis","pierce" if e.blade else "bash")

