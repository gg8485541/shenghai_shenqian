extends SceneTree
var stage
func _init():
	record.call_deferred()

func snap(tag):
	await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.resize(960,540)
	img.save_png("res://build/reef-"+tag+".png")

func record():
	stage=load("res://reef.tscn").instantiate()
	root.add_child(stage)
	stage.store.data.boss_wins=1
	stage.store.put_growth(stage.store.add_organ(0))
	stage.store.equip(1)
	stage.store.collect_work(0)
	stage.set_process(false)
	await snap("start")
	for key in ["A","B","D","E","H"]:
		stage.act(key)
		for i in 2500:
			stage._process(.05)
			if i==52:await snap(key)
			if stage.page!="fight":break
		print(key,stage.page)
		await snap(stage.page)
	stage.act("kit")
	await snap("kit")
	stage.queue_free()
	for trial in 3:
		set_meta("reef_demo",trial)
		stage=load("res://reef.tscn").instantiate()
		root.add_child(stage)
		stage.set_process(false)
		for i in 500:
			stage._process(.05)
			if i==201:await snap("trial"+str(trial))
			if stage.page=="demo":break
		print("Demo ",trial," ",stage.page)
		stage.queue_free()
	stage=load("res://lab.tscn").instantiate()
	root.add_child(stage)
	stage.lab.data.genes={"0":true,"1":true,"2":true}
	stage.tab="hybrid"
	await snap("lab")
	stage.tab="gallery"
	await snap("gallery")
	quit()
