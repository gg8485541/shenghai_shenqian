extends SceneTree
# 19 号方案专项回归测试：结构化战利品记录、旧存档兼容、掉落动画状态机、顶部抽屉与暂停逻辑。

const Lab := preload("res://lab_data.gd")
const Run := preload("res://reef_run.gd")
const Fight := preload("res://reef_fight.gd")
const Circuit := preload("res://circuit.gd")
const LootUi := preload("res://loot_ui.gd")

var checks := 0
var fails := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)

func _new_store(zone: String = "reef") -> Lab:
	var s := Lab.new("", false)
	s.data.boss_wins = 2
	s.data.bell_unlocked = true
	s.data.furnace_unlocked = true
	s.data.spire_unlocked = true
	s.data.chamber_unlocked = true
	s.data.endless_unlocked = true
	s.data.dive_zone = zone
	return s

func _test_normal_and_boss_loot():
	var s := _new_store("reef")
	var r := Run.new(s)
	r.r.seed = 202619
	r.start_room("A")
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	# 破拆并击杀全部敌人
	for i in f.targets.size():
		f.targets[i].shell = 5
		f.targets[i].hp = 5
		f.hit(i, 40, 0, null, 40)
	r.settle(f)
	ok(r.r.last_battle_loot.size() > 0, "普通房胜利应记录 last_battle_loot")
	ok(r.r.haul_loot.size() >= r.r.last_battle_loot.size(), "haul_loot 应累积本场掉落")
	ok(bool(r.r.last_battle_loot[0].won), "胜利掉落应标记 won=true")

	# 首领房胜利（含器官、营养液与触媒）
	r.r.depth = 3
	r.start_room("H")
	var fb := Fight.new(Circuit.FIRE)
	fb.enter(r.r)
	fb.targets[0].shell = 0
	fb.targets[0].hp = 0
	r.settle(fb)
	var kinds := {}
	for it in r.r.last_battle_loot:
		kinds[str(it.kind)] = true
	ok(kinds.has("organ") or kinds.has("sample"), "首领胜利应包含器官或样本掉落")
	ok(kinds.has("nutrition"), "首领胜利应记录营养液掉落")
	ok(kinds.has("catalyst"), "超压首领胜利应记录触媒/禁忌畸变液掉落")

func _test_defeat_salvage_and_rift_and_contract():
	# 战败抢救残骸
	var s := _new_store("reef")
	var r := Run.new(s)
	r.r.seed = 777
	r.start_room("A")
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	f.targets[0].shell = 5
	f.hit(0, 10, 0, null, 20)
	f.hp = 0
	r.settle(f)
	ok(r.r.last_battle_loot.size() > 0, "战败但已实拆时应记录抢救残骸")
	for it in r.r.last_battle_loot:
		ok(not bool(it.won), "战败掉落应标记 won=false")

	# 章节裂隙 X
	var sx := _new_store("furnace")
	var rx := Run.new(sx)
	rx.r["rift_open"] = true
	rx.r["rift_cleared"] = false
	rx.start_room("X")
	var fx := Fight.new(Circuit.FIRE)
	fx.enter(rx.r)
	for u in fx.targets:
		u.hp = 0
	rx.settle(fx)
	var has_fluid := false
	for it in rx.r.last_battle_loot:
		if str(it.catalyst_id) == "aberrant_fluid":
			has_fluid = true
	ok(has_fluid, "章节裂隙通关应记录禁忌畸变液掉落")

	# 无尽契约兑现
	var se := _new_store("endless")
	se.data["hunt_contract"] = {"id": "c19", "active": true, "part": 0, "faction": "bone_court", "relic": "relic_ichor_leech", "fulfilled": false}
	var re := Run.new(se)
	re.start_room("G")
	var fe := Fight.new(Circuit.FIRE)
	fe.enter(re.r)
	for u in fe.targets:
		u.hp = 0
	re.settle(fe)
	var has_contract := false
	for it in re.r.last_battle_loot:
		if str(it.kind) == "contract":
			has_contract = true
			var q := LootUi.quality_info(it)
			ok(bool(q.is_gilded) and int(q.rank) == 4, "契约保底应识别为鎏金最高阶品质")
	ok(has_contract, "无尽精英房兑现契约应记录 contract 掉落")

