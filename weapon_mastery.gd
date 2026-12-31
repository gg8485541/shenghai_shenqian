extends RefCounted
# Doc21 Phase 1. Selected specializations come from saved loadouts.
const LIMIT := {"white":5,"green":7,"blue":9,"purple":12,"gold":15,"crimson":15}
const BONUS := {"white":0.0,"green":0.5,"blue":1.0,"purple":2.0,"gold":2.5,"crimson":2.5}
const GUN := {
	"a":{"name":"转轮连射","count":6,"coeff":1.38,"force":20,"interval":8},
	"b":{"name":"聚束钉枪","count":2,"coeff":0.73,"force":24,"interval":16}
}
var pending:Array=[]
var progress:Dictionary={}
var serial:=0
var awakenings:Dictionary={}
var finale=preload("res://weapon_finale.gd").new()
var resolving:Dictionary={}
const Traits=preload("res://weapon_traits.gd")
var traits=Traits.new()
var timed:Array=[]
const TRIO=["venom","swords","aegis"]

static func level(fx:Dictionary)->int:
	return clampi(int(fx.get("weapon_level",0)),0,LIMIT.get(fx.get("weapon_quality","white"),5))

static func specialized(fx:Dictionary)->bool:
	var picks=fx.get("weapon_picks",{})
	return level(fx)>=10 and picks is Dictionary and picks.get("10","") in ["a","b"]

static func power(base:float,quality:String,lv:int,ward:bool)->float:
	var n:=clampi(lv,0,LIMIT.get(quality,5))
	var bonus:=float(BONUS.get(quality,0.0))+mini(5,n)+clampi(n-5,0,5)*0.5+maxi(n-10,0)*0.3
	return base+bonus*(0.5 if ward else 1.0)

