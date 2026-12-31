extends SceneTree
const Circuit=preload("res://circuit.gd")
const Lab=preload("res://lab_data.gd")
const Run=preload("res://reef_run.gd")
const Fight=preload("res://reef_fight.gd")
const Weapons=preload("res://arm_weapons.gd")
const Loot=preload("res://loot_ui.gd")
var passed:=0
var failed:=0

func _init():
	call_deferred("run")

func check(ok:bool,label:String):
	if ok:passed+=1
	else:
		failed+=1
		printerr("FAIL ",label)

func test_rolls():
	var lab:=Lab.new("",false)
	lab.equip(lab.add_organ(1))
	lab.set_weapon(0,"disc")
	var trip:=Run.new(lab)
	for key in ["A","F","G","H","X"]:
		trip.r.room=key
		var found:=0
		var preferred:=0
		var purple:=0
		var white:=0
		var kinds:={}
		# 普通房仅 10% 掉落，扩大种子数，覆盖 48 个型号。
		var trials:=16000 if key=="A" else 3000
		for sd in trials:
			trip.r.seed=sd
			var drop:=trip._roll_weapon()
			if drop.is_empty():continue
			found+=1
			kinds[drop.id]=true
			if drop.id=="disc":preferred+=1
			if drop.quality=="white":white+=1
			if drop.quality in ["purple","gold","crimson"]:purple+=1
		print("WEAPON_ROLL ",key," count=",found," preferred=",preferred," white=",white," high=",purple)
		if key=="A":check(found>trials*0.06 and found<trials*0.14,"普通房掉落")
		elif key=="F":check(found>trials*0.42 and found<trials*0.58,"加战房掉落")
		else:check(found==trials,"房间保底 "+key)
		check(kinds.size()==Weapons.LIST.size() and preferred>found*0.4 and preferred<found*0.7,"偏好已装，所有武器仍可掉落 "+key)
		if key in ["X","H"]:check(white==0 and purple>0,"蓝高品保底 "+key)
		else:check(white>0 and purple>0,"全品阶可达 "+key)
	check(lab.data.weapon_rack.is_empty() and lab.data.weapon_scrap==0,"预览不发奖")

func test_room_rewards(lab:Lab):
	var trip:=Run.new(lab)
	trip.r.seed=509
	trip.r.depth=2
	trip.r.rift_open=true
	for key in ["X","G","H"]:
		trip.start_room(key)
		var expected:=trip._roll_weapon()
		check(not expected.is_empty() and expected==trip._roll_weapon(),"固定种子保底 "+key)
		if key!="G":check(expected.quality in ["blue","purple","gold","crimson"],"裂隙和首领保底蓝 "+key)
		var before:=int(lab.data.weapon_scrap)
		var f:=Fight.new(Circuit.FIRE)
		f.enter(trip.r)
		for u in f.targets:u.hp=0
		trip.settle(f)
		var sum:=Loot.summarize_loot(trip.r.last_battle_loot)
		check(sum.weapons.size()==1 and sum.weapons[0].weapon_id==expected.id and sum.weapons[0].rarity==expected.quality,"掉落实物 "+key)
		check(int(sum.scrap)>0 and lab.data.weapon_scrap==before+sum.scrap,"锻材到账 "+key)
		var saved:=Lab.new(lab.path,true)
		saved.load_save()
		var resumed:=Run.new(saved)
		resumed.settle(f)
		trip.settle(f)
		check(saved.data.weapon_scrap==lab.data.weapon_scrap and lab.data.weapon_scrap==before+sum.scrap,"重复结算与读档不多发 "+key)
		var haul:=Loot.summarize_loot(Loot.collect_run_loot(resumed.r))
		check(haul.weapons.size()==["X","G","H"].find(key)+1 and haul.scrap==saved.data.weapon_scrap,"战利品历史 "+key)
		if key=="H":check(sum.nutrition>0 and sum.organs.size()>0,"原首领奖励保留")
	var last:=int(lab.data.weapon_scrap)
	trip.start_room("G")
	var lost:=Fight.new(Circuit.FIRE)
	lost.enter(trip.r)
	lost.hp=0
	trip.settle(lost)
	check(lab.data.weapon_scrap==last and Loot.summarize_loot(trip.r.last_battle_loot).weapons.is_empty(),"战败不发，旧收获保留")
	trip.finish()
	check("锻材" in lab.data.report[1] and lab.data.weapon_scrap==last,"返航保留")

