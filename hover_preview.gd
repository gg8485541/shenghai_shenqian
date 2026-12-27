extends SceneTree
# 悬浮圣骸（hover_chassis + 浮空悬垂双腿）4 列实机对照与真实战斗截图：
# 输出 build/hover-preview.png 与 build/hover-reef-combat.png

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

func _render_hover_sheet():
	var cfgs := [
		{
			"title": "01 · 悬浮圣骸 · 默认悬垂靴",
			"line1": "保留 hover_chassis 圣骨躯干 · 双脚离地悬垂 + 透视光环",
			"line2": "肉钻 + 锯盾 + 空躯干(青绿圣心) + 复眼 + 蜂巢 + 默认靴",
			"tag": "hover · default boots",
			"parts": [0, 2, -1, 6, 7, -1],
			"zoom": 0.68,
			"pose": {"skeleton": "hover", "aberration_tier": 0},
			"shader": {"rim_ink": 0.5},
		},
		{
			"title": "02 · 悬浮圣骸 · 撞桩(08)+锅炉(04)",
			"line1": "根治下肢倒插 · 恢复锅炉炉火与主臂后置层级",
			"line2": "肉钻 + 锯盾 + 锅炉 + 复眼 + 蜂巢 + 撞桩",
			"tag": "hover · leg 08 + boiler",
			"parts": [0, 2, 4, 6, 7, 8],
			"zoom": 0.68,
			"pose": {"skeleton": "hover", "aberration_tier": 0, "heat": 0.75},
			"shader": {"rim_ink": 0.5},
		},
		{
			"title": "03 · 悬浮圣骸 · 母巢+耳冠+蛙足(飞行前倾)",
			"line1": "walk=1.0 整体前倾 + 双腿后曳 · 恢复母巢触须/卵",
			"line2": "撞锤 + 触手 + 母巢 + 耳冠 + 腐翼 + 蛙足",
			"tag": "hover · flight lean + brood",
			"parts": [11, 3, 5, 51, 24, 9],
			"zoom": 0.68,
			"pose": {"skeleton": "hover", "aberration_tier": 0, "walk": 1.0, "eggs": 4, "pressure": 0.3},
			"shader": {"rim_ink": 0.5},
		},
		{
			"title": "04 · 悬浮圣骸 · 异化 2 阶",
			"line1": "0 阶无强贴红肉接缝 · 2 阶启用圣骸系畸变叠层",
			"line2": "肉钻 + 锯盾 + 锅炉 + 复眼 + 蜂巢 + 撞桩",
			"tag": "hover · aberration tier 2",
			"parts": [0, 2, 4, 6, 7, 8],
			"zoom": 0.68,
			"pose": {"skeleton": "hover", "aberration_tier": 2, "pressure": 0.65},
			"shader": {"rim_ink": 0.6},
		},
	]
	var holder := Node2D.new()
	var bg = Stage._Backdrop.new()
	bg.header_title = "《圣骸深潜》「悬浮圣骸 (hover)」新方案实机对照"
	bg.header_sub = "圣骨躯干 hover_chassis + 浮空悬垂双腿（0 新图）：统一并入主干管线、根治下肢倒插、修正图层与头盔光环位置"
	bg.cards = cfgs
	holder.add_child(bg)
	for i in cfgs.size():
		var cfg: Dictionary = cfgs[i]
		var rig := AberrationRig.new(Vector2i(720, 760), Vector2(360.0, 620.0))
		rig.position = Vector2(200.0 + float(i) * 400.0, 718.0)
		holder.add_child(rig)
		rig.configure(cfg.parts, float(cfg.zoom), 1.35 + float(i) * 0.45, Vector2(240.0, -260.0), cfg.pose, {}, cfg.shader)
	root.add_child(holder)
	await _capture(holder, "res://build/hover-preview.png")
	holder.queue_free()
	await process_frame

func _render_hover_combat():
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	var st = reef.store
	st.data.boss_wins = 4
	st.data.bell_unlocked = true
	st.data.furnace_unlocked = true
	st.data.spire_unlocked = true
	st.data.dive_zone = "spire"
	st.data.sockets = [8, 8, 8, 8, 8, 8]
	st.data.unlocked_skeletons = ["humanoid", "crawler", "hover"]
	_equip(st, [0, 2, 4, 6, 7, 9])
	st.switch_skeleton("hover")
	st.data.aberration_tier = 0
	st.data.gene_seeds = {"frame": "", "dermal": "", "gland": ""}
	reef.trip = {
		"zone": "spire", "phase": "fight", "room": "G",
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
	await _capture(reef, "res://build/hover-reef-combat.png")
	reef.queue_free()
	await process_frame

func _run():
	root.size = Vector2i(1600, 900)
	await _render_hover_sheet()
	await _render_hover_combat()
	quit(0)
