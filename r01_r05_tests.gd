extends SceneTree

const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")
const Registry = preload("res://organ_registry.gd")

var checks := 0
var failures := 0
var _seq := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)

func _temp_path(tag: String) -> String:
	_seq += 1
	return "user://r01_r05_%s_%d_%d.json" % [tag, Time.get_ticks_usec(), _seq]

func _cleanup_path(p: String):
	for suffix in ["", ".prev", ".tmp", ".v1.bak"]:
		var full: String = p + str(suffix)
		if FileAccess.file_exists(full) or DirAccess.dir_exists_absolute(full):
			DirAccess.remove_absolute(full)

func _block_write(p: String):
	var tmp := p + ".tmp"
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	if not DirAccess.dir_exists_absolute(tmp):
		var err := DirAccess.make_dir_absolute(tmp)
		ok(err == OK, "inject write failure dir created: %s" % tmp)

func _unblock_write(p: String):
	var tmp := p + ".tmp"
	if DirAccess.dir_exists_absolute(tmp) or FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)

func _reload(p: String) -> Lab:
	var l := Lab.new(p, true)
	l.load_save()
	return l

func _fake_win_fight(run: Run) -> Fight:
	var f := Fight.new(Circuit.FIRE, true, true, 50, 0, true, run.lab.combat_effects())
	f.enter(run.r)
	for i in f.targets.size():
		f.targets[i].hp = 0
	f.hp = 85
	f.clock = 420
	return f

func test_r01_fresh_migration_and_sanitize():
	var fdata := Lab.fresh()
	ok(fdata.has("last_boss_variant") and str(fdata.last_boss_variant) == "", "R01 fresh has last_boss_variant")
	ok(fdata.has("boss_pool_history") and fdata.boss_pool_history is Dictionary and fdata.boss_pool_history.is_empty(), "R01 fresh has boss_pool_history")
	ok(fdata.has("endless_boss_bag") and fdata.endless_boss_bag is Array and fdata.endless_boss_bag.is_empty(), "R01 fresh has endless_boss_bag")

	# Old save without the three keys
	var p_old := _temp_path("r01_old")
	_cleanup_path(p_old)
	var legacy := Lab.fresh()
	legacy.erase("last_boss_variant")
	legacy.erase("boss_pool_history")
	legacy.erase("endless_boss_bag")
	ok(Lab.write_verified(p_old, JSON.stringify(legacy, "\t")), "R01 write legacy save without boss history keys")
	var l_old := _reload(p_old)
	ok(l_old.save_error == "", "R01 legacy save loads without error")
	ok(str(l_old.data.get("last_boss_variant", "x")) == "", "R01 legacy default last_boss_variant")
	ok(l_old.data.get("boss_pool_history", null) is Dictionary and l_old.data.boss_pool_history.is_empty(), "R01 legacy default boss_pool_history")
	ok(l_old.data.get("endless_boss_bag", null) is Array and l_old.data.endless_boss_bag.is_empty(), "R01 legacy default endless_boss_bag")
	_cleanup_path(p_old)

	# Corrupted/invalid IDs filtered on load
	var p_dirty := _temp_path("r01_dirty")
	_cleanup_path(p_dirty)
	var dirty := Lab.fresh()
	dirty["last_boss_variant"] = "bogus_boss_id"
	dirty["endless_boss_bag"] = ["abyssal_whale", "fake_boss", "abyssal_whale", "iron_lung", "native:reef"]
	dirty["boss_pool_history"] = {
		"reef": "abyssal_whale",
		"bell": "native:reef", # mismatched zone
		"furnace": "native:furnace",
		"spire": "unknown_id",
		"chamber": "black_lotus",
		"endless": "native:reef", # invalid for endless
		"bad_zone": "iron_lung",
	}
	ok(Lab.write_verified(p_dirty, JSON.stringify(dirty, "\t")), "R01 write dirty boss history")
	var l_dirty := _reload(p_dirty)
	ok(l_dirty.data.last_boss_variant == "", "R01 invalid last_boss_variant cleared")
	ok(l_dirty.data.endless_boss_bag == ["abyssal_whale", "iron_lung"], "R01 endless_boss_bag deduplicated & filtered: %s" % str(l_dirty.data.endless_boss_bag))
	var ch: Dictionary = l_dirty.data.boss_pool_history
	ok(ch.get("reef", "") == "abyssal_whale", "R01 valid reef history kept")
	ok(not ch.has("bell"), "R01 mismatched native:reef under bell dropped")
	ok(ch.get("furnace", "") == "native:furnace", "R01 valid furnace native history kept")
	ok(not ch.has("spire"), "R01 unknown spire history dropped")
	ok(ch.get("chamber", "") == "black_lotus", "R01 valid chamber history kept")
	ok(not ch.has("endless"), "R01 invalid endless native entry dropped")
	ok(not ch.has("bad_zone"), "R01 unknown zone key dropped")
	_cleanup_path(p_dirty)

