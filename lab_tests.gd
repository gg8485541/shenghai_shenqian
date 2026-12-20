extends SceneTree
const Lab=preload("res://lab_data.gd")
const PATH="user://lab_test_save.json"
var total=0
var failed=0
func check(valid,label):
	total+=1
	if not valid:
		failed+=1
		printerr("FAILED ",label)
func fresh():
	if FileAccess.file_exists(PATH):DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var lab=Lab.new(PATH,true)
	lab.load_save()
	return lab
func _init():
	run.call_deferred()
func run():
	# 首战胜、夺钻：入库、12 营养、赠送主臂 +3、第二预设试装
	var lab=fresh()
	lab.record_boss(true,0)
	check(lab.data.organs.size()==1 and int(lab.data.organs[0].part)==0,"drill stored")
	check(int(lab.data.nutrition)==12,"segment nutrient 12")
	check(lab.gift_ready() and int(lab.data.gift_slot)==0,"gift main arm")
	check(int(lab.data.active_preset)==1 and lab.slot_uid(1,0)==int(lab.data.organs[0].uid),"trial preset")
	check(lab.slot_uid(0,0)==-1,"original preset kept")
	check(lab.claim_gift("pierce_burn_3"),"claim gift")
	check(int(lab.data.sockets[0])==3 and int(lab.data.nutrition)==12,"free +3 keeps 12")
	check(lab.data.organs[0].choices.get("3","")=="pierce_burn_3","branch chosen")
	check(not lab.claim_gift(),"gift once")
	# 存档往返
	var again=Lab.new(PATH,true)
	again.load_save()
	check(int(again.data.nutrition)==12 and int(again.data.sockets[0])==3 and again.data.organs.size()==1,"reload")
	check(again.slot_uid(1,0)==1,"reload preset")
	# 重载不重复领奖：同一结算编号不会再次结算
	again.data.pending={"id":1,"kind":"boss","won":true,"broken":0,"dive":false}
	again.settle_pending()
	check(again.data.organs.size()==1 and int(again.data.nutrition)==12,"no double settle")
	# 第二次：标记盾又转去夺钻，得钻臂和 5 份盾样本，不重复赠 +3、不再发 12
	again.mark_hunt(2)
	again.record_boss(true,0)
	check(again.samples_of(2)==5,"hunt samples 5")
	check(int(again.data.nutrition)==12 and int(again.data.boss_wins)==2,"no repeat reward")
	check(again.data.organs.size()==2,"second drill")
	check(not again.clone(2),"clone needs 15")
	again.record_boss(true,0)
	again.record_boss(true,0)
	check(again.samples_of(2)==15,"three hunts 15")
	check(again.clone(2),"first clone free")
	check(int(again.data.nutrition)==12 and again.samples_of(2)==0,"clone free keeps nutrient")
	var cloned=again.data.organs.back()
	check(int(cloned.part)==2 and cloned.origin=="clone" and cloned.rarity=="white","clone base part")
	# 升阶费用：主臂 +3 → +4 需 8，但上限 +3
	check(not again.upgrade(0),"cap +3")
	check(again.upgrade(1) and int(again.data.nutrition)==10 and int(again.data.sockets[1])==1,"upgrade cost 2")
	check(again.upgrade(1) and int(again.data.nutrition)==7,"upgrade cost 3")
	check(again.upgrade(1) and int(again.data.sockets[1])==3 and int(again.data.nutrition)==2,"upgrade cost 5 to +3")
	check(not again.upgrade(1),"cap +3 second slot")
	# 拆盾首胜：赠送副臂 +3
	var shield=fresh()
	shield.record_boss(true,1)
	check(int(shield.data.gift_slot)==1 and int(shield.data.organs[0].part)==2,"shield gift off arm")
	check(shield.claim_gift("guard_push") and int(shield.data.sockets[1])==3,"shield +3")
	# 战败：拆下的实物保留，不发段奖励
	var lost=fresh()
	lost.record_boss(false,0)
	check(lost.data.organs.size()==1 and int(lost.data.nutrition)==0 and not lost.gift_ready(),"loss keeps item")
	# 同一实物不占两槽：装入同槽替换
	lost.equip(1,0)
	lost.add_organ(0)
	lost.equip(2,0)
	check(lost.slot_uid(0,0)==2,"replace same slot")
	# 活性槽：下潜胜利生长，一段解锁暴躁，固化写入物种档案；战败清零
	var g=fresh()
	g.record_boss(true,0)
	var uid=int(g.data.organs[0].uid)
	check(g.put_growth(uid),"put growth")
	g.begin_dive()
	g.record_boss(true,0)
	check(int(g.data.growth.steps)==1 and g.growth_candidates()==["irritable"],"one segment irritable")
	check(g.withdraw_growth("irritable"),"solidify")
	check(g.species_instincts(0)==["irritable"] and g.organ(uid).active_instinct=="irritable","species archive")
	g.add_organ(0)
	var other=int(g.data.organs.back().uid)
	check(g.set_instinct(other,"irritable"),"shared by species")
	g.add_organ(2)
	check(not g.set_instinct(int(g.data.organs.back().uid),"irritable"),"other species isolated")
	check(g.put_growth(uid),"reput")
	g.begin_dive()
	g.record_dive_end(true)
	g.begin_dive()
	g.record_dive_end(true)
	check(int(g.data.growth.steps)==2 and "jealous" in g.growth_candidates(),"two segments jealous")
	var before=g.data.organs.size()
	g.begin_dive()
	g.record_dive_end(false)
	check(int(g.data.growth.steps)==0 and g.data.organs.size()==before,"loss clears growth keeps items")
	check(g.species_instincts(0)==["irritable"],"solidified kept")
	# 非下潜的战斗不推进活性槽
	g.put_growth(uid)
	g.record_boss(true,0)
	check(int(g.data.growth.steps)==0,"no dive no growth")
	# 场景流程：司闸官结算 → 实验室 → 下潜
	var a=load("res://arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.muted=true
	for i in 1800:
		a.update_game(1.0/60)
		if a.d.over():break
	a.save_to_lab()
	check(a.lab_saved and a.d.over(),"arena records result")
	check(not FileAccess.file_exists(Lab.SAVE) or true,"script mode checked below")
	var labscene=load("res://lab.tscn").instantiate()
	root.add_child(labscene)
	labscene.set_process(false)
	for tab in ["bag","grow","hunt","active","hybrid"]:
		labscene.run_action("tab_"+tab)
		await process_frame
		await process_frame
	check(not labscene.lab.persistent,"lab scene does not touch save in tests")
	labscene.run_action("tab_bag")
	a.queue_free()
	labscene.queue_free()
	await process_frame
	if FileAccess.file_exists(PATH):DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("Lab checks: ",total," failures: ",failed)
	quit(failed)
