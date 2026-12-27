extends SceneTree
# 第三节第四批专项回归：
# 1) 01 稀有个体本能（贪食/胆怯/护主/嗜燃）物种隔离、3段睁眼、自动锁定与实战实效
# 2) 01 诱变研究闭环（菌塔产出诱变酶 + 扣费/防重/解锁边界）
# 3) 01 进阶自动分解与手动分解全保护（唯一件/锁/在装/六席/稀有本能/变体/词缀/低于造价）
# 4) 01 离线培养补时（每3分钟+1、上限+60、保留target-1、幂等去重）
# 5) 01 编辑一根自改管路 links 从实验室到六席收藏到实战与 BenchCompare 完整路径
# 6) 实验室实机 UI（仓库分解条 + 活性槽稀有本能/诱变/自改管路与左侧躯体连线）

const Lab = preload("res://lab_data.gd")
const Circuit = preload("res://circuit.gd")
const Fight = preload("res://reef_fight.gd")
const Run = preload("res://reef_run.gd")
const BenchCompare = preload("res://bench_compare.gd")

var checks := 0
var failures := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: " + msg)

func _test_rare_instincts_and_mutagen():
	var path := "user://test_s3b4_rare.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".prev"))
	var store := Lab.new(path, true)
	store.data.boss_wins = 1
	var uid1 := store.add_organ(0, "blue", "", "drop")
	var uid2 := store.add_organ(0, "white", "", "drop")
	store.data.organs[0]["locked"] = false
	store.data.organs[1]["locked"] = false

	# 连胜 3 段解锁稀有个体本能
	ok(store.put_growth(uid1), "应可将器官放入活性槽")
	store.grow(true)
	store.grow(true)
	store.grow(true)
	var cands := store.growth_candidates()
	ok(cands.size() == 3, "连胜3段应有3个候选(暴躁/嫉妒/稀有), 实际=%s" % str(cands))
	var rare_k: String = str(cands[2])
	ok(Lab.is_rare_instinct(rare_k), "第3候选应为稀有个体本能: %s" % rare_k)
	ok(store.withdraw_growth(rare_k), "应成功固化稀有个体本能")
	var o1 := store.organ(uid1)
	var o2 := store.organ(uid2)
	ok(rare_k in store.organ_rare_instincts(o1), "o1 应持有稀有个体本能")
	ok(bool(o1.get("locked", false)), "获得稀有个体本能后应自动锁定")
	ok(str(o1.active_instinct) == rare_k, "固化后应自动启用该稀有本能")
	ok(rare_k not in store.species_instincts(0), "稀有本能绝不能污染物种共享池")
	ok(store.organ_rare_instincts(o2).is_empty(), "同种另一件器官不应共享稀有个体本能")
	ok(not store.set_instinct(uid2, rare_k), "同种另一件未持有该稀有本能时应拒绝切换")

	# 诱变研究闭环：未解锁菌塔前拒绝
	ok(not store.mutagen_unlocked(), "未解锁菌塔/熔炉首胜前诱变研究应锁定")
	ok(store.mutate_organ_instinct(uid2, 1) == "", "未解锁时诱变研究应拒绝")

	# 解锁菌塔后测试诱变酶与营养液边界
	store.data["spire_unlocked"] = true
	store.data["mutagen_enzyme"] = 0
	store.data.nutrition = 20
	ok(store.mutate_organ_instinct(uid2, 1) == "" and int(store.data.nutrition) == 20, "缺诱变酶应拒绝且零扣费")
	store.data["mutagen_enzyme"] = 2
	store.data.nutrition = 4
	ok(store.mutate_organ_instinct(uid2, 1) == "" and int(store.data["mutagen_enzyme"]) == 2, "缺营养液应拒绝且零扣费")
	store.data.nutrition = 40
	var picked := store.mutate_organ_instinct(uid2, 3)
	ok(Lab.is_rare_instinct(picked), "诱变研究应产出合法稀有个体本能")
	ok(int(store.data["mutagen_enzyme"]) == 1 and int(store.data.nutrition) == 32, "诱变应准确扣除 1 酶 + 8 营养")
	ok(bool(store.organ(uid2).get("locked", false)), "诱变赋予稀有本能后应自动锁定")

	# 集齐 4 条后应拒绝且零扣费
	store.data["mutagen_enzyme"] = 5
	store.data.nutrition = 50
	for i in 3:
		ok(store.mutate_organ_instinct(uid2, i) != "", "应可继续诱变出剩余稀有本能")
	var enz_before := int(store.data["mutagen_enzyme"])
	var nut_before := int(store.data.nutrition)
	ok(store.mutate_organ_instinct(uid2, 9) == "", "集齐 4 条稀有本能后应拒绝")
	ok(int(store.data["mutagen_enzyme"]) == enz_before and int(store.data.nutrition) == nut_before, "集齐后拒绝应零扣费")

	# 重载持久化校验
	var reloaded := Lab.new(path, true)
	reloaded.load_save()
	ok(rare_k in reloaded.organ_rare_instincts(reloaded.organ(uid1)), "重载后稀有个体本能应保留")
	ok(reloaded.organ_rare_instincts(reloaded.organ(uid2)).size() == 4, "重载后 4 条诱变本能应完整保留")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".prev"))

	# 菌塔 G/H 胜局稳定产出诱变酶
	var st_enz := Lab.new("", false)
	st_enz.data.boss_wins = 2
	st_enz.data.bell_unlocked = true
	st_enz.data.furnace_unlocked = true
	st_enz.data.spire_unlocked = true
	st_enz.data.dive_zone = "spire"
	var run_e := Run.new(st_enz)
	run_e.start_room("G")
	var f_g := Fight.new(Circuit.FIRE)
	f_g.enter(run_e.r)
	for u in f_g.targets:
		u.hp = 0
	run_e.settle(f_g)
	ok(int(st_enz.data.get("mutagen_enzyme", 0)) == 1, "菌塔精英 G 胜局应产出 1 诱变酶，实际=%d" % int(st_enz.data.get("mutagen_enzyme", 0)))
	run_e.start_room("H")
	var f_h := Fight.new(Circuit.FIRE)
	f_h.enter(run_e.r)
	for u in f_h.targets:
		u.hp = 0
	run_e.settle(f_h)
	ok(int(st_enz.data.get("mutagen_enzyme", 0)) == 3, "菌塔首领 H 胜局应再产出 2 诱变酶，实际=%d" % int(st_enz.data.get("mutagen_enzyme", 0)))

