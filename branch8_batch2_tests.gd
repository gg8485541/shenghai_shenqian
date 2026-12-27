extends SceneTree

const Lab=preload("res://lab_data.gd")
const Registry=preload("res://organ_registry.gd")
const Circuit=preload("res://circuit.gd")
const Fight=preload("res://reef_fight.gd")
const FIRST=[0,1,2,3,4,5,6,7,8,9,28,29]
var checked:=0
var failed:=0

func check(ok:bool,label:String):
	checked+=1
	if not ok:
		failed+=1
		printerr("FAIL ",label)

func _init():
	call_deferred("run")

func setup(part:int,fx:Dictionary,slot:int):
	var parts:=Circuit.FIRE.duplicate()
	parts[slot]=part
	if part==32:parts[4]=11
	if slot==4 and Registry.slot_of(part)==0:parts[2]=32
	var d=Circuit.new(parts,true,true,0,0,true,{slot:fx})
	d.clock=200
	d.next_hit=240
	d.hp=38
	d.pressure=10
	d.eggs=2
	d.ichor_enabled=true
	d.player_statuses={"bleed":3,"blight":2}
	d.last_borrow_shape="single"
	d.targets.clear()
	for j in 4:
		var t=d.unit(450)
		t.hp=320
		t.row=j%2
		t.shell=100
		d.targets.append(t)
	return d

# 只比较战斗状态，不把分支编号、文本、统计日志或事件 ID 当作实效。
func probe(part:int,fx:Dictionary,slot:int)->Array:
	var d=setup(part,fx,slot)
	var ctx=d.root_event(slot)
	match part:
		32:d.begin(0,0,d.root_event(0))
		39:d._on_projectile_hit_for_passive(d.root_event(4),0)
		47:d._on_cdr_overflow(150,0)
		51:d._step_reactions_and_emergencies()
		55:d._on_mycelial_debuff(0,"blight",d.root_event(1))
		56:d.deliver_enemy_projectile(1,0,32.0)
		61:
			d._add_ember_fuse(0,d.root_event(1))
			d._detonate_ember_fuses(d.root_event(0))
		71:
			for n in 3:d._on_recoil_natural_attack(d.root_event(0),0)
		_:
			d.begin(slot,0,ctx)
			d.perform(slot,ctx)
	var early=[d.targets.duplicate(true),d.pressure,d.ward,d.cd.duplicate(),d.eggs,d.hp,d.ichor,d.overclock_end,d.prism_end,d.decoy_end,d.frost_rail_end]
	for tick in 120:
		d.clock+=1
		d.resolve_extras()
		d.impacts()
	return [early,d.targets,d.hp,d.ward,d.dealt,d.player_statuses,d.pressure,d.cd,d.eggs,d.ichor,d.next_hit]

