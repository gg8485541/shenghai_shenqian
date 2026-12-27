extends SceneTree
# 隔离存档。图形模式和无头模式都必须真正绘制两波敌人。
const Lab=preload("res://lab_data.gd")
const Run=preload("res://reef_run.gd")
const Sim=preload("res://circuit.gd")
const Reg=preload("res://organ_registry.gd")
var failures:=0
var checks:=0
var path:="user://p0_release_%d.json"%Time.get_ticks_usec()

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _init():
	run.call_deferred()

func test_storage():
	var l:=Lab.new(path,true)
	l.data.nutrition=17
	check(l.save(),"initial save")
	l.data.nutrition=49
	check(l.save(),"replace existing")
	check(int(Lab.read_snapshot(path+".prev").data.nutrition)==17,"verified previous save")
	check(Lab.write_verified(path+".tmp","{"),"simulate torn temp")
	l.load_save()
	check(l.data.nutrition==49,"valid main wins")
	Lab.write_verified(path,"{")
	l.load_save()
	check(l.data.nutrition==17,"recover damaged main")
	var menu=load("res://menu.tscn").instantiate()
	menu.path=path
	root.add_child(menu)
	check(menu.exists and menu.resume_scene=="arena" and menu.notice!="","menu sees recovery")
	menu.queue_free()
	check(l.save() and Lab.read_snapshot(path).suffix=="","repair on next save")
	DirAccess.remove_absolute(path)
	l.load_save()
	check(l.data.nutrition==17,"recover missing main")
	check(l.save(),"republish missing main")
	var old:=FileAccess.get_file_as_string(path)
	check(DirAccess.make_dir_absolute(path+".tmp")==OK,"block temp")
	l.data.nutrition=8
	check(not l.save() and l.save_error!="" and FileAccess.get_file_as_string(path)==old,"failed write keeps main")
	l.data.spire_unlocked=true
	l.add_catalyst("aberrant_fluid",1)
	l.add_organ(10)
	l.add_organ(1)
	var materials=[l.add_organ(10),l.add_organ(1)]
	check(l.chaos_stitch(materials,10)<0 and l.data.organs.size()==4 and l.catalyst_count("aberrant_fluid")==1,"failed forge rolls back")
	DirAccess.remove_absolute(path+".tmp")
	check(l.save() and l.save_error=="","retry")
	var restored:=Lab.new(path,true)
	restored.load_save()
	check(restored.data.nutrition==8 and restored.data.organs.size()==4,"retry persisted")
	var forged:=restored.chaos_stitch(materials,10)
	check(forged>0,"forge after recovery")
	restored.load_save()
	check(restored.organ(forged).sub_action=="chaos_maggot_tail" and restored.catalyst_count("aberrant_fluid")==0,"reload keeps mechanism and cost")
	check(restored.chaos_stitch(materials)<0,"spent uids cannot be reused")
	var good:=FileAccess.get_file_as_string(path)
	DirAccess.remove_absolute(path+".prev")
	check(DirAccess.make_dir_absolute(path+".prev")==OK,"block backup")
	check(not restored.set_organ_lock(forged,true) and not restored.organ(forged).get("locked",false) and FileAccess.get_file_as_string(path)==good,"backup failure rolls back lock")
	DirAccess.remove_absolute(path+".prev")
	check(DirAccess.rename_absolute(path,path+".tmp")==OK,"simulate sole valid temp")
	restored.load_save()
	check(restored.data.nutrition==8 and restored.save() and Lab.read_snapshot(path+".prev").raw==good,"republish temp with a backup")
	var arena=load("res://arena.tscn").instantiate()
	root.add_child(arena)
	arena.set_process(false)
	arena.sound.muted=true
	check(DirAccess.make_dir_absolute(path+".tmp")==OK,"block settlement")
	restored.record_boss(true,0)
	arena.pending_lab_save=restored
	check(restored.save_error!="" and not arena.retry_lab_save(),"keep unsaved reward on failed retry")
	DirAccess.remove_absolute(path+".tmp")
	check(arena.retry_lab_save() and arena.retry_lab_save(),"settlement retry is idempotent")
	restored.load_save()
	check(restored.data.boss_fights==1 and restored.data.boss_wins==1 and restored.data.organs.size()==4,"exactly one boss reward persisted")
	arena.queue_free()
	for suffix in ["",".prev",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)

