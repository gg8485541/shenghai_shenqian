extends SceneTree
const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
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

func _endgame_loadout(parts: Array) -> Dictionary:
	var boost := {}
	for sl in 6:
		boost[sl] = {
			"part": parts[sl], "tier": 8,
			"branch": "pierce_burn_3" if parts[sl] == 0 else "",
			"branch5": "burn_tag_haste" if parts[sl] == 0 else "",
			"innate": "payback" if sl == 0 else "",
			"instinct": "",
			"faction_variant": "bone_court" if sl == 0 else "rot_garden",
			"relic_power": "relic_ichor_leech" if sl == 0 else "",
			"relic_tier": 2 if sl == 0 else 0,
			"sub_action": "",
		}
	return boost

func _make_variant_boss(variant_id: String, zone: String = "endless", depth: int = 2, load: Dictionary = {}) -> Fight:
	var f := Fight.new(Circuit.FIRE, true, true, 0, 0, true, load, {}, "heart_embryo")
	f.enter({"zone": zone, "room": "H", "depth": depth, "hp": 100, "ward": 0, "charge": 40, "cool": [], "path": "", "side": 4, "seed": 42, "boss_variant": variant_id})
	return f

func _sim_win(f: Fight, max_cs: int = 30000) -> bool:
	var s := 0
	while not f.over() and s < max_cs:
		f.tick()
		s += 1
	return f.hp > 0 and f.over()

class DrawProbe extends Node2D:
	var ed: EnemyDraw
	var ok_count := 0
	func _draw():
		for vid in EnemyDraw.VARIANT_BOSS_SPECS:
			ed.draw_variant_boss(self, vid, Vector2(600, 620), 0.96, 1.2, {"hit": 0.1, "wind": 0.4, "side": 4, "arm_broken": false, "core_broken": false})
			ed.draw_variant_boss(self, vid, Vector2(600, 620), 0.96, 1.2, {"hit": 0.0, "wind": 0.0, "side": 5, "arm_broken": true, "core_broken": true})
			var f4 := ed.draw_flying_limb(self, {"zone": "endless", "species": 4, "limb_part": "variant:%s:4" % vid, "p": Vector2(400, 300), "rot": 0.2, "life": 0.8})
			var f5 := ed.draw_flying_limb(self, {"zone": "endless", "species": 4, "limb_part": "variant:%s:5" % vid, "p": Vector2(420, 300), "rot": -0.2, "life": 0.8})
			if f4 and f5:
				ok_count += 1

