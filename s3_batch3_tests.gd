extends SceneTree

const Lab = preload("res://lab_data.gd")
const Circuit = preload("res://circuit.gd")
const Fight = preload("res://reef_fight.gd")
const BenchCompare = preload("res://bench_compare.gd")

var total := 0
var failed := 0

func ok(cond: bool, label: String):
	total += 1
	if not cond:
		failed += 1
		printerr("FAIL: ", label)

func _cleanup(prefix: String):
	var dir := DirAccess.open("user://")
	if dir == null:
		return
	for f in dir.get_files():
		if f.begins_with(prefix):
			dir.remove(f)

func _init():
	run.call_deferred()

func run():
	var tag := "s3b3_" + str(Time.get_ticks_usec()) + "_"
	_test_08_max_hp_and_low_hp_boundaries()
	_test_08_stagger_and_regen_same_frame()
	_test_17_anatomy_map_and_codex_jump(tag)
	_test_17_bench_compare_12_45()
	await _test_lab_ui_and_shots(tag)
	_cleanup(tag)
	print("S3 Batch 3 checks: %d, failures: %d" % [total, failed])
	quit(failed)

func _test_08_max_hp_and_low_hp_boundaries():
	# 1. 三组最大生命（85 / 100 / 130）：护膜上限、圣膏上限与低血阈值精准翻转
	var cases := [
		{"seed": "seed_chitin_limb", "max_hp": 85, "ward_cap": 127.5, "ichor_cap": 51.0, "frenzy_at": 25, "gland_at": 21, "molt_at": 29},
		{"seed": "", "max_hp": 100, "ward_cap": 150.0, "ichor_cap": 60.0, "frenzy_at": 30, "gland_at": 25, "molt_at": 35},
		{"seed": "seed_ossmodula", "max_hp": 130, "ward_cap": 234.0, "ichor_cap": 78.0, "frenzy_at": 39, "gland_at": 32, "molt_at": 45},
	]
	for cs in cases:
		var seeds := {"frame": str(cs.seed), "dermal": "", "gland": "seed_furnace_gland"}
		var c := Circuit.new(Circuit.FIRE, true, true, 0, 0, true, {}, seeds, "heart_frenzy")
		c.active_mutations = ["mut_molt_reflex"]
		c.ichor_enabled = true
		ok(c.max_hp == int(cs.max_hp), "08: max_hp matches %d" % int(cs.max_hp))
		c.add_ward(999.0, "test_cap", 400, 0.0, false)
		ok(is_equal_approx(c.ward, float(cs.ward_cap)), "08: ward cap for max_hp=%d is %.1f (got %.1f)" % [int(cs.max_hp), float(cs.ward_cap), c.ward])
		c.add_ichor(999.0)
		ok(c.ichor <= float(cs.ichor_cap) + 0.01, "08: ichor cap respected for max_hp=%d" % int(cs.max_hp))

		# 阈值 +1 不触发，阈值精确触发
		var c_above := Circuit.new(Circuit.FIRE, true, true, 0, 0, true, {}, seeds, "heart_frenzy")
		c_above.active_mutations = ["mut_molt_reflex"]
		c_above.hp = int(cs.frenzy_at) + 1
		c_above._check_low_hp_triggers()
		ok(not c_above.frenzy_heart_used, "08: heart_frenzy does NOT trigger at %d/%d" % [int(cs.frenzy_at) + 1, int(cs.max_hp)])
		c_above.hp = int(cs.frenzy_at)
		c_above._check_low_hp_triggers()
		ok(c_above.frenzy_heart_used, "08: heart_frenzy triggers at exact %d/%d" % [int(cs.frenzy_at), int(cs.max_hp)])

		# 同帧三重低血触发（<= 25% 一次触发 frenzy + furnace_gland + molt_reflex，不因回血漏触发）
		var c_tri := Circuit.new(Circuit.FIRE, true, true, 0, 0, true, {}, seeds, "heart_frenzy")
		c_tri.active_mutations = ["mut_molt_reflex"]
		c_tri.hp = int(cs.gland_at)
		c_tri._check_low_hp_triggers()
		ok(c_tri.frenzy_heart_used and c_tri.furnace_gland_used and c_tri.mut_molt_low_used, "08: same-frame triple low-HP triggers all fire at %d/%d" % [int(cs.gland_at), int(cs.max_hp)])

