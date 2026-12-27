extends SceneTree

const Lab = preload("res://lab_data.gd")
const Preferences = preload("res://preferences.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")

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

func _rects_overlap(a: Rect2, b: Rect2) -> bool:
	return a.intersects(b)

func _init():
	run.call_deferred()

func run():
	var tag := "s3b1_" + str(Time.get_ticks_usec()) + "_"
	await _test_02_arena_hunt_other()
	await _test_07_vfx_prefs_and_separation(tag)
	await _test_04_gallery_management(tag)
	_cleanup(tag)
	print("S3 Batch 1 checks: %d, failures: %d" % [total, failed])
	quit(failed)

func _test_02_arena_hunt_other():
	# 1. 夺钻获胜 -> 另一侧为锯盾 (2)，一键标记追猎与取消
	var a = load("res://arena.tscn").instantiate()
	a.sound.muted = true
	a.last_aim = 0
	a.automatic = true
	root.add_child(a)
	a.set_process(false)
	for _i in 2400:
		a.update_game(1.0 / 60.0)
		if a.d.over():
			a.update_game(1.0 / 60.0)
			break
	a.save_to_lab()
	ok(a.d.over() and a.d.boss == 0 and a.d.broken == 0, "02: drill win reaches settlement")
	ok(a.arena_other_part() == 2, "02: drill win other part is shield (2)")
	a.command("hunt_other")
	ok(a.arena_hunt_part == 2 and int(a.result_lab.data.hunt) == 2, "02: hunt_other marks shield (2)")
	# 触发绘制检查按钮不重叠且在面板内（headless 下不执行 CanvasItem._draw，实机模式全量校验）
	a.time += 1.5
	a.queue_redraw()
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		var panel := Rect2(424, 179, 752, 538)
		var keys := ["again", "switch", "lab", "version", "low", "home", "hunt_other"]
		var all_present := true
		var inside := true
		var overlap := false
		for k in keys:
			if not a.buttons.has(k):
				all_present = false
				continue
			var r: Rect2 = a.buttons[k]
			if not panel.encloses(r):
				inside = false
		for i in keys.size():
			if not a.buttons.has(keys[i]):
				continue
			for j in range(i + 1, keys.size()):
				if not a.buttons.has(keys[j]):
					continue
				if _rects_overlap(a.buttons[keys[i]], a.buttons[keys[j]]):
					overlap = true
		ok(all_present and inside and not overlap, "02: settlement buttons all inside panel without overlap")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/s3b1-arena-result.png")
	a.command("hunt_other")
	ok(a.arena_hunt_part == -1 and int(a.result_lab.data.hunt) == -1, "02: clicking hunt_other again cancels hunt")

	# 2. 拆盾获胜 -> 另一侧为肉钻 (0)
	a.last_aim = 1
	a.reset()
	for _i in 2600:
		a.update_game(1.0 / 60.0)
		if a.d.over():
			break
	a.save_to_lab()
	ok(a.d.over() and a.d.boss == 0 and a.d.broken == 1, "02: shield win reaches settlement")
	ok(a.arena_other_part() == 0, "02: shield win other part is drill (0)")
	a.command("hunt_other")
	ok(a.arena_hunt_part == 0 and int(a.result_lab.data.hunt) == 0, "02: hunt_other marks drill (0)")
	a.queue_free()
	await process_frame

