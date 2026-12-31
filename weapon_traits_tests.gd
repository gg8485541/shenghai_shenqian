extends "res://mastery_gun_tests.gd"

func make(id:String,b:="a",count:=1,lv:=10):
	var d=setup(b,lv,"gold","","",count)
	d.effects[1].weapon=id
	d.ward_ledger.clear()
	d.sync_ward()
	return d

func advance(d,end):
	while d.clock<end:
		d.clock+=1
		d.impacts()

func shoot(d):
	advance(d,d.weapon_ready[1])
	W.fire(d,1)

func birds():
	var d=make("volley","a",3)
	var state=d.mastery.traits
	W.fire(d,1)
	advance(d,65)
	check(state.feathers[1].points==4 and state.flock.is_empty(),"wait for fifth real hit")
	advance(d,66)
	check(state.feathers[1].points==0 and state.flock.size()==1,"five hits")
	for t in d.targets:t.blood=0 # isolate fallback from rain bleed
	d.targets[2].hp=5000
	var power=state.flock[0].power
	advance(d,215)
	check(d.targets[2].hp==5000,"no early discharge")
	advance(d,216)
	check(d.targets[2].hp==5000-power,"lowest ratio")
	d.targets[2].hp=0
	d.targets[1].hp=2000
	advance(d,865)
	check(d.targets[1].hp==2000-4*power and state.flock.size()==1,"retarget, five attacks")
	advance(d,866)
	check(state.flock.is_empty() and state.feathers[1].points==0,"expire, no recursion")
	d=make("volley","a",3,15)
	state=d.mastery.traits
	for cycle in 4:
		shoot(d)
		advance(d,d.clock+120)
		check(state.flock.size()==mini(3,cycle+1) and state.feathers[1].points==0,"cap and exclude awakened birds")
	var seats:={}
	for bird in state.flock:seats[bird.seat]=true
	check(seats.size()==3 and state.flock[0].born==316,"oldest replaced")
	d.locked_slots[1]=true
	advance(d,d.clock+1)
	check(state.flock.is_empty() and state.feathers.is_empty(),"lost arm")
	d=make("volley","a",3,0)
	for k in 2:
		shoot(d)
		advance(d,d.clock+50)
	check(d.mastery.traits.flock.size()==1 and d.mastery.traits.feathers[1].points==1,"base three shots")
	d.effects[1].weapon="gun"
	advance(d,d.clock+1)
	check(d.mastery.traits.flock.is_empty(),"swap")
	d=make("volley","a",3)
	for t in d.targets:
		t.shield=1000
		t.shield_end=200
	shoot(d)
	advance(d,150)
	check(d.mastery.traits.feathers.is_empty(),"blocked arrows")
	shoot(d)
	advance(d,350)
	d.pending_waves=[[0,1]]
	d.pending_wave_specs=[]
	check(d._advance_wave() and d.mastery.traits.flock.is_empty(),"wave clear")

func stacks():
	var d=make("gun")
	shoot(d)
	var w=W.power("gun","gold",10)
	advance(d,61)
	check(d.mastery.traits.marks[0].count==5,"five nails")
	advance(d,62)
	check(d.mastery.traits.marks.is_empty() and d.targets[0].hp==10000-roundi(w*1.38)-roundi(w*.56),"exact burst")
	check(d.targets[0].shell==9980,"original force")
	d=make("gun","a",3)
	shoot(d)
	advance(d,90)
	check(d.mastery.traits.marks.size()==2,"distinct targets")
	d.targets[0]=d.targets[0].duplicate(true)
	advance(d,91)
	check(d.mastery.traits.marks.size()==1,"target replacement")
	advance(d,962)
	check(d.mastery.traits.marks.is_empty(),"expiry")
	d=make("cleaver","b")
	for k in 3:
		shoot(d)
		advance(d,d.clock+50)
	check(d.targets[0].fragile==1 and d.mastery.traits.marks.is_empty(),"third cut")
	check(d.hits==3 and d.targets[0].shell==10000-3*14-24,"fracture does not duplicate the hit")
	d=make("seasons","b")
	d.effects[1].weapon_picks["5"]="a"
	shoot(d)
	advance(d,90)
	check(d.mastery.traits.marks[0].count==3,"ice fire ice")
	shoot(d)
	advance(d,d.clock+42)
	check(d.mastery.traits.marks[0].count==3,"same element ignored")
	advance(d,d.clock+4)
	check(d.mastery.traits.marks.is_empty() and d.mastery.traits.flashes.back().kind=="seasons","alternating rupture")