func _test_08_stagger_and_regen_same_frame():
	# 1. 普通/精英肉芽再生与失衡同帧：stagger_cd > 0 时暂停再生，失衡结束后才回甲
	var f1 := Fight.new(Circuit.FIRE)
	f1.enter({"zone": "reef", "room": "B", "depth": 1, "hp": 100, "charge": 0, "ward": 0.0, "path": "B", "side": 4, "cool": [], "seed": 42})
	var t0: Dictionary = f1.targets[0]
	t0.shell = 0
	t0["trait_regen_cd"] = 1
	t0["stagger_cd"] = 5
	t0["burn"] = 0
	t0["blight"] = 0
	f1.enemy_step()
	ok(int(t0.shell) == 0 and int(t0.trait_regen_cd) == 1 and int(t0.stagger_cd) == 4, "08: trait_regen_cd paused during stagger_cd > 0")
	t0["stagger_cd"] = 0
	f1.enemy_step()
	ok(int(t0.shell) > 0, "08: trait_regen_cd resumes and restores shell once stagger ends")

	# 2. 熔炉首领异化再生芽与失衡同帧：stagger_cd > 0 时暂停再生芽读条，失衡结束后长芽
	var f2 := Fight.new(Circuit.FIRE)
	f2.enter({"zone": "furnace", "room": "H", "depth": 1, "hp": 100, "charge": 0, "ward": 0.0, "path": "B", "side": 4, "cool": [], "seed": 42})
	f2.boss_regen_max = 100
	f2.boss_regen_tick = 99
	f2.boss_bud_active = false
	f2.boss_cauterize_end = 0
	f2.targets[0]["stagger_cd"] = 10
	f2.targets[0]["blight"] = 0
	f2.targets[0]["stasis"] = 0
	f2.clock = 10
	f2._step_boss_mechanics()
	ok(not f2.boss_bud_active and f2.boss_regen_tick == 99, "08: boss regen bud paused while staggered")
	f2.targets[0]["stagger_cd"] = 0
	f2._step_boss_mechanics()
	ok(f2.boss_bud_active and f2.boss_bud_shell > 0, "08: boss regen bud spawns once stagger ends")

