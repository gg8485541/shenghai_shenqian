extends SceneTree
# godot_console --audio-driver Dummy --script tools/diver_v3/verify_integration.gd -- --batch=1|2|3|all
const Diver := preload("res://diver.gd")
const AberrationRig := preload("res://aberration_rig.gd")
const AberrationDraw := preload("res://aberration_draw.gd")
const ArmWeapons := preload("res://arm_weapons.gd")
const OUT_BASE := "res://build/diver-review/integration/"
var errors := 0

class PanelBoard extends "res://ink.gd":
	var diver = Diver.new()
	var title := ""
	var cols := 4
	var rows := 2
	var items: Array = []
	var font := SystemFont.new()
	var bg_col := Color("141d24")
	var events := {}

	func _draw_weapon_demo(fake_sim: Dictionary, fake_host: Dictionary, jts: Array):
		events = fake_host.events
		ArmWeapons.draw_combat(self, fake_sim, jts, {})

	func _ready():
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC"])

	func _draw():
		draw_rect(Rect2(0, 0, 1600, 900), bg_col, true)
		draw_string(font, Vector2(20, 28), title, HORIZONTAL_ALIGNMENT_LEFT, 1560, 20, Color("f0c981"))
		var pad := 10.0
		var top := 40.0
		var cell_w := (1600.0 - pad * (cols + 1)) / cols
		var cell_h := (900.0 - top - pad * (rows + 1)) / rows
		for i in items.size():
			var c := i % cols
			var r := i / cols
			var x := pad + c * (cell_w + pad)
			var y := top + pad + r * (cell_h + pad)
			var rect := Rect2(x, y, cell_w, cell_h)
			var item: Dictionary = items[i]
			var cell_bg: Color = item.get("bg", Color("1c2730"))
			draw_rect(rect, cell_bg, true)
			draw_rect(rect, Color("5a6e75"), false, 1.5)
			var feet := Vector2(x + cell_w * float(item.get("fx", 0.48)), y + cell_h * float(item.get("fy", 0.86)))
			var zoom := float(item.get("zoom", minf(cell_w / 430.0, cell_h / 560.0)))
			var parts: Array = item.get("parts", [0, 2, 4, 6, 7, 8])
			var t_sec := float(item.get("t", 1.0))
			var target: Vector2 = feet + item.get("look", Vector2(260, -240))
			var pose: Dictionary = item.get("pose", {"depth_25d": true, "combat": true})
			var effects: Dictionary = item.get("effects", {})
			diver.v3_disabled_groups = item.get("disable_v3", {})
			diver.draw(self, parts, feet, zoom, t_sec, target, pose, effects)
			diver.v3_disabled_groups = {}
			if item.has("weapon_demo"):
				var wd: Dictionary = item["weapon_demo"]
				var fake_sim := {"clock": int(wd.clock), "effects": {0: {"weapon": str(wd.id), "weapon_level": 0}}, "locked_slots": {}, "flights": []}
				var fake_host := {"events": {"weapon_start0": int(wd.clock) - int(wd.elapsed)}}
				_draw_weapon_demo(fake_sim, fake_host, diver.joints)
			if bool(item.get("show_joints", false)):
				var cols_j := [Color("ff6b6b"), Color("6bf0ff"), Color("ffb84d"), Color("8aff80"), Color("d28aff"), Color("ffffff")]
				for s in 6:
					var jp: Vector2 = diver.joints[s]
					draw_circle(jp, 4.5, cols_j[s])
			draw_string(font, Vector2(x + 8, y + 22), str(item.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, cell_w - 16, 15, Color("f6e4bc"))

func _init():
	call_deferred("run")

func check(ok: bool, msg: String):
	if not ok:
		printerr("FAIL: ", msg)
		errors += 1

func save_board(board: PanelBoard, rel_path: String) -> float:
	root.add_child(board)
	board.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var seam: float = board.diver.v3_max_seam
	var img := root.get_texture().get_image()
	var full := OUT_BASE + rel_path
	check(img.save_png(full) == OK, "save " + rel_path)
	board.queue_free()
	await process_frame
	return seam

func run_batch1():
	var dir := OUT_BASE + "batch1/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var d := Diver.new()
	check(d.has_v3_group("arm") and d.has_v3_group("leg") and d.has_v3_group("head") and d.has_v3_group("torso"), "all 4 V3 layer groups loaded")
	check(d.v3_layers.size() == 11, "11 V3 layers loaded (got %d)" % d.v3_layers.size())

	# Check stance foot stability during linear stance window (f in [0.05..0.50])
	var prev_f := Diver._v3_step_at(0.05, 1.0, false, 1.0)
	var max_y_drift := 0.0
	for k in range(1, 10):
		var cur_f := Diver._v3_step_at(0.05 + k * 0.05, 1.0, false, 1.0)
		max_y_drift = maxf(max_y_drift, absf(cur_f.y - prev_f.y))
	check(max_y_drift < 0.001, "stance foot Y locked (drift=%.4f)" % max_y_drift)

	# Sheet 1: Core V3 actions (Idle, Left/Right yaw, Thrust windup/peak/recoil, Guard, Hurt)
	var b1 := PanelBoard.new()
	b1.title = "Batch 1 · V3 经典六槽核心动作验收（待机 / 偏转 / 肉钻突刺 / 锯盾格挡 / 受击）"
	b1.cols = 4
	b1.rows = 2
	b1.items = [
		{"label": "1. 待机 (t=1.0)", "t": 1.0, "zoom": 0.62, "fx": 0.42, "fy": 0.90, "pose": {"depth_25d": true, "combat": false}},
		{"label": "2. 左偏转 (yaw<0)", "t": 3.2, "zoom": 0.62, "fx": 0.42, "fy": 0.90, "look": Vector2(-240, -220), "pose": {"depth_25d": true, "combat": false}},
		{"label": "3. 突刺蓄力 (slot0=0.04)", "t": 1.2, "zoom": 0.56, "fx": 0.34, "fy": 0.90, "pose": {"depth_25d": true, "combat": true, "slot0_age": 0.04, "thrust": 0.05, "extension": 110.0}},
		{"label": "4. 突刺峰值 (slot0=0.14)", "t": 1.3, "zoom": 0.44, "fx": 0.24, "fy": 0.88, "pose": {"depth_25d": true, "combat": true, "slot0_age": 0.14, "thrust": 0.65, "extension": 160.0}},
		{"label": "5. 锯盾格挡 (block=1.0)", "t": 2.1, "zoom": 0.58, "fx": 0.38, "fy": 0.90, "pose": {"depth_25d": true, "combat": true, "block": 1.0, "slot1_age": 0.14}},
		{"label": "6. 受击后仰 (hurt=0.9)", "t": 1.6, "zoom": 0.58, "fx": 0.40, "fy": 0.90, "pose": {"depth_25d": true, "combat": true, "hurt": 0.9}},
		{"label": "7. 镜像左朝向 (mirror)", "t": 1.2, "zoom": 0.56, "fx": 0.60, "fy": 0.90, "look": Vector2(-260, -240), "pose": {"depth_25d": true, "combat": true, "mirror": true, "block": 0.5}},
		{"label": "8. 缺层回退旧图集", "t": 1.0, "zoom": 0.58, "fx": 0.40, "fy": 0.90, "pose": {"depth_25d": true, "combat": true}, "disable_v3": {"arm": true, "leg": true, "head": true, "torso": true}},
	]
	var seam1 := await save_board(b1, "batch1/core_actions.png")
	check(seam1 < 0.01, "batch1 core_actions seam=%.5f" % seam1)

	# Sheet 2: Walk 4 phases + Unarmed elbow-flex close-up + High-contrast purple rest check + Hover V3 leg
	var b2 := PanelBoard.new()
	b2.title = "Batch 1 · 机械腿行走 4 相位 / 卸装屈肘 / 高对比紫底静姿 / 悬浮 V3 腿"
	b2.cols = 4
	b2.rows = 2
	b2.items = [
		{"label": "行走 0% (右脚着地)", "t": 0.5, "zoom": 0.60, "fx": 0.42, "fy": 0.89, "pose": {"depth_25d": true, "walk": 1.0, "walk_phase": 0.0}},
		{"label": "行走 25% (迈步)", "t": 0.8, "zoom": 0.60, "fx": 0.42, "fy": 0.89, "pose": {"depth_25d": true, "walk": 1.0, "walk_phase": TAU * 0.25}},
		{"label": "行走 50% (左脚着地)", "t": 1.1, "zoom": 0.60, "fx": 0.42, "fy": 0.89, "pose": {"depth_25d": true, "walk": 1.0, "walk_phase": TAU * 0.50}},
		{"label": "行走 75% (摆腿)", "t": 1.4, "zoom": 0.60, "fx": 0.42, "fy": 0.89, "pose": {"depth_25d": true, "walk": 1.0, "walk_phase": TAU * 0.75}},
		{"label": "卸装屈肘特写 (紫底)", "t": 1.0, "bg": Color("542068"), "zoom": 0.82, "fx": 0.46, "fy": 1.02, "parts": [-1, -1, -1, 6, -1, 8], "pose": {"depth_25d": true, "unarmed": true, "arm_flex": 0.85}},
		{"label": "静姿接缝核对 (紫底+挂点)", "t": 0.0, "bg": Color("542068"), "zoom": 0.60, "fx": 0.42, "fy": 0.89, "show_joints": true, "parts": [0, 2, 4, 6, 7, 8], "pose": {"depth_25d": true, "combat": false}},
		{"label": "卸副臂手部显示 (id1=-1)", "t": 1.0, "zoom": 0.60, "fx": 0.42, "fy": 0.89, "parts": [0, -1, 4, 6, 7, 8], "pose": {"depth_25d": true, "combat": false}},
		{"label": "悬浮圣骸 + V3 机械腿", "t": 1.2, "zoom": 0.52, "fx": 0.44, "fy": 0.92, "parts": [0, 2, 4, 6, 7, 8], "pose": {"depth_25d": true, "skeleton": "hover", "walk": 0.6}},
	]
	var seam2 := await save_board(b2, "batch1/gait_and_seams.png")
	check(seam2 < 0.01, "batch1 gait_and_seams seam=%.5f" % seam2)

	# Live lab.tscn + engine_room.tscn screenshots
	var lab = load("res://lab.tscn").instantiate()
	set_meta("fitting_only", true)
	root.add_child(lab)
	lab.set_process(false)
	lab.sound.muted = true
	for _k in 4:
		lab.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir + "live_lab.png") == OK, "save live_lab.png")
	lab.queue_free()
	await process_frame

	var room = load("res://engine_room.tscn").instantiate()
	room.reset()
	root.add_child(room)
	room.set_process(false)
	room.sound.muted = true
	for _k in 4:
		room.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir + "live_engine_room.png") == OK, "save live_engine_room.png")
	room.queue_free()
	await process_frame
	print("Batch 1 done: errors=", errors, " max_seam=", maxf(seam1, seam2))

