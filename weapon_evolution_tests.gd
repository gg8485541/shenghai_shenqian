extends SceneTree
const Lab=preload("res://lab_data.gd")
const Circuit=preload("res://circuit.gd")
const Fight=preload("res://reef_fight.gd")
const Weapons=preload("res://arm_weapons.gd")
const Evo=Weapons.Evolution
var passed:=0
var failed:=0

func _init():
	call_deferred("run")

func check(ok:bool,label:String):
	if ok:passed+=1
	else:
		failed+=1
		printerr("FAIL ",label)

func advance(d,end:int):
	for t in range(d.clock,end+1):
		d.clock=t
		d.impacts()

func setup(id:String,picks:Dictionary,level:=5):
	var fx:={1:{"part":2,"weapon":id,"weapon_level":level,"weapon_picks":picks,"instinct":""}}
	var d=Fight.new(Circuit.FIRE,true,true,0,0,true,fx)
	d.enter({"zone":"reef","room":"C","depth":1,"hp":100,"charge":0,"ward":0.0,"path":"C","side":4,"cool":[],"seed":42})
	d.manual_focus=true
	d.focus=0
	d.targets=[d.targets[0],d.targets[0].duplicate(true),d.targets[1]]
	for j in 3:
		var u:Dictionary=d.targets[j]
		u.hp=300
		u.maximum=300
		u.shell=150
		u.shell_dr=0.0 # 对照基础威力，甲壳减伤在下方单独验证
		u.row=0 if j<2 else 1
		u.windup=500
	d.hp=40
	d.pressure=10
	d.cd[1]=200
	d.player_statuses.burn=5
	return d

func execute(id:String,picks:Dictionary,event:String,positive:bool,actions:Array=[]):
	var d=setup(id,picks)
	d.vfx_pulse.connect(func(_style,_elem,_src,_dst,tier,meta):
		if tier in [3,5] and meta.has("motion"):actions.append([tier,meta.motion])
	)
	for u in d.targets:
		match event:
			"shell":u.shell=150 if positive else 0
			"shield":
				u.shield=50 if positive else 0
				u.shield_end=250
			"burn","blight","frost":u[event]=1 if positive else 0
			"bleed":u.blood=1 if positive else 0
			"marked":u.marked=200 if positive else 0
			"casting":u.windup=500 if positive else 0
			"wounded":u.hp=100 if positive else 105
	if event=="low":d.hp=40 if positive else 50
	if event=="clean" and not positive:d.player_statuses.burn=0
	if event=="kill" and positive:d.targets[0].hp=1
	Weapons.fire(d,1)
	if event in ["break","guard"]:
		d.take_player_damage(20.0,false,1.0,not positive)
	advance(d,300)
	return d

func state(d)->Array:
	var out:=[d.hp,d.ward,d.pressure,d.player_statuses,d.dealt,d.hits,d.weapon_ready[1],d.cd[1]]
	for u in d.targets:
		out.append([u.hp,u.shell,u.burn,u.blood,u.blight,u.marked,u.frost,u.fragile,u.stasis,u.windup,u.get("freeze_end",0)])
	return out

func test_catalog():
	check(Evo.OPTIONS.size()==48 and Weapons.LIST.size()==48,"型号覆盖")
	var names:={}
	for id in Weapons.LIST:
		for tier in Evo.TIERS:
			for key in ["a","b"]:
				var spec:=Evo.option(id,tier,key)
				var name:String=spec[0]
				var event:String=spec[1]
				var picks:={str(tier):key}
				check(not names.has(name) and Evo.EVENTS.has(event) and not Evo.describe(spec).is_empty(),name+" 名称与说明")
				names[name]=true
				var off=execute(id,{},event,true)
				var actions:=[]
				var on=execute(id,picks,event,true,actions)
				var motion:=Evo.Ascension.weapon_action(id,tier,key)
				var alt:=Evo.Ascension.weapon_action(id,tier,"b" if key=="a" else "a")
				check(motion!="" and motion!=alt and actions.has([tier,motion]),name+" 动作与触发等级一致")
				check(state(off)!=state(on),name+" 战斗结果改变")
				var count=on.history.filter(func(row):return row[1]=="武器质变 · "+name).size()
				check(count==1 and on.flights.is_empty(),name+" 只触发一次")
				if event not in ["cast","hit","last"]:
					var miss=execute(id,picks,event,false)
					check(state(miss)==state(execute(id,{},event,false)) and not miss.history.any(func(row):return row[1]=="武器质变 · "+name),name+" 未达条件")
	check(names.size()==192,"48 × 2 × 2")

