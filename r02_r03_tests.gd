extends SceneTree

const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")
const Report = preload("res://battle_report.gd")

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
	return "user://r02_r03_%s_%d_%d.json" % [tag, Time.get_ticks_usec(), _seq]

func _cleanup_path(p: String):
	for suffix in ["", ".prev", ".tmp", ".v1.bak"]:
		var full: String = p + str(suffix)
		if FileAccess.file_exists(full) or DirAccess.dir_exists_absolute(full):
			DirAccess.remove_absolute(full)

func _reload(p: String) -> Lab:
	var l := Lab.new(p, true)
	l.load_save()
	return l

func _fake_boss_fight(run: Run, won: bool, break_part: int = -1) -> Fight:
	var f := Fight.new(Circuit.FIRE, true, true, 50, 0, true, run.lab.combat_effects())
	f.review = Report.new()
	f.enter(run.r)
	if break_part in [4, 5]:
		f.torn.append(break_part)
		f.review.torn[0] = 1
	if won:
		for i in f.targets.size():
			f.targets[i].hp = 0
		f.hp = 82
	else:
		f.review.wound(320, 40, 0, "首领重击")
		f.hp = 0
	f.clock = 480
	return f

func _sim_record_explore_history(lab: Lab, zone: String, depth: int, chosen: String):
	var hist: Dictionary = lab.data.boss_pool_history
	if zone == "endless":
		hist["endless"] = chosen
		lab.data.last_boss_variant = chosen
		var bag: Array = lab.data.endless_boss_bag
		if chosen not in bag:
			bag.append(chosen)
		var pool: Array = Run.ENDLESS_EARLY_BOSSES if depth <= 2 else Run.ENDLESS_FULL_BOSSES
		var all_seen := true
		for pid in pool:
			if pid not in bag:
				all_seen = false
				break
		if all_seen:
			bag.clear()
		lab.data.endless_boss_bag = bag
	else:
		var entry: String = chosen if chosen != "" else ("native:" + zone)
		hist[zone] = entry
		lab.data.last_boss_variant = entry
	lab.data.boss_pool_history = hist

