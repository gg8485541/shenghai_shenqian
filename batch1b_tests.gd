extends SceneTree
# 17 号方案 · 批次 1B（肉渠与骨钟剩余 14 件含 5 蓝图 + 原生透明 PNG 图集 + 蓝图合成与加压直达）

const Registry := preload("res://organ_registry.gd")
const Lab := preload("res://lab_data.gd")
const Circuit := preload("res://circuit.gd")
const Run := preload("res://reef_run.gd")
const Diver := preload("res://diver.gd")

const SAVE_PATH := "user://batch1b_test_save.json"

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

	# 1. 30 件开放 + 3 张 Nano Banana 3 原生透明 PNG 图集校验
	expect(Registry.enabled_ids().size() == 30, "batch 1B enables 30 organs (got %d)" % Registry.enabled_ids().size())
	var diver := Diver.new()
	expect(diver.sheets.size() == 3 and diver.extra_sheets.size() == 5, "diver has 3 base sheets + 5 extra sheets")
	for pid in [22, 40, 45, 47, 33, 52, 60, 64, 65, 14, 57, 16, 23, 37]:
		expect(Registry.is_enabled(pid), "organ %d enabled" % pid)
		expect(diver.has_piece(pid), "diver has native-alpha sprite for organ %d" % pid)

	# 2. 14 腐肉鞭触：挂孢标记 + 再次抽中孵1蛆 + 击杀孵2蛆
	var c14 := Circuit.new([14, -1, -1, -1, -1, -1], false, false)
	c14.targets[1].hp = 50
	c14.perform(0, c14.root_event(0))
	expect(int(c14.targets[1].blight) == 2 and int(c14.targets[1].get("whip_mark_end", 0)) > c14.clock, "14 whip marks & applies 2 blight")
	c14.perform(0, c14.root_event(0)) # re-whip hatches 1 maggot
	expect(c14.flights.size() == 1, "14 re-whip hatches 1 maggot")
	c14.flights.clear()
	c14.targets[1].hp = 10
	c14.perform(0, c14.root_event(0)) # kills marked target -> 1 re-whip + 2 kill maggots
	expect(c14.flights.size() >= 2, "14 kill marked target hatches 2 maggots")

	# 3. 16 骸骨迫击炮臂：耗养料追炮 + reserve_nutrient 开关
	var c16 := Circuit.new([16, -1, -1, -1, -1, -1], false, false)
	c16.eggs = 2
	c16.perform(0, c16.root_event(0))
	expect(c16.eggs == 1 and c16.flights.size() == 2, "16 mortar spends 1 nutrient for half-dmg follow-up")
	c16.flights.clear()
	c16.auto_policy["reserve_nutrient"] = true
	c16.perform(0, c16.root_event(0))
	expect(c16.eggs == 1 and c16.flights.size() == 1, "16 mortar respects reserve_nutrient policy")

	# 4. 22 蜕壳重钳：补蜕壳 / 已有改 8 膜
	var c22 := Circuit.new([-1, 22, -1, -1, -1, -1], false, false)
	c22.targets[0].shell = 100
	c22.perform(1, c22.root_event(1))
	expect(c22.molt_stacks == 1 and c22.targets[0].shell == 74, "22 pincer deals 26 force & grants 1 molt")
	c22.perform(1, c22.root_event(1))
	expect(c22.ward >= 8.0, "22 pincer grants 8 ward when already molting")

	# 5. 40 棘轮绞索 + 64 掘泥钩足位移触发绞伤 / 独敌到期 +16 韧
	var c40 := Circuit.new([-1, 40, -1, -1, -1, 64], false, false)
	c40.targets[0].row = 0
	c40.targets[1].row = 1
	c40.targets[1].hp = 200
	c40.perform(1, c40.root_event(1))
	var hp0_b: int = c40.targets[0].hp
	c40.perform(5, c40.root_event(5)) # 64 displaces back-row enemy -> triggers snare 16 dmg to both!
	expect(bool(c40.snare.moved) and hp0_b - c40.targets[0].hp == 16, "40 snare triggered by 64 displacement for 16 dmg")
	var c40_solo := Circuit.new([-1, 40, -1, -1, -1, -1], false, false)
	c40_solo.targets[1].hp = 0
	c40_solo.targets[0].shell = 100
	c40_solo.perform(1, c40_solo.root_event(1))
	c40_solo.clock += 301
	c40_solo._step_reactions_and_emergencies()
	expect(c40_solo.targets[0].shell == 84, "40 snare solo timeout deals 16 force")

	# 6. 45 双瓣鳃心：吸吐交替且绝不抽走其他护膜
	var c45 := Circuit.new([-1, -1, 45, -1, -1, -1], false, false)
	c45.add_ward(20.0, "saw_shield", 400, 0.0, false)
	c45.perform(2, c45.root_event(2)) # inhale +14 gill_heart
	expect(c45.ward >= 34.0, "45 gill heart inhale adds 14 ward")
	var t0_45: int = c45.targets[0].hp
	c45.perform(2, c45.root_event(2)) # exhale consumes ONLY gill_heart (14 + 15.4 = 29 with embryo heart +10% ward)
	expect(t0_45 - c45.targets[0].hp >= 28 and c45.ward >= 19.9, "45 exhale deals >=28 dmg and preserves saw_shield ward (dmg=%d ward=%.1f)" % [t0_45 - c45.targets[0].hp, c45.ward])

	# 7. 47 逆转摆轮胸：回收减秒溢出转嫁给其他最长冷却槽
	var c47 := Circuit.new([0, 3, 47, -1, -1, 8], true, false)
	expect(c47.slot_trigger(2) == "passive", "47 reverse balance is pure passive")
	c47.cd[0] = 50
	c47.cd[1] = 300
	c47.cd[5] = 100
	c47.send_signal(c47.root_event(5), 5, 0, 150) # 100cs overflow -> transfers to slot 1 (longest CD 300 -> 200)
	c47.resolve()
	expect(c47.cd[1] == 200, "47 transfers 1.0s CDR overflow to longest-CD active slot (cd1=%d)" % c47.cd[1])

	# 8. 33 火控测距棱镜头 + 46 肋骨炮膛：开场域分裂 1 枚半伤弹
	var c33 := Circuit.new([-1, -1, 46, 33, -1, -1], false, false)
	c33.targets[1].hp = 0
	c33.perform(3, c33.root_event(3))
	expect(c33.prism_end > c33.clock, "33 prism opens 4s field")
	c33.perform(2, c33.root_event(2))
	var split_seen := false
	for _t in 80:
		c33.clock += 1
		c33.impacts()
		if not c33.history.is_empty() and str(c33.history[0][1]).find("分裂") >= 0:
			split_seen = true
	expect(split_seen, "33 prism splits 1 half-dmg projectile from 46")

	# 9. 52 嗅血裂吻：低血回5% + 击杀追击 + 最后一敌+1养料
	var c52 := Circuit.new([-1, -1, -1, 52, -1, -1], false, false)
	c52.hp = 70
	c52.targets[1].hp = 10 # <=35% of 55
	c52.perform(3, c52.root_event(3))
	expect(c52.hp == 75 and c52.targets[1].hp == 0, "52 snout heals 5%% on <=35%% target and kills")

	# 10. 57 剥壳啄喙：啄破甲补12膜 / 无甲啄体23伤+4膜
	var c57 := Circuit.new([-1, -1, -1, 57, -1, -1], false, false)
	c57.targets[0].shell = 20
	c57.perform(3, c57.root_event(3))
	expect(c57.targets[0].shell == 0 and c57.ward >= 12.0, "57 beak breaks shell and grants 12 ward")
	c57.targets[1].shell = 0
	var w_b: float = c57.ward
	c57.perform(3, c57.root_event(3))
	expect(c57.ward > w_b, "57 beak grants 4 ward when no shells remain")

	# 11. 23 多联追踪飞弹荚 + 39 回旋锯：4 重弹只触发回旋锯 1 次 + 独敌首溅 +12 韧
	var c23 := Circuit.new([39, -1, -1, -1, 23, -1], true, false)
	c23.targets[1].hp = 0
	c23.targets[0].burn = 2
	c23.targets[0].shell = 100
	c23.perform(4, c23.root_event(4))
	for _t in 80:
		c23.clock += 1
		c23.impacts()
	expect(c23.stats[0][Circuit.NORMAL] == 1, "23 homing pod triggers 39 boomerang saw once across 4 missiles")
	expect(c23.targets[0].shell == 100 - 24 - 12 - 8, "23 solo burning missile splash adds 12 force + 39 saw 8 force (shell=%d)" % c23.targets[0].shell)

	# 12. 60 排液虹吸管：缺血>=8%回7% / 满血喷后排16伤
	var c60 := Circuit.new([-1, -1, -1, -1, 60, -1], false, false)
	c60.hp = 80
	c60.perform(4, c60.root_event(4))
	c60.clock += 101
	c60._step_reactions_and_emergencies()
	expect(c60.hp == 87, "60 siphon heals 7%% when missing >=8%% HP")

	# 13. 37 液压锚定重足：破甲触发主臂免费追击
	var c37 := Circuit.new([0, -1, -1, -1, -1, 37], true, false)
	c37.targets[0].shell = 15
	c37.perform(5, c37.root_event(5))
	c37.resolve()
	expect(c37.ward >= 12.0 and c37.pending[0] != null and c37.pending[0].kind == Circuit.FREE, "37 anchor queues FREE main arm follow-up on shell break")

	# 14. 65 飞轮滑足：独敌撞墙 27 伤 10 韧
	var c65 := Circuit.new([-1, -1, -1, -1, -1, 65], false, false)
	c65.targets[1].hp = 0
	c65.targets[0].shell = 100
	var hp65_b: int = c65.targets[0].hp
	c65.perform(5, c65.root_event(5))
	expect(hp65_b - c65.targets[0].hp == 27 and c65.targets[0].shell == 90, "65 flywheel solo wall-slam deals 27 dmg / 10 force")

	# 15. 5 张固定蓝图合成 + 研究复造 + 加压直达
	var lab := Lab.new(SAVE_PATH, true)
	lab.data.boss_wins = 1
	lab.data.bell_wins = 1
	lab.data.bell_unlocked = true
	for reg_id in [1, 3, 4, 6, 7, 8, 9, 11, 22, 59]:
		lab.register_organ_gene(reg_id)
	lab.add_catalyst("rot_gland", 4)
	lab.add_catalyst("blood_crystal", 4)
	lab.add_catalyst("ember_slag", 10)
	for bpid in [14, 57, 16, 23, 37]:
		var uid := lab.craft_blueprint(bpid)
		expect(uid > 0, "crafted fixed blueprint %d" % bpid)
	var res_claimed := lab.check_research_rewards()
	expect(46 in res_claimed and 52 in res_claimed and 47 in res_claimed, "reef & bell research rewards claimed (got %s)" % str(res_claimed))
	expect(lab.recraft_research(46) > 0, "recraft_research 46 succeeds with 2 reef catalysts")
	expect(lab.set_dive_pressure(2), "can select pressure 2 on cleared reef")
	var run := Run.new(lab)
	expect(int(run.r.depth) == 2, "Run starts directly at depth 2 when dive_pressure == 2")

	_cleanup()
	print("BATCH1B_TESTS: passed=%d failed=%d" % [checks - fails, fails])
	quit(0 if fails == 0 else 1)
