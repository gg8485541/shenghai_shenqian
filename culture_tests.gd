extends SceneTree

const LabStore := preload("res://lab_data.gd")
const OrganGen := preload("res://organ_gen.gd")
const ReefFight := preload("res://reef_fight.gd")
const ReefRun := preload("res://reef_run.gd")

var checks := 0
var failures := 0

func expect(cond: bool, msg: String):
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)

func _init():
	test_1000_seeds()
	test_deduplication()
	test_lifecycle_and_persistence()
	test_combat_visual_isolation()
	print("Culture checks: %d failures: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)

func test_1000_seeds():
	var fallbacks := 0
	var seen_jaws := {}
	for rid in OrganGen.recipe_ids():
		seen_jaws[rid] = {}
	for i in 1000:
		var rid: String = OrganGen.recipe_ids()[i % OrganGen.recipe_ids().size()]
		var ph = null if i % 3 == 0 else {"id": "crab_shell" if i % 2 == 0 else "toxic_veins", "strength": "bold" if i % 4 == 0 else "subtle"}
		var grade := OrganGen.roll_grade(rid, 50000 + i, false)
		var app := OrganGen.generate(rid, 50000 + i, grade, ph, [])
		if bool(app.get("fallback", false)):
			fallbacks += 1
		seen_jaws[rid][str(app.get("jaw", ""))] = true
		if i < 20:
			var again := OrganGen.generate(rid, 50000 + i, grade, ph, [])
			expect(JSON.stringify(app) == JSON.stringify(again), "deterministic seed %d" % i)
	expect(fallbacks < 10, "fallback rate < 1%% (got %d / 1000)" % fallbacks)
	for rid in OrganGen.recipe_ids():
		expect(seen_jaws[rid].size() >= 3, "recipe %s produces >= 3 silhouettes (got %d)" % [rid, seen_jaws[rid].size()])

func test_deduplication():
	# First two same-recipe stable items MUST differ in jaw silhouette even with same seed
	var a := OrganGen.generate("drill_stomach", 4242, "stable", null, [])
	var hist := [{"recipe_id": "drill_stomach", "jaw": a.jaw, "teeth": a.teeth, "membrane": a.membrane, "phenotype": a.phenotype}]
	var b := OrganGen.generate("drill_stomach", 4242, "stable", null, hist)
	expect(str(a.jaw) != str(b.jaw), "second same-recipe item switches jaw silhouette")
	hist.append({"recipe_id": "drill_stomach", "jaw": b.jaw, "teeth": b.teeth, "membrane": b.membrane, "phenotype": b.phenotype})
	var c := OrganGen.generate("drill_stomach", 4242, "stable", null, hist)
	expect(str(c.jaw) != str(a.jaw) or str(c.teeth) != str(a.teeth), "recent-3 dedup avoids identical signature")

func test_lifecycle_and_persistence():
	var tmp := "user://culture_test_save.json"
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))

	var store := LabStore.new(tmp, true)
	store.data.boss_wins = 1
	store.data.nutrition = 10
	store.data.genes = {"0": true, "1": true, "2": true}

	# Locked phenotype or invalid recipe
	expect(store.start_culture("unknown_recipe").is_empty(), "reject unknown recipe")

	# Tutorial culture is free, target 70, stable 100%
	var p1 := store.start_culture("drill_stomach", {"id": "crab_shell", "strength": "bold"}, "burn", 7777)
	expect(not p1.is_empty(), "tutorial culture starts free")
	expect(int(store.data.nutrition) == 10, "tutorial culture costs 0 nutrition")
	expect(str(p1.grade) == "stable", "tutorial culture is stable 100%")
	expect(int(p1.target) == 70, "tutorial target is 70")

	# Duplicate start while occupied rejected
	var dup := store.start_culture("drill_sickle", null, "", 8888)
	expect(dup.is_empty(), "reject second culture while chamber occupied")
	expect(int(store.data.nutrition) == 10, "no nutrition deducted on rejected start")

	# Idempotent progress advancement + umbilical 3-hit shaping without altering jaw/palette
	var orig_jaw := str(p1.appearance.jaw)
	var orig_pal := str(p1.appearance.palette)
	store.advance_culture("ev:1", 20, true)
	var dup_ev := store.advance_culture("ev:1", 20, true)
	expect(bool(dup_ev.get("duplicate", false)), "duplicate event_id ignored on reload")
	expect(int(store.active_culture().progress) == 25, "20 + 5 umbilical progress once")
	store.advance_culture("ev:2", 20, true)
	var res3 := store.advance_culture("ev:3", 20, true)
	expect(bool(res3.get("matured", false)), "matures at 75 >= 70")
	var uid1 := int(res3.get("organ_uid", -1))
	expect(uid1 >= 0, "matured culture creates permanent organ uid")
	var o1 := store.organ(uid1)
	expect(str(o1.appearance.jaw) == orig_jaw and str(o1.appearance.palette) == orig_pal, "umbilical shaping preserves jaw & palette")
	expect(str(o1.appearance.umbilical) == "burn", "3 umbilical hits unlock burn shaping layer")
	expect(store.active_culture().is_empty(), "chamber freed after maturation")

	# Insufficient nutrition rejected for normal culture (costs 20, have 10)
	expect(store.start_culture("drill_sickle").is_empty(), "reject normal culture when nutrition < 20")
	expect(int(store.data.nutrition) == 10, "nutrition unchanged on insufficient funds")

	# Aberrant culture awaiting_choice flow + reload persistence
	store.data.nutrition = 25
	var p2 := store.start_culture("shield_crab", {"id": "toxic_veins", "strength": "subtle"}, "", 9001, "aberrant")
	expect(not p2.is_empty() and int(store.data.nutrition) == 5, "normal culture deducts 20 nutrition")
	store.advance_culture("ev:ab1", 240, false)
	expect(not store.awaiting_culture().is_empty(), "aberrant enters awaiting_choice")

	# Reload from disk and resolve aberrant choice idempotently
	var reloaded := LabStore.new(tmp, true)
	reloaded.load_save()
	expect(not reloaded.awaiting_culture().is_empty(), "awaiting_choice persists across reload")
	var ab_id := str(reloaded.awaiting_culture().project_id)
	var uid2 := reloaded.resolve_aberrant_culture(ab_id, true)
	var uid2_again := reloaded.resolve_aberrant_culture(ab_id, false)
	expect(uid2 >= 0 and uid2 == uid2_again, "aberrant resolution commits once and is idempotent")
	expect(str(reloaded.organ(uid2).grade) == "aberrant", "accepted aberrant grade recorded")

	# Gallery preserves cultured organ & appearance
	reloaded.equip(uid1)
	reloaded.collect_work(0)
	reloaded.unequip(0)
	expect(reloaded.wear_work(0), "gallery restores cultured organ")
	expect(reloaded.slot_uid(int(reloaded.data.active_preset), 0) == uid1, "cultured organ restored to slot 0")

	# Defeat in ReefRun preserves incubating culture progress
	reloaded.data.nutrition = 40
	reloaded.start_culture("drill_sickle", null, "", 1234, "stable")
	reloaded.advance_culture("ev:pre_loss", 30, false)
	var run := ReefRun.new(reloaded)
	run.start_room("A")
	var f := ReefFight.new([0, 2, 4, 6, 7, 8])
	f.effects = reloaded.combat_effects()
	f.enter(run.r)
	f.hp = 0
	run.settle(f)
	expect(int(reloaded.active_culture().progress) == 30, "defeat preserves incubating culture progress")

	# Old save without cultures field loads cleanly
	var old_path := "user://culture_old_save.json"
	var fp := FileAccess.open(old_path, FileAccess.WRITE)
	fp.store_string('{"version":1,"nutrition":15,"organs":[{"uid":1,"part":0,"rarity":"white","innate_trait":"","origin":"boss","species_key":"arm_meat_drill","active_instinct":"","choices":{},"locked":true}]}')
	fp.close()
	var old_store := LabStore.new(old_path, true)
	old_store.load_save()
	expect(old_store.data.organs.size() == 1 and old_store.data.cultures.is_empty(), "old save loads cleanly")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(old_path))

