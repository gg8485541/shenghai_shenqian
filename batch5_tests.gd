extends SceneTree
# 17 号方案 · 批次 5（四档压强 + 潮汐悬赏 + 连潜小数余量 + 8 套实战配装三架同种子对照验收）

const Registry := preload("res://organ_registry.gd")
const Lab := preload("res://lab_data.gd")
const Circuit := preload("res://circuit.gd")

const SAVE_PATH := "user://batch5_test_save.json"

var checks := 0
var fails := 0

func expect(cond: bool, msg: String):
	checks += 1
	if not cond:
		printerr("FAIL: " + msg)
		fails += 1

func _cleanup():
	for suf in ["", ".v1.bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))

func _init():
	_cleanup()

	# 1. §4 八套完整实战配装：每套跑 30 秒，验证三架（humanoid/crawler/hover）同种子数值 100% 一致且零卡死
	var builds := [
		["肉渠起步", [1, 3, 45, 52, 59, 9]],
		["全身开火", [0, 44, 46, 53, 7, 65]],
		["低伏育母", [1, 18, 5, 52, 24, 36]],
		["主臂专职救命", [38, 19, 30, 56, 26, 68]],
		["五件养一炮", [39, 41, 49, 33, 7, 8]],
		["卖血审判", [17, 21, 29, 54, 27, 69]],
		["断口偷师", [0, 43, 47, 58, 23, 8]],
		["双臂交替", [10, 40, 32, 55, 11, 66]],
	]
	for b in builds:
		var bname: String = str(b[0])
		var parts: Array = b[1]
		var runs := []
		for sk in Registry.SKELETONS:
			var sim := Circuit.new(parts, true, true, 0, 0, true, {})
			sim.skeleton = sk
			for _t in 3000:
				if sim.over():
					break
				sim.tick()
			runs.append([sim.clock, sim.hp, sim.dealt, sim.hits, sim.pressure])
		expect(int(runs[0][2]) > 0, "build '%s' deals real damage (dealt=%d)" % [bname, int(runs[0][2])])
		expect(runs[0] == runs[1] and runs[1] == runs[2], "build '%s' identical across all 3 skeletons: %s" % [bname, str(runs)])

	# 2. 四档压强逐级解锁（常压 Ⅰ -> 加压 Ⅱ -> 超压 Ⅲ -> 禁忌深度 Ⅳ）
	var lab := Lab.new(SAVE_PATH, true)
	expect(lab.max_pressure_for("reef") == 1, "reef starts at pressure 1")
	expect(not lab.set_dive_pressure(2), "cannot jump to pressure 2 before clearing 1")
	lab.record_pressure_clear("reef", 1)
	expect(lab.max_pressure_for("reef") == 2 and lab.set_dive_pressure(2), "clearing 1 unlocks pressure 2")
	expect(not lab.set_dive_pressure(3), "cannot jump to pressure 3 before clearing 2")
	lab.record_pressure_clear("reef", 2)
	expect(lab.max_pressure_for("reef") == 3 and lab.set_dive_pressure(3), "clearing 2 unlocks pressure 3 (超压)")
	lab.record_pressure_clear("reef", 3)
	expect(lab.max_pressure_for("reef") == 4 and lab.set_dive_pressure(4), "clearing 3 unlocks pressure 4 (禁忌深度)")

	# 3. 连潜 +35% 触媒独立小数余量入账（2 * 1.35 = 2.7 -> 2 余 0.7; 再 2.7+0.7=3.4 -> 3 余 0.4）
	var g1 := lab.grant_segment_catalysts("bell", 1, true)
	var sum1 := int(g1.get("ember_slag", 0))
	var g2 := lab.grant_segment_catalysts("bell", 1, true)
	var sum2 := int(g2.get("ember_slag", 0))
	expect(sum1 == 2 and sum2 == 3 and absf(float(lab.data.catalyst_frac) - 0.4) < 0.01,
		"chain-dive +35%% fractional ledger works (g1=%d g2=%d frac=%.2f)" % [sum1, sum2, float(lab.data.catalyst_frac)])

	# 4. 潮汐悬赏：重载不刷、完整通段才轮换、接受且匹配章节多给 2 份触媒
	lab.data.bell_unlocked = true
	var tb1 := lab.ensure_tide_bounty()
	expect(not tb1.is_empty(), "tide bounty active once >=2 chapters unlocked")
	var tb_zone := str(tb1.zone)
	var tb_serial := int(tb1.serial)
	lab.save()
	var re := Lab.new(SAVE_PATH, true)
	re.load_save()
	var tb_re := re.ensure_tide_bounty()
	expect(str(tb_re.zone) == tb_zone and int(tb_re.serial) == tb_serial, "tide bounty does NOT reroll on reload")
	expect(re.accept_tide_bounty(true), "accept tide bounty")
	var bonus := re.settle_tide_bounty_on_clear(tb_zone)
	var bonus_sum := 0
	for v in bonus.values():
		bonus_sum += int(v)
	expect(bonus_sum == 2, "accepted tide bounty clear grants 2 bonus normal catalysts (got %d)" % bonus_sum)
	expect(int(re.data.tide_bounty.serial) == tb_serial + 1, "tide bounty rotates after full segment clear")

	_cleanup()
	print("BATCH5_TESTS: passed=%d failed=%d" % [checks - fails, fails])
	quit(0 if fails == 0 else 1)