func test_r01_persist_reload_and_isolation():
	var p := _temp_path("r01_persist")
	_cleanup_path(p)
	var lab := Lab.new(p, true)
	lab.data.boss_wins = 5
	lab.data.bell_unlocked = true
	lab.data.furnace_unlocked = true
	lab.data.spire_unlocked = true
	lab.data.chamber_unlocked = true
	lab.data.endless_unlocked = true
	lab.data.unlocked_pressures = {"reef": 4, "bell": 4, "furnace": 4, "spire": 4, "chamber": 4}
	ok(lab.save(), "R01 initial save")

	# 1. Clear furnace depth 2 (explore pool) -> reload -> verify persisted & affects next draw
	lab.data.dive_zone = "furnace"
	lab.data.dive_pressure = 2
	lab.data.reef = {}
	var run := Run.new(lab)
	run.r.seed = 12345
	ok(run.start_room("A"), "R01 start furnace d2 room A")
	var first_variant := str(run.r.get("boss_variant", ""))
	ok(str(run.r.get("boss_pool_kind", "")) == "explore", "R01 furnace d2 is explore pool")
	ok(run.start_room("H"), "R01 enter furnace d2 room H")
	var f_h := _fake_win_fight(run)
	ok(run.settle(f_h), "R01 settle furnace d2 boss win")
	var expected_furnace := first_variant if first_variant != "" else "native:furnace"

	# Close & reload
	lab = _reload(p)
	ok(str(lab.data.boss_pool_history.get("furnace", "")) == expected_furnace, "R01 furnace explore history persisted across reload")
	ok(str(lab.data.last_boss_variant) == expected_furnace, "R01 last_boss_variant persisted across reload")

	# Next furnace d2 draws with reloaded history apply 0.5x repeat penalty (~33% repeat, neither 0% A/B nor 50%)
	var repeat_cnt := 0
	for sd in range(1, 201):
		lab.data.reef = {}
		var run2 := Run.new(lab)
		run2.r.seed = sd
		run2.freeze_segment(true)
		if str(run2.r.get("boss_variant", "")) == first_variant:
			repeat_cnt += 1
	ok(repeat_cnt > 35 and repeat_cnt < 90, "R01 reloaded furnace history applies 0.5x penalty without A/B lock (repeat=%d/200)" % repeat_cnt)

	# Per-chapter isolation: reef has its own independent explore history
	lab.data.dive_zone = "reef"
	lab.data.dive_pressure = 2
	lab.data.reef = {}
	var run_reef := Run.new(lab)
	run_reef.r.seed = 777
	ok(run_reef.start_room("A") and run_reef.start_room("H"), "R01 enter reef d2 H")
	var reef_v := str(run_reef.r.get("boss_variant", ""))
	ok(run_reef.settle(_fake_win_fight(run_reef)), "R01 settle reef d2 boss win")
	lab = _reload(p)
	ok(str(lab.data.boss_pool_history.get("furnace", "")) == expected_furnace, "R01 reef win did not overwrite furnace history")
	ok(str(lab.data.boss_pool_history.get("reef", "")) == (reef_v if reef_v != "" else "native:reef"), "R01 reef history stored separately")

	# 2. Seed endless shuffle bag & verify persistence across reloads
	lab.data.dive_zone = "endless"
	lab.data.reef = {}
	var seen_endless: Array = []
	for step_i in 3:
		lab.data.reef = {}
		var re := Run.new(lab)
		re.r.depth = 1 if step_i < 2 else 2
		re.r.seed = 500 + step_i
		ok(re.start_room("A") and re.start_room("H"), "R01 endless step %d enter H" % step_i)
		var ev := str(re.r.get("boss_variant", ""))
		ok(ev in Run.ENDLESS_EARLY_BOSSES, "R01 endless step %d in early pool: %s" % [step_i, ev])
		ok(ev not in seen_endless, "R01 endless step %d not repeated before bag reset: %s" % [step_i, ev])
		seen_endless.append(ev)
		ok(re.settle(_fake_win_fight(re)), "R01 endless step %d settle" % step_i)
		lab = _reload(p)
		ok(str(lab.data.boss_pool_history.get("endless", "")) == ev, "R01 endless history persisted step %d" % step_i)
		if step_i < 2:
			ok(lab.data.endless_boss_bag.size() == step_i + 1 and ev in lab.data.endless_boss_bag, "R01 endless bag persisted step %d: %s" % [step_i, str(lab.data.endless_boss_bag)])
		else:
			ok(lab.data.endless_boss_bag.is_empty(), "R01 endless bag cleared after seeing all 3 early bosses")

	# Add 1 boss to bag so we can verify fixed & hunt runs do not disturb it
	lab.data.reef = {}
	var re_seed := Run.new(lab)
	re_seed.r.depth = 1
	re_seed.r.seed = 888
	ok(re_seed.start_room("A") and re_seed.start_room("H") and re_seed.settle(_fake_win_fight(re_seed)), "R01 seed 1 item into endless bag")
	lab = _reload(p)
	var saved_hist: Dictionary = lab.data.boss_pool_history.duplicate(true)
	var saved_bag: Array = lab.data.endless_boss_bag.duplicate(true)
	var saved_last: String = str(lab.data.last_boss_variant)
	ok(saved_bag.size() == 1, "R01 baseline endless bag size == 1")

	# 3a. Fixed boss: main chapter depth 1 normal must NOT alter exploration history
	lab.data.dive_zone = "furnace"
	lab.data.dive_pressure = 1
	lab.data.hunt = -1
	lab.data.reef = {}
	var r_fix := Run.new(lab)
	r_fix.r.seed = 901
	ok(r_fix.start_room("A") and str(r_fix.r.get("boss_pool_kind", "")) == "fixed", "R01 furnace d1 is fixed")
	ok(r_fix.start_room("H") and r_fix.settle(_fake_win_fight(r_fix)), "R01 settle furnace d1 fixed")
	lab = _reload(p)
	ok(lab.data.boss_pool_history == saved_hist and lab.data.endless_boss_bag == saved_bag and lab.data.last_boss_variant == saved_last, "R01 fixed d1 boss does not pollute explore history or bag")

	# 3b. Hunt-locked boss: hunting furnace native boss organ in depth 2 must NOT alter exploration history
	lab.data.dive_zone = "furnace"
	lab.data.dive_pressure = 2
	lab.data.hunt = int(Fight.part_table_for("furnace")[4])
	lab.data.reef = {}
	var r_hunt := Run.new(lab)
	r_hunt.r.seed = 902
	ok(r_hunt.start_room("A") and str(r_hunt.r.get("boss_pool_kind", "")) == "hunt", "R01 hunt boss is pool_kind=hunt")
	ok(r_hunt.start_room("H") and r_hunt.settle(_fake_win_fight(r_hunt)), "R01 settle hunt boss")
	lab = _reload(p)
	ok(lab.data.boss_pool_history == saved_hist and lab.data.endless_boss_bag == saved_bag and lab.data.last_boss_variant == saved_last, "R01 hunt-locked boss does not pollute explore history or bag")
	lab.data.hunt = -1

	# 3c. Endless depth 5 fixed Sovereign must NOT alter endless history or bag
	lab.data.dive_zone = "endless"
	lab.data.reef = {}
	var r_sov := Run.new(lab)
	r_sov.r.depth = 5
	r_sov.r.seed = 903
	ok(r_sov.start_room("A") and str(r_sov.r.get("boss_pool_kind", "")) == "fixed", "R01 endless d5 is fixed")
	ok(r_sov.start_room("H") and r_sov.settle(_fake_win_fight(r_sov)), "R01 settle endless d5 Sovereign")
	lab = _reload(p)
	ok(lab.data.boss_pool_history == saved_hist and lab.data.endless_boss_bag == saved_bag and lab.data.last_boss_variant == saved_last, "R01 endless d5 fixed Sovereign does not pollute explore history or bag")

	_cleanup_path(p)

