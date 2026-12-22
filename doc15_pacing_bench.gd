extends SceneTree
# 15 号方案 §6–7 战斗节奏与续航对照基准脚本（无头运行，不写磁盘存档）
# 涵盖：
#   Part 1: 骨钟母巢套种子 107 精准复盘（B 路 D 房 & C 路 C 房）+ 破拆偏好对照
#   Part 2: 单变量试验 1 —— 分层耐久对照 (legacy_slow / fast_only / current / tiered)
#   Part 3: 单变量试验 2 —— 指定重击破膜对照 (off / heavy_fragile / heavy_fragile_front_atk)
#   Part 4: 单变量试验 3 —— 回血方案对照 (off / dr_source / partial_ward)
#   Part 5: 加压与强化梯度对照（常压白板 / 加压白板 / 加压 +3 / 加压 +5 成型）

const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")

const SEEDS_4 := [42, 81, 107, 509]
const SEEDS_8 := [42, 81, 107, 509, 203, 311, 619, 733]
const ZONES := ["reef", "bell", "furnace"]
const ROUTES := [["B", "E"], ["B", "F"], ["C", "E"], ["C", "F"]]
const HEAL_SOURCES := ["tentacle", "harvest", "borrow", "env", "seed", "heart", "variant", "mutation", "other", "rest"]

func _median(arr: Array) -> float:
	if arr.is_empty(): return 0.0
	var s := arr.duplicate()
	s.sort()
	var n := s.size()
	if n % 2 == 1: return float(s[n / 2])
	return (float(s[n / 2 - 1]) + float(s[n / 2])) * 0.5

func _avg(arr: Array) -> float:
	if arr.is_empty(): return 0.0
	var sum := 0.0
	for v in arr: sum += float(v)
	return sum / float(arr.size())

func _build_lab(z: String, tier: int, parts: Array, seeds: Dictionary, heart_id: String, break_pref: String = "smart") -> Lab:
	var store := Lab.new("", false)
	store.data.boss_wins = 2
	store.data.bell_unlocked = true
	store.data.bell_wins = 2 if tier >= 5 else 1
	store.data.furnace_unlocked = true
	store.data.furnace_wins = 1 if tier >= 5 else 0
	store.data.spire_unlocked = (tier >= 5)
	store.data.dive_zone = z
	store.data.heart = heart_id
	store.data.gene_seeds = {"frame": str(seeds.get("frame", "")), "dermal": str(seeds.get("dermal", "")), "gland": str(seeds.get("gland", ""))}
	store.set_break_pref(break_pref)
	if tier > 0:
		for sl in 6:
			store.data.sockets[sl] = tier
			var uid: int = store.add_organ(parts[sl], "blue" if tier < 5 else "purple", "", "bench")
			store.data.presets[0].slots[str(sl)] = str(uid)
	return store

