extends SceneTree
# 渲染 3 张真实游戏场景 1600x900 实机截图，验证原生透明 PNG + 双视口离屏 AberrationRig 在正式场景中的表现：
# 1. build/aberration-lab-seeds.png（真实 lab.tscn 基因手术页：手绘图标 + 0-3 阶深度条 + 左侧实时 Shader 畸变胎躯）
# 2. build/aberration-lab-gallery.png（真实 lab.tscn 六席玻璃展馆：0/1/2/3 阶禁忌收藏体 + 玻璃水光气泡前景覆盖）
# 3. build/aberration-reef-combat.png（真实 reef.tscn 深渊战斗：3 张局内畸变卡自动触发 3 阶终极禁忌 + 护膜弧光与 HUD）

const Lab := preload("res://lab_data.gd")

func _init():
	call_deferred("_run")

func _capture(node: Node, path: String):
	for _k in 5:
		if node and node.has_method("queue_redraw"):
			node.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.save_png(path) != OK:
		push_error("Failed to save " + path)
		quit(1)
	print("Saved " + path)

func _run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.size = Vector2i(1600, 900)

	# 1. 实验室基因手术页（第 3 页显示肩嘴/多瞳 + 第 1 页畸缩胎躯，这里切到第 1 页看胎躯图标 & 左侧胎躯+肩嘴+2阶Shader）
	var lab_scene = load("res://lab.tscn").instantiate()
	root.add_child(lab_scene)
	lab_scene.set_process(false)
	lab_scene.sound.muted = true
	var st: Lab = lab_scene.lab
	st.data.boss_wins = 4
	st.data.bell_unlocked = true
	st.data.furnace_unlocked = true
	st.data.spire_unlocked = true
	st.data.chamber_unlocked = true
	st.data.bell_wins = 2
	st.data.furnace_wins = 2
	st.data.spire_wins = 2
	st.data.chamber_wins = 1
	st.data.sockets = [8, 8, 8, 8, 8, 8]
	st.data.gene_seeds = {"frame": "seed_fetal_coil", "dermal": "seed_pustule_sac", "gland": "seed_shoulder_maw"}
	st.data.aberration_tier = 2
	# 装上肉钻、锯盾、蜂巢，空躯干/下肢完整呈现畸缩胎躯
	var u0 := st.add_organ(0)
	var u2 := st.add_organ(2)
	var u7 := st.add_organ(7)
	st.data.presets[st.data.active_preset].slots = {"0": str(u0), "1": str(u2), "2": "", "3": "", "4": str(u7), "5": ""}
	lab_scene.tab = "seeds"
	lab_scene.seed_view = "seeds"
	lab_scene.seed_page = 0
	lab_scene.time = 1.65
	await _capture(lab_scene, "res://build/aberration-lab-seeds.png")

	# 2. 六席玻璃展馆：分别收藏 0 阶、1 阶节肢修长骨、2 阶畸缩胎躯+肩嘴、3 阶终极禁忌
	var u1 := st.add_organ(1)
	var u3 := st.add_organ(3)
	var u4 := st.add_organ(4)
	var u5 := st.add_organ(5)
	var u6 := st.add_organ(6)
	var u8 := st.add_organ(8)
	var u24 := st.add_organ(24)

	# 席位 0：0 阶常态
	st.data.presets[0].slots = {"0": str(u0), "1": str(u2), "2": str(u4), "3": str(u6), "4": str(u7), "5": str(u8)}
	st.data.gene_seeds = {"frame": "", "dermal": "", "gland": ""}
	st.data.aberration_tier = 0
	st.collect_work(0, 0, false)

	# 席位 1：1 阶 节肢修长骨 + 腐殖脓球
	st.data.presets[0].slots = {"0": str(u1), "1": str(u3), "2": str(u5), "3": str(u6), "4": str(u24), "5": ""}
	st.data.gene_seeds = {"frame": "seed_chitin_limb", "dermal": "seed_pustule_sac", "gland": ""}
	st.data.aberration_tier = 1
	st.collect_work(1, 0, false)

	# 席位 2：2 阶 畸缩胎躯 + 肩嘴
	st.data.presets[0].slots = {"0": str(u0), "1": str(u2), "2": "", "3": "", "4": str(u7), "5": ""}
	st.data.gene_seeds = {"frame": "seed_fetal_coil", "dermal": "seed_pustule_sac", "gland": "seed_shoulder_maw"}
	st.data.aberration_tier = 2
	st.collect_work(2, 0, false)

	# 席位 3：3 阶 终极禁忌（原版满配 6 槽器官全面禁忌化）
	st.data.presets[0].slots = {"0": str(u0), "1": str(u2), "2": str(u4), "3": str(u6), "4": str(u7), "5": str(u8)}
	st.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_pustule_sac", "gland": "seed_ocular_node"}
	st.data.aberration_tier = 3
	st.collect_work(3, 0, false)

	lab_scene.tab = "gallery"
	lab_scene.gallery_focus = 3
	lab_scene.time = 2.1
	await _capture(lab_scene, "res://build/aberration-lab-gallery.png")
	lab_scene.queue_free()
	await process_frame

	# 3. 真实 reef.tscn 深渊战斗（携带 3 张局内深渊畸变卡自动触发 3 阶终极禁忌 Shader + 战斗 HUD）
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 4
	reef.store.data.furnace_unlocked = true
	reef.store.data.dive_zone = "furnace"
	reef.store.data.aberration_tier = 0
	reef.store.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_pustule_sac", "gland": "seed_shoulder_maw"}
	reef.trip = {
		"zone": "furnace", "phase": "fight", "room": "G",
		"hp": 96, "ward": 24, "cool": [], "charge": 88,
		"depth": 1, "path": "B", "visited": "ABDE", "side": 4,
		"log": [], "amount": 0, "points": 30, "seed": 42,
		"route": 0, "goal": -1, "stop": "", "wins": 0,
		"mutations": ["mut_blood_tax", "mut_overclock_vent", "mut_flesh_echo"],
	}
	reef.journey.r = reef.trip
	reef.fight()
	for _k in 140:
		reef.time += 0.01
		reef._advance_visuals(0.01)
		reef.d.tick()
		if reef.d.over():
			break
	reef.d.pressure = 86.0
	reef.d.ward = 24.0
	await _capture(reef, "res://build/aberration-reef-combat.png")
	reef.queue_free()
	await process_frame

	print("All in-game aberration previews saved.")
	quit(0)
