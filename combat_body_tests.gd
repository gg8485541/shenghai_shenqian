extends SceneTree
const Body = preload("res://body_rig.gd")
const Lab = preload("res://lab_data.gd")
const OUT = "res://build/body-combat/"

var checks := 0
var failures := 0

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		if failures <= 20:
			printerr("FAIL ", label)

func _initialize():
	call_deferred("_run")

func _render_frame(scene, gpu: bool, tag: String = ""):
	scene.queue_redraw()
	if gpu:
		await RenderingServer.frame_post_draw
		var rig = scene.get("combat_rig")
		if rig != null:
			for _w in 4:
				if rig.is_joints_ready():
					break
				await RenderingServer.frame_post_draw
			check(rig.is_joints_ready(), "rig_ready " + tag)
			var pred: Array[Vector2] = rig.compute_world_joints(rig._sync_world_feet)
			var max_err := 0.0
			if pred.size() >= 6:
				for s in 6:
					max_err = maxf(max_err, pred[s].distance_to(scene.diver.joints[s]))
			else:
				max_err = 999.0
			check(max_err < 0.1, "joint_parity %s err=%.4f" % [tag, max_err])
		if tag != "":
			check(root.get_texture().get_image().save_jpg(OUT + tag + ".jpg", 0.94) == OK, "save " + tag)
	else:
		await process_frame
		await process_frame
	check(scene.diver.joints.size() == 6 and scene.diver.joints.all(func(p): return p.is_finite() and p != Vector2.ZERO), "valid_joints " + tag)

func _check_leg_lengths(rig, label: String):
	check(rig.leg_bind.size() == 2, "two_human_legs " + label)
	for near in rig.leg_bind:
		var chain: PackedVector2Array = rig.leg_bind[near]
		check(chain.size() == 4, "leg_chain_size " + label)
		var thigh_err := absf(chain[0].distance_to(chain[1]) - Body.LEG_LEN)
		var calf_err := absf(chain[1].distance_to(chain[2]) - Body.LEG_LEN)
		check(thigh_err < 0.01 and calf_err < 0.01, "leg_len %s err=%.4f/%.4f" % [label, thigh_err, calf_err])

