extends SceneTree
# 渲染蛛皇母机拆件与「震囊落虱」虫群实机截图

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
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 2
	reef.store.data.bell_wins = 2
	reef.store.data.bell_unlocked = true
	reef.store.data.furnace_unlocked = true
	reef.store.data.dive_zone = "furnace"
	reef.trip = {"zone": "furnace", "phase": "fight", "room": "C", "hp": 100, "ward": 16, "cool": [], "charge": 40, "depth": 1, "path": "B", "visited": "AB", "side": 4, "log": [], "reward_log": [], "amount": 0, "points": 10, "seed": 4100, "route": 0, "goal": -1, "stop": "", "wins": 0, "attempt": 1, "settled_rooms": [], "claimed_contracts": []}
	reef.journey.r = reef.trip
	reef.fight()
	reef.time = 1.6
	var sp := -1
	for i in reef.d.targets.size():
		reef.d.targets[i].atk_cd = 99999
		reef.d.targets[i].sk_cd = 99999
		reef.d.targets[i].rate_acc = 0
		if reef.d.creatures[i] == 2:
			sp = i
	if sp >= 0:
		reef.d._start_windup(sp, 200, "spider_swarm", "震囊落虱")
		for _k in 295:
			reef.d.clock += 1
			reef.d.enemy_step()
	reef.queue_redraw()
	await _capture("res://build/spider-swarm-preview.png")
	reef.queue_free()
	await process_frame
	print("Spider swarm preview generated.")
	quit(0)