func test_r02_continuous_1200_draws():
	var lab := Lab.new("", false)
	lab.data.boss_wins = 5
	lab.data.bell_unlocked = true
	lab.data.furnace_unlocked = true
	lab.data.spire_unlocked = true
	lab.data.chamber_unlocked = true
	lab.data.endless_unlocked = true
	lab.data.unlocked_pressures = {"reef": 4, "bell": 4, "furnace": 4, "spire": 4, "chamber": 4}
	lab.data.hunt = -1

	const N := 1200

	# 1. Main chapter depth 2 (furnace): 0.5x repeat penalty -> ~50% variant, ~33% repeat (NOT 0% A/B!)
	lab.data.boss_pool_history = {}
	lab.data.last_boss_variant = ""
	lab.data.dive_zone = "furnace"
	lab.data.dive_pressure = 2
	var d2_alt := 0
	var d2_repeats := 0
	var prev := "__none__"
	for i in range(1, N + 1):
		lab.data.reef = {}
		var rn := Run.new(lab)
		rn.r.seed = 10000 + i * 37
		rn.freeze_segment(true)
		var chosen := str(rn.r.boss_variant)
		if chosen == "iron_lung":
			d2_alt += 1
		if i > 1 and chosen == prev:
			d2_repeats += 1
		prev = chosen
		_sim_record_explore_history(lab, "furnace", 2, chosen)
	var d2_alt_pct := float(d2_alt) * 100.0 / float(N)
	var d2_rep_pct := float(d2_repeats) * 100.0 / float(N - 1)
	ok(d2_alt_pct >= 44.0 and d2_alt_pct <= 56.0, "R02 furnace d2 variant share ~50%% (got %.2f%%)" % d2_alt_pct)
	ok(d2_rep_pct >= 25.0 and d2_rep_pct <= 42.0, "R02 furnace d2 consecutive repeat ~33%%, non-A/B & penalized (got %.2f%%)" % d2_rep_pct)

	# 2. Main chapter depth 4 (furnace Forbidden): calibrated to ~70% actual variant share with real history
	lab.data.boss_pool_history = {}
	lab.data.last_boss_variant = ""
	lab.data.dive_zone = "furnace"
	lab.data.dive_pressure = 4
	var d4_alt := 0
	var d4_alt_rep := 0
	var d4_nat_rep := 0
	prev = "__none__"
	for i in range(1, N + 1):
		lab.data.reef = {}
		var rn := Run.new(lab)
		rn.r.seed = 50000 + i * 53
		rn.freeze_segment(true)
		var chosen := str(rn.r.boss_variant)
		if chosen == "iron_lung":
			d4_alt += 1
		if i > 1 and chosen == prev:
			if chosen == "iron_lung":
				d4_alt_rep += 1
			else:
				d4_nat_rep += 1
		prev = chosen
		_sim_record_explore_history(lab, "furnace", 4, chosen)
	var d4_alt_pct := float(d4_alt) * 100.0 / float(N)
	ok(d4_alt_pct >= 65.0 and d4_alt_pct <= 75.0, "R02 furnace d4 Forbidden calibrated to ~70%% actual share (got %.2f%%)" % d4_alt_pct)
	ok(d4_alt_rep > 0 and d4_nat_rep > 0, "R02 furnace d4 allows natural repeats for both native and variant (alt_rep=%d nat_rep=%d)" % [d4_alt_rep, d4_nat_rep])

	# 3. Chamber depth 4 (3 candidates: native + rogue_sculptor + black_lotus): calibrated ~70% total variant
	lab.data.boss_pool_history = {}
	lab.data.last_boss_variant = ""
	lab.data.dive_zone = "chamber"
	lab.data.dive_pressure = 4
	var ch_rogue := 0
	var ch_lotus := 0
	for i in range(1, N + 1):
		lab.data.reef = {}
		var rn := Run.new(lab)
		rn.r.seed = 90000 + i * 71
		rn.freeze_segment(true)
		var chosen := str(rn.r.boss_variant)
		if chosen == "rogue_sculptor":
			ch_rogue += 1
		elif chosen == "black_lotus":
			ch_lotus += 1
		_sim_record_explore_history(lab, "chamber", 4, chosen)
	var ch_var_pct := float(ch_rogue + ch_lotus) * 100.0 / float(N)
	ok(ch_var_pct >= 65.0 and ch_var_pct <= 75.0, "R02 chamber d4 total variant share ~70%% (got %.2f%%, rogue=%d lotus=%d)" % [ch_var_pct, ch_rogue, ch_lotus])
	ok(ch_rogue >= 330 and ch_lotus >= 330, "R02 chamber d4 splits evenly between rogue_sculptor and black_lotus (%d vs %d)" % [ch_rogue, ch_lotus])

	# 4. Endless continuous 1200 draws (>=3 candidates -> strictly 0 consecutive repeats)
	lab.data.boss_pool_history = {}
	lab.data.last_boss_variant = ""
	lab.data.endless_boss_bag = []
	lab.data.dive_zone = "endless"
	var end_consec := 0
	var end_counts := {}
	prev = "__none__"
	for i in range(1, N + 1):
		lab.data.reef = {}
		var rn := Run.new(lab)
		# Alternate across non-5th floors (depths 1,2,3,4,6,7,8,9...)
		var dep: int = 1 if (i % 4 == 1) else (2 if (i % 4 == 2) else (3 if (i % 4 == 3) else 4))
		rn.r.depth = dep
		rn.r.seed = 150000 + i * 29
		rn.freeze_segment(true)
		var chosen := str(rn.r.boss_variant)
		if i > 1 and chosen == prev:
			end_consec += 1
		prev = chosen
		end_counts[chosen] = int(end_counts.get(chosen, 0)) + 1
		_sim_record_explore_history(lab, "endless", dep, chosen)
	ok(end_consec == 0, "R02 endless >=3 candidates has strictly 0 consecutive repeats across %d draws (got %d)" % [N, end_consec])
	ok(end_counts.size() == Run.ENDLESS_FULL_BOSSES.size(), "R02 endless draws cover all %d bosses" % Run.ENDLESS_FULL_BOSSES.size())

func _find_seed_for_variant(lab: Lab, zone: String, depth: int, want_variant: String) -> int:
	for sd in range(1, 500):
		lab.data.reef = {}
		var tmp := Run.new(lab)
		tmp.r.zone = zone
		tmp.r.depth = depth
		tmp.r.seed = sd
		tmp.freeze_segment(true)
		if str(tmp.r.boss_variant) == want_variant:
			return sd
	return -1

