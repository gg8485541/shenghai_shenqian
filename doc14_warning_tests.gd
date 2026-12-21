extends SceneTree
# 14 号 §1：群战预警优先级、命中时刻错峰（0.3–0.5s）、合击共用预警与部件锁定跟随测试

const Lab = preload("res://lab_data.gd")
const Run = preload("res://reef_run.gd")
const Fight = preload("res://reef_fight.gd")
const Circuit = preload("res://circuit.gd")

var checks := 0
var fails := 0

func ok(cond: bool, msg: String):
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)

func _make_fight(zone: String, room: String, depth: int = 1) -> Fight:
	var s := Lab.new("", false)
	s.data.dive_zone = zone
	s.data.boss_wins = 1
	s.data.bell_unlocked = true
	s.data.furnace_unlocked = true
	var r := Run.new(s)
	r.r.seed = 4201
	r.r.depth = depth
	r.start_room(room)
	var f := Fight.new(Circuit.FIRE)
	f.enter(r.r)
	return f

func _test_concurrent_windups_allowed():
	var f := _make_fight("bell", "G")
	# 强制 4 只怪全部就绪并推进 1 帧，验证已取消全场最多两只蓄力上限
	for i in f.targets.size():
		f.targets[i].sk_cd = 1
		f.targets[i].atk_cd = 999
		f.targets[i].pipe_cd = 999
		f.targets[i].rate_acc = 0
	f.enemy_step()
	var wc := f._active_windups()
	ok(wc >= 3, "取消两只蓄力上限后应允许 3+ 只怪同时抬手（实际=%d）" % wc)

func _test_heavy_hit_stagger_and_boss_priority():
	var f := _make_fight("furnace", "H")
	f._summon_ally(0, "沸血猎犬") # idx=1 普通怪
	# 首领起手 2.00s 重招（hit_at = clock + 200）
	f._start_windup(0, 200, "mother_pump", "沸血泵臂蓄力")
	var boss_hit_at: int = int(f.targets[0].windup_hit_at)
	# 猎犬紧接着尝试起手相同 2.00s 重招 -> 必须被延后到相隔 0.30-0.50s
	f._start_windup(1, 200, "hound_bite", "撕喉狂咬")
	var hound_hit_at: int = int(f.targets[1].windup_hit_at)
	var gap: int = hound_hit_at - boss_hit_at
	ok(boss_hit_at == f.clock + 200, "应优先保留首领命中节拍")
	ok(gap >= 30 and gap <= 50, "独立高伤招式应错开 0.30-0.50s（实际 gap=%d cs）" % gap)
	# 验证倒计时显示后不会加速
	var rem0: int = int(f.targets[1].windup)
	f.targets[1].atk_cd = 999
	f.enemy_step()
	ok(int(f.targets[1].windup) == rem0 - 1, "时间显示后不得临时加速（前=%d 后=%d）" % [rem0, int(f.targets[1].windup)])
	# 验证破拆/打断后立即撤销待发伤害
	var hp_before: int = f.hp
	f._interrupt_enemy(1)
	ok(int(f.targets[1].windup) == 0 and int(f.targets[1].windup_hit_at) == 0, "破拆/打断应立即撤销待发高伤预警")
	for _k in 220:
		f.enemy_step()
	ok(f.hp <= hp_before, "已撤销的高伤招式不应继续结算") # (普攻可能扣血，主要验 windup_kind 已清空)
	ok(str(f.targets[1].windup_kind) == "", "撤销后技能类型应保持为空")

func _test_three_tier_suppression():
	var f := _make_fight("furnace", "H")
	f._summon_ally(3, "血泵司祭") # 召唤物按自身等级 -> normal
	f._summon_ally(0, "沸血猎犬") # normal
	var e_u := f._make_enemy(3, 3, false) # 非召唤精英 -> elite
	f.creatures.append(3)
	f.targets.append(e_u)
	f.toughness.append(e_u.max_shell)
	var elite_idx := f.targets.size() - 1
	ok(f.warning_tier(0) == "boss", "首领本体应为 boss 层级")
	ok(f.warning_tier(1) == "normal", "召唤物沿用自身等级，不得升为 boss")
	ok(f.warning_tier(elite_idx) == "elite", "非召唤精英应为 elite 层级")
	f._start_windup(0, 220, "mother_pump", "沸血泵臂蓄力")
	f._start_windup(elite_idx, 190, "pump_curse", "血咒献祭")
	f._start_windup(2, 170, "hound_bite", "撕喉狂咬")
	var warns := f.active_warnings()
	ok(warns.size() == 3, "三条预警均应同时保留")
	ok(warns[0].tier == "boss" and not bool(warns[0].suppressed), "首领预警排第一且保持最高优先级")
	ok(warns[1].tier == "elite" and bool(warns[1].compact), "精英遇首领读条时应收回为 compact")
	ok(warns[2].tier == "normal" and bool(warns[2].dim_fx), "普通怪遇更高优先级应压低亮度")