func test_next_room()->Run:
	var lab:=Lab.new("",false)
	for id in Circuit.FIRE:lab.equip(lab.add_organ(id))
	lab.set_weapon(1,"disc")
	var trip:=Run.new(lab)
	trip.r.room="G"
	for sd in 200:
		trip.r.seed=sd
		var drop:=trip._roll_weapon()
		if drop.id=="disc" and drop.quality=="blue":break
	trip.start_room("G")
	var first:=Fight.new(Circuit.FIRE,true,true,0,0,true,lab.combat_effects())
	first.enter(trip.r)
	for u in first.targets:u.hp=0
	trip.settle(first)
	check(first.effects[1].weapon_quality=="white" and lab.weapon_info("disc").quality=="blue","升品不回写上一场")
	trip.start_room("H")
	var second:=Fight.new(Circuit.FIRE,true,true,0,0,true,lab.combat_effects())
	second.enter(trip.r)
	check(second.effects[1].weapon_quality=="blue","同趟下一房读取新品质")
	for tick in 650:second.tick()
	check(second.weapon_ready[1]>0,"下一房自然出手")
	return trip

func test_combat():
	var lab:=Lab.new("",false)
	for part in Circuit.FIRE:lab.equip(lab.add_organ(part))
	for id in Weapons.LIST:
		lab.set_weapon(1,id)
		lab.receive_weapon(id,"purple")
		lab.data.weapon_scrap=30
		for level in 5:
			check(lab.upgrade_weapon(id) and lab.weapon_info(id).level==level+1,id+" 强化 "+str(level+1))
		check(lab.data.weapon_scrap==0 and lab.weapon_info(id).cap==12 and lab.weapon_info(id).cost==12,"紫品+5后仍可继续强化至+12 "+id)
		var d=Circuit.new(Circuit.FIRE,true,true,0,0,true,lab.combat_effects())
		d.begin(1,Circuit.NORMAL,d.root_event(1))
		for at in [15,18,22,31,34,35,40,44,54,62]:
			d.clock=at
			d.impacts()
		match id:
			"tower":check(is_equal_approx(d.ward,17.05),"塔盾 15.5 基础膜")
			"thorn":
				d.take_player_damage(10)
				check(d.dealt==25 and d.hp==96,"圆盾反刺强化")
			"disc":check(d.dealt==26 and d.targets[0].blood==1 and is_equal_approx(d.ward,3.3),"回切增伤不重复加膜")
			"gun":check(d.hits==3 and d.dealt==19,"三段均摊 gun")
			"swords":check(d.hits==3 and d.dealt==20,"三段均摊 swords")
			"lance":check(d.dealt==22 and d.targets[0].shell==36,"长枪保持破韧")
			"cleaver":
				check(d.targets[0].hp==d.targets[0].maximum-20,"斩刀主目标增伤")
				check(d.targets[1].hp==d.targets[1].maximum-6 and d.dealt==26,"斩刀同排溅射维持 6 伤")
			"frost":check(d.dealt==18 and d.targets[1].frost==3,"霜杖不重复加层")

