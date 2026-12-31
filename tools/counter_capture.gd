extends "res://tools/sword_capture.gd"
const W=Circuit.ArmWeapons
const CASES={"breach":["cleaver","gun"],"bash":["aegis"],"fan":["swords","aegis"],"focus":["swords","aegis","gun"]}

func record(out:String,id:String,log_file:FileAccess):
	var lab=Lab.new("",false)
	if id=="focus":lab.equip(lab.add_organ(32))
	for k in CASES[id].size():
		var slot:int=[0,1,4][k]
		var weapon:String=CASES[id][k]
		verify(lab.equip_to_slot(lab.add_organ([10,22,38][k]),slot),"arm")
		lab.data.weapon_rack[weapon]={"quality":"gold","level":10,"picks":{}}
		verify(lab.set_weapon(slot,weapon),"equip")
		var branch:="a" if (id=="fan" and k==0) or (id=="breach" and k==1) else "b"
		verify(lab.choose_weapon_evolution(weapon,10,branch),"mastery")
	room.training=1 if id in ["breach","bash"] else 3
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
	if id=="breach":d.targets[0].shell=10
	if id=="focus":d.targets[2].shell=3
	var state=d.mastery.traits
	var counter=state.counter
	var seen:={}
	var peak:=0
	var aim:=[]
	for tick in 270:
		while d.clock<tick:d.tick()
		if tick==0:W.fire(d,0 if id in ["breach","bash"] else 1)
		if id=="breach" and tick==105:W.fire(d,1)
		if id=="focus" and tick==66:W.fire(d,4)
		if id!="breach" and tick in [30,82,133,172]:
			d.dummy=false
			d.take_player_damage(8. if tick==172 else 4.)
			d.dummy=true
		if not counter.shots.is_empty() and aim.is_empty():
			for shot in counter.shots:aim.append(shot.target)
		var charge:=0
		for a in d.mastery.timed:
			if a.snapshot.weapon=="aegis" and not a.get("reformed",false):charge=counter.count(a)
		peak=maxi(peak,charge)
		for e in state.flashes:
			if e.has("reaction") and not seen.has(e.reaction):seen[e.reaction]=tick
		var f:=roundi(tick*.30)
		if roundi(f*100./30.)!=tick:continue
		room.time=1.+d.clock*.01
		room.queue_redraw()
		await RenderingServer.frame_post_draw
		var key:=id+"_%04d"%tick
		var img:=root.get_texture().get_image().get_region(Rect2i(96,64,1504,640))
		verify(img.save_jpg(out+"/"+key+".jpg",.96)==OK,key)
		log_file.store_line(str(key," ",charge," ",counter.gaps.size()," ",counter.shots.size()," ",d.hits," ",d.ward," ",d.targets[-1].shell))
	print(id," ",seen," charge=",peak," targets=",aim," damage=",d.slot_dmg)
	verify(seen.has({"breach":"exploit","bash":"bash","fan":"pierce","focus":"exploit"}[id]),id)
	if id=="fan":verify(aim==[0,1,2],"fan")
	if id=="focus":verify(aim==[2,2,2],"focus")
	if id=="bash":verify(aim==[0],"bash")

func run():
	var args:=OS.get_cmdline_user_args()
	var out:="res://build/counter_"+args[0]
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
	print("COUNTER_CAPTURE failures=",failures)
	quit(int(failures>0))
