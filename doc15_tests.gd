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

func _init():
	_test_break_prefs_and_fallback()
	_test_normal_auto_borrow_vs_kill()
	_test_boss_single_native_lock()
	_test_decoupled_limb_and_residual_skills()
	_test_multi_part_combo_cancel()
	_test_doc15_loot_rates()
	print("DOC15_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
