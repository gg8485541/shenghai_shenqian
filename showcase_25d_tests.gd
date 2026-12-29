extends SceneTree
# godot_console --headless --audio-driver Dummy --script res://showcase_25d_tests.gd
# godot_console --audio-driver Dummy --script res://showcase_25d_tests.gd   (captures verification PNGs)

const LabData = preload("res://lab_data.gd")
const Registry = preload("res://organ_registry.gd")
const ArmWeapons = preload("res://arm_weapons.gd")
const OUT_DIR := "res://build/showcase_preview/"

var checks := 0
var fails := 0

func expect(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)

func _initialize():
	call_deferred("_run")

func _save_shot(name: String):
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(OUT_DIR + name + ".png")
	expect(err == OK, "save screenshot " + name)

func _run():
	var is_headless := DisplayServer.get_name() == "headless"
	if not is_headless:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
		root.size = Vector2i(1600, 900)

	# 1. 验证主菜单 F9 -> 第 0 项进入 showcase_25d，再 Esc 返回 menu
	var menu = load("res://menu.tscn").instantiate()
	menu.path = "user://showcase_menu_test_" + str(Time.get_ticks_usec()) + ".json"
	menu.prefs = menu.Preferences.new(menu.path + ".cfg")
	root.add_child(menu)
	current_scene = menu
	await process_frame
	var ev_f9 := InputEventKey.new()
	ev_f9.keycode = KEY_F9
	ev_f9.pressed = true
	menu._input(ev_f9)
	expect(menu.page == "dev" and menu.rows()[0] == "2.5D 角色试装测试台", "F9 dev menu row 0 is 2.5D showcase")
	menu.selected = 0
	menu.activate()
	await process_frame
	await process_frame
	expect(current_scene != null and current_scene.scene_file_path == "res://showcase_25d.tscn", "navigated to showcase_25d.tscn")
	var sc = current_scene
	sc.return_to_menu()
	await process_frame
	await process_frame
	expect(current_scene != null and current_scene.scene_file_path == "res://menu.tscn", "return_to_menu goes back to menu.tscn")
	current_scene.queue_free()
	await process_frame

	# 2. 独立实例化 showcase_25d 全面演练主角 / 首领 / 敌怪 / 背景 / 快捷键
	sc = load("res://showcase_25d.tscn").instantiate()
	root.add_child(sc)
	current_scene = sc
	await process_frame

	# Stage I is a preview skin. Model changes must preserve the six slots.
	sc.set_mode("diver")
	sc._ui.models.get_child(2).pressed.emit()
	expect(sc.hunter_active() and sc.hunter.textures.size()==21,"stage I layer set")
	expect(sc._build_diver_pose().hunter_knife,"starter knife")
	await _save_shot("hunter_start")
	sc.trigger_action("toggle_arm_state")
	expect(not sc._build_diver_pose().hunter_knife,"hide knife for empty hand")
	sc.trigger_action("toggle_arm_state")
	expect(sc.arm_detached and not sc._build_diver_pose().hunter_knife,"detach hunter arm")
	sc.apply_starter()
	var m:=InputEventKey.new()
	m.keycode=KEY_M
	m.pressed=true
	sc._unhandled_input(m)
	expect(not sc.use_hunter and sc.parts==[0,2,4,6,7,8],"M preserves loadout")
	sc._unhandled_input(m)
	expect(sc.hunter_active() and sc.parts==[0,2,4,6,7,8],"M restores hunter")
	await _save_shot("hunter_geared")
	for k in 3:
		sc.select_grip(k)
		var hp:Dictionary=sc._build_diver_pose()
		var hs:Dictionary=sc.diver.compute_pose(sc.parts,Vector2.ZERO,1.0,sc.sim_time,Vector2.RIGHT,hp,{})
		expect(hs.local_joints[0].is_equal_approx(hs.main_arm.grip),"hunter grip %d" % k)
		await _save_shot("hunter_grip%d" % k)
	sc.apply_bare()
	for slot in 6:
		for id in Registry.slot_ids(slot):
			sc.set_organ(slot,id)
			var hp:Dictionary=sc._build_diver_pose()
			var hs:Dictionary=sc.diver.compute_pose(sc.parts,Vector2.ZERO,1.0,sc.sim_time,Vector2.RIGHT,hp,{})
			expect(hs.world_joints[slot].is_finite(),"hunter socket %d" % id)
			if not is_headless:
				await RenderingServer.frame_post_draw
		sc.set_organ(slot,-1)
	sc.set_skeleton("hover")
	expect(not sc.hunter_active(),"use existing hover chassis")
	sc.select_model(false)
	# 2.1 预设、骨架、72 器官抽样、36 武器抽样、12 基因种子、V3 分层与动作
	sc.set_mode("diver")
	sc.apply_bare()
	sc.step_frame(2)
	await process_frame
	expect(sc.parts == [-1, -1, -1, -1, -1, -1], "bare preset clears all 6 organ slots")

	sc.apply_starter()
	sc.step_frame(2)
	await process_frame
	expect(sc.parts == [0, 2, 4, 6, 7, 8], "starter preset sets default 6 organs")

	# F9 [6] changes the visible main arm without overwriting the selected loadout.
	sc.set_organ(0, 38)
	sc.set_weapon(0, "cleaver")
	sc.set_weapon(1, "gun")
	expect(sc.Diver._far_palm() != null, "far hand has its own palm texture")
	for arm_state in ["bare", "detached", "equipped"]:
		sc.trigger_action("toggle_arm_state")
		var fx: Dictionary = sc._build_diver_effects()
		var pose: Dictionary = sc._build_diver_pose()
		var solved: Dictionary = sc.diver.compute_pose(sc.parts, Vector2.ZERO, 1.0, sc.sim_time, Vector2(420,-210), pose, fx)
		var arm: Dictionary = solved.main_arm
		var expected: Vector2 = arm.wrist if arm_state == "bare" else (solved.shoulder if arm_state == "detached" else arm.elbow)
		expect(solved.local_joints[0].is_equal_approx(expected), "main arm socket while " + arm_state)
		expect(fx.get(0, {}).get("weapon", "") == ("cleaver" if arm_state == "equipped" else ""), "main weapon while " + arm_state)
		expect(fx[1].weapon == "gun" and sc.weapons[0] == "cleaver" and sc.parts[0] == 38, "preserve equipment while " + arm_state)
	sc.set_organ(1, 44)
	sc.trigger_action("slot0")
	sc.trigger_action("slot1")
	var fire: Dictionary = sc._build_diver_pose()
	expect(fire.block == 0.0 and fire.counter == 0.0 and fire.slot1_age == 0.0, "twin gun fires without raising a shield")
	expect(fire.thrust == 0.0 and fire.slash == 0.0 and fire.slot0_age == 0.0, "suture arm uses its own attack")
	sc.apply_starter()
	sc.trigger_action("slot0")
	sc.trigger_action("slot1")
	var drill: Dictionary = sc._build_diver_pose()
	expect(drill.thrust > 0.0 and drill.slash == 0.0 and drill.block > 0.0, "starter drill and saw shield keep their events")
	sc.step_frame(30)

	# F9 samples temporarily replace only the main arm and use the same predicted and rendered anchor.
	sc.set_weapon(0, "hook")
	for i in 3:
		var shortcut := InputEventKey.new()
		shortcut.keycode = KEY_7 + i
		shortcut.pressed = true
		sc._unhandled_input(shortcut)
		expect(sc.grip_preview != null and sc.grip_preview.kind == i, "grip shortcut %d" % i)
		expect(sc.grip_preview.weapon != null and (i != 0 or sc.grip_preview.fist != null), "grip textures %d" % i)
		expect(not sc._build_diver_effects().has(0), "suppress old weapon %d" % i)
		sc.step_frame(4)
		if not is_headless:
			await RenderingServer.frame_post_draw
			var prediction: Array = sc.diver.predict_joints(sc.parts, sc._hero_feet_last, .96*sc.stage_zoom, sc.sim_time, sc._current_pointer(), sc._build_diver_pose(), sc._build_diver_effects())
			expect(prediction[0].distance_to(sc.diver.joints[0]) < .1, "grip socket parity %d" % i)
		sc._ui.grips[i].pressed.emit()
		expect(sc.grip_preview == null and sc._build_diver_effects()[0].weapon == "hook" and sc.parts[0] == 0, "restore loadout %d" % i)
	sc.apply_starter()

	for pi in LabData.DEV_PRESETS.size():
		sc.apply_preset(pi)
		sc.step_frame(3)
		await process_frame
		expect(sc.diver.joints.size() == 6, "preset %d produced 6 joints" % pi)
		for j in sc.diver.joints:
			expect(j is Vector2 and j.is_finite(), "preset %d joint finite" % pi)

	# 截图 1：满配预设 0（含武器 + 骨钟 2.5D 背景 + UI）
	sc.apply_preset(0)
	sc.set_background("bell")
	sc.lock_parallax = true
	sc.locked_mouse = Vector2(920, 400)
	sc.trigger_action("slot0")
	sc.step_frame(4)
	await _save_shot("01_diver_preset")

	# 截图 2：虫腹多足预设 1 + 炼血熔炉 2.5D 背景
	sc.apply_preset(1)
	sc.set_background("furnace")
	sc.loop_action = "walk"
	sc.step_frame(6)
	await _save_shot("02_diver_crawler")
	sc.loop_action = "idle"

	# 覆盖全部 3 种骨架、72 件器官、36 把武器、12 枚种子
	for sk in Registry.SKELETONS:
		sc.set_skeleton(sk)
		sc.step_frame(1)
		await process_frame
	for s in 6:
		var ids := Registry.slot_ids(s)
		expect(ids.size() == 12, "slot %d has 12 organs" % s)
		for oid in ids:
			sc.set_organ(s, oid)
		sc.organ_crowns[s] = true
		sc.step_frame(1)
		await process_frame
	var wkeys: Array = ArmWeapons.LIST.keys()
	expect(wkeys.size() == 36, "36 arm weapons available")
	for wi in wkeys.size():
		sc.set_weapon([0, 1, 4][wi % 3], str(wkeys[wi]))
	sc.step_frame(2)
	await process_frame

	for sid in LabData.GENE_SEEDS:
		sc.set_seed(str(LabData.GENE_SEEDS[sid].slot), sid)
	sc.depth_25d = false
	sc.v3_groups["arm"] = false
	sc.v3_groups["head"] = false
	sc.step_frame(1)
	await process_frame
	sc.depth_25d = true
	sc.v3_groups["arm"] = true
	sc.v3_groups["head"] = true
	for act in ["slot0", "slot1", "slot2", "slot4", "hurt", "toggle_arm_state", "toggle_arm_state", "toggle_arm_state"]:
		sc.trigger_action(act)
		sc.step_frame(2)
		await process_frame
	sc.apply_random()
	sc.step_frame(1)
	await process_frame

	# 2.2 全部 6 大 2.5D 首领（含同台主角对照、蓄力、受击、拆件、专属态）
	sc.apply_preset(2)
	sc.set_mode("boss")
	sc.show_diver_beside = true
	for b in sc.BOSS_CATALOG:
		sc.set_boss(b.id)
		sc.boss_wind = 0.55
		sc.boss_break4 = false
		sc.boss_break5 = false
		sc.boss_side = 4
		sc.trigger_action("boss_hit")
		sc.step_frame(2)
		await process_frame
		expect(sc.boss_debug_joints.size() == 2, "boss %s reports 2 debug joints" % b.id)
		sc.boss_break4 = true
		sc.boss_break5 = true
		sc.step_frame(1)
		await process_frame
		sc.boss_break4 = false
		sc.boss_break5 = false

	# 截图 3：司闸官 + 主角同台对照 + 肉渠 2.5D 背景 + 锚点叠加
	sc.apply_preset(0)
	sc.set_boss("warden")
	sc.show_diver_beside = true
	sc.boss_wind = 0.45
	sc.boss_side = 4
	sc.show_joints = true
	sc.step_frame(3)
	await _save_shot("03_boss_warden_vs_diver")

	# 截图 4：无尽主宰全屏沉浸（隐藏面板）
	sc.show_joints = false
	sc.show_diver_beside = false
	sc.set_boss("sovereign")
	sc.sovereign_echo = "spire"
	sc.boss_wind = 0.6
	sc.boss_side = -1
	sc.toggle_ui()
	expect(not sc.ui_visible, "toggle_ui hides panels")
	sc.step_frame(3)
	await _save_shot("04_boss_sovereign")
	sc.toggle_ui()
	expect(sc.ui_visible, "second toggle_ui restores panels")

	# 2.3 全部 20 种常规敌怪（完好与破拆）
	sc.set_mode("enemy")
	sc.show_diver_beside = false
	for ei in sc.ENEMY_CATALOG.size():
		sc.set_enemy(ei)
		sc.enemy_broken = false
		sc.enemy_wind = 0.35
		sc.step_frame(1)
		await process_frame
		sc.enemy_broken = true
		sc.step_frame(1)
		await process_frame

	# 2.4 全部 8 种背景切换
	for bg in sc.BG_LIST:
		sc.set_background(bg.key)
		sc.step_frame(1)
		await process_frame

	sc.reset_view()
	expect(is_equal_approx(sc.stage_zoom, 1.0) and sc.stage_pan == Vector2.ZERO, "reset_view restores zoom and pan")

	sc.queue_free()
	await process_frame
	print("showcase_25d_tests: %d/%d passed (%d failures)" % [checks - fails, checks, fails])
	quit(fails)