func _test_rare_instincts_combat():
	# 1. 贪食 glutton：3 杀触发追踪骨炮与躯干减 CD
	var fx_g := {0: {"part": 0, "tier": 0, "branch": "", "branch5": "", "branch8": "", "innate": "", "instinct": "glutton", "faction_variant": "wild", "relic_power": "", "relic_tier": 0, "sub_action": ""}}
	var c_g := Circuit.new(Circuit.FIRE, true, true, 0, 0, true, fx_g)
	c_g.targets.append(c_g.unit(10))
	c_g.targets.append(c_g.unit(10))
	c_g.targets.append(c_g.unit(10))
	c_g.targets[0].hp = 500
	c_g.targets[0].maximum = 500
	c_g.cd[2] = 400
	var g_notes: Array = []
	c_g.pulse.connect(func(k, _s, _t, _v, txt):
		if str(k) == "instinct": g_notes.append(str(txt))
	)
	c_g.hit(2, 50, 0)
	c_g.hit(3, 50, 0)
	c_g.hit(4, 50, 0)
	ok(g_notes.size() == 1 and g_notes[0].find("贪食") >= 0, "贪食本能 3 杀应触发追踪骨炮: %s" % str(g_notes))
	ok(c_g.targets[0].hp < 500 and c_g.cd[2] <= 300, "贪食骨炮应造成伤害并给躯干减 CD")

	# 2. 胆怯 timid：≤35% 触发 +1 蜕壳并延迟敌方读条（每波限 1 次）
	var fx_t := {1: {"part": 2, "tier": 0, "branch": "", "branch5": "", "branch8": "", "innate": "", "instinct": "timid", "faction_variant": "wild", "relic_power": "", "relic_tier": 0, "sub_action": ""}}
	var f_t := Fight.new(Circuit.FIRE, true, true, 0, 0, true, fx_t)
	f_t.enter({"zone": "reef", "room": "A", "depth": 1, "hp": 100, "charge": 0, "ward": 0.0, "path": "B", "side": 4, "cool": [], "seed": 42})
	f_t.targets[0]["windup"] = 100
	f_t.targets[0]["windup_max"] = 200
	f_t.take_player_damage(70.0)
	ok(f_t.timid_used and f_t.molt_stacks >= 1, "胆怯本能低血应触发并获得蜕壳")
	ok(int(f_t.targets[0].get("windup", 0)) >= 200, "胆怯本能应延迟敌方读条 1.2s")

	# 3. 护主 guardian：致命一击留 1 血、清空护膜、该槽本波停摆
	var fx_gu := {1: {"part": 2, "tier": 0, "branch": "", "branch5": "", "branch8": "", "innate": "", "instinct": "guardian", "faction_variant": "wild", "relic_power": "", "relic_tier": 0, "sub_action": ""}}
	var c_gu := Circuit.new(Circuit.FIRE, true, true, 0, 0, true, fx_gu)
	c_gu.hp = 20
	c_gu.add_ward(10.0, "test", 300, 0.0, false)
	c_gu.take_player_damage(999.0)
	ok(c_gu.hp == 1 and c_gu.ward <= 0.01, "护主本能应挡下致命伤留 1 血并清空护膜, hp=%d ward=%.1f" % [c_gu.hp, c_gu.ward])
	ok(c_gu.guardian_used and not c_gu.slot_active(1), "护主触发后对应槽位应本波停摆")

	# 4. 嗜燃 pyromaniac：锅炉引爆时自身 -0.8s CD 且自损 1%（非致死），受 6 次上限约束
	var fx_p := {0: {"part": 0, "tier": 0, "branch": "", "branch5": "", "branch8": "", "innate": "", "instinct": "pyromaniac", "faction_variant": "wild", "relic_power": "", "relic_tier": 0, "sub_action": ""}}
	var c_p := Circuit.new(Circuit.FIRE, true, true, 0, 0, true, fx_p)
	c_p.targets[0].hp = 5000
	c_p.targets[0].maximum = 5000
	c_p.targets[0].burn = 3
	c_p.cd[0] = 300
	var hp_pre: int = int(c_p.hp)
	c_p.boiler(null)
	ok(c_p.cd[0] == 220 and c_p.hp == hp_pre - 1, "嗜燃本能引爆应减 80cs CD 并自损 1 点血, cd=%d hp=%d" % [c_p.cd[0], c_p.hp])
	for _k in 8:
		c_p.targets[0].burn = 2
		c_p.cd[0] = 300
		c_p.boiler(null)
	ok(c_p.pyro_triggers_wave == 6, "嗜燃本能每波应受 6 次上限约束, actual=%d" % c_p.pyro_triggers_wave)

