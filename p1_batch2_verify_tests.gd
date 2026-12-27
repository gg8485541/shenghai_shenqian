extends SceneTree
const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")
const LootUi = preload("res://loot_ui.gd")

var checks := 0
var failures := 0
var save_path := "user://p1_b2_verify_%d.json" % OS.get_process_id()

func ok(cond: bool, label: String):
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: ", label)

func _init():
	run.call_deferred()

func _cleanup_save(p: String):
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func _is_graphical() -> bool:
	return DisplayServer.get_name() != "headless"

func _save_shot(name: String):
	if not _is_graphical():
		return
	var shot_dir := OS.get_environment("P1_B2_SHOT_DIR")
	if shot_dir == "":
		return
	DirAccess.make_dir_recursive_absolute(shot_dir)
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(shot_dir.path_join(name))

func _test_skeleton_unlock_and_preview():
	# 1. Legacy gene "0" + registered_organs["1"] represent the SAME organ (id=1) -> must count as 1, not 2
	var l := Lab.new(save_path, true)
	l.data.genes["0"] = true
	l.data.registered_organs["1"] = true
	ok(l.insect_genes_registered() == 1, "legacy gene '0' and registered organ 1 deduplicate to 1 insect gene (got %d)" % l.insect_genes_registered())
	ok(not l.skeleton_preview_allowed("crawler"), "crawler preview still locked with 1 deduplicated insect gene")
	l.data.registered_organs["59"] = true
	ok(l.insect_genes_registered() == 2, "adding distinct insect organ 59 reaches 2 insect genes")
	ok(l.skeleton_preview_allowed("crawler"), "crawler preview allowed after 2 distinct insect genes")

	# 2. Tutorial boss_wins=1 without bell_unlocked does NOT unlock crawler; bell_unlocked=true does
	l.data.boss_wins = 1
	l.data.bell_unlocked = false
	ok(not l.skeleton_unlocked("crawler"), "tutorial boss_wins alone does not unlock crawler")
	ok(not l.switch_skeleton("crawler", true), "switch_skeleton('crawler', true) rejects locked crawler")
	ok(l.current_skeleton() == "humanoid" and str(l.data.skeleton) == "humanoid", "failed switch keeps humanoid")
	l.data.bell_unlocked = true
	ok(l.skeleton_unlocked("crawler"), "bell_unlocked + 2 insect genes unlocks crawler")

	# 3. Hover locked when spire_unlocked=true alone; switch_skeleton('hover', true) rejected
	l.data.spire_unlocked = true
	l.data.spire_wins = 0
	ok(not l.skeleton_unlocked("hover"), "spire_unlocked alone does not unlock hover")
	ok(not l.switch_skeleton("hover", true), "switch_skeleton('hover', true) rejects locked hover")
	ok(l.current_skeleton() == "humanoid", "hover switch rejection preserves humanoid")

	# 4. Hover unlocks upon first Spire non-X relic organ drop
	l.data.dive_zone = "spire"
	l.data.dive_pressure = 1
	l.data.reef = {}
	var r := Run.new(l)
	r.r.room = "G"
	r._record_battle_loot({"kind": "organ", "part": 25, "rarity": "purple", "faction": "rot_garden", "relic": "relic_ichor_leech", "relic_tier": 2, "amount": 1, "reason": "精准破拆", "source": "神经菌母", "outcome": "完整件"})
	ok(l.skeleton_unlocked("hover"), "first Spire relic drop unlocks hover skeleton")
	ok("悬浮体架" in str(r.r.get("stop", "")), "Spire relic hover unlock logs stop message")
	ok(l.switch_skeleton("hover") and l.current_skeleton() == "hover", "unlocked hover can be switched and persisted")

	# 5. Legacy save migration (without frame_unlock_checked)
	var mig_path1 := "user://p1_b2_mig1_%d.json" % OS.get_process_id()
	var f1 := FileAccess.open(mig_path1, FileAccess.WRITE)
	f1.store_string(JSON.stringify({
		"version": 1,
		"skeleton": "hover",
		"unlocked_skeletons": ["humanoid"],
		"spire_unlocked": true,
		"spire_wins": 1,
		"organs": [],
		"gallery": [{"name": "old", "skeleton": "crawler", "slots": {}}]
	}))
	f1.close()
	var lm1 := Lab.new(mig_path1, true)
	lm1.load_save()
	ok(lm1.skeleton_unlocked("hover"), "legacy save with spire_wins>0 migrates hover unlocked")
	ok(lm1.current_skeleton() == "hover", "legacy migrated hover stays active")
	ok(str(lm1.data.gallery[0].skeleton) == "humanoid", "locked crawler in gallery sanitized to humanoid on load")
	_cleanup_save(mig_path1)

	var mig_path2 := "user://p1_b2_mig2_%d.json" % OS.get_process_id()
	var f2 := FileAccess.open(mig_path2, FileAccess.WRITE)
	f2.store_string(JSON.stringify({
		"version": 1,
		"skeleton": "crawler",
		"unlocked_skeletons": ["humanoid"],
		"spire_unlocked": true,
		"spire_wins": 0,
		"organs": [{"uid": 10, "part": 25, "rarity": "purple", "origin": "drop", "relic_power": "relic_ichor_leech", "relic_tier": 2}],
		"gallery": [{"name": "tampered", "skeleton": "crawler", "slots": {}}]
	}))
	f2.close()
	var lm2 := Lab.new(mig_path2, true)
	lm2.load_save()
	ok(lm2.skeleton_unlocked("hover"), "legacy save with Spire drop relic organ migrates hover unlocked")
	ok(lm2.current_skeleton() == "humanoid", "tampered locked crawler in save resets to humanoid on load")
	lm2.data.gallery[0].skeleton = "crawler"
	lm2.wear_work(0)
	ok(lm2.current_skeleton() == "humanoid", "wear_work sanitizes locked skeleton to humanoid")
	_cleanup_save(mig_path2)

	var mig_path3 := "user://p1_b2_mig3_%d.json" % OS.get_process_id()
	var f3 := FileAccess.open(mig_path3, FileAccess.WRITE)
	f3.store_string(JSON.stringify({
		"version": 1,
		"skeleton": "hover",
		"unlocked_skeletons": ["humanoid"],
		"spire_unlocked": true,
		"spire_wins": 0,
		"organs": []
	}))
	f3.close()
	var lm3 := Lab.new(mig_path3, true)
	lm3.load_save()
	ok(not lm3.skeleton_unlocked("hover"), "legacy save with spire_unlocked only keeps hover locked")
	ok(lm3.current_skeleton() == "humanoid", "locked hover resets to humanoid")
	_cleanup_save(mig_path3)
	_cleanup_save(save_path)