func _sim_fight(f: Fight, max_cs: int = 12000, trace_events: Array = [], do_trace: bool = false) -> Dictionary:
	# 追踪普通怪破拆后存活 > 3s (300cs) 是否发起过残躯读条或命中
	var tracked := {} # uid -> {broken_at, end_at, res_used}
	var conn: Callable
	if do_trace:
		conn = func(kind, src, target, value, text):
			if kind in ["wound", "molt", "guard", "windup", "break", "borrow", "ward_break", "reap", "moon", "kill", "enemy_shield", "crush", "bite", "blight", "blast"]:
				var label := str(text) if str(text) != "" else "%s s=%d t=%d v=%d" % [str(kind), int(src), int(target), int(value)]
				trace_events.append("t=%5.2fs | hp=%3d w=%4.1f | %-12s | %s" % [float(f.clock) * 0.01, f.hp, f.ward, str(kind), label])
		f.pulse.connect(conn)

	var steps := 0
	while not f.over() and f.clock < max_cs and steps < max_cs:
		f.tick()
		steps += 1
		if f.room in ["A", "B", "C", "D", "F"]:
			for u in f.targets:
				if bool(u.get("summon", false)) or int(u.get("species", 0)) >= 3:
					continue
				var uid := str(u.get("uid", ""))
				if uid == "": continue
				var ba := int(u.get("broken_at_tick", -1))
				if ba >= 0:
					if not tracked.has(uid):
						tracked[uid] = {"broken_at": ba, "end_at": -1, "res_used": false}
					var tr: Dictionary = tracked[uid]
					if int(u.get("residual_casts", 0)) > 0 or str(u.get("windup_kind", "")).begins_with("res_"):
						tr["res_used"] = true
					if int(u.get("hp", 1)) <= 0 and int(tr["end_at"]) < 0:
						tr["end_at"] = f.clock
					tracked[uid] = tr
	if do_trace and f.pulse.is_connected(conn):
		f.pulse.disconnect(conn)

	var res_elig := 0
	var res_acted := 0
	for uid in tracked:
		var tr: Dictionary = tracked[uid]
		var end_at: int = int(tr["end_at"]) if int(tr["end_at"]) >= 0 else f.clock
		if end_at - int(tr["broken_at"]) >= 300:
			res_elig += 1
			if bool(tr["res_used"]):
				res_acted += 1
	return {
		"won": f.hp > 0 and f.over(),
		"clock": f.clock,
		"min_hp": int(f.fight_stats.get("min_hp", f.hp)),
		"hp": f.hp,
		"total_hp_lost": int(f.fight_stats.get("total_hp_lost", 0)),
		"ward_absorbed": float(f.fight_stats.get("ward_absorbed", 0.0)),
		"ward_broken_count": int(f.fight_stats.get("ward_broken_count", 0)),
		"heavy_ward_breaks": int(f.fight_stats.get("heavy_ward_breaks", 0)),
		"first_windup_tick": int(f.fight_stats.get("first_windup_tick", -1)),
		"skills_started": int(f.fight_stats.get("skills_started", 0)),
		"skills_settled": int(f.fight_stats.get("skills_settled", 0)),
		"residual_windups": int(f.fight_stats.get("residual_windups", 0)),
		"residual_hits": int(f.fight_stats.get("residual_hits", 0)),
		"heal_effective": float(f.fight_stats.get("heal_effective", 0.0)),
		"heal_overflow": float(f.fight_stats.get("heal_overflow", 0.0)),
		"heal_by_source": (f.fight_stats.get("heal_by_source", {}) as Dictionary).duplicate(true),
		"res_elig": res_elig,
		"res_acted": res_acted,
	}

