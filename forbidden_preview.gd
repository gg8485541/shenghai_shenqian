extends SceneTree
# 渲染禁忌人骸素体、伺服圣骸颅、双生合面颅、接肢背臂、剥皮血脊鞭与手绘暗黑盾实机预览。

const LabScene := preload("res://lab.tscn")
const LabStore := preload("res://lab_data.gd")
const Diver := preload("res://diver.gd")
const OrganGen := preload("res://organ_gen.gd")

class ForbiddenStage extends "res://arena.gd":
	var diver = Diver.new()
	var bg_tex: Texture2D = null

	func _process(_delta):
		pass

	func _ready():
		setup_stage(false)
		serif.font_names = PackedStringArray(["KaiTi", "STKaiti", "SimSun"])
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/gate/canal.png")) == OK:
			bg_tex = ImageTexture.create_from_image(img)
		queue_redraw()

	func _draw():
		if bg_tex:
			draw_texture_rect(bg_tex, Rect2(0, 0, 1600, 900), false, Color(0.36, 0.34, 0.38, 1.0))
		else:
			draw_rect(Rect2(0, 0, 1600, 900), Color("120e10"))
		draw_rect(Rect2(0, 0, 1600, 108), Color("0d090be8"))
		draw_rect(Rect2(0, 772, 1600, 128), Color("0d090be8"))
		draw_string(serif, Vector2(56, 66), "深渊下层 · 禁忌人骸造物与暗黑跨系混搭实机对照", HORIZONTAL_ALIGNMENT_LEFT, -1, 31, Color("f6dfc0"))

		var miracle_jaw := OrganGen.generate("drill_stomach", 7777, "miracle", {"id": "face_relief", "strength": "bold"}, [])
		var hands_jaw := OrganGen.generate("drill_stomach", 20261, "stable", {"id": "clinging_hands", "strength": "bold"}, [])
		var face_jaw := OrganGen.generate("drill_stomach", 40401, "fine", {"id": "face_relief", "strength": "bold"}, [])
		var flayed_sh := OrganGen.generate("shield_crab", 9001, "aberrant", {"id": "face_relief", "strength": "subtle"}, [])
		var crab_sh := OrganGen.generate("shield_crab", 20262, "fine", {"id": "clinging_hands", "strength": "subtle"}, [])

		var builds := [
			{
				"title": "圣骸禁忌 · 伺服颅",
				"sub": "苍白人骸 + 眼球光环 + 剥皮人面盾",
				"parts": [0, 2, -1, -1, -1, 8],
				"pose": {"body": "embryo", "head": "servo", "lineage": "sacred", "grafted": false},
				"fx": {0: {"part": 0, "appearance": miracle_jaw}, 1: {"part": 2, "appearance": flayed_sh}},
			},
			{
				"title": "深渊接肢 · 血脊鞭",
				"sub": "双生合面颅 + 接肢背臂 + 攀附小手钻",
				"parts": [0, 3, -1, -1, -1, 9],
				"pose": {"body": "embryo", "head": "twin", "lineage": "spine", "grafted": true},
				"fx": {0: {"part": 0, "appearance": hands_jaw}},
			},
			{
				"title": "战锤风 · 伺服深潜",
				"sub": "深潜工装 + 伺服圣骸颅 + 恶魔熔岩触手",
				"parts": [1, 3, 4, -1, 7, 8],
				"pose": {"body": "diver", "head": "servo", "lineage": "demon", "pressure": 0.95, "grafted": false},
				"fx": {},
			},
			{
				"title": "人骸机巧 · 沉睡盾",
				"sub": "苍白人骸 + 双生颅 + 手绘蟹壳盾与人面钻",
				"parts": [0, 2, -1, -1, 7, 8],
				"pose": {"body": "embryo", "head": "twin", "lineage": "biomech", "grafted": true},
				"fx": {0: {"part": 0, "appearance": face_jaw}, 1: {"part": 2, "appearance": crab_sh}},
			},
		]

		for i in builds.size():
			var b: Dictionary = builds[i]
			var cx := 208.0 + float(i) * 392.0
			diver.draw(self, b.parts, Vector2(cx, 728.0), 0.80, 1.4 + float(i) * 0.4, Vector2(cx + 200.0, 400.0), b.pose, b.fx)
			draw_string(serif, Vector2(cx - 110.0, 818.0), b.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("ffe2b2"))
			draw_string(font, Vector2(cx - 148.0, 855.0), b.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("cbbec2"))

func _init():
	call_deferred("_run")

func _snap(path: String):
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(path)

func _run():
	root.size = Vector2i(1600, 900)
	var stage := ForbiddenStage.new()
	root.add_child(stage)
	await _snap("build/forbidden-lineup.png")
	stage.queue_free()
	await process_frame

	var lab_node = LabScene.instantiate()
	root.add_child(lab_node)
	await process_frame
	lab_node.lab = LabStore.new("", false)
	lab_node.lab.data.boss_wins = 2
	lab_node.lab.data.nutrition = 45
	lab_node.lab.data.genes = {"0": true, "1": true, "2": true}

	# 自由试穿：苍白人骸 + 双生颅 + 接肢背臂 + 血脊禁忌
	lab_node.tab = "try"
	lab_node.trial = [1, 3, -1, -1, -1, 9]
	lab_node.try_lineage = "spine"
	lab_node.try_body = "embryo"
	lab_node.try_head = "twin"
	lab_node.try_grafted = true
	lab_node.time = 1.3
	lab_node.queue_redraw()
	await _snap("build/forbidden-try-embryo.png")

	# 实验培养台：噬岩螺旋颚 + 攀附苍白手（明显）表型预览
	lab_node.tab = "culture"
	lab_node.culture_recipe = "drill_stomach"
	lab_node.culture_preview_idx = 2
	lab_node.culture_ph_id = "clinging_hands"
	lab_node.culture_ph_strength = "bold"
	lab_node.culture_umbilical = "bleed"
	lab_node.queue_redraw()
	await _snap("build/forbidden-culture.png")

	print("Forbidden previews saved.")
	quit(0)
