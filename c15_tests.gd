extends SceneTree
# Phase C1.5 专项无头回归测试：分层护膜、6减益/5增益、超频/麻痹、循环韧性、5席多技能、阵营变体与基因种子。
const WardLayers = preload("res://ward_layers.gd")
const Circuit = preload("res://circuit.gd")
const Fight = preload("res://reef_fight.gd")
const Lab = preload("res://lab_data.gd")

var checks := 0
var fails := 0

func expect(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		push_error("FAIL: " + msg)

func _init():
	run.call_deferred()

func run():
	# 1. 分层护膜账本：优先消耗最快到期层、150% 总上限、同源 2x 上限、多层减伤取 max
	var led := []
	var r1 := WardLayers.add(led, 30.0, 100.0, 0, "perm", 0, 0.10, true, 1.5)
	var r2 := WardLayers.add(led, 20.0, 100.0, 0, "temp", 200, 0.25, true, 1.5)
	expect(is_equal_approx(r1.added, 30.0) and is_equal_approx(r2.added, 20.0), "双层护膜入账正确")
	expect(is_equal_approx(WardLayers.guard_dr(led, 50), 0.25), "多层减伤取最高而非相加")
	var c1 := WardLayers.consume(led, 25.0, 50)
	expect(is_equal_approx(c1.absorbed, 25.0) and "temp" in c1.broken_sources, "优先消耗最快到期的临时盾")
	expect(is_equal_approx(WardLayers.total(led, 50), 25.0), "剩余永久护膜 25")
	var r3 := WardLayers.add(led, 200.0, 100.0, 50, "huge", 0, 0.0, false, 1.5)
	expect(is_equal_approx(WardLayers.total(led, 50), 150.0) and r3.overflow > 70.0, "总护膜严格封顶 150% 并返回溢出量")

	# 2. 锯盾数值护膜（超额伤害穿膜扣血）与蜕壳 75% 高额次挡（不防多段）
	var sim := Circuit.new(Circuit.FIRE, false, false, 0, 0, false)
	sim.perform(1, sim.root_event())
	expect(sim.ward >= 14.9, "锯盾施放产生数值护膜")
	var dmg_res := sim.take_player_damage(30.0, false, 1.0, false)
	expect(dmg_res.hp_loss > 0 and sim.hp < 100, "超额重击可击穿数值护膜并扣除生命")
	sim.hp = 100
	WardLayers.clear(sim.ward_ledger)
	sim.ward = 0.0
	sim.molt_stacks = 1
	var m_single := sim.take_player_damage(20.0, false, 1.0, false)
	expect(m_single.hp_loss == 5 and sim.molt_stacks == 0, "蜕壳对单发直伤减免 75%")
	sim.molt_stacks = 1
	var m_multi := sim.take_player_damage(8.0, true, 1.0, false)
	expect(m_multi.hp_loss == 8 and sim.molt_stacks == 1, "多段攻击绕过单次蜕壳")

	# 3. 统一状态：孢蚀死亡传染 + 麻痹 5 层神经痉挛 + 毒火爆燃跨系共鸣 + 超频加速
	var st_sim := Circuit.new(Circuit.FIRE, true, false, 0, 0, true)
	st_sim.apply_status(1, "blight", 4)
	st_sim.hit(1, 500, 0)
	expect(int(st_sim.targets[0].blight) >= 2, "带孢蚀目标死亡向邻排传染半数层数")
	st_sim.apply_status(0, "burn", 3)
	st_sim.apply_status(0, "blight", 3)
	var hp_before := int(st_sim.targets[0].hp)
	st_sim.boiler(st_sim.root_event())
	expect(int(st_sim.targets[0].blight) == 0 and int(st_sim.targets[0].hp) < hp_before - 40, "毒火爆燃提前引爆孢蚀")
	var next_before := int(st_sim.next_hit)
	st_sim.apply_status(0, "stasis", 5)
	expect(int(st_sim.targets[0].stasis) == 0 and int(st_sim.next_hit) == next_before + 120, "麻痹 5 层触发神经痉挛延迟读条")
	st_sim.grant_overclock(1.50, 200)
	var cd_before := int(st_sim.cd[0])
	for _k in 20:
		st_sim.tick()
	expect(cd_before - int(st_sim.cd[0]) >= 28, "超频 1.5x 确定性加速自然冷却")

	# 4. 阵营异化变体：黄铜修会血镰触发超频+灼烧，万巢母群血镰血月产卵
	var fx_brass := {0: {"part": 1, "branch": "", "branch5": "", "innate": "", "instinct": "", "faction_variant": "brass_order"}}
	var b_sim := Circuit.new(Circuit.BROOD, true, false, 0, 0, true, fx_brass)
	b_sim.slice_target(0, b_sim.root_event())
	expect(b_sim.targets[0].burn >= 1 and b_sim.clock < b_sim.overclock_end, "修会血镰附加灼烧并触发超频")
	var fx_hive := {0: {"part": 1, "branch": "", "branch5": "", "innate": "", "instinct": "", "faction_variant": "brood_hive"}}
	var h_sim := Circuit.new(Circuit.BROOD, true, false, 0, 0, true, fx_hive)
	h_sim.mark(0, false, 3)
	h_sim.slice_target(0, h_sim.root_event())
	expect(h_sim.eggs >= 1, "母群血镰达 5 层直接为母巢产卵")
	var nb_sim := Circuit.new([11, -1, -1, -1, -1, -1], true, false, 0, 0, true, {0: {"part": 11, "branch": "", "branch5": "", "innate": "", "instinct": "", "faction_variant": "brass_order"}})
	nb_sim.begin(0, Circuit.NORMAL, nb_sim.root_event(0))
	expect(nb_sim.targets[0].burn >= 1 and nb_sim.clock < nb_sim.overclock_end, "非血镰器官修会变体自然出手生效")
	var nh_sim := Circuit.new([11, -1, -1, -1, -1, -1], true, false, 0, 0, true, {0: {"part": 11, "branch": "", "branch5": "", "innate": "", "instinct": "", "faction_variant": "heretic_lab"}})
	var nh_hp0: int = int(nh_sim.hp)
	nh_sim.begin(0, Circuit.NORMAL, nh_sim.root_event(0))
	expect(nh_sim.hp < nh_hp0 and nh_sim.frenzy == 2 and float(nh_sim.targets[0].get("brand_hex", 0.0)) > 0.0, "非血镰器官渎神变体自然出手生效")
	var nd_sim := Circuit.new(Circuit.BROOD, true, false, 0, 0, true, {0: {"part": 1, "branch": "", "branch5": "", "innate": "", "instinct": "", "faction_variant": "heretic_lab"}})
	var nd_ctx = nd_sim.root_event(0)
	nd_sim.begin(0, Circuit.NORMAL, nd_ctx)
	nd_sim.perform(0, nd_ctx)
	expect(nd_sim.frenzy == 2, "血镰完整自然出手不重复触发渎神变体")
	var nv_sim := Circuit.new([11, -1, -1, -1, -1, -1], true, false, 0, 0, true, {0: {"part": 11, "branch": "", "branch5": "", "innate": "", "instinct": "", "faction_variant": "brood_hive"}})
	nv_sim.targets[0].shell = 1
	nv_sim.hit(0, 10, 0, nv_sim.root_event(0), 10)
	expect(nv_sim.eggs >= 1, "母群异化任意器官破拆产卵")

	# 5. 基因种子：巨骸骨化 130 血/180% 膜上限、腐殖脓球受击爆破溅射孢蚀、黑铁甲壳 5 跳
	var g_sim := Circuit.new(Circuit.FIRE, true, false, 0, 0, true, {}, {"frame": "seed_ossmodula", "dermal": "seed_pustule_sac"})
	expect(g_sim.max_hp == 130 and is_equal_approx(g_sim.ward_cap_ratio, 1.8) and g_sim.pustules == 4, "巨骸骨化与腐殖脓球初始化正确")
	g_sim.take_player_damage(10.0)
	expect(g_sim.pustules == 3 and int(g_sim.targets[0].blight) >= 2, "受击自动爆破 1 颗脓球并向前排溅射孢蚀")
	var bc_sim := Circuit.new(Circuit.FIRE, true, false, 0, 0, true, {}, {"dermal": "seed_black_carapace"})
	expect(bc_sim.max_hops == 5 and is_equal_approx(bc_sim.ward_passive_dr, 0.12), "黑铁神经甲壳放宽管路至 5 跳并带 12% 护膜减伤")

	# 6. 5 席敌方编队 + 首领二阶段循环韧性 + 实验室走动长廊与 6 玻璃舱渲染无报错
	var f5 := Fight.new(Circuit.FIRE, true, true, 50, 0, true)
	f5.enter({"zone": "bell", "room": "G", "depth": 2, "hp": 100, "charge": 0, "ward": 0, "path": "B", "side": 4, "cool": []})
	expect(f5.creatures.size() == 5 and f5.targets.size() == 5, "骨钟加压精英房支持完整 5 席编队")
	var fb := Fight.new(Circuit.FIRE, true, true, 50, 0, true)
	fb.enter({"zone": "reef", "room": "H", "depth": 1, "hp": 100, "charge": 0, "ward": 0, "path": "B", "side": 4, "cool": []})
	fb.targets[0].shell = 1
	fb.hit(0, 10, 0)
	expect(fb.targets[0].shell == 0 and fb.targets[0].broken_end > fb.clock, "首领首次破拆进入破口期")
	for _t in 360:
		fb.tick()
	expect(int(fb.targets[0].shell_stage) == 2 and int(fb.targets[0].shell) > 0, "首领破口期后自动开启二阶段循环护体韧性")

	# 7. 基因种子存档与六席收藏馆独立保存
	var store := Lab.new("", false)
	store.data.boss_wins = 1
	store.data.genes["2"] = true
	expect(store.seed_unlocked("seed_ossmodula") and store.seed_unlocked("seed_pustule_sac"), "基因种子按首胜与基因登记解锁")
	expect(store.equip_gene_seed("seed_ossmodula") and store.equip_gene_seed("seed_pustule_sac"), "植入两枚基因种子")
	var uid := store.add_organ(0, "purple", "twin", "boss")
	store.equip(uid)
	store.collect_work(0)
	store.equip_gene_seed("", "frame")
	store.equip_gene_seed("", "dermal")
	expect(store.data.gene_seeds.frame == "" and store.wear_work(0) and store.data.gene_seeds.frame == "seed_ossmodula", "六席玻璃舱独立保存并还原基因种子")

	# 8. 基地长廊与 6 玻璃舱场景无报错切换
	var labscene = load("res://lab.tscn").instantiate()
	root.add_child(labscene)
	labscene.set_process(false)
	for tname in ["hub", "gallery", "seeds", "try", "bag"]:
		labscene.run_action("tab_" + tname)
		await process_frame
	labscene.queue_free()
	await process_frame

	print("Phase C1.5 tests: %d checks, %d failures" % [checks, fails])
	quit(fails)
