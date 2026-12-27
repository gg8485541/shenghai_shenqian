extends SceneTree
# 15 号方案 §6–7 战斗节奏与续航对照基准脚本（无头运行，不写磁盘存档）
# 涵盖：
#   Part 1: 骨钟母巢套种子 107 精准复盘（B 路 D 房 & C 路 C 房）+ 破拆偏好对照
#   Part 2: 单变量试验 1 —— 分层耐久对照 (legacy_slow / fast_only / current / tiered)
#   Part 3: 单变量试验 2 —— 指定重击破膜对照 (off / heavy_fragile / heavy_fragile_front_atk)
#   Part 4: 单变量试验 3 —— 回血方案对照 (off / dr_source / partial_ward)
#   Part 5: 加压与强化梯度对照（常压白板 / 加压白板 / 加压 +3 / 加压 +5 成型）

#   --part=weapons 单独对照空副手武器位与全部武器，默认加压熔炉 +3
const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")

const SEEDS_4 := [42, 81, 107, 509]
const SEEDS_8 := [42, 81, 107, 509, 203, 311, 619, 733]
const ZONES := ["reef", "bell", "furnace"]
const ALL_ZONES := ["reef", "bell", "furnace", "spire", "chamber"]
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
	store.data.furnace_wins = 1 if (tier >= 5 or z in ["spire", "chamber"]) else 0
	store.data.spire_unlocked = (tier >= 5) or (z in ["spire", "chamber"])
	store.data.spire_wins = 1 if z == "chamber" else 0
	store.data.chamber_unlocked = (z == "chamber")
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

