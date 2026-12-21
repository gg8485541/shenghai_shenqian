extends SceneTree
# 渲染选项 C 三张实机截图，用于人工核对拆件支点、层级、遮缝与预警可读性

func _init():
	run.call_deferred()

func _capture(path: String):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(path) != OK:
		push_error("无法保存截图 " + path)
		quit(1)

func _setup_reef(zone: String, room: String, depth: int, path_k: String):
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 2
	reef.store.data.bell_wins = 2
	reef.store.data.bell_unlocked = true
	reef.store.data.furnace_unlocked = true
	reef.store.data.dive_zone = zone
	reef.trip = {"zone": zone, "phase": "fight", "room": room, "hp": 100, "ward": 16, "cool": [], "charge": 40, "depth": depth, "path": path_k, "visited": "AB", "side": 4, "log": [], "reward_log": [], "amount": 0, "points": 10, "seed": 2026, "route": 0, "goal": -1, "stop": "", "wins": 0, "attempt": 1, "settled_rooms": [], "claimed_contracts": []}
	reef.journey.r = reef.trip
	reef.fight()
	reef.time = 1.2
	return reef

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.size = Vector2i(1600, 900)

	# 1. 切片 3A：加压肉渠 F 房（修会蜂巢蟹 vs 原生清理蟹）
	var r1 = _setup_reef("reef", "F", 2, "B")
	r1.d._start_windup(0, 190, "hive_volley", "六联微弹齐射")
	r1.queue_redraw()
	await _capture("res://build/option-c-reef-hive.png")
	r1.queue_free()
	await process_frame

	# 2. 切片 3B：炼血熔炉 B 房（沸血猎犬 + 血电哨兵 + 并发预警）
	var r2 = _setup_reef("furnace", "B", 1, "B")
	r2.d._start_windup(0, 170, "hound_bite", "撕喉狂咬")
	r2.d._start_windup(1, 190, "arc_blade", "高压血弧")
	r2.queue_redraw()
	await _capture("res://build/option-c-furnace-squad.png")
	r2.queue_free()
	await process_frame

	# 3. 切片 3B：泵房圣母融合肩颚 + 首领猩红读条
	var r3 = _setup_reef("furnace", "H", 1, "B")
	r3.d.targets[0].hp = int(r3.d.targets[0].maximum * 0.48)
	r3.d._step_boss_mechanics()
	r3.d.matron_wait_cd = 1
	r3.d.targets[0].atk_cd = 999; r3.d.targets[0].sk_cd = 999; r3.d.targets[0].sk2_cd = 999; r3.d.targets[0].rate_acc = 0
	r3.d.targets[1].atk_cd = 999; r3.d.targets[1].sk_cd = 999; r3.d.targets[1].rate_acc = 0
	r3.d.enemy_step()
	r3.d.matron_grab_tick = 1
	r3.d.enemy_step()
	r3.d._start_windup(0, 180, "matron_shoulder_bite", "肩颚追咬")
	r3.queue_redraw()
	await _capture("res://build/option-c-matron-fused.png")
	r3.queue_free()
	await process_frame
	# 4. 2 前 3 后五席错开阵型实测（参考 squad.html）
	var r4 = _setup_reef("furnace", "G", 1, "B")
	r4.d._summon_ally(2, "追加蛛皇") # 变为 5 席（2 前 3 后）
	r4.d.targets[4].summon = false
	r4.d.targets[1].limbs[0].grafted = true
	r4.d.targets[1].faction_variant = "bone_court"
	r4.d.targets[1].limbs[0].faction_variant = "bone_court"
	r4.d._start_windup(3, 190, "pump_curse", "血咒献祭")
	r4.d._start_windup(0, 170, "hound_bite", "撕喉狂咬")
	r4.d._start_windup(1, 210, "arc_blade", "高压血弧")
	r4.queue_redraw()
	await _capture("res://build/option-c-squad5.png")
	r4.queue_free()
	await process_frame
	print("Option C screenshots generated.")
	quit(0)
