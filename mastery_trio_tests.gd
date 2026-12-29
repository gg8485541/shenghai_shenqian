extends "res://mastery_gun_tests.gd"

func make(id,b,count=3,lv=15,three="",five="",ready=false):
	var d=setup(b,lv,"gold",three,five,count)
	d.effects[1].weapon=id
	d.ward_ledger.clear()
	d.sync_ward()
	if ready:d.mastery.progress["1:"+id]={"count":3 if id=="aegis" else 2,"ready":0}
	return d

func advance(d,end):
	while d.clock<end:
		d.clock+=1
		d.impacts()

func lamp():
	for awake in [true,false]:
		for death in [true,false]:
			for count in [1,3,5]:
				var d=make("venom","a",count,15,"","",awake)
				W.fire(d,1)
				advance(d,39)
				check(d.targets[0].blight==2 and d.mastery.timed.size()==1,"one pod")
				if death:d.targets[0].hp=0
				advance(d,339)
				check(d.mastery.timed.is_empty(),"pod expired")
				if not death:
					var w=W.power("venom","gold",15)
					check(10000-d.targets[0].hp==roundi(0.95*w)+roundi(0.35*w),"detonation")
				for i in range(1,count):
					check(d.targets[i].blight==(1 if i<=(3 if awake else 2) else 0),"distinct targets")
	var d=make("venom","b",3,15,"","",true)
	d.targets[0].blood=1
	W.fire(d,1)
	advance(d,271)
	check(d.targets[0].blight==2 and d.targets[1].blight==1 and d.flights.size()==2,"one legal reaction")
	advance(d,350)
	check(d.mastery.timed.is_empty() and d.flights.is_empty(),"limited lifetime")
	d=make("venom","b",3,15,"","a")
	d.targets[0].blight=1
	W.fire(d,1)
	advance(d,39)
	check(d.flights.size()==1,"chain only infected")
	d.weapon_ready[1]=0
	W.fire(d,1)
	advance(d,79)
	check(d.mastery.timed.size()==1,"replace insect")

func blades():
	for awake in [true,false]:
		for extra in ["","b"]:
			var d=make("swords","a",5,15,"b",extra,awake)
			W.fire(d,1)
			var total=0
			var ends=0
			for row in d.flights:
				total+=row[4].dmg
				if row[4].final_shot:ends+=1
				check(row[1]<3,"neighbor cap")
			var w=W.power("swords","gold",15)
			check(d.flights.size()==6+(2 if awake else 0)+(2 if extra=="b" else 0),"sword count")
			check(total==roundi(w*1.2)+(roundi(w*0.46) if awake else 0) and ends==1,"sword budget")
			advance(d,130)
			check(d.ward>0 and d.targets[0].brand_judge_end>0 and d.targets[1].brand_judge_end==0,"last only")
	var d=make("swords","b",1,15,"","b")
	for k in 3:
		d.clock=400*k
		W.fire(d,1)
		check(d.flights.size()==3 and d.flights[0][4].mastery.awake==(k==2),"settlement counter")
		advance(d,400*k+61)
		check(d.targets[0].brand_judge_end==d.clock+270,"early settle")
		d.hit(0,20,1)
		check(d.targets[0].brand_judge==20,"direct damage ledger")
		d.clock+=270
		d._step_reactions_and_emergencies()
		check(d.targets[0].brand_judge==0 and d.targets[0].brand_judge_end==0,"settles once")
	d=make("swords","b",1)
	W.fire(d,1)
	advance(d,61)
	d.clock+=270
	d._step_reactions_and_emergencies()
	check(d.mastery.progress["1:swords"].count==0,"no empty settlement")

