extends SceneTree
# 蛛皇母机「震囊落虱」拆件资源加载与全边界回归测试（承接 docs/11 与 spider-rig-v1）

const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")
const EnemyDraw = preload("res://enemy_draw.gd")

var checks := 0
var fails := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)

func _make_furnace_c(seed_val: int = 4100) -> Fight:
	var s := Lab.new("", false)
	s.data.dive_zone = "furnace"
	s.data.furnace_unlocked = true
	var r := Run.new(s)
	r.r.seed = seed_val
	r.start_room("C")
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	f.hp = 100
	f.max_hp = 100
	f.ward = 0.0
	f.ward_ledger.clear()
	f.molt_stacks = 0
	f.molted = false
	f.pressure = 0
	f.until = 0
	# 静音无关敌人普攻与技能
	for j in f.targets.size():
		f.targets[j].atk_cd = 99999
		f.targets[j].sk_cd = 99999
		f.targets[j].rate_acc = 0
	return f

func _find_spider(f: Fight) -> int:
	for i in f.targets.size():
		if f.creatures[i] == 2:
			return i
	return -1

func _step_n(f: Fight, ticks: int):
	for _k in ticks:
		f.clock += 1
		f.enemy_step()

func _count_notes(f: Fight, kind: String) -> int:
	var n := 0
	for ev in f.history:
		if ev.size() > 4 and str(ev[4]) == kind:
			n += 1
	return n

func _test_textures():
	var ed := EnemyDraw.new()
	var req := [
		"spider/body.png", "spider/head.png", "spider/piston.png", "spider/knee.png",
		"spider/needle.png", "spider/full.png", "spider/split.png", "spider/spent.png",
		"spider/stump.png", "spider/strideA.png", "spider/strideB.png", "spider/ready.png", "spider/jump.png",
	]
	for p in req:
		ok(ed.tex(p) != null, "资源应可加载: art/rigs/" + p)

func _test_full_release():
	var f := _make_furnace_c(4101)
	var sp := _find_spider(f)
	ok(sp >= 0, "熔炉 C 房应包含蛛皇母机")
	var base_count := f.targets.size()
	f._start_windup(sp, 200, "spider_swarm", "震囊落虱")
	# 推进 199 tick：尚未离囊
	_step_n(f, 199)
	ok(f.spider_swarms.is_empty(), "1.99s 时第一拨应尚未离囊")
	# 第 200 tick：第一拨离囊，预约第二拨在 +45 tick
	_step_n(f, 1)
	ok(f.spider_swarms.size() == 1 and f.targets.size() == base_count, "2.00s 第一拨离囊且不占 6 席实体")
	ok(bool(f.spider_pending_second.get("active", false)), "2.00s 应预约第二拨")
	# 推进 44 tick -> 2.44s
	_step_n(f, 44)
	ok(f.spider_swarms.size() == 1, "2.44s 第二拨尚未离囊")
	# 第 245 tick -> 2.45s
	_step_n(f, 1)
	ok(f.spider_swarms.size() == 2, "2.45s 第二拨应已离囊")
	# 推进至 3.79s (134 tick)
	_step_n(f, 134)
	ok(f.hp == 100, "3.79s 尚未造成伤害")
	# 3.80s (1 tick)：第一拨命中 5 伤
	_step_n(f, 1)
	ok(f.hp == 95, "3.80s 第一拨命中应造成 5 裸伤 (actual=%d)" % f.hp)
	# 推进至 4.25s (45 tick)：第二拨命中 5 伤
	_step_n(f, 45)
	ok(f.hp == 90, "4.25s 第二拨命中应累计 10 裸伤 (actual=%d)" % f.hp)
	ok(_count_notes(f, "swarm_hit") == 2, "两拨合计应产生 2 条受击记录")

func _test_early_break():
	var f := _make_furnace_c(4102)
	var sp := _find_spider(f)
	f._start_windup(sp, 200, "spider_swarm", "震囊落虱")
	_step_n(f, 143)
	f.targets[sp].shell = 10
	f.hit(sp, 20, 0, null, 40)
	ok(int(f.targets[sp].windup) == 0, "1.43s 拆足应取消震囊落虱读条")
	ok((not f.grafts.is_empty()) or f.flash_tick >= 0, "提前拆足应触发借招或保留借招窗口")
	_step_n(f, 350)
	ok(f.hp == 100 and f.spider_swarms.is_empty(), "提前拆足应 0 拨 0 伤")

