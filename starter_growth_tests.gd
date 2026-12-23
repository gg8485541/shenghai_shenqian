extends SceneTree
# 验证「纯 1 招素体短钳 + 5 空槽」开局、逐步成长梯度以及空槽 UI 绘制稳定性。

const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")

var checks := 0
var fails := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)

func _sim_room(parts: Array, room_key: String, fx := {}, seed_val := 42, depth := 1) -> Dictionary:
	var store := Lab.new("", false)
	store.data.boss_wins = 0 if (depth == 1 and room_key == "A" and parts == Lab.STARTER) else 1
	var journey := Run.new(store)
	journey.r.seed = seed_val
	journey.r.depth = depth
	journey.r.room = room_key
	journey.r.hp = 100
	journey.r.ward = 0
	journey.r.cool = []
	journey.r.charge = 0
	if room_key == "A":
		journey.freeze_segment(true)
	else:
		journey.ensure_segment_frozen()
	var f := Fight.new(parts, true, true, 50 if parts[0] == 0 else 0, 0, true, fx)
	f.enter(journey.r)
	while not f.over() and f.clock < 18000:
		f.tick()
	return {
		"won": f.hp > 0 and f.over(),
		"hp": f.hp,
		"min_hp": int(f.fight_stats.get("min_hp", f.hp)),
		"sec": f.clock * 0.01,
		"broken": f.broken,
		"torn": f.torn.size(),
		"stats": f.stats.duplicate(true),
		"discharge": f.history.filter(func(h): return str(h[4]) == "blast").size(),
		"dealt": f.dealt,
		"equipped": f.equipped_count(),
	}

func _check_scenes():
	for kit in [Lab.STARTER, [0, -1, -1, -1, -1, -1]]:
		var lab_sc = load("res://lab.tscn").instantiate()
		root.add_child(lab_sc)
		lab_sc.set_process(false)
		lab_sc.sound.muted = true
		if kit[0] == 0:
			lab_sc.lab.equip(lab_sc.lab.add_organ(0))
		lab_sc.queue_redraw()
		await process_frame
		await process_frame
		ok(lab_sc.display_parts() == kit, "lab displays real starter/partial kit " + str(kit))
		lab_sc.queue_free()
		await process_frame

		var er = load("res://engine_room.tscn").instantiate()
		root.add_child(er)
		er.set_process(false)
		er.sound.muted = true
		er.parts = kit.duplicate()
		er.reset()
		er.queue_redraw()
		await process_frame
		await process_frame
		ok(er.d.equipped_count() == kit.filter(func(x): return x >= 0).size(), "engine_room supports kit " + str(kit))
		er.mouse = Vector2(er.socket_x(0), 790)
		er.queue_redraw()
		await process_frame
		er.mouse = Vector2(er.socket_x(2), 790)
		er.queue_redraw()
		await process_frame
		er.queue_free()
		await process_frame

		var rf = load("res://reef.tscn").instantiate()
		root.add_child(rf)
		rf.set_process(false)
		rf.sound.muted = true
		if kit[0] == 0:
			rf.store.equip(rf.store.add_organ(0))
		rf.enter_room("A")
		rf.queue_redraw()
		await process_frame
		await process_frame
		ok(rf.parts == kit and rf.d.ids == kit, "reef enters combat with real kit " + str(kit))
		rf.queue_free()
		await process_frame

func run():
	# 1. Fresh lab checks
	ok(Lab.STARTER == [-1, -1, -1, -1, -1, -1], "STARTER is pure bare body [-1 x 6]")
	var fresh := Lab.new("", false)
	ok(fresh.preset_parts() == [-1, -1, -1, -1, -1, -1], "fresh preset_parts all empty")
	ok(fresh.circuit_parts() == [-1, -1, -1, -1, -1, -1], "circuit_parts does not fill fire fallback")

	# 2. Pure 1-skill bare body in Reef Room A
	var bare_a := _sim_room(Lab.STARTER, "A", {}, 42, 1)
	print("BARE  A: ", bare_a)
	ok(bare_a.stats[0][0] > 0, "bare body slot 0 casts short claw")
	var other_casts := 0
	for s in range(1, 6):
		other_casts += int(bare_a.stats[s][0]) + int(bare_a.stats[s][1]) + int(bare_a.stats[s][2])
	ok(other_casts == 0, "bare body empty slots 1..5 never cast")
	ok(bare_a.broken >= 1, "bare body breaks at least 1 enemy limb in Room A")
	ok(bare_a.won, "bare body can survive and clear Reef Room A")
	ok(bare_a.hp < 90, "bare body takes meaningful damage in Room A (hp=%d)" % bare_a.hp)

	# 3. Pure 1-skill bare body vs Reef Boss H
	var bare_h := _sim_room(Lab.STARTER, "H", {}, 42, 1)
	print("BARE  H: ", bare_h)
	ok(not bare_h.won, "pure bare body should NOT effortlessly solo Reef Boss H")

	# 4. Growth curve comparison across tiers
	var drill_fx := {0: {"part": 0, "tier": 3, "branch": "return_rend", "branch5": "", "innate": "", "instinct": ""}}
	var t1_a := _sim_room([0, -1, -1, -1, -1, -1], "A", drill_fx, 42, 1)
	var t1_h := _sim_room([0, -1, -1, -1, -1, -1], "H", drill_fx, 42, 1)
	var t3_a := _sim_room([0, 2, -1, -1, -1, 9], "A", drill_fx, 42, 1)
	var t3_h := _sim_room([0, 2, -1, -1, -1, 9], "H", drill_fx, 42, 1)
	var t3b_a := _sim_room([1, 3, -1, -1, -1, 9], "A", {}, 42, 1)
	var t3b_h := _sim_room([1, 3, -1, -1, -1, 9], "H", {}, 42, 1)
	var t6_a := _sim_room(Circuit.FIRE.duplicate(), "A", {}, 42, 1)
	var t6_h := _sim_room(Circuit.FIRE.duplicate(), "H", {}, 42, 1)
	print("1-ORG A: ", t1_a)
	print("1-ORG H: ", t1_h)
	print("3-DRL A: ", t3_a)
	print("3-DRL H: ", t3_h)
	print("3-BRD A: ", t3b_a)
	print("3-BRD H: ", t3b_h)
	print("6-ORG A: ", t6_a)
	print("6-ORG H: ", t6_h)
	ok(t1_a.won, "1-ORG [0,-1,-1,-1,-1,-1] clears Reef Room A")
	ok(not t1_h.won, "1-ORG [0,-1,-1,-1,-1,-1] does NOT solo Reef Boss H")
	ok(t3_a.won and t3_h.won, "3-ORG drill [0,2,-1,-1,-1,9] clears Reef Room A and Boss H")
	ok(t3b_a.won and t3b_h.won and float(t3b_h.sec) < 90.0, "3-ORG brood [1,3,-1,-1,-1,9] clears Reef Room A and Boss H under 90s")
	ok(t6_a.won and t6_h.won, "6-slot FIRE clears Reef Room A and Boss H")

	# 5. Scene draw checks
	await _check_scenes()

	print("STARTER_GROWTH_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)

func _init():
	run.call_deferred()