func rewards():
	for wounded in [true,false]:
		var d=make("venom")
		d.hp=d.max_hp-(10 if wounded else 0)
		d.targets[0].blight=2
		shoot(d)
		advance(d,39)
		check(d.targets[0].blight==(1 if wounded else 4) and d.hp==d.max_hp-(5 if wounded else 0),"no waste at full life")
	for dot in [true,false]:
		var d=make("aegis")
		shoot(d)
		d.take_player_damage(30.,false,1.,dot)
		check((d.ward>0)==(not dot),"direct break only")
		d.take_player_damage(30.)
		check(d.ward==0,"no repeated reformation")
	for paid in [false,true]:
		var d=make("swords","b")
		shoot(d)
		advance(d,61)
		if paid:d.hit(0,20,1)
		d.clock+=270
		d._step_reactions_and_emergencies()
		check((d.ward>0)==paid,"real settlement only")
	var d=make("hunt","b")
	d.pressure=12
	d.targets[0].hp=1
	shoot(d)
	advance(d,42)
	check(d.pressure==20,"execution")

func duo(id:String,peer:String,b:="b",count:=1):
	var d=make(id,b,count)
	d.effects[0]=d.effects[1].duplicate(true)
	d.effects[0].part=0
	d.effects[0].weapon=peer
	d.effects[0].weapon_picks["10"]="a"
	return d

func combos():
	for mode in ["ok","expire","swap","lock","replace","base","wave"]:
		var d=duo("cleaver","gun")
		var s=d.mastery.traits
		if mode=="base":d.effects[0].weapon_level=9
		for k in 3:
			shoot(d)
			advance(d,d.clock+50)
		check(s.links.has("gun")==(mode!="base"),"opened "+mode)
		match mode:
			"base":continue
			"expire":advance(d,s.links.gun.until_tick)
			"swap":d.effects[0].weapon="hunt"
			"lock":d.locked_slots[1]=true
			"replace":d.targets[0]=d.targets[0].duplicate(true)
			"wave":
				d.pending_waves=[[0,1]]
				d.pending_wave_specs=[]
				d._advance_wave()
			"ok":
				var shell=d.targets[0].shell
				W.fire(d,0)
				advance(d,d.clock+62)
				check(shell-d.targets[0].shell==38 and d.hits==10,"linked break without extra hit")
				check(not s.redeem(d,"gun",0,0),"spent")
		advance(d,d.clock+1)
		check(s.links.is_empty(),"closed "+mode)
	var d=duo("seasons","venom")
	d.hp=d.max_hp-10
	for k in 2:
		shoot(d)
		advance(d,d.clock+60)
	W.fire(d,0)
	advance(d,d.clock+39)
	check(d.hp==d.max_hp-5 and d.targets[0].blight==1,"catalysis before siphon")
	d=duo("swords","aegis")
	shoot(d)
	advance(d,61)
	d.hit(0,20,1)
	d.clock+=270
	d._step_reactions_and_emergencies()
	W.fire(d,0)
	d.take_player_damage(60.)
	check(d.ward==11 and d.mastery.traits.links.is_empty(),"double reform")
	d=duo("hunt","volley","b",3)
	W.fire(d,0)
	advance(d,80)
	shoot(d)
	advance(d,140)
	var s=d.mastery.traits
	check(s.links.has("volley"),"blood mark")
	if s.links.has("volley"):
		var j=s.links.volley.target
		var other=(j+1)%3
		d.targets[other].hp=100
		check(not s.redeem(d,"volley",0,other),"wrong target")
		var before=d.targets[j].hp
		var power=s.flock[0].power
		advance(d,216)
		check(d.targets[j].hp==before-power*2 and d.targets[other].hp==100,"marked first")
		for t in d.targets:t.blood=0
		advance(d,366)
		check(d.targets[other].hp==100-power,"return to weakest")

