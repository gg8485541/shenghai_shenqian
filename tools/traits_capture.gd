extends "res://tools/sword_capture.gd"
const W=Circuit.ArmWeapons
const CASES={
	"volley":["a",3,1,1400],
	"gun":["a",1,1,110],
	"cleaver":["b",1,3,114],
	"seasons":["b",1,2,120],
	"venom":["a",1,2,125],
	"aegis":["a",1,1,154],
	"swords":["b",1,1,401],
	"hunt":["b",3,1,105],
	"mix":["a",3,1,220]
}

func setup_case(id:String):
	var lab=Lab.new("",false)
	if id=="mix":lab.equip(lab.add_organ(32))
	for slot in ([0,1,4] if id=="mix" else [0]):
		var name_id:String={0:"volley",1:"gun",4:"seasons"}[slot] if id=="mix" else id
		var part:int={0:10,1:22,4:38}[slot]
		verify(lab.equip_to_slot(lab.add_organ(part),slot),"arm")
		lab.data.weapon_rack[name_id]={"quality":"gold","level":10,"picks":{}}
		verify(lab.set_weapon(slot,name_id),"equip")
		verify(lab.choose_weapon_evolution(name_id,10,CASES[id][0]),"mastery")
	room.training=CASES[id][1]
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
	if id=="hunt":d.targets[2].hp=9
	if id=="volley":d.targets[1].hp=6000
	d.pressure=12
	return lab

func record(out:String,id:String,log_file:FileAccess):
	var lab=setup_case(id)
	var d=room.d
	var state=d.mastery.traits
	var slots:=[0,1,4] if id=="mix" else [0]
	for k in range(CASES[id][2]-1):
		W.fire(d,0)
		while d.clock<d.weapon_ready[0]:d.tick()
	var start:int=d.clock
	var seen:={}
	var peak:=0
	for tick in CASES[id][3]:
		while d.clock<start+tick:d.tick()
		if tick==0 or (id=="volley" and tick in [250,500]):
			for slot in slots:W.fire(d,slot)
		if id=="aegis" and tick==68:
			d.dummy=false
			d.take_player_damage(27.)
			d.dummy=true
		if id=="swords" and tick==102:d.hit(0,28,0)
		for e in state.flashes:seen[e.kind]=true
		peak=maxi(peak,state.flock.size())
		if id=="swords" and tick>100 and tick<298:continue
		var f:=roundi(tick*.30)
		if roundi(f*100./30.)!=tick:continue
		room.time=1.+d.clock*.01
		room.queue_redraw()
		await RenderingServer.frame_post_draw
		var key:=id+"_%04d"%tick
		var img:=root.get_texture().get_image().get_region(Rect2i(96,64,1504,640))
		verify(img.save_jpg(out+"/"+key+".jpg",.96)==OK,key)
		log_file.store_line(str(key," ",d.slot_dmg," ",d.weapon_ready," ",d.hp," ",d.ward," ",d.pressure," ",state.flock.size()," ",state.marks.size()))
	verify(seen.has(id) if id!="mix" else seen.has("volley"),id+" missing trigger")
	if id=="volley":
		verify(peak==3 and state.flock.is_empty(),"three birds then expiry")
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
	print(id," peak=",peak," events=",seen," hp=",d.hp," damage=",d.slot_dmg)

func run():
	var args:=OS.get_cmdline_user_args()
	var out:="res://build/traits_"+args[0]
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
	print("TRAITS_CAPTURE failures=",failures)
	quit(int(failures>0))
