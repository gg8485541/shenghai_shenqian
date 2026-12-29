extends "res://mastery_gun_tests.gd"

func trial_pair(id,branch,count=3,lv=15,three="",five="",awake=false):
	var d=setup(branch,lv,"gold",three,five,count)
	d.effects[1].weapon=id
	if awake:d.mastery.progress["1:"+id]={"count":2,"ready":0}
	return d

func advance(d,end):
	while d.clock<end:
		d.clock+=1
		d.impacts()

func _init():
	var d=trial_pair("cleaver","a",5,15,"","",true)
	d.targets[2].row=0
	d.targets[3].row=0
	d.targets[0].blood=1
	W.fire(d,1)
	advance(d,100)
	var w=W.power("cleaver","gold",15)
	for j in 5:
		var expected=roundi(w*(1.30 if j==0 else 0.55))+roundi(w*0.35) if j<3 else 0
		check(10000-d.targets[j].hp==expected,"sweep cap %d dealt %d"%[j,10000-d.targets[j].hp])
	for awake in [true,false]:
		for bleed in [2,3]:
			d=trial_pair("cleaver","b",3,15,"","",awake)
			d.targets[0].blood=bleed
			d.targets[0].shield=200
			d.targets[0].shield_end=1000
			W.fire(d,1)
			advance(d,44)
			check(d.targets[0].hp==10000 and d.targets[0].shield==200,"windup")
			advance(d,45)
			var dmg=roundi(w*(1.65+(0.25 if bleed==3 else 0.0)+(0.55 if awake else 0.0)))
			check(10000-d.targets[0].hp==roundi(roundi(w*1.65)*0.3),"bypass")
			check(200-d.targets[0].shield==dmg-roundi(roundi(w*1.65)*0.3),"absorb")
			check(d.targets[0].shell==9986 and d.targets[1].hp==10000,"single force")
	d=trial_pair("cleaver","b",3,15,"","a",true)
	d.targets[0].hp=1
	W.fire(d,1)
	advance(d,45)
	check(d.weapon_ready[1]==204 and d.flights.size()==1,"refund cap plus hunt")
	d=trial_pair("cleaver","b")
	W.fire(d,1)
	advance(d,20)
	d.locked_slots[1]=true
	advance(d,21)
	d.locked_slots[1]=false
	advance(d,60)
	check(d.targets[0].hp==10000,"cancel")
	w=W.power("volley","gold",15)
	for count in [1,2,3,5]:
		d=trial_pair("volley","a",count,15,"","a",true)
		d.targets[-1].hp=3000
		W.fire(d,1)
		var expected=mini(count*3,5)
		check(d.flights.size()==expected+mini(2,count),"rain count")
		check(d.flights[expected][1]==count-1,"lowest rain")
		advance(d,130)
		var damage=0
		for t in d.targets:
			check(t.blood==1,"one bleed")
			damage+=10000-t.hp
		damage-=7000
		check(damage==roundi(w*0.38*(count+0.65*(expected-count)))+mini(count,2)*roundi(w*0.35),"rain damage "+str(damage))
	d=trial_pair("volley","b",3,15,"","",true)
	d.targets[0].shield=500
	d.targets[0].shield_end=1000
	d.targets[0].hp=2
	d.targets[2].hp=3
	W.fire(d,1)
	advance(d,56)
	check(d.flights.size()==1 and d.flights[0][1]==2 and d.flights[0][4].shape=="pursuit","kill pursuit")
	advance(d,100)
	check(d.targets[2].hp<=0 and d.targets[1].hp==10000 and d.flights.is_empty(),"no recursion")
	d=trial_pair("volley","b",3)
	W.fire(d,1)
	d.targets[0].hp=0
	d.targets[2].hp=500
	advance(d,65)
	check(d.targets[2].marked==256 and d.targets[1].hp==10000,"retarget and mark")
	for id in ["cleaver","volley"]:
		for branch in ["a","b"]:
			for lv in [10,15]:
				for three in ["a","b"]:
					for five in ["a","b"]:
						for count in [1,3,5]:
							d=trial_pair(id,branch,count,lv,three,five)
							for cycle in 3:
								d.clock=cycle*400
								W.fire(d,1)
								check(d.flights[0][4].mastery.awake==(cycle==2 and lv==15),"awake")
								advance(d,d.clock+180)
								check(d.flights.is_empty() and d.mastery.pending.is_empty(),"no residual")
	check(W.Evolution.scale_from("gold",10)>=W.Evolution.scale_from("purple",10),"legacy scaling")
	d=trial_pair("cleaver","a",3,10,"","a")
	d.targets[1].hp=1
	W.fire(d,1)
	advance(d,30)
	check(d.weapon_ready[1]==204 and d.flights.size()==1,"off-target hunt")
	check(10000-d.targets[0].shell==ceili(int(W.power("cleaver","gold",10))*0.23),"focus force")
	d=trial_pair("volley","a",5,10,"","b")
	W.fire(d,1)
	d.targets[4].hp=0
	advance(d,67)
	check(d.flights.size()==1 and d.flights[0][4].has("evolution"),"last actual hit")
	for five in ["","a"]:
		d=trial_pair("volley","a",1,15,"",five)
		W.fire(d,1)
		advance(d,38)
		check(10000-d.targets[0].hp==roundi(w*0.38)+(2 if five=="a" else 0),"feather budget")
		advance(d,120)
		check(10000-d.targets[0].shell==ceili(int(w)*0.23),"one break")
	for id in ["cleaver","volley"]:
		for branch in ["a","b"]:
			for count in [1,3,5]:
				d=trial_pair(id,branch,count,15,"a","b" if id=="cleaver" else "a")
				var total=0
				var awake=0
				for tick in 9000:
					d.clock=tick
					if tick>=d.weapon_ready[1]:
						W.fire(d,1)
						if d.flights[0][4].mastery.awake:awake+=1
					d.impacts()
				for t in d.targets:total+=10000-t.hp
				check(d.mastery.serial==ceili(9000.0/W.cooldown_cs(id)) and awake==int(d.mastery.serial/3),"90 s cadence")
				check(d.flights.is_empty() and d.mastery.pending.is_empty(),"90 s empty queue")
				print(id,branch," targets=",count," direct=",total," casts=",d.mastery.serial," awakened=",awake)
	print("PAIR ",n," failed=",fail)
	quit(int(fail>0))