func test_r03_reveal_no_leak_rewards_and_report():
	var p := _temp_path("r03_full")
	_cleanup_path(p)
	var lab := Lab.new(p, true)
	lab.data.boss_wins = 3
	lab.data.bell_unlocked = true
	lab.data.furnace_unlocked = true
	lab.data.unlocked_pressures = {"reef": 4, "bell": 4, "furnace": 4, "spire": 0, "chamber": 0}
	var u0 := lab.add_organ(0, "white", "", "drop")
	lab.equip(u0)
	ok(lab.collect_work(0), "R03 collect gallery work 0 for milestone check")
	ok(lab.wear_work(0), "R03 wear gallery work 0")
	lab.data.dive_zone = "reef"
	lab.data.dive_pressure = 2
	ok(lab.save(), "R03 initial save")

	var sd_whale := _find_seed_for_variant(lab, "reef", 2, "abyssal_whale")
	var sd_native := _find_seed_for_variant(lab, "reef", 2, "")
	ok(sd_whale > 0 and sd_native > 0, "R03 found seeds for whale (%d) and native (%d)" % [sd_whale, sd_native])

	# 1. Default 明牌 mode: shows real variant boss & its real limbs before entering H
	lab.data.reef = {}
	var r_open := Run.new(lab)
	r_open.r.seed = sd_whale
	r_open.freeze_segment(true)
	ok(not bool(r_open.r.boss_blind) and not r_open.boss_is_hidden(), "R03 default high pressure is 明牌")
	ok(r_open.room_name("H") == "苍溟胎鲸", "R03 明牌 shows real variant boss name: %s" % r_open.room_name("H"))
	ok(r_open.boss_limb_name(4) == "发光骨颚触鞭" and r_open.boss_limb_name(5) == "深海育卵胎囊", "R03 明牌 shows real variant boss limbs")

	# Anti-peek: toggling blind after seeing 明牌 saves preference for NEXT run, does NOT make current run blind
	ok(r_open.can_toggle_boss_blind(), "R03 start page allows toggling blind pref")
	ok(r_open.toggle_boss_blind(), "R03 toggle_boss_blind from 明牌 succeeds")
	ok(not bool(r_open.r.boss_blind) and not r_open.boss_is_hidden(), "R03 anti-peek: already-public run stays 明牌")
	ok(lab.boss_blind_enabled("reef"), "R03 preference persisted to 暗牌 for next run")
	# Defeating 明牌 boss does NOT grant blind-box enzyme bonus
	var enz_before_open := int(lab.data.mutagen_enzyme)
	ok(r_open.start_room("H"), "R03 enter H in 明牌")
	ok(r_open.settle(_fake_boss_fight(r_open, true, 4)), "R03 settle 明牌 whale win")
	ok(int(lab.data.mutagen_enzyme) == enz_before_open, "R03 明牌 win grants no blind-box enzyme bonus")

	# 2. 暗牌 mode (whale): zero leakage before H, toggle-to-open reveals without re-rolling
	lab = _reload(p)
	ok(lab.boss_blind_enabled("reef"), "R03 暗牌 preference survived reload")
	lab.data.reef = {}
	var r_blind := Run.new(lab)
	r_blind.r.seed = sd_whale
	r_blind.freeze_segment(true)
	ok(bool(r_blind.r.boss_blind) and r_blind.boss_is_hidden(), "R03 暗牌 run starts hidden")
	ok(r_blind.room_name("H") == "未知首领（暗牌）", "R03 暗牌 hides H room name")
	ok(r_blind.boss_limb_name(4) == "未知部位 Ⅰ" and r_blind.boss_limb_name(5) == "未知部位 Ⅱ", "R03 暗牌 hides boss limb names (no leak!)")
	var pv_h := r_blind.room_preview("H")
	ok(str(pv_h.get("summary", "")) == "未知首领（暗牌）", "R03 room_preview(H) does not leak hidden boss name")

	# Test 暗牌 -> 明牌 toggle reveals SAME boss_variant (anti-SL)
	var r_flip := Run.new(lab)
	r_flip.r.seed = sd_whale
	r_flip.freeze_segment(true)
	ok(r_flip.toggle_boss_blind(), "R03 toggle 暗牌 -> 明牌 succeeds")
	ok(str(r_flip.r.boss_variant) == "abyssal_whale" and not r_flip.boss_is_hidden() and r_flip.room_name("H") == "苍溟胎鲸", "R03 暗牌 -> 明牌 reveals same boss without re-roll")

	# 3. 暗牌 first entry to H -> permanent reveal -> LOSS -> reload -> real boss & parts in report
	ok(lab.set_boss_blind_mode("reef", true), "R03 re-enable 暗牌")
	lab.data.reef = {}
	var r_loss := Run.new(lab)
	r_loss.r.seed = sd_whale
	ok(r_loss.start_room("A"), "R03 start room A in 暗牌")
	ok(r_loss.boss_is_hidden() and r_loss.boss_limb_name(4) == "未知部位 Ⅰ", "R03 still hidden before entering H")
	ok(r_loss.start_room("H"), "R03 first entry to H")
	ok(not r_loss.boss_is_hidden() and bool(r_loss.r.boss_revealed), "R03 permanently revealed upon entering H")
	ok(r_loss.room_name("H") == "苍溟胎鲸", "R03 real boss name shown during H fight")
	ok(r_loss.settle(_fake_boss_fight(r_loss, false)), "R03 settle H loss")
	ok(str(r_loss.r.phase) == "lost" and r_loss.room_name("H") == "苍溟胎鲸", "R03 real boss name persists in lost phase")
	lab = _reload(p)
	var r_loss_re := Run.new(lab)
	ok(bool(r_loss_re.r.boss_revealed) and not r_loss_re.boss_is_hidden() and r_loss_re.room_name("H") == "苍溟胎鲸", "R03 revealed state & real boss name survive reload after loss")
	var rep_loss: Dictionary = lab.data.last_review
	ok(Report.valid(rep_loss) and str(rep_loss.place) == "苍溟胎鲸" and str(rep_loss.get("boss_name", "")) == "苍溟胎鲸", "R03 loss battle report shows real boss name")
	ok(rep_loss.get("boss_parts", []) == ["发光骨颚触鞭", "深海育卵胎囊"], "R03 loss battle report shows real boss parts: %s" % str(rep_loss.get("boss_parts", [])))

	# 4. 暗牌 WIN against VARIANT boss -> permanent reveal, enzyme +1, battle report + gallery milestone real name
	lab.data.reef = {}
	var r_win_v := Run.new(lab)
	r_win_v.r.seed = sd_whale
	ok(r_win_v.start_room("A") and r_win_v.start_room("H"), "R03 暗牌 whale win enter H")
	var enz_pre_v := int(lab.data.mutagen_enzyme)
	ok(r_win_v.settle(_fake_boss_fight(r_win_v, true, 4)), "R03 settle 暗牌 whale win")
	ok(int(lab.data.mutagen_enzyme) == enz_pre_v + 1, "R03 暗牌 variant boss win grants enzyme +1")
	ok(str(r_win_v.r.phase) == "bell" and r_win_v.room_name("H") == "苍溟胎鲸", "R03 bell phase shows real boss name")
	lab = _reload(p)
	var r_win_v_re := Run.new(lab)
	ok(r_win_v_re.room_name("H") == "苍溟胎鲸", "R03 reloaded bell phase shows real boss name")
	var rep_v: Dictionary = lab.data.last_review
	ok(str(rep_v.place) == "苍溟胎鲸" and rep_v.get("boss_broken_parts", []) == ["发光骨颚触鞭"], "R03 win report records real boss & broken part")
	var ms_hist: Array = lab.data.gallery[0].milestones.history
	ok(not ms_hist.is_empty() and str(ms_hist[0].boss) == "苍溟胎鲸", "R03 gallery milestone records real boss name (got %s)" % (str(ms_hist[0].boss) if not ms_hist.is_empty() else "empty"))

	# 5. 暗牌 WIN against NATIVE boss -> EQUAL risk reward (enzyme +1) & real native boss name/parts
	lab.data.boss_pool_history = {}
	lab.data.last_boss_variant = ""
	lab.data.reef = {}
	var r_win_n := Run.new(lab)
	r_win_n.r.seed = sd_native
	ok(r_win_n.start_room("A"), "R03 暗牌 native run start A")
	ok(str(r_win_n.r.boss_variant) == "" and bool(r_win_n.r.boss_blind) and r_win_n.boss_is_hidden(), "R03 暗牌 native boss is hidden before H")
	ok(r_win_n.boss_limb_name(4) == "未知部位 Ⅰ", "R03 暗牌 native boss hides native limb name before H")
	ok(r_win_n.start_room("H"), "R03 暗牌 native boss enter H")
	var enz_pre_n := int(lab.data.mutagen_enzyme)
	ok(r_win_n.settle(_fake_boss_fight(r_win_n, true, 5)), "R03 settle 暗牌 native boss win")
	ok(int(lab.data.mutagen_enzyme) == enz_pre_n + 1, "R03 暗牌 native boss win grants EQUAL enzyme +1 risk reward")
	lab = _reload(p)
	var rep_n: Dictionary = lab.data.last_review
	ok(str(rep_n.place) == "铆骨司闸官" and rep_n.get("boss_parts", []) == ["肉钻", "锯盾"] and rep_n.get("boss_broken_parts", []) == ["锯盾"], "R03 native win report shows real boss & parts")

	_cleanup_path(p)

func _init():
	test_r02_continuous_1200_draws()
	test_r03_reveal_no_leak_rewards_and_report()
	print("R02_R03_TESTS: checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
