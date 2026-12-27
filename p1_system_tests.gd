extends SceneTree
const Lab=preload("res://lab_data.gd")
const Run=preload("res://reef_run.gd")
const Sim=preload("res://circuit.gd")
var checks:=0
var failures:=0
var path:="user://p1_system_%d.json"%OS.get_process_id()

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _init():
	run.call_deferred()

func setup_lab(l):
	l.data.boss_wins=1
	l.data.bell_unlocked=true
	l.data.bell_wins=1
	l.data.nutrition=100
	l.data.genes={"0":true,"1":true,"2":true}
	for pid in [0,2,4,6,28,8]:l.equip(l.add_organ(pid))
	l.start_culture("drill_stomach",null,"",111,"stable")
	l.start_culture("drill_sickle",null,"",1234,"stable")

func battle(r,room):
	if room!="":r.start_room(room)
	var f:=Run.Fight.new(r.lab.circuit_parts(),true,true,0,0,true,r.lab.combat_effects(),{},"heart_ichor")
	f.enter(r.r)
	return f

func test_carrier():
	var l:=Lab.new(path,true)
	setup_lab(l)
	check(l.active_cultures().size()==2,"two projects")
	check(l.cycle_embryo() and l.selected_embryo()==l.data.cultures[1],"choose second")
	l.load_save()
	check(l.selected_embryo()==l.data.cultures[1],"choice persists")
	var r:=Run.new(l)
	r.r.seed=42
	var f=battle(r,"A")
	check(f.incubator_has_embryo and f.ward==8,"carried 8")
	while not f.over() and f.clock<6000:f.tick()
	check(f.over() and f.hp>0,"real wave win")
	r.settle(f)
	r.settle(f)
	check(l.data.cultures[0].progress==10 and l.data.cultures[1].progress==30,"single selected x3 once")
	l.data.cultures[1].progress=215
	f=battle(r,"B")
	l.load_save()
	r=Run.new(l)
	f=battle(r,"")
	check(l.data.cultures[1].progress==215,"reload in battle")
	r.settle(f)
	check(l.data.cultures[1].status=="done" and r.r.hatch_pending,"carry one blast")
	var uid=l.data.cultures[1].organ_uid
	l.load_save()
	r=Run.new(l)
	f=battle(r,"D")
	check(Sim.WardLayers.source_total(f.ward_ledger,"incubator")==14 and not f.incubator_has_embryo,"empty after hatch")
	check(f.history.filter(func(e):return e[4]=="hatch").size()==1,"one volley on reload")
	for t in f.targets:check(t.hp<t.maximum,"whole row hit")
	r.settle(f)
	f=battle(r,"G")
	check(not r.r.hatch_pending and l.data.cultures[1].organ_uid==uid and f.dealt==0,"no repeat no switching")
	l=Lab.new("",false)
	setup_lab(l)
	l.data.cultures[0].progress=40
	r=Run.new(l)
	r.r.seed=42
	f=battle(r,"X")
	var wave=f._advance_wave()
	# 反震可能在破壳攻击命中后立即消耗护膜，检查本波发放事件。
	check(wave and f.dealt>0 and f.history.any(func(e):return e[4]=="incubator" and "14" in e[1]),"second wave hatches in room")
	r.settle(f)
	check(not r.r.hatch_pending and l.data.cultures[1].progress==20,"two waves credited no spare shot")
	l=Lab.new("",false)
	setup_lab(l)
	l.data.cultures[0].progress=40
	r=Run.new(l)
	f=battle(r,"H")
	f.targets[0].hp=0
	r.settle(f)
	check(l.data.cultures[0].status=="done" and not r.r.hatch_pending,"boss hatch cannot carry")
	l=Lab.new("",false)
	setup_lab(l)
	r=Run.new(l)
	r.r.mutations=["mut_pact_incubate"]
	f=battle(r,"A")
	r.settle(f)
	check(l.data.cultures[0].progress==45 and l.data.cultures[1].progress==15,"pact x1.5")
	f=battle(r,"B")
	f.hp=0
	r.settle(f)
	check(l.data.cultures[0].progress==45 and not r.r.hatch_pending,"lost wave")
	l=Lab.new("",false)
	setup_lab(l)
	l.unequip(4)
	r=Run.new(l)
	f=battle(r,"A")
	r.settle(f)
	check(not f.incubator_has_embryo and f.ward==0 and l.data.cultures[0].progress==10,"no backpack")
	l=Lab.new("",false)
	setup_lab(l)
	l.data.cultures[0].umbilical="bleed"
	l.data.cultures[0].progress=35
	r=Run.new(l)
	r.r.seed=42
	f=battle(r,"X")
	f.umb_tags.bleed=true
	f._advance_wave()
	r.settle(f)
	check(l.data.cultures[0].status=="done" and l.data.cultures[0].umbilical_hits==1 and not r.r.hatch_pending,"umbilical once per wave and hatch")
	l=Lab.new("",false)
	setup_lab(l)
	l.cycle_embryo()
	l.cycle_embryo()
	r=Run.new(l)
	f=battle(r,"A")
	r.settle(f)
	check(not f.incubator_has_embryo and f.ward==14 and l.data.cultures[0].progress==10,"empty by choice")
	for suffix in ["",".prev",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)