func flock_case(count:=1,lv:=10):
	var d=make("volley","a",3,lv)
	for k in count*5:d.mastery.traits.gain_feather(d,1,d.effects[1])
	return d

func adaptive():
	var d=flock_case(3)
	var s=d.mastery.traits
	d.apply_status(0,"bleed",8)
	d.apply_status(1,"frost",4)
	d.apply_status(2,"blight",3)
	advance(d,150)
	check([s.flock[0].role,s.flock[1].role,s.flock[2].role]==["blood","arc","rot"],"complement")
	check(d.targets[1].frost==2 and d.targets[1].hp==9988,"superconduct replaces ordinary hit")
	check(d.targets[0].blight==1 and d.targets[2].blight==3,"spread without spending")
	advance(d,300)
	check(d.targets[1].frost==2 and d.targets[0].blight==1,"no repeated special")
	d=flock_case(2)
	s=d.mastery.traits
	d.apply_status(0,"frost",5)
	advance(d,150)
	check(d.targets[0].frost==3 and not s.flock[1].used,"shared cooldown")
	advance(d,450)
	check(d.targets[0].frost==1 and s.flock[1].used,"cooldown expires")
	d=flock_case()
	s=d.mastery.traits
	d.apply_status(0,"bleed")
	d.targets[0].hp=1
	advance(d,150)
	check(s.flock[0].life==950,"blood kill")
	d.targets[1].hp=1
	d.apply_status(1,"bleed")
	advance(d,300)
	check(s.flock[0].life==950,"one extension")
	advance(d,949)
	check(s.flock.size()==1,"sixth attack")
	advance(d,950)
	check(s.flock.is_empty(),"extended expiry")
	d=flock_case()
	d.apply_status(0,"blight",3)
	d.targets[1].hp=0
	d.targets[2].hp=0
	advance(d,150)
	check(d.mastery.traits.flock[0].role=="","single host")
	d.apply_status(0,"frost",2)
	advance(d,300)
	check(d.mastery.traits.flock[0].role=="arc","delayed specialization")
	for source in ["test","afterglow1","dot"]:
		d=flock_case(2)
		s=d.mastery.traits
		d.add_ward(5.,source,200)
		d.take_player_damage(15.,false,1.,source=="dot")
		check((s.guard_end>0)==(source=="test"),"guard "+source)
		advance(d,150)
		check(d.targets[0].shell==(9994 if source=="test" else 10000),"single dive")
	d=flock_case(1,0)
	d.apply_status(0,"frost",5)
	advance(d,150)
	check(d.targets[0].frost==5 and d.mastery.traits.flock[0].role=="","low tier unchanged")

