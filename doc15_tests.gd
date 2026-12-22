extends SceneTree
# 15 号方案 P0/P1 验收测试：分级自动破拆偏好、首领单件锁定、拆件与韧性分离、失衡与前三层 12 怪残躯技、
# 精英多部位合击、15 号掉落表（普通 20/35、变异 30/55、精英 50/80）与 fight_stats 统计。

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

func _make_run(z: String, room: String, sd: int = 1500, depth: int = 1, pref: String = "smart", hunt: int = -1) -> Run:
	var s := Lab.new("", false)
	s.data.boss_wins = 2
	s.data.bell_unlocked = true
	s.data.furnace_unlocked = true
	s.data.spire_unlocked = true
	s.data.dive_zone = z
	s.data.hunt = hunt
	s.set_break_pref(pref)
	var r := Run.new(s)
	r.r.seed = sd
	r.r.depth = depth
	r.start_room(room)
	return r

func _test_break_prefs_and_fallback():
	# 旧档缺项默认 smart
	var s := Lab.new("", false)
	ok(s.break_pref() == "smart", "新档/缺项默认破拆偏好必须为 smart")
	ok(s.set_break_pref("defense") and s.break_pref() == "defense", "set_break_pref 应写入有效偏好")
	ok(not s.set_break_pref("invalid_pref") and s.break_pref() == "defense", "非法偏好应被拒绝")

	# defense 偏好在 reef B 房应优先选清理蟹 (species=1)
	var r := _make_run("reef", "B", 1501, 1, "defense")
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	f.creatures = [0, 1, 2]
	f.targets.clear()
	for i in 3:
		f.targets.append(f._make_enemy(f.creatures[i], i, false))
	var picked := f.pick_auto_target()
	ok(f.creatures[picked] == 1, "defense 偏好应优先选中清理蟹 (actual sp=%d)" % f.creatures[picked])

	# attack 偏好优先血镰螳螂 (sp=0) 或毒蟾 (sp=2)
	f.break_pref = "attack"
	var p_atk := f.pick_auto_target()
	ok(f.creatures[p_atk] in [0, 2], "attack 偏好应优先选攻击器官")

	# hunt 缺席时回退 smart
	f.break_pref = "hunt"
	f.hunt_part = 7
	var p_fb := f.pick_auto_target()
	ok(f.active(p_fb), "追猎件缺席时应回退 smart")

	# random 偏好使用独立 RNG，不逐帧重抽，且同种子可复现
	var r1 := _make_run("reef", "B", 1502, 1, "random")
	var f1 := Fight.new(Circuit.FIRE); f1.enter(r1.r)
	var pick_a := f1.pick_auto_target()
	var pick_b := f1.pick_auto_target()
	ok(pick_a == pick_b, "random 偏好在目标有效期间不得逐帧重抽")
	var r2 := _make_run("reef", "B", 1502, 1, "random")
	var f2 := Fight.new(Circuit.FIRE); f2.enter(r2.r)
	var pick_c := f2.pick_auto_target()
	ok(pick_a == pick_c, "random 偏好同种子波初选敌必须可复现")

func _test_normal_auto_borrow_vs_kill():
	# 直杀不触发借招；破拆普通怪即使 assisted=false 也会自动借招
	var r1 := _make_run("reef", "A", 1510)
	var f1 := Fight.new(Circuit.FIRE); f1.assisted = false; f1.enter(r1.r)
	f1.targets[0].shell = 100
	f1.targets[0].hp = 10
	f1.hit(0, 20, 0, null, 0)
	ok(f1.targets[0].hp == 0 and f1.torn.is_empty() and f1.grafts.is_empty(), "直杀不触发破拆与借招")

	var r2 := _make_run("reef", "A", 1511)
	var f2 := Fight.new(Circuit.FIRE); f2.assisted = false; f2.enter(r2.r)
	f2.targets[0].shell = 5
	f2.hit(0, 10, 0, null, 20)
	ok(f2.torn.size() == 1 and f2.grafts.is_empty() and f2.flash_tick >= 0, "普通怪破拆应自动借招（不等待按键）")
	ok(int(f2.targets[0].stagger_cd) == 100, "破拆后应进入 1.0s 失衡")
	ok(int(f2.targets[0].atk_cd) >= 120, "失衡期间禁止积压普攻补发")