func _run():
	var gpu := DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(1600, 900)

	# 1. engine_room.tscn: actual game scale, loadouts, attacks, movement, hurt, install
	set_meta("practice", true)
	var room = load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	room.set_process(false)
	room.sound.muted = true
	room.shake_on = false
	room.lab_applied = true
	room.lab_skeleton = "humanoid"
	room.lab_seeds = {}
	room.lab_aberration_tier = 0
	room.loadout = {}

	# 1a. Starter hunter [-1,-1,-1,-1,-1,-1]
	room.parts = [-1, -1, -1, -1, -1, -1]
	room._last_body_parts = room.parts.duplicate()
	room.reset()
	await _render_frame(room, gpu, "starter_idle")
	check(room.body_rig != null and room.body_rig.is_ready(), "body_rig loaded and ready")
	_check_leg_lengths(room.body_rig, "starter_idle")
	check(not room.body_install.running, "initial load starts settled")

	# 1b. Starter knife attack (prep -> strike -> rec)
	room.events["slot0"] = room.time - 0.144
	room.events["type0"] = 0
	room.events["use_claw"] = room.time - 0.144
	await _render_frame(room, gpu, "atk_knife")
	check(absf(room.body_rig.last.shoulder.distance_to(room.body_rig.last.elbow) - 51.0) < 0.01, "knife upper arm length")
	check(absf(room.body_rig.last.elbow.distance_to(room.body_rig.last.wrist) - 64.0) < 0.01, "knife forearm length")
	room.events.erase("slot0")
	room.events.erase("type0")
	room.events.erase("use_claw")

	# 1c. Starter hurt state
	var idle_hip_x: float = room.body_rig.torso_bind[0].x
	room.events["wound"] = room.time - 0.04
	room.num(room.HERO - Vector2(0, 205), "−24", room.R)
	await _render_frame(room, gpu, "hurt_starter")
	var hurt_hip_x: float = room.body_rig.torso_bind[0].x
	check(hurt_hip_x < idle_hip_x - 8.0, "starter hurt hip recoils back (%.2f -> %.2f)" % [idle_hip_x, hurt_hip_x])
	_check_leg_lengths(room.body_rig, "hurt_starter")
	for near in room.body_rig.leg_bind:
		var sole: Vector2 = room.body_rig.leg_bind[near][3]
		check(absf(sole.y) <= 4.0, "hurt sole stays planted y=%.2f" % sole.y)
	room.events.erase("wound")
	room.nums.clear()

	# 1d. Horizontal walking & ground-locked foot slip measurement (right & left)
	room.hero_move_x = -80.0
	room._hero_prev_anchor_x = room.HERO.x + room.hero_move_x
	room._hero_has_prev_x = true
	room.hero_walk = 1.0
	room.hero_walk_phase = 0.0
	var dt := 1.0 / 60.0
	var max_slip_px := 0.0
	var max_walk_leg_err := 0.0
	var prev_world_sole := {false: Vector2.ZERO, true: Vector2.ZERO}
	var has_prev_sole := {false: false, true: false}
	for step in 48:
		var dir := 1.0 if step < 30 else -1.0
		room.hero_move_x = clampf(room.hero_move_x + dir * 155.0 * dt, -110.0, 160.0)
		room._process(dt)
		if step in [4, 14, 24, 38]:
			await _render_frame(room, gpu, "walk_%d" % step)
		else:
			await _render_frame(room, false, "")
		check(room.hero_walk > 0.5, "walking blend active step %d" % step)
		for near in [false, true]:
			var chain: PackedVector2Array = room.body_rig.leg_bind[near]
			max_walk_leg_err = maxf(max_walk_leg_err, absf(chain[0].distance_to(chain[1]) - Body.LEG_LEN))
			var ph := fposmod(room.hero_walk_phase / TAU + (0.5 if near else 0.0), 1.0)
			var world_sole: Vector2 = room.hero_feet + chain[3] * 0.61
			if has_prev_sole[near] and ph > 0.06 and ph < 0.50 and step != 30 and step != 31:
				max_slip_px = maxf(max_slip_px, absf(world_sole.x - prev_world_sole[near].x))
			prev_world_sole[near] = world_sole
			has_prev_sole[near] = true
	check(max_walk_leg_err < 0.01, "walk leg length err=%.5f" % max_walk_leg_err)
	check(max_slip_px < 0.5, "walk planted foot slip=%.4f px" % max_slip_px)
	room.hero_move_x = 0.0
	room.hero_walk = 0.0
	room.hero_walk_phase = 0.0

	# 1e. Partial graft (初次寄生) + slot-swap install animation
	room.parts = [-1, 22, 5, -1, -1, -1]
	room.reset()
	check(room.body_install.running, "swapping to partial graft triggers install animation")
	check(room.body_install.progress[2] <= 0.0 and room.body_install.progress[1] <= 0.0 and room.body_install.progress[0] == 1.0, "only changed equipped slots animate")
	room.body_install.advance(0.45)
	await _render_frame(room, gpu, "install_mid")
	var mid_joints: Array = room.diver.joints.duplicate()
	room.body_install.advance(2.0)
	check(not room.body_install.running, "install settles cleanly")
	await _render_frame(room, gpu, "install_done")
	for s in 6:
		check(mid_joints[s].distance_to(room.diver.joints[s]) < 0.1, "install preserves solved joint %d" % s)

	# 1f. Full Fire/Mech loadout [0,2,4,33,7,8]: drill thrust + saw shield block + hurt
	room.parts = [0, 2, 4, 33, 7, 8]
	room.reset()
	room.body_install.advance(2.5)
	await _render_frame(room, gpu, "geared_steam_idle")
	check(room.body_rig.leg_bind.is_empty(), "mech legs hide human leg_bind")

	# Drill thrust peak
	room.events["slot0"] = room.time - 0.14
	room.events["type0"] = 0
	room.events["use0"] = room.time - 0.10
	await _render_frame(room, gpu, "atk_drill")
	check(room.body_rig.last.has("elbow") and room.body_rig.last.has("wrist"), "slot0 organ updates body_rig.last")
	room.events.erase("slot0")
	room.events.erase("type0")
	room.events.erase("use0")

	# Saw shield block
	room.d.barrier = 1
	room.d.shield_end = room.d.clock + 200
	room.events["guard"] = room.time - 0.08
	await _render_frame(room, gpu, "block_shield")
	room.d.barrier = null
	room.events.erase("guard")

	# Geared hurt
	room.events["wound"] = room.time - 0.04
	room.num(room.HERO - Vector2(0, 205), "−38", room.R)
	await _render_frame(room, gpu, "hurt_geared")
	room.events.erase("wound")
	room.nums.clear()

	# 1g. Full Abyss/Blood loadout [1,19,29,52,24,9] + sickle rush
	room.parts = [1, 19, 29, 52, 24, 9]
	room.reset()
	room.body_install.advance(2.5)
	room.events["slot0"] = room.time - 0.14
	room.events["type0"] = 0
	room.events["use1"] = room.time - 0.18
	await _render_frame(room, gpu, "atk_sickle_rush")
	room.events.erase("slot0")
	room.events.erase("type0")
	room.events.erase("use1")

	# 1h. Edge cases: stitch arm 38 (skip_forearm), crawler/hover/seed_fetal_coil fallback
	room.parts = [38, 22, 4, 6, 7, -1]
	room.reset()
	room.body_install.advance(2.5)
	await _render_frame(room, false, "edge_stitch")
	for skel in ["crawler", "hover"]:
		room.lab_skeleton = skel
		await _render_frame(room, false, "fallback_" + skel)
	room.lab_skeleton = "humanoid"
	room.lab_seeds = {"frame": "seed_fetal_coil"}
	room.reset()
	await _render_frame(room, false, "fallback_fetal")
	room.lab_seeds = {}

	room.queue_free()
	await process_frame

	# 2. reef.tscn: formal campaign battle scene (regular wave + wave-2 walk-in + chamber boss detached arm)
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.shake_on = false
	reef.trip.zone = "reef"
	reef.trip.room = "F"
	reef.trip.phase = "fight"
	reef.trip.seed = 42
	reef.fight()
	reef.parts = [-1, 22, 5, -1, -1, -1]
	reef._last_body_parts = reef.parts.duplicate()
	reef.d.ids = reef.parts.duplicate()
	await _render_frame(reef, gpu, "reef_wave1")

	# Advance to wave 2 and verify wave-entry walk-in
	check(reef.formation_wave == 1, "reef wave 1 formation initialized")
	if reef.d._advance_wave():
		reef._row_slot(0)
		check(reef.hero_entry_x < -50.0, "wave 2 starts entry walk-in")
		for _i in 12:
			reef._process(1.0 / 60.0)
		await _render_frame(reef, gpu, "reef_wave2_walk")
		check(reef.hero_walk > 0.4, "reef wave 2 hero is actively walking")

	# Chamber boss with detached main arm (reverse graft)
	reef.trip.zone = "chamber"
	reef.trip.room = "H"
	reef.fight()
	reef.parts = [0, 2, 4, 6, 7, 8]
	reef._last_body_parts = reef.parts.duplicate()
	reef.d.ids = reef.parts.duplicate()
	reef.d._start_reverse_graft()
	check(reef.main_arm_detached(), "chamber boss detaches main arm")
	await _render_frame(reef, gpu, "reef_chamber_detached")

	reef.queue_free()
	await process_frame

	print("combat_body_tests checks=%d failures=%d max_slip=%.4fpx max_leg_err=%.5f" % [checks, failures, max_slip_px, max_walk_leg_err])
	quit(1 if failures > 0 else 0)