func boundaries():
	# 胚胎心 +10%，两层孢蚀令膜量 -12%、治疗 -24%。胸部 +8 另加 24% 膜量。
	var ward_mult:=1.10*0.88
	var d=setup(56,{"part":56,"tier":8,"branch8":"mirror_veil"},3)
	for n in 9:d.deliver_enemy_projectile(9,0,2.0,false)
	check(d.ward==0 and d.hp==38,"镜面按整轮触发")
	d.deliver_enemy_projectile(9,0,2.0,true)
	check(is_equal_approx(d.ward,20*ward_mult) and d.hp==41,"镜面仅结算一次")
	d=setup(47,{"part":47,"tier":8,"branch8":"clock_bank"},2)
	d._on_cdr_overflow(0,0)
	check(d.ward==0,"无溢出无护膜")
	d._on_cdr_overflow(300,0)
	check(is_equal_approx(d.ward,16*ward_mult*1.24),"余秒铸膜封顶")
	d=setup(61,{"part":61,"tier":8,"branch8":"ember_recycle"},4)
	var ctx=d.root_event(0)
	for n in 3:d._add_ember_fuse(n,ctx)
	d._detonate_ember_fuses(ctx)
	check(d.ward==0,"同源火线不能自爆")
	d._detonate_ember_fuses(d.root_event(1))
	check(is_equal_approx(d.ward,18*ward_mult) and d.pressure==22,"三条火线按数回收")
	d=setup(10,{"part":10,"tier":8,"branch8":"saw_rush"},4)
	d.perform(4,null)
	check(d.overclock_end==0,"裂变背臂强制出手不触发")
	d.perform(4,d.root_event(4))
	check(d.overclock_end==350,"裂变背臂自然出手生效")
	# 第二步：10 件核心器官 +8 形态/段数/机制真质变 & DOT 阶级缩放验证
	var s10=setup(10,{"part":10,"tier":8,"branch8":"saw_rush"},0)
	s10.perform(0,s10.root_event(0))
	check(s10.flights.size()==6,"链锯 +8 增至 6 段")
	var s12=setup(12,{"part":12,"tier":8,"branch8":"lens_focus"},0)
	s12.targets.resize(1)
	s12.cd[0]=300
	s12.perform(0,s12.root_event(0))
	check(s12.flights.size()==6 and s12.cd[0]==160,"千眼炮 +8 单敌 5 弹射且自减 1.4s")
	var s23=setup(23,{"part":23,"tier":8,"branch8":"pod_lock"},4)
	s23.perform(4,s23.root_event(4))
	check(s23.flights.size()==6,"飞弹荚 +8 增至 6 重弹")
	var s44m=setup(44,{"part":44,"tier":8,"branch8":"gun_salvo"},1)
	s44m.perform(1,s44m.root_event(1))
	check(s44m.flights.size()==2,"双管血铳 +8 多敌双管齐发")
	var s44s=setup(44,{"part":44,"tier":8,"branch8":"gun_salvo"},1)
	s44s.targets.resize(1)
	s44s.perform(1,s44s.root_event(1))
	check(s44s.flights.size()==3,"双管血铳 +8 独敌三连发")
	var s46m=setup(46,{"part":46,"tier":8,"branch8":"rib_lance"},2)
	s46m.perform(2,s46m.root_event(2))
	check(s46m.flights.size()==9,"肋骨炮膛 +8 多敌 9 骨弹")
	var s46s=setup(46,{"part":46,"tier":8,"branch8":"rib_lance"},2)
	s46s.targets.resize(1)
	s46s.perform(2,s46s.root_event(2))
	check(s46s.flights.size()==2,"肋骨炮膛 +8 独敌双矛")
	var s49=setup(49,{"part":49,"tier":8,"branch8":"flow_blade"},2)
	s49.perform(2,s49.root_event(2))
	check(s49.shunt_charges==2,"分流心 +8 蓄势 2 次")
	s49.hit(0,20,0,s49.root_event(0),0)
	check(s49.shunt_charges==1 and s49.shunt_end>0,"分流心 +8 第一次后保留第二次")
	s49.hit(0,20,0,s49.root_event(0),0)
	check(s49.shunt_charges==0 and s49.shunt_end==0,"分流心 +8 第二次耗尽")
	var s54=setup(54,{"part":54,"tier":8,"branch8":"hood_curse"},3)
	s54.perform(3,s54.root_event(3))
	s54.add_ward(30.0,"test_ward",300,0.0,false)
	s54.take_player_damage(15.0)
	check(s54.pain_hood_max_loss>=15,"痛觉罩 +8 护膜承伤也记痛")
	var s25=setup(25,{"part":25,"tier":8,"branch8":"pus_cloud"},4)
	s25.targets[0].blight=3
	var d25_before:int=s25.dealt
	s25._organ_ultimate(4,0)
	check(s25.dealt-d25_before>30,"腐囊背腺 +8 立结 2 跳孢蚀")
	var s48=setup(48,{"part":48,"tier":8,"branch8":"lung_bloom"},2)
	s48.targets[0].blight=3
	s48.perform(2,s48.root_event(2))
	var d48_before:int=s48.dealt
	s48.clock=s48.lung_ward_end
	s48._step_reactions_and_emergencies()
	check(s48.dealt-d48_before>40,"共生菌肺 +8 到期立结 2 跳孢蚀")
	var s62=setup(62,{"part":62,"tier":8,"branch8":"medusa_save"},4)
	s62.perform(4,s62.root_event(4))
	check(s62.jelly_pulses.size()==4,"神经浮伞 +8 增至 4 跳脉冲")
	var dot0=Circuit.new(Circuit.FIRE,false,false)
	check(is_equal_approx(dot0._dot_tier_mul(),1.0),"0阶 DOT 倍率保持 1.0")
	var dot8_fx:={}
	for s in 6:dot8_fx[s]={"part":Circuit.FIRE[s],"tier":8}
	var dot8=Circuit.new(Circuit.FIRE,false,false,0,0,false,dot8_fx)
	check(is_equal_approx(dot8._dot_tier_mul(),1.32),"全+8 DOT 倍率 1.32")
	# 菌蚀右线 5 件形态/段数/养料爆蛆质变验证
	var r14=setup(14,{"part":14,"tier":8,"branch8":"carrion_sap"},0)
	r14.perform(0,r14.root_event(0))
	var marked14:=0
	for u in r14.targets:
		if int(u.get("whip_mark_end",0))>r14.clock:marked14+=1
	check(marked14==2,"腐肉鞭触 +8 右项双鞭标记前后排")
	var r25=setup(25,{"part":25,"tier":8,"branch8":"pus_eggs"},4)
	r25.eggs=2
	r25.perform(4,r25.root_event(4))
	check(r25.eggs==0 and r25.flights.size()==9,"腐囊背腺 +8 右项耗养料增殖 9 毒蛆")
	var r41=setup(41,{"part":41,"tier":8,"branch8":"gill_plague"},1)
	r41.perform(1,r41.root_event(1))
	check(r41.targets[0].shell<100 and r41.targets[1].shell<100,"滤毒鳃扇 +8 右项全排逆卷破韧")
	var r48=setup(48,{"part":48,"tier":8,"branch8":"lung_symbiosis"},2)
	r48.targets[0].blight=2
	r48.targets[1].blight=2
	r48.perform(2,r48.root_event(2))
	check(r48.targets[0].shell<100 and r48.targets[1].shell<100,"共生菌肺 +8 右项菌刺齐射破韧")
	var r67=setup(67,{"part":67,"tier":8,"branch8":"sucker_drain"},5)
	r67.perform(5,r67.root_event(5))
	check(r67.sucker_ticks.size()==4,"吸盘缠足 +8 右项增至 4 跳高速吸取")
	# 第三批 10 件核心器官 +8 形态/段数/循环质变验证
	var o15=setup(15,{"part":15,"tier":8,"branch8":"arc_pierce"},0)
	o15.targets.resize(1)
	o15.perform(0,o15.root_event(0))
	check(o15.hits>=4,"电弧骨矛 +8 单敌 3 次电弧回流")
	var o16=setup(16,{"part":16,"tier":8,"branch8":"mortar_rain"},0)
	o16.eggs=1
	o16.perform(0,o16.root_event(0))
	check(o16.flights.size()==3,"骸骨迫击炮 +8 耗料三连轰")
	var o17=setup(17,{"part":17,"tier":8,"branch8":"holy_brand"},0)
	o17.ichor=30.0
	o17.perform(0,o17.root_event(0))
	check(is_equal_approx(o17.ichor,6.0),"圣裁炽刃 +8 消费 24 圣膏上限")
	var o27=setup(27,{"part":27,"tier":8,"branch8":"halo_verdict"},4)
	o27.targets[0].shield=50
	o27.targets[0].shield_end=400
	o27.perform(4,o27.root_event(4))
	check(o27.targets[0].shield==50 and o27.hits>=8,"圣光眼轮 +8 双束穿盾光束")
	var o31=setup(31,{"part":31,"tier":8,"branch8":"aurum_rain"},2)
	o31.ichor=20.0
	o31.cd=[200,200,0,200,200,200]
	o31.perform(2,o31.root_event(2))
	check(o31.cd[0]==80 and o31.cd[1]==80 and o31.cd[3]==80 and o31.cd[4]==80 and o31.cd[5]==80,"圣膏熔金胸炉 +8 耗膏减全队主动槽")
	var o36=setup(36,{"part":36,"tier":8,"branch8":"spider_brood"},5)
	o36.perform(5,o36.root_event(5))
	check(o36.flights.size()>=5,"蛛皇步足 +8 增至 5 连刺")
	var o52=setup(52,{"part":52,"tier":8,"branch8":"jaw_hunt"},3)
	o52.targets[0].hp=1
	o52.cd[3]=270
	o52.perform(3,o52.root_event(3))
	check(o52.cd[3]<=90,"嗅血裂吻 +8 击杀返还 70% 冷却")
	var o63=setup(63,{"part":63,"tier":8,"branch8":"wing_scissor"},4)
	o63.perform(4,o63.root_event(4))
	check(o63.hits>=9,"脉冲折翼 +8 双重交叉切排")
	var o65=setup(65,{"part":65,"tier":8,"branch8":"wheel_saw"},5)
	o65.perform(5,o65.root_event(5))
	check(o65.targets[0].hp<320 and o65.targets[1].hp<320,"飞轮滑足 +8 前后双排折返滑斩")
	var o71=setup(71,{"part":71,"tier":8,"branch8":"pile_crack"},5)
	o71._on_recoil_natural_attack(o71.root_event(0),0)
	check(o71.dealt==0,"反冲桩足 +8 第 1 击未震排")
	o71._on_recoil_natural_attack(o71.root_event(0),0)
	check(o71.dealt>0,"反冲桩足 +8 2 击即震排")
	# 第四批收尾特化验证
	var f38=setup(38,{"part":38,"tier":8,"branch8":"stitch_thorn"},0)
	f38.hp=f38.max_hp
	f38.player_statuses={"bleed":0,"blight":0}
	check(not f38._should_wait_slot(0),"自缝针线臂 +8 右项满血不卡等待")
	f38.perform(0,f38.root_event(0))
	check(f38.ward>0.0,"自缝针线臂 +8 右项溢疗转膜")
	var f39=setup(39,{"part":39,"tier":8,"branch8":"gear_bite"},0)
	f39._on_projectile_hit_for_passive(f39.root_event(4),0)
	check(f39.passive_cd[0]==f39.clock+60,"回旋齿轮锯 +8 回切冷却缩至 0.6s")
	var f18=setup(18,{"part":18,"tier":8,"branch8":"maw_crush"},1)
	f18.targets[1].hp=180
	f18.perform(1,f18.root_event(1))
	check(f18.targets[1].hp==0 and f18.flights.size()==2,"巨口胃囊 +8 42% 吞杀并吐双炮")
	var f22=setup(22,{"part":22,"tier":8,"branch8":"claw_rend"},1)
	f22.perform(1,f22.root_event(1))
	check(f22.targets[0].shell<100 and f22.targets[1].shell<100,"蜕壳重钳 +8 双钳同夹两敌")
	var f40=setup(40,{"part":40,"tier":8,"branch8":"cord_twin"},1)
	f40.perform(1,f40.root_event(1))
	var d40a:int=f40.dealt
	f40._on_enemy_displaced(0)
	var d40b:int=f40.dealt
	f40._on_enemy_displaced(0)
	check(d40b>d40a and f40.dealt>d40b,"棘轮绞索 +8 可重复触发位移绞伤")
	var f33=setup(33,{"part":33,"tier":8,"branch8":"prism_burn"},3)
	f33.perform(3,f33.root_event(3))
	f33._try_prism_split(f33.root_event(4),4,0,20,0)
	check(f33.flights.size()==2,"火控棱镜 +8 实弹分裂增至 2 枚")
	var f34=setup(34,{"part":34,"tier":8,"branch8":"scream_rift"},3)
	f34.pressure=100
	f34.cd[3]=500
	f34.perform(3,f34.root_event(3))
	check(f34.cd[3]==250,"尖啸面具 +8 满压减冷 50%")
	var f51=setup(51,{"part":51,"tier":8,"branch8":"ear_echo"},3)
	f51._step_reactions_and_emergencies()
	check(f51.cd[3]==240,"听潮耳冠 +8 反应冷却缩至 2.4s")
	var f57=setup(57,{"part":57,"tier":8,"branch8":"beak_chisel"},3)
	f57.targets[0].shell=10
	f57.cd[3]=280
	f57.perform(3,f57.root_event(3))
	check(f57.cd[3]==0,"剥壳啄喙 +8 啄破刷新自身冷却")
	var f58=setup(58,{"part":58,"tier":8,"branch8":"throat_duet"},3)
	f58.perform(3,f58.root_event(3))
	check(f58.last_borrow_shape=="single","借声喉冠 +8 复唱保留借招形状")
	var f37=setup(37,{"part":37,"tier":8,"branch8":"anchor_crush"},5)
	f37.perform(5,f37.root_event(5))
	check(f37.anchor_charges==2,"液压锚定重足 +8 破拆追击 2 次")
	var f64=setup(64,{"part":64,"tier":8,"branch8":"hook_quake"},5)
	f64.perform(5,f64.root_event(5))
	check(f64.targets[1].drag>f64.clock and f64.targets[3].drag>f64.clock,"掘泥钩足 +8 掘出全部后排")
	var f69=setup(69,{"part":69,"tier":8,"branch8":"kneel_smite"},5)
	f69.perform(5,f69.root_event(5))
	check(f69.pilgrim_kick_at==f69.clock+35,"朝圣跪甲 +8 0.35s 疾速飞踢")
	var f70=setup(70,{"part":70,"tier":8,"branch8":"leap_ambush"},5)
	f70.player_statuses={"bleed":0,"blight":0}
	f70.perform(5,f70.root_event(5))
	var d70_before:int=f70.dealt
	var res70:Dictionary=f70.take_player_damage(28.0)
	check(res70.hp_loss==0 and f70.dealt>d70_before,"折光跃肢 +8 替身挡 30 并反刺 18")

