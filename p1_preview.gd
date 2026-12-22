extends SceneTree
# 生成 10 号 P1 三张关键实机截图：工坊共鸣徽章 / 战斗共鸣徽章 / 深渊代谢畸变 2+1 三选一

func _init():
	run.call_deferred()

func _capture(path: String):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(path) != OK:
		push_error("无法保存截图 " + path)
		quit(1)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.size = Vector2i(1600, 900)

	# 1. 工坊手术台共鸣徽章条
	var lab_n = load("res://lab.tscn").instantiate()
	lab_n.lab.persistent = false
	lab_n.lab.data.lab_unlocked = true
	lab_n.lab.data.boss_wins = 2
	lab_n.lab.data.bell_unlocked = true
	lab_n.lab.data.furnace_unlocked = true
	lab_n.lab.data.nutrition = 40
	lab_n.lab.add_organ(0, "blue", "payback", "drop", "brass_order")
	lab_n.lab.add_organ(2, "blue", "shatter_ward", "drop", "bone_court")
	lab_n.lab.add_organ(4, "white", "", "drop", "wild")
	lab_n.lab.add_organ(9, "blue", "", "drop", "rot_garden")
	for o in lab_n.lab.data.organs:
		lab_n.lab.equip(int(o.uid))
	lab_n.tab = "bag"
	root.add_child(lab_n)
	lab_n.set_process(false)
	lab_n.queue_redraw()
	await _capture("res://build/p1-lab-resonance.png")
	lab_n.queue_free()
	await process_frame

	# 2. 熔炉战斗激活共鸣徽章 + 触发脉冲计数
	var reef_f = load("res://reef.tscn").instantiate()
	root.add_child(reef_f)
	reef_f.set_process(false)
	reef_f.sound.muted = true
	reef_f.store.data.boss_wins = 2
	reef_f.store.data.bell_wins = 2
	reef_f.store.data.bell_unlocked = true
	reef_f.store.data.furnace_unlocked = true
	reef_f.store.data.dive_zone = "furnace"
	reef_f.trip = {"zone": "furnace", "phase": "fight", "room": "C", "hp": 86, "ward": 18, "cool": [], "charge": 45, "depth": 1, "path": "B", "visited": "AB", "side": 4, "log": [], "reward_log": [], "amount": 0, "points": 10, "seed": 4100, "route": 0, "goal": -1, "stop": "", "wins": 0, "attempt": 1, "settled_rooms": [], "claimed_contracts": [], "mutations": ["mut_ember_spill", "mut_molt_reflex"], "pending_mutation_offer": [], "mutation_node": "", "resume_phase": "", "pending_continue": "", "claimed_nodes": []}
	reef_f.journey.r = reef_f.trip
	reef_f.fight()
	reef_f.time = 1.4
	reef_f.d._record_resonance("loop_boiler")
	reef_f.d._record_resonance("loop_ward")
	reef_f.d._record_resonance("sync_pair")
	reef_f.d.targets[0].burn = 3
	reef_f.d._start_windup(0, 170, "hound_bite", "撕喉狂咬")
	reef_f.queue_redraw()
	await _capture("res://build/p1-fight-resonance.png")
	reef_f.queue_free()
	await process_frame

	# 3. 深渊代谢畸变 2+1 三选一界面
	var reef_m = load("res://reef.tscn").instantiate()
	root.add_child(reef_m)
	reef_m.set_process(false)
	reef_m.sound.muted = true
	reef_m.store.data.boss_wins = 2
	reef_m.store.data.bell_unlocked = true
	reef_m.store.data.furnace_unlocked = true
	reef_m.store.data.dive_zone = "furnace"
	reef_m.trip = {"zone": "furnace", "phase": "mutate", "room": "G", "hp": 68, "ward": 0, "cool": [], "charge": 0, "depth": 1, "path": "B", "visited": "ABDG", "side": 4, "log": [], "reward_log": [], "amount": 0, "points": 40, "seed": 4200, "route": 0, "goal": -1, "stop": "", "wins": 0, "attempt": 1, "settled_rooms": [], "claimed_contracts": [], "mutations": ["mut_ember_spill"], "pending_mutation_offer": ["mut_blood_siphon", "mut_shell_shatter", "mut_pact_glass"], "mutation_node": "4200/furnace/1/G/after_elite", "resume_phase": "H", "pending_continue": "", "claimed_nodes": []}
	reef_m.journey.r = reef_m.trip
	reef_m.show_page("mutate")
	reef_m.queue_redraw()
	await _capture("res://build/p1-mutation-offer.png")
	reef_m.queue_free()
	await process_frame

	print("P1 preview screenshots generated.")
	quit(0)