func _run_sim(effects: Dictionary) -> Dictionary:
	var f := ReefFight.new([0, 2, 4, 6, 7, 8])
	f.effects = effects
	var fake_run := {"room": "H", "depth": 1, "hp": 100, "charge": 0, "ward": 0.0, "path": "B", "side": 4, "cool": []}
	f.enter(fake_run)
	for _t in 3000:
		f.tick()
		if f.over():
			break
	return {"hp": f.hp, "foe_hp": f.targets[0].hp, "clock": f.clock, "log": f.history.duplicate(true)}

func test_combat_visual_isolation():
	var app_a := OrganGen.generate("drill_stomach", 1111, "stable", null, [])
	var app_b := OrganGen.generate("drill_stomach", 2222, "miracle", {"id": "crab_shell", "strength": "bold"}, [])
	var app_c := OrganGen.generate("drill_stomach", 3333, "fine", {"id": "toxic_veins", "strength": "bold"}, [])
	var base_fx := {"part": 0, "branch": "", "innate": "twin", "instinct": "", "sub_action": "devour_bone"}
	var fx_a := {0: base_fx.merged({"appearance": app_a})}
	var fx_b := {0: base_fx.merged({"appearance": app_b})}
	var fx_c := {0: base_fx.merged({"appearance": app_c})}
	var r_a := _run_sim(fx_a)
	var r_b := _run_sim(fx_b)
	var r_c := _run_sim(fx_c)
	expect(JSON.stringify(r_a) == JSON.stringify(r_b), "different silhouette/phenotype yields 100%% identical combat log (A vs B)")
	expect(JSON.stringify(r_a) == JSON.stringify(r_c), "different silhouette/phenotype yields 100%% identical combat log (A vs C)")
	var saw_devour := false
	for ev in r_a.log:
		if str(ev).find("活吞吐骨炮") != -1:
			saw_devour = true
			break
	expect(saw_devour, "drill_stomach sub_action devour_bone triggers in combat")