func timeline():
	for row in 12:
		for combo in 8:
			var parts:=[]
			var fx:={}
			for slot in 6:
				var part:int=Registry.slot_ids(slot)[(row+slot*combo)%12]
				parts.append(part)
				fx[slot]={"part":part,"tier":8,"innate":"","instinct":"","branch":Lab.branch_options(part,3)[combo&1][0],"branch5":Lab.branch_options(part,5)[(combo>>1)&1][0],"branch8":Lab.branch_options(part,8)[combo>>2][0]}
			var f=Fight.new(parts,true,true,0,0,true,fx)
			f.enter({"zone":"furnace","room":"F","depth":2,"hp":100,"charge":0,"ward":0.0,"path":"B","side":4,"cool":[],"seed":42})
			for tick in 1500:
				if f.over():break
				f.tick()
			check((f.over() or f.clock==1500) and f.ward>=0 and f.eggs>=0 and f.eggs<=6,"实战 %s 组合 %d"%[str(parts),combo])

func grow_ui():
	var ui=load("res://lab.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	ui.set_process(false)
	ui.lab=Lab.new("",false)
	ui.lab.data.sockets=[8,8,8,8,8,8]
	ui.lab.data.furnace_wins=1
	ui.tab="grow"
	for part in Registry.all_ids():
		if part in FIRST:continue
		ui.pick=ui.lab.add_organ(part,"purple","","drop")
		if part==44:ui.lab.equip(ui.pick)
		ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		for opt in Lab.branch_options(part,8):
			var action:String="branch8_"+opt[0]
			check(ui.buttons.has(action),"蜕变按钮 "+action)
			ui.run_action(action)
			check(ui.lab.organ(ui.pick).choices.get("8")==opt[0],"改选 "+action)
		if part==44:root.get_texture().get_image().save_png("res://build/b8-grow-batch2.png")
	ui.queue_free()
	await process_frame

func run():
	var path:="user://branch8_complete_test.json"
	var lab=Lab.new(path,true)
	lab.data.sockets=[8,8,8,8,8,8]
	var seen:={}
	var saved:={}
	var tested:=0
	for part in Registry.all_ids():
		var opts=Lab.branch_options(part,8)
		check(opts.size()==2,"选项数量 %d"%part)
		check(opts[0][1]!=opts[1][1],"左右文案不同 %d"%part)
		for opt in opts:
			check(not seen.has(opt[0]) and not opt[0].begins_with("ult_"),"专属编号 "+opt[0])
			seen[opt[0]]=true
		if part in FIRST:continue
		var slot:=Registry.slot_of(part)
		var uid:=lab.add_organ(part,"purple","","drop")
		var o=lab.organ(uid)
		lab.data.sockets[slot]=7
		check(lab.organ_effects(o,slot).branch8=="","未到+8不生效 %d"%part)
		lab.data.sockets[slot]=8
		var base=lab.organ_effects(o,slot)
		base.branch=""
		base.branch5=""
		base.branch8=""
		var baseline=probe(part,base,slot)
		var left:=[]
		for side in 2:
			var code:String=opts[side][0]
			var legacy:String=["ult_overdrive","ult_siphon"][side]
			check(lab.organ_effects(o,slot,{"choices":{"8":legacy}}).branch8==code,"旧收藏映射 "+code)
			lab.apply_branch(uid,code,8)
			var fx=lab.organ_effects(o,slot)
			check(fx.branch8==code and setup(part,fx,slot).effect_text(slot).contains("+8 "+opts[side][1].get_slice(" · ",0)),"选项与战报 "+code)
			fx.branch=""
			fx.branch5=""
			var result=probe(part,fx,slot)
			check(result!=baseline,"实效 "+code)
			if side==0:left=result
			else:check(left!=result,"左右实效不同 %d"%part)
			tested+=1
		saved[uid]=opts[1][0]
	check(seen.size()==144 and tested==120,"完整覆盖")
	check(lab.save(),"保存60件")
	var copy=Lab.new(path,true)
	copy.load_save()
	for uid in saved:
		var o=copy.organ(uid)
		check(not o.is_empty() and copy.organ_effects(o,Registry.slot_of(o.part)).branch8==saved[uid],"重载 %d"%uid)
	for suffix in ["",".prev"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	boundaries()
	timeline()
	if DisplayServer.get_name()!="headless":await grow_ui()
	print("BRANCH8_B2 options=",tested," checks=",checked," failures=",failed)
	quit(1 if failed else 0)
