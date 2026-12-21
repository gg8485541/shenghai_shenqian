extends SceneTree
# 渲染 Phase C1.5 四张核心实机截图：
# 1. build/c15-hub-corridor.png（可走动阳光温室基地长廊 + 巨骸脓球主角）
# 2. build/c15-glass-gallery.png（6 座立式透明玻璃培养舱全景）
# 3. build/c15-gene-seeds.png（基因种子实时体态改造预览）
# 4. build/c15-combat-5enemies.png（5 怪多技能同屏实战 + 分段韧性与独立蓄力条）

const Lab = preload("res://lab_data.gd")
const Circuit = preload("res://circuit.gd")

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
	st.data.bell_wins = 1
	st.data.bell_unlocked = true
	st.data.nutrition = 95
	st.data.genes = {"0": true, "1": true, "2": true, "3": true}
	st.data.sockets = [5, 5, 3, 2, 3, 2]
	var u_drill := st.add_organ(0, "purple", "twin", "boss")
	var u_shield := st.add_organ(2, "purple", "hunger", "boss")
	var u_sickle := st.add_organ(1, "blue", "regrowth", "drop", "brass_order")
	var u_tent := st.add_organ(3, "blue", "", "drop")
	var u_brood := st.add_organ(5, "purple", "", "drop")
	var u_frog := st.add_organ(9, "blue", "", "drop")
	st.start_culture("drill_stomach", {"id": "crab_shell", "strength": "bold"}, "burn", 777, "fine")
	st.advance_culture("c15_demo_1", 120, true)

	# 收藏 5 具不同基因种子体型的作品入玻璃舱（留 06 舱为空舱展示对比）
	# 01 舱：常规深潜灼烧体
	st.equip(u_drill)
	st.equip(u_shield)
	st.data.gene_seeds = {"frame": "", "dermal": "", "gland": ""}
	st.collect_work(0, -1, false)
	# 02 舱：巨骸骨化 ×1.22 + 黑铁神经甲壳（战锤重装巨人）
	st.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_black_carapace", "gland": ""}
	st.collect_work(1, -1, false)
	# 03 舱：巨骸骨化 ×1.22 + 腐殖脓球囊（背后 4 颗搏动脓球）
	st.equip(u_sickle)
	st.equip(u_tent)
	st.equip(u_brood)
	st.equip(u_frog)
	st.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_pustule_sac", "gland": ""}
	st.collect_work(2, -1, false)
	# 04 舱：节肢修长骨 + 腐殖脓球囊
	st.data.gene_seeds = {"frame": "seed_chitin_limb", "dermal": "seed_pustule_sac", "gland": ""}
	st.collect_work(3, -1, false)
	# 05 舱：节肢修长骨 + 黑铁甲壳
	st.equip(u_drill)
	st.equip(u_shield)
	st.data.gene_seeds = {"frame": "seed_chitin_limb", "dermal": "seed_black_carapace", "gland": ""}
	st.collect_work(4, -1, false)

	# 恢复当前主角为 巨骸骨化 + 腐殖脓球囊（最具视觉冲击）
	st.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_pustule_sac", "gland": ""}
	labscene.time = 2.4

	# 截图 1：6 座立式透明玻璃培养舱全景
	labscene.tab = "gallery"
	labscene.gallery_focus = 2
	labscene.queue_redraw()
	await _capture("res://build/c15-glass-gallery.png")

	# 截图 2：可走动立体基地长廊（站在展馆与手术台交界处，正在迈步行走）
	labscene.tab = "hub"
	labscene.hub_x = 960.0
	labscene.hub_cam_x = 180.0
	labscene.hub_facing = 1
	labscene.hub_moving = true
	labscene.hub_stride = 1.0
	labscene.hub_walk_phase = 1.1
	labscene.queue_redraw()
	await _capture("res://build/c15-hub-corridor.png")

	# 截图 3：基因种子手术台实时改造画面
	labscene.tab = "seeds"
	labscene.queue_redraw()
	await _capture("res://build/c15-gene-seeds.png")

	labscene.queue_free()
	await process_frame

	# 截图 4：5 怪多技能同屏实战（骨钟工坊加压精英房 G）
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 2
	reef.store.data.bell_unlocked = true
	reef.store.data.dive_zone = "bell"
	reef.store.data.gene_seeds = {"frame": "seed_ossmodula", "dermal": "seed_pustule_sac", "gland": ""}
	reef.trip = {"zone": "bell", "phase": "fight", "room": "G", "hp": 130, "ward": 20, "cool": [], "charge": 40, "depth": 2, "path": "B", "visited": "ABDE", "side": 4, "log": [], "amount": 0, "points": 30, "seed": 42, "route": 0, "goal": -1, "stop": "", "wins": 0}
	reef.journey.r = reef.trip
	reef.fight()
	for _k in 560:
		reef.time += 0.01
		reef._advance_visuals(0.01)
		reef.d.tick()
		if reef.d.over():
			break
	reef.queue_redraw()
	await _capture("res://build/c15-combat-5enemies.png")
	reef.queue_free()
	await process_frame
	print("Phase C1.5 screenshots generated.")
	quit(0)
