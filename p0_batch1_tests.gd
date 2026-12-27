extends SceneTree
# 第一批（清雷包）P0 回归测试：
# 1. part >= 10 扩展器官 UI/结算/反向嫁接零越界
# 2. body_mutation_tags() 修复 ward(2)/seed_sacred_porcelain + 支持 10–71 号器官标签
# 3. 第四层盲眼司祭(spire)断肢芽可被高灼烧(>=6)与锅炉引爆焦封
# 4. 跨章物种研究 Key 隔离 + legacy_map 兼容 bell_0..3 & b0..3 + 实战 register_organ_gene()
# 5. E 房/保底文案适配 130/85 动态血上限
# 6. 双部位哨兵多部位飞肢 + 独立骨骼嫁接件 + 零 .ctex 报错
# 7. mild_gore 开关持久化 + menu 续玩动态章节名 + art/menu/bg.png

const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")
const EnemyDraw = preload("res://enemy_draw.gd")
const Preferences = preload("res://preferences.gd")

var checks := 0
var fails := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)

func _test_extended_parts_no_oob():
	var s := Lab.new("", false)
	s.data.endless_unlocked = true
	s.data.dive_zone = "endless"
	var u10 := s.add_organ(10, "blue", "twin", "drop")
	var u38 := s.add_organ(38, "purple", "hunger", "drop")
	var u71 := s.add_organ(71, "white", "", "drop")
	ok(Lab.part_name(10) != "" and Lab.part_slot(10) == 0, "Lab.part_name/part_slot works for part 10")
	ok(Lab.part_name(38) != "" and Lab.part_cd(38) > 0.0, "Lab.part_name/part_cd works for part 38")
	ok(Lab.part_name(71) != "" and Lab.part_slot(71) == 5, "Lab.part_name/part_slot works for part 71")
	ok(u10 >= 0 and u38 >= 0 and u71 >= 0, "extended organs added to inventory")

	# engine_room.slot_detail() 对 part >= 10 不越界
	var er = load("res://engine_room.tscn").instantiate()
	root.add_child(er)
	er.parts = [10, 22, 46, 51, 24, 71]
	er.d = Circuit.new(er.parts, true, true)
	for j in 6:
		var lines: Array = er.slot_detail(j)
		ok(lines.size() >= 2 and Lab.part_name(er.parts[j]) in str(lines[0]), "engine_room.slot_detail safe for part %d" % er.parts[j])
	er.queue_free()

	# reef_run 结算与无尽契约对 part >= 10 不越界
	var rr := Run.new(s)
	s.data.hunt_contract = {"id": "c_ext_10", "active": true, "part": 10, "faction": "brass_order", "relic": "relic_ichor_leech", "fulfilled": false}
	rr._fulfill_contract()
	ok(Lab.part_name(10) in str(rr.r.stop), "reef_run._fulfill_contract formats part 10 without OOB (got: %s)" % str(rr.r.stop))
	ok(s.is_organ_registered(10), "contract fulfillment registers organ gene 10")

	# reef_fight 反向嫁接对 part >= 10 显示真实短名而非素体短钳
	var f := Fight.new([10, 2, 4, 6, 7, 8], true, true)
	f.enter({"zone": "chamber", "room": "H", "depth": 1, "hp": 100, "ward": 0, "charge": 0, "cool": [], "seed": 1234, "path": "B", "side": 4, "mutations": []})
	var announced := []
	f.pulse.connect(func(kind, _src, _dst, _val, lbl):
		if kind == "announce" or str(lbl) != "":
			announced.append(str(lbl))
	)
	f._start_reverse_graft()
	var joined := " | ".join(announced)
	ok(Lab.part_short(10) in joined, "reverse graft announce uses Registry.short_of(10) (got: %s)" % joined)