func _test_auto_salvage():
	var store := Lab.new("", false)
	store.data.nutrition = 10
	var u_keep := store.add_organ(0, "white", "", "drop")
	store.data.organs[0]["locked"] = false
	var u_dup_w := store.add_organ(0, "white", "", "drop")
	var u_dup_trait := store.add_organ(0, "white", "twin", "drop")
	var u_dup_blue := store.add_organ(0, "blue", "", "drop")
	var u_dup_purp := store.add_organ(0, "purple", "", "drop")
	var u_dup_var := store.add_organ(0, "white", "", "drop", "brass_order")
	var u_dup_lock := store.add_organ(0, "white", "", "drop")
	store.organ(u_dup_lock)["locked"] = true
	var u_dup_rare := store.add_organ(0, "white", "", "drop")
	store.organ(u_dup_rare)["rare_instincts"] = ["glutton"]
	var u_unique := store.add_organ(1, "white", "", "drop")
	var u_crafted := store.add_organ(0, "blue", "", "culture")
	store.equip(u_keep, 0)
	store.collect_work(0, 0)

	# 唯一件 / 锁定 / 在装 / 六席 / 稀有本能不可手动分解
	ok(store.salvage_organ(u_unique) == 0, "唯一件绝不可手动分解")
	ok(store.salvage_organ(u_dup_lock) == 0, "手动锁定件不可分解")
	ok(store.salvage_organ(u_keep) == 0, "已装配/六席引用件不可分解")
	ok(store.salvage_organ(u_dup_rare) == 0, "带稀有个体本能件不可分解")

	# 培养/合成件返还严格低于造价
	ok(store.salvage_yield_of(store.organ(u_crafted)) < Lab.CULTURE_COST, "培养产出分解返还应严格低于造价")

	# 默认策略（仅素白 + 留词缀）：只选出 u_dup_w
	var c1 := store.salvage_candidates()
	ok(c1.size() == 1 and int(c1[0].uid) == u_dup_w, "默认策略应仅选出无词缀素白冗余件, got=%s" % str(c1))

	# 切换白+蓝 + 不留词缀：选出 u_dup_w, u_dup_trait, u_dup_blue, u_crafted；保护紫装/变体/锁/稀有/唯一/在装
	store.set_auto_salvage_policy(true, "blue", false)
	var c2 := store.salvage_candidates()
	var c2_uids: Array = []
	for item in c2: c2_uids.append(int(item.uid))
	ok(u_dup_w in c2_uids and u_dup_trait in c2_uids and u_dup_blue in c2_uids and u_crafted in c2_uids, "白+蓝且含词缀应选出 4 件冗余: %s" % str(c2_uids))
	ok(u_dup_purp not in c2_uids and u_dup_var not in c2_uids and u_dup_lock not in c2_uids and u_dup_rare not in c2_uids and u_unique not in c2_uids and u_keep not in c2_uids, "受保护件绝不能进入自动分解清单")
	var res_a := store.run_auto_salvage()
	ok(int(res_a.count) == 4 and int(res_a.nutrition) == 2 + 2 + 4 + 2, "执行自动分解应准确清理 4 件并增加 10 营养, res=%s" % str(res_a))
	ok(not store.organ(u_unique).is_empty() and not store.organ(u_keep).is_empty(), "分解后唯一件与在装件必须仍在库")

	# 稀有个体本能件即使手动解锁，工坊提纯与混沌缝合也必须拦截且零扣费
	store.data.bell_wins = 1
	store.data["spire_unlocked"] = true
	store.add_catalyst("ember_slag", 2)
	store.add_catalyst("aberrant_fluid", 1)
	var u_r_extra1 := store.add_organ(0, "white", "", "drop")
	var u_r_extra2 := store.add_organ(0, "white", "", "drop")
	var u_r_other := store.add_organ(1, "white", "", "drop")
	ok(store.set_organ_lock(u_dup_rare, false), "手动解锁稀有个体本能件应成功")
	ok(store.is_organ_protected(u_dup_rare), "带稀有个体本能件即使手动解锁仍应受工坊保护")
	ok(store.purify_organs([u_dup_rare, u_r_extra1, u_r_extra2], "ember_slag") < 0 and store.catalyst_count("ember_slag") == 2, "带稀有本能件解锁后仍不可投入提纯且零扣费")
	ok(store.chaos_stitch([u_dup_rare, u_r_other], 7) < 0 and store.catalyst_count("aberrant_fluid") == 1, "带稀有本能件解锁后仍不可投入混沌缝合且零扣费")

	# 返航 finish() 自动分解闭环（开/关）
	var st_ret := Lab.new("", false)
	st_ret.data.nutrition = 5
	var r_u_base := st_ret.add_organ(0, "white", "", "drop")
	st_ret.organ(r_u_base)["locked"] = false
	var r_u_dup1 := st_ret.add_organ(0, "white", "", "drop")
	var r_u_dup2 := st_ret.add_organ(0, "blue", "", "drop")
	var r_u_lock := st_ret.add_organ(0, "white", "", "drop")
	st_ret.organ(r_u_lock)["locked"] = true
	var r_u_trait := st_ret.add_organ(0, "white", "twin", "drop")
	var r_u_uniq := st_ret.add_organ(2, "white", "", "drop")
	st_ret.equip(r_u_base, 0)
	st_ret.set_auto_salvage_policy(false, "blue", true)
	var run_off := Run.new(st_ret)
	run_off.r.phase = "bell"
	run_off.r.wins = 1
	run_off.r.amount = 12
	run_off.finish()
	ok(not st_ret.organ(r_u_dup1).is_empty() and not st_ret.organ(r_u_dup2).is_empty(), "返航自动分解关闭时不应清理冗余件")
	st_ret.set_auto_salvage_policy(true, "blue", true)
	var run_on := Run.new(st_ret)
	run_on.r.phase = "bell"
	run_on.r.wins = 1
	run_on.r.amount = 12
	run_on.finish()
	ok(st_ret.organ(r_u_dup1).is_empty() and st_ret.organ(r_u_dup2).is_empty(), "返航自动分解开启时应自动清理 2 件冗余(白+蓝)")
	ok(int(st_ret.data.nutrition) == 5 + 2 + 4, "返航自动分解应准确结算营养液 +6, actual=%d" % int(st_ret.data.nutrition))
	ok(not st_ret.organ(r_u_base).is_empty() and not st_ret.organ(r_u_lock).is_empty() and not st_ret.organ(r_u_trait).is_empty() and not st_ret.organ(r_u_uniq).is_empty(), "返航自动分解必须保留在装/锁定/留词缀/唯一件")
	ok("\n".join(st_ret.data.report).find("自动分解") >= 0, "返航战报应包含自动分解摘要: %s" % str(st_ret.data.report))

	# settle_pending() 自动分解闭环与幂等性
	var st_pend := Lab.new("", false)
	st_pend.data.nutrition = 0
	var p_base := st_pend.add_organ(0, "white", "", "drop")
	st_pend.organ(p_base)["locked"] = false
	var p_dup := st_pend.add_organ(0, "white", "", "drop")
	st_pend.equip(p_base, 0)
	st_pend.set_auto_salvage_policy(true, "white", true)
	st_pend.begin_dive()
	st_pend.record_dive_end(true)
	ok(st_pend.organ(p_dup).is_empty() and int(st_pend.data.nutrition) == 2, "settle_pending 开启自动分解时应清理冗余并+2营养")
	ok("\n".join(st_pend.data.report).find("自动分解") >= 0, "settle_pending 战报应包含自动分解摘要")
	var last_id: int = int(st_pend.data.expedition_serial)
	st_pend.data.pending = {"id": last_id, "kind": "circuit", "won": true, "broken": -1, "dive": true}
	st_pend.settle_pending()
	ok(int(st_pend.data.nutrition) == 2 and not st_pend.organ(p_base).is_empty(), "重复 settle_pending 应幂等且不误拆唯一在装件")