func _run_one_trip(z: String, sd: int, depth: int, build_name: String, route_b: String, route_e: String, cfg: Dictionary) -> Dictionary:
	var parts: Array = Circuit.FIRE if build_name == "FIRE" else Circuit.BROOD
	var boss_side := 5 if (z == "bell" and build_name == "FIRE") else 4
	var tier := int(cfg.get("tier", 0))
	var seeds: Dictionary = cfg.get("seeds", {})
	var heart_id := str(cfg.get("heart", "heart_embryo"))
	var pref := str(cfg.get("break_pref", "smart"))
	var store := _build_lab(z, tier, parts, seeds, heart_id, pref)
	var fx := store.combat_effects() if tier > 0 else {}
	var run := Run.new(store)
	run.r.seed = sd
	run.r.depth = depth
	run.r.side = boss_side

	var seq := ["A", route_b, "D", route_e, "G", "H"]
	var norm_durs := []
	var elite_durs := []
	var boss_durs := []
	var norm_first_windups := []
	var norm_rooms := 0
	var norm_warned := 0
	var norm_settled := 0
	var res_elig := 0
	var res_acted := 0
	var min_hp := 100
	var total_hp_lost := 0
	var ward_absorbed := 0.0
	var ward_broken := 0
	var heavy_ward_breaks := 0
	var heal_eff := 0.0
	var heal_over := 0.0
	var by_src := {}
	for src_k in HEAL_SOURCES:
		by_src[src_k] = [0.0, 0.0] # [eff, over]
	var fail_room := ""
	var room_reports := {}

	for room in seq:
		if room == "E":
			var pre_hp := int(run.r.hp)
			run.start_room("E")
			var r_eff := float(int(run.r.hp) - pre_hp)
			var r_over := maxf(0.0, 25.0 - r_eff)
			heal_eff += r_eff
			heal_over += r_over
			by_src["rest"] = [float(by_src["rest"][0]) + r_eff, float(by_src["rest"][1]) + r_over]
			continue
		run.start_room(room)
		var delay := 50 if parts[0] == 0 else 0
		var f := Fight.new(parts, true, true, delay, 0, true, fx, store.data.gene_seeds, heart_id)
		f.exp_durability_mode = str(cfg.get("dur", "current"))
		f.exp_ward_break_mode = str(cfg.get("ward_break", "off"))
		f.exp_residual_enabled = bool(cfg.get("residual", true))
		f.exp_heal_mode = str(cfg.get("heal", "off"))
		var trace_target := str(cfg.get("trace_room", ""))
		var do_trace: bool = (trace_target == room)
		var trace_events := []
		var entry_info := ""
		if do_trace:
			var ready_slots := []
			var cool_arr: Array = run.r.get("cool", [])
			for s in cool_arr.size():
				if int(cool_arr[s]) <= 0: ready_slots.append(s)
			entry_info = "entry hp=%d ward=%.1f charge=%d ready_slots=%s cool=%s" % [int(run.r.hp), float(run.r.ward), int(run.r.charge), str(ready_slots), str(cool_arr)]
		f.enter(run.r)
		if do_trace:
			var foes_desc := []
			for u in f.targets:
				foes_desc.append("sp%d(r%d hp=%d sh=%d)" % [int(u.species), int(u.row), int(u.maximum), int(u.max_shell)])
			entry_info += " | foes=%s" % ", ".join(foes_desc)
		var res := _sim_fight(f, 12000, trace_events, do_trace)
		if do_trace:
			res["entry_info"] = entry_info
			res["trace"] = trace_events
			room_reports[room] = res

		var dur_s := float(res.clock) * 0.01
		if room in ["A", "B", "C", "D", "F"]:
			norm_rooms += 1
			norm_durs.append(dur_s)
			if int(res.first_windup_tick) >= 0:
				norm_first_windups.append(float(res.first_windup_tick) * 0.01)
			if int(res.skills_started) > 0: norm_warned += 1
			if int(res.skills_settled) > 0: norm_settled += 1
			res_elig += int(res.res_elig)
			res_acted += int(res.res_acted)
		elif room == "G":
			elite_durs.append(dur_s)
		elif room == "H":
			boss_durs.append(dur_s)

		min_hp = mini(min_hp, int(res.min_hp))
		total_hp_lost += int(res.total_hp_lost)
		ward_absorbed += float(res.ward_absorbed)
		ward_broken += int(res.ward_broken_count)
		heavy_ward_breaks += int(res.heavy_ward_breaks)
		heal_eff += float(res.heal_effective)
		heal_over += float(res.heal_overflow)
		var hbs: Dictionary = res.heal_by_source
		for sk in hbs:
			var key := str(sk)
			if not by_src.has(key): by_src[key] = [0.0, 0.0]
			var e: Dictionary = hbs[sk]
			by_src[key] = [float(by_src[key][0]) + float(e.get("effective", 0.0)), float(by_src[key][1]) + float(e.get("overflow", 0.0))]

		run.settle(f)
		if run.r.phase == "lost":
			fail_room = room
			break

	return {
		"won": fail_room == "" and run.r.phase == "bell",
		"fail_room": fail_room,
		"end_hp": int(run.r.hp),
		"min_hp": min_hp,
		"total_hp_lost": total_hp_lost,
		"ward_absorbed": ward_absorbed,
		"ward_broken": ward_broken,
		"heavy_ward_breaks": heavy_ward_breaks,
		"norm_durs": norm_durs,
		"elite_durs": elite_durs,
		"boss_durs": boss_durs,
		"norm_first_windups": norm_first_windups,
		"norm_rooms": norm_rooms,
		"norm_warned": norm_warned,
		"norm_settled": norm_settled,
		"res_elig": res_elig,
		"res_acted": res_acted,
		"heal_eff": heal_eff,
		"heal_over": heal_over,
		"by_src": by_src,
		"room_reports": room_reports,
	}