func try_fire(sim,slot:int,i:int,w:float,extra:int,pierce:bool)->bool:
	var fx:Dictionary=sim.effects[slot]
	if not specialized(fx):return false
	var branch:=str(fx.weapon_picks["10"])
	var delayed:bool=fx.weapon=="gun" and branch=="b"
	var cfg:Dictionary=GUN[branch]
	var key:=str(slot)+":"+str(fx.weapon)
	var state:Dictionary=progress.get_or_add(key,{"count":0,"ready":0})
	var awake:=false
	if fx.weapon=="aegis":
		if state.get("snapshot",fx)!=fx:
			state={"count":0,"ready":0}
			progress[key]=state
		if not state.has("snapshot"):state.snapshot=fx.duplicate(true)
	if fx.weapon in ["hunt","seasons"]:
		if state.get("snapshot",{})!=fx:
			state={"snapshot":fx.duplicate(true),"count":0,"ready":0}
			progress[key]=state
		var storing:bool=fx.weapon=="hunt" and branch=="a"
		state.count+=1
		if state.count>=(5 if storing else 3) and sim.clock>=state.ready:
			state.count=0
			awake=level(fx)>=15
			if awake:state.ready=sim.clock+400
	elif fx.weapon=="aegis" or (fx.weapon=="swords" and branch=="b"):
		var required:=2 if fx.weapon=="swords" else 3
		var earned:int=state.get("purges",state.count) if fx.weapon=="aegis" and branch=="b" else state.count
		if level(fx)>=15 and earned>=required and sim.clock>=state.ready and (branch!="b" or sim.active(i)):
			awake=true
			state.ready=sim.clock+(450 if fx.weapon=="swords" else 500)
			if fx.weapon!="aegis" or branch=="a":state.count=0
			else:state.purges=0
	elif level(fx)>=15:
		if not delayed:state.count=mini(3,state.count+1)
		if state.count==3 and sim.clock>=state.ready:
			state.count=0
			state.ready=sim.clock+400
			awake=true
		if delayed:state.count=mini(3,state.count+1)
	if awake:awakenings[fx.weapon]=int(awakenings.get(fx.weapon,0))+1
	serial+=1
	var root:="%s:%s:%s"%[get_instance_id(),key,serial]
	var a:={"root_action_id":root,"slot":slot,"main":i,"other":-1,"branch":branch,
		"awake":awake,"pierce":pierce,"start":sim.clock,"power":w,"snapshot":fx.duplicate(true),
		"hits":0,"n":int(cfg.count)+extra,"interval":cfg.interval,"force":cfg.force}
	if awake and fx.weapon!="hunt":finale.add(sim,a)
	if fx.weapon!="gun":
		a.next=0
		a.seq=0
		a.bleeding={}
		a.extra=extra
		if fx.weapon=="hunt":
			var burst:bool=branch=="a" and state.count==0
			var target:int=sim.ArmWeapons._priority(sim,"hunt",i)
			a.main=target
			if awake:finale.add(sim,a)
			launch(sim,a,target,"reap" if branch=="b" else "stalk",sim.clock,42 if branch=="b" else 32,roundi(w*(1.6 if awake and branch=="b" else (1.2 if branch=="b" else 1.))),"shape",true)
			state.born=sim.clock
			state.burst=burst
			if burst:
				var n:=1 if awake else 5
				for k in n:
					launch(sim,a,target,"blood_moon" if awake else "fang",sim.clock+35+k*5,45 if awake else 27,portion(roundi(w*(2.6 if awake else 1.8)),k,n),"awake" if awake else "echo")
		elif fx.weapon=="seasons":
			var rain_mode:=branch=="a"
			var n: int=(6 if rain_mode else 2)+extra
			var targets:Array=sim.ArmWeapons._spread(sim,i,false)
			var total:=roundi(w*(1.32 if rain_mode else 1.55))
			a.n=n
			for k in n:
				# With two targets, handing out odd/even indices would split all fire from all frost.
				var lane:int=[0,1,1,0][(k+state.get("offset",0))%4] if targets.size()==2 else k%mini(3,targets.size())
				var j:int=targets[lane] if rain_mode else i
				launch(sim,a,j,"tempest" if rain_mode else "cross",sim.clock+k*(6 if rain_mode else 4),38 if rain_mode else 42,portion(total,k,n),"shape",k==n-1)
			if rain_mode and targets.size()==2:state.offset=(state.get("offset",0)+n)%4
			if awake:
				for k in 2:
					launch(sim,a,i,"solstice",sim.clock+48+12*k,32,roundi(w*.42),"awake").element=k
		elif fx.weapon in TRIO:
			a.state=state
			match fx.weapon:
				"venom":launch(sim,a,i,"pod" if branch=="a" else "hatch",sim.clock,39,roundi(w*(0.95 if branch=="a" else 0.85)),"shape",true)
				"swords":swords(sim,a)
				"aegis":shield(sim,a)
		elif fx.weapon=="cleaver":blade(sim,a)
		elif branch=="a":rain(sim,a)
		else:
			a.n=4+extra
			a.interval=11
			pending.append(a)
			step(sim)
		return true
	if branch=="a":
		a.n+=2 if awake else 0
		a.total=roundi(w*(1.75 if awake else float(cfg.coeff)))
		a.other=sim._other(i,true)
	else:
		# Extra piercing nails split each of the two payloads.
		a.force+=8 if awake else 0
		a.total=roundi(w*(float(cfg.coeff)+(0.55 if awake else 0.0)))
		a.interval=8 if extra>0 else cfg.interval
		for j in sim.targets.size():
			if j!=i and sim.active(j) and sim._row(i)==0 and sim._row(j)==1:
				a.other=j
				break
		a.second=roundi(w*float(cfg.coeff))
		a.fallback=roundi(w*float(cfg.coeff)*0.7)
	a.next=0
	pending.append(a)
	step(sim)
	return true

static func portion(total:int,k:int,n:int)->int:
	return roundi(float(total)*(k+1)/n)-roundi(float(total)*k/n)

func step(sim):
	for idx in range(pending.size()-1,-1,-1):
		var a:Dictionary=pending[idx]
		if sim.locked_slots.get(a.slot,false) or sim.effects.get(a.slot,{})!=a.snapshot:
			pending.remove_at(idx)
			continue
		while a.next<a.n and sim.clock>=a.start+a.next*a.interval:
			var k:int=a.next
			if a.snapshot.weapon=="volley":
				rapid(sim,a,k)
				a.next+=1
				continue
			var half:int=int(a.n/2)
			var secondary:bool=k>=half
			if secondary and a.branch=="b" and not sim.active(a.other) and sim._row(a.main)==0:
				for candidate in sim.targets.size():
					if candidate!=a.main and sim.active(candidate) and sim._row(candidate)==1:
						a.other=candidate
						break
			var j:int=a.other if secondary and sim.active(a.other) else a.main
			if not sim.active(j):j=sim.victim()
			if not sim.active(j):
				a.next=a.n
				break
			var dmg:=portion(a.total,k,a.n)
			var force:=portion(a.force,k,a.n)
			if a.branch=="b":
				var payload:int=a.second if j==a.other else a.fallback
				dmg=portion(payload if secondary else a.total,k%half,half)
				force=portion(12 if secondary else a.force-12,k%half,half)
			var meta:={"weapon":"gun","start":a.start+k*a.interval,"index":k,"dmg":dmg,
				"force":force,"bypass":a.pierce,"fixed":true,"mastery":a,"final_shot":k==a.n-1,
				"root_action_id":a.root_action_id,"event_id":a.root_action_id+":"+str(k),
				"origin_kind":"shape" if k else "primary"}
			sim.flights.append([meta.start+22,j,a.slot,null,meta])
			a.next+=1
		if a.next==a.n:pending.remove_at(idx)