func _test_mid_break():
	var f := _make_furnace_c(4103)
	var sp := _find_spider(f)
	f._start_windup(sp, 200, "spider_swarm", "震囊落虱")
	_step_n(f, 224)
	ok(f.spider_swarms.size() == 1 and bool(f.spider_pending_second.get("active", false)), "2.24s 第一拨已离囊、第二拨待发")
	f.targets[sp].shell = 10
	f.hit(sp, 20, 0, null, 40)
	ok(not bool(f.spider_pending_second.get("active", false)), "2.24s 拆足应截断第二拨")
	_step_n(f, 260)
	ok(f.hp == 95 and _count_notes(f, "swarm_hit") == 1, "中途拆足第一拨仍命中 5 伤、第二拨取消 (hp=%d)" % f.hp)

func _test_vent_clear_both():
	var f := _make_furnace_c(4104)
	var sp := _find_spider(f)
	f._start_windup(sp, 200, "spider_swarm", "震囊落虱")
	_step_n(f, 304)
	ok(f.spider_swarms.size() == 2, "3.04s 两拨均在场")
	f.pressure = 50
	f.until = 0
	f.discharge()
	_step_n(f, 200)
	ok(f.hp == 100 and _count_notes(f, "swarm_clear") == 1, "3.04s 有效放压应一次清除两拨 (hp=%d)" % f.hp)

func _test_mid_vent_only_clears_first():
	var f := _make_furnace_c(4105)
	var sp := _find_spider(f)
	f._start_windup(sp, 200, "spider_swarm", "震囊落虱")
	_step_n(f, 220)
	f.pressure = 50
	f.until = 0
	f.discharge()
	ok(bool(f.spider_swarms[0].swept), "2.20s 放压应清除已离囊的第一拨")
	ok(bool(f.spider_pending_second.get("active", false)), "2.20s 放压不得提前清除囊内第二拨")
	_step_n(f, 250)
	ok(f.hp == 95, "2.20s 放压后第二拨仍应命中 5 伤 (hp=%d)" % f.hp)

func _test_invalid_vent_and_single_hit():
	var f := _make_furnace_c(4106)
	var sp := _find_spider(f)
	f._start_windup(sp, 200, "spider_swarm", "震囊落虱")
	_step_n(f, 260)
	# 压力不足
	f.pressure = 20
	f.until = 0
	f.discharge()
	ok(not bool(f.spider_swarms[0].swept), "压力 <33 的放压不得清群")
	# 放压冷却中
	f.pressure = 60
	f.until = f.clock
	f.discharge()
	ok(not bool(f.spider_swarms[0].swept), "放压冷却中的空按不得清群")
	# 普通单体攻击
	f.hit(sp, 20, 0, null, 0)
	ok(not bool(f.spider_swarms[0].swept), "普通单体攻击不得隔空清群")
	_step_n(f, 200)
	ok(f.hp == 90, "无效操作后两拨仍造成 10 伤 (hp=%d)" % f.hp)

func _test_boiler_clear_and_molt():
	var f := _make_furnace_c(4107)
	var sp := _find_spider(f)
	f._start_windup(sp, 200, "spider_swarm", "震囊落虱")
	_step_n(f, 260)
	f.boiler(f.root_event())
	_step_n(f, 200)
	ok(f.hp == 100, "全排命中 boiler() 应清除两拨幼虫 (hp=%d)" % f.hp)

	var fm := _make_furnace_c(4108)
	var spm := _find_spider(fm)
	fm.molt_stacks = 1
	fm.molted = true
	fm._start_windup(spm, 200, "spider_swarm", "震囊落虱")
	_step_n(fm, 430)
	ok(fm.hp < 100 and fm.hp >= 92, "1 层蜕壳仅减免 1 拨，第 2 拨全伤命中 (hp=%d)" % fm.hp)

func _test_same_frame_priorities():
	# 1. 第 2 拨离囊同帧拆足 -> 拆足优先
	var f1 := _make_furnace_c(4109)
	var sp1 := _find_spider(f1)
	f1._start_windup(sp1, 200, "spider_swarm", "震囊落虱")
	_step_n(f1, 244)
	f1.targets[sp1].shell = 1
	f1.hit(sp1, 10, 0, null, 10) # 拆足后同帧进入 release_at
	_step_n(f1, 1)
	ok(f1.spider_swarms.size() == 1, "同帧拆足与第二拨离囊时拆足优先")

	# 2. 第 1 拨命中同帧满压自动放压 -> 放压优先
	var f2 := _make_furnace_c(4110)
	var sp2 := _find_spider(f2)
	f2._start_windup(sp2, 200, "spider_swarm", "震囊落虱")
	_step_n(f2, 379)
	f2.pressure = 100
	f2.until = 0
	_step_n(f2, 1)
	ok(f2.hp == 100 and f2.pressure == 0, "命中同帧满压自动放压应优先清群 (hp=%d)" % f2.hp)

