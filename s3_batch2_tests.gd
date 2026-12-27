extends SceneTree

const Lab = preload("res://lab_data.gd")
const OrganGen = preload("res://organ_gen.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")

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
	var tag := "s3b2_" + str(Time.get_ticks_usec()) + "_"
	_test_05_six_recipes_and_fluid_probs(tag)
	_test_05_new_sub_actions_combat()
	await _test_03_fitting_and_ui(tag)
	_cleanup(tag)
	print("S3 Batch 2 checks: %d, failures: %d" % [total, failed])
	quit(failed)

func _test_05_six_recipes_and_fluid_probs(tag: String):
	var rids := OrganGen.recipe_ids()
	ok(rids.size() == 6, "05: OrganGen has all 6 formal recipes")
	for need in ["drill_stomach", "drill_sickle", "shield_crab", "drill_seeker", "tentacle_hive", "frog_mist"]:
		ok(need in rids and not OrganGen.recipe(need).is_empty(), "05: recipe %s registered" % need)

	# 1000 种子回退率与轮廓多样性覆盖全部 6 条配方
	var fallbacks := 0
	var seen := {}
	for rid in rids:
		seen[rid] = {}
	for i in 1000:
		var rid: String = rids[i % rids.size()]
		var g := OrganGen.roll_grade(rid, 70000 + i, false, i % 3)
		var app := OrganGen.generate(rid, 70000 + i, g, null, [])
		if bool(app.get("fallback", false)):
			fallbacks += 1
		seen[rid][str(app.get("jaw", ""))] = true
	ok(fallbacks < 10, "05: 6-recipe fallback rate < 1%% (%d/1000)" % fallbacks)
	for rid in rids:
		ok(seen[rid].size() >= 3, "05: recipe %s has >= 3 silhouettes (%d)" % [rid, seen[rid].size()])

	# 畸变液品级概率校验（教学恒定 100% 稳定；0/1/2 份梯度提升高档概率）
	var p_tut := OrganGen.grade_probabilities("drill_seeker", true, 2)
	ok(p_tut.size() == 1 and is_equal_approx(float(p_tut.stable), 1.0), "05: tutorial ignores fluid_doses and stays 100% stable")
	var p0 := OrganGen.grade_probabilities("drill_seeker", false, 0)
	var p1 := OrganGen.grade_probabilities("drill_seeker", false, 1)
	var p2 := OrganGen.grade_probabilities("drill_seeker", false, 2)
	ok(is_equal_approx(float(p0.stable), 0.65) and is_equal_approx(float(p0.miracle), 0.02), "05: 0 fluid preserves 65/25/8/2")
	ok(is_equal_approx(float(p1.aberrant), 0.22) and is_equal_approx(float(p1.miracle), 0.08), "05: 1 fluid shifts to 35/35/22/8")
	ok(is_equal_approx(float(p2.aberrant), 0.37) and is_equal_approx(float(p2.miracle), 0.18), "05: 2 fluid shifts to 15/30/37/18")
	var hi0 := 0
	var hi2 := 0
	for k in 1000:
		if OrganGen.roll_grade("drill_seeker", 9000 + k, false, 0) in ["aberrant", "miracle"]:
			hi0 += 1
		if OrganGen.roll_grade("drill_seeker", 9000 + k, false, 2) in ["aberrant", "miracle"]:
			hi2 += 1
	ok(hi2 > hi0 + 300, "05: 2 doses aberrant_fluid significantly increases aberrant+miracle rate (%d vs %d / 1000)" % [hi2, hi0])

	# 解锁条件、畸变液不足拒扣费、足额原子扣费与三新配方培养成熟入库
	var save_path := "user://" + tag + "culture.json"
	var st := Lab.new(save_path, true)
	st.data.boss_wins = 1
	st.data.culture_tutorial_used = true
	st.data.nutrition = 100
	ok(not st.recipe_unlocked("drill_seeker"), "05: drill_seeker locked before bell win / part 12")
	ok(not st.recipe_unlocked("tentacle_hive"), "05: tentacle_hive locked before gene 3")
	ok(not st.recipe_unlocked("frog_mist"), "05: frog_mist locked before gene 2")

	st.data.bell_wins = 1
	st.data.genes["2"] = true
	st.data.genes["3"] = true
	ok(st.recipe_unlocked("drill_seeker") and st.recipe_unlocked("tentacle_hive") and st.recipe_unlocked("frog_mist"), "05: all 3 new recipes unlock with proper progression/genes")

	# 畸变液不足拒绝且不扣营养液
	var rej := st.start_culture("drill_seeker", null, "burn", 101, "", 1)
	ok(rej.is_empty() and int(st.data.nutrition) == 100 and st.catalyst_count("aberrant_fluid") == 0, "05: insufficient aberrant_fluid rejects without deducting nutrition")

	# 注入 2 份畸变液成功开启并持久化
	st.add_catalyst("aberrant_fluid", 3)
	var p_seek := st.start_culture("drill_seeker", null, "burn", 202, "fine", 2)
	ok(not p_seek.is_empty() and int(p_seek.fluid_doses) == 2 and int(st.data.nutrition) == 80 and st.catalyst_count("aberrant_fluid") == 1, "05: start_culture with 2 aberrant_fluid deducts atomically")

	var re := Lab.new(save_path, true)
	re.load_save()
	ok(int(re.active_culture().get("fluid_doses", -1)) == 2, "05: fluid_doses persists across reload")

	# 推进并验证三条新配方全部成熟入库
	re.advance_culture("ev:s1", 240, true, {"burn": true}, 1)
	var u_seek := -1
	for o in re.data.organs:
		if str(o.get("recipe_id", "")) == "drill_seeker":
			u_seek = int(o.uid)
	ok(u_seek >= 0 and str(re.organ(u_seek).sub_action) == "seeker_curve", "05: drill_seeker matures with seeker_curve sub_action")

	var p_vine := re.start_culture("tentacle_hive", null, "", 303, "stable", 0)
	var p_mist := re.start_culture("frog_mist", null, "", 404, "stable", 0)
	ok(not p_vine.is_empty() and not p_mist.is_empty(), "05: 2 incubator slots run tentacle_hive and frog_mist concurrently")
	re.advance_culture("ev:vm1", 240, false)
	var has_vine := false
	var has_mist := false
	for o in re.data.organs:
		if str(o.get("recipe_id", "")) == "tentacle_hive" and str(o.get("sub_action", "")) == "missile_vine":
			has_vine = true
		if str(o.get("recipe_id", "")) == "frog_mist" and str(o.get("sub_action", "")) == "mist_leap":
			has_mist = true
	ok(has_vine and has_mist, "05: tentacle_hive and frog_mist mature with expected sub_actions")

