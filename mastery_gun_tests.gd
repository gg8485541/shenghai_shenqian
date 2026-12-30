extends SceneTree
const Fight=preload("res://reef_fight.gd")
const Circuit=preload("res://circuit.gd")
const W=Circuit.ArmWeapons
var n:=0
var fail:=0
func check(ok:bool,msg:String):
	n+=1
	if not ok:
		fail+=1
		printerr("FAIL ",msg)

func setup(branch:String,lv:int,q:String,three:String,five:String,count:int):
	var fx:={1:{"part":2,"weapon":"gun","weapon_level":lv,"weapon_quality":q,"weapon_picks":{"3":three,"5":five,"10":branch},"instinct":""}}
	var d=Fight.new(Circuit.FIRE,true,true,0,0,true,fx)
	d.enter({"zone":"reef","room":"C","depth":1,"hp":100,"charge":0,"ward":0.0,"path":"C","side":4,"cool":[],"seed":42})
	d.manual_focus=true
	d.focus=0
	var u=d.targets[0]
	d.targets=[]
	for j in count:
		var t=u.duplicate(true)
		t.hp=10000
		t.maximum=10000
		t.shell=10000
		t.shell_dr=0.0
		t.row=0 if j<2 else 1
		d.targets.append(t)
	return d

func trial(branch,lv,three,five,count):
	var d=setup(branch,lv,"gold",three,five,count)
	var w=W.power("gun","gold",lv)
	for cycle in 4:
		var start=cycle*250
		d.clock=start
		var pressure=d.pressure
		W.fire(d,1)
		W.fire(d,1)
		var bullets:=[]
		var dmg:=0
		var force:=0
		var awake:bool=cycle==(2 if branch=="a" else 3) and lv==15
		var extra:=2 if five=="b" else 0
		var size:=((8 if awake else 6) if branch=="a" else 2)+extra
		var gap:=8 if branch=="a" or extra>0 else 16
		for tick in 150:
			d.clock=start+tick
			d.impacts()
			for f in d.flights:
				var m=f[4]
				if m.has("mastery") and not m.has("evolution") and m.start==d.clock:
					check(tick==gap*bullets.size() and m.mastery.awake==awake,"timing")
					check(f[1]==(0 if m.index<size/2 or count==1 else (1 if branch=="a" else 2)),"target")
					check(m.bypass==(five=="b"),"pierce")
					dmg+=m.dmg
					force+=m.force
					bullets.append(m.event_id)
		var expected:=roundi(w*(1.75 if awake else 1.38)) if branch=="a" else roundi(w*(1.28 if awake else 0.73))+roundi(w*0.73*(0.7 if count==1 else 1.0))
		check(bullets.size()==size and d.mastery.serial==cycle+1,"count")
		check(force==(20 if branch=="a" else (32 if awake else 24)),"force")
		check(dmg==expected,"damage")
		check(d.pressure-pressure==(8 if awake and branch=="a" else 0),"charge")
		check(d.flights.is_empty() and d.mastery.pending.is_empty(),"drain")

func _init():
	for id in W.LIST:
		for q in ["white","blue","purple"]:
			for lv in 6:
				check(W.power(id,q,lv)==W.LIST[id][2]+(lv+["white","blue","purple"].find(q))*(0.5 if W.is_ward(id) else 1.0),"legacy "+id)
	for b in ["a","b"]:
		for lv in [10,15]:
			for three in ["a","b"]:
				for five in ["a","b"]:
					for count in [1,3,5]:trial(b,lv,three,five,count)
	for q in ["white","green","blue","purple","gold","crimson"]:
		var d=setup("a",15,q,"","",1)
		W.fire(d,1)
		check(d.flights[0][4].has("mastery")==(q in ["purple","gold","crimson"]),"quality")
	var d=setup("",15,"gold","","",1)
	W.fire(d,1)
	check(d.flights.size()==3 and d.mastery.serial==0,"no implicit A")
	d=setup("a",15,"gold","","",3)
	W.fire(d,1)
	d.targets[0].hp=0
	d.clock=8
	d.impacts()
	check(d.flights.size()==2 and d.flights[1][1]!=0,"retarget")
	d.locked_slots[1]=true
	d.clock=30
	d.impacts()
	check(d.mastery.pending.is_empty() and d.flights.is_empty(),"cancel")
	for count in [3,4]:
		d=setup("b",10,"gold","","",count)
		W.fire(d,1)
		d.targets[2].hp=0
		d.clock=16
		d.impacts()
		check(d.flights[1][1]==(0 if count==3 else 3),"second nail reacquire")
		check(d.flights[1][4].dmg==roundi(W.power("gun","gold",10)*0.73*(0.7 if count==3 else 1.0)),"fallback coefficient")
	for branch in ["a","b"]:
		d=setup(branch,10,"gold","a","b",1)
		d.effects[1].innate="ember_echo"
		d.targets[0].burn=1
		d.cd[0]=500
		W.fire(d,1)
		for tick in 120:
			d.clock=tick
			d.impacts()
		check(d.cd[0]==420,"ember once "+str(d.cd))
		check(10000-d.targets[0].shell==(20 if branch=="a" else 24),"actual force "+str(d.targets[0].shell))
		check(d.targets[0].burn==3,"legacy burn once "+str(d.targets[0].burn))
	d=setup("a",10,"purple","b","a",3)
	W.fire(d,1)
	for tick in 63:
		d.clock=tick
		d.impacts()
	var legacy=0
	for f in d.flights:
		if f[4].get("origin_kind")=="legacy":
			legacy+=1
			check(f[4].has("root_action_id"),"legacy root")
	check(legacy==3,"one mark and two bounce targets")
	var hp=d.targets[0].hp
	d.locked_slots[1]=true
	for tick in range(63,160):
		d.clock=tick
		d.impacts()
	check(d.targets[0].hp==hp and d.flights.is_empty(),"cancel legacy")
	d=setup("a",10,"purple","b","a",3)
	W.fire(d,1)
	for tick in 120:
		d.clock=tick
		d.impacts()
	check(d.targets[1].marked>d.clock and d.targets[2].hp<10000,"legacy mark and bounce landed")
	for branch in ["a","b"]:
		for count in [1,3,5]:
			d=setup(branch,15,"gold","a","b",count)
			for tick in 9000:
				d.clock=tick
				W.fire(d,1)
				d.impacts()
			var dmg=0
			for t in d.targets:dmg+=10000-t.hp
			check(d.mastery.serial==38 and d.mastery.pending.is_empty() and d.flights.is_empty(),"90s cadence")
			print("90s direct ",branch," targets=",count," dealt=",dmg," actions=",d.mastery.serial)
	print("GUN ",n," failed=",fail)
	quit(int(fail>0))
