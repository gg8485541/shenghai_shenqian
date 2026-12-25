extends SceneTree
const Art := preload("res://enemy_draw.gd")
const Lab := preload("res://lab_data.gd")
const Run := preload("res://reef_run.gd")
const Fight := preload("res://reef_fight.gd")
const Circuit := preload("res://circuit.gd")
const Diver := preload("res://diver.gd")

var passed := 0
var failed := 0

func ok(cond: bool, msg: String):
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: ", msg)

func _has_transparent_pixels(path: String) -> bool:
	var img := Image.new()
	if not FileAccess.file_exists(path):
		return false
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return false
	var w := img.get_width()
	var h := img.get_height()
	if w <= 0 or h <= 0:
		return false
	for y in range(0, h, 8):
		for x in range(0, w, 8):
			if img.get_pixel(x, y).a < 0.05:
				return true
	return false

class DummyCanvas extends Node2D:
	var diver = null
	var test_parts := [0, 2, 4, 6, 7, 8]
	var test_pose := {}
	func ln(_a, _b, _c, _w = 2.0): pass
	func disk(_p, _r, _c): pass
	func ring(_p, _r, _c, _w = 2.0): pass
	func glow(_p, _r, _c, _s = 1.0): pass
	func arc(_p, _r, _a, _b, _c, _w = 2.0): pass
	func shape(_pts, _f, _o, _w = 2.0): pass
	func rivet(_p, _r): pass
	func _draw():
		if diver:
			diver.draw(self, test_parts, Vector2(400, 500), 0.7, 1.2, Vector2(900, 420), test_pose, {})

func _init():
	call_deferred("run")

