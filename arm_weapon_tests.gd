extends SceneTree
const Lab=preload("res://lab_data.gd")
const Circuit=preload("res://circuit.gd")
const Fight=preload("res://reef_fight.gd")
const Weapons=preload("res://arm_weapons.gd")

var passed:=0
var failed:=0

func _init():
	call_deferred("run")

func check(ok:bool,label:String):
	if ok:passed+=1
	else:
		failed+=1
		printerr("FAIL ",label)

func test_weapons(lab):
	for id in Weapons.LIST:
		check(lab.set_weapon(1,id),"装配 "+id)
		var d=Circuit.new(Circuit.FIRE,true,true,0,0,true,lab.combat_effects())
		d.targets.append(d.unit(500))
		d.targets[1].row=1
		var ctx=d.root_event(1)
		d.begin(1,Circuit.NORMAL,ctx)
		var queued:int=d.flights.size()
		d.begin(1,Circuit.FREE,ctx)
		d.begin(1,Circuit.RESET,ctx)
		d.begin(1,Circuit.NORMAL,ctx)
		check(d.flights.size()==queued and d.weapon_ready[1]==Weapons.cooldown_cs(id),"间隔与防递归 "+id)
		if id=="disc":
			d.clock=33
			d.impacts()
			check(d.dealt==0,"锯盾飞行时未命中")
			d.clock=34
			d.impacts()
			check(d.dealt==11 and d.ward==0 and d.targets[1].hp==44 and d.targets[0].hp==1390,"锯盾飞向后排")
		for tick in [40,50,62]:
			d.clock=tick
			d.impacts()
		match id:
			"disc":
				check(d.dealt==19 and d.targets[0].blood==1,"锯盾回切")
				check(is_equal_approx(d.ward,3.3) and d.ward_ledger.size()==1,"只在回切命中时加膜，受胚心增益")
				d.clock=212
				d.sync_ward()
				check(d.ward==0,"回切护膜持续 1.5 秒")
			"cleaver":check(d.dealt==19 and d.targets[2].hp==494,"斩刀横切")
			"gun":check(d.hits==3 and d.dealt==12 and d.targets[0].shell==48,"三发连射合计 12 破韧")
			"lance":check(d.targets[0].shell==36,"长枪破甲")
			"frost":check(d.targets[1].frost==3,"法杖挂三层霜")
			"swords":check(d.dealt==13 and d.targets[2].brand_judge_end>0,"剑阵分击刻印")
			"tower":
				check(is_equal_approx(d.ward,13.2),"塔盾基础 12 膜，受胚心增益")
				d.take_player_damage(20)
				check(d.hp==96,"塔盾减伤 15% 后扣膜")
			"thorn":
				d.take_player_damage(10)
				d.take_player_damage(10)
				check(d.dealt==18 and d.hp==86,"棘盾仅反击一次")
		var fight=Fight.new(Circuit.FIRE,true,true,0,0,true,lab.combat_effects())
		fight.enter({"zone":"reef","room":"H","depth":1,"hp":100,"charge":0,"ward":0.0,"path":"B","side":4,"cool":[],"seed":42})
		for t in 520:fight.tick()
		check(fight.weapon_ready[1]>0,"下潜发动 "+id)

func test_room_cooldowns():
	var entry:={"zone":"furnace","room":"F","depth":2,"hp":98,"charge":6,"ward":0.0,"path":"B","side":4,"cool":[140,370,200,171,71,360],"seed":81}
	var f=Fight.new(Circuit.BROOD)
	f.enter(entry)
	check(f.cd==[40,370,200,171,71,360] and f.pressure==6,"只限制攻击主臂，保留其他槽与压力")
	check(entry.cool[0]==140 and f.stats[0][0]==0,"未改写存档或代替玩家出手")
	f.cd[0]=180
	f.weapon_ready[0]=300
	check(f._advance_wave() and f.cd[0]==180 and f.weapon_ready[0]==300,"同房换波不加速或刷新武器")
	for before in [0,15,40,140,999]:
		entry.cool[0]=before
		f=Fight.new(Circuit.BROOD)
		f.enter(entry)
		check(f.cd[0]==mini(40,before),"继承已就绪和短冷却 %d"%before)
	entry.cool[0]=300
	for pair in [[0,70],[38,300],[39,100],[-1,Circuit.CLAW_CD]]:
		f=Fight.new([pair[0],2,4,6,7,8])
		f.enter(entry)
		check(f.cd[0]==pair[1],"按技能类型继承 "+f.slot_name(0))
	f=Fight.new(Circuit.BROOD,true,true,0,0,true,{0:{"part":1,"instinct":"irritable"}})
	f.enter(entry)
	check(f.cd[0]==0,"暴躁开场仍就绪")
	entry.zone="bell"
	entry.room="D"
	f=Fight.new(Circuit.FIRE)
	f.enter(entry)
	check(f.cd[0]==35 and f.cd[1]==185,"骨钟 B 路预压仍减半")
	entry.room="A"
	entry.cool=[]
	f=Fight.new(Circuit.FIRE,true,true,50)
	f.enter(entry)
	check(f.cd[0]==400,"首房保留肉钻启动延迟")

