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
			# 故意模拟已持有全部 18 张（卡池耗尽）
			var all_ids: Array = []
			for md in Fight.MUTATION_POOL:
				all_ids.append(str(md.id))
			r.r.mutations = all_ids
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

func _test_new_9_mutation_effects():
	ok(Fight.MUTATION_POOL.size() == 18, "MUTATION_POOL 应包含完整 18 张畸变卡 (got=%d)" % Fight.MUTATION_POOL.size())

	# 10. mut_stasis_snap + 13. mut_backrow_pierce + 共享延迟上限
	var rs := _new_run("reef", 6010, 2, 100)
	rs.start_room("A")
	var fs := Fight.new(Circuit.FIRE); fs.enter(rs.r)
	fs.apply_mutations(["mut_stasis_snap", "mut_backrow_pierce"])
	# 非蓄力不得预存延迟
	fs.targets[0].windup = 0
	ok(fs.apply_windup_delay(0, 60) == 0, "无蓄力时不得预存读条延迟")
	fs._start_windup(0, 200, "test_sk", "测试蓄力")
	var w0_start: int = int(fs.targets[0].windup)
	fs.targets[0].stasis = 5
	fs._on_stasis_spasm(0)
	ok(fs.clock < fs.overclock_end and is_equal_approx(fs.overclock_rate, 1.25), "神经折跃痉挛应授予 1.25× 超频")
	# 构造另一名后排敌人验证群延与共享上限
	if fs.targets.size() < 2:
		fs.targets.append(fs.make_target(2))
		fs.creatures.append(2)
	fs.targets[1].hp = 400; fs.targets[1].maximum = 400; fs.targets[1].row = 1; fs.targets[1].drag = 0
	fs.targets[0].hp = 400; fs.targets[0].maximum = 400; fs.targets[0].row = 0; fs.targets[0].shell = 50; fs.targets[0].max_shell = 50
	fs._start_windup(0, 200, "test_sk0", "测试0")
	fs._start_windup(1, 200, "test_sk1", "测试1")
	var w1_before: int = int(fs.targets[1].windup)
	fs._interrupt_enemy(0)
	ok(int(fs.targets[1].windup) == w1_before + 60, "神经折跃打断红条应延后其他敌人读条 0.6s")
	# 跨排穿刺：同源 ctx 多段命中后排仅延后 1 次 (+30)
	var root_ctx: Dictionary = fs.root_event()
	var w1_after_snap: int = int(fs.targets[1].windup)
	fs.hit(1, 10, 1, root_ctx, 0)
	fs.hit(1, 10, 1, root_ctx, 0)
	ok(int(fs.targets[1].windup) == w1_after_snap + 30, "跨排穿刺同一自然出手多段命中仅延后 0.3s")
	# 普通怪共享延迟上限 120 ticks (已用 60 + 30 = 90，再延 60 应被封顶为 +30)
	var added_cap: int = fs.apply_windup_delay(1, 60)
	ok(added_cap == 30 and int(fs.targets[1].windup_delay_used) == 120, "普通怪共享延迟预算应封顶 1.2s (added=%d used=%d)" % [added_cap, int(fs.targets[1].windup_delay_used)])
	# 首领共享延迟上限 60 ticks
	var rb := _new_run("reef", 6011, 2, 100); rb.start_room("H")
	var fb := Fight.new(Circuit.FIRE); fb.enter(rb.r)
	fb._start_windup(0, 250, "warden_drill", "巨钻")
	ok(fb.apply_windup_delay(0, 90) == 60 and int(fb.targets[0].windup_delay_used) == 60, "首领共享延迟预算应封顶 0.6s")
	# 跨排穿刺减伤 30% -> 15%
	var r_base := _new_run("reef", 6012, 2, 100); r_base.start_room("B")
	var f_base := Fight.new(Circuit.FIRE); f_base.enter(r_base.r)
	f_base.targets[0].hp = 500; f_base.targets[0].maximum = 500; f_base.targets[0].row = 0; f_base.targets[0].shell = 80
	f_base.creatures[0] = 1
	if f_base.targets.size() < 2: f_base.targets.append(f_base.make_target(2)); f_base.creatures.append(2)
	f_base.targets[1].hp = 500; f_base.targets[1].maximum = 500; f_base.targets[1].row = 1; f_base.targets[1].drag = 0; f_base.targets[1].shell_dr = 0.0
	var f_bp := Fight.new(Circuit.FIRE); f_bp.enter(r_base.r)
	f_bp.apply_mutations(["mut_backrow_pierce"])
	f_bp.targets[0].hp = 500; f_bp.targets[0].maximum = 500; f_bp.targets[0].row = 0; f_bp.targets[0].shell = 80
	f_bp.creatures[0] = 1
	if f_bp.targets.size() < 2: f_bp.targets.append(f_bp.make_target(2)); f_bp.creatures.append(2)
	f_bp.targets[1].hp = 500; f_bp.targets[1].maximum = 500; f_bp.targets[1].row = 1; f_bp.targets[1].drag = 0; f_bp.targets[1].shell_dr = 0.0
	f_base.hit(1, 100, 1, null, 0)
	f_bp.hit(1, 100, 1, null, 0)
	var dmg_base: int = 500 - f_base.targets[1].hp
	var dmg_bp: int = 500 - f_bp.targets[1].hp
	ok(dmg_bp > dmg_base and dmg_bp == 85 and dmg_base == 70, "跨排穿刺应将前排掩护减伤 30%% 减半至 15%% (base=%d bp=%d)" % [dmg_base, dmg_bp])

	# 11. mut_ward_echo (生成护膜与消费圣膏 + 2.0s CD + 零递归)
	var cw := Circuit.new(Circuit.FIRE, true, true, 0, 0, true)
	cw.ichor_enabled = true
	cw.relic_tiers["relic_ichor_leech"] = 3
	cw.apply_mutations(["mut_ward_echo"])
	cw.targets[0].hp = 300; cw.targets[0].maximum = 300; cw.targets[0].shell = 60
	cw.add_ward(20.0, "test", 300, 0.0, false)
	var d_after_1: int = 300 - cw.targets[0].hp
	ok(d_after_1 == 18 and cw.targets[0].shell == 40, "铸膜余震生成护膜应震荡前排 18 伤 / 20 破韧 (dmg=%d shell=%d)" % [d_after_1, cw.targets[0].shell])
	# 2.0s 内再次产膜/圣膏审判不得再次触发
	cw.add_ward(20.0, "test2", 300, 0.0, false)
	ok(300 - cw.targets[0].hp == 18, "铸膜余震 2.0s 内不得重复触发")
	cw.clock = 210
	cw.ichor = float(cw.max_hp) * 0.6 - 1.0
	var hp_pre_ichor: int = cw.targets[0].hp
	cw.add_ichor(10.0)
	ok(hp_pre_ichor - cw.targets[0].hp >= 18 + 1, "铸膜余震消费圣膏审判应再次触发震荡")

	# 12. mut_sync_surge
	var cs := Circuit.new(Circuit.FIRE, true, true, 0, 0, true)
	cs.apply_mutations(["mut_sync_surge"])
	cs.targets[0].hp = 300; cs.targets[0].maximum = 300; cs.targets[0].shell = 100
	cs.grant_overclock(1.25, 250)
	cs.pressure = 10; cs.until = 0
	cs.cd = [0, 999, 999, 999, 999, 999]
	cs.due = [0, -1, -1, -1, -1, -1]
	cs.last = [-100, -100, -100, -100, -100, -100]
	var cs_base := Circuit.new(Circuit.FIRE, true, true, 0, 0, true)
	cs_base.targets[0].hp = 300; cs_base.targets[0].maximum = 300; cs_base.targets[0].shell = 100
	cs_base.grant_overclock(1.25, 250)
	cs_base.pressure = 10; cs_base.until = 0
	cs_base.cd = [0, 999, 999, 999, 999, 999]
	cs_base.due = [0, -1, -1, -1, -1, -1]
	cs_base.last = [-100, -100, -100, -100, -100, -100]
	cs.tick(); cs_base.tick()
	ok(cs.pressure >= cs_base.pressure + 6, "同步谐振超频自然出手应额外 +6 压力 (cs=%d base=%d)" % [cs.pressure, cs_base.pressure])
	cs.targets[0].hp = 300; cs_base.targets[0].hp = 300
	cs.targets[0].shell = 100; cs_base.targets[0].shell = 100
	cs.hit(0, 40, 0, null, 20); cs_base.hit(0, 40, 0, null, 20)
	ok((300 - cs.targets[0].hp) == 50 and (100 - cs.targets[0].shell) == 25, "同步谐振超频态应伤害与破韧 +25%%")

	# 14. mut_field_suture (+ 与 mut_pact_bloodclock / mut_pact_glass 联动，且不进圣膏)
	var cf := Circuit.new(Circuit.FIRE, true, true, 0, 0, true)
	cf.ichor_enabled = true
	cf.apply_mutations(["mut_field_suture", "mut_pact_bloodclock"])
	cf.hp = 99
	var sr: Dictionary = cf.apply_field_suture()
	ok(cf.hp == 100 and is_equal_approx(float(sr.overflow_ward), 5.0) and cf.ichor == 0.0, "战地缝合应按修正后实际溢出转护膜且不计入圣膏 (hp=%d ov=%s ichor=%s)" % [cf.hp, str(sr.overflow_ward), str(cf.ichor)])
	var rfs := _new_run("reef", 6014, 2, 100); rfs.start_room("A")
	var ffs := Fight.new(Circuit.FIRE); ffs.enter(rfs.r)
	ffs.apply_mutations(["mut_field_suture"])
	ffs.hp = 100; ffs.targets[0].hp = 0
	rfs.settle(ffs)
	ok(is_equal_approx(float(rfs.r.ward), 8.0), "战地缝合满血过房应结转 8 点护膜 (ward=%s)" % str(rfs.r.ward))
	var rfg := _new_run("reef", 6015, 2, 100); rfg.start_room("A")
	var ffg := Fight.new(Circuit.FIRE); ffg.enter(rfg.r)
	ffg.apply_mutations(["mut_field_suture", "mut_pact_glass"])
	ffg.hp = 100; ffg.targets[0].hp = 0
	rfg.settle(ffg)
	ok(float(rfg.r.ward) == 0.0, "脆骨重锤应禁用战地缝合跨房护膜结转")

	# 15. mut_poise_execute (增伤计入上限 + 过房保留 50% 剩余护膜)
	var cp := Circuit.new(Circuit.FIRE, true, true, 0, 0, true)
	cp.apply_mutations(["mut_poise_execute"])
	cp.targets[0].hp = 300; cp.targets[0].shell = 0
	cp.hit(0, 100, 0)
	ok(300 - cp.targets[0].hp == 125, "破口处刑对破甲目标直伤应 +25%%")
	cp.targets[0].hp = 300; cp.targets[0].marked = 500; cp.targets[0].weak = 500; cp.targets[0].fragile = 4
	cp.hit(0, 100, 0)
	ok(300 - cp.targets[0].hp == 180, "破口处刑易伤不得突破 +80%% 硬帽")
	var rp := _new_run("reef", 6016, 2, 100); rp.start_room("A")
	var fp := Fight.new(Circuit.FIRE); fp.enter(rp.r)
	fp.apply_mutations(["mut_poise_execute"])
	fp.add_ward(40.0, "test", 0, 0.0, false)
	fp.hp = 100; fp.targets[0].hp = 0
	rp.settle(fp)
	ok(is_equal_approx(float(rp.r.ward), 22.0) or float(rp.r.ward) >= 20.0, "破口处刑过房应保留 50%% 剩余护膜 (ward=%s)" % str(rp.r.ward))

	# 16. mut_pact_bloodclock (领卡一次性扣血 + 重载不重扣 + 流速 +15% + 回复 -25%)
	var rbc := _new_run("reef", 6017, 2, 80)
	rbc.r.pending_mutation_offer = ["mut_pact_bloodclock"]
	rbc.r.mutation_node = "nbc"
	rbc.r.resume_phase = "H"
	ok(rbc.claim_mutation("mut_pact_bloodclock"), "应成功领取血泵换时契约")
	ok(int(rbc.r.hp) == 68, "血泵换时契约领卡应立即扣除 15%% 当前生命 (hp=%d)" % int(rbc.r.hp))
	var fbc := Fight.new(Circuit.FIRE); fbc.enter(rbc.r)
	ok(int(fbc.hp) == 68 and is_equal_approx(fbc.current_haste(), 1.15), "进入战斗不应再次扣血且流速应为 1.15×")
	fbc.grant_overclock(1.45, 300)
	ok(is_equal_approx(fbc.current_haste(), 1.50), "血泵流速应受 1.50× 硬帽限制")
	fbc.heart = "heart_abyss"
	var h_gain: float = fbc.heal_player(40.0)
	ok(is_equal_approx(h_gain, 30.0), "血泵换时契约回复效率应 -25%% (gained=%s)" % str(h_gain))

	# 17. mut_pact_incubate (胚胎进度 ×1.5 + 2 波脐带塑形 + 敌伤 +18%)
	var ri := _new_run("reef", 6018, 2, 100)
	ri.lab.data.nutrition = 100
	ri.lab.data.culture_tutorial_used = true
	var proj: Dictionary = ri.lab.start_culture("drill_stomach", null, "break")
	ok(not proj.is_empty(), "应成功开启培养项目")
	ri.r.mutations = ["mut_pact_incubate"]
	ri.start_room("A")
	var fi := Fight.new(Circuit.FIRE); fi.enter(ri.r)
	fi.umb_tags["break"] = true
	fi.hp = 100; fi.targets[0].hp = 0
	ri.settle(fi)
	ok(int(proj.progress) == 20, "高压催育常规胜利应 10×1.5+5=20 进度 (got=%d)" % int(proj.progress))
	ri.start_room("B")
	var fi2 := Fight.new(Circuit.FIRE); fi2.enter(ri.r)
	fi2.umb_tags["break"] = true
	fi2.hp = 100; fi2.targets[0].hp = 0
	ri.settle(fi2)
	ok(str(proj.appearance.get("umbilical", "")) == "break", "高压催育应只需 2 波达成脐带塑形")
	var r_inc_b := _new_run("reef", 6019, 2, 100); r_inc_b.start_room("A")
	var f_inc_b := Fight.new(Circuit.FIRE); f_inc_b.enter(r_inc_b.r)
	var f_inc := Fight.new(Circuit.FIRE); f_inc.enter(r_inc_b.r); f_inc.apply_mutations(["mut_pact_incubate"])
	f_inc_b.hp = 100; f_inc.hp = 100
	f_inc_b._deliver_enemy_attack(40.0); f_inc._deliver_enemy_attack(40.0)
	var dmg_i0: int = 100 - f_inc_b.hp
	var dmg_i1: int = 100 - f_inc.hp
	ok(dmg_i1 > dmg_i0 and dmg_i0 == 40 and dmg_i1 >= 47 and dmg_i1 <= 48, "高压催育敌方攻击伤害应 +18%% (base=%d inc=%d)" % [dmg_i0, dmg_i1])

	# 18. mut_pact_reclaim (双发借招不递归 + 禁用蜕壳覆盖应急蜕皮 + 读条 +15%)
	var rr := _new_run("reef", 6020, 2, 100); rr.start_room("A")
	var fr := Fight.new(Circuit.FIRE); fr.enter(rr.r)
	fr.apply_mutations(["mut_pact_reclaim", "mut_molt_reflex"])
	ok(fr.molt_stacks == 0 and not fr.molted, "疯癫夺肢应禁止应急蜕皮获得蜕壳")
	ok(not fr.add_molt(1) and fr.molt_stacks == 0, "疯癫夺肢应拦截所有蜕壳来源")
	fr.assisted = false
	fr.targets[0].shell = 10
	fr.targets[0].hp = 300; fr.targets[0].maximum = 300
	fr.creatures[0] = 3 # 非自动 borrow，便于检查 grafts 数量
	fr.targets[0]["species"] = 3
	fr.hit(0, 10, 0, null, 20)
	ok(fr.grafts.size() == 2 and bool(fr.grafts[1][2]), "疯癫夺肢破拆应生成双发借招(含余震标记)")
	fr.borrow()
	ok(fr.grafts.size() == 1, "第一次借招应保留余震借招")
	fr.borrow()
	ok(fr.grafts.is_empty(), "第二次余震借招不得递归产生新借招")
	# 敌方读条 +15%
	fr._start_windup(0, 1000, "test_rc", "测试读条")
	var fr_n := Fight.new(Circuit.FIRE); fr_n.enter(rr.r)
	fr_n._start_windup(0, 1000, "test_rc", "测试读条")
	for step_i in 100:
		fr.targets[0].stasis = 0; fr_n.targets[0].stasis = 0
		fr.enemy_step(); fr_n.enemy_step()
	ok(int(fr.targets[0].windup) < int(fr_n.targets[0].windup), "疯癫夺肢应令敌方读条速度 +15%% (reclaim=%d normal=%d)" % [int(fr.targets[0].windup), int(fr_n.targets[0].windup)])

	# body_mutation_tags() 新标签检测
	var rt := _new_run("reef", 6021, 2, 100)
	rt.lab.data.heart = "heart_abyss"
	var tg1: Dictionary = rt.body_mutation_tags()
	ok(bool(tg1.get("stasis", false)), "深海慢搏心应识别 stasis 标签")
	rt.lab.data.heart = "heart_ichor"
	var tg2: Dictionary = rt.body_mutation_tags()
	ok(bool(tg2.get("ward", false)), "圣膏心应识别 ward 标签")
	rt.lab.data.heart = "heart_mimic"
	var tg3: Dictionary = rt.body_mutation_tags()
	ok(bool(tg3.get("sync", false)), "幼神拟态心应识别 sync 标签")

func _init():
	_test_1000_seeds_offer_rules()
	_test_reload_cap_inheritance_and_clear()
	_test_all_9_mutation_effects()
	_test_new_9_mutation_effects()
	print("DOC10_P1_MUTATION_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