func flock_priorities():
	var d=duo("hunt","volley","b",3)
	var s=d.mastery.traits
	for i in 5:s.gain_feather(d,0,d.effects[0])
	shoot(d)
	advance(d,80)
	d.add_ward(4.,"test",100)
	d.take_player_damage(10.)
	var mark=s.links.volley.target
	var hp=d.targets[mark].hp
	advance(d,150)
	check(hp-d.targets[mark].hp==s.flock[0].power*2 and s.guard_end>150,"hunt before guard")
	check(s.flock[0].role=="" and s.links.is_empty(),"hunt delays role")
	advance(d,300)
	check(s.guard_end==0 and s.flashes.back().skill!="guard","guard expires")
	d=flock_case()
	s=d.mastery.traits
	d.apply_status(0,"bleed",1)
	d.apply_status(1,"frost",5)
	advance(d,150)
	check(s.flock[0].role=="blood","manual focus before stacks")
	d.targets[0].blood=0
	d.targets[2].hp=500
	advance(d,300)
	check(d.targets[2].hp==500-s.flock[0].power and s.flock[0].role=="blood","fallback preserves role")
	d.add_ward(5.,"test",200)
	d.take_player_damage(15.)
	d.pending_waves=[[0,1]]
	d.pending_wave_specs=[]
	check(d._advance_wave() and s.flock.is_empty() and s.guard_end==0 and s.rotation==0,"wave resets flock")
	d=flock_case()
	s=d.mastery.traits
	d.manual_focus=false
	d.apply_status(0,"bleed",1)
	d.apply_status(1,"frost",5)
	advance(d,150)
	check(s.flock[0].role=="arc","normalized stacks")
	d=flock_case()
	s=d.mastery.traits
	d.apply_status(0,"blight",3)
	d.targets[0].shield=100
	d.targets[0].shield_end=250
	advance(d,150)
	check(not s.flock[0].used and d.targets[1].blight==0,"blocked rot")
	d.targets[0].shield=0
	advance(d,300)
	check(s.flock[0].used and d.targets[1].blight==1,"spread after shield")
	d=flock_case()
	s=d.mastery.traits
	d.add_ward(5.,"test",200)
	d.take_player_damage(15.)
	d.locked_slots[1]=true
	advance(d,1)
	check(s.guard_end==0 and s.flock.is_empty(),"lost arm cancels dive")

func elemental():
	for branch in ["a","b"]:
		var d=make("seasons",branch)
		d.apply_status(0,"blight",4)
		if branch=="b":
			shoot(d)
			advance(d,60)
		shoot(d)
		var at:int=d.clock+(56 if branch=="a" else 46)
		advance(d,at-1)
		var before:int=d.targets[0].hp
		var shell:int=d.targets[0].shell
		var direct:=0
		for row in d.flights:
			if row[0]==at:direct+=row[4].dmg
		advance(d,at)
		var u=d.targets[0]
		var flash=d.mastery.traits.flashes.back()
		check(flash.reaction==("toxic" if branch=="a" else "thermal"),"reaction "+branch)
		check(before-u.hp==direct+(40 if branch=="a" else 24),"reaction replaces burst "+branch)
		if branch=="a":
			check(u.blight==0 and u.burn==1 and u.frost==2 and u.shell==shell-6,"poison spends one fire")
		else:
			check(u.blight==4 and u.burn==0 and u.frost==0 and u.shell==shell-roundi(shell*.35),"thermal leaves spores")
	var d=make("seasons","a",2)
	for u in d.targets:d.apply_status(d.targets.find(u),"blight",3)
	shoot(d)
	advance(d,90)
	for u in d.targets:check(u.burn>0 and u.frost>0,"dual target alternation")
	shoot(d)
	advance(d,d.clock+90)
	check(d.targets[0].blight+d.targets[1].blight==3,"one ignition per rain")
	for mode in ["ok","blocked","dry","low"]:
		d=make("venom","b",3)
		d.hp=d.max_hp-20
		d.targets[0].blight=0 if mode=="low" else 3
		if mode!="dry":d.apply_status(0,"bleed",1)
		shoot(d)
		advance(d,270)
		check(d.hp==d.max_hp-20 and d.targets[0].blight==(1 if mode=="low" else 4),"brood reserves spores")
		if mode=="blocked":
			d.targets[0].shield=1000
			d.targets[0].shield_end=300
		advance(d,271)
		check(d.targets[1].blight==(1 if mode=="ok" else 0) and d.flights.size()==(2 if mode=="ok" else 0),"fester "+mode)

func _init():
	elemental()
	flock_priorities()
	adaptive()
	combos()
	birds()
	stacks()
	rewards()
	print("WEAPON_TRAITS checks=",n," failures=",fail)
	quit(int(fail>0))
