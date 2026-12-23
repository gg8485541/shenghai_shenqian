extends SceneTree
const Lab=preload("res://lab_data.gd")
const Run=preload("res://reef_run.gd")
const PATH="user://reef_isolated_run_test.json"
var lab=Lab.new(PATH,true)
var run
var checks=0
var fails=0

func check(b,msg):
	checks+=1
	if not b:
		printerr("FAIL: "+msg)
		fails+=1

func reload_store():
	lab=Lab.new(PATH,true)
	lab.load_save()
	run=Run.new(lab)

func _init():
	lab.record_boss(true,0)
	lab.claim_gift("return_rend")
	lab.put_growth(1)
	lab.collect_work(0)
	lab.choose_branch(1,"pierce_burn_3")
	lab.collect_work(1)
	reload_store()
	check(lab.wear_work(0) and lab.combat_effects()[0].branch=="return_rend","branch one")
	check(lab.wear_work(1) and lab.combat_effects()[0].branch=="pierce_burn_3","branch two")
	check(lab.circuit_parts()==[0,-1,-1,-1,-1,-1],"no fake fire fallback")
	for p in [2,4,6,7,8]:
		lab.equip(lab.add_organ(p))
	check(lab.circuit_parts()==[0,2,4,6,7,8],"equipped real 6-slot build")
	for room in ["A","C","D","E","H"]:
		run.start_room(room)
		reload_store()
		var f=Run.Fight.new(lab.circuit_parts(),true,true,50,0,true,lab.combat_effects())
		f.enter(run.r)
		check(f.room==("G" if room=="E" else room),"resume room")
		while not f.over() and f.clock<5000:f.tick()
		check(f.hp>0 and f.over(),"room win")
		run.settle(f)
		var amount=lab.data.organs.size()
		reload_store()
		run.settle(f)
		check(lab.data.organs.size()==amount,"no duplicate")
	check(run.r.phase=="bell" and lab.data.nutrition==24,"boss save")
	check(run.candidates()==["irritable"],"pending instinct")
	check(lab.data.genes.has("2"),"toad unlocked")
	run.deeper()
	reload_store()
	check(run.r.depth==2 and run.r.phase=="fight","deeper")
	var loss=Run.Fight.new()
	loss.enter(run.r)
	loss.hp=0
	run.settle(loss)
	run.finish()
	reload_store()
	check(lab.data.reef.is_empty() and lab.data.growth.steps==0 and lab.data.nutrition==24,"loss keeps rewards")
	for n in 3:
		var kit=Run.Fight.FIRE.duplicate()
		if n==2:kit[5]=9
		var f=Run.Fight.new(kit)
		run.r.room="H"
		f.enter(run.r)
		f.sample=n
		f.next_hit=490
		f.targets[0].hp=100000
		f.targets[0].shell=100000
		for i in 1200:f.tick()
		check(f.messages.size()>0 and (n!=1 or (f.special and not f.molted)),"sample "+str(n))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("Reef persistence & trials: ",checks," checks, ",fails," failures")
	quit(fails)