func _test_boundaries():
	# 1. 六席满场仍可施放
	var f1 := _make_furnace_c(4111)
	while f1.targets.size() < Fight.MAX_ENTITIES:
		f1._summon_ally(0, "占席猎犬")
		f1.targets[f1.targets.size() - 1].atk_cd = 99999
		f1.targets[f1.targets.size() - 1].sk_cd = 99999
	var sp1 := _find_spider(f1)
	f1.targets[sp1].sk_cd = 1
	f1.enemy_step()
	ok(str(f1.targets[sp1].windup_kind) == "spider_swarm", "六席满场时蛛皇仍可起手震囊落虱")

	# 2. 双蛛皇同屏第二只顺延
	var f2 := _make_furnace_c(4112)
	f2._summon_ally(2, "第二只蛛皇")
	var last_i: int = f2.targets.size() - 1
	f2.targets[last_i].summon = false
	f2.targets[last_i].atk_cd = 99999
	f2.targets[last_i].sk_cd = 1
	var sp2 := _find_spider(f2)
	f2._start_windup(sp2, 200, "spider_swarm", "震囊落虱")
	f2.enemy_step()
	ok(str(f2.targets[last_i].windup_kind) != "spider_swarm" and int(f2.targets[last_i].sk_cd) == 60, "已有活跃虫群时第二只蛛皇应顺延")

	# 3. 宿主死后已离囊虫继续跑，但全房清场立刻清空不拖延胜利
	var f3 := _make_furnace_c(4113)
	var sp3 := _find_spider(f3)
	f3._start_windup(sp3, 200, "spider_swarm", "震囊落虱")
	_step_n(f3, 260)
	f3.targets[sp3].hp = 0
	ok(not f3.over(), "尚有其他敌人存活时房间未结束")
	_step_n(f3, 180)
	ok(f3.hp == 90, "宿主死后已离囊虫仍应继续扑击命中 (hp=%d)" % f3.hp)

	var f4 := _make_furnace_c(4114)
	var sp4 := _find_spider(f4)
	f4._start_windup(sp4, 200, "spider_swarm", "震囊落虱")
	_step_n(f4, 260)
	for j in f4.targets.size():
		f4.targets[j].hp = 0
	ok(f4.over(), "全敌阵亡后虫群不得拖延胜利")
	f4.enemy_step()
	ok(f4.spider_swarms.is_empty() and f4.spider_pending_second.is_empty(), "整波清场应立刻清空残留虫群")

func _test_pact_discharge():
	for p in [79,80,99,100]:
		var f := _make_furnace_c(4104)
		f.apply_mutations(["mut_pact_overload"])
		var sp := _find_spider(f)
		f._spawn_spider_wave(sp,str(f.targets[sp].uid),0,5.0)
		f.clock=179
		f.pressure=p
		f.tick()
		ok(f.hp==(95 if p<80 else 100), "契约同帧伤害 %d"%p)
		ok(_count_notes(f,"blast")==int(p>=80) and _count_notes(f,"swarm_hit")==int(p<80), "契约同帧事件 %d"%p)
	for brass in [true,false]:
		for pact in [true,false]:
			var f := _make_furnace_c(4104)
			if pact:f.apply_mutations(["mut_pact_overload"])
			if brass:f.heart="heart_brass"
			var sp := _find_spider(f)
			f.until=600
			f.clock=600+(125 if brass else 250)+(80 if pact else 0)-1
			f.pressure=50
			f._spawn_spider_wave(sp,str(f.targets[sp].uid),0,5.0)
			ok(f.vent_remaining()==1 and not f.can_discharge() and not f.discharge(),"泄压末帧拒绝放压")
			ok(f.pressure==50 and not f.spider_swarms[0].swept and _count_notes(f,"blast")==0,"失败不清虫不扣压")
			f.clock+=1
			ok(f.can_discharge() and f.discharge() and f.spider_swarms[0].swept and f.pressure==0,"冷却结束立即放压清群")

func _init():
	_test_pact_discharge()
	_test_textures()
	_test_full_release()
	_test_early_break()
	_test_mid_break()
	_test_vent_clear_both()
	_test_mid_vent_only_clears_first()
	_test_invalid_vent_and_single_hit()
	_test_boiler_clear_and_molt()
	_test_same_frame_priorities()
	_test_boundaries()
	print("SPIDER_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
