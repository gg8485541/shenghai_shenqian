extends SceneTree
# 17 号方案 · 批次 1A（先导 6 件 + 自动战斗反应/被动/反卡死 + 触媒/研究/虫兽体架 + 图集校验）

const Registry := preload("res://organ_registry.gd")
const Lab := preload("res://lab_data.gd")
const Circuit := preload("res://circuit.gd")
const Run := preload("res://reef_run.gd")
const Diver := preload("res://diver.gd")

const SAVE_PATH := "user://batch1a_test_save.json"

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

	# 1. 注册表与图集资源校验
	expect(Registry.enabled_ids().size() >= 16, "batch 1A+ enables at least 16 organs")
	for pid in [11, 24, 59, 46, 51, 39]:
		expect(Registry.is_enabled(pid), "organ %d enabled in batch 1A" % pid)
	var diver := Diver.new()
	expect(diver.sheets.size() == 3 and diver.extra_sheets.size() >= 2, "diver loaded base 3 sheets + batch1a & crawler extra_sheets")
	for k in [11, 24, 59, 46, 51, 39, "crawler_torso", "crawler_leg"]:
		expect(diver.has_piece(k), "diver has sprite piece %s" % str(k))

	# 2. 11 发条撞锤臂：双排撞击 + 孤敌重桩破韧
	var c11 := Circuit.new([11, -1, -1, -1, -1, -1], false, false)
	c11.targets[0].row = 0
	c11.targets[1].row = 1
	c11.targets[0].shell = 100
	c11.targets[1].hp = 100
	var hp0_before: int = c11.targets[0].hp
	var hp1_before: int = c11.targets[1].hp
	c11.perform(0, c11.root_event(0))
	expect(hp0_before - c11.targets[0].hp == 32 and c11.targets[0].shell == 74, "11 ram front 32 dmg / 26 force")
	expect(hp1_before - c11.targets[1].hp == 14, "11 ram back 14 dmg")
	# 孤敌追加 16 韧（总 42 韧）
	var c11_solo := Circuit.new([11, -1, -1, -1, -1, -1], false, false)
	c11_solo.targets[1].hp = 0
	c11_solo.targets[0].shell = 100
	c11_solo.perform(0, c11_solo.root_event(0))
	expect(c11_solo.targets[0].shell == 58, "11 ram solo deals 42 force (got shell %d)" % c11_solo.targets[0].shell)

	# 3. 24 骨膜腐翼：无血挂2血 / 耗半数血层回血并催主臂 / 等血镰0.4s
	var c24 := Circuit.new([0, -1, -1, -1, 24, -1], true, false)
	c24.targets[0].blood = 0
	c24.targets[1].blood = 0
	c24.perform(4, c24.root_event(4))
	expect(c24.targets[0].blood == 2 and c24.targets[1].blood == 2, "24 rot wings applies 2 blood when enemies have none")
	c24.targets[0].blood = 6
	c24.targets[1].blood = 4
	c24.hp = 80
	c24.cd[0] = 300
	c24.perform(4, c24.root_event(4))
	c24.resolve()
	expect(c24.targets[0].blood == 3 and c24.targets[1].blood == 2, "24 rot wings consumes half blood rounded up")
	expect(c24.hp == 85, "24 rot wings heals 5%% for 5 consumed blood (hp=%d)" % c24.hp)
	expect(c24.cd[0] == 150, "24 rot wings reduces main arm CD by 1.5s when >=5 blood consumed (cd0=%d)" % c24.cd[0])
	# 等血镰收割测试
	var c24_wait := Circuit.new([1, -1, -1, -1, 24, -1], true, false)
	c24_wait.targets[0].blood = 6
	c24_wait.cd[0] = 20
	c24_wait.cd[4] = 0
	expect(c24_wait._should_wait_slot(4), "24 rot wings waits up to 0.4s for blood sickle reap")

	# 4. 59 翻壳蟹背：格挡减伤12并反掷 / 落空滚击前排
	var c59 := Circuit.new([-1, -1, -1, -1, 59, -1], false, false)
	c59.perform(4, c59.root_event(4))
	c59.targets[0].shell = 100
	var hp_before: int = c59.hp
	var t0_before: int = c59.targets[0].hp
	c59.take_player_damage(20.0, false, 1.0, false)
	expect(hp_before - c59.hp == 8, "59 crab shell mitigates 12 direct dmg (loss=%d)" % (hp_before - c59.hp))
	expect(t0_before - c59.targets[0].hp == 16 and c59.targets[0].shell == 84, "59 crab shell counters for 16 dmg / 16 force")
	# 到期落空滚击
	var c59_exp := Circuit.new([-1, -1, -1, -1, 59, -1], false, false)
	c59_exp.targets[0].row = 0
	c59_exp.perform(4, c59_exp.root_event(4))
	var e0_b: int = c59_exp.targets[0].hp
	c59_exp.clock += 301
	c59_exp._step_reactions_and_emergencies()
	expect(e0_b - c59_exp.targets[0].hp == 12, "59 crab shell rolls front row for 12 dmg on timeout")

	# 5. 46 肋骨炮膛 + 39 回旋齿轮锯（实体弹每招只触发一次！）
	var c46_39 := Circuit.new([39, -1, 46, -1, -1, -1], true, false)
	expect(c46_39.slot_trigger(0) == "passive" and not c46_39.ready(0), "39 boomerang saw is pure passive")
	c46_39.cd[2] = 0
	c46_39.last[2] = -100
	for _t in 120:
		c46_39.tick()
	expect(c46_39.stats[2][Circuit.NORMAL] == 1, "46 rib cannon fired once")
	expect(c46_39.stats[0][Circuit.NORMAL] == 1, "39 boomerang saw triggered EXACTLY ONCE on 6 bone projectiles (got %d)" % c46_39.stats[0][Circuit.NORMAL])
	# 单体收束 32 伤 20 韧
	var c46_solo := Circuit.new([-1, -1, 46, -1, -1, -1], false, false)
	c46_solo.targets[1].hp = 0
	c46_solo.targets[0].shell = 100
	var s0_hp: int = c46_solo.targets[0].hp
	c46_solo.perform(2, c46_solo.root_event(2))
	for _t in 40:
		c46_solo.clock += 1
		c46_solo.impacts()
	expect(s0_hp - c46_solo.targets[0].hp == 32 and c46_solo.targets[0].shell == 80, "46 rib cannon solo converges to 32 dmg / 20 force")

	# 6. 39 无弹源 3 招回切 + 零主动反卡死应急短钳
	var c39_fb := Circuit.new([39, -1, -1, -1, -1, 8], false, false)
	for _k in 3:
		c39_fb.perform(5, c39_fb.root_event(5))
	expect(c39_fb.stats[0][Circuit.NORMAL] == 1, "39 boomerang saw fallback triggers after 3 natural attacks without projectile ally")
	var c39_solo := Circuit.new([39, -1, -1, -1, -1, -1], false, false)
	c39_solo.targets[0].hp = 40
	c39_solo.targets[1].hp = 0
	c39_solo.next_hit = 99999
	for _t in 1300:
		c39_solo.tick()
	expect(c39_solo.targets[0].hp == 0 and c39_solo.pressure == 0, "emergency claw defeats enemy when only passive 39 equipped, with 0 pressure")

	# 7. 51 听潮耳冠：开场就绪、截停 0.5s 读条延后 0.45s、不充压、无条 1.5s 短鸣
	var c51 := Circuit.new([0, -1, -1, 51, -1, -1], true, false)
	expect(c51.cd[3] == 0, "51 ear crown starts ready")
	c51.next_hit = 40
	c51.clock = 1
	c51._step_reactions_and_emergencies()
	expect(c51.stats[3][Circuit.NORMAL] == 1 and c51.next_hit == 85 and c51.cd[3] == 360 and c51.pressure == 0,
		"51 ear crown intercepts <=0.5s cast, delays +0.45s, sets 3.6s CD, 0 pressure")
	var c51_chirp := Circuit.new([0, -1, -1, 51, -1, -1], true, false)
	c51_chirp.next_hit = 9999
	c51_chirp.targets[0].shell = 100
	for _t in 160:
		c51_chirp.clock += 1
		c51_chirp._step_reactions_and_emergencies()
	expect(c51_chirp.stats[3][Circuit.NORMAL] == 1 and c51_chirp.targets[0].shell == 86, "51 ear crown short-chirps after 1.5s wait for 14 force")

	# 8. 触媒发放、章节研究奖励(46 肋骨炮膛)去重、虫兽体架解锁、E 房 130 血上限修复
	var lab := Lab.new(SAVE_PATH, true)
	lab.data.genes["0"] = true # 螳螂前镰 -> 01
	lab.data.genes["1"] = true # 清理蟹背甲 -> 59
	expect(lab.skeleton_preview_allowed("crawler"), "crawler preview unlocked after 2 insect genes")
	expect(not lab.skeleton_unlocked("crawler"), "crawler save locked before reef boss win")
	lab.data.boss_wins = 1
	expect(not lab.skeleton_unlocked("crawler"), "tutorial does not count as reef clear")
	lab.data.bell_unlocked = true
	expect(lab.skeleton_unlocked("crawler"), "crawler unlocked after reef boss win + 2 insect genes")
	var granted := lab.grant_segment_catalysts("reef", 1)
	expect(int(granted.get("blood_crystal", 0)) == 1 and int(granted.get("rot_gland", 0)) == 1, "reef normal grants 2 catalysts (1 blood_crystal + 1 rot_gland)")
	var claimed := lab.check_research_rewards()
	expect(46 in claimed, "research reward grants 46 rib cannon after reef clear + 01 & 59 genes")
	var claimed2 := lab.check_research_rewards()
	expect(claimed2.is_empty(), "research reward deduped on second check")
	# E 房 130 血上限修复验证
	lab.data.gene_seeds["frame"] = "seed_ossmodula"
	var run := Run.new(lab)
	run.r.hp = 115
	run.start_room("E")
	expect(int(run.r.hp) == 130, "E room heals ossmodula up to 130 instead of clamping to 100 (got %d)" % int(run.r.hp))

	_cleanup()
	print("BATCH1A_TESTS: passed=%d failed=%d" % [checks - fails, fails])
	quit(0 if fails == 0 else 1)
