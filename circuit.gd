extends RefCounted
# Time in centiseconds. Slot order: main, off, torso, head, back, legs.
signal pulse(kind, src, dst, value, message)
const NAMES=["暴胀肉钻臂","血镰螳臂","折跃锯齿盾","贪食触手群","双联高压锅炉","寄生母巢胸腔","复眼狙击颅冠","六联发条蜂巢","弹簧撞桩腿","筋腱蛙足"]
const SHORT=["肉钻","血镰","锯盾","触手","锅炉","母巢","复眼","蜂巢","撞桩","蛙足"]
const CD=[350,200,450,400,600,550,450,500,400,420]
const FIRE=[0,2,4,6,7,8]
const BROOD=[1,3,5,6,7,9]
const BURN=[0,4,7,8]
const NORMAL=0
const RESET=1
const FREE=2
const MAX_HP=1390
var ids=[]
var cd=[]
var last=[-100,-100,-100,-100,-100,-100]
var due=[-1,-1,-1,-1,-1,-1]
var pending=[null,null,null,null,null,null]
var stats=[]
var clock=0
var serial=0
var requests=[]
var flights=[]
var history=[]
var casts=[]
var natural_this_step=[]
var linked=true
var broadcast_enabled=true
var sync=true
var offset=0
var focus=0
var targets=[]
var dummy=false
var hp=100
var pressure=0
var until=0
var eggs=0
var barrier=null
var shield_end=0
var next_hit=530
var next_heal=400
var primed_fire=false
var broken=0
var broadcasts=0
var combos=0
var hits=0
var peak=0
var streak=0
var last_hit=-200
var dealt=0
var seed_rng=RandomNumberGenerator.new()
var effects={}
var manual_focus=false
var extra_hits=[]
var hunger=[0,0]
var pressure_fraction=0
const EFFECT_NAMES={"return_rend":"收钻撕裂","pierce_burn_3":"贯穿灼烧","guard_push":"格挡反推","guard_saw":"格挡弹锯","irritable":"暴躁","jealous":"嫉妒","twin":"双生","regrowth":"逆生长","hunger":"饥饿"}

func _init(parts=FIRE, wires=true, paired=true, first_delay=0, training=0, allow_broadcast=true, loadout={}):
	broadcast_enabled=allow_broadcast
	ids=parts.duplicate()
	linked=wires
	sync=paired
	offset=first_delay
	dummy=training>0
	seed_rng.seed=42
	for id in ids:
		cd.append(CD[id])
		stats.append([0,0,0])
	cd[0]+=offset
	for slot in loadout:
		if ids[slot]!=loadout[slot].part:continue
		effects[slot]=loadout[slot].duplicate()
		if effects[slot].instinct=="irritable":cd[slot]=0
	for i in (training if dummy else 2):
		targets.append(unit(1000000 if dummy else (MAX_HP if i==0 else 55)))

func unit(life):
	return {"hp":life,"maximum":life,"burn":0,"blood":0,"fire_end":0,"bleed_end":0,"marked":0,"weak":0,"drag":0,"respawn":0,"shell":60}

func over():
	return not dummy and (hp<=0 or targets[0].hp<=0)

func pair():
	return (ids[0]==0 and ids[5]==8) or (ids[0]==1 and ids[5]==9)

func active(i):
	return i>=0 and i<targets.size() and targets[i].hp>0

func victim():
	return focus if active(focus) else 0

func rear():
	return 1 if active(1) else 0

func effect_text(slot):
	var names=[]
	if effects.has(slot):
		for key in ["branch","innate","instinct"]:
			var code=effects[slot][key]
			if code in EFFECT_NAMES:names.append(EFFECT_NAMES[code])
	return " · ".join(names)

func effect_note(slot,target,label):
	note("growth",slot,target,0,SHORT[ids[slot]]+" · "+label)

# For piercing attacks the chosen target takes the leading edge. Both rows
# still receive their baseline hit, regardless of the manual lock.
func priority(slot):
	if manual_focus or dummy or effects[slot].instinct!="jealous":return victim()
	var front=active(0) and targets[0].shell>0
	var back=active(1) and targets[1].shell>0 and targets[1].drag<=clock
	if not front and not back:return victim()
	var chosen=1 if back and (not front or next_heal<next_hit) else 0
	effect_note(slot,chosen,"嫉妒锁"+("后排" if chosen else "前排"))
	return chosen