func test_pairs():
	for id in Weapons.LIST:
		for a in ["a","b"]:
			for b in ["a","b"]:
				var d=setup(id,{"3":a,"5":b})
				Weapons.fire(d,1)
				advance(d,70)
				d.take_player_damage(20)
				advance(d,320)
				var events=d.history.filter(func(row):return row[1].begins_with("武器质变"))
				check(d.flights.is_empty() and events.size()<=2 and d.weapon_ready[1]<=Weapons.cooldown_cs(id),id+" 两档组合 "+a+b)

func test_special():
	var d=setup("disc",{"3":"a","5":"a"})
	Weapons.fire(d,1)
	advance(d,62)
	check(d.flights.size()==4 and d.targets[0].hp==283,"锯片盾去程后两次弹射，末段放三枚锯片")
	advance(d,242)
	check(d.flights.is_empty() and d.hits==7 and d.dealt==48 and d.targets[1].hp==294,"锯片盾两段 24 + 弹射 12 + 环绕 12")
	var armored=setup("disc",{"3":"a","5":"a"})
	for u in armored.targets:u.shell_dr=0.08
	Weapons.fire(armored,1)
	advance(armored,242)
	check(armored.dealt==46 and armored.hits==7,"8% 甲壳减伤按段取整")
	var solo=setup("disc",{"3":"a","5":"a"})
	solo.targets.resize(1)
	Weapons.fire(solo,1)
	advance(solo,300)
	check(solo.hits==5 and solo.dealt==36,"单敌不补弹射")
	var lost=setup("disc",{"3":"a"})
	Weapons.fire(lost,1)
	advance(lost,54)
	lost.targets[1].hp=0
	advance(lost,100)
	check(lost.hits==3 and lost.dealt==30,"弹射目标死亡不将伤害转给主目标")
	var shield=setup("tower",{"3":"b","5":"b"})
	shield.add_ward(2,"unrelated",50)
	Weapons.fire(shield,1)
	shield.take_player_damage(3)
	check(shield.flights.is_empty(),"其他膜破裂不触发")
	shield.take_player_damage(25)
	check(shield.flights.size()==2 and is_equal_approx(shield.ward,9.35),"塔盾破裂同时余震重铸")
	shield.take_player_damage(15)
	check(shield.flights.size()==2 and shield.ward==0,"再生层不能循环")
	var sun=setup("sun",{"3":"a","5":"a"})
	Weapons.fire(sun,1)
	advance(sun,90)
	check(sun.hits==1 and sun.dealt==19,"首击前记录燃烧")
	var flame=setup("sun",{"3":"b","5":"a"})
	Weapons.fire(flame,1)
	advance(flame,90)
	check(flame.hits==4 and flame.dealt==42,"引火先到，赤日爆发再追击三段")
	var early=setup("disc",{"3":"a","5":"a"},2)
	Weapons.fire(early,1)
	advance(early,300)
	check(early.hits==2 and early.dealt==21,"战斗独立拦截越级选择")
	# 新原语验证：攻击段数+N、穿盾、双次格挡、w_cdr、slot_cdr、品阶成长
	var g5=setup("gun",{"3":"b","5":"b"})
	g5.targets[0].shield=50
	g5.targets[0].shield_end=200
	Weapons.fire(g5,1)
	advance(g5,100)
	check(g5.hits==5 and g5.targets[0].shield==50 and g5.cd[1]==140,"铆钉铳五联穿盾并缩减本臂冷却")
	var sw5=setup("swords",{"5":"b"})
	Weapons.fire(sw5,1)
	advance(sw5,120)
	check(sw5.hits==5,"浮光剑阵万剑分光 5 剑")
	var m2=setup("mortar",{"5":"b"})
	Weapons.fire(m2,1)
	advance(m2,120)
	check(m2.hits==6,"迫击炮双连重轰 2 发各带 2 溅射")
	var r4=setup("repeater",{"5":"a"})
	Weapons.fire(r4,1)
	advance(r4,120)
	check(r4.hits==4 and r4.targets[2].stasis==4,"电鳗连弩四连雷矢")
	var th2=setup("thorn",{"5":"b"})
	Weapons.fire(th2,1)
	th2.take_player_damage(10)
	th2.take_player_damage(10)
	th2.take_player_damage(10)
	check(th2.hits==2,"荆棘连壁 3 秒内可连反 2 次")
	var mr2=setup("mirror",{"3":"b"})
	Weapons.fire(mr2,1)
	mr2.take_player_damage(10)
	mr2.take_player_damage(10)
	mr2.take_player_damage(10)
	check(mr2.hits==2,"双面冰镜 3 秒内可连反 2 次")
	var hkill=setup("hunt",{"5":"a"})
	hkill.targets[0].hp=1
	Weapons.fire(hkill,1)
	advance(hkill,120)
	check(hkill.weapon_ready[1]==Weapons.cooldown_cs("hunt")-200,"追魂剑击杀缩短武器冷却 2 秒")
	var sc_low=setup("disc",{"3":"a"},3)
	Weapons.fire(sc_low,1)
	advance(sc_low,120)
	var sc_high=setup("disc",{"3":"a"},5)
	sc_high.effects[1]["weapon_quality"]="purple"
	Weapons.fire(sc_high,1)
	advance(sc_high,120)
	check(sc_high.dealt-26>sc_low.dealt-22,"紫+5 质变缩放高于白+3")
	# 第三批武器特化验证：二连斩刀、双雷珠、三剑霜焰、钩链群位移、斩刀击杀减CD、塔盾减本臂CD
	var cl2=setup("cleaver",{"5":"b"})
	Weapons.fire(cl2,1)
	advance(cl2,90)
	check(cl2.hits==4,"骨刃斩刀裂地回锋二连横斩")
	var cl_kill=setup("cleaver",{"5":"a"})
	cl_kill.targets[0].hp=1
	Weapons.fire(cl_kill,1)
	advance(cl_kill,90)
	check(cl_kill.weapon_ready[1]==Weapons.cooldown_cs("cleaver")-180,"骨刃斩刀击杀减武器CD 1.8s")
	var st2=setup("storm",{"5":"a"})
	Weapons.fire(st2,1)
	advance(st2,90)
	check(st2.hits==2,"鸣雷宝珠双雷贯穹连轰")
	var se3=setup("seasons",{"5":"a"})
	Weapons.fire(se3,1)
	advance(se3,120)
	check(se3.hits==3 and se3.targets[0].frost==4 and se3.targets[0].burn==1,"霜焰双剑三剑霜焰")
	var hk_disp=setup("hook",{"5":"b"})
	hk_disp.hot_zone_row=0
	hk_disp.hot_zone_end=200
	Weapons.fire(hk_disp,1)
	advance(hk_disp,120)
	check(hk_disp.hot_zone_moved.has(0) and hk_disp.hot_zone_moved.has(1),"沉锚拖击触发其余敌人位移联携")
	var tw_cdr=setup("tower",{"3":"a"})
	Weapons.fire(tw_cdr,1)
	check(tw_cdr.cd[1]==130,"铆骨塔盾驻盾蓄压缩减本臂冷却 0.7s")