func launch(sim,a:Dictionary,j:int,shape:String,start:int,duration:int,dmg:int,kind:String="shape",last:=false)->Dictionary:
	var k:int=a.seq
	a.seq+=1
	var m:={"mastery":a,"weapon":a.snapshot.weapon,"shape":shape,"start":start,"index":k,
		"force":0,"dmg":dmg,"fixed":true,"final_shot":last,"root_action_id":a.root_action_id,
		"event_id":a.root_action_id+":"+str(k),"origin_kind":kind if k or kind!="shape" else "primary",
		"derived":kind in ["awake","legacy","echo"]}
	if m.weapon in TRIO or m.weapon in ["hunt","seasons"]:m.bound_unit=sim.targets[j]
	if m.weapon=="seasons":m.element=k
	sim.flights.append([start+duration,j,a.slot,null,m])
	return m

func blade(sim,a:Dictionary):
	var w:float=a.power
	var row:=[a.main]
	var heavy:bool=a.branch=="b"
	if not heavy:
		for j in sim.targets.size():
			if j!=a.main and sim.active(j) and sim._row(j)==sim._row(a.main):row.append(j)
			if row.size()==3:break
	a.refunded=0
	a.base_cd=sim.ArmWeapons.cooldown_cs("cleaver")
	for k in row.size():
		if heavy:
			var m:=launch(sim,a,row[k],"chop",a.start,45,roundi(w*(2.2 if a.awake else 1.65)),"shape",true)
			m.force=14
		else:
			launch(sim,a,row[k],"sweep",a.start+5*k,22,roundi(w*(1.15 if k==0 else 0.55)),"shape",k==row.size()-1)
			if a.awake:launch(sim,a,row[k],"return",a.start+32+4*k,19,roundi(w*0.35),"awake")
	if a.extra>0:
		launch(sim,a,a.main,"return",a.start+(48 if heavy else 24),19,roundi(w*0.70),"legacy")

func refund(sim,a:Dictionary,amount:int):
	var delta:=mini(amount,roundi(a.base_cd*0.4)-int(a.refunded))
	a.refunded+=delta
	sim.weapon_ready[a.slot]=maxi(maxi(sim.clock,a.start+roundi(a.base_cd*0.4)),sim.weapon_ready[a.slot]-delta)

func weakest(sim,skip:=-1)->int:
	var best:=-1
	for j in sim.targets.size():
		if not sim.active(j) or j==skip:continue
		var t:Dictionary=sim.targets[j]
		if best<0 or t.hp*sim.targets[best].maximum<sim.targets[best].hp*t.maximum:best=j
	return best

func rain(sim,a:Dictionary):
	var live:=[a.main]
	for j in sim.targets.size():
		if j!=a.main and sim.active(j):live.append(j)
	var n:=mini(5,live.size()*3)
	var budget:=0.0
	var arrows:=[]
	for k in n:
		var prev:=roundi(budget)
		budget+=a.power*0.38*(0.65 if k>=live.size() else 1.0)
		arrows.append(launch(sim,a,live[k%live.size()],"rain",a.start+k*7,38,roundi(budget)-prev,"shape",k==n-1))
	# Pair two falling feathers with the leading arrow. Front-load its damage
	# without adding impacts, status rolls or changing the action total.
	if a.extra>0:
		for k in [n-1,n-2]:
			arrows[k].dmg-=1
			arrows[0].dmg+=1
	if a.awake:
		var first:=weakest(sim)
		for j in [first,weakest(sim,first)]:
			if j>=0:launch(sim,a,j,"raven",a.start+a.seq*7,41,roundi(a.power*0.35),"awake")

