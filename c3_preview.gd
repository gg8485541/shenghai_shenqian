extends SceneTree
# 渲染 Phase C3 两张核心实机截图：
# 1. build/c3-endgame-seeds.png（7 颗心脏 + 12 枚基因种子手术台 + Ⅳ菌塔入口 + 多瞳/圣瓷体态）
# 2. build/c3-spire-boss.png（四层灵视菌塔首领「盲眼司祭」实战：孢雾神经潮汐 + 敌方特性角标 + 灵视菌芽 + 圣膏/拟态）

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
	st.data.boss_wins = 3
	st.data.bell_wins = 2
	st.data.bell_unlocked = true
	st.data.furnace_unlocked = true
	st.data.furnace_wins = 2
	st.data.spire_unlocked = true
	st.data.spire_wins = 1
	st.data.dive_zone = "spire"
	st.data.genes = {"0": true, "1": true, "2": true, "3": true}
	st.data.sockets = [10, 10, 8, 8, 8, 8]
	st.data.heart = "heart_mimic"
	st.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_sacred_porcelain", "gland": "seed_ocular_node"}
	labscene.time = 2.8
	labscene.tab = "seeds"
	labscene.seed_view = "hearts"
	labscene.seed_page = 1
	labscene.queue_redraw()
	await _capture("res://build/c3-endgame-seeds.png")
	labscene.queue_free()
	await process_frame

	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 3
	reef.store.data.bell_wins = 2
	reef.store.data.bell_unlocked = true
	reef.store.data.furnace_unlocked = true
	reef.store.data.furnace_wins = 2
	reef.store.data.spire_unlocked = true
	reef.store.data.dive_zone = "spire"
	reef.store.data.heart = "heart_mimic"
	reef.store.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_vent_spines", "gland": "seed_ocular_node"}
	reef.trip = {"zone": "spire", "phase": "fight", "room": "H", "hp": 122, "ward": 32, "cool": [], "charge": 72, "depth": 1, "path": "B", "visited": "ABDE", "side": 4, "log": [], "amount": 0, "points": 30, "seed": 42, "route": 0, "goal": -1, "stop": "", "wins": 0}
	reef.journey.r = reef.trip
	reef.fight()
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
		reef.d.boss_bud_shell = 24
	reef.d.mimic_stacks = 3
	reef.d.ichor_enabled = true
	reef.d.ichor = 44.0
	reef.d.tide_break_armed = true
	reef.queue_redraw()
	await _capture("res://build/c3-spire-boss.png")
	reef.queue_free()
	await process_frame
	print("Phase C3 screenshots generated.")
	quit(0)
