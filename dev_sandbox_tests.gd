extends SceneTree

const Lab := preload("res://lab_data.gd")
const Registry := preload("res://organ_registry.gd")
const ArmWeapons := preload("res://arm_weapons.gd")

var fails: int = 0
var checks: int = 0

func expect(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)

func _initialize():
	call_deferred("_run")

func _run():
	# 1. 测试满配开发档生成
	var lab := Lab.new("user://dev_sandbox_mem.json", false)
	var summary := lab.apply_dev_full_unlock()
	expect(int(summary.organs) == 72, "dev save should have 72 organs, got %d" % int(summary.organs))
	expect(int(summary.weapons) == 48, "dev save should have 48 weapons, got %d" % int(summary.weapons))
	expect(int(summary.gallery) == 6, "dev save should have 6 gallery works")
	expect(lab.data.sockets == [10, 10, 10, 10, 10, 10], "all 6 sockets should be +10")
	expect(bool(lab.data.endless_unlocked), "endless should be unlocked")
	expect(lab.data.unlocked_skeletons.size() == 3, "all 3 skeletons unlocked")
	expect(lab.data.endings_unlocked.size() == 3, "all 3 endings unlocked")
	expect(lab.data.unlocked_seeds.size() == 12, "all 12 gene seeds unlocked")

	var purple_organs := 0
	for o in lab.data.organs:
		if str(o.rarity) == "purple" and o.choices.has("3") and o.choices.has("5") and o.choices.has("8"):
			purple_organs += 1
	expect(purple_organs == 72, "all 72 organs should be purple with +3/+5/+8 choices, got %d" % purple_organs)

	var evolved_weapons := 0
	for wid in ArmWeapons.LIST.keys():
		var row: Dictionary = lab.data.weapon_rack.get(wid, {})
		if str(row.get("quality", "")) == "purple" and int(row.get("level", 0)) == 5 and row.get("picks", {}).has("3") and row.get("picks", {}).has("5"):
			evolved_weapons += 1
	expect(evolved_weapons == 48, "all 48 weapons should be purple +5 with +3/+5 picks, got %d" % evolved_weapons)

	for gi in 6:
		var g = lab.data.gallery[gi]
		expect(g is Dictionary and str(g.get("name", "")) == str(Lab.DEV_PRESETS[gi].name), "gallery slot %d name matches preset" % gi)

	# 2. 导出独立的 build/dev_full_save.json 并验证回读
	var export_path := "res://build/dev_full_save.json"
	expect(Lab.write_dev_save_file(export_path, false), "write_dev_save_file to build/dev_full_save.json succeeds")
	var snap := Lab.read_snapshot(export_path)
	expect(not snap.is_empty(), "exported dev_full_save.json passes read_snapshot")
	var reloaded := Lab.new(export_path, true)
	reloaded.load_save()
	expect(reloaded.save_error == "", "reloaded dev_full_save.json has no save_error")
	expect(reloaded.data.organs.size() == 72, "reloaded save has 72 organs")
	expect(reloaded.data.weapon_rack.size() == 48, "reloaded save has 48 weapons")
	expect(reloaded.combat_effects().size() == 6, "reloaded save preset 0 has 6 active combat effects")

	# 3. 验证写档自动备份原存档到 .bak
	var tmp_save := "user://dev_sandbox_bak_test.json"
	expect(Lab.write_verified(tmp_save, JSON.stringify(Lab.fresh(), "\t")), "seed temp save")
	var before_ts := int(Time.get_unix_time_from_system())
	expect(Lab.write_dev_save_file(tmp_save, true), "write_dev_save_file with backup succeeds")
	var found_bak := false
	for dt in range(-2, 4):
		var cand := tmp_save + "." + str(before_ts + dt) + ".bak"
		if FileAccess.file_exists(cand):
			found_bak = true
			DirAccess.remove_absolute(ProjectSettings.globalize_path(cand))
	expect(found_bak, "backup .bak file created before overwriting existing save")
	if FileAccess.file_exists(tmp_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))

	# 4. 测试主菜单 F9 开发入口（不影响主菜单 rows）
	var menu_scene: PackedScene = load("res://menu.tscn")
	var menu = menu_scene.instantiate()
	menu.path = "user://dev_menu_isolated_test.json"
	root.add_child(menu)
	await process_frame
	expect(menu.page == "main" and menu.rows().size() == 6, "main menu keeps 6 rows")
	var ev_f9 := InputEventKey.new()
	ev_f9.keycode = KEY_F9
	ev_f9.pressed = true
	menu._input(ev_f9)
	expect(menu.page == "dev" and menu.rows().size() == 6 and menu.rows()[0] == "2.5D 角色试装测试台" and menu.rows()[4] == "猎人 · 标准人体 V1", "F9 includes both character previews")
	menu._input(ev_f9)
	expect(menu.page == "main", "second F9 returns to main menu")
	menu.queue_free()
	await process_frame

	# 5. 测试 3假人沙盒 + 开发面板 + 快捷键 + 预设切换 + 200 tick 战斗
	set_meta("practice", true)
	set_meta("dev_sandbox", true)
	var room_scene: PackedScene = load("res://engine_room.tscn")
	var room = room_scene.instantiate()
	root.add_child(room)
	await process_frame
	expect(room.training == 3, "dev_sandbox launches in 3-dummy mode")
	expect(room.d.targets.size() == 3, "3 dummies spawned")
	expect(int(room.d.targets[0].row) == 0 and int(room.d.targets[1].row) == 0 and int(room.d.targets[2].row) == 1, "dummy rows are 2 front + 1 rear")

	# 测试预设切换与战斗结算
	for pi in 6:
		room.run_action("dev_preset_" + str(pi))
		expect(room.parts == Lab.DEV_PRESETS[pi].parts, "dev_preset_%d applied parts" % pi)
		expect(room.lab_heart == str(Lab.DEV_PRESETS[pi].heart), "dev_preset_%d applied heart" % pi)

	room.run_action("dev_preset_0")
	for _t in 500:
		room.step_model()
	expect(room.d.dealt > 0, "preset 0 dealt damage in 500 ticks (%d)" % room.d.dealt)
	var sum_slot := 0
	for si in 6:
		sum_slot += int(room.d.slot_dmg[si])
	expect(sum_slot > 0, "slot_dmg recorded damage (%d)" % sum_slot)

	room.run_action("dev_preset_1")
	for _t in 500:
		room.step_model()
	expect(room.d.dealt > 0, "preset 1 (Blight right-line) dealt damage in 500 ticks (%d)" % room.d.dealt)

	# 测试 F9 面板与单槽换装/分支/武器质变切换
	room.run_action("dev_toggle")
	expect(room.dev_panel, "dev_toggle opens dev_panel")
	room.run_action("dev_slot_0")
	var old_part: int = int(room.parts[0])
	room.run_action("dev_part_next")
	expect(int(room.parts[0]) != old_part, "dev_part_next cycles organ in slot 0")
	var old_b8: String = str(room.loadout[0].get("branch8", ""))
	room.run_action("dev_b8")
	expect(str(room.loadout[0].get("branch8", "")) != old_b8, "dev_b8 cycles +8 branch")
	var old_wep: String = str(room.loadout[0].get("weapon", ""))
	room.run_action("dev_wep_next")
	expect(str(room.loadout[0].get("weapon", "")) != old_wep, "dev_wep_next cycles weapon")
	var old_p5: String = str(room.loadout[0].get("weapon_picks", {}).get("5", ""))
	room.run_action("dev_wevo5")
	expect(str(room.loadout[0].get("weapon_picks", {}).get("5", "")) != old_p5, "dev_wevo5 cycles +5 weapon evolution")
	var old_heart: String = room.lab_heart
	room.run_action("dev_heart_next")
	expect(room.lab_heart != old_heart, "dev_heart_next cycles heart")
	var old_skel: String = room.lab_skeleton
	room.run_action("dev_skel_next")
	expect(room.lab_skeleton != old_skel, "dev_skel_next cycles skeleton")
	room.run_action("dev_toggle")
	expect(not room.dev_panel, "second dev_toggle closes dev_panel")

	# 测试快捷键 T / H / K / J / U / D
	room.run_action("dev_cd_reset")
	expect(int(room.d.cd[0]) == 0 and int(room.d.weapon_ready[0]) == 0, "T resets organ and weapon CDs")
	room.run_action("dev_dummy_shield")
	expect(float(room.d.targets[0].shield) >= 200.0 and float(room.d.targets[2].shield) >= 200.0, "H adds 200 shield to all dummies")
	room.run_action("dev_dummy_low_hp")
	expect(int(room.d.targets[0].hp) == 250000, "K sets dummies to 25% HP")
	var hp_before: int = int(room.d.hp)
	var ward_before: float = float(room.d.ward)
	room.run_action("dev_dummy_hit")
	expect(int(room.d.hp) < hp_before or float(room.d.ward) < ward_before, "J simulates enemy hit on player")
	room.run_action("dev_full_resource")
	expect(int(room.d.pressure) == 100 and int(room.d.eggs) == 6 and float(room.d.ichor) >= 55.0, "U fills pressure/eggs/ichor")
	room.run_action("dummy")
	expect(room.training == 0, "D cycles 3 -> 0")
	room.run_action("dummy")
	expect(room.training == 1, "D cycles 0 -> 1")
	room.run_action("dummy")
	expect(room.training == 3, "D cycles 1 -> 3")

	room.queue_free()
	await process_frame
	print("dev_sandbox_tests: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
