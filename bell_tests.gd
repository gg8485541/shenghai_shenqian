extends SceneTree
# 阶段 C1 · 第二层「骨钟工坊」无头回归与平衡测试：
# 1. 验证肉渠首领胜利永久解锁骨钟工坊（bell_unlocked）及潜钟跨区下潜；
# 2. 验证灼烧锅炉套（拆胸甲留钟槌白嫖机巧加速）与流血母巢套（拆钟槌停震荡稳健压制）
#    两套基础构筑均能越过骨钟工坊 4 条常压路线及钟楼监工；
# 3. 验证肋骨钟摆环境脉冲（每 5s 给机巧 -1.0s，拆钟槌后监工停摆且无震荡）；
# 4. 验证骨钟首胜解锁 +5 蜕变上限、+5 分支实际战斗效果、第二培养舱并行推进与去重。

const LabStore = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")

var fails := 0
var checks := 0

func expect(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		push_error("FAIL: " + msg)

func run_bell_route(parts: Array, branch1: String, branch2: String, boss_side: int, depth_count := 1, loadout := {}) -> Dictionary:
	var store := LabStore.new("", false)
	store.data.boss_wins = 1
	store.data.bell_unlocked = true
	store.data.dive_zone = "bell"
	var run := Run.new(store)
	run.r.side = boss_side
	var route := ["A", branch1, "D", branch2, "G", "H"]
	var summary := []
	var total_chimes := 0
	var boss_hp := 0
	var boss_sec := 0
	for depth in range(1, depth_count + 1):
		if depth == 2:
			run.deeper()
		for room in route:
			if room == "E":
				run.start_room("E")
				continue
			if not (depth == 2 and room == "A"):
				run.start_room(room)
			var f := Fight.new(parts, true, true, 50 if parts[0] == 0 else 0, 0, true, loadout)
			f.enter(run.r)
			while not f.over() and f.clock < 6000:
				f.tick()
			total_chimes += f.bell_chimes
			if room == "H":
				boss_hp = f.hp
				boss_sec = f.clock / 100
			summary.append("%s:%d/%d" % [room, f.clock / 100, f.hp])
			run.settle(f)
			if run.r.phase == "lost":
				return {"won": false, "hp": 0, "summary": " ".join(summary), "chimes": total_chimes, "store": store, "run": run}
	return {"won": true, "hp": run.r.hp, "boss_hp": boss_hp, "boss_sec": boss_sec, "summary": " ".join(summary), "chimes": total_chimes, "store": store, "run": run}

func _init():
	# 1. 肉渠首胜解锁骨钟工坊 + 潜钟跨区下潜
	var s1 := LabStore.new("", false)
	s1.data.boss_wins = 1
	var r1 := Run.new(s1)
	expect(not bool(s1.data.bell_unlocked), "肉渠首领未胜前骨钟工坊应锁定")
	expect(not s1.set_dive_zone("bell"), "未解锁时禁止切换到骨钟工坊")
	r1.start_room("H")
	var fh := Fight.new(Circuit.FIRE, true, true, 50, 0, true, {})
	fh.enter(r1.r)
	while not fh.over() and fh.clock < 6000:
		fh.tick()
	r1.settle(fh)
	expect(bool(s1.data.bell_unlocked), "击败肉渠首领后应永久解锁骨钟工坊")
	expect(r1.r.phase == "bell", "肉渠常压首领胜利应进入潜钟")
	r1.cross_to_bell()
	expect(r1.zone_id() == "bell" and r1.r.room == "A" and r1.r.depth == 1, "潜钟跨区下潜应进入骨钟常压 A 房")

	# 2. 两套构筑各用不同策略越过骨钟工坊 4 条常压路线 + 首领钟楼监工
	# 灼烧锅炉套（机巧多）：拆胸甲（side=5）留钟槌白嫖钟摆 -1.0s 加速
	for pair in [["B", "E"], ["B", "F"], ["C", "E"], ["C", "F"]]:
		var res_fire := run_bell_route(Circuit.FIRE, pair[0], pair[1], 5, 1)
		print("BELL FIRE %s%s (plate) -> won=%s hp=%d chimes=%d | %s" % [pair[0], pair[1], str(res_fire.won), res_fire.hp, res_fire.chimes, res_fire.summary])
		expect(res_fire.won, "灼烧套拆胸甲应能通关骨钟常压 %s%s" % [pair[0], pair[1]])
		expect(res_fire.chimes >= 3, "灼烧套留钟槌应触发多次肋骨钟摆脉冲")

	# 流血母巢套（血肉多）：拆钟槌（side=4）停震荡稳健压制
	for pair in [["B", "E"], ["B", "F"], ["C", "E"], ["C", "F"]]:
		var res_brood := run_bell_route(Circuit.BROOD, pair[0], pair[1], 4, 1)
		print("BELL BROOD %s%s (hammer) -> won=%s hp=%d chimes=%d | %s" % [pair[0], pair[1], str(res_brood.won), res_brood.hp, res_brood.chimes, res_brood.summary])
		expect(res_brood.won, "流血母巢套拆钟槌应能通关骨钟常压 %s%s" % [pair[0], pair[1]])

	# 3. 验证两种拆法对钟楼监工的真实机制差异（留槌钟响多 vs 拆槌停摆）
	var f_plate := Fight.new(Circuit.FIRE, true, true, 50, 0, true, {})
	f_plate.enter({"zone": "bell", "room": "H", "depth": 1, "hp": 100, "charge": 0, "ward": 0, "path": "B", "side": 5, "cool": []})
	while not f_plate.over() and f_plate.clock < 6000:
		f_plate.tick()
	var f_hammer := Fight.new(Circuit.BROOD, true, true, 0, 0, true, {})
	f_hammer.enter({"zone": "bell", "room": "H", "depth": 1, "hp": 100, "charge": 0, "ward": 0, "path": "C", "side": 4, "cool": []})
	while not f_hammer.over() and f_hammer.clock < 6000:
		f_hammer.tick()
	expect(5 in f_plate.torn and f_plate.bell_chimes >= 2, "拆胸甲应留住钟槌持续敲响")
	expect(4 in f_hammer.torn and f_hammer.hp > 0, "拆钟槌应成功破槌并存活击杀监工")

	# 4. 验证骨钟首胜解锁 +5 上限、+5 分支实际生效与第二培养舱并行推进
	var win_res := run_bell_route(Circuit.FIRE, "B", "E", 5, 2)
	var st: LabStore = win_res.store
	expect(int(st.data.bell_wins) >= 1, "骨钟首领胜利应累加 bell_wins")
	expect(st.tier_cap() == 5, "骨钟首胜后接驳位上限应开放至 +5")
	expect(st.culture_slots() == 2, "骨钟首胜后应开放第二培养舱")
	expect(bool(st.data.bell_deep_clear) == win_res.won, "加压骨钟通关应记录 bell_deep_clear")

	# 升级主臂和副臂至 +5，测试 +5 分支选择与战斗效果
	st.data.nutrition = 200
	var drill_uid := st.add_organ(0, "purple", "", "boss")
	var shield_uid := st.add_organ(2, "purple", "", "boss")
	st.equip(drill_uid)
	st.equip(shield_uid)
	for _k in 5:
		expect(st.upgrade(0), "主臂应能连续升至 +5")
		expect(st.upgrade(1), "副臂应能连续升至 +5")
	expect(int(st.data.sockets[0]) == 5 and int(st.data.sockets[1]) == 5, "主副臂均已达 +5")
	expect(not st.upgrade(0), "+5 后应受当前上限拦截")
	expect(st.choose_branch(drill_uid, "burn_tag_haste", 5), "应可选主臂 +5 余烬提速分支")
	expect(st.choose_branch(shield_uid, "saw_vuln", 5), "应可选副臂 +5 锯创易伤分支")
	var fx := st.combat_effects()
	expect(fx[0].branch5 == "burn_tag_haste" and fx[1].branch5 == "saw_vuln", "combat_effects 应透传 +5 分支")

	# 在战斗中验证 +5 余烬提速（boiler_bonus）与 +5 锯创易伤（mech_vuln）实际触发
	var c5 := Circuit.new(Circuit.FIRE, true, true, 50, 0, true, fx)
	var saw_b5_note := false
	var saw_vuln_note := false
	for _t in 1800:
		c5.tick()
		if c5.over():
			break
	for row in c5.history:
		if "余烬提速" in str(row[1]):
			saw_b5_note = true
		if "机巧易伤" in str(row[1]):
			saw_vuln_note = true
	expect(saw_b5_note, "+5 余烬提速应在实战命中灼烧目标时触发")
	expect(saw_vuln_note, "+5 机巧易伤应在实战格挡反锯时触发")

	# 双培养舱并行孵化与事件去重
	st.data.genes["0"] = true
	st.data.genes["1"] = true
	var p1 := st.start_culture("drill_stomach", null, "burn", 101, "stable")
	var p2 := st.start_culture("drill_sickle", null, "bleed", 202, "stable")
	var p3 := st.start_culture("shield_crab", null, "block", 303, "stable")
	expect(not p1.is_empty() and not p2.is_empty() and p3.is_empty(), "双培养舱应允许同时开 2 项、拦截第 3 项")
	st.advance_culture("bell:ev:1", 10, false, {"burn": true})
	st.advance_culture("bell:ev:1", 10, false, {"burn": true}) # 重复事件去重
	expect(int(p1.progress) == 15 and int(p2.progress) == 10, "双舱并行推进应各自按脐带达标加分且同事件去重")

	# 存档重载保留 bell_unlocked / bell_wins / dive_zone / +5 分支
	var tmp := "user://bell_test_save.json"
	var sv := LabStore.new(tmp, true)
	sv.data = st.data.duplicate(true)
	sv.set_dive_zone("bell")
	var sv2 := LabStore.new(tmp, true)
	sv2.load_save()
	expect(bool(sv2.data.bell_unlocked) and int(sv2.data.bell_wins) >= 1 and sv2.data.dive_zone == "bell", "存档重载应保留骨钟解锁、胜场与所选层区")
	expect(sv2.tier_cap() == 5 and sv2.culture_slots() == 2, "重载后 +5 上限与双培养舱应保持生效")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))

	print("Bell Workshop tests: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)
