extends SceneTree
const Circuit=preload("res://circuit.gd")
const Weapons=preload("res://arm_weapons.gd")
const Fight=preload("res://reef_fight.gd")
const Lab=preload("res://lab_data.gd")
var passed:=0
var failed:=0

func _init():
	call_deferred("run")

func check(ok:bool,label:String):
	if ok:passed+=1
	else:
		failed+=1
		printerr("FAIL ",label)

func resolve(d):
	for at in 65:
		d.clock=at
		d.impacts()

func test_shot(id:String,raised:bool):
	var fx:={1:{"part":2,"weapon":id,"weapon_level":5 if raised else 0,"weapon_quality":"purple" if raised else "white"}}
	var d=Circuit.new(Circuit.FIRE,true,true,0,0,true,fx)
	d.targets=[d.unit(200),d.unit(200),d.unit(200)]
	var a:Dictionary=d.targets[0]
	var b:Dictionary=d.targets[1]
	var c:Dictionary=d.targets[2]
	c.row=1
	c.shell=90
	d.hp=70
	if id=="hunt":b.hp=60
	if id=="rail":
		c.shield=40
		c.shield_end=120
	if id=="aegis":d.player_statuses.burn=3
	Weapons.fire(d,1)
	if id=="twin" or id=="leech":a.blood=1
	if id=="sun":a.burn=1
	if id=="viper":a.blight=1
	resolve(d)
	var bonus:=7 if raised else 0
	var ok:=false
	match id:
		"scythe":ok=d.dealt==10+bonus and a.blood==2
		"maul":ok=d.dealt==21+bonus and a.shell==40
		"twin":ok=d.hits==2 and d.dealt==16+bonus
		"hook":ok=c.hp==185-bonus and c.drag==335
		"scatter":ok=d.hits==3 and d.dealt==19+bonus and b.hp<200 and c.hp==200
		"flamer":ok=d.dealt==8+bonus and a.burn==3
		"mortar":ok=d.dealt==37+bonus and b.hp==193 and c.hp==193
		"rail":ok=c.hp==178-bonus and c.shield==40
		"coil":ok=d.dealt==15+bonus and a.stasis==2 and b.hp==195
		"sun":ok=d.dealt==25+bonus
		"venom":ok=d.dealt==8+bonus and a.blight==2 and b.blight==1 and c.blight==0
		"blood":ok=d.dealt==9+bonus and d.hp==73
		"hex":ok=d.dealt==11+bonus and a.fragile==1 and a.fragile_end==430
		"storm":ok=d.dealt==17+bonus and a.stasis==3 and b.stasis==3 and c.stasis==0
		"split":ok=d.dealt==19+bonus and a.hp<200 and c.hp<200 and b.hp==200
		"hunt":ok=b.hp==30-bonus and a.hp==200
		"halo":ok=d.dealt==11+bonus and is_equal_approx(d.ward,5.5)
		"silence":ok=d.dealt==13+bonus
		"seasons":ok=d.dealt==13+bonus and a.frost==2 and a.burn==1
		"mirror":
			d.take_player_damage(10)
			d.take_player_damage(10)
			ok=d.dealt==13+bonus and d.hp==55 and a.frost==2
		"ram":ok=d.dealt==11+bonus and a.shell==44 and is_equal_approx(d.ward,4.4)
		"aegis":ok=d.player_statuses.burn==1 and is_equal_approx(d.ward,(9+bonus*0.5)*1.1)
		"markbow":ok=d.dealt==13+bonus and a.marked==280
		"viper":ok=d.dealt==17+bonus and a.blight==2
		"harpoon":ok=c.hp==181-bonus and c.shell==66
		"volley":ok=d.dealt==16+bonus and b.hp==196 and c.hp==196
		"leech":ok=d.dealt==13+bonus and d.hp==74
		"repeater":ok=c.hp==189-bonus and c.stasis==2 and d.hits==2
		_:return # 原 8 款在 arm_weapon_tests 和 weapon_growth_tests 逐项验证
	check(ok and d.flights.is_empty() and d.focus==0,"%s bonus=%d damage=%d"%[id,bonus,d.dealt])