func _agg(trips: Array) -> Dictionary:
	var wins := 0
	var win_hps := []
	var min_hps := []
	var lost_arr := []
	var ward_abs := []
	var ward_brk := []
	var hvy_brk := []
	var norm_durs := []
	var elite_durs := []
	var boss_durs := []
	var first_wu := []
	var nr := 0
	var nw := 0
	var ns := 0
	var re := 0
	var ra := 0
	var he := []
	var ho := []
	var src_sum := {}
	for sk in HEAL_SOURCES: src_sum[sk] = [0.0, 0.0]
	var fails := {}

	for t in trips:
		if bool(t.won):
			wins += 1
			win_hps.append(float(t.end_hp))
		else:
			var fr := str(t.fail_room)
			fails[fr] = int(fails.get(fr, 0)) + 1
		min_hps.append(float(t.min_hp))
		lost_arr.append(float(t.total_hp_lost))
		ward_abs.append(float(t.ward_absorbed))
		ward_brk.append(float(t.ward_broken))
		hvy_brk.append(float(t.heavy_ward_breaks))
		norm_durs.append_array(t.norm_durs)
		elite_durs.append_array(t.elite_durs)
		boss_durs.append_array(t.boss_durs)
		first_wu.append_array(t.norm_first_windups)
		nr += int(t.norm_rooms)
		nw += int(t.norm_warned)
		ns += int(t.norm_settled)
		re += int(t.res_elig)
		ra += int(t.res_acted)
		he.append(float(t.heal_eff))
		ho.append(float(t.heal_over))
		var bs: Dictionary = t.by_src
		for sk in bs:
			if not src_sum.has(sk): src_sum[sk] = [0.0, 0.0]
			src_sum[sk] = [float(src_sum[sk][0]) + float(bs[sk][0]), float(src_sum[sk][1]) + float(bs[sk][1])]

	var n := maxi(1, trips.size())
	var fail_parts := []
	var fks := fails.keys()
	fks.sort()
	for fk in fks: fail_parts.append("%s:%d" % [str(fk), int(fails[fk])])
	var src_str_parts := []
	for sk in ["tentacle", "harvest", "borrow", "env", "seed", "rest"]:
		var se := float(src_sum[sk][0]) / float(n)
		var so := float(src_sum[sk][1]) / float(n)
		if se > 0.05 or so > 0.05:
			src_str_parts.append("%s=%.1f/%.1f" % [sk, se, so])
	return {
		"n": trips.size(),
		"wins": wins,
		"win_pct": 100.0 * float(wins) / float(n),
		"win_hp": _avg(win_hps),
		"min_hp_avg": _avg(min_hps),
		"min_hp_med": _median(min_hps),
		"hp_lost": _avg(lost_arr),
		"ward_abs": _avg(ward_abs),
		"ward_brk": _avg(ward_brk),
		"hvy_brk": _avg(hvy_brk),
		"norm_med": _median(norm_durs),
		"elite_med": _median(elite_durs),
		"boss_med": _median(boss_durs),
		"wu_med": _median(first_wu),
		"warn_pct": 100.0 * float(nw) / float(maxi(1, nr)),
		"settle_pct": 100.0 * float(ns) / float(maxi(1, nr)),
		"res_elig": re,
		"res_acted": ra,
		"res_pct": 100.0 * float(ra) / float(maxi(1, re)),
		"heal_eff": _avg(he),
		"heal_over": _avg(ho),
		"src_summary": " ".join(src_str_parts),
		"fails": ",".join(fail_parts) if not fail_parts.is_empty() else "-",
	}

func _fmt_row(label: String, a: Dictionary) -> String:
	return "%-28s | win=%2d/%2d(%5.1f%%) | N/G/H=%4.1f/%4.1f/%4.1f | wu=%4.2fs | warn=%4.1f%% set=%4.1f%% | res=%d/%d(%4.1f%%) | minHP=%4.1f winHP=%4.1f | lost=%5.1f wAbs=%5.1f wBrk=%3.1f hvy=%3.1f | heal=%4.1f/%4.1f | fail=%s" % [
		label, int(a.wins), int(a.n), float(a.win_pct),
		float(a.norm_med), float(a.elite_med), float(a.boss_med),
		float(a.wu_med), float(a.warn_pct), float(a.settle_pct),
		int(a.res_acted), int(a.res_elig), float(a.res_pct),
		float(a.min_hp_avg), float(a.win_hp),
		float(a.hp_lost), float(a.ward_abs), float(a.ward_brk), float(a.hvy_brk),
		float(a.heal_eff), float(a.heal_over), str(a.fails)
	]