func _test_old_save_fallback_and_anim():
	var legacy_trip := {
		"haul_loot": [],
		"reward_log": [
			{"kind": "organ", "part": 1, "rarity": "purple", "faction": "heretic_lab", "relic": "relic_dual_port", "relic_tier": 2, "amount": 1, "broken": true, "reason": "精准破拆", "source": "血镰螳螂", "outcome": "完整件"},
			{"kind": "sample", "part": 9, "amount": 3, "reason": "直接击杀", "source": "毒蟾", "outcome": "样本 +3"},
		]
	}
	var items := LootUi.collect_run_loot(legacy_trip)
	ok(items.size() == 2, "旧存档无 haul_loot 时应从 reward_log 回退合成")
	var sum := LootUi.summarize_loot(items)
	ok(sum.organs.size() == 1 and int(sum.sample_total) == 3 and int(sum.relic_count) == 1, "summarize_loot 应准确统计器官/样本/遗物")
	ok(int(sum.best_rank) == 4, "含遗物的紫装 best_rank 应为 4")

	var built := LootUi.build_anim_entries(items, {}, LootUi.COMBAT_BAG_CENTER, true)
	ok(built.entries.size() == 2 and float(built.end_t) > 0.8, "build_anim_entries 应生成完整动画序列")
	ok(int(built.entries[0].q.rank) <= int(built.entries[1].q.rank), "动画应按品质升序出场（高品压轴）")
	var fast_end := LootUi.accelerate_anim(built.entries, 0.15)
	ok(fast_end < float(built.end_t), "accelerate_anim 应明显缩短剩余动画时长")
	var step := LootUi.step_anim(built.entries, fast_end + 0.2, null, Callable())
	ok(int(step.landed_count) == 2 and bool(step.all_done), "推进至结束后全部物品应入袋完成")

func _make_demo_items(count: int, include_purple: bool, rarity_base: String = "white") -> Array:
	var out: Array = []
	for i in count:
		if include_purple and i == count - 1:
			out.append({"kind": "organ", "part": 0, "slot": 0, "rarity": "purple", "faction": "brass_order", "amount": 1})
		elif rarity_base == "sample":
			out.append({"kind": "sample", "part": 9, "amount": 2})
		elif rarity_base == "blue":
			out.append({"kind": "organ", "part": 2, "slot": 1, "rarity": "blue", "amount": 1})
		else:
			out.append({"kind": "organ", "part": i % 6, "slot": i % 6, "rarity": "white", "amount": 1})
	return out

func _test_anim_pacing_and_modes():
	# 1. 普通胜利各档位与件数均应严格落在 1.10s ~ 1.65s
	var cases := [
		["1件样本", _make_demo_items(1, false, "sample")],
		["1件蓝装", _make_demo_items(1, false, "blue")],
		["1件紫装", _make_demo_items(1, true, "white")],
		["4件含紫", _make_demo_items(4, true, "white")],
		["6件含紫", _make_demo_items(6, true, "white")],
		["12件含紫", _make_demo_items(12, true, "white")],
	]
	for c in cases:
		var lbl: String = str(c[0])
		var built := LootUi.build_anim_entries(c[1], {}, LootUi.COMBAT_BAG_CENTER, true)
		var et := float(built.end_t)
		ok(et >= 1.10 and et <= 1.65, "%s 胜利演出时长应在 1.10~1.65s，实际 %.3fs" % [lbl, et])

	# 2. 多件错峰压缩 + 紫装压轴最后入袋 + 手动加速
	var b6 := LootUi.build_anim_entries(_make_demo_items(6, true, "white"), {}, LootUi.COMBAT_BAG_CENTER, true)
	var e6: Array = b6.entries
	ok(e6.size() == 6, "6件含紫应生成 6 个动画项")
	var stagger_span := float(e6[5].delay) - float(e6[0].delay)
	ok(stagger_span <= 0.181, "6件错峰总跨度应压缩在 0.18s 内，实际 %.3fs" % stagger_span)
	ok(int(e6[5].q.rank) >= 3, "紫装应排在最末压轴出场")
	var prev_end := float(e6[4].delay) + float(e6[4].pop_dur) + float(e6[4].hold_dur) + float(e6[4].fly_dur)
	var purple_end := float(e6[5].delay) + float(e6[5].pop_dur) + float(e6[5].hold_dur) + float(e6[5].fly_dur)
	ok(purple_end > prev_end + 0.08, "紫装压轴入袋应晚于前一件普通件")
	var fast6 := LootUi.accelerate_anim(e6, 0.15)
	ok(fast6 < float(b6.end_t) - 0.5, "6件含紫手动加速应大幅缩短时长")
	var st6 := LootUi.step_anim(e6, fast6 + 0.05, null, Callable())
	ok(int(st6.landed_count) == 6 and bool(st6.all_done), "加速推进后 6 件应全部入袋")

	# 3. 战败抢救残骸应短于胜利且全部入袋
	for cnt in [1, 6]:
		var bd := LootUi.build_anim_entries(_make_demo_items(cnt, true, "white"), {}, LootUi.COMBAT_BAG_CENTER, false)
		var bv := LootUi.build_anim_entries(_make_demo_items(cnt, true, "white"), {}, LootUi.COMBAT_BAG_CENTER, true)
		ok(float(bd.end_t) < 1.05 and float(bd.end_t) < float(bv.end_t), "战败 %d 件应明显短于胜利，实际 %.3fs" % [cnt, float(bd.end_t)])
		var sd := LootUi.step_anim(bd.entries, float(bd.end_t) + 0.05, null, Callable())
		ok(int(sd.landed_count) == cnt and bool(sd.all_done), "战败 %d 件结束后应全部入袋" % cnt)