func arm_attack(slot,ctx,joined=false):
	var fx=effects[slot]
	var chosen=priority(slot)
	var drill=slot==0
	var base=28 if drill else 12
	var force=21 if drill else 6
	var before=targets[chosen]
	var buff=1.0
	var expanded=fx.innate=="regrowth" and hp<=40
	if fx.innate=="hunger":
		buff+=hunger[slot]*.1
		if hunger[slot]>0:effect_note(slot,chosen,"饥饿 +%d%%"%(10*hunger[slot]))
	if expanded:effect_note(slot,chosen,"逆生长扩散")
	if fx.branch=="guard_saw":
		base+=10
		force+=18
		effect_note(slot,chosen,"格挡弹锯")
	elif fx.branch=="guard_push":
		next_hit+=50
		var reduction=mini(120,cd[0])
		cd[0]-=reduction
		effect_note(slot,chosen,"反推 −%.1fs"%(reduction*.01))
	elif fx.branch=="pierce_burn_3":
		effect_note(slot,chosen,"贯穿灼烧 +3")
	var killed=false
	var order=[chosen]
	for j in targets.size():
		if j!=chosen:order.append(j)
	for j in order:
		if not active(j):continue
		if drill:mark(j,true,6 if fx.branch=="pierce_burn_3" else 3)
		var impact=36 if joined and j==0 else force
		if fx.instinct=="jealous" and not manual_focus and not dummy and j==chosen and targets[j].shell>0:
			impact+=12
		hit(j,base*buff,slot,ctx,impact)
		# The basic strike already spans both rows. Extend its impact zone
		# outward from the primary target with a separate splash.
		if expanded and j!=chosen and active(j):hit(j,base*buff*.5,slot,null,5)
		if not active(j):killed=true
	if fx.innate=="hunger":
		hunger[slot]=0 if killed else mini(5,hunger[slot]+1)
		if killed:effect_note(slot,chosen,"饥饿重置")
	if fx.branch=="return_rend":
		extra_hits.append([clock+24,chosen,before,slot,12,32,"收钻撕裂"])
	if fx.innate=="twin":
		extra_hits.append([clock+45,chosen,before,slot,roundi(base*.4),roundi(force*.4),"双生追击"])

func resolve_extras():
	for k in range(extra_hits.size()-1,-1,-1):
		var e=extra_hits[k]
		if clock<e[0]:continue
		extra_hits.remove_at(k)
		if not active(e[1]) or not is_same(targets[e[1]],e[2]):continue
		effect_note(e[3],e[1],e[6])
		# Direct damage only. No extra cast, pressure, outgoing links or copies.
		hit(e[1],e[4],e[3],null,e[5])
		if not active(e[1]):hunger[e[3]]=0

func note(kind,src,dst,value,label=""):
	if label!="":
		history.push_front([clock,label,src,dst,kind])
		if history.size()>48:history.pop_back()
	pulse.emit(kind,src,dst,value,label)

func root_event():
	serial+=1
	return {"id":serial,"seen":{},"spent":0}

# Forced casts have no output ports. All sibling requests are resolved together.
func send_signal(ctx,src,dst,amount,kind=NORMAL,stored=0,hop=1,broadcast=false):
	if ctx==null or hop>4 or not (broadcast_enabled if broadcast else linked):return
	if ctx.seen.has(dst):return
	requests.append({"root":ctx,"src":src,"dst":dst,"kind":kind,"amount":amount,"stored":stored,"broadcast":broadcast})

func resolve():
	var picks={}
	for req in requests:
		var i=req.dst
		if due[i]>=0 or i in natural_this_step or req.root.seen.has(i):continue
		var prev=picks.get(i)
		if prev==null or req.kind>prev.kind or (req.kind==prev.kind and req.amount>prev.amount):
			picks[i]=req
	requests.clear()
	for i in picks:
		var req=picks[i]
		var ctx=req.root
		if ctx.spent>=6 or ctx.seen.has(i):continue
		if pending[i]!=null and pending[i].kind>=req.kind:continue
		if req.kind==NORMAL and cd[i]<=0:continue
		ctx.seen[i]=true
		ctx.spent+=1
		var text=SHORT[ids[req.src]]+" → "+SHORT[ids[i]]
		if req.kind==FREE:
			pending[i]=req
			text+="  追击"
		else:
			var step=mini(cd[i],req.amount)
			cd[i]=0 if req.kind==RESET else cd[i]-step
			if cd[i]==0:
				req.kind=RESET
				pending[i]=req
				due[i]=-1
				text+="  就绪"
			else:text+="  −%.1f 秒"%(step*.01)
		note("resonate" if req.broadcast else "link",req.src,i,req.kind,text)

func mark(i,fire,n):
	if not active(i):return
	var t=targets[i]
	if fire:
		t.burn=mini(8,t.burn+n)
		t.fire_end=clock+600
	else:
		t.blood=mini(8,t.blood+n)
		t.bleed_end=clock+600

