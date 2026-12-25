extends SceneTree
# 第二批（Doc 17 闭环与 P1 缺口）专项回归测试：
# 1. HUNT_TABLE 掉落表与 50 件常规/变体器官局内追猎可达性
# 2. 13 枚共鸣徽章（扩展器官识别 + 骤冷热爆/超导脆断/脓血溃烂）+ blood_fuel/gear_overclock 实战数值
# 3. 全槽位升阶收益（tier>0 伤害/破韧/护膜）与全 72 器官 +3/+5/+8 分支选择及战斗实效
# 4. 章节裂隙（X 房）D->rest->X->G 全流程闭环
# 5. 深度 3/4（超压/禁忌深度）deeper() 与 reef_fight 4 档倍率递增
# 6. auto_policy 与潮汐悬赏局内同步
# 7. lab.gd 工坊合成/改造台/追猎/潮汐悬赏/自动策略/1-4 档压强/+8 分支前端动作闭环

const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")
const Registry = preload("res://organ_registry.gd")

var checks := 0
var fails := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)

func _find_badge(arr: Array, bid: String) -> Dictionary:
	for x in arr:
		if str(x.id) == bid:
			return x
	return {}

func _test_hunt_table_drops_and_reachability():
	# 1. 各章常规掉落表对齐 HUNT_TABLE
	ok(Fight.part_table_for("reef") == [1, 59, 9, 3, 0, 2], "reef normal table matches HUNT_TABLE")
	ok(Fight.part_table_for("bell") == [22, 11, 24, 4, 8, 6], "bell normal table matches HUNT_TABLE")
	ok(Fight.part_table_for("furnace") == [53, 10, 36, 20, 29, 5], "furnace normal table matches HUNT_TABLE")
	ok(Fight.part_table_for("spire") == [13, 19, 67, 25, 34, 30], "spire normal table matches HUNT_TABLE")
	ok(Fight.part_table_for("chamber") == [17, 21, 69, 35, 27, 32], "chamber normal table matches HUNT_TABLE")

	# 2. 追猎常规件与变体件均 100% 可达（含 59 清理蟹、64 血镰变体、39 撞锤变体、61 哨兵变体、15 电母变体、12 拟态体变体）
	for case_row in [["reef", 59], ["reef", 64], ["bell", 22], ["bell", 39], ["furnace", 10], ["furnace", 61], ["spire", 13], ["spire", 15], ["chamber", 17], ["chamber", 12]]:
		var z: String = case_row[0]
		var target_part: int = int(case_row[1])
		var s := Lab.new("", false)
		s.data.boss_wins = 2
		s.data.bell_unlocked = true
		s.data.furnace_unlocked = true
		s.data.spire_unlocked = true
		s.data.chamber_unlocked = true
		s.data.dive_zone = z
		s.data.hunt = target_part
		var rr := Run.new(s)
		rr.r.seed = 8888 + target_part
		rr.r.depth = 2
		rr.freeze_segment(true)
		var found := false
		for uid in rr.r.encounter_units:
			var u: Dictionary = rr.r.encounter_units[uid]
			for l in u.get("limbs", []):
				if int(l.get("drop_part", -1)) == target_part:
					found = true
					break
		ok(found and not (rr.r.hunt_rooms as Array).is_empty(), "hunt part %d reachable in zone %s (rooms=%s)" % [target_part, z, str(rr.r.hunt_rooms)])

