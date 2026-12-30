extends SceneTree
# Chapter simulation, deterministic arena camera. No writes to player saves.
const Lab=preload("res://lab_data.gd")
const Fight=preload("res://reef_fight.gd")
const Gen=preload("res://organ_gen.gd")
const Weapons=preload("res://arm_weapons.gd")
const TAKES={"jaw":["drill_stomach","cleaver"],"vine":["tentacle_hive","lance"],"shell":["shield_crab","aegis"]}
const OUT="res://build/culture_batch/"
var room
var failures:=0
var checks:=0
var movie:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<15:printerr("FAIL ",what)

func cast(slot:int):
	var ctx=room.d.root_event(slot)
	room.d.begin(slot,Fight.NORMAL,ctx)
	room.d.perform(slot,ctx)

func setup(lab):
	room.use_loadout(lab)
	room.reset()
	room.body_install.advance(3.)
	room.sound.muted=true
	room.time=1.
	var fight=Fight.new(lab.circuit_parts(),false,false,0,0,true,lab.combat_effects())
	fight.enter({"room":"H","depth":1,"hp":100,"charge":0,"ward":0.0,"path":"B","side":4,"cool":[]})
	fight.targets[0].maximum=5000
	fight.targets[0].hp=5000
	fight.cd.fill(999)
	fight.next_hit=999
	room.d=fight
	fight.pulse.connect(room.receive)
	fight.vfx_pulse.connect(room.receive_vfx)
	fight.culture_effect.connect(room.receive_culture)

func frame(tick:int):
	while room.d.clock<tick:room.d.tick()
	room.time=1.+maxi(0,tick)*.01
	room.queue_redraw()
	await RenderingServer.frame_post_draw

func capture(name:String):
	var img:=root.get_texture().get_image()
	check(img.save_jpg(OUT+name+".jpg",.97)==OK,"capture "+name)

func sample(name:String,positive:bool):
	var lab=Lab.new("",false)
	var recipe:String=TAKES[name][0]
	var slot:int=Gen.recipe(recipe).slot
	var app:=Gen.generate(recipe,1111,"stable",null,[])
	var project:={"recipe_id":recipe,"project_id":"fixture","result_seed":1111,"grade":"stable","appearance":app}
	check(lab.equip_to_slot(lab._commit_culture_organ(project),slot),"organ")
	check(lab.set_weapon(slot,TAKES[name][1]),"weapon")
	if name=="vine":lab.equip(lab.add_organ(10))
	setup(lab)
	if name=="jaw" and positive:room.d.targets[0].hp=1600
	var original:=Vector2.INF
	var ticks:=[-1,0,10,16,23,35,53,76,100]
	if movie and positive:
		ticks=[-1]
		for i in 34:ticks.append(roundi(i*100./30.))
	for t in ticks:
		if t==0:cast(slot)
		if name=="shell" and positive and t>=10 and room.d.barrier!=null:
			while room.d.clock<10:room.d.tick()
			room.d._deliver_enemy_attack(10.)
		if name=="vine" and t>=53 and room.d.vine_empower:
			while room.d.clock<53:room.d.tick()
			cast(0)
		await frame(t)
		var f:Dictionary=room.arm_frames.get(slot,{})
		check(f.get("port",Vector2.INF).is_finite(),name+" port")
		var cues:Array=room.events.get("culture_cues",[])
		if t>=0 and t<=35:
			var should:bool=positive and (name!="shell" or t>=10)
			check((not cues.is_empty())==should,name+" event "+str(t))
			if should and name=="vine":
				check(cues[0].count==2 and room.bolts.is_empty(),"only donor missiles")
				if t>=10:
					check(cues[0].origins.size()==2,"both launch ports")
					if original==Vector2.INF:original=cues[0].origins[0]
					check(original==cues[0].origins[0],"frozen pod")
		if t>=53 and name=="vine":check(not room.d.vine_empower,"charge consumed")
		if t>=10 and name=="shell":
			check(room.d.molt_stacks==0,"single hit leaves no spare shell")
			check(str(room.d.history).contains("蜕壳卸力")==positive,"real mitigation")
		if name=="jaw":check(f.has("maw_hinge"),"jaw anchor")
		if name=="vine":check(f.has("pods") and f.pods[0]!=f.pods[1],"pod anchors")
		if name=="shell":check(f.has("shell_center"),"shield anchor")
		capture(name+("" if positive else "_off")+str(t))
	print("TAKE ",name," positive=",positive," damage=",room.d.slot_dmg," failures=",failures)

func edge_cases():
	# Same chapter hit, different outcomes. Use the live target and the real damage path.
	for hp in [1,16,5000]:
		var lab=Lab.new("",false)
		var uid:=lab.add_organ(3)
		lab.organ(uid).sub_action="missile_vine"
		lab.equip(uid)
		lab.set_weapon(1,"lance")
		setup(lab)
		for u in room.d.targets:
			u.hp=0
		room.d.targets[0].hp=hp
		room.d.targets[0].shell=0
		room.d.toughness[0]=0
		cast(1)
		var cues:Array=room.events.get("culture_cues",[])
		var actual:=0 if cues.is_empty() else int(cues[0].count)
		check(actual==(0 if hp==1 else (1 if hp==16 else 2)),"vine count hp=%d got=%d"%[hp,actual])
		check(room.d.vine_empower==(hp>1),"no charge without target")
	for stacks in [0,2]:
		var lab=Lab.new("",false)
		var uid:=lab.add_organ(2)
		lab.organ(uid).sub_action="molt_shell"
		lab.equip(uid)
		lab.set_weapon(1,"aegis")
		setup(lab)
		cast(1)
		room.d.molt_stacks=stacks
		room.d._deliver_enemy_attack(10.,true)
		check(room.d.molt_stacks==mini(2,stacks+1),"multi-hit retains shell")
		check(room.events.get("culture_cues",[]).size()==int(stacks==0),"no false gain at cap")
		await frame(15)
		if not stacks:capture("shell_retained")
		room.d._deliver_enemy_attack(10.)
		check(room.d.molt_stacks==maxi(0,stacks-1),"later strike spends one")

func gear():
	for id in Weapons.LIST:
		if not id.begins_with("evo_"):continue
		var lab=Lab.new("",false)
		lab.equip(lab.add_organ(10))
		check(lab.set_weapon(0,id),id)
		setup(lab)
		await frame(-1)
		capture(id)
		cast(0)
		await frame(9)
		var f:Dictionary=room.arm_frames.get(0,{})
		check(f.get("port",Vector2.INF).is_finite() and f.binding.visual=="",id+" mount")
		check(preload("res://weapon_art.gd").texture(id)!=null,id+" art")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	room=load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.training=1
	room.shake_on=false
	movie="movie" in OS.get_cmdline_user_args()
	for name in TAKES:
		if name!="vine":await sample(name,false)
		await sample(name,true)
	await edge_cases()
	await gear()
	room.sound.stop_all()
	root.get_node("AudioHub").stop_bgm(0.)
	room.queue_free()
	await create_timer(.35).timeout
	print("CULTURE_GPU checks=",checks," failures=",failures)
	quit(1 if failures else 0)