func _test_mutation_tags_and_10_to_71():
	var s := Lab.new("", false)
	s.data.organs.clear()
	for slot in 6:
		s.data.presets[0].slots[str(slot)] = ""
	# 仅装 1 号血镰不应误判 ward
	var uid1 := s.add_organ(1, "white", "", "drop")
	s.data.presets[0].slots["0"] = str(uid1)
	var rr := Run.new(s)
	var t1: Dictionary = rr.body_mutation_tags()
	ok(bool(t1.bleed) and not bool(t1.ward), "part 1 (blood sickle) sets bleed and NOT ward")

	# 装 2 号锯盾应点亮 ward 且不误判 burn
	s.data.presets[0].slots["0"] = ""
	var uid2 := s.add_organ(2, "white", "", "drop")
	s.data.presets[0].slots["1"] = str(uid2)
	var t2: Dictionary = rr.body_mutation_tags()
	ok(bool(t2.ward) and not bool(t2.burn), "part 2 (saw shield) sets ward and NOT burn")

	# seed_sacred_porcelain 拼写修正后应点亮 ward
	s.data.presets[0].slots["1"] = ""
	s.data.gene_seeds["dermal"] = "seed_sacred_porcelain"
	var t3: Dictionary = rr.body_mutation_tags()
	ok(bool(t3.ward), "seed_sacred_porcelain sets ward")
	s.data.gene_seeds["dermal"] = ""

	# 10–71 号器官标签识别（14 腐鞭 -> blight，15 电矛 -> stasis，22 齿轮盾 -> ward，47 -> sync）
	var uid14 := s.add_organ(14, "white", "", "drop")
	var uid15 := s.add_organ(15, "white", "", "drop")
	var uid47 := s.add_organ(47, "white", "", "drop")
	s.data.presets[0].slots["0"] = str(uid14)
	var t14: Dictionary = rr.body_mutation_tags()
	ok(bool(t14.blight), "part 14 (rot whip) sets blight")
	s.data.presets[0].slots["0"] = str(uid15)
	var t15: Dictionary = rr.body_mutation_tags()
	ok(bool(t15.stasis), "part 15 (arc bone spear) sets stasis")
	s.data.presets[0].slots["0"] = ""
	s.data.presets[0].slots["2"] = str(uid47)
	var t47: Dictionary = rr.body_mutation_tags()
	ok(bool(t47.sync), "part 47 (cdr_overflow) sets sync")

func _test_spire_boss_cauterize():
	# 1) mark() 高层灼烧 (>=6) 焦封四层盲眼司祭
	var f1 := Fight.new(Circuit.FIRE, true, true)
	f1.enter({"zone": "spire", "room": "H", "depth": 1, "hp": 100, "ward": 0, "charge": 0, "cool": [], "seed": 2026, "path": "B", "side": 4, "mutations": []})
	f1.boss_regen_tick = 400
	f1.boss_cauterize_end = 0
	f1.mark(0, true, 6)
	ok(f1.boss_regen_tick == 200 and f1.boss_cauterize_end > f1.clock and f1.boss_cauterize_count == 1,
		"spire boss stump cauterized by >=6 burn via mark() (tick=%d count=%d)" % [f1.boss_regen_tick, f1.boss_cauterize_count])

	# 2) boiler() 引爆焦封四层盲眼司祭
	var f2 := Fight.new(Circuit.FIRE, true, true)
	f2.enter({"zone": "spire", "room": "H", "depth": 1, "hp": 100, "ward": 0, "charge": 0, "cool": [], "seed": 2027, "path": "B", "side": 4, "mutations": []})
	f2.targets[0].burn = 3
	f2.boss_regen_tick = 500
	f2.boss_cauterize_end = 0
	f2.boiler({"slot": 2, "cause": Circuit.NORMAL, "seen": {}, "hops": 0})
	ok(f2.boss_regen_tick == 250 and f2.boss_cauterize_end > f2.clock and f2.boss_cauterize_count == 1,
		"spire boss stump cauterized by boiler() (tick=%d count=%d)" % [f2.boss_regen_tick, f2.boss_cauterize_count])

func _test_gene_keys_and_registration():
	var s := Lab.new("", false)
	s.data.bell_unlocked = true
	s.data.furnace_unlocked = true
	s.data.spire_unlocked = true
	s.data.chamber_unlocked = true
	s.data.endless_unlocked = true
	var rr := Run.new(s)

	# 各层 species=0 互不覆盖
	rr.r.zone = "reef"
	rr._register_gene_and_research(0, true, true)
	rr.r.zone = "bell"
	rr._register_gene_and_research(0, true, true)
	rr.r.zone = "furnace"
	rr._register_gene_and_research(0, true, true)
	rr.r.zone = "spire"
	rr._register_gene_and_research(0, true, true)
	ok(s.data.genes.has("0") and s.data.genes.has("bell_0") and s.data.genes.has("furnace_0") and s.data.genes.has("spire_0"),
		"species gene keys isolated per chapter without overwriting reef '0'")
	ok(int(s.data.research.get("0", 0)) == 1 and int(s.data.research.get("bell_0", 0)) == 1 and int(s.data.research.get("furnace_0", 0)) == 1,
		"species research counts isolated per chapter")
	ok(s.is_organ_registered(22), "bell_0 gene registers bell organ 22 via legacy_map")
	ok(s.is_organ_registered(53), "furnace_0 gene registers furnace organ 53 via legacy_map")

	# 兼容旧档 b0..b3
	var s_old := Lab.new("", false)
	s_old.data.genes["b0"] = true
	s_old.data.genes["b2"] = true
	ok(s_old.is_organ_registered(22) and s_old.is_organ_registered(24), "legacy b0/b2 keys still recognized by is_organ_registered")
	ok(s_old.insect_genes_registered() >= 1, "legacy b2 key counted by insect_genes_registered")

	# 实战掉落调用 register_organ_gene()
	var s_drop := Lab.new("", false)
	var rr_drop := Run.new(s_drop)
	rr_drop.r.zone = "furnace"
	rr_drop._settle_candidate({
		"origin_uid": "t/1", "origin_socket": "arm_socket", "species": 1, "host_species": 1,
		"drop_part": 10, "faction_variant": "wild", "wave": 1, "seat": 0,
		"broken": true, "killed": true, "is_boss": false, "grafted": false, "is_hunt": false,
	})
	ok(s_drop.data.get("registered_organs", {}).has("10"), "_settle_candidate calls register_organ_gene(10)")