func hit(i,damage,src,ctx=null,force=0):
	if not active(i):return
	var t=targets[i]
	var points=roundi(damage*(1.25 if clock<t.marked else 1.0)*(1.2 if clock<t.weak else 1.0)*(1.25 if clock<until else 1.0))
	dealt+=mini(t.hp,points)
	t.hp=maxi(0,t.hp-points)
	hits+=1
	streak=streak+1 if clock-last_hit<=165 else 1
	last_hit=clock
	peak=maxi(peak,streak)
	pulse.emit("damage",src,i,points,"")
	if t.shell>0 and force>0:
		t.shell=maxi(0,t.shell-roundi(force*(1.5 if clock<t.marked else 1.0)))
		if t.shell==0:
			broken+=1
			note("crack",src,i,0,"甲壳破裂  ·  弱点暴露")
			t.weak=clock+320
			if clock<t.marked:send_signal(ctx,src,3,0,RESET)
			if src==0 and ids[0]==0:send_signal(ctx,0,4,0,FREE)
	if t.hp>0:return
	t.respawn=clock+250
	if ids[2]==5 and t.blood>0:
		eggs=mini(4,eggs+1)
		note("egg",src,2,eggs,"流血击杀  →  母巢储卵 ×%d"%eggs)
	if src==1 and ids[1]==3:hp=mini(100,hp+6)
	note("kill",src,i,0)

func slice_target(i,ctx):
	if not active(i):return
	var t=targets[i]
	mark(i,false,3)
	var count=t.blood
	if count>=8:
		t.blood=0
		note("reap",0,i,8,"八层耗尽  ·  血月收割")
		hit(i,58,0,ctx,24)
	elif count>=5:
		note("moon",0,i,count,"五层贯穿  ·  血月斩")
		for j in targets.size():hit(j,14,0,ctx,6)
	hit(i,21,0,ctx,11)
	if ids[2]==5 and linked and ctx!=null:
		send_signal(ctx,0,4,150)
		primed_fire=true

func boiler(ctx):
	var total=0
	var old=targets[victim()].burn
	for j in targets.size():
		if not active(j):continue
		var t=targets[j]
		total+=t.burn
		var n=t.burn
		t.burn=0
		hit(j,6+6*n,2,ctx,7)
		mark(j,true,1)
	if total>0:
		note("ignite",2,0,total,"锅炉引爆  ×%d 层"%total)
		if ctx!=null and broadcast_enabled:
			broadcasts+=1
			for s in 6:
				if s!=2 and ids[s] in BURN:send_signal(ctx,2,s,200,NORMAL,old,1,true)

func begin(slot,kind,source):
	last[slot]=clock
	stats[slot][kind]+=1
	casts.append([clock,slot,kind,source.id])
	if kind!=FREE:
		cd[slot]=CD[ids[slot]]
		due[slot]=-1
	if kind==NORMAL:
		natural_this_step.append(slot)
		var irritable=effects.has(slot) and effects[slot].instinct=="irritable"
		if irritable and stats[slot][NORMAL]==1:effect_note(slot,victim(),"暴躁首击")
		if clock>=until+250 or until==0:
			pressure_fraction+=18 if irritable else 0
			pressure=mini(100,pressure+9+floori(pressure_fraction*.1))
			pressure_fraction%=10
	pulse.emit("cast",slot,kind,source.id,"")

func perform(slot,ctx,stored=0,joined=false):
	var i=victim()
	match ids[slot]:
		0:
			if effects.has(slot):
				arm_attack(slot,ctx,joined)
				return
			for j in targets.size():
				mark(j,true,3)
				hit(j,28,0,ctx,36 if joined and j==0 else 21)
		1:slice_target(rear() if joined else i,ctx)
		2:
			barrier={"source":ctx}
			shield_end=clock+380
		3:
			var j=rear()
			targets[j].drag=clock+185
			targets[j].weak=clock+250
			mark(j,false,1)
			hit(j,11,1,ctx,6)
			send_signal(ctx,1,0,120)
		4:boiler(ctx)
		5:
			var swarm=2+eggs
			eggs=0
			note("swarm",2,i,swarm,"母巢破壳  ·  血虱 ×%d"%swarm)
			for n in swarm:launch(i,2,n,ctx)
		6:
			targets[i].marked=clock+400
			hit(i,4,3,ctx)
		7:
			var j=i if targets[i].shell<60 else 0
			var count=6+maxi(stored,targets[j].burn)
			note("rocket",4,j,count,"蜂巢齐射  ·  微弹 ×%d"%count)
			if primed_fire:
				mark(j,true,1)
				primed_fire=false
			for n in count:launch(j,4,n,ctx)
		8:
			mark(0,true,2)
			hit(0,11,5,ctx,11)
			if next_hit-clock<=80:next_hit+=38
			if not joined:send_signal(ctx,5,0,150)
		9:
			var j=rear()
			mark(j,false,3)
			targets[j].drag=clock+70
			hit(j,8,5,ctx,8)
			send_signal(ctx,5,1,0,RESET)