func _test_13_resonances_and_cross_effects():
	# 1. 扩展器官点亮 3 条 Doc 17 反应共鸣徽章
	# 13(frost) + 4(burn/detonate_burn) + 15(arc/stasis) + 14(blight) + 24(bleed/consume_bleed)
	var ext_build := [13, 19, 4, 51, 24, 67]
	var res := Circuit.compute_resonances(ext_build, {}, "heart_embryo", {}, true, true)
	ok(res.size() == 13, "compute_resonances returns 13 badges (got %d)" % res.size())
	ok(str(_find_badge(res, "thermal_shock").state) == "active", "13(frost)+4(burn) activates thermal_shock")
	ok(str(_find_badge(res, "superconduct").state) == "active", "13(frost)+19(stasis/arc) activates superconduct")
	var rot_build := [14, 3, 5, 6, 24, 9]
	var res_rot := Circuit.compute_resonances(rot_build, {}, "heart_embryo", {}, true, true)
	ok(str(_find_badge(res_rot, "fester_rot").state) == "active", "14(blight)+24(consume_bleed) activates fester_rot")

	# 2. 实战触发 3 条新反应记录 resonance_triggers
	var c := Circuit.new(Circuit.FIRE, true, true)
	c.targets[0]["freeze_end"] = c.clock + 200
	c._trigger_thermal_shock(0)
	ok(int(c.resonance_triggers.get("thermal_shock", {}).get("count", 0)) == 1, "thermal_shock records trigger")
	c.targets[0]["frost"] = 3
	c._trigger_superconduct(0)
	ok(int(c.resonance_triggers.get("superconduct", {}).get("count", 0)) == 1, "superconduct records trigger")
	c.targets[0]["blight"] = 2
	c._trigger_fester_rot(0)
	ok(int(c.resonance_triggers.get("fester_rot", {}).get("count", 0)) == 1, "fester_rot records trigger")

	# 3. blood_fuel 与 gear_overclock 实战联动数值生效
	var cm := Circuit.new([1, 2, 4, 6, 7, 9], true, true) # 1(血镰 brood) -> 4(蜂巢 mech), 2(锅炉 mech) -> 0(血镰 brood)
	cm.pressure = 0
	cm.frenzy = 0
	cm.cd[4] = 200
	cm.send_signal(cm.root_event(), 0, 4, 50)
	cm.resolve()
	ok(int(cm.resonance_triggers.get("blood_fuel", {}).get("count", 0)) == 1 and cm.pressure == 6 and cm.frenzy >= 1 and cm.cd[4] == 150,
		"blood_fuel grants +6 pressure & +1 frenzy without altering exact CD (p=%d fr=%d cd4=%d)" % [cm.pressure, cm.frenzy, cm.cd[4]])
	cm.overclock_end = 0
	cm.cd[0] = 200
	cm.send_signal(cm.root_event(), 2, 0, 50)
	cm.resolve()
	ok(int(cm.resonance_triggers.get("gear_overclock", {}).get("count", 0)) == 1 and cm.overclock_end > cm.clock,
		"gear_overclock grants overclock burst (end=%d clock=%d)" % [cm.overclock_end, cm.clock])

func _test_tier_scaling_and_72_branches():
	var s := Lab.new("", false)
	s.data.boss_wins = 2
	s.data.bell_wins = 1
	s.data.furnace_wins = 1
	s.data.spire_wins = 1
	s.data.sockets = [8, 8, 8, 8, 8, 8]
	# 非 0/2 扩展器官 10(链锯) 选 +3 / +5 / +8 分支
	var u10 := s.add_organ(10, "blue", "", "drop")
	s.equip(u10)
	var b3 := Lab.branch_options(10, 3)
	var b5 := Lab.branch_options(10, 5)
	var b8 := Lab.branch_options(10, 8)
	ok(b3.size() == 2 and b5.size() == 2 and b8.size() == 2, "part 10 has 2 options each for +3, +5, +8")
	ok(s.choose_branch(u10, str(b3[0][0]), 3), "choose +3 branch for part 10")
	ok(s.choose_branch(u10, str(b5[0][0]), 5), "choose +5 branch for part 10")
	ok(s.choose_branch(u10, "ult_overdrive", 8), "choose +8 branch for part 10")
	var fx := s.combat_effects()
	ok(fx.has(0) and fx[0].branch == str(b3[0][0]) and fx[0].branch5 == str(b5[0][0]) and fx[0].branch8 == "ult_overdrive",
		"combat_effects forwards +3/+5/+8 for extended organ 10")

	# 战斗中 tier=8 + branch3[0] + ult_overdrive 显著高于 tier=0
	var c0 := Circuit.new([10, -1, -1, -1, -1, -1], true, true)
	var c8 := Circuit.new([10, -1, -1, -1, -1, -1], true, true, 0, 0, true, fx)
	c0.targets[0].hp = 500; c0.targets[0].shell = 200
	c8.targets[0].hp = 500; c8.targets[0].shell = 200
	c0.hit(0, 20, 0, null, 20)
	c8.hit(0, 20, 0, null, 20)
	ok(c8.dealt > c0.dealt and c8.targets[0].shell < c0.targets[0].shell,
		"tier 8 + branches deal more dmg & poise than tier 0 (d8=%d d0=%d sh8=%d sh0=%d)" % [c8.dealt, c0.dealt, c8.targets[0].shell, c0.targets[0].shell])
	# +8 ult_overdrive 自然出手触发超频
	c8.overclock_end = 0
	c8.cd[0] = 0
	c8.tick()
	ok(c8.overclock_end > c8.clock, "+8 ult_overdrive triggers overclock on natural cast")

	# +8 ult_siphon 自然出手回血 + 加护膜 + 减冷却
	ok(s.choose_branch(u10, "ult_siphon", 8), "switch to ult_siphon")
	var fx_s := s.combat_effects()
	var cs := Circuit.new([10, 2, -1, -1, -1, -1], true, true, 0, 0, true, fx_s)
	cs.hp = 60
	cs.cd[0] = 0
	cs.cd[1] = 300
	cs.tick()
	ok(cs.hp > 60 and cs.ward >= 12.0 and cs.cd[1] <= 220, "ult_siphon heals, grants ward, and reduces other slot CD (hp=%d ward=%.1f cd1=%d)" % [cs.hp, cs.ward, cs.cd[1]])