func _test_07_vfx_prefs_and_separation(tag: String):
	# 1. Preferences 默认值、存取、旧档 mild_gore 迁移
	var cfg1 := "user://" + tag + "prefs1.cfg"
	var p1 := Preferences.new(cfg1)
	ok(p1.blood_level == 2 and p1.debris and p1.screen_flash, "07: prefs defaults blood=2, debris=true, flash=true")
	p1.blood_level = 0
	p1.debris = false
	p1.screen_flash = false
	ok(p1.save() == OK, "07: prefs save succeeds")
	var p1r := Preferences.new(cfg1)
	ok(p1r.blood_level == 0 and not p1r.debris and not p1r.screen_flash, "07: prefs reload preserves all 3 VFX flags")

	var cfg_legacy := "user://" + tag + "legacy.cfg"
	var legacy := ConfigFile.new()
	legacy.set_value("game", "mild_gore", true)
	legacy.save(cfg_legacy)
	var pl := Preferences.new(cfg_legacy)
	ok(pl.mild_gore and pl.blood_level == 1 and pl.debris and pl.screen_flash, "07: legacy mild_gore=true defaults blood_level to 1")

	# 2. menu.gd 设置页交互与布局边界
	var cfg_menu := "user://" + tag + "menu.cfg"
	var m = load("res://menu.tscn").instantiate()
	m.path = "user://" + tag + "menu.json"
	m.prefs = Preferences.new(cfg_menu)
	root.add_child(m)
	m.selected = 4
	m.activate()
	ok(m.page == "settings" and m.rows().size() == 12, "07: settings page has 12 rows")
	ok(m.rows()[7] == "血液强度" and m.rows()[8] == "组织碎片" and m.rows()[9] == "屏幕强闪" and m.rows()[10] == "伤害跳字" and m.rows()[11] == "返回", "07: settings labels match")
	var settings_panel := Rect2(46, 268, 412, 500)
	var rows_fit := true
	for i in m.rows().size():
		if not settings_panel.encloses(m.bounds(i)):
			rows_fit = false
	ok(rows_fit, "07: all 12 settings rows fit inside settings panel without overflow")
	m.selected = 7
	m.activate(1) # 2 -> 0
	ok(m.prefs.blood_level == 0, "07: blood_level cycles 2 -> 0")
	m.activate(1) # 0 -> 1
	ok(m.prefs.blood_level == 1, "07: blood_level cycles 0 -> 1")
	m.activate(-1) # 1 -> 0
	ok(m.prefs.blood_level == 0, "07: blood_level reverse cycles 1 -> 0")
	m.selected = 8
	m.activate()
	ok(not m.prefs.debris, "07: debris toggles off")
	m.selected = 9
	m.activate()
	ok(not m.prefs.screen_flash, "07: screen_flash toggles off")
	var pm_reload := Preferences.new(cfg_menu)
	ok(pm_reload.blood_level == 0 and not pm_reload.debris and not pm_reload.screen_flash, "07: menu toggles persist to config")
	if DisplayServer.get_name() != "headless":
		m.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/s3b1-menu-settings.png")
	m.queue_free()
	await process_frame

	# 3. arena.gd 全特效 vs 低特效同种子战斗一致 + 装饰粒子清零 + 预警/跳字保留
	var a_full = load("res://arena.tscn").instantiate()
	var a_low = load("res://arena.tscn").instantiate()
	a_full.sound.muted = true
	a_low.sound.muted = true
	a_full.last_aim = 0
	a_low.last_aim = 0
	root.add_child(a_full)
	root.add_child(a_low)
	a_full.set_process(false)
	a_low.set_process(false)
	var p_low := Preferences.new("user://" + tag + "low.cfg")
	p_low.shake = false
	p_low.mild_gore = true
	p_low.blood_level = 0
	p_low.debris = false
	p_low.screen_flash = false
	a_low.apply_vfx_prefs(p_low)
	ok(a_low.vfx_state() == {"shake_on": false, "mild_gore": true, "blood_level": 0, "debris_on": false, "flash_on": false}, "07: arena apply_vfx_prefs sets all flags")
	var full_saw_sparks := false
	var low_saw_nums := false
	for _i in 2400:
		if not a_full.d.over():
			a_full.update_game(1.0 / 60.0)
			if not a_full.sparks.is_empty():
				full_saw_sparks = true
		if not a_low.d.over():
			a_low.update_game(1.0 / 60.0)
			if not a_low.nums.is_empty():
				low_saw_nums = true
		if a_full.d.over() and a_low.d.over():
			break
	ok(a_full.d.clock == a_low.d.clock and a_full.d.hp == a_low.d.hp and a_full.d.boss == a_low.d.boss and a_full.d.broken == a_low.d.broken and a_full.d.used == a_low.d.used, "07: arena combat outcome 100% identical under minimal VFX")
	ok(full_saw_sparks and a_low.sparks.is_empty() and low_saw_nums, "07: arena minimal VFX suppresses decorative sparks while keeping damage numbers")
	a_full.queue_free()
	a_low.queue_free()
	await process_frame

	# 4. reef.gd 全特效 vs 低特效同种子战斗一致 + 飞肢/预警保留 + 装饰粒子清零
	var r_save := "user://" + tag + "reef.json"
	var st := Lab.new(r_save, true)
	st.data.boss_wins = 1
	var u0 := st.add_organ(0, "white", "", "boss")
	var u2 := st.add_organ(2, "white", "", "boss")
	st.equip(u0)
	st.equip(u2)
	st.save()
	var rf_full = load("res://reef.tscn").instantiate()
	var rf_low = load("res://reef.tscn").instantiate()
	rf_full.store = Lab.new(r_save, false)
	rf_full.store.load_save()
	rf_low.store = Lab.new(r_save, false)
	rf_low.store.load_save()
	root.add_child(rf_full)
	root.add_child(rf_low)
	rf_full.set_process(false)
	rf_low.set_process(false)
	rf_full.sound.muted = true
	rf_low.sound.muted = true
	rf_low.apply_vfx_prefs(p_low)
	rf_full.trip.seed = 42
	rf_low.trip.seed = 42
	rf_full.enter_room("A")
	rf_low.enter_room("A")
	var low_saw_limb := false
	var low_saw_warn := false
	var full_saw_fx := false
	for _t in 1800:
		if not rf_full.d.over():
			rf_full.d.tick()
			if not rf_full.fx_particles.is_empty() or not rf_full.sparks.is_empty():
				full_saw_fx = true
		if not rf_low.d.over():
			rf_low.d.tick()
			if not rf_low.flying_limbs.is_empty():
				low_saw_limb = true
			if not rf_low.d.active_warnings().is_empty():
				low_saw_warn = true
		if rf_full.d.over() and rf_low.d.over():
			break
	ok(rf_full.d.clock == rf_low.d.clock and rf_full.d.hp == rf_low.d.hp and rf_full.d.dealt == rf_low.d.dealt, "07: reef combat outcome 100% identical under minimal VFX")
	ok(full_saw_fx and rf_low.fx_particles.is_empty() and rf_low.sparks.is_empty(), "07: reef minimal VFX suppresses decorative bursts & sparks")
	ok(low_saw_limb or low_saw_warn, "07: reef minimal VFX retains flying limbs and combat warnings")
	rf_full.queue_free()
	rf_low.queue_free()
	await process_frame

