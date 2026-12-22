extends SceneTree
# 10 号方案 P1 局内畸变验收测试：
# - 1,000 种子覆盖无适配催化、低血、卡池耗尽、满额替换、强退重载不重抽不重复领奖
# - 主线 4 条 / 无尽 6 条上限、跨段继承、返航与战败清零
# - 首测 9 张卡战斗实效验证

const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")

var checks := 0
var fails := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)

func _new_run(z: String, sd: int, boss_wins: int = 2, hp_val: int = 100) -> Run:
	var s := Lab.new("", false)
	s.data.boss_wins = boss_wins
	s.data.bell_unlocked = true
	s.data.furnace_unlocked = true
	s.data.spire_unlocked = true
	s.data.chamber_unlocked = true
	s.data.endless_unlocked = true
	s.data.dive_zone = z
	var r := Run.new(s)
	r.r.seed = sd
	r.r.hp = hp_val
	return r

func _test_1000_seeds_offer_rules():
	var zones := ["reef", "bell", "furnace", "spire", "chamber", "endless"]
	var bad := 0
	var low_hp_molt := 0
	var low_hp_total := 0
	for k in 1000:
		var z: String = zones[k % zones.size()]
		var hp_val := 35 if (k % 5 == 0) else 85
		var r := _new_run(z, 30000 + k * 13, 2, hp_val)
		if k % 7 == 0:
			# 故意模拟已持有全部 9 张（卡池耗尽）
			r.r.mutations = ["mut_ember_spill","mut_blood_siphon","mut_spore_bloom","mut_graft_surge","mut_shell_shatter","mut_molt_reflex","mut_pact_overload","mut_pact_greed","mut_pact_glass"]
		elif k % 6 == 0:
			# 模拟无适配催化（仅给通用空槽）
			r.lab.data.organs.clear()
			for s in 6:
				r.lab.data.presets[0].slots[str(s)] = ""
		var nid := "node_%d" % k
		if not r.offer_mutations(nid, "H", ""):
			bad += 1
			continue
		var offer: Array = r.r.pending_mutation_offer
		var seen := {}
		for mid in offer:
			if seen.has(mid) or mid in r.r.mutations:
				bad += 1
			seen[mid] = true
		if k % 7 == 0 and not offer.is_empty():
			bad += 1
		if k % 5 == 0 and k % 7 != 0:
			low_hp_total += 1
			if "mut_molt_reflex" in offer:
				low_hp_molt += 1
		# 风险卡只应出现在最后（右）位
		for oi in offer.size():
			var d := Fight.mutation_def(str(offer[oi]))
			if str(d.slot_type) == "pact" and oi != offer.size() - 1:
				bad += 1
	ok(bad == 0, "1,000 种子 2+1 发牌不得出现重复/已持有/契约错位/耗尽异常 (bad=%d)" % bad)
	ok(low_hp_total > 0 and low_hp_molt > low_hp_total * 0.45, "低血时应急蜕皮出现权重应显著提高 (%d/%d)" % [low_hp_molt, low_hp_total])

func _test_reload_cap_inheritance_and_clear():
	var r := _new_run("reef", 55555, 2, 70)
	ok(r.mutation_cap() == 4, "主线畸变上限应为 4")
	ok(r.offer_mutations("n1", "H", ""), "应成功进入 mutate")
	var snap_offer: Array = r.r.pending_mutation_offer.duplicate()
	# 强退重载不得重抽
	var saved := JSON.stringify(r.r)
	var r2 := _new_run("reef", 99999, 2, 70)
	r2.r = JSON.parse_string(saved)
	ok(r2.offer_mutations("n1", "H", ""), "重载应保留原待选节点")
	ok(JSON.stringify(r2.r.pending_mutation_offer) == JSON.stringify(snap_offer), "重载不得重抽候选")
	var chosen := str(snap_offer[0])
	ok(r2.claim_mutation(chosen), "应成功领取候选畸变")
	ok(not r2.claim_mutation(chosen), "同一节点不得重复领取")
	ok(not r2.offer_mutations("n1", "H", ""), "已领取节点不得再次发牌")
	# 满额替换
	r2.r.mutations = ["mut_ember_spill", "mut_blood_siphon", "mut_spore_bloom", "mut_shell_shatter"]
	ok(r2.offer_mutations("n2", "H", ""), "满额仍可发牌")
	var rep_id := str(r2.r.pending_mutation_offer[0])
	ok(not r2.claim_mutation(rep_id, -1), "满额未指定 replace_idx 应拒绝")
	ok(r2.claim_mutation(rep_id, 1) and str(r2.r.mutations[1]) == rep_id, "满额应替换指定槽位")
	# 跨段继承
	r2.r.phase = "bell"
	r2.r.depth = 1
	var kept_n: int = r2.r.mutations.size()
	r2.deeper()
	ok(r2.r.mutations.size() == kept_n, "潜钟续潜应保留全部畸变")
	# 战败清零
	var fl := Fight.new(Circuit.FIRE); fl.enter(r2.r); fl.hp = 0
	r2.settle(fl)
	ok((r2.r.mutations as Array).is_empty(), "战败应清空临时畸变")
	# 保底回复
	var rf := _new_run("reef", 55556, 2, 50)
	rf.offer_mutations("nf", "H", "")
	ok(rf.claim_mutation_fallback() and int(rf.r.hp) == 68 and float(rf.r.ward) == 20.0, "保底回复应 +18 HP / +20 护膜")
	# 无尽上限 6
	var re := _new_run("endless", 55557, 2, 100)
	ok(re.mutation_cap() == 6, "无尽畸变上限应为 6")

