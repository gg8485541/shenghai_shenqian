extends SceneTree
var room
var failed=0
func _init():
	run.call_deferred()
func check(value,label):
	if not value:
		failed+=1
		printerr(label)
func snap(tab,name):
	room.run_action("tab_"+tab)
	await RenderingServer.frame_post_draw
	var keys=room.buttons.keys()
	for i in keys.size():
		for j in i:
			check(not room.buttons[keys[i]].intersects(room.buttons[keys[j]]),[name,keys[i],keys[j]])
	root.get_texture().get_image().save_png("res://build/lab-"+name+"-preview.png")
func run():
	room=load("res://lab.tscn").instantiate()
	root.add_child(room)
	if room.lab.persistent or room.plate==null or room.atlas==null:
		quit(1)
		return
	await snap("bag","empty")
	room.lab.record_boss(true,0)
	room.pick=1
	room.notice="\n".join(room.lab.data.report)
	await snap("bag","first")
	await snap("grow","gift")
	room.run_action("gift_return_rend")
	check(room.lab.data.sockets[0]==3,"gift")
	for i in 9:room.lab.record_boss(true,i%2)
	await snap("bag","bag")
	room.run_action("next")
	check(room.pick==6,"page")
	room.run_action("pick7")
	room.run_action("equip")
	check(room.lab.slot_uid(1,1)==7,"equip shield")
	await snap("bag","shield")
	room.run_action("hunt0")
	await snap("hunt","hunt")
	room.run_action("put")
	room.lab.grow(true)
	room.lab.grow(true)
	await snap("active","active")
	await snap("hybrid","hybrid")
	print("Lab UI failures: ",failed)
	quit(failed)
