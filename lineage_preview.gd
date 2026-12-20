extends SceneTree
# 渲染五系动态条带蒙皮触手、神圣光环与跨系自由混搭实机预览。

const LabScene := preload("res://lab.tscn")
const LabStore := preload("res://lab_data.gd")
const Diver := preload("res://diver.gd")
const OrganGen := preload("res://organ_gen.gd")
const RibbonDraw := preload("res://ribbon_draw.gd")
const Arena := preload("res://arena.gd")

class ShowcaseStage extends "res://arena.gd":
	var diver = Diver.new()
	var view_mode := "five"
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
			draw_texture_rect(bg_tex, Rect2(0, 0, 1600, 900), false, Color(0.55, 0.58, 0.60, 1.0))
		else:
			draw_rect(Rect2(0, 0, 1600, 900), Color("161c1d"))
		draw_rect(Rect2(0, 0, 1600, 108), Color("0d1719e8"))
		draw_rect(Rect2(0, 770, 1600, 130), Color("0d1719e8"))
		if view_mode == "five":
			draw_string(serif, Vector2(60, 64), "五系动态条带蒙皮与活体混搭对照（同 20 段触手物理曲线 · 零丢失流畅度）", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("f6e0b5"))
			var lins := ["flesh", "insect", "sacred", "demon", "biomech"]
			var titles := ["① 血肉寄生", "② 虫族异化", "③ 神圣系", "④ 恶魔堕化", "⑤ 生物机械"]
			var subs := ["暗红筋膜 + 肌肉小嘴", "半透甲壳幼虫 + 共生虫", "白瓷神经 + 眼球光环羽翼", "黑角倒刺 + 高压熔岩裂纹", "黄铜血管管 + 搏动心脏齿轮"]
			var jaw_app := OrganGen.generate("drill_stomach", 20261, "stable", {"id": "crab_shell", "strength": "subtle"}, [])
			var miracle_app := OrganGen.generate("drill_stomach", 7777, "miracle", null, [])
			for i in 5:
				var cx := 165.0 + float(i) * 318.0
				var lin: String = lins[i]
				var parts := [0 if i in [0, 2, 4] else 1, 3, 5 if i in [0, 1, 3] else 4, 6, 7, 9 if i in [0, 1, 3] else 8]
				var fx := {}
				if i == 0:
					fx[0] = {"part": 0, "appearance": jaw_app}
				elif i == 2:
					fx[0] = {"part": 0, "appearance": miracle_app}
				var pose := {"lineage": lin, "pressure": 0.9 if lin == "demon" else 0.25, "combat": false}
				diver.draw(self, parts, Vector2(cx, 725.0), 0.72, 1.3 + float(i) * 0.45, Vector2(cx + 180.0, 420.0), pose, fx)
				draw_string(serif, Vector2(cx - 88.0, 818.0), titles[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("ffe2a8"))
				draw_string(font, Vector2(cx - 122.0, 854.0), subs[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("cad4cf"))
		else:
			draw_string(serif, Vector2(60, 64), "动态条带蒙皮连续帧验证（贪食触手群抓取伸展 · 4 帧连续摆动）", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("f6e0b5"))
			var times := [0.0, 0.35, 0.70, 1.05]
			var grabs := [0.0, 0.35, 0.85, 0.20]
			var labels := ["t = 0.00s 待机摆动", "t = 0.35s 蓄势舒展", "t = 0.70s 跨屏抓取峰值", "t = 1.05s 回卷收束"]
			var parts := [1, 3, 5, 6, 7, 9]
			for i in 4:
				var cx := 190.0 + float(i) * 395.0
				var pose := {"lineage": "flesh", "grab": grabs[i], "combat": true}
				diver.draw(self, parts, Vector2(cx, 720.0), 0.78, times[i], Vector2(cx + 220.0, 440.0), pose, {})
				draw_string(font, Vector2(cx - 95.0, 830.0), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffe2a8"))

func _init():
	call_deferred("_run")

func _snap(path: String):
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(path)

func _run():
	root.size = Vector2i(1600, 900)

	# 1. 五系同屏对照图
	var stage := ShowcaseStage.new()
	stage.view_mode = "five"
	root.add_child(stage)
	await _snap("build/lineage-5ways.png")

	# 2. 触手 4 帧连续摆动与抓取伸展验证
	stage.view_mode = "motion"
	stage.queue_redraw()
	await _snap("build/lineage-motion.png")
	stage.queue_free()
	await process_frame

	# 3. 实验室「自由试穿」实机：血肉寄生系 vs 神圣系
	var lab_node = LabScene.instantiate()
	root.add_child(lab_node)
	await process_frame
	lab_node.lab = LabStore.new("", false)
	lab_node.tab = "try"
	lab_node.trial = [1, 3, 5, 6, 7, 9]
	lab_node.try_lineage = "flesh"
	lab_node.time = 1.2
	lab_node.queue_redraw()
	await _snap("build/lineage-try-flesh.png")

	lab_node.try_lineage = "sacred"
	lab_node.time = 1.6
	lab_node.queue_redraw()
	await _snap("build/lineage-try-sacred.png")

	print("Lineage previews saved.")
	quit(0)
