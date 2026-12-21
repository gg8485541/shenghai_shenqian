extends SceneTree
const Lab=preload("res://lab_data.gd")
var stage=0
var wait=0
var active=null

func save_png(file):
	var path="res://build/"+file
	root.get_texture().get_image().save_png(path)
	print("SHOT ",path)

func _build_store()->Lab:
	var s=Lab.new("user://d2_preview_save.json",false)
	s.data=Lab.fresh()
	s.data.lab_unlocked=true
	s.data.boss_wins=2
	s.data.bell_unlocked=true
	s.data.bell_wins=2
	s.data.furnace_unlocked=true
	s.data.furnace_wins=1
	s.data.spire_unlocked=true
	s.data.spire_wins=1
	s.data.chamber_unlocked=true
	s.data.chamber_wins=1
	s.data.endless_unlocked=true
	s.data.endless_best=3
	s.data.nutrition=85
	s.data.heart="heart_ichor"
	s.data.dive_zone="chamber"
	s.data.gene_seeds={"frame":"seed_ossmodula","dermal":"seed_sacred_porcelain","gland":"seed_ocular_node"}
	for s_idx in 6:
		s.data.sockets[s_idx]=8
		var uid=s.add_organ([0,2,4,6,7,8][s_idx],"purple","payback" if s_idx==0 else "ember_echo","boss","bone_court" if s_idx==0 else "heretic_lab","relic_ichor_leech" if s_idx==0 else "",3 if s_idx==0 else 0)
		s.data.presets[0].slots[str(s_idx)]=str(uid)
	return s

func _mount_reef(zone:String, room:String, depth:int, setup_fn:Callable):
	if active!=null:
		active.queue_free()
		active=null
	var s=_build_store()
	s.data.dive_zone=zone
	s.data.reef={"zone":zone,"phase":"fight","room":room,"hp":92,"ward":0,"cool":[],"charge":60,"depth":depth,"path":"B","visited":"ABD","side":4,"log":[],"amount":16,"points":0,"seed":42,"route":0,"goal":-1,"stop":"","wins":1}
	var scene=load("res://reef.tscn").instantiate()
	scene.store=s
	root.add_child(scene)
	active=scene
	scene.call_deferred("_ready")
	setup_fn.call(scene)

func _process(_d):
	wait+=1
	if stage==0 and wait==2:
		var s=_build_store()
		s.data.dive_zone="chamber"
		s.data.reef={"zone":"chamber","phase":"fight","room":"H","hp":92,"ward":0,"cool":[],"charge":60,"depth":1,"path":"B","visited":"ABD","side":4,"log":[],"amount":16,"points":0,"seed":42,"route":0,"goal":-1,"stop":"","wins":0}
		var scene=load("res://reef.tscn").instantiate()
		root.add_child(scene)
		active=scene
		scene.store=s
		scene.journey.lab=s
		scene.journey.r=s.data.reef
		scene.trip=s.data.reef
		scene.fight()
		scene.d.targets[0].hp=roundi(scene.d.targets[0].maximum*0.58)
		scene.d._step_boss_mechanics()
		scene.d.pressure=72
		scene.d.add_ward(28.0,"test",500,0.0,false)
		scene.queue_redraw()
		stage=1
		wait=0
	elif stage==1 and wait==6:
		save_png("d2-chamber-graft.png")
		active.d._reclaim_grafted_arm()
		active.d.targets[0].hp=roundi(active.d.targets[0].maximum*0.28)
		active.d._step_boss_mechanics()
		active.d.pressure=85
		active.queue_redraw()
		stage=2
		wait=0
	elif stage==2 and wait==6:
		save_png("d2-chamber-hijack.png")
		active.queue_free()
		var s=_build_store()
		s.data.dive_zone="endless"
		s.sign_hunt_contract(0,"heretic_lab","relic_neural_steal")
		s.data.reef={"zone":"endless","phase":"fight","room":"H","hp":88,"ward":0,"cool":[],"charge":50,"depth":3,"path":"B","visited":"ABD","side":4,"log":[],"amount":32,"points":0,"seed":99,"route":0,"goal":-1,"stop":"","wins":2}
		var scene=load("res://reef.tscn").instantiate()
		root.add_child(scene)
		active=scene
		scene.store=s
		scene.journey.lab=s
		scene.journey.r=s.data.reef
		scene.trip=s.data.reef
		scene.fight()
		scene.paused=false
		scene.d.pressure=65
		scene.d.add_ward(34.0,"test",500,0.0,false)
		scene.queue_redraw()
		stage=3
		wait=0
	elif stage==3 and wait==6:
		save_png("d2-endless-boss.png")
		active.queue_free()
		var lab_scene=load("res://lab.tscn").instantiate()
		root.add_child(lab_scene)
		active=lab_scene
		lab_scene.lab=_build_store()
		lab_scene.lab.data.dive_zone="endless"
		lab_scene.tab="hunt"
		lab_scene.queue_redraw()
		stage=4
		wait=0
	elif stage==4 and wait==6:
		save_png("d2-hunt-contract.png")
		quit(0)
	return false