func _test_boss_single_native_lock():
	# 预选钻(4) -> 手动改盾(5) -> 破拆盾 -> 转阶段后仍锁定且不能再拆钻 -> 结算只给盾(part=2)
	var r := _make_run("reef", "H", 1520)
	r.r.side = 4
	var f := Fight.new(Circuit.FIRE); f.enter(r.r)
	ok(f.select_boss_side(5), "封锁前应允许切换首领目标部位至闸盾(5)")
	f.targets[0].shell = 5
	f.hit(0, 10, 0, null, 20)
	ok(f.boss_native_locked and f.boss_native_broken_part == 5, "首拆应锁定闸盾(5)")
	ok(not f.select_boss_side(4), "首拆封锁后不得再切换到巨钻(4)")
	# 模拟转阶段/韧性重蓄后再次打空韧性 -> 不得再次拆取、不得增发借招或奖励
	var prev_torn := f.torn.size()
	f.targets[0].shell_stage = 1
	f.targets[0].shell = 5
	f.hit(0, 10, 0, null, 20)
	ok(f.torn.size() == prev_torn, "跨阶段或韧性重蓄后不得增加首领拆件名额")
	f.targets[0].hp = 0
	f.hp = 85
	r.settle(f)
	var got_boss_shield := false
	for o in r.lab.data.organs:
		if int(o.part) == 2: got_boss_shield = true
	ok(got_boss_shield and r.lab.data.organs.size() == 1, "首领胜利结算应仅给指定闸盾 1 件")

	# 无拆直杀首领 -> 随机保底 1 件
	var r2 := _make_run("reef", "H", 1521)
	var f2 := Fight.new(Circuit.FIRE); f2.enter(r2.r)
	f2.targets[0].hp = 0
	f2.hp = 90
	r2.settle(f2)
	ok(r2.lab.data.organs.size() == 1, "无拆直杀首领胜利应保底随机 1 件")

func _test_decoupled_limb_and_residual_skills():
	# 1. 修复母虫拆腺后即使恢复循环韧性，仍不再输壳
	var rm := _make_run("reef", "G", 1530)
	var fm := Fight.new(Circuit.FIRE); fm.enter(rm.r)
	var brood_i := -1
	for i in fm.targets.size():
		if fm.creatures[i] == 3: brood_i = i
	ok(brood_i >= 0, "肉渠 G 房应包含修复母虫")
	fm.targets[brood_i].shell = 5
	fm.hit(brood_i, 10, 0, null, 20)
	# 强制恢复循环韧性
	fm.targets[brood_i].shell = fm.targets[brood_i].max_shell
	fm.targets[brood_i].shell_stage = 2
	fm.targets[brood_i].stagger_cd = 0
	fm.targets[brood_i].pipe_cd = 1
	fm.enemy_step()
	ok(int(fm.targets[brood_i].pipe_cd) == 1, "拆腺后恢复韧性也不得重新触发输壳支援")

	# 2. 沸血猎犬拆颚 -> 失衡结束 -> 释放「断颈双爪狂斩」
	var rh := _make_run("furnace", "B", 1531)
	var fh := Fight.new(Circuit.FIRE); fh.enter(rh.r)
	var hound_i := -1
	for i in fh.targets.size():
		fh.targets[i].atk_cd = 99999; fh.targets[i].sk_cd = 99999
		if fh.creatures[i] == 0: hound_i = i
	fh.targets[hound_i].shell = 5
	fh.hit(hound_i, 10, 0, null, 20)
	for _k in 260:
		fh.clock += 1
		fh.enemy_step()
		if int(fh.fight_stats.residual_windups) > 0:
			break
	ok(int(fh.fight_stats.residual_windups) >= 1, "猎犬拆颚失衡后应触发残躯技读条")
	ok(str(fh.targets[hound_i].windup_kind) == "res_frenzy_claws" or int(fh.fight_stats.residual_hits) >= 1, "猎犬残躯技应为断颈双爪狂斩")

	# 3. 蛛皇母机拆步足 -> 永久停产幼虫并改放毒牙酸喷
	var rs := _make_run("furnace", "C", 1532)
	var fs := Fight.new(Circuit.FIRE); fs.enter(rs.r)
	var sp_i := -1
	for i in fs.targets.size():
		fs.targets[i].atk_cd = 99999; fs.targets[i].sk_cd = 99999
		if fs.creatures[i] == 2: sp_i = i
	fs.targets[sp_i].shell = 5
	fs.hit(sp_i, 10, 0, null, 20)
	for _k in 260:
		fs.clock += 1
		fs.enemy_step()
		if str(fs.targets[sp_i].windup_kind) == "res_fang_acid":
			break
	ok(fs.spider_swarms.is_empty() and str(fs.targets[sp_i].windup_kind) == "res_fang_acid", "蛛皇拆步足后应停产并改放毒牙酸喷")

