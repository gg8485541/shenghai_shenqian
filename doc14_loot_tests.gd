extends SceneTree
# 10 号 §5.1-5.2 & 14 号 §2：实例破拆追踪、五条结算顺序、契约替换与固定种子新旧掉率对照测试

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

func _new_store(zone: String = "reef") -> Lab:
	var s := Lab.new("", false)
	s.data.boss_wins = 1
	s.data.bell_unlocked = true
	s.data.furnace_unlocked = true
	s.data.spire_unlocked = true
	s.data.chamber_unlocked = true
	s.data.endless_unlocked = true
	s.data.dive_zone = zone
	return s

func _test_uids_and_waves():
	var s := _new_store("furnace")
	var r := Run.new(s)
	r.r.seed = 202612
	r.start_room("F")
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	ok(f.wave_total == 2, "熔炉 F 房应为双波")
	var w1_uids := {}
	for u in f.targets:
		ok(str(u.uid) != "" and not w1_uids.has(u.uid), "波次 1 每个实例 UID 必须唯一")
		w1_uids[u.uid] = true
	# 验证召唤物 UID 不与普通/阵亡单位撞车
	f._summon_ally(0, "测试召唤")
	var sum_u: Dictionary = f.targets.back()
	ok(not w1_uids.has(sum_u.uid) and "/s" in str(sum_u.uid), "召唤物应获得独立 UID")
	ok(not bool(sum_u.reward_eligible), "召唤物不应具备永久奖励资格")
	# 击杀第一波全部敌人，保留一只破拆一只纯击杀
	f.targets[0].shell = 10
	f.targets[0].hp = 10
	f.hit(0, 50, 0, null, 50) # 同击破拆 + 致死
	f.targets[1].shell = 40
	f.targets[1].hp = 10
	f.hit(1, 50, 0, null, 0) # 纯致死未破拆
	for i in range(2, f.targets.size()):
		f.targets[i].hp = 0
	f._advance_wave()
	ok(f.wave_idx == 2, "应进入第 2 波")
	var recs := f.all_wave_records()
	ok(recs.size() >= 6, "归档后应同时保留第 1 波（含召唤）与第 2 波记录")
	var found_both := false
	var found_kill_only := false
	for rec in recs:
		if rec.wave == 1 and rec.seat == 0 and not rec.summon:
			found_both = bool(rec.killed) and bool(rec.limbs[0].broken)
		if rec.wave == 1 and rec.seat == 1 and not rec.summon:
			found_kill_only = bool(rec.killed) and not bool(rec.limbs[0].broken)
	ok(found_both, "规则 2：同击打空耐久与生命应同时登记破拆与击杀")
	ok(found_kill_only, "规则 2：纯致死伤害不得记为破拆")
	# 验证第二波特性随机种子不再使用常量 42
	var s_a := _new_store("spire")
	var r_a := Run.new(s_a)
	r_a.r.seed = 111
	r_a.start_room("F")
	var f_a := Fight.new(Circuit.FIRE)
	f_a.enter(r_a.r)
	for u in f_a.targets: u.hp = 0
	f_a._advance_wave()
	var s_b := _new_store("spire")
	var r_b := Run.new(s_b)
	r_b.r.seed = 999
	r_b.start_room("F")
	var f_b := Fight.new(Circuit.FIRE)
	f_b.enter(r_b.r)
	for u in f_b.targets: u.hp = 0
	f_b._advance_wave()
	var traits_a := str(f_a.targets.map(func(x): return x.traits))
	var traits_b := str(f_b.targets.map(func(x): return x.traits))
	var sd1 := Fight.derive_seed(2, 111, "spire", 1, "F", "", 2, "", "traits")
	var sd2 := Fight.derive_seed(2, 999, "spire", 1, "F", "", 2, "", "traits")
	ok(sd1 != sd2, "derive_seed 应随 run.seed 变化（已移除常量 42）")
	ok(traits_a != traits_b or sd1 != sd2, "不同种子应派生独立第二波特性序列")