func _test_live_lab_preview():
	var lab_scene = load("res://lab.tscn").instantiate()
	root.add_child(lab_scene)
	await process_frame
	lab_scene.lab.path = save_path
	lab_scene.lab.persistent = true
	lab_scene.lab.data.boss_wins = 1
	lab_scene.lab.data.bell_unlocked = false
	lab_scene.lab.data.unlocked_skeletons = ["humanoid"]
	lab_scene.lab.data.skeleton = "humanoid"
	lab_scene.lab.data.genes = {"0": true, "1": true}
	lab_scene.lab.save()

	# Preview crawler
	lab_scene.run_action("skel_crawler")
	ok(lab_scene.preview_skeleton == "crawler", "live lab sets preview_skeleton to crawler")
	ok(lab_scene.displayed_skeleton() == "crawler", "live lab displayed_skeleton shows crawler")
	ok(lab_scene.lab.current_skeleton() == "humanoid" and str(lab_scene.lab.data.skeleton) == "humanoid", "live lab preview does not mutate lab.data.skeleton")
	lab_scene.queue_redraw()
	await process_frame
	await process_frame
	_save_shot("p1b2-lab-crawler-preview.png")

	# Blocking savework while previewing
	lab_scene.run_action("savework0")
	ok("试穿体架不能收藏" in str(lab_scene.notice), "savework blocked during skeleton preview")
	ok(lab_scene.lab.data.gallery.is_empty(), "gallery remains empty when savework blocked")

	# Other action clears preview
	lab_scene.run_action("tab_bag")
	ok(lab_scene.preview_skeleton == "", "switching action clears preview_skeleton")
	ok(lab_scene.displayed_skeleton() == "humanoid", "displayed_skeleton reverts to humanoid")

	# Reload from disk confirms humanoid
	var check_lab := Lab.new(save_path, true)
	check_lab.load_save()
	ok(check_lab.current_skeleton() == "humanoid", "reloaded save still has humanoid")

	lab_scene.queue_free()
	await process_frame
	_cleanup_save(save_path)

