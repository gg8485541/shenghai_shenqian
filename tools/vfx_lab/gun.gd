extends SceneTree
const W=preload("res://arm_weapons.gd")
const CASES=[
	[0,"","","","原型  ·  三连发"],
	[3,"a","","","热铆钉  ·  首击点火"],
	[5,"a","b","","五联穿甲簇  ·  五连发"],
	[10,"a","a","a","转轮连射  ·  六发与跳弹"],
	[15,"a","a","a","过载转轮  ·  八发与充压"],
	[15,"a","b","a","过载转轮  ·  十发穿甲"],
	[10,"b","a","b","聚束钉枪  ·  双钉纵贯"],
	[15,"b","a","b","过载转轮  ·  主钉强化"]
]

const PAIR=[
	[0,"","","","横斩","cleaver"],
	[3,"a","","","横断筋膜","cleaver"],
	[5,"a","b","","裂地回锋","cleaver"],
	[10,"a","a","a","裂浪弧斩","cleaver"],
	[15,"b","b","a","深潜断头式 · 同排回锋","cleaver"],
	[10,"b","a","b","断骨重劈 · 穿盾三成","cleaver"],
	[15,"a","a","b","深潜断头式 · 重劈","cleaver"],
	[0,"","","","三目标齐射","volley"],
	[3,"a","","","鸦羽淬毒","volley"],
	[5,"a","a","","鸦群齐袭","volley"],
	[10,"b","a","a","鸦影箭雨","volley"],
	[15,"a","a","a","永夜鸦穹 · 双鸦追落","volley"],
	[10,"a","a","b","幽鸦连射 · 六箭","volley"],
	[15,"b","b","b","永夜鸦穹 · 穿盾重箭","volley"]
]

const TRIO=[
	[0,"","","","孢雾","venom"],[3,"b","","","孢衣再生","venom"],[5,"a","a","","孢爆连锁","venom"],
	[10,"a","b","a","孢囊寄主","venom"],[15,"b","a","a","菌群苏醒 · 扩散","venom"],
	[10,"b","b","b","母孢孵化","venom"],[15,"a","b","b","菌群苏醒 · 双噬","venom"],
	[0,"","","","三剑圣裁","swords"],[3,"a","","","起剑刻痕","swords"],[5,"b","b","","万剑分光","swords"],
	[10,"b","a","a","万剑巡阵","swords"],[15,"b","b","a","天剑归宗 · 十剑","swords"],
	[10,"b","a","b","裁决合剑","swords"],[15,"b","b","b","天剑归宗 · 合剑","swords"],
	[0,"","","","护膜净化","aegis"],[3,"a","","","洗礼回春","aegis"],[5,"a","a","","净焰裁决","aegis"],
	[10,"b","a","a","圣光护阵","aegis"],[15,"a","a","a","圣骸庇佑 · 双脉冲","aegis"],
	[10,"a","b","b","净秽圣印","aegis"],[15,"b","a","b","圣骸庇佑 · 满印反击","aegis"]
]

func _init():
	call_deferred("start")

func fixture(boss:=false):
	root.size=Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/vfx_lab"))
	var reef = load("res://reef.tscn").instantiate()
	root.add_child(reef)
	reef.set_process(false)
	reef.set_process_input(false)
	reef.set_process_unhandled_input(false)
	reef.sound.muted = true
	reef.store.data.boss_wins = 5
	reef.store.data.furnace_unlocked = true
	reef.store.data.dive_zone = "furnace"
	reef.trip = {
		"zone": "furnace", "phase": "fight", "room": "H" if boss else "F",
		"hp": 100, "ward": 20, "cool": [], "charge": 72,
		"depth": 2, "path": "B", "visited": "ABDE", "side": 4,
		"log": [], "amount": 0, "points": 40, "seed": 42,
		"route": 0, "goal": -1, "stop": "", "wins": 0,
	}
	reef.fight()
	reef.d.add_ward(20.0,"china_glaze",300,0.10,false)
	reef.time=2.0

	reef.shake_on=false
	reef.flash_on=false
	reef.parts=[0,2,4,6,7,8]
	reef.d.ids=reef.parts.duplicate()
	reef.d.manual_focus=true
	reef.d.focus=0
	for j in reef.d.targets.size():
		var u=reef.d.targets[j]
		u.hp=500
		u.maximum=500
		u.row=0 if j<2 else 1
	return reef