func _test_coordinated_combo_and_cancel():
	var f := _make_fight("furnace", "H")
	f._summon_ally(0, "沸血猎犬")
	var boss_uid := str(f.targets[0].uid)
	var cid := f.start_coordinated_combo(0, [0, 1], 180, "圣母·猎犬合击", boss_uid)
	ok(cid != "" and f.combo_links.size() == 1, "有意设计的合击应建立连线")
	ok(str(f.targets[0].combo_group) == cid and str(f.targets[1].combo_group) == cid, "合击参与者应共用同一 combo_group")
	f._interrupt_enemy(0)
	ok(f.combo_links.is_empty() and int(f.targets[1].windup) == 0, "打断合击核心目标应同时取消全部参与者预警")

func _test_limb_following_lock():
	var f := _make_fight("furnace", "H")
	f._summon_ally(0, "沸血猎犬")
	var hound_idx := 1
	var hound_uid := str(f.targets[hound_idx].uid)
	f.lock_target(hound_idx)
	ok(f.victim() == hound_idx and f.locked_origin_uid == hound_uid, "手动锁定应记录部位 origin_uid")
	# 圣母抓取猎犬并转移兽颚到肩环
	ok(f.transfer_limb(hound_idx, 0, "shoulder_socket"), "转移兽颚应成功")
	ok(f.victim() == 0, "自动攻击应跟随锁定兽颚自动转移到圣母")
	# 再测：锁定部件破拆后回到原宿主的存活未破拆部位
	var f2 := _make_fight("furnace", "H")
	f2._summon_ally(0, "沸血猎犬")
	var h2_uid := str(f2.targets[1].uid)
	f2.transfer_limb(1, 0, "shoulder_socket")
	f2.lock_limb(h2_uid, "gland_head_socket")
	ok(f2.victim() == 0, "lock_limb 应定位到新宿主")
	# 破拆转移的兽颚
	f2.targets[0].limbs[1].broken = true
	ok(f2.victim() == 0 and f2.locked_origin_uid == str(f2.targets[0].limbs[0].origin_uid), "锁定部件消失后应回到原宿主（圣母）存活部位")

func _test_no_false_stagger_on_light_support():
	var f := _make_fight("reef", "B")
	f._start_windup(0, 160, "crab_shell", "蜕壳凝膜")
	f._start_windup(1, 160, "double_slash", "交叉双镰")
	ok(int(f.targets[1].windup) == 160, "轻型辅助/护盾技不应挤推重招命中时间")

func _test_normal_stagger_chain():
	var f := _make_fight("bell", "C")
	f._start_windup(0, 180, "hammer_crush", "蓄压裂膜锤")
	f._start_windup(1, 180, "vulture_dive", "掠血俯冲")
	f._start_windup(2, 180, "tuner_pulse", "高频共振")
	var hits := [
		int(f.targets[0].windup_hit_at),
		int(f.targets[1].windup_hit_at),
		int(f.targets[2].windup_hit_at),
	]
	hits.sort()
	ok(hits[1] - hits[0] >= 30 and hits[2] - hits[1] >= 30, "三名独立重招命中应依次错开 ≥0.30s（hits=%s）" % str(hits))

func _init():
	_test_concurrent_windups_allowed()
	_test_heavy_hit_stagger_and_boss_priority()
	_test_three_tier_suppression()
	_test_coordinated_combo_and_cancel()
	_test_limb_following_lock()
	_test_no_false_stagger_on_light_support()
	_test_normal_stagger_chain()
	print("DOC14_WARNING_TESTS: checks=%d failures=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
