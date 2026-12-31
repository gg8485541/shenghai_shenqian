extends SceneTree
# 10 号方案 P1 共鸣徽章验收测试：五大跨系共鸣 + 四大核心闭环 + 双件同步共振
# 校验 complete(active) / 缺一环(near + missing_hint) / 断路(linked=false) / 关同步(sync=false) / 战斗真实触发计数

const Circuit = preload("res://circuit.gd")

var checks := 0
var fails := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)

func _find(arr: Array, bid: String) -> Dictionary:
	for x in arr:
		if str(x.id) == bid:
			return x
	return {}

func _test_all_badges():
	# 1. FIRE 套：[0, 2, 4, 6, 7, 8] -> 熔炉引爆环 / 厚膜反打环 / 同步地狱贯地钻 active
	var r_fire := Circuit.compute_resonances(Circuit.FIRE, {}, "heart_embryo", {}, true, true)
	ok(r_fire.size() == 13, "应返回 13 枚共鸣徽章")
	ok(str(_find(r_fire, "loop_boiler").state) == "active", "FIRE 套应点亮熔炉引爆环")
	ok(str(_find(r_fire, "loop_ward").state) == "active", "FIRE 套应点亮厚膜反打环")
	ok(str(_find(r_fire, "sync_pair").state) == "active" and str(_find(r_fire, "sync_pair").name) == "地狱贯地钻", "FIRE 套应点亮地狱贯地钻")
	ok(str(_find(r_fire, "blight_burn").state) == "near" and str(_find(r_fire, "blight_burn").missing_hint) != "", "FIRE 套缺孢蚀时毒火爆燃应为 near 并带提示")
	ok(str(_find(r_fire, "loop_blood").state) == "off", "FIRE 套无血镰时血月收割环应为 off")

	# 关闭同步 -> sync_pair 降为 near
	var r_nosync := Circuit.compute_resonances(Circuit.FIRE, {}, "heart_embryo", {}, true, false)
	ok(str(_find(r_nosync, "sync_pair").state) == "near", "关闭同步时 sync_pair 不得点亮")

	# 2. BROOD 套：[1, 3, 5, 6, 7, 9] -> 血燃驱动 / 齿轮超频 / 血月收割环 / 虫潮吞噬环 / 跃月斩
	var r_brood := Circuit.compute_resonances(Circuit.BROOD, {}, "heart_embryo", {}, true, true)
	ok(str(_find(r_brood, "blood_fuel").state) == "active", "BROOD 套应点亮血燃驱动")
	ok(str(_find(r_brood, "loop_blood").state) == "active", "BROOD 套应点亮血月收割环")
	ok(str(_find(r_brood, "loop_brood").state) == "active", "BROOD 套应点亮虫潮吞噬环")
	ok(str(_find(r_brood, "sync_pair").state) == "active" and str(_find(r_brood, "sync_pair").name) == "跃月斩", "BROOD 套应点亮跃月斩")
	ok(str(_find(r_brood, "neural_intercept").state) == "active", "BROOD 套(蛙足+复眼)应点亮神经截停")

	# 断路 -> 血燃驱动熄灭为 near
	var r_unlink := Circuit.compute_resonances(Circuit.BROOD, {}, "heart_embryo", {}, false, true)
	ok(str(_find(r_unlink, "blood_fuel").state) == "near", "管路断开时血燃驱动不得点亮")

	# 3. 混搭：血镰(1) + 蛙足(9) + 锅炉(4) + 圣膏金心 + 腐殖脓球囊
	var mix := [1, 3, 4, 6, 7, 9]
	var r_mix := Circuit.compute_resonances(mix, {}, "heart_ichor", {"dermal": "seed_pustule_sac"}, true, true)
	ok(str(_find(r_mix, "blight_burn").state) == "active", "混搭(蛙足/脓球+锅炉)应点亮毒火爆燃")
	ok(str(_find(r_mix, "ichor_blood").state) == "active", "混搭(血镰+圣膏心)应点亮净血祝圣")
	ok(str(_find(r_mix, "gear_overclock").state) == "active", "混搭(锅炉+血肉虫族)应点亮齿轮超频")

