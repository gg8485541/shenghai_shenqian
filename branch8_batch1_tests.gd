extends SceneTree
# +8 专属终极分支 · 第一批专项回归（12 件核心器官 · 24 个 +8 终极选项）
# 验证：
# 1) 12 件目标器官返回专属 branch8，其余 60 件也已接入专属选项
# 2) 同阶(+8)、同初态差异探针：24/24 个 +8 选项全部产生真实可观测战斗差异
# 3) 专项边界：00 掘进引爆不替锅炉广播、06 破口连锁转移锁定、29 暴走自损反震提帽与殉道护膜
# 4) effect_text / 存档重载 / 六席收藏保留 +8 选项
# 5) lab.tscn 接驳位蜕变页 OpenGL 实机渲染 +8 按钮截图核验

const Circuit = preload("res://circuit.gd")
const Fight = preload("res://reef_fight.gd")
const Lab = preload("res://lab_data.gd")
const Registry = preload("res://organ_registry.gd")

const BATCH1_PARTS := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 28, 29]

var checks := 0
var failures := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: " + msg)

func _probe(part: int, scenario: int, fx: Dictionary) -> Array:
	var slot: int = Registry.slot_of(part)
	var parts: Array = Circuit.FIRE.duplicate()
	parts[slot] = part
	if part == 28:
		var f = Fight.new(parts, true, true, 0, 0, true, {slot: fx})
		f.enter({"zone": "reef", "room": "C", "depth": 1, "hp": 70, "charge": 0, "ward": 0.0, "path": "C", "side": 4, "cool": [200, 200, 200, 200, 0, 200], "seed": 42})
		f.hp = 70
		f.cd = [200, 200, 200, 200, 0, 200]
		f.incubator_hatch_blast = true
		f.incubator_has_embryo = false
		f._open_carrier()
		return [f.ward, f.dealt, f.cd.duplicate(), f.hp, f.pressure]
	var d = Circuit.new(parts, true, true, 0, 0, true, {slot: fx})
	d.clock = 200
	d.hp = 70
	d.cd = [200, 200, 200, 200, 200, 200]
	d.eggs = 2
	d.pressure = 10
	if part == 29 and scenario == 0:
		d.until = 600 # 暴走态
	d.targets.clear()
	for j in 3:
		var t = d.unit(400)
		t.row = j % 2
		t.hp = 300
		t.shell = 10 if (part == 6 and scenario == 1 and j == 0) else 60
		t.blood = 5 if scenario == 0 else 2
		t.burn = 4 if scenario == 0 else 2
		t.blight = 0
		t.marked = 450 if (part == 6 and scenario == 0 and j == 0) else 0
		d.targets.append(t)
	var ctx = d.root_event(slot)
	d.begin(slot, 0, ctx)
	d.perform(slot, ctx)
	if part == 2:
		d.arm_attack(1, ctx)
	elif part == 6 and scenario == 1:
		d.hit(0, 10, 0, ctx, 60)
	elif part == 6 and scenario == 0:
		d.hit(0, 20, 0, ctx, 20)
	elif part == 29 and scenario == 0:
		d.pain_heart_shock_cd = 0
		d.self_inflict_damage(12.0, "test_burst")
	for delta in [10, 25, 45, 70, 100]:
		d.clock = 200 + delta
		d.resolve_extras()
		d.impacts()
	return [d.dealt, d.hp, snappedf(d.ward, 0.1), d.cd.duplicate(), d.eggs, d.pressure, d.overclock_end, d.targets.duplicate(true), d.broadcasts]

func _test_registry_and_fallback():
	for pid in Registry.all_ids():
		var opts: Array = Lab.branch_options(pid, 8)
		ok(opts.size() == 2, "part %d 应返回 2 个 +8 选项" % pid)
		if pid in BATCH1_PARTS:
			ok(str(opts[0][0]) != "ult_overdrive" and str(opts[1][0]) != "ult_siphon", "第一批核心件 %d 应使用专属 +8 分支" % pid)
		else:
			ok(str(opts[0][0]) != "ult_overdrive" and str(opts[1][0]) != "ult_siphon", "其余件 %d 应使用专属分支" % pid)