func _test_17_anatomy_map_and_codex_jump(tag: String):
	var save_path := "user://" + tag + "map.json"
	var st := Lab.new(save_path, true)
	st.data.boss_wins = 1
	st.data.bell_unlocked = true
	var u1 := st.add_organ(1, "white", "", "drop")
	st.add_organ(0, "white", "", "boss")
	# 模拟消耗/移除 1 号实物，收集率仍保留首次获得记录
	for k in range(st.data.organs.size() - 1, -1, -1):
		if int(st.data.organs[k].uid) == u1:
			st.data.organs.remove_at(k)
			break
	st.save()
	var prog := st.zone_collection_progress("reef")
	ok(int(prog.collected) == 2 and int(prog.total) == 12, "17 §5.1: ever_owned_parts preserves collection count after item removal")

	# 图鉴直达已解锁章的可拆件（24 骨膜腐翼 -> bell）
	var j_ok := st.jump_to_part_source(24)
	ok(bool(j_ok.ok) and str(j_ok.mode) == "map" and str(st.data.dive_zone) == "bell" and int(st.data.hunt) == 24, "17 §5.1: jump_to_part_source switches to bell and marks hunt 24")

	# 切去不产目标的章触发错配提示
	st.set_dive_zone("reef")
	var mm := st.hunt_zone_mismatch()
	ok(bool(mm.mismatch) and str(mm.target_zone) == "bell" and bool(mm.can_switch), "17 §5.1: hunt_zone_mismatch detects hunt 24 in reef")

	# 蓝图缺前序登记时点击直达 -> 自动「去登记」前序可拆器官（14 腐肉鞭触缺 09/03）
	var j_bp := st.jump_to_part_source(14)
	ok(bool(j_bp.ok) and str(j_bp.mode) == "map" and int(j_bp.part) == 9 and int(st.data.hunt) == 9, "17 §5.1: blueprint missing req_genes routes to missing donor 09")

	# 未解锁章节器官（17 圣裁炽刃在 chamber）拒绝切换
	var prev_z := str(st.data.dive_zone)
	var j_lock := st.jump_to_part_source(17)
	ok(not bool(j_lock.ok) and str(st.data.dive_zone) == prev_z, "17 §5.1: locked chapter part refuses jump without changing zone")

	# 五章完整 12 件产物图鉴（均含 2 件研究奖励）+ 未完成研究奖励一键「去登记」路由
	for zc in ["reef", "bell", "furnace", "spire", "chamber"]:
		var codex_list: Array = st.chapter_codex_entries(zc)
		var res_cnt := 0
		for item in codex_list:
			if str(item.method) == "research":
				res_cnt += 1
		ok(codex_list.size() == 12 and res_cnt == 2, "17 §5.1: chapter %s codex has 12 items including 2 research (got %d/%d)" % [zc, codex_list.size(), res_cnt])
	var j_res46 := st.jump_to_part_source(46)
	ok(bool(j_res46.ok) and str(j_res46.mode) == "map" and int(j_res46.part) == 59 and int(st.data.hunt) == 59, "17 §5.1: uncompleted research 46 routes to missing donor 59")
	var j_res28 := st.jump_to_part_source(28)
	ok(bool(j_res28.ok) and str(j_res28.mode) == "culture", "17 §5.1: research 28 without completed culture routes to culture tab")

	# 缺触媒直达产区与未解锁产区阻断
	st.register_organ_gene(9)
	st.register_organ_gene(3)
	var bp_chk := st.can_craft_blueprint(14)
	ok(not bool(bp_chk.ok) and str(bp_chk.get("missing_catalyst", "")) == "rot_gland", "17 §5.1: blueprint 14 reports missing_catalyst rot_gland")
	st.set_dive_zone("bell")
	var j_cat_ok := st.jump_to_catalyst_source("rot_gland")
	ok(bool(j_cat_ok.ok) and str(j_cat_ok.zone) == "reef" and str(st.data.dive_zone) == "reef", "17 §5.1: jump_to_catalyst_source rot_gland switches to reef")
	var j_cat_lock := st.jump_to_catalyst_source("frost_core")
	ok(not bool(j_cat_lock.ok) and str(st.data.dive_zone) == "reef", "17 §5.1: locked catalyst frost_core refuses jump without changing zone")

	# 按当前检视章节检查错配（查看未解锁 chamber 时，肉渠追猎目标 59 应判定错配）
	var mm_reef := st.hunt_zone_mismatch("reef")
	var mm_cham := st.hunt_zone_mismatch("chamber")
	ok(not bool(mm_reef.mismatch) and bool(mm_cham.mismatch) and str(mm_cham.target_zone) == "reef", "17 §5.1: hunt_zone_mismatch respects inspected zone override")

func _test_17_bench_compare_12_45():
	# 1. 四场景 × 12/45s 确定性与不重复计伤恒等式校验
	for sc in ["boss", "squad", "volley", "pressure"]:
		for dur in [12, 45]:
			var r1 := BenchCompare.run_compare(Circuit.FIRE, {}, 0, sc, dur, "heart_embryo", {}, {}, 42)
			var r2 := BenchCompare.run_compare(Circuit.FIRE, {}, 0, sc, dur, "heart_embryo", {}, {}, 42)
			ok(JSON.stringify(r1) == JSON.stringify(r2), "17 §6.3: deterministic compare %s/%ds" % [sc, dur])
			var lhs := int(r1.net_total_dmg)
			var rhs := (int(r1.direct_dmg) - int(r1.off_direct_dmg)) + int(r1.team_boost_dmg)
			ok(lhs == rhs, "17 §6.3: non-double-counting identity holds for %s/%ds (%d == %d)" % [sc, dur, lhs, rhs])

	# 2. 56 镜面颅骨在「十发齐射」场景显著挡伤，在纯单体首领场景报失败原因诊断
	var mirror_parts := [0, 2, 4, 56, 7, 8]
	var rv := BenchCompare.run_compare(mirror_parts, {}, 3, "volley", 12, "heart_embryo", {}, {}, 42)
	ok(float(rv.blocked_delta) > 20.0, "17 §6.3: mirror skull (56) blocks volley projectiles (+%.1f)" % float(rv.blocked_delta))
	var rb := BenchCompare.run_compare(mirror_parts, {}, 3, "boss", 12, "heart_embryo", {}, {}, 42)
	ok(not (rb.fail_reasons as Array).is_empty(), "17 §6.3: mirror skull in non-volley scene reports diagnostic fail_reasons")

	# 3. 28 育婴背囊（进度型）与空槽给出准确诊断原因
	var r28 := BenchCompare.run_compare([0, 2, 4, 6, 28, 8], {}, 4, "boss", 12)
	var saw_prog := false
	for s in r28.fail_reasons:
		if "进度型" in str(s):
			saw_prog = true
	ok(saw_prog, "17 §6.3: progress organ (28) reports progress diagnostic reason")

