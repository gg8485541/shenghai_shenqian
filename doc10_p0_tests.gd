extends SceneTree
# 10 号方案 P0 验收测试：1,000 种子受控随机编队、追猎可达率 100%、教学保护、确定性、重载隔离、双路径预告与旧档回退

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

func _new_run(z: String, depth: int, sd: int, boss_wins: int = 2, hunt: int = -1, goal: int = -1, with_contract: bool = false) -> Run:
	var s := Lab.new("", false)
	s.data.boss_wins = boss_wins
	s.data.bell_unlocked = true
	s.data.furnace_unlocked = true
	s.data.spire_unlocked = true
	s.data.chamber_unlocked = true
	s.data.endless_unlocked = true
	s.data.dive_zone = z
	s.data.hunt = hunt
	if with_contract:
		s.data.hunt_contract = {"id": "ct_%d" % sd, "part": 7, "faction": "bone_court", "relic": "", "fulfilled": false}
	var r := Run.new(s)
	r.r.seed = sd
	r.r.depth = depth
	r.r.goal = goal
	return r

func _test_1000_seeds():
	var zones := ["reef", "bell", "furnace", "spire", "chamber", "endless"]
	var total := 1000
	var bad_reach := 0
	var bad_rule := 0
	for k in total:
		var z: String = zones[k % zones.size()]
		var depth := 1 if (k % 2 == 0) else (2 if z != "endless" else (1 + (k % 4)))
		var ptbl: Array = Fight.part_table_for(z)
		var mode := k % 4
		var hunt := -1
		var goal := -1
		var contract := false
		if mode == 0:
			hunt = int(ptbl[k % 4]) # 器官追猎（含精英）
		elif mode == 1:
			goal = 1 + (k % 3) # 普通登记
		elif mode == 2 and z == "endless":
			contract = true
		elif mode == 2:
			hunt = int(ptbl[4]) # 首领部位追猎
		else:
			hunt = int(ptbl[1])
			goal = 2 # 故意制造器官追猎与登记目标冲突
		var r := _new_run(z, depth, 10000 + k * 7, 2, hunt, goal, contract)
		r.freeze_segment(true)
		var fm: Dictionary = r.r.formations
		var units_map: Dictionary = r.r.encounter_units
		var wave_graft_cap := 2 if z in ["chamber", "endless"] else 1
		var seg_grafts := 0
		var seg_cap := 1 if z in ["reef", "bell"] else (3 if z in ["furnace", "spire"] else 12)
		for rm_key in ["A", "B", "C", "D", "F_B", "F_C", "G", "H"]:
			var waves: Array = fm.get(rm_key, [])
			if waves.is_empty():
				bad_rule += 1
				continue
			for w_uids in waves:
				var w_units: Array = []
				for uid in w_uids:
					w_units.append(units_map[uid])
				if not r._is_wave_valid(w_units, rm_key, wave_graft_cap):
					bad_rule += 1
				for wu in w_units:
					for l in wu.get("limbs", []):
						if bool(l.get("grafted", false)):
							seg_grafts += 1
		if contract and seg_grafts > seg_cap + 1:
			bad_rule += 1
		# 校验追猎 100% 可达
		if contract:
			var found_c := false
			for uid in fm["G"][0]:
				var u: Dictionary = units_map[uid]
				if bool(u.get("contract_host", false)) and int(u.limbs[0].drop_part) == 7:
					found_c = true
			if not found_c:
				bad_reach += 1
		elif hunt >= 0:
			var found_h: bool = not (r.r.hunt_rooms as Array).is_empty()
			for rk in r.r.hunt_rooms:
				var in_rk := false
				for uid in fm[rk][0]:
					var u: Dictionary = units_map[uid]
					if int(u.limbs[0].drop_part) == hunt:
						in_rk = true
				if not in_rk:
					found_h = false
			if not found_h:
				if bad_reach < 5:
					print("MISS_HUNT: k=%d z=%s d=%d mode=%d hunt=%d rooms=%s" % [k, z, depth, mode, hunt, str(r.r.hunt_rooms)])
				bad_reach += 1
		elif goal in [1, 2, 3]:
			var found_g := false
			for rk in r.r.hunt_rooms:
				for uid in fm[rk][0]:
					if int(units_map[uid].species) == goal:
						found_g = true
			if not found_g:
				if bad_reach < 5:
					print("MISS_GOAL: k=%d z=%s d=%d mode=%d goal=%d rooms=%s" % [k, z, depth, mode, goal, str(r.r.hunt_rooms)])
				bad_reach += 1
	ok(bad_reach == 0, "1,000 种子合法目标可达率必须为 100%% (bad=%d)" % bad_reach)
	ok(bad_rule == 0, "1,000 种子波次容量/前排/辅助/嫁接/互斥必须 100%% 合规 (bad=%d)" % bad_rule)