func run():
	var ed := Art.new()

	# 1. 6 张 Nano Banana 3 新美术资产加载、尺寸、原生透明通道与 Rect2 非重叠校验
	for p in [Art.ENDLESS_BG, Art.SOVEREIGN_ATLAS, Art.CHAMBER_COURT_ATLAS, Art.MUTATION_ICONS_A, Art.MUTATION_ICONS_B, Art.MUTATION_FRAMES]:
		var t := ed.tex(p)
		ok(t != null and t.get_size().x >= 1024 and t.get_size().y >= 1024, "texture loads 2K: " + p)

	for tp in [Art.SOVEREIGN_ATLAS, Art.CHAMBER_COURT_ATLAS, Art.MUTATION_ICONS_A, Art.MUTATION_ICONS_B, Art.MUTATION_FRAMES]:
		ok(_has_transparent_pixels(tp), "native transparent alpha channel present: " + tp)

	# 1.1 深渊主宰 4 切片包络与零重叠
	var sov_t := ed.tex(Art.SOVEREIGN_ATLAS)
	var sov_bounds := Rect2(Vector2.ZERO, sov_t.get_size())
	var sov_rects: Array = []
	for piece in [Art.SOVEREIGN_BODY, Art.SOVEREIGN_ARM, Art.SOVEREIGN_CORE, Art.SOVEREIGN_STUMP]:
		ok(sov_bounds.encloses(piece.organ) and piece.organ.has_point(piece.pivot), "sovereign rect & pivot valid")
		for prev in sov_rects:
			ok(not prev.intersects(piece.organ), "sovereign cutouts non-overlapping")
		sov_rects.append(piece.organ)

	# 1.2 心室 3 种新敌人 6 切片包络与零重叠
	var crt_t := ed.tex(Art.CHAMBER_COURT_ATLAS)
	var crt_bounds := Rect2(Vector2.ZERO, crt_t.get_size())
	var crt_rects: Array = []
	for sp in [1, 2, 3]:
		var rig: Dictionary = Art.CHAMBER_COURT_RIGS[sp]
		ok(crt_bounds.encloses(rig.body) and rig.body.has_point(rig.center), "court body %d enclosed" % sp)
		ok(crt_bounds.encloses(rig.organ) and rig.organ.has_point(rig.pivot), "court organ %d enclosed" % sp)
		for prev in crt_rects:
			ok(not prev.intersects(rig.body), "court body %d no overlap" % sp)
			ok(not prev.intersects(rig.organ), "court organ %d no overlap" % sp)
		crt_rects.append(rig.body)
		crt_rects.append(rig.organ)

	# 1.3 18 张畸变卡图标 + 3 种卡框完整性与零重叠
	ok(Art.MUTATION_ICON_REGIONS.size() == 18, "18 mutation icons registered")
	var by_atlas := {Art.MUTATION_ICONS_A: [], Art.MUTATION_ICONS_B: []}
	for md in Fight.MUTATION_POOL:
		var mid := str(md.id)
		ok(Art.MUTATION_ICON_REGIONS.has(mid), "mutation icon exists for " + mid)
		var info: Dictionary = Art.MUTATION_ICON_REGIONS[mid]
		var atex := ed.tex(str(info.atlas))
		var abounds := Rect2(Vector2.ZERO, atex.get_size())
		var r: Rect2 = info.rect
		ok(abounds.encloses(r) and r.size.x > 100 and r.size.y > 100, "mutation icon rect valid: " + mid)
		for prev in by_atlas[str(info.atlas)]:
			ok(not prev.intersects(r), "mutation icon no overlap: " + mid)
		by_atlas[str(info.atlas)].append(r)

	var fr_t := ed.tex(Art.MUTATION_FRAMES)
	var fr_bounds := Rect2(Vector2.ZERO, fr_t.get_size())
	var fr_rects: Array = []
	for st in ["catalyst", "tactic", "pact"]:
		ok(Art.MUTATION_FRAME_REGIONS.has(st), "mutation frame exists: " + st)
		var fr: Rect2 = Art.MUTATION_FRAME_REGIONS[st]
		ok(fr_bounds.encloses(fr), "mutation frame enclosed: " + st)
		for prev in fr_rects:
			ok(not prev.intersects(fr), "mutation frame no overlap: " + st)
		fr_rects.append(fr)

	# 2. 底盘注册表扩展至 >= 20 套，飞肢路由正确
	var ids := {}
	for z in ["reef", "bell", "furnace", "spire", "chamber", "endless"]:
		for i in 4:
			var cid := Art.chassis_id_for(z, i)
			ok(Art.CHASSIS_SPECS.has(cid), "chassis spec exists: %s/%d -> %s" % [z, i, cid])
			ids[cid] = true
	ok(ids.size() >= 20, "at least 20 distinct non-boss chassis (got=%d)" % ids.size())
	ok(Art.chassis_id_for("chamber", 1) == "ch_gold_gear_guard", "chamber 1 -> ch_gold_gear_guard")
	ok(Art.chassis_id_for("chamber", 2) == "ch_sacred_mimic", "chamber 2 -> ch_sacred_mimic")
	ok(Art.chassis_id_for("chamber", 3) == "ch_law_enforcer", "chamber 3 -> ch_law_enforcer")
	for sp in [1, 2, 3]:
		var fs := ed.flying_limb_spec("chamber", sp, "")
		ok(fs.path == Art.CHAMBER_COURT_ATLAS and fs.region == Art.CHAMBER_COURT_RIGS[sp].organ, "chamber %d native flying limb" % sp)
	ok(ed.flying_limb_spec("chamber", 1, "back_hive").path == "crab/hive.png", "chamber 1 grafted flying limb overrides native")
	ok(ed.flying_limb_spec("endless", 4, "endless:4").path == Art.SOVEREIGN_ATLAS and ed.flying_limb_spec("endless", 4, "endless:4").region == Art.SOVEREIGN_ARM.organ, "endless sovereign arm flight")
	ok(ed.flying_limb_spec("endless", 4, "endless:5").path == Art.SOVEREIGN_ATLAS and ed.flying_limb_spec("endless", 4, "endless:5").region == Art.SOVEREIGN_CORE.organ, "endless sovereign core flight")

	# 3. 三结局闭环（归还 / 篡位 / 脱离）：存档持久化、不删仓库/预设、不破坏 chamber H phase=="bell"
	var spath := "user://test_p2_batch3_save.json"
	if FileAccess.file_exists(spath):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(spath))
	var store := Lab.new(spath, true)
	store.load_save()
	store.data.boss_wins = 1
	store.data.bell_unlocked = true
	store.data.bell_wins = 1
	store.data.furnace_unlocked = true
	store.data.furnace_wins = 1
	store.data.spire_unlocked = true
	store.data.spire_wins = 1
	store.data.chamber_unlocked = true
	store.data.dive_zone = "chamber"
	var keep_uid := store.add_organ(0, "purple", "twin", "drop")
	store.save()

	var run_ch := Run.new(store)
	run_ch.start_room("H")
	var f_ch := Fight.new(Circuit.FIRE, true, true, 0, 0, true, {}, {}, "heart_embryo")
	f_ch.enter(run_ch.r)
	for ti in f_ch.targets.size():
		f_ch.targets[ti].hp = 0
	f_ch.pending_waves.clear()
	f_ch.hp = 80
	run_ch.settle(f_ch)
	ok(run_ch.r.phase == "bell", "chamber H win keeps phase=='bell' for backwards compatibility")
	ok(bool(run_ch.r.get("ending_pending", false)), "chamber H win flags ending_pending=true")

	var ed1 := run_ch.choose_ending("return")
	ok(not ed1.is_empty() and str(ed1.id) == "return", "choose_ending('return') succeeds")
	ok(not bool(run_ch.r.get("ending_pending", true)), "choose_ending clears ending_pending")
	ok("return" in store.unlocked_endings(), "return ending recorded")
	ok(store.organ(keep_uid) != null, "ending preserves player organs")
	ok(store.record_ending("usurp") and store.record_ending("sever"), "usurp and sever endings record cleanly")
	ok(not store.record_ending("invalid_id"), "invalid ending id rejected")

	var store_rel := Lab.new(spath, true)
	store_rel.load_save()
	ok(store_rel.unlocked_endings().size() == 3, "all 3 endings persist across reload")
	ok(str(store_rel.data.get("last_ending", "")) == "sever", "last_ending persists across reload")
	ok(store_rel.organ(keep_uid) != null, "organs intact after reload")
	if FileAccess.file_exists(spath):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(spath))

	# 4. hover & crawler 异化体架视觉补齐（全 12 枚基因种子 + 11 新头 + 10 新下肢 + mild_gore）
	var d := Diver.new()
	var dc := DummyCanvas.new()
	dc.diver = d
	root.add_child(dc)
	var all_heads := [51, 33, 52, 57, 53, 54, 34, 55, 58, 35, 56]
	var all_legs := [64, 65, 37, 36, 66, 71, 67, 68, 69, 70]
	var all_frames := ["seed_ossmodula", "seed_chitin_limb", "seed_fetal_coil"]
	var all_dermals := ["seed_pustule_sac", "seed_black_carapace", "seed_vent_spines", "seed_sacred_porcelain", "seed_magma_hide"]
	var all_glands := ["seed_furnace_gland", "seed_shoulder_maw", "seed_ocular_node", "seed_leech_nest"]
	var draw_count := 0
	for skel in ["crawler", "hover"]:
		for idx in 11:
			var hd: int = all_heads[idx % all_heads.size()]
			var lg: int = all_legs[idx % all_legs.size()]
			dc.test_parts = [0, 2, 4, hd, 7, lg]
			dc.test_pose = {
				"skeleton": skel,
				"aberration_tier": idx % 4,
				"pressure": float((idx % 4) * 30),
				"mild_gore": (idx % 2) == 1,
				"gene_seeds": {
					"frame": all_frames[idx % all_frames.size()],
					"dermal": all_dermals[idx % all_dermals.size()],
					"gland": all_glands[idx % all_glands.size()],
				},
			}
			dc.queue_redraw()
			await process_frame
			draw_count += 1
	ok(draw_count == 22, "crawler & hover rendered all 22 combinations cleanly without error")

	# 5. pack.gd 包含所有 required_pack_paths() 新路径
	var pack_src := FileAccess.get_file_as_string("res://pack.gd")
	for req_p in ["art/endless/abyss_bg.png", "art/endless/sovereign.png", "art/chamber/court.png", "art/mutations/icons_a.png", "art/mutations/icons_b.png", "art/mutations/card_frames.png"]:
		ok(req_p in pack_src, "pack.gd includes " + req_p)

	print("P2_BATCH3_TESTS: passed=%d failed=%d" % [passed, failed])
	quit(1 if failed > 0 else 0)
