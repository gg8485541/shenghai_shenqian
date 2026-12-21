extends SceneTree
# 渲染第二层「骨钟工坊」实机预览：地图分岔、普通房钟摆交锋、首领钟楼监工、工坊 +5 与双培养舱。

const ReefScene := preload("res://reef.tscn")
const LabScene := preload("res://lab.tscn")
const LabStore := preload("res://lab_data.gd")
const Run := preload("res://reef_run.gd")

func _init():
	call_deferred("_run")

func _snap(path: String):
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(path)

func _run():
	root.size = Vector2i(1600, 900)
	var store := LabStore.new("", false)
	store.data.boss_wins = 2
	store.data.bell_unlocked = true
	store.data.bell_wins = 1
	store.data.dive_zone = "bell"
	store.data.nutrition = 85
	store.data.genes = {"0": true, "1": true, "2": true}
	var uid0 := store.add_organ(0, "purple", "twin", "boss")
	var uid2 := store.add_organ(2, "blue", "hunger", "boss")
	store.equip(uid0)
	store.equip(uid2)
	store.data.sockets = [5, 5, 3, 2, 2, 1]
	store.choose_branch(uid0, "pierce_burn_3", 3)
	store.choose_branch(uid0, "burn_tag_haste", 5)

	# 1. 骨钟工坊分岔地图
	var reef = ReefScene.instantiate()
	root.add_child(reef)
	await process_frame
	reef.store = store
	reef.journey = Run.new(store)
	reef.trip = reef.journey.r
	reef.show_page("fork")
	reef.elapsed = 0.6
	reef.queue_redraw()
	await _snap("build/bell-map.png")

	# 2. 骨钟工坊齿轮车间交锋 + 肋骨钟摆敲响
	reef.enter_room("B")
	for _i in 460:
		reef.d.tick()
	reef.time = 4.6
	reef.queue_redraw()
	await _snap("build/bell-combat.png")

	# 3. 骨钟首领「钟楼监工」交锋
	reef.trip.side = 5
	reef.enter_room("H")
	for _i in 460:
		reef.d.tick()
	reef.time = 4.6
	reef.queue_redraw()
	await _snap("build/bell-overseer.png")
	reef.queue_free()
	await process_frame

	# 4. 工坊：骨钟入口 + 蜕变 +5 分支
	var lab = LabScene.instantiate()
	root.add_child(lab)
	await process_frame
	lab.lab = store
	lab.pick = uid0
	lab.tab = "grow"
	lab.time = 1.2
	lab.queue_redraw()
	await _snap("build/bell-lab-grow5.png")

	# 5. 工坊：双培养舱并行孵化
	store.start_culture("drill_stomach", null, "burn", 101, "stable")
	store.start_culture("drill_sickle", null, "bleed", 202, "stable")
	store.advance_culture("preview:1", 40, false, {"burn": true})
	lab.tab = "culture"
	lab.queue_redraw()
	await _snap("build/bell-lab-2slots.png")

	print("Bell Workshop previews saved.")
	quit(0)