func _test_05_new_sub_actions_combat():
	# 1. drill_seeker (seeker_curve + burn umbilical)
	var f_seek := Fight.new([0, 2, 4, 6, 7, 8])
	f_seek.effects = {0: {"part": 0, "branch": "", "innate": "", "instinct": "", "sub_action": "seeker_curve", "appearance": {"umbilical": "burn"}}}
	f_seek.enter({"zone": "reef", "room": "C", "depth": 1, "hp": 100, "charge": 0, "ward": 0.0, "path": "C", "side": 4, "cool": [], "seed": 42})
	for _t in 1800:
		f_seek.tick()
		if f_seek.over():
			break
	var saw_seeker := false
	for ev in f_seek.history:
		if "寻神钻" in str(ev):
			saw_seeker = true
			break
	ok(saw_seeker, "05 combat: drill_seeker seeker_curve triggers in ReefFight")

	# 2. tentacle_hive (missile_vine + next main-arm empower)
	var f_vine := Fight.new([0, 3, 4, 6, 7, 8])
	f_vine.effects = {1: {"part": 3, "branch": "", "innate": "", "instinct": "", "sub_action": "missile_vine", "appearance": {}}}
	f_vine.enter({"zone": "reef", "room": "H", "depth": 1, "hp": 100, "charge": 0, "ward": 0.0, "path": "B", "side": 4, "cool": [], "seed": 42})
	for _t in 2200:
		f_vine.tick()
		if f_vine.over():
			break
	var saw_vine := false
	var saw_emp := false
	for ev in f_vine.history:
		if "追猎导弹藤" in str(ev):
			saw_vine = true
		if "导弹藤蓄锋" in str(ev):
			saw_emp = true
	ok(saw_vine and saw_emp, "05 combat: tentacle_hive triggers missile_vine and empowers next main arm")

	# 3. frog_mist (mist_leap applies blight & weak across row)
	var f_mist := Fight.new([0, 2, 4, 6, 7, 9])
	f_mist.effects = {5: {"part": 9, "branch": "", "innate": "", "instinct": "", "sub_action": "mist_leap", "appearance": {}}}
	f_mist.enter({"zone": "reef", "room": "B", "depth": 1, "hp": 100, "charge": 0, "ward": 0.0, "path": "B", "side": 4, "cool": [], "seed": 42})
	for _t in 1800:
		f_mist.tick()
		if f_mist.over():
			break
	var saw_mist := false
	for ev in f_mist.history:
		if "雾囊跳足" in str(ev):
			saw_mist = true
			break
	ok(saw_mist, "05 combat: frog_mist mist_leap triggers in ReefFight")