func start():
	var args=OS.get_cmdline_user_args()
	var out:FileAccess
	var relic=args.has("v4")
	if relic:args.remove_at(args.find("v4"))
	var polished=args.has("v3")
	if polished:args.remove_at(args.find("v3"))
	polished=polished or relic
	var trio=args.has("trio")
	if trio:args.remove_at(args.find("trio"))
	var boss=args.has("boss")
	if boss:args.remove_at(args.find("boss"))
	var pair=args.has("pair") or boss
	if args.has("pair"):args.remove_at(args.find("pair"))
	if args.size():out=FileAccess.open(args[0],FileAccess.WRITE)
	Engine.max_fps=0 if out else 60
	for row in (CASES+PAIR+TRIO if polished else (TRIO if trio else (PAIR if pair else CASES))):
		var id:String=row[5] if row.size()>5 else "gun"
		if relic and not (id=="swords" or (id=="venom" and row[3]=="b")):continue
		if polished:
			if row[0]!=15 or (id=="gun" and row[3]=="a" and row[2]=="b"):continue
			trio=id in ["venom","swords","aegis"]
			pair=id in ["cleaver","volley"]
		if boss and row[0]!=15:continue
		var r=fixture(boss)
		var d=r.d
		d.locked_slots.clear()
		var slot:=0 if pair or (trio and id!="aegis") else 1
		d.weapon_ready[slot]=0
		d.effects={slot:{"part":d.ids[slot],"weapon":id,"weapon_level":row[0],"weapon_quality":"gold","weapon_picks":{"3":row[1],"5":row[2],"10":row[3]},"instinct":""}}
		if boss:
			d.targets[0].shield=80
			d.targets[0].shield_end=1000
			r.mild_gore=true
		var label=Label.new()
		var font=SystemFont.new()
		font.font_names=PackedStringArray(["Microsoft YaHei"])
		font.font_weight=650
		label.add_theme_font_override("font",font)
		label.add_theme_font_size_override("font_size",26)
		label.add_theme_color_override("font_color",Color("ffd598"))
		var bg=StyleBoxFlat.new()
		bg.bg_color=Color("100e10ee")
		bg.set_content_margin_all(12)
		label.add_theme_stylebox_override("normal",bg)
		label.position=Vector2(42,132)
		label.text="%s   +%d%s    /    %s"%[W.LIST[id][1],row[0],row[3].to_upper(),row[4]]
		if boss:label.text+="  ·  2×"
		r.add_child(label)
		var key:=str(slot)+":"+id
		if row[0]==15:d.mastery.progress[key]={"count":3 if id=="aegis" or (id=="gun" and row[3]=="b") else 2,"ready":0}
		if id=="aegis":
			d.ward_ledger.clear()
			d.sync_ward()
			d.player_statuses.burn=4
			d.hp=78
			if row[0]==10 and row[3]=="b":d.mastery.progress[key]={"count":2,"ready":0}
		if id=="venom":
			d.targets[0].blight=1
			d.targets[0].blood=1
			if not boss and row[0]==15 and row[3]=="a":
				d.targets.append(d.targets[1].duplicate(true))
				d.creatures.append(d.creatures[1])
				d.targets[3].row=0
		var speed:=2 if boss else 1
		var frames:=108
		if trio and row[0]>=10:
			if id=="venom":frames=246 if row[3]=="a" else 211
			elif id=="aegis":frames=208
			else:frames=125
		if boss:frames=ceili(frames*0.5)+12 if trio else 70
		for frame in frames:
			r.time+=float(speed)/60
			r._advance_visuals(float(speed)/60)
			r.moments.advance(float(speed)/60)
			while d.clock<roundi((frame+1)*speed*100.0/60):
				d.clock+=1
				if d.clock==24:W.fire(d,slot)
				d.impacts()
			while true:
				r.paused=false
				r.queue_redraw()
				await RenderingServer.frame_post_draw
				if not r.paused:break
			if not r.camera.is_zero_approx() or (frame==(10 if boss else 20) and id!="aegis" and d.flights.is_empty()):
				printerr("camera or launch failed ",row,d.clock)
				quit(1)
				return
			if out:
				var img=root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				out.store_buffer(img.get_data())
			if not polished and not boss and not trio and frame==(31 if id=="volley" else (38 if id=="cleaver" and row[3]=="b" else (22 if id=="cleaver" else 32))):
				root.get_texture().get_image().save_png("res://build/vfx_lab/%s-%d%s%s.png"%[id,row[0],row[3],row[2]])
		print(row," done ",d.targets.size())
		r.queue_free()
		await process_frame
	if out:out.close()
	quit()
