extends SceneTree
# 虫腹多足体型（直立上身 + 多足虫腹下身）实机对照，输出 build/drider-preview.png（1600x900）

const AberrationRig := preload("res://aberration_rig.gd")
const Stage := preload("res://aberration_preview.gd")

func _init():
	call_deferred("_run")

func _build_stage(title: String, sub: String, configs: Array) -> Node2D:
	var holder := Node2D.new()
	var bg = Stage._Backdrop.new()
	bg.header_title = title
	bg.header_sub = sub
	bg.cards = configs
	holder.add_child(bg)
	for i in configs.size():
		var cfg: Dictionary = configs[i]
		var rig := AberrationRig.new(Vector2i(720, 720), Vector2(360.0, 590.0))
		rig.position = Vector2(200.0 + float(i) * 400.0, 704.0)
		holder.add_child(rig)
		rig.configure(cfg.parts, float(cfg.zoom), float(cfg.get("time", 1.35 + float(i) * 0.45)), Vector2(240.0, -260.0), cfg.pose, {}, cfg.shader)
	return holder

func _run():
	root.size = Vector2i(1600, 900)
	var cfgs := [
		{
			"title": "01 · 虫腹多足 · 基准装",
			"line1": "原版深潜工装上身 + 手绘虫腹 + 铜腰环甲裙",
			"line2": "肉钻 + 锯盾 + 锅炉 + 复眼 + 蜂巢",
			"tag": "crawler · tier 0",
			"parts": [0, 2, 4, 6, 7, -1],
			"zoom": 0.66,
			"pose": {"skeleton": "crawler", "aberration_tier": 0},
			"shader": {"corruption": 0.0, "blur_flesh": 0.0, "rim_ink": 0.5},
		},
		{
			"title": "02 · 行走步态 + 下肢器官模块",
			"line1": "交替三角步态 · 蛙足改为虫腹侧甲改造模块",
			"line2": "撞锤 + 触手 + 肋炮 + 耳冠 + 腐翼 + 蛙足",
			"tag": "crawler · walk 1.0",
			"parts": [11, 3, 46, 51, 24, 9],
			"zoom": 0.66,
			"pose": {"skeleton": "crawler", "walk": 1.0, "walk_phase": 1.1, "aberration_tier": 0, "pressure": 0.3},
			"shader": {"corruption": 0.08, "blur_flesh": 0.04, "pressure": 0.3, "rim_ink": 0.55},
		},
		{
			"title": "03 · 节肢修长骨 + 腐殖脓球",
			"line1": "基因种子照常挂在直立上身",
			"line2": "血镰 + 触手 + 母巢 + 复眼 + 腐翼",
			"tag": "seed_chitin_limb + seed_pustule_sac",
			"parts": [1, 3, 5, 6, 24, -1],
			"zoom": 0.66,
			"pose": {"skeleton": "crawler", "gene_seeds": {"frame": "seed_chitin_limb", "dermal": "seed_pustule_sac"}, "seam_bridge": true, "lineage": "insect", "pressure": 0.35},
			"shader": {"corruption": 0.14, "blur_flesh": 0.06, "pressure": 0.35, "rim_ink": 0.55},
		},
		{
			"title": "04 · 异化 2 阶 · 多瞳",
			"line1": "器官裂口 + 猩红眼簇 + 局部血肉化",
			"line2": "肉钻 + 锯盾 + 锅炉 + 复眼 + 蜂巢",
			"tag": "seed_ocular_node + tier 2",
			"parts": [0, 2, 4, 6, 7, -1],
			"zoom": 0.66,
			"pose": {"skeleton": "crawler", "gene_seeds": {"gland": "seed_ocular_node"}, "aberration_tier": 2, "lineage": "flesh", "pressure": 0.65},
			"shader": {"corruption": 0.42, "blur_flesh": 0.3, "pressure": 0.65, "rim_ink": 0.6},
		},
	]
	var holder: Node2D = _build_stage(
		"《圣骸深潜》虫腹多足体型：直立上身 + 多足虫腹下身",
		"上半身零旋转复用 72 器官原画角度 · 新增手绘前足/后足/铜腰环 · 角色提亮与轮廓光（Godot 4.4 实机渲染）",
		cfgs
	)
	root.add_child(holder)
	for _k in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://build/drider-preview.png")
	print("saved drider-preview: ", err)
	quit(err)
