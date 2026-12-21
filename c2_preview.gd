extends SceneTree
# 渲染 Phase C2 两张核心实机截图：
# 1. build/c2-heart-slot.png（基因手术台心脏槽 + 新基因种子实时体态 + Ⅲ炼血熔炉入口）
# 2. build/c2-furnace-boss.png（三层炼血熔炉首领「泵房圣母」实战：沸血地池 + 异化再生芽 + 狂怒/熔岩裂皮/咀嚼肩嘴）

const Lab = preload("res://lab_data.gd")

func _init():
	run.call_deferred()

func _capture(path: String):
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(path) != OK:
		push_error("无法保存截图 " + path)
		quit(1)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.size = Vector2i(2560, 1440)
	var labscene = load("res://lab.tscn").instantiate()
	root.add_child(labscene)
	labscene.set_process(false)
	labscene.sound.muted = true
	var st: Lab = labscene.lab
	st.data.boss_wins = 2
	st.data.bell_wins = 2
	st.data.bell_unlocked = true
	st.data.furnace_unlocked = true
	st.data.furnace_wins = 1
	st.data.dive_zone = "furnace"
	st.data.genes = {"0": true, "1": true, "2": true, "3": true}
	st.data.sockets = [8, 8, 5, 5, 5, 5]
	st.data.heart = "heart_frenzy"
	st.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_magma_hide", "gland": "seed_shoulder_maw"}
	labscene.time = 2.6
	labscene.tab = "seeds"
	labscene.seed_view = "hearts"
	labscene.queue_redraw()
	await _capture("res://build/c2-heart-slot.png")
	labscene.queue_free()
	await process_frame

	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 2
	reef.store.data.bell_wins = 2
	reef.store.data.bell_unlocked = true
	reef.store.data.furnace_unlocked = true
	reef.store.data.dive_zone = "furnace"
	reef.store.data.heart = "heart_frenzy"
	reef.store.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_magma_hide", "gland": "seed_shoulder_maw"}
	reef.trip = {"zone": "furnace", "phase": "fight", "room": "H", "hp": 115, "ward": 25, "cool": [], "charge": 65, "depth": 1, "path": "B", "visited": "ABDE", "side": 4, "log": [], "amount": 0, "points": 30, "seed": 42, "route": 0, "goal": -1, "stop": "", "wins": 0}
	reef.journey.r = reef.trip
	reef.fight()
	# 模拟推进并触发异化再生芽与狂怒/血咒状态，直观展示三层首领机制
	for _k in 360:
		reef.time += 0.01
		reef._advance_visuals(0.01)
		reef.d.tick()
		if reef.d.over():
			break
	if not reef.d.boss_bud_active:
		if 4 not in reef.d.torn:
			reef.d.torn.append(4)
		reef.d.boss_bud_active = true
		reef.d.boss_bud_shell = 32
	reef.d.add_frenzy(4)
	reef.d.apply_status(0, "brand_hex", 1, 350)
	reef.d.targets[0].brand_hex = 48.0
	reef.queue_redraw()
	await _capture("res://build/c2-furnace-boss.png")
	reef.queue_free()
	await process_frame
	print("Phase C2 screenshots generated.")
	quit(0)