func _test_live_reef_scene():
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	await process_frame
	reef.sound.muted = true
	reef.trip["mutations"] = ["mut_bloodclock", "mut_field_suture"]
	reef.trip["haul_loot"] = [
		{"kind": "organ", "part": 0, "slot": 0, "rarity": "purple", "faction": "brass_order", "relic": "relic_ichor_leech", "relic_tier": 2, "amount": 1, "is_new": true, "broken": true, "reason": "精准破拆", "source": "铆骨司闸官", "title": "肉钻", "full_name": "暴胀肉钻臂", "outcome": "完整件"},
	]
	reef.show_page("fork")
	reef.timeout = 2.5
	reef.act("dock_loot")
	ok(reef.inspect_drawer == "loot", "点击 dock_loot 应打开战利品抽屉")
	reef._process(0.5)
	ok(is_equal_approx(reef.timeout, 2.5), "打开抽屉时航线自动前进倒计时应暂停")
	reef.act("drawer_tab_mutations")
	ok(reef.inspect_drawer == "mutations", "应可切换至局内畸变页签")
	reef.act("drawer_tab_build")
	ok(reef.inspect_drawer == "build", "应可切换至状态与羁绊页签")
	reef.act("drawer_close")
	ok(reef.inspect_drawer == "", "点击关闭应退出抽屉")

	# 战斗中打开抽屉应自动暂停，关闭后自动恢复
	reef.fight()
	ok(not reef.paused, "进入战斗默认未暂停")
	reef.act("dock_build")
	ok(reef.inspect_drawer == "build" and reef.paused and reef.drawer_auto_paused, "战斗中打开抽屉应自动暂停")
	reef.act("drawer_close")
	ok(reef.inspect_drawer == "" and not reef.paused, "关闭抽屉应恢复战斗")

	# 实机常速 / 快进 / 战败掉落演出时长分测
	for u in reef.d.targets:
		u.hp = 0
	reef.hitstop = 0.0
	var run_anim := func(items_arr: Array, won_flag: bool, spd: float) -> float:
		var built := LootUi.build_anim_entries(items_arr, {}, LootUi.COMBAT_BAG_CENTER, won_flag)
		reef.page = "fight"
		reef.trip["phase"] = "fork" if won_flag else "lost"
		reef.inspect_drawer = ""
		reef.paused = false
		reef.hitstop = 0.0
		reef.current_speed = spd
		reef.ended = reef.time
		reef.loot_anim = built.entries
		reef.loot_anim_end = float(built.end_t)
		reef.loot_anim_t = 0.0
		reef.loot_anim_active = true
		var wall := 0.0
		var dt := 0.05
		while reef.loot_anim_active and wall < 5.0:
			reef._process(dt)
			wall += dt
		return wall
	var items6 := _make_demo_items(6, true, "white")
	var normal_wall: float = run_anim.call(items6, true, 0.6)
	var fast_wall: float = run_anim.call(items6, true, 1.0)
	var defeat_wall: float = run_anim.call(_make_demo_items(4, true, "white"), false, 0.6)
	ok(normal_wall >= 1.10 and normal_wall <= 1.68, "实机常速 6 件含紫耗时应在目标区间，实际 %.2fs" % normal_wall)
	ok(fast_wall < normal_wall - 0.25 and fast_wall <= 1.25, "实机快进应以 1.35x 显著缩短耗时，实际 %.2fs (常速 %.2fs)" % [fast_wall, normal_wall])
	ok(defeat_wall < 1.0, "实机战败抢救演出应小于 1.0s，实际 %.2fs" % defeat_wall)
	reef.queue_free()

func _init():
	call_deferred("_run")

func _run():
	_test_normal_and_boss_loot()
	_test_defeat_salvage_and_rift_and_contract()
	_test_old_save_fallback_and_anim()
	_test_anim_pacing_and_modes()
	await _test_live_reef_scene()
	print("Loot UI checks: %d, failures: %d" % [checks, fails])
	quit(fails)