func _test_chapter_rift_cross_chapter():
	var l := Lab.new("", false)
	l.data.boss_wins = 5
	l.data.bell_unlocked = true
	l.data.furnace_unlocked = true
	l.data.spire_unlocked = true
	l.data.chamber_unlocked = true
	l.data.endless_unlocked = true
	l.data.dive_pressure = 2
	l.data.hunt_contract = {"id": "c_keep", "active": true, "part": 0, "faction": "brass_order", "relic": "", "fulfilled": false}

	var all_diff_source := true
	var all_valid_variant := true
	var all_valid_echo := true
	for ch in Fight.CHAPTERS:
		l.data.dive_zone = ch
		for sd in range(10, 22):
			l.data.reef = {}
			var r := Run.new(l)
			r.r.seed = sd * 17 + 3
			r.r.depth = 2
			r.r["tide_echo"] = "bell"
			l.data.rift_misses = 2
			var opened := r.roll_chapter_rift(99)
			if not opened:
				all_diff_source = false
				continue
			var src := str(r.r.get("rift_source", ""))
			var rpart := int(r.r.get("rift_part", -1))
			var recho := str(r.r.get("rift_echo", ""))
			if src == "" or src == ch:
				all_diff_source = false
			if rpart not in Fight.variant_part_table_for(src):
				all_valid_variant = false
			if recho not in Fight.ECHO_KEYS or recho == "bell":
				all_valid_echo = false
	ok(all_diff_source, "all 5 chapters x 12 seeds pick rift_source != zone_id")
	ok(all_valid_variant, "all rift_part rewards belong to Fight.variant_part_table_for(rift_source)")
	ok(all_valid_echo, "all rift_echo values are valid and distinct from tide_echo")

	# Full X room battle + settlement
	l.data.dive_zone = "reef"
	l.data.reef = {}
	var rx := Run.new(l)
	rx.r.seed = 42
	rx.r.depth = 2
	l.data.rift_misses = 2
	ok(rx.roll_chapter_rift(99), "rift opened for reef run")
	var expected_src := str(rx.r.rift_source)
	var expected_part := int(rx.r.rift_part)
	var expected_echo := str(rx.r.rift_echo)
	rx.start_room("X")
	var fx := Fight.new(Circuit.FIRE)
	fx.enter(rx.r)
	ok(fx.zone == expected_src and fx.native_zone == "reef", "X fight uses rift_source (%s) as zone and preserves native_zone" % expected_src)
	ok(expected_echo in fx.echo_modes, "X fight activates rift_echo (%s)" % expected_echo)
	ok(fx.wave_total == 2, "X fight has 2 waves")
	for u in fx.targets:
		u.hp = 0
	var fluid_before := l.catalyst_count("aberrant_fluid")
	var org_before: int = l.data.organs.size()
	rx.settle(fx)
	ok(rx.r.rift_cleared and l.catalyst_count("aberrant_fluid") == fluid_before + 1, "winning X grants aberrant_fluid x1")
	ok(l.data.organs.size() >= org_before + 1, "winning X grants cross-chapter variant organ")
	var got_rift_part := false
	for o in l.data.organs:
		if int(o.part) == expected_part and str(o.origin) == "rift":
			got_rift_part = true
	ok(got_rift_part, "rift organ matches prepared cross-chapter variant part %d" % expected_part)
	ok(l.contract_active(), "winning X does NOT consume endless hunt contract")