func test_automation():
	var l:=Lab.new("",false)
	l.data.boss_wins=1
	l.data.hunt=1
	l.data.deep_clear=true
	var r:=Run.new(l)
	r.r.seed=42
	r.start_room("A")
	r.r.path="B"
	r.r.hunt_rooms=["F_B"]
	for row in [["seed_ossmodula",64,65],["seed_chitin_limb",42,43],["",49,50]]:
		l.data.gene_seeds.frame=row[0]
		for i in [1,2]:
			r.r.hp=row[i]
			check(r.recommended_branch("rest",2,row[i],false)==("E" if i==1 else "F"),["route",row,i])
			check(r.chain_stop_reason(1).is_empty()==(i==2),["chain",row,i])
	r._record_battle_loot({"kind":"organ","part":1})
	check(r.recommended_branch("rest",2,99,false)=="E" and not r.chain_stop_reason(2).is_empty(),"stop hunt")
	r.r.hunt_complete=false
	l.put_growth(l.add_organ(1))
	check(not r.chain_stop_reason(1).is_empty() and r.chain_stop_reason(2).is_empty(),"growth opt-in")
	l.data.cultures=[{"status":"awaiting_choice"}]
	check(r.chain_stop_reason(2)=="胚胎待揭晓","pending culture")
	l.data.cultures=[]
	r.r.zone="bell"
	check(not r.can_reserve_chain(),"chapter specific clearance")

func test_tide():
	var l:=Lab.new("",false)
	l.data.bell_unlocked=true
	l.data.furnace_unlocked=true
	var pairs:={}
	for serial in range(1,101):
		var b:=l._rotate_tide_bounty(serial)
		pairs[b.zone+b.echo]=true
	check(pairs.size()==9,"three zones x three echoes")
	for key in ["spire_unlocked","chamber_unlocked"]:
		l.data[key]=true
		pairs.clear()
		for serial in range(1,61):
			var b:=l._rotate_tide_bounty(serial)
			pairs[b.zone+b.echo]=true
		check(pairs.size()==(12 if key=="spire_unlocked" else 15),["coverage",key])
	var r:=Run.new(l)
	for z in ["reef","bell","furnace","spire","chamber"]:
		for echo in ["","bell","furnace","spire"]:
			r.r.zone=z
			l.data.tide_bounty={"zone":z,"echo":echo,"serial":4,"accepted":echo!=""}
			r.start_room("A")
			var f:=Run.Fight.new()
			f.enter(r.r)
			var same:bool=echo==z or (z=="chamber" and echo in ["bell","spire"])
			check((f.next_same_echo>=0)==same,[z,echo,"same"])
			f.clock=510
			f._step_environment()
			check(f.bell_chimes==int(z in ["bell","chamber"] or echo=="bell") and f.pool_pulses==int(z=="furnace" or echo=="furnace") and f.tide_pulses==int(z in ["spire","chamber"] or echo=="spire"),[z,echo,"native and bounty"])
			if same:
				f.clock=f.next_same_echo
				f._step_environment()
				check({"bell":f.bell_chimes,"furnace":f.pool_pulses,"spire":f.tide_pulses}[echo]==2,[z,"separate second pulse"])
	l.data.tide_bounty={"zone":"bell","echo":"spire","serial":42,"accepted":false}
	r.r.zone="bell"
	r.start_room("A")
	check(r.r.tide_echo=="" and l.data.tide_bounty.serial==42,"declined")
	l.accept_tide_bounty()
	r.start_room("A")
	check(r.r.tide_echo=="spire" and l.data.tide_bounty.serial==42,"accepted no reroll")
	check(l.settle_tide_bounty_on_clear("bell").get("ember_slag",0)==2 and l.data.tide_bounty.serial==43 and not l.data.tide_bounty.accepted,"payout rotates")

func sim(pid,b3,b5):
	var l:=Lab.new("",false)
	var slot:=Lab.Registry.slot_of(pid)
	var uid:=l.add_organ(pid)
	l.equip(uid)
	l.data.sockets[slot]=5
	l.choose_branch(uid,b3,3)
	l.choose_branch(uid,b5,5)
	var parts=[0,2,4,6,7,8]
	parts[slot]=pid
	var f:=Run.Fight.new(parts,true,true,0,0,true,l.combat_effects(),{},"heart_ichor")
	f.creatures=[0,1]
	check(f.branch_is(slot,b3) and f.branch_is(slot,b5),[pid,b3,b5])
	return f