func _test_03_fitting_and_ui(tag: String):
	var save_path := "user://" + tag + "fit.json"
	var st := Lab.new(save_path, true)
	st.data.boss_wins = 1
	st.data.bell_unlocked = true
	st.data.bell_wins = 1
	st.data.furnace_unlocked = true
	st.data.culture_tutorial_used = true
	st.data.nutrition = 60
	st.data.genes = {"0": true, "1": true, "2": true, "3": true}
	st.add_catalyst("aberrant_fluid", 2)
	var u_chainsaw := st.add_organ(10, "blue", "", "drop")
	var u_shield := st.add_organ(2, "white", "", "boss")
	st.equip(u_chainsaw)
	st.equip(u_shield)
	st.save()

	# fitting_only 保持基础小池；正式实验室扩展纳入已持有/已开放章节件且已持有排前面
	var base_only := st.fitting_parts_for_slot(0, [0, 1, -1], true)
	var expanded := st.fitting_parts_for_slot(0, [0, 1, -1], false)
	ok(base_only == [0, 1, -1], "03: fitting_only keeps base 10-organ pool")
	ok(expanded.size() > 3 and int(expanded[0]) == 10 and 11 in expanded and -1 in expanded, "03: lab fitting expands with owned (10 first) and unlocked chapter parts (11)")

	# lab.tscn 实景交互与隔离验证 + OpenGL 截图
	var lab_scene = load("res://lab.tscn").instantiate()
	root.add_child(lab_scene)
	lab_scene.set_process(false)
	lab_scene.lab = Lab.new(save_path, true)
	lab_scene.lab.load_save()

	# 1) 培养台 6 配方 + 畸变液调节 UI
	lab_scene.run_action("tab_culture")
	lab_scene.run_action("crec_drill_seeker")
	lab_scene.run_action("cfluid_2")
	ok(lab_scene.culture_recipe == "drill_seeker" and lab_scene.culture_fluid == 2, "05 UI: select drill_seeker and +2 aberrant_fluid")
	if DisplayServer.get_name() != "headless":
		lab_scene.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/s3b2-culture-ui.png")

	# 2) 扩展自由试穿：翻页、换件、临时切体架不改写正式存档
	var orig_skel: String = str(lab_scene.lab.current_skeleton())
	var orig_slot0: int = int(lab_scene.lab.slot_uid(int(lab_scene.lab.data.active_preset), 0))
	lab_scene.run_action("try")
	lab_scene.run_action("fit_snext_0")
	ok(int(lab_scene.fit_slot_pages[0]) == 1, "03 UI: fit_snext_0 advances slot 0 page")
	lab_scene.run_action("fit_0_11")
	lab_scene.run_action("fit_skel_crawler")
	ok(int(lab_scene.trial[0]) == 11 and lab_scene.displayed_skeleton() == "crawler", "03 UI: trial equips unlocked part 11 and previews crawler skeleton")
	ok(lab_scene.lab.current_skeleton() == orig_skel and lab_scene.lab.slot_uid(int(lab_scene.lab.data.active_preset), 0) == orig_slot0, "03 UI: trial never mutates saved skeleton or formal equipped organ")
	if DisplayServer.get_name() != "headless":
		lab_scene.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/s3b2-fitting-ui.png")
	lab_scene.run_action("done")
	ok(lab_scene.displayed_skeleton() == orig_skel and lab_scene.trial.is_empty(), "03 UI: done restores original skeleton and clears trial")
	lab_scene.queue_free()
	await process_frame
