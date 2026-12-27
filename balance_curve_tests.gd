extends SceneTree

const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")
var failures := 0
var checks := 0

func check(value:bool, label:String):
	checks+=1
	if not value:
		failures+=1
		printerr("FAIL ", label)

func check_healing(f,expected:int,label:String):
	f.hp=20
	f.heal_player(40.0,"balance_check")
	check(f.hp==20+expected,label)

func check_fission():
	for tier in [0,3,5]:
		var sim=Circuit.new([10,-1,32,-1,11,-1],true,false)
		sim.effects[2]={"tier":tier,"branch":"alt_haste" if tier>=3 else "","branch5":"alt_ward" if tier>=5 else ""}
		sim.cd[4]=300
		sim.begin(0,Circuit.NORMAL,sim.root_event(0))
		check(sim.cd[4]==(150 if tier>=3 else 200),"fission cooldown %d"%tier)
		var amount:=5.0 if tier==5 else (2.0 if tier==3 else 0.0)
		check(is_equal_approx(sim.ward,amount*1.1*(1.0+0.03*tier)),"fission ward %d"%tier)
		var previous=sim.ward
		sim.begin(4,Circuit.FREE,sim.root_event(4))
		check(sim.ward==previous,"free cast must not add ward")
	for health in [49,50,51]:
		var duo=Circuit.new([10,-1,32,-1,11,-1],true,false)
		duo.hp=health
		duo.effects[2]={"tier":3,"branch":"alt_haste"}
		duo.begin(4,Circuit.NORMAL,duo.root_event(4))
		check(is_equal_approx(duo.ward,(4.0 if health<=50 else 2.0)*1.1*1.09),"fission threshold %d"%health)
	var single=Circuit.new([10,-1,32,-1,-1,-1],true,false)
	single.effects[2]={"tier":3,"branch":"alt_haste"}
	single.begin(0,Circuit.NORMAL,single.root_event(0))
	check(single.ward==0.0,"one arm keeps fallback")

func check_ice():
	for item in [[0,"cryo_spike",4],[0,"cryo_dome",12],[1,"jelly_storm",11],[1,"jelly_rest",11],[2,"reactor_zero",18],[4,"fin_armor",14]]:
		var sim=Circuit.new([13,19,30,33,26,68],false,false)
		var slot:int=item[0]
		sim.effects[slot]={"tier":8,"branch8":item[1]}
		sim.targets.clear()
		sim.targets.append(sim.unit(500))
		sim.hp=50
		sim._organ_ultimate(slot,0)
		var bonus:=1.24 if slot in [1,2] else 1.0
		check(is_equal_approx(sim.ward,float(item[2])*1.1*bonus),item[1]+" ward")
		if slot==4:check(sim.hp==51,"fin armor healing")

func _initialize():
	check_ice()
	check_fission()
	var r = Run.new(Lab.new("",false)).r
	var f = Fight.new(Circuit.FIRE)
	for z in ["reef","bell","furnace","spire","chamber"]:
		r.zone=z
		for room in ["A","G","H"]:
			r.room=room
			var life := 0.0
			var power := 0.0
			for d in range(1,5):
				r.depth=d
				f.enter(r)
				var label="%s %s %d" % [z,room,d]
				check(f._depth_hp_mul()>life, label+" life")
				check(f._depth_dmg_mul()>=power, label+" skill")
				life=f._depth_hp_mul()
				power=f._depth_dmg_mul()
				check_healing(f,30 if d==4 and room=="H" else 40,label+" healing")
				if z=="furnace" and d==2:
					check(is_equal_approx(f._depth_sh_mul(),1.05),label+" shield")
				if room=="H" and z in ["reef","bell"] and d<4:
					check(f._make_enemy(4,0).atk_max<=(260 if z=="reef" else 300),label+" attack")
	r.zone="reef"
	r.depth=1
	r.tutorial_segment=true
	f.enter(r)
	check(f.room_curve.is_empty() and f._depth_hp_mul()==1.0,"tutorial")
	r.tutorial_segment=false
	r.depth=4
	f.enter(r)
	check(is_equal_approx(f._depth_hp_mul(),4.02),"reef boss")
	r.tutorial_segment=true
	f.enter(r)
	check_healing(f,40,"tutorial healing")
	r.tutorial_segment=false
	r.room="X"
	r.rift_source="bell"
	f.enter(r)
	check(f.room_curve.is_empty() and is_equal_approx(f._depth_hp_mul(),1.88),"rift")
	check_healing(f,40,"rift healing")
	r.zone="endless"
	r.room="A"
	f.enter(r)
	check(f.room_curve.is_empty() and is_equal_approx(f._depth_hp_mul(),1.6),"endless")
	check_healing(f,40,"endless healing")
	print("balance_curve ",checks," checks, failures ",failures)
	quit(1 if failures else 0)
