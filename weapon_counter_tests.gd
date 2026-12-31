extends "res://weapon_traits_tests.gd"

func reaction_seen(d,id:String)->bool:
	for e in d.mastery.traits.flashes:
		if e.get("reaction","")==id:return true
	return false

func gap_case():
	var d=duo("cleaver","gun")
	d.targets[0].shell=10
	W.fire(d,1)
	advance(d,50)
	return d

func breach_tests():
	for mode in ["normal","lock","expire","new","dead","base","same","wave","reshield"]:
		var d=gap_case()
		var c=d.mastery.traits.counter
		check(c.available(d,0),"real break "+mode)
		match mode:
			"lock":d.locked_slots[1]=true
			"expire":advance(d,345)
			"new":d.targets[0]=d.targets[0].duplicate(true)
			"dead":d.targets[0].hp=0
			"base":d.effects[0].weapon_level=5
			"same":check(c.bonus(d,1,0,25.)==0 and c.available(d,0),"no self")
			"wave":
				d.pending_waves=[[0,1]]
				d.pending_wave_specs=[]
				d._advance_wave()
			"reshield":d.targets[0].shell=100
			"normal":
				var before=d.hits
				W.fire(d,0)
				advance(d,72)
				check(d.hits==before+1 and reaction_seen(d,"exploit"),"single enhanced nail")
				check(c.gaps.is_empty() and c.bonus(d,0,0,30.)==0,"single spend")
				continue
		if mode=="same":continue
		W.fire(d,0)
		advance(d,d.clock+75)
		check(not reaction_seen(d,"exploit"),"invalid "+mode)
	var d=duo("gun","swords","a")
	d.targets[0].shell=0
	W.fire(d,1)
	advance(d,90)
	check(d.mastery.traits.counter.gaps.is_empty(),"no shell")
	d=duo("gun","swords","a")
	d.targets[0].shell=2
	W.fire(d,1)
	advance(d,90)
	check(d.mastery.traits.counter.available(d,0) and not reaction_seen(d,"exploit"),"gun chain cannot spend own opening")

func shield_tests():
	for mode in ["single","dot","expired","layers","locked","pulse"]:
		var d=make("aegis")
		var c=d.mastery.traits.counter
		W.fire(d,1)
		var a=d.mastery.timed[0]
		if mode=="layers":
			d.add_ward(10.,"other",90)
			d.take_player_damage(7.)
			check(c.count(a)==0,"other layer excluded")
			d.take_player_damage(8.) # 11 effective points on the other layer
			check(c.count(a)==1,"only own four points")
			continue
		if mode=="expired":advance(d,300)
		if mode=="locked":d.locked_slots[1]=true
		if mode=="pulse":advance(d,105)
		d.take_player_damage(30.,false,1.,mode=="dot")
		if mode in ["single","pulse"]:
			check(c.count(a)==2 and c.shots.size()==1,"two stored, one bash "+mode)
			var at=d.clock
			advance(d,at+33)
			check(d.hits==0,"no early hit")
			advance(d,at+34)
			check(d.hits==1 and d.targets[0].shell==9992 and reaction_seen(d,"bash"),"bash exact force")
			d.take_player_damage(30.)
			check(c.shots.is_empty(),"reformed layer excluded")
		else:check(c.shots.is_empty() and c.count(a)==0,"no counter "+mode)

func sword_tests():
	for mode in ["a","b","shield_lock","blade_lock","swap","replace","wave","priority"]:
		var d=duo("aegis","swords","b",3)
		d.effects[0].weapon_picks["10"]="b" if mode=="b" else "a"
		var c=d.mastery.traits.counter
		if mode=="priority":
			d.effects[4]=d.effects[1].duplicate(true)
			d.effects[4].weapon="gun"
			d.ids=d.ids.duplicate()
			d.ids[4]=38
			d.targets[2].shell=0
			c.open(d,4,2)
		W.fire(d,1)
		d.take_player_damage(4.)
		d.take_player_damage(4.)
		check(c.count(d.mastery.timed[0])==2 and c.shots.is_empty(),"hold until break")
		d.take_player_damage(12.)
		check(c.shots.size()==3,"three swords "+mode)
		match mode:
			"shield_lock":d.locked_slots[1]=true
			"blade_lock":d.locked_slots[0]=true
			"swap":d.effects[0].weapon="gun"
			"replace":d.targets[0]=d.targets[0].duplicate(true)
			"wave":
				d.pending_waves=[[0,1]]
				d.pending_wave_specs=[]
				d._advance_wave()
			"priority":check(c.shots[0].target==2,"third arm gap")
		advance(d,34)
		if mode=="priority":check(reaction_seen(d,"exploit") and c.gaps.is_empty(),"counter consumes gap")
		advance(d,60)
		check(c.shots.is_empty(),"drained "+mode)
		if mode in ["a","b","priority"]:
			check(d.hits==3 and (d.targets[1].hp<10000)==(mode!="b"),"split or focus "+mode)
			check(d.weapon_ready[0]==0 and d.mastery.serial==1,"no extra root or cooldown")
		else:check(d.hits==(2 if mode=="replace" else 0),"cancel "+mode)

func routing():
	var d=gap_case()
	var c=d.mastery.traits.counter
	d.targets[0].shield=200
	d.targets[0].shield_end=120
	W.fire(d,0)
	advance(d,80)
	check(c.available(d,0) and not reaction_seen(d,"exploit"),"shield does not waste gap")
	d.targets[0].shield=0
	var damage=d.slot_dmg[0]
	advance(d,88)
	check(d.slot_dmg[0]>damage and reaction_seen(d,"exploit") and c.gaps.is_empty(),"next clear hit")
	d=duo("aegis","swords","b",3)
	c=d.mastery.traits.counter
	d.effects[4]=d.effects[1].duplicate(true)
	d.effects[4].weapon="gun"
	d.effects[4].part=38
	d.ids=d.ids.duplicate()
	d.ids[4]=38
	d.targets[2].shell=3
	d.effects[0].weapon_picks["10"]="b"
	W.fire(d,1)
	W.fire(d,4)
	advance(d,70)
	check(c.available(d,2),"real rear break")
	d.take_player_damage(20.)
	check(c.shots.size()==3 and c.shots[0].target==2,"back arm changes focus")
	var w=W.power("swords","gold",10)
	advance(d,104)
	check(reaction_seen(d,"exploit") and c.gaps.is_empty(),"first counter spends")
	var first=d.slot_dmg[0]
	advance(d,122)
	check(first>roundi(w*.23) and d.slot_dmg[0]-first<2*first,"only first enhanced")
	d=duo("aegis","volley","b",3)
	for i in 5:d.mastery.traits.gain_feather(d,0,d.effects[0])
	W.fire(d,1)
	d.take_player_damage(25.)
	check(d.mastery.traits.guard_end==0 and d.mastery.traits.counter.shots.size()==1,"shield priority before raven")
	d=make("aegis")
	W.fire(d,1)
	d.take_player_damage(10.,false,1.,true)
	d.take_player_damage(4.)
	check(d.mastery.traits.counter.shots.is_empty(),"dot plus partial direct below threshold")

func _init():
	routing()
	breach_tests()
	shield_tests()
	sword_tests()
	print("COUNTER_TESTS checks=",n," failures=",fail)
	quit(int(fail>0))