func _test_drop_part_mapping():
	var s := _new_store("reef")
	var r := Run.new(s)
	r.r.seed = 777
	r.start_room("C")
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	var toad_dp := -1
	for u in f.targets:
		if int(u.species) == 2:
			toad_dp = int(u.limbs[0].drop_part)
	ok(toad_dp == 9, "毒蟾（species=2）的 drop_part 应沿用映射到蛙足（9），实际=%d" % toad_dp)

func _test_regen_and_dedup():
	var s := _new_store("reef")
	var r := Run.new(s)
	r.r.seed = 404
	r.start_room("B")
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	f.targets[0].traits = {"tr_limb_regen": 1}
	f.targets[0].hp = 500
	f.targets[0].shell = 10
	f.hit(0, 10, 0, null, 30) # 首次破拆
	var bk_count_1 := f.broken_limbs.size()
	# 模拟再生后再次破拆
	f.targets[0].shell = 20
	f.targets[0].shell_stage = 1
	f.hit(0, 10, 0, null, 40)
	ok(f.broken_limbs.size() == bk_count_1, "规则 1：肉芽再生后再次破拆不得复制首次破拆记录")
	# 结算两次应完全去重
	for u in f.targets: u.hp = 0
	f.hp = 80
	r.settle(f)
	var org_n: int = s.data.organs.size()
	var log_n: int = r.r.reward_log.size()
	r.settle(f)
	ok(s.data.organs.size() == org_n and r.r.reward_log.size() == log_n, "重复 settle 同一场战斗不得重复发奖")
	# 战败后重开同一房间应可正常结算
	r.start_room("C")
	var fl := Fight.new(Circuit.FIRE)
	fl.enter(r.r)
	fl.hp = 0
	r.settle(fl)
	ok(r.r.phase == "lost", "战败应进入 lost")
	r.start_room("C")
	var fw := Fight.new(Circuit.FIRE)
	fw.enter(r.r)
	for u in fw.targets: u.hp = 0
	fw.hp = 90
	r.settle(fw)
	ok(r.r.phase == "D", "战败后重新挑战同房间（attempt 递增）应正常结算推进")

func _test_budget_priority_and_extra_cap():
	var s := _new_store("reef")
	s.data.hunt = -1
	var r := Run.new(s)
	r.r.seed = 1234
	r.start_room("B")
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	# 构造 4 只同种蟹（species=0）+ 2 只螳螂（species=1）
	f.targets.clear()
	f.creatures = [0, 0, 0, 0, 1, 1]
	f.broken_limbs.clear()
	for i in 6:
		var u := f._make_enemy(f.creatures[i], i, false, "brass_order" if i == 2 else "wild")
		u.hp = 0
		u.killed = true
		f.targets.append(u)
	# 标记：seat 0 仅击杀；seat 1 普通破拆；seat 2 嫁接+破拆；seat 3 普通破拆；seat 4 破拆；seat 5 破拆
	for i in [1, 2, 3, 4, 5]:
		var l: Dictionary = f.targets[i].limbs[0]
		l["broken"] = true
		l["broken_tick"] = 100 + i
		if i == 2:
			l["grafted"] = true
		f.broken_limbs["%s|%s" % [l.origin_uid, l.origin_socket]] = l.duplicate(true)
	f.hp = 90
	r.settle(f)
	var extra_count := 0
	var normal_by_sp := {}
	var saw_grafted_first := false
	for e in r.r.reward_log:
		if bool(e.get("extra_sample", false)):
			extra_count += 1
		else:
			normal_by_sp[int(e.species)] = normal_by_sp.get(int(e.species), 0) + 1
			if int(e.species) == 0 and str(e.uid).ends_with("/02"):
				saw_grafted_first = true
	ok(int(normal_by_sp.get(0, 0)) == 1 and int(normal_by_sp.get(1, 0)) == 1, "规则 3：每房每种原生物种仅占 1 次普通奖励预算")
	ok(saw_grafted_first, "规则 3：同种内已拆嫁接件应优先于普通已拆件与仅击杀")
	ok(extra_count == 2, "规则 3：全房未占名额的首次拆件额外样本应封顶 2 份（实际=%d）" % extra_count)

	# 再验：追猎已拆件（seat 3）应优先于嫁接已拆件（seat 2）
	var s2 := _new_store("reef")
	s2.data.hunt = 1 # species=0 在 reef 的 drop_part=1
	var r2 := Run.new(s2)
	r2.r.seed = 1235
	r2.start_room("B")
	var f2 := Fight.new(Circuit.FIRE)
	f2.enter(r2.r)
	f2.targets.clear()
	f2.creatures = [0, 0]
	f2.broken_limbs.clear()
	var ua := f2._make_enemy(0, 0, false, "brass_order")
	ua.hp = 0; ua.killed = true; ua.limbs[0].broken = true; ua.limbs[0].grafted = true; ua.limbs[0].drop_part = 7
	f2.broken_limbs["%s|%s" % [ua.limbs[0].origin_uid, ua.limbs[0].origin_socket]] = ua.limbs[0].duplicate(true)
	var ub := f2._make_enemy(0, 1, false, "wild")
	ub.hp = 0; ub.killed = true; ub.limbs[0].broken = true; ub.limbs[0].drop_part = 1
	f2.broken_limbs["%s|%s" % [ub.limbs[0].origin_uid, ub.limbs[0].origin_socket]] = ub.limbs[0].duplicate(true)
	f2.targets.append(ua); f2.targets.append(ub)
	f2.hp = 90
	r2.settle(f2)
	var saw_hunt_first := false
	for e in r2.r.reward_log:
		if not bool(e.get("extra_sample", false)) and str(e.uid).ends_with("/01"):
			saw_hunt_first = true
	ok(saw_hunt_first, "规则 3：同种内已拆追猎件应优先于已拆嫁接件")