func shield():
	for b in ["a","b"]:
		var d=make("aegis",b)
		W.fire(d,1)
		var initial=d.ward
		check(initial>0 and d.mastery.progress["1:aegis"].count==0,"empty cleanse")
		advance(d,201)
		check(is_equal_approx(d.ward-initial,4.4 if b=="a" else 0),"supplement "+str(d.ward-initial))
		advance(d,300)
		d.sync_ward()
		check(d.ward==0 and d.mastery.timed.is_empty(),"field expires with ward")
	var d=make("aegis","b",3,15,"","b")
	d.player_statuses.burn=4
	W.fire(d,1)
	check(d.mastery.progress["1:aegis"].count==3 and d.player_statuses.burn==0,"seal cap")
	advance(d,420)
	W.fire(d,1)
	check(d.flights.size()==1 and d.flights[0][4].mastery.awake,"consume full stack")
	advance(d,464)
	check(d.targets[0].brand_judge_end>0 and d.mastery.progress["1:aegis"].count==0,"seal judgement")
	d=make("aegis","a")
	d.player_statuses.burn=4
	W.fire(d,1)
	advance(d,420)
	check(d.player_statuses.burn==0 and d.mastery.progress["1:aegis"].count==3,"pulse cleanse")
	W.fire(d,1)
	check(d.mastery.timed[0].awake,"next field")
	d=make("aegis","a",1)
	d.targets[0].hp=0
	W.fire(d,1)
	check(d.ward>0,"no hostile required")

func lifecycle():
	var d=make("venom","b")
	W.fire(d,1)
	advance(d,90)
	d.weapon_ready[1]=0
	W.fire(d,1)
	advance(d,151)
	check(d.mastery.timed.size()==1 and d.targets[0].blight==2,"replace during bite")
	check(10000-d.targets[0].hp==2*roundi(W.power("venom","gold",15)*0.85),"no orphan bite")
	d=make("swords","a")
	W.fire(d,1)
	d.targets[0]=d.targets[0].duplicate(true)
	advance(d,115)
	check(d.targets[0].hp==10000 and d.targets[0].brand_judge_end==0,"slot reuse")
	d=make("venom","a")
	W.fire(d,1)
	advance(d,45)
	d.pending_waves=[[0,1]]
	d.pending_wave_specs=[]
	check(d._advance_wave() and d.mastery.timed.is_empty(),"no cross-wave parasite")
	advance(d,400)
	check(d.targets[0].blight==0 and d.targets[1].blight==0,"no cross-wave transfer")

func endurance():
	for id in ["venom","swords","aegis"]:
		for b in ["a","b"]:
			for count in [1,3,5]:
				var d=make(id,b,count,15,"b","b")
				var peak:=0
				for tick in 9000:
					d.clock=tick
					d._tick_statuses()
					if id=="aegis" and tick%420==0:d.player_statuses.burn=4
					if d.targets[0].brand_judge_end>0 and tick>=d.targets[0].brand_judge_end:
						d._step_reactions_and_emergencies()
					W.fire(d,1)
					d.impacts()
					peak=maxi(peak,d.flights.size()+d.mastery.timed.size())
				check(d.mastery.serial==ceili(9000.0/W.cooldown_cs(id)),"90s cadence "+id+b)
				check(peak<=12,"90s queue "+id+b)
				advance(d,9400)
				check(d.mastery.timed.is_empty() and d.flights.is_empty(),"90s drain "+id+b)
				if count==5:print(id,b," casts=",d.mastery.serial," peak=",peak)

func _init():
	lifecycle()
	endurance()
	lamp()
	blades()
	shield()
	for id in ["venom","swords","aegis"]:
		for branch in ["a","b"]:
			for lv in [10,15]:
				for three in ["a","b"]:
					for five in ["a","b"]:
						for count in [1,3,5]:
							var d=make(id,branch,count,lv,three,five)
							d.player_statuses.burn=4
							W.fire(d,1)
							advance(d,390)
							check(d.mastery.serial==1 and d.flights.is_empty() and d.mastery.timed.is_empty(),"bounded "+id)
	print("TRIO ",n," failed=",fail)
	quit(int(fail>0))