func _test_dynamic_max_hp_and_fallback_text():
	var s := Lab.new("", false)
	s.data.gene_seeds["frame"] = "seed_ossmodula"
	var rr := Run.new(s)
	ok(rr._player_max_hp() == 130, "ossmodula max hp is 130")
	rr.r.hp = 90
	rr.r.mutation_node = "test_node"
	rr.r.pending_mutation_offer = ["mut_ember_spill"]
	ok(rr.claim_mutation_fallback(), "claim_mutation_fallback succeeds")
	ok(int(rr.r.hp) == 113, "fallback heals 18%% of 130 = +23 (90 -> 113, got %d)" % int(rr.r.hp))
	ok("+18%" in str(rr.r.log[0]), "fallback log uses +18%% instead of hardcoded +18 (got: %s)" % str(rr.r.log[0]))

func _test_combat_visual_fixes():
	# 1) 双部位哨兵先拆肩颚时，limb_break 携带 "shoulder_jaw" 且 flying_limb_spec 返回 jaw_upper.png
	var f := Fight.new(Circuit.FIRE, true, true)
	f.enter({"zone": "furnace", "room": "F", "depth": 2, "hp": 100, "ward": 0, "charge": 0, "cool": [], "seed": 4040, "path": "B", "side": 4, "mutations": []})
	var sentinel_idx := -1
	for i in f.targets.size():
		if f.creatures[i] == 1 and (f.targets[i].get("limbs", []) as Array).size() >= 2:
			sentinel_idx = i
			break
	if sentinel_idx < 0:
		var u := f._make_enemy(1, 0, false, "wild")
		f.equip_sentinel_dual_parts_unit(u)
		f.targets = [u]
		f.creatures = [1]
		sentinel_idx = 0
	var captured := []
	f.pulse.connect(func(kind, _src, _dst, _val, lbl):
		if kind == "limb_break":
			captured.append(str(lbl))
	)
	# 切换到肩颚并击破
	var u_sent: Dictionary = f.targets[sentinel_idx]
	u_sent["active_socket"] = "shoulder_socket"
	u_sent["shell"] = 1
	f.hit(sentinel_idx, 1, 0, null, 50)
	ok(captured.size() == 1 and captured[0] == "shoulder_jaw", "breaking sentinel shoulder emits limb_break label 'shoulder_jaw' (got: %s)" % str(captured))

	var ed := EnemyDraw.new()
	var fspec := ed.flying_limb_spec("furnace", 1, "shoulder_jaw")
	ok(str(fspec.get("path", "")) == "sentinel/jaw_upper.png", "flying_limb_spec for shoulder_jaw returns sentinel/jaw_upper.png")
	# tex() 从原始 PNG 缓冲加载成功且不触发 .ctex 错误
	var t_matron := ed.tex("matron/body.png")
	ok(t_matron != null and t_matron.get_width() > 0, "enemy_draw.tex('matron/body.png') loads cleanly from raw PNG buffer")