func _test_offline_catchup():
	var store := Lab.new("", false)
	store.data.nutrition = 50
	store.data.culture_tutorial_used = true
	store.data.genes["0"] = true
	var proj := store.start_culture("drill_sickle", null, "bleed", 42, "stable", 0)
	ok(not proj.is_empty(), "应成功开启培养项目")
	# 离线 60 分钟（3600s）-> +20 进度
	store.data["last_save_unix"] = 1000000
	var r1 := store.apply_offline_culture_catchup(1003600)
	ok(bool(r1.applied) and int(r1.added) == 20 and int(store.active_culture().progress) == 20, "离线 60 分钟应补时 +20 进度, r=%s" % str(r1))
	# 同一时间戳重调应幂等
	store.data["last_save_unix"] = 1000000
	var r_dup := store.apply_offline_culture_catchup(1003600)
	ok(not bool(r_dup.applied) and int(store.active_culture().progress) == 20, "同一时段重复补时应幂等不叠加")
	# 超长离线（10 小时 = 36000s）受 OFFLINE_MAX_BONUS=60 封顶
	store.data["last_save_unix"] = 2000000
	var r_cap := store.apply_offline_culture_catchup(2036000)
	ok(int(r_cap.added) == 60 and int(store.active_culture().progress) == 80, "超长离线应封顶 +60 进度, r=%s" % str(r_cap))
	# 临近成熟时保留最后 1 点待战后揭晓
	store.active_culture()["progress"] = 235
	store.data["last_save_unix"] = 3000000
	var r_end := store.apply_offline_culture_catchup(3036000)
	ok(int(r_end.added) == 4 and int(store.active_culture().progress) == 239, "离线补时应保留最后 1 点待战后揭晓(239/240), r=%s" % str(r_end))