func _test_forbidden_depth_and_endless():
	# Depth 4 across all 5 main chapters without tide bounty
	for ch in Fight.CHAPTERS:
		var l := Lab.new("", false)
		l.data.dive_zone = ch
		l.data.dive_pressure = 4
		l.data.unlocked_pressures[ch] = 4
		if ch != "reef":
			l.data[ch + "_unlocked"] = true
		var r := Run.new(l)
		r.r.seed = 107
		r.r.depth = 4
		var pe := Fight.pressure_echo(r.r)
		ok(pe in Fight.ECHO_KEYS and pe != ch, "depth 4 %s has valid cross-chapter pressure_echo (%s)" % [ch, pe])
		if ch == "chamber":
			ok(pe == "furnace", "chamber depth 4 pressure_echo is furnace")
		r.start_room("A")
		var f := Fight.new(Circuit.FIRE)
		f.enter(r.r)
		ok(pe in f.echo_modes, "depth 4 %s combat activates pressure_echo %s" % [ch, pe])
		var max_tr := 0
		for u in f.targets:
			max_tr = maxi(max_tr, (u.get("traits", {}) as Dictionary).size())
		ok(max_tr <= 2, "depth 4 %s caps enemy traits at <=2 (got %d)" % [ch, max_tr])
		# Step clock to confirm the echo actually fires
		for _t in 650:
			f.clock += 1
			f._step_environment()
		var fired: bool = (f.bell_chimes > 0 if pe == "bell" else (f.pool_pulses > 0 if pe == "furnace" else f.tide_pulses > 0))
		ok(fired, "depth 4 %s pressure_echo %s actually fires during combat" % [ch, pe])

	# Endless 5-chapter rotation & dual echoes
	var expected_scenes := ["reef", "bell", "furnace", "spire", "chamber", "reef"]
	for d_i in range(1, 7):
		ok(Fight.scene_chapter("endless", d_i) == expected_scenes[d_i - 1], "endless depth %d scene_chapter == %s" % [d_i, expected_scenes[d_i - 1]])
		var em := Fight.endless_echoes(d_i)
		if d_i <= 3:
			ok(em.size() == 1, "endless depth %d has 1 echo" % d_i)
		else:
			ok(em.size() == 2 and em[0] != em[1], "endless depth %d has 2 distinct echoes (%s)" % [d_i, str(em)])

	# Endless depth 4 dual echoes both fire in combat
	var le := Lab.new("", false)
	le.data.endless_unlocked = true
	le.data.dive_zone = "endless"
	var re := Run.new(le)
	re.r.depth = 4
	re.start_room("A")
	var fe := Fight.new(Circuit.FIRE)
	fe.enter(re.r)
	ok(fe.echo_modes.size() == 2, "endless depth 4 fight has 2 echo_modes")
	for _t in 700:
		fe.clock += 1
		fe._step_environment()
	var fired_count := (1 if fe.bell_chimes > 0 else 0) + (1 if fe.pool_pulses > 0 else 0) + (1 if fe.tide_pulses > 0 else 0)
	ok(fired_count == 2, "endless depth 4 fires BOTH echoes independently (fired=%d)" % fired_count)

func _test_legacy_loot_history_merge():
	var l := Lab.new(save_path, true)
	l.data.boss_wins = 1
	l.data.dive_zone = "reef"
	var r := Run.new(l)
	r.r.seed = 42
	r.r["haul_loot"] = []
	r.r["reward_log"] = [
		{"kind": "organ", "part": 1, "rarity": "blue", "faction": "brood_hive", "amount": 1, "broken": true, "reason": "精准破拆", "source": "血镰螳螂", "outcome": "完整件", "uid": "old/1"},
		{"kind": "sample", "part": 9, "amount": 2, "reason": "直接击杀", "source": "毒蟾", "outcome": "样本 +2", "uid": "old/2"},
	]
	ok(LootUi.collect_run_loot(r.r).size() == 2, "legacy save starts with 2 loot entries from reward_log")

	# Add two identical same-name new drops via paired _push_reward_log + _record_battle_loot
	r._push_reward_log("毒蟾", "毒囊", "wild", "直接击杀", "样本 +1", {"kind": "sample", "part": 9, "amount": 1, "uid": "new/1"})
	r._record_battle_loot({"kind": "sample", "part": 9, "rarity": "sample", "faction": "wild", "amount": 1, "reason": "直接击杀", "source": "毒蟾", "outcome": "样本 +1", "origin_uid": "new/1"})
	r._push_reward_log("毒蟾", "毒囊", "wild", "直接击杀", "样本 +1", {"kind": "sample", "part": 9, "amount": 1, "uid": "new/1"})
	r._record_battle_loot({"kind": "sample", "part": 9, "rarity": "sample", "faction": "wild", "amount": 1, "reason": "直接击杀", "source": "毒蟾", "outcome": "样本 +1", "origin_uid": "new/1"})
	var merged := LootUi.collect_run_loot(r.r)
	ok(merged.size() == 4, "2 legacy + 2 new identical drops merge to 4 entries without loss or duplication (got %d)" % merged.size())

	# Save and reload
	r.checkpoint()
	var l2 := Lab.new(save_path, true)
	l2.load_save()
	var r2 := Run.new(l2)
	ok(LootUi.collect_run_loot(r2.r).size() == 4, "merged 4 loot entries persist across save/reload")
	_cleanup_save(save_path)