func _test_mild_gore_and_menu_resume():
	var tag := str(Time.get_ticks_usec())
	var save_path := "user://p0_menu_" + tag + ".json"
	var cfg_path := "user://p0_prefs_" + tag + ".cfg"
	var p := Preferences.new(cfg_path)
	ok(not p.mild_gore, "mild_gore defaults to false")
	p.mild_gore = true
	ok(p.save() == OK, "preferences saves mild_gore")
	var p2 := Preferences.new(cfg_path)
	ok(p2.mild_gore == true, "preferences reloads mild_gore=true")

	# menu.gd 设置页第 4 项切换 mild_gore，主背景非空，续玩按钮按 zone 变化
	var m = load("res://menu.tscn").instantiate()
	m.path = save_path
	m.prefs = Preferences.new(cfg_path)
	root.add_child(m)
	ok(m.bg != null, "menu bg loads from res://art/menu/bg.png")
	m.selected = 4
	m.activate() # 进入设置
	ok(m.page == "settings" and m.rows()[4] == "低血腥模式" and m.rows()[5] == "音乐音量" and m.rows()[6] == "音效音量" and m.rows()[7] == "血液强度" and m.rows()[8] == "组织碎片" and m.rows()[9] == "屏幕强闪" and m.rows()[10] == "伤害跳字" and m.rows()[11] == "返回", "settings menu includes 低血腥模式, 音乐/音效音量, 独立特效开关 and 返回")
	m.selected = 4
	m.activate() # 切换 mild_gore (true -> false)
	ok(not m.prefs.mild_gore, "activating index 4 toggles mild_gore")
	m.selected = 5
	m.activate(-1) # 音乐音量 75 -> 65
	m.selected = 6
	m.activate(-1) # 音效音量 90 -> 80
	var p3 := Preferences.new(cfg_path)
	ok(p3.bgm_volume == 65 and p3.sfx_volume == 80, "preferences saves bgm_volume and sfx_volume")
	m.selected = 10
	ok(m.prefs.damage_detail==1, "default damage detail")
	m.activate(1)
	ok(Preferences.new(cfg_path).damage_detail==2, "full damage detail persists")
	m.activate(1)
	ok(Preferences.new(cfg_path).damage_detail==0, "compact damage detail persists")
	m.selected = 11
	m.activate() # 返回
	ok(m.page == "main", "index 11 returns from settings to main")

	# 不同章节的途中存档显示对应续玩名
	for pair in [["bell", "继续骨钟工坊"], ["furnace", "继续炼血熔炉"], ["spire", "继续灵视菌塔"], ["chamber", "继续造物主心室"], ["endless", "继续无尽深渊"]]:
		var st := Lab.new(save_path, true)
		st.data.boss_wins = 1
		st.data.reef = {"zone": pair[0], "phase": "fork", "room": "A"}
		st.save()
		m.read_slot()
		ok(m.rows()[0] == pair[1], "menu resume label for zone %s is %s (got: %s)" % [pair[0], pair[1], m.rows()[0]])

	m.queue_free()
	var dir := DirAccess.open("user://")
	if dir:
		if dir.file_exists(save_path.get_file()): dir.remove(save_path.get_file())
		if dir.file_exists(cfg_path.get_file()): dir.remove(cfg_path.get_file())

func _test_feedback():
	var r = load("res://reef.tscn").instantiate()
	r.d = Fight.new(Circuit.FIRE, true, true)
	r.d.enter({"zone":"furnace","room":"H","depth":2,"hp":100,"ward":0,"charge":0,"cool":[],"seed":4040,"path":"B","side":4,"mutations":[]})
	r.add_child(r.sound) # 此测试不进场景树，手动建立音频节点的生命周期。
	r.debris_on = false
	ok("拆部位" in r._boss_counter(), "unlocked boss counter")
	r.d.boss_native_locked = true
	ok(r._boss_counter() == "破韧打断", "locked boss counter")
	r.d._spawn_spider_wave(0,"test",0,5)
	r.d.pressure = 32
	ok("压力不足" in r._swarm_counter(), "swarm low pressure")
	r.d.pressure = 33
	ok("空格放压" in r._swarm_counter(), "swarm ready")
	r.d.until = 1
	r.d.clock = 2
	ok("泄压中" in r._swarm_counter(), "swarm cooldown")
	for level in 3:
		r.damage_detail = level
		r.events.clear()
		r.nums.clear()
		r.time = 0.0
		r.receive("damage",0,0,15,"")
		r.time = 0.15
		r.receive("damage",-1,0,18,"")
		ok(r.nums.size()==1 and r.nums[0][5]==33 and r.nums[0][4], "merged damage %d"%level)
		r.time = 0.4
		r.receive("damage",0,0,5,"")
		ok(r.nums.size()==(1 if level==0 else 2), "detail window %d"%level)
		r.d.targets[0] = r.d.targets[0].duplicate(true)
		r.receive("damage",0,0,7,"")
		ok(r.nums.back()[5]==7, "separate replacement target %d"%level)
	r.free()

func _init():
	run.call_deferred()

func run():
	_test_feedback()
	_test_extended_parts_no_oob()
	_test_mutation_tags_and_10_to_71()
	_test_spire_boss_cauterize()
	_test_gene_keys_and_registration()
	_test_dynamic_max_hp_and_fallback_text()
	_test_combat_visual_fixes()
	_test_mild_gore_and_menu_resume()
	print("P0_BATCH1_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