func save_cases()->Lab:
	var path:="user://evolve_%d.json"%Time.get_ticks_usec()
	var lab:=Lab.new(path,true)
	for part in Circuit.FIRE:lab.equip(lab.add_organ(part))
	lab.set_weapon(0,"disc")
	lab.set_weapon(1,"disc")
	lab.data.weapon_scrap=30
	check(not lab.choose_weapon_evolution("disc",3,"a"),"等级门槛")
	for k in 3:lab.upgrade_weapon("disc")
	check(lab.choose_weapon_evolution("disc",3,"a") and not lab.choose_weapon_evolution("disc",5,"a"),"只开放第一档")
	check(not lab.choose_weapon_evolution("bad",3,"a") and not lab.choose_weapon_evolution("disc",3,"x"),"拒绝非法输入")
	lab.upgrade_weapon("disc")
	lab.upgrade_weapon("disc")
	lab.receive_weapon("disc","purple")
	lab.choose_weapon_evolution("disc",5,"a")
	lab.collect_work(0)
	lab.load_save()
	var old:=lab.combat_effects()
	check(old[0].weapon_picks=={"3":"a","5":"a"} and old[0].weapon_picks==old[1].weapon_picks,"升品、强化、读档与双持")
	lab.choose_weapon_evolution("disc",3,"b")
	check(old[0].weapon_picks["3"]=="a" and not lab.work_diff_from_snapshot(0).is_empty(),"快照独立、六席显示改选差异")
	check(lab.wear_work(0) and lab.weapon_info("disc").picks["3"]=="b","穿回六席沿用当前质变")
	lab.choose_weapon_evolution("disc",3,"b")
	check(lab.weapon_info("disc").picks=={"5":"a"} and lab.data.weapon_scrap==1,"可单独取消，锻材不变")
	lab.data.weapon_rack["tower"]={"quality":"blue","level":5}
	lab.data.weapon_rack["ram"]={"quality":"purple","level":3,"picks":{"5":"a","3":"bad","6":"x"}}
	lab.save()
	lab.load_save()
	check(lab.weapon_info("tower").picks.is_empty() and lab.weapon_info("ram").picks.is_empty(),"旧档未选与坏档修复")
	var bad:=Lab.new(path+"/blocked",true)
	bad.data.weapon_rack["disc"]={"quality":"white","level":3,"picks":{"3":"b"}}
	check(not bad.choose_weapon_evolution("disc",3,"a") and bad.weapon_info("disc").picks=={"3":"b"},"保存失败回滚")
	return lab