func test_culture():
	var f=Fight.new([0,3,4,6,7,9])
	f.enter({"zone":"reef","room":"C","depth":1,"hp":100,"charge":0,"ward":0.0,"path":"C","side":4,"cool":[],"seed":42})
	f.targets[0].row=0
	f.targets[1].row=1
	f.effects={0:{"part":0,"branch":"","innate":"","instinct":"","sub_action":"seeker_curve","appearance":{"umbilical":"block"}},5:{"part":9,"sub_action":"mist_leap"}}
	f.perform(0,f.root_event(0))
	f.sync_ward()
	check(f.ward>=8.0,"寻神钻护膜写入分层账本")
	f.perform(5,f.root_event(5))
	check(f.targets[1].blight==2 and f.targets[0].blight==0,"雾囊按落地排施放")

func run():
	var path:="user://weapons_%d.json"%Time.get_ticks_usec()
	var lab=Lab.new(path,true)
	for id in Circuit.FIRE:lab.equip(lab.add_organ(id))
	check(lab.weapon_at(0)=="" and not lab.set_weapon(2,"disc") and not lab.set_weapon(1,"invalid"),"旧档与无效输入")
	test_weapons(lab)
	test_culture()
	test_room_cooldowns()
	check(lab.set_weapon(0,"swords") and lab.set_weapon(1,"disc"),"双臂独立装配")
	check(lab.collect_work(0),"保存六席")
	lab.equip(lab.add_organ(1))
	check(lab.weapon_at(0)=="swords","换臂保留武器")
	lab.set_weapon(0,"gun")
	lab.unequip(1)
	check(not lab.combat_effects().has(1) and lab.weapon_at(1)=="","空槽停用")
	lab=Lab.new(path,true)
	lab.load_save()
	check(lab.weapon_at(0)=="gun" and lab.wear_work(0),"重载与六席恢复")
	check(lab.weapon_at(0)=="swords" and lab.weapon_at(1)=="disc","六席还原两件武器")
	var ui=load("res://lab.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	ui.lab=lab
	ui.pick=lab.slot_uid(int(lab.data.active_preset),1)
	ui.run_action("tab_weapons")
	ui.run_action("wslot_1")
	ui.run_action("wset_tower")
	check(ui.tab=="weapons" and lab.weapon_at(1)=="tower","武装页操作")
	ui.run_action("wset_disc")
	ui.run_action("tab_bench")
	check(ui.bench_result.weapon_only and ui.bench_slot==1 and ui.bench_result.off.casts>0,"仅卸武器，保留副臂")
	ui.run_action("tab_weapons")
	ui.run_action("wslot_1")
	if DisplayServer.get_name()!="headless":
		await capture(ui,"weapons")
		ui.queue_free()
		await process_frame
		var room=load("res://engine_room.tscn").instantiate()
		root.add_child(room)
		room.set_process(false)
		room.use_loadout(lab)
		room.reset()
		room.d.begin(0,0,room.d.root_event(0))
		room.d.begin(1,0,room.d.root_event(1))
		room.d.clock=24
		await capture(room,"weapon-flight")
		room.queue_free()
	else:ui.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".prev"))
	var split=Lab.new("",false)
	split.equip(split.add_organ(32))
	var back:=split.add_organ(0)
	split.data.sockets[4]=5
	check(split.equip_to_slot(back,4) and split.set_weapon(4,"swords"),"裂变臂可装武器")
	check(split.choose_branch(back,"pierce_burn_3") and split.combat_effects()[4].branch=="pierce_burn_3","裂变臂按背槽阶级选分支")
	var d=Circuit.new(split.circuit_parts(),true,true,0,0,true,split.combat_effects())
	var ctx=d.root_event(4)
	d.begin(4,0,ctx)
	d.perform(4,ctx)
	check(d.targets[0].burn==6 and d.weapon_ready[4]>0,"裂变臂独立发动")
	var cds:={}
	for wid in Weapons.LIST:cds[Weapons.cooldown_cs(wid)]=true
	check(cds.size()>=8 and Weapons.cooldown_cs("twin")==220 and Weapons.cooldown_cs("mortar")==500,"武器冷却多档分化")
	var hd=Circuit.new(Circuit.FIRE,true,true,0,0,true,{1:{"part":2,"weapon":"mortar"}})
	hd.grant_overclock(1.5,200)
	check(Weapons.effective_cooldown_cs(hd,"mortar")==400,"武器冷却吃 50% 超频加速")
	var hook_d=Circuit.new(Circuit.FIRE,true,true,0,0,true,{1:{"part":2,"weapon":"hook"}})
	hook_d.targets[1].row=1
	hook_d.hot_zone_row=1
	hook_d.hot_zone_end=200
	Weapons.fire(hook_d,1)
	hook_d.clock=35
	hook_d.impacts()
	check(hook_d.targets[1].hp==55-15-14,"沉锚钩链触发热区位移联动")
	# 武器副条 UI 数据与事件状态校验（主臂/副臂/裂变背臂）
	var ui_lab=Lab.new("",false)
	ui_lab.equip(ui_lab.add_organ(0))
	ui_lab.equip(ui_lab.add_organ(2))
	ui_lab.equip(ui_lab.add_organ(32))
	ui_lab.equip(ui_lab.add_organ(6))
	ui_lab.equip(ui_lab.add_organ(8))
	var ui_back:=ui_lab.add_organ(1)
	ui_lab.equip_to_slot(ui_back,4)
	ui_lab.set_weapon(0,"cleaver")
	ui_lab.set_weapon(1,"thorn")
	ui_lab.set_weapon(4,"swords")
	var sub_room=load("res://engine_room.tscn").instantiate()
	root.add_child(sub_room)
	sub_room.set_process(false)
	sub_room.use_loadout(ui_lab)
	sub_room.reset()
	check(sub_room._slot_weapon_id(0)=="cleaver" and sub_room._slot_weapon_id(1)=="thorn" and sub_room._slot_weapon_id(4)=="swords","主/副/裂变背臂均识别武器副条")
	check(sub_room._slot_weapon_id(2)=="" and sub_room._slot_weapon_id(3)=="" and sub_room._slot_weapon_id(5)=="","非臂槽位不显示武器副条")
	var init0:Dictionary=sub_room._slot_weapon_info(0)
	check(init0.rem==0 and is_equal_approx(init0.ratio,1.0) and init0.state=="就绪","武器副条初始为就绪")
	sub_room.time=1.0
	sub_room.d.begin(0,Circuit.NORMAL,sub_room.d.root_event(0))
	var fired0:Dictionary=sub_room._slot_weapon_info(0)
	check(sub_room.events.has("weapon_flash0") and sub_room.events.has("weapon_dur0"),"武器发动记录闪光与时长")
	check(fired0.rem>0 and fired0.ratio<0.01 and fired0.state=="发动","武器刚发动时副条显示发动并清零进度")
	sub_room.time=2.0
	sub_room.d.clock=int(fired0.dur/2)
	var mid0:Dictionary=sub_room._slot_weapon_info(0)
	check(mid0.ratio>0.4 and mid0.ratio<0.6 and mid0.state.ends_with("s"),"冷却过半时副条显示正确比例与剩余秒数")
	# 盾反场景：不覆盖冷却时长且状态显示反击
	sub_room.time=2.5
	sub_room.d.begin(1,Circuit.NORMAL,sub_room.d.root_event(1))
	var dur1:int=int(sub_room.events.get("weapon_dur1",0))
	sub_room.d.clock+=80
	sub_room.time=3.3
	Weapons.guard(sub_room.d,20.0)
	var guard1:Dictionary=sub_room._slot_weapon_info(1)
	check(guard1.state=="反击" and int(sub_room.events.get("weapon_dur1",0))==dur1,"盾反副条显示反击且不覆盖原冷却时长")
	# 封锁与悬停提示
	sub_room.d.locked_slots[0]=true
	check(sub_room._slot_weapon_info(0).state=="封锁","封锁槽位武器副条显示封锁")
	sub_room.d.locked_slots.erase(0)
	var tip0:Array=sub_room.slot_detail(0)
	var tip_joined:String="\n".join(tip0)
	check(tip0.size()>=3 and "贯穿" in str(tip0[0]) and "武器  ·  " in tip_joined and "武装效果  ·  " in tip_joined,"悬停提示保留首行并追加武器状态与效果")
	# 无裂变脊柱时常规背槽不显示武器副条
	var plain_lab=Lab.new("",false)
	plain_lab.equip(plain_lab.add_organ(0))
	plain_lab.equip(plain_lab.add_organ(4))
	plain_lab.equip(plain_lab.add_organ(7))
	plain_lab.set_weapon(0,"cleaver")
	sub_room.use_loadout(plain_lab)
	sub_room.reset()
	check(sub_room._slot_weapon_id(0)=="cleaver" and sub_room._slot_weapon_id(4)=="","常规背槽不显示武器副条")
	sub_room.sound.stop_all()
	root.get_node("AudioHub").stop_bgm(0.)
	sub_room.queue_free()
	await create_timer(.35).timeout
	print("ARM_WEAPON_TESTS passed=",passed," failed=",failed)
	quit(1 if failed else 0)

func capture(scene,file:String):
	scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/"+file+".png")