func _init():
	var ed := EnemyDraw.new()
	var variants := ["abyssal_whale", "iron_lung", "thousand_eye", "janus_split", "rogue_sculptor", "black_lotus"]

	# 1. Verify all 5 transparent PNG atlases & 20 Rect2 regions
	for vid in variants:
		ok(EnemyDraw.VARIANT_BOSS_SPECS.has(vid), "VARIANT_BOSS_SPECS has %s" % vid)
		var sp: Dictionary = EnemyDraw.VARIANT_BOSS_SPECS[vid]
		var t := ed.tex(str(sp.atlas))
		ok(t != null, "Texture loads: %s" % str(sp.atlas))
		if t == null: continue
		var sz := t.get_size()
		var img := t.get_image()
		ok(img.get_pixel(0, 0).a < 0.05 and img.get_pixel(int(sz.x) - 1, int(sz.y) - 1).a < 0.05, "%s corners are transparent" % vid)
		var bounds := Rect2(Vector2.ZERO, sz)
		for pk in ["body", "part4", "part5", "stump"]:
			var r: Rect2 = sp[pk]
			ok(bounds.encloses(r) and r.size.x > 80.0 and r.size.y > 80.0, "%s.%s inside bounds: %s" % [vid, pk, str(r)])
		var f4 := ed.flying_limb_spec("endless", 4, "variant:%s:4" % vid)
		var f5 := ed.flying_limb_spec("endless", 4, "variant:%s:5" % vid)
		ok(f4.region == sp.part4 and f5.region == sp.part5, "%s flying limb specs match part4/part5" % vid)

	# 2. Verify ALL 11 BOSSES (6 native + 5 variant) have 33 completely unique skill IDs
	var all_skills := {}
	for z in ["reef", "bell", "furnace", "spire", "chamber", "endless"]:
		var f4 := _make_variant_boss("", z, 1)
		f4.targets[0].sk_cd = 1; f4.targets[0].sk2_cd = 9999; f4.targets[0].atk_cd = 9999; f4.boss_shock_cd = 9999
		f4.enemy_step()
		all_skills[str(f4.targets[0].windup_kind)] = z + ":p4"
		var f5 := _make_variant_boss("", z, 1)
		f5.torn.append(4); f5.targets[0].sk_cd = 9999; f5.targets[0].sk2_cd = 1; f5.targets[0].atk_cd = 9999; f5.boss_shock_cd = 9999
		f5.enemy_step()
		all_skills[str(f5.targets[0].windup_kind)] = z + ":p5"
		all_skills[str(f4.boss_shock_spec().id)] = z + ":shock"
	for vid in variants:
		var f4 := _make_variant_boss(vid, "endless", 2)
		f4.targets[0].sk_cd = 1; f4.targets[0].sk2_cd = 9999; f4.targets[0].atk_cd = 9999; f4.boss_shock_cd = 9999
		f4.enemy_step()
		all_skills[str(f4.targets[0].windup_kind)] = vid + ":p4"
		var f5 := _make_variant_boss(vid, "endless", 2)
		f5.torn.append(4); f5.targets[0].sk_cd = 9999; f5.targets[0].sk2_cd = 1; f5.targets[0].atk_cd = 9999; f5.boss_shock_cd = 9999
		f5.enemy_step()
		all_skills[str(f5.targets[0].windup_kind)] = vid + ":p5"
		all_skills[str(f4.boss_shock_spec().id)] = vid + ":shock"
	ok(all_skills.size() == 36, "All 12 bosses x 3 skills = 36 unique skill IDs (got %d)" % all_skills.size())

	# 3. Verify each of the 5 new bosses' signature mechanics
	# 3a. Abyssal Whale: tide pressure builds & discharges on whale_surge
	var fw := _make_variant_boss("abyssal_whale", "reef", 3)
	ok(fw.species_name(4) == "苍溟胎鲸" and fw.whale_tide_pressure == 25, "Abyssal Whale spawns with depth-3 starting tide pressure")
	fw._start_windup(0, 1, "whale_maw_whip", "发光骨颚触鞭蓄力")
	fw.enemy_step()
	ok(fw.whale_tide_pressure == 60, "Whale maw whip builds tide pressure to 60 (got %d)" % fw.whale_tide_pressure)
	fw.boss_shock_wind = 1
	fw._step_boss_mechanics()
	ok(fw.whale_tide_pressure == 0 and int(fw.player_statuses.get("blight", 0)) >= 2, "Whale surge consumes tide pressure & applies blight")

	# 3b. Iron-Lung Butcher: heat -> overheat vulnerability window (+25% dmg, +35% poise)
	var fi_norm := _make_variant_boss("iron_lung", "furnace", 2)
	var hp_norm_pre := int(fi_norm.targets[0].hp)
	fi_norm.hit(0, 100, 0, null, 20)
	var dealt_norm := hp_norm_pre - int(fi_norm.targets[0].hp)
	var fi := _make_variant_boss("iron_lung", "furnace", 3)
	ok(fi.butcher_heat == 30, "Iron-Lung starts with 30 heat at depth 3")
	fi._add_butcher_heat(75)
	ok(fi.clock < fi.butcher_overheat_end and fi.butcher_heat == 0, "Iron-Lung enters overheat window at 100 heat")
	var hp_pre := int(fi.targets[0].hp)
	fi.hit(0, 100, 0, null, 20)
	var dealt_oh := hp_pre - int(fi.targets[0].hp)
	ok(dealt_oh > dealt_norm, "Iron-Lung takes bonus damage while overheated (normal=%d overheat=%d)" % [dealt_norm, dealt_oh])

	# 3c. Thousand-Eye Aberration: mirror reflection & core-break exposure
	var ft := _make_variant_boss("thousand_eye", "spire", 3)
	ok(ft.eye_mirror_charges == 1, "Thousand-Eye starts with 1 mirror charge at depth 3")
	var p_hp_pre: int = int(ft.hp)
	ft.hit(0, 30, 0)
	ok(ft.eye_mirror_charges == 0 and ft.hp < p_hp_pre and int(ft.player_statuses.get("fragile", 0)) >= 1, "Thousand-Eye mirror reflects damage and applies fragile")
	ft.select_boss_side(5)
	ft.targets[0].shell = 1
	ft.hit(0, 10, 0, null, 20)
	ok(ft.eye_core_exposed and ft.eye_mirror_charges == 0, "Breaking part 5 shatters mirror and exposes eye core")

	# 3d. Janus Split-Spine: Phase 2 splits (65% HP in depth 4) & part 5 break severs split
	var fj := _make_variant_boss("janus_split", "bell", 4)
	fj.targets[0].hp = roundi(fj.targets[0].maximum * 0.62)
	fj._step_boss_mechanics()
	ok(fj.boss_phase == 2 and fj.janus_split_active, "Janus activates reverse split at <=65% HP in Forbidden depth")
	fj.select_boss_side(5)
	fj.targets[0].shell = 1
	fj.hit(0, 10, 0, null, 20)
	ok(not fj.janus_split_active, "Breaking Janus part 5 immediately severs split-spine follow-up")

	# 3e. Rogue Sculptor: builds rogue_pressure & discharges on rogue_overpressure
	var fr := _make_variant_boss("rogue_sculptor", "chamber", 3)
	ok(fr.rogue_pressure == 25, "Rogue Sculptor starts with 25 pressure at depth 3")
	fr._start_windup(0, 1, "rogue_fused_arm", "禁忌融合巨臂蓄力")
	fr.enemy_step()
	ok(fr.rogue_pressure == 60 and int(fr.player_statuses.get("burn", 0)) >= 2 and int(fr.player_statuses.get("bleed", 0)) >= 2, "Rogue fused arm applies burn+bleed & builds pressure")
	fr.cd[0] = 50
	fr.boss_shock_wind = 1
	fr._step_boss_mechanics()
	ok(fr.rogue_pressure == 0 and fr.cd[0] >= 100, "Rogue overpressure consumes pressure & delays player main arm")

	# 3f. Black-Lotus Asura: karma stacks -> hell wheel consumes & delays CD -> breaking part 5 backfires 180 dmg
	var fl := _make_variant_boss("black_lotus", "chamber", 3)
	ok(fl.species_name(4) == "黑莲镇狱明王" and fl.lotus_karma_stacks == 1, "Black-Lotus starts with 1 karma stack at depth 3")
	fl._start_windup(0, 1, "lotus_demon_blade", "诛仙骨剑臂蓄力")
	fl.enemy_step()
	ok(fl.lotus_karma_stacks == 2 and int(fl.player_statuses.get("burn", 0)) >= 2, "Lotus demon blade burns & stacks karma")
	fl.cd[0] = 80
	fl.boss_shock_wind = 1
	fl._step_boss_mechanics()
	ok(fl.lotus_karma_stacks == 0 and fl.cd[0] >= 145, "Lotus hell wheel consumes karma stacks & delays fastest cooling slot")
	fl._start_windup(0, 1, "lotus_karmic_censer", "黑莲煞骨丹炉燃火")
	fl.enemy_step()
	ok(fl.lotus_karma_stacks >= 1 and fl.clock < fl.lotus_heal_siphon_end, "Lotus censer opens heal-siphon window & stacks karma")
	var lhp_pre := int(fl.targets[0].hp)
	fl.select_boss_side(5)
	fl.targets[0].shell = 1
	fl.hit(0, 10, 0, null, 20)
	ok(fl.lotus_karma_stacks == 0 and fl.lotus_heal_siphon_end == 0 and lhp_pre - int(fl.targets[0].hp) >= 180, "Breaking Lotus part 5 clears karma & deals >=180 backfire dmg")

	# 4. Verify reef_run.gd rules: difficulty tiers, hunt protection, blind-box room_name, anti-SL freeze, endless progressive shuffle
	var spath := "user://test_boss_variants_save.json"
	if FileAccess.file_exists(spath): DirAccess.remove_absolute(ProjectSettings.globalize_path(spath))
	var lab := Lab.new(spath, true)
	lab.load_save()
	lab.data.boss_wins = 4; lab.data.bell_unlocked = true; lab.data.furnace_unlocked = true
	lab.data.spire_unlocked = true; lab.data.chamber_unlocked = true; lab.data.endless_unlocked = true

	# 4a. Normal (depth 1) always native & not blind
	lab.data.dive_zone = "reef"; lab.data.dive_pressure = 1; lab.data.reef = {}
	var rn := Run.new(lab)
	rn.ensure_segment_frozen()
	ok(str(rn.r.get("boss_variant", "")) == "" and not bool(rn.r.get("boss_blind", false)), "Depth 1 Normal fixes native boss and non-blind")

	# 4b. High pressure (depth 2) defaults to revealed (明牌) and supports optional blind-box (暗牌) with anti-SL freeze
	lab.data.dive_pressure = 2; lab.data.reef = {}; lab.data.hunt = -1
	var rh_open := Run.new(lab)
	rh_open.ensure_segment_frozen()
	ok(not bool(rh_open.r.get("boss_blind", true)) and not rh_open.boss_is_hidden() and rh_open.room_name("H") == rh_open.boss_real_name(), "Depth 2 high pressure defaults to revealed (明牌) H node")
	ok(lab.set_boss_blind_mode("reef", true), "Enable blind-box mode for main chapters")
	lab.data.reef = {}
	var rh := Run.new(lab)
	rh.ensure_segment_frozen()
	ok(bool(rh.r.get("boss_blind", false)) and rh.boss_is_hidden() and rh.room_name("H") == "未知首领（暗牌）", "Depth 2 high pressure hides H node when blind-box enabled")
	var frozen_v := str(rh.r.get("boss_variant", ""))
	rh.ensure_segment_frozen()
	ok(str(rh.r.get("boss_variant", "")) == frozen_v, "Frozen boss_variant does not change on re-check (anti-SL)")
	lab.set_boss_blind_mode("reef", false)

	# 4c. Targeted hunt for native boss organ (part 0 = Warden drill) forces native boss & non-blind
	lab.data.hunt = int(Fight.part_table_for("reef")[4])
	lab.data.reef = {}
	var r_hunt := Run.new(lab)
	r_hunt.ensure_segment_frozen()
	ok(str(r_hunt.r.get("boss_variant", "")) == "" and not bool(r_hunt.r.get("boss_blind", false)), "Hunting native boss organ locks native boss and disables blind-box")
	lab.data.hunt = -1

	# 4d. Forbidden (depth 4) has higher variant weight than depth 2 across 200 seeds
	var cnt_d2 := 0
	var cnt_d4 := 0
	for sd in range(1, 201):
		lab.data.last_boss_variant = ""
		lab.data.dive_zone = "furnace"; lab.data.reef = {}
		var r2 := Run.new(lab); r2.r.depth = 2; r2.r.seed = sd; r2.freeze_segment(true)
		if str(r2.r.boss_variant) == "iron_lung": cnt_d2 += 1
		lab.data.reef = {}
		var r4 := Run.new(lab); r4.r.depth = 4; r4.r.seed = sd; r4.freeze_segment(true)
		if str(r4.r.boss_variant) == "iron_lung": cnt_d4 += 1
	ok(cnt_d4 > cnt_d2 and cnt_d2 >= 70 and cnt_d4 >= 120, "Forbidden depth 4 rolls variant boss more frequently than depth 2 (d2=%d/200 d4=%d/200)" % [cnt_d2, cnt_d4])

	# 4e. Endless progressive pool: depth 1-2 only early 3, depth 5 fixed Sovereign, no consecutive repeat
	lab.data.dive_zone = "endless"; lab.data.endless_boss_bag = []; lab.data.last_boss_variant = ""
	var prev_e := ""
	for dep in [1, 2, 3, 4, 5]:
		lab.data.reef = {}
		var re := Run.new(lab); re.r.depth = dep; re.r.seed = 100 + dep; re.freeze_segment(true)
		var ev := str(re.r.boss_variant)
		if dep <= 2:
			ok(ev in Run.ENDLESS_EARLY_BOSSES, "Endless depth %d picks from early 3 pool (got %s)" % [dep, ev])
		elif dep == 5:
			ok(ev == "", "Endless depth 5 fixes native Endless Sovereign (got %s)" % ev)
		else:
			ok(ev in Run.ENDLESS_FULL_BOSSES, "Endless depth %d picks from full 5 pool (got %s)" % [dep, ev])
		if dep <= 4:
			ok(ev != prev_e, "Endless depth %d does not repeat previous boss (%s)" % [dep, ev])
			prev_e = ev
			lab.data.last_boss_variant = ev
			var b: Array = (lab.data.endless_boss_bag as Array).duplicate()
			b.append(ev)
			lab.data.endless_boss_bag = b

	# 5. Balance clearability simulation for all 5 new bosses with endgame FIRE build
	var load := _endgame_loadout(Circuit.FIRE)
	for vid in variants:
		var fs := _make_variant_boss(vid, "endless", 1, load)
		ok(_sim_win(fs), "Endgame FIRE build can clear new boss %s (hp=%d clock=%d)" % [vid, fs.hp, fs.clock])

	# 6. Headless draw verification
	var probe := DrawProbe.new()
	probe.ed = ed
	root.add_child(probe)
	probe.queue_redraw()
	await process_frame
	await process_frame
	ok(probe.ok_count == 6, "All 6 variant bosses & their flying limbs draw cleanly headless (got %d/6)" % probe.ok_count)
	probe.queue_free()
	await process_frame

	if FileAccess.file_exists(spath): DirAccess.remove_absolute(ProjectSettings.globalize_path(spath))
	print("BOSS_VARIANTS_TESTS: checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
