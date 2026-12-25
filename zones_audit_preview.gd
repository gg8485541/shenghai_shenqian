extends SceneTree
# 渲染：
# 1. 全部 6 个真实 reef.tscn 战斗关（reef / bell / furnace / spire / chamber / endless），
#    带放大后的虫腹主角与统一背景调色（furnace 同时保存为 build/crawler-reef-combat.png）
# 2. 现版悬浮圣骸（hover）4 列诊断截图：build/hover-current-audit.png

const AberrationRig := preload("res://aberration_rig.gd")
const Stage := preload("res://aberration_preview.gd")

func _init():
	call_deferred("_run")

func _capture(node: Node, path: String):
	for _k in 6:
		if node and node.has_method("queue_redraw"):
			node.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(path)
	print("Saved ", path, " ", err)

func _equip(st, ids: Array):
	var slots := {}
	for i in ids.size():
		slots[str(i)] = "" if ids[i] < 0 else str(st.add_organ(ids[i]))
	st.data.presets[st.data.active_preset].slots = slots

func _render_zone(zone_id: String, out_path: String):
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	var st = reef.store
	st.data.boss_wins = 4
	st.data.bell_unlocked = true
	st.data.furnace_unlocked = true
	st.data.spire_unlocked = true
	st.data.chamber_unlocked = true
	st.data.bell_wins = 2
	st.data.furnace_wins = 2
	st.data.spire_wins = 2
	st.data.chamber_wins = 1
	st.data.dive_zone = zone_id
	st.data.sockets = [8, 8, 8, 8, 8, 8]
	st.data.unlocked_skeletons = ["humanoid", "crawler", "hover"]
	_equip(st, [0, 2, 4, 6, 7, 9])
	st.switch_skeleton("crawler")
	st.data.aberration_tier = 0
	st.data.gene_seeds = {"frame": "", "dermal": "", "gland": ""}
	reef.trip = {
		"zone": zone_id, "phase": "fight", "room": "G",
		"hp": 96, "ward": 24, "cool": [], "charge": 60,
		"depth": 1, "path": "B", "visited": "ABDE", "side": 4,
		"log": [], "amount": 0, "points": 30, "seed": 42,
		"route": 0, "goal": -1, "stop": "", "wins": 0,
		"mutations": [],
	}
	reef.journey.r = reef.trip
	reef.fight()
	reef.paused = false
	for _k in 85:
		reef.time += 0.01
		reef._advance_visuals(0.01)
		reef.d.tick()
		if reef.d.over():
			break
	await _capture(reef, out_path)
	reef.queue_free()
	await process_frame

func _render_hover_audit():
	var cfgs := [
		{
			"title": "01 · 现版悬浮 · 空下肢",
			"line1": "底盘下方仅画两条代码直线 · 头盔与预设光环重叠",
			"line2": "肉钻 + 锯盾 + 锅炉 + 复眼 + 蜂巢（空下肢）",
			"tag": "hover · empty leg",
			"parts": [0, 2, 4, 6, 7, -1],
			"zoom": 0.72,
			"pose": {"skeleton": "hover", "aberration_tier": 0},
			"shader": {"corruption": 0.0, "blur_flesh": 0.0, "rim_ink": 0.5},
		},
		{
			"title": "02 · 现版悬浮 · 撞桩(08)",
			"line1": "下肢素材枢轴在脚底 → 整条腿倒插进骨盆与胸腔",
			"line2": "肉钻 + 锯盾 + 锅炉 + 复眼 + 蜂巢 + 撞桩",
			"tag": "hover · leg 08 pivot bug",
			"parts": [0, 2, 4, 6, 7, 8],
			"zoom": 0.72,
			"pose": {"skeleton": "hover", "aberration_tier": 0},
			"shader": {"corruption": 0.0, "blur_flesh": 0.0, "rim_ink": 0.5},
		},
		{
			"title": "03 · 现版悬浮 · 母巢+耳冠+蛙足",
			"line1": "缺少母巢触须/炉火 · 主臂叠在胸骨前方 · 蛙足倒插",
			"line2": "撞锤 + 触手 + 母巢 + 耳冠 + 腐翼 + 蛙足",
			"tag": "hover · layering & missing VFX",
			"parts": [11, 3, 5, 51, 24, 9],
			"zoom": 0.72,
			"pose": {"skeleton": "hover", "aberration_tier": 0, "pressure": 0.3},
			"shader": {"corruption": 0.0, "blur_flesh": 0.0, "rim_ink": 0.5},
		},
		{
			"title": "04 · 现版悬浮 · 异化 2 阶",
			"line1": "下半身太空、接地圣环仅两道代码圆",
			"line2": "肉钻 + 锯盾 + 锅炉 + 复眼 + 蜂巢 + 撞桩",
			"tag": "hover · aberration tier 2",
			"parts": [0, 2, 4, 6, 7, 8],
			"zoom": 0.72,
			"pose": {"skeleton": "hover", "aberration_tier": 2, "pressure": 0.65},
			"shader": {"corruption": 0.48, "blur_flesh": 0.35, "pressure": 0.65, "rim_ink": 0.6},
		},
	]
	var holder := Node2D.new()
	var bg = Stage._Backdrop.new()
	bg.header_title = "《圣骸深潜》现版「悬浮圣骸 (hover)」实机诊断对照"
	bg.header_sub = "未修改 _draw_hover 前的基线：定位下肢倒插、光环碰撞、主臂遮胸、代码直线下肢与缺失器官特效"
	bg.cards = cfgs
	holder.add_child(bg)
	for i in cfgs.size():
		var cfg: Dictionary = cfgs[i]
		var rig := AberrationRig.new(Vector2i(720, 720), Vector2(360.0, 590.0))
		rig.position = Vector2(200.0 + float(i) * 400.0, 704.0)
		holder.add_child(rig)
		rig.configure(cfg.parts, float(cfg.zoom), 1.35 + float(i) * 0.45, Vector2(240.0, -260.0), cfg.pose, {}, cfg.shader)
	root.add_child(holder)
	await _capture(holder, "res://build/hover-current-audit.png")
	holder.queue_free()
	await process_frame

func _run():
	root.size = Vector2i(1600, 900)
	for z in ["reef", "bell", "furnace", "spire", "chamber", "endless"]:
		await _render_zone(z, "res://build/zone-" + z + ".png")
	await _render_hover_audit()
	quit(0)
