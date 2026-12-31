extends "res://mastery_gun_tests.gd"
const Lab=preload("res://lab_data.gd")

func storage():
	var path:="user://sword_rank_%d.json"%Time.get_ticks_usec()
	var lab=Lab.new(path,true)
	lab.equip_to_slot(lab.add_organ(10),0)
	# Every weapon exposed by the workshop must survive a save round trip.
	for id in W.Evolution.SPECIAL:
		lab.data.weapon_rack[id]={"quality":"gold","level":9,"picks":{"3":"a","5":"b"}}
		check(lab.set_weapon(0,id),"equip")
		check(not lab.choose_weapon_evolution(id,10,"a"),"locked")
		lab.data.weapon_scrap=9999
		check(lab.upgrade_weapon(id) and lab.choose_weapon_evolution(id,10,"a"),"unlock")
		lab.load_save()
		check(lab.combat_effects()[0].weapon_picks=={"3":"a","5":"b","10":"a"},"roundtrip "+id)
		check(lab.choose_weapon_evolution(id,10,"b") and lab.weapon_info(id).picks["10"]=="b","switch")
		lab.load_save()
		check(lab.combat_effects()[0].weapon_picks["10"]=="b","branch B reload "+id)
		check(lab.choose_weapon_evolution(id,10,"b") and lab.weapon_info(id).picks=={"3":"a","5":"b"},"clear")
	check(W.Evolution.valid_picks("disc",15,{"10":"b"}).is_empty(),"unrelated")
	for suffix in ["",".prev"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func step_to(d,t):
	while d.clock<t:
		d.clock+=1
		d.impacts()

func trials(id,b,lv):
	var d=setup(b,lv,"gold","","",3)
	d.effects[1].weapon=id
	d.targets[2].hp=4000
	var storing:bool=id=="hunt" and b=="a"
	var interval:=5 if storing else 3
	for turn in range(1,interval*2+1):
		d.clock=turn*500
		W.fire(d,1)
		W.fire(d,1)
		var trigger:bool=turn%interval==0
		var awake:bool=lv==15 and trigger
		var expected:int=1
		if storing and trigger:expected+=1 if awake else 5
		if id=="seasons":expected=(6 if b=="a" else 2)+(2 if awake else 0)
		check(d.flights.size()==expected and d.mastery.serial==turn,"one root "+id+b)
		var ids:={}
		var dmg:=0
		for row in d.flights:
			var m:Dictionary=row[4]
			check(m.mastery.awake==awake and not ids.has(m.event_id),"unique segment")
			ids[m.event_id]=true
			if id=="hunt":check(row[1]==2,"lowest ratio")
			dmg+=m.dmg
		var hp:int=d.targets[2].hp
		step_to(d,turn*500+120)
		check(d.flights.is_empty(),"drain")
		if id=="hunt":check(hp-d.targets[2].hp==dmg+(12 if b=="b" else 0),"one execute bonus")
		else:
			var u:Dictionary=d.targets[0]
			if b=="b" and turn%2==0 and not awake:
				check(u.fire_end==0 and u.frost==0,"thermal consumes both elements")
			else:
				check(u.fire_end>d.clock and (u.frost_end>d.clock or u.ice_crack_end>d.clock),"fresh elements or six-stack fracture")

func cancellation():
	for id in ["hunt","seasons"]:
		for mode in ["lock","reuse","change","wave"]:
			var d=setup("a",15,"gold","","",1)
			d.effects[1].weapon=id
			W.fire(d,1)
			match mode:
				"lock":d.locked_slots[1]=true
				"reuse":d.targets[0]=d.targets[0].duplicate(true)
				"change":d.effects[1].weapon_picks["10"]="b"
				"wave":
					d.pending_waves=[[0,1]]
					d.pending_wave_specs=[]
					check(d._advance_wave(),"advance")
			var before=d.targets[0].hp
			step_to(d,120)
			check(before==d.targets[0].hp and d.flights.is_empty(),"cancel "+mode)

func _init():
	storage()
	for id in ["hunt","seasons"]:
		for branch in ["a","b"]:
			for lv in [10,15]:trials(id,branch,lv)
	cancellation()
	print("SWORD_RANK checks=",n," failures=",fail)
	quit(int(fail>0))