func test_special():
	for id in ["maul","silence"]:
		var fight=Fight.new(Circuit.FIRE,true,true,0,0,true,{1:{"part":2,"weapon":id,"instinct":""}})
		fight.enter({"zone":"reef","room":"C","depth":1,"hp":100,"charge":0,"ward":0.0,"path":"C","side":4,"cool":[],"seed":42})
		fight.manual_focus=true
		fight.focus=0
		fight.targets[0].windup=150
		fight.targets[1].windup=75
		Weapons.fire(fight,1)
		resolve(fight)
		if id=="maul":check(fight.targets[0].windup==210 and fight.targets[1].windup==75,"重锤延迟锁定目标")
		else:check(fight.targets[1].windup==140 and fight.targets[0].windup==150,"断咏优先最快读条")
	var d=Circuit.new(Circuit.FIRE,true,true,0,0,true,{1:{"part":2,"weapon":"hunt"}})
	d.targets[1].hp=8
	Weapons.fire(d,1)
	d.targets[1].hp=0
	resolve(d)
	check(d.dealt==18,"目标死亡改投时不继承原目标斩杀加成")
	var solo=Circuit.new(Circuit.FIRE,true,true,0,0,true,{1:{"part":2,"weapon":"volley"}})
	solo.targets.resize(1)
	Weapons.fire(solo,1)
	resolve(solo)
	check(solo.hits==1 and solo.dealt==8,"群鸦不向单个目标补射")

func run():
	var unique:={}
	for id in Weapons.LIST.keys()+Weapons.Art.SHEETS.blades+Weapons.Art.SHEETS.shots:
		var tex=Weapons.Art.texture(id)
		check(tex!=null and tex.get_width()>0 and tex.get_height()>0 and not unique.has(tex),"独立贴图 "+id)
		unique[tex]=true
	check(unique.size()==48,"36 件武器与 12 张飞行贴图")
	check(Weapons.LIST.size()==36 and Weapons.FAMILIES.size()==6,"36 款分六类")
	var lab:=Lab.new("",false)
	for part in Circuit.FIRE:lab.equip(lab.add_organ(part))
	for id in Weapons.LIST:
		test_shot(id,false)
		test_shot(id,true)
		check(not lab.weapon_info(id).description.is_empty(),"说明 "+id)
	test_special()
	var ui=load("res://lab.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	ui.lab=lab
	ui.pick=lab.slot_uid(0,1)
	ui.run_action("tab_weapons")
	var shown:=[]
	for family in Weapons.FAMILIES.size():
		ui.run_action("wfamily_"+str(family))
		var ids:=Weapons.LIST.keys().filter(func(id):return Weapons.family_of(id)==Weapons.FAMILIES[family])
		check(ids.size()==6 and ui.weapon_family==family,"分类 "+str(family))
		for id in ids:
			ui.run_action("wset_"+id)
			check(lab.weapon_at(1)==id and ui.weapon_family==family and id not in shown,"装配 "+id)
			shown.append(id)
		if DisplayServer.get_name()!="headless":
			ui.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			for id in Weapons.LIST:
				check(ui.buttons.has("wset_"+id)==(id in ids),"按钮可见性 "+id)
			root.get_texture().get_image().save_png("res://build/weapon-family-%d.png"%family)
	check(shown.size()==36,"全武器可见")
	ui.run_action("wslot_0")
	ui.run_action("wset_mirror")
	ui.run_action("wslot_1")
	check(ui.weapon_family==5 and lab.weapon_at(0)=="mirror","切臂自动定位已装武器分类")
	ui.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		var room=load("res://engine_room.tscn").instantiate()
		root.add_child(room)
		room.set_process(false)
		for pair in [["seasons","volley",2],["swords","rail",3],["mirror","storm",0],["maul","ram",1]]:
			lab.set_weapon(0,pair[0])
			lab.set_weapon(1,pair[1])
			room.use_loadout(lab)
			room.reset()
			for slot in [0,1]:room.d.begin(slot,0,room.d.root_event(slot))
			var shots=room.d.flights.filter(func(row):return row.size()>4 and row[4] is Dictionary and row[4].get("weapon","")==pair[0])
			check(shots.size()==pair[2],"主臂出手段数 "+pair[0])
			room.d.clock=24 if pair[0] in ["swords","seasons"] else 10
			room.d.impacts()
			room.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var error=root.get_texture().get_image().save_png("res://build/weapon-shot-"+pair[0]+".png")
			check(error==OK,"战斗截图 "+pair[0])
		room.queue_free()
		await process_frame
	print("WEAPON_FAMILY_TESTS passed=",passed," failed=",failed)
	quit(1 if failed else 0)