func _run_batch(label: String, zones: Array, seeds: Array, depth: int, cfg: Dictionary, show_breakdown: bool = false):
	for z in zones:
		var all_t := []
		var by_build := {"FIRE": [], "BROOD": []}
		var by_route := {"BE": [], "BF": [], "CE": [], "CF": []}
		for b in ["FIRE", "BROOD"]:
			for rt in ROUTES:
				var rkey := "%s%s" % [rt[0], rt[1]]
				for sd in seeds:
					var tr := _run_one_trip(z, sd, depth, b, rt[0], rt[1], cfg)
					all_t.append(tr)
					by_build[b].append(tr)
					by_route[rkey].append(tr)
		var ag := _agg(all_t)
		print(_fmt_row("%s/%s/d%d" % [label, z, depth], ag))
		print("   heal_src: " + str(ag.src_summary))
		if show_breakdown:
			for b in ["FIRE", "BROOD"]:
				var ab := _agg(by_build[b])
				print("   " + _fmt_row("build=" + b, ab))
				print("      heal_src: " + str(ab.src_summary))
			for rkey in ["BE", "BF", "CE", "CF"]:
				var ar := _agg(by_route[rkey])
				print("   " + _fmt_row("route=" + rkey, ar))

func _part1_seed107():
	print("=== PART 1: 骨钟母巢套 种子 107 复盘（B路D房 & C路C房） ===")
	var cases := [
		["fast_only_no_res", {"dur": "fast_only", "residual": false}],
		["fast_only_with_res", {"dur": "fast_only", "residual": true}],
		["current_with_res", {"dur": "current", "residual": true}],
	]
	for c in cases:
		var cname := str(c[0])
		var base_cfg: Dictionary = c[1]
		print("\n--- 模式: %s ---" % cname)
		for target in [["B", "F", "D"], ["C", "F", "C"]]:
			var cfg := base_cfg.duplicate(true)
			cfg["trace_room"] = target[2]
			var tr := _run_one_trip("bell", 107, 1, "BROOD", target[0], target[1], cfg)
			var rr: Dictionary = tr.room_reports.get(target[2], {})
			print("Route %s%s -> trip won=%s fail=%s endHP=%d | Room %s: won=%s dur=%.2fs minHP=%d hp=%d lost=%d wAbs=%.1f heal=%.1f/%.1f wu=%.2fs skills=%d/%d res=%d/%d" % [
				target[0], target[1], str(tr.won), str(tr.fail_room), int(tr.end_hp),
				target[2], str(rr.get("won", false)), float(rr.get("clock", 0)) * 0.01,
				int(rr.get("min_hp", 0)), int(rr.get("hp", 0)), int(rr.get("total_hp_lost", 0)),
				float(rr.get("ward_absorbed", 0.0)), float(rr.get("heal_effective", 0.0)), float(rr.get("heal_overflow", 0.0)),
				float(rr.get("first_windup_tick", -1)) * 0.01, int(rr.get("skills_started", 0)), int(rr.get("skills_settled", 0)),
				int(rr.get("residual_windups", 0)), int(rr.get("residual_hits", 0))
			])
			print("  " + str(rr.get("entry_info", "")))
			print("  heal_by_source: " + str(rr.get("heal_by_source", {})))
			var evs: Array = rr.get("trace", [])
			for li in mini(26, evs.size()):
				print("    " + str(evs[li]))
			if evs.size() > 26:
				print("    ... (%d more events, tail:)" % (evs.size() - 26))
				for li in range(maxi(26, evs.size() - 6), evs.size()):
					print("    " + str(evs[li]))

	print("\n--- 种子 107 骨钟母巢套 破拆偏好对照 (current) ---")
	for pref in ["smart", "attack", "defense"]:
		var ts := []
		for rt in ROUTES:
			ts.append(_run_one_trip("bell", 107, 1, "BROOD", rt[0], rt[1], {"dur": "current", "break_pref": pref}))
		var ag := _agg(ts)
		print(_fmt_row("seed107/pref=" + pref, ag))

