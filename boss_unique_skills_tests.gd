extends SceneTree
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")
const EnemyDraw = preload("res://enemy_draw.gd")

var checks := 0
var failures := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)

func _make_boss(zone: String, depth: int = 1, ids: Array = Circuit.FIRE) -> Fight:
	var f := Fight.new(ids, true, true, 0, 0, true, {}, {}, "heart_embryo")
	f.enter({"zone": zone, "room": "H", "depth": depth, "hp": 100, "ward": 0, "charge": 40, "cool": [], "path": "", "side": 4, "seed": 42})
	return f

func _init():
	var zones := ["reef", "bell", "furnace", "spire", "chamber", "endless"]
	var p4_ids := {}
	var p5_ids := {}
	var shock_ids := {}
	var shock_labels := {}

	# 1. Verify all 6 bosses have strictly unique part 4, part 5, and shock skills (18 total)
	for z in zones:
		var f4 := _make_boss(z)
		f4.targets[0].sk_cd = 1
		f4.targets[0].sk2_cd = 9999
		f4.targets[0].atk_cd = 9999
		f4.boss_shock_cd = 9999
		f4.enemy_step()
		var k4 := str(f4.targets[0].get("windup_kind", ""))
		ok(k4 != "", "%s boss part 4 should start windup" % z)
		p4_ids[k4] = z

		var f5 := _make_boss(z)
		f5.torn.append(4)
		f5.targets[0].sk_cd = 9999
		f5.targets[0].sk2_cd = 1
		f5.targets[0].atk_cd = 9999
		f5.boss_shock_cd = 9999
		f5.enemy_step()
		var k5 := str(f5.targets[0].get("windup_kind", ""))
		ok(k5 != "", "%s boss part 5 should start windup" % z)
		p5_ids[k5] = z

		var fs := _make_boss(z)
		var spec := fs.boss_shock_spec()
		var sid := str(spec.get("id", ""))
		var wlbl := str(spec.get("windup_label", ""))
		ok(sid != "" and wlbl != "", "%s boss_shock_spec valid" % z)
		shock_ids[sid] = z
		shock_labels[wlbl] = z
		fs.boss_shock_wind = 120
		var warns := fs.active_warnings()
		var found_shock := false
		for w in warns:
			if str(w.get("kind", "")) == "boss_shock":
				found_shock = true
				ok(str(w.get("label", "")) == wlbl, "%s warning label matches boss_shock_spec" % z)
				ok(str(w.get("shock_id", "")) == sid, "%s warning shock_id matches boss_shock_spec" % z)
		ok(found_shock, "%s active_warnings includes boss_shock" % z)
		if z != "reef":
			ok(not ("闸门" in wlbl), "%s shock windup_label must not leak reef text: %s" % [z, wlbl])

	ok(p4_ids.size() == 6, "All 6 bosses have unique part 4 skill IDs (got %d: %s)" % [p4_ids.size(), str(p4_ids.keys())])
	ok(p5_ids.size() == 6, "All 6 bosses have unique part 5 skill IDs (got %d: %s)" % [p5_ids.size(), str(p5_ids.keys())])
	ok(shock_ids.size() == 6, "All 6 bosses have unique shock IDs (got %d: %s)" % [shock_ids.size(), str(shock_ids.keys())])
	ok(shock_labels.size() == 6, "All 6 bosses have unique shock labels (got %d)" % shock_labels.size())

	# 2. Verify Endless Sovereign independent skills, phase-echo cycling, pressure siphon, Phase 2 overload & zero text leaks
	var fe := _make_boss("endless", 1)
	ok(fe.echo_mode == "bell" and fe.sovereign_phase_echo == "bell", "Endless depth 1 starts in bell echo")
	fe.messages.clear()
	# Bell phase cleave -> delays slot 0 and shifts to furnace
	fe.cd[0] = 100
	fe._start_windup(0, 1, "sovereign_cleave", "深渊巨臂 · 钟律裂劈")
	fe.enemy_step()
	ok(fe.cd[0] >= 145, "Sovereign bell cleave delays main arm cooldown (got %d)" % fe.cd[0])
	ok(fe.sovereign_phase_echo == "furnace" and fe.sovereign_shift_count == 1, "Sovereign shifts bell -> furnace after cleave")
	ok(fe.echo_mode == "bell", "Sovereign shift must NOT mutate room echo_mode")
	# Furnace phase cleave -> applies burn & heals boss, shifts to spire
	fe.targets[0].hp = fe.targets[0].maximum - 300
	var hp_pre_heal := int(fe.targets[0].hp)
	fe._start_windup(0, 1, "sovereign_cleave", "深渊巨臂 · 熔渊噬劈")
	fe.enemy_step()
	ok(int(fe.player_statuses.get("burn", 0)) >= 2 and int(fe.targets[0].hp) > hp_pre_heal, "Sovereign furnace cleave burns & lifesteals")
	ok(fe.sovereign_phase_echo == "spire" and fe.sovereign_shift_count == 2, "Sovereign shifts furnace -> spire")
	# Spire phase cleave -> applies blight & shifts back to bell
	fe._start_windup(0, 1, "sovereign_cleave", "深渊巨臂 · 灵渊裂斩")
	fe.enemy_step()
	ok(int(fe.player_statuses.get("blight", 0)) >= 2 and fe.sovereign_phase_echo == "bell", "Sovereign spire cleave blights & wraps to bell")
	# Sovereign core pulse -> siphons pressure and grants shield
	fe.pressure = 30
	fe.targets[0].shield = 0.0
	fe._start_windup(0, 1, "sovereign_core_pulse", "深渊核 · 虚空虹吸")
	fe.enemy_step()
	ok(fe.pressure == 18 and float(fe.targets[0].shield) > 300.0, "Sovereign core pulse siphons 12 pressure and grants scaled shield")
	# Sovereign shockwave -> sovereign_collapse
	fe.boss_shock_wind = 1
	fe._step_boss_mechanics()
	for m in fe.messages:
		var ms := str(m)
		ok(not ("半苏醒造物主" in ms) and not ("闸门" in ms), "Endless Sovereign messages must not leak Creator/Warden text: %s" % ms)
	# Phase 2 overload -> summons ally, shifts echo, shortens sk_max
	var sk_before := int(fe.targets[0].sk_max)
	var shifts_before := fe.sovereign_shift_count
	fe.targets[0].hp = roundi(fe.targets[0].maximum * 0.45)
	fe._step_boss_mechanics()
	ok(fe.boss_phase == 2 and fe.targets.size() >= 2, "Sovereign Phase 2 summons ally")
	ok(int(fe.targets[0].sk_max) < sk_before and fe.sovereign_shift_count == shifts_before + 1, "Sovereign Phase 2 overloads sk_max and shifts echo")

	# 3. Verify Endless independent borrow() effects (0..5)
	var fb := _make_boss("endless", 1)
	fb.pressure = 10
	fb.cd[1] = 200
	fb.grafts.append([5, fb.clock + 100])
	fb.borrow()
	ok(fb.pressure == 35 and fb.ward > 20.0 and fb.cd[1] < 100, "Borrowing Endless Core (part 5) restores +25 pressure, ward, and shortens CD")
	var fb0 := _make_boss("endless", 1)
	fb0.grafts.append([0, fb0.clock + 100])
	fb0.borrow()
	ok(int(fb0.targets[0].get("blood", 0)) >= 2, "Borrowing Endless part 0 applies bleed (independent from Chamber ward)")

	# 4. Verify Chamber 4 enemies distinct mechanics
	# 4a. chamber_wing extra ward break when fragile
	var fc := Fight.new(Circuit.FIRE, true, true, 0, 0, true, {}, {}, "heart_embryo")
	fc.enter({"zone": "chamber", "room": "G", "depth": 1, "hp": 100, "ward": 0, "charge": 0, "cool": [], "path": "", "side": 4, "seed": 42})
	# chamber_gear (sp=1) shields self and adjacent front-row ally (sp=0)
	var gear_i := fc.creatures.find(1)
	var wing_i := fc.creatures.find(0)
	fc.targets[gear_i].shield = 0.0
	fc.targets[wing_i].shield = 0.0
	fc._start_windup(gear_i, 1, "chamber_gear", "黄金枢轮")
	fc.enemy_step()
	ok(float(fc.targets[gear_i].shield) > 100.0 and float(fc.targets[wing_i].shield) > 50.0, "Golden Gear Guard shields both self and front-row ally")
	# chamber_mimic (sp=2) adapts to player main arm (ids[0]=0 -> burn; ids[0]=1 -> bleed)
	var mimic_i := fc.creatures.find(2)
	fc.player_statuses.clear()
	fc._start_windup(mimic_i, 1, "chamber_mimic", "拟态破绽")
	fc.enemy_step()
	ok(int(fc.player_statuses.get("burn", 0)) >= 2, "Chamber Mimic adapts to mech/fire main arm (ids[0]=0) with burn")
	var fc_bleed := Fight.new(Circuit.BROOD, true, true, 0, 0, true, {}, {}, "heart_embryo")
	fc_bleed.enter({"zone": "chamber", "room": "G", "depth": 1, "hp": 100, "ward": 0, "charge": 0, "cool": [], "path": "", "side": 4, "seed": 42})
	var mimic_b := fc_bleed.creatures.find(2)
	fc_bleed.player_statuses.clear()
	fc_bleed._start_windup(mimic_b, 1, "chamber_mimic", "拟态破绽")
	fc_bleed.enemy_step()
	ok(int(fc_bleed.player_statuses.get("bleed", 0)) >= 2, "Chamber Mimic adapts to brood/bleed main arm (ids[0]=1) with bleed")
	# chamber_law (sp=3) delays fastest cooling slot & restores front-row shell
	var law_i := fc.creatures.find(3)
	fc.cd[0] = 100
	fc.targets[wing_i].shell = 10
	fc._start_windup(law_i, 1, "chamber_law", "圣骸律印")
	fc.enemy_step()
	ok(fc.cd[0] >= 150 and int(fc.targets[wing_i].shell) >= 20, "Law Enforcer delays player CD and restores front-row shell")

	# 5. Verify Endless 4 enemies use independent skill IDs and 5-chapter visual_zone mix
	var fe_g := Fight.new(Circuit.FIRE, true, true, 0, 0, true, {}, {}, "heart_embryo")
	fe_g.enter({"zone": "endless", "room": "G", "depth": 1, "hp": 100, "ward": 0, "charge": 30, "cool": [], "path": "", "side": 4, "seed": 42})
	var endless_kinds := {}
	for i in fe_g.targets.size():
		fe_g.targets[i].sk_cd = 1
		fe_g.targets[i].atk_cd = 9999
		fe_g.targets[i].pipe_cd = 9999
	fe_g.enemy_step()
	for i in fe_g.targets.size():
		var wk := str(fe_g.targets[i].get("windup_kind", ""))
		if wk != "":
			endless_kinds[wk] = true
			ok(wk.begins_with("endless_"), "Endless non-boss skill ID should start with endless_ (got %s)" % wk)
	ok(endless_kinds.size() == 4, "Endless G room covers all 4 unique endless enemy skills (got %d: %s)" % [endless_kinds.size(), str(endless_kinds.keys())])

	# Verify 5-chapter visual_zone mix across endless depths & seats, while preserving EnemyDraw.chassis_id_for("endless", 0)
	var seen_vz := {}
	for dep in range(1, 6):
		var fm := Fight.new(Circuit.FIRE, true, true, 0, 0, true, {}, {}, "heart_embryo")
		fm.enter({"zone": "endless", "room": "G", "depth": dep, "hp": 100, "ward": 0, "charge": 0, "cool": [], "path": "", "side": 4, "seed": 42})
		for u in fm.targets:
			var vz := str(u.get("visual_zone", ""))
			if vz != "":seen_vz[vz] = true
	ok(seen_vz.size() == 5, "Endless non-boss visual_zone spans all 5 chapters (got %d: %s)" % [seen_vz.size(), str(seen_vz.keys())])
	ok(EnemyDraw.chassis_id_for("endless", 0) == "ch_gear_guard", "EnemyDraw.chassis_id_for('endless', 0) preserved for compatibility")

	print("BOSS_UNIQUE_SKILLS_TESTS: checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