func test_r05_lab_transactions():
	var p := _temp_path("r05_lab")
	_cleanup_path(p)
	var lab := Lab.new(p, true)
	lab.data.boss_wins = 3
	lab.data.bell_unlocked = true
	lab.data.bell_wins = 2
	lab.data.furnace_unlocked = true
	lab.data.furnace_wins = 2
	lab.data.spire_unlocked = true
	lab.data.spire_wins = 2
	lab.data.chamber_unlocked = true
	lab.data.chamber_wins = 1
	lab.data.endless_unlocked = true
	lab.data.nutrition = 500
	lab.data.weapon_scrap = 500
	lab.data.mutagen_enzyme = 10
	lab.data.gift_slot = 0
	lab.data.gift_claimed = false
	lab.data.genes = {"0": true, "1": true, "2": true, "3": true, "bell_2": true}
	lab.add_catalyst("ember_slag", 20)
	lab.add_catalyst("blood_crystal", 20)
	lab.add_catalyst("aberrant_fluid", 10)
	var u0 := lab.add_organ(0, "white", "twin", "drop")
	lab.register_organ_gene(0)
	lab.equip(u0)
	# Extra copies for purify / chaos / salvage
	var u_p1 := lab.add_organ(0, "white", "", "drop")
	var u_p2 := lab.add_organ(0, "white", "", "drop")
	var u_p3 := lab.add_organ(0, "white", "", "drop")
	var u_p4 := lab.add_organ(0, "white", "", "drop")
	var u_c1 := lab.add_organ(10, "white", "", "drop")
	var u_c1_keep := lab.add_organ(10, "white", "", "drop")
	var u_c2 := lab.add_organ(1, "white", "", "drop")
	var u_c2_keep := lab.add_organ(1, "white", "", "drop")
	var _keep_refs := [u_p4, u_c1_keep, u_c2_keep]
	lab.data.samples["0"] = 20
	ok(lab.save(), "R05 lab fixture initial save")

	# 1. claim_gift failure -> rollback -> retry -> reload
	_block_write(p)
	ok(not lab.claim_gift("return_rend"), "R05 claim_gift returns false on save fail")
	ok(int(lab.data.sockets[0]) == 0 and not bool(lab.data.gift_claimed), "R05 claim_gift rolled back memory")
	ok("失败" in lab.message, "R05 claim_gift failure message shown")
	_unblock_write(p)
	ok(lab.claim_gift("return_rend"), "R05 claim_gift retry succeeds")
	lab = _reload(p)
	ok(int(lab.data.sockets[0]) == 3 and bool(lab.data.gift_claimed) and str(lab.organ(u0).choices.get("3", "")) == "return_rend", "R05 claim_gift persisted after reload")

	# 2. upgrade (升槽) failure -> rollback -> retry -> reload
	var nut_before := int(lab.data.nutrition)
	var sock_before := int(lab.data.sockets[0])
	var spent_before := int(lab.data.spent[0])
	_block_write(p)
	ok(not lab.upgrade(0), "R05 upgrade returns false on save fail")
	ok(int(lab.data.nutrition) == nut_before and int(lab.data.sockets[0]) == sock_before and int(lab.data.spent[0]) == spent_before, "R05 upgrade rolled back nutrition/sockets/spent")
	ok("失败" in lab.message, "R05 upgrade shows failure message")
	_unblock_write(p)
	ok(lab.upgrade(0), "R05 upgrade retry succeeds")
	lab = _reload(p)
	ok(int(lab.data.sockets[0]) == sock_before + 1 and int(lab.data.nutrition) == nut_before - Lab.COSTS[sock_before], "R05 upgrade persisted single charge after reload")

	# 3. choose_branch (分支) failure -> rollback -> retry -> reload
	_block_write(p)
	ok(not lab.choose_branch(u0, "pierce_burn_3", 3), "R05 choose_branch returns false on save fail")
	ok(str(lab.organ(u0).choices.get("3", "")) == "return_rend" and str(lab.combat_effects()[0].branch) == "return_rend", "R05 choose_branch rolled back organ and preset slot_settings")
	_unblock_write(p)
	ok(lab.choose_branch(u0, "pierce_burn_3", 3), "R05 choose_branch retry succeeds")
	lab = _reload(p)
	ok(str(lab.organ(u0).choices.get("3", "")) == "pierce_burn_3" and str(lab.combat_effects()[0].branch) == "pierce_burn_3", "R05 choose_branch persisted after reload")

	# 4. start_trait_reroll & resolve_trait_reroll (洗练)
	nut_before = int(lab.data.nutrition)
	var cat_before := lab.catalyst_count("ember_slag")
	_block_write(p)
	ok(lab.start_trait_reroll(u0, "ember_slag", 42).is_empty(), "R05 start_trait_reroll fails on save fail")
	ok(int(lab.data.nutrition) == nut_before and lab.catalyst_count("ember_slag") == cat_before and lab.data.pending_reroll.is_empty(), "R05 start_trait_reroll rolled back")
	_unblock_write(p)
	var rr := lab.start_trait_reroll(u0, "ember_slag", 42)
	ok(not rr.is_empty(), "R05 start_trait_reroll retry succeeds")
	var new_trait := str(rr.new_trait)
	_block_write(p)
	ok(not lab.resolve_trait_reroll(true), "R05 resolve_trait_reroll fails on save fail")
	ok(str(lab.organ(u0).innate_trait) == "twin" and not lab.data.pending_reroll.is_empty(), "R05 resolve_trait_reroll rolled back")
	_unblock_write(p)
	ok(lab.resolve_trait_reroll(true), "R05 resolve_trait_reroll retry succeeds")
	lab = _reload(p)
	ok(str(lab.organ(u0).innate_trait) == new_trait and lab.data.pending_reroll.is_empty() and int(lab.data.nutrition) == nut_before - 4 and lab.catalyst_count("ember_slag") == cat_before - 1, "R05 reroll persisted once after reload")

	# 5. convert_faction (转系)
	nut_before = int(lab.data.nutrition)
	cat_before = lab.catalyst_count("blood_crystal")
	_block_write(p)
	ok(not lab.convert_faction(u0, "blood_crystal"), "R05 convert_faction fails on save fail")
	ok(int(lab.data.nutrition) == nut_before and lab.catalyst_count("blood_crystal") == cat_before and str(lab.organ(u0).faction_variant) == "wild", "R05 convert_faction rolled back")
	_unblock_write(p)
	ok(lab.convert_faction(u0, "blood_crystal"), "R05 convert_faction retry succeeds")
	lab = _reload(p)
	ok(str(lab.organ(u0).faction_variant) == "heretic_lab" and int(lab.data.nutrition) == nut_before - 6 and lab.catalyst_count("blood_crystal") == cat_before - 3, "R05 convert_faction persisted once")

	# 6. purify_organs (升品/提纯)
	var org_cnt: int = lab.data.organs.size()
	cat_before = lab.catalyst_count("ember_slag")
	_block_write(p)
	ok(lab.purify_organs([u_p1, u_p2, u_p3], "ember_slag") < 0, "R05 purify_organs fails on save fail")
	ok(lab.data.organs.size() == org_cnt and lab.catalyst_count("ember_slag") == cat_before and not lab.organ(u_p1).is_empty(), "R05 purify_organs rolled back materials & catalysts")
	_unblock_write(p)
	var pur_uid := lab.purify_organs([u_p1, u_p2, u_p3], "ember_slag")
	ok(pur_uid > 0, "R05 purify_organs retry succeeds")
	lab = _reload(p)
	ok(not lab.organ(pur_uid).is_empty() and str(lab.organ(pur_uid).rarity) == "blue" and lab.data.organs.size() == org_cnt - 2 and lab.catalyst_count("ember_slag") == cat_before - 2, "R05 purify_organs persisted once")

	# 7. chaos_stitch (合成/混沌缝合)
	org_cnt = lab.data.organs.size()
	var fluid_before := lab.catalyst_count("aberrant_fluid")
	_block_write(p)
	ok(lab.chaos_stitch([u_c1, u_c2], 10) < 0, "R05 chaos_stitch fails on save fail")
	ok(lab.data.organs.size() == org_cnt and lab.catalyst_count("aberrant_fluid") == fluid_before and not lab.organ(u_c1).is_empty(), "R05 chaos_stitch rolled back")
	_unblock_write(p)
	var ch_uid := lab.chaos_stitch([u_c1, u_c2], 10)
	ok(ch_uid > 0, "R05 chaos_stitch retry succeeds")
	lab = _reload(p)
	ok(not lab.organ(ch_uid).is_empty() and lab.data.organs.size() == org_cnt - 1 and lab.catalyst_count("aberrant_fluid") == fluid_before - 1, "R05 chaos_stitch persisted once")

	# 8. clone (克隆)
	org_cnt = lab.data.organs.size()
	var samp_before := lab.samples_of(0)
	_block_write(p)
	ok(not lab.clone(0), "R05 clone fails on save fail")
	ok(lab.data.organs.size() == org_cnt and lab.samples_of(0) == samp_before and not bool(lab.data.clone_free_used), "R05 clone rolled back")
	_unblock_write(p)
	ok(lab.clone(0), "R05 clone retry succeeds")
	lab = _reload(p)
	ok(lab.data.organs.size() == org_cnt + 1 and bool(lab.data.clone_free_used), "R05 clone persisted once")

	# 9. start_culture & resolve_aberrant_culture (培养)
	nut_before = int(lab.data.nutrition)
	_block_write(p)
	ok(lab.start_culture("drill_stomach", null, "", 77, "aberrant", 0).is_empty(), "R05 start_culture fails on save fail")
	ok(lab.data.cultures.is_empty() and not bool(lab.data.culture_tutorial_used) and int(lab.data.nutrition) == nut_before, "R05 start_culture rolled back")
	_unblock_write(p)
	var cproj := lab.start_culture("drill_stomach", null, "", 77, "aberrant", 0)
	ok(not cproj.is_empty(), "R05 start_culture retry succeeds")
	var adv := lab.advance_culture("ev_mature_1", 100, false, {}, 3, "", 0, true)
	ok(bool(adv.get("matured", false)), "R05 aberrant culture matured to awaiting_choice")
	org_cnt = lab.data.organs.size()
	_block_write(p)
	ok(lab.resolve_aberrant_culture(str(cproj.project_id), true) < 0, "R05 resolve_aberrant_culture fails on save fail")
	ok(lab.data.organs.size() == org_cnt and not lab.awaiting_culture().is_empty(), "R05 resolve_aberrant_culture rolled back")
	_unblock_write(p)
	var c_uid := lab.resolve_aberrant_culture(str(cproj.project_id), true)
	ok(c_uid > 0, "R05 resolve_aberrant_culture retry succeeds")
	lab = _reload(p)
	ok(not lab.organ(c_uid).is_empty() and lab.awaiting_culture().is_empty(), "R05 culture organ persisted once")

	# 10. mutate_organ_instinct (诱变研究)
	nut_before = int(lab.data.nutrition)
	var enz_before := int(lab.data.mutagen_enzyme)
	_block_write(p)
	ok(lab.mutate_organ_instinct(u0, 11) == "", "R05 mutate_organ_instinct fails on save fail")
	ok(int(lab.data.nutrition) == nut_before and int(lab.data.mutagen_enzyme) == enz_before and lab.organ_rare_instincts(lab.organ(u0)).is_empty(), "R05 mutate_organ_instinct rolled back")
	_unblock_write(p)
	var rare_k := lab.mutate_organ_instinct(u0, 11)
	ok(rare_k != "", "R05 mutate_organ_instinct retry succeeds")
	lab = _reload(p)
	ok(rare_k in lab.organ_rare_instincts(lab.organ(u0)) and int(lab.data.mutagen_enzyme) == enz_before - Lab.MUTAGEN_COST, "R05 mutate_organ_instinct persisted once")

	# 11. sign_hunt_contract (无尽契约)
	nut_before = int(lab.data.nutrition)
	_block_write(p)
	ok(not lab.sign_hunt_contract(0, "bone_court", ""), "R05 sign_hunt_contract fails on save fail")
	ok(int(lab.data.nutrition) == nut_before and not lab.contract_active(), "R05 sign_hunt_contract rolled back")
	_unblock_write(p)
	ok(lab.sign_hunt_contract(0, "bone_court", ""), "R05 sign_hunt_contract retry succeeds")
	lab = _reload(p)
	ok(lab.contract_active() and int(lab.data.nutrition) == nut_before - Lab.CONTRACT_COST, "R05 sign_hunt_contract persisted once")

	# 12. salvage_organ (分解)
	nut_before = int(lab.data.nutrition)
	org_cnt = lab.data.organs.size()
	_block_write(p)
	ok(lab.salvage_organ(u_p4) == 0, "R05 salvage_organ fails on save fail")
	ok(lab.data.organs.size() == org_cnt and int(lab.data.nutrition) == nut_before and not lab.organ(u_p4).is_empty(), "R05 salvage_organ rolled back")
	_unblock_write(p)
	var sgain := lab.salvage_organ(u_p4)
	ok(sgain > 0, "R05 salvage_organ retry succeeds")
	lab = _reload(p)
	ok(lab.organ(u_p4).is_empty() and int(lab.data.nutrition) == nut_before + sgain, "R05 salvage_organ persisted once")

	# 13. Weapon set / upgrade / promote (武装装配/强化/升品)
	var scrap_before := int(lab.data.weapon_scrap)
	_block_write(p)
	ok(not lab.set_weapon(0, "cleaver"), "R05 set_weapon fails on save fail")
	ok(lab.weapon_at(0) == "", "R05 set_weapon rolled back")
	ok(not lab.upgrade_weapon("cleaver"), "R05 upgrade_weapon fails on save fail")
	ok(int(lab.data.weapon_scrap) == scrap_before and lab.weapon_info("cleaver").level == 0, "R05 upgrade_weapon rolled back")
	ok(not lab.promote_weapon("cleaver"), "R05 promote_weapon fails on save fail")
	ok(int(lab.data.weapon_scrap) == scrap_before and lab.weapon_info("cleaver").quality == "white", "R05 promote_weapon rolled back")
	_unblock_write(p)
	ok(lab.set_weapon(0, "cleaver") and lab.upgrade_weapon("cleaver") and lab.promote_weapon("cleaver"), "R05 weapon ops retry succeed")
	lab = _reload(p)
	ok(lab.weapon_at(0) == "cleaver" and lab.weapon_info("cleaver").level == 1 and lab.weapon_info("cleaver").quality == "green", "R05 weapon ops persisted after reload")

	_cleanup_path(p)