func _test_tutorial_protection():
	var r := _new_run("reef", 1, 777, 0, -1, -1)
	r.start_room("A")
	ok(bool(r.r.tutorial_segment), "首胜前肉渠常压应启用教学保护")
	var fm: Dictionary = r.r.formations
	var um: Dictionary = r.r.encounter_units
	var expected := {"A": [0, 2], "B": [1, 0, 2], "C": [0, 2, 2], "D": [1, 0, 2], "F_B": [1, 1, 0], "F_C": [0, 2, 2], "G": [1, 0, 3], "H": [4]}
	for rk in expected:
		var got: Array = []
		for uid in fm[rk][0]:
			var u: Dictionary = um[uid]
			got.append(int(u.species))
			ok(str(u.faction_variant) == "wild", "教学段阵营必须为 wild")
			ok(not bool(u.limbs[0].grafted), "教学段不得出现嫁接")
			ok((u.traits as Dictionary).is_empty(), "教学段不得出现特性")
		ok(got == expected[rk], "教学段 %s 房固定编队应保持一致" % rk)

func _test_determinism_and_reload():
	var r1 := _new_run("furnace", 2, 54321, 2, 5, -1)
	r1.start_room("A")
	var r2 := _new_run("furnace", 2, 54321, 2, 5, -1)
	r2.start_room("A")
	ok(JSON.stringify(r1.r.formations) == JSON.stringify(r2.r.formations), "同输入两次冻结的 formations 必须完全一致")
	ok(str(r1.r.hunt_uid) == str(r2.r.hunt_uid), "同输入两次冻结的 hunt_uid 必须完全一致")
	# 模拟存档重载后再调 ensure_segment_frozen()
	var saved_json := JSON.stringify(r1.r)
	var r3 := _new_run("furnace", 2, 99999, 2, -1, -1)
	r3.r = JSON.parse_string(saved_json)
	r3.ensure_segment_frozen()
	ok(JSON.stringify(r3.r.formations) == JSON.stringify(r1.r.formations), "重载存档后不得重抽编队")

func _test_fork_preview_and_auto_route():
	var r := _new_run("reef", 2, 20260, 2, 59, -1) # 追猎蟹壳（species=1, HUNT_TABLE part=59）
	r.start_room("A")
	var pb := r.room_preview("B")
	var pc := r.room_preview("C")
	ok(bool(pb.has_hunt) != bool(pc.has_hunt) or (bool(pb.has_hunt) and bool(pc.has_hunt)), "追猎蟹壳至少在 B/C 之一命中")
	if bool(pb.has_hunt) and bool(pc.has_hunt):
		ok(not bool(pb.misses_hunt) and not bool(pc.misses_hunt), "两路都命中时均不得标错过追猎")
	elif bool(pb.has_hunt):
		ok(bool(pc.misses_hunt), "仅 B 命中时 C 应标错过追猎")
	else:
		ok(bool(pb.misses_hunt), "仅 C 命中时 B 应标错过追猎")
	var pick := r.recommended_branch("fork", 2, 100, false)
	var picked_pv := r.room_preview(pick)
	ok(bool(picked_pv.has_hunt), "自动追猎选路必须命中目标")
	# 进房应自动锁定 hunt_uid（若该房间含 hunt_uid）
	r.start_room(pick)
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	var has_hunt_uid := false
	for u in f.targets:
		if str(u.get("uid", "")) == str(r.r.hunt_uid):
			has_hunt_uid = true
	if has_hunt_uid:
		ok(str(f.targets[f.victim()].uid) == str(r.r.hunt_uid), "进入含 hunt_uid 的房间应自动锁定目标")

func _test_conflict_priority_and_legacy_fallback():
	# 器官追猎与普通登记冲突时优先器官追猎并给出警告
	var r := _new_run("reef", 1, 8888, 2, 2, 2) # hunt=蟹壳(2), goal=毒蟾(species 2 -> part 9)
	r.start_room("A")
	ok(str(r.r.hunt_warning) != "", "器官追猎与普通登记冲突时应产生 hunt_warning")

	# 旧档回退：无 encounter_version / formations 仍可正常开战与结算
	var s := Lab.new("", false)
	var rl := Run.new(s)
	rl.r = {"zone": "reef", "phase": "fight", "room": "B", "hp": 100, "ward": 0, "cool": [], "charge": 0, "depth": 1, "path": "B", "visited": "A", "side": 4, "log": [], "reward_log": [], "amount": 0, "points": 0, "seed": 42, "route": 0, "goal": -1, "stop": "", "wins": 0, "attempt": 1, "settled_rooms": [], "claimed_contracts": []}
	var fl := Fight.new(Circuit.FIRE)
	fl.enter(rl.r)
	ok(fl.targets.size() >= 2, "旧档无快照仍可正常创建战斗敌人")
	for i in fl.targets.size():
		fl.targets[i].hp = 0
	rl.settle(fl)
	ok(rl.r.phase == "D", "旧档无快照战斗结束后可正常结算推进")

func _init():
	_test_1000_seeds()
	_test_tutorial_protection()
	_test_determinism_and_reload()
	_test_fork_preview_and_auto_route()
	_test_conflict_priority_and_legacy_fallback()
	print("DOC10_P0_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