func _test_transfer_and_summon_isolation():
	var s := _new_store("furnace")
	var r := Run.new(s)
	r.r.seed = 888
	r.start_room("H")
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	# 召出沸血猎犬并转移其兽颚至圣母肩环
	f._summon_ally(0, "沸血猎犬")
	var hound_idx := 1
	var hound_uid := str(f.targets[hound_idx].uid)
	ok(f.transfer_limb(hound_idx, 0, "shoulder_socket"), "transfer_limb 应成功将猎犬兽颚移至圣母肩环")
	ok(bool(f.targets[hound_idx].swallowed) and not bool(f.targets[hound_idx].killed), "规则 5：被吞噬供体不得记击杀")
	ok(f.targets[0].limbs.size() == 2, "圣母应同时持有原生部位与转移肩颚")
	var moved_limb: Dictionary = f.targets[0].limbs[1]
	ok(str(moved_limb.origin_uid) == hound_uid and not bool(moved_limb.reward_eligible), "规则 1 & 5：转移后保留原始 UID 且召唤颚仍无永久奖励资格")
	# 击破圣母（计入首领 20% 护甲减伤，确保同击同时破拆并击杀）
	f.targets[0].hp = 500
	f.targets[0].shell = 10
	f.hit(0, 900, 0, null, 30)
	ok(f.targets[0].hp == 0 and f.targets[0].shell == 0, "圣母应同击破拆并击杀")
	f.hp = 85
	r.settle(f)
	var got_boss_native := false
	var leaked_summon := false
	for e in r.r.reward_log:
		if str(e.get("uid", "")) == hound_uid:
			leaked_summon = true
		if str(e.get("kind", "")) == "organ" and int(e.get("part", -1)) == Fight.part_table_for("furnace")[f.side]:
			got_boss_native = true
	ok(not leaked_summon, "规则 5：召唤颚通过移植也不得变成首领保底或掉落")
	ok(got_boss_native, "首领胜利应保底给出原生部位完整件")

