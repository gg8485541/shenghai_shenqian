extends "res://tools/sword_capture.gd"
const W=Circuit.ArmWeapons
const CASES={"thermal":["seasons","b",1,157],"toxic":["seasons","a",1,164],"spread":["venom","a",3,435],"brood":["venom","b",3,374]}

func record(out:String,id:String,log_file:FileAccess):
	var lab=Lab.new("",false)
	var cfg:Array=CASES[id]
	var weapon:String=cfg[0]
	verify(lab.equip_to_slot(lab.add_organ(10),0),"arm")
	lab.data.weapon_rack[weapon]={"quality":"gold","level":10,"picks":{}}
	verify(lab.set_weapon(0,weapon),"equip")
	verify(lab.choose_weapon_evolution(weapon,10,cfg[1]),"mastery")
	room.training=cfg[2]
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
	if id=="thermal":
		W.fire(d,0)
		while d.clock<d.weapon_ready[0]:d.tick()
	if id in ["brood","spread"]:d.hp=d.max_hp-20
	if id=="brood":d.apply_status(0,"bleed",1)
	d.apply_status(0,"blight",3 if id in ["thermal","toxic"] else 2)
	var state=d.mastery.traits
	var start:int=d.clock
	var event:=-1
	W.fire(d,0)
	for tick in cfg[3]:
		while d.clock<start+tick:d.tick()
		for e in state.flashes:
			if e.get("reaction","")==id and event<0:event=tick
		var f:=roundi(tick*.30)
		if roundi(f*100./30.)!=tick:continue
		room.time=1.+d.clock*.01
		room.queue_redraw()
		await RenderingServer.frame_post_draw
		var key:=id+"_%04d"%tick
		var img:=root.get_texture().get_image().get_region(Rect2i(96,64,1504,640))
		verify(img.save_jpg(out+"/"+key+".jpg",.96)==OK,key)
		var u=d.targets[0]
		log_file.store_line(str(key," ",event," ",d.hp," ",u.shell," ",u.blight," ",u.get("frost",0)," ",u.burn," ",d.targets[-1].blight))
	print(id," event=",event," health=",d.hp," shell=",d.targets[0].shell)
	verify(event>=0,id)

func run():
	var args:=OS.get_cmdline_user_args()
	var out:="res://build/element_"+args[0]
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
	print("ELEMENT_CAPTURE failures=",failures)
	quit(int(failures>0))