func _test_lab_ui_and_shots(tag: String):
	var save_path := "user://" + tag + "ui.json"
	var st := Lab.new(save_path, true)
	st.data.boss_wins = 1
	st.data.bell_unlocked = true
	st.data.bell_wins = 1
	st.data.furnace_unlocked = true
	var u0 := st.add_organ(0, "blue", "", "boss")
	var u2 := st.add_organ(2, "white", "", "boss")
	var u56 := st.add_organ(56, "purple", "", "drop")
	st.equip(u0)
	st.equip(u2)
	st.equip(u56)
	st.mark_hunt(24)
	st.set_dive_zone("reef")
	st.save()

	var lab_scene = load("res://lab.tscn").instantiate()
	root.add_child(lab_scene)
	lab_scene.set_process(false)
	lab_scene.lab = Lab.new(save_path, true)
	lab_scene.lab.load_save()

	# 1. 解剖选图 UI 交互与截图（概览 + 12件产物图鉴）
	lab_scene.run_action("tab_map")
	ok(lab_scene.tab == "map" and lab_scene.map_inspect_zone == "reef", "17 UI: tab_map opens anatomy map at reef")
	lab_scene.queue_redraw()
	await process_frame
	await process_frame
	ok(lab_scene.buttons.has("map_toggle_codex") and lab_scene.buttons.has("map_fix_zone"), "17 UI: overview renders 12-item codex toggle and mismatch fix button")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/s3b3-anatomy-map.png")
	lab_scene.run_action("map_toggle_codex")
	lab_scene.queue_redraw()
	await process_frame
	await process_frame
	ok(lab_scene.map_view == "codex" and lab_scene.buttons.has("map_codex_next"), "17 UI: map_toggle_codex switches to 12-item codex view with pagination")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/s3b3-anatomy-codex.png")
	lab_scene.run_action("map_toggle_codex")
	lab_scene.run_action("map_fix_zone")
	ok(str(lab_scene.lab.data.dive_zone) == "bell" and lab_scene.map_inspect_zone == "bell", "17 UI: map_fix_zone jumps back to bell for hunt 24")
	# 工坊缺触媒一键直达产区按钮验证
	lab_scene.lab.register_organ_gene(9)
	lab_scene.lab.register_organ_gene(3)
	lab_scene.run_action("tab_forge")
	lab_scene.queue_redraw()
	await process_frame
	await process_frame
	ok(lab_scene.buttons.has("goto_cat_rot_gland"), "17 UI: forge blueprint renders goto_cat_rot_gland when missing rot_gland")
	lab_scene.run_action("goto_cat_rot_gland")
	ok(lab_scene.tab == "map" and str(lab_scene.lab.data.dive_zone) == "reef" and lab_scene.map_inspect_zone == "reef", "17 UI: goto_cat_rot_gland jumps to reef anatomy map")

	# 2. 靶场同装对照 UI 交互与截图（确认只读不改营养液/存档）
	var nut_before: int = int(lab_scene.lab.data.nutrition)
	lab_scene.run_action("tab_bench")
	lab_scene.run_action("bslot_3")
	lab_scene.run_action("bscen_volley")
	lab_scene.run_action("bdur_45")
	ok(lab_scene.tab == "bench" and lab_scene.bench_duration == 45 and not lab_scene.bench_result.is_empty(), "17 UI: tab_bench runs 45s volley compare")
	ok(int(lab_scene.lab.data.nutrition) == nut_before, "17 UI: bench compare is strictly read-only")
	if DisplayServer.get_name() != "headless":
		lab_scene.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/s3b3-bench-compare.png")
	lab_scene.queue_free()
	await process_frame