func rapid(sim,a:Dictionary,k:int):
	if not sim.active(a.main):a.hunting=true
	var j:int=weakest(sim) if a.get("hunting",false) else sim.victim()
	if not sim.active(j):
		a.next=a.n-1
		return
	a.main=j
	var last:bool=k==a.n-1
	var heavy:bool=last and a.awake
	# Two light arrows share one normal payload. Keep the finisher intact.
	var dmg:=roundi(a.power*(0.85 if heavy else 0.34))
	if not last:
		var total:=roundi(a.power*1.02)
		if a.extra>0:
			var light:=roundi(a.power*0.34)
			dmg=portion(light,k-3,2) if k>=3 else portion(total-light,k,3)
		else:dmg=portion(total,k,3)
	var m:=launch(sim,a,j,"hunter",a.start+k*a.interval,23,dmg,"shape",last)
	m.bypass=heavy

func bonus(sim,j:int,m:Dictionary)->int:
	var a:Dictionary=m.mastery
	if m.shape=="reap" and sim.targets[j].hp*100<sim.targets[j].maximum*45:
		m.bypass=true
	var bleed:int=sim.targets[j].blood
	if m.shape=="sweep" and j==a.main and bleed>0:return roundi(a.power*1.30)-m.dmg
	if m.shape=="chop" and bleed>=3:return roundi(a.power*(2.45 if a.awake else 1.90))-m.dmg
	return 0

func after(sim,j:int,m:Dictionary,wounded:bool):
	var a:Dictionary=m.mastery
	match m.shape:
		"pod","hatch":
			if sim.active(j):sim.apply_status(j,"blight",2 if m.shape=="pod" else 1)
			a.born=sim.clock
			a.unit=sim.targets[j]
			a.stage=0
			if m.shape=="hatch":
				for idx in range(sim.flights.size()-1,-1,-1):
					var row=sim.flights[idx]
					if row[2]==a.slot and row.size()>4 and row[4] is Dictionary and row[4].get("shape","")=="bite":
						row[4].cancelled=true
				for old in timed.duplicate():
					if old.slot==a.slot and old.snapshot.weapon=="venom" and old.branch=="b":timed.erase(old)
			timed.append(a)
		"bite":
			if m.final_shot and sim.active(j):
				sim.apply_status(j,"blight",1)
				if wounded and (a.awake or sim.targets[j].blight>=4) and sim.targets[j].blood>0 and not sim.reaction_busy:
					sim._trigger_fester_rot(j,true)
					traits.reaction(sim,a.slot,j,"venom","brood")
		"seal":
			if a.awake:sim.apply_status(j,"brand_judge")
		"orbit","union":
			if m.final_shot and sim.active(j):
				var u:Dictionary=sim.targets[j]
				sim.apply_status(j,"brand_judge",1,270 if m.shape=="union" else 350)
				u.sword_guard={"slot":a.slot,"snapshot":a.snapshot}
				if m.shape=="union":u.judge_owner={"key":str(a.slot)+":swords","slot":a.slot,"snapshot":a.snapshot}
		"chop":
			if a.awake and not sim.active(j):refund(sim,a,roundi(a.base_cd*0.20))
		"rain":
			if sim.active(j) and not a.bleeding.has(j):
				a.bleeding[j]=true
				sim.apply_status(j,"bleed",1)
		"hunter":
			if not m.final_shot:return
			if sim.active(j):sim.apply_status(j,"mark",1,200)
			elif a.awake:
				var dst:=weakest(sim)
				if dst>=0:launch(sim,a,dst,"pursuit",sim.clock,23,roundi(a.power*0.30),"echo")

func judged(sim,u:Dictionary):
	var guard:Dictionary=u.get("sword_guard",{})
	u.erase("sword_guard")
	if not guard.is_empty() and traits.valid(sim,guard) and sim.add_ward(4.,"judgment"+str(guard.slot),200)>0.:
		traits.prime(sim,guard.slot,-1)
		traits.show(sim,guard.slot,-1,"swords","清算回护")
	var owner:Dictionary=u.get("judge_owner",{})
	u.erase("judge_owner")
	if owner.is_empty() or not progress.has(owner.key):return
	if sim.effects.get(owner.slot,{})!=owner.snapshot or sim.locked_slots.get(owner.slot,false):return
	var state:Dictionary=progress[owner.key]
	state.count=mini(2,state.count+1)

func swords(sim,a:Dictionary):
	if a.branch=="b":
		var total:=roundi(a.power*(2.1 if a.awake else 1.6))
		var share:=roundi(a.power*0.12)
		for k in a.extra:launch(sim,a,a.main,"splinter",a.start+k*9,34,share)
		launch(sim,a,a.main,"union",a.start,61,total-share*a.extra,"shape",true)
		return
	var live:=[a.main]
	for j in sim.targets.size():
		if j!=a.main and sim.active(j):live.append(j)
		if live.size()==3:break
	var base:int=6+a.extra
	var count:=base+(2 if a.awake else 0)
	var budget:=roundi(a.power*1.20)
	a.n=count
	for k in count:
		var last:=k==count-1
		var target:int=a.main if last else live[k%live.size()]
		var damage:=portion(budget,k,base) if k<base else portion(roundi(a.power*0.46),k-base,2)
		var delay:=k*5+(20 if k>=int(count/2) else 0)
		launch(sim,a,target,"orbit",a.start+delay,32,damage,"shape",last)