func test_branches():
	var f=sim(1,"moon_blight","moon_haste_off")
	f.targets[0].blood=2
	f.cd[1]=150
	f.perform(0,f.root_event())
	check(f.targets[0].blight==1 and f.cd[1]==90,"moon blight and offhand")
	f=sim(1,"execute_chase","reap_feed_egg")
	f.targets[0].maximum=2000
	f.targets[0].hp=500
	f.targets[0].blood=5
	f.perform(0,f.root_event())
	check(f.eggs==1 and f.extra_hits.size()==1,"execute and egg")
	for opt in [0,1]:
		f=sim(10,["saw_shatter","saw_frost"][opt],["break_ward_head","full_saw_egg"][opt])
		f.targets[0].shield=2
		f.targets[0].shield_end=100
		f.cd[3]=160
		f.perform(0,f.root_event())
		for n in 4:
			f.clock=n*15
			f.impacts()
		if opt==0:check(f.cd[3]==100 and f.targets[0].shell<=44,"last shatter and head haste")
		else:check(f.eggs==1 and f.targets[0].frost==1,"saw egg and frost once")
	f=sim(51,"spike_break","delay_haste_off")
	f.targets[0].windup=40
	f.cd[1]=120
	f._step_reactions_and_emergencies()
	check(f.targets[0].windup==85 and f.cd[1]==60 and f.targets[0].shell<=48,"ear delay and armor")
	f=sim(51,"short_chirp_aoe","spike_stasis")
	f.targets[0].windup=40
	f._step_reactions_and_emergencies()
	check(f.targets[0].stasis==1,"spike stasis")
	f.cd[3]=0
	f.targets[0].windup=0
	f.wait_start[3]=0
	f.clock=151
	f._step_reactions_and_emergencies()
	check(f.targets[1].hp<55,"short chirp secondary")
	for opt in [0,1]:
		f=sim(56,["charge_break","kaleidoscope_split"][opt],["mirror_followup","light_heal"][opt])
		f.hp=50
		for i in 10:f.deliver_enemy_projectile(42,0,4,i==9)
		if opt==0:check(f.extra_hits.size()==1 and f.targets[0].shell<=42,"mirror once+poise")
		else:check(f.targets[1].hp<55 and f.hp==55,"mirror split and heal")
	for opt in [0,1]:
		f=sim(28,["hatch_heavy","shell_thick_ward"][opt],["hatch_haste_torso","hatch_pressure"][opt])
		f.cd[2]=150
		f.incubator_hatch_blast=true
		f._open_carrier()
		if opt==0:check(f.cd[2]==50 and f.dealt>=96,"heavy and torso")
		else:check(f.ward==20 and f.pressure==12,"thick and pressure")

func snap(scene,label):
	scene.queue_redraw()
	await process_frame
	await process_frame
	if "--p1-capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/p1-"+label+".png")

func test_scenes():
	var bench=load("res://lab.tscn").instantiate()
	root.add_child(bench)
	bench.set_process(false)
	bench.sound.muted=true
	setup_lab(bench.lab)
	bench.run_action("tab_culture")
	bench.run_action("carrier")
	await snap(bench,"culture")
	check(bench.lab.selected_embryo()==bench.lab.data.cultures[1],"UI choose slot 2")
	bench.run_action("carrier")
	check(bench.lab.selected_embryo().is_empty(),"UI empty")
	bench.queue_free()
	await process_frame
	var scene=load("res://reef.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.sound.muted=true
	setup_lab(scene.store)
	scene.store.data.deep_clear=true
	scene.store.data.gene_seeds.frame="seed_ossmodula"
	scene.trip.hp=65
	scene.act("chain")
	await snap(scene,"start")
	check(scene.chain==1,"reserve")
	scene.show_page("bell")
	check(scene.timeout==5,"five second countdown")
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(scene.chain==0 and scene.timeout<0,"focus clears")
	scene.chain=2
	scene.trip.hp=64
	scene.show_page("bell")
	check(scene.timeout<0 and scene.chain==0 and "50%" in scene.trip.stop,"under threshold")
	scene.trip.stop=""
	scene.trip.zone="chamber"
	scene.store.data.tide_bounty={"zone":"chamber","echo":"furnace","serial":9,"accepted":true}
	scene.enter_room("A")
	await snap(scene,"bounty")
	check(scene.d.next_pool>0 and scene.d.next_tide>0 and scene.d.next_bell>0,"real chapter timers")
	scene.queue_free()
	await process_frame

func run():
	test_carrier()
	test_automation()
	test_tide()
	test_branches()
	await test_scenes()
	check(checks==117,"complete test count")
	print("P1_SYSTEM checks=",checks," failures=",failures)
	quit(1 if failures else 0)