func run_batch2():
	var dir := OUT_BASE + "batch2/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))

	# 1. All 12 main-arm organs (slot 0) at active peak
	var main_ids := [0, 1, 10, 11, 12, 13, 14, 15, 16, 17, 38, 39]
	var b_main := PanelBoard.new()
	b_main.title = "Batch 2 · 全部 12 件主臂器官（V3 二段臂 + V2 出手峰值）"
	b_main.cols = 4
	b_main.rows = 3
	for mid in main_ids:
		b_main.items.append({
			"label": "主臂 #%d" % mid, "t": 1.3, "zoom": 0.44, "fx": 0.34, "fy": 0.90,
			"parts": [mid, 2, 4, 6, 7, 8],
			"pose": {"depth_25d": true, "combat": true, "slot0_age": 0.14, "thrust": 0.35 if mid == 0 else 0.0, "extension": 90.0},
		})
	var s_m := await save_board(b_main, "batch2/main_arms_12.png")
	check(s_m < 0.01, "batch2 main_arms seam=%.5f" % s_m)

	# 2. All 12 off-arm organs (slot 1) at active peak
	var off_ids := [2, 3, 18, 19, 20, 21, 22, 40, 41, 42, 43, 44]
	var b_off := PanelBoard.new()
	b_off.title = "Batch 2 · 全部 12 件副臂器官（V3 二段臂 + V2 触发动态）"
	b_off.cols = 4
	b_off.rows = 3
	for oid in off_ids:
		b_off.items.append({
			"label": "副臂 #%d" % oid, "t": 1.5, "zoom": 0.44, "fx": 0.38, "fy": 0.90,
			"parts": [0, oid, 4, 6, 7, 8],
			"pose": {"depth_25d": true, "combat": true, "slot1_age": 0.14, "block": 0.85 if oid in [2, 21] else 0.0, "grab": 0.55 if oid == 3 else 0.0},
		})
	var s_o := await save_board(b_off, "batch2/off_arms_12.png")
	check(s_o < 0.01, "batch2 off_arms seam=%.5f" % s_o)

	# 3. All 12 chest organs (slot 2) with torso tilt & contact shadow
	var chest_ids := [4, 5, 29, 30, 31, 32, 45, 46, 47, 48, 49, 50]
	var b_ch := PanelBoard.new()
	b_ch.title = "Batch 2 · 全部 12 件胸腔器官（随躯干倾斜 + 搏动 + 接触阴影）"
	b_ch.cols = 4
	b_ch.rows = 3
	for cid in chest_ids:
		b_ch.items.append({
			"label": "胸腔 #%d" % cid, "t": 1.25, "zoom": 0.46, "fx": 0.42, "fy": 0.90,
			"parts": [0, -1, cid, 6, 7, 8],
			"pose": {"depth_25d": true, "combat": true, "slot2_age": 0.14, "pressure": 65.0, "eggs": 4},
		})
	var s_c := await save_board(b_ch, "batch2/chest_organs_12.png")
	check(s_c < 0.01, "batch2 chest seam=%.5f" % s_c)

	# 4. All 12 back organs (slot 4) with parallax, inertia & sway
	var back_ids := [7, 23, 24, 25, 26, 27, 28, 59, 60, 61, 62, 63]
	var b_bk := PanelBoard.new()
	b_bk.title = "Batch 2 · 全部 12 件背部器官（视差 + 惯性滞后 + 局部摆动）"
	b_bk.cols = 4
	b_bk.rows = 3
	for bid in back_ids:
		b_bk.items.append({
			"label": "背部 #%d" % bid, "t": 1.35, "zoom": 0.44, "fx": 0.48, "fy": 0.90,
			"parts": [0, -1, 4, 6, bid, 8],
			"pose": {"depth_25d": true, "combat": true, "slot4_age": 0.14, "rocket": 0.6 if bid == 7 else 0.0},
		})
	var s_b := await save_board(b_bk, "batch2/back_organs_12.png")
	check(s_b < 0.01, "batch2 back seam=%.5f" % s_b)

	# 5. All 12 head organs (slot 3) with neck tilt & yaw parallax
	var head_ids := [6, 33, 34, 35, 51, 52, 53, 54, 55, 56, 57, 58]
	var b_hd := PanelBoard.new()
	b_hd.title = "Batch 2 · 全部 12 件头部器官（随颈偏转 + 视线视差 + 接触阴影）"
	b_hd.cols = 4
	b_hd.rows = 3
	for hid in head_ids:
		b_hd.items.append({
			"label": "头部 #%d" % hid, "t": 1.1, "zoom": 0.48, "fx": 0.44, "fy": 0.92,
			"parts": [0, -1, 4, hid, 7, 8],
			"pose": {"depth_25d": true, "combat": true, "slot0_age": 0.14},
		})
	var s_h := await save_board(b_hd, "batch2/head_organs_12.png")
	check(s_h < 0.01, "batch2 head seam=%.5f" % s_h)

	# 6. 6-family standalone weapons V2 motion showcase (lv0 idle vs strike peak)
	var b_wep := PanelBoard.new()
	b_wep.title = "Batch 2 · 六大家族独立手臂武器 V2 动力学（lv0 待机 vs 出手峰值 elapsed=12cs）"
	b_wep.cols = 6
	b_wep.rows = 2
	var fam_weps := [
		["cleaver", "冷兵器·骨刃斩刀"],
		["gun", "热武器·三联铆钉铳"],
		["frost", "魔法·霜纹法杖"],
		["swords", "飞剑·浮光剑阵"],
		["tower", "盾牌·铆骨塔盾"],
		["markbow", "弓弩·鹰眼长弓"],
	]
	for row_i in 2:
		for fw in fam_weps:
			b_wep.items.append({
				"label": fw[1] + (" (待机)" if row_i == 0 else " (出手峰值)"),
				"t": 1.0 if row_i == 0 else 1.2,
				"zoom": 0.48, "fx": 0.36, "fy": 0.88,
				"parts": [-1, -1, 4, 6, 7, 8],
				"pose": {"depth_25d": true, "combat": true, "unarmed": true, "slot0_age": -1.0 if row_i == 0 else 0.14},
				"weapon_demo": {"id": fw[0], "elapsed": -100 if row_i == 0 else 12, "clock": 120},
			})
	await save_board(b_wep, "batch2/weapons_6_families.png")

	# 7. Live engine_room screenshot with 3 standalone weapons mounted & firing at strike peak (lv0)
	var room = load("res://engine_room.tscn").instantiate()
	root.add_child(room)
	await process_frame
	room.set_process(false)
	room.sound.muted = true
	room.d.effects[0] = {"weapon": "cleaver", "weapon_level": 0}
	room.d.effects[1] = {"weapon": "tower", "weapon_level": 0}
	room.d.effects[4] = {"weapon": "swords", "weapon_level": 0}
	room.d.clock = 120
	room.time = 1.20
	for sl in [0, 1, 4]:
		if sl < room.d.weapon_ready.size():
			room.d.weapon_ready[sl] = 440
		room.events["weapon_start" + str(sl)] = 108
		room.events["weapon_flash" + str(sl)] = 1.12
	room.events["slot0"] = 1.08
	room.events["slot1"] = 1.08
	room.events["type0"] = "slot"
	room.events["type1"] = "slot"
	for _k in 4:
		room.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir + "live_weapons_v2.png") == OK, "save live_weapons_v2.png")
	room.queue_free()
	await process_frame
	print("Batch 2 done: errors=", errors)