func clean(sim,a:Dictionary,layers:int):
	for k in layers:
		if not sim._cleanse(1):break
		a.state.count=mini(3,a.state.count+1)
		if a.branch=="b" and level(a.snapshot)>=15:a.state.purges=mini(3,a.state.get("purges",0)+1)
		a.purged+=1

func shield(sim,a:Dictionary):
	var field:bool=a.branch=="a"
	var marks:int=a.state.count if not field and sim.active(a.main) else 0
	if marks>0 or (not field and a.awake):
		a.state.count=0
		var damage:=roundi(a.power*(marks*0.25+(0.45 if a.awake else 0.0)))
		launch(sim,a,a.main,"seal",a.start+14,30,damage,"echo",true)
	a.purged=0
	a.born=sim.clock
	a.stage=0
	a.source="aegis"+str(a.slot)
	traits.counter.bind(sim,a)
	var amount:=10 if field else 11
	sim.add_ward(amount+(4 if field and a.awake else 0),a.source,300)
	clean(sim,a,3 if field and a.awake else 2)
	resolving=a
	sim.ArmWeapons.Evolution.trigger(sim,a.slot,a.main,{"cast":true})
	if a.purged>0:sim.ArmWeapons.Evolution.trigger(sim,a.slot,a.main,{"clean":true})
	resolving={}
	timed.append(a)
	pulse(sim,a,"halo",-1)

func pulse(sim,a:Dictionary,shape:String,target:int):
	var meta:={"weapon":a.snapshot.weapon,"shape":shape,"mastery":a,"index":a.stage,"final_shot":true}
	var ink:=preload("res://weapon_ink.gd").signature(meta,a.snapshot)
	sim.emit_vfx("ward" if target<0 else "burst","sacred" if target<0 else "blight",a.slot,target,0,{"weapon":meta.weapon,"ink":ink})

func advance(sim):
	for idx in range(timed.size()-1,-1,-1):
		var a:Dictionary=timed[idx]
		if sim.locked_slots.get(a.slot,false) or sim.effects.get(a.slot,{})!=a.snapshot:
			timed.remove_at(idx)
			continue
		var age:int=sim.clock-a.born
		if a.snapshot.weapon=="aegis":
			while a.branch=="a" and a.stage<2 and age>=(a.stage+1)*100 and age<300:
				a.stage+=1
				var before:int=a.purged
				clean(sim,a,1)
				if before==0 and a.purged>0:
					resolving=a
					sim.ArmWeapons.Evolution.trigger(sim,a.slot,sim.victim(),{"clean":true})
					resolving={}
				sim.add_ward(2,"pulse_"+a.source,300-age,0.0,false)
				pulse(sim,a,"pulse",-1)
			if age>=300:timed.remove_at(idx)
			continue
		var j:int=a.main
		var alive:bool=sim.active(j) and is_same(sim.targets[j],a.unit)
		if a.branch=="a":
			if alive and age<300:continue
			timed.remove_at(idx)
			if alive:
				launch(sim,a,j,"rupture",sim.clock,0,roundi(a.power*0.35),"echo")
			var spread:=3 if a.awake else 2
			for dst in sim.targets.size():
				if dst==j or not sim.active(dst):continue
				var old:int=sim.targets[dst].blight
				sim.apply_status(dst,"blight",1)
				if sim.targets[dst].blight>old and j<sim.targets.size() and is_same(sim.targets[j],a.unit):
					traits.reaction(sim,a.slot,dst,"venom","spread")
					traits.flashes.back().host=j
					traits.flashes.back().host_unit=a.unit
				pulse(sim,a,"spore",dst)
				spread-=1
				if spread==0:break
		else:
			if not alive:j=weakest(sim)
			if j<0:
				timed.remove_at(idx)
				continue
			while a.stage<2 and age>=80+a.stage*120:
				var at:int=a.born+80+a.stage*120
				a.stage+=1
				launch(sim,a,j,"bite",at,32,roundi(a.power*(0.55 if a.awake else 0.35)),"echo",a.stage==2)
			if age>=240:timed.remove_at(idx)