func test_save(path:String)->Lab:
	var lab:=Lab.new(path,true)
	for part in Circuit.FIRE:lab.equip(lab.add_organ(part))
	lab.set_weapon(0,"disc")
	lab.set_weapon(1,"disc")
	lab.data.erase("weapon_rack")
	lab.data.erase("weapon_scrap")
	lab.save()
	lab.load_save()
	check(lab.weapon_at(0)=="disc" and lab.weapon_info("disc").power==19 and lab.data.weapon_scrap==0,"旧档原样保留白装")
	check(not lab.upgrade_weapon("disc") and not lab.upgrade_weapon("missing"),"材料不足及未知型号")
	check(lab.receive_weapon("bad","blue").is_empty() and lab.receive_weapon("disc","bad").is_empty(),"拒绝无效掉落")
	check(lab.receive_weapon("disc","blue").improved and lab.data.weapon_scrap==1,"升蓝回收白件")
	check(not lab.receive_weapon("disc","blue").improved and lab.data.weapon_scrap==5,"同品回收蓝件+4")
	check(lab.upgrade_weapon("disc") and lab.data.weapon_scrap==3,"升至 +1")
	check(lab.collect_work(0),"收藏强化武器")
	lab.receive_weapon("disc","purple")
	lab.receive_weapon("disc","white")
	lab.receive_weapon("disc","purple")
	check(lab.data.weapon_scrap==15 and lab.weapon_info("disc").quality=="purple" and lab.weapon_info("disc").level==1,"保留最高品质与强化，回收低品和同品")
	lab.set_weapon(0,"tower")
	lab.load_save()
	check(lab.data.weapon_scrap==15 and lab.wear_work(0),"重载与穿回")
	# V2.0 六档品质升品、+15 上限与融合槽持久化验证
	lab.data.weapon_scrap=500
	check(lab.set_weapon_graft("disc",0,"graft_furnace") and lab.weapon_info("disc").grafts==["graft_furnace"],"紫品开放 1 融合槽")
	check(not lab.set_weapon_graft("disc",1,"graft_flesh"),"紫品拒绝第 2 融合槽")
	check(lab.promote_weapon("disc") and lab.weapon_info("disc").quality=="gold" and lab.weapon_info("disc").cap==15,"手动升金保留等级与融合槽")
	check(lab.promote_weapon("disc") and lab.weapon_info("disc").quality=="crimson" and lab.weapon_info("disc").graft_slots==2,"升绯红开放双融合槽")
	check(lab.set_weapon_graft("disc",1,"graft_flesh") and lab.weapon_info("disc").grafts==["graft_furnace","graft_flesh"],"绯红双融持久化")
	while lab.weapon_info("disc").level<15:
		check(lab.upgrade_weapon("disc"),"绯红升至 +15")
	check(not lab.upgrade_weapon("disc") and lab.weapon_info("disc").cost==0,"+15 封顶不扣费")
	# 复位 disc 锻材以便后续 UI 测试断言
	lab.data.weapon_scrap=15
	lab.data.weapon_rack["disc"]={"quality":"purple","level":1,"picks":{}}
	lab.save()
	var fx:=lab.combat_effects()
	check(fx[0].weapon_quality=="purple" and fx[1].weapon_level==1 and fx[0].weapon_level==1,"双臂同款共享")
	check(lab.data.gallery[0].snapshot.effects["0"].weapon_quality=="blue" and not lab.work_diff_from_snapshot(0).is_empty(),"六席快照不随升品改变")
	var bad:=Lab.new(path+"/blocked",true)
	bad.data.weapon_scrap=2
	check(not bad.upgrade_weapon("gun") and bad.data.weapon_scrap==2 and bad.weapon_info("gun").level==0,"存档失败回滚")
	return lab

func run():
	var path:="user://weapon_growth_%d.json"%Time.get_ticks_usec()
	var expedition:=Lab.new(path,true)
	expedition.data.boss_wins=2
	expedition.data.bell_unlocked=true
	test_rolls()
	test_room_rewards(expedition)
	test_combat()
	var earned:=test_next_room()
	var lab:=test_save(path)
	var ui=load("res://lab.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	ui.lab=lab
	ui.pick=lab.slot_uid(0,1)
	ui.run_action("tab_weapons")
	ui.run_action("wslot_1")
	ui.run_action("weapon_upgrade")
	check(lab.weapon_info("disc").level==2 and lab.data.weapon_scrap==11,"仓库强化按钮")
	if DisplayServer.get_name()!="headless":
		ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/weapon-growth.png")
	ui.run_action("tab_bench")
	check(ui.bench_result.weapon_only and lab.data.weapon_scrap==11,"武器对照不消耗锻材")
	ui.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		var reef=load("res://reef.tscn").instantiate()
		root.add_child(reef)
		reef.store=earned.lab
		reef.journey=earned
		reef.trip=earned.r
		reef.show_page("fork")
		reef.act("dock_loot")
		reef.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/weapon-loot.png")
		reef.queue_free()
		await process_frame
	for suffix in ["",".prev"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	# A headless workshop can open and close before the first audio mix.
	if DisplayServer.get_name()=="headless":await create_timer(.15).timeout
	root.get_node("AudioHub").stop_bgm(0.)
	await create_timer(.25).timeout
	print("WEAPON_GROWTH_TESTS passed=",passed," failed=",failed)
	quit(1 if failed else 0)