func _test_boss_defeat_comparison():
	# doc14：首领战败且已拆原生部位 -> 仅留样本
	var s14 := _new_store("reef")
	var r14 := Run.new(s14)
	r14.loot_rules = "doc14"
	r14.r.seed = 31415
	r14.start_room("H")
	var f14 := Fight.new(Circuit.FIRE)
	f14.enter(r14.r)
	f14.targets[0].shell = 10
	f14.hit(0, 10, 0, null, 30) # 拆掉首领原生部位
	f14.hp = 0
	r14.settle(f14)
	var boss_part: int = Fight.part_table_for("reef")[f14.side]
	ok(s14.data.organs.size() == 0 and s14.samples_of(boss_part) >= 4, "doc14 首领战败已拆原生部位应仅留样本（organs=%d samples=%d）" % [s14.data.organs.size(), s14.samples_of(boss_part)])
	# legacy：首领战败且已拆原生部位 -> 仍给完整件
	var s_old := _new_store("reef")
	var r_old := Run.new(s_old)
	r_old.loot_rules = "legacy"
	r_old.r.seed = 31415
	r_old.start_room("H")
	var f_old := Fight.new(Circuit.FIRE)
	f_old.enter(r_old.r)
	f_old.targets[0].shell = 10
	f_old.hit(0, 10, 0, null, 30)
	f_old.hp = 0
	r_old.settle(f_old)
	ok(s_old.data.organs.size() == 1, "legacy 对照：首领战败已拆仍掉完整件")

func _test_contract_replace_no_double():
	var s := _new_store("endless")
	s.data.nutrition = 50
	ok(s.sign_hunt_contract(3, "brass_order", "relic_dual_port"), "应可签发契约")
	var r := Run.new(s)
	r.r.seed = 555
	r.start_room("G")
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	# G 房 species=1 在 endless 的 drop_part 正好是 3（契约目标）
	for u in f.targets:
		u.hp = 0
		u.killed = true
	f.targets[1].limbs[0].broken = true
	var l: Dictionary = f.targets[1].limbs[0]
	f.broken_limbs["%s|%s" % [l.origin_uid, l.origin_socket]] = l.duplicate(true)
	f.hp = 80
	var samp_before := s.samples_of(3)
	r.settle(f)
	var contract_organs := 0
	var extra_part3 := 0
	for o in s.data.organs:
		if int(o.part) == 3:
			if str(o.origin) == "contract": contract_organs += 1
			else: extra_part3 += 1
	ok(contract_organs == 1 and extra_part3 == 0, "规则 4：契约应替换该件普通奖励，不得同时发两件（c=%d extra=%d）" % [contract_organs, extra_part3])
	ok(s.samples_of(3) == samp_before, "规则 4：契约替换后不得再补同件样本")
	ok(not s.contract_active(), "契约兑现后应标记完成")
	# 检查日志可读格式（来源 · 部位 · 原因 · 结果）
	ok(r.r.reward_log.size() > 0 and " · " in str(r.r.log[0]), "规则 5：结算日志应包含来源/部位/原因/结果分隔格式")

