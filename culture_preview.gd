extends SceneTree
# 渲染实验部件培养台、12 件螺旋颚对照墙、融合件仓库穿戴与实机战斗预览。

const LabScene := preload("res://lab.tscn")
const LabStore := preload("res://lab_data.gd")
const ReefScene := preload("res://reef.tscn")

func _init():
	call_deferred("_run")

func _snap(path: String):
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(path)

func _run():
	root.size = Vector2i(1600, 900)
	var lab_node = LabScene.instantiate()
	root.add_child(lab_node)
	await process_frame
	lab_node.lab = LabStore.new("", false)
	lab_node.lab.data.boss_wins = 2
	lab_node.lab.data.nutrition = 45
	lab_node.lab.data.genes = {"0": true, "1": true, "2": true}

	# 1. 培养台界面（开启蟹壳表型明显档预览）
	lab_node.tab = "culture"
	lab_node.culture_recipe = "drill_stomach"
	lab_node.culture_preview_idx = 1
	lab_node.culture_ph_id = "crab_shell"
	lab_node.culture_ph_strength = "bold"
	lab_node.culture_umbilical = "burn"
	lab_node.queue_redraw()
	await _snap("build/culture-bench.png")

	# 2. 12 件同配方螺旋颚对照墙
	lab_node.tab = "wall"
	lab_node.rebuild_wall()
	lab_node.queue_redraw()
	await _snap("build/culture-wall.png")

	# 3. 正式培养出一件噬岩螺旋颚（带蟹壳表型）+ 一件换壳闸盾（带毒囊脉纹），装备并在仓库预览
	var p1: Dictionary = lab_node.lab.start_culture("drill_stomach", {"id": "crab_shell", "strength": "bold"}, "burn", 20261)
	var r1: Dictionary = lab_node.lab.advance_culture("prev:1", 70, true)
	var uid1 := int(r1.get("organ_uid", -1))
	lab_node.lab.start_culture("shield_crab", {"id": "toxic_veins", "strength": "bold"}, "block", 20262, "fine")
	var r2: Dictionary = lab_node.lab.advance_culture("prev:2", 240, true)
	var uid2 := int(r2.get("organ_uid", -1))
	lab_node.lab.equip(uid1)
	lab_node.lab.equip(uid2)
	lab_node.pick = uid1
	lab_node.tab = "bag"
	lab_node.queue_redraw()
	await _snap("build/culture-bag.png")

	# 4. 穿戴融合件进入肉渠实机战斗
	var store = lab_node.lab
	lab_node.queue_free()
	await process_frame
	var reef = ReefScene.instantiate()
	root.add_child(reef)
	await process_frame
	reef.store.data = store.data.duplicate(true)
	reef.set_process(false)
	reef.act("A")
	for _i in 45:
		reef._process(0.05)
	reef.queue_redraw()
	await _snap("build/culture-combat.png")
	print("Culture previews saved.")
	quit(0)