func test_r05_reef_run_transactions():
	var p := _temp_path("r05_run")
	_cleanup_path(p)
	var lab := Lab.new(p, true)
	lab.data.boss_wins = 2
	lab.data.bell_unlocked = true
	lab.data.unlocked_pressures = {"reef": 3, "bell": 2, "furnace": 0, "spire": 0, "chamber": 0}
	var u0 := lab.add_organ(0, "white", "", "drop")
	lab.equip(u0)
	lab.put_growth(u0)
	lab.data.dive_zone = "reef"
	lab.data.dive_pressure = 2
	ok(lab.save(), "R05 run fixture initial save")

	var run := Run.new(lab)
	var trip_alias: Dictionary = run.r # mimics reef.gd: trip = journey.r
	run.r.seed = 2026

	# 1. start_room failure -> stays on start, no room transition
	_block_write(p)
	ok(not run.start_room("A"), "R05 start_room returns false on save fail")
	ok(str(trip_alias.phase) == "start" and int(trip_alias.attempt) == 0 and lab.data.reef.is_empty(), "R05 start_room rolled back trip_alias and lab.data.reef")
	_unblock_write(p)
	ok(run.start_room("A"), "R05 start_room retry succeeds")
	ok(str(trip_alias.phase) == "fight" and str(trip_alias.room) == "A", "R05 start_room entered fight")

	# 2. Normal room settle failure -> stays in fight, no loot, no settled_rooms entry -> retry succeeds -> idempotent
	var f_a := _fake_win_fight(run)
	var org_pre: int = lab.data.organs.size()
	var scrap_pre := int(lab.data.weapon_scrap)
	_block_write(p)
	ok(not run.settle(f_a), "R05 settle room A returns false on save fail")
	ok(str(trip_alias.phase) == "fight" and trip_alias.settled_rooms.is_empty(), "R05 settle room A did not advance phase or mark settled")
	ok(lab.data.organs.size() == org_pre and int(lab.data.weapon_scrap) == scrap_pre, "R05 settle room A rolled back loot")
	_unblock_write(p)
	ok(run.settle(f_a), "R05 settle room A retry succeeds")
	ok(str(trip_alias.phase) == "fork" and trip_alias.settled_rooms.size() == 1, "R05 settle room A advanced to fork")
	var org_after_a: int = lab.data.organs.size()
	var scrap_after_a := int(lab.data.weapon_scrap)
	ok(not run.settle(f_a), "R05 second settle room A after phase change is no-op")
	lab = _reload(p)
	ok(lab.data.organs.size() == org_after_a and int(lab.data.weapon_scrap) == scrap_after_a and str(lab.data.reef.phase) == "fork", "R05 room A persisted exactly once")

	# 3. G room settle (with offer_mutations inside) + claim_mutation failure -> rollback -> retry
	run = Run.new(lab)
	trip_alias = run.r
	ok(run.start_room("G"), "R05 enter room G")
	var f_g := _fake_win_fight(run)
	_block_write(p)
	ok(not run.settle(f_g), "R05 settle room G fails on save fail")
	ok(str(trip_alias.phase) == "fight" and trip_alias.pending_mutation_offer.is_empty(), "R05 settle room G rolled back mutation offer and phase")
	_unblock_write(p)
	ok(run.settle(f_g), "R05 settle room G retry succeeds")
	ok(str(trip_alias.phase) == "mutate" and not trip_alias.pending_mutation_offer.is_empty(), "R05 settle room G entered mutate")
	var pick_mid := str(trip_alias.pending_mutation_offer[0])
	_block_write(p)
	ok(not run.claim_mutation(pick_mid), "R05 claim_mutation fails on save fail")
	ok(str(trip_alias.phase) == "mutate" and trip_alias.mutations.is_empty() and trip_alias.claimed_nodes.is_empty(), "R05 claim_mutation rolled back")
	_unblock_write(p)
	ok(run.claim_mutation(pick_mid), "R05 claim_mutation retry succeeds")
	ok(str(trip_alias.phase) == "H" and pick_mid in trip_alias.mutations, "R05 claim_mutation advanced to H")

	# 4. Boss room H settle failure -> rollback boss_wins / nutrition / organs / boss_pool_history -> retry -> reload
	ok(run.start_room("H"), "R05 enter room H")
	var f_h := _fake_win_fight(run)
	var bw_pre := int(lab.data.boss_wins)
	var nut_pre := int(lab.data.nutrition)
	var hist_pre: Dictionary = lab.data.boss_pool_history.duplicate(true)
	var org_h_pre: int = lab.data.organs.size()
	_block_write(p)
	ok(not run.settle(f_h), "R05 settle boss H fails on save fail")
	ok(str(trip_alias.phase) == "fight" and int(lab.data.boss_wins) == bw_pre and int(lab.data.nutrition) == nut_pre and lab.data.organs.size() == org_h_pre and lab.data.boss_pool_history == hist_pre, "R05 settle boss H rolled back all rewards & history")
	_unblock_write(p)
	ok(run.settle(f_h), "R05 settle boss H retry succeeds")
	ok(str(trip_alias.phase) == "bell" and int(lab.data.boss_wins) == bw_pre + 1 and int(lab.data.nutrition) > nut_pre, "R05 settle boss H advanced to bell with rewards")
	var bw_post := int(lab.data.boss_wins)
	var nut_post := int(lab.data.nutrition)
	var org_h_post: int = lab.data.organs.size()
	lab = _reload(p)
	ok(int(lab.data.boss_wins) == bw_post and int(lab.data.nutrition) == nut_post and lab.data.organs.size() == org_h_post and str(lab.data.reef.phase) == "bell", "R05 boss H rewards persisted exactly once")

	# 5. request_continue / deeper failure -> rollback -> retry -> finish failure -> rollback -> retry
	run = Run.new(lab)
	trip_alias = run.r
	var depth_pre := int(trip_alias.depth)
	_block_write(p)
	ok(not run.deeper(), "R05 deeper fails on save fail")
	ok(int(trip_alias.depth) == depth_pre and str(trip_alias.phase) == "bell", "R05 deeper rolled back depth & phase")
	_unblock_write(p)
	ok(run.deeper(), "R05 deeper retry succeeds")
	ok(int(trip_alias.depth) == depth_pre + 1 and str(trip_alias.phase) == "fight", "R05 deeper advanced depth & entered room A")

	# Return to bell state to test finish(instinct) rollback & retry
	run.r.phase = "bell"
	ok(run.checkpoint(), "R05 checkpoint bell before finish test")
	ok("irritable" in run.candidates(), "R05 growth has irritable candidate")
	_block_write(p)
	ok(not run.finish("irritable"), "R05 finish fails on save fail")
	ok(not lab.data.reef.is_empty() and lab.growth_active() and "irritable" not in lab.species_instincts(0), "R05 finish rolled back reef & growth")
	_unblock_write(p)
	ok(run.finish("irritable"), "R05 finish retry succeeds")
	lab = _reload(p)
	ok(lab.data.reef.is_empty() and not lab.growth_active() and "irritable" in lab.species_instincts(0), "R05 finish persisted cleanly after reload")

	_cleanup_path(p)

func _init():
	test_r01_fresh_migration_and_sanitize()
	test_r01_persist_reload_and_isolation()
	test_r05_lab_transactions()
	test_r05_reef_run_transactions()
	print("R01_R05_TESTS: checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