func _test_multi_part_combo_cancel():
	var r := _make_run("reef", "G", 1540)
	var f := Fight.new(Circuit.FIRE); f.enter(r.r)
	var elite_i := -1
	var front_i := -1
	for i in f.targets.size():
		if f.creatures[i] == 3 and elite_i < 0: elite_i = i
		elif f.targets[i].row == 0 and front_i < 0: front_i = i
	ok(elite_i >= 0 and front_i >= 0, "G 房应有精英与前排参与者")
	var cid := f.start_coordinated_combo(elite_i, [elite_i, front_i], 210, "母虫点名清理蟹 · 合击")
	ok(cid != "" and f.combo_links.size() == 1, "应成功建立双目标合击")
	# 拆掉非发起者的前排部位同样应取消合击
	f.targets[front_i].shell = 5
	f.hit(front_i, 10, 0, null, 20)
	ok(f.combo_links.is_empty() and int(f.fight_stats.combo_cancelled) == 1, "拆任一指定合击部位应立刻断线取消")

func _test_doc15_loot_rates():
	var s := Lab.new("", false)
	var r := Run.new(s)
	ok(r.loot_rules == "doc15", "默认掉落规则应为 doc15")
	ok(r._complete_rate(0, false, false) == 20 and r._complete_rate(0, true, false) == 35, "普通怪完整率应为 20/35")
	ok(r._complete_rate(0, false, true) == 30 and r._complete_rate(0, true, true) == 55, "变异怪完整率应为 30/55")
	ok(r._complete_rate(3, false, false) == 50 and r._complete_rate(3, true, false) == 80, "精英完整率应为 50/80")
	ok(r._complete_rate(3, true, true) == 80, "精英身份优先于变异标签")