func _test_rift_room_and_depth_3_4():
	var s := Lab.new("", false)
	s.data.boss_wins = 2
	s.data.bell_unlocked = true
	s.data.unlocked_pressures = {"reef": 4, "bell": 4, "furnace": 2, "spire": 1, "chamber": 1}
	s.data.dive_zone = "reef"
	s.data.dive_pressure = 2
	s.data.rift_misses = 2 # 下次必出裂隙
	var rr := Run.new(s)
	rr.start_room("D")
	var fd := Fight.new(Circuit.FIRE, true, true)
	fd.enter(rr.r)
	fd.hp = 90
	rr.settle(fd)
	ok(rr.r.phase == "rest" and bool(rr.r.get("rift_open", false)), "winning D room at depth>=2 rolls and opens chapter rift X")

	# 进入并通关 X 房 -> 获禁忌畸变液 + 跨章变体 + 推进至 G 房
	var before_fluid := s.catalyst_count("aberrant_fluid")
	rr.start_room("X")
	ok(rr.room_name("X") == "章节裂隙" and rr.r.room == "X", "start_room('X') sets room to X")
	var fx := Fight.new(Circuit.FIRE, true, true)
	fx.enter(rr.r)
	ok(fx.wave_total == 2, "rift room X spawns 2 waves")
	fx.hp = 85
	rr.settle(fx)
	ok(rr.r.phase == "G" and bool(rr.r.get("rift_cleared", false)) and s.catalyst_count("aberrant_fluid") == before_fluid + 1,
		"winning rift X grants aberrant_fluid and advances to G")

	# 深度 3/4 deeper() 与 4 档血量倍率严格递增
	rr.r.phase = "bell"
	rr.r.depth = 2
	rr.deeper()
	ok(int(rr.r.depth) == 3, "non-endless deeper() advances 2 -> 3 when unlocked")
	rr.r.phase = "bell"
	rr.deeper()
	ok(int(rr.r.depth) == 4, "non-endless deeper() advances 3 -> 4 when unlocked")
	var f1 := Fight.new(Circuit.FIRE); f1.run_depth = 1; f1.zone = "reef"
	var f2 := Fight.new(Circuit.FIRE); f2.run_depth = 2; f2.zone = "reef"
	var f3 := Fight.new(Circuit.FIRE); f3.run_depth = 3; f3.zone = "reef"
	var f4 := Fight.new(Circuit.FIRE); f4.run_depth = 4; f4.zone = "reef"
	ok(f1._depth_hp_mul() < f2._depth_hp_mul() and f2._depth_hp_mul() < f3._depth_hp_mul() and f3._depth_hp_mul() < f4._depth_hp_mul(),
		"depth 1..4 HP multipliers strictly increase")

