extends "res://tools/sword_capture.gd"
const W=Circuit.ArmWeapons
const CASES={"gun":"cleaver","volley":"hunt","venom":"seasons","aegis":"swords"}

func record(out:String,id:String,log_file:FileAccess):
	var lab=Lab.new("",false)
	for slot in [0,1]:
		var weapon:String=id if slot==1 else CASES[id]
		verify(lab.equip_to_slot(lab.add_organ(10 if slot==0 else 22),slot),"arm")
		lab.data.weapon_rack[weapon]={"quality":"gold","level":10,"picks":{}}
		verify(lab.set_weapon(slot,weapon),"equip")
		verify(lab.choose_weapon_evolution(weapon,10,"b" if slot==0 else "a"),"mastery")
	room.training=3 if id=="volley" else 1
	room.use_loadout(lab)
	room.reset()
	room.body_install.advance(3.)
	room.shake_on=false
	room.paused=false
	room.sound.muted=true
	var d=room.d
	for u in d.targets:
		u.hp=10000
		u.maximum=10000
		u.shell=500
		u.max_shell=500
		u.shell_dr=0.
	for i in 6:d.cd[i]=5000
	if id=="venom":d.hp=d.max_hp-25
	if id=="volley":d.targets[1].hp=6000
	var state=d.mastery.traits
	for k in {"gun":2,"volley":0,"venom":1,"aegis":0}[id]:
		W.fire(d,0)
		while d.clock<d.weapon_ready[0]:d.tick()
	var start:int=d.clock
	var opened:=-1
	var paid:=-1
	for tick in (498 if id=="aegis" else 300):
		while d.clock<start+tick:d.tick()
		if tick==(80 if id=="volley" else 0):W.fire(d,0)
		if tick=={"gun":116,"volley":0,"venom":140,"aegis":359}[id]:W.fire(d,1)
		if id=="aegis":
			if tick==102:d.hit(0,28,0)
			if tick==410:
				d.dummy=false
				d.take_player_damage(45.)
				d.dummy=true
			if tick>110 and tick<310:continue
		if state.links.has(id) and opened<0:opened=tick
		for e in state.flashes:
			if e.get("paired",false) and paid<0:paid=tick
		var f:=roundi(tick*.30)
		if roundi(f*100./30.)!=tick:continue
		room.time=1.+d.clock*.01
		room.queue_redraw()
		await RenderingServer.frame_post_draw
		var key:=id+"_%04d"%tick
		var img:=root.get_texture().get_image().get_region(Rect2i(96,64,1504,640))
		verify(img.save_jpg(out+"/"+key+".jpg",.96)==OK,key)
		log_file.store_line(str(key," ",opened," ",paid," ",d.hp," ",d.ward," ",d.targets[0].shell))
	print(id," open=",opened," paid=",paid)
	verify(opened>=0 and paid>opened,id)
	if id=="volley":
		var ui=load("res://lab.tscn").instantiate()
		root.add_child(ui)
		ui.set_process(false)
		ui.lab=lab
		ui.pick=lab.slot_uid(0,0)
		ui.run_action("tab_weapons")
		ui.run_action("weapon_evolve")
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+"/workshop.png")
		ui.queue_free()
		await process_frame
func run():
	var args:=OS.get_cmdline_user_args()
	var out:="res://build/duo_"+args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	room=CleanRoom.new()
	root.add_child(room)
	room.set_process(false)
	room.practice_session=true
	room.dev_enabled=false
	var log_file:=FileAccess.open(out+"/frames.txt",FileAccess.WRITE)
	for id in CASES:await record(out,id,log_file)
	log_file.close()
	root.get_node("AudioHub").stop_bgm(0.)
	room.sound.stop_all()
	room.queue_free()
	await create_timer(.3).timeout
	print("DUO_CAPTURE failures=",failures)
	quit(int(failures>0))