func _test_real_combat_triggers():
	var c := Circuit.new(Circuit.FIRE, true, true, 50, 0, true)
	ok(c.resonance_triggers.is_empty(), "战斗初始触发计数应为空")
	# 1. 真实引爆灼烧 + 孢蚀 -> loop_boiler & blight_burn 各 +1
	c.targets[0].burn = 3
	c.targets[0].blight = 3
	c.boiler(c.root_event())
	ok(int(c.resonance_triggers.get("loop_boiler", {}).get("count", 0)) == 1, "boiler 引爆灼烧应记录 loop_boiler")
	ok(int(c.resonance_triggers.get("blight_burn", {}).get("count", 0)) == 1, "boiler 引爆≥3层孢蚀应记录 blight_burn")

	# 2. 血月收割 -> loop_blood +1
	var cb := Circuit.new(Circuit.BROOD, true, true, 0, 0, true)
	cb.targets[0].blood = 8
	cb.slice_target(0, cb.root_event())
	ok(int(cb.resonance_triggers.get("loop_blood", {}).get("count", 0)) == 1, "8层收割应记录 loop_blood")

	# 3. 神经截停破拆 -> neural_intercept +1
	cb.targets[0].blight = 2
	cb._on_shell_break(0, 0, cb.root_event())
	ok(int(cb.resonance_triggers.get("neural_intercept", {}).get("count", 0)) == 1, "对孢蚀目标破拆应记录 neural_intercept")

	# 4. 净血祝圣审判 -> ichor_blood +1
	var ci := Circuit.new(Circuit.BROOD, true, true, 0, 0, true, {}, {}, "heart_ichor")
	ci.targets[0].brand_hex = 20.0
	ci.targets[0].brand_hex_end = ci.clock + 300
	ci.add_ichor(120.0)
	ok(int(ci.resonance_triggers.get("ichor_blood", {}).get("count", 0)) == 1, "圣膏审判命中血咒应记录 ichor_blood")

	# 5. 双件同步合招 -> sync_pair 真实触发
	var cp := Circuit.new(Circuit.FIRE, true, true, 0, 0, true)
	cp.cd = [0, 999, 999, 999, 999, 0]
	cp.due = [cp.clock, -1, -1, -1, -1, cp.clock]
	cp.tick()
	ok(int(cp.resonance_triggers.get("sync_pair", {}).get("count", 0)) == 1, "地狱贯地钻释放应记录 sync_pair")

func _test_scenes_compile():
	var lab_scn := load("res://lab.tscn")
	var reef_scn := load("res://reef.tscn")
	ok(lab_scn != null, "lab.tscn 应正常加载")
	ok(reef_scn != null, "reef.tscn 应正常加载")

func _test_weapon_sources():
	var ids:=[0,2,-1,-1,-1,-1]
	var fx:={0:{"weapon":"seasons"},1:{"weapon":"volley","weapon_level":10,"weapon_quality":"gold","weapon_picks":{"10":"a"}}}
	ok(_find(Circuit.compute_resonances(ids,fx),"superconduct").state=="active","霜焰供霜、鸦群超导")
	fx[1].weapon_level=9
	ok(_find(Circuit.compute_resonances(ids,fx),"superconduct").state=="near","低阶短弓无超导")
	fx[1].weapon_level=15
	fx[1].weapon_picks.clear()
	ok(_find(Circuit.compute_resonances(ids,fx),"superconduct").state=="near","未选专精")
	ids[2]=4
	fx[1].weapon="venom"
	ok(_find(Circuit.compute_resonances(ids,fx),"blight_burn").state=="active","灯笼供孢、锅炉引爆")
	ids[1]=-1
	ok(_find(Circuit.compute_resonances(ids,fx),"blight_burn").state=="near","空槽不提供孢蚀")

func _test_element_branches():
	var ids:=[0,2,-1,-1,-1,-1]
	var fx:={0:{"weapon":"seasons","weapon_level":10,"weapon_quality":"gold","weapon_picks":{"10":"a"}},1:{"weapon":"venom","weapon_level":10,"weapon_quality":"gold","weapon_picks":{"10":"b"}}}
	ok(_find(Circuit.compute_resonances(ids,fx),"blight_burn").state=="active","剑雨可用灯笼供孢")
	fx[0].weapon_picks["10"]="b"
	var cross:=Circuit.compute_resonances(ids,fx)
	ok(_find(cross,"thermal_shock").state=="active","双极交锋热爆")
	ok(_find(cross,"blight_burn").state=="near","双极交锋不消耗孢蚀")
	ok(_find(cross,"fester_rot").state=="near","母孢缺流血")
	fx[0].weapon="volley"
	fx[0].weapon_picks["10"]="a"
	ok(_find(Circuit.compute_resonances(ids,fx),"fester_rot").state=="active","鸦影箭雨供血")

func _init():
	_test_element_branches()
	_test_weapon_sources()
	_test_all_badges()
	_test_real_combat_triggers()
	_test_scenes_compile()
	print("DOC10_P1_RESONANCE_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