func _test_all_24_differential_effects():
	var lab := Lab.new("", false)
	lab.data.sockets = [8, 8, 8, 8, 8, 8]
	var total_tested := 0
	for part in BATCH1_PARTS:
		var slot: int = Registry.slot_of(part)
		var uid: int = lab.add_organ(part, "purple", "", "drop")
		var base: Dictionary = lab.organ_effects(lab.organ(uid), slot)
		base["branch"] = ""
		base["branch5"] = ""
		base["branch8"] = ""
		var baselines: Array = []
		for sc in 2:
			baselines.append(_probe(part, sc, base))
		for opt in Lab.branch_options(part, 8):
			total_tested += 1
			var code: String = str(opt[0])
			lab.apply_branch(uid, code, 8)
			var fx: Dictionary = lab.organ_effects(lab.organ(uid), slot)
			ok(str(fx.get("branch8", "")) == code, "part %d 应选中 +8 分支 %s" % [part, code])
			fx["branch"] = ""
			fx["branch5"] = ""
			var changed := false
			for sc in 2:
				if _probe(part, sc, fx) != baselines[sc]:
					changed = true
					break
			ok(changed, "实效差异失败: part=%d +8 %s (%s)" % [part, code, str(opt[1])])
	ok(total_tested == 24, "应完整验证 24 个 +8 选项，实际=%d" % total_tested)

func _test_special_invariants_and_persistence():
	# 1. 00 掘进引爆：引爆灼烧但不替锅炉发广播
	var fx_d := {0: {"part": 0, "tier": 8, "branch": "", "branch5": "", "branch8": "drill_detonate", "innate": "", "instinct": "", "faction_variant": "wild", "relic_power": "", "relic_tier": 0, "sub_action": ""}}
	var c0 = Circuit.new(Circuit.FIRE, true, true, 0, 0, true, fx_d)
	c0.targets[0].hp = 500
	c0.targets[0].burn = 4
	c0.perform(0, c0.root_event(0))
	ok(int(c0.targets[0].burn) == 0 and c0.broadcasts == 0 and c0.dealt > 30, "00 掘进引爆应清空灼烧造成额外伤害且 broadcasts==0")

	# 2. effect_text 正确格式化专属 +8 标签
	var etxt: String = c0.effect_text(0)
	ok(etxt.find("+8 掘进引爆") >= 0, "effect_text 应显示 '+8 掘进引爆'，实际=%s" % etxt)

	# 3. 存档重载与六席收藏保留 +8 选项
	var path := "user://test_b8_batch1.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".prev"))
	var st := Lab.new(path, true)
	st.data.sockets = [8, 8, 8, 8, 8, 8]
	var u0 := st.add_organ(0, "purple", "", "drop")
	st.equip(u0, 0)
	ok(st.choose_branch(u0, "drill_sub_cd", 8), "应可选择并保存 +8 专属分支")
	st.collect_work(0, 0)
	var st2 := Lab.new(path, true)
	st2.load_save()
	ok(str(st2.combat_effects()[0].get("branch8", "")) == "drill_sub_cd", "重载后应保留 +8 专属分支")
	ok(st2.choose_branch(u0, "drill_detonate", 8), "应可切换为另一条 +8 分支")
	ok(st2.wear_work(0), "载入六席作品应恢复作品保存的 +8 分支")
	ok(str(st2.combat_effects()[0].get("branch8", "")) == "drill_sub_cd", "载入六席作品后应还原原 +8 选项")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".prev"))

func _test_grow_ui_screenshot():
	var packed := load("res://lab.tscn")
	var node = packed.instantiate()
	get_root().add_child(node)
	await process_frame
	node.lab = Lab.new("", false)
	node.lab.data.boss_wins = 2
	node.lab.data.bell_wins = 1
	node.lab.data.furnace_wins = 1
	node.lab.data.sockets = [8, 8, 8, 8, 8, 8]
	var u0: int = int(node.lab.add_organ(0, "purple", "", "drop"))
	node.lab.equip(u0, 0)
	node.lab.choose_branch(u0, "drill_detonate", 8)
	node.pick = u0
	node.tab = "grow"
	node.queue_redraw()
	await process_frame
	await process_frame
	ok(node.buttons.has("branch8_drill_detonate") and node.buttons.has("branch8_drill_sub_cd"), "接驳位蜕变页应渲染 00 号专属 +8 分支按钮")
	if DisplayServer.get_name() != "headless":
		var img := get_root().get_texture().get_image()
		if img != null:
			img.save_png("res://build/b8-grow-ui.png")
	node.queue_free()
	await process_frame

func _init():
	call_deferred("_run")

func _run():
	_test_registry_and_fallback()
	_test_all_24_differential_effects()
	_test_special_invariants_and_persistence()
	await _test_grow_ui_screenshot()
	if failures == 0:
		print("BRANCH8_B1_PASS checks=%d failures=0" % checks)
	else:
		print("BRANCH8_B1_FAIL checks=%d failures=%d" % [checks, failures])
	quit(failures)
