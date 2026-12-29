extends "res://tools/vfx_lab/gun.gd"

# One off-hand and two main arms, including the fission arm in the back socket.
const GROUPS=[
	[CASES[4],TRIO[11],PAIR[11]],
	[PAIR[6],TRIO[18],TRIO[6]],
	[CASES[4],TRIO[11],PAIR[11]],
	[PAIR[6],TRIO[18],TRIO[6]]
]

func start():
	var args=OS.get_cmdline_user_args()
	var live=args.has("live")
	if live:args.remove_at(args.find("live"))
	var out:FileAccess
	if args.size():
		out=FileAccess.open(args[0],FileAccess.WRITE)
		if not out:
			quit(1)
			return
	Engine.max_fps=0 if out else 60
	for group in (2 if live else GROUPS.size()):
		var r=fixture(false)
		var d=r.d
		r.parts=[0,2,4,6,0,8]
		d.ids=r.parts.duplicate()
		d.effects={}
		d.locked_slots.clear()
		d.targets[1].shield=60
		d.targets[1].shield_end=500
		d.targets[2].shell=0
		d.targets[2].faction_variant="wild"
		d.player_statuses.burn=3
		d.next_hit=500
		var low:=group>=2
		r.debris_on=not low
		r.mild_gore=low
		var names:=[]
		for i in 3:
			var slot:int=[0,1,4][i]
			var row:Array=GROUPS[group][i]
			var id:String=row[5] if row.size()>5 else "gun"
			names.append(W.LIST[id][1])
			d.effects[slot]={"part":d.ids[slot],"weapon":id,"weapon_level":15,"weapon_quality":"gold","weapon_picks":{"3":row[1],"5":row[2],"10":row[3]},"instinct":""}
			d.weapon_ready[slot]=0
			d.mastery.progress[str(slot)+":"+id]={"count":3 if id=="aegis" else 2,"ready":0}
		if live:
			d.next_hit=350
			for slot in d.effects:
				d.effects[slot].innate=""
				d.effects[slot].branch=""
				d.effects[slot].branch5=""
				d.effects[slot].tier=0
		var label=Label.new()
		var font=SystemFont.new()
		font.font_names=PackedStringArray(["Microsoft YaHei"])
		font.font_weight=650
		label.add_theme_font_override("font",font)
		label.add_theme_font_size_override("font_size",22)
		label.add_theme_color_override("font_color",Color("85ede0") if low else Color("ffe0a6"))
		var bg=StyleBoxFlat.new()
		bg.bg_color=Color("100e10ee")
		bg.set_content_margin_all(11)
		label.add_theme_stylebox_override("normal",bg)
		label.position=Vector2(42,132)
		label.text=("实战" if live else ("预警 · 关碎片" if low else "三臂齐发"))+"    /    "+"  ·  ".join(names)
		r.add_child(label)
		var warnings:=0
		var peak:=0
		for frame in (360 if live else 216):
			r.time+=1.0/60
			r._advance_visuals(1.0/60)
			r.moments.advance(1.0/60)
			while d.clock<roundi((frame+1)*100.0/60):
				if live:
					if d.over():break
					r.step_model()
					continue
				d.clock+=1
				if low:
					d.next_hit=81 if d.clock<81 else 500
				if d.clock==28:
					for slot in [0,1,4]:W.fire(d,slot)
					if d.mastery.serial!=3:
						push_error("Invalid fixture")
						quit(1)
						return
				d.impacts()
				d.sync_ward()
			for idx in range(r.skill_vfx.size()-1,-1,-1):
				var fx=r.skill_vfx[idx]
				if r.time>fx.t0+fx.dur+0.12:r.skill_vfx.remove_at(idx)
			while true:
				r.paused=false
				r.queue_redraw()
				await RenderingServer.frame_post_draw
				if not r.paused:break
			if r.warning_priority:warnings+=1
			peak=maxi(peak,d.flights.size())
			if not r.camera.is_zero_approx():
				quit(1)
				return
			if out:
				var img=root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				out.store_buffer(img.get_data())
		print(names," peak=",peak," warnings=",warnings," actions=",d.mastery.serial," ticks=",d.clock)
		r.queue_free()
		await process_frame
	if out:out.close()
	quit()