func _test_custom_link_end_to_end():
	var path := "user://test_s3b4_link.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".prev"))
	var store := Lab.new(path, true)
	ok(not store.link_unlocked(), "未通骨钟前自改管路应锁定")
	ok(not store.set_custom_link(5, 0, "ignite"), "未解锁时设定自改管路应拒绝")
	store.data["furnace_unlocked"] = true
	ok(not store.set_custom_link(2, 2, "haste"), "起止同槽应拒绝")
	ok(store.set_custom_link(5, 0, "ignite"), "应成功设定下肢→主臂血燃催化管")
	# 六席收藏与重载保持 links
	var u0 := store.add_organ(0, "white", "", "drop")
	store.equip(u0, 0)
	store.collect_work(0, 0)
	var reloaded := Lab.new(path, true)
	reloaded.load_save()
	var cl := reloaded.custom_link()
	ok(int(cl.get("src", -1)) == 5 and int(cl.get("dst", -1)) == 0 and str(cl.get("kind", "")) == "ignite", "重载后自改管路应保留: %s" % str(cl))
	reloaded.clear_custom_link()
	ok(reloaded.custom_link().is_empty(), "恢复默认后 links 应清空")
	ok(reloaded.wear_work(0), "载入六席作品应恢复作品保存的自改管路")
	ok(int(reloaded.custom_link().get("src", -1)) == 5, "载入作品后自改管路应还原")

	# 实战验证：下肢出手触发自定义血燃催化管（不递归、发送 pipe 事件、给主臂减 CD 并挂灼烧）
	var f := Fight.new(Circuit.FIRE)
	f.enter({"zone": "reef", "room": "H", "depth": 1, "hp": 100, "charge": 0, "ward": 0.0, "path": "B", "side": 4, "cool": [], "seed": 42, "links": reloaded.custom_link()})
	var pipe_ev: Array = [0]
	f.pulse.connect(func(k, _s, _t, _v, txt):
		if str(k) == "pipe" and str(txt).find("自改管路") >= 0:
			pipe_ev[0] = int(pipe_ev[0]) + 1
	)
	for _t in 1200:
		if f.over(): break
		f.tick()
	ok(f.custom_link_triggers > 0 and int(pipe_ev[0]) > 0, "实战中自改管路应真实触发并产出 pipe 事件: triggers=%d ev=%d" % [f.custom_link_triggers, int(pipe_ev[0])])

	# BenchCompare 同步支持 custom_link
	var cmp_off := BenchCompare.run_compare(Circuit.FIRE, {}, 5, "boss", 12, "heart_embryo", {}, {}, 42, {})
	var cmp_on := BenchCompare.run_compare(Circuit.FIRE, {}, 5, "boss", 12, "heart_embryo", {}, {}, 42, reloaded.custom_link())
	ok(int(cmp_on.on.total_dealt) >= int(cmp_off.on.total_dealt), "BenchCompare 接入自改管路后应稳定运行且不报错")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".prev"))

