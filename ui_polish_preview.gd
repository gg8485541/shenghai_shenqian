extends SceneTree
# 渲染第三步精修 3 张 1600x900 真实游戏场景验收图：
# 1. build/ui-polish-hearts.png（心脏灌流槽：全部手绘心脏图标 + 新版 9 宫格黄铜/羊皮纸按钮）
# 2. build/ui-polish-seeds.png（基因手术第 2 页：泄压骨刺/圣瓷表皮/熔岩裂皮/过载炉腺全部手绘图标 + 左侧角色身披手绘骨刺与炉腺）
# 3. build/ui-polish-combat.png（熔炉实战：新版 9 宫格精雕黄铜 6 槽技能卡 + 黄铜控制按钮 + 手绘战斗 VFX + 3 阶禁忌主角大合体）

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

	# 1. 心脏灌流槽页（展示手绘心脏图标 + 9 宫格黄铜/羊皮纸按钮）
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
	st.data.genes = {"0": true, "1": true, "2": true, "3": true}
	st.data.sockets = [8, 8, 8, 8, 8, 8]
	st.data.heart = "heart_brass"
	st.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_vent_spines", "gland": "seed_furnace_gland"}
	st.data.aberration_tier = 1
	var u0 := st.add_organ(0)
	var u2 := st.add_organ(2)
	var u4 := st.add_organ(4)
	var u6 := st.add_organ(6)
	var u7 := st.add_organ(7)
	var u8 := st.add_organ(8)
	st.data.presets[st.data.active_preset].slots = {"0": str(u0), "1": str(u2), "2": str(u4), "3": str(u6), "4": str(u7), "5": str(u8)}
	lab_scene.tab = "seeds"
	lab_scene.seed_view = "hearts"
	lab_scene.seed_page = 0
	lab_scene.time = 1.8
	await _capture(lab_scene, "res://build/ui-polish-hearts.png")

	# 2. 基因手术第 2 页（展示泄压骨刺、圣瓷表皮、熔岩裂皮、过载炉腺全部手绘图标 + 主角身上实机挂载效果）
	lab_scene.seed_view = "seeds"
	lab_scene.seed_page = 1
	lab_scene.time = 2.1
	await _capture(lab_scene, "res://build/ui-polish-seeds.png")
	lab_scene.queue_free()
	await process_frame

	# 3. 真实熔炉战斗（新版 9 宫格精雕黄铜 6 槽技能卡 + 黄铜控制按钮 + 手绘战斗 VFX + 3 阶禁忌主角）
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 4
	reef.store.data.furnace_unlocked = true
	reef.store.data.dive_zone = "furnace"
	reef.store.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_vent_spines", "gland": "seed_furnace_gland"}
	var ru0: int = reef.store.add_organ(0)
	var ru2: int = reef.store.add_organ(2)
	var ru4: int = reef.store.add_organ(4)
	var ru6: int = reef.store.add_organ(6)
	var ru7: int = reef.store.add_organ(7)
	var ru8: int = reef.store.add_organ(8)
	reef.store.data.presets[reef.store.data.active_preset].slots = {"0": str(ru0), "1": str(ru2), "2": str(ru4), "3": str(ru6), "4": str(ru7), "5": str(ru8)}
	reef.trip = {
		"zone": "furnace", "phase": "fight", "room": "G",
		"hp": 102, "ward": 24, "cool": [], "charge": 88,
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
	reef.d.pressure = 88.0
	reef.d.ward = 24.0
	reef.events["blast"] = reef.time - 0.14
	reef.events["use6"] = reef.time - 0.10
	reef.events["slot0"] = reef.time - 0.13
	reef.events["type0"] = 0
	reef.events["guard"] = reef.time - 0.12
	if reef.enemy_flash.size() > 0:
		reef.enemy_flash[0] = 0.85
	reef.bolts.append([reef.d.clock * 0.01 - 0.16, 0, 1, 0, 0.42])
	await _capture(reef, "res://build/ui-polish-combat.png")
	reef.queue_free()
	await process_frame

	print("All UI polish previews rendered successfully.")
	quit(0)