func run_batch3():
	var dir := OUT_BASE + "batch3/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))

	# 1. Mesh deformation showcase (scarf, 3, 5, 14, 19, 24, 62, 63) across 2 phases
	var b_mesh := PanelBoard.new()
	b_mesh.title = "Batch 3 · 触手 / 鞭 / 翼 / 浮伞 / 围巾网格变形（锁根部 + 连续相位波浪）"
	b_mesh.cols = 4
	b_mesh.rows = 2
	b_mesh.items = [
		{"label": "围巾 + 触手 #3 (t=0.8)", "t": 0.8, "zoom": 0.56, "fx": 0.42, "fy": 0.89, "parts": [0, 3, 4, 6, 7, 8], "pose": {"depth_25d": true, "combat": true, "walk": 0.7, "grab": 0.5}},
		{"label": "围巾 + 触手 #3 (t=1.4)", "t": 1.4, "zoom": 0.56, "fx": 0.42, "fy": 0.89, "parts": [0, 3, 4, 6, 7, 8], "pose": {"depth_25d": true, "combat": true, "walk": 0.7, "grab": 0.5}},
		{"label": "母巢胸触 #5 + 腐鞭 #14", "t": 1.2, "zoom": 0.52, "fx": 0.36, "fy": 0.89, "parts": [14, -1, 5, 6, 7, 8], "pose": {"depth_25d": true, "combat": true, "slot0_age": 0.14}},
		{"label": "神经鞭 #19 (网格甩鞭)", "t": 1.3, "zoom": 0.54, "fx": 0.40, "fy": 0.89, "parts": [0, 19, 4, 6, 7, 8], "pose": {"depth_25d": true, "combat": true, "slot1_age": 0.14}},
		{"label": "骨膜腐翼 #24 (t=0.7)", "t": 0.7, "zoom": 0.54, "fx": 0.48, "fy": 0.89, "parts": [0, -1, 4, 6, 24, 8], "pose": {"depth_25d": true, "combat": true, "slot4_age": 0.14}},
		{"label": "骨膜腐翼 #24 (t=1.5)", "t": 1.5, "zoom": 0.54, "fx": 0.48, "fy": 0.89, "parts": [0, -1, 4, 6, 24, 8], "pose": {"depth_25d": true, "combat": true, "slot4_age": 0.14}},
		{"label": "神经浮伞 #62 (网格摆动)", "t": 1.2, "zoom": 0.54, "fx": 0.48, "fy": 0.89, "parts": [0, -1, 4, 6, 62, 8], "pose": {"depth_25d": true, "combat": true, "slot4_age": 0.14}},
		{"label": "脉冲折翼 #63 (网格扇动)", "t": 1.2, "zoom": 0.54, "fx": 0.48, "fy": 0.89, "parts": [0, -1, 4, 6, 63, 8], "pose": {"depth_25d": true, "combat": true, "slot4_age": 0.14}},
	]
	await save_board(b_mesh, "batch3/mesh_deform_organs.png")

	# 2. All 12 leg organs + starter boot in walking gait (grounded + 2x6 knee bend)
	var leg_ids := [-1, 8, 9, 36, 37, 64, 65, 66, 67, 68, 69, 70, 71]
	var b_legs := PanelBoard.new()
	b_legs.title = "Batch 3 · 素体布靴 + 全部 12 件下肢器官（防滑脚步态 + 屈膝网格弯曲）"
	b_legs.cols = 5
	b_legs.rows = 3
	for lid in leg_ids:
		b_legs.items.append({
			"label": "素体靴" if lid < 0 else ("下肢 #%d" % lid),
			"t": 0.9, "zoom": 0.42, "fx": 0.44, "fy": 0.90,
			"parts": [0, -1, 4, 6, 7, lid],
			"pose": {"depth_25d": true, "walk": 1.0, "walk_phase": TAU * 0.25},
		})
	await save_board(b_legs, "batch3/all_legs_gait.png")

	# 3. Special mutant limbs, gene seeds & skeletons audit
	var b_mut := PanelBoard.new()
	b_mut.title = "Batch 3 · 特殊异变肢体 / 基因种子 / 三套体架 / 禁忌头与畸变覆写审计"
	b_mut.cols = 4
	b_mut.rows = 2
	b_mut.items = [
		{"label": "胎盘蜷躯 (fetal)", "t": 1.1, "zoom": 0.56, "fx": 0.44, "fy": 0.90, "parts": [0, 2, 4, 6, 7, -1], "pose": {"depth_25d": true, "walk": 0.8, "walk_phase": 1.2, "gene_seeds": {"frame": "seed_fetal_coil"}}},
		{"label": "节肢修长 (chitin)", "t": 1.1, "zoom": 0.48, "fx": 0.44, "fy": 0.90, "parts": [0, 2, 4, 6, 7, -1], "pose": {"depth_25d": true, "walk": 0.8, "walk_phase": 1.2, "gene_seeds": {"frame": "seed_chitin_limb"}}},
		{"label": "巨骸骨化 (ossmodula)", "t": 1.1, "zoom": 0.48, "fx": 0.44, "fy": 0.90, "parts": [0, 2, 4, 6, 7, 8], "pose": {"depth_25d": true, "combat": true, "gene_seeds": {"frame": "seed_ossmodula", "dermal": "seed_black_carapace"}}},
		{"label": "虫腹多足 (crawler)", "t": 1.2, "zoom": 0.48, "fx": 0.54, "fy": 0.90, "parts": [0, 2, 4, 6, 7, 8], "pose": {"depth_25d": true, "skeleton": "crawler", "walk": 0.9, "walk_phase": 1.4}},
		{"label": "悬浮圣骸 (hover)", "t": 1.2, "zoom": 0.48, "fx": 0.44, "fy": 0.92, "parts": [0, 2, 4, 6, 7, 8], "pose": {"depth_25d": true, "skeleton": "hover", "walk": 0.6}},
		{"label": "苍白人骸 + 圣骸颅", "t": 1.1, "zoom": 0.54, "fx": 0.44, "fy": 0.90, "parts": [0, 2, 4, -1, 7, -1], "pose": {"depth_25d": true, "body": "embryo", "head": "servo"}},
		{"label": "双生颅 + 3阶终极畸变", "t": 1.3, "zoom": 0.52, "fx": 0.44, "fy": 0.90, "parts": [0, 2, 4, -1, 7, 8], "pose": {"depth_25d": true, "head": "twin", "aberration_tier": 3, "pressure": 0.85}},
		{"label": "腐殖脓球 + 肩颚 + 异眼", "t": 1.2, "zoom": 0.52, "fx": 0.46, "fy": 0.90, "parts": [0, 2, 4, 6, 7, 8], "pose": {"depth_25d": true, "gene_seeds": {"dermal": "seed_pustule_sac", "gland": "seed_shoulder_maw"}, "pustules": 4, "aberration_tier": 2}},
	]
	await save_board(b_mut, "batch3/mutant_frames_audit.png")
	print("Batch 3 done: errors=", errors)

func run():
	if DisplayServer.get_name() == "headless":
		printerr("verify_integration.gd requires graphical renderer")
		quit(1)
		return
	seed(42)
	root.size = Vector2i(1600, 900)
	var batch := "1"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--batch="):
			batch = arg.substr(8)
	if batch in ["1", "all"]:
		await run_batch1()
	if batch in ["2", "all"]:
		await run_batch2()
	if batch in ["3", "all"]:
		await run_batch3()
	quit(errors)