func _sim_fight(f: Fight, max_cs: int = 12000, trace_events: Array = [], do_trace: bool = false, track_timing: bool = false) -> Dictionary:
	# 追踪普通怪破拆后存活 > 3s (300cs) 是否发起过残躯读条或命中
	var tracked := {} # uid -> {broken_at, end_at, res_used}
	var conn: Callable
	var timing_state := {"first_wound": -1, "first_heal": -1, "start_hp": f.hp}
	if do_trace:
		conn = func(kind, src, target, value, text):
			if kind in ["wound", "molt", "guard", "windup", "break", "borrow", "ward_break", "reap", "moon", "kill", "enemy_shield", "crush", "bite", "blight", "blast"]:
				var label := str(text) if str(text) != "" else "%s s=%d t=%d v=%d" % [str(kind), int(src), int(target), int(value)]
				trace_events.append("t=%5.2fs | hp=%3d w=%4.1f | %-12s | %s" % [float(f.clock) * 0.01, f.hp, f.ward, str(kind), label])
			if track_timing and str(kind) == "wound" and int(timing_state["first_wound"]) < 0:
				timing_state["first_wound"] = f.clock
		f.pulse.connect(conn)
	elif track_timing:
		conn = func(kind, _src, _target, _value, _text):
			if str(kind) == "wound" and int(timing_state["first_wound"]) < 0:
				timing_state["first_wound"] = f.clock
		f.pulse.connect(conn)

	var steps := 0
	while not f.over() and f.clock < max_cs and steps < max_cs:
		f.tick()
		steps += 1
		if track_timing:
			if int(timing_state["first_wound"]) < 0 and f.hp < int(timing_state["start_hp"]):
				timing_state["first_wound"] = f.clock
			if int(timing_state["first_heal"]) < 0 and float(f.fight_stats.get("heal_effective", 0.0)) > 0.0:
				timing_state["first_heal"] = f.clock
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
	if (do_trace or track_timing) and f.pulse.is_connected(conn):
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
		"first_break_tick": int(f.fight_stats.get("first_break_tick", -1)),
		"first_wound_tick": int(timing_state["first_wound"]),
		"first_heal_tick": int(timing_state["first_heal"]),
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
	var parts: Array = cfg.get("parts",Circuit.FIRE if build_name == "FIRE" else Circuit.BROOD)
	var boss_side := 5 if (z == "bell" and build_name == "FIRE") else 4
	var tier := int(cfg.get("tier", 0))
	var seeds: Dictionary = cfg.get("seeds", {})
	var heart_id := str(cfg.get("heart", "heart_embryo"))
	var pref := str(cfg.get("break_pref", "smart"))
	var store := _build_lab(z, tier, parts, seeds, heart_id, pref)
	var weapon := str(cfg.get("offhand", ""))
	if weapon != "" and not store.set_weapon(1, weapon):
		push_error("无法装入对照武器 " + weapon)
		quit(1)
		return {}
	for slot in cfg.get("arms",{}):
		var wid:String=cfg.arms[slot]
		store.data.weapon_rack[wid]={"quality":"purple","level":5,"picks":cfg.get("slot_picks",{}).get(slot,cfg.get("picks",{}))}
		if not store.set_weapon(slot,wid):
			push_error("invalid arm "+wid)
			return {}
	var fx := store.combat_effects() if tier > 0 else {}
	if cfg.has("matrix"):
		if tier>0 and (store.circuit_parts()!=parts or fx.size()!=6):return {}
		if tier>=8:
			for slot in 6:
				var opts:=Lab.branch_options(parts[slot],8)
				var side:int=cfg.get("side",0)
				fx[slot].branch8="" if side<0 else opts[side][0]
		for slot in cfg.get("arms",{}):
			if fx[slot].weapon!=cfg.arms[slot]:return {}
	var run := Run.new(store)
	run.r.seed = sd
	run.r.depth = depth
	run.r.side = boss_side

	var seq := ["A", route_b, "D", route_e, "G", "H"]
	var norm_durs := []
	var elite_durs := []
	var boss_durs := []
	var norm_win_durs := []
	var elite_win_durs := []
	var boss_win_durs := []
	var norm_loss_durs := []
	var elite_loss_durs := []
	var boss_loss_durs := []
	var norm_first_windups := []
	var norm_rooms := 0
	var norm_warned := 0
	var norm_settled := 0
	var elite_rooms := 0
	var elite_warned := 0
	var elite_settled := 0
	var res_elig := 0
	var res_acted := 0
	var max_hp := run._player_max_hp()
	var min_hp := max_hp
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
		var diag_target := str(cfg.get("diag_room", ""))
		var do_trace: bool = (trace_target == room)
		var do_diag: bool = (diag_target == room)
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
			entry_info += " | applied_cd=%s" % str(f.cd)
			var foes_desc := []
			for u in f.targets:
				foes_desc.append("sp%d(r%d hp=%d sh=%d)" % [int(u.species), int(u.row), int(u.maximum), int(u.max_shell)])
			entry_info += " | foes=%s" % ", ".join(foes_desc)
		var res := _sim_fight(f, int(cfg.get("limit_cs",12000)), trace_events, do_trace, do_diag)
		if cfg.has("matrix"):
			res["start_hp"]=run.r.hp
			res["timeout"]=not f.over()
			room_reports[room]=res
			if not f.over():
				fail_room=room
				break
		if do_trace or do_diag:
			if do_trace:
				res["entry_info"] = entry_info
				res["trace"] = trace_events
			room_reports[room] = res

		var dur_s := float(res.clock) * 0.01
		var won_room := bool(res.won)
		if room in ["A", "B", "C", "D", "F"]:
			norm_rooms += 1
			norm_durs.append(dur_s)
			if won_room: norm_win_durs.append(dur_s)
			else: norm_loss_durs.append(dur_s)
			if int(res.first_windup_tick) >= 0:
				norm_first_windups.append(float(res.first_windup_tick) * 0.01)
			if int(res.skills_started) > 0: norm_warned += 1
			if int(res.skills_settled) > 0: norm_settled += 1
			res_elig += int(res.res_elig)
			res_acted += int(res.res_acted)
		elif room == "G":
			elite_rooms += 1
			elite_durs.append(dur_s)
			if won_room: elite_win_durs.append(dur_s)
			else: elite_loss_durs.append(dur_s)
			if int(res.skills_started) > 0: elite_warned += 1
			if int(res.skills_settled) > 0: elite_settled += 1
		elif room == "H":
			boss_durs.append(dur_s)
			if won_room: boss_win_durs.append(dur_s)
			else: boss_loss_durs.append(dur_s)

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
		"max_hp": max_hp,
		"end_hp": int(run.r.hp),
		"min_hp": min_hp,
		"total_hp_lost": total_hp_lost,
		"ward_absorbed": ward_absorbed,
		"ward_broken": ward_broken,
		"heavy_ward_breaks": heavy_ward_breaks,
		"norm_durs": norm_durs,
		"elite_durs": elite_durs,
		"boss_durs": boss_durs,
		"norm_win_durs": norm_win_durs,
		"elite_win_durs": elite_win_durs,
		"boss_win_durs": boss_win_durs,
		"norm_loss_durs": norm_loss_durs,
		"elite_loss_durs": elite_loss_durs,
		"boss_loss_durs": boss_loss_durs,
		"norm_first_windups": norm_first_windups,
		"norm_rooms": norm_rooms,
		"norm_warned": norm_warned,
		"norm_settled": norm_settled,
		"elite_rooms": elite_rooms,
		"elite_warned": elite_warned,
		"elite_settled": elite_settled,
		"res_elig": res_elig,
		"res_acted": res_acted,
		"heal_eff": heal_eff,
		"heal_over": heal_over,
		"by_src": by_src,
		"room_reports": room_reports,
	}