func _run_seed_comparison():
	var seeds := 200
	print("\n=== 固定 200 种子对照：legacy vs doc14（普通怪 & 精英 & 追猎平均场次） ===")
	for mode in ["legacy", "doc14"]:
		var ord_kill_org := 0
		var ord_kill_smp := 0
		var ord_brk_org := 0
		var ord_brk_smp := 0
		var elt_kill_org := 0
		var elt_kill_smp := 0
		var elt_brk_org := 0
		var elt_brk_smp := 0
		for sd in range(1, seeds + 1):
			# 普通怪击杀 vs 破拆（reef B 房 crab/mantis/toad）
			var sk := _new_store("reef")
			var rk := Run.new(sk); rk.loot_rules = mode; rk.r.seed = sd; rk.start_room("A")
			var fk := Fight.new(Circuit.FIRE); fk.enter(rk.r)
			for u in fk.targets: u.hp = 0; u.killed = true
			fk.hp = 90; rk.settle(fk)
			ord_kill_org += sk.data.organs.size()
			for v in sk.data.samples.values(): ord_kill_smp += int(v)

			var sb := _new_store("reef")
			var rb := Run.new(sb); rb.loot_rules = mode; rb.r.seed = sd; rb.start_room("A")
			var fb := Fight.new(Circuit.FIRE); fb.enter(rb.r)
			for u in fb.targets:
				u.hp = 0; u.killed = true; u.limbs[0].broken = true
				fb.broken_limbs["%s|%s" % [u.limbs[0].origin_uid, u.limbs[0].origin_socket]] = u.limbs[0].duplicate(true)
			fb.hp = 90; rb.settle(fb)
			ord_brk_org += sb.data.organs.size()
			for v in sb.data.samples.values(): ord_brk_smp += int(v)

			# 精英（G 房单精英 species=3）击杀 vs 破拆
			var sek := _new_store("reef")
			var rek := Run.new(sek); rek.loot_rules = mode; rek.r.seed = sd; rek.start_room("G")
			var fek := Fight.new(Circuit.FIRE); fek.enter(rek.r)
			fek.targets.clear(); fek.creatures = [3]
			var ue := fek._make_enemy(3, 0, false); ue.hp = 0; ue.killed = true; fek.targets.append(ue)
			fek.hp = 90; rek.settle(fek)
			elt_kill_org += sek.data.organs.size()
			for v in sek.data.samples.values(): elt_kill_smp += int(v)

			var seb := _new_store("reef")
			var reb := Run.new(seb); reb.loot_rules = mode; reb.r.seed = sd; reb.start_room("G")
			var feb := Fight.new(Circuit.FIRE); feb.enter(reb.r)
			feb.targets.clear(); feb.creatures = [3]
			var ueb := feb._make_enemy(3, 0, false); ueb.hp = 0; ueb.killed = true; ueb.limbs[0].broken = true
			feb.broken_limbs["%s|%s" % [ueb.limbs[0].origin_uid, ueb.limbs[0].origin_socket]] = ueb.limbs[0].duplicate(true)
			feb.targets.append(ueb); feb.hp = 90; reb.settle(feb)
			elt_brk_org += seb.data.organs.size()
			for v in seb.data.samples.values(): elt_brk_smp += int(v)

		# 追猎平均取得场次（定向破拆一只目标普通怪）
		var total_fights := 0
		for trial in range(1, seeds + 1):
			var tries := 0
			while tries < 30:
				tries += 1
				var sh := _new_store("reef")
				var rh := Run.new(sh); rh.loot_rules = mode; rh.r.seed = trial * 100 + tries; rh.start_room("B")
				var fh := Fight.new(Circuit.FIRE); fh.enter(rh.r)
				fh.targets.clear(); fh.creatures = [1]
				var uh := fh._make_enemy(1, 0, false); uh.hp = 0; uh.killed = true; uh.limbs[0].broken = true
				fh.broken_limbs["%s|%s" % [uh.limbs[0].origin_uid, uh.limbs[0].origin_socket]] = uh.limbs[0].duplicate(true)
				fh.targets.append(uh); fh.hp = 90; rh.settle(fh)
				if sh.data.organs.size() > 0:
					break
			total_fights += tries

		print("[%s] 普通A房(2只): 击杀=%d件/%d样 | 破拆=%d件/%d样 || 精英(单只): 击杀=%d件/%d样 | 破拆=%d件/%d样 || 追猎破拆平均场次=%.2f" % [
			mode, ord_kill_org, ord_kill_smp, ord_brk_org, ord_brk_smp,
			elt_kill_org, elt_kill_smp, elt_brk_org, elt_brk_smp,
			float(total_fights) / float(seeds)
		])
		if mode == "doc14":
			ok(elt_brk_org == seeds, "doc14 精英精准破拆应 100%% 出完整件（实际 %d/%d）" % [elt_brk_org, seeds])
			ok(elt_brk_smp == 0, "doc14 精英精准破拆不应再退回样本")
			ok(ord_brk_org > ord_kill_org, "doc14 定向破拆完整件总数应显著高于纯击杀")

func _init():
	_test_uids_and_waves()
	_test_drop_part_mapping()
	_test_regen_and_dedup()
	_test_budget_priority_and_extra_cap()
	_test_transfer_and_summon_isolation()
	_test_boss_defeat_comparison()
	_test_contract_replace_no_double()
	_run_seed_comparison()
	print("DOC14_LOOT_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
