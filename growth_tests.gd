extends SceneTree
const Lab=preload("res://lab_data.gd")
const Sim=preload("res://circuit.gd")
var count=0
var failed=0

func check(ok,label):
	count+=1
	if not ok:
		printerr("FAIL ",label)
		failed+=1

func fixture(branch="",innate="",instinct="",slot=0,dummy=0):
	var fx={slot:{"part":Sim.FIRE[slot],"branch":branch,"innate":innate,"instinct":instinct}}
	return Sim.new(Sim.FIRE,false,false,0,dummy,false,fx)

func strike(sim,slot=0):
	sim.perform(slot,sim.root_event())
	if slot==1:
		sim.next_hit=sim.clock
		sim.enemy_step()

func advance(sim,n):
	for i in n:sim.tick()

func _init():
	run.call_deferred()

func run():
	var lab=Lab.new(Lab.SAVE,false)
	lab.record_boss(true,0)
	check(lab.combat_effects()[0].branch=="","unranked")
	lab.claim_gift("return_rend")
	check(lab.combat_effects()[0].branch=="return_rend","gift")
	lab.select_preset(0)
	check(lab.combat_effects().is_empty(),"empty slots")
	lab.select_preset(1)
	var uid=lab.add_organ(0,"blue","twin")
	lab.equip(uid)
	check(lab.combat_effects()[0].branch=="return_rend","inherited tier")
	lab.choose_branch(uid,"pierce_burn_3")
	lab.put_growth(uid)
	lab.grow(true)
	lab.grow(true)
	lab.withdraw_growth("jealous")
	var fx=lab.combat_effects()
	check(fx[0].instinct=="jealous" and fx[0].innate=="twin" and fx[0].branch=="pierce_burn_3","instance")
	check(Sim.new(Sim.BROOD,true,true,0,0,true,fx).effects.is_empty(),"wrong part")
	var a=fixture()
	var b=fixture("pierce_burn_3")
	strike(a)
	strike(b)
	check(a.targets[0].burn==3 and b.targets[0].burn==6,"ignition")
	strike(b)
	check(b.targets[0].burn==8,"burn cap")
	a=fixture("return_rend")
	strike(a)
	advance(a,23)
	check(a.targets[0].shell==39,"before return")
	a.tick()
	check(a.targets[0].shell==7 and a.dealt==68,"return rip")
	a=fixture("guard_saw","","",1)
	strike(a,1)
	check(a.hp==100 and a.dealt==44 and a.targets[0].shell==36,"saw")
	a=fixture("guard_push","","",1)
	strike(a,1)
	check(a.cd[0]==230 and a.next_hit==495 and a.hp==100,"push")
	a=fixture("guard_saw","","",1,1)
	advance(a,531)
	check(a.hp==100 and a.barrier==null,"safe dummy")
	a=fixture("","twin")
	a.linked=true
	a.targets[0].shell=25
	strike(a)
	advance(a,44)
	check(a.dealt==56,"echo delay")
	a.tick()
	check(a.dealt==67 and a.extra_hits.is_empty() and a.requests.is_empty() and a.pending[4]==null and a.pressure==0 and a.casts.is_empty(),"echo isolation")
	a=fixture("","regrowth")
	a.hp=41
	strike(a)
	check(a.dealt==56,"healthy")
	a=fixture("","regrowth")
	a.hp=40
	strike(a)
	check(a.dealt==70 and a.targets[1].hp==13,"splash")
	a=fixture("","hunger")
	strike(a)
	check(a.hunger[0]==1,"hunger increments")
	strike(a)
	check(a.dealt==114 and a.hunger[0]==0,"kill reset")
	a=fixture("","","irritable")
	a.tick()
	check(a.stats[0][0]==1 and a.cd[0]==350 and a.pressure==10 and a.pressure_fraction==8,"instant")
	for i in 4:a.begin(0,Sim.NORMAL,a.root_event())
	check(a.pressure==54 and a.pressure_fraction==0,"exact pressure over five casts")
	a.begin(0,Sim.FREE,a.root_event())
	check(a.pressure==54,"copies do not charge")
	a=fixture("guard_saw","twin","irritable",1)
	advance(a,575)
	check(a.stats[1][0]==2 and a.extra_hits.is_empty() and a.hp==100,"shield open and echo")
	a=fixture("","hunger","",0,1)
	for i in 8:strike(a)
	check(a.hunger[0]==5,"hunger capped")
	a=fixture("","","jealous")
	strike(a)
	check(a.targets[1].shell==27 and a.targets[0].shell==39,"healer first")
	a=fixture("","","jealous")
	a.manual_focus=true
	strike(a)
	check(a.targets[1].shell==39 and a.targets[0].shell==39,"manual")
	# 非 0/2 号器官通用先天词缀（twin / regrowth / hunger）
	var gt=Sim.new([1,-1,-1,-1,-1,-1],false,false,0,0,false,{0:{"part":1,"branch":"","innate":"twin","instinct":""}})
	gt.targets[0].hp=200; gt.targets[0].maximum=200
	gt.perform(0,gt.root_event(0))
	advance(gt,44)
	check(gt.dealt==21,"generic twin delay")
	gt.tick()
	check(gt.dealt==29 and gt.extra_hits.is_empty(),"generic twin echo")
	var gr1=Sim.new([1,-1,-1,-1,-1,-1],false,false,0,0,false,{0:{"part":1,"branch":"","innate":"regrowth","instinct":""}})
	gr1.hp=41
	gr1.perform(0,gr1.root_event(0))
	check(gr1.targets[1].hp==55,"generic regrowth healthy")
	var gr2=Sim.new([1,-1,-1,-1,-1,-1],false,false,0,0,false,{0:{"part":1,"branch":"","innate":"regrowth","instinct":""}})
	gr2.hp=40
	gr2.perform(0,gr2.root_event(0))
	check(gr2.dealt==32 and gr2.targets[1].hp==44,"generic regrowth splash")
	var gh=Sim.new([1,-1,-1,-1,-1,-1],false,false,0,0,false,{0:{"part":1,"branch":"","innate":"hunger","instinct":""}})
	gh.targets[0].hp=45; gh.targets[0].maximum=45
	gh.perform(0,gh.root_event(0))
	check(gh.dealt==21 and gh.hunger[0]==1,"generic hunger stack 1")
	gh.targets[0].blood=0
	gh.perform(0,gh.root_event(0))
	check(gh.dealt==44 and gh.hunger[0]==2,"generic hunger stack 2")
	gh.targets[0].blood=0
	gh.perform(0,gh.root_event(0))
	check(gh.hunger[0]==0,"generic hunger kill reset")
	var gh_cap=Sim.new([1,-1,-1,-1,-1,-1],false,false,0,1,false,{0:{"part":1,"branch":"","innate":"hunger","instinct":""}})
	for i in 8:gh_cap.perform(0,gh_cap.root_event(0))
	check(gh_cap.hunger[0]==5,"generic hunger capped")
	var room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.sound.muted=true
	room.use_loadout(lab)
	room.reset()
	check(room.d.effects==fx,"room snapshot")
	room.run_action("fire")
	check(room.d.effects.is_empty(),"baseline")
	room.run_action("equipped")
	for i in 620:
		if i in [100,200,310]:room.run_action("target")
		room.time+=.01
		room.step_model()
		if i==452 and DisplayServer.get_name()!="headless":
			room.queue_redraw()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/growth-preview.png")
	var original=room.d
	if DisplayServer.get_name()!="headless":
		room.paused=true
		room.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/growth-report-preview.png")
		room.paused=false
	room.replay()
	while room.d.clock<original.clock:room.step_model()
	check(room.d.history==original.history and room.d.targets==original.targets and room.d.cd==original.cd and room.d.casts==original.casts,"replay")
	room.finish_replay()
	room.queue_free()
	await process_frame
	print("Growth checks: ",count," failures: ",failed)
	quit(failed)