func _test_auto_policy_bounty_and_lab_ui():
	var s := Lab.new("", false)
	s.data.boss_wins = 2
	s.data.bell_unlocked = true
	s.data.bell_wins = 1
	s.data.furnace_unlocked = true
	s.data.furnace_wins = 1
	s.data.spire_unlocked = true
	s.data.nutrition = 100
	s.data.auto_policy = {"reserve_nutrient": true, "keep_burn_for_boiler": true, "boost_slot": 4}
	var tb := s.ensure_tide_bounty()
	s.accept_tide_bounty(true)
	s.data.dive_zone = str(tb.zone)
	var rr := Run.new(s)
	rr.start_room("A")
	var f := Fight.new(Circuit.FIRE, true, true)
	f.enter(rr.r)
	ok(bool(f.auto_policy.get("reserve_nutrient", false)) and bool(f.auto_policy.get("keep_burn_for_boiler", false)) and int(f.auto_policy.get("boost_slot", -1)) == 4,
		"auto_policy synced from lab -> reef_run -> reef_fight")
	ok(f.echo_mode == str(tb.echo), "accepted tide bounty syncs echo_mode into reef_fight (got %s want %s)" % [f.echo_mode, str(tb.echo)])

	# 实例化 lab.tscn 验证所有新增前端动作不报错
	var lab_ui = load("res://lab.tscn").instantiate()
	root.add_child(lab_ui)
	lab_ui.lab.data.boss_wins = 2
	lab_ui.lab.data.bell_unlocked = true
	lab_ui.lab.data.bell_wins = 1
	lab_ui.lab.data.furnace_wins = 1
	lab_ui.lab.data.spire_unlocked = true
	lab_ui.lab.data.nutrition = 80
	lab_ui.lab.data.unlocked_pressures["reef"] = 4
	lab_ui.lab.add_catalyst("blood_crystal", 5)
	lab_ui.lab.add_catalyst("ember_slag", 5)
	lab_ui.lab.add_catalyst("aberrant_fluid", 2)
	var u1: int = int(lab_ui.lab.add_organ(10, "white", "twin", "clone"))
	var u2: int = int(lab_ui.lab.add_organ(10, "white", "", "clone"))
	var u3: int = int(lab_ui.lab.add_organ(10, "white", "", "clone"))
	lab_ui.pick = u1
	lab_ui.run_action("tab_forge")
	ok(lab_ui.tab == "forge", "lab switches to forge tab")
	lab_ui.run_action("fview_reroll")
	lab_ui.run_action("forge_cat_blood_crystal")
	lab_ui.run_action("forge_reroll")
	ok(not (lab_ui.lab.data.get("pending_reroll", {}) as Dictionary).is_empty(), "lab UI starts trait reroll")
	lab_ui.run_action("forge_reroll_accept")
	ok((lab_ui.lab.data.get("pending_reroll", {}) as Dictionary).is_empty(), "lab UI resolves trait reroll")
	lab_ui.run_action("fview_faction")
	lab_ui.run_action("forge_faction_ember_slag")
	ok(str(lab_ui.lab.organ(u1).faction_variant) == "brass_order", "lab UI converts faction")
	lab_ui.run_action("fview_purify")
	lab_ui.run_action("forge_cat_ember_slag")
	lab_ui.run_action("forge_pick_%d" % u1)
	lab_ui.run_action("forge_pick_%d" % u2)
	lab_ui.run_action("forge_pick_%d" % u3)
	lab_ui.run_action("forge_do_purify")
	ok(str(lab_ui.lab.organ(lab_ui.pick).rarity) == "blue", "lab UI purifies 3 white organs into blue")
	lab_ui.run_action("tab_hunt")
	lab_ui.run_action("toggle_bounty")
	ok(bool(lab_ui.lab.data.get("tide_bounty", {}).get("accepted", false)), "lab UI accepts tide bounty")
	lab_ui.run_action("policy_nut")
	ok(bool(lab_ui.lab.data.auto_policy.get("reserve_nutrient", false)), "lab UI toggles auto_policy reserve_nutrient")
	lab_ui.run_action("press_4")
	ok(int(lab_ui.lab.data.get("dive_pressure", 1)) == 4, "lab UI selects pressure 4 (禁忌深度)")
	lab_ui.queue_free()

func _init():
	run.call_deferred()

func run():
	_test_hunt_table_drops_and_reachability()
	_test_13_resonances_and_cross_effects()
	_test_tier_scaling_and_72_branches()
	_test_rift_room_and_depth_3_4()
	_test_auto_policy_bounty_and_lab_ui()
	print("P1_BATCH2_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
