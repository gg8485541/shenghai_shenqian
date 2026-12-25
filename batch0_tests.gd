extends SceneTree
# 17 号方案 · 批次 0（兼容与底座）专项回归测试

const Registry := preload("res://organ_registry.gd")
const Lab := preload("res://lab_data.gd")
const Circuit := preload("res://circuit.gd")
const Diver := preload("res://diver.gd")

const TEST_SAVE := "user://batch0_test_save.json"
const V1_SAVE := "user://batch0_v1_migrate_test.json"

var checks := 0
var fails := 0

func expect(cond: bool, msg: String):
	checks += 1
	if not cond:
		printerr("FAIL: " + msg)
		fails += 1

func _cleanup(p: String):
	for suf in ["", ".v1.bak", ".tmp"]:
		var abs_p := ProjectSettings.globalize_path(p + suf)
		if FileAccess.file_exists(p + suf):
			DirAccess.remove_absolute(abs_p)

func _init():
	_cleanup(TEST_SAVE)
	_cleanup(V1_SAVE)

	# 1. 00-71 注册表完整性校验
	var all_ids := Registry.all_ids()
	expect(all_ids.size() == 72, "72 organs registered (00-71)")
	var keys := {}
	var names := {}
	var shorts := {}
	var slot_counts := [0, 0, 0, 0, 0, 0]
	var triggers := {"active": 0, "reaction": 0, "passive": 0, "progress": 0}
	for id in range(72):
		expect(Registry.has_id(id), "organ id %d exists" % id)
		var d := Registry.get_def(id)
		var k := str(d.key)
		var n := str(d.name)
		var sh := str(d.short)
		expect(k != "" and not keys.has(k), "unique key for %d: %s" % [id, k])
		expect(n != "" and not names.has(n), "unique name for %d: %s" % [id, n])
		expect(sh != "" and not shorts.has(sh), "unique short for %d: %s" % [id, sh])
		keys[k] = true
		names[n] = true
		shorts[sh] = true
		var sl := int(d.slot)
		expect(sl >= 0 and sl <= 5, "valid slot for %d" % id)
		slot_counts[sl] += 1
		var tr := str(d.trigger)
		expect(triggers.has(tr), "valid trigger for %d: %s" % [id, tr])
		triggers[tr] += 1
		expect(d.branch3 is Array and d.branch3.size() == 2, "branch3 has 2 options for %d" % id)
		expect(d.branch5 is Array and d.branch5.size() == 2, "branch5 has 2 options for %d" % id)
		expect(d.tags is Array and not d.tags.is_empty(), "tags non-empty for %d" % id)
	for s in 6:
		expect(slot_counts[s] == 12, "slot %d has exactly 12 organs (got %d)" % [s, slot_counts[s]])
	expect(triggers["active"] == 63 and triggers["reaction"] == 2 and triggers["passive"] == 6 and triggers["progress"] == 1,
		"trigger breakdown 63/2/6/1 (got %d/%d/%d/%d)" % [triggers["active"], triggers["reaction"], triggers["passive"], triggers["progress"]])

	# 2. 旧 10 件兼容性与批次 0 开关
	expect(Registry.enabled_ids(0).size() == 10, "batch 0 enables exactly 10 legacy organs")
	for i in 10:
		expect(Registry.is_enabled(i, 0), "legacy organ %d enabled in batch 0" % i)
		expect(Registry.key_of(i) == Lab.PARTS[i], "legacy key match %d" % i)
		expect(Registry.name_of(i) == Lab.NAMES[i], "legacy name match %d" % i)
		expect(Registry.slot_of(i) == Lab.SLOT_OF[i], "legacy slot match %d" % i)
		expect(is_equal_approx(Registry.cd_of(i), Lab.CD[i]), "legacy cd match %d" % i)
		expect(Registry.cd_cs(i) == Circuit.CD[i], "legacy cd_cs match %d" % i)
	expect(not Registry.is_enabled(11, 0), "batch 1 organ 11 disabled in batch 0")

	# 3. 50 拆件 + 10 研究 + 12 蓝图 = 72 完整无重叠覆盖
	var covered := {}
	var drop_count := 0
	for row in Registry.HUNT_TABLE:
		for did in [int(row.normal_id), int(row.variant_id)]:
			expect(not covered.has(did), "hunt table drop id %d unique" % did)
			covered[did] = "drop"
			drop_count += 1
	expect(drop_count == 50, "hunt table has 50 droppable actions (got %d)" % drop_count)
	var bp_count := 0
	for bpid in Registry.BLUEPRINTS:
		expect(not covered.has(int(bpid)), "blueprint id %d not overlapping drop" % int(bpid))
		covered[int(bpid)] = "blueprint"
		bp_count += 1
	expect(bp_count == 12, "12 lab blueprints registered")
	var research_count := 0
	for id in range(72):
		if str(Registry.get_def(id).source.method) == "research":
			expect(not covered.has(id), "research id %d not overlapping" % id)
			covered[id] = "research"
			research_count += 1
	expect(research_count == 10, "10 chapter research rewards registered")
	expect(covered.size() == 72, "50+10+12 covers all 72 organs exactly (got %d)" % covered.size())

	# 4. 旧 v1 存档备份与迁移校验
	var v1_payload := {
		"version": 1,
		"boss_wins": 2,
		"deep_clear": true,
		"bell_unlocked": true,
		"bell_wins": 1,
		"nutrition": 40,
		"next_uid": 3,
		"organs": [
			{"uid": 1, "part": 0, "rarity": "blue", "innate_trait": "twin", "origin": "boss", "species_key": "arm_meat_drill", "faction_variant": "wild", "relic_power": "", "relic_tier": 0, "active_instinct": "irritable", "choices": {"3": "return_rend"}, "locked": true},
			{"uid": 2, "part": 9, "rarity": "white", "innate_trait": "", "origin": "drop", "species_key": "legs_frog", "faction_variant": "wild", "relic_power": "", "relic_tier": 0, "active_instinct": "", "choices": {}, "locked": false},
		],
		"sockets": [3, 0, 0, 0, 0, 0],
		"spent": [10, 0, 0, 0, 0, 0],
		"presets": [
			{"name": "原身体", "slots": {"0": "1", "1": "", "2": "", "3": "", "4": "", "5": "2"}},
			{"name": "试装", "slots": {"0": "", "1": "", "2": "", "3": "", "4": "", "5": ""}},
		],
		"active_preset": 0,
		"gallery": [
			{"slots": {"0": "1", "1": "", "2": "", "3": "", "4": "", "5": "2"}, "settings": {"1": [{"3": "return_rend"}, "irritable"]}, "gene_seeds": {"frame": "seed_ossmodula", "dermal": "", "gland": ""}, "heart": "heart_brass"},
		],
	}
	var vf := FileAccess.open(V1_SAVE, FileAccess.WRITE)
	vf.store_string(JSON.stringify(v1_payload, "\t"))
	vf.close()

	var migrated := Lab.new(V1_SAVE, true)
	migrated.load_save()
	expect(FileAccess.file_exists(V1_SAVE + ".v1.bak"), "v1 backup file created before migration")
	expect(int(migrated.data.version) == 2, "save migrated to version 2")
	expect(migrated.current_skeleton() == "humanoid", "migrated skeleton defaults to humanoid")
	expect(int(migrated.data.unlocked_pressures.reef) == 2 and int(migrated.data.unlocked_pressures.bell) == 2, "unlocked_pressures synced from legacy flags")
	expect(migrated.data.gallery[0].skeleton == "humanoid", "migrated gallery work has skeleton")
	expect(migrated.data.gallery[0].slot_settings["0"].choices["3"] == "return_rend", "migrated gallery work preserves per-slot branch")
	expect(migrated.wear_work(0) and migrated.combat_effects()[0].branch == "return_rend", "migrated gallery loads cleanly")

	# 5. 跨席共用同一器官实物不串改 + 反复载入一致
	var store := Lab.new(TEST_SAVE, true)
	store.data.boss_wins = 1
	store.data.sockets[0] = 3
	store.data.unlocked_skeletons = ["humanoid", "crawler", "hover"]
	var u_drill := store.add_organ(0, "blue", "twin", "boss")
	var u_frog := store.add_organ(9, "white", "", "drop")
	var u_hive := store.add_organ(7, "white", "", "drop")
	store.equip(u_drill)
	store.equip(u_frog)
	store.equip(u_hive)
	store.choose_branch(u_drill, "return_rend", 3)
	store.switch_skeleton("humanoid")
	store.collect_work(0)

	store.choose_branch(u_drill, "pierce_burn_3", 3)
	store.switch_skeleton("crawler")
	store.data.auto_policy["keep_burn_for_boiler"] = true
	store.collect_work(1)

	expect(store.gallery_using_uid(u_drill) == [0, 1], "shared drill UID tracked in gallery 0 and 1")
	var re := Lab.new(TEST_SAVE, true)
	re.load_save()
	for _round in 3:
		expect(re.wear_work(0), "wear gallery 0")
		expect(re.current_skeleton() == "humanoid", "gallery 0 skeleton humanoid")
		expect(re.combat_effects()[0].branch == "return_rend", "gallery 0 branch return_rend")
		expect(not bool(re.data.auto_policy.keep_burn_for_boiler), "gallery 0 auto_policy isolated")
		expect(re.wear_work(1), "wear gallery 1")
		expect(re.current_skeleton() == "crawler", "gallery 1 skeleton crawler")
		expect(re.combat_effects()[0].branch == "pierce_burn_3", "gallery 1 branch pierce_burn_3")
		expect(bool(re.data.auto_policy.keep_burn_for_boiler), "gallery 1 auto_policy isolated")
	# 仅换体架保留全部配装与分支
	expect(re.switch_skeleton("hover"), "switch_skeleton to hover")
	expect(re.current_skeleton() == "hover", "skeleton switched to hover")
	expect(re.combat_effects()[0].branch == "pierce_burn_3" and re.slot_uid(int(re.data.active_preset), 5) == u_frog, "switch_skeleton keeps slots and branch")
	expect(re.work_label(0).find("肉钻") >= 0, "work_label reads Registry short name")

	# 6. 同种子三架战斗数值 100% 一致
	var results := []
	for sk in Registry.SKELETONS:
		var c := Circuit.new([0, 2, 4, 6, 7, 8], true, true, 0, 0, true, re.combat_effects())
		c.skeleton = sk
		while not c.over() and c.clock < 3000:
			c.tick()
		results.append([c.clock, c.hp, c.dealt, c.hits, c.pressure, c.casts.size()])
	expect(results[0] == results[1] and results[1] == results[2], "same-seed combat identical across humanoid/crawler/hover: %s" % str(results))

	# 7. 00 / 09 / 07 三架挂载点校验
	for sk in Registry.SKELETONS:
		var mp := Diver.mount_points(sk)
		expect(mp.size() == 6, "diver mount_points has 6 slots for %s" % sk)
		for pid in [0, 9, 7]:
			var m := Registry.mount_of(pid, sk)
			expect(m.has("anchor") and m.anchor is Vector2 and is_finite(m.anchor.x) and is_finite(m.anchor.y),
				"valid mount for organ %d on %s" % [pid, sk])

	# 8. 未解锁蓝图/无效器官禁止契约与克隆
	re.data.endless_unlocked = true
	re.data.nutrition = 100
	re.data.samples["999"] = 20
	expect(not re.sign_hunt_contract(49), "locked blueprint 49 cannot be contracted before unlock")
	expect(not re.clone(999), "invalid organ 999 cannot be cloned")

	# 9. 单次施放来源编号与单源防重入校验
	var c_id := Circuit.new([0, 2, 4, 6, 7, 8])
	var ev: Dictionary = c_id.root_event(0, 99)
	expect(int(ev.cast_id) == int(ev.id) and int(ev.src_slot) == 0 and int(ev.src_uid) == 99, "root_event carries cast_id/src_slot/src_uid")
	expect(c_id.can_respond_to_source(ev, 4), "receiver slot 4 can respond once")
	c_id.mark_source_responded(ev, 4)
	expect(not c_id.can_respond_to_source(ev, 4), "receiver slot 4 blocked from second response to same source")

	_cleanup(TEST_SAVE)
	_cleanup(V1_SAVE)

	print("BATCH0_TESTS: passed=%d failed=%d" % [checks - fails, fails])
	quit(0 if fails == 0 else 1)
