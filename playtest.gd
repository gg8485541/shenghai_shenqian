extends SceneTree
var failures=0
func _init():
	run.call_deferred()
func verify(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures+=1
func run():
	var a=load("res://arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.muted=true
	for route in ["manual","shield","skip","bonus","miss","low"]:
		a.last_aim=-1
		a.life=4 if route=="low" else 40
		a.automatic=route not in ["skip","manual"]
		a.reset()
		if route=="shield" or route=="skip":a.command("1")
		for step in 1800:
			a.update_game(1.0/60)
			if a.d.clock==650 and route=="manual" and not a.d.used:a.command("action")
			if a.d.window and route=="bonus":a.command("action")
			if a.d.over():break
		var state=[a.d.clock,a.d.hp,a.d.armor]
		var expected={"manual":[1300,36,0],"shield":[1700,40,8],"skip":[2000,14,0],"bonus":[1200,40,0],"miss":[1300,36,0],"low":[1700,4,8]}
		verify(state==expected[route],[route,state])
		print(route,": ",state)
	a.queue_free()
	await process_frame
	quit(failures)