func _run_progression_tier(lbl: String, depth: int, tier: int):
	for z in ZONES:
		var all_t := []
		var by_build := {"FIRE": [], "BROOD": []}
		var by_route := {"BE": [], "BF": [], "CE": [], "CF": []}
		for b in ["FIRE", "BROOD"]:
			var seeds_b := {}
			var heart_b := "heart_embryo"
			if tier >= 5:
				if b == "FIRE":
					heart_b = "heart_brass"
					seeds_b = {"frame": "seed_ossmodula", "dermal": "seed_black_carapace", "gland": "seed_furnace_gland"}
				else:
					heart_b = "heart_frenzy"
					seeds_b = {"frame": "seed_ossmodula", "dermal": "seed_pustule_sac", "gland": "seed_leech_nest"}
			for rt in ROUTES:
				var rkey := "%s%s" % [rt[0], rt[1]]
				for sd in SEEDS_4:
					var tr := _run_one_trip(z, sd, depth, b, rt[0], rt[1], {"dur": "current", "tier": tier, "heart": heart_b, "seeds": seeds_b})
					all_t.append(tr)
					by_build[b].append(tr)
					by_route[rkey].append(tr)
		var ag := _agg(all_t)
		print(_fmt_row("%s/%s" % [lbl, z], ag))
		print("   heal_src: " + str(ag.src_summary))
		for b in ["FIRE", "BROOD"]:
			var ab := _agg(by_build[b])
			print("   " + _fmt_row("build=" + b, ab))
			print("      heal_src: " + str(ab.src_summary))
		for rkey in ["BE", "BF", "CE", "CF"]:
			print("   " + _fmt_row("route=" + rkey, _agg(by_route[rkey])))

func _get_part_arg() -> String:
	for a in OS.get_cmdline_user_args():
		var s := str(a)
		if s.begins_with("--part="):
			return s.substr(7)
	return "all"

func _init():
	var t0 := Time.get_ticks_msec()
	var p := _get_part_arg()
	if p in ["all", "1"]:
		_part1_seed107()
	if p in ["all", "2a"]:
		print("\n=== PART 2A: 分层耐久对照 (legacy_slow / fast_only, 4 种子, d1) ===")
		for mode in ["legacy_slow", "fast_only"]:
			_run_batch("dur=" + mode, ZONES, SEEDS_4, 1, {"dur": mode}, true)
	if p in ["all", "2b"]:
		print("\n=== PART 2B: 分层耐久对照 (current / tiered, 4 种子, d1; current 兼作 d1 off 基线) ===")
		for mode in ["current", "tiered"]:
			_run_batch("dur=" + mode, ZONES, SEEDS_4, 1, {"dur": mode}, true)
	if p in ["all", "3a"]:
		print("\n=== PART 3A: 指定重击破膜对照 (heavy_fragile / heavy_fragile_front_atk, d1) ===")
		for mode in ["heavy_fragile", "heavy_fragile_front_atk"]:
			_run_batch("wb=" + mode, ZONES, SEEDS_4, 1, {"dur": "current", "ward_break": mode}, true)
	if p in ["all", "3b"]:
		print("\n=== PART 3B: 指定重击破膜对照 (heavy_fragile / heavy_fragile_front_atk, d2) ===")
		for mode in ["heavy_fragile", "heavy_fragile_front_atk"]:
			_run_batch("wb=" + mode, ZONES, SEEDS_4, 2, {"dur": "current", "ward_break": mode}, true)
	if p in ["all", "4a"]:
		print("\n=== PART 4A: 回血方案对照 (dr_source / partial_ward, d1) ===")
		for mode in ["dr_source", "partial_ward"]:
			_run_batch("heal=" + mode, ZONES, SEEDS_4, 1, {"dur": "current", "heal": mode}, true)
	if p in ["all", "4b"]:
		print("\n=== PART 4B: 回血方案对照 (dr_source / partial_ward, d2) ===")
		for mode in ["dr_source", "partial_ward"]:
			_run_batch("heal=" + mode, ZONES, SEEDS_4, 2, {"dur": "current", "heal": mode}, true)
	if p in ["all", "5a"]:
		print("\n=== PART 5A: 加压与强化梯度对照 (d2_t0 / d2_t3; d2_t0 兼作 d2 off 基线) ===")
		_run_progression_tier("d2_t0", 2, 0)
		_run_progression_tier("d2_t3", 2, 3)
	if p in ["all", "5b"]:
		print("\n=== PART 5B: 加压与强化梯度对照 (d2_t5_core 含心脏与基因种子) ===")
		_run_progression_tier("d2_t5_core", 2, 5)
	print("\nBENCH_DONE part=%s elapsed=%.2fs" % [p, float(Time.get_ticks_msec() - t0) * 0.001])
	quit(0)