func _test_doc15_p1_stats_and_experiments():
	# 1. 分来源回血与溢出统计 + 低血进场 min_hp 初始化
	var r_s := _make_run("bell", "B", 1560)
	r_s.r.hp = 85
	var f_s := Fight.new(Circuit.BROOD)
	f_s.enter(r_s.r)
	ok(int(f_s.fight_stats.min_hp) == 85, "进场生命<100时 fight_stats.min_hp 应初始化为进场血量(85)")
	var g1 := f_s.heal_player(10.0, "tentacle")
	var g2 := f_s.heal_player(12.0, "harvest")
	ok(absf(g1 - 10.0) < 0.01 and absf(g2 - 5.0) < 0.01, "回血有效值应按上限截断 (g1=%.1f g2=%.1f)" % [g1, g2])
	ok(absf(float(f_s.fight_stats.heal_effective) - 15.0) < 0.01 and absf(float(f_s.fight_stats.heal_overflow) - 7.0) < 0.01, "fight_stats 应准确累计有效与溢出回血")
	var bs: Dictionary = f_s.fight_stats.heal_by_source
	ok(bs.has("tentacle") and absf(float(bs.tentacle.effective) - 10.0) < 0.01, "应记录 tentacle 来源有效回血")
	ok(bs.has("harvest") and absf(float(bs.harvest.overflow) - 7.0) < 0.01, "应记录 harvest 来源溢出回血")

	# 2. 指定重击破膜对照（默认 off 不施加脆化；heavy_fragile 仅在指定重击真正破膜时施加）
	var r_wb := _make_run("bell", "B", 1561)
	var f_off := Fight.new(Circuit.FIRE)
	f_off.exp_ward_break_mode = "off"
	f_off.enter(r_wb.r)
	f_off.add_ward(10.0, "test", 500, 0.0, false)
	f_off._deliver_enemy_attack(20.0, false, 1.0, true)
	ok(int(f_off.player_statuses.get("fragile", 0)) == 0 and int(f_off.fight_stats.heavy_ward_breaks) == 0, "默认 off 模式下重击破膜不得施加脆化")

	var f_wb := Fight.new(Circuit.FIRE)
	f_wb.exp_ward_break_mode = "heavy_fragile"
	f_wb.enter(r_wb.r)
	f_wb.add_ward(40.0, "test", 500, 0.0, false)
	f_wb._deliver_enemy_attack(10.0, false, 1.0, true)
	ok(int(f_wb.player_statuses.get("fragile", 0)) == 0 and int(f_wb.fight_stats.heavy_ward_breaks) == 0, "重击未击穿护膜时不得施加脆化")
	f_wb.add_ward(5.0, "test", 500, 0.0, false)
	f_wb._deliver_enemy_attack(50.0, false, 1.0, false)
	ok(int(f_wb.player_statuses.get("fragile", 0)) == 0 and int(f_wb.fight_stats.heavy_ward_breaks) == 0, "普攻(非重击)破膜不得施加脆化")
	f_wb.add_ward(10.0, "test", 500, 0.0, false)
	f_wb._deliver_enemy_attack(20.0, false, 1.0, true)
	ok(int(f_wb.player_statuses.get("fragile", 0)) == 1 and int(f_wb.fight_stats.heavy_ward_breaks) == 1 and int(f_wb.fight_stats.ward_broken_count) >= 2, "heavy_fragile 模式下指定重击破膜应施加 1 层脆化并计数")

	# 3. 回血实验模式：dr_source 同源递减 / partial_ward 转临时护膜
	var r_h := _make_run("bell", "B", 1562)
	r_h.r.hp = 40
	var f_dr := Fight.new(Circuit.BROOD)
	f_dr.exp_heal_mode = "dr_source"
	f_dr.enter(r_h.r)
	var d1 := f_dr.heal_player(10.0, "tentacle")
	var d2 := f_dr.heal_player(10.0, "tentacle")
	var d3 := f_dr.heal_player(10.0, "tentacle")
	var d_other := f_dr.heal_player(10.0, "harvest")
	ok(absf(d1 - 10.0) < 0.01 and absf(d2 - 8.0) < 0.01 and absf(d3 - 6.0) < 0.01, "dr_source 应按同源 1.0->0.75->0.55 递减 (got %.1f/%.1f/%.1f)" % [d1, d2, d3])
	ok(absf(d_other - 10.0) < 0.01, "dr_source 不同来源应保持 1.0x (got %.1f)" % d_other)

	var f_pw := Fight.new(Circuit.BROOD)
	f_pw.exp_heal_mode = "partial_ward"
	f_pw.enter(r_h.r)
	var pw_g := f_pw.heal_player(20.0, "tentacle")
	# 默认原生胚胎心(heart_embryo)对护膜获取 +10%，7.0 * 1.1 = 7.7
	ok(absf(pw_g - 13.0) < 0.01 and absf(f_pw.ward - 7.7) < 0.05, "partial_ward 应 65%% 回血 + 35%% 转临时护膜（含胚胎心 +10%%）(hp+=%.1f ward=%.1f)" % [pw_g, f_pw.ward])

	# 4. 骨钟母巢套种子 107 确定性复跑（B路D房、C路C房）
	var snap_a := _replay_seed107_room("B", "D")
	var snap_b := _replay_seed107_room("B", "D")
	ok(snap_a == snap_b, "种子 107 骨钟母巢 B路D房两次复跑 fight_stats 应完全一致")
	var snap_ca := _replay_seed107_room("C", "C")
	var snap_cb := _replay_seed107_room("C", "C")
	ok(snap_ca == snap_cb, "种子 107 骨钟母巢 C路C房两次复跑 fight_stats 应完全一致")

