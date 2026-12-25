extends SceneTree
# 虫腹多足体型在真实 reef.tscn 战斗与 lab.tscn 中的实机截图
# build/crawler-reef-combat.png / build/crawler-lab-hero.png

func _init():
	call_deferred("_run")

func _capture(node: Node, path: String):
	for _k in 5:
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

func _run():
	root.size = Vector2i(1600, 900)
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.sound.muted = true
	var st = reef.store
	st.data.boss_wins = 4
	st.data.furnace_unlocked = true
	st.data.dive_zone = "furnace"
	st.data.sockets = [8, 8, 8, 8, 8, 8]
	st.data.unlocked_skeletons = ["humanoid", "crawler", "hover"]
	_equip(st, [0, 2, 4, 6, 7, 9])
	st.switch_skeleton("crawler")
	st.data.aberration_tier = 0
	st.data.gene_seeds = {"frame": "", "dermal": "", "gland": ""}
	reef.trip = {
		"zone": "furnace", "phase": "fight", "room": "G",
		"hp": 96, "ward": 24, "cool": [], "charge": 60,
		"depth": 1, "path": "B", "visited": "ABDE", "side": 4,
		"log": [], "amount": 0, "points": 30, "seed": 42,
		"route": 0, "goal": -1, "stop": "", "wins": 0,
		"mutations": [],
	}
	reef.journey.r = reef.trip
	reef.fight()
	for _k in 90:
		reef.time += 0.01
		reef._advance_visuals(0.01)
		reef.d.tick()
		if reef.d.over():
			break
	await _capture(reef, "res://build/crawler-reef-combat.png")
	reef.queue_free()
	await process_frame
	quit(0)