func _test_all_9_mutation_effects():
	# 1. mut_ember_spill
	var c1 := Circuit.new(Circuit.FIRE, true, true, 0, 0, true)
	c1.apply_mutations(["mut_ember_spill"])
	c1.ids[1] = 3 # 非火副臂
	c1.cd = [0, 300, 0, 0, 0, 0]
	c1.targets[0].burn = 3
	c1.boiler(c1.root_event())
	ok(c1.cd[1] <= 180, "过热外泄应给非火未就绪器官 -1.2s CD (cd[1]=%d)" % c1.cd[1])

	# 2. mut_blood_siphon
	var c2 := Circuit.new(Circuit.BROOD, true, true, 0, 0, true)
	c2.apply_mutations(["mut_blood_siphon"])
	c2.targets[0].blood = 5
	c2.slice_target(0, c2.root_event())
	ok(c2.ward >= 14.0 and c2.mut_next_main_fragile, "血月反刍应获 14 护膜并预备下次主臂脆化")

	# 3. mut_spore_bloom
	var c3 := Circuit.new(Circuit.BROOD, true, true, 0, 0, true)
	c3.apply_mutations(["mut_spore_bloom"])
	c3.hp = 60
	c3.targets[0].blight = 3
	c3.targets[0].blight_end = 9999
	c3.targets[0].hp = 5
	c3.hit(0, 20, 0)
	ok(c3.eggs >= 1 and c3.hp > 60, "腐毯蔓生带孢蚀阵亡应 +1 养料并回 4% 血")

	# 4. mut_graft_surge
	var r4 := _new_run("reef", 6001, 2, 100)
	r4.start_room("A")
	var f4 := Fight.new(Circuit.FIRE); f4.enter(r4.r)
	f4.apply_mutations(["mut_graft_surge"])
	f4.cd[0] = 250
	f4.grafts.append([1, f4.clock + 200])
	f4.borrow()
	ok(f4.ward >= 18.0 and f4.cd[0] <= 150, "神经过载接驳借招应 +18 护膜并主臂 -1.0s CD")

	# 5. mut_shell_shatter
	var c5 := Circuit.new(Circuit.FIRE, true, true, 0, 0, true)
	c5.apply_mutations(["mut_shell_shatter"])
	c5.cd[1] = 300
	c5.targets[0].shell = 10
	c5.hit(0, 10, 0, null, 20)
	ok(c5.cd[1] == 0, "裂甲穿透首次破甲应令副臂立刻就绪")

	# 6. mut_molt_reflex
	var c6 := Circuit.new(Circuit.FIRE, true, true, 0, 0, true)
	c6.apply_mutations(["mut_molt_reflex"])
	ok(c6.molt_stacks == 1 and c6.molted, "应急蜕皮波初应获 1 层蜕壳")
	c6.molt_stacks = 0
	c6.hp = 30
	c6._check_low_hp_triggers()
	ok(c6.molt_stacks == 1 and c6.ward >= 12.0, "应急蜕皮首次跌破 35% 血应补蜕壳与 12 护膜")

	# 7. mut_pact_overload
	var c7 := Circuit.new(Circuit.FIRE, true, true, 0, 0, true)
	c7.apply_mutations(["mut_pact_overload"])
	c7.pressure = 82
	c7.until = 0
	c7.discharge()
	ok(c7.until > c7.clock and c7.pressure == 0, "三箍失控契约应在 80 压力触发三箍暴走")

	# 8. mut_pact_greed
	var r8 := _new_run("reef", 6002, 2, 100)
	var base_rate := r8._complete_rate(0, false, false)
	r8.r.mutations = ["mut_pact_greed"]
	ok(r8._complete_rate(0, false, false) == roundi(float(base_rate) * 1.25), "贪婪解剖应将完整件率 ×1.25")
	r8.start_room("H")
	var f8_base := Fight.new(Circuit.FIRE); var r8b := _new_run("reef", 6002, 2, 100); r8b.start_room("H"); f8_base.enter(r8b.r)
	var f8 := Fight.new(Circuit.FIRE); f8.enter(r8.r)
	ok(f8.targets[0].max_shell > f8_base.targets[0].max_shell, "贪婪解剖应令首领甲壳韧性 +20%")

	# 9. mut_pact_glass
	var r9 := _new_run("reef", 6003, 2, 100)
	r9.start_room("A")
	r9.r.ward = 30.0
	r9.r.mutations = ["mut_pact_glass"]
	var f9 := Fight.new(Circuit.FIRE); f9.enter(r9.r)
	ok(is_equal_approx(f9.ward_cap_ratio, 0.80) and f9.ward == 0.0, "脆骨重锤应压低护膜上限至 80% 并禁用开场结转护膜")

func _init():
	_test_1000_seeds_offer_rules()
	_test_reload_cap_inheritance_and_clear()
	_test_all_9_mutation_effects()
	print("DOC10_P1_MUTATION_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