func capture(scene,file:String):
	scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://build/"+file+".png")==OK,file)

func run():
	test_catalog()
	test_pairs()
	test_special()
	var lab:=save_cases()
	var ui=load("res://lab.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	ui.lab=lab
	ui.pick=lab.slot_uid(0,1)
	ui.run_action("tab_weapons")
	ui.run_action("weapon_evolve")
	ui.run_action("wevolve_3_a")
	check(ui.weapon_evolving and lab.weapon_info("disc").picks=={"3":"a","5":"a"},"仓库打开、切换")
	if DisplayServer.get_name()!="headless":
		await capture(ui,"weapon-evolution")
		check(ui.buttons.has("wevolve_5_b") and not ui.buttons.has("wset_disc"),"质变页无重叠按钮")
	ui.run_action("tab_bench")
	check(ui.bench_result.weapon_only and lab.data.weapon_scrap==1,"对照免费")
	ui.run_action("tab_weapons")
	check(ui.weapon_evolving and ui.weapon_slot==1,"从武器对照返回原质变页")
	ui.run_action("weapon_evolve")
	ui.run_action("wset_ram")
	ui.run_action("weapon_evolve")
	if DisplayServer.get_name()!="headless":
		await capture(ui,"weapon-evolution-locked")
		check(ui.buttons.has("wevolve_3_a") and not ui.buttons.has("wevolve_5_b"),"未解锁只读")
	ui.run_action("weapon_evolve")
	check(not ui.weapon_evolving,"返回武装")
	ui.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		var room=load("res://engine_room.tscn").instantiate()
		root.add_child(room)
		room.set_process(false)
		room.use_loadout(lab)
		room.reset()
		room.d.begin(0,0,room.d.root_event(0))
		advance(room.d,92)
		await capture(room,"weapon-orbit")
		room.queue_free()
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(lab.path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(lab.path+".prev"))
	root.get_node("AudioHub").stop_bgm(0.)
	await create_timer(.3).timeout
	print("WEAPON_EVOLUTION_TESTS passed=",passed," failed=",failed)
	quit(1 if failed else 0)