func test_protection():
	var l:=Lab.new("",false)
	l.data.bell_wins=1
	l.data.spire_unlocked=true
	l.add_catalyst("aberrant_fluid",1)
	l.add_catalyst("ember_slag",2)
	l.add_organ(0)
	var a:=l.add_organ(10)
	var b:=l.add_organ(1)
	var c:=l.add_organ(13)
	check(l.chaos_stitch([a,b,c],10)<0 and l.catalyst_count("aberrant_fluid")==1,"last copies cannot stitch")
	check(l.purify_organs([a,b,c],"ember_slag")<0 and l.catalyst_count("ember_slag")==2,"last copies cannot purify")
	l.add_organ(10)
	var b2:=l.add_organ(1)
	l.add_organ(13)
	check(l.purify_organs([a,b,b2],"ember_slag")<0 and not l.organ(b).is_empty(),"whole batch cannot remove donor species")
	check(l.set_organ_lock(a,true) and l.chaos_stitch([a,b,c],10)<0,"manual lock")
	check(l.set_organ_lock(a,false) and not l.is_organ_protected(a),"unlock duplicate")
	l.data.pending_reroll={"uid":b}
	check(l.is_organ_protected(b),"pending reroll")
	l.data.pending_reroll={}
	l.data.cultures=[{"status":"incubating","organ_uid":c}]
	check(l.is_organ_protected(c),"incubating")
	l.data.cultures=[]
	var u:=l.chaos_stitch([a,b,c],10)
	check(u>0 and l.organ(u).chaos_mechanisms.size()==2 and l.catalyst_count("aberrant_fluid")==0,"redundant copies stitch")
	l.equip(u)
	check(l.is_organ_protected(u),"preset")
	l.collect_work(0)
	l.unequip(0)
	check(l.is_organ_protected(u),"gallery")
	l.equip(u)
	var fx:=l.combat_effects()
	var traces:=[]
	for enabled in [true,false]:
		var r:=Run.new(l)
		r.r.seed=42
		r.start_room("H")
		if not enabled:fx[0].sub_action=""
		var f=Run.Fight.new([10,2,4,6,7,8],true,true,0,0,true,fx)
		f.enter(r.r)
		var events:=[]
		f.pulse.connect(func(kind,src,dst,val,label):
			if kind=="chaos":events.append(label))
		while not f.over() and f.clock<9000:f.tick()
		check(f.over(),"boss completes")
		check(events.size()==(2*int(f.stats[0][Sim.NORMAL]) if enabled else 0),"once per natural cast")
		traces.append([events.size(),f.clock,f.hp,f.dealt])
	print("CHAOS on/off [events,clock,hp,damage] ",traces)
	check(traces[0][0]>0 and traces[0].slice(1)!=traces[1].slice(1),"real combat effect")

func test_actions():
	for key in Reg.CHAOS_LABELS:
		var l:=Lab.new("",false)
		var u:=l.add_organ(10)
		l.organ(u).sub_action=key+","+key+",invalid"
		l.equip(u)
		var f=Sim.new([10,2,4,6,7,8],true,true,0,1,true,l.combat_effects())
		f.begin(0,Sim.FREE,f.root_event(0))
		check(f.chaos_pending.is_empty(),"free cast "+key)
		f.begin(0,Sim.NORMAL,f.root_event(0))
		var pressure:int=f.pressure
		f._resolve_chaos()
		var target:Dictionary=f.targets[0]
		match key:
			"chaos_spark_shrapnel":check(target.burn==1,key)
			"chaos_maggot_tail":
				f.clock+=26
				f.impacts()
				check(f.dealt>0 and f.flights.is_empty(),key)
			"chaos_frost_rail":check(target.frost==1,key)
			"chaos_spore_cloud":check(target.blight==1,key)
			"chaos_rend_fang":check(target.blood==1,key)
			"chaos_ward_brand":check(f.ward>0,key)
			"chaos_blood_surge":check(f.pressure==pressure+4,key)
			"chaos_mirror_pulse":check(f.dealt>0,key)
		check(f.chaos_slots[0].size()==1 and f.chaos_pending.is_empty(), "dedup and no chain "+key)
	var mirror=Sim.new([0,2,4,56,7,8],true,true,0,1,true,{3:{"part":56,"sub_action":"chaos_frost_rail"}})
	for i in 10:mirror.deliver_enemy_projectile(41,0,4.0,i==9)
	mirror._resolve_chaos()
	check(mirror.targets[0].frost==1,"ten-shot mirror triggers once")
	var passive=Sim.new([39,2,4,6,7,8],true,true,0,1,true,{0:{"part":39,"sub_action":"chaos_frost_rail"}})
	for t in [0, 1, 99, 100]:
		passive.clock=t
		passive._fire_boomerang_saw(0,0)
		passive._resolve_chaos()
	check(passive.targets[0].frost==2,"passive limited to once per second")

func test_rifts():
	var scene=load("res://reef.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.sound.muted=true
	for zone in ["reef","bell","furnace","spire","chamber"]:
		scene.trip.zone=zone
		scene.trip.depth=2
		scene.trip.seed=42
		scene.trip.phase="fight"
		scene.trip.room="X"
		scene.trip.path="B"
		scene.fight()
		for wave in [1,2]:
			if wave==2:check(scene.d._advance_wave(),"second wave "+zone)
			scene.overhead_positions.clear()
			scene.queue_redraw()
			await process_frame
			await process_frame
			check(scene.d.targets.size()>0 and scene.overhead_positions.size()==scene.d.targets.size(),[zone,wave,scene.overhead_positions.size()])
	scene.queue_free()
	await process_frame

func run():
	test_storage()
	test_protection()
	test_actions()
	await test_rifts()
	check(checks==82,"all expected checks ran, including five rifts")
	print("P0_RELEASE checks=",checks," failures=",failures)
	quit(1 if failures else 0)