func _replay_seed107_room(branch: String, target_room: String) -> Dictionary:
	var s := Lab.new("", false)
	s.data.boss_wins = 2
	s.data.bell_unlocked = true
	s.data.dive_zone = "bell"
	var run := Run.new(s)
	run.r.seed = 107
	run.r.depth = 1
	run.r.side = 4
	var seq := ["A", branch] if target_room == branch else ["A", branch, target_room]
	var last_stats := {}
	for rm in seq:
		run.start_room(rm)
		var f := Fight.new(Circuit.BROOD)
		f.enter(run.r)
		var steps := 0
		while not f.over() and steps < 12000:
			f.tick()
			steps += 1
		last_stats = {"clock": f.clock, "hp": f.hp, "min_hp": int(f.fight_stats.min_hp), "lost": int(f.fight_stats.total_hp_lost), "skills": int(f.fight_stats.skills_settled)}
		run.settle(f)
		if run.r.phase == "lost": break
	return last_stats

func _test_doc15_p2_enemy_variants():
	# 1. 双部位血电哨兵：先拆肩颚 -> 仍保留高压血弧，不发肩颚追咬
	var rg1 := _make_run("furnace", "G", 1570, 2)
	var fg1 := Fight.new(Circuit.FIRE); fg1.enter(rg1.r)
	var si1 := -1
	for i in fg1.targets.size():
		if fg1.creatures[i] == 1: si1 = i
		else:
			fg1.targets[i].atk_cd = 99999; fg1.targets[i].sk_cd = 99999; fg1.targets[i].pipe_cd = 99999
	ok(si1 >= 0 and fg1.targets[si1].limbs.size() == 2, "加压熔炉 G 房哨兵应装配双部位（臂刃+肩颚）")
	ok(fg1.select_enemy_socket(si1, "shoulder_socket"), "应可切换锁定至哨兵肩颚")
	fg1.targets[si1].shell = 5
	fg1.hit(si1, 10, 0, null, 20)
	ok(not fg1._socket_intact(fg1.targets[si1], "shoulder_socket") and fg1._socket_intact(fg1.targets[si1], "arm_socket"), "先拆肩颚后臂刃仍应完好")
	ok(int(fg1.targets[si1].shell) > 0, "拆掉肩颚后耐久应切回剩余完好的臂刃")
	fg1.targets[si1].stagger_cd = 0; fg1.targets[si1].atk_cd = 99999; fg1.targets[si1].sk_cd = 1; fg1.targets[si1].sk2_cd = 1; fg1.targets[si1].rate_acc = 0
	fg1.enemy_step()
	ok(str(fg1.targets[si1].windup_kind) == "arc_blade", "先拆肩颚后应仍可施放高压血弧 (got %s)" % str(fg1.targets[si1].windup_kind))

	# 2. 双部位血电哨兵：先拆臂刃 -> 仍保留肩颚追咬；再拆肩颚 -> 只剩铁膝破膜撞
	var rg2 := _make_run("furnace", "G", 1571, 2)
	var fg2 := Fight.new(Circuit.FIRE); fg2.enter(rg2.r)
	var si2 := -1
	for i in fg2.targets.size():
		if fg2.creatures[i] == 1: si2 = i
		else:
			fg2.targets[i].atk_cd = 99999; fg2.targets[i].sk_cd = 99999; fg2.targets[i].pipe_cd = 99999
	ok(fg2.select_enemy_socket(si2, "arm_socket"), "应可锁定哨兵臂刃")
	fg2.targets[si2].shell = 5
	fg2.hit(si2, 10, 0, null, 20)
	ok(not fg2._socket_intact(fg2.targets[si2], "arm_socket") and fg2._socket_intact(fg2.targets[si2], "shoulder_socket"), "先拆臂刃后肩颚仍应完好")
	fg2.targets[si2].stagger_cd = 0; fg2.targets[si2].atk_cd = 99999; fg2.targets[si2].sk_cd = 1; fg2.targets[si2].sk2_cd = 1; fg2.targets[si2].rate_acc = 0
	fg2.enemy_step()
	ok(str(fg2.targets[si2].windup_kind) == "sentinel_shoulder_bite", "先拆臂刃后应保留肩颚追咬 (got %s)" % str(fg2.targets[si2].windup_kind))
	# 拆掉剩下的肩颚
	fg2.targets[si2].windup = 0
	fg2.targets[si2].shell = 5
	fg2.hit(si2, 10, 0, null, 20)
	ok(not fg2._limb_intact(fg2.targets[si2]), "两件全拆后应无完好部位")
	fg2.targets[si2].stagger_cd = 0; fg2.targets[si2].atk_cd = 99999; fg2.targets[si2].sk_cd = 1; fg2.targets[si2].sk2_cd = 1; fg2.targets[si2].rate_acc = 0
	fg2.enemy_step()
	ok(str(fg2.targets[si2].windup_kind) == "res_iron_knee", "两件全拆后应只剩本体技铁膝破膜撞 (got %s)" % str(fg2.targets[si2].windup_kind))

	# 3. 三组小队联动与拆核心瓦解
	# 3a. 盾卫掩护毒蟾（reef 蟹 + 毒蟾）
	var rs1 := _make_run("reef", "B", 1572)
	var fs1 := Fight.new(Circuit.FIRE); fs1.enter(rs1.r)
	fs1.creatures = [1, 2]
	fs1.targets = [fs1._make_enemy(1, 0, false), fs1._make_enemy(2, 1, false)]
	fs1._refresh_squad_synergies()
	ok(fs1.active_synergies.has("guard_toad"), "肉渠蟹+毒蟾应激活 guard_toad 联动")
	var t_hp0 := int(fs1.targets[1].hp)
	fs1.hit(1, 100, 1, null, 0) # src=1 非穿透单体 -> 享 45% 联动掩护 (55 伤)
	var d_cov := t_hp0 - int(fs1.targets[1].hp)
	ok(d_cov <= 56 and d_cov >= 50, "guard_toad 联动掩护应减伤约 45%% (dmg=%d)" % d_cov)
	fs1.targets[0].shell = 5
	fs1.hit(0, 10, 0, null, 20)
	ok(not fs1.active_synergies.has("guard_toad") and int(fs1.fight_stats.synergy_broken) >= 1, "拆蟹壳应瓦解 guard_toad 联动")

	# 3b. 猎犬挂流血、哨兵追击（furnace 猎犬 + 哨兵）
	var rs2 := _make_run("furnace", "B", 1573)
	var fs2 := Fight.new(Circuit.FIRE); fs2.enter(rs2.r)
	fs2.creatures = [0, 1]
	fs2.targets = [fs2._make_enemy(0, 0, false), fs2._make_enemy(1, 1, false)]
	fs2._refresh_squad_synergies()
	ok(fs2.active_synergies.has("hound_sentinel_bleed"), "熔炉猎犬+哨兵应激活 hound_sentinel_bleed 联动")
	fs2.targets[0].windup_kind = "hound_bite"; fs2.targets[0].windup = 1
	fs2._resolve_enemy_skill(0)
	ok(bool(fs2.targets[1].bleed_chase_armed) and int(fs2.targets[1].sk_cd) <= 60 and int(fs2.fight_stats.synergy_triggered) >= 1, "猎犬撕喉应触发哨兵追击并提速冷却")
	fs2.targets[0].shell = 5
	fs2.hit(0, 10, 0, null, 20)
	ok(not fs2.active_synergies.has("hound_sentinel_bleed") and not bool(fs2.targets[1].bleed_chase_armed), "拆猎犬兽颚应瓦解追击联动并清除标记")

	# 3c. 蛛皇幼虫耗膜、猎犬蓄力（furnace 蛛皇 + 猎犬）
	var rs3 := _make_run("furnace", "C", 1574)
	var fs3 := Fight.new(Circuit.FIRE); fs3.enter(rs3.r)
	fs3.creatures = [0, 2]
	fs3.targets = [fs3._make_enemy(0, 0, false), fs3._make_enemy(2, 1, false)]
	fs3.targets[0].sk_cd = 500
	fs3._refresh_squad_synergies()
	ok(fs3.active_synergies.has("spider_hound_charge"), "熔炉蛛皇+猎犬应激活 spider_hound_charge 联动")
	fs3.spider_swarms.append({"host_idx": 1, "host_uid": str(fs3.targets[1].uid), "wave_no": 0, "released_at": fs3.clock - 180, "hit_at": fs3.clock, "dmg": 4.0, "swept": false, "hit": false})
	fs3._step_spider_swarms()
	ok(int(fs3.targets[0].sk_cd) <= 35 and int(fs3.fight_stats.synergy_triggered) >= 1, "虫群扑击应触发猎犬蓄力加速")
	fs3.targets[1].shell = 5
	fs3.hit(1, 10, 0, null, 20)
	ok(not fs3.active_synergies.has("spider_hound_charge") and int(fs3.fight_stats.synergy_broken) >= 1, "拆蛛皇步足应瓦解虫群猎犬协同")

	# 4. 濒死技：每场至多触发一次、击杀可阻止、不抢失衡/合击、同帧秒杀不触发
	var rd := _make_run("reef", "G", 1575)
	var fd := Fight.new(Circuit.FIRE); fd.enter(rd.r)
	var e_i := -1
	for i in fd.targets.size():
		fd.targets[i].atk_cd = 99999; fd.targets[i].sk_cd = 99999; fd.targets[i].pipe_cd = 99999; fd.targets[i].rate_acc = 0
		if fd.creatures[i] == 3: e_i = i
	ok(e_i >= 0, "G 房应有精英用于濒死技验证")
	# 失衡中跌破 25% 不抢失衡
	fd.targets[e_i].hp = int(fd.targets[e_i].maximum * 0.20)
	fd.targets[e_i].stagger_cd = 50
	fd.enemy_step()
	ok(int(fd.fight_stats.desperation_triggered) == 0, "失衡期间不得抢触发濒死技")
	# 合击中不抢合击
	fd.targets[e_i].stagger_cd = 0
	fd.targets[e_i].combo_group = "fake_combo"
	fd.enemy_step()
	ok(int(fd.fight_stats.desperation_triggered) == 0, "合击期间不得抢触发濒死技")
	# 正常空闲跌破 25% -> 触发一次；击杀阻止命中
	fd.targets[e_i].combo_group = ""
	fd.enemy_step()
	ok(int(fd.fight_stats.desperation_triggered) == 1 and str(fd.targets[e_i].windup_kind) == "desperation_surge", "精英空闲 ≤25%% 生命应触发濒死反扑读条")
	# 模拟同场第二名精英也跌破 25% -> 不得再次触发
	fd.targets[e_i].hp = 0
	fd.targets[e_i].windup = 0
	var e2 := fd._make_enemy(3, fd.targets.size(), false)
	e2.hp = int(e2.maximum * 0.20); e2.atk_cd = 99999; e2.sk_cd = 99999; e2.pipe_cd = 99999; e2.rate_acc = 0
	fd.creatures.append(3); fd.targets.append(e2)
	fd.enemy_step()
	ok(int(fd.fight_stats.desperation_triggered) == 1 and int(fd.fight_stats.desperation_hits) == 0, "每场至多触发一次濒死技且击杀可阻止结算")
	# 同帧满血直接秒杀不得触发濒死技
	var rd2 := _make_run("reef", "G", 1576)
	var fd2 := Fight.new(Circuit.FIRE); fd2.enter(rd2.r)
	var e2i := -1
	for i in fd2.targets.size():
		if fd2.creatures[i] == 3: e2i = i
	fd2.hit(e2i, 99999, 0, null, 99999)
	fd2.enemy_step()
	ok(int(fd2.fight_stats.desperation_triggered) == 0, "满血同帧秒杀不得触发濒死技")

func _init():
	_test_break_prefs_and_fallback()
	_test_normal_auto_borrow_vs_kill()
	_test_boss_single_native_lock()
	_test_decoupled_limb_and_residual_skills()
	_test_multi_part_combo_cancel()
	_test_doc15_loot_rates()
	_test_doc15_p1_stats_and_experiments()
	_test_doc15_p2_enemy_variants()
	print("DOC15_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