func _test_lab_ui_and_screenshots():
	var packed := load("res://lab.tscn")
	var node = packed.instantiate()
	get_root().add_child(node)
	await process_frame
	node.lab = Lab.new("", false)
	node.lab.data.boss_wins = 2
	node.lab.data.bell_unlocked = true
	node.lab.data.bell_wins = 1
	node.lab.data.furnace_unlocked = true
	node.lab.data.spire_unlocked = true
	node.lab.data.nutrition = 45
	node.lab.data["mutagen_enzyme"] = 3
	var u0: int = int(node.lab.add_organ(0, "blue", "twin", "drop"))
	node.lab.organ(u0)["rare_instincts"] = ["glutton"]
	node.lab.organ(u0)["active_instinct"] = "glutton"
	node.lab.organ(u0)["locked"] = true
	var u_dup: int = int(node.lab.add_organ(0, "white", "", "drop"))
	var u2: int = int(node.lab.add_organ(2, "purple", "", "drop"))
	var u_alt: int = int(node.lab.add_organ(0, "white", "", "drop"))
	node.lab.equip(u0, 0)
	node.lab.equip(u2, 0)
	node.lab.equip(u_alt, 1)
	node.lab.collect_work(0, 0)
	node.lab.set_custom_link(5, 0, "ignite")
	node.pick = u0
	node.tab = "bag"
	node.queue_redraw()
	await process_frame
	await process_frame
	ok(node.buttons.has("salvage_one") and node.buttons.has("asalv_enabled") and node.buttons.has("asalv_rarity") and node.buttons.has("asalv_trait") and node.buttons.has("asalv_run"), "仓库页应渲染完整 5 键分解控制条")
	ok(node.buttons.has("bag_f_slot") and node.buttons.has("bag_f_rar") and node.buttons.has("bag_f_state") and node.buttons.has("bag_sort") and node.buttons.has("bag_f_reset"), "仓库页应渲染顶部筛选与排序控制条")
	# 标签完整性校验（已装/备装/六席/唯一/锁定/稀本）
	var counts_ui: Dictionary = node.lab.organ_counts()
	var tag_u0: String = node.where_used(u0, counts_ui)
	var tag_u2: String = node.where_used(u2, counts_ui)
	var tag_alt: String = node.where_used(u_alt, counts_ui)
	ok(tag_u0.find("已装") >= 0 and tag_u0.find("六席") >= 0, "在装且入六席件应标注已装与六席: %s" % tag_u0)
	ok(tag_u2.find("唯一") >= 0, "唯一件应标注唯一: %s" % tag_u2)
	ok(tag_alt.find("备装") >= 0, "备用预设在装件应标注备装: %s" % tag_alt)
	# 返航自动开关、筛选与排序交互校验
	node.run_action("asalv_enabled")
	ok(node.lab.auto_salvage_enabled(), "点击返航自动按钮应开启 auto_salvage.enabled")
	node.run_action("bag_f_state") # salvageable
	ok(node.filtered_bag_organs().size() == 1 and int(node.filtered_bag_organs()[0].uid) == u_dup, "状态筛选[可分解]应只保留冗余件 u_dup")
	node.run_action("bag_f_rar") # white
	node.run_action("bag_f_rar") # blue -> 0 matches (u_dup is white)
	ok(node.filtered_bag_organs().is_empty(), "组合筛选无匹配时应返回空数组且不报错")
	node.queue_redraw()
	await process_frame
	node.run_action("bag_f_reset")
	ok(node.filtered_bag_organs().size() == 4, "重置筛选应恢复全部 4 件标本")
	node.run_action("bag_sort") # newest
	node.run_action("bag_sort") # rarity
	ok(str(node.filtered_bag_organs()[0].rarity) == "purple", "按品质降序排序首件应为畸变紫")
	node.run_action("bag_f_reset")
	node.pick = u0
	node.queue_redraw()
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		var img1 := get_root().get_texture().get_image()
		if img1 != null:
			img1.save_png("res://build/s3b4-bag-salvage.png")
	node.tab = "active"
	node.queue_redraw()
	await process_frame
	await process_frame
	ok(node.buttons.has("mutagen_roll") and node.buttons.has("link_apply") and node.buttons.has("inst_glutton"), "活性槽页应渲染诱变研究、稀有本能与自改管路按钮")
	if DisplayServer.get_name() != "headless":
		var img2 := get_root().get_texture().get_image()
		if img2 != null:
			img2.save_png("res://build/s3b4-active-link.png")
	node.queue_free()
	await process_frame

func _init():
	call_deferred("_run")

func _run():
	_test_rare_instincts_and_mutagen()
	_test_rare_instincts_combat()
	_test_auto_salvage()
	_test_offline_catchup()
	_test_custom_link_end_to_end()
	await _test_lab_ui_and_screenshots()
	if failures == 0:
		print("S3_BATCH4_PASS checks=%d failures=0" % checks)
	else:
		print("S3_BATCH4_FAIL checks=%d failures=%d" % [checks, failures])
	quit(failures)