func _agg(trips: Array) -> Dictionary:
	var wins := 0
	var max_hps := []
	var win_hps := []
	var min_hps := []
	var lost_arr := []
	var ward_abs := []
	var ward_brk := []
	var hvy_brk := []
	var norm_durs := []
	var elite_durs := []
	var boss_durs := []
	var norm_win_durs := []
	var elite_win_durs := []
	var boss_win_durs := []
	var boss_loss_durs := []
	var first_wu := []
	var nr := 0
	var nw := 0
	var ns := 0
	var er := 0
	var ew := 0
	var es := 0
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
		max_hps.append(float(t.get("max_hp", 100)))
		min_hps.append(float(t.min_hp))
		lost_arr.append(float(t.total_hp_lost))
		ward_abs.append(float(t.ward_absorbed))
		ward_brk.append(float(t.ward_broken))
		hvy_brk.append(float(t.heavy_ward_breaks))
		norm_durs.append_array(t.norm_durs)
		elite_durs.append_array(t.elite_durs)
		boss_durs.append_array(t.boss_durs)
		norm_win_durs.append_array(t.get("norm_win_durs", []))
		elite_win_durs.append_array(t.get("elite_win_durs", []))
		boss_win_durs.append_array(t.get("boss_win_durs", []))
		boss_loss_durs.append_array(t.get("boss_loss_durs", []))
		first_wu.append_array(t.norm_first_windups)
		nr += int(t.norm_rooms)
		nw += int(t.norm_warned)
		ns += int(t.norm_settled)
		er += int(t.get("elite_rooms", 0))
		ew += int(t.get("elite_warned", 0))
		es += int(t.get("elite_settled", 0))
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
	for sk in HEAL_SOURCES:
		var se := float(src_sum[sk][0]) / float(n)
		var so := float(src_sum[sk][1]) / float(n)
		if se > 0.05 or so > 0.05:
			src_str_parts.append("%s=%.1f/%.1f" % [sk, se, so])
	return {
		"n": trips.size(),
		"wins": wins,
		"win_pct": 100.0 * float(wins) / float(n),
		"max_hp_avg": _avg(max_hps),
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
		"norm_win_med": _median(norm_win_durs),
		"elite_win_med": _median(elite_win_durs),
		"boss_win_med": _median(boss_win_durs),
		"boss_loss_med": _median(boss_loss_durs),
		"boss_losses": boss_loss_durs.size(),
		"wu_med": _median(first_wu),
		"warn_pct": 100.0 * float(nw) / float(maxi(1, nr)),
		"settle_pct": 100.0 * float(ns) / float(maxi(1, nr)),
		"elite_rooms": er,
		"elite_warn_pct": 100.0 * float(ew) / float(maxi(1, er)),
		"elite_settle_pct": 100.0 * float(es) / float(maxi(1, er)),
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

func _fmt_pace_detail(a: Dictionary) -> String:
	var loss_str := "%.1fs(n=%d)" % [float(a.boss_loss_med), int(a.boss_losses)] if int(a.boss_losses) > 0 else "-"
	return "winN/G/H=%4.1f/%4.1f/%4.1f | lossH=%s | G_warn=%4.1f%% G_set=%4.1f%%(n=%d) | maxHP=%.0f" % [
		float(a.norm_win_med), float(a.elite_win_med), float(a.boss_win_med),
		loss_str, float(a.elite_warn_pct), float(a.elite_settle_pct), int(a.elite_rooms),
		float(a.max_hp_avg)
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
		print("   pace_win: " + _fmt_pace_detail(ag))
		print("   heal_src: " + str(ag.src_summary))
		if show_breakdown:
			for b in ["FIRE", "BROOD"]:
				var ab := _agg(by_build[b])
				print("   " + _fmt_row("build=" + b, ab))
				print("      pace_win: " + _fmt_pace_detail(ab))
				print("      heal_src: " + str(ab.src_summary))
			for rkey in ["BE", "BF", "CE", "CF"]:
				var ar := _agg(by_route[rkey])
				print("   " + _fmt_row("route=" + rkey, ar))

func _part_weapons(zones: Array, seeds: Array, depth: int) -> int:
	var choices := ["empty"] + Circuit.ArmWeapons.LIST.keys()
	var selected := _get_arg("--weapon=", "all")
	if selected != "all" and selected not in choices:
		printerr("未知武器 %s，可选 %s" % [selected, str(choices)])
		return 1
	for id in choices:
		if selected != "all" and selected != id: continue
		var cfg := {"tier": 3, "offhand": "" if id == "empty" else id}
		_run_batch("offhand=" + id, zones, seeds, depth, cfg, true)
	return 0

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

func _core_loadout_for(build_name: String, mode: String) -> Dictionary:
	var heart_b := "heart_embryo"
	var seeds_b := {}
	var full_heart := "heart_brass" if build_name == "FIRE" else "heart_frenzy"
	var full_seeds := {"frame": "seed_ossmodula", "dermal": "seed_black_carapace", "gland": "seed_furnace_gland"} if build_name == "FIRE" else {"frame": "seed_ossmodula", "dermal": "seed_pustule_sac", "gland": "seed_leech_nest"}
	if mode == "core":
		heart_b = full_heart
		seeds_b = full_seeds
	elif mode == "heart":
		heart_b = full_heart
	elif mode in ["frame", "dermal", "gland"]:
		seeds_b[mode] = full_seeds[mode]
	return {"heart": heart_b, "seeds": seeds_b}

func _run_progression_cfg(lbl: String, zones: Array, seeds: Array, depth: int, tier: int, mode: String = "bare", show_routes: bool = true):
	for z in zones:
		var all_t := []
		var by_build := {"FIRE": [], "BROOD": []}
		var by_route := {"BE": [], "BF": [], "CE": [], "CF": []}
		for b in ["FIRE", "BROOD"]:
			var ld := _core_loadout_for(b, mode)
			for rt in ROUTES:
				var rkey := "%s%s" % [rt[0], rt[1]]
				for sd in seeds:
					var tr := _run_one_trip(z, sd, depth, b, rt[0], rt[1], {"dur": "current", "tier": tier, "heart": ld.heart, "seeds": ld.seeds})
					all_t.append(tr)
					by_build[b].append(tr)
					by_route[rkey].append(tr)
		var ag := _agg(all_t)
		print(_fmt_row("%s/%s" % [lbl, z], ag))
		print("   pace_win: " + _fmt_pace_detail(ag))
		print("   heal_src: " + str(ag.src_summary))
		for b in ["FIRE", "BROOD"]:
			var ab := _agg(by_build[b])
			print("   " + _fmt_row("build=" + b, ab))
			print("      pace_win: " + _fmt_pace_detail(ab))
			print("      heal_src: " + str(ab.src_summary))
		if show_routes:
			for rkey in ["BE", "BF", "CE", "CF"]:
				print("   " + _fmt_row("route=" + rkey, _agg(by_route[rkey])))

func _run_progression_tier(lbl: String, depth: int, tier: int, zones: Array = ZONES, seeds: Array = SEEDS_4):
	_run_progression_cfg(lbl, zones, seeds, depth, tier, "core" if tier >= 5 else "bare", true)

func _part_furnace_ablation(zones: Array, seeds: Array, depth: int):
	print("\n=== PART FURNACE_ABLATION: 装备与续航单因子拆解 (zones=%s, seeds=%d, d%d) ===" % [",".join(zones), seeds.size(), depth])
	var specs := [
		["t3_bare", 3, "bare"],
		["t3_heart", 3, "heart"],
		["t3_frame", 3, "frame"],
		["t3_dermal", 3, "dermal"],
		["t3_gland", 3, "gland"],
		["t3_core", 3, "core"],
		["t5_bare", 5, "bare"],
		["t5_core", 5, "core"],
	]
	for sp in specs:
		_run_progression_cfg(str(sp[0]), zones, seeds, depth, int(sp[1]), str(sp[2]), false)

func _part_bell_gap(seeds: Array, depth: int):
	print("\n=== PART BELL_GAP: 骨钟加压白板 FIRE vs BROOD D 房诊断 (seeds=%d, d%d) ===" % [seeds.size(), depth])
	for b in ["FIRE", "BROOD"]:
		var trips := []
		var d_total := 0
		var d_wins := 0
		var d_durs := []
		var d_wounds := []
		var d_heals := []
		var d_breaks := []
		var d_lost := []
		var d_wabs := []
		var d_heff := []
		for rt in ROUTES:
			for sd in seeds:
				var tr := _run_one_trip("bell", sd, depth, b, rt[0], rt[1], {"dur": "current", "tier": 0, "diag_room": "D"})
				trips.append(tr)
				if tr.room_reports.has("D"):
					var dr: Dictionary = tr.room_reports["D"]
					d_total += 1
					if bool(dr.get("won", false)): d_wins += 1
					d_durs.append(float(dr.get("clock", 0)) * 0.01)
					if int(dr.get("first_wound_tick", -1)) >= 0:
						d_wounds.append(float(dr.get("first_wound_tick", -1)) * 0.01)
					if int(dr.get("first_heal_tick", -1)) >= 0:
						d_heals.append(float(dr.get("first_heal_tick", -1)) * 0.01)
					if int(dr.get("first_break_tick", -1)) >= 0:
						d_breaks.append(float(dr.get("first_break_tick", -1)) * 0.01)
					d_lost.append(float(dr.get("total_hp_lost", 0)))
					d_wabs.append(float(dr.get("ward_absorbed", 0.0)))
					d_heff.append(float(dr.get("heal_effective", 0.0)))
		var ab := _agg(trips)
		print(_fmt_row("bell_d%d/%s" % [depth, b], ab))
		print("   pace_win: " + _fmt_pace_detail(ab))
		print("   heal_src: " + str(ab.src_summary))
		print("   D_diag: win=%d/%d | dur_med=%.2fs | 1st_wound=%.2fs(n=%d) | 1st_heal=%.2fs(n=%d) | 1st_break=%.2fs(n=%d) | lost=%.1f wAbs=%.1f heal=%.1f" % [
			d_wins, d_total, _median(d_durs),
			_median(d_wounds), d_wounds.size(),
			_median(d_heals), d_heals.size(),
			_median(d_breaks), d_breaks.size(),
			_avg(d_lost), _avg(d_wabs), _avg(d_heff)
		])

func _part_baseline(zones: Array, seeds: Array):
	print("\n=== PART BASELINE: 完整节奏梯度基线 (zones=%s, seeds=%d) ===" % [",".join(zones), seeds.size()])
	_run_progression_cfg("d1_t0", zones, seeds, 1, 0, "bare", false)
	_run_progression_cfg("d2_t0", zones, seeds, 2, 0, "bare", false)
	_run_progression_cfg("d2_t3", zones, seeds, 2, 3, "bare", false)
	_run_progression_cfg("d2_t5_core", zones, seeds, 2, 5, "core", false)

func _part_self_test() -> int:
	var st_cnt := {"checks": 0, "fails": 0}
	var assert_ok := func(ok: bool, msg: String):
		st_cnt["checks"] = int(st_cnt["checks"]) + 1
		if not ok:
			printerr("FAIL self_test: " + msg)
			st_cnt["fails"] = int(st_cnt["fails"]) + 1

	# 1. seed_ossmodula max_hp == 130 且高血量下 min_hp > 100（验证修复硬编码 100）
	var tr_oss := _run_one_trip("reef", 42, 1, "FIRE", "B", "E", {
		"dur": "current", "tier": 5, "heart": "heart_brass",
		"seeds": {"frame": "seed_ossmodula", "dermal": "seed_black_carapace", "gland": "seed_furnace_gland"}
	})
	assert_ok.call(int(tr_oss.max_hp) == 130, "ossmodula max_hp expected 130 got %d" % int(tr_oss.max_hp))
	assert_ok.call(int(tr_oss.min_hp) > 100, "ossmodula min_hp expected >100 got %d" % int(tr_oss.min_hp))

	# 2. seed_chitin_limb max_hp == 85 且 min_hp <= 85
	var tr_chi := _run_one_trip("reef", 42, 1, "BROOD", "B", "E", {
		"dur": "current", "tier": 0, "heart": "heart_embryo",
		"seeds": {"frame": "seed_chitin_limb"}
	})
	assert_ok.call(int(tr_chi.max_hp) == 85, "chitin max_hp expected 85 got %d" % int(tr_chi.max_hp))
	assert_ok.call(int(tr_chi.min_hp) <= 85, "chitin min_hp expected <=85 got %d" % int(tr_chi.min_hp))

	# 3. 胜/败时长严格划分全量时长，且精英 G 房统计有效
	assert_ok.call(tr_oss.norm_win_durs.size() + tr_oss.norm_loss_durs.size() == tr_oss.norm_durs.size(), "norm win+loss partition")
	assert_ok.call(tr_oss.elite_win_durs.size() + tr_oss.elite_loss_durs.size() == tr_oss.elite_durs.size(), "elite win+loss partition")
	assert_ok.call(tr_oss.boss_win_durs.size() + tr_oss.boss_loss_durs.size() == tr_oss.boss_durs.size(), "boss win+loss partition")
	assert_ok.call(int(tr_oss.elite_rooms) == 1, "elite_rooms expected 1 got %d" % int(tr_oss.elite_rooms))

	# 4. spire / chamber 在 _build_lab 下不回退
	for z in ["spire", "chamber"]:
		var st := _build_lab(z, 0, Circuit.FIRE, {}, "heart_embryo", "smart")
		var rn := Run.new(st)
		assert_ok.call(rn.zone_id() == z, "zone %s fell back to %s" % [z, rn.zone_id()])
	var tr_sp := _run_one_trip("spire", 42, 1, "FIRE", "B", "E", {"dur": "current", "tier": 5, "heart": "heart_brass", "seeds": {"frame": "seed_ossmodula"}})
	assert_ok.call(tr_sp.norm_durs.size() >= 1, "spire trip simulated")
	var tr_ch := _run_one_trip("chamber", 42, 1, "FIRE", "B", "E", {"dur": "current", "tier": 5, "heart": "heart_brass", "seeds": {"frame": "seed_ossmodula"}})
	assert_ok.call(tr_ch.norm_durs.size() >= 1, "chamber trip simulated")

	# 5. _agg 与 _fmt_pace_detail 包含全部 HEAL_SOURCES 且无异常
	var ag := _agg([tr_oss, tr_chi])
	assert_ok.call(float(ag.max_hp_avg) > 100.0, "agg max_hp_avg expected >100 got %.1f" % float(ag.max_hp_avg))
	assert_ok.call(_fmt_pace_detail(ag).find("G_set=") >= 0, "pace_detail format")

	# 6. 锯片盾提前清掉 A 房后，母巢仍应能在 B 房顺利出手。
	for sd in [81, 509]:
		var trip := _run_one_trip("furnace", sd, 2, "BROOD", "B", "E", {
			"tier": 3, "offhand": "disc", "diag_room": "B"
		})
		var report: Dictionary = trip.room_reports.get("B", {})
		assert_ok.call(bool(report.get("won", false)), "BROOD disc A→B seed=%d" % sd)

	var checks := int(st_cnt["checks"])
	var fails := int(st_cnt["fails"])
	if fails == 0:
		print("SELF_TEST_PASS checks=%d failures=0 oss_minHP=%d/%d chi_minHP=%d/%d" % [checks, int(tr_oss.min_hp), int(tr_oss.max_hp), int(tr_chi.min_hp), int(tr_chi.max_hp)])
	else:
		print("SELF_TEST_FAIL checks=%d failures=%d" % [checks, fails])
	return fails

func _get_arg(prefix: String, default_val: String = "") -> String:
	for a in OS.get_cmdline_user_args():
		var s := str(a)
		if s.begins_with(prefix):
			return s.substr(prefix.length())
	return default_val

func _get_part_arg() -> String:
	return _get_arg("--part=", "all")

func _get_seeds_arg() -> Array:
	return SEEDS_8 if _get_arg("--seeds=", "4") == "8" else SEEDS_4

func _get_zones_arg(default_zones: Array = ZONES) -> Array:
	var raw := _get_arg("--zones=", "")
	if raw == "":
		return default_zones
	if raw == "all5":
		return ALL_ZONES
	var out := []
	for item in raw.split(",", false):
		var z := item.strip_edges()
		if z in ALL_ZONES:
			out.append(z)
	return out if not out.is_empty() else default_zones

func _get_depth_arg(default_depth: int) -> int:
	var raw := _get_arg("--depth=", "0")
	var d := int(raw)
	return clampi(d, 1, 4) if d > 0 else default_depth

func _init():
	var t0 := Time.get_ticks_msec()
	var p := _get_part_arg()
	if p=="matrix":
		quit(_matrix())
		return
	if p in ["self_test", "weapons"]:
		var rc := _part_self_test() if p == "self_test" else _part_weapons(_get_zones_arg(["furnace"]), _get_seeds_arg(), _get_depth_arg(2))
		print("BENCH_DONE part=%s elapsed=%.2fs" % [p, float(Time.get_ticks_msec() - t0) * 0.001])
		quit(rc)
		return
	var seeds := _get_seeds_arg()
	var zones := _get_zones_arg(ZONES)
	if p in ["all", "1"]:
		_part1_seed107()
	if p in ["all", "2a"]:
		print("\n=== PART 2A: 分层耐久对照 (legacy_slow / fast_only, %d 种子, d%d) ===" % [seeds.size(), _get_depth_arg(1)])
		for mode in ["legacy_slow", "fast_only"]:
			_run_batch("dur=" + mode, zones, seeds, _get_depth_arg(1), {"dur": mode}, true)
	if p in ["all", "2b"]:
		print("\n=== PART 2B: 分层耐久对照 (current / tiered, %d 种子, d%d; current 兼作 d1 off 基线) ===" % [seeds.size(), _get_depth_arg(1)])
		for mode in ["current", "tiered"]:
			_run_batch("dur=" + mode, zones, seeds, _get_depth_arg(1), {"dur": mode}, true)
	if p in ["all", "3a"]:
		print("\n=== PART 3A: 指定重击破膜对照 (heavy_fragile / heavy_fragile_front_atk, d%d) ===" % _get_depth_arg(1))
		for mode in ["heavy_fragile", "heavy_fragile_front_atk"]:
			_run_batch("wb=" + mode, zones, seeds, _get_depth_arg(1), {"dur": "current", "ward_break": mode}, true)
	if p in ["all", "3b"]:
		print("\n=== PART 3B: 指定重击破膜对照 (heavy_fragile / heavy_fragile_front_atk, d%d) ===" % _get_depth_arg(2))
		for mode in ["heavy_fragile", "heavy_fragile_front_atk"]:
			_run_batch("wb=" + mode, zones, seeds, _get_depth_arg(2), {"dur": "current", "ward_break": mode}, true)
	if p in ["all", "4a"]:
		print("\n=== PART 4A: 回血方案对照 (dr_source / partial_ward, d%d) ===" % _get_depth_arg(1))
		for mode in ["dr_source", "partial_ward"]:
			_run_batch("heal=" + mode, zones, seeds, _get_depth_arg(1), {"dur": "current", "heal": mode}, true)
	if p in ["all", "4b"]:
		print("\n=== PART 4B: 回血方案对照 (dr_source / partial_ward, d%d) ===" % _get_depth_arg(2))
		for mode in ["dr_source", "partial_ward"]:
			_run_batch("heal=" + mode, zones, seeds, _get_depth_arg(2), {"dur": "current", "heal": mode}, true)
	if p in ["all", "5a"]:
		print("\n=== PART 5A: 加压与强化梯度对照 (d2_t0 / d2_t3; d2_t0 兼作 d2 off 基线) ===")
		_run_progression_tier("d2_t0", _get_depth_arg(2), 0, zones, seeds)
		_run_progression_tier("d2_t3", _get_depth_arg(2), 3, zones, seeds)
	if p in ["all", "5b"]:
		print("\n=== PART 5B: 加压与强化梯度对照 (d2_t5_core 含心脏与基因种子) ===")
		_run_progression_tier("d2_t5_core", _get_depth_arg(2), 5, zones, seeds)
	if p == "furnace_ablation":
		_part_furnace_ablation(_get_zones_arg(["furnace"]), seeds, _get_depth_arg(2))
	if p == "bell_gap":
		_part_bell_gap(seeds, _get_depth_arg(2))
	if p == "baseline":
		_part_baseline(zones, seeds)
	print("\nBENCH_DONE part=%s elapsed=%.2fs" % [p, float(Time.get_ticks_msec() - t0) * 0.001])
	quit(0)

# 单独输出逐房记录。每个进程按趟分片，无存档、无图形依赖。
func _matrix()->int:
	var jobs:=[]
	var pool:={"FIRE":Circuit.FIRE,"BROOD":Circuit.BROOD,"ICE":[13,19,30,33,26,68],"ROT":[14,41,48,55,25,67],"GEAR":[10,22,32,51,11,71]}
	var output_group:=_get_arg("--group=","levels")
	var group:=output_group.trim_prefix("r2_")
	if group=="stress":group="new"
	for z in ALL_ZONES:
		if group=="levels":
			for spec in [[1,0],[2,0],[2,3],[2,5],[3,5],[3,8],[4,8]]:
				for b in ["FIRE","BROOD"]:
					jobs.append([z,spec[0],spec[1],b,"base",{}])
		elif group=="entry" and z in ["furnace","spire","chamber"]:
			for tier in [3,5,8]:
				for b in ["FIRE","BROOD"]:
					jobs.append([z,1,tier,b,"base",{}])
		elif group=="new" and z in ["furnace","spire","chamber"]:
			for b in ["ICE","ROT","GEAR"]:
				for side in [-1,0,1]:
					jobs.append([z,3,8,b,["left","right","none"][side],{"side":side}])
		elif group=="ablation" and z=="furnace":
			for mode in ["dual","swords_only","disc_only","evolved","alt"]:
				var picks:={}
				if mode in ["swords_only","evolved"]:picks[0]={"3":"a","5":"a"}
				if mode in ["disc_only","evolved"]:picks[1]={"3":"a","5":"a"}
				if mode=="alt":picks={0:{"3":"b","5":"b"},1:{"3":"b","5":"b"}}
				jobs.append([z,2,3,"BROOD",mode,{"arms":{0:"swords",1:"disc"},"slot_picks":picks}])
		elif group=="arms" and z in ["bell","furnace","spire","chamber"]:
			for b in ["FIRE","BROOD","GEAR"]:
				var arms:={0:"swords",1:"disc"}
				if b=="GEAR":arms[4]="rail"
				for mode in ["empty","main","dual","evolved"]:
					var config:={"arms":{} if mode=="empty" else ({0:"swords"} if mode=="main" else arms)}
					if mode=="evolved":config["picks"]={"3":"a","5":"a"}
					jobs.append([z,2,3,b,mode,config])
	# 第二轮仅重跑受调整影响的组合，另用三组成型配装验证禁忌后三章。
	match output_group:
		"r2_levels":
			jobs=jobs.filter(func(j):return j[1]==4)
		"r2_arms":
			jobs=jobs.filter(func(j):return j[3]=="GEAR")
		"r2_new":
			jobs=jobs.filter(func(j):return j[3]=="ICE" and j[4]!="none")
		"r2_stress":
			jobs=jobs.filter(func(j):return j[4]!="none")
			for j in jobs:
				j[1]=4
				j[5].merge(_core_loadout_for("FIRE" if j[3]=="GEAR" else "BROOD","core"))
	var pilot:=_get_arg("--pilot=","")
	if pilot=="pace":
		jobs=jobs.filter(func(j):return (j[2]==0 and j[0] in ["reef","bell","furnace"]) or (j[1]==4 and j[0] in ["furnace","chamber"]) or (j[0]=="chamber" and j[2]==3))
	elif pilot=="ice":
		jobs=jobs.filter(func(j):return j[3]=="ICE" and j[4]!="none" and j[0] in ["furnace","chamber"])
	var shard:=int(_get_arg("--shard=","0"))
	var count:=int(_get_arg("--count=","1"))
	if jobs.is_empty() or shard<0 or shard>=count:return 1
	var path:="res://build/%s_%d.jsonl"%[output_group,shard]
	if pilot!="":path="res://build/pilot_%s_%d.jsonl"%[pilot,shard]
	var retry:=_get_arg("--retry=","0")=="1"
	var pending:={}
	if retry:
		var original:=FileAccess.open(path,FileAccess.READ)
		if original==null:return 1
		while not original.eof_reached():
			var line:=original.get_line()
			if line.is_empty():continue
			var row:Array=JSON.parse_string(line)
			if row[8]!="" and row[11][row[8]][10]:
				pending[str([row[0],int(row[1]),int(row[2]),row[3],row[4],row[5],int(row[6])])]=true
		original.close()
		path+=".retry"
	if not retry and FileAccess.file_exists(path+".retry"):
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".retry"))!=OK:return 1
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:return 1
	var n:=0
	for job in jobs:
		var b:String=job[3]
		var cfg:Dictionary=job[5].duplicate(true)
		cfg.merge({"matrix":true,"parts":pool[b],"tier":job[2]})
		if job[2]>=5 and b in ["FIRE","BROOD"]:cfg.merge(_core_loadout_for(b,"core"))
		for route in ROUTES:
			for sd in SEEDS_4:
				if (pilot!="" or output_group=="r2_stress") and sd not in [42,509]:continue
				n+=1
				if (n-1)%count!=shard:continue
				if retry:
					if not pending.has(str([job[0],job[1],job[2],b,job[4],route[0]+route[1],sd])):continue
					cfg["limit_cs"]=30000
				var t:=_run_one_trip(job[0],sd,job[1],b,route[0],route[1],cfg)
				if t.is_empty():
					printerr("INVALID ",job)
					return 1
				var rooms:={}
				for key in t.room_reports:
					var r:Dictionary=t.room_reports[key]
					rooms[key]=[r.clock,r.start_hp,r.hp,r.min_hp,r.total_hp_lost,r.ward_absorbed,r.heal_effective,r.skills_started,r.skills_settled,r.first_windup_tick,r.timeout]
				file.store_line(JSON.stringify([job[0],job[1],job[2],b,job[4],route[0]+route[1],sd,t.won,t.fail_room,t.max_hp,t.end_hp,rooms]))
				file.flush()
	file.close()
	print("MATRIX_DONE ",group," shard=",shard)
	return 0