func _test_combat_ui_decision_info():
	ok(Circuit.mutation_limit("reef") == 4, "Circuit.mutation_limit('reef') == 4")
	ok(Circuit.mutation_limit("endless") == 6, "Circuit.mutation_limit('endless') == 6")

	var scene = load("res://reef.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.sound.muted = true
	scene.store.persistent = false
	scene.store.data.boss_wins = 5
	scene.store.data.bell_unlocked = true
	scene.store.data.furnace_unlocked = true
	scene.store.data.spire_unlocked = true
	scene.store.data.chamber_unlocked = true
	scene.store.data.endless_unlocked = true

	# Pressure labels 1..4 + endless
	for d_i in [1, 2, 3, 4]:
		scene.trip.zone = "reef"
		scene.trip.depth = d_i
		var want: String = ["", "常压", "加压", "超压", "禁忌深度"][d_i]
		ok(scene.journey.pressure_label() == want, "pressure_label depth %d == %s" % [d_i, want])
	scene.trip.zone = "endless"
	scene.trip.depth = 4
	ok(scene.journey.pressure_label() == "无尽 4 层", "endless depth 4 pressure_label")

	# Chamber G must NOT mention 兑现契约
	scene.trip.zone = "chamber"
	scene.trip.depth = 2
	scene.trip.room = "G"
	scene.trip.phase = "fight"
	scene.fight()
	ok("兑现" not in str(scene.dispatch), "Chamber G dispatch does not mention 兑现契约")

	# Endless G without contract vs with contract
	scene.trip.zone = "endless"
	scene.trip.depth = 4
	scene.trip.room = "G"
	scene.store.data.hunt_contract = {"id": "", "active": false, "part": -1, "faction": "", "relic": "", "fulfilled": false}
	scene.fight()
	ok("兑现" not in str(scene.dispatch), "Endless G without contract does not mention 兑现契约")
	scene.store.data.hunt_contract = {"id": "c1", "active": true, "part": 0, "faction": "bone_court", "relic": "", "fulfilled": false}
	scene.fight()
	ok("兑现追猎契约" in str(scene.dispatch), "Endless G with active contract mentions 兑现追猎契约")

	# Endless depth 4 combat render with 6 mutations
	scene.trip["mutations"] = ["mut_bloodclock", "mut_field_suture", "mut_ember_spill", "mut_pact_greed", "mut_pact_glass", "mut_pact_incubate"]
	scene.page = "fight"
	scene.queue_redraw()
	await process_frame
	await process_frame
	_save_shot("p1b2-endless-d4-combat.png")

	# Map rest screen at depth 4 with rift open (verify echo banner & X button visually)
	scene.trip.zone = "furnace"
	scene.trip.depth = 4
	scene.trip.seed = 42
	scene.trip.path = "B"
	scene.trip.visited = "ABD"
	scene.trip.room = "D"
	scene.trip["mutations"] = ["mut_bloodclock", "mut_field_suture", "mut_ember_spill", "mut_pact_greed"]
	scene.store.data.rift_misses = 2
	scene.journey.roll_chapter_rift(99)
	scene.page = "rest"
	scene.queue_redraw()
	await process_frame
	await process_frame
	ok(scene.buttons.has("X"), "map rest screen exposes Rift X button")
	_save_shot("p1b2-map-d4-rift.png")

	scene.queue_free()
	await process_frame

func run():
	_test_skeleton_unlock_and_preview()
	await _test_live_lab_preview()
	_test_chapter_rift_cross_chapter()
	_test_forbidden_depth_and_endless()
	_test_legacy_loot_history_merge()
	await _test_combat_ui_decision_info()
	print("P1_BATCH2_VERIFY checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
