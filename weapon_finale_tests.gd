extends "res://weapon_traits_tests.gd"

func cast(id:String,b:String,level:int):
	var d=make(id,b,3,level)
	var calls:=3
	if id=="hunt" and b=="a":calls=5
	if (id=="gun" or id=="aegis") and b=="b":calls=4
	if id=="aegis" and b=="a":calls=2
	for turn in calls:
		if id=="aegis":d.player_statuses.burn=1 if b=="b" else 4
		var start:int=d.clock
		W.fire(d,1)
		var expected:=level==15 and turn+1==calls
		check(d.mastery.finale.casts.size()==int(expected),id+b+" activation "+str(turn))
		if expected:
			check(d.mastery.awakenings[id]==1 and d.mastery.finale.casts[0].id==id,"one root "+id)
			if id=="aegis" and b=="b":check(d.flights.size()==1 and d.flights[0][4].shape=="seal","single accumulated seal")
		advance(d,start+105)
		if id=="swords" and b=="b":
			d.hit(0,20,1)
			advance(d,start+340)
			d._step_reactions_and_emergencies()
		advance(d,start+500)
		check(d.mastery.finale.casts.is_empty(),id+" cleanup")
	check(d.mastery.serial==calls,"no extra casts")

func cancel():
	for mode in ["change","lock","wave","replace"]:
		var d=make("seasons","a",3,15)
		for k in 3:shoot(d)
		check(not d.mastery.finale.casts.is_empty(),"active")
		match mode:
			"change":d.effects[1].weapon="gun"
			"lock":d.locked_slots[1]=true
			"wave":
				d.pending_waves=[[0,1]]
				d.pending_wave_specs=[]
				d._advance_wave()
			"replace":d.targets[0]=d.targets[0].duplicate(true)
		advance(d,d.clock+1)
		check(d.mastery.finale.casts.is_empty(),"cancel "+mode)

func purify():
	var d=make("aegis","b",1,15)
	for k in 4:
		if k==0:d.player_statuses.burn=1
		shoot(d)
	check(d.mastery.awakenings.is_empty() and d.mastery.progress["1:aegis"].purges==1,"no false progress")
	d.effects[1].weapon_picks["10"]="a"
	shoot(d)
	check(not d.mastery.progress["1:aegis"].has("purges"),"branch reset")

func _init():
	for id in W.Evolution.SPECIAL:
		for b in ["a","b"]:
			for level in [10,15]:cast(id,b,level)
	cancel()
	purify()
	print("FINALE_TESTS checks=",n," failures=",fail)
	quit(int(fail>0))