func launch(target,slot,index,ctx):
	var flight=38+roundi(index*(5.3 if slot==2 else 2.8)+3.5*(index%4))
	flights.append([clock+flight,target,slot,ctx])

func impacts():
	for k in range(flights.size()-1,-1,-1):
		var row=flights[k]
		if row[0]>clock:continue
		flights.remove_at(k)
		var j=row[1] if active(row[1]) else 0
		if row[2]==2:hit(j,9,2,row[3],2)
		else:hit(j,3,4,row[3],1)
		pulse.emit("land",row[2],j,0,"")

func enemy_step():
	if clock>=next_heal:
		next_heal+=400
		if active(1) and targets[1].shell>0 and targets[1].drag<=clock and targets[0].shell>0:
			targets[0].shell=mini(60,targets[0].shell+10)
			note("repair",1,0,10)
	if clock<next_hit or not active(0):return
	if dummy and not effects.has(1):return
	next_hit=clock+445
	if barrier!=null and clock<=shield_end:
		var ctx=barrier.source
		barrier=null
		note("guard",1,0,0,"格挡反锯")
		if effects.has(1):arm_attack(1,ctx)
		else:
			for j in targets.size():hit(j,12,1,ctx,6)
		var options=[]
		for j in 6:
			if cd[j]>0 and j!=1:options.append(j)
		if options.size()>0:send_signal(ctx,1,options[seed_rng.randi_range(0,options.size()-1)],150)
	elif not dummy:
		hp=maxi(0,hp-13)
		note("wound",-1,0,13)

func discharge():
	if pressure<33 or clock<until+250 and until>0:return
	var power=3 if pressure>=100 else (2 if pressure>=66 else 1)
	var ctx=root_event()
	pressure=0
	pressure_fraction=0
	if power==3:
		until=clock+600
		if ids[2]==4:
			for j in [1,4]:
				if ids[j] in [2,7] and linked:send_signal(ctx,2,j,0,RESET,0,1,true)
	note("blast",2,0,power,["","一箍释放","二箍释放","三箍崩裂  ·  暴走"][power])
	for j in targets.size():
		mark(j,ids[2]==4,power)
		hit(j,18*power,2,ctx,12*power)
	resolve()

func ready(i):
	return cd[i]==0 and clock-last[i]>=35 and (pending[i]==null or pending[i].kind==FREE)

func tick():
	if over():return
	clock+=1
	natural_this_step.clear()
	for j in targets.size():
		var t=targets[j]
		if j>0 and t.hp<=0 and t.respawn<=clock:
			targets[j]=unit(t.maximum)
			t=targets[j]
			note("spawn",-1,j,0)
		if clock>=t.fire_end:t.burn=0
		if clock>=t.bleed_end:t.blood=0
	for i in 6:
		cd[i]=maxi(0,cd[i]-1)
		if ready(i) and due[i]<0:due[i]=clock
	var joint=pair() and sync and ready(0) and ready(5) and absi(due[0]-due[5])<=25
	if joint:
		var ctx=root_event()
		for i in [5,0]:
			pending[i]=null
			begin(i,NORMAL,ctx)
		combos+=1
		note("pair",5,0,0,"地狱贯地钻" if ids[0]==0 else "跃月斩")
		perform(5,ctx,0,true)
		perform(0,ctx,0,true)
	for i in [3,5,0,1,2,4]:
		if clock-last[i]<35:continue
		if ready(i):
			if sync and pair() and i in [0,5] and clock-due[i]<25 and cd[5-i]<=25-(clock-due[i]) and pending[5-i]==null:continue
			pending[i]=null
			var ctx=root_event()
			begin(i,NORMAL,ctx)
			perform(i,ctx)
		elif pending[i]!=null:
			var req=pending[i]
			pending[i]=null
			begin(i,req.kind,req.root)
			perform(i,null,req.stored)
	resolve_extras()
	impacts()
	if clock%100==0:
		for j in targets.size():
			if targets[j].burn>0:hit(j,1,-1)
	enemy_step()
	if pressure>=100 and not over():discharge()
	else:resolve()
