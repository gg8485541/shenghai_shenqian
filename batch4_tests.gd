extends SceneTree
# 17 号方案 · 批次 4（造物主心室 13 件 → 72/72 全量集齐 + 镜面十发导弹测试 + 双主臂 + 契约解锁门槛）

const Registry := preload("res://organ_registry.gd")
const Lab := preload("res://lab_data.gd")
const Circuit := preload("res://circuit.gd")
const Diver := preload("res://diver.gd")

const SAVE_PATH := "user://batch4_test_save.json"

var checks := 0
var fails := 0

func expect(cond: bool, msg: String):
	checks += 1
	if not cond:
		printerr("FAIL: " + msg)
		fails += 1

func _cleanup():
	for suf in ["", ".v1.bak", ".tmp"]:
		if FileAccess.file_exists(SAVE_PATH + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + suf))

func _init():
	_cleanup()

	# 1. 72/72 全量开放 + 三架 × 72 = 216 挂载点 + 原生透明 PNG 图集全覆盖
	expect(Registry.enabled_ids().size() == 72, "all 72 organs enabled (got %d)" % Registry.enabled_ids().size())
	var diver := Diver.new()
	expect(diver.sheets.size() == 3 and diver.extra_sheets.size() == 15, "diver has 3 base + 15 extra sheets (incl. crawler_parts)")
	var mount_ok := 0
	for id in range(72):
		if id not in [3, 6]: # 3 触手(丝带绘制) & 6 复眼(程序化活眼)
			expect(diver.has_piece(id), "diver has sprite piece for organ %d" % id)
		for sk in Registry.SKELETONS:
			var m := Registry.mount_of(id, sk)
			if m.has("anchor") and m.anchor is Vector2 and is_finite(m.anchor.x):
				mount_ok += 1
	expect(mount_ok == 216, "all 3x72=216 skeleton mounts valid (got %d)" % mount_ok)

	# 2. 56 镜面颅骨的十发导弹测试（§4）
	var cm := Circuit.new([0, -1, -1, 56, -1, -1], false, false)
	cm.add_molt(1)
	cm.add_ward(20.0, "test", 400, 0.0, false)
	var t0_m: int = cm.targets[0].hp
	for k in 10:
		cm.deliver_enemy_projectile(101, 0, 3.0, k == 9)
	expect(cm.hp == 100 and cm.molt_stacks == 1 and cm.ward >= 20.0, "56 mirror blocks all 10 missiles with 0 hp/ward/molt loss")
	expect(t0_m - cm.targets[0].hp == 15 and cm.cd[3] == 600, "56 mirror reflects merged 50%% (15 dmg) & starts 6s CD")
	# 冷却中第二轮弹丸正常承伤
	var cm2 := Circuit.new([0, -1, -1, 56, -1, -1], false, false)
	for k in 5:
		cm2.deliver_enemy_projectile(201, 0, 4.0, k == 4)
	for k in 5:
		cm2.deliver_enemy_projectile(202, 0, 4.0, k == 4)
	expect(cm2.hp == 80, "56 mirror blocks first volley (201) and takes second volley (202) while on CD (hp=%d)" % cm2.hp)
	# 先挨近战拳头(触发10伤弱光且不耗镜) -> 再中6联微弹(整轮反射)
	var cm3 := Circuit.new([0, -1, -1, 56, -1, -1], false, false)
	var t0_m3: int = cm3.targets[0].hp
	cm3.take_player_damage(10.0, false, 1.0, false, 301)
	expect(cm3.hp == 90 and t0_m3 - cm3.targets[0].hp == 10 and cm3.cd[3] == 0, "56 melee hit deals 10 weak-light & does NOT consume mirror")
	var t0_m3b: int = cm3.targets[0].hp
	for k in 6:
		cm3.deliver_enemy_projectile(302, 0, 4.0, k == 5)
	expect(cm3.hp == 90 and t0_m3b - cm3.targets[0].hp == 12, "56 still reflects subsequent 6-missile volley for 12 dmg")

	# 3. 32 异端裂变脊柱：双主臂装配、同UID防重、拆脊柱自动卸背槽第二主臂 + 战斗双臂互减1s
	var lab := Lab.new(SAVE_PATH, true)
	lab.data.chamber_unlocked = true
	lab.data.chamber_wins = 1
	lab.data.endless_unlocked = true
	lab.data.nutrition = 100
	var u32 := lab.add_organ(32, "white", "", "drop")
	var u10 := lab.add_organ(10, "white", "", "drop")
	var u11 := lab.add_organ(11, "white", "", "drop")
	lab.equip(u32)
	lab.equip(u10)
	expect(lab.equip_to_slot(u11, 4), "32 fission spine allows second main-arm 11 in back slot 4")
	expect(lab.equipped_part(-1, 0) == 10 and lab.equipped_part(-1, 4) == 11, "both main arms equipped in slots 0 and 4")
	lab.unequip(2) # remove 32 spine -> slot 4 main-arm auto-unequipped!
	expect(lab.equipped_part(-1, 4) == -1, "removing 32 spine automatically unequips second main-arm from slot 4")
	var c32 := Circuit.new([10, -1, 32, -1, 11, -1], true, false)
	c32.cd[4] = 300
	c32.begin(0, Circuit.NORMAL, c32.root_event(0))
	expect(c32.cd[4] == 200, "32 fission spine reduces other active arm CD by 1.0s on natural cast")

	# 4. 12 千眼炼金炮 + 17 圣裁炽刃 + 21 圣瓷圆盾 + 31 圣膏熔金炉 + 27 圣光眼轮
	var c12 := Circuit.new([12, -1, -1, -1, -1, -1], false, false)
	c12.cd[0] = 300
	c12.perform(0, c12.root_event(0))
	expect(c12.cd[0] == 195 and c12.flights.size() == 4, "12 eye cannon fires 1+3 bounces & reduces own CD by 1.05s")

	var c17 := Circuit.new([17, 21, 31, -1, 27, -1], false, false)
	expect(c17.ichor_enabled, "21/31 enable ichor pool")
	c17.add_ward(25.0, "test", 400, 0.0, false) # 10 spare ward above 15
	c17.ichor = 0.0
	var hp17_b: int = c17.targets[0].hp
	c17.perform(0, c17.root_event(0))
	expect(hp17_b - c17.targets[0].hp >= 36 and c17.ward >= 14.9, "17 sacred blade spends spare ward above 15 for true dmg & keeps 15 base ward")
	# 27 圣光眼轮在圣膏满池审判时补光
	c17.ichor = float(c17.max_hp) * 0.59
	var hp27_b: int = c17.targets[1].hp
	c17.add_ichor(5.0)
	expect(hp27_b - c17.targets[1].hp >= 10, "27 eye wheel fires free 10-dmg beam on full-ichor judgement")

	# 5. 49 分流隔膜心 + 35 冷金审判多瞳冠 + 69 朝圣跪甲 + 70 折光跃肢
	var c49 := Circuit.new([0, -1, 49, 35, -1, 69], false, false)
	c49.perform(2, c49.root_event(2)) # 49 shunt armed
	c49.perform(3, c49.root_event(3)) # 35 brand_judge on target 0
	var hp35_b: int = c49.targets[0].hp
	c49.hit(0, 100, 0, c49.root_event(0), 0) # direct dmg recorded in brand_judge
	c49.clock += 351
	c49._step_reactions_and_emergencies()
	expect(hp35_b - c49.targets[0].hp >= 125, "35 judgement crown settles 25%% true dmg on expiry")
	# 69 朝圣跪甲蓄势受膜伤 -> 补 10 伤横斩
	var c69 := Circuit.new([-1, -1, -1, -1, -1, 69], false, false)
	c69.add_ward(20.0, "test", 400, 0.0, false)
	c69.perform(5, c69.root_event(5))
	c69.take_player_damage(10.0, false, 1.0, false)
	var hp69_b: int = c69.targets[0].hp
	c69.clock += 71
	c69._step_reactions_and_emergencies()
	expect(hp69_b - c69.targets[0].hp == 32, "69 pilgrim greaves deals 22+10 when ward hit during 0.7s windup")
	# 70 折光跃肢：挡单体单段18伤，不挡多段
	var c70 := Circuit.new([-1, -1, -1, -1, -1, 70], false, false)
	c70.perform(5, c70.root_event(5))
	c70.take_player_damage(15.0, true, 1.0, false) # multi_hit bypasses decoy!
	expect(c70.hp == 85 and not c70.decoy_used, "70 decoy ignores multi-hit damage")
	c70.take_player_damage(15.0, false, 1.0, false) # single hit absorbed by decoy!
	expect(c70.hp == 85 and c70.decoy_used, "70 decoy absorbs up to 18 single-hit damage")

	# 6. 心室研究(56, 28) + 蓝图(49) + 无尽契约解锁门槛
	expect(not lab.sign_hunt_contract(49), "cannot contract locked blueprint 49")
	expect(not lab.sign_hunt_contract(56), "cannot contract locked research 56")
	for rid in [12, 19, 32, 69]:
		lab.register_organ_gene(rid)
	lab.add_catalyst("ichor_gold", 4)
	lab.add_catalyst("frost_core", 2)
	lab.data.cultures.append({"project_id": "c_done", "status": "done"})
	expect(lab.craft_blueprint(49) > 0, "crafted chamber blueprint 49")
	var rcl := lab.check_research_rewards()
	expect(56 in rcl and 28 in rcl, "chamber research rewards 56 & 28 claimed")
	expect(lab.sign_hunt_contract(49), "can contract blueprint 49 after unlocking first copy")

	_cleanup()
	print("BATCH4_TESTS: passed=%d failed=%d" % [checks - fails, fails])
	quit(0 if fails == 0 else 1)