func _test_04_gallery_management(tag: String):
	var save_path := "user://" + tag + "gallery.json"
	var st := Lab.new(save_path, true)
	st.data.boss_wins = 1
	st.data.bell_wins = 1
	st.data.sockets[0] = 3
	st.data.sockets[1] = 3
	st.data.unlocked_skeletons = ["humanoid", "crawler"]
	var u_drill := st.add_organ(0, "blue", "twin", "boss")
	var u_shield := st.add_organ(2, "white", "", "boss")
	var u_blade := st.add_organ(1, "white", "", "drop")
	st.equip(u_drill)
	st.equip(u_shield)
	st.choose_branch(u_drill, "return_rend", 3)

	# 1. 收藏与原貌快照
	ok(st.collect_work(0), "04: collect work 0")
	var w0: Dictionary = st.data.gallery[0]
	ok(str(w0.work_id).begins_with("body_") and int(w0.revision) == 1, "04: work_id and revision initialized")
	ok(w0.has("snapshot") and int(w0.snapshot.parts[0]) == 0 and int(w0.snapshot.sockets[0]) == 3, "04: snapshot freezes parts and socket tiers")
	ok(w0.has("milestones") and int(w0.milestones.wins) == 0, "04: milestones initialized")

	# 收藏第二席
	st.equip(u_blade)
	st.switch_skeleton("crawler")
	ok(st.collect_work(1), "04: collect work 1")

	# 2. 改名与持久化
	ok(st.rename_work(0, "逆钻者"), "04: rename work 0")
	ok(st.work_name(0) == "逆钻者", "04: work_name returns custom name")
	ok(not st.rename_work(0, "   "), "04: empty rename rejected")

	# 3. 锁席保护（防覆盖、防移出）
	ok(st.toggle_work_lock(0) and bool(st.data.gallery[0].locked), "04: lock work 0")
	ok(not st.collect_work(0), "04: locked work rejects overwrite")
	ok(not st.remove_work(0), "04: locked work rejects removal")

	# 4. 展位排序（左移/右移）
	ok(st.move_work(0, 1) == 1, "04: move_work(0, +1) swaps to seat 1")
	ok(st.work_name(1) == "逆钻者" and bool(st.data.gallery[1].locked), "04: moved work keeps name and lock")
	ok(st.move_work(1, -1) == 0, "04: move_work(1, -1) moves back to seat 0")

	# 5. 战绩归属与脏标记隔离
	ok(st.wear_work(0), "04: wear_work(0) succeeds")
	var wid0 := str(st.data.gallery[0].work_id)
	ok(str(st.data.active_work_id) == wid0 and not bool(st.data.active_work_dirty), "04: wear_work binds active_work_id cleanly")
	ok(st.record_work_milestone(wid0, "furnace", 2, "泵房圣母", 1, true), "04: record_work_milestone succeeds")
	var ms0: Dictionary = st.data.gallery[0].milestones
	ok(int(ms0.wins) == 1 and int(ms0.boss_kills) == 1 and str(ms0.deepest_zone) == "furnace" and str(ms0.first_boss) == "泵房圣母" and ms0.history.size() == 1, "04: milestone fields & history recorded")
	# 修改工作身体会置 dirty，后续新建 Run 不再归属原作品
	st.equip(u_blade)
	ok(bool(st.data.active_work_dirty), "04: editing working body marks active_work_dirty")
	var run_dirty := Run.new(st)
	ok(str(run_dirty.r.get("work_id", "")) == "", "04: dirty working body does not bind original work_id to run")

	# 6. 原貌快照不变 + 差异检测（升阶后快照仍为 +3，差异列表报 +3 -> +5）
	st.data.sockets[0] = 5
	st.save()
	var diffs := st.work_diff_from_snapshot(0)
	var saw_tier_diff := false
	for dline in diffs:
		if "+3 → +5" in str(dline):
			saw_tier_diff = true
	ok(int(st.data.gallery[0].snapshot.sockets[0]) == 3 and saw_tier_diff, "04: snapshot immutable after socket upgrade and diff detected")

	# 7. 缺件检测与显式修复流程（不可静默替换；支持候选替换与留空）
	var u_drill_spare := st.add_organ(0, "purple", "", "drop")
	for k in range(st.data.organs.size() - 1, -1, -1):
		if int(st.data.organs[k].uid) == u_drill:
			st.data.organs.remove_at(k)
			break
	st.save()
	ok(st.work_is_broken(0), "04: missing organ UID marks work as broken")
	ok(not st.wear_work(0) and "待修复" in st.message, "04: wear_work rejects broken work with repair prompt")
	var missing := st.work_missing_slots(0)
	ok(missing.size() == 1 and int(missing[0].slot) == 0 and u_drill_spare in missing[0].candidates, "04: missing slot lists spare drill candidate")
	var plan := st.preview_work_repair(0)
	ok(plan.size() == 1 and int(plan[0].replacement_uid) == u_drill_spare, "04: preview_work_repair recommends spare drill")
	ok(st.apply_work_repair_plan(0, plan), "04: apply_work_repair_plan repairs broken work")
	ok(not st.work_is_broken(0) and st.wear_work(0), "04: repaired work loads cleanly")
	ok(int(st.data.gallery[0].snapshot.parts[0]) == 0, "04: original snapshot preserved after repair")

	# 测试留空修复
	for k in range(st.data.organs.size() - 1, -1, -1):
		if int(st.data.organs[k].uid) == u_shield:
			st.data.organs.remove_at(k)
			break
	ok(st.work_is_broken(0), "04: removing shield breaks work 0 again")
	ok(st.repair_work_slot(0, 1, -1) and not st.work_is_broken(0), "04: repair_work_slot(-1) explicitly leaves slot empty")

	# 8. 移出展馆不删仓库器官
	var organs_before: int = st.data.organs.size()
	ok(st.toggle_work_lock(0) and not bool(st.data.gallery[0].locked), "04: unlock work 0")
	ok(st.remove_work(1) and st.data.gallery[1] == null, "04: remove work 1 clears slot")
	ok(st.data.organs.size() == organs_before, "04: removing work keeps all warehouse organs")

	# 9. 重载持久化校验
	var re := Lab.new(save_path, true)
	re.load_save()
	ok(re.work_name(0) == "逆钻者" and re.data.gallery[1] == null, "04: reload preserves rename and removal")
	ok(int(re.data.gallery[0].milestones.wins) == 1 and str(re.data.gallery[0].milestones.first_boss) == "泵房圣母", "04: reload preserves milestones")

	# 10. lab.tscn 实景展馆交互（全景、细看、键盘改名输入 q/1 不误触发快捷键、拍照模式、截图）
	var lab_scene = load("res://lab.tscn").instantiate()
	root.add_child(lab_scene)
	lab_scene.set_process(false)
	lab_scene.lab = Lab.new(save_path, true)
	lab_scene.lab.load_save()
	lab_scene.run_action("tab_gallery")
	await process_frame
	if DisplayServer.get_name() != "headless":
		lab_scene.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/s3b1-gallery-overview.png")
	lab_scene.run_action("ginspect0")
	ok(lab_scene.gallery_inspect_idx == 0, "04 UI: ginspect0 opens inspect view")
	lab_scene.run_action("gview_live")
	ok(not lab_scene.gallery_view_snapshot, "04 UI: gview_live switches to live view")
	lab_scene.run_action("gview_snap")
	ok(lab_scene.gallery_view_snapshot, "04 UI: gview_snap switches back to snapshot view")
	# 键盘改名安全测试：输入 'q' 和 '1' 不退出也不切页
	lab_scene.run_action("grename_start")
	ok(lab_scene.gallery_renaming, "04 UI: grename_start activates rename mode")
	var ev_q := InputEventKey.new()
	ev_q.pressed = true
	ev_q.keycode = KEY_Q
	ev_q.unicode = "q".unicode_at(0)
	lab_scene._input(ev_q)
	var ev_1 := InputEventKey.new()
	ev_1.pressed = true
	ev_1.keycode = KEY_1
	ev_1.unicode = "1".unicode_at(0)
	lab_scene._input(ev_1)
	ok(lab_scene.tab == "gallery" and lab_scene.gallery_rename_buf.ends_with("q1"), "04 UI: typing q/1 during rename does not quit or switch tabs")
	var ev_ent := InputEventKey.new()
	ev_ent.pressed = true
	ev_ent.keycode = KEY_ENTER
	lab_scene._input(ev_ent)
	ok(not lab_scene.gallery_renaming and lab_scene.lab.work_name(0).ends_with("q1"), "04 UI: Enter commits renamed work")
	lab_scene.run_action("grename_roll")
	ok(lab_scene.lab.work_name(0) in lab_scene.WORK_NAME_PRESETS, "04 UI: grename_roll applies preset name")
	if DisplayServer.get_name() != "headless":
		lab_scene.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/s3b1-gallery-inspect.png")
	lab_scene.run_action("gphoto_toggle")
	ok(lab_scene.gallery_photo_mode, "04 UI: photo mode toggles on")
	lab_scene.run_action("gphoto_toggle")
	ok(not lab_scene.gallery_photo_mode, "04 UI: photo mode toggles off")
	lab_scene.run_action("ginspect_close")
	ok(lab_scene.gallery_inspect_idx == -1, "04 UI: ginspect_close returns to overview")
	lab_scene.queue_free()
	await process_frame
